# Glyphs: the character sets compared

The symbols an interface needs, by what they are for, and where each character set has them, with the characters themselves: the pictures are drawn from the fonts (chars14_mac from `data/fonts/chars14_mac.bin`, the PETSCII sets from the C64's character ROM, 901225-01) by `tools/glyphs.py` (`make glyphs`), as our programs show them: black ink on white paper. MouseText has the codes only (its font is not in the repository). The principles and the symbolic names are in [GUI.md](GUI.md), Glyphs.

The five sets:

- **ASCII**: printable characters $20-$7E only.
- **PETSCII graphics**: the C64's upper case and graphics set (the ROM's first set). Screen codes, not PETSCII codes. Our programs show them reversed ($80 + code), because chars14_mac's colours work that way (Fonts, above).
- **PETSCII text**: the C64's lower and upper case set (the second set). Screen codes $41-$5A become the upper-case letters there, so the graphics at those codes (●, ○, ♦, the card suits, the rounded corners) are lost; $5E, $5F, $69 and $7A differ.
- **chars14_mac**: our font ([FONT.md](FONT.md)); its pieces $00-$3F, $DB-$DF, and $E0-$FF where the program draws its own.
- **MouseText**: the Apple IIc's and enhanced IIe's 32 interface characters, at $40-$5F of the alternate character set (in place of the inverse upper-case letters; [Wikipedia](https://en.wikipedia.org/wiki/MouseText)). The names here are those of the Unicode characters they map to (Unicode 13, Symbols for Legacy Computing); the page itself names few of them.

"—" means the set does not have one.

## Arrows and keys

| Name | Function | ASCII | PETSCII graphics | PETSCII text | chars14_mac | MouseText |
| --- | --- | --- | --- | --- | --- | --- |
| `CH_UP` | arrow up, scrolling up | `^` | ↑ ![](img/glyphs/pg-1E.png) $1E | ↑ ![](img/glyphs/pt-1E.png) $1E | ![](img/glyphs/c14-05.png) $05 | ↑ $4B |
| `CH_DOWN` | arrow down | `v` | — | — | ![](img/glyphs/c14-06.png) $06 | ↓ $4A |
| `CH_LEFT` | arrow left, back, parent | `<` | ← ![](img/glyphs/pg-1F.png) $1F | ← ![](img/glyphs/pt-1F.png) $1F | — | ← $48 |
| `CH_RIGHT` | arrow right, into, next | `>` | — | — | — | → $55 |
| `CH_UPDOWN` | up/down arrow (a value to change) | — | — | — | ![](img/glyphs/c14-0F.png) $0F | — |
| `CH_RETURN` | the RETURN key ↵ | — | — | — | — | ↵ $4D |
| `CH_RETURN_INV` | the RETURN key, inverse | — | — | — | — | $46 (IIGS) |
| `CH_CMD` | the command key | — | — | — | ⌘ ![](img/glyphs/c14-14.png) $14 | open apple $41, closed apple $40 |
| `CH_POINTER` | the mouse pointer | — | — | — | — (a sprite) | $42 |
| `CH_BUSY` | busy, wait (an hourglass) | — | — | — | — | ⌛ $43 |

## Controls

| Name | Function | ASCII | PETSCII graphics | PETSCII text | chars14_mac | MouseText |
| --- | --- | --- | --- | --- | --- | --- |
| `CH_BOX` | check box, off | `[ ]` | — (☐ from └┘┌┐ in 2 cells) | — | ![](img/glyphs/c14-34.png) $34 | — |
| `CH_BOX_ON` | check box, on | `[X]` | — | — | ![](img/glyphs/c14-35.png) $35 | — |
| `CH_CHECK` | check mark ✓ | — | — | ✓ ![](img/glyphs/pt-7A.png) $7A | ![](img/glyphs/c14-37.png) $37 | ✓ $44 |
| `CH_CHECK_INV` | check mark, inverse | — | — | — | — | $45 |
| `CH_RADIO` | radio button, off | `( )` | ○ ![](img/glyphs/pg-57.png) $57 | — | ![](img/glyphs/c14-38.png) $38 | — |
| `CH_RADIO_ON` | radio button, on | `(*)` | ● ![](img/glyphs/pg-51.png) $51 | — | ![](img/glyphs/c14-39.png) $39 | ◆ $5B |
| `CH_CLOSE` | close box | `x` | ╳ ![](img/glyphs/pg-56.png) $56 (mb64m) | — | ![](img/glyphs/c14-34.png) $34 | — |
| `CH_ZOOM` | zoom box (a window in a box) | — | — | — | ![](img/glyphs/c14-0E.png) $0E | — |
| `CH_GROW` | grow box (bottom right) | — | — | — | ![](img/glyphs/c14-2B.png) $2B | — |
| `CH_MOVE` | move (a cross of arrows) | — | ┼ ![](img/glyphs/pg-5B.png) $5B | ┼ ![](img/glyphs/pt-5B.png) $5B | — | $5D |
| `CH_BTN_L`, `CH_BTN_R` | a button's rounded ends | `<` `>` | ╭╰ / ╮╯ ![](img/glyphs/pg-55.png) $55 ![](img/glyphs/pg-4A.png) $4A / ![](img/glyphs/pg-49.png) $49 ![](img/glyphs/pg-4B.png) $4B (two half-height) | — | ![](img/glyphs/c14-30.png) $30 / — | — |

## Scroll bars

| Name | Function | ASCII | PETSCII graphics | PETSCII text | chars14_mac | MouseText |
| --- | --- | --- | --- | --- | --- | --- |
| `CH_SB_UP`, `CH_SB_DOWN` | scroll arrow with the bar's edge | — | — | — | (`CH_UP`, `CH_DOWN`) | $52, $51 |
| `CH_SB_LEFT`, `CH_SB_RIGHT` | scroll arrow left/right, with the edges | — | — | — | — | $4F, $50 |
| `CH_SB_TRACK` | the bar's track (grey) | `:` | ▒ ![](img/glyphs/pg-66.png) $66 | ▒ ![](img/glyphs/pt-66.png) $66 | ![](img/glyphs/c14-1C.png) $1C | checker $57 |
| `CH_SB_THUMB` | the bar's thumb | `#` | reversed space ![](img/glyphs/pg-A0.png) $A0 | ![](img/glyphs/pt-A0.png) $A0 | ![](img/glyphs/c14-1B.png) $1B | inverse checker $56 |

## Lines, frames, windows

| Name | Function | ASCII | PETSCII graphics | PETSCII text | chars14_mac | MouseText |
| --- | --- | --- | --- | --- | --- | --- |
| `CH_HLINE` | line across the middle | `-` | ─ ![](img/glyphs/pg-40.png) $40 / ![](img/glyphs/pg-43.png) $43 | ─ ![](img/glyphs/pt-40.png) $40 | ![](img/glyphs/c14-3A.png) $3A | $53 |
| `CH_VLINE` | line down the middle (`CH_VLINE` now: the left edge) | `\|` | │ ![](img/glyphs/pg-42.png) $42 / ![](img/glyphs/pg-5D.png) $5D | │ ![](img/glyphs/pt-5D.png) $5D | ![](img/glyphs/c14-25.png) $25 | — |
| `CH_EDGE_T`, `CH_EDGE_B` | a cell's top / bottom edge | — | ▔ ![](img/glyphs/pg-63.png) $63, ▁ ![](img/glyphs/pg-64.png) $64 | ▔ ![](img/glyphs/pt-63.png) $63, ▁ ![](img/glyphs/pt-64.png) $64 | frame pieces ![](img/glyphs/c14-07.png) ![](img/glyphs/c14-08.png) ![](img/glyphs/c14-09.png) ![](img/glyphs/c14-0A.png) ![](img/glyphs/c14-0B.png) ![](img/glyphs/c14-0C.png) $07-$0C, $15-$2D | $4C, — |
| `CH_EDGE_L`, `CH_EDGE_R` | a cell's left / right edge | — | ▏ ![](img/glyphs/pg-65.png) $65, ▕ ![](img/glyphs/pg-67.png) $67 | ▏ ![](img/glyphs/pt-65.png) $65, ▕ ![](img/glyphs/pt-67.png) $67 | frame pieces | ▏ $5F, ▕ $5A |
| `CH_EDGE_TB` | top and bottom edges (a bar between) | `=` | — | — | — | $5C |
| `CH_CORNER_TL` … `_BR` | square corners ┌ ┐ └ ┘ | `+` | ![](img/glyphs/pg-70.png) $70 ![](img/glyphs/pg-6E.png) $6E ![](img/glyphs/pg-6D.png) $6D ![](img/glyphs/pg-7D.png) $7D | ![](img/glyphs/pt-70.png) $70 ![](img/glyphs/pt-6E.png) $6E ![](img/glyphs/pt-6D.png) $6D ![](img/glyphs/pt-7D.png) $7D | frame pieces | └ $54 (left and lower) |
| `CH_ROUND_TL` … `_BR` | rounded corners ╭ ╮ ╰ ╯ | — | ![](img/glyphs/pg-55.png) $55 ![](img/glyphs/pg-49.png) $49 ![](img/glyphs/pg-4A.png) $4A ![](img/glyphs/pg-4B.png) $4B | — | ![](img/glyphs/c14-DB.png) ![](img/glyphs/c14-DC.png) ![](img/glyphs/c14-DD.png) $DB-$DD, ![](img/glyphs/c14-DF.png) $DF | — |
| `CH_TEE_*`, `CH_CROSS` | ├ ┤ ┬ ┴ ┼ | `+` | ![](img/glyphs/pg-6B.png) $6B ![](img/glyphs/pg-73.png) $73 ![](img/glyphs/pg-72.png) $72 ![](img/glyphs/pg-71.png) $71 ![](img/glyphs/pg-5B.png) $5B | the same | — | — |
| `CH_STRIPES` | the title bar's stripes | `=` | — (`=` ![](img/glyphs/pg-3D.png) $3D) | — | ![](img/glyphs/c14-32.png) $32 (![](img/glyphs/c14-31.png) $31, ![](img/glyphs/c14-33.png) $33 others) | $47 (IIGS) |
| `CH_WINDOWS` | windows, overlapping | — | — | — | ![](img/glyphs/c14-36.png) $36 | — |
| `CH_RULE_TEXT` | text with a line above (a menu bar) | — | — | — | $40-$7F | — |

## Fills

| Name | Function | ASCII | PETSCII graphics | PETSCII text | chars14_mac | MouseText |
| --- | --- | --- | --- | --- | --- | --- |
| `CH_SOLID` | solid block | `#` | reversed space ![](img/glyphs/pg-A0.png) $A0 | ![](img/glyphs/pt-A0.png) $A0 | ![](img/glyphs/c14-00.png) $00 | ▉ $4E (7/8) |
| `CH_GREY` | grey, 50% | `:` | ▒ ![](img/glyphs/pg-66.png) $66 | ▒ ![](img/glyphs/pt-66.png) $66 | ![](img/glyphs/c14-01.png) ![](img/glyphs/c14-02.png) ![](img/glyphs/c14-03.png) ![](img/glyphs/c14-04.png) $01-$04 (four patterns) | checker $57, inverse $56 |
| `CH_GREY_HALF` | grey, half the cell | — | ![](img/glyphs/pg-5C.png) $5C (left), ![](img/glyphs/pg-68.png) $68 (bottom) | ![](img/glyphs/pt-5C.png) $5C, ![](img/glyphs/pt-68.png) $68 | — | — |
| `CH_DIAG` | diagonal stripes | `/` | ◤ ![](img/glyphs/pg-69.png) $69, ◥ ![](img/glyphs/pg-5F.png) $5F | ▨ ![](img/glyphs/pt-5F.png) $5F, ![](img/glyphs/pt-69.png) $69 | — | — |
| `CH_LINES` | line patterns | `=` | — | — | ![](img/glyphs/c14-2C.png) $2C, ![](img/glyphs/c14-31.png) ![](img/glyphs/c14-32.png) ![](img/glyphs/c14-33.png) $31-$33 | — |

## Objects and text

| Name | Function | ASCII | PETSCII graphics | PETSCII text | chars14_mac | MouseText |
| --- | --- | --- | --- | --- | --- | --- |
| `CH_FOLDER` | a folder (directory) | `/` | — (mb64m: ♦ ![](img/glyphs/pg-5A.png) $5A) | — | ![](img/glyphs/c14-0D.png) $0D | $58 + $59 (two cells) |
| `CH_PROG` | a program | `*` | — (mb64m: ● ![](img/glyphs/pg-51.png) $51) | — | ![](img/glyphs/c14-0E.png) $0E (a window) | — |
| `CH_DOC` | a document | — | — (mb64m: ○ ![](img/glyphs/pg-57.png) $57) | — | — (Minibench draws ![](img/glyphs/c14-E0.png) $E0) | — |
| `CH_DISK` | a disk, a disk image | — | — (mb64m: ▒ ![](img/glyphs/pg-66.png) $66) | — | — (Minibench draws ![](img/glyphs/c14-E1.png) $E1) | — |
| `CH_DIAMOND` | a diamond (a bullet) | — | ♦ ![](img/glyphs/pg-5A.png) $5A | — | — | ◆ $5B |
| `CH_BULLET` | a dot (a bullet) | `*` | ● ![](img/glyphs/pg-51.png) $51 | — | — | — |
| `CH_ELLIPSIS` | ellipsis … | `...` | — | — | ![](img/glyphs/c14-3B.png) $3B, ![](img/glyphs/c14-DE.png) $DE | … $49 |
| `CH_LOGO` | the system's logo | — | — | — | ![](img/glyphs/c14-3C.png) ![](img/glyphs/c14-3D.png) ![](img/glyphs/c14-3E.png) ![](img/glyphs/c14-3F.png) $3C-$3F (four cells) | apples $40, $41 |
| `CH_POUND`, `CH_PI` | £, π | — | £ ![](img/glyphs/pg-1C.png) $1C, π ![](img/glyphs/pg-5E.png) $5E | £ ![](img/glyphs/pt-1C.png) $1C | — | — |
| `CH_SUITS` | ♠ ♥ ♣ ♦ | — | ![](img/glyphs/pg-41.png) $41 ![](img/glyphs/pg-53.png) $53 ![](img/glyphs/pg-58.png) $58 ![](img/glyphs/pg-5A.png) $5A | — | — | — |
| `CH_RUNNER` | a running man (IIc only, dropped) | — | — | — | — | $46 + $47 |
| — | lower-case letters | yes | — | yes | yes ($C1-$DA) | (the Apple's own) |
| — | reverse video | — | $80-$FF | $80-$FF | — (paper colour instead) | inverse text |

## What is missing where

- **No set has everything.** A down arrow, a right arrow, a check mark, a folder and a document are what a file chooser or a dialog needs most; the ROM graphics set has none of them, the text set only the check mark.
- **chars14_mac** lacks: left and right arrows, RETURN, a busy sign, scroll arrows for left and right, a document and a disk (Minibench draws its own into $E0-$E1), a diamond or bullet. Its spare codes $E0-$FF (32) are the place for them.
- **MouseText** lacks check boxes and radio buttons (it has the check mark), corners other than └, a close box and window pieces: Apple IIe programs drew windows from its edge pieces and inverse text.
- **PETSCII graphics** has the frames (square and rounded corners, tees, edges, quarter blocks) and fills, the ball and circle for radio buttons, but no arrows except ↑ and ←, no check mark, no folder.
- **PETSCII text** keeps the frames, square corners and fills, gains ✓, and loses ●, ○, ♦ and the rounded corners: the ROM-font builds that show lower case need other stand-ins for radio buttons and icons (`( )`, `(*)`, `/`).
- **ASCII** stand-ins (the ASCII column) are for a build with no graphics at all, and for files.
