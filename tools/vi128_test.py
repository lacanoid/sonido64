#!/usr/bin/env python3
"""VI128's patterns against Python's re, in the 6502 simulator (sim6502.py):
the matcher at every place of random lines, /, and :s with random patterns
and new texts.

    vi128_test.py PRG LABELS LEVEL [CASES]     LEVEL: VI128_SEARCH, 0 1 2
"""
import os, random, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sim6502 import CPU

prg, lbl, level = sys.argv[1], sys.argv[2], int(sys.argv[3])
cases = int(sys.argv[4]) if len(sys.argv) > 4 else 400
L = {}
for line in open(lbl):
    f = line.split()
    L[f[2][1:]] = int(f[1], 16)
data = open(prg, 'rb').read()
cpu = CPU(); m = cpu.m
cpu.load(data[0] | data[1] << 8, data[2:])

def pet(s):     # ASCII to PETSCII: a $41, A $C1
    return bytes(ord(c) - 32 if 'a' <= c <= 'z' else ord(c) + 128 if 'A' <= c <= 'Z' else ord(c) for c in s)
def asc(b):
    return ''.join(chr(c + 32) if 0x41 <= c <= 0x5A else chr(c - 128) if 0xC1 <= c <= 0xDA else '\n' if c == 13 else chr(c) for c in b)
def w16(n, v): m[L[n]] = v & 255; m[L[n] + 1] = v >> 8
def r16(n): return m[L[n]] | m[L[n] + 1] << 8
def put(n, b):
    for i, c in enumerate(b): m[L[n] + i] = c

def text(lines, ic, cur=0):
    cpu.call(L['clear_vars']); cpu.call(L['text_new'])
    b = pet('\n'.join(lines) + '\n').replace(b'\n', b'\r')
    put('tbeg', b)
    w16('tend', L['tbeg'] + len(b)); w16('nlines', len(lines))
    cpu.call(L['gap_none']); cpu.call(L['top_of_text'])
    w16('cp', L['tbeg'] + cur); cpu.call(L['locate'])
    m[L['ic']] = 0x80 if ic else 0

def topy(p):    # vi's pattern as Python's
    if level == 2: return p
    if level == 0: return re.escape(p)
    out, i = '', 0
    if p[0] == '^': out, i = '^', 1
    while i < len(p):
        c = p[i]
        if c == '$' and i == len(p) - 1: out += r'\Z'; break
        k = p.find(']', i + (3 if p[i + 1:i + 2] == '^' else 2)) if c == '[' else -1
        if c == '\\' and i + 1 < len(p): a, i = re.escape(p[i + 1]), i + 2
        elif k > 0:
            a, i = p[i:k + 1].replace('\\', r'\\'), k + 1
            a = '[' + ('^' if a[1] == '^' else '') + a[2 if a[1] == '^' else 1:-1].replace('[', r'\[').replace(']', r'\]') + ']'
        else: a, i = '.' if c == '.' else re.escape(c), i + 1
        if i < len(p) and p[i] == '*': a += '*'; i += 1
        out += a
    return out

def subst(rx, line, new, every):    # vi's s: nothing right after a match: no
    out, pos, end, n = '', 0, -1, 0
    while True:
        g = rx.match(line, pos) if every or not n else None
        if g and (g.end() > pos or pos != end):
            n += 1
            i = 0
            while i < len(new):
                c = new[i]
                if c == '&': out += g[0]
                elif c == '\\' and level:
                    i += 1
                    if i < len(new):
                        out += (g[int(new[i])] or '') if level == 2 and new[i].isdigit() and int(new[i]) <= rx.groups else '' if level == 2 and new[i].isdigit() else new[i]
                else: out += c
                i += 1
            pos = end = g.end()
            if g.end() > g.start(): continue
        if pos >= len(line): return out, n
        out += line[pos]; pos += 1

R = random.Random(64)
ATOMS = {0: list('abcABC .*$') , 1: ['a', 'b', 'c', 'A', 'B', '.', '[ab]', '[^a]', '[a-c]', '[b-]', '[]a]', '\\.', '\\*', ' ', '-', '*', '$', '['],
         2: ['a', 'b', 'c', 'A', '.', '[ab]', '[^a]', '[a-c]', r'\.', ' ', r'\w', r'\W', r'\d', '(a)', '(ab|b)', '(?:b|c)', '(a.)', r'\b']}[level]
REPS = {0: [''], 1: ['', '', '', '*'], 2: ['', '', '', '*', '+', '?', '*?', '{2}']}[level]
def pattern():
    p = ''.join(R.choice(ATOMS) + R.choice(REPS) for _ in range(R.randint(1, 5)))
    if level and R.random() < .15: p = '^' + p
    if level and R.random() < .15: p += '$'
    return p
def line(): return ''.join(R.choice('aaabbbcABC .-*$[]1') for _ in range(R.choice([0, 1, 3, 8, 14, 20])))

bad = done = skipped = 0
def fail(*a):
    global bad
    bad += 1
    if bad <= 12: print('WRONG', *a)

for _ in range(cases):
    p, ic = pattern(), R.random() < .4
    if level == 2 and re.search(r'\\b[*+?{]', p): continue
    try: rx = re.compile(topy(p).lower() if ic and level < 2 else topy(p), (re.I if ic else 0) | re.A)
    except re.error: continue
    lines = [line() for _ in range(5)]
    T = '\n'.join(lines) + '\n'
    text(lines, ic); put('spat', pet(p)); m[L['slen']] = len(p)
    w16('msgp', 0)
    cpu.call(L['m_prep'])
    if cpu.c: skipped += 1; continue
    done += 1
    hits, at = [], 0                    # every place
    for l in lines:
        for i in range(len(l) + 1):
            w16('p', L['tbeg'] + at + i); cpu.call(L['m_at'])
            g = rx.match(l, i)
            got = None if cpu.c else m[L['m_len']]
            if got != (g and g.end() - i): fail('at', repr(p), repr(l), i, 'ic' * ic, got, g and g.end() - i)
            if g: hits.append(at + max(0, min(i, len(l) - 1)))
        at += len(l) + 1
    cur = R.choice([i for i, c in enumerate(T) if c != '\n' or i == 0 or T[i - 1] == '\n'])
    for back in (0, 1):                 # /, ?
        text(lines, ic, cur); m[L['sd_cur']] = back; m[L['slen']] = len(p)
        cpu.call(L['do_search'])
        want = cur if not hits else ([h for h in hits if h < cur] or hits)[-1] if back else ([h for h in hits if h > cur] or hits)[0]
        got = r16('cp') - L['tbeg']
        if got != want: fail('?' if back else '/', repr(p), repr(T), 'from', cur, 'got', got, 'not', want)
    new = ''.join(R.choice(['x', 'Y', '&', '-', '\\&', '\\n', '\\1', '/']) for _ in range(R.randint(0, 4)))
    every = R.random() < .6
    if level == 0: new = new.replace('\\', '').replace('/', '')
    if '/' in p: continue
    text(lines, ic)
    a, b = sorted((R.randint(1, 5), R.randint(1, 5)))
    cmd = f'/{p}/{new.replace("/", chr(92) + "/")}/{"g" * every}'
    if '\\\\/' in cmd or p.endswith('\\'): continue
    put('lbuf', pet(cmd) + b'\0'); m[L['exarg']] = 0
    w16('ra', a - 1); w16('rb', b - 1)
    cpu.call(L['ex_s'])
    out, n = [], 0
    for i, l in enumerate(lines, 1):
        if a <= i <= b: l, k = subst(rx, l, new, every); n += k
        out.append(l)
    got = asc(bytes(m[L['tbeg']:r16('tend')]))
    if got != '\n'.join(out) + '\n': fail('s', cmd, 'ic' * ic, a, b, repr(T), repr(got), repr('\n'.join(out) + '\n'))

for p, new, l, want in [('a', 'b', 'aXa', 'bXb')] + ([('b*', 'X', 'abc', 'XaXcX'), ('^', '> ', 'ab', '> ab'), ('$', ';', 'ab', 'ab;'),
        ('x*', '-', 'abc', '-a-b-c-'), ('a.*b', '<&>', 'xaabbc', 'x<aabb>c'), (r'\/', '|', 'a/b/c', 'a|b|c')] if level else []) + (
        [(r'(\w+)-(\w+)', r'\2-\1', 'one-two', 'two-one')] if level == 2 else []):
    text([l], 0); put('lbuf', pet(f'/{p}/{new}/g') + b'\0'); m[L['exarg']] = 0; w16('ra', 0); w16('rb', 0)
    cpu.call(L['ex_s']); got = asc(bytes(m[L['tbeg']:r16('tend')]))[:-1]
    if got != want: fail(p, new, l, got, want)
print(f'VI128_SEARCH={level}: {done} patterns, {skipped} not taken, {bad} wrong')
sys.exit(bad > 0)
