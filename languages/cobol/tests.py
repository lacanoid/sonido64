import os, sys
from ctest import run
T = []
def t(name, data, proc, expect, inp=()):
    T.append((name, data, proc, expect, inp))
HEAD = "IDENTIFICATION DIVISION.\nPROGRAM-ID. T.\nDATA DIVISION.\nWORKING-STORAGE SECTION.\n"

t('pictures', """
01 A PIC 9(5) VALUE 42.
01 B PIC ZZZ9 VALUE 42.
01 C PIC S999 VALUE -7.
01 D PIC 999V99 VALUE 12.5.
01 E PIC ZZ9.99 VALUE 3.14159.
01 F PIC X(5) VALUE "HI".
01 G PIC 99 VALUE 1234.
""", """
    DISPLAY "[" A "][" B "][" C "][" D "][" E "][" F "][" G "]".
    STOP RUN.""", "[00042][  42][-007][01250][  3.14][HI   ][34]")
t('pictures: Z after the point, 255', """
01 A PIC ZZZ.ZZ VALUE 12.34.
01 B PIC X(255) VALUE "B".
01 N PIC 99 OCCURS 255 VALUE 7.
01 R PIC 99 VALUE 5.
""", """
    DISPLAY "[" A "]" N(255).
    CALL "RANDOM" USING 0 R. DISPLAY R.
    STOP RUN.""", "[ 12.34]07\n00")
t('arithmetic verbs', """
01 A PIC 999 VALUE 10.
01 B PIC 999 VALUE 3.
01 C PIC 999.
01 R PIC 999.
01 N PIC S999.
""", """
    ADD 5 TO A. DISPLAY A.
    ADD A B GIVING C. DISPLAY C.
    ADD 1 TO A GIVING C. DISPLAY C.
    SUBTRACT 2 FROM A. DISPLAY A.
    SUBTRACT B FROM A GIVING C. DISPLAY C.
    MULTIPLY B BY A. DISPLAY A.
    MULTIPLY 2 BY B GIVING C. DISPLAY C.
    DIVIDE 3 INTO A. DISPLAY A.
    DIVIDE A BY 4 GIVING C REMAINDER R. DISPLAY C " " R.
    SUBTRACT 50 FROM B GIVING N. DISPLAY N.
    SUBTRACT 50 FROM B GIVING C. DISPLAY C.
    STOP RUN.""", "015\n018\n016\n013\n010\n039\n006\n013\n003 001\n-047\n047")
t('compute and decimals', """
01 X PIC S9(5)V99.
01 Y PIC 9(3) VALUE 7.
01 P PIC ZZZ9.99.
01 Q PIC 9(5).
""", """
    COMPUTE X = (Y + 3) * 2 - 1 / 4.
    MOVE X TO P. DISPLAY P.
    COMPUTE P = Y / 3. DISPLAY P.
    COMPUTE Q = 2 ** 10 + Y * -2. DISPLAY Q.
    COMPUTE P = 19.99 * 3. DISPLAY P.
    COMPUTE X = 0 - 12.5. DISPLAY X.
    STOP RUN.""", "  19.75\n   2.33\n01010\n  59.97\n-0001250")
t('if, else, conditions', """
01 A PIC 99 VALUE 5.
01 NAME PIC X(10) VALUE "ALICE".
""", """
    IF A > 3 DISPLAY "BIG" ELSE DISPLAY "SMALL" END-IF.
    IF A IS LESS THAN 3 THEN DISPLAY "SMALL" ELSE DISPLAY "BIG".
    IF A = 5 AND NOT A = 6 DISPLAY "FIVE".
    IF A >= 5 IF A <= 5 DISPLAY "EXACTLY" ELSE DISPLAY "NO" END-IF
       DISPLAY "AFTER" END-IF.
    IF A GREATER THAN OR EQUAL TO 6 OR A EQUAL TO 5 DISPLAY "OR WORKS".
    IF NAME = "ALICE" DISPLAY "HI ALICE".
    IF NAME NOT = SPACES DISPLAY "HAS A NAME".
    IF A IS POSITIVE DISPLAY "POSITIVE".
    IF A < 0 DISPLAY "NEVER".
    DISPLAY "END".
    STOP RUN.""", "BIG\nBIG\nFIVE\nEXACTLY\nAFTER\nOR WORKS\nHI ALICE\nHAS A NAME\nPOSITIVE\nEND")
t('perform forms', """
01 I PIC S99.
01 N PIC 99 VALUE 0.
01 M PIC 999 VALUE 3.
""", """
MAIN.
    PERFORM HELLO.
    PERFORM HELLO 2 TIMES.
    PERFORM COUNT-UP UNTIL N >= 3.
    PERFORM SHOW-I VARYING I FROM 1 BY 2 UNTIL I > 7.
    PERFORM A1 THRU A2.
    PERFORM 3 TIMES DISPLAY "*" WITH NO ADVANCING END-PERFORM.
    DISPLAY " ".
    PERFORM VARYING I FROM 10 BY -3 UNTIL I < 1
        DISPLAY I WITH NO ADVANCING
    END-PERFORM.
    DISPLAY " ".
    PERFORM UNTIL M > 100 ADD 50 TO M END-PERFORM.
    DISPLAY M.
    PERFORM 0 TIMES DISPLAY "NEVER" END-PERFORM.
    STOP RUN.
HELLO.
    DISPLAY "HELLO".
COUNT-UP.
    ADD 1 TO N.
    DISPLAY "N=" N.
SHOW-I.
    DISPLAY I WITH NO ADVANCING.
    IF I = 7 DISPLAY " ".
A1.
    DISPLAY "A1".
A2.
    DISPLAY "A2".
""", "HELLO\nHELLO\nHELLO\nN=01\nN=02\nN=03\n01030507 \nA1\nA2\n*** \n10070401 \n103")
t('go to and nested perform', """
01 K PIC 9 VALUE 0.
""", """
START-HERE.
    ADD 1 TO K.
    IF K < 3 GO TO START-HERE.
    DISPLAY "K=" K.
    PERFORM OUTER.
    DISPLAY "DONE".
    STOP RUN.
OUTER.
    DISPLAY "OUTER".
    PERFORM INNER.
    DISPLAY "OUTER AGAIN".
INNER.
    DISPLAY "INNER".
""", "K=3\nOUTER\nINNER\nOUTER AGAIN\nDONE")
t('go to depending on', """
01 K PIC S9(4) VALUE -1.
""", """
AGAIN.
    GO TO ONE, TWO
        THREE DEPENDING ON K.
    DISPLAY "NONE" K.
NEXT-ONE.
    ADD 1 TO K.
    IF K = 5 MOVE 257 TO K.
    IF K < 300 AND K NOT = 258 GO TO AGAIN.
    IF K = 258 GO TO THREE DEPENDING K - 257 END-IF.
    DISPLAY "NOT HERE".
ONE.
    DISPLAY "ONE".
    GO TO NEXT-ONE.
TWO.
    DISPLAY "TWO". GO TO NEXT-ONE.
THREE.
    DISPLAY "THREE".
    IF K = 3 GO TO NEXT-ONE.
    STOP RUN.
""", "NONE-0001\nNONE0000\nONE\nTWO\nTHREE\nNONE0004\nNONE0257\nTHREE")
t('tables (OCCURS)', """
01 T PIC 999 OCCURS 5 TIMES.
01 I PIC 9.
01 S PIC 9999 VALUE 0.
""", """
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > 5
        COMPUTE T(I) = I * I
    END-PERFORM.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > 5
        ADD T(I) TO S
    END-PERFORM.
    DISPLAY T(3) " " T(5) " " S.
    STOP RUN.""", "009 025 0055")
t('big numbers 0.26', """
01 A PIC 9(18) VALUE 123456789012345678.
01 B PIC S9(12)V99 VALUE -1234567890.5.
01 E PIC ZZZZZZZZZZZZZZZ9.99.
01 F PIC Z(19)9.
01 X PIC X(20).
01 N PIC 9(4).
01 C PIC 9(20) VALUE 0.
01 T PIC 9(12) OCCURS 3.
01 I PIC 9 VALUE 2.
01 G PIC 9(9) VALUE 999999999.
01 M PIC 9(36).
""", """
    DISPLAY A. DISPLAY B. MOVE B TO E. DISPLAY E.
    MOVE A TO F. DISPLAY F. MOVE A TO X. DISPLAY X "|".
    MOVE A TO N. DISPLAY N. MOVE "98765432109876" TO C. DISPLAY C.
    MOVE 111111111111 TO T(I). ADD 1 TO T(I). DISPLAY T(2).
    COMPUTE C = G * G. DISPLAY C. ADD G TO C. DISPLAY C.
    MULTIPLY 1000000 BY G GIVING C. DISPLAY C.
    COMPUTE M = 2 ** 100. DISPLAY M.
    COMPUTE M = 12345678901234567890 - 12345678901234567889. DISPLAY M.
    IF A > 123456789012345677 DISPLAY "MORE".
    IF B < 0 AND B IS NEGATIVE DISPLAY "BELOW".
    DISPLAY 12345678901234.56.
    DIVIDE A BY 1000 GIVING C REMAINDER N. DISPLAY C " " N.
    PERFORM VARYING C FROM 9999999999 BY 1 UNTIL C > 10000000001
      DISPLAY C " " WITH NO ADVANCING END-PERFORM.
    STOP RUN.""", "123456789012345678\n-00123456789050\n      1234567890.50\n  123456789012345678\n123456789012345678  |\n5678\n00000098765432109876\n111111111112\n00999999998000000001\n00999999999000000000\n00000999999999000000\n000001267650600228229401496703205376\n000000000000000000000000000000000001\nMORE\nBELOW\n12345678901234.56\n00000123456789012345 0678\n00000000009999999999 00000000010000000000 00000000010000000001 ")

t('moves', """
01 A PIC X(8) VALUE "ABCDEFGHIJ".
01 B PIC X(3).
01 N PIC 999.
01 M PIC 99V9.
""", """
    MOVE A TO B. DISPLAY B.
    MOVE "42" TO N. DISPLAY N.
    MOVE 7.25 TO M. DISPLAY M.
    MOVE N TO B. DISPLAY B.
    MOVE SPACES TO A. DISPLAY "[" A "]".
    MOVE ZERO TO N. DISPLAY N.
    MOVE 12 TO N M. DISPLAY N " " M.
    STOP RUN.""", "ABC\n042\n072\n42 \n[        ]\n000\n012 120")
t('accept', """
01 NAME PIC X(10).
01 AGE PIC 99.
01 PRICE PIC 999V99.
""", """
    DISPLAY "NAME? " WITH NO ADVANCING.
    ACCEPT NAME.
    DISPLAY "AGE? " WITH NO ADVANCING.
    ACCEPT AGE.
    ADD 1 TO AGE.
    ACCEPT PRICE.
    DISPLAY "HELLO " NAME "NEXT YEAR " AGE " " PRICE.
    STOP RUN.""", "NAME? BOB\nAGE? 9\n12.5\nHELLO BOB       NEXT YEAR 10 01250", inp=['BOB', '9', '12.5'])
t('call extras', """
01 R PIC 99.
01 OK PIC 9 VALUE 1.
01 I PIC 999.
01 V PIC 999.
""", """
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > 100
        CALL "RANDOM" USING 6 R
        IF R < 1 OR R > 6 MOVE 0 TO OK END-IF
    END-PERFORM.
    CALL "POKE" USING 50000 77.
    CALL "PEEK" USING 50000 V.
    CALL "PLOT" USING 1 2 81 5.
    DISPLAY OK " " V.
    STOP RUN.""", "1 077")
t('call text', """
01 T PIC X(4) VALUE "AB".
01 V PIC 999.
01 W PIC 999.
""", """
    CALL "TEXT" USING 37 3 T 6.
    CALL "PEEK" USING 1181 V.
    CALL "PEEK" USING 1183 W.
    DISPLAY V " " W.
    CALL "TEXT" USING 0 4 "Z!" 2.
    CALL "PEEK" USING 1184 V.
    CALL "PEEK" USING 55457 W.
    DISPLAY V " " W.
    STOP RUN.""", "001 032\n026 002")
t('call extras 0.15', """
01 T PIC 9(8).
01 A PIC 999.
01 N PIC 999 VALUE 5.
01 F PIC 9(5).
""", """
    CALL "CLOCK" USING 12 34 56.
    ACCEPT T FROM TIME.
    CALL "POKE" USING 1064 81.
    CALL "SCREEN" USING 0 1 A.
    DISPLAY T " " A.
    CALL "POKE" USING 49152 200. CALL "POKE" USING 49153 169.
    CALL "POKE" USING 49154 42. CALL "POKE" USING 49155 96.
    CALL "SYS" USING 49152 A 0 N.
    CALL "FRE" USING F.
    IF F > 10000 DISPLAY A " " N.
    STOP RUN.""", "12345600 081\n042 006")
t('short number literals 0.16', """
01 A PIC 9(5).
01 B PIC 9V9.
""", """
    MOVE 255 TO A. ADD 1 TO A. DISPLAY A " " 0 " " 256 " " 0.5.
    COMPUTE B = 255 / 100. DISPLAY B.
    PERFORM 3 TIMES DISPLAY "*" WITH NO ADVANCING END-PERFORM.
    DISPLAY " " -7.
    STOP RUN.""", "00256 0 256 0.5\n25\n*** -7")
t('subscript expressions 0.16', """
01 I PIC 99 VALUE 2.
01 N PIC 999 OCCURS 5.
""", """
    MOVE 7 TO N(I + 1). MOVE 9 TO N(I - 1). MOVE 4 TO N(I * 2 + 1).
    COMPUTE N(I) = N(I + 1) * 10 + N((I + 3) / 5).
    DISPLAY N(1) " " N(2) " " N(3) " " N(5).
    STOP RUN.""", "009 079 007 004")
t('reference modification 0.16', """
01 T PIC X(10) VALUE "ABCDEFGHIJ".
01 W PIC X(5) VALUE "-----".
01 I PIC 99 VALUE 2.
01 NM PIC X(4) OCCURS 3.
""", """
    DISPLAY T(3:2) "|" T(I + 1:3) "|" T(8:).
    MOVE T(1:3) TO W(2:3). DISPLAY W.
    MOVE "XYZ" TO T(I * 2:2). DISPLAY T.
    MOVE "WXYZ" TO NM(2). DISPLAY NM(2)(2:2).
    IF T(1:2) = "AB" DISPLAY "EQ" END-IF.
    STOP RUN.""", "CD|CDE|HIJ\n-ABC-\nABCXYFGHIJ\nXY\nEQ")
# (0.20) forms: {@row,col} a PLOT (from 0), {R} {r} reverse on and off
K = lambda s: [ord(c) for c in s]
FORMS = [
 ('display at', "01 A PIC 999 VALUE 7.\n", """
    DISPLAY "HI" AT LINE 5 COL 7.
    DISPLAY "X" AT 1012 WITH REVERSE-VIDEO. DISPLAY "Y".
    DISPLAY A AT LINE 3 COLUMN 1 WITH HIGHLIGHT.
    DISPLAY "Z" WITH BLANK SCREEN AT COL 2.
    STOP RUN.""", [], "{@4,6}HI{@9,11}{R}X{r}Y\n{@2,0}{R}007{r}<CLR>{@2,1}Z"),
 ('accept at', "01 N PIC 999 VALUE 42.\n01 T PIC X(4) VALUE \"ABCD\".\n01 C PIC X.\n", """
    ACCEPT N AT 0102. DISPLAY N.
    ACCEPT N AT 0102. DISPLAY N.
    ACCEPT T AT 0201. DISPLAY T.
    ACCEPT T AT 0201. DISPLAY T.
    ACCEPT C AT 0301 WITH AUTO. DISPLAY C.
    STOP RUN.""", K('9X1') + [13] + [0x1D] + K('5') + [13] + [0x1D, 0x1D, 0x14, 0x94] + K('Z') + [13] + [0x93] + K('Q') + [13] + K('Y'),
  "{@0,1}{@0,1}0{R}42{@0,1}9{r} {R} {@0,1}91{r} {@0,1}091091\n"   # 9, X (not a digit), 1
  "{@0,1}{@0,1}0{R}91{@0,1}0{r}9{R}1{@0,1}05{r}1{@0,1}051051\n"     # CRSR right, 5: edited
  "{@1,0}{@1,0}A{R}BCD{@1,0}A{r}B{R}CD{@1,0}AB{r}C{R}D{@1,0}A{r}C{R}D {@1,0}A{r} {R}CD{@1,0}AZ{r}C{R}D{@1,0}{r}AZCDAZCD\n"  # DEL, INST, Z
  "{@1,0}{@1,0}A{R}ZCD{@1,0}{r} {R}   {@1,0}Q{r} {R}  {@1,0}{r}Q   Q   \n"   # CLR, Q
  "{@2,0}{@2,0} {@2,0}YY"),
 ('screen section', "01 NM PIC X(3) VALUE \"ADA\".\n01 N PIC 99 VALUE 5.\n"
  "SCREEN SECTION.\n01 FORM BLANK SCREEN.\n 05 LINE 2 COL 3 VALUE \"NAME:\".\n"
  " 05 F1 COL 10 PIC X(3) USING NM REVERSE-VIDEO.\n 05 LINE 3 COL 3 VALUE \"N:\". 05 COL 10 USING N.\n"
  " 05 VALUE \"!\". 05 FILLER LINE 4 COL 1 TO N.\n", """
    DISPLAY FORM. ACCEPT FORM.
    DISPLAY NM N.
    STOP RUN.""", K('BO') + [0x11] + K('7') + [0x91, 0x1D] + K('B') + [13, 13] + K('3') + [13],
  "<CLR>{@0,0}{@1,2}NAME:{@1,9}{R}ADA{@2,2}{r}N:{@2,9}05{@2,11}!{@3,0}"
  "{@1,9}{@1,9}A{R}DA{@1,9}B{r} {R} {@1,9}BO{r} {@1,9}{R}BO "          # BO, CRSR down
  "{@2,9}{@2,9}{r}0{R}5{@2,9}7{r} {@2,9}07"                           # 7, CRSR up
  "{@1,9}{@1,9}B{R}O {@1,9}B{r}O{R} {@1,9}BB{r} {@1,9}{R}BB "          # CRSR right, B, RETURN
  "{@2,9}{@2,9}{r}0{R}7{@2,9}{r}07{@3,0}{@3,0}0{R}7{@3,0}3{r} {@3,0}03BB 03"),  # RETURN; the TO field: 3
]
ERR = [
 ('reference modification', "01 T PIC X(4).\n", "    DISPLAY T(3:3).\n", "?SUBSCRIPT ERROR IN 70"),
 ('syntax', "01 A PIC 9.\n", "    MOVE TO A.\n", "?SYNTAX ERROR IN 70"),
 ('undefined paragraph', "", "    PERFORM NOWHERE.\n", "?UNDEFINED NOWHERE"),
 ('subscript', "01 T PIC 9 OCCURS 3.\n", "    MOVE 1 TO T(4).\n", "?SUBSCRIPT ERROR IN 70"),
 ('divide by zero', "01 A PIC 9.\n", "    DIVIDE 0 INTO A.\n", "?DIVIDE BY ZERO ERROR IN 70"),
 ('bad picture', "01 A PIC 9X.\n", "    STOP RUN.\n", "?PICTURE ERROR IN 50"),
 ('text over 255', "01 A PIC X(256).\n", "    STOP RUN.\n", "?PICTURE ERROR IN 50"),
 ('text over 255, 2', "01 A PIC X(300).\n", "    STOP RUN.\n", "?PICTURE ERROR IN 50"),
 ('text over 255, 3', "01 A PIC X(200)X(56).\n", "    STOP RUN.\n", "?PICTURE ERROR IN 50"),
 ('occurs over 255', "01 A PIC 9 OCCURS 300.\n", "    STOP RUN.\n", "?OCCURS SIZE ERROR IN 50"),
 ('occurs 256', "01 A PIC 9 OCCURS 256.\n", "    STOP RUN.\n", "?OCCURS SIZE ERROR IN 50"),
 ('no procedure division', "01 A PIC 9.\n", None, "?NO PROCEDURE DIVISION"),
]
fails = 0
if len(sys.argv) == 2:                                # tests.py f: the files only
    T = []
if len(sys.argv) == 3 and sys.argv[1].isdigit():      # tests.py PART PARTS: a part of the plain ones
    T = T[int(sys.argv[1])::int(sys.argv[2])]
for name, data, proc, expect, inp in T:
    src = HEAD + data.strip('\n') + "\nPROCEDURE DIVISION.\n" + proc.strip('\n')
    out, c = run(src, inp)
    ok = out.strip('\n') == expect
    fails += not ok
    print('%-26s %s (%d instr)' % (name, 'ok' if ok else 'FAIL', c.steps))
    if not ok: print('  expected', repr(expect)); print('  got     ', repr(out[:400]))
for name, data, proc, keys, expect in FORMS:
    src = HEAD + data.strip('\n') + "\nPROCEDURE DIVISION.\n" + proc.strip('\n')
    out, c = run(src, keys=keys, plot_marks=True)
    if os.environ.get('C128'):          # (the C128's simulator does not note reverse)
        expect = expect.replace('{R}', '').replace('{r}', '')
    ok = out.strip('\n') == expect
    fails += not ok
    print('%-26s %s (%d instr)' % (name, 'ok' if ok else 'FAIL', c.steps))
    if not ok: print('  expected', repr(expect)); print('  got     ', repr(out))
for name, data, proc, expect in ERR:
    src = HEAD + data + ("PROCEDURE DIVISION.\n" + proc if proc else "")
    out, c = run(src)
    ok = expect in out
    fails += not ok
    print('%-26s %s' % ('error: ' + name, 'ok' if ok else 'FAIL'))
    if not ok: print('  expected', repr(expect)); print('  got     ', repr(out[:400]))
out, c = run('ENVIRONMENT DIVISION.\n    SELECT F ASSIGN TO "T".\nPROCEDURE DIVISION.\n    CLOSE F.\n    READ F.\n')
ok = '?FILE NOT OPEN ERROR IN 50' in out
fails += not ok
print('%-26s %s' % ('error: file not open', 'ok' if ok else 'FAIL'))
if len(sys.argv) == 3:
    print('FAILURES:', fails); sys.exit()
# (0.20) EDITDAT: PEOPLE.DAT read, a card added and saved; run again, found
# (0.20, .DBF: a city and a year too; EDITDBF the same on PEOPLE.DBF)
import os, sys, datetime
from sim import Disk
sys.path.insert(0, os.path.join('..', '..', 'tools'))
import dbf, twins
dat = open(os.path.join('..', 'disk', 'cobol', 'people.dat'), 'rb').read()
d = Disk({b'PEOPLE.DAT': ('S', dat)})
ed = open('examples/editdat.cbl').read()
ADD = K('NNPA777') + [13] + K('TESTER') + [13] + K('KRANJ') + [13] + K('1999') + [13] + K('Q')
out, c = run(ed, keys=ADD, disk=d, max_steps=600_000_000)
new = d.files[b'PEOPLE.DAT'][1]
ok = '151 RECORDS SAVED' in out and new.endswith(b'\r777 TESTER     KRANJ        1999\r') and new.startswith(dat.split(b'\r')[0] + b'\r')
out, c = run(ed, keys=K('FTES') + [13] + K('X'), disk=d, max_steps=600_000_000)
ok = ok and 'RECORD151OF151' in out.replace(' ', '') and d.files[b'PEOPLE.DAT'][1] == new
fails += not ok
print('%-26s %s' % ('editdat: add, save, find', 'ok' if ok else 'FAIL'))
# (0.20, .DBF) the .DBF twins are the .DAT programs with the files' names changed
ok = all(twins.twin(open('examples/%s.cbl' % a).read()) == open('examples/%s.cbl' % b).read()
         for a, b in (('polysort', 'polydbf'), ('editdat', 'editdbf')))
fails += not ok
print('%-26s %s' % ('dbf: twins in step', 'ok' if ok else 'FAIL'))
# (0.20, .DBF) EDITDBF: PEOPLE.DBF (tools/dbf.py's) read, the 3rd card deleted,
# one added, saved: a valid dBase III file, the other records byte for byte
pdbf = open(os.path.join('..', 'disk', 'cobol', 'people.dbf'), 'rb').read()
d = Disk({b'PEOPLE.DBF': ('S', pdbf)})
eb = open('examples/editdbf.cbl').read()
out, c = run(eb, keys=K('NNDYA777') + [13] + K('TESTER') + [13] + K('KRANJ') + [13] + K('1999') + [13]
             + K('Q'), disk=d, max_steps=600_000_000)
nb = d.files[b'PEOPLE.DBF'][1]
f0, r0, _ = dbf.read(pdbf)
f1, r1, _ = dbf.read(nb)
hl, rl = 32 + 32 * 4 + 1, 30
recs0 = [pdbf[hl + i * rl: hl + (i + 1) * rl] for i in range(150)]
recs1 = [nb[hl + i * rl: hl + (i + 1) * rl] for i in range(150)]
ok = (dbf.check(nb) == [] and f1 == f0 and len(r1) == 150 and r1[-1] == (False, ['777', 'TESTER', 'KRANJ', '1999'])
      and recs1[:2] + recs1[2:149] == recs0[:2] + recs0[3:] and nb[32:hl] == pdbf[32:hl]
      and b'DBFTMP0' not in d.files and '150 RECORDS SAVED IN PEOPLE.DBF' in out)
fails += not ok
print('%-26s %s' % ('editdbf: add, delete, save', 'ok' if ok else 'FAIL'))
if not ok: print(dbf.check(nb), len(r1), r1[-1:], sorted(d.files), out[-200:])
# (0.20, .DBF) .DBF read: fields by name in any order, else by place (P-X: the
# 4th field), deleted records passed over, a-z as PETSCII; EXTEND; WRITE
# FROM cut into the items; numbers with a sign and decimals
src = dbf.write([('NR', 'N', 3, 0), ('WHO', 'C', 6, 0), ('PRICE', 'N', 7, 2), ('NOTE', 'C', 4, 0)],
                [[1, 'Ada', 2.5, 'x'], (True, [2, 'GONE', 0, '']), [3, 'BOB', -12.25, 'yz']], datetime.date(2026, 1, 2))
d = Disk({b'T.DBF': ('S', src)})
P = """ENVIRONMENT DIVISION.
 SELECT F ASSIGN TO "T.DBF".
 SELECT G ASSIGN TO "U.DBF".
DATA DIVISION.
FILE SECTION.
FD F. 01 R.
 05 PRICE PIC S999V99. 05 WHO PIC X(6). 05 NR PIC 99. 05 P-X PIC X(4).
FD G. 01 S.
 05 G-N PIC 999. 05 FILLER PIC X. 05 G-T PIC X(5).
WORKING-STORAGE SECTION.
01 E PIC 9. 01 L PIC X(30).
PROCEDURE DIVISION.
 OPEN INPUT F.
 PERFORM UNTIL E = 1 READ F INTO L AT END MOVE 1 TO E NOT AT END
  DISPLAY NR "|" WHO "|" PRICE "|" P-X "|" L "|" END-PERFORM.
 CLOSE F.
 OPEN OUTPUT G. MOVE 7 TO G-N. MOVE "ONE" TO G-T. WRITE S. CLOSE G.
 OPEN EXTEND G. WRITE S FROM "042 TWO  ". CLOSE G.
 STOP RUN.
"""
out, c = run(HEAD.replace('DATA DIVISION.\nWORKING-STORAGE SECTION.\n', '') + P, disk=d, max_steps=40_000_000)
u = d.files.get(b'U.DBF', ('', b''))[1]
want = [(False, ['7', 'ONE']), (False, ['42', 'TWO'])]
rd = dbf.read(u) if u else None
ok = (out.strip('\n') == '01|A{196}{193}   |00250|{216}   | 00250A{196}{193}   01{216}               |\n'
      '03|BOB   |-01225|{217}{218}  |-01225BOB   03{217}{218}              |'
      and dbf.check(u) == [] and [(x, [v.strip() for v in y]) for x, y in rd[1]] == want
      and rd[0] == [('G_N', 'N', 3, 0), ('G_T', 'C', 5, 0)] and rd[2] == datetime.date(2026, 1, 2) and b'DBFTMP1' not in d.files)
fails += not ok
print('%-26s %s' % ('dbf: read, extend, write', 'ok' if ok else 'FAIL'))
if not ok: print(repr(out), rd, dbf.check(u) if u else None, sorted(d.files))
print('FAILURES:', fails)
