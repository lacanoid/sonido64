#!/usr/bin/env python3
"""syscheck.py ROM_INC SYS_INC SOURCE...

common/sys.inc is the subset of common/rom.inc the programs include.
Fails when a name in sys.inc is not in rom.inc or has another value there.
Warns when an undocumented routine or a system variable in sys.inc is used
by none of the sources (the documented part and the memory areas are kept
whole on purpose).

    syscheck.py --subset ROM_INC SOURCE...

For the languages (languages/*.asm: their own assembler, no includes, so
each keeps its own subset of the names, and they may use more of BASIC's
ROM than our programs, the user, 2026-12-13: "keep separate variations
for languages as they use more ROM"): every name a source defines that
rom.inc has must have rom.inc's value; a ROM address ($A000-$BFFF,
$E000-$FFFF) under a name rom.inc does not have is reported too.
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

def subset(rom, sources):
    r = symbols(rom)
    byval = {}
    for n, (v, _) in r.items():
        byval.setdefault(v, n)
    bad = 0
    for f in sources:
        for name, (val, _) in symbols(f).items():
            if name in r:
                if r[name][0] != val:
                    rom_addr = 0xA000 <= val <= 0xBFFF or val >= 0xE000
                    print(f'{f}: {"" if rom_addr else "warning: "}{name} = ${val:04X}, but ${r[name][0]:04X} in {rom}'
                          + ('' if rom_addr else ' (its own name, not the ROM\'s?)'))
                    bad |= rom_addr
            elif 0xA000 <= val <= 0xBFFF or val >= 0xE000:
                hint = f' (rom.inc: {byval[val]})' if val in byval else ''
                print(f'{f}: {name} = ${val:04X} is not named in {rom}{hint}'); bad = 1
    sys.exit(bad)

def main():
    if sys.argv[1] == '--subset':
        return subset(sys.argv[2], sys.argv[3:])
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
