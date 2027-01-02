# Languages

Toy languages that run on the machine itself, for kids, as run64 apps (`languages/`). Each has a line editor (or APL's session), saves its sources as PETSCII text and makes stand-alone programs.

| Language | What | C64 (app) | C128 mode | Its README, manual |
| --- | --- | --- | --- | --- |
| RUN64 FORTRAN 0.29 (C128 0.31) | a one-pass compiler to 6502 code in RAM, WATFOR-style (type, RUN, it runs); on the C64 `REAL`, `COMPLEX` and the math functions ([FORTRAN.md](FORTRAN.md)); `FORMAT`; `INCLUDE`, `COMMON`, `PARAMETER` | FORTRAN.R64, 118 blocks | FORTRAN128, 93 blocks | [README](../../languages/README.md), [manual](../../languages/manual.md) |
| RUN64 COBOL 0.27 (C128 0.29) | a tokenizer and interpreter, decimal arithmetic to 36 digits; forms, groups, relative files, dBase III `.DBF` files, `COPY` | COBOL.R64, 112 blocks, COBOL.LIB 31 | COBOL128, 144 blocks | [README](../../languages/cobol/README.md), [manual](../../languages/cobol/manual.md) |
| RUN64 APL 0.25 (C128 0.25) | an interpreter with its own font (APL's symbols on SHIFT and C=) | APL.R64, 134 blocks | APL128, 142 blocks | [README](../../languages/apl/README.md), [manual](../../languages/apl/manual.md) |
| RUN64 FORTH 0.09 (C128 0.09) | an interactive Forth, subroutine threaded (steps 1-5 of [FORTH.md](FORTH.md): 212 words, control words, `CREATE DOES>`, `SEE`; the editor, `.FTH` files, `INCLUDE` 3 deep, Bench's `.FTH/R`; our words, `SFX`, the mouse, the FILE words, `RUN "NAME"`; `MAKE` a stand-alone program, `SAVE-SYSTEM`, `TURNKEY`) | FORTH.R64, 107 blocks | FORTH128, 109 blocks | [README](../../languages/forth/README.md) |
| RUN64 ALJABR64 0.06 | symbolic math on a small Lisp core (steps 1-3 of [ALJABR64.md](ALJABR64.md): exact numbers, rules, `simplify`, `expand`, `diff`, `solve`, `factor`, `integrate`, `taylor`; it starts on a worksheet) | ALJABR.R64, 134 blocks | – | [README](../../languages/aljabr/README.md) |
| RUN64 XBASE 0.03 (C128 0.03) | a small dBase III: a dot prompt, `.DBF` tables, `.XB64` programs, `BROWSE`, forms (`@ GET`, `READ`), dates and days ([XBASE.md](XBASE.md)) | XBASE.R64, 94 blocks | XBASE128, 98 blocks | [README](../../languages/xbase/README.md), [manual](../../languages/xbase/manual.md) |
| RUN64 MASM64 0.02 (C128 0.02) | a two-pass assembler and a monitor, for small programs and learning; the C64's names from a table ([ASSEMBLER.md](ASSEMBLER.md), [NAMES.md](NAMES.md)) | MASM64.R64, 77 blocks | MASM128, 79 blocks | [README](../../languages/masm/README.md), [manual](../../languages/masm/manual.md) |
| RUN64 SNOBOL 0.02 | text and patterns, a SNOBOL4 subset: patterns are values, a statement succeeds or fails; tables, records (`DATA`), files, functions, `EVAL` and `CODE`, REGEX, the directory as a file ([SNOBOL.md](SNOBOL.md)) | SNOBOL.R64, 107 blocks | SNOBOL128, 111 blocks | [README](../../languages/snobol/README.md), [manual](../../languages/snobol/manual.md) |
| RUN64 PROLOG 0.02 | facts, rules and questions: a small Edinburgh Prolog, step 1 of [PROLOG.md](PROLOG.md): lists, going back, the cut, whole numbers; written in [CLAY64](CLAY64.md) | PROLOG.R64, 88 blocks | – | [README](../../languages/prolog/README.md), [manual](../../languages/prolog/manual.md) |
| RUN64 CBASIC V2 0.04 (C128 0.04) | Compiled BASIC: BASIC V2, compiled by `RUN` or, a program of its own, `MAKE`; reads BASIC's own programs; hex numbers `$D020`, `PRINT @X,Y`, `PLOT`; `RUN "NAME"`, and `::` leaves the rest of a line to the BASIC interpreter; on the C128 `DO LOOP`, `ELSE`, sprites, sound and disk commands of BASIC 7 ([CBASIC.md](CBASIC.md)) | CBASIC.R64, 108 blocks | CBASIC128, 125 blocks | [README](../../languages/cbasic/README.md), [manual](../../languages/cbasic/manual.md) |

**Designed**: PROLOG's steps 2 to 4 ([PROLOG.md](PROLOG.md)); the rest of FORTH's steps 5 and 6 ([FORTH.md](FORTH.md)); the rest of ALJABR64's steps 4-5 ([ALJABR64.md](ALJABR64.md)).

**To start one**: the app `LANGUAGES` on the main disk, or in an installed run64 ([INSTALL.md](../INSTALL.md#beside-the-images)); or the language's own disk.

**The disks** (`make languages`; two since 0.86): `build/lang1.d81` has FORTRAN, COBOL, XBASE and CBASIC, `build/lang2.d81` the interactive ones, APL, ALJABR64, FORTH, SNOBOL and PROLOG, and MASM64. Each boots into Bench (C64 mode) and has the apps, the manuals in TEXTS (READ), a folder per language (examples, made programs), BENCHMARKS and C128 (FORTRAN128, COBOL128 and CBASIC128, APL128, FORTH128 and SNOBOL128; XBASE128 and MASM128 are on the C128 disk only; with CLI128, PREFS128, IMON128: in C128 mode `RUN"CLI128"`, then `FORTRAN128`).

**C128 mode**: the same sources built with `C128` ([languages/README.md](../../languages/README.md#c128-mode-fortran128-cobol128-apl128)); one MMU configuration while they run, $0E: bank 0's RAM to $BFFF with the I/O and the KERNAL in (APL128, COBOL128 and SNOBOL128 use the RAM at $C000 too, the KERNAL's ROM in only for its calls); the screen they were started on, 40 or 80 columns (0.16); bank 1 for FORTRAN128's source, COBOL128's source while RUN runs and APL128's globals.

![RUN in the languages: compiled, word by word, interpreted](../img/diagrams/language_run.svg)

## Memory

Since 0.86 tables and variables are at $C000-$CBFF too ($CC00-$CFFF is left alone; $BFF0-$BFFF is the shell's, below); C128 mode starts 5 KB later, at $1C01.

| FORTRAN | C64 | C128 |
| --- | --- | --- |
| the runtime | $0801-$1DE6 | $1C01-$3240 |
| a compiled program, its code and data | $1DF6-$5C00 (15882 bytes) | $3240-$7400 (16832) |
| the source | $A31B-$BF00 (7140 free) | $3240-$7400 too (16831); while a program is compiled and runs, in bank 1 at $4000 (0.24, [languages/README.md](../../languages/README.md#bank-1-fortran128-024-release-081)) |
| the compiler, its tables | $5C00-$A31B; `REAL`'s part $C000-$CBDE | $7400-$BEAB; LOAD's and SAVE's buffer $1300-$1C00 |

| COBOL | C64 | C128 |
| --- | --- | --- |
| the interpreter | $0801-$6E8D; [what only some programs need](PARTS.md) in COBOL.LIB | $1C01-$837E |
| the source, its tokens, the items (down from the top) | $6E8D-$B900 (19058 free); with xdos64 and an REU, while RUN runs, the source in the REU and 18811 for the tokens and items ([cobol/README.md](../../languages/cobol/README.md#the-reu-cobol-022-release-083)) | to $BD00 (14721 free); while RUN runs, the source in bank 1 at $0400 and the tokens and items here (0.22, [cobol/README.md](../../languages/cobol/README.md#bank-1-cobol128-022-release-081)) |
| the tables | $B900-$BFEF, $C000-$CBFF | $BD00-$BFE6, $C000 up, RUN's big ones $1300-$1B81 |

| APL | C64 | C128 |
| --- | --- | --- |
| the interpreter (the font's 2 KB hole at $3800 in it) | $0801-$8655 | $1C01-$A334 |
| the names | $8655 | $A334 |
| the workspace | to $9A00 (3310) | bank 1 $0400-$C000 (48128), functions' text too (0.24) |
| the arena (a line's values; its top 1280 bytes keep the names while `)RUN NAME` runs) | $9A00-$BE00 (9 KB) | $AD00-$D000 (8.75 KB) |
| the tables | $C000-$CB9F | $AB00-$ACDE (the stacks $1300-$1C00) |

| FORTH | C64 | C128 mode |
| --- | --- | --- |
| the runtime (what MAKE's programs keep) | $0801-$2D92 | $1C01-$4329 |
| the rest of the kernel, 212 words | $2D92-$6F69, its variables from $C000 | $4329-$8AF1 |
| the dictionary, up from `HERE`, and the source above it (it moves to give either the room) | $70B2-$BF00 (20045 free) | $8C28-$BF00 (13015) |
| the data stack (48 cells, split lo/hi) | $30-$5F, $60-$8F; the return stack the 6502's |

XBASE and XBASE128: [their map](../../languages/xbase/README.md#xbase128), the table in bank 1, 47,872 bytes. MASM64 and MASM128: [theirs](../../languages/masm/README.md#masm128), the names in bank 1. CBASIC and CBASIC128: [theirs](../../languages/cbasic/README.md#cbasic128).

On the C64, BASIC's ROM is switched out while they run (R6510); in C128 mode the MMU's $0E does the same for BASIC 7's ROMs.

**Parts** (0.87): HELP's text is not among the programs but in the RAM under the I/O ($D000-$DCFF), in every language but ALJABR64, on the C64: 260 to 700 bytes more for programs. No REU is needed. When another program has used that RAM, HELP says so; starting the language again brings it back. For the builders: `languages/parts.py`; FORTRAN has had its own since 0.26, for `COMPLEX` too, and keeps HELP at the top of the programs' room. Code can be a part as well: NAMES, CTRL + G, DIR, RENUM and the editor's modes are copied to LOAD's buffer when wanted; a sum is checked first, so code written over never runs. On the C128 all this waits in bank 1, at $E000 ([EDITORS.md](EDITORS.md)).

### What is in a language

![What each language's file holds: code that stands in five or more of them, and its own](../img/diagrams/language_parts.svg)

Counted from the build: runs of eight or more equal instructions. 6.5 to 7.9 KB of most languages is the same runtime and editor.

![Starting COBOL: 79 seconds from a stock 1541, 5 with JiffyDOS, 0.4 from the REU](../img/diagrams/language_load.svg)

## Our own extras

The same set in each, spelt as the language spells things:

| Extra | FORTRAN | COBOL | APL |
| --- | --- | --- | --- |
| clear the screen | `CALL CLS` | `CALL "CLS"` | `⎕CLS` |
| border and screen colours | `CALL COLOR(B, S)` | `CALL "COLOR" USING B S` | `⎕COLOR B S` |
| text colour | `CALL INK(C)` | `CALL "INK" USING C` | `⎕INK C` |
| the cursor | `CALL LOCATE(R, C)` | `CALL "LOCATE" USING R C` | `⎕LOCATE R C` |
| a character on the screen | `CALL PLOT(X, Y, CH, C)` | `CALL "PLOT" USING X Y CH C` | `⎕PLOT X Y CH C` |
| **several at once**, straight into the screen RAM (FORTRAN 0.18, COBOL 0.16) | `CALL TEXT(X, Y, 'HI', C)`, `CALL PLOTS(X, Y, A, N, C)` (N screen codes from an array) | `CALL "TEXT" USING X Y T C` | - |
| a note | `CALL SOUND(HZ, T)` | `CALL "SOUND" USING HZ T` | `⎕SOUND HZ T` |
| **a note that does not wait** (FORTRAN 0.18) | `CALL NOTE(HZ)`, `NOTE(0)`, `CALL QUIET` | - | - |
| wait (1/60 s) | `CALL WAIT(T)` | `CALL "WAIT" USING T` | `⎕WAIT T` |
| a random number 1..N | `RND(N)` | `CALL "RANDOM" USING N R` | `?N` (APL's own) |
| the key pressed | `KEY()` | `CALL "KEY" USING K` | `⎕KEY` |
| a joystick | `JOY(P)` | `CALL "JOY" USING P J` | `⎕JOY P` |
| **the mouse** (FORTRAN 0.16; a 1351, read in the IRQ) | `MOUSE(N)`: 1, 2 X, Y moved, 3 buttons, 0 seen | - | - |
| memory | `PEEK(A)`, `CALL POKE(A, V)` | `CALL "PEEK" USING A V`, `"POKE"` | `⎕PEEK A`, `⎕POKE A V` |
| **the timer** (0.13): 1/60 s since the start, as BASIC's `TI` | `ITIME()` (since RUN; 16 bits, so 9 minutes) | `CALL "TIMER" USING T` (since RUN) | `⎕TI` (since APL started) |
| **leave** (0.14) | `EXIT`, `QUIT`, `BYE` | `EXIT`, `QUIT`, `BYE` | `)EXIT`, `)QUIT`, `)BYE`, `)OFF` |
| **run a program, come back** (0.14) | `RUN "NAME"` | `RUN "NAME"` | `)RUN NAME` |
| **the file worked on** (FORTRAN 0.17, COBOL 0.16) | set by `LOAD`, `SAVE "NAME"`, `NEW "NAME"`, a file from Bench; `SAVE` alone saves it there, on its drive; `NEW` forgets it | the same | - |
| **function keys** (0.14; a help line under the banner and in HELP; 0.15: F7 HELP, also the 128's HELP key) | F1 `RUN`, F3 `LIST`, F5 `LOAD"`, F7 `HELP`, F2 `DIR`, F4 `DIR *` (0.25), F6 `MAKE"`, F8 `SAVE` (0.17, COBOL 0.16: the file worked on) | the same | F1 `)RUN` (`⎕LX`), F3 `)FNS`, F5 `)LOAD `, F7 `)HELP`, F2 `)DIR`, F4 `)VARS`, F6 `)MAKE `, F8 `)SAVE` (0.23: at once) |
| **C= + F1, F3, F5, F7** (0.86) | the first page, a page up, a page down, the last page (APL: of the names); `common/edpage.inc` |
| **HOME** (0.87, all of them) | the cursor back to where this input began, after the prompt, also when the screen has scrolled since; scrolled away: the bottom row. C= + HOME: the top left. C= + CRSR down and C= + F7 end on an empty row below the listing; C= + RETURN puts the line in and opens an empty row below it (not in APL, ALJABR64, XBASE). As CEDIT's |
| **RUN/STOP + RESTORE** (0.15) | a running program: back to READY, the source kept (the screen, the SID, the IRQ as at the start, files closed); at READY: out, but a program not saved is asked about first (0.86: Y saves it, N leaves, RUN/STOP stays; `EXIT` does not ask). A made program: its end. RESTORE alone: nothing | the same | the same, back to the session, the workspace kept; at its prompt: `)OFF` |
| **scrolling the listing** (FORTRAN 0.22, COBOL 0.20, release 0.80) | CRSR up on the top row, down on the bottom row: the line before or after the ones on the screen, a long line's two rows always; past the end, empty rows (FORTRAN 0.23, COBOL 0.21); C= + CRSR down: the bottom row; C= + CRSR right: the line's end ([README.md](../../languages/README.md#the-editor)) | the same | APL 0.20 (release 0.81): a name's lines as `)LIST` prints them, `NAME←...` at a row's start; 0.21: as FORTRAN's, the empty rows and C= keys too ([apl/README.md](../../languages/apl/README.md#how-it-works)) |
| **RUN/STOP at the prompt** (release 0.80, APL 0.19) | the sounds off: the three gates, the volume | the same | the same |
| **files** (0.15) | `OPEN (2, FILE='HISCORE', STATUS='REPLACE')` (`'NEW'`, `'OLD'`, `POSITION='APPEND'`), `WRITE (2,*)`, `READ (2,*)`, `CLOSE (2)` | `SELECT F ASSIGN TO "HISCORE"`, `FD F`; `OPEN INPUT\|OUTPUT\|EXTEND F`, `READ F [INTO X] AT END ... NOT AT END ... END-READ`, `WRITE REC [FROM X]`, `CLOSE F` | `'HISCORE' ⎕FWRITE X`, `⎕FREAD 'HISCORE'` (whole files; `⍎` for numbers) |
| **the file API** (FORTRAN 0.22, COBOL 0.19; [FILEAPI.md](../FILEAPI.md)) | the files, LOAD and SAVE through `f_open` ... `f_close` (`common/fstub.inc`, xdos64's library when there): a line a call, LOAD and SAVE in one block; the bus at 1 MHz inside the calls only | the same | its own KERNAL calls (no room) |
| the status, ST | `STATUS()` | `CALL "STATUS" USING S` | `⎕ST` |
| the drive's error | `IDOS()` | `CALL "DOSERR" USING E` (a text item: the whole line) | `⎕DS` (`⎕DM` the line) |
| a DOS command | `CALL DOS('S0:X')` | `CALL "DOS" USING "S0:X"` | `⎕DOS 'S0:X'` |
| SYS, A X Y in and out | `CALL SYS(AD, A, X, Y)`, `IREG(N)` | `CALL "SYS" USING AD A X Y` (the items get them back) | `⎕SYS AD A X Y` → A X Y P |
| the clock (BASIC's `TI$`) | `ICLOCK(N)` (H, M, S), `CALL CLOCK(H, M, S)` | `ACCEPT T FROM TIME` (HHMMSS00), `CALL "CLOCK" USING H M S` | `⎕TS` → H M S, `⎕CLOCK H M S` |
| free bytes | `FRE()` | `CALL "FRE" USING F` | `⎕WA` |
| the screen: character, colour | `SCREEN(X, Y)`, `SCOLOR(X, Y)` | `CALL "SCREEN" USING X Y CH`, `"SCOLOR" USING X Y C` | `⎕SCREEN X Y` → code colour |
| the cursor's place | `POS()`, `ROW()` | `CALL "POS" USING C`, `"ROW" USING R` | `⎕POS` → row column |
| a key, waited for | `GETKEY()` | `CALL "GETKEY" USING K` | `⎕GETKEY` |
| the colours read back | `BORDER()`, `PAPER()` | `CALL "BORDER" USING B`, `"PAPER" USING P` | `⎕COLORS` → border screen ink |
| SID volume, voice, waveform (for SOUND) | `CALL VOLUME(V)`, `VOICE(N)`, `WAVE(W)` | `CALL "VOLUME" USING V`, `"VOICE"`, `"WAVE"` | `⎕VOLUME V`, `⎕VOICE N`, `⎕WAVE W` |
| reverse text | `CALL REVERS(1)` | `CALL "REVERS" USING 1` | `⎕RVS 1` |

FORTH has them all as words, arguments first (`CLS`, `x y char colour PLOT`, `hz jiffies SOUND`, `n MOUSE`, `RUN "NAME"` ...): [FORTH.md](FORTH.md#our-words).

Gaps: FORTRAN's `ITIME()` stays 16 bits (its numbers are), and it has no text variables, so a file holds numbers only.

## As shells

Each sets KEEP's shell mark with its own name ([SHELL.md](../SHELL.md#our-shells)), so `RUN "NAME"` (a program MAKE made, or any other) runs through the launcher and comes back to the editor with the source (APL: the workspace) still there; a checksum over it says if the program wrote over it (`?SOURCE LOST`). The shell that started the language is kept and put back on EXIT, so EXIT still goes back to Bench or CLI after a `RUN "NAME"`; without a shell, to BASIC.

Bench: `.FOR/R`, `.CBL/R`, `.APL/R` in -APPS ([MINIBENCH.md](../MINIBENCH.md)): RETURN (and the menu's first item, RUN) opens the source with `/R`, which runs it, then leaves it in the editor; the menu's OPEN loads it without running. APL runs `⎕LX` on a load only with `/R` or `)RUN`.

## Against their standards

**FORTRAN** ([FORTRAN 66, ANSI X3.9-1966](https://mirrors.meulie.net/bitsavers.org/pdf/ansi/X3/X3.009-1966_Programming_Language_-_FORTRAN.pdf), the standardised FORTRAN IV; [WATFOR](https://csg.uwaterloo.ca/sdtp/watfor.html)):

| | FORTRAN 66 / IV | ours | notes |
| --- | --- | --- | --- |
| INTEGER | yes | yes | 16 bits |
| REAL, DOUBLE PRECISION, COMPLEX | yes | REAL, COMPLEX | on the C64 |
| LOGICAL | yes | partly | `.TRUE.`, `.AND.`, ...; kept as integers |
| arrays | up to 3 dimensions | 2 | 0.18: column-major, as F66 |
| DO with a label, CONTINUE, GO TO, arithmetic IF | yes | yes | |
| computed and assigned GO TO | yes | no | |
| block IF / ELSE IF, DO WHILE, END DO | F77 / F90 | yes | |
| SUBROUTINE, FUNCTION, CALL, by reference | yes | yes | up to 8 arguments; no recursion (as in F66) |
| DATA | yes | partly | 0.18: whole scalars and arrays, `DATA A /1, 2/` |
| COMMON | yes | yes | 8 blocks, 48 variables; DATA may set them |
| EQUIVALENCE, BLOCK DATA | yes | no | |
| FORMAT, formatted WRITE, units | yes | yes | 0.27: `I F E A X H /`, texts, repeats, one level of groups; `READ` list-directed only |
| Hollerith, CHARACTER (F77) | yes | partly | `5HHELLO` in a FORMAT; text only in PRINT |
| WATFOR: compile in memory and run at once, clear errors | (WATFOR) | yes | RUN; BASIC-style messages with the line |

**COBOL** ([COBOL-74, FIPS 21-1](https://nvlpubs.nist.gov/nistpubs/Legacy/FIPS/fipspub21-1.pdf): the Nucleus and its modules):

| | COBOL-74 | ours | notes |
| --- | --- | --- | --- |
| the four divisions | yes | partly | IDENTIFICATION read and skipped; of ENVIRONMENT only `SELECT` counts |
| level numbers, groups, REDEFINES | yes | yes | groups and REDEFINES: 0.26 ([cobol/README.md](../../languages/cobol/README.md#groups-and-redefines-026)) |
| PICTURE 9 X A S V, editing (Z . -) | yes | yes | up to 36 digits (0.26: [Big numbers](../../languages/cobol/README.md#big-numbers-026)); no CR DB , * $ |
| MOVE, ADD, SUBTRACT, MULTIPLY, DIVIDE, COMPUTE | Nucleus | yes | ROUNDED accepted, truncates |
| IF / ELSE, conditions, sign tests | Nucleus | yes | END-IF and END-PERFORM (COBOL-85) |
| PERFORM THRU, TIMES, UNTIL, VARYING | Nucleus | yes | inline PERFORM (COBOL-85) too |
| GO TO, GO TO DEPENDING, ALTER | Nucleus | partly | DEPENDING ON: 0.26; no ALTER |
| DISPLAY, ACCEPT | Nucleus | yes | ACCEPT FROM TIME; no FROM DATE |
| forms: DISPLAY/ACCEPT AT, SCREEN SECTION | no (X/Open, COBOL 2002) | partly | 0.20: AT LINE/COL, WITH REVERSE-VIDEO ... AUTO, screens with VALUE/FROM/TO/USING ([cobol/README.md](../../languages/cobol/README.md#forms-020)) |
| OCCURS, subscripts (Table Handling) | 3 dimensions, INDEXED BY, SEARCH | partly | one dimension, up to 255; 0.16: a subscript is an expression, `X(I + 1)` (COBOL-85) |
| reference modification `X(3:2)` | no (COBOL-85) | yes | 0.16: of text items and their elements |
| Sequential I-O: FD, OPEN, READ, WRITE, CLOSE | module | partly | line sequential files (0.15), up to 5; FILE STATUS (0.26) |
| Relative I-O: OPEN I-O, REWRITE, DELETE, START | module | yes | 0.26; no INDEXED |
| dBase III `.DBF` files | no (a PC's format) | yes | release 0.80: a SELECT named `.DBF`, the items its fields, read by name or place, written whole at CLOSE ([cobol/README.md](../../languages/cobol/README.md#dbf-files-release-080)); XBASE's own format ([XBASE.md](XBASE.md)) |
| STRING, UNSTRING, INSPECT | COBOL-74 | no | |
| CALL (Inter-Program Communication) | module | ours | our extras by name |

**APL** ([APL\360 User's Manual](https://www.softwarepreservation.org/projects/apl/Books/196808_APL360%20Users%20Manual.pdf), [ISO 8485](https://www.iso.org/standard/15692.html), [APL2](https://www.softwarepreservation.org/projects/apl/Papers/OverviewOfAPL2)):

| | APL\360 / ISO | ours | notes |
| --- | --- | --- | --- |
| scalar functions, right to left | yes | yes | numbers: 32 bits with a decimal scale; no logarithms or circle functions |
| `⍳ ⍴ , ⌽ ⍉ ↑ ↓ ∊ ⍋ ⍒ ⍕ ⍎ /` and `\` | yes | yes | |
| reduce, scan, outer and inner product | yes | yes | no `⌿ ⍀` |
| arrays | any rank | rank 0-2 | |
| indexing `X[I]` | yes | yes | no indexed assignment |
| functions | `∇` definitions with lines and labels | braces (dfns, from Dyalog), guards, `⋄`, `∇` | one line each; tail calls |
| nested arrays, `⊂ ⊃ ¨` | APL2 | no | |
| workspaces: )SAVE )LOAD )CLEAR )VARS )FNS )ERASE | yes | yes | as text files; `⎕LX` |
| system names `⎕` | `⎕IO ⎕PP ⎕TS ⎕AI ...` | `⎕` input and output, `⍞` | and our extras (above) |

## Compared with Abacus COBOL

Abacus Software's COBOL 64 (by K. A. Alexander, Visionary Software, 1984) and COBOL 128 (1986), from the [COBOL 128 manual](https://rsp-italy.it/IT/Books/_contents/Abacus%20-%20COBOL128%20Software%20System%201986.pdf) (its COBOL 128 supplement, then COBOL 64's manual):

| | Abacus COBOL 64 / 128 | ours | worth adding? |
| --- | --- | --- | --- |
| the standard | a subset of ANSI 1974, level 1 | a subset of COBOL-74, with COBOL-85's END-IF and inline PERFORM | |
| how it runs | an editor, a syntax checker that makes a condensed intermediate code, an interpreter, a symbolic debugger (steps, 3 breakpoints, TRACE) | the source tokenized at RUN, then interpreted; MAKE: a program on its own | a TRACE could be cheap |
| PERFORM | paragraph [THRU] only | also TIMES, UNTIL, VARYING, inline | |
| COMPUTE | no | yes | |
| GO TO DEPENDING ON | yes | yes (0.26) | |
| data | levels 01-10 and 77, groups; OCCURS up to 3 subscripts, INDEXED BY | 01, 77, groups (0.26); one subscript | |
| numbers | up to 18 digits | up to 36 digits (0.26) | |
| files | SEQUENTIAL and RELATIVE (random by key), the printer | line sequential files (0.15), dBase III `.DBF` tables (release 0.80), RELATIVE (0.26) | |
| C128 | the same system with its overlays held in memory, 40 or 80 columns | COBOL128: the same, 40 or 80 columns (the screen it starts on); 0.22: the source in bank 1 while it runs, 14 KB for the source and 14 KB to run in | |
| extras | ACCEPT of one key, a numeric filter | the CALLs above | |

## Compared with the IBM 1401's

The 1401's side from [Wikipedia's IBM 1401](https://en.wikipedia.org/wiki/IBM_1401) and [Fortran](https://en.wikipedia.org/wiki/Fortran) (2026-12-20); IBM's manuals not read, so the 1401 languages' own features (number types, FORMAT, group items) are not compared here: against their standards, [above](#against-their-standards).

| | IBM 1401 (1959) | ours (C64) |
| --- | --- | --- |
| memory | 1,400 to 16,000 characters of 6 bits (and a word mark, parity) | 64 KB; the languages get 20-25 KB ([Memory](#memory)) |
| speed | one character per 11.5 µs; two N-digit numbers added in 2N cycles (23N µs) | 1 MHz; 16-bit binary in a few µs, decimal in software |
| arithmetic | decimal in hardware, on fields of any length | FORTRAN 16-bit integers, `REAL`, `COMPLEX`; COBOL decimal, up to 36 digits |
| FORTRAN | FORTRAN II in 8,000 characters: the 63-phase compiler (Haines, 1965), from tape or a 2,200-card deck; floating point, subscripts, I/O and function references interpreted at run time. FORTRAN IV in 12,000, with four tapes or a 1311 disk | in memory: edit, RUN, errors with the line; MAKE writes a program; source 8,007, program 15,882 bytes |
| COBOL | at least 4,000 characters and four tape drives | one disk drive; 19,058 bytes for the source, its tokens and the items |
| working | cards in, a listing out, a run later | at the keyboard, in seconds |

## Benchmarks

The BENCHMARKS folder on the disk (`languages/benchmarks/`): six small programs, each written the same way in FORTRAN (`.FOR`), COBOL (`.CBL`), APL (`.APL`), FORTH (`.FTH`, `INCLUDE LOOP`), SNOBOL (`.SNO`), MASM64 (`.ASM`) and BASIC V2 (`.BAS`, text for CBASIC; the name alone, a program for BASIC), each printing its result and the time it took (the timer above; BASIC's `TI`). [CLAY64](CLAY64.md)'s, compiled on the PC, are in `clay/benchmarks/`. `python3 tools/langbench.py [LANGUAGE ...]` runs them all in VICE and prints the table:

- **LOOP**: count to 10000 in a loop (APL: by tail recursion, 10000 calls).
- **SIEVE**: the primes up to 250, Eratosthenes' way (53; APL: with whole vectors, a mask per number up to 15).
- **MULT**: the 30 by 30 times table, each product mod 7, added up (2361; APL: `+/+/7|(⍳30)∘.×⍳30`).
- **FILL**: the 1000 cells of the screen filled with balls, one PLOT (BASIC: two POKEs) at a time (SNOBOL has nothing for it).
- **ORDER**: 100 numbers put in order by an insertion sort (APL: `X[⍋X]`; its `⍋` is an insertion sort too, in machine code). Written for what APL is good at.
- **TEXT**: the words of `THE OLD MAN AND THE SEA AND THE OLD SHIP`, taken out one by one and counted, and those that are `THE`, 30 times over (300 and 90; FORTRAN, which has no text variables, on letter codes; APL with whole vectors, no words taken out).

Jiffies (1/60 s; fewer is faster), FORTRAN 0.27 (C128 0.29), COBOL 0.26 (0.28), APL 0.24, FORTH 0.08, CBASIC 0.03, SNOBOL 0.01, MASM64 0.01, CLAY64 and BASIC V2 measured 2026-12-28, the C128's 2026-12-29 (`tools/langbench.py c128`), CBASIC128's 2027-01-01, BASIC 7 2026-12-13, in VICE 3.10, PAL, x64sc (a C64) and x128 (C128 mode, 40 columns, 1 MHz; there the BASIC programs run in BASIC 7):

| C64 | MASM64 | CLAY64 | FORTH | FORTRAN | CBASIC | SNOBOL | APL | COBOL | BASIC V2 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| LOOP | 13 | 19 | 109 | 175 | 212 | 1408 | 2077 | 2457 | 2501 |
| SIEVE | 1 | 2 | 14 | 23 | 31 | 150 | 173 | 361 | 345 |
| MULT | 21 | 21 | 106 | 109 | 119 | 596 | 152 | 613 | 868 |
| FILL | 2 | 2 | 86 | 102 | 144 | - | 966 | 845 | 2439 |
| ORDER | 4 | 4 | 73 | 108 | 197 | 936 | 431 | 1587 | 2587 |
| TEXT | 2 | 2 | 41 | 46 | 189 | 158 | 689 | 540 | 994 |

![The languages' speed on the C64: times as fast as BASIC V2 in LOOP, SIEVE, MULT, FILL, ORDER and TEXT; `tools/langchart.py` draws it](../img/speeds_lang.svg)

| C128 mode | FORTH128 | FORTRAN128 | CBASIC128 | SNOBOL128 | APL128 | COBOL128 | BASIC 7 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| LOOP | 114 | 182 | 221 | 1555 | 2238 | 2641 | 3227 |
| SIEVE | 15 | 24 | 33 | 170 | 197 | 389 | 457 |
| MULT | 112 | 114 | 125 | 640 | 160 | 661 | 1104 |
| FILL | 109 | 109 | 151 | - | 1012 | 916 | 2887 |
| ORDER | 77 | 113 | 205 | 1044 | 450 | 1716 | 3497 |
| TEXT | 42 | 48 | 197 | 173 | 742 | 583 | 1359 |

![The languages' speed in C128 mode: times as fast as BASIC 7 in LOOP, SIEVE, MULT, FILL, ORDER and TEXT](../img/speeds_lang128.svg)

MASM64's and CLAY64's are machine code: 40 to 1200 times BASIC's speed (1 or 2 jiffies are the timer's own grain). CLAY64 is as fast as the assembler written by hand in all but LOOP. SNOBOL's is 1.5 to 3 times BASIC's speed, 6 times in TEXT, which is what it is for: faster there than CBASIC, APL and COBOL. FORTRAN's compiled code is 8 to 24 times BASIC's speed, FORTH's (compiled as it is typed) as fast or faster; COBOL's interpreter is about BASIC's speed in LOOP and SIEVE, 1.4 times in MULT, 1.6 times in ORDER, almost 3 times in FILL; APL is faster than BASIC in all of them: a little in LOOP, twice in SIEVE and FILL, 6 times in MULT and ORDER, where whole arrays do the work (0.24: whole numbers skip the decimal arithmetic, in braces too). C128 mode is about 4% slower, SNOBOL 10% (the 128's heavier IRQ; BASIC 7 is 25-35% slower than BASIC V2).

CBASIC against BASIC V2, in its examples too ([CBASIC.md](CBASIC.md)):

![CBASIC's speed: times as fast as BASIC V2 in the examples and the benchmarks](../img/speeds_cbasic.svg)

## To discuss: a design session

**Proposals with measurements and prototypes: [PROPOSALS.md](../PROPOSALS.md).**

After MASM64 and SNOBOL, perhaps:

- **The editor**, one for all ([EDITORS.md](EDITORS.md)). Its planned place, $C000-$CBFF, holds tables of APL (0.24), FORTH (0.08) and COBOL (0.26) now: in an editor of its own overlay, or the tables elsewhere.
- **With the system**: starting, coming back, suspend, assigns, the clipboard, the REU, help.
- **Runtimes and libraries**: what each language has (`rt.asm`, `real.asm`, `cplx.asm`, `fmt.asm`, `dbf.inc`, `bcd.asm`), what could be shared, and with other programs. CLAY64 could handle them (the user): it knows each procedure's registers, zero page and memory, so it could write a library's jump table and its description, and check that nothing overlaps. A first small case, designed: display lists, one driver for all ([FORTH.md](FORTH.md#display-lists-rasterfth-designed-for-after-086)).
- **Sound, one way for all sound apps** (the user, 2026-12-29: "unifying sound handling over sound apps. harmonic sounds really good"): finding the SIDs, giving out voices, instruments and their file formats, effects, playing at a steady rate. KLING, KLANG, MIDIPLAY, ORGEL with HARMONIX, and DRUM each have their own now. First step: a table of what each does and what they share, HARMONIX's sound the measure.
- **Smaller languages, in pieces loaded as needed** ([PARTS.md](PARTS.md), with sizes): a core, and optional parts brought in when a program uses them: at its start (one pass over the source tells which), or paged from the REU or the drive. COBOL's are built (0.27): 5.4 KB more for a plain program. Also the editor while a program runs, and MAKE leaving out what is not used. With the resident drivers' free slots (`docs/XDOS.md`). Compiled code kept on the disk and used when it fits, designed for FORTH: [FORTH.md](FORTH.md#compiled-files-include-once-then-load-designed-for-after-086).
- **Symbol tables**: one format for names and addresses (MASM64 step 2 makes it: the ROM's names, a program's own labels), read by MASM64, the monitors and CLI (`SET`, `SHOW`); could the compilers write their variables and line numbers in it too?
- **Going to a name in the editor** (the user, 2026-12-28; as Unix tags): finding a place in a long source takes too much time now. A key lists the names a program defines (FORTRAN's `SUBROUTINE` and `FUNCTION`, COBOL's paragraphs and sections, FORTH's `:` words, APL's `∇` functions, XBASE's `PROCEDURE`, SNOBOL's and MASM64's labels, CBASIC's `REM` headings and `GOSUB` targets); typing narrows it, RETURN goes to the line; on a name in the text, a key goes to where it is defined, and one goes back. **Built** for FORTRAN, COBOL, CBASIC, MASM64, SNOBOL and PROLOG, also across a program's files ([the manual](manuals/EDITOR.md#going-to-a-name), [how](EDITORS.md)). **No table kept**: each language gives the shared editor one small routine, "does this line define a name, and which?", and the editor reads the source when asked, so the list is never out of date and works before a compile. The table a compile makes (names, addresses, lines) is for the debugger, and for names in other files: a tags file for a program in several parts. FORTH's compiled files can be that as they are ([FORTH.md](FORTH.md#compiled-files-include-once-then-load-designed-for-after-086)).
- **Programs in several files** (the user, 2027-01-01): [below](#programs-in-several-files).
- **Debugging**: MASM64 has its monitor; what do the others get? Stopping at a line, one line at a time, seeing and changing variables, a trace. An interpreter (COBOL, APL) can do it itself, compiled code (FORTRAN, CBASIC) needs its line numbers and symbols. The same commands and keys in all.
- **More languages?** (the user, 2026-12-28: Prolog? "we tend to like ones which bring something new and interesting".) By what each would bring: **Prolog** (facts and rules, questions answered by search; recommended first; step 1 built: [PROLOG.md](PROLOG.md)), **a Lisp** (ALJABR64's core opened: programs that are lists), **MML or a small music language** (closest to the sound apps), **Smalltalk-like objects** (too big for 64 KB, perhaps with the REU). Pascal, C, Comal: good, but nothing new beside FORTRAN and CBASIC.
- **A real test: the languages one after another** (the user, 2026-12-29): a CLI batch file that runs a program in each language in turn. Does each one start, end and come back to CLI by itself, leave the memory, the REU, the assigns, the screen and the SID as the next one needs them, and does an error stop the batch? First to settle: how a language runs a program given on the line and ends (`FORTRAN PRIMES /R`?).
- **Languages kept in the REU** (the user, 2026-12-29): a language, or parts of it (the editor, the compiler, the runtime, the tables), stays there after its first start, so it is back at once; with the pieces above, only what is not there comes from the disk. To settle: how much room each may take, what goes first when it is full, how an old copy is known.
- **The ROMs' room** (the user, 2026-12-29): what of ours could live in ROM areas nobody needs, once the ROMs are in RAM. PATCH64 has mapped them ([where patches can go](../PATCH64.md#where-patches-can-go)): the tape's 1.4 KB and RS-232's 0.7 KB with the stock KERNAL; JiffyDOS uses the tape's itself. To weigh: that RAM is xdos64's library and the languages' now, and a KICK64 or an Ultimate's own KERNAL image could carry ours without it.
- **Languages mixed in one program**, where it makes sense: MASM64 for a function of another language's.

## Programs in several files

The user (2027-01-01): "split big programs into smaller parts stored in separate files": less memory while editing, easier to manage, faster LOAD and SAVE; "have one of the parts (main file) specify other parts"; the editor goes to a name in another file; parts compiled from disk, the result kept in a file and "loaded (linked, maybe relocated as well)". Built: FORTH's `INCLUDE`, MASM64's `.INCLUDE`, and since 2027-01-01 [FORTRAN's](FORTRAN.md#include) and [COBOL's `COPY`](manuals/COBOL.md#copy). The rest is a proposal.

It changes the limit: today text and program share the memory, and the text in the editor must be the whole program. With parts only the one being edited is there.

**1. The compiler reads parts from disk.** Each language in its own way:

| Language | The main file says |
| --- | --- |
| FORTH, MASM64, FORTRAN | `INCLUDE NAME`, `.INCLUDE "NAME"`, `INCLUDE 'NAME'`: there |
| COBOL | `COPY NAME.`: there |
| SNOBOL | `-INCLUDE "NAME"` |
| XBASE | `SET PROCEDURE TO NAME`, dBase's |
| PROLOG | `:- include(name).` |
| APL | a list of files with functions |
| CBASIC | `REM ** IN NAME`: BASIC itself skips it. Hardest: line numbers and variables are common to all parts |

An error names the file and its line (MASM64: `IN 30 OF PARTS`).

**2. The editor knows the main file** (built, 2027-01-01, for FORTRAN, COBOL and MASM64). `RUN` and `MAKE` compile that one, whatever part is in the editor, saving the part first if it was changed. Going to a name looks here, then in the parts, loads the right one and goes to the line; one key goes back. Not built: with an REU the parts stay there, and changing between them is instant.

**3. Compiled parts** (the design, with optional pieces of a language: [PARTS.md](PARTS.md)), kept beside the source and made again when it changed, as designed for [FORTH](FORTH.md#compiled-files-include-once-then-load-designed-for-after-086).

- **Same place, first**: a part is good for the address it was made at; a part before it that grows makes it anew. No linker.
- **Moved, later**: CBASIC128 does it already for its runtime: built for two addresses, and a list of the bytes that differ, 1 KB for 11.5 KB of code ([CBASIC.md](CBASIC.md#the-bitmap-step-d)). The same way would make any compiled part movable.
- **Linked**: a part also lists the names it defines and the ones it needs. That list is the tags file for the editor and the debugger's table too.
- **FORTRAN fits best**: `SUBROUTINE` and `FUNCTION` stand alone and share only their arguments: and `COMMON` (0.29), whose lines go into a small file that every part includes.

**To watch**

- A compiler with two passes reads each part twice: slow on a 1541 without an REU. Read once and kept as tokens, or compiled parts.
- The names' tables grow with the whole program, not with the part: to measure, language by language.
- One letter's difference in a part compiled long ago must be seen: size in blocks is not enough; a sum of the text, kept in the compiled file.

**Order proposed**: step 1 in FORTRAN and COBOL, where programs get long (done); then step 2 in the shared editor, so all languages get it at once; step 3 in FORTH (designed) and FORTRAN.
