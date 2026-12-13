#!/usr/bin/env python3
import sys
from sim import session

def prog(src):
    lines = []
    for i, l in enumerate(src.strip('\n').split('\n')):
        lines.append('%d %s' % ((i + 1) * 10, l))
    return lines

def run(src, inp=(), extra=()):
    text, c = session(['NEW'] + prog(src) + ['RUN'] + list(inp) + list(extra))
    out = text.split('\nRUN\n', 1)[1] if '\nRUN\n' in text else text
    out = out.rsplit('\nREADY.', 1)[0]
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

ERRS = [
 ('syntax', "X = (1+\nEND", "?SYNTAX ERROR IN 10"),
 ('undef label', "GOTO 99\nEND", "?UNDEF'D STATEMENT ERROR IN 20"),
 ('block', "DO I=1,3\nEND", "?BLOCK ERROR IN 20"),
 ('undefined sub', "CALL NOPE(1)\nEND", "?UNDEFINED NOPE"),
 ('argcount', "CALL S(1)\nCALL S(1,2)\nEND\nSUBROUTINE S(A)\nEND", "?ARGUMENT COUNT ERROR IN 20"),
 ('divzero', "K = 0\nPRINT *, 5/K\nEND", "?DIVISION BY ZERO"),
]

fails = 0
for name, src, expect, inp in TESTS:
    out, c = run(src, inp)
    ok = out.strip('\n') == expect.strip('\n')
    fails += not ok
    print('%-28s %s  (%d instr)' % (name, 'ok' if ok else 'FAIL', c.steps))
    if not ok:
        print('  expected:', repr(expect)); print('  got:     ', repr(out))
for name, src, expect in ERRS:
    out, c = run(src)
    ok = expect in out
    fails += not ok
    print('%-28s %s' % ('error: ' + name, 'ok' if ok else 'FAIL'))
    if not ok:
        print('  expected:', repr(expect)); print('  got:     ', repr(out))
print('FAILURES:', fails)
