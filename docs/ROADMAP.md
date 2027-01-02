# Roadmap

What is being worked on and what comes next. Open questions: [UNSETTLED.md](UNSETTLED.md). Every program's version and page: [README.md](README.md). Status: **done** (in the code, tested in VICE), **partly**, **designed** (in the docs, no code yet), **idea**, **open** (a question to answer first). Most new work is tested in VICE first; the user tests on the Ultimate 64 (latest firmware) from the TO TEST list ([CHECKLIST.md](CHECKLIST.md)).

![What is done and what is next](img/diagrams/roadmap.svg)

## The programs

**0.86: every program improved** (**done**, released 2026-12-31, tested on the U64). Each release improves something in every program.

**0.87, in work** (the user, 2026-12-31). Its three subjects:

- **The sound engine made anew**: one engine for the sound programs, instead of the several below. The KINO64 project has one for its films; what of it we take, and what not: [SOUNDENGINE.md](SOUNDENGINE.md), a proposal to decide on. The tracker follows it.
- **The editor**: one for BASIC and the languages ([EDITORS.md](languages/EDITORS.md)). Built: HOME back to the input in CEDIT and the languages, the languages' editor in a file of its own. To decide: [PROPOSALS.md, 1](PROPOSALS.md#1-the-editor-shared-as-source-not-resident).
- **Short names everywhere** ([PLACES.md](PLACES.md)): DELETE, RENAME, MAKEDIR and txed64 built; left: the chooser, Bench.

The rest: from [PROPOSALS.md](PROPOSALS.md).

**Sound drivers: to reconsider** (**open**, 2026-12-19). There are several: KLING's effect driver (`apps/kling/sound.s`, also xdos64's small build, Bench's sounds), KLANG's and MIDIPLAY's instrument engine (`common/instr.inc`, every SID), the languages' SOUND, NOTE and PLAY (`languages/rt.asm`, the first SID), and programs' own (DEEPNOTE, BALLS, ALARM CLOCK, KEYCAPS, PUZZLE), each finding SIDs, sharing voices and silencing them its own way. To think through: one driver in xdos64 for all (effects and instruments, voices lent between them, every SID), MML on top of it, what a plain C64 keeps.

**A tracker** (**designed**, 2026-12-27: [TRACKER.md](TRACKER.md)). Patterns of notes and drums chained into songs, on KLANG's instruments and DRUM's drums, which must first share the voices. The drum app is built: [DRUM.md](DRUM.md).

**Without an REU, the essentials** (2026-12-19). A plain C64 (one drive, no REU) keeps a working Bench with the mouse and a shell, so programs can be run; others run there as far as they fit. Bigger features may need the REU (xdos64's library and partition): the clipboard past its 256-byte page, the program cache, MML's app, the file API's directories, assigns and RAM disk. Without one they are left out or say so; they do not crash. Shared code may move into xdos64, with a small fallback in each program.

**One repository** (2026-12-10). The project is **run64**, the next generation of [run64](https://github.com/lacanoid/run64); KLING stays as its example app ([NEEDS.md](NEEDS.md), [APPS.md](APPS.md)). Everything stays in this repository for now; the system may later be forked into a project of its own, and the repository may move (then the links and the disk's name, `sonido64.d81`, follow). From the first run64: [FROM-RUN64.md](FROM-RUN64.md).

**UILAB is the GUI workbench** (2026-12-12): shared GUI code (menus, pop-ups, select controls, skins) is built and tried in UILAB first, then moved into `common/` and the apps.

Built programs, with what comes next (versions as of release 0.86):

| Program | Status | Next |
| --- | --- | --- |
| **xdos64**, the core | done, 0.32 ([XDOS.md](XDOS.md)); builds XDOS64, XDOS64O (older firmware), XDOS64S (a plain C64) ([Builds](XDOS.md#builds)) | slimming the nucleus; typeahead ([SHELL.md](SHELL.md)) |
| **Minibench** | done, 0.84 ([MINIBENCH.md](MINIBENCH.md)) | fewer builds |
| **imon** | done, 0.19 ([CLI.md](CLI.md#imon)) | kmon64's `K` (typeahead), done better; kept in the REU as Minibench is |
| **CLI** | done, 0.27 ([COMMANDS.md](COMMANDS.md#a-bigger-shell-cli)) | the requirement checks; assigns in `$` |
| **KLING** | done, 0.59 ([SPEC.md](SPEC.md)) | the C= + key commands of GUI.md; help on screen; shaping the abstract sounds (`UI.SN64`) |
| **txed64** | partly, 0.46 ([EDITOR.md](EDITOR.md)) | selections, cut and paste, undo, find, RENUMBER; the resident build |
| **CHOOSE** | done, 0.32 ([GUI.md](GUI.md#choosing-a-file)) | more callers through the swap (txed64's OPEN, MIDIPLAY's, KLANG's), dropping their own choosers |
| **ALARM CLOCK** | done, 0.34 ([CLI.md](CLI.md#commands)) | idea: the alarm kept running in the background |
| **RASTER** | done, 0.07 ([RASTER.md](RASTER.md)) | a stable raster (to the cycle); other programs' raster effects |
| **DEEPNOTE** | done, 0.15 ([DEEPNOTE.md](DEEPNOTE.md)) | 8 SIDs (VICE 3.10 has at most 4) |
| **CHECKLIST** | done, 0.35 ([CHECKLIST.md](CHECKLIST.md)) | SEND tried on the real Ultimate |
| **ISHOWSPEED** | done, 0.19 ([ISHOWSPEED.md](ISHOWSPEED.md)) | the user's figures into [SPEED.md](SPEED.md); drive U |
| **VI128** | done, 0.04 ([VI128.md](VI128.md)) | the real C128 (the HELP key); registers |
| **CLI128** | done, 0.10 ([C128.md](C128.md#c128-mode-built)) | the real C128 |
| **KLANG** | done, 0.34 ([KLANG.md](KLANG.md)) | settings in its resource lines; the wave table edited |
| **MIDIPLAY** | done, 0.37 ([MIDI.md](MIDI.md)) | a channel's pan, the sustain pedal ([MIDI.md](MIDI.md#how-large-a-file-can-be)) |
| **PREFS** | done, 0.16 ([PREFERENCES.md](PREFERENCES.md)) | which settings are the system's and which each app's; a shared reader of `.CFG` lines |
| **SYSINFO** | done, 0.15 ([SYSINFO.md](SYSINFO.md)) | the drive kinds on the U64, sd2iec, CMD; writing what it finds into KEEP_DRIVES; drive_id into `common/` (shared with ISHOWSPEED); drives 12-30 |
| **CALC** | done, 0.13 ([CALC.md](CALC.md)) | the 11C's USER mode, labels .0-.9 |
| **REGEX** | done, 0.06 ([REGEX.md](REGEX.md)) | the engine in txed64's find, the shells' wildcards; case folding; a smaller compiler |
| **READ** | done, 0.14 ([READ.md](READ.md)) | txed64 taking a line number, so EDIT opens at the row read; texts longer than memory |
| **DISK UTILITY** | partly, 0.05 ([DISKUTIL.md](DISKUTIL.md#built-diskutil-002)): the directory window, UNDO, VALIDATE, PROFILE, BOOTBLOCK | DISK COPY; the partitions and MOUNT, and the RAM disk, with the file API |
| **SCREEN**, the console driver | done, 0.08 ([CONSOLE.md](CONSOLE.md)) | Bench on it; plain SCREEN as MOUSE; FBLINE in the other programs; bitmap with FULL |
| **PIP**, **DUP** | done, 0.10, 0.08 ([PIP.md](PIP.md), [DUP.md](DUP.md)) | PIP: REL files, real directories' paths, CP/M's and RT-11's devices ([PIP.md](PIP.md#beside-cpm-and-rt-11)); DUP: EDIT, the disk copy, Bench's MOVE into a fake folder (by DUP, run as Bench runs PREFS) |
| the languages: FORTRAN, COBOL, APL, FORTH, ALJABR64, XBASE, CBASIC, SNOBOL, PROLOG, MASM64 | done ([LANGUAGES.md](languages/LANGUAGES.md)); ALJABR64 0.05 (steps 1-3, the worksheet and `integrate` of step 4), PROLOG 0.02 (step 1) | PROLOG: steps 2 to 4 ([PROLOG.md](languages/PROLOG.md)); XBASE: INDEX ([XBASE.md](languages/XBASE.md#as-built-001)); ALJABR64: 2D (step 4), plots and the C128 (step 5) ([ALJABR64.md](languages/ALJABR64.md)); FORTH ([FORTH.md](languages/FORTH.md)) |
| **LESSONS**, music theory as a game, in the shell CARDS (`.CRD`) | step 1 built, CARDS 0.03 ([CARDS.md](CARDS.md)): the shell, PIANO, STAFF, practice cards, the phrase player, points, stars and `CARDS.SAV`, the lessons page; all 40 lessons, the course complete ([CURRICULUM.md](CURRICULUM.md)) | step 2: the bitmap band, pictures; step 3: several players ([LESSONS.md](LESSONS.md#in-order)) |
| **INSTALLER**, run64 in a folder of a big drive | Easy install and the update by differences built, 0.03, and home ([INSTALL.md](INSTALL.md#home-as-built-084)) | Custom install |
| INFO, KEYCAPS, the demos, GETINFO, CEDIT, PALETTE, NETUTIL, ASSIGN, CLIP, TASKS | done ([README.md](README.md)) | |

Designed, partly built or ideas:

| Program | Status | Next |
| --- | --- | --- |
| **a MIDI editor** | idea (2026-12-11): an editor and sequencer for MIDI files, the next big sound app, on MIDIPLAY's reader and player | a basic version without an REU; with one, the song in the REU ([NEEDS.md](NEEDS.md#not-yet-met-but-kling-will-need)) |
| **MULANG**, music as text | step 1 built (`tools/mulang.py`, `.MU` to `.MID`; [MULANG.md](languages/MULANG.md)); [MML.md](MML.md)'s sounds and player, its grammar for `PLAY` strings only | step 2: MIDIPLAY opens `.MU` |
| **SNOBOL** | steps 1 to 4 built, SNOBOL128 too ([SNOBOL.md](languages/SNOBOL.md)) | |
| **MASM64**, an assembler and monitor: Turbo Assembler's flavour with ca65's simple forms | steps 1 and 2 built, 0.01 ([ASSEMBLER.md](languages/ASSEMBLER.md)) | step 3: the source in the REU |
| **FORTRAN: `REAL`, `COMPLEX`, the math functions** (the user: "so that it is not so feeble anymore") | built: `REAL`, `COMPLEX` and the functions, on the C64 ([FORTRAN.md](languages/FORTRAN.md)) | `FORMAT` built (0.27); left: an FFT with COMPLEX, FORTRAN128's `REAL` |
| **CBASIC**, Compiled BASIC | 0.03: `MAKE`, files, BASIC's own programs read, programs of 18 KB, `REM ** KF`, `DL` ([CBASIC.md](languages/CBASIC.md#steps)) | `LOAD` of the next one, CLI's `/M`, `RUN "NAME"` and `::` built; `CBASIC128` for V2's language and BASIC 7's control; next: BASIC 7's graphics, sprites, sound |
| **The languages and the REU** | optional, never required (a plain C64 stays): with one, more room, as CBASIC's `RUN` | FORTRAN and COBOL the same way; big arrays there |
| **Assigns: one that names another; one name, several places** (the user's ideas) | built ([FILEAPI.md](FILEAPI.md#as-built-086-the-table)) | several places in `f_open` too |
| **APL and COBOL faster** | built: COBOL 0.26, APL 0.24 ([Benchmarks](languages/LANGUAGES.md#benchmarks)) | |
| **COBOL's big numbers**, packed decimal up to 36 digits; small ones stay binary (the user's idea) | built, COBOL 0.26 ([languages/cobol/README.md](../languages/cobol/README.md#big-numbers-026)) | |
| **One editor for BASIC, the languages, txed64** | designed ([EDITORS.md](languages/EDITORS.md)); step 1 built: the pages shared, CEDIT's parts swapped in | step 2: CEDIT's hooks and its table of commands |
| **ORGEL**, the C64 as a live instrument | steps 1 to 4 built, ORGEL 0.03, fourteen examples ([ORGEL.md](ORGEL.md)): PIANO, ORGAN, BASSES, JANKO, HARMONY, every SID, setups, the arpeggiator, the chord named, the sequencer, a drum machine | delayed (the user, 2026-12-25): step 5, pitch bend and modulation; out as MML and `.MID` |
| **PATCH64**, the ROMs in RAM, patched | 0.03 ([PATCH64.md](PATCH64.md)): `.PATCH` files, genpatch, plain patched BASIC | step 3: NOTAPE, NORS232, KEYS, STAY |
| the C128 (VDC, 80 columns) | ideas ([C128.md](C128.md)) | |

## Three main disks (built in 0.76; the user, 2026-12-18)

"disks meant for weaker systems should omit programs which won't run or make sense there." `make all` builds them (manifests in `disks/`, [BUILD.md](BUILD.md)); `make plain`, `make c128` one; `make u64` uploads them as `run64-plain.d64`, `run64-main.d81`, `run64-c128.d81` with the other disks. A program needing an Ultimate or an REU (`!U`, `!R`, [SYS.md](SYS.md#the-letters)) is left off the plain disk.

| Disk | For | Format | On it |
| --- | --- | --- | --- |
| **plain**, `build/plain.d64` | a stock C64 with a 1541 (an REU, a 1351, a joystick if there) | .d64, C128 boot block | RUN64; KLING, MIDIPLAY, KLANG; MUSIC: TOUR, NOCTURNE, CHAIN; SOUNDS: GAME, ARCADE, DRUMS, SCIFI; DEMOS: BOXES, LISSAJOUS, BALLS, DEEPNOTE, KEYCAPS; SYSTEM: UBENCH, XDOS64S, GM.IN64, UI.SN64 |
| **main**, `build/sonido64.d81` | the U64, VICE, a C128 in C64 mode | .d81 | the system and its apps ([INSTALL.md](INSTALL.md)); the languages, lessons, MIDI files and diagnostics have disks of their own |
| **C128**, `build/c128.d81` | a C128 in its own mode | .d81, C128 boot block | CLI128 (the boot runs it in C128 mode), PREFS128, IMON128, VI128, VDC64, CLI, INFO, FORTRAN128, COBOL128, APL128, FORTH128, SNOBOL128, XBASE128, MASM128, CBASIC128, CLI.APP, README.TXT; HELP: CLI128's pages and the languages' manuals; the languages' sources and benchmarks; HELLO, OOPS |

**The plain disk is built small**: its programs again in `build/plain` with `FEEDBACK=0` (no feedback line) and Bench as UBENCH with `MB_SMALL` (no TURBO, effects, SCAN or E; 71 blocks). Its boot sector: TURBO OFF, the core not loaded (XDOS64S is run from Bench when wanted). Left off: READ and the texts, TXED64, ALARM CLOCK, CALC, CHECKLIST, the shells and BIN, ISHOWSPEED, SYSINFO, NETUTIL, PALETTE, REGEX, PREFS, UILAB, PLANETS, PUZZLE, GETINFO (Bench's GET INFO answers file not found), the tests, the C128 programs. Seen in VICE 3.10 (2026-12-18) on a true 1541 (PAL and NTSC) and the C128 disk on a true 1581.

MB64 (ROM font, 68 blocks) would be a little smaller; the boot sector can name it as the disk's own shell since 0.86 ([PREFERENCES.md](PREFERENCES.md#the-smallest-ones-in-keep)).

## The core (xdos64)

Built: the nucleus and launcher, the Ultimate library, the sound driver, the machine's capabilities, xdos64's version shown by INFO, the REU functions kept in the REU ([XDOS.md](XDOS.md)).

| Item | Status | Notes |
| --- | --- | --- |
| Capabilities: the Ultimate's firmware (`CAP_ULT`), each drive's (`CAP_DRV`), input, preferences | designed | the bytes are reserved and cleared ([SYS.md](SYS.md#capabilities)) |
| Capabilities kept in a file, so a cold start need not test again | open | |
| Requirements: a shell checks a program's needs (`PR_MACH`) against the machine | designed | [SYS.md](SYS.md#capabilities), [COMMANDS.md](COMMANDS.md) |
| The Ultimate functions and the sound driver in the REU too, optional | open | keeps the RAM under the KERNAL free |
| **Slimming the nucleus:** the key-release wait (`l_keys`) to the shells, the unused `:*` path dropped | open (proposed) | about 50 bytes |
| Output redirection (`NAME ARGS >FILE`) | designed | [XDOS.md](XDOS.md#planned) |
| The COMMANDS and APPS lists kept under BASIC's ROM | designed | [XDOS.md](XDOS.md#where-the-lists-would-live-and-why-under-basics-rom) |
| Routines for lines anywhere in memory (for the lists) | idea | [INTERNALS.md](INTERNALS.md#lines-in-memory-and-our-own-lnkprg) |
| Bringing the core back after a program destroyed it | open | from disk or the REU, when a shell finds the signatures gone |
| A list of the residents below MEMSIZ (Supermon, BASIC extensions) | idea | [MEMORY.md](MEMORY.md#memory-models-where-a-program-runs) |

## The REU

Built: finding it (`common/detect.inc`), the EBR, partitions, named blocks, Minibench and CLI kept in the REU ([XDOS.md](XDOS.md#the-reu)).

| Item | Status | Notes |
| --- | --- | --- |
| imon kept the same way | idea | |
| The core itself kept in the REU, put back when a program overwrote it | idea | |
| Reusing the pages of replaced blocks; deleting a block | open | now only a new EBR frees them |
| **Installed as images**: one folder with the .d81 files, assigns choosing what is used; an upgrade is new images | designed, its first step built | [INSTALL.md](INSTALL.md#one-folder-with-images-in-it) |
| **Accessories**: small programs in a movable window over the program that called them | **designed** | [ACCESSORIES.md](ACCESSORIES.md) |
| **Suspending a program to the REU** (CTRL + RESTORE, TASKS) | **partly**: steps 1-2 and part of 3 in xdos64 0.28, TASKS 0.02 | [SUSPEND.md](SUSPEND.md#in-order) |
| **Bigger programs for the languages**: the source in the REU while RUN and MAKE run; the editor and compiler out while a program runs; the source kept far always; big data in the REU; one map shared with the cache, the clipboard, DU.UNDO and suspend | step 1 done in COBOL 0.22 (0.83); FORTRAN's needs its layout changed; step 3 designed, the user decides ([cobol/README.md](../languages/cobol/README.md#keeping-the-source-far-always-step-3-a-design-the-user-decides)) | [LANGUAGES.md](languages/LANGUAGES.md) |
| The RAM disk, the REU's partitions in DISK UTILITY | designed | [DISKUTIL.md](DISKUTIL.md), [XDOS.md](XDOS.md) |

## Shells, commands and files

Built: the launcher, KEEP, arguments ([SHELL.md](SHELL.md), [RUNNING.md](RUNNING.md)); defined commands and batch files in CLI ([COMMANDS.md](COMMANDS.md#defined-commands)); the apps table, `NAME.R64` ([MINIBENCH.md](MINIBENCH.md#opening-documents-the-apps-table)); SCAN in PREFS (PREFS 0.03, [PREFERENCES.md](PREFERENCES.md)); Bench's file menu and GETINFO (Bench 0.69, [MINIBENCH.md](MINIBENCH.md#the-file-menu)); assigns (0.83, [FILEAPI.md](FILEAPI.md#as-built-083-step-4)); PIP and DUP (above); the memory models ([MEMORY.md](MEMORY.md#memory-models-where-a-program-runs)).

| Item | Status | Notes |
| --- | --- | --- |
| File specs `DEVICE:PATH` (`8://BIN/:INFO`) | designed | [COMMANDS.md](COMMANDS.md#file-specs-and-assigns) |
| Command sets: AmigaDOS first; CP/M, MS-DOS, Unix, VMS, RT-11 | designed | [COMMANDS.md](COMMANDS.md#command-sets) |
| Small command programs for the sets: TYPE, COPY | idea (ASSIGN built, 0.83; MOUNT, ALIAS, 0.86) | [CLI.md](CLI.md#commands) |
| Assigns for every program: an xdos64 build hooking the KERNAL's OPEN, LOAD and SAVE | idea (search paths for programs, `C:`, `ACC:` and `APP:`, built, 0.86) | [XDOS.md](XDOS.md#builds) |
| Resources: icons, sprites and characters written as text | icons built ([DESK.md](DESK.md)), the others designed | [RESOURCES.md](RESOURCES.md) |
| Exit codes beyond how a program ended | open | [SHELL.md](SHELL.md#arguments) |
| RUN64's fast loader when there is no JiffyDOS | designed | [RUN64.md](RUN64.md) |
| Booting from a reset with KEEP | idea | [SHELL.md](SHELL.md#the-launcher) |
| Minibench in one build that uses xdos64 when it is there | open | depends on where the library lives |

## The interface

| Item | Status | Notes |
| --- | --- | --- |
| One way to ask a question and to type a name | open | KLING and Minibench each have their own |
| C= + key commands in every program | partly | only C= + Q everywhere so far |
| Help on screen: a key that shows all keys | idea; the command line's help built | `HELP NAME`, `NAME /?` ([CLI.md](CLI.md#help)) |
| Tooltips on the status line | guideline; built in CALC and UILAB | [GUI.md](GUI.md); Minibench's small buttons next (`.`, the drives, SCAN, TURBO, the back button, the @), maybe shared in `common/ports.inc` |
| Sounds for clicks and errors | done in Minibench | with xdos64; KLING and txed64 not yet |
| Fonts as build-time variants, one option for all programs | designed | [GUI.md](GUI.md); Minibench has `MB_ROMFONT` |

## The documentation

| Item | Status |
| --- | --- |
| Diagrams on every page, drawn by `tools/diagrams.py` (`make diagrams`) | done |
| The user's manual on the disk (`MANUAL.TXT` and the others) | done; to keep up with the programs |
| This roadmap | kept up with each change |
