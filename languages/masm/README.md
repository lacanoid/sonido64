# RUN64 MASM64, MASM128 0.02

An assembler and a small monitor for the C64, a run64 app and shell (`MASM64.R64`): for small programs and for learning. The editor of the other languages; `RUN` assembles into memory and starts the program; `.ASM` text files. How to use it: [manual.md](manual.md). The design, what is built and what comes next: [docs/languages/ASSEMBLER.md](../../docs/languages/ASSEMBLER.md).

| File | |
| --- | --- |
| `masm.asm` | the assembler, `RUN`, the monitor |
| `masm2.asm` | step 2: the C64's names, `@` names, `.INCLUDE`, `MAKE`, `SYM`, `G` |
| `mbuild.py` | builds `masm.r64` and `build.lbl` with `../rt.asm`, `../editor.asm`'s editor (both read, not changed) and the table of instructions made from `../asm6502.py`; `python3 mbuild.py FILE` keeps the joined source |
| `python3 mbuild.py c128` | `masm128.prg`, for the C128's own mode: the same source with `C128` ([below](#masm128)) |
| `tnames.py` | the test of `common/names.inc` ([docs/languages/NAMES.md](../../docs/languages/NAMES.md)) |
| `mtest.py`, `tests.py`, `tests_run64.py` | the simulator's harness (BRK and RUN/STOP as interrupts); the tests, by part (`python3 tests.py ops sums`; all of them take some minutes, so run the parts side by side; `C128=1` before it: MASM128's); what is given back at EXIT |
| `examples/` | HELLO, COLOURS, RASTER, TUNE, SPRITE, HEX (a CLI command: `MAKE"HEX"`); `examples128/`: RASTER, SPRITE and HEX as the C128 needs them |

## How it works

- **Two passes over the text**: the first finds the names, the second writes the bytes and tells the errors. A name given further on takes two bytes as an address, as in ca65; its entry remembers that, so both passes agree.
- **A name used and not given**: pass 1 enters it as wanted. Any still wanted after it are looked for in `C64.SYM` (loaded now, from MASM64's drive, if it is not there), entered with their values, and pass 1 is done again, since one in the zero page makes a line shorter. The source's names are all known by then, so they win.
- **`@LOOP`** is kept as `@`, a count of the full names so far (2 bytes), `LOOP`. As in ca65, `NAME = 5` ends its reach too.
- **`.INCLUDE`**: the file's text is read once, in pass 1, to behind the source, and stays there for the other passes and for the line of a `BRK`. 8 files, 4 deep.
- **`MAKE`**: pass 1 finds how far the program goes; pass 2 collects 3 KB of it at $C000, writes them and is done again for the next 3 KB. So `*=` may go back, and what `RUN` cannot place can be made.
- **Sums** are 24 bits with a sign, so `-1` is a byte and `$FFD2` is not.
- **Names**: 7 bytes and the letters each, in 32 chains.
- **One table** of the 151 instructions (`mnames mfirst mops mmodes`) for the assembler, `D`, `A` and `Z`.
- **The start**: the first byte the source makes. Without `*=`: `$C000`.
- **A program stopped** (`BRK`, RUN/STOP in the KERNAL's interrupt): its registers, its stack and its zero page where MASM64 has its own ($02-$3F, $FB-$FE) are kept; the prompt goes on below its stack. The line is found by a third pass that writes nothing.
- **`Z`** copies the instruction to a buffer with a `JMP` back after it and runs it there with the program's registers; `JMP JSR RTS RTI BRK` are done by hand; a `JSR` into the KERNAL is one step.
- **After a program**: the interrupt, the ROMs, `$D011 $D016 $D018` and the VIC's bank are put back, files closed; sprites, colours and the SID stay as they were left.

| Memory | |
| --- | --- |
| the runtime and the editor | $0801-$2818 |
| the assembler and the monitor | $2818-$517E |
| variables | to $53AC |
| the source, up, then the `.INCLUDE`s | $53AC-$A000, 19,539 bytes |
| the names, down | $BF00-$A000, 7,936 bytes: about 500; with C64.SYM about 370 |
| C64.SYM, while there is room | $A000-$A7CC |
| LOAD's and SAVE's buffer | $AF00-$BEFF (the names, and a program there, are gone after it) |
| free for programs | from the source's end to the names; $C000-$CBFF; $02A7-$02FF (a sprite at $02C0) |

## MASM128

The same program in C128 mode, on the 40 or 80 columns it is started on.

| Memory | |
| --- | --- |
| free for programs | $1300-$1BFF (2,304 bytes: where a program goes without `*=`), $0C00-$0FFF (BASIC's sprites and keys: a sprite at $0E00), from the source's end to $BEFF |
| the runtime and the editor | $1C01-$4056 |
| the assembler and the monitor; variables | $4056-$69CF; to $6C4F |
| the source, up, then the `.INCLUDE`s | $6C4F-$BF00, 21,168 bytes |
| bank 1 | C128.SYM at $0400; the windows `MAKE` collects at $2000; the names $3000-$BEFF, 36 KB |

- **The names in bank 1** are read and written through the common RAM's zero page (`farset`, `symf`); `mbuild.py`'s `far()` turns each such `(NM_P),Y` in the source into the call, and stops if one is left.
- **A program runs with the MMU at $0E**: RAM to $BFFF, the KERNAL in, BASIC's ROM out. A made program started from BASIC 7 has the ROM in: HEX calls its `LINPRT`.
- **The interrupt is the VIC's** (a raster line), not a timer's. After a program MASM128 puts it back, with `GRAPHM` and `VM1`. A program with raster lines of its own writes 255 to `GRAPHM` (RASTER); one that moves sprites turns BASIC's part off, bit 0 of `INIT_STA`, or its sprites go to BASIC's places 60 times a second (SPRITE).
- **The names** are `C128.SYM` ([NAMES.md](../../docs/languages/NAMES.md#the-c128s)).
