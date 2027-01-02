#!/usr/bin/env python3
"""u64tree.py [-H HOST] [-P PASSWORD] [--ftp-dir /SD/RUN64] [--out DIR] [--build DIR]

run64 installed on the Ultimate's storage by FTP, without INSTALLER
(make u64-install): the files of build/install.inf, taken out of the main
disk, each in its folder under --ftp-dir, and the starters BOOT64, UBENCH
and CLI in the folder above it, where drive 10 begins. The same result as
INSTALLER's (docs/INSTALL.md):

  * a file is NAME.prg, .seq or .usr there, as the Ultimate's drive names it;
  * a file marked K (the user's settings) stays when it is there already;
  * the settings loose in home in an earlier release move to SYSTEM;
  * one marked X (loose in home in an earlier release) is deleted;
  * APP, DOC, LIB, TOOL, MAN, MUS and SND, as 0.86 first had them, get their names of now;
  * a program of ours in another folder than its own now is deleted there (the
    first one found would be started); DEMOS too, when nothing else is in it;
  * the list, INSTALL.INF, goes last: without it the install is not finished.

And everything on the other disks but the diagnostics' (SETS; the user,
2026-12-30: "it should install everything that's on the disks ... including
languages and examples and set them up so they just run"), read from their
manifests: the languages in APPS/LANGS, their examples in SOURCES/NAME, manuals in
HELP, the MIDI disk's songs in MUSIC/NAME, the lessons in LESSONS, C128
mode's programs in C128. -APPS (which program opens what) has them all; one
of yours there gets the programs it lacks. SYSTEM/UPLOADED.INF keeps what was
put there: the next time only the files that changed go (--all: every one).
A file of ours that you changed so stays, until a release changes it too.
Any other file there is left alone. --out DIR writes the same tree into a
folder on this machine instead (to look at, to test).
"""
import argparse, ftplib, hashlib, io, os, subprocess, sys, tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import apps
import assigns
import lines
import mkdisk

EXT = {'P': 'prg', 'S': 'seq', 'U': 'usr'}
OLD = (('APP', 'APPS'), ('DOC', 'DOCS'), ('LIB', 'LIBS'), ('TOOL', 'ACCS'), ('MAN', 'HELP'), ('MUS', 'MUSIC'),
       ('SND', 'SOUNDS'))
PROGRAMS = ('C', 'ACCS', 'APPS', 'SYSTEM', 'APPS/LANGS', 'APPS/DEMOS', 'APPS/GAMES')      # where a program is looked for, in turn
STARTERS = (('BOOT64', 'RUN64'), ('UBENCH', 'UBENCH'), ('CLI', 'CLI'))   # each runs SYSTEM's
MINE = ('MB64.CFG.seq',)              # the system's settings made there, SYSTEM's too

# the other disks: a folder of the disk ('' loose): its folder in home, None
# not wanted (the main disk has it, or it is the disk's own start)
_LANG = {'': 'APPS/LANGS', 'TEXTS': 'HELP', 'C128': 'C128', 'TOOLS': None, 'SYSTEM': None, 'BENCHMARKS': 'SOURCES/BENCHMARKS'}
SETS = (
    ('lang1', {**_LANG, **{d: 'SOURCES/' + d for d in ('FORTRAN', 'COBOL', 'XBASE', 'CBASIC')}}),
    ('lang2', {**_LANG, **{d: 'SOURCES/' + d for d in ('APL', 'FORTH', 'ALJABR', 'SNOBOL', 'PROLOG')}, 'MASM': 'SOURCES/MASM64'}),
    ('midi', {'': 'MUSIC', **{d: 'MUSIC/' + d for d in ('BACH', 'FOLK', 'ROMANTIC', 'ELECTRO', 'MULANG')}, 'TOOLS': None, 'SYSTEM': None}),
    ('lessons', {'': 'LESSONS', **{d: 'LESSONS' for d in ('FOUNDATIONS', 'VOICES', 'GROOVE', 'LINES', 'KEYS')}, 'TOOLS': None, 'SYSTEM': None}),
    ('c128', {'': 'C128', 'TESTS': 'C128', 'HELP': 'HELP', **{d: None for d in ('FORTRAN', 'COBOL', 'XBASE', 'CBASIC', 'APL', 'FORTH', 'SNOBOL', 'BENCHMARKS')}, 'MASM': 'SOURCES/MASM128', 'CBASIC128': 'SOURCES/CBASIC128'}),
    ('cli', {'': None, 'TEXTS': 'DOCS', 'HELP': 'HELP', 'BIN': 'C', 'PATCHES': None, 'TOOLS': None, 'DEMOS': 'APPS/DEMOS', 'SYSTEM': None}),
)
PLACE = {'FLY.R64': '', '-FLY': 'SYSTEM', 'CHECKLIST.R64': 'APPS', 'C64.SYM': 'SOURCES/MASM64', 'C128.SYM': 'SOURCES/MASM128', 'VI128': 'C128'}
# yours beside run64's folder, for the assigns set at start: run64's own first
NEAR = (('LNG', 'SYS:APPS/LANGS/', ()), ('GAM', 'SYS:APPS/GAMES/', ('GAMES', 'GAME')), ('DEM', 'SYS:APPS/DEMOS/', ('DEMOS', 'DEMO')),
        ('PIC', None, ('PICTURES', 'PICS', 'PICTURE', 'GFX')))
LIST = 'UPLOADED.INF.seq'             # SYSTEM's: FOLDER/NAME,SUM a line


def sets(build, vars, have):
    """the other disks' files, as tree's: (folder, name, bytes, kept);
    have: the names there (a program's in PROGRAMS once only)"""
    out, seen = [], {(d, n) for d, n, _, _ in have}
    progs = {n for d, n, _, _ in have if d in PROGRAMS or not d}
    for disk, folders in SETS:
        m = mkdisk.Disk({'BUILD': build, 'DISK': disk, **vars})
        m.listing = True
        m.read(f'disks/{disk}.disk')
        for d, n, t, src in m.files:
            if d not in folders:
                sys.exit(f'disks/{disk}.disk: {d}: which folder? (tools/u64tree.py, SETS)')
            to, name = PLACE.get(n, folders[d]), f'{n}.{EXT[t]}'
            if to is None or n == '-APPS' or n == 'RUN64' or (to, name) in seen or t == 'P' and name in progs:
                continue
            seen.add((to, name))
            if to in PROGRAMS:
                progs.add(name)
            out.append((to, name, open(src, 'rb').read(), n == '-FLY'))      # (yours, once it is there)
    return sorted(out, key=lambda f: f[0])


def parts(b):
    """-APPS's override lines, and its programs: [(name, [line])]"""
    out, first = [], []
    for _, text in apps.prg_lines_of(b):
        if text[:1] == b'=':
            first.append(text)
        if text[:1] == b'^':
            out.append((text[1:].split(b':')[-1], []))
        if out:
            out[-1][1].append(text)
    return first, out


def more_apps(old, new):
    """-APPS as it is there, with the programs only the new one has; None
    when it has them all, or is no -APPS"""
    try:
        (over, a), (mine, b) = parts(old), parts(new)
    except (IndexError, ValueError):
        return None
    add = [p for p in b if p[0] not in {n for n, _ in a}]
    if not a or not add:
        return None
    has = {t.split()[0] for t in over}      # (your choice of a kind's program stays)
    over += [t for t in mine if t.split()[0] not in has]
    out = list(enumerate(over, 1))
    for i, (_, text) in enumerate(a + add, 1):
        out += [(100 * i + k, t) for k, t in enumerate(text)]
    return lines.prg([lines.STUB] + lines.remx(out), 0xA000)


def preset(given, beside):
    """the file ASSIGNS: what make config says; for the names it leaves out
    run64's languages, demos, games and the user's folders beside run64's
    (their names, upper case)"""
    out = [g.strip() for g in given.split(',') if g.strip()]
    said = {g.split(':')[0].upper() for g in out}
    for name, own, dirs in NEAR:
        if name in said:
            continue
        places = [own] if own else []
        places += [f'*//{d}/' for d in dirs if d in beside]
        out += [f'{name}: {p}' + (' /A' if i else '') for i, p in enumerate(places)]
    return assigns.make(', '.join(out))


def moved(b, subs):
    """a kept file of lines (-DESK, -ICONS, -APPS) whose programs are in a
    folder of APPS now: :BALLS is :GAMES/BALLS (subs {'BALLS': 'GAMES'});
    None when nothing changes"""
    try:
        old = list(apps.prg_lines_of(b))
    except (IndexError, ValueError):
        return None
    out = []
    for n, t in old:
        w = t.split(b' ', 2)
        i = 0 if t[:1] == b'^' else 1 if t[:1] == b'=' and len(w) > 1 else None
        if i is not None and b'://:' in w[i]:
            path, name = w[i].rsplit(b':', 1)
            sub = subs.get(name.decode('latin-1'))
            if sub:
                w[i] = path + b':' + sub.encode() + b'/' + name
        out.append((n, b' '.join(w)))
    if not out or out == old:
        return None
    return lines.prg([lines.STUB] + lines.remx(out), 0xA000)


def set_home(b, home):
    """home.inc's hm_field in a program ("HOME:", the length, 11 bytes)
    filled, as INSTALLER does; a program without one as it is"""
    at = b.find(b'HOME:') + 5
    if at < 5 or at + 12 > len(b):
        return b
    path = home.upper().encode() + b'/'
    if len(path) > 11:
        sys.exit(f'{home}: a folder of 10 characters at most (common/home.inc)')
    return b[:at] + bytes([len(path)]) + path + b[at + 1 + len(path):]


def starter(image, home, run):
    """home64.prg: the file to run at byte 17, and home's path"""
    return set_home(image[:17] + bytes([len(run)]) + run.encode().ljust(7, b'\0') + image[25:], home)


def tree(build, c1541, home, vars):
    """(put, gone): [(folder, name on the storage, bytes, kept)], [name]"""
    inf = open(os.path.join(build, 'install.inf'), 'rb').read()
    image = os.path.join(build, 'sonido64.d81')
    put, gone, args = [], [], [c1541, '-attach', image]
    with tempfile.TemporaryDirectory() as tmp:
        for i, line in enumerate(inf.decode('ascii').split('\r')[1:]):
            if not line:
                continue
            w = line.split(',')
            if w[2] == 'X':
                gone.append(w[1])
                continue
            out = os.path.join(tmp, str(i))
            args += ['-read', f'{w[1].lower()},{w[2].lower()}', out]
            put.append((w[0], f'{w[1]}.{EXT[w[2]]}', out, w[-1] == 'K', int(w[4], 16)))
        subprocess.run(args, capture_output=True)
        files = []
        for d, n, p, k, s in put:
            data = open(p, 'rb').read() if os.path.exists(p) else b''
            t = 0
            for b in data:
                t = (t * 2 + (t >> 15 & 1) + b) & 0xFFFF
            if t != s or not data:
                sys.exit(f'{image}: {n} does not match install.inf: make all first')
            files.append((d, n, set_home(data, home) if n == 'RUN64.prg' else data, k))
    img = open(os.path.join(build, 'home64.prg'), 'rb').read()
    files.append(('', 'RUN64.prg', starter(img, home, 'RUN64'), False))
    full = open(os.path.join(build, 'appsall.prg'), 'rb').read()
    files = [(d, n, full if n == '-APPS.prg' else b, k) for d, n, b, k in files]
    files += sets(build, vars, files)
    files.append(('SYSTEM', 'INSTALL.INF.seq', inf, False))
    gone.remove('RUN64')
    return files, gone, [(f'{n}.prg', starter(img, home, r)) for n, r in STARTERS]


def with_assigns(files, b):
    return [(d, n, b if n == 'ASSIGNS.prg' else data, k) for d, n, data, k in files]


def to_folder(out, home, files, gone, starts, given):
    base = os.path.join(out, home)
    files = with_assigns(files, preset(given, [n.upper() for n in os.listdir(out)] if os.path.isdir(out) else []))
    for d, n, data, keep in files:
        os.makedirs(os.path.join(base, d), exist_ok=True)
        p = os.path.join(base, d, n)
        if not (keep and os.path.exists(p)):
            open(p, 'wb').write(data)
    for n, data in starts:
        open(os.path.join(out, n), 'wb').write(data)


def to_ftp(host, password, folder, files, gone, starts, every, given):
    def names(f):
        try:
            return {n.rstrip('/').split('/')[-1].upper(): n.rstrip('/').split('/')[-1] for n in f.nlst()}
        except ftplib.error_perm:           # (an empty folder, on some servers)
            return {}

    def enter(f, part):                     # its case as it is there; else made
        there = names(f).get(part.upper())
        if not there:
            f.mkd(part)
        f.cwd(there or part)

    with ftplib.FTP(host, timeout=30) as f:
        f.login('user', password or '')
        f.cwd('/')
        for part in [p for p in folder.split('/') if p]:
            beside = names(f)
            enter(f, part)
        files = with_assigns(files, preset(given, beside))
        home, now, there, kept, dead = f.pwd(), '', names(f), 0, 0
        same, was = 0, {}
        if 'INSTALL.INF.SEQ' in there:      # gone until all is done
            f.delete(there['INSTALL.INF.SEQ'])
        enter(f, 'SYSTEM')
        inside = names(f)
        if 'INSTALL.INF.SEQ' in inside:
            f.delete(inside['INSTALL.INF.SEQ'])
        if LIST.upper() in inside:          # what was put there the last time
            b = []
            f.retrbinary('RETR ' + inside[LIST.upper()], b.append)
            if not every:
                was = dict(l.rsplit(',', 1) for l in b''.join(b).decode('ascii', 'replace').split('\r') if ',' in l)
            f.delete(inside[LIST.upper()])  # (gone until all is done)
        f.cwd(home)
        # the user's settings, loose in home in an earlier release: along
        for n in [n for d, n, _, keep in files if keep and d == 'SYSTEM'] + list(MINE):
            if n.upper() in there and n.upper() not in inside:
                try:
                    f.rename(there.pop(n.upper()), 'SYSTEM/' + n)
                except ftplib.Error as e:
                    print(f'{n}: not moved to SYSTEM ({e})')
        for old, new in OLD:                # (what is in them comes along)
            if old in there and new not in there:
                try:
                    f.rename(there[old], new)
                except ftplib.Error as e:
                    print(f'{old}: not renamed ({e}); {new} is made beside it: delete {old} by hand')
        for g in gone:
            for e in EXT.values():
                n = there.get(f'{g}.{e}'.upper())
                if n:
                    f.delete(n)
                    dead += 1
        there, ours = names(f), {n.upper(): d for d, n, _, _ in files if d in PROGRAMS}
        for old in PROGRAMS + ('DEM', 'DEMOS'):
            top, _, sub = old.partition('/')
            if top not in there:
                continue
            f.cwd(there[top])
            if sub:
                in_top = names(f)
                if sub not in in_top:
                    f.cwd(home)
                    continue
                f.cwd(in_top[sub])
            inside = names(f)
            for n in [n for n in inside if ours.get(n, old) != old]:
                f.delete(inside.pop(n))
                dead += 1
            f.cwd(home)
            if not inside and old not in PROGRAMS:
                try:
                    f.rmd(there[old])
                except ftplib.Error as e:
                    print(f'{old}: empty, not deleted ({e})')
        subs = {n[:-4]: d[5:] for d, n, _, _ in files if d.startswith('APPS/') and n.endswith('.prg')}
        sums = {f'{d}/{n}': hashlib.sha1(b).hexdigest()[:12] for d, n, b, _ in files}
        for i, (d, n, data, keep) in enumerate(files, 1):
            if d != now:
                f.cwd(home)
                there = names(f)
                for part in d.split('/') if d else ():
                    enter(f, part)
                if d:
                    there = names(f)
                now = d
            print(f'\r{i} of {len(files)}: {(d + "/" if d else "") + n:<28}', end='', flush=True)
            if keep and n.upper() in there:
                kept += 1
                if n == 'ASSIGNS.prg':      # (LNG: was LAN: before 0.86's release)
                    b = []
                    f.retrbinary('RETR ' + there[n.upper()], b.append)
                    b = b''.join(b)
                    c = b.replace(b'LAN:SYS:APPS/LANGS/', b'LNG:SYS:APPS/LANGS/')
                    if c != b:
                        f.storbinary('STOR ' + there[n.upper()], io.BytesIO(c))
                if n in ('-APPS.prg', '-DESK.prg', '-ICONS.prg'):
                    b = []
                    f.retrbinary('RETR ' + there[n.upper()], b.append)
                    b = b''.join(b)
                    c = moved(b, subs) or b
                    if n == '-APPS.prg':    # (yours: the programs it lacks)
                        c = more_apps(c, data) or c
                    if c != b:
                        f.storbinary('STOR ' + there[n.upper()], io.BytesIO(c))
                continue
            if was.get(f'{d}/{n}') == sums[f'{d}/{n}'] and n.upper() in there and n != 'INSTALL.INF.seq':
                same += 1
                continue
            f.storbinary(f'STOR {there.get(n.upper(), n)}', io.BytesIO(data))
        f.cwd(home)
        enter(f, 'SYSTEM')
        f.storbinary('STOR ' + LIST, io.BytesIO(''.join(f'{k},{v}\r' for k, v in sums.items()).encode('ascii')))
        f.cwd(home)
        f.cwd('..')
        for n, data in starts:
            f.storbinary(f'STOR {n}', io.BytesIO(data))
    print(f'\r{host}: {len(files) - kept - same} files put in {folder}, {same} there already, {kept} of yours kept, {dead} old ones deleted')


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[2])
    ap.add_argument('-H', '--host', default=os.environ.get('U64_HOST'))
    ap.add_argument('-P', '--password', default=os.environ.get('U64_PASSWORD'))
    ap.add_argument('--ftp-dir', default=os.environ.get('U64_DIR', '/SD/RUN64'))
    ap.add_argument('--build', default='build')
    ap.add_argument('--out')
    ap.add_argument('--assigns', default='', help='set at start: "GAM: 10://GAMES/, ..."')
    ap.add_argument('--all', action='store_true')
    ap.add_argument('vars', nargs='*', help='the manifests\' VAR=VALUE (make DISK_VARS)')
    a = ap.parse_args()
    way = [p for p in a.ftp_dir.split('/') if p]
    if len(way) < 2:
        sys.exit(f'{a.ftp_dir}: a folder on a storage, as /SD/RUN64')
    try:
        preset(a.assigns, [])
    except ValueError as e:
        sys.exit(f'U64_ASSIGNS: {e}')
    files, gone, starts = tree(a.build, os.environ.get('C1541', 'c1541'), way[-1], dict(v.split('=', 1) for v in a.vars))
    if a.out:
        to_folder(a.out, way[-1], files, gone, starts, a.assigns)
        return
    if not a.host:
        sys.exit('no host: -H HOST or U64_HOST=...')
    try:
        to_ftp(a.host, a.password, a.ftp_dir, files, gone, starts, a.all, a.assigns)
    except (ftplib.Error, OSError) as e:
        sys.exit(f'{a.host}: not finished ({e})')


if __name__ == '__main__':
    main()
