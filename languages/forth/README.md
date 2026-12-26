# RUN64 FORTH 0.07

An interactive Forth for the C64, a run64 app and shell (`FORTH.R64`, on `build/languages.d81`; C128 mode `FORTH128`, on `build/c128.d81` and the languages disk's C128 folder): type `2 3 + .` at `OK`, see `5`; write a program in the editor the other languages use, `RUN`, `SAVE` it as a `.FTH` text file. The design, what is built and the steps still to come: [docs/FORTH.md](../../docs/FORTH.md). This is **step 4** and part of step 5.

```
8> FORTH                    the OK prompt
: SQUARE DUP * ;            a word defined
7 SQUARE .                  49 OK
EDIT                        the editor's prompt
10 : CUBE DUP SQUARE * ;    a line stored (the number alone deletes it)
20 3 CUBE .
RUN                         27 OK
SAVE "CUBE"                 CUBE.FTH; SAVE again writes it back
BYE                         back to the shell (EXIT, QUIT too)
```

`FORTH NAME /R` loads `NAME.FTH` and runs it (Bench's RETURN on a `.FTH`), `FORTH NAME` only loads it (Bench's OPEN).

```
INCLUDE HELLO               HELLO defined (and run)
MAKE "HELLO"                HELLO, a program: what HELLO reaches (2082 bytes)
SAVE-SYSTEM SQS             all of it; LOAD"SQS",8 and RUN: OK, the words there
TURNKEY "TK" MAIN           the same, MAIN run, then back
```

## What is built

- **211 words**: 0.06's `FIND REFILL` (a program's own interpreter loop: CAVE's). Step 5's `AT-XY? COLOR? INK?` (read back). Step 4's `SAVE-SYSTEM NAME`, `TURNKEY NAME WORD`, `MAKE NAME WORD` (the name in quotes or not; left out, the source's name without `.FTH`; WORD left out, the newest word). Step 3's 55: `MOVE ACCEPT VALUE TO POSTPONE`; the screen `CLS PAGE AT-XY COLOR INK REVERS PLOT TEXT SCREEN@`; keys `KEY? GETKEY? JOY MOUSE K-F1`...`K-F8`; sound `NOTE SOUND QUIET VOLUME VOICE WAVE SFX SFX-TABLE`; `MS TIME&DATE TURBO TURBO? DOS" DS FREE RANDOM SYS`; the FILE words `R/O W/O R/W BIN OPEN-FILE CREATE-FILE CLOSE-FILE READ-FILE READ-LINE WRITE-FILE WRITE-LINE DELETE-FILE`; `RUN "NAME"`; `INCLUDE` 3 deep. Step 2's 148: step 1's 102 (the stack, arithmetic, comparisons, memory, output, `: ; CONSTANT VARIABLE IMMEDIATE [ ] LITERAL ' EXECUTE ( \`, `HEX DECIMAL WORDS`); the control words `IF ELSE THEN BEGIN UNTIL AGAIN WHILE REPEAT DO ?DO LOOP +LOOP I J LEAVE UNLOOP RECURSE`; `CREATE DOES> >BODY`; `." S" ABORT" ABORT .( COUNT WORD CHAR [CHAR] ['] .R FILL TICKS`; `SEE FORGET`; `EDIT OK LIST RUN LOAD SAVE INCLUDE DIR DRIVE NEW RENUM HELP BYE`.
- **Errors**: step 1's, and `?UNBALANCED` (a control word not closed at `;`), `?BREAK` (RUN/STOP in a loop), `?NOT CREATED`, `?PROTECTED` (`FORGET` of a kernel word), `?MISSING ;`, `?INCLUDES TOO DEEP`, `?NOT A VALUE`, `?WORDS LOST` (after `RUN "NAME"`), `?NO NAME`, `?NOT IN THE SOURCE`, `?NEEDS THE INTERPRETER: SEE IN Y` (MAKE: a word of the interpreter's, or `$xxxx`, called from a kept word), `?NOT SAVED`; during `RUN` with the line (`IN 20`), during `INCLUDE` with the file's (`IN LIB.FTH 2`).
- **F keys**: F1 RUN, F2 DIR, F3 LIST, F4 EDIT or OK, F5 LOAD, F6 MAKE, F7 HELP, F8 SAVE.
- **Demos** (`examples/`, the disk's FORTH folder): HELLO, TABLES, PRIMES; FIZZBUZZ, BASES, BOX, DICE; HANOI, LIFE, JUKEBOX (the SID, then KLING's effects from `GAME.SN64`), RPN, MANDEL, SORT; SKETCH (a PETSCII paint program: the mouse, a joystick or the keys), NOTES (a `.TXT` written and read back); **CAVE** (a text adventure in three more files, C64 only: [FORTH.md](../../docs/FORTH.md#cave)). **Benchmarks** (`../benchmarks/*.fth`): LOOP, SIEVE, MULT, FILL; `INCLUDE FILL`.
- `\` is the £ key (PETSCII $5C).

## How it works

Subroutine threaded: a colon word is `JSR`s ending in `RTS` (a `JSR` last becomes a `JMP`, never across a branch target); literals and short primitives are copied inline. X is the data stack's pointer: 48 cells, $30-$5F the low bytes, $60-$8F the high. The 6502's stack is the return stack, `DO`'s limit and index too. A header: the link, the length and flags (IMMEDIATE, hidden, inline), the name as typed (found case folded), an inline word's length, the code. Branches, `CREATE`/`DOES>`, `SEE`, the editor and the files: [FORTH.md](../../docs/FORTH.md#as-built-step-2-forth-002); the source moving, the FILE words, the IRQ: [step 3](../../docs/FORTH.md#as-built-step-3-forth-003).

| C64 | |
| --- | --- |
| mkgo's part (`;@FIX`), first: a made program's loader | $0801-$0974 |
| the runtime, what a program MAKE made may keep: ../rt.asm's (start, end, NMI, print, files, the clock, `SYS`, the joystick, the mouse), every primitive and word a program can call, comp.asm's file helpers, up to `rtend` | $0974-$2D6C |
| the rest of the kernel: the interpreter, the compiler, the editor, `SEE`, the defining and file-level words, MAKE itself and its table of the runtime's groups; its variables from $6E9C, not in the file | $2D6C-$7207 |
| the dictionary, up from `HERE`, and the source (the editor's lines) above it: the source moves to give either the room | $7207-$BF00 (19704 bytes free) |
| free | $BF00-$BFEF |
| the line typed (TIB) | $0200 (88 characters) |
| zero page | $02-$2E FORTH's and the editor's, $30-$8F the data stack ($02-$8F kept and given back) |

FORTH128: the same at $1C01 (line 9, the guard), the runtime $1C01-$4303, the kernel to $8886, **13945 bytes free** to $BF00; `boot` and `warm0` right after the head, below $4000 (BASIC 7's ROM is there until `sys_init`). 40 or 80 columns, the screen it starts on (`PLOT TEXT SCREEN@ INK` through rt.asm's `scr_st col_st ink_set`, `WORDS` 80 wide). `SFX` is quiet (no xdos64); `COLOR` sets the VDC's background on 80 columns. The source stays in bank 0 (bank 1, as COBOL128's: later).

**A made program** ([FORTH.md](../../docs/FORTH.md#as-built-step-5-forth-005)): the head and mkgo's part, the runtime's groups the program needs (fthbuild.py's table: 602 groups and what each needs), the code of each word kept (no headers), then a table (each piece's address and length). `mkgo` puts each piece back where it was (no relocation: the last first, each from its end), then runs the word. Ends as INFO when it only printed, through `sys_quit` when it used the screen, the SID or the mouse.

## Files

| File | What |
| --- | --- |
| `forth.asm` | the kernel; `;@ NAME FLAGS` before each word's code (I immediate, L inline) |
| `fthbuild.py` | the build: `python3 fthbuild.py` makes `forth.r64` (FORTH.R64, 104 blocks) and `build.lbl` (VICE's labels), `python3 fthbuild.py c128` `forth128.prg` (106 blocks) and `build128.lbl`, from forth.asm and the pieces of rt.asm and comp.asm it cuts out (read, not changed), and MAKE's table of the runtime's groups; `;@IA` and `;@RT` mark forth.asm's parts, the RT ones first; it checks the runtime never names the rest |
| `tests.py`, `tests_run64.py` | 362 tests (CAVE played from start to ending, and as a turnkey; MAKE's programs run with all not kept a BRK: shaken, `VARIABLE VALUE DOES> CREATE` data, strings, `RECURSE`, errors, the refusals; `SAVE-SYSTEM` reloaded, `TURNKEY`; the words, the control words, `DOES>`, `SEE`'s output, the errors; the editor, `RUN`, `LOAD SAVE INCLUDE`, nested `INCLUDE`, the FILE words on the simulated disk, the arguments, the source moving; the SID's and the screen's bytes; 9 demos) and the run64 conventions (made, saved and turnkey files' heads, the zero page and NMI given back), on `../sim.py` |
| `examples/*.fth` | the demos (`../make_disks.py` puts them in `../disk/forth/`, CAVE's in `../disk/forth64/`, CR line ends) |
