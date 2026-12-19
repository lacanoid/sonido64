# SCREEN, the console driver

A console for run64 "with the fancy stuff we are developing" (the user). **SCREEN 0.06** (`cmds/screen.s`, the names `common/screen.inc`, the mouse's code `common/scmouse.inc`): the mouse and its pointer for every program; **FULL**, a raster list that programs can add to and the screen dragged down by its top row; the text on a hires bitmap as an option; a guard for the programs that write its memory; with a part, [PETSCII extensions](#petscii-extensions) in PRINT. Standalone, installed from CLI; xdos64 not needed.

```
SCREEN          install, small: the mouse alone (again: its vectors hooked again)
SCREEN FULL     install, the raster list too (EDITOR)
SCREEN BITMAP   install, the bitmap part too, switched on: LOW with xdos64, else HIGH
SCREEN BITMAP LOW|HIGH  the layout asked for: LOW ($2000, BASIC from $4001), HIGH ($E000)
SCREEN MOUSE    the mouse alone, much smaller and out of the way: no guard needed
SCREEN ?        what is there (from BASIC: CLI's `NAME ?` is its help)
SCREEN OFF      remove: the vectors as found, the slots free
SCRTEST [C|S]   the test: the mouse on the top line; C the bitmap's colours, S a split (FULL)
```

FULL and BITMAP both live in EDITOR, so one at a time (`?SCREEN OFF FIRST`), and SCREEN MOUSE refuses SCREEN and is refused by it the same way; BITMAP is the 0.01 part, with the guard and, since 0.06, two layouts.

## Where

| Memory | What |
| --- | --- |
| DRIVER0-2, $C800-$CAFB | the driver, 764 bytes: a driver's header ([XDOS.md](XDOS.md#device-drivers): `DC_POINTER`, kind 1 the 1351, 3 functions), "SC" and the version, the mouse's bytes, the code. With the core: `DRV_MAP` bits 0-2 (refused when taken) |
| $02C0-$02FF | the pointer's picture (sprite block 11, `P2_SPRITE`), its colour in the 64th byte |
| $02AB-$02BC | the guard's stub, while a program that writes EDITOR runs (18 bytes at `P2_STUB`; page 2's map: [MEMORY.md](MEMORY.md#page-2)) |
| $FE00-$FEBE, $FF40-$FFEF (under the KERNAL) | the guard: its start part (191 bytes; with the bitmap a copy in EDITOR instead) and its parked part (176) |
| $F200-$FCFF (under the KERNAL) | SCREEN's pages kept while parked (EDITOR's too with a part; $F300-$FDFF until 0.04) |
| EDITOR, $C000-$C5EF, $C780-$C79A | FULL: raster.inc (two lists), its IRQ, the drag, FLD, the PETSCII codes: 1520 bytes, 27 of raster.inc's variables |
| EDITOR, $C000-$C7FB | the bitmap part, the PETSCII codes, both layouts: 2044 bytes (the guard's copy in it) |
| HIGH: $E000-$FF3F, $D800-$DBE7, $DC00 | the bitmap (under the KERNAL), its colours, the pointer's picture (under I/O): VIC bank 3 |
| LOW: $2000-$3F3F, $0C00-$0FE7, $0801-$0804 | the bitmap, its colours (sprite 7's pointer at $0FFF, its picture at $02C0 as in text), the mark: VIC bank 0; TXTTAB $4001 |
| $D000-$D3E7 | (both) a copy of the text the bitmap shows (under I/O) |

The file is 7548 bytes (0.05: 7067, 0.04: 6765, 0.01: 2697).

## The driver

- **One IRQ**: CINV, the KERNAL's 60 a second (FULL: once a frame, below), then the IRQ it found. Each: the 1351 in port 1 read (ports.inc's `mdelta`), the pointer moved, the buttons, the clicks, the wheel, the cell under the pointer, then `SC_FRAME` (an RTS; the bitmap's drawing, FULL's row).
- **The fixed bytes** (`common/screen.inc`): `SC_X` `SC_Y` (16 bits), `SC_BTN` (`MB_LEFT` $10, `MB_RIGHT` $01), `SC_CLICK` (bit 0 a left click, 1 a double, 2 a right; the program clears it), `SC_WHEEL` (notches, signed), `SC_COL` `SC_ROW`, `SC_SEEN`, `SC_SHOW` (0 hides the pointer), `SC_HOT`, `SC_TICK`, `SC_MODE`, `SC_PAPER`, `SC_PART` (EDITOR: 0, 1 the bitmap, 2 FULL), `SC_PAUSE`, `SC_DRAG`; 0.02 moved them (`SC_SIG` at +5: a third function). The functions by the header (`sc_call`): `SF_HOOK` (the vectors in again), `SF_SHAPE` (A/X a picture of 64 bytes, its colour last; Y the hot spot's x), `SF_LIST` (FULL: A/Y a raster list). `sc_find` says whether SCREEN is there; without it a program uses its own `ports.inc`.
- **A joystick in port 1** is never a mouse: nothing counts until the POT lines have moved.
- **Clicks type nothing**: while the mouse holds a line of port 1 low, KEYLOG makes the KERNAL's scan find no key (a 1351's left button reads as SHIFT and SPACE, the wheel's lines as CTRL).
- **The pointer** is sprite 7, while the VIC shows the screen SCREEN draws on: taken when sprite 7 is off, left alone when a program has put its own pointer there (ports.inc's, at $07FF): a program with its own pointer goes on as before.
- **RUN/STOP + RESTORE** is done as the KERNAL does it (RESTOR, IOINIT, CINT, BASIC's warm start), with SCREEN hooked again: it stays (FULL's list started again). The double click's time is PREFS' (`KEEP_PREFS2`).

## The bitmap

The KERNAL's screen editor goes on at $0400 as ever (CHRIN, the cursor, LIST); the IRQ compares 5 rows an IRQ with the copy and draws what changed into the bitmap, in the ROM's font (the case as $D018 says). A scroll is seen at once (the screen's row 0 found in the copy) and the bitmap, colours and copy moved up. Each cell's colours: ink (the colour RAM) high, paper low; printing sets the cell's paper (`SC_PAPER`), typing keeps it, CLR clears to it.

- **CHR$(2)** on, **CHR$(130)** off, **CHR$(1)** and a colour's code: the paper (as the ink's codes).
- **Two layouts, one build** (0.06; the user, 2026-12-18: "ok, one build with both layouts"): HIGH under the KERNAL as before; LOW where the C128 has it ([MEMORY.md](MEMORY.md#memory-models-where-a-program-runs)). Not asked: LOW with xdos64 (its library under the KERNAL), else HIGH; `SCREEN BITMAP H` with xdos64: `?NO BITMAP HIGH WITH XDOS64`. Programs find it by `SC_BMP` (the bitmap's page, $E0 or $20, as the C128's `VM2`) and `SC_MTX` (its colours', $D8 or $0C), with `SC_PART` 1; `SCREEN ?` says `BITMAP LOW ON`.
- A program that sets the VIC itself takes the screen: SCREEN goes back to text, unwritten.
- Slow parts: a scroll moves the bitmap's 7.7 KB (about 0.1 s a line: LIST runs at about 8 lines a second), and the comparing costs about 15% of the CPU while it is on.
- A new line's cells take the paper set when it scrolled in: set the paper, then RETURN, for a bar the whole width (as SCRTEST does).

**LOW**, as the C128's `GRAPHIC`: the bitmap at $2000-$3F3F, its colours at $0C00, BASIC from $4001. It is BASIC's bitmap: it comes on at BASIC's READY (IMAIN), from CLI when it is left for BASIC.

- **At READY, asked** (`SCREEN BITMAP`, CHR$(2) with TXTTAB low): NEW at $4001 when the program at TXTTAB is none or starts with SYS (SCREEN itself, a shell); a BASIC program there is moved up to $4001, as the C128's `GRAPHIC` does (the user: "Move it up"): CLR, BASIC's `BLTU` (from the top down: the overlap), `LNKPRG`; `?OUT OF MEMORY`, the program kept, when its end would pass FRETOP. A program typed or loaded with `,8,1` and CHR$(2): it runs at $4001 (SCREEN and CLI themselves load at $0801, so a program there is gone before they run). Then the mark at $0801-$0804, and on. CHR$(2) with TXTTAB at $4001 and the mark there: on at once.
- **A program loaded at $0801** (`LOAD"X",8,1`, a shell, the REU's cache or swap): its first bytes go over the mark, so the IRQ and CHROUT draw no more (text again), and at READY TXTTAB is put back at $0801 (`LNKPRG`), as for any load there. So SCREEN, SCRTEST and every $0801 program end LOW; `LOAD"X",8` (a BASIC program) goes to $4001 and runs there.
- RUN/STOP + RESTORE: text, TXTTAB and the program kept; CHR$(2) on again. BASIC's routines used: `BLTU`, `LNKPRG`, `RUNC` ([ROM.md](ROM.md)).
- VICE (x64sc 3.10, PAL and NTSC; HIGH without xdos64, LOW forced and with xdos64 V0.24): `SCREEN BITMAP` picks HIGH alone and LOW with xdos64 (its library at $E000 unchanged), `H` refused with it; LOW: a program typed at $0801 (strings, variables, a GOTO) and CHR$(2): moved, LIST and RUN right at $4001, also with xdos64 on NTSC; one too big (VARTAB poked to $8C03): `?OUT OF MEMORY`, kept, TXTTAB $0801; NEW, then CHR$(2): on; a program typed and RUN at $4001, `LOAD"HELLO",8` to $4001 and RUN, ESC `=` places X at row 5 column 10, papers; `LOAD"SCRTEST",8,1`: text, TXTTAB $0801, SCRTEST runs; RUN/STOP + RESTORE (sc_stop) and CHR$(2) again; HIGH: SCRTEST C as before, a `#E` program parks it (IMAIN as found) and it comes back; FULL after OFF hooks no IMAIN.

![SCREEN BITMAP LOW with xdos64: BASIC from $4001, LOAD and RUN, a green paper](img/screen_bitmap_low.png)

![SCRTEST C: 16 inks on 4 papers, reversed, scrolled](img/screen_bitmap.png)

## FULL: the raster list and the drag

The user's plan, built: "a raster IRQ instead of CINV, running a display list so programs can split the screen". raster.inc ([RASTER.md](RASTER.md), unchanged) with two lists:

- **A, SCREEN's**: at line 14 the split and the drag, CIA 1's timer IRQ kept off, then the KERNAL's IRQ with the mouse first, so the pointer moves **once a frame** (`SC_TICK` counts frames: 50 a second on PAL, 60 on NTSC, and so does TIME); at 46 FLD for a dragged screen.
- **B, the program's** (`SF_LIST`, A/Y; 0/0 none): run from the split, 48 + 8 × `SC_DRAG`, so its `RS_WAIT m` is m lines below the screen's top and moves with it. No `RS_LATE`; its `RS_KERNAL` is skipped (A's ran). A list that changes $D021 sets it at its top: FLD leaves the background black for it.
- **No zero page of its own**: raster.inc's pointer (`RS_ZP`, $FB-$FC) is swapped in at each IRQ and the caller's put back at its end (a frame pushed for the RTI, as RASTER's meter does).
- **Paused** for a program with its own IRQ (+G in its letters, or none: a BASIC program, a game): CINV the mouse's IRQ again on CIA 1's 60 a second, as the small SCREEN; on again at the next program without, or in direct mode. A program that uses raster.inc itself is safe either way (its KERNAL call reaches SCREEN's mouse).

**The drag**: the left button pressed on the screen's top row (the KERNAL's screen, SCREEN's pointer) and held brings that row to the pointer's row (24 at most); let go, the screen stays there; dragged back to row 0, it is home. FLD (RASTER's): for 8d lines no row starts and the background is black, so nothing is copied; the bottom rows go into the border. `SC_ROW` is then the screen's row ($FF above it). The cost is the CPU spinning those lines in the IRQ: about 8d/312 of the time while dragged.

![SCREEN FULL: SCRTEST S's split (from row 12) dragged down 12 rows with the screen, the black band behind](img/screen_full_drag.png)

## SCREEN MOUSE

"SCREEN is getting big and complicated. look into if you can make a version, which installs only the mouse driver and is much smaller in memory" (the user, 2026-12-18). The same IRQ code as SCREEN's (`scmouse.inc`), placed where the programs that write EDITOR and DRIVERS do not go, so it needs no guard and never parks:

| Memory | What |
| --- | --- |
| $02AB-$02BD | the trampoline, 19 bytes (`P2_STUB`: SCREEN's stub, never there with it): the IRQ and NMI vectors point here; the KERNAL out, into the code, back |
| $FB00-$FD26, $FD50-$FED8 (under the KERNAL) | its code and the mouse's own bytes: 551 + 393 = 944 bytes. $FD30-$FD4F is left free: RESTOR writes there ([MEMORY.md](MEMORY.md)) |
| DRIVER0, $C800-$C85F | a copy, 96 bytes: the header, "SC" with the version + $80, the 21 bytes at their usual places, a sum (`SC_CHK`), the click filter. With the core: `DRV_MAP` bit 0 (taken: no copy) |

Resident: 19 bytes below $C000 that a program can reach, against SCREEN's 757 in DRIVERS, its stub, and 2.9 KB parked under the KERNAL.

- **Each IRQ**: the copy, if its marks and sum hold, is read back (a program's `SC_PAGE`, `SC_OUT` writes), the mouse is read and moved, then the copy written. A program that wrote DRIVER0 finds no "SC" (`sc_find` says no SCREEN); the mouse still moves.
- **Clicks type nothing**: while a button is held and the copy holds, KEYLOG is the copy's filter (no key, no SHIFT); as found after.
- **RUN/STOP + RESTORE**: its NMI hooks itself again after the KERNAL's RESTOR and IOINIT, then BASIC's warm start (from CLI too: BASIC banked out).
- **A program's own IRQ** (READ, CHECKLIST: not chained): the pointer stops until it ends and puts CINV back. A program that moves sprite 7 itself (txed64) has it to itself until the sprite goes off.
- `SCREEN ?` and `SCREEN OFF` cover it; OFF refuses (`?IRQ CHAINED: KEPT`) when another IRQ was hooked after it.

## The guard

CHECKLIST, MIDIPLAY, READ, txed64 write EDITOR and DRIVERS; with SCREEN there READ's text ran over its code. The mark is the letter they already carry, **`#E`** (EDITOR, $C000-$CBFF, [SYS.md](SYS.md#the-letters)), and SCREEN reads it itself: not the shells or the launcher (the launcher has 13 bytes to spare, each shell its own path, and xdos64 loads from the REU's cache without the KERNAL's LOAD).

- **Where**: IGONE, BASIC's statement vector. Every program starts with its first statement (the `SYS` of line 10, TXTPTR at $0804), whoever ran it: CLI, Minibench, CHECKLIST, the launcher in the tape buffer or the nucleus, the REU's cache, RUN typed. The letters are in the file's first page (`PI+...` or line 20's `REMX +...`).
- **Park** (`#E`): its part off (FULL's list, the bitmap), its vectors as found, the pointer off, its pages (and EDITOR's with a part) under the KERNAL at $F200-$FCFF, `SC_SIG` cleared (programs see no SCREEN), and an 18-byte stub in IGONE. The slots stay marked in `DRV_MAP`: they are SCREEN's, coming back.
- **Back**: at the next program start without `#E` (the shell coming back), or BASIC's direct mode, the stub brings the pages back and hooks SCREEN again; a program with `#E` started meanwhile (READ's EDIT: txed64) keeps it parked. Pages not found intact: SCREEN stays off, IGONE as found.
- **Why not "detect being overwritten"**: the code that would notice is the code overwritten, and an IRQ into it crashes before any check. The guard's own code is under the KERNAL (programs with `#E` leave UNDERKERNAL alone; xdos64's REU window there is put back after each call), checked by its marks before use.
- **FBLINE**, loaded by a program's C= + B into $C100-$CBFF: every program with the feedback line carries `#E` (2026-12-18), so SCREEN is parked while it runs (before, ALARM CLOCK's IRQ, chained to SCREEN's, ran into FBLINE and crashed to BASIC); what was there is kept in the RAM under the I/O ($D000-$DAFF, `common/feedback.inc`). Bench too since 0.76 (`#TKLRE`): a shell, but its own IRQ never chains SCREEN's, and SCREEN's KEYLOG and NMI pointed into FBLINE's bytes (VICE: KEYLOG $C91F, `$FF $FF $FF` there while FBLINE ran: the first key held would crash), so SCREEN parks while Bench runs and comes back for each program it runs (VICE, PAL and NTSC, an REU or none: parked in Bench, the record sent, back in IMON after; SCREEN MOUSE untouched). SCREEN's own letters are `#H`.

## What a program must do to keep SCREEN

SCREEN MOUSE: leave $02AB-$02FF and $FB00-$FED8 under the KERNAL alone; DRIVER0 may go.

SCREEN: leave DRIVER0-2 ($C800-$CAFF), $02AB-$02BF, $02C0-$02FF and $F200-$FFF9 under the KERNAL alone (with a part: EDITOR too; with the bitmap: $D000-$DFFF's RAM, and HIGH $E000-$FFFF, LOW $0800-$3FFF), and chain the IRQ (restore CINV as found); or carry `#E` and SCREEN parks for it. txed64 ($C000-$C613) is `#E` too.

## Mouse events through the keyboard

The user (2026-12-18): "perhaps mouse events should be chanelled to applications through the keyboard input buffer? with mouse position (char, so it's bytes) in some system variables, updated by mouse driver?" Built in `common/ports.inc` (`PORTS_KEYS = 1`, with `PORTS_IRQ`), the mouse driver every program carries; a program reads keys and the mouse in one loop, in the order they came, each click once (no latched state read twice: Bench's triangle bug).

| Code | Event |
| --- | --- |
| $E0 `MK_LDOWN`, $E1 `MK_LUP` | the left button pressed, let go |
| $E2 `MK_RDOWN`, $E3 `MK_RUP` | the right button |
| $E4 `MK_WUP`, $E5 `MK_WDOWN` | a wheel notch |
| $E6 `MK_DOUBLE` | the left button pressed again within `PORTS_DCLICK` (25) frames, on the same cell: in place of `MK_LDOWN` |

- **The codes**: $E0-$FE are in none of the KERNAL's key tables (the keyboard never gives them; $60-$7F, $80 $82 $84 $8E $8F neither), and no program's key table uses $E0-$E6 (grep of every `cmp #`/`KEY_` in the sources: $FE and $FF are the programs' own pseudo-keys, the close box, a right click).
- **Asked for**: `mk_start` (the main loop) turns them on, `mk_stop` off (and takes the events still in KEYD out, so none is typed into the program run next); `mouse_init` clears the flag (`mk_on`). Only once the pointer shows (`mouse_on`). A program that does not ask never gets them, nor does BASIC.
- **The place**: the pointer's pixel place (`px`, `py`) and its cell as always; each event's cell into a queue of 4 (`mq_col`, `mq_row`), so a click read late still has its place: after GETIN gave an event, `mk_pos` puts it in `mc_col`, `mc_row`. An event is dropped when KEYD or the queue is full; KEYD found empty empties the queue.
- **No keys from the mouse**: while a mouse line is held, KEYLOG (`mk_key`, put in by `mk_start`, back by `mk_stop`: before the program ends) gives no key, as SCREEN's filter (the left button reads as SHIFT + SPACE).
- **Size**: 411 bytes of code, 22 of BSS (`mk_frame` 167 of them, the IRQ's).
- **Built in**: the file chooser (`chooser.inc` with `PORTS_KEYS`: the clicks, the double click, the wheel, the scroll bar's hold until `MK_LUP`; on while it runs, off at its end; its IRQ then at `RS_TOP`, longer by the events) and **CHOOSE 0.25** (with `PORTS_IRQ` now). VICE (a fake mouse): one click chooses one file; held a second, one; a double click on a folder goes into it, on a file (NTSC) prints it; 2 notches down and 1 up scroll 6 and back 3; CRSR keys as before; KEYLOG back to $EB48 at the end. The other programs with the chooser build as before (the same bytes).
- **Bench 0.76** (the room from leaving drive U out): `mb_mev` takes the codes from the main loop's GETIN, in place of its latched `in_p1` (`mp_btn`, `mb_watch`, its own double-click timing: gone); on in the main loop only, off for a key's work, the file menu and the feedback line (they read the lines themselves); `mk_stop` in `quit_hook`. 351 bytes more (19121). VICE (PAL, the 1581 disk, a fake mouse): a click chooses a file, held 1.5 s one choice and no key, a click on MUSIC's triangle opens it and it stays open, the wheel scrolls (to the end and back), CRSR as before, the right button the menu, a double click runs KLING (KEYLOG $EB48 again as it loads).
- **Not yet**: SCREEN (its 3 pages have 11 bytes free: there, for BASIC, a flag and the queue beside `SC_COL`, `SC_ROW`).

## PETSCII extensions

Codes SCREEN adds to the KERNAL's screen output (IBSOUT), so `PRINT` does them in BASIC too. Built in SCREEN 0.05, in its parts (**SCREEN FULL** and **SCREEN BITMAP**: `pet_out`, 143 bytes in each, before the bitmap's own codes); plain SCREEN has no room for them (DRIVER0-2: 4 bytes free) and SCREEN MOUSE, the mouse alone under the KERNAL, hooks no output (PLOT is the KERNAL's). To the screen only (`DFLTO` 3), not in quotes nor while inserting.

- **Placing the cursor** (the user: "consider a code for positioning: this would be handy as an extension of petscii also, as now one has to call PLOT kernal function to move text cursor effectively"): **ESC `=` row col**, each byte the number + 32, as the ADM-3A and CP/M's terminals (`PRINT CHR$(27)"="CHR$(32+R)CHR$(32+C);`); bytes from 32 up, so none is a control code. A row past 24 is 24, a column past 39 is 39; ESC and another character: that character alone. Window-relative, as the C128's `PLOT`: the whole screen until there are windows. The C128 editor has no such code (its ESC letters @-Z are all taken), so it does not clash.
- **Screen colours from RVS ON + CLR** (the user's own hack in the first run64's vdc64, `feature_bgcolor`; not the C128 editor's): with reverse on, CLR first: the border becomes the old background colour, the background the text colour and the text colour the old background (a swap), and reverse goes off; then the screen is cleared in the new colours. So `PRINT CHR$(18)CHR$(5)CHR$(147)` and the like set all three from PRINT. Without RVS, CLR as before.
- VICE (x64sc 3.10, PAL; SCREEN FULL, then BITMAP, from BASIC): `PRINT CHR$(27)"="CHR$(32+5)CHR$(32+10)"X"` puts X at row 5, column 10 (bitmap: row 3, column 4 the same way); row 100 is 24, column 39 kept, `CHR$(27)"Z"` prints Z; `PRINT CHR$(18)CHR$(5)CHR$(147)` on the light blue and blue screen: border blue, background white, text blue, RVS off; CLR alone as before; SCREEN OFF: IBSOUT $F1CA again.
- **Later, perhaps** (the user: "perhaps we'll consider other features later"): **the C128 editor's ESC codes** (from vdc64: Commodore's EDITOR 128, its behaviour only, not its code): windows (ESC T top, ESC B bottom; HOME twice the whole screen), insert and delete line (ESC I, ESC D), erase to the end of the line or screen (ESC Q, ESC @) and to its start (ESC P), scroll up and down (ESC V, ESC W), scrolling off and on (ESC L, ESC M), the line's start and end (ESC J, ESC K), the bell (CTRL G; ESC G, ESC H), TAB and tab stops. The same codes on both machines: a program printing them works in C64 mode under SCREEN and in C128 mode. With windows, the KERNAL's line links (one bit a row) kept right.

## Next

**LOW, perhaps**: SCRTEST (and other small commands) built to run from $4001 too, so LOW can be tried without leaving it.

**Bench** would drop its own `ports.inc` pointer and its dragging for SCREEN's (not yet converted). Bitmap mode later: the chars14_mac font, 80 columns; with FULL (both in EDITOR: 2.9 KB together).

**RESTOR and the parked pages** (0.04): SCREEN parked DRIVER2 at $FD00-$FDFF, where RESTOR (RUN/STOP + RESTORE) writes $FD30-$FD4F, so $CA30-$CA4F came back broken (the mouse stopped); now a page lower, $F200-$FCFF, and an `.assert` keeps it off $FD30 (VICE: KLANG parked SCREEN, RUN/STOP + RESTORE, then direct mode: $CA30-$CA4F as before). **Plain SCREEN** could become SCREEN MOUSE when no part is asked for. **Bench** would drop its own `ports.inc` pointer and its dragging for SCREEN's (not yet converted). Bitmap mode later: the chars14_mac font, 80 columns; with FULL (both in EDITOR: 2.9 KB together).
