# RUN64 CBASIC V2 (0.01)

Compiled BASIC for the C64, a run64 app and shell (`CBASIC.R64`, on `build/languages.d81`): BASIC V2 behind the languages' editor; `RUN` compiles to 6502 code in memory and starts it. How to use it: [manual.md](manual.md). The design, the speed, what is still to come: [docs/CBASIC.md](../../docs/CBASIC.md).

| File | |
| --- | --- |
| `cbbuild.py` | builds `cbasic.r64`: the editor from pieces of `../comp.asm` and `../rt.asm` (as FORTH and XBASE), `fe.asm`, and behind them the core (needs ca65) |
| `fe.asm` | what differs from FORTRAN's editor: line numbers kept in the files, `RENUM` that changes `GOTO`, `GOSUB`, `THEN`, `RUN 100`, the call to the core |
| `cbasic.s`, `cbasic.cfg` | the core: the compiler ($A000), the tokenizer, errors |
| `rt.inc`, `rt1.inc` | the runtime ($C000): numbers, `FOR`, arrays, `PRINT` |
| `examples/`, `tests/` | the disk's programs; the tests (each run in BASIC and here, the screens compared; `hex.bas`, `zren.bas` here only) |
| `gen.py`, `check.s`, `speed.bas`, `bas.cfg` | the speed trial that came first |

## Memory

| | |
| --- | --- |
| the editor | $0801-$2C1F |
| the source, then the compiled program and its data; the line table down from the top | $2C1F-$9D00, 28,896 bytes |
| the running program's tables; the line being compiled; LOAD's and SAVE's buffer | $9D00-$A000 |
| the compiler and its tables, under the BASIC ROM | $A000-$B700 |
| the runtime | $C000-$CC00 |

The BASIC ROM is out in the editor and the compiler, in while a program runs.

## How it works

- **Two passes over the source**; the first only counts, so every address is known when the second writes. Each line is tokenized (as the ROM's CRUNCH, but up to 250 characters) and compiled from the tokens.
- **The core's calls**: $C000 compile and run, $C003 put back what a run changes (RUN/STOP + RESTORE), $C006 the source, its end, `RUN`'s line.
- **Errors** while it runs: the return address on the stack is looked up in the line table.
