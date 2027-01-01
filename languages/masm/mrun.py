"""MASM64's part of ../manualtest.py: a program as a file on the disk, LOADed and RUN (mtest.py's machine, C64.SYM
on its disk). The keys comment: what is typed after RUN (monitor commands, RUN again, MAKE). MACHINE=c128:
MASM128, its programs at $1300 where the manual has $C000 (mtest.py changes them on the way in and back)."""
import os
import re
if os.environ.get('MACHINE') == 'c128':
    os.environ['C128'] = '1'
import mtest

LANG, EXT = 'asm', '.ASM'
TABLE = b'C128.SYM' if mtest.M128 else b'C64.SYM'


def run(program, keys, files):
    text = lambda t: mtest.to128(t).replace('\n', '\r').encode('latin-1') + b'\r'
    disk = mtest.Disk({(n + EXT).encode(): ('U', text(t)) for n, t in dict(files, EXAMPLE=program).items()})
    disk.files[TABLE] = ('P', mtest.C64SYM)
    c = mtest.run(['LOAD "EXAMPLE"', 'RUN'] + keys + ['EXIT'], disk=disk, args='')
    out = re.sub(r'(\{18\})?\{\d+\}\{146\} \d+ |\{146\}(?=\{\d+\}\{146\})', '', c.text)     # (the block that fills up and the lines so far)
    out = re.sub(r'(\nPC=.*\n)Z(?=\S)', r'\1', out)        # (Z's prompt: what is typed goes over it)
    out = re.sub(r'\nA [0-9A-F]{4} (?=A [0-9A-F]{4} )', '\n', out)    # (A's too)
    return out.split('\nRUN\n', 1)[-1] + ('' if c.halt == 'returned' else '\n' + str(c.halt))
