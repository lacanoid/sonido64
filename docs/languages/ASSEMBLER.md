# MASM64: an assembler

**Steps 1 and 2 are built** (MASM64 0.01, 2026-12-28: [step 1](#as-built-step-1-masm64-001), [step 2](#as-built-step-2)); the rest is a design. The user, 2026-12-27: "what flavour of assembler would be appropriate to implement?" An assembler for the C64 on the C64, behind the languages' editor ([LANGUAGES.md](LANGUAGES.md)), its programs `.ASM` files.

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

| | Turbo Assembler | ca65 | MASM64 |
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
- **ROM names known from the start**: `CHROUT`, `GETIN`, `SETLFS` and the rest, from the file `C64.SYM` ([step 2](#as-built-step-2)). A source's own name wins.

## Memory

As built: MASM64 $0801-$535E, 19.0 KB for the source and a program after it, the names under the BASIC ROM ([README](../../languages/masm/README.md#how-it-works)). With an REU (step 3) the source is to wait there, and all from the editor's end up is free.

A program that would lie over MASM64 or its source is refused by `RUN`, not by `MAKE`.

## The monitor

Memory (`M`), registers (`R`), disassemble (`D`), assemble a line (`A`), step (`Z`), go on (`G`). One table of instructions serves it and the assembler. `BRK` in a program stops there, with the registers and the line.

## Steps

| Step | What |
| --- | --- |
| 1 (built) | the monitor (`M R D A Z`, `BRK` stops in it); the instructions, labels, `*=`, `=`, `.BYTE .WORD .TEXT`, sums; `RUN`, errors with their lines. Test: the KERNAL-free parts of our own programs, the bytes compared with ca65's |
| 2 (built) | `MAKE`, local labels, `.INCLUDE`, the ROM names, `SYM`; examples: a raster bar, a sprite, a tune player, a CLI command with its resource lines |
| 3 | the source in the REU |
| the C128 | **built**: MASM128 ([how](../../languages/masm/README.md#masm128)) |
| 4 | perhaps: macros, `.IF` |

## Decided (the user, 2026-12-27)

| | |
| --- | --- |
| For | small programs and learning first: no REU needed, sources to about 1500 lines |
| The flavour | both, as in the table above |
| The monitor | together with step 1 |
| The name | `MASM64`, its files `.ASM` |

## As built: step 1, MASM64 0.01

[languages/masm](../../languages/masm/README.md), its [manual](../../languages/masm/manual.md). The editor, `RUN`, the errors, the monitor and the flavour's table above. What differs from the design, or was open in it:

- **Size**: 15.8 KB (63 blocks), not 11, with 22.6 KB for the source (step 2: below); about 500 names of up to 16 letters.
- **A program goes** where there is room: from the source's end to the names (below $BF00), `$C000-$CBFF` (the default), `$02A7-$02FF`. Elsewhere `RUN` says `?MEMORY IN USE: $1000` and what is free.
- **It starts** at the first byte made: code first, tables after it, or `RUN NAME`.
- **`<TABLE+1`** is `(<TABLE)+1`, as in ca65; Turbo Assembler has `<(TABLE+1)`. Not told by an error unless the sum is over 255.
- **RUN/STOP alone** stops a program too (in the KERNAL's interrupt), with the address, the line and the registers, as `BRK`; `Z` goes on from there.
- **The monitor** has two things more: `:` and `.` rows typed over (memory changed, an instruction assembled).
- **Against ca65**: a label below 256 (`*= $FB`) is a zero page address here; a name made from one given later (`A1 = B1`) stays two bytes.

Tested against ca65: all 151 instructions, 42 sums, 60 random programs, four of the examples; `D`'s text put through ca65 gives the same bytes.

## As built: step 2

- **The ROM names are not in the program** but in a file, `C64.SYM`: 235 names, not the ROM's only, in a format other programs can read ([NAMES.md](NAMES.md)). Loaded from MASM64's drive when a name is not in the source (or typed at the monitor), kept while there is room. Not on the disk: `C64.SYM (C64 NAMES): NOT ON DRIVE 8` after the errors.
- **Your own name wins**, given before or after its use.
- **`MAKE"NAME"`**: as designed, but its bytes are not written as they come: collected 3 KB at a time, so `*=` may go up and down; holes are 0. Parts more than 8 KB apart are refused (SPRITE's shape at $02C0 and its code at $C000). Without `*=` the file starts with `10 SYS 2061`.
- **`.INCLUDE "NAME"`**: 8 files, 4 deep; its lines counted as LOAD numbers them: `?... IN 30 OF NAME`.
- **`@LOOP`** ends at the next full name, at `NAME = 5` too, as in ca65; up to 13 letters.
- **`SYM`**, `SYM NAME`, `SYM *` (the C64's), `SYM"FILE"` (a table of your own). `@` names are not in them.
- **`G`**, `G ADDRESS`: on at full speed. `D` and `Z` show names behind the instruction, `JSR $FFD2 ;CHROUT`, so a row can still be typed over; they do not load the table themselves.
- **Memory**: 3.5 KB more code, so 19.0 KB for the source (MASM64 is 19.3 KB, 76 blocks). The table takes 2 KB of the names' 8, none of the source's: about 370 names with it. A program that needs its place gets it.
- **The example**: HEX, a command for CLI with its resource lines (`HEX 53280`, `HEX $D020`, `HEX ?`).

Tested as step 1, and: every name of the table assembled as ca65 does with its value given; `MAKE`'s files byte by byte, one of 7 KB over MASM64 itself; in VICE HEX made, then run from CLI.
