# Documentation

**run64**, a small system for the Commodore 64, the next generation of [run64](https://github.com/lacanoid/run64): the core xdos64; the shells Minibench, imon and amon (imon and amon improve on the first run64's kmon64); the commands INFO, CHOOSE, CLOCK, KEYS, MIDIPLAY, KLANG and the demos BOXES, UILAB, PLANETS, LISSAJOUS, BALLS, PUZZLE; the apps Sonido64 (the SID sound effect editor the project began as) and txed64 (the text and BASIC editor). Back to the [project page](https://github.com/lacanoid/sonido64/blob/main/README.md) (download, building, keys, changelog).

**Why**: the aim is a collection of nice, interoperable, user-friendly **sound apps** for the C64 (Sonido64, MIDIPLAY, KLANG and more). They need a common system, so run64 grows as their by-product: building the apps shows what the system really needs ([NEEDS.md](NEEDS.md)).

## Programs

What each program is, its page, and its state; the plans are in the [roadmap](ROADMAP.md).

### Apps: opened from Minibench

| App | Opens | Version | Read |
| --- | --- | --- | --- |
| [**Sonido64**](https://github.com/lacanoid/sonido64/blob/main/README.md), the sound effect editor | `.SN64` tables | 0.43 | [SPEC.md](SPEC.md): the effects, the driver, the editor · [FILES.md](FILES.md): its files · [keys](https://github.com/lacanoid/sonido64/blob/main/README.md#keys) |
| [**txed64**](EDITOR.md), the text and BASIC editor | SEQ and USR files, BASIC programs, resource files (E) | 0.28 | [EDITOR.md](EDITOR.md) |
| [**CHECKLIST**](CHECKLIST.md), a checklist to tick off: the build's release list, `RELEASE.CHK` | `.CHK` lists (text), `.ANS` answers | 0.13 | [CHECKLIST.md](CHECKLIST.md) · runs an item's program and comes back (a shell); SEND to the Ultimate; `tools/checkread.py`, `make u64watch` read the results |

### Shells: where programs are started

| Shell | What | Version | Read |
| --- | --- | --- | --- |
| [**Minibench**](MINIBENCH.md) (mb64u, mb64, mb64m) | a file list: RETURN runs, or opens a document in the app that claims it (an app, `NAME.R64`, says in its resource lines); a long directory opens in the short list (apps, documents, folders; A: all); drives 8-11 and the Ultimate's files; on a U64 TURBO OFF, AUTO (a program marked turbo-OK runs at 48 MHz) or ON | 0.55 | [MINIBENCH.md](MINIBENCH.md) · [RUNNING.md](RUNNING.md): running a program and coming back |
| [**imon**](SHELL.md#imon) | a command line: `NAME ARGS`, `$ @ # X ?` | 0.11 | [SHELL.md](SHELL.md#imon) |
| **amon** | a bigger build of imon: defined commands (in `AMON.APP`, AmigaDOS's by default), TYPE, directory patterns; carries xdos64's REU part, and is kept in the REU from its first start | 0.10 | [COMMANDS.md](COMMANDS.md#a-bigger-shell-amon) |

### Commands: run from a shell's command line

| Command | Does | Version | Read |
| --- | --- | --- | --- |
| [`XDOS64 [REU:...]`](XDOS.md) | puts the core in place; with `REU:` sets the REU's partitions | 0.12 | [XDOS.md](XDOS.md) · [partitions](XDOS.md#partitions) |
| [`CLOCK`](SHELL.md#commands) | a clock, a stopwatch and a timer, as tabs; digital or analog (sprite circles sliding round the numbers); the Ultimate's time and date when there is one | 0.23 | [SHELL.md](SHELL.md#commands) |
| [`BOXES`](SHELL.md#commands) | a demo, as the Amiga's: filled boxes in random colours as fast as possible (about 650 a second), in a window or full screen; SPACE: a box a frame; then how many a second | 0.09 | [SHELL.md](SHELL.md#commands) |
| `UILAB` | a demo and a place to try GUI ideas: controls, bars, dialogs, menus (dragged, pop-up, select controls, three click rules), skins, transitions (TV on and off, slides by the REU's DMA, a duration slider), the screen dragged down as on the Amiga (an experiment: a bitmap of memory above it, the borders opened), with the keys and the mouse | 0.13 | (none: a demo) |
| [`PLANETS`](SHELL.md#commands) | a demo: the planets round the sun, the moon's phase and the earth's day and night, as they are now | 0.08 | [SHELL.md](SHELL.md#commands) |
| [`LISSAJOUS`](SHELL.md#commands) | a demo: seven balls along a Lissajous curve; its frequencies, phase, the balls' gap and speed set by keys or clicks | 0.04 | [SHELL.md](SHELL.md#commands) |
| [`BALLS`](SHELL.md#commands) | a demo: up to seven coloured balls bouncing in gravity and off each other; a click adds one; gravity, bounce and size set by keys or clicks; KICK shakes the screen; sounds (its own driver) | 0.07 | [SHELL.md](SHELL.md#commands) |
| [`PUZZLE`](SHELL.md#commands) | the 15 puzzle, as the classic Mac's, with five PETSCII pictures; click or CRSR keys; sounds | 0.03 | [SHELL.md](SHELL.md#commands) |
| [`KEYS`](SHELL.md#commands) | the keyboard on the screen, as the Mac's Key Caps: the keys lit as they are held, what each types with SHIFT, C= or CTRL; click a key to type it | 0.03 | [SHELL.md](SHELL.md#commands) |
| [`MIDIPLAY ["NAME"] [/Dn]`](MIDI.md) | plays a MIDI file (type 0 or 1) on the SID with the sounds of an instrument library (`GM.IN64`); the voices, the time and a piano keyboard on the screen; files up to about 44 KB, a second SID (6 voices) when there is one; layered ("fat") instruments, a note on 2-3 voices; chained instruments (a sound going on as another, D-50 style); files kept in the REU, so they load again at once | 0.17 | [MIDI.md](MIDI.md) · [SHELL.md](SHELL.md#commands) |
| [`KLANG ["NAME"]`](KLANG.md) | the instrument editor, a first sketch: an instrument library's instruments as a list, the chosen one's 16 bytes as fields to change; the C64's keys as a piano (chords: three notes at once, six on two SIDs), a piano keyboard on the screen; SAVE; `/Dn` from Minibench; a voice test for one or two SIDs; the list at the left, the main keys a two-octave piano; a layers page and a chains page (a tab bar, F6), marks for the sounds with layers and chains; in chars14_mac, light and dark | 0.14 | [KLANG.md](KLANG.md) · [SOUND.md](SOUND.md) |
| [`ISHOWSPEED`](ISHOWSPEED.md) | how fast is the disk? Times directories, opening, LOAD, SAVE, byte-by-byte reading and writing (PRG, SEQ, USR), `@0:`, the REU and a CPU copy on drive 8-11, in CPU cycles; the results to `SPEED.RES` (or SEND to the Ultimate) for `tools/speedread.py`; on the .d81 | 0.08 | [ISHOWSPEED.md](ISHOWSPEED.md) · [SPEED.md](SPEED.md) |
| [`INFO [/F] [/D] [IMAGE]`](SHELL.md#commands) | the machine: KERNAL, video, SIDs, REU and its partitions, Ultimate, xdos64, drives | 0.09 | [SHELL.md](SHELL.md#commands) |
| [`CHOOSE [DRIVE]`](SHELL.md#commands) | choose a file with the file chooser | 0.17 | [SHELL.md](SHELL.md#commands) · [GUI.md](GUI.md#choosing-a-file) |
| [`TXED64 "NAME",T`](EDITOR.md) | the editor, on a file | 0.28 | [EDITOR.md](EDITOR.md) |
| [`SONIDO64 "NAME",U`](SPEC.md) | Sonido64, on a table | 0.43 | [FILES.md](FILES.md) |
| [imon's own](SHELL.md#imon): `$` `@` `#N` `X` `?` | the directory, the drive's status or a command, the drive, back to BASIC, help | | [SHELL.md](SHELL.md#imon) |

### The core

| Part | What | Read |
| --- | --- | --- |
| [**xdos64**](XDOS.md) | the nucleus at $CF00 (the launcher, capabilities); under the KERNAL the Ultimate library and the sound driver; the REU functions kept in the REU | [XDOS.md](XDOS.md) |
| [the nucleus and launcher](XDOS.md#the-nucleus-cf00) | runs programs and brings the shell back (from the REU when it can) | [SHELL.md](SHELL.md#the-launcher) |
| [the sound driver](XDOS.md#the-sound-driver) | Sonido64's driver and the UI sounds, for every program | [XDOS.md](XDOS.md#the-sound-driver) |
| [the REU](XDOS.md#the-reu) | partitions, the EBR, named blocks | [XDOS.md](XDOS.md#the-reu) |
| [capabilities](SYS.md#capabilities) | what the machine has, as bits in the nucleus | [SYS.md](SYS.md#capabilities) |

![The parts: shells, the launcher, programs, the core](img/diagrams/overview.svg)

What each part is responsible for, layer by layer: the programs, the shells, what stays resident, the source every program is built with (`common/`) and the machine:

![The parts and what each is responsible for](img/diagrams/components.svg)

## Conventions for every program

So that someone who knows one program knows them all:

- [GUI.md](GUI.md): **user interface abstractions**: the screen, colours, fonts, controls, keys used everywhere, input devices, typing a name, choosing a file, selections and the clipboard.
- [SYS.md](SYS.md): **system abstractions**: ROM names, memory (the TPA, KEEP, the core, capabilities), starting and quitting, interrupts, files and drives, file types and names, the keyboard, versions and builds.
- [SHELL.md](SHELL.md): **shells**: the launcher they share, arguments, coming back from a program, commands.
- [FONT.md](FONT.md): the chars14_mac font: ink and paper, the interface pieces.
- [GLYPHS.md](GLYPHS.md): the interface symbols by function, compared across ASCII, PETSCII (graphics and text), chars14_mac, Apple's MouseText, the IBM PC's CP437 and the Atari ST's set, with a symbolic name for each and pictures of the characters.
- [SPEED.md](SPEED.md): what is fast on a C64 and what is slow, disks and drives especially: the fast ways to prefer and the slow ones to avoid in designs; known, believed, and still to measure.
- [SIZES.md](SIZES.md): the sizes of the programs, of Minibench's build options and of the modules (made by `make sizes`).

## Where to start

- **What is being worked on:** the [roadmap](ROADMAP.md): every project and idea, and how far each has got.
- **What is still open:** [UNSETTLED.md](UNSETTLED.md): every question not yet decided, in one list.
- **Commands** (designed): [COMMANDS.md](COMMANDS.md): the shell's internal and defined commands, command sets (AmigaDOS first), file specs and assigns (`SYS:INFO`).
- **Command sets compared**: [CMDSETS.md](CMDSETS.md): the commands of AmigaDOS, CP/M, RT-11, MS-DOS, Unix and VMS side by side, with what the C64's drive and imon have.
- **Resources** (planned): [RESOURCES.md](RESOURCES.md): lists of numbered text lines in memory and on disk, for commands, assigns, apps, icons, sprites and characters, all edited as text.
- **Implementation notes**: [INTERNALS.md](INTERNALS.md): details kept for reference (lines in memory, our own LNKPRG, the assigns table).
- **On the disk:** a short user's manual in text files, `MANUAL.TXT` and the others it lists (sources in `data/manual/`); open them from Minibench.
- **To use Sonido64:** the [project page](https://github.com/lacanoid/sonido64/blob/main/README.md) (download, keys), then [SPEC.md](SPEC.md) section 1 for what the fields mean.
- **To use the shells:** [MINIBENCH.md](MINIBENCH.md), then [SHELL.md](SHELL.md).
- **To write an app for run64:** [APPS.md](APPS.md), the way in: which example to start from, then the file's head, memory, the screen, the frame, input, files, sounds, quitting and testing, each pointing to the convention it follows ([GUI.md](GUI.md), [SYS.md](SYS.md), [SHELL.md](SHELL.md)).
- **The sound apps** (a sketch): [SOUND.md](SOUND.md): Sonido64, an instrument editor and the MIDI player, and the sound layer they share (notes, the SIDs, the engine, playing from the keyboard).
- **How sounds are made**: [SYNTHESIS.md](SYNTHESIS.md): the SID as a synthesizer, the frame, effects and instruments, an instrument's 16 bytes as a synth patch with recipes, voices and polyphony, pitch; with figures computed from the engine.
- **MIDIPLAY, a MIDI player**: [MIDI.md](MIDI.md): MIDI files (type 0 and 1) played on the SID with an instrument library (`GM.IN64`); later on up to 8 SIDs on an Ultimate 64; J. S. Bach's Prelude in C and inventions on the disk as examples.
- **KLANG, the instrument editor** (a first sketch): [KLANG.md](KLANG.md): browse a library's instruments, play them from the keyboard, change their bytes.
- **CHECKLIST, testing a build**: [CHECKLIST.md](CHECKLIST.md): `RELEASE.CHK` on the .d81, ticked off on the real machine, read back with `tools/checkread.py`.
- **ISHOWSPEED, measuring the disk**: [ISHOWSPEED.md](ISHOWSPEED.md): the figures of [SPEED.md](SPEED.md) measured on the real machines, read back with `tools/speedread.py`.
- **The feedback line** (development builds): [FEEDBACK.md](FEEDBACK.md): C= + B or the `@` in any app's corner, a line typed and the screen sent to the Ultimate or saved on the disk, read back with `tools/fbread.py`.
- **From the first run64:** [FROM-RUN64.md](FROM-RUN64.md): what [run64](https://github.com/lacanoid/run64) has (kmon, pip, the boot loader, batch files, vdc64 ...) and what to bring over (draft).
- **What apps still need from the system:** [NEEDS.md](NEEDS.md), learned from building Sonido64 and the programs after it (draft).
- **To work on the code:** [CLAUDE.md](https://github.com/lacanoid/sonido64/blob/main/CLAUDE.md) (the rules and the layout of the repository), then the file for the program.

## Lists

- [GLOSSARY.md](GLOSSARY.md): the words used for the system's parts, each with where it is explained.
- [C128.md](C128.md): **a plan for the C128**: what porting to C128 mode would take and give (80 columns, the second 64 KB bank, burst mode), and in which order.
- [FIGURES.md](FIGURES.md): every figure and table, numbered, with where it is (made by `make`).

## Pictures

Screenshots are in [img/](img/).
