#!/usr/bin/env python3
"""XBASE's tests in the simulator: python3 tests.py [-v] [browse ...]. The answers from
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
? 2^3^2, 2^2.0, 2^0, -2^3 => 64 4 1 -8
? 2^0.5 => ?A POWER IS A WHOLE NUMBER, 0 TO 255
? 2^-1 => ?A POWER IS A WHOLE NUMBER, 0 TO 255
? type(nosuch), type(1), type("a"), type( nosuch ) => U N C U
? type(nosuch+1) => ?NO SUCH NAME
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
    lb = {l.split()[2][1:]: int(l.split()[1], 16) for l in open(LBL)}
    n = (lb['FSIZE'] if M128 else lb['TOPMEM'] - lb['TAB']) // 34 - 1            # (a blank record after them)
    big = [['N%d' % i, 'X', i % 100, '', 'T'] for i in range(n + 1)]
    c = session('use big => big.dbf: %d RECORDS\nsum score => %s.0\ngo bottom => RECORD %d\n? name => N%d' % (n, sum(r[2] for r in big[:n]), n, n - 1),
                disk={b'BIG.DBF': ('S', dbf.write(FIELDS, big[:n]))}, steps=300_000_000)
    session('use big => ?TABLE TOO BIG', disk={b'BIG.DBF': ('S', dbf.write(FIELDS, big))})
    # BROWSE at the end of it, and back at the top
    c = run(['use big', 'browse', 'quit'], keys=[0x8C, 0x91] + [0x86, 3], disk={b'BIG.DBF': ('S', dbf.write(FIELDS, big[:n]))}, steps=300_000_000)
    check('BROWSE, a full table', (screen(c)[24][:14].strip(), screen(c)[3][2:8].strip()), ('%d OF %d' % (n - 21, n), 'N%d' % (n - 40)))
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


def bank():
    """(C128) the table in bank 1, filled to its top: changes in its middle and at
    its end, PACK, a program and a wide record beside it; the same in Python"""
    if not M128:
        return
    full = 0xBB00 // 34 - 1
    rows = [[False, 'N%d' % i, 'C%d' % (i % 7), i * 7 % 1000, '', 'T'] for i in range(full - 2)]
    wide = [('W%d' % i, 'C', 254, 0) for i in range(8)]
    wrows = [['%d-%d' % (i, j) * 40 for j in range(8)] for i in range(20)]
    wrows = [[x[:254].rstrip() for x in w] for w in wrows]
    prog = 'go top\ndo while .not. eof()\nif mod(score,3)=0\nreplace city with "three"\nendif\nskip\nenddo\n'
    disk = {b'BIG.DBF': ('S', dbf.write(FIELDS, [(d, x) for d, *x in rows])), b'WIDE.DBF': ('S', dbf.write(wide, wrows)),
            b'P.XB64': P(prog)}
    L = ['use big', 'append blank', 'replace name with "last", score with 5', 'append blank', 'append blank', 'go %d' % (full // 2),
         'replace name with "middle"', 'delete', 'delete for score > 800', 'do p', 'pack', 'append blank', 'replace name with "new", score with 1.5',
         'go 1', 'replace name with "first"', 'skip 3', 'skip -2', 'replace city with "two"', 'use wide', 'go 20', 'replace w7 with "x"+left(w6,9)', 'skip -19', '? left(w0,6)', 'quit']
    c = run(L, disk=disk, steps=1_500_000_000)
    rows += [[False, 'last', '', 5, '', ''], [False, '', '', '', '', '']]
    rows[full // 2 - 1][1] = 'middle'
    rows[full // 2 - 1][0] = True
    for x in rows:
        x[0] = x[0] or x[3] != '' and x[3] > 800
        if x[3] == '' or x[3] % 3 == 0:
            x[2] = 'three'
    rows = [x for x in rows if not x[0]] + [[False, 'new', '', 1.5, '', '']]
    rows[0][1], rows[1][2] = 'first', 'two'
    f = lambda v: '' if v == '' else '%.1f' % v
    check('one record too many', [x for x in c.text.split('\n') if x.startswith('?')], ['?NO ROOM FOR A RECORD'])
    got = [(d, x[0], x[1], x[2].strip()) for d, x in dbf.read(c.disk.files[b'BIG.DBF'][1])[1]]
    want = [(d, a, b, f(n)) for d, a, b, n, *_ in rows]
    check('the big table: how many', len(got), len(want))
    check('the big table: what differs', [(i, g, w) for i, (g, w) in enumerate(zip(got, want)) if g != w][:3], [])
    wrows[19][7] = 'x' + wrows[19][6][:9]
    check('a record of 2 KB', [x for _, x in dbf.read(c.disk.files[b'WIDE.DBF'][1])[1]], wrows)
    check('back at its first', '0-00-0' in c.text, True)
    check('nothing outside $0400-$BEFF in bank 1', [hex(a) for a in range(0xBF00, 0x10000) if c.view.bank1[a]] + [hex(a) for a in range(0x400) if c.view.bank1[a]], [])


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


K = lambda t: list(topet(t).encode('latin-1'))
CR, UP, DN, RT, LT, HOME, DEL, INST, STOP, F3, F5, CLR = 13, 0x91, 0x11, 0x1D, 0x9D, 0x13, 0x14, 0x94, 3, 0x86, 0x87, 0x93
TOP, PUP, PDN, BOT = 0x89, 0x8A, 0x8B, 0x8C             # C= + F1 F3 F5 F7


def screen(c, rvs=False):
    """the 25 rows as text (rvs: a reversed cell as #)"""
    f = lambda b: '#' if rvs and b > 127 else chr((b & 127) + 96) if 1 <= b & 127 <= 26 else chr(b & 127 or 32)
    return [''.join(f(b) for b in c.mem[0x400 + 40 * r:0x428 + 40 * r]) for r in range(25)]


def browse():
    F = [('NAME', 'C', 8, 0), ('N', 'N', 5, 1), ('NOTE', 'C', 60, 0), ('BORN', 'D', 8, 0), ('PAID', 'L', 1, 0)]
    rows = [['P%d' % i, i / 2, 'note %d' % i, '200001%02d' % (i % 28 + 1), 'T'] for i in range(1, 31)]
    disk = lambda r=rows: {b'T.DBF': ('S', dbf.write(F, r))}
    def go(keys, r=rows, pre=(), end=[STOP]):
        c = run(['use t'] + list(pre) + ['browse', 'quit'], keys=keys + end, disk=disk(r), steps=100_000_000)
        return c, dbf.read(c.disk.files[b'T.DBF'][1])[1], screen(c)
    c, r, s = go([])
    check('BROWSE: the title', s[0].rstrip(), ' t.dbf  NAME C 8')
    check('BROWSE: the names', s[2], '  NAME     N' + ' ' * 27 + '>')
    check('BROWSE: a record', (s[3].rstrip(), s[22].rstrip()), ('  P1         0.5', '  P20       10.0'))
    check('BROWSE: the status line', s[24].rstrip(), ' 1 OF 30       RETURN EDIT  DEL *  STOP')
    check('BROWSE: the file as it was', c.disk.files[b'T.DBF'][1], disk()[b'T.DBF'][1])
    check('BROWSE: the record after it', 'RECORD 1\n' in c.text, True)
    check('BROWSE after LIST: the top', go([], pre=['list off n next 40', 'skip 99'])[2][24][:8], ' 1 OF 30')
    for name, keys, n, first in (
            ('CRSR down', [DN] * 5, 6, 1), ('down, the rows up', [DN] * 22, 23, 4), ('down, the end', [DN] * 40, 30, 11),
            ('up again', [DN] * 40 + [UP] * 22, 8, 8), ('F5', [F5], 21, 11), ('F5 F5', [F5, F5], 30, 11), ('F5 F3', [DN, F5, F3], 2, 1),
            ('C= F7', [BOT], 30, 11), ('C= F7, F1', [BOT, TOP], 1, 1), ('C= F5, F3', [PDN, PUP], 1, 1), ('HOME', [F5, HOME], 1, 1)):
        s = go(keys)[2]
        check('BROWSE: ' + name, (s[24].split(' OF')[0].strip(), s[3][2:6].strip()), (str(n), 'P%d' % first))
    s = go([RT, RT])[2]
    check('BROWSE: sideways', (s[2], s[3]), ('< NOTE' + ' ' * 33 + '>', '  note 1' + ' ' * 32))
    s = go([RT] * 9)[2]
    check('BROWSE: the last field', (s[0].rstrip(), s[2].rstrip(), s[3].rstrip()), (' t.dbf  PAID L 1', '< BORN       PAID', '  2000-01-02 T'))
    check('BROWSE: the first again', go([RT] * 9 + [LT] * 9)[2][3].rstrip(), '  P1         0.5')
    # typing: over it all; RETURN: in it; the ways out
    r = go(K('Anna') + [CR, DN, CR, RT] + K('x') + [DN] + K('zz') + [STOP, DN] + K('q') + [UP] + K('w') + [DN])[1]
    check('BROWSE: text typed', [x[1][0] for x in r[:5]], ['Anna', 'wx', 'P3', 'q', 'P5'][:1] + ['Px'] + ['w', 'q', 'P5'])
    r = go([RT] + K('a12.5') + [CR, DN] + K('99999') + [CR, STOP, DN] + K('-3') + [CR, DN, CR, RT, RT] + K('7') + [CR])[1]
    check('BROWSE: numbers', [x[1][1].strip() for x in r[:5]], ['12.5', '1.0', '-3.0', '2.7', '2.5'])
    r = go([RT, RT, RT] + K('20261231') + [CR, DN] + K('2026-02-3') + [CR, STOP, DN, CR, CLR, CR, DN] + K('1999-12-31') + [CR])[1]
    check('BROWSE: dates', [x[1][3] for x in r[:4]], ['20261231', '20000103', '', '19991231'])
    r = go([RT] * 4 + K('xf') + [CR, DN] + K('n') + [CR, DN] + K('y') + [CR])[1]
    check('BROWSE: yes and no', [x[1][4] for x in r[:3]], ['F', 'F', 'T'])
    r = go([RT, RT] + K('w' * 70) + [CR])[1]
    check('BROWSE: a text wider than the screen', r[0][1][2], 'w' * 60)
    r = go([DEL, DN, DEL, DEL, DN, DEL])[1]
    check('BROWSE: the mark', [x[0] for x in r[:4]], [True, False, True, False])
    c = run(['use t', 'browse'], keys=[RT] + K('99999') + [CR], disk=disk(), steps=12_000_000)
    check('BROWSE: why not', screen(c)[24].rstrip(), ' A number that fits here')
    session('browse => ?NO TABLE IN USE')
    session('use t => t.dbf: 0 RECORDS\nbrowse => ?NO RECORDS YET: APPEND', disk=disk([]))
    # any keys: the same on a list
    rnd = random.Random(5)
    for size in (3, 60):
        m = [[False, 'P%d' % i, '%.1f' % (i / 2), 'note %d' % i] for i in range(1, size)]
        start = [[x[1], float(x[2]), x[3], '', ''] for x in m]
        rn = f = 0
        keys = []
        for _ in range(80):
            k = rnd.choice((DN, DN, DN, UP, UP, RT, LT, F5, F3, BOT, TOP, DEL, 'type', 'type', 'stop'))
            if k in (DN, UP):
                rn += 1 if k == DN else -1
            elif k in (F5, F3):
                rn += 20 if k == F5 else -20
            elif k in (RT, LT):
                f = max(0, min(4, f + (1 if k == RT else -1)))
            elif k in (BOT, TOP):
                rn = len(m) if k == BOT else 0
            elif k == DEL:
                m[rn][0] = not m[rn][0]
            else:
                if f > 2:
                    continue
                v = '%.1f' % (rnd.randrange(999) / 10) if f == 1 else 'v%d' % rnd.randrange(9999)
                out = STOP if k == 'stop' else rnd.choice((CR, UP, DN))
                keys += K(v)
                if out != STOP:
                    m[rn][f + 1] = v
                rn += {UP: -1, DN: 1}.get(out, 0)
                k = out
            rn = max(0, min(len(m) - 1, rn))
            keys.append(k)
        c, r, s = go(keys, start)
        check('BROWSE: any keys, the file', [[d] + [v.strip() for v in x[:3]] for d, x in r], m)
        check('BROWSE: any keys, the record', s[24].split('  ')[0].strip(), '%d OF %d' % (rn + 1, len(m)))
        row = lambda x: ('*' if x[0] else ' ') + ' %-8s %5s' % tuple(x[1:3])
        if s[2].startswith('  NAME'):           # (the first fields shown: the rows from some record on)
            got = [s[3 + i][:16] for i in range(20)]
            check('BROWSE: any keys, the rows', any(got == ([row(x) for x in m[t:t + 20]] + [' ' * 16] * 20)[:20] for t in range(max(1, len(m) - 19))), True)


def gets():
    """@ GET and READ: programs, the keys, then what the variables hold"""
    def go(prog, keys, table=None, steps=60_000_000):
        d = {b'F.XB64': P(prog)}
        if table:
            d[b'T.DBF'] = ('S', table)
        c = run(['do f'], keys=keys, disk=d, steps=steps)
        return c, [l.rstrip() for l in c.text.split('do f\n', 1)[1].split('\n') if l.startswith(('=', '?'))]
    A = 'a = "abc  "\nn = 5\nd = ctod("2020-02-03")\nl = .f.\n@ 2,3 get a\n@ 3,3 get n\n@ 4,3 get d\n@ 5,3 get l\nread\n? "=" + a + "=", n, d, l\n'
    for name, keys, want in (
            ('nothing typed', [CR] * 4, '=abc  = 5 2020-02-03 .F.'),
            ('each typed', K('xy') + [DEL] + K('z') + [CR] + K('12.5') + [CR] + K('2021') + K('12-31') + [CR] + K('y') + [CR], '=xz   = 12.5 2021-12-31 .T.'),
            ('RUN/STOP: that one as it was', K('Q') + [DN] + K('77') + [STOP], '=Qbc  = 5 2020-02-03 .F.'),
            ('F5: done', K('Q') + [DN] + K('77') + [F5], '=Qbc  = 77 2020-02-03 .F.'),
            ('up, F3', [DN, DN, UP] + K('8') + [F3] + K('W') + [F5], '=Wbc  = 8 2020-02-03 .F.'),
            ('down stays on the last', [DN] * 9 + K('t') + [CR], '=abc  = 5 2020-02-03 .T.'),
            ('a number amended', [DN, RT] + K('1') + [CR, STOP], '=abc  = 51 2020-02-03 .F.'),
            ('letters not in a number', [DN] + K('x4z2') + [CR, STOP], '=abc  = 42 2020-02-03 .F.'),
            ('no such date', [DN, DN, CLR] + K('2021-13-01') + [CR, STOP], '=abc  = 5 2020-02-03 .F.'),
            ('a date emptied', [DN, DN, CLR, CR, STOP], '=abc  = 5            .F.'),
            ('INST, DEL', [INST] + K('X') + [RT, DEL, STOP], '=abc  = 5 2020-02-03 .F.')):
        check('READ: ' + name, go(A, keys)[1], [want])
    one = lambda init, get, keys: go('x = %s\n@ 9,0 get x %s\nread\n? "=", x' % (init, get), keys)[1]
    for init, get, keys, want in (
            ('space(5)', 'picture "!!!!!"', 'ab1c', '= AB1C'), ('space(5)', 'picture "99999"', 'a1b2', '= 12'),
            ('space(5)', 'picture "AAAAA"', 'a1b2-c', '= abc'), ('space(5)', 'picture "XXX"', 'a1-z', '= a1z'),
            ('space(8)', 'picture "999-9999"', '5550142', '= 555-0142'), ('space(4)', 'picture "@!"', 'wxyz', '= WXYZ'),
            ('"12:34"', 'picture "99:99"', [RT, RT] + K('5'), '= 12:54'), ('"12:34"', 'picture "99:99"', [RT, RT, DEL], '= 1 :34'),
            ('"12:34"', 'picture "99:99"', [CLR], '=   :'), ('""', 'picture "XXXX"', 'hey', '= hey'),
            ('"abcdef"', 'picture "!!"', 'zz', '= ZZcdef'),
            ('0', 'picture "999.99"', '12.345', '= 12.35'), ('0', 'picture "99"', '7', '= 7'),
            ('5', 'range 1,9', '7', '= 7'), ('5', 'picture "99" range -3,-1', '-2', '= -2')):
        check('GET %s %s' % (init, get), one(init, get, (K(keys) if isinstance(keys, str) else keys) + [CR]), [want])
    check('RANGE: out of it', one('5', 'range 1,9', K('12') + [CR] + K('0') + [CR, STOP]), ['= 5'])
    c = go('x = 5\n@ 9,0 get x range 1,9.5\nread\n', K('12') + [CR], steps=6_000_000)[0]
    check('RANGE: why', screen(c)[24].rstrip(), ' A number that fits here: 1 to 9.5')
    c = go('x = 5\n@ 9,4 get x picture "99"\n@ 11,4 get x\nread\n', [], steps=6_000_000)[0]
    s = screen(c, True)
    check('GET: seen as fields', (s[9][:16], s[11][:16]), ('    5#          ', '    ##########  '))
    check('SAY PICTURE', [l for l in go('@ 1,1 say 3.14159 picture "999.99"\n?\n? "="', [])[0].text.split('\n') if '3.14' in l], ['  3.14'])
    for prog, want in (('@ 1,1 get zz', '?NO SUCH NAME IN LINE 1'), ('x = ""\n@ 1,1 get x', '?EMPTY: USE SPACE(20) IN LINE 2'),
                       ('x=1\n@ 1,40 get x', '?OFF THE SCREEN IN LINE 2'), ('x=1\n@ 1,1 get x picture 5', '?WRONG TYPE IN LINE 2'),
                       ('x=1\ndo while .t.\n@ 1,1 get x\nenddo', '?TOO MANY GETS IN LINE 3'), ('x=1\n@ 1,1 get x junk', '?SYNTAX IN LINE 2')):
        check(prog, go(prog, [])[1][:1], [want])
    check('CLEAR drops them', go('x = 1\n@ 1,1 get x\nclear\nread\n? "=", x', K('9') + [CR])[1], ['= 1'])
    check('CLEAR GETS too', go('x = 1\n@ 1,1 get x\nclear gets\nread\n? "=", x', K('9') + [CR])[1], ['= 1'])
    check('READ: once', go('x = 1\n@ 1,1 get x\nread\nread\n? "=", x', K('9') + [CR] + K('8') + [CR])[1], ['= 9'])
    # fields
    F = [('NAME', 'C', 6, 0), ('N', 'N', 5, 1), ('D', 'D', 8, 0), ('L', 'L', 1, 0)]
    t = dbf.write(F, [['Ana', 1.5, '20200101', 'T'], ['Bo', '', '', '']])
    q = 'use t\ngo 2\n%s\nread\nclose\n? "="\n'
    tab = lambda p, keys: dbf.read(go(q % p, keys, t)[0].disk.files[b'T.DBF'][1])[1]
    all4 = '@ 1,1 get name picture "!XXXXX"\n@ 2,1 get n\n@ 3,1 get d\n@ 4,1 get l'
    check('READ: fields', tab(all4, K('eva') + [CR] + K('12.5') + [CR] + K('20211231') + [CR] + K('n') + [CR]),
          [(False, ['Ana', '  1.5', '20200101', 'T']), (False, ['Eva', ' 12.5', '20211231', 'F'])])
    check('READ: empty fields stay so', tab(all4, [CR] * 4), [(False, ['Ana', '  1.5', '20200101', 'T']), (False, ['Bo', '', '', ''])])
    check('READ: a field, a shorter PICTURE', tab('go 1\n@ 1,1 get name picture "!!"\n@ 2,1 get n picture "99"', K('x') + [CR] + K('8') + [CR])[0],
          (False, ['XNa', '  8.0', '20200101', 'T']))
    check('GET: no record', go('use t\ngo bottom\nskip\n@ 1,1 get name', [], t)[1], ['?NO SUCH RECORD IN LINE 4'])
    check('GET: M->', go('use t\nname = "var"\n@ 1,1 get m->name\nread\n? "=" + m->name, name', K('x') + [CR], t)[1], ['=xar Ana'])
    check('USE drops them', go('use t\n@ 1,1 get name\nuse\nread\n? "="', K('x') + [CR], t)[1], ['='])
    # the example
    F = [('NAME', 'C', 16, 0), ('CITY', 'C', 10, 0), ('PHONE', 'C', 9, 0), ('BORN', 'D', 8, 0)]
    c = run(['do address'], disk={b'FRIENDS.DBF': ('S', dbf.write(F, [['Ana Koval', 'Kranj', '555-0142', '19710403'], ['Eva Lipar', 'Bled', '555-0110', '']])),
                                  b'ADDRESS.XB64': P(open(os.path.join(D, 'examples', 'address.xb64')).read())},
            keys=K('n') + K('Jon Kos') + [CR] + K('Ptuj') + [CR] + K('5550199') + [CR] + K('2001-02-03') + [CR] + K('n') + [CR] * 4 +
            K('c') + K('eva') + [CR, DN] + K('Celje') + [F5] + K('b') + [DN, STOP] + K('q'))
    check('ADDRESS.XB64', dbf.read(c.disk.files[b'FRIENDS.DBF'][1])[1],
          [(False, ['Ana Koval', 'Kranj', '555-0142', '19710403']), (False, ['Eva Lipar', 'Celje', '555-0110', '']), (False, ['Jon Kos', 'Ptuj', '555-0199', '20010203'])])



def dates():
    """dates and days: against Python's calendar"""
    import datetime
    rnd = random.Random(7)
    one = datetime.date(1, 1, 1)
    ds = [datetime.date(*d) for d in ((2026, 12, 28), (2024, 2, 28), (2024, 2, 29), (2024, 3, 1), (2023, 12, 31), (2024, 12, 31), (1900, 2, 28), (1900, 3, 1),
          (2000, 2, 29), (2000, 3, 1), (2000, 12, 31), (2001, 1, 1), (1, 3, 1), (9999, 12, 31), (400, 2, 29), (1600, 2, 29), (1601, 1, 1), (2100, 2, 28), (2100, 3, 1))]
    ds += [one + datetime.timedelta(rnd.randrange(60, 3652059)) for _ in range(40)]

    def go(d, k):
        try:
            return (d + datetime.timedelta(k)).isoformat()
        except OverflowError:
            return None
    L = []
    for d in ds:
        e, q = rnd.choice(ds), 'ctod("%s")' % d.isoformat()
        n = rnd.choice((0, 1, 28, 29, 30, 31, 59, 60, 365, 366, 1461, rnd.randrange(100000)))
        L.append(('%s - ctod("%s")' % (q, e.isoformat()), str((d - e).days)))
        L.append(('%s + %d' % (q, n), go(d, n)))
        L.append(('%d + %s' % (n, q), go(d, n)))
        if go(d, -n):
            L.append(('%s - %d' % (q, n), go(d, -n)))
    L += [('ctod("2026-01-31") + 1.9', '2026-02-01'), ('ctod("") + 5 = ctod("")', '.T.'), ('date() - ctod("")', '0'), ('type(date() - 1)', 'D'),
          ('type(date() - date())', 'N'), ('date() + date()', '?WRONG TYPE'), ('5 - date()', '?WRONG TYPE'), ('date() + "a"', '?WRONG TYPE'),
          ('date() + .t.', '?WRONG TYPE'), ('.t. + .t.', '?WRONG TYPE'), ('ctod("0000-03-01") - 1', None), ('year(ctod("2026-12-28") + 14)', '2027'),
          ('ctod("2026-12-28") + 7 * 2 > ctod("2027-01-10")', '.T.')]
    for k in range(0, len(L), 50):
        out, c = answers(['? ' + l for l, _ in L[k:k + 50]] + ['quit'])
        for (l, w), o in zip(L[k:k + 50], out):
            o = (o or '').strip()
            check(l, 'TOO BIG' if w is None and 'BIG' in o else o, 'TOO BIG' if w is None else w)
    bad_ = [(y, m, d) for y in (1900, 2000, 2024, 2026, 2100) for m in range(1, 13) for d in (28, 29, 30, 31)]
    def real(y, m, d):
        try:
            return str(datetime.date(y, m, d))
        except ValueError:
            return ''
    out, c = answers(['? dtoc(ctod("%d-%02d-%02d"))' % t for t in bad_] + ['quit'], steps=200_000_000)
    for t, o in zip(bad_, out):
        check('CTOD %d-%02d-%02d' % t, ''.join(ch for ch in (o or '') if ch.isdigit()), real(*t).replace('-', ''))
    t = dbf.write([('N', 'N', 5, 0)], [['3']])
    c = run(['use t', 'sum n, n*2 for n > 9 to a, b', '? "S", a, b', 'average n for n > 9 to m', '? "A", m', 'display structure', 'quit'], disk={b'T.DBF': ('S', t)})
    check('SUM, AVERAGE over nothing', [w in c.text for w in ('S 0 0', 'A 0', '1 RECORD OF')], [True] * 3)
    t = dbf.write([('D', 'D', 8, 0)], [['20261228'], ['']])
    c = run(['use t', 'replace all d with d + 14', 'close', 'quit'], disk={b'T.DBF': ('S', t)})
    check('REPLACE a date', [r for _, r in dbf.read(c.disk.files[b'T.DBF'][1])[1]], [['20270111'], ['']])


def examples():
    """the example programs with menus, on their own tables (tables.py)"""
    from tables import TABLES

    def ex(name, table, keys, typed):
        pad = [k for x in keys.split() for k in [0] * 40 + [CR if x == '~' else ord(x)]]
        c = run(['set date to "2026-12-28"', 'do ' + name] + typed + ['quit'], keys=pad, steps=40_000_000, disk={
            table.upper().encode() + b'.DBF': ('S', dbf.write(*TABLES[table])),
            name.upper().encode() + b'.XB64': P(open(os.path.join(D, 'examples', name + '.xb64')).read())})
        return [' '.join(l.split()) for l in c.text.split('\n')], [r for _, r in dbf.read(c.disk.files[table.upper().encode() + b'.DBF'][1])[1]]
    def has(name, out, *want):
        check(name, [w for w in want if w not in out], [])
        check(name + ': no error', [l for l in out if l.startswith('?') and l != '? '], [])
    out, t = ex('setlist', 'songs', 'S x F x K x P x Q', ['Am', 'radio'])
    has('SETLIST', out, 'Lamp Post Waltz C 90', 'Square Wave 138', 'Radio Garden is in the set')
    check('SETLIST: kept', t[5], ['Radio Garden', 'Em', '118', '233', 'T'])
    out, t = ex('budget', 'budget', 'N 1 ~ x ~ ~ ~ K x M x Q', [])
    has('BUDGET', out, 'GIFTS 72.00 ******', '12 315.00 74.90')
    check('BUDGET: an empty entry goes', len(t), 15)
    out, t = ex('loans', 'loans', '~ L x O x G c u p ~ B o ~ ~ R x Q', ['tent'])
    has('LOANS', out, 'Marko: joystick, 18 days', 'Lea: tent, 28 days', 'tent is back from Lea')
    check('LOANS: kept', (t[5][3], t[7]), ('T', ['CUP', 'bO', '20270111', 'F']))
    out, t = ex('words', 'words', '', ['voda', 'kruh', 'drevo', ''])
    has('WORDS', out, '2 of 3', 'known well: 0 of 20')
    check('WORDS: kept', sum(int(r[2]) for r in t), 2)


def main():
    fs = (values, arithmetic, tables, random_table, bank, programs, forms, browse, gets, dates, examples)
    named = [f for f in fs if f.__name__ in sys.argv]       # (python3 tests.py browse gets: only these)
    for f in named or fs:
        f()
    print('%d tests, %d failed' % (total, bad))
    return bad


if __name__ == '__main__':
    sys.exit(1 if main() else 0)
