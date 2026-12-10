#!/usr/bin/env python3
"""sn64src.py FILE.SN64 OUT.s: a Sonido64 table file (docs/FILES.md) back
into a table source, as data/tables/*.s (the reverse of fxtable.py --prg).

For the interface's sounds: edit UI.SN64 in Sonido64, save it, copy it off
the disk (c1541 ... -read ui.sn64), then

    python3 tools/sn64src.py ui.sn64 data/tables/ui.s

and build: xdos64 carries the new sounds. The header comment of OUT is
kept when OUT is there already."""
import sys

src, out = sys.argv[1:3]
d = open(src, 'rb').read()
if d[2:5] != b'SFX' or d[5] != 1:
    sys.exit(f'{src}: not a Sonido64 table (format 1)')
n = d[6]
rows = d[7:7 + 12 * n]
names = d[7 + 12 * n:7 + 20 * n]
if len(rows) != 12 * n or len(names) != 8 * n:
    sys.exit(f'{src}: short: {n} effects announced')
head = []
try:
    for line in open(out):
        if not line.startswith(';'):
            break
        head.append(line.rstrip('\n'))
except FileNotFoundError:
    head = [f'; made from {src} by tools/sn64src.py']
lines = head + ['', 'fx_tab:']
for i in range(n):
    r = ', '.join(f'${b:02X}' for b in rows[12 * i:12 * i + 12])
    nm = names[8 * i:8 * i + 8].decode('latin-1').rstrip()
    lines.append(f'.byte {r}   ; {i} {nm}')
open(out, 'w').write('\n'.join(lines) + '\n')
print(f'{out}: {n} effects')
