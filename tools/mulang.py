#!/usr/bin/env python3
"""mulang.py: MULANG (docs/languages/MULANG.md), music as text, to a MIDI file.

    python3 tools/mulang.py TUNE.mu OUT.mid
    python3 tools/mulang.py --list TUNE.mu      the notes: bar, tick, length, key
    python3 tools/mulang.py --test              the tests (tools/mulang_test.py)

The core is the language Tunecraft by zocky (github.com/zocky/tunecraft),
used with their agreement: written anew from its description, its rules as
its own program has them. Added: _ (held), ^ (short), X_ (slurred), Qn, kits.

No tree is needed to place the notes: a sequence's shares are added up,
then each part begins at start + length * shares before it / all shares,
so the rounding to ticks never adds up. The 6502's compiler is to give the
same ticks.
"""
import re
import struct
import sys
from fractions import Fraction as F

TPQ = 96                                # ticks a quarter
MAJOR = (0, 2, 4, 5, 7, 9, 11)
MODES = [tuple((MAJOR[(m + i) % 7] - MAJOR[m]) % 12 for i in range(7)) for m in range(7)]
ROMAN = dict(I=1, II=2, III=3, IV=4, V=5, VI=6, VII=7)
KIT = dict(b=36, s=38, h=42, o=46, c=49, r=51, x=39, k=37, l=45, m=47, t=50, w=56)
MAXBARS = 2000
SOUNDS = """acoustic_grand_piano bright_acoustic_piano electric_grand_piano honkytonk_piano
electric_piano_1 electric_piano_2 harpsichord clavinet celesta glockenspiel music_box vibraphone
marimba xylophone tubular_bells dulcimer drawbar_organ percussive_organ rock_organ church_organ
reed_organ accordion harmonica tango_accordion acoustic_guitar_nylon acoustic_guitar_steel
electric_guitar_jazz electric_guitar_clean electric_guitar_muted overdriven_guitar distortion_guitar
guitar_harmonics acoustic_bass electric_bass_finger electric_bass_pick fretless_bass slap_bass_1
slap_bass_2 synth_bass_1 synth_bass_2 violin viola cello contrabass tremolo_strings pizzicato_strings
orchestral_harp timpani string_ensemble_1 string_ensemble_2 synth_strings_1 synth_strings_2 choir_aahs
voice_oohs synth_choir orchestra_hit trumpet trombone tuba muted_trumpet french_horn brass_section
synth_brass_1 synth_brass_2 soprano_sax alto_sax tenor_sax baritone_sax oboe english_horn bassoon
clarinet piccolo flute recorder pan_flute blown_bottle shakuhachi whistle ocarina lead_1_square
lead_2_sawtooth lead_3_calliope lead_4_chiff lead_5_charang lead_6_voice lead_7_fifths lead_8_bass__lead
pad_1_new_age pad_2_warm pad_3_polysynth pad_4_choir pad_5_bowed pad_6_metallic pad_7_halo pad_8_sweep
fx_1_rain fx_2_soundtrack fx_3_crystal fx_4_atmosphere fx_5_brightness fx_6_goblins fx_7_echoes fx_8_scifi
sitar banjo shamisen koto kalimba bagpipe fiddle shanai tinkle_bell agogo steel_drums woodblock taiko_drum
melodic_tom synth_drum reverse_cymbal guitar_fret_noise breath_noise seashore bird_tweet telephone_ring
helicopter applause gunshot""".split()


class MuError(Exception):
    pass


class Parser:
    """The text to nodes: tuples, the kind first, the place in the text last"""

    def __init__(self, text):
        self.s, self.i = text, 0

    def fail(self, what, at=None):
        at = self.i if at is None else at
        line = self.s.count('\n', 0, at) + 1
        raise MuError('%d:%d ?%s' % (line, at - (self.s.rfind('\n', 0, at) + 1) + 1, what))

    def skip(self):
        """blanks and comments; was there any?"""
        a = self.i
        while True:
            m = re.compile(r'\s+|//[^\n]*').match(self.s, self.i)
            if m:
                self.i = m.end()
            elif self.s.startswith('/*', self.i):
                e = self.s.find('*/', self.i + 2)
                if e < 0:
                    self.fail('COMMENT WITHOUT AN END')
                self.i = e + 2
            else:
                return self.i > a

    def m(self, rx):
        m = re.compile(rx).match(self.s, self.i)
        if m:
            self.i = m.end()
        return m

    def peek(self):
        return self.s[self.i:self.i + 1]

    def tune(self):
        r = self.statements()
        if self.i < len(self.s):
            self.fail('NOT UNDERSTOOD: ' + self.s[self.i:self.i + 8].split('\n')[0])
        return r

    def statements(self):
        out = []
        while True:
            self.skip()
            at = self.i
            if self.peek() == '@':
                out.append(self.setting(at))
            elif self.peek() == '[':
                out.append(self.bars())
            elif self.peek() == '{':
                out.append(self.scope())
            elif self.peek() == '$':
                m = self.m(r'\$([A-Za-z][A-Za-z0-9]*)')
                self.skip()
                if not m or not self.m('='):
                    self.fail('NOTES GO IN [ ]' if m else 'A NAME IS MISSING', at)
                self.skip()
                v = (self.bars() if self.peek() == '[' else self.scope() if self.peek() == '{' else self.seq())
                out.append(('assign', m[1].lower(), v, at))
            else:
                return out

    def setting(self, at):
        m = self.m(r'@track[ \t]+("[^"]+"|[A-Za-z]\w*)[ \t]*=[ \t]*("[^"]+"|[^ \r\n\t]+)([ \t]+[ADSR]\d+)*')
        if m:
            return ('track', m[1].strip('"'), m[2].strip('"').split('/')[-1], at)
        m = self.m(r'@title[ \t]+"([^"]*)"')
        if m:
            return ('title', m[1], at)
        if self.m(r'@soundfont[^\n]*'):         # (Tunecraft's: where its samples are)
            return ('nothing', at)
        self.fail('NO SUCH SETTING')

    def scope(self):
        at = self.i
        self.i += 1
        r = self.statements()
        if not self.m(r'\}'):
            self.fail('} MISSING, FOR THIS ONE' if self.i >= len(self.s) else 'NOT UNDERSTOOD', at if self.i >= len(self.s) else None)
        return ('scope', r, at)

    def bars(self):
        at = self.i
        self.i += 1
        out = []
        while True:
            self.skip()
            t = self.m(r'(\d+)\s*[x×]\s*(?=\[)')
            if t:
                out.append(('times', int(t[1]), self.bars(), at))
            elif self.peek() == '[':
                out.append(self.bars())
            elif self.peek() not in ('|', ']', '') and not re.match(r'/\s', self.s[self.i:self.i + 2]):
                out.append(self.seq())
            self.skip()
            if self.m(r'\]'):
                return ('bars', out, at)
            if not self.m(r'\||/(?=\s)'):
                self.fail('] MISSING, FOR THIS ONE' if self.i >= len(self.s) else 'NOT UNDERSTOOD: ' + self.peek(),
                          at if self.i >= len(self.s) else None)

    END = ('|', ']', ')', ';', '}', '&', '')

    def seq(self):
        """items, in parts between semicolons"""
        at = self.i
        parts = [[]]
        while True:
            self.skip()
            c = self.peek()
            if c == ';':
                if not parts[-1]:
                    self.fail('NOTHING BEFORE ;')
                self.i += 1
                parts.append([])
                continue
            if (c in ('|', ']', ')', '}', '[', '{', '@', '') or re.match(r'/\s', self.s[self.i:self.i + 2])
                    or re.match(r'\$[A-Za-z][A-Za-z0-9]*\s*=', self.s[self.i:self.i + 80])):
                break
            if c == '&':
                self.fail('NOTHING BEFORE &')
            parts[-1].append(self.item())
            a = self.i
            if not self.skip() and self.peek() not in self.END:
                self.fail('A BLANK IS MISSING', a)
        if not parts[-1]:
            self.fail('NOTHING HERE')
        return ('seq', parts, at)

    def item(self):
        at = self.i
        m = self.m(r'"([^"\n]+)"')
        if m:
            return ('on', m[1], at)
        m = self.m(r'(\d\d?)/(128|64|32|16|8|4|2|1)(?!\d)')
        if m:
            return ('time', int(m[1]), int(m[2]), at)
        for k, rx in (('tempo', r'T(\d\d\d?)'), ('vel', r'V(\d+)'), ('gate', r'Q([1-8])')):
            m = self.m(rx)
            if m:
                return (k, int(m[1]), at)
        m = self.m(r'<+|>+')
        if m:
            return ('swell', len(m[0]) * (1 if m[0][0] == '<' else -1), at)
        m = self.m(r'([+-]*)(?:([A-G])|(VII|VI|V|IV|III|II|I))([#♯]+|[b♭]+)?(m|\((?:VII|VI|V|IV|III|II|I)\))?')
        if m:
            semi = 12 * (m[1].count('+') - m[1].count('-')) + self.acc(m[4])
            mode = None if not m[5] else 6 if m[5] == 'm' else ROMAN[m[5][1:-1]]
            return ('key', m[2], semi, mode, at) if m[2] else ('shift', ROMAN[m[3]], semi, mode, at)
        m = self.m(r'(\d+)\s*[x×]\s*(?=[^\s|\];&)])')
        if m:
            return ('times', int(m[1]), self.together(), at)
        return self.together()

    @staticmethod
    def acc(t):
        return 0 if not t else len(t) if t[0] in '#♯' else -len(t)

    def together(self):
        at = self.i
        out = [self.note()]
        while True:
            a = self.i
            self.skip()
            if not self.m('&'):
                self.i = a
                return out[0] if len(out) == 1 else ('poly', out, at)
            self.skip()
            out.append(self.note())

    def note(self):
        """the note, its semitones, its shares, louder, short, slurred"""
        at = self.i
        o = self.m(r'[+-]*')[0]
        m = self.m(r'[a-z1-7]|0|_|\$([A-Za-z][A-Za-z0-9]*)')
        if m and m[1]:
            atom = ('use', m[1].lower(), at)
        elif m:
            atom = (m[0], at)
        elif self.peek() == '(':
            a = self.i
            self.i += 1
            atom = ('group', self.seq(), a)
            if not self.m(r'\)'):
                self.fail(') MISSING, FOR THIS ONE', a)
        else:
            self.fail('NOT UNDERSTOOD: ' + (self.peek() or 'THE END'))
        semi = 12 * (o.count('+') - o.count('-')) + self.acc((self.m(r'[#♯]+|[b♭]+') or [''])[0])
        t = self.m(r":+|'+")
        shares = F(1) if not t else F(2) ** (len(t[0]) if t[0][0] == ':' else -len(t[0]))
        d = self.m(r'\.+')
        if d:
            shares *= 2 - F(1, 2 ** len(d[0]))
        loud, short, slur = 0, False, False
        while True:
            t = self.m(r'!+|\?+|\^|_')
            if not t:
                break
            if t[0] == '^':
                short = True
            elif t[0] == '_':
                slur = True
            else:
                loud += len(t[0]) * (1 if t[0][0] == '!' else -1)
        return ('note', atom, semi, shares, loud, short, slur, at)


class Tune:
    def __init__(self, text):
        self.p = Parser(text)
        self.fail = self.p.fail
        self.title, self.stream = '', 0
        self.macros, self.using = {}, []
        self.tracks = {'default': 'acoustic_grand_piano'}
        self.sig = {}                   # bar -> (n, m)
        self.tempi = []                 # ((bar, part of it), bpm)
        self.notes = []                 # [track, key, velocity, from, to, part sounding, stream]
        self.st = dict(track='default', vel=66, gate=8, shift=0, loud=0, short=False, slur=False)
        self.setkey(0, 60, 1)
        self.bars = self.statements(self.p.tune(), 0)
        self.timing()

    # --- the key
    def setkey(self, letter, base, mode):
        s = MODES[mode - 1]
        # a letter: the key's own note on that line, between the c and b around its root
        lines = [base + s[(l - letter) % 7] - (12 if l < letter else 0) for l in range(7)]
        steps = [base + x for x in s]
        self.st.update(mode=mode, lines=lines, key=steps, steps=steps)

    # --- the statements
    def statements(self, nodes, bar):
        """all begin at the same bar; the last one's end"""
        last = bar
        for n in nodes:
            k = n[0]
            if k == 'assign':
                self.macros[n[1]] = n[2]
            elif k == 'track':
                self.tracks[n[1]] = n[2]
                self.program(n[2], n[-1])
            elif k == 'title':
                self.title = n[1]
            elif k in ('bars', 'scope'):
                self.stream += 1        # (what a hold may hold on to)
                last = max(last, self.block(n, bar))
        return last

    def block(self, n, bar):
        if n[0] == 'scope':
            m, self.macros = self.macros, dict(self.macros)
            bar = self.statements(n[1], bar)
            self.macros = m
            return bar
        if n[0] == 'times':
            for _ in range(n[1]):
                bar = self.block(n[2], bar)
            return bar
        st = dict(self.st)
        for b in n[1]:
            if bar > MAXBARS:
                self.fail('TOO MANY BARS', n[-1])
            bar = self.bar(b, bar) if b[0] == 'seq' else self.block(b, bar)
        self.st = st
        return bar

    def bar(self, seq, bar):
        items = [x for p in seq[1] for x in p]
        big = [x for x in items if self.holds_bars(x)]
        if big:                         # a macro of bars, settings before it
            for x in items:
                if x in big:
                    n, y = (x[1], x[2]) if x[0] == 'times' else (1, x)
                    for _ in range(n):
                        bar = self.use(y[1], lambda v: self.block(v, bar))
                elif self.shares(x):
                    self.fail('BARS AND NOTES IN ONE BAR', x[-1])
                else:
                    self.place(x, (bar, F(0)), F(0))
            return bar
        self.started = False
        if not self.sumup(seq):
            self.place_seq(seq, (bar, F(0)), F(0))
            return bar
        self.place_seq(seq, (bar, F(0)), F(1))
        return bar + 1

    def holds_bars(self, x):
        if x[0] == 'times':
            x = x[2]
        return x[0] == 'note' and x[1][0] == 'use' and self.macros.get(x[1][1], ' ')[0] in ('bars', 'scope')

    def use(self, atom, do):
        name = atom[1]
        if name not in self.macros:
            self.fail('NO MACRO $' + name.upper(), atom[-1])
        if name in self.using:
            self.fail('$%s USES ITSELF' % name.upper(), atom[-1])
        self.using.append(name)
        r = do(self.macros[name])
        self.using.pop()
        return r

    # --- shares
    def shares(self, x):
        k = x[0]
        if k == 'times':
            return x[1] * self.shares(x[2])
        if k == 'poly':
            return max(self.shares(y) for y in x[1])
        if k != 'note':
            return 0
        a = x[1]
        if a[0] == 'group' and not self.sumup(a[1]):
            return 0
        if a[0] == 'use':
            def inside(v):
                if v[0] != 'seq':
                    self.fail('$%s HAS BARS: NOT IN A BAR WITH NOTES' % a[1].upper(), a[-1])
                return self.sumup(v)
            if not self.use(a, inside):
                return 0
        return x[3]

    def sumup(self, seq):
        """is there anything in it that takes time?"""
        return any(self.shares(x) for p in seq[1] for x in p)

    def place_seq(self, seq, at, ln):
        parts = [(p, sum(self.shares(x) for x in p)) for p in seq[1]]
        n = sum(1 for p, s in parts if s)
        for p, total in parts:
            pl = ln / n if total else F(0)
            done = F(0)
            for x in p:
                s = self.shares(x)
                self.place(x, self.add(at, pl * done / total if total else F(0)), pl * s / total if total else F(0))
                done += s
            at = self.add(at, pl)

    @staticmethod
    def add(at, d):
        b, f = at[0], at[1] + d
        return (b + 1, F(0)) if f == 1 else (b, f)

    def place(self, x, at, ln):
        k, st = x[0], self.st
        if k == 'on':
            if x[1] not in self.tracks:
                self.program(x[1], x[-1])
                self.tracks[x[1]] = x[1]
            st['track'] = x[1]
        elif k == 'time':
            if self.started or at[1]:
                self.fail('THE MEASURE CHANGES AT A BAR\'S START', x[-1])
            if self.sig.get(at[0], x[1:3]) != x[1:3]:
                self.fail('ANOTHER TRACK HAS %d/%d IN THIS BAR' % self.sig[at[0]], x[-1])
            self.sig[at[0]] = x[1:3]
        elif k == 'tempo':
            self.tempi.append((at, x[1]))
        elif k == 'vel':
            st['vel'] = x[1]
        elif k == 'gate':
            st['gate'] = x[1]
        elif k == 'swell':
            st['vel'] += 12 * x[1]
        elif k == 'key':
            letter = 'CDEFGAB'.index(x[1])
            self.setkey(letter, 60 + MAJOR[letter] + x[2], x[3] or 1)
        elif k == 'shift':
            mode = x[3] or (st['mode'] + x[1] - 2) % 7 + 1
            base = st['key'][x[1] - 1] + x[2]
            st['steps'] = [base + s for s in MODES[mode - 1]]
        elif k == 'times':
            for i in range(x[1]):
                self.place(x[2], self.add(at, ln * i / x[1]), ln / x[1])
        elif k == 'poly':
            most = self.shares(x)
            for y in x[1]:
                self.place(y, at, ln * self.shares(y) / most if most else F(0))
        else:
            self.place_note(x, at, ln)

    def place_note(self, x, at, ln):
        _, atom, semi, _, loud, short, slur, pos = x
        st = self.st
        old = {k: st[k] for k in ('shift', 'loud', 'short', 'slur')}
        st['shift'] += semi
        st['loud'] += loud
        st['short'] |= short
        st['slur'] |= slur
        a = atom[0]
        if a == 'group':
            keep = dict(st)
            self.place_seq(atom[1], at, ln)
            self.st = st = keep
        elif a == 'use':
            self.use(atom, lambda v: self.place_seq(v, at, ln))
        else:
            self.started = True
            if a == '_':
                held = [n for n in self.notes if n[4] == at and n[0] == st['track'] and n[6] == self.stream]
                if not held:
                    self.fail('NOTHING TO HOLD', pos)
                for n in held:
                    n[4] = self.add(at, ln)
            elif a not in 'p0':
                key = self.pitch(a, pos) + st['shift']
                if not 0 <= key <= 127:
                    self.fail('TOO HIGH OR LOW', pos)
                v = min(127, max(1, st['vel'] + 12 * st['loud']))
                g = F(8 if st['slur'] else st['gate'], 8) * (F(1, 2) if st['short'] else 1)
                self.notes.append([st['track'], key, v, at, self.add(at, ln), g, self.stream])
        self.st.update(old)

    def pitch(self, a, pos):
        kit = self.tracks[self.st['track']] == 'kit'
        if kit and a in KIT:
            return KIT[a]
        if a in '1234567':
            return self.st['steps'][int(a) - 1]
        if a in 'abcdefg' and not kit:
            return self.st['lines']['cdefgab'.index(a)]
        self.fail('NO SUCH %s: %s' % ('DRUM' if kit else 'NOTE', a), pos)

    # --- ticks
    def timing(self):
        self.start, t, sig = [], 0, (4, 4)
        for b in range(self.bars + 2):
            sig = self.sig.get(b, sig)
            self.start.append((t, F(4 * TPQ * sig[0], sig[1]), sig))
            t += self.start[-1][1]

    def tick(self, at):
        s, n, _ = self.start[at[0]]
        return s + n * at[1]

    def events(self):
        """(track, on, off, key, velocity), in ticks, by time"""
        half = lambda x: int(x + F(1, 2))
        out = []
        for tr, key, v, a, b, g, _ in self.notes:
            a, b = self.tick(a), self.tick(b)
            on = half(a)
            out.append((tr, on, max(on + 1, half(a + (b - a) * g)), key, v))
        return sorted(out, key=lambda e: (e[1], e[0], e[3]))

    def program(self, sound, pos):
        """the GM program of a sound's name, None for drums"""
        n = re.sub(r'[^a-z0-9]+', '_', sound.lower())
        if n in ('kit', 'percussion', 'drums'):
            return None
        for ok in (lambda s: s == n, lambda s: s.startswith(n), lambda s: n in s):
            for i, s in enumerate(SOUNDS):
                if ok(s):
                    return i
        if n[-1:].isdigit():            # ("french_horn2": a second track of it)
            return self.program(n.rstrip('0123456789_'), pos)
        self.fail('NO SOUND "%s"' % sound, pos)

    def midi(self):
        chan, out = {}, []
        used = [t for t in self.tracks if any(n[0] == t for n in self.notes)]
        for t in used:                  # a channel a sound
            p = self.program(self.tracks[t], 0)
            if p not in chan:
                n = len([c for c in chan if c is not None])
                if p is not None and n > 14:
                    raise MuError('MORE THAN 15 SOUNDS')
                chan[p] = 9 if p is None else n + (n > 8)
        ev = [(0, 0, b'\xff\x03' + vlq(len(self.title)) + self.title.encode('ascii', 'replace'))]
        for b, (t, _, s) in enumerate(self.start[:max(1, self.bars)]):
            if b == 0 or s != self.start[b - 1][2]:
                ev.append((int(t), 1, bytes([0xFF, 0x58, 4, s[0], s[1].bit_length() - 1, 24, 8])))
        tempo = {0: 120}
        for at, bpm in self.tempi:
            tempo[int(self.tick(at) + F(1, 2))] = bpm
        for t, bpm in tempo.items():
            ev.append((t, 1, b'\xff\x51\x03' + round(60e6 / bpm).to_bytes(3, 'big')))
        out.append(ev)
        end = int(self.start[self.bars][0])
        notes = self.events()
        for p, c in chan.items():
            ev = [] if p is None else [(0, 0, bytes([0xC0 | c, p]))]
            for tr, on, off, key, v in notes:
                if self.program(self.tracks[tr], 0) == p:
                    ev += [(on, 2, bytes([0x90 | c, key, v])), (off, 1, bytes([0x80 | c, key, 0]))]
            out.append(ev)
        data = b'MThd' + struct.pack('>IHHH', 6, 1, len(out), TPQ)
        for ev in out:
            t, b = 0, b''
            for at, _, d in sorted(ev, key=lambda e: e[:2]):
                b += vlq(at - t) + d
                t = at
            b += vlq(max(0, end - t)) + b'\xff\x2f\x00'
            data += b'MTrk' + struct.pack('>I', len(b)) + b
        return data

    def most(self):
        """the notes sounding at once, at most"""
        ev = sorted([(on, 1) for _, on, _, _, _ in self.events()] + [(off, -1) for _, _, off, _, _ in self.events()])
        n = top = 0
        for _, d in ev:
            n += d
            top = max(top, n)
        return top


def vlq(n):
    out = [n & 0x7F]
    while n > 127:
        n >>= 7
        out.append(0x80 | n & 0x7F)
    return bytes(reversed(out))


def main(a):
    if a == ['--test']:
        import mulang_test
        return mulang_test.main()
    try:
        name = a[-1] if a[0] == '--list' else a[0]
        t = Tune(open(name, encoding='utf-8').read())
        if a[0] == '--list':
            for tr, on, off, key, v in t.events():
                b = max(i for i in range(t.bars) if t.start[i][0] <= on)
                print('%4d %4d %4d  %-3s %3d  %s' % (b + 1, on - t.start[b][0], off - on, key, v, tr))
        else:
            d = t.midi()
            open(a[1], 'wb').write(d)
            print('%s: %d bars, %d notes, %d at once at most, %d bytes' % (a[1], t.bars, len(t.notes), t.most(), len(d)))
    except MuError as e:
        sys.exit('%s:%s' % (name, e))


if __name__ == '__main__':
    main(sys.argv[1:])
