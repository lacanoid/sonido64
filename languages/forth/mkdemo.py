#!/usr/bin/env python3
"""mkdemo.py NAME WORD: examples/name.fth compiled in the simulator and made
a program (MAKE) that starts WORD, ../disk/forth64/name.prg: compiling takes
FORTH a minute or two on a C64, here a second (../fastsim.py). Run it again when forth.r64 or the example
changes. NAME's parts (NAME-*.FTH) are there for INCLUDE."""
import glob, os, sys
D = os.path.dirname(os.path.abspath(__file__))
L = os.path.dirname(D)
sys.path[:0] = [D, os.path.join(L, 'aljabr'), L]
import mpushim; mpushim.install()
import fastsim
from sim import C64, Disk, sys_address
name, word = sys.argv[1].upper(), sys.argv[2].upper()
low = name.lower()
files, made = {}, None
def code():
    """LOGO.ASM assembled: ((address, bytes) for THE-CODE and for SINES)"""
    import asm6502, re
    f = open(os.path.join(D, 'examples', 'logo-turtle.fth')).read()
    at = int(re.search(r'\$(\w+) THE-CODE', f)[1], 16)
    end, tab = 0xCC00, 0x7080
    a = open(os.path.join(D, 'examples', 'logo.asm')).read().split(';@DATA')
    b, t = (bytes(asm6502.Assembler(o).assemble(x)[0]) for o, x in ((at, a[0]), (tab, ';' + a[1])))
    print('the machine code: %d bytes, %d free' % (len(b), end - at - len(b)))
    assert at + len(b) <= end and tab + len(t) <= 0x7180, 'too long'
    return (tab, t), (at, b)


def add_piece(prg, at, b):
    """one more piece in a program MAKE made: its table (build.asm, step 5)
    says where each goes, in the order of their places"""
    w = lambda a: prg[a] | prg[a + 1] << 8
    lab = {l.split()[2].strip('.'): int(l.split()[1], 16) for l in open(os.path.join(D, 'build.lbl')) if l.startswith('al')}
    tb, tl = (lab[k] - 0x801 + 2 for k in ('MKTB', 'MKTL'))
    t = w(tb) - 0x801 + 2
    rows = [(w(k), w(k + 2)) for k in range(t, t + w(tl), 4)]
    n = sum(r[0] < at for r in rows)
    assert all(a + k <= at or a >= at + len(b) for a, k in rows), 'something is there'
    put = t - sum(r[1] for r in rows[n:])           # (the pieces end where the table begins)
    assert put + 0x7FF <= at and len(prg) == t + w(tl)
    rows.insert(n, (at, len(b)))
    out = bytearray(prg[:put] + b + prg[put:t] + b''.join(bytes((a & 255, a >> 8, k & 255, k >> 8)) for a, k in rows))
    for k, v in ((tb, w(tb) + len(b)), (tl, w(tl) + 4)):
        out[k], out[k + 1] = v & 255, v >> 8
    return bytes(out)


for f in [os.path.join(D, 'examples', low + '.fth')] + sorted(glob.glob(os.path.join(D, 'examples', low + '-*.fth'))):
    src = open(f).read().rstrip('\n').split('\n')
    if src[-1] == 'TURBO ' + word:          # (it starts the program: not here)
        src[-1] = 'TURBO'
    for l in src:
        if ' MAKE "' in l and '-' not in os.path.basename(f):  # (it makes itself)
            made = l.split(' MAKE "')[1].split('"')[0]
    files[os.path.basename(f).upper().encode()] = ('S', ('\r'.join(src) + '\r').encode())
if low == 'logo':                           # its memory: the interpreter's, gone in a program
    lab = {l.split()[2].strip('.'): int(l.split()[1], 16) for l in open(os.path.join(D, 'build.lbl')) if l.startswith('al')}
    assert lab['rtend'] <= 0x2DC0 and lab['kernend'] >= 0x6F80 and lab['varend'] <= 0xC2C0, 'logo-turtle.fth: WHERE THINGS ARE'
prg = open(os.path.join(D, 'forth.r64'), 'rb').read()
d = Disk(files)
c = C64(['INCLUDE ' + name] + ([] if made else ['MAKE "LMAKE" ' + word]) + ['BYE'], (), d, None, max_steps=600_000_000)
c.load_prg(prg)
c.mem[0x91] = 0xFF
t = c.run(sys_address(prg))
made = (made or 'LMAKE').encode()
assert made in d.files, t[-300:]
out = d.files[made][1]
if low == 'logo':
    for p in code():
        out = add_piece(out, *p)
os.makedirs(os.path.join(L, 'disk', 'forth64'), exist_ok=True)
open(os.path.join(L, 'disk', 'forth64', low + '.prg'), 'wb').write(out)
print('%s.prg: %d bytes (%d blocks)' % (low, len(out), (len(out) + 253) // 254))
