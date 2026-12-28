"""run64 conventions for RUN64 SNOBOL: the head, EXIT, what is given back
(python3 tests_run64.py c128: SNOBOL128's)"""
import sys, os, random
if sys.argv[1:2] == ['c128']:
    os.environ['C128'] = '1'
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D)
from stest import *
fails = 0


def check(name, cond, info=''):
    global fails
    fails += not cond
    print('%-62s %s %s' % (name, 'ok' if cond else 'FAIL', '' if cond else info))


PROTECT = [(0x0110, 0x013E), (0x0300, 0x0301), (0x0334, 0x03FB), (0xCC00, 0xCFFF)]
if M128:                                # (BASIC 7's and the KERNAL's own, the launcher; $C700 up not used)
    PROTECT = [(0x0110, 0x013E), (0x0300, 0x0301), (0x0800, 0x09FF), (0x0B00, 0x12FF), (0x1C00, 0x1C00), (0xC700, 0xCFFF)]


def session(lines, stop=0):
    pat = {}
    def fill(c):
        random.seed(1)
        for a, b in PROTECT + [(0x02, 0x8F)]:
            for x in range(a, b + 1):
                if x != (0x0D if M128 else 0x0B):
                    pat[x] = c.mem[x] = random.randrange(256)
        c.mem[0x316], c.mem[0x317] = 0x66, 0xFE
        c.mem[0x318], c.mem[0x319], c.mem[0x314], c.mem[0x315] = 0x47, 0xFE, 0x31, 0xEA
    c = run(lines, before=fill, stop=stop)
    return c, [hex(a) for a, v in pat.items() if c.mem[a] != v]


lines, p = [], 2
while True:
    nxt = PRG[p] | PRG[p + 1] << 8
    if nxt == 0:
        break
    lines.append((PRG[p + 2] | PRG[p + 3] << 8, PRG[p + 4:nxt - BASE + 2 - 1]))
    p = nxt - BASE + 2
check('BASIC lines 10 SYS, 20 letters, 21 title, 22 .SNO/R', [n for n, _ in lines] == [9] * M128 + [10, 20, 21, 22], lines)
lines = lines[M128:]
check('line 20', lines[1][1] == b'\x8fX +PNCEIODAJKLTH #TB', lines[1])
check('line 21', lines[2][1] == b'\x8fX ?RUN64 SNOBOL, PATTERNS IN TEXT', lines[2])
check('line 22', lines[3][1] == b'\x8fX .SNO/R', lines[3])
for q in ('EXIT', 'QUIT', 'BYE'):
    for what, more, stop in (('', [], 0), (' after a program', ['10  X = 5', '20  OUTPUT = X', 'RUN'], 0), (' with one stopped', ['10 L :(L)', 'RUN'], 200),
                       (' after an error', ['10  X = (', 'RUN'], 0)):
        c, bad = session(more + [q], stop)
        check('%s%s: back, the stack as at the SYS' % (q, what), c.halt == 'returned' and c.sp_end == 0xF7, (c.halt, hex(c.sp_end)))
        check('  memory and zero page as they were', not bad, bad[:20])
        v = [c.mem[a] | c.mem[a + 1] << 8 for a in (0x314, 0x316, 0x318)]
        check('  IRQ, BRK and NMI too', v == [0xEA31, 0xFE66, 0xFE47], [hex(x) for x in v])
print('%d failed' % fails)
sys.exit(1 if fails else 0)
