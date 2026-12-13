"""Each example: saved to the disk as PETSCII text, loaded with )LOAD and run."""
import sys, os, glob, pickle
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
import atest
from sim import Disk
INPUT = {'GUESS': [str(n) for n in (50, 25, 75, 12, 37, 62, 87, 6, 18, 31, 43, 56, 68, 81, 93)] + [str(n) for n in range(1, 101)]}
KEYS = {'STARS': [0] * 30 + [32]}
disk = Disk({})
for f in sorted(glob.glob(os.path.join(D, 'examples', '*.apl'))):
    name = os.path.basename(f)[:-4].upper()
    text = open(f).read().strip('\n').split('\n')
    disk.files[(name + '.APL').encode()] = ('U', ''.join(atest.enc(l) + '\r' for l in text).encode('latin-1'))
for f in sorted(glob.glob(os.path.join(D, 'examples', '*.apl'))):
    name = os.path.basename(f)[:-4].upper()
    t, c = atest.run([')LOAD ' + name] + INPUT.get(name, []), keys=KEYS.get(name, []), disk=disk, max_steps=200_000_000)
    body = t.split(')LOAD ' + name + '\n', 1)[1].rsplit('      )OFF', 1)[0]
    if name == 'GUESS':
        body = '\n'.join(body.split('\n')[:12]) + '\n...'
    print('==== %s (%d instructions, %s)' % (name, c.steps, c.halt))
    print(body.rstrip())
    assert 'ERROR' not in body and 'WS FULL' not in body, name
t, c = atest.run([')LOAD STARS', ')MAKE SKY'], keys=[32], disk=disk, max_steps=50_000_000)
assert 'SKY MADE' in t, t[-300:]
open(os.path.join(D, 'sky.prg'), 'wb').write(disk.files.pop(b'SKY')[1])
pickle.dump(disk.files, open('/tmp/adisk.pkl', 'wb'))
