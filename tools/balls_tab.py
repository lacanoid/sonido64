#!/usr/bin/env python3
"""balls_tab.py: cmds/balls_tab.inc, BALLS's tables.

ball: the ball's sprite, multicolour: 22 x 21 pixels (11 double-wide
pixels a row) at the sprite's top left; 01 the highlight ($D025, white),
10 the ball's own colour, 11 the shadow ($D026). Expanded, 44 x 42.
sq_lo, sq_hi: n * n for n = 0-63 (the distance between two balls, squared,
from its x and y).
rc: 2^20 / dd for dd = 4i + 2, i = 0-441 (64 the least: dd up to 42^2),
words: the impulse's division by dd as a multiplication."""
import os

R = 10.5
CX, CY = 11.0, 10.5
rows = []
for r in range(21):
    y = r + 0.5
    bits = 0
    for c in range(12):
        x = 2 * c + 1
        d2 = (x - CX) ** 2 + (y - CY) ** 2
        if c >= 11 or d2 > R * R:
            v = 0
        elif (x - 7.0) ** 2 + (y - 6.0) ** 2 < 2.8 ** 2:
            v = 1                                   # the highlight
        elif (x - CX) * 0.55 + (y - CY) * 0.85 > 6.2:
            v = 3                                   # the shadow, low right
        else:
            v = 2
        bits = bits << 2 | v
    rows.append(bits)

lines = ['; made by tools/balls_tab.py: do not edit',
         '; the ball (multicolour, 22 x 21), the squares 0-63, rc (see the tool)',
         'ball:']
for r in rows:
    lines.append('        .byte ' + ', '.join(f'${(r >> s) & 255:02X}' for s in (16, 8, 0)))
lines.append('        .byte 0')
lines.append('sq_lo:')
for i in range(0, 64, 16):
    lines.append('        .byte ' + ', '.join(f'${(n * n) & 255:02X}' for n in range(i, i + 16)))
lines.append('sq_hi:')
for i in range(0, 64, 16):
    lines.append('        .byte ' + ', '.join(f'${(n * n) >> 8:02X}' for n in range(i, i + 16)))
lines.append('rc:')
rc = [round(2 ** 20 / max(4 * i + 2, 64)) for i in range(442)]
for i in range(0, 442, 8):
    lines.append('        .word ' + ', '.join(f'${v:04X}' for v in rc[i:i + 8]))
out = os.path.join(os.path.dirname(__file__), '..', 'cmds', 'balls_tab.inc')
open(out, 'w').write('\n'.join(lines) + '\n')
for r in rows:
    print(''.join(' .#o'[(r >> (22 - 2 * c)) & 3] for c in range(12)))
