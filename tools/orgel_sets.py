#!/usr/bin/env python3
"""ORGEL's examples, data/orgel/*.org64 (docs/ORGEL.md, The examples): fourteen
files of patterns to play over, our own, written here as notes.

    python3 tools/orgel_sets.py [--list]

A pattern: steps with a space between: a note (c2, eb3, f#3; c4 = 60, the
middle C), `.` a rest, `-` a tie. Eight at most a file, and a song of up to 64
of them (longer()). The ten setups are made alike in every file (setups()), so C= + 1
to 0 mean the same everywhere, with the file's sounds (GM.IN64's numbers)."""
import os, sys
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'data', 'orgel')
PIANO, MAN, BASSES, JANKO, HARMONY = range(5)
COUPLE, UNISON, ARP, HOLD, SLIDE = 1, 2, 4, 8, 16
UP, DOWN, UPDN, PLAYED, RND, CHORD = range(6)
R4, R4T, R8, R8T, R16, R16T, R32, R32T = range(8)
LOWER, UPPER = 1, 0                     # (the fields' order)


def note(t):
    if t in '.-':
        return '.-'.index(t)
    n = {'c': 0, 'd': 2, 'e': 4, 'f': 5, 'g': 7, 'a': 9, 'b': 11}[t[0]]
    n += {'#': 1, 'b': -1}.get(t[1], 0)
    n += 12 * (int(t[-1]) + 1)
    assert 24 <= n <= 108, t
    return n


def setup(lay, flags, low, up, arp, tempo, seq, rhythm, split=0, mix=(0, 0, 0)):
    """low, up: (sound, octave, volume, SIDs); arp: who, order, octaves, rate,
    gate; seq: who, rate, gate, swing, song, transposed;
    rhythm: the drums' (0 ROCK ...), a fill every 8 bars; mix: SYNTH, ARP (the
    sequence too), DRUMS: steps down from full"""
    b = bytes([lay, flags, split, 0, *low, rhythm, 2, 0, 0, *up, *mix, 0, *arp, tempo, *seq])
    assert len(b) == 32
    return b


def setups(bass, leads, rhythm, tempo, rate, gate=5, swing=0, flags=0, arp=(UPDN, 2, R16, 5), lo=2, mix=(0, 0, 0)):
    """the ten: bass (three sounds: the sequence's), leads (four: yours)"""
    A, B, ALL = 0x55, 0xAA, 0xFF
    q = lambda who=LOWER, r=rate, g=gate, song=1, tr=1: (who, r, g, swing, song, tr)
    ar = (UPPER,) + arp
    low = lambda s, v=15: (s, lo, v, A)
    up = lambda s, o=4, v=15: (s, o, v, B)
    return [
        setup(MAN, flags, low(bass[0]), up(leads[0]), ar, tempo, q(), rhythm, mix=mix),                          # 1 the song; the lower keys move it
        setup(MAN, flags, low(bass[1]), up(leads[1]), ar, tempo, q(), rhythm, mix=mix),                          # 2 other sounds
        setup(MAN, flags | ARP | HOLD, low(bass[0], 14), up(leads[2], 4, 12), ar, tempo, q(), rhythm, mix=mix),  # 3 the arpeggio of a chord over it
        setup(PIANO, flags, low(bass[0]), (leads[0], 3, 15, B), ar, tempo, q(tr=0), rhythm, mix=mix),            # 4 the whole keyboard over it
        setup(MAN, flags | SLIDE, low(bass[2]), up(leads[3]), ar, tempo, q(song=0), rhythm, mix=mix),            # 5 one pattern, sliding
        setup(MAN, flags | UNISON, low(bass[1]), up(leads[1]), ar, tempo, q(g=3), rhythm, mix=mix),              # 6 short and fat
        setup(HARMONY, flags, low(bass[0]), (leads[2], 3, 12, B), ar, tempo, q(tr=0), rhythm, mix=mix),          # 7 chords over it
        setup(MAN, flags, low(bass[2]), up(leads[0]), ar, tempo, q(who=UPPER, song=0, tr=0), rhythm, mix=mix),   # 8 it on the upper sound; a bass below
        setup(HARMONY, flags | ARP | HOLD, low(bass[0]), (leads[2], 3, 13, B), ar, tempo, q(tr=0), rhythm, mix=mix),  # 9 the chords broken
        setup(PIANO, flags | COUPLE, (bass[1], lo + 1, 13, A), (leads[3], 3, 15, B), ar, tempo, q(tr=0), rhythm, mix=mix),  # 0 two sounds on every key
    ]


# name: (what it is, the patterns, the song, the setups)
SETS = {
 'acid': ('sixteenths in A, for sliding', [
    'a1 a1 a2 . a1 c2 . a1 g1 . a1 a2 . e2 d2 c2',
    'a1 . a1 a2 a1 . eb2 d2 a1 a2 . a1 g2 - e2 .',
    'f1 f1 f2 . f1 a1 . f1 g1 . g1 g2 . d2 b1 g1',
    'a1 a2 a1 a2 c2 c3 a1 . g1 g2 e1 e2 g1 . g#1 .',
    'a1 - - - . . a2 . a1 - - - g1 - g#1 -',
    'a1 . . a1 . . a2 . a1 . . c2 . b1 bb1 .',
    'd2 d2 d3 . d2 f2 . d2 e2 . e2 e3 . b2 g#2 e2',
    'a1 a1 a1 a2 a1 a1 g2 a1 a1 e2 a1 a1 eb2 a1 d2 c2'],
    '1121334512677845', setups((38, 39, 87), (81, 80, 90, 62), 1, 126, R16, 6)),
 'berlin': ('long rows of 16, 12, 10 and 14 steps in E', [
    'e2 e3 b2 e3 g2 e3 b2 d3 e2 e3 b2 e3 a2 g2 f#2 d2',
    'e2 b2 e3 g3 e3 b2 d2 a2 d3 f#3 d3 a2',
    'c2 g2 c3 e3 g3 e3 c3 g2 d3 b2',
    'a1 e2 a2 c3 e3 c3 a2 e2 b1 f#2 b2 d3 f#3 d3 b2 f#2',
    'e2 b2 g3 e3 b2 f#3 e3 e2 b2 a3 g3 f#3 d3 b2',
    'e2 . e3 e2 . b2 e2 . g3 . e2 f#3 . e2 d3 .',
    'c2 c3 g2 c3 e3 c3 g2 c3 d2 d3 a2 d3 f#3 d3 a2 d3',
    'e2 e2 e3 e2 e2 b2 e2 e2 g2 e2 e2 d3'],
    '1122553344116677', setups((39, 38, 81), (89, 80, 88, 85), 1, 112, R16, 4, arp=(UPDN, 3, R16T, 4))),
 'boogie': ('twelve bars in C, eight to the bar, swung', [
    'c2 e2 g2 a2 bb2 a2 g2 e2',
    'f2 a2 c3 d3 eb3 d3 c3 a2',
    'g2 b2 d3 e3 f3 e3 d3 b2',
    'c2 e2 g2 e2 g2 a2 b2 g2',
    'c2 c3 g2 c3 e2 c3 g2 c3',
    'f2 f3 c3 f3 a2 f3 c3 f3',
    'g2 g3 d3 g3 b2 g3 d3 g3',
    'c2 . eb2 e2 g2 . a2 g2'],
    '111122113214555566557658111122113214', setups((32, 33, 37), (0, 17, 3, 66), 5, 152, R8, 7, 3, arp=(PLAYED, 1, R8T, 5))),
 'funk': ('a clavinet and its gaps, in E', [
    'e2 . e3 d3 . e3 . g2 . a2 . b2 d3 . e3 .',
    'e2 e2 . e3 . d3 b2 . a2 . b2 . g2 g#2 . .',
    'a2 . a3 g3 . a3 . c3 . d3 . e3 g3 . a3 .',
    'b2 . b3 a3 . b3 . . a2 . a3 g3 . a3 . bb2',
    'e2 . . e2 . . e3 . . e2 . d3 . b2 bb2 a2',
    'e2 . g2 . e2 a2 . bb2 . b2 . d3 e3 . d3 b2',
    'c3 . c3 . b2 . b2 . bb2 . bb2 . a2 - g2 .',
    'e2 e3 . e2 e3 . e2 . g2 g3 . a2 a3 . b2 .'],
    '1212335146168127', setups((7, 36, 37), (16, 4, 28, 61), 3, 104, R16, 4, 1, arp=(RND, 2, R16, 3))),
 'seven': ('seven eighths, 2+2+3, a dance in D', [
    'd3 . a3 . eb3 . f#3 g3 a3 . g3 f#3 eb3 .',
    'd3 . d3 a3 bb3 a3 g3 f#3 g3 . f#3 . eb3 .',
    'g3 . d4 . c4 bb3 a3 . bb3 a3 g3 . f#3 .',
    'c3 . g3 . eb3 . f3 g3 f3 . eb3 d3 c3 .',
    'd3 a3 d4 a3 eb3 a3 d4 c4 bb3 a3 g3 f#3 eb3 d3',
    'd2 . d3 . d2 . d3 . d3 . a2 . c3 .',
    'g2 . g3 . g2 . g3 . g3 . d3 . f3 .',
    'd3 - - . eb3 - f#3 - - . g3 f#3 eb3 .'],
    '1122334412556718', setups((12, 107, 15), (21, 71, 105, 110), 18, 116, R16, 6, lo=3, arp=(UP, 2, R16, 6))),
 'fair': ('a waltz for a merry-go-round, in C', [
    'c3 . e4 g4 e4 .',
    'b2 . d4 g4 d4 .',
    'a2 . c4 f4 c4 .',
    'g2 . b3 f4 d4 .',
    'e4 - g4 - c5 - b4 - a4 - g4 - a4 - f4 - a4 - g4 - - - e4 -',
    'd4 - f4 - b4 - a4 - g4 - f4 - e4 - f4 - d4 - c4 - - - . .',
    'c4 e4 g4 c5 g4 e4 b3 d4 g4 b4 g4 d4',
    'a3 c4 f4 a4 f4 c4 g3 b3 d4 f4 d4 b3'],
    '1122334456117856', setups((82, 10, 19), (20, 75, 9, 21), 8, 168, R8, 6, lo=3, arp=(UP, 2, R8, 5))),
 'arcade': ('broken chords of an old game: Am F C G', [
    'a3 c4 e4 a4 e4 c4 a3 c4 e4 a4 c5 a4 e4 c4 e4 c4',
    'f3 a3 c4 f4 c4 a3 f3 a3 c4 f4 a4 f4 c4 a3 c4 a3',
    'c4 e4 g4 c5 g4 e4 c4 e4 g4 c5 e5 c5 g4 e4 g4 e4',
    'g3 b3 d4 g4 d4 b3 g3 b3 d4 g4 b4 g4 d4 b3 d4 b3',
    'a2 a3 a2 a3 a2 a3 g3 a3 f2 f3 f2 f3 f2 f3 e3 f3',
    'c3 c4 c3 c4 c3 c4 b3 c4 g2 g3 g2 g3 g2 g3 b3 d4',
    'a4 . e4 . c4 . e4 a4 . b4 . c5 . b4 a4 .',
    'd4 f4 a4 d5 a4 f4 d4 f4 e4 g#4 b4 e5 b4 g#4 e4 g#4'],
    '1234123455667878', setups((80, 87, 82), (81, 84, 80, 99), 2, 150, R16, 5, lo=3, arp=(UP, 3, R16, 5))),
 'rain': ('few notes, in rows of 23, 19, 29 and 15 steps', [
    'c4 . . g4 . . . e4 . d5 . . . a4 . . g4 . . . d4 . .',
    'e4 . . . c5 . g4 . . . . a4 . . d4 . . g4 .',
    'a3 . . e4 . . g4 . . . c5 . . . . d5 . . e4 . . . a4 . . g4 . . .',
    'c4 g4 d5 a4 e5 . . . . . . . a4 . . .',
    'c3 - - - - - . . g3 - - - - - . .',
    'a2 - - - - - . . e3 - - - - - . .',
    'f3 - - - . . c4 . . . d4 . . . . .',
    'e5 . d5 . . c5 . . a4 . . . g4 . . . . . . . . .'],
    '1213124813567812', setups((11, 14, 98), (89, 91, 46, 79), 15, 84, R16, 8, lo=3, arp=(RND, 2, R16, 4))),
 'balkan': ('seven eighths, 2+2+3, a brass band in D', [
    'd2 . a2 . d2 . a2 . d2 . a2 . a2 .',
    'c2 . g2 . c2 . g2 . eb2 . g2 . g2 .',
    'd3 eb3 f#3 . g3 f#3 a3 . g3 f#3 g3 f#3 eb3 .',
    'a3 . bb3 a3 g3 . a3 g3 f#3 . g3 f#3 eb3 d3',
    'd4 c4 bb3 a3 bb3 . a3 g3 f#3 g3 a3 . a3 .',
    'g3 a3 bb3 . a3 g3 f#3 . eb3 f#3 g3 f#3 eb3 d3',
    'c3 d3 eb3 . d3 c3 bb2 . c3 . eb3 . f#3 .',
    'd3 - - - f#3 a3 d4 - - - . . . .'],
    '1133443355667718', setups((58, 21, 32), (56, 71, 21, 110), 18, 132, R16, 6, lo=3, arp=(UPDN, 2, R16, 5), mix=(0, 1, 1))),
 'arabic': ('a caravan in D, its second step low, its third high', [
    'd2 . d3 . . a2 d3 . d2 . a2 . d3 . c3 .',
    'd3 eb3 f#3 g3 f#3 eb3 d3 . d3 eb3 f#3 a3 g3 f#3 eb3 d3',
    'a3 - bb3 a3 g3 - a3 g3 f#3 - g3 f#3 eb3 - d3 .',
    'a3 bb3 c4 d4 c4 bb3 a3 . bb3 a3 g3 f#3 g3 - - .',
    'd4 - . c#4 d4 eb4 d4 c#4 bb3 - a3 . g3 f#3 eb3 .',
    'g2 . g3 . . d3 g3 . g2 . d3 . bb2 . a2 .',
    'eb3 f#3 g3 a3 g3 f#3 eb3 d3 c3 d3 eb3 f#3 eb3 d3 c3 d3',
    'd3 - - - a2 - d3 - - - . . . . . .'],
    '1122336644557718', setups((24, 15, 104), (111, 68, 46, 110), 19, 104, R16, 7, flags=SLIDE, lo=3, arp=(PLAYED, 2, R16, 5), mix=(0, 1, 1))),
 'gigue': ('a gigue in G, twelve eighths to the bar', [
    'g3 b3 d4 g4 d4 b3 c4 e4 g4 e4 d4 c4',
    'd4 b3 g3 a3 b3 c4 d4 - g3 g3 - .',
    'd3 f#3 a3 d4 a3 f#3 g3 b3 d4 g4 - d4',
    'e4 c4 a3 d4 b3 g3 c4 a3 f#3 g3 - .',
    'e3 g3 b3 e4 b3 g3 a3 c4 e4 a4 e4 c4',
    'd#4 b3 f#3 a3 g3 f#3 e3 g3 b3 e4 - .',
    'g2 - g3 d3 - b2 c3 - e3 d3 - d2',
    'd4 c4 b3 a3 g3 f#3 g3 d3 b2 g2 - .'],
    '1212343456563478', setups((6, 45, 42), (74, 110, 6, 68), 11, 132, R8T, 7, lo=3, arp=(UP, 2, R8T, 6), mix=(0, 1, 3))),
 'breakbeat': ('a deep bass and chopped chords in F minor', [
    'f1 - - . f1 . ab1 . . . f1 - c2 . eb2 .',
    'db2 - - . db2 . f1 . . . ab1 - bb1 . c2 .',
    'f1 . f2 f1 . . eb2 . f1 . . c2 . b1 bb1 ab1',
    'f1 - - - - - - . ab1 - - - bb1 - c2 -',
    'c4 . . c4 . . c4 . eb4 . . c4 . . bb3 .',
    'f3 c4 eb4 ab4 g4 eb4 c4 ab3 f3 c4 eb4 bb4 ab4 g4 eb4 c4',
    'f2 . . f2 . . f2 . . . f3 . eb3 . c3 .',
    'bb1 - . bb1 . f2 . ab2 . . bb1 . c2 - e2 .'],
    '1121334412587856', setups((38, 39, 87), (4, 16, 55, 80), 2, 144, R16, 7, arp=(UPDN, 2, R16, 4), mix=(1, 0, 0))),
 'waltz': ('a waltz in A minor, bass and chord, then its tune', [
    'a2 - e4 . c4 . e2 - e4 . c4 .',
    'd3 - f4 . a4 . a2 - f4 . d4 .',
    'e2 - g#3 . d4 . b2 - g#3 . e4 .',
    'f2 - c4 . a3 . c3 - g3 . e4 .',
    'e4 - - a4 - b4 c5 - - b4 - a4',
    'g#4 - - b4 - d5 c5 - b4 a4 - .',
    'f4 - a4 d5 - c5 b4 - g#4 e4 - .',
    'a3 c4 e4 a4 e4 c4 a3 - - - . .'],
    '1123143156575678112314315657567811234318', setups((21, 0, 48), (40, 21, 48, 73), 8, 156, R8, 6, lo=3, arp=(UP, 2, R8, 6), mix=(0, 1, 1))),
 'reggae': ('a round bass in A minor that leaves holes', [
    'a1 - . . a1 . c2 . . . e2 - d2 . c2 .',
    'd2 - . . d2 . f2 . . . a2 - g2 . f2 .',
    'e2 - . . e2 . g2 . . . b1 - d2 . e2 .',
    'a1 . . . a1 - - . g1 . a1 . c2 - - .',
    'a3 . e4 . . . e4 . . . e4 . . c4 e4 .',
    'c4 . a3 e4 . a3 c4 . c4 . a3 e4 . a3 c4 .',
    'e4 - - g4 a4 - - . c5 - a4 - g4 e4 - .',
    'd4 - f4 - e4 - d4 - c4 - - a3 - - - .'],
    '1111221111334444112255667878123411227878', setups((33, 38, 32), (22, 16, 18, 28), 17, 76, R16, 6, 1, arp=(UPDN, 1, R8, 3), mix=(0, 1, 1))),
}


def longer(song):
    """a song of 16 as 32: its second half again, then from the start"""
    return song + song[8:] + song[:8] if len(song) == 16 else song


SONG_AT = 24 + 32 + 256         # in both files: the head, what plays, the eight

# the meters (docs/ORGEL.md, The meter), where not 4/4: the same for all eight
METERS = {'fair': 1, 'waltz': 1, 'seven': 5, 'balkan': 5}


def meter(d, name):
    """in bits 4 to 6 of the song's first eight bytes"""
    m = METERS.get(name, 0) << 4
    return d[:SONG_AT] + bytes(b | m for b in d[SONG_AT:SONG_AT + 8]) + d[SONG_AT + 8:]


def build(name):
    what, pats, song, sets = SETS[name]
    P = [[note(t) for t in p.split()] for p in pats]
    assert len(P) == 8 and all(1 <= len(p) <= 64 and p[0] > 1 for p in P), name
    s = [int(c) for c in longer(song)]
    assert 1 <= len(s) <= 64 and all(1 <= i <= 8 for i in s), name
    d = b'ORG3' + bytes([10, 1, 0, 1]) + b'GM.IN64'.ljust(16, b'\0') + sets[0] + b''.join(sets[:8])
    d += bytes(s).ljust(64, b'\0') + bytes(len(p) for p in P) + b''.join(bytes(p).ljust(64, b'\0') for p in P)
    d += b''.join(sets[8:])             # 9 and 0: at the end
    assert len(d) == 960
    return meter(d, name)


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for n in SETS:
        open(os.path.join(OUT, n + '.org64'), 'wb').write(build(n))
        if '--list' in sys.argv:
            print('%-10s %s' % (n, SETS[n][0]))
