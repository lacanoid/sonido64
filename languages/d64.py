#!/usr/bin/env python3
"""Write 1541 (.d64) and 1581 (.d81) disk images from a list of
(name, type, bytes); type 'P' PRG, 'S' SEQ, 'U' USR, 'D' a separator
(a DEL entry of 0 blocks, as run64's tools/dirsep.py makes them)."""
TYPES = {'P': 0x82, 'S': 0x81, 'U': 0x83, 'D': 0x80}

class Geo1541:
    tracks, dirtrack, size = 35, 18, 174848
    def spt(self, t): return 21 if t <= 17 else 19 if t <= 24 else 18 if t <= 30 else 17
    def off(self, t, s): return (sum(self.spt(i) for i in range(1, t)) + s) * 256
    first_dir = 1
    reserved = {0, 1}

class Geo1581:
    tracks, dirtrack, size = 80, 40, 819200
    def spt(self, t): return 40
    def off(self, t, s): return ((t - 1) * 40 + s) * 256
    first_dir = 3
    reserved = {0, 1, 2, 3}

def make(files, diskname=b'RUN64', diskid=b'64', d81=False):
    g = Geo1581() if d81 else Geo1541()
    img = bytearray(g.size)
    free = {t: set(range(g.spt(t))) for t in range(1, g.tracks + 1)}
    free[g.dirtrack] -= g.reserved
    order = list(range(g.dirtrack - 1, 0, -1)) + list(range(g.dirtrack + 1, g.tracks + 1))
    def alloc():
        for t in order:
            if free[t]:
                s = min(free[t]); free[t].remove(s); return t, s
        raise SystemExit('disk full')
    entries = []
    for name, typ, data in files:
        if typ == 'D':
            entries.append((name, typ, (0, 0), 0)); continue
        chunks = [data[i:i+254] for i in range(0, len(data), 254)] or [b'']
        secs = [alloc() for _ in chunks]
        for i, (ch, (t, s)) in enumerate(zip(chunks, secs)):
            o = g.off(t, s)
            if i + 1 < len(secs):
                img[o], img[o+1] = secs[i+1]
            else:
                img[o], img[o+1] = 0, len(ch) + 1
            img[o+2:o+2+len(ch)] = ch
        entries.append((name, typ, secs[0], len(secs)))
    nds = (len(entries) + 7) // 8
    dsecs = [s for s in range(g.first_dir, g.spt(g.dirtrack)) if s in free[g.dirtrack] or s == g.first_dir][:nds]
    for k in range(nds):
        s = dsecs[k]; free[g.dirtrack].discard(s)
        o = g.off(g.dirtrack, s)
        if k + 1 < nds:
            img[o], img[o+1] = g.dirtrack, dsecs[k+1]
        else:
            img[o], img[o+1] = 0, 255
        for j, (name, typ, (t, s0), n) in enumerate(entries[k*8:(k+1)*8]):
            e = o + j*32
            img[e+2] = TYPES[typ]
            img[e+3], img[e+4] = t, s0
            img[e+5:e+21] = name.ljust(16, b'\xa0')
            img[e+30], img[e+31] = n & 255, n >> 8
    if not d81:
        o = g.off(18, 0)
        img[o:o+4] = bytes([18, 1, 0x41, 0])
        for t in range(1, 36):
            bits = sum(1 << s for s in free[t])
            img[o+4*t:o+4*t+4] = bytes([len(free[t]), bits & 255, (bits >> 8) & 255, bits >> 16])
        img[o+0x90:o+0xA0] = diskname.ljust(16, b'\xa0')
        img[o+0xA0:o+0xAB] = b'\xa0\xa0' + diskid + b'\xa0' + b'2A' + b'\xa0\xa0\xa0\xa0'
    else:
        o = g.off(40, 0)                         # the header
        img[o:o+3] = bytes([40, 3, 0x44])
        img[o+4:o+20] = diskname.ljust(16, b'\xa0')
        img[o+20:o+22] = b'\xa0\xa0'
        img[o+22:o+24] = diskid
        img[o+24] = 0xA0
        img[o+25:o+27] = b'3D'
        img[o+27:o+29] = b'\xa0\xa0'
        for side, (sec, link) in enumerate([(1, (40, 2)), (2, (0, 0xFF))]):
            b = g.off(40, sec)
            img[b:b+2] = bytes(link)
            img[b+2], img[b+3] = 0x44, 0xBB
            img[b+4:b+6] = diskid
            img[b+6], img[b+7] = 0xC0, 0
            for i in range(40):
                t = side * 40 + i + 1
                bits = sum(1 << s for s in free[t])
                img[b+0x10+6*i:b+0x16+6*i] = bytes([len(free[t])] + [(bits >> (8*k)) & 255 for k in range(5)])
    return bytes(img)

def read(img):
    """(name, type, bytes) back from an image, separators included (a check)."""
    g = Geo1581() if len(img) == 819200 else Geo1541()
    out = []
    t, s = g.dirtrack, g.first_dir
    while t:
        o = g.off(t, s)
        for j in range(8):
            e = o + j*32
            if img[e+2] & 0x80:
                name = bytes(img[e+5:e+21]).rstrip(b'\xa0')
                typ = {0: 'D', 1: 'S', 2: 'P', 3: 'U'}[img[e+2] & 7]
                data = bytearray()
                if typ != 'D':
                    ft, fs = img[e+3], img[e+4]
                    while True:
                        fo = g.off(ft, fs)
                        if img[fo] == 0:
                            data += img[fo+2:fo+img[fo+1]+1]; break
                        data += img[fo+2:fo+256]; ft, fs = img[fo], img[fo+1]
                out.append((name, typ, bytes(data)))
        t, s = img[o], img[o+1]
    return out

def blocks(files):
    return sum((len(c) + 253) // 254 for _, t, c in files if t != 'D')
