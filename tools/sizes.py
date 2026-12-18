#!/usr/bin/env python3
"""Write docs/SIZES.md: the sizes of the programs, of Minibench's build
options, and of the modules (the launcher, the font, the Ultimate library
and its routines). Run after make (make sizes): the programs are read from
build/, Minibench's variants are assembled into build/sizes/.
"""
import os, re, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
B = os.path.join(ROOT, 'build')
V = os.path.join(B, 'sizes')
os.makedirs(V, exist_ok=True)

PRGNAME = {'amon': 'cli'}         # (amon's objects keep their name; the program is CLI)
def segs(mapfile):
    """{segment: (start, size)} from an ld65 map"""
    s, out = open(mapfile).read(), {}
    part = s[s.index('Segment list:'):s.index('Exports list')]
    for m in re.finditer(r'^(\w+)\s+([0-9A-F]{6})\s+([0-9A-F]{6})\s+([0-9A-F]{6})', part, re.M):
        out[m.group(1)] = (int(m.group(2), 16), int(m.group(4), 16))
    return out

def labels(lbl):
    out = {}
    for line in open(lbl):
        _, a, n = line.split()
        out[n.lstrip('.')] = int(a, 16)
    return out

def blocks(n):
    return -(-n // 254)

def mb(name, defs):
    """Minibench assembled with these settings: (file size, map)"""
    o, prg, mp = (os.path.join(V, name + x) for x in ('.o', '.prg', '.map'))
    d = sum((['-D', f'{k}={v}'] for k, v in defs.items()), [])
    subprocess.run(['ca65', '-I', 'mb', '-I', 'common', '--bin-include-dir', 'data/fonts'] + d
                   + ['-o', o, 'mb/mb64.s'], cwd=ROOT, check=True)
    subprocess.run(['ld65', '-C', 'mb/mb64.cfg', '-m', mp, '-o', prg, o], cwd=ROOT, check=True)
    return os.path.getsize(prg), segs(mp)

out = []
w = out.append
w('# Sizes')
w('')
w('The sizes of the programs, of Minibench\'s build options, and of the modules they are made of. '
  'Made by `tools/sizes.py` (`make sizes`) from the build; written again with every run, so do not edit it by hand.')
w('')
w('Bytes in the file (with the 2-byte load address); blocks on a 1541 (254 bytes each). '
  'In memory: the program\'s code and data from $0801 (the file, without what it copies elsewhere), '
  'then what it uses besides: BSS (variables, buffers) and parts copied away at the start.')
w('')

# --- the programs
w('## The programs')
w('')
w('| Program | Bytes | Blocks | What |')
w('| --- | ---: | ---: | --- |')
progs = [('run64', 'the boot program: the preferences, then the shell (the first file on the disk)'),
         ('ubench', 'Minibench, the Ultimate library built in (the second file on the disk, started by RUN64)'),
         ('bench', 'Minibench, the Ultimate library from xdos64'),
         ('mb64', 'Minibench in the ROM font, the library from xdos64'),
         ('sonido64', 'the effect editor'),
         ('imon', 'the command-line shell'),
         ('amon', 'CLI: imon with defined commands, and xdos64\'s REU part'),
         ('choose', 'the file chooser command'),
         ('info', 'the system report'),
         ('alarmclock', 'ALARM CLOCK: a clock, an alarm, a stopwatch and a timer'),
         ('boxes', 'a demo: boxes as fast as possible'),
         ('uilab', 'a demo: GUI ideas (controls, bars, dialogs, menus, pop-ups, skins)'),
         ('planets', 'a demo: the planets, the moon, the earth now'),
         ('xdos64', 'the core: the nucleus, the Ultimate library and its stub'),
         ('txed64', 'the text and BASIC editor'),
         ('checklist', 'a checklist: the RELEASE lists (font at $2000 included)'),
         ('read', 'the text reader: pages, find, a small Markdown (font at $2000 included)'),
         ('ishowspeed', 'the disk speed measurer (font at $2000 included)'),
         ('sysinfo', 'what is this machine: INFO as an app (font at $2000 included)'),
         ('calc', 'an RPN calculator, BASIC\'s floating point (font at $2000 included)')]
for p, what in progs:
    n = os.path.getsize(os.path.join(B, PRGNAME.get(p, p) + '.prg'))
    w(f'| {p.upper()} | {n} | {blocks(n)} | {what} |')
w('')

# --- the diagrams: what the shells and the core are made of, per source file
# Each program's object (built with -g) is linked again with --dbgfile into
# build/sizes/ (the same bytes: checked against build/), and the .dbg's
# line records give each byte of CODE, RODATA, DATA and EXEHDR the file
# that emitted it (a macro's bytes go to the file that uses the macro).
# The font, the launcher and the BSS are shown apart.
IMG = os.path.join(ROOT, 'docs', 'img', 'sizes')
os.makedirs(IMG, exist_ok=True)

def dbginfo(prog, cfg):
    """{segment: (start, size)}, {segment: {file: bytes}} for build/PROG.o"""
    prg, dbg = os.path.join(V, prog + '.prg'), os.path.join(V, prog + '.dbg')
    subprocess.run(['ld65', '-C', cfg, '--dbgfile', dbg, '-o', prg, os.path.join(B, prog + '.o')],
                   cwd=ROOT, check=True)
    if open(prg, 'rb').read() != open(os.path.join(B, PRGNAME.get(prog, prog) + '.prg'), 'rb').read():
        sys.exit(f'sizes.py: build/{prog}.prg is not what build/{prog}.o links to: run make first')
    rec = {'file': {}, 'seg': {}, 'span': {}}
    lines = []
    for l in open(dbg):
        kind, _, rest = l.rstrip('\n').partition('\t')
        if kind not in ('file', 'seg', 'span', 'line'):
            continue
        f = dict(kv.split('=', 1) for kv in re.findall(r'(\w+=(?:"[^"]*"|[^,]*))', rest))
        if kind == 'line':
            lines.append(f)
        else:
            rec[kind][int(f['id'])] = f
    seg = {int(i): (s['name'].strip('"'), int(s['start'], 16), int(s['size'], 16)) for i, s in rec['seg'].items()}
    own = {i: [None] * n for i, (_, _, n) in seg.items()}
    # macro lines (type 2) first, the lines that use them over them
    for f in sorted(lines, key=lambda f: f.get('type') == '2', reverse=True):
        if 'span' not in f:
            continue
        name = rec['file'][int(f['file'])]['name'].strip('"')
        for sp in f['span'].split('+'):
            s = rec['span'][int(sp)]
            o, n = int(s['start']), int(s['size'])
            own[int(s['seg'])][o:o + n] = [name] * n
    segs_, files = {}, {}
    for i, (nm, st, n) in seg.items():
        segs_[nm] = (st, n)
        c = files.setdefault(nm, {})
        for x in own[i]:
            c[x or '?'] = c.get(x or '?', 0) + 1
    return segs_, files

# a colour per file, the same in every figure and no two alike (mid
# colours on white); the program's own file blue in each
COL = {'mb/mb64.s': '#4e79a7', 'imon/imon.s': '#4e79a7', 'xdos/xdos64.s': '#4e79a7',
       'launcher': '#c9a227', 'font': '#79706e', 'other': '#d4d4d4'}
SPARE = ['#f28e2b', '#e15759', '#76b7b2', '#59a14f', '#d37295', '#499894', '#ff9da7', '#a0cbe8',
         '#edc948', '#fabfd2', '#b07aa1', '#9c755f', '#8cd17d', '#86bcb6', '#ffbe7d', '#b6992d',
         '#d4a6c8', '#bab0ac', '#f1ce63', '#a5c8a0']
def colour(k):
    if k not in COL:
        used = set(COL.values())
        COL[k] = next((c for c in SPARE if c not in used), '#cccccc')
    return COL[k]

def short(f):
    return {'launcher': 'LAUNCH (the launcher, copied away)', 'font': 'the font', 'xdosemb': 'xdosemb.bin'}.get(f, f.split('/')[-1])

def parts(segs_, files, extra=None):
    """the file's parts in order of size: [(name, bytes)], the BSS"""
    p = {}
    for sg, c in files.items():
        if sg in ('LOADADDR', 'ZEROPAGE', 'BSS', 'NULL') or segs_[sg][1] == 0:
            continue
        if sg in ('LAUNCH', 'FONT'):
            p[sg == 'LAUNCH' and 'launcher' or 'font'] = p.get(sg == 'LAUNCH' and 'launcher' or 'font', 0) + sum(c.values())
            continue
        for f, n in c.items():
            p[f] = p.get(f, 0) + n
    for f, n in (extra or {}).items():     # carved out of another file's bytes
        p[f] = n
    if extra:
        p['imon/amon.inc'] -= sum(extra.values())
    p['other'] = sum(n for f, n in p.items() if n < 40 and f not in ('launcher', 'font'))
    p = {f: n for f, n in p.items() if (n >= 40 or f in ('launcher', 'font')) and f != 'other' or f == 'other' and n}
    tail = [k for k in ('launcher', 'font', 'other') if k in p]
    body = sorted((f for f in p if f not in tail), key=lambda f: -p[f])
    return [(f, p[f]) for f in body + tail], segs_.get('BSS', (0, 0))[1]

def esc(s):
    return s.replace('&', '&amp;').replace('<', '&lt;').replace('>', '&gt;')

HATCH = ('<pattern id="hatch" width="6" height="6" patternUnits="userSpaceOnUse" patternTransform="rotate(45)">'
         '<rect width="6" height="6" fill="#eeeeee"/><line x1="0" y1="0" x2="0" y2="6" stroke="#9a9a9a" stroke-width="2"/></pattern>')
FONTF = 'font-family="Helvetica, Arial, sans-serif"'

def svg(w, h, body, title):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}" {FONTF} font-size="12">\n'
            f'<title>{esc(title)}</title>\n<defs>{HATCH}</defs>\n<rect width="{w}" height="{h}" fill="#ffffff"/>\n'
            + '\n'.join(body) + '\n</svg>\n')

def fits(text, w, px=6.6):
    return len(text) * px + 6 <= w

def bar(body, x, y, h, items, scale, bss):
    """a stacked bar: items [(name, bytes)], then the BSS hatched"""
    for f, n in items:
        w = n * scale
        body.append(f'<rect x="{x:.1f}" y="{y}" width="{w:.1f}" height="{h}" fill="{colour(f)}" stroke="#ffffff" stroke-width="1"/>')
        for t in (f'{short(f)} {n}', short(f), str(n)):
            if fits(t, w):
                body.append(f'<text x="{x + w / 2:.1f}" y="{y + h / 2 + 4}" text-anchor="middle" fill="#111111">{esc(t)}</text>')
                break
        x += w
    if bss:
        w = bss * scale
        body.append(f'<rect x="{x:.1f}" y="{y}" width="{w:.1f}" height="{h}" fill="url(#hatch)" stroke="#9a9a9a" stroke-width="1"/>')
        for t in (f'BSS {bss}', 'BSS', ''):
            if fits(t, w):
                body.append(f'<text x="{x + w / 2:.1f}" y="{y + h / 2 + 4}" text-anchor="middle" fill="#111111" '
                            f'paint-order="stroke" stroke="#eeeeee" stroke-width="3">{esc(t)}</text>')
                break
        x += w
    return x

def legend(body, x0, y, items, bss, width):
    """swatch, name and bytes, in rows; returns the y below"""
    x = x0
    ents = [(colour(f), f'{short(f)} {n}', False) for f, n in items] + ([(None, f'BSS {bss} (not in the file)', True)] if bss else [])
    for c, t, hatch in ents:
        w = 16 + len(t) * 6.6 + 14
        if x + w > x0 + width:
            x, y = x0, y + 18
        body.append(f'<rect x="{x:.1f}" y="{y - 10}" width="12" height="12" fill="{"url(#hatch)" if hatch else c}" stroke="#777777" stroke-width="0.5"/>')
        body.append(f'<text x="{x + 16:.1f}" y="{y}" fill="#222222">{esc(t)}</text>')
        x += w
    return y + 18

def memmap(body, x0, y, width, lo, hi, regions, h=26):
    """a memory map from LO to HI: regions [(start, end, label, kind)];
    kind: used, font, bss, free, room, fixed"""
    sc = width / (hi - lo)
    fill = {'used': '#4e79a7', 'font': '#79706e', 'bss': 'url(#hatch)', 'free': '#cfe8cf',
            'room': '#eef7ee', 'fixed': '#f1ce63', 'other': '#e0e0e0'}
    body.append(f'<rect x="{x0}" y="{y}" width="{width}" height="{h}" fill="#f7f7f7" stroke="#9a9a9a"/>')
    ticks = set()
    for s, e, label, kind in regions:
        s, e = max(s, lo), min(e, hi)
        if e <= s:
            continue
        xs, w = x0 + (s - lo) * sc, (e - s) * sc
        body.append(f'<rect x="{xs:.1f}" y="{y}" width="{max(w, 1):.1f}" height="{h}" fill="{fill[kind]}" stroke="#666666" stroke-width="0.5"/>')
        ink = '#ffffff' if kind in ('used', 'font') else '#111111'
        for t in (label, label.split(' (')[0], label.split(' ')[0]):
            if fits(t, w):
                body.append(f'<text x="{xs + w / 2:.1f}" y="{y + h / 2 + 4}" text-anchor="middle" fill="{ink}">{esc(t)}</text>')
                break
        ticks |= {s, e}
    # addresses under the bar, skipping those too close to the last
    last = -99
    for a in sorted(ticks | {lo, hi}):
        xa = x0 + (a - lo) * sc
        if xa - last < 40:
            continue
        last = xa
        anc = 'start' if a == lo else 'end' if a == hi else 'middle'
        body.append(f'<line x1="{xa:.1f}" y1="{y + h}" x2="{xa:.1f}" y2="{y + h + 4}" stroke="#666666"/>')
        body.append(f'<text x="{xa:.1f}" y="{y + h + 15}" text-anchor="{anc}" font-size="10" fill="#444444">${a:04X}</text>')
    return y + h + 22

def hexa(a):
    return f'${a:04X}'

PROGS = [('ubench', 'mb/mb64.cfg', 'Minibench, ubench: the Ultimate library built in'),
         ('bench', 'mb/mb64.cfg', 'Minibench, bench: the library from xdos64'),
         ('mb64', 'mb/mb64.cfg', 'Minibench, mb64: the ROM font'),
         ('amon', 'imon/amon.cfg', 'CLI: imon with defined commands and xdos64\'s REU part'),
         ('imon', 'imon/imon.cfg', 'imon: the command-line shell'),
         ('xdos64', 'xdos/xdos64.cfg', 'xdos64: the core')]
FIG = {}
for p, cfg, title in PROGS:
    sg, fl = dbginfo(p, cfg)
    extra = None
    if p == 'amon':
        extra = {'xdosemb': os.path.getsize(os.path.join(B, 'xdosemb.bin'))}
    items, bss = parts(sg, fl, extra)
    FIG[p] = (title, sg, fl, items, bss)

W, X0 = 900, 20
big = max(sum(n for _, n in it) + bss for _, _, _, it, bss in FIG.values())
SC = (W - 2 * X0) / big

# the overview: every program's bar to one scale
body, y = [], 28
body.append(f'<text x="{X0}" y="18" font-size="14" font-weight="bold" fill="#111111">What the shells and the core are made of, in bytes, to one scale (hatched: BSS, not in the file)</text>')
for p, (title, sg, fl, items, bss) in FIG.items():
    tot = sum(n for _, n in items)
    body.append(f'<text x="{X0}" y="{y + 14}" font-weight="bold" fill="#111111">{esc(p.upper())}</text>'
                f'<text x="{X0 + 70}" y="{y + 14}" fill="#444444">{tot} bytes in the file, {bss} in BSS</text>')
    bar(body, X0, y + 20, 24, items, SC, bss)
    y += 56
y = legend(body, X0, y + 8, [(f, 0) for f in dict.fromkeys(f for v in FIG.values() for f, _ in v[3])], 0, W - 2 * X0)
# the legend's entries without bytes: drop the " 0"
body = [b.replace(' 0</text>', '</text>') for b in body]
open(os.path.join(IMG, 'overview.svg'), 'w').write(svg(W, y + 4, body, 'the shells and the core, by source file'))

def regions(p, sg):
    """the memory map's parts, and its range"""
    end = lambda k: sg[k][0] + sg[k][1]
    if p in ('ubench', 'bench', 'mb64'):
        ce = sg['LAUNCH'] and max(end(k) for k in ('CODE', 'RODATA', 'DATA', 'EXEHDR') if k in sg)
        r = [(0x0801, ce, f'code and data {ce - 0x0801}', 'used'),
             (ce, 0x3700, f'free {0x3700 - ce}', 'free'),
             (0x3700, 0x3800, 'pointer', 'fixed')]
        r.append((0x3800, 0x4000, 'font 2048', 'font') if 'FONT' in sg and sg['FONT'][1] else (0x3800, 0x4000, 'unused', 'other'))
        be = end('BSS')
        r += [(0x4000, 0x4C00, 'loaded, copied away', 'other'),
              (0x4C00, be, f'BSS {be - 0x4C00}', 'bss'), (be, 0x7400, f'BSS room {0x7400 - be}', 'room')]
        he = end('HICODE') if 'HICODE' in sg and sg['HICODE'][1] else 0x7400
        r.append((0x7400, he, f'high code {he - 0x7400}', 'used'))
        hb = end('HIBSS') if 'HIBSS' in sg and sg['HIBSS'][1] else he
        if hb > he:
            r.append((he, hb, f'listing {hb - he}', 'bss'))
        r += [(hb, 0x9D00, f'free {0x9D00 - hb}', 'free'), (0x9D00, 0xA000, 'place 768', 'fixed')]
        return r, 0x0800, 0xA000
    if p in ('imon', 'amon'):
        ce = max(end(k) for k in ('CODE', 'RODATA', 'EXEHDR'))
        b0, be = sg['BSS'][0], end('BSS')
        hi = 0x2000 if p == 'imon' else 0x2C00
        r = [(0x0801, ce, f'code and data {ce - 0x0801}', 'used'), (ce, b0, f'free {b0 - ce}', 'room'),
             (b0, be, f'BSS {be - b0}', 'bss'), (be, hi, f'free {hi - be}', 'free')]
        if p == 'amon':
            r[-1] = (be, 0x2800, f'free {0x2800 - be}', 'free')
            r.append((0x2800, hi, 'AMON.APP', 'other'))
        return r, 0x0800, hi
    # xdos64: what stays, from $C000
    ne = end('LAUNCH')
    r = [(0xC000, 0xCC00, f'free {0xCC00 - 0xC000}', 'free'), (0xCC00, 0xCC00 + 474, 'driver 5, exchange 469', 'bss'),
         (0xCC00 + 474, 0xCDFE, f'free {0xCDFE - 0xCC00 - 474}', 'room'),
         (0xCDFE, 0xCEFE, 'stub 256', 'fixed'), (0xCEFE, 0xCF00, 'free 2', 'room'),
         (0xCF00, ne, f'nucleus {ne - 0xCF00}', 'used'), (ne, 0xCFDB, f'free {0xCFDB - ne}', 'room'), (0xCFDB, 0xD000, 'capabilities 37', 'fixed'),
         (0xD000, 0xE000, 'I/O', 'other'),
         (0xE000, end('ULTLIB'), f'library {sg["ULTLIB"][1]}', 'used'),
         (end('ULTLIB'), 0xFB00, f'free {0xFB00 - end("ULTLIB")}', 'free'),
         (0xFB00, end('RXLIB'), f'REU part {sg["RXLIB"][1]}', 'used'), (end('RXLIB'), 0xFE00, f'free {0xFE00 - end("RXLIB")}', 'room'),
         (0xFE00, 0x10000, 'vectors', 'other')]
    return r, 0xC000, 0x10000

# one figure per program: its bar (the same scale), the legend, its memory
for p, (title, sg, fl, items, bss) in FIG.items():
    body = [f'<text x="{X0}" y="18" font-size="14" font-weight="bold" fill="#111111">{esc(title)}</text>']
    tot = sum(n for _, n in items)
    body.append(f'<text x="{X0}" y="36" fill="#444444">By source file: {tot} bytes in the file, {bss} in BSS (hatched); to the scale of the overview</text>')
    bar(body, X0, 44, 26, items, SC, bss)
    y = legend(body, X0, 92, items, bss, W - 2 * X0)
    r, lo, hi = regions(p, sg)
    body.append(f'<text x="{X0}" y="{y + 8}" fill="#444444">In memory, {hexa(lo)}-{hexa(hi - 1)}' +
                (' (the launcher also runs at $0334, the tape buffer)' if p != 'xdos64' else
                 ' (what stays; its installer runs at $0801 and is gone)') + '</text>')
    y = memmap(body, X0, y + 16, W - 2 * X0, lo, hi, r)
    fr = [f'{e - s} at {hexa(s)}-{hexa(e - 1)}' for s, e, _, k in r if k in ('free', 'room') and e > s]
    body.append(f'<text x="{X0}" y="{y + 6}" fill="#222222">Free: {esc(", ".join(fr))}</text>')
    y += 22
    open(os.path.join(IMG, p + '.svg'), 'w').write(svg(W, y + 4, body, title))

w('## What the shells and the core are made of')
w('')
w('Minibench (its three builds), amon, imon and xdos64 by source file: the bytes each file puts into the program (code and tables; '
  'a macro\'s bytes count for the file that uses it), the font and the launcher apart, and the BSS (variables and buffers, '
  'not in the file) hatched. Found from the build\'s debug information (`ld65 --dbgfile`, the objects are built with `-g`); '
  'files that put in fewer than 40 bytes are "other". The bars are to one scale, so the programs compare. '
  'Under each, the memory the program uses: Minibench\'s code must end below the pointer\'s sprite at $3700, its BSS below $6400 '
  '($6400-$9FFF stays free); xdos64 stays at $CC00-$CFFF and under the KERNAL from $E000.')
w('')
w('![The shells and the core by source file, to one scale](img/sizes/overview.svg)')
w('')
for p, (title, sg, fl, items, bss) in FIG.items():
    w(f'![{title}: by source file and in memory](img/sizes/{p}.svg)')
    w('')
w('By file (bytes in the program file):')
w('')
names = list(dict.fromkeys(f for v in FIG.values() for f, _ in v[3]))
w('| File | ' + ' | '.join(p.upper() for p in FIG) + ' |')
w('| --- |' + ' ---: |' * len(FIG))
for f in names:
    w(f'| {f if "/" in f else short(f)} | ' + ' | '.join(str(dict(v[3]).get(f, '')) for v in FIG.values()) + ' |')
w('| **in the file** | ' + ' | '.join(str(sum(n for _, n in v[3])) for v in FIG.values()) + ' |')
w('| BSS | ' + ' | '.join(str(v[4]) for v in FIG.values()) + ' |')
w('')

# --- Minibench's options
w('## Minibench\'s build options')
w('')
w('The settings in `mb/config.inc` ([MINIBENCH.md](MINIBENCH.md)): `MB_ROMFONT` (1: the ROM font), '
  '`MB_DRIVE_U` (0: no drive U), `MB_ULT_BUILTIN` (1: the Ultimate library built in). '
  'The font is in the file and copied to $3800 at the start.')
w('')
w('| Build | ROMFONT | DRIVE_U | ULT_BUILTIN | Bytes | Blocks | Code + data | Font | BSS |')
w('| --- | :---: | :---: | :---: | ---: | ---: | ---: | ---: | ---: |')
# drive U out since 0.76 (MB_DRIVE_U 0); with the library built in it no longer fits
variants = [('ubench', 0, 0, 1), ('bench', 0, 0, 0), ('mb64', 1, 0, 0),
            ('', 0, 1, 0), ('', 1, 1, 0)]
res = {}
for name, rf, du, ub in variants:
    n, sg = mb(f'mb_{rf}{du}{ub}', {'MB_ROMFONT': rf, 'MB_DRIVE_U': du, 'MB_ULT_BUILTIN': ub, 'MB_SMALL': rf})  # as the Makefile builds mb64
    res[(rf, du, ub)] = (n, sg)
    code = sum(sg[k][1] for k in ('EXEHDR', 'CODE', 'RODATA', 'DATA') if k in sg)
    font = sg.get('FONT', (0, 0))[1]
    w(f'| {name.upper() or "—"} | {rf} | {du} | {ub} | {n} | {blocks(n)} | {code} | {font} | {sg["BSS"][1]} |')
w('')
d = lambda a, b: res[a][0] - res[b][0]
w('What each option costs in the file, from the table:')
w('')
w(f'- The Ultimate library built in: {d((0,0,1),(0,0,0))} bytes (ubench against bench).')
w(f'- Drive U (its screens, keys and commands, `mb/ufs.inc`): {d((0,1,0),(0,0,0))} bytes with the library from xdos64; '
  'with it built in, Bench no longer fits below the pointer\'s sprite.')
w(f'- Bench against mb64: {d((0,0,0),(1,0,0))} bytes (chars14_mac, 2048, less the PETSCII stand-ins; mb64 is also built with `MB_SMALL`).')
w('')

# --- modules
x = segs(os.path.join(B, 'xdos64.map'))
L = labels(os.path.join(B, 'xdos64.lbl'))
w('## Modules')
w('')
w('| Module | Bytes | Where it runs | In |')
w('| --- | ---: | --- | --- |')
w(f'| the shells\' launcher (`common/launcher.inc`) | {x["LAUNCH"][1]} | $0334 (tape buffer) or $CF09 (the nucleus) | every shell, xdos64 |')
Q = labels(os.path.join(B, 'alarmclock.lbl')), labels(os.path.join(B, 'sonido64.lbl'))
w(f'| the start and quit routine (`common/app.inc`: `sys_init`, `sys_quit`, `sys_back`) | {Q[0]["quit_end"] - Q[0]["sys_init"]} (16 in BSS); {Q[1]["quit_end"] - Q[1]["sys_init"]} with a zero-page range and a hook (Sonido64) | in the program | Sonido64, Minibench, CHOOSE, ALARM CLOCK, BOXES, PLANETS, UILAB, LISSAJOUS, BALLS, PUZZLE, KEYCAPS |')
U = labels(os.path.join(B, 'uilab.lbl'))
fxe = ', '.join(f'{e} {U["fx_" + e + "_end"] - U["fx_" + e]}' for e in ('zoom', 'fade', 'blinds', 'dissolve', 'tv'))
fxe += f', the two slides {U["fx_skeep"] - U["fx_slide"]}, their REU part {U["fx_slide_end"] - U["fx_skeep"]} and its pages found {U["fx_reu_end"] - U["fx_reu"]}'
w(f'| transitions (`common/fx.inc`): the frame loop, the rectangle and the screen fill; each effect | {U["fx_core_end"] - U["fx_run"]}; {fxe} ({U["fx_bss_end"] - U["fx_dir"]} in BSS, all built) | in the program | UILAB |')
w(f'| pop-up menus, pull-downs, select controls (`common/popup.inc`) | {U["pu_end"] - U["popup_ptr"]} ({U["pu_buf"] - U["pu_m"] + 256} in BSS, 256 of them the cells under a menu) | in the program | UILAB, CHECKLIST |')
w(f'| a dialog\'s frame (`common/frame.inc`) | {U["fr_end"] - U["frame"]} | in the program | UILAB |')
w(f'| an options dialog (`common/options.inc`) | {U["op_end"] - U["options"]} | in the program | UILAB |')
w(f'| the nucleus\'s head (signature, jumps) | {x["NUCHEAD"][1]} | $CF00 | xdos64 |')
w(f'| chars14_mac, the font | 2048 | $3800 | Sonido64, bench, ubench, CHOOSE |')
w(f'| the Ultimate library (`common/ult.inc`) | {x["ULTLIB"][1]} | $E000, under the KERNAL (xdos64); in the program (ubench) | xdos64, ubench |')
w(f'| its stub (`XU` and the bank switch) | {x["XSTUB"][1]} | $CDFE | xdos64 |')
w(f'| its driver header and exchange area | 474 | $CC00 | xdos64 (RAM, not in the file) |')
w('')

# what is in ULTLIB ($E000, under the KERNAL), by xdos64's labels: each
# label's source file and line from the .dbg (linked above); the Ultimate
# library first, then the system sounds that share the segment
def symdefs(dbg):
    """{label: (address, file, line)} for the labels of DBG"""
    fil, lin, out = {}, {}, {}
    rows = []
    for l in open(dbg):
        kind, _, rest = l.rstrip('\n').partition('\t')
        if kind in ('file', 'line', 'sym'):
            f = dict(kv.split('=', 1) for kv in re.findall(r'(\w+=(?:"[^"]*"|[^,]*))', rest))
            if kind == 'file':
                fil[f['id']] = f['name'].strip('"')
            elif kind == 'line':
                lin[f['id']] = (f['file'], int(f['line']))
            else:
                rows.append(f)
    for f in rows:
        if f.get('type') == 'lab' and 'val' in f and 'def' in f:
            fi, ln = lin[f['def'].split('+')[0]]
            out[f['name'].strip('"')] = (int(f['val'], 16), fil[fi], ln)
    return out
SY = symdefs(os.path.join(V, 'xdos64.dbg'))

def comment(file, line):
    """the first sentence of the comment just above a label, or on its line"""
    src = open(os.path.join(ROOT, file)).read().split('\n')
    i, block = line - 2, []
    while i >= 0 and src[i].startswith(';') and not src[i].startswith('; ---') and not src[i].startswith('; ==='):
        block.insert(0, src[i].lstrip('; ').strip())
        i -= 1
    t = ' '.join(block) or (src[line - 1].split(';', 1)[1].strip() if ';' in src[line - 1] else '')
    t = re.sub(r'^\w+: ', '', t)
    return re.split(r'(?<=[.;)])\s|; ', t)[0].rstrip('.;')

# the words for each routine (from the comments above them, shortened)
WHAT = {'ult_rti': 'an RTI for the NMI and IRQ vectors under the KERNAL',
        'xs_swrun': 'sw_run: the caller and its line checked, KEEP set, on to RXLIB',
        'sw_w': 'has the caller W among its + letters (its PI)',
        'ult_nox': 'the empty entries of the table: "not there"',
        'uci_detect': 'is the command interface there, and which Ultimate',
        'uci_cmd': 'sends a command and reads its answer and status',
        'uci_answer': 'reads the answer and the status text',
        'uci_wait': 'waits while the interface is busy',
        'uci_wait_idle': 'waits until the interface is idle',
        'ult_detect': 'which Ultimate (the API\'s entry)',
        'ult_stop': 'the rest of a long answer is not wanted',
        'ult_ok': 'is the status text "00"',
        'ult_c': 'sends the command in ult_cbuf',
        'ult_opendir': 'opens the DOS target\'s folder',
        'ult_drive': 'finds the emulated drive an image goes on',
        'ult_with': 'a DOS command with a file name',
        'ult_cd': 'into a folder',
        'ult_up': 'the folder above',
        'ult_mount': 'mounts an image on the emulated drive',
        'ult_nameat': 'the name of entry N of the folder',
        'ult_fatmnt': 'mounts a file of the software IEC drive (3.15)',
        'fx_tab': 'the built-in sounds, 12 bytes a row (UI.SN64)',
        'sound_init': 'silences the SID and the voices',
        'sfx_play': 'plays an effect on a free voice',
        'sfx_stop': 'lets a voice fade out',
        'sound_update': 'the same as snd_frame',
        'sfx_load': 'sets up a voice from the effect\'s row',
        'fx_addr': 'the address of an effect\'s row',
        'any_voice': 'a free voice',
        'snd_frame': 'the per-frame steps of the three voices',
        'sid_pitch': 'a voice\'s pitch into the SID, scaled on NTSC',
        'voice_off': 'each voice\'s SID offset (a table)',
        'xs_init': 'silence, and the table to play from (the API\'s entry)',
        'xs_play': 'plays an effect (the API\'s entry)',
        'xs_stop': 'stops a voice (the API\'s entry)',
        'xs_frame': 'once a frame; on NTSC every sixth left out'}
# labels inside a routine: counted with it
INSIDE = {'sl_one': 'sfx_load', 'fx_rd': 'sfx_load', 'sl_done': 'sfx_load',
          'tab_lo': 'fx_addr', 'tab_hi': 'fx_addr', 'uci_c_hwinfo': 'uci_detect'}
GROUP = {'uci_detect': 'interface', 'uci_cmd': 'interface', 'uci_answer': 'interface', 'uci_wait': 'interface',
         'uci_wait_idle': 'interface', 'ult_detect': 'interface', 'ult_stop': 'interface', 'ult_ok': 'interface',
         'ult_c': 'interface', 'ult_rti': 'interface', 'ult_nox': 'interface',
         'ult_drive': 'mounting', 'ult_with': 'mounting', 'ult_mount': 'drive U',
         'ult_opendir': 'drive U', 'ult_cd': 'drive U', 'ult_up': 'drive U', 'ult_nameat': 'drive U',
         'ult_fatmnt': 'mounting from the IEC drive (3.15)',
         'xs_swrun': 'the swap', 'sw_w': 'the swap',
         'fx_tab': 'the sounds\' table', 'xs_init': 'the API\'s entries', 'xs_play': 'the API\'s entries',
         'xs_stop': 'the API\'s entries', 'xs_frame': 'the API\'s entries'}
SOUNDF = ('src/sound.s', 'data/tables/ui.s')

lib0, libn = x['ULTLIB']
rs = sorted((a, n, f, ln) for n, (a, f, ln) in SY.items()
            if lib0 <= a < lib0 + libn and not n.startswith('__') and '@' not in n)
first_snd = min(a for a, n, f, ln in rs if f in SOUNDF)
rows = {'lib': [], 'snd': []}         # [name, bytes, group, what]
for i, (a, n, f, ln) in enumerate(rs):
    size = (rs[i + 1][0] if i + 1 < len(rs) else lib0 + libn) - a
    part = 'snd' if a >= first_snd else 'lib'
    src = open(os.path.join(ROOT, f)).read().split('\n')[ln - 1]
    isdata = re.match(r'^\w+:\s*\.(res|byte|word)\b', src) and n not in WHAT
    if n in INSIDE:
        r = next(r for r in rows[part] if r[0] == INSIDE[n])
        r[1] += size
    elif isdata:
        if not rows[part] or rows[part][-1][0] != '(variables)':
            rows[part].append(['(variables)', 0, 'variables', ''])
        rows[part][-1][1] += size
        rows[part][-1][3] += ('' if not rows[part][-1][3] else ', ') + n
    else:
        g = GROUP.get(n, 'the driver' if f in SOUNDF else '')
        rows[part].append([n, size, g, WHAT.get(n) or comment(f, ln)])
head = rs[0][0] - lib0
# the variables: name them as a range when there are many
for part in rows:
    for r in rows[part]:
        if r[0] == '(variables)':
            v = r[3].split(', ')
            r[3] = 'the driver\'s variables: ' + (', '.join(f'`{a}`' for a in v) if len(v) <= 4 else
                                                  f'{len(v)} of them (`{v[0]}` ... `{v[-1]}`)')

def table(rows, first=None):
    w('| Routine | Bytes | For | What it does |')
    w('| --- | ---: | --- | --- |')
    tot = {}
    if first:
        w(first)
    for n, b, g, what in rows:
        tot[g] = tot.get(g, 0) + b
        w(f'| {n if n.startswith("(") else "`" + n + "`"} | {b} | {g} | {what} |')
    w('')
    return tot

libb = head + sum(r[1] for r in rows['lib'])
w(f'What is in xdos64\'s library segment (ULTLIB, at $E000 under the KERNAL, {libn} bytes), from its labels and their source '
  f'files (the debug information): the Ultimate library ({libb} bytes, `common/ult.inc` and `common/uci.inc`), '
  f'then the system sounds ({libn - libb} bytes, `src/sound.s` built with `SND_SMALL`, `data/tables/ui.s` and xdos64\'s entries for them). '
  'Labels inside a routine (its loops, its little tables) count with it.')
w('')
w('The Ultimate library\'s routines (the header, `XU`, the version and the table, first):')
w('')
tot = table(rows['lib'], f'| (header, table) | {head} | interface | "XU", the API\'s version, the functions\' addresses |')
tot['interface'] += head
w('By what it is for: ' + ', '.join(f'{g} {n}' for g, n in tot.items()) + ' bytes.')
w('')
w('With a firmware whose software IEC drive browses folders and mounts images itself (`CD:folder`, `CD:image.d64`, '
  'as sd2iec and CMD drives do), drive U and its routines are not needed: the IEC drive is browsed like any other. '
  'What stays is the interface and the mounting on the Ultimate\'s own emulated drive (for programs that need a real 1541), '
  'and that only where it is wanted.')
w('')
w('The system sounds, in the same segment (the abstract sounds of [GUI.md](GUI.md), played for every program through xdos64):')
w('')
tot = table(rows['snd'])
w('By part: ' + ', '.join(f'{g} {n}' for g, n in tot.items()) + ' bytes.')
w('')
open(os.path.join(ROOT, 'docs/SIZES.md'), 'w').write('\n'.join(out))
print('docs/SIZES.md written')
