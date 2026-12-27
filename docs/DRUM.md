# DRUM: a drum machine

`DRUM ["NAME"] [,U] [/Dn]`: eight pads, 16 patterns of up to 32 steps, a song of them, and drums you make yourself. The user asked for "drums (with ideas and variations, like in KLING)", "many SID voices for a fatter sound" and "many nice drumming patterns already available"; the layout follows the drum machines of about 1980, the LinnDrum first: a row of pads, a pattern a letter, swing, a song as a chain of patterns. The code, sounds and patterns are our own.

## Playing

| Key | |
| --- | --- |
| 1 to 8 | a pad; with SHIFT an accent |
| SPACE | play, stop; C= or SHIFT + SPACE: LOOP or SONG |
| R | record: the pads played go to the nearest step |
| T | tap the tempo |
| M | the chosen pad silent |
| STOP | silence |

## The grid

A row a pad, a column a step; the beats are numbered and grey. RETURN steps a cell through off, hit (dot), accent (block) and roll (`=`). DEL clears a cell, SHIFT + DEL the pad's row, CLR the pattern. The mouse sets and clears cells, and paints when dragged; a pad's name plays it.

Above: the pattern (F5, F7), its **meter**, its length, the tempo, the swing (50 to 71 %), the kit. `+` `-` or the wheel change what is chosen. Another meter sets the length to as many whole bars as fit. A pattern chosen while another plays starts when that one ends. C= + O opens, C= + S saves, C and P copy a pattern, U undoes the last change (again: redoes).

## Chance

| Key | |
| --- | --- |
| B | BEAT: a new beat in the pattern shown; with SHIFT only the chosen pad's row |
| A | ALTER: four steps changed; with SHIFT two, in the chosen pad's row |
| SHIFT + N | eight new drums, each of its kind: a kick stays a kick |
| SHIFT + V | all eight varied a little |
| L | LUCK, 0 to 3: while it plays, soft hits are left out, hits put in between, now and then a roll |

A beat keeps the meter, length and tempo. Each drum plays the part of its idea (kick, snare, hat, open hat, percussion, bell, clap), one of four ways, some of them silent; the later bars repeat the first with a few steps thrown again. ALTER leaves empty rows empty and the bar's first beat alone. LUCK never changes the pattern, and accents always play: what must stay, make an accent. It is kept with the song. U undoes the others.

## The pages (F3)

- **SOUND**: the chosen drum's 14 numbers, heard at each change. **N** makes a new drum of the same idea, **V** changes three numbers a little. Sixteen ideas (KICK, DEEP, PUNCH, SNARE, CRACK, HAT, OPEN, CLAP ...); any pad can be any of them.
- **PATTERNS**: 48 ready ones, rock to MAQSUM, in 4/4, 3/4, 2/4, 5/4, 6/8, 7/8, 9/8, 12/8 and triplets. RETURN, or a second click, copies one into the pattern shown, with its tempo and swing unless something plays.
- **SONG**: 32 places, a pattern each; the first empty one ends it.

Examples on the disk: CLUB, LATIN, BALKAN, BOOMBAP (`tools/drum_sets.py`).

## A drum

| | |
| --- | --- |
| WAVE, PITCH, DECAY, LEVEL | the tone: triangle, saw, pulse, thin pulse, ring modulated |
| BEND, DROP | it starts higher, and how fast it falls |
| NOISE, HISS | the noise's pitch, how long it lasts |
| SNAP, CLAPS | a click first; the noise again, as hands do |
| HOLD | ticks at full level before it falls |
| FAT, DETUNE | more voices of the tone, how far apart |

The engine (`cmds/drumsnd.inc`) runs 200 times a second. How many voices a drum gets depends on the SIDs: with one SID the tone and the noise share a voice, one after the other, and three drums sound at once; with more, each has its own, and FAT adds detuned copies.

## Files

`.DRM64`, USR, 1456 bytes: `DRM1`, tempo, swing, kit, mutes, pattern shown, song on, luck, 5 free; eight drums of 16 bytes; 32 song places; 16 patterns of 80 bytes (eight rows of 32 steps, 2 bits each; length, meter, tempo, swing, a name of 12).

| File | What |
| --- | --- |
| `cmds/drum.s`, `drum.cfg` | the program |
| `cmds/drumsnd.inc` | the voices, the sequencer |
| `cmds/drumrnd.inc` | new beats, kits, LUCK |
| `tools/drum_tab.py` | ideas, kits, meters, ready patterns |
| `common/dfile.inc` | reading and writing a document |

## Later

Drums saved apart and read into another song; a name for a pattern; MIDI in; the tracker ([ROADMAP.md](ROADMAP.md)), which would use this engine.
