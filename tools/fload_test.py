#!/usr/bin/env python3
"""fload_test.py - xdos64's LOAD from the Ultimate's own drive, past the bus
(docs/FASTDISK.md), on the host: the core as built (build/xdos64.prg, .lbl,
.map) in a small C64 (tools/sim6502.py with the ROMs' switching) with a
pretend Ultimate, its target 5 as the firmware's softiec_target.cc has it,
and a pretend bus LOAD. Not shown: speed, DMA, anything of the real machine.

    python3 tools/fload_test.py [PRG LBL MAP]
"""
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sim6502 import CPU
B = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'build')
PRG, LBL, MAP = sys.argv[1:4] if len(sys.argv) > 3 else [f'{B}/xdos64.{e}' for e in ('prg', 'lbl', 'map')]
prg = open(PRG, 'rb').read()[2:]
L = {n: int(a, 16) for a, n in re.findall(r'^al ([0-9A-F]+) \.(\S+)', open(LBL).read(), re.M)}
INC = ''.join(open(os.path.join(os.path.dirname(B), 'common', f)).read()     # (constants are not in the .lbl)
              for f in ('ultapi.inc', 'home.inc', 'keep.inc', 'sys.inc'))
def equ(name):
    v = re.search(rf'^{name}\s*=\s*([^;\n]+)', INC, re.M)[1].replace('$', '0x')
    if v.strip()[0] == "'": return ord(v.strip()[1])
    return eval(re.sub(r'\b[A-Za-z_]\w*', lambda m: str(equ(m[0])), v))
for nm in 'rxc_ok AS_BUF KEEP_TINY KT_BUS HM_MARK HM_DRV HM_LEN HM_PATH HM_SET k_shdev k_shlen k_shname'.split():
    L[nm] = equ(nm)
SEG = {m[0]: (int(m[1], 16), int(m[2], 16)) for m in
       re.findall(r'^(\w+) +([0-9A-F]{6}) +[0-9A-F]{6} +([0-9A-F]{6}) +[0-9A-F]{5}', open(MAP).read(), re.M)}

class Mem:
    """64 KB, the KERNAL's ROM and the I/O over it, by $01"""
    def __init__(s, c):
        s.c, s.r, s.k, s.io = c, bytearray(65536), bytearray(0x2000), bytearray(0x1000)
        s.r[1] = 0x37
    def __len__(s): return 65536
    def __getitem__(s, a):
        if isinstance(a, slice): return s.r[a]
        p = s.r[1]
        if a >= 0xE000 and p & 2: return s.k[a - 0xE000]
        if 0xD000 <= a < 0xE000 and p & 3: return s.c.iord(a)
        return s.r[a]
    def __setitem__(s, a, v):
        if isinstance(a, slice): s.r[a] = v
        elif 0xD000 <= a < 0xE000 and s.r[1] & 3: s.c.iowr(a, v)
        else: s.r[a] = v

class C64(CPU):
    def __init__(s, files={}, iec=10, uci=True, dead=False, busy=False, off=False):
        super().__init__()
        s.m = Mem(s); s.files, s.iec, s.uci, s.dead, s.off = files, iec, uci, dead, off
        s.state = 0x30 if busy else 0
        s.cmd, s.dq, s.sq, s.log, s.bus, s.out = bytearray(), b'', b'', [], [], ''
        s.chan = None; s.ras = 0; s.busres = None
        m = s.m
        for n, src in (('XLOAD', 0), ('XSTUB', 0), ('ULTLIB', 0), ('NUCHEAD', 0), ('LAUNCH', 0)):
            a = L[f'__{n}_LOAD__'] - 0x801
            m.r[L[f'__{n}_RUN__']:L[f'__{n}_RUN__'] + SEG[n][1]] = prg[a:a + SEG[n][1]]
        # the KERNAL: LOAD, CHROUT; the vectors RESTOR leaves
        m.k[0x1FD5:0x1FDC] = bytes([0x86, 0xC3, 0x84, 0xC4, 0x6C, 0x30, 0x03])
        for i, v in enumerate((0xF34A, 0xF291, 0xF20E, 0xF250, 0xF333, 0xF157, 0xF1CA, 0xF6ED,
                               0xF13E, 0xF32F, 0xFE66, 0xF4A5, 0xF5ED)):
            m.r[0x31A + 2 * i:0x31C + 2 * i] = v.to_bytes(2, 'little')
        m.k[0x14A5] = 0x02; m.k[0x1FD2] = 0x12          # (traps: below)
        s.ops[0x02] = s.busload; s.ops[0x12] = s.chrout
        m.r[L['tg_ok']] = 1; m.r[L['rxc_ok']] = 0
        m.r[0x99], m.r[0x9A] = 0, 3
        m.r[1] = 0x35; s.call(L['tb_in']); m.r[1] = 0x37
    def iord(s, a):
        if a == 0xD011: s.ras += 1; return 0x80 if s.ras & 16 else 0
        if not s.uci or not 0xDF1B <= a <= 0xDF1F: return s.m.io[a - 0xD000] if a == 0xD031 else 0xFF
        if a == 0xDF1B: return s.iec
        if a == 0xDF1C: return s.state | (0x80 if s.dq else 0) | (0x40 if s.sq else 0)
        if a == 0xDF1D: return 0xC9
        q = s.dq if a == 0xDF1E else s.sq
        v = q[0] if q else 0
        if a == 0xDF1E: s.dq = q[1:]
        else: s.sq = q[1:]
        return v
    def iowr(s, a, v):
        if a == 0xDF1D: s.cmd.append(v)
        elif a == 0xDF1C:
            if v & 4: s.state, s.cmd, s.dq, s.sq = 0, bytearray(), b'', b''; s.log.append('abort')
            if v & 2 and s.state == 0x20: s.state, s.dq, s.sq = 0, b'', b''
            if v & 1: s.push_cmd()
        else: s.m.io[a - 0xD000] = v
    def push_cmd(s):
        c, s.cmd = bytes(s.cmd), bytearray(); s.log.append(c[1])
        if s.dead: s.state = 0x10; return
        s.state = 0x20; s.dq, s.sq = b'', b''
        assert c[0] == 5, c
        if s.off: s.sq = b'\5'; return
        if c[1] == 0x10:
            n = c[8:].decode('latin1'); f = s.files.get(n)
            if f is None: s.sq = b'\1'; return
            s.chan = f[2:]; h = (f + b'\0\0')[:2]; s.dq, s.sq = h, b'\0'
            s.at = int.from_bytes(h if c[2] else c[4:6], 'little')
        elif c[1] == 0x11:
            assert s.chan is not None and c[3] == 0
            for i, b in enumerate(s.chan): s.m[s.at + i] = b
            e = s.at + len(s.chan); s.chan = None; s.sq = b'\0' + e.to_bytes(2, 'little')
        elif c[1] == 0x14: assert c[2] == 0; s.chan = None
    def busload(s):                     # the ROM's LOAD
        m = s.m; n = bytes(m.r[(m.r[0xBB] | m.r[0xBC] << 8) + i] for i in range(m.r[0xB7])).decode('latin1')
        s.bus.append((n, m.r[0xBA], m.r[0xB9], s.a, m.r[0xC3] | m.r[0xC4] << 8, m[0xD031]))
        r = s.busres(n) if s.busres else 0x1234
        if isinstance(r, tuple): s.a, s.c = r[0], 1
        else: m.r[0xAE], m.r[0xAF] = r & 255, r >> 8; s.x, s.y, s.c, s.a = r & 255, r >> 8, 0, 0x99
        s.pc = s.pull16() + 1
    def chrout(s): s.out += chr(s.a); s.pc = s.pull16() + 1
    def load_(s, name, dev=10, sa=0, at=0x801, verify=0, where=0x200, msg=0, entry=0xFFD5):
        m = s.m; m.r[where:where + len(name)] = name.encode('latin1')
        m.r[0xB7], m.r[0xB9], m.r[0xBA], m.r[0xBB], m.r[0xBC] = len(name), sa, dev, where & 255, where >> 8
        m.r[0x9D] = msg; m.r[0xFB], m.r[0xFC] = 0x5A, 0xA5; m.io[0x31] = 15
        s.name = (where, name); s.a, s.x, s.y, s.i, s.sp = verify, at & 255, at >> 8, 0, 0xF0
        s.call(entry)
        assert s.sp == 0xF0 and m.r[1] == 0x37 and s.i == 0, 'the stack, $01 or the interrupts'
        assert m.r[0xFB] == 0x5A and m.r[0xFC] == 0xA5, '$FB-$FC'
        assert entry != 0xFFD5 or m.io[0x31] == 15, 'the speed not put back'
        return s

DATA = bytes(i * 7 + (i >> 8) & 255 for i in range(5000))
F = {'P': b'\x01\x08' + DATA, 'C': b'\x00\xc0' + DATA[:100], 'CORE': b'\x00\xce' + DATA[:200],
     'EMPTY': b'', 'TWO': b'\x01\x08', '//RUN64/APPS/:X': b'\x01\x08' + DATA[:300], 'STACK': b'\x00\x01abc'}
bad = n = 0
def ok(what, c):
    global bad, n
    n += 1
    if not c: bad += 1; print('FAILED:', what)
def direct(what, c, at, data):
    e = at + len(data)
    ok(what, c.c == 0 and not c.bus and c.m.r[at:e] == data and c.x | c.y << 8 == e
       and c.m.r[0xAE] | c.m.r[0xAF] << 8 == e and c.m.r[0x90] == 0x40)
def bus(what, c, **k):
    w, nm = c.name; dev, sa, v, at = (k.get(x, d) for x, d in (('dev', 10), ('sa', 0), ('verify', 0), ('at', 0x801)))
    ok(what, c.bus == [(nm, dev, sa, v, at, 0)] and c.c == 0 and c.x | c.y << 8 == 0x1234
       and c.m.r[w:w + len(nm)] == nm.encode('latin1'))

direct('to the address given', C64(F).load_('P'), 0x801, DATA)
direct('to another address', C64(F).load_('P', at=0x4000), 0x4000, DATA)
direct('to its own (,8,1)', C64(F).load_('C', sa=1, at=0x801), 0xC000, DATA[:100])
direct('a path', C64(F).load_('//RUN64/APPS/:X'), 0x801, DATA[:300])
direct("a name an assign made (the exchange area's)", C64(F).load_('//RUN64/APPS/:X', where=L['AS_BUF']), 0x801, DATA[:300])
c = C64(F).load_('NONE'); ok('not there: error 4, no bus', c.c == 1 and c.a == 4 and not c.bus)
c = C64(F).load_('P', msg=0x80); ok('typed in BASIC: LOADING', c.out == '\rLOADING' and not c.bus)
bus('another drive', C64(F).load_('P', dev=8), dev=8)
bus('VERIFY', C64(F).load_('P', verify=1), verify=1)
bus('no interface', C64(F, uci=False).load_('P'))
bus('the interface in use', C64(F, busy=True).load_('P'))
bus("the drive's interface off", C64(F, off=True).load_('P'))
c = C64(F, dead=True).load_('P'); bus('no answer', c); ok('and aborted', 'abort' in c.log)
bus('no name', C64(F).load_(''))
bus('a long name', C64(F).load_('A' * 130))
for nm in ('CORE', 'STACK'):
    c = C64(F).load_(nm, sa=1); bus(nm + ': over the bus', c, sa=1); ok(nm + ': closed first', c.log == [0x10, 0x14])
bus('an empty file, where asked', C64(F).load_('EMPTY'))
bus('an address alone', C64(F).load_('TWO', sa=1), sa=1)
c = C64(F); c.m.r[L['KEEP_TINY']] = L['KT_BUS']; bus('switched off', c.load_('P'))
c = C64(F).load_('P').load_('C', at=0x3000); direct('twice', c, 0x3000, DATA[:100])
c = C64(F).load_('P', dev=8)
m = c.m.r; m[1] = 0x35; c.call(L['tb_in']); m[1] = 0x37; c.bus = []
bus('hooked once only', c.load_('P', dev=8), dev=8)

# the launcher's LOAD (xl_load), no REU
XL = L['xl_load']
c = C64(F).load_('P', entry=XL); direct("the launcher's", c, 0x801, DATA)
c = C64(F).load_('P', dev=8, entry=XL); ok("the launcher's, over the bus", c.c == 0 and c.x | c.y << 8 == 0x1234 and len(c.bus) == 1)
c = C64(F).load_('NONE', entry=XL); ok("the launcher's: not there", c.c == 1 and c.a == 4)
for e in (0, 4, 5, 9):
    c = C64(F); c.busres = lambda n: (e,); c.load_('P', dev=8, entry=XL)
    ok(f"the launcher's: error {e}", c.c == 1 and c.a == e and len(c.bus) == 1)
if 'sh_path' in L:                      # a language from home's APPS/LANGS
    for dev in (8, 10):
        c = C64({'//RUN64/APPS/LANGS/:APL.R64': F['P']}); m = c.m.r
        m[L['HM_MARK']], m[L['HM_DRV']], m[L['k_shdev']], m[L['HM_LEN']], m[L['k_shlen']] = L['HM_SET'], dev, dev, 6, 7
        m[L['HM_PATH']:L['HM_PATH'] + 6] = b'RUN64/'
        c.busres = lambda n: 0x1234 if 'LANGS' in n else (4,)
        c.load_('APL.R64', dev=dev, where=L['k_shname'], entry=XL)
        ok(f'a shell from APPS/LANGS, drive {dev}', c.c == 0 and (len(c.bus) == 2 if dev == 8 else not c.bus and m[0x801:0x801 + 5000] == DATA))
print(f'fload_test: {n} checks, {bad} failed')
sys.exit(bad > 0)
