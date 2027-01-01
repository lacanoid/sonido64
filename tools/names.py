#!/usr/bin/env python3
"""A table of names for the C64's programs (docs/languages/NAMES.md): C64.SYM from
data/names/c64.names.

    names.py SOURCE.names OUT.sym [MACHINE]     build (MACHINE: 64, 128)
    names.py -l FILE.sym                        a table as text (one of
                                                MASM64's SYM "NAME" too)

The source: a line a name: name, address (hex), kind, remark; # a comment.
Checked: a name in common/rom.inc has its address there; one that is not
there must be a chip's register, the screen or the colours. The C128's:
against c128/sys.inc, which has only the names run64 uses."""
import os, re, sys
D = os.path.dirname(os.path.abspath(__file__))
KINDS = ['name', 'routine', 'byte', 'word', 'list', 'text', 'write', 'read']
LOADAT = 0xA000                         # the PRG's address (readers choose their own)
OWN = [(0x0400, 0x07FF), (0xD000, 0xDFFF)]      # names rom.inc need not have


def read(path):
    """[(name, address, kind, n, remark)] in the source's order"""
    out = []
    for i, ln in enumerate(open(path), 1):
        w = ln.split('#')[0].split() if ln.startswith('#') else ln.split()
        if not w:
            continue
        name, at, kind = w[0], int(w[1], 16), w[2]
        if kind not in KINDS:
            raise SystemExit('%s:%d: no such kind: %s' % (path, i, kind))
        n, rest = {'word': 2}.get(kind, 1), w[3:]
        if kind in ('list', 'text'):
            n, rest = int(w[3]), w[4:]
        if not re.match(r'^[A-Z_][A-Z0-9_]{0,15}$', name) or name == 'A':
            raise SystemExit('%s:%d: not a name: %s' % (path, i, name))
        out.append((name, at, kind, n, ' '.join(rest)))
    return out


def check(names, machine=64):
    lib = 'c128/sys.inc' if machine == 128 else 'common/rom.inc'
    rom = dict(re.findall(r'^(\w+)\s*=\s*\$([0-9A-F]+)', open(os.path.join(D, '..', *lib.split('/'))).read(), re.M))
    bad = []
    seen = set()
    for name, at, kind, n, _ in names:
        if name in seen:
            bad.append('%s: twice' % name)
        seen.add(name)
        if name in rom:
            if int(rom[name], 16) != at:
                bad.append('%s: $%04X here, $%s in %s' % (name, at, rom[name], lib))
        elif machine != 128 and not any(a <= at <= b for a, b in OWN):
            bad.append('%s: not in common/rom.inc' % name)
    if bad:
        raise SystemExit('names.py: ' + '; '.join(bad))


def make(names, machine=0):
    """the file's bytes"""
    out = bytearray([LOADAT & 255, LOADAT >> 8]) + b'SYM' + bytes([1, machine, len(names) & 255, len(names) >> 8])
    for name, at, kind, n, _ in sorted(names, key=lambda x: x[1]):          # (a stable sort: aliases in order)
        k = KINDS.index(kind)
        out += bytes([k << 5 | len(name), at & 255, at >> 8])
        if kind in ('list', 'text'):
            out += bytes([n & 255, n >> 8])
        out += name.encode('ascii')
    return bytes(out + b'\0')


def parse(data):
    """(version, machine, [(name, address, kind, n)]) of a file's bytes"""
    assert data[2:5] == b'SYM', 'not a table of names'
    p, out = 9, []
    while data[p]:
        k, l = KINDS[data[p] >> 5], data[p] & 31
        at, n = data[p + 1] | data[p + 2] << 8, {'word': 2}.get(k, 1)
        p += 3
        if k in ('list', 'text'):
            n = data[p] | data[p + 1] << 8
            p += 2
        out.append((data[p:p + l].decode('ascii'), at, k, n))
        p += l
    assert len(out) == data[7] | data[8] << 8, 'the count is wrong'
    return data[5], data[6], out


if __name__ == '__main__':
    a = sys.argv[1:]
    if len(a) == 2 and a[0] == '-l':
        for name, at, k, n in parse(open(a[1], 'rb').read())[2]:
            print('%-16s %04X %s%s' % (name, at, k, ' %d' % n if k in ('list', 'text') else ''))
    elif len(a) in (2, 3):
        names, machine = read(a[0]), int(a[2]) if len(a) == 3 else 64
        check(names, machine)
        b = make(names, machine)
        open(a[1], 'wb').write(b)
        print('%s: %d names, %d bytes (%d blocks)' % (os.path.basename(a[1]), len(names), len(b), (len(b) + 253) // 254))
    else:
        raise SystemExit(__doc__)
