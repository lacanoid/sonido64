# Sonido64

A sound effect editor for the Commodore 64. It edits tables of SID sound effects in the format of the JOUST64 sound driver (12 bytes per effect: voice, waveform, pitch, slide, length, envelope, pulse width, loop, chain), plays them on the real SID through that driver, and loads and saves them on disk.

- What it does: [docs/SPEC.md](docs/SPEC.md)
- Notes for Claude Code: [CLAUDE.md](CLAUDE.md)
- The JOUST64 effects, the first table to edit: [data/joust64_fx.s](data/joust64_fx.s)
- The web editor it is based on (open in a browser): [reference/web-editor/sound_editor.html](reference/web-editor/sound_editor.html)

## Status

Not started: specification and reference material only.

## Changelog

- 2026-12-09: repository created from the JOUST64 sound editor work.
