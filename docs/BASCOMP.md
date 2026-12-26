# BASCOMP: a compiler for BASIC programs (a design)

**A design (2026-12-27), nothing built; for after 0.86.** BASCOMP (a working name) reads a BASIC V2 program from disk and writes one that does the same, faster, and runs with `RUN` without the compiler. It runs on the C64 itself, as our FORTRAN does ([LANGUAGES.md](LANGUAGES.md)). For existing programs and for new ones written in BASIC or txed64.

```
8> BASCOMP GAME
GAME: 212 LINES, 41 BLOCKS
SAVED AS GAME.CMP
```

## What to expect

FORTRAN's compiled code runs the [benchmarks](LANGUAGES.md#benchmarks) 8 to 25 times as fast as BASIC, but its numbers are always 16-bit integers. BASIC's are not, so BASCOMP will be slower than FORTRAN on the same program. The most is gained in loops, `IF`, `GOTO` (no line search), `PEEK` and `POKE`; the least where the ROM does the work: `SIN`, division, long strings, `PRINT`, the disk.

**Step 1 decides whether it goes on**: at least 5 times BASIC's speed on LOOP, SIEVE and FILL.

## Numbers

The rule: **the same results as BASIC**. A variable in BASIC is a floating point number, and a compiler cannot always tell that it stays whole and small (`S=S+P`). So there are two kinds:

- **Sure to be 16-bit**: `A%`, `PEEK`, comparisons, a `FOR` counter whose limits and step are whole constants and which nothing else sets. Plain 16-bit code, as FORTRAN's.
- **All others: a whole number while it can be.** 5 bytes, as BASIC's. The first byte (the exponent) 0 means that the next two are a 16-bit integer; else it is BASIC's own format. `+`, `-`, `*` and comparisons take a short integer path; a result that does not fit, a fraction or a `/` goes on in the ROM's floating point. `INT` brings it back to an integer. Nothing is lost: floating point holds every 16-bit integer exactly. A cleared variable is integer 0.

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

**Twice through the source, read from disk each time.** The first pass finds the variables, the kinds of numbers, the lines jumped to and every address; the second writes the code to the new file as it goes. So neither the source nor the result has to fit in memory with the compiler: a plain C64 can compile a program as large as it can run. What grows is a table of the lines. With an REU the source is kept there, and the second pass needs no disk.

The code is new, in ca65. FORTRAN's compiler (`languages/comp.asm`) is the model, and parts can be ported (writing the code out, expressions, the made program's head); it cannot be used as it is: it reads text, not BASIC's tokens, and knows only integers.

**Memory (guesses)**: the compiler 16 KB (FORTRAN's is 15.5), the runtime in each program 3 KB in step 1, 6 KB in the end (FORTRAN's is 4.7). A compiled program will often be bigger than its source, most of all a small one.

## What it cannot do

It says so and names the line, and writes nothing:

- `LIST`, `CONT`, `NEW` in a program
- commands added to BASIC (Simons' BASIC, JiffyDOS's `@`)

It cannot see these, so the manual must tell:

- `POKE`s into BASIC's own memory or the program's lines, `SYS` to a routine that expects BASIC's variables
- machine code in the program's file after its last line: warned about when there are more bytes than BASIC's end
- programs that wait with an empty loop (`FOR I=1 TO 500:NEXT`): they wait less

## In run64

- **CLI**: `BASCOMP NAME [NEW] [/Dn]`. **Bench**: a letter or menu for a BASIC program (a PRG at $0801 with more than a `SYS` line), later.
- The made program starts and ends as FORTRAN's MAKE does: back to the shell that ran it, its arguments in BUF where a BASIC program finds them ([SHELL.md](SHELL.md#arguments)). REMX lines at its start are kept, so its letters and template stay.

## Steps

| Step | What | Shown by |
| --- | --- | --- |
| 1 | numbers `+ - * /`, `INT`, comparisons, `AND OR NOT`, arrays of one dimension; `IF`, `FOR`, `GOTO`, `GOSUB`, `PRINT`, `PEEK`, `POKE`, `TI`; the two passes | the four benchmarks: the same results, and the speed above |
| 2 | the functions, strings, all arrays, `INPUT`, `GET`, `DATA`, `ON`, `DEF FN` | our own BASIC programs on the disks, each run both ways, the screens compared |
| 3 | files (`OPEN` to `CLOSE`, `ST`), `SYS`, `USR`, `WAIT`, `LOAD` of the next program; the REU; Bench | larger programs |
| Later | C128 mode (BASIC 7's own commands: another project) | |

## To decide

| Question | Proposed |
| --- | --- |
| The name | BASCOMP |
| The new file's name | the second argument, else `NAME.CMP` (Blitz!'s `C/NAME` would look like a folder) |
| `NAME.CMP` is there already | ask, as COPY's `/Q`; `/F` writes over it |
| Stop at the first error, or list them all | list them all: a compile takes two reads of the disk |
| The disk | the languages disk, and main if there is room |
