# RUN64 FORTH 0.09

An interactive Forth for the C64, a run64 app and shell (`FORTH.R64`, on `build/lang2.d81`; C128 mode `FORTH128`, on `build/c128.d81` and the languages disk's C128 folder): type `2 3 + .` at `OK`, see `5`; write a program in the editor the other languages use, `RUN`, `SAVE` it as a `.FTH` text file. The design, what is built and the steps still to come: [docs/languages/FORTH.md](../../docs/languages/FORTH.md). This is **step 4** and part of step 5.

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
MAKE "HELLO"                HELLO, a program: what HELLO reaches (about 2 KB)
SAVE-SYSTEM SQS             all of it; LOAD"SQS",8 and RUN: OK, the words there
TURNKEY "TK" MAIN           the same, MAIN run, then back
```

## What is built

- **212 words**: 0.08's `VLIST` (`WORDS`). 0.06's `FIND REFILL` (a program's own interpreter loop: CAVE's). Step 5's `AT-XY? COLOR? INK?` (read back). Step 4's `SAVE-SYSTEM NAME`, `TURNKEY NAME WORD`, `MAKE NAME WORD` (the name in quotes or not; left out, the source's name without `.FTH`; WORD left out, the newest word). Step 3's 55: `MOVE ACCEPT VALUE TO POSTPONE`; the screen `CLS PAGE AT-XY COLOR INK REVERS PLOT TEXT SCREEN@`; keys `KEY? GETKEY? JOY MOUSE K-F1`...`K-F8`; sound `NOTE SOUND QUIET VOLUME VOICE WAVE SFX SFX-TABLE`; `MS TIME&DATE TURBO TURBO? DOS" DS FREE RANDOM SYS`; the FILE words `R/O W/O R/W BIN OPEN-FILE CREATE-FILE CLOSE-FILE READ-FILE READ-LINE WRITE-FILE WRITE-LINE DELETE-FILE`; `RUN "NAME"`; `INCLUDE` 3 deep. Step 2's 148: step 1's 102 (the stack, arithmetic, comparisons, memory, output, `: ; CONSTANT VARIABLE IMMEDIATE [ ] LITERAL ' EXECUTE ( \`, `HEX DECIMAL WORDS`); the control words `IF ELSE THEN BEGIN UNTIL AGAIN WHILE REPEAT DO ?DO LOOP +LOOP I J LEAVE UNLOOP RECURSE`; `CREATE DOES> >BODY`; `." S" ABORT" ABORT .( COUNT WORD CHAR [CHAR] ['] .R FILL TICKS`; `SEE FORGET`; `EDIT OK LIST RUN LOAD SAVE INCLUDE DIR DRIVE NEW RENUM HELP BYE`.
- **Errors**: step 1's, and `?UNBALANCED` (a control word not closed at `;`), `?BREAK` (RUN/STOP in a loop), `?NOT CREATED`, `?PROTECTED` (`FORGET` of a kernel word), `?MISSING ;`, `?INCLUDES TOO DEEP`, `?NOT A VALUE`, `?WORDS LOST` (after `RUN "NAME"`), `?NO NAME`, `?NOT IN THE SOURCE`, `?NEEDS THE INTERPRETER: SEE IN Y` (MAKE: a word of the interpreter's, or `$xxxx`, called from a kept word), `?NOT SAVED`; during `RUN` with the line (`IN 20`), during `INCLUDE` with the file's (`IN LIB.FTH 2`).
- **F keys**: F1 RUN, F2 DIR, F3 LIST, F4 EDIT or OK, F5 LOAD, F6 MAKE, F7 HELP, F8 SAVE.
- **Demos** (`examples/`, the disk's FORTH folder): HELLO, TABLES, PRIMES; FIZZBUZZ, BASES, BOX, DICE; HANOI, LIFE, JUKEBOX (the SID, then KLING's effects from `GAME.SN64`), RPN, MANDEL, SORT; SKETCH (a PETSCII paint program: the mouse, a joystick or the keys), NOTES (a `.TXT` written and read back); **CAVE** (a text adventure in three more files, C64 only: [FORTH.md](../../docs/languages/FORTH.md#cave)); **LANDER** (a moon lander: a sprite, a random landscape, fixed point, the SID, a joystick or the keys, C64 only: [FORTH.md](../../docs/languages/FORTH.md#lander)); **LOGO** (a turtle language with its own prompt, C64 only: [below](#logo)). **Benchmarks** (`../benchmarks/*.fth`): LOOP, SIEVE, MULT, FILL, ORDER, TEXT; `INCLUDE FILL`.
- `\` is the £ key (PETSCII $5C).

## LOGO

`LOGO.R64` starts it. It behaves like Commodore's C64 Logo: a turtle draws on the picture, you type after the `?` below it.

```
FD 50                       forward 50 steps
RT 90                       turn right 90 degrees
REPEAT 4 [FD 50 RT 90]      a square
TO SQUARE :SIZE             the editor opens: type the lines
REPEAT 4 [FD :SIZE RT 90]
                            RUN/STOP: SQUARE DEFINED
SQUARE 30                   use it
REPEAT 12 [SQUARE 40 RT 30]
LOAD "DEMOS                 ready drawings; DEMO shows them all
```

| | |
| --- | --- |
| The turtle | `FD BK LT RT` (`FORWARD BACK LEFT RIGHT`), `PU PD` (`PENUP PENDOWN`), `HOME`, `HT ST` (`HIDETURTLE SHOWTURTLE`), `SETXY x y`, `SETX SETY`, `SETH` (`SETHEADING`), `XCOR YCOR HEADING` |
| The picture | `DRAW` clears it, turtle home; `CS` (`CLEARSCREEN`) leaves the turtle where it is; `ND` (`NODRAW`) back to text; `PC` (`PENCOLOR`) 0-15, -1 rubs out; `BG` (`BACKGROUND`) 0-15 |
| Words of your own | `TO NAME :X ...`, `STOP`, `OUTPUT` (`OP`); `EDIT "NAME` (`ED`; several: `ED [A B]`; alone: the last text), `PO "NAME` (`PRINTOUT`) shows one, `POTS` their titles, `ERASE "NAME` (`ER`) |
| Values | `MAKE "X 10`, `:X` or `THING "X`; `+ - * / ( )`, `QUOTIENT REMAINDER`, `RANDOM 6` (0 to 5), `CHAR`, `ASCII`; whole numbers, -32767 to 32767 |
| Doing | `REPEAT`; `IF :X < 5 THEN ... ELSE ...`; `TEST`, then `IFTRUE` (`IFT`), `IFFALSE` (`IFF`); `= < >`, `ALLOF` (`AND`), `ANYOF` (`OR`), `NOT`; `WAIT` (sixtieths of a second) |
| In and out | `PRINT` (`PR`), `PRINT1` (no new line), `(PRINT "A 5 "B)`, `RC` (`READCHARACTER`) a key, `RC?` is there one, `JOYSTICK 2`, `JOYBUTTON 2` |
| Files | `SAVE "FILE`, `READ "FILE` (`LOAD`): `.LGO`, text |
| The screen | F1 (`TS`) all text, F3 (`SS`) both, F5 (`FS`) all picture; `CT` clears the text |
| The rest | `HELP`, `BYE`; RUN/STOP or CTRL-G stops, CTRL-W waits; CRSR up brings the last line back; `;` starts a remark |

**The editor**: RUN/STOP (CTRL-C) leaves it and defines what is in it, CTRL-G leaves without. The cursor keys, HOME, CLR and DEL as always; CTRL-A and CTRL-L to a line's beginning and end, CTRL-B and CTRL-F a page back and on, CTRL-O a new line here, CTRL-D rubs out the character here, CTRL-K the rest of the line.

Not there, for want of room: decimals, words and lists as values, `LOCAL`, `TOWARDS`, sprites, music. 0 0 is the middle, the picture 320 by 152 when split. Over an edge the turtle comes in on the other side. How it is made: [FORTH.md](../../docs/languages/FORTH.md#logo).

## How it works

Subroutine threaded: a colon word is `JSR`s ending in `RTS` (a `JSR` last becomes a `JMP`, never across a branch target); literals and short primitives are copied inline. X is the data stack's pointer: 48 cells, $30-$5F the low bytes, $60-$8F the high. The 6502's stack is the return stack, `DO`'s limit and index too. A header: the link, the length and flags (IMMEDIATE, hidden, inline), the name as typed (found case folded), an inline word's length, the code. Branches, `CREATE`/`DOES>`, `SEE`, the editor and the files: [FORTH.md](../../docs/languages/FORTH.md#as-built-step-2-forth-002); the source moving, the FILE words, the IRQ: [step 3](../../docs/languages/FORTH.md#as-built-step-3-forth-003).

| C64 | |
| --- | --- |
| mkgo's part (`;@FIX`), first: a made program's loader | $0801-$0976 |
| the runtime, what a program MAKE made may keep: ../rt.asm's (start, end, NMI, print, files, the clock, `SYS`, the joystick, the mouse), every primitive and word a program can call, editor.asm's file helpers, up to `rtend` | $0976-$2D92 |
| the rest of the kernel: the interpreter, the compiler, the editor, `SEE`, the defining and file-level words, MAKE itself and its table of the runtime's groups; its variables from $C000 (0.08), not in the file | $2D92-$6F69 |
| the dictionary, up from `HERE`, and the source (the editor's lines) above it: the source moves to give either the room | $70B2-$BF00 (20045 bytes free) |
| free | $BF00-$BFEF |
| the line typed (TIB) | $0200 (88 characters) |
| zero page | $02-$2E FORTH's and the editor's, $30-$8F the data stack ($02-$8F kept and given back) |

FORTH128: the same at $1C01 (line 9, the guard), the runtime $1C01-$4329, the kernel to $8C28, **13015 bytes free** to $BF00; `boot` and `warm0` right after the head, below $4000 (BASIC 7's ROM is there until `sys_init`). 40 or 80 columns, the screen it starts on (`PLOT TEXT SCREEN@ INK` through rt.asm's `scr_st col_st ink_set`, `WORDS` 80 wide). `SFX` is quiet (no xdos64); `COLOR` sets the VDC's background on 80 columns. The source stays in bank 0 (bank 1, as COBOL128's: later).

**A made program** ([FORTH.md](../../docs/languages/FORTH.md#as-built-step-5-forth-005)): the head and mkgo's part, the runtime's groups the program needs (fthbuild.py's table: 602 groups and what each needs), the code of each word kept (no headers), then a table (each piece's address and length). `mkgo` puts each piece back where it was (no relocation: the last first, each from its end), then runs the word. Ends as INFO when it only printed, through `sys_quit` when it used the screen, the SID or the mouse.

## Files

| File | What |
| --- | --- |
| `forth.asm` | the kernel; `;@ NAME FLAGS` before each word's code (I immediate, L inline) |
| `fthbuild.py` | the build: `python3 fthbuild.py` makes `forth.r64` (FORTH.R64, 107 blocks) and `build.lbl` (VICE's labels), `python3 fthbuild.py c128` `forth128.prg` (109 blocks) and `build128.lbl`, from forth.asm and the pieces of rt.asm and editor.asm it cuts out (read, not changed), and MAKE's table of the runtime's groups; `;@IA` and `;@RT` mark forth.asm's parts, the RT ones first; it checks the runtime never names the rest |
| `tests.py`, `tests_run64.py` | 362 tests (CAVE played from start to ending, and as a turnkey; MAKE's programs run with all not kept a BRK: shaken, `VARIABLE VALUE DOES> CREATE` data, strings, `RECURSE`, errors, the refusals; `SAVE-SYSTEM` reloaded, `TURNKEY`; the words, the control words, `DOES>`, `SEE`'s output, the errors; the editor, `RUN`, `LOAD SAVE INCLUDE`, nested `INCLUDE`, the FILE words on the simulated disk, the arguments, the source moving; the SID's and the screen's bytes; 9 demos) and the run64 conventions (made, saved and turnkey files' heads, the zero page and NMI given back), on `../sim.py` |
| `examples/*.fth` | the demos (`../make_disks.py` puts them in `../disk/forth/`, CAVE's, LANDER and LOGO in `../disk/forth64/`, CR line ends) |
| `mkdemo.py` | `mkdemo.py NAME WORD`: an example compiled in the simulator and made a program, `../disk/forth64/name.prg` (LANDER, LOGO); LOGO's machine code (`examples/logo.asm`) is put in here |
