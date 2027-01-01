"""COPY (0.27): programs in several files. python3 tests_copy.py [c128]"""
import os, sys
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
import sim
from sim import Disk, roms, sys_address
C128 = 'c128' in sys.argv[1:]
PRG = os.path.join(D, 'cobol128.prg' if C128 else 'cobol.r64')
if C128:
    import sim128
    from sim128 import sys_address
    Machine, KW = sim128.machine(sim.C64), {}
else:
    Machine, KW = sim.C64, {'rom': roms()}
H = 'IDENTIFICATION DIVISION.\nPROGRAM-ID. T.\nDATA DIVISION.\nWORKING-STORAGE SECTION.\n'
fails = 0


def start(prg, lines, disk, keys=()):
    c = Machine(lines, keys, disk, None, max_steps=400_000_000, **KW)
    c.load_prg(prg)
    return c.run(sys_address(prg)), c


def go(files, lines, **kw):
    d = Disk({k.encode(): ('U', v.replace('\n', '\r').encode()) for k, v in files.items()})
    t, c = start(open(PRG, 'rb').read(), list(lines) + ['BYE'], d, **kw)
    return t, d, c


def check(name, ok, info=''):
    global fails
    fails += not ok
    print('%-52s %s' % (name, 'ok' if ok else 'FAIL %r' % (info,)), flush=True)


def runs(name, files, want, no=('?',), lines=('LOAD "MAIN"', 'RUN')):
    t, d, c = go(files, lines)
    out = t.split('\nRUN\n', 1)[-1]
    want = [want] if isinstance(want, str) else want
    check(name, all(w in out for w in want) and not any(n in out for n in no), out[-300:])
    return t, d


ITEMS = '* THE ITEMS\n01 A PIC 99 VALUE 7.\n\n01 B PIC X(3) VALUE "ABC".'        # (no RETURN at the end)
SHOW = 'SHOW-IT.\n    DISPLAY "[" A "][" B "]".\n    ADD 1 TO A.\n'
MAIN = H + 'COPY ITEMS.\n01 C PIC 99 VALUE 3.\nPROCEDURE DIVISION.\nMAIN-P.\n    PERFORM SHOW-IT. DISPLAY "C=" C.\n' \
    '    PERFORM SHOW-IT.\n    STOP RUN.\nCOPY SHOW. DISPLAY "SAME LINE".\n'
OUT = '[07][ABC]\nSAME LINE\nC=03\n[08][ABC]\nSAME LINE\n'
THREE = {'MAIN.CBL': MAIN, 'ITEMS.CBL': ITEMS, 'SHOW.CBL': SHOW}

t, d = runs('items and paragraphs', THREE, OUT, lines=['LOAD "MAIN"', 'RUN', 'RUN', 'LIST 50', 'MAKE "OUT"', 'RUN', 'SAVE "AGAIN"'])
check('RUN again, and after MAKE', t.count(OUT) == 3, t[-400:])
check('the text stays as it was', d.files[b'AGAIN.CBL'][1] == d.files[b'MAIN.CBL'][1], d.files[b'AGAIN.CBL'][1][-80:])
made = d.files[b'OUT'][1]
t, c = start(made, [], Disk({}))
check('made: runs without the files', OUT in t and '?' not in t, t)
runs('its name in quotes, without .CBL on the disk', {'MAIN.CBL': MAIN.replace('ITEMS.', '"ITEMS".').replace('COPY SHOW.', "COPY 'SHOW'."), 'ITEMS': ITEMS, 'SHOW': SHOW}, OUT)
P = 'PROCEDURE DIVISION.\n'
runs('inside a record', {'MAIN.CBL': H + '01 R.\n    05 P PIC X VALUE "P".\n    COPY FIELDS.\n    05 Q PIC X VALUE "Q".\n' + P + '    DISPLAY R.\n    STOP RUN.\n',
                         'FIELDS.CBL': '    05 X PIC 99 VALUE 12.\n    05 Y PIC XX VALUE "YY".\n'}, 'P12YYQ')
runs('a comment and a text with COPY in them', {'MAIN.CBL': H + '01 X PIC 9.\n* COPY NOTHING.\n' + P + '    DISPLAY "COPY THAT." . *> COPY NOR THIS.\n    STOP RUN.\n'}, 'COPY THAT.')
runs('an empty part', {'MAIN.CBL': H + '01 X PIC 9 VALUE 4.\n' + P + 'COPY EMPTY.\n    DISPLAY X.\n    STOP RUN.\n', 'EMPTY.CBL': '\n'}, '4')
runs('inside a statement', {'MAIN.CBL': H + '01 X PIC 9 VALUE 4.\n' + P + '    IF X = 4 COPY INNER. ELSE DISPLAY "NO" END-IF.\n    STOP RUN.\n',
                            'INNER.CBL': '       DISPLAY "YES"\n'}, 'YES', no=('?', 'NO\n'))
long = ''.join('    ADD 1 TO N. *> %s\n' % ('-' * 50) for i in range(260))             # 17 KB: more than there is room for
t, d = runs('a part longer than the memory for text', {'MAIN.CBL': H + '01 N PIC 999.\n' + P + 'COPY LONG.\n    DISPLAY N.\n    STOP RUN.\n', 'LONG.CBL': long}, '260',
            no=('ERROR IN 80', 'SYNTAX'), lines=['LOAD "MAIN"', 'RUN', 'MAKE "OUT"', 'RUN'])
check('... MAKE: no room, the text still there', '?OUT OF MEMORY' in t and t.rstrip().count('260') >= 2 and b'OUT' not in d.files, t[-300:])
runs('many parts', dict({'MAIN.CBL': H + '01 N PIC 999.\n' + P + ''.join('COPY P%d.\n' % i for i in range(12)) + '    DISPLAY N.\n    STOP RUN.\n'},
                        **{'P%d.CBL' % i: '    ADD %d TO N.\n' % i for i in range(12)}), '066')
E1 = H + '01 X PIC 99.\n01 T PIC 9 OCCURS 3.\n' + P + '    MOVE 9 TO X.\n'
OOPS = '*\n*\n    DISPLAY T(X).\n'
runs('an error while it runs: the part\'s line', {'MAIN.CBL': E1 + '    COPY OOPS.\n    STOP RUN.\n', 'OOPS.CBL': OOPS}, '?SUBSCRIPT ERROR IN 30 OF OOPS.CBL', no=())
runs('... behind a part: the main file\'s', {'MAIN.CBL': E1 + '    COPY FINE.\n    DISPLAY T(X).\n    STOP RUN.\n', 'FINE.CBL': '    DISPLAY "FINE".\n'},
     ['FINE', '?SUBSCRIPT ERROR IN 100\n'], no=(' OF ',))
runs('an error in a part\'s items', {'MAIN.CBL': H + 'COPY ITEMS.\n' + P + '    STOP RUN.\n', 'ITEMS.CBL': '01 A PIC 9.\n01 B FLURB 9.\n'}, 'ERROR IN 20 OF ITEMS.CBL', no=())
runs('one in another', {'MAIN.CBL': H + '01 X PIC 9.\n' + P + 'COPY OUTER.\n', 'OUTER.CBL': 'COPY SHOW.\n', 'SHOW.CBL': SHOW}, '?COPY IN A COPY ERROR IN 10 OF OUTER.CBL', no=())
t, d = runs('not there; then another program', dict(THREE, **{'NONE.CBL': H + 'COPY NOWHERE.\n'}), ['?FILE NOT FOUND ERROR IN 50\n', OUT], no=(' OF ',),
            lines=['LOAD "NONE"', 'RUN', 'LOAD "MAIN"', 'RUN'])
runs('no period behind the name', {'MAIN.CBL': H + 'COPY ITEMS\n01 C PIC 9.\n' + P, 'ITEMS.CBL': ITEMS}, '?SYNTAX ERROR IN 60', no=())
t, d = runs('DRIVE changed: the part from the source\'s drive', THREE, OUT, lines=['LOAD "MAIN"', 'DRIVE 9', 'RUN'])
print('FAILURES:', fails)
sys.exit(fails > 0)
