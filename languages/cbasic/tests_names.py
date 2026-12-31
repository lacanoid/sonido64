#!/usr/bin/env python3
"""CBASIC's NAMES and LIST NAME (names.asm, a part: ../parts.py) in the
simulator, as tests.py. The part written over is left to VICE."""
import sys, tests
SRC = '''10 REM DRAW THE SCREEN
20 DIM NAME$(20), B(N),SC(5)
30 A=1:REM NOT THIS ONE
40 REM ** FI A,B
50   REM *** SOUND, LOUD ***
60 DEF FNA(X)=X*2:DIM Q(4)
70 PRINT "A:DIM Z(3)":DIM R$(3)
80 REM
90 DEF FN B(X)=X
100 PRINT A:DATA DIM W(3)
110 REMTIGHT
120 END
'''
ALL = [10, 20, 50, 60, 70, 90, 110]
for before, cmd, want in [([], 'NAMES', ALL), ([], 'NAMES S', [10, 20, 50]), ([], 'NAMES SOUND, L', [50]), ([], 'NAMES N', [20]),
        ([], 'NAMES A', [60]), ([], 'NAMES FNA', [60]), ([], 'NAMES B', [20, 90]), ([], 'NAMES Z', []), ([], 'NAMES X', []),
        ([], 'NAMES Q', [60]), ([], 'NAMES NAME$', [20]), ([], '  NAMES  TIGHT', [110]), (['HELP', 'RUN'], 'NAMES R$', [70]),
        (['NAMES', 'HELP'], 'NAMES', ALL), ([], 'LIST TIGHT', [110, 120]), ([], 'LIST FNA', [60, 70, 80, 90, 100, 110, 120]),
        ([], 'LIST NOWHERE', 'NO SUCH NAME'), ([], 'LIST', list(range(10, 130, 10))), ([], 'LIST 20', [20]),
        ([], 'LIST 100-', [100, 110, 120]), ([], 'LIST -20', [10, 20]), (['NEW'], 'NAMES', []), (['NEW'], 'LIST A', 'NO SUCH NAME')]:
    t, c = tests.editor(['LOAD "X"'] + before + [cmd, 'DRIVE'], {b'X.BAS': ('S', SRC.replace('\n', '\r').encode())}, steps=20_000_000)
    t = t.rsplit(cmd + '\n', 1)[-1].split('READY.')[0]
    got = [int(l.split()[0]) for l in t.split('\n') if l[:1].isdigit()]
    tests.check(' '.join(before + [cmd]), want in t if isinstance(want, str) else got == want, t)
print('%d failed' % tests.fails)
sys.exit(tests.fails > 0)
