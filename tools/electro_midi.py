#!/usr/bin/env python3
"""Write short electronic pieces for the MIDI disk, composed for run64
(original: no existing track nor known melody recreated; the motifs are
written here or drawn from a scale with a fixed seed):

    electro_midi.py NAME OUT.mid

    techno    A minor, 128 BPM: four-on-the-floor kick, offbeat bass, stabs
    electro   E minor, 112 BPM: the TR-808 kit, broken beat, syncopated bass
    acid      A minor, 132 BPM: a 303-style 16th line (slides as tied notes,
              accents as velocity), kick and hats
    synthpop  C major, 118 BPM: arpeggio verse, lead chorus, bass, drums
    trance    A minor, 138 BPM: 16th arpeggio, offbeat bass, a breakdown
    italo     D minor, 120 BPM: octave bass, kick and clap, a square lead
    ambient   F major, 76 BPM: pads in three voices, no drums

Type 1, 96 ticks a quarter, a track a channel, each named (FF 03: KICK,
BASS, ACID, LEAD, ...), the drums on channel 10. Made for MIDIPLAY on one
SID: never more than three notes at once (the drums one at a time, each
other part one note at a time), so one SID plays them whole. Velocities
are in the files (MIDIPLAY leaves them out). Structure: intro, build,
drop (or chorus), a break, outro; 60-120 s each.
"""
import os, random, struct, sys
sys.path.insert(0, os.path.dirname(__file__))
from showcase_midi import Song, key, vlq, DRUM, TPQ

S16 = TPQ // 4
S8 = TPQ // 2
BAR = 16 * S16

# General MIDI programs (bank 0) as GM.IN64 has them
SYN_BASS1, SYN_BASS2 = 38, 39               # 38: its filter sweeps
SQUARE, SAW, CHARANG, BASS_LEAD = 80, 81, 84, 87
WARM_PAD, POLYSYNTH, HALO_PAD, SWEEP_PAD = 89, 90, 94, 95
CRYSTAL = 98
KIT_STD, KIT_808 = 0, 25

KICK, SNARE, CLAP, CHAT, OHAT, CRASH, RIDE, COWBELL, TOM = (
    36, 38, 39, 42, 46, 49, 51, 56, 45)


class ESong(Song):
    """A Song whose tracks are named, with tempo changes."""
    def __init__(self, title, bpm, names):
        super().__init__(title, bpm)
        self.names = names                  # channel -> track name
        self.tempi = []

    def write(self, path):
        def track(events, head=b''):
            events.sort(key=lambda e: (e[0], e[1]))
            trk = bytearray(head)
            now, run = 0, None
            for t, _, data in events:
                trk += vlq(t - now)
                now = t
                if data[0] == run:
                    trk += data[1:]
                else:
                    trk += data
                    run = data[0]
            trk += b'\x00\xff\x2f\x00'
            return b'MTrk' + struct.pack('>I', len(trk)) + bytes(trk)

        def meta(kind, b):
            return b'\x00\xff' + bytes([kind]) + vlq(len(b)) + b

        name = self.title.encode('ascii')
        us = round(60_000_000 / self.bpm)
        head = (meta(3, name) + b'\x00\xff\x58\x04\x04\x02\x18\x08' +
                b'\x00\xff\x51\x03' + us.to_bytes(3, 'big'))
        conductor = [(t, 0, b'\xff\x51\x03' + round(60_000_000 / b).to_bytes(3, 'big'))
                     for t, b in self.tempi]
        chunks = [track(conductor, head)]
        for ch in sorted(self.ev):
            chunks.append(track(self.ev[ch], meta(3, self.names[ch].encode('ascii'))))
        open(path, 'wb').write(b'MThd' + struct.pack('>IHHH', 6, 1, len(chunks), TPQ)
                               + b''.join(chunks))

    def length(self):
        end = max(t for evs in self.ev.values() for t, _, _ in evs)
        sec, now, bpm = 0.0, 0, self.bpm
        for t, b in sorted(self.tempi) + [(end, None)]:
            sec += (t - now) / TPQ * 60 / bpm
            now, bpm = t, b
        return sec


def drums(s, t, pat, v=100):
    """pat: 16 tokens, a drum key or '.'; one hit at a time (one voice)."""
    for i, k in enumerate(pat.split()):
        if k != '.':
            s.note(DRUM, t + i * S16, S16 // 2, int(k), v)


def line(s, ch, t, notes, step=S16, gap=2, v=100):
    """notes: one per step, a key number, None a rest, '-' held on."""
    i = 0
    while i < len(notes):
        k = notes[i]
        if k is None or k == '-':
            i += 1
            continue
        n = 1
        while i + n < len(notes) and notes[i + n] == '-':
            n += 1
        s.note(ch, t + i * step, n * step - gap, k, v)
        i += n


def chord_notes(root, kind):
    return [root + x for x in {'m': (0, 3, 7), 'M': (0, 4, 7)}[kind]]


def motif(rng, scale, length, start, rest=0.2, hold=0.25):
    """A phrase drawn from the scale: small steps, some held, some rests."""
    out, i = [], start
    while len(out) < length:
        r = rng.random()
        if out and r < rest:
            out.append(None)
        elif out and out[-1] is not None and r < rest + hold:
            out.append('-')
        else:
            i = max(0, min(len(scale) - 1, i + rng.choice((-2, -1, -1, 1, 1, 2, 0))))
            out.append(scale[i])
    return out


def scale_of(tonic, minor=True, octaves=2):
    steps = (0, 2, 3, 5, 7, 8, 10) if minor else (0, 2, 4, 5, 7, 9, 11)
    return [tonic + 12 * o + x for o in range(octaves) for x in steps] + [tonic + 12 * octaves]


# --- TECHNO ------------------------------------------------------------------
def techno():
    s = ESong('TECHNO', 128, {0: 'STAB', 1: 'BASS', DRUM: 'KICK HATS'})
    rng = random.Random(6401)
    s.program(1, 0, SYN_BASS1)
    s.program(0, 0, SQUARE)
    s.program(DRUM, 0, KIT_STD)
    roots = [key('A1'), key('A1'), key('C2'), key('G1')]
    stab = [key('A4'), None, None, key('E5'), None, None, key('A4'), None,
            None, key('G4'), None, None, key('C5'), None, None, None]
    stab2 = [x if x is None else x + 3 for x in stab]
    k4 = '36 . 42 . 36 . 46 . 36 . 42 . 36 . 46 42'
    k4b = '36 . 46 . 36 . 46 . 36 . 46 . 36 42 46 42'
    hats = '. . 42 . . . 46 . . . 42 . . . 46 42'
    t = 0

    def bass(t, r):
        line(s, 1, t, [None, None, r + 12, None] * 3 + [None, None, r + 12, r], gap=6, v=110)

    for i in range(8):                      # intro: kick and hats
        drums(s, t, k4 if i < 6 else k4b)
        t += BAR
    for i in range(8):                      # the bass comes in
        drums(s, t, k4)
        bass(t, roots[i % 4])
        t += BAR
    for i in range(16):                     # drop: the stabs
        drums(s, t, k4b if i % 8 == 7 else k4)
        bass(t, roots[i % 4])
        line(s, 0, t, stab if i % 4 < 2 else stab2, gap=8, v=100)
        t += BAR
    for i in range(4):                      # break: no kick, the stab alone
        drums(s, t, hats)
        line(s, 0, t, motif(rng, scale_of(key('A4')), 16, 4, rest=0.4), gap=8)
        t += BAR
    for i in range(8):                      # drop again
        drums(s, t, k4)
        bass(t, roots[i % 4])
        line(s, 0, t, stab2 if i % 2 else stab, gap=8)
        t += BAR
    for i in range(4):                      # outro: the kick fades out
        drums(s, t, k4 if i < 3 else '36 . . . 36 . . . 36 . . . . . . .')
        t += BAR
    s.note(1, t, TPQ, key('A1'))
    s.note(DRUM, t, TPQ, CRASH)
    return s


# --- ELECTRO -----------------------------------------------------------------
def electro():
    s = ESong('ELECTRO', 112, {0: 'ROBOT LEAD', 1: 'BASS', DRUM: '808 BEAT'})
    s.program(1, 0, SYN_BASS2)
    s.program(0, 0, SAW)
    s.program(DRUM, 0, KIT_808)
    beat = '36 . . 42 38 . 42 36 . 36 42 . 38 . 42 .'
    beat2 = '36 . . 42 38 . 42 36 . 36 42 . 38 39 38 39'
    bells = '36 . 56 . 38 . 56 36 . 36 56 . 38 . 56 56'
    E1 = key('E1')
    bassline = [E1, None, None, E1 + 12, None, None, E1, None,
                None, E1 + 10, None, E1 + 12, None, E1 + 3, E1 + 5, None]
    bassline2 = [x if x is None else x - 4 for x in bassline]     # on C
    hook = [key('B4'), None, key('B4'), key('D5'), None, key('E5'), '-', None,
            key('G4'), None, key('A4'), None, key('B4'), '-', '-', None]
    hook2 = [key('E5'), None, key('D5'), key('B4'), None, key('A4'), '-', None,
             key('G4'), '-', key('A4'), None, key('E4'), '-', '-', None]
    t = 0
    for i in range(4):                      # intro: the beat
        drums(s, t, beat if i < 3 else beat2, v=110)
        t += BAR
    for i in range(8):                      # build: the bass
        drums(s, t, beat2 if i % 4 == 3 else beat, v=110)
        line(s, 1, t, bassline if i % 4 < 2 else bassline2, gap=4)
        t += BAR
    for i in range(12):                     # drop: the robot's hook
        drums(s, t, beat2 if i % 4 == 3 else beat, v=110)
        line(s, 1, t, bassline if i % 4 < 2 else bassline2, gap=4)
        line(s, 0, t, hook if i % 2 == 0 else hook2, gap=3)
        t += BAR
    for i in range(4):                      # break: cowbells and the bass
        drums(s, t, bells, v=110)
        line(s, 1, t, bassline, gap=4)
        t += BAR
    for i in range(8):                      # the hook again
        drums(s, t, beat2 if i % 4 == 3 else beat, v=110)
        line(s, 1, t, bassline if i % 4 < 2 else bassline2, gap=4)
        line(s, 0, t, hook2 if i % 2 else hook, gap=3)
        t += BAR
    for i in range(2):                      # outro
        drums(s, t, beat if i == 0 else '36 . . . 38 . . . 36 . . . . . . .', v=110)
        t += BAR
    s.note(1, t, TPQ, E1)
    s.note(DRUM, t, TPQ, KICK)
    return s


# --- ACID --------------------------------------------------------------------
def acid_pattern(rng, root):
    """A 303-style bar: 16 steps, (key, accent, slide) or None."""
    pool = [0, 0, 0, 12, 12, 3, 7, 10, 5, 15, 24]
    out = []
    for i in range(16):
        if i and rng.random() < 0.18:
            out.append(None)
            continue
        k = root + rng.choice(pool)
        out.append((k, rng.random() < 0.3, rng.random() < 0.22))
    return out


def acid_bar(s, t, pat):
    """Slides: the note tied into the next (no gap, a legato); accents: v."""
    for i, st in enumerate(pat):
        if st is None:
            continue
        k, acc, slide = st
        nxt = pat[(i + 1) % 16] if i < 15 else None
        d = S16 if slide and nxt is not None else S16 - 8
        s.note(1, t + i * S16, d, k, 127 if acc else 80)


def acid():
    s = ESong('ACID', 132, {0: 'PAD', 1: 'ACID 303', DRUM: 'KICK HATS'})
    rng = random.Random(303)
    s.program(1, 0, SYN_BASS1)              # its filter sweeps
    s.program(0, 0, SWEEP_PAD)
    s.program(DRUM, 0, KIT_STD)
    A1 = key('A2')
    pa = acid_pattern(rng, A1)
    pb = acid_pattern(rng, A1)
    pc = acid_pattern(rng, A1 + 5)           # on D
    k4 = '36 . 42 . 36 . 46 . 36 . 42 . 36 . 46 42'
    k4c = '36 . 42 . 39 . 46 . 36 . 42 . 39 . 46 42'
    t = 0
    for i in range(4):                      # intro: the 303 alone
        acid_bar(s, t, pa)
        t += BAR
    for i in range(8):                      # the kick
        acid_bar(s, t, pa if i % 2 == 0 else pb)
        drums(s, t, k4)
        t += BAR
    for i in range(16):                     # drop: claps, a pad note held
        acid_bar(s, t, [pa, pb, pa, pc][i % 4])
        drums(s, t, k4c)
        if i % 4 == 0:
            s.note(0, t, 4 * BAR - S16, [key('E4'), key('C4'), key('E4'), key('D4')][i // 4], 70)
        t += BAR
    for i in range(4):                      # break: the pad and the 303
        acid_bar(s, t, pc if i % 2 else pb)
        if i == 0:
            s.note(0, t, 4 * BAR - S16, key('A3'), 70)
        t += BAR
    for i in range(8):                      # the last drop
        acid_bar(s, t, [pa, pb, pa, pc][i % 4])
        drums(s, t, k4c)
        t += BAR
    for i in range(4):                      # outro: the kick, then nothing
        drums(s, t, k4)
        if i < 2:
            acid_bar(s, t, pa)
        t += BAR
    s.note(DRUM, t, TPQ, CRASH)
    return s


# --- SYNTHPOP ----------------------------------------------------------------
def synthpop():
    s = ESong('SYNTHPOP', 118, {0: 'ARP LEAD', 1: 'BASS', DRUM: 'DRUMS'})
    rng = random.Random(1983)
    s.program(1, 0, SYN_BASS2)
    s.program(0, 0, POLYSYNTH)
    s.program(DRUM, 0, KIT_STD)
    prog = [(key('C3'), 'M'), (key('A2'), 'm'), (key('F2'), 'M'), (key('G2'), 'M')]
    beat = '36 . 42 . 38 . 42 . 36 . 42 36 38 . 42 .'
    fill = '36 . 42 . 38 . 42 . 36 . 45 45 43 43 41 41'
    sc = scale_of(key('C5'), minor=False)
    verse_tune = motif(rng, sc, 32, 4, rest=0.15, hold=0.35)
    chorus_tune = motif(rng, sc, 32, 7, rest=0.1, hold=0.45)
    t = 0

    def bass(t, r):
        line(s, 1, t, [r - 12, None, r - 12, r] * 4, step=S16, gap=4, v=100)

    def arp(t, r, kind):
        c = chord_notes(r + 24, kind) + [r + 36]
        line(s, 0, t, [c[x] for x in (0, 1, 2, 3, 2, 1) * 2 + (0, 1, 2, 3)], gap=2, v=85)

    for i in range(4):                      # intro: the arpeggio, the bass
        r, kind = prog[i % 4]
        arp(t, r, kind)
        bass(t, r)
        t += BAR
    for rep in range(2):
        s.program(0, t, POLYSYNTH)
        for i in range(8):                  # verse: drums, bass, arpeggio
            r, kind = prog[i % 4]
            drums(s, t, fill if i == 7 else beat)
            bass(t, r)
            arp(t, r, kind)
            t += BAR
        s.program(0, t, SQUARE)
        for i in range(8):                  # chorus: the lead in place of it
            r, kind = prog[i % 4]
            drums(s, t, fill if i == 7 else beat)
            bass(t, r)
            line(s, 0, t, (chorus_tune if i % 4 < 2 else verse_tune)[16 * (i % 2):16 * (i % 2) + 16], gap=3)
            t += BAR
    s.program(0, t, POLYSYNTH)
    for i in range(4):                      # outro: the arpeggio alone
        r, kind = prog[i % 4]
        arp(t, r, kind)
        if i < 2:
            bass(t, r)
        t += BAR
    s.note(0, t, 2 * TPQ, key('C5'))
    s.note(1, t, 2 * TPQ, key('C2'))
    return s


# --- TRANCE ------------------------------------------------------------------
def trance():
    s = ESong('TRANCE', 138, {0: 'ARP', 1: 'BASS', DRUM: 'KICK'})
    s.program(1, 0, SYN_BASS1)
    s.program(0, 0, CHARANG)
    s.program(DRUM, 0, KIT_STD)
    prog = [(key('A2'), 'm'), (key('F2'), 'M'), (key('C3'), 'M'), (key('G2'), 'M')]
    k4 = '36 . 46 . 36 . 46 . 36 . 46 . 36 . 46 .'
    roll = '36 . 38 . 36 38 . 38 36 38 38 38 38 38 38 38'

    def arp(t, r, kind, v=90):
        c = chord_notes(r + 24, kind)
        pat = [c[0], c[1], c[2], c[1] + 12, c[2], c[0] + 12, c[1], c[2]]
        line(s, 0, t, pat * 2, gap=3, v=v)

    def bass(t, r):
        line(s, 1, t, [None, None, r, r] * 4, gap=4)

    t = 0
    for i in range(8):                      # intro: kick and bass
        drums(s, t, k4)
        bass(t, prog[i % 4][0])
        t += BAR
    for i in range(16):                     # the arpeggio
        r, kind = prog[i % 4]
        drums(s, t, roll if i == 15 else k4)
        bass(t, r)
        arp(t, r, kind)
        t += BAR
    s.program(0, t, HALO_PAD)               # breakdown: slow, a pad
    for i in range(4):
        r, kind = prog[i % 4]
        line(s, 0, t, [r + 24, '-', '-', '-', '-', '-', '-', '-',
                       r + 31, '-', '-', '-', '-', '-', '-', '-'], step=S16, gap=6, v=70)
        s.note(1, t, BAR - S16, r, 80)
        t += BAR
    s.program(0, t, CHARANG)
    for i in range(4):                      # the build: the arpeggio, a roll
        r, kind = prog[i % 4]
        arp(t, r, kind, 70 + 10 * i)
        if i >= 2:
            drums(s, t, roll if i == 3 else '36 . . . 36 . . . 36 . . . 36 . 36 .')
        t += BAR
    for i in range(16):                     # drop
        r, kind = prog[i % 4]
        drums(s, t, k4)
        bass(t, r)
        arp(t, r, kind)
        t += BAR
    for i in range(4):                      # outro
        drums(s, t, k4)
        bass(t, prog[0][0])
        t += BAR
    s.note(DRUM, t, TPQ, CRASH)
    s.note(1, t, TPQ, key('A1'))
    return s


# --- ITALO -------------------------------------------------------------------
def italo():
    s = ESong('ITALO', 120, {0: 'LEAD', 1: 'OCTAVE BASS', DRUM: 'KICK CLAP'})
    rng = random.Random(1984)
    s.program(1, 0, SYN_BASS2)
    s.program(0, 0, SQUARE)
    s.program(DRUM, 0, KIT_STD)
    prog = [key('D2'), key('Bb1'), key('F2'), key('C2')]
    beat = '36 . 42 . 39 . 42 . 36 . 42 . 39 . 42 42'
    sc = scale_of(key('D5'))
    a = motif(rng, sc, 32, 3, rest=0.15, hold=0.3)
    b = motif(rng, sc, 32, 6, rest=0.2, hold=0.3)

    def bass(t, r):                         # eighths, low and high in turn
        line(s, 1, t, [r, r + 12] * 4, step=S8, gap=10, v=110)

    t = 0
    for i in range(4):                      # intro: the octave bass
        bass(t, prog[i % 4])
        t += BAR
    for i in range(4):                      # the drums
        drums(s, t, beat)
        bass(t, prog[i % 4])
        t += BAR
    for rep in range(2):
        for i in range(8):                  # the tune, A and B
            drums(s, t, beat)
            bass(t, prog[i % 4])
            m = a if i < 4 else b
            line(s, 0, t, m[16 * (i % 2):16 * (i % 2) + 16], gap=3)
            t += BAR
        for i in range(4):                  # between: the bass, claps
            drums(s, t, '. . 42 . 39 . 42 . . . 42 . 39 . 42 39')
            bass(t, prog[i % 4])
            t += BAR
    for i in range(4):                      # the tune once more, then out
        drums(s, t, beat)
        bass(t, prog[i % 4])
        line(s, 0, t, a[16 * (i % 2):16 * (i % 2) + 16], gap=3)
        t += BAR
    s.note(0, t, 2 * TPQ, key('D5'))
    s.note(1, t, 2 * TPQ, key('D2'))
    s.note(DRUM, t, 2 * TPQ, CRASH)
    return s


# --- AMBIENT -----------------------------------------------------------------
def ambient():
    s = ESong('AMBIENT', 76, {0: 'PAD LOW', 1: 'PAD HIGH', 2: 'CRYSTAL'})
    rng = random.Random(2600)
    s.program(0, 0, WARM_PAD)
    s.program(1, 0, HALO_PAD)
    s.program(2, 0, CRYSTAL)
    chords = [('F3', 'A4'), ('D3', 'F4'), ('Bb2', 'D4'), ('C3', 'E4'),
              ('F3', 'C5'), ('A2', 'E4'), ('Bb2', 'F4'), ('C3', 'G4')]
    sc = scale_of(key('F5'), minor=False)
    t = 0
    for rep in range(2):                    # the pads, then the bells too
        for i, (lo, hi) in enumerate(chords):
            s.note(0, t, 2 * BAR - S8, key(lo), 70)
            s.note(1, t + TPQ, 2 * BAR - TPQ - S8, key(hi), 60)
            if rep == 1 or i >= 4:
                bells = motif(rng, sc, 16, 4, rest=0.55, hold=0.2)
                line(s, 2, t, bells, step=S8, gap=12, v=60)
            t += 2 * BAR
    s.note(0, t, 2 * BAR, key('F3'), 60)
    s.note(1, t, 2 * BAR, key('C4'), 50)
    s.note(2, t, BAR, key('F5'), 50)
    return s


PIECES = {'techno': techno, 'electro': electro, 'acid': acid,
          'synthpop': synthpop, 'trance': trance, 'italo': italo,
          'ambient': ambient}

if __name__ == '__main__':
    if len(sys.argv) != 3 or sys.argv[1] not in PIECES:
        sys.exit(__doc__)
    PIECES[sys.argv[1]]().write(sys.argv[2])
