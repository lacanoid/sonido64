# Proposals for 0.87: the languages, libraries, sound, screens

**For the user to decide.** Written 2026-12-29, after 0.86's work: "propose some designs, improvements and solutions ... measure and run tests if you need to"; "already make prototypes of proposed solutions". Each question has a **default**, what was done where a choice was needed. The prototypes are on their own branch, `proto-087`; nothing of them is in 0.86.

## To decide

| | Question | Default | Tried |
| --- | --- | --- | --- |
| 1 | [One editor for all languages](#1-the-editor-shared-as-source-not-resident): resident at $C000 as [EDITORS.md](EDITORS.md) plans, or shared as source | **as source**; the plan changed | measured |
| 2 | [Parts loaded when wanted](#2-parts-loaded-when-wanted), so a feature costs no room | **yes**, in the RAM under the I/O, no REU needed | built: FORTRAN |
| 3 | [`NAMES` and `LIST NAME`](#3-finding-a-place-names-and-list-name) | **yes** | built: five languages |
| 4 | [`/B`: run, then back to the shell](#4-b-in-a-batch-file) | **yes** | built: nine languages |
| 5 | [Languages kept in the REU](#5-languages-kept-in-the-reu) | the last two, from 1 MB on | measured |
| 6 | [Libraries in CLAY64](#6-libraries-in-clay64) | **yes**; big numbers first | built, tested |
| 7 | [Languages mixed](#7-languages-mixed) | MASM64 makes the functions, one file format | measured |
| 8 | [Debugging, the same in all](#8-debugging-the-same-in-all) | interpreters first | no |
| 9 | [Panels](#9-panels): screens as a list of controls | **go on**: PREFS next | built: one page |
| 10 | [Sound](#10-sound): one engine, one voice board | HARMONIX's sound as a kind of instrument | first shared piece built |
| 11 | [The system](#11-the-system): images as folders, assigns kept | after your speed test | no |
| 12 | [A `SHELL` command](#12-not-worth-it) | **no** | built, and not needed |

## What was measured

![What each language's file holds](img/diagrams/language_parts.svg)

- **6.5 to 7.9 KB of most languages is the same code**, about 6.2 KB of it the editor. It is on the disk ten times, and in memory while a program runs, where nobody edits.
- **Room is what stops new features.** `NAMES`, only 370 bytes, pushed the example BREAKOUT.FOR out of FORTRAN.
- **The disk is what makes a language slow to start**: COBOL takes 79 s from a stock 1541, 5 s with JiffyDOS, 0.4 s from the REU (computed from measured speeds).

## Languages

### 1. The editor: shared as source, not resident

EDITORS.md's plan is a core at $C000 with the languages as its clients. Two things have changed since:

- APL, FORTH and COBOL have put tables at $C000, and FORTRAN's REAL and CBASIC's runtime are there: five of ten.
- The languages' editor is 6.2 KB, twice what fits there.

So: **one source, built into each language**, its rarely used half as parts (2). What it gives: a fix made once, and perhaps 2 KB more room each. What it does not give: smaller files on the disk. CEDIT stays BASIC's; it shares pieces (`edpage.inc`), not the core.

With an REU, the editor can also go away while a program runs: 6.2 KB swapped in 6 ms each way. Worth it where data is short: COBOL, PROLOG, SNOBOL. As a second step.

### 2. Parts loaded when wanted

FORTRAN keeps HELP and COMPLEX in the RAM under the I/O ($D000-$DCFF, 3.25 KB, on every C64) and copies one to its place when it is wanted. `NAMES` made such a part:

| FORTRAN | Room for a program's text |
| --- | ---: |
| 0.86 | 8007 bytes |
| `NAMES` built in | 7607 |
| `NAMES` as a part | **7943** |

A part runs in the programs' room, so it needs no memory of its own. FORTRAN uses 2.6 of the 3.25 KB now; the other nine languages use none of it. **Candidates in all**: HELP, DIR, RENUM, NAMES, MAKE. In COBOL also big numbers (2.2 KB), relative files (1.8), groups (1.4): one pass over the source tells which a program needs.

In the way: a part must fit into the programs' room beside nothing else, so `RUN` compiles again after it (as it does now anyway); and one user of that RAM at a time, which the program's letters already say.

### 3. Finding a place: NAMES and LIST NAME

`NAMES` lists the lines that define a name, `NAMES S` those that begin with S, `LIST HIT` lists from where HIT is defined:

```
NAMES
10 PROGRAM BREAKOUT
2330 INTEGER FUNCTION WHAT(BR, KX, X, Y, W)
2470 SUBROUTINE HIT(BR, N, BW, XOFF, SCORE, NB, SND)
```

No table is kept, so it is never out of date. A language gives one small routine, "does this line define a name?". In FORTRAN, COBOL, SNOBOL, MASM64 and PROLOG. **Not in CBASIC** (no room before 2), nor FORTH, APL and XBASE (they keep names already, or have few).

### 4. /B in a batch file

`FORTRAN SIEVE /B` runs the program and goes back to the shell; an error stops the batch. The real test, a CLI batch file with one language after another in VICE with an REU:

| | |
| --- | --- |
| FORTRAN, FORTH, CBASIC, PROLOG, SNOBOL, COBOL, XBASE, APL | each started, ran, ended and came back by itself; the next one was fine, and INFO after them all |
| an error in COBOL, a file that is not there | `-- ERROR IN T.BAT 60`, the rest not run |
| MASM64 with errors in its source | went on at first; fixed: `-- ERROR IN T.BAT 10` |
| ALJABR64 | left out: it has a worksheet, not a program |

60 to 90 bytes a language. The test found a bug in 0.86, fixed there: APL ended in BASIC when its file was missing.

### 5. Languages kept in the REU

The program cache is 32 KB and a language takes nearly all of it, so two languages push each other out, and Bench's programs with them. Default: from 1 MB on, the last two languages get blocks of their own (`^NAME`, as CHOOSE has), dropped first when room is needed. On a 512 KB REU, as now.

### 7. Languages mixed

Default: **MASM64 makes functions, the others call them.** One file: a table of names with what each takes, then the code. It can be loaded anywhere: assembled twice, a page apart, the bytes that differ are the ones to change when it is put elsewhere (by whole pages). Measured on the library of 6: 47 of its 998 bytes, a table of 47 bytes. The same would do for FORTH's compiled files and for drivers. Not tried: the loader itself.

### 8. Debugging, the same in all

Three commands with one meaning: `STOP AT 120`, `STEP`, `SHOW NAME`. First in COBOL, SNOBOL and PROLOG, where the interpreter passes every line anyway; the compilers (FORTRAN, CBASIC) with a `CHECK` build that keeps line numbers. As parts (2), so they cost nothing when not used.

## 6. Libraries in CLAY64

`from big import *` takes `clay/lib/big.clay`. Only what is called gets into the program:

| | Bytes |
| --- | ---: |
| all of it: add, subtract, multiply, divide, compare, print, whole numbers of any length | 998 |
| a program that only adds | 144 |

A multiplication of two 12-digit numbers takes at most 0.05 s. Tested against Python: 200 random sums, none wrong (`tools/clay_lib_test.py`). `use NAME`, as [CLAY64.md](CLAY64.md#libraries-proposed-not-built) had it, is not needed: Python's own line does it.

It also showed two traps in the compiler, now closed: an array handed over without `addr()` passed its first byte, and a name from `sys.inc` won over the program's own.

**Next**: SNOBOL as the first user, then the heap with its collector (PROLOG's), which decides about a Lisp and a better LOGO.

## 9. Panels

UILAB's page of eight controls again, as [PANELS.md](PANELS.md) proposed:

```
slider VOL    at 4,1   "VOLUME"   0..15 = 10
select WAVE   at 7,1   "WAVE"     TRI,SAW,PULSE,NOISE = 1
toggle PLAY   at 20,28 "PLAY"     key SPACE
```

![The panel, running: a volume slider, waves, a pitch, three drawbars, a list, PLAY](img/proposal-panel.png)

| | Bytes |
| --- | ---: |
| UILAB's page in assembler | 2171 |
| the panel: engine 1100, tables and texts 194, what the values do 140 | **about 1430** |
| a second page | its table and its own code |

Keys, clicks, the focus and all values work (tried in VICE and by 25 clicks in the simulator). It is not quite the same page: the hand, the wheel, dragging and the notes' names are missing, perhaps 300 bytes. So it passes the test PANELS.md set. **Next**: those four, then PREFS.

## 10. Sound

![The sound programs and the code that plays](img/diagrams/sound_engines.svg)

Better than it looked: four of the six already share one engine. What is left:

1. **The clock** (200 a second), the same 44 lines in ORGEL and DRUM: now `common/tick.inc`. ORGEL, HARMONIX and DRUM come out byte for byte the same.
2. **HARMONIX's sound as a kind of instrument** in `instr.inc` and `.IN64`, so MIDIPLAY and KLANG can play it. The one you will hear. It costs voices: a note is several.
3. **A voice board**: who has which voice, so drums and notes can play together. The tracker waits for it.
4. KLING's driver stays as it is.

Default order: 3, 2, then the tracker. MIDIPLAY has 9 bytes left, so it needs room first.

## 11. The system

- **Images as folders**, through assigns (`APP:` → `RUN64-MAIN.D81`): an update is then one file sent. It works on your Ultimate already; decided by your speed test.
- **Standard places** ([PLACES.md](PLACES.md)): the short names and folders are built; `ETC:` for settings is next.
- **Assigns kept**: built in 0.86 ([PLACES.md](PLACES.md#assigns-set-at-start)).
- **`COMPILE` or `MAKE` in CLI** (decided by the user, 2026-12-30: "for languages we will make compile or make, which will run the correct compiler"): `COMPILE NAME.FOR` starts the compiler the ending belongs to, from `-APPS`. For the languages' design session.
- **Shells**: a button in Bench that starts CLI or DESK, as typing the name does.
- **Hidden files**: names that begin with `.`, shown with one toggle beside the drives.
- **KICK64 remembers** the last four started, where the drive can be written.

### The command line's parser, and a smaller imon

The user, 2026-12-30: "reconsider the parser in light of what is known about imon and cli up to now", "we want to optimize imon for size". imon is 2105 bytes, CLI's parser some 1500.

**What is wrong now**: the line is cut into words in six places (the defined commands, `%1`, batch files, `T` and `X`, a program's name, `args.inc`), each with its own idea of a word's end. Both bugs of this day came from that: `INFO/F`, and `RENAME "MY FILE" NEW`. A drive's number is read in three places, and the one-letter commands are a chain of comparisons.

**Proposed**: one pass over the line first, then steps that only look at its result.

1. **One word routine** for all: it knows quotes, options (`/F`) and paths, and says where the word starts and ends.
2. **The line made regular once**: the prompt off, one space between words, a space before an option.
3. **A table** of the one-letter commands (`$ @ # ? X`; CLI's `T ^ . !` more), a letter and an address each.
4. **One number routine**, for `#9`, `9:NAME` and `CLI /D9`.
5. imon and CLI from the same source, as now; the defined commands are a part that can be left out.

Expected: about 30 bytes less in imon, 100 to 150 in CLI. imon gets small by leaving things out: the drive's kind after `#9` (140) and `NAME /?` (90) make it about 1850. Defined commands in it, without a built-in set, cost about 450 (whole names, `%`) to 800 (as CLI's).

## 12. Not worth it

- **A `SHELL` command** (368 bytes, built in CLAY64). `DESK` typed in CLI already starts DESK, and leaving it goes back to CLI (tried in VICE). `SHELL DESK` does the same and loses the way back.
- **An editor resident for all** (1), **FORTH's core as a CLAY64 library**: its byte code does that.

## The documents

The pages were checked twice and corrected. What would make them better now is fewer of them (98), which is yours to decide. Default: nothing merged yet.

- One page out of two: MML into MULANG, FILES into SPEC, NEEDS with UNSETTLED, RUNNING with SHELL.
- GUI.md (88 KB) split: the rules, and how each control is built.
- Old designs, built since, cut to what is there: MINIBENCH, DISKUTIL, INSTALL, EDITOR.
- Missing: a manual for FORTH (27 words are described nowhere) and for ALJABR64; five commands in XBASE's.

## In which order

1. Parts (2), with `NAMES` and `/B`: small, in every language, and all the rest needs the room.
2. The editor as one source (1): the most work, and the most mistakes saved.
3. Panels: PREFS.
4. The voice board, then HARMONIX's sound everywhere.
5. The libraries as they are needed; images as folders when you have measured.

## Trying the prototypes

The branch is only on this Mac. In its folder, after `make`:

| | |
| --- | --- |
| `make languages` | the languages with `/B` and `NAMES` |
| `sh clay/panel/make.sh` | `build/panel.prg`, the panel |
| `sh clay/shell/make.sh` | `build/shell.prg` |
| `python3 tools/clay_lib_test.py` | big numbers against Python |
