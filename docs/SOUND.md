# The sound apps and what they share

**A first sketch (2026-12-11), for discussion.** Sonido64 is the first of a family of sound apps. Beside it: an **instrument editor**, for the sounds that notes are played with, and the **MIDI player** ([MIDI.md](MIDI.md)). Around them, companion apps that are not about sound: txed64 for the exported sources, Minibench to open the files, KEYS's keyboard. They share a sound layer and the system's app layer ([APPS.md](APPS.md), [NEEDS.md](NEEDS.md)), which are being built and tested here, in the sound apps, before the system goes on as a project of its own.

## The family

| App | Makes or plays | A sound is | Played by |
| --- | --- | --- | --- |
| **Sonido64** | sound effects for games and the interface (`.SN64`) | an effect: a fixed length, a pitch slide, a chain | a call from a game (`sfx_play`) |
| **the instrument editor** (a name to find) | instruments (a new file type) | an instrument: no pitch of its own, held as long as the note | notes: from the keyboard, a MIDI file, a tune |
| **the MIDI player** | plays `.MID` files | – | the file's notes, on the instruments |
| later: a tracker or a tune editor | tunes | – | – |

## An effect and an instrument

| | Effect (Sonido64) | Instrument |
| --- | --- | --- |
| pitch | its own start pitch and slide | the note's; a transpose and a detune |
| length | its own (1-255 frames) | the note's: the gate is on from note on to note off, then the release |
| voice | its own (0-2, or any) | given by whoever plays it (voice allocation) |
| movement | a slide, a loop that re-sweeps | a wave table (arpeggios, drums), vibrato with a delay, a pulse width sweep, a filter sweep, a glide |
| SID features | waveform, envelope, pulse width | the same, and the filter, sync and ring modulation, hard restart |
| size | 12 bytes | about 16 bytes (below) |

They are different enough to be two formats, and alike enough to share an editor's screen: a list on the left, fields on the right, the scope ([SPEC.md](SPEC.md#4-what-the-editor-does)).

## How other SID players do it

Looked at on 2026-12-11 (sources below): GoatTracker 2, SID-Wizard, Rob Hubbard's driver (Monty on the Run), JCH's NewPlayer and DMC, CheeseCutter, and Cynthcart, a MIDI synth on the SID.

| Player | Instrument | Changes over time | Hard restart |
| --- | --- | --- | --- |
| GoatTracker 2 | 9 bytes: AD, SR, pointers into a wave, a pulse and a filter table, vibrato, its delay, a hard restart timer, the first frame's waveform | step tables, 2-byte rows: set or move for N frames, `$FF` jumps; arpeggios in the wave table | gate off and ADSR `$0F00` a few frames before the next note; the first frame `$09` (test bit and gate) |
| SID-Wizard | a 16-byte head with its three tables attached | the same kind of tables, 3-byte rows; chords | each instrument its own hard restart ADSR, timer and first waveform |
| Rob Hubbard | 8 bytes: pulse width, waveform, AD, SR, vibrato depth, pulse speed, effect bits (drum, skydive, octave arpeggio) | in the code: the pulse width bounces between two limits; vibrato skipped on short notes | none: gate off and the ADSR zeroed at the note's end (as Sonido64's driver does after 12 idle frames) |
| JCH NewPlayer, DMC | 8 bytes, pointers into tables | tables (DMC's made by "macros") | a player switch; gate off 2 frames before |
| CheeseCutter | 8 bytes, pointers, chord and command tables | tables | four modes |
| Cynthcart (MIDI) | – | – | – |

**What they agree on**: small instruments (8-16 bytes); what changes in a sound written as step tables that loop and end, rather than fixed fields (only Hubbard's one-game driver has fixed effects); the wave table carries the arpeggios and the drums (a noise frame, then a pulse); **hard restart** as standard: 2 frames before a note the gate goes off and the ADSR is set to `$0F00`, so the envelope starts cleanly; vibrato with a delay; glides as a 16-bit add a frame; once a frame, faster ("multispeed") as an option; the filter belongs to the SID, so one instrument has it at a time. The players are 0.4-2.7 KB and take 16-36 raster lines for three voices.

**Cynthcart**, the one that plays MIDI: a note on takes the first free slot (and overwrites the first when none is free); notes beyond the voices wait in a reserve and come back when a voice is free; a note off is found by its key; velocity 0 is a note off. (Its skipping of other channels' messages reads one byte too many: not to copy.)

### An instrument, the second proposal (16 bytes)

Changed after the comparison: a wave table instead of two fixed waveforms, hard restart as the players have it, a glide speed.

| Byte | Name | Meaning |
| --- | --- | --- |
| 0, 1 | AD, SR | the envelope |
| 2 | waveform | the SID's control bits without the gate (sync, ring modulation too), when no wave table is given |
| 3 | wave table | where the instrument's rows start in the wave table (0: none, the waveform above stays) |
| 4, 5 | pulse width | 12 bits |
| 6 | pulse sweep | signed, a frame; the width bounces between $100 and $F00 (Hubbard's way: no table needed) |
| 7 | vibrato | depth (high nibble) and speed (low nibble) |
| 8 | vibrato delay | frames before it starts |
| 9 | glide | frames to slide to a new note while the last is held (legato); 0: none |
| 10 | transpose | signed semitones |
| 11 | detune | signed, in steps of the frequency value |
| 12 | filter | on (bit 7), the mode (low, band, high: bits 4-6), the resonance (bits 0-3) |
| 13, 14 | cutoff | start (the high 8 of 11 bits) and a sweep a frame (signed) |
| 15 | restart | bits 0-3: hard restart frames (0: off; 2 the usual); bit 7: the first frame with the test bit (`$09`); bit 6: no gate off between legato notes |

The hard restart ADSR is one for all, `$0F00`. **The wave table** is shared by the instruments of a file, rows of 2 bytes: a waveform (or 0: keep it) and a note offset (signed, relative to the note; bit 7 of the first byte: absolute); a row `$FF n` jumps to row n, `$FF 0` stops on the last. So a snare is three rows (noise for a frame, then pulse a note down, stop), an organ chord an endless arpeggio of three rows.

**A note off** clears the gate and leaves SR alone, so the release sounds (Hubbard's zeroed ADSR would cut it: right for effects, wrong for notes).

Sources: [GoatTracker 2's readme](https://sources.debian.org/data/main/g/goattracker/2.70-1/readme.txt), [SID-Wizard's format (pysidwizard)](https://raw.githubusercontent.com/anarkiwi/pysidwizard/main/docs/format.md), [Rob Hubbard's music, disassembled](http://www.1xn.org/text/C64/rob_hubbards_music.txt), [JCH's comparison of C64 editors](http://chordian.net/c64editors.htm), [Cynthcart's MIDI code](https://github.com/PaulSlocum/cynthcart).

## The sound layer

What the sound apps share, in `common/` (or `sound/`), each piece a module with its own size in [SIZES.md](SIZES.md):

1. **Notes**: the frequency values of 96 notes (8 octaves) for PAL and NTSC, made by a tool; note names (`C-4`, `F#3`) for the screens.
2. **The SIDs**: finding which SIDs answer and where (one on a C64; up to 8 on a U64, [MIDI.md](MIDI.md#on-an-ultimate-64)), and a voice number across them (0-23: SID = voice / 3).
3. **The engine**: one routine a frame that moves every voice: effects as Sonido64's driver does, instruments as above. The rule stands that `src/sound.s` built without options plays effects exactly as now; the instrument engine is either a build option of it or a module of its own beside it, sharing the voice table. Which: to settle once the first instruments play.
4. **Voice allocation**: a note on takes a free voice, else the oldest or the one in its release; a note off releases it. Used by the MIDI player and by playing from the keyboard.
5. **Playing from the keyboard**: the C64's keys as a piano (two rows, as trackers have: Z S X D C V G B ... and Q 2 W 3 E R 5 ...). `GETIN` gives no key releases, so this needs the keyboard matrix read directly, as KEYS does (`cmds/keys.s`, with port 1 masked): that scan becomes a shared module.
6. **Files**: `.SN64` effects ([FILES.md](FILES.md)), instruments in a file of their own of the same shape (a header, rows, names), MIDI files read ([MIDI.md](MIDI.md)); export as assembler source for all of them, so a game can take them.
7. **On screen**: the scope (Sonido64's `scope.inc`), a voice monitor for many SIDs, a piano keyboard lit by the notes.

And from the app layer, which the sound apps are the first to use: the frame and input, the widgets, the chooser told the file types, the disk layer ([NEEDS.md](NEEDS.md#in-order)).

## In order

1. Take out of Sonido64 and KEYS what is already there: the note table, the matrix scan, the SID finder (new, small).
2. Instruments: the engine and the format, tried first inside Sonido64's screen (a page of instruments beside the effects) or as the instrument editor started from Sonido64's sources.
3. The MIDI player on one SID, type 0 files, with a table of instruments.
4. More SIDs on the U64.

## Questions

- One app with two pages (effects and instruments), or two apps from shared sources? Sonido64 is 20 KB already, so two apps seems likelier; they would look and work the same.
- The instrument editor's name, and its file's extension.
- Is the instrument format above close to what you want? It takes the players' wave table but keeps the pulse and the filter as fixed sweeps; pulse and filter tables (GoatTracker's) could come later.
