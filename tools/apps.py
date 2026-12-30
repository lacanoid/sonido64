#!/usr/bin/env python3
"""apps.py - Minibench's apps table, -APPS, made from the apps' resource
lines (docs/RESOURCES.md, Apps as NAME.R64): what Minibench writes itself
after reading the .R64 files (F7, SCAN), so a fresh disk needs no reading.

    apps.py OUT.txt ['=.EXT *://:NAME.R64' ...] NAME.r64.txt:NAME.prg ... [NAME.app.txt ...]

OUT.txt: numbered lines for tools/lines.py (the resource file at $A000).
App n (from 0) is lines 100 x (n + 1) on: its ^ line, resolved as
Minibench does (a name without a path in the root: ^*:NAME is
^*://:NAME; * stays: the drive -APPS is on), then its letters, one line
(+... !... #..., docs/SYS.md, The letters; none: no line), then a line
for each document kind it claims (. an extension, , a CBM type).

A NAME.r64.txt (the lines the build puts in NAME.R64) has no ^ line: the
program is the file itself, ^*://:NAME.R64; its letters are prog_info's
(the program's source), read from the built program NAME.prg after the
colon: its line 20, REMX +... #..., as Minibench's SCAN reads it. A
NAME.app.txt (CLI's) names its program in its ^ line and has its letters
in its own + ! # lines. A NAME.r64 alone (a built app, no .txt; the
languages', languages/; NAME.r64=OTHER.R64: its name on the disk, when
another; NAME.r64@LANGS: in the folder LANGS of APPS): everything from its REMX lines, as UPDATEDB
reads them. The other kinds (? = ;) are not kept: Minibench's
table has no room for them. No override lines (=.MID *://:KLANG.R64,
docs/RESOURCES.md): the first claimer is every kind's app until PREFS's
TYPES page sets another.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lines

LET_LEN = 23                    # Minibench keeps this many characters

def prg_lines(path):
    """A program's resource lines (REMX lines, tools/lines.py): (number,
    the text after REMX and its space); its other lines passed over."""
    return prg_lines_of(open(path, 'rb').read())

def prg_lines_of(b):
    load = b[0] | b[1] << 8
    out, i = [], 2
    while i + 4 <= len(b):
        link = b[i] | b[i + 1] << 8
        if link == 0:
            break
        num = b[i + 2] | b[i + 3] << 8
        j = b.index(0, i + 4)
        text = b[i + 4:j]
        if text[:2] == lines.REMX[:2]:
            out.append((num, text[3:]))
        i = link - load + 2
    return out

def app(path):
    path, _, prg = path.partition(':')
    path, _, own = path.partition('=')
    path, _, sub = path.partition('@')      # NAME.r64@LANGS: in that folder of APPS
    spec, docs, lets = None, [], []
    base = os.path.basename(path)
    if base.endswith('.r64.txt'):
        spec = '^*://:' + base[:-len('.r64.txt')].upper() + '.R64'
    if base.lower().endswith('.r64'):      # a built app alone: all from its REMX lines
        spec = '^*://:' + (sub + '/' if sub else '') + (own or base).upper()
        src = prg_lines(path)
    else:
        src = lines.read(path)
    if prg:
        src = [l for l in prg_lines(prg) if l[1][:1] in b'+!#'] + src
    for _, text in src:
        t = text.decode('ascii')
        if t.startswith('^') and spec is None:
            dev, _, name = t[1:].partition(':')
            if ':' not in name:
                name = '//:' + name
            spec = '^' + dev + ':' + name
        elif t[:1] in '.,' and t:
            docs += [w for w in t.split() if w[:1] in '.,' and len(w) > 1]
        elif t[:1] in '+!#' and t:
            lets += t.split()
    if spec is None:
        sys.exit(f'{path}: no ^ line')
    let = ' '.join(lets)
    if len(let) > LET_LEN:
        sys.exit(f'{path}: letters "{let}" longer than {LET_LEN}')
    return spec, let, docs

if __name__ == '__main__':
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    out = []
    args = sys.argv[2:]
    while args[0].startswith('='):  # an override line first (docs/RESOURCES.md)
        out.append(f'{len(out) + 1} {args.pop(0)}')
    for n, path in enumerate(args):
        spec, let, docs = app(path)
        k = 100 * (n + 1)
        out.append(f'{k} {spec}')
        if let:
            out.append(f'{k + 1} {let}')
        out += [f'{k + 1 + bool(let) + i} {d}' for i, d in enumerate(docs)]
    open(sys.argv[1], 'w').write('\n'.join(out) + '\n')
