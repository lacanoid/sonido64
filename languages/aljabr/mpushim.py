"""py65's MPU as abuild.py needs it when py65 is not installed: a
stand-in on the repo's tools/sim6502.py (no decimal mode), counting the
6502's cycles (the base count by addressing mode, +1 for a page crossed on
an indexed read, +1 for a branch taken, +1 more across a page). abuild.py
runs LIB.ALJ through ../sim.py with it to make the library's image."""
import sys, os
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
sys.path.append(os.path.join(R, 'tools'))
sys.path.append(os.path.join(R, 'languages'))
from sim6502 import CPU
from asm6502 import OPS
RMW = {'ASL', 'LSR', 'ROL', 'ROR', 'INC', 'DEC'}
STORE = {'STA', 'STX', 'STY'}
BASE = dict(imp=2, acc=2, imm=2, zp=3, zpx=4, zpy=4, abs=4, absx=4, absy=4, ind=5, indx=6, indy=5, rel=2)
INFO = {}
for mn, modes in OPS.items():
    for mode, op in modes.items():
        c = BASE[mode]
        pen = mode in ('absx', 'absy', 'indy')
        if mn in RMW and mode != 'acc':
            c += 2 if mode in ('zp', 'abs') else 3
            pen = False
            if mode == 'absx': c = 7
        if mn in STORE and mode in ('absx', 'absy', 'indy'):
            c += 1
            pen = False
        if mn == 'JMP': c = 3 if mode == 'abs' else 5
        if mn == 'JSR': c = 6
        if mn in ('RTS', 'RTI'): c = 6
        if mn in ('PHA', 'PHP'): c = 3
        if mn in ('PLA', 'PLP'): c = 4
        if mn == 'BRK': c = 7
        INFO[op] = (mode, c, pen)
class MPU(CPU):
    CARRY, ZERO = 1, 2
    def __init__(self):
        CPU.__init__(self)
        self.memory = self.m
        self.cyc = 0
    @property
    def p(self): return self.getp()
    @p.setter
    def p(self, v): self.setp(v)
    @property
    def processorCycles(self): return self.cyc
    def step(self):
        m = self.m
        if not m[0xC6]: m[0xC6] = 1   # (fkwait: a key is there; KEYD 0, no F-key)
        pc = self.pc
        op = m[pc]
        f = self.ops.get(op)
        if f is None:
            raise RuntimeError('opcode %02X at %04X' % (op, pc))
        mode, c, pen = INFO[op]
        if pen:
            if mode == 'indy':
                z = m[pc + 1]
                b = m[z] | m[(z + 1) & 255] << 8
                if (b & 0xFF) + self.y > 255: c += 1
            else:
                b = m[pc + 1]
                if b + (self.x if mode == 'absx' else self.y) > 255: c += 1
        self.pc = (pc + 1) & 0xFFFF
        f()
        if mode == 'rel' and self.pc != (pc + 2) & 0xFFFF:
            c += 1 + ((self.pc ^ (pc + 2)) >> 8 != 0)
        self.cyc += c
        self.cycles += 1


def install():
    """py65's module names for this stand-in when py65 is not installed"""
    try:
        import py65.devices.mpu6502
    except ImportError:
        import types
        for n in ('py65', 'py65.devices'):
            sys.modules[n] = types.ModuleType(n)
        sys.modules['py65.devices.mpu6502'] = sys.modules[__name__]
