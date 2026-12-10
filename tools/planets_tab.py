#!/usr/bin/env python3
"""Write cmds/planets_tab.inc for PLANETS (cmds/planets.s): do not edit
the .inc, run this.

  sin_t            the sine, 256 a turn, -127..127
  shapes           the planets' sprites (8 x 64 bytes: discs, middle 5,5)
  el_l0/rate/rateh the mean angles at 2000-01-01 0h UT (24 bits, a turn),
                   their motion a day and an hour: 8 planets (mean
                   longitude), the sun (mean longitude, mean anomaly), the
                   moon (mean elongation, mean anomaly)
  wmap             the world map (tools/worldmap.py): 40 rows of 80
                   bits, 4.5 degrees each, from 180 W and 90 N
  glat, glon       the globe (21 x 21 cells, 2 x 2 pixels each, seen from
                   20 N): for each cell's four pixels (upper left, upper
                   right, lower left, lower right) the map's row there
                   ($FF: off the globe) and the longitude from the middle
                   (256 a turn)
  gnx, gny, gnz    the cells' middles' normals (x right, y up, z out; 127)
  mx, maw          the moon's pixels' x (signed), |x|, rows' half-widths
  mmare            the moon's cells: 1 where mostly a sea (mare)"""
import math, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from worldmap import land

T24 = 1 << 24
out = ['; planets_tab.inc - made by tools/planets_tab.py: do not edit', '']

def table(name, vals, per=16, fmt='${:02X}'):
    out.append(name + ':')
    for i in range(0, len(vals), per):
        out.append('        .byte ' + ', '.join(fmt.format(v & 255) for v in vals[i:i+per]))

def s8(v):
    return round(max(-127, min(127, v)))

table('sin_t', [round(127 * math.sin(2 * math.pi * i / 256)) for i in range(256)])

dia = [3, 5, 5, 4, 7, 5, 5, 5]
shapes = []
for n, d in enumerate(dia):
    for y in range(21):
        bits = 0
        for x in range(24):
            dx, dy = x - 5, y - 5
            on = dx * dx + dy * dy <= (d / 2) ** 2
            if n == 5 and dy == 0 and abs(dx) <= 5:       # Saturn's ring
                on = True
            if on:
                bits |= 1 << (23 - x)
        shapes += [bits >> 16, (bits >> 8) & 255, bits & 255]
    shapes.append(0)
table('shapes', shapes)

# (angle at J2000.0, 2000-01-01 12h, in degrees; degrees a day)
EL = [(252.25084, 4.09233445), (181.97973, 1.60213034),
      (100.46435, 0.98560910), (355.45332, 0.52403840),
      (34.40438, 0.08308676), (49.94432, 0.03346063),
      (313.23218, 0.01173129), (304.88003, 0.00598106),
      (280.46646, 0.98564736),          # the sun: mean longitude
      (357.52911, 0.98560028),          #  mean anomaly
      (297.8501921, 12.19074912),       # the moon: mean elongation
      (134.9633964, 13.06499295)]       #  mean anomaly
l0 = [round((a - 0.5 * n) / 360 % 1 * T24) % T24 for a, n in EL]
rate = [round(n / 360 * T24) for a, n in EL]
rateh = [round(n / 24 / 360 * T24) for a, n in EL]
for name, v in (('el_l0', l0), ('el_rate', rate), ('el_rateh', rateh)):
    out.append(name + ':')
    out.append('        .faraddr ' + ', '.join(str(x) for x in v))

m = []
for r in range(40):
    for b in range(10):
        v = 0
        for k in range(8):
            if land(b * 8 + k, r):
                v |= 0x80 >> k
        m.append(v)
table('wmap', m, 10)

R, N, TILT = 21, 21, math.radians(20)
def px(i):                      # a pixel's middle, -1..1
    return (i + 0.5 - R) / R
glat, glon = [], []
for cr in range(N):
    for cc in range(N):
        for dy, dx in ((0, 0), (0, 1), (1, 0), (1, 1)):
            x, y = px(2 * cc + dx), -px(2 * cr + dy)
            if x * x + y * y >= 1:
                glat.append(255); glon.append(0); continue
            z = math.sqrt(1 - x * x - y * y)
            lat = math.asin(y * math.cos(TILT) + z * math.sin(TILT))
            lon = math.atan2(x, z * math.cos(TILT) - y * math.sin(TILT))
            glat.append(min(39, int((90 - math.degrees(lat)) / 4.5)))
            glon.append(round(lon / (2 * math.pi) * 256) & 255)
table('glat', glat)
table('glon', glon)
cm = [(2 * c + 1 - R) / R for c in range(N)]
table('gnx', [s8(127 * x) for x in cm])
table('gny', [s8(-127 * y) for y in cm])
table('gnz', [s8(127 * math.sqrt(max(0, 1 - cm[c] ** 2 - cm[r] ** 2)))
              for r in range(N) for c in range(N)])

xs = [px(i) for i in range(2 * R)]
table('mx', [s8(127 * x) for x in xs])
table("mabs", [s8(127 * abs(x)) for x in xs])
table('maw', [s8(127 * math.sqrt(max(0, 1 - y * y))) for y in xs])
# the seas, as seen from the north: ellipses (x, y, rx, ry)
MARIA = [(0.68, 0.30, 0.13, 0.11), (0.35, 0.12, 0.20, 0.17),
         (0.28, 0.42, 0.16, 0.15), (0.60, -0.10, 0.14, 0.17),
         (0.45, -0.27, 0.10, 0.10), (-0.25, 0.52, 0.27, 0.22),
         (-0.60, 0.15, 0.25, 0.33), (-0.50, -0.12, 0.22, 0.22),
         (-0.20, -0.35, 0.17, 0.14), (-0.60, -0.42, 0.10, 0.10),
         (-0.10, 0.78, 0.45, 0.08), (0.03, 0.18, 0.10, 0.10),
         (-0.30, 0.10, 0.12, 0.10)]
def mare(x, y):
    return any(((x - a) / rx) ** 2 + ((y - b) / ry) ** 2 < 1 for a, b, rx, ry in MARIA)
mm = []
for cr in range(N):
    for cc in range(N):
        n = sum(mare(px(2 * cc + dx), -px(2 * cr + dy)) for dy in (0, 1) for dx in (0, 1))
        mm.append(1 if n >= 2 else 0)
table('mmare', mm, 21)

open(os.path.join(os.path.dirname(__file__), '..', 'cmds', 'planets_tab.inc'), 'w').write('\n'.join(out) + '\n')
