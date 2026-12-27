#!/usr/bin/env python3
"""clockface.py - CLOCK's analog face (cmds/clockface.inc): the 12
numbers' places in text cells, the 60 places round the edge where the
sprites' centres go (the numbers' 12 taken from their cells, so a ring
sits on its number), and the three sprites (hour ring, minute ring drawn
to be expanded, second dot). Run it when the face changes:
    python3 tools/clockface.py > cmds/clockface.inc
"""
import math

CX, CY = 160, 100            # the face's centre, screen pixels
RX, RY = 77, 72              # PAL pixels are narrower than tall (0.94)
IN = 14                      # the inner track (minute, second): nearer the
                             # centre, so its rings overlap the hour's a little

def cell_text(k):
    a = math.radians(k * 30)
    x, y = CX + RX * math.sin(a), CY - RY * math.cos(a)
    n = len(str(k))
    row = int(y // 8)
    col = int(round(x / 8 - n / 2))
    return row, col, col * 8 + n * 4, row * 8 + 4

places = []
for i in range(60):
    a = math.radians(i * 6)
    places.append((round(CX + RX * math.sin(a)), round(CY - RY * math.cos(a))))
inner = []
for i in range(60):
    a = math.radians(i * 6)
    inner.append((round(CX + (RX - IN) * math.sin(a)), round(CY - (RY - IN) * math.cos(a))))
nums = []
for k in range(1, 13):
    row, col, x, y = cell_text(k)
    nums.append((row, col))
    places[(k * 5) % 60] = (x, y)

def sprite(f):
    rows = []
    for y in range(21):
        bits = 0
        for x in range(24):
            if f(x + 0.5 - 12, y + 0.5 - 10.5):
                bits |= 1 << (23 - x)
        rows += [bits >> 16, (bits >> 8) & 255, bits & 255]
    return rows + [0]

hour = sprite(lambda x, y: 7.6 <= math.hypot(x * 1.06, y) <= 10.5)
minute = sprite(lambda x, y: math.hypot(x * 1.06, y) <= 8.4)
second = sprite(lambda x, y: math.hypot(x * 1.06, y) <= 6.2)

out = ['; clockface.inc - CLOCK\'s analog face: made by tools/clockface.py',
       '; (do not edit). The centre ($%d, %d), radii %d and %d pixels.' % (CX, CY, RX, RY), '',
       '; the 60 places round the edge (the hour\'s, on the numbers), then the',
       '; 60 of the inner track (the minute\'s, the second\'s): x (low, high) and',
       '; y of a sprite\'s centre, in screen pixels']
places = places + inner
def rows(label, vals):
    out.append(label + ':')
    for i in range(0, len(vals), 12):
        out.append('        .byte ' + ', '.join(str(v) for v in vals[i:i + 12]))
rows('pl_xlo', [x & 255 for x, y in places])
rows('pl_xhi', [x >> 8 for x, y in places])
rows('pl_y', [y for x, y in places])
out.append('')
out.append('; the numbers 1-12: their row and first column')
rows('num_row', [r for r, c in nums])
rows('num_col', [c for r, c in nums])
out.append('')
out.append('; the fractions of the way to the next place (of 256): the second')
out.append('; dot by tenths, the minute ring by seconds, the hour ring by the')
out.append('; minutes past its place (0-11) and the seconds (their sum below 256)')
rows('f_tenth', [t * 256 // 10 for t in range(10)])
rows('f_sec', [t * 256 // 60 for t in range(60)])
rows('f_hmin', [m * 60 * 256 // 720 for m in range(12)])
rows('f_hsec', [t * 256 // 720 for t in range(60)])
out.append('')
out.append('; the sprites, 63 bytes and a pad each: the rings of the hour (round')
out.append('; its number), then the minute and the second, filled, each smaller')
for name, s in (('spr_hour', hour), ('spr_min', minute), ('spr_sec', second)):
    rows(name, s)
print('\n'.join(out))

# the other faces (cmds/clockfaces.inc)
out = ['', '; SKY: the sun\'s (the moon\'s) way, a place each quarter of an hour of 12:',
       '; the sprite\'s x (low, high) and y (twice as large: 48 x 42)']
way = []
for i in range(48):
    t = (i + 0.5) / 48
    way.append((round(34 + 252 * t), round(110 - 68 * math.sin(math.pi * t))))
rows('sk_xlo', [x & 255 for x, y in way])
rows('sk_xhi', [x >> 8 for x, y in way])
rows('sk_y', [y + 50 - 21 for x, y in way])
out.append('; the hills: their height in each column')
rows('sk_hill', [round(1.5 + 1.1 * math.sin(c / 5.2) + 0.7 * math.sin(c / 2.7 + 1)) for c in range(40)])
moon = sprite(lambda x, y: math.hypot(x * 1.06, y) <= 9 and math.hypot((x - 4.5) * 1.06, y + 1.5) > 7.6)
rows('spr_moon', moon)
out.append('; SAND: the 60 grains, in the order they leave: the row (from the top')
out.append('; one; the lower half its mirror) and the column')
g = []
for r, w in enumerate((14, 14, 12, 10, 6, 4)):
    g += [(r, c) for c in sorted(range(20 - w // 2, 20 + w // 2), key=lambda c: abs(c - 19.5))]
assert len(g) == 60
rows('sa_row', [r for r, c in g])
rows('sa_col', [c for r, c in g])
print('\n'.join(out))
