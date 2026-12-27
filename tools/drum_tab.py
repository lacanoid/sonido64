#!/usr/bin/env python3
"""DRUM's tables (docs/DRUM.md): the ideas a drum's sound starts from, the
kits, the ready patterns, all our own. Run by make:

    python3 tools/drum_tab.py build/drum_tab.inc [--list]"""
import sys

# a drum: 14 numbers (cmds/drum.s, P_...)
MAX = (15, 4, 84, 15, 6, 12, 15, 12, 7, 3, 15, 15, 3, 15)
TRI, SAW, PULSE, THIN, BELL = range(5)
# name: wave pitch bend drop decay | noise hiss snap claps | hold level fat detune
IDEAS = [
 ('KICK',  (TRI,   17, 12, 2,  8,   4, 0, 1, 0,  2, 15, 1, 3)),
 ('DEEP',  (TRI,   14,  8, 3, 10,   3, 0, 0, 0,  9, 15, 1, 2)),
 ('PUNCH', (PULSE, 19, 15, 1,  7,   6, 0, 2, 0,  1, 15, 2, 5)),
 ('SNARE', (TRI,   43,  4, 1,  6,   9, 7, 1, 0,  1, 14, 2, 6)),
 ('CRACK', (PULSE, 48,  6, 0,  4,  12, 6, 2, 0,  0, 14, 2, 9)),
 ('HAT',   (TRI,   60,  0, 0,  0,  15, 3, 0, 0,  0,  9, 0, 3)),
 ('OPEN',  (TRI,   60,  0, 0,  0,  15, 8, 0, 0,  3,  9, 1, 3)),
 ('CLAP',  (TRI,   60,  0, 0,  0,   9, 6, 0, 3,  1, 13, 2, 6)),
 ('TOM',   (TRI,   33,  5, 3,  8,   5, 0, 1, 0,  2, 14, 1, 4)),
 ('CONGA', (TRI,   52,  2, 1,  6,   7, 0, 1, 0,  1, 14, 1, 3)),
 ('RIM',   (PULSE, 72,  3, 0,  2,  12, 0, 1, 0,  0, 12, 1, 9)),
 ('BELL',  (BELL,  67,  0, 0,  7,  14, 0, 0, 0,  1, 10, 1, 4)),
 ('CYMB',  (BELL,  80,  0, 0,  5,  14, 10, 1, 0, 3, 10, 2, 7)),
 ('SHAKE', (TRI,   60,  0, 0,  0,  13, 4, 0, 0,  3,  8, 0, 3)),
 ('ZAP',   (SAW,   46, 15, 3,  7,  10, 0, 0, 0,  1, 12, 2, 6)),
 ('BLIP',  (THIN,  60,  0, 0,  3,  12, 0, 0, 0,  1, 11, 2, 5)),
]
# how far NEW may take each number from its idea's
VAR = (1, 4, 4, 1, 1, 2, 1, 1, 0, 1, 0, 0, 4)
NAMES = [n for n, _ in IDEAS]


def d(name, **k):
    """a drum: its idea, some numbers changed"""
    P = ('wave', 'pitch', 'bend', 'drop', 'decay', 'noise', 'hiss', 'snap', 'claps', 'hold', 'level', 'fat', 'detune')
    v = dict(zip(P, dict(IDEAS)[name]))
    assert set(k) <= set(P), k
    v.update(k)
    r = (NAMES.index(name),) + tuple(v[p] for p in P)
    assert all(0 <= a <= b for a, b in zip(r, MAX)), (name, r)
    return r


# the eight pads: KICK, SNARE, HAT, OPEN, CLAP, TOM, one of percussion, a bell or cymbal
KITS = [
 ('STUDIO', [d('KICK'), d('SNARE'), d('HAT'), d('OPEN'), d('CLAP'), d('TOM'), d('CONGA'), d('BELL')]),
 ('ANALOG', [d('DEEP'), d('SNARE', pitch=48, noise=11, hiss=6, bend=1), d('HAT', hiss=2), d('OPEN', hiss=7),
             d('CLAP', noise=8, hiss=7), d('TOM', bend=2, decay=9, snap=0), d('RIM', pitch=76), d('BELL', pitch=68, decay=8)]),
 ('HOUSE',  [d('PUNCH', wave=TRI, hold=4, decay=8), d('SNARE', noise=11, hiss=8, bend=6), d('HAT', hiss=4), d('OPEN', hiss=8, level=11),
             d('CLAP', noise=10), d('TOM', pitch=36), d('RIM'), d('CYMB')]),
 ('LATIN',  [d('KICK', decay=7, bend=6), d('RIM'), d('SHAKE'), d('OPEN', noise=14, hiss=7), d('CLAP', claps=2),
             d('CONGA', pitch=45, decay=7), d('CONGA', pitch=55), d('BELL', pitch=70)]),
 ('ELECTRO', [d('PUNCH', decay=8, hold=3), d('CRACK', hiss=7), d('HAT', hiss=2, level=10), d('OPEN', hiss=6),
             d('CLAP'), d('ZAP'), d('ZAP', pitch=60, bend=9, drop=2, decay=5), d('BLIP')]),
 ('CHIP',   [d('KICK', wave=PULSE, decay=6, fat=0), d('CRACK', fat=0), d('HAT', hiss=2, noise=14), d('OPEN', hiss=5, noise=13),
             d('CLAP', claps=1), d('TOM', wave=THIN, pitch=40, bend=8), d('BLIP', pitch=64), d('BLIP', pitch=76, wave=PULSE)]),
]

# the meters: name, a bar's steps, steps a quarter, the beats' steps in it
METERS = [
 ('4/4',  16, 4, (0, 4, 8, 12)), ('3/4', 12, 4, (0, 4, 8)), ('2/4', 8, 4, (0, 4)),
 ('5/4',  20, 4, (0, 4, 8, 12, 16)), ('6/8', 12, 4, (0, 6)), ('7/8', 14, 4, (0, 4, 8)),
 ('9/8',  18, 4, (0, 4, 8, 12)), ('12/8', 24, 4, (0, 6, 12, 18)),
 ('4/4T', 12, 3, (0, 3, 6, 9)), ('3/4T', 9, 3, (0, 3, 6)),
]
MN = [m[0] for m in METERS]

# the patterns: name, meter, tempo, swing (0-5), then the pads that play, a
# letter each: K S H O C T P B; x a hit, X an accent, r a roll; a shorter
# row goes round
PATS = [
 ('ROCK', '4/4', 116, 0, dict(K='X.....x.X.x.....', S='....X.......X...', H='x.x.x.x.x.x.x.x.')),
 ('ROCK 2', '4/4', 128, 0, dict(K='X..x..x.x.x.....X..x..x.x...x...', S='....X.......X.......X.......X.xx', H='X.x.X.x.X.x.X.x.X.x.X.x.X.x.X...', O='..............................x.')),
 ('HARD ROCK', '4/4', 132, 0, dict(K='X.x.....X.x...x.', S='....X.......X...', H='X...X...X...X...', B='X...............................')),
 ('BALLAD', '4/4', 72, 0, dict(K='X.......x.x.....', S='....X.......X...', H='x.x.x.x.x.x.x.x.', P='..........x...x.')),
 ('POP', '4/4', 112, 0, dict(K='X...x...X..xx...', S='....X.......X...', C='....x.......x...', H='x.xxx.xxx.xxx.xx')),
 ('MOTOWN', '4/4', 124, 1, dict(K='X...x.x.X...x.x.', S='X...X...X...X...', H='x.x.x.x.x.x.x.x.', P='..x...x...x...xx')),
 ('DISCO', '4/4', 120, 0, dict(K='X...X...X...X...', S='....X.......X...', C='....x.......x...', H='x...x...x...x...', O='..X...X...X...X.')),
 ('HOUSE', '4/4', 124, 1, dict(K='X...X...X...X...', C='....X.......X...', O='..x...x...x...x.', H='xx.xxx.xxx.xxx.x', P='...x......x.....')),
 ('DEEP HOUS', '4/4', 120, 2, dict(K='X...X...X...X...', C='....x.......x..x', O='..x...x...x...x.', P='.x....x..x....x.', H='x.xxx.xxx.xxx.xx')),
 ('TECHNO', '4/4', 134, 0, dict(K='X...X...X...X...', O='..X...X...X...X.', H='xxxxxxxxxxxxxxxx', C='............X...', B='...x..x..x..x.x.')),
 ('ELECTRO', '4/4', 116, 0, dict(K='X.....x...x.....X.....x..xx.....', S='....X.......X...', H='x.xxx.xxx.xxx.xr', B='X..x..x.X..x..x.')),
 ('SYNTH POP', '4/4', 126, 0, dict(K='X...x...X...x...', S='....X.......X...', H='x.x.x.x.x.x.x.x.', T='..............xx', C='....x.......x..x')),
 ('HIP HOP', '4/4', 92, 2, dict(K='X..x...x..X.....', S='....X.......X...', H='x.x.x.x.x.x.x.x.', O='..............x.')),
 ('BOOM BAP', '4/4', 88, 3, dict(K='X.x....x..X.....X.x....x..Xx....', S='....X.......X..x....X.......X...', H='x.x.x.x.x.x.x.x.')),
 ('TRAP', '4/4', 140, 0, dict(K='X.........x.....X.....x.........', C='........X.......', H='x.x.x.r.x.x.xrx.x.x.x.x.x.r.xrrr', O='..............x.................')),
 ('BREAK', '4/4', 136, 0, dict(K='X.x.......xx....X.x.......x.....', S='....X..x.x..X..x....X..x.x....X.', H='x.x.x.x.x.x.x.x.', B='..............................x.')),
 ('JUNGLE', '4/4', 168, 0, dict(K='X.x.......x.....X.x.......x..x..', S='....X..x.x..X.......X..x.x..X.xr', H='x.x.x.x.x.x.x.x.', P='...x..x....x..x.')),
 ('DRUM+BASS', '4/4', 174, 0, dict(K='X.........X.....', S='....X.......X...', H='x.xxx.xxx.xxx.xx', O='..............x.')),
 ('GARAGE', '4/4', 132, 3, dict(K='X.........x.....X.....x...x.....', C='....X.......X...', H='x.xx.xx.x.xx.xx.', O='..x...x...x...x.', P='.......x.....x..')),
 ('FUNK', '4/4', 104, 1, dict(K='X.x...x...x..x..', S='....X..x.x..X..x', H='xxxxxxxxxxxxxxxx', O='..............x.')),
 ('FUNK 2', '4/4', 98, 1, dict(K='X..x..x...xx....X.x....x..x..x..', S='....X..x.x..X..x', H='X.xxX.xxX.xxX.xx', B='X...x...x...x...')),
 ('GO GO', '4/4', 96, 3, dict(K='X..x......x.....', S='....X.......X...', H='x.x.x.x.x.x.x.x.', P='x.x..x.x.xx..x.x', B='X..x..x...x.x...')),
 ('SHUFFLE', '4/4T', 126, 0, dict(K='X..x..X..x..', S='...X.....X..', H='x.xx.xx.xx.x')),
 ('BLUES', '4/4T', 68, 0, dict(K='X....xX.....', S='...X.....X..', H='xxxxxxxxxxxx', B='X.......................')),
 ('JAZZ', '4/4T', 152, 0, dict(K='x..x..x..x..', B='X..X.xX..X.x', H='...x.....x..', S='.....x..............x...')),
 ('SLOW ROCK', '4/4T', 76, 0, dict(K='X....xX..x..', S='...X.....X..', H='xxxxxxxxxxxx', T='......................xx')),
 ('CHARLSTON', '4/4T', 200, 0, dict(K='X..x..x..x..', S='X....X......', B='x..x.xx..x.x', C='......................x.')),
 ('WALTZ', '3/4', 120, 0, dict(K='X...........', H='....x...x...', S='....x...x...', B='X.......................')),
 ('JAZZ WLTZ', '3/4T', 144, 0, dict(K='X..............x..', B='X..x.xx..', H='...x.....', S='........x.....x...')),
 ('BOSSA', '4/4', 128, 0, dict(K='X.....x.X.....x.', P='X.....x.....x.......x.....x.....', H='xxxxxxxxxxxxxxxx')),
 ('SAMBA', '4/4', 104, 0, dict(K='x..xX..xx..xX..x', H='XxxxXxxxXxxxXxxx', P='x.x.xx.x.x.xx.x.', T='....X.......X.x.', B='x.xx.x.xx.x.xx.x')),
 ('RUMBA', '4/4', 116, 0, dict(K='X.....x.X.....x.', P='X.....X.......X.....X...X.......', T='....x.x.....x.x.', H='x.xxx.xxx.xxx.xx')),
 ('CHA CHA', '4/4', 120, 0, dict(K='X.......x.......', B='X...X...X...X...', P='........x...x.x.', T='....x.......x.x.', H='x.x.x.x.x.x.x.x.')),
 ('MAMBO', '4/4', 184, 0, dict(K='......x.......x.', B='X.x.xxx.X.xxx.xx', P='....x.......x.x.', T='............X.x.', H='x...x...x...x...')),
 ('SALSA', '4/4', 180, 0, dict(P='....X...X.......X.....X.....X...', B='X...x.x.X...x.x.', T='....x.......x.x.', K='......x.....x...')),
 ('TANGO', '4/4', 116, 0, dict(K='X...x...x...x.x.', S='X...x...x...x.xr')),
 ('REGGAETON', '4/4', 94, 0, dict(K='X...x...X...x...', S='...X..X....X..X.', H='x.x.x.x.x.x.x.x.')),
 ('ONE DROP', '4/4', 76, 3, dict(K='........X.......', P='........X.......', H='x.x.x.x.x.x.x.x.', O='..............x.', T='............................xx.x')),
 ('STEPPERS', '4/4', 74, 2, dict(K='X...X...X...X...', P='........X..x....', H='x.xxx.xxx.xxx.xx', O='..x...x...x...x.')),
 ('SKA', '4/4', 144, 0, dict(K='X...X...X...X...', S='....X.......X...', H='..X...X...X...X.')),
 ('MARCH', '2/4', 116, 0, dict(K='X...X...X...X...', S='x.xxX.xxx.rrX.x.', B='X...............................')),
 ('POLKA', '2/4', 124, 0, dict(K='X...X...', S='..X...X...X...Xx', H='x.x.x.x.')),
 ('AFRO', '12/8', 116, 0, dict(K='X.....x.....X.....x.....', B='X.x.xx.x.x.xX.x.xx.x.x.x', H='x..x..x..x..x..x..x..x..', P='..xx..x..xx...xx..x..xx.', T='............X...X.......')),
 ('SIX EIGHT', '6/8', 92, 0, dict(K='X.........x.X...........', S='......X...........X.....', H='x.x.x.x.x.x.')),
 ('FIVE', '5/4', 144, 0, dict(K='X.....x.....X...x...', S='........x...X...X...', H='x...x.x.x...x...x.x.', B='X...................')),
 ('BALKAN 7', '7/8', 128, 0, dict(K='X...x...x.....', S='....X...X...x.', H='x.x.x.x.x.x.x.', T='..x...x...x.xx')),
 ('BALKAN 9', '9/8', 132, 0, dict(K='X...x...x...x.....', S='....x...x...X...x.', H='x.x.x.x.x.x.x.x.x.', P='..x...x...x...x.xx')),
 ('MAQSUM', '4/4', 112, 0, dict(K='X.......X.......', P='..X...X.....X...', H='...x.x.x.xx...xx', T='..............x.')),
]
PADS = 'KSHOCTPB'


def pattern(name, meter, tempo, swing, rows):
    """a pattern as DRUM keeps it: 80 bytes: eight rows of 32 steps, two bits
    each; its length, meter, tempo, swing; its name, 12"""
    m = MN.index(meter)
    bar = METERS[m][1]
    n = max(len(r) for r in rows.values())
    assert n <= 32 and n % bar == 0 and all(n % len(r) == 0 for r in rows.values()), (name, n)
    assert len(name) <= 9 and set(rows) <= set(PADS) and 40 <= tempo <= 240, name
    if n * 2 <= 32:                     # one bar: two, room for a turn
        n *= 2
    out = b''
    for p in PADS:
        r = rows.get(p, '.')
        r = (r * 32)[:n].ljust(32, '.')
        v = ['.xXr'.index(c) for c in r]
        out += bytes(sum(v[i + j] << 2 * j for j in range(4)) for i in range(0, 32, 4))
    out += bytes([n, m, tempo, swing]) + name.encode().ljust(12, b' ')
    assert len(out) == 80
    return out


def data(b, n=16):
    return ''.join('        .byte ' + ', '.join('$%02X' % x for x in b[i:i + n]) + '\n' for i in range(0, len(b), n))


def main():
    o = '; made by tools/drum_tab.py: do not edit\n'
    o += 'NIDEA = %d\nNKIT = %d\nNMETER = %d\nNLIB = %d\n' % (len(IDEAS), len(KITS), len(METERS), len(PATS))
    o += 'p_max:  .byte ' + ', '.join(map(str, MAX)) + '\n'
    o += 'p_var:  .byte 0, ' + ', '.join(map(str, VAR)) + '\n'
    o += 'id_nm:  .byte "' + ''.join(n.ljust(5) for n in NAMES) + '"\n'
    o += 'id_tab:\n' + data(b''.join(bytes(d(n)) + b'\0\0' for n in NAMES))
    o += 'kit_nm: .byte "' + ''.join(n.ljust(7) for n, _ in KITS) + '"\n'
    o += 'kit_tab:\n' + data(b''.join(bytes(x) + b'\0\0' for _, k in KITS for x in k))
    o += 'mt_nm:  .byte "' + ''.join(n.ljust(4) for n in MN) + '"\n'
    o += 'mt_bar: .byte ' + ', '.join(str(m[1]) for m in METERS) + '\n'
    o += 'mt_spq: .byte ' + ', '.join(str(m[2]) for m in METERS) + '\n'
    o += 'mt_len: .byte ' + ', '.join(str(32 // m[1] * m[1]) for m in METERS) + '\n'
    o += 'mt_bt:\n' + data(b''.join(sum(1 << s for s in m[3]).to_bytes(4, 'little') for m in METERS))
    o += 'lib_tab:\n' + data(b''.join(pattern(*p) for p in PATS))
    o += 'l_lo:   .byte ' + ', '.join('<(lib_tab+%d)' % (i * 80) for i in range(len(PATS))) + '\n'
    o += 'l_hi:   .byte ' + ', '.join('>(lib_tab+%d)' % (i * 80) for i in range(len(PATS))) + '\n'
    open(sys.argv[1], 'w').write(o)
    if '--list' in sys.argv:
        print(', '.join('%s (%s)' % (p[0], p[1]) for p in PATS))


main()
