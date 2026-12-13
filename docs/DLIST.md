# Display lists

`common/dlist.inc`: one raster IRQ that runs a **display list** down the frame: a list of entries saying "at line n, store these bytes; call this; go on there". A program writes its raster effects (colour bars, a text screen over a bitmap, two fonts, the open border) as data instead of a chain of IRQ routines, and changes them between frames by changing the data. The demo **DLIST** (in DEMOS on the .d81) shows four lists. Part of the [system](SYS.md); interrupts in general: [DEVICES.md](DEVICES.md#interrupts-and-timing).

From the first run64's raster demo (`demos/raster.s`, [github.com/lacanoid/run64](https://github.com/lacanoid/run64)): the same idea (a list read by the IRQ, each entry's first word saying what it is), done again with 9-bit lines (the whole PAL frame), a real END, several stores at once, JUMP, a list swapped between frames without tearing, the KERNAL's IRQ once a frame where the list says, and everything put back when the program stops ([FROM-RUN64.md](FROM-RUN64.md)).

## The format

An entry starts with a word (low byte first); its high byte says what it is.

| Word | Entry | Then | Does |
| --- | --- | --- | --- |
| $0000-$01FF | **WAIT** | – | waits for that raster line (0-311 PAL, 0-262 NTSC); the entries after it run from that line's start |
| $0200 | **END** | – | the frame's end: the list starts again at line 0 (the one given by `dl_set`, if any) |
| $0201 | **KERNAL** | – | the KERNAL's IRQ (the keys, the clock, the cursor) when this IRQ ends; once a frame |
| $0202 | **JUMP** | a word | goes on in the list there |
| $0203 | **POKES** | a word (addr), a byte (n), n bytes | stored at addr, addr+1 ... addr+n-1 (any address) |
| $0300-$CFFF | **CALL** | – | that routine (JSR; it may use A, X, Y), then the list goes on |
| $D000-$FFFF | **POKE** | a byte | stored there (the VIC, the SID, the CIAs, colour RAM) |

A list's WAITs go down the frame; it ends with END (or a JUMP to a list that does). On NTSC a WAIT for a line the machine has not (past 262; 261 on the old 6567R56A) ends the frame there, as END: put KERNAL before such lines. A list is read with `(zp),y`, so it is at most 256 bytes; JUMP goes on in another (the demo's lists share one tail this way).

## The macros

In the program's source (ca65), after `.include "dlist.inc"`:

```
l_bars: DL_WAIT 16                      ; the top border's colour
        DL_POKE $D020, COL_FRAME
        DL_WAIT 66                      ; the line above text row 2
        DL_POKES $D020, 2, 2            ; $D020 and $D021 at once
        DL_CALL bar                     ; a routine of the program
        DL_JUMP l_tail                  ; go on there
l_tail: DL_WAIT 252
        DL_KERNAL
        DL_END
```

`DL_WAIT line` (0-311, checked), `DL_POKE addr, value` (a constant address from $D000 up makes a POKE, a lower one a POKES of one byte), `DL_POKES addr, v0 [, v1 ... v7]`, `DL_CALL routine` ($0300-$CFFF, checked), `DL_KERNAL`, `DL_JUMP list`, `DL_END`.

## Using it

- The program gives `DL_ZP`, 2 bytes of zero page (the list's address), before the include; `DL_LEAD` (3) may be set too.
- `jsr dl_start`, X/Y the list (low, high): it finds the last line (a frame at most), keeps CINV and puts its own IRQ there, turns CIA 1's timer IRQ off, keeps the VIC's IRQ mask and turns the raster IRQ on; the list runs from the next line 0.
- `jsr dl_set`, X/Y another list: shown from the next frame (at END). A program changing a list builds the next one in a second buffer and gives it to `dl_set`, so a frame never shows half of each. `dl_frame` counts the frames (ENDs): a main loop waits for it to change.
- `jsr dl_stop`: the IRQ as found (CINV, the VIC's IRQ mask, CIA 1's timer IRQ on). The registers the lists poked are the program's to put back; `sys_quit` ([app.inc](APPS.md)) puts back $D011, $D015, $D018, $D01A, $D020, $D021 (DLIST calls `dl_stop` from its `quit_hook`).
- With KERNAL once a frame in the list, TIME counts frames (50 a second on PAL, 60 on NTSC) and the keys are scanned as usual; without it, neither.
- The hardware by its own names (`DL_CTRL1`, `DL_RASTER`, `DL_IRR`, `DL_IMR`, `DL_ICR1`), CINV from `sys.inc`.
- Size: 623 bytes of code, 17 of BSS.

## Timing

No stable raster (to the cycle) yet: the colours change at the start of a line, not at an exact cycle.

- A WAIT for a line more than `DL_NEAR` (5) lines ahead sets the raster IRQ `DL_LEAD` (3) lines before it and ends this IRQ; a nearer one is waited for at once (the CPU spins).
- Then up to two POKEs after the WAIT are read in advance, the line is waited for on the raster, and they are stored at about cycles 6-12 and 10-16 of it: in the horizontal blank and the left border's first pixels (the 40 columns start at cycle 17). A background colour changes cleanly at the line's start; a border colour may flicker a few pixels at the left edge.
- Later entries take about 45 cycles each (a third POKE near the line's end, a fourth in the next line); a POKES about 50 and 20 a byte.
- From one WAIT's stores to the next one's: about 3 lines on PAL with two POKEs each. So WAITs 4 lines apart come on time; nearer ones come late (measured in VICE, PAL and NTSC: every WAIT of the demo's lists on its line).
- A bad line (in the text, the first line of each row: 51 + 8r with YSCROLL 3) stops the CPU from cycle 12 for 40 cycles: a WAIT on one, or just below one, may come late. WAIT for 50 + 8r (the line above a row) for clean colour bars, and do a mode change (bitmap, font) on a row's last line.
- The KERNAL's IRQ runs with interrupts on, so a raster IRQ due meanwhile still comes (put KERNAL where the list has room after it: the demo's at 252, or 249 before the open bottom border).

## The demo, DLIST

`cmds/dlist.s`, 0.01, in DEMOS on the .d81 (not on the .d64). The title bar, a text, and four lists, chosen with 1-4 (the bar's keys, the chosen one lit; the status line says what it is); Q, RUN/STOP, C= + Q back to the shell. All four start with the same entries (the top border, the theme's colours, 25 rows, the upper-case font) and end with the same tail (a JUMP), so any list can follow any other.

1. **BARS**: a WAIT and 2 POKEs a text row (border and background), 22 colours, at 66 + 8i.
2. **SPLIT**: rows 0-9 in the ROM's upper-case font, 10-14 in its lower case ($D018 at 130), rows 16-23 a hires bitmap ($D011 and $D018 at 178: two sine curves), text again at 241.
3. **BORDER**: the top and bottom borders opened (24 rows at 249, 25 again at the top), colour bars in them, 4 lines each (PAL: 22-49 and 253-300; NTSC shows 41-50 and 253-262).
4. **MOVE**: a CALL draws a 16-line bar (a routine polling the raster, border and background); the main loop moves it on a sine, writing the line into a second copy of the list and swapping them with `dl_set` each frame.

Tested in VICE (x64sc 3.8, PAL and NTSC, true drive 1581): each list on its lines (the stores' lines recorded in a debug build), the pictures as meant, back to BASIC with CINV ($EA31), $D011, $D018, $D01A, $D020, $D021 and CIA 1 as before, TIME counting, the cursor and keys working; with and without xdos64 loaded. Not yet on the real machine (TO TEST, `RELEASE2.CHK`).

## Splits: a band in another font or mode

A list of two WAITs: at the band's top its $D018 (the ROM's set), $D021, and $D011 or $D016 for a mode; at its bottom the window's again, then KERNAL and END. Each WAIT goes in a **plain row**, a row of blank paper cells ($A0: all paper in chars14_mac and the ROM sets alike; in ECM a blank on $D023, set to the paper; in multicolour hires while the paper is below 8), so a store a line or two late never shows.

- **PUZZLE** (0.06): the board's rows in the ROM's upper case set on the picture's colour (a byte of the list, changed with the picture); WAITs 70 and 238, in the tray's edge rows 2 and 23.
- **UILAB** (0.21, S or FX's SPLITS: `cmds/uisplit.inc`): rows 6-19 as PETSCII, the lower case set, ECM, multicolour text; WAITs 94 and 214 (rows 5 and 20), a list per example swapped with `dl_set`. No bitmap band: bank 0's bitmap places hold UILAB's code and font.

## UILAB's raster IRQs as a display list

UILAB's screen dragged down ([GUI.md](GUI.md#experiments-2026-12-12), `cmds/uidrag.inc`) chains 3-4 raster IRQs by hand, each setting the next. As a display list (a migration for later; uidrag.inc is not changed now):

```
dg_list: DL_WAIT 14                     ; vertical blank: 25 rows, black above
         DL_POKE $D011, $1B
         DL_POKE $D021, 0
         DL_CALL dg_step                ; the REU's step
         DL_KERNAL
         DL_WAIT 46                     ; the bitmap's registers
         DL_POKES ...
dg_split: DL_WAIT 48                    ; 51 + 8d - 3: written by the drag
         DL_CALL dg_text                ; waits for the last bitmap line, then $D011 $DD00 $D018
         DL_WAIT 249                    ; 24 rows: the borders stay open
         DL_POKE $D011, $13
         DL_WAIT 251
         DL_POKE $D021, paper
dg_edge: DL_WAIT 299                    ; the dragged screen's bottom edge
         DL_POKE $D021, border
         DL_WAIT 300                    ; PAL: black below
         DL_POKE $D021, 0
         DL_END
```

With the screen one row down the split's WAIT is 2 lines after 46: late (above, Timing), so the bitmap's registers would go into the same entry there. The drag changes two WAITs (the split, the edge) in a second copy and swaps with `dl_set`. The split's exact timing (stores at cycles 55-69, between the last bitmap fetch and the bad line) stays a CALL of its own; KERNAL at 14 keeps the long work (the REU's step) where it is now.

## Later: a screen driver

Planned (the user, 2026-12-13: "raster splits, screen dragging and display list interpreter it uses we plan to later use together to make a better screen driver, that could also do some mouse functions"). One driver, in the core, owns the raster IRQ and runs one display list a frame, built from what programs ask for instead of each program's own IRQ code:

- **Splits**: bands of rows, each with its character set, mode and colours (`$D018`, `$D011`, `$D016`, `$D021`), as PUZZLE's PETSCII board between chars14_mac rows (`common/split.inc`) and UILAB's SPLITS page.
- **Screens dragged**: a screen pulled down over another, the split line following the mouse, as UILAB's slides do (Amiga-like screens).
- **The mouse**: the pointer read and drawn in the same IRQ (the 1351 in port 1, `common/ports.inc`), kept above every split; what lies under the pointer (which band, which cell) found by the driver; a drag of a split line handled there.
- **Its cost**: what the programs carry today moves into one place; the list itself is data. To design: where it lives (the nucleus is small; the library under the KERNAL or the REU, run as a part brought in), and how a program hands it its bands.
