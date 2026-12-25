#!/usr/bin/env python3
"""The languages' files for the disk.

    python3 make_disks.py [--pkl DIR]

disk/: what goes on the disk from here, for the
   repo's `make languages` (build/languages.d81, the Makefile): the
   manuals in PETSCII (disk/fortran.md, cobol.md, apl.md, SEQ) and per
   language the examples' sources (FORTH's: disk/forth/*.fth from
   forth/examples; ALJABR64's: disk/aljabr/*.alj) (USR: disk/fortran/guess.for ...) and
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

def benchmarks():
    """disk/benchmarks/: the benchmarks' sources (benchmarks/*.for .cbl .apl)
    as the languages load them (the BASIC ones are tokenized by make)"""
    sym = dict(zip('⍺⋄⍝⌊∊⍕∇⍉⍳∘⍞⎕|¯○⌽≠⍴⌈~↓÷⍵×↑⍬', range(0xC1, 0xDB)))   # (apl/atest.py's)
    sym.update({'∧': 0xB0, '∨': 0xB2, '≤': 0xB6, '≥': 0xA5, '⍋': 0xB8, '⍒': 0xAC, '{': 0xBF,
                '}': 0xAA, '⍎': 0xB1, '←': 0x5F, '\\': 0x5C})
    enc = lambda l: ''.join(chr(sym[ch]) if ch in sym else ch for ch in l)
    d = os.path.join(DISK, 'benchmarks')
    os.makedirs(d, exist_ok=True)
    for f in sorted(glob.glob(os.path.join(D, 'benchmarks', '*.*'))):
        ext = f.rsplit('.', 1)[1]
        if ext not in ('for', 'cbl', 'apl', 'fth'):
            continue
        lines = open(f, encoding='utf-8').read().strip('\n').split('\n')
        text = ''.join((enc(l) if ext == 'apl' else l) + '\r' for l in lines)
        open(os.path.join(d, os.path.basename(f)), 'wb').write(text.encode('latin-1'))

def forth():
    """disk/forth/: FORTH's demos (forth/examples/*.fth), PETSCII lines
    (upper case ASCII is PETSCII; \\ is the pound key, FORTH's \\); CAVE's in
    disk/forth64/ (too big for FORTH128: not on the C128 disk)"""
    for d in ('forth', 'forth64'):
        os.makedirs(os.path.join(DISK, d), exist_ok=True)
    for f in sorted(glob.glob(os.path.join(D, 'forth', 'examples', '*.fth'))):
        lines = open(f, encoding='ascii').read().strip('\n').split('\n')
        n = os.path.basename(f)
        d = os.path.join(DISK, 'forth64' if n.startswith('cave') else 'forth')
        open(os.path.join(d, n), 'wb').write(''.join(l + '\r' for l in lines).encode('ascii'))

def aljabr():
    """disk/aljabr/: ALJABR64's demos (aljabr/examples/*.alj) and its
    library's text (lib.alj, built into ALJABR.R64), lines to type at the >
    prompt or USE, in the lowercase character set (asc2pet), CR line ends"""
    d = os.path.join(DISK, 'aljabr')
    os.makedirs(d, exist_ok=True)
    for f in sorted(glob.glob(os.path.join(D, 'aljabr', 'examples', '*.alj'))) + [os.path.join(D, 'aljabr', 'lib.alj')]:
        text = open(f, encoding='ascii').read().strip('\n') + '\n'
        open(os.path.join(d, os.path.basename(f)), 'wb').write(asc2pet.convert(text))

def people():
    """disk/cobol/people.dat and people.dbf: POLYSORT's and EDITDAT's input,
    the same 150 made-up records (tools/dbf.py's people(): a score, a name,
    a city, a year; a fixed seed), as a line file and as a dBase III file"""
    import datetime
    sys.path.insert(0, os.path.join(R, 'tools'))
    import dbf
    fields, recs = dbf.people()
    d = os.path.join(DISK, 'cobol')
    os.makedirs(d, exist_ok=True)
    text = ''.join(dbf.dat_line(r) + '\r' for r in recs)
    open(os.path.join(d, 'people.dat'), 'wb').write(text.encode('latin-1'))
    open(os.path.join(d, 'people.dbf'), 'wb').write(dbf.write(fields, recs, datetime.date(2026, 12, 19)))

os.makedirs(DISK, exist_ok=True)
benchmarks()
for tag, app, manual, pkl, ext in LANGS:
    conv = aplpet if tag == 'APL' else asc2pet.convert
    man = conv(open(os.path.join(D, manual), encoding='utf-8').read())
    open(os.path.join(DISK, tag.lower() + '.md'), 'wb').write(man)
    if PKL:
        refresh(tag, pkl, ext)
people()
forth()
aljabr()
print('disk/: the manuals, sources and made programs')
