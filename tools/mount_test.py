#!/usr/bin/env python3
"""MOUNT's test: build/mount.prg in tools/sim6502.py, on a stand-in for the
Ultimate (tools/netspeed_test.py's registers) with a directory on its IEC
drive, 10, and drives A and B; an sd2iec on 9."""
import os, sys
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
sys.path.insert(0, os.path.join(R, 'tools'))
from sim6502 import CPU
import netspeed_test as N

LBL = {}
for l in open(os.path.join(R, 'build', 'mount.lbl')):
    _, a, n = l.split(); LBL.setdefault(n[1:], int(a, 16))
FILES = {'GAME.D64': (683, 'SEQ'), 'BIG.D81': (3200, 'SEQ'), 'README': (3, 'SEQ')}

class Ult(N.Ult):
    def __getitem__(self, a):
        if type(a) is int:
            if a == 0xDF1B: return 10
            if a == 0xDF1D and self.none: return 0xFF
            if a == 0xA2: self.late -= 1; return -self.late // 20 & 255
        return super().__getitem__(a)
    def run(self, c):
        self.data, self.stat = [], []; self.log.append(c)
        if c[0] == 4 and c[1] == 0x29:
            d = [2]
            for k in self.drv: d += k
            return self.answer(bytes(d))
        if c[0] == 4: return self.answer(b'ULTIMATE 64')
        if c[0] == 5: return self.answer(b'/SD/GAMES/' + c[3:], b'\0')
        if c[0] == 1 and c[1] == 0x11: return self.answer()
        if c[0] == 1 and c[1] == 0x23: return self.answer(*((b'', self.no) if self.no else ()))
        self.answer(b'', b'21,UNKNOWN COMMAND')

def run(args, drv=((0, 8, 1), (2, 9, 1)), shell='A', cur=10, none=False, no=b'', cd=True):
    u = Ult(65536); u.setup(512, 880); u.log, u.drv, u.none, u.no = [], drv, none, no
    c = CPU(); c.m = u
    B = lambda a, v: bytearray.__setitem__(u, a, v)
    for i, b in enumerate(open(os.path.join(R, 'build', 'mount.prg'), 'rb').read()[2:]): B(0x801 + i, b)
    line = ('MOUNT ' + args).rstrip()
    for i, b in enumerate(line.encode() + b'\0'): B(0x200 + i, b)
    B(0x0B, 5); B(0xBA, 8)
    for i, b in enumerate(b'SH'): B(0x110 + i, b)
    B(0x117, ord(shell)); B(0x118, cur)
    out, files, cur_f, cds, keys = [], {}, None, [], 0
    c.push16(0xFFFE); c.pc = LBL['start']
    for _ in range(3_000_000):
        if c.pc == 0xFFFF: break
        if c.pc >= 0xFF00:
            p = c.pc; c.c = 0
            if p == 0xFFD2: out.append(chr(c.a))
            elif p == 0xFFBD: B(0xB7, c.a); B(0xBB, c.x); B(0xBC, c.y)
            elif p == 0xFFBA: B(0xB8, c.a); B(0xBA, c.x); B(0xB9, c.y)
            elif p == 0xFFC0:
                at = u[0xBB] | u[0xBC] << 8; nm = bytes(bytearray.__getitem__(u, at + i) for i in range(u[0xB7])).decode()
                B(0x90, 0)
                if u[0xB8] == 2:
                    n = nm.split(':')[-1]; hit = [(k, v) for k, v in FILES.items() if k == n]
                    d = b'\1\4' + b'\1\4\0\0\x12"DISK"\0'
                    for k, (bl, t) in hit: d += b'\1\4' + bytes([bl & 255, bl >> 8]) + f'  "{k}"  {t}\0'.encode()
                    files[2] = d + b'\1\4\1\0BLOCKS FREE.\0\0\0'
                else:
                    ans = b'00, OK,00,00\r'
                    if nm: cds.append((u[0xBA], nm)); ans = ans if cd else b'31,SYNTAX ERROR,00,00\r'
                    files[15] = ans
            elif p == 0xFFC6: cur_f = c.x
            elif p == 0xFFCF:
                d = files[cur_f]; c.a = d[0]; files[cur_f] = d[1:]; B(0x90, 0 if len(d) > 1 else 0x40)
                c.set_nz(c.a) if hasattr(c, 'set_nz') else None
            elif p == 0xFFE4: keys += 1; c.a = 32; c.z = 0
            c.pc = c.pull16() + 1; continue
        op = u[c.pc]; c.pc += 1; c.ops[op]()
    else: raise RuntimeError('it does not end: ' + ''.join(out))
    m = [(x[2], x[3:].rstrip(b'\0').decode()) for x in u.log if x[:2] == b'\1\x23']
    return ''.join(out).replace('\r', '\n'), m, cds, keys

if __name__ == '__main__':
    off = ((0, 8, 0), (2, 9, 1))
    T = [('GAME.D64', {}, 'MOUNTED ON DRIVE 8', [(8, 'GAME.D64')]), ('GAME.D64 /B', {}, 'DRIVE 9', [(9, 'GAME.D64')]),
         ('GAME.D64 /A', {}, 'DRIVE 8', [(8, 'GAME.D64')]), ('10:BIG.D81 /B', dict(cur=8), 'DRIVE 9', [(9, 'BIG.D81')]),
         ('"BIG.D81" /D10 /B', dict(cur=8, shell='M'), 'DRIVE 9', [(9, 'BIG.D81')]), ('GAME.D64', dict(drv=off), 'DRIVE 9', [(9, 'GAME.D64')]),
         ('GAME.D64', dict(drv=((0, 11, 1), (0, 8, 1))), 'DRIVE 8', [(8, 'GAME.D64')]), ('GAME.D64 /A', dict(drv=((0, 11, 1), (0, 8, 1))), 'DRIVE 11', [(11, 'GAME.D64')]),
         ('GAME.D64 /A', dict(drv=off), '?THAT DRIVE IS OFF', []), ('GAME.D64 /A /D10', dict(drv=off, shell='M'), 'PRESS A KEY', []),
         ('GAME.D64', dict(no=b'85,NO GOOD'), '?COULD NOT MOUNT 3 85,NO GOOD', [(8, 'GAME.D64')]),
         ('README', {}, '?NOT A DISK IMAGE', []), ('NOTHERE', {}, '?FILE NOT FOUND', []),
         ('GAME.D64', dict(cur=9), 'OPEN ON DRIVE 9', []), ('GAME.D64', dict(cur=9, cd=False), '?THIS DRIVE CANNOT OPEN IMAGES', []),
         ('', {}, 'A ON  1541 8\nB ON  1581 9\n', []), ('', dict(drv=off), 'A OFF 1541 8\nB ON  1581 9\n', []), ('', dict(none=True), '?NO ULTIMATE', [])]
    bad = 0
    for a, kw, want, mounts in T:
        t, m, cds, keys = run(a, **kw)
        ok = want in t and m == mounts and (keys == (kw.get('shell') == 'M' and '?' in t))
        bad += not ok
        print('ok  ' if ok else 'BAD ', 'MOUNT', a, kw or '', '->', repr(t), m, cds)
    print(bad, 'failed'); sys.exit(bad > 0)
