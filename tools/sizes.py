#!/usr/bin/env python3
"""Write docs/SIZES.md: the sizes of the programs, of Minibench's build
options, and of the modules (the launcher, the font, the Ultimate library
and its routines). Run after make (make sizes): the programs are read from
build/, Minibench's variants are assembled into build/sizes/.
"""
import os, re, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
B = os.path.join(ROOT, 'build')
V = os.path.join(B, 'sizes')
os.makedirs(V, exist_ok=True)

def segs(mapfile):
    """{segment: (start, size)} from an ld65 map"""
    s, out = open(mapfile).read(), {}
    part = s[s.index('Segment list:'):s.index('Exports list')]
    for m in re.finditer(r'^(\w+)\s+([0-9A-F]{6})\s+([0-9A-F]{6})\s+([0-9A-F]{6})', part, re.M):
        out[m.group(1)] = (int(m.group(2), 16), int(m.group(4), 16))
    return out

def labels(lbl):
    out = {}
    for line in open(lbl):
        _, a, n = line.split()
        out[n.lstrip('.')] = int(a, 16)
    return out

def blocks(n):
    return -(-n // 254)

def mb(name, defs):
    """Minibench assembled with these settings: (file size, map)"""
    o, prg, mp = (os.path.join(V, name + x) for x in ('.o', '.prg', '.map'))
    d = sum((['-D', f'{k}={v}'] for k, v in defs.items()), [])
    subprocess.run(['ca65', '-I', 'mb', '-I', 'common', '--bin-include-dir', 'data/fonts'] + d
                   + ['-o', o, 'mb/mb64.s'], cwd=ROOT, check=True)
    subprocess.run(['ld65', '-C', 'mb/mb64.cfg', '-m', mp, '-o', prg, o], cwd=ROOT, check=True)
    return os.path.getsize(prg), segs(mp)

out = []
w = out.append
w('# Sizes')
w('')
w('The sizes of the programs, of Minibench\'s build options, and of the modules they are made of. '
  'Made by `tools/sizes.py` (`make sizes`) from the build; written again with every run, so do not edit it by hand.')
w('')
w('Bytes in the file (with the 2-byte load address); blocks on a 1541 (254 bytes each). '
  'In memory: the program\'s code and data from $0801 (the file, without what it copies elsewhere), '
  'then what it uses besides: BSS (variables, buffers) and parts copied away at the start.')
w('')

# --- the programs
w('## The programs')
w('')
w('| Program | Bytes | Blocks | What |')
w('| --- | ---: | ---: | --- |')
progs = [('mb64u', 'Minibench, the Ultimate library built in (the first file on the disk)'),
         ('mb64', 'Minibench, the Ultimate library from xdos64'),
         ('mb64m', 'Minibench in the ROM font, the library from xdos64'),
         ('sonido64', 'the effect editor'),
         ('imon', 'the command-line shell'),
         ('amon', 'imon with defined commands, and xdos64\'s REU part'),
         ('choose', 'the file chooser command'),
         ('info', 'the system report'),
         ('clock', 'a clock, a stopwatch and a timer'),
         ('boxes', 'a demo: boxes as fast as possible'),
         ('uilab', 'a demo: GUI ideas (controls, bars, dialogs, menus, pop-ups, skins)'),
         ('planets', 'a demo: the planets, the moon, the earth now'),
         ('xdos64', 'the core: the nucleus, the Ultimate library and its stub'),
         ('txed64', 'the text and BASIC editor'),
         ('checklist', 'a checklist: the RELEASE lists (font at $2000 included)'),
         ('ishowspeed', 'the disk speed measurer (font at $2000 included)')]
for p, what in progs:
    n = os.path.getsize(os.path.join(B, p + '.prg'))
    w(f'| {p.upper()} | {n} | {blocks(n)} | {what} |')
w('')

# --- Minibench's options
w('## Minibench\'s build options')
w('')
w('The settings in `mb/config.inc` ([MINIBENCH.md](MINIBENCH.md)): `MB_ROMFONT` (1: the ROM font), '
  '`MB_DRIVE_U` (0: no drive U), `MB_ULT_BUILTIN` (1: the Ultimate library built in). '
  'The font is in the file and copied to $3800 at the start.')
w('')
w('| Build | ROMFONT | DRIVE_U | ULT_BUILTIN | Bytes | Blocks | Code + data | Font | BSS |')
w('| --- | :---: | :---: | :---: | ---: | ---: | ---: | ---: | ---: |')
variants = [('mb64u', 0, 1, 1), ('mb64', 0, 1, 0), ('mb64m', 1, 1, 0),
            ('', 0, 0, 1), ('', 0, 0, 0), ('', 1, 0, 0), ('', 1, 1, 1)]
res = {}
for name, rf, du, ub in variants:
    n, sg = mb(f'mb_{rf}{du}{ub}', {'MB_ROMFONT': rf, 'MB_DRIVE_U': du, 'MB_ULT_BUILTIN': ub})
    res[(rf, du, ub)] = (n, sg)
    code = sum(sg[k][1] for k in ('EXEHDR', 'CODE', 'RODATA', 'DATA') if k in sg)
    font = sg.get('FONT', (0, 0))[1]
    w(f'| {name.upper() or "—"} | {rf} | {du} | {ub} | {n} | {blocks(n)} | {code} | {font} | {sg["BSS"][1]} |')
w('')
d = lambda a, b: res[a][0] - res[b][0]
w('What each option costs in the file, from the table:')
w('')
w(f'- The Ultimate library built in: {d((0,1,1),(0,1,0))} bytes (mb64u against mb64).')
w(f'- Drive U (its screens, keys and commands, `mb/ufs.inc`): {d((0,1,0),(0,0,0))} bytes with the library from xdos64, '
  f'{d((0,1,1),(0,0,1))} with it built in.')
w(f'- chars14_mac against the ROM font: {d((0,1,0),(1,1,0))} bytes (the font, 2048, less the PETSCII stand-ins).')
w('')

# --- modules
x = segs(os.path.join(B, 'xdos64.map'))
L = labels(os.path.join(B, 'xdos64.lbl'))
w('## Modules')
w('')
w('| Module | Bytes | Where it runs | In |')
w('| --- | ---: | --- | --- |')
w(f'| the shells\' launcher (`common/launcher.inc`) | {x["LAUNCH"][1]} | $0334 (tape buffer) or $CF09 (the nucleus) | every shell, xdos64 |')
Q = labels(os.path.join(B, 'clock.lbl')), labels(os.path.join(B, 'sonido64.lbl'))
w(f'| the start and quit routine (`common/app.inc`: `sys_init`, `sys_quit`, `sys_back`) | {Q[0]["quit_end"] - Q[0]["sys_init"]} (16 in BSS); {Q[1]["quit_end"] - Q[1]["sys_init"]} with a zero-page range and a hook (Sonido64) | in the program | Sonido64, Minibench, CHOOSE, CLOCK, BOXES, PLANETS, UILAB, LISSAJOUS, BALLS, PUZZLE, KEYS |')
U = labels(os.path.join(B, 'uilab.lbl'))
fxe = ', '.join(f'{e} {U["fx_" + e + "_end"] - U["fx_" + e]}' for e in ('zoom', 'fade', 'blinds', 'dissolve', 'tv'))
fxe += f', the two slides {U["fx_skeep"] - U["fx_slide"]}, their REU part {U["fx_slide_end"] - U["fx_skeep"]} and its pages found {U["fx_reu_end"] - U["fx_reu"]}'
w(f'| transitions (`common/fx.inc`): the frame loop, the rectangle and the screen fill; each effect | {U["fx_core_end"] - U["fx_run"]}; {fxe} ({U["fx_bss_end"] - U["fx_dir"]} in BSS, all built) | in the program | UILAB |')
w(f'| pop-up menus, pull-downs, select controls (`common/popup.inc`) | {U["pu_end"] - U["popup_ptr"]} ({U["pu_buf"] - U["pu_m"] + 256} in BSS, 256 of them the cells under a menu) | in the program | UILAB, CHECKLIST |')
w(f'| a dialog\'s frame (`common/frame.inc`) | {U["fr_end"] - U["frame"]} | in the program | UILAB |')
w(f'| an options dialog (`common/options.inc`) | {U["op_end"] - U["options"]} | in the program | UILAB |')
w(f'| the nucleus\'s head (signature, jumps) | {x["NUCHEAD"][1]} | $CF00 | xdos64 |')
w(f'| chars14_mac, the font | 2048 | $3800 | Sonido64, mb64, mb64u, CHOOSE |')
w(f'| the Ultimate library (`common/ult.inc`) | {x["ULTLIB"][1]} | $E000, under the KERNAL (xdos64); in the program (mb64u) | xdos64, mb64u |')
w(f'| its stub (`XU` and the bank switch) | {x["XSTUB"][1]} | $CDFE | xdos64 |')
w(f'| its exchange area | 469 | $CC00 | xdos64 (RAM, not in the file) |')
w('')

# routines of the library, by their labels in xdos64
lib0, libn = x['ULTLIB']
rs = sorted((a, n) for n, a in L.items() if lib0 <= a < lib0 + libn and not n.startswith('__') and '@' not in n)
group = {'uci_detect': 'interface', 'uci_cmd': 'interface', 'uci_answer': 'interface', 'uci_wait': 'interface', 'uci_wait_idle': 'interface',
         'uci_c_hwinfo': 'interface', 'ult_detect': 'interface', 'ult_stop': 'interface', 'ult_ok': 'interface',
         'ult_c': 'interface', 'ult_drive': 'mounting', 'ult_with': 'mounting', 'ult_mount': 'drive U',
         'ult_opendir': 'drive U', 'ult_cd': 'drive U', 'ult_up': 'drive U', 'ult_nameat': 'drive U',
         'ult_fatmnt': 'mounting from the IEC drive (3.15)', 'ult_rti': 'interface'}
w('The Ultimate library\'s routines (from xdos64\'s labels; the header, `XU`, the version and the table, first):')
w('')
w('| Routine | Bytes | For |')
w('| --- | ---: | --- |')
w(f'| (header, table) | {rs[0][0] - lib0} | |')
tot = {}
for i, (a, n) in enumerate(rs):
    end = rs[i + 1][0] if i + 1 < len(rs) else lib0 + libn
    g = group.get(n, '')
    tot[g] = tot.get(g, 0) + end - a
    w(f'| `{n}` | {end - a} | {g} |')
w('')
w('By what it is for: ' + ', '.join(f'{g or "other"} {n}' for g, n in tot.items()) + ' bytes.')
w('')
w('With a firmware whose software IEC drive browses folders and mounts images itself (`CD:folder`, `CD:image.d64`, '
  'as sd2iec and CMD drives do), drive U and its routines are not needed: the IEC drive is browsed like any other. '
  'What stays is the interface and the mounting on the Ultimate\'s own emulated drive (for programs that need a real 1541), '
  'and that only where it is wanted.')
w('')
open(os.path.join(ROOT, 'docs/SIZES.md'), 'w').write('\n'.join(out))
print('docs/SIZES.md written')
