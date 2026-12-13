#!/usr/bin/env python3
"""Draw the glyph pictures that docs/GLYPHS.md shows.

    glyphs.py [-l] [CHARGEN]

Reads docs/GLYPHS.md for pictures named img/glyphs/SET-XX.png and writes
each into docs/img/glyphs/: SET is c14 (chars14_mac, data/fonts), pg (the
C64 character ROM's first set, upper case and graphics) or pt (its second,
lower and upper case); XX the screen code in hex. All are drawn as our
programs show them: black ink on white paper (chars14_mac: a set bit is
paper; the ROM: a set bit is ink, codes $80-$FF reversed). CHARGEN: the
C64 character ROM (4 KB; default: VICE's, 901225-01).

The other SETs are our programs' own glyphs, those they draw into their
fonts (GLYPHS.md, Our own glyphs): tools/glyphs_ours.txt says where each
is in the sources (a file, a line found there, the bytes from it), so the
pictures follow the sources. -l lists them, each with its file and line.
"""
import os, re, shlex, struct, sys, zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ARGS = [a for a in sys.argv[1:] if a != '-l']
CHARGEN = ARGS[0] if ARGS else \
    '/Applications/vice-x86-64-sdl2-3.8/VICE.app/Contents/Resources/share/vice/C64/chargen-901225-01.bin'
SCALE = 3

def png(path, rows):
    """rows: lists of (r, g, b)"""
    h, w = len(rows), len(rows[0])
    raw = b''.join(b'\0' + bytes(c for px in row for c in px) for row in rows)
    def chunk(t, d):
        return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
    data = (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0))
            + chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b''))
    open(path, 'wb').write(data)

def value(t):
    """a ca65 number: $hex, %binary, decimal (a product: 2*8)"""
    v = 1
    for f in t.strip().split('*'):
        f = f.strip()
        v *= int(f[1:], 16) if f[0] == '$' else int(f[1:], 2) if f[0] == '%' else int(f)
    return v

def source_bytes(path, anchor, skip, n):
    """n bytes from the .byte/.res lines of path, from the first line where
    anchor is found, after skip; and that line's number"""
    lines = open(os.path.join(ROOT, path)).read().split('\n')
    at = next((i for i, l in enumerate(lines) if re.search(anchor, l)), None)
    if at is None:
        sys.exit(f'glyphs_ours.txt: "{anchor}" not in {path}')
    out = []
    for l in lines[at:]:
        code = l.split(';')[0]
        m = re.match(r'\s*(\w+:)?\s*\.(byte|res)\s+(.*)', code)
        if m and m.group(2) == 'byte':
            out += [value(t) for t in m.group(3).split(',')]
        elif m:
            cnt, _, fill = m.group(3).partition(',')
            out += [value(fill) if fill else 0] * value(cnt)
        if len(out) >= skip + n:
            return out[skip:skip + n], at + 1
    sys.exit(f'glyphs_ours.txt: too few bytes after "{anchor}" in {path}')

def ours(c14):
    """tools/glyphs_ours.txt: {SET-XX: (8 rows of 8 booleans, file:line)}"""
    res = {}
    for line in open(os.path.join(ROOT, 'tools/glyphs_ours.txt')):
        if not line.strip() or line.startswith('#'):
            continue
        f = shlex.split(line)
        if f[1] == 'big':                       # CALC's large characters
            name, path, anchor, half = f[0], f[2], f[3], f[4]
            setn, base = name.rstrip('+').split('-')
            lines = open(os.path.join(ROOT, path)).read().split('\n')
            at = next(i for i, l in enumerate(lines) if re.search(anchor, l))
            text = re.search(r'"([^"]*)"', lines[at]).group(1)
            for i, ch in enumerate(text):
                fc = ord(ch) & 0x3F | 0x80 if ord(ch) >= 0x40 else ord(ch) | 0x80
                g = c14[fc * 8:fc * 8 + 8]
                rows = g[0:4] if half == 'top' else g[4:8]
                g2 = [r for r in rows for _ in (0, 1)]
                b = [[not (r >> (7 - x)) & 1 for x in range(8)] for r in g2]
                res[f'{setn}-{int(base, 16) + i:02X}'] = (b, f'{path}:{at + 1} ({ch!r}, {half})')
            continue
        name, path, anchor = f[0], f[1], f[2]
        skip = int(f[3]) if len(f) > 3 else 0
        ink = len(f) > 4 and f[4] == 'ink'
        g, ln = source_bytes(path, anchor, skip, 8)
        b = [[bool((r >> (7 - x)) & 1) == ink for x in range(8)] for r in g]
        res[name] = (b, f'{path}:{ln}' + (f' (+{skip})' if skip else ''))
    return res

def bits(kind, code, c14, rom):
    """8 rows of 8 booleans: True = ink"""
    if kind == 'c14':
        g = c14[code * 8:code * 8 + 8]
        return [[not (b >> (7 - x)) & 1 for x in range(8)] for b in g]
    base = 0 if kind == 'pg' else 0x800
    g = rom[base + (code & 0x7F) * 8:base + (code & 0x7F) * 8 + 8]
    inv = code >= 0x80
    return [[bool((b >> (7 - x)) & 1) != inv for x in range(8)] for b in g]

def draw(path, b):
    ink, paper, edge = (0, 0, 0), (255, 255, 255), (190, 190, 190)
    n = 8 * SCALE + 2
    rows = [[edge] * n]
    for y in range(8):
        row = [edge] + [ink if b[y][x] else paper for x in range(8) for _ in range(SCALE)] + [edge]
        rows += [row] * SCALE
    rows.append([edge] * n)
    png(path, rows)

def main():
    c14 = open(os.path.join(ROOT, 'data/fonts/chars14_mac.bin'), 'rb').read()
    rom = open(CHARGEN, 'rb').read()
    doc = open(os.path.join(ROOT, 'docs/GLYPHS.md')).read()
    out = os.path.join(ROOT, 'docs/img/glyphs')
    os.makedirs(out, exist_ok=True)
    own = ours(c14)
    if '-l' in sys.argv:
        for name, (_, at) in own.items():
            print(f'{name}  {at}')
        return
    names = sorted(set(re.findall(r'img/glyphs/(([a-z0-9]+)-([0-9A-F]{2}))\.png', doc)))
    for name, kind, hx in names:
        if kind in ('c14', 'pg', 'pt'):
            b = bits(kind, int(hx, 16), c14, rom)
        elif name in own:
            b = own[name][0]
        else:
            sys.exit(f'glyphs.py: {name}.png: not in tools/glyphs_ours.txt')
        draw(os.path.join(out, name + '.png'), b)
    print(f'{len(names)} pictures in docs/img/glyphs')

main()
