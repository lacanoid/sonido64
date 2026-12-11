#!/usr/bin/env python3
"""Write short pieces by J. S. Bach as standard MIDI files (type 0),
examples for a MIDI player (docs/MIDI.md).

    bach_midi.py prelude OUT.mid    the Prelude in C major, BWV 846

The notes are written here from the score (public domain), not taken
from other MIDI files. Two channels: 1 the right hand, 2 the left.
Type 0, 96 ticks a quarter note: small and simple to read on a C64.
"""
import struct, sys

TPQ = 96
NOTE = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}


def key(name):
    """'C4' = 60, 'F#3', 'Bb2', 'Eb4', 'C#5'."""
    n = NOTE[name[0]]
    i = 1
    while name[i] in '#b':
        n += 1 if name[i] == '#' else -1
        i += 1
    return 12 * (int(name[i:]) + 1) + n


def vlq(n):
    out = [n & 0x7F]
    n >>= 7
    while n:
        out.append(0x80 | (n & 0x7F))
        n >>= 7
    return bytes(reversed(out))


def smf(notes, tempo_bpm, title, timesig):
    """notes: (start tick, length in ticks, channel 0-15, key, velocity)."""
    ev = []
    for t, d, ch, k, v in notes:
        ev.append((t, 1, bytes([0x90 | ch, k, v])))
        ev.append((t + d, 0, bytes([0x80 | ch, k, 0])))   # offs first
    ev.sort(key=lambda e: (e[0], e[1]))
    trk = bytearray()
    t_name = title.encode('ascii')
    trk += b'\x00\xff\x03' + vlq(len(t_name)) + t_name
    num, den = timesig
    trk += b'\x00\xff\x58\x04' + bytes([num, {2: 1, 4: 2, 8: 3}[den], 24, 8])
    us = round(60_000_000 / tempo_bpm)
    trk += b'\x00\xff\x51\x03' + us.to_bytes(3, 'big')
    trk += b'\x00\xc0\x00\x00\xc1\x00'          # piano on both channels
    now = 0
    run = None
    for t, _, data in ev:
        trk += vlq(t - now)
        now = t
        if data[0] == run:                     # running status
            trk += data[1:]
        else:
            trk += data
            run = data[0]
    trk += b'\x00\xff\x2f\x00'
    return (b'MThd' + struct.pack('>IHHH', 6, 0, 1, TPQ) +
            b'MTrk' + struct.pack('>I', len(trk)) + bytes(trk))


# --- the Prelude in C major, BWV 846 (Well-Tempered Clavier, book 1) -------
# Bars 1-32 are one figure on a chord of five notes: the bass held for a
# half note, the next note held from the second sixteenth, the top three
# broken twice; each bar has the half-bar figure twice.
PRELUDE = """
C4 E4 G4 C5 E5 | C4 D4 A4 D5 F5 | B3 D4 G4 D5 F5 | C4 E4 G4 C5 E5
C4 E4 A4 E5 A5 | C4 D4 F#4 A4 D5 | B3 D4 G4 D5 G5 | B3 C4 E4 G4 C5
A3 C4 E4 G4 C5 | D3 A3 D4 F#4 C5 | G3 B3 D4 G4 B4 | G3 Bb3 E4 G4 C#5
F3 A3 D4 A4 D5 | F3 Ab3 D4 F4 B4 | E3 G3 C4 G4 C5 | E3 F3 A3 C4 F4
D3 F3 A3 C4 F4 | G2 D3 G3 B3 F4 | C3 E3 G3 C4 E4 | C3 G3 Bb3 C4 E4
F2 F3 A3 C4 E4 | F#2 C3 A3 C4 Eb4 | Ab2 F3 B3 C4 D4 | G2 F3 G3 B3 D4
G2 E3 G3 C4 E4 | G2 D3 G3 C4 F4 | G2 D3 G3 B3 F4 | G2 Eb3 A3 C4 F#4
G2 E3 G3 C4 G4 | G2 D3 G3 C4 F4 | G2 D3 G3 B3 F4 | C2 C3 G3 Bb3 E4
"""
# The last three bars: a pedal C with free figures over it, then the chord.
PRELUDE_CODA = [
    ('C2 C3', 'F3 A3 C4 F4 C4 A3 C4 A3 F3 A3 F3 D3 F3 D3'),
    ('C2 B2', 'G4 B4 D5 F5 D5 B4 D5 B4 G4 B4 D4 F4 E4 D4'),
]


def prelude():
    s16 = TPQ // 4
    notes = []
    bar = 0
    for chord in PRELUDE.replace('\n', '|').split('|'):
        k = [key(x) for x in chord.split()]
        if not k:
            continue
        t0 = bar * 16 * s16
        for half in (0, 8 * s16):
            t = t0 + half
            notes.append((t, 8 * s16, 1, k[0], 70))
            notes.append((t + s16, 7 * s16, 1, k[1], 64))
            for i, n in enumerate(k[2:] + k[2:]):
                notes.append((t + (2 + i) * s16, s16, 0, n, 80))
        bar += 1
    for held, run in PRELUDE_CODA:
        t0 = bar * 16 * s16
        for n in held.split():
            notes.append((t0, 16 * s16, 1, key(n), 70))
        for i, n in enumerate(run.split()):
            notes.append((t0 + (2 + i) * s16, s16, 0, key(n), 80))
        bar += 1
    t0 = bar * 16 * s16
    for n in 'C2 C3'.split():
        notes.append((t0, 16 * s16, 1, key(n), 70))
    for n in 'E4 G4 C5'.split():
        notes.append((t0, 16 * s16, 0, key(n), 80))
    return smf(notes, 66, 'Prelude in C, BWV 846', (4, 4))


if __name__ == '__main__':
    piece, out = sys.argv[1], sys.argv[2]
    data = {'prelude': prelude}[piece]()
    open(out, 'wb').write(data)
