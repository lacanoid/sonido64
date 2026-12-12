#!/usr/bin/env python3
"""apps.py - Minibench's apps table, -APPS, made from the apps' resource
lines (docs/RESOURCES.md, Apps as NAME.R64): what Minibench writes itself
after reading the .R64 files, so a fresh disk needs no reading.

    apps.py OUT.txt NAME.r64.txt ... [NAME.app.txt ...]

OUT.txt: numbered lines for tools/lines.py (the resource file at $A000).
App n (from 0) is lines 100 x (n + 1) on: its ^ line, resolved as
Minibench does (a name without a path in the root: ^*:NAME is
^*://:NAME; * stays: the drive -APPS is on), then a line for each
document kind it claims (. an extension, , a CBM type). A NAME.r64.txt
(the lines the build puts in NAME.R64) has no ^ line: the program is the
file itself, ^*://:NAME.R64; a NAME.app.txt (amon's) names its program in
its ^ line. The other kinds (? + ! # = ;) are not kept: Minibench's table
has no room for them.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lines

def app(path):
    spec, docs = None, []
    base = os.path.basename(path)
    if base.endswith('.r64.txt'):
        spec = '^*://:' + base[:-len('.r64.txt')].upper() + '.R64'
    for _, text in lines.read(path):
        t = text.decode('ascii')
        if t.startswith('^') and spec is None:
            dev, _, name = t[1:].partition(':')
            if ':' not in name:
                name = '//:' + name
            spec = '^' + dev + ':' + name
        elif t[:1] in '.,' and t:
            docs += [w for w in t.split() if w[:1] in '.,' and len(w) > 1]
    if spec is None:
        sys.exit(f'{path}: no ^ line')
    return spec, docs

if __name__ == '__main__':
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    out = []
    for n, path in enumerate(sys.argv[2:]):
        spec, docs = app(path)
        out.append(f'{100 * (n + 1)} {spec}')
        out += [f'{100 * (n + 1) + 1 + i} {d}' for i, d in enumerate(docs)]
    open(sys.argv[1], 'w').write('\n'.join(out) + '\n')
