# From the first run64

The first [run64](https://github.com/lacanoid/run64) (2019-2022, version 0.9) was "a disk operating system for commodore 64/128": a system disk that makes a Commodore work more like CP/M while keeping its old software. This repository is its next generation and takes its name. This page goes through what is there and says, for each part, what to bring over, what to do again in our way, and what to leave (decided 2026-12-11: no third-party programs on our disks). Once a part is agreed it goes onto the [roadmap](ROADMAP.md) and into the page it belongs to.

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
| **vdc64** | `apps/vdc64/` (from Commodore's EDITOR 128 source) | the C128's 80-column screen editor in C64 mode, at $C000-$CFFF, with its escape codes and windows |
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
- **pip**, done again (the old one cannot copy files): [PIP.md](PIP.md), PIP 0.09; CLI's COPY runs it.
- **Batch files and a startup file**: CLI 0.20 ([COMMANDS.md](COMMANDS.md#batch-files)); unlike kmon's, a batch goes on after a program.
- **The boot loader** (`boot/`, 128boot64): here with its source since 0.86 ([boot/](../boot/README.md)), on our disks; a C128 boots RUN64 ([RUN64.md](RUN64.md)); on any disk by DISKUTIL's BOOTBLOCK ([DISKUTIL.md](DISKUTIL.md#bootblock)).
- **kmon64's `B` (boot)**: Minibench 0.62 (B, SHIFT + RETURN, `!B`: [MINIBENCH.md](MINIBENCH.md#booting-a-program)).
- **setup**: PREFS, the system's settings in the boot sector ([PREFERENCES.md](PREFERENCES.md)).
- **The C128**: kmon128 is studied in [C128.md](C128.md); CLI128, IMON128 and VI128 run in C128 mode.
- **Typeahead** is designed from kmon's `K` ([CLI.md](CLI.md#typeahead-an-idea-from-kmon64)).
- **The command sets** (CP/M, RT-11, AmigaDOS ...) that kmon took after are compared in [CMDSETS.md](CMDSETS.md).
- **The raster demo's display list**: `common/raster.inc` and the demo RASTER ([RASTER.md](RASTER.md)).

## Its third-party programs, and ours

| There | What it is | Ours |
| --- | --- | --- |
| Blitz! | a BASIC compiler | CBASIC |
| the assembler, 64forth, figforth | | MASM64, FORTH |
| smon, the monitors; DOS 5.1, the wedge | | imon, CLI |
| fb | a file browser | Bench |
| **dbc64** | a file manager: copies files and more; there is an 80-column one too | Bench, with PIP and DUP |
| editor64, SpeedScript | editors | txed64, CEDIT; no word processor (page layout, printing) |
| **svicc** | vi for the C64, can stay resident | VI128, on the C128 only |
| **edt** | Commodore's clone of VMS EDT | not urgent: there is a vi |
| **hare64** | a fast, simplified BASIC interpreter that mixes with ordinary BASIC | CBASIC compiles a whole program; nothing to mix in |
| **rgb** | the C64's text screen mirrored to the VDC | none; near [apps/vdc64/](../apps/vdc64/README.md) |
| view bam | | DISKUTIL |
| ramdos | the REU as a drive | planned: the RAM disk ([XDOS.md](XDOS.md)) |
| crossref | where a BASIC program uses each variable and line | none |
| BASIC 3.5, sbasic; CP/M+; apple1, emupet | | none |

## What to bring, and how

| Part | Proposal | Why |
| --- | --- | --- |
| **Base conversion** (`$ + & %`) | bring into imon (it is small and kmon64 users know it); not `#` for trigrams, which is imon's "change drive" (`#9`) | a monitor-shell is used for numbers |
| **Trigrams** (kmon's `#`) | not now; kept in mind for assigns and devices | an experiment: a byte names three letters, for names before `:` in file names (assigns, devices). DEC's RADIX-50 (the PDP-11, RT-11's file names) is the nearest known relative but packs differently: three characters of a 40-character set (A-Z, 0-9, space, `$`, `.`, one more) in a 16-bit word (40 × 40 × 40 = 64000), any three; one byte has only 256 values, so a byte trigram is a list of 256 chosen ones (or a small alphabet: 6 × 6 × 6 = 216); a name before `:` (`SYS:`, `MUS:`) kept in 1 byte instead of 3. It pays where many such names sit in scarce memory (KEEP, the nucleus) and they can live with 256 of them; the table to turn them back into letters costs more than it saves for a handful of assigns |
| **OLD and NEW** | redo as commands (`OLD` is BASIC's LNKPRG after the first link is put back; [INTERNALS.md](INTERNALS.md) has our LNKPRG) | brings a program back after a reset or a NEW; txed64 and the shells already do half of it |
| **uname** | already in INFO and the capabilities; add the $FFFE byte to name other machines | – |
| **vdc64** | its source is here ([apps/vdc64/](../apps/vdc64/README.md), 0.86), on the C128 disk; next, for the C128 plan ([C128.md](C128.md)): 80 columns in C64 mode for txed64 (its text width `tw` is ready) and the shells | the 128's own editor, already adapted to $C000; it would take the EDITOR area ([MEMORY.md](MEMORY.md)) |
| **sjload** | bring as a choice for machines without JiffyDOS; it would need a place outside $CB00 (ours: the CORE) | a plain 1541 is very slow; but it is drive code (`D` in the letters) |
| **patch64**, **mtop** | our own: [PATCH64.md](PATCH64.md) (0.84) | patch files instead of fixed patches; beside xdos64 only with an REU, as both need the RAM under the KERNAL |
| **itools** | take ideas: `xy.s`'s 16-bit macros for `common/`; `imenu`'s menus from tables as a model for the button bar ([NEEDS.md](NEEDS.md), 10); `idump` for CLI's disassembler | a shared library of macros is what NEEDS.md asks for |
| **fifth** | leave in the first run64 | a language of its own; not the system's |
| **Three disk formats** | a 1571 image (`.d71`) beside the .d81 and .d64, if wanted (the C128 disk is a .d81 now) | – |

## Questions

- Supermon64 (Jim Butterfield's, which kmon began from) on the disk, or not.
- The boot loader is MIT-licensed (run64, from Richard Halkyard's 128boot64): [boot/LICENSE](../boot/LICENSE).
