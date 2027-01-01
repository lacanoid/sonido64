# CLAUDE.md: working on run64

This repository began as Sonido64, a SID sound effect editor, and has grown into **run64**, a small system for the Commodore 64. It takes its name from an older project, **the first run64** (github.com/lacanoid/run64), and replaces it. A core (xdos64), shells (Bench, imon, CLI), commands (INFO, CHOOSE, PIP, ...), apps (KLING, the example program, MIDIPLAY, txed64, ...) and programming languages, sharing one interface, one set of system conventions and one disk. Start at `docs/README.md`: every program, its state and its documents.

## Aims

- **Why: sound apps first, the system as their by-product** (the user, 2026-12-11). The project's purpose is a collection of nice, interoperable, user-friendly sound apps for the C64 (KLING, MIDIPLAY, KLANG, and more to come). Doing that well needs a common "OS", so run64 is built along the way: building the apps shows what the system really needs. A system feature earns its place by what the apps need from it (`docs/NEEDS.md`); when in doubt, the apps come first.
- **It replaces the first run64.** imon and CLI are improved versions of the first run64's kmon64 (github.com/lacanoid/run64, `tools/kmon.s`): smaller, more robust, more correct. Good parts of the first run64 are brought over, as `docs/FROM-RUN64.md` lists. Programs written for the first run64's shells keep working with ours: the argument convention (`docs/SHELL.md`, Arguments), the commands kmon64 users know.
- **One system, not a set of programs.** Every program follows the same conventions: `docs/GUI.md` (the screen, keys, mouse, colours, sounds), `docs/SYS.md` (ROM names, capabilities; with `docs/MEMORY.md`, memory, and `docs/DEVICES.md`, files and drives, the keyboard), `docs/SHELL.md` (shells, running programs and coming back; `docs/CLI.md`, imon and CLI), `docs/XDOS.md` (the core). A new idea goes into these first, then into the programs.
- **Apps can be written from the docs.** `docs/APPS.md` is how to write an app for run64, KLING the worked example. What building an app teaches (a rule, a trap, a piece worth sharing) goes into the convention page that defines it and is summed up in APPS.md; what the system should give and does not yet goes into `docs/NEEDS.md`.
- **Small, because memory is shared.** The nucleus ($CF00), the library under the KERNAL and the exchange area ($CC00) are shared by every program and scarce. Growing them needs a reason; `make sizes` (`docs/SIZES.md`) shows where the bytes are.
- **Fast, by design.** Prefer the fast ways and avoid the slow ones (`docs/SPEED.md`: LOAD whole files rather than reading byte by byte, the REU for what is used again, ask the drive for less); add what is learnt or measured there.
- **The real machine first.** The user's machine: an Ultimate 64 on the latest firmware (3.15 or later, since 2026-12-18), JiffyDOS, drives 8 (a 1541), 9 (sd2iec) and 10 (the Ultimate's software IEC drive, with folders and partitions). Use what this firmware offers; firmware before 3.15 can no longer be tested, so keep its code only where it costs nothing (`XDOS64O`) and add none. Also: a plain C64 with a 1541, PAL and NTSC, an REU or none, later the C128 (`docs/C128.md`).

## Rules

- **ROM and system addresses by name only.** Programs include `common/sys.inc`, the subset of `common/rom.inc` they use; never a bare ROM or system address in the code. A new name goes into rom.inc first, then into sys.inc with the same name and value (`make` runs `tools/syscheck.py`). Names: as in pagetable.com's c64ref maps, else the 1994 C64 ROM map at zimmers.net, else our own, marked as such. Hardware registers (VIC, SID, CIA) are defined in the program that uses them.
- **KLING's sound driver keeps its behaviour** (`docs/SPEC.md`): the same 12-byte rows, same per-frame steps, NTSC pitch scaling, AD/SR zeroing after 12 idle frames, `snd_frame` 50 times a second. `apps/kling/sound.s` built without `SND_SMALL` must stay byte-identical in what it does. The system's own sounds (xdos64, `SND_SMALL`) are ours to change: a smaller driver, the abstract sounds of `docs/GUI.md`.
- **Disk**: use the drive the program was loaded from (`$BA`, 8 if lower). Read the error channel after every command, and after a failed load (so the drive LED stops flashing).
- **Mouse**: a 1351 in port 1, proportional mode (the SID's POT registers); it must not break a joystick in port 1 when no mouse is there. In every program that has a pointer.
- **Text**: the chars14_mac font (`data/fonts`, `docs/FONT.md`): black ink, a paper colour per cell; ASCII strings in the source become font codes with `fcode` (`common/font.inc`); colours by name from `common/theme.inc` (light and dark).

## Building and testing

- ca65/ld65 (cc65), VICE's `c1541`, Python 3. `make` alone lists the targets; `make all` builds every program and the main disks: `build/sonido64.d81` (1581, the system and its apps), `build/plain.d64` (a stock C64 with a 1541, small builds) and `build/c128.d81` (C128 mode, boots CLI128); Bench boots from the first two, on a C128 too. The others have a target each: `make languages` (`lang1.d81`, `lang2.d81`), `cli`, `lessons`, `midi`, `diag`, and `make cart` the cartridges (KICK64, KICK128). `make config` sets the options. What goes on each disk is its manifest, `disks/NAME.disk` (docs/BUILD.md): add a file there, not in the Makefile. `make prebuilt` the ready KLING; `make sizes`, `make docindex` keep `docs/SIZES.md` and `docs/FIGURES.md` current.
- Programs load at $0801 with a BASIC `SYS` line (the linker config per program in `cmds/NAME.cfg` when it needs its own). Keep the driver's `CODE2` segment in RAM (it modifies itself).
- **A program in a project of its own** begins with `docs/NEW-PROGRAM.md` and `starter/`; the diagnostics disk (`disks/diag.disk`, `make diag`) has the TO TEST lists and what is not for users.
- **VICE** (`x64sc`, PAL and NTSC): `tools/vicetest.py` drives it through the binary monitor (keys, memory, the screen, PNGs, a fake mouse). **Read `docs/VICE.md` first**: other agents run it at the same time, and what looks like a crash is mostly theirs.
- **The user's hardware**: the user deploys and tests on it themselves. `make u64` (tools/u64run.py; the address, `U64_HOST`, from `make config`) copies the disks by FTP to the Ultimate's folder (`U64_DIR`, /SD/RUN64) as run64-main.d81, run64-main.d64, run64-midi.d81 ... (tools/u64name.py), without touching the C64 (`make release`: git pull, clean, make, u64, u64watch); the user mounts and runs it from the Ultimate's menu. The user gives the host; never scan the network.

## Read first, by what you do

Agents: read the row's pages before you start, not when something goes wrong.

| You | Read |
| --- | --- |
| run or debug in VICE | `docs/VICE.md` |
| send to the user's Ultimate 64, or write for it | `docs/U64.md` |
| change a screen, keys, mouse, texts | `docs/GUI.md`: Keys used everywhere, C= + key, the status line |
| write a program | `docs/APPS.md`; in a project of its own `docs/NEW-PROGRAM.md` |
| use memory, zero page, the REU | `docs/MEMORY.md`, `docs/XDOS.md` |
| call the ROM, test the machine, set a program's letters | `docs/SYS.md` |
| open files, talk to drives, read the keyboard | `docs/DEVICES.md`, `docs/FILEAPI.md`, `docs/SPEED.md` |
| start programs, take arguments, come back | `docs/SHELL.md` |

What you learn goes into the page it belongs to.

## How the user works

- The user names features and checks every build on the real machine or in VICE. Each build: the disk (.d81 and .d64) and the programs that changed, sent as files; the version on screen goes up in every program that changed (its `version.inc` or `VERSION`), with the version table in `docs/README.md` kept to match.
- "Should" is a requirement; "could" is a suggestion, to do or to weigh against its cost.
- Ask before big changes of direction; small choices, make and mention.
- A changelog entry for each change in `docs/CHANGELOG.md`, under its release and its component there (`### Languages`), newest first for its program; the README's last three releases are written from it (`make docindex`). It holds the last three releases; at a new one the oldest moves to `docs/CHANGELOG-OLD.md`.
- **The release number** lives in the file `RELEASE` (0.86): bumped by hand for each release pushed to the user for testing; it names the files sent to the Ultimate (`RELEASE-0.86-001.CHK`) and heads the TO TEST list (`@RELEASE@` in `data/examples/totest.chk.txt`).
- Commit and push only when the user says so, each time.

## Repository

```
docs/                     the documentation; docs/README.md is its home page
apps/                     programs with a folder of their own:
  apps/kling/             KLING, the sound effect editor (docs/SPEC.md, docs/FILES.md)
  apps/txed64/            txed64, the text and BASIC editor (docs/EDITOR.md)
  apps/vi128/             VI128, vi for C128 mode
  apps/vdc64/             VDC64, 80 columns in C64 mode on a C128 (apps/vdc64/README.md)
mb/                       Bench (UBENCH, once Minibench), the shell with a file list (docs/MINIBENCH.md, docs/RUNNING.md)
imon/                     imon, the command-line shell, and CLI built from it (docs/CLI.md, docs/COMMANDS.md)
xdos/                     xdos64, the core: the nucleus at $CF00, the library under the KERNAL, the REU (docs/XDOS.md)
cmds/                     commands and apps: INFO, CHOOSE, PIP, PREFS, READ, INSTALLER, LANGUAGES, RUN64 (the boot program); sound: MIDIPLAY, KLANG, ORGEL, HARMONIX, DRUM; demos: BOXES, UILAB, PLANETS, LISSAJOUS, BALLS, PUZZLE
languages/                the programming languages, FORTRAN to MASM64 (docs/languages/README.md, languages/README.md)
clay/                     programs in CLAY64, our own language for writing the system (docs/languages/CLAY64.md)
lessons/                  the music lessons, stacks for CARDS (docs/LESSONS.md)
cart/                     KICK64 and KICK128, the cartridges (docs/CARTRIDGE.md)
c128/                     C128 mode (docs/C128.md)
starter/                  a small program to begin with (docs/NEW-PROGRAM.md)
disks/                    what goes on each disk (docs/BUILD.md)
prebuilt/                 the ready KLING (`make prebuilt`)
common/                   shared: sys.inc and rom.inc, theme, font, ports, the launcher, ultapi.inc
data/                     tables (sounds), fonts, help, examples
boot/                     the C128 boot block, from its source (boot/README.md)
tools/                    build and test tools (Python)
reference/web-editor/     the web sound editor KLING grew out of
```
