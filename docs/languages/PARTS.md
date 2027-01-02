# Compiled parts and optional pieces

**State: COBOL's optional pieces are built (0.87); compiled parts are a design, 2027-01-01.** The user: parts are "made in first pass, for each source file as needed. a bit like make, really. the second pass loads these in TPA and possibly relocates them ... a bit like a linker"; and: "optional pieces are important, especially if we want to add more". Before it: [programs in several files](LANGUAGES.md#programs-in-several-files), step 3.

## In short

- **One mechanism for both.** A compiled part is code with a list of its addresses and of its names. So is a piece of a language that only some programs need: a part we have compiled.
- **The linker works**: tried on four FORTRAN programs, below.
- **A FORTRAN program could be twice as large**: 33 KB with its variables, 15.9 now, because the compiler need not be in memory beside it.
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

## Compiled parts

**First pass**, as MAKE: for each file the main one includes, is there a compiled one, and does it fit? If not, it is compiled and saved as `SHAPES.OBJ`.

**Second pass**, the linker: reads the heads of all parts, gives each its place, then reads them again one after another, sets the addresses and writes the program, for `RUN` into memory, for `MAKE` straight to the disk.

Nothing new to type: `INCLUDE 'SHAPES'`. A file of whole `SUBROUTINE`s and `FUNCTION`s becomes a part; one with other lines (`COMMON`, `PARAMETER`) is read as text, as now.

**What is in a `.OBJ`**

| | |
| --- | --- |
| head | the language and its version, the size of code and of variables, the source's blocks |
| names it has | each routine: its name, kind and type, its place, its line in the source (for CTRL + G) |
| names it needs | each routine called, each `COMMON` block with its size |
| the code | as if it began at 0 |
| the addresses in it | how far to the next one, what it is relative to, its shape |

**Tried**: the routines behind a filler, compiled at two places, one moved to the other with such a list. The result is the same as compiling there, every byte:

| Program | Routines, bytes | Addresses | own code | variables |
| --- | ---: | ---: | ---: | ---: |
| BREAKOUT | 2,587 | 288 | 20 | 268 |
| FFT | 3,050 | 339 | 26 | 313 |
| FAIR (SHAPES, TUNES) | 1,316 | 164 | 10 | 154 |
| FUNCS | 488 | 96 | 6 | 90 |

- **Three shapes**: a word (most); `LDA #lo LDX #hi`; `LDY #lo STY p LDY #hi`. The compiler writes them all in a few places, so it can note them as it goes.
- **The list** is about an eighth of the code at a byte each (FUNCS: a fifth). It is read from the disk and used at once: no memory for it.
- **Calls to FORTRAN's own runtime** do not move: so a part is good for one version of FORTRAN, and the head says which.

**What it gives**

| | Now | With parts |
| --- | --- | --- |
| a change in one file | all files read and compiled | that one, then linked |
| code and variables | 15,882 bytes | 33,290 made with `MAKE` (to $A000; without `REAL` 41,482, to $C000) |
| routines in a program | 32 | 32 in each part; all together by the linker's room |

`RUN` from the editor keeps today's limit, unless an REU holds the compiler and the text meanwhile.

**When does a part fit no more?** The source's size in blocks has changed, FORTRAN is another version, or a file it includes changed. An edit that keeps the size is not seen on the disk; so the language's own `SAVE` erases the `.OBJ`. `MAKE "NAME" /A` compiles all. (The same rule as [FORTH's](FORTH.md#compiled-files-include-once-then-load-designed-for-after-086).)

**To watch**

- The type of a function in another part comes from its `.OBJ`; the linker compares it with what the caller believed, and says `SQ IS REAL IN SHAPES`.
- A program without parts is compiled as now, without extra files.
- On a 1541 each `.OBJ` takes a directory entry and some blocks. If the disk is full, all goes on without them.
- The gain in time is not measured: a part is read from the disk as its source is, only shorter.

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
| 3 | FORTRAN's `.OBJ` and the linker | changes in a big program run sooner; programs twice as large |
| 4 | MASM64's `.OBJ`, called from FORTRAN | fast routines in FORTRAN programs |
| 5 | the pieces of XBASE and SNOBOL; then the shared libraries | more room; `.DBF` in more languages |

Step 3 can use step 2's list of addresses and its way of setting them; its linker also has to match names.

## Decided

2027-01-02: the pieces first; on a C64 without an REU they wait in a file on the language's disk; the ending is `.OBJ`.
