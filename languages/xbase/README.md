# RUN64 XBASE 0.01

A small dBase III for the C64, a run64 app and shell (`XBASE.R64`, on `build/languages.d81`): a dot prompt, tables in `.DBF` files (dBase III's, COBOL's and a PC's too), programs in `.XB64` text files. How to use it: [manual.md](manual.md). The design and what is still to come: [docs/XBASE.md](../../docs/XBASE.md).

| File | |
| --- | --- |
| `xbase.asm` | the program |
| `xbuild.py` | builds `xbase.r64` with `../rt.asm` and pieces of `../comp.asm`; its short forms (`.movw`, `.err "..."`, `JEQ`); a branch too far becomes a jump by itself |
| `xtest.py`, `tests.py`, `tests_run64.py` | the simulator's harness; 541 checks against Python (Decimal, `tools/dbf.py`), about a minute; what is given back at QUIT |
| `examples/` | FRIENDS, DECADES, GUESS; their tables are made by `../make_disks.py` |

## How it works

- **Read from the text each time**, no tokens: a line is looked up (four letters are enough), FOR, WHILE, TO and WITH found outside quotes, expressions evaluated by descent on a stack of 8-byte values. Everything inside is ASCII, as in the files; PETSCII only at the keyboard, the screen and a `.XB64`'s load.
- **Numbers**: 48-bit whole numbers with a decimal scale, so 14 digits, exact; a product or a sum too big is an error. A division has four decimals, rounded.
- **The table is whole in memory**, a blank record after its last. Written at CLOSE, USE or QUIT when changed: to `DBFTMP`, then the old file scratched and the new one renamed.
- **Programs** are loaded under the top of memory, one below another (DO in DO, 8 deep); IF, DO WHILE and DO CASE find their ends by reading on.

| Memory | |
| --- | --- |
| the runtime, the program | $0801-$5367 |
| variables (1,536 bytes), temporary texts (1 KB), fields, buffers | to $6522 |
| the table up, the programs down | $6522-$BF00, 23,006 bytes |
