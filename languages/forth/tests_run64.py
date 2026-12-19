"""run64 conventions for RUN64 FORTH: the head, BYE, what is given back"""
import sys, os, random
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
from sim import C64, sys_address
fails = 0
def check(name, cond, info=''):
    global fails
    fails += not cond
    print('%-62s %s %s' % (name, 'ok' if cond else 'FAIL', '' if cond else info))
PROTECT = [(0x0110, 0x013E), (0x0300, 0x0301), (0x0334, 0x03FB), (0xC000, 0xCFFF)]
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
def untouched(c, pat):
    return [hex(a) for a, v in pat.items() if c.mem[a] != v]
prg = open(os.path.join(D, 'forth.r64'), 'rb').read()
def run(lines):
    c = C64(lines, max_steps=20_000_000)
    c.load_prg(prg)
    c.mem[0x91] = 0xFF
    pat = fill(c)
    text = c.run(sys_address(prg))
    return text, c, pat
lines, p = [], 2
while True:
    nxt = prg[p] | prg[p+1] << 8
    if nxt == 0: break
    end = prg.index(b'\0', p + 4)
    lines.append((prg[p+2] | prg[p+3] << 8, prg[p+4:end]))
    p = nxt - 0x0801 + 2
check('BASIC lines 10 SYS, 20 REMX letters, 21 title, 22 .FTH/R', [n for n, _ in lines] == [10, 20, 21, 22], lines)
check('line 22 claims .FTH/R (Bench: RUN runs, OPEN loads)', lines[3][1] == b'\x8fX .FTH/R', lines[3:])
check('line 20 is REMX +letters #TB', lines[1][1] == b'\x8fX +PNCEIODAJKLTH #TB', lines[1][1])
check('line 21 ?RUN64 FORTH', b'?RUN64 FORTH' in lines[2][1], lines[2])
check('PI and the letters after BASIC\'s end', prg[p+2:p+4] == b'PI')
for word in ('BYE', 'EXIT', 'QUIT'):
    t, c, pat = run([': SQ DUP * ;', '3 SQ .', word])
    check('%s: back to whoever ran it (RTS from the SYS)' % word, c.halt == 'returned' and '9 OK' in t, c.halt)
    check('%s: the stack pointer as at the SYS' % word, c.sp_end == 0xF7, hex(c.sp_end))
    check('%s: KEEP, $0300, the launcher, $C000-$CFFF, $02-$8F given back' % word, not untouched(c, pat), untouched(c, pat)[:8])
t, c, pat = run([': Q1 1 QUIT 2 . ;', 'Q1 3 .', '.S', 'BYE'])
check('QUIT in a word: OK, the line left, the data stack kept', 'Q1 3 .\nOK\n.S\n<1> 1 OK' in t, t[-80:])
sys.exit(1 if fails else 0)
