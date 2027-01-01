#!/usr/bin/env python3
"""RUN64 FORTH in the simulator (../sim.py): each test a line (or lines,
split by |), ->, the stack expected after it (as .S shows it, oldest
first); or => and the text it prints; errors as the console shows them;
then the editor and the files (FILES: lines typed, a disk, what the screen
and the disk show after). python3 tests.py [-v]"""
import sys, os, re
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
sys.path.append(os.path.join(D, '..', 'aljabr'))
import mpushim; mpushim.install()       # (py65's stand-in, when it is not installed)
import fastsim                          # (its processor in C, when there is a cc)
from sim import C64, Disk, sys_address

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
: T1 IF 1 THEN 2 ; | 0 T1 5 T1 -> 2 1 2
: T2 IF 1 ELSE 2 THEN 3 ; | 0 T2 -1 T2 -> 2 3 1 3
: T3 IF IF 1 ELSE 2 THEN ELSE 3 THEN ; | 1 1 T3 0 1 T3 0 0 T3 -> 1 2 0 3
: T4 0 BEGIN 1+ DUP 5 = UNTIL ; | T4 -> 5
: T5 0 BEGIN DUP 3 < WHILE 1+ REPEAT ; | T5 -> 3
: T6 0 BEGIN 1+ DUP 7 = IF EXIT THEN AGAIN ; | T6 -> 7
: T7 5 0 DO I LOOP ; | T7 -> 0 1 2 3 4
: T8 0 0 ?DO I LOOP 9 ; | T8 -> 9
: T9 3 1 ?DO I LOOP ; | T9 -> 1 2
: TA 3 0 DO 2 0 DO I J LOOP LOOP ; | TA -> 0 0 1 0 0 1 1 1 0 2 1 2
: TB 10 0 DO I DUP 3 = IF DROP LEAVE THEN LOOP 99 ; | TB -> 0 1 2 99
: TC 3 0 DO 3 0 DO I 1 = IF LEAVE THEN J I LOOP LOOP ; | TC -> 0 0 1 0 2 0
: TD 10 0 DO I 3 +LOOP ; | TD -> 0 3 6 9
: TE 0 10 DO I -3 +LOOP ; | TE -> 10 7 4 1
: TF 0 4 DO I -1 +LOOP ; | TF -> 4 3 2 1 0
: TG 5 0 DO I 2 = IF UNLOOP 42 EXIT THEN LOOP 7 ; | TG -> 42
: TH -2 2 DO I -1 +LOOP ; | TH -> 2 1 0 -1 -2
: FACT DUP 2 < IF DROP 1 ELSE DUP 1- RECURSE * THEN ; | 7 FACT 1 FACT 0 FACT -> 5040 1 1
: FIB DUP 2 < IF EXIT THEN DUP 1- RECURSE SWAP 2 - RECURSE + ; | 10 FIB 20 FIB -> 55 6765
: GCD ?DUP IF TUCK MOD RECURSE THEN ; | 48 36 GCD 17 5 GCD -> 12 1
: K CREATE , DOES> @ ; | 7 K SEVEN | SEVEN SEVEN + -> 14
: ARR CREATE CELLS ALLOT DOES> SWAP CELLS + ; | 5 ARR A | 11 2 A ! 22 4 A ! 2 A @ 4 A @ -> 11 22
: CT CREATE 0 , DOES> 1 OVER +! @ ; | CT N1 | N1 N1 N1 -> 1 2 3
: K CREATE , DOES> @ ; | 3 K X3 | 4 K X4 | X3 X4 -> 3 4
CREATE B 3 C, 5 C, | B C@ B 1+ C@ -> 3 5
CREATE B2 | ' B2 >BODY B2 = -> -1
CREATE F 4 ALLOT | F 4 7 FILL F 3 + C@ -> 7
: S1 S" HELLO" ; | S1 SWAP DROP -> 5
S" ABC" SWAP C@ -> 3 65
: C1 [CHAR] Z ; | C1 CHAR Q -> 90 81
: X1 ['] DUP ; | 4 X1 EXECUTE -> 4 4
BL WORD HI COUNT SWAP DROP -> 2
CREATE CS 3 C, 65 C, 66 C, 67 C, | CS COUNT SWAP DROP -> 3
: R1 10 0 DO I 5 = IF I UNLOOP EXIT THEN LOOP ; | R1 -> 5
: Q1 1 ; | : Q2 2 ; | FORGET Q2 | Q1 -> 1
CREATE A 1 , 2 , 3 , A A 2 + 4 MOVE A @ A 2 + @ A 4 + @ -> 1 1 2
CREATE A 1 , 2 , 3 , A 2 + A 4 MOVE A @ A 2 + @ A 4 + @ -> 2 3 3
CREATE A 9 , A HERE 0 MOVE A @ -> 9
5 VALUE V V -> 5
5 VALUE V 7 TO V V -> 7
0 VALUE V : INC V 1+ TO V ; INC INC INC V -> 3
-1 VALUE V : G V ; G -> -1
: ENDIF POSTPONE THEN ; IMMEDIATE : T IF 1 ENDIF 2 ; 0 T 1 T -> 2 1 2
: D2 POSTPONE DUP ; IMMEDIATE : T D2 * ; 7 T -> 49
CREATE B 20 ALLOT B 20 ACCEPT | HELLO -> 5
CREATE B 20 ALLOT B 3 ACCEPT | HELLO | B C@ B 2 + C@ -> 3 72 76
1 2 81 5 PLOT 1 2 SCREEN@ -> 81 5
39 24 1 2 PLOT 39 24 SCREEN@ -> 1 2
40 0 1 2 PLOT 40 0 SCREEN@ -> 0 0
0 3 S" AZ@1" 7 TEXT 0 3 SCREEN@ 1 3 SCREEN@ 2 3 SCREEN@ 3 3 SCREEN@ -> 1 7 26 7 0 7 49 7
38 1 S" ABC" 2 TEXT 39 1 SCREEN@ 0 2 SCREEN@ -> 2 2 0 0
2 6 COLOR 53280 C@ 15 AND 53281 C@ 15 AND -> 2 6
5 INK 646 C@ -> 5
1 REVERS 199 C@ 0 REVERS 199 C@ -> 1 0
1 198 C! KEY? 0 198 C! GETKEY? -> -1 0
K-F1 K-F2 K-F7 K-F8 -> 133 137 136 140
0 MOUSE 3 MOUSE -> 0 0
440 NOTE 54272 C@ 54273 C@ 54276 C@ 54296 C@ -> 56 29 17 15
32 WAVE 2 VOICE 440 NOTE 54279 C@ 54283 C@ 0 NOTE 54283 C@ -> 56 33 32
440 NOTE QUIET 54276 C@ -> 16
7 VOLUME 54296 C@ -> 7
5 SFX 0 SFX-TABLE DEPTH -> 0
TICKS 100 MS TICKS SWAP - DUP 5 > SWAP 9 < AND -> -1
TIME&DATE + + -> 0 0 0 0
1 TURBO TURBO? 0 TURBO TURBO? -> 0 0
FREE 19000 U> -> -1
5 7 AT-XY AT-XY? -> 5 7
0 0 AT-XY AT-XY? -> 0 0
3 4 COLOR COLOR? -> 3 4
$13 $D020 C! $F2 $D021 C! COLOR? -> 3 2
7 INK INK? -> 7
$F5 646 C! INK? -> 5
FREE 100 ALLOT FREE - -> 100
DS -> 0
10 RANDOM DUP 0< SWAP 9 > OR -> 0
0 RANDOM -> 0
: R6 0 100 0 DO 6 RANDOM 5 = - LOOP ; R6 5 > -> -1
R/O W/O R/W R/O BIN -> 0 1 2 4
S" X" R/O OPEN-FILE -> 0 62
DEPTH 0 CLOSE-FILE -> 0 61
BL WORD DUP FIND SWAP ' DUP = -> -1 -1
BL WORD IF FIND NIP -> 1
BL WORD NOPE DUP FIND DROP = -> -1
: E BL WORD FIND NIP ; | E -> 0
: R REFILL DROP BL WORD FIND DROP EXECUTE ; | 6 7 R 99 | * 1+ -> 43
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
: H ." HELLO" CR ; | H => OK|HELLO|OK
." AT THE PROMPT" => AT THE PROMPTOK
.( NOW) 1 . => NOW1 OK
: P S" TEXT" TYPE ; | P => OK|TEXTOK
: Z 0 ABORT" NO" 1 ABORT" YES" 2 ; | Z => OK|?YES|OK
1 ABORT" HERE" => ?HERE|OK
12345 7 .R =>   12345OK
: R -42 6 .R 7 1 .R ; | R => OK|   -427OK
IF => ?COMPILE ONLY|OK
: X IF ; => ?UNBALANCED|OK
: X THEN ; => ?UNBALANCED|OK
: X BEGIN IF AGAIN ; => ?UNBALANCED|OK
: X 1 0 DO IF LOOP ; => ?UNBALANCED|OK
: X LEAVE ; => ?UNBALANCED|OK
: X DO ; | 1 2 X => ?UNBALANCED|OK|?UNDEFINED WORD X|OK
: Y IF FOO THEN ; | Y => ?UNDEFINED WORD FOO|OK|?UNDEFINED WORD Y|OK
FORGET DUP => ?PROTECTED|OK
FORGET NOSUCH => ?UNDEFINED WORD NOSUCH|OK
5 DOES> => ?COMPILE ONLY|OK
: D DOES> ; | VARIABLE V | D => OK|OK|?NOT CREATED|OK
: SQ DUP * ; | SEE SQ => OK|: SQ DUP * ;|OK
: F DUP 2 < IF DROP 1 ELSE DUP 1- RECURSE * THEN ; | SEE F => OK|: F DUP 2 < IF DROP 1 ELSE DUP 1- RECURSE * THEN ;|OK
: W BEGIN DUP WHILE 1- REPEAT ; | SEE W => OK|: W BEGIN DUP IF 1- AGAIN THEN ;|OK
: U BEGIN 1- DUP 0= UNTIL ; | SEE U => OK|: U BEGIN 1- DUP 0= UNTIL ;|OK
: L 10 0 DO I . LEAVE LOOP ; | SEE L => OK|: L 10 0 DO I . LEAVE LOOP ;|OK
: L2 0 ?DO I . 2 +LOOP ; | SEE L2 => OK|: L2 0 ?DO I . 2 +LOOP ;|OK
: S ." HI" S" YO" TYPE ; | SEE S => OK|: S ." HI" S" YO" TYPE ;|OK
: DEEP RECURSE 1 DROP ; | DEEP => OK|?RETURN STACK FULL|OK
: R >R R@ R> ; | SEE R => OK|: R >R R@ R> ;|OK
: K CREATE , DOES> @ ; | 5 K FIVE | SEE FIVE => OK|OK|CREATE FIVE ( DOES> OF K )|OK
: J1 3 0 DO 2 0 DO J I + . LOOP LOOP ; | SEE J1 => OK|: J1 3 0 DO 2 0 DO J I + . LOOP LOOP ;|OK
: I1 1 ; IMMEDIATE | SEE I1 => OK|: I1 1 ; IMMEDIATE|OK
VARIABLE V | SEE V => OK|VARIABLE V|OK
-3 CONSTANT C | SEE C => OK|-3 CONSTANT C|OK
CREATE B 2 ALLOT | SEE B => OK|CREATE B|OK
SEE DUP => CODE DUP|OK
SEE NOSUCH => ?UNDEFINED WORD NOSUCH|OK
65 0 0 65490 SYS DROP DROP DROP DROP => AOK
1 TO DUP => ?NOT A VALUE|OK
POSTPONE DUP => ?COMPILE ONLY|OK
'''


PRGB = open(PRG, 'rb').read()


def sess(lines, disk=None, args=None, keys=(), steps=40_000_000):
    """the lines typed (BYE after them), STKEY as with no key held"""
    c = C64(lines + ['BYE'], keys, disk, args, max_steps=steps)
    c.load_prg(PRGB)
    c.mem[0x91] = 0xFF
    text = c.run(sys_address(PRGB))
    return text, c


def run(lines):
    text, c = sess(lines)
    body = text.split(' F8 SAVE\nOK\n', 1)[1]
    out = []
    for ln in body.split('\n'):         # the lines typed, as the screen echoes them, left out
        if lines and ln == lines[0]:
            lines = lines[1:]
            continue
        out.append(ln)
    return out, c


# the editor and the files: (lines typed, the disk's files, the arguments,
# keys for questions; texts the screen shows, in order; the disk's files after)
U = lambda t: ('U', t.replace('\n', '\r').encode('latin-1'))
FILES = [
    (['EDIT', '10 : SQ DUP * ;', '20 7 SQ .', 'LIST', 'RUN'], {}, None, (),
     ['EDIT', '10 : SQ DUP * ;\n20 7 SQ .\nEDIT', 'RUN\n49 OK'], None),
    (['EDIT', '10 1 .', '20 2 .', '30 3 .', '20', 'LIST', 'RENUM', 'LIST'], {}, None, (),
     ['10 1 .\n30 3 .\nEDIT', 'RENUM\nEDIT\nLIST\n10 1 .\n20 3 .\nEDIT'], None),
    (['EDIT', '10 : A 1 ;', '20 : B FOO ;', 'RUN', 'A .'], {}, None, (),
     ['?UNDEFINED WORD FOO IN 20\nOK', 'A .\n1 OK'], None),
    (['EDIT', '10 : A IF 1 ;', 'RUN'], {}, None, (), ['?UNBALANCED IN 10'], None),
    (['EDIT', '10 : A 1', 'RUN', 'A'], {}, None, (), ['?MISSING ;', '?UNDEFINED WORD A'], None),
    (['EDIT', '10 : SQ DUP * ;', 'RUN', 'RUN', 'RUN', 'WORDS'], {}, None, (),
     ['WORDS\nSQ HELP '], None),
    (['EDIT', '10 : T 3 0 DO I . LOOP ; \\ A NOTE', '20 T ( HERE ) T', 'RUN'], {}, None, (),
     ['RUN\n0 1 2 0 1 2 OK'], None),
    (['5 EDIT', '10 CR', 'OK', '.'], {}, None, (), ['EDIT\n10 CR\nOK\nOK\n.\n5 OK'], None),
    (['EDIT', '10 : HI ." HI" ;', '20 HI', 'SAVE "T"', 'SAVE'], {}, None, (),
     ['SAVE "T"\nEDIT', 'SAVING "T.FTH" ON 8'], {b'T.FTH': U(': HI ." HI" ;\nHI\n')}),
    (['LOAD "T"', 'LIST', 'RUN'], {b'T.FTH': U(': HI ." HI" ;\nHI\n')}, None, (),
     ['LOADING... 2 LINES\nOK', '10 : HI ." HI" ;\n20 HI\nEDIT', 'RUN\nHIOK'], None),
    (['LOAD T', 'SAVE'], {b'T.FTH': U('1 .\n')}, None, (), ['SAVING "T.FTH" ON 8'], {b'T.FTH': U('1 .\n')}),
    (['EDIT', '10 2 .', 'SAVE "OLD"', 'SAVE "OLD"'], {b'OLD.FTH': U('1 .\n')}, None, [ord('N'), ord('Y')],
     ['REPLACE "OLD.FTH"? Y/N N\nNOT SAVED', 'REPLACE "OLD.FTH"? Y/N Y\nEDIT'], {b'OLD.FTH': U('2 .\n')}),
    (['SAVE'], {}, None, (), ['?NO NAME'], None),
    (['LOAD "NOPE"'], {}, None, (), ['LOADING...\n62,FILE NOT FOUND,00,00\nOK'], None),
    (['INCLUDE LIB', 'SQ2 .'], {b'LIB.FTH': U(': SQ2 DUP * ;\n7\n')}, None, (), ['SQ2 .\n49 OK'], None),
    (['INCLUDE LIB'], {b'LIB.FTH': U(': A 1 ;\n: B NOPE ;\n')}, None, (), ['?UNDEFINED WORD NOPE IN LIB.FTH 2\nOK'], None),
    (['INCLUDE LIB.TXT', '.'], {b'LIB.TXT': ('S', b'3 4 +\r')}, None, (), ['.\n7 OK'], None),
    (['WORDS'], {b'DEMO.FTH': U(': HI ." HELLO" ;\nHI\n')}, '"DEMO",U /R', (), ['LOADING... 2 LINES\nHELLOOK\nWORDS\nHI HELP'], None),
    (['LIST'], {b'DEMO.FTH': U(': HI ." HELLO" ;\nHI\n')}, 'DEMO', (), ['LOADING... 2 LINES\nOK\nLIST\n10 : HI ." HELLO" ;'], None),
    (['EDIT', '10 1 .', '20 : TWO 2 ;', '30 TWO .', 'EDIT TWO'], {}, None, (), ['<CLR>20 : TWO 2 ;\n30 TWO .\nEDIT'], None),
    (['EDIT NOPE'], {}, None, (), ['?NOT IN THE SOURCE'], None),
    (['DRIVE 9', 'LOAD "X"', 'DRIVE 8'], {}, None, (), ['NO DRIVE 9'], None),
    (['NEW', 'LIST'], {}, None, (), [' BYTES FREE\nOK\nLIST\nEDIT'], None),
    (['INCLUDE A', '.S'], {b'A.FTH': U('1\nINCLUDE B\n4\n'), b'B.FTH': U('2\nINCLUDE C\n'), b'C.FTH': U('3\n')}, None, (),
     ['<4> 1 2 3 4'], None),
    (['INCLUDE A'], {b'A.FTH': U('INCLUDE B\n'), b'B.FTH': U('1\n2 NOPE\n')}, None, (),
     ['?UNDEFINED WORD NOPE IN B.FTH 2\nOK'], None),
    (['INCLUDE A'], {b'A.FTH': U('INCLUDE A\n')}, None, (), ['?INCLUDES TOO DEEP IN A.FTH 1\nOK'], None),
    (['0 VALUE F', 'CREATE B 40 ALLOT',
      'S" T.TXT" W/O CREATE-FILE . TO F', 'S" HELLO" F WRITE-LINE .', 'S" 12" F WRITE-FILE .', 'F CLOSE-FILE .',
      'S" T.TXT" R/O OPEN-FILE . TO F', 'B 40 F READ-LINE . . .', 'B 5 TYPE', 'B 40 F READ-LINE . . .',
      'B 40 F READ-LINE . . .', 'F CLOSE-FILE .', 'F CLOSE-FILE .'], {}, None, (),
     ['0 OK', '0 OK', '0 OK', '0 OK', '0 OK', '0 -1 5 OK', 'HELLOOK', '0 -1 2 OK', '0 0 0 OK', '0 OK', '61 OK'],
     {b'T.TXT': ('S', b'HELLO\r12')}),
    (['0 VALUE F', 'CREATE B 9 ALLOT', 'S" T.TXT" W/O OPEN-FILE . TO F', 'S" NEW" F WRITE-FILE .', 'F CLOSE-FILE .',
      'S" T.TXT" R/O OPEN-FILE . TO F', 'B 9 F READ-FILE . .', 'B 9 F READ-FILE . .', 'F CLOSE-FILE .'],
     {b'T.TXT': ('S', b'OLD TEXT\r')}, None, (), ['3 OK', '0 0 OK'], {b'T.TXT': ('S', b'NEW')}),
    (['0 VALUE F', 'CREATE B 9 ALLOT', 'S" G.SN64" R/O OPEN-FILE . TO F', 'B 9 F READ-FILE . .', 'B 2 TYPE'],
     {b'G.SN64': ('U', b'ABCD')}, None, (), ['0 4 OK', 'ABOK'], None),
    (['S" T.TXT" DELETE-FILE .', 'S" T.TXT" DELETE-FILE .'], {b'T.TXT': ('S', b'X')}, None, (), ['0 OK', '0 OK'], {b'T.TXT': None}),
    (['DOS" S0:T.TXT"', 'DS .', ': D DOS" S0:U.TXT" DS ;', 'D .'], {b'T.TXT': ('S', b'X'), b'U.TXT': ('S', b'Y')}, None, (),
     ['DS .\n1 OK', 'D .\n1 OK'], {b'T.TXT': None, b'U.TXT': None}),
    ([': OPENS 5 0 DO S" T.TXT" R/O OPEN-FILE . DROP LOOP ;', 'OPENS'], {b'T.TXT': ('S', b'X')}, None, (),
     ['0 0 0 0 70 OK'], None),
    (['RUN "X"'], {}, None, (), ['?NO SHELL'], None),
    (['EDIT', '10 : A 1 ;', '20 A .', 'FREE 40 - ALLOT FREE .', 'LIST', 'RUN', '200 ALLOT'], {}, None, (),
     ['40 EDIT', '10 : A 1 ;\n20 A .\nEDIT', 'RUN\n1 OK', '?OUT OF MEMORY'], None),
    (['EDIT', '10 : A 1 ;', '20 A .', 'HERE FREE 400 - ALLOT 1 ,', 'RUN', 'EDIT', '30 2 .', '40 3 .', 'LIST', 'FREE 400 U< .'], {}, None, (),
     ['RUN\n1 OK', '20 A .\n30 2 .\n40 3 .\nEDIT', '-1 EDIT'], None),
]


def files(verbose):
    bad = 0
    for lines, fs, args, keys, want, after in FILES:
        d = Disk(dict(fs))
        text, c = sess(list(lines), disk=d, args=args, keys=list(keys))
        pos, ok = 0, c.halt == 'returned'
        for w in want:
            i = text.find(w, pos)
            ok = ok and i >= 0
            pos = i + len(w) if i >= 0 else pos
        if after is not None:
            ok = ok and all(d.files.get(k) == v for k, v in after.items())
        if not ok:
            bad += 1
            print('FAIL %s: %r %s' % (lines, text.split(' F8 SAVE\n', 1)[-1][-400:], c.halt))
        elif verbose:
            print('ok   %s' % lines)
    return len(FILES), bad


# the demos (examples/, the benchmarks' FILL) INCLUDEd: what they print
# (LIFE, MANDEL, SKETCH and JUKEBOX are for VICE: long, a mouse, a sound;
# CAVE below)
EX = lambda n: U(open(os.path.join(D, n)).read())
DEMOS = [
    ('FIZZBUZZ', 'examples/fizzbuzz.fth', (), '13 14 FIZZBUZZ 16'),
    ('BASES', 'examples/bases.fth', (), '  75 4B 1001011'),
    ('DICE', 'examples/dice.fth', (), ' 12 '),
    ('HANOI', 'examples/hanoi.fth', (), '15 MOVES'),
    ('RPN', 'examples/rpn.fth', [ord(c) for c in '12\r3+4*Q'], '<1> 60'),
    ('NOTES', 'examples/notes.fth', (), '3 WITH WRITE-LINE'),
    ('BOX', 'examples/box.fth', (), 'OK'),
    ('SORT', 'examples/sort.fth', (), 'OK'),
    ('FILL', '../benchmarks/fill.fth', (), 'FILL 1000 IN '),
]


def demos(verbose):
    bad = 0
    for name, f, keys, want in DEMOS:
        d = Disk({name.encode() + b'.FTH': EX(f)})
        text, c = sess(['INCLUDE ' + name], disk=d, keys=list(keys), steps=200_000_000)
        body = text.split(' F8 SAVE\n', 1)[-1]
        ok = c.halt == 'returned' and want in body and '\n?' not in body
        if name == 'SORT':              # the bars sorted: each column no taller than the next
            h = [sum(1 for r in range(24) if c.mem[0x400 + r * 40 + x] == 160) for x in range(40)]
            ok = ok and h == sorted(h) and h[-1] > 0
        if not ok:
            bad += 1
            print('FAIL demo %s: %r %s' % (name, body[-300:], c.halt))
        elif verbose:
            print('ok   demo %s' % name)
    return len(DEMOS), bad


# step 4: SAVE-SYSTEM, TURNKEY, MAKE: (lines typed, the disk, the file
# made, lines typed to it (None: it runs by itself), what it prints, what
# its file must not have); a made program runs in a C64 whose memory past
# the runtime is all BRK (it may only use the runtime and its words)
MADE = [
    ([': HELLO ." HELLO FROM RUN64 FORTH!" CR ;', 'MAKE "HELLO"'], {}, 'HELLO', None,
     'HELLO FROM RUN64 FORTH!\n', None),
    ([': UNUSED ." NEVER" ;', ': GO ." YES" CR ;', ': OTHER ;', 'MAKE GO GO'], {}, 'GO', None, 'YES\n', b'NEVER'),
    (['0 VALUE F CREATE B 9 ALLOT', ': GO S" A" R/O OPEN-FILE DROP TO F B 5 F READ-FILE DROP B SWAP TYPE F CLOSE-FILE DROP ;', 'MAKE "RD" GO'], {b'A': ('S', b'WORLD!')}, 'RD', None, 'WORLD', None),
    (['VARIABLE V', ': GO 5 V ! V @ . 3 V +! V @ . CR ;', 'MAKE "V" GO'], {}, 'V', None, '5 8 \n', None),
    (['0 VALUE N', ': GO 5 TO N N . 7 TO N N . ;', 'MAKE "N" GO'], {}, 'N', None, '5 7 ', None),
    ([': CONST CREATE , DOES> @ ;', '5 CONST FIVE', ': GO FIVE . FIVE 2* . ;', 'MAKE "C" GO'], {}, 'C', None,
     '5 10 ', None),
    ([': A 1 . ;', ': B 2 . ;', "CREATE T ' A , ' B ,", ': GO T @ EXECUTE T CELL+ @ EXECUTE ;',
      'MAKE "T" GO'], {}, 'T', None, '1 2 ', None),
    ([': GO S" TEXT" TYPE 3 0 DO I . LOOP 10 0 DO I 3 = IF LEAVE THEN I . LOOP ;', 'MAKE "S" GO'], {}, 'S',
     None, 'TEXT0 1 2 0 1 2 ', None),
    ([': GO 1 0 / . ;', 'MAKE "E" GO'], {}, 'E', None, '?DIVISION BY ZERO\n', None),
    ([': F ( N -- N! ) DUP 1 > IF DUP 1- RECURSE * THEN ;', ': GO 7 F . ;', 'MAKE "F" GO'], {}, 'F', None,
     '5040 ', None),
    (['LOAD "HELLO"', 'RUN', 'MAKE'], {b'HELLO.FTH': EX('examples/hello.fth')}, 'HELLO', None,
     'HELLO FROM RUN64 FORTH!\n', None),
    (['INCLUDE HANOI', ': GO 0 MOVES ! 4 1 3 2 HANOI MOVES @ . ;', 'MAKE "H" GO'],
     {b'HANOI.FTH': EX('examples/hanoi.fth')}, 'H', None, '2 TO 3    15 ', None),
    (['INCLUDE FIZZBUZZ', 'MAKE "FB"'], {b'FIZZBUZZ.FTH': EX('examples/fizzbuzz.fth')}, 'FB', None,
     '13 14 FIZZBUZZ 16 17 FIZZ 19 BUZZ FIZZ 22 23 FIZZ BUZZ 26 FIZZ 28 29 FIZZBUZZ \n', None),
    (['HERE $FF AND $F4 SWAP - $FF AND ALLOT  CREATE B 100 ALLOT', 'B 100 $20 FILL  B 50 + 50 $40 FILL', ': GO B C@ . B 99 + C@ . ;', 'MAKE "B" GO'], {},
     'B', None, '32 64 ', None),
    ([': GO 9 INK INK? . $12 $D020 C! $F6 $D021 C! COLOR? . . 3 4 AT-XY AT-XY? . . ;', 'MAKE "Q" GO'], {}, 'Q', None, '9 6 2 4 3 ', None),
    ([': X WORDS ;', 'MAKE "X" X'], {}, None, None, '?NEEDS THE INTERPRETER: WORDS IN X', None),
    ([': Y 1 . ;', 'MAKE "Y" SEE'], {}, None, None, '?NEEDS THE INTERPRETER: SEE', None),
    ([': X REFILL ;', 'MAKE "X" X'], {}, None, None, '?NEEDS THE INTERPRETER: REFILL IN X', None),
    (['MAKE "Z" NOSUCH'], {}, None, None, '?UNDEFINED WORD NOSUCH', None),
    ([': SQ DUP * ;', 'VARIABLE V', '7 V !', 'SAVE-SYSTEM SQS'], {}, 'SQS', ['5 SQ .', 'V @ .', 'SEE SQ'],
     '25 OK\nV @ .\n7 OK\nSEE SQ\n: SQ DUP * ;', None),
    ([': SQ DUP * ;', ': GO 9 SQ . CR ;', 'TURNKEY "GOT" GO'], {}, 'GOT', None, '81 \n', None),
]


LBL = {}
for _ln in open(os.path.join(D, 'build.lbl')):
    LBL[_ln.split()[2][1:]] = int(_ln.split()[1], 16)


def shaken(m, prg):
    """(step 5) once mkgo has put the pieces back (at mkrest), every byte
    from fixend up that is not in a piece is made a BRK: the program may
    only run what MAKE kept"""
    w = lambda a: prg[a - 0x0801 + 2] | prg[a - 0x0801 + 3] << 8
    tl, step = w(LBL['MKTL']), m.mpu.step
    def hook():
        if m.mpu.pc == LBL['mkrest']:
            dp = m.mem[LBL['MKDP']] | m.mem[LBL['MKDP'] + 1] << 8
            keep = bytearray(0x10000)
            for e in range(dp, dp + tl, 4):
                a, n = m.mem[e] | m.mem[e + 1] << 8, m.mem[e + 2] | m.mem[e + 3] << 8
                keep[a:a + n] = b'\1' * n
            for a in range(LBL['fixend'], 0xC000):
                if not keep[a]:
                    m.mem[a] = 0
            m.mpu.step = step
        step()
    m.mpu.step = hook


def made(verbose):
    bad = 0
    for lines, files, name, typed, want, never in MADE:
        d = Disk(dict(files))
        text, c = sess(lines, disk=d, steps=200_000_000)
        ok = c.halt == 'returned'
        if name is None:                # refused: the message, no file
            ok = ok and want in text and not any(k not in files for k in d.files)
            got = text.split(' F8 SAVE\n', 1)[-1][-300:]
        else:
            f = d.files.get(name.encode())
            ok = ok and f is not None and f[0] == 'P'
            got = text.split(' F8 SAVE\n', 1)[-1][-300:]
            if ok:
                prg = f[1]
                if never is not None:
                    ok = never not in prg
                if name == 'HELLO':             # (step 5) shaken: 2203 bytes, 9 blocks
                    ok = ok and len(prg) < 2300
                m = C64((typed or []) + (['BYE'] if typed else []), (), d, None, max_steps=200_000_000)
                for a in range(0x0801, 0xC000):
                    m.mem[a] = 0
                m.load_prg(prg)
                m.mem[0x91] = 0xFF
                if typed is None:
                    shaken(m, prg)
                got = m.run(sys_address(prg))
                ok = ok and m.halt == 'returned' and want in got and m.sp_end == 0xF7
                if typed is None:
                    ok = ok and got.endswith(want) and '**** RUN64' not in got
        if not ok:
            bad += 1
            print('FAIL made %s: %r' % (lines, got))
        elif verbose:
            print('ok   made %s' % lines)
    return len(MADE), bad


# CAVE, the text adventure (examples/cave*.fth): INCLUDEd and played from
# the title to the ending; its TURNKEY then played by itself: words not
# known, Forth's own words, the dark, SAVE and LOAD, QUIT. (the line typed,
# what the game says after it)
CAVE_WALK = [
    ('E', 'YOU SEE: A BRASS LAMP, A LETTER.'), ('LOOK AT THE LAMP', 'WANTS ONLY A SPARK.'),
    ('TAKE ALL', 'TAKEN: A LETTER.'), ('READ LETTER', ''), ('I', 'YOU CARRY: A BRASS LAMP, A LETTER.'),
    ('W W', ''), ('TAKE FLINT TAKE SHELL', ''), ('LIGHT LAMP', '(5 POINTS)'), ('E N U', ''),
    ('TAKE REED', 'THE GULL SCREAMS'), ('D N E', ''), ('TAKE KEY', 'THE CRAB HOLDS IT'),
    ('GIVE THE SHELL TO THE CRAB', '(10 POINTS)'), ('W N LISTEN', 'DEEPEST, THE\nHIGHEST'),
    ('W TAKE OIL', ''), ('E N', ''), ('USE KEY', 'RUSTED HINGES'), ('USE OIL', ''),
    ('OPEN GATE', '(10 POINTS)'), ('N TURN WHEEL', 'HANDLE TO TURN.'), ('E TAKE CRANK', ''),
    ('TAKE APRON TAKE NOTEBOOK', ''), ('READ NOTEBOOK', ''),
    ('OPEN CABINET TAKE FLUTE', 'TAKEN: THE FLUTE PIPE.'), ('W USE CRANK', ''), ('TURN CRANK', '(15 POINTS)'),
    ('W RING BELL', 'WHICH?'), ('N', 'YOU CANNOT GO THAT WAY.'), ('RING IRON RING GLASS', ''),
    ('RING BRASS RING TIN', '(15 POINTS)'), ('N', ''), ('MEND BELLOWS', 'WHISTLES OUT'),
    ('N PLAY ORGAN', 'PIPES ARE MISSING'), ('S S E S S D D', ''), ('TAKE HORN', 'TAKEN: THE HORN PIPE.'),
    ('E TAKE WAX', ''), ('W U U', ''), ('S S U', ''), ('BLOW HORN', '(10 POINTS)'),
    ('TAKE REED', 'TAKEN: THE REED PIPE.'), ('D N N N N W N', ''), ('MEND BELLOWS', '(10 POINTS)'), ('N', ''),
    ('PUT HORN IN ORGAN', ''), ('PUT REED IN THE ORGAN', ''), ('SCORE', '85 OF 100 POINTS IN'),
    ('USE FLUTE', ''), ('HINT', ''), ('PLAY ORGAN', '100 OF 100 POINTS IN'),
]
CAVE_PLAY = [
    ('LOAD', 'NOT A SAVED GAME.'), ('DANCE', 'I DO NOT KNOW THE WORD DANCE.'), ('BYE', 'KNOW THE WORD BYE.'),
    ('2 3 + .', 'KNOW THE WORD 2.'), ('0 1 !', 'KNOW THE WORD 0.'), ('BEACH', 'KNOW THE WORD BEACH.'),
    (': X ;', 'KNOW THE WORD :.'), ('', ''), ('DROP', 'WHAT? NAME THE THING TOO.'), ('LAMP', 'WHAT ABOUT A BRASS LAMP?'),
    ('TAKE NORTH', 'THAT IS NOT A THING.'), ('TAKE LAMP', 'YOU SEE NO SUCH THING HERE.'), ('TAKE FOO', 'THE WORD FOO.\n\n>'),
    ('E LAMP TAKE', 'TAKEN: A BRASS LAMP.'), ('take lamp', 'YOU HAVE IT ALREADY.'), ('> I', 'YOU CARRY: A BRASS LAMP.'),
    ('DROP THE LAMP', 'DROPPED: A BRASS LAMP.'), ('DROP LAMP', 'YOU DO NOT HAVE IT.'), ('LIGHT LAMP', 'NOT HOLDING A LAMP.'),
    ('TAKE ALL', 'TAKEN: A LETTER.'), ('DROP ALL', 'DROPPED: A LETTER.'), ('I', 'YOU CARRY: NOTHING.'),
    ('TAKE LAMP LIGHT LAMP', 'NOTHING TO MAKE A SPARK'), ('X ALL', 'ONE THING AT A TIME.'), ('W W TAKE FLINT E N N', 'DARKNESS'),
    ('DROP FLINT', 'NEVER FIND IT'), ('TAKE KEY', 'TOO DARK'), ('E', 'FEEL YOUR WAY'), ('LOOK', 'WAYS: NORTH, SOUTH, UP.'),
    ('SAVE', 'SAVED AS CAVE.SAV.'), ('LIGHT LAMP', '(5 POINTS)'), ('N DROP LAMP N', 'DARKNESS'), ('N', 'THE CAVE MOUTH'),
    ('N TAKE LAMP', 'TAKEN: A BRASS LAMP.'), ('HINT', 'BIGGER HOUSE'), ('LOAD', 'THE CAVE MOUTH'), ('HINT', 'WANTS A SPARK'),
    ('LIGHT LAMP N DROP FLINT', 'DROPPED: A FLINT.'), ('S', 'THE CAVE MOUTH'), ('HELP', 'BE LOST.'),
    ('SCORE', '5 OF 100 POINTS IN'), ('QUIT', 'GOOD.'), ('QUIT', 'VISITOR.'),
]


def cave(verbose):
    def play(text, rows):               # each line's answer after it, in order
        pos = 0
        for ln, want in rows:
            i = text.find('> ' + ln + '\n', pos)
            j = text.find(want, i)
            k = text.find('\n> ', i + 3 + len(ln))
            if i < 0 or j < 0 or (0 <= k < j):
                return '%s: %r' % (ln, text[i:i + 400])
            pos = i + 2
        return ''
    files = {b'CAVE' + x + b'.FTH': EX('examples/cave%s.fth' % x.decode().lower()) for x in (b'', b'-ENGINE', b'-WORLD', b'-PLAY')}
    d = Disk(files)
    text, c = sess(['INCLUDE CAVE'] + [l for l, _ in CAVE_WALK] + ['FREE 900 U> .', 'TURNKEY "CAVEGAME" CAVE',
                    'FORGET DUP', '5 DUP * .'], disk=d,
                   keys=[32], steps=400_000_000)
    body = text.split(' F8 SAVE\n', 1)[-1]
    err = play(body, CAVE_WALK)
    if not err and (c.halt != 'returned' or 'FREE 900 U> .\n-1 OK' not in body or '\n25 OK' not in body
                    or b'CAVEGAME' not in d.files):
        err = c.halt + body[-300:]
    game = body[body.find('FOR A HUNDRED'):body.find('CAVE PLAYS AGAIN')]
    if not err and max(map(len, game.split('\n'))) > 38:
        err = 'a line over 38: %r' % max(game.split('\n'), key=len)
    if not err and (any(c.mem[0xD404 + v] & 1 for v in (0, 7, 14)) or c.mem[0xD021] & 15):
        err = 'the sounds or the colours not given back'
    bad = 0
    if err:
        print('FAIL cave, the walk: ' + err)
        bad += 1
    elif verbose:
        print('ok   cave, the walk')
    if b'CAVEGAME' not in d.files:
        return 2, bad + 1
    d2 = Disk({b'CAVE.SAV': ('S', b'NOT A GAME')})
    m = C64([l for l, _ in CAVE_PLAY], [32, ord('N'), ord('Y')], d2, None, max_steps=200_000_000)
    prg = d.files[b'CAVEGAME'][1]
    m.load_prg(prg)
    m.mem[0x91] = 0xFF
    got = m.run(sys_address(prg))
    err = play(got, CAVE_PLAY)
    if not err and (m.halt != 'returned' or len(d2.files[b'CAVE.SAV'][1]) != 80):
        err = m.halt + got[-300:]
    if err:
        print('FAIL cave, the turnkey: ' + err)
        bad += 1
    elif verbose:
        print('ok   cave, the turnkey')
    return 2, bad


PARTS = ['stack', 'text', 'files', 'demos', 'made', 'cave']


def main():
    verbose = '-v' in sys.argv
    bad = n = 0
    parts = [a for a in sys.argv[1:] if a[0] != '-'] or PARTS     # (tests.py stack ...: only those, side by side)
    for t in STACK.strip('\n').split('\n') if 'stack' in parts else []:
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
    for t in TEXT.strip('\n').split('\n') if 'text' in parts else []:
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
    for name, f in (('files', files), ('demos', demos), ('made', made), ('cave', cave)):
        if name in parts:
            fn, fb = f(verbose)
            n += fn
            bad += fb
    print('%d tests, %d failed' % (n, bad))
    return bad


if __name__ == '__main__':
    sys.exit(1 if main() else 0)
