#!/usr/bin/env python3
"""patfile.py - PATCH64's patch files (docs/PATCH64.md).

  patfile.py IN.txt OUT.prg      a .PATCH file from its text: a line each,
                                 its number (0-9 the head, else the address,
                                 $E535 or 58677), a space, the REMX text
  patfile.py --list FILE.prg     what a patch file changes
  patfile.py --entries ROM.INC   PATCH64's table of the ROM entry points our
                                 programs call (rom.inc, part 2), as ca65 text
"""
import re, sys

HEAD = b'\x99"RUN64 RESOURCE":\x80'          # PRINT"RUN64 RESOURCE":END


def die(m):
    sys.exit('patfile: ' + m)


def runs(t):
    """the bytes of a line's text (bytes)"""
    if t[:1] == b'%':
        o, i = bytearray(), 1
        while i < len(t):
            if t[i] == 1:
                i += 1
                o.append(t[i] - 0x40)
            else:
                o.append(t[i])
            i += 1
        return bytes(o)
    o, i = bytearray(), 0
    hexa = lambda s: re.match(rb'[0-9A-F]*', s).group()
    while i < len(t):
        c = t[i:i+1]
        i += 1
        if c == b'"':
            while t[i:i+1] != b'"':
                if i >= len(t):
                    die('no closing quote: %r' % t)
                b = t[i]
                if b == 0x5C:
                    i += 1
                    b = t[i] | (0x80 if 0x41 <= t[i] <= 0x5A else 0)
                o.append(b)
                i += 1
            i += 1
        elif c == b'$':
            h = hexa(t[i:])
            if not h or len(h) & 1:
                die('hex digits in pairs: %r' % t)
            o += bytes.fromhex(h.decode())
            i += len(h)
        elif c == b'*':
            m = re.match(rb'(\d+),([0-9A-F]{2})', t[i:])
            if not m or not 0 < int(m[1]) < 256:
                die('*COUNT,HEX: %r' % t)
            o += bytes([int(m[2], 16)]) * int(m[1])
            i += m.end()
        elif c != b' ':
            die('not a run: %r' % t)
    return bytes(o)


def address(n):
    a = n + 0x8000 if n < 0x8000 else n
    if not (0xA000 <= a < 0xC000 or 0xE000 <= a):
        die('%d is not a ROM address' % n)
    return a


def make(src):
    lines, last = [(0, HEAD)], 0
    for l in open(src).read().split('\n'):
        l = l.rstrip()
        if not l or l[0] == '#':
            continue
        n, t = l.split(' ', 1)
        a = int(n[1:], 16) if n[0] == '$' else int(n)
        if a > 9:
            if a > 63999:
                a -= 0x8000
            t8 = t.encode('ascii')
            address(address(a) + len(runs(t8)) - 1)
        if len(t) > 247:
            die('a line is too long: ' + l)
        if t != t.upper():
            die('capitals only: ' + l)
        if t[0] == '?' and a < 10 and len(t) > 29 and not any(x[1][3:4] == b'?' for x in lines[1:]):
            die('what it is: 28 characters at most (PATCH64 /L): ' + l)
        lines.append((a, b'\x8fX ' + t.encode('ascii')))
    out, at = bytearray(b'\x01\x08'), 0x0801
    for n, t in lines:
        at += len(t) + 5
        out += at.to_bytes(2, 'little') + n.to_bytes(2, 'little') + t + b'\0'
    return bytes(out + b'\0\0')


def read(data):
    i, r = 2, []
    while data[i] | data[i+1]:
        e = data.index(0, i + 4)
        n = data[i+2] | data[i+3] << 8
        if data[i+4:i+6] == b'\x8fX':
            r.append((n, data[i+7:e]))
        i = e + 1
    return r


def changes(data):
    """address: byte, of a patch file"""
    d = {}
    for n, t in read(data):
        if n > 9:
            a = address(n)
            for k, b in enumerate(runs(t)):
                d[a+k] = b
    return d


def entries(inc):
    t = open(inc).read()
    t = t[t.index('; 2. Undocumented'):]
    out = {}
    for m in re.finditer(r'^(\w+) *= *\$([0-9A-F]{4})\b(.*(?:\n[ ;].*)*)', t, re.M):
        a = int(m[2], 16)
        if (0xA000 <= a < 0xC000 or 0xE000 <= a < 0xFF81) and 'data: no RAM' not in m[3] and m[1][:4] != 'MEM_':
            out[a] = m[1]
    a = sorted(out)
    print('; made by tools/patfile.py from rom.inc: the entry points, in order')
    print('PE_N = %d' % len(a))
    for name, op in (('pe_lo', '<'), ('pe_hi', '>')):
        print(name + ':')
        for x in a:
            print('        .byte %s$%04X ; %s' % (op, x, out[x]))


if __name__ == '__main__':
    v = sys.argv[1:]
    if v[:1] == ['--entries']:
        entries(v[1])
    elif v[:1] == ['--list']:
        for n, t in read(open(v[1], 'rb').read()):
            print(n if n < 10 else '$%04X' % address(n), t.decode('latin-1'))
    elif len(v) == 2:
        open(v[1], 'wb').write(make(v[0]))
    else:
        sys.exit(__doc__)
