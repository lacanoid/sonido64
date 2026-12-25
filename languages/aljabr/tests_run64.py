"""run64 conventions for RUN64 ALJABR64: the head, BYE, what is given back"""
import sys, os, random
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
import mpushim                          # (py65, or a stand-in)
mpushim.install()
sys.path.insert(0, D)
from sim import C64, sys_address
from tests import topet, fromp
fails = 0
def check(name, cond, info=''):
    global fails
    fails += not cond
    print('%-62s %s %s' % (name, 'ok' if cond else 'FAIL', '' if cond else info))
PROTECT = [(0x0110, 0x013E), (0x0300, 0x0301), (0x0334, 0x03FB), (0xBF00, 0xCFFF)]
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
prg = open(os.path.join(D, 'aljabr.r64'), 'rb').read()
def run(lines):
    c = C64([topet(l) for l in lines], keys=[0x86], max_steps=60_000_000)
    c.load_prg(prg)
    c.mem[0x91] = 0xFF
    pat = fill(c)
    c.mem[0x318], c.mem[0x319] = 0x47, 0xFE
    c.run(sys_address(prg))
    return fromp(c.out), c, pat
lines, p = [], 2
while True:
    nxt = prg[p] | prg[p+1] << 8
    if nxt == 0: break
    end = prg.index(b'\0', p + 4)
    lines.append((prg[p+2] | prg[p+3] << 8, prg[p+4:end]))
    p = nxt - 0x0801 + 2
check('BASIC lines 10 SYS, 20 REMX letters, 21 title, 22 .ALJ/R', [n for n, _ in lines] == [10, 20, 21, 22] and lines[3][1].endswith(b'.ALJ/R'), lines)
check('line 20 is REMX +letters #TB', lines[1][1] == b'\x8fX +PNCEIODAJKLTH #TB', lines[1][1])
check('line 21 ?RUN64 ALJABR64', b'?RUN64 ALJABR64' in lines[2][1], lines[2])
for word in ('bye', 'EXIT', 'Quit'):
    t, c, pat = run(['f(x) := x^2', 'f(3)', word])
    check('%s: back to whoever ran it (RTS from the SYS)' % word, c.halt == 'returned' and '\n9\n' in t, (c.halt, t[-60:]))
    check('%s: the stack pointer as at the SYS' % word, c.sp_end == 0xF7, hex(c.sp_end))
    check('%s: KEEP, $0300, the launcher, $BF00-$CFFF, $02-$8F given back' % word, not untouched(c, pat), untouched(c, pat)[:8])
    nmi = c.mem[0x318] | c.mem[0x319] << 8
    check('%s: the NMI vector given back' % word, nmi == 0xFE47, hex(nmi))
deep = ['(' * 34 + 'x+1' + ')' * 34, 'f(' * 28 + 'x' + ')' * 28, 'subst(' + 'f(' * 22 + 'x' + ')' * 22 + ',x,y)']
t, c, pat = run(deep + ['bye'])
check('too deep: ?OUT OF MEMORY, KEEP not touched', t.count('?OUT OF MEMORY') == 3 and not untouched(c, pat), (t[-200:], untouched(c, pat)[:8]))
t, c, pat = run(['1/3+1/6', 'bye'])
check('the banner: RUN64 ALJABR64 0.04, the cells free', 'RUN64 ALJABR64 0.04' in t and ' CELLS' in t, t[:120])
sys.exit(1 if fails else 0)
