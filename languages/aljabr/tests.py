#!/usr/bin/env python3
"""RUN64 ALJABR64 in the simulator (../sim.py): lines typed at the >
prompt and what is printed back; the numbers checked against Python's
fractions (random sums, products, quotients and powers, factorials);
errors with their columns; :=, f(x) := ..., % and %n; the GC under load;
the demos.
python3 tests.py [-v]"""
import sys, os, random, math
from fractions import Fraction as F
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
from sim import C64, sys_address

PRG = os.path.join(D, 'aljabr.r64')


def topet(s):
    """ASCII as typed with the lowercase character set"""
    return ''.join(chr(ord(c) - 32) if 'a' <= c <= 'z' else
                   chr(ord(c) + 0x80) if 'A' <= c <= 'Z' else c for c in s)


def fromp(bs):
    o = []
    for b in bs:
        if b == 13:
            o.append('\n')
        elif 0x41 <= b <= 0x5A:
            o.append(chr(b + 32))
        elif 0xC1 <= b <= 0xDA:
            o.append(chr(b - 0x80))
        elif 32 <= b < 127:
            o.append(chr(b))
        elif b not in (14, 147):
            o.append('{%d}' % b)
    return ''.join(o)


def sess(lines, steps=400_000_000):
    prg = open(PRG, 'rb').read()
    c = C64([topet(l) for l in lines] + [topet('bye')], max_steps=steps)
    c.load_prg(prg)
    c.run(sys_address(prg))
    return fromp(c.out), c


def answers(lines):
    """each line's output (the text up to the next prompt)"""
    out, c = sess(lines)
    parts = out.split('\n> ')[1:]
    res = []
    for p in parts[:len(lines)]:
        res.append(p.split('\n', 1)[1].rstrip('\n') if '\n' in p else '')
    return res, out, c


CASES = r'''
1+2 => 3
1/3+1/6 => 1/2
6/4 => 3/2
-6/4 => -3/2
6/-4 => -3/2
2-5 => -3
30! => 265252859812191058636308480000000
0! => 1
2^100 => 1267650600228229401496703205376
2^-3 => 1/8
(2/3)^-2 => 9/4
(-2)^3 => -8
-2^2 => -4
2^3^2 => 512
16383+1 => 16384
-16384-1 => -16385
16384-1 => 16383
x => x
a-b => a-b
-x => -x
2*x/3 => 2*x/3
x/y^2 => x/y^2
1/x => 1/x
-1/x => -1/x
(a+b)^2 => (a+b)^2
a*(b+c) => a*(b+c)
(a*b)^2 => (a*b)^2
x^-2 => 1/x^2
2+a+3 => a+5
a+(b+c) => a+b+c
x*y*2*z*3 => 6*x*y*z
0*x => 0
1*x => x
x+0 => x
a+b-a => a+b-a
3!! => 720
n! => n!
(-1)! => (-1)!
(a+b)! => (a+b)!
[1,2,a] => [1,2,a]
[] => []
a=b => a=b
x+1=y => x+1=y
2^(1/2) => 2^(1/2)
g(a,b) => g(a,b)
f(x+1,[y]) => f(x+1,[y])
-(a+b) => -(a+b)
a-2*b => a-2*b
a-b/2 => a-b/2
a+(-3)*b => a-3*b
1/3*x => x/3
-2/3*x => -2*x/3
x^(a+b) => x^(a+b)
x^y^z => x^y^z
(x^y)^z => (x^y)^z
1+*2 => ?SYNTAX ERROR IN COLUMN 3
(1+2 => ?SYNTAX ERROR IN COLUMN 5
1+2) => ?SYNTAX ERROR IN COLUMN 4
x:=1:=2 => ?SYNTAX ERROR IN COLUMN 5
1/0 => ?DIVISION BY ZERO
1/(1-1) => ?DIVISION BY ZERO
0^-1 => ?DIVISION BY ZERO
300! => ?NUMBER TOO BIG
2^2100 => ?NUMBER TOO BIG
'''

SESSIONS = [
    (['x := 5', 'x^2+1', 'x := x', 'x^2+1'], ['', '26', '', 'x^2+1']),
    (['f(x) := x*x', 'f(7)', 'f(y+1)', 'f(1/2)', 'f(1,2)'], ['', '49', '(y+1)*(y+1)', '1/4', 'f(1,2)']),
    (['g(a,b) := a^2-b', 'g(3,4)', 'a', 'b'], ['', '5', 'a', 'b']),
    (['1+1', '2+2', '%', '%1', '%2', '%3', '%9'], ['2', '4', '4', '2', '4', '4', '?NO SUCH RESULT']),
    (['%', '%1', 'gc(x) := 1', 'f(x+1) := 2', 'f(1) := 2'], ['?NO SUCH RESULT', '?NO SUCH RESULT', '?BUILT-IN FUNCTION', '?SYNTAX ERROR', '?SYNTAX ERROR']),
    (['y := 3', 'y := y+1', 'y'], ['', '', '4']),
    (['h(n) := n!/(n-2)!', 'h(100)'], ['', '9900']),
]


def numcases(rnd, n):
    """random exact arithmetic: (text, Fraction)"""
    out = []

    def num():
        k = rnd.choice([1, 2, 3, 5, 9, 20, 40, 60])
        v = rnd.randrange(1, 10 ** k)
        return str(v), F(v)

    def expr(d):
        if d == 0 or rnd.random() < 0.25:
            return num()
        op = rnd.choice('+-*/^')
        a, x = expr(d - 1)
        if op == '^':
            e = rnd.randrange(-3, 6)
            if x == 0 and e < 0:
                e = 2
            return '(%s)^%s' % (a, e) if e >= 0 else '(%s)^(%d)' % (a, e), x ** e
        b, y = expr(d - 1)
        if op == '/' and y == 0:
            op = '*'
        r = {'+': x + y, '-': x - y, '*': x * y, '/': x / y if y else 0}[op]
        return '(%s)%s(%s)' % (a, op, b), r

    while len(out) < n:
        t, v = expr(3)
        if len(t) > 80 or max(abs(v.numerator), v.denominator).bit_length() > 2000:
            continue
        out.append((t, v))
    return out


def ftext(v):
    return str(v.numerator) if v.denominator == 1 else '%d/%d' % (v.numerator, v.denominator)


def main():
    verbose = '-v' in sys.argv
    bad = 0
    total = 0

    def check(name, got, want):
        nonlocal bad, total
        total += 1
        if got != want:
            bad += 1
            print('FAIL %s: %r, not %r' % (name, got, want))
        elif verbose:
            print('ok   %s => %s' % (name, got[:70]))

    cases = [l.split(' => ') for l in CASES.strip().split('\n')]
    got, out, c = answers([a for a, _ in cases])
    for (a, w), g in zip(cases, got):
        check(a, g, w)
    if 'RUN64 ALJABR64 0.01' not in out:
        bad += 1
        print('FAIL the banner')
    for lines, want in SESSIONS:
        got, out, c = answers(lines)
        for a, g, w in zip(lines, got, want):
            check(a, g, w)
    # factorials to 200!
    ns = [5, 13, 21, 34, 55, 89, 100, 144, 170, 200]
    got, out, c = answers(['%d!' % n for n in ns])
    for n, g in zip(ns, got):
        check('%d!' % n, g, str(math.factorial(n)))
    # random numbers against fractions
    rnd = random.Random(64)
    nc = numcases(rnd, 120)
    got, out, c = answers([t for t, _ in nc])
    for (t, v), g in zip(nc, got):
        check(t, g, ftext(v))
    # the GC under load: a growing sum, many collections, the values kept
    lines = ['s1 := a+b'] + ['s%d := s%d+s%d' % (i + 1, i, i) for i in range(1, 11)]
    lines += ['s3', 's11 := 0', 's10 := 0', 'k := 1/7']
    lines += ['k := k*%d/%d+1/3' % (i + 2, i + 3) for i in range(60)] + ['k']
    got, out, c = answers(lines)
    check('s3 after collections', got[11], 'a+b+a+b+a+b+a+b')
    k = F(1, 7)
    for i in range(60):
        k = k * (i + 2) / (i + 3) + F(1, 3)
    check('k after collections', got[-1], ftext(k))
    # the demos, line by line
    want = {'fractions': ['25/12', '7381/2520', '1024/59049', '34/55'],
            'factorial': [str(math.factorial(100)), str(math.factorial(200)), str(math.comb(100, 50)), str(2 ** 128 - 1)]}
    for name, ws in want.items():
        lines = open(os.path.join(D, 'examples', name + '.alj')).read().strip('\n').split('\n')
        got, out, c = answers(lines)
        check('the demo %s: no errors' % name, [g for g in got if g.startswith('?')], [])
        for w in ws:
            check('the demo %s: %s' % (name, w[:20]), w in got, True)
    print('%d tests, %d failed' % (total, bad))
    return bad


if __name__ == '__main__':
    sys.exit(1 if main() else 0)
