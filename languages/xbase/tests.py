#!/usr/bin/env python3
"""XBASE's tests in the simulator: python3 tests.py [-v]. The answers from
Python (Decimal, tools/dbf.py), not from an earlier run."""
import sys, random, os
from decimal import Decimal, ROUND_HALF_UP
from xtest import *

P = lambda t: ('U', topet(t).encode('latin-1'))
FIELDS = [('NAME', 'C', 10, 0), ('CITY', 'C', 8, 0), ('SCORE', 'N', 6, 1), ('BORN', 'D', 8, 0), ('OK', 'L', 1, 0)]
bad = total = 0


def check(name, got, want):
    global bad, total
    total += 1
    if got != want:
        bad += 1
        print('FAIL %s: %r, not %r' % (name, got, want))
    elif '-v' in sys.argv:
        print('ok   %s => %s' % (name, str(got)[:80]))


def session(text, **kw):
    """lines `line => what it prints` (~ a new line)"""
    cs = [l.split(' => ') for l in text.strip().split('\n')]
    got, c = answers([a[0] for a in cs], **kw)
    for a, g in zip(cs, got):
        check(a[0], g if g is None else '~'.join(x.rstrip() for x in g.split('\n')), a[1] if len(a) > 1 else '')
    return c


def values():
    session(r'''
? 1+2*3, (1+2)*3, 7-10, -2^2, 2^10, 2**3 => 7 9 -3 4 1024 8
? 1/3, 2/3, 10/4, 10/5, -1/3 => 0.3333 0.6667 2.5 2 -0.3333
? .5+.5, 1.10, 0.1*0.1, 1.005*100 => 1.0 1.10 0.01 100.500
? 1/0 => ?DIVISION BY ZERO
? 99999999999*99999999999 => ?NUMBER TOO BIG
? 140737488355327+1 => ?NUMBER TOO BIG
? 99999999999999 => 99999999999999
? "abc"+"de", 'it"s', [x] => abcde it"s x
? "ab  "-"cd"+"!" => abcd  !
? "abc"="ab", "ab"="abc", "a"<"b", "b"$"abc", "x"$"abc" => .T. .F. .T. .T. .F.
? 5>3 .and. .not. 2=2, 1=2 .or. 3>=3, 1<>2, 1#1, 2<=1 => .F. .T. .T. .F. .F.
? 1=1 .and. "a"="a" .or. 1/2=1 => .T.
? .t., .f., .y., !.t. => .T. .F. .T. .F.
? "a"+1 => ?WRONG TYPE
? 1="1" => ?WRONG TYPE
? foo => ?NO SUCH NAME
? foo(1) => ?NO SUCH FUNCTION
? len() => ?WRONG ARGUMENTS
? (1 => ?SYNTAX
? 1 2 => 1?SYNTAX
? trim("ab  ")+"!", ltrim("  ab"), upper("abC"), lower("ABc") => ab! ab ABC abc
? substr("hello",2,3), substr("hello",4), substr("hi",9)+"!" => ell lo !
? left("abc",2), right("abc",2), left("abc",9), right("a",3), left("a",0)+"!" => ab bc abc a !
? at("l","hello"), at("z","hello"), len("hello"), len("") => 3 0 5 0
? "["+space(3)+"]", replicate("ab",3) => [   ] ababab
? str(3.14159,6,2)+"!", str(12)+"!", str(12345,3), str(-1.5,5,1) =>   3.14!         12! ***  -1.5
? val("12.5")+1, val(" -3 "), val("abc"), val("4x") => 13.5 -3 0 4
? int(3.9), int(-3.9), round(2.5,0), round(-2.5,0), round(3.14159,3) => 3 -3 3 -3 3.142
? abs(-5), mod(7,3), mod(-7,3), mod(7,-3), max(3,9), min(3,9) => 5 1 2 -2 9 3
? chr(65), asc("a"), iif(1=1,"y","n"), iif(1=2,1,2) => A 97 y 2
? ctod("2026-12-26"), dtoc(ctod("20261226"))+"!", dtos(ctod("2026-01-02")) => 2026-12-26 2026-12-26! 20260102
? year(ctod("2026-12-26")), month(ctod("2026-12-26")), day(ctod("2026-12-26")) => 2026 12 26
? ctod("2026-12-26")>ctod("2026-01-31"), "["+dtoc(ctod("2026-13-01"))+"]" => .T. [    -  -  ]
? type(1), type("a"), type(.t.), type(date()) => N C L D
set date to 2027-02-03 => ?A DATE IS YYYY-MM-DD
set date to "2027-02-03"
? date() => 2027-02-03
x = 5
x = x*2
? x, m->x => 10 10
store "ab" to p, q
? p+q => abab
release p
? p => ?NO SUCH NAME
q = q+q
? q => abab
xyzzy => ?SYNTAX
index on name => ?NOT IN THIS VERSION
if 1=1 => ?ONLY IN A PROGRAM
list => ?NO TABLE IN USE
? 1 && a note => 1
* a note
? "a && b" => a && b
''')


def arithmetic():
    """random sums and products against Decimal"""
    rnd = random.Random(1)
    cases = []
    while len(cases) < 400:
        def num():
            d = rnd.randrange(0, 4)
            return Decimal(rnd.randrange(-10 ** rnd.randrange(1, 8), 10 ** rnd.randrange(1, 8))).scaleb(-d)
        a, b, c = num(), num(), num()
        op, op2 = rnd.choice('+-*/'), rnd.choice('+-')
        if op == '/' and b == 0:
            continue
        v = {'+': a + b, '-': a - b, '*': a * b, '/': None}[op]
        if op == '/':
            v = (abs(a) / abs(b)).quantize(Decimal('0.0001'), ROUND_HALF_UP).normalize()
            if (a < 0) != (b < 0):
                v = -v
            c = Decimal(0)
        f = lambda x: '(%s)' % format(x, 'f')
        r = v + c if op2 == '+' else v - c
        if abs(r) * 10 ** 6 >= 2 ** 47 or abs(v) * 10 ** 6 >= 2 ** 47:
            continue
        cases.append(('? %s%s%s%s%s' % (f(a), op, f(b), op2, f(c)), r))
    for i in range(0, 400, 50):
        got, c = answers([a for a, _ in cases[i:i + 50]])
        for (a, v), g in zip(cases[i:i + 50], got):
            try:
                g = Decimal(g)
            except Exception:
                pass
            check(a, g, v)


def tables():
    rows = [['Ana', 'Kranj', 12.5, '19900102', 'T'], ['Marko', 'Ljubljan', 7, '', 'F'], (True, ['Eva', 'Kranj', -3.2, '20001231', 'T'])]
    disk = {b'PEOPLE.DBF': ('S', dbf.write(FIELDS, rows))}
    c = session(r'''
use nosuch => ?62,file not found,00,00
use people => people.dbf: 3 RECORDS
list =>        NAME       CITY     SCORE~       BORN       O~    1  Ana        Kranj      12.5~       1990-01-02 T~    2  Marko      Ljubljan    7.0~                  F~    3* Eva        Kranj      -3.2~       2000-12-31 T
list off name for score > 0 => Ana~Marko
list name, score*2 for city = "Kranj" =>     1  Ana        25.0~    3* Eva        -6.4
list next 2 name
go top => RECORD 1
list next 2 name =>     1  Ana~    2  Marko
display record 2 name =>     2  Marko
go 9 => ?NO SUCH RECORD
2 => RECORD 2
? name, trim(name)+"!", score, ok => Marko      Marko! 7.0 .F.
skip -1 => RECORD 1
skip -1 => RECORD 1
? bof(), recno() => .T. 1
skip 5 => END OF FILE
? eof(), recno(), reccount(), "["+name+"]" => .T. 4 3 [          ]
go bottom => RECORD 3
? deleted() => .T.
recall => 1 RECORD CHANGED
? deleted() => .F.
count => 3 RECORDS
count for ok to n => 2 RECORDS
? n => 2
sum score, score*2 to a, b => 16.3~32.6
? a, b => 16.3 32.6
average score for score > 0 => 9.75
locate for city = "Kranj" => RECORD 1
continue => RECORD 3
? found() => .T.
continue => END OF FILE
? found() => .F.
go 1 => RECORD 1
list while city = "Kranj" =>        NAME       CITY     SCORE~       BORN       O~    1  Ana        Kranj      12.5~       1990-01-02 T
replace score with 99999.9 for name = "Ana" => ?DOES NOT FIT THE FIELD
replace name with 5 => ?WRONG TYPE
replace nofield with 5 => ?NO SUCH FIELD
replace all score with score+1, name with upper(name) => 3 RECORDS CHANGED
delete for score < 0 => 1 RECORD CHANGED
pack => 2 RECORDS LEFT
append blank
replace name with "Zed", born with "2026-12-26", ok with .t. => 1 RECORD CHANGED
replace born with "2026-99-99" => ?DOES NOT FIT THE FIELD
replace born with "" => 1 RECORD CHANGED
close
use people => people.dbf: 3 RECORDS
list off => NAME       CITY     SCORE  BORN       O~ANA        Kranj      13.5 1990-01-02 T~MARKO      Ljubljan    8.0            F~Zed                                   T
create people => ?FILE EXISTS
''', disk=disk)
    session(r'''
create w (a c 16, b c 10, c c 9, d d) => w.dbf: 0 RECORDS
append blank
replace a with "Ana", b with "Kranj", c with "555", d with "2001-02-03" => 1 RECORD CHANGED
list =>        A                B~       C         D~    1  Ana              Kranj~       555       2001-02-03
list off a, c, d => Ana              555       2001-02-03
''')
    f, r, _ = dbf.read(c.disk.files[b'PEOPLE.DBF'][1])
    check('the file, byte for byte', dbf.check(c.disk.files[b'PEOPLE.DBF'][1]) if hasattr(dbf, 'check') else None, dbf.check(dbf.write(FIELDS, rows)) if hasattr(dbf, 'check') else None)
    check('its fields', f, FIELDS)
    check('its records', r, [(False, ['ANA', 'Kranj', '  13.5', '19900102', 'T']), (False, ['MARKO', 'Ljubljan', '   8.0', '', 'F']),
                             (False, ['Zed', '', '', '', 'T'])])
    check('nothing left over', sorted(c.disk.files), [b'PEOPLE.DBF'])
    session(r'''
create t (a c 3, b n 4 1, c d, d l) => t.dbf: 0 RECORDS
list structure => t.dbf: 0 RECORDS OF 17 BYTES~ A          C    3~ B          N    4  1~ C          D    8~ D          L    1
list =>        A   B    C          D
? eof(), recno() => .T. 1
create u (a c 3, a n 4) => ?THE NAME IS THERE ALREADY
create u (a x) => ?TYPES ARE C N D L
create u (a n 20) => ?WIDTH: C 1-254, N 1-14
create u (a c 0) => ?WIDTH: C 1-254, N 1-14
''')
    session('use junk => ?NOT A .DBF FILE', disk={b'JUNK.DBF': ('S', b'hello, this is no table at all' * 4)})
    session('use cut => ?NOT A .DBF FILE\nlist => ?NO TABLE IN USE', disk={b'CUT.DBF': ('S', dbf.write(FIELDS, rows)[:240])})
    # as much as fits, and one more
    big = [['N%d' % i, 'X', i % 100, '', 'T'] for i in range(660)]
    c = session('use big => big.dbf: 660 RECORDS\nsum score => %s.0\ngo bottom => RECORD 660\n? name => N659' % sum(r[2] for r in big),
                disk={b'BIG.DBF': ('S', dbf.write(FIELDS, big))}, steps=300_000_000)
    session('use big => ?TABLE TOO BIG', disk={b'BIG.DBF': ('S', dbf.write(FIELDS, big + big[:60]))})
    # COBOL's table
    names, people = dbf.people()[:2] if hasattr(dbf, 'people') else (None, None)
    raw = dbf.write(*dbf.people())
    f, r, _ = dbf.read(raw)
    nums = [n for n, t, w, d in f if t == 'N']
    want = [str(sum(Decimal(v[1][[x[0] for x in f].index(n)].strip() or 0) for v in r)) for n in nums]
    session('use people => people.dbf: %d RECORDS\nsum %s => %s' % (len(r), ', '.join(nums), '~'.join(want)),
            disk={b'PEOPLE.DBF': ('S', raw)}, steps=300_000_000)


def random_table():
    """random changes, the same on a list in Python; the file at the end"""
    rnd = random.Random(7)
    rows = [[False, 'R%d' % i, rnd.randrange(-999, 9999)] for i in range(20)]
    F2 = [('K', 'C', 6, 0), ('N', 'N', 6, 0)]
    disk = {b'T.DBF': ('S', dbf.write(F2, [(d, [k, n]) for d, k, n in rows]))}
    lines = ['use t']
    for _ in range(70):
        op = rnd.randrange(6)
        a = rnd.randrange(-500, 9000)
        if op == 0:
            lines.append('delete for n > %d .and. mod(n,3) = 0' % a)
            for r in rows:
                r[0] = r[0] or (r[2] > a and r[2] % 3 == 0)
        elif op == 1:
            lines.append('recall for n < %d' % a)
            for r in rows:
                r[0] = r[0] and not r[2] < a
        elif op == 2 and rnd.random() < 0.5:
            lines.append('pack')
            rows = [r for r in rows if not r[0]]
        elif op == 3 and rows:
            i, k = rnd.randrange(len(rows)), rnd.randrange(1, 5)
            lines += ['go %d' % (i + 1), 'replace next %d n with int(n/2)+1 for n > 0' % k]
            for r in rows[i:i + k]:
                if r[2] > 0:
                    r[2] = r[2] // 2 + 1
        else:
            lines += ['append blank', 'replace k with "A"+str(%d,4), n with %d' % (a, a)]
            rows.append([False, 'A%4d' % a, a])
    c = run(lines + ['quit'], disk=disk, steps=400_000_000)
    check('random changes', [(d, [k, int(n)]) for d, (k, n) in dbf.read(c.disk.files[b'T.DBF'][1])[1]], [(d, [k, n]) for d, k, n in rows])
    check('no errors', [l for l in c.text.split('\n') if l.startswith('?')], [])


PROG = '''* a test
n = 0
do while n < 5
   n = n + 1
   if n = 2
      loop
   endif
   do case
   case n = 1
      ? "one"
   case n = 3
      if .f.
         ? "never"
      else
         ? "three"
      endif
   otherwise
      ? "other", n   && a comment
   endcase
   if n = 4
      exit
   endif
enddo
do sub
? "a" + ;
  "b"
do other
? "back", reply
return
procedure sub
? "in sub"
k = 0
do while .t.
  do while .t.
    exit
  enddo
  k = k + 1
  if k > 3
    return
  endif
enddo
procedure nothing
? "no"
'''


def programs():
    disk = {b'TEST.XB64': P(PROG), b'OTHER.XB64': P('reply = "yes"\ndo while .t.\n exit\nenddo\n'), b'BAD.XB64': P('? 1\nx = 1 +\n? 2\n'),
            b'BAD3.XB64': P('if 1=2\n? 3\n'), b'SELF.XB64': P('do self\n'), b'PC.XB64': ('S', b'? "Hi"\r\n? 2\r\n'),
            b'ASK.XB64': P('accept "name? " to who\ninput "age? " to age\n? trim(who), age+1\n')}
    session(r'''
do test => one~three~other 4~in sub~ab~back yes
do bad => 1~?SYNTAX IN LINE 2~x = 1 +
do bad3 => ?NO END OF IT IN LINE 1~if 1=2
do missing => ?62,file not found,00,00
do self => ?TOO MANY DOS IN LINE 1~do self
? 1+1 => 2
''', disk=disk, steps=200_000_000)
    c = run(['do ask', 'Joe', '41'], disk=disk)
    check('ACCEPT, INPUT', 'name? Joe\nage? 41\nJoe 42\n' in c.text, True)
    c = run([], disk=disk, args='OTHER.XB64')
    check('a program as the argument', c.halt.split()[0], 'input')
    c = run([], disk={b'P.DBF': ('S', dbf.write(FIELDS, []))}, args='P.DBF /R')
    check('a table as the argument', 'p.dbf: 0 RECORDS' in c.text, True)


def forms():
    k = lambda t: list(topet(t).encode('latin-1'))
    CR, UP, DN, HOME, DEL, STOP, F3, F5, CLR = 13, 0x91, 0x11, 0x13, 0x14, 3, 0x86, 0x87, 0x93
    c = run(['create kids', 'name c 10', 'age n 3', 'born d', '', 'append', 'go 1', 'edit', 'quit'],
            keys=k('Tom') + [CR] + k('12') + [CR, CR] + k('Annx') + [DEL, DN] + k('x') + [CR, HOME] + k('7 ') + [CR] + k('2015-01-31') + [CR, CR] +
            # EDIT: record 1's age, then the next, back, its name cleared and typed
            [CR, CLR] + k('13') + [F5, CLR] + k('Eve') + [F3, DN, UP] + k('J') + [STOP])
    f = c.disk.files[b'KIDS.DBF'][1]
    check('APPEND, EDIT', dbf.read(f)[1], [(False, ['Jom', ' 13', '']), (False, ['Eve', '  7', '20150131'])])
    check('left', c.halt, 'returned')


def main():
    for f in (values, arithmetic, tables, random_table, programs, forms):
        f()
    print('%d tests, %d failed' % (total, bad))
    return bad


if __name__ == '__main__':
    sys.exit(1 if main() else 0)
