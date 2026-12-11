#!/usr/bin/env python3
"""d81sep.py IMAGE NAME...: turns files in a .d81 into separators in its
directory: each NAME (a file c1541 wrote, one block, as a SEQ) becomes a
DEL entry of 0 blocks, its block freed. The directory keeps its order, so a
separator written before a group of files heads the group:

    1    "lissajous"        prg
    0    "----demos----"    del
    ...

    python3 tools/d81sep.py build/sonido64.d81 ----demos----

The 1581's layout: 80 tracks of 40 sectors of 256 bytes; the header at
track 40 sector 0, the BAM in sectors 1 (tracks 1-40) and 2 (41-80), each
track 6 bytes from offset $10 (the free count, then a bit a sector, 1
free); the directory from sector 3, 8 entries a sector.
"""
import sys


def off(t, s):
    return ((t - 1) * 40 + s) * 256


def main():
    path, names = sys.argv[1], [n.upper().encode('ascii') for n in sys.argv[2:]]
    d = bytearray(open(path, 'rb').read())
    if len(d) != 819200:
        sys.exit(f'{path}: not a .d81 (without error bytes)')
    left = set(names)
    t, s = 40, 3
    while t:
        o = off(t, s)
        for e in range(8):
            ent = o + e * 32
            name = bytes(d[ent + 5:ent + 21]).rstrip(b'\xa0')
            if d[ent + 2] and name in left:
                ft, fs = d[ent + 3], d[ent + 4]
                if d[off(ft, fs)] != 0:
                    sys.exit(f'{path}: {name.decode()}: more than one block')
                bam = off(40, 1 if ft <= 40 else 2) + 0x10 + ((ft - 1) % 40) * 6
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
