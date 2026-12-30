# CARDS: stacks of cards

`CARDS.R64` (`cmds/cards.s`) plays stacks of cards: the lessons ([LESSONS.md](LESSONS.md), the plan). A stack is written as text, `lessons/NAME.txt`, and made by `tools/stack.py` into `NAME.CRD`; the keys are in its help page, `data/help/cards.md`. `CARDS NAME` or a stack opened in Bench; `CARDS` alone opens HOME.CRD (the user: "a file home.crd, which cards loads by default"), without one the [lessons' page](#scores-and-the-lessons-page), without a stack on the drive the file chooser. HOME, the key or the bar's button, goes there from any stack; SHIFT+HOME is the first card.

    python3 tools/stack.py lessons/pitch.txt build/pitch.crd
    python3 tools/stack.py --list lessons/pitch.txt      its cards and their sizes

`make` does the first for the stacks in `disks/lessons.disk` (`each %.crd`). The tool stops at the first mistake with the file and the line: a name that is not there, text over a button, a key used twice, (a warning) no row between a button and a text, a question nobody can answer.

## The text

A line a thing; `;` a comment. Rows are 2-22, columns 0-39.

| Line | What |
| --- | --- |
| `STACK TITLE` | the title, 16 characters at most |
| `INST NAME AD=0A SR=99 WAVE=TRI ...` | an instrument ([SOUND.md](SOUND.md)): WAVE TRI SAW PUL NOI, PULSE, P.SWEEP, VIBRATO, V.DELAY, GLIDE, TRANSP, DETUNE, FILTER, CUTOFF, C.SWEEP, RESTART; `ARP=0,4,7` a chord on one voice, a note a frame (`/4`: four frames each). The first is the piano's |
| `PHRASE NAME [=TAG] T100 L4 CEG` | music in MML, a part of [MML.md](MML.md)'s (head of `tools/mml.py`); more lines indented, `A:` to `D:` its tracks. TAG: what ANSWER compares |
| `CARD NAME [BACKGROUND] "Title"` | a card, 42 at most; `BACK NAME` a background: its things and scripts are on every card that names it |
| `TEXT ROW COLUMN WIDTH [COLOUR]` | then `\| ` lines, wrapped at WIDTH; an empty one a gap, `\` at the end a new line; `*lit*`; `{RIGHT}` `{QUESTIONS}` how many; `{STARS:NAME}` a stack's stars, `{TOTAL}` all the best scores and the title. PLAIN CYAN GREEN YELLOW GREY |
| `BUTTON ROW COLUMN KEY "Label" [LIT FLAG]: actions` | 14 a card at most (12 before CARDS 0.03); KEY a digit, a letter (not with a piano) or F1 F2 F4-F8; LIT: a toggle, lit while the flag is on |
| `PIANO ROW` | C-3 to E-5, 7 rows, and one below for STEPS; played by the keys and the mouse, the sounding keys lit |
| `NOTE ROW` | the last note's name, Hz and SID number; then the semitones from the one before and about their ratio; 2 rows |
| `CHORD ROW` | the notes sounding, three or more, by their chord's name (`Cm`, `C/E`, `?`), then the notes; 1 row |
| `SHAPE ROW` | the notes as they come (the user's and a phrase's first track), left to right, high and low, a row two semitones; 16 across, 8 rows |
| `STAFF ROW` | the notes sounding on a grand staff (`common/staff.inc`, as ORGEL and MIDIPLAY), the user's and, with LIGHTS on, a phrase's; READ's note too; columns 34-38, 8 rows (from CARDS 0.03). Its sprites leave three for the lights on the piano |
| `ON OPEN:`, `ON RIGHT:`, `ON WRONG:` actions | when the card opens, after an answer (none: the background's) |
| `QUESTION` | the card counts in the score |

` IN GROUP` at the end of a TEXT or BUTTON line: hidden until `SHOW GROUP`.

## The actions

Separated by `;`. A script runs beside the keys and the mouse; pressing another button takes its place.

| Action | Does |
| --- | --- |
| `PLAY PHRASE`, `STOP` | the phrase, over any other |
| `WAIT`, `WAIT 0.5` | for the phrase's end; for seconds (0.1-5) |
| `KEY -3`, `KEY ANY` | the next phrases moved by semitones; by chance (-5 to +6) |
| `GO CARD`, `NEXT`, `BACK`, `FIRST` | to a card |
| `OPEN NAME`, `LIST` | another stack, NAME.CRD; the lessons' page |
| `SHOW GROUP`, `HIDE GROUP` | what is IN GROUP |
| `SAY "text"` | on the status line, 38 characters |
| `MARK C-4 E-4`, `MARK` | names on the piano coloured; none |
| `SET FLAG ON`, `OFF`, `FLIP` | NAMES (the white keys' names under them: on from the start; a black key's is above it when it is marked), KEYS (the C64's keys on them): kept from card to card; LIGHTS (the phrase's keys lit): on again at each card; SNAP (the piano plays only the SCALE's notes, another key the next one below), STEPS (the scale's notes numbered 1-7, below the names), INTERVAL (NOTE gives the interval's name, not the ratio), ARP (the keys held are played one after another, upwards), B (AB's second phrase sounds): off again at each card |
| `SPEED 7` | ARP: frames a note, 1-60; from 5 down only the pitch moves, no new attack (8 at each card) |
| `RECORD` | the user's next notes kept, 8 at most, with their times; done 1.5 s after the last. Kept from card to card, till another stack |
| `MINE`; `MINE STEP 1`, `INVERT`, `BACK`, `SLOW`, `FAST` | them played, as they were or changed: by steps of the SCALE (none: semitones), turned over around the first, from the end, at half or twice the speed; `WAIT` waits for it, SPACE plays it again |
| `ECHO C-4 E-4 D-4` | 1-8 notes to be played one after another; a wrong one: from the first again |
| `SCALE C MAJOR`, `MINOR`, `PENTA`; `SCALE` | a scale, from any note: its keys marked, what SNAP and STEPS go by; none |
| `ASK P1 P2 ...` | one of them by chance, not the one before; `HEAR` it again (SPACE too) |
| `ANSWER TAG` | right when the phrase asked has that tag |
| `WANT C-5`, `WANT C`, `WANT HEARD`, `WANT +7` | the next notes played are judged: that note, in any octave, the last one asked, so many semitones from it; a miss says which way to go |
| `HOLD Am`, `HOLD C/E` | a chord held on the piano (the keys count, not the voices: four on one SID too), in any octave or inversion, or with that note the lowest (from CARDS 0.02; an older one takes any inversion): a note, then nothing (major), `m dim aug sus4 sus2 7 maj7 m7 m7b5 dim7 6 m6 m(maj7)`; another one is named |
| `READ C-4 G-4`, `READ C-3 E-5 SHARPS` | a note by chance between the two, white unless SHARPS, not the one before: shown on the STAFF and to be played (from 0.03) |
| `ANY CARD1 CARD2 ...` | to one of these cards by chance, not this one (from 0.03): practice without an end |
| `TAP PHRASE` | the phrase's rhythm to be tapped back on SPACE (or RETURN, fire): 2-9 taps. Only the times between them count, as parts of the whole, so any tempo will do; each may be half a unit off (the unit: the longest that divides them all). A miss names the tap, too soon or too late; no tap for 3 s: from the start |
| `AB P Q` | two phrases of the same tempo and length, round and round, P sounding, or Q while the flag B is on: `BUTTON ... "Smooth" LIT B: SET B FLIP` switches while they play, at the same place, a note under way begun again in the other; to `STOP`, another phrase or card. No `WAIT` for its end after it |
| `RIGHT`, `WRONG` | the answer itself; the first answer on a QUESTION card is the one that counts |

GO, ANY, OPEN, LIST, ANSWER, RIGHT and WRONG end their script. `PLAY X; WAIT; TAP X` is the usual way: a phrase playing takes no taps. The next steps add actions after ANY (28), items after STAFF (7): an older CARDS skips an item it does not know and ends a script at such an action.

**Practice cards** (NOTES, SCALES, INTERVALS, CHORDS): between the last question and the END card, not QUESTIONs, so without a score: a background PRACTICE (STAFF, PIANO, F1 the next one, F2 help, F8 the end), and each card's `ON RIGHT: SAY "Right!"; WAIT 1; ANY PA PB PC`. END has a button to them.

## Scores and the lessons' page

The user: "we need to make them a bit like a game, where a user can come back again and again to improve the score." `common/cardscore.inc`; no change in the stacks.

- **Points**: a question right the first time 50, up to 50 more for the time it took (5 s free, all gone after some 85 s), and 10 for each right one in a row before it (50 at most); right after a miss 10. In the title row while playing.
- **Stars**: all right the first time three, two thirds two, a third one. **The title** by all best scores together: LISTENER, SINGER (512), PLAYER, MUSICIAN, COMPOSER, MAESTRO (12288).
- **The last card** has the score, the best and the stars on row 2 (keep it free); from there back to the first card a new run begins.
- **CARDS.SAV** (SEQ, on the stack's drive), written when the last card is reached with a better score, or the first time: `CSV`, 1, the count, three zeros, then 16 bytes a stack: its name (12), the best (2), the stars, the runs. 42 stacks at most. A disk that cannot be written: `SCORE NOT KEPT:` and why. `make u64` keeps the file when it puts a new lessons disk on the U64.
- **The page** (F5; C= + O the file chooser): every `.CRD` of the drive but HOME, stars and best score; the first one not done yet is chosen.
- **As the shell at start**: PREFS, SHELL AT START, CARDS: a disk that opens in its lessons (it opens HOME.CRD).
- **HOME.CRD** is a stack like any other (`lessons/home.txt`): a card for each part of the course, a button a lesson.

## The file

A PRG for $7000 (read to $7900), 9.75 KB at most (11 KB before 0.03), words low byte first, places counted from its start: `CRD`, the version (1), the size; the counts of cards, backgrounds, phrases, instruments, wave table rows, questions; at 12 the places of the cards', backgrounds', phrases' tables, the instruments, the wave table, the title; 32 bytes. The rest is at the head of `cmds/cards.s` and in `stack.py`'s `build`.

## Memory

Code to $1FFF, the font at $2000, six sprites at $27C0 (the staff's at $2880), code and variables to $78FF, the stack at $7900-$9FFF, the scores and the page at $C000-$C6FF (in EDITOR's block, as FBLINE). No BASIC ROM routine used. Phrases play on the first SID; a second takes only a fourth note at once, since two notes that beat, or are compared, must come from one chip.

## More than music lessons

**An idea, nothing built** (the user, 2026-12-28: parts of the languages might serve CARDS too, "if we make it more generic than just music lessons"). Quizzes in any subject, language courses, guides, adventures, a menu for a disk. The cards, buttons, scripts, groups, scores and backgrounds are general already; what is missing, by worth:

1. **An answer typed**: `INPUT ROW COLUMN WIDTH`, then `MATCH "PARIS", "PARIS FRANCE"`: capitals and extra blanks do not count, a pattern of SNOBOL's or REGEX's kind for the rest (`common/regex.inc` is there).
2. **Variables and conditions**: `SET N +1`, `IF N > 3 GO WIN`; a name typed, shown in a text (`{NAME}`). With `ANY` that is an adventure.
3. **Pictures**: PETSCII ones first (KEYCAPS' and SKETCH's characters), a sprite, a bitmap last.
4. **Doors**: a button that runs a program or opens a file, and comes back to the card.
5. **Stacks made on the C64**: `stack.py` is Python; a small compiler, or an editor of cards, needs the shared editor first.
6. **A language behind it**: rules in Prolog to choose the next card (which question for who missed what), its search for guessing games. A stack asks, a program answers: door 4 with an answer brought back.

Shared with others: links, text in rows and forms are WWW64's as well ([WWW64.md](WWW64.md)): one piece for both. **The music goes into a part of its own** (piano, staff, chords, `HOLD`, `READ`, `TAP`), loaded for a stack that uses it: room for 1-4 in the others. The code is nearly full now ($1FFF).
