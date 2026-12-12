#!/usr/bin/env python3
"""speedchart.py: docs/img/speeds.svg (bytes a second) and speeds_rel.svg
(times a stock 1541) from the measurements below (ISHOWSPEED's results,
docs/SPEED.md). Add a row to CFG when a new drive is measured."""
import os
TESTS = ['LOAD', 'READ PRG (CHRIN)', 'READ SEQ', 'SAVE', 'WRITE SEQ']
CFG = [  # name, [LOAD, CHRIN, READ SEQ, SAVE, WRITE SEQ], colour
    ('1541 stock (VICE)', [388, 381, 380, 349, 325], '#9aa5b1'),
    ('1581 stock (VICE)', [494, 491, 491, 656, 680], '#4a7fb5'),
    ('host folder (VICE)', [725, 741, 742, 871, 905], '#5aa469'),
    ('1541 stock (U64)', [384, 382, 378, 384, 360], '#6b7a8f'),
    ('sd2iec stock (U64)', [499, 499, 499, 829, 860], '#8e6bbf'),
    ('1541 JiffyDOS (U64)', [3013, 526, 478, 358, 321], '#e3b23c'),
    ('1581 JiffyDOS (U64)', [6418, 582, 584, 511, 519], '#d9822b'),
    ('sd2iec JiffyDOS (U64)', [8241, 603, 603, 553, 564], '#b5482f'),
]
IMG = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'docs', 'img')


def chart(name, title, value, cap, ticks, fmt):
    n = len(CFG); bh, gap = 12, 2; gh = n * bh + (n - 1) * gap + 20
    L, R, T, W = 130, 70, 50, 760
    pw = W - L - R; H = T + gh * len(TESTS) + 106
    X = lambda v: L + pw * min(v, cap) / cap
    s = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" font-family="Helvetica,Arial,sans-serif" font-size="12">',
         f'<rect width="{W}" height="{H}" fill="white"/>',
         f'<text x="10" y="24" font-size="16" font-weight="bold">{title}</text>']
    bot = T + gh * len(TESTS) - 14
    for v in ticks:
        one = name.endswith('rel.svg') and v == 1
        s.append(f'<line x1="{X(v):.1f}" x2="{X(v):.1f}" y1="{T - 6}" y2="{bot}" stroke="{"#999" if one else "#e5e5e5"}"' + (' stroke-dasharray="4 3"' if one else '') + '/>')
        s.append(f'<text x="{X(v):.1f}" y="{bot + 16}" text-anchor="middle" fill="#666">{fmt(v)}</text>')
    for i, t in enumerate(TESTS):
        y0 = T + gh * i
        s.append(f'<text x="{L - 10}" y="{y0 + n * (bh + gap) / 2 + 2}" text-anchor="end" font-weight="bold">{t}</text>')
        for j, (nm, vals, c) in enumerate(CFG):
            v = value(vals, i); y = y0 + j * (bh + gap)
            s.append(f'<rect x="{L}" y="{y}" width="{X(v) - L:.1f}" height="{bh}" fill="{c}"/>')
            if v > cap:
                xx = X(cap) - 30
                s.append(f'<path d="M{xx - 4} {y + bh + 2} L{xx + 4} {y - 2} M{xx + 4} {y + bh + 2} L{xx + 12} {y - 2}" stroke="white" stroke-width="3"/>')
                s.append(f'<text x="{X(cap) + 6:.1f}" y="{y + bh - 2}" font-weight="bold" font-size="11" fill="{c}">{fmt(v)}</text>')
            else:
                s.append(f'<text x="{X(v) + 5:.1f}" y="{y + bh - 2}" font-size="10">{fmt(v)}</text>')
    for j, (nm, vals, c) in enumerate(CFG):
        lx, ly = 10 + (j % 3) * 245, H - 76 + (j // 3) * 18
        s.append(f'<rect x="{lx}" y="{ly - 10}" width="12" height="12" fill="{c}"/><text x="{lx + 18}" y="{ly}">{nm}</text>')
    s.append('</svg>')
    open(os.path.join(IMG, name), 'w').write('\n'.join(s))


chart('speeds.svg', 'Drive speeds measured so far (bytes a second, 16 KB file)',
      lambda vals, i: vals[i], 1000, range(0, 1001, 200), lambda v: f'{v:g}')
base = CFG[0][1]
chart('speeds_rel.svg', 'Relative drive speed: times a stock 1541 (16 KB file)',
      lambda vals, i: vals[i] / base[i], 3.0, [k * 0.5 for k in range(7)], lambda v: f'{v:.1f}×' if v % 0.5 else f'{v:g}×')
