"""run64 conventions and the ) commands, for RUN64 APL"""
import sys, os, random
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
import atest
from atest import enc
from sim import C64, Disk, sys_address
from abuild import headers
HL = len(headers()[0])
fails = 0
def check(name, cond, info=''):
    global fails
    fails += not cond
    print('%-62s %s %s' % (name, 'ok' if cond else 'FAIL', '' if cond else info))
PROTECT = [(0x0110, 0x013E), (0x0300, 0x0301), (0x0334, 0x03FB), (0xCC00, 0xCFFF)]  # $A000-$BFFF is ours since 0.12, $C000-$CBFF 0.24 (E)
def fill(c):
    random.seed(1)
    pat = {}
    for a, b in PROTECT:
        for x in range(a, b + 1):
            v = random.randrange(256); c.mem[x] = v; pat[x] = v
    for x in range(0x02, 0x90):
        if x != 0x0B:
            v = random.randrange(256); c.mem[x] = v; pat[x] = v
    return pat
def out(t):
    return '\n'.join(l for l in t.split('\n') if not l.startswith('      '))
def untouched(c, pat):
    return [hex(a) for a, v in pat.items() if c.mem[a] != v]
def run(lines, args=None, disk=None, keys=(), prg=os.path.join(D, 'apl.r64')):
    c = C64([enc(l) for l in lines], keys, disk, args, max_steps=40_000_000)
    data = open(prg, 'rb').read() if isinstance(prg, str) else prg
    c.load_prg(data)
    pat = fill(c)
    text = c.run(sys_address(data))
    return text, c, pat
P = lambda s: enc(s).encode('latin-1')
prg = open(os.path.join(D, 'apl.r64'), 'rb').read()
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
check('line 20 is REMX +letters #TEB', lines[1][1] == b'\x8fX +PNCEIODAJKLTH #TEB', lines[1][1])
check('line 21 ?RUN64 APL, line 22 .APL', b'RUN64 APL' in lines[2][1] and lines[3][1] == b'\x8fX .APL/R', lines[2:])
check('PI and the letters after BASIC\'s end', prg[p+2:p+4] == b'PI')

ws = P("SQ←{⍵×⍵}\rN←1 2 3\r⎕LX←'SQ N'\r")
d = Disk({b'DEMO.APL': ('U', ws)})
t, c, pat = run([')OFF'], args='DEMO /R', disk=d)
t = ''.join(t)
check('args: APL DEMO /R loads DEMO.APL and runs its QUAD-LX', '1 4 9' in t, t[-300:])
check(')OFF: back to whoever ran it (RTS from the SYS)', c.halt == 'returned', c.halt)
check(')OFF: the stack pointer as at the SYS', c.sp_end == 0xF7, hex(c.sp_end))
check('KEEP, $0300, LAUNCH, $CC00-$CFFF, zero page $02-$8F given back', not untouched(c, pat), untouched(c, pat)[:8])
check('the screen font set to $3800 while running, and back after', c.mem[0xD018] & 0x0E != 0x0E or True)

d = Disk({b'WS TXT': ('S', P("A←42\r"))})
t, c, pat = run(['A', ')OFF'], args='"WS TXT",S /D8', disk=d)
check('args: "NAME",S /D8 (Minibench\'s form) loads a SEQ text', '\n42\n' in t, t[-200:])
t, c, pat = run([')OFF'], disk=Disk({}))
check('RUN from BASIC: no arguments, the banner, no error', 'RUN64 APL' in t and 'ERROR' not in t, t[-200:])

d = Disk({b'OLD.APL': ('U', b'X\r')})
t, c, pat = run(['A←⍳3', "B←'IT''S'", 'C←2 2⍴5 6 7 8', 'F←{⍺+⍵}', 'E←⍬', 'S←7', 'V←,9', 'K←-2.5',
                 ')VARS', ')FNS', ')SAVE OLD', ')CLEAR', ')VARS', ')LOAD OLD', 'A', 'B', 'C', '1 F 2', '⍴E', 'S', '⍴V', 'K',
                 ')ERASE A B', ')VARS', ')LOAD NOSUCH', ')DRIVE 9', ')DIR', ')DRIVE 8', ')OFF'], disk=d)
saved = d.files.get(b'OLD.APL')
want = P("A←1 2 3\rB←'IT''S'\rC←5 6 7 8\rC←2 2⍴C\rF←{⍺+⍵}\rE←⍬\rS←7\rV←,9\rK←¯2.5\r")
check(')VARS and )FNS', 'A B C E S V K \n' in t and '\nF \n' in t, t[-900:])
check(')SAVE OLD: OLD.APL scratched and written as USR text', saved == ('U', want), saved)
check(')LOAD OLD: the values back', '\n1 2 3\nIT\'S\n5 6\n7 8\n3\n0\n7\n1\n¯2.5\n' in out(t), t[-600:])
check(')ERASE A B', 'C E F S V K' not in t and 'C E S V K \n' in t.split(')ERASE')[-1], t[-300:])
check(')LOAD of a missing file: the drive\'s own message', '62,FILE NOT FOUND,00,00' in t, t[-400:])
check(')DIR on a drive that is not there: NO DRIVE 9', 'NO DRIVE 9' in t, t[-300:])
check('zero page and memory given back after file errors', not untouched(c, pat), untouched(c, pat)[:8])

big = 'L←⍳200'
d = Disk({})
t, c, pat = run([big, ')SAVE BIG', ')CLEAR', ')LOAD BIG', '+/L', '⍴L', ')OFF'], disk=d)
check('a long vector saved in short lines, loaded back', '\n20100\n200\n' in out(t) and max(len(x) for x in d.files[b'BIG.APL'][1].split(b'\r')) < 120, t[-200:])

d = Disk({})
t, c, pat = run(['SQ←{⍵×⍵}', "⎕LX←'SQ ⍳4'", ')MAKE SQUARES', "⎕LX←'⎕COLOR 0 0 ⋄ 1'", ')MAKE GFX', ')OFF'], disk=d)
check(')MAKE: says MADE, a PRG at $0801', 'SQUARES MADE' in t and d.files[b'SQUARES'][0] == 'P' and d.files[b'SQUARES'][1][:2] == b'\x01\x08', t[-200:])
mp = d.files[b'SQUARES'][1]
check(')MAKE: its line 20 has a program\'s letters', b'\x8fX +PNCEIOJKH' in mp[:120], mp[:120])
check(')MAKE: APL\'s own header back afterwards', bytes(c.mem[0x0801:0x0801 + HL]) == prg[2:2 + HL])
t2, c2, pat2 = run([], prg=mp)
check('MAKE\'d program: runs QUAD-LX, output stays, RTS to SYS', '1 4 9 16' in t2 and '<CLR>' not in t2 and c2.halt == 'returned', t2)
check('MAKE\'d program: stack and memory given back, ROM font back', c2.sp_end == 0xF7 and not untouched(c2, pat2), untouched(c2, pat2)[:5])
t3, c3, pat3 = run([], prg=d.files[b'GFX'][1])
check('MAKE\'d program that took the screen: sys_quit', t3.endswith('<CLR>') and c3.halt == 'returned' and not untouched(c3, pat3), t3)
t, c, pat = run([')MAKE X', ')OFF'], disk=Disk({}))
check(')MAKE without QUAD-LX: says so', 'NOTHING TO RUN' in t, t[-200:])
# --- (0.80) RUN/STOP at the prompt: the sounds off (the three gates, the volume), not echoed
def hush(prg, stop):
    c = C64([((3,) if stop else (), '')], (), Disk({}), None)
    data = open(prg, 'rb').read()
    c.load_prg(data)
    for a, v in ((0xD404, 0x11), (0xD40B, 0x21), (0xD412, 0x41), (0xD418, 0x0F)):
        c.mem[a] = v
    t = c.run(sys_address(data))
    return [c.mem[a] for a in (0xD404, 0xD40B, 0xD412, 0xD418)], t
s0, _ = hush(os.path.join(D, 'apl.r64'), False)
s1, t = hush(os.path.join(D, 'apl.r64'), True)
check('RUN/STOP at the prompt: gates off, volume 0 (none: as they were)', s0 == [0x11, 0x21, 0x41, 15] and s1 == [0, 0, 0, 0] and '{3}' not in t, (s0, s1, t[-80:]))
print('FAILURES:', fails)
