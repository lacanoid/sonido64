"""SNOBOL's part of manualtest.py: a program (it has an END line) as a file on the disk, LOADed and RUN; any
other example's lines typed at the prompt as they stand, run() gives what comes back without them. Files:
NAME is NAME.SNO (a program), NOTES.TXT stays so. MACHINE=c128: SNOBOL128"""
import os
if os.environ.get('MACHINE') == 'c128':
    os.environ['C128'] = '1'
import stest

LANG, EXT = 'snobol', '.SNO'


def run(program, keys, files):
    lines = program.split('\n')
    typed = 'END' not in lines
    disk = stest.Disk({(n if '.' in n else n + EXT).encode(): ('S', t.replace('\n', '\r').encode('latin-1') + b'\r')
                       for n, t in files.items()})
    if not typed:
        disk.files[b'EXAMPLE.SNO'] = ('S', '\r'.join(lines).encode('latin-1') + b'\r')
        lines = ['LOAD "EXAMPLE"', 'RUN']
    c = stest.run(lines + keys, disk=disk, steps=200_000_000)
    text = c.text.split('READY.\n', 1)[-1]
    if not typed:
        return text.split('\nRUN\n', 1)[-1].rsplit('\nREADY.', 1)[0]
    out, at = [], 0
    for l in text.split('\n'):
        if at < len(lines) and l == lines[at]:
            at += 1                     # (the line typed, as the screen echoes it)
        else:
            out.append(l)
    return '\n'.join(out)
