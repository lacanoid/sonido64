# Sizes

The sizes of the programs, of Minibench's build options, and of the modules they are made of. Made by `tools/sizes.py` (`make sizes`) from the build; written again with every run, so do not edit it by hand.

Bytes in the file (with the 2-byte load address); blocks on a 1541 (254 bytes each). In memory: the program's code and data from $0801 (the file, without what it copies elsewhere), then what it uses besides: BSS (variables, buffers) and parts copied away at the start.

## The programs

| Program | Bytes | Blocks | What |
| --- | ---: | ---: | --- |
| MB64U | 9005 | 36 | Minibench, the Ultimate library built in (the first file on the disk) |
| MB64 | 8429 | 34 | Minibench, the Ultimate library from xdos64 |
| MB64M | 6359 | 26 | Minibench in the ROM font, the library from xdos64 |
| SONIDO64 | 17748 | 70 | the effect editor |
| IMON | 1389 | 6 | the command-line shell |
| CHOOSE | 3027 | 12 | the file chooser command |
| INFO | 3446 | 14 | the system report |
| XDOS64 | 4602 | 19 | the core: the nucleus, the Ultimate library and its stub |
| TXED64 | 6647 | 27 | the text and BASIC editor |

## Minibench's build options

The settings in `mb/config.inc` ([MINIBENCH.md](MINIBENCH.md)): `MB_ROMFONT` (1: the ROM font), `MB_DRIVE_U` (0: no drive U), `MB_ULT_BUILTIN` (1: the Ultimate library built in). The font is in the file and copied to $3800 at the start.

| Build | ROMFONT | DRIVE_U | ULT_BUILTIN | Bytes | Blocks | Code + data | Font | BSS |
| --- | :---: | :---: | :---: | ---: | ---: | ---: | ---: | ---: |
| MB64U | 0 | 1 | 1 | 9005 | 36 | 6766 | 2048 | 5532 |
| MB64 | 0 | 1 | 0 | 8429 | 34 | 6190 | 2048 | 5106 |
| MB64M | 1 | 1 | 0 | 6359 | 26 | 6168 | 0 | 5106 |
| — | 0 | 0 | 1 | 7936 | 32 | 5697 | 2048 | 5532 |
| — | 0 | 0 | 0 | 7248 | 29 | 5009 | 2048 | 5106 |
| — | 1 | 0 | 0 | 5178 | 21 | 4987 | 0 | 5106 |
| — | 1 | 1 | 1 | 6934 | 28 | 6743 | 0 | 5532 |

What each option costs in the file, from the table:

- The Ultimate library built in: 576 bytes (mb64u against mb64).
- Drive U (its screens, keys and commands, `mb/ufs.inc`): 1181 bytes with the library from xdos64, 1069 with it built in.
- chars14_mac against the ROM font: 2070 bytes (the font, 2048, less the PETSCII stand-ins).

## Modules

| Module | Bytes | Where it runs | In |
| --- | ---: | --- | --- |
| the shells' launcher (`common/launcher.inc`) | 206 | $0334 (tape buffer) or $CF09 (the nucleus) | every shell, xdos64 |
| the nucleus's head (signature, jumps) | 9 | $CF00 | xdos64 |
| chars14_mac, the font | 2048 | $3800 | Sonido64, mb64, mb64u, CHOOSE |
| xdos64's library under the KERNAL: the Ultimate functions (`common/ult.inc`), the sound driver | 1712 | $E000-$E6AF (xdos64); the Ultimate part also in the program (mb64u) | xdos64, mb64u |
| xdos64's REU functions (RXLIB) | 593 | kept in the REU, run at $FB00 for each call (xdos64 0.08; `rx_mount`, 264 bytes more, runs once at the start) | xdos64 |
| its stub (`XU` and the bank switch) | 127 | $CDFE | xdos64 |
| its exchange area | 469 | $CC00 | xdos64 (RAM, not in the file) |

The Ultimate library's routines (from xdos64's labels; the header, `XU`, the version and the table, first):

| Routine | Bytes | For |
| --- | ---: | --- |
| (header, table) | 43 | |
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
| `fx_tab` | 144 |  |
| `sound_init` | 27 |  |
| `sfx_play` | 6 |  |
| `sfx_idea` | 4 |  |
| `sp_go` | 16 |  |
| `sfx_stop` | 19 |  |
| `sound_update` | 3 |  |
| `sfx_load` | 5 |  |
| `sl_one` | 8 |  |
| `fx_rd` | 141 |  |
| `fx_pk` | 24 |  |
| `sl_done` | 1 |  |
| `fx_addr` | 63 |  |
| `tab_lo` | 2 |  |
| `tab_hi` | 2 |  |
| `any_voice` | 13 |  |
| `snd_frame` | 202 |  |
| `sid_pitch` | 103 |  |
| `voice_off` | 3 |  |
| `fx_row` | 12 |  |
| `sv_plo` | 3 |  |
| `sv_phi` | 3 |  |
| `xs_init` | 50 |  |
| `xs_play` | 10 |  |
| `xs_stop` | 5 |  |
| `xs_frame` | 22 |  |
| `rx_mount` | 180 |  |
| `rx_tabin` | 12 |  |
| `rx_xdos` | 16 |  |
| `rx_pfind` | 63 |  |
| `rx_part` | 28 |  |
| `rx_nop` | 2 |  |
| `rx_put` | 195 |  |
| `rx_shell` | 22 |  |
| `rx_get` | 65 |  |
| `rx_no` | 2 |  |
| `rx_pages` | 20 |  |
| `rx_find` | 69 |  |
| `rx_save` | 5 |  |
| `rx_dma` | 42 |  |
| `rx_ebr` | 22 |  |
| `rx_sig` | 5 |  |
| `rx_xname` | 4 |  |
| `rx_ok` | 1 |  |
| `rx_force` | 1 |  |
| `rx_kept` | 1 |  |
| `rx_p0` | 2 |  |
| `rx_p1` | 2 |  |
| `rx_o0` | 4 |  |
| `rx_rp` | 2 |  |
| `rx_c64` | 1 |  |
| `rx_n` | 1 |  |
| `rx_nf` | 1 |  |
| `rx_e` | 1 |  |
| `rx_free` | 1 |  |
| `xs_six` | 1 |  |
| `ntsc` | 1 |  |
| `sv_start` | 3 |  |
| `sv_id` | 3 |  |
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
| `sp_lo` | 1 |  |
| `sp_hi` | 1 |  |
| `sp_h2` | 1 |  |
| `sl_left` | 1 |  |
| `sl_x` | 1 |  |
| `sl_tab` | 1 |  |
| `sv_tab` | 3 |  |

By what it is for: interface 325, drive U 131, mounting 90, mounting from the IEC drive (3.15) 170, other 1719 bytes.

With a firmware whose software IEC drive browses folders and mounts images itself (`CD:folder`, `CD:image.d64`, as sd2iec and CMD drives do), drive U and its routines are not needed: the IEC drive is browsed like any other. What stays is the interface and the mounting on the Ultimate's own emulated drive (for programs that need a real 1541), and that only where it is wanted.
