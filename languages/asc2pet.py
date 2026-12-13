#!/usr/bin/env python3
"""asc2pet.py IN OUT: ASCII text as PETSCII in the lower and upper case set,
the same rules as run64's tools/asc2pet.py: a-z -> $41-$5A, A-Z -> $C1-$DA,
LF -> CR, ` -> $C0 (READ's code mark), _ -> $A4."""
import sys
def convert(text):
    out = bytearray()
    for n, ch in enumerate(text):
        c = ord(ch)
        if ch == '`': out.append(0xC0)
        elif c == 0x0A: out.append(0x0D)
        elif 0x61 <= c <= 0x7A: out.append(c - 0x20)
        elif 0x41 <= c <= 0x5A: out.append(c + 0x80)
        elif c == 0x5F: out.append(0xA4)
        elif 0x20 <= c <= 0x40 or c in (0x5B, 0x5D, 0x5E): out.append(c)
        else: sys.exit('no PETSCII for %r (character %d)' % (ch, n))
    return bytes(out)
if __name__ == '__main__':
    open(sys.argv[2], 'wb').write(convert(open(sys.argv[1], encoding='utf-8').read()))
