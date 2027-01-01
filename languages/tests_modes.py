"""The editor's modes and names (docs/languages/EDITORS.md): AUTO, ZEROS, NUMBERS,
NAMES, LIST NAME, and DIR, RENUM, HELP, in each language with lines.
python3 tests_modes.py [c128] [LANG ...]"""
import os, sys
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D)
import sim
from sim import Disk, roms
ARGS = [a for a in sys.argv[1:] if a != 'c128']
C128 = 'c128' in sys.argv[1:]
if C128:
    import sim128
    Machine, KW, sys_address = sim128.machine(sim.C64), {}, sim128.sys_address
else:
    Machine, KW, sys_address = sim.C64, {'rom': roms()}, sim.sys_address
# the program; ext; a program in lines; a name, its line; the lines NAMES gives; comment
L = {
    'FORTRAN': ('fortran.r64', 'fortran128.prg', 'FOR', ['PROGRAM T', 'PRINT *, KUB(3)', 'GOTO 77', '77 CALL SHOW', 'END', 'SUBROUTINE SHOW', "PRINT *, 'S'", 'END',
                'INTEGER FUNCTION KUB(N)', 'KUB = N', 'END'], [('SHOW', 60), ('KUB', 90), ('T', 10)], [10, 60, 90]),
    'COBOL': ('cobol/cobol.r64', 'cobol/cobol128.prg', 'CBL', ['DATA DIVISION.', 'WORKING-STORAGE SECTION.', '01 REC.', '   05 ITEM-A PIC 9.', 'PROCEDURE DIVISION.', 'MAIN-P.',
              '    PERFORM SHOW-IT.', '    STOP RUN.', 'SHOW-IT.', '    DISPLAY "X".'], [('ITEM-A', 40), ('SHOW-IT', 90), ('REC', 30)], [20, 30, 40, 60, 90]),
    'CBASIC': ('cbasic/cbasic.r64', 'cbasic/cbasic128.prg', 'BAS', ['REM START', 'DIM A$(5)', 'DEF FNQ(X)=X+1', 'GOSUB 60', 'END', 'REM SHOW IT', 'PRINT 5', 'RETURN'],
               [('SHOW', 60), ('FNQ', 30)], [10, 20, 30, 60]),
    'MASM64': ('masm/masm.r64', 'masm/masm128.prg', 'ASM', ['BORDR = $D020', 'LDA #1', 'JSR SHOW', 'RTS', 'SHOW STA BORDR', 'RTS'], [('SHOW', 50), ('BORDR', 10)], [10, 50]),
    'SNOBOL': ('snobol/snobol.r64', 'snobol/snobol128.prg', 'SNO', [' N = 1', 'LOOP N = N + 1', ' LT(N,5) :S(LOOP)F(OUT)', 'OUT OUTPUT = N', 'END'], [('OUT', 40), ('LOOP', 20)], [20, 40, 50]),
    'PROLOG': ('prolog/prolog.r64', None, 'PL', ['PARENT(ANA, EVA).', 'PARENT(EVA, IDA).', 'OLD(X) :- PARENT(X, Y).'], [('OLD', 30), ('PARENT', 10)], [10, 30]),
}
fails = 0


def check(name, ok, info=''):
    global fails
    fails += not ok
    print('%-40s %s' % (name, 'ok' if ok else 'FAIL %r' % (info,)), flush=True)


for lang in ARGS or L:
    c64, c128, ext, src, finds, names = L[lang]
    prg = c128 if C128 else c64
    if not prg:
        continue
    prg = open(os.path.join(D, prg), 'rb').read()
    low = lang == 'PROLOG'

    def go(lines, files={}):
        d = Disk({k.encode(): ('U', v) for k, v in files.items()})
        c = Machine([x for x in lines] + ['BYE'], (), d, None, max_steps=200_000_000, **KW)
        end = (prg[0] | prg[1] << 8) + len(prg) - 2
        for i in range(end, 0xCC00):    # the memory as a C64 has it at power-on, not zeros: a flag never set shows
            c.mem[i] = 0xFF
        c.load_prg(prg)
        try:
            return c.run(sys_address(prg)), d
        except Exception as e:
            return 'STOPPED: %s' % e, d
    typed = ['%d %s' % (i * 10 + 10, s) for i, s in enumerate(src)]

    def out(t, cmd):                    # what came after the last time it was typed
        t = t[t.rindex(cmd) + len(cmd):].split('READY.')[0].strip('\n')
        return '\n'.join(x.lstrip('0') if x[:1] == '0' else x for x in t.split('\n'))
    t, d = go(typed + ['LIST'])
    check(lang + ' LIST', out(t, 'LIST').split('\n')[:2] == typed[:2], t[-300:])
    t, d = go(typed + ['NAMES'])
    got = [int(x.split()[0]) for x in out(t, 'NAMES').split('\n') if x[:1].isdigit()]
    check(lang + ' NAMES', got == names, (got, t[-300:]))
    for n, at in finds:
        t, d = go(typed + ['LIST ' + n])
        check('%s LIST %s' % (lang, n), out(t, 'LIST ' + n).startswith('%d ' % at), t[-200:])
    t, d = go(typed + ['LIST NONESUCH'])
    check(lang + ' no such name', 'NO SUCH NAME' in t, t[-200:])
    t, d = go(typed + ['ZEROS', 'LIST 10', 'ZEROS', 'LIST 20'])
    on, off = ('OFF', 'ON') if lang == 'COBOL' else ('ON', 'OFF')
    z = '\n00010 ' in t[t.index('ZEROS'):], '\n00020 ' in t[t.index('ZEROS'):]
    check(lang + ' ZEROS', z == ((False, True) if lang == 'COBOL' else (True, False)) and on in t and off in t, t[-300:])
    t, d = go(['0000010 ' + src[0], '00020 ' + src[1], '70000 X', '12345678 X', 'LIST'])
    check(lang + ' seven digits', t.count('?SYNTAX') == 2 and '\n10 ' in t.replace('\n00010 ', '\n10 ') and '\n20 ' in t.replace('\n00020 ', '\n20 '), t[-300:])
    t, d = go(typed + ['AUTO', src[0], 'AUTO', 'LIST'])
    check(lang + ' AUTO', '\n%s ' % (('%05d' if lang == 'COBOL' else '%d') % (len(src) * 10 + 10)) in t, t[-300:])
    if lang != 'CBASIC':
        t, d = go([x.replace('10 ', '15 ', 1) if i == 0 else x for i, x in enumerate(typed)] + ['NUMBERS', 'SAVE "N"', 'NEW', 'LOAD "N"', 'LIST 15', 'NUMBERS', 'SAVE "P"'])
        f = d.files.get(('N.' + ext).encode(), (0, b''))[1]
        want = b'000015 ' if lang == 'COBOL' else b'15 '
        check(lang + ' NUMBERS', f.startswith(want + src[0].encode()) and ('15 ' + src[0]) in out(t, 'LIST 15'), (f[:60], t[-300:]))
        p = d.files.get(('P.' + ext).encode(), (0, b''))[1]
        check(lang + ' NUMBERS off', p == '\r'.join(src).encode() + b'\r', p[:60])
    t, d = go([x.replace('10 ', '15 ', 1) if i == 0 else x for i, x in enumerate(typed)] + ['RENUM', 'LIST 10', 'DIR', 'HELP', 'HELP', 'DIR *', 'NAMES'], {'A.' + ext: b'X\r', 'B': b'X\r'})
    check(lang + ' RENUM', '10 ' + src[0] in t.replace('00010', '10'), t[:900])
    i = t.index('\nDIR\n')
    dirs = t[i:t.index('HELP', i)]
    check(lang + ' DIR', 'A.' + ext in dirs and '"B"' not in dirs and '"B"' in t[t.index('\nDIR *\n'):], t[i:i + 300])
    check(lang + ' HELP twice', t.count('DRIVE N') + t.count('drive n') >= 2 or t.count('EXIT') >= 2, t[-500:])
print('FAILURES:', fails)
sys.exit(fails > 0)
