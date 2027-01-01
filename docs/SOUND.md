# The sound apps and what they share

How the sounds are made, for synth people (the SID, the frame, an instrument as a patch, recipes, voices): [SYNTHESIS.md](SYNTHESIS.md).

The sound apps: **KLING** makes sound effects ([SPEC.md](SPEC.md)), **KLANG** makes instruments ([KLANG.md](KLANG.md)), **MIDIPLAY** plays MIDI files with them ([MIDI.md](MIDI.md)). **ORGEL** is the C64 as a live instrument ([ORGEL.md](ORGEL.md)), **HARMONIX** a synthesizer of harmonics on its keyboards ([HARMONIX.md](HARMONIX.md)), **DRUM** a drum machine ([DRUM.md](DRUM.md)), **CARDS** plays the lessons, music theory as a game ([LESSONS.md](LESSONS.md)). Music as text: MULANG, built on the PC ([MULANG.md](languages/MULANG.md)), its sounds and player designed ([MML.md](MML.md)). They share a sound layer (below) and the system's app layer ([APPS.md](APPS.md), [NEEDS.md](NEEDS.md)).

## The family

| App | Makes or plays | A sound is | Played by |
| --- | --- | --- | --- |
| **KLING** | sound effects for games and the interface (`.SN64`) | an effect: a fixed length, a pitch slide, a chain | a call from a game (`sfx_play`) |
| **KLANG** | instruments (`.IN64`) | an instrument: no pitch of its own, held as long as the note | notes: from the keyboard, a MIDI file, a tune |
| **the MIDI player** | plays `.MID` files | – | the file's notes, on the instruments |
| designed: MML | tunes as text | – | the text |

## An effect and an instrument

| | Effect (KLING) | Instrument |
| --- | --- | --- |
| pitch | its own start pitch and slide | the note's; a transpose and a detune |
| length | its own (1-255 frames) | the note's: the gate is on from note on to note off, then the release |
| voice | its own (0-2, or any) | given by whoever plays it (voice allocation) |
| movement | a slide, a loop that re-sweeps | a wave table (arpeggios, drums), vibrato with a delay, a pulse width sweep, a filter sweep, a glide |
| SID features | waveform, envelope, pulse width | the same, and the filter, sync and ring modulation, hard restart |
| size | 12 bytes | 16 bytes (below) |

Two formats, and two editors with the same kind of screen: a list on the left, fields on the right, the scopes ([SPEC.md](SPEC.md#4-what-the-editor-does), [KLANG.md](KLANG.md#the-screen)).

## How other SID players do it

Looked at before the instrument format was made (sources below): GoatTracker 2, SID-Wizard, Rob Hubbard's driver (Monty on the Run), JCH's NewPlayer and DMC, CheeseCutter, and Cynthcart, a MIDI synth on the SID.

| Player | Instrument | Changes over time | Hard restart |
| --- | --- | --- | --- |
| GoatTracker 2 | 9 bytes: AD, SR, pointers into a wave, a pulse and a filter table, vibrato, its delay, a hard restart timer, the first frame's waveform | step tables, 2-byte rows: set or move for N frames, `$FF` jumps; arpeggios in the wave table | gate off and ADSR `$0F00` a few frames before the next note; the first frame `$09` (test bit and gate) |
| SID-Wizard | a 16-byte head with its three tables attached | the same kind of tables, 3-byte rows; chords | each instrument its own hard restart ADSR, timer and first waveform |
| Rob Hubbard | 8 bytes: pulse width, waveform, AD, SR, vibrato depth, pulse speed, effect bits (drum, skydive, octave arpeggio) | in the code: the pulse width bounces between two limits; vibrato skipped on short notes | none: gate off and the ADSR zeroed at the note's end (as KLING's driver does after 12 idle frames) |
| JCH NewPlayer, DMC | 8 bytes, pointers into tables | tables (DMC's made by "macros") | a player switch; gate off 2 frames before |
| CheeseCutter | 8 bytes, pointers, chord and command tables | tables | four modes |
| Cynthcart (MIDI) | – | – | – |

**What they agree on**: small instruments (8-16 bytes); what changes in a sound written as step tables that loop and end, rather than fixed fields (only Hubbard's one-game driver has fixed effects); the wave table carries the arpeggios and the drums (a noise frame, then a pulse); **hard restart** as standard: 2 frames before a note the gate goes off and the ADSR is set to `$0F00`, so the envelope starts cleanly; vibrato with a delay; glides as a 16-bit add a frame; once a frame, faster ("multispeed") as an option; the filter belongs to the SID, so one instrument has it at a time. The players are 0.4-2.7 KB and take 16-36 raster lines for three voices.

**Cynthcart**, the one that plays MIDI: a note on takes the first free slot (and overwrites the first when none is free); notes beyond the voices wait in a reserve and come back when a voice is free; a note off is found by its key; velocity 0 is a note off. (Its skipping of other channels' messages reads one byte too many: not to copy.)

### An instrument, the second proposal (16 bytes)

The format as built (`common/instr.inc`, `.IN64`), after the comparison: a wave table, hard restart as the players have it, a glide.

| Byte | Name | Meaning |
| --- | --- | --- |
| 0, 1 | AD, SR | the envelope |
| 2 | waveform | the SID's control bits without the gate (sync, ring modulation too), when no wave table is given |
| 3 | wave table | where the instrument's rows start in the wave table (0: none, the waveform above stays) |
| 4, 5 | pulse width | 12 bits |
| 6 | pulse sweep | signed, a frame; the width bounces between $100 and $F00 (Hubbard's way: no table needed) |
| 7 | vibrato | depth (high nibble) and speed (low nibble): a triangle of depth × the frequency / 256 each way (depth 15 about a semitone), a quarter of its cycle 16 − speed frames (speed 13: a 12-frame cycle, 4 Hz on PAL) |
| 8 | vibrato delay | frames before it starts |
| 9 | glide | frames to slide to a new note while the last is held (legato): such an instrument plays a channel's notes on one voice; 0: none |
| 10 | transpose | signed semitones |
| 11 | detune | signed, in steps of the frequency value |
| 12 | filter | on (bit 7), the mode (low, band, high: bits 4-6), the resonance (bits 0-3). A SID has one filter: the last note whose instrument has it on takes it (mode, resonance, cutoff, sweep); every voice playing such an instrument goes through it |
| 13, 14 | cutoff | start (the high 8 of 11 bits) and a sweep a frame (signed) |
| 15 | restart | bits 0-3: hard restart frames before the gate (0: none, the gate the next frame), with ADSR `$0F00` and no gate; bit 7: the test bit in them; bit 6: legato, a new note while one is held on the channel goes on without a restart (the envelope as it is) |

The hard restart ADSR is one for all, `$0F00`. **The wave table** is shared by the instruments of a file, rows of 2 bytes: a waveform (or 0: keep it; bit 0, the gate's, is not a waveform bit: set, the note is absolute) and a note (signed, from the note's; or absolute). A row a frame, from the note's first frame; a row `$FF n` jumps to row n, `$FF 0` stops on the last. A note changed by the table stops a glide. So a snare is three rows (noise for a frame, then pulse a note down, stop), an organ chord an endless arpeggio of three rows.

**A note off** clears the gate and leaves SR alone, so the release sounds (Hubbard's zeroed ADSR would cut it: right for effects, wrong for notes).

Sources: [GoatTracker 2's readme](https://sources.debian.org/data/main/g/goattracker/2.70-1/readme.txt), [SID-Wizard's format (pysidwizard)](https://raw.githubusercontent.com/anarkiwi/pysidwizard/main/docs/format.md), [Rob Hubbard's music, disassembled](http://www.1xn.org/text/C64/rob_hubbards_music.txt), [JCH's comparison of C64 editors](http://chordian.net/c64editors.htm), [Cynthcart's MIDI code](https://github.com/PaulSlocum/cynthcart).

### Layers and chains

Fuller sounds, as on big synths, made from the instruments already there, so the 16 bytes stay as they are:

- **Layers ("fat" sounds)**: a note plays two (or three) instruments at once, each on its own voice, as a big synth stacks oscillators: the second detuned a few steps (chorus), an octave up or a fifth (organ, power chords), another waveform (a saw under a pulse). The cost is voices: on one SID a two-layer sound leaves one voice; on two SIDs it is how six voices make three fat ones. When voices run out the layers are given up first.
- **Chains (linear synthesis, as on Roland's D-50)**: a sound morphs into another on the same voice, without a new attack: a breathy attack becoming a clean sustain, a pluck becoming a pad. It costs no voice. A chain does not crossfade (one voice, one envelope): it is a switch at a frame, the envelope going on or the next sound's own attack, chosen per step.

A layer can be a chain. Built in MIDIPLAY 0.08 and 0.09, KLANG 0.04 and 0.07 (its layers and chains pages).

#### Layers, as built (2026-12-11)

- **Two layers at most**, so a note takes 3 voices at most: one SID's three for one fat note, two SIDs' six for two (or three notes of two voices). A fourth voice would leave one SID nothing for a second note; two layers already give the big-synth stacks: two detuned copies around the note (a chorus), an octave and a fifth or twelfth (organ drawbars), a sound under another.
- **A layer** is an instrument of the library, played on a voice of its own with all of its own bytes (envelope, waveform or wave table, pulse sweep, vibrato, filter, hard restart), at the note + the layer's **transpose** (semitones, then the instrument's own TRANSP.), **detuned** by the layer's steps (added to the instrument's own DETUNE: steps of the frequency value, so 20 beat about 1.2 times a second against the note at any pitch), its gate **delay** frames after the note's own (its hard restart counted from there). A layer's own layers are not played. No velocity, no pitch bend (MIDIPLAY leaves them out).
- **Voices** (`note_play` in `common/instr.inc`): the note's own voice first, as before (the voice of the same channel and key, else the one let go longest ago), but when none is free **a held layer is dropped before a held note is cut**; then each layer takes only a voice let go or free: **a layer never cuts a held note**, and without a free voice it is dropped. MIDIPLAY counts both: notes cut (`OUT OF VOICES: n` on the TIME line) and layers dropped (`n DROPPED`, on the row under the bar).
- **A note off** lets go of all of the note's voices (they share its channel and key); a layer whose delay has not run out yet is freed unheard.
- **Legato and glide**: the layers held with a note go on to the next legato note with it, each at its own transpose and detune, gliding over the note's GLIDE frames, restarted or not as the note is.
- **The filter**: a layer whose instrument has FILTER on takes its voice's chip's filter, as any note does (the last note to take it wins).
- **Drums**: a kit's instrument may have layers too; all of its voices are let go at once.

In the library: a section after the names, `.IN64` version 3 (below; version 4 adds the chains after it). In the text source, `layers:` (`tools/instruments.py`): a line an instrument, `.byte INSTRUMENT, L1, DETUNE, TRANSPOSE, DELAY [, L2, DETUNE, TRANSPOSE, DELAY]`.

`GM.IN64`'s fat sounds are in bank 8 (bank 0's stay one voice a note, so the General MIDI files and the showcase pieces play on one SID as before); `FAT.MID` plays them, on two SIDs:

| Bank 8 program | Instrument | Layers | Voices |
| --- | --- | --- | --- |
| 0 acoustic grand | 144 FAT PIANO | the piano detuned +12 (a chorus) | 2 |
| 4 electric piano 1 | 145 FAT EP 2PW | electric piano 2 (a pulse of 12%, a quicker decay) under the square (50%), detuned −10 | 2 |
| 39 synth bass 2 | 149 FAT SUB BASS | a saw bass; the acoustic bass (a triangle) an octave under it | 2 |
| 86 fifths lead | 147 FAT SAW 5TH | the saw lead detuned +14; the square lead a fifth up, detuned −6 | 3 |
| 18 rock organ | 152 FAT ORGAN | rock organ an octave up; drawbar organ a twelfth up, detuned 6 | 3 |
| 49 string ensemble 2 | 150 FAT STRINGS | string ens. 1 detuned −16; synth strings 1 an octave up, 10 frames late | 3 |
| 52 choir aahs | 153 FAT CHOIR | voice oohs detuned +12, 4 frames late | 2 |
| 62 synth brass 1 | 151 FAT BRASS | synth brass 2 detuned −18 | 2 |
| 80 square lead | 148 FAT SQR LEAD | saw lead an octave down, detuned +10 | 2 |
| 81 saw lead | 146 FAT SAW LEAD | saw lead detuned +20 | 2 |
| 89 warm pad | 154 FAT PAD | warm pad detuned +16; halo pad an octave up, detuned −8, 15 frames late | 3 |
| 90 polysynth | 155 FAT POLYSYN | polysynth detuned −14 | 2 |

The ways of being fat, so: two copies detuned (saw lead, brass, polysynth, piano), three (strings, pad, saw 5th), an octave (square lead, strings, pad), a fifth (saw 5th) or a twelfth (organ), two pulse widths (EP), a waveform under another (saw over a triangle sub-octave: the sub bass; a square over saws: the saw 5th), a layer coming in late (strings, choir, pad).

**Room**: MIDIPLAY reads a library into $A700-$BFFF, 6400 bytes (a longer one is not read: "NO GM.IN64"; [MIDI.md](MIDI.md#memory-since-005)); `GM.IN64` is 5965 bytes, so about 400 are left (32 of the 6400 are the names' index). A new instrument costs 16 bytes and its name's letters, a layer entry 9, a chain entry 7. KLANG has 10 KB for a library ([KLANG.md](KLANG.md)).

#### Chains, as built (2026-12-12)

The user's words: "chaining sounds, somewhat like Roland D-50 linear synthesis, when one sound morphs into another", for "fuller sounds". The D-50 joins a short sampled attack (the part of a sound the ear knows it by: a hammer, a breath, a pick) to a synthesized body. Here both are SID sounds, on one voice: a note starts as one instrument and goes on as another without a new note, so no retrigger click and no voice more.

- **A chain** belongs to an instrument (the head, the sound the note starts with) and has **one or two steps**, so a note is at most three sounds (attack, body, tail). Each step: the **next instrument**; **when**: after n frames (1-255; the first step's from the gate, the second's from the first step), or 0: the frame after the head's wave table stops (a table that loops never stops: no switch); and **how**, a byte:
  - bit 7 clear, **the envelope goes on**: the next instrument's AD and SR are written with the gate kept on, so the level is where the head left it and from now on the next one's rates and sustain level apply (its attack only if the head was still in its attack). The SID only moves down to a sustain level: a next sound whose sustain is above the level reached decays to nothing at its decay rate (checked in VICE: a level of 68, the sustain then set to 15, went to 0; a slow decay, $D-$F, holds the level for seconds). Smooth, no click.
  - bit 7 set, **a new attack**: the gate goes off for one frame, then on with the next instrument's envelope: the attack rises from the level the head left (not from zero, as a hard restart would), then decays to the next one's sustain: a body that swells out of the attack (D-50 pads). Only while the note is held; after the note off a step goes on in the release.
  - bit 6 set, **the pitch kept**: the voice stays at the frequency it has (the next instrument's transpose and detune not applied; a glide or the wave table's last note goes on). Clear: the next instrument's note (the note + its TRANSP., DETUNE and the layer's), reached in **bits 0-3: 0-15 frames**, a glide from where the pitch is (0: at once). A head a semitone low gliding up in 6 frames is a brass player's scoop.
  - bits 4-5: not used (0).
- **What the next sound brings**: all of its own bytes but three: its waveform or wave table (started at its first row at the switch), pulse width and sweep, vibrato (with its delay, counted from the switch), filter (on: it takes its chip's filter, the cutoff from its start; off: the voice leaves the filter), and envelope (as above); the **glide** byte, the **restart** byte (hard restart, legato) and the **layers** of a chained instrument are not used: they belong to the note's start (the head's). A chained instrument's own chain is not followed (two steps are the chain).
- **The switch is per frame**: the step's frame counts are kept on the voice (`v_cn`), a step costs nothing until it is due (a load and a branch a voice a frame, about 7 cycles), and on the frame it is due the voice is set up as at a note on, a little less (no hard restart): about as long as one note on.
- **With layers**: a layer whose instrument has a chain plays it on its own voice, with its own frames (counted from its own gate, after its delay); an instrument may have both (GM.IN64's CHN BELLS has itself as a layer, detuned: two voices, each its chain). A chain's next instruments' layers are not played.
- **Legato** (an instrument with GLIDE or the legato bit): a new note played on without a restart keeps the sound the voice has reached (the body, its frames left); with a restart, the chain starts again from the head.
- **Note off**: the step's frames go on counting through the release, so a short note's release is the body's when its time comes.

In the library: a section after the layers, `.IN64` version 4 (below). In the text source, `chains:` (`tools/instruments.py`): a line an instrument, `.byte INSTRUMENT, NEXT, FRAMES, HOW [, NEXT2, FRAMES2, HOW2]`.

`GM.IN64`'s chained sounds are in bank 8 (one voice each but the bells, so they play on one SID); `CHAIN.MID` plays them:

| Bank 8 program | Instrument | The chain | How |
| --- | --- | --- | --- |
| 1 bright acoustic piano | 170 CHN PIANO | a frame of noise (the hammer, its wave table), a 25 % pulse; after 6 frames 171 CHN PNO BODY (a 50 % pulse, a slower decay); after 20 more 172 CHN PNO TAIL (a triangle, slower still) | the envelope goes on: a piano's double decay, the tone darker as it fades |
| 14 tubular bells | 142 CHN BELLS | a narrow pulse an octave up, a fast decay; after 4 frames 143 CHN SHIMMER (a triangle with a fast vibrato, a 2.4 s decay); a layer: itself, detuned +16 | the envelope goes on; 2 voices |
| 61 brass section | 183 CHN BRASS | a 6 % pulse sweeping, a semitone low (the blat); after 8 frames 56 TRUMPET | the envelope goes on (down to the trumpet's sustain), a glide up in 6 frames |
| 73 flute | 182 CHN FLUTE | its wave table: noise three and two octaves up, then the triangle (the chiff); when it stops, 73 FLUTE | the envelope goes on |
| 88 new age pad | 184 CHN NEW AGE | a pluck (a 19 % pulse, decaying); after 12 frames 89 WARM PAD | a new attack: the pad swells out of the pluck |

#### For the MIDI disk (2026-12-13)

Six instruments for the disk's Bach and folk pieces, each plain (one voice), FAT (a layer, 2 voices) and most CHAIN (an attack that goes on as the plain one, 1 voice), in banks K and L (0.85; 166-184 before), so MIDIPLAY's list of sounds (I, [MIDI.md](MIDI.md#the-track-list-mute-solo-another-sound)) shows them together. **Who chooses**: the plain one is bank 0's for its program, so a file plays it by itself (thin, as busy polyphonic pieces need: 3 voices a SID); the FAT one is bank 8's (a file's bank select, or the list); a CHAIN, the list (I, or + and - in TRACKS). No code changed for it.

| GM program (bank 0 → 8) | Plain | Fat (2 voices) | Chain (1 voice) |
| --- | --- | --- | --- |
| 6 harpsichord | 164 HARPSI: a 12 % pulse sweeping slowly; AD $09 SR $06 (a 0.75 s decay to nothing) | 165: HARPSI an octave up over a 16 % pulse (8' and 4' coupled) | 166: a frame of noise (the quill), a saw (AD $05); after 4 frames 167 HARPSI TAIL, a 25 % pulse decaying 1.5 s, the envelope going on |
| 19 church organ | 160 PIPE ORGAN: a 37 % pulse, AD $11 SR $D6 (a 0.2 s release: the church) | 161: 163 ORGAN FLUTE (a triangle, the same envelope) an octave up: 8' + 4' | 162: the pipe's chiff (noise two octaves up, the pulse an octave up a frame), then PIPE ORGAN when its wave table ends |
| 40 violin | 176 BOWED: a saw, AD $34 SR $B7, vibrato 2 after 16 frames | 177: a second player, detuned −14, 3 frames late | 178: a narrow pulse sweeping fast (the bow biting), AD $22; after 6 frames BOWED, its vibrato counted from there |
| 110 fiddle | 179 FIDDLE: a 31 % pulse sweeping, AD $23 SR $A5 (short, for reels), a little vibrato | 180: twin fiddles, detuned +14 | 181: a scratch (noise an octave up), a saw; after 3 frames FIDDLE |
| 21 accordion | 168 ACCORD: a 22 % pulse sweeping, a fast shallow vibrato (the reeds' beat), AD $22 SR $C4 | 169: musette, a second reed tuned sharp (+18) on a 19 % pulse | – |
| 74 recorder | 173 RECORDER: a triangle, AD $21 SR $B4, a gentle vibrato after 24 frames | 174: a descant an octave up | 175 RECORDER CHN: a chiff (noise, the square an octave up), then RECORDER |

Levels as the library's others (sustain $B-$D, pulse widths 12-37 %; no combined waveforms, which are quieter). No filter: a SID has one, and these play in polyphony. The fat ones cost a voice more a note: on one SID a fat note leaves one voice, so they are for pieces with few voices (`GIGUE`, `JOHNNYCOCK`) or two SIDs.

## Instrument libraries

The sounds a player plays with are not built into it: they come from an **instrument library**, a file the player loads, so they can be changed, swapped and collected. KLANG edits them; the players only load and use them. A **General MIDI set** comes ready on the disk: `GM.IN64`, an instrument for each of GM's 128 programs and the drums of channel 10, with a few variations in a second bank and a TR-808 kit as examples of banks.

**A piece's own library** (MIDIPLAY 0.25, [MIDI.md](MIDI.md#what-it-does)): `NAME.IN64` beside `NAME.MID` (NAME cut to 11 letters) is read for that piece in place of `GM.IN64`; `tools/piece_in64.py` makes one as GM with some sounds changed (`EMPACOTATRO.IN64`, `SPACETUNE.IN64` on the MIDI disk); a small library of its own, only the piece's sounds, is a text in `data/instruments` (ELECTRO's `NEBULA.IN64` ... `ASSEMBLY.IN64`, 3-4 blocks each: 10-17 instruments, their wave table, chains, a program map and a kit, [MIDI.md](MIDI.md#electro-our-own-in-the-spirit-of-jarre-and-kraftwerk)).

### Banks and kits

MIDI chooses a sound by **bank and program**: bank select (controller 0, the MSB, and 32, the LSB) names a bank, and the next program change chooses a program in it, so a channel has 128 × 16384 sounds to choose from, not only 128. General MIDI uses bank 0; GS (Roland) and XG (Yamaha) put **variations** of a program in other banks (GS: bank 8 the first variations, 16 the second), and choose a **drum kit** by the program on channel 10 (GS: 0 standard, 8 room, 16 power, 24 electronic, 25 TR-808, 32 jazz, 40 brush, 48 orchestra, 56 sound effects).

A library holds **banks** and **kits**:

- **Bank 0** (MSB 0, LSB 0) maps all 128 programs. Other banks give only what differs: the tool fills in the rest from bank 0, so a variation bank of six sounds is six lines of text.
- **Kit 0** (program 0 on channel 10) maps the keys. Other kits give only what differs, the rest filled in from kit 0.
- **Playing**: a bank the library does not have plays as bank 0 (as GS and XG players do); a kit it does not have, as kit 0. The bank is taken at the next program change, as MIDI says.
- An instrument is a byte, so a library has up to 255 instruments, shared by all its banks and kits: GM's 128, its drums, and the variations. Those of `GM.IN64` from 128 are a group a bank of the lists (0.85): I the drums, the 808 kit and the bells, J the fat sounds and variations, K organs, harpsichords, accordions, the chained piano, recorders, L strings and winds. ORGEL's setups keep the numbers, so a new sound goes at the end.

### The file (`.IN64`, USR), version 5

| Bytes | What |
| --- | --- |
| 4 | `IN64` |
| 1 | the format's version, 5 (4: names of 12 letters; 3: without the chains; 2: without the layers too) |
| 1 | n, the number of instruments (1-255) |
| 1 | b, the number of banks (1 and more; bank 0 first) |
| 1 | k, the number of kits (1 and more; kit 0 first) |
| n × 16 | the instruments, as above (the second proposal) |
| 1 + 2w | the wave table: w rows, then the rows (2 bytes each) |
| b × 130 | the banks: the MSB, the LSB, then the program map, program 0-127 → instrument (`$FF`: instrument 0) |
| k × 257 | the kits: the program on channel 10 that chooses it, then key → instrument (`$FF`: silent), then key → the note it sounds at |
| the letters | the names, PETSCII upper case, one after the other, each as long as it is (1-16), bit 7 set on its last letter (before version 5: n × 12, padded with spaces) |
| 1 + 9m | the layers (version 3): m entries, each the instrument, then two layers of 4 bytes: the layer's instrument (`$FF`: none), detune (signed steps), transpose (signed semitones), delay (frames) |
| 1 + 7c | the chains (version 4): c entries, each the instrument, then two steps of 3 bytes: the next instrument (`$FF`: none), frames (0: at the wave table's end), how (bit 7 a new attack, bit 6 the pitch kept, bits 0-3 the glide's frames) |

An entry, e.g. GM.IN64's FAT STRINGS: `96 30 F0 00 00 32 08 0C 0A`: instrument 150 ($96) plays with 48 ($30, STRING ENS 1) detuned −16 ($F0), no transpose, no delay, and 50 ($32, SYNTH STR 1) detuned +8, an octave up (+12, $0C), 10 frames late ($0A). Instruments without layers have no entry. A chain entry, GM.IN64's CHN PIANO: `AA AB 06 00 AC 14 00`: instrument 170 goes on as 171 after 6 frames and as 172 after 20 more, the envelope going on, the note as it is (no glide).

**Versions**: 5 has the names as long as they are (0.85; the user: "you can probably make instument list wider, there is space"), 4 adds the chains after the layers, 3 the layers after the names, so a file is the one before with a section more. MIDIPLAY, KLANG and ORGEL read versions 2 to 5 (`common/libnames.inc`: an older one's names are packed where they lie) and KLANG saves 5 (a library of version 2 or 3 gets the sections it lacks, empty); an older reader refuses a newer file cleanly ("NOT AN IN64 LIBRARY: BUILT-IN SOUNDS"). Version 1 is not read any more. `GM.IN64` is 185 instruments, 2 banks, 2 kits, 19 layer entries and 10 chain entries: 5965 bytes (24 blocks). A smaller library maps several programs to one instrument (a library of 16, one a GM family, is about 1 KB). A program that finds no library plays with a small set built in.

Libraries are written as assembler-like text in `data/instruments/` (as the effect tables are in `data/tables/`) and turned into `.IN64` files by `tools/instruments.py` at build time; KLANG reads and writes the file itself.

MIDIPLAY uses all of it: the 16 bytes, the banks, the kits, the names, the layers and the chains.

## The sound layer

![The sound programs and the code that plays: one engine for four of them, DRUM and KLING with their own](img/diagrams/sound_engines.svg)

What the sound apps share, in `common/`, each piece a module with its own size in [SIZES.md](SIZES.md):

1. **Notes**: the frequency values of the 128 MIDI notes for PAL and NTSC (`common/notes_tab.inc`, made by `tools/notes_tab.py`); note names (`C-4`, `F#3`) for the screens.
2. **The SIDs**: finding which SIDs answer and where (`common/sidfind.inc`: one more after $D400 for KLANG; up to 8 in DEEPNOTE, ORGEL and MIDIPLAY, [DEEPNOTE.md](DEEPNOTE.md#finding-the-sids)), and a voice number across them.
3. **The engine**: one routine a frame that moves every voice. Effects: KLING's driver, `apps/kling/sound.s`, kept as it is. Instruments: **`common/instr.inc`**, a module of its own beside it, shared by MIDIPLAY, KLANG, ORGEL, HARMONIX and CARDS: the voice set-up of a note on (`voice_take`), the hard restart, the wave table, pulse sweep, glide, vibrato, the filter, the layers (`note_play`) and the chains (`ch_tick`, `ch_go`), `voices_frame` once a frame, the allocation helpers (`oldest`, `note_off`) and the voices' variables (`instr_vars`); the note table `common/notes_tab.inc`. **More SIDs**: two, up to 6 voices (`INSTR_CHIPS` up to 8, 24 voices: ORGEL, MIDIPLAY), data-driven: `voices_setup` (the other SIDs' addresses, or none) sets `nvoices`, each voice's registers (`vb_lo`/`vb_hi`, written through the zero-page pointer `sidp`) and its chip; each chip has its own filter (`f_route`, `f_mode`, `f_res`, `f_cut`, `f_sw` by chip), and a filtered note takes its voice's chip's filter; `sids_clear` silences every chip. The SIDs are found by `common/sidfind.inc` (INFO's test, shared: each $20 from $D420 to $D7E0 and $DE00 to $DEE0 that is not a mirror of one found and answers as a 6581 or 8580). **NTSC**: `voices_frame` skips every sixth frame on NTSC, as KLING's driver, so the instruments' frames run 50 times a second on both (the notes' timing is MIDIPLAY's own, in real time).
4. **Voice allocation**: a note on takes a free voice, else the oldest or the one in its release; a note off releases it. Used by the MIDI player and by playing from the keyboard.
5. **Playing from the keyboard**: the C64's keys as a piano (two rows, as trackers have: Z S X D C V G B ... and Q 2 W 3 E R 5 ...). `GETIN` gives no key releases, so KLANG reads the keyboard matrix directly, as KEYCAPS does (port 1 masked). Not yet a shared module: ORGEL and LESSONS need it to be one.
6. **Files**: `.SN64` effects ([FILES.md](FILES.md); KLING exports them as assembler source, so a game can take them), `.IN64` libraries (above), MIDI files read ([MIDI.md](MIDI.md)).
7. **On screen**: the scopes (KLING's trace, `common/scopedraw.inc`; a voice each in sprites, `common/scopes.inc`, in KLANG), the notes on a staff (`common/staff.inc`: ORGEL, MIDIPLAY), a piano keyboard lit by the notes (KLANG, MIDIPLAY).

And from the app layer, which the sound apps are the first to use: the frame and input, the widgets, the chooser told the file types, the disk layer ([NEEDS.md](NEEDS.md#in-order)).

## Next

- The keyboard matrix scan as a shared module (KLANG's and KEYCAPS's), read on a timer: for ORGEL and LESSONS.
- Pulse and filter tables as GoatTracker has them, beside the fixed sweeps, if the instruments need them.
