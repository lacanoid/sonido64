#!/usr/bin/env python3
"""A small 6502 simulator (the documented opcodes, no decimal mode), for
tests of 6502 code on the host (tools/regex_test.py). 64 KB of RAM, no
ROMs, no I/O.

    cpu = CPU(); cpu.load(addr, bytes); cpu.call(addr)  # until its RTS
"""

class CPU:
    def __init__(self):
        self.m = bytearray(65536)
        self.a = self.x = self.y = 0
        self.sp = 0xFF
        self.pc = 0
        self.n = self.v = self.d = self.i = self.z = self.c = 0
        self.cycles = 0
        self.ops = {}
        self._build()

    def load(self, addr, data):
        self.m[addr:addr + len(data)] = data

    def call(self, addr, max_ops=200_000_000):
        """JSR addr: run until it returns (to a sentinel on the stack)."""
        self.push16(0xFFFF - 1)         # RTS goes to $FFFF
        self.pc = addr
        ops = self.ops
        for _ in range(max_ops):
            if self.pc == 0xFFFF:
                return
            op = self.m[self.pc]
            f = ops.get(op)
            if f is None:
                raise RuntimeError(f'opcode {op:02X} at {self.pc:04X}')
            self.pc = (self.pc + 1) & 0xFFFF
            f()
            self.cycles += 1
        raise RuntimeError('too many instructions')

    # memory and the stack
    def rd(self, a): return self.m[a & 0xFFFF]
    def wr(self, a, v): self.m[a & 0xFFFF] = v & 0xFF
    def rd16(self, a): return self.rd(a) | self.rd(a + 1) << 8
    def push(self, v):
        self.m[0x100 + self.sp] = v & 0xFF; self.sp = (self.sp - 1) & 0xFF
    def pull(self):
        self.sp = (self.sp + 1) & 0xFF; return self.m[0x100 + self.sp]
    def push16(self, v): self.push(v >> 8); self.push(v)
    def pull16(self): lo = self.pull(); return lo | self.pull() << 8
    def fetch(self):
        v = self.m[self.pc]; self.pc = (self.pc + 1) & 0xFFFF; return v
    def fetch16(self):
        v = self.rd16(self.pc); self.pc = (self.pc + 2) & 0xFFFF; return v
    def nz(self, v):
        v &= 0xFF; self.n = v >> 7; self.z = int(v == 0); return v
    def getp(self):
        return (self.n << 7 | self.v << 6 | 0x30 | self.d << 3 | self.i << 2
                | self.z << 1 | self.c)
    def setp(self, p):
        self.n = p >> 7 & 1; self.v = p >> 6 & 1; self.d = p >> 3 & 1
        self.i = p >> 2 & 1; self.z = p >> 1 & 1; self.c = p & 1

    # addressing modes: each gives an address
    def a_imm(self): a = self.pc; self.pc = (self.pc + 1) & 0xFFFF; return a
    def a_zp(self): return self.fetch()
    def a_zpx(self): return (self.fetch() + self.x) & 0xFF
    def a_zpy(self): return (self.fetch() + self.y) & 0xFF
    def a_abs(self): return self.fetch16()
    def a_abx(self): return (self.fetch16() + self.x) & 0xFFFF
    def a_aby(self): return (self.fetch16() + self.y) & 0xFFFF
    def a_izx(self):
        z = (self.fetch() + self.x) & 0xFF
        return self.m[z] | self.m[(z + 1) & 0xFF] << 8
    def a_izy(self):
        z = self.fetch()
        return ((self.m[z] | self.m[(z + 1) & 0xFF] << 8) + self.y) & 0xFFFF

    def _build(self):
        modes = {'imm': self.a_imm, 'zp': self.a_zp, 'zpx': self.a_zpx,
                 'zpy': self.a_zpy, 'abs': self.a_abs, 'abx': self.a_abx,
                 'aby': self.a_aby, 'izx': self.a_izx, 'izy': self.a_izy}
        def adc(v):
            if self.d: return adc_d(v)
            r = self.a + v + self.c
            self.v = int(((self.a ^ r) & (v ^ r) & 0x80) != 0)
            self.c = int(r > 0xFF); self.a = self.nz(r)
        def adc_d(v):          # decimal mode as the NMOS 6502's: Z from the binary sum
            z = (self.a + v + self.c) & 0xFF
            lo = (self.a & 15) + (v & 15) + self.c
            if lo > 9: lo = ((lo + 6) & 15) + 16
            r = (self.a & 0xF0) + (v & 0xF0) + lo
            self.nz(r); self.z = int(z == 0)
            self.v = int((~(self.a ^ v) & (self.a ^ r) & 0x80) != 0)
            if r >= 0xA0: r += 0x60
            self.c = int(r > 0xFF); self.a = r & 0xFF
        def sbc(v):
            if not self.d: return adc(v ^ 0xFF)
            a, c = self.a, self.c
            adc_b(v ^ 0xFF)    # the flags: the binary subtraction's
            lo = (a & 15) - (v & 15) + c - 1
            if lo < 0: lo = ((lo - 6) & 15) - 16
            r = (a & 0xF0) - (v & 0xF0) + lo
            if r < 0: r -= 0x60
            self.a = r & 0xFF
        def adc_b(v):
            r = self.a + v + self.c
            self.v = int(((self.a ^ r) & (v ^ r) & 0x80) != 0)
            self.c = int(r > 0xFF); self.nz(r)
        def cmp(r, v):
            self.c = int(r >= v); self.nz(r - v)
        def rmw(f):            # shifts and INC/DEC: on A or memory
            def acc(): self.a = f(self.a)
            def mem(mode):
                def g():
                    a = mode(); self.wr(a, f(self.rd(a)))
                return g
            return acc, mem
        def asl(v): self.c = v >> 7; return self.nz(v << 1)
        def lsr(v): self.c = v & 1; return self.nz(v >> 1)
        def rol(v): c = self.c; self.c = v >> 7; return self.nz(v << 1 | c)
        def ror(v): c = self.c; self.c = v & 1; return self.nz(v >> 1 | c << 7)
        def inc(v): return self.nz(v + 1)
        def dec(v): return self.nz(v - 1)
        ops = self.ops
        read_ops = {
            'ora': lambda v: setattr(self, 'a', self.nz(self.a | v)),
            'and': lambda v: setattr(self, 'a', self.nz(self.a & v)),
            'eor': lambda v: setattr(self, 'a', self.nz(self.a ^ v)),
            'adc': adc,
            'sbc': sbc,
            'cmp': lambda v: cmp(self.a, v),
            'lda': lambda v: setattr(self, 'a', self.nz(v)),
        }
        bases = {'ora': 0x00, 'and': 0x20, 'eor': 0x40, 'adc': 0x60,
                 'lda': 0xA0, 'cmp': 0xC0, 'sbc': 0xE0}
        offs = {'izx': 0x01, 'zp': 0x05, 'imm': 0x09, 'abs': 0x0D,
                'izy': 0x11, 'zpx': 0x15, 'aby': 0x19, 'abx': 0x1D}
        def reader(f, mode):
            return lambda: f(self.rd(mode()))
        for name, base in bases.items():
            for md, o in offs.items():
                ops[base + o] = reader(read_ops[name], modes[md])
        def store(reg, mode):
            def f(): self.wr(mode(), getattr(self, reg))
            return f
        for md, o in offs.items():
            if md != 'imm':
                ops[0x80 + o] = store('a', modes[md])
        for op, md in ((0x86, 'zp'), (0x96, 'zpy'), (0x8E, 'abs')):
            ops[op] = store('x', modes[md])
        for op, md in ((0x84, 'zp'), (0x94, 'zpx'), (0x8C, 'abs')):
            ops[op] = store('y', modes[md])
        def load(reg, mode):
            def f(): setattr(self, reg, self.nz(self.rd(mode())))
            return f
        for op, md in ((0xA2, 'imm'), (0xA6, 'zp'), (0xB6, 'zpy'),
                       (0xAE, 'abs'), (0xBE, 'aby')):
            ops[op] = load('x', modes[md])
        for op, md in ((0xA0, 'imm'), (0xA4, 'zp'), (0xB4, 'zpx'),
                       (0xAC, 'abs'), (0xBC, 'abx')):
            ops[op] = load('y', modes[md])
        def cmpr(reg, mode):
            return lambda: cmp(getattr(self, reg), self.rd(mode()))
        for op, md in ((0xE0, 'imm'), (0xE4, 'zp'), (0xEC, 'abs')):
            ops[op] = cmpr('x', modes[md])
        for op, md in ((0xC0, 'imm'), (0xC4, 'zp'), (0xCC, 'abs')):
            ops[op] = cmpr('y', modes[md])
        for f, base in ((asl, 0x00), (rol, 0x20), (lsr, 0x40), (ror, 0x60)):
            acc, mem = rmw(f)
            ops[base + 0x0A] = acc
            for md, o in (('zp', 0x06), ('abs', 0x0E), ('zpx', 0x16), ('abx', 0x1E)):
                ops[base + o] = mem(modes[md])
        for f, base in ((dec, 0xC0), (inc, 0xE0)):
            _, mem = rmw(f)
            for md, o in (('zp', 0x06), ('abs', 0x0E), ('zpx', 0x16), ('abx', 0x1E)):
                ops[base + o] = mem(modes[md])
        def bit(mode):
            def f():
                v = self.rd(mode()); self.n = v >> 7; self.v = v >> 6 & 1
                self.z = int(self.a & v == 0)
            return f
        ops[0x24] = bit(self.a_zp); ops[0x2C] = bit(self.a_abs)
        def branch(flag, val):
            def f():
                o = self.fetch()
                if getattr(self, flag) == val:
                    self.pc = (self.pc + o - (256 if o & 0x80 else 0)) & 0xFFFF
            return f
        for op, fl, v in ((0x10, 'n', 0), (0x30, 'n', 1), (0x50, 'v', 0),
                          (0x70, 'v', 1), (0x90, 'c', 0), (0xB0, 'c', 1),
                          (0xD0, 'z', 0), (0xF0, 'z', 1)):
            ops[op] = branch(fl, v)
        def jsr():
            t = self.fetch16(); self.push16((self.pc - 1) & 0xFFFF); self.pc = t
        def rts(): self.pc = (self.pull16() + 1) & 0xFFFF
        def rti(): self.setp(self.pull()); self.pc = self.pull16()
        def jmpi():
            a = self.fetch16()
            self.pc = self.rd(a) | self.rd((a & 0xFF00) | ((a + 1) & 0xFF)) << 8
        ops[0x20] = jsr; ops[0x60] = rts; ops[0x40] = rti
        ops[0x4C] = lambda: setattr(self, 'pc', self.fetch16())
        ops[0x6C] = jmpi
        ops[0x00] = lambda: (_ for _ in ()).throw(RuntimeError(f'BRK at {self.pc - 1:04X}'))
        simple = {
            0xEA: lambda: None,
            0x18: lambda: setattr(self, 'c', 0), 0x38: lambda: setattr(self, 'c', 1),
            0x58: lambda: setattr(self, 'i', 0), 0x78: lambda: setattr(self, 'i', 1),
            0xB8: lambda: setattr(self, 'v', 0), 0xD8: lambda: setattr(self, 'd', 0),
            0xF8: lambda: setattr(self, 'd', 1),
            0xAA: lambda: setattr(self, 'x', self.nz(self.a)),
            0xA8: lambda: setattr(self, 'y', self.nz(self.a)),
            0x8A: lambda: setattr(self, 'a', self.nz(self.x)),
            0x98: lambda: setattr(self, 'a', self.nz(self.y)),
            0xBA: lambda: setattr(self, 'x', self.nz(self.sp)),
            0x9A: lambda: setattr(self, 'sp', self.x),
            0xE8: lambda: setattr(self, 'x', self.nz(self.x + 1)),
            0xCA: lambda: setattr(self, 'x', self.nz(self.x - 1)),
            0xC8: lambda: setattr(self, 'y', self.nz(self.y + 1)),
            0x88: lambda: setattr(self, 'y', self.nz(self.y - 1)),
            0x48: lambda: self.push(self.a),
            0x68: lambda: setattr(self, 'a', self.nz(self.pull())),
            0x08: lambda: self.push(self.getp()),
            0x28: lambda: self.setp(self.pull()),
        }
        ops.update(simple)
