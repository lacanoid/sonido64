#!/usr/bin/env python3
"""RUN64 SNOBOL in the simulator (stest.py). python3 tests.py [PART ...]:
lines sums texts tests patterns more fuzz fuzz2 dots calls gotos errors tables heap memory files
editor time engine regex dir evals records args examples bank (all when none is given).
"c128" before the parts: the same on SNOBOL128, in a C128's memory (bank: only there). fuzz and sums compare with Python."""
import sys, os, random, re
if sys.argv[1:2] == ['c128']:           # before stest: which build it loads
    del sys.argv[1]
    os.environ['C128'] = '1'
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D)
from stest import *
fails = count = 0


def check(name, cond, info=''):
    global fails, count
    count += 1
    if not cond:
        fails += 1
        print('FAIL %s: %s' % (name, info))


def collect_always(c):
    """before=: a collection at each new object (alloc's test of the room goes
    to $C800 first)"""
    a, g = SYM['alloc_2'], SYM['GCDONE']
    lo = lambda v: (v & 255, v >> 8)
    c.mem[0xC800:0xC818] = bytes([0x48, 0xAD, *lo(g), 0xF0, 11, 0x68, 0xC4, SYM['VBOT'] + 1, 0x90, 3, 0x4C, *lo(a + 4),
                                  0x4C, *lo(SYM['alloc_ok']), 0x68, 0x4C, *lo(SYM['alloc_gc']), 0, 0, 0])
    c.mem[0xC804:0xC806] = bytes([0xF0, 0xC811 - 0xC806])
    c.mem[a:a + 3] = bytes([0x4C, 0x00, 0xC8])


def each(name, cases, **kw):
    """(line or lines, what the last one prints), all in one session"""
    lines, marks = [], []
    for ls, want in cases:
        ls = [ls] if isinstance(ls, str) else list(ls)
        lines += ls
        marks.append((ls[-1], want))
    c = run(lines + ['BYE'], **kw)
    t = c.text.split('READY.\n', 1)[-1]
    for i, l in enumerate(lines + ['BYE']):         # the text after each line typed, up to the next
        head, _, t = t.partition(l + '\n')
        if i:
            outs.append(head) if i > 1 else outs.append(head)
        else:
            outs = []
    n = -1
    for ls, want in cases:
        ls = [ls] if isinstance(ls, str) else ls
        n += len(ls)
        got = outs[n].replace('\n\nREADY.\n', '\n').rstrip('\n') if n < len(outs) else None
        check('%s: %s' % (name, ' / '.join(ls)), got == want, '%r, not %r' % (got, want))
    check(name + ': back', c.halt == 'returned', (c.halt, c.text[-300:]))
    return c


def out(e, want):
    return ('OUTPUT = ' + e, want)


def t_lines():
    each('lines', [
        ('X = 5', ''), out('X', '5'), ('OUTPUT = X;OUTPUT = 6; OUTPUT = 7', '5\n6\n7'), ('X =', ''), out("X '.'", '.'),
        out("'A' \"B'C\" 'D\"E'", 'AB\'CD"E'), ("x = 'q'", ''), out('X', 'q'), ('A.B_1 = 3', ''), out('a.b_1', '3'),
        ("$'NEW' = 8", ''), out('NEW', '8'), ("N = 'NEW'", ''), out('$N', '8'), ('$N = 9', ''), out("NEW $('N' 'EW')", '99'),
        ('LIST = 4', ''), out('LIST', '4'), ("RUN 'A'", 'FAILED'), out('DATATYPE(.X)', 'NAME'), ("$.X = 'V'", ''), out('X', 'V'),
        ('&ANCHOR = 1', ''), out('&ANCHOR', '1'), ("'AB' 'B'", 'FAILED'), ('&ANCHOR = 0', ''), ("'AB' 'B'", ''),
        out('&UCASE', 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'), out('SIZE(&LCASE) SIZE(&ALPHABET)', '26256'), out("LEN(1)", 'PATTERN'),
        out('X;', 'V'), ("OUTPUT = 'NO' :(L)", 'NO\n?UNDEFINED LABEL: L'), ("OUTPUT = 'NO' :S(END)", 'NO'), ("EQ(1,2) :F(END)", ''),
        ("EQ(1,2) :S(END)", '')])
    _, c = prog([' OUTPUT = 1 +', '+  2', '* A COMMENT', ' OUTPUT = 3;L2 OUTPUT = 5', 'L1 OUTPUT = 6', 'ALONE', 'END', ' NONSENSE ((('])
    check('+ goes on, ; and labels', _ == '3\n3\n5\n6\n', _)
    _, c = prog(['LOOP N = N + 1', ' X = X N ","', ' LT(N,5) :S(LOOP)', ' OUTPUT = X'], ['OUTPUT = N', ':(LOOP)', 'BYE'])
    check('a loop, no END; the variables after it; on from the prompt', _.startswith('1,2,3,4,5,\n') and 'OUTPUT = N\n5\n:(LOOP)\n1,2,3,4,5,6,\n' in _, _)


def t_sums():
    cases = [out('1 + 2 * 3', '7'), out('(1 + 2) * 3', '9'), out('10 - 3 - 2', '5'), out('2 ** 3 ** 2', '512'), out('12 / 2 * 3', '2'),
             out('I+1', '1'), out("'5' + ' 6 '", '11'), out("+'07'", '7'), out('-(3 - 5)', '2'), out('7 / -2', '-3'), out('-7 / 2', '-3'),
             out('0 ** 0', '1'), out('-1 ** 3', '-1'), out('1 ** 300', '1'), out('-1 ** 301', '-1'), out('0 ** 500', '0'), out('2 ** 22', '4194304'),
             out('2 ** 23', '?NUMBER TOO BIG'), out('2 ** 900', '?NUMBER TOO BIG'), out('2 ** -1', '?ILLEGAL ARGUMENT'), out('5 / 0', '?DIVISION BY ZERO'),
             out('8388607', '8388607'), out('8388608', '?NUMBER TOO BIG'), out('99999999', '?NUMBER TOO BIG'), out('8388607 + 1', '?NUMBER TOO BIG'),
             out('-8388607 - 1', '-8388608'), out('-8388607 - 2', '?NUMBER TOO BIG'), out("'1A' + 1", '?NOT A NUMBER'), out("'1 2' + 1", '?NOT A NUMBER'),
             out("'-' + 1", '?NOT A NUMBER'), out('↑'.replace('↑', '2 ^ 5'), '32'), out('LEN(1) + 1', '?ILLEGAL TYPE'), out("'' + ''", '0')]
    rnd = random.Random(1)
    big = 8388607
    for i in range(120):
        a, b = (rnd.choice([rnd.randint(-20, 20), rnd.randint(-3000, 3000), rnd.randint(-big, big)]) for _ in 'ab')
        o = rnd.choice('+-*/')
        if o == '/' and b == 0:
            continue
        v = a + b if o == '+' else a - b if o == '-' else a * b if o == '*' else abs(a) // abs(b) * (1 if (a < 0) == (b < 0) else -1)
        cases.append(out('%d %s %d' % (a, o, b), str(v) if -big - 1 <= v <= big else '?NUMBER TOO BIG'))
    each('sums', cases)


def t_texts():
    each('texts', [out('DUPL(1,3)', '111'), out('SIZE(DUPL(12,2500))', '5000'), 
        out("SIZE('') SIZE('ABC') SIZE(-12)", '033'), out("DUPL('AB',3) DUPL('X',0) DUPL('',9) '.'", 'ABABAB.'), out("DUPL('A',-1)", 'FAILED'),
        out("REPLACE('BANANA','AN','OX')", 'BOXOXO'), out("REPLACE('ABC','AA','XY')", 'YBC'), out("REPLACE('ABC','A','XY')", 'FAILED'),
        out("REPLACE('','A','B') '.'", '.'), out("TRIM('  A B   ') '.' TRIM('   ') '.' TRIM('') '.'", '  A B...'),
        out("REVERSE('ABCD') REVERSE('') REVERSE(12)", 'DCBA21'),
        out("SUBSTR('ABCDE',2,3) SUBSTR('ABCDE',5) SUBSTR('ABCDE',1,0) '.'", 'BCDE.'), out("SUBSTR('ABC',0,1)", 'FAILED'), out("SUBSTR('ABC',2,3)", 'FAILED'),
        out("SUBSTR('ABC',5)", 'FAILED'), out("SUBSTR('ABC',4) '.'", '.'), out("LPAD('A',3) RPAD('B',3) '.'", '  AB  .'), out("LPAD(42,5,'*') RPAD(42,5,'*!')", '***4242***'),
        out("LPAD('ABC',2) RPAD('ABC',3) RPAD('',2,'-')", 'ABCABC--'), out("CHAR(65) ORD('B') ORD('BC')", 'A6666'), out('CHAR(256)', '?ILLEGAL ARGUMENT'),
        out("ORD('')", 'FAILED'), out("SIZE(1,2) SIZE()", '10'), out("SIZE(DUPL('ABCDEFGH',1000))", '8000'), out("SIZE(DUPL('ABCDEFGH',1025))", '?TEXT TOO LONG'),
        ('&MAXLNGTH = 10', ''), out("'ABCDEF' 'GHIJ'", 'ABCDEFGHIJ'), out("'ABCDEF' 'GHIJK'", '?TEXT TOO LONG'),
        ('&MAXLNGTH = 8192', ''), (["A = DUPL('AB',150) DUPL('C',300)", "A 'BC' = '!'"], ''), out("SIZE(A) SUBSTR(A,298,4)", '599BA!C'),
        (["B = DUPL('X',256)", "C = B 'Y' B", "C 'Y' = 'ZZ'"], ''), out('SIZE(C) SUBSTR(C,255,5)', '514XXZZX'), out('IDENT(SUBSTR(C,1,256),B) SIZE(B)', '256')])


def t_tests():
    P, F = '.', 'FAILED'
    cases = []
    for a in (-5, 0, 3, 8388607, -8388607):
        for b in (-5, 0, 3, -8388607):
            for f, r in (('EQ', a == b), ('NE', a != b), ('LT', a < b), ('LE', a <= b), ('GT', a > b), ('GE', a >= b)):
                cases.append(out("%s(%d,%d) '.'" % (f, a, b), P if r else F))
    cases += [out("IDENT('A','A') '.'", P), out("IDENT('A','B') '.'", F), out("IDENT(1,'1') '.'", F), out("DIFFER(1,'1') '.'", P), out("IDENT(X) '.'", P),
              out("DIFFER('') '.'", F), out("IDENT('AB','A') '.'", F), out("DIFFER('AB','AC') '.'", P), out("LGT('B','A') '.'", P), out("LGT('A','A') '.'", F),
              out("LGT('AB','A') '.'", P), out("LGT('A','AB') '.'", F), out("LGT('','A') '.'", F), out("LGT('Z','ABC') '.'", P), out("INTEGER('12') '.'", P),
              out("INTEGER('1X') '.'", F), out("INTEGER('') '.'", F), out("INTEGER(-3) '.'", P), out("EQ('3',3) '.'", P), out("EQ('',0) '.'", P), out("EQ('A',3)", '?NOT A NUMBER'),
              out("DATATYPE('A') ' ' DATATYPE(1) ' ' DATATYPE('A' | 'B') ' ' DATATYPE(.X)", 'STRING INTEGER PATTERN NAME')]
    each('tests', cases)


def t_patterns():
    """each primitive and its edges: subject, pattern, the text it takes (None: fails)"""
    cases = []
    for s, p, want in [
            ('ABC', "'B'", 'B'), ('ABC', "'D'", None), ('ABC', "''", ''), ('', "''", ''), ('', "'A'", None), ('A1B', '1', '1'),
            ('ABC', 'LEN(0)', ''), ('ABC', 'LEN(2)', 'AB'), ('ABC', 'LEN(3)', 'ABC'), ('ABC', 'LEN(4)', None), ('ABC', 'LEN(99999)', None), ('ABC', "LEN('1')", 'A'),
            ('ABC', "ANY('CB')", 'B'), ('ABC', "ANY('XYZ')", None), ('AAB', "NOTANY('A')", 'B'), ('AAA', "NOTANY('A')", None), ('', "NOTANY('A')", None), ('', "ANY('A')", None),
            ('XX123Y', "SPAN('0123456789')", '123'), ('XYZ', "SPAN('0123456789')", None), ('123', "SPAN('321')", '123'),
            ('AB,CD', "BREAK(',')", 'AB'), (',AB', "BREAK(',')", ''), ('ABCD', "BREAK(',')", None), ('AB,CD', "BREAK(',') ','", 'AB,'), ('AB', "SPAN('A') BREAK('B')", 'A'),
            ('ABCD', 'POS(0) LEN(1)', 'A'), ('ABCD', 'POS(2) LEN(1)', 'C'), ('ABCD', 'POS(4)', ''), ('ABCD', 'POS(5)', None), ('ABCD', "POS(1) 'A'", None),
            ('ABCD', 'RPOS(0)', ''), ('ABCD', 'RPOS(1) LEN(1)', 'D'), ('ABCD', 'LEN(1) RPOS(1)', 'C'), ('ABCD', 'RPOS(5)', None), ('ABCD', 'RPOS(4) LEN(1)', 'A'),
            ('ABCD', 'TAB(2)', 'AB'), ('ABCD', "'C' TAB(2)", None), ('ABCD', "'B' TAB(4)", 'BCD'), ('ABCD', 'TAB(5)', None), ('ABCD', "LEN(2) TAB(2)", 'AB'), ('ABCD', "'AB' TAB(1)", None),
            ('ABCD', 'RTAB(1)', 'ABC'), ('ABCD', 'RTAB(4)', ''), ('ABCD', 'RTAB(5)', None), ('ABCD', "'BC' RTAB(2)", None), ('ABCD', "'B' RTAB(1)", 'BC'), ('ABCD', "'B' REM", 'BCD'), ('ABCD', "'D' REM", 'D'), ('', 'REM', ''),
            ('ABCD', "'X' | 'C'", 'C'), ('ABCD', "'C' | 'B'", 'B'), ('ABCD', "('A' | 'AB') 'C'", 'ABC'), ('ABCD', "('AB' | 'A') 'B'", 'AB'), ('ABCD', "('' | 'AB') 'D'", 'D'),
            ('AXBY', "('A' | 'B') ('X' | 'Y') RPOS(0)", 'BY'), ('ABCABD', "'AB' ('X' | 'D')", 'ABD'), ('AAAB', "SPAN('A') 'AB'", None), ('CATS', "('DOG' | 'CAT') ('' | 'S') RPOS(0)", 'CATS'),
            ('A.B', "'.' | ANY('AB') '.'", 'A.')]:
        cases.append((["S = '%s'" % s, "R = '#'", "S (%s) . R =" % p, "OUTPUT = R"], '#' if want is None else want))
    cases += [(["S = 'HELLO'", "S LEN(1) = ''", 'OUTPUT = S'], 'ELLO'), (["S 'L' = 'LEFT'", 'OUTPUT = S'], 'ELEFTLO'), (['S REM = 5', 'OUTPUT = S + 1'], '6'),
              (['S = 12345', "S '3' =", 'OUTPUT = S'], '1245'), ("LEN(1) 'A'", '?ILLEGAL TYPE'), ("'A' TABLE()", '?ILLEGAL TYPE'), ("'A' LEN(-1)", '?ILLEGAL ARGUMENT'),
              ("'A' ANY('')", '?ILLEGAL ARGUMENT'), ("'A' = 'B'", '?NOT A VARIABLE'), ("'A' 'A' = 'B'", '?NOT A VARIABLE'), ("A = 'AB'", '')]
    cases += [('&MATCHLIMIT = 512', ''), ("DUPL('A',2000) 'B'", '?MATCH TOO LONG'), ('&MATCHLIMIT = 20000', ''), ("DUPL('A',2000) 'B'", 'FAILED')]
    each('patterns', cases)


def t_fuzz(n=350, seed=5, **kw):
    """random patterns on random texts against a matcher in Python: the ways in
    their order, the . values of the way that is taken"""
    rnd = random.Random(seed)
    chars = 'AB1'

    def gen(d):
        k = rnd.randrange(16 if d else 9)
        t = lambda n: ''.join(rnd.choice(chars) for _ in range(rnd.randint(1, n)))
        if k < 3:
            s = t(2)
            return "'%s'" % s, lambda S, c, a: iter([(c + len(s), a)] if S.startswith(s, c) else [])
        if k == 3:
            m = rnd.randint(0, 3)
            return 'LEN(%d)' % m, lambda S, c, a: iter([(c + m, a)] if c + m <= len(S) else [])
        if k == 4:
            s = t(2)
            return "ANY('%s')" % s, lambda S, c, a: iter([(c + 1, a)] if c < len(S) and S[c] in s else [])
        if k == 5:
            s, inv = t(2), rnd.random() < .5
            def f(S, c, a):
                e = c
                while e < len(S) and (S[e] in s) != inv: e += 1
                if e == c and not inv or e == len(S) and inv: return iter([])
                return iter([(e, a)])
            return "%s('%s')" % ('BREAK' if inv else 'SPAN', s), f
        if k == 6:
            m, r = rnd.randint(0, 6), rnd.random() < .5
            return '%sPOS(%d)' % ('R' * r, m), lambda S, c, a: iter([(c, a)] if c == (len(S) - m if r else m) else [])
        if k == 7:
            m, r = rnd.randint(0, 6), rnd.random() < .5
            def f(S, c, a):
                e = len(S) - m if r else m
                return iter([(e, a)] if c <= e <= len(S) else [])
            return '%sTAB(%d)' % ('R' * r, m), f
        if k == 8:
            s = t(2)
            return "NOTANY('%s')" % s, lambda S, c, a: iter([(c + 1, a)] if c < len(S) and S[c] not in s else [])
        l, lf = gen(d - 1)
        if k < 11:
            v = rnd.choice('XYZ')
            return '(%s) . %s' % (l, v), lambda S, c, a: ((e, b + [(v, S[c:e])]) for e, b in lf(S, c, a))
        r, rf = gen(d - 1)
        if k < 14:
            def alt(S, c, a):
                yield from lf(S, c, a)
                yield from rf(S, c, a)
            return '(%s | %s)' % (l, r), alt
        return '(%s) (%s)' % (l, r), lambda S, c, a: (q for e, b in lf(S, c, a) for q in rf(S, e, b))
    cases = []
    while len(cases) < 2 * n:
        s = ''.join(rnd.choice(chars) for _ in range(rnd.randint(0, 7)))
        p, f = gen(3)
        line = "S (%s) = '<>'" % p
        if len(line) > 86:
            continue
        v, res = dict(X='', Y='', Z=''), s
        for st in range(len(s) + 1):
            m = next(f(s, st, []), None)
            if m:
                v.update(m[1])
                res = s[:st] + '<>' + s[m[0]:]
                break
        cases.append((["S = '%s'; X =; Y =; Z =" % s, line], '' if m else 'FAILED'))
        cases.append(out("S ',' X ',' Y ',' Z", ','.join([res, v['X'], v['Y'], v['Z']])))
    return each('fuzz', cases, steps=200_000_000, **kw)


class Abort(Exception):
    pass


def t_fuzz2(n=200, seed=11, **kw):
    """as fuzz, with step 2's patterns; what $ and @ gave stays after a failure"""
    rnd = random.Random(seed)
    env, left = {}, [0]

    def step(f):                                    # (too long a search: another pattern)
        def g(S, c, a):
            left[0] -= 1
            if left[0] < 0:
                raise OverflowError
            return f(S, c, a)
        return g

    def text(s):
        return step(lambda S, c, a: iter([(c + len(s), a)] if S.startswith(s, c) else []))

    def cat(lf, rf):
        return step(lambda S, c, a: (q for e, b in lf(S, c, a) for q in rf(S, e, b)))

    def alt(lf, rf):
        def f(S, c, a):
            yield from lf(S, c, a)
            yield from rf(S, c, a)
        return step(f)

    def bal(S, c, a):
        while c < len(S):
            d = 0
            while True:
                d += {'(': 1, ')': -1}.get(S[c], 0)
                c += 1
                if d < 0: return
                if d == 0: break
                if c == len(S): return
            yield c, a

    def fence(S, c, a):
        yield c, a
        raise Abort

    def abort(S, c, a):
        raise Abort
        yield

    def arbno(lf):
        def rec(S, c, a):
            yield c, a
            for e, b in lf(S, c, a):
                if e != c:
                    yield from rec(S, e, b)
        return step(rec)

    def at(v):
        def f(S, c, a):
            env[v] = c
            yield c, a
        return f

    def now(v, lf):
        def f(S, c, a):
            for e, b in lf(S, c, a):
                env[v] = S[c:e]
                yield e, b
        return f

    length = step(lambda S, c, a: iter([(c + int(env['N'] or 0), a)] if c + int(env['N'] or 0) <= len(S) else []))
    R = lambda S, c, a: alt(cat(text('A'), cat(R, text('B'))), text('('))(S, c, a)        # R = 'A' *R 'B' | '('
    LEAF = [("ARB", step(lambda S, c, a: ((e, a) for e in range(c, len(S) + 1)))), ("BAL", step(bal)), ("LEN(*N)", length), ("*LEN(N)", length), ("@N", at('N')), ("*R", R),
            ("FENCE", fence), ("FAIL", lambda S, c, a: iter([])), ("*NO()", lambda S, c, a: iter([])), ("*F('AB')", text('AB')), ("*F('B')", text('B')),
            ("*F('A' | 'AB')", alt(text('A'), text('AB'))), ("RPOS(0)", lambda S, c, a: iter([(c, a)] if c == len(S) else [])), ("*Q", text('AB'))]

    def gen(d):
        k = rnd.randrange(20 if d else 8)
        if k < 3:
            s = ''.join(rnd.choice('AB()') for _ in range(rnd.randint(1, 2)))
            return "'%s'" % s, text(s)
        if k < 8:
            if rnd.random() < .04:
                return 'ABORT', abort
            return rnd.choice(LEAF)
        l, lf = gen(d - 1)
        if k == 8:
            return 'ARBNO(%s)' % l, arbno(lf)
        if k == 9:
            v = rnd.choice('XYZ')
            return '(%s) . %s' % (l, v), lambda S, c, a: ((e, b + [(v, S[c:e])]) for e, b in lf(S, c, a))
        if k == 10:
            v = rnd.choice('XYZ')
            return '(%s) $ %s' % (l, v), now(v, lf)
        r, rf = gen(d - 1)
        if k < 14:
            return '(%s | %s)' % (l, r), alt(lf, rf)
        return '(%s) (%s)' % (l, r), cat(lf, rf)
    prog_ = number([" DEFINE('F(T)U,V')", " DEFINE('NO()') :(ON)", 'F IDENT(DATATYPE(T),"PATTERN") :S(F1)', ' T LEN(1) . U REM . V', ' F = U V :(RETURN)', 'F1 F = T :(RETURN)', 'NO :(FRETURN)', "ON R = 'A' *R 'B' | '('", " Q = 'AB'"])
    cases = [(prog_ + ['RUN'], '\nREADY.')]
    done = 0
    while done < n:
        s = ''.join(rnd.choice('AAB()') for _ in range(rnd.randint(0, 7)))
        p, f = gen(3)
        line = "S (%s) = '<>'" % p
        if len(line) > 86:
            continue
        env.update(X='', Y='', Z='', N=1)
        res, ok = s, False
        left[0] = 700
        try:
            for st in range(len(s) + 1):
                m = next(f(s, st, []), None)
                if m:
                    env.update(m[1])
                    res, ok = s[:st] + '<>' + s[m[0]:], True
                    break
        except Abort:
            pass
        except (OverflowError, RecursionError):
            continue
        except RuntimeError:
            continue
        done += 1
        cases.append((["S = '%s'; X =; Y =; Z =; N = 1" % s, line], '' if ok else 'FAILED'))
        cases.append(out("S ',' X ',' Y ',' Z ',' N", ','.join([res, env['X'], env['Y'], env['Z'], str(env['N'])])))
    return each('fuzz2', cases, steps=300_000_000, **kw)


def t_more():
    """step 2's patterns one by one, worked out by hand"""
    got = lambda s, p, want: ((["S = '%s'" % s, "R = '#'", "S (%s) . R =" % p, "OUTPUT = R"], '#' if want is None else want))
    each('more', [got(*c) for c in [
        ('ABCD', 'ARB', ''), ('ABCD', "ARB 'C'", 'ABC'), ('ABCD', "'A' ARB 'D'", 'ABCD'), ('ABCD', "'A' ARB 'X'", None), ('ABCD', 'POS(0) ARB RPOS(0)', 'ABCD'), ('', 'ARB', ''),
        ('AAAB', "POS(0) ARBNO('A') 'B'", 'AAAB'), ('AAAB', "ARBNO('A')", ''), ('ABABC', "ARBNO('AB') 'C'", 'ABABC'), ('ABAC', "POS(0) ARBNO('AB') 'C'", None),
        ('A,B,C', "POS(0) LEN(1) ARBNO(',' LEN(1)) RPOS(0)", 'A,B,C'), ('AB', "ARBNO('') 'X'", None), ('AAB', "POS(0) ARBNO('' | 'A') 'B'", 'AAB'),
        ('(A)(B', 'BAL', '(A)'), ('(A)(B', 'POS(0) BAL RPOS(0)', None), (')A', 'BAL', 'A'), ('((A+B)*C)-D', "POS(0) BAL '-'", '((A+B)*C)-'), ('((A)', 'POS(0) BAL', None), ('A(B)', 'POS(0) BAL RPOS(0)', 'A(B)'), ('', 'BAL', None), ('))', 'BAL', None),
        ('ABC', "'A' FAIL | 'B'", 'B'), ('ABC', "'A' FENCE 'C'", None), ('ABC', "'B' FENCE 'C'", 'BC'), ('ABC', "FENCE 'B'", None), ('ABC', "'A' ABORT | 'B'", None), ('ABC', "'X' ABORT | 'B'", 'B'), ('ABC', "SUCCEED 'A'", 'A'),
        ('AAABBB', "*('A' 'A')", 'AA'), ('3ABCDE', "SPAN('0123456789') $ N LEN(*N)", '3ABC'), ('AXA', "LEN(1) $ C ARB *C", 'AXA'), ('ABCB', "LEN(1) $ C LEN(1) *C", 'BCB'), ('ABCD', "LEN(1) $ C LEN(1) *C", None), ('ABCD', "'AB' @P 'C'", 'ABC')]] + [
        out('P', '2'), ("'ABC' LEN(1) $ X 'Z'", 'FAILED'), out('X', 'C'), ("'AB' POS(0) ARB $ OUTPUT RPOS(0)", '\nA\nAB'),
        ("'AB' @OUTPUT 'X'", '0\n1\n2\nFAILED'),
        (["P = 'A' *P 'B' | 'X'", "Q = POS(0) P RPOS(0)", "'AAAXBBB' Q"], ''), ("'AAAXBB' Q", 'FAILED'), ("'X' Q", ''),
        (["T = TABLE(); A = ARRAY(3)", "'KEY=VAL' BREAK('=') . T<'K'> '=' REM . A<2>", "OUTPUT = T<'K'> '/' A<2>"], 'KEY/VAL'), (["'12' LEN(1) $ A<1> 'X'", 'OUTPUT = A<1>'], '2'),
        (["'AB' LEN(1) @A<3>", 'OUTPUT = A<3>'], '1'), ("'10' SPAN('01') . &ANCHOR", ''), out('&ANCHOR', '10'), ('&ANCHOR = 0', ''),
        (["K = 2", "P = LEN(*K) . V", "'ABCDE' P", 'K = 4', "'ABCDE' P", 'OUTPUT = V'], 'ABCD'), (["P = *K", "'ABCDE4' P"], ''), out('DATATYPE(*K) DATATYPE(P)', 'PATTERNPATTERN'),
        ("'A' *TABLE()", '?ILLEGAL TYPE'), ("'A' LEN(*Z9) 'A'", ''), ("Z9 = -1; 'A' LEN(*Z9)", '?ILLEGAL ARGUMENT'), ("'A' *(1 / 0)", '?DIVISION BY ZERO'), ("'A' *LT(2,1)", 'FAILED'), ("'A' *LT(1,2) 'A'", ''),
        ('P = *P', ''), ("'A' P", '?MATCH TOO LONG'), ("P = *P 'A' | 'A'; 'AA' P", '?MATCH TOO DEEP'), ("'A' SUCCEED FAIL", '?MATCH TOO LONG'), out("'OK'", 'OK'),
        ('&MATCHLIMIT = 512', ''), ("DUPL('A',600) ARB 'B'", '?MATCH TOO LONG'), ('&MATCHLIMIT = 20000', ''), ("DUPL('A',100) ARB 'B'", 'FAILED'),
        ("DUPL('A',400) POS(0) ARBNO('A') RPOS(0)", '')])
    for p in ('SUCCEED FAIL', '*(DUPL("A",3) FAIL) | SUCCEED "B"'):
        t, c = prog([' &MATCHLIMIT = 8000000', " 'AAA' " + p], stop=40)
        check('RUN/STOP in a match without end', t == '?BREAK IN 20\n', (t, c.halt))


FACT = [" DEFINE('FACT(N)')", ' :(ON)', 'FACT FACT = 1', ' FACT = GT(N,1) N * FACT(N - 1) :(RETURN)', 'ON']


def t_calls(**kw):
    def p(name, src, want, more=(), **k):
        t, c = prog(src, more, **dict(kw, **k))
        check(name, t == want if isinstance(want, str) else want(t), t)
        return c
    p('FACT', FACT + [' OUTPUT = FACT(10) " " FACT(0) " " N "."'], '3628800 1 .\n')
    p('arguments and locals back', [" DEFINE('F(A,B)C,D')", " A = 1; B = 2; C = 3; D = 4; F = 5; G = 6 :(ON)", "F F = A '/' B '/' C '/' D", " A = 8; B = 8; C = 8; D = 8; G = 7 :(RETURN)", "ON OUTPUT = F('X')", " OUTPUT = F('X','Y','Z') F()", ' OUTPUT = A B C D F G'],
      'X///\nX/Y/////\n123457\n')
    p('values waiting', [" DEFINE('G(X)') :(ON)", 'G G = X X :(RETURN)', "ON OUTPUT = 'A' G('B') G(G('C')) 'D' 2 * G(1) + 1"], 'ABBCCCCD23\n')
    p('FRETURN', [" DEFINE('POSIT(N)') :(ON)", 'POSIT GT(N,0) :F(FRETURN)', ' POSIT = N :(RETURN)', 'ON OUTPUT = POSIT(3)', ' OUTPUT = "A" POSIT(-3) "B" :S(END)', ' OUTPUT = "F"', 'END'], '3\nF\n')
    p('two functions', [" DEFINE('EVEN(N)'); DEFINE('ODD(N)') :(ON)", "EVEN EVEN = EQ(N,0) 'YES' :S(RETURN)", " EVEN = ODD(N - 1) :(RETURN)", "ODD ODD = EQ(N,0) 'NO' :S(RETURN)", " ODD = EVEN(N - 1) :(RETURN)", "ON OUTPUT = EVEN(20) ' ' EVEN(13)"], 'YES NO\n')
    p('a label of its own, defined again', [" DEFINE('F(X)','L1')", ' OUTPUT = F(2)', " DEFINE('F(X,Y)', .L2)", ' OUTPUT = F(2,3) :(END)', 'L1 F = X + 1 :(RETURN)', 'L2 F = X * Y :(RETURN)', 'END'], '3\n6\n')
    p('FIB', [" DEFINE('FIB(N)') :(ON)", 'FIB FIB = LT(N,2) N :S(RETURN)', ' FIB = FIB(N - 1) + FIB(N - 2) :(RETURN)', 'ON OUTPUT = FIB(12)'], '144\n')
    p('100 deep', [" DEFINE('S(N)') :(ON)", 'S S = GT(N,0) N + S(N - 1) :(RETURN)', 'ON OUTPUT = S(100)'], '5050\n')
    p('a match in a function in a match', [" DEFINE('NEXT(C)T') :(ON)", "NEXT 'ABCDEFG' C LEN(1) . T :F(FRETURN)", ' NEXT = T :(RETURN)', "ON 'XADABCE' LEN(1) $ C *NEXT(C) . R LEN(1) . S", ' OUTPUT = C R S', " 'AXBZ' LEN(1) $ C *NEXT(C) :S(END)", ' OUTPUT = "F" T "."', 'END'], 'ABC\nF.\n')
    p('matches in matches, 5 deep', [" DEFINE('M(N)') :(ON)", "M M = 'A'", " EQ(N,0) :S(RETURN)", " DUPL('A',N) POS(0) *M(N - 1) . M :F(FRETURN)S(RETURN)", "ON 'XXA' *M(5) . Z @Y", ' OUTPUT = Z Y'], 'A3\n')
    p('errors', [' OUTPUT = F(1)'], '?NO SUCH FUNCTION: F IN 10\n')
    p('errors', [' :(RETURN)'], '?RETURN WITHOUT A CALL IN 10\n')
    p('errors', [" DEFINE('F(X)')", ' F(1)'], '?UNDEFINED LABEL: F IN 20\n')
    p('errors', [" DEFINE('SIZE(X)')"], '?IN USE: SIZE IN 10\n')
    for d in ("F", "F(X", "(X)", "F(X)Y Z)", "F(X;Y)", ""):
        p('DEFINE %r' % d, [" DEFINE('%s')" % d], '?ILLEGAL ARGUMENT IN 10\n')
    p('too many names', [" DEFINE('F(%s)')" % ','.join('V%d' % i for i in range(23))[:60], " DEFINE('G(' DUPL('A,',30) 'B)')"], '?TOO MANY NAMES IN 20\n')
    if not kw:                                      # (a collection each time: far too long)
        p('no end to it: told, then room again', [" DEFINE('F(N)') :(ON)", 'F F = F(N + 1) :(RETURN)', 'ON F(1)'], lambda t: t.startswith('?CALLS TOO DEEP IN 20\n') and '\n8000\n' in t,
          ["OUTPUT = SIZE(DUPL('A',8000))", 'BYE'], steps=200_000_000)
    p('from the prompt', FACT, lambda t: 'FACT(5)\n120\n' in t and "FACT(3)\n6\n" in t, ['OUTPUT = FACT(5)', "'X6' 'X' *FACT(3) . OUTPUT; N = FACT(3)", 'BYE'])


def t_dots():
    each('dots', [
        (["A = 'OLD'", "'KEY=VAL' BREAK('=') . A '=' 'X'", 'OUTPUT = A'], 'OLD'),              # undone: the match failed later
        (["'KEY=VAL' BREAK('=') . A '=' REM . B", "OUTPUT = A '/' B"], 'KEY/VAL'),
        (["A = 'OLD'", "'ABC' ('A' . A 'X' | 'AB' . B) 'C'", "OUTPUT = A '/' B"], 'OLD/AB'),     # undone: the way given up
        (["'ABC' (LEN(1) . A LEN(1) . B) . C", "OUTPUT = A B C"], 'ABAB'),
        ("'HELLO' LEN(2) . OUTPUT 'L' REM . OUTPUT", 'HE\nLO'),
        (["'AB' LEN(1) . A LEN(1) . A", 'OUTPUT = A'], 'B'), (["'AB' 'A' '' . A", "OUTPUT = A '.'"], '.'),
        (["P = LEN(1) . $'Q'", "'XY' P", 'OUTPUT = Q'], 'X'), (["X = 'AB'", 'X LEN(1) . X =', "OUTPUT = X"], 'B'),
        (["P = 'A' | 'B'", "Q = P P . R 'C'", "'ABBC' Q", 'OUTPUT = R'], 'B'), ("'A' 'A' . 'B'", '?NOT A VARIABLE'),
        (["D = '19.12.2026'", "NUM = SPAN('0123456789')", "D NUM . D '.' NUM . M '.' NUM . Y = Y '-' M '-' D", 'OUTPUT = D'], '2026-12-19')])


def t_gotos():
    for g, want in [(':S(A)F(B)', 'A'), (':F(B)S(A)', 'A'), (':S(A)', 'A'), (':F(B)', 'N'), (':(A)', 'A'), (': S( A ) F( B )', 'A'), (':($L)', 'A'), (":S($('A' ''))F(B)", 'A'), ('', 'N')]:
        for ok in (1, 0):
            w1 = want if ok else {':S(A)': 'N', '': 'N', ':(A)': 'A', ':($L)': 'A'}.get(g, 'B')
            t, c = prog([" L = 'A'", ' EQ(1,%d) %s' % (ok, g), " OUTPUT = 'N' :(END)", "A OUTPUT = 'A' :(END)", "B OUTPUT = 'B'", 'END'])
            check('goto %s after %d' % (g, ok), t == w1 + '\n', t)
    t, c = prog([" L = 'BAD'", ' :($L)', 'END'])
    check('a label computed, not there', t.startswith('?UNDEFINED LABEL: BAD IN 20'), t)
    t, c = prog(['LOOP N = N + 1 :(LOOP)'], stop=300)
    check('RUN/STOP', re.match(r'\?BREAK IN 10\n', t), t)
    t, c = prog([' &STLIMIT = 100', 'LOOP N = N + 1 :(LOOP)'], ['OUTPUT = N', 'BYE'])
    check('&STLIMIT', t.startswith('?STATEMENT LIMIT IN 20\n') and 'OUTPUT = N\n?STAT' in t, t)


def t_errors():
    for src, want in [([' X = 1', ' X = (1 + 2'], ') IS MISSING IN 20'), (["OUTPUT = 'A'"], 'TWO BLANKS BEFORE A STATEMENT IN 10'), ([" X = 'A"], 'A QUOTE IS MISSING IN 10'),
                      ([" X = 'A'B"], 'A BLANK IS MISSING IN 10'), ([' X = FOO(1)'], 'NO SUCH FUNCTION: FOO IN 10'), ([' &FOO = 1'], 'NO SUCH KEYWORD: FOO IN 10'),
                      (['L X = 1', 'L X = 2'], 'LABEL TWICE: L IN 20'), ([' X = 1 = 2'], 'SYNTAX IN 10'), ([' X :S(A'], 'SYNTAX IN 10'), ([' X :X(A)'], 'SYNTAX IN 10'),
                      ([' X = 1', ' X = X + LEN(1)'], 'ILLEGAL TYPE IN 20'), ([' X A = 1 :S(L)T(L)'], 'SYNTAX IN 10'), ([' ' + 'A' * 25 + ' = 1'], 'NAME TOO LONG IN 10'),
                      ([' X = A @Y@Z'], 'SYNTAX IN 10'), ([' X = *'], 'SYNTAX IN 10'), ([' X = A @ B'], 'SYNTAX IN 10'), ([' X = @1'], 'NOT A VARIABLE IN 10'), ([' X = A $ 1'], 'NOT A VARIABLE IN 10'), ([' FOO(1) = 2'], 'NO SUCH FUNCTION: FOO IN 10'), ([" DEFINE('F(X)') :(G)", 'F F = X :(RETURN)', 'G F(1) = 2'], 'NOT A VARIABLE IN 30'), ([' SIZE(1) = 2'], 'NOT A VARIABLE IN 10'), ([' X = Y<1>'], 'NOT AN ARRAY OR A TABLE IN 10'), ([' X = ' + '(' * 60 + '1'], 'TOO COMPLEX IN 10'), ([' X = - 1'], 'SYNTAX IN 10'),
                      ([' ; = 1'], 'TWO BLANKS BEFORE A STATEMENT IN 10'), (['+ X'], 'SYNTAX IN 10'), ([' &UCASE = 1'], 'NOT A VARIABLE IN 10')]:
        t, c = prog(src)
        check('error %s' % src, t.startswith('?' + want + '\n'), t)
        check('  no harm', c.halt == 'input exhausted', c.halt)
    t, c = prog([' N = 7', ' M = N / 0'], ['OUTPUT = N', 'BYE'])
    check('the variables after an error', t.startswith('?DIVISION BY ZERO IN 20\n') and 'OUTPUT = N\n7\n' in t, t)
    c = run(['A = 1 2 3 4 5 6 7 8 9 1 2 3 4 5 6 7 8 9 1 2 3 4 5 6 7 8 9 1 2 3 4 5 6 7 8 9 1 2 3 4', 'OUTPUT = SIZE(A)', 'A ' * 43, ';'.join('A' * 43), 'OUTPUT = 1'])
    check('long lines', 'SIZE(A)\n40\n' in c.text and c.text.endswith('OUTPUT = 1\n1\n'), c.text[-400:])


def t_tables(**kw):
    each('tables', [
        ('T = TABLE()', ''), ("T<'A'> = 1", ''), out("T<'A'> T<'B'> '.'", '1.'), ("T<'A'> = T<'A'> + 1", ''), out("T<'A'>", '2'), ("T<1> = 'ONE'", ''),
        out("T<1> T<'1'> '.'", 'ONE.'), ("T<'X' 'Y'> = T", ''), out("T<'XY'><1>", 'ONE'), ("T[2] = 'ABC'", ''), ("T<2> 'B' = 'ZZ'", ''), out('T<2>', 'AZZC'),
        (["N = .T<2>", '$N = 5', 'OUTPUT = T<2>'], '5'), out('DATATYPE(T)', 'TABLE'), out("T<1,2>", '?WRONG NUMBER OF INDEXES'),
        ("A = CONVERT(T,'ARRAY')", ''), out("A<1,1> A<1,2> A<2,1> A<2,2> A<4,1> A<4,2>", 'A21ONE25'), out('A<5,1>', 'FAILED'), out('A<0,1>', 'FAILED'), out('A<1,3>', 'FAILED'),
        out("CONVERT(TABLE(),'ARRAY')", 'FAILED'), out("CONVERT('12','INTEGER') + CONVERT(3,'STRING')", '15'), out("CONVERT('X','INTEGER')", 'FAILED'),
        ('B = ARRAY(5)', ''), ('B<5> = 9', ''), out("B<5> B<1> '.'", '9.'), out('B<6>', 'FAILED'), out('B<-1>', 'FAILED'), ('B<6> = 1', 'FAILED'),
        ("C = ARRAY('3,4','-')", ''), (['C<3,4> = 1', 'C<1,1> = 2', 'C<2,4> = 3', "OUTPUT = C<1,1> C<1,4> C<2,4> C<3,1> C<3,4> C<'3','4'>"], '2-3-11'), out('C<4,1>', 'FAILED'), out('C<1>', '?WRONG NUMBER OF INDEXES'),
        out("ARRAY('0')", '?ILLEGAL ARGUMENT'), out("ARRAY('A')", '?ILLEGAL ARGUMENT'), out("ARRAY(9000)", '?OUT OF MEMORY'), out('B<5>', '9')], **kw)
    src = [' T = TABLE()', 'L I = I + 1', " T<'K' I> = I * 3", ' LT(I,150) :S(L)', 'M S = S + T<"K" J>', ' J = J + 1', ' LE(J,150) :S(M)', ' OUTPUT = S', " A = CONVERT(T,'ARRAY')", ' OUTPUT = A<150,1> A<77,2>', 'END']
    t, c = prog(src, steps=100_000_000)
    check('150 entries', t == '%d\nK150231\n' % (3 * 150 * 151 // 2), t)


def t_heap():
    t_tables(before=collect_always)
    c = t_fuzz(120, 77, before=collect_always)
    check('a collection for each object', w(c, 'GCN') > 1000, w(c, 'GCN'))
    t_calls(before=collect_always)
    t_fuzz2(60, 78, before=collect_always)
    t_regex(before=collect_always)
    t_evals(before=collect_always)
    t_records(before=collect_always)
    t_memory()


def t_memory():
    words = 'THE CAT AND THE DOG AND THE BIRD THE END'
    src = [" T = TABLE()", " P = BREAK(&UCASE) SPAN(&UCASE) . W", 'L N = N + 1', " S = '%s'" % words, 'M S P = :F(NX)', ' T<W> = T<W> + 1 :(M)', 'NX LT(N,%d) :S(L)',
           " A = CONVERT(T,'ARRAY')", 'O I = I + 1', " OUTPUT = A<I,1> '=' A<I,2> :S(O)", 'END']
    want = lambda n: ''.join('%s=%d\n' % (k, words.split().count(k) * n) for k in dict.fromkeys(words.split()))
    t, c = prog([l % 3 if '%d' in l else l for l in src], before=collect_always)
    check('words, a collection each time', t == want(3), t)
    t, c = prog([l % 40 if '%d' in l else l for l in [" X = DUPL('A',%d)" % (4300 if M128 else 5500), " Y = X 'B'", ' Z = ARRAY(500,7)', '* '] + src], steps=300_000_000)
    check('words, collections by themselves', t == want(40) and w(c, 'GCN') > 1, (t, w(c, 'GCN'), c.halt))
    t, c = prog([' &MAXLNGTH = 6000', 'L A = A DUPL("X",100) :(L)'], ['OUTPUT = SIZE(A)', 'BYE'])
    check('&MAXLNGTH in a loop', t.startswith('?TEXT TOO LONG IN 20\n') and '\n6000\n' in t, t)
    t, c = prog([' T = TABLE()', 'L I = I + 1', ' T<I> = DUPL("X",900) :(L)'], ['OUTPUT = I SIZE(T<3>)', 'T =', "X = DUPL('A',8000)", "OUTPUT = SIZE(X)", 'BYE'])
    check('full: told, then room again', t.startswith('?OUT OF MEMORY IN 30\n') and re.search(r'\n1[5-9]900\n', t) and '\n8000\n' in t, t)
    t, c = prog(['L I = I + 1', ' $("V" I) = I :(L)'], ['OUTPUT = V9 I', 'BYE'], steps=200_000_000)
    check('full of variables', '?OUT OF MEMORY IN 20\n' in t and re.search(r'\n9\d{3,4}\n', t), t)


def t_files():
    st = b'THE CAT\rA DOG  \r\rLAST'
    d = lambda: Disk({b'ST': ('S', st), b'UF': ('U', b'ONE\r\nTWO\r\n'), b'LF': ('S', b'ONE\nTWO\n'), b'BIG': ('S', b'0123456789' * 250 + b'\rEND\r')})
    t, c = prog([" INPUT(.L,'ST') :F(NO)", 'R OUTPUT = "[" L "]" :S(R)', ' OUTPUT = "DONE"', 'NO', 'END'], disk=d())
    check('a file read', t == '[THE CAT]\n[A DOG  ]\n[]\n[LAST]\nDONE\n', t)
    t, c = prog([' &TRIM = 1', " INPUT(.L,'ST') :F(NO)", 'R OUTPUT = "[" L "]" :S(R)', 'NO', 'END'], disk=d())
    check('&TRIM', t == '[THE CAT]\n[A DOG]\n[]\n[LAST]\n', t)
    for f in ('UF', 'LF'):
        t, c = prog([" INPUT(.L,'%s')" % f, 'R OUTPUT = "[" L "]" :S(R)', 'END'], disk=d())
        check(f, t == '[ONE]\n[TWO]\n', t)
    t, c = prog([" INPUT(.L,'BIG')", 'R S = SIZE(L) :F(END)', ' OUTPUT = S :(R)', 'END'], disk=d())
    check('a long line in pieces', t == '1000\n1000\n500\n3\n', t)
    t, c = prog([" INPUT(.L,'NONE') :F(NO)", ' OUTPUT = "?" :(END)', 'NO OUTPUT = "NOT THERE"', 'END'], disk=d())
    check('not there: fails', t == 'NOT THERE\n', t)
    t, c = prog([" INPUT(.L,'9:ST')"], disk=d())
    check('no drive', t == '?NO DRIVE IN 10\n', t)
    k = d()
    t, c = prog([" INPUT(.IN,'ST')", " OUTPUT(.OUT,'NEW')", 'L X = IN :F(E)', " X 'CAT' = 'COW'", ' OUT = X :(L)', 'E ENDFILE(.OUT)', " INPUT(.IN,'NEW')", 'R OUTPUT = IN :S(R)', ' OUT = 5', ' OUTPUT = OUT', 'END'], disk=k)
    check('one file into another', k.files.get(b'NEW') == ('S', b'THE COW\rA DOG  \r\rLAST\r') and t == 'THE COW\nA DOG  \n\nLAST\n5\n', (t, k.files.get(b'NEW')))
    t, c = prog([" OUTPUT(.O,'ST')", " O = 'OVER'", 'END'], disk=k)
    check('written over', k.files[b'ST'] == ('S', b'OVER\r'), (t, k.files[b'ST']))
    t, c = prog([" OUTPUT(.O,'ST','A')", " O = 'MORE'", " OUTPUT(.P,'UF','A')", ' P = 3', " OUTPUT(.Q,'FRESH','A')", ' Q = 1', " OUTPUT(.R,'U2,U')", ' R = 2'], disk=k)
    check('at the end of one', k.files[b'ST'] == ('S', b'OVER\rMORE\r') and k.files[b'UF'] == ('U', b'ONE\r\nTWO\r\n3\r') and k.files.get(b'FRESH') == ('S', b'1\r') and k.files.get(b'U2') == ('U', b'2\r'), (t, k.files))
    t, c = prog([" OUTPUT(.O,'LONG')", 'L N = N + 1', ' O = N ". " DUPL("X",N)', ' LT(N,60) :S(L)', 'END'], disk=k)
    check('several buffers', k.files[b'LONG'][1] == b''.join(b'%d. ' % n + b'X' * n + b'\r' for n in range(1, 61)), t)
    t, c = prog([" INPUT(.A,'ST')", " INPUT(.B,'UF')", " INPUT(.C,'LF')", " INPUT(.D,'BIG')", " INPUT(.E,'ST')"], disk=k)
    check('five files', t == '?TOO MANY FILES IN 50\n', t)
    t, c = prog([" INPUT(.A,'ST')", ' OUTPUT = A', ' DETACH(.A)', ' A = 7', ' OUTPUT = A', " INPUT(.A,'UF')", ' OUTPUT = A', 'END'], ["INPUT(.B,'LF')", 'OUTPUT = A', 'OUTPUT = B', 'OUTPUT = B', 'DIR', 'OUTPUT = B', 'BYE'], disk=k)
    check('DETACH; a closed one after the run', t.startswith('OVER\n7\nONE\n') and 'OUTPUT = A\nFAILED\nOUTPUT = B\nONE\nOUTPUT = B\nTWO\n' in t and t.rstrip().endswith('OUTPUT = B\nFAILED\nBYE\n<CLR>'), t)
    t, c = prog(['L X = INPUT :F(D)', ' OUTPUT = "<" X ">" :(L)', 'D OUTPUT = "OUT"', 'END'], ['ONE', '', 'TWO X', '.', 'BYE'])
    check('typed lines, a . the end', 'ONE\n<ONE>\n\n<>\nTWO X\n<TWO X>\n.\nOUT\n' in t, t)
    t, c = prog([" INPUT(.L,'ST')", ' OUTPUT(.L)', " L = 'SCREEN'", 'END'], disk=k)
    check('OUTPUT(.L): the screen', t == 'SCREEN\n', t)
    t, c = prog(['END'], ["OUTPUT(.O,'PF')", "O = 'FIRST'", "O = 'SECOND'", "10 X = 'A LINE TYPED OVER WHAT WAITED'", '20 Y = 5', "O = 'NOT IN IT'", 'BYE'], disk=k)
    check('open at the prompt, then a line typed', k.files.get(b'PF') == ('S', b'FIRST\rSECOND\r'), (t, k.files.get(b'PF')))


def t_editor():
    d = Disk({b'P.SNO': ('U', b"* A PROGRAM\r        X = 'HI'\rL       OUTPUT = X\rEND\r")})
    c = run(['LOAD"P"', 'LIST', 'RUN', 'OUTPUT = X', 'SAVE"Q"', 'DIR', 'DIR *', 'OUTPUT = X', '15  X = 2', 'OUTPUT = X "."', 'LIST 10-20', 'RENUM', 'LIST', 'NEW', 'RUN', 'HELP', 'LOAD"NONE"', 'BYE'], disk=d)
    t = c.text
    check('LOAD, LIST', "10 * A PROGRAM\n20         X = 'HI'\n30 L       OUTPUT = X\n40 END\n" in t, t[:1500])
    check('RUN', 'RUN\nHI\n\nREADY.\nOUTPUT = X\nHI\n' in t, t)
    check('SAVE: the same bytes', d.files.get(b'Q.SNO', (0, 0))[1] == d.files[b'P.SNO'][1], d.files.get(b'Q.SNO'))
    check('SAVE and DIR keep the variables', t.count('OUTPUT = X\nHI\n') == 2, t[-3000:])
    check('a line typed: none', 'OUTPUT = X "."\n.\n' in t, t[-2500:])
    check('RENUM', '20  X = 2\n' in t, t[-2500:])
    check('HELP', 'CONVERT(T' in t)
    check('LOAD: not there', '62,FILE NOT FOUND' in t, t[-600:])
    check('BYE', c.halt == 'returned', c.halt)
    c = run([], disk=d, args='P /R')
    check('SNOBOL P /R', c.text.endswith('HI\n\nREADY.\n'), c.text[-200:])
    for a in ('"P.SNO",U /R', 'P.SNO /R', 'P /D8 /R', 'P /R /D8'):
        c = run([], disk=d, args=a)
        check('SNOBOL ' + a, c.text.endswith('HI\n\nREADY.\n'), c.text[-200:])
    c = run([], disk=d, args='NONE /R')
    check('SNOBOL NONE /R', '62,FILE NOT FOUND' in c.text and c.halt == 'input exhausted', c.text[-200:])
    c = run([], disk=d, args='"P.SNO",U')
    check('opened from Bench', 'LINES' in c.text and c.halt == 'input exhausted', c.text[-200:])
    hl = [l for l in __import__('sbuild').HELP.split('\n')]
    check('HELP fits', max(map(len, hl)) <= 39 and len(hl) < 26, (max(map(len, hl)), len(hl)))


def t_time():
    """TIME(), a day's end between; the text benchmark (../benchmarks/text.sno)"""
    clk = lambda v: lambda c: c.mem.__setitem__(slice(0xA0, 0xA3), v.to_bytes(3, 'big'))
    src = [' T = TIME()', 'L N = N + 1', ' LT(N,300) :S(L)', " T = TIME() - T", ' OUTPUT = GT(T,0) LT(T,600) "GOOD"', 'END']
    for v in (0, 70000):
        t, c = prog(src, before=clk(v))
        check('TIME() from %d' % v, t == 'GOOD\n', t)
    w = lambda c, a: c.mem[a] + 256 * c.mem[a + 1]
    for v in range(1, 256, 23):                     # the variables' chains empty at RUN, whatever the clock
        t, c = prog([' OUTPUT = "GOOD"', 'END'], before=clk(0x010000 + v))
        bad = [h for h in (w(c, SYM['HEADS'] + i) for i in range(0, 128, 2)) if h and not w(c, SYM['VBOT']) <= h < 0xBF00]
        check('chains, RUN at clock %d' % v, t == 'GOOD\n' and not bad, (t, bad[:3]))
    def midnight(c):                                # 50 jiffies before it, then 100 after it
        clk(5184000 - 5000)(c)
        st, n = c.mpu.step, [0]
        def step():
            if c.mpu.pc == SYM['f_time']:
                n[0] += 1
                clk(5184000 - 50 if n[0] == 1 else 100)(c)
            st()
        c.mpu.step = step
    t, c = prog([' T = TIME()', " OUTPUT = TIME() - T"], before=midnight)
    check('over midnight', t in ('150\n', '151\n'), t)
    t, c = prog(open(os.path.join(D, '..', 'benchmarks', 'text.sno')).read().rstrip('\n').split('\n'))
    check('text.sno', re.match(r'TEXT 300 WORDS, 90 THE, IN \d+ JIFFIES\n', t), t)


def t_engine():
    """the engine as sbuild.py translates it: the same bytes as ca65 makes"""
    import shutil, subprocess, tempfile, sbuild
    if not shutil.which('ca65'):
        print('  (no ca65: not compared)')
        return
    with tempfile.TemporaryDirectory() as td:
        f = lambda n: os.path.join(td, n)
        open(f('a.s'), 'w').write('RX_ZP = $3A\nRX_ONCE = 1\n .segment "CODE"\n .include "regex.inc"\n')
        open(f('a.cfg'), 'w').write('MEMORY { M: start=$2000, size=$1000, file=%O; B: start=$4000, size=$1000, file=""; }\n'
                                    'SEGMENTS { CODE: load=M, type=ro; BSS: load=B, type=bss; }\n')
        subprocess.check_call(['ca65', '-I', os.path.join(D, '..', '..', 'common'), '-o', f('a.o'), f('a.s')])
        subprocess.check_call(['ld65', '-C', f('a.cfg'), '-o', f('a.bin'), f('a.o')])
        want = open(f('a.bin'), 'rb').read()
    names, code, var = sbuild.regex(0x4000)
    got, _ = sbuild.Assembler(0x2000).assemble('RX_ZP = $3A\n' + names + code)
    check("regex.inc: ca65's bytes", bytes(got) == want, (len(got), len(want), next((i for i, (a, b) in enumerate(zip(got, want)) if a != b), None)))


def t_regex(**kw):
    """tools/regex_test.py's cases through REGEX(...), against Python's re; then by hand"""
    sys.path.insert(0, os.path.join(D, '..', '..', 'tools'))
    from regex_test import CASES, DIFFER, pet, expected
    code = lambda s: pet(s).replace(b'\r', b'\1').replace(b'\n', b'\2').replace(b'\t', b'\3')
    good, bad = [], []
    for c in CASES:
        (bad if expected(*c) in ('error', 'steps', 'stack') else good).append(c)
    src = [' &MATCHLIMIT = 100000', " INPUT(.L,'CASES')", ' A = CHAR(1) CHAR(2) CHAR(3)', ' B = CHAR(13) CHAR(10) CHAR(9)', 'N P = REPLACE(L,A,B) :F(END)', ' T = REPLACE(L,A,B)',
           ' T @S REGEX(P) @E :F(NO)', " OUTPUT = S '-' E :(N)", "NO OUTPUT = 'NO' :(N)", 'END']
    file = lambda cs: {b'CASES': ('S', b''.join(code(p) + b'\r' + code(x) + b'\r' for p, x in cs))}
    t, c = prog(src, disk=file(good), steps=400_000_000, **kw)
    for case, got in zip(good, t.split('\n') + [''] * len(good)):
        e = expected(*case)
        check('regex %r on %r' % case, got == ('NO' if e is None else '%d-%d' % e[0]), got)
    check('as many answers as cases', len(t.strip('\n').split('\n')) == len(good), t[-300:])
    for case in bad:
        t, c = prog(src, disk=file([case]), steps=400_000_000, **kw)
        want = {'error': r'\?REGEX: .* AT \d+ IN 70\n$', 'steps': r'\?MATCH TOO LONG IN 70\n$', 'stack': r'\?MATCH TOO DEEP IN 70\n$'}[expected(*case)]
        check('regex %r' % (case,), re.match(want, t), t)
    each('regex', [
        out("REGEX('(A')", '?REGEX: ) MISSING AT 3'), out("REGEX('A)')", '?REGEX: NO ( FOR ) AT 2'), out("REGEX('*')", '?REGEX: NOTHING TO REPEAT AT 1'), out("REGEX('A**')", '?REGEX: REPEATED TWICE AT 3'),
        out("REGEX('[A')", '?REGEX: ] MISSING AT 1'), out("REGEX('[Z-A]')", '?REGEX: RANGE BACKWARDS AT 1'), out(r"REGEX('\Q')", '?REGEX: UNKNOWN \\ AT 1'),
        out("REGEX(DUPL('(A)',10))", '?REGEX: MORE THAN 9 ( ) AT 28'), out("REGEX(DUPL('A',200))", '?REGEX: TOO LONG AT 113'), out("REGEX(DUPL('(?:',8))", '?REGEX: ( ) TOO DEEP AT 22'),
        out(r"REGEX('\1')", '?REGEX: NO SUCH GROUP AT 1'), out("REGEX(DUPL('A',256))", '?ILLEGAL ARGUMENT'),
        (["P = REGEX('A+')", "'XXAAAB' P . Y REGEX('[A-C]') . Z", 'OUTPUT = Y "," Z'], 'AAA,B'), ("'AAAB' REGEX('A+') 'AB'", 'FAILED'), ("'AAAB' REGEX('A+?') 'AAB'", ''),       # one way only
        (["Q = REGEX('[0-9]+')", "R = REGEX('[A-Z]+')", "'12AB34CD' Q . A R . B Q . C R . D", "OUTPUT = D C B A"], 'CD34AB12'), (["'AB12' ARB . X Q", 'OUTPUT = X'], 'AB'),
        ("'AXB' 'A' REGEX('^X')", 'FAILED'), ("'XB' REGEX('^X')", ''), (r"'AB' 'A' REGEX('\bB')", 'FAILED'), ("'ABC' REGEX('B$')", 'FAILED'), (["'ABC' REGEX('$') @N", 'OUTPUT = N'], '3'),
        (["L = DUPL('A',300) '12' DUPL('B',300)", r"L REGEX('\bA')", r"L 'A' REGEX('^A')"], 'FAILED'), (['L Q . X @N', 'OUTPUT = X "," N'], '12,302'), ("L REGEX('B*')", ''), ("L POS(302) REGEX('B*')", '?MATCH TOO DEEP'), (r"L POS(302) REGEX('(B{60})\1\1\1B{13}')", '?TEXT TOO LONG'), (r"L POS(302) REGEX('(B{60})\1\1\1B{12}')", ''), ("L POS(500) REGEX('B*$')", ''),
        (["L POS(1) REGEX('A{3}') @N", 'OUTPUT = N'], '4'), (["K = '[0-9]'", "'A7' REGEX(*K) . X", 'OUTPUT = X'], '7'),
        ('&MATCHLIMIT = 512', ''), ("DUPL('A',60) POS(0) REGEX('A*A*A*B')", '?MATCH TOO LONG'), ("DUPL('A',200) REGEX('B')", 'FAILED'), ('&MATCHLIMIT = 0', ''), ("'A' REGEX('A')", '?MATCH TOO LONG'), ('&MATCHLIMIT = 20000', ''), ("'A' REGEX('A')", ''),
        (["'ON 2026-12-28.' REGEX('([0-9]+)-([0-9]+)(X)?',.G) . D", "OUTPUT = D ',' G<1> ',' G<2> ',' G<3> ','"], '2026-12,2026,12,,'), ('OUTPUT = G<4>', 'FAILED'), (["K = '[A-Z](.)'", "'.AB' REGEX(*K,.H)", 'OUTPUT = H<1>'], 'B'),
        (["'AB' REGEX('A',.H)", 'OUTPUT = DATATYPE(H)'], 'ARRAY'), ('OUTPUT = H<1>', 'FAILED'), (["H = 5", "'AB' REGEX('(C)',.H)"], 'FAILED'), ('OUTPUT = H', '5'), (["T = TABLE()", "'AB' REGEX('(.)(.)',.T<'K'>)", "K = T<'K'>", 'OUTPUT = K<2> K<1>'], 'BA'),
        (["'AB' REGEX('((A)(B))',.H)", 'OUTPUT = H<1> H<2> H<3>'], 'ABAB'), (["'AB' REGEX('(B)','H')", 'OUTPUT = H<1>'], 'B'), (["(DUPL('-',300) 'KEY=VAL') REGEX('([A-Z]+)=([A-Z]+)',.H) . X", "OUTPUT = H<1> H<2> X"], 'KEYVALKEY=VAL'),
        (["S = 'A1B2C3'", "S REGEX('([A-Z])([0-9])',.H) = H<2>", 'OUTPUT = S'], '1B2C3'), ("'AB' REGEX('A',1.5)", '?NOT A VARIABLE'),
        out("DATATYPE(REGEX(''))", 'PATTERN'), ("'A' REGEX('')", ''), ("'' REGEX('A*')", '')], **kw)
    t, c = prog([" &MATCHLIMIT = 8000000", " DUPL('A',100) REGEX('A*A*B')"], stop=20)
    check('RUN/STOP between the starts', t == '?BREAK IN 20\n', t)
    c = run(["X = 'A" + '\xba' + "2" + '\xc0' + "' ", "'BAAA' REGEX(X) . Y", 'OUTPUT = Y'])           # the keys for { }
    check('SHIFT and @, *', c.text.endswith('OUTPUT = Y\nAA\n'), c.text[-200:])


def t_dir():
    d = lambda: Disk({b'ONE.SNO': ('S', bytes(300)), b'TWO WORDS': ('P', bytes(3)), b'BIG': ('U', bytes(254 * 300)), b'LAST.SNO': ('U', b'X')})
    src = lambda n: [" INPUT(.D,'%s')" % n, 'L OUTPUT = D :S(L)', ' OUTPUT = "END"', ' OUTPUT = D :S(L)', 'END']
    t, c = prog(src('$'), disk=d())
    check('$', t == 'ONE.SNO,SEQ,2\nTWO WORDS,PRG,1\nBIG,USR,300\nLAST.SNO,USR,1\nEND\n', t)
    t, c = prog(src('$:*.SNO'), disk=d())
    check('$:*.SNO', t == 'ONE.SNO,SEQ,2\nLAST.SNO,USR,1\nEND\n', t)
    t, c = prog(src('8:$:*.SNO'), disk=d())
    check('8:$:*.SNO', t == 'ONE.SNO,SEQ,2\nLAST.SNO,USR,1\nEND\n', t)
    t, c = prog(src('$:NO*'), disk=d())
    check('none', t == 'END\n', t)
    t, c = prog(src('$'), disk=Disk({b'FILE%d' % i: ('S', bytes(i * 200)) for i in range(60)}), before=collect_always)
    check('60 files, collecting', t == ''.join('FILE%d,SEQ,%d\n' % (i, (i * 200 + 253) // 254) for i in range(60)) + 'END\n', t)
    t, c = prog([" OUTPUT(.D,'$')"], disk=d())
    check('not to write', t == '?ILLEGAL ARGUMENT IN 10\n', t)
    t, c = prog([" INPUT(.D,'9:$')"], disk=d())
    check('no drive', t == '?NO DRIVE IN 10\n', t)
    t, c = prog([" INPUT(.D,'$')", ' OUTPUT = D', " INPUT(.F,'LAST.SNO')", ' OUTPUT = F', ' OUTPUT = D', ' DETACH(.D)', " INPUT(.D,'LAST.SNO')", ' OUTPUT = D'], disk=d())
    check('beside a file', t == 'ONE.SNO,SEQ,2\nX\nTWO WORDS,PRG,1\nX\n', t)


def t_evals(**kw):
    """EVAL and CODE"""
    each('evals', [
        out("EVAL('2 * (3 + 4)') + 1", '15'), out('EVAL("' + "'A' 'B'" + '") "C"', 'ABC'), out("EVAL('') 'E'", 'E'), out("EVAL('  7  ')", '7'), out('EVAL(12)', '12'), out("EVAL('2 +* 3')", 'FAILED'), out("EVAL('1 2)')", 'FAILED'),
        out("EVAL('X = 3')", 'FAILED'), out("EVAL('1;2')", 'FAILED'), out("EVAL('NOPE(1')", 'FAILED'), out("EVAL('&NOPE')", 'FAILED'), out("EVAL('9999999')", 'FAILED'), out("EVAL('GT(1,2)')", 'FAILED'), out("EVAL('GT(2,1)') 'Y'", 'Y'),
        out("EVAL('(((((((((1)))))))))')", '1'), out("EVAL('" + '(' * 60 + "1')", 'FAILED'), out("EVAL('NOFN(1)')", '?NO SUCH FUNCTION: NOFN'), out("EVAL('1 / 0')", '?DIVISION BY ZERO'), out('EVAL(TABLE())', '?ILLEGAL TYPE'),
        (['N = 4', """P = EVAL("LEN(*N) . X 'E'")""", "'ABCDEF' P", 'OUTPUT = X'], 'ABCD'), (['N = 2', "'ABEE' P", 'OUTPUT = X'], 'AB'), out("""EVAL("EVAL('N * 2') + EVAL(N)")""", '6'), (["EVAL('.Q') = 1"], '?NOT A VARIABLE'), (["$EVAL('.Q') = 8", 'OUTPUT = Q'], '8'),
        (["V = 'N * N'", "'AABAA' 'B' @N *EQ(EVAL(V),9) 'A'", 'OUTPUT = N'], '3'), (["P = *EVAL('SPAN(\"' C '\")') . X", "C = 'B'", "'ABBA' P", 'OUTPUT = X'], 'BB'),
        (["""P = EVAL("*EQ(SIZE('ABC'),N) 'A'")""", "'BA' P", 'OUTPUT = "HERE"'], 'HERE'),
        ('C = CODE(" OUTPUT = 5")', ''), out('DATATYPE(C)', 'CODE'), ('Z = 1 :<C>', '5'), ('Z = 1 :<Z>', '?ILLEGAL TYPE'), ("Z = CODE(' X = = 1')", 'FAILED'), ("Z = CODE(' X = 1 :(')", 'FAILED'), ("Z = CODE('A X = 1;B X = ')", ''), ("Z = GT(1,2) :S<C>F<C>", '5'), ('Z = 1 :<C', '?SYNTAX'), ('Z = 1 :<C)', '?SYNTAX')], **kw)
    e = [('CODE with labels', [" C = CODE('L OUTPUT = N; N = LT(N,3) N + 1 :S(L)F(BACK)')", ' N = 1 :<C>', 'BACK OUTPUT = "BACK" N', 'END'], '1\n2\n3\nBACK3\n'),
         ('CODE: the end', [" C = CODE(' OUTPUT = 1')", ' :<C>', ' OUTPUT = 2', 'END'], '1\n'),
         ('CODE: END in it', [" C = CODE(' OUTPUT = 1 :(END);END')", ' :<C>', 'END'], '1\n'),
         ('a label again: the new one', ['L OUTPUT = "OLD" :(NX)', "NX CODE('L OUTPUT = ' QQ ';" + ' :(END)' + "') :F(BAD)S(L)", "BAD OUTPUT = 'BAD'", 'END'], 'OLD\n\n'),
         ('a wrong text leaves the label', ['L N = N + 1', " GT(N,1) :S(END)", ' OUTPUT = "L"', " CODE('L X = 1; Y = = 2') :S(END)F(L)", 'END'], 'L\n'),
         ('a function made', [" DEFINE('SQ(N)')", " CODE('SQ SQ = N * N :(RETURN)')", ' OUTPUT = SQ(12)', " CODE('SQ SQ = N + N :(RETURN)')", ' OUTPUT = SQ(12)', 'END'], '144\n24\n'),
         ('recursion through EVAL', [" DEFINE('F(N)') :(GO)", "F F = LE(N,1) 1 :S(RETURN)", ' F = N * EVAL("F(N - 1)") :S(RETURN)F(FRETURN)', 'GO OUTPUT = F(9)', 'END'], '362880\n'),
         ('a function fails in it', [" DEFINE('F(N)') :(GO)", "F :(FRETURN)", 'GO OUTPUT = EVAL("F(1)") :S(END)', ' OUTPUT = "FAILS"', 'END'], 'FAILS\n'),
         ('a pattern kept', [' I = I + 1', """ P = EVAL("'A' *EQ(I," 1 + 1 ") 'B'")""", " X = DUPL('X',3000)", " X = DUPL('Y',3000)", " X = DUPL('X',3000)", " X = DUPL('Y',3000)", ' I = 2', " 'CAB' P :F(END)", " OUTPUT = 'YES'", 'END'], 'YES\n'),
         ('the code that runs loses its name', [""" C = CODE(' C = ;K I = I + 1; X = DUPL("A",2000) LT(I,30) :S(K)F(BACK)') :<C>""", 'BACK OUTPUT = "BACK" I', 'END'], 'BACK30\n')]
    for name, src, want in e:
        t, c = prog(src, steps=200_000_000, **kw)
        check(name, t == want, (t, c.halt))
    rnd = random.Random(7)                          # sums: EVAL's as the program's own
    def gen(d):
        k = rnd.randrange(8 if d else 3)
        if k < 3: return str(rnd.randint(0, 40)) if k else 'V%d' % rnd.randrange(3)
        if k == 3: return '(' + gen(d - 1) + ')'
        if k == 4: return "SIZE('" + 'Z' * rnd.randint(0, 9) + "' " + gen(d - 1) + ')'
        return gen(d - 1) + rnd.choice([' + ', ' - ', ' * ', ' ']) + gen(d - 1)
    es = [gen(3) for _ in range(60)]
    es = [x for x in es if len(x) < 60]
    each('evals', [('V0 = 3', ''), ('V1 = 14', ''), ('V2 = -6', '')] + [('OUTPUT = IDENT(EVAL("%s") "",%s "") "SAME"' % (x, x) if len(x) < 32 else 'S = "%s"' % x, 'SAME' if len(x) < 32 else '') for x in es if '*' not in x or len(x) < 14], **kw)
    if kw:
        return
    # 5000 EVALs, and codes: nothing is left behind
    left = " X = 'A'; A = REVERSE('ABC')"
    t, c = prog([' I = 1', "L N = N + EVAL('I + ' I) - 2 * I", ' I = LT(I,5000) I + 1 :S(L)', ' OUTPUT = N I', 'END'], steps=2_000_000_000)
    check('5000 EVALs', t == '05000\n' and w(c, 'GCN') > 5, (t, w(c, 'GCN'), c.halt))
    v = w(c, 'VBOT')
    t, c = prog([' I = 1', "L N = N + EVAL('I + ' I) - 2 * I", ' I = LT(I,5) I + 1 :S(L)', ' OUTPUT = N I', 'END'])
    check('  no more variables than after 5', v == w(c, 'VBOT'), (v, w(c, 'VBOT')))
    t, c = prog([' I = 1', """L P = EVAL("LEN(*I) . X 'B' *GT(I,0)")""", " 'AB' P", " CODE('K N = N + ' I ' :(M)') :S(K)F(END)", 'M I = LT(I,600) I + 1 :S(L)', ' OUTPUT = N X', 'END'], steps=2_000_000_000)
    check('600 patterns and codes', t == '180300A\n', (t, c.halt))
    t, c = prog(["L C = CODE(' OUTPUT = 1') ; T = T DUPL('.',50) ; $('V' SIZE(T)) = T :(L)"], steps=400_000_000)
    check('full: told', t.startswith('?OUT OF MEMORY IN 10') or t.startswith('?TEXT TOO LONG'), (t, c.halt))
    t, c = prog([' A = ARRAY(900)', 'L I = I + 1', " A<I> = CODE(' X = X + 1 ; OUTPUT = X') :S(L)"], ['OUTPUT = (I - 1) DATATYPE(A<3>)', 'I = 1 :<A<7>>', 'A =', "OUTPUT = EVAL('SIZE(DUPL(1,5000))')"], steps=800_000_000)
    check('full of codes: told, then room again', '?OUT OF MEMORY IN 30' in t and 'CODE\nI = 1 :<A<7>>\n1\n' in t and '\n5000\n' in t, t)
    t, c = prog([" X = EVAL(DUPL('1 + ',2000) '1')", ' OUTPUT = X', " X = EVAL(DUPL('1 + ',1000) '1')", ' OUTPUT = X'], steps=400_000_000)
    check('a long one', t.endswith('1001\n') or 'MEMORY' in t, t)
    def nmi(c):                                     # RUN/STOP + RESTORE while it compiles: no variables, all well
        st = c.mpu.step
        def step():
            if c.mpu.pc == SYM['elem'] and c.mem[SYM['EVF']]:
                c.mpu.step = st
                c.mpu.pc = SYM['nmrepl']
            st()
        c.mpu.step = step
    c = run(['X = 5', "OUTPUT = EVAL('2 + 3')", 'OUTPUT = "[" X "]"', "OUTPUT = EVAL('2 + 3')", 'BYE'], before=nmi)
    check('RESTORE in an EVAL', c.halt == 'returned' and '"]"\n[]\n' in c.text and c.text.count('\n5\n') == 1, (c.text[-300:], c.halt))


def t_records(**kw):
    """DATA"""
    each('records', [
        (["DATA('NODE(VALUE,NEXT)')", "A = NODE(1,NODE('TWO'))", 'OUTPUT = VALUE(A) VALUE(NEXT(A))'], '1TWO'), out('DATATYPE(A) DATATYPE(NEXT(NEXT(A)))', 'NODESTRING'), (["VALUE(NEXT(A)) = 'ZWEI'", 'OUTPUT = VALUE(NEXT(A))'], 'ZWEI'),
        (["'ABC' LEN(2) . VALUE(A)", 'OUTPUT = VALUE(A)'], 'AB'), (["VALUE(A) 'B' = 'X'", 'OUTPUT = VALUE(A)'], 'AX'), (["VALUE(A) 'A'", 'OUTPUT = "IN"'], 'IN'), (['VALUE(NEXT(A)) = ARRAY(3)', 'B = VALUE(NEXT(A))', 'B<2> = 5', 'C = VALUE(NEXT(A))', 'OUTPUT = C<2>'], '5'),
        (['$.VALUE(A) = 7', 'OUTPUT = VALUE(A) + 1'], '8'), (["'ABC' 'B' @VALUE(A)", 'OUTPUT = VALUE(A)'], '2'), (["'ABC' 'B' $ VALUE(A) 'X'"], 'FAILED'), out('VALUE(A)', 'B'), (['F = .NEXT(A)', '$F = 3', 'OUTPUT = NEXT(A)'], '3'), (['VALUE(A) =', 'OUTPUT = "." VALUE(A) "."'], '..'),
        (["DATA('PAIR(NEXT,LEFT)')", 'P = PAIR(3,4)', 'OUTPUT = NEXT(P) LEFT(P) NEXT(A)'], '343'), out('LEFT(A)', '?ILLEGAL TYPE'), out("VALUE('X')", '?ILLEGAL TYPE'), out('VALUE()', '?ILLEGAL TYPE'), ("VALUE('X') = 1", '?ILLEGAL TYPE'), ('NODE(1) = 1', '?NOT A VARIABLE'),
        ("DATA('SIZE(A)')", '?IN USE: SIZE'), ("DATA('Q(LEN)')", '?IN USE: LEN'), ("DATA('Q')", '?ILLEGAL ARGUMENT'), ("DATA('(A)')", '?ILLEGAL ARGUMENT'), (["DATA('EMPTY()')", 'OUTPUT = DATATYPE(EMPTY())'], 'EMPTY'), out('A', 'NODE'), out('A ""', 'NODE'), out('A "X"', '?ILLEGAL TYPE'), (['B = A', 'IDENT(A,B)'], ''), ('IDENT(NODE(1),NODE(1))', 'FAILED'),
        (['N = NODE(1,2,3)', 'OUTPUT = VALUE(N) NEXT(N)'], '12'), (['N = NODE(,2)', 'OUTPUT = "." VALUE(N) NEXT(N)'], '.2'), (["DATA('NODE(A1,A2)')", 'OUTPUT = A2(NODE(1,2)) VALUE(A)'], '2'), (["DATA(' small ( one , two ) ')", 'OUTPUT = TWO(SMALL(8,9)) DATATYPE(SMALL())'], '9SMALL'),
        (["DATA('BIG(" + ','.join('F%d' % i for i in range(1, 16)) + ")')", 'B = BIG(1,2,3,4,5,6,7,8,9,10,11,12,13,14,15)', 'OUTPUT = F1(B) F8(B) F15(B)'], '1815'), (["T = TABLE()", 'T<A> = 1'], '?ILLEGAL TYPE'), (["DEFINE('NEXT(X)')", 'OUTPUT = NEXT(1)'], '?UNDEFINED LABEL: NEXT')], **kw)
    n = 40 if kw else 300
    t, c = prog([" DATA('CELL(HEAD,TAIL)')", 'L I = LT(I,%d) I + 1 :F(ROUND)' % n, " LIST = CELL(I,LIST)", " X = DUPL('X',100) I :(L)", 'ROUND P = LIST', 'M S = S + HEAD(P)', ' P = DIFFER(TAIL(P)) TAIL(P) :S(M)', ' OUTPUT = S', 'END'], steps=800_000_000, **kw)
    check('a list of %d' % n, t == '%d\n' % (n * (n + 1) // 2), (t, c.halt))
    t, c = prog([" DATA('CELL(HEAD,TAIL)')", 'L I = LT(I,%d) I + 1 :F(END)' % (3 * n), ' A = CELL(I) ; TAIL(A) = A', " X = DUPL('X',100) I :(L)", 'END'], ['OUTPUT = HEAD(TAIL(TAIL(A)))'], steps=800_000_000, **kw)
    check('rings go when nothing has them', '\n%d\n' % (3 * n) in t, (t, c.halt))


def t_args():
    """&ARG; RUN "NAME" with more behind it"""
    d = lambda: Disk({b'P.SNO': ('U', b" OUTPUT = '[' &ARG ']'\rEND\r"), b'W.SNO': ('U', b" INPUT(.L,&ARG) :F(NO)\rM OUTPUT = L :S(M)F(END)\rNO OUTPUT = 'NO'\rEND\r"), b'STORY.TXT': ('S', b'ONE\rTWO\r')})
    for a, want in (('P /R', ''), ('P STORY.TXT', 'STORY.TXT'), ('P   A B  C', 'A B  C'), ('P /R A /R', 'A /R'), ('P /D8 X', 'X'), ('P /X', '/X'), ('P "A B",S', '"A B",S'), ('"P.SNO",U X', 'X'), ('P ' + 'Y' * 74, 'Y' * 74)):
        c = run([], disk=d(), args=a)
        check('SNOBOL ' + a, c.text.endswith('[%s]\n\nREADY.\n' % want), c.text[-200:])
    c = run([], disk=d(), args='W STORY.TXT')
    check('SNOBOL W STORY.TXT', c.text.endswith('ONE\nTWO\n\nREADY.\n'), c.text[-200:])
    words = open(os.path.join(D, 'examples', 'words.sno')).read().replace('\n', '\r').encode()
    c = run([], disk={b'WORDS.SNO': ('U', words), b'STORY.TXT': ('S', b'ONE TWO ONE\r')}, args='WORDS STORY.TXT')
    check('SNOBOL WORDS STORY.TXT', '3 WORDS\n   2  ONE\n   1  TWO\n' in c.text and 'WHICH' not in c.text, c.text[-200:])
    c = run(['OUTPUT = SIZE(&ARG)', '&ARG = 1', 'RUN'], disk=d(), args='P AB')
    check('&ARG stays, is not to set', 'SIZE(&ARG)\n2\n' in c.text and '?NOT A VARIABLE' in c.text and c.text.endswith('[AB]\n\nREADY.\n'), c.text[-300:])
    c = run(['OUTPUT = "[" &ARG "]"', 'BYE'], disk=d())
    check('none from BASIC', '\n[]\n' in c.text, c.text[-200:])
    for line, buf, at in (('RUN"PROG"', b'PROG', 4), ('RUN"PROG" A.TXT /X', b'PROG A.TXT /X', 4), ('RUN "PROGRAM NAME 16" Z', b'PROGRAM NAME 16 Z', 15), ('RUN"P"  X', b'P  X', 1)):
        got = []
        def shell(c):                               # (as if a shell had started us)
            st = c.mpu.step
            def step():
                if c.mpu.pc == SYM['shrun']: c.mem[SYM['SHHOW']] = 1
                if c.mpu.pc == SYM['sys_back']:
                    b = bytes(c.mem[0x200:0x259])
                    got.append((b[:b.index(0)], c.mem[SYM['qu_zp'] + (0x0D if M128 else 0x0B) - 2]))
                    raise RuntimeError('there')
                st()
            c.mpu.step = step
        c = run([line], before=shell)
        check(line, got == [(buf, at)], (got, c.halt))


def t_examples():
    E = os.path.join(D, 'examples')
    for f in sorted(os.listdir(E)):
        ls = open(os.path.join(E, f)).read().split('\n')
        check('%s: 80 characters at most' % f, max(map(len, ls)) <= 80)
    X = __import__('extest')
    for name, keys, disk, test in X.EXAMPLES:
        src = open(os.path.join(E, name + '.sno')).read()
        d = Disk({**disk, name.upper().encode() + b'.SNO': ('U', src.upper().replace('\n', '\r').encode('latin-1'))})
        c = run(['LOAD"%s"' % name.upper(), 'RUN'] + list(keys), disk=d, steps=150_000_000)
        check(name, test(c.text.split('RUN\n', 1)[-1], d), (c.text.split('RUN\n', 1)[-1], c.halt))


def big(rnd, size):
    """a program about size bytes long, much of it in + lines: its lines, what it prints"""
    src, want, n = [], [], 0
    while n < size:
        parts = [''.join(rnd.choice('ABCDEFGHIJKLMNOPQRSTUVWXYZ 0123456789') for _ in range(rnd.randrange(1, 28))) for _ in range(rnd.randrange(1, 7))]
        ls = ['  OUTPUT = SIZE(' + ' '.join(['']) + "'" + parts[0] + "'"] + ["+  '%s'" % p for p in parts[1:]]
        for i in range(len(ls)):
            if rnd.random() < .1: ls[i] += ' ' * rnd.randrange(1, 9)
        ls[-1] += ") ' %s'" % parts[-1]
        if rnd.random() < .3: ls.insert(0, '* ' + parts[0])
        src += ls
        want.append('%d %s\n' % (sum(map(len, parts)), parts[-1]))
        n += sum(len(l) + 4 for l in ls)
    return src + ['END'], ''.join(want)


def t_bank():
    """SNOBOL128's source in bank 1 (snobol.asm, srcin)"""
    if not M128:
        return
    seq = lambda src: '\r'.join(src).encode() + b'\r'
    for seed in range(5):
        rnd = random.Random(seed)
        src, want = big(rnd, 13100 if seed < 1 else rnd.randrange(300, 8000))
        d = Disk({b'B.SNO': ('U', seq(src))})
        c = run(['LOAD"B"', 'RUN', 'OUTPUT = LEN(1) "X"', 'RUN', 'SAVE"C"', 'BYE'], disk=d, steps=150_000_000)
        r = c.text.split('RUN\n')
        check('a big program %d' % seed, len(r) == 3 and r[1].startswith(want + '\nREADY') and r[2].startswith(want + '\nREADY'), (c.halt, c.text[-300:]))
        check('  its source as it was', d.files.get(b'C.SNO', (0, 0))[1] == d.files[b'B.SNO'][1], len(d.files.get(b'C.SNO', (0, b''))[1]))
    # the program's data over the whole room, the source in and out between
    src = big(random.Random(99), 6000)[0][:-1] + [' &MAXLNGTH = 9000', " A = DUPL('AB',2000) 'E'", ' T = TABLE()', 'M I = I + 1', ' T<I> = I * I', ' LT(I,60) :S(M)', " OUTPUT(.O,'OUT')", ' O = "FIRST"', 'END']
    d = Disk({b'B.SNO': ('U', seq(src))})
    look = ["OUTPUT = SIZE(A) SUBSTR(A,3999,3) T<60> T<7> I", "S = 0; I = 0; OUTPUT = 'S'"]
    more = ['LIST 10-20', look[0], (tuple([17]), 'LIST 100'), look[0], "OUTPUT(.P,'OUT2')", "P = 'ONE'", "P = 'TWO'", 'LIST 100', look[0], 'SAVE"C"', look[0], 'T<61> = "NEW"', 'LIST 10', 'OUTPUT = T<61> T<1>', '10 * NEW', 'OUTPUT = "<" I ">"', 'BYE']
    c = run(['LOAD"B"', 'RUN'] + more, disk=d, steps=200_000_000)
    t = c.text
    check('variables kept under the source', t.count(look[0] + '\n4001ABE36004960\n') == 4 and 'T<1>\nNEW1\n' in t, (c.halt, t[-1500:]))
    check('a line typed: none', '">"\n<>\n' in t, t[-300:])
    check('the source all along', d.files[b'C.SNO'][1] == d.files[b'B.SNO'][1])
    check('files closed by a command', d.files.get(b'OUT2') == ('S', b'ONE\rTWO\r') and d.files.get(b'OUT') == ('S', b'FIRST\r'), d.files.get(b'OUT2'))
    c = run(['LOAD"B"', "OUTPUT(.P,'OUT3')", "P = 'ONE'", '20 * X', 'P = "?"', 'BYE'], disk=d)
    check('  and by a line typed', d.files.get(b'OUT3') == ('S', b'ONE\r'), (c.text[-300:], d.files.get(b'OUT3')))
    # RUN/STOP + RESTORE at any place of the copies
    src, want = big(random.Random(7), 900)
    lines = ['LOAD"B"', 'RUN', 'LIST 10', 'X = 5', 'LIST 10', 'RUN', 'SAVE"C"', 'SAVE"D"', 'OUTPUT = X "."', 'BYE']      # (one of the two SAVEs may be cut short)
    for i in range(40):
        rnd = random.Random(i)
        d = Disk({b'B.SNO': ('U', seq(src))})
        def nmi(c, at=rnd.randrange(1, 14), more=rnd.randrange(30000)):
            st, n = c.mpu.step, [0, 0, 0]
            def step():
                if c.mpu.pc == SYM['bcopy'] and not n[2]:
                    n[0] += 1
                if n[0] == at and not n[2]:
                    n[1] += 1
                    if n[1] > more % (10 ** rnd.randrange(1, 5)):
                        n[2] = 1
                        c.view.cr = 0x3E
                        c.mpu.pc = SYM['nmrepl']
                st()
            c.mpu.step = step
        c = run(lines, disk=d, before=nmi, steps=100_000_000)
        check('RESTORE in a copy, %d' % i, c.halt in ('returned', 'input exhausted') and {f[1] for n, f in d.files.items()} == {d.files[b'B.SNO'][1]} and len(d.files) > 1 and c.text.count(want) >= 1, (c.halt, c.text[-400:]))
    # RUN "NAME" and back: bank 0 and a part of bank 1 another program's
    for n, size, name in ((1, 9000, 'B'), (2, 500, 'B'), (3, 0, None)):
        src, want = big(random.Random(n), size)
        d = Disk({b'B.SNO': ('U', seq(src))})
        def shell(c, rnd=random.Random(n)):
            st, k = c.mpu.step, [0]
            def step():
                pc = c.mpu.pc
                if pc == SYM['shrun'] and not k[0]: c.mem[SYM['SHHOW']] = 1
                if pc == SYM['sys_back'] and not k[0]:
                    k[0] = 1
                    c.mem[SYM['K_ERR']] = 0
                    c.mem[SYM['K_SIG']:SYM['K_SIG'] + 2] = b'SH'
                    c.mem[0x1300:0x1C00] = rnd.randbytes(0x900)
                    c.mem[0x1C01:0xBF00] = rnd.randbytes(0xBF00 - 0x1C01)
                    c.mem[0xC000:0xD000] = rnd.randbytes(0x1000)
                    c.view.bank1[0x400:0x4000] = rnd.randbytes(0x3C00)
                    c.view.bank1[0xC000:0xFF00] = rnd.randbytes(0x3F00)
                    c.load_prg(PRG)
                    c.view.cr = 0
                    c.mem[0x300:0x302] = b'\0\0'
                    c.mpu.pc = sys_address(PRG)
                    c.mpu.sp = 0xF5
                st()
            c.mpu.step = step
        c = run((['LOAD"B"', 'RUN', 'RUN"OTHER"'] if name else ['RUN"OTHER"']) + ['RUN', 'SAVE' if name else 'LIST', 'BYE'], disk=d, before=shell, steps=150_000_000)
        t = c.text.split('RUN"OTHER"\n', 1)[-1]
        old = d.files[b'B.SNO'][1]
        check('RUN"OTHER" and back, %d' % n, c.halt == 'returned' and 'LOST' not in t and (not name or want in t and old == seq(src)), (c.halt, t[-500:]))


PARTS = dict((k[2:], v) for k, v in list(globals().items()) if k.startswith('t_'))
if __name__ == '__main__':
    for p in sys.argv[1:] or [p for p in PARTS if M128 or p != 'bank']:
        n, f = count, fails
        PARTS[p]()
        print('%-8s %4d checks, %d failed' % (p, count - n, fails - f))
    sys.exit(1 if fails else 0)
