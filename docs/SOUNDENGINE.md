# One sound engine: a proposal

**State: proposal, 2027-01-01; nothing built.** For 0.87 (the user: "we need a redesign of the synth engine for this release as well. kino64 agent is doing some work on it"; before: "unifying sound handling over sound apps. harmonic sounds really good"). What the programs share today: [SOUND.md](SOUND.md#the-sound-layer).

## In short

- **The two projects share the sounds, not the code.** One instrument file for both: `.IN64` version 6, with the **stops** the KINO64 project has designed and tested. Its films keep their engine.
- **Our engine grows** from `common/instr.inc`: it gets what makes KINO's and HARMONIX's sounds better, a filter that closes as a note fades above all.
- **What you would hear first**: HARMONIX's 128 sounds in MIDIPLAY and KLANG.
- **What is hard**: room. MIDIPLAY, ORGEL, HARMONIX and CARDS are full to the last few bytes.

## What there is

| Engine | In | Steps a second | A note is |
| --- | --- | --- | --- |
| `common/instr.inc` | KLANG, MIDIPLAY, ORGEL, HARMONIX, CARDS | 50 | 1 to 3 voices, on any SID that has one free |
| HARMONIX's part (`cmds/harmonix.inc`) | HARMONIX | 50 | 1 to 8 voices, and a filter with a shape |
| ORGEL's drums (`cmds/orgeldrum.inc`) | ORGEL, HARMONIX | 200 | 1 or 2 voices, kept for drums |
| DRUM's (`cmds/drumsnd.inc`) | DRUM | 200 | 1 and more; takes every voice |
| KLING's (`apps/kling/sound.s`) | KLING, BALLS, the system's sounds | 50 | an effect; stays as it is |
| **KINO's** (`engine.s`, the KINO64 project) | its films and music, SYNTH | 60 | a whole SID: three voices and the filter |

Two engines for drums, two ways to move a filter, and none of them knows which voices another is using.

## KINO's engine and ours

| | KINO's | `instr.inc` |
| --- | --- | --- |
| the filter | from a beginning to a goal, slower and slower; follows the note | one speed, straight on |
| loudness | swells; a level for the whole piece | none (ORGEL: a volume a SID) |
| vibrato | grows | one size |
| near notes | tied, leaps not | all tied or none |
| music from | lists of notes, known before | a file, keys, a sequencer, as they come |
| notes at once | one a SID (planned: more, a voice each, when the SIDs run out) | three a SID |
| from a key to the sound | not built; by its design one to two steps, 17 to 33 ms | 5 to 6 ms (ORGEL, measured) |
| time, 8 SIDs, a second | 178,000 cycles, 18 % of a C64 (*Duetto*) | 283,000 to 325,000, 29 to 33 % (all 24 voices held) |
| checked | against *Duetto*'s and *Crescendo*'s old players, no register different | by ear |

The times are not of the same music, so they compare roughly. Ours: `tools/instr_bench.py`.

**Why not KINO's engine for all?** It is made for music known beforehand, a SID to each part. Notes as they come, chords on one SID, General MIDI's sounds and an answer within 6 ms are what our programs are about; it has none of these yet, and `instr.inc` has them all.

**Why not leave ours as it is?** The filter is most of the difference one hears, and ours does much for nothing: with all 24 voices held it writes 114 to 122 registers a frame, and only 3 to 20 of them change. KINO's sends only what is new.

## Proposed

1. **The file: `.IN64` version 6.** As KINO64 has it: everything of version 5, then the stops, 20 bytes each: up to three voices in order of importance, the filter's beginning, goal and speed, its wobble, the bend from below. A stop may go on in the next one, for more than three voices. KLANG still edits each voice.
2. **A stop takes what it can get.** A whole SID if one is free, so its filter is its own. Else its most important voices, wherever they are free, without the filter's movement. So a chord on one SID still plays, thinner.
3. **A voice board**: one byte a voice, who has it: nobody, notes, drums, an effect. Drums may take a voice from a note and give it back. This is what the tracker waits for ([TRACKER.md](TRACKER.md)).
4. **One clock**, 200 a second, as ORGEL and DRUM have: keys and drums at each tick, a quarter of the voices' work at each, so 50 steps a second for each voice.
5. **One engine for drums**: DRUM's, in ORGEL and HARMONIX too.
6. **Less work**: a voice in which nothing moves only counts; a register is written when it changes.

KLING's driver is left alone. The languages' `SOUND` and `PLAY` stay small; a library for them comes later.

## The room

Bytes free where the engine's code would go:

| MIDIPLAY | ORGEL | HARMONIX | CARDS | KLANG | DRUM |
| --- | --- | --- | --- | --- | --- |
| 9 | 5 | 21 | 4 | 296 | 3,000 |

The stops need about 900 bytes of code and 250 of variables in KINO's engine; guessed the same here.

- **MIDIPLAY**: from the memory for the song, 16 KB. 1.2 KB less is a song 7 % shorter without an REU; with one, a longer song goes into the REU, as now.
- **HARMONIX**: its own filter and voice code (about 1 KB) goes, as the engine has it then. It should come out even.
- **ORGEL**: from the library's place, 8.25 KB; GM.IN64 takes 5.8.
- **CARDS**: left as it is until it needs stops; they are a build option.

## In order

Each step is of use alone, and can be the last.

| Step | What | You would notice | How it is checked |
| --- | --- | --- | --- |
| 1 | a test that plays notes and MIDI files through the engine and keeps every register it writes | nothing | – |
| 2 | less work a frame | more time for the pictures in MIDIPLAY | the same registers as before, all of them |
| 3 | `.IN64` 6 read by MIDIPLAY, KLANG, ORGEL; stops played; **HARMONIX's 128 sounds as a library** | new sounds in MIDIPLAY and KLANG | against HARMONIX's own code |
| 4 | the voice board; DRUM's drums in ORGEL and HARMONIX | better drums, notes not cut by them | tests; your ears |
| 5 | HARMONIX on the shared stops | nothing, if it is right | the same registers as now |
| 6 | growing vibrato, near notes tied, swells; KLANG's page for stops | better strings and brass | your ears |

The tracker can start after 4.

## To decide

1. **Share the file, not the code** (proposed), or one code for both, at the price above?
2. **HARMONIX's sounds in MIDIPLAY first** (step 3), or the drums first (step 4)?
3. **MIDIPLAY's songs 7 % shorter without an REU**: all right?
4. **Who builds live notes**: KINO64's list has "notes on and off; GM" next, which would be this work twice. Proposed: that part is done here, and KINO64 keeps films and written music.
