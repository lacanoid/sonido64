# run64

**Documentation: [lacanoid.github.io/sonido64](https://lacanoid.github.io/sonido64/)** (the `docs/` folder, formatted)

**run64** is a small system for the Commodore 64, the next generation of [run64](https://github.com/lacanoid/run64): a core (**xdos64**), shells to start programs from and come back to (**Minibench**, a file list with the mouse; **imon** and **CLI**, command lines that improve on the first run64's kmon64), commands (INFO, CHOOSE, ALARM CLOCK, PLANETS, ...) and apps, all with one interface and on one disk. On a plain C64 with a 1541, with an REU, or on an Ultimate 64.

It began as **Sonido64**, the sound effect editor (now **KLING**), still its first app and its example program (a whole program on the system's conventions: the interface, the mouse, files, sounds): it edits tables of SID sound effects (12 bytes per effect: voice, waveform, pitch, slide, length, envelope, pulse width, loop, chain), plays them on the real SID through a small sound driver that a game can use as it is, and loads and saves them on disk. Another app is **txed64**, the text and BASIC editor.

- What it does: [docs/SPEC.md](docs/SPEC.md)
- Notes for Claude Code: [CLAUDE.md](CLAUDE.md)
- The built-in effects, the table KLING starts with: [data/tables/game.s](data/tables/game.s)
- The web editor it is based on (open in a browser): [reference/web-editor/sound_editor.html](reference/web-editor/sound_editor.html)
- The font, chars14_mac (a freeware Mac-style interface set): [docs/FONT.md](docs/FONT.md)
- imon and CLI, the command-line shells: [docs/CLI.md](docs/CLI.md); how arguments are passed: [docs/SHELL.md](docs/SHELL.md)
- Minibench (mb64): [docs/MINIBENCH.md](docs/MINIBENCH.md); how it runs programs and what they must do to come back: [docs/RUNNING.md](docs/RUNNING.md)
- User interface abstractions, shared by all our programs: [docs/GUI.md](docs/GUI.md); system abstractions (ROM, memory, files and drives): [docs/SYS.md](docs/SYS.md); shells and running programs: [docs/SHELL.md](docs/SHELL.md)
- The text and BASIC editor, txed64: [docs/EDITOR.md](docs/EDITOR.md)
- The core, xdos64 (the nucleus, the Ultimate library, sounds, the REU): [docs/XDOS.md](docs/XDOS.md)
- What is being worked on, and the ideas: [docs/ROADMAP.md](docs/ROADMAP.md)

**Documentation:** [docs/](docs/README.md), the home page for all the programs and conventions.

## Download

A ready program is in [prebuilt/kling.prg](prebuilt/kling.prg) (the latest version; `LOAD"KLING.PRG",8` and `RUN`, or drag it into VICE). Minibench's boot disk, with all the other programs on it, is built by `make all` (or `make d81`): `LOAD"*",8` and `RUN` start Minibench, or with JiffyDOS just SHIFT + RUN/STOP, which loads and runs the first file.

## Building

Needs the cc65 suite (`ca65`, `ld65`), VICE's `c1541` and Python 3 (`tools/fxtable.py` turns `data/tables/game.s` into the built-in table with its names, and into a table file).

```
make          # the list of what can be made
make config   # the options, in a menu
make all      # every program (build/*.prg) and the disks: build/sonido64.d81 (1581), build/plain.d64, build/c128.d81; what is on each: docs/BUILD.md
make d81      # the main disk only
make u64      # every disk and KICK64 copied by FTP to an Ultimate 64's /SD/RUN64 (U64_HOST=...), to mount from its menu (make u64-run: the main .d81 also mounted on drive A and run)
make u64watch # stays running: the results sent from the C64 (CHECKLIST's SEND) fetched from the Ultimate's /SD/RUN64/RESULTS by FTP into build/results/ and read, as they arrive (U64_HOST=...; Ctrl-C stops it; make u64get: once) (docs/CHECKLIST.md)
make prebuilt # copy the PRG to prebuilt/
make run      # KLING in VICE (x64sc, PAL); make run-ntsc for NTSC; make run-mb the .d81
```

`make run` uses the newest `/Applications/vice-*/bin/x64sc`; set `X64=...` to pick another.

`tools/vicetest.py` drives the program in VICE through the binary monitor (type keys, read and write memory, read the screen), for tests. VICE's monitor cannot move a joystick or a mouse: the `fake_ports` step replaces `read_ports` with a copy from $02A7-$02AA (port 2 lines, port 1 lines, POT X, POT Y), and the test writes those.

## Status

The five first steps (CLAUDE.md) are done; step 5, variations, came last: random variation, slots A-D, the ideas page. Slots and made ideas live in memory only: they are not saved with the table, and loading a table clears the slots.

## Files

Tables are saved on the drive the editor was loaded from. Tables are USR files named `.SN64` (`.SON64` before V0.26: load those by their whole name). The disk has example tables: `GAME.SN64`: the built-in effects and six more, 23 in all (load it with L and `GAME`; it is data, not a program). The table file format and the export are in [docs/FILES.md](docs/FILES.md). Errors from the drive (file not found, disk full, write protect) show on the bottom line; so does a file that is not a table. Through a 1541 a table loads in a second or two.

### Keys

| Key | What it does |
| --- | --- |
| CRSR up/down | choose the field |
| CRSR left/right | change the value a small step (every change plays the effect) |
| `+` / `-` | change it a big step |
| `0`-`9`, `A`-`F` | on pitch or slide: type a hex value; `-` sets the sign of a slide, DEL takes a digit back, RETURN sets it, any other key cancels |
| F1 / F3 | previous / next effect (F2 / F4: 17 back / on) |
| SPACE | play (with or without the chain, as set with N) |
| RETURN | play with the chain |
| N | chain on/off |
| O | play the loaded version of the effect |
| R | revert the effect to the loaded version |
| RUN/STOP | stop all voices |
| L, C= + O | load a table: chosen with the file chooser (the directory as a list, directories and disk images, drives 8-11, the mouse; GUI.md, Choosing a file); RUN/STOP cancels. The drive stays in the table's directory, so SAVE goes back there |
| S, C= + S | save the table under a name, as a USR file (an existing file is replaced) |
| X | export the table as a SEQ text file (the name gets `.S`) |
| V | random variation: small random changes to pitch, slide, length and release |
| SHIFT+1-4 | store the effect in slot A-D (four slots per effect) |
| CTRL+1-4 | play slot A-D |
| C=+1-4 | recall slot A-D (it becomes the effect, and plays) |
| I | the ideas page on/off |
| C= + Q | quit to BASIC (RUN starts the editor again); with unsaved changes it asks "save changes?": Y saves first (then quits), N quits, RUN/STOP stays |
| M | rename the effect (8 characters) |
| P | copy the effect to another number: the first free number (offered) adds a new effect, with the name; an effect already there gets the bytes and keeps its name, so R undoes it |

On the ideas page the list shows ideas instead of effects, and the fields show and edit the chosen idea: its voice, sound and chain. NEXT there names another idea, so ideas chain among themselves. Slots, REVERT, ORIG, COPY and RENAME are for effects only.

| Key | What it does |
| --- | --- |
| F1 / F3, CRSR... | as on the effects page; F1/F3 choose the idea |
| SPACE | play the idea on its own voice (with or without its chain, as set with N) |
| U | use it: copy its sound into the chosen effect (voice and chain kept) |
| A | add it as a new effect at the end of the list (its name in capitals, made unique, no chain); the effect opens for editing |
| DEL | delete it (the six ready-made ones stay); chains to the ideas after it follow them, a chain to it becomes none |
| SHIFT + CLR/HOME | CLEAR: the made ideas go, the six ready-made ones are as at the start |
| M | make ten more ideas, of the kind K chooses: short (pops, clicks), tone (blips, zaps), noise (thumps, crashes), near (a step from the chosen effect), any |
| K | the kind |

Joystick in port 2 (or in port 1 while no mouse has been seen): up/down choose the field, left/right change the value, fire plays. With fire held, up/down choose the effect. On the ideas page fire plays the idea, and fire + up/down chooses the idea. A held direction repeats.

Letters on yellow are keys: V for VARY, O for COMPARE, and so on (the whole word for STOP and DEL).

Scope: a small oscilloscope of voice 3, right of the voices: the waveform, sampled 24 times each frame (about two periods of the pitch, fewer for low notes), scaled by the envelope. Beside it the envelope over time: a graph that moves one pixel left each frame (about half a second across). Only voice 3 can be read on a C64; effects on voice 3 show there, and a click on either plays the chosen effect on voice 3. (VICE shows it only with sound emulation on.) The mouse pointer passes behind it.

Mouse: a 1351 in port 1, proportional mode. The pointer (red, sprite 7) shows once the mouse moves.

- Click an effect: choose it and play it. Click the list's top line (the table's name, an arrow when there is more above) or bottom line (an arrow when there is more below) to scroll; hold to keep scrolling.
- Click a field to choose it, then drag left/right with the button held: a step every 4 pixels, big steps once you are 48 pixels from where you clicked.
- Click a waveform check box (or its symbol: triangle, sawtooth, pulse, noise) to switch it; click a voice's radio button to choose it; click REGATE's check box to switch it.
- Buttons, three rows:
  - VARY; STORE and RECALL, then a slot A-D: store in it or recall it; a slot alone plays it. A slot is grey when it holds something, cyan when it is the effect as it is now.
  - STOP, COMPARE (plays the loaded version, as a synthesizer's compare; key O), REVERT, CHAIN, COPY; on the ideas page USE, ADD, DEL, MORE, KIND, CLEAR.
  - PLAY sits below the scope: the effect, or on the ideas page the idea.
  - LOAD, SAVE, EXPORT, IDEAS (cyan while the ideas page is on), RENAME.
- Click the close box at the top left (before the title) to quit (as C= + Q).
- Click the NEXT field to pick the next in the chain: the pointer becomes a hand; click an effect (or idea) in the list, or NEXT again for none. Any other click or a key stops picking. The hand also shows while STORE or RECALL waits for a slot.
- Click the scope (the little sprite right of the voices) to play the chosen effect on voice 3 ("scope play").
- While a name is typed (S, X, M, P): CRSR left/right move the cursor, typing inserts, DEL deletes the one before it, HOME to the start ([docs/GUI.md](docs/GUI.md#typing-text)). A click anywhere cancels it. On the ideas page a click on an idea chooses and plays it.
- Right button: stop all voices.

While anything in port 1 is pressed (a mouse button, a joystick), the keyboard is not scanned: those lines would read as keys.

In VICE: Settings, Control port 1: Mouse (1351), then grab the mouse (Alt+Q / Cmd+M in the SDL version).

## Changelog

The last releases; all of them, with the details: [docs/CHANGELOG.md](docs/CHANGELOG.md).

### 0.87 (in progress)

**The system**

- Programs load at once from the Ultimate's own drive
- COBOL: programs in several files, `COPY`
- One piece for short names

**Bench, CLI and DESK**

- FLY 0.01, a trial beside DESK
- CLI 0.27: `DELETE GAM:OLD`, `RENAME GAM:OLD NEW`, `MAKEDIR GAM:MINE`
- CLI: `ENDSHELL` is gone

**Languages**

- FORTRAN: compiled parts
- FORTRAN: `INTEGER F`
- COBOL: 5.4 KB more for your programs, 6 KB on the C128
- BREAKOUT works again in FORTRAN
- Going to a name, in six languages
- Line numbers: `AUTO`, `ZEROS`, `NUMBERS`
- The C128's languages have more room
- Faults found while writing the manuals
- Reference manuals
- FORTRAN: `COMMON` and `PARAMETER`
- FORTRAN: programs in several files
- HOME in every language
- ALJABR64: a full memory is safe
- CBASIC: `TI` is right after nine minutes
- CBASIC: NAMES and LIST NAME
- More room for your programs

**Commands and tools**

- ISHOWSPEED 0.21: the Ultimate's drive past the serial bus
- LOGO: the editing keys work
- CEDIT and the languages' editor: C= + RETURN
- CEDIT 0.03: HOME goes back to what you were typing
- txed64 0.46: short names
- The README on the disk

**The C128**

- Fixed: C128 programs after `GRAPHIC 1`
- CBASIC128 draws
- CBASIC128: sprites, sound, windows, `PRINT USING`, disk commands
- CBASIC128 knows BASIC 7's control
- CBASIC128:  Compiled BASIC in C128 mode, 40 or 80 columns, for programs in BASIC V2's language
- Found out: BASIC 7's own commands (graphics, sprites, sound) can be done by its ROM for a compiled program, without touching it
- XBASE128:  dBase tables in the C128's own mode, 40 or 80 columns
- MASM128:  the assembler and its monitor in C128 mode, 40 or 80 columns, with the C128's names (`C128.SYM`, 285 of them)
- The C128 disk
- Designed: what CEDIT128 would take (EDITORS.md)

**Disks, building and documentation**

- tools/fload_test.py
- `make u64-install` works again
- The languages' editor has a file of its own

### 0.86 (2026-12-31)

**The system**

- A folder after a short name works everywhere
- Assigns set at start
- A shell is found in the installed `APPS/LANGS` too
- The grow spills onto the border
- Fixed: BASIC programs ended in ERROR 16 (out of memory) from a CLI that had put its own nucleus in the REU (started from BASIC, no xdos64)
- The turbo check waits for the new speed
- ASSIGN: `ASSIGN TOOL`
- RUN/STOP ends a slow read without xdos64 too
- RUN/STOP ends a slow load
- The mouse wheel in more programs
- ASSIGN 0.03: assigns that name others, and several places for one name
- What memory is in use

**Bench, CLI and DESK**

- Bench: D starts DESK
- CLI: `CD ..` and `CD -`
- CLI: `CD DEM:`, `DIR DEM:` (and `LIST`), `TYPE MUS:NOTES`
- PREFS: a page ASSIGNS
- Fixed: CLI and CLI128: `RENAME "MY FILE" NEW`, `DELETE "MY FILE"`, `CD` with quotes: a name with spaces was cut at the space, or its quotes sent to the drive
- A new parser in CLI, CLI128 and imon
- Fixed: `TYPE` in CLI lost letters (since 0.64): its look for a key read the file
- CLI, CLI128 and imon: `INFO/F`
- CLI: `RUN NAME ARGS`
- Bench knows 38 programs
- Any program can be a disk's shell
- Fixed: Bench's bottom line wrote `FILESXDOS` for a long count of files: `FILES` is left out when no space is left after it
- Bench reads a new disk's directory once
- Bench finds programs in `C:`, `ACC:` and `APP:` too
- The file chooser shows sizes
- CLI: `NAME ?` ends with `MORE WITH /?`
- MORE in CLI and CLI128
- Several commands on a line
- CLI finds programs in `C:`, `ACC:` and `APP:`
- ALIAS:  CLI's defined commands from the shell: shown, set (`ALIAS LS $%`), taken out, merged from another file, a whole set loaded or saved
- From the feedback
- DESK and CARDS as the shell at start
- DESK 0.01, a desktop of icons
- Our programs have icons

**Installing and starting**

- `APPS` has folders: `LANGS`, `DEMOS`, `GAMES`
- Fixed: `LNG:` missing after an install
- `LNG:`, `GAM:`, `DEM:` and `PIC:` are set by the install
- `make u64-install` installs everything
- ALARM CLOCK and CALC are in `APPS`
- Few files loose in the install folder
- One `.cfg` for the Ultimate
- One folder:  INSTALLER puts run64 into `RUN64`, beside the disk images, instead of `SYS64` (INSTALL.md)
- INSTALLER finds the image of the disk it was started from
- The install folder tidied
- `make u64-install`
- INSTALLER updates
- INSTALLER 0.03 puts the programs in folders
- Fixed: BOOT64, UBENCH and CLI in the root, started from the Ultimate's menu, said `NO RUN64 IN //RUN64/`, `30,SYNTAX ERROR`: the C64 then takes drive 8 for the file's
- KICK64 and KICK128: a calm countdown
- KICK64 starts run64 by itself when it finds it
- KICK64 0.08: a menu, one key each

**Sound programs**

- HARMONIC is now HARMONIX
- ORGEL 0.03 and HARMONIX 0.02: the pattern's meter
- ORGEL 0.03, HARMONIX 0.02: songs of 64 patterns
- HARMONIX 0.02, ORGEL 0.03: the sound list by mouse
- ORGEL, HARMONIX: volumes for SYNTH, ARP and DRUMS
- ORGEL, HARMONIX: a red box when the synth is full
- ORGEL, HARMONIX: BALKAN, ARABIC, GIGUE and BREAKBEAT
- DRUM 0.02: chance
- DRUM 0.01, a drum machine
- PRELUDE15MIX: the sounds follow the note lengths
- MIDIPLAY: tracks without music do not count
- MIDIPLAY: the list of sounds has a close box
- PRELUDE15MIX: closer sounds, pianos
- Notes start on time after a slow release

**Lessons**

- Fixed: CARDS' lessons page (F5) left out the last lesson, SKETCHPAD, and kept 40 scores for 41 lessons
- CARDS 0.03: notes on a staff, practice in the lessons

**Languages**

- Fixed: `.ASM` files did not open from Bench on the second languages' disk (its table named `MASM.R64`
- LANGUAGES:  the ten languages in a list
- Made programs are apps
- Fixed: in the C128 languages the clock and RUN/STOP could stand still from the start
- The languages' disk is two
- C= with F1, F3, F5, F7
- The languages show how far they are
- Fixed: the languages waited for ever for a drive that is not there
- The languages ask before a program is lost
- The benchmarks again
- The six benchmarks for MASM64
- TEXT, a sixth benchmark
- ORDER, a benchmark APL does well
- The languages' speed measured again
- Speed graphs: of the languages in docs/languages/LANGUAGES.md and docs/languages/CBASIC.md
- CBASIC's `NAMES` runs again
- CBASIC: `RUN "NAME"` and `::`
- CBASIC: `CBASIC NAME NEW /M`
- CBASIC: larger programs
- CBASIC: `REM ** KF $3000-$3FFF`
- CBASIC shows how far it is
- CBASIC 0.03: `MAKE`, files, BASIC's own programs
- CBASIC 0.02: strings and the rest of BASIC but files
- CBASIC, Compiled BASIC
- CBASIC's speed tried
- CBASIC designed
- FORTRAN 0.27 has `FORMAT`
- FORTRAN has `COMPLEX` numbers
- FORTRAN has `REAL` numbers and math functions
- COBOL: big numbers, relative files, groups
- COBOL 0.26 (C128 0.28): `GO TO A B C DEPENDING ON N`
- XBASE, dates and days
- XBASE, four more examples
- XBASE: `BROWSE` and forms
- APL stays when the file named on the line is not there
- APL is faster
- APL128 keeps functions' texts in bank 1
- APL 0.24: loops by recursion up to 1.5 times as fast
- ALJABR64 and CLI had the same letter in KEEP, so ALJABR64 could take CLI's mark for its own (started from BASIC after CLI)
- ALJABR64: RUN/STOP + RESTORE on the worksheet goes back to Bench
- LOGO is more like Commodore's
- LANDER:  fly off the screen, over the scores or at a side, and the ship is lost in space, with a sound of its own
- FORTH: `MAKE` has more room for big programs (its table goes over the variables)
- LOGO:  a turtle language written in our FORTH, a program with its own prompt: `REPEAT 4 [FD 50 RT 90]`
- FORTH: a program made with `MAKE` now keeps all of the file code (LANDER's best score was not saved)
- LANDER, a game in FORTH
- SNOBOL128:  SNOBOL for the C128's own mode, 40 or 80 columns
- SNOBOL, step 4, the C64's half
- SNOBOL, step 2
- SNOBOL, step 3
- SNOBOL 0.01: , a new language on LANG2 (step 1 of docs/languages/SNOBOL.md): text and patterns, a subset of SNOBOL4, with the other languages' editor
- PROLOG: (new, 0.01, on LANG2
- PROLOG designed
- MASM64 0.01, new: an assembler
- The CLAY64 programs (ASSIGN's trial, the benchmarks, PROLOG) are commented throughout, the same code
- CLAY64 designed
- MULANG, step 1

**Commands and tools**

- ASSIGN: a drive is written `8:`
- PIP (`COPY`, `MORE`) takes short names and paths
- Fixed in ISHOWSPEED
- ISHOWSPEED 0.20: an installed folder against a disk image
- SYSINFO 0.15: a RUN64 tab
- Fixed: PREFS started without a shell showed garbage in the settings it had no values for
- MOUNT:  a disk image in the Ultimate's drive A or B, by name, path or assign
- `BOOT /F`: run64 started fresh
- Fixed: after `BOOT` the next start took it for a crash (in the development build it asked for a core dump)
- BOOT 0.03 takes assigns
- DISKUTIL 0.05: BOOTBLOCK
- Fixed: `PATCH64 /L` lists the patches of home's folder on a CMD drive too
- PATCH64 0.03 lists the patches there are
- STATUS.PATCH: `@` in BASIC shows the drive's status
- ALARM CLOCK 0.34: four more faces
- Fixed: UPDATEDB called the languages in `APPS/LANGS` gone
- CHECKLIST 0.34 finds its programs on other drives
- Fixed: CHECKLIST and DEEPNOTE did not say that they use $C000 (for the feedback line), so SCREEN did not step aside
- ULTSPEED (DEV builds) moved to the CLI disk, for room
- NETSPEED's first figures from the user's U64
- NETSPEED 0.01

**Demos**

- BALLS: `GAME OVER`
- Fixed: BALLS' CLEAR left the balls on the screen until the next one (`common/spritemux.inc`: no sprites at all did not turn the last ones off)
- BALLS: gravity both ways
- BALLS 0.12: balloons
- LISSAJOUS: up to 32 balls, up to 24 voices
- LISSAJOUS 0.10 sounds
- DEEPNOTE 0.15
- UILAB 0.30:  WIDGETS (W, or its button on CONTROLS): the controls the sound programs use on one page, with a sound: slider with a knob, waves two ways, a number, drawbars, voices, PLAY, picking with the hand

**The C128**

- C64 programs from C128 mode
- VDC64: (apps/vdc64/
- The C128 boot block has its source here
- VI128 0.04: patterns in `/` and `:s`

**Disks, building and documentation**

- The Ultimate's SD card in SPEED.md
- The changelog of 0.83 and before
- `apps/` in the repository
- EVOLUTION.md
- PROPOSALS.md
- Four more diagrams
- The documentation checked against the programs
- Written down, not built: PANELS.md, describing a program's screen as a list of controls in CLAY64
- Notes for agents
- Four more diagrams
- New diagrams in the docs
- `OLD_TOOLS`:  U64PROBE and ULTSPEED, no longer needed, are left off the diagnostics disk unless asked for (BUILD.md)
- Designed: accessories, small programs in a window over a waiting program (ACCESSORIES.md)
- The diagnostics disk starts in CHECKLIST
- Fixed: `make -j` could fail at random on the TO TEST lists (all four wrote one temporary file)
- docs/SCREENSHOTS.md
- The diagnostics disk
- docs/NEW-PROGRAM.md and `starter/`
- docs/FEATURES.md: the features, the fanciest first
- `make netspeed-run`
- The disks:  VI128, PLANETS and RASTER are on the CLI disk now (VI128 on the C128 disk too), GROOVE, NOCTURNE and FAT on the MIDI disk (docs/BUILD.md)
- Designed: one editor core for CEDIT and the languages (docs/languages/EDITORS.md), the assembler MASM64 (docs/languages/ASSEMBLER.md), a tracker (docs/TRACKER.md)
- The changelog by release
- `make config`
- `make` alone shows what can be made
- XDOS64O is off the main disk
- WWW64's design fits cbmproxy
- Fonts for more languages

### 0.85 (2026-12-27)

**The system**

- The mouse wheel over a value changes it by a step
- RUN/STOP + RESTORE goes back to the shell in turbo too
- Small fixes: INFO 0.22 and SYSINFO 0.13 run in turbo (`H`), so with TURBO AUTO they show the speed programs get, not 1 MHz
- TURBO AUTO works

**Bench, CLI and DESK**

- The file chooser no longer closes by itself in MIDIPLAY
- Bench: C starts CLI
- The file chooser stays open, and opens where it was
- The file chooser: the drive lit on the bottom line
- Disk images are `DIR`
- CLI's COPY works again (PIP 0.08)

**Installing and starting**

- INSTALLER: INSTALL FROM and INSTALL ON on its second page
- INSTALLER reads the disk straight from the Ultimate too
- INSTALLER says when it copies over the bus, and why
- INSTALLER checks every file it writes to the Ultimate
- INSTALLER writes straight to the Ultimate's storage
- INSTALLER: more folders
- INSTALLER shows the time

**Sound programs**

- HARMONIC: the drawbars have a page of their own again, BARS
- ORGEL, HARMONIC: HOLD plays no new note when no voice is left
- ORGEL, HARMONIC: a light for each voice
- ORGEL, HARMONIC: a play triangle
- ORGEL, HARMONIC: HOLD without ARP makes each key a switch
- HARMONIC: ROTOR (F7) is heard at once
- HARMONIC: a list of 128 instruments
- ORGEL, HARMONIC: setups 9 and 0
- ORGEL, HARMONIC: SPACE plays and stops the sequencer
- HARMONIC 0.01, a synthesizer of harmonics
- ORGEL: the mouse wheel changes the sound on the page SOUND only
- ORGEL: F1 and the left arrow go to PLAY
- ORGEL shows the notes on a staff
- ORGEL: CTRL goes to the list of sounds and back
- ORGEL: the layout MANUALS is ORGAN
- ORGEL has a drum machine, as old organs did
- ORGEL has eight examples to play with
- ORGEL 0.02: the mouse wheel
- GM.IN64: our own sounds a group a bank
- PRELUDE15MIX on the MIDI disk
- MIDIPLAY: longer songs with a REU
- MIDIPLAY loads files from any folder
- MIDIPLAY: a click on the bar goes there
- MIDIPLAY shows the chord
- MIDIPLAY: a staff in place of the oscilloscopes
- MIDIPLAY 0.36: every SID plays, up to 8, 24 voices
- Sounds in banks of 16: MIDIPLAY, KLANG, ORGEL
- Instruments with their full names

**Lessons**

- Lessons: the notes' names under every keyboard
- Lessons 33 to 40, MODES, MINORS, EXTENSIONS, MODULATION, PACE, FORM, DRILL and SKETCHPAD: the course's disk 5, Keys and form, and its end
- Lessons 25 to 32, TEXTURE, BASSLINES, MOTION, CANON, ROOM, HOCKET, SUSPEND and ARRANGE: the course's disk 4, Lines
- Lessons 17 to 24, OFFBEAT, SIXEIGHT, SWING, TRIPLETS, CROSSING, RIFFS, BREATH and BUILDS: the course's disk 3, Groove
- CARDS: `HOME` goes to the home stack
- The lessons disk has CHECKLIST
- Lessons 11 to 16, SEVENTHS, FUNCTIONS, VISITORS, BORROWED, LOOPS and REHARM: the course's disk 2 is complete
- CARDS keeps your score
- The lessons are on their own disk only
- Lesson 10, VOICES, and an A/B switch
- Lessons disk 2 begun: INVERSIONS
- A lessons disk, `build/lessons.d81`

**Languages**

- Fixed: a mouse button was a key
- F4 lists every file in FORTRAN and COBOL
- XBASE's programs are `.XB64` files
- XBASE 0.01, a small dBase III
- ALJABR64: always a way back to the worksheet
- ALJABR64: `quo`, `rem`, `gcd` and `cancel`
- ALJABR64 0.04: `integrate` and `taylor`
- SKETCH, FORTH's example, is a little PETSCII paint program
- FORTH's MAKE: no longer takes the letters of a string for addresses: some programs come out smaller

**Commands and tools**

- INFO's lines are shorter
- Fixed: `BOOT 9:` and `BOOT /D9` start the disk in drive 9 (BOOT 0.02
- DISKUTIL 0.03
- ULTSPEED's first report
- ULTSPEED 0.01

**Demos**

- DEEPNOTE 0.13: a bar shorter

**Disks, building and documentation**

- UILAB is on the CLI disk now
- `make clean` keeps `build/results`
- TO TEST: FORTH's, ALJABR's and XBASE's items are on the languages disk's list, where the programs are, no longer on the main disk's
