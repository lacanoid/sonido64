# Glyphs: the character sets compared

The symbols an interface needs, by what they are for, and where each character set has them, with the characters themselves: the pictures are drawn from the fonts (chars14_mac from `data/fonts/chars14_mac.bin`, the PETSCII sets from the C64's character ROM, 901225-01) by `tools/glyphs.py` (`make glyphs`), as our programs show them: black ink on white paper. MouseText has the codes only (its font is not in the repository). The principles and the symbolic names are in [GUI.md](GUI.md), Glyphs.

The eight sets:

- **ASCII**: printable characters $20-$7E only.
- **PETSCII graphics**: the C64's upper case and graphics set (the ROM's first set). Screen codes, not PETSCII codes. Our programs show them reversed ($80 + code), because chars14_mac's colours work that way (Fonts, above).
- **PETSCII text**: the C64's lower and upper case set (the second set). Screen codes $41-$5A become the upper-case letters there, so the graphics at those codes (●, ○, ♦, the card suits, the rounded corners) are lost; $5E, $5F, $69 and $7A differ.
- **chars14_mac**: our font ([FONT.md](FONT.md)); its pieces $00-$3F, $DB-$DF, $E8-$EB (thin rounded corners), and $E0-$FF where the program draws its own.
- **MouseText**: the Apple IIc's and enhanced IIe's 32 interface characters, at $40-$5F of the alternate character set (in place of the inverse upper-case letters; [Wikipedia](https://en.wikipedia.org/wiki/MouseText)). The names here are those of the Unicode characters they map to (Unicode 13, Symbols for Legacy Computing); the page itself names few of them.

- **IBM PC (CP437)**: the IBM PC's character set, in its text modes and in MS-DOS ([Wikipedia](https://en.wikipedia.org/wiki/Code_page_437)). Its symbols at $01-$1F, $7F and $B0-$DF (frames, shades, blocks) are what text-mode interfaces on the PC (Turbo Vision, Norton Commander) were drawn with.
- **Atari ST**: the Atari ST's system font, in GEM and TOS ([Wikipedia](https://en.wikipedia.org/wiki/Atari_ST_character_set)). GEM draws its windows as graphics, so the font has few frame pieces; its $01-$1F hold arrows, window pieces, a check mark, a clock, a bell, the Atari logo and seven-segment digits.

- **Latin-1 (ISO 8859-1)**: ASCII and, at $A0-$FF, Western European letters and signs; the Amiga's character set (its Topaz font), and Unicode's first 256 characters ([Wikipedia](https://en.wikipedia.org/wiki/ISO/IEC_8859-1)). It has no interface pieces at all: no arrows, frames or blocks; « » · ° × ¦ ¯ stand in.

The last three sets have no pictures here: their fonts are not in the repository, so their characters are given as Unicode and as codes (character codes, not screen codes). Their codes were checked against the Wikipedia tables (2026-12-10).

"—" means the set does not have one.

## Characters in common

Which of the ordinary characters (ASCII's printable ones, and a few more) each of our three fonts has: what text can use and still show the same everywhere. The pictures show the character as the font draws it, at its screen code.

| Characters | PETSCII graphics | PETSCII text | chars14_mac (gui64) |
| --- | --- | --- | --- |
| space `! " # $ % & ' ( ) * + , - . /` | yes | yes | yes ($A0-$AF) |
| `0`-`9` `: ; < = > ?` | yes | yes | yes ($B0-$BF) |
| `@` | yes ![](img/glyphs/pg-00.png) | yes ![](img/glyphs/pt-00.png) | yes ![](img/glyphs/c14-C0.png) $C0 ($80 is © ![](img/glyphs/c14-80.png)) |
| `A`-`Z` | yes | yes ($41-$5A) | yes ($81-$9A) |
| `a`-`z` | — | yes ($01-$1A) | yes ($C1-$DA) |
| `[ ]` | yes | yes | yes |
| `\` | — (£ ![](img/glyphs/pg-1C.png) in its place) | — (£) | yes ![](img/glyphs/c14-9C.png) $9C |
| `^` | — (↑ ![](img/glyphs/pg-1E.png)) | — (↑) | — (↑ ![](img/glyphs/c14-9E.png) $9E) |
| `_` | — (← ![](img/glyphs/pg-1F.png)) | — (←) | yes ![](img/glyphs/c14-9F.png) $9F |
| `` ` `` `{ | } ~` | — | — | — |
| £ | yes ![](img/glyphs/pg-1C.png) $1C | yes $1C | — |
| ↑ ← | yes $1E $1F | yes $1E $1F | ↑ only |
| π | yes ![](img/glyphs/pg-5E.png) $5E | — | — |
| © | — | — | yes $80 |

So text meant for all three keeps to space, `!`-`?`, `@`, `A`-`Z` and `[ ]`, adds `a`-`z` where the text set or chars14_mac is shown, and writes ↑ for `^` and nothing for `` \ _ ` { | } ~ ``.

## What is available everywhere

The symbols nearly every set has in some form, and what to use for each in our two kinds of screen: **PETSCII** (the ROM font; graphics set / text set, where they differ) and **gui64** (the GUI's own font, chars14_mac today). "—" in gui64: not in the font yet, to be drawn into its spare codes $E0-$FF.

| Name | Function | PETSCII | gui64 |
| --- | --- | --- | --- |
| `CH_UP` | arrow up | ↑ ![](img/glyphs/pg-1E.png) $1E | ![](img/glyphs/c14-05.png) $05 |
| `CH_DOWN` | arrow down | — (`v`) | ![](img/glyphs/c14-06.png) $06 |
| `CH_LEFT` | arrow left | ← ![](img/glyphs/pg-1F.png) $1F | — |
| `CH_RIGHT` | arrow right | — (`>`) | — |
| `CH_CHECK` | check mark | — (`X`) / ✓ ![](img/glyphs/pt-7A.png) $7A | ![](img/glyphs/c14-37.png) $37 |
| `CH_RADIO`, `CH_RADIO_ON` | radio button | ○ ![](img/glyphs/pg-57.png) $57 ● ![](img/glyphs/pg-51.png) $51 / `( )` `(*)` | ![](img/glyphs/c14-38.png) $38 ![](img/glyphs/c14-39.png) $39 |
| `CH_BOX`, `CH_BOX_ON` | check box | `[ ]` `[X]` | ![](img/glyphs/c14-34.png) $34 ![](img/glyphs/c14-35.png) $35 |
| `CH_CLOSE` | close box | `*` $2A in both ROM sets (the same in upper and lower case: ╳ $56 is a V in lower case) | ![](img/glyphs/c14-34.png) $34 |
| `CH_HLINE`, `CH_VLINE` | lines | ─ ![](img/glyphs/pg-40.png) $40 │ ![](img/glyphs/pg-5D.png) $5D | ![](img/glyphs/c14-3A.png) $3A ![](img/glyphs/c14-25.png) $25 |
| `CH_CORNER_*` | square corners | ![](img/glyphs/pg-70.png) $70 ![](img/glyphs/pg-6E.png) $6E ![](img/glyphs/pg-6D.png) $6D ![](img/glyphs/pg-7D.png) $7D | ![](img/glyphs/c14-23.png) $23 ![](img/glyphs/c14-28.png) $28 ![](img/glyphs/c14-26.png) $26 ![](img/glyphs/c14-2A.png) $2A (along the edges) |
| `CH_SOLID` | solid block, a scroll bar's thumb | reversed space ![](img/glyphs/pg-A0.png) $A0 | ![](img/glyphs/c14-00.png) $00 |
| `CH_GREY` | grey, a scroll bar's track | ▒ ![](img/glyphs/pg-66.png) $66 | ![](img/glyphs/c14-1C.png) $1C |
| `CH_BULLET` | a dot | ● ![](img/glyphs/pg-51.png) $51 / `*` | — |
| `CH_ELLIPSIS` | … | `...` | ![](img/glyphs/c14-3B.png) $3B |
| `CH_RETURN` | the RETURN key | — (`<-`, or ← ![](img/glyphs/pg-1F.png) $1F) | — |
| `CH_POUND` | £ | £ ![](img/glyphs/pg-1C.png) $1C | — |

Everything else in the tables above is in some sets only, so a program needing it brings its own (gui64) or uses a stand-in (PETSCII).

## Arrows and keys

| Name | Function | ASCII | PETSCII graphics | PETSCII text | chars14_mac | MouseText | IBM PC (CP437) | Atari ST | Latin-1 (Amiga) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `CH_UP` | arrow up, scrolling up | `^` | ↑ ![](img/glyphs/pg-1E.png) $1E | ↑ ![](img/glyphs/pt-1E.png) $1E | ![](img/glyphs/c14-05.png) $05 | ↑ $4B | ↑ $18, ▲ $1E | ⇧ $01 | `^` |
| `CH_DOWN` | arrow down | `v` | — | — | ![](img/glyphs/c14-06.png) $06 | ↓ $4A | ↓ $19, ▼ $1F | ⇩ $02 | `v` |
| `CH_LEFT` | arrow left, back, parent | `<` | ← ![](img/glyphs/pg-1F.png) $1F | ← ![](img/glyphs/pt-1F.png) $1F | — | ← $48 | ← $1B, ◄ $11 | ⇦ $04 | « $AB |
| `CH_RIGHT` | arrow right, into, next | `>` | — | — | — | → $55 | → $1A, ► $10 | ⇨ $03 | » $BB |
| `CH_UPDOWN` | up/down arrow (a value to change) | — | — | — | ![](img/glyphs/c14-0F.png) $0F | — | ↕ $12, ↨ $17 | — | — |
| `CH_RETURN` | the RETURN key ↵ | — | — | — | — | ↵ $4D | — (◄┘ $11 $D9, two cells) | ␍ $0D (the CR sign) | — |
| `CH_RETURN_INV` | the RETURN key, inverse | — | — | — | — | $46 (IIGS) | — | — | — |
| `CH_CMD` | the command key | — | — | — | ⌘ ![](img/glyphs/c14-14.png) $14 | open apple $41, closed apple $40 | — | — | — |
| `CH_POINTER` | the mouse pointer | — | — | — | — (a sprite) | $42 | — | — (GEM draws it) | — (a sprite) |
| `CH_BUSY` | busy, wait (an hourglass) | — | — | — | — | ⌛ $43 | — | a clock $09 | — |

## Controls

| Name | Function | ASCII | PETSCII graphics | PETSCII text | chars14_mac | MouseText | IBM PC (CP437) | Atari ST | Latin-1 (Amiga) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `CH_BOX` | check box, off | `[ ]` | — (☐ from └┘┌┐ in 2 cells) | — | ![](img/glyphs/c14-34.png) $34 | — | — (■ $FE filled) | — | — |
| `CH_BOX_ON` | check box, on | `[X]` | — | — | ![](img/glyphs/c14-35.png) $35 | — | — | — | — |
| `CH_CHECK` | check mark ✓ | — | — | ✓ ![](img/glyphs/pt-7A.png) $7A | ![](img/glyphs/c14-37.png) $37 | ✓ $44 | √ $FB (square root, used as one) | ✓ $08 | — |
| `CH_CHECK_INV` | check mark, inverse | — | — | — | — | $45 | — | — | — |
| `CH_RADIO` | radio button, off | `( )` | ○ ![](img/glyphs/pg-57.png) $57 | — | ![](img/glyphs/c14-38.png) $38 | — | ○ $09 | — | ° $B0 |
| `CH_RADIO_ON` | radio button, on | `(*)` | ● ![](img/glyphs/pg-51.png) $51 | — | ![](img/glyphs/c14-39.png) $39 | ◆ $5B | ◙ $0A, • $07 | — | · $B7 |
| `CH_CLOSE` | close box | `*` | ╳ ![](img/glyphs/pg-56.png) $56 (mb64m) | — | ![](img/glyphs/c14-34.png) $34 | — | — | 🮽 $05, the close box | × $D7 |
| `CH_DISCLOSE`, `CH_DISCLOSE_ON` | disclosure triangle, closed ▸ / open ▾ (a group's items hidden / shown below it: Minibench's fake folders, 0.64) | `>` `v` | — (`+` `-`, as tree views) | — (`+` `-`) | — (Minibench draws them into $E2, $E3; for them, `>` $BE and `CH_DOWN` $06) | — | ► $10, ▼ $1F | — | — |
| `CH_ZOOM` | zoom box (a window in a box) | — | — | — | ![](img/glyphs/c14-0E.png) $0E | — | — | 🮾 $06, 🮿 $07: GEM's other window pieces (size, full) | — |
| `CH_GROW` | grow box (bottom right) | — | — | — | ![](img/glyphs/c14-2B.png) $2B | — | — | — | — |
| `CH_MOVE` | move (a cross of arrows) | — | ┼ ![](img/glyphs/pg-5B.png) $5B | ┼ ![](img/glyphs/pt-5B.png) $5B | — | $5D | ↔ $1D, ┼ $C5 | — | ± $B1 (as a stand-in) |
| `CH_BTN_L`, `CH_BTN_R` | a button's rounded ends | `<` `>` | ╭╰ / ╮╯ ![](img/glyphs/pg-55.png) $55 ![](img/glyphs/pg-4A.png) $4A / ![](img/glyphs/pg-49.png) $49 ![](img/glyphs/pg-4B.png) $4B (two half-height) | — | ![](img/glyphs/c14-30.png) $30 / — | — | ▐ $DE / ▌ $DD (half blocks) | — | « » $AB $BB |

## Scroll bars

| Name | Function | ASCII | PETSCII graphics | PETSCII text | chars14_mac | MouseText | IBM PC (CP437) | Atari ST | Latin-1 (Amiga) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `CH_SB_UP`, `CH_SB_DOWN` | scroll arrow with the bar's edge | — | — | — | (`CH_UP`, `CH_DOWN`) | $52, $51 | (▲ $1E, ▼ $1F) | — | — |
| `CH_SB_LEFT`, `CH_SB_RIGHT` | scroll arrow left/right, with the edges | — | — | — | — | $4F, $50 | (◄ $11, ► $10) | — | — |
| `CH_SB_TRACK` | the bar's track (grey) | `:` | ▒ ![](img/glyphs/pg-66.png) $66 | ▒ ![](img/glyphs/pt-66.png) $66 | ![](img/glyphs/c14-1C.png) $1C | checker $57 | ░ $B0, ▒ $B1 | — | — |
| `CH_SB_THUMB` | the bar's thumb | `#` | reversed space ![](img/glyphs/pg-A0.png) $A0 | ![](img/glyphs/pt-A0.png) $A0 | ![](img/glyphs/c14-1B.png) $1B | inverse checker $56 | █ $DB | — | — |

## Lines, frames, windows

| Name | Function | ASCII | PETSCII graphics | PETSCII text | chars14_mac | MouseText | IBM PC (CP437) | Atari ST | Latin-1 (Amiga) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `CH_HLINE` | line across the middle | `-` | ─ ![](img/glyphs/pg-40.png) $40 / ![](img/glyphs/pg-43.png) $43 | ─ ![](img/glyphs/pt-40.png) $40 | ![](img/glyphs/c14-3A.png) $3A | $53 | ─ $C4 (═ $CD double) | — | `-` |
| `CH_VLINE` | line down the middle (`CH_VLINE` now: the left edge) | `\|` | │ ![](img/glyphs/pg-42.png) $42 / ![](img/glyphs/pg-5D.png) $5D | │ ![](img/glyphs/pt-5D.png) $5D | ![](img/glyphs/c14-25.png) $25 | — | │ $B3 (║ $BA double) | — | ¦ $A6 |
| `CH_EDGE_T`, `CH_EDGE_B` | a cell's top / bottom edge | — | ▔ ![](img/glyphs/pg-63.png) $63, ▁ ![](img/glyphs/pg-64.png) $64 | ▔ ![](img/glyphs/pt-63.png) $63, ▁ ![](img/glyphs/pt-64.png) $64 | frame pieces ![](img/glyphs/c14-07.png) ![](img/glyphs/c14-08.png) ![](img/glyphs/c14-09.png) ![](img/glyphs/c14-0A.png) ![](img/glyphs/c14-0B.png) ![](img/glyphs/c14-0C.png) $07-$0C, $15-$2D | $4C, — | — (▀ $DF, ▄ $DC: half blocks) | — | ¯ $AF, `_` |
| `CH_EDGE_L`, `CH_EDGE_R` | a cell's left / right edge | — | ▏ ![](img/glyphs/pg-65.png) $65, ▕ ![](img/glyphs/pg-67.png) $67 | ▏ ![](img/glyphs/pt-65.png) $65, ▕ ![](img/glyphs/pt-67.png) $67 | frame pieces | ▏ $5F, ▕ $5A | — (▌ $DD, ▐ $DE: half blocks) | — | — |
| `CH_EDGE_TB` | top and bottom edges (a bar between) | `=` | — | — | — | $5C | ═ $CD | — | `=` |
| `CH_CORNER_TL` … `_BR` | square corners ┌ ┐ └ ┘ | `+` | ![](img/glyphs/pg-70.png) $70 ![](img/glyphs/pg-6E.png) $6E ![](img/glyphs/pg-6D.png) $6D ![](img/glyphs/pg-7D.png) $7D | ![](img/glyphs/pt-70.png) $70 ![](img/glyphs/pt-6E.png) $6E ![](img/glyphs/pt-6D.png) $6D ![](img/glyphs/pt-7D.png) $7D | ![](img/glyphs/c14-23.png) $23 ![](img/glyphs/c14-28.png) $28 ![](img/glyphs/c14-26.png) $26 ![](img/glyphs/c14-2A.png) $2A (thin, along the cell's edges) | └ $54 (left and lower) | ┌ $DA ┐ $BF └ $C0 ┘ $D9 (double: ╔ $C9 ╗ $BB ╚ $C8 ╝ $BC) | — | — |
| `CH_ROUND_TL` … `_BR` | rounded corners ╭ ╮ ╰ ╯ | — | ![](img/glyphs/pg-55.png) $55 ![](img/glyphs/pg-49.png) $49 ![](img/glyphs/pg-4A.png) $4A ![](img/glyphs/pg-4B.png) $4B | — | ![](img/glyphs/c14-E8.png) ![](img/glyphs/c14-E9.png) ![](img/glyphs/c14-EA.png) ![](img/glyphs/c14-EB.png) $E8-$EB (thin, along the edges: drawn 2026-12-12 into the spare codes; $DB-$DD, $DF are corners filled outside, for a rounded screen) | — | — | — | — |
| `CH_DLG_*` | a dialog's frame (`common/frame.inc`; GUI.md, Dialogs): the title strip's ends and run, the sides, the bottom | `+ = + \| \| + - +` | ![](img/glyphs/pg-F4.png) ![](img/glyphs/pg-EA.png) ![](img/glyphs/pg-CC.png) ![](img/glyphs/pg-EF.png) ![](img/glyphs/pg-FA.png) the 2-pixel edge lines (sides, bottom), the title strip `=` in the title bar's colour | ![](img/glyphs/pt-F0.png) ![](img/glyphs/pt-C0.png) ![](img/glyphs/pt-EE.png) ![](img/glyphs/pt-DD.png) ![](img/glyphs/pt-ED.png) ![](img/glyphs/pt-FD.png) (no 2-pixel corners in this set: the lines through the middle) | ![](img/glyphs/c14-23.png) ![](img/glyphs/c14-32.png) ![](img/glyphs/c14-28.png) ![](img/glyphs/c14-25.png) ![](img/glyphs/c14-29.png) ![](img/glyphs/c14-26.png) ![](img/glyphs/c14-27.png) ![](img/glyphs/c14-2A.png) thin lines along the edges, the title bar's stripes | — | — | — | — |
| `CH_TEE_*`, `CH_CROSS` | ├ ┤ ┬ ┴ ┼ | `+` | ![](img/glyphs/pg-6B.png) $6B ![](img/glyphs/pg-73.png) $73 ![](img/glyphs/pg-72.png) $72 ![](img/glyphs/pg-71.png) $71 ![](img/glyphs/pg-5B.png) $5B | the same | — | — | ├ $C3 ┤ $B4 ┬ $C2 ┴ $C1 ┼ $C5 (double and mixed too) | — | — |
| `CH_STRIPES` | the title bar's stripes | `=` | — (`=` ![](img/glyphs/pg-3D.png) $3D) | — | ![](img/glyphs/c14-32.png) $32 (![](img/glyphs/c14-31.png) $31, ![](img/glyphs/c14-33.png) $33 others) | $47 (IIGS) | ≡ $F0 | ≡ $F0 | `=` |
| `CH_WINDOWS` | windows, overlapping | — | — | — | ![](img/glyphs/c14-36.png) $36 | — | — | — | — |
| `CH_RULE_TEXT` | text with a line above (a menu bar) | — | — | — | $40-$7F | — | — | — | — |

## Fills

| Name | Function | ASCII | PETSCII graphics | PETSCII text | chars14_mac | MouseText | IBM PC (CP437) | Atari ST | Latin-1 (Amiga) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `CH_SOLID` | solid block | `#` | reversed space ![](img/glyphs/pg-A0.png) $A0 | ![](img/glyphs/pt-A0.png) $A0 | ![](img/glyphs/c14-00.png) $00 | ▉ $4E (7/8) | █ $DB | — | — |
| `CH_GREY` | grey, 50% | `:` | ▒ ![](img/glyphs/pg-66.png) $66 | ▒ ![](img/glyphs/pt-66.png) $66 | ![](img/glyphs/c14-01.png) ![](img/glyphs/c14-02.png) ![](img/glyphs/c14-03.png) ![](img/glyphs/c14-04.png) $01-$04 (four patterns) | checker $57, inverse $56 | ▒ $B1 (░ $B0 light, ▓ $B2 dark) | — | — |
| `CH_GREY_HALF` | grey, half the cell | — | ![](img/glyphs/pg-5C.png) $5C (left), ![](img/glyphs/pg-68.png) $68 (bottom) | ![](img/glyphs/pt-5C.png) $5C, ![](img/glyphs/pt-68.png) $68 | — | — | ▌ $DD ▐ $DE ▀ $DF ▄ $DC (solid halves) | — | — |
| `CH_HALF_INK_R`, `CH_HALF_INK_L` | half the cell ink, the other half the paper (a piano's black key: MIDIPLAY) | — | ▌ $61 (not reversed: the right half ink), $E1 (reversed: the left half ink) | ▌ $61, $E1 | — (for it, solid ink $00) | — | ▌ $DD ▐ $DE | — | — |
| `CH_DIAG` | diagonal stripes | `/` | ◤ ![](img/glyphs/pg-69.png) $69, ◥ ![](img/glyphs/pg-5F.png) $5F | ▨ ![](img/glyphs/pt-5F.png) $5F, ![](img/glyphs/pt-69.png) $69 | — | — | — | — | — |
| `CH_LINES` | line patterns | `=` | — | — | ![](img/glyphs/c14-2C.png) $2C, ![](img/glyphs/c14-31.png) ![](img/glyphs/c14-32.png) ![](img/glyphs/c14-33.png) $31-$33 | — | ≡ $F0 | ≡ $F0 | — |

## Objects and text

| Name | Function | ASCII | PETSCII graphics | PETSCII text | chars14_mac | MouseText | IBM PC (CP437) | Atari ST | Latin-1 (Amiga) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `CH_FOLDER` | a folder (directory) | `/` | — (mb64m: ♦ ![](img/glyphs/pg-5A.png) $5A) | — | ![](img/glyphs/c14-0D.png) $0D | $58 + $59 (two cells) | — | — | — |
| `CH_PROG` | a program | `*` | — (mb64m: ● ![](img/glyphs/pg-51.png) $51) | — | ![](img/glyphs/c14-0E.png) $0E (a window) | — | — | — | — |
| `CH_DOC` | a document | — | — (mb64m: ○ ![](img/glyphs/pg-57.png) $57) | — | — (Minibench draws ![](img/glyphs/c14-E0.png) $E0) | — | — | — | — |
| `CH_DISK` | a disk, a disk image | — | — (mb64m: ▒ ![](img/glyphs/pg-66.png) $66) | — | — (Minibench draws ![](img/glyphs/c14-E1.png) $E1) | — | — | — | ¤ $A4 (as a stand-in) |
| `CH_LAYERS`, `CH_CHAIN` | a sound with layers (a stack: two sheets), with a chain (an arrow on): KLANG's list | `=`, `>` | — (`=` $3D, `>` $3E as stand-ins) | — (the same) | — (for them, windows $36 and `>`; KLANG draws its own at $E2, $E3) | — | — | — | — |
| `CH_DIAMOND` | a diamond (a bullet) | — | ♦ ![](img/glyphs/pg-5A.png) $5A | — | — | ◆ $5B | ♦ $04 | — | — |
| `CH_BULLET` | a dot (a bullet) | `*` | ● ![](img/glyphs/pg-51.png) $51 | — | — | — | • $07, ∙ $F9 | • $F9 | · $B7 |
| `CH_ELLIPSIS` | ellipsis … | `...` | — | — | ![](img/glyphs/c14-3B.png) $3B, ![](img/glyphs/c14-DE.png) $DE | … $49 | — | — | — |
| `CH_LOGO` | the system's logo | — | — | — | ![](img/glyphs/c14-3C.png) ![](img/glyphs/c14-3D.png) ![](img/glyphs/c14-3E.png) ![](img/glyphs/c14-3F.png) $3C-$3F (four cells) | apples $40, $41 | — (☺ $01, ☻ $02) | the Atari logo $0E-$0F (two cells) | — |
| `CH_POUND`, `CH_PI` | £, π | — | £ ![](img/glyphs/pg-1C.png) $1C, π ![](img/glyphs/pg-5E.png) $5E | £ ![](img/glyphs/pt-1C.png) $1C | — | — | £ $9C, π $E3 | £ $9C, π $E3 | £ $A3 |
| `CH_FEEDBACK` | the feedback corner: an @ (the title bar's top right, development builds, [FEEDBACK.md](FEEDBACK.md)) | `@` | @ ![](img/glyphs/pg-00.png) $00, reversed | the same | ![](img/glyphs/c14-C0.png) $C0 (not $80, the @ of the upper-case row with its line along the top) | — | — | — | — |
| `CH_SUITS` | ♠ ♥ ♣ ♦ | — | ![](img/glyphs/pg-41.png) $41 ![](img/glyphs/pg-53.png) $53 ![](img/glyphs/pg-58.png) $58 ![](img/glyphs/pg-5A.png) $5A | — | — | — | ♥ $03 ♦ $04 ♣ $05 ♠ $06 | — | — |
| `CH_NOTE` | a note (sound, music) | — | — | — | — | — | ♪ $0D, ♫ $0E | ♪ $0B (and a bell 🔔 $0A) | — |
| `CH_RUNNER` | a running man (IIc only, dropped) | — | — | — | — | $46 + $47 | — | — (J. R. "Bob" Dobbs's face $1C-$1F, four cells) | — |
| — | lower-case letters | yes | — | yes | yes ($C1-$DA) | (the Apple's own) | yes | yes | yes |
| — | reverse video | — | $80-$FF | $80-$FF | — (paper colour instead) | inverse text | — (the text mode's colour attribute) | — (drawn reversed by the VDI) | — (the console draws it) |

## The sets' layouts

Where each set keeps what, by code:

| Codes | PETSCII (screen codes) | IBM PC (CP437) | Atari ST | Latin-1 (Amiga) |
| --- | --- | --- | --- | --- |
| $00-$1F | @, letters, [ £ ] ↑ ← | symbols: ☺ ☻ ♥ ♦ ♣ ♠ • ◘ ○ ◙ ♂ ♀ ♪ ♫ ☼ ► ◄ ↕ ‼ ¶ § ▬ ↨ ↑ ↓ → ← ∟ ↔ ▲ ▼ | GEM's symbols: ⇧ ⇩ ⇨ ⇦, window pieces 🮽 🮾 🮿 ($05-$07), ✓, a clock, a bell, ♪, ␌ ␍, the Atari logo ($0E-$0F), seven-segment digits 0-9 ($10-$19), ə, ␛, a face ($1C-$1F) | control codes |
| $20-$3F | space, punctuation, digits | ASCII | ASCII | ASCII |
| $40-$7F | graphics (upper case set) or letters and graphics (lower case set) | ASCII; $7F ⌂ | ASCII; $7F ⌂ | ASCII; $7F DEL (a control code) |
| $80-$FF | the same reversed | $80-$AF accented letters, $B0-$DF shades, frames and blocks, $E0-$FF Greek and mathematics | $80-$AF accented letters (as CP437), $B0-$C1 more Latin letters and signs (ã õ Ø ø œ Œ … © ® ™ ĳ Ĳ), $C2-$DC Hebrew (where CP437 has its frames), $DD-$DF § ∧ ∞, $E0-$FF Greek and mathematics (as CP437, except ∮ $EC, • $F9, ³ $FE, ¯ $FF; and ß at $9E) | $80-$9F control codes; $A0-$BF signs (¡ ¢ £ ¤ ¥ ¦ § ¨ © ª « ¬ ® ¯ ° ± ² ³ ´ µ ¶ · ¸ ¹ º » ¼ ½ ¾ ¿), $C0-$FF accented letters, × $D7, ÷ $F7 |

## What is missing where

- **No set has everything.** A down arrow, a right arrow, a check mark, a folder and a document are what a file chooser or a dialog needs most; the ROM graphics set has none of them, the text set only the check mark.
- **chars14_mac** lacks: left and right arrows, RETURN, a busy sign, scroll arrows for left and right, a document and a disk (Minibench draws its own into $E0-$E1), a diamond or bullet. Its spare codes $E0-$FF (32) are the place for them.
- **MouseText** lacks check boxes and radio buttons (it has the check mark), corners other than └, a close box and window pieces: Apple IIe programs drew windows from its edge pieces and inverse text.
- **PETSCII graphics** has the frames (square and rounded corners, tees, edges, quarter blocks) and fills, the ball and circle for radio buttons, but no arrows except ↑ and ←, no check mark, no folder.
- **PETSCII text** keeps the frames, square corners and fills, gains ✓, and loses ●, ○, ♦ and the rounded corners: the ROM-font builds that show lower case need other stand-ins for radio buttons and icons (`( )`, `(*)`, `/`).
- **IBM PC (CP437)** has the most frames of all (single, double and mixed lines, every corner and tee), the shades and half blocks, arrows in all four directions and ▲ ▼ ◄ ►, ○ and ◙ for radio buttons; but no check box, no rounded corners, no ellipsis, no icons: a √ stands in for a check mark.
- **Atari ST** has the arrows (as ⇧ ⇩ ⇨ ⇦), a real ✓, a clock for busy and window pieces, but no frames or shades at all: GEM draws those as graphics.
- **Latin-1** (the Amiga) has nothing for an interface: the Amiga draws its windows and gadgets as graphics. Its « » · ° × serve as arrows, bullets, radio buttons and a close box in plain text.
- **ASCII** stand-ins (the ASCII column) are for a build with no graphics at all, and for files.
