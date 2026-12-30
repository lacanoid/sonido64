#!/usr/bin/env python3
"""diagrams.py [OUTDIR]: the documentation's diagrams, as SVG files.

No dependencies: a small drawing kit (boxes, arrows, memory maps, byte
rows, sequence diagrams, bar charts) and one function per diagram. The
pages show them as images: ![...](img/diagrams/NAME.svg). `make diagrams`
writes them to docs/img/diagrams/.
"""
import os, re, sys
from html import escape

OUT = sys.argv[1] if len(sys.argv) > 1 else 'docs/img/diagrams'

FONT = "ui-monospace, Menlo, Consolas, 'DejaVu Sans Mono', monospace"
CW = 7.8                      # a character's width at 13 px

# colours: the C64's blues for lines and text, light fills by kind
INK = '#352879'               # the C64's blue
SOFT = '#6c5eb5'              # its light blue
GREY = '#888888'
FILL = {
    'box': '#eeecfb',         # a part, a program
    'tpa': '#d9ecff',         # the TPA, transient
    'res': '#ffe9c7',         # resident: the core, kept memory
    'rom': '#e6e6e6',         # ROM
    'io': '#f6d6d6',          # I/O, hardware
    'free': '#ffffff',
    'note': '#fffbe0',        # notes
    'ok': '#dff3df',
    'bad': '#f9d9d9',
    'sel': '#cff4f6',         # cyan: chosen
    'bar': '#c9c2ef',
}


class D:
    def __init__(self, w, h):
        self.w, self.h, self.e = w, h, []

    def rect(self, x, y, w, h, fill='box', stroke=INK, rx=4, sw=1.2, dash=None):
        f = FILL.get(fill, fill)
        d = f' stroke-dasharray="{dash}"' if dash else ''
        self.e.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" '
                      f'rx="{rx}" fill="{f}" stroke="{stroke}" stroke-width="{sw}"{d}/>')

    def text(self, x, y, s, anchor='start', size=13, bold=False, color=INK, italic=False):
        b = ' font-weight="bold"' if bold else ''
        it = ' font-style="italic"' if italic else ''
        self.e.append(f'<text x="{x:.1f}" y="{y:.1f}" font-size="{size}" text-anchor="{anchor}" '
                      f'fill="{color}"{b}{it}>{escape(s)}</text>')

    def box(self, x, y, w, h, lines, fill='box', bold_first=True, size=13, rx=4, dash=None,
            anchor='middle'):
        self.rect(x, y, w, h, fill, rx=rx, dash=dash)
        if isinstance(lines, str):
            lines = [lines]
        lh = size + 4
        y0 = y + h / 2 - (len(lines) - 1) * lh / 2 + size * 0.35
        tx = x + w / 2 if anchor == 'middle' else x + 8
        for i, l in enumerate(lines):
            self.text(tx, y0 + i * lh, l, anchor, size, bold_first and i == 0,
                      INK if i == 0 else '#444')

    def line(self, pts, color=INK, sw=1.4, dash=None, arrow=True, both=False):
        d = ' '.join(f'{x:.1f},{y:.1f}' for x, y in pts)
        da = f' stroke-dasharray="{dash}"' if dash else ''
        m = ' marker-end="url(#a)"' if arrow else ''
        if both:
            m += ' marker-start="url(#as)"'
        self.e.append(f'<polyline points="{d}" fill="none" stroke="{color}" '
                      f'stroke-width="{sw}"{da}{m}/>')

    def arrow(self, x1, y1, x2, y2, label=None, dash=None, color=INK, lx=None, ly=None,
              anchor='middle', size=12):
        self.line([(x1, y1), (x2, y2)], color, dash=dash)
        if label:
            self.text(lx if lx is not None else (x1 + x2) / 2 + (6 if anchor == 'start' else 0),
                      ly if ly is not None else (y1 + y2) / 2 - 5, label, anchor, size,
                      color=color)

    def svg(self):
        head = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w}" height="{self.h}" '
                f'viewBox="0 0 {self.w} {self.h}" font-family="{FONT}" xml:space="preserve">\n'
                '<defs><marker id="a" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" '
                'markerHeight="7" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="context-stroke"/>'
                '</marker><marker id="as" viewBox="0 0 10 10" refX="1" refY="5" markerWidth="7" '
                'markerHeight="7" orient="auto"><path d="M10,0 L0,5 L10,10 z" '
                'fill="context-stroke"/></marker></defs>\n'
                f'<rect width="{self.w}" height="{self.h}" fill="#ffffff"/>\n')
        return head + '\n'.join(self.e) + '\n</svg>\n'


ALL = {}


def diagram(f):
    ALL[f.__name__] = f
    return f


# ---------------------------------------------------------------------------
# kits

def memmap(d, x, y, w, regions, unit=None, addr_w=58, desc_x=None, desc_size=12):
    """A vertical memory map, low addresses at the top. regions: (start, end,
    name, desc, fill, height). Returns the bottom y."""
    for start, end, name, desc, fill, h in regions:
        d.rect(x + addr_w, y, w, h, fill, rx=0)
        d.text(x + addr_w - 6, y + 12, f'${start:04X}', 'end', 11, color=SOFT)
        d.text(x + addr_w + w / 2, y + h / 2 + 4.5, name, 'middle', 13, True)
        if desc:
            d.text(desc_x or (x + addr_w + w + 12), y + h / 2 + 4.5, desc, 'start', desc_size,
                   color='#444')
        y += h
    d.text(x + addr_w - 6, y, f'${regions[-1][1]:04X}', 'end', 11, color=SOFT)
    return y


def byterow(d, x, y, cells, cw=44, h=34, index=True, size=13):
    """cells: (label, n_bytes, fill, sub). Draws a row of byte fields."""
    i = 0
    for label, n, fill, sub in cells:
        w = cw * n
        d.rect(x, y, w, h, fill, rx=0)
        d.text(x + w / 2, y + h / 2 + (0 if sub else 4.5), label, 'middle', size, True)
        if sub:
            d.text(x + w / 2, y + h / 2 + 14, sub, 'middle', 11, color='#555')
        if index:
            d.text(x + w / 2, y - 6, str(i) if n == 1 else f'{i}-{i + n - 1}', 'middle', 11,
                   color=SOFT)
        x += w
        i += n
    return x


def seq(d, parts, msgs, x0=20, y0=20, gap=170, top_h=44, step=40):
    """A sequence diagram. parts: names (\\n splits lines); msgs: (from, to,
    label) by index; from == to is a step on one lifeline; a 4th item
    'r' draws it dashed (a return)."""
    xs = []
    for i, p in enumerate(parts):
        x = x0 + i * gap
        xs.append(x + gap / 2 - 10)
        d.box(x, y0, gap - 20, top_h, p.split('\n'), 'box', size=12)
    ybot = y0 + top_h + 20 + step * len(msgs)
    for x in xs:
        d.line([(x, y0 + top_h), (x, ybot)], GREY, 1, dash='4 4', arrow=False)
    y = y0 + top_h + 26
    for m in msgs:
        a, b, label = m[:3]
        dash = '6 4' if len(m) > 3 and m[3] == 'r' else None
        if a == b:
            d.box(xs[a] - 6, y - 12, 12, 24, '', 'res', rx=1)
            d.text(xs[a] + 12, y + 4, label, 'start', 12)
        else:
            d.arrow(xs[a], y, xs[b], y, None, dash)
            lx = (xs[a] + xs[b]) / 2
            d.text(lx, y - 6, label, 'middle', 12)
        y += step
    return ybot


# ---------------------------------------------------------------------------
# docs/README.md

@diagram
def overview():
    d = D(820, 640)
    d.text(20, 24, 'run64 in layers: each uses the ones below it', 'start', 15, True)

    def band(y, h, title, sub, boxes, fill, bfill='free'):
        d.rect(20, y, 780, h, fill, rx=6)
        d.text(34, y + 22, title, 'start', 14, True)
        d.text(786, y + 22, sub, 'end', 12, color='#444')
        n, gap = len(boxes), 12
        w = (752 - gap * (n - 1)) / n
        for k, b in enumerate(boxes):
            d.box(34 + k * (w + gap), y + 34, w, h - 46, b, bfill, size=12)

    band(40, 92, 'Shells', 'where you start, and where you come back to',
         [['Bench', 'files, windows'], ['DESK', 'icons'], ['CLI, imon', 'a typed line'],
          ['CARDS', 'the lessons'], ['CHECKLIST', 'tests']], 'box')
    band(144, 108, 'Programs', 'one at a time, from $0801',
         [['Sound', 'KLING KLANG', 'ORGEL MIDIPLAY'], ['Languages', 'CBASIC FORTRAN', 'FORTH APL ...'],
          ['Tools', 'PIP DUP INFO', 'CEDIT DISKUTIL'], ['Demos, games', 'BALLS PLANETS', 'PUZZLE']], 'tpa')
    band(264, 92, 'Built into each program', 'shared source, common/*.inc: one way to do each thing',
         [['look', 'theme, font'], ['input', 'mouse, joystick'], ['files', 'file chooser'],
          ['ending', 'app.inc: all back'], ['letters', 'what it needs']], 'note')
    band(368, 108, 'xdos64, the core', 'stays in memory; everything runs without it too, with less',
         [['The nucleus', 'runs a program,', 'brings the shell back'],
          ['Libraries', 'the Ultimate, files,', 'clipboard, assigns'],
          ['Sound driver', "the system's", 'sounds'],
          ['REU keeper', 'shells, programs,', 'suspended ones']], 'res')
    band(488, 108, 'The machine', 'red: only if it is there',
         [['ROMs', 'KERNAL, BASIC'], ['Chips', 'VIC  SID  CIA'], ['Drives 8-11', '1541 1581 sd2iec'],
          ['', ''], ['', '']], 'rom')
    w = (752 - 48) / 5
    d.box(34 + 3 * (w + 12), 522, w, 62, ['REU', 'extra memory'], 'io', size=12)
    d.box(34 + 4 * (w + 12), 522, w, 62, ['Ultimate', 'its drives, turbo'], 'io', size=12)
    d.text(410, 624, 'lilac, blue: come and go \u00b7 yellow: part of each program \u00b7 orange: stays',
           'middle', 12, color='#555')
    return d


# ---------------------------------------------------------------------------
# docs/SYS.md

@diagram
def sys_memory():
    d = D(720, 560)
    d.text(20, 22, 'The C64 memory, with the named areas', 'start', 15, True)
    R = [
        (0x0000, 0x00FF, 'zero page', 'BASIC and KERNAL variables', 'rom', 26),
        (0x0100, 0x01FF, 'stack page', 'KEEP $0110-$013E: the shells\' data', 'res', 30),
        (0x0200, 0x03FF, 'BUF, vectors', 'LAUNCH $0334-$03FB: the launcher', 'res', 30),
        (0x0400, 0x07FF, 'screen', '', 'io', 26),
        (0x0801, 0x9FFF, 'TPA', 'the program that runs now: 38 KB', 'tpa', 150),
        (0xA000, 0xBFFF, 'BASIC ROM', 'UNDERBASIC: 8 KB of RAM under it', 'rom', 56),
        (0xC000, 0xCBFF, 'EDITOR', 'a resident program: 3 KB', 'res', 40),
        (0xCC00, 0xCEFF, 'CORE', 'the parts the nucleus keeps', 'res', 30),
        (0xCF00, 0xCFFF, 'NUCLEUS', 'one page: signature, launcher', 'res', 24),
        (0xD000, 0xDFFF, 'I/O', 'VIC-II, SID, colour RAM, CIAs, cartridge', 'io', 34),
        (0xE000, 0xFFFF, 'KERNAL ROM', 'UNDERKERNAL: xdos64\'s Ultimate library', 'rom', 56),
    ]
    memmap(d, 20, 40, 220, R)
    return d


@diagram
def sys_caps():
    d = D(720, 300)
    d.text(20, 22, 'Is anything missing? One AND', 'start', 15, True)
    bits = 'PNCRSVFU'
    rows = [('CAP_MACH', 'the machine has', [1, 0, 0, 0, 1, 0, 1, 1], 'box'),
            ('PR_MACH', 'the program needs', [0, 0, 0, 1, 1, 0, 0, 0], 'box'),
            ('missing', 'NOT has AND needs', [0, 0, 0, 1, 0, 0, 0, 0], 'bad')]
    x0, y = 200, 70
    for i, b in enumerate(bits):
        d.text(x0 + i * 40 + 20, 58, b, 'middle', 13, True, SOFT)
    for name, what, v, fill in rows:
        d.text(20, y + 22, name, 'start', 13, True)
        d.text(20, y + 38, what, 'start', 11, color='#555')
        for i, bit in enumerate(v):
            f = ('bad' if fill == 'bad' else 'ok') if bit else 'free'
            d.rect(x0 + i * 40, y + 4, 40, 34, f, rx=0)
            d.text(x0 + i * 40 + 20, y + 26, str(bit), 'middle', 14, True)
        y += 56
    d.line([(x0, y - 6), (x0 + 320, y - 6)], INK, 1, arrow=False)
    d.box(540, 190, 160, 44, ['NEEDS: R', 'a REU, not there'], 'bad')
    d.arrow(520, 212, 540, 212)
    d.text(20, 280, 'P PAL  N NTSC  C C128  R REU  S 2nd SID  V VDC  F JiffyDOS  U Ultimate',
           'start', 12, color='#555')
    d.text(560, 100, 'lda CAP_MACH', 'start', 12)
    d.text(560, 116, 'eor #$FF', 'start', 12)
    d.text(560, 132, 'and PR_MACH', 'start', 12)
    d.text(560, 148, 'bne @missing', 'start', 12)
    return d


# ---------------------------------------------------------------------------
# docs/RUNNING.md and docs/SHELL.md

@diagram
def running_seq():
    d = D(1000, 560)
    parts = ['Minibench', 'launcher\n$0334 / $CF00', 'BASIC, KERNAL', 'drive', 'the program']
    msgs = [
        (0, 0, 'name to BUF, COUNT; KEEP: the list'),
        (0, 1, 'run it'),
        (1, 1, '$0300 -> the hook'),
        (1, 2, 'LOAD "NAME",8'),
        (2, 3, 'the file'),
        (3, 2, 'bytes to $0801', 'r'),
        (1, 4, 'RUN: LNKPRG, RUNC, NEWSTT'),
        (4, 4, 'runs ... ends'),
        (4, 1, 'READY: jmp ($0300), X = $80 or error', 'r'),
        (1, 1, '$0300 back, wait for keys'),
        (1, 2, 'LOAD "//:BENCH",8, RUN'),
        (1, 0, 'Minibench again', 'r'),
        (0, 0, 'KEEP: the list as it was, how it ended'),
    ]
    d.h = seq(d, parts, msgs, gap=176, step=36) + 16
    return d


@diagram
def shell_args():
    d = D(760, 210)
    d.text(20, 22, 'A command line in BUF ($0200), as a program finds it', 'start', 15, True)
    s = 'TXED64 "NOTES",S'
    x0, y = 20, 60
    for i, c in enumerate(s + '\0'):
        f = 'sel' if i >= 6 and c != '\0' else ('box' if c != '\0' else 'rom')
        d.rect(x0 + i * 38, y, 38, 34, f, rx=0)
        d.text(x0 + i * 38 + 19, y + 22, '00' if c == '\0' else ('_' if c == ' ' else c),
               'middle', 14, True)
        d.text(x0 + i * 38 + 19, y - 6, str(i), 'middle', 10, color=SOFT)
    d.arrow(x0 + 6 * 38 + 19, y + 80, x0 + 6 * 38 + 19, y + 38)
    d.text(x0 + 6 * 38 + 19, y + 96, 'COUNT ($0B) = 6: the arguments start here', 'middle', 12)
    d.text(x0 + 3 * 38, y + 50, 'the program\'s name', 'middle', 12, color='#555')
    d.text(x0 + 11.5 * 38, y + 50, 'the arguments', 'middle', 12, color='#555')
    d.text(20, 196, 'Typed RUN instead: BUF starts with $8A (the RUN token, bit 7 set): '
           'no arguments.', 'start', 12, color='#555')
    return d


@diagram
def shell_kinds():
    d = D(720, 256)
    d.text(20, 22, 'Shells: how a program is chosen, the same way it is run', 'start', 15,
           True)
    d.box(20, 50, 200, 50, ['Minibench', 'pick a file: RETURN'])
    d.box(20, 120, 200, 50, ['imon', 'type: NAME ARGS'])
    d.box(20, 190, 200, 50, ['CLI (planned)', 'COMMANDS list'], dash='5 4')
    d.box(300, 120, 170, 50, ['BUF + COUNT', 'the command line'], 'sel')
    d.box(530, 120, 170, 50, ['the launcher', 'LOAD, RUN, back'], 'res')
    for y in (75, 145, 215):
        d.arrow(220, y, 300, 145)
    d.arrow(470, 145, 530, 145)
    return d


# ---------------------------------------------------------------------------
# docs/MINIBENCH.md

@diagram
def minibench_screen():
    rows = [
        '= MINIBENCH  V0.24 =====================',
        ' DRIVE  8  SONIDO64         S6 2A       ',
        '  UBENCH                      # PRG   35^',
        '  KLING                      # PRG   70 ',
        '* TXED64                     # PRG   21 ',
        '  ARCADE.SN64                # USR    2 ',
        '  MANUAL.TXT                 # SEQ    6 ',
        '  GAMES                      # DIR      ',
        '  OLD.TABLE                  # USR<   1v',
        ' RUN    8  9  10  11  U      PARENT     ',
        ' 391 BLOCKS FREE   14 FILES          C64',
    ]
    cw, ch = 11, 20
    x0, y0 = 30, 70
    d = D(x0 + 40 * cw + 250, y0 + len(rows) * ch + 60)
    d.text(20, 22, 'Minibench\'s screen: 40 columns', 'start', 15, True)
    for c, lab in ((0, '0'), (2, '2'), (29, '29'), (31, '31'), (35, '35'), (39, '39')):
        d.text(x0 + c * cw + cw / 2, y0 - 10, lab, 'middle', 10, color=SOFT)
        d.line([(x0 + c * cw, y0 - 4), (x0 + c * cw, y0 + 9 * ch)], '#ccccdd', 0.6,
               arrow=False)
    for r, s in enumerate(rows):
        y = y0 + r * ch
        fill = 'bar' if r == 0 else ('sel' if r == 4 else ('box' if r in (1, 9, 10) else 'free'))
        d.rect(x0, y, 40 * cw, ch, fill, stroke='#bbbbcc', rx=0, sw=0.6)
        for c, ch_ in enumerate(s):
            if ch_ == '#':
                d.rect(x0 + c * cw + 2, y + 5, cw - 4, ch - 10, '#ffffff', rx=1, sw=1)
            elif ch_ != ' ':
                d.text(x0 + c * cw + cw / 2, y + 14.5, ch_, 'middle', 13)
    notes = [(0, 'the title bar'), (1, 'drive, disk name, ID'),
             (2, 'name: columns 2-27'), (4, '*: not closed (col 0)'),
             (5, 'icon 29, type 31-33'), (6, 'blocks 35-38'), (8, '<: locked; scroll 39'),
             (9, 'buttons (row 23)'), (10, 'status (row 24)')]
    for r, t in notes:
        y = y0 + r * ch + 14
        d.text(x0 + 40 * cw + 14, y, t, 'start', 12, color='#444')
    d.text(x0, y0 + len(rows) * ch + 24, '(rows 2-22: the list; fewer shown here)', 'start',
           11, color='#777')
    return d


@diagram
def minibench_open():
    d = D(760, 392)
    d.text(20, 22, 'RETURN on a file: what happens', 'start', 15, True)
    d.box(20, 160, 130, 50, ['RETURN', 'or double click'], 'sel')
    cases = [
        ('drive U', 'folder: in; image: mount; .PRG: run'),
        ('a disk image', '.D64 .D71 .D81 .DNP: go in, or mount'),
        ('DIR', 'CD into it'),
        ('PRG', 'run it (the launcher)'),
        ('.SN64, .SON64', 'KLING "NAME",U'),
        ('SEQ, USR', 'TXED64 "NAME",T'),
        ('anything else', 'NOT A PROGRAM (PRG)'),
    ]
    for i, (k, v) in enumerate(cases):
        y = 46 + i * 46
        d.box(230, y, 160, 36, k, 'box' if i < 6 else 'bad', size=12)
        d.box(430, y, 310, 36, v, 'tpa' if i < 6 else 'bad', bold_first=False, size=12)
        d.line([(150, 185), (200, 185), (200, y + 18), (230, y + 18)], INK, 1)
        d.arrow(390, y + 18, 430, y + 18)
    d.text(20, 382, 'checked in this order; E edits any PRG, SEQ or USR file in TXED64',
           'start', 12, color='#555')
    return d


# ---------------------------------------------------------------------------
# docs/EDITOR.md

@diagram
def editor_memory():
    d = D(840, 420)
    d.text(20, 22, 'TXED64 in memory: loaded, then running', 'start', 15, True)
    d.text(80 + 110, 52, 'as loaded', 'middle', 13, True, SOFT)
    d.text(400 + 110, 52, 'running', 'middle', 13, True, SOFT)
    L = [(0x0801, 0x0831, 'SYS line, start', '', 'box', 30),
         (0x0832, 0x1FFF, 'the editor', '(its copy)', 'tpa', 80),
         (0x2000, 0x7EFF, '(free)', '', 'free', 140),
         (0x7F00, 0x9FFF, '(free)', '', 'free', 70)]
    memmap(d, 30, 64, 220, L, desc_x=9999)
    R = [(0x0801, 0x1FFF, 'the text', 'BASIC\'s program', 'sel', 110),
         (0x2000, 0x7EFF, 'free', 'the text grows', 'free', 140),
         (0x7F00, 0x9FFF, 'the editor', 'code and buffers', 'res', 70)]
    memmap(d, 350, 64, 220, R)
    d.arrow(310, 140, 408, 330, None, color=SOFT)
    d.text(318, 210, 'copied up', 'start', 12, color=SOFT)
    d.text(318, 225, 'at the start', 'start', 12, color=SOFT)
    d.text(20, 404, 'The text is the BASIC program (TXTTAB to VARTAB): what is left at '
           'quitting is what BASIC sees.', 'start', 12, color='#555')
    return d


@diagram
def editor_lines():
    d = D(780, 250)
    d.text(20, 22, 'Lines in memory: as BASIC keeps a program', 'start', 15, True)
    x, y = 20, 60
    recs = [('$0801', '$080F', '10', 'PRINT "HI"'), ('$080F', '$081B', '20', 'GOTO 10'),
            ('$081B', '', '', '')]
    starts = []
    for a, link, num, text in recs:
        starts.append(x)
        if link:
            x = byterow(d, x, y, [(link, 2, 'box', 'link'), (num, 2, 'sel', 'number'),
                                  (text, 5, 'tpa', 'text'), ('00', 1, 'rom', 'end')],
                        cw=26, index=False, size=12)
        else:
            x = byterow(d, x, y, [('00 00', 2, 'rom', 'the end')], cw=26, index=False,
                        size=12)
        d.text(starts[-1], y - 8, a, 'start', 11, color=SOFT)
        x += 18
    for i in range(2):
        d.line([(starts[i] + 26, y + 34), (starts[i] + 26, y + 60),
                (starts[i + 1] + 4, y + 60), (starts[i + 1] + 4, y + 36)], SOFT, 1.2)
    rows = [('BASIC', 'a PRG at $0801', 'shown, edited', 'tokenized'),
            ('TEXT', 'SEQ, USR', 'hidden (0, 1, 2 ...)', 'as typed'),
            ('LINES (planned)', 'a PRG elsewhere', 'shown, edited', 'as typed')]
    hy = 150
    for i, h in enumerate(['mode', 'file', 'numbers', 'text']):
        d.text(20 + i * 190, hy, h, 'start', 12, True, SOFT)
    for r, row in enumerate(rows):
        for i, c in enumerate(row):
            d.text(20 + i * 190, hy + 22 + r * 20, c, 'start', 12, r == 2 and False)
    return d


# ---------------------------------------------------------------------------
# docs/COMMANDS.md

@diagram
def commands_spec():
    d = D(760, 250)
    d.text(20, 22, 'A file spec: DEVICE:PATH', 'start', 15, True)
    x = 40
    for t, f, sub in (('8', 'sel', 'device'), (':', 'free', ''), ('//BIN/:INFO', 'tpa',
                                                                  'path, as the drive takes it')):
        w = max(len(t) * 16 + 20, 40)
        d.rect(x, 50, w, 40, f, rx=0)
        d.text(x + w / 2, 76, t, 'middle', 18, True)
        if sub:
            d.text(x + w / 2, 108, sub, 'middle', 12, color='#555')
        x += w
    d.text(420, 62, '8 ... 30  a drive', 'start', 12)
    d.text(420, 78, '*         the shell\'s drive', 'start', 12)
    d.text(420, 94, '.         the current drive', 'start', 12)
    d.text(420, 110, 'U         the Ultimate\'s files', 'start', 12)
    d.text(420, 126, 'SYS, C    an assign (1-4 letters)', 'start', 12)
    d.box(40, 175, 120, 40, 'SYS:INFO', 'sel')
    d.box(230, 175, 180, 40, ['ASSIGNS', '10 SYS  8://SYS/'], 'res', size=12)
    d.box(480, 175, 160, 40, '8://SYS/:INFO', 'tpa')
    d.arrow(160, 195, 230, 195)
    d.arrow(410, 195, 480, 195)
    return d


@diagram
def commands_line():
    d = D(900, 300)
    d.text(20, 22, 'A line of APPS, word by word', 'start', 15, True)
    words = [('20', 'line number', 'box'), ('KLING', 'name', 'sel'),
             ('*:KLING', 'spec', 'tpa'), ('.SN64', 'opens: extension', 'box'),
             (',U', 'opens: type', 'box'), ('+PNEAJKG', 'capabilities', 'ok'),
             ('#TB', 'memory written', 'res')]
    x = 20
    for t, lab, f in words:
        w = max(len(t) * 11 + 18, len(lab) * 7 + 12)
        d.rect(x, 50, w, 36, f, rx=0)
        d.text(x + w / 2, 74, t, 'middle', 15, True)
        d.text(x + w / 2, 104, lab, 'middle', 11, color='#555')
        x += w + 8
    d.text(20, 150, 'Letters to bits (+, as pip\'s options: a letter is a bit)', 'start', 13,
           True)
    groups = [('PC_MACH', 'PNC', 'PN'), ('PC_BEHAVE', 'EIODAXJR', 'EAJ'),
              ('PC_UI', 'TFGKSL', 'GK')]
    y = 168
    for name, letters, set_ in groups:
        d.text(20, y + 22, name, 'start', 12, True)
        for i, c in enumerate(letters):
            on = c in set_
            d.rect(120 + i * 34, y + 4, 34, 28, 'ok' if on else 'free', rx=0)
            d.text(120 + i * 34 + 17, y + 23, c, 'middle', 13, on, INK if on else '#aaa')
        y += 38
    d.text(420, 190, 'P N  PAL, NTSC', 'start', 12)
    d.text(420, 206, 'E    ends back in the shell', 'start', 12)
    d.text(420, 222, 'A    takes arguments', 'start', 12)
    d.text(420, 238, 'J    joystick where expected', 'start', 12)
    d.text(420, 254, 'G K  graphical, keys alone', 'start', 12)
    d.text(420, 270, '#TB  writes the TPA and UNDERBASIC', 'start', 12)
    return d


@diagram
def commands_lookup():
    d = D(760, 306)
    d.text(20, 22, 'imon: a typed line to a running program', 'start', 15, True)
    d.box(20, 50, 150, 44, ['RENAME A B', 'typed'], 'sel')
    steps = [('internal', '$ @ # X ?'), ('COMMANDS', 'a defined command'),
             ('a program', 'the drive, then C:')]
    for i, (a, b) in enumerate(steps):
        y = 50 + i * 70
        d.box(230, y, 200, 44, [a, b], 'res' if i == 0 else 'box', size=12)
        if i:
            d.arrow(330, y - 26, 330, y, 'not found', lx=224, ly=y - 8, anchor='end')
    d.arrow(170, 72, 230, 72)
    d.box(500, 50, 240, 44, ['done at once', 'or the line, % filled in'], 'tpa', size=12)
    d.arrow(430, 72, 500, 72, 'found')
    d.box(500, 130, 240, 44, ['assigns replaced', 'SYS:INFO -> 8://SYS/:INFO'], 'box', size=12)
    d.arrow(620, 94, 620, 130)
    d.box(500, 210, 240, 44, ['the launcher', 'LOAD, RUN, come back'], 'res', size=12)
    d.arrow(620, 174, 620, 210)
    d.arrow(430, 136, 500, 86, 'found', lx=470, ly=104, anchor='start')
    d.arrow(430, 212, 500, 232, 'found')
    d.box(230, 256, 200, 36, 'NOT FOUND', 'bad', size=12)
    d.arrow(330, 234, 330, 256)
    return d


# ---------------------------------------------------------------------------
# docs/XDOS.md

@diagram
def xdos_memory():
    d = D(720, 420)
    d.text(20, 22, 'What xdos64 puts where', 'start', 15, True)
    R = [(0xCC00, 0xCDFD, 'exchange area', 'XFN, the answer, a name, the command', 'res', 70),
         (0xCDFE, 0xCDFF, 'XU', 'the stub is there', 'res', 20),
         (0xCE00, 0xCEFF, 'the stub', 'KERNAL out, call, back', 'res', 40),
         (0xCF00, 0xCF08, 'XD, jumps', '$CF03 run, $CF06 the hook', 'res', 30),
         (0xCF09, 0xCFFF, 'the launcher', 'a copy; $CFE0- capabilities', 'res', 46)]
    y = memmap(d, 20, 50, 200, R)
    d.text(20 + 58 + 100, y + 30, '...', 'middle', 14, True, GREY)
    R2 = [(0xE000, 0xE01F, 'XU, API table', 'version, 11 addresses', 'rom', 34),
          (0xE020, 0xEBC9, 'the library', 'Ultimate functions, sound driver', 'rom', 70)]
    memmap(d, 20, y + 46, 200, R2)
    def bracket(y1, y2, name):
        d.line([(560, y1 + 2), (568, y1 + 2), (568, y2 - 2), (560, y2 - 2)], SOFT, 1.4,
               arrow=False)
        d.text(578, (y1 + y2) / 2 + 5, name, 'start', 13, True)
    bracket(50, 180, 'CORE')
    bracket(180, 256, 'NUCLEUS')
    bracket(y + 46, y + 150, 'UNDERKERNAL')
    return d


@diagram
def xdos_call():
    d = D(760, 400)
    parts = ['the program', 'the stub\n$CE00', 'the library\n$E000', 'the Ultimate\n$DF1C']
    msgs = [
        (0, 0, 'XU at $CDFE? then XFN = the function'),
        (0, 1, 'jsr $CE00'),
        (1, 1, 'SEI, $01 = $35: KERNAL out'),
        (1, 2, 'XU, version? call XFN'),
        (2, 3, 'a command'),
        (3, 2, 'answer, status', 'r'),
        (2, 1, 'carry, A', 'r'),
        (1, 1, '$01, A X Y, $FB-$FC back'),
        (1, 0, 'rts: carry, A', 'r'),
    ]
    d.h = seq(d, parts, msgs, gap=186, step=36) + 16
    return d


# ---------------------------------------------------------------------------
# docs/SPEC.md and docs/FILES.md

@diagram
def spec_row():
    d = D(800, 190)
    d.text(20, 22, 'An effect: 12 bytes (POP, effect 22 of GAME)', 'start', 15, True)
    cells = [('2', 1, 'sel', 'voice'), ('$80', 1, 'box', 'wave'),
             ('$1800', 2, 'tpa', 'pitch'), ('-$0300', 2, 'tpa', 'slide'),
             ('4', 1, 'box', 'length'), ('$00', 1, 'res', 'AD'), ('$F2', 1, 'res', 'SR'),
             ('$00', 1, 'box', 'pulse'), ('$00', 1, 'box', 'loop'), ('$FF', 1, 'box', 'next')]
    byterow(d, 20, 60, cells, cw=62, h=44)
    d.text(20, 140, 'voice 3, noise, from $1800 falling $0300 a frame, 4 frames (80 ms),',
           'start', 12, color='#444')
    d.text(20, 158, 'attack 0 decay 0, sustain 15 release 2; no pulse, no loop, no next effect',
           'start', 12, color='#444')
    return d


@diagram
def spec_frame():
    d = D(780, 330)
    d.text(20, 22, 'A voice, frame by frame (50 a second)', 'start', 15, True)
    d.box(20, 60, 140, 54, ['sfx_play', 'the row copied in'], 'sel')
    d.box(250, 60, 200, 54, ['start', 'regs written, gate on'], 'box')
    d.box(250, 170, 200, 54, ['playing', 'pitch += slide; loop'], 'tpa')
    d.box(520, 170, 230, 54, ['released', 'gate off; idle 12 frames'], 'res')
    d.box(520, 60, 230, 54, ['next effect', 'byte 11, if any'], 'box')
    d.box(520, 260, 230, 50, ['idle', 'AD = SR = 0'], 'rom')
    d.arrow(160, 87, 250, 87)
    d.text(205, 132, 'next frame', 'middle', 11, color='#555')
    d.arrow(350, 114, 350, 170)
    d.line([(450, 185), (480, 185), (480, 160), (420, 160), (420, 170)], INK, 1.2)
    d.text(486, 160, 'each frame', 'start', 11, color='#555')
    d.arrow(450, 210, 520, 210, 'length 0', ly=204)
    d.arrow(635, 170, 635, 114, 'chain', lx=641, anchor='start')
    d.line([(520, 87), (450, 87)], INK)
    d.arrow(635, 224, 635, 260, '12 frames', lx=641, anchor='start')
    return d


@diagram
def files_table():
    d = D(800, 160)
    d.text(20, 22, 'A table file (.SN64, USR): 7 + 20 x n bytes', 'start', 15, True)
    cells = [('$00 $C0', 2, 'rom', 'old load addr'), ('SFX', 3, 'sel', 'signature'),
             ('1', 1, 'box', 'format'), ('n', 1, 'box', 'effects'),
             ('n x 12', 4, 'tpa', 'the rows'), ('n x 8', 3, 'res', 'the names')]
    i = 0
    x = 20
    for label, n, fill, sub in cells:
        w = 54 * n
        d.rect(x, 60, w, 46, fill, rx=0)
        d.text(x + w / 2, 82, label, 'middle', 13, True)
        d.text(x + w / 2, 98, sub, 'middle', 11, color='#555')
        x += w
    d.text(20, 140, 'GAME.SN64: 23 effects, 467 bytes, 2 blocks', 'start', 12, color='#444')
    return d


# ---------------------------------------------------------------------------
# docs/GUI.md

@diagram
def gui_window():
    cw, ch = 11, 20
    x0, y0 = 20, 50
    d = D(x0 + 40 * cw + 330, y0 + 8 * ch + 24)
    d.text(20, 22, 'The screen is one window', 'start', 15, True)
    rows = [('bar', 'o TITLE  V1.00 ', 'title bar: close box, title, stripes'),
            ('box', ' HEADER: where we are', 'row 1: the header'),
            ('free', '', 'rows 2-22: the work area'),
            ('free', '', ''), ('free', '', ''), ('free', '', ''),
            ('box', ' BUTTON  BUTTON  BUTTON', 'row 23: buttons'),
            ('box', ' STATUS ... or a message', 'row 24: status, message, question')]
    for r, (fill, s, note) in enumerate(rows):
        y = y0 + r * ch
        d.rect(x0, y, 40 * cw, ch, fill, stroke='#bbbbcc', rx=0, sw=0.6)
        if r == 0:
            for c in range(len(s), 40):
                d.line([(x0 + c * cw + 1, y + 7), (x0 + c * cw + cw - 1, y + 7)], INK, 1,
                       arrow=False)
                d.line([(x0 + c * cw + 1, y + 13), (x0 + c * cw + cw - 1, y + 13)], INK, 1,
                       arrow=False)
            d.rect(x0 + 2, y + 4, cw - 3, ch - 8, '#ffffff', rx=1)
            s = s[1:]
            off = 1
        else:
            off = 0
        for c, t in enumerate(s):
            if t != ' ':
                d.text(x0 + (c + off) * cw + cw / 2, y + 14.5, t, 'middle', 13)
        if note:
            d.text(x0 + 40 * cw + 14, y + 14, note, 'start', 12, color='#444')
    return d


@diagram
def gui_bottom():
    d = D(720, 170)
    d.text(20, 22, 'The bottom line: the first that applies', 'start', 15, True)
    items = [('a question', 'until it is answered', 'SAVE CHANGES?  YES  NO', 'bad'),
             ('a message', 'a few seconds, yellow', 'SAVED', 'note'),
             ('the status', 'otherwise', '391 BLOCKS FREE ... C64', 'box')]
    for i, (a, b, ex, f) in enumerate(items):
        x = 20 + i * 235
        d.box(x, 50, 215, 50, [a, b], f, size=12)
        d.text(x + 107, 124, ex, 'middle', 11, color='#555')
        if i:
            d.arrow(x - 20, 75, x, 75)
    d.text(20, 156, 'Each covers the whole line; RUN/STOP cancels a question.', 'start', 12,
           color='#555')
    return d


@diagram
def sys_models():
    d = D(760, 380)
    d.text(20, 22, 'The memory models: where a program runs', 'start', 15, True)
    x0, y0, h = 110, 70, 260          # $0000-$FFFF as h pixels
    def y(a): return y0 + a * h / 0x10000
    cols = [('LOW', [(0x0801, 0x3000, 'tpa', 'at TXTTAB')]),
            ('LOW8', [(0x0801, 0x3000, 'tpa', 'at $0801')]),
            ('HIGH', [(0x8800, 0xA000, 'res', 'below MEMSIZ')]),
            ('EDITOR', [(0xC000, 0xCC00, 'res', '$C000')]),
            ('CORE', [(0xCC00, 0xD000, 'res', 'core'), (0xE000, 0xE700, 'res', 'under KERNAL')])]
    for a, t in ((0x0801, '$0801'), (0x8800, 'MEMSIZ'), (0xA000, '$A000'),
                 (0xC000, '$C000'), (0xD000, '$D000'), (0xE000, '$E000'), (0x10000, '$FFFF')):
        d.text(x0 - 8, y(a) + 4, t, 'end', 10, color='#555')
    for i, (name, parts) in enumerate(cols):
        x = x0 + i * 125
        d.text(x + 50, y0 - 12, name, 'middle', 12, True)
        d.rect(x, y(0), 100, y(0x10000) - y(0), 'free')
        d.rect(x, y(0xA000), 100, y(0xC000) - y(0xA000), 'rom')
        d.rect(x, y(0xD000), 100, y(0xE000) - y(0xD000), 'io')
        d.rect(x, y(0xE000), 100, y(0x10000) - y(0xE000), 'rom')
        for a1, a2, f, lab in parts:
            d.box(x + 4, y(a1), 92, max(y(a2) - y(a1), 16), lab, f, size=10)
    d.text(20, 360, 'blue: transient (gone when the next program loads); orange: stays. '
           'HIGH stays when it lowers MEMSIZ.', 'start', 11, color='#555')
    return d

@diagram
def xdos_reu():
    d = D(760, 290)
    d.text(20, 22, 'The REU: partitions, and the EBR in its last page', 'start', 15, True)
    d.box(20, 60, 260, 50, ['RAMDISK', '000000 03FFFF'], 'box', size=12)
    d.box(280, 60, 140, 50, ['(free)', '040000 05FFFF'], 'free', size=12)
    d.box(420, 60, 230, 50, ['XDOS', '060000 07FEFF'], 'res', size=12)
    d.box(650, 60, 90, 50, ['EBR', '07FF00'], 'sel', size=12)
    d.text(20, 130, 'bank 00', 'start', 11, color='#555')
    d.text(740, 130, "the REU's last page", 'end', 11, color='#555')
    rows = [('XEBR 3', 'next free page', ''),
            ('RAMDISK', '0000', '03FE'),
            ('XDOS', '0600', '07FE'),
            ('//:UBENCH', '$0801-$2B2C', 'at 0611, 36 pages')]
    y = 160
    for i, (a, b, c) in enumerate(rows):
        f = 'sel' if i == 0 else ('res' if i == 3 else 'box')
        d.box(330, y, 120, 26, a, f, size=11)
        d.box(450, y, 140, 26, b, f, size=11)
        d.box(590, y, 150, 26, c, f, size=11)
        y += 26
    d.arrow(695, 110, 695, 160)
    d.text(20, 172, 'partitions: a name, first and last page', 'start', 12)
    d.text(20, 190, '(written as Supermon writes addresses)', 'start', 12)
    d.text(20, 222, "blocks in XDOS's partition: Minibench", 'start', 12)
    d.text(20, 240, 'keeps itself there; the launcher brings', 'start', 12)
    d.text(20, 258, 'it back when a program ends', 'start', 12)
    d.text(20, 282, "Everything moves in whole pages. XDOS's first 21 pages: the REU's code and the program cache's list (run at $F500), room for the window, the crash record.", 'start', 11, color='#555')
    return d

@diagram
def roadmap():
    d = D(760, 330)
    d.text(20, 22, 'Done, next, and ideas (0.86)', 'start', 15, True)
    cols = [('done', 'ok', ['the sound apps: KLING, KLANG,', '  MIDIPLAY, ORGEL, HARMONIX,', '  DRUM, CARDS and 40 lessons',
                             'Bench, DESK, CLI', 'xdos64: files, REU, assigns', 'ten languages', 'install in one folder',
                             'KICK64, the cartridge']),
            ('next', 'note', ['the design session: languages,', '  libraries, sound shared', 'SHELL button in Bench',
                              '. for hidden files', 'FORTH: compiled files', 'one editor for all, step 2',
                              'CLAY64: panels, libraries']),
            ('designed / ideas', 'free', ['a tracker, MULANG step 2', 'accessories', 'WWW64, a web browser',
                                          'fonts for more languages', 'PATCH64 step 3', 'a MIDI editor',
                                          'RAM disk'])]
    for i, (title, f, items) in enumerate(cols):
        x = 20 + i * 250
        d.box(x, 40, 230, 30, title, f, size=13)
        for k, t in enumerate(items):
            d.text(x + 10, 92 + k * 24, t, 'start', 12)
        if i:
            d.arrow(x - 18, 55, x, 55)
    return d

# ---------------------------------------------------------------------------
# 2026-12-29: MEMORY.md, CLI.md, BUILD.md (picked by the user of four examples)

@diagram
def memory_behind():
    d = D(820, 560)
    d.text(20, 24, 'The same addresses twice: what a program sees, and the RAM behind it', 'start', 15, True)
    LX, LW, RX, RW = 80, 280, 480, 320
    d.text(LX + LW / 2, 52, 'what a program sees', 'middle', 13)
    d.text(RX + RW / 2, 52, 'the RAM behind it', 'middle', 13)
    rows = [('$E000', 62, ['KERNAL ROM', '8 KB'], 'rom', ["xdos64's library", 'the Ultimate, the sound driver'], 'res'),
            ('$D000', 62, ['I/O', 'VIC, SID, colours, CIA'], 'io', ['the clipboard, batches', '$DD00 up; below it lent to programs'], 'res'),
            ('$CC00', 40, 'core, nucleus', 'res', None, None),
            ('$C000', 40, 'editor, drivers', 'res', None, None),
            ('$A000', 62, ['BASIC ROM', '8 KB'], 'rom', ["8 KB more for programs", "MORE's text, a language's data"], 'tpa'),
            ('$0801', 132, ['the program', 'BASIC or machine code, 38 KB'], 'tpa', None, None),
            ('$0400', 32, 'the screen', 'free', None, None),
            ('$0300', 40, 'vectors, launcher, home', 'res', None, None),
            ('$0000', 40, 'zero page, stack, KEEP', 'rom', None, None)]
    y = 62
    for a, h, name, fill, behind, bf in rows:
        d.box(LX, y, LW, h - 4, name, fill, rx=0)
        d.text(LX - 8, y + h - 8, a, 'end', 12, color=SOFT)
        if behind:
            d.box(RX, y, RW, h - 4, behind, bf, rx=0)
            d.line([(LX + LW + 4, y + h / 2 - 2), (RX - 4, y + h / 2 - 2)], GREY, 1.2, dash='4 4', both=True)
            d.text((LX + LW + RX) / 2, y + h / 2 - 9, '$01', 'middle', 12, color='#555')
        y += h
    d.text(RX, 372, 'The byte at $01 says which of the two', 'start', 12, color='#444')
    d.text(RX, 390, 'the processor reads. Writing goes to the', 'start', 12, color='#444')
    d.text(RX, 408, 'RAM behind a ROM without switching.', 'start', 12, color='#444')
    d.text(RX, 444, 'With interrupts off while the KERNAL', 'start', 12, color='#444')
    d.text(RX, 462, 'or the I/O is switched out.', 'start', 12, color='#444')
    d.text(410, y + 22, "orange: run64's \u00b7 blue: the running program's \u00b7 grey: the ROMs' and BASIC's \u00b7 red: the chips",
           'middle', 11.5, color='#555')
    d.h = int(y + 40)
    return d


@diagram
def cli_command():
    d = D(820, 500)
    d.text(20, 24, 'A line typed in CLI, from RETURN to the next prompt', 'start', 15, True)
    X, W, X2, W2 = 60, 330, 500, 290
    steps = [(['8> HELP PIP', 'you type it, RETURN'], 'free', None, None),
             (['CLI looks HELP up', 'it stands for  *:PIP PIP.MD /M'], 'box',
              ['CLI.APP', "the defined commands' lines"], 'note'),
             (['the launcher loads PIP over CLI', 'and starts it: PIP.MD /M its arguments'], 'res',
              ['the REU, else the drive', 'kept there from the last time'], 'io'),
             (['PIP shows the page', 'SPACE on, B back, Q quits'], 'tpa',
              ['PIP.MD', "the folder's, or home's HELP"], 'io'),
             (['PIP ends, BASIC says READY', 'the launcher is asked first'], 'res', None, None),
             (['CLI is back:  8>', 'its drive and settings kept'], 'box',
              ['the REU, else the drive', 'CLI, as it was'], 'io')]
    y = 44
    for k, (t, f, t2, f2) in enumerate(steps):
        d.box(X, y, W, 50, t, f)
        if t2:
            d.box(X2, y, W2, 50, t2, f2)
            d.arrow(X2, y + 25, X + W, y + 25)
        if k < len(steps) - 1:
            d.arrow(X + W / 2, y + 50, X + W / 2, y + 72)
        y += 72
    d.text(410, y + 8, 'lilac: the shell \u00b7 orange: the launcher, always there \u00b7 blue: the program \u00b7 red: read from',
           'middle', 12, color='#555')
    d.h = int(y + 26)
    return d


@diagram
def build_path():
    d = D(820, 440)
    d.text(20, 24, 'From the source to your C64', 'start', 15, True)
    d.rect(20, 40, 780, 150, 'free', stroke=SOFT, rx=8, dash='6 4')
    d.text(34, 60, 'on the Mac:  make all', 'start', 13, True)
    d.box(40, 74, 210, 96, ['source', 'assembler, CLAY64', 'texts, tunes, examples', 'docs, help pages'], 'note')
    d.box(305, 74, 210, 96, ['build/', 'programs, .PRG', 'converted texts', 'and tables'], 'box')
    d.box(570, 74, 210, 96, ['disk images', 'main languages midi', 'lessons CLI C128', 'plain (.d64) diag'], 'sel')
    d.arrow(250, 122, 305, 122)
    d.arrow(515, 122, 570, 122)
    d.text(542, 184, 'disks/NAME.disk', 'middle', 11, color='#555')
    d.box(570, 236, 210, 54, ['VICE', 'tests, screenshots'], 'free')
    d.box(305, 236, 210, 54, ['an Ultimate: make u64', 'or a real drive, SD card'], 'io', bold_first=True)
    d.box(40, 236, 190, 54, ['folders on a big drive', '//RUN64/ ...'], 'io')
    d.arrow(675, 170, 675, 236)
    d.line([(675, 212), (410, 212), (410, 236)])
    d.arrow(305, 263, 230, 263)
    d.text(268, 254, 'INSTALLER', 'middle', 11, color='#555')
    d.box(250, 346, 320, 54, ['run64 on the C64', 'Bench, or the shell you chose'], 'res')
    d.arrow(410, 290, 410, 346, 'LOAD"*",8', lx=418, ly=322, anchor='start')
    d.line([(135, 290), (135, 373), (250, 373)])
    d.text(143, 322, 'LOAD"BOOT64",10', 'start', 12)
    d.text(410, 426, 'cyan: the disks, made by their manifests \u00b7 red: where they are kept \u00b7 orange: running',
           'middle', 12, color='#555')
    return d


@diagram
def assign_path():
    d = D(820, 430)
    d.text(20, 24, 'M:BACH.MID: from a short name to the file', 'start', 15, True)
    d.text(20, 56, 'you, or a program, say', 'start', 12, color='#555')
    d.box(20, 66, 200, 44, 'M:BACH.MID', 'free')
    d.text(300, 56, 'the table, in the REU (ASSIGN shows and sets it)', 'start', 12, color='#555')
    rows = [('R:', '10 //RUN64/MAIN.D81/', 'a folder, or a disk image'),
            ('M:', 'R:MUSIC/', 'in what R: is'),
            ('C:', '10 //RUN64/C/', ''), ('+', '9 //', 'one more place for C:')]
    for k, (n, t, w) in enumerate(rows):
        y = 66 + k * 30
        f = 'sel' if k < 2 else 'box'
        d.rect(300, y, 50, 30, f, rx=0)
        d.text(325, y + 20, n, 'middle', 13, True)
        d.rect(350, y, 210, 30, f, rx=0)
        d.text(360, y + 20, t, 'start', 13)
        d.text(572, y + 20, w, 'start', 12, color='#555')
    d.arrow(220, 88, 300, 110)
    d.box(20, 226, 780, 44, ['10  //RUN64/MAIN.D81/MUSIC/:BACH.MID'], 'res', size=14)
    d.line([(120, 110), (120, 226)])
    d.text(130, 206, 'M: put in, then R:', 'start', 12, color='#555')
    for x, w, t, sub in ((20, 180, 'drive 10', 'R: says which'), (220, 180, '//RUN64/', 'its folder'),
                         (420, 180, 'MAIN.D81/', 'the image in it'), (620, 180, 'MUSIC/:BACH.MID', 'what M: and you add')):
        d.box(x, 306, w, 50, [t, sub], 'io')
        d.arrow(x + w / 2, 270, x + w / 2, 306)
    d.text(410, 388, 'A new image, or another drive: change R: alone, and M: goes along.', 'middle', 13)
    d.text(410, 412, 'green: used here \u00b7 orange: what the drive is asked for \u00b7 red: its parts on the drive',
           'middle', 12, color='#555')
    return d


@diagram
def language_run():
    d = D(820, 470)
    d.text(20, 24, 'RUN in the languages: three ways from your text to the result', 'start', 15, True)
    d.box(20, 180, 125, 70, ['your program', 'text, in', "the editor"], 'note')
    ways = [(50, 'compiled', ['the compiler', 'the whole text, at once'], ['machine code', 'in memory, or a file'],
             ['the 6510 runs it', 'fastest'], 'FORTRAN, CBASIC, MASM64'),
            (180, 'word by word', ['FORTH', 'each word as it is read'], ['words', 'calls of other words'],
             ['the 6510 runs it', 'nearly as fast'], 'FORTH'),
            (310, 'interpreted', ['read into a short form', 'tokens, a list, a table'], ['the short form', 'not machine code'],
             ['the language does it', 'step by step: slower'], 'COBOL, APL, SNOBOL, PROLOG, XBASE, ALJABR64')]
    for y, name, a, b, c, who in ways:
        d.text(182, y - 6, name, 'start', 13, True)
        d.text(800, y - 6, who, 'end', 12, color='#555')
        d.box(182, y, 205, 70, a, 'box')
        d.box(413, y, 182, 70, b, 'sel')
        d.box(621, y, 179, 70, c, 'tpa')
        d.arrow(387, y + 35, 413, y + 35)
        d.arrow(595, y + 35, 621, y + 35)
        if y == 180:
            d.arrow(145, 215, 182, 215)
        else:
            d.line([(162, 215), (162, y + 35), (182, y + 35)])
    d.text(410, 420, 'All of them share the editor, the files, the sounds and the mouse, and come back to the editor when done.',
           'middle', 12)
    d.text(410, 446, 'yellow: your text \u00b7 green: what it became \u00b7 blue: running', 'middle', 12, color='#555')
    return d


@diagram
def suspend_resume():
    d = D(820, 450)
    d.text(20, 24, 'Suspending a program, and going on with it', 'start', 15, True)
    d.text(160, 56, "the C64's 64 KB", 'middle', 13, True)
    d.text(650, 56, 'the REU', 'middle', 13, True)
    d.rect(520, 66, 280, 314, 'free', stroke=SOFT, rx=8, dash='6 4')
    d.box(40, 76, 240, 76, ['MIDIPLAY', 'playing a tune'], 'tpa')
    d.box(40, 190, 240, 76, ['Bench', 'or any program you start'], 'box')
    d.box(40, 304, 240, 76 - 10, ['MIDIPLAY goes on', 'the sound from the next note'], 'tpa')
    d.box(540, 76, 240, 76, ['a frame: MIDIPLAY', 'all 64 KB, the colours,', 'the chips, the registers'], 'sel')
    d.box(540, 190, 240, 76, ['xdos64, the core', 'a clean copy of it, and', 'what suspends and resumes'], 'res')
    d.box(540, 304, 240, 66, ['the frame', 'there until resumed or dropped'], 'sel', size=12)
    d.arrow(280, 114, 540, 114, 'CTRL + RESTORE', lx=410, ly=106)
    d.text(410, 132, '64 KB in 0.07 seconds', 'middle', 12, color='#555')
    d.arrow(540, 228, 280, 228, 'the core put back fresh', lx=410, ly=220)
    d.arrow(540, 337, 280, 337, 'RESUME in TASKS', lx=410, ly=329)
    d.arrow(160, 152, 160, 190, 'silent', anchor='start', lx=168, ly=175)
    d.arrow(160, 266, 160, 304, 'run TASKS', anchor='start', lx=168, ly=289)
    d.line([(660, 152), (660, 190)], SOFT, 1, dash='4 4', arrow=False)
    d.line([(660, 266), (660, 304)], SOFT, 1, dash='4 4', arrow=False)
    d.text(410, 412, 'It needs xdos64 and an REU, which has room for several. Programs that use RESTORE themselves are left alone.', 'middle', 12)
    d.text(410, 436, 'blue: the program \u00b7 green: the program kept \u00b7 orange: the core', 'middle', 12, color='#555')
    return d


@diagram
def disks_what():
    d = D(820, 560)
    d.text(20, 24, "The disks, and what each is for", 'start', 15, True)
    d.box(20, 42, 780, 84, ['run64-main.d81: start here',
                            'Bench, xdos64, CLI and the commands, DESK, INSTALLER, the help pages',
                            'KLING, MIDIPLAY, KLANG, ORGEL, HARMONIX, DRUM, CARDS, TXED64, tools, demos'], 'sel', size=14)
    cells = [('run64-midi.d81', ['tunes: Bach, folk, romantic,', 'electro; MIDIPLAY, KLANG'], 'tpa'),
             ('run64-lessons.d81', ['the music course, 5 parts;', 'CARDS, ORGEL, KLANG'], 'tpa'),
             ('run64-cli.d81', ['starts in CLI: the commands,', 'patches, PLANETS, RASTER'], 'box'),
             ('run64-lang1.d81', ['FORTRAN, COBOL, XBASE,', 'CBASIC; for C128 mode too'], 'note'),
             ('run64-lang2.d81', ['APL, ALJABR64, FORTH, SNOBOL,', 'PROLOG, MASM64; C128 too'], 'note'),
             ('run64-c128.d81', ['starts in CLI128, C128 mode:', 'VI128, five languages'], 'box'),
             ('run64-plain.d64', ['a C64 and a 1541: Bench,', 'KLING, MIDIPLAY, KLANG'], 'res'),
             ('run64-diag.d81', ['tests and measurements,', 'the checklists; not for users'], 'free')]
    for k, (n, t, f) in enumerate(cells):
        r, c = divmod(k, 3)
        x = 20 + c * 265
        if r == 2:
            x += 132
        d.box(x, 146 + r * 100, 250, 84, [n] + t, f)
    d.text(410, 462, 'To start: LOAD"*",8 and RUN; on a C128, have the disk in the drive at power on.', 'middle', 13)
    d.text(410, 486, 'INSTALLER puts the main disk in a folder of a big drive.', 'middle', 13)
    d.text(410, 516, 'green: the main one \u00b7 blue: music \u00b7 yellow: languages \u00b7 lilac: command lines \u00b7 orange: a plain C64',
           'middle', 12, color='#555')
    d.h = 536
    return d


@diagram
def language_parts():
    # bytes: a program's instructions that stand, 8 or more in a row, in five or more of the languages
    rows = [('COBOL', 30224, 6643), ('APL', 33968, 7879), ('ALJABR64', 33882, 2558), ('FORTRAN', 27693, 6984),
            ('FORTH', 27028, 6536), ('SNOBOL', 26971, 7166), ('CBASIC', 26445, 7383), ('XBASE', 23481, 3878),
            ('PROLOG', 22259, 6935), ('MASM64', 19293, 7006)]
    rows.sort(key=lambda r: -r[1])
    d = D(820, 90 + len(rows) * 30 + 60)
    d.text(20, 24, "What a language's program file holds, in bytes (0.86)", 'start', 15, True)
    y = 50
    for n, all_, sh in rows:
        d.text(110, y + 15, n, 'end', 13)
        w = lambda v: v * 600 / 34000
        d.rect(120, y, w(sh), 20, 'res', rx=0)
        d.rect(120 + w(sh), y, w(all_ - sh), 20, 'box', rx=0)
        d.text(120 + w(sh) / 2, y + 14.5, f'{sh}', 'middle', 11)
        d.text(120 + w(sh) + w(all_ - sh) / 2, y + 14.5, f'{all_ - sh}', 'middle', 11)
        d.text(128 + w(all_), y + 15, f'{all_}', 'start', 12, True)
        y += 30
    y += 12
    d.rect(120, y, 16, 14, 'res', rx=0)
    d.text(142, y + 12, 'in five or more of them: the editor, files, sounds, the mouse', 'start', 12)
    d.rect(120, y + 22, 16, 14, 'box', rx=0)
    d.text(142, y + 34, "the language's own", 'start', 12)
    return d


@diagram
def installed_folders():
    d = D(820, 430)
    d.text(20, 24, 'An installed run64, and where a typed name is looked for', 'start', 15, True)
    d.box(20, 60, 190, 60, ['RUN64', 'the home folder'], 'note')
    d.text(115, 142, 'README, DESK, a few more,', 'middle', 12, color='#555')
    d.text(115, 158, 'run64.cfg, the disk images', 'middle', 12, color='#555')
    rows = [('C', 'C:  commands: INFO, PIP ...', 'sel'), ('ACCS', 'ACC:  PREFS, SYSINFO ...', 'sel'),
            ('APPS', 'APP:  KLING, GAM: BALLS ...', 'sel'),
            ('MUSIC, SOUNDS', 'MUS: SND:  songs, sounds', 'free'), ('DOCS, HELP', 'DOC: MAN:  texts, help', 'free'), ('LIBS', 'LIB:  names and parts', 'free'), ('SYSTEM', 'Bench, CLI, XDOS64, settings', 'sel')]
    for i, (n, t, f) in enumerate(rows):
        y = 60 + i * 44
        d.box(255, y, 128, 32, n, f)
        d.text(393, y + 21, t, 'start', 12, color='#444')
        d.line([(210, 90), (240, 90), (240, y + 16), (255, y + 16)], arrow=False)
    d.text(690, 52, 'you type  KLING', 'middle', 13, True)
    for i, (n, t) in enumerate([('C:', '1'), ('ACC:', '2'), ('APP:', '3: found'), ('SYSTEM', '4'), ('home', '5')]):
        y = 60 + i * 44
        d.box(620, y, 90, 32, n, 'ok' if i == 2 else 'box')
        d.text(722, y + 21, t, 'start', 12, color='#444')
        if i:
            d.arrow(665, y - 12, 665, y)
    d.text(410, 392, 'The short names are assigns: point one at another folder, or drive, and the search follows.', 'middle', 12)
    d.text(410, 414, 'cyan: looked through for programs', 'middle', 12, color='#555')
    return d


@diagram
def language_load():
    # COBOL, 30.7 KB: bytes a second by ISHOWSPEED (docs/SPEED.md); the REU with its checksum
    rows = [('1541, stock', 79, ''), ('1581, stock', 62, ''), ('1541, JiffyDOS', 10.2, ''),
            ('1581, JiffyDOS', 4.8, ''), ('sd2iec, JiffyDOS', 3.7, ''), ('the REU', 0.4, 'the second time (xdos64 keeps it)')]
    d = D(820, 280)
    d.text(20, 24, 'Starting a language: COBOL (30 KB), seconds until it is loaded', 'start', 15, True)
    y = 50
    for n, v, t in rows:
        d.text(150, y + 15, n, 'end', 13)
        w = max(v * 500 / 80, 2)
        d.rect(160, y, w, 20, 'sel' if n == 'the REU' else 'bar', rx=0)
        d.text(168 + w, y + 15, f'{v:g}' + (f'   {t}' if t else ''), 'start', 12)
        y += 32
    d.text(410, y + 22, "computed: from the drives' measured LOAD speeds, and the REU's checksum (13 cycles a byte)", 'middle', 12, color='#555')
    return d


@diagram
def sound_engines():
    d = D(820, 400)
    d.text(20, 24, 'The sound programs, and the code that plays', 'start', 15, True)
    apps = [('MIDIPLAY', 'songs'), ('KLANG', 'instruments'), ('ORGEL', 'an organ'), ('HARMONIX', 'drawbars'),
            ('DRUM', 'drums'), ('KLING', 'effects')]
    for i, (n, t) in enumerate(apps):
        d.box(20 + i * 132, 56, 118, 54, [n, t], 'tpa')
    d.box(20, 160, 514, 60, ['instr.inc: one engine', 'instruments, envelopes, filters, voices'], 'res')
    d.box(548, 160, 118, 60, ['its own', 'drumsnd.inc'], 'box')
    d.box(680, 160, 118, 60, ['its own', 'sound.s'], 'box')
    d.box(20, 262, 646, 44, ['sidfind.inc: which SIDs there are, up to eight'], 'res')
    d.box(680, 262, 118, 44, ['the SID at $D400'], 'free', size=11)
    for i in range(6):
        x = 79 + i * 132
        d.arrow(x, 110, x, 160)
        d.arrow(x, 220, x, 262)
    d.text(410, 340, "KLING's rows are the web editor's, kept the same on purpose (docs/SPEC.md).", 'middle', 12)
    d.text(410, 362, "xdos64's own sounds (clicks, warnings) use KLING's driver, a smaller build of it.", 'middle', 12)
    d.text(410, 386, 'orange: shared \u00b7 violet: one program only', 'middle', 12, color='#555')
    return d


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, f in ALL.items():
        with open(os.path.join(OUT, name + '.svg'), 'w') as o:
            o.write(f().svg())
    print(f'{len(ALL)} diagrams in {OUT}')


if __name__ == '__main__':
    main()
