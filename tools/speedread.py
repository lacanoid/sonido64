#!/usr/bin/env python3
"""speedread.py - ISHOWSPEED's results (docs/ISHOWSPEED.md) as a markdown
table, ready to paste into docs/SPEED.md.

    speedread.py DISK.d81|DISK.d64      SPEED.RES on the disk image (c1541)
    speedread.py FILE                   the file itself (SPEED.RES as
                                        PETSCII, or SPEED-BUILD-007.RES as
                                        tools/u64get.py fetches it; ASCII
                                        text too)
    options: --setup TEXT   a first column saying where it was measured
                            (e.g. "VICE 3.8, true drive")
             --raw          the runs as text (PETSCII -> ASCII), no table

The file holds one block per run, appended:

    ISHOWSPEED V0.01  BUILD RUN64 2612121530
    MACHINE PAL  JIFFYDOS NO  REU YES
    DRIVE 9  CBM DOS V2.6 1541
    LOAD PRG        16386 B  41.234 S  397 B/S  40625342 CYC
    SAVE @0: PRG    16386 B  45.000 S  364 B/S  44336160 CYC  @0: SAFE
    READ SEQ        ERROR 62
    END

One row per drive and test; the figure goes in the column the machine
says: Stock (JIFFYDOS NO) or JiffyDOS (YES). A later run of the same
drive, test and column replaces an earlier one.
"""
import glob, os, re, subprocess, sys, tempfile

def pet2asc(data):
    """PETSCII text (the lower and upper case set) -> ASCII, as
    tools/checkread.py; plain ASCII (LF line ends) is left as it is."""
    if b'\n' in data and b'\r' not in data:
        return data.decode('latin-1')
    out = []
    for c in data:
        if c == 0x0D:
            out.append('\n')
        elif c == 0x0A:
            pass
        elif 0x41 <= c <= 0x5A:
            out.append(chr(c + 0x20))
        elif 0xC1 <= c <= 0xDA:
            out.append(chr(c - 0x80))
        elif 0x61 <= c <= 0x7A:
            out.append(chr(c - 0x20))
        elif c == 0xA0:
            out.append(' ')
        elif 0x20 <= c <= 0x40 or c in (0x5B, 0x5D):
            out.append(chr(c))
        else:
            out.append('?')
    return ''.join(out)

def c1541():
    for p in sorted(glob.glob('/Applications/vice-*/bin/c1541')) + ['c1541']:
        if p == 'c1541' or os.path.exists(p):
            return p

def from_image(path, name='speed.res'):
    with tempfile.TemporaryDirectory() as d:
        out = os.path.join(d, 'res')
        for t in ',s', ',u', ',p':
            subprocess.run([c1541(), '-attach', path, '-read', name + t, out],
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            if os.path.exists(out):
                return open(out, 'rb').read()
    sys.exit(f'{path}: no file "{name}" on it')

FIG = re.compile(r'^(?P<name>.+?)\s{2,}(?:(?P<bytes>\d+) B\s+)?(?P<sec>[\d.]+) S\s+'
                 r'(?:(?P<rate>\d+) B/S\s+)?(?P<cyc>\d+) CYC\s*(?P<note>.*)$')
WORD = re.compile(r'^(?P<name>.+?)\s{2,}(?P<word>ERROR \d+(?:  .*)?|SKIPPED|STOPPED|NO REU|NO FILE|N/A)\s*$')

def detail(name, h):
    """ISHOWSPEED 0.21's twelve bytes after a test of the Ultimate's drive
    (cmds/ishowspeed_d.inc), in words"""
    b = [int(x, 16) for x in h.split()]
    w = lambda i: b[i] | b[i + 1] << 8
    out = []
    if b[0]:
        out.append('no status' if b[0] == 255 else f'status {b[0]}')
    if b[1]:
        out.append(f'then {b[1]}')
    if w(2):
        out.append(f'to ${w(2):04X}')
    out.append(f'{b[4]} jiffies')
    if b[5]:
        out.append({1: 'into the RAM', 2: 'into the I/O', 3: 'into both'}.get(b[5], '?') if ' TO ' in name and 'REU' not in name
                   else f'{b[5]} packets' if name.startswith('READ ON') or name == 'DIRECT READ' else f'{b[5]} of 50 wrong')
    if w(10):
        out.append(f'{w(10)} bytes wrong, the first at {w(6)}: ${b[8]:02X}, not ${b[9]:02X}')
    elif w(6):
        out.append(f'the bus: to ${w(6):04X}')
    return ', '.join(out)

def runs(text):
    """the runs: dicts with build, machine, jiffy, drive, results [(test,
    cell)]"""
    out, run = [], None
    for line in text.upper().splitlines():
        line = line.rstrip()
        if line.startswith('ISHOWSPEED'):
            run = {'build': line.split('BUILD', 1)[-1].strip(), 'machine': '',
                   'jiffy': False, 'drive': '?', 'results': []}
            out.append(run)
        elif run is None or not line:
            continue
        elif line.startswith('MACHINE '):
            run['machine'] = line[8:].strip()
            run['jiffy'] = 'JIFFYDOS YES' in line
        elif line.startswith('DRIVE '):
            run['drive'] = ' '.join(line[6:].split())
        elif line.startswith('= ') and run['results']:
            n, c = run['results'][-1]
            run['results'][-1] = n, c + '; ' + detail(n, line[2:])
        elif line == 'END':
            run = None
        else:
            m = FIG.match(line)
            if m:
                cell = f"{float(m['sec']):.3f} s"
                if m['rate']:
                    cell = f"{int(m['rate'])} B/s ({cell})"
                note = m['note'].strip()
                if note:
                    note = note.lower()
                    if note == '1 files':
                        note = '1 file'
                    cell += ', ' + note
                run['results'].append((m['name'].strip(), cell))
                continue
            m = WORD.match(line)
            if m:
                run['results'].append((m['name'].strip(), m['word'].lower()))
    return out

def table(rs, setup=None):
    rows, order = {}, []
    for r in rs:
        col = 'jiffy' if r['jiffy'] else 'stock'
        drive = f"{r['drive']} ({r['machine'].split()[0] if r['machine'] else '?'})"
        for test, cell in r['results']:
            k = (drive, test)
            if k not in rows:
                rows[k] = {}
                order.append(k)
            rows[k][col] = cell
    head = (['Setup'] if setup else []) + ['Drive', 'Test', 'Stock', 'JiffyDOS']
    lines = ['| ' + ' | '.join(head) + ' |', '|' + ' --- |' * len(head)]
    for k in order:
        c = rows[k]
        cells = ([setup] if setup else []) + [k[0], k[1], c.get('stock', ''), c.get('jiffy', '')]
        lines.append('| ' + ' | '.join(cells) + ' |')
    builds = sorted({r['build'] for r in rs if r['build']})
    if builds:
        lines.append('')
        lines.append('Build(s): ' + ', '.join(builds))
    return '\n'.join(lines)

def main(argv):
    setup, raw, paths = None, False, []
    i = 0
    while i < len(argv):
        a = argv[i]
        if a == '--setup':
            setup = argv[i + 1]; i += 2; continue
        if a == '--raw':
            raw = True
        else:
            paths.append(a)
        i += 1
    if len(paths) != 1:
        sys.exit(__doc__)
    p = paths[0]
    data = from_image(p) if p.lower().endswith(('.d64', '.d81', '.d71')) else open(p, 'rb').read()
    text = pet2asc(data)
    if raw:
        print(text)
        return
    rs = runs(text)
    if not rs:
        sys.exit(f'{p}: no ISHOWSPEED runs in it')
    print(table(rs, setup))

if __name__ == '__main__':
    main(sys.argv[1:])
