# LESSONS: music theory to play, as a game, in CARDS (all 40 lessons built)

The user (2026-12-21): "i would like to make a series of musical lessons in a form of a series fo commodore 64 programs. the lessons would teach musical concepts, theory, with practical examples and interactivity for the user, to try out the things learned." Then: "notation can be included from the start", "use of chord names, so one can learn them", "make the whole lesson thing work like a game, with saves scores etc... to keep use coming back", and "lesson shell arhitecture like mac hypercard ... which stores lessons in card/screen stacks ... better than one app per lesson. start with small shell." The long plan, 40 lessons on five disks: [CURRICULUM.md](CURRICULUM.md). The starting point was the user's notes from a conversation with another assistant (`C64 Music Curriculum.docx`): its lesson outline and teaching ideas are taken up in our own words; its file format, scripts and BASIC example are not ([below](#what-we-leave-out)).

**For whom**: someone with a good ear who has not studied theory. They already hear a fifth's calm and a tritone's edge; the lessons give it a name, show it three ways (on the staff, on the piano, by name) and let them change it and hear the difference.

**What it is**: **one small shell, CARDS (`CARDS.R64`), that plays stacks of cards**, as HyperCard did: a lesson is a stack (`.CRD`), a card a screen, and the cards are built from a few musical objects the shell knows (a staff, a piano, a chord, a step grid, a question). New lessons are new stacks, not new programs. The shell is a sound app first: it uses and grows the shared sound layer ([SOUND.md](SOUND.md#the-sound-layer)), and its objects are shared with ORGEL ([ORGEL.md](ORGEL.md)) and the drum app and tracker ([ROADMAP.md](ROADMAP.md)).

## Stacks and cards

- **A stack** is one file: a header (its name, its key, its sounds), the backgrounds, the cards, the phrases, the questions and the text. A lesson is a stack of 10-30 cards; a bigger course is several stacks, the next unlocked by the last ([the game](#the-game)).
- **A card** is a screen of 40 x 25: text, buttons, and the musical objects placed on it; a **background** holds what many cards share (the title, the tabs, the piano at the bottom), drawn once.
- **Buttons** run a short **script**: a list of actions, compiled with the stack: `KEY ANY; ASK UP1 DOWN1`, `ANSWER UP`, `GO NEXT` ([CARDS.md, The actions](CARDS.md#the-actions): the 16 of step 1). No general programming language: the actions are what lessons need, and a script can never break the shell.
- **Moving**: CRSR left and right (or a click on the arrows) the card before and after; HOME the home stack, SHIFT+HOME the first card; CRSR up and down choose a button, RETURN presses it; RUN/STOP, C= + Q quit. A map of the stack on F3 (the cards as a list, done ones ticked).
- **Writing stacks**: at first as text on the PC (`lessons/NAME.txt`), compiled by `tools/stack.py`, which checks everything (a missing card, a phrase too long, a question whose answer is not among its choices) and stops the build with the line. **Later on the C64**: the same text edited with the languages' editor (`editor.asm`'s numbered lines, as FORTH's EDIT) and compiled by the shell.

## The musical objects

Each one a module of the shell, with its own size in [SIZES.md](SIZES.md); a card places them and gives them a phrase, a chord or a question.

| Object | Shows | Does |
| --- | --- | --- |
| **STAFF** | notation: a treble, bass or grand staff, notes with stems, sharps and flats, rests, bar lines, the key and the time; the note played lit | plays what it shows; a click on a note plays it; notes put on it from the piano (the notation lesson's games) |
| **PIANO** | KLANG's keyboard (0.31's drawing), lit by what is played; the chord's notes marked; the scale's degrees under it (1-7) | the C64's keys and the mouse play it ([KLANG.md](KLANG.md#keys-and-the-mouse)); SNAP keeps keys in the scale |
| **CHORD** | the chord's name as written (`C`, `Am`, `G7`, `Cmaj7`, `Bdim`, `Fsus4`, `C/E`), its Roman numeral in the key (`I`, `vi`, `V7`), its notes, its intervals | names whatever is held on the piano, so playing teaches the names; INVERT, the next chord in the key |
| **GRID** | a step grid, 16 or 32 steps, three voices or a drum kit | edit steps; SWING, TEMPO; the drum app's grid later |
| **ASK** | a question: what is played, and the answers as buttons (keys 1-6) | grades the answer; SHOW plays it; scores ([below](#the-game)) |
| **TEXT**, **BUTTON** | text in the theme's font; a button with a key | as everywhere ([GUI.md](GUI.md)) |

**The three views of a note** are switched on any card that has them: STAFF, PIANO, NAMES (`C-4 E-4 G-4`), each on or off (one toggle each, lit when on); the lessons start with all three, so reading the staff comes with the sound, not before it.

**Bitmap where it helps** (the user, 2026-12-21: "lessons can use bitmap graphics, if necessary"): a card is text, or text with a **bitmap band**: the VIC switched to the hires bitmap for some rows by a raster split, the title, buttons and status line staying text in chars14_mac. STAFF draws there: real notation (note heads on lines and spaces two pixels apart, stems, beams, accidentals, clefs, ledger lines, a grand staff in 64 pixels), about 16 notes across. The band also takes **pictures**: a keyboard drawn, a circle of fifths, a waveform, an ear's path through a progression, loaded with the stack (packed: an empty row costs nothing). Memory: the bitmap 8 KB and its colours 1 KB, in the VIC bank with the text screen; a band of 8 rows needs only 2.5 KB of it drawn. Without the room (or for speed), STAFF falls back to a glyph set in characters (about 64 glyphs, 12 notes across).

## The lessons (the first stacks)

| # | Stack | The theory | Played and shown | The questions |
| --- | --- | --- | --- | --- |
| 0, built | **NOTES** | the staff: lines and spaces, treble and bass clef, note names, sharps and flats, lengths and rests | a note on the piano appears on the staff; a note on the staff sounds | name the note on the staff; play the note shown; how long |
| 1, built | **PITCH** | semitones, octaves, why 12; equal steps against simple ratios | a note's name, Hz and the SID's number; a second note: the ratio, and the beats when it is near a simple ratio | higher or lower, by how many semitones |
| 2, built | **RHYTHM** | the beat, the bar, subdivisions, syncopation, swing; staccato and legato as the envelope | the GRID with a drum kit; the rhythm on the staff as it is edited | tap the rhythm back (SPACE) |
| 3, built | **SCALES** | major, minor, pentatonic, the modes as colours; the tonic, tension and rest | play freely, SNAP on and off; the key signature on the staff | which scale |
| 4, built | **INTERVALS** | unison to octave by name; consonance and dissonance | two notes on the staff and the piano, the interval's name and ratio | name the interval |
| 5, built | **CHORDS** | triads by name: major, minor, diminished, augmented, sus; sevenths; inversions; the bass | the CHORD object names what you hold; the chord on the staff | name the chord heard; play the chord named |
| 6, built | **ARPEGGIO** | a chord broken in time; implied harmony | the chord of lesson 5 rolled, slow to the SID's shimmer | which chord |
| 7, built | **MOTIF** | a short idea, repeated, moved, answered; contour | record up to 8 notes; moved, turned over, backwards, slower; the SHAPE of a line | which shape; what was done to it; play it back |
| 8, built | **CADENCE** | V to I; plagal, deceptive, half; a song's form | one phrase, four endings; a song's parts as blocks | which ending |
| 9, in FUNCTIONS and LOOPS | **KEYS** | the chords of a key (I ii iii IV V vi vii°), common progressions (I-V-vi-IV, ii-V-I, the blues) | a progression on the staff, its names and numerals; play along | name the next chord |

**Later stacks**, not built yet: ornaments (vibrato, slides, bends); reading two staves at once; songs to play along with ORGEL. The rest of this list (borrowed chords, polyrhythm, counterpoint, the filter) is built: [CURRICULUM.md](CURRICULUM.md).

## The game

To keep the player coming back, every stack is a level and every question earns something; never a penalty, never a lock-out (SHOW always plays the answer).

- **Stars**: a stack's questions answered right on the first try give up to three stars; the next stack opens at one star. The map shows the stars of every stack.
- **Points and a level**: each right answer points, more for a streak of right ones (x2 at 5 in a row, x3 at 10); the player's level from the total (a title: LISTENER, PLAYER, MUSICIAN, ...).
- **Practice that comes back**: what was missed comes back sooner, what was right later (five boxes, as flash cards are kept: a question moves up a box when right, back to the first when wrong); PRACTICE on the title card asks ten from the boxes due.
- **Challenges**: against the clock (as many intervals as you can name in 60 seconds), a best score kept for each; badges for things done (ten fifths in a row, every major chord named, a perfect stack).
- **Sounds and pictures**: KLING's effects for right, wrong, a star, a level ([GUI.md](GUI.md#abstract-sounds)); a short tune at a level up.
- **Saves**: `CARDS.SAV` on the drive the shell came from: up to four players by name, each with their stars, points, level, boxes, best times and badges (about 300 bytes a player). Written when a stack is left or the shell quits, never in the middle of a question; with an REU kept there between runs too.

## The sound

Notes through `common/instr.inc` with the stack's own few instruments (a plain tone for PITCH and INTERVALS, where the beats should be heard; GM.IN64's piano, strings and kit for the rest), on every SID found (`common/sidfind.inc`): the bass on a SID of its own when there are two. Phrases are played by MIDIPLAY's engine from MIDIPLAY's compact form, which MML compiles to ([MML.md](MML.md#compiled-not-interpreted)), timed by the frame on PAL and NTSC alike ([MIDI.md](MIDI.md#timing-027)). A phrase is kept in degrees from the stack's key, so every example and question can be played in another key, and a question in a random one.

## Built on what we have

| Need | From | State |
| --- | --- | --- |
| notes, instruments, the SIDs | `instr.inc`, `notes_tab.inc`, `sidfind.inc` | built |
| the piano's keys and picture | KLANG | built; its reader to be made a shared module (SOUND.md's plan) |
| the screen, tabs, buttons, the status line, the mouse, the theme | GUI.md, `frame.inc` | built |
| exact timing, the compact form | MIDIPLAY | built |
| abstract sounds | xdos64's `sfx_play`, KLING's tables | built |
| music as text | MML | built as far as `stack.py` needs it (`tools/mml.py`) |
| an editor for stack text on the C64, the file API | the languages' `editor.asm`, `rt.asm`, `fstub.inc` | built |
| a raster split | SCREEN's, the bitmap's | built |

**New, and what each is good for besides the lessons**:

| New | Size (a guess) | Also for |
| --- | --- | --- |
| the card shell: stacks, cards, backgrounds, buttons, the script interpreter | 3 KB | help pages and tutorials for any app (the HELP folder as stacks); a CHECKLIST with pictures |
| STAFF on the bitmap band (glyphs as the fallback), the split, pictures | 2.5 KB + 9 KB for the bitmap | MIDIPLAY and MML showing what plays; the tracker |
| CHORD's names and the recognizer (held notes to a name, `common/chordname.inc`) | 0.8 KB | ORGEL, KLANG, MIDIPLAY's chord display |
| the phrase player and recorder | 1 KB | ORGEL's sequencer, the tracker |
| GRID | 1 KB | the drum app |
| ASK, the scores and the saves | 1.5 KB | |
| `tools/stack.py` | the host | |

The shell with its objects about 12 KB, the bitmap 9 KB and a stack 4-12 KB, about 33 KB at most, so a plain C64 without an REU runs it ([the REU rule](ROADMAP.md#the-reu)); with an REU, the next stack and the saves are kept there.

## In order

| Step | What |
| --- | --- |
| 1, built | **the small shell**: stacks, cards, backgrounds, TEXT, BUTTON, the scripts, `tools/stack.py`; PIANO and the phrase player; a first stack (PITCH) ([as built](#step-1-as-built)) |
| 2, built but the bitmap band and pictures | the staff (`common/staff.inc`, in sprites); CHORD and the recognizer; the stacks NOTES, INTERVALS, CHORDS |
| 3, built but PRACTICE as an object | ASK, stars, points, the saves; PRACTICE |
| 4, built but GRID | GRID; RHYTHM, SCALES, ARPEGGIO, KEYS (in FUNCTIONS and LOOPS) |
| 5, the first half built | MOTIF and CADENCE (the recorder); not yet: challenges and badges, stacks edited on the C64 |

## Step 1 as built

CARDS 0.01 and PITCH.CRD ([CARDS.md](CARDS.md)): CARDS.R64 18 524 bytes (the guess: 3 KB for the shell and 1 KB for the player; the rest is the sound engine, the chooser, the mouse, the font), PITCH 7.3 KB: 20 cards, 41 phrases, six questions. Other than designed:

- Stacks in the shell's own memory hold 12 KB; STAFF's bitmap will need room of its own (step 2: the stack read from the disk or the REU by card).
- ASK is no object yet but actions (ASK, ANSWER, WANT); Points, stars and saves came with CARDS 0.02 ([CARDS.md](CARDS.md#scores-and-the-lessons-page)); players, boxes and badges: step 3.
- Phrases are notes with a transposition (KEY), not degrees; degrees with SCALES.
- PIANO is CARDS' own (17 white keys, larger than KLANG's 38, a letter on each).

## NOTES as built

18 cards, 12 phrases, six questions, 3.4 KB (2026-12-27, CARDS 0.03): places up, middle C, the upper staff and the lower one, a sharp, ledger lines; then a note shown to be played: C to G, the upper staff, without the names, the lower staff, with sharps. Four practice cards without a score or an end (easy, the upper staff, the lower, everything). It is lesson 0 on HOME. The staff is small (24 by 63 pixels, notes sounding now): a line of notes in time, with stems and lengths, is still to come. SCALES, INTERVALS and CHORDS got practice cards with the staff too.

## RHYTHM as built

18 cards, 34 phrases, six questions, 8.5 KB (2026-12-25): the beat and its tempo, bars of four and three, a bar of drums, the beat in halves and quarters, the notes' lengths, rests, staccato and legato (the gate), how the computer counts. Four cards have a rhythm tapped back (the new action TAP, [CARDS.md](CARDS.md#the-actions)). The patterns are text, not GRID; swing and syncopation are left for a stack of their own ([CURRICULUM.md](CURRICULUM.md), disk 3).

## SCALES as built

20 cards, 37 phrases, six questions, 9.0 KB (2026-12-25): seven notes of twelve, the major pattern, steps by number, home and the notes that lean, the scale from G, minor, one tune in both, relative keys, five notes, free playing with SNAP over a bass, the three side by side. The questions: finish a tune (twice, by playing its home), major or minor, make a chord minor, name the scale, find the stranger. New in CARDS: the action SCALE, the flags SNAP and STEPS. The modes wait for disk 5, the key signature for STAFF.

## INTERVALS as built

20 cards, 50 phrases, six questions, 8.2 KB (2026-12-25): why a third is a third, octave (doubling), fifth, thirds, fourth and sixth, the rough ones, the tritone and its two ways out, tension and release, turning over, all twelve on a free piano that names them, a second voice in thirds or fifths. The questions: which third, octave fifth or third, smooth or rough, fourth tritone or fifth, play a fifth and a minor third above a note. New in CARDS: `WANT +7`, the flag INTERVAL.

## CHORDS as built

18 cards, 32 phrases, six questions, 7.2 KB (2026-12-25): every other note, major and minor, diminished and augmented, the seven chords of a key, chords in a row, any order (inversions, in short), a chord from three voices. Questions: major or minor, which of the four, home or waiting, and three to play (Am, G, A minor made major). New in CARDS: the CHORD line and `HOLD`, both on `common/chordname.inc` (17 types, the bass tried as the root first), shared with ORGEL. Sevenths and sus chords are named but not taught yet (disk 2); no numerals (I ii V) yet.

## ARPEGGIO as built

15 cards, 38 phrases, five questions, 7.6 KB (2026-12-25): shapes, speeds from one note a second to 50, the SID's shimmer and how it is made, close and wide, two lines in one voice, a bass that says its chords. Questions: which shape, major or minor (slow, then shimmering), one chord or more, roll a Dm. New in CARDS: instruments with `ARP=` (the stack's wave table), the flag ARP and `SPEED`: the keys held roll.

## MOTIF as built

17 cards, 34 phrases, five questions, 6.5 KB (2026-12-25): a motif's shape and rhythm, repeated, in sequence, turned over, backwards; question and answer; then the user's own, recorded, and tunes made of it. Questions: which shape, what was done to it, play it back, turn it over yourself, asked or answered. New in CARDS: the item `SHAPE`, the actions `RECORD`, `MINE` and `ECHO`.

## CADENCE as built

17 cards, 25 phrases, five questions, 7.8 KB (2026-12-25): one phrase and its four ends (V I, V, IV I, V vi), why V pulls, one tune over two basses, two halves as comma and full stop, the lifted 7 of the minor, an end for the user's own motif (recorded here). Questions: over or not, strong or soft, which of the four, end the phrase with C, then with Am. Nothing new in CARDS. The curriculum's disk 1 is complete.

### INVERSIONS, the ninth stack

15 cards, 25 phrases, six questions, 6.0 KB (2026-12-25), the first of the curriculum's disk 2: one row of chords jumping and stepping, a chord turned three times, the positions and their names (`C/E`), the chord on three basses, a bass that walks down the scale, the nearest F and G, C/G before an end. Questions: play C/E, C/G, the nearest F and G; which note is the lowest; jumping or stepping.

### VOICES, the tenth stack

16 cards, 32 phrases, six questions, 7.1 KB (2026-12-25): four chords by jumps or by the shortest way (`AB`), each voice alone and its line, the common notes, the nearest note, against the bass, fifths glued together, the 7 up, who may jump. Questions: one finger to Am, how many voices stay, together or against, G to C and F to G by the rules, which voice moved.

### SEVENTHS, as built

16 cards, seven questions, 6.9 KB (2026-12-25): a fourth note on the triad, the four kinds (maj7, 7, m7, m7b5), where the 7 pulls, which note three voices leave out, the seven of a key, ii V I with `AB`. Questions: hold a Cmaj7, a G7, a Dm7; floats or leans, home or hanging, warm or dark, whose 7 it is.

### FUNCTIONS, as built

16 cards, seven questions, 6.1 KB (2026-12-25): home, away and pull; the 4 and the 7 that decide; the stand-ins (Am, Dm, Bdim); one tune over both sets (`AB`); the ways round; A minor. Questions: which job, Dm's job, the three stand-ins to hold, was there a pull, another key.

### VISITORS, as built

15 cards, seven questions, 5.9 KB (2026-12-25): secondary dominants. Four chords with and without them (`AB`), Dm7 made D7, one for each chord of the key, the black key each brings, the chain E7 A7 D7 G7 C, a moment or a new key. Questions: hold D7, A7, E7; who pulls to Am; was there one; did it go where it pulled; what follows a C7.

### BORROWED, LOOPS and REHARM, as built

(2026-12-25; the user: "and lessons 14-16, entire part 2".) **BORROWED**, 15 cards, six questions: Fm, G# and A# from C minor; the line C A G# G; a visitor pushes, a borrowed chord colours. **LOOPS**, 14 cards, six questions: the last chord leads to the first; where a circle begins; the turnaround C A7 Dm7 G7; eight bars out of four; what keeps a loop fresh. **REHARM**, 15 cards, six questions: one tune under six sets of chords (`AB`, a workbench): a chord fits when it holds the tune's note; stand-ins, visitors, borrowed ones, a bass that steps; the last chord decides the end.

### The eight of Groove, as built

(2026-12-26; the user: "make lessons for volume 3".) 13 or 14 cards and five or six questions each, 7-8 KB, with today's CARDS: a rhythm is drawn as a row of X and dots, swing is written in ticks (`%64 %32`), the filter opens by instruments with other cutoffs.

- **OFFBEAT**: on and off, early and late, 3 3 2, nothing is off without a beat. **SIXEIGHT**: 6/8 against 3/4, the lilt, the hemiola, 12/8, five and seven.
- **SWING**: 12+12 to 18+6 frames at T125, all parts agreeing, sixteenths, less when fast. **TRIPLETS**: the ladder from one to six, two then three, wide ones, five.
- **CROSSING**: 3 on 2 and 4 on 3 on their grids, said and tapped; a cell of three in bars of four. **RIFFS**: gate, filter, one note changed; the riff stays, the chords move.
- **BREATH**: commas, short, long and tied, attack, a bar of nothing. **BUILDS**: fuller, higher, nearer, joined; the hole; fills; a pedal without drums.

### The eight of Lines, as built

(2026-12-26; the user: "make lessons for volume 4".) 11 to 13 cards and four or five questions each, 5-8 KB, with today's CARDS.

- **TEXTURE**: a tune alone, in octaves, over a drone, in chords, carried, against another; thin, then full. **BASSLINES**: root, fifth, octaves, a walk, the leading note, a pedal, with the kick.
- **MOTION**: parallel, contrary, oblique; octaves and fifths melt. **CANON**: echo, call and answer, the answer a fifth higher, a round over C F G C.
- **ROOM**: height, sound, filter, turns; low chords wide. **HOCKET**: a line dealt to two and three voices (the same notes, checked), bells that ring, bass and drums on one voice.
- **SUSPEND**: ready, rub, rest; 4-3, 7-6, 9-8; a chain; Gsus4 and G held. **ARRANGE**: seven parts on three voices, a chord on one (`ARP=`), what may go, a song laid out.

### The eight of Keys and form, as built

(2026-12-26; the user: "make lessons for volume 5".) 11 to 13 cards each, 5-9 KB, with today's CARDS.

- **MODES**: Lydian, Mixolydian, Dorian, Phrygian as one note changed; the white keys over four drones. **MINORS**: natural, harmonic, melodic. **EXTENSIONS**: which note to leave out; the tune as the 9th or 13th.
- **MODULATION**: the jump, a chord both keys have, the bass by half steps. **PACE**: the chord on one voice (`ARP=`), so that tune and bass fit. **FORM**: the parts are phrases of two bars, a script plays them in order and names each on the status line.
- **DRILL**: ten questions, five drawn by chance; a miss at an ear question names the lesson. **SKETCHPAD**: the recorder (8 notes), plans from `MINE`, a band of two voices in two versions (`AB`), the third voice the user's. The motif is not saved: the last card sends the user to ORGEL.

## Decisions (the user, 2026-12-21, 2026-12-25)

| Question | Decided |
| --- | --- |
| The names | the shell **CARDS**, its stacks **`.CRD`** (a general name: it also carries help pages and tutorials) |
| One app per lesson, or a shell | **one shell playing stacks of cards**, HyperCard's way ("better than one app per lesson. start with small shell") |
| Notation | **from the start**: a lesson of its own (NOTES) and the staff on every card where it helps |
| Bitmap graphics | **where needed**: a bitmap band on a card for the staff and pictures, the rest text |
| Chord names | **everywhere**: whatever is held is named |
| A game | **yes**: stars, points, levels, practice that comes back, challenges, saves |
| The sound for ear training | a plain tone for PITCH and INTERVALS; GM.IN64's instruments for the rest |


## What we leave out

The source notes also proposed a packed lesson container with offset tables, a JSON Schema and a Python packer; the stacks above do that job in our own form. Their BASIC example is incomplete (lines 30-110 missing, `CHR(` for `CHR$(`) and its SID numbers are off: the frequency registers are $D400-$D401 (not $D406, voice 1's sustain and release), and a frequency's value is Hz × 2^24 / the clock, about 17.03 on PAL and 16.40 on NTSC (not 16.777, nor 17.12 for NTSC); `notes_tab.inc` has the right values already.
