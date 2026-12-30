# DISK UTILITY, the disk app (a design)

**State: a design (2026-12-19); step 1 built (DUP 0.05: `common/dupcore.inc` and the undo copy); steps 2 and 3 built (0.02, [below](#built-diskutil-002); now 0.05).** Where the design and the built app differ, the built section is right. It replaces the roadmap's "partition tool, a RAM disk" idea. It is [DUP](DUP.md)'s engine with a window around it, laid out like the Mac's Disk Utility: a list of drives on the left, the chosen disk on the right, and a few named actions. DUP stays the small command.

## What it is for

- To see every drive and disk at a glance: kind, DOS, free blocks, partitions, and the REU's partitions.
- To do DUP's work with the mouse and without typing verbs: check a disk, format, relabel, reorder the directory, make folders, set types and locks.
- To do what DUP does not do yet: copy a whole disk, keep an undo copy of the directory, and manage partitions where a drive allows it.

## Where it runs

An app, `DISKUTIL.R64`, in TOOLS on the main disk and on the CLI disk. It is not on `plain.d64`: that disk has 27 blocks free and keeps only the essentials. It is an **aware** program ([MEMORY.md](MEMORY.md#three-kinds-of-programs)): it runs without xdos64 and does more with it.

| Machine | What works |
| --- | --- |
| xdos64 (any build, XDOS64S too) and an REU | everything |
| no REU | **a reduced mode** (recommended over refusing): the drive list, INFO, FIRST AID's check (read only), LABEL, FORMAT, the directory window as a viewer. Directory writes, repairs and DISK COPY are greyed out, and the status line says `NEEDS AN REU (THE UNDO COPY)`. Without an REU there is nowhere safe to keep the undo copy (below), so these actions are not offered. |
| no xdos64 | as above, and also no REU partitions and no mounting on the Ultimate. Those rows are greyed out with `NEEDS XDOS64` |

## The window

The window follows [GUI.md](GUI.md#the-screen) in the mac64 look (chars14_mac, light and dark):

```
 x DISK UTILITY V0.01 ==================@
  DRIVES     8: RUN64          2612191200
 >8  1581   KIND  1581 DISK, CBM DOS V10
  9  1541   FREE  926 OF 3160 ######....
  10 ULT    DIR   88 FILES, 208 FREE
  11 -      PARTS (NONE)
  U  ULT
  REU 512K
 ...
  DIR  AID  COPY  PARTS
  8: 1581   926 BLOCKS FREE           64U
```

- **The drive list** (left, 11 columns): 8-11, U (when there is an Ultimate) and REU, each with its kind as SYSINFO names it (`1541`, `1581`, `SD2IEC`, `CMD HD`, `ULT`; `VICEFS`, VICE's own drive; 0.03: a drive with JiffyDOS told by its ROM's place, an sd2iec by its answer to `UI`, sent only when nothing else names it). A drive that is not there is greyed out. CRSR up/down or a click chooses; **R** asks again (a disk was changed).
- **The panel** (right) shows the chosen drive. For a disk: its name and ID in the header; the disk's kind and the drive's DOS string; blocks free of total, with a bar; files and free directory entries; GEOS or a boot block when found. For a drive with partitions: their list (`$=P`), with the current one lit. For the REU: its size, the partitions with their ranges and use, and the free space (`common/reufree.inc`).
- **The button bar**: **DIR** (D, or RETURN: the directory window), **AID** (A: FIRST AID), **COPY** (C: DISK COPY), **PARTS** (P: the partitions window). Each button is greyed out where it does not apply.
- **The pop-up menu** (the right button, SHIFT+RETURN): `INFO`, `FORMAT...`, `LABEL...`, `UNDO...` (when an undo copy matches this disk), `MOUNT...` (U, an image row), `INIT`, `VALIDATE...` (asked first, with FIRST AID's warnings).
- **Quitting**: Q, the close box or C= + Q. If directory changes have not been written, it asks first (below).

## INFO and FIRST AID

**INFO** is DUP INFO in the panel. It also shows the directory's chain, the BAM blocks, and the drive's `UI` answer **only on request** (`UI` resets the drive).

**FIRST AID** runs DUP CHECK's tests and adds read-only ones. The results open in a dialog (`common/frame.inc`): one line per finding, `OK`, `NOTE` or `FAULT`, with the track and sector.

| Finding | Repair offered |
| --- | --- |
| the directory chain loops, leaves its track or runs too long | none: `USE DUP BLOCK, OR COPY THE FILES OFF` |
| a directory block is free in the BAM | none yet (DUP has no BAM write). VALIDATE would mark it, so it is offered with the warnings below |
| two entries on the same first block | none: both are named |
| an open file (`*`, a splat) | SCRATCH it, asked |
| blocks lost (free count against the files' blocks) | VALIDATE, asked |
| a boot block (1,0 `CBM`: our disks' C128 boot), GEOS (`GEOS format` in the header), REL files | NOTE only, but they are named in VALIDATE's question: **V frees a boot block and breaks a GEOS disk** |

The rule is to repair only what DUP can repair, and only safely. Every repair is asked first (`REPAIR 8: "RUN64" 2612191200?  REPAIR  CANCEL`) and an undo copy is made first. FIRST AID never runs `V` without asking.

## FORMAT and LABEL

- **FORMAT...** opens a dialog (`common/options.inc`) with the name, the ID and **QUICK** (one toggle button, lit when on: `N0:NAME` without an ID, which keeps the ID and clears only the directory). The question names the drive and the disk, as DUP's does: `FORMAT DRIVE 9, "OLD NAME" T9? ITS FILES GO.  FORMAT  CANCEL`. It is offered for 1541, 1571 and 1581 disks and the Ultimate's emulated drives. It is not offered for sd2iec, CMD partitions or the software IEC drive until PROBE says what `N` does there.
- **LABEL...** is DUP LABEL: the header block is rewritten (name, and ID if one is typed). It is asked first, and an undo copy is made.

## The directory window

This is DUP's EDIT ("not yet" in DUP.md) with the mouse. It opens one level down from the drive list (the back button reads `←DRIVES`). It is a list in [DIRLIST.md](DIRLIST.md)'s list view: blocks, name, type, lock, the fake folders with disclosure triangles as in Bench.

| Action | Keys | Mouse | Is |
| --- | --- | --- | --- |
| move an entry | SHIFT + CRSR up/down; or M on a row, then RETURN where it goes | drag the row; a line shows where it will land | DUP MOVE |
| sort a folder | pop-up `SORT BY` NAME, TYPE, SIZE (a select control) | | DUP SORT |
| new folder | N, its name typed in place | | DUP FOLDER |
| type | T: PRG, SEQ, USR as a select control | | DUP TYPE |
| lock | L: one toggle, `<` shown, lit when locked | | DUP LOCK, UNLOCK |
| rename | E or a double click on the name: typed in place, checked for a name already taken | | an entry edit |
| scratch | DEL: asked, naming the file, drive and disk | | `S0:` |

- **Changes are collected and written together** (recommended, see open questions). Moves, sorts, folders, types, locks and renames change DUP's ORD list and entries in memory, and the title bar shows a change mark. **W** (WRITE) or leaving the window asks `WRITE 8: "RUN64" 2612191200?  WRITE  DISCARD  CANCEL`. The write makes one undo copy and does one write with DUP's verify. SCRATCH goes through the drive at once (the drive frees the blocks), so any pending changes are written first, and asked.
- **Big drives** (sd2iec, CMD native, the Ultimate's folders) have no CBM directory blocks to edit. There the window is the listing (`dirlist.inc`, later `f_dir`) with rename and scratch by DOS commands, and real folders (`MD:`, `CD`). Reordering, types and locks are greyed out.

## DISK COPY

DUP's draft ([DUP.md](DUP.md#not-yet)), in a window: the source is the chosen drive and the destination a select control of the drives of the **same kind**.

- **Blocks**: those the BAM marks as used, plus the whole directory track. Read with `U1` and written with `U2`, a track at a time. The destination becomes the same disk: name, ID, BAM and all.
- **Kinds**: 1541 to 1541 (a 1571 as a 1541 counts as one), 1571 to 1571 when both are double-sided, 1581 to 1581. Anything else is refused: `COPY FILES INSTEAD (PIP)`.
- **The buffer**: with an REU, whole tracks into a named block, so a **one-drive copy** works as well: the source read whole (a 1541 disk 171 KB, a 1581 disk 800 KB, in passes when the REU's free space is smaller), then `INSERT THE DESTINATION IN 8`. Without an REU it is greyed out (above). If two-drive copies prove safe, a later reduced mode could do them through the C64's free memory.
- **The question**: `COPY 8: "A" 01 TO 9: "B" 02? 9'S FILES GO.  COPY  CANCEL`.
- **Progress**: a bar showing the track (`TRACK 12 OF 35`), blocks done of blocks used, and STOP.
- **VERIFY**: a toggle, lit when on (the default). Each written block is read back and compared (`?VERIFY FAILED 9 T S`, and the copy stops).
- **STOP and RUN/STOP** take effect at a track's end, never between a write and its verify. The destination is then half a disk, and the window says so: `9: IS INCOMPLETE: COPY AGAIN OR FORMAT`.
- **Speed**: the bus is nearly all of it (a full 1541 disk is about 7 minutes to read and 8 to write at the stock KERNAL's rates, [PIP.md](PIP.md#the-copys-buffer)). JiffyDOS and the U64 numbers are for the user to measure (TO TEST), not for long VICE true-drive runs.

## PARTITIONS

The window lists the chosen drive's partitions: number, name, type, size where the drive says it. RETURN goes into one (`CP n`, as Bench does, [PARTITIONS.md](PARTITIONS.md)). What can be changed depends on the drive:

| Drive | List, go in | Create, delete | When |
| --- | --- | --- | --- |
| 1581 | its CBM partitions (entries of type CBM); `/0:NAME` goes in, `/` goes back | create: `/0:NAME,` + start track, sector, block count + `,C`, asked; delete: scratch the CBM entry, asked, the blocks freed by the drive | designable now: VICE has a true 1581 |
| CMD HD, FD, RAMLink | `$=P`, `CP n`, `G-P` | **never**: CMD's own tools write the system partition | the list now; no CMD drive in VICE |
| sd2iec | `$=P`, `CP n` (the card's FAT partitions) | never from the C64 | the list now |
| the Ultimate's software IEC drive | `$=P`, `CP n`, `G-P` (the menu's partition config, `.IPR`): known to work (below) | **only after PROBE**: whether the command interface can add or remove one (`ADD_PARTITION`?) | the list now; making them after PROBE |
| the REU | the EBR's table ([XDOS.md](XDOS.md#partitions)): name, range, KB, who uses it | create, delete, resize: the new table sent as `XDOS64 REU:`'s string through a new xdos64 call (`rx_settab`, about 60 bytes, from `rx_mount`'s parser). Asked first, saying what is lost: `XDOS'S BLOCKS START EMPTY` when XDOS's range moves, and MIDIPLAY's fixed cache in bank 0 when a partition takes it. Ranges in KB, snapped to banks | designable now (VICE has an REU) |
| the REU RAM disk ([XDOS.md](XDOS.md#planned)) | its partition, its files as a drive | FORMAT empties its directory | when the RAM disk exists (FILEAPI step 5) |

**MOUNT...** (cheap, recommended): on a big drive's `.D64`, `.D71` or `.D81` row, it mounts the image on the Ultimate's drive A or B through xdos64's `uf_mount` (Bench already does this). It is greyed out without xdos64 or an Ultimate.

## Safety

- **Every write is asked first and names the drive and the disk** (`8: "RUN64" 2612191200`). Only the question's own button or Y goes on; any other key cancels. There is no `/F` in the app.
- **V is never run by itself.** It is offered only from FIRST AID or the pop-up menu, with the boot block, GEOS and REL warnings.
- **The undo copy**: before any write to the directory, the BAM or the header, the whole directory track is kept in the REU as the named block `DU.UNDO` (1541: track 18, 19 blocks, 4.75 KB; 1581: track 40, 40 blocks, 10 KB). The drive number and the disk's name and ID are kept with it. It survives a reset (the EBR). **UNDO...** writes it back, asked, only to a disk with the same name and ID. DUP gets `DUP UNDO` on the same block (its "not yet").
- **RUN/STOP** is looked at between blocks while reading and between tracks while copying. It is not looked at during a directory write (a few blocks, as in DUP). A write is never stopped between a block and its verify.
- **The bus runs at 1 MHz** around every transfer (`common/turbo.inc`, as the file API does): block reads at the U64's turbo come in with wrong bytes ([FILEAPI.md](FILEAPI.md)).
- **Errors are shown as the drive gives them** (`26,WRITE PROTECT ON,18,00`), and the action ends there.
- **Not touched**: REL files' side sectors, GEOS disks' directories (read only), a 1581's partitions from outside them.

## How it is built

- **`common/dupcore.inc`**, split out of `cmds/dup.s`: `detect` (the disk's kind), `rd_blk` and `wr_blk` (`U1`, `U2`, `B-P`), `dir_load`, `dir_save` with its verify, `bam_at`, `is_free`, `free_n`, the ORD list (`ord_mk`, `isort`, `mv_build`), `match`, CHECK's tests, and the new undo copy. That is about 3 KB of DUP's 6.4 (as built: 3.5 KB of DUP 0.05's 7.1, the undo copy 0.5 of it). DUP keeps its verbs and its `DUP>` loop on top of it, so its size hardly changes.
- **Shared with the installer**: pip's buffered copy moves to `common/` ([INSTALL.md](INSTALL.md)), and so does SYSINFO's `drive_id` (the drive's kind; it writes `KEEP_DRIVES` and `CAP_DRV`, [SYS.md](SYS.md#capabilities)). The partition routines are `common/parts.inc`. DISKUTIL uses all three.
- **The GUI**: `popup.inc`, `frame.inc`, `options.inc`, DIRLIST's `listview.inc` (or Bench's list until it exists), `theme.inc`, chars14_mac at $2000 (as SYSINFO).
- **The file API**: the big drives' listing goes through `f_dir` once it exists (FILEAPI step 3), and the RAM disk through its source (step 5). Block access (`U1`, `U2`) stays DUP's own: the API has no block calls, and none are needed.
- **Sizes** (estimates): code about 10-12 KB (dupcore 3, the window and dialogs 5-6, the shared GUI pieces 2.5, parts and drive_id 1.5). With the font, the file is about 16 KB, 64 blocks. In memory: the code to about $3800, DUP's entries buffer (ENT, 37 pages, 9.5 KB: a 1581's 296 entries), and a track buffer. Everything fits in the TPA with BASIC's ROM in.
- **The letters**: `+PNCEIG #T`, without `D`: it changes disks, and Bench reads them again when it comes back.

## Built: DISKUTIL 0.02

`DISKUTIL.R64` in TOOLS on the main and CLI .d81s, help `DISKUTIL.MD`. The user, 2026-12-25: "diskutil doesn't seem to do much or work very well yet. improve it."

```
 x DISK UTILITY  V0.02 =================@
 DRIVES      8: "DEMO DISK" D1
  8 1541     KIND  1541 DISK, DOS 2A
  9 -        DOS   CBM DOS V2.6 1541
 10 OTHER    FREE  609 OF 664
 11 -        USED  55
             ##......................
             DIR   2 BLOCKS, 7 FREE
             BOOT  NONE
             UNDO  A COPY IS KEPT
             BAM
              1  ....#..#
  DIR   AID   LABEL   FORMAT   UNDO
  VALIDATE   REREAD  PROFILE
```

**Wrong in 0.01, fixed:** the bus was not at 1 MHz while reading or writing; a two-sided 1571 disk was read as one side (467 of 664 blocks for 1131 of 1328: a 1571 starts as a 1541 on a C64, so `U0>M1` is sent, and `U0>M0` at the end); the last disk's numbers stayed while the next was read; each CRSR step read a disk at once (now a moment later); no sign of progress (now the track and sector); RUN/STOP while reading quit the app (now it stops the reading); 65535 blocks free shown as such (`16 MB OR MORE`); FORMAT without an ID on an unformatted disk.

- **The panel**: a CBM disk's numbers and BAM map by dupcore; other drives their header, blocks free and partition (`G-P`). BOOT: track 1, sector 0 (`RUN64`, `C128 "MESSAGE"`, `NONE`), read only.
- **Boxes** ask every write, naming the drive and the disk as read just then; only the action's own key or button goes on. FORMAT has QUICK, a toggle.
- **DIR, the directory window**, a CBM disk: MOVE (M, CRSR, RETURN; or drag), SORT, TYPE, LOCK, RENAME, FOLDER (fake), collected; WRITE writes them after one undo copy, each block verified, only the blocks that changed; leaving asks WRITE, DISCARD or CANCEL. SCRATCH goes through the drive, asked. SPACE or the triangle closes a folder; a closed one moves with its files, over whole folders. Another disk in the drive: refused (`?ANOTHER DISK IS IN THE DRIVE`). Without an REU: a viewer.
- **DIR on other drives** (sd2iec, CMD, the software IEC drive): the listing by `$`, RETURN into a folder or partition, RENAME, SCRATCH, FOLDER (`MD:`; a folder removed by `RD:`), PARTS. The rest is greyed.
- **UNDO** puts the kept directory track back, asked; UNDO again puts this one back. The same block as DUP's (`DU.UNDO`).
- **FIRST AID**: DUP CHECK, and files not closed, blocks in no file, blocks used but free in the BAM, notes for a boot block, GEOS and REL. The only repair is **VALIDATE** (lit when it would help), asked, with what it breaks; a C128 boot block it frees is marked used again.
- **PROFILE**: 19 commands and features, YES, NO or `?`. Asked at once: those that only read (`U1`, `B-P`, `M-R`, `T-RA`, `G-P`, `$=T`). By the drive's kind: the rest, `N0:` and `V` only so (never tried). MORE, asked, tries `R:` `C:` `S:` `MD` `CD` `RD` on a small file and folder it makes and removes, then `UI`. SAVE writes `PROFILE.TXT` on the drive DISK UTILITY came from. What a drive turns out not to have is refused with the reason; a drive that answers `U1` is read by its blocks. `cmds/diskutil_prof.inc`; `make DU_PROFILE=0` leaves it out. It uses drive_id.inc and parts.inc; drvprobe.inc's checks print as they go, so not those.
- **PROBE** (DEV build, X or the menu): as before, now an overlay in the REU, which it needs.
- **Sizes**: 30.8 KB, 125 blocks (PROFILE 3.0 KB of it); the DEV build about 7 KB more. `cmds/diskutil.cfg`: code to $1FFF, font $2000, code and texts $2800-$5A71, an **overlay** $6000-$88A0 (the directory window, FIRST AID, PROFILE) where the undo copy goes too: kept in the REU as `DU.OVL` and brought back after each copy; the entries $8900, the disk's blocks $B200-$BFFF (BASIC's ROM out), variables $C000-$CB1C. No room in the REU for the overlay: no undo copies, so as without an REU.
- **Not yet**: DISK COPY, PARTITIONS and MOUNT, the U and REU rows, scratching one unclosed file from FIRST AID, tooltips.

### BOOTBLOCK

(0.05, `cmds/diskutil_boot.inc`; the user, 2026-12-29.) run64's boot loader ([boot/](../boot/README.md)) on track 1, sectors 0 and 1, of a 1541, 1571 or 1581 disk. **B** takes the disk's first program (`:*`), in DIR the chosen one.

- **MODE**: C64; C128; C128 with 80 columns. At first by the program's address ($1C01: C128). The program is loaded and run as BASIC's are; one made for another address: said, `MAY FAIL`.
- **LOOK**: the colours as they are, or one of four sets. The loader has no other options.
- **The name** may have 12 characters; a longer one is cut to 11 and `*`, refused when another file starts so and comes first.
- **The message** (`BOOTING HELLO...`) is the name's first 5 characters. **`RUN64` only for the program RUN64**: KICK64 and PREFS take a disk with that message for the system's. PREFS's bytes stay when it is written again.
- **Track 1 in use** by a file: refused. No undo copy: REMOVE is the way back. It empties sector 0 and frees the two blocks; of another maker's block only sector 0.
- **Who starts it**: a C128 (drive 8, at power-on or `BOOT`); KICK64 (C64 mode; its own search first: [CARTRIDGE.md](CARTRIDGE.md)). A plain C64 does not look. Bench's `B` starts the first file, whatever the block says.
- **One change to the loader**: its `JMP $0800` (C64 mode, bit 6 of byte 17) relied on a `BRK` with $03 = 8, which only a `SYS` sets; ours goes to where that leads, $0C09.
- Tried in VICE: written on all three kinds, started by an x128 (BASIC and a 37 KB machine code program in C64 mode, a BASIC 7 one) and by KICK64.

### Planned: BLOCKS and the BAM on the whole screen

(The user, 2026-12-29: "some kind of block viewer / editor", "fullscreen view of BAM, with quarter character blocks".)

- **BAM**: a dot a block, four in a character: tracks across, sectors down. A 1581 (80 tracks of 40) fills 40 columns by 20 rows, a 1571 35 by 11, a 1541 18 by 11. The cursor or a click names the block; RETURN opens it. One colour a character; so the file under the cursor is shown by its name, or all of its characters lit.
- **BLOCK**: 256 bytes as hex and text, half a block a page in 40 columns (16 rows of 8). N the next in the chain, + and - the neighbours, T a track and sector typed. Editing in memory, by hex or text; WRITE asks, compares the block on the disk with what was read, verifies, and keeps the old block for UNDO.
- **Room**: the overlay is full (about 100 bytes left). These two would be a second overlay, from the REU, or from the disk without one.

## In order

Each step is one release.

| Step | What | Needs first |
| --- | --- | --- |
| 1 | **built (DUP 0.05)**: `common/dupcore.inc` out of DUP (DUP's behaviour the same, its version up); the undo copy and `DUP UNDO` ([DUP.md](DUP.md#the-undo-copy)) | nothing |
| 2 | **built (DISKUTIL 0.01)**: the drive list, the panel (INFO), FIRST AID's check (read only), LABEL, FORMAT; PROBE in the DEV build | step 1; `drive_id` in `common/` |
| 3 | **built (0.02)**, PROFILE with it: the directory window: moving, folders, types, locks, renames, WRITE, scratch, UNDO; the repairs | step 2; DIRLIST's `listview.inc` (or its own list) |
| 4 | DISK COPY, with the REU, verify | step 3 |
| 5 | PARTITIONS: the 1581's and the REU's (`rx_settab` in xdos64); the drives' lists; MOUNT | step 2; xdos64 |
| 6 | the Ultimate's partitions (create and delete, if the firmware allows), the big drives through `f_dir`, the RAM disk | PROBE's answers; FILEAPI steps 3 and 5 |

The roadmap said "after the file API's directories and assigns". Only step 6 waits for those.

## Open questions, with a recommendation each

1. **The name.** DISK UTILITY (`DISKUTIL.R64`, title `DISK UTILITY`) as on the Mac, or **DISKS** (short, a Bench tool), or **DUP** for both (the app `DUP.R64`, the command `DUP`). *Recommended: DISK UTILITY*, so that DUP stays the command's name.
2. **Without an REU: refuse or reduce?** *Reduce* (the table above). A disk tool that can look at disks is still useful on a plain C64, and the writes that need an undo copy are the ones left out.
3. **Directory changes: written at once or collected?** GUI.md says "immediate". *Collected, with WRITE*: one undo copy and one write instead of a write per drag, and a change can be undone before anything touches the disk.
4. **The undo copy without an REU** (a `DU.UNDO` file on another drive). *Not now*: it doubles the writes and needs a second drive. Add it later only if the reduced mode is too small.
5. **The Ultimate's partitions: create from the C64?** *Wait for PROBE*: list and go in only, until its answers show a command that is documented and safe.
6. **A copy between different kinds** (1541 to 1581, or to an image on the Ultimate). *No block copy*: a COPY ALL FILES on pip's routines instead (the installer's copy), and the installer's COPY THE DISK IMAGE for the Ultimate.
7. **VALIDATE in FIRST AID.** *Offer it, asked, with the warnings*, and never run it alone: it is the only repair the drive itself can make for a BAM, and it is safe on a plain data disk.

## What only the U64 can tell (PROBE)

PROBE (DRVPROBE 0.01's checks, now in DISKUTIL's DEV build: [INSTALL.md](INSTALL.md#answered-on-the-u64-drvprobe-001-2026-12-19-probe-081-001)) tells which of `U1`/`U2`, `B-P`, `N0:`, `$=P`, `G-P` and `/0:` the software IEC drive and the emulated drives A and B take, and how they answer. **Answered for the software IEC drive** (2026-12-19, [INSTALL.md](INSTALL.md#answered-on-the-u64-drvprobe-001-2026-12-19-probe-081-001)): it speaks CMD's partition commands, so **listing and selecting the Ultimate's partitions works** (`$=P`, `CP n`, `G-P`; the PARTITIONS row above can be built as for sd2iec). Still unknown: **making or deleting a partition** from the C64, and the block commands (`U1`, `U2`, `B-P`: not probed), so DUP's verbs and FIRST AID stay off that drive until a probe says so.

**PROBE as a DEV build option**: the checks live in `common/drvprobe.inc`; DISK UTILITY built with `DEV=1` has a PROBE item that runs them and saves the report as FBLINE does. Built: DISKUTIL's DEV build has it ([above](#built-diskutil-002)), and DRVPROBE is on no disk now. The include's entry points: `dp::default` (the drive to offer), `dp::present`, `dp::run` (A the drive, X $80 the write tests, Y the home drive: the checks, then the report); its text through CHROUT, about 6.6 KB with what it includes, 8 bytes of zero page.
