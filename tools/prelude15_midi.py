#!/usr/bin/env python3
"""PRELUDE15MIX.MID: Bach's prelude 15 (WTC I, BWV 860, Mutopia's file) with
the instruments changing all the time (the user, 2026-12-26: "make a version
of bach's prelude 15 which we already have but change instruments a lot while
playing it"). The notes are the file's own; only program changes are put in.

    python3 tools/prelude15_midi.py data/midi/test/prelude15.mid OUT.mid

The sound follows the length of the notes (the user, 2026-12-27: "try
changing the instruments when the note length changes ... switch the
instruments back and forth a bit, so that they repeat and alternate"). The
piece has two figures, runs of 16ths and notes three times as long, and
the hands keep swapping them: each figure has a pair of sounds (RUNS,
LONG), so it keeps them as it goes from hand to hand. The two of a pair
take turns, a bar each, half a bar each from bar 13 on; the left hand has
the other one, so both hands never sound the same. All near a piano ("try
with pianos and piano like sounds"). No fat sounds (they take a second
voice): three notes at once, one SID plays it (but the last chord, four in
Bach).
"""
import struct
import sys

BAR = 1536
RUNS = (0, 6)               # grand piano, harpsichord (GM numbers from 0)
LONG = (4, 2)               # electric piano 1, electric grand
LAST = 18 * BAR             # the last chord: the grand piano


def sound(t, length, hand):
    """The program of a note at tick t (hand 0 right, 1 left)."""
    if t >= LAST:
        return RUNS[0]
    turn = t // BAR if t < 12 * BAR else t // (BAR // 2)
    return (LONG if length > BAR // 24 * 3 // 2 else RUNS)[(turn + hand) & 1]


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
            on, notes = {}, []
            for t, e in ev:
                if e[0] >> 4 == 9 and e[2]:
                    on[e[1]] = t
                elif e[0] >> 4 in (8, 9) and e[1] in on:
                    notes.append((on[e[1]], t - on.pop(e[1])))
            now = None
            for t, length in sorted(notes):
                pr = sound(t, length, k - 1)
                if pr != now:
                    ev.append((t, bytes([0xC0 | ch, pr])))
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
