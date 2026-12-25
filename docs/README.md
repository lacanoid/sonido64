# Documentation

**run64**, a small system for the Commodore 64, the next generation of [run64](https://github.com/lacanoid/run64): the core xdos64; the shells Minibench, imon and CLI (imon and CLI improve on the first run64's kmon64); the commands INFO, CHOOSE, ALARM CLOCK, KEYCAPS, PREFS, MIDIPLAY, KLANG; the boot cartridges KICK64 and KICK128; C128 mode's CLI128 and PREFS128; and the demos BOXES, UILAB, PLANETS, LISSAJOUS, BALLS, PUZZLE, RASTER; the apps Sonido64 (the SID sound effect editor the project began as) txed64 (the text and BASIC editor) and READ (the text reader). Back to the [project page](https://github.com/lacanoid/sonido64/blob/main/README.md) (download, building, keys, changelog).

**Why**: the aim is a collection of nice, interoperable, user-friendly **sound apps** for the C64 (KLING, MIDIPLAY, KLANG and more). They need a common system, so run64 grows as their by-product: building the apps shows what the system really needs ([NEEDS.md](NEEDS.md)).

**Latest release: 0.73** (2026-12-14): what is new in the [release notes](../README.md#changelog) (the changelog, newest first), and what to try on the machine in the [TO TEST list](../data/examples/totest.chk.txt).

**What comes next:** the [ROADMAP](ROADMAP.md): what is queued, in order, and what is planned.

## Contents

### For users: using run64

- **Start here:** the [project page](https://github.com/lacanoid/sonido64/blob/main/README.md) (download, building, KLING's keys, the changelog); on the disk, a short manual in text files, `MANUAL.TXT` and the others it lists (sources in `data/manual/`), opened from Minibench.
- **The shells:** [MINIBENCH.md](MINIBENCH.md) (the file list, the short list, fake folders, the drives, TURBO), then [SHELL.md](SHELL.md) (what every shell shares) and [CLI.md](CLI.md) (imon, CLI, the commands); [RUNNING.md](RUNNING.md): running a program and coming back.
- **The apps:**
  - KLING, the sound effect editor: [SPEC.md](SPEC.md) section 1 (what the fields mean), [FILES.md](FILES.md) (its files).
  - [MIDIPLAY](MIDI.md), the MIDI player: MIDI files on one or two SIDs with an instrument library (`GM.IN64`).
  - [LESSONS](LESSONS.md), music theory to play as a game: one shell, CARDS, playing stacks of cards (`.CRD`, HyperCard's way), notation, chord names, stars and saves; designed.
  - [PATCH64](PATCH64.md), the ROMs in RAM, patched: patch files (`.PAT`), genpatch, what may be changed and what must stay; designed.
  - [ORGEL](ORGEL.md), the C64 as a live instrument: every SID, piano, two manuals coupled, accordion basses, Jankó; an arpeggiator and a step sequencer; designed.
  - [KLANG](KLANG.md), the instrument editor: browse a library, play it from the keyboard, change its bytes.
  - [txed64](EDITOR.md), the text and BASIC editor.
  - [READ](READ.md), the text reader: a text a page at a time, a little Markdown, links between texts; EDIT goes on to txed64.
  - [ISHOWSPEED](ISHOWSPEED.md): how fast is the disk?
  - [SYSINFO](SYSINFO.md): what is this machine? INFO's report in a window with tabs.
  - [CALC](CALC.md), an RPN calculator in the way of the classic scientific and programmer's pocket calculators (0.05: the RPN core, the scientific functions and statistics, INTEGER mode, keystroke programs and NAME.CAL files; light and dark).
  - The languages, FORTRAN, COBOL and APL: [LANGUAGES.md](LANGUAGES.md); BASIC's screen, key and sound words (Sinclair's and V2's) in each: [BASICWORDS.md](BASICWORDS.md); a fourth, xBase (a dot prompt, dBase III's language, `.DBF` tables shared with COBOL), designed: [XBASE.md](XBASE.md); a fifth, FORTH (an interactive Forth, `.FTH` text files, MAKE of stand-alone programs), 0.03 built (steps 1-3): [FORTH.md](FORTH.md); a sixth, ALJABR64 (symbolic math: exact fractions and big numbers, expand, diff, solve, rewrite rules), designed: [ALJABR64.md](ALJABR64.md).
  - SNOBOL, a language for text (SNOBOL4's patterns as values, REGEX inside them, `.SNO` files), designed: [SNOBOL.md](SNOBOL.md).
  - The commands and demos (ALARM CLOCK, INFO, CHOOSE, KEYCAPS, PREFS (PREFERENCES.md), BOXES, PLANETS, LISSAJOUS, BALLS, PUZZLE, UILAB): [CLI.md](CLI.md#commands); RASTER, raster effects from display lists: [RASTER.md](RASTER.md); every program with its version: [the programs](#the-programs), below.
- **How sounds are made:** [SYNTHESIS.md](SYNTHESIS.md): the SID as a synthesizer, effects and instruments, an instrument's 16 bytes as a synth patch with recipes; figures computed from the engine.
- **The words used:** [GLOSSARY.md](GLOSSARY.md).

### For developers: writing programs, the system

- **To write an app for run64:** [APPS.md](APPS.md), the way in: which example to start from, then the file's head, memory, the screen, input, files, sounds, quitting and testing.
- **Conventions for every program**, so that someone who knows one program knows them all:
  - [GUI.md](GUI.md): the user interface: the screen, colours, fonts, controls, keys used everywhere, input devices, typing text, choosing a file, selections and the clipboard.
  - [CONSOLE.md](CONSOLE.md): the console driver, a design: dragging, raster lists, the mouse, an optional bitmap mode.
  - [SYS.md](SYS.md): the system: ROM names, capabilities and the letters, turbo, starting and quitting, versions and builds; with
    - [MEMORY.md](MEMORY.md): the memory map, the zero page (free and used), KEEP, the core, kinds of programs and memory models, the REU;
    - [ROM.md](ROM.md): the undocumented BASIC and KERNAL routines each program uses and the zero page they touch (made by `make docindex`, from `common/rom.inc`);
    - [DEVICES.md](DEVICES.md): interrupts and timing, the machine, files and drives (types, extensions, loading, saving, directories), the keyboard.
  - [SHELL.md](SHELL.md): the shells: the launcher they share, arguments, coming back from a program.
  - [CLI.md](CLI.md): imon and CLI, the command-line shells, and the commands run from them.
  - [PREFERENCES.md](PREFERENCES.md): the system's preferences (a few bytes in the boot sector, as run64 keeps them) and the shell's (`MB64.CFG`); a plan.
  - [RESOURCES.md](RESOURCES.md): numbered text lines in memory and on disk: apps (`NAME.R64`), settings (`NAME.CFG`), commands, assigns, icons.
  - [FONT.md](FONT.md) (chars14_mac: ink and paper, the interface pieces) and [GLYPHS.md](GLYPHS.md) (the interface symbols by function, across character sets, with a name for each).
  - [RASTER.md](RASTER.md): RASTER, display lists, raster effects as data, two screens at once (`common/raster.inc`).
- **The core:** [XDOS.md](XDOS.md) (xdos64: the nucleus, the launcher, the Ultimate library, the sound driver, the REU); its parts in [the table below](#the-core-its-parts). The file API, a design: [FILEAPI.md](FILEAPI.md).
- **Commands and shells, designed:** [COMMANDS.md](COMMANDS.md) (internal and defined commands, command sets, file specs, assigns, batch files) and [CMDSETS.md](CMDSETS.md) (AmigaDOS, CP/M, RT-11, MS-DOS, Unix and VMS side by side).
- **Sound:** [SOUND.md](SOUND.md) (the sound layer the apps share: notes, the SIDs, the engine; a sketch), [SPEC.md](SPEC.md) (KLING's effects and driver), [MML.md](MML.md) (music as text, a design: BASIC 7's and GW-BASIC's PLAY, and run64's, better).
- **Speed and size:** [SPEED.md](SPEED.md) (what is fast on a C64 and what is slow, disks especially), [SIZES.md](SIZES.md) (the programs, the build options, the modules, with diagrams; made by `make sizes`), [ROOM.md](ROOM.md) (what is left in each program and shared area, and where to win more).
- **Notes and plans:** [INTERNALS.md](INTERNALS.md) (implementation details kept for reference), [C128.md](C128.md) (a port to C128 mode), [CARTRIDGE.md](CARTRIDGE.md) (run64 on a cartridge: a study), [FROM-RUN64.md](FROM-RUN64.md) (what the first run64 has and what to bring over).
- **To work on the code:** [CLAUDE.md](https://github.com/lacanoid/sonido64/blob/main/CLAUDE.md) (the rules and the layout of the repository), [BUILD.md](BUILD.md) (the Makefile and the disks' manifests, `disks/NAME.disk`, `tools/mkdisk.py`), then the file for the program.

### For us: the lists we work from

- [ROADMAP.md](ROADMAP.md): every project and idea, and how far each has got.
- [DUP.md](DUP.md): DUP, the disk tool (a design): reordering the directory, fake folders, file types.
- [DISKUTIL.md](DISKUTIL.md): DISK UTILITY, the GUI disk app on DUP's routines (a design; step 2 built, DISKUTIL 0.01): the drives and partitions, FIRST AID, the directory, DISK COPY.
- [SUSPEND.md](SUSPEND.md): suspending a whole program to the REU and back: CTRL + RESTORE, the frame, resuming, TASKS's list (steps 1-2 built).
- [UNSETTLED.md](UNSETTLED.md): every question not yet decided, in one list.
- [NEEDS.md](NEEDS.md): what the apps still need from the system, learned from building them.
- Testing a build: [CHECKLIST.md](CHECKLIST.md) (`RELEASE.CHK` on the .d81, ticked off on the real machine, read back with `tools/checkread.py`), [FEEDBACK.md](FEEDBACK.md) (the feedback line in development builds, `tools/fbread.py`), ISHOWSPEED's results (`tools/speedread.py`).
- [FIGURES.md](FIGURES.md): every figure and table, numbered, with where it is (made by `make`).
- Screenshots: [img/](img/).

## The programs

What each program is, its page, its version and state; the plans are in the [roadmap](ROADMAP.md).

### Apps: opened from Minibench

| App | Opens | Version | Read |
| --- | --- | --- | --- |
| [**KLING**](https://github.com/lacanoid/sonido64/blob/main/README.md) (until 0.54 Sonido64), the sound effect editor | `.SN64` tables | 0.56 | [SPEC.md](SPEC.md): the effects, the driver, the editor · [FILES.md](FILES.md): its files · [keys](https://github.com/lacanoid/sonido64/blob/main/README.md#keys) |
| [**READ**](READ.md), the text reader, as `more` and `less` | `.TXT` and `.MD` texts, SEQ and USR files | 0.11 | [READ.md](READ.md) · pages, finds, a small Markdown (headings, bullets, bold, code, links between files); EDIT runs txed64 on the text |
| [**txed64**](EDITOR.md), the text and BASIC editor | `.BAS .CFG .BAT .CMD` files, BASIC programs, resource files; any file with E in Minibench or EDIT in READ | 0.41 | [EDITOR.md](EDITOR.md) |
| [**CHECKLIST**](CHECKLIST.md), a checklist to tick off: the build's release list, `RELEASE.CHK` | `.CHK` lists (text), `.ANS` answers | 0.30 | [CHECKLIST.md](CHECKLIST.md) · the wheel scrolls; runs an item's program and comes back (a shell); SEND to the Ultimate; `tools/checkread.py`, `make u64watch` read the results |
| [**FORTRAN, COBOL, APL, FORTH, ALJABR64**](LANGUAGES.md), the languages (C64 and C128 builds), shells of their own | `.FOR .CBL .APL .DBF .FTH .ALJ` (RUN runs, OPEN loads) | FORTRAN 0.24 (C128 0.26), COBOL 0.23 (C128 0.25) with .DBF and the listing scrolled, POLYDBF's room, APL 0.22 (C128 0.22), FORTH 0.05 (C128 0.05) (C64: the editor, .FTH files, our words, FILE words), ALJABR64 0.02 (C64: steps 1 and 2, the `>` prompt: exact numbers, rules and sets, `use "FILE"`, expand, simplify) | [LANGUAGES.md](LANGUAGES.md) |

### Shells: where programs are started

| Shell | What | Version | Read |
| --- | --- | --- | --- |
| [**RUN64**](RUN64.md) | the disk's first file (`LOAD"*",8` and `RUN`; a C128 boots it): on anything but a C64 `RUN64 NEEDS A C64`; on a C64 the tiny preferences into KEEP (the boot sector's colours), then the shell (Minibench; xdos64 first when the preferences say), used once; no fast loader yet | the release (`RELEASE`) | [RUN64.md](RUN64.md) |
| [**KICK64**](CARTRIDGE.md) | the boot cartridge (`build/kick64.crt`, 8 KB, Magic Desk): at power-on the machine, the REU, the SIDs, the Ultimate and drives 8-11, a 2 s countdown, then a run64 disk straight into its shell (RUN64's work, the boot sector's preferences), another disk's RUN64 or first file; keys: the drive, its directory, INFO, plain BASIC; off before anything runs | 0.07 | [CARTRIDGE.md](CARTRIDGE.md) |
| [**KICK128**](CARTRIDGE.md#kick128-kick64-as-a-c128-function-rom-built) | KICK64 as a C128 function ROM (`build/kick128.bin`, 32 KB, internal socket or external; `build/kick128.crt`, C128): a line at the 128's start, ALT keeps C128 mode and its BOOT, else KICK64 in C64 mode | 0.05 | [CARTRIDGE.md](CARTRIDGE.md) |
| [**Minibench**](MINIBENCH.md) (ubench, bench, mb64) | a file list: RETURN runs, or opens a document in the app that claims it (an app, `NAME.R64`, listed as `NAME`, type `APP`, says in its resource lines); a long directory opens in the short list (apps, documents, folders; A or the `.` button: all); drives 8-11 and the Ultimate's files; on a U64 TURBO OFF, AUTO (a program marked turbo-OK runs at 48 MHz) or ON; comes back to the same place, after a reset too (the REU, MB64.CFG) | 0.82 | [MINIBENCH.md](MINIBENCH.md) · [RUNNING.md](RUNNING.md): running a program and coming back |
| [**imon**](CLI.md#imon) | a command line: `NAME ARGS`, `$ @ # X ?` | 0.16 | [CLI.md](CLI.md#imon) |
| **CLI** | a bigger build of imon: defined commands (in `CLI.APP`, AmigaDOS's by default), TYPE, directory patterns; carries xdos64's REU part, and is kept in the REU from its first start; `!` the previous line again | 0.24 | [COMMANDS.md](COMMANDS.md#a-bigger-shell-cli) |
| [**CLI128**](C128.md#c128-mode-built) | CLI for C128 mode (BASIC 7, $1C01): `$ @ # T !`, defined commands, programs with arguments; no xdos64 | 0.08 | [C128.md](C128.md) |
| [VI128](VI128.md) | vi for C128 mode, 80 columns on the VDC: command and insert modes, motions (`f t ; ,` too), operators with counts, undo, `.`, search, `:s` (plain text), `:w :q :e`; help on F7; SEQ files (ASCII with `/A`) | 0.03 | [VI128.md](VI128.md) |

### Commands: run from a shell's command line

| Command | Does | Version | Read |
| --- | --- | --- | --- |
| [`XDOS64 [REU:...]`](XDOS.md) | puts the core in place; with `REU:` sets the REU's partitions; builds XDOS64 (new firmware), XDOS64O (old), XDOS64S (a plain C64, [Builds](XDOS.md#builds)) | 0.29 | [XDOS.md](XDOS.md) · [partitions](XDOS.md#partitions) |
| [`ALARM CLOCK`](CLI.md#commands) | a clock, a stopwatch, a timer and an alarm (its sounds from `ALARMS.SN64`, snooze), as tabs; digital or analog (sprite circles sliding round the numbers); the Ultimate's time and date when there is one; an app, `ALARMCLOCK.R64`, in TOOLS (CLOCK until 0.26; CLI's `CLOCK` runs it) | 0.33 | [CLI.md](CLI.md#commands) |
| [`BOXES`](CLI.md#commands) | a demo, as the Amiga's: filled boxes in random colours as fast as possible (about 400 a second in text), in a window or full screen (in bitmap each box two colours in one of 5 halftones, 155 a second); SPACE: a box a frame; then how many a second | 0.18 | [CLI.md](CLI.md#commands) |
| `UILAB` | a demo and a place to try GUI ideas: controls, bars, dialogs, menus (dragged, pop-up, select controls, three click rules), skins, transitions (TV on and off, slides by the REU's DMA, duration and acceleration sliders), the screen dragged down as on the Amiga (an experiment: a bitmap of memory above it, the borders opened), TURBO and REU switches to compare them, toggle buttons (lit when on, greyed, a focus ring), DECEL (fine pointer moves), like buttons that send feedback in one click, with the keys and the mouse | 0.28 | (none: a demo) |
| [`PLANETS`](CLI.md#commands) | a demo: the planets round the sun, the moon's phase and the earth's day and night, as they are now | 0.13 | [CLI.md](CLI.md#commands) |
| [`LISSAJOUS`](CLI.md#commands) | a demo: seven balls along a Lissajous curve; its frequencies, phase, the balls' gap and speed set by keys or clicks | 0.09 | [CLI.md](CLI.md#commands) |
| [`RASTER`](RASTER.md) | a demo of display lists (`common/raster.inc`, from the first run64's raster demo): one raster IRQ running a list of WAIT, POKE, CALL ... entries; 1-4: colour bars, two fonts and a bitmap, the borders opened, a moving bar (the list rebuilt and swapped each frame); on the .d81 | 0.06 | [RASTER.md](RASTER.md) |
| [`BALLS`](CLI.md#commands) | a demo: up to seven coloured balls bouncing in gravity and off each other; a click adds one; gravity, bounce and size set by keys or clicks; KICK shakes the screen; sounds (its own driver) | 0.11 | [CLI.md](CLI.md#commands) |
| [`PUZZLE`](CLI.md#commands) | the 15 puzzle, as the classic Mac's, with five PETSCII pictures; click or CRSR keys; sounds; the mac64 skin, the board split off in the ROM font; HINT, SOLVE to the end | 0.12 | [CLI.md](CLI.md#commands) |
| [`KEYCAPS`](CLI.md#commands) | the keyboard on the screen, as the Mac's Key Caps: the keys lit as they are held, what each types with SHIFT, C= or CTRL; the last code closer (hex, decimal, both sets' glyphs, the screen code or the control code's name, the matrix place); click a key to type it; each key sounds (the letters and digits notes of a scale, so the keyboard plays music), SOUND turns it off; an app, `KEYCAPS.R64` (KEYS until 0.04), in TOOLS | 0.11 | [CLI.md](CLI.md#commands) |
| [`PREFS`](PREFERENCES.md#prefs-003) | PREFERENCES: the system's tiny preferences (the colours and the pointer's, turbo, activity on the border, the core, the sounds, the theme, 80 columns, the mouse, the shell at start, key repeat, the default drive), a row each; USE keeps them till the power goes off (KEEP), SAVE in the boot sector (both close it), REBOOT runs RUN64 again; an app, `PREFS.R64`, in TOOLS (the .d81) | 0.14 | [PREFERENCES.md](PREFERENCES.md#the-smallest-ones-in-keep) |
| [`PREFS128`](C128.md#c128-mode-built) | PREFS for C128 mode: text, the same boot-sector prefs (USE, SAVE) | 0.04 | [C128.md](C128.md) |
| [`MIDIPLAY ["NAME"] [/Dn]`](MIDI.md) | plays a MIDI file (type 0 or 1) on the SID with the sounds of an instrument library (`GM.IN64`); the voices, the time and a piano keyboard on the screen; files up to about 44 KB, a second SID (6 voices) when there is one; layered ("fat") instruments, a note on 2-3 voices; chained instruments (a sound going on as another, D-50 style); files kept in the REU, so they load again at once; a master volume and a speed 0.50-2.00 | 0.34 | [MIDI.md](MIDI.md) · [CLI.md](CLI.md#commands) |
| [`KLANG ["NAME"]`](KLANG.md) | the instrument editor, a first sketch: an instrument library's instruments as a list, the chosen one's 16 bytes as fields to change; the C64's keys as a piano (chords: three notes at once, six on two SIDs), a piano keyboard on the screen; SAVE; `/Dn` from Minibench; a voice test for one or two SIDs; the list at the left, the main keys a two-octave piano; a layers page and a chains page (a tab bar, F6), marks for the sounds with layers and chains; in chars14_mac, light and dark | 0.31 | [KLANG.md](KLANG.md) · [SOUND.md](SOUND.md) |
| [`ISHOWSPEED`](ISHOWSPEED.md) | how fast is the disk? Times directories, opening, LOAD, SAVE, byte-by-byte reading and writing (PRG, SEQ, USR), `@0:`, finding a file's first block and patching it in place against rewriting it, the REU and a CPU copy on drive 8-11, in CPU cycles; checks only what is not known yet for the setup; READ SEQ BARE and its kin (JiffyDOS's slow byte transfers: the VIC, the IRQ?); the results to `SPEED.RES` (or SEND to the Ultimate) for `tools/speedread.py`; on the .d81 | 0.18 | [ISHOWSPEED.md](ISHOWSPEED.md) · [SPEED.md](SPEED.md) |
| [`SYSINFO`](SYSINFO.md) | what is this machine? INFO's report as an app (`SYSINFO.R64`): tabs MACHINE (the type, KERNAL, JiffyDOS, the CPU's speed, the Ultimate, the capabilities), SOUND (the SIDs, the video), MEMORY (a map, the TPA, the shell, what is resident, the REU, its partitions and its free space), DRIVES (8-11 and what each says it is, the Ultimate's drives, drive U); R asks again; on the .d81 | 0.12 | [SYSINFO.md](SYSINFO.md) |
| [`CALC [NAME.CAL]`](CALC.md) | an RPN calculator (`CALC.R64`): the stack X Y Z T and LAST X with the classic lift rules; FLOAT: the scientific functions (logs, powers, trigonometry in DEG RAD GRAD, hyperbolics, conversions, x! and Γ, Cy,x Py,x), statistics, FIX SCI ENG, 10 digits, 21 registers with STO and RCL (+ - * /); INTEGER: HEX DEC OCT BIN, words of 1-64 bits, 2's 1's unsigned, C and G, the bit operations, DBL* DBL/; a keypad on the screen (clicks, f and g), light and dark (C= D); on the .d81. programs of 400 steps (labels, GTO GSB RTN, R/S SST BST PSE, tests, flags, DSZ ISZ DSE ISG), saved and loaded as NAME.CAL (C= S, C= L), opened from Minibench | 0.11 | [CALC.md](CALC.md) |
| [`INFO [/F] [/D] [IMAGE]`](CLI.md#commands) | the machine: its type (C64, C128, U64, MEGA65 ...), KERNAL, video, SIDs, REU and its partitions, Ultimate, xdos64 (its build: `XDOS64S 0.28`), drives | 0.21 | [CLI.md](CLI.md#commands) |
| [`GETINFO`](MINIBENCH.md#the-file-menu) | Bench's GET INFO...: a file's type, blocks, load address and machine, what it opens, its letters as toggles (APPLY writes them in place, a switched-off letter in lower case; in a 1581 partition too) | 0.06 | [MINIBENCH.md](MINIBENCH.md#the-file-menu) |
| [`PIP`](PIP.md) | the file tool: copy (across drives, wildcards; CLI's COPY), print (`/A`), hex (`/H`, as Supermon's M), the directory with fake folders, load addresses (`/L`) and true sizes (`/B`), `/F` replaces, `/Q` asks each file; a `PIP>` loop | 0.06 | [PIP.md](PIP.md) |
| [`DUP`](DUP.md) | the disk tool: INFO, CHECK, BLOCK, SORT, MOVE, FOLDER, TYPE, LOCK, LABEL, NEW, VALIDATE, SCRATCH, RENAME, UNDO, `@`; every write asked (Y/N), `/F`, an undo copy in the REU; CLI's FORMAT, RELABEL, VALIDATE | 0.05 | [DUP.md](DUP.md) |
| [`DISKUTIL`](DISKUTIL.md#built-diskutil-001) | DISK UTILITY, the disk app (mac64 look, mouse and keys): drives 8-11 and their kinds (numbers right-aligned), the chosen disk (name, ID, DOS, blocks, the BAM's map, BOOT: RUN64, C128 or NONE), FIRST AID's check (DUP CHECK, read only), LABEL, FORMAT (asked, the undo copy first); PROBE in the DEV build; in TOOLS | 0.01 | [DISKUTIL.md](DISKUTIL.md) |
| [`CEDIT`](CEDIT.md) | BASIC's editor made better, resident at $C000 (2 KB): scrolling at the screen's top and bottom, LOAD/SAVE keep the name, text files as untokenized lines, MERGE, RENUM (BASIC refused if it jumps by number) | 0.01 | [CEDIT.md](CEDIT.md) |
| [`CHOOSE [DRIVE]`](CLI.md#commands) | choose a file with the file chooser | 0.29 | [CLI.md](CLI.md#commands) · [GUI.md](GUI.md#choosing-a-file) |
| [`UPDATEDB [/Dn]`](CLI.md#commands) | Bench's SCAN from the shell: the apps table, `-APPS`, made again, each app told as it is read | 0.07 | [CLI.md](CLI.md#commands) · [RESOURCES.md](RESOURCES.md#minibenchs-apps-table--apps) |
| [`DEEPNOTE`](DEEPNOTE.md) | a demo: the deep note on every SID found (up to 8, 24 voices), a random cluster gliding into a chord of D over six octaves, the voices' pitches drawn as they go; one PLAY toggle (▶/■), SLOW, the SIDs found a toggle each | 0.12 | [DEEPNOTE.md](DEEPNOTE.md) |
| [`PALETTE`](PALETTE.md) | the Ultimate 64's colours: swatches, R G B bars, presets, LIVE on firmware 3.15+, a TEST picture, SAVE/LOAD PALETTE.DAT; in TOOLS | 0.02 | [PALETTE.md](PALETTE.md) |
| [`NETUTIL`](NETUTIL.md) | a network utility, as the old Mac's: INFO, LOOKUP, PING (TCP), SCAN, FINGER, WHOIS through the Ultimate's network target; in TOOLS | 0.05 | [NETUTIL.md](NETUTIL.md) |
| [`SCREEN [FULL\|BITMAP\|MOUSE\|OFF]`](CONSOLE.md) | the console driver: the 1351 pointer for every program, FULL a raster list (splits, the screen dragged down), BITMAP LOW ($2000, BASIC from $4001: with xdos64) or HIGH ($E000); parks itself for CHECKLIST, MIDIPLAY, READ, txed64; MOUSE the mouse alone under the KERNAL, no guard needed; SCRTEST 0.02 tries it | 0.07 | [CONSOLE.md](CONSOLE.md) |
| [`REGEX`](REGEX.md) | regular expressions (`common/regex.inc`) and their test app | 0.04 | [REGEX.md](REGEX.md) |
| [`ASSIGN [NAME: [TARGET]]`](FILEAPI.md) | names for drives and folders (`M:` = `10//MUSIC/`; `PROG:`, `SYS:` given): lists, sets, clears; xdos64 and an REU | 0.01 | [FILEAPI.md](FILEAPI.md) |
| [`CLIP ["TEXT"\|OFF\|SAVE\|LOAD]`](CLIPBOARD.md) | the clipboard: shows its flavours and text, puts a text, empties it, saves or loads `CLIPBOARD.CLP` | 0.01 | [CLIPBOARD.md](CLIPBOARD.md) |
| [`TASKS`](SUSPEND.md#the-list-tasks-bench-cli) | the programs suspended with CTRL + RESTORE (XDOS64, an REU): RESUME as it was, DROP (asked), INFO (its registers); kept in the REU's cache | 0.01 | [SUSPEND.md](SUSPEND.md) |
| [`TXED64 "NAME",T`](EDITOR.md) | the editor, on a file | 0.40 | [EDITOR.md](EDITOR.md) |
| [`READ "NAME",T`](READ.md) | the text reader, on a file (without one: the file chooser) | 0.11 | [READ.md](READ.md) |
| [`KLING "NAME",U`](SPEC.md) | KLING, on a table | 0.56 | [FILES.md](FILES.md) |
| [imon's own](CLI.md#imon): `$` `@` `#N` `X` `?` | the directory, the drive's status or a command, the drive, back to BASIC, help | | [CLI.md](CLI.md#imon) |

### The core: its parts

| Part | What | Read |
| --- | --- | --- |
| [**xdos64**](XDOS.md) | the nucleus at $CF00 (the launcher, capabilities); under the KERNAL the Ultimate library and the sound driver; the REU functions kept in the REU | [XDOS.md](XDOS.md) |
| [the nucleus and launcher](XDOS.md#the-nucleus-cf00) | runs programs and brings the shell back (from the REU when it can) | [SHELL.md](SHELL.md#the-launcher) |
| [the sound driver](XDOS.md#the-sound-driver) | KLING's driver and the UI sounds, for every program | [XDOS.md](XDOS.md#the-sound-driver) |
| [the REU](XDOS.md#the-reu) | partitions, the EBR, named blocks | [XDOS.md](XDOS.md#the-reu) |
| [capabilities](SYS.md#capabilities) | what the machine has, as bits in the nucleus | [SYS.md](SYS.md#capabilities) |

![The parts: shells, the launcher, programs, the core](img/diagrams/overview.svg)

What each part is responsible for, layer by layer: the programs, the shells, what stays resident, the source every program is built with (`common/`) and the machine:

![The parts and what each is responsible for](img/diagrams/components.svg)
