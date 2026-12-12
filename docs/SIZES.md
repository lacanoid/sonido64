# Sizes

The sizes of the programs, of Minibench's build options, and of the modules they are made of. Made by `tools/sizes.py` (`make sizes`) from the build; written again with every run, so do not edit it by hand.

Bytes in the file (with the 2-byte load address); blocks on a 1541 (254 bytes each). In memory: the program's code and data from $0801 (the file, without what it copies elsewhere), then what it uses besides: BSS (variables, buffers) and parts copied away at the start.

## The programs

| Program | Bytes | Blocks | What |
| --- | ---: | ---: | --- |
| MB64U | 13784 | 55 | Minibench, the Ultimate library built in (the first file on the disk) |
| MB64 | 13199 | 52 | Minibench, the Ultimate library from xdos64 |
| MB64M | 11123 | 44 | Minibench in the ROM font, the library from xdos64 |
| SONIDO64 | 21414 | 85 | the effect editor |
| IMON | 1586 | 7 | the command-line shell |
| AMON | 5664 | 23 | imon with defined commands, and xdos64's REU part |
| CHOOSE | 4110 | 17 | the file chooser command |
| INFO | 3446 | 14 | the system report |
| CLOCK | 5852 | 24 | a clock, a stopwatch and a timer |
| BOXES | 2638 | 11 | a demo: boxes as fast as possible |
| UILAB | 16505 | 65 | a demo: GUI ideas (controls, bars, dialogs, menus, pop-ups, skins) |
| PLANETS | 11453 | 46 | a demo: the planets, the moon, the earth now |
| XDOS64 | 4790 | 19 | the core: the nucleus, the Ultimate library and its stub |
| TXED64 | 13397 | 53 | the text and BASIC editor |
| CHECKLIST | 17613 | 70 | a checklist: the RELEASE lists (font at $2000 included) |
| ISHOWSPEED | 13029 | 52 | the disk speed measurer (font at $2000 included) |

## Minibench's build options

The settings in `mb/config.inc` ([MINIBENCH.md](MINIBENCH.md)): `MB_ROMFONT` (1: the ROM font), `MB_DRIVE_U` (0: no drive U), `MB_ULT_BUILTIN` (1: the Ultimate library built in). The font is in the file and copied to $3800 at the start.

| Build | ROMFONT | DRIVE_U | ULT_BUILTIN | Bytes | Blocks | Code + data | Font | BSS |
| --- | :---: | :---: | :---: | ---: | ---: | ---: | ---: | ---: |
| MB64U | 0 | 1 | 1 | 13254 | 53 | 11016 | 2048 | 8896 |
| MB64 | 0 | 1 | 0 | 12669 | 50 | 10431 | 2048 | 8470 |
| MB64M | 1 | 1 | 0 | 10593 | 42 | 10403 | 0 | 8470 |
| — | 0 | 0 | 1 | 12055 | 48 | 9817 | 2048 | 8896 |
| — | 0 | 0 | 0 | 11358 | 45 | 9120 | 2048 | 8470 |
| — | 1 | 0 | 0 | 9282 | 37 | 9092 | 0 | 8470 |
| — | 1 | 1 | 1 | 11177 | 45 | 10987 | 0 | 8896 |

What each option costs in the file, from the table:

- The Ultimate library built in: 585 bytes (mb64u against mb64).
- Drive U (its screens, keys and commands, `mb/ufs.inc`): 1311 bytes with the library from xdos64, 1199 with it built in.
- chars14_mac against the ROM font: 2076 bytes (the font, 2048, less the PETSCII stand-ins).

## Modules

| Module | Bytes | Where it runs | In |
| --- | ---: | --- | --- |
| the shells' launcher (`common/launcher.inc`) | 205 | $0334 (tape buffer) or $CF09 (the nucleus) | every shell, xdos64 |
| the start and quit routine (`common/app.inc`: `sys_init`, `sys_quit`, `sys_back`) | 264 (16 in BSS); 291 with a zero-page range and a hook (Sonido64) | in the program | Sonido64, Minibench, CHOOSE, CLOCK, BOXES, PLANETS, UILAB, LISSAJOUS, BALLS, PUZZLE, KEYS |
| transitions (`common/fx.inc`): the frame loop, the rectangle and the screen fill; each effect | 315; zoom 285, fade 94, blinds 108, dissolve 113, tv 318, the two slides 195, their REU part 364 and its pages found 178 (63 in BSS, all built) | in the program | UILAB |
| pop-up menus, pull-downs, select controls (`common/popup.inc`) | 886 (283 in BSS, 256 of them the cells under a menu) | in the program | UILAB, CHECKLIST |
| a dialog's frame (`common/frame.inc`) | 325 | in the program | UILAB |
| an options dialog (`common/options.inc`) | 933 | in the program | UILAB |
| the nucleus's head (signature, jumps) | 9 | $CF00 | xdos64 |
| chars14_mac, the font | 2048 | $3800 | Sonido64, mb64, mb64u, CHOOSE |
| the Ultimate library (`common/ult.inc`) | 1572 | $E000, under the KERNAL (xdos64); in the program (mb64u) | xdos64, mb64u |
| its stub (`XU` and the bank switch) | 256 | $CDFE | xdos64 |
| its exchange area | 469 | $CC00 | xdos64 (RAM, not in the file) |

The Ultimate library's routines (from xdos64's labels; the header, `XU`, the version and the table, first):

| Routine | Bytes | For |
| --- | ---: | --- |
| (header, table) | 43 | |
| `ult_rti` | 1 | interface |
| `ult_nox` | 4 |  |
| `uci_detect` | 102 | interface |
| `uci_cmd` | 27 | interface |
| `uci_answer` | 94 | interface |
| `uci_wait` | 23 | interface |
| `uci_wait_idle` | 21 | interface |
| `uci_c_hwinfo` | 3 | interface |
| `ult_detect` | 8 | interface |
| `ult_stop` | 15 | interface |
| `ult_ok` | 18 | interface |
| `ult_c` | 13 | interface |
| `ult_opendir` | 14 | drive U |
| `ult_drive` | 56 | mounting |
| `ult_with` | 34 | mounting |
| `ult_cd` | 6 | drive U |
| `ult_up` | 15 | drive U |
| `ult_mount` | 18 | drive U |
| `ult_nameat` | 78 | drive U |
| `ult_fatmnt` | 170 | mounting from the IEC drive (3.15) |
| `fx_tab` | 216 |  |
| `sound_init` | 27 |  |
| `sfx_play` | 15 |  |
| `sfx_stop` | 19 |  |
| `sound_update` | 3 |  |
| `sfx_load` | 0 |  |
| `sl_one` | 8 |  |
| `fx_rd` | 106 |  |
| `sl_done` | 1 |  |
| `fx_addr` | 54 |  |
| `tab_lo` | 1 |  |
| `tab_hi` | 1 |  |
| `any_voice` | 13 |  |
| `snd_frame` | 194 |  |
| `sid_pitch` | 13 |  |
| `voice_off` | 3 |  |
| `fx_row` | 12 |  |
| `sv_plo` | 3 |  |
| `sv_phi` | 3 |  |
| `xs_init` | 39 |  |
| `xs_play` | 5 |  |
| `xs_stop` | 5 |  |
| `xs_frame` | 22 |  |
| `xs_six` | 1 |  |
| `ntsc` | 1 |  |
| `sv_start` | 3 |  |
| `sv_wave` | 3 |  |
| `sv_flo` | 3 |  |
| `sv_fhi` | 3 |  |
| `sv_slo` | 3 |  |
| `sv_shi` | 3 |  |
| `sv_dur` | 3 |  |
| `sv_ad` | 3 |  |
| `sv_sr` | 3 |  |
| `sv_pw` | 3 |  |
| `sv_loop` | 3 |  |
| `sv_lcnt` | 3 |  |
| `sv_next` | 3 |  |
| `sv_idle` | 3 |  |
| `tmp_sid` | 1 |  |
| `tmp_sv` | 1 |  |

By what it is for: interface 325, other 813, drive U 131, mounting 90, mounting from the IEC drive (3.15) 170 bytes.

With a firmware whose software IEC drive browses folders and mounts images itself (`CD:folder`, `CD:image.d64`, as sd2iec and CMD drives do), drive U and its routines are not needed: the IEC drive is browsed like any other. What stays is the interface and the mounting on the Ultimate's own emulated drive (for programs that need a real 1541), and that only where it is wanted.
