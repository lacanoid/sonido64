#!/usr/bin/env python3
"""asc2pet.py IN OUT: an ASCII text file as PETSCII text (the lower and
upper case set): letters swapped as PETSCII has them, LF -> CR, "_" ->
$A4 (PETSCII's underscore, as petcat has it: a blank in a checklist,
docs/CHECKLIST.md), "^" as it is (the up arrow: a run line), the
Unicode "←" (UTF-8) -> $5F (PETSCII's back arrow: a checklist's
[←] needs more work, CHECKLIST 0.19), "`" -> $C0 (SHIFT + *, what the
C64 types for it: Markdown's code mark in READ), "\\" as it is ($5C,
the pound sign, which chars14_mac shows as \\: REGEX's help); for the example text files on the disks (docs/SYS.md,
ASCII and PETSCII). tools/checkread.py reads them back."""
import sys
out = bytearray()
for ch in open(sys.argv[1], 'rb').read().decode('utf-8'):
    c = ord(ch)
    if ch == '\u2190':              # <- -> $5F
        out.append(0x5F)
    elif ch == '`':               # ` -> $C0 (SHIFT + *: READ's code mark)
        out.append(0xC0)
    elif c == 0x0A:
        out.append(0x0D)
    elif 0x61 <= c <= 0x7A:      # a-z -> $41-$5A
        out.append(c - 0x20)
    elif 0x41 <= c <= 0x5A:      # A-Z -> $C1-$DA
        out.append(c + 0x80)
    elif c == 0x5F:              # _ -> $A4
        out.append(0xA4)
    elif 0x20 <= c <= 0x40 or c in (0x5B, 0x5C, 0x5D, 0x5E):   # (^: PETSCII's up
        out.append(c)                   #  arrow, the same byte; \: the pound sign)
    else:
        sys.exit(f'{sys.argv[1]}: no PETSCII for {ch!r}')
open(sys.argv[2], 'wb').write(out)
