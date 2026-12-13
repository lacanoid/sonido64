#!/usr/bin/env python3
"""fxreloc.py A B OUT [MAXBYTES]: xdos64's effects part made relocatable
by pages (xdos/fxpart.s). A is the part linked at $1000, B at $2000: a byte
that differs by $10 is the high byte of an address in the part. OUT: the
code as linked at $0000 (those bytes less $10), then a bitmap, a bit a byte
of code (bit 0 of byte 0 first), set where xdos64's fx_get adds the page
of the buffer it is put in."""
import sys

a = open(sys.argv[1], 'rb').read()
b = open(sys.argv[2], 'rb').read()
limit = int(sys.argv[4], 0) if len(sys.argv) > 4 else 0x600
if len(a) != len(b):
    sys.exit("fxreloc: the two links differ in length")
n = len(a)
if a[3] | (a[4] << 8) != n:
    sys.exit("fxreloc: the length at offset 3 is not the code's")
code = bytearray(a)
bits = bytearray((n + 7) // 8)
marks = 0
for i in range(n):
    d = (b[i] - a[i]) & 0xFF
    if d == 0:
        continue
    if d != 0x10:
        sys.exit("fxreloc: byte %d differs by $%02X, not a page's high byte" % (i, d))
    code[i] = (a[i] - 0x10) & 0xFF
    bits[i >> 3] |= 1 << (i & 7)
    marks += 1
out = bytes(code) + bytes(bits)
if len(out) > limit:
    sys.exit("fxreloc: %d bytes, more than the buffer's %d" % (len(out), limit))
open(sys.argv[3], 'wb').write(out)
print("fxreloc: %d bytes of code, %d relocated, bitmap %d: %d in all"
      % (n, marks, len(bits), len(out)))
