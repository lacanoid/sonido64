import glob, os, pickle, sys
sys.path.insert(0, '..')
from sim import session, Disk
disk = Disk({})
NORUN = {'POLYSORT', 'EDITDAT', 'POLYDBF', 'EDITDBF', 'POLYBIG'}   # (they wait for keys and need PEOPLE.DAT or .DBF: tests.py runs EDITDAT and EDITDBF; VICE)
NOMAKE = {'POLYBIG'}            # (0.22: it runs, and is made, only with xdos64 and an REU: ?OUT OF MEMORY here)
INP = {'HELLO': ['ADA'], 'SHOP': ['2.50', '3', '19.99', '1', '0'], 'GUESS': ['50', '25', '75', '12', '37', '62', '87', '6', '18', '31', '43', '56', '68', '81', '93'],
       'PIGGY': ['2.50', '4'], 'GRADES': ['80', '95', '72', '64', '88'], 'CALENDAR': ['20280215'], 'STOCK': ['C', '7', 'BOLT', '120', '0.15', 'C', '3', 'NUT', '99', '0.05', 'L', 'D', '7', 'S', '7', 'Q'],
       'QUIZ': ['%d' % (i*7) for i in range(10)]}
part, of = (int(sys.argv[1]), int(sys.argv[2])) if len(sys.argv) > 2 else (0, 1)   # (run_examples.py 0 4 ... 3 4: side by side)
for f in sorted(glob.glob('examples/*.cbl'))[part::of]:
    name = os.path.basename(f)[:-4].upper()
    src = [l for l in open(f).read().split('\n') if l.strip()]
    lines = ['NEW'] + ['%d %s' % ((i+1)*10, l) for i, l in enumerate(src)]
    run = [] if name in NORUN else ['RUN']
    make = [] if name in NOMAKE else ['MAKE "%s"' % name]
    text, c = session(lines + ['SAVE "%s"' % name] + make + run + INP.get(name, []) + ['BYE'],
                      keys=[0]*400 + [32], disk=disk, prg='cobol.r64')
    assert not any(e in text for e in ('OUT OF MEMORY', 'TOO LONG')), name + ': does not fit'
    out = text.split('\nRUN\n')[-1].rsplit('READY.', 1)[0]
    print('=== %s: %d lines, %s.CBL %d bytes, program %d blocks, %d instr' % (
        name, len(src), name, len(disk.files[(name+'.CBL').encode()][1]),
        (len(disk.files.get(name.encode(), ('', b''))[1]) + 253)//254, c.steps))
    print(out.rstrip()[:700])
pickle.dump(disk.files, open('/tmp/cdisk%s.pkl' % (part if of > 1 else ''), 'wb'))
