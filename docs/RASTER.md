# RASTER: display lists

**RASTER** (`common/raster.inc`; DLIST until 2026-12-13): one raster IRQ that runs a **display list** down the frame: a list of entries saying "at line n, store these bytes; call this; go on there". A program writes its raster effects (colour bars, a text screen over a bitmap, two fonts, the open border) as data instead of a chain of IRQ routines, and changes them between frames by changing the data. The demo **RASTER** (in DEMOS on the .d81) shows four lists. Two lists at once, the screen above and the screen below a split line, merged on the fly: [below](#two-lists-two-screens). Part of the [system](SYS.md); interrupts in general: [DEVICES.md](DEVICES.md#interrupts-and-timing).

From the first run64's raster demo (`demos/raster.s`, [github.com/lacanoid/run64](https://github.com/lacanoid/run64)): the same idea (a list read by the IRQ, each entry's first word saying what it is), done again with 9-bit lines (the whole PAL frame), a real END, several stores at once, JUMP, a list swapped between frames without tearing, the KERNAL's IRQ once a frame where the list says, and everything put back when the program stops ([FROM-RUN64.md](FROM-RUN64.md)).

## The format

An entry starts with a word (low byte first); its high byte says what it is.

| Word | Entry | Then | Does |
| --- | --- | --- | --- |
| $0000-$01FF | **WAIT** | – | waits for that raster line (0-311 PAL, 0-262 NTSC); the entries after it run from that line's start |
| $0200 | **END** | – | the frame's end: the list starts again at line 0 (the one given by `rs_set`, if any) |
| $0201 | **KERNAL** | – | the KERNAL's IRQ (the keys, the clock, the cursor) when this IRQ ends; once a frame |
| $0202 | **JUMP** | a word | goes on in the list there |
| $0203 | **POKES** | a word (addr), a byte (n), n bytes | stored at addr, addr+1 ... addr+n-1 (any address) |
| $0204 | **AT** | a word (line) | two lists: a WAIT for that line of the frame, not moved by the split |
| $0205 | **LATE** | a word (routine) | two lists: that routine at this IRQ's end, interrupts on, before the KERNAL's |
| $0206 | **SOON** | a word (line) | with `RS_SOON`: a WAIT with no lead, the IRQ at the line itself and nothing spun for (one 2 lines ahead or nearer is spun for): many IRQs a frame cost less ([SPRITES.md](SPRITES.md)'s multiplexer) |
| $0300-$CFFF | **CALL** | – | that routine (JSR; it may use A, X, Y), then the list goes on |
| $D000-$FFFF | **POKE** | a byte | stored there (the VIC, the SID, the CIAs, colour RAM) |

A list's WAITs go down the frame; it ends with END (or a JUMP to a list that does). On NTSC a WAIT for a line the machine has not (past 262; 261 on the old 6567R56A) ends the frame there, as END: put KERNAL before such lines. A list is read with `(zp),y`, so it is at most 256 bytes; JUMP goes on in another (the demo's lists share one tail this way).

## The macros

In the program's source (ca65), after `.include "raster.inc"`:

```
l_bars: RS_WAIT 16                      ; the top border's colour
        RS_POKE $D020, COL_FRAME
        RS_WAIT 66                      ; the line above text row 2
        RS_POKES $D020, 2, 2            ; $D020 and $D021 at once
        RS_CALL bar                     ; a routine of the program
        RS_JUMP l_tail                  ; go on there
l_tail: RS_WAIT 252
        RS_KERNAL
        RS_END
```

`RS_WAIT line` (0-311, checked; or `RS_LAST(n)`, [by the machine](#lines-by-the-machine)), `RS_POKE addr, value` (a constant address from $D000 up makes a POKE, a lower one a POKES of one byte), `RS_POKES addr, v0 [, v1 ... v7]`, `RS_CALL routine` ($0300-$CFFF, checked), `RS_KERNAL`, `RS_JUMP list`, `RS_END`; with `RS_TWO`, `RS_AT line` and `RS_LATE routine`; with `RS_SOON`, `RS_SOON line`.

## Using it

- The program gives `RS_ZP`, 2 bytes of zero page (the list's address), before the include; `RS_LEAD` (3) may be set too.
- `jsr rs_start`, X/Y the list (low, high): it finds the last line (a frame at most), keeps CINV and puts its own IRQ there, turns CIA 1's timer IRQ off, keeps the VIC's IRQ mask and turns the raster IRQ on; the list runs from the next line 0.
- `jsr rs_set`, X/Y another list: shown from the next frame (at END). A program changing a list builds the next one in a second buffer and gives it to `rs_set`, so a frame never shows half of each. `rs_frame` counts the frames (ENDs): a main loop waits for it to change.
- `jsr rs_stop`: the IRQ as found (CINV, the VIC's IRQ mask, CIA 1's timer IRQ on). The registers the lists poked are the program's to put back; `sys_quit` ([app.inc](APPS.md)) puts back $D011, $D015, $D018, $D01A, $D020, $D021 (RASTER calls `rs_stop` from its `quit_hook`).
- With KERNAL once a frame in the list, TIME counts frames (50 a second on PAL, 60 on NTSC) and the keys are scanned as usual; without it, neither.
- The hardware by its own names (`RS_CTRL1`, `RS_RASTER`, `RS_IRR`, `RS_IMR`, `RS_ICR1`), CINV from `sys.inc`.
- Size: 623 bytes of code, 17 of BSS; with `RS_TWO` 818 and 27; with `RS_SOON` 670 and 19 (without it, the same bytes as before); `RS_LASTS`, `RS_BUDGET`: [below](#lines-by-the-machine).

## Timing

No stable raster (to the cycle) yet: the colours change at the start of a line, not at an exact cycle.

- A WAIT for a line more than `RS_NEAR` (5) lines ahead sets the raster IRQ `RS_LEAD` (3) lines before it and ends this IRQ; a nearer one is waited for at once (the CPU spins).
- Then up to two POKEs after the WAIT are read in advance, the line is waited for on the raster, and they are stored at about cycles 6-12 and 10-16 of it: in the horizontal blank and the left border's first pixels (the 40 columns start at cycle 17). A background colour changes cleanly at the line's start; a border colour may flicker a few pixels at the left edge.
- Later entries take about 45 cycles each (a third POKE near the line's end, a fourth in the next line); a POKES about 50 and 20 a byte.
- From one WAIT's stores to the next one's: about 3 lines on PAL with two POKEs each. So WAITs 4 lines apart come on time; nearer ones come late (measured in VICE, PAL and NTSC: every WAIT of the demo's lists on its line).
- **A missed line**: the wait for a line compares the raster for equality, so a line the CPU gets no cycle of is missed, and the wait goes on a frame; each frame alike, it never ends. A bad line with 7 sprites starting on it is such a line (BALLS 0.10, 40 balls falling past its split at 67: frozen in VICE). With `RS_SOON` the wait is for the line or later (about 4 cycles later on the line); without it as before.
- A bad line (in the text, the first line of each row: 51 + 8r with YSCROLL 3) stops the CPU from cycle 12 for 40 cycles: a WAIT on one, or just below one, may come late. WAIT for 50 + 8r (the line above a row) for clean colour bars, and do a mode change (bitmap, font) on a row's last line.
- The KERNAL's IRQ runs with interrupts on, so a raster IRQ due meanwhile still comes (put KERNAL where the list has room after it: the demo's at 252, or 249 before the open bottom border).

## Lines by the machine

The user (2026-12-18, after SYSINFO's and Bench's NTSC bugs): "in general programs should know from the type of the machine where bottom of screen interrupts go. perhaps a case/feature for RASTER?" A frame has 312 lines on PAL, 263 on NTSC, 262 on old NTSC; an IRQ set near 251 runs past NTSC's last line when it is long, and a wait for lines 256 and up then never ends. Built in 0.76 (`common/lines.inc`, names only):

- **`RS_TOP`** (0, the top border: where a long IRQ goes; ports.inc's `MOUSE_LINE`, Bench's and SYSINFO's IRQ lines), **`RS_BOTTOM`** (251, the first line under the text), **`RS_LAST(n)`** (n lines, 1-200, before the frame's end), **`RS_VBLANK`** (`RS_LAST(12)`: PAL 300, NTSC 251, old NTSC 250; never a line of 256 and up on NTSC).
- **`RS_LAST(n)` in a list** (`RS_LASTS = 1` before the include; 18 bytes, 21 with `RS_TWO`): its word is $200 - n (bit 8 set, a low byte past PAL's 311, so no line of a frame), made the frame's lines - n as the IRQ reads the WAIT, AT or SOON, from `rs_max` (`rs_start`'s count of the lines, interrupts off for it with `RS_LASTS`); in B a line of the frame, as AT. No table, no pass over the list at install: lists swapped or built by CALLs work alike. The RASTER demo's BORDER ends with `RS_AT RS_LAST(11)` (PAL 301).
- **The budget check** (`RS_BUDGET = 1`, debug builds; 103 bytes, 5 of BSS): each IRQ's start and end line, the KERNAL's part too (its RTI comes back to raster.inc through a pushed frame); `rs_over` counts the IRQs that started before line 262 and ended on or past it, or wrapped past the frame's end: too long for the old NTSC, seen on PAL. `rs_bmax` the latest end line.
- Programs' own IRQs (not raster.inc) use the constants; their lines at 251 (CHECKLIST, KLANG, READ ...) are short IRQs and stay.

VICE (x64sc 3.10, PAL, NTSC, old NTSC; a test list recording the line of each CALL): `RS_LAST(20)` on 293, 244, 244 (292, 243, 242 asked: the CALL a line or two after the WAIT), `RS_VBLANK` on 301, 252, 251; `rs_over` 0 for an IRQ at 230 spinning 25 lines on PAL, 50 a second for 40 lines (to 270), and on NTSC 30 a second already for 25 (the KERNAL's then past 262). The RASTER demo's five lists, PUZZLE, Bench with a fake mouse: as before on all three.

## The demo, RASTER

`cmds/raster.s`, 0.05 (0.01 as DLIST; 0.05 `RS_LAST`), in DEMOS on the .d81 (not on the .d64). **A GUI app** since 0.03 (the user, 2026-12-14: "raster demo in GUI mode with gui64 font and screen dragging and mouse", "but try to not overcomplicate RASTER"): the GUI64 skin as PUZZLE's (chars14_mac, the theme's colours, the title bar with its close box, a button bar), the mouse (`common/ports.inc`, the pointer sprite), and its screen dragged. The bar: NEXT (N, SPACE: the next list; 1-5 one of them), METER (M), QUIT (the close box, Q, RUN/STOP, C= + Q: back to the shell, `APP_QUITFX`), and PAL or NTSC (from `app_caps`); the status line says what the list is.

**Two lists at once** (RS_TWO), always: list A, the same in every example, is the screen behind and the drag; list B, the example, is the window from its top down. A: the border and background at 14 (the frame colour, or black when dragged), KERNAL, then at 46 a CALL that sets B's line (`rs_split` = 48 + 8 x rows dragged) and, when dragged, **FLD** (flexible line distance): for each line above the window YSCROLL is set so no row starts (no bad line), the background a band of colour, so the window comes down without a byte of the screen copied; YSCROLL 3 again and the window's row 0 starts 8 lines a row lower. Its bottom rows fall off the frame. B's WAITs are relative to its top, so every example moves with it.

1. **BARS**: a WAIT and 2 POKEs a text row (border and background), 22 colours.
2. **SPLIT**: another background from row 2, rows 10-15 in the ROM's upper case ($D018), 16-22 in its lower case, the GUI's font again at the status line (0.02's hires bitmap left out: it shared $3800 with the font).
3. **BORDER**: the top and bottom borders opened (24 rows at 249), colour bars in the bottom one.
4. **MOVE**: a CALL draws a 16-line bar on a sine; the list's two copies swapped with `rs_set` each frame.
5. **TWO**: the drag itself, automatic: the window going down 12 rows and back.

**Dragging**: the title bar held with the mouse brings the window to the pointer's row, back to the top when let go above it; D a row down, HOME back. **The meter** (M, the button lit): the border green while the IRQ's work runs (a hook before `rs_irq` on CINV, the border put back at the IRQ's end), so its share of each frame shows; FLD's lines are most of it when dragged. `raster.inc` is unchanged: what the GUI needs is in the demo. 5951 bytes (0.02: 2926), its own `cmds/raster.cfg` (the font at $3800).

0.03 tested in VICE (x64sc 3.8, PAL and NTSC): the five lists, the meter, the drag with a fake mouse (to row 10 and back, the close box, NEXT, METER clicked), D and HOME, back to BASIC with CINV ($EA31), $D011 and $D018 as before. 0.02:
Tested in VICE (x64sc 3.8, PAL and NTSC, true drive 1581): each list on its lines (the stores' lines recorded in a debug build), the pictures as meant, back to BASIC with CINV ($EA31), $D011, $D018, $D01A, $D020, $D021 and CIA 1 as before, TIME counting, the cursor and keys working; with and without xdos64 loaded. Not yet on the real machine (TO TEST, `RELEASE2.CHK`).

## Splits: a band in another font or mode

A list of two WAITs: at the band's top its $D018 (the ROM's set), $D021, and $D011 or $D016 for a mode; at its bottom the window's again, then KERNAL and END. Each WAIT goes in a **plain row**, a row of blank paper cells ($A0: all paper in chars14_mac and the ROM sets alike; in ECM a blank on $D023, set to the paper; in multicolour hires while the paper is below 8), so a store a line or two late never shows.

- **PUZZLE** (0.06): the board's rows in the ROM's upper case set on the picture's colour (a byte of the list, changed with the picture); WAITs 70 and 238, in the tray's edge rows 2 and 23. Since 0.08 also $D016 (multicolour), $D022 and $D023, and $D018 the tile font for a multicolour picture: five stores at 70 (lines 70-72), hires again at 238; the tray then black, below 8 so hires in multicolour too.
- **BOXES** (0.14): the GUI's rows text in bank 0, the playfield (rows 3-22) a hires bitmap in bank 1 or text with its own $D021; WAITs 70 and 238 in the plain rows 2 and 23, each storing $D011, $DD00 and $D021 (bytes of the list). The two first stores land as the 40 columns start, so for a few pixels one is in and the other not: the plain rows' code ($F0 + the paper) is a solid glyph in both banks' font place and, as a bitmap cell's colour byte over an empty bitmap row, the paper too; the bank goes first at the top, $D011 first at the bottom.
- **UILAB** (0.21, S or FX's SPLITS: `cmds/uisplit.inc`): rows 6-19 as PETSCII, the lower case set, ECM, multicolour text; WAITs 94 and 214 (rows 5 and 20), a list per example swapped with `rs_set`. No bitmap band: bank 0's bitmap places hold UILAB's code and font.

## Two lists, two screens

The user: "if display list driver (let's rename this to RASTER) could work with two lists at one, it could merge them on the fly, to combine two screens (first list stops when second one begins)". Built with `RS_TWO = 1` before the include:

- **A**, the screen above, is the list `rs_start` and `rs_set` give; **B**, the screen below, is at `rs_b`; **S**, the split line, at `rs_split` (2 bytes). A's entries run until a WAIT for S or later, or its END: A stops there. B's first entries run at S (B starts with no WAIT); its `RS_WAIT m` is line S + m: **B is written from its own top**, so a drag changes S only. `RS_AT n` is line n of the frame, in B too (the borders, PAL's 300). A line past the frame ends it, as on NTSC; B's END ends the frame, A starts again at line 0.
- `rs_split`'s high byte 2 or more: no B, one list as before (`rs_start` sets $FF). Set S and `rs_b` in a CALL of A, or with interrupts off. So a GUI layer can run it for any app: B the app's list, A the background's, S the drag ([SYS.md](SYS.md#the-background-screen-planned)).
- **One KERNAL a frame**: the first reached (A's) runs, a later one (B's) is skipped, so B may keep its own for when it runs alone. **LATE**: long work after the IRQ, interrupts on (UILAB: the REU's 50 DMAs), so the WAITs due meanwhile come on time; then the KERNAL's.
- **S near a bad line**: B's first stores are a WAIT's (cycles 6-16 of S): S not on a bad line of A's screen nor just below one; best on a row's last lines or in the border. A store exact to the cycle stays a CALL of B (UILAB's `dg_spl`).
- **Cost**: 195 bytes of code, 10 of BSS (818 and 27 in all). Without `RS_TWO` the driver is as before: PUZZLE builds to the same bytes.

**UILAB** (0.22, `cmds/uidrag.inc`): the dragged screen on two lists, its own chain of 3-6 IRQs gone. `dg_top`, a CALL at 14, sets S = 48 + 8d and picks the lists' JUMPs (bitmap or not, edge seen or not):

```
dg_la:  RS_WAIT 14                      ; A, the screen behind (vertical blank)
        RS_POKE $D011, $1B              ; 25 rows, black
        RS_POKE $D020, 0
        RS_POKE $D021, 0
        RS_CALL dg_top                  ; S, this frame's JUMPs
        RS_LATE dg_reu                  ; the REU's rows, interrupts on
        RS_KERNAL
        RS_JUMP dg_abm                  ; (not dragged: the END)
dg_abm: RS_WAIT 46                      ; the bitmap: $D011, $D018, $DD00
        ...
        RS_END                          ; B from S
dg_lb:  RS_POKE $D021, ink              ; B, UILAB's screen, at S
        RS_CALL dg_spl                  ; $D011 $DD00 $D018: cycles 55-69 of S + 2
        RS_AT 249                       ; 24 rows: the borders open
        RS_POKE $D011, $13
        RS_CALL dg_bot                  ; at 251 the paper below
        RS_JUMP dg_bed                  ; (edge not seen: dg_blo)
dg_bed: RS_WAIT 203                     ; its bottom edge: 251 + 8d
        RS_POKE $D021, border
dg_blo: RS_AT 300                       ; PAL: black (NTSC: past the frame)
        ...
```

Kept as code for its timing: the split's stores (a WAIT's come 40 cycles early), 251's paper (2 lines after 249: a WAIT that near comes late), NTSC's edge for d 2-3 after the last line (a CALL at 261). VICE (PAL, NTSC; REU and none; d 1-24, the screen behind in front, back): the picture as 0.21's line for line, but for the left border of the last bitmap line on some d (the split's 7-cycle jitter, as before). UILAB: 21,863 bytes before, 21,872 after (the driver's 195 more, the drag's IRQs 470 fewer, its lists and CALLs and the bigger drag steps). SPLITS uses the same driver, one list.

## Later: a screen driver

Planned (the user, 2026-12-13: "raster splits, screen dragging and display list interpreter it uses we plan to later use together to make a better screen driver, that could also do some mouse functions"). One driver, in the core, owns the raster IRQ and runs one display list a frame, built from what programs ask for instead of each program's own IRQ code:

- **Splits**: bands of rows, each with its character set, mode and colours (`$D018`, `$D011`, `$D016`, `$D021`), as PUZZLE's PETSCII board between chars14_mac rows (`common/split.inc`) and UILAB's SPLITS page.
- **Screens dragged**: a screen pulled down over another, the split line following the mouse, as UILAB's slides do (Amiga-like screens).
- **The mouse**: the pointer read and drawn in the same IRQ (the 1351 in port 1, `common/ports.inc`), kept above every split; what lies under the pointer (which band, which cell) found by the driver; a drag of a split line handled there.
- **Two lists** are a first step ([above](#two-lists-two-screens)); a program's settings byte may ask for a background screen the GUI then runs ([SYS.md](SYS.md#the-background-screen-planned)).
- **Its cost**: what the programs carry today moves into one place; the list itself is data. To design: where it lives (the nucleus is small; the library under the KERNAL or the REU, run as a part brought in), and how a program hands it its bands.
