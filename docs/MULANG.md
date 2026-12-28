# MULANG: a language for music

**Step 1 built** (`tools/mulang.py`: `.MU` to `.MID`, on the PC; five tunes in `data/mulang`, on the MIDI disk). The user, 2026-12-28, of **[Tunecraft](https://github.com/zocky/tunecraft/blob/main/tunecraft.md)**, a music language by their friend zocky: "this could be a nice starting point for MML (maybe we should call it mulang, sort of like golang)"; "Write the design". Files `NAME.MU`.

Its core, how notes and time are written, is **Tunecraft's**; the page there is its description, this one says what we take, what we add, and how it runs on a C64. The sounds, drums and the player are [MML.md](MML.md)'s, sections 4 (from Compiled) and 5. **zocky agreed** (the user, 2026-12-28; the repository names no licence). Named on the start screen and in the manual: `AFTER TUNECRAFT BY ZOCKY` on the start screen and in the manual.

## The idea

- **Time is shared out.** A bar is as long as its measure; what stands in it shares it evenly, and a group in brackets shares its part again. No note lengths to count, no bar that comes out wrong.
- **Notes are steps of a scale.** `1 3 5` is the chord on the first step in any key; `IV` in front moves it to the fourth. Letters are there too, for copying from sheet music.
- **Macros take the key, the step and other macros from where they are used**: a tune's chords are written once, then played as a bass, broken, or whole.

```
// four chords, three ways
@track keys = "piano"
@track low  = "electric_bass_finger"
$song = [ C | I $p | VI $p | IV $p | V $p ]

{ $p = 1 3 5 3            ["keys" V80 | [$song]] }
{ $p = -1. -1' -5 -1      ["low" | [$song]] }
```

## Taken from Tunecraft

| Text | |
| --- | --- |
| `[ X \| X ]` | bars; statements one after another play **together** |
| `c`-`b`, `1`-`7`, `p` or `0` | notes of the key, steps of the scale, a pause: one share |
| `#` `b` after, `+` `-` before | a semitone, an octave |
| `X:` `X'` `X.` | twice, half, one and a half shares |
| `( )` `;` `X & Y` | a group in one share; equal parts; together |
| `C` `Dm` `C(II)`, `I`-`VII`, `V(I)` | key, mode; the scale moved within the key, or with a mode of its own (`V(I)` in a minor key: the major chord that leads home) |
| `$name = X`, `$name`, `{ }` | macros, their scope; a use is one share |
| `"track"`, `N/M`, `Tn`, `Vn` | the track, the measure, the tempo, the loudness (0-127) |
| `4x 1`, `4x [ ... ]` | the same four times: four shares; bars again |
| `X!` `X?`, `<` `>` | louder, softer: this one; from here on (12 of 127 a sign) |
| `@track id = SOUND` | a track and its sound: a GM name (`violin`, `synth_bass_1`) or its beginning; `percussion`: the keys are GM's drums |
| `//`, `/* */` | comments |

## Added

| Text | | Why |
| --- | --- | --- |
| `_` (the ← key) | the note before goes on for this share, over a bar line too: `1 2 3 _ \| _ 5` | held notes; as many as are wanted, no other sign for ties |
| `X^` | short (half its share sounds) | staccato |
| `X_` | runs into the next: no new attack; the sound's glide, if it has one | slurs, slides |
| `Qn` | how much of each note sounds, eighths (8: all of it, as Tunecraft) | MML's gate |
| `@swing 62` | the first of two halves of a beat takes 62 % | |
| `@title "..."`, `@lib "GM.IN64"`, `@sfx "GAME.SN64"` | the tune's name, its libraries | |
| `@inst "BLIP" from "SAW LEAD" SR=A4 PULSE=12%` | a sound of the tune's own, [KLANG's fields](MML.md#klangs-instruments), to the line's end | a tune and its sounds one file |
| `@fx "ZAP" WAVE=NOI PITCH=1800 SLIDE=-300 LEN=4` | the same for a KLING effect; a track of it plays it as notes | |
| `@track id = SOUND SID=2` | the track kept on one SID | |

**Drums**: in a track whose sound is a kit the letters are drums, everything about time as before: `b` kick, `s` snare, `h` hat, `o` open hat, `c` crash, `r` ride, `x` clap, `k` rim, `l m t` toms, `w` cowbell, `p` a pause; `@kit b="KICK" h=42` changes them.

```
@track drums = kit
4x [ "drums" | (b h) (s! h) (b b) (s! o) ]
[ "drums" | b & (h h h)  s & (h h h) ]        // the same bar in triplets
```

**Macros that come with it** (written in the language, `$` names of their own): `$triad` `1 & 3 & 5`, `$seventh`, `$sus4`, `$up` `1 3 5 +1`, `$alberti`, `$waltz`.

**Later, if missed**: `X?` (taken: softer; another sign for a note played by chance), `$a | $b` picked by chance, crescendo (`V40>90`), chord names (`"Am7"` by `common/chordname.inc`).

## On the C64

- **Letters**: the small and capital set, as XBASE and PROLOG: `c` a note, `C` a key.
- **Keys**: `[ ] ( ) : ; ' & # $ @ + - * . ! ^` are there; `_` is ←, `|` SHIFT + `-`, `{` SHIFT + `@`, `}` SHIFT + `*`, as REGEX types them. The font shows them as such. A bar line may also be `/` with a blank on both sides.
- **An ASCII file from a PC** (zocky's own tunes) is read as it is: its letters turned round, as txed64 does.

## How it works

**Compiled, then played**, by MIDIPLAY's engine and in its compact form ([MIDI.md](MIDI.md)), 96 ticks a quarter: errors before a note sounds, and `.MID` at the end of it for nothing.

- **No tree.** A sequence is read twice: once to add up its shares (a note, a group, a macro is one share and its `: ' .` and `4x`; the inside is not looked at), once to place its parts. So a group needs its start, its length, its shares and where it began: 14 bytes a level, 16 levels.
- **Exact.** A part begins at `start + length × shares before it / all shares`, never by adding rounded lengths: sevenths and triplets in triplets end on the bar. The rounding, half a tick, is 2-3 ms.
- **Macros** are read again at each use, with the scope they are used in: a stack of places in the text. A macro that uses itself: `?$A USES ITSELF`.
- **`X & Y`** gives notes out of order: they are sorted within the bar (128 a bar), then written out. Each statement in bars is a stream of its own, 16 at most.
- **Pitch**: the key's root, the mode's seven steps, the shift; a step number to semitones by a table of 7 × 7 bytes.
- **Voices** as MIDIPLAY's: taken as needed from every SID; ORGEL's lamps show how full it is.

**Errors** put the cursor on their place: `?NO MACRO $PART`, `?NO TRACK "BAS"`, `?) MISSING`, `?NO SUCH DRUM q`; a warning: `BAR 12: 9 VOICES, 3 THERE`.

| Guesses | |
| --- | --- |
| the compiler | 3.5 KB and 0.4 KB of tables (MML's: 2.1 KB) |
| a tune | 4-5 bytes a note: 1,000 notes about 5 KB; the text about half that |
| compiling | 2-3 ms a note at 1 MHz: 1,000 notes about 3 s |

## The program

**MULANG.R64**, like the languages: a text editor, RUN plays, STOP stops, F-keys as theirs, `LOAD` `SAVE` `DIR` for `.MU`, `MIDI "NAME"` writes a `.MID`. While it plays: the bar's number, the notes on the staff (`common/staff.inc`), the lamps. The cursor in a bar and SHIFT + RUN: from that bar, in a loop. The piano on the keys writes steps or letters at the cursor. **It takes the shared editor** ([EDITORS.md](EDITORS.md)) rather than numbered lines: brackets run over many lines.

**Elsewhere**: MIDIPLAY opens `.MU`; CARDS' `PHRASE` may be written in it (lessons on degrees and functions gain most); ORGEL's sequencer could write one out.

**And MML?** Its grammar stays small, for strings: `PLAY "T120 L8 CDE"` from BASIC and the languages, where a note must sound without a bar being finished, and as `tools/mml.py` has it for the lessons. Its app (KLONG) is not made; MULANG takes its place. `@mml "keys" "T120 L8 CDE"` puts such a string into a tune: later.

## Where Tunecraft's page and program differ

Its program was read for the exact rules (2026-12-28). We follow the rule, not the page's example; worth telling zocky:

| | The page | The program | Ours |
| --- | --- | --- | --- |
| `Dm c d e f` | C# D# E F# | C D E F | C D E F |
| `C III 1 2 3 4` | F G A B | E F G A | E F G A |
| `(1. 2') 3` | 1/8 3/8 1/2 | 3/8 1/8 1/2 | 3/8 1/8 1/2 |
| `Bm V 1&3&5` | F# major | F# minor | F# minor |
| `V(I)`: a mode after a step | works | the mode is passed over | works |
| letters in C#, Gb, Cb | | a line too low or high (C# major: `c` is B#) | on their lines (`c` is C#) |
| a macro with only a key in it | | a share that nobody waits for: the bar ends early | no share |
| `4x`, `!` `?`, `<` `>` | not there | there | there |

## Decisions (the user, 2026-12-28: "Yes, zocky agreed", step 1 begun as recommended)

| Question | |
| --- | --- |
| The name | **MULANG** (a code analysis tool of that name is recalled, unchecked; no music program known to us), `.MU` |
| Keep to Tunecraft exactly, or change it where it helps us | **every Tunecraft tune plays the same**; ours only adds. Best agreed with zocky, so that additions work in both |
| Ties: `_` | **yes**; the ← key is free and it reads well |
| MML | **strings only** (`PLAY`), no app of its own |
| The app | on the **shared editor**, so after it; the PC's tool and MIDIPLAY first |
| Numbered or named notes in our examples | **numbered**; named for tunes from sheet music |

## In order

| Step | What | Size |
| --- | --- | --- |
| **1**, built | `tools/mulang.py` on the PC: `.MU` to `.MID`; the core, `_ ^ X_ Q`, drums, GM sounds; four or five tunes of ours (and traditional ones) on the MIDI disk | about 500 lines |
| **2** | the compiler on the C64; MIDIPLAY opens `.MU`, Bench knows it; `@inst`, `@kit` | 4 KB overlay |
| **3** | the program MULANG, on the shared editor; `.MID` out; the manual | 20 KB |
| **4** | `@fx`, swing, chance, CARDS' phrases; BASIC's and the languages' `PLAY` (MML strings) | |

**Tested**: the 6502 compiler against `mulang.py`, the same bytes for every tune and for random ones; `mulang.py` against bars worked out by hand, and Tunecraft's own output where the questions above are settled.
