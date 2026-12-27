#!/usr/bin/env python3
"""DRUM's example songs (docs/DRUM.md), data/drum/NAME.drm64: ready patterns
with variations of our own, a kit, a song. `python3 tools/drum_sets.py`; the
files are kept in the repository."""
import os
sys_argv = __import__('sys').argv
sys_argv[1:] = [os.devnull]
from drum_tab import *

LIB = {p[0]: p for p in PATS}


def lib(name, **rows):
    """a ready pattern, some of its rows others"""
    n, m, t, s, r = LIB[name]
    r = dict(r, **rows)
    return pattern(n, m, t, s, {k: v for k, v in r.items() if v})


def fill(name, title, **rows):
    n, m, t, s, r = LIB[name]
    return pattern(title, m, t, s, dict(r, **rows))


def song(kit, tempo, swing, pats, order):
    k = [n for n, _ in KITS].index(kit)
    head = b'DRM1' + bytes([tempo, swing, k, 0, 0, 1]) + bytes(6)
    drums = b''.join(bytes(x) + b'\0\0' for x in KITS[k][1])
    empty = bytes(64) + bytes([32, 0, 120, 0]) + bytes(12)
    pats = pats + [empty] * (16 - len(pats))
    order = [ord(c) - 64 for c in order]
    out = head + drums + bytes(order + [0] * (32 - len(order))) + b''.join(pats)
    assert len(out) == 1456 and len(order) <= 32
    return out


SONGS = {
 'club': song('HOUSE', 124, 0, [
    lib('HOUSE', S=None, C=None, O=None, P=None), lib('HOUSE'),
    fill('HOUSE', 'TURN', S='....x.......x.xx' '....x..xx.xxXrXr'), lib('DEEP HOUS'), lib('TECHNO')],
    'AAABBBBCDDDDBBBCEEEEBBBCA'),
 'latin': song('LATIN', 116, 0, [
    lib('SALSA', K=None, S=None), lib('SALSA'), lib('MAMBO'), lib('CHA CHA'),
    fill('SALSA', 'FILL', T='........x.x.xxXX', S='x.xx....x.xxX...')],
    'AABBBECCCCEDDDDEBBBE'),
 'balkan': song('LATIN', 200, 0, [
    lib('BALKAN 7'), lib('BALKAN 9'), lib('MAQSUM')],
    'AAAABBAAAABBAA'),
 'boombap': song('ANALOG', 90, 3, [
    lib('BOOM BAP'), lib('HIP HOP'), fill('BOOM BAP', 'FILL', S='....X..x.x..XxXr'), lib('BREAK')],
    'AAACAAACBBBBDDDC'),
}
os.makedirs('data/drum', exist_ok=True)
for n, b in SONGS.items():
    open('data/drum/%s.drm64' % n, 'wb').write(b)
    print(n, len(b))
