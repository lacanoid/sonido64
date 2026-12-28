"""SNOBOL in the simulator (../sim.py): lines typed, the text back. With
C128=1 in the environment: SNOBOL128, in a C128's memory (class C128)"""
import os, sys, fnmatch, random
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
sys.path.append(os.path.join(D, '..', 'aljabr'))
import mpushim
mpushim.install()                       # (py65's stand-in, when it is not installed)
import sim
from sim import C64, Disk
M128 = os.environ.get('C128') == '1'
BASE = 0x1C01 if M128 else 0x0801
PRG = open(os.path.join(D, 'snobol128.prg' if M128 else 'snobol.r64'), 'rb').read()
SYM = {l.split()[2][1:]: int(l.split()[1], 16) for l in open(os.path.join(D, 'build128.lbl' if M128 else 'build.lbl'))}
if M128:
    sim.DONE = 0xFF80                   # ($FF00 is the MMU's)
    sim.K['SETBNK'] = 0xFF68


class Machine(C64):
    """stop: RUN/STOP held at the n-th STOP call"""
    stop = 0

    def trap(self, pc):
        m = self.mpu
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
        return C64.trap(self, pc)

    def do_open(self):
        if self.dev == 8 and self.name[:2] == b'$:' and self.sa == 0:      # a part of the directory
            d, all_ = self.disk, self.disk.files
            pat = self.name[2:].decode('latin-1')
            d.files = {k: v for k, v in all_.items() if fnmatch.fnmatchcase(k.decode('latin-1'), pat)}
            data = self.dir_stream()
            d.files = all_
            self.files[self.lfn] = {'dev': 8, 'sa': 0, 'data': data, 'pos': 0, 'write': False}
            d.set(0, b'OK')
            return
        p = self.name.split(b',')
        if self.dev == 8 and self.sa not in (0, 15) and len(p) == 3 and p[2] == b'A':     # append
            nm, d = p[0], self.disk
            f = {'dev': 8, 'sa': self.sa, 'data': bytearray(), 'pos': 0, 'write': False}
            self.files[self.lfn] = f
            if nm not in d.files:
                d.set(62, b'FILE NOT FOUND'); f['bad'] = True
            elif d.files[nm][0] != p[1].decode():
                d.set(64, b'FILE TYPE MISMATCH'); f['bad'] = True
            else:
                f.update(write=True, nm=nm, typ=p[1].decode(), data=bytearray(d.files[nm][1]))
                d.set(0, b'OK')
            return
        return C64.do_open(self)


class View:
    """the C128's memory as its CPU sees it: the MMU's configuration ($FF00),
    bank 0 (ram, the sim's own) and bank 1, the ROMs a wrong opcode"""
    def __init__(self, ram):
        self.ram, self.bank1, self.cr = ram, bytearray(65536), 0

    def ram_at(self, a):
        return self.bank1 if self.cr & 0x40 and a >= 0x400 else self.ram

    def __getitem__(self, a):
        cr = self.cr
        if a < 0x4000:
            return (self.bank1 if cr & 0x40 and a >= 0x400 else self.ram)[a]
        if a < 0xC000:
            if (cr >> 1 & 1 if a < 0x8000 else cr >> 2 & 3) != (1 if a < 0x8000 else 3):
                return 2
        elif 0xD000 <= a < 0xE000 and not cr & 1:
            return 0x80 if a == 0xD600 else self.ram[a]         # (the VDC: ready)
        elif 0xFF00 <= a < 0xFF05:
            return cr if a == 0xFF00 else self.ram[a]
        elif not cr & 0x30:
            return 2
        return self.ram_at(a)[a]

    def __setitem__(self, a, v):
        if a == 0xFF00:
            self.cr = v
        elif 0xD000 <= a < 0xE000 and not self.cr & 1:
            self.ram[a] = v
        else:
            self.ram_at(a)[a] = v


class C128(Machine):
    def __init__(self, lines, *a, **k):
        Machine.__init__(self, lines, *a, **k)
        self.mem = bytearray(self.mem)
        self.view = View(self.mem)
        self.mpu.memory = self.mpu.m = self.view
        self.keyd()
        self.mem[0x0D] = self.mem[0x0B]                 # COUNT
        self.mem[0xD7] = 0x80 if os.environ.get('COLS') == '80' else 0
        self.mem[0xD0], self.mem[0xC6] = 1, 1           # NDX (fkwait: a key is there)

    def keyd(self):
        C64.keyd(self)
        self.mem[0x034A] = self.mem[0x0277]
        self.mem[0xD0] = 1

    def trap(self, pc):
        assert pc == sim.DONE or not self.view.cr & 0xF0, 'the KERNAL called at %04X, its ROM out' % pc
        if pc in (0xFFC0, 0xFFD5, 0xFFD8) and self.mem[0xB7]:
            a = self.mem[0xBB] | self.mem[0xBC] << 8
            assert a + self.mem[0xB7] <= 0xC000, 'a name at %04X' % a
        self.mem[0xD0] = 1
        return Machine.trap(self, pc)


def w(c, name):
    return c.mem[SYM[name]] | c.mem[SYM[name] + 1] << 8


def sys_address(prg):
    i = prg.index(b'\x9E')              # (SNOBOL128: line 9, the guard, before it)
    return int(prg[i + 1:prg.index(b'\0', i)])


runs = 0


def junk(c, seed):
    """what a C64 may have at the start: anything in the free RAM and in the zero
    page's free part, the clock at any time (the simulator has zeros)"""
    rnd = random.Random(seed)
    end = BASE + len(PRG) - 2
    if M128:
        c.view.bank1[:] = rnd.randbytes(65536)
        areas = ((0x02, 0x0D), (0x0E, 0x90), (0x1300, 0x1C00), (end, 0xBF00), (0xC000, 0xD000))
    else:
        areas = ((0x02, 0x0B), (0x0C, 0x90), (0x02A7, 0x0300), (end, 0xBF00), (0xC000, 0xCC00))
    for a, b in areas:
        c.mem[a:b] = rnd.randbytes(b - a)
    c.mem[0xA0:0xA3] = (rnd.randrange(5184000) | 1).to_bytes(3, 'big')


def run(lines, keys=(), disk=None, args=None, steps=40_000_000, stop=0, before=None):
    d = disk if isinstance(disk, Disk) else Disk({} if disk is None else disk)
    c = (C128 if M128 else Machine)(lines, keys, d, args, max_steps=steps)
    c.stop = stop
    c.load_prg(PRG)
    global runs
    runs += 1
    junk(c, runs + int(os.environ.get('SEED', '0')))
    if before:
        before(c)
    try:
        c.text = c.run(sys_address(PRG))
    except RuntimeError as e:
        import bisect
        lb = sorted((v, k) for k, v in SYM.items() if v > 0x800)
        at = lambda a: '%s+%d' % (lb[bisect.bisect_right(lb, (a, '~')) - 1][1], a - lb[bisect.bisect_right(lb, (a, '~')) - 1][0])
        st = [c.mem[0x101 + i] | c.mem[0x102 + i] << 8 for i in range(c.mpu.sp, 0xF5)]
        c.halt = '%s after %s; stack %s' % (e, at(c.mpu.pc), ' '.join(at(a) for a in st if SYM['snstart'] < a < SYM['codeend']))
        c.text = ''.join(sim.petscii_to_text(b) for b in c.out)
    return c


def number(src, step=10):
    return ['%d %s' % ((i + 1) * step, l) for i, l in enumerate(src)]


def after(c, line):
    """what was printed after the line typed last"""
    return c.text.rsplit(line + '\n', 1)[-1]


def prog(src, more=(), **kw):
    """a program typed and RUN: (its output, the machine)"""
    c = run(number(src) + ['RUN'] + list(more), **kw)
    t = after(c, 'RUN') if not more else c.text.split('RUN\n', 1)[-1]
    return (t[:-len('\nREADY.\n')] if t.endswith('\nREADY.\n') else t), c


if __name__ == '__main__':
    c = run([l.rstrip('\n') for l in sys.stdin])
    print(c.text)
    print('[%s, %d steps, %d collections]' % (c.halt, c.steps, w(c, 'GCN')))
