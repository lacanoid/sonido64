# FORTRAN with real numbers

**`REAL` and `COMPLEX` are built** (0.26, the C64's FORTRAN). The user, 2026-12-27: "we should also add float and complex to fortran so that it is not so feeble anymore", "and perhaps a few common math functions (those in basic rom, for example)". How to use them: the manual ([REAL](../languages/manual.md#numbers-with-a-point-real), [COMPLEX](../languages/manual.md#numbers-in-two-parts-complex)); FORTRAN as a whole: [LANGUAGES.md](LANGUAGES.md).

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
| $D000-$D90E, under the I/O | HELP's text and COMPLEX's two parts, until they are wanted (its letters: `#TEBI`) |

- **COMPLEX's parts are copied only for a program that has it** (`cneed`, before its first line): the compiler's, 519 bytes, below the tables; the program's, 1029 bytes, at the start of its code, so `MAKE` saves it without more. The value is in memory (`CXA`), an operand at A/Y as with a REAL's FAC. Most routines are lists of ROM calls (`cxrun`).
- **The BASIC ROM does the work**, and stays in for the whole run of a program with REALs (`rl_begin` to `rl_end`): code and data end at $5C00. Its routines and zero page: [ROM.md](ROM.md); besides those SQR, EXP, SIN, COS and TAN, called through a table. IERROR and RUN/STOP + RESTORE are hooked while it runs.
- **$C000 and COMPLEX's parts are checked** (sums) before a program uses them: another may have POKEd there.
- **Room**: 8007 bytes of source; code and variables together 15.5 KB (0.27; 17 before `FORMAT`).

| 1000 times `S = S + X*1.5 - X/3` | Jiffies (PAL, VICE) |
| --- | ---: |
| FORTRAN | 339 |
| BASIC | 949 |

`SQRT` and `SIN` take the ROM's time: 300 of both 1446, BASIC 1550.

Checked: 3,000 random COMPLEX and 3,920 REAL expressions against Python's results. MANDEL (1,040 cells, up to 15 steps each) takes about a minute.

## Still to do

| Step | What |
| --- | --- |
| 3 | an FFT with COMPLEX |
| 4 | FORTRAN128: BASIC 7's ROM has the same routines at other addresses. Now it says `NO REAL ON THE C128 YET` |
