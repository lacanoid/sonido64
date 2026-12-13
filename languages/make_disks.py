#!/usr/bin/env python3
"""The languages' files for the disk.

    python3 make_disks.py [--pkl DIR]

disk/: what goes on the disk from here, for the
   repo's `make languages` (build/languages.d81, the Makefile): the
   manuals in PETSCII (disk/fortran.md, cobol.md, apl.md, SEQ) and per
   language the examples' sources (USR: disk/fortran/guess.for ...) and
   the made programs (PRG: disk/fortran/guess.prg ...). With --pkl, the
   sources and programs are taken fresh from run_examples.py's pickles
   (disk.pkl, cdisk.pkl, adisk.pkl in DIR; apl/sky.prg); without, the
   ones in disk/ stay.
(No .d64 per language any more: the user, 2026-12-13: "remove building
.d64 files for individual languages from the distribution".)
"""
import pickle, os, sys, glob
import asc2pet
D = os.path.dirname(os.path.abspath(__file__))
R = os.path.dirname(D)
args = sys.argv[1:]
opt = lambda k, d=None: args[args.index(k) + 1] if k in args else d
PKL, BUILD = opt('--pkl'), opt('--build', os.path.join(R, 'build'))
DISK = os.path.join(D, 'disk')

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

os.makedirs(DISK, exist_ok=True)
for tag, app, manual, pkl, ext in LANGS:
    conv = aplpet if tag == 'APL' else asc2pet.convert
    man = conv(open(os.path.join(D, manual), encoding='utf-8').read())
    open(os.path.join(DISK, tag.lower() + '.md'), 'wb').write(man)
    if PKL:
        refresh(tag, pkl, ext)
print('disk/: the manuals, sources and made programs')
