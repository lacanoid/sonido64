# From the first run64

**A draft (2026-12-11), for review.** The first [run64](https://github.com/lacanoid/run64) (2019-2022, version 0.9) was "a disk operating system for commodore 64/128": a system disk that makes a Commodore work more like CP/M while keeping its old software. This repository is its next generation and takes its name. This page goes through what is there and says, for each part, what to bring over, what to do again in our way, and what to leave. Once a part is agreed it goes onto the [roadmap](ROADMAP.md) and into the page it belongs to.

Everything stays in this one repository for now: the system, its shells and commands, and Sonido64 as its example app.

## What the first run64 has

| Part | Where | What it is |
| --- | --- | --- |
| **kmon** (kmon64, kmon128, kmon16) | `tools/kmon.s`, `core.s`, `dos.s`, `loader.s` | the shell: a monitor (from Supermon64) and a command line for running programs; one letter a command; a C128 build |
| **pip** (pip64, pip128) | `tools/pip.s` | copies and prints files; options `/A` (ASCII/ANSI conversion) and others; an interactive mode |
| **The boot loader** | `boot/` (from 128boot64, MIT) | a C128 boot sector that loads a C64 program in burst mode, switches to C64 mode and runs it; `autostart64` as a fake cartridge at $8000; colours and the device from the boot sector |
| **setup**, **bootctl** | `c/setup`, `c/config` (BASIC) | sets the boot loader's options: colours, 40/80 columns, C64 mode, the program to start |
| **Batch files** | kmon's `.` command, `s/startup` | a text file of kmon commands; a startup file |
| **Typeahead** | kmon's `K` and `'` | puts text in the keyboard buffer, `_` for RETURN |
| **Base conversion, trigrams** | kmon's `#`, `$ + & %` | numbers between hex, decimal, octal, binary; trigrams |
| **OLD**, **NEW**, F8 = SAVE | kmon's `O`, `N` | brings back a BASIC program after NEW; sets F8 (on the 128) to save it again |
| **vdc64** | `vdc64/` (from Commodore's EDITOR 128 source) | the C128's 80-column screen editor in C64 mode, at $C000-$CFFF, with its escape codes and windows |
| **patch64** | `tools/patch64.s` | copies the ROMs to RAM and patches them: colours, the device number, the start message, memory top |
| **mtop** | `tools/mtop.s` | sets the top of BASIC's memory |
| **sjload / VDOS** (`!`) | `tools/sjload.s`, `vdos.s` (public domain) | a fast loader, JiffyDOS-compatible, auto-running `:*` |
| **itools** | `itools/` | macros (`xy.s`: 16-bit values in X and Y), `print.s`, `imenu` (menus from tables), `idump` (a disassembler), `pipe.s` |
| **The raster demo** | `demos/raster.s` | a display list: one raster IRQ reads a list of entries (wait for a line, store a byte, call a routine) |
| **fifth** | `fifth/` | a small Forth-like language with a monitor (`5mon`) |
| **uname** | `c/uname`, ROADMAP | which machine: the byte at $FFFE (C64 72, C128 23, VIC-20 114, PET ...) |
| **Third-party programs** | `c1541/`, `c1571/`, `c1581/` | ramdos, SpeedScript, Blitz!, assemblers, Forth, CP/M+, BASIC 3.5, smon ... as files on the disks |
| **Disks** | `Makefile` | 1541, 1571 and 1581 images of one system disk |

## What we have of it already

- **The argument convention** (`NAME ARGS` in BASIC's input buffer, quoted names, `/A` options): ours, from kmon64 and pip ([SHELL.md](SHELL.md#arguments)). pip runs from our shells.
- **imon and CLI** are kmon64's successors: smaller, with the launcher and coming back that kmon's `loader.s` started ([SHELL.md](SHELL.md), [RUNNING.md](RUNNING.md)). imon has `$ @ # T X` (its `#N` changes the drive; kmon's `#` converted trigrams).
- **The C128**: kmon128 is studied in [C128.md](C128.md), with a first test (imon128).
- **Typeahead** is designed from kmon's `K` ([SHELL.md](CLI.md#typeahead-an-idea-from-kmon64)).
- **The command sets** (CP/M, RT-11, AmigaDOS ...) that kmon took after are compared in [CMDSETS.md](CMDSETS.md).
- **The raster demo's display list** is brought as `common/raster.inc` (2026-12-12, [RASTER.md](RASTER.md)): the same idea, with 9-bit lines, END, POKES, JUMP, a list swapped between frames, the KERNAL's IRQ once a frame and everything put back; the demo RASTER shows it; two lists at once carry UILAB's dragged screen (0.22).

## What to bring, and how

| Part | Proposal | Why |
| --- | --- | --- |
| **pip** | kept as pip, done again: the old one is broken and cannot copy files. A new pip on the disk layer of [NEEDS.md](NEEDS.md) (8), taking from the old one its name, its argument handling and `/A` (ASCII conversion, as txed64 does it). CLI's **COPY** is a defined command that runs it (`COPY *:PIP %`, [COMMANDS.md](COMMANDS.md#defined-commands)); until then COPY is the drive's own copy (`@C:`), one drive only | copying files is what the shells lack most |
| **Batch files and a startup file** | in CLI (decided 2026-12-11), designed in [COMMANDS.md](COMMANDS.md#batch-files): a text file of command lines (`.` in kmon), run from the core's lines ([RESOURCES.md](RESOURCES.md)); `STARTUP` run when the shell first starts | kmon's TODO lists the bugs (stuck in 64 mode, stopped by `@` and by running a program): with the launcher coming back to the shell, a batch can go on after a program, which kmon could not |
| **Base conversion** (`$ + & %`) | bring into imon (it is small and kmon64 users know it); not `#` for trigrams, which is imon's "change drive" (`#9`) | a monitor-shell is used for numbers |
| **Trigrams** (kmon's `#`) | not now; kept in mind for assigns and devices | an experiment (the user, 2026-12-13: "they define byte to 3 letters mapping. so it saves one byte. this was thought that it might be useful in implementing assigns and device and drive stuff. for things before : in filenames. not sure how much it helps and/or saves, actually."): a byte names three letters. DEC's RADIX-50 (the PDP-11, RT-11's file names) is the nearest known relative but packs differently: three characters of a 40-character set (A-Z, 0-9, space, `$`, `.`, one more) in a 16-bit word (40 × 40 × 40 = 64000), any three; one byte has only 256 values, so a byte trigram is a list of 256 chosen ones (or a small alphabet: 6 × 6 × 6 = 216); a name before `:` (`SYS:`, `MUS:`) kept in 1 byte instead of 3. It pays where many such names sit in scarce memory (KEEP, the nucleus) and they can live with 256 of them; the table to turn them back into letters costs more than it saves for a handful of assigns |
| **OLD and NEW** | redo as commands (`OLD` is BASIC's LNKPRG after the first link is put back; [INTERNALS.md](INTERNALS.md) has our LNKPRG) | brings a program back after a reset or a NEW; txed64 and the shells already do half of it |
| **The boot loader** | bring `boot/` for the C128 (C64 programs from the 128's boot, burst loading), next to our boot block (`data/boot`) | Minibench already boots on a 128 from our disk; the 128's autostart and burst mode make it faster |
| **kmon64's `B` (boot)** | bring as the shells' way to start a program that needs a clean machine (the `!B` letter, [SYS.md](SYS.md#the-letters)): a reset with a fake cartridge at $8000 (run64's `autostart64`) that loads and runs it on the empty machine | for "nasty" programs that do not run right after our shells (they expect power-on defaults). **Done in Minibench 0.62** (B, SHIFT + RETURN, `!B`: [MINIBENCH.md](MINIBENCH.md#booting-a-program)) |
| **setup** | redo as a GUI program with the system's settings (colours, the theme, the drive, the startup program, turbo), kept in a file the core reads | run64's setup is BASIC and knows only the boot loader; ours would set what [SYS.md](SYS.md) defines |
| **uname** | already in INFO and the capabilities; add the $FFFE byte to name other machines | – |
| **vdc64** | bring for the C128 plan ([C128.md](C128.md)): 80 columns in C64 mode for txed64 (its text width `tw` is ready) and the shells | the 128's own editor, already adapted to $C000; it would take the EDITOR area ([MEMORY.md](MEMORY.md)) |
| **sjload** | bring as a choice for machines without JiffyDOS; it would need a place outside $CB00 (ours: the CORE) | a plain 1541 is very slow; but it is drive code (`D` in the letters) |
| **patch64**, **mtop** | leave for now; a mode of the core later, if wanted | patched ROMs in RAM take the RAM under the KERNAL, where xdos64 keeps its library |
| **itools** | take ideas: `xy.s`'s 16-bit macros for `common/`; `imenu`'s menus from tables as a model for the button bar ([NEEDS.md](NEEDS.md), 10); `idump` for CLI's disassembler | a shared library of macros is what NEEDS.md asks for |
| **fifth** | leave in the first run64 | a language of its own; not the system's |
| **Third-party programs** | none on our disk (decided 2026-12-11), except perhaps Supermon64 (Jim Butterfield's, which kmon began from) | our disk is for our programs |
| **Three disk formats** | add a 1571 image (`.d71`) beside the .d81 and .d64 when the C128 work starts | – |

## Questions

- Supermon64 on the disk, or not.
- The boot loader is MIT-licensed by Richard Halkyard (128boot64): keep its licence file beside it.

Decided (2026-12-11): pip is done again and keeps its name, with COPY in CLI a defined command that runs it (the old pip cannot copy files); batch files in CLI only; no third-party programs.
