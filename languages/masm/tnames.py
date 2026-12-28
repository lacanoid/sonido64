#!/usr/bin/env python3
"""common/names.inc, assembled by languages/asm6502.py and by ca65 (the same
bytes), against data/names/c64.names: every name and address looked up both
ways, the table at three places."""
import os, sys, re, subprocess, tempfile
D = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(D, '..', '..')
sys.path[:0] = [os.path.join(D, '..'), os.path.join(D, '..', 'aljabr'), os.path.join(ROOT, 'tools')]
import mpushim
mpushim.install()
from py65.devices.mpu6502 import MPU
from asm6502 import Assembler, expand
import names
DEFS = 'NM_P = $FB\nNM_NAME = $0200\nNM_LEN = $0220\nNM_ADR = $0222\nNM_V = $0224\n'
fails = count = 0


def check(name, ok, info=''):
    global fails, count
    count += 1
    if not ok:
        fails += 1
        print('FAIL', name, info)


code, sym = Assembler(0x1000).assemble(expand(DEFS + '.include "names.inc"\n'))
with tempfile.TemporaryDirectory() as t:
    f = lambda n: os.path.join(t, n)
    open(f('a.s'), 'w').write('.org $1000\n' + DEFS + '.include "names.inc"\n')
    open(f('a.cfg'), 'w').write('MEMORY { M: start = $1000, size = $1000, file = %O; }\nSEGMENTS { CODE: load = M, type = rw; }\n')
    subprocess.check_call(['ca65', '-I', os.path.join(ROOT, 'common'), '-o', f('a.o'), f('a.s')])
    subprocess.check_call(['ld65', '-C', f('a.cfg'), '-o', f('a.bin'), f('a.o')])
    check('ca65 and asm6502.py: the same bytes', open(f('a.bin'), 'rb').read() == bytes(code))
print('the reader: %d bytes' % len(code))
src = names.read(os.path.join(ROOT, 'data', 'names', 'c64.names'))
names.check(src)
data = names.make(src, 64)
v, m, back = names.parse(data)
check('names.py reads back what it wrote', (v, m) == (1, 64) and sorted(back) == sorted(x[:4] for x in src))
print('the table: %d names, %d bytes in memory' % (len(src), len(data) - 2))
cyc = []


def call(mem, at, a, x):
    mpu = MPU()
    mpu.m = mpu.memory = mem
    mpu.sp = 0xFF
    mem[0x1FF], mem[0x1FE] = 0x0F, 0xFE         # RTS to $0FFF
    mpu.sp, mpu.pc, mpu.a, mpu.x = 0xFD, sym[at], a, x
    n = 0
    while mpu.pc != 0x0FFF:
        mpu.step()
        n += 1
        assert n < 200000, 'no end'
    cyc.append(mpu.processorCycles)
    return mpu


for base in (0xA000, 0x2F81, 0xC0FF):
    mem = bytearray(65536)
    mem[0x1000:0x1000 + len(code)] = list(code)
    mem[base:base + len(data) - 2] = list(data[2:])
    lo, hi = base & 255, base >> 8
    def entry():
        p = mem[0xFB] | mem[0xFC] << 8
        return next(x for x in back2 if x[0] == p)
    back2, p = [], base + 7
    for x in back:
        back2.append((p,) + x)
        p += 3 + len(x[0]) + (2 if x[2] in ('list', 'text') else 0)
    def ask(name):
        b = name.encode()
        mem[0x200:0x200 + len(b)] = list(b)
        mem[0x220] = len(b)
        return call(mem, 'nm_name', lo, hi)
    for name, at, kind, n in back:
        r = ask(name)
        check('%04X: %s by name' % (base, name), r.p & 1 and entry()[1:3] == (name, at))
        r = call(mem, 'nm_kind', 0, 0)
        check('  its kind', (r.a, r.x) == (names.KINDS.index(kind), len(name)) and chr(mem[(mem[0xFB] | mem[0xFC] << 8) + r.y]) == name[0])
        r = call(mem, 'nm_size', 0, 0)
        check('  its size', r.a | r.x << 8 == n, (name, r.a, r.x))
    for name in ('BORDERS', 'BORDE', 'QQ', 'A', 'CHROUU'):
        check('no ' + name, not ask(name).p & 1)
    first = {}
    for name, at, kind, n in back:
        first.setdefault(at, name)
    todo = set(first) | {at + d for _, at, _, n in back for d in (0, 1, n - 1, n)} | set(range(0, 0x340))
    for a in sorted(todo if base == 0xA000 else first):
        mem[0x222], mem[0x223] = a & 255, a >> 8
        r = call(mem, 'nm_addr', lo, hi)
        want = [(first[a], 0)] if a in first else [(nm, a - at) for nm, at, k, n in back if at <= a < at + n][-1:]
        if not want:
            check('%04X: none' % a, not r.p & 1)
        else:
            check('%04X: %s' % (a, want), r.p & 1 and (entry()[1], r.a | r.x << 8) == want[0], (entry(), r.a, r.x))
    r = call(mem, 'nm_open', lo, hi)
    n = 0
    while call(mem, 'nm_kind', 0, 0).x:
        n += 1
        call(mem, 'nm_next', 0, 0)
    check('all of them by nm_next', n == len(back))
    mem[base + 3] = 2
    check('another version: refused', call(mem, 'nm_open', lo, hi).p & 1 and not ask('BORDER').p & 1)
print('the slowest look: %d cycles' % max(cyc))
print('%d checks, %d failed' % (count, fails))
sys.exit(fails > 0)
