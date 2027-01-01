#!/usr/bin/env python3
"""The languages' files for the disk.

    python3 make_disks.py [--pkl DIR]

disk/: what goes on the disk from here, for the
   repo's `make languages` (build/lang1.d81, lang2.d81, the Makefile): the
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
    as the languages load them (.bas: CBASIC's; make tokenizes the same for BASIC)"""
    sym = dict(zip('⍺⋄⍝⌊∊⍕∇⍉⍳∘⍞⎕|¯○⌽≠⍴⌈~↓÷⍵×↑⍬', range(0xC1, 0xDB)))   # (apl/atest.py's)
    sym.update({'∧': 0xB0, '∨': 0xB2, '≤': 0xB6, '≥': 0xA5, '⍋': 0xB8, '⍒': 0xAC, '{': 0xBF,
                '}': 0xAA, '⍎': 0xB1, '←': 0x5F, '\\': 0x5C})
    enc = lambda l: ''.join(chr(sym[ch]) if ch in sym else ch for ch in l)
    d = os.path.join(DISK, 'benchmarks')
    os.makedirs(d, exist_ok=True)
    for f in sorted(glob.glob(os.path.join(D, 'benchmarks', '*.*'))):
        ext = f.rsplit('.', 1)[1]
        if ext not in ('for', 'cbl', 'apl', 'fth', 'bas', 'sno', 'asm'):
            continue
        lines = open(f, encoding='utf-8').read().strip('\n').split('\n')
        text = ''.join((enc(l) if ext == 'apl' else l.upper() if ext == 'bas' else l) + '\r' for l in lines)
        open(os.path.join(d, os.path.basename(f)), 'wb').write(text.encode('latin-1'))

def lines_of(lang, ext):
    """disk/LANG/: its examples (LANG/examples/*.EXT), PETSCII lines; disk/LANG.md its manual"""
    os.makedirs(os.path.join(DISK, lang), exist_ok=True)
    for f in sorted(glob.glob(os.path.join(D, lang, 'examples', '*.' + ext))):
        lines = open(f, encoding='ascii').read().strip('\n').split('\n')
        open(os.path.join(DISK, lang, os.path.basename(f)), 'wb').write(''.join(l + '\r' for l in lines).encode('ascii'))
    man = asc2pet.convert(open(os.path.join(D, lang, 'manual.md'), encoding='utf-8').read())
    open(os.path.join(DISK, lang + '.md'), 'wb').write(man)

def prolog():
    """disk/prolog/ and disk/prolog.md: small and capital letters, and \\ and | as the C64 has them"""
    pet = lambda t: b''.join({'\\': b'\x5C', '|': b'\xDD'}.get(c) or asc2pet.convert(c) for c in t)
    os.makedirs(os.path.join(DISK, 'prolog'), exist_ok=True)
    for f in sorted(glob.glob(os.path.join(D, 'prolog', 'examples', '*.pl'))):
        open(os.path.join(DISK, 'prolog', os.path.basename(f)), 'wb').write(pet(open(f, encoding='ascii').read()))
    open(os.path.join(DISK, 'prolog.md'), 'wb').write(pet(open(os.path.join(D, 'prolog', 'manual.md'), encoding='ascii').read()))

OWN = {     # made programs with a title and an icon of their own
    'logo': ('?LOGO', ['%#5..[ ]/^U[   ]^I/.[   ]./^J[   ]^K']),
    'lander': ('?LANDER', ['%#1..^N^M/._N[  ]_H/.^N#8^X^X#1^M']),
}


def parts():
    """disk/fortran/: a program in several files (INCLUDE; examples/parts/*.for), its
    made program by tests_include.py make"""
    for f in sorted(glob.glob(os.path.join(D, 'examples', 'parts', '*.for'))):
        lines = open(f, encoding='ascii').read().strip('\n').split('\n')
        open(os.path.join(DISK, 'fortran', os.path.basename(f)), 'wb').write(''.join(l + '\r' for l in lines).encode('ascii'))


def made():
    """the made programs' titles, icons and letters as the compilers write them now"""
    import build as fbuild
    for d in ('fortran', 'cobol', 'apl', 'forth64'):
        for f in glob.glob(os.path.join(DISK, d, '*.prg')):
            title = '?MADE WITH RUN64 ' + {'forth64': 'FORTH'}.get(d, d.upper())
            t, i = OWN.get(os.path.basename(f)[:-4], (title, fbuild.made_icon(title)))
            old = open(f, 'rb').read()
            new = fbuild.rehead(old, t, i)
            assert any(p.encode() in new for p in i), f      # (room for its icon)
            if new != old:
                open(f, 'wb').write(new)


def forth():
    """disk/forth/: FORTH's demos (forth/examples/*.fth), PETSCII lines
    (upper case ASCII is PETSCII; \\ is the pound key, FORTH's \\); CAVE's and LANDER's in
    disk/forth64/ (too big for FORTH128: not on the C128 disk)"""
    for d in ('forth', 'forth64'):
        os.makedirs(os.path.join(DISK, d), exist_ok=True)
    for f in sorted(glob.glob(os.path.join(D, 'forth', 'examples', '*.fth'))):
        lines = open(f, encoding='ascii').read().strip('\n').split('\n')
        n = os.path.basename(f)
        d = os.path.join(DISK, 'forth64' if n.startswith(('cave', 'lander', 'logo')) else 'forth')
        open(os.path.join(d, n), 'wb').write(''.join(l + '\r' for l in lines).encode('ascii'))
    f = open(os.path.join(D, 'forth', 'examples', 'demos.lgo'), encoding='ascii').read().strip('\n')
    open(os.path.join(DISK, 'forth64', 'demos.lgo'), 'wb').write((f + '\n').replace('\n', '\r').encode('ascii'))     # (LOGO's)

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

def xbase():
    """disk/xbase/: XBASE's programs (xbase/examples/*.xb64, text) and their
    tables, made-up people and records; disk/xbase.md its manual"""
    import datetime
    sys.path.insert(0, os.path.join(R, 'tools'))
    import dbf
    d = os.path.join(DISK, 'xbase')
    os.makedirs(d, exist_ok=True)
    for f in sorted(glob.glob(os.path.join(D, 'xbase', 'examples', '*.xb64'))):
        open(os.path.join(d, os.path.basename(f)), 'wb').write(asc2pet.convert(open(f, encoding='ascii').read()))
    day = datetime.date(2026, 12, 26)
    sys.path.insert(0, os.path.join(D, 'xbase'))
    from tables import TABLES
    for n, (fields, recs) in TABLES.items():
        open(os.path.join(d, n + '.dbf'), 'wb').write(dbf.write(fields, recs, day))
    friends = [l.split(',') for l in """Ana Koval,Kranj,555-0142,19710403
Marko Pec,Kranj,555-0177,19680921
Eva Lipar,Ljubljana,555-0110,19850112
Tine Hrast,Bled,555-0163,19901230
Maja Zupan,Piran,555-0125,19790704
Oto Bregar,Celje,555-0191,19550518
Lea Vidmar,Ljubljana,555-0138,20010909
Jure Kos,Bohinj,555-0106,19930222
Nina Rozman,Kranj,555-0154,19640416
Filip Golob,Ptuj,555-0119,20060730""".split('\n')]
    open(os.path.join(d, 'friends.dbf'), 'wb').write(dbf.write(
        [('NAME', 'C', 16, 0), ('CITY', 'C', 10, 0), ('PHONE', 'C', 9, 0), ('BORN', 'D', 8, 0)], friends, day))
    records = [[a, t, int(y), int(r), float(p)] for a, t, y, r, p in (l.split(',') for l in """The Paper Kites,Windy Hill,1958,45,3.5
The Paper Kites,String,1961,33,12
Dora Lang,Night Tram,1964,45,4
Dora Lang,Two Sugars,1966,45,4.5
The Low Tide,Harbour,1967,33,15
The Low Tide,Salt,1969,33,14.5
Orbit Six,Countdown,1972,33,11
Orbit Six,Splashdown,1974,33,9.9
Brass Garden,Marching Bees,1975,33,8
Nine Lamps,Corridor,1979,45,6
Nine Lamps,Neon Rain,1981,45,5.5
Data Beat,Hello Disk,1983,45,7
Data Beat,Load Error,1984,45,7.5
Data Beat,Sixty-Four,1986,33,19.9
The Modems,Carrier,1989,33,10
The Modems,No Answer,1992,33,12.5""".split('\n'))]
    open(os.path.join(d, 'records.dbf'), 'wb').write(dbf.write(
        [('ARTIST', 'C', 16, 0), ('TITLE', 'C', 14, 0), ('YEAR', 'N', 4, 0), ('RPM', 'N', 2, 0), ('PRICE', 'N', 5, 2)], records, day))
    open(os.path.join(DISK, 'xbase.md'), 'wb').write(asc2pet.convert(open(os.path.join(D, 'xbase', 'manual.md'), encoding='utf-8').read()))

def cbasic():
    """disk/cbasic.md, CBASIC's manual (its programs: make, cbas_%.prg)"""
    open(os.path.join(DISK, 'cbasic.md'), 'wb').write(asc2pet.convert(open(os.path.join(D, 'cbasic', 'manual.md'), encoding='utf-8').read()))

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
lines_of('masm', 'asm')
# MASM128's: the same, and examples128/ where the C128 needs its own
os.makedirs(os.path.join(DISK, 'masm128'), exist_ok=True)
for f in sorted(glob.glob(os.path.join(D, 'masm', 'examples', '*.asm'))):
    own = f.replace(os.sep + 'examples' + os.sep, os.sep + 'examples128' + os.sep)
    lines = open(own if os.path.exists(own) else f, encoding='ascii').read().strip('\n').split('\n')
    open(os.path.join(DISK, 'masm128', os.path.basename(f)), 'wb').write(''.join(l + '\r' for l in lines).encode('ascii'))
lines_of('snobol', 'sno')
prolog()
aljabr()
xbase()
cbasic()
parts()
made()
print('disk/: the manuals, sources and made programs')
