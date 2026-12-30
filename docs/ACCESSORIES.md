# Accessories: small programs over a program

**Proposed, nothing built** (2026-12-29). The user: small apps "which a main app would load to perform some function, often temporary", kept in the REU to start quickly, the main program suspended; each "would start over a screenshot, possibly in a smaller movable window", and close "in a more appropriate way". The classic Mac's desk accessories, with an answer for the program that called.

```
 X READ  V0.14 ====== NOTES.TXT ===
 The quick brown fox jumps over the
 lazy┌X CHOOSE ═══════════════┐ and
 runs│ NOTES.TXT        SEQ  5│the
 fiel│ SONGS            DIR   │ds.
 A li│ TODO.TXT         SEQ  2│ne.
 Anot└────────────────────────┘her.
```

**Their place** (0.86): the folder ACCS, `ACC:` ([PLACES.md](PLACES.md); the user, 2026-12-30: "ACC: is really for getinfo, prefs, and such"). In it now, as ordinary full-screen programs: GETINFO, PREFS, SYSINFO, TASKS, KEYCAPS, PALETTE: the candidates for a window over the program. CALC and ALARM CLOCK are apps, in APPS (the user).

## What is there already

| Piece | State |
| --- | --- |
| The program waits in the REU and gets an answer | **built**: `sw_run` ([XDOS.md](XDOS.md#swapping-a-program-out-to-the-reu)). READ runs CHOOSE this way |
| Starting without the disk | **built**: the program cache; CHOOSE keeps itself there, so it stays |
| **The screenshot** | **built, not used so**: the frame `sw_run` writes holds the program's screen, its colours and, when it lies below the end page kept, its font. Neither `sw_run` nor the launcher clears the screen, so the accessory finds the picture still on it |
| A box over the screen, what is under it put back | `popup.inc`, `frame.inc`: small boxes, inside one program |
| Suspend (CTRL + RESTORE) | **built**, for another job: any program, all 64 KB, back through TASKS. An accessory needs only `sw_run`: less to copy, and the program agrees to it |

So the new parts are the window, what is under it, and the opening and closing.

## The window

`common/accessory.inc`, for the accessory's side:

- **A frame with a title strip and a close box** (`frame.inc`'s), at most 40 × 25. The accessory draws into it by row and column of the window, never of the screen.
- **What is under it** comes from the frame in the REU, row by row, by DMA: a 30 × 15 window is 900 bytes with its colours, well inside a video frame. Nothing is copied beforehand.
- **Moving**: drag the title strip, or C= + CRSR. A cell at a time: only the strip uncovered is fetched, and the window put one cell on. The place is kept while the accessory is in the cache.
- **The program behind stands still**, and is not lit: a click outside does nothing but the error sound (a menu closes on such a click; an accessory may hold work).

**The font.** Both are on one screen, so both use one character set: the accessory shows the program's picture only in the program's font. A program in chars14_mac gets the accessory built for it; for one in the ROM's font (MIDIPLAY, txed64, PREFS) it needs its ROM letters. Characters of the program's own (KLING's waveforms) must stay too, so the accessory uses **the program's font, fetched from the frame**, not one it brings: 2 KB less to load.

**Raster splits, bitmaps, sprites** do not survive: the program's interrupt stops with it. A program puts its screen in one plain text mode before the call, or asks for the accessory full screen, as CHOOSE is now. Redrawing its raster list from the REU would need its code and its fonts too: not planned.

**Sound** stops for the same reason. A player that should go on playing keeps its chooser built in.

## Opening and closing

The movement says what happened. About 8 frames each; none with the effects off (PREFS).

| When | What it looks like |
| --- | --- |
| **opened** | the window grows from the button or field that called it |
| **cancelled** | it shrinks back to where it came from |
| **an answer** | it shrinks into the field or line that gets the answer: the choice is seen going there |
| **a tool that answers nothing** (a clock, a calculator) | its rows shut to the title strip, then that goes |

The rows uncovered come from the frame, so the program's picture is whole again before the program is back, and it need not redraw.

## The call

As `choose_swap` now, for any accessory: a command line (`//:NAME ARGS /X`), and with it the place it opens from, the place the answer goes to, and the font in use. The answer, at most 128 bytes, where CHOOSE puts it. Longer ones go by the [clipboard](CLIPBOARD.md).

- **Memory**: what the accessory uses is what the program has to keep. CHOOSE's limit fits all: $0801-$3FFF.
- **Time** (estimate): READ's 20 KB to the REU 21 ms, CHOOSE from the cache about 90 ms at 1 MHz (most of it the check of its bytes); the same 21 ms back.
- **Without an REU or xdos64**: carry set, as now, and the program does without, or uses what it has built in.
- **Alone**: the same file started from Bench runs by itself, as CHOOSE does.

## Which

- **CHOOSE**, as a window. Programs in which it can replace the built-in chooser save 3 to 4 KB ([ROOM.md](ROOM.md)), but then have none without an REU.
- **For the sound apps**: one instrument picker, with a keyboard to try each sound, for MIDIPLAY, KLANG and ORGEL.
- **Small tools**: a calculator, a table of the characters (into the clipboard), GET INFO, the clock, PUZZLE (which was one on the Mac).

## MEMTOOL (design)

The user, 2026-12-30: "another acc: memtool. memory monitor, like in supermon, etc, but with gui. screens of hex/text/mix. command line where you type address to go to", "support for reu browsing", "might use similar for disk sector editor as well". **Not built.**

- **Three screens**: HEX (8 bytes a row), TEXT (40 characters a row), MIX (8 bytes and their characters). The cursor keys walk, F3 and F5 page, the wheel scrolls.
- **The line at the bottom**: an address goes there: `C000`; `R:060000` the REU; `+100`, `-100` from here. Supermon's letters for the rest: `H` find, `T` copy, `F` fill, `S` save.
- **In memory, for normal use** (the user: "for normal use, it is expected to be in memory. it can be of editor variety, in $C000-$C7ff"): resident at $C000-$C7FF, as CEDIT is in that area, and it shows the memory as it is. 2 KB for all: the viewer, the line, the mouse from the library. Not beside a program that uses $C000 itself (its letters say so).
- **For debugging** (the user: "suspend a running program with suspend and then inspect those bytes, just present them to the user as real memory bytes"): the program suspended with CTRL + RESTORE is in the REU, its 64 KB; MEMTOOL shows them by the C64's own addresses, and what is changed there is there when the program goes on. The colour RAM and the registers are in its header.
- **Changing bytes**: typed over, in hex or as text, kept only on RETURN. Not in xdos64's part of the REU without asking.
- **RAM under the ROMs and the I/O**: a button, `ROM` / `RAM`.
- **One viewer, two programs**: the screens, the cursor and the line are one include that asks for 256 bytes at a place. MEMTOOL gives it memory or the REU, DISKUTIL's sector editor ([BLOCK](DISKUTIL.md#planned-blocks-and-the-bam-on-the-whole-screen)) a disk's block.

## In order

1. **The window**: `accessory.inc` and a small calculator, called from a program in chars14_mac; moving, opening, the three ways of closing. On the diagnostics disk.
2. **CHOOSE in a window**, for READ first.
3. **The ROM's font**; then the instrument picker.
4. Later: an accessory over any program, by a key, on suspend's frame instead of `sw_run`'s.

## To decide

| Question | Proposed |
| --- | --- |
| Without an REU | the built-in choosers stay; only new functions are accessories alone |
| A click outside the window | nothing but a sound |
| When | step 1 now, being apart from the release; step 2 in 0.87 |
