#!/usr/bin/env python3
"""clay_test.py OLD.prg OLD.lbl NEW.prg NEW.lbl [N]: two builds of ASSIGN do
the same: what they print, and the table they give xdos64, for many command
lines and tables, from junk memory and registers (tools/sim6502.py)."""
import os
import random
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sim6502 import CPU     # noqa: E402

XSTUB, XSIG, XFN, BUF, COUNT, K_SHDEV = 0xCE00, 0xCDFE, 0xCC0E, 0x200, 0x0B, 0x11A
CHROUT, LINPRT = 0xFFD2, 0xBDCD


def labels(f):
    out = {}
    for l in open(f):
        _, a, n = l.split()
        out[n[1:]] = int(a, 16)
    return out


def table(r, full=False):
    """a table like xdos64's: 16 bytes, then entries"""
    t = bytearray(r.randrange(256) for _ in range(256))
    e = bytearray()
    for _ in range(r.randrange(12) if not full else 40):
        n = ''.join(r.choice('ABC') for _ in range(r.randint(1, r.choice((1, 4))))) + ':'
        for k in range(r.choice((1, 1, 1, 2, 3))):
            f = r.choice((0, 0, 0x80)) | (0x40 if k else 0)
            p = ''.join(r.choice('ABC/:.') for _ in range(r.choice((0, 3, 9, 30, 50))))
            b = ((n if not k else '') + p).encode()
            if 16 + len(e) + 2 + len(b) < 192:
                e += bytes([f | len(b) + 2, r.choice((8, 9, 10, 11, 30, 0xFE, 0xFF))]) + b
    t[16:192] = e + bytes(176 - len(e))
    return bytes(t)


def line(r):
    k = r.randrange(10)
    n = ''.join(r.choice('ABC') for _ in range(r.choice((1, 1, 2, 3, 4, 5)))) if k else r.choice(('U', 'UA', '', 'a', '1'))
    s = ' ' * r.randrange(3) + n + r.choice((':', ':', '', '::', ';'))[:r.randint(0, 2)]
    if r.randrange(4):
        s += ' ' * r.randint(1, 2) + r.choice(('8', '9', '10', '11', '30', '31', '7', '0', '99', '*', '100', 'AB:', 'C:', 'ABCDE:', 'A', '/', '-'))
        s += r.choice((':', '', '')) + ''.join(r.choice('ABC/:.') for _ in range(r.choice((0, 3, 9, 33, 34, 35, 55, 56, 57, 60))))
        s += r.choice(('', '', ' ', ' /A', '  /A ', ' /B', ' /AX', ' X', ' /'))
    return s.encode()[:88]


def run(prg, lab, seed, text, tab, there, token, shdev):
    r = random.Random(seed)
    c = CPU()
    c.load(0, bytes(r.randrange(256) for _ in range(0x300)))
    c.load(0x2801, bytes(r.randrange(256) for _ in range(0x200)))
    c.load(0x2000, bytes(r.randrange(256) for _ in range(0x200)))
    c.a, c.x, c.y, c.c, c.sp = r.randrange(256), r.randrange(256), r.randrange(256), r.randrange(2), r.randrange(0x40, 0xF0)
    d = open(prg, 'rb').read()
    c.load(d[0] | d[1] << 8, d[2:])
    c.load(BUF, (b'\x80' if token else b'P') + text + b'\0')
    c.m[COUNT] = 1
    c.load(XSIG, b'XU' if there else b'X?')
    c.m[K_SHDEV] = shdev
    out, sp = [], c.sp
    c.m[CHROUT] = c.m[LINPRT] = c.m[XSTUB] = 0x02        # (a stop: done here)

    def junk(what):
        for q in what:
            setattr(c, q, r.randrange(256))

    def trap():
        c.pc = (c.pc - 1) & 0xFFFF
        if c.pc == CHROUT:
            out.append(c.a)
        elif c.pc == LINPRT:
            out.extend(str(c.a << 8 | c.x).encode())
            junk('axy')
        else:
            f, at = c.m[XFN], c.x | c.y << 8
            c.c = 0
            if f != 39:
                raise RuntimeError('function %d' % f)
            if c.a == 3:
                if there == 1:
                    c.load(at, tab)
                else:
                    c.c = 1
            elif c.a == 4:
                out.append(('table', bytes(c.m[at + 16:at + 192])))
            else:
                raise RuntimeError('assign %d' % c.a)
            junk('axy')
        c.ops[0x60]()
    c.ops[0x02] = trap
    c.call(lab.get('start') or lab.get('clay_start') or lab['p_start'], 5000000)
    if c.sp != sp:
        raise RuntimeError('the stack')
    return out, c.cycles


def one(job):
    s, old, new = job
    r = random.Random(s)
    text = line(r) if r.randrange(8) else b' ' * r.randrange(3)
    tab = table(r, r.randrange(12) == 0)
    there, token, shdev = r.choice((1,) * 15 + (0, 2)), r.randrange(20) == 0, r.choice((8, 9, 10, 11))
    res = []
    for prg, lab in (old, new):
        try:
            res.append(run(prg, lab, s, text, tab, there, token, shdev))
        except RuntimeError as e:
            res.append((str(e), 0))
    return s, text, there, token, res


def main(a):
    from multiprocessing import Pool
    old, new = (a[0], labels(a[1])), (a[2], labels(a[3]))
    n = int(a[4]) if len(a) > 4 else 3000
    bad, kinds, ops = 0, {}, [0, 0]
    with Pool(6) as pool:
        for s, text, there, token, res in pool.imap(one, [(s, old, new) for s in range(n)], 50):
            o = res[0][0]
            k = o if isinstance(o, str) else 'table' if any(isinstance(x, tuple) for x in o) else bytes(o[:8]).decode('latin1') if o[:1] == [63] else 'list'
            kinds[k] = kinds.get(k, 0) + 1
            ops = [ops[0] + res[0][1], ops[1] + res[1][1]]
            if o != res[1][0]:
                bad += 1
                if bad < 5:
                    print('DIFFERENT', s, text, there, token)
                    for q, _ in res:
                        print('   ', q if isinstance(q, str) else [bytes(z for z in q if isinstance(z, int)), [z for z in q if not isinstance(z, int)]])
    print('%d command lines, %d different; %s; instructions %d and %d' % (n, bad, kinds, *ops))
    return bad


if __name__ == '__main__':
    sys.exit(bool(main(sys.argv[1:])))
