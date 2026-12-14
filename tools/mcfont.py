#!/usr/bin/env python3
"""mcfont.py: data/fonts/tiles_mc.bin, PUZZLE's multicolour tile font,
from data/fonts/tiles_mc.txt (the masks, the rule: see that file).

    mcfont.py [--png FILE]

--png: a picture of the 256 characters (16 x 16, colours 0 1 2 3 as
black, light blue, orange, white), to look at.

As a module: glyphs() gives the 256 characters as lists of 32 pixels
(0-3, row by row); masks() the masks by name (lists of 32 0/1)."""
import os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, '..', 'data', 'fonts', 'tiles_mc.txt')
OUT = os.path.join(HERE, '..', 'data', 'fonts', 'tiles_mc.bin')
PAIRS = [(1, 0), (2, 0), (3, 0), (0, 1), (2, 1), (3, 1),
         (0, 2), (1, 2), (3, 2), (0, 3), (1, 3), (2, 3)]


def parse():
    solids, masks, cur = {}, [], None
    for line in open(SRC):
        line = line.split(';')[0].strip()
        if not line:
            continue
        w = line.split()
        if w[0] == 'solid':
            solids[int(w[1].lstrip('$'), 16)] = int(w[2])
        elif w[0] == 'mask':
            cur = (w[1], [])
            masks.append(cur)
        else:
            assert len(line) == 4 and set(line) <= set('#.'), line
            cur[1].extend(1 if ch == '#' else 0 for ch in line)
    for name, bits in masks:
        assert len(bits) == 32, name
    return solids, masks


def masks():
    return {n: b for n, b in parse()[1]}


def glyphs():
    solids, ms = parse()
    rest = [[a if b else c for b in bits] for _, bits in ms for a, c in PAIRS]
    assert len(rest) + len(solids) == 256, len(rest)
    out = []
    for code in range(256):
        out.append([solids[code]] * 32 if code in solids else rest.pop(0))
    return out


def main():
    gl = glyphs()
    data = bytearray()
    for g in gl:
        for y in range(8):
            b = 0
            for x in range(4):
                b = b << 2 | g[y * 4 + x]
            data.append(b)
    open(OUT, 'wb').write(data)
    print(f'{OUT}: {len(gl)} characters, {len(data)} bytes')
    if len(sys.argv) > 2 and sys.argv[1] == '--png':
        import struct, zlib
        pal = [b'\0\0\0', bytes.fromhex('706DEB'), bytes.fromhex('8E5029'), b'\xff\xff\xff']
        grey = b'\x40\x40\x40'
        raw = b''
        for py in range(16 * 9):
            raw += b'\0'
            for px in range(16 * 9):
                cy, y, cx, x = py // 9, py % 9, px // 9, px % 9
                raw += grey if y == 8 or x == 8 else pal[gl[cy * 16 + cx][y * 4 + x // 2]]
        def chunk(t, d):
            return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
        with open(sys.argv[2], 'wb') as f:
            f.write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', 144, 144, 8, 2, 0, 0, 0))
                    + chunk(b'IDAT', zlib.compress(raw)) + chunk(b'IEND', b''))
        print(sys.argv[2])


if __name__ == '__main__':
    main()
