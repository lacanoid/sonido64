"""INCLUDE (0.29), COMMON and PARAMETER (0.29): programs in several files. python3 tests_include.py [c128]
[small | common | big [PARTS]] (the long programs apart, to run side by side)"""
import sys
import sim
from sim import Disk, roms, sys_address
C128 = 'c128' in sys.argv[1:]
PRG = 'fortran128.prg' if C128 else 'fortran.r64'
if C128:
    import sim128
    from sim128 import sys_address
    Machine, ROM = sim128.machine(sim.C64), None
else:
    Machine, ROM = sim.C64, roms()
fails = 0
GROUPS = {'small', 'common', 'big'}
WANT = GROUPS & set(sys.argv[1:]) or GROUPS
GROUP = 'small'


def text(s):
    return s.strip('\n').replace('\n', '\r').encode('latin-1') + b'\r'


def go(files, lines, keys=()):
    d = Disk({n.encode(): ('U', text(s)) for n, s in files.items()})
    c = Machine(lines, keys, d, None, max_steps=400_000_000, **({'rom': ROM} if ROM else {}))
    data = open(PRG, 'rb').read()
    c.load_prg(data)
    return c.run(sys_address(data)), d, c


def check(name, files, lines, want, no=()):
    global fails
    if GROUP not in WANT:
        return None
    out, d, c = go(files, lines + ['BYE'])
    ok = all(w in out for w in ([want] if isinstance(want, str) else want)) and not any(n in out for n in no)
    fails += not ok
    print('%-44s %s' % (name, 'ok' if ok else 'FAIL'))
    if not ok:
        print('  wanted:', want, '\n  got:', repr(out[-900:]))
    return d


import glob
import os
HERE = os.path.dirname(os.path.abspath(__file__))
FAIR = {os.path.basename(f).upper(): open(f).read() for f in glob.glob(HERE + '/examples/parts/*.for')}
if 'make' in sys.argv[1:]:              # the examples' ready programs, for the disk
    for n in ('FAIR', 'BREAKOUT', 'FFT'):
        out, d, c = go(FAIR, ['LOAD "%s"' % n, 'MAKE "%s"' % n, 'BYE'])
        assert n.encode() in d.files, out
        open(HERE + '/disk/fortran/%s.prg' % n.lower(), 'wb').write(d.files[n.encode()][1])
    sys.exit()
SQ = "INTEGER FUNCTION SQ(N)\nSQ = N*N\nEND"
STARS = "SUBROUTINE STARS(N)\nDO I = 1, N\nPRINT *, '*',\nEND DO\nPRINT *\nEND"
MAIN = "PROGRAM BIG\nPRINT *, SQ(7)\nCALL STARS(3)\nEND\nINCLUDE 'SQ'\nINCLUDE 'STARS'"
ALL = {'BIG.FOR': MAIN, 'SQ.FOR': SQ, 'STARS.FOR': STARS}
LR = ['LOAD "BIG"', 'RUN']
check('the example FAIR', FAIR, ['LOAD "FAIR"', 'RUN'], '18 LINES', ['ERROR'])
if not C128:    # (the source to the end of the room: a part is read into the programs' room then)
    check('the source fills the room', {'P.FOR': 'PROGRAM P\n' + ('C ' + 'X' * 59 + '\n') * 79 + "CALL Q\nEND\nINCLUDE 'Q'", 'Q.FOR': "SUBROUTINE Q\nPRINT *, 'Q IS HERE'\nEND"},
          ['LOAD "P"', 'RUN'], '\nQ IS HERE', ['ERROR'])
check('two parts', ALL, LR, [' 49\n***'], ['ERROR'])
check('twice; the source whole', ALL, LR + ['RUN', 'LIST'], [' 49\n***', "60 INCLUDE 'STARS'"], ['ERROR', 'N*N'])
check('no main file name (typed in)', ALL, ['10 PRINT *, SQ(5)', '20 END', "30 INCLUDE 'SQ'", 'RUN'], ' 25', ['ERROR'])
check('lines counted', ALL, LR, '6 LINES')
d = check('MAKE keeps its name', ALL, ['LOAD "BIG"', 'MAKE "OUT"'], 'READY', ['ERROR'])
ok = not d or b'OUT' in d.files and len(d.files) == 6    # (SQ.OBJ, STARS.OBJ)
fails += not ok
print('%-44s %s' % ('  OUT is there', 'ok' if ok else 'FAIL'))
d = check('SAVE after RUN keeps its name', ALL, LR + ['70 C X', 'SAVE'], ' 49', ['ERROR'])
ok = not d or d.files[b'BIG.FOR'][1].endswith(b'C X\r') and d.files[b'STARS.FOR'][1] == text(STARS)
fails += not ok
print('%-44s %s' % ('  BIG.FOR changed, not the parts', 'ok' if ok else 'FAIL'))
check('lines put in the middle', {'A.FOR': "INTEGER B(4)\nINCLUDE 'FILL'\nPRINT *, B(1), B(4)\nEND",
                                  'FILL.FOR': "DO I = 1, 4\nB(I) = I * 10\nEND DO"}, ['LOAD "A"', 'RUN'], ' 10 40', ['ERROR'])
check('no ending: NAME itself', {'A.FOR': "PRINT *, 1\nEND\nINCLUDE 'P'", 'P': "SUBROUTINE Q\nEND"}, ['LOAD "A"', 'RUN'], ' 1\n', ['ERROR'])
check('an empty part', {'A.FOR': "INCLUDE 'P'\nPRINT *, 2\nEND", 'P.FOR': ""}, ['LOAD "A"', 'RUN'], ' 2\n', ['ERROR'])
check('a FORMAT in the part', {'A.FOR': "CALL S(7)\nEND\nINCLUDE 'P'", 'P.FOR': "SUBROUTINE S(N)\nWRITE (*,10) N\n10 FORMAT ('N=',I4)\nEND"},
      ['LOAD "A"', 'RUN'], 'N=   7', ['ERROR'])
check('the same label in main and part', {'A.FOR': "WRITE (*,10) 1\n10 FORMAT ('M',I3)\nCALL S(7)\nEND\nINCLUDE 'P'",
      'P.FOR': "SUBROUTINE S(N)\nWRITE (*,10) N\n10 FORMAT ('N=',I4)\nEND"}, ['LOAD "A"', 'RUN'], 'M  1\nN=   7', ['ERROR'])
# errors: the part, its line
E = "?%s ERROR IN %s"
check('an error in a part', dict(ALL, **{'SQ.FOR': "INTEGER FUNCTION SQ(N)\nSQ = (N*N\nEND"}), LR, E % ('SYNTAX', '20 OF SQ.FOR'))
check('an error in main after a part', dict(ALL, **{'BIG.FOR': "INCLUDE 'SQ'\nX = (1\nEND"}), LR, E % ('SYNTAX', '20\n'))
check('then a good run', dict(ALL, **{'BAD.FOR': "INCLUDE 'NOPE'\nEND"}), ['LOAD "BAD"', 'RUN'] + LR, [E % ('FILE NOT FOUND', '10\n'), ' 49\n***'])
two = {'A.FOR': "PRINT *, TW(3)\nCALL STARS(2)\nEND\nINCLUDE 'P'\nINCLUDE 'STARS'", 'STARS.FOR': STARS,
       'P.FOR': "INTEGER FUNCTION TW(N)\nINCLUDE 'Q'\nTW = N * K\nEND\nINTEGER FUNCTION TX(N)\nINCLUDE 'Q'\nTX = N + K\nEND", 'Q.FOR': "K = 100"}
check('a part in a part', two, ['LOAD "A"', 'RUN', 'RUN'], ' 300\n**\n\nREADY.\nRUN', ['ERROR'])
check('an error in the inner one', dict(two, **{'Q.FOR': 'C X\nK = (1'}), ['LOAD "A"', 'RUN'], E % ('SYNTAX', '20 OF Q.FOR'))
check('an error after the inner one', dict(two, **{'P.FOR': "INTEGER FUNCTION TW(N)\nINCLUDE 'Q'\nTW = N * (K\nEND"}), ['LOAD "A"', 'RUN'], E % ('SYNTAX', '30 OF P.FOR'))
check('the inner one is not there', dict(two, **{'P.FOR': "INTEGER FUNCTION TW(N)\nINCLUDE 'NO'\nEND"}), ['LOAD "A"', 'RUN'], E % ('FILE NOT FOUND', '20 OF P.FOR'))
check('three deep: no', dict(two, **{'Q.FOR': "INCLUDE 'STARS'"}), ['LOAD "A"', 'RUN'], E % ('INCLUDE TOO DEEP', '10 OF Q.FOR'))
check('no name', {}, ['10 INCLUDE', '20 END', 'RUN'], E % ('SYNTAX', '10'))
check('a variable called INCLUDE', {}, ['10 INCLUDE = 5', '20 PRINT *, INCLUDE', '30 END', 'RUN'], ' 5')
check('in an IF: no', ALL, ["10 IF (1 .EQ. 1) INCLUDE 'SQ'", '20 END', 'RUN'], E % ('SYNTAX', '10'))
check('a part that is not ended', {'A.FOR': "PRINT *, 1\nEND\nINCLUDE 'P'", 'P.FOR': "SUBROUTINE Q\nDO I = 1, 3\nEND"},
      ['LOAD "A"', 'RUN'], E % ('BLOCK', '30 OF P.FOR'))


GROUP = 'big'
# big: more text in all than the editor holds, by one-page parts
def unit(k, n):
    return "SUBROUTINE S%d(N)\n" % k + "\n".join("C %02d %s" % (i, 'X' * 60) for i in range(n)) + "\nN = N + %d\nEND" % k


def big(k, n):
    f = {'P%d.FOR' % i: unit(i, n) for i in range(1, k + 1)}
    f['A.FOR'] = "N = 0\n" + "\n".join("CALL S%d(N)" % i for i in range(1, k + 1)) + "\nPRINT *, N\nEND\n" \
        + "\n".join("INCLUDE 'P%d'" % i for i in range(1, k + 1))
    return f, sum(map(len, f.values()))


for k, n in ((3, 20), (6, 40), (7, 66)) if not C128 else ((6, 40), (3, 100)):
    if sys.argv[-1].isdigit() and k != int(sys.argv[-1]):
        continue
    f, size = big(k, n)
    check('%d parts of %d lines, %d characters' % (k, n, size), f, ['LOAD "A"', 'RUN', 'RUN'], ' %d\n' % (k * (k + 1) // 2), ['ERROR'])
GROUP = 'small'
f, size = big(1, 120 if not C128 else 500)
check('a part too big', f, ['LOAD "A"', 'RUN', 'LIST 10'], [E % ('OUT OF MEMORY', '50\n'), '10 N = 0'])
if not C128:
    R = {'A.FOR': "REAL X, HALF\nX = HALF(3.0)\nPRINT *, X\nEND\nINCLUDE 'H'", 'H.FOR': "REAL FUNCTION HALF(A)\nREAL A\nHALF = A / 2\nEND"}
    check('a REAL function in a part', R, ['LOAD "A"', 'RUN'], ' 1.5', ['ERROR'])
    R['A.FOR'] = "K = HALF(8.0)\nPRINT *, K\nEND\nINCLUDE 'H'"
    check('REAL only in the part', R, ['LOAD "A"', 'RUN'], ' 4', ['ERROR'])
# ---------------- COMMON, PARAMETER ----------------
GROUP = 'common'


def c(name, src, want, no=('ERROR',), **files):
    return check(name, dict({'A.FOR': src}, **{k + '.FOR': v for k, v in files.items()}), ['LOAD "A"', 'RUN'], want, no if want[0] != '?' else ())


c('one shared', "COMMON N\nN = 5\nCALL S\nPRINT *, N\nEND\nSUBROUTINE S\nCOMMON M\nM = M + 1\nEND", ' 6\n')
c('two blocks, names, both ways', """COMMON /A/ I, J
COMMON /B/ K(3), L
I = 1
J = 2
K(1) = 10
K(3) = 30
L = 4
CALL S
PRINT *, I, J, K(2), L
END
SUBROUTINE S
COMMON /B/ N(3), M /A/ II, JJ
PRINT *, II, JJ, N(1), N(3), M
N(2) = 20
JJ = 7
M = 9
END""", ' 1 2 10 30 4\n 1 7 20 9\n')
c('a block in several lines', "COMMON /A/ I\nCOMMON /A/ J, K\nCOMMON X\nI=1\nJ=2\nK=3\nX=4\nCALL S\nEND\nSUBROUTINE S\nCOMMON // Y\nCOMMON /A/ I,J\nCOMMON /A/ K\nPRINT *, I, J, K, Y\nEND", ' 1 2 3 4\n')
c('sizes said before, in both', """INTEGER B(40,25), A(100), Z
COMMON /M/ A, Q, B
A(100) = 5
Q = 6
B(40,25) = 7
B(1,1) = 8
CALL S
PRINT *, B(2,2)
END
SUBROUTINE S
INTEGER L1, B(40,25), L2(5), A(100), L3
COMMON /M/ A, Q, B
L1 = 11
L2(1) = 12
L2(5) = 15
L3 = 13
PRINT *, A(100), Q, B(40,25), B(1,1)
B(2,2) = L1 + L2(1) + L3 + L2(5)
END""", ' 5 6 7 8\n 51\n')
# the room a variable had of its own is given back: ten routines with 2,000 bytes each
c('room given back', "INTEGER B(40,25)\nCOMMON B\nB(1,1)=1\n" + ''.join("CALL S%d\n" % i for i in range(9)) + "PRINT *, B(1,1)\nEND\n"
  + '\n'.join("SUBROUTINE S%d\nINTEGER B(40,25), C(2,2)\nCOMMON B\nC(1,1) = 1\nC(2,2) = 3\nB(1,1) = B(1,1) * 2 + C(1,1) - 1\nEND" % i for i in range(5))
  + '\n' + '\n'.join("SUBROUTINE S%d\nINTEGER B(40,25)\nCOMMON B\nB(1,1) = B(1,1) * 2\nEND" % i for i in range(5, 9)), ' 512\n')
c('dummies and a function beside it', "COMMON /G/ N\nN = 3\nPRINT *, F(4), F(N)\nEND\nINTEGER FUNCTION F(K)\nINTEGER L(10), M\nCOMMON /G/ M\nL(10) = K\nF = L(10) * M\nEND", ' 12 9\n')
c('longer in the second', "COMMON I\nI = 1\nCALL S\nCALL T\nEND\nSUBROUTINE S\nCOMMON I, J(5)\nJ(5) = 8\nEND\nSUBROUTINE T\nCOMMON I, J(5)\nPRINT *, I, J(5)\nEND", ' 1 8\n')
c('DATA in it', "COMMON /A/ N, K(3)\nDATA N /5/, K /1,2,3/\nCALL S\nEND\nSUBROUTINE S\nCOMMON /A/ N, K(3)\nPRINT *, N, K(1), K(3)\nEND", ' 5 1 3\n')
c('COMMON in a part, used in parts', "PROGRAM G\nINCLUDE 'COM'\nLIVES = 3\nCALL HIT\nPRINT *, LIVES, MAP(2)\nEND\nINCLUDE 'P'", ' 2 77\n',
  COM="PARAMETER (N = 50)\nINTEGER MAP(N)\nCOMMON /GAME/ LIVES, MAP", P="SUBROUTINE HIT\nINCLUDE 'COM'\nLIVES = LIVES - 1\nMAP(2) = 77\nEND")
c('mismatch: an array', "COMMON N(5)\nEND\nSUBROUTINE S\nCOMMON N\nEND", "?COMMON MISMATCH ERROR IN 40")
c('mismatch: its size', "COMMON N(5)\nEND\nSUBROUTINE S\nCOMMON N(6)\nEND", "?COMMON MISMATCH ERROR IN 40")
c('mismatch: 2-D', "COMMON N(2,3)\nEND\nSUBROUTINE S\nCOMMON N(3,2)\nEND", "?COMMON MISMATCH ERROR IN 40")
c('too late', "COMMON N\nN = 5\nCOMMON M\nEND", "?COMMON TOO LATE ERROR IN 30")
c('a dummy', "COMMON N\nEND\nSUBROUTINE S(N)\nCOMMON N\nEND", "?REDEFINED ERROR IN 40")
c('twice the same', "COMMON N, M\nEND\nSUBROUTINE S\nCOMMON N, N\nEND", "?REDEFINED ERROR IN 40")
c('nothing in it', "COMMON\nEND", "?SYNTAX ERROR IN 10")
c('no end of its name', "COMMON /A N\nEND", "?SYNTAX ERROR IN 10")
c('nine blocks', '\n'.join("COMMON /B%d/ N%d" % (i, i) for i in range(9)) + '\nEND', "?TABLE FULL ERROR IN 90")
c('49 variables', '\n'.join("COMMON /B/ " + ','.join("N%d" % (i * 10 + j) for j in range(10)) for i in range(5)) + '\nEND', "?TABLE FULL ERROR IN 50")
c('48 variables', '\n'.join("COMMON /B/ " + ','.join("N%d" % (i * 12 + j) for j in range(12)) for i in range(4)) + '\nN47 = 47\nCALL S\nEND\nSUBROUTINE S\n'
  + '\n'.join("COMMON /B/ " + ','.join("M%d" % (i * 12 + j) for j in range(12)) for i in range(4)) + '\nPRINT *, M47\nEND', ' 47\n')
# PARAMETER
c('whole numbers', "PARAMETER (W = 40, H = W/2 + 5*2 - 1, M = -3, L = 100/7/2*3)\nINTEGER A(W), B(H,2)\nA(W) = H\nB(H,2) = M\nPRINT *, W, H, M, A(40), B(29,2), W*2, -M, M*M, L\nEND",
  ' 40 29 -3 29 -3 80 3 9 21\n')
c('names as sizes', "PARAMETER (N = 6, M = 2)\nINTEGER A(N), B(N,M), C(3,M)\nCOMMON /X/ Q(N), R\nA(N) = 1\nB(N,M) = 2\nC(3,M) = 3\nQ(N) = 4\nR = 5\nPRINT *, A(N), B(N,M), C(3,2), Q(6), R, MOD(N,4), MAX(M,N)\nEND", ' 1 2 3 4 5 2 6\n')
c('in DO, DATA, IF', "PARAMETER (N = 3, M = -1)\nINTEGER A(3)\nDATA A /N, M, -M/\nDO I = N, 1, M\nPRINT *, A(I),\nEND DO\nIF (A(1) .EQ. N) PRINT *, 'Y'\nEND", ' 1 -1 3Y\n')
c('of one routine only', "PARAMETER (N = 3)\nPRINT *, N\nCALL N1(N)\nEND\nSUBROUTINE N1(N)\nN2 = N + 1\nPRINT *, N2\nN = 9\nPRINT *, N\nEND", ' 3\n 4\n 9\n')
c('declared first', "INTEGER W\nPARAMETER (W = 7)\nPRINT *, W\nEND", ' 7\n')
c('a value given: no', "PARAMETER (N = 3)\nN = 4\nEND", "?SYNTAX ERROR IN 20")
c('by 0', "PARAMETER (N = 3/0)\nEND", "?SYNTAX ERROR IN 10")
c('not a number', "PARAMETER (N = K)\nEND", "?SYNTAX ERROR IN 10")
c('twice', "PARAMETER (N = 3, N = 4)\nEND", "?SYNTAX ERROR IN 10")
c('an array\'s name', "INTEGER N(3)\nPARAMETER (N = 3)\nEND", "?REDEFINED ERROR IN 20")
c('17 of them', '\n'.join("PARAMETER (N%d = %d)" % (i, i) for i in range(17)) + '\nEND', "?TABLE FULL ERROR IN 170")
c('16 of them', '\n'.join("PARAMETER (N%d = %d)" % (i, i) for i in range(16)) + '\nPRINT *, N0, N15\nEND', ' 0 15\n')
check('errors leave nothing behind', {'A.FOR': "PARAMETER (N = 3)\nCOMMON N\nEND", 'B.FOR': "N = 4\nPRINT *, N\nEND"},
      ['LOAD "A"', 'RUN', 'LOAD "B"', 'RUN'], [E % ('SYNTAX', '20'), ' 4\n'])
check('HELP', {}, ['HELP'], ["COMMON /N/", "EDIT: 10 TEXT (A LINE)  10 (DELETES IT)", "CLOSE(2)"] if not C128 else 'EDIT', ['ERROR'])
if not C128:
    c('REALs in COMMON', "REAL X, A(3)\nCOMPLEX Z\nCOMMON /R/ X, N, A, Z\nX = 1.5\nN = 2\nA(3) = 2.5\nZ = (1.0, 2.0)\nCALL S\nEND\nSUBROUTINE S\nREAL Y, B(3)\nCOMPLEX W\nCOMMON /R/ Y, M, B, W\nPRINT *, Y, M, B(3), W\nEND",
      ' 1.5 2 2.5 (1,2)\n')
    c('mismatch: REAL', "REAL X\nCOMMON X\nEND\nSUBROUTINE S\nCOMMON X\nEND", "?COMMON MISMATCH ERROR IN 50")
    c('IMPLICIT REAL', "IMPLICIT REAL (A-H,O-Z)\nCOMMON X, N\nX = 0.5\nN = 3\nCALL S\nEND\nSUBROUTINE S\nIMPLICIT REAL (A-H,O-Z)\nCOMMON Y, K\nPRINT *, Y, K\nEND", ' .5 3\n')
    c('PI', "REAL R\nPARAMETER (PI = 3.14159, TWO = 2, E = -1.5)\nREAL HALF\nPARAMETER (HALF = -5)\nR = TWO\nPRINT *, PI*R*R, E, HALF, -E\nEND", ' 12.56636 -1.5 -5 1.5\n')
    c('a whole one below 0 and a REAL', "REAL R\nPARAMETER (M = -5)\nR = M\nPRINT *, R, R*M, M+0.5\nEND", ' -5 25 -4.5\n')
    c('DATA, REAL', "REAL R(3)\nPARAMETER (M = -5, PI = 3.5)\nDATA R /M, -M, PI/\nPRINT *, R(1), R(2), R(3)\nEND", ' -5 5 3.5\n')
    c('INTEGER, a REAL given', "INTEGER N\nPARAMETER (N = 2.5)\nEND", "?TYPE MISMATCH ERROR IN 20")
    c('more than one REAL', "PARAMETER (N = 1 + 2.5)\nEND", "?SYNTAX ERROR IN 10")
print('FAILURES:', fails)
sys.exit(fails > 0)
