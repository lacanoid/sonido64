#!/usr/bin/env python3
"""u64get.py [-H HOST] [-P PASSWORD] [--dir DIR] [--out OUT] [--watch [SECONDS]] [--keep]
The results sent from the C64 (CHECKLIST's SEND, ISHOWSPEED's results:
common/usave.inc writes them into the Ultimate's /SD/RUN64/RESULTS as
NAME-REL-nnn.EXT, REL run64's release (the file RELEASE),
RELEASE-0.58-007.CHK; earlier builds sent NAME-BUILD-nnn.EXT, BUILD the
disk's stamp, RELEASE-2612120708-007.CHK, or NAME-nnn.EXT), fetched by
FTP into build/results/ and read:
  .CHK  tools/checkread.py (a checklist: what to act on)
  .RES  tools/speedread.py (ISHOWSPEED's measurements), when it is there
  .FBK  tools/fbread.py (a feedback line and its screen, docs/FEEDBACK.md)
  DUMP-REL-nnn  tools/dumpview.py (a crash dump: development builds, DEV=1)
  else  only fetched
Each report is printed and kept next to its file (build/results/NAME.EXT.txt).
Once fetched (its size checked), a file is deleted from the Ultimate (the
user: "you can delete them from u64 once sent"; --keep leaves them), and so
is one already here by name and size; a name already here with other
contents (the numbers start at 001 again on a clean card) is kept as
NAME~2.EXT, never overwriting. Empty files (a failed send) are not fetched,
only deleted.
A file is new when build/results/ has none of its name and size (the
release in the name: the numbers starting at 001 again, after old files are
deleted from the card, do not make a new file look like an old one).

Once (make u64get): the new files, or none new: the newest again.
--watch [SECONDS] (make u64watch): stays running, every SECONDS (10)
lists the folder (one connection a poll, closed after) and fetches and
reads each new file, with the time; Ctrl-C stops it. When the Ultimate
does not answer it says so once and keeps trying, less often (up to a
minute apart), and says when it answers again.

HOST: -H, else the environment variable U64_HOST (an IP address or a
name): only that host is asked, the network is never scanned.
PASSWORD: -P, else U64_PASSWORD, when the Ultimate has a network password.
DIR: --dir, else U64_RESULTS_DIR, else /SD/RUN64/RESULTS.
"""
import argparse, ftplib, os, re, socket, subprocess, sys, time

TOOLS = os.path.dirname(os.path.abspath(__file__))
READERS = {'.chk': 'checkread.py', '.res': 'speedread.py', '.fbk': 'fbread.py'}


def connect(host, timeout):
    """An FTP connection to HOST (HOST:PORT: another port, for tests)."""
    port = 21
    if host.count(':') == 1:
        host, port = host.split(':')
    f = ftplib.FTP(timeout=timeout)
    f.connect(host, int(port))
    return f


def listing(host, password, folder):
    """[(name, size)] of the files in FOLDER, oldest first (order: by the
    release or build and the number, then the name);
    None when the folder is not there yet."""
    with connect(host, 20) as f:
        f.login('user', password or '')
        try:
            f.cwd(folder)
        except ftplib.error_perm:
            return None
        lines = []
        f.retrlines('LIST', lines.append)
    files = []
    for ln in lines:
        parts = ln.split(None, 8)
        if len(parts) == 9 and parts[0][:1] in '-d':      # Unix style
            if parts[0][0] == 'd':
                continue
            name, size = parts[8], int(parts[4])
        else:
            m = re.match(r'\S+\s+\S+\s+(<DIR>|\d+)\s+(.+)$', ln)   # DOS style
            if not m or m.group(1) == '<DIR>':
                continue
            name, size = m.group(2), int(m.group(1))
        if name not in ('.', '..'):
            files.append((name, size))
    return sorted(files, key=order)


def order(entry):
    """The sort key of NAME-REL-nnn.EXT (REL a release, 0.58),
    NAME-BUILD-nnn.EXT (BUILD 10 digits, YYMMDDHHMM: the builds before
    releases were used) or NAME-nnn.EXT: none first, then the builds,
    then the releases (by their numbers: 0.9 before 0.10), then nnn and
    the name."""
    name = entry[0]
    m = re.search(r'-(\d+(?:\.\d+)+)-(\d{3})(\.[^.]*)?$', name)
    if m:
        rel = tuple(int(p) for p in m.group(1).split('.'))
        return (2, rel, '', int(m.group(2)), name)
    m = re.search(r'-(\d{10})-(\d{3})(\.[^.]*)?$', name)
    if m:
        return (1, (), m.group(1), int(m.group(2)), name)
    m = re.search(r'-(\d{3})(\.[^.]*)?$', name)
    if m:
        return (0, (), '', int(m.group(1)), name)
    return (0, (), '', 0, name)


def fetch(host, password, folder, name, size, out, keep=False):
    """NAME fetched into OUT (a name already there: NAME~2, ~3 ... before the
    extension, so nothing kept is overwritten), checked against SIZE, then
    deleted from the Ultimate (the user: "you can delete them from u64 once
    sent"), unless KEEP. Returns the local path."""
    base, ext = os.path.splitext(name)
    path, n = os.path.join(out, name), 1
    while os.path.exists(path):
        n += 1
        path = os.path.join(out, f'{base}~{n}{ext}')
    with connect(host, 30) as f:
        f.login('user', password or '')
        f.cwd(folder)
        with open(path + '.part', 'wb') as fh:
            f.retrbinary(f'RETR {name}', fh.write)
        got = os.path.getsize(path + '.part')
        os.replace(path + '.part', path)
        if got != size:
            print(f'{name}: {got} bytes fetched, the listing said {size}: '
                  f'kept on the Ultimate', flush=True)
        elif not keep:
            f.delete(name)
    return path


def drop(host, password, folder, name):
    """NAME deleted from the Ultimate (already fetched before: the same name
    and size here)."""
    with connect(host, 30) as f:
        f.login('user', password or '')
        f.cwd(folder)
        f.delete(name)


def have(out, name, size):
    p = os.path.join(out, name)
    return os.path.isfile(p) and os.path.getsize(p) == size


def read(path):
    """The report on a fetched file, by its extension: printed with the
    time and kept as PATH.txt."""
    ext = os.path.splitext(path)[1].lower()
    tool = READERS.get(ext)
    if os.path.basename(path).upper().startswith('DUMP-'):
        tool = 'dumpview.py'             # (DUMP-0.76-001: no extension)
    head = f'== {time.strftime("%Y-%m-%d %H:%M:%S")}  {os.path.basename(path)}'
    if not tool:
        text = f'{head}\n(no reader for {ext or "files without an extension"}: only fetched)\n'
    elif not os.path.isfile(os.path.join(TOOLS, tool)):
        text = f'{head}\n(tools/{tool} is not there yet: only fetched)\n'
    else:
        r = subprocess.run([sys.executable, os.path.join(TOOLS, tool), path],
                           capture_output=True, text=True)
        text = f'{head}\n{r.stdout}{r.stderr}'
        if r.returncode:
            text += f'(tools/{tool} ended with {r.returncode})\n'
    with open(path + '.txt', 'w') as fh:
        fh.write(text)
    print(text, flush=True)


def empties(a, files):
    """Empty files (a failed send makes them) are not fetched: deleted from
    the Ultimate (unless --keep), counted once; the rest returned."""
    e = [n for n, s in files if s == 0]
    if e:
        print(f'{a.host}: {len(e)} empty file(s) in {a.dir} ({e[0]} ...)'
              + ('' if a.keep else ': deleted'), flush=True)
        if not a.keep:
            for n in e:
                drop(a.host, a.password, a.dir, n)
    return [(n, s) for n, s in files if s]


def once(a):
    files = listing(a.host, a.password, a.dir)
    if files is None:
        sys.exit(f'{a.host}: no {a.dir} yet: nothing has been sent')
    if not files:
        sys.exit(f'{a.host}: {a.dir} is empty: nothing has been sent')
    files = empties(a, files)
    new = [e for e in files if not have(a.out, *e)]
    if not a.keep:
        for name, size in files:
            if have(a.out, name, size):
                drop(a.host, a.password, a.dir, name)
    if not new:
        name = files[-1][0]
        print(f'{a.host}: nothing new in {a.dir}; the newest, {name}:')
        read(os.path.join(a.out, name))
        return
    for name, size in new:
        print(f'{a.host}: {a.dir}/{name} ({size} bytes)')
        read(fetch(a.host, a.password, a.dir, name, size, a.out, a.keep))


def watch(a):
    print(f'watching {a.host}:{a.dir} every {a.watch:g} s, into {a.out} '
          f'(Ctrl-C stops)', flush=True)
    wait, down = a.watch, False
    while True:
        try:
            files = empties(a, listing(a.host, a.password, a.dir) or [])
            if down:
                print(f'{time.strftime("%H:%M:%S")} {a.host} answers again', flush=True)
            down, wait = False, a.watch
            for name, size in files:
                if not have(a.out, name, size):
                    read(fetch(a.host, a.password, a.dir, name, size, a.out, a.keep))
                elif not a.keep:
                    drop(a.host, a.password, a.dir, name)
        except (ftplib.Error, OSError, EOFError) as e:
            if not down:
                print(f'{time.strftime("%H:%M:%S")} {a.host}: no answer ({e}); '
                      f'trying again, up to a minute apart', flush=True)
            down = True
            wait = min(wait * 2, 60)
        time.sleep(wait)


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[1],
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('-H', '--host', default=os.environ.get('U64_HOST'))
    ap.add_argument('-P', '--password', default=os.environ.get('U64_PASSWORD'))
    ap.add_argument('--dir', default=os.environ.get('U64_RESULTS_DIR', '/SD/RUN64/RESULTS'))
    ap.add_argument('--out', default=os.path.join(os.path.dirname(TOOLS), 'build', 'results'))
    ap.add_argument('--watch', nargs='?', type=float, const=10.0, metavar='SECONDS')
    ap.add_argument('--keep', action='store_true', help='leave the files on the Ultimate')
    a = ap.parse_args()
    if not a.host:
        sys.exit('u64get.py: no host: set U64_HOST to the Ultimate\'s address '
                 '(U64_HOST=192.168.x.y make u64watch) or give -H HOST')
    os.makedirs(a.out, exist_ok=True)
    try:
        if a.watch:
            watch(a)
        else:
            once(a)
    except KeyboardInterrupt:
        print('\nstopped')
    except (ftplib.Error, OSError, EOFError) as e:
        sys.exit(f'{a.host}: {e}')


if __name__ == '__main__':
    main()
