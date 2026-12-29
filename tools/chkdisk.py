#!/usr/bin/env python3
"""The TO TEST list for one disk: only its items.

    chkdisk.py DISK IN OUT        DISK: main, cli, lang1 or lang2

(the user, 2026-12-18: "put only relevant items into each disks
release.chk"; all on the diagnostics disk since 2026-12-29). An item ("[ ] ..." and the lines under it, indented or
^NAME) goes on one disk, the one it is tried on: a languages' one when it
names one (LANG1, LANG2), the CLI disk's when it names a command (CLI), else the
main disk's; the first item naming a program gets a run line for it
(RUN). A release's group, or a section, left with no item is left
out. The first line gets the disk's name.
"""
import re, sys

# each item on one disk, the one it is best tried on (no item twice)
LANG1 = set('FORTRAN FORTRAN128 COBOL COBOL128 BREAKOUT BREAKOUT.FOR POLYSORT FFT LANGUAGES XBASE CBASIC'.split())
LANG2 = set('APL APL128 LIFE LIFESND FORTH LANDER LOGO ALJABR MASM64 SNOBOL PROLOG'.split())
CLI = set('CLI CLI128 IMON IMON128 CHOOSE PIP DUP UPDATEDB VI128 STARTUP.BAT BATCH'.split())


def disks(item):
    words = {w.rstrip('.') for w in re.findall(r'[A-Z0-9#.]+', ' '.join(item).upper())}
    if words & LANG1:
        return {'lang1'}
    if words & LANG2:
        return {'lang2'}
    if words & CLI:
        return {'cli'}
    return {'main'}


# a run line (`    ^NAME`, docs/CHECKLIST.md) under the first item that
# names a program (the user, 2026-12-18: "and links to run programs
# directly from checklist where program name first appears"): the word
# in the item, the program run, the disks it is on
RUN = {
    **{w: (w, {'main'}) for w in 'KLING MIDIPLAY KLANG TXED64 CALC ISHOWSPEED KEYCAPS '
       'PALETTE REGEX NETUTIL PUZZLE BOXES UILAB PLANETS LISSAJOUS BALLS DEEPNOTE'.split()},
    'CLOCK': ('ALARMCLOCK', {'main'}),
    'PREFS': ('PREFS', {'main', 'cli'}), 'SYSINFO': ('SYSINFO', {'main', 'cli'}),
    'READ': ('READ', {'main', 'cli', 'lang1', 'lang2'}),
    'CLI': ('CLI', {'main', 'cli', 'lang1', 'lang2'}),
    'FORTRAN': ('FORTRAN', {'lang1'}), 'COBOL': ('COBOL', {'lang1'}),
    'APL': ('APL', {'lang2'}), 'FORTH': ('FORTH', {'lang2'}), 'MASM64': ('MASM64', {'lang2'}), 'SNOBOL': ('SNOBOL', {'lang2'}), 'PROLOG': ('PROLOG', {'lang2'}),
    'ALJABR': ('ALJABR', {'lang2'}), 'XBASE': ('XBASE', {'lang1'}),
    'CBASIC': ('CBASIC', {'lang1'}),
}


def runline(item, disk, seen):
    """the item, with a run line for the first program it names that has
    none yet on this disk (none when the item has one already)"""
    if any(l.startswith('    ^') or l.startswith('^') for l in item):
        for l in item:
            if '^' in l:
                seen.add(l.split('^', 1)[1].split()[0].upper())
        return item
    for w in re.findall(r'[A-Z0-9]+', item[0][4:].upper()):
        if w in RUN:
            prog, ds = RUN[w]
            if disk in ds and prog not in seen:
                seen.add(prog)
                return item + ['    ^' + prog]
            return item
    return item


def main():
    disk, src, out = sys.argv[1:4]
    lines = open(src).read().split('\n')
    res, i = [], 0
    # the parts: a heading (a line, its underline), a group ("0.77:"),
    # an item; text lines kept as they are
    blocks = []          # (kind, lines)
    while i < len(lines):
        l = lines[i]
        if l.startswith('[ ]'):
            j = i + 1
            while j < len(lines) and (lines[j].startswith('    ') or lines[j].startswith('^')):
                j += 1
            blocks.append(('item', lines[i:j]))
            i = j
        elif re.match(r'^\d+\.\d+:$', l):
            blocks.append(('group', [l])); i += 1
        elif i + 1 < len(lines) and re.match(r'^-{3,}$', lines[i + 1]) and l:
            blocks.append(('head', lines[i:i + 2])); i += 2
        else:
            blocks.append(('text', [l])); i += 1
    keep = [k != 'item' or disk in disks(b) for k, b in blocks]
    # a group with no item kept, a heading with none up to the next heading
    for n, (k, b) in enumerate(blocks):
        if k in ('group', 'head'):
            m = n + 1
            while m < len(blocks) and blocks[m][0] not in (('head',) if k == 'head' else ('group', 'head')):
                m += 1
            if not any(keep[x] and blocks[x][0] == 'item' for x in range(n + 1, m)):
                for x in range(n, m):
                    if blocks[x][0] != 'text' or k == 'group':
                        keep[x] = False
                    elif k == 'head':
                        keep[x] = False
                if k == 'group' and m < len(blocks) and blocks[m - 1][0] == 'text':
                    pass
    seen = set()
    for n, (k, b) in enumerate(blocks):
        if keep[n]:
            if k == 'item':
                b = runline(b, disk, seen)
            res += b
    # where the programs are (docs/CHECKLIST.md, Where the programs are)
    at = next(i for i, l in enumerate(res) if re.match(r'^[=-]{3,}$', l)) + 1
    res[at:at] = ['', 'RUN FROM: _ANY_',
                  'ANY: LOOKS FOR A PROGRAM ITSELF. OR A',
                  'DRIVE, 10, OR A FOLDER ON IT:',
                  '10//RUN64/RUN64-%s.D81/' % disk.upper()]
    if res and disk != 'main':
        res[0] += ' (' + disk.upper() + ')'
    s = '\n'.join(res)
    s = re.sub(r'\n{3,}', '\n\n', s)
    open(out, 'w').write(s)


main()
