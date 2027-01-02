"""run64 conventions: docs/SHELL.md, APPS.md, MEMORY.md, DEVICES.md"""
from sim import session, C64, Disk, sys_address, roms
from build import headers
HL = len(headers()[0])
import re
import random
fails = 0
def check(name, cond, info=''):
    global fails
    fails += not cond
    print('%-58s %s %s' % (name, 'ok' if cond else 'FAIL', '' if cond else info))

PROTECT = [(0x0110, 0x013E), (0x0300, 0x0301), (0x0334, 0x03FB), (0xCC00, 0xCFFF)]  # $A000-$BFFF is ours since 0.12, $C000-$CBFF 0.26
def fill(c):
    random.seed(1)
    pat = {}
    for a, b in PROTECT:
        for x in range(a, b + 1):
            v = random.randrange(256); c.mem[x] = v; pat[x] = v
    for x in range(0x02, 0x2B):
        if x != 0x0B:
            v = random.randrange(256); c.mem[x] = v; pat[x] = v
    return pat
def untouched(c, pat):
    return [hex(a) for a, v in pat.items() if c.mem[a] != v]

def run(lines, args=None, disk=None, keys=(), prg='fortran.r64', rom=None):
    c = C64(lines, keys, disk, args, rom=rom)
    data = open(prg, 'rb').read() if isinstance(prg, str) else prg
    c.load_prg(data)
    pat = fill(c)
    text = c.run(sys_address(data))
    return text, c, pat

hello = b'PROGRAM HELLO\rPRINT *, \'HELLO FROM A FILE\'\r\rX = 6*7\rPRINT *, X\rEND\r'
prg = open('fortran.r64', 'rb').read()
# --- the file's head (proginfo.inc)
lines = []
p = 2
while True:
    nxt = prg[p] | prg[p+1] << 8
    if nxt == 0: break
    num = prg[p+2] | prg[p+3] << 8
    end = prg.index(b'\0', p + 4)
    lines.append((num, prg[p+4:end]))
    p = nxt - 0x0801 + 2
check('BASIC lines 10 SYS, 20 REMX letters, 21-22 REMX resources', [n for n, _ in lines] == [10, 20, 21, 22], lines)
check('line 20 is REMX +letters #TEBI', lines[1][1] == b'\x8fX +PNCEIODAJKLTH #TEBI', lines[1][1])
check('PI and the letters after BASIC\'s end', prg[p+2:p+4] == b'PI')
check('SYS points just past the PI letters', sys_address(prg) == 0x0801 + prg.index(b'\0', p + 4) + 1 - 2)

# --- started by a shell with arguments: FORTRAN HELLO /R
d = Disk({b'HELLO.FOR': ('U', hello)})
t, c, pat = run(['BYE'], args='HELLO /R', disk=d)
check('args: FORTRAN HELLO /R loads HELLO.FOR (USR) and runs it', 'HELLO FROM A FILE\n 42' in t, t[-300:])
check('BYE: back to whoever ran it (RTS from the SYS)', c.halt == 'returned', c.halt)
check('BYE: the stack pointer as at the SYS', c.sp_end == 0xF7, hex(c.sp_end))
check('KEEP, $0300, LAUNCH, $CC00-$CFFF, zero page $02-$2A untouched/given back', not untouched(c, pat), untouched(c, pat)[:8])
# --- Minibench's form: "NAME",U /D8 ; a SEQ text from txed64
d = Disk({b'GUESS TXT': ('S', b'PRINT *, "SEQ OK"\rEND\r')})
t, c, pat = run(['LIST', 'RUN', 'BYE'], args='"GUESS TXT",S /D8', disk=d)
check('args: "NAME",S /D8 (Minibench\'s form) loads a SEQ text', '10 PRINT *, "SEQ OK"\n20 END' in t and 'SEQ OK\n' in t, t[-200:])
# --- run from BASIC: no arguments
t, c, pat = run(['BYE'], args=None, disk=Disk({}))
check('RUN from BASIC (token in BUF): no arguments, starts empty', 'READY.' in t and 'ERROR' not in t, t[-200:])
# --- disk: save as text, scratch first, errors from the error channel
d = Disk({b'OLD.FOR': ('U', b'OLD\r')})
t, c, pat = run(['10 PRINT *, 1', '20   X = 2', '30 END', 'SAVE "OLD"', 'NEW', 'LOAD "OLD"', 'LIST',
                 'LOAD "NOSUCH"', 'DRIVE 9', 'DIR', 'DRIVE 8', 'BYE'], disk=d)
check('SAVE "OLD": OLD.FOR scratched and written as USR text', d.files.get(b'OLD.FOR') == ('U', b'PRINT *, 1\r  X = 2\rEND\r'), d.files.get(b'OLD.FOR'))
check('LOAD "OLD": the text back, numbered 10, 20, 30', '10 PRINT *, 1\n20   X = 2\n30 END' in t, t)
check('LOAD of a missing file: the drive\'s own message', '62,FILE NOT FOUND,00,00' in t, t[-400:])
check('LOAD: LOADING... at once, the end of its line before READY', re.search(r'LOAD "OLD"\nLOADING\.\.\.[^\n]* \d+ LINES\n', t), t)
check('LOAD of a missing file: LOADING..., the drive\'s message on a line of its own', 'LOADING...\n62,FILE' in t, t[-400:])
check('DIR on a drive that is not there: NO DRIVE 9', 'NO DRIVE 9' in t, t[-300:])
check('zero page and memory given back after file errors', not untouched(c, pat), untouched(c, pat)[:8])
# --- (0.26) how far while LOAD reads: a block in 8 steps, the lines so far; then the lines
d = Disk({b'LONG.TXT': ('S', b'X = 1\r' * 60)})
t, c, pat = run(['LOAD "LONG.TXT"', 'BYE'], disk=d)
check('LOAD of 60 lines: LOADING... 60 LINES', re.search(r'LOADING\.\.\.[^\n]* 60 LINES\n', t), t[-300:])
# --- LOAD keeps a dotted name; long lines cut and told
d = Disk({b'A.TXT': ('S', b'X = 1\r' + b'PRINT *, ' + b'1+' * 50 + b'1\rEND\r')})
t, c, pat = run(['LOAD "A.TXT"', 'LIST 10-10', 'BYE'], disk=d)
check('LOAD "A.TXT": a name with a dot as typed; a long line cut, and said', '1 LINE CUT TO 80' in t, t[-300:])
# --- MAKE: a stand-alone program that fits in too
d = Disk({})
src = ['10 PROGRAM TXT', '20 PRINT *, "TEXT STAYS"', '30 END', 'MAKE "TXTPRG"',
       '10 PROGRAM GFX', '20 CALL COLOR(0,0)', '30 PRINT *, "GONE"', 'MAKE "GFXPRG"', 'BYE']
t, c, pat = run(src, disk=d)
mp = d.files[b'TXTPRG'][1]
check('MAKE: a PRG at $0801', d.files[b'TXTPRG'][0] == 'P' and mp[:2] == b'\x01\x08')
check('MAKE: its line 20 has a program\'s letters', b'\x8fX +PNCEIOJKH' in mp[:120], mp[:120])
check('MAKE: the compiler\'s header is put back afterwards', bytes(c.mem[0x0801:0x0801+HL]) == prg[2:2+HL])
t2, c2, pat2 = run([], prg=mp)
check('MAKE\'d text program: runs, output stays (no clear), RTS to SYS', 'TEXT STAYS' in t2 and '<CLR>' not in t2 and c2.halt == 'returned', t2)
check('MAKE\'d program: stack and memory given back', c2.sp_end == 0xF7 and not untouched(c2, pat2), untouched(c2, pat2)[:5])
t3, c3, pat3 = run([], prg=d.files[b'GFXPRG'][1])
check('MAKE\'d program that took the screen: sys_quit (cleared, colours back)', t3.endswith('<CLR>') and c3.halt == 'returned' and not untouched(c3, pat3), t3)
print('FAILURES:', fails)
# --- (0.17) the file worked on: SAVE alone saves it again; NEW forgets it, NEW "NAME" names it
d = Disk({b'HELLO.FOR': ('U', b'A\rB\r')})
t, c, pat = run(['LOAD "HELLO"', '15 C', 'SAVE', 'NEW', 'SAVE', 'NEW "MINE"', '10 D', 'SAVE', 'BYE'], disk=d)
check('SAVE alone after LOAD: HELLO.FOR written again', d.files.get(b'HELLO.FOR') == ('U', b'A\rC\rB\r'), d.files.get(b'HELLO.FOR'))
check('SAVE alone says where: SAVING "HELLO.FOR" ON 8', 'SAVING "HELLO.FOR" ON 8' in t, t[-400:])
check('SAVE alone after NEW: ?NO NAME ERROR', '?NO NAME ERROR' in t, t[-400:])
check('NEW "MINE", then SAVE: MINE.FOR', d.files.get(b'MINE.FOR') == ('U', b'D\r'), d.files.get(b'MINE.FOR'))
t, c, pat = run(['15 E', 'SAVE ""', 'BYE'], args='HELLO', disk=d)
check('started with a file (FORTRAN HELLO): SAVE "" saves it there', d.files.get(b'HELLO.FOR') == ('U', b'A\rE\rC\rB\r'), d.files.get(b'HELLO.FOR'))
# --- DIR lists the files (the drive closes every file when channel 15 closes: the sim does too)
d = Disk({b'ONE.FOR': ('U', b'X\r'), b'TWO': ('P', b'\x01\x08\x00')})
t, c, pat = run(['DIR', 'BYE'], disk=d)
check('DIR lists the .FOR files only (0.24)', 'ONE.FOR' in t and 'TWO' not in t and 'BLOCKS FREE' in t, t[-300:])
t, c, pat = run(['DIR *', 'BYE'], disk=d)
check('DIR * lists every file', 'ONE.FOR' in t and 'TWO' in t, t[-300:])
# --- (0.19) a U64 in turbo: the drive's bytes at 1 MHz ($D031 = 0), the speed back after (the
# user: "breakout.for on c64 gives ?syntax error in 660"; "make should run fast while it's thinking")
def turbo_run(lines, disk):
    c = C64(lines, (), disk, None)
    c.load_prg(prg)
    c.mem[0xD031] = 15
    t = c.run(sys_address(prg))
    return t, c
d = Disk({b'HELLO.FOR': ('U', hello)})
t, c = turbo_run(['LOAD "HELLO"', 'SAVE "COPY"', 'DIR', 'BYE'], d)
check('turbo: LOAD, SAVE, DIR read and write at 1 MHz', c.io_speeds == {0}, c.io_speeds)
check('turbo: the speed back after (15)', c.mem[0xD031] == 15, c.mem[0xD031])
src = b"PROGRAM T\rOPEN (2, FILE='TF', STATUS='REPLACE')\rWRITE (2, *) 1234\rCLOSE (2)\rOPEN (2, FILE='TF')\rREAD (2, *) K\rCLOSE (2)\rPRINT *, 'K=', K\rEND\r"
d = Disk({b'T.FOR': ('U', src)})
t, c = turbo_run(['LOAD "T"', 'RUN', 'BYE'], d)
k = bytes(b for s, b in c.scr_speeds if s == 15)
check('turbo: PRINT after CLOSE and the prompt at full speed', b'K= 1234' in k and b'READY.' in k[-12:], k[-60:])
check('turbo: a program\'s WRITE and READ at 1 MHz, the speed back', c.io_speeds == {0} and c.mem[0xD031] == 15 and 'K= 1234' in t, (c.io_speeds, c.mem[0xD031], t[-200:]))
# --- (0.80) RUN/STOP at the prompt: the sounds off (the three gates, the volume), not echoed
def hush(prg, stop):
    c = C64([((3,) if stop else (), '')], (), Disk({}), None)
    data = open(prg, 'rb').read()
    c.load_prg(data)
    for a, v in ((0xD404, 0x11), (0xD40B, 0x21), (0xD412, 0x41), (0xD418, 0x0F)):
        c.mem[a] = v
    t = c.run(sys_address(data))
    return [c.mem[a] for a in (0xD404, 0xD40B, 0xD412, 0xD418)], t
s0, _ = hush('fortran.r64', False)
s1, t = hush('fortran.r64', True)
check('RUN/STOP at the prompt: gates off, volume 0 (none: as they were)', s0 == [0x11, 0x21, 0x41, 15] and s1 == [0, 0, 0, 0] and '{3}' not in t, (s0, s1, t[-80:]))
# --- REAL (0.26), with the BASIC ROM
def low(c):                             # what a made program finds changed at $C000-$CBFF
    return [a for a in range(0xC000, 0xCC00) if c.mem[a] != 0x5A]
def made(name, d, lines=(), rom=None):
    c = C64(list(lines), (), d, None, rom=rom)
    c.load_prg(d.files[name][1])
    pat = fill(c)
    for a in range(0xC000, 0xCC00): c.mem[a] = 0x5A
    return c.run(sys_address(d.files[name][1])), c, pat
ROM = roms()
if ROM:
    real = ['10 REAL X', '20 X = 2', '30 READ *, Y', '40 PRINT *, SQRT(X), X/3, F(1.5), Y', '50 END',
            '60 REAL FUNCTION F(X)', '70 REAL X', '80 F = X + 0.25', '90 END']
    d = Disk({})
    t, c, pat = run(real + ['RUN', '5', 'MAKE "R"', '20 X = -2', 'MAKE "BAD"', 'NEW', '10 PRINT *, 7', 'MAKE "I"', 'BYE'], disk=d, rom=ROM)
    want = ' 1.41421356 .666666667 1.75 5'
    check('REAL: runs, all given back at BYE', want in t and not untouched(c, pat) and c.mem[1] & 7 == 7, (t[-300:], untouched(c, pat)[:8], c.mem[1]))
    t, c, pat = made(b'R', d, ['5'], ROM)
    check('REAL: the MAKE\'d program, all given back', want in t and c.halt == 'returned' and c.sp_end == 0xF7 and not untouched(c, pat)
          and c.mem[1] & 7 == 7, (t, c.halt, untouched(c, pat)[:8], c.mem[1]))
    check('REAL: only its routines and their variables at $C000', all(x < 0xC480 or x >= 0xCB00 for x in low(c)), [hex(x) for x in low(c)][-20:])
    check('REAL: the MAKE\'d program\'s letters say #TE, an integer one\'s #T', d.files[b'BAD'][1][:200].count(b'#TE') == 2 and d.files[b'I'][1][:200].count(b'#T ') == 2)
    t, c, pat = made(b'BAD', d, ['5'], ROM)
    check('REAL: an error in a MAKE\'d program, all given back', '?ILLEGAL QUANTITY' in t and c.halt == 'returned' and not untouched(c, pat), (t, c.halt))
    t, c, pat = made(b'I', d)
    check('integers only: a MAKE\'d program leaves $C000 alone', ' 7' in t and not low(c), (t, low(c)[:5]))
    t, c, pat = run(['10 CALL POKE(49200, 0)', '20 CALL POKE(49201, 1)', '30 END', 'RUN', '10 REAL X', 'RUN', 'BYE'], rom=ROM)
    check('$C000 POKEd over: REAL says so', '?FORTRAN OVERWRITTEN: LOAD IT AGAIN ERROR' in t, t[-300:])
    n = 0
    data = open('fortran.r64', 'rb').read()
    zz = ['10 COMPLEX Z', '20 Z = (1,2)', '30 PRINT *, Z*Z', '40 END', 'RUN', 'BYE']
    for a, prg in ((0x100, zz), (0x300, zz), (0x700, ['10 PARAMETER (N = 3)', '20 END', 'RUN', 'BYE'])):
        # (COMPLEX's two parts under the I/O, and COMMON's; at each KERNAL call)
        c = C64(prg, rom=ROM)
        c.load_prg(data)
        c.trap = lambda pc, c=c, a=a, f=c.trap: (c.mem.under.__setitem__(a, 0xEE), f(pc))[1]
        n += '?FORTRAN OVERWRITTEN: LOAD IT AGAIN ERROR' in c.run(sys_address(data))
    check('$D000 written over: COMPLEX, PARAMETER say so', n == 3, n)
    t, c, pat = run(['10 COMPLEX Z', '20 DATA Z /(1,2)/', '30 READ *, N', '40 PRINT *, Z**N, F(Z), CSQRT((-4,0))', '50 END',
                     '60 COMPLEX FUNCTION F(A)', '70 COMPLEX A', '80 F = A / (0,1)', '90 END', 'MAKE "Z"', 'RUN', '2', 'BYE'], disk=(d := Disk({})), rom=ROM)
    check('COMPLEX: runs, all given back at BYE', ' (-3,4) (2,-1) (0,2)' in t and not untouched(c, pat), (t[-300:], untouched(c, pat)[:8]))
    t, c, pat = made(b'Z', d, ['3'], ROM)
    check('COMPLEX: the MAKE\'d program, all given back', ' (-11,-2) (2,-1) (0,2)' in t and c.halt == 'returned' and not untouched(c, pat), (t, c.halt))
    t, c, pat = run(['HELP', 'BYE'])
    check('HELP: its text from under the I/O', 'CALL: CLS COLOR' in t and 'F1 RUN F3 LIST' in t[t.index('CLOSE(2)'):], t[-500:])
else:
    print('REAL: not tested, no BASIC ROM (sim.py, ROMDIR)')
print('FAILURES:', fails)
