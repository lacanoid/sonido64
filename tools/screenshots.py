#!/usr/bin/env python3
"""screenshots.py: docs/SCREENSHOTS.md, a picture of every program.

    screenshots.py [NAME ...]   take the pictures (all, or those named) in
                                VICE into docs/img/programs, then the page
    screenshots.py --page       the page alone

The disks are build/'s (make all lessons cli diag midi languages c128
cart); each run has its own copy. JOBS VICEs at a time (5; docs/VICE.md),
about 40 seconds each. A program is one line of SHOTS below: its group,
its picture's name, title, page, a line about it, then how the picture is
taken: the disk, how it starts (cli: a line typed in CLI; basic: LOAD and
RUN; the cartridges), and vicetest.py's steps after it.
"""
import concurrent.futures as cf, os, re, shutil, subprocess, sys, tempfile
import oldshots

TOP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(TOP, 'docs/img/programs')
VICE = os.environ.get('VICE', '/Applications/vice-x86-64-sdl2-3.10/bin')
DOWN, STOP = r'\x11', r'\x03'

G1, G2, G3, G4, G5, G6, G7, G8 = (
    'Shells and starting', 'Sound and music', 'Apps', 'Languages', 'Made with the languages',
    'Demos and a game', 'Commands', 'Diagnostics')
G9 = 'C128 mode'
SHOTS = [
    # group, name, title, page, words, disk, start, steps
    (G1, 'bench', 'Bench', 'MINIBENCH.md', 'the file list, where most things start', 'main', 'basic:RUN64', 'wait 16'),
    (G1, 'desk', 'DESK', 'DESK.md', 'icons on pages, as Workbench', 'main', 'cli:DESK', 'wait 12'),
    (G1, 'cli', 'CLI', 'CLI.md', "a command line with AmigaDOS's commands", 'main', 'cli:DIR *.R64', 'wait 8'),
    (G1, 'imon', 'imon', 'CLI.md#imon', 'the small command line', 'main', 'basic:IMON', 'wait 5;key ?\\r;wait 3'),
    (G1, 'kick64', 'KICK64', 'CARTRIDGE.md', 'the boot cartridge: what every drive can start', 'main', 'kick64', 'wait 1;key X;wait 7'),
    (G1, 'installer', 'INSTALLER', 'INSTALL.md', 'run64 to a folder of a big drive', 'main', 'cli:INSTALLER', 'wait 10'),

    (G2, 'kling', 'KLING', 'SPEC.md', 'the sound effect editor, where run64 began', 'main', 'cli:KLING GAME.SN64', 'wait 14'),
    (G2, 'klang', 'KLANG', 'KLANG.md', 'the instrument editor', 'main', 'cli:KLANG', 'wait 14'),
    (G2, 'midiplay', 'MIDIPLAY', 'MIDI.md', 'plays MIDI files, notes on staves', 'main', 'cli:MIDIPLAY PRELUDE.MID', 'wait 24'),
    (G2, 'orgel', 'ORGEL', 'ORGEL.md', 'the C64 as a live instrument', 'main', 'cli:ORGEL WALTZ.ORG64', 'wait 16'),
    (G2, 'harmonix', 'HARMONIX', 'HARMONIX.md', 'a synthesizer of harmonics', 'main', 'cli:HARMONIX COMET.HAR64', 'wait 16'),
    (G2, 'drum', 'DRUM', 'DRUM.md', 'a drum machine: design your own drums', 'main', 'cli:DRUM CLUB.DRM64', 'wait 14'),
    (G2, 'cards', 'CARDS', 'CARDS.md', '40 music lessons, played as a game', 'lessons', 'basic:CARDS.R64', 'wait 12'),
    (G2, 'deepnote', 'DEEPNOTE', 'DEEPNOTE.md', 'the deep note on every SID', 'main', 'cli:DEEPNOTE', 'wait 8;key P;wait 14'),

    (G3, 'txed64', 'TXED64', 'EDITOR.md', 'the text and BASIC editor', 'main', 'cli:TXED64 README.TXT,U', 'wait 14'),
    (G3, 'read', 'READ', 'READ.md', 'the text reader, with links', 'main', 'cli:READ CLI.MD', 'wait 14'),
    (G3, 'calc', 'CALC', 'CALC.md', 'an RPN calculator you can program', 'main', 'cli:CALC', 'wait 10;key 355\\r;wait .5;key 113/;wait 2'),
    (G3, 'alarmclock', 'ALARM CLOCK', 'CLI.md#commands', 'clock, stopwatch, timer, alarm; six faces', 'main', 'cli:ALARMCLOCK', 'wait 12'),
    (G3, 'clockanalog', 'ALARM CLOCK, analog', 'CLI.md#commands', 'one of its other faces', 'main', 'cli:ALARMCLOCK', 'wait 12;key A;wait 3'),
    (G3, 'keycaps', 'KEYCAPS', 'CLI.md#commands', 'what every key types', 'main', 'cli:KEYCAPS', 'wait 10'),
    (G3, 'diskutil', 'DISKUTIL', 'DISKUTIL.md', 'the disk app: format, check, copy, repair', 'main', 'cli:DISKUTIL', 'wait 14'),
    (G3, 'prefs', 'PREFS', 'PREFERENCES.md', "the system's preferences", 'main', 'cli:PREFS', 'wait 10'),
    (G3, 'sysinfo', 'SYSINFO', 'SYSINFO.md', 'what is this machine?', 'main', 'cli:SYSINFO', 'wait 12'),
    (G3, 'tasks', 'TASKS', 'SUSPEND.md#the-list-tasks-bench-cli', 'programs put aside, to go on with later', 'main', 'cli:XDOS64', 'wait 9;key TASKS\\r;wait 10'),
    (G3, 'languages', 'LANGUAGES', 'INSTALL.md#beside-the-images', 'the programming languages, to start one', 'main', 'cli:LANGUAGES', 'wait 8'),
    (G3, 'getinfo', 'GETINFO', 'MINIBENCH.md#the-file-menu', "a file's type, letters and lines", 'main', 'cli:GETINFO KLING.R64', 'wait 10'),
    (G3, 'choose', 'CHOOSE', 'GUI.md#choosing-a-file', 'the file chooser every app uses', 'main', 'cli:CHOOSE', 'wait 8'),
    (G3, 'palette', 'PALETTE', 'PALETTE.md', "the Ultimate 64's colours", 'main', 'cli:PALETTE', 'wait 10'),
    (G3, 'netutil', 'NETUTIL', 'NETUTIL.md', 'the network, through an Ultimate', 'main', 'cli:NETUTIL', 'wait 10'),
    (G3, 'checklist', 'CHECKLIST', 'CHECKLIST.md', 'a list to tick off', 'diag', 'cli:CHECKLIST', 'wait 12'),

    (G4, 'fortran', 'FORTRAN', 'languages/FORTRAN.md', 'compiled, with REAL and COMPLEX', 'lang1', 'cli:FORTRAN', 'wait 9;key LOAD"FUNCS"\\r;wait 5;key LIST\\r;wait 4'),
    (G4, 'cobol', 'COBOL', '../languages/cobol/README.md', 'compiled, with files and pictures', 'lang1', 'cli:COBOL', 'wait 9;key LOAD"HELLO"\\r;wait 5;key LIST\\r;wait 3;key RUN\\r;wait 5'),
    (G4, 'xbase', 'XBASE', 'languages/XBASE.md', 'tables, as in dBASE', 'lang1', 'cli:XBASE', 'wait 9;key USE FRIENDS\\r;wait 3;key BROWSE\\r;wait 4'),
    (G4, 'cbasic', 'CBASIC', 'languages/CBASIC.md', 'BASIC V2, compiled', 'lang1', 'cli:CBASIC', 'wait 9;key LOAD"NAMES"\\r;wait 5;key LIST\\r;wait 3;key RUN\\r;wait 5'),
    (G4, 'apl', 'APL', '../languages/apl/README.md', 'with its own characters', 'lang2', 'cli:APL STATS', 'wait 20;key \x93)LIST\\r;wait 4;key )RUN\\r;wait 4;key )KEYS\\r;wait 4'),
    (G4, 'aljabr', 'ALJABR64', 'languages/ALJABR64.md', 'algebra: solves, derives, factors', 'lang2', 'cli:ALJABR', 'wait 12;key A;wait 1;key X^2-5*X+6=0\\r;wait 3;key V;wait 4'),
    (G4, 'forth', 'FORTH', 'languages/FORTH.md', 'interactive, and compiled to machine code', 'lang2', 'cli:FORTH TABLES', 'wait 16;key LIST\\r;wait 3;key RUN\\r;wait 5'),
    (G4, 'masm64', 'MASM64', 'languages/ASSEMBLER.md', 'an assembler that knows every name', 'lang2', 'cli:MASM64', 'wait 9;key LOAD"HELLO"\\r;wait 5;key LIST\\r;wait 3;key RUN\\r;wait 5'),
    (G4, 'snobol', 'SNOBOL', 'languages/SNOBOL.md', 'patterns in text', 'lang2', 'cli:SNOBOL', 'wait 9;key LOAD"HELLO"\\r;wait 5;key LIST\\r;wait 3;key RUN\\r;wait 4'),
    (G4, 'prolog', 'PROLOG', 'languages/PROLOG.md', 'facts, rules and questions', 'lang2', 'cli:PROLOG', 'wait 9;key LOAD"FAMILY"\\r;wait 5;key LIST\\r;wait 4'),

    (G5, 'mandel', 'MANDEL', 'languages/FORTRAN.md', 'in FORTRAN', 'lang1', 'cli:MANDEL.R64', 'wait 8;warp 1;wait 20;warp 0;wait 1'),
    (G5, 'breakout', 'BREAKOUT', 'languages/FORTRAN.md', 'in FORTRAN', 'lang1', 'cli:BREAKOUT.R64', 'wait 12'),
    (G5, 'lander', 'LANDER', 'languages/FORTH.md', 'in FORTH', 'lang2', 'cli:LANDER.R64', 'wait 12;key  ;wait 2'),
    (G5, 'logo', 'LOGO', 'FORTH.md#logo', "in FORTH, after Commodore's", 'lang2', 'cli:LOGO.R64', 'wait 10;key REPEAT 12 [REPEAT 4 [FD 40 RT 90] RT 30]\\r;wait 9'),
    (G5, 'sky', 'SKY', '../languages/apl/README.md', 'in APL', 'lang2', 'cli:SKY.R64', 'wait 14'),
    (G5, 'shop', 'SHOP', '../languages/cobol/README.md', 'in COBOL', 'lang1', 'cli:SHOP.R64', 'wait 12'),

    (G6, 'boxes', 'BOXES', 'CLI.md#commands', "boxes, as the Amiga's", 'main', 'cli:BOXES', 'wait 12'),
    (G6, 'lissajous', 'LISSAJOUS', 'CLI.md#commands', 'balls on a curve, each with its sound', 'main', 'cli:LISSAJOUS', 'wait 12'),
    (G6, 'balls', 'BALLS', 'CLI.md#commands', 'bouncing balls, and balloons', 'main', 'cli:BALLS', 'wait 12'),
    (G6, 'puzzle', 'PUZZLE', 'CLI.md#commands', 'the 15 puzzle, with pictures', 'main', 'cli:PUZZLE', 'wait 12'),
    (G6, 'planets', 'PLANETS', 'CLI.md#commands', 'where the planets are now', 'cli', 'cli:PLANETS', 'wait 12'),
    (G6, 'raster', 'RASTER', 'RASTER.md', 'display lists: one interrupt, many effects', 'cli', 'cli:RASTER', 'wait 12'),

    (G7, 'info', 'INFO', 'CLI.md#commands', 'the machine, in text', 'main', 'cli:INFO', 'wait 10'),
    (G7, 'pip', 'PIP', 'PIP.md', 'copies, prints, dumps, lists', 'main', 'cli:PIP GAME.SN64 /H', 'wait 7'),
    (G7, 'dup', 'DUP', 'DUP.md', 'the disk tool', 'main', 'cli:DUP CHECK', 'wait 14'),
    (G7, 'assign', 'ASSIGN', 'FILEAPI.md', 'names for drives and folders', 'main', 'cli:XDOS64', 'wait 9;key ASSIGN M: 8:\\r;wait 5;key ASSIGN\\r;wait 5'),
    (G7, 'clip', 'CLIP', 'CLIPBOARD.md', 'the clipboard', 'main', 'cli:CLIP "HELLO FROM RUN64"', 'wait 6;key CLIP\\r;wait 5'),
    (G7, 'patch64', 'PATCH64', 'PATCH64.md', 'the ROMs in RAM, patched', 'main', 'cli:PATCH64', 'wait 8'),
    (G7, 'updatedb', 'UPDATEDB', 'CLI.md#commands', "Bench's list of apps, made again", 'main', 'cli:UPDATEDB', 'wait 25'),
    (G7, 'xdos64', 'XDOS64', 'XDOS.md', 'the core, put in place', 'main', 'cli:XDOS64', 'wait 9'),

    (G8, 'ishowspeed', 'ISHOWSPEED', 'ISHOWSPEED.md', 'how fast is this disk?', 'diag', 'cli:ISHOWSPEED', 'wait 12'),
    (G8, 'uilab', 'UILAB', 'GUI.md', 'where GUI ideas are tried', 'diag', 'cli:UILAB', 'wait 12'),
    (G8, 'uilab_widgets', 'UILAB, WIDGETS', 'GUI.md', "the sound programs' controls", 'diag', 'cli:UILAB', 'wait 12;key W;wait 3'),
    (G8, 'regex', 'REGEX', 'REGEX.md', 'regular expressions, tested', 'diag', 'cli:REGEX', 'wait 12'),
    (G8, 'scrtest', 'SCREEN, SCRTEST', 'CONSOLE.md', 'BASIC on a bitmap, any ink on any paper', 'diag', 'cli:SCREEN BITMAP', 'wait 7;key SCRTEST C\\r;wait 9'),

    (G9, 'kick128', 'KICK128', 'CARTRIDGE.md#kick128-kick64-as-a-c128-function-rom-built', "the C128's boot cartridge", 'c128', 'kick128', 'wait 9'),
    (G9, 'cli128', 'CLI128', 'C128.md#c128-mode-built', 'the command line in C128 mode', 'c128', 'c128:CLI128', 'wait 5;key HELP\\r;wait 6'),
    (G9, 'vi128', 'VI128', 'VI128.md', 'vi, in 80 columns', 'c128', 'c128v:VI128', 'wait 8;key :E CLI.MD\\r;wait 6'),
    (G9, 'prefs128', 'PREFS128', 'C128.md', 'the preferences in C128 mode', 'c128', 'c128:PREFS128', 'wait 6'),
]


def run(s, tmp):
    _, name, _, _, _, disk, start, steps = s
    img = {'main': 'sonido64'}.get(disk, disk) + '.d81'
    copy = os.path.join(tmp, name + '.d81')
    shutil.copy(os.path.join(TOP, 'build', img), copy)
    png = os.path.join(OUT, name + '.png')
    kind, _, what = start.partition(':')
    drive = f'-drive8type,1581,+drive8truedrive,-trapdevice8,-8,{copy}'
    opt = f'pal,nowait,rom,-warp,-reu,-reusize,512,{drive}'
    exe, shot = 'x64sc', 'png'
    if kind == 'cli':
        pre = rf'wait 7;idle;key LOAD"CLI",8\r;wait 5;idle;key RUN\r;wait 9;idle;key \x93{what}\r;'
    elif kind == 'basic':
        pre = rf'wait 7;idle;key LOAD"{what}",8\r;wait 5;idle;key \x93RUN\r;'
    elif kind == 'kick64':
        crt = os.path.join(tmp, 'k.crt'); shutil.copy(os.path.join(TOP, 'build/kick64.crt'), crt)
        opt += f',-cartcrt,{crt}'; opt = opt.replace('-reu,-reusize,512,', ''); pre = ''
    else:
        exe = 'x128'; opt = f'pal,nowait,rom,-warp,{drive}'
        if kind == 'kick128':
            rom = os.path.join(tmp, 'k.bin'); shutil.copy(os.path.join(TOP, 'build/kick128.bin'), rom)
            opt += f',-40col,-intfrom,{rom},-intfunc,1'; pre = ''
        else:
            if kind == 'c128v': opt += ',-80col'; shot = 'pngv'
            else: opt += ',-40col'
            pre = rf'wait 6;key LOAD"{what}",8\r;wait 6;key RUN\r;'
    r = subprocess.run(['python3', '-u', os.path.join(TOP, 'tools/vicetest.py'), os.path.join(VICE, exe),
                        'build/hello.prg', '-', opt, f'{pre}{steps};{shot} {tmp}/{name}.png'],
                       cwd=TOP, stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=150)
    if os.path.exists(f'{tmp}/{name}.png'):
        oldshots.keep(name)             # (an earlier release's: into docs/img/old)
        shutil.move(f'{tmp}/{name}.png', png)
    else: return f'{name}: no picture: {(r.stdout + r.stderr).strip()[-200:]}'
    return f'{name}: taken'


def page():
    w = ['# Screenshots', '',
         'Every program of run64 on its screen, taken in VICE (`make screenshots`, `tools/screenshots.py`). '
         'A name leads to its page; what each one does in more words: [the programs](README.md#the-programs), '
         '[the features](FEATURES.md).', '']
    groups = list(dict.fromkeys(s[0] for s in SHOTS))
    anchor = lambda g: re.sub(r'[^a-z0-9 -]', '', g.lower()).replace(' ', '-')
    w += [' · '.join(f'[{g}](#{anchor(g)})' for g in groups), '']
    for g in groups:
        w += [f'## {g}', '', '<table>']
        row = [s for s in SHOTS if s[0] == g and os.path.exists(os.path.join(OUT, s[1] + '.png'))]
        for i in range(0, len(row), 2):
            w.append('<tr>')
            for _, name, title, link, words, *_ in row[i:i + 2]:
                w.append(f'<td width="50%" valign="top"><a href="img/programs/{name}.png"><img src="img/programs/{name}.png" '
                         f'alt="{title}: {words}" width="400"{' height="269"' if name == 'vi128' else ''}></a><br><b><a href="{link}">{title}</a></b>: {words}</td>')
            w.append('</tr>')
        w += ['</table>', '']
    open(os.path.join(TOP, 'docs/SCREENSHOTS.md'), 'w').write('\n'.join(w))


def main():
    args = sys.argv[1:]
    if args != ['--page']:
        os.makedirs(OUT, exist_ok=True)
        todo = [s for s in SHOTS if not args or s[1] in args]
        with tempfile.TemporaryDirectory(prefix='shots') as tmp, cf.ThreadPoolExecutor(int(os.environ.get('JOBS', 5))) as ex:
            for r in ex.map(lambda s: run(s, tmp), todo): print(r, flush=True)
    page()
    oldshots.page()


main()
