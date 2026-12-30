#!/usr/bin/env python3
"""synth_figures.py [OUTDIR]: the figures of docs/SYNTHESIS.md, as SVG.

    python3 tools/synth_figures.py docs/img/synth

No dependencies. The curves are computed by the rules of the code, not
drawn by hand: the SID's envelope (its rate periods and the exponential
steps of the decay), the instrument engine of common/instr.inc (the pulse
sweep, the vibrato triangle, the glide, the wave table, the cutoff sweep,
the hard restart, the voice allocation), KLING's driver (apps/kling/sound.s:
a slide a frame, the loop) and the note table (tools/notes_tab.py). The
instruments are GM.IN64's (data/instruments/gm.s), read from the source.
"""
import math, os, re, sys
from html import escape

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'docs', 'img', 'synth')

FONT = "ui-monospace, Menlo, Consolas, 'DejaVu Sans Mono', monospace"
INK = '#352879'           # the C64's blue (as tools/diagrams.py)
SOFT = '#6c5eb5'          # its light blue
ORANGE = '#d9730d'
TEAL = '#138a7e'
RED = '#c0392b'
GREY = '#888888'
GRID = '#e6e3f5'
TXT = '#444444'
WAVE_COL = {0x10: TEAL, 0x20: INK, 0x40: ORANGE, 0x80: GREY}
WAVE_NAME = {0x10: 'TRI', 0x20: 'SAW', 0x40: 'PUL', 0x80: 'NOI'}

PAL, NTSC = 985248, 1022727
FRAME_MS = 1000 * 312 * 63 / PAL          # 19.95 ms: a PAL frame

# ---------------------------------------------------------------- the data

def gm():
    """GM.IN64's instruments and wave table, from data/instruments/gm.s."""
    ins, waves, in_waves = {}, [], False
    for l in open(os.path.join(ROOT, 'data', 'instruments', 'gm.s')):
        if l.startswith('waves:'):
            in_waves = True
            continue
        m = re.match(r'\.byte ((?:\$[0-9A-F]{2}, ){15}\$[0-9A-F]{2})\s+;\s*(\d+) (.*)', l)
        if m and not in_waves:
            ins[int(m.group(2))] = [int(x[1:], 16) for x in m.group(1).split(', ')]
            continue
        m = re.match(r'\.byte \$([0-9A-F]{2}), \$([0-9A-F]{2})', l)
        if in_waves and m:
            waves.append((int(m.group(1), 16), int(m.group(2), 16)))
        elif in_waves and l.strip() and not l.startswith(('.', ';')):
            in_waves = False
    return ins, waves


INS, WAVES = gm()


def freq(note, clock=PAL):
    """the note table: the SID's frequency value of MIDI note n."""
    f = 440.0 * 2 ** ((note - 69) / 12)
    return min(0xFFFF, round(f * 16777216 / clock))


def hz(value, clock=PAL):
    return value * clock / 16777216


NAMES = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B']


def nname(n):
    return f'{NAMES[n % 12]}{n // 12 - 1}'


def signed(b):
    return b - 256 if b > 127 else b

# ---------------------------------------------------------------- drawing


class Fig:
    def __init__(self, w, h, title=None):
        self.w, self.h, self.e = w, h, []
        if title:
            self.text(20, 24, title, size=15, bold=True)

    def text(self, x, y, s, anchor='start', size=12, bold=False, color=INK, italic=False,
             rotate=None):
        b = ' font-weight="bold"' if bold else ''
        it = ' font-style="italic"' if italic else ''
        r = f' transform="rotate({rotate} {x:.1f} {y:.1f})"' if rotate else ''
        self.e.append(f'<text x="{x:.1f}" y="{y:.1f}" font-size="{size}" text-anchor="{anchor}" '
                      f'fill="{color}"{b}{it}{r}>{escape(s)}</text>')

    def line(self, x1, y1, x2, y2, color=INK, width=1.0, dash=None, arrow=False):
        d = f' stroke-dasharray="{dash}"' if dash else ''
        a = ' marker-end="url(#a)"' if arrow else ''
        self.e.append(f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" '
                      f'stroke="{color}" stroke-width="{width}"{d}{a}/>')

    def arrow2(self, x1, y1, x2, y2, color=INK):
        self.e.append(f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" '
                      f'stroke="{color}" stroke-width="1" marker-end="url(#a)" '
                      f'marker-start="url(#as)"/>')

    def rect(self, x, y, w, h, fill='#ffffff', stroke=INK, sw=1.0, rx=0, opacity=None):
        o = f' fill-opacity="{opacity}"' if opacity is not None else ''
        s = f'stroke="{stroke}" stroke-width="{sw}"' if stroke else 'stroke="none"'
        self.e.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" '
                      f'rx="{rx}" fill="{fill}"{o} {s}/>')

    def path(self, pts, color=INK, width=1.6, dash=None, fill='none', close=False):
        if not pts:
            return
        d = 'M' + ' L'.join(f'{x:.1f},{y:.1f}' for x, y in pts) + (' Z' if close else '')
        ds = f' stroke-dasharray="{dash}"' if dash else ''
        self.e.append(f'<path d="{d}" fill="{fill}" stroke="{color}" stroke-width="{width}" '
                      f'stroke-linejoin="round"{ds}/>')

    def svg(self):
        head = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w}" height="{self.h}" '
                f'viewBox="0 0 {self.w} {self.h}" font-family="{FONT}">\n'
                '<defs><marker id="a" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" '
                'markerHeight="7" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#352879"/>'
                '</marker><marker id="as" viewBox="0 0 10 10" refX="1" refY="5" markerWidth="7" '
                'markerHeight="7" orient="auto"><path d="M10,0 L0,5 L10,10 z" fill="#352879"/>'
                '</marker></defs>\n'
                f'<rect width="{self.w}" height="{self.h}" fill="#ffffff"/>\n')
        return head + '\n'.join(self.e) + '\n</svg>\n'

    def save(self, name):
        p = os.path.join(OUT, name + '.svg')
        open(p, 'w').write(self.svg())
        return p


class Axes:
    """a plot area in a Fig: X(v), Y(v) map data to the picture."""

    def __init__(self, f, x, y, w, h, xr, yr, xlabel='', ylabel='', xticks=(), yticks=(),
                 xfmt=str, yfmt=str, grid=True, logx=False, frame=True):
        self.f, self.x, self.y, self.w, self.h = f, x, y, w, h
        self.xr, self.yr, self.logx = xr, yr, logx
        if frame:
            for t in yticks:
                if grid:
                    f.line(x, self.Y(t), x + w, self.Y(t), GRID)
                f.text(x - 6, self.Y(t) + 4, yfmt(t), 'end', 11, color=TXT)
            for t in xticks:
                if grid:
                    f.line(self.X(t), y, self.X(t), y + h, GRID)
                f.text(self.X(t), y + h + 15, xfmt(t), 'middle', 11, color=TXT)
            f.line(x, y + h, x + w, y + h, INK)
            f.line(x, y, x, y + h, INK)
            if xlabel:
                f.text(x + w / 2, y + h + 32, xlabel, 'middle', 12, color=INK)
            if ylabel:
                f.text(x - 44, y + h / 2, ylabel, 'middle', 12, color=INK, rotate=-90)

    def X(self, v):
        a, b = self.xr
        if self.logx:
            return self.x + self.w * (math.log(v) - math.log(a)) / (math.log(b) - math.log(a))
        return self.x + self.w * (v - a) / (b - a)

    def Y(self, v):
        a, b = self.yr
        v = max(min(v, b), a)
        return self.y + self.h - self.h * (v - a) / (b - a)

    def plot(self, pts, **k):
        self.f.path([(self.X(a), self.Y(b)) for a, b in pts], **k)

    def steps(self, vals, x0=0, **k):
        """a value a frame, held for the frame: vals[i] from x0+i to x0+i+1"""
        pts = []
        for i, v in enumerate(vals):
            pts += [(x0 + i, v), (x0 + i + 1, v)]
        self.plot(pts, **k)

# ---------------------------------------------------------------- the SID's envelope

PERIODS = [9, 32, 63, 95, 149, 220, 267, 313, 392, 977, 1954, 3126, 3907, 11720, 19532, 31251]
ATTACK_MS = [2, 8, 16, 24, 38, 56, 68, 80, 100, 250, 500, 800, 1000, 3000, 5000, 8000]


def exp_period(level):
    for lim, p in ((93, 1), (54, 2), (26, 4), (14, 8), (6, 16)):
        if level > lim:
            return p
    return 30 if level > 0 else 1


class Env:
    """the SID's envelope generator, a rate period at a time (cycles)."""

    def __init__(self):
        self.level, self.state, self.counter, self.expc = 0, 'R', 0, 0
        self.ad, self.sr, self.gate = 0, 0, False

    def period(self):
        if self.state == 'A':
            return PERIODS[self.ad >> 4]
        if self.state == 'D':
            return PERIODS[self.ad & 15]
        return PERIODS[self.sr & 15]

    def set_gate(self, g):
        if g and not self.gate:
            self.state = 'A'
        elif not g and self.gate:
            self.state = 'R'
        self.gate = g

    def run(self, cycles, out, t0, step=200):
        """run for cycles, appending (ms, level) to out every `step` cycles;
        the 15-bit rate counter as the chip has it (the ADSR delay)"""
        t = 0
        while t < cycles:
            n = min(step, cycles - t)
            for _ in range(n):
                self.counter = (self.counter + 1) & 0x7FFF
                if self.counter != self.period():
                    continue
                self.counter = 0
                if self.state == 'A':
                    self.level += 1
                    if self.level >= 255:
                        self.level, self.state = 255, 'D'
                    continue
                self.expc += 1
                if self.expc < exp_period(self.level):
                    continue
                self.expc = 0
                if self.state == 'D':
                    if self.level > (self.sr >> 4) * 17:
                        self.level -= 1
                elif self.level > 0:
                    self.level -= 1
            t += n
            out.append((t0 + t * 1000 / PAL, self.level))
        return t0 + cycles * 1000 / PAL


def ms(c):
    return round(c * PAL / 1000)

# ---------------------------------------------------------------- the figures


def fig_waveforms():
    f = Fig(780, 330, 'The four waveforms, one cycle each; the pulse at four widths')
    # the noise: the SID's 23-bit shift register, clocked 16 times a cycle
    lfsr = 0x7FFFF8
    for _ in range(4000):                 # (past its start, all ones)
        bit = ((lfsr >> 22) ^ (lfsr >> 17)) & 1
        lfsr = ((lfsr << 1) | bit) & 0x7FFFFF
    noise = []
    for _ in range(16):
        out = 0
        for i, b in enumerate((20, 18, 14, 11, 9, 5, 2, 0)):
            out |= ((lfsr >> b) & 1) << (7 - i)
        noise.append(out / 255)
        bit = ((lfsr >> 22) ^ (lfsr >> 17)) & 1
        lfsr = ((lfsr << 1) | bit) & 0x7FFFFF
    shapes = [
        ('triangle $10', TEAL, [(0, 0), (0.5, 1), (1, 0)]),
        ('sawtooth $20', INK, [(0, 0), (1, 1), (1, 0)]),
        ('pulse $40', ORANGE, [(0, 1), (0.5, 1), (0.5, 0), (1, 0), (1, 1)]),
        ('noise $80', GREY, sum(([(i / 16, v), ((i + 1) / 16, v)] for i, v in enumerate(noise)), [])),
    ]
    for i, (name, col, pts) in enumerate(shapes):
        x = 40 + i * 185
        a = Axes(f, x, 60, 150, 80, (0, 1), (0, 1), frame=False)
        f.line(x, 140, x + 150, 140, GRID)
        f.line(x, 60, x, 140, GRID)
        a.plot(pts, color=col, width=2)
        f.text(x + 75, 162, name, 'middle', 12, bold=True)
    f.text(20, 200, 'pulse width (12 bits): the share of the cycle the pulse is high', size=12, color=TXT)
    for i, (pw, label) in enumerate([(0x200, '$200 12.5%'), (0x400, '$400 25%'),
                                     (0x800, '$800 50%'), (0xC00, '$C00 75%')]):
        x = 40 + i * 185
        a = Axes(f, x, 220, 150, 60, (0, 1), (0, 1), frame=False)
        f.line(x, 280, x + 150, 280, GRID)
        d = pw / 4096
        a.plot([(0, 1), (d, 1), (d, 0), (1, 0), (1, 1)], color=ORANGE, width=2)
        f.text(x + 75, 300, label, 'middle', 12)
    f.text(20, 322, '12.5% and 87.5% sound the same (the same harmonics); 50% is the hollow square wave',
           size=11, color=TXT, italic=True)
    return f.save('waveforms')


def fig_adsr():
    f = Fig(780, 340, 'The envelope (ADSR): two of GM.IN64\'s instruments, gate on for 700 ms')
    a = Axes(f, 70, 70, 680, 190, (0, 1500), (0, 255), 'time (ms); a PAL frame is 20 ms',
             'level', xticks=range(0, 1501, 100), yticks=(0, 64, 128, 192, 255))
    gate = 700
    for (ad, sr, col, label, lx) in [(0x88, 0xC9, INK, '48 STRING ENS 1: AD $88 SR $C9', 420),
                                      (0x06, 0x86, ORANGE, '33 FINGERED BASS: AD $06 SR $86', 160)]:
        e = Env()
        e.ad, e.sr = ad, sr
        pts = [(0, 0)]
        e.set_gate(True)
        t = e.run(ms(gate), pts, 0)
        e.set_gate(False)
        e.run(ms(1500 - gate), pts, t)
        a.plot(pts, color=col, width=2)
        f.text(a.X(lx), a.Y(pts[min(len(pts) - 1, int(lx / 1000 * PAL / 200))][1]) - 8, label,
               'start', 11, color=col, bold=True)
    # the gate
    f.rect(a.X(0), 312, a.X(gate) - a.X(0), 14, fill=GRID, stroke=INK)
    f.text(a.X(0) - 6, 323, 'gate', 'end', 11, color=TXT)
    f.text(a.X(gate / 2), 323, 'gate on (the note held)', 'middle', 11, color=INK)
    f.text(a.X(gate) + 6, 323, 'gate off: the release', 'start', 11, color=INK)
    # the phases of the string
    for x0, x1, s in [(0, 100, 'A'), (100, 400, 'D'), (400, 700, 'S'), (700, 1450, 'R')]:
        f.arrow2(a.X(x0) + 2, 58, a.X(x1) - 2, 58)
        f.text(a.X((x0 + x1) / 2), 53, s, 'middle', 12, bold=True)
    f.line(a.X(gate), 62, a.X(gate), 326, GREY, dash='4 3')
    f.text(a.X(1500), a.Y(204) - 4, 'sustain 12 = 204', 'end', 10, color=TXT)
    return f.save('adsr')


def fig_hard_restart():
    f = Fig(860, 560, 'A new note on a voice still sounding: no hard restart, one frame, two frames')
    fr = 312 * 63                      # cycles a frame (PAL)
    fms = fr * 1000 / PAL
    lanes = [
        (0, RED, 'restart $00: no hard restart',
         ['the release goes on; at the gate the attack waits for the',
          '15-bit rate counter to wrap (up to 33 ms, "the ADSR bug"),',
          'then starts from the old note\'s level: late and soft']),
        (1, ORANGE, 'restart $81: one frame, the test bit',
         ['AD $0F SR $00 at the note on: the wait starts a frame',
          'earlier, so the attack comes sooner, but the envelope has',
          'not emptied: it starts from the old level']),
        (2, INK, 'restart $82: two frames, the test bit (GM.IN64\'s)',
         ['the wait (at most 33 ms) ends within the two frames, the',
          'release at its fastest empties the envelope, and the gate',
          'finds it at 0: a full attack at once, the same every time']),
    ]
    for k, (hr, col, title, notes) in enumerate(lanes):
        y = 50 + k * 160
        a = Axes(f, 70, y + 20, 360, 100, (-20, 80), (0, 255), 'time (ms) from the note on' if k == 2 else '',
                 'level', xticks=range(-20, 81, 20), yticks=(0, 255))
        f.text(70, y + 10, title, size=12, bold=True, color=col)
        e = Env()
        e.ad, e.sr = 0x00, 0xA9         # the old note: releasing at rate 9 (750 ms)
        e.level, e.state, e.gate = 150, 'R', False
        e.counter = 300                 # where its rate counter happens to be (of 977)
        pts = []
        t = e.run(ms(20), pts, -20)
        if hr:
            e.ad, e.sr = 0x0F, 0x00     # the note on: the hard restart's ADSR, no gate
        t = e.run(fr * max(hr, 1), pts, t)
        e.ad, e.sr = 0x00, 0xE4         # 81 SAW LEAD's envelope, the gate
        e.set_gate(True)
        e.run(ms(80) - fr * max(hr, 1), pts, t)
        a.plot([(-20, 150)] + pts, color=col, width=2)
        for j in range(-1, 5):
            f.line(a.X(j * fms), y + 20, a.X(j * fms), y + 120, SOFT, dash='2 3')
        gx = a.X(max(hr, 1) * fms)
        f.line(gx, y + 20, gx, y + 120, col, width=1.5)
        f.text(gx + 3, y + 30, 'gate on', size=10, color=col)
        f.text(a.X(0) + 3, y + 30, 'note on', size=10, color=TXT)
        for i, l in enumerate(notes):
            f.text(450, y + 50 + i * 17, l, size=11, color=TXT)
    f.text(70, 548, 'computed with the chip\'s envelope rules; dotted: the frames (20 ms, PAL); '
           'the old note SR $A9, the new 81 SAW LEAD', size=11, color=TXT, italic=True)
    return f.save('hard_restart')


def eng_pulse(w, ps, frames):
    """the pulse sweep of eng_step: bounced between $100 and $F00"""
    out = []
    for _ in range(frames):
        if ps:
            w += ps
            if ps > 0 and (w >> 8) >= 0x0F:
                w, ps = 0xF00, -ps
            elif ps < 0 and (w >> 8) <= 0:
                w, ps = 0x100, -ps
        out.append(w)
    return out


def fig_pulse_sweep():
    f = Fig(780, 345, 'The pulse sweep (PWM): the width bounced between $100 and $F00, a step a frame')
    n = 650
    a = Axes(f, 70, 50, 680, 180, (0, n), (0, 0x1000), 'frames (50 a second on PAL)', 'pulse width',
             xticks=range(0, n + 1, 50), yticks=(0x100, 0x400, 0x800, 0xC00, 0xF00),
             yfmt=lambda v: f'${v:03X}')
    for lim in (0x100, 0xF00):
        f.line(a.X(0), a.Y(lim), a.X(n), a.Y(lim), RED, dash='5 4')
    for num, col in [(80, ORANGE), (93, TEAL)]:
        i = INS[num]
        a.steps(eng_pulse(i[4] | (i[5] & 15) << 8, signed(i[6]), n), color=col, width=1.8)
    i80, i93 = INS[80], INS[93]
    f.text(70, 300, f'80 SQUARE LEAD: from $800, sweep ${i80[6]:02X} (+{i80[6]}) a frame, '
           f'a cycle of {2 * (0xE00 // i80[6]) / 50:.1f} s', 'start', 11, color=ORANGE, bold=True)
    f.text(70, 316, f'93 METALLIC PAD: from $200, sweep ${i93[6]:02X} (+{i93[6]}) a frame, a cycle of {2 * (0xE00 // i93[6]) / 50:.1f} s',
           'start', 11, color=TEAL, bold=True)
    f.text(a.X(n) - 4, a.Y(0x100) - 5, 'the limits', 'end', 10, color=RED)
    f.text(70, 336, 'the width changes the tone, not the pitch: a slow sweep is the chorus-like "PWM" sound',
           size=11, color=TXT, italic=True)
    return f.save('pulse_sweep')


def eng_vibrato(vib, delay, fb, frames):
    """the vibrato of eng_step: offset (frequency steps) a frame"""
    depth, speed = vib >> 4, vib & 15
    if not depth:
        return [0] * frames
    q = 16 - speed
    step = (fb >> 8) * depth // q
    off, vc, vd, out = 0, 0, delay, []
    for _ in range(frames):
        if vd:
            vd -= 1
        else:
            if vc < q or vc >= 3 * q:
                off += step
            else:
                off -= step
            vc += 1
            if vc == 4 * q:
                vc, off = 0, 0
        out.append(off)
    return out


def fig_vibrato():
    f = Fig(820, 330, 'Vibrato: a delay, then a triangle; up a quarter, down a half, up a quarter')
    n = 70
    fb = freq(69)                             # A4
    a = Axes(f, 70, 60, 680, 200, (0, n), (-40, 40), 'frames from the note\'s first (gate) frame',
             'cents', xticks=range(0, n + 1, 5), yticks=(-40, -20, 0, 20, 40))
    f.line(a.X(0), a.Y(0), a.X(n), a.Y(0), INK)
    cents = lambda o: 1200 * math.log2((fb + o) / fb)
    i81 = INS[81]
    v81 = eng_vibrato(i81[7], i81[8], fb, n)
    a.steps([cents(o) for o in v81], color=INK, width=2)
    v2 = eng_vibrato(0x58, 10, fb, n)          # an example: depth 5, speed 8
    a.steps([cents(o) for o in v2], color=ORANGE, width=1.6, dash='5 3')
    f.text(a.X(36), a.Y(37), f'81 SAW LEAD on A4: $2D, delay {i81[8]}', 'start', 11, color=INK, bold=True)
    f.text(a.X(36), a.Y(31), 'depth 2, speed 13: a quarter 16-13 = 3', 'start', 11, color=INK)
    f.text(a.X(36), a.Y(25), 'frames, a 12-frame cycle: 4.2 Hz (PAL)', 'start', 11, color=INK)
    f.text(a.X(1), a.Y(-30), 'example: $58 (depth 5, speed 8), delay 10:', 'start', 11, color=ORANGE, bold=True)
    f.text(a.X(1), a.Y(-36), 'a quarter of 8 frames, a 32-frame cycle (1.6 Hz)', 'start', 11, color=ORANGE)
    # the delay and a quarter, marked
    f.arrow2(a.X(0), a.Y(12), a.X(30), a.Y(12))
    f.text(a.X(15), a.Y(12) - 5, 'V.DELAY: 30 frames, no vibrato', 'middle', 10, color=INK)
    pk = max(cents(o) for o in v81)
    f.text(a.X(n) + 4, a.Y(pk) + 4, f'±{pk:.0f}', 'start', 10, color=INK)
    f.text(70, 318, 'the depth: depth × frequency / 256 each way, about 6.6 cents a step, 15 ≈ a semitone', size=11, color=TXT, italic=True)
    return f.save('vibrato')


def wt_run(ins_no, note, frames, rows=None, wave=None):
    """the wave table of wt_row: (waveform, note) a frame"""
    i = INS[ins_no] if ins_no is not None else None
    table = rows if rows is not None else WAVES
    wt = i[3] if i else 1
    wave = (i[2] & 0xFE) if i else wave
    wn = note
    out = []
    for _ in range(frames):
        jumps = 2
        while wt:
            if wt >= len(table):
                wt = 0
                break
            w, n = table[wt]
            if w == 0xFF:
                if n == 0:
                    wt = 0
                    break
                wt = n
                jumps -= 1
                if not jumps:
                    wt = 0
                    break
                continue
            wt += 1
            if w & 0xFE:
                wave = w & 0xFE
            wn = n & 0x7F if w & 1 else max(0, min(127, note + signed(n)))
            break
        out.append((wave, wn))
    return out


ARP = [(0, 0), (0x40, 0x00), (0x00, 0x04), (0x00, 0x07), (0xFF, 0x01)]   # rows 1-4 of an example table


def fig_wavetable():
    f = Fig(780, 330, 'The wave table: a row a frame, a waveform and a note')
    n = 10
    lanes = [
        ('128 KICK on G1 (key 36)', wt_run(128, 31, n), 'a frame of noise +36, then a triangle +12, +6, 0'),
        ('129 SNARE on A#4 (key 38)', wt_run(129, 70, n), 'a frame of noise, then a pulse an octave down'),
        ('131 TOM on B2 (key 45)', wt_run(131, 47, n), 'triangle: a fourth above, then the note'),
        ('a chord (example rows)', wt_run(None, 60, n, ARP, 0x40), 'C4 E4 G4 again and again: 16.7 Hz'),
    ]
    x0, cw = 330, 42
    for k in range(n):
        f.text(x0 + k * cw + cw / 2, 52, str(k), 'middle', 11, color=TXT)
    f.text(x0 - 8, 52, 'frame', 'end', 11, color=TXT)
    for li, (name, cells, note) in enumerate(lanes):
        y = 62 + li * 62
        f.text(20, y + 22, name, size=12, bold=True)
        f.text(20, y + 38, note, size=10, color=TXT)
        prev = None
        for k, (w, nn) in enumerate(cells):
            col = WAVE_COL.get(w, SOFT)
            f.rect(x0 + k * cw + 1, y + 6, cw - 2, 38, fill=col, stroke=None, opacity=0.18 if k else 0.35)
            f.rect(x0 + k * cw + 1, y + 6, cw - 2, 38, fill='none', stroke=col, sw=1)
            f.text(x0 + k * cw + cw / 2, y + 22, WAVE_NAME.get(w, '?'), 'middle', 10, color=col, bold=True)
            f.text(x0 + k * cw + cw / 2, y + 37, nname(nn), 'middle', 11, color=INK,
                   bold=(nn, w) != prev)
            prev = (nn, w)
    f.text(20, 316, 'GM.IN64\'s rows; the chord (not in GM.IN64): $40 +0, $00 +4, $00 +7, $FF 1', size=11, color=TXT, italic=True)
    return f.save('wavetable')


def fig_glide():
    f = Fig(780, 320, 'Glide: from C4 to G4 in 8 frames, a straight line in frequency')
    n = 14
    a = Axes(f, 70, 50, 680, 200, (-3, n), (-1, 8), 'frames from the new note (legato)',
             'semitones above C4', xticks=range(-3, n + 1), yticks=range(0, 8), grid=True)
    c4, g4 = freq(60), freq(67)
    # the engine: step = (target - here) / frames; frames - 1 steps, then the target exact
    gl = 8
    step = (g4 - c4) // gl
    fc, seq = c4, []
    gn = gl
    for _ in range(n):
        gn -= 1
        fc = g4 if gn <= 0 else fc + step
        gn = max(gn, 0)
        seq.append(fc)
    semi = lambda v: 12 * math.log2(v / c4)
    a.steps([0, 0, 0], x0=-3, color=GREY, width=2)
    a.steps([7] * n, x0=0, color=ORANGE, width=2, dash='5 3')
    a.steps([semi(v) for v in seq], x0=0, color=INK, width=2)
    lin = [(k, semi(c4 + (g4 - c4) * k / gl)) for k in range(gl + 1)]
    f.text(a.X(0.3), a.Y(7.3), 'GLIDE 0: the new note at once', 'start', 11, color=ORANGE, bold=True)
    f.text(a.X(2.6), a.Y(2.0), 'GLIDE 8: 8 frames (160 ms on PAL)', 'start', 11, color=INK, bold=True)
    f.text(a.X(2.6), a.Y(1.3), 'equal steps of the frequency value: a little', 'start', 11, color=INK)
    f.text(a.X(2.6), a.Y(0.6), 'faster in pitch at the start, then exact', 'start', 11, color=INK)
    f.text(70, 300, 'only legato: a new note while the channel\'s last is held (GM.IN64 has no glides)', size=11, color=TXT, italic=True)
    return f.save('glide')


def fig_filter():
    f = Fig(780, 300, 'The filter\'s three modes, around the cutoff (a 12 dB/octave model, schematic)')
    w0 = 70
    for i, (mode, fn) in enumerate([
            ('low pass $10', lambda s, q: 1 / (s * s + s / q + 1)),
            ('band pass $20', lambda s, q: (s / q) / (s * s + s / q + 1)),
            ('high pass $40', lambda s, q: s * s / (s * s + s / q + 1))]):
        x = w0 + i * 240
        a = Axes(f, x, 50, 200, 170, (1 / 16, 16), (-36, 15), 'frequency / cutoff' if i == 1 else '',
                 'dB' if i == 0 else '', xticks=(1 / 16, 1 / 4, 1, 4, 16), yticks=(-36, -24, -12, 0, 12),
                 xfmt=lambda v: {1 / 16: '1/16', 1 / 4: '1/4', 1: 'cutoff', 4: '4', 16: '16'}[v],
                 logx=True)
        for q, col, dash, w in [(0.707, GREY, '5 3', 1.6), (1.4, SOFT, None, 1.6), (4.0, INK, None, 2)]:
            pts = []
            for k in range(161):
                r = (1 / 16) * 256 ** (k / 160)
                h = abs(fn(1j * r, q))
                pts.append((r, 20 * math.log10(max(h, 1e-6))))
            a.plot(pts, color=col, width=w, dash=dash)
        f.line(a.X(1), 50, a.X(1), 220, RED, dash='3 3')
        f.text(x + 100, 44, mode, 'middle', 12, bold=True)
    f.text(70, 262, 'resonance:', size=11, color=TXT)
    for k, (lab, col, dash) in enumerate([('none (0)', GREY, '5 3'), ('some', SOFT, None), ('high (15)', INK, None)]):
        f.line(170 + k * 130, 258, 200 + k * 130, 258, col, width=2, dash=dash)
        f.text(206 + k * 130, 262, lab, size=11, color=col)
    f.text(70, 288, 'the real curves differ from chip to chip (the 6581 most); low + high pass ($50) is a notch',
           size=11, color=TXT, italic=True)
    return f.save('filter')


def fig_filter_sweep():
    f = Fig(780, 425, 'The cutoff sweep: the synth basses\' "filter envelope"')
    n = 60
    a = Axes(f, 70, 50, 680, 110, (0, n), (0, 0x60), 'frames from the note', 'cutoff',
             xticks=range(0, n + 1, 5), yticks=(0, 0x20, 0x40, 0x60), yfmt=lambda v: f'${v:02X}')
    for num, col in [(38, INK), (39, ORANGE)]:
        i = INS[num]
        c, s, vals = i[13], signed(i[14]), []
        for k in range(n):
            vals.append(c)
            c = max(0, min(255, c + s))
        a.steps(vals, color=col, width=2)
    f.text(a.X(14), a.Y(0x58), '38 SYNTH BASS 1: low pass, resonance 10, cutoff $50, sweep -2',
           'start', 11, color=INK, bold=True)
    f.text(a.X(14), a.Y(0x4C), '39 SYNTH BASS 2: low pass, resonance 10, cutoff $40, sweep -3', 'start', 11, color=ORANGE, bold=True)
    # a bar of GROOVE.MID's bass: every note takes the filter again
    tick_us = 60e6 / 104 / 96
    frame_us = 19950
    notes = [0, 2, 4, 5, 7, 9, 11, 13, 14]           # the steps of '0 . 12 . 0 0 . 10 . 0 . 3 . 5 7 .'
    on = [math.ceil(k * 24 * tick_us / frame_us) for k in notes]
    m = 120
    b = Axes(f, 70, 245, 680, 110, (0, m), (0, 0x60), 'frames: a bar of GROOVE.MID\'s bass line (104 bpm)',
             'cutoff', xticks=range(0, m + 1, 10), yticks=(0, 0x20, 0x40, 0x60), yfmt=lambda v: f'${v:02X}')
    i = INS[38]
    c, vals = 0, []
    for k in range(m):
        if k in on:
            c = i[13]
        vals.append(c)
        c = max(0, min(255, c + signed(i[14])))
    b.steps(vals, color=INK, width=2)
    for k in on:
        f.line(b.X(k), 355, b.X(k), 361, RED, width=2)
    f.text(70, 228, 'every new note on a filtered instrument takes the filter again: the cutoff starts again '
           'from $50', size=11, color=TXT)
    f.text(70, 416, 'red: the notes on; the ear hears a "wow" on each note: the bright attack closing down',
           size=11, color=TXT, italic=True)
    return f.save('filter_sweep')


def sfx_run(row, frames):
    """KLING's driver: the pitch a frame (None after the length)"""
    wave, start, slide, length, loop = row[1], row[2] | row[3] << 8, row[4] | row[5] << 8, row[6], row[10]
    if slide > 32767:
        slide -= 65536
    p, dur, lcnt, out = start, length, loop & 0x7F, []
    out.append(p)                          # the start frame: the start pitch, the gate
    for _ in range(frames - 1):
        if dur == 0:
            out.append(None)
            continue
        dur -= 1
        if dur == 0:
            out.append(None)               # the gate off: the release
            continue
        p = (p + slide) & 0xFFFF
        if loop & 0x7F:
            lcnt -= 1
            if lcnt == 0:
                lcnt, p = loop & 0x7F, start
        out.append(p)
    return out


def fx_rows(path):
    rows = {}
    for l in open(path):
        m = re.match(r'\.byte ([^;]+);\s*(\d+)\s+(.*)', l)
        if m:
            vals = [int(x.strip()[1:], 16) if x.strip().startswith('$') else int(x)
                    for x in m.group(1).split(',')]
            rows[m.group(3).strip()] = vals
    return rows


def fig_sfx():
    game = fx_rows(os.path.join(ROOT, 'data', 'tables', 'game.s'))
    ui = fx_rows(os.path.join(ROOT, 'data', 'tables', 'ui.s'))
    f = Fig(780, 320, 'Sound effects: a start pitch and a slide a frame (KLING\'s driver)')
    picks = [('DIE (game.s 5): noise, slide -1923, 12 frames', game['DIE'], GREY, 20),
             ('ESPAWN (game.s 8): pulse, slide -384, loop 4', game['ESPAWN'], ORANGE, 30),
             ('OPEN (ui.s 8): triangle, slide +768, 8 frames', ui['OPEN'], TEAL, 12)]
    for k, (name, row, col, n) in enumerate(picks):
        x = 70 + k * 240
        seq = sfx_run(row, n)
        top = max(hz(v) for v in seq if v is not None)
        top = math.ceil(top / 200) * 200
        a = Axes(f, x, 80, 190, 160, (0, n), (0, top), 'frames' if k == 1 else '', 'Hz' if k == 0 else '',
                 xticks=range(0, n + 1, 5 if n > 12 else 2), yticks=(0, top // 2, top))
        pts = []
        for i, v in enumerate(seq):
            if v is not None:
                pts.append([(i, hz(v)), (i + 1, hz(v))])
        for seg in pts:
            a.plot(seg, color=col, width=2.2)
        for i in range(1, len(seq)):
            if seq[i] is not None and seq[i - 1] is not None:
                a.plot([(i, hz(seq[i - 1])), (i, hz(seq[i]))], color=col, width=0.8)
        length = row[6]
        if length < n:
            f.line(a.X(length), 80, a.X(length), 240, RED, dash='3 3')
            f.text(a.X(length) + 3, 94, 'gate off', size=10, color=RED)
        f.text(x, 52, name.split(':')[0], size=12, bold=True)
        f.text(x, 67, name.split(': ', 1)[1], size=10, color=TXT)
        if k == 0:
            f.text(a.X(9) - 4, a.Y(top * 0.62), 'wraps past 0', 'end', 10, color=RED)
    f.text(70, 305, 'falling noise: an explosion; a falling pulse, looped: a zap; rising: "open"', size=11, color=TXT, italic=True)
    return f.save('sfx_sweeps')


def fig_voices():
    """GROOVE.MID's fifth bar (lead, bass, drums) on three voices, allocated
    as MIDIPLAY does it"""
    sys.path.insert(0, HERE)
    import showcase_midi as sm
    s = sm.groove()
    ev = []
    for ch, lst in s.ev.items():
        for t, order, data in lst:
            if data[0] & 0xF0 in (0x80, 0x90):
                ev.append((t, ch, order, data[0] & 0xF0, data[1]))
    ev.sort(key=lambda e: (e[0], e[1], e[2]))
    tick_us, frame_us = 60e6 / 104 / 96, 19950
    bar = 16 * 24
    t0 = 4 * bar                                   # the fifth bar: the lead comes in
    state, chan, key, age, stamp = [0] * 3, [0] * 3, [0] * 3, [0] * 3, [0]
    spans = []                                     # (voice, ch, key, on, off, end)
    open_ = [None] * 3
    release = {0: 0x4, 1: 0x6, 9: 0}               # SR's release of 81, 38; drums: decay

    def st(x):
        stamp[0] += 1
        age[x] = stamp[0]

    def oldest(held):
        best, bx = 1 << 30, -1
        for x in (2, 1, 0):
            if (state[x] == 1) == held and age[x] < best:
                best, bx = age[x], x
        return bx

    def close(x, fr):
        if open_[x] is not None:
            v, ch, k, on, off = open_[x]
            spans.append((v, ch, k, on, off if off is not None else fr, fr))
            open_[x] = None

    for t, ch, order, kind, k in ev:
        if t >= t0 + 2 * bar:
            break
        fr = (t * tick_us) / frame_us - (t0 * tick_us) / frame_us
        if kind == 0x80:
            for x in (2, 1, 0):
                if state[x] == 1 and chan[x] == ch and key[x] == k:
                    state[x] = 2
                    st(x)
                    if open_[x] is not None and t >= t0:
                        open_[x][4] = fr
                    break
            continue
        x = next((x for x in (2, 1, 0) if state[x] and chan[x] == ch and key[x] == k), -1)
        if x < 0:
            x = oldest(False)
        if x < 0:
            x = oldest(True)
        if t >= t0:
            close(x, fr)
        state[x], chan[x], key[x] = 1, ch, k
        st(x)
        if ch == 9:
            state[x] = 2
        if t >= t0:
            open_[x] = [x, ch, k, fr, fr + 1 if ch == 9 else None]
    end = (2 * bar * tick_us) / frame_us
    for x in range(3):
        close(x, end)
    f = Fig(780, 280, 'GROOVE.MID\'s bars 5 and 6 on one SID\'s three voices, as MIDIPLAY allocates them')
    a = Axes(f, 90, 50, 660, 150, (0, end), (0, 3), 'frames (PAL)', '', xticks=range(0, int(end) + 1, 20),
             yticks=(), grid=True)
    cols = {0: ORANGE, 1: INK, 9: GREY}
    for x in range(3):
        f.text(84, a.Y(2.5 - x) + 4, f'voice {x + 1}', 'end', 11, color=INK)
    for v, ch, k, on, off, fin in spans:
        y = a.Y(3 - v) + 6
        h = a.Y(0) - a.Y(1) - 12
        c = cols[ch]
        f.rect(a.X(on), y, max(1.5, a.X(off) - a.X(on)), h, fill=c, stroke=None, opacity=0.85)
        if fin > off:
            f.rect(a.X(off), y, a.X(fin) - a.X(off), h, fill=c, stroke=None, opacity=0.2)
    for k, (lab, c) in enumerate([('lead: 81 SAW LEAD', ORANGE), ('bass: 38 SYNTH BASS 1', INK),
                                  ('drums: kit 0', GREY)]):
        f.rect(90 + k * 225, 238, 14, 10, fill=c, stroke=None)
        f.text(110 + k * 225, 247, lab, size=11, color=c)
    f.text(90, 270, 'solid: the gate on (a drum: its first frame); pale: the release, until the voice is taken again',
           size=11, color=TXT, italic=True)
    return f.save('voices')


def chain_run(steps, hold, total):
    """a note of a chained instrument, a frame at a time, as ch_tick and
    ch_go have it: steps [(instrument, frames, how)], the head first (its
    frames: when the next comes); the gate on at frame 0 (after the hard
    restart), off at `hold`. The level (every 200 cycles) and, a frame
    each, the waveform"""
    fr = 312 * 63
    e = Env()
    pts, waves = [(0, 0)], []
    k, left = 0, steps[0][1]
    ins = INS[steps[0][0]]
    e.ad, e.sr = ins[0], ins[1]
    e.set_gate(True)
    gap = False
    t = 0
    for n in range(total):
        if n == hold:
            e.set_gate(False)
        if gap:                                     # a new attack's second frame
            e.ad, e.sr = ins[0], ins[1]
            if n < hold:
                e.set_gate(True)
            gap = False
        if n and k + 1 < len(steps) and left is not None:
            left -= 1
            if left == 0:                           # the next sound
                k += 1
                ins = INS[steps[k][0]]
                how = steps[k - 1][2]
                left = steps[k][1]
                if how & 0x80 and n < hold:         # a new attack: the gate off a frame
                    e.set_gate(False)
                    gap = True
                else:                               # the envelope goes on
                    e.ad, e.sr = ins[0], ins[1]
        w = ins[2] & 0xF0
        if ins[3] and n - sum(s[1] for s in steps[:k]) < 1:
            w = 0x80                                # (the wave table's noise frame)
        waves.append(w)
        t = e.run(fr, pts, t, step=400)
    return pts, waves


def fig_chains():
    f = Fig(780, 470, 'Chains: one voice, one note, two or three sounds (GM.IN64\'s bank 8)')
    fms = 312 * 63 * 1000 / PAL
    lanes = [
        ('170 CHAIN PIANO: the envelope goes on', [(170, 6, 0), (171, 20, 0), (172, None, 0)], 60, 100,
         ['hammer, string: 25 % pulse', 'body: 50 % pulse', 'tail: triangle']),
        ('184 CHAIN NEW AGE: a new attack', [(184, 12, 0x80), (89, None, 0)], 70, 100,
         ['pluck: 19 % pulse', 'the gate off a frame, then 89 WARM PAD (saw) swelling', '']),
    ]
    for li, (title, steps, hold, total, names) in enumerate(lanes):
        y = 50 + li * 200
        a = Axes(f, 70, y + 20, 680, 120, (0, total), (0, 255), 'frames from the gate (PAL, 20 ms)' if li else '',
                 'level', xticks=range(0, total + 1, 10), yticks=(0, 128, 255))
        f.text(70, y + 10, title, size=12, bold=True)
        pts, waves = chain_run(steps, hold, total)
        x0 = 0
        for i in range(1, total + 1):               # the waveform, a band a sound
            if i == total or waves[i] != waves[x0]:
                f.rect(a.X(x0), y + 20, a.X(i) - a.X(x0), 120, fill=WAVE_COL.get(waves[x0], GRID),
                       stroke=None, opacity=0.12)
                x0 = i
        a.plot([(ms_ / fms, lv) for ms_, lv in pts], color=INK, width=2)
        at = 0
        for k, (ins, n, how) in enumerate(steps):
            if names[k]:
                f.text(a.X(at) + 4, y + 34 + 13 * k, names[k], size=10, color=TXT)
            if n:
                at += n
                f.line(a.X(at), y + 20, a.X(at), y + 140, SOFT, dash='3 3')
        f.line(a.X(hold), y + 20, a.X(hold), y + 140, GREY, dash='5 3')
        f.text(a.X(hold) + 3, y + 136, 'note off', size=10, color=GREY)
    f.text(70, 446, 'computed with the chip\'s envelope rules and the engine\'s steps; dashed blue: the switches;',
           size=11, color=TXT, italic=True)
    f.text(70, 462, 'the bands: the waveform (grey noise, orange pulse, teal triangle, blue saw)',
           size=11, color=TXT, italic=True)
    return f.save('chains')


FIGS = [fig_waveforms, fig_adsr, fig_hard_restart, fig_pulse_sweep, fig_vibrato, fig_wavetable,
        fig_glide, fig_filter, fig_filter_sweep, fig_sfx, fig_voices, fig_chains]

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for fn in FIGS:
        print(fn())
