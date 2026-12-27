#!/usr/bin/env python3
"""balls_tab.py: cmds/balls_tab.inc and cmds/balls_spr.inc, BALLS's tables.

spr_rows (balls_spr.inc): the sprites' rows, multicolour, 3 bytes each: the
ball 8 to 21 pixels across (its own rows only), its middle at x 12, then the
pop's three pictures (21 rows); 01 the highlight ($D025, white), 10 the
ball's own colour, 11 the shadow ($D026). im_at, im_n: each one's first byte
in its sprite, its bytes. Expanded, 11-21 are 22-42.
dias: the sizes; img_t their sprites; vol_lo, vol_hi their volumes, d^3 / 2.
sq_lo, sq_hi: n * n for n = 0-63 (the distance between two balls, squared,
from its x and y). rrs: 16384 / n^2 (255 at most).
rc: 2^20 / dd for dd = 4i + 2, i = 0-441 (64 the least: dd up to 42^2),
words: the impulse's division by dd as a multiplication."""
import math, os, random

def bits(px):
    b = 0
    for v in px: b = b << 2 | v
    return b
def ball(s):
    R = s / 2; out = []; k = s / 21
    for r in range(s):
        y = r + 0.5 - R; row = []
        for c in range(12):
            x = 2 * c + 1 - 12
            if x * x + y * y > R * R: v = 0
            elif (x + 4 * k) ** 2 + (y + 4.5 * k) ** 2 < max(2.8 * k, 1.2) ** 2: v = 1
            elif x * 0.55 + y * 0.85 > 6.2 * k: v = 3
            else: v = 2
            row.append(v)
        out.append(bits(row))
    return out
def burst(n):
    """the pop: 0 a star, torn; 1, 2 its bits flying out"""
    rnd = random.Random(5 + n); g = [[0] * 12 for _ in range(21)]
    if n == 0:
        for r in range(21):
            for c in range(12):
                x = 2 * c + 1 - 12; y = r + 0.5 - 10.5
                d = math.hypot(x, y); a = math.atan2(y, x)
                e = 7.2 + 3.6 * math.cos(9 * a)
                if d < e: g[r][c] = 2 if d > 0.55 * e else 1
    else:
        for i in range(16 if n == 1 else 11):
            a = 2 * math.pi * (i + rnd.random() * .5) / (16 if n == 1 else 11)
            d = (6.5 if n == 1 else 9) + rnd.random() * (3 if n == 1 else 1.4)
            c = int((12 + d * math.cos(a)) / 2); r = int(10.5 + d * math.sin(a))
            for q in range(2 if n == 1 else 1):
                if 0 <= c < 12 and 0 <= r + q < 21: g[r + q][c] = 1 if i % 4 == 0 else 2
    return [bits(r) for r in g]

imgs = [ball(s) for s in range(8, 22)] + [burst(n) for n in range(3)]
at = [3 * ((21 - len(i)) // 2) for i in imgs]
sizes = list(range(8, 22)) + list(range(22, 43, 2))
here = os.path.join(os.path.dirname(__file__), '..', 'cmds')
def by(name, vals, L):
    L.append(name + ':')
    for i in range(0, len(vals), 16):
        L.append('        .byte ' + ', '.join(f'${v:02X}' for v in vals[i:i + 16]))
L = ['; made by tools/balls_tab.py: do not edit', '; the sprites, row by row (see the tool)']
raw = [(r >> s) & 255 for i in imgs for r in i for s in (16, 8, 0)]
by('spr_rows', raw, L)
L.append('        .assert * - spr_rows <= 1024, error, "spr_rows: 4 pages at most (start)"')
open(os.path.join(here, 'balls_spr.inc'), 'w').write('\n'.join(L) + '\n')

lines = ['; made by tools/balls_tab.py: do not edit', '; sizes, volumes, squares, reciprocals (see the tool)']
by('im_at', at, lines); by('im_n', [3 * len(i) for i in imgs], lines)
by('dias', sizes, lines)
by('img_t', [(d if d < 22 else d // 2) - 8 for d in sizes], lines)
vol = [d ** 3 // 2 for d in sizes]
by('vol_lo', [v & 255 for v in vol], lines); by('vol_hi', [v >> 8 for v in vol], lines)
by('sq_lo', [n * n & 255 for n in range(64)], lines); by('sq_hi', [n * n >> 8 for n in range(64)], lines)
by('rrs', [min(255, 16384 // max(n * n, 1)) for n in range(43)], lines)
lines.append('rc:')
rc = [round(2 ** 20 / max(4 * i + 2, 64)) for i in range(442)]
for i in range(0, 442, 8):
    lines.append('        .word ' + ', '.join(f'${v:04X}' for v in rc[i:i + 8]))
open(os.path.join(here, 'balls_tab.inc'), 'w').write('\n'.join(lines) + '\n')
for i in (0, 5, 13, 14, 15, 16):
    print('\n'.join(''.join(' .#o'[(r >> (22 - 2 * c)) & 3] * 2 for c in range(12)) for r in imgs[i]), '\n')
