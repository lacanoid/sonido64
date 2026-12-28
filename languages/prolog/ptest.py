"""PROLOG in the simulator (../sim.py): lines typed, the text back"""
import os, sys, random, bisect
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
sys.path.append(os.path.join(D, '..', 'aljabr'))
sys.path.insert(0, os.path.join(D, '..', '..', 'tools'))
import mpushim
mpushim.install()                       # (py65's stand-in, when it is not installed)
import sim
from sim import C64, Disk
from clay64.front import petscii
PRG = open(os.path.join(D, 'prolog.r64'), 'rb').read()
SYM = {l.split()[2][1:]: int(l.split()[1], 16) for l in open(os.path.join(D, 'build.lbl'))}
BACK = {ord(petscii(c)): c for c in map(chr, range(32, 127))}
BACK.update({13: '\n', 147: '', 14: '', 0x5F: '_'})
runs = 0


class Machine(C64):
    """stop: RUN/STOP held at the n-th STOP call; stopkey: in $91 from the n-th CHROUT on"""
    stop = stopkey = given = answers = onkey = 0
    seen = None

    def trap(self, pc):
        m = self.mpu
        if self.seen == 1 and pc == 0xFFD2:     # (after the answer's key: what waits now)
            self.seen = list(self.mem[0x277:0x277 + self.mem[0xC6]])
            self.mem[0x277:0x279] = self.kept
        if pc == 0xFFE4 and self.onkey:         # an answer's key, with B and C waiting behind it
            self.kept = bytes(self.mem[0x277:0x279])
            self.mem[0xC6], self.mem[0x277], self.mem[0x278] = 2, 0x42, 0x43
            m.a, self.onkey, self.seen = self.onkey, 0, 1
            self.flags(z=False)
            self.rts()
            return
        if pc == 0xFFF0 and m.getp() & 1:       # PLOT: the column as the text has it
            n = 0
            for b in reversed(self.out):
                if b in (13, 147):
                    break
                n += b & 0x7F >= 32
            m.x, m.y = 0, n % 40
            self.rts()
            return
        if pc == 0xFFE1 and self.stop:          # STOP
            self.stop -= 1
            if not self.stop:
                m.a = 0x7F
                self.flags(z=True)
                self.rts()
                return
        if pc == 0xFFD2 and self.stopkey:
            self.stopkey -= 1
            self.mem[0x91] = 0xFF if self.stopkey else 0x7F
        elif pc == 0xFFCF:
            self.mem[0x91] = 0xFF
            self.given = 0
        elif pc == 0xFFE4 and self.answers:     # an answer waits: the next, at most so many
            self.given += 1
            m.a = 59 if self.given < self.answers else 13
            self.flags(z=False)
            self.rts()
            return
        return C64.trap(self, pc)


def w(c, name):
    a = SYM[name]
    return c.mem[a] | c.mem[a + 1] << 8


def text(c):
    return ''.join(BACK.get(b, '{%d}' % b) for b in c.out)


def sys_address():
    p = PRG.index(b'\x9e') + 1
    n = ''
    while chr(PRG[p]) in ' 0123456789':
        n += chr(PRG[p])
        p += 1
    return int(n)


def run(lines, keys='', answers=0, disk=None, args=None, steps=40_000_000, stop=0, stopkey=0, before=None, junk=True, onkey=0):
    global runs
    d = disk if isinstance(disk, Disk) else Disk({} if disk is None else disk)
    c = Machine([petscii(l) for l in lines], [ord(k) for k in keys], d, args, max_steps=steps)
    c.stop, c.stopkey, c.answers, c.onkey = stop, stopkey, answers, onkey
    c.load_prg(PRG)
    runs += 1
    rnd = random.Random(runs + int(os.environ.get('SEED', '0')))
    if junk:                            # what free memory may hold at the start
        for a, b in ((0x02, 0x0B), (0x0C, 0x90), (0x02A7, 0x0300), (0x801 + len(PRG) - 2, 0xBF00), (0xC000, 0xCC00)):
            c.mem[a:b] = rnd.randbytes(b - a)
    c.mem[0x91] = 0xFF
    if before:
        before(c)
    try:
        c.run(sys_address())
    except RuntimeError as e:
        lb = sorted((v, k) for k, v in SYM.items() if v > 0x800)
        at = lambda a: '%s+%d' % (lb[bisect.bisect_right(lb, (a, '~')) - 1][1], a - lb[bisect.bisect_right(lb, (a, '~')) - 1][0])
        st = [c.mem[0x101 + i] | c.mem[0x102 + i] << 8 for i in range(c.mpu.sp, 0xF5)]
        c.halt = '%s after %s; stack %s' % (e, at(c.mpu.pc), ' '.join(at(a) for a in st if SYM['plstart'] < a < SYM['codeend']))
    c.text = text(c)
    return c


def number(src, step=10):
    return ['%d %s' % ((i + 1) * step, l) for i, l in enumerate(src)]


if __name__ == '__main__':
    c = run([l.rstrip('\n') for l in sys.stdin], keys=sys.argv[1] if len(sys.argv) > 1 else '')
    print(c.text)
    print('[%s, %d steps, %d collections]' % (c.halt, c.steps, w(c, 'v_GCS')))
