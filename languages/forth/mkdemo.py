#!/usr/bin/env python3
"""mkdemo.py NAME WORD: examples/name.fth compiled in the simulator and made
a program (MAKE) that starts WORD, ../disk/forth64/name.prg: compiling takes
FORTH a minute or two on a C64. Run it again when forth.r64 or the example
changes. NAME's parts (NAME-*.FTH) are there for INCLUDE."""
import glob, os, sys
D = os.path.dirname(os.path.abspath(__file__))
L = os.path.dirname(D)
sys.path[:0] = [D, os.path.join(L, 'aljabr'), L]
import mpushim; mpushim.install()
from sim import C64, Disk, sys_address
name, word = sys.argv[1].upper(), sys.argv[2].upper()
low = name.lower()
files, made = {}, None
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
    assert lab['rtend'] <= 0x2F00 and lab['kernend'] >= 0x7100, 'logo-turtle.fth: WHERE THINGS ARE'
prg = open(os.path.join(D, 'forth.r64'), 'rb').read()
d = Disk(files)
c = C64(['INCLUDE ' + name] + ([] if made else ['MAKE "LMAKE" ' + word]) + ['BYE'], (), d, None, max_steps=600_000_000)
c.load_prg(prg)
c.mem[0x91] = 0xFF
t = c.run(sys_address(prg))
made = (made or 'LMAKE').encode()
assert made in d.files, t[-300:]
out = d.files[made][1]
os.makedirs(os.path.join(L, 'disk', 'forth64'), exist_ok=True)
open(os.path.join(L, 'disk', 'forth64', low + '.prg'), 'wb').write(out)
print('%s.prg: %d bytes (%d blocks)' % (low, len(out), (len(out) + 253) // 254))
