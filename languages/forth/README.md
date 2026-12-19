# RUN64 FORTH 0.01

An interactive Forth for the C64, a run64 app and shell (`FORTH.R64`, on `build/languages.d81`): type `2 3 + .` at `OK`, see `5`. The design and the steps still to come: [docs/FORTH.md](../../docs/FORTH.md). This is **step 1, the kernel**.

```
8> FORTH                    the OK prompt
: SQUARE DUP * ;            a word defined
7 SQUARE .                  49 OK
BYE                         back to the shell (EXIT, QUIT too)
```

## What is built

- **102 words**: the stack (`DUP DROP SWAP OVER NIP ROT -ROT TUCK ?DUP 2DUP 2DROP 2SWAP 2OVER PICK DEPTH >R R> R@`), arithmetic (`+ - * / MOD /MOD */ */MOD NEGATE ABS MIN MAX 1+ 1- 2* 2/ AND OR XOR INVERT LSHIFT RSHIFT UM* M* UM/MOD SM/REM FM/MOD S>D`), comparisons (`= <> < > U< U> 0= 0<> 0< 0> TRUE FALSE`), memory (`@ ! C@ C! +! HERE ALLOT , C, CELLS CELL+ CHARS CHAR+ BASE STATE BL`), output (`. U. .S EMIT CR SPACE SPACES TYPE KEY`), the compiler (`: ; CONSTANT VARIABLE IMMEDIATE [ ] LITERAL ' EXECUTE ( \ EXIT QUIT`), `HEX DECIMAL WORDS HELP BYE`. `/` and `MOD` symmetric, `FM/MOD` floored.
- **Numbers** in `BASE`, with 2012's `$FF #10 %101`, `-` and `'A'`.
- **Errors** as the other languages': `?UNDEFINED WORD FOO`, `?STACK EMPTY`, `?STACK FULL`, `?COMPILE ONLY` (`;` without `:`, `>R` at the prompt), `?DIVISION BY ZERO`, `?OUT OF MEMORY`, `?NAME MISSING`; both stacks emptied, a word half made dropped, `OK`.
- **RUN/STOP + RESTORE** while a line runs: `OK`, the words kept; at `OK` it is `BYE`. `SYS` again (`warm`) keeps the words too.
- `\` is the £ key (PETSCII $5C).

## How it works

Subroutine threaded: a colon word is `JSR`s ending in `RTS` (a `JSR` last becomes a `JMP`); literals and short primitives (`DUP + @ 1+ CONSTANT`s, `VARIABLE`s, ...) are copied inline. X is the data stack's pointer: 48 cells in the zero page, $30-$5F the low bytes, $60-$8F the high. The 6502's stack is the return stack (`>R` is `PHA`s laid down inline). A header: the link, the length and flags (IMMEDIATE, hidden, inline), the name as typed (found case folded), an inline word's length, the code.

| C64 | |
| --- | --- |
| the runtime (../rt.asm's start, end, NMI, print), the shell's pieces of ../comp.asm | $0801-$0C8F |
| the kernel: the interpreter, the compiler, the 102 words | $0C8F-$1F74 (4837 bytes) |
| the dictionary, up from `HERE` | $1F74-$BF00 (40844 bytes free) |
| the line typed (TIB) | $0200 (88 characters) |
| zero page | $02-$21 FORTH's, $30-$8F the data stack ($02-$8F kept and given back) |

## Files

| File | What |
| --- | --- |
| `forth.asm` | the kernel; `;@ NAME FLAGS` before each word's code (I immediate, L inline) |
| `fthbuild.py` | the build: `python3 fthbuild.py` makes `forth.r64` (FORTH.R64, 24 blocks); rt.asm and comp.asm read, not changed |
| `tests.py`, `tests_run64.py` | 172 tests of the words (stack effects, negatives, `/ MOD */`, comparisons, `BASE`, definitions, errors) and the run64 conventions, on `../sim.py` |
