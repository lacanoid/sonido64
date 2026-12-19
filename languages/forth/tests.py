#!/usr/bin/env python3
"""RUN64 FORTH step 1 in the simulator (../sim.py): each test a line (or
lines, split by |), ->, the stack expected after it (as .S shows it,
oldest first); or => and the text it prints; errors as the console shows
them. python3 tests.py [-v]"""
import sys, os, re
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
from sim import session

PRG = os.path.join(D, 'forth.r64')

STACK = '''
1 2 + -> 3
10 3 - -> 7
3 10 - -> -7
-5 -> -5
7 6 * -> 42
-7 6 * -> -42
-7 -6 * -> 42
300 300 * -> 24464
1 2 SWAP -> 2 1
1 2 OVER -> 1 2 1
1 2 3 ROT -> 2 3 1
1 2 3 -ROT -> 3 1 2
1 2 NIP -> 2
1 2 TUCK -> 2 1 2
1 2 DROP -> 1
5 DUP -> 5 5
0 ?DUP -> 0
4 ?DUP -> 4 4
1 2 2DUP -> 1 2 1 2
1 2 3 4 2DROP -> 1 2
1 2 3 4 2SWAP -> 3 4 1 2
1 2 3 4 2OVER -> 1 2 3 4 1 2
10 20 30 2 PICK -> 10 20 30 10
10 20 30 0 PICK -> 10 20 30 30
DEPTH -> 0
1 2 DEPTH -> 1 2 2
7 2 / -> 3
-7 2 / -> -3
7 -2 / -> -3
-7 -2 / -> 3
7 2 MOD -> 1
-7 2 MOD -> -1
7 -2 MOD -> 1
-7 -2 MOD -> -1
7 2 /MOD -> 1 3
-7 2 /MOD -> -1 -3
-32768 -1 / -> -32768
32767 1 / -> 32767
0 5 / -> 0
1000 3 7 */ -> 428
-1000 3 7 */ -> -428
30000 3 4 */ -> 22500
30000 30000 30000 */ -> 30000
1000 3 7 */MOD -> 4 428
-7 S>D 2 FM/MOD -> 1 -4
-7 S>D 2 SM/REM -> -1 -3
7 S>D -2 FM/MOD -> -1 -4
-1 1 UM* -> -1 0
-1 -1 UM* -> 1 -2
-2 3 M* -> -6 -1
100 0 7 UM/MOD -> 2 14
-1 -1 M* -> 1 0
5 NEGATE -> -5
-5 ABS -> 5
5 ABS -> 5
-32768 ABS -> -32768
3 7 MIN -> 3
-3 7 MIN -> -3
3 -7 MAX -> 3
3 7 MAX -> 7
1 1+ -> 2
-1 1+ -> 0
255 1+ -> 256
0 1- -> -1
256 1- -> 255
5 2* -> 10
-5 2/ -> -3
6 2/ -> 3
12 10 AND -> 8
12 10 OR -> 14
12 10 XOR -> 6
0 INVERT -> -1
1 4 LSHIFT -> 16
1 15 LSHIFT -> -32768
1 16 LSHIFT -> 0
-1 12 RSHIFT -> 15
256 8 RSHIFT -> 1
3 3 = -> -1
3 4 = -> 0
3 4 <> -> -1
3 3 <> -> 0
3 4 < -> -1
4 3 < -> 0
-3 4 < -> -1
4 -3 < -> 0
-32768 32767 < -> -1
32767 -32768 > -> -1
3 4 > -> 0
-1 1 U< -> 0
1 -1 U< -> -1
-1 1 U> -> -1
0 0= -> -1
5 0= -> 0
5 0<> -> -1
-5 0< -> -1
5 0< -> 0
5 0> -> -1
0 0> -> 0
-5 0> -> 0
TRUE FALSE -> -1 0
BL -> 32
1 CELLS -> 2
1 CELL+ -> 3
5 CHARS -> 5
5 CHAR+ -> 6
$FF -> 255
#10 -> 10
%101 -> 5
$-10 -> -16
'A' -> 65
-0 -> 0
HEX FF 10 DECIMAL -> 255 16
HEX ff DECIMAL -> 255
16 BASE ! A0 DECIMAL -> 160
2 BASE ! 1010 DECIMAL -> 10
BASE @ -> 10
: SQ DUP * ; | 7 SQ -> 49
: sq dup * ; | 5 SQ 6 Sq -> 25 36
: A 2 ; : B A A + ; | B -> 4
: A 1 ; : B A ; : A 2 ; | B A -> 1 2
: T5 5 ; | : T50 T5 10 * ; | T50 -> 50
5 CONSTANT FIVE | FIVE FIVE + -> 10
5 CONSTANT FIVE | : F2 FIVE 2 * ; | F2 -> 10
VARIABLE V | 42 V ! | V @ -> 42
VARIABLE V | V @ -> 0
VARIABLE V | 10 V ! 5 V +! V @ -> 15
VARIABLE V | : BUMP V @ 1+ V ! ; | BUMP BUMP BUMP V @ -> 3
VARIABLE C | 65 C C! C C@ -> 65
HERE 2 ALLOT HERE SWAP - -> 2
HERE 7 , HERE SWAP - -> 2
HERE 7 , @ -> 7
HERE 9 C, C@ -> 9
: R1 >R 1 R> ; | 5 R1 -> 1 5
: R2 >R R@ R> ; | 5 R2 -> 5 5
' DUP 3 SWAP EXECUTE -> 3 3
: FIVE+ 5 + ; | 1 ' FIVE+ EXECUTE -> 6
: L5 [ 2 3 + ] LITERAL ; | L5 -> 5
: I1 1 ; IMMEDIATE | : I2 I1 ; -> 1
1 ( A COMMENT ) 2 -> 1 2
1 \\ 2 3 -> 1
: E1 1 EXIT 2 ; | E1 -> 1
: E2 1 ; | : E3 E2 ; | E3 E3 -> 1 1
'''

TEXT = '''
2 3 + . => 5 OK
-1 U. => 65535 OK
HEX -1 . DECIMAL => -1 OK
HEX 255 . DECIMAL => 255 OK
255 HEX . DECIMAL => FF OK
5 2 BASE ! . DECIMAL => 101 OK
65 EMIT 66 EMIT => ABOK
3 SPACES 1 . =>    1 OK
0 SPACES 1 . => 1 OK
-2 SPACES 1 . => 1 OK
1 2 3 .S => <3> 1 2 3 OK
-1 .S => <1> -1 OK
.S => <0> OK
FOO => ?UNDEFINED WORD FOO|OK
1 2 FOO 3 .S => ?UNDEFINED WORD FOO|OK
DROP => ?STACK EMPTY|OK
+ => ?STACK EMPTY|OK
; => ?COMPILE ONLY|OK
>R => ?COMPILE ONLY|OK
5 LITERAL => ?COMPILE ONLY|OK
1 0 / => ?DIVISION BY ZERO|OK
1 0 MOD => ?DIVISION BY ZERO|OK
' NOSUCH => ?UNDEFINED WORD NOSUCH|OK
: => ?NAME MISSING|OK
CONSTANT X => ?STACK EMPTY|OK
: Y Y ; => ?UNDEFINED WORD Y|OK
: Z NOSUCH ; | Z => ?UNDEFINED WORD NOSUCH|OK|?UNDEFINED WORD Z|OK
: W1 1 . | 2 . ; | W1 => OK|1 2 OK
1 2 3 FOO | .S => ?UNDEFINED WORD FOO|OK|<0> OK
: T 1 1 1 1 1 1 1 1 1 1 ; | T T T T T => OK|?STACK FULL|OK
'''


def run(lines):
    text, c = session(lines + ['BYE'], prg=PRG)
    body = text.split('HELP FOR HELP\nOK\n', 1)[1]
    out = []
    for ln in body.split('\n'):         # the lines typed, as the screen echoes them, left out
        if lines and ln == lines[0]:
            lines = lines[1:]
            continue
        out.append(ln)
    return out, c


def main():
    verbose = '-v' in sys.argv
    bad = n = 0
    for t in STACK.strip('\n').split('\n'):
        src, want = t.split(' -> ')
        lines = src.replace('\\\\', '\\').split(' | ')
        out, c = run(lines + ['.S'])
        got = [l for l in out if re.match(r'<-?\d+> ', l)]
        got = (got[-1][:-3] + ' ').split('> ', 1)[1].strip() if got else '?'
        n += 1
        if got != want or c.halt != 'returned':
            bad += 1
            print('FAIL %s: %r (want %r) %s' % (src, got, want, c.halt))
        elif verbose:
            print('ok   %s -> %s' % (src, got))
    for t in TEXT.strip('\n').split('\n'):
        src, want = t.split(' => ')
        lines = src.split(' | ')
        out, c = run(lines)
        got = '|'.join(l.rstrip() for l in out if l and l != 'BYE' and l != '<CLR>')
        n += 1
        if got != want or c.halt != 'returned':
            bad += 1
            print('FAIL %s: %r (want %r) %s' % (src, got, want, c.halt))
        elif verbose:
            print('ok   %s => %s' % (src, got))
    print('%d tests, %d failed' % (n, bad))
    return bad


if __name__ == '__main__':
    sys.exit(1 if main() else 0)
