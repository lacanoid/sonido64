#!/usr/bin/env python3
"""puzzle_tab.py: cmds/puzzle_tab.inc, PUZZLE's pictures.

    puzzle_tab.py [--png DIR [CHARGEN]]

Each picture fills the board: 32 x 20 cells (4 x 4 tiles of 8 x 5), in the
ROM's upper case and graphics set. A cell has one colour of its own (the
colour RAM) and the picture's background ($D021, one for the picture, set
under the board by a raster split); so a picture is drawn here as shapes
at 8 pixels a cell, and each cell becomes the block graphic (quarters,
halves, triangles, bars, plain or reversed) nearest to it, in its main
colour, the rest the background. Text and single characters are put on
top (put, text).

The pictures go in as runs: two bytes, (run length - 1) * 16 + colour,
then the screen code, for up to 16 cells alike, row by row (640 cells);
a background cell takes the colour before it, so runs go on.

    pic_lo, pic_hi   each picture's runs
    pic_bg           its background colour
    name_lo, name_hi its name (font codes, fcode; 0 at the end)

--png DIR: also a picture of each (320 x 160, VICE's colours) into DIR,
drawn with the character ROM CHARGEN (default: VICE's)."""
import math, os, sys

W, H = 32, 20                       # the board, cells
S = 8                               # pixels a cell
PW, PH = W * S, H * S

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


class Pic:
    def __init__(s, name, bg, fill=None):
        s.name, s.bg = name, bg
        s.px = [[bg if fill is None else fill] * PW for _ in range(PH)]
        s.over = {}

    def _box(s, x0, y0, x1, y1):
        return (max(0, int(x0 * S) - 1), max(0, int(y0 * S) - 1),
                min(PW, int(x1 * S) + 2), min(PH, int(y1 * S) + 2))

    def shape(s, box, inside, c):
        """every pixel whose middle (in cells) is inside"""
        a, b, e, d = s._box(*box)
        for py in range(b, d):
            y = (py + 0.5) / S
            row = s.px[py]
            for px in range(a, e):
                if inside((px + 0.5) / S, y):
                    row[px] = c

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

    def put(s, col, row, code, colour=None):
        """a character on top (colour None: the cell's own)"""
        s.over[(col, row)] = (code, colour)

    def text(s, col, row, txt, colour, rev=False):
        for i, ch in enumerate(txt):
            o = ord(ch)
            code = o & 0x3F if o >= 0x40 else o
            s.put(col + i, row, code | (0x80 if rev else 0), colour)

    def cells(s):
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


PICS = [sunset(), cat(), house(), c64(), numbers()]


# ---------------------------------------------------------------------------
# Out

def runs(cells):
    out, last = [], 0
    norm = []
    for code, colour in cells:                    # background cells: any colour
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


lines = ['; made by tools/puzzle_tab.py: do not edit',
         "; PUZZLE's pictures: 32 x 20 cells each, as runs (see the tool)",
         f'NPIC = {len(PICS)}',
         'pic_lo: .byte ' + ', '.join(f'<pic{i}' for i in range(len(PICS))),
         'pic_hi: .byte ' + ', '.join(f'>pic{i}' for i in range(len(PICS))),
         'pic_bg: .byte ' + ', '.join(str(p.bg) for p in PICS),
         'name_lo: .byte ' + ', '.join(f'<name{i}' for i in range(len(PICS))),
         'name_hi: .byte ' + ', '.join(f'>name{i}' for i in range(len(PICS)))]
for i, p in enumerate(PICS):
    lines.append(f'name{i}: fcode "{p.name}"')
    lines.append('        .byte 0')
total = 0
all_cells = []
for i, p in enumerate(PICS):
    cells = p.cells()
    all_cells.append(cells)
    data = runs(cells)
    total += len(data)
    lines.append(f'pic{i}:   ; {p.name}, {len(data)} bytes')
    for k in range(0, len(data), 16):
        lines.append('        .byte ' + ', '.join(f'${v:02X}' for v in data[k:k + 16]))
out = os.path.join(os.path.dirname(__file__), '..', 'cmds', 'puzzle_tab.inc')
open(out, 'w').write('\n'.join(lines) + '\n')
print(f'{out}: {len(PICS)} pictures, {total} bytes')

# a picture of each, to look at
if len(sys.argv) > 2 and sys.argv[1] == '--png':
    import struct, zlib
    rom = sys.argv[3] if len(sys.argv) > 3 else \
        '/Applications/vice-x86-64-sdl2-3.8/VICE.app/Contents/Resources/share/vice/C64/chargen-901225-01.bin'
    font = open(rom, 'rb').read()
    pal = ['000000', 'FFFFFF', '813338', '75CEC8', '8E3C97', '56AC4D', '2E2C9B', 'EDF171',
           '8E5029', '553800', 'C46C71', '4A4A4A', '7B7B7B', 'A9FF9F', '706DEB', 'B2B2B2']
    pal = [bytes.fromhex(c) for c in pal]
    for i, (p, cells) in enumerate(zip(PICS, all_cells)):
        raw = b''
        for y in range(PH):
            raw += b'\0'
            for col in range(W):
                code, colour = cells[(y // S) * W + col]
                b = font[(code & 0x7F) * 8 + y % S]
                if code & 0x80:
                    b ^= 0xFF
                for x in range(S):
                    raw += pal[colour or 0] if b & (0x80 >> x) else pal[p.bg]
        def chunk(t, d):
            return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
        fn = os.path.join(sys.argv[2], f'puzzle_{i}_{p.name.lower()}.png')
        with open(fn, 'wb') as f:
            f.write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', PW, PH, 8, 2, 0, 0, 0))
                    + chunk(b'IDAT', zlib.compress(raw)) + chunk(b'IEND', b''))
        print(fn)
