# CBASIC: Compiled BASIC

**Steps 1 to 3 are built** (0.03, 2026-12-28, `CBASIC.R64` on the lang1 disk; 2027-01-01 `CBASIC128` for the C128's own mode, [below](#cbasic-for-basic-7-the-c128); [README](../../languages/cbasic/README.md), [manual](../../languages/cbasic/manual.md)): BASIC V2, in an app like our other languages. `RUN` compiles, then runs: the same results as BASIC, faster.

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
- **`MAKE "NAME"`** (0.03): a program of its own. **`RUN "NAME"`** (2026-12-28): any program, then back to the text, its name and its unsaved mark. The program and our own file load over the text, so it is kept in the REU, else under the BASIC ROM (8 KB); longer, it is loaded again from its file or asked about ([how](../../languages/cbasic/README.md#how-it-works)).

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

![CBASIC's speed: times as fast as BASIC V2 in the examples and the benchmarks; `tools/langchart.py` draws it](../img/speeds_cbasic.svg)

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
| `REM ** SE`, `REM ** SA` | not built, a plain remark: RUN/STOP is always on, as in BASIC (Blitz!: off at the start, these switch it) |
| `:: command` | the rest of the line is left to the BASIC interpreter when it runs ([below](#lines-for-the-interpreter)) |
| `REM ** NE`, `IE`, `IA` | accepted, nothing done (Blitz!: no list of `::` lines; `INPUT` in the runtime or not, which the compiler sees by itself) |
| `REM ** SP n`, `NG`, `RI` | not supported, a plain remark (a dongle; the C128's graphics screen and input buffer) |

- **`FOR I%=1 TO 100`**: allowed, as in Blitz!; `?SYNTAX ERROR` in BASIC.
- **Integer variables hold -32768 to 32767**, as BASIC's `A%`; a result outside is `?ILLEGAL QUANTITY ERROR`, as there. **Addresses** (proposed): a hex number goes in as its 16 bits, and `POKE`, `PEEK`, `SYS` and `WAIT` take an integer's 16 bits as 0 to 65535. So `A%=$D020:POKE A%,0` works, though `PRINT A%` shows -12256. BASIC refuses negative addresses, so no working program changes.

Sources: the [Blitz! 128 manual](https://archive.org/stream/Blitz_BASIC_Compiler_for_the_Commodore_128_1985_Skyles_Electrical_Works/Blitz_BASIC_Compiler_for_the_Commodore_128_1985_Skyles_Electrical_Works_djvu.txt), the [C*Base guide](https://cbasereferenceguide.github.io/development/bpp-plus-preprocessor/language-specification/blitz-basic-compiler/), [notes on the C64's](https://www.kmoser.com/bbs/docs-blitz.php); the C64's own manual not found.

### Lines for the interpreter

The rest of a line after `::` stays in the program, tokenized, and the ROM runs it (through NEWSTT, so commands added to BASIC by IGONE should work: not tried).

- **Variables**: the simple ones a line names are copied to BASIC's own before it and back after it, so both sides see the same A, A%, A$. Arrays and `DEF FN` are BASIC's own; a line that names one of the program's arrays is refused, not silently wrong.
- **`REM ** FI`** variables are whole numbers again when the line is done, not within it.
- **Refused** when compiling, with the line: what needs BASIC's program or ends it (`GOTO`, `GOSUB`, `READ`, `CLR`, `LIST`, `LOAD`...; [the list](../../languages/cbasic/manual.md#lines-for-basic-itself)).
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

It stays in while a compiled program runs, so the program and its data are below $A000. All calls by name, each with the zero page it touches ([ROM.md](../ROM.md)):

| For | Routines | In rom.inc |
| --- | --- | --- |
| integer to floating point and back | GIVAYF, SNGFLT, QINT, INT | yes |
| arithmetic | FADD, FSUB, FMULT, FDIV, FPWRT, FCOMP, NEGOP, MOVFM, MOVMF, MOVFA, MOVAF, CONUPK | yes |
| functions | SQR, LOG, EXP, SIN, COS, TAN, ATN, RND, ABS, SIGN | yes |
| numbers read and printed | FIN, FOUT, LINPRT | yes |
| `TI$` read and set | GETTIM, FOUTIM, TIMSET (FAC $61-$66, $5D-$5E, $70-$71, INDEX $22-$23, the text at $00FF) | yes |

The compiled code's own zero page is outside what these write: $3B-$46 and $49-$4D (the interpreter's, which does not run) and $FB-$FE.

## How it compiles

**Twice through the source.** The first pass finds the variables, the constants, the lines and every address; the second writes the code. Up to 255 variables, 170 constants and 64 arrays.

**Where it all goes** ([the map](../../languages/cbasic/README.md#memory)): the compiler is under the BASIC ROM, the runtime at $C000 and at $9000, so the source and the compiled program share 21 KB. **With an REU** (and xdos64) `RUN` keeps source and editor there and the program has 32 KB; `MAKE` writes its file as it goes, so it needs no REU. Room for about 18 KB of text either way; `RUN` without an REU: about 8 KB.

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
- The made program starts and ends as FORTRAN's MAKE does: back to the shell that ran it, its arguments in BUF where a BASIC program finds them ([SHELL.md](../SHELL.md#arguments)). REMX lines at its start are kept, so its letters and template stay.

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
| 4 **done** (0.04) | `CBASIC128`; BASIC 7's control and small words, its sprites, sound, windows and disk commands; its graphics | [below](#cbasic-for-basic-7-the-c128) |

## CBASIC for BASIC 7, the C128

**Step A is built** (0.04, 2027-01-01; the user: "Start CBASIC", "you can make it work on basic v2 programs first"): `CBASIC128` compiles BASIC V2 programs in the C128's own mode, 40 or 80 columns ([how](../../languages/cbasic/README.md#cbasic128)). All the test programs give BASIC's results, but those with `::`, which came with step B.

Jiffies, VICE 3.10, PAL, 40 columns, 1 MHz, the same program (`speed.bas`) in BASIC 7. At 2 MHz CBASIC128's are half.

| | BASIC 7 | CBASIC128 | times as fast |
| --- | ---: | ---: | ---: |
| LOOP | 3226 | 221 | 14.6 |
| SIEVE | 466 | 32 | 14.6 |
| MULT | 1166 | 125 | 9.3 |
| FILL | 3332 | 150 | 22 |
| GOSUB | 4953 | 129 | 38 |
| THIRDS | 535 | 321 | 1.7 |
| SQUARES | 482 | 268 | 1.8 |

**Step B is built** (0.04, 2027-01-01): BASIC 7's words are read, loaded and listed; `DO LOOP WHILE UNTIL EXIT`, `ELSE`, `BEGIN BEND`, `GETKEY SLEEP SCNCLR FAST SLOW`, `BANK 0` and `15`, `RESTORE n`, `SYS` with registers, `HEX$ DEC INSTR XOR` compiled. Five test programs print what BASIC 7 itself prints, by `RUN` and `MAKE`. Measured the same way:

| | BASIC 7 | CBASIC128 | times as fast |
| --- | ---: | ---: | ---: |
| DO ... LOOP UNTIL, 3000 times | 1888 | 71 | 27 |
| DO WHILE, IF ... ELSE, 3000 | 3615 | 121 | 30 |
| IF ... BEGIN ... BEND: ELSE BEGIN ... BEND, 1000 | 851 | 33 | 26 |
| HEX$, 500 | 179 | 42 | 4.3 |
| INSTR, 500 | 300 | 77 | 3.9 |

Not as BASIC 7: `LOOP` without `DO` and the like are found when compiling, and a `DO` must have a `LOOP`. Left for later: `TRAP` with `ER` and `EL`, `MID$(A$,2)="X"`.

**Step C is built** (2027-01-01): the ROM does its own commands. `SPRITE A,B+1` becomes: work out the values, each into a slot, a variable of BASIC's (`A` to `P`, in bank 1); `JSR rt_rom`; behind it how many slots, the line's number and the line `SPRITE A,B` in tokens, closed like the end of a BASIC program. The runtime keeps its zero page, puts BASIC's pointers there and jumps to `B7_GONE`; BASIC runs off the end and comes back through `IERROR`, as at `READY`. Its errors and RUN/STOP name the right line. `JOY(2)` is the line `A=JOY(B)`; after `::` the line stays as it is, with our variables' slots for their names, which come back after it. Compiler `rom7.inc`, runtime `rt7.inc`, the ways into the ROM `gates.inc`. Six test programs print what BASIC 7 prints.

Learnt: an assignment in the ROM leaves bank 1 switched in, so nothing may return from it with RTS, and `IERROR` must point to memory both banks see (`ERRJMP`, $03E4). A slot keeps its last type: a function's result slot is named before the line. A `DEF FN` in a `::` line holds on to the slots' names, so it may use only its own variable.

**These commands are not faster than in BASIC 7**, some slower: each needs our memory put aside and the values carried to bank 1. What is between them is as fast as ever. Jiffies:

| | BASIC 7 | CBASIC128 |
| --- | ---: | ---: |
| MOVSPR with a calculation, 500 | 461 | 459 |
| CHAR, 500 | 401 | 497 |
| PRINT USING, 100 | 166 | 181 |
| S=S+RSPPOS(1,0), 500 | 259 | 459 |

`JOY` and `BUMP`, which a game asks all the time, could be our own code later.

### What BASIC 7's own programs need

The user: "then asses what you need to run v7 stuff." BASIC 7 has some 90 words more than V2.

**Tried**: a test program lets the ROM run single tokenized lines and takes over again after each, as `::` does on the C64. Every one came back: `GRAPHIC DRAW CIRCLE BOX PAINT CHAR COLOR`, `SPRITE MOVSPR`, `VOL SOUND PLAY`, `RDOT RGR JOY HEX$ INSTR`, `SCNCLR WINDOW`, `DO LOOP`, `PRINT USING`, `GETKEY`. **No byte from $4000 to $BFFF changed**, where a compiled program is. A sprite sent off by `MOVSPR 1,45#3` went on moving while our own code ran. So the ROM can do its own commands for us, and none has to be written again.

| | Words | What it takes |
| --- | --- | --- |
| **1. Reading them**, built | all | the words' two other tables and their two-byte tokens ($CE, $FE): in the tokenizer, `LIST`, `LOAD` |
| **2. Control**, built | `DO LOOP WHILE UNTIL EXIT`, `ELSE`, `BEGIN BEND` | The compiler proper: jumps known when compiling, `DO` on `FOR`'s stack. **Here is the speed.** |
| **3. Small ones**, most built | `HEX$ DEC INSTR XOR`, `GETKEY SLEEP SCNCLR FAST SLOW BANK`, `TRAP`'s `ER` and `EL` | our own code, 10 to 60 bytes each |
| **4. The ROM's**, built | graphics, sprites, sound, `WINDOW`, `PRINT USING`, the disk commands; `RGR RDOT JOY POT PEN BUMP RSPRITE` ... | one mechanism for all: our code works out the values and puts them into a few BASIC variables in bank 1; the line in the program names those: `DRAW 1,A TO B,C`. No number is turned into text and back |
| **5. Later or not** | `TRAP RESUME COLLISION` (an error's place in compiled code); never `AUTO DELETE RENUMBER KEY HELP TRON MONITOR SPRDEF` | said at the line |

**Two things stand in the way**, both about memory:

- **The bitmap is $1C00-$3FFF**, where the program and its runtime are now ($1C01-$4700): [moved for a program that draws](#the-bitmap-step-d), below.
- **The compiler** was $A000-$BFF0 and full; since step C it begins at $9A00, which took 1.5 KB from programs.

**The ROM's own memory at $1100-$12FF** stays BASIC's: the runtime keeps out of it already. Our zero page is saved round each such line, as `::` does. BASIC's interrupt (sprites that move, `PLAY`, `SOUND`) goes on while our code runs; when a program ends, sprites and sound must be stopped.

| Step | What | Shown by |
| --- | --- | --- |
| A, **done** | V2's language on the C128 | the test programs, compared with BASIC |
| B, **done** | 1, 2 and 3 | new test programs, compared with BASIC 7; its speed in `DO` and `ELSE` |
| C, **done** | 4 without the bitmap: sprites, sound, windows, disk, `PRINT USING`; `::` with it, the same mechanism | programs that move sprites and play, seen in VICE |
| D, **done** | the bitmap: the program made for $4001 | `KALEIDO.BAS`; the bitmap compared with BASIC 7's |

### The bitmap (step D)

**Built** (2027-01-01), for `MAKE` and `RUN`. The user's idea: compile a program with graphics for $4000, and let its `RUN` line move it there; a program without them that was loaded at $4000 does `GRAPHIC CLR`. "this makes the compiled program allways run at the right address."

**BASIC's ROM does both moves**, from the line itself, and goes on in the line at its new place:

| The program | Its line | Made for |
| --- | --- | --- |
| draws | `GRAPHIC 1,1:BANK 0:SYS ...` | $4001 |
| does not | `GRAPHIC CLR:SYS ...`, as [every C128 program](../C128.md#the-head) | $1C01 |

`BANK 0`, because at $4000 `SYS` would otherwise find the ROM; the program sets 15 again at its start.

- **The compiler sees it**: `DRAW BOX CIRCLE PAINT LOCATE SCALE SSHAPE GSHAPE`, or `GRAPHIC` with anything but 0, 5 and `CLR`; then it compiles once more, $2400 higher.
- **The runtime is made for $2400 higher** by a list of the 1,005 bytes in it that hold addresses: `cbbuild.py` builds it twice and writes down what differs (1 KB, in bank 1 while CBASIC128 runs). One layout, moved.
- **The ways into the ROM** (`gates.inc`) cannot be above $4000, where the ROM is then: such a program copies them to $1300-$19FF, free while it runs; the ways for errors and RESTORE with them.
- **It costs such a program 9 KB**; the others nothing.
- **`GRAPHIC CLR` in a program** cannot give the memory back, it would move the program away under itself: it shows the text, no more. The user: "perhaps we can live with that."
- **The display mode is one byte**, `GRAPHM` ($D8), the interrupt does the rest (the user). The program's end and RESTORE set it to the text. `GRAPHIC` itself is still the ROM's.
- **After `GRAPHIC CLR` typed in BASIC** the program must be loaded again: the ROM takes the end of its lines for its end. `RUN` again without it is fine.

**Checked** in x128 against BASIC 7: a program with every drawing word, all 8,000 bytes of the bitmap the same, in `GRAPHIC 1` and 3. All of CBASIC128's tests run as such a program too (`DRAW=1`).

**`RUN` in CBASIC128**: the editor's text is in bank 1 by then, as always. $1C00-$48FF goes there too, the runtime is copied $2400 higher and changed by `MAKE`'s list (`grun.asm`), and the program starts as a made one does. At its end, an error or RESTORE the copy of the gates below the ROM brings all back (`gates.inc`, `gback`). The compiler at $9A00 stays where it is: no program uses that memory. Checked in x128 as above: the same bitmaps, a second `RUN`, the text whole after an error and after RESTORE.

## To decide

| Question | Proposed |
| --- | --- |
| The made file's name | **built**: the one given to `MAKE` (an older file is replaced, as FORTRAN does); from CLI the second argument, else `NAME.CMP` (Blitz!'s `C/NAME` would look like a folder) |
| `NAME.CMP` is there already | ask, as COPY's `/Q`; `/F` writes over it |
| Stop at the first error, or list them all | `RUN`: the first, as BASIC; `MAKE`: up to ten (of lines that a `GOTO` does not find, only the first) |
