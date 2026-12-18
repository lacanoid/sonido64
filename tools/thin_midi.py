#!/usr/bin/env python3
"""thin_midi.py: a MIDI file found on the web arranged for one SID, so
MIDIPLAY plays it whole on three voices (docs/MIDI.md, The test disk):

    python3 tools/thin_midi.py NAME data/midi/test/NAME.mid build/NAME.mid

What is done to each file is in SPECS below, readable and changed there:
a window of beats kept (a long silence or a long ending left out), the
parts kept (by channel, or a track given a channel of its own), a chord
on one channel cut to one note (its highest or lowest), the drums one at
a time, and then at most three notes at once, drums included: a note
that finds three sounding takes the place of a lower part's (cut short
there), else it is left out; each note ends a little early, so
(a 16th of a quarter, about a frame or two) its voice is free for a note
starting then in another track. The parts' order in `keep` is their rank.
A program can be given to a part (a file that asks for none plays as a
piano). The file written: type 1, the file's own ticks a quarter, the
tempo track with the title (FF 03), a track a part, named; nothing but
notes, programs and tempo (MIDIPLAY plays nothing else).
"""
import struct
import sys

DRUM = 9
SPECS = {
    # Eden electro (EdenVe, CC BY 3.0): the guitar's riff (its top
    # note), the saw's bass line (its lowest: the square doubles it), the
    # drums
    'edenelectro': dict(title='EDEN ELECTRO', keep=[DRUM, 1, 0],
                        pick={0: 'high', 1: 'low'},
                        names={0: 'GUITAR RIFF', 1: 'SAW BASS', DRUM: 'DRUMS'}),
    # Elegy for the Summer of 4096 (Aureolus_Omicron, CC BY 4.0): the
    # brass and the strings' tunes, the harp's arpeggio under them, the
    # drums from 2:07; the first 2:40 (80 bars) of its 4:15
    'elegy4096': dict(title='ELEGY FOR 4096', beats=(0, 320),
                      keep=[2, 0, DRUM, 4],
                      names={0: 'STRINGS', 2: 'BRASS', 4: 'ARPEGGIO', DRUM: 'DRUMS'}),
    # Hello There Quantum 3 (northivanastan, CC0; The MIDI Continuum, part
    # II): from the strings' entry (beat 128) to the end of the fast part
    # (448), 2:40 of its 3:48: the drums, the synth strings' tune (their
    # top note), the harp's arpeggio, the strings' lowest note, the saw
    'quantum3': dict(title='QUANTUM 3', beats=(128, 448),
                     keep=[DRUM, 1, 4, 11, 0],
                     pick={1: 'high', 4: 'high', 11: 'low'},
                     names={0: 'SAW', 1: 'SYNTH STRINGS', 4: 'ARPEGGIO',
                            11: 'STRINGS', DRUM: 'DRUMS'}),
    # Stranger synth (michaelb, CC0): its seven tracks all on channel 1
    # with no program (a piano): each part a channel and a synth of its
    # own; the 240 beats (2:40) that have music
    'stranger': dict(title='STRANGER SYNTH', beats=(0, 240),
                     chan={0: 0, 1: 1, 2: 2, 4: 3, 5: 4, 6: 5},
                     keep=[0, 3, 4, 1, 2, 5],
                     pick={0: 'high', 1: 'high', 2: 'high', 3: 'low', 4: 'high'},
                     programs={0: 80, 1: 89, 2: 90, 3: 38, 4: 81, 5: 95},
                     names={0: 'LEAD', 1: 'PAD', 2: 'POLYSYNTH', 3: 'BASS',
                            4: 'ARPEGGIO', 5: 'DRONE'}),
}
VOICES = 3


def vlq_read(d, i):
    v = 0
    while True:
        b = d[i]
        i += 1
        v = (v << 7) | (b & 0x7F)
        if b < 0x80:
            return v, i


def vlq(n):
    out = [n & 0x7F]
    n >>= 7
    while n:
        out.append(0x80 | (n & 0x7F))
        n >>= 7
    return bytes(reversed(out))


def read(path):
    """The notes (start, end, channel, key, track), the programs
    (tick, channel, program), the tempi (tick, us) and the ticks a quarter."""
    d = open(path, 'rb').read()
    if d[:4] != b'MThd':
        sys.exit(f'{path}: not a MIDI file')
    _, ntr, tpq = struct.unpack('>HHH', d[8:14])
    i = 8 + struct.unpack('>I', d[4:8])[0]
    notes, progs, tempi = [], [], []
    for tr in range(ntr):
        if d[i:i + 4] != b'MTrk':
            break
        n = struct.unpack('>I', d[i + 4:i + 8])[0]
        j, end, now, run, held = i + 8, i + 8 + n, 0, 0, {}
        while j < end:
            dt, j = vlq_read(d, j)
            now += dt
            s = d[j]
            if s == 0xFF:
                ln, j2 = vlq_read(d, j + 2)
                if d[j + 1] == 0x51:
                    tempi.append((now, int.from_bytes(d[j2:j2 + 3], 'big')))
                j = j2 + ln
                continue
            if s in (0xF0, 0xF7):
                ln, j2 = vlq_read(d, j + 1)
                j = j2 + ln
                continue
            if s & 0x80:
                run = s
                j += 1
            kind, ch = run >> 4, run & 15
            a = d[j:j + (1 if kind in (12, 13) else 2)]
            j += len(a)
            if kind == 9 and a[1]:
                held.setdefault((ch, a[0]), []).append(now)
            elif kind == 8 or kind == 9:
                st = held.get((ch, a[0]))
                if st:
                    notes.append((st.pop(0), now, ch, a[0], tr))
            elif kind == 12:
                progs.append((now, ch, a[0], tr))
        i = end
    return notes, progs, sorted(tempi), tpq


def thin(spec, notes, progs, tempi, tpq):
    lo, hi = (x * tpq for x in spec.get('beats', (0, 1 << 20)))
    chan = spec.get('chan')
    rank = {c: r for r, c in enumerate(spec['keep'])}
    pick = spec.get('pick', {})
    parts = {}
    for st, en, ch, k, tr in notes:
        if chan is not None:
            if tr not in chan:
                continue
            ch = chan[tr]
        if ch not in rank or not lo <= st < hi:
            continue
        parts.setdefault(ch, []).append([st - lo, min(en, hi) - lo, k])
    out = []
    for ch, ns in parts.items():
        ns.sort()
        mono = []
        for n in ns:                        # a chord: one note of it
            if mono and n[0] - mono[-1][0] <= 2:
                if ch == DRUM or pick.get(ch, 'high') == 'low':
                    better = n[2] < mono[-1][2]     # (the kick before a hat)
                else:
                    better = n[2] > mono[-1][2]
                if better:
                    mono[-1] = n
                continue
            if mono and mono[-1][1] > n[0]:     # one note at a time
                mono[-1][1] = n[0]
            mono.append(n)
        for st, en, k in mono:
            if ch == DRUM:
                en = st + tpq // 8
            if en - st > 0:
                out.append([st, en, ch, k])
    out.sort(key=lambda n: (n[0], rank[n[2]]))
    kept, sounding, dropped = [], [], 0
    for n in out:                           # three at once, by rank
        sounding = [m for m in sounding if m[1] > n[0]]
        if len(sounding) >= VOICES:
            low = max(sounding, key=lambda m: rank[m[2]])
            if rank[low[2]] <= rank[n[2]]:
                dropped += 1
                continue
            low[1] = n[0]
            sounding.remove(low)
        sounding.append(n)
        kept.append(n)
    gap = max(1, tpq // 16)                 # each note ends a little early:
    for n in kept:                          #  MIDIPLAY then frees its voice
        if n[2] != DRUM:                    #  before a note on at that tick
            n[1] = max(n[0] + 1, n[1] - gap)    # in another track
    kept = [n for n in kept if n[1] > n[0]]
    tempo0 = [t for t in tempi if t[0] <= lo][-1:] or [(0, 500000)]
    tmp = [(0, tempo0[0][1])] + [(t - lo, u) for t, u in tempi if lo < t < hi]
    prog = dict(spec.get('programs', {}))
    for t, ch, p, tr in sorted(progs):
        if chan is not None:
            ch = chan.get(tr)
        if ch in rank and ch not in spec.get('programs', {}) and (t <= lo or ch not in prog):
            prog[ch] = p
    return kept, tmp, prog, dropped, hi - lo


def write(path, spec, kept, tmp, prog, tpq):
    def meta(kind, b):
        return b'\xff' + bytes([kind]) + vlq(len(b)) + b

    def track(events):
        events.sort(key=lambda e: (e[0], e[1]))
        body, now = bytearray(), 0
        for t, _, b in events:
            body += vlq(t - now) + b
            now = t
        body += b'\x00\xff\x2f\x00'
        return b'MTrk' + struct.pack('>I', len(body)) + bytes(body)

    chunks = [track([(0, 0, meta(3, spec['title'].encode()))] +
                    [(t, 1, meta(0x51, u.to_bytes(3, 'big'))) for t, u in tmp])]
    for ch in sorted({n[2] for n in kept}):
        ev = [(0, 0, meta(3, spec['names'][ch].encode()))]
        if ch in prog:
            ev.append((0, 1, bytes([0xC0 | ch, prog[ch]])))
        for st, en, c, k in kept:
            if c == ch:
                ev.append((st, 3, bytes([0x90 | ch, k, 100])))
                ev.append((en, 2, bytes([0x80 | ch, k, 0])))
        chunks.append(track(ev))
    open(path, 'wb').write(b'MThd' + struct.pack('>IHHH', 6, 1, len(chunks), tpq) + b''.join(chunks))


def main():
    name, src, dst = sys.argv[1:4]
    spec = SPECS[name]
    notes, progs, tempi, tpq = read(src)
    kept, tmp, prog, dropped, _ = thin(spec, notes, progs, tempi, tpq)
    write(dst, spec, kept, tmp, prog, tpq)
    print(f'{name}: {len(kept)} notes kept, {dropped} left out', file=sys.stderr)


if __name__ == '__main__':
    main()
