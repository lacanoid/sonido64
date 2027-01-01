"""MASM64 in the simulator (../sim.py): lines typed, the text back; BRK and
RUN/STOP as the KERNAL's interrupt passes them on; ca65's bytes of the same
source to compare with. With C128=1 in the environment: MASM128, in a C128's
memory (../sim128.py); the tests' programs, at $C000-$CBFF, go to $1300 then
(here: $C0 to $13 on the way in, back on the way out)."""
import os, re, sys, subprocess, tempfile
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
sys.path.append(os.path.join(D, '..', 'aljabr'))
import mpushim
mpushim.install()                       # (py65's stand-in, when it is not installed)
import sim
from sim import C64, Disk
from sim128 import machine, sys_address
M128 = os.environ.get('C128') == '1'
BASE = 0x1C01 if M128 else 0x0801
PRG = open(os.path.join(D, 'masm128.prg' if M128 else 'masm.r64'), 'rb').read()
sys.path.append(os.path.join(D, '..', '..', 'tools'))
import names
NAMES = names.read(os.path.join(D, '..', '..', 'data', 'names', 'c128.names' if M128 else 'c64.names'))
C64SYM = names.make(NAMES, 128 if M128 else 64)
SYM = {l.split()[2][1:]: int(l.split()[1], 16) for l in open(os.path.join(D, 'build128.lbl' if M128 else 'build.lbl'))}
AT = 0x1300 if M128 else 0xC000        # where a program goes without *=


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
            if M128:
                return self.interrupt(pc, p, vec)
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
            if self.stop and AT <= pc < AT + 0x900:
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


if M128:
    Machine = machine(Machine)


def to128(s):
    """$C0xx, C0xx as an address: $13xx"""
    return re.sub(r'(?<![0-9A-Z_])C([0-8])([0-9A-F]{2})(?![0-9A-Z_])', lambda m: '1%X%s' % (3 + int(m[1]), m[2]), s) if M128 else s


def from128(s):
    return re.sub(r'(?<=[$.:=])1([3-9AB])([0-9A-F]{2})(?![0-9A-F])', lambda m: 'C%d%s' % (int(m[1], 16) - 3, m[2]), s) if M128 else s


def run(lines, keys=(), disk=None, args=None, steps=40_000_000, norun=False, stop=0, before=None):
    d = disk if isinstance(disk, Disk) else Disk({} if disk is None else disk)
    c = Machine([to128(l) if isinstance(l, str) else l for l in lines], keys, d, args, max_steps=steps)
    c.norun, c.stop, c.again = norun, stop, stop
    c.load_prg(PRG)
    end = BASE + len(PRG) - 2          # what is in memory at the start: junk, as on a C64
    c.mem[end:0xBF00] = bytes((i * 167 + 91) & 255 for i in range(0xBF00 - end))
    c.mem[0x91] = 0xFF
    if before:
        before(c)
    try:
        c.text = from128(c.run(sys_address(PRG)))
    except RuntimeError as e:
        import bisect
        lb = sorted((v, k) for k, v in SYM.items())
        c.halt = '%s (after %s)' % (e, lb[bisect.bisect_right(lb, (c.mpu.pc, '~')) - 1][1])
        c.text = from128(''.join(sim.petscii_to_text(b) for b in c.out))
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
        open(f('a.s'), 'w').write(to128('.setcpu "6502"\n.org $C000\n' + '\n'.join(src) + '\n'))
        open(f('a.cfg'), 'w').write(CFG)
        r = subprocess.run(['ca65', '-o', f('a.o'), f('a.s')], capture_output=True, text=True)
        if r.returncode == 0:
            r = subprocess.run(['ld65', '-C', f('a.cfg'), '-o', f('a.bin'), f('a.o')], capture_output=True, text=True)
        ca65.err = r.stderr
        return open(f('a.bin'), 'rb').read() if r.returncode == 0 else None
