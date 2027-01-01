"""FORTRAN's part of manualtest.py: a program as a file on the disk, LOADed and RUN (MACHINE=c128: FORTRAN128)"""
import os
import sim

LANG, EXT = 'fortran', '.FOR'
if os.environ.get('MACHINE') == 'c128':
    import sim128
    from sim128 import sys_address
    PRG, MACHINE, ROM = 'fortran128.prg', sim128.machine(sim.C64), {}
else:
    from sim import sys_address
    PRG, MACHINE, ROM = 'fortran.r64', sim.C64, {'rom': sim.roms()}
PRG = open(PRG, 'rb').read()


def run(program, keys, files):
    disk = sim.Disk({(n + EXT).encode(): ('U', t.replace('\n', '\r').encode('latin-1') + b'\r')
                     for n, t in dict(files, EXAMPLE=program).items()})
    c = MACHINE(['LOAD "EXAMPLE"', 'RUN'] + keys + ['BYE'], (), disk, None, max_steps=60_000_000, **ROM)
    c.load_prg(PRG)
    return c.run(sys_address(PRG)).split('\nRUN\n', 1)[-1].rsplit('\nREADY.', 1)[0]
