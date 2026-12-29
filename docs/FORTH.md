# FORTH: a fifth language, interactive (a design)

The user (2026-12-19): "another important language would be forth, indeed. perhaps we can start a design doc. some ideas: * start small * similar user interface as other interpreters * suport nice loading and saving of programs, from bench also... demo program suggestions, also for more elaborate ones?"

**Steps 1 to 4 are built, and part of step 5** (FORTH 0.01, release 0.82; 0.02; 0.03; FORTH 0.04 and FORTH128, release 0.83; FORTH 0.05: MAKE shakes the runtime too, [As built](#as-built-step-5-forth-005); 0.06: `FIND REFILL` and [CAVE](#cave); 0.07: a mouse button is no key, MAKE leaves strings' text out of its search; 0.08: `VLIST`, the variables at $C000, MAKE keeps the file code). **RUN64 FORTH** (`FORTH.R64`, C128 mode `FORTH128`): an interactive Forth, a run64 app and shell like FORTRAN, COBOL and APL ([LANGUAGES.md](LANGUAGES.md)), sharing their editor, runtime and file API. Written by us from the standard's word list; no other Forth's source or manual is copied. "Should" is required, "could" a suggestion.

## What it is

- **The language: a small subset of Forth 2012's CORE word set** (about 90 words in step 1, the rest of CORE and a few of CORE EXT, FACILITY, STRING later), 16-bit cells. Why 2012 and not Forth-79/83: today's tutorials, books' newer editions and other systems use its names (`S"`, `PARSE`, `FM/MOD`, `MS`); 83's differences (`NOT`, its `'` and `[COMPILE]`) are what learners trip on. Starting small means the words a first program needs, not an old standard.
- **Interactive first**: type `2 3 + .` at the `OK` prompt and see `5`; define `: SQUARE DUP * ;` and use it at once. The prompt is the KERNAL's screen editor, so RETURN on any line on the screen enters it again (APL's way).
- **Programs are text files**, `NAME.FTH` (PETSCII, SEQ; USR read too), not 1 KB block screens: Bench, READ, txed64 and a PC open them. A `BLOCK` word set could come later on a `.BLK` file or the REU (open questions).

## The user interface: as the other languages

Two prompts in one program, shown by their words: **`OK`**, where Forth lines run, and the **editor**, comp.asm's numbered lines exactly as in FORTRAN and COBOL ([languages/README.md](../languages/README.md#the-editor): a numbered line stored, the number alone deletes, CRSR up/down on the top or bottom row scrolls the listing, RENUM). Two prompts because at `OK` a line may start with a number (`10 EMIT`): a stored line and a Forth line cannot be told apart there.

| At `OK` | Does |
| --- | --- |
| `EDIT` | to the editor (its prompt `EDIT`); `EDIT NAME`: the listing from the line where `: NAME` is defined |
| `LIST`, `LIST 10-50` | the source, numbered, and on into the editor (RETURN on a listed line edits it) |
| `RUN` (F1) | `FORGET` back to the program's mark, then the whole source interpreted: its words defined again, its last lines run |
| `LOAD "NAME"` (F5), `SAVE "NAME"`, `SAVE` (F8) | the source in the editor, as the others: `.FTH` added, the file worked on remembered, `SAVING "NAME" ON 8`, the drive's text on errors, `LOADING...` and dots |
| `INCLUDE NAME` | a file interpreted straight from the disk, a line at a time (the 2012 word; the source in the editor untouched): for libraries, `INCLUDE TURTLE` |
| `SAVE-SYSTEM NAME`, `TURNKEY NAME WORD` | the dictionary as a PRG (below) |
| `MAKE NAME WORD` (F6) | one small PRG: a runtime and only the words `WORD` reaches ([MAKE](#make-one-program-a-runtime-and-its-words)) |
| `DIR` (F2: the `.FTH` files; `DIR *`: all), `DRIVE 9`, `HELP` (F7), `RUN "NAME"` | as the others; `RUN "NAME"` runs a program and comes back with the dictionary and the source checked ([LANGUAGES.md](LANGUAGES.md#as-shells)) |
| `WORDS` (or `VLIST`, fig-FORTH's name), `SEE NAME`, `FORGET NAME`, `.S` | Forth's own: the dictionary's names (SPACE pauses, through `more`), a word decompiled (below), the word and all after it gone, the stack shown without changing it |
| `BYE` (`EXIT`, `QUIT` too) | back to the shell (Forth's `EXIT` and `QUIT` mean other things inside a definition and should keep them: at the prompt only, `BYE` is the documented one) |

In the editor: `LIST`, `RENUM`, `NEW`, `LOAD`, `SAVE`, `DIR` as FORTRAN's; `RUN` (F1) interprets and goes to `OK`; `OK` (F4) back without running. RUN/STOP at either prompt silences the SID (release 0.80's rule). C= V pastes into a line once the languages have the clipboard ([CLIPBOARD.md](CLIPBOARD.md)).

## Loading and saving

- **The source**: `LOAD`/`SAVE` through the file API ([FILEAPI.md](FILEAPI.md), step 1: `f_open`, `f_read`, `f_write`, `f_close` via `languages/rt.asm`, xdos64's library when there, else the stub), the free memory one buffer, as FORTRAN 0.22.
- **INCLUDE**: `f_read` a block at a time into a 256-byte buffer, a line at a time to the interpreter; errors give the file's line (`?UNDEFINED WORD FOO IN TURTLE 12`). Nested to 4 files (an FCB each).
- **Turnkey**: `SAVE-SYSTEM NAME` saves $0801 up to `HERE` with FORTH's own head (its letters, `21 REMX ?RUN64 FORTH, A SYSTEM SAVED`, no `.FTH/R`); loaded and RUN, it comes back to `OK` with the words as they were. `TURNKEY NAME WORD` the same with a program's head (`20 REMX +PNCEIOJKH #T`, `21 REMX ?MADE WITH RUN64 FORTH`, an icon in 4352, as MAKE's), starting at `WORD` and ending when it returns (no `OK`). Headers kept (`SEE` and `'` work); stripping them later.
- **Bench**: `FORTH.R64`'s resource lines claim `.FTH/R` (`22 REMX .FTH/R`), so PREFS's SCAN or `UPDATEDB` put it in `-APPS` ([MINIBENCH.md](MINIBENCH.md#opening-documents-the-apps-table)): RETURN and a double click (RUN) load the file into the editor and run it (`/R`), then `OK`; the menu's OPEN loads it without running. The name comes as the other languages': `FORTH NAME /R /Dn` from BUF+COUNT (comp.asm's argument code, `"NAME",U` from Bench), the drive it came from.

## MAKE: one program, a runtime and its words

The user: "forth could also offer some kind of compile mode, where it makes one binary containing a runtime and the program." A turnkey saves the whole system; **`MAKE NAME WORD`** saves only what `WORD` needs, as FORTRAN's MAKE saves its runtime and the compiled code ([languages/README.md](../languages/README.md#how-it-fits-into-run64)):

- **What goes in**: the runtime (the primitives the program calls, and the IRQ wedge, rt.asm's pieces it uses: files, sound, the mouse) and the program's words reached from `WORD`: a walk of the code from it, every `JSR`, `JMP` and compiled address followed (a `DOES>` word's code, a `VARIABLE`'s or `CREATE`'s body with its `ALLOT`ted room, `[']`'s targets). Words not reached are left out; so are all **headers** (names, links), the outer interpreter, the compiler, the editor and the source.
- **How it moves** (the design; step 4 moves nothing: [as built](#as-built-step-4-forth-004)): the words kept are copied down behind the runtime, closed up. MAKE should have a **relocation mark** for every absolute address the compiler laid down (one bit a byte of code; how it is kept: open questions), so it knows which bytes to change and never mistakes a number for an address. The primitives are assembled with such a table too, so only the used ones go in; MAKE's first version could keep all of them (simpler, about 2.5 KB) and shake the user's words only.
- **The file**: a PRG at $0801 with the `SYS` line and its own head (`20 REMX +PNCEIOJKH #T`, `21 REMX ?MADE WITH RUN64 FORTH`, an icon in 4352, as FORTRAN's MAKE), `sys_init`, the stacks set, `WORD` called, `sys_quit` when it returns (or INFO's ending when it only printed). It runs from Bench, imon and CLI like any program, by its letters; RUN/STOP + RESTORE ends it. C128 mode: the runtime's C128 build at $1C01 with line 9.
- **Size**: HELLO about 1 KB with the shaken runtime (2.7 KB keeping every primitive), LIFE perhaps 3 KB, against 9 KB of system and the whole dictionary in a turnkey (guesses).
- **What it cannot do**: nothing needs a name at run time, so no `EVALUATE`, `INCLUDE`, `FIND`, `'` of a name typed in, `WORDS`, `SEE`, and no defining words run at run time (`CREATE` or `:` executed by the program: they need headers and the compiler); `ACCEPT` and numbers typed in still work (`>NUMBER` is a primitive). MAKE lists what it refused (`?NEEDS THE INTERPRETER: EVALUATE IN MAIN`); such a program is a turnkey instead.
- **The cost**: in FORTH itself, the walk and the copy about 0.8 KB, the relocation bitmap 1/8 of the dictionary while compiling (or MAKE compiles the source again with the marks on, no room taken otherwise).

## How it works

- **Subroutine threading** (recommended): a colon word is a list of `JSR`s ending in `RTS`; `DUP DROP 1+ 0= SWAP` and literals compiled inline as their few instructions, `EXIT` an `RTS`. A call costs 12 cycles; the classic indirect-threaded `NEXT` costs about 30-40 more a word (a guess to measure), so this is 2-3 times faster for 3 bytes a call instead of 2. With some 30 KB of room size matters less than speed, and the 6502's own stack is then the return stack for free.
- **Stacks**: the data stack in the zero page that BASIC leaves while its ROM is out, split lo and hi (2 x 32 bytes, X the pointer, `LDA lo,X`: no 16-bit pointer arithmetic); 32 cells is the standard's minimum. The return stack is page 1 (about 100 cells after the IRQ's and the KERNAL's share); `DO ... LOOP` keeps its index and limit there. Underflow and overflow are checked at the prompt and in `?STACK` after each word typed (`?STACK EMPTY`).
- **The dictionary**: a header a word: link (2 bytes, to the one before), the length and flags (`IMMEDIATE`, hidden while it is defined) in one byte, the name (up to 31 characters, case folded: `dup` finds `DUP`), then the code. One list in step 1; a hash of the first letter could come if `WORDS` passes 400. `HERE`, `ALLOT`, `,`, `C,`.
- **The outer interpreter**: a word from the line (spaces split), looked up from the newest; else a number in `BASE` (`HEX`, `DECIMAL`; `$FF`, `#10`, `%101` prefixes as 2012's; `-` first); else `?UNDEFINED WORD FOO`. Compiling: a word's `JSR` laid down, an `IMMEDIATE` one run.
- **Compiling words**: `: ;` `IF ELSE THEN` `BEGIN UNTIL AGAIN WHILE REPEAT` `DO ?DO LOOP +LOOP I J LEAVE UNLOOP` `RECURSE` `CREATE DOES>` `VARIABLE CONSTANT VALUE TO` `[ ] LITERAL POSTPONE ' [']` `( \` comments. A branch is a `JMP` (loops) or the stack's flag tested then a `JMP` over (`IF`). Backward branches check RUN/STOP (the KERNAL's `STKEY`, a few cycles) so a loop can be stopped.
- **Arithmetic**: `+ - * / MOD /MOD */ */MOD NEGATE ABS MIN MAX AND OR XOR INVERT LSHIFT RSHIFT = < > U< 0= 0<`; `/` truncates as FORTRAN's (symmetric), `FM/MOD SM/REM UM/MOD UM* M*` give both kinds and 32-bit results, so `*/` scales fixed-point numbers without overflow.
- **Strings and output**: `." S" TYPE COUNT EMIT CR SPACE SPACES . U. .R` `KEY ACCEPT`; PETSCII, so quote mode in `."` gives colour codes as in FORTRAN's strings.
- **Errors**: BASIC-style, as the others: `?UNDEFINED WORD FOO`, `?STACK EMPTY`, `?DIVISION BY ZERO`, `?COMPILE ONLY`, `?OUT OF MEMORY`, with the editor's line during `RUN` (`IN 30`); `ABORT"` prints its text the same way. An error empties both stacks, drops a word half-defined and goes to `OK`.
- **RUN/STOP + RESTORE**: rt.asm's NMI (as the others since 0.15): the screen, the SID, the IRQ as at the start, files closed, the stacks reset, a half-made word dropped, `OK`; the dictionary and the source kept. At `OK`: `BYE`.

### Our words

The languages' common extras ([LANGUAGES.md](LANGUAGES.md#our-own-extras)) in Forth's order, arguments first:

| Kind | Words |
| --- | --- |
| memory | `C@ C! @ ! +! FILL MOVE` (PEEK and POKE are `C@ C!`), `SYS ( a x y addr -- a x y p )` |
| screen | `CLS`, `AT-XY ( col row -- )` (2012's, through PLOT), `COLOR ( border paper -- )`, `INK ( c -- )`, `REVERS ( f -- )`, `PLOT ( x y char colour -- )`, `TEXT ( x y addr len colour -- )` straight into the screen RAM, `SCREEN@ ( x y -- char colour )` |
| keys | `KEY` (waits), `KEY? ( -- f )`, `GETKEY? ( -- c )` 0 for none (FORTRAN's KEY()), `JOY ( port -- bits )`, `MOUSE ( n -- v )` as FORTRAN's MOUSE(N), read in the IRQ |
| sound | `SOUND ( hz jiffies -- )`, `NOTE ( hz -- )`, `QUIET`, `VOLUME VOICE WAVE`; **`SFX ( n -- )`** plays a KLING effect through xdos64's `sfx_play` (quiet when the library is not there), `SFX-TABLE ( addr -- )` a `.SN64` table's rows (`sfx_init`; 0 xdos64's own), read with the FILE words (JUKEBOX's `LOAD-SFX`, in Forth); `sfx_frame` from the same IRQ wedge as the mouse, `XFN` kept ([XDOS.md](XDOS.md#the-sound-driver)) |
| time | `MS ( n -- )` (2012's, by the jiffy clock: 1/60 s steps; the K-F1 ... K-F8 constants are the F keys' codes), `TICKS ( -- n )` jiffies since the start, `TIME&DATE` (the clock as BASIC's `TI$`, the date 0 without an Ultimate) |
| system | `TURBO ( f -- )`, `TURBO? ( -- f )` through `common/turbo.inc`, disk I/O at 1 MHz anyway; `DOS" S0:OLD"`, `DS ( -- n )` the drive's error; `FREE ( -- n )`; `RANDOM ( n -- 0..n-1 )` |
| files | 2012's FILE words, a few, on the file API: `R/O W/O R/W BIN OPEN-FILE CREATE-FILE CLOSE-FILE READ-FILE READ-LINE WRITE-FILE WRITE-LINE DELETE-FILE`; a fileid is its FCB's address, an ior the drive's error number (0 none) |

## Floating point: not yet

No: start small. A later `F` word set (`F+ F* F. FSQRT FSIN`, its own stack of 5-byte numbers) on the BASIC ROM's FAC, as CALC does: the ROM switched in around each call; then each routine used (FADD, FSUB, FMULT, FDIV, FOUT, FIN, SQR, SIN, ...) is listed with its zero page in [ROM.md](ROM.md), as the project's rule for BASIC ROM calls requires.

## Memory (guesses)

| C64 | |
| --- | --- |
| the kernel: primitives, the outer interpreter and compiler, our words, comp.asm's editor and arguments, rt.asm's files and extras | $0801-$2C00 (about 9 KB; the Forth part 6-8 KB) |
| the dictionary, up from the kernel (`HERE`) | $2C00 up |
| the source, down from $BF00 | meets the dictionary: about 36 KB for both, `?OUT OF MEMORY` when they meet |
| TIB, PAD, INCLUDE's buffers, tables | $BF00-$BFEF ($BFF0-$BFFF the shell's) and page 3's free bytes |

The zero page: rt.asm's and the stacks' bytes in $02-$8F (BASIC's, its ROM switched out), KEEP and $0300, the launcher and $CC00-$CFFF left alone (the variables from $C000 since 0.08). **C128 mode**: the same build with `C128`, at $1C01, 5 KB less; the source in bank 1 while `RUN` reads it, as FORTRAN128 0.24 ([languages/README.md](../languages/README.md#bank-1-fortran128-024-release-081)); later the dictionary's data (big `CREATE ... ALLOT` arrays) in bank 1 through `FAR@ FAR! FARC@ FARC!`. 40 or 80 columns, the screen it starts on. (As built, 0.04: 5.6 KB less, the source in bank 0.)

## Testing

- `languages/forth/tests.py` on `../sim.py` (py65, the fake KERNAL and drive 8), as the others: lines typed, the screen read back.
- A core test suite of our own: each line a computation, `->`, the stack expected (`1 2 + -> 3`), for every word, with edge cases (`-32768 -1 /`, `0 0 ?DO`, `DOES>` twice); `tests_run64.py`'s conventions (the head, sys_init/sys_quit, arguments, the drive).
- The benchmarks (LOOP, SIEVE, MULT, FILL) as `.FTH` beside the others' ([LANGUAGES.md](LANGUAGES.md#benchmarks)): expected between FORTRAN's compiled code and BASIC (a guess: half FORTRAN's speed, several times BASIC's). VICE x64sc and x128 for the screen, the files, Bench; the timings on the user's machine.

## In order

| Step | What | Size |
| --- | --- | --- |
| **1** (built, 0.01) | the kernel: the stacks, the primitives, the dictionary, the outer interpreter and numbers (`BASE`), `: ;` `CONSTANT VARIABLE`, the console (`OK`, `.S`, `WORDS`, errors, RUN/STOP + RESTORE, BYE); the head (arguments: step 2, with LOAD) | 6 KB (5.9 KB built) |
| **2** (built, 0.02) | the control words, `CREATE DOES>`, strings, `SEE FORGET`; the editor (`EDIT`, `LIST`, `RUN`), `LOAD`/`SAVE`/`INCLUDE` through the file API; `.FTH/R` from Bench; the test suite; HELLO, TABLES, PRIMES; LOOP, SIEVE, MULT | 3 KB (7.2 KB built) |
| **3** (built, 0.03) | our words (screen, keys, sound and `SFX`, time, mouse, turbo), the FILE words, `RUN "NAME"`, `VALUE TO POSTPONE ACCEPT MOVE`; the medium demos; FILL | 2 KB (5.4 KB built) |
| **4** (built, 0.04) | `SAVE-SYSTEM`, `TURNKEY`; **MAKE** (the user's words shaken, every primitive kept); FORTH128 (the source in bank 0) | 2 KB (2.7 KB built) |
| **5** (part built, 0.05) | **MAKE shaking the runtime too**, no headers (HELLO 2004 bytes, 8 blocks); `AT-XY? COLOR? INK?`; `COLOR` on the C128's 80 columns; the demos as planned | 2.9 KB (of it MAKE's table 2 KB) |
| **6** (begun, 0.06) | `FIND`, `REFILL`; [CAVE](#cave), the first elaborate demo | 0.1 KB |
| 7 | more: FORTH128's source in bank 1, `PAUSE` and tasks, `BLOCK`, far data in bank 1, the F words, headers stripped from turnkeys, the elaborate demos | |

## As built (step 1, FORTH 0.01)

The code and its map: [languages/forth/README.md](../languages/forth/README.md).

- **FORTH.R64, 6005 bytes (24 blocks)**: rt.asm's start, end, NMI and print ($0801-$0C8F, the rest of it cut by `fthbuild.py`), the kernel and 102 words ($0C8F-$1F74, 4837 bytes); the dictionary $1F74-$BF00, **40844 bytes free**. rt.asm and comp.asm are read, not changed (FORTRAN's, COBOL's, APL's builds as they were).
- **48 cells** of data stack ($30-$5F, $60-$8F): rt.asm's bytes are $22-$2A only. An overflow is seen after the word typed (`?STACK FULL`); more than 96 cells inside one word would reach $00-$01, as in any Forth on the 6502.
- **Inline**: literals (9 bytes), `CONSTANT`s and `VARIABLE`s as literals, and 30 short primitives (`DUP DROP SWAP OVER + - 1+ @ ! AND ...`); `>R R> R@` are always inline (`PHA`, `PLA`), compile only. A `JSR` last in a word becomes a `JMP` (step 2's `THEN` must clear `LASTJ`, the place of the last `JSR`).
- **Not in step 1**: `RECURSE` and the control words (step 2: a word is hidden until its `;`, so `: X X ;` is `?UNDEFINED WORD X`), the editor, files, arguments and `.FTH/R` (claimed with LOAD, not before: a double click would start FORTH without the file). F7 is `HELP`; the others' F keys come with their commands.
- **Speed** (VICE x64sc, PAL): 1,000,000 `1+` in nested words (10 levels of 10 calls, 111,111 calls) took 678 jiffies (NTSC 658), 6.8 per 10,000 with 1,111 calls; BASIC's LOOP (10,000 times round a `FOR`) takes 2501, FORTRAN's 175. Not the same program: the LOOP benchmark in Forth waits for `DO LOOP`.
- **Tests**: `languages/forth/tests.py` (172: stack effects, negatives, `/ MOD */ */MOD FM/MOD SM/REM UM/MOD`, comparisons, `BASE`, `HEX`, the prefixes, definitions, `CONSTANT VARIABLE`, errors), `tests_run64.py` (the head, `BYE EXIT QUIT` giving back KEEP and $02-$8F); VICE PAL and NTSC from Bench on the languages' disk: `2 3 + .`, a word, `WORDS`, errors, RUN/STOP + RESTORE in a long word (`OK`, the words kept), `BYE` to Bench.

## As built (step 2, FORTH 0.02)

- **FORTH.R64, 14761 bytes (59 blocks)**: the runtime $0801-$0FC8 (rt.asm's, its file API now kept: +825 bytes), the kernel and **148 words** $0FC8-$4307 (13119 bytes; comp.asm's editor, arguments, LOAD/SAVE/DIR and shell borrowed by `fthbuild.py` about 3 KB, `SEE` 1.6 KB); **the dictionary $4307-$9800, 21753 bytes free; the source $9800-$BF00, 9983 bytes** (a fixed split: `?OUT OF MEMORY` at either end). Much more than the 3 KB guessed: the editor and the files are the bulk. rt.asm and comp.asm read, not changed.
- **The words added**: `IF ELSE THEN BEGIN UNTIL AGAIN WHILE REPEAT DO ?DO LOOP +LOOP I J LEAVE UNLOOP RECURSE CREATE DOES> >BODY ." S" ABORT" ABORT .( COUNT WORD CHAR [CHAR] ['] .R FILL TICKS FORGET SEE`, and `EDIT OK LIST RUN LOAD SAVE INCLUDE DIR DRIVE NEW RENUM`.
- **Branches**: `IF` is `INX`, the flag tested, a `JMP` over; `THEN` and every branch target clear `LASTJ`, so no tail `JMP` crosses one. `DO` keeps the limit and the index on the 6502's stack (`I` is `TSX` and two loads); `LOOP` an `INC` and a compare, `+LOOP` the standard's boundary crossing (by the sign's overflow). Each backward branch tests RUN/STOP (`BIT STKEY`, 7 bytes): `?BREAK`. `;` checks the control words were closed (`?UNBALANCED`). `RECURSE` is a `JSR` to the word's own start (a `JMP` when last).
- **CREATE** lays down a literal of the body and `RTS` with 2 spare bytes; `DOES>` puts a `JMP` to its code there (`?NOT CREATED` on another word). `CONSTANT`s and `VARIABLE`s stay inline literals.
- **SEE** reads the code back: literals, `IF ELSE THEN`, loops, `LEAVE`, strings, `RECURSE`, inline primitives (the longest match), `CODE DUP` for the kernel's, `VARIABLE V`, `5 CONSTANT C`, `CREATE B`, `CREATE FIVE ( DOES> OF K )`; what it cannot name is `$xx`. `WHILE ... REPEAT` comes back as `IF ... AGAIN THEN` (the same code).
- **The editor** (comp.asm's as in FORTRAN): `EDIT` is its prompt, `OK` Forth's; Forth lines run at both (a line starting with a number is stored at `EDIT`). F1 RUN, F2 DIR, F3 LIST, F4 EDIT / OK, F5 LOAD, F7 HELP, F8 SAVE. `RUN` forgets back to the mark it set at the first `RUN` (the words typed before it stay), then interprets each line; an error: `?UNDEFINED WORD FOO IN 20`, at `OK`. `EDIT NAME` lists from `: NAME`.
- **Files**: `LOAD`, `SAVE` (`.FTH` added, the name remembered; `SAVE "OTHER"` over an existing file asks `REPLACE "OTHER.FTH"? Y/N`), `INCLUDE NAME` a line at a time from a 240-byte buffer under $BF00 (one level: `?NESTED INCLUDE`), errors as `IN LIB.FTH 2`. `FORTH NAME /R` (Bench's RETURN) loads and runs; `FORTH NAME` (OPEN) loads; `.FTH/R` on line 22.
- **Speed** (VICE x64sc PAL, jiffies; FORTRAN / BASIC V2 in [LANGUAGES.md](LANGUAGES.md#benchmarks)): LOOP 110 (175 / 2501), SIEVE 15 (23 / 345), MULT 107 (109 / 868); NTSC 107, 15, 103. 23 times BASIC on LOOP, as fast as FORTRAN's compiled code or faster.
- **Tests**: `tests.py` 266 (step 1's 172; the control words, nested `DO` with `LEAVE`, `+LOOP` both ways, `RECURSE` factorial, Fibonacci, GCD, `DOES>` constants, arrays and counters, strings, `.R`, `SEE`'s output, `FORGET`, the errors; the editor, `RUN`, `LOAD SAVE INCLUDE` on the simulated disk, SAVE's question, the arguments); `tests_run64.py` (line 22). VICE PAL and NTSC from Bench: HELLO run by RETURN, a line edited and `RUN`, `SAVE` asking, `LOAD`, the listing scrolled to its top and bottom, an error inside `IF`, `?BREAK` and RUN/STOP + RESTORE in a long `DO LOOP`, the benchmarks, TABLES by the menu's OPEN.

## As built (step 3, FORTH 0.03)

- **FORTH.R64, 20131 bytes (80 blocks)**: the runtime $0801-$1196 (rt.asm's clock, `SYS`, joystick and mouse now kept too), the kernel and **203 words** $1196-$59E7 (18513 bytes: 5.4 KB more, not the 2 KB guessed; the FILE words, INCLUDE's levels and `RUN "NAME"` are the bulk); **the dictionary and the source share $59E7-$BF00, 25880 bytes free** (`FREE`). rt.asm and comp.asm read, not changed (FORTRAN's, COBOL's, APL's builds as they were).
- **The split moves**: the source (comp.asm's lines) sits above the dictionary, starting anywhere (`SRCV`). When `HERE` reaches it, the source moves up against $BF00 (`grow`, a byte-exact `MOVE`; RUN's place in it moves along); when a line typed or `LOAD` needs room, it moves down to 1 KB above `HERE`, or half way (`gsrc`). `?OUT OF MEMORY` only when both are full.
- **Words added**: `MOVE ACCEPT VALUE TO POSTPONE`, the screen, keys, sound, time and system words and the FILE words of the table above. `VALUE` is an inline literal read from its own 2 bytes; `TO` checks for one (`?NOT A VALUE`). `POSTPONE` compiles an IMMEDIATE word's call, another's compiling.
- **The FILE words**: 7 FCBs (`common/fstub.inc`'s `f_call`), files 3-9: 0-2 INCLUDE's levels, 3-6 the program's (70 when none is free). `R/O` tries the name, then `,U`; `W/O` and `CREATE-FILE` scratch first; `R/W` appends (`,A`); `BIN` a PRG. `READ-LINE` stops at RETURN (not counted), flag false at the end. The command channel stays open while any file is (closing 15 would close the drive's files); `DOS"` sends through it, `DS` the drive's answer.
- **INCLUDE** reads a line at a time with `f_read` (stop byte 13) into TIB, the line it came from saved: **3 deep** (`?INCLUDES TOO DEEP`); errors name the innermost file and line.
- **The IRQ**: one wedge in front of the KERNAL's: rt.asm's mouse reader when `MOUSE` was asked, then xdos64's `sfx_frame` once `SFX` found the library (`XU`, `sfx_init`), every sixth left out on PAL (the KERNAL's IRQ is 60 Hz there too), `XFN` kept. `LOAD-SFX` is Forth, in JUKEBOX: `READ-FILE` the `.SN64`, `SFX-TABLE` its rows (+7).
- **RUN "NAME"**: comp.asm's shell; HERE, LATEST, the source's place, RUN's mark and the dictionary's sum in SHKEEP+6..15. Back, the words are there again, or `?WORDS LOST` when the program overwrote them.
- **Speed** (VICE x64sc PAL, jiffies): FILL 84 (FORTRAN 101, BASIC 2438; NTSC 82); MANDEL about 22 s, LIFE about 1.2 s a generation (the neighbours counted with `C@`), SORT about 5 s; `1000 MS` 62.
- **Tests**: `tests.py` 329 (every new word: the SID's and the screen's bytes, `MS` by the jiffies, `RANDOM`'s range, `VALUE TO POSTPONE MOVE ACCEPT`; nested `INCLUDE`, the FILE words' round trip, `DELETE-FILE`, `DOS"`, the FCBs running out, the source moving both ways; 9 demos run); `tests_run64.py`. VICE PAL and NTSC from Bench: each demo (FIZZBUZZ, BASES, BOX, DICE, HANOI, SORT, FILL, MANDEL, LIFE; JUKEBOX playing 8 of GAME.SN64's effects through xdos64 (`3 SFX`: 59 stores to the SID, 0 before); NOTES, then `R/W` appending a line and `READ-LINE` reading all four back on the .d81; SKETCH drawing with a fake 1351, the POT reads pointed at RAM), `TIME&DATE`, `RUN "HELLO"` (FORTRAN's) and back with the words and the source. (VICE 3.10 itself quit now and then during a binary monitor command in these runs, with the C64 in the KERNAL as expected: the runs were repeated in parts.)
- **Left for step 4**: `SAVE-SYSTEM`, `TURNKEY`, MAKE, FORTH128; `R/W` opens to append, not to read and write; `TIME&DATE`'s date from the Ultimate; `SEE` not trimmed (1.6 KB); the demos as planned in places (DICE without `SFX`, BOX with `PLOT`, LIFE with `PLOT`, JUKEBOX without note names, RPN without new words, SORT an insertion sort only).

## As built (step 4, FORTH 0.04)

- **FORTH.R64, 22872 bytes (91 blocks)**: forth.asm in two parts (`;@RT`, `;@IA` marks; `fthbuild.py` puts the RT ones first and checks no RT line names an IA label, nor runs on into one): **the runtime $0801-$2C55** (rt.asm's, every primitive and word a program can call, comp.asm's file helpers, MAKE's unpacking), then the rest (interpreter, compiler, editor, `SEE`, defining words, MAKE) to $6478; **23111 bytes free** (0.03: 25493). rt.asm and comp.asm read, not changed.
- **SAVE-SYSTEM NAME, TURNKEY NAME WORD**: $0801 up to `HERE` as a PRG through the FILE words' writing (`W/O BIN`, scratched first), the head swapped for the file's (same length), `DICT0 LAT0` (HERE and LATEST at the start) set to now; `MKXT` the word to run (TURNKEY). Errors in a turnkey end it (`ABRTV`, the error vector).
- **MAKE NAME WORD**: the file is the runtime as it is in memory (its head a program's, `JMP mkgo` at the entry), a table (address and length of each piece), then the pieces: each user word kept, its code only (no header). Nothing is relocated: `mkgo` copies each piece back to where it was (the last first, each from its end: every piece goes up), sets `HERE` and runs `WORD`. **The walk**: every byte pair of a word kept and every literal's value that falls in a user word keeps that word, again until none is added (a number taken for an address only keeps a word more); then the kept colon words are read as code (6502 lengths, strings skipped), and a `JSR` or `JMP` into the interpreter's part is refused, with its word: `?NEEDS THE INTERPRETER: SEE IN Y` (a word only reached through a `DOES>` from its `DOES>` on). `CREATE`'s bodies and `VARIABLE`s are data, not read as code.
- **A made program ends** as INFO when it only printed (the stack, the NMI, R6510, the zero page given back; no screen cleared), through `sys_quit` when it used `CLS COLOR PLOT TEXT NOTE SOUND SFX MOUSE` (`TOOK`); an error prints and ends it.
- **Sizes** (VICE PAL): HELLO 9340 bytes (37 blocks), JUKEBOX 10559, SKETCH 10127: the 9.3 KB runtime is nearly all of it (FORTRAN's made programs: 9 blocks); a saved system with two words 23949 bytes.
- **FORTH128** (`fthbuild.py c128`, `forth128.prg`, 23340 bytes, 92 blocks): $1C01 with line 9, the runtime to $41C9, **17523 bytes free**; `boot` and `warm0` right after the head (BASIC 7's ROM is at $4000-$BFFF until `sys_init`); COUNT ($0D on the 128, BASEV's high byte) kept across `rtini`; `PLOT TEXT SCREEN@ INK WORDS` on 40 or 80 columns (rt.asm's `scr_st col_st ink_set`, X kept around them); `SFX` quiet; MAKE, SAVE-SYSTEM and TURNKEY write C128 programs (MAKE and SAVE-SYSTEM tried in x128). On the C128 disk and the languages disk's C128 folder. Benchmarks (x128 PAL, 40 columns): LOOP 115, SIEVE 16, MULT 111, FILL 108.
- **Tests**: `tests.py` 347 (MAKE's programs run in a C64 whose memory above the program is BRKs: HELLO, shaking, `VARIABLE`, `VALUE TO`, `DOES>`, a `CREATE` table of xts, a `CREATE ... ALLOT` across a page, strings, `LEAVE`, `RECURSE`, the defaults, HANOI, FIZZBUZZ, errors, the refusals; SAVE-SYSTEM reloaded, TURNKEY), `tests_run64.py` (the three heads, the zero page and NMI given back). VICE x64sc PAL from Bench: SAVE-SYSTEM, MAKE of HELLO, JUKEBOX, SKETCH; HELLO run from Bench; after a reset `LOAD"SQS",8` and RUN: `5 SQ . V @ .` gives `25 7`; `LOAD"TK",8` RUN prints `TURNKEY RAN 9`; the refusals. x128 from CLI128: FORTH128 on 40 and 80 columns, MAKE "HI" run from CLI128, SAVE-SYSTEM reloaded.
- **Left for step 5**: MAKE shaking the primitives and leaving the runtime's headers out (a relocation table then); FORTH128's source in bank 1 (as COBOL128's); `COLOR` on 80 columns (the VDC's background); a SAVE-SYSTEM / TURNKEY without the editor and the interpreter's headers.

## As built (step 5, FORTH 0.05)

- **MAKE shakes the runtime**, still without relocating: every piece goes back where it was. `fthbuild.py` cuts the runtime after mkgo's part (`fixend` to `rtend`) at every label; a piece falls into the next unless it ends with `RTS JMP RTI` (data too, conservatively), and needs what its lines name (`#<X` and `#>X` too). Pieces named only from the one before are joined: **602 groups**, their sizes, flags (falls on, a header: never kept) and needs (374, those reached anyway left out) in a table in the rest of FORTH (about 2 KB). MAKE keeps the groups mkgo's part needs and those any byte pair of a kept word falls in, then what they need until none is added.
- **The file**: the head, mkgo's part (first in the runtime, `;@FIX` to `;@FIXEND`), the runs of kept groups, the user's words, then the table of pieces (address, length). mkgo moves that table up to `HERE`, puts each piece back, the last first and each from its end, on FREKZP's zero page only (BASIC's bytes are sys_init's to keep), the ROMs out meanwhile (C128: the MMU), then `mkrest`.
- **Sizes** (made in the simulator, as in VICE): HELLO **2004 bytes, 8 blocks** (2203 bytes, 9 blocks since 0.08 keeps the code that closes files at the end) (0.04: 9340, 37), JUKEBOX 7288 (the new word set; 0.04's 10559), SKETCH 4389 (10127). FORTH.R64 25908 bytes (102 blocks), **20060 bytes free**; FORTH128 26545 (105), 14303 free.
- **Words**: `AT-XY? ( -- col row )` (the KERNAL's PLOT), `COLOR? ( -- border paper )`, `INK? ( -- c )` (on the C128 the VDC's colours as the VIC's: rt.asm's `pap_get ink_get`); `COLOR` sets the VDC's background on 80 columns.
- **Demos**: DICE throws with `1 SFX` each, JUKEBOX note names and `CHORD` on three voices, effects by name (`CREATE ... DOES>`), RPN's new words `SQRT % M R C` its keys (a table of xts), SORT a quicksort after the insertion sort (VICE PAL: 183 jiffies), BOX of `AT-XY` and PETSCII's lines, LIFE a row at a time with `TEXT` (VICE PAL: 103 jiffies a generation, 0.04's `PLOT` of changed cells about 72).
- **Tests**: `tests.py` 354 (the new words; a made program runs with every byte not kept a BRK, once mkgo has put the pieces back; HELLO under 2300 bytes), `tests_run64.py`. VICE x64sc PAL: FORTH 0.05 from Bench, the demos, `MAKE "HI5" HELLO` (2004 bytes) run from Bench, JUKEBOX's chords (528 stores to the SID).

## Demos

On the disk's FORTH folder as `.FTH`, each showing one thing:

- **Small**: **HELLO** (`: HELLO ." HELLO!" CR ;` and a word typed at `OK`; built); **TABLES** (a times table: `DO` in `DO`, `.R`; built); **FIZZBUZZ** (`IF ELSE THEN`, `MOD`); **PRIMES** (the sieve below 1000: `CREATE ... ALLOT`, `C@ C!`, `+LOOP`; built, named so beside the SIEVE benchmark); **BASES** (a number in `HEX`, `DECIMAL`, binary: `BASE` is just a variable); **BOX** (a word that draws a box with `AT-XY` and PETSCII's lines: words as building blocks); **DICE** (`RANDOM` and `SFX` on each throw); all built.
- **Medium**: **HANOI** (recursive, `RECURSE`, each move shown and the discs drawn); **LIFE** (on the text screen with `TEXT`: speed against FORTRAN's and APL's LIFE); **JUKEBOX** (a word set for the SID and KLING's effects: `C4 E4 G4 CHORD`, `SFX` by name); **RPN** (a calculator that extends Forth itself: new words for `SQRT`, `%`, a memory, the prompt as the display); **MANDEL** (a mandelbrot in text with 16-bit fixed point and `*/`); **SORT** (an insertion sort and a quicksort on an array, the steps drawn); all built (0.05).
- **Elaborate**: **CAVE** (a text adventure, built: [below](#cave)); **LANDER** (a moon lander with sprites and sound, built: [below](#lander)); **TURTLE** (turtle graphics on the bitmap: `FORWARD RIGHT PENUP`, `: SQUARE 4 0 DO 50 FORWARD 90 RIGHT LOOP ;`); **ASM** (a 6502 assembler vocabulary, `CODE ... END-CODE`, `LDA# STA,`: the classic Forth trick of an assembler in fifty words); **BLKED** (a block editor for 16 x 64 screens, the step-5 `BLOCK` words on the REU); **SEQ** (a music sequencer DSL: patterns of notes as words, a song as a list of patterns with transposes, the tracker's idea in [ROADMAP.md](ROADMAP.md)); **SPRITED** (a sprite editor: 24 x 21 with the mouse, saved as words that rebuild it); **TASKS** (a cooperative multitasker, `PAUSE`: a clock in the corner and a tune playing while `OK` takes lines); **PEOPLE** (POLYSORT's `PEOPLE.DAT`, 150 records, read with `READ-LINE`, sorted and listed: the time against COBOL's POLYSORT, [cobol/README.md](../languages/cobol/README.md#polysort-a-polyphase-merge-sort-to-watch)).

### SKETCH

A PETSCII paint program (0.07), about 100 lines. The picture is 40 by 19; below it the colours, the brushes, the commands. A mouse in port 1 (left draws, right erases), a joystick in port 2, or the cursor keys and SPACE; `+ -` the colour, `< >` the brush, `C S L Q` the commands. `STROKE` draws a line from the last cell to this one, so a fast hand leaves no gaps. SKETCH.PET is 760 screen codes, then 760 colours.

### CAVE

THE SEA ORGAN (0.06; the user: "make a bigger demo for forth"): a text adventure, 18 rooms, 13 things to carry, 100 points, no way to lose. The player's words are Forth words, so the dictionary is the parser. `CAVE.FTH` includes three files, a line at a time from the disk: CAVE-ENGINE (printing, rooms, things, reading a line), CAVE-WORLD (the map and the texts), CAVE-PLAY (the puzzles and the verbs).

- **The loop** (`OBEY`) is an interpreter in a few lines: `REFILL` reads a line, `BL WORD FIND` finds each word, `EXECUTE` runs it. A word not known gets an answer, not an error. For this 0.06 has two of 2012's words: `FIND ( addr -- addr 0 | xt 1 | xt -1 )` and `REFILL ( -- true )` (always from the keyboard, not an INCLUDEd file's next line).
- **Verb before noun**: `TAKE` runs first and reads its noun with `WORD`; nouns push their number, so `LAMP TAKE` works too.
- **Whose word it is**: its address tells. The nouns, the verbs and the little words (`THE`, `TO`) are defined in blocks, marked with `HERE`; anything outside them (`BYE`, `!`) the player cannot say. The game's `DROP`, `I`, `LOAD` and `SAVE` come last, so its own code still uses Forth's. After CAVE those names stay the game's at `OK`: `FORGET DUP` (its first word) gives them back.
- **Defining words**: `ROOM`, `THING`, `PATH`, `FLAG`, `VERB` with `CREATE ... DOES>`; `SAY"` and `REPLY"` with `POSTPONE`, their texts packed three letters to a cell.
- **Small, not fast**: short words are laid down inline (`DUP` 9 bytes, `@` 19); `: DUP DUP ;` makes each use a call of 3. This and the packing took CAVE from about 28 KB to 18.7.
- **Memory**: 657 bytes left on the C64, started from Bench (its loader in the editor); 1.1 KB with `INCLUDE CAVE` at `OK`. FORTH128 has 14 KB free: too little for it.
- **As a program**: `TURNKEY "CAVEGAME" CAVE` (45.7 KB, 180 blocks: more than the languages' disk has free). MAKE refuses it: it needs the dictionary.
- **SAVE** and **LOAD** keep the 80 bytes of the game's state in `CAVE.SAV`.

### LANDER

A moon lander, in one file, C64 only. Bring the ship down on a pad with speed and drift 12 or less; the narrow pads pay 2 and 5 times as much, the fuel left counts too. Three ships; each level pulls harder and has narrower pads, and from level 3 there may be a solar wind. A ship that flies off the screen, at the top or a side, is lost in space. A joystick in port 2, or the cursor keys (or A and D) and SPACE; `P` pauses, `Q` leaves. The best score is kept in `LANDER.HI`.

- **The pictures are in the source**: `R .##:####:##.` is a word that reads its row of 12 double dots and lays down 3 bytes. One sprite block is free under the screen (block 11, $02C0), so each shape is copied into it; the explosion is four sprites sharing it, its dots taken out at random.
- **Fixed point**: places in 1/64 dot, speeds in 1/1024 dot a step, shifts instead of division.
- **A step a frame**: `SYNC` waits for the beam below the picture, the ship is moved first, then the rest. The slow things (a number in the status line, the flame, the stars) take turns, so a step fits in a frame on NTSC too.
- **The ground** is a table of 320 heights, one a dot, filled as the mountains are drawn: a foot touches when its line is below the table's.
- **Two keys at once**: `KEYS` reads the keyboard's rows from CIA 1, as `KEY?` knows only the last key.
- **Memory**: the words take 16 KB, 3.8 KB stay free. The source (14 KB) and the words do not both fit, so from the editor (`RUN`, Bench's RETURN) it asks, clears the source and compiles the file from the disk: about a minute and a half at 1 MHz.
- **As a program**: ready as LANDER.R64; your own: `TURNKEY "LANDING" LANDER` (43 KB), or `MAKE "LANDING" LANDER` (22 KB).
- After RUN/STOP, `TIDY` takes the ship off the screen.

### LOGO

A turtle Logo after Commodore's, C64 only; its commands: [README](../languages/forth/README.md#logo). The source is LOGO-TURTLE and LOGO-WORDS in FORTH and `logo.asm`; `mkdemo.py logo logo` makes the ready program of them. `INCLUDE LOGO` on a C64 compiles the FORTH part only, to look at: without the machine code it does not run.

- **Only a program**: its words take 18 KB and the picture 9 KB, which do not both fit beside FORTH. A made program has no interpreter, so LOGO uses that room: $2DC0-$717F for the turtle's shapes, the stacks, the picture ($4000, VIC bank 1), the player's words. Nothing outside FORTH's own memory is taken: xdos64's $CC00-$CFFF and the RAM under the KERNAL stay.
- **A line becomes tokens** (a byte for a word it knows, 3 for a number or a name); `STEP` does one after another. What waits for its inputs, `REPEAT`, `IF` and the player's words lie on a stack of LOGO's own, not on the 6502's, so recursion goes about 60 deep, and a word that calls itself last goes on for ever.
- **Machine code** (`logo.asm`, 2.4 KB at $C2C0, over the variables): the split screen by a raster interrupt, which also hides RUN/STOP from FORTH; the lines, the turtle turned, the editor.
- **The turtle** is one portrait of 16 by 16 dots in the source, turned by the sine table to one of 24 directions the first time it is needed. Places are in 1/64 dot.

## Compiled files: INCLUDE once, then LOAD (designed, for after 0.86)

The user (2026-12-29): "forth might make use of loadable modules, already compiled forth, which is just loaded from disk. these could be used by include and such to speed up the compile"; "can't move as such, but this might not be really needed. include should check and produce appropriate compiled files." Not built. Before RASTER.FTH, which is then such a file.

`INCLUDE LANDER` compiles as now and leaves **`LANDER.FTC`** beside the source: the words as they lie in memory, headers too. The next `INCLUDE LANDER` finds it, sees that it fits and loads it: one LOAD for LANDER's minute and a half at 1 MHz. Nothing to type, nothing to know; `FORGET`, `SEE`, `MAKE` see no difference.

**Nothing moves.** A compiled file is good only for the place it was made at. That is the usual case: the same program includes the same files in the same order, from an empty dictionary. Elsewhere it does not fit, and INCLUDE compiles and writes it anew.

**A slice of `SAVE-SYSTEM`**: that saves $0801 to `HERE`, this only what one INCLUDE added, by the same code. (MAKE's files will not do: they have no headers, so no new code can use their words.) New are the checks, the LOAD to `HERE` and the last line.

**Only what is needed** (the user: "this way forth can include only the stuff it need and have it compile as needed. next time it compiles faster"): a program includes the libraries it uses, each compiled once. Then FORTH itself can be smaller: words few programs use (files, sound, the mouse, `SEE`) could move out of the kernel into libraries; which ones, to be measured then. Libraries in another order lie elsewhere and compile again, so: one order for ours (the system's first, the program's last), and a library includes nothing itself but says what it needs.

**Programs in chunks, and finding a word** (the user: "it also lets you separate programs into nice chunks. we were mentioning smarter editor which can find stuff, no?"): with a program in several files, `EDIT NAME` has to know which one. A `.FTC` has every word's name already; with the source's line beside each (2 bytes a word) it is the program's tags file too: `EDIT NAME` loads the right file and goes to the line. In the file being edited the editor looks in the text itself, as proposed for all the languages ([LANGUAGES.md](LANGUAGES.md#to-discuss-a-design-session), Going to a name). Small files without a `.FTC` are read through when the name was not found.

**Does it fit?** All of these, else the source:

| Checked | Because |
| --- | --- |
| FORTH's build | the built-in words' addresses are in the code |
| `HERE` | nothing moves |
| the words there already: a sum over their headers, names and addresses, and the constants' values | the code calls them; not their variables, which change as programs run |
| the source's size, in blocks | edited since. One directory request, `$:LANDER.FT*`, gives both files and their sizes |

- **An edit that keeps the size** is not seen by its blocks (the drives' dates cannot be relied on). FORTH's own `SAVE` scratches the `.FTC`, so only another editor can do it. `INCLUDE NAME /N` compiles anyway.
- **The checks' bytes are at the file's end**: it is loaded straight to `HERE`, then looked at; `HERE` and the newest word are set only when all is right. A file that does not fit costs its LOAD, no more.

**The last line is run, not kept.** Programs end with the line that starts them (`SKETCH`, `TURBO LANDER`). So the file is written just before the last line, while the variables still have their first values, with that line as text; loading it runs the line. If the last line ends a definition, the file is written after it.

**What a file does while it is read** (`.(`, a colour set) in the lines before is not done again. What it puts into the dictionary is kept (tables, `CREATE`, names' lists). Written only when it can be right: not if the lines leave something on the stack or change `BASE`. A file that must be read each time says so: `NO-FTC` in it.

**When nothing is written**, without a word: the source took less than about 5 seconds; the disk is full or protected; an error in it; it has `INCLUDE` in it (CAVE, LOGO: their parts have files of their own, so an edited part is seen).

**FORTH128** has other addresses: `.FT8`, or the two would write over each other's. **Bench** shows both as compiled files, not to be opened.

**Where the room is**: the file is about as large as the source (LANDER 16.9 KB for 14.7). It is loaded where the words go; the free memory is checked first, by its blocks. With the editor's source in memory as now.

**Tried** (the simulator, 2026-12-29): LANDER, LOGO-TURTLE and JUKEBOX compiled at four places each differ only in addresses (933, 317, 77 of them), and moving those gives the same bytes as compiling there. So a file that moves is possible later, with a list of its addresses, if one place turns out too narrow.

**In order**: 1. writing and checking, in the simulator: every example the same with and without its file; 2. the times, on a 1541, JiffyDOS and the U64; 3. RASTER.FTH.

## Display lists: RASTER.FTH (designed, for after 0.86)

The user (2026-12-29): FORTH could have [RASTER](RASTER.md) and "a nice safe way to switch display lists", "perhaps as a library of sorts". Not built. C64 first.

A file, `INCLUDE RASTER`: `common/raster.inc`'s driver (623 bytes) and the words that make its lists. FORTH does not grow by it, but for the hook below; a program without it pays nothing.

```
INCLUDE RASTER
DLIST: BARS
   66 LINE   6 $D021 POKE,
  130 LINE   2 $D021 POKE,
;DLIST
BARS SHOW      \ from the next frame
NORMAL         \ no list, the screen as before
```

| Word | Does |
| --- | --- |
| `DLIST: NAME` ... `;DLIST` | makes a list in the dictionary; NAME gives its address |
| `LINE ( n -- )` | what follows happens at line n of the frame |
| `POKE, ( c addr -- )` | stores c there: $D000 up, the chips and the colour RAM |
| `POKES, ( c1 .. cn n addr -- )` | n bytes, at addr and up (n at most 8) |
| `SHOW ( list -- )` | starts the driver, or gives it the next list: taken at the frame's end, so never half of each |
| `NORMAL` | stops it, the VIC's registers as they were at the first `SHOW` |
| `FRAME` | waits for the next frame |
| `VALUE> ( list n -- addr )` | the byte of its nth store, to change it: in the list not shown, then `SHOW` |
| `SPLIT ( row mode1 mode2 -- list )`, `EDGE ( row list -- )` | the common one ready made: a mode above the row, another below; the row moved |

**What `;DLIST` does and checks**: the lines go down the frame (else `LINE ORDER`), 256 bytes at most (`LIST TOO LONG`), only $D000-$DFFF in `POKE,`. It adds the KERNAL's part and the end itself, so the keys and the clock cannot be forgotten: after the last line, at 251 at the latest, or NTSC would miss it. Lines nearer than 4 come late ([Timing](RASTER.md#timing)): said, not refused.

**No FORTH word in a list.** The interrupt comes in the middle of any word, with its data stack and zero page in use; a word is also too slow for a line. Machine code only inside the ready-made effects (`SPLIT`).

**Safe: every way out**

| Way | What puts the screen back |
| --- | --- |
| RUN/STOP + RESTORE; leaving FORTH; the end of a MAKE program | FORTH already, for the interrupt, CIA 1's timer and the six VIC registers in `qu_regs`; not what a list may store elsewhere ($DD00, the VIC's bank): **the hook** there too |
| an error, RUN/STOP, `ABORT` | **the hook** |
| `FORGET`, `RUN` again, which take the list or the driver away | **the hook**, before the memory is free |

The hook is an address in FORTH, called by `abort`, `FORGET`, `RUN`, RESTORE and the way out when it is not 0; the library's `NORMAL` puts itself there. A few dozen bytes, the only change to FORTH. Looking from the interrupt whether the list is still there is not enough: `INCLUDE` can write over it within a frame.

**The mouse and `SFX`** share the interrupt (`fwon` puts `fw_irq` in front of CINV):

- Asked for after `SHOW`, they would stand in front of the driver and run at every line of the list. So `SHOW` calls `fwon` first; the driver then finds them behind it, once a frame.
- On PAL `fw_irq` leaves every sixth interrupt out (60 a second to 50). With a list there are 50 already: it must not, or the sound is a sixth slow. `TIME` counts frames then, 50 a second.

**How the driver gets in**: a tool makes RASTER.FTH from `raster.inc`: its bytes as rows of hex, and where its own addresses are, so the file puts it wherever `HERE` is. Slow to read once; then its [compiled file](#compiled-files-include-once-then-load-designed-for-after-086) is loaded. MAKE compiles again ([above](#as-built-step-5-forth-005)), so that works in a made program too. To find out first: 2 bytes of zero page for the driver's list ($FB-$FE are taken by rt.asm), whether MAKE keeps the driver when only `SHOW` is reached, and how long `INCLUDE` takes.

**LOGO: the screen dragged** (the user, 2026-12-29: "logo could be lovely with draggable screen"). Its text is a screen in front of the picture; its top edge goes up and down, by the mouse or the keys. This is what the library's `SPLIT` has to be able to do, so it is designed first.

- **A curtain, not a sliding page**: the text stays where it is and the edge moves over it: up shows more of the lines above, down more of the picture. Nothing is copied, only one line of the list changes, so it follows the mouse every frame; the newest line, at the bottom, stays in sight. (UILAB slides the whole screen, as the Amiga: it copies 1000 characters and colours, and its bottom rows go off: for LOGO the prompt.) The picture is whole behind it already: F5 shows all of it.
- **By rows**: the edge stands on a text row, 1 to 24; F1 is row 0, F5 row 25, F3 where it was last (20 at the start). The change falls between the same two lines of every row, so what is clean at row 20 is clean at all.
- **How**: a handle on the text's top row, a thin bar, that row's text kept and put back; drag it with the mouse (port 1), or C= + cursor up and down, a row a press. For programs, LOGO's word `SETSPLIT 12`.
- **The cursor** never goes above the edge (`IN-SIGHT` knows row 20: the edge's row instead). The turtle's sprite is off below it, as now; the pointer is a second sprite, its shape in both banks.
- **The three stores** ($D011, $D018, $DD00) must fall in one line's end; the driver's own are two. UILAB has it solved for the same change (`dg_spl`, a CALL timed by its line): that becomes the library's ready-made `SPLIT` effect. With the turtle's sprite on that line it takes fewer cycles, as `logo.asm` already counts.
- **Room**: LOGO's machine code has 14 bytes left of its place; its own split goes out when the driver comes in (623 bytes), so something must move: to be counted first. Without room for the driver, `logo.asm` gets the moving edge itself: a variable for its 208, 209 and 190, and no library.
- Words for it in the library: `EDGE ( row list -- )`, the split's row, from the next frame.

**In order**

1. The hook, `RASTER.FTH` with `DLIST:` to `FRAME`, the example BARS; tests of every way out, with the mouse and `SFX` on, PAL and NTSC.
2. `VALUE>`, `SPLIT` and `EDGE`: a picture over text, its edge dragged (a small example, before LOGO); a moving bar on two lists.
3. LOGO's dragged screen, on the library if it fits, else in `logo.asm`.
4. The same driver for CBASIC and the others: a first case for the shared libraries of [the design session](LANGUAGES.md#to-discuss-a-design-session). FORTH128: C128 mode's KERNAL has a raster interrupt of its own, to be looked at then.

## Decisions (the user, 2026-12-19: "yes, take forth recommendations.")

| Question | Decided |
| --- | --- |
| The name | **FORTH** (`FORTH.R64`, `FORTH128`, "RUN64 FORTH"), files `.FTH` |
| The standard: Forth-79, Forth-83 or 2012 | **a subset of 2012's CORE**: today's names; nothing else to choose, the subset grows by need |
| Threading: indirect, direct or subroutine | **subroutine** (above): fastest on the 6502, the hardware stack is the return stack, `SEE` reads `JSR`s back easily; 3 bytes a call |
| Editing: two prompts, or each word's text kept and listed for RETURN to redefine (APL's way), or txed64 | **two prompts** with comp.asm's editor (the others' editor, files as plain text); `EDIT NAME` lands on the word; txed64 through `RUN` later |
| Text files or block screens | **text** (`.FTH`); `BLOCK` in step 5 on a `.BLK` file loaded whole or in the REU |
| Case of names | folded (`dup` finds `DUP`), shown as defined |
| `/`: floored or symmetric | **symmetric** (as FORTRAN's, and cheaper), `FM/MOD` for floored |
| Data stack depth | 32 cells in the zero page; 48 if the room is there after rt.asm's bytes are counted in step 1 |
| MAKE's relocation: a bitmap kept always, or the source compiled again by MAKE with marks | **none in step 4**: each word goes back where it was, so no address changes; marks only when MAKE shakes the primitives (step 5), then by compiling again |
| A turnkey's headers | kept in step 4 (simple, `SEE` works); stripped later as an option |
| Floating point | not until step 5, then on the BASIC ROM's FAC as CALC (each routine listed) |
