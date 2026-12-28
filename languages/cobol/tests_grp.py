"""COBOL's groups and REDEFINES (0.26)"""
from ctest import run
from sim import Disk
fails = 0
import sys
ONLY = sys.argv[1:]
W = "IDENTIFICATION DIVISION.\nPROGRAM-ID. G.\nDATA DIVISION.\nWORKING-STORAGE SECTION.\n"
def g(name, data, proc, expect, head=W, disk=None):
    global fails
    if ONLY and name not in ONLY: return
    import re
    proc = re.sub(r'\. (?=[A-Z])', '.\n    ', proc)
    out, c = run(head + data.strip('\n') + '\nPROCEDURE DIVISION.\n' + proc.strip('\n') + '\n    STOP RUN.', disk=disk, max_steps=40_000_000)
    got = '\n'.join(l.rstrip() for l in out.strip('\n').split('\n'))
    ok = got == expect
    fails += not ok
    print('%-26s %s' % (name, 'ok' if ok else 'FAIL'))
    if not ok: print('  expected %r\n  got      %r' % (expect, got))
g('group as text', """
01 WHO.
  05 NAME PIC X(5) VALUE "ANNA".
  05 AGE PIC 999 VALUE 42.
  05 PLACE.
    10 TOWN PIC X(4) VALUE "GRAZ".
    10 ZIP PIC 9(4) VALUE 8010.
01 COPY-OF.
  05 N2 PIC X(5).
  05 A2 PIC 9(3).
  05 FILLER PIC X(8).
01 L PIC X(20).
""", """
    DISPLAY WHO "|". DISPLAY PLACE "|".
    MOVE WHO TO COPY-OF. DISPLAY N2 A2. ADD 1 TO A2. DISPLAY COPY-OF "|".
    IF WHO = COPY-OF DISPLAY "SAME" ELSE DISPLAY "OTHER".
    MOVE WHO TO L. DISPLAY L "|".
    MOVE "BOB  007WIEN1010" TO WHO. DISPLAY AGE " " ZIP " " TOWN.
    IF PLACE = "WIEN1010" DISPLAY "VIENNA".
    MOVE SPACES TO WHO. DISPLAY WHO "|". DISPLAY AGE.
    MOVE COPY-OF TO WHO. DISPLAY WHO "|".""",
"ANNA 042GRAZ8010|\nGRAZ8010|\nANNA 042\nANNA 043GRAZ8010|\nOTHER\nANNA 042GRAZ8010    |\n7 1010 WIEN\nVIENNA\n     000    0000|\n000\nANNA 043GRAZ8010|".replace('\n7 1010','\n007 1010'))
g('group with OCCURS', """
01 I PIC 9.
01 T.
  05 LN OCCURS 3 TIMES.
    10 NM PIC X(3).
    10 QT PIC S99.
    10 DT.
      15 D1 PIC 9.
      15 D2 PIC 9.
01 ONE PIC X(8).
""", """
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
      MOVE "N" TO NM(I)
      COMPUTE QT(I) = I * 10 - 20 MOVE I TO D1(I) D2(I) 
      END-PERFORM.
    DISPLAY T "|". DISPLAY LN(2) "|". MOVE LN(1) TO LN(3). DISPLAY LN(3) "|".
    MOVE "XYZ 1289" TO LN(2). DISPLAY NM(2) QT(2) D1(2) D2(2). DISPLAY DT(2). MOVE LN(2) TO ONE. DISPLAY ONE.
    MOVE "AAA 0111BBB 0222CCC 0333" TO T. DISPLAY QT(3) DT(1) NM(2).""",
"N  -1011N   0022N   1033|\nN   0022|\nN  -1011|\nXYZ1289\n89\nXYZ 1289\n0311BBB")
g('redefines a text', """
01 I PIC 99.
01 M-TEXT PIC X(36) VALUE "JANFEBMARAPRMAYJUNJULAUGSEPOCTNOVDEC".
01 MONTHS REDEFINES M-TEXT.
  05 MONTH PIC X(3) OCCURS 12.
01 D PIC X(8) VALUE "20261228".
01 D-PARTS REDEFINES D.
  05 YY PIC 9(4).
  05 MM PIC 99.
  05 DD PIC 99.
""", """
    MOVE 5 TO I. DISPLAY MONTH(I) MONTH(12) MONTH(1).
    DISPLAY DD "." MONTH(MM) "." YY. ADD 1 TO DD. DISPLAY D. COMPUTE YY = YY * 2 - 1000. DISPLAY D.
    MOVE "20270131" TO D. IF MM = 1 AND DD > 30 DISPLAY "END OF " MONTH(MM).
    MOVE "19991231" TO D-PARTS. DISPLAY D " " YY.""",
"MAYDECJAN\n28.DEC.2026\n20261229\n30521229\nEND OF JAN\n19991231 1999")
g('redefines a table', """
01 T.
  05 FILLER PIC X(6) VALUE "RED 10".
  05 FILLER PIC X(6) VALUE "BLUE20".
  05 FILLER PIC X(6) VALUE "PINK35".
01 C REDEFINES T.
  05 CL OCCURS 3.
    10 CN PIC X(4).
    10 CP PIC 99.
01 I PIC 9.
01 S PIC 999 VALUE 0.
""", """
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 
    ADD CP(I) TO S END-PERFORM. DISPLAY S.
    MOVE 99 TO CP(2). MOVE "GREY" TO CN(3). DISPLAY T "|". DISPLAY CL(2) "|". MOVE CL(2) TO CL(1). DISPLAY C "|".""",
"065\nRED 10BLUE99GREY35|\nBLUE99|\nBLUE99BLUE99GREY35|")
g('redefines numbers', """
01 N PIC 9(6) VALUE 123456.
01 P REDEFINES N.
  05 HI PIC 999.
  05 LO PIC 999.
01 Q PIC 9(12) VALUE 111222333444.
01 QT REDEFINES Q PIC 9(4) OCCURS 3.
01 QX REDEFINES Q PIC X(12).
01 R.
  05 A PIC S999 VALUE -5.
  05 B REDEFINES A PIC X(4).
  05 E PIC 99V99 VALUE 12.34.
  05 F REDEFINES E.
    10 F1 PIC 99.
    10 F2 PIC 99.
""", """
    DISPLAY HI " " LO. ADD 1 TO N. DISPLAY LO. MOVE 7 TO HI. DISPLAY N. COMPUTE N = HI * LO. DISPLAY N.
    DISPLAY QT(1) QT(2) QT(3). MOVE 0 TO QT(2). ADD 1 TO Q. DISPLAY Q. DISPLAY QX.
    DISPLAY B "|" F1 "," F2. MOVE 99 TO F2. DISPLAY E. DISPLAY R "|". ADD 10 TO A. DISPLAY B "|".""",
"123 456\n457\n007457\n003199\n111222333444\n111200003445\n111200003445\n-005|12,34\n1299\n-0051299|\n 005|")
F = """IDENTIFICATION DIVISION.
PROGRAM-ID. G.
ENVIRONMENT DIVISION. INPUT-OUTPUT SECTION. FILE-CONTROL.
 SELECT F ASSIGN TO "LINES".
DATA DIVISION.
FILE SECTION.
FD F.
"""
d = Disk()
g('records with groups', """
01 R.
  05 ID-NR PIC 99.
  05 PART OCCURS 2.
    10 PN PIC X(3).
    10 PQ PIC 9.
  05 WHOLE.
    10 W1 PIC X.
    10 W2 PIC X.
WORKING-STORAGE SECTION.
01 SAVED.
  05 S1 PIC X(5).
  05 S2 PIC X(7).
""", """
    OPEN OUTPUT F. MOVE 7 TO ID-NR. MOVE "AB" TO PN(1). MOVE "CD" TO PN(2). MOVE 1 TO PQ(1). MOVE 2 TO PQ(2).
    MOVE "XY" TO WHOLE. WRITE R. MOVE R TO SAVED. WRITE R FROM SAVED. MOVE "08ZZZ9YYY8QR" TO R. WRITE R. CLOSE F.
    DISPLAY SAVED "|".
    OPEN INPUT F. READ F. DISPLAY ID-NR PN(2) PQ(1) W2. READ F. READ F INTO SAVED. DISPLAY S1 "/" S2. DISPLAY R "|". CLOSE F.""",
"07AB 1CD 2XY|\n07CD 1Y\n08ZZZ/9YYY8QR\n08ZZZ9YYY8QR|", head=F, disk=d)
ok = d.files.get(b'LINES', ('', b''))[1] == b'07AB 1CD 2XY\r07AB 1CD 2XY\r08ZZZ9YYY8QR\r'
fails += not ok; print('%-26s %s' % ('the file itself', 'ok' if ok else 'FAIL %r' % (d.files.get(b'LINES'),)))
for name, data, want in (('error: too long', '01 A PIC X(3).\n01 B REDEFINES A PIC X(4).', 'REDEFINES'),
                         ('error: 2 dimensions', '01 A.\n 05 B OCCURS 3.\n  10 C PIC 9 OCCURS 2.', '2 DIMENSIONS'),
                         ('error: no such name', '01 B REDEFINES ZZ PIC X(4).', 'REDEFINES')):
    out, c = run(W + data + '\nPROCEDURE DIVISION.\n    STOP RUN.')
    ok = want in out; fails += not ok; print('%-26s %s' % (name, 'ok' if ok else 'FAIL %r' % out))
print('FAILURES:', fails)
