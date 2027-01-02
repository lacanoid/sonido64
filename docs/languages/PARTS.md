# Compiled parts and optional pieces

**State: COBOL's optional pieces and FORTRAN's compiled parts are built (0.87).** The user: parts are "made in first pass, for each source file as needed. a bit like make, really. the second pass loads these in TPA and possibly relocates them ... a bit like a linker"; and: "optional pieces are important, especially if we want to add more". Before it: [programs in several files](LANGUAGES.md#programs-in-several-files), step 3.

## In short

- **One mechanism for both.** A compiled part is code with a list of its addresses and of its names. So is a piece of a language that only some programs need: a part we have compiled.
- **A FORTRAN program can be twice as large**: 33 KB with its variables when made with `MAKE`, not 15.9, because the compiler need not be in memory beside it.
- **COBOL's pieces give a plain program 5.4 KB more on the C64, 6 KB on the C128.**

## Optional pieces, built: COBOL's (0.87)

| | C64 | C128 |
| --- | ---: | ---: |
| free for a program, before | 13,629 | 8,763 |
| free now | 19,058 | 14,721 |
| COBOL itself, blocks | 112, and `COBOL.LIB` 31 | 144 |

| Piece | Bytes | Loaded when |
| --- | ---: | --- |
| `.DBF` files | 1,611 | a `SELECT` of a name ending in `.DBF` |
| big numbers | 1,447 | a value of more than 9 digits, also while the program runs |
| forms | 1,270 | `AT`, `SCREEN`, `REVERSE-VIDEO` and the other words of forms |
| relative files | 1,062 | `RELATIVE` |
| groups | 1,052 | an item with items below it |
| `COPY` | 824 | `COPY` |

**How it works** ([pieces.py](../../languages/pieces.py), [pcs.inc](../../languages/pcs.inc))

1. While a program is typed and loaded, none of the pieces is there: all the room is for the text.
2. In COBOL's own code each routine of a piece that is called from outside has a stub of 3 bytes, `JSR pcget`. The first call loads the piece below the items, sets its addresses, makes the stubs `JMP`s and goes on. `RUN` asks for most of them while it reads the text, so a game does not stop for the disk in the middle.
3. Each `RUN` begins without pieces.
4. `MAKE` puts the pieces used into the program, and always big numbers: only its run can tell whether a sum needs them. A made program needs no library.

**Where they wait**: on the C128 in bank 1, always there. On the C64 in `COBOL.LIB` on the language's disk, which must be in a drive at `RUN` when a program needs a piece (`?NO COBOL.LIB: ITS DISK`); with xdos64 and an REU it is read once. It is looked for where COBOL was started from, then on the drive of the program.

**What it costs**: the linker and the stubs, 1.5 KB on the C64, 1 KB on the C128. So the gain is less than the sum of the pieces (7.3 KB). A program that uses all of them has about 2 KB less than before.

**The three big examples** (POLYSORT, POLYDBF, POLYBIG: 12 KB of text each). They run on the C128, where 0.86 could not even load them whole, and on the C64 with an REU. `MAKE` cannot do them on either, nor could 0.86: a made program carries its text. Without an REU POLYSORT lacks 1.1 KB on the C64.

`tests_load.py` loads every example of six languages on both machines and compiles it where there is a `MAKE`, so that the next one is noticed. It also found that BREAKOUT no longer fitted FORTRAN: it is in four files now.

## Optional pieces: the other languages

| Language | Left out when not needed |
| --- | --- |
| FORTH | in a made program all it does not use (602 groups); in FORTH itself nothing |
| FORTRAN | `COMPLEX`, `COMMON` and `PARAMETER`; `REAL`'s and `FORMAT`'s routines in a made program |
| CBASIC128 | the move of the program for drawing |
| all with the shared editor | HELP and NAMES wait under the I/O or in bank 1 |
| XBASE, SNOBOL, PROLOG, APL | nothing |

What XBASE's and SNOBOL's would be, in bytes of today's C64 builds:

| XBASE | | SNOBOL | |
| --- | ---: | --- | ---: |
| a record's form | 2,191 | arrays, tables | 1,152 |
| `@ SAY GET`, `READ` | 1,369 | `REGEX` | 831 |
| `BROWSE` | 1,278 | `EVAL`, `CODE` | 233 |
| **together** | **4,838** | | **2,216** |

With the linker's 1.5 KB taken off, SNOBOL gains little on the C64.

**Shared by all languages later**: `.DBF`, big numbers and sound in one library each, the same file for COBOL, XBASE and FORTRAN. First each language's own.

## Compiled parts, built: FORTRAN's (0.87)

Nothing new to type. An `INCLUDE 'SHAPES'` behind the main program's `END` is a part: compiled once, kept as `SHAPES.OBJ`, and linked. One inside a routine (`COMMON`, `PARAMETER`) is read as text, as before.

**First pass**, as MAKE: for each part, is there a `.OBJ`, and does it still fit? If not, `COMPILING SHAPES.FOR...`. **The main file** is compiled each time. **Then the linker** reads the heads of all parts, gives each its place, reads them again one after another, sets the addresses, and puts the code into memory (`RUN`) or straight on the disk (`MAKE`).

| | One program | In parts |
| --- | --- | --- |
| a change in one file | all files read and compiled | that one and the main file |
| code and variables, C64 | 15,882 bytes | `MAKE`: 33,290 (to $A000) |
| C128 | 15,552 | `MAKE`: 36,288 (to $C000) |
| routines | 32 | 32 in each part, 96 in all |

`RUN` in the editor keeps about today's limit (the compiler is in memory too); a larger program is for `MAKE`.

**Compiled twice.** A part is compiled a second time with its code, its variables and `COMMON` each moved by an odd number of pages. A byte whose lowest bit changed is the high byte of an address, and how far it moved says of what. So the compiler itself knows nothing of addresses that move, and the list costs one byte an address. Every part begins at a page.

**A `.OBJ`**: the compiler's sum; sizes, the source's blocks; the texts it includes, each with a sum; `COMMON` blocks with size and a sum of their types and dimensions; its routines, and those it needs (arguments, type); the code with its addresses.

**Compiled again when**: the source's blocks changed; an included text changed (its sum); FORTRAN is another version; `SAVE` in FORTRAN (it erases the `.OBJ`); `MAKE "NAME" /A` (all parts). An edit made elsewhere that keeps the number of blocks is not seen: that is what `/A` is for. If the source is not on the disk, its `.OBJ` is used alone.

**The linker says** `?UNDEFINED BACK IN Z`, `?REDEFINED`, `?ARGUMENT COUNT: F IN Z`, `?TYPE MISMATCH: F`, `?COMMON MISMATCH`. A `REAL` function in a part must be declared `REAL` where it is called.

**Limits**: 12 parts; 5 `COMMON` blocks below 4 KB each; 4 included texts a part; about 5.5 KB of code a part on the C64.

**Where it waits**: 4.9 KB in `FORTRAN.LIB` on the language's disk, on the C128 in bank 1. Without the file, or when a `.OBJ` cannot be written (the disk is full), all is compiled as one program, as before.

**What it costs**: 690 bytes of the C64's room for source (FFT did not fit any more: it is in two files now). Nothing on the C128: tables of the compiler went into LOAD's buffer there, which is free meanwhile.

In `languages/`: `obj.asm` (always there), `objmake.asm`, `objstay.asm`, `objlink.asm` (the library). Tests: `tests_parts.py [c128]`, each program run whole, in parts, and made.

## Other languages

- **MASM64** writes the same `.OBJ`: its routines can then be called from FORTRAN. This is the way to mix languages.
- **CBASIC**: harder, its parts share line numbers and variables. Later.
- **COBOL, XBASE, SNOBOL, PROLOG** run tokens, not machine code. They gain by the pieces, not by compiled parts.
- **FORTH** keeps its own design: what is compiled stays where it was made.

## In order

| Step | What | You would notice |
| --- | --- | --- |
| 1, built | a test that loads every example; BREAKOUT in four files | BREAKOUT works again |
| 2, built | COBOL's pieces: forms, `.DBF`, big numbers, relative files, groups, `COPY` | 5.4 KB more (C128: 6) |
| 3, built | FORTRAN's `.OBJ` and the linker | changes in a big program run sooner; programs twice as large |
| 4 | MASM64's `.OBJ`, called from FORTRAN | fast routines in FORTRAN programs |
| 5 | the pieces of XBASE and SNOBOL; then the shared libraries | more room; `.DBF` in more languages |

## Decided

2027-01-02: the pieces first; on a C64 without an REU they wait in a file on the language's disk; the ending is `.OBJ`.
