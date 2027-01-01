"""COBOL's part of ../manualtest.py: a program as a file on the disk, LOADed and RUN (MACHINE=c128: COBOL128).
In <!-- keys: ... --> an entry is a line typed at an ACCEPT; one that begins with ! is single keys pressed
(ACCEPT ... AT, GETKEY, KEY), {13} a key by its code: !ADA{13}"""
import os
import re
import sim

LANG, EXT = 'cobol', '.CBL'
if os.environ.get('MACHINE') == 'c128':
    import sim128
    from sim128 import sys_address
    PRG, MACHINE = 'cobol128.prg', sim128.machine(sim.C64)
else:
    from sim import sys_address
    PRG, MACHINE = 'cobol.r64', sim.C64
PRG = open(PRG, 'rb').read()


def run(program, keys, files):
    disk = sim.Disk({(n + EXT).encode(): ('U', t.replace('\n', '\r').encode('latin-1') + b'\r')
                     for n, t in dict(files, EXAMPLE=program).items()})
    lines = [k for k in keys if k[:1] != '!']
    press = [int(m[1]) if m[1] else ord(m[0]) for k in keys if k[:1] == '!' for m in re.finditer(r'\{(\d+)\}|.', k[1:])]
    c = MACHINE(['LOAD "EXAMPLE"', 'RUN'] + lines + ['BYE'], press, disk, None, max_steps=60_000_000)
    c.load_prg(PRG)
    return c.run(sys_address(PRG)).split('\nRUN\n', 1)[-1].rsplit('\nREADY.', 1)[0]
