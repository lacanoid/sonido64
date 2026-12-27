#!/usr/bin/env python3
"""stack.py: a CARDS stack from its text, lessons/NAME.txt, to NAME.CRD
(docs/CARDS.md: the text's lines, the script actions, the file's form).

    python3 tools/stack.py lessons/pitch.txt build/pitch.crd
    python3 tools/stack.py --list lessons/pitch.txt     what is in it

The first mistake stops it, with the file and the line: a card, phrase,
instrument or group that is not there, a text longer than its place, two
things in one place, a button's key used twice, a question that cannot be
answered. The numbers here (OPS, items, flags, sizes) are cmds/cards.s's.
"""
import math
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mml import MMLError, compile_mml, onsets

LOAD = 0x7000                   # cards.s: STK
ROOM = 0x2700                   #  STK_END - STK
VERSION = 1
MAX_CARDS, MAX_BUTTONS = 42, 14
ROW0, ROW1 = 2, 22              # the rows a card may use
OPS = {n: i for i, n in enumerate(
    'END PLAY STOP WAIT GO SHOW HIDE SAY MARK KEY ASK HEAR ANSWER WANT RIGHT WRONG SET TAP SCALE HOLD SPEED RECORD MINE ECHO AB OPEN LIST READ ANY'.split())}
T_TEXT, T_BUTTON, T_PIANO, T_NOTE, T_CHORD, T_SHAPE, T_STAFF = 1, 2, 3, 4, 5, 6, 7
def shown(s):
    """how many cells a text takes: the fields as wide as they get"""
    wide = lambda m: '' if m[0] == '*' else '0' * (3 if ':' in m[0] else 14 if m[0].upper() == '{TOTAL}' else 2)
    return len(re.sub(r'\*|\{[\w:]+\}', wide, s))


MINE = dict(BACK=1, INVERT=2, STEP=3, SLOW=4, FAST=5)
FLAGS = dict(NAMES=0, KEYS=1, LIGHTS=2, SNAP=3, STEPS=4, INTERVAL=5, ARP=6, B=7)
# common/chordname.inc's types, in its order: the name, how many notes
CHORDS = [('', 3), ('m', 3), ('dim', 3), ('aug', 3), ('sus4', 3), ('sus2', 3), ('7', 4), ('maj7', 4), ('m7', 4),
          ('m7b5', 4), ('dim7', 4), ('6', 4), ('m6', 4), ('m(maj7)', 4), ('7', 3), ('add9', 4), ('7sus4', 4)]
# ... and their semitones from the root, for HOLD's bass
CHORD_AT = [(0, 4, 7), (0, 3, 7), (0, 3, 6), (0, 4, 8), (0, 5, 7), (0, 2, 7), (0, 4, 7, 10), (0, 4, 7, 11), (0, 3, 7, 10),
            (0, 3, 6, 10), (0, 3, 6, 9), (0, 4, 7, 9), (0, 3, 7, 9), (0, 3, 7, 11), (0, 4, 10), (0, 2, 4, 7), (0, 5, 7, 10)]
SCALES = dict(MAJOR=(0, 2, 4, 5, 7, 9, 11), MINOR=(0, 2, 3, 5, 7, 8, 10), PENTA=(0, 2, 4, 7, 9))
COLOURS = dict(PLAIN=0, CYAN=1, GREEN=2, YELLOW=3, GREY=4)
FKEYS = dict(F1=0x85, F5=0x87, F7=0x88, F2=0x89, F4=0x8A, F6=0x8B, F8=0x8C)
SEMI = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)
P_LOW, P_HIGH = 48, 76          # the piano's keys: C-3 to E-5


def fail(where, msg):
    sys.exit(f'{where[0]}:{where[1]}: {msg}')


def fchar(where, c):
    """a character in chars14_mac's code"""
    o = ord(c)
    if 0x20 <= o < 0x40:
        return o + 0x80
    if 0x41 <= o <= 0x5A:
        return o + 0x40
    if 0x61 <= o <= 0x7A:
        return o + 0x60
    fail(where, f'the character {c!r} is not in the font')


def fstr(where, s, room=255):
    if len(s) > room:
        fail(where, f'"{s}" is {len(s)} characters, {room} at most')
    return bytes(fchar(where, c) for c in s) + b'\0'


def note(where, s, any_oct=False):
    m = re.fullmatch(r'([A-G])(#?)(-?)(\d?)', s.upper())
    if not m or (m[2] and m[3]):
        fail(where, f'{s}: not a note (C-4, F#4{", F" if any_oct else ""})')
    k = SEMI[m[1]] + (1 if m[2] else 0)
    if not m[4]:
        if not any_oct:
            fail(where, f'{s}: which octave? ({s}{"" if m[2] else "-"}4)')
        return 0x80 + k % 12
    return k + 12 * (int(m[4]) + 1)


class Item:
    def __init__(self, where, kind, group):
        self.where, self.kind, self.group = where, kind, group
        self.lines = []


class Card:
    def __init__(self, where, name, title, back=None):
        self.where, self.name, self.title, self.back = where, name, title, back
        self.items, self.on, self.question = [], {}, False
        self.groups = {}


class Stack:
    def __init__(self, path):
        self.path, self.title, self.where = path, None, (path, 1)
        self.insts, self.inst_b = [], []
        self.waves = [(0, 0)]                   # (row 0: none)
        self.phr, self.tags = {}, []         # name -> (n, tag, where, lines, header)
        self.cards, self.backs = [], []
        self.used = set()
        self.read()
        self.phr_n = {n: i for i, n in enumerate(self.phr)}

    # --- the text's lines
    def read(self):
        cur = item = None
        phrase = None
        for n, line in enumerate(open(self.path, encoding='ascii'), 1):
            w = (self.path, n)
            line = line.rstrip()
            bare = line.strip()
            if not bare or bare.startswith(';'):
                continue
            if bare.startswith('|'):
                if not item or item.kind != T_TEXT:
                    fail(w, 'a | line without its TEXT')
                item.lines.append(bare[1:].strip())
                continue
            item = None
            word, _, rest = bare.partition(' ')
            word, rest = word.upper(), rest.strip()
            if line[0].isspace() and phrase and word not in ('TEXT', 'BUTTON', 'ON', 'QUESTION'):
                phrase[3].append(bare)
                continue
            phrase = None
            if word == 'STACK':
                self.title, self.where = rest, w
            elif word == 'INST':
                self.inst(w, rest)
            elif word == 'PHRASE':
                m = re.match(r'(\w+)(?:\s+=(\w+))?\s*(.*)', rest)
                if not m:
                    fail(w, 'PHRASE NAME [=TAG] notes')
                name, tag = m[1].upper(), (m[2] or '').upper()
                if name in self.phr:
                    fail(w, f'a phrase {name} already')
                if tag and tag not in self.tags:
                    self.tags.append(tag)
                phrase = self.phr[name] = (len(self.phr), tag, w, [m[3]] if m[3] else [])
            elif word == 'BACK':
                if not re.fullmatch(r'\w+', rest):
                    fail(w, 'BACK NAME')
                cur = Card(w, rest.upper(), '')
                self.backs.append(cur)
            elif word == 'CARD':
                m = re.fullmatch(r'(\w+)(?:\s+(\w+))?\s+"([^"]+)"', rest)
                if not m:
                    fail(w, 'CARD NAME [BACKGROUND] "Title"')
                if any(c.name == m[1].upper() for c in self.cards):
                    fail(w, f'a card {m[1].upper()} already')
                cur = Card(w, m[1].upper(), m[3], m[2] and m[2].upper())
                self.cards.append(cur)
            elif cur is None:
                fail(w, f'{word}: before the first CARD or BACK')
            elif word == 'QUESTION':
                cur.question = True
            elif word == 'ON':
                m = re.fullmatch(r'(OPEN|RIGHT|WRONG):\s*(.*)', rest, re.I)
                if not m:
                    fail(w, 'ON OPEN:, ON RIGHT: or ON WRONG:, then actions')
                if m[1].upper() in cur.on:
                    fail(w, f'ON {m[1].upper()} twice on this card')
                cur.on[m[1].upper()] = (w, m[2])
            else:
                item = self.item(w, cur, word, rest)
                cur.items.append(item)

    def inst(self, w, rest):
        name, _, fields = rest.partition(' ')
        b = [0x08, 0xA8, 0x10, 0, 0, 8, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0x82]
        for f in fields.upper().split():
            k, _, v = f.partition('=')
            try:
                if k in ('AD', 'SR', 'VIBRATO', 'FILTER', 'CUTOFF', 'RESTART'):
                    b[dict(AD=0, SR=1, VIBRATO=7, FILTER=12, CUTOFF=13, RESTART=15)[k]] = int(v, 16)
                elif k == 'WAVE':
                    b[2] = dict(TRI=0x10, SAW=0x20, PUL=0x40, NOI=0x80)[v]
                elif k == 'PULSE':
                    p = round(4096 * int(v[:-1]) / 100) if v.endswith('%') else int(v, 16)
                    b[4], b[5] = p & 255, p >> 8 & 15
                elif k == 'ARP':                # ARP=0,4,7 a frame each, or 0,4,7/2: two
                    v, _, each = v.partition('/')
                    b[3] = at = len(self.waves)
                    self.waves += [(0, int(x) & 255) for x in v.split(',') for _ in range(int(each or 1))]
                    self.waves.append((0xFF, at))
                    if len(self.waves) > 250:
                        raise ValueError
                elif k in ('P.SWEEP', 'V.DELAY', 'GLIDE', 'TRANSP', 'DETUNE', 'C.SWEEP'):
                    n = int(v)
                    if not -128 <= n <= 127:
                        raise ValueError
                    b[{'P.SWEEP': 6, 'V.DELAY': 8, 'GLIDE': 9, 'TRANSP': 10, 'DETUNE': 11, 'C.SWEEP': 14}[k]] = n & 255
                else:
                    fail(w, f'{k}: not an instrument\'s field')
            except (ValueError, KeyError):
                fail(w, f'{f}: not a value for {k}')
        if name.upper() in self.insts:
            fail(w, f'an instrument {name.upper()} already')
        self.insts.append(name.upper())
        self.inst_b.append(bytes(b))

    def item(self, w, card, word, rest):
        group = 0
        head, colon, acts = rest.partition(':') if word == 'BUTTON' else (rest, '', '')
        if word == 'BUTTON' and '"' in rest:        # (a : in the label is its)
            m = re.match(r'([^"]*"[^"]*"[^:]*):(.*)', rest)
            if not m:
                fail(w, 'BUTTON ROW COLUMN KEY "LABEL": actions')
            head, acts = m[1], m[2]
        m = re.search(r'\s+IN\s+(\w+)\s*$', head, re.I)
        if m:
            g = m[1].upper()
            if g not in card.groups:
                if len(card.groups) == 7:
                    fail(w, 'seven groups a card at most')
                card.groups[g] = len(card.groups) + 1
            group, head = card.groups[g], head[:m.start()]
        def nums(s, n):
            try:
                v = [int(x) for x in s.split()[:n]]
            except ValueError:
                v = []
            if len(v) != n:
                fail(w, f'{word}: {n} number{"s" * (n > 1)} first')
            return v, s.split()[n:]
        if word == 'TEXT':
            it = Item(w, T_TEXT, group)
            (it.row, it.col, it.width), more = nums(head, 3)
            it.colour = 0
            if more:
                if more[0].upper() not in COLOURS:
                    fail(w, f'{more[0]}: a colour is one of {" ".join(COLOURS)}')
                it.colour = COLOURS[more[0].upper()]
        elif word == 'BUTTON':
            it = Item(w, T_BUTTON, group)
            m = re.fullmatch(r'\s*(\d+)\s+(\d+)\s+(\w+)\s+"([^"]+)"(?:\s+LIT\s+(\w+))?\s*', head, re.I)
            if not m:
                fail(w, 'BUTTON ROW COLUMN KEY "LABEL" [LIT FLAG] [IN GROUP]: actions')
            it.row, it.col, it.key, it.label = int(m[1]), int(m[2]), m[3].upper(), m[4]
            it.lit = self.flag(w, m[5]) + 1 if m[5] else 0
            if it.key in FKEYS:
                it.code = FKEYS[it.key]
            elif re.fullmatch(r'[0-9A-Z]', it.key):
                it.code = ord(it.key)
            else:
                fail(w, f'the key {it.key}: a digit, a letter or F1 F2 F4 to F8 (F3 is the map)')
            it.width = 3 + len(it.key) + len(it.label)
            it.acts = acts
        elif word in ('PIANO', 'NOTE', 'CHORD', 'SHAPE', 'STAFF'):
            it = Item(w, dict(PIANO=T_PIANO, NOTE=T_NOTE, CHORD=T_CHORD, SHAPE=T_SHAPE, STAFF=T_STAFF)[word], group)
            (it.row,), _ = nums(head, 1)
            it.col, it.width = dict(PIANO=(2, 35), STAFF=(34, 5)).get(word, (0, 40))
            if group:
                fail(w, f'{word}: always shown (no IN)')
        else:
            fail(w, f'{word}: not a line of a stack')
        return it

    def flag(self, w, name):
        if name.upper() not in FLAGS:
            fail(w, f'{name}: not one of {" ".join(FLAGS)}')
        return FLAGS[name.upper()]

    # --- scripts
    def phrase(self, w, name):
        name = name.upper()
        if name not in self.phr:
            fail(w, f'no phrase {name}')
        self.used.add(name)
        return self.phr_n[name]

    def script(self, w, text, card):
        """actions -> bytes; [(op, args)] too"""
        out, did = bytearray(), []
        parts = [p.strip() for p in re.findall(r'(?:"[^"]*"|[^;"])+', text) if p.strip()]
        if not parts:
            fail(w, 'no actions')
        for k, p in enumerate(parts):
            word, _, rest = p.partition(' ')
            word, a = word.upper(), rest.split()
            did.append((word, a))
            if word == 'END' or word not in OPS:
                fail(w, f'{word}: not an action ({" ".join(list(OPS)[1:])})')
            def need(lo, hi=None):
                if not lo <= len(a) <= (lo if hi is None else hi):
                    fail(w, f'{p}: {word} takes {lo if hi is None else f"{lo} to {hi}"} words')
            out.append(OPS[word])
            if word == 'PLAY':
                need(1)
                out.append(self.phrase(w, a[0]))
            elif word == 'AB':
                need(2)
                two = [self.phrase(w, x) for x in a]
                try:
                    one, other = [compile_mml(self.phr[x.upper()][3], self.insts) for x in a]
                except MMLError as e:
                    fail(w, f'{p}: {e}')
                if (one[0], one[3]) != (other[0], other[3]):
                    fail(w, f'{p}: T{one[0]}, {one[3]} ticks and T{other[0]}, {other[3]} ticks: not the same')
                if 'WAIT' in [x.upper() for x in parts[k + 1:]]:
                    fail(w, f'{p}: goes on for ever, no WAIT for its end')
                out += bytes(two) + one[3].to_bytes(2, 'little')
            elif word == 'OPEN':
                need(1)
                if not re.fullmatch(r'[A-Z0-9]{1,12}', a[0].upper()):
                    fail(w, f'{p}: the name of a stack, 12 letters at most, no .CRD')
                out += a[0].upper().encode() + b'\0'
            elif word in ('STOP', 'HEAR', 'RIGHT', 'WRONG', 'RECORD', 'LIST'):
                need(0)
            elif word == 'WAIT':
                need(0, 1)
                n = 0
                if a:
                    try:
                        n = round(float(a[0]) * 10)
                    except ValueError:
                        fail(w, f'WAIT {a[0]}: seconds, 0.1 to 5')
                    if not 1 <= n <= 50:
                        fail(w, f'WAIT {a[0]}: seconds, 0.1 to 5')
                out.append(n)
            elif word == 'GO':
                need(1)
                n = {'NEXT': 0xFF, 'BACK': 0xFE, 'FIRST': 0}.get(a[0].upper())
                if n is None:
                    names = [c.name for c in self.cards]
                    if a[0].upper() not in names:
                        fail(w, f'no card {a[0].upper()}')
                    n = names.index(a[0].upper())
                out.append(n)
            elif word in ('SHOW', 'HIDE'):
                need(1)
                if a[0].upper() not in card.groups:
                    fail(w, f'nothing on this card is IN {a[0].upper()}')
                out.append(1 << card.groups[a[0].upper()])
            elif word == 'SAY':
                m = re.fullmatch(r'"([^"]*)"', rest)
                if not m:
                    fail(w, 'SAY "TEXT"')
                out += fstr(w, m[1], 38)
            elif word == 'MARK':
                keys = [note(w, x) for x in a]
                for x, v in zip(a, keys):
                    if not P_LOW <= v <= P_HIGH:
                        fail(w, f'MARK {x}: the piano goes from C-3 to E-5')
                out += bytes([len(keys)] + keys)
            elif word == 'KEY':
                need(1)
                if a[0].upper() == 'ANY':
                    out.append(0x80)
                elif re.fullmatch(r'[+-]?\d+', a[0]) and -12 <= int(a[0]) <= 12:
                    out.append(int(a[0]) & 255)
                else:
                    fail(w, 'KEY ANY, or semitones, -12 to +12')
            elif word == 'ASK':
                if not 1 <= len(a) <= 16:
                    fail(w, 'ASK 1 to 16 phrases')
                out += bytes([len(a)] + [self.phrase(w, x) for x in a])
            elif word == 'ANSWER':
                need(1)
                if a[0].upper() not in self.tags:
                    fail(w, f'no phrase is ={a[0].upper()}')
                out.append(self.tags.index(a[0].upper()) + 1)
            elif word == 'WANT':
                need(1)
                if re.fullmatch(r'[+-]\d+', a[0]):      # so far from the last note asked
                    if abs(int(a[0])) > 12:
                        fail(w, f'WANT {a[0]}: 12 semitones at most')
                    out.append(0xCC + int(a[0]))
                    continue
                out.append(0xFF if a[0].upper() == 'HEARD' else note(w, a[0], True))
                if a[0].upper() != 'HEARD' and out[-1] < 0x80 and not P_LOW <= out[-1] <= P_HIGH:
                    fail(w, f'WANT {a[0]}: the piano goes from C-3 to E-5')
            elif word == 'READ':
                need(2, 3)
                low, high = note(w, a[0]), note(w, a[1])
                if a[2:] and a[2].upper() != 'SHARPS':
                    fail(w, 'READ LOWEST HIGHEST [SHARPS]')
                if not P_LOW <= low <= high <= P_HIGH:
                    fail(w, f'{p}: from low to high, C-3 to E-5')
                if high - low < 4:
                    fail(w, f'{p}: at least from C to E')
                out += bytes([low, high - low + 1, len(a) - 2])
            elif word == 'ANY':
                need(2, 12)
                names = [c.name for c in self.cards]
                for x in a:
                    if x.upper() not in names:
                        fail(w, f'no card {x.upper()}')
                out += bytes([len(a)] + [names.index(x.upper()) for x in a])
            elif word == 'TAP':
                need(1)
                self.phrase(w, a[0])
                on = onsets(self.phr[a[0].upper()][3], self.insts)
                d = [y - x for x, y in zip(on, on[1:])]
                if not 1 <= len(d) <= 8:
                    fail(w, f'TAP {a[0]}: {len(on)} notes, 2 to 9')
                u = [x // math.gcd(*d) for x in d]
                if sum(u) > 32:
                    fail(w, f'TAP {a[0]}: {sum(u)} units long, 32 at most')
                out += bytes([len(u), sum(u)] + u)
            elif word == 'MINE':
                need(0, 2)
                how = MINE.get(a[0].upper()) if a else 0
                if how is None or (len(a) == 2) != (how == 3) or how == 3 and not re.fullmatch(r'[+-]?\d', a[1]):
                    fail(w, f'{p}: MINE, or MINE with one of {" ".join(MINE)} (STEP: -9 to 9)')
                out += bytes([how, int(a[1]) & 255 if how == 3 else 0])
            elif word == 'ECHO':
                if not 1 <= len(a) <= 8:
                    fail(w, 'ECHO 1 to 8 notes')
                keys = [note(w, x) for x in a]
                if not all(P_LOW <= v <= P_HIGH for v in keys):
                    fail(w, f'{p}: the piano goes from C-3 to E-5')
                out += bytes([len(keys)] + keys)
            elif word == 'SPEED':
                need(1)
                if not a[0].isdigit() or not 1 <= int(a[0]) <= 60:
                    fail(w, f'SPEED {a[0]}: frames a note, 1 to 60')
                out.append(int(a[0]))
            elif word == 'SCALE':
                need(0, 2)
                if not a:
                    out += bytes(3)
                elif len(a) != 2 or a[1].upper() not in SCALES:
                    fail(w, f'SCALE NOTE {" or ".join(SCALES)}, or SCALE alone: none')
                else:
                    root = note(w, a[0], True)
                    if root < 0x80:
                        fail(w, f'SCALE {a[0]}: a note without its octave')
                    m = sum(1 << x for x in SCALES[a[1].upper()])
                    out += bytes([root & 0x7F, m & 255, m >> 8])
            elif word == 'HOLD':
                need(1)
                m = re.fullmatch(r'([A-G]#?)([^/]*)(?:/([A-G]#?))?', a[0])
                t = [i for i, (n, _) in enumerate(CHORDS) if m and n == m[2]]
                if not t:
                    fail(w, f'HOLD {a[0]}: a note, then one of {" ".join(n for n, _ in CHORDS[1:14])}, or nothing: major')
                root, bass = note(w, m[1], True) & 0x7F, 0
                if m[3]:                    # C/E: E the lowest, + 1 in bits 4-7
                    low = note(w, m[3], True) & 0x7F
                    held = {(root + s) % 12 for s in CHORD_AT[t[0]]}
                    # as chordname.inc finds it: the bass first as the root
                    seen = [((low + r) % 12, i) for r in range(12) for i, s in enumerate(CHORD_AT)
                            if {(low + r + x) % 12 for x in s} == held]
                    if low not in held or seen[0] != (root, t[0]):
                        fail(w, f'HOLD {a[0]}: CARDS never names it so')
                    bass = low + 1
                out += bytes([root, t[0], CHORDS[t[0]][1] | bass << 4])
            elif word == 'SET':
                need(2)
                v = a[1].upper()
                if v not in ('OFF', 'ON', 'FLIP'):
                    fail(w, 'SET FLAG ON, OFF or FLIP')
                out += bytes([self.flag(w, a[0]), ('OFF', 'ON', 'FLIP').index(v)])
            if word in ('GO', 'RIGHT', 'WRONG', 'ANSWER', 'OPEN', 'LIST', 'ANY') and k + 1 < len(parts):
                fail(w, f'{word} ends a script: nothing after it')
        out.append(0)
        return bytes(out), did

    # --- the text's words
    def wrap(self, it):
        """the | lines as rows of codes, words kept whole"""
        rows, par = [], []
        def flush():
            nonlocal par
            row, wid = [], 0
            for word in par:
                n = shown(word)
                if n > it.width:
                    fail(it.where, f'"{word}" is wider than {it.width}')
                if row and wid + 1 + n > it.width:
                    rows.append(' '.join(row))
                    row, wid = [], 0
                wid += n + (1 if row else 0)
                row.append(word)
            if row:
                rows.append(' '.join(row))
            par = []
        for l in it.lines:
            if not l:
                flush()
                rows.append('')
                continue
            brk = l.endswith('\\')
            par += l.rstrip('\\').split()
            if brk:
                flush()
        flush()
        if not rows:
            fail(it.where, 'TEXT without | lines')
        return rows

    def encode(self, it, rows):
        out = bytearray()
        for i, r in enumerate(rows):
            if i:
                out.append(1)
            j = 0
            while j < len(r):
                if r[j] == '*':
                    out.append(2)
                elif r[j] == '{':
                    e = r.find('}', j)
                    f, _, name = r[j + 1:e].upper().partition(':')
                    v = {'RIGHT': 3, 'QUESTIONS': 4, 'STARS': 5, 'TOTAL': 6}.get(f)
                    if e < 0 or not v or bool(name) != (v == 5):
                        fail(it.where, '{RIGHT}, {QUESTIONS}, {STARS:NAME} or {TOTAL}')
                    out.append(v)
                    if name:
                        out += name[:12].encode() + b'\5'
                    j = e
                else:
                    out.append(fchar(it.where, r[j]))
                j += 1
        if out.count(2) % 2:
            fail(it.where, 'a * without its second')
        return bytes(out)

    # --- a card's items; `cells`: what is where, to find two in one place
    def items(self, card, scripts, cells):
        out = bytearray()

        def claim(it, r, c, n):
            if not ROW0 <= r <= ROW1:
                fail(it.where, f'row {r}: a card has rows {ROW0} to {ROW1}')
            if c < 0 or c + n > 40:
                fail(it.where, f'columns {c} to {c + n - 1}: the screen has 0 to 39')
            for x in range(c, c + n):
                for g, o in cells.setdefault((r, x), []):
                    if g == it.group or not g or not it.group:
                        if o is not it:
                            fail(it.where, f'over what line {o.where[1]} puts at row {r}, column {x}')
                cells[(r, x)].append((it.group, it))

        def add(kind, it, data):
            if len(data) + 3 > 255:
                fail(it.where, 'too long')
            out.extend(bytes([kind, len(data) + 3, 1 << it.group]) + data)
        for it in card.items:
            if it.kind == T_TEXT:
                rows = self.wrap(it)
                for i, r in enumerate(rows):
                    n = shown(r)
                    if n:
                        claim(it, it.row + i, it.col, n)
                at = 0                          # (pieces of 240 bytes at most)
                while at < len(rows):
                    n = 1
                    while at + n < len(rows) and len(self.encode_part(it, rows, at, n + 1)) < 240:
                        n += 1
                    if any(rows[at:at + n]):
                        add(T_TEXT, it, bytes([it.row + at, it.col, it.colour])
                            + self.encode_part(it, rows, at, n) + b'\0')
                    at += n
            elif it.kind == T_BUTTON:
                claim(it, it.row, it.col, it.width)
                s, _ = scripts(it.where, it.acts)
                add(T_BUTTON, it, bytes([it.row, it.col, it.code, it.lit]) + s
                    + bytes([len(it.key)]) + fstr(it.where, it.key + it.label))
            elif it.kind == T_PIANO:
                for r in range(7):
                    claim(it, it.row + r, it.col, it.width)
                add(T_PIANO, it, bytes([it.row]))
            elif it.kind in (T_SHAPE, T_STAFF):
                for r in range(8):
                    claim(it, it.row + r, it.col, it.width)
                add(it.kind, it, bytes([it.row]))
            elif it.kind == T_CHORD:
                claim(it, it.row, it.col, it.width)
                add(T_CHORD, it, bytes([it.row]))
            else:
                claim(it, it.row, it.col, it.width)
                claim(it, it.row + 1, it.col, it.width)
                add(T_NOTE, it, bytes([it.row]))
        return bytes(out) + b'\0'

    def encode_part(self, it, rows, at, n):
        for r in rows:
            if r.count('*') % 2:
                fail(it.where, f'a *...* goes over a line\'s end: "{r}"')
        return self.encode(it, rows[at:at + n])

    # --- the file
    def build(self):
        w = self.where
        if not self.title:
            fail(w, 'STACK and its name first')
        if not self.cards:
            fail(w, 'no cards')
        if len(self.cards) > MAX_CARDS:
            fail(self.cards[MAX_CARDS].where, f'{MAX_CARDS} cards a stack at most')
        if not self.insts:
            fail(w, 'no INST: the first is the piano\'s')
        body = bytearray(32)
        pos = lambda: len(body)
        word = lambda v: bytes((v & 255, v >> 8))
        tab = {}
        for name, n in (('cards', len(self.cards)), ('backs', len(self.backs)), ('phr', len(self.phr))):
            tab[name] = pos()
            body.extend(bytes(2 * n))
        ins = pos()
        for b in self.inst_b:
            body.extend(b)
        wav = pos()
        if len(self.waves) > 1:
            body.extend(bytes(x for r in self.waves for x in r))
        title = pos()
        body.extend(fstr(w, self.title, 16))
        seen = {}

        def scripts_of(card):
            def scripts(where, text):
                b, did = self.script(where, text, card)
                card.did.append((where, did))
                if b not in seen:
                    seen[b] = pos()
                    body.extend(b)
                return word(seen[b]), did
            return scripts
        # the backgrounds, then the cards
        backs = {b.name: b for b in self.backs}
        size = {}
        for kind, cards in (('backs', self.backs), ('cards', self.cards)):
            for i, c in enumerate(cards):
                c.did = []
                c.cells = {}
                bk = None
                if c.back:
                    if c.back not in backs:
                        fail(c.where, f'no background {c.back}')
                    bk = backs[c.back]
                    c.cells = {k: list(v) for k, v in bk.cells.items()}
                sc = scripts_of(c)
                on = b''.join(sc(*c.on[k])[0] if k in c.on else b'\0\0' for k in ('OPEN', 'RIGHT', 'WRONG'))
                its = self.items(c, sc, c.cells)
                btn = [x for x in c.items + (bk.items if bk else []) if x.kind == T_BUTTON]
                if len(btn) > MAX_BUTTONS:
                    fail(c.where, f'{len(btn)} buttons: {MAX_BUTTONS} a card at most')
                for x in btn:
                    for y in btn:
                        if x is not y and x.key == y.key and (x.group == y.group or not x.group * y.group):
                            fail(x.where, f'the key {x.key} twice on the card {c.name}')
                piano = any(x.kind == T_PIANO for x in c.items + (bk.items if bk else []))
                for x in btn:
                    if piano and re.fullmatch('[A-Z]', x.key):
                        fail(x.where, f'the key {x.key} plays the piano on this card: a digit or F1 to F8')
                words = [(wh, a) for wh, did in c.did for a in did]
                for wh, (op, a) in words:
                    if op in ('WANT', 'MARK', 'HOLD', 'ECHO', 'RECORD', 'READ') and not piano:
                        fail(wh, f'{op}: no PIANO on this card')
                self.check_question(c, words)
                for x in btn:               # (docs/GUI.md: room between things)
                    near = [o.where[1] for r in (x.row - 1, x.row + 1) for k in range(x.col, x.col + x.width)
                            for g, o in c.cells.get((r, k), []) if o is not x and (g == x.group or not g * x.group)]
                    if near:
                        print(f'{x.where[0]}:{x.where[1]}: warning: no row between this button and line {near[0]}', file=sys.stderr)
                at = pos()
                body[tab[kind] + 2 * i:tab[kind] + 2 * i + 2] = word(at)
                b = 0
                if bk:
                    b = 1 + self.backs.index(bk)
                body.extend(bytes([b, 1 if c.question else 0]) + on + fstr(c.where, c.title, 30) + its)
                size[c.name] = pos() - at
        for name, (n, tag, wh, lines) in self.phr.items():
            try:
                tempo, tracks, last, ticks = compile_mml(lines, self.insts)
            except MMLError as e:
                fail(wh, f'phrase {name}: {e}')
            if name not in self.used:
                print(f'{wh[0]}:{wh[1]}: warning: the phrase {name} is not used', file=sys.stderr)
            at = pos()
            body[tab['phr'] + 2 * n:tab['phr'] + 2 * n + 2] = word(at)
            inc = [round(tempo * 96 / 60 / fps * 256) for fps in (985248 / 312 / 63, 1022727 / 263 / 65)]
            body.extend(bytes([self.tags.index(tag) + 1 if tag else 0, 0, last, len(tracks)])
                        + word(inc[0]) + word(inc[1]))
            o = pos() + 2 * len(tracks)
            for t in tracks:
                body.extend(word(o))
                o += len(t)
            for t in tracks:
                body.extend(t)
        if len(body) > ROOM:
            fail(w, f'{len(body)} bytes: {ROOM} at most')
        body[0:4] = b'CRD' + bytes([VERSION])
        body[4:6] = word(len(body))
        body[6:12] = bytes([len(self.cards), len(self.backs), len(self.phr), len(self.insts),
                            len(self.waves) if len(self.waves) > 1 else 0,
                            sum(c.question for c in self.cards)])
        for i, v in enumerate((tab['cards'], tab['backs'], tab['phr'], ins, wav, title)):
            body[12 + 2 * i:14 + 2 * i] = word(v)
        self.sizes = size
        return bytes(body)

    def check_question(self, c, words):
        ops = {op for _, (op, _) in words}
        asked = {x.upper() for _, (op, a) in words if op == 'ASK' for x in a}
        for wh, (op, a) in words:
            if op == 'ASK' and 'ANSWER' in ops:
                for x in a:
                    if not self.phr[x.upper()][1]:
                        fail(wh, f'the phrase {x.upper()} has no =TAG to answer')
        if 'ANSWER' in ops:
            if not asked:
                fail(c.where, f'{c.name}: ANSWER without an ASK')
            can = {a[0].upper() for _, (op, a) in words if op == 'ANSWER'}
            for x in sorted(asked):
                if self.phr[x][1] not in can:
                    fail(c.where, f'{c.name}: {x} is ={self.phr[x][1]}, and no button answers that')
        far = {0 if a[0].upper() == 'HEARD' else int(a[0]) for _, (op, a) in words
               if op == 'WANT' and (a[0].upper() == 'HEARD' or a[0][0] in '+-')}
        if far and not asked:
            fail(c.where, f'{c.name}: WANT {"HEARD" if 0 in far else "+-n"} without an ASK')
        for n in far:
            low, high = (5, 6) if any(op == 'KEY' for _, (op, _) in words) else (0, 0)
            for x in sorted(asked):         # (KEY ANY: 5 down to 6 up)
                last = compile_mml(self.phr[x][3], self.insts)[2]
                if not P_LOW + low <= last + n <= P_HIGH - high:
                    fail(c.where, f'{c.name}: {x} may end outside the piano, C-3 to E-5')
        if c.question and not ops & {'RIGHT', 'ANSWER', 'WANT', 'TAP', 'HOLD', 'ECHO', 'READ'}:
            fail(c.where, f'{c.name}: a QUESTION with no right answer (RIGHT, ANSWER, WANT, TAP, HOLD, ECHO or READ)')


def main():
    a = sys.argv[1:]
    show = a[:1] == ['--list']
    a = a[show:]
    if len(a) != (1 if show else 2):
        sys.exit(__doc__)
    try:
        s = Stack(a[0])
        b = s.build()
    except (OSError, UnicodeDecodeError) as e:
        sys.exit(f'{a[0]}: {e}')
    if show:
        print(f'{s.title}: {len(b)} bytes, {len(s.cards)} cards, {len(s.phr)} phrases')
        for i, c in enumerate(s.cards):
            print(f'{i + 1:3} {c.name:12} {s.sizes[c.name]:4} {"? " if c.question else "  "}{c.title}')
    else:
        with open(a[1], 'wb') as f:
            f.write(bytes((LOAD & 255, LOAD >> 8)) + b)


if __name__ == '__main__':
    main()
