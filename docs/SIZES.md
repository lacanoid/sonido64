# Sizes

The sizes of the programs, of Minibench's build options, and of the modules they are made of. Made by `tools/sizes.py` (`make sizes`) from the build; written again with every run, so do not edit it by hand.

Bytes in the file (with the 2-byte load address); blocks on a 1541 (254 bytes each). In memory: the program's code and data from $0801 (the file, without what it copies elsewhere), then what it uses besides: BSS (variables, buffers) and parts copied away at the start.

## The programs

| Program | Bytes | Blocks | What |
| --- | ---: | ---: | --- |
| RUN64 | 1998 | 8 | the boot program: the preferences, then the shell (the first file on the disk) |
| UBENCH | 21877 | 87 | Minibench, the Ultimate library built in (the second file on the disk, started by RUN64) |
| BENCH | 21283 | 84 | Minibench, the Ultimate library from xdos64 |
| MB64 | 17359 | 69 | Minibench in the ROM font, the library from xdos64 |
| KLING | 23469 | 93 | the effect editor |
| IMON | 1868 | 8 | the command-line shell |
| AMON | 10209 | 41 | CLI: imon with defined commands, and xdos64's REU part |
| CHOOSE | 6173 | 25 | the file chooser command |
| INFO | 8063 | 32 | the system report |
| ALARMCLOCK | 11287 | 45 | ALARM CLOCK: a clock, an alarm, a stopwatch and a timer |
| BOXES | 8831 | 35 | a demo: boxes as fast as possible |
| UILAB | 25417 | 101 | a demo: GUI ideas (controls, bars, dialogs, menus, pop-ups, skins) |
| PLANETS | 11840 | 47 | a demo: the planets, the moon, the earth now |
| XDOS64 | 16039 | 64 | the core: the nucleus, the Ultimate library and its stub |
| TXED64 | 15826 | 63 | the text and BASIC editor |
| CHECKLIST | 20517 | 81 | a checklist: the RELEASE lists (font at $2000 included) |
| READ | 15710 | 62 | the text reader: pages, find, a small Markdown (font at $2000 included) |
| ISHOWSPEED | 20140 | 80 | the disk speed measurer (font at $2000 included) |
| SYSINFO | 15311 | 61 | what is this machine: INFO as an app (font at $2000 included) |
| CALC | 30243 | 120 | an RPN calculator, BASIC's floating point (font at $2000 included) |

## What the shells and the core are made of

Minibench (its three builds), amon, imon and xdos64 by source file: the bytes each file puts into the program (code and tables; a macro's bytes count for the file that uses it), the font and the launcher apart, and the BSS (variables and buffers, not in the file) hatched. Found from the build's debug information (`ld65 --dbgfile`, the objects are built with `-g`); files that put in fewer than 40 bytes are "other". The bars are to one scale, so the programs compare. Under each, the memory the program uses: Minibench's code must end below the pointer's sprite at $3700, its BSS below $6400 ($6400-$9FFF stays free); xdos64 stays at $CC00-$CFFF and under the KERNAL from $E000.

![The shells and the core by source file, to one scale](img/sizes/overview.svg)

![Minibench, ubench: the Ultimate library built in: by source file and in memory](img/sizes/ubench.svg)

![Minibench, bench: the library from xdos64: by source file and in memory](img/sizes/bench.svg)

![Minibench, mb64: the ROM font: by source file and in memory](img/sizes/mb64.svg)

![CLI: imon with defined commands and xdos64's REU part: by source file and in memory](img/sizes/amon.svg)

![imon: the command-line shell: by source file and in memory](img/sizes/imon.svg)

![xdos64: the core: by source file and in memory](img/sizes/xdos64.svg)

By file (bytes in the program file):

| File | UBENCH | BENCH | MB64 | AMON | IMON | XDOS64 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| mb/mb64.s | 13051 | 13070 | 12957 |  |  |  |
| common/ports.inc | 1246 | 1246 | 1246 |  |  |  |
| mb/apps.inc | 1238 | 1238 | 1238 |  |  |  |
| mb/persist.inc | 1205 | 1205 | 234 |  |  |  |
| mb/mbparts.inc | 1019 | 1019 | 985 |  |  |  |
| common/popup.inc | 873 | 873 | 873 |  |  |  |
| mb/menu.inc | 713 | 716 | 636 |  |  |  |
| mb/boot.inc | 589 | 589 | 269 |  |  |  |
| common/font.inc | 446 | 442 | 352 |  |  |  |
| common/launcher.inc | 445 | 444 | 443 | 442 | 443 |  |
| common/prefs.inc | 389 | 389 | 389 | 74 | 74 |  |
| common/text.inc | 388 | 388 | 388 |  |  |  |
| common/progfind.inc | 383 | 383 | 383 | 383 |  |  |
| common/feedback.inc | 349 | 349 | 349 |  |  |  |
| common/ult.inc | 332 |  |  |  |  | 314 |
| common/fdir.inc | 320 | 320 | 320 |  |  |  |
| common/uci.inc | 279 |  |  |  |  | 279 |
| common/app.inc | 268 | 268 | 268 |  |  |  |
| common/bootstub.inc | 267 | 267 |  |  |  |  |
| common/fstub.inc | 244 | 244 | 244 |  |  | 254 |
| common/home.inc | 235 | 235 | 235 | 79 |  | 120 |
| common/turbo.inc | 151 | 151 | 151 |  |  | 151 |
| common/parts.inc | 127 | 127 | 127 |  |  |  |
| common/fcall.inc | 97 | 97 | 97 |  |  |  |
| common/there.inc | 59 | 59 | 59 | 59 | 59 |  |
| LAUNCH (the launcher, copied away) | 186 | 186 | 186 | 186 | 186 | 208 |
| the font | 2048 | 2048 |  |  |  |  |
| other | 23 | 23 | 23 |  | 24 |  |
| imon/amon.inc |  |  |  | 3786 |  |  |
| xdosemb.bin |  |  |  | 2803 |  |  |
| imon/imon.s |  |  |  | 1784 | 1080 |  |
| build/amon_info.inc |  |  |  | 521 |  |  |
| common/args.inc |  |  |  | 195 |  |  |
| common/more.inc |  |  |  | 40 |  |  |
| xdos/xdos64.s |  |  |  |  |  | 12546 |
| common/clip.inc |  |  |  |  |  | 951 |
| apps/kling/sound.s |  |  |  |  |  | 476 |
| common/detect.inc |  |  |  |  |  | 276 |
| data/tables/ui.s |  |  |  |  |  | 240 |
| common/machine.inc |  |  |  |  |  | 185 |
| common/decimal.inc |  |  |  |  |  | 100 |
| **in the file** | 26970 | 26376 | 22452 | 10352 | 1866 | 16100 |
| BSS | 8897 | 8471 | 8471 | 373 | 105 | 79 |

## Minibench's build options

The settings in `mb/config.inc` ([MINIBENCH.md](MINIBENCH.md)): `MB_ROMFONT` (1: the ROM font), `MB_SMALL` (1: the small Bench), `MB_ULT_BUILTIN` (1: the Ultimate library built in); the plain disk's ubench also without TURBO, the effects and EDIT. The font is in the file and copied to $3800 at the start.

| Build | ROMFONT | SMALL | ULT_BUILTIN | Bytes | Blocks | Code + data | Font | BSS |
| --- | :---: | :---: | :---: | ---: | ---: | ---: | ---: | ---: |
| UBENCH | 0 | 0 | 1 | 21511 | 85 | 12001 | 2048 | 8895 |
| BENCH | 0 | 0 | 0 | 20917 | 83 | 11408 | 2048 | 8469 |
| MB64 | 1 | 1 | 0 | 16993 | 67 | 11197 | 0 | 8469 |
| UBENCH (PLAIN DISK) | 0 | 1 | 1 | 18164 | 72 | 11278 | 2048 | 8895 |

What each option costs in the file, from the table:

- The Ultimate library built in: 594 bytes (ubench against bench).
- Bench against mb64: 3924 bytes (chars14_mac, 2048, less the PETSCII stand-ins; mb64 is also built with `MB_SMALL`).

## Modules

| Module | Bytes | Where it runs | In |
| --- | ---: | --- | --- |
| the shells' launcher (`common/launcher.inc`) | 208 | $0334 (tape buffer) or $CF09 (the nucleus) | every shell, xdos64 |
| the start and quit routine (`common/app.inc`: `sys_init`, `sys_quit`, `sys_back`) | 333 (16 in BSS); -5708 with a zero-page range and a hook (KLING) | in the program | KLING, Minibench, CHOOSE, ALARM CLOCK, BOXES, PLANETS, UILAB, LISSAJOUS, BALLS, PUZZLE, KEYCAPS |
| transitions (`common/fx.inc`): the frame loop, the rectangle and the screen fill; each effect | 438; zoom 297, fade 94, blinds 108, dissolve 113, tv 318, the two slides 195, their REU part 364 and its pages found 178 (70 in BSS, all built) | in the program | UILAB |
| pop-up menus, pull-downs, select controls (`common/popup.inc`) | 886 (283 in BSS, 256 of them the cells under a menu) | in the program | UILAB, CHECKLIST |
| a dialog's frame (`common/frame.inc`) | 325 | in the program | UILAB |
| an options dialog (`common/options.inc`) | 933 | in the program | UILAB |
| the nucleus's head (signature, jumps) | 9 | $CF00 | xdos64 |
| chars14_mac, the font | 2048 | $3800 | KLING, bench, ubench, CHOOSE |
| the Ultimate library (`common/ult.inc`) | 4070 | $E000, under the KERNAL (xdos64); in the program (ubench) | xdos64, ubench |
| its stub (`XU` and the bank switch) | 252 | $CDFE | xdos64 |
| its driver header and exchange area | 474 | $CC00 | xdos64 (RAM, not in the file) |

What is in xdos64's library segment (ULTLIB, at $E000 under the KERNAL, 4070 bytes), from its labels and their source files (the debug information): the Ultimate library (1311 bytes, `common/ult.inc` and `common/uci.inc`), then the system sounds (2759 bytes, `apps/kling/sound.s` built with `SND_SMALL`, `data/tables/ui.s` and xdos64's entries for them). Labels inside a routine (its loops, its little tables) count with it.

The Ultimate library's routines (the header, `XU`, the version and the table, first):

| Routine | Bytes | For | What it does |
| --- | ---: | --- | --- |
| (header, table) | 85 | interface | "XU", the API's version, the functions' addresses |
| `ult_rti` | 1 | interface | an RTI for the NMI and IRQ vectors under the KERNAL |
| `ult_nox` | 4 | interface | the empty entries of the table: "not there" |
| `sh_path` | 94 |  | sh_path (uf_sh_path, from xl_fail): a load failed |
| (variables) | 13 | variables | the driver's variables: `sp_apps` |
| `xs_swrun` | 82 | the swap | sw_run: the caller and its line checked, KEEP set, on to RXLIB |
| `xs_fxq` | 39 |  |  |
| `sw_w` | 15 | the swap | has the caller W among its + letters (its PI) |
| `pi_has` | 78 |  |  |
| (variables) | 2 | variables | the driver's variables: `pi_ch`, `pi_w` |
| `xa_res` | 3 |  |  |
| `xa_ask` | 3 |  |  |
| `xb_ask` | 11 |  |  |
| `xr_call` | 5 |  | (xr_call, xs_dma: the REU's functions) |
| `xr_no` | 37 |  | (xr_call, xs_dma: the REU's functions) |
| `xr_ka` | 3 |  | (xr_call, xs_dma: the REU's functions) |
| `xr_k` | 31 |  | (xr_call, xs_dma: the REU's functions) |
| `xs_dma` | 2 |  | (xr_call, xs_dma: the REU's functions) |
| `xs_dma2` | 42 |  | (xr_call, xs_dma: the REU's functions) |
| `xw_get` | 9 |  | the hooks: the LOAD after a miss slow |
| `xw_shell` | 9 |  |  |
| `xw_put` | 3 |  | (X/Y the end, kept: no REU, no matter) |
| `xw_ok` | 3 |  |  |
| `tb_go` | 65 |  | the speed for the program just loaded at MEM_TPA: TURBO OFF (KEEP_PREFS) |
| `tb_in` | 66 |  | the hooks, where the speed switches: each vector that is the KERNAL ROM's ($E000 up: as RESTOR leaves it, the stock KERNAL's or JiffyDOS's) |
| (variables) | 13 | variables | the driver's variables: 6 of them (`tg_vo` ... `tb_y`) |
| `uci_detect` | 118 | interface | is the command interface there, and which Ultimate |
| `uci_cmd` | 27 | interface | sends a command and reads its answer and status |
| `uci_answer` | 94 | interface | reads the answer and the status text |
| `uci_wait` | 3 | interface | waits while the interface is busy |
| `uci_wait_idle` | 3 | interface | waits until the interface is idle |
| `uw_go` | 33 |  |  |
| `uw_rts` | 1 |  |  |
| `ult_detect` | 8 | interface | which Ultimate (the API's entry) |
| `ult_stop` | 15 | interface | the rest of a long answer is not wanted |
| `ult_ok` | 18 | interface | is the status text "00" |
| `ult_c` | 13 | interface | sends the command in ult_cbuf |
| `ult_drive` | 56 | mounting | finds the emulated drive an image goes on |
| `ult_with` | 34 | mounting | a DOS command with a file name |
| `ult_fatmnt` | 170 | mounting from the IEC drive (3.15) | mounts a file of the software IEC drive (3.15) |

By what it is for: interface 389,  537, variables 28, the swap 97, mounting 90, mounting from the IEC drive (3.15) 170 bytes.

With a firmware whose software IEC drive browses folders and mounts images itself (`CD:folder`, `CD:image.d64`, as sd2iec and CMD drives do), drive U and its routines are not needed: the IEC drive is browsed like any other. What stays is the interface and the mounting on the Ultimate's own emulated drive (for programs that need a real 1541), and that only where it is wanted.

The system sounds, in the same segment (the abstract sounds of [GUI.md](GUI.md), played for every program through xdos64):

| Routine | Bytes | For | What it does |
| --- | ---: | --- | --- |
| `fx_tab` | 240 | the sounds' table | the built-in sounds, 12 bytes a row (UI.SN64) |
| `sound_init` | 27 | the driver | silences the SID and the voices |
| `sfx_play` | 15 | the driver | plays an effect on a free voice |
| `sfx_stop` | 19 | the driver | lets a voice fade out |
| `sound_update` | 3 | the driver | the same as snd_frame |
| `sfx_load` | 115 | the driver | sets up a voice from the effect's row |
| `fx_addr` | 56 | the driver | the address of an effect's row |
| `any_voice` | 13 | the driver | a free voice |
| `snd_frame` | 194 | the driver | the per-frame steps of the three voices |
| `sid_pitch` | 13 | the driver | a voice's pitch into the SID, scaled on NTSC |
| `voice_off` | 3 | the driver | each voice's SID offset (a table) |
| (variables) | 18 | variables | the driver's variables: `fx_row`, `sv_plo`, `sv_phi` |
| `xs_init` | 39 | the API's entries | silence, and the table to play from (the API's entry) |
| `xs_play` | 5 | the API's entries | plays an effect (the API's entry) |
| `xs_stop` | 5 | the API's entries | stops a voice (the API's entry) |
| `xs_frame` | 22 | the API's entries | once a frame; on NTSC every sixth left out |
| `xs_busy` | 15 |  | A = 0 when every voice is silent (its effect and its release done: sv_idle), else not 0 |
| `dec16` | 89 |  |  |
| (variables) | 11 | variables | the driver's variables: `d16_lo`, `d16_hi`, `d16_v`, `d16_z` |
| `xd_dec` | 5 |  |  |
| `xd_hex` | 41 |  | A (high) |
| `dv_find` | 61 |  | A = a drive: X = the page of its driver ($C8 + n, DRIVERn), carry clear: drives 8-11 the slot their nybble in KEEP_DRIVES names (bit 3 |
| `dv_no` | 2 |  |  |
| `dv_chg` | 239 |  |  |
| `dv_mr` | 117 |  | Y bytes of drive dv_dev's memory at A/X (M-R) |
| `xk` | 6 |  | the KERNAL's routine $FF00+Y (a jump table entry), A in and out |
| (variables) | 47 | variables | the driver's variables: 7 of them (`dv_cmd` ... `dv_id`) |
| `xf_call` | 102 |  | f_open  |
| `xf_r` | 1 |  |  |
| (variables) | 8 | variables | the driver's variables: `xf_y`, `xf_v` |
| `xf_aop` | 8 |  | f_open's name (FNADR, FNLEN, FA) |
| `xf_open` | 3 |  |  |
| `xf_close` | 3 |  |  |
| `xf_chkin` | 3 |  |  |
| `xf_chkout` | 3 |  |  |
| `xf_clrchn` | 3 |  |  |
| `xf_chrin` | 3 |  |  |
| `xf_chrout` | 5 |  |  |
| `fs_call` | 22 |  |  |
| `fs_c1` | 15 |  |  |
| `fs_c2` | 2 |  |  |
| `fs_go` | 5 |  |  |
| `fs_o1` | 25 |  |  |
| `fs_op` | 3 |  |  |
| `fs_rw` | 2 |  | f_read, f_write: the length, the stop byte, the buffer (into fs_m, the byte after fs_stop: FC_SRC's place there is the opcode's) |
| `fs_r1` | 38 |  |  |
| `fs_rl` | 32 |  |  |
| `fs_r2` | 10 |  |  |
| `fs_ok` | 4 |  |  |
| `fs_dn` | 6 |  |  |
| `fs_x` | 1 |  |  |
| `fs_w` | 10 |  | (fs_m: LDA abs) |
| `fs_wl` | 15 |  |  |
| `fs_st` | 8 |  | the end, or the bus's error |
| `fs_eof` | 10 |  |  |
| `fs_end` | 14 |  | Z set when the length is done |
| `fs_e9` | 1 |  |  |
| `fs_f` | 4 |  | (the FCB: fs_call |
| (variables) | 7 | variables | the driver's variables: 5 of them (`fs_k` ... `fs_stop`) |
| `fs_m` | 11 |  | (STA or LDA: the buffer's byte |
| `fs_m1` | 8 |  |  |
| `fs_m2` | 1 |  |  |
| (variables) | 46 | variables | the driver's variables: 18 of them (`xs_six` ... `tmp_sv`) |
| `cr_start` | 150 |  | The crash record (API 10 |
| `cr_back` | 27 |  | from rx_shell (cr_go: the nucleus's xl_shell, a program has ended): the record says so, with how (k_err) |
| `xs_crask` | 140 |  | A = CRA_..., X/Y the caller's buffer |
| `cr_look` | 58 |  | a record that says running: lost (CRS_LOST, to be told), its first 32 bytes to the log at CR_NEXT |
| `cr_puth` | 10 |  | cr_buf, the record's first 32 bytes, back to the REU |
| `cr_r` | 1 |  |  |
| `cr_get` | 56 |  | the record's first 32 bytes to cr_buf, carry clear (made new when it has no "CR": the first time, or after another layout) |
| `cr_buf32` | 13 |  | the REU's registers for cr_buf and 32 bytes at A in the page cr_pg (0 the record, 1 the log |
| `cr_at` | 39 |  |  |
| `cr_end` | 21 |  | Z set when the name run (FNADR, FNLEN) |
| `cr_endx` | 8 |  |  |
| `cr_cmp` | 45 |  | the name's last cr_a letters |
| (variables) | 0 | variables | the driver's variables: `t_cr64` |
| `t_crn` | 6 |  |  |
| (variables) | 43 | variables | the driver's variables: 6 of them (`t_crx` ... `cr_l`) |
| `su_arm` | 45 |  | (the launcher's load done: xw_get, xw_put) |
| `su_ask` | 30 |  | SULIB's calls (API 14: SUA_LIST, SUA_DROP, SUA_RESUME): X/Y kept for it, the window kept, SULIB in, its SU_ASK, the window back (as xr_call does RXLIB's) |
| `su_in` | 16 |  | the window kept (RX_CODE: where a call keeps it), SULIB's pages (RX_SU) |
| `dn_brk` | 22 |  | the RAM's IRQ and BRK vector: the trampoline's BRK is dn_nmi, anything else an RTI (as ult_rti) |
| `dn_nmi` | 76 |  |  |
| `dn_out` | 73 |  | ($01: dn_o) |
| (variables) | 18 | variables | the driver's variables: 9 of them (`dn_o` ... `su_rs`) |

By part: the sounds' table 240, the driver 458, variables 198, the API's entries 71,  1792 bytes.
