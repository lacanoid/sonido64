#!/usr/bin/env python3
"""The languages' files and disks.

    python3 make_disks.py [--pkl DIR] [--build DIR]

1. disk/: what goes on the disks from here, for these .d64s and for the
   repo's `make languages` (build/languages.d81, the Makefile): the
   manuals in PETSCII (disk/fortran.md, cobol.md, apl.md, SEQ) and per
   language the examples' sources (USR: disk/fortran/guess.for ...) and
   the made programs (PRG: disk/fortran/guess.prg ...). With --pkl, the
   sources and programs are taken fresh from run_examples.py's pickles
   (disk.pkl, cdisk.pkl, adisk.pkl in DIR; apl/sky.prg); without, the
   ones in disk/ stay.
2. One .d64 per language (run64-fortran.d64, cobol/run64-cobol.d64,
   apl/run64-apl.d64): the boot program first (RUN64, was BOOT64) (LOAD"*",8,1 and RUN start Bench),
   the app, READ.R64, a -APPS of its own (the app opens its sources, READ
   the manual), the manual, the examples, then BIN (IMON, AMON, CHOOSE,
   INFO) and SYSTEM (MB64U, AMON.APP), from run64's build (../build:
   run `make` first). No C128 boot block on these (the .d81 has it).
"""
import pickle, os, sys, subprocess, glob
import d64, asc2pet
D = os.path.dirname(os.path.abspath(__file__))
R = os.path.dirname(D)
args = sys.argv[1:]
opt = lambda k, d=None: args[args.index(k) + 1] if k in args else d
PKL, BUILD = opt('--pkl'), opt('--build', os.path.join(R, 'build'))
DISK = os.path.join(D, 'disk')
sep = lambda name: (name.encode(), 'D', b'')

NAMES = dict(zip('⍺⋄⍝⌊∊⍕∇⍉⍳∘⍞⎕¯○⌽≠⍴⌈↓÷⍵×⍬∧∨≤≥⍋⍒⍎',
    'ALPHA DIAMOND LAMP FLOOR EPSILON FORMAT DEL TRANSPOSE IOTA JOT QUOTE-QUAD QUAD HIGH-MINUS CIRCLE '
    'ROTATE NOT-EQUAL RHO CEILING DOWN DIVIDE OMEGA TIMES ZILDE AND OR LESS-EQUAL GREATER-EQUAL '
    'GRADE-UP GRADE-DOWN EXECUTE'.split()))
NAMES.update({'⌿': 'SLASH-BAR', '⍀': 'BACKSLASH-BAR', '⊂': 'ENCLOSE', '⊃': 'DISCLOSE', '¨': 'EACH', '⍣': 'POWER', '{': 'LBRACE', '}': 'RBRACE', '|': 'STILE', '~': 'TILDE', '\\': 'BACKSLASH', '£': 'POUND'})
def aplpet(text):
    out = bytearray()
    for line in text.split('\n'):
        for ch in line:
            if ch == '←': out.append(0x5F)
            elif ch == '↑': out.append(0x5E)
            elif ch in NAMES: out += asc2pet.convert('[' + NAMES[ch].lower() + ']')
            else: out += asc2pet.convert(ch)
        out.append(13)
    return bytes(out[:-1])

# tag, app file, its manual, its pickle, the sources' extension
LANGS = [('FORTRAN', 'fortran.r64', 'manual.md', 'disk.pkl', '.FOR'),
         ('COBOL', 'cobol/cobol.r64', 'cobol/manual.md', 'cdisk.pkl', '.CBL'),
         ('APL', 'apl/apl.r64', 'apl/manual.md', 'adisk.pkl', '.APL')]

def refresh(tag, pkl, ext):
    """disk/LANG/ from run_examples.py's pickle."""
    files = pickle.load(open(os.path.join(PKL, pkl), 'rb'))
    d = os.path.join(DISK, tag.lower())
    os.makedirs(d, exist_ok=True)
    for f in glob.glob(os.path.join(d, '*')):
        os.remove(f)
    for n, (t, c) in files.items():
        n = n.decode().lower()
        if t == 'U' and n.endswith(ext.lower()):
            open(os.path.join(d, n), 'wb').write(c)
        elif t == 'P' and (tag != 'COBOL' or n in ('guess', 'shop', 'stars')):
            open(os.path.join(d, n + '.prg'), 'wb').write(c)
    if tag == 'APL' and os.path.exists(os.path.join(D, 'apl', 'sky.prg')):
        open(os.path.join(d, 'sky.prg'), 'wb').write(open(os.path.join(D, 'apl', 'sky.prg'), 'rb').read())

def lang_files(tag):
    d = os.path.join(DISK, tag.lower())
    srcs, progs = [], []
    for f in sorted(os.listdir(d)):
        c = open(os.path.join(d, f), 'rb').read()
        if f.endswith('.prg'):
            progs.append((f[:-4].upper().encode(), 'P', c))
        else:
            srcs.append((f.upper().encode(), 'U', c))
    return srcs, progs

def bld(name):
    p = os.path.join(BUILD, name)
    if not os.path.exists(p):
        sys.exit('%s: missing (run make in the repo first)' % p)
    return open(p, 'rb').read()

def apps_prg(app, tmp):
    """A -APPS for one language: the app (its .R64's REMX lines), READ."""
    txt, prg = os.path.join(tmp, 'apps.txt'), os.path.join(tmp, 'apps.prg')
    subprocess.check_call([sys.executable, os.path.join(R, 'tools', 'apps.py'), txt, os.path.join(D, app),
                           os.path.join(R, 'data', 'apps', 'read.r64.txt') + ':' + os.path.join(BUILD, 'read.prg'),
                           os.path.join(R, 'data', 'amon', 'amon.app.txt')])
    subprocess.check_call([sys.executable, os.path.join(R, 'tools', 'lines.py'), txt, prg])
    return open(prg, 'rb').read()

def write(path, files, name, did):
    img = d64.make(files, diskname=name, diskid=did)
    assert d64.read(img) == files, 'readback'
    open(path, 'wb').write(img)
    print('%s: %d files, %d blocks used, %d free' % (os.path.relpath(path, D), len(files), d64.blocks(files), 664 - d64.blocks(files)))

os.makedirs(DISK, exist_ok=True)
tmp = os.path.join(BUILD, 'lang')
os.makedirs(tmp, exist_ok=True)
for tag, app, manual, pkl, ext in LANGS:
    conv = aplpet if tag == 'APL' else asc2pet.convert
    man = conv(open(os.path.join(D, manual), encoding='utf-8').read())
    open(os.path.join(DISK, tag.lower() + '.md'), 'wb').write(man)
    if PKL:
        refresh(tag, pkl, ext)
    srcs, progs = lang_files(tag)
    boot = 'run64' if os.path.exists(os.path.join(BUILD, 'run64.prg')) else 'boot64'   # (renamed RUN64)
    files = [(boot.upper().encode(), 'P', bld(boot + '.prg')),
             ((tag + '.R64').encode(), 'P', open(os.path.join(D, app), 'rb').read()),
             (b'READ.R64', 'P', bld('read.prg')), (b'-APPS', 'P', apps_prg(app, tmp)),
             (b'MANUAL.MD', 'S', man), sep('----%s----' % tag)] + srcs
    if progs:
        files += [sep('----PROGRAMS----')] + progs
    files += [sep('----BIN----'), (b'IMON', 'P', bld('imon.prg')), (b'AMON', 'P', bld('amon.prg')),
              (b'CHOOSE', 'P', bld('choose.prg')), (b'INFO', 'P', bld('info.prg')),
              sep('----SYSTEM----'), (b'MB64U', 'P', bld('mb64u.prg')), (b'AMON.APP', 'P', bld('amon.app.prg')),
              sep('--------')]
    out = {'FORTRAN': 'run64-fortran.d64', 'COBOL': 'cobol/run64-cobol.d64', 'APL': 'apl/run64-apl.d64'}[tag]
    write(os.path.join(D, out), files, ('RUN64 ' + tag).encode(), tag[:2].encode())
