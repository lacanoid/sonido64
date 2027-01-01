#!/usr/bin/env python3
import re
import sys
import math
from sim import session, roms
ROM = roms()
PART, OF = map(int, sys.argv[1:3]) if sys.argv[2:] else (0, 1)   # (PART OF: some of them, side by side)

def prog(src):
    lines = []
    for i, l in enumerate(src.strip('\n').split('\n')):
        lines.append('%d %s' % ((i + 1) * 10, l))
    return lines

def run(src, inp=(), extra=(), **kw):
    text, c = session(['NEW'] + prog(src) + ['RUN'] + list(inp) + list(extra), **kw)
    out = text.split('\nRUN\n', 1)[1] if '\nRUN\n' in text else text
    out = out.rsplit('\nREADY.', 1)[0]
    out = re.sub(r'^COMPILING\.\.\.[^\n?]*(\n(?!\?))?', '', out)   # (0.20) said before each compile; how far, how long
    return out, c

TESTS = []
def t(name, src, expect, inp=()):
    TESTS.append((name, src, expect, inp))

t('arith', """
PRINT *, 1+2*3, (1+2)*3, 7/2, -7/2, MOD(-7,2), 2**10, -2**2
PRINT *, 32767+1, -32768/(-1)
END""", " 7 9 3 -3 -1 1024 -4\n -32768 -32768")
t('vars and precedence', """
A = 10
B = 3
C2 = A*B - A/B + MOD(A,B)
PRINT *, 'C2=', C2
PRINT *, ABS(-5), MIN(4,9), MAX(4,9), MIN(-3,2)
END""", "C2= 28\n 5 4 9 -3")
t('if forms', """
DO 10 I = 1, 4
IF (I .EQ. 1) THEN
PRINT *, 'ONE'
ELSE IF (I == 2) THEN
PRINT *, 'TWO'
ELSE IF (I .LT. 4 .AND. .NOT. I .EQ. 2) THEN
PRINT *, 'THREE'
ELSE
PRINT *, 'BIG', I
END IF
10 CONTINUE
IF (5 > 3) PRINT *, 'YES'
IF (5 < 3) PRINT *, 'NO'
IF (-2) 20, 30, 40
20 PRINT *, 'NEG'
GO TO 50
30 PRINT *, 'ZERO'
40 PRINT *, 'POS'
50 STOP
END""", "ONE\nTWO\nTHREE\nBIG 4\nYES\nNEG")
t('do loops', """
S = 0
DO I = 1, 100
S = S + I
END DO
PRINT *, 'SUM', S, 'I', I
DO 20 K = 10, 1, -3
PRINT *, K,
20 CONTINUE
PRINT *
DO J = 5, 1
PRINT *, 'NEVER'
END DO
N = 0
DO WHILE (N < 5)
N = N + 2
END DO
PRINT *, N
DO I = 1, 10
IF (I == 4) EXIT
PRINT *, I,
END DO
PRINT *
DO 30 I = 1, 3
DO 30 J = 1, 2
PRINT *, I*10+J,
30 CONTINUE
PRINT *
END""", "SUM 5050 I 101\n 10 7 4 1\n 6\n 1 2 3\n 11 12 21 22 31 32")
t('arrays', """
INTEGER A(10), B(5)
DO I = 1, 10
A(I) = I*I
END DO
B(1) = A(3) + A(A(2))
PRINT *, A(1), A(10), B(1)
K = 0
DO I = 10, 1, -1
K = K + A(I)
END DO
PRINT *, K
END""", " 1 100 25\n 385")
t('subroutines and functions', """
PROGRAM MAIN
INTEGER V(5)
DO I = 1, 5
V(I) = I
END DO
CALL DOUBLE(V, 5)
PRINT *, V(1), V(5)
X = 3
CALL INC(X)
CALL INC(X)
PRINT *, 'X', X
PRINT *, SQ(4) + SQ(X), FACT(7)
CALL SWAP(V(1), V(2))
PRINT *, V(1), V(2)
END
SUBROUTINE DOUBLE(A, N)
INTEGER A(N)
DO I = 1, N
A(I) = A(I) * 2
END DO
END
SUBROUTINE INC(K)
K = K + 1
RETURN
END
INTEGER FUNCTION SQ(N)
SQ = N * N
END
FUNCTION FACT(N)
FACT = 1
DO I = 2, N
FACT = FACT * I
END DO
END
SUBROUTINE SWAP(P, Q)
T = P
P = Q
Q = T
END""", " 2 10\nX 5\n 41 5040\n 4 2")
t('goto loop and strings', """
I = 0
10 I = I + 1
IF (I .LE. 3) GOTO 10
PRINT *, "DOUBLE QUOTES", I
PRINT *, 'IT''S OK'
WRITE (*,*) 'WRITE', 1
C THIS IS A COMMENT
* SO IS THIS
! AND THIS
PRINT *, .TRUE., .FALSE., 3 .GE. 3   ! TRAILING
END""", "DOUBLE QUOTES 4\nIT'S OK\nWRITE 1\n 1 0 1")
t('print spacing', """
X = 5
PRINT *, 'A', MOD(X,3), 'B', MAX(1,X), 'C'
PRINT *, 'N=', -X, ' DONE'
END""", "A 2 B 5 C\nN= -5  DONE")
t('read', """
PRINT *, 'TWO NUMBERS'
READ *, A, B
PRINT *, 'SUM', A+B
READ *, C
PRINT *, C*2
END""", "TWO NUMBERS\n? 12 -30\nSUM -18\n? 21\n 42", inp=['12 -30', '21'])
t('primes', """
PROGRAM PRIMES
N = 0
DO 20 I = 2, 50
DO 10 J = 2, I-1
IF (MOD(I,J) .EQ. 0) GOTO 20
10 CONTINUE
PRINT *, I,
20 CONTINUE
PRINT *
END""", " 2 3 5 7 11 13 17 19 23 29 31 37 41 43 47")
t('rnd range', """
OK = 1
DO I = 1, 200
R = RND(6)
IF (R < 1 .OR. R > 6) OK = 0
END DO
PRINT *, OK
END""", " 1")
t('poke peek', """
CALL POKE(49152+1000, 77)
PRINT *, PEEK(50152)
CALL PLOT(1, 2, 81, 5)
PRINT *, PEEK(1024+81), PEEK(55296+81)
END""", " 77\n 81 5")
t('2-d arrays (0.18)', """
INTEGER B(4,3), V(12)
DIMENSION C(40,25)
DO J = 1, 3
DO I = 1, 4
B(I,J) = 10*I + J
END DO
END DO
PRINT *, B(1,1), B(4,1), B(1,3), B(4,3), B(2+1,J-2)
C(40,25) = 7
C(1,1) = C(40,25) + B(2,2)
PRINT *, C(1,1), C(40,25)
CALL FLAT(B, V)
PRINT *, V(1), V(2), V(5), V(12)
CALL TWO(B)
PRINT *, B(3,2)
END
SUBROUTINE FLAT(A, W)
INTEGER A(12), W(12)
DO K = 1, 12
W(K) = A(K)
END DO
END
SUBROUTINE TWO(A)
INTEGER A(4,*)
A(3,2) = A(3,2) + A(4,3)
END""", " 11 41 13 43 32\n 29 7\n 11 21 12 43\n 75")
t('data (0.18)', """
INTEGER P(5), Q(3,2)
DATA P /262, 294, -330/, N /7/
DATA Q /1,2,3,4,5,6/
PRINT *, P(1), P(3), P(4), N, Q(3,1), Q(1,2)
P(1) = 0
CALL S
CALL S
END
SUBROUTINE S
DATA K /100/
K = K + 1
PRINT *, K
END""", " 262 -330 0 7 3 4\n 101\n 102")
t('note quiet (0.18)', """
CALL NOTE(440)
PRINT *, PEEK(54272) + 256*PEEK(54273), PEEK(54276)
CALL VOICE(2)
CALL WAVE(64)
CALL NOTE(100)
PRINT *, PEEK(54279) + 256*PEEK(54280), PEEK(54283)
CALL NOTE(0)
PRINT *, PEEK(54283), PEEK(54276)
CALL NOTE(200)
CALL QUIET
PRINT *, PEEK(54276), PEEK(54283), PEEK(54290)
END""", " 7480 17\n 1700 65\n 64 17\n 64 64 64")
t('text plots (0.18)', """
INTEGER B(3,2)
CALL TEXT(38, 0, 'HI@ABC', 2)
PRINT *, PEEK(1024+38), PEEK(1024+39), PEEK(1064), PEEK(55296+39)
CALL TEXT(0, 1, "A[ -Z", 5)
PRINT *, PEEK(1064), PEEK(1065), PEEK(1066), PEEK(1067), PEEK(1068)
B(1,2) = 81
B(2,2) = 1
B(3,2) = 160
CALL PLOTS(10, 24, B(1,2), 3, 7)
CALL PLOTS(0, 3, B, 0, 7)
PRINT *, PEEK(1984+10), PEEK(1985+10), PEEK(1986+10), PEEK(56256+12)
END""", " 8 9 0 2\n 1 27 32 45 26\n 81 1 160 7")

ERRS = [
 ('syntax', "X = (1+\nEND", "?SYNTAX ERROR IN 10"),
 ('implicit none', "IMPLICIT NONE\nINTEGER K\nK = 1\nKK = 2\nEND", "?NOT DECLARED ERROR IN 40"),
 ('implicit none, read', "REAL X\nIMPLICIT NONE\nX = Y\nEND", "?NOT DECLARED ERROR IN 30"),
 ('implicit none: a routine of its own', "IMPLICIT NONE\nINTEGER I, A(3)\nDO I = 1, 3\nA(I) = I\nEND DO\nPRINT *, A(2), F(3)\nEND\nFUNCTION F(N)\nK = N + 1\nF = K\nEND", " 2 4"),
 ('a function in itself', "PRINT *, F(3)\nEND\nFUNCTION F(N)\nF = N * F(N - 1)\nEND", "?NO RECURSION ERROR IN 40"),
 ('undef label', "GOTO 99\nEND", "?UNDEF'D STATEMENT ERROR IN 20"),
 ('block', "DO I=1,3\nEND", "?BLOCK ERROR IN 20"),
 ('undefined sub', "CALL NOPE(1)\nEND", "?UNDEFINED NOPE"),
 ('argcount', "CALL S(1)\nCALL S(1,2)\nEND\nSUBROUTINE S(A)\nEND", "?ARGUMENT COUNT ERROR IN 20"),
 ('divzero', "K = 0\nPRINT *, 5/K\nEND", "?DIVISION BY ZERO"),
 ('2-d, one subscript', "INTEGER B(3,3)\nB(1) = 2\nEND", "?SYNTAX ERROR IN 20"),
 ('1-d, two subscripts', "INTEGER B(9)\nX = B(1,2)\nEND", "?SYNTAX ERROR IN 20"),
 ('2-d, too big', "INTEGER B(300,2)\nEND", "?OUT OF MEMORY ERROR IN 10"),
 ('data, a dummy', "CALL S(X)\nEND\nSUBROUTINE S(A)\nDATA A /1/\nEND", "?REDEFINED ERROR IN 40"),
]

fails = 0
for name, src, expect, inp in TESTS[PART::OF]:
    out, c = run(src, inp)
    ok = out.strip('\n') == expect.strip('\n')
    fails += not ok
    print('%-28s %s  (%d instr)' % (name, 'ok' if ok else 'FAIL', c.steps))
    if not ok:
        print('  expected:', repr(expect)); print('  got:     ', repr(out))
for name, src, expect in ERRS[PART::OF]:
    out, c = run(src)
    ok = expect in out
    fails += not ok
    print('%-28s %s' % ('error: ' + name, 'ok' if ok else 'FAIL'))
    if not ok:
        print('  expected:', repr(expect)); print('  got:     ', repr(out))

# ---------------- REAL (0.26): with the BASIC ROM (sim.roms) ----------------
# the expected: text as it is printed, or numbers (to 8 digits)
REALS = []
def f(name, src, expect, inp=()):
    REALS.append((name, src, expect, inp))

f('real: constants', """
PRINT *, 1.5, 2., .5, 1E-3, 2.5E+10, -1.25, 1E5, 100000, 70000
IF (1.EQ.1) PRINT *, 'INTEGER THEN .EQ.'
IF (3.GT.2.AND.2.LT.3.) PRINT *, 'AND', 1.E2, 1.5E2
PRINT *, 40000 + 0.0, -40000 + 0.0, 40000
END""", """ 1.5 2 .5 1E-03 2.5E+10 -1.25 100000 100000 70000
INTEGER THEN .EQ.
AND 100 150
 40000 -40000 -25536""")
f('real: mixed', """
REAL X, Y
X = 2.5
Y = 7
I = 3
PRINT *, 7/2, 7/2.0, 7.0/2, I/2, I/2., X*I, I*X, I-X, X-I, I/X, X/I
PRINT *, (I+1)*X, X*(I+1), (I+1)-X*2, X*2-(I+1), (I+1)/(X+1)
PRINT *, -X, -(X+I), +X
PRINT *, 2-X, 2*X+1, 1+2*X, X-2, X/2, 2/X, (X+Y)*(X-Y), (X+Y)-(X-Y)
PRINT *, X-Y, X/Y, X-0.5, 0.5-X, (X*2)-Y, (X*2)/Y, Y-(X*2)
PRINT *, 100/(Y/X)
END""", [3, 3.5, 3.5, 1, 1.5, 7.5, 7.5, .5, -.5, 1.2, 2.5/3,
  10, 10, -1, 1, 4/3.5, -2.5, -5.5, 2.5,  -.5, 6, 6, .5, 1.25, .8, -42.75, 14,
  -4.5, 2.5/7, 2, -2, -2, 5/7, 2, 250/7])
f('real: powers', """
REAL X, Y
X = -1.5
Y = 2
N = 5
PRINT *, X**2, X**3, X**0, X**(-2), X**N, Y**0.5, 2**0.5
PRINT *, 2**N, 2.0**N, N**Y, 2**Y, -X**2
PRINT *, (X+1)**2, (X+1)**(N-2), Y**(X+1), 1.5**10
PRINT *, 2**(-1), 2.**(-1), Y**2**3
END""", [2.25, -3.375, 1, 1/2.25, (-1.5)**5, 2**.5, 2**.5, 32, 32, 25, 4, -2.25,
  .25, -.125, 2**-.5, 1.5**10, 0, .5, 256])
f('real: comparisons', """
REAL X, Y
X = 1.5
Y = 2.5
I = 2
PRINT *, X.LT.Y, X.LE.Y, X.GT.Y, X.GE.Y, X.EQ.Y, X.NE.Y
PRINT *, (X+1).LT.Y, (X+1).LE.Y, (X+1).GT.Y, (X+1).GE.Y
PRINT *, (X+1).EQ.Y, (X+1).NE.Y
PRINT *, X.LT.I, X.GT.I, I.LT.X, I.GT.X, 2.LT.X, X.LT.2
PRINT *, (I*1).GE.(X+0.5), (I+1).LE.(X+1)
PRINT *, (X+Y).GT.(Y+1), (X+Y).LT.(Y+1), X.GT.1 .AND. Y.LT.3
PRINT *, .NOT. X, X .OR. 0, X .AND. 0.0
IF (X) PRINT *, 'NOT 0'
IF (X - 1.5) 10, 20, 10
10 PRINT *, 'WRONG'
20 IF (-X) 30, 10, 10
30 DO WHILE (X .LT. 4)
X = X + 1
END DO
PRINT *, X
END""", """ 1 1 0 0 0 1
 0 1 0 1
 1 0
 1 0 0 1 0 1
 1 0
 1 0 1
 0 1 0
NOT 0
 4.5""")
f('real: to an integer and back', """
REAL X
X = 7.9
I = X
J = -X
K = -32768.0
PRINT *, I, J, K, INT(X), INT(-7.9), NINT(X), NINT(-7.9)
PRINT *, NINT(2.5), NINT(-2.5), NINT(2.4), INT(5), NINT(5)
X = I
PRINT *, X/2, REAL(I)/2, FLOAT(I)/2, IFIX(3.7), AINT(-3.7)
PRINT *, INT(X/2*10), 0.0
I = 32767.4
PRINT *, I
END""", [7, -7, -32768, 7, -7, 8, -8, 3, -3, 2, 5, 5, 3.5, 3.5, 3.5, 3, -3, 35, 0, 32767])
f('real: functions', """
PRINT *, SQRT(2.0), SQRT(9), EXP(1), LOG(10), ALOG(2.5)
PRINT *, LOG10(1000.), ALOG10(2.)
PRINT *, SIN(1), COS(1), TAN(1), ATAN(1), ATAN(-0.5)
PRINT *, ATAN2(1.,1.), ATAN2(1.,-1.), ATAN2(-1.,-1.)
PRINT *, ATAN2(-1.,1.), ATAN2(2,0), ATAN2(-2,0), ATAN2(0,1)
PRINT *, ATAN2(0.,-1.)
PRINT *, ABS(-2.5), ABS(2.5), ABS(-3), SIGN(2.5,-1.)
PRINT *, SIGN(-2.5,1), SIGN(3,-2), SIGN(-3,2), SIGN(-3,-2)
PRINT *, MOD(7.5,2.), MOD(-7.5,2), MOD(7,4), AMOD(9,3.5), MOD(5,2.5)
PRINT *, MIN(1.5,2), MIN(2,1.5), MAX(1.5,2), MAX(2.5,2)
PRINT *, MIN(3,4), AMIN1(3,4), AMAX1(3.,4), MAX(-1.5,-2.5)
END""", [2**.5, 3, math.e, math.log(10), math.log(2.5), 3, math.log10(2),
  math.sin(1), math.cos(1), math.tan(1), math.atan(1), math.atan(-.5)]
  + [math.atan2(*a) for a in ((1,1),(1,-1),(-1,-1),(-1,1),(2,0),(-2,0),(0,1),(0,-1))]
  + [2.5, 2.5, 3, -2.5, 2.5, -3, 3, -3, 1.5, -1.5, 3, 2, 0, 1.5, 1.5, 2, 2.5, 3, 3, 4, -1.5])
f('real: arrays, DATA', """
REAL A(5), B(3,4), S
INTEGER K(5)
DATA A /1.5, -2.5, 3, -4, 1E2/, S /-0.25/, K /1, -2, 3/
DATA B /1,2,3,4,5,6,7,8,9,10,11,12.5/
PRINT *, A(1), A(2), A(3), A(4), A(5), S, K(1), K(2), K(5)
PRINT *, B(1,1), B(3,1), B(1,2), B(2,3), B(3,4)
DO I = 1, 5
A(I) = A(I) * 2 + I
END DO
B(2,2) = A(1) + A(2) * B(3,4) - B(1,2)
K(2) = A(5)
K(A(3)-6.5) = 9
PRINT *, A(1), A(4), B(2,2), K(2), B(1,2), B(3,2), A(K(1))
PRINT *, A(6-5), K(2)
END""", [1.5, -2.5, 3, -4, 100, -.25, 1, -2, 0, 1, 3, 4, 8, 12.5,
  4, -4, 4-3*12.5-4, 9, 4, 6, 4, 4, 9])
f('real: functions, arguments', """
REAL X, V(4), G
X = 2
CALL HALVE(X)
PRINT *, X, F(3.0), F(X+1), F(F(X)), G(X, 3), H(4), 1+F(X)
PRINT *, F(X)*F(3.)
V(2) = 5
CALL HALVE(V(2))
CALL SET(V, 4, 1.5)
PRINT *, V(1), V(2), V(4), TOTAL(V, 4)
END
SUBROUTINE HALVE(Y)
REAL Y
Y = Y / 2
END
REAL FUNCTION F(X)
REAL X
F = X * X + 1
END
FUNCTION G(X, N)
REAL G, X
G = X * N
END
FUNCTION H(N)
H = N / 3
END
SUBROUTINE SET(A, N, X)
REAL A(N), X
DO I = 3, N
A(I) = X * I
END DO
A(1) = X
END
REAL FUNCTION TOTAL(A, N)
REAL A(*)
TOTAL = 0
DO I = 1, N
TOTAL = TOTAL + A(I)
END DO
END""", [1, 10, 5, 5, 3, 1, 3, 20, 1.5, 2.5, 6, 14.5])
f('real: IMPLICIT', """
IMPLICIT REAL (A-H,O-Z)
INTEGER C
DIMENSION D(3)
X = 7
I = 7
 C = 7
D(2) = 1.5
PRINT *, X/2, I/2, C/2, D(2), CUBE(X), NSQ(X)
END
FUNCTION CUBE(X)
CUBE = X**3
END
INTEGER FUNCTION NSQ(X)
NSQ = X*X + 0.5
END""", [3.5, 3, 3, 1.5, 343, 49])
f('real: IMPLICIT after FUNCTION', """
REAL F
PRINT *, F(2.5)
END
FUNCTION F(X)
IMPLICIT REAL (A-H,O-Z), INTEGER (I-N)
Y = X * 2
F = Y
END""", [5])
f('real: READ', """
REAL X, Y, Z
READ *, X, N, Y
PRINT *, X, N, Y
READ *, X, Y, Z
PRINT *, X, Y, Z
END""", '? 1.5 12 -.25\n 1.5 12 -.25\n? A 1E2,-2.5E-1\n? \n? 7\n 100 -.25 7',
  ['1.5 12 -.25', 'A 1E2,-2.5E-1', '', '7'])
f('real: RAND', """
REAL R, S
K = 1
DO I = 1, 50
R = RAND()
IF (R .LT. 0 .OR. R .GE. 1) K = 0
S = S + R
END DO
IF (S .LT. 10 .OR. S .GT. 40) K = 0
IF (RND(6) .GT. 6) K = 0
PRINT *, K
END""", ' 1')
f('real: a formula', """
REAL A, B, C, D
A = 1
B = -3.5
 C = 1.5
D = B*B - 4*A*C
PRINT *, (-B + SQRT(D)) / (2*A), (-B - SQRT(D)) / (2*A)
PRINT *, 1/(1+1/(1+1/(1+1.0)))
PRINT *, ((A+B)*(C+D)-(A-B)*(C-D))/((A+C)*(B+D))
PRINT *, SQRT(SIN(A)**2 + COS(A)**2), EXP(LOG(D))
PRINT *, ABS(A-ABS(B-ABS(C-D)))
CALL PLOT(2*D, C, 81.9, 7)
PRINT *, PEEK(1024+40+12)
END""", [3, .5, .6, ((-2.5)*7.75-4.5*(-4.75))/(2.5*2.75), 1, 6.25, 7.25, 81])
f('integers beside it', """
REAL FUNCTION HALF(N)
HALF = N / 2.0
END
PROGRAM M
INTEGER SQRT
PRINT *, HALF(5), SQRT(9), INT(4)
END
FUNCTION SQRT(N)
SQRT = N * 100
END
FUNCTION INT(N)
INT = -N
END""", [2.5, 900, -4])

ERRS2 = [
 ('SQRT(-1)', "PRINT *, 'A'\nX = SQRT(-1.0)\nPRINT *, 'B'\nEND", "A\n\n?ILLEGAL QUANTITY\n"),
 ('LOG(0)', "PRINT *, LOG(0.0)\nEND", "?ILLEGAL QUANTITY"),
 ('1/0', "REAL X\nPRINT *, 1/X\nEND", "?DIVISION BY ZERO"),
 ('overflow', "REAL X\nX = 1E30\nPRINT *, X*X\nEND", "?OVERFLOW"),
 ('too big for an integer', "I = 40000.0\nEND", "?TOO BIG FOR AN INTEGER"),
 ('a constant too big', "PRINT *, 1E99\nEND", "?OVERFLOW ERROR IN 10"),
 ('DO', "REAL X\nDO X = 1, 2\nEND DO\nEND", "?REAL IN DO ERROR IN 20"),
 ('an integer for a REAL', "CALL S(1.0)\nCALL S(2)\nEND\nSUBROUTINE S(A)\nREAL A\nEND", "?TYPE MISMATCH ERROR IN 20"),
 ('the call before the routine', "X = 1\nCALL S(2)\nEND\nSUBROUTINE S(A)\nREAL A\nEND", "?TYPE MISMATCH ERROR IN 20"),
 ('the routine before the call', "SUBROUTINE S(A)\nREAL A\nEND\nPROGRAM M\nCALL S(2)\nEND", "?TYPE MISMATCH ERROR IN 50"),
 ('a function not declared', "PRINT *, F(1)\nEND\nFUNCTION F(N)\nREAL F\nEND", "?TYPE MISMATCH ERROR IN 10"),
 ('declared twice', "INTEGER A\nREAL A\nEND", "?REDEFINED ERROR IN 20"),
 ('DATA', "INTEGER N\nREAL X\nDATA N /1.5/\nEND", "?TYPE MISMATCH ERROR IN 30"),
 ('PLOTS', "REAL A(3)\nCALL PLOTS(1,1,A,3,1)\nEND", "?TYPE MISMATCH ERROR IN 20"),
 ('IMPLICIT', "REAL X\nIMPLICIT REAL A-H\nEND", "?SYNTAX ERROR IN 20"),
 ('too big an array', "REAL A(9000)\nEND", "?OUT OF MEMORY ERROR IN 10"),
]
# ---------------- FORMAT (0.27) ----------------
f('format: integers', """
PRINT '(I5)', 42
PRINT '(I5,I3,I7)', -42, 7, -32768
PRINT '(I2)', 123
PRINT '(I0,1X,I0)', 5, -6
END""", '   42\n  -42  7 -32768\n**\n5 -6')
f('format: a label, after', """
N=7
WRITE (*,100) N, 12
PRINT 100, 1, 2
100 FORMAT (1X,'N =',I4,' AND',I4,'.')
END""", ' N =   7 AND  12.\n N =   1 AND   2.')
f('format: again, groups, H, $, A', """
PRINT 20, 1, 2, 3, 4, 5
20 FORMAT ('A',3I3)
PRINT 30, 1, 2, 3, 4, 5
30 FORMAT ('B',I2,2(I3,'-'))
PRINT '(2(I2,1H,),I2/''END'')', 1,2,3
PRINT '(5X,$)'
PRINT '(A5,A2,A)', 'ABC','XYZ','Q'
END""", 'A  1  2  3\nA  4  5\nB 1  2-  3-\n  4-  5-\n 1, 2, 3\nEND\n       ABCXYQ')
f('format: F, E', """
REAL X
X = 3.14159265
PRINT '(F8.3,F6.1,F4.0)', X, -X, X
PRINT '(F3.2,F4.2,F5.2,F5.2)', .5, .5, -.25, -.004
PRINT '(F12.8,F0.2,F5.1)', X, 2.005, 12345.6
PRINT '(E12.4,E10.3,E9.2,E12.4)', X, -.000123456, 9.999E10, 0.
PRINT '(F6.2,I4)', 3, 7.9
END""", '   3.142  -3.1  3.\n.500.50-0.25 0.00\n  3.141592652.00*****\n  0.3142E+01-0.123E-03 0.10E+12  0.0000E+00\n  3.00   7')
f('format: COMPLEX: two fields', """
COMPLEX Z
Z = (1.5,-2.25)
PRINT '(1H(,F6.2,1H,,F6.2,1H))', Z
END""", '(  1.50, -2.25)')
f('format: a label in each unit', """
CALL S(3)
PRINT 5, 1
5 FORMAT ('MAIN',I3)
END
SUBROUTINE S(N)
PRINT 5, N
5 FORMAT ('SUB',I3)
RETURN
END""", 'SUB  3\nMAIN  1')
f('format: PRINT without *', """
PRINT 5
PRINT 'HI'
WRITE (*,*) 'X', 1
END""", ' 5\nHI\nX 1')
ERRS2.append(('format: no such label', 'WRITE (*,77) 5\nEND', '?NO SUCH FORMAT ERROR IN 10'))
ERRS2.append(('format: no field', "PRINT '(1X)', 5\nEND", '?FORMAT ERROR IN 10'))
ERRS2.append(('format: A for a number', "PRINT '(A)', 5\nEND", '?FORMAT ERROR IN 10'))
def near(out, want):
    try:
        got = [float(w) for w in out.split()]
    except ValueError:
        return False
    return len(got) == len(want) and all(abs(g - w) <= 2e-9 * max(1, abs(w)) * 5 for g, w in zip(got, want))
if not ROM:
    print('REAL: not tested, no BASIC ROM (sim.py, ROMDIR)')
    REALS = ERRS2 = []
for name, src, expect, inp in REALS[PART::OF]:
    out, c = run(src, inp, rom=ROM)
    ok = near(out, expect) if isinstance(expect, list) else out.strip('\n') == expect.strip('\n')
    fails += not ok
    print('%-28s %s  (%d instr)' % (name, 'ok' if ok else 'FAIL', c.steps))
    if not ok:
        print('  expected:', expect); print('  got:     ', repr(out))
for name, src, expect in ERRS2[PART::OF]:
    out, c = run(src, rom=ROM)
    out += '\n'
    ok = expect in out and 'returned' != c.halt and c.mem[1] & 1 == 0 and c.mem[0x300] == 0
    fails += not ok
    print('%-28s %s' % ('real error: ' + name, 'ok' if ok else 'FAIL'))
    if not ok:
        print('  expected:', repr(expect)); print('  got:     ', repr(out))
# ---------------- COMPLEX (0.26) ----------------
# the expected: numbers, COMPLEX ones as Python's (to 8 digits of the size), or text
CPLX = []
def z(name, src, expect, inp=()):
    CPLX.append((name, src, expect, inp))
P, Q = 1.5-2j, -0.75+3.25j
z('complex: printed', """
COMPLEX Z
PRINT *, (1.5,-2.0), (1,2), (0,0), -(1,0)
Z = (3, -4)
PRINT *, 'Z=', Z, Z
END""", " (1.5,-2) (1,2) (0,0) (-1,0)\nZ= (3,-4) (3,-4)")
z('complex: arithmetic', """
COMPLEX P, Q
P = (1.5,-2.0)
Q = (-0.75,3.25)
PRINT *, P+Q, P-Q, P*Q, P/Q
PRINT *, (P+Q)*(P-Q)/(P*P-Q), -P*Q+P/(Q-P)
PRINT *, P*(1,1), (1,1)*P, (1,1)/P
END""", [P+Q, P-Q, P*Q, P/Q, (P+Q)*(P-Q)/(P*P-Q), -P*Q+P/(Q-P), P*(1+1j), P*(1+1j), (1+1j)/P])
z('complex: with others', """
COMPLEX P
REAL X
P = (1.5,-2.0)
X = 2.5
N = 3
PRINT *, P+N, N-P, 2*P, P/2, N/P
PRINT *, P+X, X-P, X*P, P/X, X/P
PRINT *, P*(X+1), (X*2)-P, P-(N+1), (N+1)*P, 1.0/P, X*N*P+N
END""", [P+3, 3-P, 2*P, P/2, 3/P, P+2.5, 2.5-P, 2.5*P, P/2.5, 2.5/P,
         P*3.5, 5-P, P-4, 4*P, 1/P, 7.5*P+3])
z('complex: powers', """
COMPLEX P, Q
P = (1.5,-2.0)
Q = (-0.75,3.25)
N = 5
PRINT *, P**2, P**N, P**0, P**(-3), P**1
PRINT *, P**0.5, P**Q, 2**P, 2.5**P, P**(1,0), (0,0)**2, (0,0)**P
END""", [P**2, P**5, 1+0j, P**-3, P, P**.5, P**Q, 2**P, 2.5**P, P, 0j, 0j])
z('complex: assigned', """
COMPLEX Z
REAL X
Z = 5
PRINT *, Z
Z = 2.5
PRINT *, Z
X = (1.5,7)
I = (3.75,7)
PRINT *, X, I, INT((2.5,1)), NINT((2.5,1))
END""", [5+0j, 2.5+0j, 1.5, 3, 2, 3])
import cmath
z('complex: functions', """
COMPLEX P, Q
P = (1.5,-2.0)
Q = (-0.75,3.25)
PRINT *, CMPLX(1,2), CMPLX(2.5,-1), CMPLX(3), CMPLX(1.5), CMPLX(P), CMPLX(P*P)
PRINT *, REAL(P), AIMAG(P), CONJG(P), CABS((3,4)), CABS(Q), ABS(P*Q)
PRINT *, CSQRT(P), CSQRT(Q), SQRT((-4,0)), SQRT((0,0)), SQRT(CONJG(Q))
PRINT *, CEXP(P), CEXP(Q), EXP((0,0)), CLOG(P), CLOG(Q), LOG((-1,0))
PRINT *, CSIN(P), CCOS(P), CSIN(Q), CCOS(Q), SIN((1,.01)), COS((1,.2)), SIN((0,.2))
PRINT *, REAL(P*Q)+AIMAG(P)*2, CMPLX(REAL(Q),AIMAG(P)+1), CMPLX(X,Y)
END""", [1+2j, 2.5-1j, 3+0j, 1.5+0j, P, P*P, P.real, P.imag, P.conjugate(), 5, abs(Q), abs(P*Q),
         cmath.sqrt(P), cmath.sqrt(Q), 2j, 0j, cmath.sqrt(Q.conjugate()),
         cmath.exp(P), cmath.exp(Q), 1+0j, cmath.log(P), cmath.log(Q), cmath.log(-1+0j),
         cmath.sin(P), cmath.cos(P), cmath.sin(Q), cmath.cos(Q), cmath.sin(1+.01j), cmath.cos(1+.2j), cmath.sin(.2j),
         (P*Q).real+P.imag*2, complex(Q.real, P.imag+1), 0j])
z('complex: compared', """
COMPLEX P, Q
P = (1.5,-2.0)
Q = CONJG(P)
IF (P .EQ. CONJG(Q)) PRINT *, 1
IF (P .NE. Q) PRINT *, 2
IF (P .EQ. Q .OR. Q .NE. Q) PRINT *, 3
IF ((2,0) .EQ. 2 .AND. 2.5 .NE. (2.5,1)) PRINT *, 4
IF (.NOT. (Q-Q .EQ. 0)) PRINT *, 5
END""", [1, 2, 4])
z('complex: arrays', """
COMPLEX A(8), B(3,2), S
REAL R(4)
DO 10 I = 1, 8
10 A(I) = CMPLX(I, -I) * (0,1)
S = 0
DO 20 I = 1, 8
S = S + A(I)
20 CONTINUE
PRINT *, S, A(1), A(8)
B(2,1) = A(3)
B(3,2) = B(2,1) / 3
B(1,1) = 7
PRINT *, B(1,1), B(2,1), B(3,2)
R(2) = A(5)
R(3) = AIMAG(A(5))
PRINT *, R(2), R(3)
END""", [36+36j, 1+1j, 8+8j, 7+0j, 3+3j, 1+1j, 5, 5])
z('complex: arguments', """
COMPLEX F, Z, A(3), G
Z = (1,2)
A(2) = (5,6)
PRINT *, F(Z, 2), F((0,1), 3), F(A(2), 1), F(Z+1, 1)
CALL SWAP(Z, A(2))
CALL FILL(A, 3, 2.5)
PRINT *, Z, A(1), A(2), A(3), G(3.0)
END
COMPLEX FUNCTION F(X, N)
COMPLEX X
F = X * N
END
FUNCTION G(R)
COMPLEX G
REAL R
G = CMPLX(R, -R)
END
SUBROUTINE SWAP(X, Y)
COMPLEX X, Y, T
T = X
X = Y
Y = T
END
SUBROUTINE FILL(V, N, R)
COMPLEX V(N)
REAL R
DO 10 I = 1, N
10 V(I) = V(I) + CMPLX(R, I)
END""", [2+4j, 3j, 5+6j, 2+2j, 5+6j, 2.5+1j, 3.5+4j, 2.5+3j, 3-3j])
z('complex: IMPLICIT, DATA', """
IMPLICIT REAL (A-H), COMPLEX (P-Z)
REAL Y
INTEGER W
DATA Z /(1.5,-2)/, Q /(-3,.5)/
A = 2.5
Y = 1.5
W = 7
P = Z + A
PRINT *, Z, Q, P, Y, W, A
END""", [1.5-2j, -3+.5j, 4-2j, 1.5, 7, 2.5])
z('complex: DATA, an array', """
COMPLEX A(3)
REAL X(2)
DATA A /(1,2), (-3.5,-4), (5,0)/, X /1.5, -2/
PRINT *, A(1), A(2), A(3), X(1), X(2)
END""", [1+2j, -3.5-4j, 5+0j, 1.5, -2])
z('complex: READ', """
COMPLEX Z
READ *, Z, N
PRINT *, Z, N
READ *, Z
PRINT *, Z
END""", "? (1.5,-2) 7\n (1.5,-2) 7\n? 3 4\n (3,4)", ["(1.5,-2) 7", "3 4"])
z('complex: roots of X**5-1', """
COMPLEX X, F
DO 20 K = 1, 5
X = CMPLX(COS(K*1.3), SIN(K*1.3))
DO 10 I = 1, 12
F = X**5 - 1
10 X = X - F / (5*X**4)
20 PRINT *, CABS(X), CABS(X**5-1) .LT. 1E-7
END""", [1, 1]*5)
z('complex: temporaries', """
COMPLEX A, B, D
A = (1,2)
B = (3,-1)
D = (-2,.5)
PRINT *, (A+B)*((B+D)*((A-D)*(A+2*D)-(B-1)*(D+N))-(A*B-D*B))
PRINT *, CSQRT(A*A)*CMPLX(1+REAL(A*B), ABS(B)*2)
END""", (lambda A, B, C: [(A+B)*((B+C)*((A-C)*(A+2*C)-(B-1)*C)-(A*B-C*B)),
                         A*complex(1+(A*B).real, abs(B)*2)])(1+2j, 3-1j, -2+.5j))
ERRS3 = [
 ('no declaration', "PRINT *, (1,2)\nEND", "?NO COMPLEX DECLARED ERROR IN 10"),
 ('.LT.', "COMPLEX Z\nIF (Z .LT. 1) PRINT *, 1\nEND", "?TYPE MISMATCH ERROR IN 20"),
 ('IF (Z)', "COMPLEX Z\nIF (Z) PRINT *, 1\nEND", "?TYPE MISMATCH ERROR IN 20"),
 ('TAN(Z)', "COMPLEX Z\nPRINT *, TAN(Z)\nEND", "?TYPE MISMATCH ERROR IN 20"),
 ('MAX(Z)', "COMPLEX Z\nPRINT *, MAX(Z,1)\nEND", "?TYPE MISMATCH ERROR IN 20"),
 ('a REAL for a COMPLEX', "COMPLEX Z\nCALL S(1.5)\nEND\nSUBROUTINE S(A)\nCOMPLEX A\nEND", "?TYPE MISMATCH ERROR IN 20"),
 ('a COMPLEX for a REAL', "COMPLEX Z\nREAL X\nCALL S(X)\nCALL S(Z)\nEND\nSUBROUTINE S(A)\nREAL A\nEND", "?TYPE MISMATCH ERROR IN 40"),
 ('by zero', "COMPLEX Z\nPRINT *, (1,2)/Z\nEND", "?DIVISION BY ZERO"),
 ('CLOG(0)', "COMPLEX Z\nPRINT *, CLOG(Z)\nEND", "?ILLEGAL QUANTITY"),
 ('DATA', "COMPLEX Z\nDATA Z /1.5/\nEND", "?SYNTAX ERROR IN 20"),
 ('too big', "COMPLEX A(2000)\nEND", "?OUT OF MEMORY ERROR IN 10"),
]
def nearz(out, want):
    if isinstance(want, str):
        return out.strip('\n') == want.strip('\n')
    try:
        got = [float(w) for w in re.sub('[(),]', ' ', out).split()]
    except ValueError:
        return False
    for w in want:
        n = 2 if isinstance(w, complex) else 1
        g, got = got[:n], got[n:]
        if len(g) != n or abs((complex(*g) if n == 2 else g[0]) - w) > 2e-8 * max(1, abs(w)):
            return False
    return not got
if not ROM:
    CPLX = ERRS3 = []
for name, src, expect, inp in CPLX[PART::OF]:
    out, c = run(src, inp, rom=ROM)
    ok = nearz(out, expect)
    fails += not ok
    print('%-28s %s  (%d instr)' % (name, 'ok' if ok else 'FAIL', c.steps))
    if not ok:
        print('  expected:', expect); print('  got:     ', repr(out))
for name, src, expect in ERRS3[PART::OF]:
    out, c = run(src, rom=ROM)
    ok = expect in out + '\n' and c.mem[1] & 1 == 0
    fails += not ok
    print('%-28s %s' % ('complex error: ' + name, 'ok' if ok else 'FAIL'))
    if not ok:
        print('  expected:', repr(expect)); print('  got:     ', repr(out))
print('FAILURES:', fails)
