# BASCOMP: a compiler for BASIC programs (a design)

**A design (2026-12-27), for after 0.86; its speed tried ([below](#tried-the-speed)), no compiler yet.** BASCOMP (a working name) is BASIC V2 with a compiler behind `RUN`: the same results, faster. The user: "basic compiler should work nicely like basic does now, run should compile and run." It works on the C64 itself, as our FORTRAN does ([LANGUAGES.md](LANGUAGES.md)), for existing programs and new ones.

```
READY.
10 FOR I=$0400 TO $07E7
20 POKE I,81:NEXT
RUN

READY.
MAKE "BALLS"
```

## At READY

- **As BASIC**: its own screen editor, lines typed with numbers, `LIST`, `NEW`, `LOAD`, `SAVE`, commands without a number (interpreted, as now). The program is an ordinary BASIC program, in memory and on disk.
- **`RUN` compiles, then runs**. Not changed since the last time: it runs at once. `RUN 100` starts there. An error found when compiling is BASIC's message with the line, before anything has run.
- **It ends, stops or fails**: READY, the program still there to edit.
- **`MAKE "NAME"`** (FORTRAN's word) writes the compiled program to disk: it runs without BASCOMP.
- **From a shell**: `BASCOMP NAME` loads and runs it, as Bench does with our languages' programs.
- **Not yet solved**: after a stop, `PRINT A` should show the program's `A`, and `CONT` go on. Compiled variables are elsewhere, so the numbers must be put back into BASIC's table at the end, by name; `CONT` perhaps never.

## What to expect

FORTRAN's compiled code runs the [benchmarks](LANGUAGES.md#benchmarks) 8 to 25 times as fast as BASIC, but its numbers are always 16-bit integers. BASIC's are not, so BASCOMP will be slower than FORTRAN on the same program. The most is gained in loops, `IF`, `GOTO` (no line search), `PEEK` and `POKE`; the least where the ROM does the work: `SIN`, division, long strings, `PRINT`, the disk.

**The test for going on**: at least 5 times BASIC's speed on LOOP, SIEVE and FILL. The patterns pass it; step 1 must show it again with the compiler itself.

## Tried: the speed

2026-12-27, `languages/bascomp/`: the numbers' runtime (`rt.inc`), and the benchmarks turned into the compiler's patterns by a small script on the PC (`gen.py`), a call for each operation, nothing tuned by hand. Jiffies, VICE 3.10, PAL; the results are the same as BASIC's in all seven. Not yet run on the Ultimate.

| | BASIC | as designed | with the two below | times as fast |
| --- | ---: | ---: | ---: | ---: |
| LOOP | 2501 | 213 | 213 | 11.7 |
| SIEVE | 350 | 28 | 28 | 12.5 |
| MULT | 900 | 278 | 120 | 7.5 |
| FILL | 2682 | 418 | 147 | 18 |
| GOSUB (3000 calls, an `IF`; BASIC searches past 30 lines) | 3005 | 104 | 103 | 29 |
| THIRDS (`S=S+I/3`, 1000 times) | 439 | 298 | 298 | 1.5 |
| SQUARES (`S=S+I*I`, past 32767) | 357 | 237 | 237 | 1.5 |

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
| `REM ** SE`, `REM ** SA` | RUN/STOP on, off. **On** at the start, as in BASIC (Blitz!: off) |
| `:: command` | left to the BASIC interpreter when it runs; later, with step 3 |
| `REM ** NE`, `IE`, `IA` | accepted, nothing done (Blitz!: no list of `::` lines; `INPUT` in the runtime or not, which the compiler sees by itself) |
| `REM ** SP n`, `NG`, `RI` | not supported: a warning with the line (a dongle; the C128's graphics screen and input buffer) |

- **`FOR I%=1 TO 100`**: allowed, as in Blitz!; `?SYNTAX ERROR` in BASIC.
- **Integer variables hold -32768 to 32767**, as BASIC's `A%`; a result outside is `?ILLEGAL QUANTITY ERROR`, as there. **Addresses** (proposed): a hex number goes in as its 16 bits, and `POKE`, `PEEK`, `SYS` and `WAIT` take an integer's 16 bits as 0 to 65535. So `A%=$D020:POKE A%,0` works, though `PRINT A%` shows -12256. BASIC refuses negative addresses, so no working program changes.

Sources: the [Blitz! 128 manual](https://archive.org/stream/Blitz_BASIC_Compiler_for_the_Commodore_128_1985_Skyles_Electrical_Works/Blitz_BASIC_Compiler_for_the_Commodore_128_1985_Skyles_Electrical_Works_djvu.txt), the [C*Base guide](https://cbasereferenceguide.github.io/development/bpp-plus-preprocessor/language-specification/blitz-basic-compiler/), [notes on the C64's](https://www.kmoser.com/bbs/docs-blitz.php); the C64's own manual not found.

## Variables and strings

- **Numbers**: a fixed address each, no search by name.
- **Strings and arrays**: in BASIC's own layout (VARTAB to STREND, the texts down from MEMSIZ), so the ROM's string routines and its garbage collection work on them. `DIM A(N)` works as in BASIC. Number arrays hold the 5 bytes above.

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
| strings: made, joined, cut, freed; the garbage collection | to choose and trace | not yet |

The compiled code's own zero page must be outside what these write; which bytes are left is the first thing to settle in step 1.

## How it compiles

**Twice through the source.** The first pass finds the variables, the kinds of numbers, the lines jumped to and every address; the second writes the code as it goes. What grows is a table of the lines.

**Where it all goes** is the hard part of `RUN`: the source, the compiler and the result at once.

- **With an REU** (and xdos64): the compiler and the source wait there while the program runs, so it has nearly all of BASIC's memory.
- **Without**: the compiler stays in memory, part of it under the BASIC ROM, so only smaller programs `RUN` (a guess: a source of 8 to 10 KB). A larger one: `MAKE`, which reads the source from disk twice and writes the result as it goes, so neither has to fit beside the compiler.

The code is new, in ca65. FORTRAN's compiler (`languages/comp.asm`) is the model, and parts can be ported (writing the code out, expressions, the made program's head); it cannot be used as it is: it reads text, not BASIC's tokens, and knows only integers.

**Memory (guesses)**: the compiler 16 KB (FORTRAN's is 15.5), the runtime in each program 3 KB in step 1, 6 KB in the end (FORTRAN's is 4.7). A compiled program will often be bigger than its source, most of all a small one.

## What it cannot do

It says so and names the line, and writes nothing:

- `LIST`, `CONT`, `NEW` in a program (at READY they work)
- commands added to BASIC (Simons' BASIC, JiffyDOS's `@`)

It cannot see these, so the manual must tell:

- `POKE`s into BASIC's own memory or the program's lines, `SYS` to a routine that expects BASIC's variables
- machine code in the program's file after its last line: warned about when there are more bytes than BASIC's end
- programs that wait with an empty loop (`FOR I=1 TO 500:NEXT`): they wait less

## In run64

- **CLI**: `BASCOMP NAME` (At READY, above); `BASCOMP NAME NEW /M [/Dn]` makes the file and comes back. **Bench**: a letter or menu for a BASIC program (a PRG at $0801 with more than a `SYS` line), later.
- The made program starts and ends as FORTRAN's MAKE does: back to the shell that ran it, its arguments in BUF where a BASIC program finds them ([SHELL.md](SHELL.md#arguments)). REMX lines at its start are kept, so its letters and template stay.

## Steps

| Step | What | Shown by |
| --- | --- | --- |
| 1 | numbers `+ - * /`, `REM ** FI`, hex numbers, `INT`, comparisons, `AND OR NOT`, arrays of one dimension; `IF`, `FOR`, `GOTO`, `GOSUB`, `PRINT`, `PEEK`, `POKE`, `TI`; `RUN` at READY, in memory | the four benchmarks: the same results, and the speed above |
| 2 | the functions, strings, all arrays, `INPUT`, `GET`, `DATA`, `ON`, `DEF FN` | our own BASIC programs on the disks, each run both ways, the screens compared |
| 3 | `MAKE`; `::`; files (`OPEN` to `CLOSE`, `ST`), `SYS`, `USR`, `WAIT`, `LOAD` of the next program; the REU; Bench | larger programs |
| Later | C128 mode (BASIC 7's own commands: another project) | |

## To decide

| Question | Proposed |
| --- | --- |
| The name | BASCOMP |
| The made file's name | the one given to `MAKE`; from CLI the second argument, else `NAME.CMP` (Blitz!'s `C/NAME` would look like a folder) |
| `NAME.CMP` is there already | ask, as COPY's `/Q`; `/F` writes over it |
| Stop at the first error, or list them all | `RUN`: the first, as BASIC; `MAKE`: all |
| The disk | the languages disk, and main if there is room |
