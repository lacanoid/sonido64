#!/usr/bin/env python3
"""HARMONIC's examples, data/harmonic/*.har64 (docs/HARMONIC.md, The
examples): fourteen files of patterns to play over, our own, written as in
orgel_sets.py; the setups are made alike in every file, so C= + 1 to 0 mean
the same everywhere. The instruments are the built-in ones
(harmonic_regs.py), with the file's own three as YOUR OWN 1 to 3.

    python3 tools/harmonic_sets.py [--list]"""
import os, re, sys
from orgel_sets import *
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
OUT = os.path.join(ROOT, 'data', 'harmonic')
from harmonic_regs import NAMES, INST, reg_bytes
O1, O2, O3 = 'YOUR OWN 1', 'YOUR OWN 2', 'YOUR OWN 3'


def reg(bars, shape):
    """bars: 9 flues, 7 solo stops; shape: 9 of the envelope, 7 of the filter:
    a level (0-8) each; two a byte"""
    d = [int(c) for c in (bars + shape).replace(' ', '')]
    assert len(d) == 32 and max(d) <= 8, bars
    return reg_bytes(d)


def sets_of(bass, leads, rhythm, tempo, rate, **k):
    n = NAMES.index
    return setups([n(b) for b in bass], [n(l) for l in leads], rhythm, tempo, rate, **k)


# name: (what it is, the patterns, the song, the setups, its own registrations)
SETS = {
 'orbit': ('rows of 16, 12 and 10 steps in C minor, never quite together', [
    'c2 g2 c3 eb3 g3 eb3 c3 g2 c2 g2 bb2 d3 g3 d3 bb2 g2',
    'ab1 eb2 ab2 c3 eb3 c3 ab2 eb2 bb1 f2 bb2 d3',
    'f2 c3 f3 ab3 c4 ab3 g3 f3 eb3 c3',
    'c3 . g3 . . d4 . . eb4 . . g3 . bb3 . .',
    'g2 d3 g3 bb3 d4 bb3 g3 d3 f2 c3 f3 a3 c4 a3 f3 c3',
    'c2 c3 c2 c3 g2 g3 c2 c3 eb2 eb3 c2 c3 bb2 bb3 g2 g3',
    'c3 - - - - . g3 - - - - . bb3 - - . . .',
    'c4 g3 eb4 g3 d4 g3 bb3 g3 c4 g3 g4 eb4'],
    '1122334466558817', sets_of(('SEQUENCE PLUCK', O1, 'ELECTRO BASS'), ('STARDUST PAD', 'ADDITIVE LEAD', 'CRYSTAL BELLS', O2), 1, 108, R16, gate=5, arp=(UPDN, 3, R16T, 4)),
    (('800600000 0000005', '036202001 1246400'), ('008050300 0040000', '300401303 1430034'), ('008000000 0500080', '020200000 0000000'))),
 'machine': ('octaves in A minor, a motor with a filter', [
    'a1 a2 a1 a2 a1 a2 g1 g2', 'f1 f2 f1 f2 f1 f2 e1 e2', 'd2 d3 d2 d3 d2 d3 c2 c3', 'e1 e2 e1 e2 g#1 g#2 b1 b2',
    'a1 a1 a2 a1 c2 a1 a2 g1 a1 a1 a2 a1 e2 d2 c2 g1', 'g1 g2 . g2 b1 b2 . b2', 'a1 . a2 a1 . a2 g2 e2', 'f1 f2 g1 g2 a1 a2 b1 c2'],
    '1234123455637781', sets_of(('BASS PULSE', O1, 'ELECTRO BASS'), ('SOLINA SKY', 'MAGNETIC BRASS', 'SEQUENCE PLUCK', O2), 1, 124, R8, gate=4),
    (('800000000 8000000', '034000001 1147300'), ('008060000 0060300', '010200202 1332400'), ('000000000 0085600', '200301203 1430450'))),
 'crystal': ('glass in fifths, sevenths going by', [
    'd4 a4 d5 e5 a4 d4', 'c4 g4 c5 e5 g4 c4', 'bb3 f4 a4 d5 a4 f4', 'a3 e4 g4 c5 g4 e4',
    'd3 . . a3 . . e4 . . a3 . .', 'g3 d4 a4 b4 d5 b4 a4 d4', 'd5 . a4 . . e5 . . d5 . . .', 'f3 c4 g4 a4 c5 e5 c5 a4 g4 c4'],
    '1122334455668877', sets_of(('GLASS HARMONICS', 'CRYSTAL BELLS', O1), ('RING OF ICE', 'GLASS HARMONICS', 'TUBULAR', O2), 4, 96, R16, gate=8, lo=3, arp=(RND, 3, R16, 6)),
    (('008000604 0000000', '058601000 0000000'), ('000806040 0000040', '047510010 0000000'), ('008040605 0000000', '400660002 0000000'))),
 'neon': ('eighths and gaps in E minor, for night drives', [
    'e2 e2 . e2 e2 . e2 g2', 'c2 c2 . c2 c2 . c2 e2', 'g2 g2 . g2 g2 . g2 b2', 'd2 d2 . d2 d2 . d2 f#2',
    'e2 e3 e2 e2 d3 e2 b2 e2 e2 e3 e2 e2 g3 e2 f#3 d3', 'a1 a1 . a1 c2 . b1 a1', 'e3 . b3 . g3 . f#3 g3 . d3 . . e3 . . .', 'b1 b1 . b1 d#2 . f#2 a2'],
    '1234123462681577', sets_of(('ELECTRO BASS', O1, 'BASS PULSE'), ('ADDITIVE LEAD', 'SAW ENSEMBLE', 'PERCUSSIVE', O2), 0, 112, R8, gate=5),
    (('608030000 6000000', '032102001 1246300'), ('008008000 0008000', '010200332 1541300'), ('006050400 0800000', '100200203 1430430'))),
 'signal': ('blips and rests, five against four', [
    'c4 . c5 . g4', 'c4 . . eb5 . bb4 .', 'g3 g4 . d5 . .  f4 . g4', 'c3 . . c3 . c3 . . eb3 . c3 . . bb2 . .',
    'c5 . . . . g5 . . . . .', 'ab3 . ab4 . eb4', 'bb3 . bb4 . f4', 'c4 eb4 g4 c5 eb5 g5 c6 . . . . . .'],
    '1112226677334458', sets_of(('PERCUSSIVE', 'METAL VOICE', O1), ('LASER LEAD', 'METAL VOICE', 'RING OF ICE', O2), 2, 118, R16, gate=3, lo=3, arp=(RND, 3, R32, 3)),
    (('000080000 0000080', '027101040 2445200'), ('000800080 0800000', '010100071 3260056'), ('800000008 0000000', '025100080 0000000'))),
 'tides': ('slow notes under blooming chords, in D', [
    'd2 - - - - - - - a2 - - - - - - .', 'bb1 - - - - - - - f2 - - - - - - .', 'g2 - - - - - - - d3 - - - - - - .', 'a1 - - - - - - - e2 - - - g2 - - .',
    'd3 a3 e4 f4 a4 f4 e4 a3', 'bb2 f3 c4 d4 f4 d4 c4 f3', 'd3 - - - f3 - - - e3 - - - c3 - - .', 'g2 d3 a3 bb3 d4 bb3 a3 d3'],
    '1234123456587771', sets_of(('SLOW FILTER', 'BLOOM', O1), ('BLOOM', 'DIGITAL CHOIR', 'FADING STARS', O2), 4, 72, R8, gate=8, arp=(UP, 3, R16, 7)),
    (('807060504 0000000', '300770102 0000000'), ('008060708 0050000', '500750304 1330033'), ('808000000 0078000', '400602003 1077802'))),
 'pulsar': ('one note and what the filter makes of it, in F', [
    'f2 f2 f2 f2 f2 f2 f2 f2', 'f2 f2 f3 f2 f2 eb3 f2 f2 c3 f2 f2 ab2 f2 bb2 f2 c3', 'db2 db2 db3 db2 db2 ab2 db2 db2', 'eb2 eb2 eb3 eb2 eb2 bb2 eb2 eb2',
    'f2 . f2 f3 . f2 . eb2', 'f1 f2 f3 f2 f1 f2 eb3 c3', 'f2 f2 ab2 f2 bb2 f2 c3 eb3 f3 eb3 c3 bb2', 'c2 c2 c3 c2 e2 c2 g2 bb2'],
    '1122334812567734', sets_of((O1, 'WOBBLE ORGAN', 'ELECTRO BASS'), ('RESONANT SWEEP', 'LASER LEAD', 'SEQUENCE PLUCK', O2), 1, 128, R16, gate=5, arp=(UPDN, 2, R16, 4)),
    (('808000000 8000000', '030101002 1360071'), ('800080008 0000500', '020300033 1267600'), ('008008000 0800000', '010100002 2560044'))),
 'comet': ('up and over in seven eights, in G', [
    'g2 d3 g3 bb3 d4 g4 d4', 'eb2 bb2 eb3 g3 bb3 eb4 bb3', 'f2 c3 f3 a3 c4 f4 c4', 'd2 a2 d3 f#3 a3 d4 c4',
    'g2 . g3 g2 . f3 .', 'c3 g3 c4 eb4 g4 c5 g4', 'g4 - f4 - d4 - - bb3 - c4 - d4 - .', 'bb2 f3 bb3 d4 f4 bb4 a4'],
    '1234123468645577', sets_of(('SEQUENCE PLUCK', 'BASS PULSE', O1), ('SPACE FLUTE', 'COSMIC CHOIR', 'FADING STARS', O2), 18, 120, R16, gate=5, arp=(UPDN, 2, R16, 5)),
    (('808000400 0000006', '036300010 1155400'), ('008000080 0040000', '200500452 1440022'), ('008080808 0000000', '050510500 0000000'))),
 'balkan': ('seven eighths, 2+2+3, a wedding in A minor', [
    'a2 . e3 . a2 . e3 . a2 . e3 . e3 .',
    'g2 . d3 . g2 . d3 . b2 . d#3 . f#3 .',
    'a3 b3 c4 b3 a3 . e4 . d#4 c4 b3 c4 b3 .',
    'e4 . f#4 e4 d#4 . e4 d#4 c4 b3 a3 . b3 .',
    'c4 b3 a3 . b3 a3 g3 . f#3 g3 a3 b3 c4 d#4',
    'e4 g4 f#4 e4 d#4 e4 c4 . b3 d#4 c4 b3 a3 .',
    'e3 a3 c4 e4 c4 a3 d#3 a3 c4 d#4 c4 a3 f#3 a3',
    'a3 - . a3 - . a3 a3 b3 - c4 - b3 -'],
    '1133445566773388', sets_of(('BASS PULSE', 'ACCORDION', O1), ('CLARINET', 'MUSETTE', 'ACCORDION', O2), 18, 138, R16, gate=6, lo=3, arp=(UPDN, 2, R16, 5), mix=(0, 1, 1)),
    (('806000000 8000000', '030002001 0000000'), ('008040000 0605000', '110100420 0000000'), ('008050300 0040000', '300401303 1430034'))),
 'arabic': ('a caravan in E, between two half steps', [
    'e2 . e3 . . b2 e3 . e2 . b2 . f3 . e3 .',
    'e3 f3 g#3 a3 b3 - a3 g#3 f3 - g#3 f3 e3 - - .',
    'b3 c4 b3 a3 g#3 a3 b3 . c4 d#4 c4 b3 a3 g#3 f3 .',
    'e4 - d#4 e4 f4 e4 d#4 c4 b3 - c4 b3 a3 g#3 a3 .',
    'a2 . a3 . . e3 a3 . a2 . e3 . g#2 . b2 .',
    'e4 . . e4 . . d#4 . c4 . . b3 . . a3 g#3',
    'g#3 b3 a3 g#3 f3 a3 g#3 f3 e3 g#3 f3 e3 d#3 f3 e3 .',
    'e3 - - - - - b2 - e3 - - - . . . .'],
    '1122335544667718', sets_of(('RUBBER BASS', 'CLAVINET', O1), ('OBOE SOLO', 'HARMONIUM', 'KALIMBA', O2), 19, 100, R16, gate=7, lo=3, flags=SLIDE, arp=(PLAYED, 2, R16, 5), mix=(0, 1, 1)),
    (('808000000 0000008', '040700001 0000000'), ('004080000 0800000', '110100430 1550000'), ('008000604 0000000', '058601000 0000000'))),
 'gigue': ('a gigue in D minor, twelve eighths to the bar', [
    'd3 f3 a3 d4 a3 f3 e3 g3 bb3 c#4 a3 e3',
    'f4 d4 a3 bb3 g3 e3 f3 e3 d3 d3 - .',
    'a3 c4 f4 c4 a3 f3 g3 bb3 e4 c4 g3 e3',
    'f4 e4 d4 c4 bb3 a3 bb3 g3 c4 f3 - .',
    'g3 bb3 d4 g4 d4 bb3 a3 d4 f4 a4 f4 d4',
    'bb3 g3 d3 e3 g3 bb3 a3 c#4 e4 a3 - .',
    'd2 - d3 a2 - f2 g2 - bb2 a2 - a2',
    'd4 a3 f3 g3 e3 c#3 d3 a2 f2 d2 - .'],
    '1212343456561278', sets_of(('HARPSICHORD', 'FLUTE STOPS', O1), ('RECORDER', 'HARPSICHORD', 'CARILLON', O2), 11, 126, R8T, gate=7, lo=3, arp=(UP, 2, R8T, 6), mix=(0, 1, 3)),
    (('808040000 0000006', '050500001 0000000'), ('008060402 0000000', '110100010 0000000'), ('000806040 0000040', '047510010 0000000'))),
 'breakbeat': ('a rolling bass and stabs in D minor', [
    'd2 - . d2 . . f2 . . d2 - . a2 . c3 .',
    'bb1 - . bb1 . . d2 . . f2 - . g2 . a2 .',
    'd2 . d3 d2 . c3 . d2 . a2 . d2 f2 . g2 g#2',
    'd2 - - - - - . . c2 - - - a1 - - .',
    'd4 . . d4 . . f4 . . d4 . . c4 . a3 .',
    'd3 a3 d4 f4 e4 d4 a3 f3 d3 a3 c4 e4 d4 c4 a3 g3',
    'g2 - . g2 . . bb2 . . g2 - . c#3 . e3 .',
    'd2 d2 . d3 . d2 a2 . d2 d2 . c3 . a2 g2 f2'],
    '1122338814475566', sets_of(('ACID BASS', 'SUB OCTAVE', O1), ('TINE PIANO', 'ADDITIVE LEAD', 'PERCUSSIVE', O2), 2, 150, R16, gate=6, arp=(UPDN, 2, R16, 4), mix=(1, 0, 0)),
    (('808000000 8000000', '030002001 1260200'), ('008060000 0060300', '010200202 1332400'), ('000080000 0000080', '027101040 2445200'))),
 'waltz': ('a waltz in E flat, half asleep', [
    'eb3 - g3 bb3 d4 bb3 d3 - g3 bb3 d4 bb3',
    'c3 - eb3 g3 bb3 g3 g2 - eb3 g3 bb3 g3',
    'ab2 - eb3 g3 c4 g3 eb3 - ab3 c4 eb4 c4',
    'bb2 - f3 ab3 d4 ab3 f3 - ab3 d4 f4 d4',
    'g4 - - bb4 - g4 f4 - eb4 d4 - .',
    'eb4 - - g4 - c5 bb4 - - g4 - .',
    'c5 - bb4 ab4 - g4 f4 - d4 bb3 - .',
    'eb4 - g4 bb4 - eb5 eb4 - - - . .'],
    '1234123456575678123412345657567812343438', sets_of(('CARILLON', 'FLUTE STOPS', O1), ('MUSETTE', 'GLASS HARMONICS', 'SOLINA SKY', O2), 8, 138, R8, gate=7, lo=3, arp=(UP, 2, R8, 6), mix=(0, 1, 2)),
    (('808000400 0000006', '036300010 1155400'), ('008040200 0000000', '210300020 0000000'), ('008000604 0000000', '058601000 0000000'))),
 'reggae': ('a deep bass in D minor, an organ that bubbles', [
    'd2 . . d2 . . f2 - . a2 . . g2 f2 . .',
    'g2 . . g2 . . bb2 - . d3 . . c3 bb2 . .',
    'a1 . . a1 . . c2 - . e2 . . g2 e2 . .',
    'd2 - - - . . . . c2 . d2 . f2 . a2 .',
    'f3 . d4 . f3 a3 d4 . f3 . d4 . f3 a3 d4 .',
    'a4 - . f4 - . d4 - . f4 - . e4 - . .',
    'c5 - - a4 - - g4 - f4 - - d4 - - - .',
    'd3 . d3 . . a2 c3 . d3 . . . f3 - e3 .'],
    '1111221111223344556611226767881112341188', sets_of(('SUB OCTAVE', 'RUBBER BASS', O1), ('PERCUSSIVE', 'HARMONIUM', 'FLUTE STOPS', O2), 17, 74, R16, gate=6, swing=1, arp=(UPDN, 1, R8, 3), mix=(0, 1, 1)),
    (('808000000 0000000', '030001001 0000000'), ('008080000 0000000', '020300010 0000000'), ('000080400 0000040', '027101020 0000000'))),
}


def build(name):
    what, pats, song, sets, own = SETS[name]
    P = [[note(t) for t in p.split()] for p in pats]
    assert len(P) == 8 and all(1 <= len(p) <= 64 and p[0] > 1 for p in P), name
    s = [int(c) for c in longer(song)]
    assert 1 <= len(s) <= 64 and all(1 <= i <= 8 for i in s), name
    d = b'HAR4' + bytes([10, 0, 0, 0]) + bytes(16) + sets[0] + b''.join(sets[:8])
    d += bytes(s).ljust(64, b'\0') + bytes(len(p) for p in P) + b''.join(bytes(p).ljust(64, b'\0') for p in P)
    d += b''.join(sets[8:])             # 9 and 0
    assert len(d) == 960
    d = meter(d, name)
    for n, r in zip((O1, O2, O3), own):  # the changed instruments: a number, 16 bytes
        r = reg(*r)
        if r != reg_bytes(INST[NAMES.index(n)][1]):
            d += bytes([NAMES.index(n)]) + r
    return d


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for n in SETS:
        open(os.path.join(OUT, n + '.har64'), 'wb').write(build(n))
        if '--list' in sys.argv:
            print('%-10s %s' % (n, SETS[n][0]))
