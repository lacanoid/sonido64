# Languages

Three toy languages that run on the machine itself, for kids, as run64 apps (`languages/`). Each has a line editor (or APL's session), saves its sources as PETSCII text and makes stand-alone programs.

| Language | What | C64 (app) | C128 mode | Its README, manual |
| --- | --- | --- | --- | --- |
| RUN64 FORTRAN 0.14 | a one-pass compiler to 6502 code in RAM, WATFOR-style (type, RUN, it runs) | FORTRAN.R64, 49 blocks | FORTRAN128, 50 blocks | [README](../languages/README.md), [manual](../languages/manual.md) |
| RUN64 COBOL 0.14 | a tokenizer and interpreter, decimal arithmetic | COBOL.R64, 61 blocks | COBOL128, 61 blocks | [README](../languages/cobol/README.md), [manual](../languages/cobol/manual.md) |
| RUN64 APL 0.14 | an interpreter with its own font (APL's symbols on SHIFT and C=) | APL.R64, 102 blocks | APL128, 102 blocks | [README](../languages/apl/README.md), [manual](../languages/apl/manual.md) |

**The disk**: `build/languages.d81` (`make languages`): it boots into Bench (C64 mode); the three apps, their manuals (READ), a folder per language (examples, made programs), BENCHMARKS, C128 (FORTRAN128, COBOL128, APL128, with CLI128, PREFS128, IMON128: in C128 mode `RUN"CLI128"`, then `FORTRAN128`).

**C128 mode** (the user, 2026-12-13: "start working on c128 versions of languages. no banking, just straight ports of c64 versions"): the same sources built with `C128` ([languages/README.md](../languages/README.md#c128-mode-fortran128-cobol128-apl128)); one MMU configuration while they run, $0E: bank 0's RAM to $BFFF with the I/O and the KERNAL in; 40 columns.

## Memory

The tops are the same on both ($C000: the C64's $C000-$CFFF is left alone, the 128's is its ROM; $BFF0-$BFFF is the shell's, below); C128 mode starts 5 KB later, at $1C01.

| FORTRAN | C64 | C128 |
| --- | --- | --- |
| the runtime | $0801-$0FB8 | $1C01-$2408 |
| a compiled program, its code and data | $0FB8-$6000 (20552 bytes) | $2408-$6800 (17400) |
| the compiler, its tables | $6000-$9200 | $6800-$9A00 |
| the source | $9200-$BF00 (11519 free) | $9A00-$BF00 (9471) |

| COBOL | C64 | C128 |
| --- | --- | --- |
| the interpreter | $0801-$436A | $1C01-$57FF |
| the source, its tokens, the items (down from the top) | $4400-$B100 (27903 free) | $5800-$B100 (22783) |
| the tables | $B100-$BFB9 | $B100-$BFB9 |

| APL | C64 | C128 |
| --- | --- | --- |
| the interpreter (the font's 2 KB hole at $3800 in it) | $0801-$6760 | $1C01-$7BD5 |
| the names | $6800 | $7C00 |
| the workspace | $6D00-$8400 (5887 free) | $8100-$8C00 (2815) |
| the arena (a line's values; its top 1280 bytes keep the names while `)RUN NAME` runs) | $8400-$B200 (11.8 KB) | $8C00-$B200 (9.5 KB) |
| the tables | $B200-$BF84 | $B200-$BF8A |

On the C64, BASIC's ROM is switched out while they run (R6510); in C128 mode the MMU's $0E does the same for BASIC 7's ROMs.

## Our own extras

The same set in each, spelt as the language spells things:

| Extra | FORTRAN | COBOL | APL |
| --- | --- | --- | --- |
| clear the screen | `CALL CLS` | `CALL "CLS"` | `⎕CLS` |
| border and screen colours | `CALL COLOR(B, S)` | `CALL "COLOR" USING B S` | `⎕COLOR B S` |
| text colour | `CALL INK(C)` | `CALL "INK" USING C` | `⎕INK C` |
| the cursor | `CALL LOCATE(R, C)` | `CALL "LOCATE" USING R C` | `⎕LOCATE R C` |
| a character on the screen | `CALL PLOT(X, Y, CH, C)` | `CALL "PLOT" USING X Y CH C` | `⎕PLOT X Y CH C` |
| a note | `CALL SOUND(HZ, T)` | `CALL "SOUND" USING HZ T` | `⎕SOUND HZ T` |
| wait (1/60 s) | `CALL WAIT(T)` | `CALL "WAIT" USING T` | `⎕WAIT T` |
| a random number 1..N | `RND(N)` | `CALL "RANDOM" USING N R` | `?N` (APL's own) |
| the key pressed | `KEY()` | `CALL "KEY" USING K` | `⎕KEY` |
| a joystick | `JOY(P)` | `CALL "JOY" USING P J` | `⎕JOY P` |
| memory | `PEEK(A)`, `CALL POKE(A, V)` | `CALL "PEEK" USING A V`, `"POKE"` | `⎕PEEK A`, `⎕POKE A V` |
| **the timer** (0.13): 1/60 s since the start, as BASIC's `TI` | `ITIME()` (since RUN; 16 bits, so 9 minutes) | `CALL "TIMER" USING T` (since RUN) | `⎕TI` (since APL started) |
| **leave** (0.14) | `EXIT`, `QUIT`, `BYE` | `EXIT`, `QUIT`, `BYE` | `)EXIT`, `)QUIT`, `)OFF` |
| **run a program, come back** (0.14) | `RUN "NAME"` | `RUN "NAME"` | `)RUN NAME` |
| **function keys** (0.14; a help line under the banner and in HELP) | F1 `RUN`, F3 `LIST`, F5 `LOAD"`, F7 `SAVE"`, F2 `DIR`, F6 `MAKE"`, F8 `HELP` | the same | F1 `)RUN` (`⎕LX`), F3 `)FNS`, F5 `)LOAD `, F7 `)SAVE `, F2 `)DIR`, F4 `)VARS`, F6 `)MAKE `, F8 `)HELP` |

Gaps: no `TI$` (a clock as HHMMSS) in any (COBOL's `ACCEPT ... FROM TIME` and APL's `⎕TS` would be its places); FORTRAN's `ITIME()` wraps after 32767 jiffies.

## As shells

The user, 2026-12-13: "make languages run64 shells". Each sets KEEP's shell mark with its own name ([SHELL.md](SHELL.md#our-shells)), so `RUN "NAME"` (a program MAKE made, or any other) runs through the launcher and comes back to the editor with the source (APL: the workspace) still there; a checksum over it says if the program wrote over it (`?SOURCE LOST`). The shell that started the language is kept and put back on EXIT, so EXIT still goes back to Bench or CLI after a `RUN "NAME"`; without a shell, to BASIC.

Bench: `.FOR/R`, `.CBL/R`, `.APL/R` in -APPS ([MINIBENCH.md](MINIBENCH.md)): RETURN (and the menu's first item, RUN) opens the source with `/R`, which runs it, then leaves it in the editor; the menu's OPEN loads it without running. APL runs `⎕LX` on a load only with `/R` or `)RUN`.

## Against their standards

**FORTRAN** ([FORTRAN 66, ANSI X3.9-1966](https://mirrors.meulie.net/bitsavers.org/pdf/ansi/X3/X3.009-1966_Programming_Language_-_FORTRAN.pdf), the standardised FORTRAN IV; [WATFOR](https://csg.uwaterloo.ca/sdtp/watfor.html)):

| | FORTRAN 66 / IV | ours | notes |
| --- | --- | --- | --- |
| INTEGER | yes | yes | 16 bits |
| REAL, DOUBLE PRECISION, COMPLEX | yes | no | |
| LOGICAL | yes | partly | `.TRUE.`, `.AND.`, ...; kept as integers |
| arrays | up to 3 dimensions | 1 | |
| DO with a label, CONTINUE, GO TO, arithmetic IF | yes | yes | |
| computed and assigned GO TO | yes | no | |
| block IF / ELSE IF, DO WHILE, END DO | F77 / F90 | yes | |
| SUBROUTINE, FUNCTION, CALL, by reference | yes | yes | up to 8 arguments; no recursion (as in F66) |
| COMMON, EQUIVALENCE, DATA, BLOCK DATA | yes | no | |
| FORMAT, formatted READ / WRITE, units | yes | no | `PRINT *` and `READ *` only (F77's list-directed) |
| Hollerith, CHARACTER (F77) | yes | no | text only in PRINT |
| WATFOR: compile in memory and run at once, clear errors | (WATFOR) | yes | RUN; BASIC-style messages with the line |

**COBOL** ([COBOL-74, FIPS 21-1](https://nvlpubs.nist.gov/nistpubs/Legacy/FIPS/fipspub21-1.pdf): the Nucleus and its modules):

| | COBOL-74 | ours | notes |
| --- | --- | --- | --- |
| the four divisions | yes | partly | IDENTIFICATION and ENVIRONMENT read and skipped |
| level numbers, groups, REDEFINES | yes | partly | 01 and 77 elementary items; no groups, no REDEFINES |
| PICTURE 9 X A S V, editing (Z . -) | yes | yes | up to 9 digits; no CR DB , * $ |
| MOVE, ADD, SUBTRACT, MULTIPLY, DIVIDE, COMPUTE | Nucleus | yes | ROUNDED accepted, truncates |
| IF / ELSE, conditions, sign tests | Nucleus | yes | END-IF and END-PERFORM (COBOL-85) |
| PERFORM THRU, TIMES, UNTIL, VARYING | Nucleus | yes | inline PERFORM (COBOL-85) too |
| GO TO, GO TO DEPENDING, ALTER | Nucleus | partly | GO TO only |
| DISPLAY, ACCEPT | Nucleus | yes | no ACCEPT FROM DATE/TIME |
| OCCURS, subscripts (Table Handling) | 3 dimensions, INDEXED BY, SEARCH | partly | one dimension, up to 255 |
| Sequential I-O: FD, OPEN, READ, WRITE, CLOSE | module | no | |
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
| GO TO DEPENDING ON | yes | no | yes, cheap |
| data | levels 01-10 and 77, groups; OCCURS up to 3 subscripts, INDEXED BY | 01 and 77; one subscript | groups, perhaps |
| numbers | up to 18 digits | up to 9 digits, 4 decimals in division | |
| files | SEQUENTIAL and RELATIVE (random by key), the printer | none | sequential files: the gap most worth closing |
| C128 | the same system with its overlays held in memory, 40 or 80 columns | COBOL128: the same, 40 columns, 5 KB less room | 80 columns later (the VDC) |
| extras | ACCEPT of one key, a numeric filter | the CALLs above | |

## Benchmarks

The BENCHMARKS folder on the disk (`languages/benchmarks/`): four small programs, each written the same way in FORTRAN (`.FOR`), COBOL (`.CBL`), APL (`.APL`) and C64 BASIC V2 (`.BAS`, a program), each printing its result and the time it took (the timer above; BASIC's `TI`):

- **LOOP**: count to 10000 in a loop (APL: by tail recursion, 10000 calls).
- **SIEVE**: the primes up to 250, Eratosthenes' way (53; APL: with whole vectors, a mask per number up to 15).
- **MULT**: the 30 by 30 times table, each product mod 7, added up (2361; APL: `+/+/7|(⍳30)∘.×⍳30`).
- **FILL**: the 1000 cells of the screen filled with balls, one PLOT (BASIC: two POKEs) at a time.

Jiffies (1/60 s; fewer is faster), measured 2026-12-13 in VICE 3.10, PAL, x64sc (a C64) and x128 (C128 mode, 40 columns, 1 MHz; there the BASIC programs run in BASIC 7):

| C64 | FORTRAN | COBOL | APL | BASIC V2 |
| --- | ---: | ---: | ---: | ---: |
| LOOP | 175 | 3906 | 22256 | 2501 |
| SIEVE | 23 | 665 | 4400 | 345 |
| MULT | 109 | 1592 | 1032 | 868 |
| FILL | 101 | 1857 | 11299 | 2438 |

| C128 mode | FORTRAN128 | COBOL128 | APL128 | BASIC 7 |
| --- | ---: | ---: | ---: | ---: |
| LOOP | 182 | 4073 | 23215 | 3227 |
| SIEVE | 25 | 702 | 4588 | 457 |
| MULT | 114 | 1662 | 1077 | 1104 |
| FILL | 106 | 1935 | 11786 | 2887 |

FORTRAN's compiled code is 8 to 25 times BASIC's speed; COBOL's interpreter is about BASIC's to half of it; APL is slow at loops (each call tokenizes the function's text again) and close to BASIC where whole arrays do the work (MULT). C128 mode is about 4% slower (the 128's heavier IRQ; BASIC 7 is 25-35% slower than BASIC V2).
