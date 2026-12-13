#!/usr/bin/env python3
"""The disks: one per language (.d64) and all of them together (.d81).
Run first: run_examples.py here and in cobol/ (they leave the sources and
the made programs in /tmp). Separators as on run64's own disks."""
import pickle, os, sys
import d64, asc2pet
D = os.path.dirname(os.path.abspath(__file__))
IMON = open(os.path.join(D, 'imon.prg'), 'rb').read()     # run64's shell, from the run64 disk
MB64U = open(os.path.join(D, 'mb64u.prg'), 'rb').read()   # Minibench, the same disk
MB64M = open(os.path.join(D, 'mb64m.prg'), 'rb').read()   # Minibench in the ROM font (from the user)
sep = lambda name: (name.encode(), 'D', b'')
END = sep('--------')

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

def lang(tag, app, appfile, manual, pkl, ext, progs=None):
    files = pickle.load(open(pkl, 'rb'))
    srcs = sorted(n for n in files if n.endswith(ext))
    made = [n[:-len(ext)] for n in srcs] if progs is None else [p.encode() for p in progs]
    return dict(tag=tag, app=(app, 'P', open(os.path.join(D, appfile), 'rb').read()),
                manual=(aplpet if tag == 'APL' else asc2pet.convert)(open(os.path.join(D, manual), encoding='utf-8').read()),
                srcs=[(n, files[n][0], files[n][1]) for n in srcs],
                progs=[(n, 'P', files[n][1]) for n in made])

L = [lang('FORTRAN', b'FORTRAN.R64', 'fortran.r64', 'manual.md', '/tmp/disk.pkl', b'.FOR'),
     lang('COBOL', b'COBOL.R64', 'cobol/cobol.r64', 'cobol/manual.md', '/tmp/cdisk.pkl', b'.CBL',
          ['GUESS', 'SHOP', 'STARS'])]
if os.path.exists('/tmp/adisk.pkl'):
    L.append(lang('APL', b'APL.R64', 'apl/apl.r64', 'apl/manual.md', '/tmp/adisk.pkl', b'.APL', []))
    L[-1]['progs'] = [(b'SKY', 'P', open(os.path.join(D, 'apl', 'sky.prg'), 'rb').read())] if os.path.exists(os.path.join(D, 'apl', 'sky.prg')) else []

def write(path, files, name, did, d81=False):
    img = d64.make(files, diskname=name, diskid=did, d81=d81)
    assert d64.read(img) == files, 'readback'
    open(path, 'wb').write(img)
    total = 3160 if d81 else 664
    print('%s: %d files, %d blocks used, %d free' % (os.path.basename(path), len(files), d64.blocks(files), total - d64.blocks(files)))
    for n, t, c in files:
        print('   %3s %-16s %s' % ('' if t == 'D' else (len(c) + 253) // 254, n.decode(), {'P': 'PRG', 'S': 'SEQ', 'U': 'USR', 'D': 'DEL'}[t]))

for x in L:
    files = [(b'IMON', 'P', IMON), (b'MB64U', 'P', MB64U), (b'MB64M', 'P', MB64M), x['app'], sep('----TEXTS----'), (b'MANUAL.MD', 'S', x['manual']),
             sep('----%s----' % x['tag'])] + x['srcs']
    if x['progs']:
        files += [sep('----PROGRAMS----')] + x['progs']
    files.append(END)
    out = {'FORTRAN': 'run64-fortran.d64', 'COBOL': 'cobol/run64-cobol.d64', 'APL': 'apl/run64-apl.d64'}[x['tag']]
    write(os.path.join(D, out), files, ('RUN64 ' + x['tag']).encode(), x['tag'][:2].encode())

files = [(b'IMON', 'P', IMON), (b'MB64U', 'P', MB64U), (b'MB64M', 'P', MB64M)] + [x['app'] for x in L] + [sep('----TEXTS----')]
files += [((x['tag'] + '.MD').encode(), 'S', x['manual']) for x in L]
for x in L:
    files += [sep('----%s----' % x['tag'])] + x['srcs'] + x['progs']
files.append(END)
write(os.path.join(D, 'run64-languages.d81'), files, b'RUN64 LANGUAGES', b'LA', d81=True)
