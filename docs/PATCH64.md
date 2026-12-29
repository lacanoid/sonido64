# PATCH64: the ROMs in RAM, patched (steps 1 and 2 built; 0.03, release 0.86)

The user (2026-12-25): "it copies ROMs to underlying RAM and patches them ... patched system also survives system reset and comes up patched already. this is great. what we would like now is to improve patch64 command", with patch files "loaded in turn (with load so it's fast) and applied", "compact", in a "REMX like format", and genpatch, which "would compare ROM and RAM and construct a patch file".

The first run64's `patch64` (`tools/patch64.s`) copies BASIC and the KERNAL to the RAM under them, switches `$01` to it, and patches: the reset's `$01` value, RAMTAS's top of memory, the colours, lower case, LOAD's device, one character of the start message, the prompt (`RUN64.`). All fixed in the program. Ours has none of these built in: each is a patch file.

## The command

`PATCH64 [NAME ...] [/L] [/R] [/C] [/G NAME] [/F]`

| Form | Does |
| --- | --- |
| `PATCH64 COLOURS PROMPT GERMAN` | the ROMs copied to RAM (unless they are there already), each `.PATCH` loaded with LOAD and applied in turn, then the machine started from the RAM. All are read and checked first: an error, and nothing has changed |
| `/C` | the copy alone, no patch: to change by `POKE` |
| `PATCH64` | what is patched: each range that differs from the ROM; then the patches there are |
| `/L` | **the patches there are** (0.03), each with what it is: those of the current folder, then home's `PATCHES` |
| `/G NAME "TEXT"` | **genpatch**: RAM compared with the ROM, the differences saved as `NAME.PATCH`; TEXT what it is |
| `/L NAME` | what a patch file does, nothing applied |
| `/R` | the ROMs again |
| `/F` | apply a patch though the ROM is not the one it was made for, or an entry point changes |

Run64 in a folder of a big drive: a patch not in the current folder is looked for in home's `PATCHES`.

From BASIC (a patched machine has no shell), `RUN` shows what is patched and asks for the rest of the line: `PATCHES? /G MINE`.

genpatch is an option, not a program: it shares the copying, the compare and the format, so it costs about 0.5 KB. Patches can thus be made by hand: `POKE` the RAM (or assemble there), try it, `PATCH64 /G NAME`.

## The patch file (`NAME.PATCH`)

A BASIC-format PRG at $0801 of [REMX lines](RESOURCES.md#the-line-format-remx), so one LOAD brings it in, `LIST` shows it, and BASIC's screen editor, CEDIT and txed64 edit it.

```
0 PRINT"RUN64 RESOURCE":END
1 REMX ?THE PROMPT SAYS RUN64.
2 REMX !A000=3F2C,E000=91D0
41848 REMX "RUN64."
58483 REMX $930D"    **** MY SYSTEM ****"
```

- **The line number is the address** (41848 = $A378). BASIC's lines end at 63999 ($F9FF), so $FA00-$FFFF is written less $8000 (31232-32767: no other patch has an address there). Lines 0-9 are the head.
- **The text** is runs, one after another: `"..."` characters as they are; `$0D0A` bytes in hex; `*40,AA` a byte repeated. In quotes a backslash escapes: `\"` a quote, `\\` itself, and `\Y` a letter with bit 7 set (`"READ\Y"`: BASIC's keywords and the KERNAL's messages end so).
- **`REMX %`** a packed line, for big patches: raw bytes, with $01 before a byte that a line cannot hold ($00, $01, sent as the byte + $40). About 3% over the bytes themselves; hex would double them. genpatch writes text where a run is letters, packed lines when a run is longer than 32 bytes. A whole new BASIC (8 KB) is about 34 blocks.
- **Two differences up to 8 bytes apart** are written as one line: a line costs 9 bytes.
- **`?`** what the patch is, for people. The first such line, at most 28 characters, is what `/L` lists; `/L NAME` shows them all.
- **`!`** the sums of the ROMs it was made for. Another ROM (JiffyDOS, KERNAL 2, an SX-64) stops it before a byte is written, unless `/F`; a BASIC-only patch names only BASIC's sum and so works on any KERNAL. Any other address before the `=` gives the bytes the ROM must have there (`!E535=0E,ECD9=0E06`): so a small patch works on JiffyDOS too, where it left those bytes alone. The sum is the 8 KB's bytes added up, 16 bits; genpatch writes sums, our own patches bytes.

A patch that writes over one of our entry points (below) is refused too, unless the bytes there are the same.

## Memory and the reset

- **`$01`'s bits 0-2 = %101**: both ROMs out, the I/O in. The patched KERNAL's reset sets the same value (IOINIT's, $FDD6), so `SYS 64738` comes up patched, as the old one did.
- **The reset button** resets the 6510's port too, so the real ROM starts, and its IOINIT puts the ROMs in. It does test for `CBM80` at $8004 first. So surviving it needs the stub KICK64 already has (`common/cartstub.inc`, [CARTRIDGE.md](CARTRIDGE.md)): a mark and a sum checked, the RAM switched in, then the patched KERNAL's own reset. It costs BASIC its memory above $8000 (30719 bytes free, not 38911), so it is a patch of its own, `STAY.PATCH`; with KICK64 in the cartridge port it costs nothing.
- **RAMTAS** must stop at $A000 (it takes the RAM it finds there for BASIC's): always patched, with a loop that tests a byte a page. A KERNAL whose reset differs at $FDD6 or $FD6C-$FD87 is not patched at all: `?KERNAL'S RESET NOT KNOWN` (JiffyDOS: to be seen on the user's machine).
- **A shell or a program of ours started on a patched machine** puts the ROMs back first (the shells' starts, `sys_init`, xdos64).
- **xdos64's library is in the same RAM** ($E000-$EF7B), and txed64, MIDIPLAY and CHOOSE use the RAM under BASIC. So a patched machine and xdos64 exclude each other at any one moment:
  - without an REU: PATCH64 says that xdos64 goes, and Bench, CLI and imon run on without it, as they do today; a program that needs that RAM takes it, and the ROMs are back after it;
  - with an REU (step 4): the 16 KB kept there; the launcher puts the patched ROMs back when BASIC gets control, xdos64's library when a shell does.

## Where patches can go

Checked in the ROM images (901226-01, 901227-03): every JSR and JMP into each area from outside it.

| Area | Bytes | Free when | Watch |
| --- | --- | --- | --- |
| $BF53-$BF70 | 30 | always (unused, $AA) | |
| $E4B7-$E4D2 | 28 | always (unused, $AA) | |
| **tape**, $F72C-$FB8D | 1122 | no datassette | OPEN, CLOSE, LOAD, SAVE, CHRIN and CHROUT jump in for device 1: `NOTAPE.PATCH` makes those ILLEGAL DEVICE NUMBER |
| tape, $FB97-$FCD0 | 314 | as above | **not** $FB8E-$FB96 and $FCD1-$FCE1: SAVE's pointer, used for the drives too |
| **RS-232**, $EEBB-$F0A3 | 489 | no RS-232 | device 2 cut off the same way; **not** $F0A4-$F0BC: the wait before every serial bus transfer |
| RS-232, $FE72-$FEBB, $FEC2-$FF42 | 203 | as above | the NMI's exit at $FEBC stays |
| the messages, $F0BD-$F12A | 110 | their texts, by length | |

About 2.2 KB in all with the stock KERNAL. **JiffyDOS has its own code where the tape's was**, so on the user's machine only the RS-232 area and the unused bytes could be free, and its image is still to be checked there: PATCH64 without a name lists what it finds.

**The low RAM** freed with them: the tape buffer $033C-$03FB (our launcher's, already), the RS-232 variables $0293-$02A1, and in the zero page $A7-$AB and $B4-$B6.

## The entry points that stay

The jump table $FF81-$FFF3 is official. **Semi-official: every ROM routine our programs call**, the ones `common/rom.inc` names, each with its unit in [ROM.md](ROM.md#by-unit). Inside a routine a patch may do as it likes; the address, what goes in and what comes out stay. The languages' programs call the KERNAL's table only.

`rom.inc` and `sys.inc` are grouped by functional unit since 0.84: the KERNAL's by its source files (as in [cbmsrc](https://github.com/mist64/cbmsrc)), BASIC's by the parts of its source, with the KERNAL ROM's BASIC part in units of its own; each with its addresses and the RAM that is its own.

## The first patch files

| File | Changes |
| --- | --- |
| `COLOURS` | the screen, border and text colours, lower case |
| `PROMPT`, `BANNER` | READY., the start message |
| `DEVICE8` | LOAD and SAVE without `,8` |
| `NOTAPE`, `NORS232` | the areas above made free, their devices refused |
| `KEYS` | needs NOTAPE: function keys in BASIC, C= + letter commands |
| `KEYREPEAT` | every key repeats, the cursor faster (built, 0.86) |
| `STATUS` | `@` shows the drive's status, in a program too (built, 0.86): 58 bytes, all of the two unused places ($BF53, $E4B7), so not beside another patch that uses them |
| `STAY` | the reset button survived |
| `GERMAN` (an example) | BASIC's messages in another language; the keywords the same way |

## In order

| Step | What |
| --- | --- |
| 1 (built) | PATCH64: the copy, `.PATCH` read and applied, the check, `/R`, `/L`; COLOURS, PROMPT, BANNER, DEVICE8; `tools/patfile.py` makes and checks the files on the PC |
| 2 (built) | `/G`, packed lines; PATCH64 without a name lists the changes |
| 3 | NOTAPE, NORS232, KEYS, STAY; the bytes used of each free area |
| 4 | later, if missed: with an REU, beside xdos64, switched by the launcher |

## Decided (the user, 2026-12-25)

- **The extension**: `.PATCH` (names of at most 10 letters, the disk's 16 in all).
- **Plain patched BASIC first**: a patched machine is a BASIC machine, without xdos64. Step 4 (beside xdos64, with an REU) only if that turns out to be missed.
