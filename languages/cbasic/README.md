# RUN64 CBASIC V2, CBASIC128 0.04

Compiled BASIC for the C64, a run64 app and shell (`CBASIC.R64`, on `build/lang1.d81`): BASIC V2 behind the languages' editor; `RUN` compiles to 6502 code in memory and starts it, `MAKE` writes it as a program. How to use it: [manual.md](manual.md). The design, the speed, what is still to come: [docs/languages/CBASIC.md](../../docs/languages/CBASIC.md).

| File | |
| --- | --- |
| `cbbuild.py` | builds `cbasic.r64`: the editor from pieces of `../editor.asm` and `../rt.asm` (as FORTH and XBASE), `fe.asm`, and behind them the core (needs ca65) |
| `python3 cbbuild.py c128` | `cbasic128.prg`, for the C128's own mode: the same sources with `C128` ([below](#cbasic128)); `cbasic128.cfg` |
| `c128.inc`, `gates.inc` | CBASIC128's: its zero page, and the ways into BASIC 7's ROM |
| `fe.asm` | what differs from FORTRAN's editor: line numbers kept in the files, `RENUM` that changes `GOTO`, `GOSUB`, `THEN`, `RUN 100`, `RUN "NAME"`, `MAKE`, `LOAD` of tokenized programs, the call to the core |
| `cbasic.s`, `cbasic.cfg` | the core: the compiler ($A000), the tokenizer, errors |
| `rt.inc`, `rt1.inc` | the runtime ($C000): numbers, `FOR`, arrays, `PRINT` |
| `rt2.inc` | its second part ($9000): strings, `DATA`, `INPUT`, `DEF FN`, arrays of more dimensions, files; `PLOT` |
| `keep.inc` | between the two passes: where code, variables, strings and the lines' table go, round `REM ** KF`'s memory; runs at $9D00 |
| `fini.inc` | after the second: the time, off to the program; runs at $9E00. Both wait in the editor's part |
| `ilin.inc` | `::`, lines left to the BASIC interpreter: compiling them (three parts, each at $9E00 while it is needed), and the code a program with `::` gets |
| `v7.inc`, `rom7.inc`, `rt7.inc`, `gates.inc` | CBASIC128: BASIC 7's words; what its ROM does, and `::`; their runtime; the ways into the ROM |
| `examples/`, `tests/` | the disk's programs; the tests (each run in BASIC and here, the screens compared; `hex.bas`, `zren.bas`, `zext.bas`, `int3.bas`, `eint2.bas`, `eint3.bas`, `eint6.bas`, `eint7.bas` here only) |
| `tests.py` | runs them in the simulator, by `RUN` and as `MAKE`'s program, against BASIC's own ROM (it needs VICE's ROM images and petcat; slow: name a few). Those with files, keys or long runs are for VICE. `C128=1` before it: CBASIC128's, compared with BASIC V2's results; `b7*.bas`, `e7*.bas` with what BASIC 7 itself printed (`.txt`). `DRAW=1` too: each made as a program that draws, at $4001 |
| `names.asm`, `tests_names.py` | `NAMES` and `LIST NAME`, a part under the I/O ([parts.py](../parts.py)), and their tests |
| `gen.py`, `check.s`, `speed.bas`, `bas.cfg` | the speed trial that came first |

## Memory

| | |
| --- | --- |
| the editor | $0801-$3C4E |
| the source, then the compiled program and its data; the line table down from the top | $3BBB-$9000, 21,572 bytes |
| the runtime's second part | $9000-$9D00 |
| the running program's tables; the line being compiled; LOAD's and SAVE's buffer | $9D00-$A000 |
| the compiler and its tables, under the BASIC ROM | $A000-$C000 |
| the runtime | $C000-$CC00 |

The BASIC ROM is out in the editor and the compiler, in while a program runs.

## How it works

- **Two passes over the source**; the first only counts, so every address is known when the second writes. Each line is tokenized (as the ROM's CRUNCH, but up to 250 characters) and compiled from the tokens.
- **The core's calls**: $C000 compile and run, $C003 put back what a run changes (RUN/STOP + RESTORE), $C006 the source, its end, `RUN`'s line, $C00C `MAKE`, $C00F a made program starts, $C012 what `MAKE` needs, $C018 its second pass, $C01B RUN/STOP + RESTORE while the editor is in the REU, $C020 to $C026 what `keep.inc`, `fini.inc` and `ilin.inc` need.
- **`RUN "NAME"`** runs a program through the shells' launcher and comes back ([SHELL.md](../../docs/SHELL.md)). The program and `CBASIC.R64`, when it is loaded again, go over the text, so the text with its name, its unsaved mark, the drive and the shell above us (from `KPSUM` on, a sum first) is kept elsewhere: with an REU and xdos64 in `CBASIC.MEM`, else under the BASIC ROM ($A000-$BFEF, 8,176 bytes; `boot` moves it to $7000 before the compiler goes there). Longer than that: saved, its file is loaded again; not saved, asked first. A wrong sum: `?SOURCE LOST`.
- **`::`**: the line stands tokenized in the program as a BASIC line, with a table of the simple variables it names. `ilrun` (366 bytes, behind the program, only when there is a `::`) copies them to BASIC's own variables, starts NEWSTT on the line; a second line behind it, `SYS`, leads back, and they are copied back. BASIC's variables have 1 KB behind the program's. In such a line `running` is 2: BASIC's READY (END, STOP, RUN/STOP) ends the program.
- **`RUN` with an REU and xdos64**: $1200 to $9000 is kept in the REU's block `CBASIC.MEM`, the source read from there line by line, the program compiled for `rt_end` ($12C8): all to $9000 is its own. All comes back when it ends.
- **`MAKE` straight to the disk**: the first pass gives the size and every address, the second writes the code line by line.
- **Stubs**: when a program does not fit, once more with each `LDA #`, `LDY #`, `JSR` that repeats (7 bytes) written once and called (3): 18 KB of text makes 21 KB of code, 36 without.
- **Errors** while it runs: the return address on the stack is looked up in the line table.
- **A made program**: the editor's first part ($0801 to `rt_end`: the header, what the shell needs), the program compiled for the address behind it, the lines' table, the runtime as it stood after compiling. `mk_main` (`cbbuild.py`) moves the last two to $9000 and $C000.

## CBASIC128

The same language in C128 mode, on the 40 or 80 columns it is started on; the same `.BAS` files. What BASIC 7's own commands need: [docs/languages/CBASIC.md](../../docs/languages/CBASIC.md#cbasic-for-basic-7-the-c128).

| Memory | |
| --- | --- |
| the compiler's tables: labels; BASIC's words (first letters, places), blocks, variables, constants | $0C00-$0DFF; $1300-$1BFF |
| a program's head: start, end, what the shell needs | $1C01-$28FF |
| the runtime, with the ways into the ROM | $2900-$4900 |
| the editor; while a program runs, the program | $4900-$741B |
| the source (8,932 bytes); while a program runs, the program and its data (19,968 bytes in all) | $741B-$9700 |
| the running program's tables; the line being compiled; LOAD's and SAVE's buffer | $9700-$9A00 |
| the compiler (97 bytes free) | $9A00-$BFF0 |
| BASIC's variables for its own commands, 16 (`rt7.inc`) | bank 1, $0400-$0470; their texts $EE00-$FE20 |
| bank 1, $4900-$9700 | editor and source, while a program is compiled and runs |
| bank 1, $9A00-$9E00 | what changes in the head of a program that draws |
| bank 1, $1C00-$4900 | the head and the runtime, while a program that draws runs |

- **The ROM is out** (MMU $0E) but in the calls: BASIC 7's ROM covers $4000-$BFFF, where the program is. `gates.inc` has a way in for each routine: the ROM in, the call, the RAM back. It must be below $4000, and so is all the runtime.
- **Numbers are fetched and stored by our own code**: the ROM's `CONUPK` reads its operand from bank 1, and its `LINPRT` makes a string there first.
- **CHRGET's first part is not in the zero page** as on the C64: BASIC 7's `FIN` writes $79, in the middle of it. Only `CHRGOT` is there ($7A).
- **`RUN` keeps the text in bank 1**, always: what an REU does on the C64. So every program has the room, without one. `RUN "NAME"` too.
- **BASIC 7's words** are read from the ROM's three tables, in its tokenizer's order: those behind $FE, behind $CE, then the others (`DOPEN` before `DO`).
- **`DO`, `ELSE`, `BEGIN` are jumps to numbered labels**, up to 255: the first pass meets them in the same order as the second and notes their places. What is open is a stack of 24. `DO` notes how many `FOR`s are open in a variable of its own; behind `LOOP` it is put back, if there was a `FOR` inside: so `EXIT` drops those.
- **The ROM's commands** (sprites, sound, windows, disk, `PRINT USING`) and `::`: `rom7.inc`, `rt7.inc`, [CBASIC.md](../../docs/languages/CBASIC.md#cbasic-for-basic-7-the-c128).
- **A program that draws** is made for $4001: the head's bytes are changed by a list while `MAKE` writes them (`fe.asm`, `gmhead`; `cbbuild.py`, `changes`), or in a copy when it is `RUN` (`grun.asm`, `gates.inc`): [CBASIC.md](../../docs/languages/CBASIC.md#the-bitmap-step-d).
- **80 columns**: `PLOT` and `PRINT @` go to the VDC, X to 79. A program that POKEs the screen at 1024 shows nothing there: start it on 40.
