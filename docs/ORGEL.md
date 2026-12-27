# ORGEL: the C64 as a live instrument (0.02: steps 1 to 4 built, and drums)

The user (2026-12-21): "a new ORGEL app for interactive playing - turns your c64 into a live instrument", with "good quality output and use of all sids", "various keyboard arrangemets: 1) long piano (like it is now in klang), 2) stacked (like organ) - two instuments on two keyboards, a key to couple them together, 3) some other exotic but useful: accordeon basses, janko ...", and "include simple arpegiator and sequencer, like on real synth".

**What it is**: KLANG makes the sounds ([KLANG.md](KLANG.md)); ORGEL plays them. A player's app: quick to start, the keyboard the instrument, the screen showing what is held and how it is set, everything on one key. *Orgel* is the German word for the organ.

## Sound: every SID, played well

- **Every SID found**, as DEEPNOTE finds them (1 to 8 on an Ultimate 64: 3 to 24 voices, [DEEPNOTE.md](DEEPNOTE.md#finding-the-sids)); each manual given SIDs of its own, or all of them shared. On the U64 the SIDs' left and right placement used for stereo: the lower manual left, the upper right, or a sound spread across both.
- **Clean notes**: `common/instr.inc`'s hard restart and voice allocation, the filter set per SID, KLANG's layers and chains; **UNISON**, one toggle: a held note on a voice of each SID, detuned a little, for a fat sound.
- **Low delay**: the keyboard read four times a frame on CIA 1's timer (as MIDIPLAY writes its gates at eighths of a frame, [MIDI.md](MIDI.md#timing-027)), so a key sounds within 5 ms, not 20.
- **Expression**: sustain on **SHIFT LOCK** (so no layout uses SHIFT); the 1351 mouse or paddles as a pitch bend and a modulation wheel (the SID's POT lines); volume per manual.
- **Sounds**: KLANG's libraries (`.IN64`), an instrument per manual; organ sounds built as KLANG's layers (a voice per footage: 16', 8', 4', 2 2/3'), with drawbar-like levels and a vibrato.

## Keyboards

The C64's keyboard is four rows of about 10-12 keys. A layout says what each key plays; F1 cycles them, and the screen draws the C64's keys (as KEYCAPS does) with each key's note on it, lit while held.

| Layout | The rows | Good for |
| --- | --- | --- |
| **PIANO** | KLANG's: Z S X D C ... and Q 2 W 3 E R ..., one long keyboard of about two and a half octaves | melodies, as now in KLANG |
| **ORGAN** (MANUALS until 0.85) | two keyboards stacked, as an organ's: the lower (Z row with A row's black keys) and the upper (Q row with the number row's), each its own instrument, octave and SIDs; **COUPLE**, one toggle, plays the upper's sound with the lower too; a split point instead of two rows (keys left of it the bass) | an organ, a bass and a lead, two sounds at once |
| **BASSES** | an accordion's buttons (the Stradella system): columns in fifths (... Eb Bb F C G D A E ...), the rows a bass note and the major, minor and seventh chord on it; with the right SHIFT its counter-bass (the third) and the diminished; FROM moves the columns; the whole keyboard, no split | a whole chord on one key: a waltz or a polka with one hand |
| **JANKO** | rows of whole tones, a semitone apart (the Jankó keyboard's idea): every scale and chord has the same shape in every key | learning and playing in any key with one fingering |
| **HARMONY** (ISOMORPHIC in the design) | a harmonic table: across a fifth, up a third, so a triad is three neighbouring keys | chords by shape; a grid player's layout |

**What the keyboard can see**: the C64's key matrix shows a phantom key when three held keys make an L (two in a row, two in a column, [KLANG.md](KLANG.md#chords-on-two-sids-013)). Some chords therefore sound a note not played. `tools/layouts.py` has the layouts' tables and finds the phantoms of their common chords (`make` checks that ORGEL's are the same): in JANKO and HARMONY every triad and seventh chord can be played without one, in BASSES every bass with every chord, the right SHIFT too. A phantom on a key that plays nothing is harmless.

## The arpeggiator

On one manual (or both, coupled): held keys played one after another.

- **Modes**: UP, DOWN, UP+DOWN, AS PLAYED, RANDOM, CHORD (all at once, retriggered); **range** 1-3 octaves; **rate** 1/4 to 1/32 and triplets, from the tempo; **gate** short to tied.
- **The voices' lights** (row 2, `status`), a dot a voice: empty free, green a held note's own, cyan its layers, UNISON's or HARMONIC's bars (they give way), grey let go. After them a red box while the synth is full: every voice a manual may take is a held note's own, so a new note would cut one (HOLD's keys start none then).
- **The mixer** (the row above the tabs; `cmds/orgelmix.inc`): SYNTH (what you play), ARP (the arpeggiator and the sequencer), DRUMS, a slider each, its knob on a groove (grey: muted): drag it, `+` and `-` or the wheel; a click on the name mutes, another brings it back. Seven levels, about 3 dB a step, the last silent; kept in each setup. The SID has one volume a chip, so each SID follows the loudest thing it plays, and the softer ones get less sustain, or, dying away by themselves (plucked, drums), a shorter attack (the gate off after 5-15 ms). Their timbre may change a little; SIDs of their own (SIDS) avoid it.
- **HOLD**, one toggle: the notes keep playing after the keys are let go; a new chord replaces them. **Without ARP** each key (or a click on the piano) puts its note on, and again off (`latch`; the user: "a toggle mode ... so keys toggle notes on and off"); HOLD off or RUN/STOP lets all go. Meanwhile SUSTAIN, a real pedal, does nothing. Not while REC is on. No voice left for a key: it does nothing (`v_full`); COUPLE's second note, a chord's others, stay silent then.
- On a separate SID's voice where there is one, so it never takes the other manual's voices.

## The sequencer

As on a small synth's step sequencer:

- **16 steps** (up to 64), a note or a rest or a tie each; **8 patterns**, chained into a song.
- **Recorded by playing**: in step time (a key a step, SPACE a rest) or live against the click; edited on a grid of the steps.
- **Played** in a loop at the tempo (40-240 bpm), with SWING; **transposed live**: while it plays, a key on the lower manual moves the whole pattern to that note, so a one-finger bass line plays the song.
- **The meter**, each pattern's own (METER on the SEQ page: 4/4, 3/4, 2/4, 5/4, 6/8, 7/8, 9/8, 12/8): the grid shows a line before each bar and the beats in grey, at any RATE (7/8 as 2+2+3). It counts nothing by itself: LENGTH says when a pattern ends, and C= with + or - on it goes a bar at a time. In the file it is bits 4 to 6 of the song's first eight bytes, so older files are 4/4.
- **Saved** with the setup (below); later out as MML text ([MML.md](MML.md)) or a `.MID`.

## The screen

```
ORGEL  ORGAN ==========================o
 PLAY  ARP  SEQ  SOUND
 UPPER  STRINGS     OCT 4   SID 2 3   R
 LOWER  ORGAN 16'8' OCT 3   SID 1     L
 [the C64's keys, each with its note]
   Cmaj7   (C E G B held)
 COUPLE  UNISON  HOLD  TEMPO 120
 4 SIDS  12 VOICES            PAL 64U
```

- **Tabs** (row 1): PLAY (the keys and what is held), ARP, SEQ (the steps), SOUND (each manual's instrument, SIDs, octave, volume). On every tab the keyboard plays.
- **SOUND's list** (0.02; 0.03: a close box at its top left, back as CTRL): a bank of 16, its letters above it, as [MIDIPLAY's](MIDI.md): `K11` is sound 11 of bank K. + and - (the wheel, over the list) the next sound, SHIFT + + and - or a click on a letter another bank, the same place in it. The two rows of keys are one lower on this page.
- **The chord held is named** (`common/chordname.inc`, shared with LESSONS: [LESSONS.md](LESSONS.md#the-musical-objects)), with the notes.
- **Setups**: the layout, the manuals' sounds, the arpeggiator, the sequencer's patterns, saved together as one file (`.ORG64`), ten kept on number keys with C= held (C= + 1 ... C= + 0).

## Built on what we have, and what is new

| Need | From | State |
| --- | --- | --- |
| instruments, voices, hard restart, layers, chains | `instr.inc`, KLANG's libraries | built |
| every SID found | DEEPNOTE (up to 8), `sidfind.inc` (2) | built; `sidfind.inc` to find them all, and `instr.inc`'s tables made longer for 24 voices (KLANG's "More SIDs" note) |
| the key matrix read, the keys and the piano drawn | KLANG (0.31), KEYCAPS | built; to be made one shared module, read on the timer |
| exact timing | MIDIPLAY | built |
| the screen, tabs, toggles, the mouse | GUI.md, `frame.inc` | built |
| **new**: the layouts' tables and `tools/layouts.py` | | 0.5 KB |
| **new**: the chord recognizer (shared with LESSONS) | | 0.8 KB |
| **new**: the arpeggiator | | 0.6 KB |
| **new**: the step sequencer and its grid (shared with LESSONS's GRID and the drum app) | | 1.5 KB |

About 16-20 KB with one instrument library, so a plain C64 runs it (one SID, three voices: ORGAN then shares the three).

## In order

| Step | What |
| --- | --- |
| 1 (built, 0.01) | PIANO and ORGAN, COUPLE, every SID, UNISON, sustain on SHIFT LOCK; the keys read on the timer; setups saved |
| 2 (built, 0.01) | the arpeggiator; the chord named |
| 3 (built, 0.01) | the sequencer: step time, patterns, live transpose, chains |
| 4 (built, 0.01) | BASSES, JANKO, HARMONY, with their phantom tables |
| 5 (delayed: the user, 2026-12-25) | pitch bend and modulation from the mouse or paddles; out as MML and `.MID` |

## Step 1 as built

`cmds/orgel.s`, `cmds/orgel.cfg`; `ORGEL.R64`, 94 blocks (23.6 KB; with step 2 below). The pianos: `common/piano.inc` (KLANG's drawing, two keyboards, the letters on the keys; KLANG and CARDS keep their own yet). The engine: `common/instr.inc` with `INSTR_LIVE` and `INSTR_CHIPS = 8` (its header; without them every program assembles as before).

| Memory | |
| --- | --- |
| $0801-$2FFF | code: the tick, the engine, the picture |
| $3000-$37FF | the font; the file API's switch |
| $3800-$39FF | the start's code, then the piano's 64 characters |
| $3A00-$3FFF | files, texts; $3D00 the splits' blank character; the pointer |
| $4000-$97FF | tables, the chooser, the arpeggiator, the sequencer, variables |
| $9F00-$BFFF | the library (8.25 KB; 10 KB before the mixer; BASIC's ROM is out) |
| $C000-$CBFF | EDITOR: the engine's and the keys' variables (letter E) |

**The tick**: CIA 1's timer A, 200 a second on PAL and NTSC. It reads the keys, writes a new note's gate at once (a free voice needs no hard restart: `live_on`), then does a frame's work for a quarter of the voices; the raster's splits come in between. Measured in VICE, 40 notes, from the key to the gate: 2.5 to 7.8 ms, **5 to 5.7 on average** (1, 4 and 8 SIDs, PAL and NTSC); a tick is 0.6 to 1.2 ms of its 5, with a new note up to 4. More keys in one tick: the next is lost (their frame 5 ms late), no note is.

**Voices**: voice *v* on SID *v* mod *n*, so notes alternate between the SIDs. A new note takes a free voice of its manual's SIDs, else one let go, else one held by the pedal, else a layer, else the oldest. A voice let go rests two frames after its release; when none is free, the longest let go is cut (after 0.2 s) so that one is ready.

**Keys**: F1, F2 the layout (from another page: to PLAY first); ← to PLAY; F3 the page; CTRL the sounds' list from any page, and back to it (from SEQ: the sound the sequencer plays); RETURN the list, back to PLAY; F5 COUPLE; F7 UNISON; SHIFT LOCK the pedal; SPACE the sequencer on and off, SHIFT + SPACE the drums, C= + SPACE both; RUN/STOP silence; CRSR the fields (C=: big steps); `+` `-` the chosen value a step too (a sound: with the right SHIFT a bank); the wheel the value under the pointer; C= + L SLIDE; C= + 1-0 the setups, C= + K keeps one; C= + O, S the files; C= + Q quits (RUN/STOP does not, the user's wish: it silences, on every page, or cancels a question, a dialog, KEEP). The mouse does all of it and plays the pianos; joystick 2 as CRSR.

**A setup** is 32 bytes: 0 the layout, 1 flags (1 COUPLE, 2 UNISON), 2 the split, 4-7 the lower manual (sound, octave, volume, SIDs a bit each), 12-15 the upper, 20-25 the arpeggiator, 26-31 the sequencer, 8-10 the drums (rhythm, fill, start), 16-18 the mixer (SYNTH, ARP, DRUMS: 0 full to 6 silent, + 8 muted). **An `.ORG64` file** (USR, 960 bytes; `ORG1` and `ORG2`, before 0.86, do not open; `.ORG` until the sequencer: the user, "make .org files .org64"): `ORG3`, 10 (the setups), the setup taken, the pattern shown, 1 (0 before 0.85: with `GM.IN64`, its sounds from 128 take their new numbers as it opens, `org_new`), the library's name (16), what plays, the eight, then the song (16), the patterns' lengths (8), the patterns (8 of 64). `ORG1`, 312 bytes without the last three, opens too (rename it).

Chosen on the way:

- COUPLE is an organ's: a key of the lower manual takes the upper's same key down with it (its sound, its octave); in PIANO, not split, it puts a second sound (WITH) on every key.
- UNISON: one more voice on each other SID of the manual, about 6 cents apart; with one SID a second voice on it. It never takes a held note's voice.
- Each manual has its set of SIDs: ORGAN starts with the lower on the odd ones, the upper on the even; a set with none there means all.
- The split (PIANO) is a field, LEFT OF a key; the left hand has the lower manual's settings.
- Each layout keeps its own setting when F1 leaves it; only what KEEP put in a setup is asked about before quitting.
- **Phantom keys**: a key that completes a rectangle in the matrix is played when it sounds well with the others, else held back when its rival sounds better; F keys, RUN/STOP and SHIFT LOCK are never taken from a chord.

Known limits: a phantom that is consonant sounds as well; with SHIFT LOCK down, a second key of its row and one of its column (Z, S, 3, W, E, 4 with V, N, X, `,` or `/`) are doubtful the same way; a manual softer than another on the same SID is made softer by its sustain level only (the SID has one volume); a filter is a SID's, the last note's; the mouse plays one manual, without COUPLE.

## Step 2 as built

**The arpeggiator** (page ARP; C= + A on and off, C= + H HOLD): PLAYS (UPPER, LOWER, BOTH), ORDER (UP, DOWN, UP+DOWN, AS PLAYED, RANDOM, CHORD), OCTAVES 1-3, RATE 1/4 to 1/32 and triplets, GATE 10% to 90% or TIED, TEMPO 40-240. In a setup: flags 4 ARP, 8 HOLD; bytes 20-25 the six in that order (from 0; TEMPO 0: a file without them, the defaults). Setup 6 has one on: the lower manual a held bass, the upper a lead.

- **Time**: every tick adds tempo x rate, a step at 24000, so the tempo is exact and a lost tick is not lost to it. Measured in VICE (PAL and NTSC, 1 and 4 SIDs, 30-40 steps): the gates within 3 ms of the beat, 4 ms at steps of 36 ms.
- **Voices**: a voice let go needs up to 60 ms before it sounds without delay, so tails are cut that long before the next step when no voice is ready (`arp_ready`).
- **SIDs**: on one manual of two, it plays on the SIDs the other has not; when both have all, the last SID is its own. The SIDS digits show it.

Chosen: BOTH is one arpeggio a manual on one clock (with COUPLE they go together); the first key sounds at once, a new chord under HOLD at the next step; the pedal does not hold an arpeggio; RUN/STOP ends it; F1 or a setup without ARP ends it, one with it takes it on; ten notes a manual.

**The chord** held is named on PLAY and ARP (`common/chordname.inc`) when it has not changed for 5 frames: keys down, notes the pedal or HOLD keeps; three notes at least, `?` for none known.

**Memory**: 101 blocks (25.5 KB). The search for the SIDs, the piano's characters and the built-in setups are now run or read once from the library's place (segment ONCE, loaded where the variables are).

Known limits: on one SID CHORD of three notes is clean at steps of 125 ms, late and uneven at 62 ms (each voice restarts); CHORD can cost a tick a step, so a key pressed just then may sound 5 ms later.

## Step 3 as built

**The sequencer** (page SEQ; `cmds/orgelseq.inc`): 8 patterns of 1 to 64 steps, one voice, a song of up to 64 of them (the user: "allow for longer song"; the row shows 16, and the number of the place chosen or playing; C= + CRSR eight on). C= + P plays from the start and stops, C= + R records.

- **Steps**: a byte each: 0 a rest, 1 a tie, else the note. The patterns and the song are the file's, the same for all setups; how they are played is the setup's (bytes 26-31): PLAYS (its manual), RATE, GATE, SWING (50% to 75%), LOOP (the pattern or the song), KEYS (PLAY, or TRANSP: a key of that manual moves the pattern to its note and does not sound; the start with two manuals). TEMPO is the arpeggiator's.
- **Recorded**: stopped, a step a key, SPACE a rest, `=` a tie, DEL one back; playing, at the step nearest. On the page `+` and `-` move a note, SHIFT an octave.
- **Time**: as the arpeggiator's; one begun while the sequencer plays joins its beat, and starting the sequencer starts it again with it. Measured in VICE (PAL and NTSC, 1 and 4 SIDs): the gates within 0.6 ms of the beat at steps of 125 ms, 2.5 ms at 56 ms. **Steps under about 50 ms** (1/32 above 150, 1/32T above 100) are uneven, up to 12 ms off: a voice needs 60 ms from its end to its next start.

Chosen: the clock does not click while recording; no copying of a pattern yet. **Memory**: 114 blocks (29 KB); left about 4 KB below the library, 1 KB in the main code.

### The drums

An organ's drum box (0.02, release 0.85; the user: "a drum machine in the style of old drum machines on organs"; `cmds/orgeldrum.inc`). C= + D on and off, C= + F a fill at the end of this bar; the page DRUMS (F3) picks one of twenty rhythms, two bars each:

ROCK, DISCO, BREAKBEAT, FUNK · BALLAD (12/8), SWING, MARCH, CHARLESTON · WALTZ, POLKA, GALLOP, GIGUE · TANGO, RUMBA, SAMBA, BOSSA NOVA · CHA CHA, REGGAE, BALKAN (7/8: 2+2+3), ARABIC (maqsum).

- **FILL**: OFF, or every 4 or 8 bars, a cymbal after it. **START**: NOW, or KEY: with the first key played (an organ's synchro start). The tempo is the arpeggiator's and the sequencer's.
- **Together**: started while the sequencer plays, the drums come in where its pattern begins; C= + P starts both; an arpeggio joins their beat. All saved in each setup (bytes 8-10, 0 in older files: ROCK).
- **Voices of their own**: one SID, one voice (two left to play); two SIDs or more, two, on the last two. So a hit is never late or taken from a chord. With one voice a rhythm's first lane goes before its second.
- **Fifteen drums, not the library's**: shaped 200 times a second: a click of noise, then a falling tone (kick, toms, congas) or noise (snare, brush, clap, hats, cymbals); measured from a recording, a hit within 5 ms.
- **Room**: 2.9 KB more. To fit, the file chooser lists 128 files (144 before), as MIDIPLAY's.

### The examples

Fourteen `.ORG64` files in MUSIC (the user: "add more example for orgel, with fun sequences"), our own, written as notes in `tools/orgel_sets.py`; each 8 patterns and a song. C= + O opens one, C= + P plays.

| File | |
| --- | --- |
| ACID | sixteenths in A, made to slide |
| BERLIN | long rows in E, of 16, 12, 10 and 14 steps |
| BOOGIE | twelve bars in C, swung |
| FUNK | a clavinet and its gaps |
| SEVEN | seven eighths, a dance in D |
| FAIR | a waltz for a merry-go-round |
| ARCADE | broken chords of an old game |
| RAIN | few notes, in rows of 23, 19 and 29 |
| BALKAN | seven eighths, 2+2+3, a brass band in D |
| ARABIC | a caravan in D (hijaz: a low second, a high third) |
| GIGUE | twelve eighths to the bar, in G |
| BREAKBEAT | a deep bass and chopped chords in F minor |
| WALTZ | in A minor, bass and chord, then its tune |
| REGGAE | a round bass in A minor that leaves holes |

Each has a rhythm that suits it (C= + D). C= + 1 to 0 mean the same in each: 1, 2 the song, the lower keys move it, the upper play over it; 3 with an arpeggio of the chord you hold; 4 the whole keyboard over it; 5 one pattern, sliding; 6 short and fat; 7 HARMONY's chords over it; 8 the pattern above, your bass below; 9 HARMONY with an arpeggio; 0 one keyboard with two sounds.

## Step 4 as built

`cmds/orgellay.inc`: 43 keys, the four rows; F1 goes on to **BASSES**, **JANKO** and **HARMONY**. The screen has the C64's keys in place of the pianos, each a cap with its note and the key's letter under it: cyan held, green the same note sounding from elsewhere (the pedal, another key, the arpeggiator, the sequencer), dark the black notes (BASSES: C, as an accordion marks it). A click plays a key.

- **BASSES**: ten columns, a fifth apart, from FROM (a field; G# at the start, so C is the fifth). The bass row plays the lower manual (BASS), the three chord rows the upper (CHORD), a chord's notes kept within the octave from G to F# so that chords change smoothly; the seventh is without its fifth, as an accordion's. The right SHIFT: 7TH plays the diminished chord, BASS the third above. Setup 7, ACCORD, is one.
- **JANKO**: two semitones a key along a row; S, up right of Z, is one more. **HARMONY**: a fifth along a row, a major third up right, a minor third up left: Z S X is C major, S X D E minor.
- **COUPLE**: BASSES, the chords' sound with each bass; the other two, a second sound (WITH) on every key.
- **The same note on two keys** (JANKO has most of its twice) ends when the last is let go, in every layout.
- A chord's key gives the arpeggiator its three notes; the sequencer records its root.

**SLIDE** (C= + L or its button; the user: "add slide on/off button, like one on synths"): each note begins at the pitch of the one before it on its manual and slides to its own in 120 ms (6 frames), whether or not that one is still held; the notes of a chord (within 40 ms) all slide from the note before the chord. The arpeggiator and the sequencer slide too, each on its own. A sound's own glide goes before it; SPACE forgets the note before. In a setup: flag 16. `INSTR_SLIDE` in `common/instr.inc`.

**The staff** (`common/staff.inc`, shared with MIDIPLAY; `cmds/orgelstaff.inc`; the user: "it needn't be very wide, but it likely tall. just do the noteheads"): treble and bass at the right of PLAY's and ARP's fields, 24 x 63 pixels in sprites 0-2 ($3A00), a line every 4 pixels, middle C in the middle, B-1 to D-6; a note beyond is moved by octaves, with an 8. The notes are the pianos' lit ones, so also the pedal's, the arpeggiator's and the sequencer's. Two heads a step apart stand side by side; two sharps that close touch. Made in the file list's memory, only when the notes change.

Known limit: HELD, on the status line, leaves out what is more than five octaves above its lowest key (HARMONY's last keys at the right). **Memory**: 121 blocks (30.6 KB); left then about 2 KB below the library, 0.8 KB in the main code; since the drum machine and CTRL (2026-12-26) a few bytes in each: the next addition needs room made first. The mixer took it from the library: up to 8.25 KB now ($9F00; HARMONIC's tables grew under BASIC's ROM).

## Decisions (the user, 2026-12-25)

| Question | Decided |
| --- | --- |
| The sustain pedal | **SHIFT LOCK** ("shift lock for sustain"): down, the notes let go go on sounding; up, they are released |
| BASSES | **the whole keyboard as basses**, not split ("accordion basses not split, just basses"); a melody over it comes from the sequencer |
| The piano | **as KLANG's** ("keyboard: as is, but perhaps improve the look a bit"): KLANG 0.31's drawing ([KLANG.md](KLANG.md#the-pianos-picture-031)), shared |
