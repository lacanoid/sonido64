# Sonido64: specification

<img src="img/screens/sonido64.png" alt="Sonido64 0.47: the effects list, the fields, the voices and the buttons" width="640">
<img src="img/screens/sonido64_ideas.png" alt="Sonido64 0.47: the ideas page, SHORT" width="640">

Sonido64 is a sound effect editor that runs on the Commodore 64. It edits a table of SID sound effects in the format of its sound driver, plays them on the real SID through that same driver, and loads and saves the table on disk.

It grew out of a web-based editor (`reference/web-editor/`). That editor plays effects through a software model of the SID; Sonido64 plays them on the chip itself, so what you hear is exactly what a game using the driver will play.

The design rests on three facts:

- An effect is data only: one row of 12 bytes. No code per sound.
- The driver runs once per frame, 50 times a second, from the raster IRQ.
- Up to three effects play at once, one per SID voice. An effect names its voice; a new effect on a busy voice replaces the one playing there.

## 1. The effect format: 12 bytes per row

Effect *n* starts at byte *n* × 12 of the table. A table of more than 21 effects is longer than 256 bytes, so a row's address must be computed in 16 bits.

| Byte | Name | Range | Meaning |
| --- | --- | --- | --- |
| 0 | voice | 0-2, or -1 | SID voice that plays it (registers at $D400 + voice × 7); -1 ($FF) is any voice (Sonido64 V0.12, below). Positive numbers stay free for more voices (several SIDs). |
| 1 | waveform | $10 / $20 / $40 / $80 | SID control register without the gate bit: triangle $10, saw $20, pulse $40, noise $80 (combinations allowed, rarely useful) |
| 2-3 | start pitch | $0000-$FFFF, low byte first | SID frequency value; Hz = value × 985248 / 16777216 on PAL |
| 4-5 | slide | signed 16 bits, low byte first | added to the pitch every frame ($FFxx falls, $00xx rises) |
| 6 | length | 1-255 frames | how long the gate stays on (20 ms per frame) |
| 7 | AD | $00-$FF | SID attack/decay register |
| 8 | SR | $00-$FF | SID sustain/release register |
| 9 | pulse width | $00-$0F | high nibble of the 12-bit pulse width (written to register 3; register 2 is 0). Used only with pulse |
| 10 | loop | bits 0-6: period in frames (0 = no loop); bit 7: re-gate | every *period* frames the pitch jumps back to the start pitch; with bit 7 the gate is also switched off and on, so the envelope restarts |
| 11 | next | 0-254, or $FF | the effect that starts when this one ends (a chain); $FF = none |

Example, POP (effect 22 of the built-in table):

```
.byte 2, $80, $00, $18, $00, $FD,   4, $00, $F2, $00, $00, $FF
```

Voice 3, noise, start pitch $1800, slide -$0300 per frame, 4 frames, attack 0 decay 0, sustain 15 release 2, no loop, no chain.

![The 12 bytes of an effect](img/diagrams/spec_row.svg)


## 2. The sound driver

The driver is in `src/sound.s` (routines `sound_init`, `sfx_play`, `sfx_stop`, `sfx_load`, `snd_frame`, `sid_pitch`, and the table `fx_tab`). Sonido64 plays effects with this driver, and its behaviour stays as it is, so an effect sounds the same in the editor and in a game that uses the driver.

**Per-voice state** (3 bytes each, one per voice): effect id, waveform, current pitch (16 bits), start pitch (for the loop), slide (16 bits), frames left, AD, SR, pulse width, loop byte, loop counter, next effect, start flag, idle counter.

**Starting an effect** (`sfx_play`, A = effect number, from the main program; it disables interrupts while it works): the 12-byte row is copied into the state of the voice named in byte 0. The loop counter is set to the loop period and the start flag is set. Nothing is written to the SID yet.

**Sonido64 V0.12 extensions** (the built-in table sounds the same with and without them):

- **Any voice:** a negative voice byte (-1, $FF) takes the third voice if it is free (its length is 0), else the second, else the first; with all three busy, the third.
- **Ideas (V0.17):** `sfx_idea` plays a row of the ideas table (`idea_tab`) as `sfx_play` plays one of the effects table. Each voice keeps which table its effect came from (`sv_tab`), and its next effect is read from the same table, so ideas chain among ideas. `sfx_play` always uses the effects table: effects sound as before.
- **Chains to another voice start at once:** when an effect starts and its next effect is on another voice (or on any voice), that one starts too, in the same frame, and the first does not chain again at its end. A next effect on the same voice waits for the end, as before. At most three effects start together; a chain that comes back round keeps its link and goes on at the end.

**Every frame** (`snd_frame`), for each voice:

1. **Start flag set:** clear it; write the waveform without the gate (so the envelope restarts), then AD, SR, pitch, pulse width ($00 low, byte 9 high), then the waveform with the gate bit. Nothing more for this voice this frame.
2. **Length is 0 (idle):** count the idle counter down; when it reaches 0, write 0 to AD and SR.
3. **Length counts down to 0 now:** write the waveform without the gate, so the release starts; set the idle counter to 12 frames. If byte 11 names a next effect, load it (it starts on the next frame).
4. **Otherwise (playing):** add the slide to the pitch and write it. If a loop is set, count the loop counter down; at 0, reload it, set the pitch back to the start pitch, and if bit 7 is set, switch the gate off and on (the envelope restarts).

![A voice, frame by frame](img/diagrams/spec_frame.svg)


**Stopping** (`sfx_stop`, A = voice): sets the voice's length to 1 and its next effect to none, so it releases on the next frame.

**Why AD/SR are zeroed after 12 idle frames:** the SID's envelope counter keeps running at the last release rate. A new gate-on can then wait up to about 33 ms before the attack starts (the known ADSR delay). With AD = SR = 0 the counter runs at the fastest rate, so the next effect starts at once.

**NTSC:** the C64's clock is faster on NTSC, so the driver scales every pitch it writes by about 0.961 (pitch − pitch/32 − pitch/128) to keep the same notes (variable `ntsc` = 1). The raster IRQ runs 60 times a second there, and it skips every sixth call to the driver, so the driver runs 50 times a second on both systems and every effect lasts the same time. The editor shows which system it runs on.

**Size:** about 300 bytes of code, plus 14 bytes of state per voice.

**What the driver needs from the program around it** (`src/sound_env.inc`):

- `SID = $D400`, `SIGVOL = $D418`.
- `ntsc`: 1 byte, 1 on an NTSC machine.
- Per-voice arrays, 3 bytes each: `sv_start sv_id sv_wave sv_flo sv_fhi sv_slo sv_shi sv_dur sv_ad sv_sr sv_pw sv_loop sv_lcnt sv_next sv_idle`.
- Scratch bytes: `tmp_sid`, `tmp_sv`, `sp_lo`, `sp_hi`, `sp_h2`.
- Zero page `sfx_x = $1E`, `sfx_y = $1F` (defined in sound.s).
- Segments `CODE`, `CODE2` and `RODATA`. `sfx_load` in `CODE2` changes its own address operand, so it must be in RAM.

For Sonido64 the table is not fixed: `fx_tab` is the table being edited, and it can grow (see 4). The driver reads it through a 16-bit address, so a table of up to 255 effects works.

## 3. The built-in table

`data/tables/game.s` holds 23 effects for a game, with their names (`GAME.SN64` on the disk). It is the first table Sonido64 loads, and the reference for testing the driver: a change to the driver must leave these sounding the same. Effects 9-11 (a death chain) and 12 (HUM) are older versions, kept as examples.

## 4. What the editor does

### Screen (40 × 25 text)

- Left: the effect list, about 16 rows, scrolling: number, 8-character name, a mark for changed effects.
- Right: the fields of the chosen effect, one per line, each as hex plus a readable value:
  - Voice (1-3, or any).
  - Waveform: four switches (triangle, saw, pulse, noise).
  - Start pitch: hex, shown in Hz.
  - Slide per frame: signed hex, shown in Hz per frame.
  - Length: 1-255 frames, shown in ms.
  - Pulse width: 0-15, shown in % (only matters with pulse).
  - Attack, decay, sustain, release: 0-15 each, shown as times in ms (sustain as a level).
  - Loop period 0-127 frames, and the re-gate switch.
  - Next effect: none, or any effect by name.
- Bottom: the 12 raw bytes of the row, a help line and a status line (PAL/NTSC, free memory, the disk drive).
- Optional: a simple live display while an effect plays (the envelope level of voice 3 from $D41C, or bars driven by the driver's state).
  As built: the scope of voice 3 (`src/scope.inc`, OSC3 scaled by ENV3); its trace drawn by `common/scopedraw.inc`, shared with KLANG's scopes (2026-12-13; Sonido64 byte-identical).

### Available sounds

The effect list is the collection of sounds being worked on. It starts as the built-in table (or the one loaded), and grows when an idea is added to it (below). Each effect has a number (its row), a name and its 12 bytes.

### Playing

- Play an effect, and play the original (the loaded version of the same effect): COMPARE, as on synthesizers.
- Every change plays the effect at once, so you hear what each step did.
- Follow the chain: on, the next effects play too; off, only this one.
- Stop all voices.

### Trying variations

- Revert one effect to the loaded version.
- Random variation: small random changes to pitch, slide, length and release.
- A/B slots: four per effect (A-D). Store keeps the current settings; play a slot; recall brings it back.
- Ideas: ready-made short sounds (soft pop, click, thump, bubble, cork, crackle), each can be played or used (copied into the current effect).
- More ideas: makes ten new random ideas of a chosen kind: short (pops, clicks), tones (blips, zaps), noise (thumps, crashes), or near the current settings.
- Each idea can be **deleted** (removed at once) or **added** to the available sounds as a new effect at the end of the list. An added effect gets the idea's name in capitals (8 characters, made unique), no chain, and is opened for editing.

### Keys and joystick

- Cursor keys: up/down choose the field, left/right change its value (with SHIFT, or a second key, for big steps).
- Hex entry for pitch and slide.
- SPACE or fire: play; RETURN: play with the chain; a key to stop all voices.
- Keys to store and recall A/B slots, revert one effect, and copy an effect to another number.
- Joystick in port 2: up/down field, left/right value, fire play.

### Mouse (in the first version)

A 1351 mouse in port 1, in proportional mode: the SID's POT registers ($D419 X, $D41A Y) give the position, read once a frame; the buttons come in on port 1's joystick lines (left button = fire, right button = up).

- A pointer as a hardware sprite, kept inside the screen.
- Click an effect in the list to choose it; arrows at the list's top and bottom scroll it.
- Click a field to choose it, then drag left/right with the button held to change its value: small steps near the start of the drag, bigger the further you move.
- Click a waveform name to switch it on or off.
- Clickable buttons on screen: Play, Stop, Compare, Chain, store/recall slot A-D, Vary, Load, Save, Ideas.
- Left button plays (on the effect or the Play button). The right button opens a pop-up menu at the pointer (V0.49, `src/menu.inc` with `common/popup.inc`; before: it stopped all voices): on an effect (chosen, not played) PLAY, COMPARE, COPY, PASTE, COPY TO..., RENAME..., REVERT, VARY, IDEAS; on an idea PLAY, USE, ADD, DELETE, MORE, KIND, CLEAR, EFFECTS; on a field (chosen) DEFAULT, AS LOADED, RANDOM, COPY, PASTE; elsewhere LOAD..., SAVE..., EXPORT..., IDEAS, CHAIN, STOP, QUIT. COPY keeps the effect's 12 bytes; PASTE on the list puts all of them into the chosen effect, on a field only that field. DEFAULT is a plain beep (any voice, triangle, $1C00, 25 frames, sustain 15 release 4, pulse 8); RANDOM any value the field allows (a slide within $200, not the next). SHIFT+RETURN opens the chosen effect's menu under it. REVERT, COPY (to a number), EXPORT and RENAME left the button rows for it; their keys are as before.
- Keyboard and joystick keep working beside the mouse. The editor starts without a mouse and notices one when it moves.

### Files

- Load and save the table as a small USR file (PRG until V0.22): the rows (12 bytes each) and the names (8 characters each), on the drive the editor was loaded from (`$BA`).
- Export the table as a SEQ text file of `.byte` lines, one per effect with its name as a comment, ready for an assembler source (the format of `data/tables/*.s`).
- Read the drive status (channel 15) after every disk command, and show errors. When a save replaces a file, scratch first, check the status, and stop on an error (a write-protected disk answers there).

### Nice to have

- A "play in context" key that plays two effects together (say STEP1 and FLAP), to hear how they share the three voices. (Sonido64 V0.12: a chain to an effect on another voice starts both at once, which does this.)

## 5. Size

The driver is about 300 bytes, a table of 23 effects 276 bytes plus 184 bytes of names, and the editor probably 4-8 KB. It fits easily as a single PRG. (V0.49: the editor is 23 KB and its memory full to $BFFF; what only the start needs, the built-in table with it, is the segment INIT, whose bytes then are the first part of `filebuf`.)

## 6. The web editor, for reference

`reference/web-editor/sound_editor.html` opens in any browser with the built-in table. It shows the intended behaviour of every feature above: the field ranges and the values shown beside them, the ideas generator (its rules are in the function `newIdea`), Add and Delete on ideas, and the export formats. Its SID model (oscillators, noise generator, envelope rates) is not needed on the C64.
