# LESSONS: music theory to play with (designed, decided; nothing built)

The user (2026-12-21): "i would like to make a series of musical lessons in a form of a series fo commodore 64 programs. the lessons would teach musical concepts, theory, with practical examples and interactivity for the user, to try out the things learned." The starting point is the user's notes from a conversation with another assistant (`C64 Music Curriculum.docx`): its lesson outline and teaching ideas are taken up here, in our own words and on our own parts; its file format, scripts and BASIC example are not (below, [What we leave out](#what-we-leave-out)).

**For whom**: someone with a good ear who has not studied theory. They already hear a fifth's calm and a tritone's edge; the lessons give that a name and a mechanism, and let them change it and hear the difference. No notation at first: notes are keys, names and numbers on the screen.

**What it is**: a series of small sound apps, one lesson each, in a LESSONS folder; every lesson playable from the first screen. They are sound apps first, as the project's aim says: they use and grow the shared sound layer ([SOUND.md](SOUND.md#the-sound-layer)), and two of them are first pieces of the drum app and the tracker ([ROADMAP.md](ROADMAP.md)).

## The lessons

| # | Lesson | The theory | What you play and see | The check |
| --- | --- | --- | --- | --- |
| 1 | **PITCH** | semitones, octaves, why 12; equal steps against simple ratios | a note from the piano: its name, Hz, and the SID's number; a second note: the ratio to the first, and the beats when it is near but not on a simple ratio | higher or lower, by how many semitones |
| 2 | **RHYTHM** | the beat, the bar, subdivisions, rests, syncopation, swing; staccato and legato as the envelope | a step grid of 16, three voices (a drum kit from KLANG's GM drums); SWING and TEMPO as values; the gate's length | tap the rhythm heard back (SPACE) |
| 3 | **SCALES** | major, minor, pentatonic, the modes as colours; the tonic, tension and rest | play freely; SNAP, a toggle, keeps every key in the scale; the degrees 1-7 shown under the piano | which scale: major, minor or pentatonic |
| 4 | **INTERVALS** | unison to octave by name; consonance and dissonance | two notes together or one after the other; the interval's name and its ratio (fifth 3:2, third 5:4, tritone about 45:32) | name the interval heard |
| 5 | **CHORDS** | triads, major and minor, inversions, voice leading, the bass | a chord on the three voices, its root, third and fifth lit; INVERT; which voice moves least to the next chord | major or minor; which inversion |
| 6 | **ARPEGGIO** | a chord broken in time; implied harmony | the chord of lesson 5 on one voice, the speed from a slow roll to the SID's shimmer (a note a frame) | which chord the arpeggio is |
| 7 | **MOTIF** | a short idea, repeated, moved, answered; contour; tension and release | record two bars from the piano; TRANSPOSE, INVERT, BACKWARDS, SEQUENCE; call and answer on two voices | find the wrong note in a phrase |
| 8 | **CADENCE** | the pull of V to I; plagal, deceptive, half; a song's form (AABA, verse and chorus) | one phrase with four endings to choose; the parts of a song as blocks to put in order | which ending: closed, open, or surprised |

**Later lessons** (the next set, when these work): borrowed chords and secondary dominants; polyrhythm and triplets; counterpoint on three voices; ornaments (vibrato, slides, bends: KLANG's fields as expression); the filter as orchestration (a melody over a dull bass).

## The shell all lessons share

One include, `common/lesson.inc`, so the keys never change from one lesson to the next ([GUI.md](GUI.md)):

```
LESSON 4  INTERVALS ====================o
 LEARN  TRY  CHECK
   C-4 ----------- G-4
       PERFECT FIFTH
   7 SEMITONES   RATIO 3:2 (1.498)
   261.6 HZ      392.0 HZ
   ...
 [the piano, two octaves, lit by the notes]
 SPACE BEFORE/AFTER  RETURN PLAY  F1 F7 OCT
 TOGETHER: TRY C-4 AND F#4, THEN G-4
```

- **Three views, as tabs** (row 1 or 23, [the tab bar](GUI.md#the-tab-bar-row-23-a-programs-views)): **LEARN** (the idea, a few lines, with examples to play), **TRY** (the sandbox: change it, hear it), **CHECK** (the ear game). The hint and what was just heard on the status line (row 24).
- **The piano**: KLANG's keys, Z S X D C ... and Q 2 W 3 ... ([KLANG.md](KLANG.md#keys-and-the-mouse)), F1 and F7 the octave, the piano drawn and lit as KLANG's and clicked with the mouse. Its keyboard-matrix reader becomes the shared module SOUND.md plans.
- **Before and after**: one toggle, lit when on (THEORY: the scale snapped, the chord inverted, the swing applied), SPACE switching it while the example plays, so the difference is heard at once.
- **RETURN** plays the lesson's example again; **RUN/STOP** all notes off; **C= + Q** quits back to the shell. LEARN is the help.
- **Sounds**: notes through `common/instr.inc` with a GM.IN64 instrument (a soft square for intervals, where the beats should be heard; a piano or strings for chords); a second SID, where found (`common/sidfind.inc`), gives the bass a voice of its own. Timing by the frame, PAL and NTSC alike, as MIDIPLAY's ([MIDI.md](MIDI.md#timing-027)).

## A lesson's data

Small tables built into each app from a text file, as `tools/fxtable.py` builds KLING's tables: `lessons/NAME.txt` → `tools/lesson.py` → an include. The tool checks everything (a step past the phrase's end, a check whose answer is not among its choices) and the build stops with the line.

- **A phrase**: up to 32 steps, three voices, a byte a step and voice: 0 a rest, $FF held from the step before, else a note as semitones from the lesson's root (+64). 96 bytes; a key and a tempo with it. Kept as degrees from the root, so every example and check can be moved to another key, and the check played in a random one.
- **An example**: two phrases, BEFORE and AFTER, and the lines of LEARN that go with it (text in `fcode`).
- **A check**: what it plays (a phrase or two notes), the answers as buttons, which one is right and which also count (an augmented fourth is a diminished fifth), and the hint. Graded on the notes, never on the SID's registers, so vibrato and PAL/NTSC tables never make a right answer wrong. No locking after wrong tries: SHOW plays the answer.
- **TRY's phrase** is a copy in RAM; RESET copies the lesson's back.

## Checks: four kinds

| Kind | Played | Answered | Right when |
| --- | --- | --- | --- |
| **name it** | two notes, a chord, a scale, an arpeggio | one of a few buttons (keys 1-6) | the button is the answer or one of its equals; a semitone off (minor against major second) says NEAR |
| **find the wrong note** | a phrase with one note out | the step, by CRSR and RETURN or a click, or the note fixed on the piano | the step is the one (or, fixed, the new note is in the scale and nothing else changed) |
| **pick the ending** | a phrase, then its endings | one of the endings | the ending asked for |
| **write within a limit** | nothing: you play | a phrase recorded in TRY | every limit holds: at most N notes, a voice kept on one note, the last note the tonic; an empty phrase never passes |

A score per lesson: right out of tried this time; **could**: kept in a file on the disk (`LESSONS.DAT`), so the folder shows which lessons are done.

## What already exists

| Need | From |
| --- | --- |
| the piano keys and its picture | KLANG |
| notes on any voice, instruments, two SIDs | `common/instr.inc`, `common/notes_tab.inc` (PAL and NTSC), `common/sidfind.inc` |
| a fast arpeggio | DEEPNOTE's, KLANG's chords |
| exact timing | MIDIPLAY |
| the screen, tabs, buttons, the status line, the mouse | GUI.md's conventions, `common/frame.inc`, the theme |
| drums | KLANG's GM kit |

New: the lesson shell, the phrase player (three voices from a 96-byte phrase), the step grid (lesson 2, then the drum app's), the recorder (lesson 7, then the tracker's).

## Memory and disks

Each lesson about 8-12 KB: the shell and the phrase player 3 KB, the instrument engine and its tables 3 KB, the lesson's own view 2-4 KB, its data under 1 KB, one instrument library kept small (the lesson's own few, not all of GM.IN64). So a plain C64 without an REU runs them ([the REU rule](ROADMAP.md#the-reu)). The LESSONS folder on the main .d81 and the MIDI disk; the plain .d64 if there is room for the first four.

## In order

| Step | What |
| --- | --- |
| 1 | the shell (`lesson.inc`: tabs, piano, before/after, the status line), the phrase player, `tools/lesson.py`; **PITCH** and **INTERVALS** (they share the two-note view) |
| 2 | **SCALES**, **CHORDS**, **ARPEGGIO** (the chord engine, inversions, snap) |
| 3 | **RHYTHM** (the step grid, swing) and **MOTIF** (the recorder, the transforms) |
| 4 | **CADENCE** (endings, the song's blocks); the score file |
| 5 | the later lessons |

## Decisions (the user, 2026-12-21: "and continue", after the recommendations were asked)

| Question | Decided |
| --- | --- |
| One app per lesson, or one with lessons loaded | **one app each**, `common/lesson.inc` shared at build time |
| The names | **`PITCH.R64` ... `CADENCE.R64`** in a LESSONS folder |
| The sound for ear training | **a plain tone** (triangle or square) for PITCH and INTERVALS, the beats heard; GM.IN64's instruments for the rest |
| The score file (`LESSONS.DAT`) | **later** |

## What we leave out

The source notes also proposed a packed lesson container with offset tables, a JSON Schema, and a Python packer; here each app builds its own small tables, so none of that is needed. Their BASIC example is incomplete (lines 30-110 missing, `CHR(` for `CHR$(`) and its SID numbers are off: the frequency registers are $D400-$D401 (not $D406, voice 1's sustain and release), and a frequency's value is Hz × 2^24 / the clock, about 17.03 on PAL and 16.40 on NTSC (not 16.777, nor 17.12 for NTSC); `notes_tab.inc` has the right values already.
