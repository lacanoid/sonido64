#!/usr/bin/env python3
"""clitest.py - the command line's parser tested in VICE: lines typed in CLI
or imon, what each answers compared with what it should.

    clitest.py X64SC cli|imon|c|cli128 SHELL.prg [PART/PARTS] [--show] [--noreu]

c: CLI, and every program of C: with an option, with a space before it and
without: the two answers must be the same.
cli128: CLI128 in x128, 40 columns, a shorter list.
PART/PARTS (1/2) runs a part of the lines, so two can run side by side.
--show prints every answer; else only the wrong ones and the count.

The programs on the test disk are one small BASIC program, ECHO, under
several names: it prints the command buffer as the program gets it, a ! at
the arguments (COUNT), and the switches (ARG_MASK). So a line's test is
exact: "ECHO/F A" must give <ECHO! /F A>.
"""
import os, re, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ECHO = '''10 a=peek(11):print "<";:i=0
20 c=peek(512+i):if i=a then print "!";
30 if c then print chr$(c);:i=i+1:goto 20
40 print ">";:for i=268 to 271:print mid$(str$(peek(i)),2);",";:next
'''
def batch(*lines):                    # NAME.BAT: numbered lines, not tokenized
    out, addr = b'\x01\x08', 0x0801
    for n, t in enumerate(lines, 1):
        b = t.encode('ascii') + b'\0'
        addr += 4 + len(b)
        out += bytes([addr & 255, addr >> 8, n * 10, 0]) + b
    return out + b'\0\0'

# A line, then what its answer has in it ("!TEXT": must not have it). The
# answer is the screen from the line to the next prompt, the breaks at
# column 40 taken out
BOTH = [
    ('ECHO', '<ECHO!>'),
    ('ECHO A B', '<ECHO! A B>'),
    ('ECHO  A  B', '<ECHO!  A  B>'),            # the arguments as typed
    ('ECHO /F', '<ECHO! /F>'),
    ('ECHO/F', '<ECHO! /F>'),                    # an option without a space
    ('ECHO/F/D X', '<ECHO! /F/D X>'),
    ('ECHO A/B', '<ECHO! A/B>'),                 # not an option: an argument
    ('ECHO //DIR/:X', '<ECHO! //DIR/:X>'),
    ('ECHO "A B" C', '<ECHO! "A B" C>'),
    ('"ECHO" A', '<ECHO! A>'),
    ('"MY PROG" A', '<MY PROG! A>'),
    ('"MY PROG"/F', '<MY PROG! /F>'),
    ('"A/B" C', '<A/B! C>'),
    ('"X" Y', '<X! Y>'),                         # a program named as a command
    ('XY Z', '<XY! Z>'),
    ('"T" Y', '<T! Y>'),
    ('   ECHO A', '<ECHO! A>'),
    ('8> ECHO A', '<ECHO! A>'),                  # over an old prompt
    ('8>ECHO A', '<ECHO! A>'),
    ('  8> ECHO A', '<ECHO! A>'),
    ('/NOPE/X', 'FILE NOT FOUND'),               # a path stays whole
    ('NOPE', 'FILE NOT FOUND'),
    ('ABCDEFGHIJKLMNOPQR', '?NAME TOO LONG'),
    ('#', '?DRIVE 8-30'), ('#7', '?DRIVE 8-30'), ('#31', '?DRIVE 8-30'),
    ('#100', '?DRIVE 8-30'), ('#264', '?DRIVE 8-30'), ('#40', '?DRIVE 8-30'),
    ('#65544', '?DRIVE 8-30'), ('#08', '!?'),
    ('# 8', '!?'),
    ('@', '00, OK'), ('@I', '00, OK'), ('@ I', '00, OK'),
    ('@NONSENSE', '3'),
    ('$', 'BLOCKS FREE'),
    ('?', '$'),
]
IMON = [('ECHO /?', '<ECHO! /?>'), ('ECHO/?', '<ECHO! /?>')]
CLI = [
    ('ECHO /F', '>64,0,0,0'), ('ECHO/F/D X', '>80,0,0,0'), ('ECHO/D9', '>16,0,0,0'),
    ('ECHO "/F"', '>0,0,0,0'), ('ECHO //F/:X', '>0,0,0,0'),
    ('8:ECHO A', 'ECHO! A>'), ('*:ECHO/F A', 'ECHO! /F A>'), ('8:"MY PROG" A', 'MY PROG! A>'),
    ('9:ECHO A', 'DEVICE NOT PRESENT'),
    ('^ECHO A', '<ECHO! A>'), ('^ ECHO A', '<ECHO! A>'), ('^"MY PROG"/F', '<MY PROG! /F>'),
    ('RUN ECHO A', '<ECHO! A>'), ('RUN ECHO/F A', '<ECHO! /F A>'), ('RUN "MY PROG" A', '<MY PROG! A>'),
    ('RUN DIR A', '<DIR! A>'),                   # the program, not the command
    ('DIR E*', '"ECHO"'), ('DIR E*', '!"NOTE"'), ('DIR "E*"', '"ECHO"'), ('$E*', '"ECHO"'),
    ('$ E*', '"ECHO"'), ('LIST NOTE', '"NOTE"'), ('$:NOTE', '"NOTE"'),
    ('T NOTE', 'A LINE OF TEXT'), ('TYPE NOTE', 'A LINE OF TEXT'), ('TYPE "NOTE"', 'A LINE OF TEXT'),
    ('T "MY NOTE"', 'ANOTHER ONE'), ('T', '?FILE NAME'), ('T NOPE', '62'), ('TX A', '<TX! A>'),
    ('RENAME NOTE NOTE2', '00, OK'), ('RENAME NOTE2 "TWO WORDS"', '00, OK'),
    ('RENAME "TWO WORDS" NOTE', '00, OK'), ('REN NOTE NOTE3', '00, OK'), ('REN NOTE3 NOTE', '00, OK'),
    ('DELETE "MY JUNK"', '01'), ('DELETE NOPE', 'FILES SCRATCHED,00'),
    ('C', '?WHICH ONE'), ('STATUS', '00, OK'),
    ('RENAME Q:NOTE NOTE2', '00, OK'), ('RENAME Q:NOTE2 Q:NOTE', '00, OK'),   # NAME:, no assigns here
    ('RENAME Q:NOTE 9:NOTE', '?FILE NAME'), ('RENAME "Q:NOTE" "TWO WORDS"', '00, OK'), ('REN "Q:TWO WORDS" NOTE', '00, OK'),
    ('DELETE Q:', '?FILE NAME'), ('DELETE Q:NOPE', 'FILES SCRATCHED,00'), ('@S:Q:NOPE', 'FILES SCRATCHED,00'), ('MAKEDIR Q:', '?FILE NAME'),
    ('ENDSHELL', 'NOT LOADED'),
    ('ECHO ?', 'NO TEMPLATE'), ('ECHO "?"', '<ECHO! "?">'), ('ECHO ? A', '<ECHO! ? A>'), ('NOPE ?', '62'),
    ('!', '62'),                                 # the one before, again
    ('ECHO 1 ; ECHO 2 ; ECHO/F', '<ECHO! 1>'), ('ECHO "A ; B" ; ECHO 2', '<ECHO! "A ; B">'),
    ('ECHO A;B', '<ECHO! A;B>'), ('NOPE ; ECHO 2', '-- NOT RUN: ECHO 2'), ('#99 ; ECHO 2', '-- NOT RUN: ECHO 2'),
    (';', '!<'), ('ECHO 1 ;', '<ECHO! 1>'),
    ('ECHO 1 ; ' + 'A' * 50, '?'),
    ('. ONE A "B C"', '<ECHO! "B C" A ONE>'), ('.ONE A B', '<ECHO! B A ONE>'),
    ('EXECUTE ONE A B', '<ECHO! B A ONE>'), ('EXEC ONE A B', '<ECHO! B A ONE>'),
    ('ONE A B', '<ECHO! B A ONE>'), ('. TWO', '<ECHO! LAST>'), ('.', '?FILE NAME'), ('EXECUTE', '?FILE NAME'),
    ('. NOPE', '?'), ('. BAD', '!<ECHO'), ('. ONE ' + 'A' * 50, '?'),
    ('?', 'EXECUTE'), ('?', 'RENAME'),
    ('ECHO /?', 'THE PAGE OF ECHO'), ('ECHO/?', 'THE PAGE OF ECHO'), ('8:ECHO/?', 'THE PAGE OF ECHO'),
    ('HELP ECHO', 'THE PAGE OF ECHO'),
    ('DIR/B', 'MY PROG'), ('DIR/B', '$0801 C64'), ('DIR /B', '$0801 C64'), ('DIR N* /B', '!ECHO'), ('$/B', '$0801 C64'),
]
# Every program in C:, with an option after a space and without: the same
CPROGS = [(p + ' ' + o, p + o) for p, o in (
    ('ALIAS', '/Z'), ('ASSIGN', '/Z'), ('BOOT', '/D9'), ('CEDIT', '/Z'), ('CLIP', '/Z'), ('DUP', '/Z'),
    ('INFO', '/K'), ('INFO', '/D'), ('MOUNT', '/A'), ('PATCH64', '/L'), ('PIP', '/Z'), ('SCREEN', '/Z'), ('UPDATEDB', '/D9'))]
# In C128 mode (HELP's page is typed there; no batch files, no REU)
CLI128 = [x for x in BOTH if x[0] not in ('NOPE', '#7', '#31', '#100', '#40', '@I', '8>ECHO A', '  8> ECHO A', 'ECHO A B')] + [
    ('ECHO/F/D X', '>80,0,0,0'), ('ECHO "/F"', '>0,0,0,0'), ('8:ECHO A', 'ECHO! A>'), ('*:ECHO/F A', 'ECHO! /F A>'),
    ('^"MY PROG"/F', '<MY PROG! /F>'), ('RUN DIR A', '<DIR! A>'), ('DIR "E*"', '"ECHO"'), ('T "MY NOTE"', 'ANOTHER ONE'),
    ('RENAME NOTE "TWO WORDS"', '00, OK'), ('DELETE "MY JUNK"', '01'), ('C', '?WHICH ONE'), ('ECHO ?', 'NO TEMPLATE'),
    ('!', 'NO TEMPLATE'), ('ECHO/?', 'THE PAGE OF ECHO'), ('HELP ECHO', 'THE PAGE OF ECHO'), ('MORE ECHO.MD', 'THE PAGE OF ECHO')]
PROGS = sorted({b.split('/')[0] for _, b in CPROGS})
FILES = ['ECHO', 'MY PROG', 'A/B', 'X', 'XY', 'T', 'DIR', 'TX']
# after "ONE A B ; ..." a whole chain's last answer: looked for on the screen
CHAIN = {'ECHO 1 ; ECHO 2 ; ECHO/F': ['<ECHO! 2>', '<ECHO! /F>64'], 'ECHO "A ; B" ; ECHO 2': ['<ECHO! 2>'],
         'ECHO A;B': [], '. TWO': ['<ECHO! FIRST>'],}

def main():
    a = [x for x in sys.argv[1:] if x[:2] != '--']; reu = '-reu,-reusize,512,' if '--noreu' not in sys.argv else '+reu,'; show = '--show' in sys.argv
    x64, kind, prg = a[:3]
    part, parts = (int(n) for n in (a[3] if len(a) > 3 else '1/1').split('/'))
    bin_ = os.path.dirname(x64)
    cases = [(x, '') for pair in CPROGS for x in pair] if kind == 'c' else CLI128 if kind == 'cli128' else BOTH + (CLI if kind == 'cli' else IMON)
    n = len(cases); cases = cases[n * (part - 1) // parts: n * part // parts]     # (c: an even number of pairs a part)
    if kind == 'c': m = n // 2; cases = [(x, '') for pair in CPROGS[m * (part - 1) // parts: m * part // parts] for x in pair]
    with tempfile.TemporaryDirectory() as d:
        p = lambda f: os.path.join(d, f)
        c128 = kind == 'cli128'
        open(p('echo.bas'), 'w').write(ECHO.replace('peek(11)', 'peek(13)').replace('268 to 271', '3054 to 3057') if c128 else ECHO)
        subprocess.run([bin_ + '/petcat'] + (['-w70', '-l', '1c01'] if c128 else ['-w2']) + [ '-o', p('echo.prg'), '--', p('echo.bas')], check=True)
        open(p('none.prg'), 'wb').write(b'\x01\x08\x07\x08\x0a\x00\x8f\0\0\0')
        open(p('note'), 'wb').write(b'A LINE OF TEXT\r'); open(p('note2'), 'wb').write(b'ANOTHER ONE\r')
        open(p('one'), 'wb').write(batch('ECHO %2 %1 %0'))
        open(p('two'), 'wb').write(batch('; A NOTE', 'ECHO FIRST', '- NOPE', 'ECHO LAST'))
        open(p('bad'), 'wb').write(batch('NOPE', 'ECHO NEVER'))
        w = ['-write', prg, 'shell', '-write', prg, {'imon': 'imon', 'cli128': 'cli128'}.get(kind, 'cli')]
        for f in FILES: w += ['-write', p('echo.prg'), f.lower()]
        w += ['-write', p('note'), 'note,s', '-write', p('note2'), 'my note,s', '-write', p('note'), 'my junk,s']
        if kind != 'imon':
            open(p('page'), 'wb').write(b'THE PAGE OF ECHO\r')
            w += ['-write', p('page'), 'echo.md,s']
            for f in PROGS if kind == 'c' else ['PIP']: w += ['-write', os.path.join(os.path.dirname(prg) if kind == 'c' else 'build', f.lower() + '.prg'), f.lower()]
        for f in ('one', 'two', 'bad'): w += ['-write', p(f), f + '.bat']
        c = [bin_ + '/c1541']
        subprocess.run(c + ['-format', 'test,01', 'd81', p('t.d81')], check=True, stdout=subprocess.DEVNULL)
        for i in range(0, len(w), 3):       # (one each: c1541 says which it refuses)
            o = subprocess.run(c + [p('t.d81')] + w[i:i + 3], capture_output=True, text=True)
            if 'write failed' in o.stdout + o.stderr or o.returncode: sys.exit(f'{w[i + 2]}: {o.stdout}{o.stderr}')
        def key(t):
            t += '\r'
            return ''.join('key %s;wait 0.12;' % ''.join('\\x%02x' % ord(c) for c in t[i:i + 8]) for i in range(0, len(t), 8))
        s = 'wait 3;' + key('LOAD"SHELL",8') + 'idle;' + key('RUN') + 'wait 1;idle;screen;'
        for line, _ in cases:
            if line == 'CEDIT /Z': s += key('CEDIT') + 'wait 0.3;idle;'   # (it stays: on both times)
            s += key('\x93' + line) + 'wait 0.3;idle;screen;'
            if kind != 'imon' and re.search(r'/\?$|^HELP|^MORE', line): s += 'key Q;wait 0.3;idle;'     # (the page waits)
            if kind == 'c' and re.match('PIP|DUP|CEDIT', line): s += key('') + 'wait 0.3;idle;'
        if c128: s = 'wait 5;idle;' + s; x64 = bin_ + '/x128'
        env = dict(os.environ, VICETEST_MAX='600')
        r = subprocess.run([sys.executable, HERE + '/vicetest.py', x64, p('none.prg'), '-',
            'pal,-warp,rom,nowait,' + ('-40col,' if c128 else reu) + '+drive8truedrive,-trapdevice8,-drive8type,1581,-8,' + p('t.d81'), s], capture_output=True, text=True, errors='replace', env=env)
    out = r.stdout.replace('\0', '')
    lines = out.split('\n')
    # each screen: 25 rows between two others; cut by the count
    rows = [l for l in lines if 'NOT IDLE' not in l]
    return check(cases, rows, out, r, show, kind)

def check(cases, rows, out, r, show, kind):
    screens = split_screens(rows)
    if len(screens) != len(cases) + 1:
        print(out[-1500:], r.stderr[-500:]); sys.exit(f'{len(screens)} screens for {len(cases)} lines')
    bad = 0
    for (line, want), scr in zip(cases, screens[1:]):
        text = ''.join(l.ljust(40) if len(l) < 40 else l for l in scr)
        text = re.sub(r' {3,}', '\n', text)
        body = text
        if kind == 'c':                 # (its line aside; the drives' lights and times too)
            body = '\n'.join(l for l in scr[1:] if l.strip())
            if ' /' in line: first = body
            want = first
        wants = [want] + CHAIN.get(line, [])
        ok = all((w[1:] not in body) if w[0] == '!' else (w in body) for w in wants)
        bad += not ok
        if show or not ok:
            print(('ok   ' if ok else 'BAD  ') + line, '' if ok else f'   wanted {wants}')
            print('\n'.join('       ' + l for l in text.strip().split('\n')[:14]))
    print(f'{len(cases) - bad} of {len(cases)} right' + ('' if not bad else f', {bad} WRONG'))
    sys.exit(bool(bad))

def split_screens(rows):
    return [rows[i:i + 25] for i in range(0, len(rows) - len(rows) % 25, 25)]

if __name__ == '__main__': main()
