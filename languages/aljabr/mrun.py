"""ALJABR64's part of manualtest.py: the lines typed at the > prompt, what comes back (without the
lines typed). <!-- keys: worksheet -->: the block is keys on the worksheet instead, one a line, with what
is typed after it (and RETURN): "A (x+1)^2", "E", "DEL"; the screen's rows come back"""
from tests import PRG, fromp, topet     # (first: sheettest puts .., which has a tests.py too, before this folder)
import sheettest
from sim import C64, Disk, sys_address

LANG, EXT = 'aljabr', '.ALJ'
KEYS = {n: getattr(sheettest, n) for n in ('UP', 'DOWN', 'LEFT', 'RIGHT', 'DEL', 'HOME', 'F3', 'NEW', 'OPEN', 'SAVE', 'STOP')}
KEYS['RETURN'] = sheettest.CR


def run(program, keys, files):
    lines = program.split('\n')
    disk = {(n + EXT).encode(): ('U', topet(t.replace('\n', '\r')).encode('latin-1') + b'\r') for n, t in files.items()}
    if keys == ['worksheet']:
        items, shown = [], []
        for l in lines:
            key, _, text = l.partition(' ')
            items += [KEYS[key] if key in KEYS else key.lower()] + ([text.strip(), sheettest.CR] if text.strip() else [])
        sheettest.sheet(items + [lambda c: shown.extend(sheettest.screen(c))], disk=disk)
        return '\n'.join(shown)
    prg = open(PRG, 'rb').read()
    c = C64([topet(l) for l in lines] + [topet('bye')], keys=[sheettest.F3], disk=Disk(disk), max_steps=900_000_000)
    c.load_prg(prg)
    c.run(sys_address(prg))
    parts = fromp(c.out).split('\n> ')[1:len(lines) + 1]
    return '\n'.join(p.split('\n', 1)[1].rstrip('\n') for p in parts if p.partition('\n')[2].strip('\n'))
