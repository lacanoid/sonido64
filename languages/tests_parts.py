"""A program in parts, each compiled once to its .OBJ and linked (docs/languages/PARTS.md):
python3 tests_parts.py [c128] [1/3 ..]. Every program runs as one program too (no FORTRAN.LIB, or
on the C128 as one file), and made: the three must say the same."""
import re
import sys
import sim
from sim import Disk, roms, sys_address
C128 = 'c128' in sys.argv[1:]
PRG = open('fortran128.prg' if C128 else 'fortran.r64', 'rb').read()
if C128:
    import sim128
    from sim128 import sys_address
    Machine, ROM = sim128.machine(sim.C64), None
else:
    Machine, ROM = sim.C64, roms()
PART = next((tuple(map(int, a.split('/'))) for a in sys.argv[1:] if '/' in a), (1, 1))
fails = count = 0


def text(s):
    return s.strip('\n').upper().replace('\n', '\r').encode('latin-1') + b'\r'


def disk(files):
    return Disk({n.encode(): ('U', text(s)) for n, s in files.items()})


def go(d, lines, prg=PRG):
    c = Machine(list(lines), (), d, None, max_steps=600_000_000, **({'rom': ROM} if ROM else {}))
    c.load_prg(prg)
    try:
        return c.run(sys_address(prg))
    except Exception as e:
        return ''.join(chr(x) for x in c.out) + '\n** %s at %04X' % (e, c.mpu.pc)


def bare(t):
    return t.replace('<CLR>', '').strip('\n')


def said(t):
    """what the last RUN of the program printed"""
    t = t.split('LINES, ')[-1]
    return bare(t[t.index('\n') + 1:].split('\nREADY.')[0]) if '\n' in t else t


def mine():
    global count
    count += 1
    return count % PART[1] == PART[0] % PART[1]


def ok(name, good, why=''):
    global fails
    fails += not good
    print('%-50s %s' % (name, 'ok' if good else 'FAIL'))
    if not good:
        print('   ', repr(why)[-1100:])


def whole(files, main):
    """the files' text put where their INCLUDE stands"""
    t = text(files[main]).decode('latin-1')
    def put(m):
        n = m[1] if '.' in m[1] else m[1] + '.FOR'
        return whole(files, n if n in files else m[1])
    return re.sub(r"(?<![^\r])INCLUDE '([^']*)'\r", put, t)


def same(name, files, main='T.FOR', want=None, run=True):
    """as one program, in parts (twice: the second time nothing is compiled but the main file), made"""
    if not mine():
        return
    d1 = Disk({b'W.FOR': ('U', whole(files, main).encode('latin-1'))})
    one = said(go(d1, ['LOAD "W"', 'RUN', 'BYE'])) if run else want
    if run and ('ERROR' in one or '\n** ' in one or want is not None and one != want):
        return ok(name, False, 'as one: ' + one)
    d = disk(files)
    parts = [p for p in re.findall(r"INCLUDE '([^'.]*)", text(files[main]).decode())]
    if run:
        t = go(d, ['LOAD "%s"' % main, 'RUN', 'BYE'])
        if said(t) != one:
            return ok(name, False, 'as one: ' + one + ' / in parts: ' + t)
        t = go(d, ['LOAD "%s"' % main, 'RUN', 'BYE'])
        if said(t) != one or 'COMPILING ' in t:
            return ok(name, False, 'again: ' + t)
    t = go(d, ['LOAD "%s"' % main, 'MAKE "P"', 'BYE'])
    if b'P' not in d.files or run and 'COMPILING ' in t:
        return ok(name, False, 'made: ' + t)
    p = bytes(d.files[b'P'][1])
    t = bare(go(Disk({}), [], p))
    ok(name + ' (%d bytes)' % len(p), t == one.strip('\n'), 'made, run: ' + t + ' / wanted: ' + one)


def says(name, files, want, lines=('RUN',), no='\0', after=None):
    if not mine():
        return
    d = disk(files)
    t = go(d, ['LOAD "T"'] + list(lines) + ['BYE'])
    ok(name, want in t and no not in t and '\n** ' not in t and (after is None or after(d)), t + repr(list(d.files)))


A = {'T.FOR': """PROGRAM T
INTEGER A(3,2), F
DATA N /7/
A(2,1) = 5
A(3,2) = F(N)
PRINT *, 'SUM', A(2,1) + A(3,2), N
CALL NAMES
END
INCLUDE 'Q'
C A REMARK
INCLUDE 'Z.FOR'
""", 'Q.FOR': """SUBROUTINE NAMES
INTEGER V(4), W(5,3)
DATA V /1,2,3,4/
W(5,3) = 9
W(1,1) = 23000
PRINT *, 'PART', V(1) + V(4), W(5,3), W(1,1)
CALL TWO(V)
END
INTEGER FUNCTION F(K)
F = K*K
END""", 'Z.FOR': """SUBROUTINE TWO(V)
INTEGER F, V(4)
DATA M /3/
PRINT 10, F(9), V(3), M
10 FORMAT('TWO ', I4, I4, I4)
DO 20 I = 1, 3
IF (I .EQ. 2) GO TO 20
PRINT *, I
20 CONTINUE
CALL BACK
END"""}
B = dict(A, **{'T.FOR': A['T.FOR'].replace("END\n", "END\nSUBROUTINE BACK\nPRINT *, 'BACK'\nEND\n", 1)})
same('two parts, DATA, arrays, a call into the main file', B)
COMS = "COMMON /BOARD/ G(5,4), N, L(300)\nCOMMON KT"
C = {'COMS.FOR': COMS, 'T.FOR': """PROGRAM T
INCLUDE 'COMS'
COMMON /OWN/ X9(3)
N = 4
G(5,4) = 77
G(1,1) = 11
L(300) = 300
KT = 5
X9(3) = 1
CALL ONE
PRINT *, G(2,3), N, L(1), L(300), KT, X9(3)
CALL AGAIN
END
SUBROUTINE AGAIN
COMMON /OWN/ X9(3)
INCLUDE 'COMS'
PRINT *, 'OWN', X9(3), G(5,4), KT
END
INCLUDE 'ONE'
INCLUDE 'TWO'
""", 'ONE.FOR': """SUBROUTINE ONE
INTEGER B(3,2)
INCLUDE 'COMS'
B(3,2) = 6
PRINT *, 'ONE', G(5,4), G(1,1), L(300), N, KT, B(3,2)
G(2,3) = 23
L(1) = N*100
CALL TWO
N = N + 1
END""", 'TWO.FOR': """SUBROUTINE TWO
COMMON /HID/ H(6)
INCLUDE 'COMS'
H(6) = 8
CALL HIDE
KT = KT + G(2,3)
END
SUBROUTINE HIDE
COMMON /HID/ H(6)
PRINT *, 'HID', H(6)
END"""}
same('COMMON in several files, from a text', C)
P = {'DEF.FOR': "PARAMETER (W = 7, H = W*2)", 'T.FOR': """PROGRAM T
INCLUDE 'DEF'
INTEGER S(W)
S(W) = H
PRINT *, 'H', S(W)
CALL PP
END
INCLUDE 'PP'""", 'PP.FOR': """SUBROUTINE PP
INCLUDE 'DEF'
PRINT *, W, H
END"""}
same('PARAMETER from a text', P)
if not C128:
    same('REAL: constants, functions, arguments', {'T.FOR': """PROGRAM T
REAL X, HALF, R(3)
X = HALF(3.0)
PRINT *, X
R(2) = 1.25
CALL SHOW(R)
PRINT *, R(3)
END
INCLUDE 'H'
INCLUDE 'S'""", 'H.FOR': """REAL FUNCTION HALF(Y)
REAL Y
HALF = Y / 2.0
END""", 'S.FOR': """SUBROUTINE SHOW(R)
REAL R(3), HALF, PI
DATA PI /3.14159/
R(3) = HALF(R(2)) + PI
PRINT 5, R(3), SQRT(2.0)
5 FORMAT(F8.3, F8.4)
END"""})
    same('REAL in a part only', {'T.FOR': "PROGRAM T\nCALL S\nPRINT *, 'BACK'\nEND\nINCLUDE 'S'",
                                 'S.FOR': "SUBROUTINE S\nREAL X\nX = 1.5\nPRINT *, X*3.0\nEND"})
    same('COMPLEX in a part only', {'T.FOR': "PROGRAM T\nCALL S\nEND\nINCLUDE 'S'",
                                    'S.FOR': "SUBROUTINE S\nCOMPLEX Z\nZ = (1.0, 2.0)\nPRINT *, Z*Z\nEND"})
    same('COMPLEX, COMMON with REAL', {'T.FOR': "PROGRAM T\nCOMPLEX Z\nREAL X\nCOMMON /C/ Z, X\nZ = (1.0, 2.0)\nX = 2.5\nCALL S\nPRINT *, Z, X\nEND\nINCLUDE 'S'",
                                       'S.FOR': "SUBROUTINE S\nCOMPLEX Z\nREAL X\nCOMMON /C/ Z, X\nPRINT *, X\nZ = Z*Z\nX = X + 1.0\nEND"})
# larger than RUN can hold: MAKE
V = [0] * 10                    # (what such a part works out)
for i in range(40):
    V[i % 9 + 1] = i + V[1] * 2 - V[2]
WANTS = V[3]
FILL = "SUBROUTINE F%d\nINTEGER A(%d)\n" + ''.join("A(%d) = %d + A(1)*2 - A(2)\n" % (i % 9 + 1, i) for i in range(40)) + "PRINT *, 'F%d', A(3)\nEND"
N = 7 if C128 else 6
same('a made program to $%s' % ('C000' if C128 else 'A000'), dict({'T.FOR': "PROGRAM T\n" + ''.join("CALL F%d\n" % i for i in range(N)) + "END\n" + ''.join("INCLUDE 'F%d'\n" % i for i in range(N))},
     **{'F%d.FOR' % i: FILL % (i, 40 + i, i) for i in range(N)}), run=False, want='\n'.join('F%d %d' % (i, WANTS) for i in range(N)))
says('... RUN says so', dict({'T.FOR': "PROGRAM T\n" + ''.join("CALL F%d\n" % i for i in range(N)) + "END\n" + ''.join("INCLUDE 'F%d'\n" % i for i in range(N))},
     **{'F%d.FOR' % i: FILL % (i, 40 + i, i) for i in range(N)}), 'OUT OF MEMORY')
# what is wrong is said, and where
says('an error in a part', dict(B, **{'Z.FOR': B['Z.FOR'].replace('CALL BACK', 'CALL = (')}), 'ERROR IN 100 OF Z.FOR')
says('a part that is not there', dict(B, **{'T.FOR': B['T.FOR'].replace("'Q'", "'QQ'")}), '?FILE NOT FOUND ERROR IN 120')
says('a routine nobody has', dict(B, **{'T.FOR': B['T.FOR'].replace('CALL NAMES', 'CALL NAMED')}), '?UNDEFINED NAMED')
says('... called from a part', A, '?UNDEFINED BACK IN Z')
says('... MAKE: nothing stays on the disk', A, '?UNDEFINED BACK IN Z', ['MAKE "P"'], after=lambda d: b'P' not in d.files)
says('a routine twice', dict(B, **{'Z.FOR': B['Z.FOR'] + '\nSUBROUTINE NAMES\nEND'}), '?REDEFINED NAMES IN Z')
says('another count of arguments', dict(B, **{'Z.FOR': B['Z.FOR'].replace('F(9)', 'F(9,1)')}), '?ARGUMENT COUNT: F IN Z')
if not C128:
    says('another type', dict(B, **{'Q.FOR': B['Q.FOR'].replace('INTEGER FUNCTION', 'REAL FUNCTION')}), '?TYPE MISMATCH: F')
says('COMMON of another size', dict(C, **{'TWO.FOR': C['TWO.FOR'].replace("INCLUDE 'COMS'", "COMMON /BOARD/ G(5,4), N, L(200)\nCOMMON KT")}), '?COMMON MISMATCH')
says('... in the main file', dict(C, **{'T.FOR': C['T.FOR'].replace("INCLUDE 'COMS'", "COMMON /BOARD/ G(5,4), N, L(200)\nCOMMON KT")}), '?COMMON MISMATCH')
# what is out of date is compiled again
def later(name, files, change, want, lines=(), no='\0'):
    if not mine():
        return
    d = disk(files)
    go(d, ['LOAD "T"', 'RUN', 'BYE'])
    d.files.update({n.encode(): ('U', text(s)) for n, s in change.items()})
    t = go(d, list(lines) + ['LOAD "T"', 'RUN', 'BYE'])
    ok(name, all(w in t for w in want) and no not in t and '\n** ' not in t, t)
later('a longer source', B, {'Q.FOR': B['Q.FOR'].replace("K*K", "K*K+1" + "\nC" + " REMARK" * 10 + ("\nC" + " REMARK" * 10) * 3)}, ['COMPILING Q.FOR', 'TWO   82'], no='COMPILING Z')
later('an included text, as long as before', P, {'DEF.FOR': P['DEF.FOR'].replace('7', '8')}, ['COMPILING PP.FOR', 'H 16\n 8 16'])
later('SAVE in FORTRAN', B, {}, ['COMPILING Q.FOR', 'TWO   90'], ['LOAD "Q"', '100 F = K*10', 'SAVE'], no='COMPILING Z')
if mine():
    d = disk(B)
    go(d, ['LOAD "T"', 'RUN', 'BYE'])
    t = go(d, ['LOAD "T"', 'MAKE "P" /A', 'BYE'])
    ok('MAKE /A: all anew', 'COMPILING Q' in t and 'COMPILING Z' in t and b'P' in d.files, t)
    del d.files[b'Q.FOR']
    t = go(d, ['LOAD "T"', 'RUN', 'BYE'])
    ok('the .OBJ alone, without its source', 'COMPILING Q' not in t and 'TWO   81' in t, t)
    d.files[b'Z.OBJ'] = ('P', d.files[b'Z.OBJ'][1][:2] + b'XX' + d.files[b'Z.OBJ'][1][4:])
    t = go(d, ['LOAD "T"', 'RUN', 'BYE'])
    ok('another version\'s .OBJ', 'COMPILING Z' in t and 'TWO   81' in t, t)
if mine() and not C128:
    d = disk(B)
    d.nolib = True
    t = go(d, ['LOAD "T"', 'RUN', 'BYE'])
    ok('without FORTRAN.LIB: as one program', 'COMPILING Q' not in t and 'TWO   81' in t and b'Q.OBJ' not in d.files, t)
import glob
import os
EX = {os.path.basename(f).upper(): open(f).read() for f in glob.glob(os.path.dirname(os.path.abspath(__file__)) + '/examples/parts/*.for')}
same('the example FAIR', EX, 'FAIR.FOR')
if mine():
    d = disk(EX)
    t = go(d, ['LOAD "BREAKOUT"', 'MAKE "B"', 'BYE'])
    ok('the example BREAKOUT, made (%d bytes)' % len(d.files.get(b'B', ('', b''))[1]), b'B' in d.files and all(k in d.files for k in (b'BAT.OBJ', b'BRICKS.OBJ', b'SCORE.OBJ')), t)
if mine():
    d = disk(EX)
    t = go(d, ['LOAD "FFT"', 'MAKE "F"', 'BYE'])
    ok('the example FFT, made (%d bytes)' % len(d.files.get(b'F', ('', b''))[1]), b'F' in d.files and b'BARS.OBJ' in d.files, t)
print('FAILURES:', fails)
sys.exit(1 if fails else 0)
