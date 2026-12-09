#!/usr/bin/env python3
"""Turn an effect table source (data/joust64_fx.s format) into a ca65 module
with the rows and the 8-character names (PETSCII upper case, space padded).

    fxtable.py data/joust64_fx.s LABEL > build/LABEL.s

Exports LABEL_rows, LABEL_names and LABEL_count. A row is a `.byte` line of
12 values; its name is the comment after it, without the leading number.
"""
import re, sys

src, label = sys.argv[1], sys.argv[2]
rows, names = [], []
for n, line in enumerate(open(src), 1):
    m = re.match(r'\s*\.byte\s+([^;]*?)\s*(?:;\s*(.*))?$', line)
    if not m:
        continue
    vals = [v.strip() for v in m.group(1).split(',')]
    if len(vals) != 12:
        sys.exit(f'{src}:{n}: a row needs 12 bytes, found {len(vals)}')
    name = re.sub(r'^\d+\s*', '', (m.group(2) or '').strip()).upper()[:8]
    if any(not (0x20 <= ord(c) <= 0x5F) for c in name):
        sys.exit(f'{src}:{n}: name {name!r} has characters outside PETSCII $20-$5F')
    rows.append(', '.join(vals))
    names.append(name.ljust(8))
if not 1 <= len(rows) <= 255:
    sys.exit(f'{src}: {len(rows)} rows (1-255 allowed)')

out = [f'; generated from {src} by tools/fxtable.py; do not edit',
       f'        .export {label}_rows, {label}_names, {label}_count',
       f'{label}_count = {len(rows)}',
       '        .segment "RODATA"',
       f'{label}_rows:']
out += [f'        .byte {r}   ; {i} {names[i].rstrip()}' for i, r in enumerate(rows)]
out.append(f'{label}_names:')
out += [f'        .byte "{nm}"' for nm in names]
print('\n'.join(out))
