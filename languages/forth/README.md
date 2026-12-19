# RUN64 FORTH 0.02

An interactive Forth for the C64, a run64 app and shell (`FORTH.R64`, on `build/languages.d81`): type `2 3 + .` at `OK`, see `5`; write a program in the editor the other languages use, `RUN`, `SAVE` it as a `.FTH` text file. The design, what is built and the steps still to come: [docs/FORTH.md](../../docs/FORTH.md). This is **step 2**.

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

- **148 words**: step 1's 102 (the stack, arithmetic, comparisons, memory, output, `: ; CONSTANT VARIABLE IMMEDIATE [ ] LITERAL ' EXECUTE ( \`, `HEX DECIMAL WORDS`); the control words `IF ELSE THEN BEGIN UNTIL AGAIN WHILE REPEAT DO ?DO LOOP +LOOP I J LEAVE UNLOOP RECURSE`; `CREATE DOES> >BODY`; `." S" ABORT" ABORT .( COUNT WORD CHAR [CHAR] ['] .R FILL TICKS`; `SEE FORGET`; `EDIT OK LIST RUN LOAD SAVE INCLUDE DIR DRIVE NEW RENUM HELP BYE`.
- **Errors**: step 1's, and `?UNBALANCED` (a control word not closed at `;`), `?BREAK` (RUN/STOP in a loop), `?NOT CREATED`, `?PROTECTED` (`FORGET` of a kernel word), `?MISSING ;`, `?NESTED INCLUDE`, `?NO NAME`, `?NOT IN THE SOURCE`; during `RUN` with the line (`IN 20`), during `INCLUDE` with the file's (`IN LIB.FTH 2`).
- **F keys**: F1 RUN, F2 DIR, F3 LIST, F4 EDIT or OK, F5 LOAD, F7 HELP, F8 SAVE.
- **Demos** (`examples/`, the disk's FORTH folder): HELLO, TABLES, PRIMES. **Benchmarks** (`../benchmarks/*.fth`): LOOP, SIEVE, MULT; `INCLUDE LOOP`.
- `\` is the £ key (PETSCII $5C).

## How it works

Subroutine threaded: a colon word is `JSR`s ending in `RTS` (a `JSR` last becomes a `JMP`, never across a branch target); literals and short primitives are copied inline. X is the data stack's pointer: 48 cells, $30-$5F the low bytes, $60-$8F the high. The 6502's stack is the return stack, `DO`'s limit and index too. A header: the link, the length and flags (IMMEDIATE, hidden, inline), the name as typed (found case folded), an inline word's length, the code. Branches, `CREATE`/`DOES>`, `SEE`, the editor and the files: [FORTH.md](../../docs/FORTH.md#as-built-step-2-forth-002).

| C64 | |
| --- | --- |
| the runtime (../rt.asm's start, end, NMI, print, files) | $0801-$0FC8 |
| the kernel: the interpreter, the compiler, 148 words, comp.asm's editor and shell pieces; its variables from $41A8 (not in the file) | $0FC8-$4307 |
| the dictionary, up from `HERE` | $4307-$9800 (21753 bytes free) |
| the source (the editor's lines) | $9800-$BF00 (9983 bytes) |
| INCLUDE's buffer | $BF00-$BFEF |
| the line typed (TIB) | $0200 (88 characters) |
| zero page | $02-$2E FORTH's and the editor's, $30-$8F the data stack ($02-$8F kept and given back) |

## Files

| File | What |
| --- | --- |
| `forth.asm` | the kernel; `;@ NAME FLAGS` before each word's code (I immediate, L inline) |
| `fthbuild.py` | the build: `python3 fthbuild.py` makes `forth.r64` (FORTH.R64, 59 blocks) from forth.asm and the pieces of rt.asm and comp.asm it cuts out (read, not changed) |
| `tests.py`, `tests_run64.py` | 266 tests (the words, the control words, `DOES>`, `SEE`'s output, the errors; the editor, `RUN`, `LOAD SAVE INCLUDE` on the simulated disk, the arguments) and the run64 conventions, on `../sim.py` |
| `examples/*.fth` | the demos (`../make_disks.py` puts them in `../disk/forth/`, CR line ends) |
