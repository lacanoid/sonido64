"""run64 conventions for RUN64 PROLOG: the head, EXIT, what is given back"""
import sys, os, random
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D)
from ptest import *
fails = 0


def check(name, cond, info=''):
    global fails
    fails += not cond
    print('%-62s %s %s' % (name, 'ok' if cond else 'FAIL', '' if cond else info))


PROTECT = [(0x0110, 0x013E), (0x0300, 0x0301), (0x0334, 0x03FB), (0xCC00, 0xCFFF)]


def session(lines, stop=0):
    pat = {}
    def fill(c):
        random.seed(1)
        for a, b in PROTECT + [(0x02, 0x8F)]:
            for x in range(a, b + 1):
                if x != (0x0B):
                    pat[x] = c.mem[x] = random.randrange(256)
        c.mem[0x316], c.mem[0x317] = 0x66, 0xFE
        c.mem[0x318], c.mem[0x319], c.mem[0x314], c.mem[0x315] = 0x47, 0xFE, 0x31, 0xEA
    c = run(lines, before=fill, stopkey=stop, junk=False, steps=6_000_000)
    return c, [hex(a) for a, v in pat.items() if c.mem[a] != v]


lines, p = [], 2
while True:
    nxt = PRG[p] | PRG[p + 1] << 8
    if nxt == 0:
        break
    lines.append((PRG[p + 2] | PRG[p + 3] << 8, PRG[p + 4:nxt - 0x801 + 2 - 1]))
    p = nxt - 0x801 + 2
check('BASIC lines 10 SYS, 20 letters, 21 title, 22 .PL/R', [n for n, _ in lines] == [10, 20, 21, 22], lines)
check('line 20', lines[1][1] == b'\x8fX +PNCEIODAJKLTH #TB', lines[1])
check('line 21', lines[2][1] == b'\x8fX ?RUN64 PROLOG, FACTS AND RULES', lines[2])
check('line 22', lines[3][1] == b'\x8fX .PL/R', lines[3])
part = sys.argv[1] if len(sys.argv) > 1 else ''      # (one way out, or `opened`; none: all)
for q in [x for x in ('exit', 'quit', 'bye', 'halt.') if part in ('', x)]:
    for what, more, stop in (('', [], 0), (' after a program', ['10 main :- X = 5, write(X), nl.', 'run', 'main.'], 0), (' with one stopped', ['10 l :- write(x), l.', 'l.'], 400),
                       (' after an error', ['10 a(X.', 'run'], 0)):
        if q == 'halt.' and 'error' in what:    # (a question: not before the program is right)
            continue
        c, bad = session(more + [q], stop)
        sys.stdout.flush()
        check('%s%s: back, the stack as at the SYS' % (q, what), c.halt == 'returned' and c.sp_end == 0xF7, (c.halt, hex(c.sp_end)))
        check('  memory and zero page as they were', not bad, bad[:20])
        v = [c.mem[a] | c.mem[a + 1] << 8 for a in (0x314, 0x316, 0x318)]
        check('  IRQ, BRK and NMI too', v == [0xEA31, 0xFE66, 0xFE47], [hex(x) for x in v])
d = {b'T.PL': ('S', ''.join(chr(ord(petscii(ch))) if ch != '\n' else '\r' for ch in 'main :- write(fine), nl.\n').encode('latin1'))}
for a in ('T.PL', 'T.PL /R') if part in ('', 'opened') else ():
    c = run(['main.', 'bye'], disk=dict(d), args=a)
    check('opened with %s' % a, c.halt == 'returned' and c.text.count('fine\n') == 1 + a.endswith('/R'), (c.halt, c.text[-300:]))
print('%d failed' % fails)
sys.exit(1 if fails else 0)
