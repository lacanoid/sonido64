# FORTRAN with real numbers

**`REAL` and `COMPLEX` are built** (0.26, the C64's FORTRAN). The user, 2026-12-27: "we should also add float and complex to fortran so that it is not so feeble anymore", "and perhaps a few common math functions (those in basic rom, for example)". How to use them: the manual ([REAL](../../languages/manual.md#numbers-with-a-point-real), [COMPLEX](../../languages/manual.md#numbers-in-two-parts-complex)); FORTRAN as a whole: [LANGUAGES.md](LANGUAGES.md).

## What there is

- `REAL` variables, arrays, functions, arguments: BASIC's 5 bytes, 9 digits. Constants `1.5` `2.` `.5` `1E-3`; a whole number too big for an `INTEGER` is a REAL one.
- Undeclared names stay integers; `IMPLICIT REAL (A-H,O-Z)` gives the standard's rule, a declaration wins.
- Integer with real gives real; `7/2` stays 3. `I = X` cuts, and stops the program outside -32768 to 32767. `X**N` with an integer N is multiplied out, so X may be below 0.
- An argument's type is checked against the routine and the other calls while compiling; the error names the call's line where it can (`?TYPE MISMATCH`).
- The ROM's errors are the runtime's own messages, back to the prompt.
- Integer programs compile to the same code as before.
- `COMPLEX`, two REALs: `CMPLX REAL AIMAG CONJG CABS CSQRT CEXP CLOG CSIN CCOS`, and `ABS SQRT EXP LOG SIN COS` of one; mixed with the others; `Z**N` multiplied out; `.EQ.` `.NE.` only. A program must have `COMPLEX` in a declaration or `IMPLICIT`, else `NO COMPLEX DECLARED`.

- `FORMAT` (0.27; the user: "we should probably add format to fortran"): settled while compiling, so a program carries only the fields' routines, about 660 bytes (C128, integers: 130). A `COMPLEX` takes two fields.

## How

The sources are `languages/real.asm` and `languages/cplx.asm`, in the C64 build only (`FREAL`).

| Memory | What |
| --- | --- |
| $C000-$C3F3 | the routines a program with REALs needs; `MAKE` puts them in its file, and the program copies them there (its letters then say `#TE`) |
| $C3F4-$CB70 | the compiler's part |
| $CB71-$CBDD | variables of both |
| $53E0-$5BFF | the compiler's tables (names, routines, labels), the constants' below: free again when the program runs |
| $D000-$DCFC, under the I/O | HELP's text and COMPLEX's two parts, until they are wanted (its letters: `#TEBI`) |

- **COMPLEX's parts are copied only for a program that has it** (`cneed`, before its first line): the compiler's, 519 bytes, below the tables; the program's, 1029 bytes, at the start of its code, so `MAKE` saves it without more. The value is in memory (`CXA`), an operand at A/Y as with a REAL's FAC. Most routines are lists of ROM calls (`cxrun`).
- **The BASIC ROM does the work**, and stays in for the whole run of a program with REALs (`rl_begin` to `rl_end`): code and data end at $5C00. Its routines and zero page: [ROM.md](../ROM.md); besides those SQR, EXP, SIN, COS and TAN, called through a table. IERROR and RUN/STOP + RESTORE are hooked while it runs.
- **$C000 and COMPLEX's parts are checked** (sums) before a program uses them: another may have POKEd there.
- **Room**: 5350 bytes of source in one file (0.29); code and variables together 15.5 KB (17 before `FORMAT`).

| 1000 times `S = S + X*1.5 - X/3` | Jiffies (PAL, VICE) |
| --- | ---: |
| FORTRAN | 339 |
| BASIC | 949 |

`SQRT` and `SIN` take the ROM's time: 300 of both 1446, BASIC 1550.

Checked: 3,000 random COMPLEX and 3,920 REAL expressions against Python's results. MANDEL (1,040 cells, up to 15 steps each) takes about a minute.

## INCLUDE

0.29 (C128 0.31; the user: [programs in several files](LANGUAGES.md#programs-in-several-files)); `languages/incl.asm`, about 700 bytes of code, 771 of the source's room with its variables.

- **Where a part goes**: to behind the source, its lines numbered as LOAD numbers them: on the C128 in bank 1 (27 KB in one part fits), on the C64 in what the editor has free (its last page is the read buffer). The program's room is not touched: code and variables are there already.
- **The C64 reads twice** (`prescan`: is there REAL, what do the functions give). Parts that all fit one behind the other stay for the second time (`INKEEP`); when one does not, all begins again and each has all of the room, read when it is wanted. So the limit is the main file and the largest part together, not the whole.
- **Two deep** (0.29), for a file of COMMON lines that the parts include; what the outer part needs is kept in 27 bytes (`INSAV`). The drive is the one the main file came from; `MAKE`'s name and `SAVE`'s are kept (`pswap`).
- **A `FORMAT`'s label** is looked for in the same file only.
- **Compiled parts** (0.87): a file behind the main program's `END` is compiled once and linked: [PARTS.md](PARTS.md#compiled-parts-built-fortrans-087).
- **The names**: 32 routines in a file.
- Its code lies last, partly under BASIC's ROM, which is never in while it runs.
- Tests: `languages/tests_include.py [c128]`, the largest 30,926 characters in eight files.

## COMMON and PARAMETER

0.29 (C128 0.31); `languages/comm.asm`, 1,155 bytes and 712 of tables.

- **Matched by place, not name**: `CITEMS` has each variable's block, type, address, first dimension and size. The first routine that names a block makes its variables; later ones must fit (`COMMON MISMATCH`) and get the addresses. A block may grow in a later routine.
- **Room given back**: with `INTEGER A(500)` before `COMMON A` the second routine has made an array of its own by then. `giveup` frees it and moves what lies below; so no code may exist yet (`COMMON TOO LATE`).
- **PARAMETER is the lexer's**: a name it knows is read as its number (`plook`), so it works wherever a number does and costs the program nothing. An own small evaluator, as the compiler does not fold constants.
- **On the C64 only for programs that use them**: kept under the I/O beside COMPLEX's parts, brought to $4A80 when `prescan` sees one (the program then has about 2,300 bytes less). HELP's text is packed to 6 bits a character to make the room; 3 bytes are left there below the clipboard's page.
- **On the C128** in the compiler: a program has 15,552 bytes; two of the tables in the RS-232 buffers.
- Tests: `languages/tests_include.py [c128] common`.

## Still to do

`EQUIVALENCE`: only if a program wants it.

| Step | What |
| --- | --- |
| 3 | an FFT with COMPLEX |
| 4 | FORTRAN128: BASIC 7's ROM has the same routines at other addresses. Now it says `NO REAL ON THE C128 YET` |
