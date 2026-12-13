import pickle, d64, asc2pet
files = pickle.load(open('/tmp/disk.pkl', 'rb'))
prg = open('fortran.r64', 'rb').read()
IMON = open('/home/claude/f64/imon.prg', 'rb').read()   # run64's shell, from the run64 disk
lst = [(b'IMON', 'P', IMON), (b'FORTRAN.R64', 'P', prg),
       (b'MANUAL.MD', 'S', asc2pet.convert(open('manual.md', encoding='utf-8').read()))]
names = sorted(n for n in files if n.endswith(b'.FOR'))
for n in names:
    lst.append((n, files[n][0], files[n][1]))
for n in names:
    p = n[:-4]
    lst.append((p, 'P', files[p][1]))
img = d64.make(lst, diskname=b'RUN64 FORTRAN', diskid=b'FO')
open('run64-fortran.d64', 'wb').write(img)
back = d64.read(img)
assert [(a, b, c) for a, b, c in back] == lst, 'readback mismatch'
blocks = sum((len(c)+253)//254 for _, _, c in lst)
print(len(lst), 'files,', blocks, 'blocks used,', 664 - blocks, 'free')
for a, b, c in back: print('  %3d %-16s %s' % ((len(c)+253)//254, a.decode(), {'P':'PRG','S':'SEQ','U':'USR'}[b]))
