#!/usr/bin/env python3
"""config.py - the build's options in a menu (`make config`; docs/BUILD.md).

Kept in config.mk at the repository's top, which the Makefile reads: only
what differs from the standard, as `NAME ?= VALUE`, so a setting given to
make (`make THEME=dark all`) or in the environment still wins. Not in git.

    config.py            the menu
    config.py --show     the settings, as text
    config.py --set NAME=VALUE ...   without the menu (empty: the standard)
"""
import curses, os, re, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FILE = os.path.join(ROOT, 'config.mk')

COLOURS = ('black white red cyan purple green blue yellow orange brown '
           'light-red dark-grey grey light-green light-blue light-grey').split()
ONOFF = [('1', 'yes'), ('0', 'no')]

# name, label, standard value, choices [(value, shown)] or a pattern for
# typed text, what is said about it
OPTIONS = [
    'Look',
    ('THEME', 'Theme', '',
     [('', "each program's own"), ('light', 'light'), ('dark', 'dark')],
     'The programs that can be light or dark are all built so. Standard: '
     'most are light, ALARM CLOCK is dark.'),
    ('TITLE_COLOR', 'Title bar colour', '',
     [('', "each program's own")] + [(str(i), c) for i, c in enumerate(COLOURS)],
     "The title bar in the programs that use the C64's own characters."),
    'Programs',
    ('FEEDBACK', 'Feedback line', '1', ONOFF,
     'C= + B, or a click on the @ in the corner: type a line about what is '
     'on the screen and send it. Without it every program is smaller.'),
    ('MP_VIS', 'MIDIPLAY: graphics', '1', ONOFF,
     'The bars, the piano roll and the notes on the staff. Without them '
     'MIDIPLAY is about 11 blocks smaller.'),
    ('DU_PROFILE', 'DISK UTILITY: PROFILE', '1', ONOFF,
     'The page that shows which commands a drive understands.'),
    ('VI128_SEARCH', 'VI128: searching', '1',
     [('0', 'text'), ('1', 'patterns'), ('2', 'full patterns')],
     'For / and :s. Text: only that. Patterns: . * [a-z] ^ $. Full: '
     "REGEX's engine, with groups, | + ? {n}; about 9 blocks larger."),
    ('UTC_OFFSET', "PLANETS: your clock's zone", '',
     [('', 'UTC')] + [(str(i), f'UTC{i:+d}') for i in range(-11, 15) if i],
     "How many hours the Ultimate's clock is ahead of world time: UTC+1 for "
     'Central European winter time. For where the planets are now.'),
    'System',
    ('DEV', 'Development build', '',
     [('', 'for the Ultimate only'), ('1', 'always'), ('0', 'never')],
     'With the crash dump and the test tools. Standard: only `make u64` and '
     '`make release` build it.'),
    ('OLD_TOOLS', 'Old test tools', '0', ONOFF,
     'U64PROBE and ULTSPEED on the diagnostics disk too: they have done '
     'their job. The tests still in use are always there.'),
    ('XDOS_REU', 'Memory expansion: partitions', '',
     r'[A-Z0-9]+ [0-9A-F]{2} [0-9A-F]{2}(,[A-Z0-9]+ [0-9A-F]{2} [0-9A-F]{2})*',
     'Name, first and last bank, with commas between: XDOS 07 07,RAMDISK 00 '
     '03. Empty: XDOS has the top two banks. (docs/XDOS.md)'),
    'Ultimate 64',
    ('U64_HOST', 'Its address', '', r'[A-Za-z0-9][A-Za-z0-9.\-]*',
     'A number (192.168.x.y) or a name: then `make u64` and `make release` '
     'need nothing in front.'),
    ('U64_DIR', 'Folder for the disks', '/SD/RUN64', r'(/[A-Za-z0-9._\-]+)+',
     'Where `make u64` puts the disk images on the Ultimate.'),
    ('U64_ASSIGNS', 'Assigns set at start', '',
     r'[A-Z]{1,4}: ?[^,]+(, ?[A-Z]{1,4}: ?[^,]+)*',
     'What `make u64-install` presets: GAM: 10://GAMES/, PIC: 10://PICS/. '
     'Those left out: LNG:, run64\'s demos and games, and the folders DEMOS, GAMES and '
     'PICTURES beside run64\'s when they are there. (docs/PLACES.md)'),
    ('U64_TESTS', 'Tests started from here', '0', ONOFF,
     'Whether `make netspeed-run`, and an agent working on run64, may start '
     'programs on the C64, type on it and read its screen. That resets it.'),
]
OPTS = [o for o in OPTIONS if isinstance(o, tuple)]
BY_NAME = {o[0]: o for o in OPTS}


def load():
    v = {o[0]: o[2] for o in OPTS}
    if os.path.exists(FILE):
        for line in open(FILE):
            m = re.match(r'(\w+)\s*\?=\s*(.*?)\s*$', line)
            if m and m[1] in v:
                v[m[1]] = m[2]
    return v


def save(v):
    lines = ['# made by `make config` (tools/config.py); only what is not standard\n']
    for n, _, std, *_ in OPTS:
        if v[n] != std:
            lines.append(f'{n} ?= {v[n]}\n')
            if n in ('U64_HOST', 'U64_TESTS'):
                lines.append(f'export {n}\n')
    if len(lines) > 1:
        open(FILE, 'w').write(''.join(lines))
    elif os.path.exists(FILE):
        os.remove(FILE)


def check(name, value):
    """the value as it is kept, or None: not possible"""
    _, _, std, kind, _ = BY_NAME[name]
    if isinstance(kind, list):
        return value if value in [c for c, _ in kind] else None
    value = value.strip()
    if name == 'XDOS_REU':
        value = value.upper()
    if value == '':
        return std
    return value if re.fullmatch(kind, value) else None


def shown(o, value):
    if isinstance(o[3], list):
        return dict(o[3]).get(value, value)
    return value or '-'


def wrap(text, width):
    out = ['']
    for w in text.split():
        if out[-1] and len(out[-1]) + 1 + len(w) > width:
            out.append('')
        out[-1] += (' ' if out[-1] else '') + w
    return out


class Menu:
    def __init__(self, scr):
        self.scr, self.v = scr, load()
        self.kept = dict(self.v)
        self.sel, self.top, self.msg = 0, 0, ''
        curses.curs_set(0)
        self.bar = self.hot = curses.A_REVERSE
        self.head = self.new = curses.A_BOLD
        if curses.has_colors():
            curses.start_color()
            curses.use_default_colors()
            curses.init_pair(1, curses.COLOR_WHITE, curses.COLOR_BLUE)
            curses.init_pair(2, curses.COLOR_BLACK, curses.COLOR_CYAN)
            curses.init_pair(3, curses.COLOR_BLUE, -1)
            curses.init_pair(4, curses.COLOR_GREEN, -1)
            self.bar = curses.color_pair(1) | curses.A_BOLD
            self.hot = curses.color_pair(2)
            self.head = curses.color_pair(3) | curses.A_BOLD
            self.new = curses.color_pair(4) | curses.A_BOLD

    def put(self, y, x, text, attr=0):
        h, w = self.scr.getmaxyx()
        if 0 <= y < h and x < w:
            try:
                self.scr.addnstr(y, x, text, w - x, attr)
            except curses.error:        # (the last cell)
                pass

    def draw(self):
        h, w = self.scr.getmaxyx()
        self.scr.erase()
        release = open(os.path.join(ROOT, 'RELEASE')).read().strip()
        self.put(0, 0, f' run64 {release}: build options'.ljust(w), self.bar)
        rows = []                       # (option's number or None, heading)
        i = 0
        for o in OPTIONS:
            if isinstance(o, str):
                if rows:
                    rows.append((None, ''))
                rows.append((None, o))
            else:
                rows.append((i, o))
                i += 1
        room = max(1, h - 8)
        at = next(k for k, r in enumerate(rows) if r[0] == self.sel)
        self.top = min(self.top, max(0, at - 1))
        self.top = max(self.top, at - room + 1)
        self.y0 = 2
        self.lines = {}
        for y, (k, o) in enumerate(rows[self.top:self.top + room], self.y0):
            if k is None:
                self.put(y, 2, o, self.head)
                continue
            self.lines[y] = k
            val = self.v[o[0]]
            mark = '*' if val != o[2] else ' '
            text = shown(o, val)
            if isinstance(o[3], list) and k == self.sel:
                text = f'< {text} >'
            line = f' {mark} {o[1]:<30} {text}'
            if k == self.sel:
                self.put(y, 3, line.ljust(max(0, w - 6)), self.hot)
            else:
                self.put(y, 3, line, self.new if val != o[2] else 0)
        o = OPTS[self.sel]
        for n, l in enumerate(wrap(o[4], max(20, w - 6))[:3]):
            self.put(h - 5 + n, 3, l)
        keys = ' arrows choose, change  RETURN type  S save  B build  R standard  Q quit'
        if self.msg:
            keys = ' ' + self.msg
        elif self.v != self.kept:
            keys = keys.replace('S save', 'S save *')
        self.put(h - 1, 0, keys.ljust(w), self.bar)
        self.scr.refresh()

    def step(self, d):
        n, _, _, kind, _ = OPTS[self.sel]
        if not isinstance(kind, list):
            return self.type() if d > 0 else None
        vals = [c for c, _ in kind]
        i = vals.index(self.v[n]) if self.v[n] in vals else 0
        self.v[n] = vals[(i + d) % len(vals)]

    def type(self):
        n, label, _, kind, _ = OPTS[self.sel]
        if isinstance(kind, list):
            return self.step(1)
        h, w = self.scr.getmaxyx()
        text = self.v[n]
        curses.curs_set(1)
        while True:
            ask = f' {label}: '
            view = text[-max(1, w - len(ask) - 2):]
            self.put(h - 1, 0, (ask + view).ljust(w), self.hot)
            self.scr.move(h - 1, min(w - 1, len(ask + view)))
            k = self.scr.getch()
            if k in (10, 13, curses.KEY_ENTER):
                got = check(n, text)
                if got is not None:
                    self.v[n] = got
                    break
                self.put(h - 1, 0, ' Not possible: see the lines above. Any key.'.ljust(w), self.bar)
                self.scr.getch()
            elif k == 27:
                break
            elif k in (8, 127, curses.KEY_BACKSPACE):
                text = text[:-1]
            elif k == 21:               # CTRL + U: empty
                text = ''
            elif 32 <= k < 127:
                text += chr(k)
        curses.curs_set(0)

    def run(self):
        """what to do after: None, or 'all' to build"""
        while True:
            self.draw()
            self.msg = ''
            k = self.scr.getch()
            c = chr(k).lower() if 0 < k < 256 else ''
            if k == curses.KEY_UP or c == 'k':
                self.sel = (self.sel - 1) % len(OPTS)
            elif k == curses.KEY_DOWN or c == 'j':
                self.sel = (self.sel + 1) % len(OPTS)
            elif k == curses.KEY_HOME:
                self.sel = 0
            elif k == curses.KEY_END:
                self.sel = len(OPTS) - 1
            elif k == curses.KEY_LEFT:
                self.step(-1)
            elif k == curses.KEY_RIGHT or c == ' ':
                self.step(1)
            elif k in (10, 13, curses.KEY_ENTER):
                self.type()
            elif c == 'r':
                self.v[OPTS[self.sel][0]] = OPTS[self.sel][2]
            elif c in ('s', 'b'):
                save(self.v)
                self.kept = dict(self.v)
                if c == 'b':
                    return 'all'
                self.msg = 'Saved in config.mk. B builds, Q quits.'
            elif c == 'q' or k == 27:
                if self.v == self.kept:
                    return None
                self.msg = 'Save the changes? Y yes, N no, any other key: back'
                self.draw()
                c = self.scr.getch()
                self.msg = ''
                if c in (ord('y'), ord('Y')):
                    save(self.v)
                    return None
                if c in (ord('n'), ord('N')):
                    return None


def main():
    if sys.argv[1:2] == ['--set']:
        v = load()
        for a in sys.argv[2:]:
            n, eq, x = a.partition('=')
            if n not in v or not eq:
                sys.exit(f'config.py: {a}: not an option (' + ', '.join(v) + ')')
            got = check(n, x if x or isinstance(BY_NAME[n][3], str) else BY_NAME[n][2])
            if got is None:
                sys.exit(f'config.py: {a}: not possible')
            v[n] = got
        save(v)
        return
    if sys.argv[1:] == ['--show']:
        v = load()
        for o in OPTS:
            print(('* ' if v[o[0]] != o[2] else '  ') + f'{o[1]:<30} {shown(o, v[o[0]])}')
        return
    if sys.argv[1:]:
        sys.exit(__doc__)
    if not (sys.stdin.isatty() and sys.stdout.isatty()):
        sys.exit('config.py: the menu needs a terminal (--show, --set NAME=VALUE without)')
    os.environ.setdefault('ESCDELAY', '25')
    if curses.wrapper(lambda scr: Menu(scr).run()):
        jobs = str(os.cpu_count() or 1)
        env = {k: x for k, x in os.environ.items() if k not in ('MAKEFLAGS', 'MAKELEVEL', 'MFLAGS')}
        print(f'make -j{jobs} all', flush=True)
        sys.exit(subprocess.call(['make', '-j' + jobs, 'all'], cwd=ROOT, env=env))


if __name__ == '__main__':
    main()
