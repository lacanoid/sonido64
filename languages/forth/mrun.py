"""FORTH's part of manualtest.py: an example's lines typed at OK, one after the other; run() gives what
FORTH answers, without the lines themselves. A key of one character (or a code, $0D) is for KEY; a longer
one is a line typed after the example's, for ACCEPT and REFILL. Files: NAME is NAME.FTH, NOTE.TXT stays
so. MACHINE=c128: FORTH128"""
import os
import sim

LANG, EXT = 'forth', '.FTH'
if os.environ.get('MACHINE') == 'c128':
    import sim128
    from sim128 import sys_address
    PRG, MACHINE = 'forth128.prg', sim128.machine(sim.C64)
else:
    import fastsim                      # (its processor in C, when there is a cc)
    from sim import sys_address
    PRG, MACHINE = 'forth.r64', sim.C64
PRG = open(PRG, 'rb').read()


def run(program, keys, files):
    lines = program.split('\n')
    codes = []
    for k in keys:
        if len(k) == 1:
            codes.append(ord(k))
        elif k[0] == '$':
            codes.append(int(k[1:], 16))
        else:
            lines.append(k)
    disk = sim.Disk({(n if '.' in n else n + EXT).encode(): ('U' if '.' not in n else 'S', t.replace('\n', '\r').encode('latin-1') + b'\r')
                     for n, t in files.items()})
    c = MACHINE(lines + ['BYE'], codes, disk, None, max_steps=200_000_000)
    c.load_prg(PRG)
    c.mem[0x91] = 0xFF                  # (no RUN/STOP held)
    out, at = [], 0
    for l in c.run(sys_address(PRG)).split(' F8 SAVE\n', 1)[-1].split('\n')[1:]:
        if at < len(lines) and l == lines[at]:
            at += 1                     # (the line typed, as the screen echoes it)
        else:
            out.append(l)
    return '\n'.join(out).rsplit('\nBYE', 1)[0]
