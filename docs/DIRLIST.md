# One directory module and one list view (a design)

2026-12-18. The user: "when they are stored in common c64 formats (such as those loaded with load"$") this is like a basic program / resource file. there might be various bits in this storage that could be useful so that this information doesn't have to be handled elsewhere." Nothing is built yet; this note is the survey, the format, the bits and the order of work. It follows `docs/PARTITIONS.md` (branch `partitions`, not merged yet): a partition list (`$=P`) is one more listing.

## Who reads a directory today

| Program | Reads | Kept in memory | State per entry, where | UI | Code |
| --- | --- | --- | --- | --- | --- |
| Bench (`mb/mb64.s`, 3 builds) | `"$"` OPEN 2 / CHRIN (`read_dir`, `getb`, `parse_line`); drive U by the UCI (`mb/ufs.inc`) | parallel arrays, 144 entries: `f_blk_lo/hi`, `f_len`, `f_type` ×3, `f_flag`, `f_names` (26 each): 33 B an entry, 4752 B, **twice** (`fd_all`, the whole list kept for fake folders, HIBSS) | the cursor `sel`/`top` (per drive `d_sel`/`d_top`, per level `nav_s`); `f_ind` (each row's folder, 144 B); open folders `fd_opn` (16 bits per drive); the view `vshort`/`vflip`; icons and `APP` worked out at each draw | CRSR, F3/F5, HOME, RETURN, E, M, B and SHIFT+RETURN (boot), P/DEL/← back, 8 9 0 1 U, `.`/A view, SPACE + - triangles; mouse: click, double click, triangle, right button menu, scroll bar, wheel (3 lines) | about 2.4 KB: `read_dir` 215, `parse_line` 239, `fd_*` 470 + `fd_sep` 106, `v_*` 370, `draw_list` 415, `sb_*` 500 |
| `common/chooser.inc`: CHOOSE, READ, CHECKLIST (OPEN), KLANG, MIDIPLAY, txed64, Sonido64 (LOAD) | `"$"` OPEN 2 / CHRIN (`ch_read`, `ch_parse`) | arrays, `CH_MAX` 144 (MIDIPLAY 128): `ch_elen` (bit 7 a fake folder), `ch_t1..3`, `ch_names` (16): 20 B an entry, no blocks; variables 3.0-3.3 KB | `ch_sel`, `ch_top` only; a fake folder is **read again** from the drive | as Bench's keys minus E M B A . SPACE; mouse, scroll bar, wheel (`PORTS_WHEEL`), OK/CANCEL clickable | about 3.4 KB in each of the 7 (CHOOSE: $0E11-$1B71) |
| PIP `$` (`cmds/pip.s`) | TALK / ACPTR (`dir_read`) | one 32-byte record an entry at TAB (blocks, type, flags: `*`, $80 separator; label length; name 16) | none (printed once) | text, fake folders as Bench's, `FOLDER/` | about 0.6 KB |
| DUP (`cmds/dup.s`) | the directory's **blocks** (U1) into ENT | the DOS's own 32-byte entries, in place | **flags in the entries' link bytes** (`R_FL`: `F_USED F_SEP F_MARK`; the real links kept aside in `lnk_t`/`lnk_s`) | text verbs (SORT, MOVE, FOLDER) | (edits the disk: stays its own) |
| imon / CLI `$` | TALK / ACPTR, streamed to the screen | nothing | - | text | small |
| UPDATEDB, PREFS SCAN (`cmds/appscan.inc`) | `"$"` OPEN / CHRIN | the `.R64` names only, 64 × 16 | - | text | (part of appscan) |
| GETINFO | `"$:NAME"`, one entry | blocks, type, lock | - | - | small |
| ISHOWSPEED DIR FULL | `"$"` CHRIN, timed | counts only | - | - | - |
| KICK64 | `"$"` CHRIN | its menu's names | - | click to run | (cartridge) |
| SYSINFO, INFO | none (no directory) | | | | |

Nobody sorts in memory (DUP sorts on the disk); nobody has type-to-find; Bench is the only one with the blocks, icons, triangles, views and a menu; the chooser the only one with a skin and a result path.

## "We did something similar elsewhere already"

- **REMX lines' third byte** ([RESOURCES.md](RESOURCES.md#the-line-format-remx), decided 2026-12-13): a resource kept in memory may use the space after `REM X` as "bits of its own, one byte per line (marked, done, chosen, seen)", written back as a space when saved. Reserved, used by nobody yet.
- **DUP's entries**: the DOS's 32-byte entries kept as read, their first two bytes (the block's link, which only entry 0 of a block uses) taken for DUP's flags; the links put back when written.
- **Our LNKPRG** ([INTERNALS.md](INTERNALS.md#lines-in-memory-and-our-own-lnkprg), `ln_relink`, txed64's `relink`): lines LOADed anywhere and linked again. That is what frees the links below.

## Measured (VICE 3.8, PAL, virtual-device traps, 2026-12-18)

The build's `.d81`: 98 entries (11 separators), header and BLOCKS FREE: 100 lines. Scratch program `dm.s` (CIA 2 timers, cycles).

| Way | Bytes | Cycles | Time |
| --- | ---: | ---: | ---: |
| `LOAD"$",8` to $4000 | 3198 | 327,052 | 0.33 s |
| OPEN / CHRIN, stored | 3198 | 228,678 | 0.23 s |
| TALK / ACPTR, stored | 3198 | 142,165 | 0.14 s |
| the 100 lines relinked (a walk to each 0) | | 43,136 | 0.04 s |

| In memory, the same 98 entries | Bytes |
| --- | ---: |
| LOAD"$" as sent (32 a line) | 3198 |
| packed (padding spaces taken out: `"NAME" PRG`, about 20 a line) | about 1970 |
| Bench today (fixed arrays, twice) | 9504 |
| the chooser today (fixed, 144) | 2880 + 0.4 KB |

With traps the drive costs nothing, so this is the C64's side alone: LOAD's per-byte path is the slowest of the three. On a stock bus all three are bus-bound (SPEED.md: 1581, 59 files, 3.9 s). **LOAD wins only with a fast LOAD**: JiffyDOS (6418 against 582 bytes a second for files on the U64's 1581), a DMA, the REU. Whether JiffyDOS speeds up `LOAD"$"` (the drive makes the listing) is for the U64 to tell; nothing else here changes if it does not.

## The format: the listing as LOAD"$" gives it

The directory is kept as the drive sends it, a BASIC-like listing: per line `link (2) blocks (2) text 0`, the header line first, BLOCKS FREE last, two zeros at the end. The drive's links mean nothing (a 1541 sends $0101 in each; the KERNAL's LOAD does not relink), so **the two link bytes are ours: 16 bits a line**. Lines are reached through an index (2 bytes an entry: the line's address), never through the links; before the listing is SAVEd as a file for LIST, it is relinked (0.04 s).

| Byte | Bit | Name | What | Set by |
| --- | --- | --- | --- | --- |
| 0 (link low) | 7 | `DL_SEL` | selected (the cursor's row; several later, for a mark-and-copy) | the view |
| | 6 | `DL_OPEN` | a folder row open (the disclosure triangle) | the view |
| | 5 | `DL_HIDE` | not in the view (the mask, the short list, a closed folder's file, an empty separator) | the filter |
| | 4-0 | `DL_FOLD` | the fake folder it is in, 1-31 (0: none; a separator: its own) | the read |
| 1 (link high) | 7 | `DL_SEP` | a separator (`fd_sep`) | the read |
| | 6 | `DL_INTO` | can be gone into: DIR, CBM, a disk image (by extension), a partition row, a labelled separator | the read |
| | 5-3 | `DL_KIND` | the type: 0 DEL, 1 SEQ, 2 PRG, 3 USR, 4 REL, 5 CBM, 6 DIR, 7 other | the read |
| | 2-0 | `DL_ICON` | the icon: folder, program, app (`.R64`), document (an app claims it), disk, page, partition | the read (Bench: with the apps table) |

The places weighed:

| Where | Free bits | Cost |
| --- | --- | --- |
| **the link bytes** (chosen) | 16 | an index (2 B an entry, needed anyway for n-th and sorting); relink before a SAVE for LIST; a line with both bytes 0 must never be walked by its link (nobody does) |
| the blocks word's top bits | 1-2 | CMD HD and the Ultimate send up to 65535 (files of 8 MB+, BLOCKS FREE `$FFFF`); every read masks; LIST shows wrong sizes |
| the text's padding spaces | 0-10, per drive | sd2iec, the Ultimate, drive U and a packed listing lay them out differently |
| a byte after the line's 0 | 8 | no longer the format: LIST and relink break, and LOAD cannot leave the room |
| arrays beside the lines (today) | any | a byte an entry each: kept only for the index |

The state goes with the listing: kept in the REU per place, a listing brings back its cursor and its open folders. That replaces Bench's `nav_s` (the line chosen per level), `fd_opn` (and its 16-folder limit: 31), `f_ind`, and the chooser's second read of a fake folder.

**Packing** (`DL_PACK`, a build option): after the read, each line's text squeezed to `"NAME" TYP` (`*` before the type, `<` after, when there): about 20 B an entry instead of 32, still a listing that LIST shows (unaligned). One pass, about 50,000 cycles for 100 lines, some 60 bytes of code. For the choosers, where memory is short; Bench keeps the lines as sent.

## The module: `common/dirlist.inc`

| Routine | What | Bytes (estimate) |
| --- | --- | ---: |
| `dl_read` | drive, name (`$`, `$:PAT`, `$=P` from `pt_dname`) → the listing at `DL_BUF`: **LOAD** when the drive's largest listing fits (1541/1571: 144 entries, 4.6 KB; 1581: 296, 9.5 KB), else **TALK/ACPTR** into the same format with a cap (`DL_MAX`, 255): sd2iec, CMD, the Ultimate, the host folder; then the index, the kinds, the separators and folder numbers; drive U (`ufs.inc`) writes lines in the same format (blocks 0, the extension as the type) | 450 (`fakedir.inc` in it) |
| `dl_nth`, `dl_next`, `dl_prev` | entry n → the line (the index); the next or previous not hidden | 60 |
| `dl_name`, `dl_type`, `dl_blocks` | the quoted name (its start and length), the type's letters, the number | 80 |
| `dl_mask` | a mask: kinds (bits of `DL_KIND`) and extensions (`.MID .IN64`); folders, images and partitions always shown; `.` toggles it off | 120 |
| `dl_fold` | open, close, toggle a folder row: `DL_HIDE` on its files (no reading) | 60 |
| `dl_sort` | the index sorted, the lines unmoved: by name, type, size, or the disk's order (a Shell sort, in place; within each folder, the folders kept in order) | 150 |
| `dl_keep`, `dl_back` | the listing to and from the REU (xdos64's kept blocks, as `MB64.STATE`): a block per place, the key drive, partition (`pt_cur`), path (Bench's levels), the stamp (the header line and BLOCKS FREE) | 120 |
| | **in all** | **about 1.0 KB** |

**Trees.** Fake folders are one level, in one listing (`DL_FOLD`). A real directory or partition is its own listing (its own read, its own REU block); the partition list is a listing of folder rows. Showing a real directory open in place, as a tree, is the same view walking a second listing after the folder's row (a depth per listing, not per line): later, and only if wanted (the user, 2026-12-13: triangles "for the fake folders only").

## The list view: `common/listview.inc`

One view, in the program's skin (chooser.inc's `GLYPHS_FONT`), for Bench and every chooser:

| Input | Does |
| --- | --- |
| CRSR up/down, F3/F5, CRSR left/right, HOME | a row, a page, the top |
| RETURN, a double click | open: go into it (`DL_INTO`) or choose it |
| DEL, ←, the back button | the level above (the navigation bar, as Bench's) |
| SPACE, `+`, `-`, a click on the triangle | a folder row closed or opened (`dl_fold`) |
| `.` | the mask off and on (Bench: the whole list) |
| 8 9 0 1 (U) | the drives |
| the wheel | the list scrolls 3 rows, the cursor stays |
| the right button, SHIFT+RETURN | the pop-up menu for the row ([GUI.md](GUI.md#controls)); in a chooser OPEN, GET INFO |
| type-to-find | a letter typed moves to the next name starting with it; more letters within a second narrow it (not in Bench, whose letters are commands: below) |
| the scroll bar | arrows, track, thumb (Bench's `sb_*`) |

Options per program: the blocks column, icons, the result path (the chooser's `ch_result`), the title bar. About 1.5 KB.

## Each program on it

| Program | Uses | Room for `DL_BUF` | Gains | Bytes |
| --- | --- | --- | --- | ---: |
| Bench | both, as sent | `fd_all` and the arrays (9.5 KB): exactly a full 1581 listing | 255 entries (today 144: a full 1581 is cut); one copy, not two; the REU cache per place; no `nav_s`, `fd_opn`, `f_ind` | -1.0 KB code, -0.4 KB BSS |
| CHOOSE | both, packed | below $4000 (`/X`'s rule) | type-to-find, the menu, the mask by kinds | about -0.4 KB |
| txed64, CHECKLIST, Sonido64, READ, KLANG | both, packed | where `CH_VARS`/`CH_SEGS` are now (under BASIC; $4E00; the file buffer; ...) | the same; fake folders from memory | -0.3 to -0.5 KB each |
| MIDIPLAY | both, packed, or only CHOOSE's swap | $C000-$CBFF: 128 packed entries fit (2.6 KB), as sent do not | the same | about -0.3 KB |
| PIP `$` | `dl_read`, `dl_sort` (new: `PIP $ /S`) | TAB | sorting, big drives capped | -0.3 KB |
| UPDATEDB, PREFS SCAN | `dl_read`, `dl_mask` (`.R64`, PRG) | IMG's room | the same reader | -0.1 KB |
| GETINFO, imon/CLI `$`, KICK64, DUP | unchanged: one entry, a stream to the screen, the cartridge, the disk's blocks | | | 0 |

In all about **3 KB of code less** across the disk, and one place to fix. The real saving is not in bytes: one behaviour, one set of bugs, and the choosers catching up with Bench (blocks, icons, triangles, the menu).

## The order of work

| Step | What | Risk |
| --- | --- | --- |
| 1 | `dirlist.inc` with PIP `$` (text only: the read, the index, the folders, `/S`) | low: no UI; tests the LOAD/stream choice and the cap on sd2iec and the Ultimate |
| 2 | `listview.inc` with CHOOSE | CHOOSE's memory below $4000 (READ swaps it in) |
| 3 | the chooser programs, roomiest first: txed64, CHECKLIST, Sonido64, READ, KLANG; MIDIPLAY last, or on CHOOSE's swap only | KLANG and MIDIPLAY are full (KLANG's tables to $5407); `chooser.inc` stays until the last is moved |
| 4 | UPDATEDB and PREFS SCAN | low |
| 5 | Bench, **after `partitions` is merged** (it changes `read_dir`, `persist.inc`, `nav_*`) | the largest: views, the short list, drive U, the kept place (`MB64.STATE` and `MB64.CFG` grow a version) |

## To decide

1. **LOAD or stream per drive**: LOAD only where the largest listing fits (1541/1571/1581, from the drive's answer); a drive with partitions or unknown is streamed with the cap. Or always stream, LOAD never (simpler; loses JiffyDOS's speed, if it has any for `$`: TO TEST).
2. **`DL_MAX` 255** (8-bit counts and cursor, a full 1581 cut at 255) or 296+ (16-bit everywhere, more code).
3. **SHIFT+RETURN**: GUI.md gives it to the pop-up menu; Bench gives it to BOOT (B). One must move.
4. **Type-to-find in Bench**: its letters are commands (R E M B P A U Q). With a prefix (C= + letter?), or `/` and a name typed on the status line, or not in Bench.
5. **Packing in the choosers** (`DL_PACK`): memory against LIST-alike lines.
6. **Trusting the REU cache**: shown at once and read again only when the stamp (`$:Q#Q`'s header and BLOCKS FREE, 0.2 s on a 1581, 1.3 s on a 1541) differs; or never re-read after a program that says it writes nothing (a new letter, e.g. `+V`).
