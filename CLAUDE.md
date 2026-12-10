# CLAUDE.md: working on Sonido64

Sonido64 is a SID sound effect editor that runs on the Commodore 64. Read `docs/SPEC.md` first: it holds the effect format, the driver's behaviour and every feature the editor needs.

## The one rule

Effects must sound exactly as they do in a game that uses the JOUST64 driver. So:

- Use the driver from `reference/joust64/sound.s` without changing what it does: same 12-byte rows, same per-frame steps, same NTSC pitch scaling, same AD/SR zeroing after 12 idle frames.
- Copy it into `src/` and give it what it needs from outside (listed in SPEC.md, section 2) in a separate file, rather than editing its logic. Changes for the editor (a table address that can be set, more effects) are fine when they keep the behaviour.
- Call `snd_frame` 50 times a second: from the raster IRQ every frame on PAL, and on NTSC (60 Hz) skip every sixth call, as JOUST64 does.

## Repository

```
docs/SPEC.md              what to build
data/joust64_fx.s         the first table: 23 JOUST64 effects with names
reference/joust64/        the driver as it is in JOUST64 (do not edit; copy)
reference/web-editor/     the web version: open sound_editor.html in a browser
src/                      Sonido64, the C64 program
common/                   shared: theme.inc (colours), font, text, ports, the shells' launcher, sys.inc and rom.inc
mb/                       Minibench (mb64), the shell (docs/MINIBENCH.md, docs/RUNNING.md)
imon/                     imon, a small command-line shell for testing, and amon built from it (AMON; docs/SHELL.md)
cmds/                     small commands for the shells: CHOOSE, the file chooser example; INFO, the system report; CLOCK
xdos/                     xdos64, the core for a start: the nucleus at $CF00 (docs/XDOS.md)
txed/                     txed64, the text and BASIC editor (docs/EDITOR.md)
```

Conventions for every program: `docs/GUI.md` (user interface abstractions), `docs/SYS.md` (system abstractions) and `docs/SHELL.md` (shells, running programs). The text editor, txed64: `docs/EDITOR.md`.

## Tools and conventions (proposed; confirm with the user)

- Assembler: ca65/ld65 (cc65 suite); the driver is written for it. One `Makefile`: `make` builds every program and the one disk, as `build/sonido64.d81` (the default) and `build/sonido64.d64` (Minibench boots from it, on a C128 too; everything else is on it too); `make prebuilt` the ready program. Docs start at `docs/README.md`.
- Test in VICE (`x64sc`), PAL and NTSC. The user also tests on real hardware: `U64_HOST=… make u64` (tools/u64run.py) runs the .d81 on their Ultimate 64 (and copies it by FTP to its /SD, to stay).
- The program loads at $0801 with a BASIC `SYS` line. Keep the driver's `CODE2` segment in RAM (it modifies itself).
- ROM addresses: programs include `common/sys.inc`, the subset of `common/rom.inc` they use (the documented KERNAL jump table and vectors whole; of the undocumented routines and the system variables only those used); never a bare ROM or system address in the code. `rom.inc` is the reference where names are settled first: a new one goes into rom.inc, then is copied into sys.inc with the same name and value (`make` runs tools/syscheck.py, which checks this and warns about unused entries in sys.inc). Names in rom.inc: as in pagetable.com's c64ref maps (c64mem, c64disasm, kernal), else as in the 1994 C64 ROM map at zimmers.net (maps/C64rom.txt, C64rom.lib), else our own name marked as such (rom.inc's header).
- Text: the chars14_mac font (`data/fonts`, see `docs/FONT.md`): black ink, a paper colour per cell; ASCII strings in the source become font codes with `fcode` (`common/font.inc`; colours in `common/theme.inc`).
- Disk: use the drive the program was loaded from (`$BA`, 8 if lower). Read the error channel after every command; after a failed load too, so the drive LED stops flashing.
- Mouse: 1351 in port 1, proportional mode (SID POT registers); it must not break joystick use in port 1 when no mouse is there.

## How the user works

- The user names features and checks every build on a real C64 or an emulator. Give a built PRG and D64 each time, with a version number shown on screen that goes up with every build.
- Ask before big changes of direction; small choices, make and mention.
- Keep a short changelog in README.md.

## First steps

1. Set up the build (Makefile, linker config, BASIC stub) and an empty program that shows a title line.
2. Bring in the driver and the JOUST64 table; a key plays effect 0-22 so the sound can be compared with the game.
3. The screen layout and keyboard editing (SPEC.md, section 4), then joystick, then mouse.
4. Load/save and the SEQ export.
5. Variations: revert, random variation, A/B slots, ideas with Add and Delete.
