#!/usr/bin/env python3
"""langbench.py [c128] [LANGUAGE[:test,test] ...]: the languages' benchmarks (languages/benchmarks/,
clay/benchmarks/), run in VICE, a PAL C64 (c128: a C128
in its own mode, 40 columns); prints docs/languages/LANGUAGES.md's table.

At most 5 emulators at once, each with its own disk (docs/VICE.md). BASIC V2
alone needs about 3 minutes; all of it 5. FILL of APL is slow to load."""
import os, re, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
VICE = os.environ.get('VICE_BIN', '/Applications/vice-x86-64-sdl2-3.10/bin/x64sc')
TESTS = 'loop sieve mult fill order text'.split()
L = 'key LOAD "%s"\\r;wait 5;key RUN\\r'
# the program, how a test is started, seconds for each test (0: not there)
LANGS = {
    'MASM64': ('languages/masm/masm.r64', L, (8, 8, 8, 8, 8, 8)),
    'CLAY64': ('build/hello.prg', 'key LOAD "C%s",8\\r;wait 4;key RUN\\r', (4, 4, 4, 4, 4, 4)),
    'FORTRAN': ('languages/fortran.r64', L, (8, 6, 7, 8, 7, 8)),
    'COBOL': ('languages/cobol/cobol.r64', L, (45, 10, 15, 18, 30, 13)),
    'APL': ('languages/apl/apl.r64', 'key )LOAD %s\\r;wait 6;key B 0\\r', (41, 10, 8, 22, 13, 18)),
    'FORTH': ('languages/forth/forth.r64', 'key INCLUDE %s\\r', (8, 7, 8, 8, 8, 8)),
    'CBASIC': ('languages/cbasic/cbasic.r64', L, (9, 7, 8, 9, 9, 9)),
    'SNOBOL': ('languages/snobol/snobol.r64', L, (30, 25, 40, 0, 50, 8)),
    'BASIC V2': ('build/hello.prg', 'key LOAD "%s",8\\r;wait 4;key RUN\\r', (46, 9, 18, 45, 48, 20)),
}

# C128 mode (BASIC 7's figures: measured by hand)
LANGS128 = {
    'FORTRAN128': ('languages/fortran128.prg', L, (8, 6, 7, 8, 7, 8)),
    'COBOL128': ('languages/cobol/cobol128.prg', L, (48, 11, 16, 20, 33, 14)),
    'APL128': ('languages/apl/apl128.prg', LANGS['APL'][1], (44, 10, 8, 23, 14, 19)),
    'CBASIC128': ('languages/cbasic/cbasic128.prg', L, (9, 7, 8, 9, 9, 9)),
    'FORTH128': ('languages/forth/forth128.prg', LANGS['FORTH'][1], (8, 7, 8, 8, 8, 8)),
    'SNOBOL128': ('languages/snobol/snobol128.prg', L, (32, 26, 42, 0, 52, 9)),
}


def clay(d):
    """CLAY64's programs, for BASIC's RUN"""
    cfg = d + '/clay.cfg'
    open(cfg, 'w').write('MEMORY{H:file=%O,start=$07FF,size=$8000;B:file="",start=$C000,size=$800;}'
                         'SEGMENTS{HEAD:load=H,type=ro;CODE:load=H,type=ro;RODATA:load=H,type=ro,optional=yes;BSS:load=B,type=bss,optional=yes;}')
    for t in TESTS:
        o = d + '/c' + t
        subprocess.run([sys.executable, R + '/tools/clay.py', '%s/clay/benchmarks/%s.clay' % (R, t), o + '.i'], check=True)
        open(o + '.s', 'w').write('CHROUT = $FFD2\nLINPRT = $BDCD\n        .segment "HEAD"\n        .word $0801, nx, 10\n        .byte $9E, "2061", 0\nnx:     .word 0\n' + open(o + '.i').read())
        subprocess.run(['ca65', '-o', o + '.o', o + '.s'], check=True)
        subprocess.run(['ld65', '-C', cfg, '-o', o + '.prg', o + '.o'], check=True)


def disk(d):
    """all of them on one image (c1541: names without spaces, so from d itself)"""
    a = ['c1541', '-format', 'bench,be', 'd81', 'bench.d81']
    for n in sorted(os.listdir(R + '/languages/disk/benchmarks')):
        shutil.copy(R + '/languages/disk/benchmarks/' + n, d + '/' + n)
        a += ['-write', n, n + ',u']
    for t in TESTS:
        shutil.copy('%s/build/bench_%s.prg' % (R, t), '%s/%s.prg' % (d, t))
        a += ['-write', t + '.prg', t, '-write', 'c%s.prg' % t, 'c' + t]
    shutil.copy(R + '/build/c64.sym', d + '/c64.sym')     # (MASM64's names)
    a += ['-write', 'c64.sym', 'c64.sym']
    subprocess.run(a, cwd=d, check=True, stdout=subprocess.DEVNULL)
    return d + '/bench.d81'


def run(job):
    """some tests of a language in one emulator -> {test: jiffies}"""
    lang, tests, d, img = job
    prg, how, secs = (LANGS | LANGS128)[lang]
    c128 = lang in LANGS128
    own = '%s/%s_%s.d81' % (d, lang.replace(' ', ''), tests[0])
    open(own, 'wb').write(open(img, 'rb').read())
    s = ['wait 12' if c128 else 'wait 7']
    if lang in ('BASIC V2', 'CLAY64'):
        s.append('key NEW\\r;wait 1')
    for t in tests:
        s += [how % t.upper(), 'wait %d' % secs[TESTS.index(t)], 'screen', 'png %s.%s.png' % (own, t)]
    q = subprocess.run([sys.executable, '-u', R + '/tools/vicetest.py', os.path.join(os.path.dirname(VICE), 'x128') if c128 else VICE, os.path.join(R, prg), '-',
                        'pal,nowait,rom,' + ('-40col,' if c128 else '') + '-warp,-drive8type,0,-trapdevice8,-busdevice8,-8,' + own, ';'.join(s)],
                       stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=400)
    out = {}
    for m in re.finditer(r'(LOOP|SIEVE|MULT|FILL|ORDER|TEXT)\s+(\d+)[^\n]*?\bIN\s+(\d+)[\sQ]+J', re.sub(r'\n(?=\s*IN |JIFF)', ' ', q.stdout), re.I):
        out[m[1].lower()] = (int(m[2]), int(m[3]))
    return lang, out, q.stdout[-600:] + q.stderr[-600:] if set(tests) - set(out) else ''


def main(want):
    LANGS = globals()['LANGS']
    if want[:1] == ['c128']:
        want, LANGS = want[1:], LANGS128
    only = {w.upper().split(':')[0]: w.lower().split(':')[1].split(',') if ':' in w else TESTS for w in want or LANGS}
    want = list(only)
    d = tempfile.mkdtemp(prefix='langbench')
    clay(d)
    img = disk(d)
    jobs = []
    for l in want:                          # (the long ones first, in pieces of about a minute)
        some, sec = [], 0
        for t, s in zip(TESTS, LANGS[l][2]):
            if not s or t not in only[l]:
                continue
            if some and sec + s > 60:
                jobs.append((sec, l, some))
                some, sec = [], 0
            some, sec = some + [t], sec + s + 5
        jobs.append((sec, l, some))
    got = {l: {} for l in want}
    with ThreadPoolExecutor(5) as pool:
        for l, o, bad in pool.map(run, [(l, t, d, img) for _, l, t in sorted(jobs, reverse=True)]):
            got[l].update(o)
            if bad:
                print('--', l, 'not all there:', bad)
    answers = dict(loop=10000, sieve=53, mult=2361, fill=1000, order=100, text=300)
    for l in want:
        for t, (a, _) in got[l].items():
            if a != answers[t]:
                print('--', l, t, 'WRONG:', a)
    print('| %s | ' % ('C128 mode' if LANGS is LANGS128 else 'C64') + ' | '.join(want) + ' |')
    print('| --- |' + ' ---: |' * len(want))
    for t in TESTS:
        print('| %s | ' % t.upper() + ' | '.join(str(got[l][t][1]) if t in got[l] else '-' for l in want) + ' |')
    print('(pictures in %s)' % d)


if __name__ == '__main__':
    main(sys.argv[1:])
