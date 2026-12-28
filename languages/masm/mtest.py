"""MASM64 in the simulator (../sim.py): lines typed, the text back; BRK and
RUN/STOP as the KERNAL's interrupt passes them on; ca65's bytes of the same
source to compare with."""
import os, sys, subprocess, tempfile
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
sys.path.append(os.path.join(D, '..', 'aljabr'))
import mpushim
mpushim.install()                       # (py65's stand-in, when it is not installed)
import sim
from sim import C64, Disk, sys_address
PRG = open(os.path.join(D, 'masm.r64'), 'rb').read()
sys.path.append(os.path.join(D, '..', '..', 'tools'))
import names
NAMES = names.read(os.path.join(D, '..', '..', 'data', 'names', 'c64.names'))
C64SYM = names.make(NAMES, 64)
SYM = {l.split()[2][1:]: int(l.split()[1], 16) for l in open(os.path.join(D, 'build.lbl'))}


class Machine(C64):
    """norun: RUN assembles only. stop: RUN/STOP at the n-th instruction at or
    above $C000 (the KERNAL's IRQ, through CINV)"""
    norun, stop, again = False, 0, 0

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
        return C64.trap(self, pc)

    def run(self, start):
        m, mem = self.mpu, self.mem
        step0 = m.step
        def push(v):
            mem[0x100 + m.sp] = v & 255
            m.sp = (m.sp - 1) & 255
        def irq(pc, p, vec):
            for v in (pc >> 8, pc, p, m.a, m.x, m.y):
                push(v)
            m.setp(m.getp() | 4)
            m.pc = mem[vec] | mem[vec + 1] << 8
        def step():
            pc = m.pc
            if self.norun and pc == SYM['pgrun']:
                self.rts()
                return
            if pc == SYM['pgstop_key']:
                mem[0x91] = 0xFF
            if self.stop and 0xC000 <= pc < 0xCC00:
                self.stop -= 1
                if not self.stop:
                    self.stop = self.again
                    mem[0x91] = 0x7F
                    irq(pc, m.getp() & ~0x10, 0x314)
                    return
            if mem[pc] == 0:
                irq(pc + 2, m.getp() | 0x10, 0x316)
                return
            step0()
        m.step = step
        mem[0x316], mem[0x317] = 0x66, 0xFE
        return C64.run(self, start)


def run(lines, keys=(), disk=None, args=None, steps=40_000_000, norun=False, stop=0, before=None):
    d = disk if isinstance(disk, Disk) else Disk({} if disk is None else disk)
    c = Machine(lines, keys, d, args, max_steps=steps)
    c.norun, c.stop, c.again = norun, stop, stop
    c.load_prg(PRG)
    end = 0x801 + len(PRG) - 2          # what is in memory at the start: junk, as on a C64
    c.mem[end:0xBF00] = bytes((i * 167 + 91) & 255 for i in range(0xBF00 - end))
    c.mem[0x91] = 0xFF
    if before:
        before(c)
    try:
        c.text = c.run(sys_address(PRG))
    except RuntimeError as e:
        import bisect
        lb = sorted((v, k) for k, v in SYM.items())
        c.halt = '%s (after %s)' % (e, lb[bisect.bisect_right(lb, (c.mpu.pc, '~')) - 1][1])
        c.text = ''.join(sim.petscii_to_text(b) for b in c.out)
    return c


def number(src, step=10):
    return ['%d %s' % ((i + 1) * step, l) for i, l in enumerate(src)]


def after(c, line):
    """what was printed after the line typed last"""
    return c.text.rsplit(line + '\n', 1)[-1]


def masm(src, line='RUN', **kw):
    """a source assembled, not run: (bytes from the lowest to the highest address, the machine)"""
    c = run(number(src) + [line], norun=True, **kw)
    c.said = after(c, line)
    lo, hi = (c.mem[SYM[k]] | c.mem[SYM[k] + 1] << 8 for k in ('PLO', 'PHI'))
    ok = c.mem[SYM['RUNOK']] == 1
    return (bytes(c.mem[lo:hi + 1]) if ok else None), c


CFG = '''MEMORY { M: start = $0000, size = $10000, file = %O; }
SEGMENTS { CODE: load = M, type = rw; }
'''


def ca65(src):
    """ca65's bytes of the same source, from its first .org on (None: its errors in ca65.err)"""
    with tempfile.TemporaryDirectory() as t:
        f = lambda n: os.path.join(t, n)
        open(f('a.s'), 'w').write('.setcpu "6502"\n.org $C000\n' + '\n'.join(src) + '\n')
        open(f('a.cfg'), 'w').write(CFG)
        r = subprocess.run(['ca65', '-o', f('a.o'), f('a.s')], capture_output=True, text=True)
        if r.returncode == 0:
            r = subprocess.run(['ld65', '-C', f('a.cfg'), '-o', f('a.bin'), f('a.o')], capture_output=True, text=True)
        ca65.err = r.stderr
        return open(f('a.bin'), 'rb').read() if r.returncode == 0 else None
