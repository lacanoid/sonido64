#!/usr/bin/env python3
"""mml.py: MML text (docs/MML.md, The grammar) to MIDIPLAY's compact form
(docs/MIDI.md, The compact form), for tools/stack.py's phrases.

    python3 tools/mml.py "T100 L4 CDE(CEG)2"     shows the events and bytes

The part of the grammar a phrase needs, not all of it: notes with # + - and
a length, dots, ties ^, slurs &; R P rests; N numbers; chords (CEG)2;
tuplets {CDE}4; L O < > K Q MN ML MS; T, once, for the whole phrase;
[ ... : ... ]n loops (written out); @"NAME" an instrument; | bars, checked
against 4/4 (`time`). A track a line, "A:" to "D:" in front (none: A).
Not yet: V U @{} @n *, macros, # lines, drum steps, .MID files.
"""
import re
import sys

TPQ = 96                        # ticks a quarter
SEMI = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)
LOW, HIGH = 12, 101             # C-0 to F-7 (KEY may add 6: the SID's top is A#7)


class MMLError(Exception):
    pass


class Track:
    """One track's text -> events (tick, order, kind, value)"""

    def __init__(self, text, insts, time, base=0):
        self.s, self.i, self.insts, self.time = text, 0, insts, time
        self.ev, self.t, self.len = [], 0, TPQ
        self.oct, self.tr, self.gate, self.tempo = 4, 0, 7, None
        self.bar = 0            # where the bar began
        self.bars = 0

    def err(self, what):
        raise MMLError(f'at "{self.s[max(0, self.i - 1):][:12]}": {what}')

    def peek(self):
        while self.i < len(self.s) and self.s[self.i].isspace():
            self.i += 1
        return self.s[self.i].upper() if self.i < len(self.s) else ''

    def num(self, default=None, lo=0, hi=9999):
        m = re.compile(r'\d+').match(self.s, self.i)
        if not m:
            if default is None:
                self.err('a number is missing')
            return default
        self.i = m.end()
        v = int(m.group())
        if not lo <= v <= hi:
            self.err(f'{v} is not {lo} to {hi}')
        return v

    def one_len(self, default):
        if self.i < len(self.s) and self.s[self.i] == '%':
            self.i += 1
            n = self.num(lo=1)
        else:
            m = self.num(0, 1, 384)
            if m and 4 * TPQ % m:
                self.err(f'the length {m} does not divide 384')
            n = 4 * TPQ // m if m else default
        d = n
        while self.i < len(self.s) and self.s[self.i] == '.':
            self.i += 1
            if d % 2:
                self.err('too short to dot')
            d //= 2
            n += d
        return n

    def length(self):
        n = self.one_len(self.len)
        while self.peek() == '^':
            self.i += 1
            n += self.one_len(self.len)
        return n

    def key(self):
        """a note's letter and signs, or None"""
        c = self.peek()
        if c not in SEMI or not c:
            return None
        self.i += 1
        k = SEMI[c]
        while self.i < len(self.s) and self.s[self.i] in '#+-=':
            k += {'#': 1, '+': 1, '-': -1, '=': 0}[self.s[self.i]]
            self.i += 1
        return self.check(k + 12 * (self.oct + 1) + self.tr)

    def check(self, k):
        if not LOW <= k <= HIGH:
            self.err(f'the note {k} is outside {LOW}-{HIGH}')
        return k

    def play(self, keys, n):
        slur = self.peek() == '&'
        if slur:
            self.i += 1
        on = n if slur else max(1, n * self.gate // 8)
        for k in keys:
            self.ev.append((self.t, 1, 'on', k))
            self.ev.append((self.t + on, 0, 'off', k))
        self.t += n

    def run(self, scale=None):
        """to the text's end (scale: a list, collecting a tuplet's notes)"""
        while True:
            c = self.peek()
            if not c:
                return
            k = self.key()
            if k is not None:
                self.play([k], self.length())
                continue
            self.i += 1
            if c in 'RP':
                self.t += self.length()
            elif c == 'N':
                k = self.check(self.num() + self.tr)
                n = self.len
                if self.peek() == ',':
                    self.i += 1
                    n = self.length()
                self.play([k], n)
            elif c == '(':
                o, keys = self.oct, []
                while self.peek() != ')':
                    if self.peek() in ('<', '>') and self.peek():
                        self.oct += 1 if self.peek() == '>' else -1
                        self.i += 1
                        continue
                    k = self.key()
                    if k is None:
                        self.err('a chord holds notes, < and > only')
                    keys.append(k)
                self.i += 1
                self.oct = o
                if not 1 <= len(keys) <= 3:
                    self.err('a chord has 1 to 3 notes (a SID has 3 voices)')
                self.play(keys, self.length())
            elif c == '{':
                keys = []
                while self.peek() != '}':
                    if self.peek() in ('<', '>') and self.peek():
                        self.oct += 1 if self.peek() == '>' else -1
                        self.i += 1
                    elif self.peek() == 'R':
                        self.i += 1
                        keys.append(None)
                    else:
                        k = self.key()
                        if k is None:
                            self.err('a tuplet holds notes, R, < and > only')
                        keys.append(k)
                self.i += 1
                n = self.length()
                if not keys:
                    self.err('an empty tuplet')
                t0 = self.t
                for j, k in enumerate(keys):
                    e = t0 + n * (j + 1) // len(keys)
                    if k is None:
                        self.t = e
                    else:
                        self.play([k], e - self.t)
            elif c == '[':
                self.loop()
            elif c == 'L':
                self.len = self.one_len(self.len)
            elif c == 'O':
                self.oct = self.num(lo=0, hi=7)
            elif c == '>':
                self.oct += 1
            elif c == '<':
                self.oct -= 1
            elif c == 'K':
                neg = self.i < len(self.s) and self.s[self.i] == '-'
                self.i += neg
                self.tr = self.num(hi=48) * (-1 if neg else 1)
            elif c == 'Q':
                self.gate = self.num(lo=1, hi=8)
            elif c == 'M':
                m = self.peek()
                if m not in ('N', 'L', 'S'):
                    self.err('MN, ML or MS')
                self.i += 1
                self.gate = {'N': 7, 'L': 8, 'S': 6}[m]
            elif c == 'T':
                n = self.num(lo=20, hi=300)
                if self.tempo not in (None, n) or self.t:
                    self.err('one tempo a phrase, before its first note')
                self.tempo = n
            elif c == '@':
                m = re.compile(r'"([^"]*)"').match(self.s, self.i)
                if not m:
                    self.err('@"NAME" chooses an instrument')
                if m.group(1).upper() not in self.insts:
                    self.err(f'no instrument "{m.group(1)}"')
                self.i = m.end()
                self.ev.append((self.t, 0.5, 'prog', self.insts.index(m.group(1).upper())))
            elif c == '|':
                self.bars += 1
                n = self.t - self.bar
                if n != self.time and not (self.bars == 1 and n < self.time):
                    self.err(f'the bar before this | is {n} ticks, not {self.time}')
                self.bar = self.t
            else:
                self.err(f'"{c}" is not known')

    def loop(self):
        depth, j, cut = 1, self.i, None
        while depth:
            if j >= len(self.s):
                self.err('[ without ]')
            if self.s[j] == '[':
                depth += 1
            elif self.s[j] == ']':
                depth -= 1
            elif self.s[j] == ':' and depth == 1:
                cut = j
            j += 1
        a, b = self.i, j - 1
        self.i = j
        n = self.num(2, 1, 99)
        after, s = self.i, self.s
        for p in range(n):
            self.s = s[:cut if p == n - 1 and cut is not None else b]
            if cut is not None:
                self.s = self.s[:cut] + ' ' + self.s[cut + 1:]
            self.i = a
            self.run()
        self.s, self.i = s, after


def stream(tr):
    """a track's events as MIDIPLAY's bytes; its last note on"""
    out, t, last = bytearray(), 0, None
    ev = sorted(tr.ev, key=lambda e: (e[0], e[1]))

    def wait(d, esc):
        """the bytes of a wait before a note (esc: before an escape)"""
        while d > 0xFFFF:
            out.extend((0xFE, 0xFF, 0xFF))
            d -= 0xFFFF
        if esc:
            if d:
                out.extend((0xFE, d & 255, d >> 8))
        elif d < 0xF0:
            out.append(d)
        elif d < 0xE00:
            out.extend((0xF0 + (d >> 8), d & 255))
        else:
            out.extend((0xFE, d & 255, d >> 8, 0))
    for at, _, kind, v in ev:
        wait(at - t, kind == 'prog')
        t = at
        if kind == 'prog':
            out.extend((0xFF, 0x10, v))
        else:
            out.append(v if kind == 'on' else 0x80 + v)
            if kind == 'on':
                last = v
    wait(tr.t - t, True)
    out.extend((0xFF, 0x15))
    return bytes(out), last


def compile_mml(lines, insts, time=4 * TPQ):
    """lines of MML -> (tempo, [each track's bytes], the last note, ticks)"""
    text = {}
    cur = 'A'
    for l in lines:
        m = re.match(r'\s*([A-D]):(.*)', l)
        if m:
            cur, l = m.group(1), m.group(2)
        text[cur] = text.get(cur, '') + ' ' + l
    tempo, out, last, ticks = None, [], None, 0
    for name in sorted(text):
        tr = Track(text[name], insts, time)
        try:
            tr.run()
            if tr.tempo and tempo not in (None, tr.tempo):
                tr.err('another tempo than the track before')
        except MMLError as e:
            raise MMLError((f'track {name}, ' if len(text) > 1 else '') + str(e))
        tempo = tempo or tr.tempo
        b, l = stream(tr)
        last = l if last is None else last
        ticks = max(ticks, tr.t)
        out.append(b)
    if last is None:
        raise MMLError('no notes')
    return tempo or 120, out, last, ticks


def onsets(lines, insts):
    """the ticks at which the first track's notes begin"""
    a = [re.sub(r'^\s*A:', '', l) for l in lines if not re.match(r'\s*[B-D]:', l)]
    tr = Track(' '.join(a), insts, 4 * TPQ)
    tr.run()
    return sorted({t for t, _, kind, _ in tr.ev if kind == 'on'})


if __name__ == '__main__':
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    try:
        tempo, tracks, last, ticks = compile_mml(sys.argv[1:], ['PLAIN'])
    except MMLError as e:
        sys.exit(f'mml: {e}')
    print(f'T{tempo}, {ticks} ticks, the last note {last}')
    for b in tracks:
        print(b.hex(' '))
