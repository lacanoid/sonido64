"""Every example of the disks still loads, and compiles where the language has a
MAKE: what a new feature takes from the room of the programs is noticed here (in
0.87 BREAKOUT and POLYSORT stopped loading, and no test said so).
python3 tests_load.py [c128] [LANG ...] [N/OF], each language a process of its own
(COBOL three); N/OF: only each OFth program, from N (0 ...) on.
(XBASE runs its programs from the disk, tests.py there; FORTH, APL and ALJABR64
read theirs into their own memory: their tests use the examples.)"""
import glob, os, re, subprocess, sys
D = os.path.dirname(os.path.abspath(__file__))
# the C64's and the C128's build, the folder in disk/, the ending, MAKE?
L = {'FORTRAN': ('fortran.r64', 'fortran128.prg', 'fortran', 'for', 1),
     'COBOL': ('cobol/cobol.r64', 'cobol/cobol128.prg', 'cobol', 'cbl', 1),
     'SNOBOL': ('snobol/snobol.r64', 'snobol/snobol128.prg', 'snobol', 'sno', 0),
     'PROLOG': ('prolog/prolog.r64', None, 'prolog', 'pl', 0),
     'MASM64': ('masm/masm.r64', 'masm/masm128.prg', 'masm', 'asm', 1),
     'CBASIC': ('cbasic/cbasic.r64', 'cbasic/cbasic128.prg', None, 'bas', 1)}
# too big to run where they are typed, so without MAKE: on the machines named
NOMAKE = {('MASM64', False): ('SPRITE',),                    # (its parts are too far apart for one file)
          # (they run on the C128, and with an REU on the C64: 12 KB of source, which a made program carries)
          ('COBOL', False): ('POLYSORT', 'POLYDBF', 'POLYBIG'), ('COBOL', True): ('POLYSORT', 'POLYDBF', 'POLYBIG'),
          ('FORTRAN', True): ('CURVE', 'MANDEL', 'ROOTS')}   # (no REAL in FORTRAN128)


def session(lang, c128, lines, disk):
    """what the screen showed"""
    if lang == 'CBASIC':
        import tests
        return tests.editor(lines, disk)[0]
    import sim
    f = open(os.path.join(D, L[lang][c128]), 'rb').read()
    if c128:
        import sim128
        c, start = sim128.machine(sim.C64)(lines, (), disk, None, max_steps=2_000_000_000), sim128.sys_address(f)
    else:
        import fastsim
        c, start = (fastsim.Fast if fastsim.L else sim.C64)(lines, (), disk, None, max_steps=2_000_000_000, rom=sim.roms()), sim.sys_address(f)
    c.load_prg(f)
    return c.run(start)


def one(lang, c128, n_, of):
    sys.path[:0] = [os.path.join(D, 'cbasic')] * (lang == 'CBASIC') + [D, os.path.join(D, 'aljabr')]
    import mpushim
    mpushim.install()
    from sim import Disk
    prg, prg128, folder, ext, make = L[lang]
    if folder:
        folder = os.path.join(D, 'disk', folder + ('128' if c128 and lang == 'MASM64' else ''))
        files = {os.path.basename(f): ('U', open(f, 'rb').read()) for f in glob.glob(folder + '/*.*') if not f.endswith('.prg')}
    else:
        import tests                    # (cbasic/tests.py: its text from the listing)
        files = {os.path.basename(f): ('S', tests.bas(f)) for f in glob.glob(os.path.join(D, 'cbasic', 'examples', '*.bas'))}
    if lang == 'MASM64':                # the names of the machine's addresses, as on its disk
        sys.path.insert(0, os.path.join(D, '..', 'tools'))
        import names
        m = 'c128' if c128 else 'c64'
        files[m + '.sym'] = ('S', names.make(names.read(os.path.join(D, '..', 'data', 'names', m + '.names')), 128 if c128 else 64))
    bad = 0
    for n in sorted(x for x in files if x.endswith('.' + ext))[n_::of]:
        name = n[:-len(ext) - 1].upper()
        disk = Disk({k.upper().encode(): v for k, v in files.items()})
        # a part (INCLUDE) is no program
        whole = make and name not in NOMAKE.get((lang, c128), ()) and not (lang == 'FORTRAN' and not re.search(rb'(?m)^ *PROGRAM', files[n][1].replace(b'\r', b'\n')))
        lines = ['LOAD "%s"' % name] + ['MAKE "OUT"'] * whole
        t = session(lang, c128, lines + ['BYE'], disk)
        t = t[t.index(lines[0]):]
        out = disk.files.get(b'OUT')
        err = re.search(r'\?[A-Z][^\n]*', t)
        ok = not err and (out or not whole)
        bad += not ok
        print('%-8s %-4s %-10s %6d %s' % (lang, 'C128' if c128 else 'C64', name, len(files[n][1]), 'ok' + (', made %d' % len(out[1]) if out else '') if ok else 'FAIL ' + (err.group() if err else repr(t[-200:]))), flush=True)
    return bad


if __name__ == '__main__':
    a = sys.argv[1:]
    c128 = 'c128' in a
    part = [x for x in a if '/' in x]
    a = [x for x in a if x != 'c128' and '/' not in x]
    if len(a) == 1 and part:
        os.environ.pop('C128', 0)
        if c128:                        # (cbasic/tests.py looks there)
            os.environ['C128'] = '1'
        sys.exit(one(a[0], c128, *map(int, part[0].split('/'))) > 0)
    ps = [subprocess.Popen([sys.executable, os.path.abspath(__file__), x, '%d/%d' % (i, k)] + ['c128'] * c128, cwd=D)
          for x in a or L if L[x][c128] for k in [3 if x == 'COBOL' else 1] for i in range(k)]
    bad = sum(p.wait() != 0 for p in ps)
    print('every example loads' if not bad else '%d parts with examples that do not' % bad)
    sys.exit(bad > 0)
