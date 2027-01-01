"""INCLUDE (0.29): programs in several files. python3 tests_include.py [c128]
[small | big [PARTS]] (the long programs apart, to run side by side)"""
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
SMALL, BIG = 'big' not in sys.argv[1:], 'small' not in sys.argv[1:]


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
    if not (BIG if name[0].isdigit() else SMALL):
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
if 'make' in sys.argv[1:]:              # the example's ready program, for the disk
    out, d, c = go(FAIR, ['LOAD "FAIR"', 'MAKE "FAIR"', 'BYE'])
    assert b'FAIR' in d.files, out
    open(HERE + '/disk/fortran/fair.prg', 'wb').write(d.files[b'FAIR'][1])
    sys.exit()
SQ = "INTEGER FUNCTION SQ(N)\nSQ = N*N\nEND"
STARS = "SUBROUTINE STARS(N)\nDO I = 1, N\nPRINT *, '*',\nEND DO\nPRINT *\nEND"
MAIN = "PROGRAM BIG\nPRINT *, SQ(7)\nCALL STARS(3)\nEND\nINCLUDE 'SQ'\nINCLUDE 'STARS'"
ALL = {'BIG.FOR': MAIN, 'SQ.FOR': SQ, 'STARS.FOR': STARS}
LR = ['LOAD "BIG"', 'RUN']
check('the example FAIR', FAIR, ['LOAD "FAIR"', 'RUN'], '53 LINES', ['ERROR'])
check('two parts', ALL, LR, [' 49\n***'], ['ERROR'])
check('twice; the source whole', ALL, LR + ['RUN', 'LIST'], [' 49\n***', "60 INCLUDE 'STARS'"], ['ERROR', 'N*N'])
check('no main file name (typed in)', ALL, ['10 PRINT *, SQ(5)', '20 END', "30 INCLUDE 'SQ'", 'RUN'], ' 25', ['ERROR'])
check('lines counted', ALL, LR, '15 LINES')
d = check('MAKE keeps its name', ALL, ['LOAD "BIG"', 'MAKE "OUT"'], 'READY', ['ERROR'])
ok = not d or b'OUT' in d.files and len(d.files) == 4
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
check('a part in a part', dict(ALL, **{'SQ.FOR': "INCLUDE 'STARS'"}), LR, E % ('INCLUDE IN A PART', '10 OF SQ.FOR'))
check('no name', {}, ['10 INCLUDE', '20 END', 'RUN'], E % ('SYNTAX', '10'))
check('a variable called INCLUDE', {}, ['10 INCLUDE = 5', '20 PRINT *, INCLUDE', '30 END', 'RUN'], ' 5')
check('in an IF: no', ALL, ["10 IF (1 .EQ. 1) INCLUDE 'SQ'", '20 END', 'RUN'], E % ('SYNTAX', '10'))
check('a part that is not ended', {'A.FOR': "PRINT *, 1\nEND\nINCLUDE 'P'", 'P.FOR': "SUBROUTINE Q\nDO I = 1, 3\nEND"},
      ['LOAD "A"', 'RUN'], E % ('BLOCK', '30 OF P.FOR'))


# big: more text in all than the editor holds, by one-page parts
def unit(k, n):
    return "SUBROUTINE S%d(N)\n" % k + "\n".join("C %02d %s" % (i, 'X' * 60) for i in range(n)) + "\nN = N + %d\nEND" % k


def big(k, n):
    f = {'P%d.FOR' % i: unit(i, n) for i in range(1, k + 1)}
    f['A.FOR'] = "N = 0\n" + "\n".join("CALL S%d(N)" % i for i in range(1, k + 1)) + "\nPRINT *, N\nEND\n" \
        + "\n".join("INCLUDE 'P%d'" % i for i in range(1, k + 1))
    return f, sum(map(len, f.values()))


for k, n in ((3, 20), (6, 40), (7, 80)) if not C128 else ((6, 40), (3, 100)):
    if sys.argv[-1].isdigit() and k != int(sys.argv[-1]):
        continue
    f, size = big(k, n)
    check('%d parts of %d lines, %d characters' % (k, n, size), f, ['LOAD "A"', 'RUN', 'RUN'], ' %d\n' % (k * (k + 1) // 2), ['ERROR'])
f, size = big(1, 120 if not C128 else 500)
check('a part too big', f, ['LOAD "A"', 'RUN', 'LIST 10'], [E % ('OUT OF MEMORY', '50\n'), '10 N = 0'])
if not C128:
    R = {'A.FOR': "REAL X\nX = HALF(3.0)\nPRINT *, X\nEND\nINCLUDE 'H'", 'H.FOR': "REAL FUNCTION HALF(A)\nREAL A\nHALF = A / 2\nEND"}
    check('a REAL function in a part', R, ['LOAD "A"', 'RUN'], ' 1.5', ['ERROR'])
    R['A.FOR'] = "K = HALF(8.0)\nPRINT *, K\nEND\nINCLUDE 'H'"
    check('REAL only in the part', R, ['LOAD "A"', 'RUN'], ' 4', ['ERROR'])
print('FAILURES:', fails)
sys.exit(fails > 0)
