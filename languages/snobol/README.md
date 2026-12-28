# RUN64 SNOBOL 0.01

A SNOBOL4 subset for the C64, a run64 app and shell (`SNOBOL.R64`): text and patterns. The editor of the other languages; `.SNO` text files. How to use it: [manual.md](manual.md). The design, what is built and what comes next: [docs/SNOBOL.md](../../docs/SNOBOL.md).

| File | |
| --- | --- |
| `snobol.asm` | the compiler of statements, the functions, the matcher, the collector, files |
| `sbuild.py` | builds `snobol.r64` and `build.lbl` with `../rt.asm` and `../comp.asm`'s editor (both read, not changed); the lists of codes, functions, keywords and commands; HELP; the assembler's short forms (`@NAME`, `.err`, `.movw` ...); `python3 sbuild.py FILE` keeps the joined source |
| `stest.py`, `tests.py`, `extest.py`, `tests_run64.py` | the simulator's harness; the tests, by part (`python3 tests.py patterns heap`; run them side by side, all of them take minutes); what the examples must print; what is given back at EXIT |
| `examples/` | HELLO, WORDS, ROT13, PALIN, DATES, NUMBERED |

## How it works

- **RUN** compiles each statement into postfix code behind the source: `O_ST`, its line, where a failure goes on; then the values, what is done with them, the goto. A code's number is a place in `optab`; a function's code is `f_NAME`. A variable that turns out to be a target (`X =`, `.X`) has its load's code made one higher: its name instead of its value.
- **The prompt's line** is compiled the same way into `IMMBUF`. The variables stay after a run, an error and RUN/STOP + RESTORE; a changed source, `LOAD` and `RUN` clear them (`STALE`).
- **Values**: 4 bytes on the evaluation stack (`S0`-`S3`), in variables, in arrays: a type, then a number or an address.
- **The matcher** has no recursion: `KK` is the chain of what comes after the node tried, `CHP` the chain of choices left, both on one stack of 256. A failure goes back to the last choice and drops all above it. `.` is put on a list and done after the match. A set (`SPAN`, `ANY` ...) is 256 bits.
- **The collector** (`gc`) runs when `alloc` finds no room. Every object has a header: 2 bytes for the collector, 2 for the length, whose top bit says that it holds values. Mark, compute the new places, change the addresses, slide. An address of an element (`.A<3>`) is found by walking the heap. After `alloc` every address must be read again from the stack. A full heap of 14 KB with 300 table entries: 1.0-1.5 s (counted in the simulator).
- **Tables**: 32 chains, and the entries linked in the order they came, for `CONVERT`.
- **Files**: 4, a 254-byte buffer each in the heap; a command channel of their own per drive (files 16-19), open as long as they are.

| Memory | |
| --- | --- |
| the runtime and the editor | $0801-$2922 |
| SNOBOL | $2922-$5980 |
| variables, the two stacks | to $66ED |
| the source, its code, the heap, up; the variables, down | $66ED-$BF00, 22,546 bytes |
| LOAD's buffer | $B000-$BEFF (the variables go) |
