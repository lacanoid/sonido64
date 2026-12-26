"""XBASE in the simulator (../sim.py): lines typed, the text back"""
import os, sys
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
sys.path.append(os.path.join(D, '..', 'aljabr'))
sys.path.append(os.path.join(D, '..', '..', 'tools'))
import mpushim
mpushim.install()                       # (py65, or a stand-in)
from sim import C64, Disk, sys_address
import dbf
PRG = open(os.path.join(D, 'xbase.r64'), 'rb').read() if os.path.exists(os.path.join(D, 'xbase.r64')) else b''


def topet(s):
    return ''.join(chr(ord(c) - 32 if 'a' <= c <= 'z' else ord(c) + 0x80 if 'A' <= c <= 'Z' else 13 if c == '\n' else ord(c)) for c in s)


def fromp(bs):
    return ''.join(chr(b + 32) if 0x41 <= b <= 0x5A else chr(b - 0x80) if 0xC1 <= b <= 0xDA else '\n' if b == 13 else
                   chr(b) if 32 <= b < 127 else '\f' if b == 147 else '' for b in bs)


def run(lines, keys=(), disk=None, args=None, steps=60_000_000):
    d = disk if isinstance(disk, Disk) else Disk({} if disk is None else disk)
    c = C64([topet(l) if isinstance(l, str) else (l[0], topet(l[1])) for l in lines], keys, d, args, max_steps=steps)
    c.mem[0x0326], c.mem[0x0327] = 0xCA, 0xF1
    c.load_prg(PRG)
    end = 0x801 + len(PRG) - 2          # what is in memory at the start: junk, as on a C64
    c.mem[end:0xBF00] = bytes((i * 167 + 91) & 255 for i in range(0xBF00 - end))
    try:
        c.run(sys_address(PRG))
    except RuntimeError as e:           # (a BRK: where we were, by the labels)
        import bisect
        lb = sorted((int(l.split()[1], 16), l.split()[2][1:]) for l in open(os.path.join(D, 'build.lbl')))
        at = lambda a: '%s+%d' % ((lb[bisect.bisect_right(lb, (a, '~')) - 1])[1], a - (lb[bisect.bisect_right(lb, (a, '~')) - 1])[0])
        st = [c.mem[0x101 + i] | c.mem[0x102 + i] << 8 for i in range(c.mpu.sp - 6, 0xF5)]
        c.halt = '%s; stack %s' % (e, ' '.join(at(a) for a in st if 0x1000 < a < 0x5400))
    c.text = fromp(c.out)
    return c


def answers(lines, **kw):
    """what each line printed (the last line: up to the end)"""
    c = run(lines, **kw)
    t = c.text
    out = []
    for i, l in enumerate(lines):
        t = t.split('. ' + l + '\n', 1)
        if len(t) < 2:
            out.append(None)
            break
        t = t[1]
        n = lines[i + 1] if i + 1 < len(lines) else None
        u = t.split('. ' + n + '\n', 1)[0] if n is not None else t.removesuffix('. ')
        out.append(u.rstrip('\n'))
    return out, c
