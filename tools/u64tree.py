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
Any other file there is left alone. --out DIR writes the same tree into a
folder on this machine instead (to look at, to test).
"""
import argparse, ftplib, io, os, subprocess, sys, tempfile

EXT = {'P': 'prg', 'S': 'seq', 'U': 'usr'}
OLD = (('APP', 'APPS'), ('DOC', 'DOCS'), ('LIB', 'LIBS'), ('TOOL', 'ACCS'), ('MAN', 'HELP'), ('MUS', 'MUSIC'),
       ('SND', 'SOUNDS'))
PROGRAMS = ('C', 'ACCS', 'APPS', 'SYSTEM')      # where a program is looked for, in turn
STARTERS = (('BOOT64', 'RUN64'), ('UBENCH', 'UBENCH'), ('CLI', 'CLI'))   # each runs SYSTEM's
MINE = ('MB64.CFG.seq',)              # the system's settings made there, SYSTEM's too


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


def tree(build, c1541, home):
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
    files.append(('SYSTEM', 'INSTALL.INF.seq', inf, False))
    gone.remove('RUN64')
    return files, gone, [(f'{n}.prg', starter(img, home, r)) for n, r in STARTERS]


def to_folder(out, home, files, gone, starts):
    base = os.path.join(out, home)
    for d, n, data, keep in files:
        os.makedirs(os.path.join(base, d), exist_ok=True)
        p = os.path.join(base, d, n)
        if not (keep and os.path.exists(p)):
            open(p, 'wb').write(data)
    for n, data in starts:
        open(os.path.join(out, n), 'wb').write(data)


def to_ftp(host, password, folder, files, gone, starts):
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
            enter(f, part)
        home, now, there, kept, dead = f.pwd(), '', names(f), 0, 0
        if 'INSTALL.INF.SEQ' in there:      # gone until all is done
            f.delete(there['INSTALL.INF.SEQ'])
        enter(f, 'SYSTEM')
        inside = names(f)
        if 'INSTALL.INF.SEQ' in inside:
            f.delete(inside['INSTALL.INF.SEQ'])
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
            if old not in there:
                continue
            f.cwd(there[old])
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
        for i, (d, n, data, keep) in enumerate(files, 1):
            if d != now:
                f.cwd(home)
                there = names(f)
                if d:
                    enter(f, d)
                    there = names(f)
                now = d
            print(f'\r{i} of {len(files)}: {(d + "/" if d else "") + n:<28}', end='', flush=True)
            if keep and n.upper() in there:
                kept += 1
                continue
            f.storbinary(f'STOR {there.get(n.upper(), n)}', io.BytesIO(data))
        f.cwd(home)
        f.cwd('..')
        for n, data in starts:
            f.storbinary(f'STOR {n}', io.BytesIO(data))
    print(f'\r{host}: {len(files) - kept} files in {folder}, {kept} of yours kept, {dead} old ones deleted')


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[2])
    ap.add_argument('-H', '--host', default=os.environ.get('U64_HOST'))
    ap.add_argument('-P', '--password', default=os.environ.get('U64_PASSWORD'))
    ap.add_argument('--ftp-dir', default=os.environ.get('U64_DIR', '/SD/RUN64'))
    ap.add_argument('--build', default='build')
    ap.add_argument('--out')
    a = ap.parse_args()
    parts = [p for p in a.ftp_dir.split('/') if p]
    if len(parts) < 2:
        sys.exit(f'{a.ftp_dir}: a folder on a storage, as /SD/RUN64')
    files, gone, starts = tree(a.build, os.environ.get('C1541', 'c1541'), parts[-1])
    if a.out:
        to_folder(a.out, parts[-1], files, gone, starts)
        return
    if not a.host:
        sys.exit('no host: -H HOST or U64_HOST=...')
    try:
        to_ftp(a.host, a.password, a.ftp_dir, files, gone, starts)
    except (ftplib.Error, OSError) as e:
        sys.exit(f'{a.host}: not finished ({e})')


if __name__ == '__main__':
    main()
