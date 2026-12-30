#!/usr/bin/env python3
"""ISHOWSPEED's Ultimate and network tests (cmds/ishowspeed_x.inc; make
nettest): each routine of build/ishowspeed.prg in tools/sim6502.py, against
netspeed_test.py's stand-in Ultimate with files and an REU added, the
network's bytes over a real socket to tools/netspeed.py's own serve(). The
times mean nothing here; the results, the bytes and what is left behind do."""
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

def machine(host='192.168.1.20', ult=1, reu=1, **kw):
    random.seed(1); u = Ult(65536); u.setup(**{**N.GOOD[0], **kw}); c = CPU(); c.m = u
    prg = open(os.path.join(R, 'build', 'ishowspeed.prg'), 'rb').read()
    for i, b in enumerate(prg[2:]): bytearray.__setitem__(u, 0x801 + i, b)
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
    for i in range(64): u[L['rmask'] + i if i < 40 else L['rmask']] = 1
    call(c, 't_ncon'); left = [u[L['rmask'] + i] for i in range(40)]
    out.append(('the other network tests left out', 0 in left and left[0] == 1, left))
    c, u = machine(ult=0)
    for t, _ in FILE + NET: r = call(c, t); out.append(('no Ultimate: N/A: ' + t, r[0] == NA, r))
    c, u = machine(reu=0); r = call(c, 't_ure'); out.append(('no REU', r[0] == NOREU, r))
    c, u = machine(late=10**9)
    for t in ('t_urt', 't_ntur'): r = call(c, t); out.append(('no turbo: N/A: ' + t, r[0] == NA and u[0xD031] == 0, r))
    return out

if __name__ == '__main__':
    from concurrent.futures import ProcessPoolExecutor
    bad = 0
    with ProcessPoolExecutor(3) as ex:
        for j in [ex.submit(good, k) for k in N.GOOD] + [ex.submit(f, {}) for f in (alone, wrong, nobody)]:
            for what, ok, more in j.result():
                bad += not ok; print('ok   ' if ok else 'FAIL ', what, '' if ok else more, flush=True)
    print(bad, 'failed'); sys.exit(bad > 0)
