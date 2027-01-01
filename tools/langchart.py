#!/usr/bin/env python3
"""langchart.py: docs/img/speeds_lang.svg (each language's benchmarks, times
as fast as BASIC V2), speeds_lang128.svg (in C128 mode, against BASIC 7) and
speeds_cbasic.svg (CBASIC's), from the tables in
docs/languages/LANGUAGES.md (Benchmarks) and docs/languages/CBASIC.md (Tried: the speed): change a
table, then run it again."""
import math, os, re
DOCS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'docs')
FAST, SLOW, INK, DIM, GRID = '#257de0', '#f47230', '#191919', '#666666', '#e5e5e5'


def table(doc, first):
    """the rows (cells) of the table whose head starts with these cells"""
    out = []
    for l in open(os.path.join(DOCS, doc), encoding='utf-8'):
        c = [x.strip() for x in l.strip().strip('|').split('|')] if l.startswith('|') else None
        if out and not c:
            break
        if out or (c and c[:len(first)] == first):
            out.append(c)
    return [out[0]] + out[2:]


def num(v):
    return '%.0f×' % v if v >= 9.95 else '%.1f×' % v if v >= 0.95 else '%.2f×' % v


def head(w, h, title, sub):
    return [f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}" font-family="Helvetica,Arial,sans-serif" font-size="12" fill="{INK}">',
            f'<rect width="{w}" height="{h}" fill="white"/>',
            f'<text x="12" y="24" font-size="16" font-weight="bold">{title}</text>',
            f'<text x="12" y="42" fill="{DIM}">{sub}</text>']


def bar(x0, x1, y, h, c):
    """a bar from x0, its far end rounded"""
    d, r = (1, min(4, abs(x1 - x0))) if x1 >= x0 else (-1, min(4, abs(x1 - x0)))
    return (f'<path d="M{x0:.1f} {y} H{x1 - d * r:.1f} Q{x1:.1f} {y} {x1:.1f} {y + r:.1f} V{y + h - r:.1f} '
            f'Q{x1:.1f} {y + h} {x1 - d * r:.1f} {y + h} H{x0:.1f} Z" fill="{c}">')


def save(name, s):
    open(os.path.join(DOCS, 'img', name), 'w', encoding='utf-8').write('\n'.join(s + ['</svg>']) + '\n')


def languages(first, name, title, base):
    t = table('languages/LANGUAGES.md', first)
    names, rows = t[0][1:-1], [(r[0], [float(x) if x != '-' else 0 for x in r[1:]]) for r in t[1:]]
    n_l = len(names)
    names.sort(key=lambda n: -sum(r[t[0].index(n) - 1] and r[-1] / r[t[0].index(n) - 1] for _, r in rows))
    top = 3 if max(r[-1] / x for _, r in rows for x in r if x) > 60 else 1      # the scale: to 1000, or 10
    W, L, bh, step, ph = 760, 78, 14, 20, n_l * 20 + 58
    pw = (W - 2 * L - 60) / 2
    s = head(W, 62 + (len(rows) + 1) // 2 * ph, title, f'the line at 1 is {base}; each step of the scale is 10 times; right is faster')
    for i, (test, v) in enumerate(rows):
        x0, y0 = L + (i % 2) * (pw + L + 30), 66 + (i // 2) * ph
        X = lambda r: x0 + 50 + (pw - 84) * (math.log10(r) + 1.05) / (top + (1.2 if top == 3 else 1.55))
        s.append(f'<text x="{x0 - 66}" y="{y0 + 10}" font-weight="bold">{test}</text>')
        for k in (0.1, 1, 10, 100, 1000)[:top + 2]:
            s.append(f'<line x1="{X(k):.1f}" x2="{X(k):.1f}" y1="{y0 + 16}" y2="{y0 + 20 + n_l * step}" stroke="{DIM if k == 1 else GRID}"/>')
            s.append(f'<text x="{X(k):.1f}" y="{y0 + 34 + n_l * step}" text-anchor="middle" font-size="11" fill="{DIM}">{k:g}</text>')
        for j, n in enumerate(names):
            y = y0 + 21 + j * step
            s.append(f'<text x="{x0 + 4}" y="{y + 11}" text-anchor="end"' + (' font-weight="bold"' if n == 'CBASIC' else '') + f'>{n}</text>')
            if not v[t[0].index(n) - 1]:       # (not measured)
                s.append(f'<text x="{X(1) + 5:.1f}" y="{y + 11}" font-size="11" fill="{DIM}">not measured</text>')
                continue
            r = v[-1] / v[t[0].index(n) - 1]
            s.append(bar(X(1), X(r), y, bh, FAST if r >= 1 else SLOW) + f'<title>{n}, {test}: {num(r)}</title></path>')
            s.append(f'<text x="{X(r) + (5 if r >= 1 else -5):.1f}" y="{y + 11}" font-size="11"' + ('' if r >= 1 else ' text-anchor="end"') + f'>{num(r)}</text>')
    save(name, s)


def cbasic():
    rows = []
    for first, col in ((['', 'BASIC', 'CBASIC'], 2), (['', 'BASIC', 'as designed'], 3)):
        for r in table('languages/CBASIC.md', first)[1:]:
            rows.append((r[0].split(' (')[0], float(r[1]) / float(r[col])))
    rows.sort(key=lambda r: -r[1])
    W, L, step = 760, 100, 20
    X = lambda v: L + (W - L - 60) * v / 30
    H = 66 + len(rows) * step + 28
    s = head(W, H, 'CBASIC: times as fast as the C64’s own BASIC', 'the examples and the benchmarks; the line at 1 is BASIC V2')
    for k in (0, 1, 10, 20, 30):
        s.append(f'<line x1="{X(k):.1f}" x2="{X(k):.1f}" y1="56" y2="{62 + len(rows) * step}" stroke="{DIM if k == 1 else GRID}"/>')
        s.append(f'<text x="{X(k):.1f}" y="{77 + len(rows) * step}" text-anchor="middle" font-size="11" fill="{DIM}">{k}</text>')
    for j, (n, r) in enumerate(rows):
        y = 61 + j * step
        s.append(f'<text x="{L - 8}" y="{y + 11}" text-anchor="end">{n}</text>' + bar(X(0), X(r), y, 14, FAST) + f'<title>{n}: {num(r)}</title></path>')
        s.append(f'<text x="{X(r) + 5:.1f}" y="{y + 11}" font-size="11">{num(r)}</text>')
    save('speeds_cbasic.svg', s)


languages(['C64', 'MASM64'], 'speeds_lang.svg', 'Times as fast as the C64’s own BASIC', 'BASIC V2')
languages(['C128 mode', 'FORTH128'], 'speeds_lang128.svg', 'C128 mode: times as fast as the C128’s own BASIC', 'BASIC 7')
cbasic()
