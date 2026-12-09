# Sonido64

A sound effect editor for the Commodore 64. It edits tables of SID sound effects in the format of the JOUST64 sound driver (12 bytes per effect: voice, waveform, pitch, slide, length, envelope, pulse width, loop, chain), plays them on the real SID through that driver, and loads and saves them on disk.

- What it does: [docs/SPEC.md](docs/SPEC.md)
- Notes for Claude Code: [CLAUDE.md](CLAUDE.md)
- The JOUST64 effects, the first table to edit: [data/joust64_fx.s](data/joust64_fx.s)
- The web editor it is based on (open in a browser): [reference/web-editor/sound_editor.html](reference/web-editor/sound_editor.html)

## Building

Needs the cc65 suite (`ca65`, `ld65`) and VICE's `c1541`.

```
make          # build/sonido64.prg
make d64      # build/sonido64.d64
make run      # start in VICE (x64sc, PAL); make run-ntsc for NTSC
```

`make run` uses the newest `/Applications/vice-*/bin/x64sc`; set `X64=...` to pick another.

## Status

Step 1 of 5 (CLAUDE.md, "First steps"): the build and an empty program with a title line.

## Changelog

- 2026-12-09, V0.01: build set up (Makefile, ld65 config, BASIC stub `10 SYS 2061`); title line with the version, PAL/NTSC shown on the status line.
- 2026-12-09: repository created from the JOUST64 sound editor work.
