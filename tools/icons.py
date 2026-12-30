#!/usr/bin/env python3
"""icons.py - DESK's icons (docs/DESK.md): pictures of PETSCII characters
written as text, in a program's resource lines (data/apps/NAME.r64.txt,
lines 4352, the icon, and 4353, the same selected) or DESK's own.

A picture is `%` and its cells, row after row:
    /       the next row            #7      the colour (0-9, A-F)
    [ ]     reversed on, off        .       a cell left out (the desk)
    ^A      SHIFT + A's graphic     _A      C= + A's graphic
    'A      the character itself (for one with a meaning here)
    other   the character (a space: an empty cell)
The colour and [ go on over the rows.

    icons.py --icons OUT.txt NAME.r64.txt ...    -ICONS's lines
    icons.py --desk OUT.txt DESK.txt NAME.r64.txt ...   -DESK's lines
    icons.py --png OUT.png CHARGEN FILE.txt ...  all of them, drawn
OUT.txt is for tools/lines.py. DESK.txt: `[NAME]` a page, then a line an icon, `X Y PICTURE
NAME ["WHAT"]`: the picture's file (- the general one), the name under it,
what it starts (else what the picture's file says: its ^ line, or
NAME.R64).
"""
import os, shlex, struct, sys, zlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lines

# C= + a key, PETSCII (the KERNAL's table)
CBM = dict(zip('ABCDEFGHIJKLMNOPQRSTUVWXYZ', bytes.fromhex(
    'B0BFBCACB1BBA5B4A2B5A1B6A7AAB9AFABB2AEA3B8BEB3BDB7AD')))
CBM.update({'+': 0xA6, '-': 0xDC, '*': 0xDF, '\\': 0xA8, '@': 0xA4})
SHIFT = {c: 0xC0 | (ord(c) & 31) for c in 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'}
SHIFT.update({'+': 0xDB, '-': 0xDD, '*': 0xC0, '\\': 0xA9, '@': 0xBA, '^': 0xDE})
MAXW, MAXH = 12, 10

def screen(p):
    """PETSCII to a screen code."""
    if p < 0x40: return p
    if p < 0x60: return p - 0x40
    if 0xA0 <= p < 0xC0: return p - 0x40
    if 0xC0 <= p < 0xE0: return p - 0x80
    raise ValueError(p)

def parse(text):
    """The rows of a picture: cells (code, colour), None left out."""
    if text[0] != '%': raise ValueError('no %')
    rows, col, rev, i = [[]], 1, 0, 1
    while i < len(text):
        c = text[i]; i += 1
        if c == '/': rows.append([]); continue
        if c == '#': col = int(text[i], 16); i += 1; continue
        if c == '[': rev = 0x80; continue
        if c == ']': rev = 0; continue
        if c == '.': rows[-1].append(None); continue
        if c == '^': p = SHIFT[text[i]]; i += 1
        elif c == '_': p = CBM[text[i]]; i += 1
        elif c == "'": p = ord(text[i]); i += 1
        else: p = ord(c)
        rows[-1].append((screen(p) | rev, col))
    if len(rows) > MAXH or max(map(len, rows)) > MAXW:
        raise ValueError(f'larger than {MAXW} x {MAXH}')
    return rows

def of(path):
    """A file's pictures: {line: text}."""
    out = {}
    for n, t in lines.read(path):
        t = t.decode()
        if n >> 8 == 0x11 and t[:1] == '%':
            try: parse(t)
            except (ValueError, KeyError, IndexError) as e:
                sys.exit(f'{path}: line {n}: {e!r}')
            out[n] = t
    return out

def start(path):
    """What an icon file starts: its ^ line, else NAME.R64 (data/apps),
    else nothing (data/icons: a picture only)."""
    for _, t in lines.read(path):
        if t[:1] == b'^': return t.decode()
    sub = 'DEMOS/' if name(path) == 'DEEPNOTE' else ''     # (APPS's folder when installed)
    return f'^*://:{sub}{name(path)}.R64' if 'data/apps' in path else None

def name(path): return os.path.basename(path).split('.')[0].upper()

def png(out, rom, files):
    font = open(rom, 'rb').read()
    pal = [bytes.fromhex(x) for x in '''000000 FFFFFF 813338 75CEC8 8E3C97 56AC4D
        2E2C9B EDF171 8E5029 553800 C46C71 4A4A4A 7B7B7B A9FF9F 706DEB B2B2B2'''.split()]
    W, H = 40, 0
    cells, x, y, hh = {}, 1, 1, 0
    for f in files:
        ic = of(f)
        for n in sorted(ic):
            rows = parse(ic[n])
            lab = (name(f) if n < 4354 else '') + ('*' if n & 1 else '') + ('' if n < 4354 else str(n))
            w = max(max(map(len, rows)), len(lab))
            if x + w > W - 1: x, y, hh = 1, y + hh + 2, 0
            for r, row in enumerate(rows):
                for c, cell in enumerate(row):
                    if cell: cells[x + c + (w - max(map(len, rows))) // 2, y + r] = cell
            for c, ch in enumerate(lab): cells[x + c, y + len(rows)] = (screen(ord(ch)), 1)
            x += w + 2; hh = max(hh, len(rows))
    H = y + hh + 2
    px = [[6] * (W * 8) for _ in range(H * 8)]
    for (cx, cy), (code, col) in cells.items():
        for r in range(8):
            b = font[(code) * 8 + r]
            for k in range(8):
                if b >> (7 - k) & 1: px[cy * 8 + r][cx * 8 + k] = col
    Z = 3
    raw = b''.join((b'\0' + b''.join(pal[v] * Z for v in row)) * Z for row in px)
    def ch(t, d): return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
    open(out, 'wb').write(b'\x89PNG\r\n\x1a\n' + ch(b'IHDR', struct.pack('>IIBBBBB', W*8*Z, H*8*Z, 8, 2, 0, 0, 0))
        + ch(b'IDAT', zlib.compress(raw)) + ch(b'IEND', b''))

def write(out, entries):
    with open(out, 'w') as f:
        for i, e in enumerate(entries):
            for j, t in enumerate(e): f.write(f'{100 * (i + 1) + j} {t}\n')

if __name__ == '__main__':
    a = sys.argv[1:]
    if len(a) < 3: sys.exit(__doc__)
    if a[0] == '--png':
        png(a[1], a[2], a[3:])
    elif a[0] == '--icons':
        write(a[1], sorted([start(f)] + [t for _, t in sorted(of(f).items())]
                           for f in a[2:] if of(f) and start(f)))
    elif a[0] == '--desk':
        pics = {name(f): [t for _, t in sorted(of(f).items())] for f in a[3:]}
        st = {name(f): start(f) for f in a[3:]}
        ent = []
        for n, l in enumerate(open(a[2]), 1):
            w = shlex.split(l, comments=True)
            if not w: continue
            if w[0][0] == '[': ent.append([':' + w[0].strip('[]')]); continue
            x, y, pic, label = int(w[0]), int(w[1]), w[2], w[3]
            pic = pic.upper(); what = '^' + w[4] if len(w) > 4 else st.get(pic)
            if not what: sys.exit(f'{a[2]}:{n}: {pic}: starts nothing')
            ent.append([what, f'@{x:02d},{y:02d} {label}'] + pics.get(pic, []))
        write(a[1], ent)
    else: sys.exit(__doc__)
