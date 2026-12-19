# RUN64 FORTH 0.03

An interactive Forth for the C64, a run64 app and shell (`FORTH.R64`, on `build/languages.d81`): type `2 3 + .` at `OK`, see `5`; write a program in the editor the other languages use, `RUN`, `SAVE` it as a `.FTH` text file. The design, what is built and the steps still to come: [docs/FORTH.md](../../docs/FORTH.md). This is **step 3**.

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

## What is built

- **203 words**: step 3's 55: `MOVE ACCEPT VALUE TO POSTPONE`; the screen `CLS PAGE AT-XY COLOR INK REVERS PLOT TEXT SCREEN@`; keys `KEY? GETKEY? JOY MOUSE K-F1`...`K-F8`; sound `NOTE SOUND QUIET VOLUME VOICE WAVE SFX SFX-TABLE`; `MS TIME&DATE TURBO TURBO? DOS" DS FREE RANDOM SYS`; the FILE words `R/O W/O R/W BIN OPEN-FILE CREATE-FILE CLOSE-FILE READ-FILE READ-LINE WRITE-FILE WRITE-LINE DELETE-FILE`; `RUN "NAME"`; `INCLUDE` 3 deep. Step 2's 148: step 1's 102 (the stack, arithmetic, comparisons, memory, output, `: ; CONSTANT VARIABLE IMMEDIATE [ ] LITERAL ' EXECUTE ( \`, `HEX DECIMAL WORDS`); the control words `IF ELSE THEN BEGIN UNTIL AGAIN WHILE REPEAT DO ?DO LOOP +LOOP I J LEAVE UNLOOP RECURSE`; `CREATE DOES> >BODY`; `." S" ABORT" ABORT .( COUNT WORD CHAR [CHAR] ['] .R FILL TICKS`; `SEE FORGET`; `EDIT OK LIST RUN LOAD SAVE INCLUDE DIR DRIVE NEW RENUM HELP BYE`.
- **Errors**: step 1's, and `?UNBALANCED` (a control word not closed at `;`), `?BREAK` (RUN/STOP in a loop), `?NOT CREATED`, `?PROTECTED` (`FORGET` of a kernel word), `?MISSING ;`, `?INCLUDES TOO DEEP`, `?NOT A VALUE`, `?WORDS LOST` (after `RUN "NAME"`), `?NO NAME`, `?NOT IN THE SOURCE`; during `RUN` with the line (`IN 20`), during `INCLUDE` with the file's (`IN LIB.FTH 2`).
- **F keys**: F1 RUN, F2 DIR, F3 LIST, F4 EDIT or OK, F5 LOAD, F7 HELP, F8 SAVE.
- **Demos** (`examples/`, the disk's FORTH folder): HELLO, TABLES, PRIMES; FIZZBUZZ, BASES, BOX, DICE; HANOI, LIFE, JUKEBOX (the SID, then KLING's effects from `GAME.SN64`), RPN, MANDEL, SORT; SKETCH (the mouse), NOTES (a `.TXT` written and read back). **Benchmarks** (`../benchmarks/*.fth`): LOOP, SIEVE, MULT, FILL; `INCLUDE FILL`.
- `\` is the £ key (PETSCII $5C).

## How it works

Subroutine threaded: a colon word is `JSR`s ending in `RTS` (a `JSR` last becomes a `JMP`, never across a branch target); literals and short primitives are copied inline. X is the data stack's pointer: 48 cells, $30-$5F the low bytes, $60-$8F the high. The 6502's stack is the return stack, `DO`'s limit and index too. A header: the link, the length and flags (IMMEDIATE, hidden, inline), the name as typed (found case folded), an inline word's length, the code. Branches, `CREATE`/`DOES>`, `SEE`, the editor and the files: [FORTH.md](../../docs/FORTH.md#as-built-step-2-forth-002); the source moving, the FILE words, the IRQ: [step 3](../../docs/FORTH.md#as-built-step-3-forth-003).

| C64 | |
| --- | --- |
| the runtime (../rt.asm's start, end, NMI, print, files, the clock, `SYS`, the joystick and the mouse) | $0801-$1196 |
| the kernel: the interpreter, the compiler, 203 words, comp.asm's editor and shell pieces; its variables (FCBs, INCLUDE's saved lines) from $56A2, not in the file | $1196-$59E7 |
| the dictionary, up from `HERE`, and the source (the editor's lines) above it: the source moves to give either the room | $59E7-$BF00 (25880 bytes free) |
| free | $BF00-$BFEF |
| the line typed (TIB) | $0200 (88 characters) |
| zero page | $02-$2E FORTH's and the editor's, $30-$8F the data stack ($02-$8F kept and given back) |

## Files

| File | What |
| --- | --- |
| `forth.asm` | the kernel; `;@ NAME FLAGS` before each word's code (I immediate, L inline) |
| `fthbuild.py` | the build: `python3 fthbuild.py` makes `forth.r64` (FORTH.R64, 80 blocks) and `build.lbl` (VICE's labels) from forth.asm and the pieces of rt.asm and comp.asm it cuts out (read, not changed) |
| `tests.py`, `tests_run64.py` | 329 tests (the words, the control words, `DOES>`, `SEE`'s output, the errors; the editor, `RUN`, `LOAD SAVE INCLUDE`, nested `INCLUDE`, the FILE words on the simulated disk, the arguments, the source moving; the SID's and the screen's bytes; 9 demos) and the run64 conventions, on `../sim.py` |
| `examples/*.fth` | the demos (`../make_disks.py` puts them in `../disk/forth/`, CR line ends) |
