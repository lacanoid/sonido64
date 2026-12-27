# ASM64: an assembler

**A design, nothing built.** The user, 2026-12-27: "what flavour of assembler would be appropriate to implement?" An assembler for the C64 on the C64, behind the languages' editor ([LANGUAGES.md](LANGUAGES.md)), its programs `.ASM` files.

```
        *= $1000
BORDER  = $D020
START   LDX #0
@LOOP   LDA TEXT,X
        BEQ @DONE
        JSR CHROUT
        INX
        BNE @LOOP
@DONE   INC BORDER
        RTS
TEXT    .TEXT "HELLO", 13
        .BYTE 0
```

## The flavour

**Turbo Assembler's**, which most C64 listings are written in, and with it the simple forms of **ca65**, which run64 is written in. So listings from books and small run64 programs both assemble as they are.

| | Turbo Assembler | ca65 | ASM64 |
| --- | --- | --- | --- |
| label | `LOOP LDA #1` | `loop: lda #1` | both; case ignored outside quotes |
| local label | – | `@loop` | `@LOOP`: up to the next full label |
| where | `*= $1000` | `.org $1000` | both |
| name | `BORDER = $D020` | the same | the same |
| bytes, words | `.BYTE` `.WORD` | `.byte` `.word` | the same, `.BYT` too |
| text | `.TEXT "HELLO"` | `.byte "hello"` | both; `.SCREEN` for screen codes |
| room | `*= *+16` | `.res 16` | both |
| another file | `.FILE` | `.include` | `.INCLUDE "NAME"` |
| numbers | `$FF` `%1010` `255` `"A"` | the same, `'A'` | all |
| sums | `+ - * /` `<` `>` | the same, `& | << >>`, brackets | ca65's |
| comment | `;` | `;` | `;` |

Known differences, told by an error: the order of sums (Turbo Assembler goes from left to right; here `*` before `+`), and forced sizes (`LDA @W $00FB` is not taken).

**Left out**: macros, segments, a linker, conditions (`.IF` perhaps later), the undocumented instructions (perhaps a switch).

## Like the other languages

- **`RUN`** assembles into memory and starts it by JSR; RTS comes back. `RUN START2` from another label. RUN/STOP + RESTORE comes back from a program that hangs, if it leaves the NMI alone.
- **`MAKE "NAME"`** writes a PRG: at `$0801` with a `SYS` line before it, if the source has no `*=`; else as the source says.
- **`SYM`** lists the labels, `SYM LOOP` one. **`LIST 1000`** and the rest as in FORTRAN.
- **All errors** in one go, each with its line, up to 10: assembling needs no order of repair.
- **ROM names known from the start**: `CHROUT`, `GETIN`, `SETLFS` and the rest of `common/sys.inc` as a table in the program. A source's own name wins.

## Memory

| | |
| --- | --- |
| ASM64, the editor and the assembler | $0801-$3xxx, about 11 KB |
| the source | up to $9FFF, about 24 KB: some 1500 lines |
| the labels | under the BASIC ROM, 8 KB: about 600 of up to 12 letters |
| free for the program | $C000-$CBFF; with an REU the source waits there, and all from the editor's end up |

A program assembled over ASM64 or its source is refused by `RUN` ("IT LIES OVER ASM64: MAKE IT"), not by `MAKE`, which writes the bytes to the disk as they come.

## The monitor

run64 has none now: the first run64's kmon64 was one (from Supermon64), and its `idump` a disassembler ([FROM-RUN64.md](FROM-RUN64.md)). For a programmer: memory (`M`), registers (`R`), disassemble (`D`), assemble a line (`A`), step (`Z`). The assembler's table of instructions serves the last three, so the monitor comes after it: `BRK` in a program then stops there, with the registers and the line.

## Steps

| Step | What |
| --- | --- |
| 1 | the instructions, labels, `*=`, `=`, `.BYTE .WORD .TEXT`, sums; `RUN`, errors with their lines. Test: the KERNAL-free parts of our own programs, the bytes compared with ca65's |
| 2 | `MAKE`, local labels, `.INCLUDE`, the ROM names, `SYM`; examples: a raster bar, a sprite, a tune player, a CLI command with its resource lines |
| 3 | the source in the REU; `BRK` and a monitor |
| 4 | perhaps: macros, `.IF`, the C128 |

**Size of the work**: about that of FORTH's first version; the editor is there, and CBASIC's two passes are the model.

## To decide

| Question | Proposed |
| --- | --- |
| The name | `ASM64`, beside KICK64 and PATCH64 |
| The files' ending | `.ASM` (`.S` is SEQ's letter in our listings) |
| Capitals | shown as typed, in the C64's capitals; `LDA` and `lda` the same |
