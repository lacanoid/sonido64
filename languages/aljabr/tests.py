#!/usr/bin/env python3
"""RUN64 ALJABR64 in the simulator (../sim.py): lines typed at the >
prompt and what is printed back; the numbers checked against Python's
fractions (random sums, products, quotients and powers, factorials);
errors with their columns; :=, f(x) := ..., % and %n; the GC under load;
the demos; factor, solve and diff on random expressions checked in Python.
python3 tests.py [-v] [1] [2] [3] [4]: those parts (all: some two minutes;
the parts are apart, to run side by side)"""
import sys, os, random, math
from fractions import Fraction as F
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
import mpushim                          # (py65, or a stand-in)
mpushim.install()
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
(a*b)^2 => a^2*b^2
x^-2 => 1/x^2
2+a+3 => a+5
a+(b+c) => a+b+c
x*y*2*z*3 => 6*x*y*z
0*x => 0
1*x => x
x+0 => x
a+b-a => b
3!! => 720
n! => n!
(-1)! => (-1)!
(a+b)! => (a+b)!
[1,2,a] => [1,2,a]
[] => []
a=b => a=b
x+1=y => x+1=y
2^(1/2) => sqrt(2)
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
x+x => 2*x
x*x^2 => x^3
3*x-x => 2*x
x/x => 1
b+a => a+b
x^2+x^3+x => x^3+x^2+x
x^b*x^a => x^a*x^b
(x*y)^3/x => x^2*y^3
sqrt(12) => 2*sqrt(3)
sqrt(8)*sqrt(2) => 4
sqrt(4) => 2
sqrt(x)^2 => x
2*a/(3*b) => 2*a/(3*b)
x/(y*z) => x/(y*z)
-3/(4*x^2*y) => -3/(4*x^2*y)
a/b-c => a/b-c
expand((x+1)^3) => x^3+3*x^2+3*x+1
expand((a+b)*(a-b)) => a^2-b^2
expand(x*(x+1)) => x^2+x
subst(x^2+x,x,3) => 12
subst(sin(x)+y,x,2*t) => y+sin(2*t)
simplify(sin(x)^2+cos(x)^2,trig) => 1
simplify(3*sin(y)^2+3*cos(y)^2+z,trig) => z+3
free(x^2+y,x) => false
integer(1/2) => false
number(1/2) => true
3>2 => true
1<x => 1<x
sqrt(2/3) => sqrt(6)/3
sqrt(1/4) => 1/2
1/sqrt(2) => sqrt(2)/2
2^(3/2) => 2*sqrt(2)
sqrt(1000000) => 1000
sqrt(12*a*b) => 2*sqrt(3)*sqrt(a*b)
sqrt(-4) => sqrt(-4)
sqrt(x)/x => 1/sqrt(x)
x^(-3/2) => 1/x^(3/2)
y/(2*sqrt(x)) => y/(2*sqrt(x))
coeffs((x+1)^3,x) => [1,3,3,1]
coeffs(a*x^2+b*x+x+c,x) => [c,b+1,a]
coeffs(sin(x),x) => coeffs(sin(x),x)
join([1,2],a,[]) => [1,2,a]
hold(solve,x,y) => solve(x,y)
factor(12) => 2^2*3
factor(-360) => -2^3*3^2*5
factor(2^32+1) => 641*6700417
factor(7) => 7
factor(-1) => -1
factor(0) => 0
factor(1/2) => 1/2
factor(x^2-5*x+6) => (x-3)*(x-2)
factor(x^2-1/4) => (2*x-1)*(2*x+1)/4
factor(-x^2+1) => -(x-1)*(x+1)
factor(2*x^3-3*x^2-11*x+6) => (x-3)*(x+2)*(2*x-1)
factor(x^2+1) => x^2+1
factor(x*y+2*y,y) => y*(x+2)
factor([-1,0,1],t) => (t-1)*(t+1)
factor(sin(x)) => sin(x)
diff(x^3-2*x,x) => 3*x^2-2
diff(x*sin(x),x) => x*cos(x)+sin(x)
diff((x^2+1)/(x-1),x) => 2*x/(x-1)-(x^2+1)/(x-1)^2
diff(sqrt(x),x) => 1/(2*sqrt(x))
diff(tan(2*x),x) => 2/cos(2*x)^2
diff(2^x,x) => 2^x*log(2)
diff(x^x,x) => x^x*(log(x)+1)
diff(x^5,x,3) => 60*x^2
diff(x^5,x,0) => x^5
diff(y,x) => 0
diff(g(x),x) => diff(g(x),x)
diff(x^2=4*x,x) => 2*x=4
exp(0)+sin(0)+log(1) => 1
solve(2*x=5,x) => x=5/2
solve(x^2-5*x+6=0,x) => [x=2,x=3]
solve(x^2=2,x) => [x=-sqrt(2),x=sqrt(2)]
solve(x^2+x=1,x) => [x=-sqrt(5)/2-1/2,x=sqrt(5)/2-1/2]
solve(x^2+1=0,x) => ?NO REAL SOLUTION
solve(1=2,x) => ?NO REAL SOLUTION
solve(x=x,x) => x=x
solve(x^2,x) => x=0
solve(a*x+b=c,x) => x=-b/a+c/a
solve(a*x^2+b*x+c=0,x) => [x=-b/(2*a)-sqrt(-4*a*c+b^2)/(2*a),x=-b/(2*a)+sqrt(-4*a*c+b^2)/(2*a)]
solve(x^2=4*a,x) => [x=-2*sqrt(a),x=2*sqrt(a)]
solve(x^3-2*x=0,x) => [x=-sqrt(2),x=sqrt(2),x=0]
solve(x^5-x+1=0,x) => solve(x^5-x+1=0,x)
solve(sin(x)=1,x) => solve(sin(x)=1,x)
rule x+?a -> 1 => ?RULE NEEDS A SET
rule f(?a -> 1 => ?SYNTAX ERROR IN COLUMN 11
'''

SESSIONS = [
    (['x := 5', 'x^2+1', 'x := x', 'x^2+1'], ['', '26', '', 'x^2+1']),
    (['f(x) := x*x', 'f(7)', 'f(y+1)', 'f(1/2)', 'f(1,2)'], ['', '49', '(y+1)^2', '1/4', 'f(1,2)']),
    (['g(a,b) := a^2-b', 'g(3,4)', 'a', 'b'], ['', '5', 'a', 'b']),
    (['1+1', '2+2', '%', '%1', '%2', '%3', '%9'], ['2', '4', '4', '2', '4', '4', '?NO SUCH RESULT']),
    (['%', '%1', 'gc(x) := 1', 'f(x+1) := 2', 'f(1) := 2'], ['?NO SUCH RESULT', '?NO SUCH RESULT', '?BUILT-IN FUNCTION', '?SYNTAX ERROR', '?SYNTAX ERROR']),
    (['y := 3', 'y := y+1', 'y'], ['', '', '4']),
    (['h(n) := n!/(n-2)!', 'h(100)'], ['', '9900']),
    # rules: conditions, the step limit, sets, trace
    (['rule f(?a) -> ?a^2 if integer(?a)', 'f(3)', 'f(y)'], ['', '9', 'f(y)']),
    (['rule g(?a) -> g(?a+1)', 'g(1)', 'steps(5)', 'g(1)'], ['', '?TOO MANY STEPS IN G', '5', '?TOO MANY STEPS IN G']),
    (['rule t: p(?a)+q(?a) -> 7', 'p(1)+q(1)+r', 'use t', 'p(1)+q(1)+r', 'use none', 'p(1)+q(1)'],
     ['', 'r+p(1)+q(1)', '', 'r+7', '', 'p(1)+q(1)']),
    (['h(u,p,k) := p', 'rule h(?u,?p,?k) -> h(?u,?p+1,?k-1) if ?k>0', 'h(1,2,3)'], ['', '', '5']),
    (['trace on', 'expand(x*(x+1))', 'trace off'],
     ['', '  expand(x*(x+1)) -> distrib(expand(x),expand(x+1))\n'
          '  expand(x+1) -> expand(x)+expand(1)\nx^2+x', '']),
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


def pyval(t, x, num=F):
    """an answer's text at x: exact (num F) or in floats"""
    import re
    t = re.sub(r'\d+', lambda m: 'N(%s)' % m.group(0), t).replace('^', '**')
    env = {'N': num, 'x': x}
    if num is float:
        env.update({k: getattr(math, k) for k in ('sin', 'cos', 'tan', 'exp', 'log', 'sqrt')})
    return eval(t, {}, env)


def randpoly(rnd):
    """(text, its value at x, how many rational roots, those roots): a
    product of 1-4 factors q*x-p, perhaps one without any, a number"""
    n = rnd.randrange(1, 5)
    roots = [F(rnd.randrange(-9, 10), rnd.choice([1, 1, 1, 2, 3])) for _ in range(n)]
    if n > 1 and rnd.random() < 0.3:
        roots[1] = roots[0]
    p = [F(rnd.choice([1, 1, 2, -3])) / rnd.choice([1, 1, 4])]
    for f in [[-r, F(1)] for r in roots] + ([[F(rnd.choice([1, 2, 5])), F(rnd.choice([0, 1])), F(1)]] if rnd.random() < 0.3 else []):
        q = [F(0)] * (len(p) + len(f) - 1)
        for i, a in enumerate(p):
            for j, b in enumerate(f):
                q[i + j] += a * b
        p = q
    t = '+'.join('(%s)*x^%d' % (ftext(c), i) for i, c in enumerate(p) if c)
    return t, lambda x: sum(c * x ** i for i, c in enumerate(p)), n, set(roots)


def linears(t):
    """how many factors of the first degree in a factored text"""
    import re
    n = 0
    for f, e in re.findall(r'(\([^()]*\)|(?<![\w^])x)(?:\^(\d+))?', t):
        if 'x^' not in f and 'x' in f:
            n += int(e or 1)
    return n


def randexpr(rnd, d):
    """an expression in x, defined for every x > 0"""
    if d == 0 or rnd.random() < 0.15:
        return rnd.choice(['x', 'x', 'x', '2', '3', 'x^2', '5*x'])
    a = randexpr(rnd, d - 1)
    k = rnd.randrange(9)
    if k < 6:
        b = randexpr(rnd, d - 1)
        return ['(%s)+(%s)', '(%s)-(%s)', '(%s)*(%s)', '(%s)*(%s)', '(%s)+(%s)', '(%s)/((%s)^2+1)'][k] % (a, b)
    if k == 6:
        return '%s(%s)' % (rnd.choice(['sin', 'cos']), a)
    if k == 7:
        return rnd.choice(['exp(-(%s)^2)', 'log((%s)^2+2)', 'sqrt((%s)^2+1)']) % a
    return '(%s)^%d' % (a, rnd.randrange(2, 4))


def ftext(v):
    return str(v.numerator) if v.denominator == 1 else '%d/%d' % (v.numerator, v.denominator)


def main():
    verbose = '-v' in sys.argv
    parts = [int(a) for a in sys.argv[1:] if a.isdigit()] or [1, 2, 3, 4]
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

    if 1 in parts:
        cases = [l.split(' => ') for l in CASES.strip().split('\n')]
        got, out, c = answers([a for a, _ in cases])
        for (a, w), g in zip(cases, got):
            check(a, g, w)
        if 'RUN64 ALJABR64 0.03' not in out:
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
    if 2 in parts:
        # the GC under load: a growing sum, many collections, the values kept
        lines = ['s1 := a+b'] + ['s%d := s%d+s%d' % (i + 1, i, i) for i in range(1, 11)]
        lines += ['s3', 's11 := 0', 's10 := 0', 'k := 1/7']
        lines += ['e := expand((x+1)^12)'] * 4
        lines += ['k := k*%d/%d+1/3' % (i + 2, i + 3) for i in range(60)] + ['k']
        got, out, c = answers(lines)
        check('s3 after collections', got[11], '4*a+4*b')
        k = F(1, 7)
        for i in range(60):
            k = k * (i + 2) / (i + 3) + F(1, 3)
        check('k after collections', got[-1], ftext(k))
        # the demos, line by line
        want = {'fractions': ['25/12', '7381/2520', '1024/59049', '34/55'],
                'factorial': [str(math.factorial(100)), str(math.factorial(200)), str(math.comb(100, 50)), str(2 ** 128 - 1)]}
        want['pascal'] = ['x^12+12*x^11+66*x^10+220*x^9+495*x^8+792*x^7+924*x^6+792*x^5+495*x^4+220*x^3+66*x^2+12*x+1',
                          'a^4+4*a^3+6*a^2+4*a+1']
        want['deriv'] = ['3*x^2+2', '2*a*x+b', '2*x*cos(x^2)', 'x*cos(x)+sin(x)', '12*x^2']
        want['calculus'] = ['3*x^2-2', 'x*cos(x)+sin(x)', 'x/sqrt(x^2+1)', '120*x^3', '[x=-1,x=1]', '9*x-16']
        want['solve'] = ['x=3/2', '[x=2,x=3]', '[x=1/2,x=-2,x=3]', 'x=-b/a+c/a', 'solve(sin(x)=x,x)']
        want['factor'] = ['2^3*3^2*5', '641*6700417', '(2*x+3)*(3*x-2)', '(x-1)^2*(x+2)*(3*x-1)', '[-2,9,-9,-1,3]']
        want['algebra'] = ['2*x+y', 'x^2*y', '4', 'a^2-b^2', 'z+3', '2*log(x)+log(y)']
        for name, ws in want.items():
            lines = open(os.path.join(D, 'examples', name + '.alj')).read().strip('\n').split('\n')
            got, out, c = answers(lines)
            check('the demo %s: no errors' % name, [g for g in got if g.startswith('?')], [])
            for w in ws:
                check('the demo %s: %s' % (name, w[:20]), w in got, True)
        # USE "FILE": its lines as typed, IN LINE n at an error, nested, not found
        P = lambda t: topet(t).encode('latin-1')
        disk = {b'T.ALJ': ('S', P('a := 5\rb := a+1\rb^2\r')), b'BAD.ALJ': ('S', P('x := 1\r1+*2\ry := 2\r')),
                b'NEST.ALJ': ('S', P('use "t"\rb*2\r')), b'NOEND.ALJ': ('S', P('q := 7')), b'U.ALJ': ('U', P('r := 8\r'))}
        lines = ['use "t"', 'a', 'use "bad"', 'x', 'y', 'use "nest"', 'use "nofile"', 'use "noend"', 'q', 'use "u"', 'r']
        want = ['36', '5', '?SYNTAX ERROR IN COLUMN 3\nIN LINE 2', '1', 'y', '36\n12', '?FILE NOT FOUND', '', '7', '', '8']
        prg = open(PRG, 'rb').read()
        c = C64([topet(l) for l in lines] + [topet('bye')], disk=disk, max_steps=300_000_000)
        c.load_prg(prg)
        c.run(sys_address(prg))
        parts = fromp(c.out).split('\n> ')[1:]
        for l, p, w in zip(lines, parts, want):
            check('USE: ' + l, p.split('\n', 1)[1].rstrip('\n') if '\n' in p else '', w)
    if 3 in parts:                      # factor, sqrt, solve against Python
        rnd = random.Random(3)
        ns = [rnd.randrange(2, 10 ** rnd.randrange(1, 8)) for _ in range(20)]
        got, out, c = answers(['factor(%d)' % n for n in ns] + ['sqrt(%d)' % n for n in ns])
        for n, g, h in zip(ns, got, got[20:]):
            pr, m, d = [], n, 2
            while m > 1:
                while m % d == 0:
                    pr.append(d)
                    m //= d
                d += 1
            check('factor(%d)' % n, g, '*'.join('%d' % p + ('^%d' % pr.count(p) if pr.count(p) > 1 else '') for p in sorted(set(pr))))
            s = math.prod(p ** (pr.count(p) // 2) for p in set(pr))
            m = n // s ** 2
            check('sqrt(%d)' % n, h, str(s) if m == 1 else ('' if s == 1 else '%d*' % s) + 'sqrt(%d)' % m)
        ps = [randpoly(rnd) for _ in range(24)]
        got, out, c = answers(['factor(%s)' % p[0] for p in ps])
        for (t, f, n, roots), g in zip(ps, got):
            check('factor %s: %s' % (t, g), ([pyval(g, x) == f(x) for x in (F(2), F(-5), F(7, 3))], linears(g)), ([True] * 3, n))
        ps = ps[:12]
        got, out, c = answers(['solve(%s=0,x)' % p[0] for p in ps])
        for (t, f, n, roots), g in zip(ps, got):
            check('solve %s' % t, {pyval(a.split('=')[1], None) for a in g.strip('[]').split(',')}, roots)
        qs = [[rnd.choice([1, 1, 2, -3, 5]), rnd.randrange(-9, 10), rnd.randrange(-9, 10)] for _ in range(14)]
        got, out, c = answers(['solve((%d)*x^2+(%d)*x=%d,x)' % (a, b, -k) for a, b, k in qs])
        for (a, b, k), g in zip(qs, got):
            d = b * b - 4 * a * k
            if d < 0:
                check('solve %d %d %d' % (a, b, k), g, '?NO REAL SOLUTION')
                continue
            v = sorted(pyval(r.split('=')[1], None, float) for r in g.strip('[]').split(','))
            w = sorted({(-b - math.sqrt(d)) / (2 * a), (-b + math.sqrt(d)) / (2 * a)})
            check('solve %d %d %d: %s' % (a, b, k, g), [round(x, 9) + 0 for x in v], [round(x, 9) + 0 for x in w])
    if 4 in parts:                      # diff against the slope measured
        rnd = random.Random(4)
        es = [e for e in (randexpr(rnd, 3) for _ in range(60)) if len(e) < 60 and 'x' in e][:30]
        got, out, c = answers(['diff(%s,x)' % e for e in es])
        for e, g in zip(es, got):
            for x in (0.7, 1.3):
                h = 1e-5
                w = (pyval(e, x + h, float) - pyval(e, x - h, float)) / (2 * h)
                try:
                    v = pyval(g, x, float)
                except Exception as ex:
                    v = float('nan')
                check('diff %s at %s: %s' % (e, x, g), abs(v - w) < 1e-5 * (1 + abs(w)), True)
    print('%d tests, %d failed' % (total, bad))
    return bad


if __name__ == '__main__':
    sys.exit(1 if main() else 0)
