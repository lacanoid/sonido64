#!/usr/bin/env python3
"""The tests of the regular expression engine, common/regex.inc
(docs/REGEX.md): `make regextest`.

    regex_test.py [--vice] [-v]

Each case is a pattern and a text; what is expected comes from Python's
`re` (re.search, re.ASCII: the match's span and groups 1-9, or an error),
except for the differences decided on (DIFFER: why, and what we give).
The cases are written into build/regex_cases.inc, assembled with the
engine into tools/regex_test.s (cmds/cmds.cfg), and run in the 6502
simulator tools/sim6502.py (no VICE needed); --vice runs the same PRG in
x64sc through tools/vicetest.py and reads its results from memory.
Texts and patterns are ASCII here, PETSCII for the engine (a-z to
$41-$5A, A-Z to $C1-$DA).
"""
import os, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
BUILD = os.path.join(ROOT, 'build')
LIMIT = 30000

A25 = 'a' * 25 + 'c'
CASES = [
    # the empty pattern, the empty text
    ('', ''), ('', 'abc'), ('a', ''), ('.', ''), ('a*', ''), ('^$', ''),
    # literals, case, .
    ('abc', 'xabcx'), ('abd', 'abc'), ('Abc', 'abc'), ('Abc', 'xAbc'),
    ('a.c', 'abc'), ('a.c', 'a\nc'), ('...', 'ab'), ('a.b', 'a.b'),
    # anchors
    ('^abc', 'abc'), ('^abc', 'xabc'), ('abc$', 'xabc'), ('abc$', 'abcx'),
    ('^$', 'a'), ('$', 'abc'), ('^', 'abc'), ('^a|b', 'cb'), ('a$|b', 'ab'),
    # repeats
    ('a*', 'aaa'), ('a*', 'baaa'), ('ba*', 'baaa'), ('a+', 'baaa'),
    ('a+', 'bbb'), ('ab?c', 'ac'), ('ab?c', 'abc'), ('ab?c', 'abbc'),
    ('a*a', 'aaaa'), ('a*ab', 'aaab'), ('a+a+', 'aa'), ('x*', 'yyy'),
    # alternation, groups
    ('(a|ab)c', 'abc'), ('(a|ab)(c|bcd)', 'abcd'), ('a|b|c', 'xxc'),
    ('ab|cd', 'xcd'), ('a|ab', 'ab'), ('a(b|c)d', 'acd'), ('(a)(b)(c)', 'abc'),
    ('((a)(b))', 'ab'), ('(a(b(c)))', 'abc'), ('(a|b)*', 'abba'),
    ('(a|b)*c', 'ababc'), ('(ab)+', 'ababab'), ('(a+)+b', 'aaab'),
    ('(a*)*b', 'aab'), ('(a*)+b', 'b'), ('(a*)*', 'b'), ('(a|)+', 'aa'),
    ('()', 'x'), ('a||b', 'b'), ('(a)|b', 'b'), ('(x)?y', 'y'),
    ('(a)(b)(c)(d)(e)(f)(g)(h)(i)', 'abcdefghi'),
    # classes
    ('[abc]+', 'xxbcay'), ('[a-c]+', 'dabcd'), ('[^a-c]+', 'abcxyz'),
    ('[]a]+', 'a]a'), ('[a-]+', '-a-'), ('[-a]', '-'), ('[^]]', ']x'),
    ('[0-9]+', 'ab123c'), ('[a-z0-9]+', '..ab12..'), ('[A-Z]', 'abC'),
    ('[.]', 'a.'), ('[\\]]', 'a]'), ('[a\\-z]+', 'b-az'),
    # escapes
    (r'\d+', 'ab123'), (r'\D+', '123ab'), (r'\w+', '  foo_1 '),
    (r'\W+', 'ab, cd'), (r'\s+', 'a \t b'), (r'\S+', '  ab  '),
    (r'\.', 'a.b'), (r'\*', 'a*b'), (r'[\d.]+', 'x1.5y'), (r'[\w]+', '-ab-'),
    (r'\bfoo\b', 'a foo b'), (r'\bfoo\b', 'afoob'), (r'\Boo\B', 'foob'),
    (r'\b', ''), (r'\t', 'a\tb'), (r'\(\)', 'f()'),
    # counted repeats
    ('a{2}', 'aaa'), ('a{2,}', 'aaaaa'), ('a{2,3}', 'aaaaa'),
    ('a{,2}', 'aaa'), ('a{0}', 'aaa'), ('a{1,1}b', 'ab'), ('(ab){2}', 'ababab'),
    ('x{2,3}?', 'xxx'), ('a{', 'a{'), ('a{x}', 'a{x}'), ('a{2', 'a{2'),
    ('{', '{'), ('a{}', 'a{}'), ('a{,}', 'aaa'), ('(a|b){2,3}c', 'ababc'),
    (r'\d{4}-\d{2}', 'on 2026-12-14'), ('(a*){2}', 'aa'), ('(ab){0,2}x', 'ababx'),
    # lazy
    ('a*?', 'aaa'), ('a+?', 'aaa'), ('<.*?>', '<a><b>'), ('<.*>', '<a><b>'),
    ('a??b', 'ab'), ('(a+?)(a*)', 'aaa'), ('(a|b)*?c', 'abc'),
    # back references, (?: )
    (r'(a+)b\1', 'aabaa'), (r'(\w)\1', 'hello'), (r'(a)|\1', 'x'),
    (r'(a)?b\1', 'b'), ('(?:ab)+c', 'ababc'), ('(?:a|b)(c)', 'bc'),
    # errors
    ('(', ''), (')', ''), ('a)', ''), ('*a', ''), ('a**', ''), ('[abc', ''),
    ('[z-a]', ''), ('a\\', ''), ('(?:', ''), (r'\q', ''), (r'(a)\2', ''),
    ('a|*', ''), ('a{3,2}', ''), (r'(a\1)', ''), ('^*', ''), ('[', ''),
    ('((((((((a))))))))', 'a'),
    # too many steps
    ('(a*)*b', A25), ('(a|aa)+$', 'a' * 30 + 'b'),
]

# what we give where Python gives something else (or would take too long)
DIFFER = {
    ('(a*)*b', A25): ('steps', 'exponential: stopped by the step limit'),
    ('(a|aa)+$', 'a' * 30 + 'b'): ('stack', 'each pass keeps 4 entries: the stack (128) is full first'),
    ('((((((((a))))))))', 'a'): ('error', 'groups nest 7 deep at most (RX_DEPTH 8)'),
}

def pet(s):
    out = bytearray()
    for ch in s:
        c = ord(ch)
        if 0x61 <= c <= 0x7A:
            c -= 0x20
        elif 0x41 <= c <= 0x5A:
            c += 0x80
        out.append(c)
    return bytes(out)

def expected(pat, text):
    if (pat, text) in DIFFER:
        return DIFFER[(pat, text)][0]
    try:
        r = re.compile(pat, re.ASCII)
    except re.error:
        return 'error'
    m = r.search(text)
    if not m:
        return None
    spans = [m.span()] + [m.span(g) if g <= r.groups else (-1, -1) for g in range(1, 10)]
    return tuple((-1, -1) if s == (-1, -1) else s for s in spans)

def build():
    os.makedirs(BUILD, exist_ok=True)
    with open(os.path.join(BUILD, 'regex_cases.inc'), 'w') as f:
        for pat, text in CASES:
            p, t = pet(pat), pet(text)
            assert len(t) <= 254
            f.write('        .byte %d%s\n' % (len(p), ''.join(', $%02X' % b for b in p)))
            f.write('        .byte %d%s\n' % (len(t), ''.join(', $%02X' % b for b in t)))
            f.write('        .word %d\n' % LIMIT)
    o = os.path.join(BUILD, 'regex_test.o')
    prg = os.path.join(BUILD, 'regex_test.prg')
    lbl = os.path.join(BUILD, 'regex_test.lbl')
    subprocess.check_call(['ca65', '-g', '-I', os.path.join(ROOT, 'common'), '-I', BUILD,
                           '-o', o, '-l', os.path.join(BUILD, 'regex_test.lst'),
                           os.path.join(HERE, 'regex_test.s')])
    subprocess.check_call(['ld65', '-C', os.path.join(ROOT, 'cmds', 'cmds.cfg'),
                           '-m', os.path.join(BUILD, 'regex_test.map'),
                           '-Ln', lbl, '-o', prg, o])
    labels = {}
    for line in open(lbl):
        _, a, name = line.split()
        labels[name.lstrip('.')] = int(a, 16)
    return prg, lbl, labels

def run_sim(prg, labels):
    sys.path.insert(0, HERE)
    from sim6502 import CPU
    data = open(prg, 'rb').read()
    cpu = CPU()
    cpu.load(data[0] | data[1] << 8, data[2:])
    cpu.call(labels['start'])
    assert cpu.m[labels['done']] == 0xAA, 'the test program did not end'
    r = labels['results']
    return bytes(cpu.m[r:r + 24 * len(CASES)]), cpu.cycles

def run_vice(prg, lbl, labels):
    x64 = os.environ.get('X64') or next(
        (os.path.join(d, 'x64sc') for d in
         sorted(__import__('glob').glob('/Applications/vice-*/bin')) +
         ['/usr/local/bin'] if os.path.exists(os.path.join(d, 'x64sc'))), 'x64sc')
    n = 24 * len(CASES)
    out = subprocess.run([sys.executable, os.path.join(HERE, 'vicetest.py'), x64, prg, lbl,
                          'pal,nowait,-warp', 'wait 8; mem done 1; mem results %d' % n],
                         capture_output=True, text=True).stdout
    assert 'done aa' in out, 'the test program did not end in VICE'
    line = [l for l in out.splitlines() if l.startswith('results ')][0]
    vals = [int(b, 16) for b in line.split()[1:]]
    return bytes(vals[:n]), None

def decode(rec):
    st = rec[0]
    if st & 0x80:
        return 'error', rec
    if st & 0x40:
        return ('steps' if st & 0x3F == 13 else 'stack'), rec
    if st == 0:
        return None, rec
    s = rec[2:22]
    spans = tuple((-1, -1) if s[2*g] == 0xFF or s[2*g+1] == 0xFF else (s[2*g], s[2*g+1])
                  for g in range(10))
    return spans, rec

def main():
    vice = '--vice' in sys.argv
    verbose = '-v' in sys.argv
    prg, lbl, labels = build()
    res, ninstr = run_vice(prg, lbl, labels) if vice else run_sim(prg, labels)
    fails = 0
    maxsteps = 0
    for i, (pat, text) in enumerate(CASES):
        got, rec = decode(res[24*i:24*i + 24])
        exp = expected(pat, text)
        steps = rec[22] | rec[23] << 8
        if got not in ('error',):
            maxsteps = max(maxsteps, steps if got != 'steps' else 0)
        ok = got == exp
        if not ok:
            fails += 1
        if got == 'error' and exp == 'error' and verbose:
            try:
                re.compile(pat)
            except re.error as e:
                if e.pos != rec[1]:
                    print('     (the error at %d, Python says %s)' % (rec[1], e.pos))
        if verbose or not ok:
            print('%s %-24r %-30r got %s want %s  (steps %d)' % (
                'ok  ' if ok else 'FAIL', pat, text[:30], got, exp, steps))
    for (pat, text), (_, why) in DIFFER.items():
        print('decided: %r on %r: %s' % (pat, text[:30], why))
    print('regex: %d/%d cases pass%s; the most steps a case took: %d' % (
        len(CASES) - fails, len(CASES), ' (VICE)' if vice else '', maxsteps))
    sys.exit(1 if fails else 0)

if __name__ == '__main__':
    main()
