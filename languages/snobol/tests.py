#!/usr/bin/env python3
"""RUN64 SNOBOL in the simulator (stest.py). python3 tests.py [PART ...]:
lines sums texts tests patterns fuzz dots gotos errors tables heap files
editor examples (all when none is given). fuzz and sums compare with Python."""
import sys, os, random, re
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
    each('texts', [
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
                      ([' X = *Y'], 'NOT BUILT YET IN 10'), ([' X = Y<1>'], 'NOT AN ARRAY OR A TABLE IN 10'), ([' X = ' + '(' * 60 + '1'], 'TOO COMPLEX IN 10'), ([' X = - 1'], 'SYNTAX IN 10'),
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
    words = 'THE CAT AND THE DOG AND THE BIRD THE END'
    src = [" T = TABLE()", " P = BREAK(&UCASE) SPAN(&UCASE) . W", 'L N = N + 1', " S = '%s'" % words, 'M S P = :F(NX)', ' T<W> = T<W> + 1 :(M)', 'NX LT(N,%d) :S(L)',
           " A = CONVERT(T,'ARRAY')", 'O I = I + 1', " OUTPUT = A<I,1> '=' A<I,2> :S(O)", 'END']
    want = lambda n: ''.join('%s=%d\n' % (k, words.split().count(k) * n) for k in dict.fromkeys(words.split()))
    t, c = prog([l % 3 if '%d' in l else l for l in src], before=collect_always)
    check('words, a collection each time', t == want(3), t)
    t, c = prog([l % 40 if '%d' in l else l for l in [" X = DUPL('A',8000)", " Y = X 'B'", ' Z = ARRAY(500,7)', '* '] + src], steps=300_000_000)
    check('words, collections by themselves', t == want(40) and w(c, 'GCN') > 1, (t, w(c, 'GCN'), c.halt))
    t, c = prog(['L A = A DUPL("X",100) :(L)'], ['OUTPUT = SIZE(A)', 'BYE'])
    check('&MAXLNGTH in a loop', t.startswith('?TEXT TOO LONG IN 10\n') and '\n8100\n' in t, t)
    t, c = prog([' T = TABLE()', 'L I = I + 1', ' T<I> = DUPL("X",1000) :(L)'], ['OUTPUT = I SIZE(T<3>)', 'T =', "X = DUPL('A',8000)", "OUTPUT = SIZE(X)", 'BYE'])
    check('full: told, then room again', t.startswith('?OUT OF MEMORY IN 30\n') and re.search(r'\n(19|2\d)1000\n', t) and '\n8000\n' in t, t)
    t, c = prog(['L I = I + 1', ' $("V" I) = I :(L)'], ['OUTPUT = V9 I', 'BYE'], steps=200_000_000)
    check('full of variables', '?OUT OF MEMORY IN 20\n' in t and re.search(r'\n9\d{4}\n', t), t)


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
    c = run([], disk=d, args='"P.SNO",U')
    check('opened from Bench', 'LINES' in c.text and c.halt == 'input exhausted', c.text[-200:])
    hl = [l for l in __import__('sbuild').HELP.split('\n')]
    check('HELP fits', max(map(len, hl)) <= 39 and len(hl) < 26, (max(map(len, hl)), len(hl)))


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


PARTS = dict((k[2:], v) for k, v in list(globals().items()) if k.startswith('t_'))
if __name__ == '__main__':
    for p in sys.argv[1:] or PARTS:
        n, f = count, fails
        PARTS[p]()
        print('%-8s %4d checks, %d failed' % (p, count - n, fails - f))
    sys.exit(1 if fails else 0)
