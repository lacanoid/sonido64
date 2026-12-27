import glob, os, pickle
from sim import session, Disk, roms
disk = Disk({})
for f in sorted(glob.glob('examples/*.f')):
    name = os.path.basename(f)[:-2].upper()
    src = [l for l in open(f).read().split('\n') if l.strip()]
    lines = ['NEW'] + ['%d %s' % ((i+1)*10, l) for i, l in enumerate(src)]
    keys = [0]*300 + [32]
    inp = {'GUESS': ['50', '25', '37', '43', '40', '41', '42', '38', '39', '44', '45', '46', '47', '48', '49'],
           'ROOTS': ['1 -3.5 1.5'],
           'SAVINGS': ['1000', '5'],
           'QUIZ': ['%d' % (i * 7) for i in range(10)]}.get(name, [])
    # (BREAKOUT, FFT and LIFE wait for the player, MANDEL is slow: made, not run;
    # tested in VICE)
    run = [] if name in ('BREAKOUT', 'FFT', 'LIFE', 'MANDEL') else ['RUN'] + inp
    text, c = session(lines + ['SAVE "%s"' % name, 'MAKE "%s"' % name] + run + ['BYE'],
                      keys=keys, disk=disk, rom=roms())
    out = text.split('\nRUN\n')[-1].rsplit('READY.', 1)[0]
    print('=== %s: %d lines, %s.FOR %d bytes, program %d blocks, %d instr' % (
        name, len(src), name, len(disk.files[(name+'.FOR').encode()][1]),
        (len(disk.files[name.encode()][1]) + 253)//254, c.steps))
    print(out.rstrip()[:500])
pickle.dump(disk.files, open('/tmp/disk.pkl', 'wb'))
