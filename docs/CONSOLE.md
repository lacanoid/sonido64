# SCREEN, the console driver

A console for run64 "with the fancy stuff we are developing" (the user). **SCREEN 0.01** is built (`cmds/screen.s`, the names `common/screen.inc`): the mouse and its pointer for every program, and the text on a hires bitmap as an option. Standalone, installed from CLI; xdos64 not needed. Raster lists and screen dragging are the next build.

```
SCREEN          install (again: its vectors hooked again)
SCREEN BITMAP   install, the bitmap part too, switched on
SCREEN ?        what is there
SCREEN OFF      remove: the vectors as found, the slots free
SCRTEST [C]     the test: the mouse on the top line; C the bitmap's colours first
```

## Where

| Memory | What |
| --- | --- |
| DRIVER0-2, $C800-$CAFF | the driver, 650 bytes: a driver's header ([XDOS.md](XDOS.md#device-drivers): `DC_POINTER`, kind 1 the 1351), "SC" and the version, the mouse's bytes, the code. With the core: `DRV_MAP` bits 0-2 (refused when taken) |
| $02C0-$02FF | the pointer's picture (sprite block 11), its colour in the 64th byte |
| EDITOR, $C000-$C50A | the bitmap part, 1291 bytes (SCREEN BITMAP only) |
| $E000-$FF3F, $D800-$DBE7, $D000-$D3E7, $DC00 | the bitmap (under the KERNAL), its colours, a copy of the text it shows, the pointer's picture (under I/O): VIC bank 3 |

Two pages were the aim; 650 bytes take three (the vectors, RUN/STOP + RESTORE, the wheel and the double click cost about 140 of them).

## The driver

- **One IRQ**: CINV, the KERNAL's 60 a second, then the IRQ it found. Each: the 1351 in port 1 read (ports.inc's `mdelta`), the pointer moved, the buttons, the clicks, the wheel, the cell under the pointer, then `SC_FRAME` (an RTS; the bitmap's drawing, later the raster list).
- **The fixed bytes** (`common/screen.inc`): `SC_X` `SC_Y` (16 bits), `SC_BTN` (`MB_LEFT` $10, `MB_RIGHT` $01), `SC_CLICK` (bit 0 a left click, 1 a double, 2 a right; the program clears it), `SC_WHEEL` (notches, signed), `SC_COL` `SC_ROW`, `SC_SEEN`, `SC_SHOW` (0 hides the pointer), `SC_HOT`, `SC_TICK`, `SC_MODE`, `SC_PAPER`. The functions by the header (`sc_call`): `SF_HOOK` (the vectors in again), `SF_SHAPE` (A/X a picture of 64 bytes, its colour last; Y the hot spot's x). `sc_find` says whether SCREEN is there; without it a program uses its own `ports.inc`.
- **A joystick in port 1** is never a mouse: nothing counts until the POT lines have moved.
- **Clicks type nothing**: while the mouse holds a line of port 1 low, KEYLOG makes the KERNAL's scan find no key (a 1351's left button reads as SHIFT and SPACE, the wheel's lines as CTRL).
- **The pointer** is sprite 7, while the VIC shows the screen SCREEN draws on: taken when sprite 7 is off, left alone when a program has put its own pointer there (ports.inc's, at $07FF): a program with its own pointer goes on as before.
- **RUN/STOP + RESTORE** is done as the KERNAL does it (RESTOR, IOINIT, CINT, BASIC's warm start), with SCREEN hooked again: it stays. The double click's time is PREFS' (`KEEP_PREFS2`).

## The bitmap

The KERNAL's screen editor goes on at $0400 as ever (CHRIN, the cursor, LIST); the IRQ compares 5 rows an IRQ with the copy and draws what changed into the bitmap, in the ROM's font (the case as $D018 says). A scroll is seen at once (the screen's row 0 found in the copy) and the bitmap, colours and copy moved up. Each cell's colours: ink (the colour RAM) high, paper low; printing sets the cell's paper (`SC_PAPER`), typing keeps it, CLR clears to it.

- **CHR$(2)** on, **CHR$(130)** off, **CHR$(1)** and a colour's code: the paper (as the ink's codes).
- **Only with the RAM under the KERNAL free**: with xdos64's nucleus SCREEN BITMAP says `?NO BITMAP WITH XDOS64`.
- A program that sets the VIC itself takes the screen: SCREEN goes back to text, unwritten.
- Slow parts: a scroll moves the bitmap's 7.7 KB (about 0.1 s a line: LIST runs at about 8 lines a second), and the comparing costs about 15% of the CPU while it is on.
- A new line's cells take the paper set when it scrolled in: set the paper, then RETURN, for a bar the whole width (as SCRTEST does).

![SCRTEST C: 16 inks on 4 papers, reversed, scrolled](img/screen_bitmap.png)

## What a program must do to keep SCREEN

Leave DRIVER0-2 ($C800-$CAFF) and $02C0-$02FF alone (with the bitmap: EDITOR, $D000-$DFFF's RAM and $E000-$FFFF too), and chain the IRQ (restore CINV as found). **Not yet**: CHECKLIST ($C100-$CBFF), MIDIPLAY ($C000-$CBA0), READ (to $CBFF), FBLINE ($C100-$CBFF) write there: `SCREEN OFF` first (or they move, [XDOS.md](XDOS.md#device-drivers)); txed64 ($C000-$C613) clashes with the bitmap part only. A shell could do it by the `#E` letter.

## Next

The full build: the raster list ([RASTER.md](RASTER.md), raster.inc's 623 bytes) and the pull-down screen (Bench's) in EDITOR, with the raster IRQ in place of CINV. **Bench** would drop its own `ports.inc` pointer and its dragging for SCREEN's (not yet converted). Bitmap mode later: the chars14_mac font, 80 columns.
