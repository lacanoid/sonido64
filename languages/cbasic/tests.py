#!/usr/bin/env python3
"""CBASIC's tests in the simulator (../sim.py; it needs VICE's ROM images):
every tests/*.bas in BASIC itself, by RUN and as MAKE's program, the texts
compared. python3 tests.py [NAMES]; in a run without names the slow ones, and
those with files or keys of the KERNAL's own, are left to VICE. C128=1:
CBASIC128, on BASIC 7's ROM, compared with BASIC V2 too."""
import sys, os, re, subprocess, tempfile, glob
D = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(D, '..')]
sys.path.append(os.path.join(D, '..', 'aljabr'))
import mpushim; mpushim.install()       # (py65's stand-in, when it is not installed)
import sim
M128 = bool(os.environ.get('C128'))
DRAW = M128 and bool(os.environ.get('DRAW'))    # each program made as one that draws (docs/languages/CBASIC.md, The bitmap): at $4001
R64 = os.environ.get('CBASIC', os.path.join(D, 'cbasic128.prg' if M128 else 'cbasic.r64'))
PETCAT = os.environ.get('PETCAT', '/Applications/vice-x86-64-sdl2-3.10/bin/petcat')
ROM = sim.roms()
SLOW = {'gc2', 'delay', 'efull', 'keep', 'gc'}       # (VICE)
KEYS = {'ti', 'inp', 'file1', 'file2', 'file3', 'file4', 'file5', 'file6', 'zext'}
OURS = {'ti', 'esyn', 'eund', 'hex', 'zren', 'zext', 'int3', 'eint2', 'eint3', 'eint6', 'eint7', 'ecant', 'eword', 'eword2'}   # BASIC cannot, or says something else
EXPECT = {      # (what they print; a part of it)
    'ti': '843\n 41\n 128\n 128\n 1',      # (only the C128's simulator has the clock)
    'esyn': '?SYNTAX ERROR IN 20',
    'eund': "?UNDEF'D STATEMENT ERROR IN 20",
    'int3': '33  96\nKEEP KEEP 1',
    'eint2': '?CBASIC CANNOT DO THIS IN 20',
    'eint3': '?CBASIC CANNOT DO THIS IN 20',
    'ecant': '?CBASIC CANNOT DO THIS IN 20',     # (found when it runs; a made program does load X)
    'eword': '?SYNTAX ERROR IN 20',              # (SCORE, TOTAL: with a word of BASIC's in them)
    'eword2': '?SYNTAX ERROR IN 20',
    'eint6': '?ILLEGAL QUANTITY ERROR IN 20',
    'eint7': '?NEXT WITHOUT FOR ERROR IN 20',
}
B7 = {'b7do', 'b7fn', 'b7mix', 'b7sys', 'e7dec', 'b7own', 'b7rom', 'b7dsk', 'b7dsk2', 'e7rom', 'b7win'}       # BASIC 7's words: tests/NAME.txt is what BASIC 7 printed (VICE)
E7 = {'e7er': '?CBASIC CANNOT DO THIS IN 20', 'e7loop': '?LOOP WITHOUT DO ERROR IN 20', 'e7exit': '?LOOP WITHOUT DO ERROR IN 20', 'e7do': '?LOOP NOT FOUND ERROR IN 20',
      'e7bend': '?BEND NOT FOUND ERROR IN 20', 'e7cant': '?CBASIC CANNOT DO THIS IN 20', 'e7def': '?CBASIC CANNOT DO THIS IN 20'}   # (ours, when compiling)
EXPECT.update(E7)
if DRAW:
    EXPECT['int3'] = '?ILLEGAL QUANTITY ERROR IN 20'  # (the memory it keeps free is the runtime's then)
NOTYET = {'int1'} if M128 else B7 | set(E7)    # (int1: a function with our variable in it; int4: without)
VICE7 = {'b7sys', 'b7rom', 'b7dsk', 'b7dsk2', 'e7rom', 'b7win'}   # (the clock, sprites, sound, the disk)
VEC = {0x300: 0xE38B, 0x302: 0xA483, 0x304: 0xA57C, 0x306: 0xA71A, 0x308: 0xA7E4, 0x30A: 0xAE86}
fails = 0


def sysaddr(prg):
    return int(re.search(rb'\x9E(\d+)[\0:]', prg)[1])


def check(name, cond, info=''):
    global fails
    fails += not cond
    print('%-40s %s %s' % (name, 'ok' if cond else 'FAIL', '' if cond else info), flush=True)


def machine128(lines=(), disk=None, args=None, steps=60_000_000):
    """a C128 with BASIC 7's ROM and what it keeps in low RAM"""
    import sim128
    c = sim128.machine(sim.C64)(list(lines), disk=disk, args=args, max_steps=steps)
    c.view.rom = rom = sim128.roms()
    c.mem[0x380:0x3DF] = rom[0x279:0x279 + 0x5F]    # CHRGET and the like
    c.mem[0x300:0x312] = rom[0x267:0x279]           # BASIC's vectors
    i = rom.find(bytes.fromhex('AD00FF8E00FFAAB1')) # the KERNAL's ways to the other bank ($02A2)
    c.mem[0x2A2:0x2E3] = rom[i:i + 0x41]
    c.mem[0x56], c.mem[0x3D5] = 0x4C, 15            # JMPER, BANK
    c.mem[0x1204:0x1208] = b' ,.$'                  # PUDEF's
    c.mem[0x1219], c.mem[0x121A] = 0x28, 0x7D
    c.mem[0x91], c.mem[0xA3B], c.mem[0xA2F] = 0xFF, 4, 8
    return writes(c)


def writes(c):
    """MAKE writes with secondary address 1: a PRG"""
    op = c.do_open
    def o():
        if c.sa == 1:
            c.name += b',P,W'
        op()
    c.do_open = o
    return c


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
    writes(c)
    sim.K['NERROR'] = 0xE38B
    return c


def clean(t):
    t = t.replace('<CLR>', '').replace('{19}', '').replace('{29}', ' ').replace('{10}', '').replace('  ERROR', ' ERROR')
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
    c = (machine128 if M128 else machine)(lines, disk, args=k.pop('args', ''), **k)
    prg = open(R64, 'rb').read()
    c.load_prg(prg)
    return c.run(sysaddr(prg)), c


def compiled(path, make):
    t, n = compiled1(path, make)          # (the progress mark: not compared)
    return clean(re.sub(r'(COMPILING)?\.\.\. (?=\{)|\{\d+\} \d+ *\n?', '', t)), n


def compiled1(path, make):
    disk = {b'X.BAS': ('S', bas(path) + (b'63998 END\r63999 DRAW\r' if DRAW else b''))}
    t, c = editor(['LOAD "X"', 'MAKE "Y"' if make else 'RUN'], disk)
    if not make:
        t = t.split('\nRUN\n', 1)[-1].split('\nREADY.', 1)[0]
        return clean(re.sub(r'(?s)^\n?RUN|COMPILING\.\.\. .* S  \n', '', t)), len(c.disk.files.get(b'Y', ('', b''))[1])
    if b'Y' not in c.disk.files:
        return clean(t.split('COMPILING', 1)[-1]), 0
    y = c.disk.files[b'Y'][1]
    c = (machine128 if M128 else machine)(disk=c.disk, args='')
    c.load_prg(y)
    if b'\xDE1,1:\xFE\x020:\x9E' in y[:120]:  # GRAPHIC 1,1:BANK 0:SYS: BASIC moves it; a wrong opcode all over the bitmap
        for i, b in enumerate(y[2:]):
            c.mem[0x4001 + i] = b
        c.mem[0x1C00:0x4000] = b'\x02' * 0x2400
        c.mem[0x76], c.view.cr = 255, 0x3F
    elif DRAW:
        return 'not made for $4001', len(y)
    return clean(c.run(sysaddr(y))), len(y)


if __name__ == '__main__':
    names = sys.argv[1:] or sorted(n for n in (os.path.basename(f)[:-4] for f in glob.glob(os.path.join(D, 'tests', '*.bas'))) if n not in SLOW | KEYS - ({'ti'} if M128 else set()) | NOTYET | VICE7)
    for n in names:
        p = os.path.join(D, 'tests', n + '.bas')
        want = open(p[:-4] + '.txt').read().strip() if n in B7 else None if n in OURS or n in E7 else basic(p)[0]
        if M128 and n == 'arr':
            want = want.replace('3\n 0\n', '3\n 65303\n')       # (PEEK of the IRQ's vector: its own)
        for how in (0, 1):
            try:
                t, size = compiled(p, how)
            except RuntimeError as e:
                t, size = str(e), 0
            if n in B7:
                t = '\n'.join(' '.join(l.split()) for l in t.split('\n') if l.strip())
            ok = '?FILE NOT FOUND ERROR' in t if (n, how) == ('ecant', 1) else EXPECT[n] in t if n in EXPECT else t == want if want is not None else True
            check('%s, %s%s' % (n, 'MAKE' if how else 'RUN', ' (%d bytes)' % size if size else ''), ok, '\n--- %s\n--- %s' % (t, want or EXPECT.get(n)))
            if want is None and n not in EXPECT: print(t)
    print('%d failed' % fails)
    sys.exit(fails > 0)
