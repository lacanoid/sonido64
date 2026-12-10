# Sizes

The sizes of the programs, of Minibench's build options, and of the modules they are made of. Made by `tools/sizes.py` (`make sizes`) from the build; written again with every run, so do not edit it by hand.

Bytes in the file (with the 2-byte load address); blocks on a 1541 (254 bytes each). In memory: the program's code and data from $0801 (the file, without what it copies elsewhere), then what it uses besides: BSS (variables, buffers) and parts copied away at the start.

## The programs

| Program | Bytes | Blocks | What |
| --- | ---: | ---: | --- |
| MB64U | 8672 | 35 | Minibench, the Ultimate library built in (the first file on the disk) |
| MB64 | 8096 | 32 | Minibench, the Ultimate library from xdos64 |
| MB64M | 6026 | 24 | Minibench in the ROM font, the library from xdos64 |
| SONIDO64 | 17749 | 70 | the effect editor |
| IMON | 1389 | 6 | the command-line shell |
| CHOOSE | 3027 | 12 | the file chooser command |
| INFO | 2897 | 12 | the system report |
| XDOS64 | 1640 | 7 | the core: the nucleus, the Ultimate library and its stub |
| TXED64 | 5155 | 21 | the text and BASIC editor |

## Minibench's build options

The settings in `mb/config.inc` ([MINIBENCH.md](MINIBENCH.md)): `MB_ROMFONT` (1: the ROM font), `MB_DRIVE_U` (0: no drive U), `MB_ULT_BUILTIN` (1: the Ultimate library built in). The font is in the file and copied to $3800 at the start.

| Build | ROMFONT | DRIVE_U | ULT_BUILTIN | Bytes | Blocks | Code + data | Font | BSS |
| --- | :---: | :---: | :---: | ---: | ---: | ---: | ---: | ---: |
| MB64U | 0 | 1 | 1 | 8672 | 35 | 6433 | 2048 | 5529 |
| MB64 | 0 | 1 | 0 | 8096 | 32 | 5857 | 2048 | 5103 |
| MB64M | 1 | 1 | 0 | 6026 | 24 | 5835 | 0 | 5103 |
| — | 0 | 0 | 1 | 7603 | 30 | 5364 | 2048 | 5529 |
| — | 0 | 0 | 0 | 6915 | 28 | 4676 | 2048 | 5103 |
| — | 1 | 0 | 0 | 4845 | 20 | 4654 | 0 | 5103 |
| — | 1 | 1 | 1 | 6601 | 26 | 6410 | 0 | 5529 |

What each option costs in the file, from the table:

- The Ultimate library built in: 576 bytes (mb64u against mb64).
- Drive U (its screens, keys and commands, `mb/ufs.inc`): 1181 bytes with the library from xdos64, 1069 with it built in.
- chars14_mac against the ROM font: 2070 bytes (the font, 2048, less the PETSCII stand-ins).

## Modules

| Module | Bytes | Where it runs | In |
| --- | ---: | --- | --- |
| the shells' launcher (`common/launcher.inc`) | 189 | $0334 (tape buffer) or $CF09 (the nucleus) | every shell, xdos64 |
| the nucleus's head (signature, jumps) | 9 | $CF00 | xdos64 |
| chars14_mac, the font | 2048 | $3800 | Sonido64, mb64, mb64u, CHOOSE |
| the Ultimate library (`common/ult.inc`) | 741 | $E000, under the KERNAL (xdos64); in the program (mb64u) | xdos64, mb64u |
| its stub (`XU` and the bank switch) | 123 | $CDFE | xdos64 |
| its exchange area | 436 | $CC00 | xdos64 (RAM, not in the file) |

The Ultimate library's routines (from xdos64's labels; the header, `XU`, the version and the table, first):

| Routine | Bytes | For |
| --- | ---: | --- |
| (header, table) | 25 | |
| `ult_rti` | 1 | interface |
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

By what it is for: interface 325, drive U 131, mounting 90, mounting from the IEC drive (3.15) 170 bytes.

With a firmware whose software IEC drive browses folders and mounts images itself (`CD:folder`, `CD:image.d64`, as sd2iec and CMD drives do), drive U and its routines are not needed: the IEC drive is browsed like any other. What stays is the interface and the mounting on the Ultimate's own emulated drive (for programs that need a real 1541), and that only where it is wanted.
