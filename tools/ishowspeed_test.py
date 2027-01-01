#!/usr/bin/env python3
"""ISHOWSPEED's Ultimate and network tests (cmds/ishowspeed_x.inc; make
nettest): each routine of build/ishowspeed.prg in tools/sim6502.py, against
netspeed_test.py's stand-in Ultimate with files and an REU added, the
network's bytes over a real socket to tools/netspeed.py's own serve(). The
times mean nothing here; the results, the bytes and what is left behind do.
D's tests (cmds/ishowspeed_d.inc): the software IEC drive's commands (target 5)
as the firmware's softiec_target.cc has them, and the same files over a pretend
bus: the KERNAL's calls caught at their addresses."""
import os, random, sys
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
sys.path.insert(0, os.path.join(R, 'tools'))
from sim6502 import CPU
import netspeed_test as N

L = {}
for l in open(os.path.join(R, 'build', 'ishowspeed.lbl')):
    _, a, n = l.split(); L.setdefault(n[1:], int(a, 16))
OK, ERR, NOREU, BAD, NA = 1, 2, 5, 6, 7
CM_REU = 0x10                         # (caps.inc)

class Ult(N.Ult):
    def setup(self, broken=0, **kw):
        N.Ult.setup(self, **kw); self.reu = bytearray(random.randbytes(65536)); self.was = bytes(self.reu)
        self.broken = broken                 # a wrong byte in what is read
        self.pos = 0; self.deleted = []
    def __setitem__(self, a, v):
        if a == 0xDF01 and type(a) is int:
            g = lambda x: bytearray.__getitem__(self, x)
            c, r, n = g(0xDF02) | g(0xDF03) << 8, g(0xDF04) | g(0xDF05) << 8, g(0xDF07) | g(0xDF08) << 8
            for i in range(n):
                m = g(c + i)
                if v & 3: bytearray.__setitem__(self, c + i, self.reu[r + i])
                if v & 3 in (0, 2): self.reu[r + i] = m
            return
        N.Ult.__setitem__(self, a, v)
    def run(self, c):
        if c[0] == 2:
            n = c[1]
            if n == 2:
                self.f = c[3:-1].decode(); self.pos = 0
                if c[2] == 1 and self.f not in self.files: self.data, self.stat = [], []; return self.answer(b'', b'82,FILE NOT FOUND')
                if c[2] != 1: self.files[self.f] = b''
                self.data, self.stat = [], []; return self.answer()
            if n in (4, 0x21):
                d = bytearray(self.files[self.f]); d[777] ^= self.broken
                self.data, self.stat = [], []
                if n == 4: return self.answer(bytes(d[:c[2] | c[3] << 8]), b'')
                k = int.from_bytes(c[6:10], 'little'); self.reu[0:k] = d[:k]; return self.answer()
            if n == 9: self.deleted.append(c[2:-1].decode()); self.files.pop(self.deleted[-1])
        N.Ult.run(self, c)

def machine(host='192.168.1.20', ult=1, reu=1, kind=Ult, **kw):
    random.seed(1); u = kind(65536); u.setup(**{**N.GOOD[0], **kw}); c = CPU(); c.m = u
    prg = open(os.path.join(R, 'build', 'ishowspeed.prg'), 'rb').read()
    for i, b in enumerate(prg[2:]): bytearray.__setitem__(u, 0x801 + i, b)
    for i, b in enumerate(prg[2 + 0x5700 - 0x801:]): bytearray.__setitem__(u, 0xC000 + i, b)     # (d_init)
    for a in range(0x9700, 0x9F00): bytearray.__setitem__(u, a, 0)
    u[L['is_ult']] = ult; u[L['app_caps']] = CM_REU if reu else 0
    for i, ch in enumerate(host): u[L['n_host'] + i] = ord(ch)
    u[L['n_len']] = len(host)
    return c, u

def call(c, name):
    u = c.m
    for i in range(4): u[L['t_cyc'] + i] = 0
    for i in range(3): u[L['t_n'] + i] = 0
    u[L['t_st']] = OK
    c.push16(0xFFFE); c.pc = L[name]
    for _ in range(9_000_000):
        if c.pc == 0xFFFF: return u[L['t_st']], u[L['t_n']] | u[L['t_n'] + 1] << 8, u[L['t_x']]
        op = u[c.pc]; c.pc += 1; c.ops[op]()
    raise RuntimeError(name + ' does not end')

NET = [('t_ncon', 0), ('t_necho', 0), ('t_nscr', 1024), ('t_n256', 16384), ('t_n512', 16384), ('t_n880', 16384), ('t_ntur', 16384), ('t_nsend', 16384)]
FILE = [('t_uwr', 16384), ('t_uop', 0), ('t_urd', 16384), ('t_urt', 16384), ('t_ure', 16384)]

def good(kw):
    c, u = machine(**kw); out = []
    for t, n in FILE + NET:
        r = call(c, t); out.append(('%s %s' % (kw, t), r[:2] == (OK, n), r))
    c.pc = 0; call(c, 'x_end')
    return out + [('  its file deleted, the REU and the speed as they were', not u.files and len(u.deleted) == 1 and u.reu == u.was and u[0xD031] == 0, (list(u.files), u.deleted, u[0xD031])),
                  ('  no slip in the handshake', not u.errs, u.errs)]
def alone(kw):                               # each test alone: it makes what it needs
    out = []
    for t, n in FILE[1:] + NET[1:]:
        c, u = machine(**kw); r = call(c, t); call(c, 'x_end')
        out.append(('alone: ' + t, r[:2] == (OK, n) and not u.files and not u[L['n_on']] and not u.errs, (r, u.errs)))
    return out
def wrong(kw):
    c, u = machine(broken=1, damage=True); out = []
    for t in ('t_urd', 't_urt', 't_ure', 't_n256', 't_n880'):
        r = call(c, t); out.append(('a wrong byte is seen: ' + t, r[0] == BAD, r))
    return out
def nobody(kw):
    out = []
    c, u = machine(host='192.168.1.99')
    for t in ('t_ncon', 't_necho'): r = call(c, t); out.append(('no such computer: error 84, asked again: ' + t, r[0] == ERR and r[2] == 84 and u[L['n_len']] == 0, r))
    said = bytes(u[L['n_txt'] + i] for i in range(20)).split(b'\0')[0]
    out.append(('its words kept, to be told', said == b'84,UNRESOLVED HOST' and bytes(u[L['errbuf'] + i] for i in range(u[L['errlen']])) == said, said))
    for i in range(56): u[L['rmask'] + i] = 1
    call(c, 't_ncon'); left = [u[L['rmask'] + i] for i in range(56)]
    out.append(('the other network tests left out', 0 in left and left[0] == 1, left))
    c, u = machine(ult=0)
    for t, _ in FILE + NET: r = call(c, t); out.append(('no Ultimate: N/A: ' + t, r[0] == NA, r))
    c, u = machine(reu=0); r = call(c, 't_ure'); out.append(('no REU', r[0] == NOREU, r))
    c, u = machine(late=10**9)
    for t in ('t_urt', 't_ntur'): r = call(c, t); out.append(('no turbo: N/A: ' + t, r[0] == NA and u[0xD031] == 0, r))
    return out

# ------------------------------------------------------------------ D
ROWS = ['d_reu', 'd_ld', 'd_ld50', 'd_ldt', 'd_sav', 'd_over', 'd_fold', 'd_img', 'd_pat', 'd_dir', 'd_none', 'd_atio', 'd_atk', 'd_read', 'd_mid', 'd_wr']
T_URE = 32
BALLS = bytes(random.Random(7).randbytes(14002))
class Drive(Ult):
    """and its software IEC drive, by the interface and by the bus. how: what it does wrong"""
    def setup(self, how='', **kw):
        Ult.setup(self, **kw); self.how = how; self.io = bytearray(256); self.disk = {'//RUN64/APPS/GAMES/:BALLS': BALLS, '//RUN64/RUN64-MAIN.D81/:BALLS': BALLS}
        self.name = ''; self.lfs = (0, 0, 0); self.ch = None; self.dst = 0; self.err = 0; self.chs = {}; self.loads = 0; self.st = 0
        bytearray.__setitem__(self, 1, 0x37)
    def __getitem__(self, a):
        if type(a) is int:
            if a == 0xDF1B: return 10
            if a >> 8 == 0xD8 and bytearray.__getitem__(self, 1) & 3: return self.io[a & 255] | 0xF0
        return Ult.__getitem__(self, a)
    def __setitem__(self, a, v):
        if type(a) is int and a >> 8 == 0xD8 and bytearray.__getitem__(self, 1) & 3: self.io[a & 255] = v & 15; return
        Ult.__setitem__(self, a, v)
    def find(self, n):
        n = n.split(',')[0]
        n = n[2:] if n[:2] == '0:' else n
        if n[0] == '$': return b'\1\4' + repr(sorted(k for k in self.disk if k.startswith('SPEED'))).encode()
        if n[-1] == '*': n = next((k for k in self.disk if k.startswith(n[:-1])), n)
        return self.disk.get(n)
    def put(self, n, d, over=False):
        n = n.split(',')[0]; n = n[2:] if n[:2] == '0:' else n
        if n in self.disk and not over: self.err = 63; return False
        self.disk[n] = bytes(d); self.err = 0; return True
    def dma(self, a, d):
        for i, b in enumerate(d):
            if a + i >> 8 == 0xD8 and 'io' in self.how: self.io[a + i & 255] = b & 15
            else: bytearray.__setitem__(self, a + i, b)
    def run(self, c):
        if c[0] != 5: return Ult.run(self, c)
        self.data, self.stat = [], []; n = c[1]
        if n == 0x10:
            assert c[2] == c[3] == 0
            self.ch = self.find(c[8:].decode()); self.dst = c[4] | c[5] << 8
            if self.ch is None: self.err = 62; return self.answer(b'', b'\1')
            return self.answer(self.ch[:2], b'\0')
        if n == 0x11:
            assert c[2] == c[3] == 0
            d = bytearray(self.ch[2:]); self.loads += 1
            if 'flip' in self.how and self.loads % 7 == 3: d[5000 % len(d)] ^= 4
            if 'short' in self.how: d = d[:-256]
            self.dma(self.dst, d); e = self.dst + len(d); return self.answer(b'', bytes([0, e & 255, e >> 8]))
        if n == 0x12:
            a, e = c[4] | c[5] << 8, c[6] | c[7] << 8
            ok = self.put(c[8:].decode(), c[4:6] + bytes(bytearray.__getitem__(self, slice(a, e))), 'over' in self.how)
            return self.answer(b'', b'\0' if ok else b'\2')
        if n == 0x15:
            d = self.chs[c[2]]; d = d[3:] if 'skip' in self.how else d; d = d + d if 'twice' in self.how else d
            self.data = []; self.parts = [d[:32]] + [d[i:i + 256] for i in range(32, len(d), 256)]
            if 'endless' in self.how: self.parts = [b''] * 2000
            self.next(); return
        if n == 0x16: self.chs[c[2]] += c[4:]; return self.answer()
        assert 0, c.hex()
    # the KERNAL
    def kernal(self, c, pc):
        g = lambda a: bytearray.__getitem__(self, a)
        if pc == 0xFFBD: self.name = bytes(g(c.x + c.y * 256 + i) for i in range(c.a)).decode()
        elif pc == 0xFFBA: self.lfs = (c.a, c.x, c.y)
        elif pc == 0xFFD8:
            z = g(c.a) | g(c.a + 1) << 8; self.put(self.name, bytes([z & 255, z >> 8]) + bytes(bytearray.__getitem__(self, slice(z, c.x + c.y * 256))))
        elif pc == 0xFFD5:
            d = self.find(self.name); a = c.x + c.y * 256; self.err = 0 if d is not None else 62
            d = (d or b'')[2:]; bytearray.__setitem__(self, slice(a, a + len(d)), d); a += len(d); c.x, c.y = a & 255, a >> 8
        elif pc == 0xFFC0:
            self.err = 0
            if self.name.endswith(',W'): self.chs[self.lfs[2]] = b''; self.w = self.name
            else: self.chs[self.lfs[2]] = self.find(self.name); self.w = ''
        elif pc == 0xFFC3:
            if self.w: self.put(self.w, self.chs[2])
            self.chs = {}
        elif pc == 0xFFCF: c.a = self.chs[2][0]; self.chs[2] = self.chs[2][1:]
        elif pc == L['read_status']: c.a = self.err; c.c = int(self.err >= 20); self.err = 0; return True
        elif pc not in (0xFFC6, 0xFFC9, 0xFFCC): return False
        c.c = 0; return True

def row(u, c, k):
    """test k as run_one runs it: (state, bytes, error, d_rec as kept)"""
    u[L['ti']] = T_URE + k; u[L['t_x']] = 0
    for i in range(4): u[L['t_cyc'] + i] = 0
    for i in range(3): u[L['t_n'] + i] = 0
    u[L['t_st']] = OK; c.push16(0xFFFE); c.pc = L['d_run']
    for _ in range(90_000_000):
        pc = c.pc
        if pc == 0xFFFF: break
        if pc >= 0xFF80 or pc == L['read_status']:
            if u.kernal(c, pc): c.pc = (c.pull() | c.pull() << 8) + 1; continue
        op = u[pc]; c.pc += 1; c.ops[op]()
    else: raise RuntimeError(ROWS[k] + ' does not end')
    return u[L['t_st']], u[L['t_n']] | u[L['t_n'] + 1] << 8, u[L['t_x']], bytes(bytearray.__getitem__(u, 0xA000 + k * 12 + i) for i in range(12))

def drive(how='', **kw):
    c, u = machine(kind=Drive, **kw)
    u.how = how; u[L['drive']] = 10
    return c, u
SIZE = {'d_sav': 16386, 'd_wr': 16386, 'd_fold': 14000, 'd_img': 14000, 'd_none': 0, 'd_atio': 256, 'd_atk': 256, 'd_over': 16386}
def d_good(ks):
    out = []
    for io in ('', 'io'):
        c, u = drive(io)
        guard = bytes(bytearray.__getitem__(u, slice(0x9700, 0x9700 + 4)))
        for k in ks:
            if io and ROWS[k] not in ('d_atio', 'd_atk'): continue
            r = row(u, c, k); n = ROWS[k]; w = SIZE.get(n, 16384)
            good = r[0] == OK and (n == 'd_dir' or r[1] == w) and not r[3][10] and not r[3][11]
            if n in ('d_atio', 'd_atk'): good = good and r[3][5] == r[2] == (2 if io and n == 'd_atio' else 1)
            if n == 'd_none': good = good and r[3][:2] == b'\1\x3e' and r[2] == 0
            if n == 'd_over': good = good and r[3][0] == 2
            if n in ('d_ld', 'd_pat', 'd_ld50', 'd_read', 'd_mid'): good = good and r[3][2:4] == b'\0\x97'
            out.append(('D %s %s' % (n, io), good and bytearray.__getitem__(u, 1) & 7 == 7 and u[0xD031] == 0, (r[:3], r[3].hex())))
        out.append(('  no slip in the handshake, nothing past the buffer', not u.errs and guard == bytes(bytearray.__getitem__(u, slice(0x9700, 0x9704))), u.errs))
    return out
def d_wrong(_):
    out = []
    def t(what, how, n, want, **kw):
        c, u = drive(how, **kw); r = row(u, c, ROWS.index(n)); out.append(('D %s: %s' % (n, what), want(r), (r[:3], r[3].hex())))
    at = 5000
    t('a byte turned is counted, its place kept', 'flip', 'd_ld50', lambda r: r[0] == BAD and r[3][5] == 7 and r[3][6] | r[3][7] << 8 == at and r[3][8] ^ r[3][9] == 4 and r[3][10] == 1)
    t('a short file', 'short', 'd_ld', lambda r: r[0] == BAD and r[3][2:4] == b'\0\x96' and r[3][6:8] == b'\0\x3f')
    t('a short file from the folder', 'short', 'd_fold', lambda r: r[0] == BAD)
    t('the old file written over', 'over', 'd_over', lambda r: r[0] == BAD)
    t('the place lost', 'skip', 'd_mid', lambda r: r[0] == BAD and r[3][6] == 100)
    t('too much comes: kept in the buffer', 'twice', 'd_read', lambda r: r[0] == BAD)
    t('no end', 'endless', 'd_read', lambda r: r[0] == ERR and r[2] == 99)
    for n in ROWS[1:]: t('no Ultimate', '', n, lambda r: r[0] == NA, ult=0)
    c, u = drive(); u[L['drive']] = 8; r = row(u, c, 1); out.append(('D d_ld: another drive: N/A', r[0] == NA, r))
    c, u = drive(late=10**9); r = row(u, c, 3); out.append(('D d_ldt: no turbo: N/A', r[0] == NA, r))
    c, u = drive(); u.disk = {}
    for n in ('d_fold', 'd_img'): r = row(u, c, ROWS.index(n)); out.append(('D %s: not installed' % n, r[0] == ERR and r[2] == 62, r))
    for here, stop in ((10, 0), (8, 0), (10, 1)):
        c, u = drive(); u[L['drive']] = here; seen = []; c.push16(0xFFFE); c.pc = L['k_test']
        while c.pc != 0xFFFF:                  # (run, k_send, the drive's choice and the screen: caught)
            n = next((n for n in ('run', 'k_send', 'k_dsel', 'k_mask', 'msg_e') if c.pc == L[n]), None)
            if n: seen.append(n)
            if n == 'k_dsel': u[L['drive']] = c.a
            if n == 'run': mask = [i for i in range(56) if u[L['rmask'] + i]]; u[L['stopped']] = stop
            if n == 'k_mask':
                for i in range(56): u[L['rmask'] + i] = int(c.x <= i < c.a)
            if n: c.pc = (c.pull() | c.pull() << 8) + 1; continue
            op = u[c.pc]; c.pc += 1; c.ops[op]()
        out.append(('TEST from drive %d%s: drive 10, its tests, no question%s' % (here, ', stopped' * stop, ', sent' * (not stop)), seen == ['k_dsel', 'k_mask', 'run'] + ['k_send'] * (not stop) and mask == [5, 6, 7, 17, 18, 19, 20] + list(range(28, 48)) and u[L['drive']] == 10 and u[L['perm'] + 10] == 1, (seen, mask)))
    c, u = drive(broken=1); r = row(u, c, 0); out.append(('D d_reu: its wrong byte found', r[0] == BAD and r[3][6:8] == bytes([777 & 255, 777 >> 8]) and r[3][10] == 1, r))
    return out

if __name__ == '__main__':
    from concurrent.futures import ProcessPoolExecutor
    bad = 0
    with ProcessPoolExecutor(6) as ex:
        for j in [ex.submit(d_good, k) for k in ([2], [3], [0, 1, 4, 5, 6, 7], range(8, 16))] + [ex.submit(d_wrong, 0)] + [ex.submit(good, k) for k in N.GOOD] + [ex.submit(f, {}) for f in (alone, wrong, nobody)]:
            for what, ok, more in j.result():
                bad += not ok; print('ok   ' if ok else 'FAIL ', what, '' if ok else more, flush=True)
    print(bad, 'failed'); sys.exit(bad > 0)
