# The font: chars14_mac

`data/fonts/chars14_mac.bin` is a freeware C64 character set in the spirit of Apple's MouseText: letters plus the pieces of a Mac-style mouse interface (check boxes, radio buttons, arrows, frames, title-bar stripes). KLING uses it from V0.06, and so do the apps in the gui64 and mac64 skins ([GUI.md](GUI.md)).

The file is 2048 bytes: 256 characters of 8 bytes, no load address.

## Ink and paper

The characters are stored the other way round from the ROM font: **a set bit is paper, a clear bit is ink.**

- Paper is the cell's colour from colour RAM ($D800), so each cell can have its own: white for normal text, cyan for the chosen effect and field, light grey for buttons, yellow while typing a value.
- Ink is the background colour ($D021), black, the same for the whole screen.

So there is no reverse video (all 256 codes are used); a highlight is a cell with another paper colour.

## Layout

| Codes | What |
| --- | --- |
| $00-$3F | interface pieces (below) |
| $40-$5F | ASCII $40-$5F (@, A-Z, [ \ ] and two pieces), with a line along the top |
| $60-$7F | ASCII $20-$3F (space, punctuation, digits), with a line along the top |
| $80-$9F | ASCII $40-$5F: © A-Z [ \ ] ↑ _ |
| $A0-$BF | ASCII $20-$3F: space ! " # $ % & ' ( ) * + , - . / 0-9 : ; < = > ? |
| $C0-$DF | ASCII $60-$7F: @ a-z, then rounded corners ($DB-$DD, $DF) and an ellipsis ($DE) |
| $E0-$FF | spare: repeated A ($E0-$E7, $EC-$EF), small digits ($F0-$F7), repeated R ($F8-$FF); $E8-$EB thin rounded corners (`CH_ROUND_*`, a dialog's ROUND frame). Programs draw their own into $E0-$E4 (KLING's waves, Minibench's icons, KLANG's, CHECKLIST's run sign; CHECKLIST 0.19 also puts the `_` into $E5 and draws the ROM's ← over $9F, for PETSCII $5F; every program's own, with pictures: [GLYPHS.md](GLYPHS.md), Our own glyphs) |

Text in the source is ASCII; `fbyte` and `fcode` in `common/font.inc` give the codes: ASCII $20-$3F + $80, $40-$5F + $40, $60-$7F + $60. The block $40-$7F (letters with a line on top) is for text under a rule, as in a menu bar; KLING uses $80-$DF.

## Interface pieces ($00-$3F)

![$00-$3F](img/chars14_mac_00-3F.png)

Those KLING uses (names in `common/glyphs.inc`, by function and for every font: [GLYPHS.md](GLYPHS.md)):

| Code | Name | Piece |
| --- | --- | --- |
| $05 | CH_UP | arrow up (scrolling) |
| $06 | CH_DOWN | arrow down |
| $25 | CH_VLINE | line down the left edge |
| $32 | CH_STRIPES | horizontal stripes (title bar) |
| $34 | CH_BOX | check box, empty |
| $35 | CH_BOX_ON | check box, on |
| $38 | CH_RADIO | radio button, off |
| $39 | CH_RADIO_ON | radio button, on |
| $3A | CH_HLINE | line across the middle |
| $34 | CH_CLOSE | the close box (the check box square), at the top left |
| $E0-$E3 | CH_WAVES | triangle, sawtooth, pulse, noise: drawn by KLING into codes chars14_mac leaves unused (main.s, the FONT segment) |

Others in the set: $00 solid ink; $01-$04 grey dither patterns; $07-$0C and $15-$2D frame and window pieces (edges, corners, a grow box at $2B); $0D a folder; $0E a close/zoom box; $0F an up/down arrow; $14 a command-key sign; $1B-$1C scroll-bar pieces; $2C and $31-$33 line patterns; $30 a rounded left end; $36 two overlapping windows; $37 a check mark; $3B an ellipsis; $3C-$3F parts of a logo.

<a name="the-tile-font-tiles_mc"></a>
## The tile font: tiles_mc

PUZZLE's own (0.08), for its multicolour pictures: `data/fonts/tiles_mc.bin`, 256 characters, made by `tools/mcfont.py` from `data/fonts/tiles_mc.txt` (the readable source). Multicolour text mode: 4 x 8 pixels a character, each one of $D021, $D022, $D023 or the cell's colour (0-7). 21 masks (halves, quarters, diagonals, round corners, gentle slopes over two cells, a dot, dithers of 1/8, 1/4, 1/2, a gradient), each in the 12 ordered pairs of the four colours, and the four solid ones ($20 the background, $A0 the cell's colour, as the ROM's reversed space; $60, $E0). `tools/puzzle_tab.py` draws a picture and picks the nearest character for each cell. PUZZLE loads it at $2000 (bank 0, `cmds/puzzle.cfg`).

## The rest

![$40-$FF](img/chars14_mac_40-FF.png)

The mockup that led to the switch: [img/mockup_chars14_mac.png](img/mockup_chars14_mac.png).

## Fonts for more languages

**A design, nothing built.** The user: fonts could be managed by the system (2026-12-26); a set of them to cover a few languages, for the browser and in general (2026-12-28).

**A font in parts**, 8 × 8, our own, in chars14_mac's style:

- **The base**, $20-$7F: ASCII. Always there, 768 bytes.
- **A language half**, $80-$FF: 1 KB. About 100 letters, and the same 28 signs in each (• – — “ ” … € £ § © ° ½ → ✓ and such).
- **The glyphs** of the interface (close box, arrows, scroll bar, the play triangle; `glyphs.inc`): one shared set with fixed names and codes, 32 places. Programs draw some of them again today.

| Half | Languages |
| --- | --- |
| **Central** (first) | Slovene, Croatian, Bosnian, Czech, Slovak, Polish, Hungarian, Romanian, Albanian, German |
| **Western** (first) | French, Spanish, Portuguese, Italian, German, Dutch, Danish, Norwegian, Swedish, Finnish, Icelandic |
| **Cyrillic** | Serbian, Macedonian, Bulgarian, Russian, Ukrainian, Belarusian |
| **Greek** | Greek |
| perhaps | Turkish and Baltic; Hebrew |

Not as fonts: Chinese, Japanese, Korean, Arabic (8 × 8 is too small, the sets too large).

- **In text mode** a program's 256 characters are the base, one half and the 32 glyphs. **On a bitmap** two halves side by side, bold, italic and underline drawn from the same font.
- **Files**: a half is 5 blocks, loaded when first needed. **With an REU** xdos64 keeps the font and the halves for every program; without one, from the disk. A program that runs alone keeps its own chars14_mac.
- **One table**, Unicode to half and code, for the programs, `tools/asc2pet.py`. (WWW64 needs no halves: its proxy sends the glyphs, [WWW64.md](WWW64.md#characters).)
- **Users**: READ, txed64, CARDS (lessons in Slovene), CHECKLIST.

**To decide**: how a text says which half it uses (recommended: a first line, `font: central`, hidden by READ; without it, plain ASCII as now); which halves come first (recommended: Central and Western).

**In order**: 1. the shared glyphs; 2. the base, Central and Western, the table, READ showing them; 3. the REU's copy; 4. txed64 and the others; 5. Cyrillic and Greek.
