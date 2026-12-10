# Roadmap

What is being worked on, what has been talked about, and how far each thing has got. The open questions are listed together in [UNSETTLED.md](UNSETTLED.md). Status: **done** (in the code, tested in VICE), **partly** (some of it in the code), **designed** (written down in the docs, no code yet), **idea** (talked about, not worked out), **open** (a question to answer first). "Tested on hardware" means on the user's Ultimate 64; most new work has been tested only in VICE so far.

![What is done and what is next](img/diagrams/roadmap.svg)

## The programs

| Program | Now | Status | Next |
| --- | --- | --- | --- |
| **Sonido64**, the sound effect editor | 0.26 | done: editing, the five first steps of CLAUDE.md, ideas, variations, slots, mouse, .SN64 files | the C= + key commands of GUI.md; help on screen |
| **Minibench**, the shell with a file list | 0.26 | done: list, drives 8-11 and U, images, running and coming back, sounds with xdos64, kept in the REU | fewer builds (below); a setting for the sounds |
| **imon**, the small command-line shell | 0.06 | done | keep itself in the REU, as Minibench does (a few lines) |
| **amon**, a bigger build of imon | 0.02 | built: defined commands from `AMON.APP` or built in ([SHELL.md](SHELL.md#amon)) | next: the requirement checks, history, assigns |
| **xdos64**, the core | 0.06 | done: nucleus and launcher, the Ultimate library, the sound driver, capabilities, the REU (EBR, partitions, named blocks) | where the library lives (open, below); slimming the nucleus |
| **XDOS64N**, the core for new firmware | – | designed ([XDOS.md](XDOS.md#builds-planned)) | needs a machine with firmware 3.15 or later to test |
| **txed64**, the text and BASIC editor | 0.05 | partly: TEXT, LINES and BASIC modes (F1 converts), load and save, close box, mouse, fast paging | selections, cut and paste, undo, find, go to, RENUMBER, ASCII; the resident build at $C000 ([EDITOR.md](EDITOR.md)) |
| **INFO**, the system report | 0.08 | done: machine, video, SIDs, REU and its partitions, Ultimate, xdos64, drives | – |
| **CHOOSE**, the file chooser command | 0.03 | done | – |
| a partition tool | – | idea | show and change the REU's partitions (as INFO shows them, made editable) |
| a RAM disk | – | idea | a drive in an REU partition |

## The core (xdos64)

| Item | Status | Notes |
| --- | --- | --- |
| The nucleus at $CF00, with the launcher | done | [XDOS.md](XDOS.md#the-nucleus-cf00); 215 bytes, ends at $CFD6 |
| The Ultimate library under the KERNAL, called through the stub | done | [XDOS.md](XDOS.md#the-ultimate-library) |
| The sound driver and the UI sounds in the core | done | [XDOS.md](XDOS.md#the-sound-driver); Minibench uses them |
| Capabilities: the machine's (PAL/NTSC, C128, REU, JiffyDOS, Ultimate) | done | [SYS.md](SYS.md#capabilities); the second SID and the VDC not tested at the start yet |
| Capabilities: the Ultimate's firmware (`CAP_ULT`), each drive's (`CAP_DRV`), input, preferences | designed | the bytes are reserved and cleared |
| Capabilities kept in a file, so a cold start need not test again | open | |
| Requirements: a shell checks a program's needs (`PR_MACH`) against the machine | designed | [SYS.md](SYS.md#capabilities), [COMMANDS.md](COMMANDS.md) |
| xdos64's version in the nucleus, shown by INFO | done | $CFDD |
| **Where the library lives:** under the KERNAL (now), or in the REU and fetched into a window for each call | **REU functions: done** (xdos64 0.07, in the REU; 0.08: 3 pages, a window at $FB00); the Ultimate functions and the sound driver: open, to become optional | keeps the RAM under the KERNAL free; without an REU mb64 and mb64m would have no Ultimate functions |
| **Slimming the nucleus:** the key-release wait (`l_keys`) to the shells, the unused `:*` path dropped | **open** (proposed) | about 50 bytes |
| Output redirection (`NAME ARGS >FILE`) | designed | [XDOS.md](XDOS.md#planned) |
| The COMMANDS and APPS lists kept under BASIC's ROM | designed | [XDOS.md](XDOS.md#where-the-lists-would-live-and-why-under-basics-rom) |
| Routines for lines anywhere in memory (for the lists) | idea | [INTERNALS.md](INTERNALS.md#lines-in-memory-and-our-own-lnkprg) |
| Bringing the core back after a program destroyed it | open | from disk or the REU, when a shell finds the signatures gone |
| A list of the residents below MEMSIZ (Supermon, BASIC extensions) | idea | [SYS.md](SYS.md#memory-models-where-a-program-runs) |

## The REU

| Item | Status | Notes |
| --- | --- | --- |
| Finding the REU and its size (shared by INFO and xdos64, keeps what the REU holds) | done | `common/detect.inc` |
| The EBR in the REU's last page | done | [XDOS.md](XDOS.md#the-ebr) |
| Partitions written as Supermon writes addresses (`XDOS 06 07,RAMDISK 00 03`), from the build or XDOS64's command line | done | [XDOS.md](XDOS.md#partitions) |
| Named blocks moved in whole pages | done | `rx_put`, `rx_get` |
| Minibench kept in the REU, brought back by the launcher | done | a few milliseconds instead of half a minute |
| imon kept the same way | idea | a few lines in imon |
| The core itself kept in the REU, put back when a program overwrote it | idea | |
| Reusing the pages of replaced blocks; deleting a block | open | now only a new EBR frees them |
| Swapping the whole TPA out and back (suspending a program) | idea | |
| The partition tool, the RAM disk | idea | see the programs |

## Shells, commands and files

| Item | Status | Notes |
| --- | --- | --- |
| The launcher, KEEP, arguments in BUF and COUNT | done | [SHELL.md](SHELL.md), [RUNNING.md](RUNNING.md) |
| File specs `DEVICE:PATH` (`8://BIN/:INFO`) | designed | [COMMANDS.md](COMMANDS.md#file-specs-and-assigns) |
| Defined commands (in `AMON.APP`, a program file) | done in amon | [COMMANDS.md](COMMANDS.md#defined-commands) |
| Command sets: AmigaDOS first; CP/M, MS-DOS, Unix, VMS, RT-11 | designed | [COMMANDS.md](COMMANDS.md#command-sets) |
| Small command programs for the sets: TYPE, COPY, ASSIGN | idea | |
| Minibench's `APPS` list: which program opens which documents | designed | [MINIBENCH.md](MINIBENCH.md#opening-documents-apps-planned) |
| Assigns (`SYS:` = `8://SYS/`), names of 1 to 4 letters, a small table in the core | designed | [COMMANDS.md](COMMANDS.md#file-specs-and-assigns) |
| Assigns for every program: an xdos64 build hooking the KERNAL's OPEN, LOAD and SAVE; search paths | idea | [XDOS.md](XDOS.md#builds-planned) |
| Resources and resource files: numbered text lines (commands, assigns, apps); icons, sprites and characters written as text | designed (LINES mode built) | [RESOURCES.md](RESOURCES.md) |
| Exit codes beyond how a program ended | open | [SHELL.md](SHELL.md#arguments) |
| Booting from a reset with KEEP | idea | [SHELL.md](SHELL.md#the-launcher) |
| Minibench's builds: mb64u, mb64, mb64m now; one build that uses xdos64 when it is there | open | depends on where the library lives |
| Memory models (LOW, LOW8, HIGH, EDITOR, CORE) | done (described) | [SYS.md](SYS.md#memory-models-where-a-program-runs) |

## The interface

| Item | Status | Notes |
| --- | --- | --- |
| One way to ask a question and to type a name | open | Sonido64 and Minibench each have their own |
| C= + key commands in every program | partly | only C= + Q everywhere so far |
| Help on screen: a key that shows all keys | idea | |
| Sounds for clicks and errors | done in Minibench | with xdos64; Sonido64 and txed64 not yet |
| Fonts as build-time variants, one option for all programs | designed | [GUI.md](GUI.md); Minibench has `MB_ROMFONT` |

## The documentation

| Item | Status |
| --- | --- |
| Diagrams on every page, drawn by `tools/diagrams.py` (`make diagrams`) | done |
| The user's manual on the disk (`MANUAL.TXT` and the others) | done; to keep up with the programs |
| This roadmap | kept up with each change |

## Testing on hardware

To try on the Ultimate 64 (firmware before 3.15, JiffyDOS, drives 8 = 1541, 9 = sd2iec, 10 = the software IEC drive), with its REU switched on:

- xdos64 0.06: the sounds in Minibench, Minibench coming back from the REU, the partitions (`XDOS64 REU:...` from imon), INFO's REU and xdos64 lines.
- txed64 0.05: paging; F1 through TEXT, LINES and BASIC; saving and opening a LINES file.
