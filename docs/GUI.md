# User interface abstractions

How the programs made here (Sonido64, Minibench, and those to come, such as the [text editor](EDITOR.md)) look and behave, so that someone who knows one knows them all. What lies under the screen (the ROM, memory, starting and quitting, files and drives) is in [SYS.md](SYS.md), the system abstractions. Most of it is already built in Sonido64 and Minibench; where something is still only an aim, it says so.

## Principles

- **Direct and visible.** What can be done is on the screen: the buttons name the actions, the chosen item is lit, the state is shown (the drive, the machine, the version). No hidden modes; when there is a mode (picking a target), the pointer and a message say so.
- **Every way of working, always.** Keyboard, joystick and mouse all work, at the same time, without settings. The program starts without a mouse and notices one when it moves.
- **Keyboard first.** Every action has a key, and the key is shown in its button. The mouse and the joystick add to the keys; nothing needs them.
- **Immediate.** A change takes effect at once (Sonido64 plays every change); there is no "apply". Undo is offered where it is cheap (revert, A/B slots).
- **Forgiving.** Leaving with unsaved work asks first ("save changes?"). Deleting one item happens at once; deleting many (CLEAR) is a separate, named action.
- **A good citizen.** A program takes the machine as it finds it and gives it back on quitting, so a shell (Minibench, run64's loader) or BASIC carries on: see [RUNNING.md](RUNNING.md).
- **Modern where it helps, C64 where it fits.** The model is a 2026 desktop program in 40 × 25 characters: a window with a title bar and a close box, buttons, lists, a pointer. But it stays a C64 program: the cursor keys, RUN/STOP, the drive's own error messages, the C= key.

## The screen

A 40 × 25 text screen, laid out as one window:

| Row | What |
| --- | --- |
| 0 | the top line: the window's title bar (below) |
| 1 | a header: where we are (`DRIVE 8  GAMES  #8:0`, the effect being edited) |
| 2 ... | the work area: lists, fields, panels |
| 23 (or 21-23) | the buttons |
| 24 | the bottom line: status, messages, questions (below) |

The border is grey, plain cells are white, text is black. The version on screen goes up with every build.

### The top line: the title bar

The screen is a window, and its top line is the window's bar, as on an Amiga or a Mac:

```
o MINIBENCH  V0.07 =====================
```

- **The close box** (optional), at the left: a click quits, as C= + Q does. A program that is the machine's shell leaves it out (Minibench by default).
- **A space**, then **the title**: the program's name and version, or what is open in it (a file name, with a mark for unsaved changes in an editor).
- **Stripes** from after the title to the end of the line.

Nothing else goes there, so it reads the same in every program.

### The bottom line: status, messages, questions

One line with three uses, in this order of precedence:

- **A question**, until it is answered: the question and its answers as buttons, each with its key (`SAVE CHANGES?  YES  NO  CANCEL`). Nothing else happens until it is answered or cancelled (RUN/STOP).
- **A message**, for a few seconds, in yellow: the result of an action (`COULD NOT MOUNT 90,DRIVE NOT PRESENT`), a hint (what to pick), a drive's error exactly as the drive gives it (`62,FILE NOT FOUND,00,00`). A message covers the whole line; then the status comes back.
- **The status**, otherwise: the state on the left (blocks free and files, the drive, PAL/NTSC, free memory) and the machine in the right corner (`C64`, `64U`).

## Colours

All colours are in one file, [common/theme.inc](https://github.com/lacanoid/sonido64/blob/main/common/theme.inc), so every program can be restyled at once. Each colour has a meaning, not a place:

| Name | Colour | Meaning |
| --- | --- | --- |
| COL_INK | black | all text (the background colour, $D021) |
| COL_FRAME | grey | the border |
| COL_PAPER | white | plain text |
| COL_SEL | cyan | the chosen item: effect, field, file, the current drive's button |
| COL_BTN | light grey | buttons |
| COL_KEY | light blue | the character of a button that is its key |
| COL_EDIT | yellow | a value being typed; messages |
| COL_POINTER | red | the mouse pointer (arrow) |
| COL_HAND | orange | the pointer while picking a target (hand) |
| COL_TRACE | blue | traces in a display (Sonido64's scope) |

## Fonts

A program draws text and the window pieces through a **font**: a user interface abstraction with variants, chosen when the program is built. A variant is two things:

- **the characters**: a binary font file (2 KB, copied into RAM), or none for the ROM's own;
- **an include file of names** for what the program draws: the glyphs (`CH_CLOSE`, `CH_STRIPES`, `CH_UP`, `CH_DOWN`, `CH_BOX`, `CH_FOLDER`, ...), the conversion of text in the source to the codes to put on the screen (`fcode`, `stext`), and how a highlight is made.

The program's code uses only those names, so another variant is another build, not other code.

| Variant | Characters | Highlight | Status |
| --- | --- | --- | --- |
| chars14_mac | [the custom font](FONT.md) (in the spirit of Apple's MouseText): window pieces, check boxes, radio buttons, arrows, a folder, lines | paper colour: the font is stored "paper bits set", so each cell's colour RAM is its paper and the ink is black everywhere | built: `common/font.inc`; Sonido64, Minibench |
| ROM, upper case | the C64's upper case and graphics set | reverse video: chars14_mac keeps the ROM's codes for text ($80-$DF are the reversed letters, digits and signs), so the same text and colours look the same, only the pieces differ | built: Minibench's mb64m (`MB_ROMFONT`), CHOOSE; planned: the editor |
| ROM, lower case | the C64's lower and upper case set | reverse video | planned: the editor |

With the ROM font, the window pieces come from PETSCII graphics, and the colours keep their meanings. mb64m uses: `=` for the title bar's stripes, ↑ and V for scrolling, ╳ for the close box, and as icons ● a program, ♦ a directory, ○ a document, the chequered block ▒ a disk image (all reversed). A program can draw its own symbols into a custom font's spare codes ($E0-$FF in chars14_mac: Sonido64's waveforms, Minibench's icons); with the ROM font it has only what the ROM has.

**Upper and lower case** belong here too: which ROM set a program starts in (the one the screen is in), and C= + SHIFT to switch, where the program allows it. **ASCII and PETSCII**: text in the source is written in ASCII and turned into screen codes by the variant's `fcode`; converting files between ASCII and PETSCII is in [SYS.md](SYS.md).

Planned: the build option (say `make FONT=rom`), a names file per variant beside `common/font.inc`, and `common/text.inc` taking the highlight from the variant.

## Glyphs

The symbols an interface needs, by what they are for, and where each character set has them. Each has one symbolic name (the first column), defined for each font in [common/glyphs.inc](https://github.com/lacanoid/sonido64/blob/main/common/glyphs.inc): a program sets `GLYPHS_FONT` (0 chars14_mac, 1 ROM graphics, 2 ROM text) and asks for `CH_CHECK`; where the font has none it gets a stand-in, so it builds with any font. Sonido64 and Minibench (both builds) get them through `font.inc`, CHOOSE directly. The names for frames ($07-$0C, $15-$2D in chars14_mac), the return key, the pointer and busy sign are still to come; in glyphs.inc the square corners and edges of chars14_mac are stand-ins until its frame pieces are named.

The five sets:

- **ASCII**: printable characters $20-$7E only.
- **PETSCII graphics**: the C64's upper case and graphics set (the ROM's first set). Screen codes, not PETSCII codes. Our programs show them reversed ($80 + code), because chars14_mac's colours work that way (Fonts, above).
- **PETSCII text**: the C64's lower and upper case set (the second set). Screen codes $41-$5A become the upper-case letters there, so the graphics at those codes (●, ○, ♦, the card suits, the rounded corners) are lost; $5E, $5F, $69 and $7A differ.
- **chars14_mac**: our font ([FONT.md](FONT.md)); its pieces $00-$3F, $DB-$DF, and $E0-$FF where the program draws its own.
- **MouseText**: the Apple IIc's and enhanced IIe's 32 interface characters, at $40-$5F of the alternate character set (in place of the inverse upper-case letters; [Wikipedia](https://en.wikipedia.org/wiki/MouseText)). The names here are those of the Unicode characters they map to (Unicode 13, Symbols for Legacy Computing); the page itself names few of them.

"—" means the set does not have one.

### Arrows and keys

| Name | Function | ASCII | PETSCII graphics | PETSCII text | chars14_mac | MouseText |
| --- | --- | --- | --- | --- | --- | --- |
| `CH_UP` | arrow up, scrolling up | `^` | ↑ $1E | ↑ $1E | $05 | ↑ $4B |
| `CH_DOWN` | arrow down | `v` | — | — | $06 | ↓ $4A |
| `CH_LEFT` | arrow left, back, parent | `<` | ← $1F | ← $1F | — | ← $48 |
| `CH_RIGHT` | arrow right, into, next | `>` | — | — | — | → $55 |
| `CH_UPDOWN` | up/down arrow (a value to change) | — | — | — | $0F | — |
| `CH_RETURN` | the RETURN key ↵ | — | — | — | — | ↵ $4D |
| `CH_RETURN_INV` | the RETURN key, inverse | — | — | — | — | $46 (IIGS) |
| `CH_CMD` | the command key | — | — | — | ⌘ $14 | open apple $41, closed apple $40 |
| `CH_POINTER` | the mouse pointer | — | — | — | — (a sprite) | $42 |
| `CH_BUSY` | busy, wait (an hourglass) | — | — | — | — | ⌛ $43 |

### Controls

| Name | Function | ASCII | PETSCII graphics | PETSCII text | chars14_mac | MouseText |
| --- | --- | --- | --- | --- | --- | --- |
| `CH_BOX` | check box, off | `[ ]` | — (☐ from └┘┌┐ in 2 cells) | — | $34 | — |
| `CH_BOX_ON` | check box, on | `[X]` | — | — | $35 | — |
| `CH_CHECK` | check mark ✓ | — | — | ✓ $7A | $37 | ✓ $44 |
| `CH_CHECK_INV` | check mark, inverse | — | — | — | — | $45 |
| `CH_RADIO` | radio button, off | `( )` | ○ $57 | — | $38 | — |
| `CH_RADIO_ON` | radio button, on | `(*)` | ● $51 | — | $39 | ◆ $5B |
| `CH_CLOSE` | close box | `x` | ╳ $56 (mb64m) | — | $34 | — |
| `CH_ZOOM` | zoom box (a window in a box) | — | — | — | $0E | — |
| `CH_GROW` | grow box (bottom right) | — | — | — | $2B | — |
| `CH_MOVE` | move (a cross of arrows) | — | ┼ $5B | ┼ $5B | — | $5D |
| `CH_BTN_L`, `CH_BTN_R` | a button's rounded ends | `<` `>` | ╭╰ / ╮╯ $55 $4A / $49 $4B (two half-height) | — | $30 / — | — |

### Scroll bars

| Name | Function | ASCII | PETSCII graphics | PETSCII text | chars14_mac | MouseText |
| --- | --- | --- | --- | --- | --- | --- |
| `CH_SB_UP`, `CH_SB_DOWN` | scroll arrow with the bar's edge | — | — | — | (`CH_UP`, `CH_DOWN`) | $52, $51 |
| `CH_SB_LEFT`, `CH_SB_RIGHT` | scroll arrow left/right, with the edges | — | — | — | — | $4F, $50 |
| `CH_SB_TRACK` | the bar's track (grey) | `:` | ▒ $66 | ▒ $66 | $1C | checker $57 |
| `CH_SB_THUMB` | the bar's thumb | `#` | reversed space $A0 | $A0 | $1B | inverse checker $56 |

### Lines, frames, windows

| Name | Function | ASCII | PETSCII graphics | PETSCII text | chars14_mac | MouseText |
| --- | --- | --- | --- | --- | --- | --- |
| `CH_HLINE` | line across the middle | `-` | ─ $40 / $43 | ─ $40 | $3A | $53 |
| `CH_VLINE` | line down the middle (`CH_VLINE` now: the left edge) | `\|` | │ $42 / $5D | │ $5D | $25 | — |
| `CH_EDGE_T`, `CH_EDGE_B` | a cell's top / bottom edge | — | ▔ $63, ▁ $64 | ▔ $63, ▁ $64 | frame pieces $07-$0C, $15-$2D | $4C, — |
| `CH_EDGE_L`, `CH_EDGE_R` | a cell's left / right edge | — | ▏ $65, ▕ $67 | ▏ $65, ▕ $67 | frame pieces | ▏ $5F, ▕ $5A |
| `CH_EDGE_TB` | top and bottom edges (a bar between) | `=` | — | — | — | $5C |
| `CH_CORNER_TL` … `_BR` | square corners ┌ ┐ └ ┘ | `+` | $70 $6E $6D $7D | $70 $6E $6D $7D | frame pieces | └ $54 (left and lower) |
| `CH_ROUND_TL` … `_BR` | rounded corners ╭ ╮ ╰ ╯ | — | $55 $49 $4A $4B | — | $DB-$DD, $DF | — |
| `CH_TEE_*`, `CH_CROSS` | ├ ┤ ┬ ┴ ┼ | `+` | $6B $73 $72 $71 $5B | the same | — | — |
| `CH_STRIPES` | the title bar's stripes | `=` | — (`=` $3D) | — | $32 ($31, $33 others) | $47 (IIGS) |
| `CH_WINDOWS` | windows, overlapping | — | — | — | $36 | — |
| `CH_RULE_TEXT` | text with a line above (a menu bar) | — | — | — | $40-$7F | — |

### Fills

| Name | Function | ASCII | PETSCII graphics | PETSCII text | chars14_mac | MouseText |
| --- | --- | --- | --- | --- | --- | --- |
| `CH_SOLID` | solid block | `#` | reversed space $A0 | $A0 | $00 | ▉ $4E (7/8) |
| `CH_GREY` | grey, 50% | `:` | ▒ $66 | ▒ $66 | $01-$04 (four patterns) | checker $57, inverse $56 |
| `CH_GREY_HALF` | grey, half the cell | — | $5C (left), $68 (bottom) | $5C, $68 | — | — |
| `CH_DIAG` | diagonal stripes | `/` | ◤ $69, ◥ $5F | ▨ $5F, $69 | — | — |
| `CH_LINES` | line patterns | `=` | — | — | $2C, $31-$33 | — |

### Objects and text

| Name | Function | ASCII | PETSCII graphics | PETSCII text | chars14_mac | MouseText |
| --- | --- | --- | --- | --- | --- | --- |
| `CH_FOLDER` | a folder (directory) | `/` | — (mb64m: ♦ $5A) | — | $0D | $58 + $59 (two cells) |
| `CH_PROG` | a program | `*` | — (mb64m: ● $51) | — | $0E (a window) | — |
| `CH_DOC` | a document | — | — (mb64m: ○ $57) | — | — (Minibench draws $E0) | — |
| `CH_DISK` | a disk, a disk image | — | — (mb64m: ▒ $66) | — | — (Minibench draws $E1) | — |
| `CH_DIAMOND` | a diamond (a bullet) | — | ♦ $5A | — | — | ◆ $5B |
| `CH_BULLET` | a dot (a bullet) | `*` | ● $51 | — | — | — |
| `CH_ELLIPSIS` | ellipsis … | `...` | — | — | $3B, $DE | … $49 |
| `CH_LOGO` | the system's logo | — | — | — | $3C-$3F (four cells) | apples $40, $41 |
| `CH_POUND`, `CH_PI` | £, π | — | £ $1C, π $5E | £ $1C | — | — |
| `CH_SUITS` | ♠ ♥ ♣ ♦ | — | $41 $53 $58 $5A | — | — | — |
| `CH_RUNNER` | a running man (IIc only, dropped) | — | — | — | — | $46 + $47 |
| — | lower-case letters | yes | — | yes | yes ($C1-$DA) | (the Apple's own) |
| — | reverse video | — | $80-$FF | $80-$FF | — (paper colour instead) | inverse text |

### What is missing where

- **No set has everything.** A down arrow, a right arrow, a check mark, a folder and a document are what a file chooser or a dialog needs most; the ROM graphics set has none of them, the text set only the check mark.
- **chars14_mac** lacks: left and right arrows, RETURN, a busy sign, scroll arrows for left and right, a document and a disk (Minibench draws its own into $E0-$E1), a diamond or bullet. Its spare codes $E0-$FF (32) are the place for them.
- **MouseText** lacks check boxes and radio buttons (it has the check mark), corners other than └, a close box and window pieces: Apple IIe programs drew windows from its edge pieces and inverse text.
- **PETSCII graphics** has the frames (square and rounded corners, tees, edges, quarter blocks) and fills, the ball and circle for radio buttons, but no arrows except ↑ and ←, no check mark, no folder.
- **PETSCII text** keeps the frames, square corners and fills, gains ✓, and loses ●, ○, ♦ and the rounded corners: the ROM-font builds that show lower case need other stand-ins for radio buttons and icons (`( )`, `(*)`, `/`).
- **ASCII** stand-ins (the ASCII column) are for a build with no graphics at all, and for files.

## Controls

**Buttons**: a word with a space on each side, light grey; its key character light blue (normally the first letter: ` RUN `, ` LIST `). A button that shows a state is lit cyan when on (the current drive). Buttons for alternatives sit side by side with no gap (` 8  9  10  11 `). Clicking a button and pressing its key do the same.

**Lists**: one item per row, the chosen one lit cyan across the row. Small icons left of the names where they help (folder, program, disk, document). The last column holds the scroll arrows, both shown whenever the list is longer than the screen. Keys: CRSR up/down one item, CRSR left/right or F3/F5 a page, HOME the first item. Mouse: click chooses, double-click opens or runs, the arrows scroll. Joystick: up/down choose, fire opens or runs.

**Fields** (Sonido64): one per line, the value as hex and as a readable unit (Hz, ms, %). CRSR up/down choose the field, left/right change the value (bigger steps with SHIFT); hex can be typed. Mouse: click a field, then drag left/right with the button held (small steps first, bigger the further). Switches are check boxes or radio buttons, toggled by a click.

**Messages and questions**: on the bottom line (above).

**Picking** (a target for an action: a slot to store into, the next effect of a chain): the pointer becomes an orange hand and a message says what to pick; a click picks; a key cancels.

## Keys used everywhere

| Key | Meaning |
| --- | --- |
| CRSR keys | move; left/right also change a value |
| RETURN | open, run, play with the chain |
| HOME | the first item |
| F3 / F5 | a page up / down (F1, F7 for the program's own uses) |
| DEL | back up, or delete what is chosen (as fits the program) |
| RUN/STOP | cancel; held while a program ends: stay in BASIC |
| a button's key | that button |

### C= + key: the program-wide commands

The C= key is the modifier for commands that work the same in every program, as the command key on a Mac or Ctrl on a PC, with the same letters:

| Keys | Command |
| --- | --- |
| C= + Q | quit (asks first when there are unsaved changes) |
| C= + O | open: load a file |
| C= + W | close what is open (asks first when there are unsaved changes) |
| C= + N | new: start an empty one |
| C= + S | save |
| C= + X | cut |
| C= + C | copy |
| C= + V | paste |
| C= + Z | undo |

A program uses those that fit it and gives nothing else these keys. Built so far: C= + Q (Sonido64; Minibench when MB_QUIT is set), C= + O and C= + S (Sonido64, as its labelled keys L and S, which stay: a key named on screen is preferred). (With C= held, GETIN gives the key's graphic character: C= + Q is $AB.)

## Input devices

- **Keyboard**: the KERNAL's scan, read with GETIN; held keys repeat.
- **Mouse**: a 1351 in port 1, proportional mode (the SID's POT registers, read once a frame). A hardware sprite pointer, kept inside the screen. Left button clicks; right button is a second action (Sonido64: stop). It must not disturb a joystick in port 1 when no mouse is there.
- **Joystick**: port 2, or port 1 until a mouse is seen. Directions repeat while held; fire is the main action.

The shared code for all three is in `common/ports.inc`.

## Typing a name

A file name (or another short name) is typed on the bottom line, as Sonido64 does it:

```
LOAD SONIDO64_                 RETURN, STOP
```

- What it is for, then the name, starting from the current one (the file loaded, the effect's name) with the cursor after it; the keys to finish at the right.
- Typed characters are added at the end, DEL removes the last one; at most 16 characters (or fewer where the thing named is shorter); characters the drive would misread (`" * , : = ? @`) are refused.
- RETURN does it; RUN/STOP, or a click anywhere, cancels.

## Choosing a file

Two ways, one or both per program:

- **Typing its name**, as above: always there, and cheap.
- **A file chooser**: a small Minibench. It behaves like Minibench wherever it can, so what is learnt in one works in the other: the directory of the current drive as a list, going into directories and disk images, the parent, drives 8-11, the same keys (CRSR, F3/F5, HOME, RETURN, DEL or ←, 8 9 0 1, RUN/STOP), Its look is Minibench's: the theme's colours (GUI.md, Colours), the text reversed so the colour RAM is the paper, as with chars14_mac; the screen's own colours come back at the end. And the mouse as in Minibench (click a file to choose it, a double click opens it, the arrows at the right scroll, the keys named on the bottom line can be clicked). Later: icons, the hiding of unimportant files ([SYS.md](SYS.md), File types), the joystick. The answer is a path from the directory the chooser started in (sd2iec / CMD syntax: `/GAMES/SUB/:FILE`, `/←/:FILE` for a parent), and the drive is put back in that directory. Going above the start needs the directory's name, which the drive gives as the directory listing's header; where it gives none (the root of VICE's host-folder drive) the chooser stays below.

  Built: `common/chooser.inc`, in the ROM font, about 2.6 KB of code with the mouse (and `common/ports.inc`) and 3.3 KB of data (144 entries); while it runs it has its own raster IRQ, to read the mouse once a frame, and puts back the one there was; `CHOOSE` (`cmds/choose.s`) is an example command that prints the chosen file as it can be loaded (`"/GAMES/:FOO",8`). Because of its size it is a **build-time option**: the editor's TPA build has it (and leaves it out for a smaller version), its resident build has not; Sonido64 could have it the same way.

## Selections and the clipboard

Where text or items can be chosen in a range (the editor's text, planned):

- SHIFT + CRSR, or dragging with the mouse, selects; the selection is lit as the chosen item is (cyan, or reversed with the ROM font).
- DEL with a selection deletes it; typing replaces it.
- C= + X cuts the selection to the clipboard, C= + C copies it, C= + V pastes at the cursor: the way to move text around.
- C= + Z undoes, as many steps back as memory allows.

## Shared code and building blocks

`common/`: `sys.inc` (the ROM entry points and system variables the programs use) and `rom.inc` (the full reference they are taken from, documented and undocumented apart), `theme.inc` (colours), `font.inc` (font codes, the `fcode` and `stext` macros for text in the source), `text.inc` (writing text and numbers to the screen), `ports.inc` (the control ports, mouse movement, the pointer). A new program starts from these and from the layout above.

## Aims not yet reached

- One way to ask a question and to type a name (Sonido64 and Minibench each have their own).
- The C= + key commands in every program (only C= + Q so far).
- Help on screen: a key that shows all keys.
- A short sound for a click or an error, as an option (Sonido64 has the driver).
- Fonts as build-time variants (above): Sonido64 in the ROM font, the lower-case set, one build option shared by all programs (Minibench has its own, `MB_ROMFONT`).
