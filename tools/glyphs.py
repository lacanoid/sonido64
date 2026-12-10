#!/usr/bin/env python3
"""Draw the glyph pictures that docs/GLYPHS.md shows.

    glyphs.py [CHARGEN]

Reads docs/GLYPHS.md for pictures named img/glyphs/SET-XX.png and writes
each into docs/img/glyphs/: SET is c14 (chars14_mac, data/fonts), pg (the
C64 character ROM's first set, upper case and graphics) or pt (its second,
lower and upper case); XX the screen code in hex. All are drawn as our
programs show them: black ink on white paper (chars14_mac: a set bit is
paper; the ROM: a set bit is ink, codes $80-$FF reversed). CHARGEN: the
C64 character ROM (4 KB; default: VICE's, 901225-01).
"""
import os, re, struct, sys, zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CHARGEN = sys.argv[1] if len(sys.argv) > 1 else \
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
    names = sorted(set(re.findall(r'img/glyphs/((c14|pg|pt)-([0-9A-F]{2}))\.png', doc)))
    for name, kind, hx in names:
        draw(os.path.join(out, name + '.png'), bits(kind, int(hx, 16), c14, rom))
    print(f'{len(names)} pictures in docs/img/glyphs')

main()
