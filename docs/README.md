# Documentation

**run64**, a small system for the Commodore 64, the next generation of [run64](https://github.com/lacanoid/run64). The aim is a collection of nice, interoperable, user-friendly **sound apps** (KLING, MIDIPLAY, KLANG and more); the system (the core xdos64, the shells Minibench, imon and CLI, the commands, the boot cartridges) grows as their by-product ([NEEDS.md](NEEDS.md)). Back to the [project page](../README.md) (download, building, KLING's keys, the changelog).

**Latest release: 0.86** (2026-12-31). What is new: the [changelog](CHANGELOG.md), by release; what to try on the machine: the [TO TEST list](../data/examples/totest.chk.txt). Every program with its version: [the programs](#the-programs), below.

## The documents

Every page here, the most important first within each group and the groups in order. On the disk, a short manual in text files, `MANUAL.TXT` and the ones it lists (sources in `data/manual/`), opened from Minibench.

### Start here

- [FEATURES.md](FEATURES.md): what is fancy here, the fanciest first.
- [SCREENSHOTS.md](SCREENSHOTS.md): every program on its screen.
- [PROPOSALS.md](PROPOSALS.md): **to decide**, for 0.87: the languages, libraries, sound and screens, with measurements and prototypes.
- [ROADMAP.md](ROADMAP.md): what is queued, in order, and what is planned; how far each project has got.
- [NEW-PROGRAM.md](NEW-PROGRAM.md): a new program for run64, for people and agents in a project of their own: the starter program, the rules, testing in VICE.
- [APPS.md](APPS.md): how to write an app for run64, KLING the worked example; the way into everything below.
- [GLOSSARY.md](GLOSSARY.md): the words used throughout.

### The sound apps

- [SPEC.md](SPEC.md): KLING, the sound effect editor (Sonido64 until 0.54): the effects, the driver, the editor.
- [MIDI.md](MIDI.md): MIDIPLAY, MIDI files on one to eight SIDs with an instrument library (`GM.IN64`).
- [KLANG.md](KLANG.md): KLANG, the instrument editor: browse a library, play it from the keyboard, change its bytes.
- [ORGEL.md](ORGEL.md): ORGEL, the C64 as a live instrument: every SID, piano, two manuals, basses, Jankó, an arpeggiator, a sequencer and a drum machine; steps 1 to 4 built.
- [HARMONIX.md](HARMONIX.md): HARMONIX, an additive synthesizer on ORGEL's keyboards: organ stops as sliders, each a SID voice, and their shape over time.
- [DRUM.md](DRUM.md): DRUM, a drum machine: eight pads of drums you design, 48 ready patterns, meters, songs.
- [TRACKER.md](TRACKER.md): the tracker, a design.
- [LESSONS.md](LESSONS.md): music lessons as a game, card stacks played by the CARDS shell (`.CRD`), notation and chord names; all 40 lessons built (the course's five disks).
- [CURRICULUM.md](CURRICULUM.md): the long plan for the lessons, 40 on five disks.
- [CARDS.md](CARDS.md): CARDS, stacks of cards: the lessons' shell, how a stack is written, its actions.
- [SYNTHESIS.md](SYNTHESIS.md): the SID as a synthesizer: an instrument's 16 bytes as a synth patch, with recipes.
- [SOUND.md](SOUND.md): the sound layer the apps share: notes, the SIDs, the engine, layers and chains.
- [MULANG.md](MULANG.md): MULANG, a language for music after Tunecraft; step 1 built.
- [MML.md](MML.md): music as text, a design: BASIC 7's and GW-BASIC's PLAY, and run64's.
- [FILES.md](FILES.md): KLING's files.
- [DEEPNOTE.md](DEEPNOTE.md): DEEPNOTE, the deep note on every SID found.

### The other apps

- [EDITOR.md](EDITOR.md): txed64, the text and BASIC editor.
- [READ.md](READ.md): READ, the text reader: a page at a time, a little Markdown, links between texts.
- [CALC.md](CALC.md): CALC, an RPN calculator as the classic scientific and programmer's ones, with keystroke programs.
- [CHECKLIST.md](CHECKLIST.md): CHECKLIST and the build's `RELEASE.CHK`, ticked off on the real machine.
- [SYSINFO.md](SYSINFO.md): SYSINFO, INFO's report in a window with tabs.
- [DISKUTIL.md](DISKUTIL.md): DISK UTILITY, the GUI disk app on DUP's routines (steps 1-3 built).
- [INSTALL.md](INSTALL.md): INSTALLER, run64 copied to a big drive and running from a folder there.
- [PLACES.md](PLACES.md): standard places: `APP:`, `ACC:`, `MUS:` ... and their folders; what is proposed next (`ETC:`, settings).
- [TABLES.md](TABLES.md): proposed for 0.87: bookmarks, contacts, events and a media library as tables, for every language.
- [ISHOWSPEED.md](ISHOWSPEED.md): ISHOWSPEED, how fast is the disk.
- [PALETTE.md](PALETTE.md): PALETTE, the Ultimate 64's colours.
- [NETUTIL.md](NETUTIL.md): NETUTIL, a network utility through the Ultimate.
- [RASTER.md](RASTER.md): RASTER, display lists and raster effects as data (`common/raster.inc`).

### The shells and commands

- [MINIBENCH.md](MINIBENCH.md): Minibench, the file list: the short list, fake folders, the drives, TURBO.
- [DESK.md](DESK.md): DESK, a desktop of icons that start programs; how icons are written, `-ICONS` and `-DESK`.
- [SHELL.md](SHELL.md): what every shell shares: the launcher, arguments, coming back from a program.
- [RUNNING.md](RUNNING.md): running a program and coming back, step by step.
- [CLI.md](CLI.md): imon and CLI, the command-line shells, and the commands run from them.
- [COMMANDS.md](COMMANDS.md): internal and defined commands, command sets, file specs, batch files.
- [RUN64.md](RUN64.md): RUN64, the disk's first file, the boot program.
- [CARTRIDGE.md](CARTRIDGE.md): the boot cartridges KICK64 and KICK128.
- [PIP.md](PIP.md): PIP, the file tool: copy, print, hex, the directory.
- [DUP.md](DUP.md): DUP, the disk tool: check, sort, move, folders, undo.
- [SUSPEND.md](SUSPEND.md): CTRL + RESTORE suspends a program to the REU; TASKS resumes it (steps 1-2 built).
- [PATCH64.md](PATCH64.md): PATCH64, the ROMs in RAM, patched by patch files.
- [CLIPBOARD.md](CLIPBOARD.md): the clipboard shared by the apps, and CLIP.
- [CEDIT.md](CEDIT.md): CEDIT, BASIC's editor made better, resident at $C000.
- [EDITORS.md](EDITORS.md): one editor for BASIC, the languages and txed64: a design.
- [REGEX.md](REGEX.md): regular expressions (`common/regex.inc`) and their test app.
- [CMDSETS.md](CMDSETS.md): AmigaDOS, CP/M, RT-11, MS-DOS, Unix and VMS commands side by side.

### The system: conventions for every program

- [GUI.md](GUI.md): the user interface: the screen, colours, controls, keys, input devices, typing, choosing a file, selections.
- [ACCESSORIES.md](ACCESSORIES.md): accessories, small programs in a window over a waiting program: a design.
- [SYS.md](SYS.md): the system: ROM names, capabilities, turbo, starting and quitting, versions and builds.
- [MEMORY.md](MEMORY.md): the memory map, the zero page, KEEP, the core, memory models, the REU.
- [DEVICES.md](DEVICES.md): interrupts and timing, files and drives, the keyboard.
- [XDOS.md](XDOS.md): xdos64, the core: the nucleus, the launcher, the Ultimate library, the sound driver, the REU.
- [FONT.md](FONT.md): chars14_mac: ink and paper, the interface pieces.
- [GLYPHS.md](GLYPHS.md): the interface symbols by function, across character sets, each with a name.
- [CONSOLE.md](CONSOLE.md): the console driver SCREEN: the pointer, raster lists, a bitmap mode.
- [RESOURCES.md](RESOURCES.md): numbered text lines in memory and on disk: `NAME.R64`, `NAME.CFG`, assigns, icons.
- [PREFERENCES.md](PREFERENCES.md): the system's preferences in the boot sector, PREFS, and the shell's `MB64.CFG`.
- [FILEAPI.md](FILEAPI.md): the file API and assigns; steps 1 to 4 built.
- [FASTDISK.md](FASTDISK.md): **to decide**: `LOAD`, `SAVE` and files past the serial bus on the Ultimate, for every program.
- [SPRITES.md](SPRITES.md): the sprite multiplexer (`common/spritemux.inc`).

### The languages

- [LANGUAGES.md](LANGUAGES.md): FORTRAN, COBOL and APL on the machine itself, their editors and stand-alone programs; with [languages/README.md](../languages/README.md), the code.
- [FORTH.md](FORTH.md): FORTH, an interactive Forth with `.FTH` files and MAKE.
- [ALJABR64.md](ALJABR64.md): ALJABR64, symbolic math: a worksheet and a prompt, exact numbers, expand, diff, solve, rules.
- [BASICWORDS.md](BASICWORDS.md): BASIC's screen, key and sound words (Sinclair's and V2's) in each language.
- [XBASE.md](XBASE.md): xBase, a dot prompt and dBase III's language on `.DBF` tables; built (0.02): BROWSE, forms with GET and READ.
- [SNOBOL.md](SNOBOL.md): SNOBOL, SNOBOL4's patterns as values; steps 1 to 4 built, SNOBOL128 too.
- [CLAY64.md](CLAY64.md): CLAY64, a language to write run64's programs in instead of assembler; the trial's results.
- [PANELS.md](PANELS.md): a design: a program's screen described as a list of controls.
- [PROLOG.md](PROLOG.md): PROLOG, facts, rules and questions; step 1 built.
- [ASSEMBLER.md](ASSEMBLER.md): MASM64, an assembler behind the languages' editor, with a monitor.
- [NAMES.md](NAMES.md): the names tables (`C64.SYM`): the C64's addresses by name, for MASM64 and others; `SET` and `SHOW` for CLI, designed.
- [FORTRAN.md](FORTRAN.md): `REAL`, `COMPLEX` and the math functions in FORTRAN.
- [CBASIC.md](CBASIC.md): CBASIC, Compiled BASIC: BASIC V2 behind the languages' editor, compiled by `RUN`; files and `MAKE` too; `CBASIC128`, and what BASIC 7's commands need.

### C128 mode

- [C128.md](C128.md): run64 in C128 mode: CLI128, PREFS128, the languages' C128 builds.
- [VI128.md](VI128.md): VI128, vi on the 80-column screen.

### Designs not built yet

- [WWW64.md](WWW64.md): WWW64, a web browser: a proxy on Linux turns pages into screens, the C64 reads them over the Ultimate's network; designed.
- [NEEDS.md](NEEDS.md): what the apps still need from the system.
- [UNSETTLED.md](UNSETTLED.md): every question not yet decided, in one list.
- [PARTITIONS.md](PARTITIONS.md): partitions and big drives, made to look like folders.
- [DIRLIST.md](DIRLIST.md): one directory module and one list view for every program.
- [FROM-RUN64.md](FROM-RUN64.md): what the first run64 has and what to bring over.

### Building, measuring, testing

- [BUILD.md](BUILD.md): the Makefile and the disks' manifests (`disks/NAME.disk`, `tools/mkdisk.py`); with [CLAUDE.md](../CLAUDE.md), the rules and the layout of the repository.
- [SPEED.md](SPEED.md): what is fast on a C64 and what is slow, disks especially.
- [U64.md](U64.md): the user's Ultimate 64, for agents: when it does not answer, its files and drives, the turbo.
- [VICE.md](VICE.md): running and debugging in VICE, for agents: other runs beside yours, what looks like a crash and is none, oddities.
- [SIZES.md](SIZES.md): the programs, the build options, the modules, with diagrams (made by `make sizes`).
- [ROOM.md](ROOM.md): what is left in each program and shared area, and where to win more.
- [FEEDBACK.md](FEEDBACK.md): the feedback line in development builds (`tools/fbread.py`).
- [INTERNALS.md](INTERNALS.md): implementation details kept for reference.

### Reference and history

- [ROM.md](ROM.md): the BASIC and KERNAL routines each program uses and their zero page (made by `make docindex`).
- [EVOLUTION.md](EVOLUTION.md): how run64 grew, in pictures, the newest on top (`docs/img/evolution.txt`).
- [CHANGELOG-OLD.md](CHANGELOG-OLD.md): what changed up to 0.83.
- [FIGURES.md](FIGURES.md): every figure and table, numbered (made by `make docindex`).
- [QUOTES.md](QUOTES.md): the user's words behind the designs, by document.
- [img/](img/): screenshots and diagrams.

## The programs

What each program is, its page, its version and state; the plans are in the [roadmap](ROADMAP.md).

### Apps: opened from Minibench

| App | Opens | Version | Read |
| --- | --- | --- | --- |
| [**KLING**](https://github.com/lacanoid/sonido64/blob/main/README.md) (until 0.54 Sonido64), the sound effect editor | `.SN64` tables | 0.59 | [SPEC.md](SPEC.md): the effects, the driver, the editor · [FILES.md](FILES.md): its files · [keys](https://github.com/lacanoid/sonido64/blob/main/README.md#keys) |
| [**READ**](READ.md), the text reader, as `more` and `less` | `.TXT` and `.MD` texts, SEQ and USR files | 0.14 | [READ.md](READ.md) · pages, finds, a small Markdown (headings, bullets, bold, code, links between files); EDIT runs txed64 on the text |
| [**txed64**](EDITOR.md), the text and BASIC editor | `.BAS .CFG .BAT .CMD` files, BASIC programs, resource files; any file with E in Minibench or EDIT in READ | 0.46 | [EDITOR.md](EDITOR.md) |
| [**CHECKLIST**](CHECKLIST.md), a checklist to tick off: the build's release list, `RELEASE.CHK` | `.CHK` lists (text), `.ANS` answers | 0.35 | [CHECKLIST.md](CHECKLIST.md) · the wheel scrolls; runs an item's program and comes back (a shell); SEND to the Ultimate; `tools/checkread.py`, `make u64watch` read the results |
| [**FORTRAN, COBOL, APL, FORTH, ALJABR64, XBASE, CBASIC, MASM64, SNOBOL, PROLOG**](LANGUAGES.md), the languages (C64 and C128 builds), shells of their own | `.FOR .CBL .APL .DBF .XB64 .FTH .ALJ .BAS .ASM .SNO .PL` (RUN runs, OPEN loads) | FORTRAN 0.28 (C128 0.30; C64: `REAL`, `COMPLEX` and the math functions; `FORMAT`), COBOL 0.27 (C128 0.29) with .DBF, relative files, groups and REDEFINES, numbers to 36 digits, APL 0.25, FORTH 0.09 (CAVE, a text adventure; C64: the editor, .FTH files, our words, FILE words), ALJABR64 0.06 (C64: the worksheet, the `>` prompt: exact numbers, rules and sets, `use "FILE"`, expand, simplify, diff, solve, factor, polynomial division and GCD), XBASE 0.03 (C64: a dot prompt on `.DBF` tables, BROWSE, forms), CBASIC 0.04 (C128 0.04: BASIC V2 compiled by RUN; MAKE, files), MASM64 0.02 (C64: an assembler and monitor; MAKE, the C64's names), SNOBOL 0.02 (C128 0.02: text and patterns) , PROLOG 0.02| [LANGUAGES.md](LANGUAGES.md) |

### Shells: where programs are started

| Shell | What | Version | Read |
| --- | --- | --- | --- |
| [**RUN64**](RUN64.md) | the disk's first file (`LOAD"*",8` and `RUN`; a C128 boots it): on anything but a C64 `RUN64 NEEDS A C64`; on a C64 the tiny preferences into KEEP (the boot sector's colours), then the shell (Minibench; xdos64 first when the preferences say), used once; no fast loader yet | the release (`RELEASE`) | [RUN64.md](RUN64.md) |
| [**KICK64**](CARTRIDGE.md) | the boot cartridge (`build/kick64.crt`, 16 KB, Magic Desk): at power-on the machine, drives 8-11 with their disks, and a menu of what they can start, one key each (run64, C64 OS, GEOS, a disk's program, your own lines from `KICK.MNU`; 8 9 0 a floppy); run64 after 2 s when it is found, else the chosen drive's first; a drive's directory, INFO, plain BASIC; off before anything runs | 0.08 | [CARTRIDGE.md](CARTRIDGE.md) |
| [**KICK128**](CARTRIDGE.md#kick128-kick64-as-a-c128-function-rom-built) | KICK64 as a C128 function ROM (`build/kick128.bin`, 32 KB, internal socket or external; `build/kick128.crt`, C128): a line at the 128's start, ALT keeps C128 mode and its BOOT, else KICK64 in C64 mode | 0.06 | [CARTRIDGE.md](CARTRIDGE.md) |
| [**Minibench**](MINIBENCH.md) (ubench, bench, mb64) | a file list: RETURN runs, or opens a document in the app that claims it (an app, `NAME.R64`, listed as `NAME`, type `APP`, says in its resource lines); a long directory opens in the short list (apps, documents, folders; A or the `.` button: all); drives 8-11 and the Ultimate's files; on a U64 TURBO OFF, AUTO (a program marked turbo-OK runs at full speed) or ON; comes back to the same place, after a reset too (the REU, MB64.CFG); B boots a program or a whole disk image, SHIFT+B the disk in drive 8 | 0.84 | [MINIBENCH.md](MINIBENCH.md) · [RUNNING.md](RUNNING.md): running a program and coming back |
| [**DESK**](DESK.md) | icons that start programs, as Workbench's: pages of them, placed as you like, dragged by the mouse; RETURN or two clicks starts, C= + A adds one; kept in `-DESK` | 0.01 | [DESK.md](DESK.md) |
| [**FLY**](DESK.md#fly-a-trial) | a trial: DESK with groups of icons and sliding between them at the screen's edge; its own desk, `-FLY` | 0.01 | [DESK.md](DESK.md#fly-a-trial) |
| [**imon**](CLI.md#imon) | a command line: `NAME ARGS`, `$ @ # X ?` | 0.19 | [CLI.md](CLI.md#imon) |
| **CLI** | a bigger build of imon: defined commands (in `CLI.APP`, AmigaDOS's by default), TYPE, directory patterns; carries xdos64's REU part, and is kept in the REU from its first start; `!` the previous line again; several commands with `;` | 0.27 | [COMMANDS.md](COMMANDS.md#a-bigger-shell-cli) |
| [**CLI128**](C128.md#c128-mode-built) | CLI for C128 mode (BASIC 7, $1C01): `$ @ # T !`, defined commands, programs with arguments; no xdos64; C64 programs start in C64 mode | 0.11 | [C128.md](C128.md) |
| [VI128](VI128.md) | vi for C128 mode, 80 columns on the VDC: command and insert modes, motions (`f t ; ,` too), operators with counts, undo, `.`, search and `:s` with patterns, `~`, `:w :q :e`; help on F7; SEQ files (ASCII with `/A`) | 0.05 | [VI128.md](VI128.md) |
| [VDC64](../apps/vdc64/README.md) | 80 columns in C64 mode on a C128: the C128's screen editor at $C000, for programs that print through the KERNAL; booted, not run beside xdos64 | 0.6 | [apps/vdc64/](../apps/vdc64/README.md) |

### Commands: run from a shell's command line

| Command | Does | Version | Read |
| --- | --- | --- | --- |
| [`XDOS64 [REU:...]`](XDOS.md) | puts the core in place; with `REU:` sets the REU's partitions; builds XDOS64 (firmware 3.15+), XDOS64O (older firmware), XDOS64S (a plain C64, [Builds](XDOS.md#builds)) | 0.32 | [XDOS.md](XDOS.md) · [partitions](XDOS.md#partitions) |
| [`ALARM CLOCK`](CLI.md#commands) | a clock, a stopwatch, a timer and an alarm (its sounds from `ALARMS.SN64`, snooze), as tabs; six faces: digital, analog, words, lamps, sky, sand; the Ultimate's time and date when there is one; an app, `ALARMCLOCK.R64`, in TOOLS (CLOCK until 0.26; CLI's `CLOCK` runs it) | 0.34 | [CLI.md](CLI.md#commands) |
| [`BOXES`](CLI.md#commands) | a demo, as the Amiga's: filled boxes in random colours as fast as possible (about 400 a second in text), in a window or full screen (in bitmap each box two colours in one of 5 halftones, 155 a second); SPACE: a box a frame; then how many a second | 0.19 | [CLI.md](CLI.md#commands) |
| `UILAB` | a demo and a place to try GUI ideas: controls, bars, dialogs, menus (dragged, pop-up, select controls, three click rules), skins, transitions (TV on and off, slides by the REU's DMA, duration and acceleration sliders), the screen dragged down as on the Amiga (an experiment: a bitmap of memory above it, the borders opened), TURBO and REU switches to compare them, toggle buttons (lit when on, greyed, a focus ring), DECEL (fine pointer moves), like buttons that send feedback in one click, with the keys and the mouse | 0.30 | (none: a demo) |
| [`PLANETS`](CLI.md#commands) | a demo: the planets round the sun, the moon's phase and the earth's day and night, as they are now | 0.14 | [CLI.md](CLI.md#commands) |
| [`LISSAJOUS`](CLI.md#commands) | a demo: up to 32 balls along a Lissajous curve, with sounds on up to 24 voices; its frequencies, phase, the balls' number, gap and speed set by keys or clicks | 0.10 | [CLI.md](CLI.md#commands) |
| [`RASTER`](RASTER.md) | a demo of display lists (`common/raster.inc`, from the first run64's raster demo): one raster IRQ running a list of WAIT, POKE, CALL ... entries; 1-4: colour bars, two fonts and a bitmap, the borders opened, a moving bar (the list rebuilt and swapped each frame); on the CLI disk | 0.07 | [RASTER.md](RASTER.md) |
| [`BALLS`](CLI.md#commands) | a demo: up to eight coloured balls bouncing in gravity and off each other; a click held inflates a balloon (let go in time, it scores); gravity, bounce and size set by keys or clicks; KICK shakes the screen; sounds (its own driver) | 0.12 | [CLI.md](CLI.md#commands) |
| [`PUZZLE`](CLI.md#commands) | the 15 puzzle, as the classic Mac's, with 17 pictures, 13 in PETSCII and four multicolour; click or CRSR keys; sounds; the mac64 skin, the board split off in the ROM font; HINT, SOLVE to the end | 0.13 | [CLI.md](CLI.md#commands) |
| [`KEYCAPS`](CLI.md#commands) | the keyboard on the screen, as the Mac's Key Caps: the keys lit as they are held, what each types with SHIFT, C= or CTRL; the last code closer (hex, decimal, both sets' glyphs, the screen code or the control code's name, the matrix place); click a key to type it; each key sounds (the letters and digits notes of a scale, so the keyboard plays music), SOUND turns it off; an app, `KEYCAPS.R64` (KEYS until 0.04), in TOOLS | 0.13 | [CLI.md](CLI.md#commands) |
| [`PREFS`](PREFERENCES.md#prefs-003) | PREFERENCES: the system's tiny preferences (the colours and the pointer's, turbo, activity on the border, the core, the sounds, the theme, 80 columns, the mouse, the shell at start, key repeat, the default drive), a row each; USE keeps them till the power goes off (KEEP), SAVE in the boot sector (both close it), REBOOT runs RUN64 again; an app, `PREFS.R64`, at the top of the disks | 0.16 | [PREFERENCES.md](PREFERENCES.md#the-smallest-ones-in-keep) |
| [`PREFS128`](C128.md#c128-mode-built) | PREFS for C128 mode: text, the same boot-sector prefs (USE, SAVE) | 0.06 | [C128.md](C128.md) |
| [`MIDIPLAY ["NAME"] [/Dn]`](MIDI.md) | plays a MIDI file (type 0 or 1) on the SID with the sounds of an instrument library (`GM.IN64`); the voices, the time and a piano keyboard on the screen; 16 KB of events, 63 with an REU, every SID there is (up to 8: 24 voices); layered ("fat") instruments, a note on 2-3 voices; chained instruments (a sound going on as another, D-50 style); files kept in the REU, so they load again at once; a master volume and a speed 0.50-2.00 | 0.37 | [MIDI.md](MIDI.md) · [CLI.md](CLI.md#commands) |
| [`KLANG ["NAME"]`](KLANG.md) | the instrument editor, a first sketch: an instrument library's instruments as a list, the chosen one's 16 bytes as fields to change; the C64's keys as a piano (chords: three notes at once, six on two SIDs), a piano keyboard on the screen; SAVE; `/Dn` from Minibench; a voice test for one or two SIDs; the list at the left, the main keys a two-octave piano; a layers page and a chains page (a tab bar, F6), marks for the sounds with layers and chains; in chars14_mac, light and dark | 0.34 | [KLANG.md](KLANG.md) · [SOUND.md](SOUND.md) |
| [`CARDS ["NAME"]`](CARDS.md) | music lessons: stacks of cards (`.CRD`) with text, buttons and a piano; 40 lessons, from PITCH to SKETCHPAD, points, stars and best scores kept; on the lessons disk | 0.03 | [CARDS.md](CARDS.md) · [LESSONS.md](LESSONS.md) |
| [`ORGEL ["NAME"]`](ORGEL.md) | the C64 played live: PIANO, ORGAN's two manuals, an accordion's BASSES, JANKO or HARMONY on every SID, COUPLE, UNISON, sustain on SHIFT LOCK, an arpeggiator, a step sequencer, a drum machine of twenty rhythms, the chord held named; fourteen setups (`.ORG64`) | 0.03 | [ORGEL.md](ORGEL.md) |
| [`HARMONIX ["NAME"]`](HARMONIX.md) | a synthesizer of harmonics: 16 bars with an organ's stop names and footages, 16 sliders of envelope, bend and filter, on every SID; ORGEL's keyboards, arpeggiator, sequencer and drums; 128 instruments in 8 banks, fourteen setups (`.HAR64`) | 0.02 | [HARMONIX.md](HARMONIX.md) |
| [`DRUM ["NAME"]`](DRUM.md) | a drum machine: eight pads, drums made from 16 ideas and their variations on every SID, 48 ready patterns in ten meters, random beats and kits, songs (`.DRM64`) | 0.02 | [DRUM.md](DRUM.md) |
| [`ISHOWSPEED`](ISHOWSPEED.md) | how fast is the disk? Times directories, opening, LOAD, SAVE, byte-by-byte reading and writing (PRG, SEQ, USR), `@0:`, finding a file's first block and patching it in place against rewriting it, the REU and a CPU copy on drive 8-11, in CPU cycles; checks only what is not known yet for the setup; READ SEQ BARE and its kin (JiffyDOS's slow byte transfers: the VIC, the IRQ?); the results to `SPEED.RES` (or SEND to the Ultimate) for `tools/speedread.py`; an installed folder against a disk image, the Ultimate's own files, its network; on the diagnostics disk | 0.21 | [ISHOWSPEED.md](ISHOWSPEED.md) · [SPEED.md](SPEED.md) |
| [`SYSINFO`](SYSINFO.md) | what is this machine? INFO's report as an app (`SYSINFO.R64`): tabs MACHINE (the type, KERNAL, JiffyDOS, the CPU's speed, the Ultimate, the capabilities), SOUND (the SIDs, the video), MEMORY (a map, the TPA, the shell, what is resident, the REU, its partitions and its free space), DRIVES (8-11 and what each says it is, the Ultimate's drives, drive U), RUN64 (where it runs from, the assigns, CLI's commands); R asks again; on the .d81 | 0.15 | [SYSINFO.md](SYSINFO.md) |
| [`CALC [NAME.CAL]`](CALC.md) | an RPN calculator (`CALC.R64`): the stack X Y Z T and LAST X with the classic lift rules; FLOAT: the scientific functions (logs, powers, trigonometry in DEG RAD GRAD, hyperbolics, conversions, x! and Γ, Cy,x Py,x), statistics, FIX SCI ENG, 10 digits, 21 registers with STO and RCL (+ - * /); INTEGER: HEX DEC OCT BIN, words of 1-64 bits, 2's 1's unsigned, C and G, the bit operations, DBL* DBL/; a keypad on the screen (clicks, f and g), light and dark (C= D); on the .d81. programs of 400 steps (labels, GTO GSB RTN, R/S SST BST PSE, tests, flags, DSZ ISZ DSE ISG), saved and loaded as NAME.CAL (C= S, C= L), opened from Minibench | 0.13 | [CALC.md](CALC.md) |
| [`INFO [/F] [/D] [IMAGE]`](CLI.md#commands) | the machine: its type (C64, C128, U64, MEGA65 ...), KERNAL, video, SIDs, REU and its partitions, Ultimate, xdos64 (its build: `XDOS64S 0.28`), drives | 0.23 | [CLI.md](CLI.md#commands) |
| [`GETINFO`](MINIBENCH.md#the-file-menu) | Bench's GET INFO...: a file's type, blocks, load address and machine, what it opens, its letters as toggles (APPLY writes them in place, a switched-off letter in lower case; in a 1581 partition too) | 0.09 | [MINIBENCH.md](MINIBENCH.md#the-file-menu) |
| [`PIP`](PIP.md) | the file tool: copy (across drives, wildcards; CLI's COPY), print (`/A`), hex (`/H`, as Supermon's M), a screen at a time as less (`/M`, CLI's MORE and HELP), the directory with fake folders, load addresses (`/L`) and true sizes (`/B`), `/F` replaces, `/Q` asks each file; a `PIP>` loop | 0.10 | [PIP.md](PIP.md) |
| [`DUP`](DUP.md) | the disk tool: INFO, CHECK, BLOCK, SORT, MOVE, FOLDER, TYPE, LOCK, LABEL, NEW, VALIDATE, SCRATCH, RENAME, UNDO, `@`; every write asked (Y/N), `/F`, an undo copy in the REU; CLI's FORMAT, RELABEL, VALIDATE | 0.08 | [DUP.md](DUP.md) |
| [`INSTALLER`](INSTALL.md#installer-as-built-002) | copies run64 to a folder of a big drive, each file checked; it then runs from there; updates one that is there | 0.03 | [INSTALL.md](INSTALL.md) |
| [`DISKUTIL`](DISKUTIL.md#built-diskutil-002) | DISK UTILITY, the disk app (mac64 look, mouse and keys): drives 8-11, the chosen disk with its BAM map, the directory window (move, sort, type, lock, rename, folders, scratch), UNDO, FIRST AID, VALIDATE, LABEL, FORMAT, BOOTBLOCK, PROFILE; PROBE in the DEV build; in TOOLS | 0.05 | [DISKUTIL.md](DISKUTIL.md) |
| [`CEDIT`](CEDIT.md) | BASIC's editor made better, resident at $C000 (2 KB): scrolling at the screen's top and bottom, LOAD/SAVE keep the name, text files as untokenized lines, MERGE, RENUM (BASIC refused if it jumps by number) | 0.03 | [CEDIT.md](CEDIT.md) |
| [`CHOOSE [DRIVE]`](CLI.md#commands) | choose a file with the file chooser | 0.32 | [CLI.md](CLI.md#commands) · [GUI.md](GUI.md#choosing-a-file) |
| [`UPDATEDB [/Dn]`](CLI.md#commands) | PREFS's SCAN from the shell: the apps table, `-APPS`, made again, each app told as it is read; with it `-ICONS`, the programs' icons for DESK | 0.10 | [CLI.md](CLI.md#commands) · [RESOURCES.md](RESOURCES.md#minibenchs-apps-table--apps) |
| [`DEEPNOTE`](DEEPNOTE.md) | a demo: the deep note on every SID found (up to 8, 24 voices), a random cluster gliding into a chord of D over six octaves, the voices' pitches drawn as they go; one PLAY toggle (▶/■), SLOW, the SIDs found a toggle each | 0.15 | [DEEPNOTE.md](DEEPNOTE.md) |
| [`PALETTE`](PALETTE.md) | the Ultimate 64's colours: swatches, R G B bars, presets, LIVE on firmware 3.15+, a TEST picture, SAVE/LOAD PALETTE.DAT; in TOOLS | 0.04 | [PALETTE.md](PALETTE.md) |
| [`NETUTIL`](NETUTIL.md) | a network utility, as the old Mac's: INFO, LOOKUP, PING (TCP), SCAN, FINGER, WHOIS through the Ultimate's network target; in TOOLS | 0.07 | [NETUTIL.md](NETUTIL.md) |
| [`SCREEN [FULL\|BITMAP\|MOUSE\|OFF]`](CONSOLE.md) | the console driver: the 1351 pointer for every program, FULL a raster list (splits, the screen dragged down), BITMAP LOW ($2000, BASIC from $4001: with xdos64) or HIGH ($E000); parks itself for CHECKLIST, MIDIPLAY, READ, txed64; MOUSE the mouse alone under the KERNAL, no guard needed; SCRTEST 0.02 tries it | 0.08 | [CONSOLE.md](CONSOLE.md) |
| [`REGEX`](REGEX.md) | regular expressions (`common/regex.inc`) and their test app | 0.06 | [REGEX.md](REGEX.md) |
| [`MOUNT [NAME] [/A] [/B]`](CLI.md#commands) | a disk image in the Ultimate's drive A or B; alone, what the drives are | 0.02 | [CLI.md](CLI.md#commands) |
| [`ALIAS [NAME [WHAT]]`](COMMANDS.md#alias) | CLI's defined commands: shows, sets, takes out, merges a file of them, loads and saves a set | 0.02 | [COMMANDS.md](COMMANDS.md#alias) |
| [`ASSIGN [NAME: [TARGET]]`](FILEAPI.md) | names for drives and folders (`M:` = `10://MUSIC/`; `PROG:`, `SYS:` given), for others' folders, or several places: lists, sets, clears; xdos64 and an REU | 0.03 | [FILEAPI.md](FILEAPI.md) |
| [`BOOT [NAME] [/Dn] [/F]`](CLI.md#commands) | a program or a disk image booted on a freshly reset machine, as Bench's B; alone: the disk in drive 8; `BOOT 9:` in 9; `BOOT /F`: run64 again, nothing kept in the REU | 0.04 | [MINIBENCH.md](MINIBENCH.md#booting-a-program) |
| [`PATCH64 [NAME ...]`](PATCH64.md) | the ROMs in RAM, patched by patch files; `/L` lists them; `/G` makes one | 0.03 | [PATCH64.md](PATCH64.md) |
| [`CLIP ["TEXT"\|OFF\|SAVE\|LOAD]`](CLIPBOARD.md) | the clipboard: shows its flavours and text, puts a text, empties it, saves or loads `CLIPBOARD.CLP` | 0.03 | [CLIPBOARD.md](CLIPBOARD.md) |
| [`LANGUAGES`](INSTALL.md#beside-the-images) | the programming languages in a list, each started from home, from the image beside it, or from a disk | 0.01 | [LANGUAGES.md](LANGUAGES.md) |
| [`TASKS`](SUSPEND.md#the-list-tasks-bench-cli) | the programs suspended with CTRL + RESTORE (XDOS64, an REU): RESUME as it was, DROP (asked), INFO (its registers); kept in the REU's cache | 0.02 | [SUSPEND.md](SUSPEND.md) |
| [`TXED64 "NAME",T`](EDITOR.md) | the editor, on a file | 0.45 | [EDITOR.md](EDITOR.md) |
| [`READ "NAME",T`](READ.md) | the text reader, on a file (without one: the file chooser) | 0.14 | [READ.md](READ.md) |
| [`KLING "NAME",U`](SPEC.md) | KLING, on a table | 0.59 | [FILES.md](FILES.md) |
| [imon's own](CLI.md#imon): `$` `@` `#N` `X` `?` | the directory, the drive's status or a command, the drive, back to BASIC, help | | [CLI.md](CLI.md#imon) |

### The core: its parts

| Part | What | Read |
| --- | --- | --- |
| [**xdos64**](XDOS.md) | the nucleus at $CF00 (the launcher, capabilities); under the KERNAL the Ultimate library and the sound driver; the REU functions kept in the REU | [XDOS.md](XDOS.md) |
| [the nucleus and launcher](XDOS.md#the-nucleus-cf00) | runs programs and brings the shell back (from the REU when it can) | [SHELL.md](SHELL.md#the-launcher) |
| [the sound driver](XDOS.md#the-sound-driver) | KLING's driver and the UI sounds, for every program | [XDOS.md](XDOS.md#the-sound-driver) |
| [the REU](XDOS.md#the-reu) | partitions, the EBR, named blocks | [XDOS.md](XDOS.md#the-reu) |
| [capabilities](SYS.md#capabilities) | what the machine has, as bits in the nucleus | [SYS.md](SYS.md#capabilities) |

![run64 in layers: shells, programs, shared source, the core, the machine](img/diagrams/overview.svg)
