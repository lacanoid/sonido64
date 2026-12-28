# RUN64 SNOBOL 0.01

A SNOBOL4 subset for the C64, a run64 app and shell (`SNOBOL.R64`): text and patterns. The editor of the other languages; `.SNO` text files. How to use it: [manual.md](manual.md). The design, what is built and what comes next: [docs/SNOBOL.md](../../docs/SNOBOL.md).

| File | |
| --- | --- |
| `snobol.asm` | the compiler of statements, the functions, the matcher, the collector, files |
| `sbuild.py` | builds `snobol.r64` and `build.lbl` with `../rt.asm` and `../comp.asm`'s editor (both read, not changed); the lists of codes, functions, keywords and commands; HELP; the assembler's short forms (`@NAME`, `.err`, `.movw` ...); `python3 sbuild.py FILE` keeps the joined source |
| `stest.py`, `tests.py`, `extest.py`, `tests_run64.py` | the simulator's harness; the tests, by part (`python3 tests.py patterns heap`; run them side by side, all of them take minutes); what the examples must print; what is given back at EXIT |
| `examples/` | HELLO, WORDS, ROT13, PALIN, DATES, NUMBERED, HANOI (recursion), CALC (sums with brackets: `BAL`, `ARBNO`, a function), CIPHER (a secret alphabet from a word), DIRLIST (the directory, blocks by type), MAIL (addresses in a text, by a `REGEX`), CHAT (it turns what you say round and asks), CAVE (a small adventure) |

## How it works

- **RUN** compiles each statement into postfix code behind the source: `O_ST`, its line, where a failure goes on; then the values, what is done with them, the goto. A code's number is a place in `optab`; a function's code is `f_NAME`. A variable that turns out to be a target (`X =`, `.X`) has its load's code made one higher: its name instead of its value.
- **The prompt's line** is compiled the same way into `IMMBUF`. The variables stay after a run, an error and RUN/STOP + RESTORE; a changed source, `LOAD` and `RUN` clear them (`STALE`).
- **Values**: 4 bytes on the evaluation stack (`S0`-`S3`), in variables, in arrays: a type, then a number or an address.
- **The matcher** has no recursion: `KK` is the chain of what comes after the node tried, `CHP` the chain of choices left, both on one stack of 256. A failure goes back to the last choice and drops all above it. `.` is put on a list and done after the match. A set (`SPAN`, `ANY` ...) is 256 bits.
- **`ARB`, `BAL`, `SUCCEED`** leave themselves as a choice, one step further on. **`ARBNO(P)`** is a ring of two nodes: no text, or P and then the ring again; a P that took nothing is refused, so it ends.
- **`*X`** of a variable is a node with its name. Any other `*` expression is code (`O_EXPR` ... `O_EVX`), run in the middle of a match: the match's state (`BLK`, 24 bytes of the zero page) and the evaluation stack go into a frame, a match inside it uses the matcher's stack from `MBAS` on. `LEN(*N)` is compiled as `*LEN(N)`. At the prompt the code is copied up to the variables, since the line will be gone.
- **`REGEX`**: `common/regex.inc`, turned into `../asm6502.py`'s language by `sbuild.py` (`regex()`) at each build, so there is no second copy; `tests.py engine` assembles the original with ca65 and compares the bytes. Built with its `RX_ONCE` (at the cursor only). Its 40 or so single bytes lie over zero page the matcher does not need meanwhile (`RX_OVER`). A node has its program in the heap; the last used one stays in `rx_prog`.
- **The directory** is read as `LOAD"$"` gives it, through the file API, and turned into lines (`dirline`).
- **The tests' start**: junk in all free memory and the free zero page, the clock at an odd value (`stest.py`, `junk`; another `SEED` for others), as on a real C64.
- **Functions**: a call puts where it came from, the evaluation stack and the old values of its names into a frame, an object in the heap (28 bytes for one argument and nothing waiting); `RETURN` puts them back. The 6502's stack is not used, so memory alone bounds the depth. A call is compiled before `DEFINE` has run: an unknown function is told when it is called.
- **The collector** (`gc`) runs when `alloc` finds no room. Every object has a header: 2 bytes for the collector, 2 for the length, whose top bit says that it holds values. Mark, compute the new places, change the addresses, slide. An address of an element (`.A<3>`) is found by walking the heap. After `alloc` every address must be read again from the stack. During a match the matcher's stack, the `.` list and the frames are looked at too. A full heap of 14 KB with 300 table entries: 1.0-1.5 s (counted in the simulator).
- **Tables**: 32 chains, and the entries linked in the order they came, for `CONVERT`.
- **Speed** (counted in the simulator, PAL): a short statement about 2 ms, a call with its `RETURN` in FIB 5.5 ms, `ARB` or `ARBNO` 1 ms a character; `../benchmarks/text.sno` 2.4 s.
- **Files**: 4, a 254-byte buffer each in the heap; a command channel of their own per drive (files 16-19), open as long as they are.

| Memory | |
| --- | --- |
| the runtime and the editor | $0801-$293B |
| SNOBOL | $293B-$6D56 (regex 2.0 KB) |
| variables, the two stacks | to $7C91 |
| the source, its code, the heap, up; the variables, down | $7C91-$BF00, 17,006 bytes |
| LOAD's buffer | $B000-$BEFF (the variables go) |
