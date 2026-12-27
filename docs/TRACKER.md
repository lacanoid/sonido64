# The tracker: a plan

**State: design, 2026-12-27; nothing built.** DRUM ([DRUM.md](DRUM.md)) settled half of it: patterns, a song as a chain of them, meters, recording on a grid. The tracker adds pitch and instruments.

## What it is

Rows down, voices across: each cell a note, an instrument, an effect. Patterns of up to 64 rows are chained into a song; each is kept once, so a song is a few KB where a MIDI file is 30.

```
     1 BASS        2 LEAD        3 DRUMS
00   C-2 01 ---    E-4 05 ---    KICK
01   ... .. ---    G-4 .. S02    ---
02   C-3 .. ---    ... .. ---    HAT
03   ... .. ---    C-5 .. V08    ---
```

## What is there already

| Piece | From |
| --- | --- |
| instruments, every SID, voices shared | `common/instr.inc` (KLANG, MIDIPLAY, ORGEL) |
| the drums, kits, 48 patterns | `cmds/drumsnd.inc`, `tools/drum_tab.py` (DRUM) |
| notes from the C64's keys, the piano picture | ORGEL |
| meters, tempo, swing, the nearest step | DRUM |
| files, names, the chooser | `common/dfile.inc`, `chooser.inc` |

The two engines run at different rates (instruments 50, drums 200 a second) and each thinks it owns every voice. **Step 1 is to make them share**: the drums' tick calls the instruments every fourth time, and a table says whose a voice is.

## Proposed

- **Tracks, not voices**: up to 8 tracks, of notes or of drums; a drum track is a DRUM pattern, so DRUM's songs open here. A single SID plays three notes at once; more SIDs, more tracks.
- **A cell in 3 bytes** (note, instrument, effect), packed when saved: empty rows cost a bit.
- **Few effects first**: slide, vibrato, volume, arpeggio, cut, delay.
- **Song**: up to 64 places, a pattern and a transpose each.
- **File**: `.TRK64`. Exports later: `.MID`, `.MML`.
- **Memory**: about 16 KB of patterns without an REU; more with one.

## Steps

| | |
| --- | --- |
| 1 | one engine: instruments and drums together; a player that plays a song made by a tool |
| 2 | the editor: grid, entry, playing, files |
| 3 | instruments chosen and changed (KLANG's), effects |
| 4 | DRUM's songs in, MIDI in, `.MID` out |

## For the user to decide

1. The name: TRACK64 (proposed), or another.
2. Three tracks wide on a 40-column screen with everything shown (proposed), or more, with only the notes.
3. Whether step 1 also moves KLANG and ORGEL onto the shared engine, or leaves them.
