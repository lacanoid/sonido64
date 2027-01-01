"""COBOL's relative files and FILE STATUS (0.26)"""
import sys
from ctest import run
from sim import Disk
fails = 0
# (0.26) relative files
REL = """IDENTIFICATION DIVISION.
PROGRAM-ID. R.
ENVIRONMENT DIVISION. INPUT-OUTPUT SECTION. FILE-CONTROL.
 SELECT F ASSIGN TO "STOCK" ORGANIZATION IS RELATIVE
  ACCESS MODE IS %s RELATIVE KEY IS K FILE STATUS IS ST.
DATA DIVISION.
FILE SECTION.
FD F. 01 R.
 05 NAME PIC X(8). 05 QTY PIC S999. 05 BIG PIC 9(12)V99.
WORKING-STORAGE SECTION.
01 K PIC 9(5). 01 ST PIC XX. 01 E PIC 9 VALUE 0. 01 L PIC X(30).
PROCEDURE DIVISION.
"""
def rel(name, access, proc, expect, disk):
    global fails
    import re                                       # (a line has 80 characters at most)
    proc = re.sub(r'(\.) |(\S) (?=(NOT )?(INVALID|AT END) |END-|DISPLAY )', lambda m: m[0][:-1] + '\n ', proc)
    out, c = run(REL % access + proc, disk=disk, max_steps=60_000_000)
    ok = out.strip('\n').replace(' \n', '\n').strip() == expect
    fails += not ok
    print('%-26s %s' % ('relative: ' + name, 'ok' if ok else 'FAIL'))
    if not ok: print('  expected %r\n  got      %r' % (expect, out))
d = Disk()
rel('open what is not there', 'RANDOM', ' OPEN I-O F. DISPLAY ST. MOVE 1 TO K. READ F INVALID KEY DISPLAY "NO" END-READ. STOP RUN.', '35\nNO', d)
rel('written one by one', 'SEQUENTIAL', """ OPEN OUTPUT F. DISPLAY ST.
 PERFORM VARYING QTY FROM 1 BY 1 UNTIL QTY > 5
  MOVE "ITEM" TO NAME COMPUTE BIG = QTY * 1000000000.5
  WRITE R DISPLAY K " " ST END-PERFORM. CLOSE F. STOP RUN.""", '00\n' + '\n'.join('%05d 00' % i for i in range(1, 6)), d)
rel('by number', 'RANDOM', """ OPEN I-O F.
 MOVE 3 TO K. READ F. DISPLAY NAME QTY " " BIG " " ST.
 MOVE 2 TO K. DELETE F RECORD INVALID KEY DISPLAY "BAD" NOT INVALID KEY DISPLAY "GONE " ST END-DELETE.
 DELETE F INVALID DISPLAY "TWICE " ST END-DELETE.
 READ F INVALID KEY DISPLAY "NONE " ST NOT INVALID KEY DISPLAY "BAD" END-READ.
 REWRITE R INVALID KEY DISPLAY "NO REWRITE " ST END-REWRITE.
 MOVE 4 TO K. WRITE R INVALID KEY DISPLAY "THERE " ST END-WRITE.
 MOVE "FOUR" TO NAME. MOVE -44 TO QTY. MOVE 0.25 TO BIG. REWRITE R. DISPLAY ST.
 MOVE 3341 TO K. WRITE R FROM "FAR     -99" INVALID KEY DISPLAY "BAD" NOT INVALID KEY DISPLAY "NEW " ST END-WRITE.
 MOVE 0 TO K. READ F INVALID KEY DISPLAY "ZERO " ST END-READ.
 MOVE 3341 TO K. READ F INTO L. DISPLAY L "|". DISPLAY NAME QTY. CLOSE F. STOP RUN.""",
 'ITEM    003 00300000000150 00\nGONE 00\nTWICE 23\nNONE 23\nNO REWRITE 23\nTHERE 22\n00\nNEW 00\nZERO 23\nFAR     -99                   |\nFAR     -099', d)
rel('next, start', 'DYNAMIC', """ OPEN I-O F.
 PERFORM UNTIL E = 1 READ F NEXT RECORD AT END MOVE 1 TO E NOT AT END DISPLAY K " " NAME QTY END-READ END-PERFORM. DISPLAY ST.
 MOVE 2 TO K. START F KEY IS = K INVALID KEY DISPLAY "NOT 2" END-START.
 START F KEY >= K. READ F NEXT. DISPLAY K. MOVE 4 TO K. START F KEY IS > K. READ F NEXT. DISPLAY K.
 MOVE 4 TO K. START F. READ F NEXT. DISPLAY K. MOVE 3341 TO K. START F KEY IS GREATER THAN K INVALID KEY DISPLAY "LAST " ST END-START.
 CLOSE F. STOP RUN.""", '00001 ITEM    001\n00003 ITEM    003\n00004 FOUR    -044\n00005 ITEM    005\n03341 FAR     -099\n10\nNOT 2\n00003\n00005\n00004\nLAST 23', d)
rel('one after the other', 'SEQUENTIAL', """ OPEN I-O F.
 READ F. READ F. ADD 100 TO QTY. REWRITE R. DISPLAY K " " ST. READ F. DELETE F. CLOSE F.
 OPEN INPUT F. PERFORM UNTIL E = 1 READ F AT END MOVE 1 TO E NOT AT END DISPLAY K " " QTY END-READ END-PERFORM. CLOSE F. STOP RUN.""",
 '00003 00\n00001 001\n00003 103\n00005 005\n03341 -099', d)
# (0.27) a file's lines longer than 80, and than the 88 bytes read at once; FILE STATUS of a .DBF
def one(name, expect, src, disk):
    global fails
    out, c = run(src, disk=disk, max_steps=60_000_000)
    ok = '\n'.join(l.rstrip() for l in out.strip().split('\n')) == expect
    fails += not ok
    print('%-26s %s' % (name, 'ok' if ok else 'FAIL'))
    if not ok: print('  expected %r\n  got      %r' % (expect, out))
FILE = """IDENTIFICATION DIVISION.
PROGRAM-ID. L.
ENVIRONMENT DIVISION. INPUT-OUTPUT SECTION. FILE-CONTROL.
 SELECT F ASSIGN TO "%s" FILE STATUS IS ST.
DATA DIVISION.
FILE SECTION.
FD F. 01 R. 05 N PIC 99. 05 T PIC X(74).
WORKING-STORAGE SECTION.
01 ST PIC XX VALUE "??". 01 E PIC 9 VALUE 0.
PROCEDURE DIVISION.
"""
text = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ' * 12
lines = ['%02d %s' % (i, text[:n]) for i, n in enumerate((20, 77, 84, 85, 86, 97, 173, 174, 260, 5), 1)]
one('long lines read', '\n'.join(('%02d  AB %s' % (i, l[59:62])).rstrip() for i, l in enumerate(lines, 1)),
    FILE % 'LONG' + """ OPEN INPUT F.
 PERFORM UNTIL E = 1
  READ F AT END MOVE 1 TO E
   NOT AT END DISPLAY N " " T(1:3) " " T(58:3)
  END-READ
 END-PERFORM.
 CLOSE F. STOP RUN.""", Disk({b'LONG': ('S', ('\r'.join(lines) + '\r').encode())}))
one('no such .DBF', '35', FILE % 'NONE.DBF' + ' OPEN INPUT F. DISPLAY ST. STOP RUN.', Disk())
one('a new .DBF', '00', FILE % 'NEW.DBF' + ' OPEN OUTPUT F. DISPLAY ST. CLOSE F. STOP RUN.', Disk())
one('I-O of a .DBF', '?SYNTAX ERROR IN 110', FILE % 'NEW.DBF' + ' OPEN I-O F. DISPLAY ST. STOP RUN.', Disk())
print('FAILURES:', fails)
