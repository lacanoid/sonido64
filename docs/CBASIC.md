# CBASIC: Compiled BASIC

**Steps 1 to 3 are built** (0.03, 2026-12-28, `CBASIC.R64` on the lang1 disk; [README](../languages/cbasic/README.md), [manual](../languages/cbasic/manual.md)): BASIC V2, in an app like our other languages. `RUN` compiles, then runs: the same results as BASIC, faster.

```
10 FOR I=$0400 TO $07E7
20 POKE I,81:NEXT
RUN
COMPILING...
```

## Like the other languages

The user: "we should make it work like other languages alltogether and call it CBASIC", "make it like other languages, with editor, etc..."

- **FORTRAN's editor** (`languages/editor.asm`): numbered lines, the scrolling `LIST`, `RUN`, `LOAD`, `SAVE`, `DIR`, `RENUM`, the F-keys, RUN/STOP + RESTORE; not BASIC's `READY.` with direct commands.
- **`.BAS` files**: PETSCII text with the line numbers (FORTRAN's have none; `GOTO` needs them). `CBASIC NAME`, `CBASIC NAME /R`; from Bench RETURN runs one. `LOAD` reads BASIC's own programs (tokenized PRGs), too, and makes them text; `SAVE` alone then asks for a name, so the original stays.
- **An error** found when compiling is BASIC's message with the line, before anything has run (BASIC runs up to it).
- **`MAKE "NAME"`** (0.03): a program of its own. **`RUN "NAME"`** (2026-12-28): any program, then back to the text, its name and its unsaved mark. The program and our own file load over the text, so it is kept in the REU, else under the BASIC ROM (8 KB); longer, it is loaded again from its file or asked about ([how](../languages/cbasic/README.md#how-it-works)).

## What to expect

FORTRAN's compiled code runs the [benchmarks](LANGUAGES.md#benchmarks) 8 to 25 times as fast as BASIC, but its numbers are always 16-bit integers. BASIC's are not, so CBASIC will be slower than FORTRAN on the same program. The most is gained in loops, `IF`, `GOTO` (no line search), `PEEK` and `POKE`; the least where the ROM does the work: `SIN`, division, long strings, `PRINT`, the disk.

**The test for going on**: at least 5 times BASIC's speed on LOOP, SIEVE and FILL. Passed, by the patterns alone and by the compiler.

## Tried: the speed

2026-12-27, `languages/cbasic/`: the numbers' runtime (`rt.inc`), and the benchmarks turned into the compiler's patterns by a small script on the PC (`gen.py`), a call for each operation, nothing tuned by hand. Jiffies, VICE 3.10, PAL; the results are the same as BASIC's in all seven. The compiler itself then gave the same on the C64: LOOP 213, SIEVE 30, MULT 121, FILL 145, GOSUB 123, THIRDS 298, SQUARES 237. Not yet run on the Ultimate.

| | BASIC | as designed | with the two below | times as fast |
| --- | ---: | ---: | ---: | ---: |
| LOOP | 2501 | 213 | 213 | 11.7 |
| SIEVE | 350 | 28 | 28 | 12.5 |
| MULT | 900 | 278 | 120 | 7.5 |
| FILL | 2682 | 418 | 147 | 18 |
| ORDER (0.03, 2026-12-28) | 2588 | - | 197 | 13 |
| GOSUB (3000 calls, an `IF`; BASIC searches past 30 lines) | 3005 | 104 | 103 | 29 |
| THIRDS (`S=S+I/3`, 1000 times) | 439 | 298 | 298 | 1.5 |
| SQUARES (`S=S+I*I`, past 32767) | 357 | 237 | 237 | 1.5 |

**The examples** (0.03; the same file runs in both, all but CLOCK), seconds:

| | BASIC | CBASIC | times as fast |
| --- | ---: | ---: | ---: |
| BALLS (50 moves of 8 balls) | 33.55 | 2.47 | 14 |
| MANDEL | 383.7 | 38.3 | 10 |
| PRIMES (to 2000, printing them) | 42.5 | 7.3 | 6 |

![CBASIC's speed: times as fast as BASIC V2 in the examples and the benchmarks; `tools/langchart.py` draws it](img/speeds_cbasic.svg)

- **Fast enough**: over 5 times on LOOP, SIEVE and FILL, even as first designed. Fractions and large numbers gain little: the ROM does that work.
- **Two additions, to keep**: `INT(A/B)` of whole numbers divided as integers; `POKE 55296+A` added as a 16-bit address (55296 is no signed integer, so it went through floating point).
- **The same numbers**: 41 values, every pair, by `+ - * /`, `INT(A/B)` and compared (about 10,000 sums): no bit different from the ROM's (`check.s`).
- **Size**: the seven programs are 867 bytes in BASIC, 1977 compiled, and the runtime so far 1.4 KB and its tables.
- **Still faster if wanted**: the commonest operations written out in place of a call, at the cost of size.

## Numbers

The rule: **the same results as BASIC**. A variable in BASIC is a floating point number, and a compiler cannot always tell that it stays whole and small (`S=S+P`). So there are two kinds:

- **Sure to be 16-bit**: `A%`, the variables of `REM ** FI` (Directives, below), `PEEK`, comparisons, a `FOR` counter whose limits and step are whole constants and which nothing else sets. Plain 16-bit code, as FORTRAN's.
- **All others: a whole number while it can be.** 5 bytes, as BASIC's. The first byte (the exponent) 0 means that the next two are a 16-bit integer; else it is BASIC's own format. `+`, `-`, `*` and comparisons take a short integer path; a result that does not fit, a fraction or a `/` goes on in the ROM's floating point. `INT` brings it back to an integer. Nothing is lost: floating point holds every 16-bit integer exactly. A cleared variable is integer 0.

**Hex numbers** (the user's idea): `$` before a number, `POKE $D020,0`, `FOR I=$0400 TO $07E7`, one to four digits. Always an integer, 0 to 65535, worked out when compiling. It is not in BASIC V2 (there `?SYNTAX ERROR`), so a program with it runs only here or compiled. `A$` is no conflict: there the `$` comes after a name. BASIC stores `DEF` inside a number (`$DEF0`) as the keyword's token; the compiler takes it back as three digits.

## Directives

Blitz!'s, so that programs written for it compile here (the user, 2026-12-27: "blitz! compatible explicit compile directives"; the list below reviewed by the user). They are `REM` lines, so BASIC passes over them; `::` is not.

| Directive | Here |
| --- | --- |
| `REM ** FI A,B,C` (Blitz! 128's) | these variables are integers, as if written `A%`; most useful for loop counters and sums the compiler cannot be sure of |
| `REM ** KF $3000-$3FFF,...` (ours) | keep free: code, variables and strings go round this memory (sprites, letters, a bitmap). The user's idea. The code stays in one piece: it goes to the first free stretch that holds it, the strings to the longest left |
| `REM ** DL` (ours) | empty `FOR` loops from here on take BASIC's time (within 2%: 62 jiffies for 1000 turns, 80 with `NEXT I`). The user's idea |
| `REM ** SE`, `REM ** SA` | RUN/STOP on, off. **On** at the start, as in BASIC (Blitz!: off) |
| `:: command` | the rest of the line is left to the BASIC interpreter when it runs ([below](#lines-for-the-interpreter)) |
| `REM ** NE`, `IE`, `IA` | accepted, nothing done (Blitz!: no list of `::` lines; `INPUT` in the runtime or not, which the compiler sees by itself) |
| `REM ** SP n`, `NG`, `RI` | not supported: a warning with the line (a dongle; the C128's graphics screen and input buffer) |

- **`FOR I%=1 TO 100`**: allowed, as in Blitz!; `?SYNTAX ERROR` in BASIC.
- **Integer variables hold -32768 to 32767**, as BASIC's `A%`; a result outside is `?ILLEGAL QUANTITY ERROR`, as there. **Addresses** (proposed): a hex number goes in as its 16 bits, and `POKE`, `PEEK`, `SYS` and `WAIT` take an integer's 16 bits as 0 to 65535. So `A%=$D020:POKE A%,0` works, though `PRINT A%` shows -12256. BASIC refuses negative addresses, so no working program changes.

Sources: the [Blitz! 128 manual](https://archive.org/stream/Blitz_BASIC_Compiler_for_the_Commodore_128_1985_Skyles_Electrical_Works/Blitz_BASIC_Compiler_for_the_Commodore_128_1985_Skyles_Electrical_Works_djvu.txt), the [C*Base guide](https://cbasereferenceguide.github.io/development/bpp-plus-preprocessor/language-specification/blitz-basic-compiler/), [notes on the C64's](https://www.kmoser.com/bbs/docs-blitz.php); the C64's own manual not found.

### Lines for the interpreter

The rest of a line after `::` stays in the program, tokenized, and the ROM runs it (through NEWSTT, so commands added to BASIC by IGONE should work: not tried).

- **Variables**: the simple ones a line names are copied to BASIC's own before it and back after it, so both sides see the same A, A%, A$. Arrays and `DEF FN` are BASIC's own; a line that names one of the program's arrays is refused, not silently wrong.
- **`REM ** FI`** variables are whole numbers again when the line is done, not within it.
- **Refused** when compiling, with the line: what needs BASIC's program or ends it (`GOTO`, `GOSUB`, `READ`, `CLR`, `LIST`, `LOAD`...; [the list](../languages/cbasic/manual.md#lines-for-basic-itself)).
- **`END`, `STOP`, an error, RUN/STOP** in it: as in the rest of the program.
- **Cost**: 366 bytes and 1 KB of room for BASIC's variables once, about 25 bytes and 5 to 7 a variable for each line; a program without `::` is as long as before.
- An old program with an empty statement (`A=1::B=2`) still gives BASIC's results; with a `GOTO` behind the `::` it is now refused: take one colon out.

## Variables and strings

- **Numbers**: a fixed address each, no search by name.
- **Strings**: as in BASIC, a length and an address in the variable; the texts in our own room, not the ROM's. Each text has its owner's address before it, so making room is one pass over the texts, however many strings there are (BASIC's takes seconds with hundreds). An assignment hands a new text over instead of copying it. Up to 10 half-made strings in one expression (BASIC: 3).
- **Arrays**: up to 12 dimensions, 5 bytes an element, down from the top of the same room; made at `DIM` or, to 10, when first used.
- **`DATA`** stands in the code as text, read as BASIC reads it; `INPUT` keeps `?REDO FROM START`, `?EXTRA IGNORED` and `??`.

## Control

- **`GOTO`, `GOSUB`, `ON`**: jumps to addresses known when compiling. A missing line is an error then, with the line number.
- **`FOR`**: its own small stack (variable, limit, step, address), a mark on it for each `GOSUB`. So BASIC's habits hold: a loop left by `GOTO`, the same variable started again, a `RETURN` out of a loop, one `NEXT` for two loops. `NEXT` looks at the top entry first.
- **RUN/STOP**: looked at in `NEXT` and jumps backwards, not in every statement.
- **Errors when it runs**: BASIC's messages with the line (`?ILLEGAL QUANTITY ERROR IN 120`). A table of addresses and lines, read only when an error comes, so it costs memory and no time.

## The BASIC ROM

It stays in while a compiled program runs, so the program and its data are below $A000. All calls by name, each with the zero page it touches ([ROM.md](ROM.md)):

| For | Routines | In rom.inc |
| --- | --- | --- |
| integer to floating point and back | GIVAYF, SNGFLT, QINT, INT | yes |
| arithmetic | FADD, FSUB, FMULT, FDIV, FPWRT, FCOMP, NEGOP, MOVFM, MOVMF, MOVFA, MOVAF, CONUPK | yes |
| functions | SQR, LOG, EXP, SIN, COS, TAN, ATN, RND, ABS, SIGN | yes |
| numbers read and printed | FIN, FOUT, LINPRT | yes |
| `TI$` read and set | GETTIM, FOUTIM, TIMSET (FAC $61-$66, $5D-$5E, $70-$71, INDEX $22-$23, the text at $00FF) | yes |

The compiled code's own zero page is outside what these write: $3B-$46 and $49-$4D (the interpreter's, which does not run) and $FB-$FE.

## How it compiles

**Twice through the source.** The first pass finds the variables, the constants, the lines and every address; the second writes the code. Up to 255 variables, 255 constants and 64 arrays.

**Where it all goes** ([the map](../languages/cbasic/README.md#memory)): the compiler is under the BASIC ROM, the runtime at $C000 and at $9000, so the source and the compiled program share 21 KB. **With an REU** (and xdos64) `RUN` keeps source and editor there and the program has 32 KB; `MAKE` writes its file as it goes, so it needs no REU. Room for about 18 KB of text either way; `RUN` without an REU: about 8 KB.

The core is new, in ca65; the editor is the languages'.

## What it cannot do

It says so and names the line, and writes nothing:

- `LIST`, `CONT`, `NEW` in a program
- commands added to BASIC (Simons' BASIC, JiffyDOS's `@`)

It cannot see these, so the manual must tell:

- `POKE`s into BASIC's own memory or the program's lines, `SYS` to a routine that expects BASIC's variables
- machine code in the program's file after its last line: warned about when there are more bytes than BASIC's end
- programs that wait with an empty loop (`FOR I=1 TO 500:NEXT`): they wait less, but for `REM ** DL`
- memory used by `POKE` or the VIC: `REM ** KF`

## In run64

- **Made from CLI**: `CBASIC NAME [NEW] /M [/Dn]` makes the file (no second name: `NAME.CMP`) and comes back; an error stays in the editor with the text.
- **`LOAD "NEXT",8`** in a made program ends it, and BASIC loads and runs the next one.
- The made program starts and ends as FORTRAN's MAKE does: back to the shell that ran it, its arguments in BUF where a BASIC program finds them ([SHELL.md](SHELL.md#arguments)). REMX lines at its start are kept, so its letters and template stay.

## Our own extras

What the other languages have ([the table](LANGUAGES.md#our-own-extras)) and CBASIC does not yet (the user, 2026-12-27, asked which). The names are proposals; a program with them no longer runs in BASIC. `@` in place of `LOCATE` is the user's choice: `AT(` could be a program's own array. `PLOT` followed by `=`, `(`, `$` or `%` is still a variable.

| | Now, with POKE and PEEK | Proposed |
| --- | --- | --- |
| screen, colours | `PRINT CHR$(147)`, `POKE $D020,B`, `POKE 646,C` | `CLS`, `COLOR B,S`, `INK C` |
| the cursor; characters straight to the screen | **`PRINT @X,Y;"HI"`, `PLOT X,Y,CH[,C]`** (0.02) | `TEXT X,Y,"HI",C`; `SCREEN(X,Y)`, `SCOLOR(X,Y)`, `ROW()` |
| sound | the SID's registers | `SOUND HZ,T`, `NOTE HZ`, `QUIET`, `VOLUME`, `VOICE`, `WAVE` |
| waiting | `TI` in a loop | `PAUSE T` (`WAIT` is BASIC's own) |
| keys, joystick, mouse | `PEEK(197)`, `PEEK($DC00)`; the mouse no | `KEY()`, `GETKEY()`, `JOY(P)`, `MOUSE(N)` |
| disk, clock, SYS with registers | no | `DOS "S0:X"`, `IDOS()`, `CLOCK H,M,S` |

`RND(N)`, `TI`, `ST`, `PEEK` are BASIC's own; `MAKE` and `RUN "NAME"` are there. FORTRAN's routines (`languages/rt.asm`) can be taken over.

## Steps

| Step | What | Shown by |
| --- | --- | --- |
| 1, **done** | numbers `+ - * / ^`, `REM ** FI`, hex numbers, comparisons, `AND OR NOT`, the number functions, arrays of one dimension; `IF`, `FOR`, `GOTO`, `GOSUB`, `PRINT`, `PEEK`, `POKE`, `TI`; the editor, `.BAS` files | the benchmarks and 13 test programs, the screens compared with BASIC's |
| 2, **done** | strings and their functions, all arrays, `INPUT`, `GET`, `DATA`, `ON`, `DEF FN`, `TI$`, `FRE`, `POS`, `CLR`, `SYS`, `RUN` in a program; `PRINT @`, `PLOT` | 16 more test programs, the screens compared with BASIC's |
| 3, **done** (0.03) | `MAKE`; BASIC's own PRG files; files (`OPEN` to `CLOSE`, `CMD`, `ST`), `USR`, `WAIT`, `LOAD "NAME",8,1` | 6 more test programs with files, the screens compared with BASIC's; made programs run from BASIC and CLI |
| 3, **done** (0.03) | **larger programs**: the REU, `MAKE` straight to disk, stubs; `REM ** KF`, `DL`; the lines done and the time shown | programs of 5, 12 and 18 KB with BASIC's results, by `RUN` and `MAKE`; the tests again in three ways (plain, stubs, REU) |
| 3, **done** (0.03) | `LOAD` of the next program, `/M` from CLI | made programs that chain, run from CLI |
| 3, **done** (0.03, 2026-12-28) | `RUN "NAME"`; `::` | 10 more test programs, compared with BASIC's ROM where BASIC can run them; `RUN "NAME"` and back from CLI, with and without an REU |
| Next, designed | C128 mode, with BASIC 7's commands | [below](#cbasic-for-basic-7-the-c128) |

## CBASIC for BASIC 7, the C128

**A design, nothing built** (the user, 2027-01-01: "and cbasic for basic 7"). `CBASIC128`: BASIC 7 programs, compiled; 40 or 80 columns, FAST too.

**What helps.** BASIC 7's ROM has a fixed table of 56 entries at $AF00 (read from the ROM): the arithmetic, the functions, `CRUNCH`, `FRMEVL`, lines and circles. CBASIC's 28 calls into BASIC V2's ROM have their twins there, or close by. MASM128, XBASE128 and the others have tried the C128's memory, screens and interrupts.

**BASIC 7's 172 words, four ways** (V2's 76 included):

| | Words | How |
| --- | --- | --- |
| V2's | all CBASIC has now | as now |
| control and functions | `DO LOOP WHILE UNTIL EXIT`, `ELSE`, `BEGIN BEND`, `GETKEY`, `SLEEP`, `HEX$ DEC INSTR XOR ERR$ POINTER`, `PRINT USING` | compiled: here is the speed |
| the ROM's own work | `GRAPHIC DRAW BOX CIRCLE PAINT CHAR COLOR SCALE SSHAPE GSHAPE`, `SPRITE MOVSPR SPRSAV`, `SOUND PLAY ENVELOPE FILTER TEMPO VOL`, `WINDOW`, `DOPEN` ... `RECORD`, `BLOAD BSAVE`, `BANK FAST SLOW`; `RGR RDOT JOY POT PEN BUMP RSPRITE` ... | the values are computed by compiled code, then the ROM gets a short tokenized line with the numbers in, as `::` does now |
| not in a program | `AUTO DELETE RENUMBER KEY HELP TRON MONITOR SPRDEF`; `TRAP RESUME COLLISION` later | said at the line |

**Memory.** BASIC 7's ROM covers $4000-$BFFF, where the program would be, and the 40-column bitmap takes $1C00-$3FFF. So:

| Bank 0 | |
| --- | --- |
| $1300-$1BFF | the ways into the ROM: the ROM in, the call, the RAM back (about 12 cycles; an `FADD` is some hundreds), and what an interrupt needs |
| $1C01-$3FFF | the editor and the compiler; a running program's own start, or its bitmap |
| $4000-$BFFF | the program and its data, 32 KB; the runtime's rest at the top |

Bank 1 keeps the source while a program runs (as FORTRAN128), and BASIC's own variables for the ROM's lines. Numbers for the ROM go through the zero page: it reads its operands from bank 1, where ours are not.

| Step | What | Shown by |
| --- | --- | --- |
| A | CBASIC as it is, on the C128: the same language, the ROM by $AF00 | the same test programs, the screens compared with BASIC 7's; the benchmarks at 1 and 2 MHz |
| B | control and functions | new test programs, compared with BASIC 7 |
| C | the ROM's commands | programs that draw, play and move sprites, seen in VICE |
| D | `MAKE`; `RUN "NAME"`; `TRAP` if it is not dear | made programs from BASIC 7 and CLI128 |

Without an REU nothing is different: bank 1 is there on every C128.

## To decide

| Question | Proposed |
| --- | --- |
| The made file's name | **built**: the one given to `MAKE` (an older file is replaced, as FORTRAN does); from CLI the second argument, else `NAME.CMP` (Blitz!'s `C/NAME` would look like a folder) |
| `NAME.CMP` is there already | ask, as COPY's `/Q`; `/F` writes over it |
| Stop at the first error, or list them all | `RUN`: the first, as BASIC; `MAKE`: all |
