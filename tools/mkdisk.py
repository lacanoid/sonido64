#!/usr/bin/env python3
"""mkdisk.py: a disk image from its manifest, disks/NAME.disk (docs/BUILD.md).

    mkdisk.py MANIFEST IMAGE [VAR=VALUE ...]     write IMAGE (.d64 or .d81)
    mkdisk.py --deps MANIFEST [VAR=VALUE ...]    the files it needs, for make
    mkdisk.py --args MANIFEST IMAGE [VAR=...]    c1541's arguments, one a line

The files are written by c1541 in the manifest's order (the order the
directory shows), then the folders' separators become 0-block DEL entries
(tools/dirsep.py). VARs: BUILD (where built files are, default build),
C1541, and any the manifest tests or uses as $(VAR) (DEV, FEEDBACK,
VOLNAME); DISK is the manifest's name (main, cli ...).

A manifest's lines (# starts a comment):
    label NAME,ID             the disk's name and id (c1541 -format)
    boot SECTOR0 SECTOR1      the C128 boot block: track 1, sectors 0 and 1
    file SRC NAME[,TYPE]      one file; TYPE s, u, p (default PRG)
    prg A B ...               A.prg as A, ...
    r64 A B ...               A.prg as A.r64, ...
    each SRC NAME WORD ...    file SRC NAME for each WORD (% in SRC and NAME:
                              the word); a WORD with * is the stems it matches
    glob PATTERN [NAME]       each file matching (sorted), % in NAME its stem
                              (default its own name); names already on the
                              disk are left out
    folder NAME               a separator, ----NAME---- (fewer dashes when
                              long: 16 characters); `folder` alone, --------
    install NAME[,TYPE] STAY,... FOLDER ...
                              the list INSTALLER copies by (docs/INSTALL.md,
                              INSTALL.INF), made from the files above, which
                              go in home but those of the FOLDERs named (an
                              app, NAME.R64, and STAY's always in home; the
                              names in STAY with a ! kept when there already;
                              a FOLDER with a ~: its files were in home once,
                              an old one there is scratched)
    place FOLDER NAME ...     for `install`: these files (shown elsewhere on
                              the disk) go into that folder there
    gone NAME ...             for `install`: names of an earlier release,
                              scratched in home
    include FILE              another manifest's lines (a group), here
    if VAR / if VAR=VALUE     the lines up to `end` only when VAR is set
    end                       (not empty or 0) / equals VALUE
A SRC with a / is from the repository's top, else in BUILD.
"""
import glob, os, re, shlex, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))


def fail(where, msg):
    sys.exit(f'{where}: {msg}')


class Disk:
    def __init__(self, vars):
        self.vars = vars
        self.build = vars.get('BUILD', 'build')
        self.label = None
        self.args = []                # c1541's, after -format
        self.deps = []
        self.names = set()            # on the disk (lower case)
        self.seps = []
        self.files = []               # (folder, name, type, src)
        self.dir = ''                 # the folder now
        self.gone = []                # names scratched in home
        self.place = {}               # name: its folder on a big drive
        self.listing = False          # --deps, --args: nothing is made

    def src(self, path):
        p = path if '/' in path else os.path.join(self.build, path)
        if p not in self.deps:
            self.deps.append(p)
        return p

    def write(self, where, src, name, skip_dup=False):
        key = name.split(',')[0].lower()
        if key in self.names:
            if skip_dup:
                return
            fail(where, f'{key}: already on the disk')
        self.names.add(key)
        self.args += ['-write', self.src(src), name]
        t = name.split(',')[1] if ',' in name else 'p'
        self.files.append((self.dir, key.upper(), t.upper(), self.src(src)))

    def install(self, where, name, stay, folders):
        """INSTALL.INF: "RUN64 0.83,BLOCKS,FILES", then a line a file, those in
        home first: FOLDER,NAME,TYPE,BLOCKS,SUM[,K]. SUM: INSTALLER's, each
        byte added to twice the sum (and its bit 15), 16 bits, in hex; K:
        kept when it is there already (the user may have changed it; not
        scratched where it was before, either).
        TYPE X: not a file, a name scratched in home (not in FILES).
        FOLDER=NAME: another name on the big drive (bin=c). Programs named
        NAME.R64 are in home, but for those in PROGRAMS' folders."""
        PROGRAMS = ('bin', 'tools', 'demos')
        names = {f.rstrip('~').split('=')[0]: f.rstrip('~').split('=')[-1] for f in folders}
        folders = [f.split('=')[0] + '~' * f.endswith('~') for f in folders]
        moved = [d.rstrip('~') for d in folders if d.endswith('~')]
        folders = [d.rstrip('~') for d in folders]
        gone = [f',{n},X' for n in self.gone]
        stay = {s.rstrip('!').upper(): s.endswith('!') for s in stay.split(',')}
        out, total = [], 0
        for d, n, t, src in self.files:
            if re.search(r'[,*?:"]', n) or len(n) > 16:
                fail(where, f'{n}: not a name INSTALLER can write')
            data = open(src, 'rb').read()
            if not 0 < len(data) <= 0xF800:
                fail(where, f'{n}: {len(data)} bytes: INSTALLER copies 1 to 63488')
            s = 0
            for b in data:
                s = (s * 2 + (s >> 15 & 1) + b) & 0xFFFF
            if n in stay or d.lower() not in folders or n.endswith('.R64') and d.lower() not in PROGRAMS:
                d = ''
            if (d.lower() in moved and d or n in self.place) and not stay.get(n):
                gone.append(f',{n},X')
            if d:
                d = names[d.lower()].upper()
            d = self.place.get(n, d)
            blocks = -(-len(data) // 254)
            total += blocks
            out.append((d, f'{d},{n},{t},{blocks},{s:04X}' + (',K' if stay.get(n) else '')))
        for s in stay:
            if s not in self.names and s.lower() not in self.names:
                fail(where, f'{s}: not on the disk')
        for n in self.place:
            if n not in {f[1] for f in self.files}:
                fail(where, f'place: {n} is not on the disk')
        marks = {}                    # INSTALLER's go_dir knows a folder by this sum
        for d in {o[0] for o in out if o[0]}:
            a = c = 0
            for ch in reversed(d.encode()):
                c, a = a >> 7, a << 1 & 0xFF
                a += ch + c
                c, a = a >> 8, a & 0xFF
            if a == 0 or a in marks or len(d) > 10:
                fail(where, f'{d}: INSTALLER cannot tell it from {marks.get(a, "home")}')
            marks[a] = d
        order = [''] + [names[d].upper() for d in folders]
        order += [d for d in self.place.values() if d not in order]
        out.sort(key=lambda x: order.index(x[0]))
        text = f"RUN64 {self.vars.get('RELEASE', '')},{total},{len(out)}\r" + ''.join(
            l + '\r' for l in gone + [l for _, l in out])
        path = os.path.join(self.build, name.split(',')[0].lower())
        if len(text) >= 0x1300:
            fail(where, f'{path}: {len(text)} bytes: INSTALLER has room for 4863')
        open(path, 'wb').write(text.encode('ascii'))
        self.args += ['-write', path, name]

    def folder(self, where, label):
        if label:
            d = min(4, (16 - len(label)) // 2)
            if d < 1:
                fail(where, f'{label}: too long for a folder')
            sep = '-' * d + label + '-' * d
        else:
            sep = '-' * 8
        self.write(where, 'empty', sep + ',s')
        self.files.pop()
        self.dir = label.upper()
        self.seps.append(sep)

    def expand(self, where, text):
        def var(m):
            if m.group(1) not in self.vars:
                fail(where, f'$({m.group(1)}) not given')
            return self.vars[m.group(1)]
        return re.sub(r'\$\((\w+)\)', var, text)

    def stems(self, pattern):
        """A glob's matches, sorted, as (path, stem): stem is what * matched."""
        pre, _, post = os.path.basename(pattern).partition('*')
        full = pattern if '/' in pattern else os.path.join(self.build, pattern)
        out = []
        for p in sorted(glob.glob(full)):
            b = os.path.basename(p)
            out.append((p, b[len(pre):len(b) - len(post)]))
        return out

    def words(self, words):
        out = []
        for w in words:
            out += [s for _, s in self.stems(w)] if '*' in w else [w]
        return out

    def read(self, path):
        stack = []                    # each if's: was it true
        for n, line in enumerate(open(path), 1):
            where = f'{path}:{n}'
            line = line.split('#')[0].strip()
            if not line:
                continue
            try:
                w = shlex.split(self.expand(where, line))
            except ValueError as e:
                fail(where, e)
            cmd, a = w[0], w[1:]
            if cmd == 'if':
                k, _, v = a[0].partition('=')
                val = self.vars.get(k, '')
                stack.append(val == v if v else val not in ('', '0'))
                continue
            if cmd == 'end':
                if not stack:
                    fail(where, 'end without if')
                stack.pop()
                continue
            if not all(stack):
                continue
            if cmd == 'label':
                self.label = a[0]
            elif cmd == 'boot':
                self.args += ['-@', 'b-a 8 1 0', '-@', 'b-a 8 1 1',
                              '-bwrite', self.src(a[0]), '1', '0',
                              '-bwrite', self.src(a[1]), '1', '1']
            elif cmd == 'file':
                if len(a) != 2:
                    fail(where, 'file SRC NAME')
                self.write(where, a[0], a[1])
            elif cmd in ('prg', 'r64'):
                for x in a:
                    self.write(where, x + '.prg', x + ('.r64' if cmd == 'r64' else ''))
            elif cmd == 'each':
                for x in self.words(a[2:]):
                    self.write(where, a[0].replace('%', x), a[1].replace('%', x))
            elif cmd == 'glob':
                name = a[1] if len(a) > 1 else None
                for p, stem in self.stems(a[0]):
                    self.write(where, p, name.replace('%', stem) if name
                               else os.path.basename(p), skip_dup=True)
            elif cmd == 'folder':
                self.folder(where, a[0] if a else '')
            elif cmd == 'place':
                self.place.update({x.upper(): a[0].upper() for x in self.words(a[1:])})
            elif cmd == 'gone':
                self.gone += [x.upper() for x in a]
            elif cmd == 'install':
                if not self.listing:
                    self.install(where, a[0], a[1], a[2:])
            elif cmd == 'include':
                inc = os.path.join(os.path.dirname(path), a[0])
                self.deps.append(inc)
                self.read(inc)
            else:
                fail(where, f'{cmd}: not known')
        if stack:
            fail(path, 'if without end')


def main():
    argv = sys.argv[1:]
    mode = argv.pop(0) if argv and argv[0] in ('--deps', '--args') else None
    vars = dict(a.split('=', 1) for a in argv if '=' in a)
    pos = [a for a in argv if '=' not in a]
    manifest = pos[0]
    vars.setdefault('DISK', os.path.splitext(os.path.basename(manifest))[0])
    disk = Disk(vars)
    disk.listing = bool(mode)
    disk.read(manifest)
    if mode == '--deps':
        print(' '.join(disk.deps))
        return
    image = pos[1]
    if not disk.label:
        fail(manifest, 'no label')
    kind = os.path.splitext(image)[1][1:].lower()
    args = ['-format', disk.label, kind, image] + disk.args
    if mode == '--args':
        print('\n'.join(args))
        return
    c1541 = vars.get('C1541', 'c1541')
    if os.path.exists(image):
        os.remove(image)
    dirsep = [sys.executable, os.path.join(HERE, 'dirsep.py'), image]
    if subprocess.run([c1541] + args, stdout=subprocess.DEVNULL).returncode:
        # (a full disk: each separator holds a block until dirsep frees
        # it; so again, freed after each, from the image as it was)
        os.remove(image)
        sep_at = [i + 3 for i in range(len(args) - 2) if args[i] == '-write'
                  and args[i + 2].endswith(',s') and args[i + 2][:-2] in disk.seps]
        start = 0
        for end in sep_at + ([len(args)] if sep_at[-1:] != [len(args)] else []):
            head = args[:4] if start == 0 else ['-attach', image]
            subprocess.run([c1541] + head + args[max(start, 4):end],
                           check=True, stdout=subprocess.DEVNULL)
            if end in sep_at:
                subprocess.run(dirsep + [args[end - 1][:-2]], check=True)
            start = end
    elif disk.seps:
        subprocess.run(dirsep + disk.seps, check=True)
    out = subprocess.run([c1541, '-attach', image, '-list'], capture_output=True,
                         text=True).stdout
    free = [l for l in out.splitlines() if 'blocks free' in l]
    print(f'{image}: {free[-1].strip() if free else "?"}')


if __name__ == '__main__':
    main()
