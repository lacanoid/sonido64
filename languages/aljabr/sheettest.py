"""ALJABR64's worksheet in the simulator (../sim.py): keys given to its
GETIN one at a time, the screen (reversed, the lowercase set) read back
between them. tests.py's part 5 and tests_run64.py use it."""
import os, sys
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
import mpushim                          # (py65, or a stand-in)
mpushim.install()
from sim import C64, Halt, sys_address

PRG = os.path.join(D, 'aljabr.r64')
F3, F7, CTOP, PGUP, PGDN, CEND = 0x86, 0x88, 0x89, 0x8A, 0x8B, 0x8C
UP, DOWN, RIGHT, LEFT, HOME, DEL, CR, STOP = 0x91, 0x11, 0x1D, 0x9D, 0x13, 0x14, 13, 3
NEW, OPEN, SAVE, QUIT = 0xAA, 0xB9, 0xAE, 0xAB       # C= + N O S Q
IDLE = 0                                # (60 jiffies with no key: the cells counted)


def label(name, cache={}):
    if not cache:
        for l in open(os.path.join(D, 'build.lbl')):
            _, a, n = l.split()
            cache[n[1:]] = int(a, 16)
    return cache[name]


def pet(s):
    return [ord(c) - 32 if 'a' <= c <= 'z' else ord(c) + 0x80 if 'A' <= c <= 'Z' else ord(c) for c in s]


def row(c, r):
    """a row's text"""
    o = ''
    for b in c.mem[0x400 + r * 40:0x400 + r * 40 + 40]:
        b &= 0x7F
        o += chr(b + 96) if 1 <= b <= 26 else {0: '@', 27: '[', 29: ']', 30: '^', 31: '_'}.get(b) or chr(b)
    return o.rstrip()


def screen(c):
    return [row(c, r) for r in range(25)]


def colour(c, r, x):
    return c.mem[0xD800 + r * 40 + x] & 15


class Script:
    """what GETIN gives: numbers (keys), texts (typed; a capital at its
    start is not a command: write 'a' for AUTHOR), functions (called
    with the machine: nothing typed); its end: Halt('script')"""
    def __init__(self, items):
        self.q, self.c, self.idle = [], None, 0
        for i in items:
            self.q += pet(i) if isinstance(i, str) else [i]

    def __bool__(self):
        return True

    def pop(self, _):
        while self.q and callable(self.q[0]):
            self.q.pop(0)(self.c)
        if not self.q:
            raise Halt('script')
        if self.q[0] == IDLE:
            self.idle += 1
            if False:
                return 0
            self.idle = 0
            self.q.pop(0)
            return 0
        return self.q.pop(0)


def sheet(items, lines=(), disk=None, args=None, steps=400_000_000, setup=None):
    """run: items for the worksheet, lines for the > prompt (after F3)"""
    prg = open(PRG, 'rb').read()
    s = Script(items)
    c = C64([''.join(map(chr, pet(l))) for l in lines], keys=(), disk=disk, args=args, max_steps=steps)
    c.keys = s
    s.c = c
    c.load_prg(prg)
    if setup:
        setup(c)
    c.run(sys_address(prg))
    return c
