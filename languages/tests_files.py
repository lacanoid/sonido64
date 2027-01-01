"""A program in several files in the editor (docs/languages/EDITORS.md): CTRL + G
to a name in another file and back, RUN and MAKE with a part in the editor.
On the C64's builds (fastsim's screen): python3 tests_files.py [LANG ...]"""
import os, sys
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D)
import fastsim, sim
from sim import Disk
if not fastsim.L:
    sys.exit('no C compiler: not tested')
fails = 0


def check(name, ok, info=''):
    global fails
    fails += not ok
    print('%-52s %s' % (name, 'ok' if ok else 'FAIL\n%s' % info), flush=True)


# prg, ext, main, part A, part B (B's last line calls nothing), a call in main of a
# name in B: its line there; a call in B of a name in A; what RUN prints
L = {
    'FORTRAN': ('fortran.r64', 'FOR', ['PROGRAM T', 'CALL SB', 'END', "INCLUDE 'PA'", "INCLUDE 'PB'"],
                ['SUBROUTINE SA', "PRINT *, 'IN A'", 'END'], ['SUBROUTINE SB', 'CALL SA', "PRINT *, 'IN B'", 'END'],
                (20, 'SB', 10), (20, 'SA', 10), 'IN B'),
    'COBOL': ('cobol/cobol.r64', 'CBL', ['PROCEDURE DIVISION.', 'MAIN-P.', '    PERFORM SB-P.', '    STOP RUN.', 'COPY PA.', 'COPY "PB".'],
              ['SA-P.', '    DISPLAY "IN A".'], ['SB-P.', '    PERFORM SA-P.', '    DISPLAY "IN B".'], (30, 'SB-P', 10), (20, 'SA-P', 10), 'IN B'),
    'MASM64': ('masm/masm.r64', 'ASM', ['CHROUT = $FFD2', ' JSR SB', ' RTS', ' .INCLUDE "PA"', ' .INCLUDE "PB"'],
               ['SA LDA #65', ' RTS'], ['SB JSR SA', ' JSR CHROUT', ' JSR CHROUT', ' JMP CHROUT'], (20, 'SB', 10), (10, 'SA', 10), 'AAA'),
}
CR, UP, DN, RT, HOME, CLR, GO = 13, 145, 17, 29, 19, 147, 7


class C64(fastsim.Fast):
    """with the cursor keys"""
    screen = True

    def scr(self, b):
        if b in (UP, DN, RT, HOME):
            self.row = 0 if b == HOME else max(0, self.row - 1) if b == UP else min(24, self.row + (b == DN))
            self.col = 0 if b == HOME else self.col + (b == RT)
            self.mem[0xD6], self.mem[0xD3] = self.row, self.col
        else:
            fastsim.Fast.scr(self, b)


def LNW(src, lang, n, name):
    """the column of NAME in line N as LIST shows it"""
    return (6 if lang == 'COBOL' else len('%d ' % n)) + src[n // 10 - 1].index(name) + 1


def run(lang, todo, files, steps=60_000_000):
    prg = open(os.path.join(D, L[lang][0]), 'rb').read()
    d = Disk({k.encode(): ('U', v.encode() if isinstance(v, str) else v) for k, v in files.items()})
    c = C64([x for x in todo if isinstance(x, str)], sum(([CR] + [1] * (x == 'LIST') * len(L[lang][2]) if isinstance(x, str) else     # (LIST asks for a key after each line)
                                                             list(x) for x in todo), []), d, None, max_steps=steps)
    end = (prg[0] | prg[1] << 8) + len(prg) - 2
    for i in range(end, 0xCC00):
        c.mem[i] = 0xFF
    c.mem[0xD9:0xF2] = b'\x80' * 25      # (LDTB1: each row one of its own)
    c.load_prg(prg)
    try:                                # (a word: typed with its RETURN; numbers: keys, one by one)
        t = c.run(sim.sys_address(prg))
    except Exception as e:
        return c, d, 'STOPPED: %s' % e
    return c, d, t


if __name__ == '__main__':
    for lang in sys.argv[1:] or L:
        prg, ext, main, a, b, c1, c2, says = L[lang]
        files = {n + '.' + ext: '\r'.join(x) + '\r' for n, x in (('MAIN', main), ('PA', a), ('PB', b))}
        def press(n, col, word=''):      # LIST, the cursor on its line N of MAIN, CTRL + G
            return [(UP,) * (len(main) + 2 - n // 10 + 1) + (RT,) * col + (GO,)]
        line, name, at = c1
        go = ['LOAD "MAIN"', 'LIST'] + press(line, LNW(main, lang, line, name))

        def top(c):                     # the row the cursor is in
            return c.text().split('\n')[c.row]

        def want(src, n, sp=''):
            s = src[n // 10 - 1]
            return ('%05d ' if lang == 'COBOL' else '%d ') % n + s
        c, d, t = run(lang, go, files)
        check(lang + ' to a name in another file', top(c) == want(b, at), c.text() + repr((c.halt, c.keys[:5], t[-200:])))
        c, d, t = run(lang, go + [(GO,)], files)
        check(lang + ' and back', top(c) == want(main, line), c.text() + repr((c.halt, c.keys[:5], t[-200:])))
        go2 = go + [(DN,) * (c2[0] // 10 - 1) + (RT,) * LNW(b, lang, *c2[:2]) + (GO,)]
        c, d, t = run(lang, go2, files)
        check(lang + ' from part to part', top(c) == want(a, c2[2]), c.text() + repr((c.halt, c.keys[:5], t[-200:])))
        c, d, t = run(lang, go2 + [(GO,)], files)
        check(lang + ' and back', top(c) == want(b, c2[0]), c.text() + repr((c.halt, c.keys[:5], t[-200:])))
        c, d, t = run(lang, go2 + [(DN,) * 12, 'RUN'], files)
        check(lang + ' RUN with a part here', says in t[t.rindex('RUN'):], c.text() + repr(t[-400:]))
        c, d, t = run(lang, go2 + [(DN,) * 12, 'MAKE "OUT"', 'LIST'], files)
        check(lang + ' MAKE with a part here', len(d.files.get(b'OUT', (0, b''))[1]) > 1000 - 980 * (lang == 'MASM64') and want(main, 10) in t[t.rindex('LIST'):], c.text() + repr(t[-400:]))
        # what can go wrong
        ed = ['LOAD "MAIN"', '200 X', '200', 'LIST'] + press(line, LNW(main, lang, line, name))        # (changed, and as it was)
        c, d, t = run(lang, ed + [(ord('Y'),)], files)
        check(lang + ' changed: saved first', 'SAVE IT FIRST' in t and 'SAVING "MAIN' in t and top(c) == want(b, at), c.text() + repr((c.halt, t[-200:])))
        c, d, t = run(lang, ed + [(ord('N'),), 'LIST'], files)
        check(lang + ' not wanted: it stays', 'SAVING' not in t and want(main, line) in t[t.rindex('LIST'):], c.text() + repr((c.halt, t[-200:])))
        f2 = {k: v.replace(name, 'QQ') if k[:2] == 'PB' else v for k, v in files.items()}
        c, d, t = run(lang, go, f2)
        check(lang + ' no such name: back again', t.count('LOADING...') == 4 and top(c) == want(main, line), c.text() + repr((c.halt, t[-300:])))
        f3 = {k: v for k, v in files.items() if k[:2] != 'PB'}
        c, d, t = run(lang, go + ['LIST'], f3)
        check(lang + ' a file is missing', '62' in t[t.rindex('<CLR>'):] and 'READY.' in t[t.rindex('<CLR>'):], c.text() + repr((c.halt, t[-300:])))
        c, d, t = run(lang, go2 + [(DN,) * 12, 'LOAD "PB"', 'LIST'] + [(1,)] + ['RUN'], files)
        check(lang + ' LOAD: a program of its own', t[t.rindex('RUN'):].count('LOADING') == 0 and 'IN B' not in t[t.rindex('RUN'):], c.text() + repr((c.halt, t[-300:])))
        num = {k: '\r'.join(('%06d ' % (i * 10 + 10) if lang == 'COBOL' else '%d ' % (i * 10 + 10)) + s for i, s in enumerate(v.split('\r')[:-1])) + '\r' for k, v in files.items()}
        c, d, t = run(lang, ['NUMBERS', 'LOAD "MAIN"', 'RUN'], num)
        check(lang + ' NUMBERS: the parts have them too', says in t[t.rindex('RUN'):], c.text() + repr((c.halt, t[-300:])))
    print('FAILURES:', fails)
    sys.exit(fails > 0)
