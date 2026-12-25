# ORGEL: the C64 as a live instrument (designed; nothing built)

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
| **MANUALS** | two keyboards stacked, as an organ's: the lower (Z row with A row's black keys) and the upper (Q row with the number row's), each its own instrument, octave and SIDs; **COUPLE**, one toggle, plays the upper's sound with the lower too; a split point instead of two rows (keys left of it the bass) | an organ, a bass and a lead, two sounds at once |
| **BASSES** | an accordion's buttons (the Stradella system): columns in fifths (... Eb Bb F C G D A E ...), the rows a bass note, its counter-bass (the third), and the major, minor, seventh and diminished chord on it; F3 and F5 move the columns; the whole keyboard, no split | a whole chord on one key: a waltz or a polka with one hand |
| **JANKO** | rows of whole tones, each a semitone above the one below (the Jankó keyboard's idea): every scale and chord has the same shape in every key | learning and playing in any key with one fingering |
| **ISOMORPHIC** | a harmonic table: across a fifth, up a third, so a triad is three neighbouring keys | chords by shape; a grid player's layout |

**What the keyboard can see**: the C64's key matrix shows a phantom key when three held keys make an L (two in a row, two in a column, [KLANG.md](KLANG.md#chords-on-two-sids-013)). Some chords therefore sound a note not played. `tools/layouts.py` builds each layout's table and lists, for its common chords, which make a phantom; the layouts are arranged so the chords that matter most (triads, BASSES' one-key chords) make none, and a phantom on a key that plays nothing is harmless.

## The arpeggiator

On one manual (or both, coupled): held keys played one after another.

- **Modes**: UP, DOWN, UP+DOWN, AS PLAYED, RANDOM, CHORD (all at once, retriggered); **range** 1-3 octaves; **rate** 1/4 to 1/32 and triplets, from the tempo; **gate** short to tied.
- **HOLD**, one toggle: the notes keep playing after the keys are let go; a new chord replaces them.
- On a separate SID's voice where there is one, so it never takes the other manual's voices.

## The sequencer

As on a small synth's step sequencer:

- **16 steps** (up to 64), a note or a rest or a tie each; **8 patterns**, chained into a song.
- **Recorded by playing**: in step time (a key a step, SPACE a rest) or live against the click; edited on a grid of the steps.
- **Played** in a loop at the tempo (40-240 bpm), with SWING; **transposed live**: while it plays, a key on the lower manual moves the whole pattern to that note, so a one-finger bass line plays the song.
- **Saved** with the setup (below); later out as MML text ([MML.md](MML.md)) or a `.MID`.

## The screen

```
ORGEL  MANUALS ========================o
 PLAY  ARP  SEQ  SOUND
 UPPER  STRINGS     OCT 4   SID 2 3   R
 LOWER  ORGAN 16'8' OCT 3   SID 1     L
 [the C64's keys, each with its note]
   Cmaj7   (C E G B held)
 COUPLE  UNISON  HOLD  TEMPO 120
 4 SIDS  12 VOICES            PAL 64U
```

- **Tabs** (row 1): PLAY (the keys and what is held), ARP, SEQ (the steps), SOUND (each manual's instrument, SIDs, octave, volume). On every tab the keyboard plays.
- **The chord held is named** (`common/chordname.inc`, shared with LESSONS: [LESSONS.md](LESSONS.md#the-musical-objects)), with the notes.
- **Setups**: the layout, the manuals' sounds, the arpeggiator, the sequencer's patterns, saved together as one file (`.ORG`), eight kept on number keys with C= held (C= + 1 ... C= + 8).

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

About 16-20 KB with one instrument library, so a plain C64 runs it (one SID, three voices: MANUALS then shares the three).

## In order

| Step | What |
| --- | --- |
| 1 | PIANO and MANUALS, COUPLE, every SID, UNISON, sustain on SHIFT LOCK; the keys read on the timer; setups saved |
| 2 | the arpeggiator; the chord named |
| 3 | the sequencer: step time, patterns, live transpose, chains |
| 4 | BASSES, JANKO, ISOMORPHIC, with their phantom tables |
| 5 | pitch bend and modulation from the mouse or paddles; out as MML and `.MID` |

## Decisions (the user, 2026-12-25)

| Question | Decided |
| --- | --- |
| The sustain pedal | **SHIFT LOCK** ("shift lock for sustain"): down, the notes let go go on sounding; up, they are released |
| BASSES | **the whole keyboard as basses**, not split ("accordion basses not split, just basses"); a melody over it comes from the sequencer |
| The piano | **as KLANG's** ("keyboard: as is, but perhaps improve the look a bit"): KLANG 0.31's drawing ([KLANG.md](KLANG.md#the-pianos-picture-031)), shared |
