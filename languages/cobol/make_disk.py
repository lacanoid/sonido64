import pickle, sys
sys.path.insert(0, '..')
import d64, asc2pet
files = pickle.load(open('/tmp/cdisk.pkl', 'rb'))
IMON = open('/home/claude/f64/imon.prg', 'rb').read()   # run64's shell, from the run64 disk
lst = [(b'IMON', 'P', IMON), (b'COBOL.R64', 'P', open('cobol.r64', 'rb').read()),
       (b'MANUAL.MD', 'S', asc2pet.convert(open('manual.md', encoding='utf-8').read()))]
order = ['HELLO', 'TABLES', 'SHOP', 'PIGGY', 'GRADES', 'TEMPS', 'GUESS', 'QUIZ', 'COUNTDOWN', 'STARS']
for n in order:
    k = (n + '.CBL').encode()
    lst.append((k, files[k][0], files[k][1]))
for n in ['GUESS', 'SHOP', 'STARS']:
    lst.append((n.encode(), 'P', files[n.encode()][1]))
img = d64.make(lst, diskname=b'RUN64 COBOL', diskid=b'CB')
open('run64-cobol.d64', 'wb').write(img)
assert d64.read(img) == lst
blocks = sum((len(c) + 253) // 254 for _, _, c in lst)
print(len(lst), 'files,', blocks, 'blocks used,', 664 - blocks, 'free')
for a, b, c in lst: print('  %3d %-16s %s' % ((len(c) + 253) // 254, a.decode(), {'P': 'PRG', 'S': 'SEQ', 'U': 'USR'}[b]))
