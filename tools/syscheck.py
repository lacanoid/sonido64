#!/usr/bin/env python3
"""syscheck.py ROM_INC SYS_INC SOURCE...

common/sys.inc is the subset of common/rom.inc the programs include.
Fails when a name in sys.inc is not in rom.inc or has another value there.
Warns when an undocumented routine or a system variable in sys.inc is used
by none of the sources (the documented part and the memory areas are kept
whole on purpose).
"""
import re, sys

def symbols(path):
    out, section = {}, ''
    for line in open(path):
        if line.startswith('; Documented') or line.startswith('; 1. Documented') \
                or line.startswith('; Memory areas'):
            section = 'doc'
        elif line.startswith('; Undocumented') or line.startswith('; 2.') or \
                line.startswith('; System') or line.startswith('; 3.'):
            section = 'rest'
        m = re.match(r'^([A-Za-z_][A-Za-z0-9_]*)\s*=\s*\$([0-9A-Fa-f]+)', line)
        if m:
            out[m.group(1)] = (int(m.group(2), 16), section)
    return out

def main():
    rom, sysi, sources = sys.argv[1], sys.argv[2], sys.argv[3:]
    r, s = symbols(rom), symbols(sysi)
    bad = 0
    for name, (val, _) in s.items():
        if name not in r:
            print(f'{sysi}: {name} is not in {rom}'); bad = 1
        elif r[name][0] != val:
            print(f'{sysi}: {name} = ${val:04X}, but ${r[name][0]:04X} in {rom}'); bad = 1
    text = ''.join(re.sub(r';.*', '', open(f).read()) for f in sources)
    for name, (_, section) in s.items():
        if section == 'rest' and not re.search(r'\b%s\b' % re.escape(name), text):
            print(f'{sysi}: warning: {name} is not used')
    sys.exit(bad)

if __name__ == '__main__':
    main()
