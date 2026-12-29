#!/usr/bin/env python3
"""NETSPEED's test (make nettest): build/netspeed.prg in tools/sim6502.py,
with a stand-in for the Ultimate's network target (registers, answers in
packets, "no data yet") that talks over a real socket to
tools/netspeed.py's own serve(). The times mean nothing here; the bytes do."""
import os, random, re, socket, sys, threading
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
sys.path.insert(0, os.path.join(R, 'tools'))
from sim6502 import CPU
import netspeed

LBL = {}
for l in open(os.path.join(R, 'build', 'netspeed.lbl')):
    _, a, n = l.split(); LBL.setdefault(n[1:], int(a, 16))

class Ult(bytearray):
    """the memory, the Ultimate at $DF1C-$DF1F"""
    def setup(self, packet, most, damage=False, late=0):
        self.late = late                     # the turbo comes only after so many readings of the clock
        self.packet, self.most, self.damage = packet, most, damage
        self.cmd, self.data, self.stat, self.parts, self.state = [], [], [], [], 0
        self.sock = self.th = None; self.files = {}; self.f = None; self.errs = []; self.reads = 0; self.raster = self.lines = 0
    def __getitem__(self, a):
        if type(a) is int:
            if a == 0xDF1C:
                return (0x80 if self.data else 0) | (0x40 if self.stat else 0) | self.state
            if a == 0xDF1D: return 0xC9
            if a == 0xDF1E: return self.data.pop(0) if self.data else 0
            if a == 0xDF1F: return self.stat.pop(0) if self.stat else 0
            if a == 0xD012:                  # (a line lasts longer for a faster CPU)
                self.lines += 1 if bytearray.__getitem__(self, 0xD031) == 15 and self.late <= 0 else 24
                return self.lines // 72 & 255
            if a == 0xD011: self.raster += 1; return 0x80 if self.raster & 64 else 0
            if a == 0xA2: self.late -= 1; self.raster += 1; return self.raster >> 6 & 255
        return bytearray.__getitem__(self, a)
    def __setitem__(self, a, v):
        if type(a) is int:
            if a == 0xDF1D:
                if self.state: self.errs.append('a command while busy')
                self.cmd.append(v)
            if a == 0xDF1C:
                if v & 1: self.run(bytes(self.cmd)); self.cmd = []
                if v & 2: self.next()
                if v & 4: self.errs.append('aborted'); self.data, self.stat, self.parts, self.state = [], [], [], 0
                return
        bytearray.__setitem__(self, a, v)
    def next(self):
        if self.data or self.stat: self.errs.append('taken before it was read')
        if self.parts:
            self.data = list(self.parts.pop(0)); self.state = 0x30 if self.parts else 0x20
        else:
            self.state = 0
    def answer(self, d=b'', st=b'00,OK'):
        self.parts = [d[i:i + self.packet] for i in range(0, len(d), self.packet)] or [b'']
        self.next(); self.stat = list(st)
    def run(self, c):
        self.data, self.stat = [], []
        t, n = c[0], c[1]
        if t == 4: return self.answer(b'ULTIMATE 64')
        if t == 3:
            if n == 7:
                host = c[4:-1].decode(); assert c[-1] == 0
                if host != '192.168.1.20' or c[2] | c[3] << 8 != 6464: return self.answer(b'', b'84,UNRESOLVED HOST')
                l = socket.create_server(('127.0.0.1', 0))
                self.sock = socket.create_connection(l.getsockname()); srv = l.accept()[0]; l.close()
                self.th = threading.Thread(target=self.server, args=(srv,), daemon=True); self.th.start()
                self.sock.setblocking(False)
                return self.answer(b'\x03')
            assert c[2] == 3, c.hex()
            if n == 9: self.sock.close(); return self.answer()
            if n == 0x10:
                want = c[3] | c[4] << 8; self.reads += 1
                if random.random() < .2: return self.answer(b'\xff\xff', b'02,NO DATA')
                try: d = self.sock.recv(min(want, self.most, random.choice((1, 100, 2000, 2000))))
                except BlockingIOError: return self.answer(b'\xff\xff', b'02,NO DATA')
                if not d: return self.answer(b'\0\0', b'01,CONNECTION CLOSED BY HOST')
                if self.damage and len(d) > 9: d = d[:5] + bytes([d[5] ^ 1]) + d[6:]
                return self.answer(bytes([len(d) & 255, len(d) >> 8]) + d)
            if n == 0x11:
                d = c[3:]
                if len(d) > 2 and random.random() < .3: d = d[:random.randrange(1, len(d))]
                self.sock.setblocking(True); self.sock.sendall(d); self.sock.setblocking(False)
                return self.answer(bytes([len(d) & 255, len(d) >> 8]))
        if t == 2:
            nm = c[2:].rstrip(b'\0')
            if n == 8: return self.answer(b'', b'82,FILE NOT FOUND')
            if n == 2: self.f = c[3:-1].decode(); self.files[self.f] = b''
            if n == 5: self.files[self.f] += c[4:]
            return self.answer()
        self.answer(b'', b'21,UNKNOWN COMMAND')
    def server(self, srv):
        try: netspeed.serve(srv, lambda s: None)
        except OSError as e: self.errs.append('server: %s' % e)
        srv.close()

def run(typed, preset='', **kw):
    random.seed(len(typed)); u = Ult(65536); u.setup(**kw)
    c = CPU(); c.m = u
    prg = open(os.path.join(R, 'build', 'netspeed.prg'), 'rb').read()
    if preset: prg = netspeed.with_address(prg, preset)
    for i, b in enumerate(prg[2:]): bytearray.__setitem__(u, 0x801 + i, b)
    out, keys = [], list(typed + '\r')
    names = {'CHROUT': 0xFFD2, 'CHRIN': 0xFFCF, 'SETMSG': 0xFF90}
    c.push16(0xFFFE); c.pc = LBL['start']
    for _ in range(40_000_000):
        if c.pc == 0xFFFF: break
        if c.pc in names.values():
            if c.pc == 0xFFD2: out.append(chr(c.a))
            if c.pc == 0xFFCF: c.a = ord(keys.pop(0))
            c.pc = c.pull16() + 1; continue
        op = u[c.pc]; c.pc += 1; c.ops[op]()
    else: raise RuntimeError('it does not end:\n' + ''.join(out).replace('\r', '\n'))
    return ''.join(out).replace('\r', '\n'), u

GOOD = [dict(packet=512, most=880), dict(packet=896, most=2000), dict(packet=256, most=512)]
def good(kw):
    t, u = run('192.168.1.20', **kw)
    lines = [l for l in t.split('\n') if re.match(r'(CONNECT|THERE|1 KB|READ|SEND) ?', l)]
    return [('%s: %d results, all OK' % (kw, len(lines)), len(lines) in (7, 12) and all(l.endswith('OK') for l in lines), t),
            ('  no slip in the handshake', not u.errs, str(u.errs)),
            ('  the report sent', any(f.startswith('NETSPEED-') and b'LARGEST' in d for f, d in u.files.items()), str(u.files.keys()))]
def late(kw):
    t, u = run('192.168.1.20', late=60, **GOOD[0])
    t2, u2 = run('192.168.1.20', late=10**9, **GOOD[0])
    return [('a turbo that comes late: waited for', 'TURBO YES' in t and 'AT THE TURBO' in t, t),
            ('none at all: NO, and left at 1 MHz', 'TURBO NO' in t2 and u2[0xD031] == 0, t2)]
def wrong(kw):
    t, u = run('192.168.1.20', damage=True, **GOOD[0])
    return [('a wrong byte is seen', t.count('BAD') >= 3, t)]
def nobody(kw):
    t, u = run('192.168.1.99', **GOOD[0])
    t2, u = run('', **GOOD[0])
    t3, u = run('', preset='192.168.1.20', **GOOD[0])
    return [('the address put in (--run): not asked', t3.count('OK') >= 7 and '>192.168.1.20\n' in t3, t3), ('no such computer: said', 'NO CONNECTION: 84,UNRESOLVED HOST' in t, t), ('nothing typed: ends', 'CONNECT' not in t2, t2)]

if __name__ == '__main__':
    from concurrent.futures import ProcessPoolExecutor
    bad = 0
    with ProcessPoolExecutor(3) as ex:
        for j in [ex.submit(good, k) for k in GOOD] + [ex.submit(wrong, None), ex.submit(late, None), ex.submit(nobody, None)]:
            for what, ok, more in j.result():
                bad += not ok; print('ok   ' if ok else 'FAIL ', what, '' if ok and '-v' not in sys.argv else more, flush=True)
    print(bad, 'failed'); sys.exit(bad > 0)
