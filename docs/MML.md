# MML: music as text (a design)

The user (2026-12-19): "MML is a good idea. please look into how this works in c128 basic 7 and also in gwbasic for IBM PC and do something better then that." MML (Music Macro Language) writes a tune as a line of text: `T120 L8 CDEFG`. Below: the two BASICs, what the other dialects add, then run64's MML: one text for every SID, played by MIDIPLAY's engine with KLANG's instruments.

Written from memory: the manuals' pages could not be fetched. Items marked **(?)** are to be checked against the C128 System Guide and the GW-BASIC manual before the compatibility modes are coded.

## 1. C128 BASIC 7.0

`PLAY "string"` plays notes on the SID; the other commands set its sounds.

| Element | Meaning |
| --- | --- |
| `V1`-`V3` | the voice the next notes go to |
| `O0`-`O6` | the octave (default 4 (?)) |
| `T0`-`T9` | the "tune envelope": one of the 10 ENVELOPE slots |
| `U0`-`U15` | the volume: the SID's master volume, so all voices (?) |
| `X0` `X1` | the filter off or on for this voice (FILTER sets it up) |
| `C D E F G A B` | a note |
| `#` `$` | sharp, flat: **before** the note (`#F`, `$B`) |
| `W H Q I S` | whole, half, quarter, eighth, sixteenth: before the note; they stay until changed |
| `.` | dotted: before the note, for that note (?) |
| `R` | a rest of the current length |
| `M` | wait until every voice has finished its current note (the "measure") |

| Command | Parameters |
| --- | --- |
| `TEMPO n` | 1-255 (default 8); a whole note lasts 19.22 / n s (?) |
| `ENVELOPE n,a,d,s,r,wf,pw` | slot 0-9; ADSR 0-15 each; wf 0 triangle, 1 sawtooth, 2 pulse, 3 noise, 4 ring modulation; pw 0-4095. Presets: 0 piano, 1 accordion, 2 calliope, 3 drum, 4 flute, 5 guitar, 6 harpsichord, 7 organ, 8 trumpet, 9 xylophone |
| `FILTER f,lp,bp,hp,res` | cutoff 0-2047; the three modes 0/1; resonance 0-15 |
| `VOL n` | 0-15 |
| `SOUND v,f,d,dir,m,s,w,p` | a sound effect in the background: voice 1-3, the SID frequency value, jiffies (to 32767); a sweep (dir 0 up, 1 down, 2 both, m the lowest frequency, s the step); wf 0-3; pw |

**How the voices sync.** Each voice has one note in hand, played by the IRQ. PLAY walks its string; a note for a voice still busy waits, so `V1C V2E V3G` starts a chord nearly together, and a long string blocks the program until its last notes have started. `M` lines the voices up again: they drift otherwise, as each counts its own lengths.

**What it can't do.** No loops, no macros, no variables inside the string (only BASIC's `+` on strings); one string a statement, the three voices interleaved in it (`V1Q C V2H E ...`), hard to read and to edit; lengths down to a sixteenth, no triplets, no ties across notes (only a dot); the tempo in steps of 19.22/n (TEMPO 8 against 9 is 12 %); ten sounds, no vibrato, no pulse or filter sweep, one volume for the chip; the program waits while it plays; one SID.

**Quirks** (reported, unverified **(?)**): the timing runs on the 60 Hz interrupt, so a PAL C128 may play slower; `X1` with no FILTER set first is silent; `U` changes every voice's volume at once.

## 2. GW-BASIC (IBM PC): the classic MML

One voice, the PC speaker's square wave.

| Element | Meaning |
| --- | --- |
| `A`-`G` then `#` or `+` (sharp), `-` (flat) | a note; its own length may follow: `A16` |
| `O0`-`O6` | the octave (default 4; middle C begins octave 3 (?)) |
| `<` `>` | an octave down, up |
| `L1`-`L64` | the length: 1 whole, 4 quarter, 64 a sixty-fourth (any n, so `L12` is a triplet eighth) |
| `N0`-`N84` | a note by number (`N0`: a rest) |
| `P1`-`P64` | a pause (a rest) of that length |
| `T32`-`T255` | quarter notes a minute (default 120) |
| `.` | after a note: 3/2 its length; several dots allowed (each × 3/2 (?)) |
| `MN` `ML` `MS` | normal (7/8 of the length sounds), legato (all of it), staccato (3/4) |
| `MF` `MB` | foreground (PLAY waits), background (a queue of 32 notes, played by the timer) |
| `X` + `VARPTR$(A$)` | play the string A$ here: a substring |
| `O=` + `VARPTR$(I)` | a command's number from a variable |

`PLAY(n)` gives the notes left in the background queue; `ON PLAY(n) GOSUB line` (with `PLAY ON`) calls a line when the queue falls below n, to feed it: music while the program goes on. `SOUND f,d`: f 37-32767 Hz, d in clock ticks (18.2 a second). The **PCjr and Tandy 1000** (the SN76489, 3 voices and noise) take `PLAY a$,b$,c$`, one string a voice, with a volume `V0`-`V15` in each, after `SOUND ON` (?).

**What it can't do**: one voice (on a PC), no timbre, no volume; no loops; lengths only as 1/n; the queue's 32 notes; ties only by dots.

## 3. Other dialects: what is worth taking

| From | Idea | Taken as |
| --- | --- | --- |
| MSX BASIC | `PLAY a$,b$,c$`: three voices, synced at the statement's end; `V` volume; `S` `M` the hardware envelope's shape and period | tracks; `V` |
| Japanese MML (MCK/PPMCK for the NES, PMD and MUCOM88 for the PC-88/98, FM drivers) | a track letter at the line's start (`A`, `ABC` for several) | `A:` `ABC:` |
| | `[ ... ]n` loops, `/` or `:` to leave on the last pass | `[ : ]n` |
| | `@n` an instrument; `@v` `@q` its parameters | `@n`, `@"NAME"`, `@D` `@G` `@W` |
| | `l` the length, `q` the gate in eighths of the note, `v` the volume | `L`, `Q`, `V` |
| | `^` tie (length added), `&` slur (no new attack) | `^`, `&` |
| | macros (`!A` or `$A` defined once, used anywhere) | `$NAME` |
| | `D` detune, `{c g}` portamento, `K` transpose, `%n` length in ticks | `@D`, `&` with a glide, `K`, `%n` |
| modern MML (ppmck, ctrmml) | `#TITLE`, `#OCTAVE-REV` and other lines of settings | `#` lines |

## 4. run64's MML

### What is better, in short

| | BASIC 7 | GW-BASIC | run64 MML |
| --- | --- | --- | --- |
| voices | 3, interleaved in one string | 1 | tracks `A`-`P`, a line each; voices taken as needed from every SID (3 to 24) |
| sounds | 10 envelopes | none | KLANG's instruments (`@n` GM.IN64, `@"NAME"`), layers and chains; KLING's effects (`*n`) |
| repeats | none | substrings | loops `[ : ]n`, macros `$NAME` |
| lengths | W H Q I S, a dot | 1/n, dots | 1/n of 96 ticks a quarter (triplets, quintuplets), `{ }` tuplets, ties `^`, slurs `&`, `%n` |
| tempo | 19.22/n s steps | 32-255 bpm | 20-300 bpm, exact on PAL and NTSC (MIDIPLAY's timing) |
| articulation | none | MN ML MS | gate `Q1`-`Q8`, volume `V`, detune, glide, vibrato |
| mistakes | ?SYNTAX ERROR | Illegal function call | `12:7 ?BAR 3 IS 7/8` (line:column), bars `|` checked |
| while playing | the program waits | MB, 32 notes | the whole tune on the IRQ, from BASIC, the languages, any program |
| files | none | none | `.MML` text; `.MID` out; MIDIPLAY plays `.MML` |
| old tunes | | | `!G` and `!7` play GW-BASIC and BASIC 7 strings |

### The grammar

Case does not matter; spaces and line ends are ignored except as below. A number is decimal; `n` below.

| Text | Meaning | Default |
| --- | --- | --- |
| `A:` .. `P:`, `ABC:` (line start) | the tracks the line's notes go to (a track is a MIDI channel, A = 1); a line without one goes on with the last; the first lines: track A | A |
| `C D E F G A B` | a note; then `#` or `+` sharp, `-` flat, `=` natural (against `#KEY`); then a length, dots, `^` ties | |
| `R`, `P` | a rest; length as a note's | |
| `Nn` | a note by MIDI number (60: middle C); in a kit, the drum | |
| `(CEG)` | a chord: the notes together, one length (`(CEG)2.`) | |
| `{CDE}4` | a tuplet: the notes share the length | |
| length | `1` `2` `4` `8` `16` `32` `64`, `3` `6` `12` `24` `48` (triplets), any n dividing 384; `%n` ticks | |
| `.` | × 3/2, a second dot × 7/4 | |
| `^len` | tie: `C4^16` | |
| `&` | slur to the next note: no new attack (the instrument's glide if it has one: portamento) | |
| `Ln` | the length | 4 |
| `On`, `<`, `>` | the octave (O4: middle C to B, scientific pitch), down, up | 4 |
| `Kn` | transpose, semitones, signed (`K-2`) | 0 |
| `Tn` | tempo, quarters a minute; for every track, from that moment (as MIDI's) | 120 |
| `Qn` | the gate: n/8 of the length sounds; `MN` `ML` `MS` mean Q7 Q8 Q6 | 7 |
| `Vn` | the volume 0-15 (the note's sustain scaled: the SID has no level per voice) | 15 |
| `Un` | the SID's master volume 0-15 | 15 |
| `@n`, `@"NAME"` | the instrument: GM program 0-127 through the library's bank 0; or by its name in the library (the first that starts so) | 0 |
| `@Bn`, `@Kn` | bank n (then `@n`); drum kit n (the notes are its keys) | |
| `@Dn` `@Gn` `@Wn` `@Sn` | the instrument's detune, glide frames, vibrato (depth, speed), the SID it plays on (stereo on a U64), for this track | the instrument's |
| `*n` | KLING effect n of the `#SFX` table, for the current length | |
| `[ ... ]n` | repeat n times (2); `:` inside: the last pass ends there; nested 4 deep | |
| `$NAME=...` (line start) | a macro, to the line's end; used as `$NAME` (ends at a space or a sign); from BASIC also a string variable (`$A`: A$) | |
| `|` | a bar line: the bar must be `#TIME` long (the first may be a pickup) | |
| `;` | a comment to the line's end | |
| `#TITLE "..."`, `#TIME 3/4`, `#KEY G` / `#KEY -3`, `#LIB "NAME.IN64"`, `#SFX "NAME.SN64"` (line start) | the settings | 4/4, C, GM.IN64 (`NAME.IN64` beside `NAME.MML` first, as MIDIPLAY) |
| `!G`, `!7` (text start) | the rest of the text is GW-BASIC's or BASIC 7's (below) | |

**Compatibility.** `!G`: GW-BASIC's letters as they are; `O` one higher if its middle C is in octave 3 (?), `N` 1-84 as GW's, `MF` `MB` taken, `X`+VARPTR$ read from BASIC's string. `!7`: `V1`-`V3` become tracks A-C, `T` an envelope (ENVELOPE's slots, as instruments made from their ADSR and waveform), `#` `$` and W H Q I S before the note, `U` `X`, `M` a sync of the three tracks (their ends padded with rests to the longest). Explicit, not guessed: `$A` is a macro here and A flat in BASIC 7, `T`, `V` and `Q` mean other things. Without a mark, plain GW strings mostly play right already (only the octave may differ).

**Errors**, the first one stops the compile, the cursor put on it: `?LINE:COL WHAT`, e.g. `3:14 ?] WITHOUT [`, `5:2 ?NO INSTRUMENT "PIANX"`, `9:30 ?BAR 4 IS 5/4`, `2:8 ?NO MACRO $RIFF`. A bar error is a warning in the app (the tune still plays).

### Timing

| | |
| --- | --- |
| ticks | 96 a quarter (384 a whole): 1/n exact for n = 1-64 and the triplets 3-48; a sixty-fourth 6 ticks |
| tempo | kept as µs a quarter (MIDI's), so MIDIPLAY's counting plays it: exact on PAL and NTSC, gates at a quarter frame ([MIDI.md](MIDI.md#timing-027)) |
| the small player (BASIC, languages) | the same counting a frame, gates to a frame (no CIA slots): 20 ms PAL, 17 NTSC |
| gate | `Q`: the note off at n/8 of the length (at least a tick); `&` no note off |

### Voices

A track is a channel: its notes take voices as MIDIPLAY's do (`common/instr.inc`: the voice of the same channel and key, else the one released longest ago, else the oldest), on every voice of every SID found (`sidfind.inc`: 3 a SID, up to 8 SIDs, 24 voices, as DEEPNOTE). So chords, layered and chained instruments need no voice numbers; `@S` pins a track to a SID. A `*n` effect takes a free voice for its length, through `src/sound.s`'s driver, and the engine leaves that voice alone meanwhile. Up to 16 tracks: more than voices is fine (notes are cut as in MIDIPLAY, counted by its cut counter).

### Compiled, not interpreted

The text is compiled once, then played. Why: errors before a note sounds, with their place; bars checked; the IRQ only reads bytes (cheap with 24 voices); loops kept, so a drum pattern repeated 64 times costs its bytes once; the same bytes for MIDIPLAY, the small player and `.MID`.

**The bytes are MIDIPLAY's compact form** ([MIDI.md](MIDI.md#memory-since-005): a wait and a note on or off, the escapes `$FF K`), at 96 ticks a quarter, a stream a track, with these escapes added:

| Escape | Meaning |
| --- | --- |
| `$16 n` / `$17` / `$18` | a loop of n passes / leave on its last pass / its end (a stack of 4 a track: 3 bytes each) |
| `$19 v` | the volume (V) |
| `$1A i` | the library's instrument i itself (`@"NAME"`: one the banks do not reach) |
| `$1B d`, `$1C g`, `$1D w`, `$1E s` | detune, glide, vibrato, the SID |
| `$1F n` | KLING effect n |
| `$20 u` | the master volume |

Macros, ties, tuplets, transposes, the key and the gate are gone after the compile (unrolled into notes and waits). The bytes go to `.MID` (type 1, a track for each, TPQ 96, loops unrolled) in about 300 bytes of code.

### Where it lives, and sizes (guesses)

| Part | What | Where | About |
| --- | --- | --- | --- |
| `tools/mml.py` | the compiler on the PC: `.MML` → `.MID` and the compact form; the tests | the host | 500 lines |
| the compiler (`common/mml.inc`) | text → compact form, the errors | in the app; MIDIPLAY's overlay; the small player | 1.8 KB + 0.3 KB tables |
| MIDIPLAY's escapes | loops, volume, instrument, detune ... | MIDIPLAY's TABLES (325 left: tight) | 250 + 144 BSS |
| **the small player**, `MML64` | the compiler, a player, a cut instrument engine (no layers, chains or slots; 1-2 SIDs), the BASIC wedge | EDITOR $C000-$CBFF (3 KB; free under BASIC and the languages) | 3 KB |
| its data | the compact form, the song's instruments (only those it uses, copied from the library: 16 bytes each and their wave rows) | the caller's: BASIC's under its ROM ($A000-$BFFF, the IRQ switches it out), a language's own memory | 2-6 KB |
| the app | below | its own program | MIDIPLAY's size and an editor: 20-24 KB |

**Not in xdos64's library**: it has 1555 bytes left ([ROOM.md](ROOM.md)), taken by the clipboard and the file API; a 3 KB part that only music programs need belongs on the disk (and in the REU once loaded, as CHOOSE is).

### The ways in

| From | How |
| --- | --- |
| **the app** (name open, below) | the editor and player: the MML at the left, 40 columns (txed64's keys); PLAY from the cursor or the start, STOP, the note being played lit in the text; a track a row at the right (its instrument, its note), MIDIPLAY's piano keyboard and scopes; the C64's keys as a piano (KLANG's) typing notes at the cursor (step entry, the length L); OPEN, SAVE `.MML`, MIDI (saves `.MID`), LIB, QUIT; an error puts the cursor on its place. [GUI.md](GUI.md): the toggles (LOOP, SOLO a track) one lit button, SHIFT+RETURN the pop-up |
| **MIDIPLAY** | opens `.MML` as `.MID` (the compiler an overlay at $C000, where its chooser goes) |
| **BASIC** | `SYS` to `MML64` once; then `PLAY "..."` (a wedge on IGONE) in the background; `PLAY STOP`, `PLAY WAIT`; `PLAY(0)`: still playing? `!G` and `!7` strings |
| **the languages** | FORTRAN `CALL PLAY('T100 CDE')`, COBOL `CALL "PLAY" USING T`, APL `⎕PLAY 'CDE'`; `PLAY('')` stops; `MML64` loaded at the first call (they leave $C000 alone) |
| **a program** | `mml_load` (text in memory, a buffer), `mml_play`, `mml_stop`, `mml_frame` (from the raster IRQ), `mml_busy`, `mml_err` (line, column, text): JSRs into `MML64` |

### In order

| Step | What | Size |
| --- | --- | --- |
| **1** | `tools/mml.py` and this grammar: `.MML` → `.MID` at build time; the example tunes on the MIDI disk, played by MIDIPLAY as it is. The language settled on the PC, where trying is cheap | host only |
| 2 | the 6502 compiler; MIDIPLAY opens `.MML` (overlay; its escapes); Bench claims `.MML` for it, E edits in txed64 | 2.4 KB overlay, 0.4 KB in MIDIPLAY |
| 3 | the app: edit, hear, see, errors in place, `.MID` out | 20-24 KB |
| 4 | `MML64`: the BASIC wedge, the languages' `PLAY`, the program API | 3 KB |
| 5 | `!G` and `!7`; KLING effects `*n`; 24 voices (with MIDIPLAY's 8 SIDs) | 0.5 KB in the compiler |

### Examples (public domain)

Ode to Joy (Beethoven), one track:

```
#TITLE "ODE TO JOY"
T112 @0 O4 L4
EEFG|GFED|CCDE|E.D8D2|EEFG|GFED|CCDE|D.C8C2|
```

Frère Jacques as a round, three tracks, one macro:

```
#TITLE "FRERE JACQUES"
$FJ=[CDEC|]2 [EFG2|]2 [G8A8G8F8EC|]2 [C<G>C2|]2
A: T100 @73 O5 $FJ $FJ          ; flute
B: @71 O4 R1R1 $FJ $FJ          ; clarinet, two bars later
C: @32 O3 R1R1R1R1 $FJ          ; bass
```

Bach's Minuet in G (BWV Anh. 114, Petzold), the first eight bars, the bass simplified:

```
#TITLE "MINUET IN G"
#TIME 3/4
#KEY G
A: T120 @6 O5 D4 <G8A8B8>C8 | D4 <G4G4> | E4 C8D8E8F8 | G4 <G4G4> |
   C4 D8C8<B8A8> | <B4> C8<B8A8G8> | <F4 G8A8B8G8> | <A2.> |
B: @32 O3 Q8 (GB)2 A4 | B2. | >C2.< | B2. | A2. | G2. | D4 B4 G4 | D2. |
```

A drum loop and a bass line, loops and a kit:

```
#TITLE "BEAT"
$K=N36 $S=N38 $H=N42
J: T128 @K0 L8 [ $K$H$S$H $K$K$S$H | ]8
A: @38 O2 L8 Q5 [ [C C >C< C]2 | [<A#> A# >A#< A#]2 | ]2
```

### Open questions

| Question | Recommended |
| --- | --- |
| The app's name | **KLONG**, beside KLING and KLANG (files `.MML`); or TUNE |
| Octaves: scientific (O4 middle C, as MIDIPLAY's `C-4`) or GW-BASIC's numbers | scientific; `!G` shifts GW's |
| Old strings: marked (`!G`, `!7`) or guessed | marked: `$`, `T`, `V`, `Q` mean different things, a guess would be wrong quietly |
| Step 1 on the PC (`tools/mml.py`) before any 6502 code | yes: the grammar tried on real tunes first, the disk gets tunes at once |
| A wrong bar: an error or a warning | a warning in the app and from BASIC; an error in `tools/mml.py --strict` |
