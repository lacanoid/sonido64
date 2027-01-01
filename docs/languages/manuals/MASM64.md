# RUN64 MASM64: reference manual

Everything run64's assembler understands, each thing with a short example, for readers who have never seen assembler. Version 0.02, for the C64 (`MASM64`) and the C128 (`MASM128`). There is a [short manual](../../../languages/masm/manual.md) on the disk too; how it was designed is in [ASSEMBLER.md](../ASSEMBLER.md).

MASM64 is two things in one: an **assembler**, which turns the processor's instructions, written as words, into bytes; and a **monitor**, with which you look into the memory and follow a program step by step.

**Contents**

- [What assembler is](#what-assembler-is), [a first program](#a-first-program)
- [The registers](#the-registers), [the flags](#the-flags), [numbers in bits](#numbers-in-bits)
- [How a line is written](#how-a-line-is-written): [names](#names), [names with @](#names-with-), [remarks](#remarks)
- [Saying where: the addressing modes](#saying-where-the-addressing-modes)
- **The instructions**: [all of them, A to Z](#all-the-instructions-a-to-z); [loading and storing](#loading-and-storing), [copying between registers](#copying-between-registers), [adding and subtracting](#adding-and-subtracting), [counting](#counting), [comparing](#comparing), [jumping on a condition](#jumping-on-a-condition), [jumps and subroutines](#jumps-and-subroutines), [bits](#bits), [shifting](#shifting), [the stack](#the-stack), [flags](#setting-and-clearing-flags), [interrupts, BRK, NOP](#interrupts-brk-nop)
- [Numbers and sums](#numbers-and-sums)
- [Directives](#directives): [`*=` and .ORG](#-and-org), [`=`](#names-for-numbers), [.BYTE and .TEXT](#byte-and-text), [.SCREEN](#screen), [.WORD](#word), [.RES](#res), [.INCLUDE](#include)
- [The C64's names](#the-c64s-names)
- [Running and making](#running-and-making): [RUN](#run), [MAKE](#make), [SYM](#sym)
- [The monitor](#the-monitor): [BRK](#brk-stop-here), [M](#m-memory), [D](#d-disassemble), [A](#a-assemble-a-line), [R](#r-registers), [Z](#z-a-step), [G](#g-go)
- [Useful pieces](#useful-pieces): print a text, print a number, wait, a key
- [Error messages](#error-messages)
- [Where programs may be](#where-programs-may-be), [limits](#limits), [the C64 and the C128](#the-c64-and-the-c128), [what it does not do](#what-it-does-not-do)

## What assembler is

The processor in the C64, a 6510 (a 6502 with a port), knows only very small steps: take a byte from the memory, add one to it, put it back, go on elsewhere if it was zero. Each step is an **instruction** of one to three bytes. BASIC needs hundreds of them for each of its statements. In assembler you write them yourself. That is more work, and it is as fast as the machine can be.

An instruction has a name of three letters, and mostly something it works on:

```
LDA #65        load A with the number 65
JSR $FFD2      jump to the subroutine at $FFD2, which prints the character in A
RTS            return from subroutine: the program is done
```

`$` in front means the number is written in hex, as addresses usually are: see [Numbers in bits](#numbers-in-bits).

## A first program

Start MASM64 (from Bench, or `MASM64` in CLI), and type:

```asm
START LDX #0
@LOOP LDA TEXT,X
      BEQ @DONE
      JSR CHROUT     ; PRINT IT
      INX
      BNE @LOOP
@DONE RTS            ; BACK TO MASM64
TEXT  .TEXT "HELLO",13
      .BYTE 0
```
```text
HELLO
```

with a number before each line, as in BASIC: `10 START LDX #0`, `20 @LOOP LDA TEXT,X` and so on. Those numbers belong to the [editor](EDITOR.md), not to the program; examples here are shown without them, as they are in the file. Then `RUN`.

What it does, line by line:

1. X, a counter, becomes 0.
2. A becomes the byte at the place TEXT + X: first the H.
3. Was that byte 0? Then go to `@DONE`.
4. Print the character in A. `CHROUT` is a routine in the C64's own ROM.
5. X becomes one more.
6. As long as X is not 0, go back to `@LOOP`.
7. The program is finished.

The last two lines are no instructions: they put the letters there, a 13 (a new line) and a 0 to mark the end.

## The registers

The processor has a few places of its own, one byte each (0 to 255):

| Register | |
| --- | --- |
| **A**, the accumulator | the one that can calculate. Most bytes go through it |
| **X**, **Y** | counters; they also choose the place in a table |
| **S**, the stack pointer | how full [the stack](#the-stack) is |
| **P**, the flags | seven yes-or-no answers about the last steps |
| **PC**, the program counter (2 bytes) | the address of the next instruction |

Everything else is in the memory: 65536 bytes, addresses `$0000` to `$FFFF`. The first 256, the **zero page**, are special: instructions that use them are shorter and quicker, and only there can an address be kept that others are [found through](#saying-where-the-addressing-modes).

## The flags

| Flag | Is 1 when | Asked by |
| --- | --- | --- |
| **Z** zero | the result was 0; the two compared were equal | `BEQ` `BNE` |
| **C** carry | an addition went above 255; a subtraction did **not** go below 0; the bit shifted out | `BCS` `BCC` |
| **N** negative | bit 7 of the result is 1 | `BMI` `BPL` |
| **V** overflow | a sum with signed numbers went outside -128 to 127 | `BVS` `BVC` |
| **I** | interrupts are off (`SEI`) | |
| **D** | decimal arithmetic (`SED`) | |
| **B** | only in the copy on the stack: it was a `BRK` | |

Loading a 0 sets Z too: after `LDA` or `INX` you need not compare with 0.

## Numbers in bits

A byte is eight bits, worth 128, 64, 32, 16, 8, 4, 2 and 1. Bit 7 is the one worth 128, bit 0 the one worth 1.

| You write | |
| --- | --- |
| `65` | decimal |
| `$41` | hex: digits 0 to 9 and A to F (10 to 15); 4 * 16 + 1 |
| `%01000001` | the bits |
| `"A"` or `'A'` | the code of a character |

All four are the same byte. An address needs two bytes. **The low one comes first** in the memory: `$C123` is kept as `$23`, `$C1`.

A byte can be meant as 0 to 255, or as -128 to 127: then 255 is -1, 254 is -2. The processor adds both in the same way; what the number means is up to you.

## How a line is written

```
NAME INSTRUCTION ADDRESS ; REMARK
```

Each part may be left out, but the order is fixed. Spaces do not matter, as long as there is one between words; a name may start anywhere. Outside quotes small and capital letters are the same. A line has at most 80 characters. One instruction on a line.

### Names

A name before an instruction is the address of that instruction, so that you can say `BNE LOOP` and need not count bytes. A colon behind it is allowed: `LOOP: INX`. It may also be alone on its line.

- up to 16 letters, digits and `_`, beginning with a letter
- not `A` (the register) and not an instruction: `INC` or `AND` are taken. `X` and `Y` are best avoided
- each name once: `?NAME TWICE: LOOP`

**A name of three letters alone on a line needs a colon**: `RTX` for `RTS` is a slip more often than a label, so it is `?NO INSTRUCTION; A LABEL NEEDS A : AFTER`. Write `FOO:` when you mean a label. A longer name alone is a label.

### Names with @

`@LOOP` is known only between two ordinary names. So each routine can have its own `@LOOP` and `@DONE`. Up to 13 characters after the `@`.

```asm
START LDX #3
@LOOP LDA #"A"
      JSR CHROUT
      DEX
      BNE @LOOP
NEXT  LDX #2
@LOOP LDA #"B"
      JSR CHROUT
      DEX
      BNE @LOOP
      RTS
```
```text
AAABB
```

`NAME = 5` ends their reach as well, so put such lines at the top.

### Remarks

Everything after `;`. In assembler write many: in a month you will not know why there was a `SEC`.

## Saying where: the addressing modes

Most instructions come in several forms, which differ in where the byte comes from.

| Written | Name | The byte is | Bytes | Time |
| --- | --- | --- | --- | --- |
| `LDA #5` | immediate | the number 5 itself | 2 | 2 |
| `LDA $20` | zero page | at the address `$20` | 2 | 3 |
| `LDA $20,X` | zero page, X | at `$20` + X (never leaves the zero page) | 2 | 4 |
| `LDX $20,Y` | zero page, Y | at `$20` + Y; only `LDX` and `STX` | 2 | 4 |
| `LDA $1234` | absolute | at the address `$1234` | 3 | 4 |
| `LDA $1234,X` | absolute, X | at `$1234` + X | 3 | 4, 5 |
| `LDA $1234,Y` | absolute, Y | at `$1234` + Y | 3 | 4, 5 |
| `LDA ($20),Y` | indirect, Y | `$20` and `$21` hold an address; at that + Y | 2 | 5, 6 |
| `LDA ($20,X)` | indirect, X | `$20` + X and the next hold an address; there | 2 | 6 |
| `LSR` or `LSR A` | accumulator | A | 1 | 2 |
| `INX` | implied | no address is needed | 1 | 2 |
| `BNE LOOP` | relative | a place at most 127 bytes ahead or 128 back | 2 | 2 to 4 |
| `JMP ($0314)` | indirect | only `JMP`: goes to the address kept there | 3 | 5 |

Time is in cycles, for reading; the C64 has about a million in a second.

**The `#` is the commonest mistake**: `LDA #5` is the number 5, `LDA 5` is what the memory holds at address 5.

A table with X:

```asm
      LDX #2
      LDA TAB,X      ; THE THIRD BYTE
      JSR CHROUT
      LDA #<TAB      ; THE ADDRESS OF TAB INTO $FB, $FC
      STA $FB
      LDA #>TAB
      STA $FC
      LDY #3
      LDA ($FB),Y    ; THE FOURTH
      JSR CHROUT
      RTS
TAB   .BYTE "ABCD"
```
```text
CD
```

X and Y reach 256 bytes. For more, `($FB),Y` is the way: when Y is through, add 1 to `$FC`.

MASM64 chooses the short form by itself when the address is below 256. It cannot do so for a name that is given further down, as it does not know it yet: that takes three bytes. So give names for the zero page at the top.

## All the instructions, A to Z

Nothing but these 56, in 151 forms. Which forms there are: **#** immediate, **z** zero page, **zx** zero page,X, **zy** zero page,Y, **a** absolute, **ax** absolute,X, **ay** absolute,Y, **(x)** indirect,X, **(y)** indirect,Y, **A** accumulator, **r** relative, **(a)** indirect, **-** none needed.

| | | Flags | Forms |
| --- | --- | --- | --- |
| `ADC` | add to A, with the carry | N V Z C | # z zx a ax ay (x) (y) |
| `AND` | A and: keep only the bits set in both | N Z | # z zx a ax ay (x) (y) |
| `ASL` | shift left: times 2 | N Z C | A z zx a ax |
| `BCC` | branch if C is 0 | | r |
| `BCS` | branch if C is 1 | | r |
| `BEQ` | branch if Z is 1: equal, zero | | r |
| `BIT` | test bits, A stays | N V Z | z a |
| `BMI` | branch if N is 1 | | r |
| `BNE` | branch if Z is 0: not equal, not zero | | r |
| `BPL` | branch if N is 0 | | r |
| `BRK` | stop here | I | - |
| `BVC` | branch if V is 0 | | r |
| `BVS` | branch if V is 1 | | r |
| `CLC` | C becomes 0 | C | - |
| `CLD` | D becomes 0: normal arithmetic | D | - |
| `CLI` | I becomes 0: interrupts on | I | - |
| `CLV` | V becomes 0 | V | - |
| `CMP` | compare with A | N Z C | # z zx a ax ay (x) (y) |
| `CPX` | compare with X | N Z C | # z a |
| `CPY` | compare with Y | N Z C | # z a |
| `DEC` | memory minus 1 | N Z | z zx a ax |
| `DEX` | X minus 1 | N Z | - |
| `DEY` | Y minus 1 | N Z | - |
| `EOR` | turn over the bits of A that are set in the other | N Z | # z zx a ax ay (x) (y) |
| `INC` | memory plus 1 | N Z | z zx a ax |
| `INX` | X plus 1 | N Z | - |
| `INY` | Y plus 1 | N Z | - |
| `JMP` | go on at another address | | a (a) |
| `JSR` | call a subroutine | | a |
| `LDA` | load A | N Z | # z zx a ax ay (x) (y) |
| `LDX` | load X | N Z | # z zy a ay |
| `LDY` | load Y | N Z | # z zx a ax |
| `LSR` | shift right: half | N Z C | A z zx a ax |
| `NOP` | nothing | | - |
| `ORA` | set the bits of A that are set in the other | N Z | # z zx a ax ay (x) (y) |
| `PHA` | put A on the stack | | - |
| `PHP` | put the flags on the stack | | - |
| `PLA` | take A from the stack | N Z | - |
| `PLP` | take the flags from the stack | all | - |
| `ROL` | shift left through C | N Z C | A z zx a ax |
| `ROR` | shift right through C | N Z C | A z zx a ax |
| `RTI` | return from an interrupt | all | - |
| `RTS` | return from a subroutine | | - |
| `SBC` | subtract from A, with the carry | N V Z C | # z zx a ax ay (x) (y) |
| `SEC` | C becomes 1 | C | - |
| `SED` | D becomes 1: decimal arithmetic | D | - |
| `SEI` | I becomes 1: interrupts off | I | - |
| `STA` | store A | | z zx a ax ay (x) (y) |
| `STX` | store X | | z zy a |
| `STY` | store Y | | z zx a |
| `TAX` | copy A to X | N Z | - |
| `TAY` | copy A to Y | N Z | - |
| `TSX` | copy S to X | N Z | - |
| `TXA` | copy X to A | N Z | - |
| `TXS` | copy X to S | | - |
| `TYA` | copy Y to A | N Z | - |

A form that is not there is `?NOT WITH THIS INSTRUCTION`.

Below, many examples end with `BRK`: it stops the program and shows the registers, a handy way to see what an instruction did. In that row a flag that is 1 shows its letter, one that is 0 a dot.

## Loading and storing

| | |
| --- | --- |
| `LDA` `LDX` `LDY` | a byte from the memory into the register. Sets Z and N by it |
| `STA` `STX` `STY` | the register into the memory. No flag changes; the register keeps its value |

```asm
LDA #7
STA $C100
LDX $C100
LDY #0
BRK
```
```text
BRK AT $C00A IN 50
PC=C00A A=07 X=07 Y=00 S=F1 ..-...Z.
```

Z is on because the last byte loaded, into Y, was 0. There is no way from memory to memory but through a register.

`STA` has no `#`: a number is no place to put something.

## Copying between registers

`TAX` `TAY` `TXA` `TYA` copy A to X, A to Y, X to A, Y to A. X and Y cannot be copied to each other directly. `TSX` and `TXS` are for the stack pointer; leave them alone for now.

```asm
LDA #5
TAX
INX
TXA
TAY
BRK
```
```text
BRK AT $C006 IN 60
PC=C006 A=06 X=06 Y=06 S=F1 ..-.....
```

## Adding and subtracting

Only A can add, and always with the carry C: `ADC` makes A + the byte + C; `SBC` makes A - the byte - (1 if C is **0**). So:

- before an addition `CLC`
- before a subtraction `SEC`

```asm
LDA #200
CLC
ADC #100
TAX          ; 300 - 256 = 44, $2C; C IS 1
LDA #10
SEC
SBC #3
BRK
```
```text
BRK AT $C00B IN 80
PC=C00B A=07 X=2C Y=00 S=F1 ..-....C
```

**Numbers above 255** take two bytes: first the low ones, then the high ones without a new `CLC`, so that the carry goes over.

```asm
NUM = $FB
LDA #<1000
STA NUM
LDA #>1000
STA NUM+1
CLC
LDA NUM
ADC #<500
STA NUM
LDA NUM+1
ADC #>500
STA NUM+1     ; 1500 IS $05DC
LDX NUM
BRK
```
```text
BRK AT $C017 IN 140
PC=C017 A=05 X=DC Y=00 S=F1 N.-.....
```

V tells whether a sum of signed bytes went out of range: 127 + 1 is -128.

There is no multiplying and no dividing. Times 2 is [`ASL`](#shifting); times 10 is times 8 plus times 2.

After `SED` the two hex digits of a byte are added as decimal ones: `$19` + `$01` is `$20`. Good for points in a game. Do not forget `CLD`.

```asm
SED
CLC
LDA #$19
ADC #$01
CLD
BRK
```
```text
BRK AT $C007 IN 60
PC=C007 A=20 X=00 Y=00 S=F1 ..-.....
```

## Counting

| | |
| --- | --- |
| `INX` `INY` `DEX` `DEY` | one more, one less, in X or Y |
| `INC` `DEC` | the same in the memory |

They go round: 255 and one more is 0, 0 and one less is 255. They set Z and N, **not C**. There is no such instruction for A: `CLC`, `ADC #1`.

```asm
LDX #0
DEX
LDA #255
STA $C100
INC $C100
LDY $C100
BRK
```
```text
BRK AT $C00E IN 70
PC=C00E A=FF X=FF Y=00 S=F1 ..-...Z.
```

One more in a number of two bytes:

```
      INC NUM
      BNE @DONE
      INC NUM+1
@DONE ...
```

## Comparing

`CMP` `CPX` `CPY` compare A, X or Y with a byte. Nothing changes but the flags; a branch comes right after.

| After `CMP` | Branch |
| --- | --- |
| A equal to it | `BEQ` |
| not equal | `BNE` |
| A less than it | `BCC` |
| A greater or equal | `BCS` |

This is for numbers from 0 to 255. "Greater" is `BEQ` past it, then `BCS`.

```asm
      LDA #30
      CMP #40
      BCC LESS
      LDA #">"
      BNE OUT
LESS  LDA #"<"
OUT   JSR CHROUT
      RTS
```
```text
<
```

## Jumping on a condition

| | Jumps if | |
| --- | --- | --- |
| `BEQ` | Z = 1 | equal, or the result was 0 |
| `BNE` | Z = 0 | not equal, or not 0 |
| `BCC` | C = 0 | less; no carry |
| `BCS` | C = 1 | greater or equal; a carry |
| `BMI` | N = 1 | bit 7 is set |
| `BPL` | N = 0 | bit 7 is not set |
| `BVC` | V = 0 | |
| `BVS` | V = 1 | |

A loop is a counter, `DEX` and `BNE`:

```asm
      LDX #5
@LOOP TXA
      ORA #"0"       ; 5 BECOMES THE DIGIT "5"
      JSR CHROUT
      DEX
      BNE @LOOP
      RTS
```
```text
54321
```

They reach 127 bytes ahead and 128 back; `?TOO FAR FOR A BRANCH (127)` else. Then turn the question round and use `JMP`:

```
      BNE @NEAR      ; INSTEAD OF BEQ FAR
      JMP FAR
@NEAR ...
```

## Jumps and subroutines

| | |
| --- | --- |
| `JMP PLACE` | go on there |
| `JMP ($0314)` | go on at the address that is kept at `$0314` and `$0315`. The first of them must not be at an address that ends in `FF` (a fault of the 6502) |
| `JSR PLACE` | the same, but the way back is remembered on the stack |
| `RTS` | back, to behind the `JSR`. In the main program: the end |

```asm
START JSR LINE
      LDA #"*"
      JSR CHROUT
      LDA #13
      JSR CHROUT
      JMP LINE       ; ITS RTS ENDS THE PROGRAM
LINE  LDX #10
@1    LDA #"-"
      JSR CHROUT
      DEX
      BNE @1
      LDA #13
      JMP CHROUT
```
```text
----------
*
----------
```

`JMP` to a routine in place of `JSR` and `RTS` saves a byte and some time. A subroutine may change A, X, Y and the flags: say in a remark which.

## Bits

| | A becomes | For |
| --- | --- | --- |
| `AND` | the bits that are 1 in both | switching bits off: `AND #%11111110` |
| `ORA` | the bits that are 1 in one or both | switching bits on: `ORA #%00000001` |
| `EOR` | the bits that are 1 in only one | turning bits over: `EOR #%00000001` |
| `BIT` | (stays) | Z = 1 if A and the byte have no bit in common; N and V become the byte's bits 7 and 6 |

```asm
LDA #%1100
AND #%1010
TAX          ; %1000
LDA #%1100
ORA #%1010
TAY          ; %1110
LDA #%1100
EOR #%1010   ; %0110
BRK
```
```text
BRK AT $C00E IN 90
PC=C00E A=06 X=08 Y=0E S=F1 ..-.....
```

`BIT` is good for looking at a byte without losing A: `BIT $DC0D`, then `BMI`.

## Shifting

| | |
| --- | --- |
| `ASL` | each bit one place to the left, a 0 comes in, bit 7 goes to C: times 2 |
| `LSR` | each bit to the right, a 0 comes in, bit 0 goes to C: half, C is the rest |
| `ROL` `ROR` | the same, but the old C comes in: for numbers of several bytes |

In A (`ASL` or `ASL A`) or in the memory.

```asm
LDA #5
ASL
STA $FB      ; 10
ASL
ASL          ; 40
CLC
ADC $FB      ; 5 TIMES 10
LDX #9
STX $FC
LSR $FC      ; 4, AND C: 9 IS ODD
LDX $FC
BRK
```
```text
BRK AT $C012 IN 120
PC=C012 A=32 X=04 Y=00 S=F1 ..-....C
```

A number of two bytes times 2: `ASL NUM`, `ROL NUM+1`. Half: `LSR NUM+1`, `ROR NUM`.

## The stack

256 bytes at `$0100` to `$01FF`, like a pile of plates: what was put there last comes back first. `JSR` keeps its way back there.

| | |
| --- | --- |
| `PHA` `PLA` | A onto it, A from it |
| `PHP` `PLP` | the flags |

```asm
      LDA #"1"
      PHA
      LDA #"2"
      JSR CHROUT
      PLA
      JSR CHROUT
      RTS
```
```text
21
```

Take away as much as you put there before the `RTS`, or it returns to nowhere.

To keep X and Y: `TXA`, `PHA`, `TYA`, `PHA` ... `PLA`, `TAY`, `PLA`, `TAX`.

## Setting and clearing flags

| | |
| --- | --- |
| `CLC` `SEC` | C: 0, 1 |
| `CLV` | V: 0 |
| `CLD` `SED` | D: normal, decimal arithmetic |
| `CLI` `SEI` | I: interrupts on, off |

## Interrupts, BRK, NOP

60 times a second the C64 leaves your program for a moment, reads the keyboard and moves the clock on. That is an **interrupt**.

- `SEI` forbids it, `CLI` allows it again. Needed while you change the address at `CINV` (`$0314`) to a routine of your own.
- Your own routine ends with `JMP` to the address that was there before. `RTI` returns from an interrupt when you do everything yourself.
- `BRK` stops the program and shows where: [below](#brk-stop-here).
- `NOP` does nothing, for 2 cycles and one byte.

`RASTER.ASM` among the examples shows a whole interrupt routine.

## Numbers and sums

Wherever a number may stand, a sum may. It is worked out while assembling, not when the program runs.

| First | |
| --- | --- |
| `<` `>` `-` in front | the low byte, the high byte, the negative |
| `*` `/` `&` `^` `<<` `>>` | times, divided, and, either-or (EOR), shifted left, right |
| `+` `-` and the bar | plus, minus, or. The bar is SHIFT and `-` on the C64; text editors show it as the vertical bar |

Equals go from left to right; brackets, up to 6 inside each other. `*` in the place of a number is the address of this line: `JMP *` is an endless loop.

```asm
WIDTH = 40
LDA #2*(3+4)
LDX #WIDTH/8-1
LDY #<(TABLE+1)
BRK
*= $C0FF
TABLE .BYTE 0
```
```text
BRK AT $C006 IN 50
PC=C006 A=0E X=04 Y=00 S=F1 ..-...Z.
```

- **`<TABLE+1` is `(<TABLE)+1`**, as `<` goes first. For the low byte of the next address write `<(TABLE+1)`.
- A sum that begins with `(` is taken as an address to go through (`LDA ($FB),Y`). After `#` there is no such doubt.
- Divided means without the rest: `7/2` is 3.
- Too large for its place: `?MORE THAN A BYTE: USE < OR >`, `?MORE THAN 65535`. Negative numbers to -128 fit into a byte.

## Directives

Words that begin with a point are for the assembler, not for the processor.

### *= and .ORG

`*= $C000` or `.ORG $C000`: the following bytes belong there. Without it a program is at `$C000` (the C128: `$1300`). It may be used several times.

`BUFFER *= *+16` leaves 16 bytes free, without writing to them.

Names in it must have been given before: `?NAMES HERE MUST COME EARLIER`.

### Names for numbers

```
COUNT = 5
SCREEN = $0400
```

Give numbers names, and give the names at the top: then you change them in one place, and the zero page is known in time.

### .BYTE and .TEXT

Bytes, one after the other: numbers, sums and texts. `.BYT` and `.TEXT` are the same word.

```asm
      LDX #0
@1    LDA DATA,X
      JSR CHROUT
      INX
      CPX #5
      BNE @1
      RTS
DATA  .BYTE "HI",33,$21,66
```
```text
HI!!B
```

`13` is a new line, `147` clears the screen. There is no 0 after a text unless you write one. One character may begin a sum: `"A"+1`.

### .SCREEN

A text in **screen codes**, to be stored in the screen's memory at `$0400`. They are not the codes `CHROUT` takes: A is 1 there, and 65 here.

```asm
      LDX #4
@1    LDA TEXT,X
      STA SCREEN,X
      DEX
      BPL @1
      LDA SCREEN     ; H IS THE 8TH LETTER
      BRK
TEXT  .SCREEN "HELLO"
```
```text
BRK AT $C00E IN 70
PC=C00E A=08 X=FF Y=00 S=F1 ..-.....
```

### .WORD

Two bytes each, the low one first: addresses, and numbers up to 65535.

```asm
JMP (TABLE+2)
ONE LDA #"1"
JMP CHROUT
TWO LDA #"2"
JMP CHROUT
TABLE .WORD ONE,TWO
```
```text
2
```

### .RES

`.RES 16` puts 16 bytes of 0 there, `.RES 16,$EA` 16 bytes of `$EA`.

### .INCLUDE

`.INCLUDE "PARTS"` takes in the lines of `PARTS.ASM`, as if they were typed there. So routines you need often are written once.

<!-- file: PARTS -->
```asm
; SPACE: PRINTS X SPACES
SPACE LDA #32
@1    JSR CHROUT
      DEX
      BNE @1
      RTS
```

```asm
      LDA #"A"
      JSR CHROUT
      LDX #5
      JSR SPACE
      LDA #"B"
      JMP CHROUT
      .INCLUDE "PARTS"
```
```text
A     B
```

Up to 8 files; a file may take in others, 4 deep. An error in one is told with its line there: `IN 20 OF PARTS`.

## The C64's names

`CHROUT`, `BORDER`, `GETIN` need not be given. A name that is not in your program is looked up in `C64.SYM`, a table of 235 names on MASM64's disk, loaded when it is first needed. **A name you give yourself always wins.** `SYM *` lists them all; `SYM BORDER` tells one. The ones you will need first:

| Routines of the KERNAL | |
| --- | --- |
| `CHROUT` `$FFD2` | prints the character in A; A, X and Y stay |
| `GETIN` `$FFE4` | a key into A, 0 if none; X and Y change |
| `CHRIN` `$FFCF` | reads a line from the keyboard, one character at each call, to a 13 |
| `PLOT` `$FFF0` | C = 0: cursor to line X, column Y. C = 1: tells where it is |
| `STOP` `$FFE1` | Z = 1 if RUN/STOP is held |
| `RDTIM` `$FFDE` | the clock into A, X, Y, A being the fastest |
| `SETLFS` `$FFBA`, `SETNAM` `$FFBD`, `OPEN` `$FFC0`, `CHKIN` `$FFC6`, `CHKOUT` `$FFC9`, `READST` `$FFB7`, `CLRCHN` `$FFCC`, `CLOSE` `$FFC3`, `LOAD` `$FFD5`, `SAVE` `$FFD8` | files |

| Places | |
| --- | --- |
| `SCREEN` `$0400`, `COLRAM` `$D800` | the characters (screen codes) and their colours |
| `BORDER` `$D020`, `BGCOL0` `$D021`, `COLOR` `$0286` | colours of the border, the background, the text |
| `RASTER` `$D012` | the line of the picture that is being drawn |
| `SPENA` `$D015`, `SP0X` `$D000`, `SP0Y` `$D001`, `MSIGX` `$D010`, `SP0COL` `$D027`, `SPRPTR` `$07F8` | sprites: on, place, place above 255, colour, shape. `SP1X` ... `SP7X` and so on for the others |
| `SPSPCL` `$D01E`, `SPBGCL` `$D01F` | sprites that touched each other, the characters |
| `SIGVOL` `$D418`, `FRELO1` `$D400`, `FREHI1`, `VCREG1`, `ATDCY1`, `SUREL1` | the sound: volume; voice 1 with its pitch, wave, attack and decay, sustain and release. `2` and `3` for the other voices |
| `CIAPRA` `$DC00`, `CIAPRB` `$DC01` | joystick 2, joystick 1: bits 0 to 4 are up, down, left, right, fire; 0 means pressed |
| `TIME` `$A0` | the clock, 3 bytes; `TIME+2` counts 60 in a second |
| `NDX` `$C6`, `SFDX` `$CB` | keys waiting; the key held down |
| `CINV` `$0314` | the interrupt's address |
| `ZP_FREE` `$FB` | 4 bytes of the zero page no one uses |

```asm
LDA #0
STA BORDER
LDA BORDER
AND #15
TAX
LDY #<CHROUT
BRK
```
```text
BRK AT $C00D IN 70
PC=C00D A=00 X=00 Y=D2 S=F1 N.-.....
```

The whole list with remarks: [c64.names](../../../data/names/c64.names), [c128.names](../../../data/names/c128.names); about the tables: [NAMES.md](../NAMES.md).

## Running and making

The editor is the one in [EDITOR.md](EDITOR.md): `LIST`, `RENUM`, `LOAD`, `SAVE`, `DIR` and the keys. Files are `.ASM`, text without line numbers. What is different or more:

### RUN

Assembles and starts the program, at the first byte that was made; so put data at the end, not at the top. Before that it says how many lines there were and from where to where the program goes.

`RUN NAME` or `RUN $C005` starts somewhere else.

<!-- keys: RUN SECOND -->
```asm
START LDA #"1"
      JMP CHROUT
SECOND LDA #"2"
      JMP CHROUT
```
```text
ASSEMBLING... 4 LINES, $C000-$C009
1
READY.
RUN SECOND
ASSEMBLING... 4 LINES, $C000-$C009
2
```

- A program ends with `RTS`.
- **RUN/STOP** stops it and shows where. If it has switched interrupts off or hangs: **RUN/STOP + RESTORE**.
- Afterwards the interrupt, the screen's place and the files are put back in order. Sprites, colours and sound stay as the program left them.
- `RUN "NAME"` runs a program from the disk and comes back.

### MAKE

`MAKE "NAME"` writes the program to the disk instead of starting it.

- Without `*=` it is made for `$0801` and gets the BASIC line `10 SYS 2061` in front, so `LOAD` and `RUN` start it, and so do Bench and CLI.
- With `*=` it is written as it is, for that address: for `LOAD "NAME",8,1`. Holes between parts are filled with 0.
- It can make programs for places where `RUN` cannot put them, because MASM64 is there.

<!-- keys: MAKE "HI" | DIR * -->
```asm
LDA #"H"
JSR CHROUT
LDA #"I"
JMP CHROUT
```
```text
MAKE "HI"
ASSEMBLING... 4 LINES, $0801-$0816
...
1    "HI"               PRG
```

### SYM

The names after a `RUN`, with their values.

| | |
| --- | --- |
| `SYM` | those of your program (not the `@` ones), by value |
| `SYM NAME`, `SYM NAME+1` | one, yours or the C64's |
| `SYM *` | all of the C64's |
| `SYM "F"` | writes yours to the file `F.SYM`, for other programs |

<!-- keys: SYM | SYM BORDER -->
```asm
COUNT = 5
START LDX #COUNT
LOOP  DEX
      BNE LOOP
      RTS
```
```text
SYM
$0005 COUNT         $C000 START
$C002 LOOP

READY.
SYM BORDER
$D020
```

## The monitor

Commands of one letter, typed at `READY.` like the others. Addresses are in hex, with or without `$`, or a name. (A name that is also a hex number, such as `ADD`, is the number.)

### BRK: stop here

Put a `BRK` where you want to look. The program stops and shows its registers; it can go on from there with `Z` or `G`.

`PC=C00B A=07 X=2C Y=00 S=F1 ..-....C`: the next address, A, X, Y, the stack pointer, and the flags N V - B D I Z C, a dot for 0.

### M: memory

`M C000` shows 128 bytes, 8 in a row, and the characters they would be. `M C000 C0FF` shows a part. `M` alone goes on.

<!-- keys: M DATA DATA+15 | :C002 58 59 | M DATA DATA -->
```asm
START RTS
DATA  .BYTE "ABCDEFGH",1,2,3,4,5,6,7,8
```
```text
M DATA DATA+15
:C001 41 42 43 44 45 46 47 48 ABCDEFGH
:C009 01 02 03 04 05 06 07 08 ........

READY.
:C002 58 59
M DATA DATA
:C001 41 58 59 44 45 46 47 48 AXYDEFGH
```

To change bytes, go up to the row with the cursor, type over them, RETURN. Or type such a row yourself, `:C002 58 59`, with up to 8 bytes.

### D: disassemble

Shows the memory as instructions: 20 rows, or a part, `D C000 C0FF`. `D` alone goes on. Behind an address stands its name.

<!-- keys: D START $C007 -->
```asm
START LDA #"A"
      JSR CHROUT
      BEQ START
      RTS
```
```text
.C000  A9 41     LDA #$41
.C002  20 D2 FF  JSR $FFD2   ;CHROUT
.C005  F0 F9     BEQ $C000   ;START
.C007  60        RTS
```

Bytes that are no instruction are `???`. A row can be changed as well: type another instruction over it, RETURN.

### A: assemble a line

`A C100 LDA #1` puts one instruction there, at once. The next address comes by itself; RETURN alone ends it. This is for trying something, or mending a program in the memory. Numbers are as in the program: `$D020` in hex needs its `$` there, and names may be used.

<!-- keys: A C100 LDA #"X" | A C102 JMP CHROUT | | D C100 C104 | G C100 -->
```asm
RTS
```
```text
.C100  A9 58     LDA #$58
.C102  4C D2 FF  JMP $FFD2   ;CHROUT

READY.
G C100
X
```

### R: registers

Shows the registers of the stopped program again. `NO PROGRAM STOPPED` if there is none.

### Z: a step

Does one instruction, shows it, and the registers after it. Then RETURN for the next one. If no program was stopped, it begins with the one last run, from its start; `Z C000` begins there.

<!-- keys: Z START | Z | Z | Z -->
```asm
START LDX #2
@1    DEX
      BNE @1
      RTS
```
```text
.C000  A2 02     LDX #$02
PC=C002 A=00 X=02 Y=00 S=F3 ..-.....
Z
.C002  CA        DEX
PC=C003 A=00 X=01 Y=00 S=F3 ..-.....
Z
.C003  D0 FD     BNE $C002
PC=C002 A=00 X=01 Y=00 S=F3 ..-.....
Z
.C002  CA        DEX
PC=C003 A=00 X=00 Y=00 S=F3 ..-...Z.
```

A `JSR` into the KERNAL counts as one step. **The best way to learn assembler** is to write five lines and step through them with `Z`.

### G: go

The stopped program goes on at full speed. `G C000` starts at an address.

<!-- keys: G | R -->
```asm
      LDX #1
      BRK
      INX
      BRK
      RTS
```
```text
BRK AT $C002 IN 20
PC=C002 A=00 X=01 Y=00 S=F1 ..-.....

READY.
G
BRK AT $C004 IN 40
PC=C004 A=00 X=02 Y=00 S=F1 ..-.....
```

## Useful pieces

**Print a number** from 0 to 65535, without zeros in front. Takes X (low) and A (high):

```asm
      LDX #<1234
      LDA #>1234
      JSR NUMBER
      LDX #7
      LDA #0
NUMBER STX $FB
      STA $FC
      LDX #0         ; X: WHICH POWER OF TEN
      STX $FD        ; A DIGIT WAS PRINTED?
@NEXT LDY #"0"
@SUB  LDA $FB        ; AS OFTEN AS IT GOES
      SEC
      SBC LOW,X
      PHA
      LDA $FC
      SBC HIGH,X
      BCC @SHOW
      STA $FC
      PLA
      STA $FB
      INY
      BNE @SUB
@SHOW PLA
      CPY #"0"
      BNE @OUT
      CPX #4         ; THE LAST ONE ALWAYS
      BEQ @OUT
      LDA $FD
      BEQ @SKIP
@OUT  TYA
      STA $FD
      JSR CHROUT
@SKIP INX
      CPX #5
      BNE @NEXT
      LDA #13
      JMP CHROUT
LOW   .BYTE <10000,<1000,<100,<10,1
HIGH  .BYTE >10000,>1000,>100,>10,0
```
```text
1234
7
```

**Print a byte in hex**:

```asm
      LDA #$C5
BYTE  PHA
      LSR
      LSR
      LSR
      LSR
      JSR @ONE
      PLA
      AND #15
@ONE  CMP #10
      BCC @NUM
      ADC #6         ; AND THE CARRY: 7, TO THE LETTERS
@NUM  ADC #"0"
      JMP CHROUT
```
```text
C5
```

**Put the cursor somewhere**, line 5, column 10:

```
      LDX #5
      LDY #10
      CLC
      JSR PLOT
```

**Wait** for a second:

```asm
      LDX #60
@1    LDA TIME+2     ; IT CHANGES 60 TIMES A SECOND
@2    CMP TIME+2
      BEQ @2
      DEX
      BNE @1
      LDA #"!"
      JMP CHROUT
```
```text
!
```

**Wait for a key**:

```
@1    JSR GETIN
      BEQ @1
```

**Fill the screen** (1000 bytes, more than X can count: four parts at once):

```asm
      LDX #0
      LDA #81        ; A BALL
@1    STA SCREEN,X
      STA SCREEN+250,X
      STA SCREEN+500,X
      STA SCREEN+750,X
      INX
      CPX #250
      BNE @1
      LDY SCREEN+999
      BRK
```
```text
BRK AT $C018 IN 110
PC=C018 A=51 X=FA Y=51 S=F1 ..-....C
```

More whole programs are among the examples: HELLO, COLOURS, RASTER (an interrupt), TUNE (sound), SPRITE (a joystick), HEX (a command for CLI).

## Error messages

All mistakes are shown in one go, ten at most, each with its line. `LIST 20`, correct, RUN again.

```asm
      LDA #300
      STA NOWHERE
LOOP  INX
LOOP  DEX
      STA #5
```
```text
?MORE THAN A BYTE: USE < OR > IN 10
?NO SUCH NAME: NOWHERE IN 20
?NAME TWICE: LOOP IN 40
?NOT WITH THIS INSTRUCTION IN 50
4 ERRORS
```

| Names | Means |
| --- | --- |
| NO SUCH NAME: FOO | not in the program, nor among the C64's |
| NAME TWICE: FOO | the second one; the first counts |
| NAME TOO LONG: FOO | over 16 characters, over 13 after an `@` |
| A NAME STARTS WITH A LETTER | |
| A IS THE REGISTER | `A` cannot be a name |
| AN INSTRUCTION'S NAME: INC | nor can this |
| A NAME IS MISSING AFTER THE @ | |
| NAMES HERE MUST COME EARLIER | in `*=` and `.RES`: give the name above it |
| NOT KNOWN YET: FOO | `B = C` above a `C = D` above `D = 5`: turn them round |
| NAMES GIVEN TOO LATE FOR: FOO | the size of a line changed when a name below it became known; give that name first |
| TOO MANY NAMES | see [Limits](#limits) |

| The line | Means |
| --- | --- |
| NO INSTRUCTION; A LABEL NEEDS A : AFTER | three letters alone on a line, and no instruction |
| NOT AN INSTRUCTION: FOO | there is something after it, and it is neither an instruction nor a name's line |
| NO SUCH WORD: .FOO | a [directive](#directives) it does not know |
| NOT WITH THIS INSTRUCTION | this addressing form does not exist: [the table](#all-the-instructions-a-to-z) |
| AN ADDRESS IS MISSING | `LDA` alone |
| A NUMBER OR A NAME IS MISSING | |
| X OR Y IS MISSING | after a comma |
| (ADDRESS,X) OR (ADDRESS),Y ONLY | `LDA ($FB),X` does not exist |
| ) IS MISSING, TOO MANY BRACKETS | |
| A QUOTE IS MISSING | |
| TOO MUCH ON THE LINE | more than one instruction, or a `;` forgotten |
| WHAT IS THIS? | a character that belongs nowhere |

| Numbers | Means |
| --- | --- |
| MORE THAN A BYTE: USE < OR > | over 255 where a byte goes |
| MORE THAN 65535 | |
| MUST BE 0 TO 255 (ZERO PAGE) | `($1234),Y`, `STX $1234,Y` |
| TOO FAR FOR A BRANCH (127) | [use JMP](#jumping-on-a-condition) |
| NUMBER TOO BIG, NOT A NUMBER | `$12345`; `12AB` without its `$` |
| DIVISION BY ZERO | |

| Files and memory | Means |
| --- | --- |
| CANNOT READ: PARTS | an `.INCLUDE` that is not on the disk |
| TOO MANY .INCLUDES | over 8, over 4 deep, or a file that takes in itself |
| NO ROOM FOR: PARTS | |
| MEMORY IN USE: $0900 | `RUN` cannot put the program there; the free places are shown below it. `MAKE` can |
| ITS PARTS ARE TOO FAR APART | `MAKE`: two `*=` with too much between them |
| MASM64 IS THERE | `A` would write over MASM64 |
| NO BYTES | there is nothing in the program to run |

And these are no errors: `NO PROGRAM STOPPED`, `NOTHING TO STEP: RUN FIRST`, `NO NAMES: RUN FIRST`, `THE PROGRAM'S END` (after the last `Z`). `C64.SYM (C64 NAMES): NOT ON DRIVE 8`: the disk with MASM64 is not in the drive it was started from.

## Where programs may be

| C64 | |
| --- | --- |
| `$C000` to `$CBFF` | 3 KB, always free |
| behind your source, to `$BF00` less the names | `MEMORY IN USE` shows the exact places |
| `$02A7` to `$02FF` | a sprite at `$02C0` |
| `$FB` to `$FE`, `$02` to `$8F` | the zero page, while your program runs; they do not keep from one `RUN` to the next |
| `$CC00` to `$CFFF` | run64's: never |

BASIC's ROM is switched out while a program runs, the KERNAL is there. Routines of BASIC such as `LINPRT` need `LDA #$37`, `STA 1` first, and your program below `$A000` or at `$C000`; put `$36` back after it. A program that `MAKE` wrote, started from BASIC, has BASIC's ROM in.

## Limits

| | C64 | C128 |
| --- | --- | --- |
| source with its `.INCLUDE`s | 19,539 characters | 21,168 |
| names | about 500; about 370 with `C64.SYM` in the memory | thousands |
| a name | 16 characters; 13 after `@` | the same |
| a line | 80 characters | 80 |
| `.INCLUDE` | 8 files, 4 deep | the same |
| brackets inside each other | 6 | 6 |
| errors shown | 10 | 10 |

## The C64 and the C128

`MASM128` runs in the C128's own mode, in 40 or 80 columns. The language and the commands are the same.

- Without `*=` a program goes to `$1300`, and has to `$1BFF`. Also free: `$0C00` to `$0FFF` (a sprite at `$0E00`, `SPRITES`), and the memory behind the source to `$BEFF`. At `$C000` is the KERNAL.
- `MAKE` without `*=` makes it for `$1C01`, with `10 SYS 7181` in front.
- The names come from `C128.SYM`, 285 of them: the same names with the C128's addresses (`COLOR` is `$F1`, `NDX` `$D0`), and its own: `MMU_CR`, `D8502`, `GRAPHM`, `MODE80`, `CLKRATE`, `VDCADR`, `SETBNK`, `JSRFAR`, `PRIMM` ... Not there are `LINPRT`, `KEY`, `CHRGET` and a few more.
- BASIC's interrupt moves sprites and sets the screen. A program that moves sprites clears bit 0 of `INIT_STA` first; one with its own raster lines stores 255 in `GRAPHM`.

## What it does not do

- The 6510's unofficial instructions (`LAX`, `SAX` ...), and those of the 65C02 (`STZ`, `BRA` ...): `D` shows them as `???`.
- Macros, `.IF`, repeated lines, object files and a linker; `.INCLUDE` is what there is.
- Breakpoints in the monitor: put a `BRK` into the source, or type one with `:`. No searching, filling or copying of memory, no saving from the monitor.

[ASSEMBLER.md](../ASSEMBLER.md) compares it with other assemblers.
