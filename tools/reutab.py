#!/usr/bin/env python3
"""reutab.py - XDOS_REU, the REU's partitions, as xdos64's table (docs/XDOS.md,
Partitions), for the core CLI carries, which has no room for the parser:

    reutab.py FILE "XDOS 07 07,RAMDISK 00 03"   ->  FILE: .byte lines

16 bytes a partition, at most 4: the name (12), first page, first bank, last
page, last bank ($FF: the REU's last). Written only when it changes; prints
FILE. The same rules as xdos64's own parser.
"""
import re, sys

path, text = sys.argv[1:3]


def bad(what):
    sys.exit(f'XDOS_REU: {what}: not a partition (NAME FIRST [LAST], hex)')


parts = []
for p in (text.upper().split(",") if text.strip() else []):
    w = p.split()
    if not 2 <= len(w) <= 3 or len(w[0]) > 12 or any(
            not re.fullmatch(r'([0-9A-F]{2}){1,3}', x) for x in w[1:]):
        bad(p)
    first = bytes.fromhex(w[1].ljust(6, '0'))
    last = bytes.fromhex(w[2].ljust(6, 'F')) if len(w) == 3 else b'\xff\xff\xff'
    if first[2] != 0 or last[2] != 0xFF or last[:2] < first[:2]:
        bad(p)
    parts.append((w[0], first, last))
if len(parts) > 4:
    bad(parts[4][0])
o = sorted(parts, key=lambda x: x[1])
for a, b in zip(o, o[1:]):
    if a[2][:2] >= b[1][:2]:
        bad(f'{a[0]} and {b[0]} overlap')
out = '; made by tools/reutab.py from XDOS_REU\n'
for n, f, l in parts:
    row = n.encode().ljust(12, b'\0') + bytes([f[1], f[0], l[1], l[0]])
    out += '        .byte ' + ','.join(f'${b:02X}' for b in row) + '\n'
try:
    old = open(path).read()
except OSError:
    old = None
if old != out:
    open(path, 'w').write(out)
print(path)
