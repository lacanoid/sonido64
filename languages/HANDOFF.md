# run64 languages: where this work stands (notes for the next session)

These notes are for whoever picks this up next, probably Claude in a GitHub session. Read them first.

## What it is

Toy programming languages that run **on the C64 itself**, for kids, made as run64 apps. run64 is the user's system, lacanoid/sonido64; its docs are SHELL.md, APPS.md, MEMORY.md, DEVICES.md and SYS.md. Each language is started from imon or CLI (or Minibench) as `NAME.R64`, and each can save stand-alone programs.

| Language | App | Kind | Dir | Status |
| --- | --- | --- | --- | --- |
| RUN64 FORTRAN 0.21 (C128 0.22) | FORTRAN.R64 (66 blocks) | WATFOR-style one-pass compiler to 6502 code in RAM, line editor | `/` | done, tests pass |
| RUN64 COBOL 0.20 (C128 0.22) | COBOL.R64 (85 blocks) | tokenizer + interpreter, the same editor | `cobol/` | done, tests pass |
| RUN64 APL 0.19 (C128 0.19) | APL.R64 (117 blocks) | interpreter, its own font (APL symbols on SHIFT/C= + letter), ) commands | `apl/` | done, tests pass |

**FORTRAN128 0.24 (2026-12-19, release 0.81; FORTRAN 0.22 unchanged, byte for byte)**: bank 1 (the user: "FORTRAN128, yes, second bank"): the compiler at the top ($8100, build.py works COMPBASE out), the source where the programs go; compiling copies it to bank 1 $4002 (its length at $4000) and reads it a line at a time (comp.asm `s1out`, `s1line`, `s1back`, `s1in` under `.ifdef FBANK1`, which only build.py c128 defines: COBOL's and APL's builds unchanged); `mready` copies it back, `RUN "NAME"` leaves it there for `s1in`. QUIT_ZP_N 79 (C128): $30-$50 given back. LOAD's buffer $1300. Source 7111 → 20497, program 14136 → 20498. Checked in VICE x128 (numbers in README.md, Bank 1).

**COBOL128 0.22 (2026-12-19, release 0.81; COBOL 0.20 unchanged, byte for byte)**: bank 1 (the user: "see, if you can make cobol128 use extra c128 ram."): RUN copies the source to bank 1 $0400 and lexes it a line at a time from there (cob.asm `srcout`, `farline`, `srcback` under `.ifdef C128`; the copy loop in the zero page $30-$50), the tokens and items take its place; `mready` and MAKE copy it back (cbuild.py adds the calls to the editor for C128 only). RUN's ITEMS, PARAS, PSTK at $1300 (LOAD's buffer between runs). Source room 15671 (11817), run room 15672 (13865 less the source). POLYSORT, POLYDBF, EDITDAT, EDITDBF checked in VICE x128 PAL (warp, true 1541; 40 and 80 columns), the source compared byte for byte after the end and after RUN/STOP + RESTORE, a 15.5 KB program LOADed, SAVEd, RUN and MADE; numbers in cobol/README.md, Bank 1. No C128 model in sim.py: tests.py and tests_run64.py cover the C64 build only (pass).

**Release 0.80, the editor (2026-12-19; FORTRAN 0.22 and COBOL 0.20 kept, APL 0.19)**: comp.asm's `edwait` reads a line's keys before CHRIN (echoed as CHRIN's loop does, the cursor's character put back by `curoff`, the C64's AUTODN on; at RETURN the cursor goes to its line's first row, column 0, as CHRIN reads from where it is called). RUN/STOP there: `rt_hush` (gates and volume, sys_back's way; all three languages). CRSR up on the top row, down on the bottom one: `edscrl` (FORTRAN and COBOL; abuild.py takes the call out): `edrow` reads a row's number (digits, a space, that line in the program), `prline` prints as LIST; the C64 scrolls down with `edsdn` (screen, colours, LDTB1), the C128 with ESC W. Bytes: FORTRAN C64 512 more (9382 → 8870 source, 17772 → 17756 code free), C128 458; COBOL C64 535 (20036 → 19501 free), C128 481; APL C64 81 (4129 → 4048 workspace), C128 115. abuild.py: `$0A26` is no longer taken for a name `A26` (87 such BSS words, 174 bytes, gone). sim.py: a line may be `(keys, text)`, the keys through KEYD and GETIN before its RETURN; the scrolling itself checked in VICE only (sim.py has no screen).

**COBOL 0.20, COBOL128 0.21 (2026-12-19, release 0.80)**: forms (cobol/README.md, Forms): DISPLAY/ACCEPT AT, WITH options, a SCREEN SECTION (its entries kept as tokens, read by DISPLAY's clause reader); EDITDAT, POLYSORT's PEOPLE.DAT on a form (POLYSORT 1.3: COL and BLANK renamed, now reserved). sim.py: PLOT kept and, with `plot_marks`, shown as `{@row,col}` and reverse as `{R}`/`{r}`; `@0:` replaces a file. rt.asm and comp.asm unchanged (FORTRAN's and APL's builds byte for byte). Code 1550 bytes bigger: 21739 bytes free (C64), 16048 (C128).

**FORTRAN 0.21, FORTRAN128 0.22, COBOL 0.18, COBOL128 0.19 (2026-12-18, release 0.79)**: LOAD says `LOADING...` at once and a dot each 25.6 lines (LNUM's high byte going up in `lstln`), the line ended before READY or `COMPILING...` (/R), errors on a line of their own (derr's CR); 24 bytes, in comp.asm's `lnamed`, so Bench's OPEN and the arguments too. The user: "languages should display a message when loading a program as this tends to take long". VICE PAL, true drive, from typing RETURN to READY: BREAKOUT.FOR (7.4 KB, 322 lines) 22.1 s on a 1541, 21.6 s on a 1581; LIFE.FOR (4.3 KB) 11.7 s; CATCH.FOR (0.8 KB) 2.5 s; POLYSORT.CBL (13 KB) 35.7 s: the serial bus byte by byte at 1 MHz, not the drive. RUN "NAME" left as it was: sys_back clears the screen, then the launcher LOADs the program (HELLO, 8 blocks, 1581: 3.4 s blank) and the language after it (more than 25 s): a message there is the launcher's to give (common/launcher.inc, every shell's RUN alike). tests.py: `COMPILING...` (0.20) dropped from the output compared; tests_run64.py (both) check the message, the dots and an error after it.

**FORTRAN 0.19, FORTRAN128 0.20, COBOL 0.17, COBOL128 0.18, APL 0.17, APL128 0.18 (2026-12-18)**: the drives at 1 MHz. The user's U64 in turbo (JiffyDOS): "breakout.for on c64 gives ?syntax error in 660", then 740, 760, "?undefined pattrn"; "with turbo off it compiles fine". The user's crash dump showed the source in memory with single bytes wrong, one every 50-100 past ~1.5 KB (LOAD reads through OPEN + CHRIN, as imon's directory did before 0.08). rt.asm's `io_slow`/`io_fast` ($D031 kept, 0 written, put back; $FF there: nothing) around the drive calls only (the user: "make should run fast while it's thinking"): comp.asm's open15 and dstatus to close15 or the prompt (LOAD, SAVE, DIR, MAKE's writing; compiling stays fast), the runtime's rt_fopen, rt_dos, rt_dst, rt_fin/rt_fout to rt_fend, rt_fclose (FORTRAN's CLOSE, COBOL's, APL's), rt_fclall, sys_back. LIFE (FORTRAN, APL's LIFE and LIFESND): T tweaks the board (6 cells flipped; the user: "add to life and lifesnd a key to randomize the field slightly (invert just a few cells)").

**APL 0.16, APL128 0.17 (2026-12-18, release 0.76)**: APL128's globals in bank 1 (48 KB, docs/C128.md's split; `fcopy` in the zero page), small numbers (type 3, a byte each, with byte-wise `+ - × ⌈ ⌊ = ≠ < ≤ > ≥ ∧ ∨ ⌽ ⍉ V[I] +/V`), LIFE and LIFESND, `X Y [C] ⎕PLOT M` (a whole vector or matrix onto the screen), the workspace's name ()SAVE alone, )WSID, )CLEAR NAME), a fix for `A ∇ B` tail calls whose B calls a function (they hung), BESCII's symbols (main). apl/README.md has the memory maps. Checked in VICE x64sc and x128 (warp, true drive): tests.py's cases typed through the binary monitor (`⎕PEEK` of VIC and ROM aside), Life matched a Python model at generation 200. tests.py has 10 new cases but was not run in sim.py (py65 not installed here).

**80 columns: TEXT and PLOTS as VDC streams (2026-12-18, release 0.76, no version bump)**: rt.asm `qzx1`: one address and register 31 for the characters, one for the attributes, then bytes to $D601 only; `plch` gone. 40 x 24 from an array: 49 jiffies before, 10.8 after; 80 x 24: 97 before, 19.9 after (VICE x128 PAL). The C64 builds the same but for one branch target.

**FORTRAN 0.18, FORTRAN128 0.19, COBOL's TEXT (2026-12-18, release 0.76)**: what a Game of Life with sound needed (examples/life.f, LIFE on the disk). 2-D arrays (comp.asm `declname`, `subscr`; column-major, the first dimension in the symbol's byte 9; a program's own 2-D array has a column table under it, `rt_tab2` at the start, `rt_ea2` per access; 2-D dummies multiply, `rt_ix2`); `DATA` (`h_data`: blocks jumped over where they stand, `cdata` calls `rt_data` for each before the main program, via OBJ+8); `NOTE`, `QUIET` (rt.asm under `FMOUSE`, FORTRAN only; SOUND shares NOTE's code there; `rt_stop` silences voices 2 and 3 too); `TEXT`, `PLOTS` (rt.asm under `FORTRAN`, so COBOL's `CALL "TEXT"` too: the row found once, then the characters, then the colours; 80 columns a character at a time). APL's builds unchanged, byte for byte. LIFE, VICE PAL (jiffies counted): C64 R-pentomino 1.8 generations a second early on, a glider 4.6, a random board (a fifth alive) 0.6; C128 40 columns 1.5, 4.3, 0.57. No subscript checks, as before.

**COBOL 0.16, COBOL128 0.17, the language (2026-12-18, release 0.76)**: short number literals (`TK_SNUM`: a whole number 0-255 in 2 bytes of tokens, not 6), subscript expressions (getref: `expr`, not `opnum`), reference modification (`refmod`: `T(S:L)`, `T(S:)`, a copy of the descriptor in `RMD`; `:` is `TK_COLON`, no longer a period); POLYSORT 1.1 uses them. The plan and the bytes free after each step: cobol/README.md, The plan. tests.py has a test for each; run_examples.py's output is the same as before (sizes aside); POLYSORT checked in VICE x64sc and x128 (warp, virtual drive): sorted, renamed, tapes scratched.

**FORTRAN 0.17, FORTRAN128 0.18, COBOL 0.16, COBOL128 0.17 (2026-12-18, release 0.76)**: the file worked on (the user: "languages should remeber which file they are working on (loaded program), so one can just SAVE without specifying a filename again"; "with NEW you could specify the name also"). comp.asm's `setcur`: CURNM/CURLEN/CURDEV set by LOAD (so by a Bench or CLI argument too), SAVE and `NEW "NAME"`; NEW clears it; `SAVE` alone, `SAVE ""` or F8 (now `SAVE` + RETURN) saves there (scratch, then write, as SAVE does) on that drive, printing `SAVING "NAME" ON 8`, DRIVE kept; none: `?NO NAME ERROR`. Kept across `RUN "NAME"`: shsum sums the name too (a program that overwrote it loses the source's mark as well). SRC is no longer page-aligned (FORTRAN: 256 bytes not lost to the new tables; COBOL: POOL 20 bytes smaller for the BSS). APL takes none of this (its sections of comp.asm end before `; LOAD "NAME"`). Checked in VICE x64sc and x128 (virtual drive) and from Bench (languages.d81); tests.py and tests_run64.py (FORTRAN and COBOL, new checks for this) pass on a py65 stand-in over tools/sim6502.py that also sets NDX (fkwait waits for it; sim.py does not).

**FORTRAN 0.16, FORTRAN128 0.17 (2026-12-18)**: `MOUSE(N)` (README.md, the mouse; rt.asm under `FMOUSE`, which only build.py defines: COBOL's and APL's builds are unchanged), and two examples, BREAKOUT (character graphics, mouse, joystick, keys) and FFT (a 64-point fixed-point FFT, stage by stage). Checked in VICE x128 (40 and 80 columns) and x64sc with a fake 1351 (the POT reads patched to RAM); FFT's RE/IM dumped to a file and matched a Python model of the same integer steps. Their PRGs in disk/ were made in VICE; run_examples.py makes them but does not run them (they wait for a player). py65 is still not installed here: tests.py not rerun.

**C128 builds 0.16 (2026-12-18)**: the screen they were started on, 40 or 80 columns (the user: "the should use whatever screen they are started on"; languages/README.md, C128 mode); the C64 builds unchanged, byte for byte. Checked in VICE x128 PAL from both screens.

**0.15 (2026-12-14)**: BASIC V2's extras (files, SYS, the clock, FRE, the screen read back, the SID; docs/LANGUAGES.md), shared in rt.asm (rt_fopen, rt_dos, rt_dst, rt_clk, rt_sys, rt_scrad; FORTRAN's wrappers under `.ifdef FORTRAN`, which COBOL's build defines too); RUN/STOP + RESTORE (rt_nmi, NMIGO/NMIQUIT/NMIRUN; sys_back puts the system's NMINV back); F7 HELP, the 128's HELP key (as F7: tested only by setting KYNDX/KEYIDX as the editor does). APL's build cuts rt.asm's unused routines (RT_CUT). Checked in VICE (C64 all three, C128 FORTRAN128 and the others' extras); the sim tests need py65 (COBOL's agent ran them on its own 6502 core).

**0.14 (2026-12-13)**: shells (`RUN "NAME"` comes back with the source, KEEP's mark with the language's name; the block before `c_bye:` in comp.asm, borrowed by COBOL and APL), EXIT/QUIT, F-keys and their help line, `/R` from Bench (APL's ⎕LX at the start only with `/R`). The top 16 bytes, $BFF0-$BFFF (`SHKEEP`), keep the sum and the outer shell's id while a program runs. Checked in VICE (x64sc 3.10, true drive 1581; x128 for FORTRAN128).

**0.13 (2026-12-13)**: C128 mode builds (FORTRAN128, COBOL128, APL128: `build.py c128` and the others; README.md's C128 section), a timer in each (`ITIME()`, `CALL "TIMER"`, `⎕TI`), the BENCHMARKS folder (`benchmarks/`, results in docs/LANGUAGES.md). Checked in VICE only (py65 still not installed here: the sim tests were not rerun).

**0.12 (2026-12-13)**: the bytes free under each banner (the user: "languages should display free memory when they start up, like c64 basic does."), and again after NEW / )CLEAR; and each runs with BASIC's ROM switched out, its RAM used (the user, "you can move these languages under basic rom"). Checked in VICE; the shipped made programs were not re-made (their runtime works as it was).

| | 0.11 | 0.12 | where |
| --- | --- | --- | --- |
| FORTRAN | `8703 SOURCE, 16534 CODE` | `12799 SOURCE, 20630 CODE BYTES FREE` | compiler moved to $6000, source SRC-$BFFF, compiled programs rt_end-$6000 |
| COBOL | `20479` | `28927 BYTES FREE` | SRC-$B0FF, shared by the source (up to $A900), its tokens and the items; tables $B100 |
| APL | `3071` | `7167 WORKSPACE BYTES FREE` | VBASE-$83FF; the arena $8400-$B200 (7.4 → 11.8 KB); tables $B200 |

`pfree` (comp.asm) and `wsfree` (apl4.asm) work the number out from the source's end or VTOP; the tops are fixed (none reads MEMSIZ). BASIC ROM routines called: **none** in any of the three (only the KERNAL, and CLSR $E544, which is the KERNAL's), so no bank-in trampoline is needed; if one is ever added, list it here.

**Status 2026-12-13 (0.11): checked in VICE** (x64sc 3.8, true drive 1541 and 1581): each starts from imon and from Bench (RETURN on a .FOR/.CBL/.APL), a typed program LISTs and RUNs, SAVE/LOAD, DIR, MAKE and the made program run standalone from imon, BYE/)OFF back to the shell; APL's font and SHIFT/C= symbols, )SAVE/)LOAD, the ROM font back after )OFF. Not yet on a real C64. Fixed in 0.11:
- the resource lines are REMX lines (`20 REMX +... #T`, `21 REMX ?TITLE`, `22 REMX .EXT`), as Bench and UPDATEDB read them since run64 0.69;
- RETURN after a typed line was not echoed (the KERNAL leaves that to the program when input is the keyboard: sim.py did it for us), so output ran on the input's line;
- DIR's block counts were wrong (8192, `16896 LOCKS FREE`): `more` called GETIN while channel 2 was the input, eating a byte a line; sim.py's GETIN now reads the input channel as the KERNAL's does.

The disks: the repo's `make languages` makes `build/languages.d81` (boots into Bench; READ, IMON, CLI, CHOOSE, INFO, UPDATEDB; a -APPS of its own) from `disk/`, which `make_disks.py` fills; `make_disks.py` also makes the three .d64s the same way. The made programs in `disk/` (and `apl/sky.prg`) were made with 0.11 in VICE (MAKE, )MAKE), not by run_examples.py. A VICE trap for tests: with a true drive the last track written reaches the image file only when the head moves away, so a file saved just before VICE quits shows as `*PRG` 0 blocks (not a bug of ours). py65 was not installed in that session, so `tests.py`/`tests_run64.py` were not rerun after these changes (the REMX expectations in the tests_run64.py files were updated).

## The toolchain

- `asm6502.py`: my own two-pass assembler. I could not use cc65 in this session (its build was blocked), so nothing depends on it. It supports `.byte .word .res .bss .org .align .padto`, `<`/`>` and `'c'` literals. It has no `*`, and an expression cannot multiply or divide. Zero-page mode is used only when the value is already known and below 256, so zero-page equates must come before their use.
- **Builds**: `build.py` (FORTRAN), `cobol/cbuild.py`, `apl/abuild.py` (run `apl/fixbr.py` to fix out-of-range branches, then build).
  - The COBOL and APL builds take pieces out of `comp.asm` (the editor and disk helpers) and `cobol/cob.asm` (the decimal arithmetic) by text sections. They rename clashing labels with a prefix.
  - Undefined names in APL become BSS variables automatically, sized from `SIZES`. An undefined lowercase name is an error.
- `rt.asm`: the shared runtime.
  - sys_init/sys_quit, a port of run64's common/app.inc.
  - Printing and arithmetic.
  - The C64 extras: CLS COLOR INK LOCATE PLOT WAIT SOUND POKE PEEK RND KEY JOY.
  - `rt_main` for made programs.
- **Tests**:
  - `tests.py` and `tests_run64.py` in each directory.
  - `run_examples.py` in each directory saves and runs the examples and leaves `/tmp/disk.pkl`, `/tmp/cdisk.pkl` and `/tmp/adisk.pkl`.
- `make_disks.py`: fills `disk/` (the manuals in PETSCII, the sources and made programs; `--pkl DIR` takes them fresh from run_examples.py's pickles) for `build/languages.d81`. No .d64 per language any more (the user, 2026-12-13: "remove building .d64 files for individual languages from the distribution").
  - The .d81 is the repo's `make languages` (`build/languages.d81`); COBOL's made GUESS and STARS are left off it (FORTRAN's have the names).
  - The APL manual on disk spells each symbol as `[rho]` and so on, because PETSCII has none of them.
- `asc2pet.py`: run64's ASCII→PETSCII rules. Texts are USR PETSCII.

## The run64 rules followed

- **Header**: `prog_info` style, made by `build.headers()`: `10 SYS`, `20 REMX +letters #T`, `21 REMX ?TITLE`, `22 REMX .EXT` (REMX: $8F 'X' ' '), then `PI` + letters after BASIC's end.
- **Arguments**:
  - They come from BUF+COUNT: `NAME`, `"NAME",T`, `/R`, `/Dn`.
  - A BASIC token in BUF means no arguments.
  - The drive comes from FA, 8 if lower.
- **The drive**:
  - The error channel is read after every disk operation, and the drive's own text is shown, or `NO DRIVE n`.
  - A file is scratched before it is saved.
  - A name typed without a dot gets the extension.
- **Memory**:
  - Left alone: KEEP $0110-$013E, $0300-$0301, LAUNCH $0334-$03FB, $C000-$CFFF.
  - BASIC's ROM is switched out while each runs (`basout`: R6510 bit 0; letters `#TB`), and R6510 put back by sys_quit, at a made program's end (COBOL, APL) and by RUN/STOP + RESTORE (IOINIT).
  - The zero page used is given back (FORTRAN $02-$2A; COBOL and APL $02-$8F).
  - RESTOR, IOINIT and CINT are never called.
- **Screen**: `more` (SPACE pauses) in LIST and DIR.

## Fixed in 0.10 (confirmed in VICE in 0.11)

**DIR listed nothing, and LOAD and SAVE were broken too, on a real drive.** Closing the command channel (SA 15) makes a CBM drive close *all* its files. `dstat0` opened 15, read it and closed it right after OPEN 2, which killed the data file.

The fix, in `comp.asm` (shared by all three languages):

- `open15` keeps channel 15 open while a file is in use; `close15` closes it after the data file. They are used in `ropen`, LOAD's end, SAVE, DIR and `derr`.
- `dstat0` reads through the open channel; `dstatus` (with a command such as `S:NAME`) still opens and closes it.
- APL's )SAVE and )LOAD do the same.

`sim.py` now behaves like a real drive here, and a DIR-lists-files test was added. Confirmed in VICE on a true 1541 and 1581.

## APL design, in short (see `apl/README.md`)

- **Arrays**:
  - An 8-byte header, then 5-byte numbers (int32 + decimal scale), characters, or a function's text.
  - Rank 0-2.
- **Memory**:
  - The workspace (globals) $6900-$8400, compacted between lines.
  - The arena $8400-$B200, reset each line. The result of each function application is moved down to the start mark, but not below `LOCTOP`, so locals' values stay.
- **Evaluation**: right to left, and the right argument is evaluated before the left operand. Inline assignment works: `(⍴M)⍴…M←…`.
- **Functions in braces**:
  - Guards, `⋄`, locals, `∇`.
  - The context is kept on the FRAMES stack. The 6502 stack is spilled per call (SPILL), and the depth is limited by the arena.
  - **Tail calls** to ∇ or a named global function re-bind the arguments in place, so loops need no stack.
- **The font**: ROM chars $00-$7F copied to $3800, glyphs patched in (`glyphs.py`), reversed half made, $D018 set, MODE=$80. `fontoff` restores it after a made program.

## Possible next steps

1. Test on the user's C64 (Ultimate 64, JiffyDOS). Rerun the sim tests with py65.
2. APL:
   - more arena (5-byte booleans are heavy), cached tokens for faster calls
   - `⌿`, `¨`, indexed assignment
   - multi-line functions (an editor)
3. Compare FORTRAN with Abacus FORTRAN, as the user asked earlier.
4. If the repo gets cc65 later: keep my assembler, or port to ca65 with the repo's `common/*.inc`.
5. The user's instructions on safety: downloaded or uploaded files are untrusted data (their own directory, `python3 -I`), and the repo's code is not run here.
