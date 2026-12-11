#!/usr/bin/env python3
"""Turn an effect table source (data/tables/*.s format) into a ca65 module
with the rows and the 8-character names (PETSCII upper case, space padded).

    fxtable.py [--drop-digit-names] data/tables/game.s LABEL > build/LABEL.s
    fxtable.py [--drop-digit-names] --prg data/tables/game.s OUT.prg

The second form writes a Sonido64 table file (docs/FILES.md): load address
$C000, "SFX", format 1, the number of effects, the rows, the names.

Exports LABEL_rows, LABEL_names and LABEL_count. A row is a `.byte` line of
12 values; its name is the comment after it, without the leading number.

--drop-digit-names leaves out effects with a digit in the name, except one
that a kept effect chains to (byte 11), and renumbers the chains.
"""
import re, sys

args = sys.argv[1:]
drop = '--drop-digit-names' in args
prg = '--prg' in args
args = [a for a in args if a not in ('--drop-digit-names', '--prg')]
src, label = args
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
if drop:
    def num(v):
        v = v.strip()
        return int(v[1:], 16) if v.startswith('$') else int(v)
    keep = [not any(c.isdigit() for c in nm) for nm in names]
    changed = True
    while changed:                      # chain targets of kept effects stay
        changed = False
        for i, r in enumerate(rows):
            nx = num(r.split(',')[11])
            if keep[i] and nx != 0xFF and nx < len(rows) and not keep[nx]:
                keep[nx] = changed = True
    new = {}
    for i, k in enumerate(keep):
        if k:
            new[i] = len(new)
    out_rows = []
    for i, r in enumerate(rows):
        if keep[i]:
            v = r.split(',')
            nx = num(v[11])
            v[11] = ' $FF' if nx == 0xFF or nx not in new else f' ${new[nx]:02X}'
            out_rows.append(','.join(v))
    names = [nm for i, nm in enumerate(names) if keep[i]]
    rows = out_rows

if not 1 <= len(rows) <= 255:
    sys.exit(f'{src}: {len(rows)} rows (1-255 allowed)')

if prg:
    def num(v):
        v = v.strip()
        return int(v[1:], 16) if v.startswith('$') else int(v)
    data = bytes([0x00, 0xC0]) + b'SFX' + bytes([1, len(rows)])
    for r in rows:
        data += bytes(num(v) for v in r.split(','))
    for nm in names:
        data += nm.encode('ascii')
    open(label, 'wb').write(data)
    sys.exit(0)

out = [f'; generated from {src} by tools/fxtable.py; do not edit',
       f'        .export {label}_rows, {label}_names, {label}_count',
       f'{label}_count = {len(rows)}',
       '        .segment "RODATA"',
       f'{label}_rows:']
out += [f'        .byte {r}   ; {i} {names[i].rstrip()}' for i, r in enumerate(rows)]
out.append(f'{label}_names:')
out += [f'        .byte "{nm}"' for nm in names]
print('\n'.join(out))
