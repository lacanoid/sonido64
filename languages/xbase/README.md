# RUN64 XBASE, XBASE128 0.03

A small dBase III for the C64, a run64 app and shell (`XBASE.R64`, on `build/lang1.d81`): a dot prompt, tables in `.DBF` files (dBase III's, COBOL's and a PC's too), programs in `.XB64` text files. How to use it: [manual.md](manual.md). The design and what is still to come: [docs/languages/XBASE.md](../../docs/languages/XBASE.md).

| File | |
| --- | --- |
| `xbase.asm` | the program |
| `xbuild.py` | builds `xbase.r64` with `../rt.asm` and pieces of `../editor.asm`; its short forms (`.movw`, `.err "..."`, `JEQ`); a branch too far becomes a jump by itself |
| `python3 xbuild.py c128` | `xbase128.prg`, for the C128's own mode: the same source with `C128` ([below](#xbase128)) |
| `xtest.py`, `tests.py`, `tests_run64.py` | the simulator's harness; 623 checks against Python (Decimal, `tools/dbf.py`), about three minutes; `tests.py browse gets` runs only those parts, so they can go side by side; `C128=1` before it: XBASE128's, with one more, `bank`; what is given back at QUIT |
| `examples/` | FRIENDS, ADDRESS (a form, BROWSE), DECADES, GUESS, SETLIST, WORDS, BUDGET, LOANS; their tables are made by `../make_disks.py` (`tables.py`) |

## How it works

- **Read from the text each time**, no tokens: a line is looked up (four letters are enough), FOR, WHILE, TO and WITH found outside quotes, expressions evaluated by descent on a stack of 8-byte values. Everything inside is ASCII, as in the files; PETSCII only at the keyboard, the screen and a `.XB64`'s load.
- **Numbers**: 48-bit whole numbers with a decimal scale, so 14 digits, exact; a product or a sum too big is an error. A division has four decimals, rounded.
- **The table is whole in memory**, a blank record after its last. Written at CLOSE, USE or QUIT when changed: to `DBFTMP`, then the old file scratched and the new one renamed.
- **One field editor** (`edcore`) for APPEND's and EDIT's form, BROWSE and READ: the text in `EB`, its type and width, its place on the screen; `EMODE` says whose, `EPRE` is a key already typed. The characters are tried as they are typed (`picok`: the type, the PICTURE), the whole when it is left; why not is said on row 24. Its own way, not COBOL's code: the form's editor was there.
- **BROWSE** draws straight into the screen, a row from the table as it is needed; one row up or down moves the rows and draws one. At 1 MHz a page takes 0.16 s, a row 0.05 s.
- **GETs** wait in a list (24, 16 bytes each; their PICTUREs and RANGEs in 192 more) until READ, CLEAR, an error or another table.
- **Programs** are loaded under the top of memory, one below another (DO in DO, 8 deep); IF, DO WHILE and DO CASE find their ends by reading on.

| Memory | |
| --- | --- |
| the runtime, the program | $0801-$61A7 |
| variables (1,536 bytes), temporary texts (1 KB), fields, the GETs, buffers | to $75CC |
| the table up, the programs down | $75CC-$BF00, 18,740 bytes |

## XBASE128

The same program in C128 mode, on the 40 or 80 columns it is started on. **The table has bank 1 to itself: 47,872 bytes**, two and a half times the C64's.

| Memory | |
| --- | --- |
| variables, texts | $1300-$1BFF |
| the runtime, the program | $1C01-$7CCB |
| variables, fields, the GETs, the record in hand | to $8962 |
| the programs, down | $8962-$BF00, 13,726 bytes |
| bank 1 | the table, $0400-$BF00 |

- **The record in hand** is a copy in bank 0 (`rcget`, `rcput`): fields are read and written there, and it goes back when it has changed. Whole blocks are moved by a loop in the common RAM's zero page (`bcopy`), for PACK and the files.
- **The screen**: `xst`, `xld` write and read a place on either screen; BROWSE, the form and the GETs are as wide as on the C64.
