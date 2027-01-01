# MASM64

An assembler: you write the 6502's own instructions, `RUN` turns them into bytes in memory and starts them.

```
10 START LDX #0
20 @LOOP LDA TEXT,X
30       BEQ @DONE
40       JSR CHROUT    ; THE KERNAL PRINTS A
50       INX
60       BNE @LOOP
70 @DONE RTS           ; BACK TO MASM64
80 TEXT  .TEXT "HELLO",13
90       .BYTE 0
RUN
```

A line with a number is kept, the number alone deletes it. The numbers are for the editor only; the file has none.

## Commands

- `RUN` assembles, then starts at the program's first byte. `RUN NAME` starts at that name (or address).
- `MAKE"P"` writes the program to the disk instead. Without `*=` it goes to $0801 with the line `10 SYS 2061` before it, so LOAD and RUN start it; else it goes where `*=` says, also where `RUN` cannot put it.
- `LIST`, `LIST 10-50`, `NEW`, `RENUM`: the source. `NAMES`: the lines that define a name; `LIST SHOW`: from SHOW on.
- CTRL + G: to where the name under the cursor is defined, also in an `.INCLUDE`d file; again: back. `RUN` and `MAKE` use the main file, whatever part is in the editor.
- `AUTO`, `AUTO 100`: the next number after each line (RETURN alone ends it). `ZEROS`: `00100`. `NUMBERS`: files with the numbers in them.
- `LOAD"F"`, `SAVE"F"`, `SAVE`, `DIR`, `DIR *`, `DRIVE 9`: files, `.ASM`.
- `SYM` lists the source's names after a `RUN`; `SYM NAME` tells one; `SYM *` lists the C64's names; `SYM"F"` writes yours to `F.SYM`, for other programs.
- `RUN"P"` runs another program, then comes back here.
- `HELP`, `EXIT`.

F1 RUN, F3 LIST, F5 LOAD, F7 HELP, F2 DIR, F4 DIR *, F6 MAKE, F8 SAVE. HOME puts the cursor back where you were typing, C= + HOME at the top left.

**Stopping a program**: RUN/STOP stops it and shows where. If it has turned the interrupt off or taken it over: RUN/STOP + RESTORE.

## A line

`NAME INSTRUCTION ADDRESS ; NOTE`, each part may be left out. Small and capital letters are the same outside quotes.

- `LOOP LDA #1` or `LOOP: LDA #1`: a name for this address; up to 16 letters, digits, `_`; `A` is taken.
- `@LOOP DEX`: a name for here only, up to 13 letters: it ends at the next name without `@`. So each routine can have its own `@LOOP`.
- `COUNT = 5`: a name for a number.
- `*= $C000` or `.ORG $C000`: where the next bytes go ($C000 when nothing is said).
- `.BYTE 1,$FF,"AB"` (or `.BYT`): bytes, texts. `.TEXT` is the same.
- `.SCREEN "HELLO"`: a text as the screen's codes, to store at $0400.
- `.WORD LOOP,1000`: two bytes each, the low one first.
- `.RES 16`, `.RES 16,$EA`: 16 bytes of 0, of $EA.
- `BUF *= *+16`: 16 bytes left as they are.
- `.INCLUDE "PARTS"`: the lines of PARTS.ASM, as if typed here. An error in it is told with its line there: `IN 30 OF PARTS`.

**Numbers**: `$FF`, `%1010`, `255`, `"A"` or `'A'`, `*` (this line's address).

**Sums**: `<` the low byte, `>` the high byte, `-`; then `*` `/` `&` `^` `<<` `>>`; then `+` `-` and the or (SHIFT and -); brackets. So `<TABLE+1` is `(<TABLE)+1`: for the low byte of the next address write `<(TABLE+1)`.

**Ways to say where**: `#5` the number 5; `$20` or `$1234` what is there; `$1234,X` `$1234,Y`; `($FB),Y`; `($FB,X)`; `JMP ($0314)`. An address up to 255 takes one byte, unless it is a name given further down: give such names first.

## The C64's names

`CHROUT`, `GETIN`, `BORDER`, `SPENA`, `SIGVOL`, `NDX`... need not be given: a name that is not in the source is looked for in C64.SYM, a file on MASM64's disk, loaded when it is first needed. `SYM *` lists them. A name you give yourself always wins.

## Errors

All in one go, each with its line, ten at most: `?NO SUCH NAME: FOO IN 20`. `?MEMORY IN USE: $1000` means MASM64, the source or the names are there; the places that are free are shown below it.

## The monitor

Addresses in hex, `$` or not, or a name of the program's or the C64's. (A name that looks like a hex number, `ADD`, is the number.)

- `M C000`, `M C000 C0FF`: memory. Change the bytes on the screen and press RETURN; `:C000 01 02` typed does the same.
- `D C000`, `D C000 C0FF`, `D`: disassembled; `D` or `M` alone goes on. A row can be changed too: its instruction, then RETURN. The name of an address stands after it, `JSR $FFD2 ;CHROUT`: your own, and the C64's when they are loaded.
- `A C000 LDA #1`: one line assembled; the next address comes by itself, RETURN alone ends.
- `R`: the registers of a stopped program.
- `Z`: one step of the stopped program, then RETURN for the next. None stopped: the program last run, from its start. `Z C000`: from there.
- `G`: the stopped program goes on, at full speed. `G C000`: from there.

`BRK` in a program stops there: `BRK AT $C004 IN 30`, then the registers, `PC=C004 A=07 X=00 Y=00 S=F2 N.-....C` (the flags `NV-BDIZC`, a dot for 0). `Z` and `G` go on after it. A `JSR` into the KERNAL is one step.

## Good to know

- A program ends with `RTS`.
- `$C000-$CBFF` is always free; so is the memory between the source and `$BF00` (less the names), and `$02A7-$02FF`. `$CC00-$CFFF` is run64's.
- The zero page: `$FB-$FE` and `$02-$8F` are free for a program while it runs; between two `RUN`s they do not keep.
- BASIC's ROM is switched out; the KERNAL is there.

The examples: HELLO, COLOURS, RASTER (an interrupt of its own), TUNE, SPRITE (a joystick in port 2), HEX (a command for CLI: `MAKE"HEX"`, then `HEX 53280` there).

## On a C128

`MASM128` is the same in the C128's own mode, in 40 or 80 columns. What differs:

- Without `*=` a program goes to $1300; it has to $1BFF. Also free: $0C00-$0FFF (a sprite at $0E00: `SPRITES`), and the memory between the source and $BF00. $C000 is the KERNAL there.
- `MAKE` without `*=`: to $1C01, with the line `10 SYS 7181`.
- The names come from C128.SYM: the C128's addresses, and its own, such as `MMU_CR`, `GRAPHM`, `D8502`.
- A program that moves sprites turns BASIC's interrupt off first, one with raster lines sets `GRAPHM` to 255: see SPRITE.ASM and RASTER.ASM on the C128 disk.
