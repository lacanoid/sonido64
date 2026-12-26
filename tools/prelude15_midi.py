#!/usr/bin/env python3
"""PRELUDE15MIX.MID: Bach's prelude 15 (WTC I, BWV 860, Mutopia's file) with
the instruments changing all the time (the user, 2026-12-26: "make a version
of bach's prelude 15 which we already have but change instruments a lot while
playing it"). The notes are the file's own; only program changes are put in.

    python3 tools/prelude15_midi.py data/midi/test/prelude15.mid OUT.mid

PLAN: a line a bar (24/16, 1536 ticks), the right hand's programs and the
left's (GM numbers from 0), each list dividing the bar evenly: one or two a
bar, four in bars 13-18. Synth leads over synth basses (the user,
2026-12-27: "prefer synth like sounds"), each next to the one before (and
2026-12-26: "use more similar instuments, so that changes are more
subtle"): in GM.IN64 the pulses, square, calliope and chiff, ever narrower,
then the saws, charang, saw and bass + lead, and back. No fat sounds (they
take a second voice): three notes at once, one SID plays it (but the last
chord, four in Bach).
"""
import struct
import sys

BAR = 1536
PLAN = [
    ([80], [39]),                                   # 1 square lead; synth bass 2
    ([80, 82], [39]),                               # calliope
    ([82, 80], [39]),
    ([82, 83], [39]),                               # chiff
    ([83, 82], [39]),
    ([83], [39, 38]),                               # synth bass 1
    ([83, 84], [38]),                               # charang: the saws
    ([84, 81], [38]),                               # saw lead
    ([81, 87], [38]),                               # bass + lead
    ([87, 81], [38, 87]),                           # 10
    ([81, 84], [87, 38]),
    ([84, 83], [38, 39]),                           # the pulses again
    ([83, 82, 80, 82], [39]),                       # 13 four a bar
    ([83, 84, 83, 82], [39, 38]),
    ([83, 84, 81, 84], [38, 87]),
    ([87, 81, 84, 81], [87, 38]),
    ([84, 83, 84, 83], [38, 39, 38, 39]),           # 17 the left too
    ([82, 83, 82, 80], [39, 38, 38, 39]),
    ([80], [39]),                                   # 19 as it began
]
NAMES = {1: b'RIGHT HAND', 2: b'LEFT HAND'}


def varlen(n):
    out = [n & 127]
    while n := n >> 7:
        out.insert(0, n & 127 | 128)
    return bytes(out)


def events(d):
    """A track's events: (tick, bytes), running status written out."""
    q = t = status = 0
    out = []

    def var():
        nonlocal q
        n = 0
        while True:
            b = d[q]
            q += 1
            n = n << 7 | b & 127
            if b < 128:
                return n
    while q < len(d):
        t += var()
        if d[q] >= 128:
            status = d[q]
            q += 1
        s = q
        if status in (0xFF, 0xF0, 0xF7):
            q += status == 0xFF
            n = var()
            q += n
        else:
            q += 1 if status >> 4 in (12, 13) else 2
        out.append((t, bytes([status]) + d[s:q]))
    return out


def main(src, dst):
    d = open(src, 'rb').read()
    out, p = d[:14], 14
    for k in range(struct.unpack('>H', d[10:12])[0]):
        n = struct.unpack('>I', d[p + 4:p + 8])[0]
        ev = events(d[p + 8:p + 8 + n])
        p += 8 + n
        # at one tick: the notes off, the programs, the notes on
        key = lambda e: (e[0], 3 if e[1][:2] == b'\xff\x2f' else
                         0 if e[1][0] == 0xFF else
                         2 if e[1][0] >> 4 == 9 and e[1][2] else 1)
        if k in NAMES:
            ch = next(e[0] & 15 for _, e in ev if e[0] >> 4 == 9)
            ev = [(t, b'\xff\x03' + varlen(len(NAMES[k])) + NAMES[k]
                   if e[:2] == b'\xff\x03' else e) for t, e in ev]
            ev.sort(key=key)
            now = None
            for bar, hands in enumerate(PLAN):
                progs = hands[k - 1]
                for i, pr in enumerate(progs):
                    if pr != now:
                        ev.append((bar * BAR + i * BAR // len(progs),
                                   bytes([0xC0 | ch, pr])))
                    now = pr
            ev.sort(key=lambda e: (e[0], 1.5 if e[1][0] >> 4 == 12
                                   else key(e)[1]))
        body, last = b'', 0
        for t, e in ev:
            body += varlen(t - last) + e
            last = t
        out += b'MTrk' + struct.pack('>I', len(body)) + body
    open(dst, 'wb').write(out)


if __name__ == '__main__':
    main(*sys.argv[1:])
