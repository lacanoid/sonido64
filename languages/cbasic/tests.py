#!/usr/bin/env python3
"""CBASIC's tests in the simulator (../sim.py; it needs VICE's ROM images):
every tests/*.bas in BASIC itself, by RUN and as MAKE's program, the texts
compared. python3 tests.py [NAMES]; in a run without names the slow ones, and
those with files or keys of the KERNAL's own, are left to VICE."""
import sys, os, re, subprocess, tempfile, glob
D = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(D, '..')]
sys.path.append(os.path.join(D, '..', 'aljabr'))
import mpushim; mpushim.install()       # (py65's stand-in, when it is not installed)
import sim
R64 = os.environ.get('CBASIC', os.path.join(D, 'cbasic.r64'))
PETCAT = os.environ.get('PETCAT', '/Applications/vice-x86-64-sdl2-3.10/bin/petcat')
ROM = sim.roms()
SLOW = {'gc2', 'delay', 'efull', 'keep', 'gc'}       # (VICE)
KEYS = {'inp', 'file1', 'file2', 'file3', 'file4', 'file5', 'file6', 'zext'}
OURS = {'esyn', 'eund', 'hex', 'zren', 'zext', 'int3', 'eint2', 'eint3', 'eint6', 'eint7'}   # BASIC cannot, or says something else
EXPECT = {      # (what they print; a part of it)
    'esyn': '?SYNTAX ERROR IN 20',
    'eund': "?UNDEF'D STATEMENT ERROR IN 20",
    'int3': '33  96\nKEEP KEEP 1',
    'eint2': '?CBASIC CANNOT DO THIS IN 20',
    'eint3': '?CBASIC CANNOT DO THIS IN 20',
    'eint6': '?ILLEGAL QUANTITY ERROR IN 20',
    'eint7': '?NEXT WITHOUT FOR ERROR IN 20',
}
VEC = {0x300: 0xE38B, 0x302: 0xA483, 0x304: 0xA57C, 0x306: 0xA71A, 0x308: 0xA7E4, 0x30A: 0xAE86}
fails = 0


def check(name, cond, info=''):
    global fails
    fails += not cond
    print('%-40s %s %s' % (name, 'ok' if cond else 'FAIL', '' if cond else info), flush=True)


def machine(lines=(), disk=None, args=None, steps=60_000_000):
    c = sim.C64(list(lines), disk=disk, args=args, rom=ROM, max_steps=steps)
    for a, v in VEC.items():
        c.mem[a], c.mem[a + 1] = v & 255, v >> 8
    for a in range(0xFF81, 0xFFF3, 3):  # (the KERNAL's other calls: nothing)
        if a not in sim.K.values():
            c.mem[a] = 0x60
    c.mem[0x91] = 0xFF
    c.mem[0x288] = 4
    c.mem[0x16] = 0x19                  # (as BASIC leaves it: TEMPPT, FOUR6, JMPER, USR)
    c.mem[0x53] = 3
    c.mem[0x54] = c.mem[0x310] = 0x4C
    c.mem[0x311], c.mem[0x312] = 0x48, 0xB2
    c.mem[0x37], c.mem[0x38], c.mem[0x2B], c.mem[0x2C] = 0, 0xA0, 1, 8
    trap = c.trap
    def t(pc):                          # READY: BASIC is done
        if pc == 0xE38B:
            if c.mpu.x & 0x80:
                raise sim.Halt('ready')
            c.mpu.pc = 0xA43A           # (its own error message)
            return
        trap(pc)
    c.trap = t
    op = c.do_open
    def o():                            # (MAKE writes with secondary address 1: a PRG)
        if c.sa == 1:
            c.name += b',P,W'
        op()
    c.do_open = o
    sim.K['NERROR'] = 0xE38B
    return c


def clean(t):
    t = t.replace('<CLR>', '').replace('{29}', ' ').replace('{10}', '').replace('  ERROR', ' ERROR')
    return re.sub(r'[ \n]+\n', '\n', t.replace('READY.', '')).strip()


def basic(path):
    with tempfile.TemporaryDirectory() as d:
        o = os.path.join(d, 'x.prg')
        src = open(path, encoding='latin-1').read().lower()
        open(os.path.join(d, 'x.bas'), 'w').write(src)
        subprocess.run([PETCAT, '-w2', '-o', o, '--', os.path.join(d, 'x.bas')], check=True, capture_output=True)
        prg = open(o, 'rb').read()
    c = machine()
    c.load_prg(prg)
    e = 0x0801 + len(prg) - 2
    c.mem[0x2D], c.mem[0x2E] = e & 255, e >> 8
    for i, b in enumerate((0x20, 0x33, 0xA5, 0x20, 0x59, 0xA6, 0x4C, 0xAE, 0xA7)):   # LNKPRG, RUNC, NEWSTT
        c.mem[0xC000 + i] = b
    c.mem[0x800] = 0
    t = c.run(0xC000)
    return clean(t), c


def bas(path):
    return open(path, encoding='latin-1').read().upper().replace('\n', '\r').encode('latin-1')


def editor(lines, disk, **k):
    c = machine(lines, disk, args=k.pop('args', ''), **k)
    prg = open(R64, 'rb').read()
    c.load_prg(prg)
    return c.run(sim.sys_address(prg)), c


def compiled(path, make):
    t, n = compiled1(path, make)          # (the progress mark: not compared)
    return clean(re.sub(r'(COMPILING)?\.\.\. (?=\{)|\{\d+\} \d+ *\n?', '', t)), n


def compiled1(path, make):
    disk = {b'X.BAS': ('S', bas(path))}
    t, c = editor(['LOAD "X"', 'MAKE "Y"' if make else 'RUN'], disk)
    if not make:
        t = t.split('\nRUN\n', 1)[-1].split('\nREADY.', 1)[0]
        return clean(re.sub(r'(?s)^\n?RUN|COMPILING\.\.\. .* S  \n', '', t)), len(c.disk.files.get(b'Y', ('', b''))[1])
    if b'Y' not in c.disk.files:
        return clean(t.split('COMPILING', 1)[-1]), 0
    y = c.disk.files[b'Y'][1]
    c = machine(disk=c.disk, args='')
    c.load_prg(y)
    return clean(c.run(sim.sys_address(y))), len(y)


if __name__ == '__main__':
    names = sys.argv[1:] or sorted(n for n in (os.path.basename(f)[:-4] for f in glob.glob(os.path.join(D, 'tests', '*.bas'))) if n not in SLOW | KEYS)
    for n in names:
        p = os.path.join(D, 'tests', n + '.bas')
        want = None if n in OURS else basic(p)[0]
        for how in (0, 1):
            try:
                t, size = compiled(p, how)
            except RuntimeError as e:
                t, size = str(e), 0
            ok = EXPECT[n] in t if n in EXPECT else t == want if want is not None else True
            check('%s, %s%s' % (n, 'MAKE' if how else 'RUN', ' (%d bytes)' % size if size else ''), ok, '\n--- %s\n--- %s' % (t, want or EXPECT.get(n)))
            if want is None and n not in EXPECT: print(t)
    print('%d failed' % fails)
    sys.exit(fails > 0)
