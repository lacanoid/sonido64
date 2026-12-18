# The clipboard: copy and paste between programs

A design note (2026-12-18; the user: "important feature to start working on soon: copy/paste, clipboard"). Nothing is built. The keys and the selection are [GUI.md](GUI.md#selections-and-the-clipboard)'s (C= X, C= C, C= V; SHIFT + CRSR or a drag selects); this page is the shared part: where the clipboard lives, its format, the calls, and which programs come first.

Today each program has its own, lost when it ends: Sonido64's `clip_row` (one effect's 12 bytes, `src/menu.inc`), CALC's `eclip` (program steps, `cmds/calc_ed.inc`). Programs are started and ended by the shells through the launcher ([RUNNING.md](RUNNING.md)), so a shared clipboard must outlive the TPA.

## Where it lives

| Store | Size | Speed (1 KB) | Survives | Machines |
| --- | --- | --- | --- | --- |
| **the RAM clip**, under the I/O at **$DD00-$DDFF** (`MEM_CLIP`, new; 1 KB in the first draft, 512 in the second) | one page: 256 bytes less the header | about 20 ms (copy and sum, interrupts off, all RAM in) | programs, a reset (RAMTAS stops at $A000), not power-off; a program that writes there (a game in VIC bank 3) spoils it: the mark and sum tell | every C64, no REU, no xdos64 |
| **the REU clip**, fixed pages in XDOS's partition after the crash record (`RX_CLIP`, `RX_RES` 21 to 37: the blocks start empty once, as at earlier growths) | 16 pages, 4 KB; more in a partition named `CLIP` when there is one (`XDOS64 REU:XDOS 07,CLIP 06 06`: 64 KB) | about 8.5 ms (the window's 7.5 and the DMA) | programs, a reset, not power-off | xdos64 and an REU (the U64 always) |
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
| `E` | Sonido64 effects: the 12-byte rows, a 16-byte name each | the SEQ export's line: `.byte ...` and the name as a comment ([FILES.md](FILES.md)) |
| `S` | CALC steps, 2 bytes each | the listing's step names, one a line (`STO +.3`): CALC's "step by name" reads them back |
| `I` | a KLANG instrument, its record | its name and values on a line |
| `F` | file names from Bench and CHOOSE: drive, type, name (16) each; the partition and path when not home's | one name a line, `NAME` |

CHECKLIST items, READ's text and CLI's lines need no type of their own: their text is their format (a `.CHK` file's lines).

## The calls: `common/clip.inc`

```
        lda #'E'                ; clip_put: a new clipboard, its first flavour
        ldx #<row               ; X/Y the bytes, cb_len their length
        ldy #>row
        jsr clip_put            ; carry set: too big (CB_FULL), cut
        lda #'T'                ; clip_add: one more flavour (text last or first:
        ...                     ;  it is stored first)
        jsr clip_add
        jsr clip_done           ; the header, the sum, the serial: written

        lda #'E'                ; clip_size: A the type; X/Y its length, carry
        jsr clip_size           ;  set: not there (or no clipboard)
        jsr clip_type           ; A the richest type there ('T' when only text)
        lda #'E'                ; clip_get: A the type, X/Y the buffer, cb_max
        jsr clip_get            ;  its room; cb_len what came, carry set: cut
```

- **Which store**: with xdos64 there (its signature) the library's `cb_ask` does it all (A the call, one function number in `ultapi.inc`, as `cr_ask`: the stub's page is full), the REU clip and the RAM clip; without it clip.inc's own copy of the RAM clip's code ("one source, two builds", [MEMORY.md](MEMORY.md#three-kinds-of-programs)). Builds may leave the copy out (`CLIP_XDOS_ONLY`: Bench, where bytes are few): no xdos64, no clipboard (the menu items grey).
- **Offsets**: `clip_get` with `cb_off` (default 0) reads from the middle, so SCREEN's paste and a txed64 paste larger than its free TPA come in parts.
- **The file** (`CLIP_FILE = 1`): `clip_save`, `clip_load`, LOAD and SAVE of `CLIPBOARD.CLP` whole, through home's name; CLI only at first.
- **A program's own big clipboard**: txed64 keeps a cut of any size in its free TPA ([EDITOR.md](EDITOR.md)) and puts what fits; at C= V, when the serial is still its own, it pastes its own whole copy (the Mac's private scrap, TextEdit's way): no size limit inside one program, the stores' limit between programs.
- **Costs**: the library about 300 bytes (both stores, newest-wins; its place under the KERNAL to find, below $F300); clip.inc's own copy about 250 (the RAM clip: header, copy, sum, interrupts off and $01 all RAM), 40 with `CLIP_XDOS_ONLY`; the file part about 150; each program's glue 50-300 (below). Nothing resident is added but the 1 KB under the I/O.

## Selecting, per program and for everyone

Each program selects in its own way, per GUI.md. **SCREEN** ([CONSOLE.md](CONSOLE.md)) can give the rest a clipboard, the programs that only read the KERNAL's screen editor (BASIC, CLI, imon, a BASIC program's INPUT):

- **Copy**: with the pointer on the text screen (SCREEN's `SC_COL`, `SC_ROW`), a left drag selects cells in reading order, lit by their colour RAM (the selection colour, put back after); let go copies: screen codes to PETSCII, each row's trailing spaces dropped, a CR after each **logical line** (the KERNAL's line links, `LDTB1`: a 2-row BASIC line stays one), into the RAM clip as `T`.
- **Paste**: the right button types the clipboard: from SCREEN's IRQ, while `NDX` is 0, the next 10 bytes into `KEYD` (the KERNAL's buffer, 10 keys) until it ends; RUN/STOP stops it. CRs are RETURNs, so pasted BASIC lines are entered and pasted commands run (decision 5). Up to 1 KB from the RAM clip, read with the I/O switched out for a moment inside the IRQ; at most 600 characters a second (10 a jiffy), less while BASIC takes each line in.
- **Only where no program owns the mouse**: BASIC's direct mode and programs that never called `sc_find`; a program that reads SCREEN's mouse itself gets nothing changed (a bit in `SC_MODE` set by `sc_find`).
- **Costs**: about 400 bytes, in SCREEN MOUSE under the KERNAL ($F900-$FAFF, below its code) and in SCREEN's parked pages; nothing below $C000. The keyboard's C= + V stays the graphic character it types in BASIC (PETSCII art needs it).

## Which programs, in order

| # | Program | Copies | Pastes | Cost (beyond clip.inc) |
| --- | --- | --- | --- | --- |
| 1 | **the store**: the library's `cb_ask`, clip.inc, `MEM_CLIP`; CLI's **`CLIP`** (show it, `CLIP "TEXT"` puts, `CLIP OFF` empties, `CLIP SAVE`/`LOAD`) to see and test it | | | library 300, CLI 150 |
| 2 | **lineed.inc**: C= V in every typed field (names, prompts, find, the feedback line: txed64, CHECKLIST, KLANG, READ, Sonido64's prompts, CHOOSE's name), the text's first line | | `T` | 40 in lineed.inc |
| 3 | **Sonido64** (sound apps first): COPY and PASTE in its menu move to the shared clipboard | the chosen effect: `E` and its export line | `E` (PASTE grey without one) | 100 |
| 4 | **txed64**: selections, cut, copy, paste ([EDITOR.md](EDITOR.md)); paste first, so Sonido64's effects arrive as text | the selection: `T` (LINES and BASIC modes as listed) | `T`, at the cursor (BASIC mode: tokenized as typed) | 1-1.5 KB with the selection itself, planned anyway |
| 5 | **CALC**: `eclip` becomes the shared one; and **X as a number** | steps: `S` and their names; in the calculator C= C copies X as text (`3.14159`) | `S`; text: a number into X, or step names in the editor | 200; `eclip` (800 bytes) goes |
| 6 | **SCREEN**: the drag and the right button, above | the screen's cells: `T` | typed, `T` | 400 |
| 7 | **KLANG** | an instrument: `I` and its line | `I` into another library | 150 |
| 8 | **READ** (copy only) and **CHECKLIST** | READ: the rows dragged or SHIFT + CRSR (the file's lines, not the wrapped rows); CHECKLIST: an item with its run line and notes | CHECKLIST: items, before the chosen one | 250 each |
| 9 | **Bench** and **CHOOSE** | the chosen files' names: `F` and `T` | CHOOSE: a name into its field (2); Bench nothing (copying files is pip's) | Bench 80 (`CLIP_XDOS_ONLY`), CHOOSE 60 |

## Decided (the user, 2026-12-18: "sounds good, possibly smaller clipboard in RAM")

All eight as recommended below, but **the RAM clip one page: 256 bytes, $DD00-$DDFF** (2026-12-18, the user: "can we make clipboard fit in 256 bytes and use REU if more?"; it was 512, $DD00-$DEFF) (the header in it; a longer copy cut there, the `cut` bit set, the whole in the REU clip); (not $D400: FBLINE keeps a program's bytes at $D000-$DAFF since 2026-12-18, xdos64 0.22's library having grown into its old $E800; CLI's batch state is at $DFA7, SCREEN BITMAP's pointer at $DC00).


1. **The stores**: the RAM clip at $D400-$D7FF for every machine, the REU clip (4 KB) beside it with xdos64. *Recommended.* (Instead: the REU only, and no clipboard on a plain C64.)
2. **The REU clip's size**: 16 pages, more only in a `CLIP` partition. *Recommended*; 64 pages would take a READ-sized swap frame from the default partition.
3. **The disk**: only when asked (`CLIP SAVE`, `CLIP LOAD`), never at every C= C (5-8 s on a 1541). *Recommended.* An overflow file for a txed64 cut over the stores' size: not at first (txed64's own copy covers it inside txed64).
4. **Power-off**: the clipboard is lost, as on the Mac; no automatic save. *Recommended.*
5. **SCREEN's paste of CRs**: a CR is RETURN (lines entered, commands run), as typing them would. *Recommended*; the other way: the first line alone, no RETURN.
6. **SCREEN's keys**: the mouse only (drag copies, right button pastes), C= + V left as a graphic character in BASIC. *Recommended*; or C= + V taken in direct mode only.
7. **Text's case and colours**: PETSCII as typed, colours and reverse dropped. *Recommended*; colour codes kept would make PETSCII art paste whole, and junk elsewhere.
8. **The order** above, Sonido64 and txed64's paste right after the store. *Recommended.*

## What only the U64 can tell

Whether its reset (the menu's, the button) keeps $D400-$D7FF as a C64's reset does; how SCREEN's paste keeps up with JiffyDOS's BASIC.
