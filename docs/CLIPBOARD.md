# The clipboard: copy and paste between programs

A design note (2026-12-18; the user: "important feature to start working on soon: copy/paste, clipboard"). **Built in 0.81: the store, CLIP** (below, [As built](#as-built-081)); the programs come one or two a release ([the order](#which-programs-in-order)). The keys and the selection are [GUI.md](GUI.md#selections-and-the-clipboard)'s (C= X, C= C, C= V; SHIFT + CRSR or a drag selects); this page is the shared part: where the clipboard lives, its format, the calls, and which programs come first.

Today each program has its own, lost when it ends: KLING's `clip_row` (one effect's 12 bytes, `src/menu.inc`), CALC's `eclip` (program steps, `cmds/calc_ed.inc`). Programs are started and ended by the shells through the launcher ([RUNNING.md](RUNNING.md)), so a shared clipboard must outlive the TPA.

## Where it lives

| Store | Size | Speed (1 KB) | Survives | Machines |
| --- | --- | --- | --- | --- |
| **the RAM clip**, under the I/O at **$DD00-$DDFF** (`MEM_CLIP`, new; 1 KB in the first draft, 512 in the second) | one page: 256 bytes less the header | about 20 ms (copy and sum, interrupts off, all RAM in) | programs, a reset (RAMTAS stops at $A000), not power-off; a program that writes there (a game in VIC bank 3) spoils it: the mark and sum tell | every C64, no REU, no xdos64 |
| **the REU clip**, fixed pages in XDOS's partition after the crash record (`RX_CLIP`, its first page + 29 to 44; `RX_RES` 21 to 45: the blocks start empty once, as at earlier growths) | 16 pages, 4 KB; more in a partition named `CLIP` when there is one (`XDOS64 REU:XDOS 07,CLIP 06 06`: 64 KB; not built) | about 11 ms (the window's 10.5 and the DMA) | programs, a reset, not power-off | xdos64 and an REU (the U64 always) |
| **a file**, `CLIPBOARD.CLP` in home ([INSTALL.md](INSTALL.md)) | the disk's | 1541 7.5 s to write, 3.2 to read; 1581 4.0 / 2.8 (below) | everything | only when asked (`CLIP SAVE`, `CLIP LOAD` in CLI) or for an overflow (decision 3) |

- **Both RAM stores are written at every put**: the REU clip whole, the RAM clip with as much as fits (the header's `cut` bit when less). A get takes **the newer by its serial**: so a copy made by SCREEN in BASIC (the RAM clip only, below) is found by txed64 with the REU there, and one put with the REU is still there in the first 1 KB without it.
- **Not KEEP** (full), not the RAM under the KERNAL (xdos64's library, its window, FBLINE's keep, SCREEN's: [MEMORY.md](MEMORY.md)), not a named EBR block (7 entries, and `rx_get` brings a block back to the address it was kept from, not to the caller's buffer).
- **The U64's RAMDISK** gives the clipboard nothing: it is lost at power-off as the REU is, and the REU is there on every U64 and far faster. A file there would be as slow as the bus ([PARTITIONS.md](PARTITIONS.md)); its speed is ISHOWSPEED's to measure.

### Measured: a small file on the drives

VICE 3.10, true drive, stock ROMs, PAL; a BASIC program (`PRINT#`, `INPUT#` of 63-character lines; SAVE and LOAD by the KERNAL's calls), timed by CIA 1's TOD clock (TI loses its IRQs while the KERNAL's serial code runs). Seconds; a write is the scratch and the write, as replacing the clipboard is.

| | 1541 | 1581 |
| --- | ---: | ---: |
| 1 KB SEQ written | 7.7 | 4.1 |
| 1 KB SEQ read | 3.2 | 2.9 |
| 39 bytes written | 5.2 | 3.2 |
| 39 bytes read | 0.5 | 0.9 |
| 1 KB PRG SAVE / LOAD | 7.5 / 3.2 | 4.0 / 2.8 |
| OPEN and CLOSE alone | 0.6 | 0.6 |

The scratch and the BAM are most of a small write: **5 s for one word on a 1541**, too slow for every C= C. With JiffyDOS LOAD is 8 times faster (3013 B/s on the U64's 1541, [SPEED.md](SPEED.md)), writing not: so the file is LOADed and SAVEd whole, and written only when asked. VICE's virtual drive and host folder: 1.3-1.6 s for 1 KB, BASIC's own loop the limit.

## The format

The same bytes in every store and in the file: a header, then one or more **flavours**, as the Mac's scrap holds `TEXT` and `PICT` of the same thing. **Text is always there**, so every program can paste anything as text; a richer flavour beside it for the programs that know it.

| Offset | What |
| --- | --- |
| 0 | `CB`, the version (1) |
| 3 | the serial (2): one more than the newest found, at every put |
| 5 | the length after the header (2), the sum of those bytes (2, 16-bit add) |
| 9 | flags: bit 0 `cut` (the text or a flavour shortened to fit) |
| 10 | how many flavours (1-3), then 3 bytes each: the type and its length |
| | the flavours, in that order, text first |

| Type | What | Its text |
| --- | --- | --- |
| `T` | **PETSCII lines**, each ended by a CR, as txed64's SEQ files and CHRIN give it, lower/upper case as typed; no colours. Programs in chars14_mac turn font codes into PETSCII (lineed.inc's table read the other way) | itself |
| `E` | KLING effects: the 12-byte rows (0.81: one, without its name) | the SEQ export's line: `.byte ...` and the name as a comment ([FILES.md](FILES.md)) |
| `S` | CALC steps, 2 bytes each | the listing's step names, one a line (`STO +.3`): CALC's "step by name" reads them back |
| `I` | a KLANG instrument, its record | its name and values on a line |
| `F` | file names from Bench and CHOOSE: drive, type, name (16) each; the partition and path when not home's | one name a line, `NAME` |

CHECKLIST items, READ's text and CLI's lines need no type of their own: their text is their format (a `.CHK` file's lines).

## The calls: `common/clip.inc`

```
        lda #'T'                ; clip_put: a new clipboard, its first flavour
        ldx #<line              ; (text first), X/Y the bytes, cb_len their
        ldy #>line              ; length; nothing written yet
        jsr clip_put
        lda #'E'                ; clip_add: one more (3 at most)
        ...
        jsr clip_add
        jsr clip_done           ; written; carry set: cut (the REU's, or the
                                ;  RAM clip's without one)
        jsr clip_clear          ; emptied (a put of no flavours)

        lda #'E'                ; clip_get: A the type, X/Y the buffer, cb_max
        jsr clip_get            ;  its room, cb_off where to start; cb_len what
                                ;  came, carry set: not there. cb_hdr: the
                                ;  header read (its types and lengths)
```

## As built (0.81)

- **The block**: the calls' arguments and answers are one block, `cb_blk` (47 bytes: the header read, 20, then type, buffer, `cb_max`, `cb_off`, `cb_len`, the put's list), in the program's BSS or where `CB_BLK_AT` says. `clip_get` with `cb_max` 0 reads the header only (CLIP's listing: the types and lengths in `cb_hdr`); so there is no `clip_size` or `clip_type`. The header's length after the mark is the flavours' bytes; the sum is theirs.
- **Which store answers**: with "XU" at `XSIG`, `cb_ask` (function 36, API 12) is tried. It runs **in the REU's window** (RXLIB, as `rx_put`): the library under the KERNAL had 884 bytes left, 362 in a `DEV=1` build, and the clipboard's code is 880. So it answers only with an REU; then it does both stores, the newer by serial (as new: the REU's, which is whole). Without an REU, or without xdos64, or with an older one (carry set, A = 0), clip.inc's own copy does the RAM clip: the same source (`CLIP_LIB = 0`), about 700 bytes with the put, built into CLIP. `CLIP_XDOS_ONLY = 1` leaves the copy out (about 60 bytes for the calls): no REU, no clipboard. `CLIP_PUT = 1` for the put calls.
- **The RAM clip**: a flavour gets at most 255 bytes less the header (241 for text alone: the clip's last byte is never used, so its arithmetic stays 8-bit), the `cut` bit set when shortened. Every copy with the interrupts off and $01 = $34, back as it was after; a buffer must not be under the I/O. VICE: put, reset (the reset line), the clip still there and read again.
- **The REU clip**: by DMA from and to the caller's buffer, with $35 (under BASIC is RAM, as xk_call's lesson of 0.26; a buffer must not be in the window, $F100-$FEFF). Its sum is written; only the RAM clip's is checked on a get.
- **The window** grew from 10 to 14 pages ($F100-$FEFF, RXLIB 13 pages, `RX_CODE`): each REU call moves 41 pages, about 10.5 ms (7.5 before); the library under the KERNAL is back below the window ($EE9B, $F0A5 with `DEV=1`). Its variables and the block's copy lie over `ult_cbuf` (63 bytes, idle outside an Ultimate call). XDOS64 on disk 4 blocks more; `XD_HIGH` $3700 ($3B00 with `DEV=1`).
- **CLIP** is a command on the disk, not inside CLI (CLI has 30 bytes left): `CLIP` lists it (`CLIPBOARD 3: T 6, E 20 (CUT)`, then the text), `CLIP "TEXT"` puts TEXT and a RETURN, `CLIP OFF` empties it, `CLIP SAVE`, `CLIP LOAD`: `CLIPBOARD.CLP` (the header and the flavours, as in the stores) on the drive CLIP came from, the old one scratched first; LOAD puts it again (a new serial).
- **C= V in the fields** (`lineed.inc`, `LE_CLIP = 1`): the text's first line goes into the KERNAL's keyboard buffer, 10 keys at a time, refilled at the next key while the buffer is empty, until a control character (CR), the end or a full field. So the program's own key loop takes the keys through its own filter: nothing per program but the include; a rejected character is dropped and the rest goes on (KLING: `ZAPPER, MORE` gives `ZAPPER M`). About 135 bytes, and clip.inc's get. `LE_CLIP = 2`: the first 10 only (KLING's names of 8), about 95. In CHECKLIST, NETWORK and REGEX (the small copy: they paste without xdos64 too) and KLING (xdos64's only). Not yet: READ (its find field: no room, 430 bytes), FBLINE (22 bytes left), txed64.
- **The small copy** (a program that only pastes, `CLIP_PUT = 0`): the RAM clip's get alone in 8 bits, about 230 bytes with the calls (the full one, with the put, about 700); its block 30 bytes (`CB_TAB`: no put list; the library copies only that much back).
- **KLING** (still 0.56; xdos64 and an REU, `CLIP_XDOS_ONLY`: about 100 bytes, its own clip_row kept for the rest): COPY puts `T`, the export's line (`.BYTE $00, ... ; 0 FLAP`, its letters as PETSCII's upper case, CHROUT sent to a buffer for `ex_line`), and `E`, the 12 bytes (no name: the effect keeps its own); an idea `E` alone. PASTE takes `E` (another KLING's, before or after a reset), else its own copy; it is not greyed (popup.inc has no grey items yet): with nothing copied it does nothing, as before. Room: `sys_init` moved to INIT (`APP_INIT_INIT`, run once, then filebuf), the clip block at filebuf's end, two bytes in EDITOR, the sprites' spare block.
- **Not built**: the `CLIP` partition, the overflow file, the file's place in home (the drive CLIP came from instead), txed64's own big clipboard.

## Selecting, per program and for everyone

Each program selects in its own way, per GUI.md. **SCREEN** ([CONSOLE.md](CONSOLE.md)) can give the rest a clipboard, the programs that only read the KERNAL's screen editor (BASIC, CLI, imon, a BASIC program's INPUT):

- **Copy**: with the pointer on the text screen (SCREEN's `SC_COL`, `SC_ROW`), a left drag selects cells in reading order, lit by their colour RAM (the selection colour, put back after); let go copies: screen codes to PETSCII, each row's trailing spaces dropped, a CR after each **logical line** (the KERNAL's line links, `LDTB1`: a 2-row BASIC line stays one), into the RAM clip as `T`.
- **Paste**: the right button types the clipboard: from SCREEN's IRQ, while `NDX` is 0, the next 10 bytes into `KEYD` (the KERNAL's buffer, 10 keys) until it ends; RUN/STOP stops it. CRs are RETURNs, so pasted BASIC lines are entered and pasted commands run (decision 5). Up to 1 KB from the RAM clip, read with the I/O switched out for a moment inside the IRQ; at most 600 characters a second (10 a jiffy), less while BASIC takes each line in.
- **Only where no program owns the mouse**: BASIC's direct mode and programs that never called `sc_find`; a program that reads SCREEN's mouse itself gets nothing changed (a bit in `SC_MODE` set by `sc_find`).
- **Costs**: about 400 bytes, in SCREEN MOUSE under the KERNAL ($F900-$FAFF, below its code) and in SCREEN's parked pages; nothing below $C000. The keyboard's C= + V stays the graphic character it types in BASIC (PETSCII art needs it).

## Which programs, in order

The user, 2026-12-19: "clipboard we can adopy gradually." Steps 1-3 are in 0.81; the rest one or two programs a release.

| # | Program | Copies | Pastes | Cost (beyond clip.inc) | Release |
| --- | --- | --- | --- | --- | --- |
| 1 | **the store**: the library's `cb_ask`, clip.inc, `MEM_CLIP`; CLI's **`CLIP`** (show it, `CLIP "TEXT"` puts, `CLIP OFF` empties, `CLIP SAVE`/`LOAD`) to see and test it | | | library 300, CLI 150 | 0.81 |
| 2 | **lineed.inc**: C= V in every typed field (names, prompts, find, the feedback line: txed64, CHECKLIST, KLANG, READ, KLING's prompts, CHOOSE's name), the text's first line | | `T` | 40 in lineed.inc | 0.81 |
| 3 | **KLING** (sound apps first): COPY and PASTE in its menu move to the shared clipboard | the chosen effect: `E` and its export line | `E` (PASTE grey without one) | 100 | 0.81 |
| 4 | **txed64**: selections, cut, copy, paste ([EDITOR.md](EDITOR.md)); paste first, so KLING's effects arrive as text | the selection: `T` (LINES and BASIC modes as listed) | `T`, at the cursor (BASIC mode: tokenized as typed) | 1-1.5 KB with the selection itself, planned anyway | later |
| 5 | **CALC**: `eclip` becomes the shared one; and **X as a number** | steps: `S` and their names; in the calculator C= C copies X as text (`3.14159`) | `S`; text: a number into X, or step names in the editor | 200; `eclip` (800 bytes) goes | later |
| 6 | **SCREEN**: the drag and the right button, above | the screen's cells: `T` | typed, `T` | 400 | later |
| 7 | **KLANG** | an instrument: `I` and its line | `I` into another library | 150 | later |
| 8 | **READ** (copy only) and **CHECKLIST** | READ: the rows dragged or SHIFT + CRSR (the file's lines, not the wrapped rows); CHECKLIST: an item with its run line and notes | CHECKLIST: items, before the chosen one | 250 each | later |
| 9 | **Bench** and **CHOOSE** | the chosen files' names: `F` and `T` | CHOOSE: a name into its field (2); Bench nothing (copying files is pip's) | Bench 80 (`CLIP_XDOS_ONLY`), CHOOSE 60 | later |

## Decided (the user, 2026-12-18: "sounds good, possibly smaller clipboard in RAM")

All eight as recommended below, but **the RAM clip one page: 256 bytes, $DD00-$DDFF** (2026-12-18, the user: "can we make clipboard fit in 256 bytes and use REU if more?"; it was 512, $DD00-$DEFF) (the header in it; a longer copy cut there, the `cut` bit set, the whole in the REU clip); (not $D400: FBLINE keeps a program's bytes at $D000-$DAFF since 2026-12-18, xdos64 0.22's library having grown into its old $E800; CLI's batch state is at $DFA7, SCREEN BITMAP's pointer at $DC00).


1. **The stores**: the RAM clip at $DD00-$DDFF for every machine, the REU clip (4 KB) beside it with xdos64. *Recommended.* (Instead: the REU only, and no clipboard on a plain C64.)
2. **The REU clip's size**: 16 pages, more only in a `CLIP` partition. *Recommended*; 64 pages would take a READ-sized swap frame from the default partition.
3. **The disk**: only when asked (`CLIP SAVE`, `CLIP LOAD`), never at every C= C (5-8 s on a 1541). *Recommended.* An overflow file for a txed64 cut over the stores' size: not at first (txed64's own copy covers it inside txed64).
4. **Power-off**: the clipboard is lost, as on the Mac; no automatic save. *Recommended.*
5. **SCREEN's paste of CRs**: a CR is RETURN (lines entered, commands run), as typing them would. *Recommended*; the other way: the first line alone, no RETURN.
6. **SCREEN's keys**: the mouse only (drag copies, right button pastes), C= + V left as a graphic character in BASIC. *Recommended*; or C= + V taken in direct mode only.
7. **Text's case and colours**: PETSCII as typed, colours and reverse dropped. *Recommended*; colour codes kept would make PETSCII art paste whole, and junk elsewhere.
8. **The order** above, KLING and txed64's paste right after the store. *Recommended.*

## What only the U64 can tell

Whether its reset (the menu's, the button) keeps $DD00-$DDFF as a C64's reset does (VICE's does); how SCREEN's paste keeps up with JiffyDOS's BASIC.
