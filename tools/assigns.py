#!/usr/bin/env python3
"""assigns.py OUT 'GAM: SYS:APPS/GAMES/, PIC: 10://PICTURES/, PIC: *://GFX/ /A'

The file ASSIGNS (docs/FILEAPI.md, Names and assigns): the assigns run64
has from its start, as ASSIGN /S and PREFS write it on the C64
(common/asgedit.inc): a load address, xdos64's table entries, a 0. An
assign is NAME: and a drive (8: to 30:, *: the system's) with a path, or another
assign's name and a path; /A after it: one more place for the name.
"""
import re, sys

PROG, SYS, F_AS, F_MORE, LMAX, ROOM = 0xFE, 0xFF, 0x80, 0x40, 63, 192 - 16 - 13 - 30


def entry(text):
    m = re.fullmatch(r'([A-Z]{1,4}):\s*(?:(\d{1,2}(?=:|\s*//)|\*):?\s*(//\S*|:\S*)?|([A-Z]{1,4}:\S*))(\s*/A)?', text.strip().upper())
    if not m or m[1] in ('U', 'PROG', 'SYS'):
        raise ValueError(f'{text.strip()}: an assign is NAME: 10://FOLDER/ or NAME: SYS:FOLDER/')
    name, drive, path, other, more = m.groups()
    dev = 0 if other else SYS if drive == '*' else int(drive)
    if not other and drive != '*' and not 8 <= dev <= 30:
        raise ValueError(f'{text.strip()}: a drive is 8: to 30:, or *:')
    s = ('' if more else name + ':') + (other or path or '')
    n = 2 + len(s)
    if n > LMAX:
        raise ValueError(f'{text.strip()}: too long')
    return bytes([n | (F_AS if other else 0) | (F_MORE if more else 0), dev]) + s.encode('ascii')


def make(text):
    b = b''.join(entry(t) for t in text.split(',') if t.strip())
    if len(b) > ROOM:
        raise ValueError(f'{len(b)} bytes of assigns: {ROOM} at most')
    return b'\x00\x51' + b + b'\0'


if __name__ == '__main__':
    try:
        open(sys.argv[1], 'wb').write(make(sys.argv[2]))
    except ValueError as e:
        sys.exit(str(e))
