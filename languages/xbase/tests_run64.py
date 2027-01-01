"""run64 conventions for RUN64 XBASE: the head, QUIT, what is given back"""
import sys, os, random
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D)
from xtest import *
fails = 0


def check(name, cond, info=''):
    global fails
    fails += not cond
    print('%-62s %s %s' % (name, 'ok' if cond else 'FAIL', '' if cond else info))


PROTECT = [(0x0110, 0x013E), (0x0300, 0x0301), (0x0334, 0x03FB), (0xBF00, 0xCFFF)]
if M128:
    PROTECT = [(0x0110, 0x013E), (0x0300, 0x0301), (0x0380, 0x03FB), (0x0B00, 0x0BFF), (0xBF00, 0xCFFF)]


def session(lines, disk=None):
    c = C64([topet(l) for l in lines], (), Disk({} if disk is None else disk), None, max_steps=60_000_000)
    c.load_prg(PRG)
    random.seed(1)
    pat = {}
    for a, b in PROTECT + [(0x02, 0x8F)]:
        for x in range(a, b + 1):
            if x != 0x0B:
                pat[x] = c.mem[x] = random.randrange(256)
    c.mem[0x318], c.mem[0x319], c.mem[0x91] = 0x47, 0xFE, 0xFF
    c.run(sys_address(PRG))
    return c, [hex(a) for a, v in pat.items() if c.mem[a] != v]


lines, p = [], 2
while True:
    nxt = PRG[p] | PRG[p + 1] << 8
    if nxt == 0:
        break
    lines.append(PRG[p + 4:nxt - BASE + 2 - 1])
    p = nxt - BASE + 2
if M128:
    check('the guard line', b'C128 MODE ONLY' in lines.pop(0))
    check('line 10: GRAPHIC CLR:SYS', lines[0].startswith(b'\xde\x9c:\x9e'), lines[0]); lines[0] = lines[0][3:]
check('the head: SYS, REMX lines', lines[0][:1] == b'\x9e' and all(l.startswith(b'\x8fX') for l in lines[1:]), lines)
check('its extension', any(b'.DBF/R' in l for l in lines), lines)
for q in ('quit', 'bye', 'exit'):
    c, bad = session(['x = 5', 'create t (a c 5, n n 4)', 'append blank', 'replace n with 12', 'list', q])
    check('%s: back, the table written' % q.upper(), c.halt == 'returned' and b'T.DBF' in c.disk.files, c.halt)
    check('  memory and zero page as they were', not bad, bad[:20])
    check('  the NMI vector back', (c.mem[0x318], c.mem[0x319]) == (0x47, 0xFE), hex(c.mem[0x318] | c.mem[0x319] << 8))
print('%d failed' % fails)
sys.exit(1 if fails else 0)
