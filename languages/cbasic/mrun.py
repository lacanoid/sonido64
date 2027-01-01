"""CBASIC's part of ../manualtest.py: a program as a file on the disk, LOADed and RUN (tests.py's machine).
MACHINE=c128: CBASIC128, and the manual's basic7 blocks in place of the basic ones. What comes back is the
screen with what scrolled off it, so PRINT @, TAB( and commas are seen where they stand. A key for GET is
written in the keys comment as <A>; the others are lines typed (INPUT, or the editor's after the program)."""
import os
M128 = os.environ.get('MACHINE') == 'c128'
if M128:
    os.environ['C128'] = '1'
import sim
import tests

LANG, EXT = ('basic7' if M128 else 'basic'), '.BAS'
PNTR, WIDTH = (0xEC if M128 else 0xD3), 40
LABELS = {l.split()[2][1:]: int(l.split()[1], 16)
          for l in open(os.path.join(tests.D, 'core128.lbl' if M128 else 'core.lbl'))}


class Screen(list):
    """the sim's list of what was printed; the rows as they stand; the column is the program's own, PNTR"""
    def __init__(self, c):
        list.__init__(self)
        self.c, self.rows, self.row, self.top = c, [[]], 0, 0

    def line(self, n, col=0):
        self.row = max(n, self.top)
        while len(self.rows) <= self.row:
            self.rows.append([])
        self.top = max(self.top, self.row - 24)
        self.c.mem[PNTR] = col

    def append(self, b):
        list.append(self, b)
        col = self.c.mem[PNTR]
        if b in (13, 141):
            self.line(self.row + 1)
        elif b == 147:
            self.top = len(self.rows)
            self.line(self.top)
        elif b == 19:
            self.line(self.top)
        elif b in (17, 145):
            self.line(self.row + (1 if b == 17 else -1), col)
        elif b == 157:
            self.c.mem[PNTR] = max(col - 1, 0)
        elif b == 29 or b & 0x7F >= 32:
            if col >= WIDTH:
                self.line(self.row + 1)
                col = 0
            r = self.rows[self.row]
            r.extend(' ' * (col + 1 - len(r)))
            if b != 29:
                r[col] = chr(b) if b < 127 else '#'
            self.c.mem[PNTR] = col + 1

    def extend(self, bs):
        for b in bs:
            self.append(b)

    def text(self):
        return '\n'.join(''.join(r) for r in self.rows)


def run(program, keys, files):
    disk = sim.Disk({(n + EXT).encode(): ('S', t.replace('\n', '\r').encode('latin-1') + b'\r')
                     for n, t in dict(files, EXAMPLE=program).items()})
    typed = [k for k in keys if not (len(k) == 3 and k[0] + k[2] == '<>')]
    pressed = [ord(k[1]) for k in keys if k not in typed]
    lines = ['LOAD "EXAMPLE"', 'RUN'] + typed + ['BYE']
    c = (tests.machine128 if M128 else tests.machine)(lines, disk, args='')
    c.out = Screen(c)
    trap = c.trap

    def own(pc):
        m = c.mpu
        if pc == sim.K['PLOT']:
            if m.p & m.CARRY:
                m.x, m.y = c.out.row - c.out.top, c.mem[PNTR] % WIDTH
            else:
                c.out.line(c.out.top + m.x, m.y)
            c.rts()
        elif pc == sim.K['GETIN'] and c.inp is None and c.mem[LABELS['running']]:
            m.a = pressed.pop(0) if pressed else 0
            c.rts()
        else:
            trap(pc)
    c.trap = own
    prg = open(tests.R64, 'rb').read()
    c.load_prg(prg)
    try:
        c.run(tests.sysaddr(prg))
    except RuntimeError as e:
        c.out.extend(('\r' + str(e).upper()).encode())
    return c.out.text().split('\nRUN\n', 1)[-1]
