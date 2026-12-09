# Sonido64

A sound effect editor for the Commodore 64. It edits tables of SID sound effects in the format of the JOUST64 sound driver (12 bytes per effect: voice, waveform, pitch, slide, length, envelope, pulse width, loop, chain), plays them on the real SID through that driver, and loads and saves them on disk.

- What it does: [docs/SPEC.md](docs/SPEC.md)
- Notes for Claude Code: [CLAUDE.md](CLAUDE.md)
- The JOUST64 effects, the first table to edit: [data/joust64_fx.s](data/joust64_fx.s)
- The web editor it is based on (open in a browser): [reference/web-editor/sound_editor.html](reference/web-editor/sound_editor.html)

## Download

A ready program is in [prebuilt/sonido64.prg](prebuilt/sonido64.prg) (the latest version; `LOAD"SONIDO64.PRG",8` and `RUN`, or drag it into VICE).

## Building

Needs the cc65 suite (`ca65`, `ld65`), VICE's `c1541` and Python 3 (`tools/fxtable.py` turns `data/joust64_fx.s` into the built-in table with its names).

```
make          # build/sonido64.prg
make d64      # build/sonido64.d64
make prebuilt # copy the PRG to prebuilt/
make run      # start in VICE (x64sc, PAL); make run-ntsc for NTSC
```

`make run` uses the newest `/Applications/vice-*/bin/x64sc`; set `X64=...` to pick another.

`tools/vicetest.py` drives the program in VICE through the binary monitor (type keys, read and write memory, read the screen), for tests. VICE's monitor cannot move a joystick, so a test replaces `joy_read` with `LDA $02A7 / RTS` and writes the lines to press into $02A7.

## Status

Step 3 of 5 (CLAUDE.md, "First steps"): the editor screen, keyboard editing and the joystick. The mouse comes next.

### Keys

| Key | What it does |
| --- | --- |
| CRSR up/down | choose the field |
| CRSR left/right | change the value a small step (every change plays the effect) |
| `+` / `-` | change it a big step |
| `0`-`9`, `A`-`F` | on pitch or slide: type a hex value; `-` sets the sign of a slide, DEL takes a digit back, RETURN sets it, any other key cancels |
| `1`-`4` | on the waveform: switch triangle, saw, pulse, noise on or off |
| F1 / F3 | previous / next effect (F2 / F4: 17 back / on) |
| SPACE | play (with or without the chain, as set with N) |
| RETURN | play with the chain |
| N | chain on/off |
| O | play the loaded version of the effect |
| R | revert the effect to the loaded version |
| RUN/STOP | stop all voices |

Joystick in port 2: up/down choose the field, left/right change the value, fire plays. With fire held, up/down choose the effect. A held direction repeats.

## Changelog

- 2026-12-09, V0.04: joystick in port 2 (field, value, fire plays; fire + up/down chooses the effect).
- 2026-12-09, V0.03: the editor screen (effect list with edited marks, the 13 fields with readable values, the playing voices, the raw bytes, keys, status) and keyboard editing: steps, hex entry for pitch and slide, waveform switches, chain on/off, play original, revert. The driver's `sfx_load` now computes the row address in 16 bits: the JOUST64 version is right only for effects 0-85 (enough for the game's 23); the result is the same for those.
- 2026-12-09, V0.02: the JOUST64 driver (`src/sound.s`, copied unchanged in behaviour; its outside needs in `src/sound_env.*`) driven by a raster IRQ, 50 times a second on PAL and NTSC; the JOUST64 table built from `data/joust64_fx.s`; keys play effects 0-22.
- 2026-12-09, V0.01: build set up (Makefile, ld65 config, BASIC stub `10 SYS 2061`); title line with the version, PAL/NTSC shown on the status line.
- 2026-12-09: repository created from the JOUST64 sound editor work.
