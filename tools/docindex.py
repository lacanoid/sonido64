#!/usr/bin/env python3
"""docs/FIGURES.md: the documentation's figures and tables, listed.

    docindex.py DOCS_DIR OUT

Figures are the pictures (![alt](img/...)), named by their alt text;
tables are the Markdown tables, named by the section they are in and
their columns. Both numbered in reading order: the docs in the order
docs/README.md links them, then any others (docs/languages too); within one, top to bottom.
Run by make, so the list stays current.
"""
import os, re, sys

docs, out = sys.argv[1:3]
OWN = os.path.basename(out)

def anchor(h):
    h = h.strip().lower()
    h = re.sub(r'[^\w\- ]', '', h)
    return h.replace(' ', '-')

order = []
for m in re.finditer(r'\]\(((?:[a-z]+/)*[A-Z0-9-]+\.md)', open(os.path.join(docs, 'README.md')).read()):
    if m.group(1) not in order:
        order.append(m.group(1))
order = ['README.md'] + [f for f in order if f != 'README.md']
order += sorted(f for f in (os.path.relpath(os.path.join(d, n), docs) for d, _, ns in os.walk(docs) for n in ns)
                if f.endswith('.md') and not f.startswith('img/') and f not in order)
order = [f for f in order if f not in (OWN, 'GLOSSARY.md') and os.path.exists(os.path.join(docs, f))]

figs, tabs = [], []
for f in order:
    title, sec, aid = f, '', ''
    lines = open(os.path.join(docs, f)).read().split('\n')
    fence = False
    i = 0
    while i < len(lines):
        l = lines[i]
        if l.startswith('```'):
            fence = not fence
        elif not fence and l.startswith('#'):
            h = l.lstrip('#').strip()
            if l.startswith('# '):
                title = h
            sec, aid = h, anchor(h)
        elif not fence:
            for m in re.finditer(r'!\[([^\]]*)\]\(((?:\.\./)*img/[^)\s]+)\)', l):
                figs.append((m.group(1) or os.path.basename(m.group(2)), f, sec, aid, os.path.normpath(os.path.join(os.path.dirname(f), m.group(2)))))
            if l.startswith('|') and i + 1 < len(lines) and re.match(r'^\|[\s:|-]+\|\s*$', lines[i + 1]):
                cols = [c.strip().strip('*`') for c in l.strip().strip('|').split('|')]
                n = 0
                j = i + 2
                while j < len(lines) and lines[j].startswith('|'):
                    n += 1; j += 1
                tabs.append((sec or title, f, aid, cols, n))
                i = j
                continue
        i += 1

def where(f, sec, aid):
    name = f[:-3]
    return f'[{name}]({f}#{aid})' if aid else f'[{name}]({f})'

o = ['# Figures and tables', '',
     'Every picture and table in the documentation, in reading order (the docs as [README.md](README.md) lists them). Made by `tools/docindex.py` at each `make`: do not edit by hand. Words used throughout are in the [glossary](GLOSSARY.md).', '',
     f'## Figures ({len(figs)})', '', '| # | Figure | Where |', '| --- | --- | --- |']
for n, (alt, f, sec, aid, src) in enumerate(figs, 1):
    o.append(f'| {n} | [{alt}]({src}) | {where(f, sec, aid)}{", " + sec if sec else ""} |')
o += ['', f'## Tables ({len(tabs)})', '', '| # | Table | Columns | Rows | Where |', '| --- | --- | --- | --- | --- |']
for n, (sec, f, aid, cols, rows) in enumerate(tabs, 1):
    c = ', '.join(x for x in cols if x).replace('|', '/')
    o.append(f'| {n} | {sec} | {c} | {rows} | {where(f, sec, aid)} |')
new = '\n'.join(o) + '\n'
if not os.path.exists(out) or open(out).read() != new:
    open(out, 'w').write(new)
print(f'{out}: {len(figs)} figures, {len(tabs)} tables')
