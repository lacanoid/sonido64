"""The C128's own mode in the simulator (sim.py): the memory as its CPU sees it,
and a machine for a language's C128 build. C = machine(C64) (or a class of the
test's own from it); a program's SYS address: sys_address(prg)"""
import os
import sim

sim.K.update(SETBNK=0xFF68, INDFET=0xFF74, INDSTA=0xFF77)
ROMDIR = os.path.join(os.path.dirname(sim.ROMDIR), 'C128')


def roms():
    """$4000-$FFFF of the C128's ROMs (VICE's images), for programs that call BASIC 7's"""
    return b''.join(open(os.path.join(ROMDIR, n), 'rb').read() for n in ('basiclo-318018-04.bin', 'basichi-318019-04.bin', 'kernal-318020-05.bin'))


class View:
    """the C128's memory as its CPU sees it: the MMU's configuration ($FF00),
    bank 0 (ram, the sim's own) and bank 1, the ROMs a wrong opcode"""
    def __init__(self, ram):
        self.ram, self.bank1, self.cr = ram, bytearray(65536), 0
        self.rom = None                 # (roms())

    def ram_at(self, a):
        return self.bank1 if self.cr & 0x40 and a >= 0x400 else self.ram

    def __getitem__(self, a):
        cr = self.cr
        if a < 0x4000:
            return (self.bank1 if cr & 0x40 and a >= 0x400 else self.ram)[a]
        if a < 0xC000:
            if (cr >> 1 & 1 if a < 0x8000 else cr >> 2 & 3) != (1 if a < 0x8000 else 3):
                return self.rom[a - 0x4000] if self.rom else 2
        elif 0xD000 <= a < 0xE000 and not cr & 1:
            return 0x80 if a == 0xD600 else self.ram[a]         # (the VDC: ready)
        elif 0xFF00 <= a < 0xFF05:
            return cr if a == 0xFF00 else self.ram[a]
        elif not cr & 0x30:
            return self.rom[a - 0x4000] if self.rom else 2
        return self.ram_at(a)[a]

    def __setitem__(self, a, v):
        if a == 0xFF00:
            self.cr = v
        elif 0xFF00 < a < 0xFF05:       # (the presets, as BASIC has them)
            self.cr = (0x3F, 0x7F, 0x01, 0x41)[a - 0xFF01]
        elif 0xD000 <= a < 0xE000 and not self.cr & 1:
            self.ram[a] = v
        else:
            self.ram_at(a)[a] = v


class ToBank1:
    """a LOAD into bank 1 (SETBNK): read from bank 0, written there"""
    def __init__(self, v):
        self.v = v

    def __getitem__(self, a):
        return self.v.ram[a]

    def __setitem__(self, a, x):
        (self.v.bank1 if a >= 0x400 else self.v.ram)[a] = x


def machine(Base):
    """the class of a C128 (COLS=80 in the environment: started on 80 columns)"""
    sim.DONE = 0xFF80                   # ($FF00 is the MMU's)

    class C128(Base):
        bank = 0                        # SETBNK's, for LOAD

        def __init__(self, lines, *a, **k):
            Base.__init__(self, lines, *a, **k)
            self.mem = bytearray(self.mem)
            self.view = View(self.mem)
            self.mpu.memory = self.mpu.m = self.view
            self.keyd()
            self.mem[0x0D] = self.mem[0x0B]                 # COUNT
            self.mem[0xD7] = 0x80 if os.environ.get('COLS') == '80' else 0
            self.mem[0xD0], self.mem[0xC6] = 1, 1           # NDX (fkwait: a key is there)

        def keyd(self):
            Base.keyd(self)
            self.mem[0x034A] = self.mem[0x0277]
            self.mem[0xD0] = 1

        def trap(self, pc):
            assert pc == sim.DONE or not self.view.cr & 0xF0, 'the KERNAL called at %04X, its ROM out' % pc
            if pc in (0xFFC0, 0xFFD5, 0xFFD8) and self.mem[0xB7]:
                a = self.mem[0xBB] | self.mem[0xBC] << 8
                assert a + self.mem[0xB7] <= 0xC000, 'a name at %04X' % a
            self.mem[0xD0] = 1
            if pc in (sim.K['INDFET'], sim.K['INDSTA']):        # (X: the bank; 15, BASIC 7's own, as 0)
                m = self.mpu
                z = m.a if pc == sim.K['INDFET'] else self.mem[0x02B9]
                at, ram = (self.mem[z] | self.mem[z + 1] << 8) + m.y & 0xFFFF, (self.view.bank1 if m.x == 1 else self.mem)
                if pc == sim.K['INDSTA']:
                    ram[at] = m.a
                else:
                    m.a = ram[at]
                m.x = 0x7F
            if pc == sim.K['SETBNK']:
                self.bank = self.mpu.a
            if pc == 0xFFD5 and self.bank:
                mem, self.mem = self.mem, ToBank1(self.view)
                try:
                    return Base.trap(self, pc)
                finally:
                    self.mem = mem
            return Base.trap(self, pc)

        def interrupt(self, pc, p, vec):
            """as the 128's KERNAL passes one on: the configuration under A X Y, its ROMs in"""
            m = self.mpu
            for v in (pc >> 8, pc, p, m.a, m.x, m.y, self.view.cr):
                self.mem[0x100 + m.sp] = v & 255
                m.sp = (m.sp - 1) & 255
            self.view.cr = 0
            m.setp(m.getp() | 4)
            m.pc = self.mem[vec] | self.mem[vec + 1] << 8
    return C128


def sys_address(prg):
    i = prg.index(b'\x9E')              # (line 9, the guard, before it)
    return int(prg[i + 1:prg.index(b'\0', i)])
