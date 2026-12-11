#!/usr/bin/env python3
"""Write CHASE.SID: CHASE (tools/chase_midi.py) as a classic SID tune,
for comparing with MIDIPLAY playing CHASE.MID (docs/MIDI.md):

    chase_sid.py OUT.sid

The same score, arranged by hand for three voices the way SID music is
made: the chords as a one-voice arpeggio at 50 Hz, the drums from noise
and falling triangle frames, the kick and snare taking turns with the
bass in the last section (four parts on three voices), a filter closing
on each bass note, pulse widths sweeping, vibrato on the lead, a hard
restart before every note. The player is data/sid/chase.s; this writes
its data (build/chase_data.inc), assembles it (ca65, ld65) and puts the
PSID header in front. PAL, 6581, one song; it loops.
"""
import os, subprocess, sys
sys.path.insert(0, os.path.dirname(__file__))
from chase_midi import (CHORDS, PROG, PROG2, THEME, BRIDGE, BEAT, BEAT_FILL,
                        BREAK_DRUMS)
from showcase_midi import key

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
LOAD = 0x1000

# --- the wave tables: (waveform, note) a frame; note relative, or 0x80+n
# absolute; (0xFF, i) jumps to entry i --------------------------------------
WT = []
def wavetable(*entries):
    start = len(WT)
    for w, n in entries:
        if w == 0xFF:
            n += start              # jumps are written relative to the table
        WT.append((w, n & 0xFF))
    return start

A = lambda n: 0x80 | n              # absolute note (index: MIDI - 12)
HOLD = lambda i: (0xFF, i)

wavetable((0x00, 0), HOLD(0))                               # 0: silence

INSTR = {}                          # name: (AD, SR, wt, pw, pws, vdel, vib, fc, fd)
def instr(name, ad, sr, wt, pw=8, pws=0, vdel=0, vib=0, fc=0, fd=0):
    INSTR[name] = (len(INSTR), ad, sr, wt, pw, pws & 0xFF, vdel, vib, fc, fd)

instr('bass', 0x0A, 0xA8, wavetable((0x81, 12), (0x41, 0), HOLD(1)),
      pw=4, pws=0x30, fc=0xB0, fd=7)
instr('bass_long', 0x0A, 0xAC, wavetable((0x81, 12), (0x41, 0), HOLD(1)),
      pw=4, pws=0x18, fc=0xD0, fd=2)
instr('arp_min', 0x03, 0x96, wavetable((0x41, 0), (0x41, 3), (0x41, 7), HOLD(0)),
      pw=8, pws=0x28)
instr('arp_maj', 0x03, 0x96, wavetable((0x41, 0), (0x41, 4), (0x41, 7), HOLD(0)),
      pw=8, pws=0x28)
instr('arp_7', 0x03, 0x96, wavetable((0x41, 0), (0x41, 4), (0x41, 7), (0x41, 10), HOLD(0)),
      pw=8, pws=0x28)
instr('lead', 0x07, 0xB9, wavetable((0x41, 12), (0x41, 0), HOLD(1)),
      pw=6, pws=0x12, vdel=14, vib=1)
instr('kick', 0x08, 0x00, wavetable((0x81, A(70)), (0x11, A(36)), (0x11, A(30)),
                                     (0x11, A(25)), (0x11, A(21)), (0x11, A(18)), HOLD(5)))
instr('snare', 0x09, 0x00, wavetable((0x81, A(72)), (0x41, A(40)), (0x81, A(66)),
                                      (0x81, A(64)), HOLD(3)), pw=8)
instr('hat', 0x04, 0x00, wavetable((0x81, A(94)), HOLD(0)))
instr('tom', 0x09, 0x00, wavetable((0x81, 24), (0x11, 0), (0x11, -1), (0x11, -2),
                                    (0x11, -3), (0x11, -4), HOLD(5)))
instr('crash', 0x0C, 0x00, wavetable((0x81, A(88)), (0x81, A(84)), HOLD(1)))

DRUM = {36: 'kick', 38: 'snare', 42: 'hat', 49: 'crash',
        41: 'tom', 45: 'tom', 48: 'tom', 50: 'tom'}
ARP = {'Em': 'arp_min', 'Am': 'arp_min', 'C': 'arp_maj', 'D': 'arp_maj', 'B7': 'arp_7'}


class Voice:
    """A voice's stream: rows of (instrument, note) or rests."""
    def __init__(self):
        self.ev = []                # (rows, instrument or None, note)

    def note(self, ins, n, rows=1):
        self.ev.append((rows, ins, n))

    def rest(self, rows):
        if rows:
            self.ev.append((rows, None, 0))

    def speed(self, a, b):
        self.ev.append(('speed', a, b))

    def rows(self):
        return sum(e[0] for e in self.ev if e[0] != 'speed')

    def steps(self, pattern, ins, drums=False, only=None):
        """One token a row: a note (or a drum's number), '-' held, '.'
        nothing new (a drum rings on, a note stops)."""
        toks = pattern.split()
        i = 0
        while i < len(toks):
            t = toks[i]
            n = 1
            while i + n < len(toks) and toks[i + n] == ('.' if drums else '-'):
                n += 1
            if t in '.-':
                self.rest(n)
            elif drums:
                k = int(t)
                d = DRUM[k]
                if only and d not in only:
                    self.rest(n)
                else:
                    self.note(d, k - 12 if d == 'tom' else 0, n)
            else:
                self.note(ins, key(t) - 12, n)
            i += n


def bass_bar(v, chord):
    r = key(CHORDS[chord][0]) - 12
    for n in [r, r + 12] * 6 + [r, r + 7, r + 12, r + 7]:
        v.note('bass', n)


def bass_drums_bar(v, chord, beat):
    """The last section: the kick and the snare take the bass's rows."""
    r = key(CHORDS[chord][0]) - 12
    pat = [r, r + 12] * 6 + [r, r + 7, r + 12, r + 7]
    for i, t in enumerate(beat.split()):
        if t.isdigit() and DRUM[int(t)] in ('kick', 'snare', 'tom'):
            d = DRUM[int(t)]
            v.note(d, int(t) - 12 if d == 'tom' else 0)
        else:
            v.note('bass', pat[i])


def arp_bar(v, chord):
    v.note(ARP[chord], key(CHORDS[chord][1][0]) - 12, 16)


def score():
    v1, v2, v3 = Voice(), Voice(), Voice()
    v1.speed(5, 5)                          # 150 BPM (the MIDI: 152)
    for i in range(4):                      # intro: bass and drums
        bass_bar(v1, PROG[i % 4])
        v2.rest(16)
        v3.steps(BEAT_FILL if i == 3 else BEAT, None, drums=True)
    for i in range(8):                      # the chords come in
        bass_bar(v1, PROG[i % 4])
        arp_bar(v2, PROG[i % 4])
        v3.rest(16)
    for i in range(8):                      # the tune (voice 2), drums
        bass_bar(v1, PROG[i % 4])
        v2.steps(THEME[i], 'lead')
        v3.steps(BEAT_FILL if i == 7 else BEAT, None, drums=True)
    for i in range(8):                      # the bridge: tune over chords
        bass_bar(v1, PROG2[i % 4])
        arp_bar(v2, PROG2[i % 4])
        v3.steps(BRIDGE[i], 'lead')
    v1.speed(6, 6)                          # breakdown: 125 BPM
    for i in range(4):
        v1.note('bass_long', key(CHORDS[PROG[i % 4]][0]) - 12, 15)
        v1.rest(1)
        v2.rest(16)
        v3.steps(BREAK_DRUMS, None, drums=True)
    v1.speed(5, 4)                          # the end: 4.5 frames, 167 BPM
    for rep in range(2):                    # four parts on three voices
        for i in range(8):
            bass_drums_bar(v1, PROG[i % 4], BEAT_FILL if i == 7 else BEAT)
            arp_bar(v2, PROG[i % 4])
            v3.steps(THEME[i], 'lead')
    v1.note('bass_long', key('E1') - 12, 8)  # the last chord: E
    v2.note('crash', 0, 8)
    v3.note('lead', key('E5') - 12, 8)
    for v in (v1, v2, v3):
        v.rest(24)
    assert v1.rows() == v2.rows() == v3.rows(), (v1.rows(), v2.rows(), v3.rows())
    return v1, v2, v3


def encode(v):
    """A voice's stream: a note longer than 32 rows is never needed
    (the longest is 16), so one length byte covers each event."""
    out = bytearray()
    dur = ins = None
    for e in v.ev:
        if e[0] == 'speed':
            out += bytes([0xC2, e[1], e[2]])
            continue
        rows, i, n = e
        assert 1 <= rows <= 32, rows
        if rows != dur:
            out.append(0x80 | (rows - 1))
            dur = rows
        if i is None:
            out.append(0xC0)
        else:
            idx = INSTR[i][0]
            if idx != ins:
                out.append(0xA0 | idx)
                ins = idx
            out.append(n)
    out.append(0xFF)
    return bytes(out)


def freqs():
    """PAL: 985248 Hz; index 0 = C-0 (MIDI 12), 97 entries."""
    lo, hi = [], []
    for i in range(97):
        f = 440 * 2 ** ((i + 12 - 69) / 12)
        r = min(0xFFFF, round(f * 16777216 / 985248))
        lo.append(r & 0xFF)
        hi.append(r >> 8)
    return lo, hi


def data_inc(path):
    vs = score()
    streams = [encode(v) for v in vs]
    lo, hi = freqs()
    ins = sorted(INSTR.values())
    L = ['; chase_data.inc - written by tools/chase_sid.py; do not edit',
         'FMIN = $18', '', '        .segment "DATA"']
    def row(name, vals):
        L.append(f'{name}:')
        for k in range(0, len(vals), 16):
            L.append('        .byte ' + ', '.join(f'${b:02X}' for b in vals[k:k + 16]))
    for name, col in (('i_ad', 1), ('i_sr', 2), ('i_wt', 3), ('i_pw', 4), ('i_pws', 5),
                      ('i_vdel', 6), ('i_vib', 7), ('i_fc', 8), ('i_fd', 9)):
        row(name, [x[col] for x in ins])
    row('wt_wave', [w for w, n in WT])
    row('wt_note', [n for w, n in WT])
    row('ftab_lo', lo)
    row('ftab_hi', hi)
    L.append('stream_lo: .byte <s1, <s2, <s3')
    L.append('stream_hi: .byte >s1, >s2, >s3')
    for k, s in enumerate(streams):
        row(f's{k + 1}', list(s))
    open(path, 'w').write('\n'.join(L) + '\n')
    return sum(len(s) for s in streams), vs[0].rows()


def psid(binary, name, author, released):
    def s32(t):
        return t.encode('latin-1')[:32].ljust(32, b'\0')
    h = bytearray(b'PSID')
    h += (2).to_bytes(2, 'big') + (0x7C).to_bytes(2, 'big')
    h += LOAD.to_bytes(2, 'big') + LOAD.to_bytes(2, 'big') + (LOAD + 3).to_bytes(2, 'big')
    h += (1).to_bytes(2, 'big') + (1).to_bytes(2, 'big') + (0).to_bytes(4, 'big')
    h += s32(name) + s32(author) + s32(released)
    h += (0x0014).to_bytes(2, 'big')       # PAL, 6581
    h += bytes([0, 0, 0, 0])               # pages; no second or third SID
    assert len(h) == 0x7C
    return bytes(h) + binary


def main(out):
    build = os.path.dirname(os.path.abspath(out))
    inc = os.path.join(build, 'chase_data.inc')
    nbytes, nrows = data_inc(inc)
    obj = os.path.join(build, 'chase_sid.o')
    raw = os.path.join(build, 'chase_sid.bin')
    cfg = os.path.join(ROOT, 'data', 'sid', 'sid.cfg')
    subprocess.check_call(['ca65', '-I', build, '-o', obj,
                           os.path.join(ROOT, 'data', 'sid', 'chase.s')])
    subprocess.check_call(['ld65', '-C', cfg, '-o', raw, obj])
    b = open(raw, 'rb').read()
    open(out, 'wb').write(psid(b, 'Chase', 'run64', '2026 run64 (CHASE.MID)'))
    print(f'{out}: {len(b)} bytes at ${LOAD:04X} (the streams {nbytes}), {nrows} rows')


if __name__ == '__main__':
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
