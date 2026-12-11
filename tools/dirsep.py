#!/usr/bin/env python3
"""dirsep.py IMAGE NAME...: turns files in a .d64 or .d81 into separators
in its directory: each NAME (a file c1541 wrote, one block, as a SEQ)
becomes a DEL entry of 0 blocks, its block freed. The directory keeps its
order, so a separator written before a group of files heads the group:

    1    "lissajous"        prg
    0    "----demos----"    del
    ...

    python3 tools/dirsep.py build/sonido64.d81 ----demos----

The 1541 (.d64, 35 tracks): 21, 19, 18 or 17 sectors a track; the BAM at
track 18 sector 0, each track 4 bytes from offset 4 (the free count, then a
bit a sector, 1 free); the directory from sector 1.
The 1581 (.d81): 80 tracks of 40 sectors; the header at track 40 sector 0,
the BAM in sectors 1 (tracks 1-40) and 2 (41-80), each track 6 bytes from
offset $10; the directory from sector 3. Both: 8 entries a sector.
"""
import sys


def d64_spt(t):
    return 21 if t <= 17 else 19 if t <= 24 else 18 if t <= 30 else 17


class D64:
    size, dir_ts = 174848, (18, 1)

    def off(self, t, s):
        return (sum(d64_spt(i) for i in range(1, t)) + s) * 256

    def bam(self, t):
        return self.off(18, 0) + 4 + (t - 1) * 4


class D81:
    size, dir_ts = 819200, (40, 3)

    def off(self, t, s):
        return ((t - 1) * 40 + s) * 256

    def bam(self, t):
        return self.off(40, 1 if t <= 40 else 2) + 0x10 + ((t - 1) % 40) * 6


def main():
    path, names = sys.argv[1], [n.upper().encode('ascii') for n in sys.argv[2:]]
    d = bytearray(open(path, 'rb').read())
    img = next((k() for k in (D64, D81) if k.size == len(d)), None)
    if not img:
        sys.exit(f'{path}: not a .d64 or .d81 (without error bytes)')
    left = set(names)
    t, s = img.dir_ts
    while t:
        o = img.off(t, s)
        for e in range(8):
            ent = o + e * 32
            name = bytes(d[ent + 5:ent + 21]).rstrip(b'\xa0')
            if d[ent + 2] and name in left:
                ft, fs = d[ent + 3], d[ent + 4]
                if d[img.off(ft, fs)] != 0:
                    sys.exit(f'{path}: {name.decode()}: more than one block')
                bam = img.bam(ft)
                d[bam] += 1                              # the block free again
                d[bam + 1 + fs // 8] |= 1 << (fs % 8)
                d[ent + 2] = 0x80                        # DEL, closed
                d[ent + 3] = d[ent + 4] = 0
                d[ent + 0x1e] = d[ent + 0x1f] = 0        # 0 blocks
                left.discard(name)
        t, s = d[o], d[o + 1]
    if left:
        sys.exit(f'{path}: not found: {", ".join(n.decode() for n in left)}')
    open(path, 'wb').write(d)


main()
