#!/usr/bin/env python3
"""puzzle_tab.py: cmds/puzzle_tab.inc, PUZZLE's pictures.

    puzzle_tab.py [--png DIR [CHARGEN]]

Each picture fills the board: 32 x 20 cells (4 x 4 tiles of 8 x 5), drawn
here as shapes (in cells: x 0-32, y 0-20) and turned into characters, in
one of two kinds:

PETSCII (Pic(name, bg)): the ROM's upper case and graphics set. A cell has
one colour of its own (the colour RAM) and the picture's background
($D021, one for the picture, set under the board by a raster split); so a
picture is drawn at 8 x 8 pixels a cell, and each cell becomes the block
graphic (quarters, halves, triangles, bars, plain or reversed) nearest to
it, in its main colour, the rest the background. Text and single
characters are put on top (put, text).

Multicolour (Pic(name, bg, mc=(c1, c2))): PUZZLE's tile font
(data/fonts/tiles_mc.txt, tools/mcfont.py) in multicolour text mode: 4 x 8
pixels a cell, each pixel the background (bg, $D021), c1 ($D022), c2
($D023) or the cell's own colour (0-7: the colour RAM is 8 + it); any
colour, the four nearest kept. Each cell becomes the character of the
font nearest to it (the cell's colour tried from those it shows); the
dithers (dither, grad) draw the font's own patterns, so a gradient comes
out exactly.

The pictures go in as runs: two bytes, (run length - 1) * 16 + colour,
then the screen code, for up to 16 cells alike, row by row (640 cells);
a cell not showing its own colour takes the colour before it, so runs go
on.

    pic_lo, pic_hi   each picture's runs
    pic_bg           its background colour ($D021)
    pic_mc           0 PETSCII (the ROM's set), 1 multicolour (the tile font)
    pic_c1, pic_c2   $D022, $D023 (multicolour)
    name_lo, name_hi its name (font codes, fcode; 0 at the end)

The runs go in two segments: PICS (below the fonts, $0801-$1FFF, filled
in picture order while they fit: LOW_ROOM) and PICS2 (after the code).

--png DIR: also a picture of each (320 x 160, VICE's colours) into DIR,
drawn with the character ROM CHARGEN (default: VICE's)."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mcfont

W, H = 32, 20                       # the board, cells
S = 8                               # pixels a cell (PETSCII)
LOW_ROOM = 6100                     # PICS: $0801-$1FFF less the BASIC line
PAL = ['000000', 'FFFFFF', '813338', '75CEC8', '8E3C97', '56AC4D', '2E2C9B', 'EDF171',
       '8E5029', '553800', 'C46C71', '4A4A4A', '7B7B7B', 'A9FF9F', '706DEB', 'B2B2B2']
RGB = [tuple(bytes.fromhex(c)) for c in PAL]

# block graphics (screen codes of the upper case set; + $80 reversed)
GLYPHS = {
    0x20: '0000000000000000', 0x61: 'f0f0f0f0f0f0f0f0', 0x62: '00000000ffffffff',
    0x63: 'ff00000000000000', 0x64: '00000000000000ff', 0x65: 'c0c0c0c0c0c0c0c0',
    0x67: '0303030303030303', 0x69: 'fffefcf8f0e0c080', 0x5F: 'ff7f3f1f0f070301',
    0x6C: '000000000f0f0f0f', 0x6F: '000000000000ffff', 0x75: 'e0e0e0e0e0e0e0e0',
    0x76: '0707070707070707', 0x77: 'ffff000000000000', 0x78: 'ffffff0000000000',
    0x79: '0000000000ffffff', 0x7B: '00000000f0f0f0f0', 0x7C: '0f0f0f0f00000000',
    0x7E: 'f0f0f0f000000000', 0x7F: 'f0f0f0f00f0f0f0f',
}
CAND = []
for code, hx in GLYPHS.items():
    rows = bytes.fromhex(hx)
    bits = [(rows[y] >> (7 - x)) & 1 for y in range(8) for x in range(8)]
    CAND.append((code, bits))
    CAND.append((code | 0x80, [1 - b for b in bits]))

MC_GLYPHS = mcfont.glyphs()
MASKS = mcfont.masks()
# the dithers, by level (eighths): the pattern's pixels take the second colour
LEVELS = [(0, None), (1, 'DITH8'), (2, 'DITH4'), (4, 'CHECK')]


def dist(a, b):
    return sum((x - y) ** 2 for x, y in zip(RGB[a], RGB[b]))


def level_px(x, y, eighths):
    """is MC pixel x, y (of the board) in the dither of eighths/8 (0-8)?"""
    inv = eighths > 4
    e = 8 - eighths if inv else eighths
    name = {0: None, 1: 'DITH8', 2: 'DITH4', 3: 'DITH4', 4: 'CHECK'}[e]
    on = name is not None and MASKS[name][(y % 8) * 4 + x % 4] == 1
    return (not on) if inv else on


class Pic:
    def __init__(s, name, bg, fill=None, mc=None):
        s.name, s.bg, s.mc = name, bg, mc
        s.sx = 4 if mc else S              # pixels a cell, across
        s.sy = S
        s.pw, s.ph = W * s.sx, H * s.sy
        s.px = [[bg if fill is None else fill] * s.pw for _ in range(s.ph)]
        s.over = {}

    def _box(s, x0, y0, x1, y1):
        return (max(0, int(x0 * s.sx) - 1), max(0, int(y0 * s.sy) - 1),
                min(s.pw, int(x1 * s.sx) + 2), min(s.ph, int(y1 * s.sy) + 2))

    def shape(s, box, inside, c):
        """every pixel whose middle (in cells) is inside; c a colour, or a
        function of the pixel (x, y, in pixels) giving one"""
        a, b, e, d = s._box(*box)
        for py in range(b, d):
            y = (py + 0.5) / s.sy
            row = s.px[py]
            for px in range(a, e):
                if inside((px + 0.5) / s.sx, y):
                    row[px] = c(px, py) if callable(c) else c

    def rect(s, x0, y0, x1, y1, c):
        s.shape((x0, y0, x1, y1), lambda x, y: x0 <= x < x1 and y0 <= y < y1, c)

    def ellipse(s, cx, cy, rx, ry, c):
        s.shape((cx - rx, cy - ry, cx + rx, cy + ry),
                lambda x, y: ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1, c)

    def poly(s, pts, c):
        xs = [p[0] for p in pts]; ys = [p[1] for p in pts]
        def inside(x, y):
            n, r = len(pts), False
            for i in range(n):
                (ax, ay), (bx, by) = pts[i], pts[(i + 1) % n]
                if (ay > y) != (by > y) and x < ax + (y - ay) * (bx - ax) / (by - ay):
                    r = not r
            return r
        s.shape((min(xs), min(ys), max(xs), max(ys)), inside, c)

    def line(s, x0, y0, x1, y1, w, c, w1=None):
        """a thick segment, w wide (tapering to w1)"""
        w1 = w if w1 is None else w1
        dx, dy = x1 - x0, y1 - y0
        ll = dx * dx + dy * dy or 1
        def inside(x, y):
            t = max(0, min(1, ((x - x0) * dx + (y - y0) * dy) / ll))
            r = (w + (w1 - w) * t) / 2
            return (x - x0 - t * dx) ** 2 + (y - y0 - t * dy) ** 2 <= r * r
        m = max(w, w1)
        s.shape((min(x0, x1) - m, min(y0, y1) - m, max(x0, x1) + m, max(y0, y1) + m), inside, c)

    def curve(s, pts, w, c, w1=None, n=24):
        """a thick quadratic Bezier through three points"""
        (ax, ay), (bx, by), (cx, cy) = pts
        w1 = w if w1 is None else w1
        last = (ax, ay)
        for i in range(1, n + 1):
            t = i / n
            p = ((1 - t) ** 2 * ax + 2 * (1 - t) * t * bx + t * t * cx,
                 (1 - t) ** 2 * ay + 2 * (1 - t) * t * by + t * t * cy)
            s.line(last[0], last[1], p[0], p[1], w + (w1 - w) * (i - 1) / n, c,
                   w + (w1 - w) * i / n)
            last = p

    # multicolour: the font's dithers
    def mix(s, a, b, eighths):
        """a colour function: b on a in the dither of eighths/8"""
        return lambda px, py: b if level_px(px, py, eighths) else a

    def dither(s, x0, y0, x1, y1, a, b, eighths):
        s.rect(x0, y0, x1, y1, s.mix(a, b, eighths))

    def grad(s, x0, x1, y, a, b, rows=(1, 2, 4, 6, 7)):
        """from a down to b, a cell row each step (rows: the eighths of b):
        the next row after it"""
        for e in rows:
            s.dither(x0, y, x1, y + 1, a, b, e)
            y += 1
        return y

    def shade(s, box, inside, cols, level):
        """a shape shaded: level(x, y) 0-1 along cols (a colour, the next
        ... : between two, the dither in eighths), the same in a cell (taken
        at its middle: so each cell is one of the font's dithers)"""
        n = len(cols) - 1
        def c(px, py):
            t = max(0.0, min(0.999, level(px // s.sx + 0.5, py // s.sy + 0.5))) * n
            i = int(t)
            e = int((t - i) * 8 + 0.5)
            if e >= 8:
                return cols[i + 1]
            return cols[i + 1] if level_px(px, py, e) else cols[i]
        s.shape(box, inside, c)

    def put(s, col, row, code, colour=None):
        """a character on top (colour None: the cell's own)"""
        s.over[(col, row)] = (code, colour)

    def text(s, col, row, txt, colour, rev=False):
        for i, ch in enumerate(txt):
            o = ord(ch)
            code = o & 0x3F if o >= 0x40 else o
            s.put(col + i, row, code | (0x80 if rev else 0), colour)

    def cells(s):
        return s.cells_mc() if s.mc else s.cells_petscii()

    def cells_petscii(s):
        out = []
        for row in range(H):
            for col in range(W):
                pix = [s.px[row * S + y][col * S + x] for y in range(S) for x in range(S)]
                count = {}
                for p in pix:
                    if p != s.bg:
                        count[p] = count.get(p, 0) + 1
                code, colour = 0x20, None
                if count:
                    colour = max(count, key=lambda k: count[k])
                    want = [int(p != s.bg) for p in pix]
                    code = min(CAND, key=lambda g: sum(a != b for a, b in zip(g[1], want)))[0]
                    if code == 0x20:
                        colour = None
                if (col, row) in s.over:
                    oc, ocol = s.over[(col, row)]
                    code = oc
                    if ocol is not None:
                        colour = ocol
                    elif colour is None:
                        colour = pix[27] if pix[27] != s.bg else 1
                out.append((code, colour))
        return out

    def cells_mc(s):
        """each cell: the font's character nearest (by colour), its colour
        8 + the cell's (None: not shown)"""
        shared = [s.bg, s.mc[0], s.mc[1]]
        cache, out = {}, []
        for row in range(H):
            for col in range(W):
                pix = tuple(s.px[row * 8 + y][col * 4 + x] for y in range(8) for x in range(4))
                if pix not in cache:
                    own = {c for c in pix if c not in shared}
                    tries = {c if c < 8 else min(range(8), key=lambda k: dist(c, k)) for c in own}
                    best = None
                    for cc in (tries or {None}):
                        slots = shared + ([cc] if cc is not None else [])
                        d = [[dist(p, c) for c in slots] + ([10 ** 9] if cc is None else [])
                             for p in pix]
                        for code, g in enumerate(MC_GLYPHS):
                            cost = sum(d[i][g[i]] for i in range(32))
                            if best is None or cost < best[0]:
                                best = (cost, code, cc if 3 in g else None)
                    cache[pix] = (best[1], None if best[2] is None else 8 + best[2])
                out.append(cache[pix])
        return out


# ---------------------------------------------------------------------------
# The pictures

def sunset():
    p = Pic('SUNSET', 0)
    for y0, y1, c in ((0, 3, 6), (3, 5, 4), (5, 7, 2), (7, 10, 10), (10, 13, 8)):
        p.rect(0, y0, W, y1, c)
    # the sun, half under the sea, black stripes across its lower half
    p.shape((14, 6, 28, 13), lambda x, y: (x - 21) ** 2 + (y - 13) ** 2 <= 5.6 ** 2, 7)
    for y, h in ((9.75, 0.25), (11.0, 0.25), (12.0, 0.375)):
        p.rect(14, y, 28, y + h, 0)
    # the sea: black, the sun's light on it in streaks
    p.rect(0, 13, W, H, 0)
    for i, (y, half, c) in enumerate(((13.0, 5.5, 7), (13.75, 4.5, 7), (14.75, 4.5, 8),
                                       (15.75, 3.5, 7), (16.75, 3.0, 10), (17.75, 2.5, 8),
                                       (19.0, 2, 10))):
        off = (-0.75, 0.5, -0.25, 0.75, -0.5, 0.25, 0)[i]
        p.rect(21 - half + off, y, 21 + half + off, y + 0.25, c)
    for x, y, w, c in ((9, 14.75, 2, 10), (27, 15.0, 3, 10), (7.5, 17.0, 2, 8),
                       (28.5, 18.75, 2, 8), (12.5, 16.0, 1.5, 10)):
        p.rect(x, y, x + w, y + 0.25, c)
    # far islands on the horizon, right
    p.poly([(23.5, 13), (25.5, 12), (26.5, 11.6), (27.5, 12.1), (29, 11.4), (30.5, 12.2),
            (32, 12.4), (32, 13)], 0)
    # the island and its palm, left, black against the sky
    p.ellipse(3, 21, 9.5, 4.2, 0)
    p.curve([(4.5, 17.5), (4.2, 11), (8.6, 5.6)], 1.1, 0, 0.55)
    top = (8.6, 5.5)
    for tip, mid, w in (((1.5, 6.8), (4.5, 3.6), 1.0), ((3.2, 10.2), (4.5, 6.2), 0.9),
                        ((15.2, 8.6), (12.6, 4.0), 1.0), ((13.0, 11.0), (12.0, 6.6), 0.9),
                        ((6.0, 1.4), (6.6, 2.6), 0.8), ((12.5, 1.6), (11.0, 2.6), 0.8),
                        ((9.8, 10.6), (10.0, 7.0), 0.7)):
        p.curve([top, mid, tip], w, 0, 0.15)
    p.ellipse(8.4, 6.0, 0.9, 0.7, 0)
    # birds
    for col, row in ((17, 2), (20, 3), (23, 2)):
        p.put(col, row, 0xCD)
        p.put(col + 1, row, 0xCE)
    return p


def cat():
    p = Pic('CAT', 0, 14)
    p.rect(0, 15.5, W, H, 3)                        # a cushion
    for x in range(-2, W, 4):
        p.line(x, 15.5, x + 4, 20, 0.25, 0)
    # the body, then the head on it
    p.ellipse(16, 21.5, 11.4, 6.9, 0)
    p.ellipse(16, 21.5, 11, 6.5, 12)
    # the ears: outline, fur, inside
    for s in (-1, 1):
        p.poly([(16 + s * 4.0, 3.0), (16 + s * 9.6, -0.6), (16 + s * 9.3, 6.0)], 0)
        p.poly([(16 + s * 4.6, 3.2), (16 + s * 9.0, 0.4), (16 + s * 8.8, 5.6)], 15)
        p.poly([(16 + s * 5.6, 3.4), (16 + s * 8.4, 1.6), (16 + s * 8.3, 4.8)], 10)
    p.ellipse(16, 9.2, 10.4, 7.6, 0)
    p.ellipse(16, 9.2, 10.0, 7.2, 15)
    # the muzzle, white
    p.ellipse(14.0, 12.6, 2.9, 2.0, 1)
    p.ellipse(18.0, 12.6, 2.9, 2.0, 1)
    p.ellipse(16, 14.4, 2.0, 1.2, 1)
    # stripes on the forehead
    for x0, x1 in ((16, 16), (14.4, 13.8), (17.6, 18.2)):
        p.line(x0, 2.0, x1, 4.8, 0.45, 0, 0.15)
    for s in (-1, 1):
        p.line(16 + s * 9.4, 8.2, 16 + s * 7.6, 8.6, 0.4, 0, 0.1)
        p.line(16 + s * 9.8, 10.2, 16 + s * 8.0, 10.4, 0.4, 0, 0.1)
    # the eyes: green, black slits
    for x in (11.8, 20.2):
        p.ellipse(x, 8.2, 2.6, 2.1, 0)
        p.ellipse(x, 8.2, 2.2, 1.75, 5)
        p.ellipse(x, 8.2, 0.55, 1.7, 0)
    # the nose, the mouth
    p.poly([(14.9, 10.6), (17.1, 10.6), (16, 11.9)], 10)
    p.line(16, 11.8, 16, 13.0, 0.25, 0)
    p.curve([(16, 12.9), (15, 14.0), (13.8, 13.0)], 0.25, 0)
    p.curve([(16, 12.9), (17, 14.0), (18.2, 13.0)], 0.25, 0)
    # whiskers, out over the background
    for s in (-1, 1):
        for y0, y1 in ((12.2, 11.0), (12.9, 13.0), (13.6, 15.0)):
            p.line(16 + s * 3.4, y0, 16 + s * 14.5, y1, 0.22, 0)
    # the collar and its bell
    p.curve([(9.0, 15.6), (16, 17.9), (23.0, 15.6)], 0.9, 2)
    p.ellipse(16, 18.4, 1.3, 1.2, 0)
    p.ellipse(16, 18.4, 1.0, 0.9, 7)
    p.rect(15.0, 18.6, 17.0, 18.85, 0)
    # paws
    for x in (10.5, 21.5):
        p.ellipse(x, 19.8, 2.6, 1.6, 0)
        p.ellipse(x, 19.8, 2.2, 1.3, 1)
    return p


def house():
    p = Pic('HOUSE', 14)
    # hills, grass
    p.ellipse(4, 15.5, 11, 4.5, 13)
    p.ellipse(27, 15.5, 12, 3.6, 13)
    p.rect(0, 14, W, H, 5)
    # the sun, clouds
    p.ellipse(28.0, 3.0, 2.6, 2.6, 7)
    for cx, cy, rx, ry in ((4.5, 3.4, 2.2, 1.4), (6.8, 2.6, 2.4, 1.9), (9.0, 3.4, 2.0, 1.3),
                           (19.5, 1.9, 1.7, 1.0), (21.2, 1.4, 1.7, 1.2), (22.8, 2.0, 1.4, 0.9)):
        p.ellipse(cx, cy, rx, ry, 1)
    # smoke from the chimney
    for cx, cy, r in ((19.7, 3.4, 0.75), (20.6, 2.4, 0.85), (22.0, 1.5, 0.6)):
        p.ellipse(cx, cy, r, r * 0.9, 15)
    # the house: walls, roof, chimney
    p.rect(9, 9, 22, 17, 7)
    p.rect(18, 4.5, 20, 8, 2)
    p.rect(18, 4.5, 20, 5, 9)
    p.poly([(7.3, 9.25), (15.5, 3.4), (23.7, 9.25)], 10)
    p.rect(7.4, 9, 23.6, 10, 2)
    # the door, its step; the path
    p.rect(14, 12, 17, 17, 9)
    p.poly([(14, 17), (17, 17), (19.5, 20), (11.5, 20)], 12)
    # the tree
    p.rect(26.4, 10.5, 27.6, 16.6, 9)
    p.ellipse(27, 8.6, 3.6, 3.4, 5)
    p.ellipse(25.6, 10.2, 2.2, 1.6, 5)
    p.ellipse(28.6, 10.0, 2.2, 1.6, 5)
    # windows: white frames, glass the sky's colour (the background)
    for col in (10, 18):
        p.rect(col, 11, col + 3, 14, 14)
        for dx, dy, code in ((0, 0, 0x70), (1, 0, 0x72), (2, 0, 0x6E),
                             (0, 1, 0x6B), (1, 1, 0x5B), (2, 1, 0x73),
                             (0, 2, 0x6D), (1, 2, 0x71), (2, 2, 0x7D)):
            p.put(col + dx, 11 + dy, code, 1)
    p.put(16, 14, 0xD1, 9)                          # the door knob
    p.put(15, 7, 0x51, 7)                           # a round window in the roof
    # flowers in the grass
    for col, row, c in ((2, 17, 2), (5, 18, 7), (8, 16, 2), (23, 18, 7), (29, 17, 2),
                        (31, 19, 7), (1, 19, 7), (11, 19, 10), (21, 19, 10)):
        p.put(col, row, 0xD1, 5)
    return p


def c64():
    p = Pic('C64', 6)
    p.rect(0, 0, W, 2, 14)
    p.rect(0, 18, W, H, 14)
    p.rect(0, 0, 2, H, 14)
    p.rect(30, 0, W, H, 14)
    p.text(5, 3, '**** COMMODORE 64 ****', 14)
    p.text(4, 5, '64K RAM SYSTEM  38911', 14)
    p.text(4, 6, 'BASIC BYTES FREE', 14)
    p.text(2, 8, 'READY.', 14)
    p.put(2, 9, 0xA0, 14)
    # the rainbow, its right end cut at 45 degrees
    for i, c in enumerate((2, 8, 7, 5, 3)):
        y0 = 11.5 + i
        p.poly([(2, y0), (27 - i, y0), (26 - i, y0 + 1), (2, y0 + 1)], c)
    return p


DIGITS = {
    '1': ['..#..', '.##..', '..#..', '..#..', '..#..', '..#..', '.###.'],
    '2': ['.###.', '#...#', '....#', '...#.', '..#..', '.#...', '#####'],
    '3': ['####.', '....#', '....#', '.###.', '....#', '....#', '####.'],
    '4': ['...#.', '..##.', '.#.#.', '#..#.', '#####', '...#.', '...#.'],
    '5': ['#####', '#....', '####.', '....#', '....#', '#...#', '.###.'],
    '6': ['..##.', '.#...', '#....', '####.', '#...#', '#...#', '.###.'],
    '7': ['#####', '....#', '...#.', '..#..', '.#...', '.#...', '.#...'],
    '8': ['.###.', '#...#', '#...#', '.###.', '#...#', '#...#', '.###.'],
    '9': ['.###.', '#...#', '#...#', '.####', '....#', '...#.', '.##..'],
    '0': ['.###.', '#...#', '#..##', '#.#.#', '##..#', '#...#', '.###.'],
}


def numbers():
    p = Pic('NUMBERS', 0)
    q = 0.5                                         # a quarter cell
    for t in range(16):
        tx, ty = (t % 4) * 8, (t // 4) * 5
        c = (10, 7, 13, 14)[t // 4]
        p.rect(tx, ty, tx + 7.5, ty + 4.5, c)       # the face, a gap after
        p.rect(tx + 7, ty + 0.5, tx + 7.5, ty + 4.5, (2, 8, 5, 6)[t // 4])
        p.rect(tx + 0.5, ty + 4, tx + 7.5, ty + 4.5, (2, 8, 5, 6)[t // 4])
        if t == 15:
            continue
        s = str(t + 1)
        x = tx + (1 if len(s) == 2 else 2.5)
        for d in s:
            for r, line in enumerate(DIGITS[d]):
                for k, ch in enumerate(line):
                    if ch == '#':
                        p.rect(x + k * q, ty + q * (r + 1), x + (k + 1) * q,
                               ty + q * (r + 2), 0)
            x += 3
    return p



# 0.08: more PETSCII pictures (the user: "puzzle: add more petscii pictures")

def mountains():
    p = Pic('PEAKS', 14)
    p.ellipse(25.5, 3.5, 2.2, 2.2, 7)                    # the sun
    for cx, cy, rx, ry in ((4.5, 2.6, 2.4, 1.2), (7.0, 2.0, 2.2, 1.5), (9.2, 2.7, 1.8, 1.0),
                           (16.5, 4.0, 1.8, 0.9), (18.3, 3.5, 1.7, 1.1)):
        p.ellipse(cx, cy, rx, ry, 1)                     # clouds
    # the mountains, grey, snow on the peaks
    p.poly([(0, 12), (4.5, 7), (8, 10), (14, 3.6), (19.5, 10), (23.5, 6.4), (32, 12.5),
            (32, 14), (0, 14)], 12)
    p.poly([(12.0, 5.8), (14, 3.6), (16.2, 6.0), (15.1, 5.6), (14.2, 6.6), (13.2, 5.6)], 1)
    p.poly([(22.0, 7.8), (23.5, 6.4), (25.2, 7.6), (24.2, 7.4), (23.4, 8.2), (22.8, 7.5)], 1)
    p.poly([(3.4, 8.2), (4.5, 7), (5.8, 8.0), (4.9, 8.0), (4.4, 8.6)], 1)
    # the meadow, the lake, the light on it
    p.rect(0, 13, W, H, 13)
    p.ellipse(5, 13.5, 8, 1.6, 5)
    p.ellipse(27, 13.6, 7, 1.4, 5)
    p.ellipse(17, 16.8, 10.5, 2.4, 6)
    for x, y, w in ((12, 15.5, 4), (18, 16.25, 5), (14, 17.25, 3), (21, 18.0, 2)):
        p.rect(x, y, x + w, y + 0.25, 14)
    # pines
    for x, y, h in ((2.5, 18.5, 4.5), (5.0, 19.5, 5.0), (29.0, 18.0, 4.0), (31.0, 19.5, 4.6)):
        p.poly([(x - h * 0.35, y), (x, y - h), (x + h * 0.35, y)], 5)
        p.rect(x - 0.25, y, x + 0.25, y + 0.75, 9)
    return p


def sailboat():
    p = Pic('SAILING', 14)
    p.ellipse(5, 4, 2.5, 2.5, 7)                         # the sun
    for cx, cy, rx, ry in ((22.5, 2.6, 2.2, 1.1), (25, 2.0, 2.2, 1.4), (27.3, 2.8, 1.8, 0.9)):
        p.ellipse(cx, cy, rx, ry, 1)
    p.ellipse(29, 13, 4.5, 1.2, 5)                       # an island far off
    p.rect(0, 13, W, H, 6)                               # the sea, waves on it
    for x, y, w in ((1, 14.5, 4), (26, 15, 4), (3, 17, 3), (12, 18.25, 5), (24, 18, 3),
                    (28, 16.5, 2), (7, 15.75, 2), (19, 17.25, 2)):
        p.rect(x, y, x + w, y + 0.25, 14)
    p.rect(15.5, 1.5, 16.25, 14, 9)                      # the mast, the flag
    p.poly([(16.25, 1.5), (19, 2.25), (16.25, 3)], 2)
    p.poly([(15.25, 3), (15.25, 12.75), (7.5, 12.75)], 1)       # the sails
    p.poly([(16.5, 4), (16.5, 12.75), (23.5, 12.75)], 15)
    p.poly([(7, 13), (25, 13), (22, 16), (10, 16)], 2)   # the hull, its stripe
    p.rect(8, 14, 24, 14.25, 1)
    p.ellipse(16, 16.25, 6.5, 0.4, 0)                    # its shadow
    for col, row in ((9, 4), (12, 6), (25, 6)):          # gulls
        p.put(col, row, 0xCD, 0)
        p.put(col + 1, row, 0xCE, 0)
    return p


def rocket():
    p = Pic('ROCKET', 0)
    # a ringed planet: the ring behind it, the planet, the ring in front
    ring = lambda x, y: 0.78 <= ((x - 25) / 8.5) ** 2 + ((y - 15) / 2.0) ** 2 <= 1.0
    p.shape((16, 12, 32, 18), ring, 7)
    p.ellipse(25, 15, 5, 5, 10)
    p.shape((16, 15, 32, 18), lambda x, y: y > 15 and ring(x, y), 7)
    p.ellipse(4.5, 4, 1.6, 1.6, 15)                      # a moon, its craters
    p.rect(3.5, 3.5, 4, 4, 0)
    p.rect(5, 4.5, 5.5, 5, 0)
    # the rocket: body, nose, fins, window, flame
    p.rect(9, 5, 13, 14, 1)
    p.poly([(9, 5.1), (11, 0.6), (13, 5.1)], 2)
    p.poly([(9, 10), (6, 15.5), (9, 14)], 2)
    p.poly([(13, 10), (16, 15.5), (13, 14)], 2)
    p.rect(10, 14, 12, 14.5, 12)
    p.ellipse(11, 8, 1.25, 1.25, 6)
    p.poly([(9.5, 14.5), (12.5, 14.5), (11, 20)], 7)
    p.poly([(10.25, 14.5), (11.75, 14.5), (11, 17.5)], 8)
    for col, row, code, c in ((2, 9, 0x2E, 1), (6, 1, 0x2A, 7), (16, 3, 0x2E, 15), (19, 7, 0x2A, 1),
                              (27, 2, 0x2E, 1), (30, 6, 0x2A, 15), (22, 9, 0x2E, 7), (3, 15, 0x2A, 15),
                              (15, 18, 0x2E, 1), (6, 18, 0x2E, 7), (29, 10, 0x2E, 15), (18, 12, 0x2E, 1),
                              (24, 5, 0x2A, 1), (1, 12, 0x2E, 7)):
        p.put(col, row, code, c)
    return p


def castle():
    p = Pic('CASTLE', 14)
    for cx, cy, rx, ry in ((3.5, 3.0, 2.0, 1.0), (5.5, 2.5, 2.0, 1.3), (27, 3.5, 2.2, 1.1)):
        p.ellipse(cx, cy, rx, ry, 1)
    p.rect(0, 16, W, H, 5)                               # the grass, the path
    p.poly([(14, 16), (18, 16), (21, 20), (11, 20)], 9)
    p.rect(12, 4, 20, 9, 15)                             # the keep and its teeth
    for x in range(12, 20, 2):
        p.rect(x, 3, x + 1, 4, 15)
    p.rect(7, 9, 25, 16, 12)                             # the wall and its teeth
    for x in range(9, 23, 2):
        p.rect(x, 8, x + 1, 9, 12)
    for x0 in (4, 23):                                   # the towers, roofs, flags
        p.rect(x0, 6, x0 + 5, 16, 15)
        p.poly([(x0 - 0.6, 6.2), (x0 + 2.5, 1.6), (x0 + 5.6, 6.2)], 2)
        p.line(x0 + 2.5, 0.2, x0 + 2.5, 1.8, 0.3, 0)
        p.poly([(x0 + 2.65, 0.2), (x0 + 4.6, 0.6), (x0 + 2.65, 1.0)], 7)
        p.rect(x0 + 2, 8, x0 + 3, 10, 0)                 # the windows
        p.rect(x0 + 2, 12, x0 + 3, 13, 0)
    p.rect(15, 5, 17, 7, 0)
    p.rect(14, 11, 18, 16, 0)                            # the gate
    return p


def robot():
    p = Pic('ROBOT', 6)
    p.line(16, 0.6, 16, 2.2, 0.5, 12)                    # the antenna
    p.ellipse(16, 0.8, 0.8, 0.7, 2)
    p.rect(11, 2, 21, 8, 15)                             # the head
    p.rect(10, 4, 11, 6, 2)                              # its ears
    p.rect(21, 4, 22, 6, 2)
    p.rect(13, 3, 15, 5, 3)                              # the eyes
    p.rect(17, 3, 19, 5, 3)
    p.rect(13, 6, 19, 7, 11)                             # the mouth
    p.rect(14.5, 8, 17.5, 9, 12)                         # the neck
    p.rect(9, 9, 23, 17, 15)                             # the body
    p.rect(12, 10, 20, 13, 11)                           # its panel, the lights
    for x, c in ((13, 2), (15, 5), (17, 7)):
        p.rect(x, 11, x + 1, 12, c)
    p.rect(19, 11, 20, 12, 11)
    p.rect(12, 14, 20, 15, 12)                           # a slot
    for x0 in (6, 23):                                   # the arms, the hands
        p.rect(x0, 9.5, x0 + 3, 15, 12)
        p.ellipse(x0 + 1.5, 16, 1.6, 1.2, 12)
    for x0 in (11, 18):                                  # the legs, the feet
        p.rect(x0, 17, x0 + 3, 19, 12)
        p.rect(x0 - 1, 19, x0 + 4, 20, 11)
    return p


def flowers():
    p = Pic('FLOWERS', 14)
    p.ellipse(31, 1, 3.5, 3.5, 7)                        # the sun in the corner
    p.rect(0, 15, W, H, 5)                               # the grass, blades
    for x in range(1, W, 3):
        p.line(x, 15.2, x - 0.6, 13.8, 0.4, 5, 0.1)
    for (cx, cy, c, r) in ((5.5, 6.5, 2, 2.6), (13.5, 3.5, 4, 2.4), (20.5, 7.5, 1, 2.6),
                           (27.5, 5.5, 10, 2.4)):
        p.line(cx, cy, cx + 0.3, 16, 0.6, 5)             # the stem, a leaf
        p.ellipse(cx + 1.6, cy + 5.5, 1.6, 0.7, 5)
        p.ellipse(cx - 1.2, cy + 7.2, 1.4, 0.6, 5)
        for k in range(6):                               # the petals, the middle
            a = k * math.pi / 3
            p.ellipse(cx + math.cos(a) * r * 0.62, cy + math.sin(a) * r * 0.62,
                      r * 0.48, r * 0.48, c)
        p.rect(int(cx), int(cy), int(cx) + 1, int(cy) + 1, 7 if c != 7 else 8)
    for col, row, c in ((9, 18, 2), (16, 17, 7), (24, 19, 1), (2, 19, 4), (30, 17, 7)):
        p.put(col, row, 0x51, c)                         # small ones in the grass
    return p


def smile():
    p = Pic('SMILE', 0)
    p.ellipse(16, 10, 9.5, 9.5, 7)                       # the face
    for x in (12.5, 19.5):                               # the eyes, the brows
        p.ellipse(x, 7.5, 1.3, 2.0, 0)
        p.curve([(x - 2.0, 4.6), (x, 3.4), (x + 2.0, 4.6)], 0.5, 0)
    p.curve([(9.5, 12.0), (16, 19.0), (22.5, 12.0)], 1.2, 0)  # the smile
    p.line(9.0, 11.2, 10.2, 12.6, 0.5, 0)
    p.line(23.0, 11.2, 21.8, 12.6, 0.5, 0)
    for col, row, c in ((2, 2, 1), (28, 3, 7), (4, 15, 7), (29, 16, 1), (27, 9, 15), (3, 8, 15)):
        p.put(col, row, 0x2A, c)
    return p


LETTERS = {
    'R': ['####.', '#...#', '#...#', '####.', '#.#..', '#..#.', '#...#'],
    'U': ['#...#', '#...#', '#...#', '#...#', '#...#', '#...#', '.###.'],
    'N': ['#...#', '##..#', '#.#.#', '#..##', '#...#', '#...#', '#...#'],
}


def run64():
    p = Pic('RUN64', 0)
    bands = (2, 10, 8, 7, 13, 5, 3)                      # a colour a cell row
    def letter(rows, x, y, qx, qy, col):
        for r, line in enumerate(rows):
            for k, ch in enumerate(line):
                if ch == '#':
                    p.rect(x + k * qx, y + r * qy, x + (k + 1) * qx, y + (r + 1) * qy, col)
    for i, ch in enumerate('RUN'):                       # RUN: 1.5 x 1 a dot
        for r in range(7):
            letter([LETTERS[ch][r]], 3.5 + i * 9, 1 + r, 1.5, 1, bands[r])
    for i, ch in enumerate('64'):                        # 64: 2 x 1
        for r in range(7):
            letter([DIGITS[ch][r]], 5 + i * 12, 11 + r, 2, 1, (1, 15, 14, 14, 3, 3, 1)[r])
    p.rect(0, 9.25, W, 9.5, 15)
    p.rect(0, 18.75, W, 19.0, 15)
    return p


# 0.08: multicolour pictures, made for the tile font (the user: "add a
# custom font for multicolor tiles and use that for some pictures")

def dusk():
    p = Pic('DUSK', 6, mc=(4, 10))                       # blue, purple, pink
    y = p.grad(0, W, 3, 6, 4)                            # the sky: blue to purple
    p.rect(0, y, W, y + 1, 4)
    y = p.grad(0, W, y + 1, 4, 10)                       #  to pink at the hills
    p.rect(0, y, W, H, 10)
    for x, yy in ((3, 1), (9, 2), (14, 0), (27, 1), (30, 2), (6, 0), (22, 2)):
        p.ellipse(x + 0.5, yy + 0.5, 0.4, 0.4, 1)        # the first stars
    p.ellipse(21, 14.2, 3.8, 3.8, 7)                     # the sun, setting
    p.shade((14, 9, 28, 15), lambda x, y: (x - 21) ** 2 + (y - 14.2) ** 2 <= 5.6 ** 2
            and (x - 21) ** 2 + (y - 14.2) ** 2 > 3.8 ** 2,
            [10, 7], lambda x, y: 1.2 - ((x - 21) ** 2 + (y - 14.2) ** 2) ** 0.5 / 5.6)
    # the far hills, red, the near ones black, pines on them
    p.shape((0, 9, W, H), lambda x, y: y > 13.2 - 2.2 * math.sin(x / 4.2 + 0.6), 2)
    p.shape((0, 9, W, H), lambda x, y: y > 15.0 - 1.6 * math.sin(x / 3.0 + 2.2), 0)
    for x, yb, h in ((3, 15.6, 3.0), (5, 16, 4.0), (7.2, 16.2, 2.6), (26, 16.4, 3.2), (28.2, 16.6, 4.2)):
        p.poly([(x - h * 0.3, yb), (x, yb - h), (x + h * 0.3, yb)], 0)
    # the lake: the sky in it, the sun's light
    p.rect(0, 17, W, H, p.mix(10, 4, 2))
    p.rect(0, 18, W, H, p.mix(10, 4, 4))
    p.rect(0, 19, W, H, p.mix(4, 6, 2))
    p.rect(19, 17, 24, 18, p.mix(10, 7, 4))              # the sun in it
    p.rect(20, 18, 23, 19, p.mix(4, 7, 2))
    p.rect(20, 19, 22, 20, p.mix(6, 7, 1))
    return p


def balloon():
    p = Pic('BALLOON', 14, mc=(1, 6))                    # light blue, white, blue
    p.rect(0, 0, W, 2, 6)                                # the sky: blue to light
    y = p.grad(0, W, 2, 6, 14)
    for cx, cy, rx, ry in ((4, 9, 3, 1.4), (6.5, 8.2, 2.6, 1.6), (8.5, 9.2, 2.0, 1.0),
                           (25, 3.5, 2.4, 1.1), (27.2, 2.8, 2.2, 1.4), (29, 3.6, 1.6, 0.9),
                           (24, 13, 2.0, 0.8), (26, 12.4, 2.2, 1.2)):
        p.ellipse(cx, cy, rx, ry, 1)                     # white clouds
    # the balloon: stripes 2 cells wide, red and yellow, shaded on its right
    cx, cy, r = 16, 7.5, 6.5
    def env(x, y):
        if y <= cy:
            return (x - cx) ** 2 + (y - cy) ** 2 <= r * r
        k = (y - cy) / 6.0
        return k <= 1 and abs(x - cx) <= r * (1 - k) * (1 - 0.55 * k) + 1.4 * k
    def col(px, py):
        x = (px + 0.5) / 4
        y = (py + 0.5) / 8
        c = 2 if int(x) // 2 % 2 == 0 else 7
        edge = (x - cx + 1.5) / r
        if edge > 0.7:
            return 6 if level_px(px, py, min(8, int((edge - 0.7) * 22))) else c
        return 1 if (x - cx + 3) ** 2 + (y - cy + 3) ** 2 < 1.2 and c == 7 else c
    p.shape((cx - r, cy - r, cx + r, cy + 7), env, col)
    for x0, x1 in ((12.2, 14.6), (19.8, 17.4)):          # the ropes, the basket
        p.line(x0, 13.4, x1, 16.0, 0.25, 0)
    p.rect(14.5, 16, 17.5, 18, 2)
    p.rect(14.5, 16, 17.5, 16.5, 0)
    p.ellipse(5.5, 4.5, 1.3, 1.5, 4)                     # a balloon far off
    p.line(5.5, 6, 5.5, 6.8, 0.25, 0)
    # the hills
    p.shape((0, 15, W, H), lambda x, y: y > 18.0 - 1.4 * math.sin(x / 3.6), 5)
    p.shape((0, 15, W, H), lambda x, y: y > 19.2 - 0.8 * math.sin(x / 2.4 + 1), p.mix(5, 14, 2))
    return p


def planet():
    p = Pic('PLANET', 0, mc=(8, 15))                     # black, orange, light grey
    cx, cy, r = 15, 10, 7.0
    ring = lambda x, y: 0.62 <= ((x - cx) / 13.5) ** 2 + ((y - cy) / 3.4) ** 2 <= 1.0
    # stars, a moon
    for x, y in ((2, 2), (6, 6), (11, 1), (24, 2), (29, 5), (27, 18), (3, 15), (8, 18),
                 (22, 19), (30, 11), (1, 9), (19, 1), (31, 15)):
        p.ellipse(x + 0.5, y + 0.5, 0.4, 0.4, 1)
    p.shade((24, 13, 32, 19), lambda x, y: (x - 28) ** 2 + (y - 16) ** 2 <= 2.0 ** 2,
            [15, 0], lambda x, y: (x - 26.6) / 3.6)
    # the ring behind, the planet (lit from the top left), the ring in front
    p.shape((0, 5, W, 15), lambda x, y: ring(x, y) and y < cy, 15)
    sphere = lambda x, y: (x - cx) ** 2 + (y - cy) ** 2 <= r * r
    p.shade((cx - r, cy - r, cx + r, cy + r), sphere, [7, 8, 2, 0],
            lambda x, y: ((x - cx + 3.2) ** 2 + (y - cy + 3.2) ** 2) ** 0.5 / 10.5)
    p.shape((0, 9, W, 15), lambda x, y: ring(x, y) and y >= cy, 15)
    return p


def reef():
    p = Pic('REEF', 6, mc=(14, 8))                       # blue, light blue, orange
    p.rect(0, 0, W, 1, 14)                               # the light from above
    p.grad(0, W, 1, 14, 6)
    # the sand: yellow, orange in it
    p.shape((0, 15, W, H), lambda x, y: y > 17.0 - 0.7 * math.sin(x / 3.0), p.mix(7, 8, 2))
    # seaweed, coral
    for x, h, b in ((3, 9, 1.6), (6, 7, -1.4), (27, 10, 1.2), (29.5, 7, -1.6)):
        p.curve([(x, 18), (x + b, 18 - h / 2), (x - b * 0.4, 18 - h)], 0.9, 5, 0.4)
    for (x0, y0, x1, y1) in ((11, 18, 11, 14), (11, 15.5, 9, 13.2), (11, 15, 13, 12.8),
                             (9, 13.2, 8.4, 12), (13, 12.8, 13.8, 11.6)):
        p.line(x0, y0, x1, y1, 0.8, 2)
    for x, y in ((8.4, 11.8), (13.8, 11.4), (11, 13.8)):
        p.ellipse(x, y, 0.55, 0.55, 2)
    for (x0, x1, yy) in ((19, 24, 17.6),):
        p.ellipse((x0 + x1) / 2, yy, 2.6, 1.6, 4)        # a purple rock of coral
        p.ellipse((x0 + x1) / 2 - 0.8, yy - 0.6, 0.6, 0.5, p.mix(4, 1, 4))
    # fish: orange, white stripes, an eye
    def fish(x, y, s, d):
        p.ellipse(x, y, 2.6 * s, 1.4 * s, 8)
        p.poly([(x - d * 2.2 * s, y), (x - d * 3.8 * s, y - 1.3 * s), (x - d * 3.8 * s, y + 1.3 * s)], 8)
        for k in (-0.6, 0.7):
            p.rect(x + d * k * s - 0.25, y - 1.6 * s, x + d * k * s + 0.25, y + 1.6 * s,
                   lambda px, py, x=x, y=y: 1 if ((px + 0.5) / 4 - x) ** 2 / (2.6 * s) ** 2
                   + ((py + 0.5) / 8 - y) ** 2 / (1.4 * s) ** 2 <= 1 else p.px[py][px])
        p.ellipse(x + d * 1.5 * s, y - 0.3 * s, 0.3, 0.3, 0)
    fish(9, 6.5, 1.2, 1)
    fish(22, 10, 1.0, -1)
    fish(26, 4.5, 0.7, -1)
    for x, y in ((16, 1), (17, 3), (16, 5), (20, 2), (13, 12)):
        p.ellipse(x + 0.5, y + 0.5, 0.4, 0.4, 1)         # bubbles
    return p


PICS = [sunset(), cat(), house(), c64(), numbers(),
        mountains(), dusk(), sailboat(), balloon(), rocket(), planet(),
        castle(), robot(), reef(), flowers(), smile(), run64()]


# ---------------------------------------------------------------------------
# Out

def runs(cells, first):
    out, last = [], first
    norm = []
    for code, colour in cells:                    # cells not showing theirs: any colour
        if colour is None:
            colour = last
        norm.append((code, colour))
        last = colour
    i = 0
    while i < len(norm):
        n = 1
        while i + n < len(norm) and n < 16 and norm[i + n] == norm[i]:
            n += 1
        out += [(n - 1) << 4 | norm[i][1], norm[i][0]]
        i += n
    return out


n = len(PICS)
lines = ['; made by tools/puzzle_tab.py: do not edit',
         "; PUZZLE's pictures: 32 x 20 cells each, as runs (see the tool)",
         f'NPIC = {n}',
         'pic_lo: .byte ' + ', '.join(f'<pic{i}' for i in range(n)),
         'pic_hi: .byte ' + ', '.join(f'>pic{i}' for i in range(n)),
         'pic_bg: .byte ' + ', '.join(str(p.bg) for p in PICS),
         'pic_mc: .byte ' + ', '.join(str(int(bool(p.mc))) for p in PICS),
         'pic_c1: .byte ' + ', '.join(str(p.mc[0] if p.mc else 0) for p in PICS),
         'pic_c2: .byte ' + ', '.join(str(p.mc[1] if p.mc else 0) for p in PICS),
         'name_lo: .byte ' + ', '.join(f'<name{i}' for i in range(n)),
         'name_hi: .byte ' + ', '.join(f'>name{i}' for i in range(n))]
for i, p in enumerate(PICS):
    lines.append(f'name{i}: fcode "{p.name}"')
    lines.append('        .byte 0')
total, low = 0, 0
all_cells = []
for i, p in enumerate(PICS):
    cells = p.cells()
    all_cells.append(cells)
    data = runs(cells, 8 if p.mc else 0)
    total += len(data)
    seg = 'PICS' if low + len(data) <= LOW_ROOM else 'PICS2'
    if seg == 'PICS':
        low += len(data)
    kind = f'multicolour, $D021 {p.bg} $D022 {p.mc[0]} $D023 {p.mc[1]}' if p.mc else f'PETSCII, $D021 {p.bg}'
    lines.append(f'        .segment "{seg}"')
    lines.append(f'pic{i}:   ; {p.name} ({kind}), {len(data)} bytes')
    for k in range(0, len(data), 16):
        lines.append('        .byte ' + ', '.join(f'${v:02X}' for v in data[k:k + 16]))
lines.append('        .segment "CODE"')
out = os.path.join(os.path.dirname(__file__), '..', 'cmds', 'puzzle_tab.inc')
open(out, 'w').write('\n'.join(lines) + '\n')
print(f'{out}: {n} pictures, {total} bytes ({low} in PICS)')
for p, c in zip(PICS, all_cells):
    print(f'  {p.name:10} {len(runs(c, 8 if p.mc else 0)):5} bytes{"  multicolour" if p.mc else ""}')

# a picture of each, to look at
if len(sys.argv) > 2 and sys.argv[1] == '--png':
    import struct, zlib
    rom = sys.argv[3] if len(sys.argv) > 3 else \
        '/Applications/vice-x86-64-sdl2-3.8/VICE.app/Contents/Resources/share/vice/C64/chargen-901225-01.bin'
    font = open(rom, 'rb').read()
    pal = [bytes(c) for c in RGB]
    for i, (p, cells) in enumerate(zip(PICS, all_cells)):
        raw = b''
        for y in range(H * S):
            raw += b'\0'
            for col in range(W):
                code, colour = cells[(y // S) * W + col]
                if p.mc:
                    g = MC_GLYPHS[code]
                    slots = [p.bg, p.mc[0], p.mc[1], (colour or 8) - 8]
                    for x in range(S):
                        raw += pal[slots[g[(y % S) * 4 + x // 2]]]
                    continue
                b = font[(code & 0x7F) * 8 + y % S]
                if code & 0x80:
                    b ^= 0xFF
                for x in range(S):
                    raw += pal[colour or 0] if b & (0x80 >> x) else pal[p.bg]
        def chunk(t, d):
            return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
        fn = os.path.join(sys.argv[2], f'puzzle_{i:02}_{p.name.lower()}.png')
        with open(fn, 'wb') as f:
            f.write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', W * S, H * S, 8, 2, 0, 0, 0))
                    + chunk(b'IDAT', zlib.compress(raw)) + chunk(b'IEND', b''))
        print(fn)
