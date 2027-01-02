#!/usr/bin/env python3
"""Run FORTRAN.R64 in a 6502 simulator with a fake C64 KERNAL and a fake
1541 (drive 8 only): typed lines in, screen text out. The disk is a dict
name -> (type 'P'/'S'/'U', bytes); PRG bytes include the load address."""
import os, sys
from py65.devices.mpu6502 import MPU


class Halt(Exception):
    pass


def petscii_to_text(b):
    if b == 13:
        return '\n'
    if b == 147:
        return '<CLR>'
    if 32 <= b < 127:
        return chr(b)
    return '{%d}' % b


K = dict(CHROUT=0xFFD2, CHRIN=0xFFCF, GETIN=0xFFE4, STOP=0xFFE1, PLOT=0xFFF0, SETLFS=0xFFBA,
         SETNAM=0xFFBD, LOAD=0xFFD5, SAVE=0xFFD8, OPEN=0xFFC0, CLOSE=0xFFC3, CHKIN=0xFFC6,
         CHKOUT=0xFFC9, CLRCHN=0xFFCC, CLALL=0xFFE7, READST=0xFFB7, CLSR=0xE544,
         LISTEN=0xFFB1, SECOND=0xFF93, UNLSN=0xFFAE,   # (a drive there: ST stays 0)
         BSOUT=0xF1CA)          # (0.80) CHROUT goes through IBSOUT ($0326), as the KERNAL's
DONE = 0xFF00


# (FORTRAN 0.26, REAL) the BASIC ROM, for programs that call its floating
# point: VICE's own images, read where they are (VICE_ROMS: another folder);
# None when they are not there
ROMDIR = os.environ.get('VICE_ROMS', '/Applications/vice-x86-64-sdl2-3.10/VICE.app/Contents/Resources/share/vice/C64')


def roms():
    try:
        return [open(os.path.join(ROMDIR, n), 'rb').read() for n in ('basic-901226-01.bin', 'kernal-901227-03.bin')]
    except OSError:
        return None


class IoRam(bytearray):
    """(FORTRAN 0.26) RAM, and the RAM under the I/O with all ROMs out ($01)"""
    def __init__(self, n):
        bytearray.__init__(self, n)
        self.under = bytearray(4096)
        bytearray.__setitem__(self, 1, 0x37)

    def __getitem__(self, a):
        if a.__class__ is int and 0xD000 <= a < 0xE000 and not bytearray.__getitem__(self, 1) & 3:
            return self.under[a - 0xD000]
        return bytearray.__getitem__(self, a)

    def __setitem__(self, a, v):
        if a.__class__ is int and 0xD000 <= a < 0xE000 and not bytearray.__getitem__(self, 1) & 3:
            self.under[a - 0xD000] = v
        else:
            bytearray.__setitem__(self, a, v)


class RomRam(IoRam):
    """RAM with the BASIC ROM over $A000-$BFFF as $01 says, and its last part
    ($E000-$E4FF); a slice is the RAM's, a write goes to the RAM"""
    def __getitem__(self, a):
        if a.__class__ is int and (0xA000 <= a < 0xC000 or 0xE000 <= a < 0xE500):
            p = bytearray.__getitem__(self, 1)
            if a >= 0xE000:
                if p & 2:
                    return self.kernal[a - 0xE000]
            elif p & 3 == 3:
                return self.basic[a - 0xA000]
        return IoRam.__getitem__(self, a)


class Disk:
    def __init__(self, files=None):
        self.files = files if files is not None else {}
        self.status = b'73,CBM DOS V2.6 1541,00,00'
        self.rel = {}

    def set(self, code, text, a=0):
        self.status = b'%02d,%s,%02d,00' % (code, text, a)


class C64:
    def __init__(self, lines, keys=(), disk=None, args=None, max_steps=80_000_000, plot_marks=False, rom=None):
        self.mpu = MPU()
        m = RomRam(65536) if rom else IoRam(65536)
        if rom:                                # (roms()) as BASIC leaves its zero page
            m.basic, m.kernal = rom
            m[0x73:0x90] = m.kernal[0x3A2:0x3BF]   # CHRGET, RNDX
        self.mpu.memory = m
        self.mpu.m = m                         # (the stand-in's name for it)
        self.plot_marks = plot_marks           # (COBOL 0.20) {@row,col} in the output at each PLOT,
        self.row = self.col = 0                #  {R} and {r} where reverse goes on and off
        self.rvs = 0
        self.mem = self.mpu.memory
        self.io_speeds = set()                 # $D031 seen at each CHRIN/CHROUT on a file
        self.scr_speeds = []                   # ... and at each CHROUT to the screen (with the byte)
        self.mem[0xD031] = 0xFF                # (no U64: as VICE and a C64 read it)
        for a in K.values():
            self.mem[a] = 0x60
        self.lines = [l if isinstance(l, tuple) else ((), l) for l in lines]   # (0.80) (keys, text):
        self.mem[0x0277] = 13                  #  keys edwait takes before the line's RETURN (KEYD)
        self.keyd()
        self.cur = None
        self.keys = list(keys)
        self.out = []
        self.disk = disk if isinstance(disk, Disk) else Disk(disk)
        self.name, self.lfn, self.dev, self.sa = b'', 0, 8, 0
        self.files = {}
        self.inp = self.outp = None
        self.st = 0
        self.max_steps = max_steps
        self.steps = 0
        self.mem[3:7] = bytes((0xAA, 0xB1, 0x91, 0xB3))     # (BASIC's own there, not 0: a compiler's pointer unset)
        self.mem[0xBA] = 8                     # FA: loaded from drive 8
        if args is None:
            self.mem[0x0200] = 0x8A            # the RUN token: started from BASIC
        else:
            cmd = b'FORTRAN.R64'
            line = cmd + b' ' + args.encode('latin-1')
            for i, b in enumerate(line + b'\0'):
                self.mem[0x0200 + i] = b
            self.mem[0x0B] = len(cmd)          # COUNT

    def keyd(self):
        """(0.80) KEYD as edwait sees it: the next line's next key, else RETURN"""
        ks = self.lines[0][0] if self.lines else ()
        self.mem[0x0277] = ks[0] if ks else 13

    def load_prg(self, data):
        addr = data[0] | data[1] << 8
        for i, b in enumerate(data[2:]):
            self.mem[addr + i] = b

    def rts(self):
        m = self.mpu
        m.sp = (m.sp + 1) & 0xFF
        lo = self.mem[0x100 + m.sp]
        m.sp = (m.sp + 1) & 0xFF
        hi = self.mem[0x100 + m.sp]
        m.pc = ((hi << 8) | lo) + 1

    def flags(self, c=None, z=None):
        m = self.mpu
        if c is not None:
            m.p = (m.p | m.CARRY) if c else (m.p & ~m.CARRY)
        if z is not None:
            m.p = (m.p | m.ZERO) if z else (m.p & ~m.ZERO)

    def dir_stream(self, only=None):
        d = bytearray([1, 8])
        def line(n, text):
            d.extend([1, 1, n & 255, n >> 8]); d.extend(text); d.append(0)
        line(0, b'\x12"TEST DISK       " 00 2A')
        for nm, (t, data) in self.disk.files.items():
            if only is not None and nm != only: continue
            ty = {'P': b'PRG', 'S': b'SEQ', 'U': b'USR'}[t]
            line((len(data) + 253) // 254, b'   "' + nm + b'"' + b' ' * (17 - len(nm)) + ty)
        line(600, b'BLOCKS FREE.')
        d.extend([0, 0])
        return d

    def do_open(self):
        f = {'dev': self.dev, 'sa': self.sa, 'data': bytearray(), 'pos': 0, 'write': False}
        self.files[self.lfn] = f
        if self.dev != 8:
            f['absent'] = True
            return
        d = self.disk
        if self.sa == 15:
            f['cmd'] = True
            self.dos(self.name)
            return
        if self.name == b'$' or self.name[:2] == b'$:':
            f['data'] = self.dir_stream(self.name[2:] or None)
            d.set(0, b'OK')
            return
        parts = self.name.split(b',')
        nm = parts[0].split(b':')[-1]
        typ = parts[1].decode() if len(parts) > 1 else None
        if typ == 'L' or (typ is None and nm in d.files and d.files[nm][0] == 'L'):
            if nm not in d.files:      # a relative file: ('L', its records' bytes), its length in d.rel
                d.files[nm] = ('L', bytearray()); d.rel[nm] = parts[2][0]
            f.update(rel=d.rel[nm], nm=nm, rec=0, put=bytearray())
            d.set(0, b'OK')
            return
        mode = parts[2].decode() if len(parts) > 2 else 'R'
        if mode == 'W':
            if self.name[:1] == b'@':          # (COBOL 0.20's test) save with replace: the old one goes
                d.files.pop(nm, None)
            if nm in d.files:
                d.set(63, b'FILE EXISTS'); f['bad'] = True; return
            f['write'], f['nm'], f['typ'] = True, nm, typ or 'S'
            d.set(0, b'OK')
            return
        if nm == b'COBOL.LIB' and nm not in d.files and not getattr(d, 'nolib', False):      # (its disk: always in the drive)
            f['data'] = bytearray(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cobol', 'cobol.lib'), 'rb').read())
            d.set(0, b'OK')
            return
        if nm == b'FORTRAN.LIB' and nm not in d.files and not getattr(d, 'nolib', False):
            f['data'] = bytearray(open(getattr(d, 'fortlib', None) or os.path.join(os.path.dirname(os.path.abspath(__file__)), 'fortran.lib'), 'rb').read())
            d.set(0, b'OK')
            return
        if nm not in d.files:
            d.set(62, b'FILE NOT FOUND'); f['bad'] = True; return
        t, data = d.files[nm]
        if (typ and typ != t) or (typ is None and t == 'U'):
            d.set(64, b'FILE TYPE MISMATCH'); f['bad'] = True; return
        f['data'] = bytearray(data)
        d.set(0, b'OK')

    def rel_pos(self, cmd):
        """P: a record of a relative file (50 past the end, as the drive says)"""
        for f in self.files.values():
            if f['sa'] == cmd[1] - 96 and 'rel' in f:
                f['rec'], f['data'], f['pos'] = max(cmd[2] + cmd[3] * 256, 1) - 1, bytearray(), 0
                all_ = self.disk.files[f['nm']][1]
                p = f['rec'] * f['rel']
                if p >= len(all_): self.disk.set(50, b'RECORD NOT PRESENT'); f['pos'] = 1; return
                f['data'] = bytearray(all_[p:p + f['rel']].rstrip(b'\0') or b'\0')
                self.disk.set(0, b'OK')
                return
        self.disk.set(70, b'NO CHANNEL')

    def rel_put(self, f):
        """what one CHKOUT .. CLRCHN wrote: the record, the ones before it made"""
        b, f['put'], n = bytes(f['put']), bytearray(), f['rel']
        all_ = self.disk.files[f['nm']][1]
        while len(all_) <= f['rec'] * n: all_ += b'\xff' + bytes(n - 1)
        while len(all_) % 254 >= n or len(all_) < n: all_ += b'\xff' + bytes(n - 1)     # (about a block's worth)
        all_[f['rec'] * n:(f['rec'] + 1) * n] = b[:n].ljust(n, b'\0')
        self.disk.set(*((51, b'OVERFLOW IN RECORD') if len(b) > n else (0, b'OK')))

    def dos(self, nm):
        """a command to the drive: S (scratch, names by commas), R (rename)"""
        d = self.disk
        if nm[:2] == b'S:' or nm[:3] == b'S0:':
            n = sum(1 for t in nm.split(b':', 1)[1].split(b',') if d.files.pop(t, None))
            d.set(1, b'FILES SCRATCHED', n)
        elif nm[:2] == b'R:' or nm[:3] == b'R0:':
            new, old = nm.split(b':', 1)[1].split(b'=')
            if old not in d.files: d.set(62, b'FILE NOT FOUND')
            elif new in d.files: d.set(63, b'FILE EXISTS')
            else: d.files[new] = d.files.pop(old); d.set(0, b'OK')
        elif nm:
            d.set(31, b'SYNTAX ERROR')

    def chrin_file(self, f):
        if f.get('cmd'):
            if not f['data']:
                f['data'] = bytearray(self.disk.status + b'\r')
                self.disk.set(0, b'OK')
            b = f['data'].pop(0)
            self.st = 0x40 if not f['data'] else 0
            return b
        if f.get('bad') or f.get('dead') or f['pos'] >= len(f['data']):
            self.st = 0x42
            return 13
        b = f['data'][f['pos']]
        f['pos'] += 1
        self.st = 0x40 if f['pos'] >= len(f['data']) else 0
        return b

    def zpname(self):
        self.lfn, self.dev, self.sa = self.mem[0xB8], self.mem[0xBA], self.mem[0xB9]
        a = self.mem[0xBB] | self.mem[0xBC] << 8
        self.name = bytes(self.mem[a:a + self.mem[0xB7]])

    def trap(self, pc):
        m = self.mpu
        if pc == K['CHROUT']:
            v = self.mem[0x326] | self.mem[0x327] << 8
            if v != K['BSOUT']:
                m.pc = v                # hooked: JMP (IBSOUT)
                return
        elif pc == K['BSOUT']:
            pc = K['CHROUT']
        if pc == K['CHROUT']:
            if self.outp is not None:
                self.io_speeds.add(self.mem[0xD031])   # (0.19) a U64's turbo register while on the drive
                f = self.files[self.outp]
                if 'rel' in f:
                    f['put'].append(m.a)
                elif f['write'] and not f.get('bad') and not f.get('dead'):
                    f['data'].append(m.a)
                elif f.get('cmd'):              # (COBOL 0.20, .DBF) a command through the open channel
                    if m.a == 13 and f.get('cmdbuf', b'')[:1] != b'P':
                        self.dos(bytes(f.setdefault('cmdbuf', bytearray()))); f['cmdbuf'] = bytearray()
                    else:
                        f.setdefault('cmdbuf', bytearray()).append(m.a)
            else:
                if self.plot_marks and bool(self.mem[0xC7]) != self.rvs:
                    self.rvs = bool(self.mem[0xC7])
                    self.out.extend(b'{R}' if self.rvs else b'{r}')
                self.out.append(m.a)
                self.scr_speeds.append((self.mem[0xD031], m.a))
            self.flags(c=False)
        elif pc == K['CHRIN']:
            if self.inp is not None:
                self.io_speeds.add(self.mem[0xD031])
                m.a = self.chrin_file(self.files[self.inp])
            else:
                if self.cur is None:
                    if not self.lines:
                        raise Halt('input exhausted')
                    ln = self.lines.pop(0)[1]
                    self.keyd()
                    self.cur = list(ln.encode('latin-1')) + [13]
                    self.out.extend(self.cur[:-1])     # the screen editor's echo; not the CR (the KERNAL
                                                       # leaves it to the program when input is the keyboard)
                m.a = self.cur.pop(0)
                if not self.cur:
                    self.cur = None
        elif pc == K['PLOT']:
            if m.p & m.CARRY:
                m.x, m.y = self.row, self.col
            else:
                self.row, self.col = m.x, m.y
                if self.plot_marks:
                    self.out.extend(b'{@%d,%d}' % (m.x, m.y))
        elif pc == K['GETIN']:      # as the KERNAL's: from the input channel when one is set
            if self.inp is not None:
                m.a = self.chrin_file(self.files[self.inp])
            elif self.lines and self.lines[0][0]:
                ks, ln = self.lines[0]
                m.a, self.lines[0] = ks[0], (ks[1:], ln)
                self.keyd()
            else:
                m.a = self.keys.pop(0) if self.keys else 0
        elif pc == K['STOP']:
            m.a = 0xFF
            self.flags(z=False)
        elif pc == K['SETLFS']:         # (0.80) kept where the KERNAL keeps them: LA SA FA
            self.mem[0xB8], self.mem[0xBA], self.mem[0xB9] = m.a, m.x, m.y
        elif pc == K['SETNAM']:         # FNLEN FNADR (fstub.inc stores them itself)
            self.mem[0xB7], self.mem[0xBB], self.mem[0xBC] = m.a, m.x, m.y
        elif pc == K['OPEN']:
            self.zpname()
            self.do_open()
            self.flags(c=False)
        elif pc == K['CHKIN']:
            f = self.files.get(m.x)
            if f is None or f.get('absent'):
                self.st = 0x80
                m.a = 5
                self.flags(c=True)
            else:
                self.inp = m.x
                self.flags(c=False)
        elif pc == K['CHKOUT']:
            f = self.files.get(m.x)
            if f is None or f.get('absent'):
                self.flags(c=True)
            else:
                self.outp = m.x
                self.flags(c=False)
        elif pc == K['CLRCHN']:
            f = self.files.get(self.outp)
            if f and f.get('put'): self.rel_put(f)
            if f and f.get('cmdbuf', b'')[:1] == b'P':
                c, f['cmdbuf'] = f['cmdbuf'], bytearray()
                for k in (1, 2):                    # the 1541: a RETURN in the last two bytes ends it
                    if c[-k] == 13: c = c[:-k]; break
                self.rel_pos(c + bytes(5))
            self.inp = self.outp = None
        elif pc == K['CLOSE']:
            f = self.files.pop(m.a, None)
            if f and f['write'] and not f.get('bad') and not f.get('dead'):
                self.disk.files[f['nm']] = (f['typ'], bytes(f['data']))
            if f and f.get('cmd'):
                # a real drive: closing the command channel closes every other file
                for g in self.files.values():
                    if g['dev'] == f['dev'] and not g.get('dead'):
                        if g['write'] and not g.get('bad'):
                            self.disk.files[g['nm']] = (g['typ'], bytes(g['data']))
                        g['dead'] = True
            if self.inp == m.a:
                self.inp = None
            if self.outp == m.a:
                self.outp = None
        elif pc == K['CLALL']:
            self.files = {}
            self.inp = self.outp = None
        elif pc == K['READST']:
            m.a = self.st
            self.flags(z=(self.st == 0))
        elif pc == K['SAVE']:
            self.zpname()
            zp = m.a
            start = self.mem[zp] | self.mem[zp + 1] << 8
            end = m.x | m.y << 8
            if self.dev != 8:
                self.flags(c=True); m.a = 5
            elif self.name in self.disk.files:
                self.disk.set(63, b'FILE EXISTS'); self.flags(c=False)
            else:
                self.disk.files[self.name] = ('P', bytes([start & 255, start >> 8]) + bytes(self.mem[start:end]))
                self.disk.set(0, b'OK')
                self.flags(c=False)
        elif pc == K['LOAD']:
            self.zpname()
            e = self.disk.files.get(self.name)
            if e is None:
                self.disk.set(62, b'FILE NOT FOUND')
                m.a = 4
                self.flags(c=True)
            else:
                f = e[1]
                addr = (m.x | m.y << 8) if self.sa == 0 else (f[0] | f[1] << 8)
                for i, b in enumerate(f[2:]):
                    self.mem[addr + i] = b
                end = addr + len(f) - 2
                m.x, m.y = end & 255, end >> 8
                self.flags(c=False)
        elif pc == K['CLSR']:
            self.out.append(147)
        elif pc == DONE:
            raise Halt('returned')
        self.rts()

    def run(self, start):
        m = self.mpu
        m.pc = start
        m.sp = 0xF5
        ret = DONE - 1                         # the SYS's caller: back to "BASIC"
        self.mem[0x1F7], self.mem[0x1F6] = ret >> 8, ret & 255
        traps = set(K.values()) | {DONE}
        if not (self.mem[0x326] | self.mem[0x327]):
            self.mem[0x326], self.mem[0x327] = K['BSOUT'] & 255, K['BSOUT'] >> 8
        cyc = 0
        self.halt = None
        try:
            while self.steps < self.max_steps:
                pc = m.pc
                if pc in traps:
                    self.st = self.mem[0x90]    # (0.80) ST as the KERNAL keeps it: fstub.inc reads and clears it
                    self.trap(pc)
                    self.mem[0x90] = self.st
                    continue
                c0 = m.processorCycles
                m.step()
                self.steps += 1
                cyc += m.processorCycles - c0
                if cyc >= 19656:               # a PAL jiffy
                    cyc -= 19656
                    self.mem[0xA2] = (self.mem[0xA2] + 1) & 255
                    if self.mem[0xA2] == 0:
                        self.mem[0xA1] = (self.mem[0xA1] + 1) & 255
            raise Halt('step limit')
        except Halt as h:
            self.halt = str(h)
        self.sp_end = m.sp
        return ''.join(petscii_to_text(b) for b in self.out)


def sys_address(prg):
    """The address in the BASIC line 10 SYS."""
    j = prg.index(b'\0', 7)
    assert prg[6] == 0x9E
    return int(prg[7:j])


def session(lines, keys=(), disk=None, prg='fortran.r64', args=None, **kw):
    c = C64(lines, keys, disk, args, **kw)
    data = open(prg, 'rb').read() if isinstance(prg, str) else prg
    c.load_prg(data)
    text = c.run(sys_address(data))
    return text, c


if __name__ == '__main__':
    src = open(sys.argv[1]).read().upper().split('\n')
    text, c = session(src + ['RUN'])
    print(text)
    print('[halt: %s, %d instructions]' % (c.halt, c.steps))
