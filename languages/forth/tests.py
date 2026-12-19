#!/usr/bin/env python3
"""RUN64 FORTH in the simulator (../sim.py): each test a line (or lines,
split by |), ->, the stack expected after it (as .S shows it, oldest
first); or => and the text it prints; errors as the console shows them;
then the editor and the files (FILES: lines typed, a disk, what the screen
and the disk show after). python3 tests.py [-v]"""
import sys, os, re
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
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
: R >R R@ R> ; | SEE R => OK|: R >R R@ R> ;|OK
: K CREATE , DOES> @ ; | 5 K FIVE | SEE FIVE => OK|OK|CREATE FIVE ( DOES> OF K )|OK
: J1 3 0 DO 2 0 DO J I + . LOOP LOOP ; | SEE J1 => OK|: J1 3 0 DO 2 0 DO J I + . LOOP LOOP ;|OK
: I1 1 ; IMMEDIATE | SEE I1 => OK|: I1 1 ; IMMEDIATE|OK
VARIABLE V | SEE V => OK|VARIABLE V|OK
-3 CONSTANT C | SEE C => OK|-3 CONSTANT C|OK
CREATE B 2 ALLOT | SEE B => OK|CREATE B|OK
SEE DUP => CODE DUP|OK
SEE NOSUCH => ?UNDEFINED WORD NOSUCH|OK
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
     ['LOADING...\nOK', '10 : HI ." HI" ;\n20 HI\nEDIT', 'RUN\nHIOK'], None),
    (['LOAD T', 'SAVE'], {b'T.FTH': U('1 .\n')}, None, (), ['SAVING "T.FTH" ON 8'], {b'T.FTH': U('1 .\n')}),
    (['EDIT', '10 2 .', 'SAVE "OLD"', 'SAVE "OLD"'], {b'OLD.FTH': U('1 .\n')}, None, [ord('N'), ord('Y')],
     ['REPLACE "OLD.FTH"? Y/N N\nNOT SAVED', 'REPLACE "OLD.FTH"? Y/N Y\nEDIT'], {b'OLD.FTH': U('2 .\n')}),
    (['SAVE'], {}, None, (), ['?NO NAME'], None),
    (['LOAD "NOPE"'], {}, None, (), ['LOADING...\n62,FILE NOT FOUND,00,00\nOK'], None),
    (['INCLUDE LIB', 'SQ2 .'], {b'LIB.FTH': U(': SQ2 DUP * ;\n7\n')}, None, (), ['SQ2 .\n49 OK'], None),
    (['INCLUDE LIB'], {b'LIB.FTH': U(': A 1 ;\n: B NOPE ;\n')}, None, (), ['?UNDEFINED WORD NOPE IN LIB.FTH 2\nOK'], None),
    (['INCLUDE LIB.TXT', '.'], {b'LIB.TXT': ('S', b'3 4 +\r')}, None, (), ['.\n7 OK'], None),
    (['WORDS'], {b'DEMO.FTH': U(': HI ." HELLO" ;\nHI\n')}, '"DEMO",U /R', (), ['LOADING...\nHELLOOK\nWORDS\nHI HELP'], None),
    (['LIST'], {b'DEMO.FTH': U(': HI ." HELLO" ;\nHI\n')}, 'DEMO', (), ['LOADING...\nOK\nLIST\n10 : HI ." HELLO" ;'], None),
    (['EDIT', '10 1 .', '20 : TWO 2 ;', '30 TWO .', 'EDIT TWO'], {}, None, (), ['<CLR>20 : TWO 2 ;\n30 TWO .\nEDIT'], None),
    (['EDIT NOPE'], {}, None, (), ['?NOT IN THE SOURCE'], None),
    (['DRIVE 9', 'LOAD "X"', 'DRIVE 8'], {}, None, (), ['NO DRIVE 9'], None),
    (['NEW', 'LIST'], {}, None, (), ['BYTES FREE, 9983 FOR SOURCE\nOK\nLIST\nEDIT'], None),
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
    fn, fb = files(verbose)
    n += fn
    bad += fb
    print('%d tests, %d failed' % (n, bad))
    return bad


if __name__ == '__main__':
    sys.exit(1 if main() else 0)
