#!/usr/bin/env python3
"""lissajous_tab.py: cmds/lissajous_tab.inc, LISSAJOUS's tables.

A sine wave of 256 steps, as the sprites' coordinates: lj_xlo/lj_xhi a
sprite's x (9 bits, the VIC's: 24 is the screen's left edge) and lj_y its
y (50 is the top), so that a ball (12 x 12 pixels, at the sprite's top
left) has its middle on the curve. The curve fills the screen between the
button bars (rows 1-2) and the status line (row 24): x 10-310, y 30-186 for
the ball's middle."""
import math, os

BALL = 6                           # half the ball
CX, AX = 160, 150                  # the middle and the half width (pixels)
CY, AY = 108, 78                   # rows 3-23: pixels 24-191

lines = ['; made by tools/lissajous_tab.py: do not edit',
         '; a sine wave of 256 steps as sprite coordinates (see the tool)']
xs = [round(24 + CX + AX * math.sin(2 * math.pi * i / 256)) - BALL for i in range(256)]
ys = [round(50 + CY - AY * math.sin(2 * math.pi * i / 256)) - BALL for i in range(256)]
def rows(name, vals):
    lines.append(f'{name}:')
    for i in range(0, 256, 16):
        lines.append('        .byte ' + ', '.join(f'${v:02X}' for v in vals[i:i + 16]))
rows('lj_xlo', [x & 255 for x in xs])
rows('lj_xhi', [x >> 8 for x in xs])
rows('lj_y', ys)
out = os.path.join(os.path.dirname(__file__), '..', 'cmds', 'lissajous_tab.inc')
open(out, 'w').write('\n'.join(lines) + '\n')
print(f'{out}: x {min(xs)}-{max(xs)}, y {min(ys)}-{max(ys)}')
