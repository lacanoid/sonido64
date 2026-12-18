# Roadmap

What is being worked on, what has been talked about, and how far each thing has got. The open questions are listed together in [UNSETTLED.md](UNSETTLED.md). Status: **done** (in the code, tested in VICE), **partly** (some of it in the code), **designed** (written down in the docs, no code yet), **idea** (talked about, not worked out), **open** (a question to answer first). "Tested on hardware" means on the user's Ultimate 64; most new work has been tested only in VICE so far.

![What is done and what is next](img/diagrams/roadmap.svg)

## The programs

**Consolidating the specs** (2026-12-10, 2026-12-11). The project is **run64**, the next generation of [run64](https://github.com/lacanoid/run64): CLAUDE.md, the project page and this roadmap are rewritten around the system (the aims, the rules as they hold now), with Sonido64 as one of its apps. Open: the repository may later move to another one on GitHub (then the links, the documentation's address and the disk's name, `sonido64.d81`, follow). Sonido64 stays in the system as its example program, and work on it goes on: what it shows an app needs is in [NEEDS.md](NEEDS.md), how to write one in [APPS.md](APPS.md). Everything stays in this one repository for now: first something that works well here, then the system (the OS part) may be forked into a project of its own. What to bring over from the first run64: [FROM-RUN64.md](FROM-RUN64.md).

| Program | Now | Status | Next |
| --- | --- | --- | --- |
| **xdos64**, the core | 0.12 | done: nucleus and launcher, the Ultimate library, the sound driver (small build, the abstract sounds), capabilities, the REU (EBR, partitions, named blocks) | slimming the nucleus; typeahead (SHELL.md) |
| **Minibench**, the shell with a file list | 0.54 | done: list, drives 8-11 and U (hidden), the apps table (`-APPS`, from the apps' lines, `NAME.R64` since 0.51), the short list (0.51), images, running and coming back, mouse, sounds by meaning, kept in the REU | fewer builds; a setting for the sounds |
| **imon**, the small command-line shell | 0.14 | done; 0.14: `NAME /?` (the program's page in READ), `#N` says the drive's kind | kmon64's `K` (typeahead), done better; kept in the REU as Minibench is |
| **CLI**, a bigger build of imon | 0.10 | built: defined commands from `CLI.APP` or built in ([COMMANDS.md](COMMANDS.md)) | the requirement checks, history, assigns |
| **Sonido64**, the sound effect editor | 0.49 | done: editing, ideas, variations, slots, mouse, .SN64 files, the right button's pop-up menus (0.49) | the C= + key commands of GUI.md; help on screen; shaping the abstract sounds (`UI.SN64`) |
| **txed64**, the text and BASIC editor | 0.27 | partly: TEXT, LINES and BASIC modes, load and save, mouse, fast paging, file chooser, scroll bar | selections, cut and paste, undo, find, RENUMBER; the resident build ([EDITOR.md](EDITOR.md)) |
| **INFO**, the system report | 0.14 | done; `/K` (0.14): KEEP in words, the driver slots, the REU's kept blocks and the program cache ([CLI.md](CLI.md#commands)) | – |
| **CHOOSE**, the file chooser command | 0.23 | done; since 0.23 run by programs through xdos64's swap (`common/chooseswap.inc`, READ's O), kept in the REU once loaded (xdos64 0.20), `/T` `/M` `/S` | more callers (txed64's OPEN, MIDIPLAY's, KLANG's), dropping their own choosers ([GUI.md](GUI.md#choosing-a-file)) |
| **ALARM CLOCK** | 0.29 | done: clock, stopwatch, timer, alarm (ALARMS.SN64's 18 sounds, snooze); digital and analog; mouse; the header only the tab's own buttons, the rest in a right-button pop-up menu (0.29). Idea: the alarm kept running in the background (KEEP or the core) | – |
| **BOXES**, **UILAB**, **PLANETS**, **LISSAJOUS**, **BALLS**, **PUZZLE** (demos) | 0.14, 0.13, 0.08, 0.04, 0.10, 0.08 | done (BOXES 0.14: the mac64 skin, text or a checkered bitmap by RASTER, TURBO) | UILAB: the GUI workbench (the user, 2026-12-12): shared GUI code (menus, pop-ups, select controls, skins) is built and tried in UILAB first, then moved into `common/` and the apps; working on UILAB improves the skin and GUI code every app gets |
| **RASTER**, display lists (`common/raster.inc`) and their demo | 0.03 | done (the demo a GUI app in 0.03: the skin, the mouse, the dragged screen by FLD, a raster-time meter, 5 lists, PAL/NTSC shown): WAIT (9-bit lines), POKE, POKES, CALL, JUMP, KERNAL, END; lists swapped between frames; two lists at once (a screen above and below a split: AT, LATE; UILAB 0.22's dragged screen); 4 lists in the demo; VICE PAL and NTSC ([RASTER.md](RASTER.md)), from the first run64's raster demo | the real machine; a stable raster (to the cycle); other programs' raster effects |
| **DEEPNOTE**, the deep note on every SID (demo) | 0.01 | built (2026-12-18): the SIDs found ($D400, $D420-$D7E0, $DE00-$DEE0, at most 8: OSC3 still under the test bit, rising when let go, a raster line apart), all their voices gliding from a random cluster into a chord of D, the filter and volume swelling; the mac64 skin, the mouse; a bitmap by RASTER, the voices' pitches drawn, sprites at the climax; VICE PAL and NTSC with 1, 2, 4 SIDs ([DEEPNOTE.md](DEEPNOTE.md)) | the U64 with its SIDs (the user listens); 8 SIDs (VICE 3.10 has at most 4) |
| **KEYCAPS** (KEYS until 0.04), the keyboard viewer, with sounds | 0.07 | done; key repeat shown live (0.07: which keys repeat, the KERNAL's delay and rate, a bar, the flashes, the repeats counted) | – |
| **CHECKLIST**, a checklist (the release list, `RELEASE.CHK`) | 0.22 | done: states (and "I don't understand the question"), the build written in the list, blanks answered, notes, the pop-up, save (by itself, no question), the ticked count in the title, typing kept when the focus leaves (0.22), run an item's program and come back (a shell), SEND to the Ultimate (`common/usave.inc`); `tools/checkread.py`, `tools/u64get.py` ([CHECKLIST.md](CHECKLIST.md)) | SEND tried on the real Ultimate |
| **ISHOWSPEED**, the disk speed measurer | 0.07 | done: 16 tests timed in cycles (CIA 2's timers), the drive's own name, SPEED.RES and SEND, `tools/speedread.py` ([ISHOWSPEED.md](ISHOWSPEED.md)); measured in VICE (stock ROMs) | the user's figures (U64, JiffyDOS, drives 8 9 10) into [SPEED.md](SPEED.md); drive U |
| **XDOS64N**, the core for new firmware | – | designed ([XDOS.md](XDOS.md#builds-planned)) | needs firmware 3.15 or later to test |
| the C128 (VDC, 80 columns) | – | ideas ([C128.md](C128.md)) | |
| **VI128**, vi in C128 mode (2026-12-14) | 0.03 | built: command and insert modes (counts, `R` in 0.03), motions (`f t ; ,`, `%`, marks, CTRL-D/U), `> <`, `* #`, `:r`, `:n,md`, `:n,mw`, the `:` line's history and `@:`, d c y with motions, counts, one undo, `.`, search, `:s` (plain text, ranges), `:w :q :e :set nu`, HELP (VI128.MD), SEQ and ASCII files, 80 columns on the VDC, 2 MHz ([VI128.md](VI128.md)) | the real C128 (the HELP key); registers, `~` |
| **CLI128**, CLI in C128 mode (2026-12-13) | 0.05 | built: CLI's own commands, the defined ones, programs with arguments and back; 0.05: `HELP NAME`, `NAME /?` (NAME.MD typed a screen at a time, 80 or 40 columns: no READ in C128 mode), `T` fixed ([C128.md](C128.md#c128-mode-built), [CLI.md](CLI.md#help)) | the real C128; C64 programs started in C64 mode |
| **KLANG**, the instrument editor (INSTED up to 0.03) | 0.22 | done: browse, play from the keys, edit, save; the voice test; layers; the gui64 look (0.05); chains (0.07, [SOUND.md](SOUND.md#chains-as-built-2026-12-12)); the scopes (0.20); layers and chains as bands, a part's sound picked from the list (0.22) ([KLANG.md](KLANG.md)) | settings in its resource lines (`KLANG.R64`); the wave table edited |
| **MIDIPLAY**, the MIDI player | 0.27 | done: type 0 and 1, the instrument engine, banks and kits, files to about 4800 notes, a second SID, layers, chains, the REU cache, the track list (mute, solo, another sound), a file's own sounds; 0.27: tight timing (the gates at eighths of a frame from a CIA timer, no drift) and visualizers (G: BARS, ROLL, SPARKS) ([MIDI.md](MIDI.md)) | longer files from the REU when there is one (without: as now) |
| **a MIDI editor** (planned 2026-12-11) | – | idea: a full editor/sequencer for MIDI files, the user's next big sound app | its basic version works without an REU (what fits in memory); with one, its data in the REU (a song outgrows the C64's memory): needs the core's REU services ([NEEDS.md](NEEDS.md#not-yet-met-but-sonido64-will-need)); built on MIDIPLAY's reader and player and the instrument engine |
| **PREFERENCES**, the preferences app (2026-12-12, a GUI app) | 0.01 | **built as PREFS 0.01** (`PREFS.R64`, title PREFERENCES, TOOLS on the .d81): the system's tiny preferences (the colours and the pointer's, turbo, activity on the border, the core, the sounds, the theme, 80 columns, the mouse's port, speed and double-click, the shell at start, key repeat, the default drive), USE (KEEP) and SAVE (the boot sector) ([PREFERENCES.md](PREFERENCES.md)). Still planned: set and save the system's and the shell's (Minibench's) preferences in a window: the theme (light, dark), turbo (OFF, AUTO, ON), the sounds, the default drive, Minibench's view (short list, folders), the mouse; Minibench's in `MB64.CFG`; the system's (a few bytes: the colours, a control byte, e.g. loading the core at start) in the boot disk's boot sector as run64 keeps them ([PREFERENCES.md](PREFERENCES.md)) | first: which settings are the system's and which each app's; a shared reader of `.CFG` lines (Minibench's is 1.1 KB) |
| **SYSINFO**, the system information app (planned 2026-12-12, a GUI app, `SYSINFO.R64`) | 0.05 | built (2026-12-12): INFO's report as a GUI app in four tabs, MACHINE (the type bits, FAST, the KERNAL, JiffyDOS, the CPU's speed, the Ultimate, the capabilities), SOUND (the SIDs, the VIC-II, the VDC), MEMORY (a map of the 64 KB, the TPA, the shell kept, EDITOR, xdos64's core, nucleus and library, the REU and its partitions), DRIVES (8-11: the kind, blocks free, what each can do, 0.05; the Ultimate's drives, drive U), with the mouse; on the .d81 ([SYSINFO.md](SYSINFO.md)) | seen on the U64; the drive kinds on the U64 and sd2iec, CMD; SYSINFO to write what it finds into KEEP_DRIVES; drive_id into `common/` (shared with ISHOWSPEED); more drives (12-30) on a page that scrolls; INFO stays the small command |
| **CALC**, an RPN calculator (asked 2026-12-12: "HP 11C to HP 16C alike, RPN, with full functionality", `CALC.R64`) | 0.08 | all 4 steps built: the RPN core (0.01); the scientific functions and statistics, error numbers, the keypad cleaned up (0.02); INTEGER mode: bases, words of 1-64 bits, the complements, C and G, the bit and double operations; light and dark (0.03); keystroke programs (400 steps, labels, GTO GSB RTN, R/S SST BST PSE, tests, flags, DSZ ISZ DSE ISG), `NAME.CAL` files, opened from Minibench (0.05); the program editor: the listing on the whole screen, steps typed by name, go to, blocks, undo, run and step with the stack beside (0.08) ([CALC.md](CALC.md)) | the 11C's USER mode, labels .0-.9 |
| **REGEX**, a regular expression tester (asked 2026-12-14: "a toy regular expression testing GUI app ... to help us develop regexp engine", `REGEX.R64`) | 0.01 | built: the engine `common/regex.inc` (classes, `\d \w \s \b`, anchors, greedy and lazy repeats with `{n,m}`, alternation, groups 1-9, back references; a step limit, a bounded stack), 136 cases against Python's `re` (`make regextest`, a 6502 simulator or VICE); the app: a pattern and eight lines matched as typed, groups in colour, errors placed, steps, examples, the program in hex, `NAME.RX` test sets ([REGEX.md](REGEX.md)) | the engine in VI128's search and `:s`, txed64's find, the shells' wildcards; case folding; a smaller compiler |
| **READ**, the text reader (asked 2026-12-12: CHECKLIST's reading parts, `READ.R64`) | 0.01 | built (2026-12-12): pages, rows, HOME and CLR, find and next, a small Markdown (headings, setext, bullets, bold, code, links between files, back with ←, 4 kept), word wrap at 40 or 38, the scroll bar and the mouse, the file chooser, EDIT runs txed64 on the text; texts to 31 KB (longer: the first part); on the .d81 ([READ.md](READ.md)) | seen on the U64; txed64 taking a line number (`/Ln`), so EDIT opens at the row read; texts longer than memory (read again from the disk) |
| a partition tool, a RAM disk | – | idea | |
| **SCREEN**, the console driver (the user: "a new improved console driver for run64") | 0.03 | built (2026-12-14): the 1351 for every program (the pointer, the buttons, clicks and double clicks, the wheel, the cell under it, shapes with a hot spot), standalone from CLI (`SCREEN`, `SCREEN OFF`, `SCREEN ?`) in DRIVER0-2; `SCREEN BITMAP`, the text on a hires bitmap under the KERNAL (ink and paper per cell, CHR$(2)/CHR$(130)), not with xdos64; SCRTEST; on the .d81s ([CONSOLE.md](CONSOLE.md)). 0.02 (2026-12-18): `SCREEN FULL`, a raster list in EDITOR in place of CINV (programs add theirs, `SF_LIST`), the pointer every frame, the screen dragged down by its top row (FLD); the guard: parked under the KERNAL for `#E` programs (CHECKLIST, MIDIPLAY, READ, txed64), back after. 0.03 (2026-12-18): `SCREEN MOUSE`, the mouse alone under the KERNAL (944 bytes, 19 in page 2, a copy in DRIVER0), no guard needed | Bench on it; plain SCREEN as MOUSE; FBLINE in the other programs; bitmap with FULL |

## Three main disks (planned; the user, 2026-12-18)

"disks meant for weaker systems should omit programs which won't run or make sense there."

| Disk | For | Format | What |
| --- | --- | --- | --- |
| **plain** | a real C64 with a 1541 (perhaps an REU, a 1351, a joystick) | .d64, 664 blocks | a nice demo: minimal builds, small files (no Ultimate, turbo, JiffyDOS or 1581 code); the small Bench, the sound apps, the demos, a few tunes, READ; no CLI, C128, U64 or test programs |
| **improved** | the U64, VICE, a C128 in C64 mode, other "improved" C64s | .d81 | every C64 feature: the main disk as now, less the C128 programs |
| **C128** | a C128 (in VICE) | .d81, C128 boot block | the C128 programs: CLI128, PREFS128, imon128, VI128, the languages' C128 builds, KICK128 |

A draft for the plain disk (blocks as now, before the minimal builds): RUN64 7, BENCH or MB64 65-79, FBLINE 8, SONIDO64 91, KLANG 87, MIDIPLAY 79 with GM.IN64 25 and a few short tunes, the sounds 10, BOXES 30, LISSAJOUS 12, BALLS 45, RASTER 24, DEEPNOTE 45, PLANETS 47, KEYCAPS 21, ALARM CLOCK 36, the texts: about 650. Left out: XDOS64 (perhaps, with an REU), CLI and BIN, PIP, DUP, SCREEN, NETWORK, PALETTE, ISHOWSPEED, SYSINFO, REGEX, UILAB, CALC (120), CHECKLIST, TXED64, PUZZLE, TESTS, the C128 programs, the help for what is left out.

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
| **Where the library lives:** under the KERNAL (now), or in the REU and fetched into a window for each call | **REU functions: done** (xdos64 0.07, in the REU; 0.08: 3 pages, a window at $FB00); the Ultimate functions and the sound driver: open, to become optional | keeps the RAM under the KERNAL free; without an REU bench and mb64 would have no Ultimate functions |
| **Slimming the nucleus:** the key-release wait (`l_keys`) to the shells, the unused `:*` path dropped | **open** (proposed) | about 50 bytes |
| Output redirection (`NAME ARGS >FILE`) | designed | [XDOS.md](XDOS.md#planned) |
| The COMMANDS and APPS lists kept under BASIC's ROM | designed | [XDOS.md](XDOS.md#where-the-lists-would-live-and-why-under-basics-rom) |
| Routines for lines anywhere in memory (for the lists) | idea | [INTERNALS.md](INTERNALS.md#lines-in-memory-and-our-own-lnkprg) |
| Bringing the core back after a program destroyed it | open | from disk or the REU, when a shell finds the signatures gone |
| A list of the residents below MEMSIZ (Supermon, BASIC extensions) | idea | [MEMORY.md](MEMORY.md#memory-models-where-a-program-runs) |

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
| Defined commands (in `CLI.APP`, a program file) | done in CLI | [COMMANDS.md](COMMANDS.md#defined-commands) |
| Batch files: `NAME.BAT`, `EXECUTE`, `.`, `STARTUP.BAT`, going on after a program | done in CLI 0.20 | [COMMANDS.md](COMMANDS.md#batch-files) |
| Command sets: AmigaDOS first; CP/M, MS-DOS, Unix, VMS, RT-11 | designed | [COMMANDS.md](COMMANDS.md#command-sets) |
| Small command programs for the sets: TYPE, COPY, ASSIGN | idea | |
| Minibench's apps table: which program opens which documents | done (0.45: `.APP` files, `-APPS`; 0.51: the lines inside the apps, `NAME.R64`); a fuller one in the core later | [MINIBENCH.md](MINIBENCH.md#opening-documents-the-apps-table) |
| Assigns (`SYS:` = `8://SYS/`), names of 1 to 4 letters, a small table in the core | designed | [COMMANDS.md](COMMANDS.md#file-specs-and-assigns) |
| Assigns for every program: an xdos64 build hooking the KERNAL's OPEN, LOAD and SAVE; search paths | idea | [XDOS.md](XDOS.md#builds-planned) |
| Resources and resource files: numbered text lines (commands, assigns, apps); icons, sprites and characters written as text | designed (LINES mode built) | [RESOURCES.md](RESOURCES.md) |
| Exit codes beyond how a program ended | open | [SHELL.md](SHELL.md#arguments) |
| **RUN64**, a tiny boot program: tests, preferences, a fast loader (in its own file) when there is no JiffyDOS, then the shell | planned (2026-12-12) | [RUN64.md](RUN64.md) |
| Booting from a reset with KEEP | idea | [SHELL.md](SHELL.md#the-launcher) |
| Minibench's builds: ubench, bench, mb64 now; one build that uses xdos64 when it is there | open | depends on where the library lives |
| Memory models (LOW, LOW8, HIGH, EDITOR, CORE) | done (described) | [MEMORY.md](MEMORY.md#memory-models-where-a-program-runs) |
| **SCAN in PREFS**: an APPS page in PREFS shows the apps table (each app, its letters, the documents it opens) and has the SCAN; Bench's F7 opens PREFS on that page and starts it, and Bench's own scan code goes, in every build (the user, 2026-12-13: "we could perhaps move the a lot scan stuff to preferences from bench anyway. it is rarely used and kind of belongs there"). Until then MB64's F7 runs UPDATEDB | queued (2026-12-13) | PREFS takes an argument for the page (`PREFS /APPS`) |
| **Bench's file menu**: the right button on a file opens a pop-up menu (GUI.md's pop-up menus, `common/popup.inc`): OPEN (the default app), OPEN WITH each other app that claims the file, EDIT (txed64), BOOT, and **GET INFO...** (the user: "let INFO... be GET INFO...", as the Mac's Finder; the file's type, blocks, the app's letters: needs and capabilities, its resource lines, the documents it opens). In Bench (the user: "menu program should not be a separate program."; GET INFO a separate program, GETINFO: "they should be two separate binaries."). Keys too: a key on the chosen file opens the same menu (the user, 2026-12-13: "we need a way to open files in the editor or a non default app or choose among the alternatives. i suggest right mouse button menu", "might make sense to make it a separate program first, like chooser. bench is already quite big."). With it, the drive strip padded: a grey cell each side of "8 9 10 11" (the user, 2026-12-13: "add padding left and right of drive selector, there is a lot of space and it looks a bit ugly now", "when we make menus next"); the strip at columns 7-17, its outer cells clicking the nearest drive, two cells of paper to RUN and SCAN | **built** (Bench 0.69, GETINFO 0.01; [MINIBENCH.md](MINIBENCH.md#the-file-menu)) | |
| **pip**, the file tool, done again (in BIN on the disks, as DUP; copy, print, `/A`; CLI's COPY runs it; [FROM-RUN64.md](FROM-RUN64.md)); it **lists directories** too (and the fake folders, the DEL separators of tools/dirsep.py, as folders: the user, 2026-12-13, "teach pip (dir mode) to show fake directories"; as Bench shows them: a folder line, its files under it, or one folder's files alone); without arguments a loop at `PIP>`, a command a line, ended by an empty line (the user, 2026-12-13: "dup and pip should run in REPL loops which end on empty input line (enter)"; [DUP.md](DUP.md#its-prompt)); and a **hex mode** for a file's bytes, as Supermon's M shows memory (the user, 2026-12-13, "also teach pip to display hex mode ( like supermon does)"): a line of 8 bytes, its offset (for a PRG, the address from its load address), the bytes in hex and as characters, as RT-11's DIR does beside its PIP (the user, 2026-12-13: "directory reading utility for c64 is in a way similar to PIP, so might be sensible to stash it there and use a defined command. pip can also find out true byte file size by reading through."): DIR stays CLI's built-in `$` (quick, the drive's own listing); only with a switch does it run pip (the user: "let the built in stay for dir, use it if give a switch"), e.g. one that reads each file through for its size in bytes, not blocks | done: pip 0.01 ([PIP.md](PIP.md)): copy, print, `/A`, `/H`, `$` with folders, `/L`, `/B`, `PIP>`; CLI 0.18's COPY and `DIR /switch` run it; 0.02 `/F`; 0.03 a copy through a 41.5 KB buffer (LOADed with JiffyDOS) (the user: "buffer data it is copying in memory so that it goes faster"), `A=B+C+D` joins, several sources to a drive, `/V` ([PIP.md](PIP.md#the-copys-buffer)). Not yet: REL files, real directories' paths, CP/M's and RT-11's devices and switches ([PIP.md](PIP.md#beside-cpm-and-rt-11)) | first of four from the first run64: pip, batch files and STARTUP (CLI 0.20), OLD, `$ + & %` |
| **DUP**, the disk tool, beside pip ([DUP.md](DUP.md), a design, 2026-12-13) (named after RT-11's Device Utility Program, PIP's companion there; the user: "call the disk tool DUP"), for the disk level: rearranging and sorting the directory, adding separators (fake folders, as `tools/dirsep.py` does on the computer), changing file types; it reads and writes sectors (the user, 2026-12-13: "together with pip (file tool) we will need a separate disk tool for doing disk level stuff. rearraging sorting directories, adding separators, changing file types and the like. stuff that reads and writes disk sectors."). **Its core is reordering the directory** (the user: "dup will likely have to implement directory ordering function, which reorders directory entries"): read the directory's blocks into memory (a 1541's 144 entries are 4.5 KB, a 1581's 296 are 9.3 KB), move the 30-byte entries into the new order (a sort, by name or type, or one moved up or down, a folder's files kept under their separator), write them back into the same blocks, the chain's links untouched: no file's data moves, so it is quick and nothing is lost if it stops between blocks but the order. Adding a separator and sorting are this plus an entry. **Bench uses it** to move files into a fake folder (the user: "this could be user by bench to enable moving files into fake folders, for example"): a file dragged (or cut and pasted) onto a folder is its entry moved under that separator, by DUP run with the order (as Bench runs PREFS and CHOOSE), so Bench itself stays small; and copying files (to another drive, or a copy beside it) by pip, run the same way ("and pip for copying files"): they stay on the disk, loaded only when needed ("so that they stay external if not needed"). | done: DUP 0.01 ([DUP.md](DUP.md)): INFO, CHECK, BLOCK, SORT, MOVE, FOLDER, TYPE, LOCK, LABEL, NEW, VALIDATE, INIT, SCRATCH, RENAME, DRIVE, `@`, `DUP>`, `/F`; CLI 0.19's FORMAT, RELABEL, VALIDATE run it. Not yet: EDIT, the undo copy, the disk copy ("diskcopy later"), Bench's MOVE | 1541, 1571, 1581 and the Ultimate's images; the directory's blocks through the drive's `U1`/`U2` (block read and write) |

## The interface

| Item | Status | Notes |
| --- | --- | --- |
| One way to ask a question and to type a name | open | Sonido64 and Minibench each have their own |
| C= + key commands in every program | partly | only C= + Q everywhere so far |
| Help on screen: a key that shows all keys | idea; the command line's help built | CLI 0.19: `HELP NAME` and `NAME /?` open `NAME.MD` in READ, pages for CLI, PIP, DUP and the commands; CLI128 0.05 types the page itself in C128 mode ([CLI.md](CLI.md#help)) |
| Tooltips: a button's help on the status line while the pointer rests on it | guideline, not built | [GUI.md](GUI.md); Minibench's small buttons first (`.`, 8 9 10 11, SCAN, TURBO, the back button, the @), a table of texts in HICODE; maybe a shared mechanism in `common/ports.inc` with a table per app |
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
