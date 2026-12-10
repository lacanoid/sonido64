# Sonido64

**Documentation: [lacanoid.github.io/sonido64](https://lacanoid.github.io/sonido64/)** (the `docs/` folder, formatted)

A sound effect editor for the Commodore 64. It edits tables of SID sound effects (12 bytes per effect: voice, waveform, pitch, slide, length, envelope, pulse width, loop, chain), plays them on the real SID through a small sound driver that a game can use as it is (it comes from the game JOUST64), and loads and saves them on disk.

Minibench (mb64), a small shell in the same style, lists the files on a drive and starts programs, which come back to it when they end. imon is a very small command-line shell for trying out running programs with arguments.

- What it does: [docs/SPEC.md](docs/SPEC.md)
- Notes for Claude Code: [CLAUDE.md](CLAUDE.md)
- The built-in effects, the table Sonido64 starts with: [data/joust64_fx.s](data/joust64_fx.s)
- The web editor it is based on (open in a browser): [reference/web-editor/sound_editor.html](reference/web-editor/sound_editor.html)
- The font, chars14_mac (a freeware Mac-style interface set): [docs/FONT.md](docs/FONT.md)
- imon, the command-line shell, and how arguments are passed: [docs/SHELL.md](docs/SHELL.md)
- Minibench (mb64): [docs/MINIBENCH.md](docs/MINIBENCH.md); how it runs programs and what they must do to come back: [docs/RUNNING.md](docs/RUNNING.md)
- User interface abstractions, shared by all our programs: [docs/GUI.md](docs/GUI.md); system abstractions (ROM, memory, files and drives): [docs/SYS.md](docs/SYS.md); shells and running programs: [docs/SHELL.md](docs/SHELL.md)
- The text and BASIC editor, txed64: [docs/EDITOR.md](docs/EDITOR.md)
- The core, xdos64 (the nucleus, the Ultimate library, sounds, the REU): [docs/XDOS.md](docs/XDOS.md)
- What is being worked on, and the ideas: [docs/ROADMAP.md](docs/ROADMAP.md)

**Documentation:** [docs/](docs/README.md), the home page for all the programs and conventions.

## Download

A ready program is in [prebuilt/sonido64.prg](prebuilt/sonido64.prg) (the latest version; `LOAD"SONIDO64.PRG",8` and `RUN`, or drag it into VICE). Minibench's boot disk, with all the other programs on it, is built by `make` (or `make d64`): `LOAD"*",8` and `RUN` start Minibench, or with JiffyDOS just SHIFT + RUN/STOP, which loads and runs the first file.

## Building

Needs the cc65 suite (`ca65`, `ld65`), VICE's `c1541` and Python 3 (`tools/fxtable.py` turns `data/joust64_fx.s` into the built-in table with its names, and into a table file).

```
make          # every program (build/*.prg) and build/sonido64.d64, the one disk: Minibench mb64u first (it boots), then mb64, mb64m, Sonido64, imon, CHOOSE, INFO, XDOS64, TXED64, the tables JOUST64, ARCADE, UI, DRUMS and SCIFI (.SN64), the text README, the manual (*.TXT) and the BASIC test programs HELLO, OOPS and TBUF
make d64      # the disk only
make prebuilt # copy the PRG to prebuilt/
make run      # Sonido64 in VICE (x64sc, PAL); make run-ntsc for NTSC; make run-mb the disk
```

`make run` uses the newest `/Applications/vice-*/bin/x64sc`; set `X64=...` to pick another.

`tools/vicetest.py` drives the program in VICE through the binary monitor (type keys, read and write memory, read the screen), for tests. VICE's monitor cannot move a joystick or a mouse: the `fake_ports` step replaces `read_ports` with a copy from $02A7-$02AA (port 2 lines, port 1 lines, POT X, POT Y), and the test writes those.

## Status

The five first steps (CLAUDE.md) are done; step 5, variations, came last: random variation, slots A-D, the ideas page. Slots and made ideas live in memory only: they are not saved with the table, and loading a table clears the slots.

## Files

Tables are saved on the drive the editor was loaded from. Tables are USR files named `.SN64` (`.SON64` before V0.26: load those by their whole name). The disk has example tables: `JOUST64.SN64`: the built-in effects and six more, 23 in all (load it with L and `JOUST64`; it is data, not a program). The table file format and the export are in [docs/FILES.md](docs/FILES.md). Errors from the drive (file not found, disk full, write protect) show on the bottom line; so does a file that is not a table. Through a 1541 a table loads in a second or two.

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
| L, C= + O | load a table: type its name (`.SN64` is added to a name without a dot) (it starts as the current table's), RETURN loads, RUN/STOP cancels |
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

Letters on light blue are keys: V for VARY, O for COMPARE, and so on (the whole word for STOP and DEL).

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
- A click anywhere while a file name is being typed cancels it. On the ideas page a click on an idea chooses and plays it.
- Right button: stop all voices.

While anything in port 1 is pressed (a mouse button, a joystick), the keyboard is not scanned: those lines would read as keys.

In VICE: Settings, Control port 1: Mouse (1351), then grab the mouse (Alt+Q / Cmd+M in the SDL version).

## Changelog

- 2026-12-10, docs: [docs/UNSETTLED.md](docs/UNSETTLED.md), every open question in one list (waiting for a decision, chosen while building and to confirm, then by area), each linked to where it is discussed.
- 2026-12-10, docs: [docs/CMDSETS.md](docs/CMDSETS.md), the shell commands of AmigaDOS, CP/M, RT-11, MS-DOS, Unix and VMS compared, beside the C64's drive commands and imon, in four tables (files, directories and drives, programs and the shell, the system), with what follows for imon's command sets.
- 2026-12-10, **txed64 0.05: LINES mode**. F1 switches TEXT, LINES and BASIC, converting the whole text (from TEXT the lines are numbered 10, 20 ...; from BASIC only when the spelled-out text fits). LINES are numbered lines stored as typed, saved as a PRG at their own load address ($A000 for a new one) with the links set for it; a PRG not at $0801 opens as LINES (without a type too, when a link follows the address). The editor now starts at $8100 (512 bytes more code room). Docs: [docs/RESOURCES.md](docs/RESOURCES.md), resources and resource files (commands, assigns, apps; icons, sprites and characters as text); assigns for every program through an xdos64 build that hooks the KERNAL's OPEN, LOAD and SAVE, and search paths (COMMANDS.md, XDOS.md).
- 2026-12-10, **docs: commands, assigns, internals**: [docs/COMMANDS.md](docs/COMMANDS.md) is now about the shell's commands: internal (imon's `$ @ # X ?`), defined (a `COMMANDS` text file, `%1 %2` for arguments, most commands becoming drive commands), command sets that mimic AmigaDOS (preferred), CP/M, MS-DOS, Unix, VMS and RT-11, and assigns (device names of 1 to 4 letters, `SYS:INFO`, kept small in the core). The lists (commands, apps, assigns) are read only as numbered-lines PRG files, not SEQ, to keep the shells and the core small; the editor converts. Implementation details (lines in memory, our own LNKPRG, the assigns table) moved to the new [docs/INTERNALS.md](docs/INTERNALS.md); Minibench's `APPS` list to MINIBENCH.md; the capability letters to SYS.md.
- 2026-12-10, **docs: a roadmap, the front page, corrections**: [docs/ROADMAP.md](docs/ROADMAP.md) lists every project and idea with its status; the docs' front page links the apps, shells, commands and the core; about 35 statements that no longer matched the code were corrected (versions, addresses, sizes, the editor's memory, the REU path back to the shell, the manual's U drive).
- 2026-12-10, **xdos64 0.06, INFO 0.08, txed64 0.04: REU partitions; faster paging**: the REU is divided into named partitions, written as Supermon writes addresses (`XDOS 06 07,RAMDISK 00 03`; hex, ranges inclusive), set by `make XDOS_REU=...` (the default) or `XDOS64 REU:...` (the command line); the EBR is now the REU's last page, with the partition table (version 2), and xdos64 keeps its blocks in the partition `XDOS`; `rx_part` (API 4) gives a program its partition's pages. xdos64 and INFO show the table. txed64: PAGE DOWN draws the screen once (it was drawn again for each line), PAGE UP walks the text once.
- 2026-12-10, **INFO 0.07, xdos64 0.05**: INFO shows whether xdos64 is loaded: its version, its launcher's and the library's API (`XDOS64   V0.05, LAUNCHER 2, API 3`), `NOT LOADED`, or `NO LIBRARY` when the RAM under the KERNAL was overwritten; xdos64 keeps its version in the nucleus at $CFDD.
- 2026-12-10, **xdos64 0.04, Minibench 0.26: the REU**: xdos64 uses the top banks of an REU (`XDOS_REU_BANKS`, 1 by default), with an expansion boot record (EBR) in their last page that survives a reset; blocks are kept by name and moved in whole pages (`rx_mount`, `rx_put`, `rx_get`, `rx_shell`, API 3). Minibench keeps itself there at its start, and the launcher in the nucleus brings it back from the REU when a program ends instead of loading it (LAUNCH_VERSION 2).
- 2026-12-10, **xdos64 0.03, Minibench 0.25: sounds**: the core carries Sonido64's sound driver and the UI table under the KERNAL (API 2: `sfx_init`, `sfx_play`, `sfx_stop`, `sfx_frame`); Minibench plays TICK, SELECT, OPEN, BACK, CLOSE and ERROR when xdos64 is loaded. The stub reads its answer before turning the interrupts on (an IRQ may call it too). vicetest: `ram ADDR N` reads the RAM under the ROMs.
- 2026-12-10, **capabilities, INFO 0.06**: xdos64 tests the machine at its start and fills the capability bytes in the nucleus's page (`common/caps.inc`: PAL/NTSC, C128, REU and its size, JiffyDOS, Ultimate); the tests are `common/detect.inc`, shared with INFO (the REU test now puts back the bytes it writes). SYS.md: memory models (LOW, LOW8, HIGH, EDITOR, CORE) and programs that stay by lowering MEMSIZ.
- 2026-12-10, **diagrams in the documentation**: 20 SVG diagrams, at least one on every page (memory maps, how a program is run and comes back, Minibench's screen and what RETURN does, the editor's memory and lines, file specs and list lines, xdos64's call, an effect's bytes and a voice's frames, the window layout); drawn by `tools/diagrams.py` (`make diagrams`).
- 2026-12-10, COMMANDS.md: the lists (and later assigns, `ASSIGNS`) are BASIC-format files: linked numbered lines, loaded by the KERNAL's LOAD, the text not tokenized; the editor's third mode, lines. XDOS.md: a smaller build planned for new firmware and the C64 Ultimate (`XDOS64N`).
- 2026-12-10, **txed64 V0.03**: a close box (top left) and the mouse (a click puts the cursor there); RUN/STOP quits when nothing is unsaved; the editor now at $8300. The JiffyDOS tip: SHIFT + RUN/STOP boots the disk. Four more example tables for Sonido64 on the disk: ARCADE, UI, DRUMS, SCIFI (`data/tables/`).
- 2026-12-10, docs/XDOS.md: xdos64's own page (what it gives, its memory, the nucleus, the Ultimate library, plans; why lists would be kept under BASIC's ROM). COMMANDS.md: two files, `COMMANDS` (amon) and `APPS` (Minibench), one line format; the spec is `8:`; commands are made in the editor; imon stays small, amon is the bigger shell with the lists and build options.
- 2026-12-10, docs/COMMANDS.md (planned): commands (shells) and apps (desktop) as one text list, `PROGRAMS`, a line a program: name, spec, the extensions and types it opens, and its bits as letters (`+PNEAJKG !R #TB`, as pip's options); with file specs (`DEVICE:PATH`), bits, and the lines code shared with the editor; our own LNKPRG for lists kept under BASIC's ROM.
- 2026-12-10, **the manual on the disk**: MANUAL.TXT, MINIBENCH.TXT, SONIDO64.TXT, TXED64.TXT, IMON.TXT, DRIVES.TXT (SEQ, about 1.5 KB each; `data/manual/`), for users and to try the editor on. **Sonido64 V0.26**: tables are `.SN64` (was `.SON64`); a table named on the command line is loaded at the start (`SONIDO64 "NAME.SN64" /D9`). **Minibench V0.24**: RETURN on a `.SN64` (or `.SON64`) file opens it in Sonido64. **txed64 V0.02**: the lower and upper case set (SHIFT + C= switches), its own words in capitals; shifted letters were shown one letter early.
- 2026-12-10, tools/u64run.py and `make u64`: the disk on an Ultimate 64 over the network (uploaded and mounted on drive A, reset, `LOAD"*",8`, `RUN`; the REST API, or `--socket` for the DMA service on port 64). The `MEM_` constants for the named memory areas in rom.inc and sys.inc.
- 2026-12-10, SYS.md: named memory areas (TPA, EDITOR $C000, CORE $CC00, NUCLEUS $CF00, KEEP, LAUNCH, UNDERBASIC, UNDERKERNAL), one `PR_MEM` bit each.
- 2026-12-10, SYS.md: relocatable (runs from any TXTTAB: BASIC programs, Supermon64) as a program's capability; what a shell can do with it.
- 2026-12-10, SYS.md: the defaults for a program without capability bytes (no mouse required, port 2 for the joystick); `PC_UI` can be used with a joystick alone (console-like setups); the joystick's port is a behaviour: port 2 or the user's setting, port 1 by default misbehaves.
- 2026-12-10, SYS.md: capabilities and requirements told apart (a requirement byte has the layout of the capability byte it is checked against, so a missing one is one AND); the video standard as two bits, PAL and NTSC, on the machine and on a program (both: it runs on either).
- 2026-12-10, Minibench V0.23: a wider list, as the Ultimate's menu: names from column 2, up to 26 characters (drive 10 and U cut them at 16 before), then the icon, the type and the blocks.
- 2026-12-10, **txed64 V0.01**, Minibench V0.22: the editor's first version (`txed/`, docs/EDITOR.md): text and BASIC programs, the text being BASIC's program at $0801, the editor at $8400; typing, DEL, RETURN, wrapping, save, open, quit. Minibench opens files in it: E on a PRG, SEQ or USR file, RETURN on a SEQ or USR file. tools/vicetest.py: VICE no longer takes the focus (macOS).
- 2026-12-10, SYS.md: input and the user interface as capabilities too: the machine's (`CAP_INPUT`: mouse, joysticks, paddles, light pen, 80 columns) and a program's (`PC_UI`: text only, full-screen text or graphical; mouse, joystick, keyboard alone); the user's settings as bits too (`CAP_PREFS`: the joystick's port, so programs read the port the user names).
- 2026-12-10, Minibench V0.21: on Ultimate firmware before 3.15, a disk image chosen on the software IEC drive is mounted from drive U's folder when the same name is there (`NOT IN U'S FOLDER: MOUNT IT FROM U` otherwise). SYS.md: how drives and devices handle things (the commands they take, how they list names) are capabilities too.
- 2026-12-10, docs: **GLYPHS.md**, the character sets' tables moved out of GUI.md, with pictures of the characters (`tools/glyphs.py`, `make glyphs`); **SIZES.md**, the sizes of the programs, Minibench's options and the modules (`tools/sizes.py`, `make sizes`); SYS.md, **Capabilities** (planned): what the machine and drives can do, as bits in the core, found by INFO and asked with AND; programs declare theirs too (the memory they write, how they behave), so a shell sees conflicts with the editor, the core and the nucleus before running them.
- 2026-12-10, xdos64 V0.02, Minibench V0.20, imon V0.06: the Ultimate code is one library, `common/ult.inc` (API: `common/ultapi.inc`). **xdos64** keeps a copy in the RAM under the KERNAL, with a stub at $CE00 that switches the KERNAL out around a call. Three Minibench builds: **mb64u** (the library built in; now the disk's first file), **mb64** and **mb64m** (smaller: they use xdos64's library when it is loaded, otherwise no drive U and no mounting, `U NEEDS XDOS64 LOADED (OR MB64U)`). umon64 is renamed **imon** (`imon/`, `IMON` on the disk; it loads itself again as `//:IMON`).
- 2026-12-10, Minibench V0.19: a PRG chosen on drive U runs: the software IEC drive is sent to the same folder (`CD:` and its path), Minibench goes to that drive, finds the program and runs it.
- 2026-12-10, Minibench V0.18: an image is mounted on the Ultimate's drive that is on (A, else B; GET_DRVINFO), at the number it is set to, and Minibench shows that drive (it was always 8); PARENT there goes back. Both drives off: `THE ULTIMATE'S DRIVES ARE OFF`.
- 2026-12-10, INFO V0.05: a FIRMWARE line: 3.15 or later, or before 3.15 (no command gives the version; GET_FATNAME is tried). The Ultimate line is shorter (`ULTIMATE U64, IEC DRIVE 10`), so it no longer wraps.
- 2026-12-10, Minibench V0.17: drive U is a build option, `MB_DRIVE_U` in `mb/config.inc`: 1 (the default, the binaries) with it, for Ultimate firmware before 3.15; 0 without (about 800 bytes smaller; the software IEC drive's mount, firmware 3.15, stays).
- 2026-12-10, Minibench V0.16: drive U listed nothing: a refusal was read from the carry after the status check, which that check always sets, so `00,OK` counted as a refusal (OPEN_DIR, and going into a folder and mounting the same way). Fixed.
- 2026-12-10, Minibench V0.15: **drive U**, the Ultimate's own file system (SD, USB) through the command interface's DOS target, as GUI64 does: folders, and disk images mounted on drive 8, with any firmware (the software IEC drive's mount needs 3.15). The U button and key; PARENT goes up a folder. `mb/ufs.inc`.
- 2026-12-10, Minibench V0.14: a click in the column of the scroll arrows, between them, pages up (upper half) or down (lower half).
- 2026-12-10, Minibench V0.13, INFO V0.04: the U64 report showed why mounting failed: GET_FATNAME (the first step) is in the Ultimate firmware from 3.15 on; older firmware answers `$01` to it. Minibench now says `COULD NOT MOUNT 1 NEEDS FIRMWARE 3.15`, INFO's mount test says so too. INFO prints a byte as `$01` (it printed `$$01`).
- 2026-12-10, umon64 V0.05: `?` shows a one-line help, `HELP: COMMAND OR $ @ # X ?`, the same line umon64 shows when it starts.
- 2026-12-10, INFO V0.03: `/D` resets each drive (`UJ`) so its status line names the DOS; without it INFO resets no drive (the line is the drive's last answer), so that an output redirection could work. Redirection itself belongs in the core or the nucleus (SYS.md).
- 2026-12-10, INFO V0.02: DIAG64 is renamed **INFO**. `INFO /F` also saves what it prints as `INFO.TXT` (a SEQ file, plain text, replaced each time) on the drive it was loaded from, for reading on a PC; `INFO /F NAME.D64` with the mount test. (Output redirection in the shells, `>FILE`, would need resident code that catches CHROUT while the program runs: later, in the nucleus.)
- 2026-12-10, DIAG64 V0.01: **DIAG64** (`cmds/diag64.s`), a system report: C64 or C128, the KERNAL revision and JiffyDOS, PAL or NTSC (the raster lines), a C128's VDC, the SID model and a second SID, an REU's size, the Ultimate's command interface and its answers, and each drive's DOS (after `UJ`). `DIAG64 NAME.D64` runs Minibench's three mount steps with every answer shown, to debug mounting on the Ultimate. **One disk**: `build/sonido64.d64` now holds everything (Minibench boots); the separate Minibench and umon64 disks are gone.
- 2026-12-10, xdos64 V0.01, Minibench V0.12, umon64 V0.04: **xdos64** (`xdos/`), the core for a start: run once, it puts the nucleus at $CF00 with a copy of the shells' launcher; Minibench and umon64 then run programs through it, so a program that overwrites the tape buffer still comes back (tested with the new BASIC program TBUF). On both disks. Minibench: no LIST button or L key (the current drive's button or key reads the directory again), no blocks shown for directories, the Ultimate 64 shown as `U64` (it said `64U`), a failed mount says which step failed. SYS.md: extensions decide the type and the application that opens a file (a first table). EDITOR.md: the editor could move itself to the top of the TPA and keep the text at $0801.
- 2026-12-10, Sonido64 V0.25: tables are named `.SON64`: a name typed without a dot gets it (`JOUST64` is `JOUST64.SON64`), a load that finds none tries the bare name (older tables); the list shows the name without it, and export suggests `.S` instead. The example table is `JOUST64.SON64`, a USR file, on both disks that have it; an example text file, `README` (USR, PETSCII, from `data/examples/readme.txt` by `tools/asc2pet.py`), for the editor. SYS.md: resident and transient programs; the **core** at $CC00-$CFFF (the DOS wedge's place, free with JiffyDOS) and its last page, the **nucleus**; the editor's resident build gets $C000-$CBFF, 3 KB.
- 2026-12-10, CHOOSE V0.03: Minibench's colours (white paper, cyan for the chosen file, light grey bars, the key letters light blue, messages yellow; the text reversed in the ROM font, as mb64m), the border and background put back at the end. `tools/vicetest.py`: `png` saves VICE's own picture of the screen (its own drawing had the ROM font's colours inverted).
- 2026-12-10, CHOOSE V0.02: the mouse in the file chooser (as in Minibench: click to choose, double click to open, the scroll arrows, the keys on the bottom line); scroll arrows when the list is longer than the screen. GUI.md: **Glyphs**, the interface symbols by function across ASCII, PETSCII (graphics and text sets), chars14_mac and MouseText, with a symbolic name for each and what is missing where; `common/glyphs.inc` defines the names for each font (stand-ins where a font has none), used by Sonido64, Minibench (both builds) and CHOOSE, whose programs are unchanged byte for byte.
- 2026-12-10, Minibench V0.11: **mb64m**, Minibench in the ROM font (the setting `MB_ROMFONT`): PETSCII characters for the icons, the title bar, the close box and the scroll arrows; 2 KB smaller, nothing at $3800; it comes back to `MB64M`. On Minibench's disk. `tools/vicetest.py` draws the character ROM in its pictures.
- 2026-12-10, Sonido64 V0.24: ORIG is now COMPARE (as on synthesizers; the key is still O). EDITOR.md: the file type in the name (`,S`, `,U`), and the options `/A`, `/T`, `/N`. A documentation home page, [docs/README.md](docs/README.md).
- 2026-12-10, Sonido64 V0.23: C= + O and C= + S do what L and S do (GUI.md's keys; the labelled keys stay). Tables are saved as USR files (user files, SYS.md); loading opens the name on a data channel and once more with `,U` when the drive answers FILE TYPE MISMATCH, so older PRG tables still load. On the ideas page CLEAR moved a column right, apart from KIND.
- 2026-12-10, CHOOSE V0.01: `common/chooser.inc`, a file chooser in the ROM font (a small Minibench: directories, disk images, the parent, drives 8-11; the drive's directory put back at the end; about 1.8 KB of code, 3.2 KB of data), and `cmds/choose.s`, a command that prints the chosen file as it can be loaded (`"/GAMES/:FOO",8`); on both disks. EDITOR.md: text files saved as USR, no extension added, options as arguments, the chooser in the TPA build (a build setting leaves it out).
- 2026-12-10, Minibench V0.10, umon64 V0.03: one launcher for all shells, the same bytes in each (189 bytes in the tape buffer), so one shell copying it over another's changes nothing. What changes lives in KEEP ($0110-$013E, the bottom of the stack page: free to BASIC and the KERNAL without tape, and kept through a reset): the shell to return to is just a drive and a file name, `:*` (the first file) when none is set. A shell started by another (umon64 from Minibench) goes back to it when left. rom.inc and sys.inc: KEEP.
- 2026-12-10, Minibench V0.09, umon64 V0.02: `make` also builds `build/mb64.d64`, which now holds every program: Minibench (it boots), Sonido64, umon64, the joust64 table and the test programs HELLO and OOPS. A shell started by another shell (umon64 from Minibench) puts back the READY vector the other's launcher kept before copying its own (`sh_unhook`); it then returns to BASIC, not to the first shell. Before, BASIC's READY vector was left pointing into the overwritten launcher.
- 2026-12-10, umon64 V0.01 and Minibench V0.08: umon64 (`umon/`), a very small command-line shell: `NAME ARGS` runs a program with arguments and says how it ended (END, a BASIC error number, or why it did not load); `$`, `@CMD`, `#N`, `X`; a line can be run again by moving the cursor up to it. Arguments as run64's kmon64 passes them: the command line in BUF ($0200), COUNT ($0B) where the arguments start. The launcher is now shared (`common/launcher.inc`; SHELL_SIG and SHELL_FILE per shell) and takes the program's name from the command line, which freed 16 bytes; a failed load comes back as $F0 + the KERNAL's error. Minibench passes the name as a command line. `tools/vicetest.py`: ROM-font programs (`rom`) and a `regs` step. SYS.md: file types (PRG binaries with `.c64`, SEQ data, USR user files as the default) and hiding unimportant files; GUI.md: the file chooser is a small Minibench; EDITOR.md: a numbering step of 0 is fine.
- 2026-12-10: EDITOR.md: the automatic-number step follows the last two lines (else 10); C= + S always shows the name prompt with the current name, RETURN saves; the resident build is entered only with SYS 49152.
- 2026-12-10: [docs/SHELL.md](docs/SHELL.md): what a shell is, our shells (Minibench; a planned command-line shell like run64's kmon; maybe a small and a large Minibench), the launcher, the current drive and directory, arguments (proposed: the command line in BASIC's input buffer), what a program does to fit in; SYS.md points there. The editor is named txed64 (resident build txed64r); Minibench's EDIT runs it with the file as an argument.
- 2026-12-10: EDITOR.md: two builds, an ordinary TPA program (built first) and a resident one at $C000 (later); INST inserts a control code (`CODE` on the bottom line); RENUMBER (F7) changes GOTO/GOSUB targets too; a new line without automatic numbers takes the previous line's number; no warnings about numbers out of order.
- 2026-12-10: the TPA (TXTTAB to MEMSIZ) in SYS.md, and more memory for later (RAM under the ROMs, an REU, data on disk); the editor's first version: everything in $C000-$CFFF, the text, undo and clipboard in the TPA, C= + S saves at once, opening SEQ and PRG files from Minibench (EDIT); fonts as a user interface abstraction with build-time variants (chars14_mac, ROM upper and lower case) in GUI.md.
- 2026-12-10: [docs/SYS.md](docs/SYS.md), system abstractions: ROM addresses, memory, starting and quitting, interrupts, the machine, files and drives (error channel, names, saving, text files and ASCII conversion, directories), the keyboard, builds. GUI.md is now "user interface abstractions": typing a name, choosing a file (a file chooser as a build-time option, to try first), selections and the clipboard. EDITOR.md: the decisions so far (lines wrap, WYSIWYG tokenization switch, line numbers free and never renumbered, a 0-5 digit number column, own tokenizer and lister for lines up to 250 bytes, undo and clipboard under the ROMs, running from the editor and coming back at the error).
- 2026-12-10: `common/sys.inc`, what the programs include: the documented KERNAL jump table and vectors, and only the undocumented routines and system variables in use, copied from `common/rom.inc`, which stays the full reference where names are settled first. `make` checks that the two agree (tools/syscheck.py) and warns about unused entries. Both programs build byte-for-byte as before.
- 2026-12-10: rom.inc: CLSR ($E544) and KEY ($EA31) as named in pagetable.com's c64disasm; LINPRT ($BDCD) confirmed there.
- 2026-12-10: the last bare system addresses in Sonido64 and Minibench (the cursor colour $0286, the SHIFT + C= lock $0291, the screen editor's flags $C6 $C7 $D4 $D8, the CPU port $01) are named from `common/rom.inc` too; rom.inc's names follow pagetable.com's c64ref maps (LNKPRG, CINT; QPLOP at $A71A), then the 1994 C64 ROM map at zimmers.net, C64rom.txt and C64rom.lib (BASSFT), with our own names marked; both build byte-for-byte as before.
- 2026-12-10: `common/rom.inc`: all ROM entry points and system variables in one file, documented (the KERNAL jump table, the vectors) apart from undocumented (BASIC and KERNAL routines at fixed addresses); Sonido64 and Minibench use it (both build byte-for-byte as before). GUI.md: the C= + key commands (Q, O, W, N, S, X, C, V, Z), the top line and the bottom line. EDITOR.md: line numbers hidden only for text files, automatic numbers for BASIC too, never automatic renumbering of BASIC.
- 2026-12-10: new documents: [docs/GUI.md](docs/GUI.md), the interface conventions of our programs (layout, colours, controls, keys, input devices, disks), and [docs/EDITOR.md](docs/EDITOR.md), the planned text and BASIC editor resident at $C000.
- 2026-12-10, Minibench V0.07: drive buttons 8 9 10 11 (keys 8, 9, 0, 1; the current one lit) instead of DRIVE and the D key; with MB_QUIT there is no QUIT button any more (the close box and the keys). On an Ultimate, a disk image chosen on its software IEC drive is mounted on drive 8 through the command interface, and drive 8 is shown; PARENT there goes back. Images on other drives are entered with CD as before. Not yet tried on a real Ultimate.
- 2026-12-10, Minibench V0.06: the machine in the bottom right corner: `C64`, or `64U` / `U2` / `ULT` when an Ultimate's Command Interface is enabled (`$DF1D` reads $C9, then the control target's GET_HWINFO names the product). `mb/uci.inc`: the command interface (send a command, read the answer and status, with time-outs), for later features.
- 2026-12-09, Minibench V0.05: an icon left of each name (folder, program, disk image or partition, document), the names one column right. New: [docs/RUNNING.md](docs/RUNNING.md), how a shell runs programs and gets the machine back, and what a program must keep. (Programs already run in the directory browsed to: the drive keeps it; checked with a BASIC program reading a file beside it.) `tools/vicetest.py`: a `png FILE` step draws the text screen.
- 2026-12-09, Minibench V0.04: directories (sd2iec, CMD): RETURN, fire or a double click on a DIR entry or a disk image goes into it (`CD:NAME`); P, DEL, ← or the PARENT button back up (`CD←`). HOME and SHIFT + CLR/HOME go to the first file. Both scroll arrows show while the list is longer than the screen (the top one was missing). A program's end reloads `//:MB64` (from the root), then `MB64`. The launcher is at $0334-$03FB (8 more bytes).
- 2026-12-09, Minibench V0.03: up, page up and the joystick's up work (a sign test read the wrong flags); F3 / F5 page up / down.
- 2026-12-09: documentation: fewer mentions of JOUST64 (the driver's origin stays); Minibench's disk no longer has the example table (it showed as a program and ended in a BASIC error).
- 2026-12-09, V0.22: quit first waits (at most about a second) until no key is held, so C= + Q is not typed into BASIC or a shell. Minibench V0.02: back to Minibench even with keys typed at the end (it waits for the keys to be let go and empties the buffer; RUN/STOP held stays in BASIC); quit (close box, QUIT, Q, C= + Q) is a setting in mb/config.inc, off by default.
- 2026-12-09, V0.21: the code shared with Minibench moved to `common/` (theme.inc: all the colours; font.inc; text.inc; ports.inc); nothing changes in use. Minibench V0.01: see [docs/MINIBENCH.md](docs/MINIBENCH.md).
- 2026-12-09, V0.20: quit returns as the program came, so a shell such as run64's loader (kmon) comes back: the sprites moved out of the tape buffer (where the loader lives) to $3700-$37BF; BASIC's zero page $02-$8F, the IRQ vector, the VIC-II registers and the colours are kept at start and given back; no RESTOR, IOINIT or CINT (they undid the loader's hook in $0300 and its colours). Fixed: the zero page was not saved (a loop of more than 128 bytes stopped at once).
- 2026-12-09, V0.19: the waveforms as one-character symbols (four glyphs drawn into unused font codes $E0-$E3) instead of TRI SAW PUL NOI; the title bar: close box, a space, the title, stripes to the end; the "1-4: TRI, SAW, PULSE, NOISE" line and the 1-4 keys on the waveform are gone (left/right still step through the waveforms).
- 2026-12-09, V0.18: on the ideas page, choosing an idea (click, F1/F3, joystick) shows it in the fields; the hand is filled and orange (the arrow stays red); the close box has a gap and stripes on both sides.
- 2026-12-09, V0.17: quit returns to BASIC through the KERNAL (RESTOR, IOINIT, CINT) and back to the SYS. The list's arrows one column right; the line above the fields (number, name, edited) is gone. The ideas page edits the chosen idea, and its NEXT chains to other ideas (the driver keeps, per voice, which table an effect came from); DEL keeps the chains right; CLEAR (SHIFT+CLR/HOME). The envelope of voice 3 over time beside the scope (sprite 5). A pointing hand while picking a target: a slot, or the next in a chain by clicking NEXT, then the list.
- 2026-12-09, V0.16: quit: the close box at the top left or C= + Q, back to BASIC (RUN starts the editor again); "save changes?" first when the table was changed (bytes, added effects, names), with YES / NO / CANCEL. BASIC's pointers under the editor's zero page are kept and given back.
- 2026-12-09, V0.15: on the ideas page the joystick's fire plays the idea (fire + up/down chooses one).
- 2026-12-09, V0.14: rename an effect (M, RENAME) and copy it to another number (P, COPY), both with the prompt on the bottom line.
- 2026-12-09, V0.13: PLAY moved below the scope; the button row under the slots is one shorter.
- 2026-12-09, V0.12: the driver (src/sound.s) gets two extensions: voice -1 ($FF) is any voice (the third if free, else the second, else the first), and a chain to an effect on another voice starts it at once, beside the first (on the same voice it still waits for the end). The VOICE field has a fourth radio button, ANY. The JOUST64 table sounds the same; JOUST64's own driver does not have these yet.
- 2026-12-09, V0.11: fixes: an idea playing shows its own name among the voices (not the chosen effect's); on the ideas page a click on the scope plays the idea on voice 3.
- 2026-12-09, V0.10: a scope of voice 3 in sprite 6 (24 x 21), click it to play the effect on voice 3; letters that are keys on light blue (a cell has one colour besides black, so a blue letter on white cannot be done).
- 2026-12-09, V0.09: the pointer is sprite 7, red; the status line shows the SID model (6581 or 8580, found at start) where MOUSE was.
- 2026-12-09, V0.08: variations: V (random variation, as in the web editor), slots A-D per effect (SHIFT/CTRL/C= + 1-4, and buttons), the ideas page (I): six ready-made ideas, ten more of a kind (M, K; the web editor's rules), play, use, add as a new effect, delete. A row of slot buttons in place of the key help. Memory: the BASIC ROM is switched out (RAM to $BFFF); the font is fixed at $3800, read-only data after it; the PRG is 16 KB (65 blocks).
- 2026-12-09, V0.07: load (L), save (S) and export (X), as keys and buttons: a name prompt on the bottom line, the drive status after every command, messages; the table's name heads the list; `joust64` on the disk image. Two button rows; the key help is shorter.
- 2026-12-09, V0.06: the screen in the chars14_mac font (black ink, a paper colour per cell: cyan highlights, grey buttons, yellow while typing; check boxes for the waveforms and re-gate, radio buttons for the voice, scroll arrows, a striped title bar); the default list without the effects with a digit in the name (FLAP2, STEP1, STEP2, DIE 2-4), except SCREECH2, which SCREECH chains to: 17 effects.
- 2026-12-09, V0.05: 1351 mouse in port 1 (pointer, click to choose and play, drag to change a field, wave and re-gate switches, list scrolling, buttons PLAY STOP ORIG REVERT CHAIN, right button stops); a joystick in port 1 works while no mouse is seen; no keyboard scan while port 1 is pressed.
- 2026-12-09, V0.04: joystick in port 2 (field, value, fire plays; fire + up/down chooses the effect).
- 2026-12-09, V0.03: the editor screen (effect list with edited marks, the 13 fields with readable values, the playing voices, the raw bytes, keys, status) and keyboard editing: steps, hex entry for pitch and slide, waveform switches, chain on/off, play original, revert. The driver's `sfx_load` now computes the row address in 16 bits: the JOUST64 version is right only for effects 0-85 (enough for the game's 23); the result is the same for those.
- 2026-12-09, V0.02: the JOUST64 driver (`src/sound.s`, copied unchanged in behaviour; its outside needs in `src/sound_env.*`) driven by a raster IRQ, 50 times a second on PAL and NTSC; the JOUST64 table built from `data/joust64_fx.s`; keys play effects 0-22.
- 2026-12-09, V0.01: build set up (Makefile, ld65 config, BASIC stub `10 SYS 2061`); title line with the version, PAL/NTSC shown on the status line.
- 2026-12-09: repository created from the JOUST64 sound editor work.
