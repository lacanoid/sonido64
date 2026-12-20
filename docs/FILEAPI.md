# The file API (design; steps 1-4 built, 0.80-0.83)

The user (2026-12-18): "perhaps we could make some use of a more sophisticated api for file handling (which would fall back to kernal on small and simple xdos builds or without xdos). sort of like cp/m. this could also handle other stuff we considered, such as assigns and possibly other abstractions as well." And: "stub version would have to be very tiny."

**Why now.** At the U64's turbo, files read a byte at a time come in with single wrong bytes ([SYS.md](SYS.md#turbo-h-which-programs); FORTRAN's ?SYNTAX ERROR of 0.76, proven by a crash dump). Every program that reads files has its own KERNAL loop, and each would need the same 1 MHz fix. One API fixes it once, and is the place for assigns, the REU RAM disk and the Ultimate's own file access, already planned in [XDOS.md](XDOS.md#planned).

## The shape

- **One entry, by number**: a "files" library behind xdos64's dispatcher (`JSR XCALL` + `.byte LIB, FN`, [XDOS.md](XDOS.md#planned)), as CP/M's BDOS.
- **The program owns the file's state**: a 16-byte **control block** (FCB) in its own memory; the handle is its address (A/X). The core keeps nothing per file, so any number of files can be open and the core stays small.
- **Blocks, not bytes**: read and write take a buffer and a length. The 1 MHz switch (`$D031`, [turbo.inc](../common/turbo.inc)) is done once inside, around the bus transfer only; the program, compiling or playing, keeps its speed.
- **Errors**: carry set, A a number (one table for every source: the drive's, the Ultimate's, the API's own); a call gives the text.

| Call | In | Out |
| --- | --- | --- |
| `f_open` | FCB (name, mode R/W/A, type) | FCB filled, or carry + error |
| `f_read` | FCB, buffer, length | bytes read; carry + `FE_EOF` at the end |
| `f_write` | FCB, buffer, length | carry + error |
| `f_close` | FCB | |
| `f_load`, `f_save` | name, address (and end) | the whole file, the fast way ([SPEED.md](SPEED.md)) |
| `f_dir` | FCB on `$` | one line a call; `common/fdir.inc` makes it a record (step 3) |
| `f_err` | error number | its text |
| `f_assign` | the table, or a name | read or written whole; a name made the assign's (step 4) |

**The control block** (16 bytes): the source (serial bus, Ultimate, REU, cartridge), the drive and channel, the mode, the state (open, EOF, error), a pointer to the name, and room for the source's own (the Ultimate's file number, the REU offset).

## Names and assigns

`NAME:FILE` resolves through a short table in the core, set by ASSIGN ([COMMANDS.md](COMMANDS.md)): `MUSIC:BACH.MID` → drive 10, folder MUSIC. Given ones: `PROG:` (where the program came from, KEEP), `SYS:` (the disk's SYSTEM folder), later `RAM:` (the REU RAM disk). A name without `:` is the current drive, as now; `8:` to `11:` are the drives.

## Sources behind the calls

1. **The serial bus** (the KERNAL), with the 1 MHz switch: first, the only one in the stub.
2. **The Ultimate's file access** (its command interface, `common/uci.inc`): its SD card and USB directly, 512 bytes a transfer, far faster than the bus.
3. **The REU RAM disk** ([XDOS.md](XDOS.md#planned)).
4. **The cartridge as a drive** ([CARTRIDGE.md](CARTRIDGE.md)).

## The stub: the fallback, very tiny

Without xdos64, or with a small build that has no files library, a program uses **`common/fstub.inc`**: the same four calls straight on the KERNAL, **60-100 bytes**:

- `f_open`: SETNAM, SETLFS, OPEN; `f_read` / `f_write`: CHKIN or CHKOUT, a loop of CHRIN or CHROUT into the buffer, ST checked, CLRCHN; `f_close`: CLOSE. Each with the `$D031` switch (about 10 bytes).
- Not in it: assigns (a name is drive and file), `f_dir`, `f_load`/`f_save` (the KERNAL's LOAD and SAVE as now), error texts (ST only), the other sources.

**The switch**: at start the program asks the dispatcher once whether the files library is there (carry set when not) and points one `JMP` (3 bytes) at it or at the stub; each call after is a plain `JSR` through it. A program that keeps its own KERNAL code needs no stub: it uses the API only when xdos64 has it.

## Sizes (guesses)

The files library in xdos64: 1-1.5 KB with the serial bus and assigns (under the KERNAL or in the REU's part), the Ultimate's source about 0.5 KB more. The stub: 60-100 bytes a program, less where it replaces the program's own loop (`common/dosch.inc`).

## As built (0.80): step 1

- **The calls**: xdos64's library, [ultapi.inc](../common/ultapi.inc) API 11: `uf_f_open` 32, `uf_f_read` 33, `uf_f_write` 34, `uf_f_close` 35, through the stub (`XFN`, `JMP XSTUB`; not yet XCALL). One library entry, `xf_call`, guarded as `dv_chg` (the built-in driver busy, the KERNAL's IRQ and NMI, the VIC's interrupts off) around [fstub.inc](../common/fstub.inc) assembled with `FS_LIB` (its KERNAL calls through `xk_call`, the switch where `tg_ok`).
- **The stub** is the same file without `FS_LIB`: Y the function, A/X the FCB; carry clear, or carry and A = `FE_EOF` ($40), `FE_IO` ($80) or the KERNAL's 1-9; read and write give the bytes done in X/Y. **225 bytes**, not 60-100: the block loops, the stop byte, the length and the switch kept. Both assemblers take it (ca65, `languages/asm6502.py`).
- **The FCB** (16 bytes): `FC_NLEN`, `FC_LFN`, `FC_SA`, `FC_DEV`, `FC_NAME` in the KERNAL's order (`FNLEN` .. `FNADR`: one copy into zero page sets SETNAM's and SETLFS's), `FC_LEN` (2), `FC_STOP` (13: a line), `FC_SRC` (0: the bus), `FC_BUF` (2). No mode byte: the type and mode are in the name, as the drive takes them.
- **The switch to the library**: on the first call (`fprobe`, `languages/rt.asm`): when "XU" is at `XSIG` and an `f_close` of file 0 answers, the one `JMP` points at the library, else at the stub. The C128 builds: the stub only.
- **The languages** (FORTRAN, COBOL; C64 and C128): `rt_getc` and the CHROUT collector (IBSOUT hooked) put lines and LOAD/SAVE through `f_read` and `f_write`; LOAD and SAVE take the free memory as one buffer, the bus at 1 MHz only inside the calls. About 550 bytes of runtime more with the stub ([LANGUAGES.md](LANGUAGES.md)). **APL keeps its own KERNAL calls** (`KFILES`): its C128 build has 383 bytes free, the file runtime is 660 more.
- **Speed** (VICE, true-drive 1541, PAL): FORTRAN's LOAD "BREAKOUT" 15.7 s, was 18.1 s; COBOL's POLYSORT 296.8 s, was 290.6 s (2% slower: 15-byte records, each one call).

## As built (0.81): step 2

- **The switch for ca65 programs**: [fcall.inc](../common/fcall.inc), `fc_find` once at the start (the languages' probe; its FCB the KERNAL's own FNLEN .. FNADR, so only LA changes), then `f_call` to the library, else to `FC_NONE`: the stub, the program's own small `f_read`, or nothing (carry). 93-97 bytes.
- **Byte readers on blocks**: [fbuf.inc](../common/fbuf.inc), `fb_get` and `fb_put` in CHRIN's and CHROUT's places (STATUS as CHRIN leaves it), 256 bytes a call through a page of the program's (`FB_BUF`; not at $D000-$DFFF: the library runs with the I/O in). 181 bytes, 134 without `fb_put`.
- **READ 0.11**: `f_read` straight into the text, 256 bytes a call, the LFs taken out of each block. No room for the stub: without xdos64 its own `rd_kern` (its loop before). +191 bytes (14697 to 14888).
- **txed64 0.40**: loads and saves through `fb_get`/`fb_put`, the library or the stub; that code (499 bytes: the stub 225, the switch 93, the blocks 181) copied at the start to EDITOR after the variables ($C642), the block $CB00. +529 bytes on the disk (14852 to 15381), 4 less in HI.
- **MIDIPLAY 0.33**: the .MID, GM.IN64 and NAME.IN64 through `rd_b`: `fb_get` (block at $C100, LOADOV) with the library, CHRIN without (91 bytes left in HICODE: no room for the stub). +234 bytes.
- **Banking checked**: READ's text runs to $CBFF under BASIC's ROM ($36: READ's, the stub's, and the library's $35 all see RAM there); txed64's text is below $7400; MIDIPLAY's LIB is under BASIC, read through FB_BUF. No buffer or name under the KERNAL or at $D000.
- **Speed** (VICE, true-drive 1581, PAL, CPU cycles from the read's start to its end; before → after, with xdos64 / without): READ, a 49-block text, 25.0 → 25.7 s / 25.0 → 25.6 s; a 26 KB .MD 54.0 → 55.5 / 54.0 → 55.2; txed64 the same text 25.7 → 29.2 / 25.7 → 28.8; MIDIPLAY AMERICAN.MID (49 KB) 113.5 → 120.5 / 113.5 → 112.9. The bus is the time, a byte the KERNAL's either way; the library's own way costs about 100 cycles a byte (xk_call's banking, the block loop), txed64 a little more (`fb_get` beside it). What the library changes is the turbo: before, xdos64's guard ran everything between CHKIN and CLRCHN at 1 MHz (MIDIPLAY's whole conversion); now only the calls, so on a U64 the work between them runs at speed.

## As built (0.82): step 3

- **`f_dir`** (function 37, API 13; fstub.inc's `FN_DIR` 5, uf_f_open + 5, the clipboard's 36 between): the next line of a `$` listing, as `f_read` but ended by the line's 0 (the link, the blocks, the text: FC_LEN at most), FE_EOF at the end. The bus at 1 MHz inside the call only: the chooser drawing between lines runs at the program's speed (with xdos64's guard of 0.78, all of CHKIN .. CLRCHN ran slow). In the library **21 bytes**, in the stub with `FS_DIR` 19. The parsing is the program's: under the KERNAL only 197 bytes are left in XDOS64's DEV build (`make u64`), 45 in XDOS64O's.
- **`common/fdir.inc`** (fcall.inc with `FC_DIR`: its probe is an `f_dir` of file 0, A = 3 "not open" when there, 0 from XDOS64S or an older xdos64): `fdr_open` (A the name's length, X/Y the name: `$`, `$:PAT`, `$=P`; `fdr_fcb+FC_DEV` the drive; the load address read), `fdr_next`, `fdr_close`. **The record** (`fdr_rec`, 29 bytes, the same for every drive):

| Field | What |
| --- | --- |
| `DE_NAME` 16 (`FDR_NMAX`), `DE_NLEN` | the name without quotes (the header's: its padding off) |
| `DE_TEXT` 5 | after the name: the type's letters (`PRG`, `NAT`), the header's ID and DOS type (`S6 3D`); no `*`, `<` |
| `DE_KIND` | `DEK_FILE` 0, `DEK_HEAD` 1 (the first line), `DEK_FREE` 2 (no quotes: BLOCKS FREE, `DE_BLK` the blocks free; 65535: 16 MB or more) |
| `DE_FLAG` | `DEF_LOCK` (`<`), `DEF_SPLAT` (`*`), `DEF_SEP` (a separator, [fakedir.inc](../common/fakedir.inc)'s rule), `DEF_DIR` (DIR, CBM, a `$=P` row) |
| `DE_TYPE` | 0 DEL, SEQ, PRG, USR, REL, CBM, 6 DIR, 7 other, 8 a `$=P` row (`DET_PART`) |
| `DE_BLK` 2 | the blocks (a `$=P` row: the partition's number) |
| `DE_LOFF`, `DE_LLEN` | a separator's label in `DE_NAME` (length 0: no label, a fake folder's end) |

- **Sizes**: fdir.inc 426 bytes (`fdr_next` 319: the name, the type's number, the separator's label), its line and record 70 bytes of BSS.
- **txed64 0.41**, the first user (`CH_FDIR` in [chooser.inc](../common/chooser.inc): its own read, parse and fakedir.inc left out, 587 bytes to 318): +157 bytes in CHCODE, +23 in FCODE, the file 15381 to 15561. The others measured (bytes of directory code): Bench 646 (read_dir, parse_line, mb_fake, fd_sep), the chooser 587 in each of 7 (CHOOSE, READ, CHECKLIST, KLANG, MIDIPLAY, KLING, txed64), PIP 436, GETINFO 219, UPDATEDB and PREFS SCAN 160 (appscan.inc), CLI's DIR 335 and imon's 145 (TALK/ACPTR to the screen: kept, the listing as sent), DUP (U1 blocks: its own). A program without the stub would carry it for f_dir (fcall.inc 97, fstub.inc 244, fdir.inc 426, against 269 of its own left out): about +500 bytes for CHOOSE, more than READ, KLANG and MIDIPLAY have; so only txed64, which had the stub. Next where it pays most: Bench (646 bytes of its own; drive U's lines could come in the same format).
- **Tested** (VICE 3.10, PAL; a 1581 .d81 with separators on 8, a 1541 .d64 on 9, the host folder on 10; no xdos64, XDOS64, XDOS64S): txed64's chooser, drives 8 (a fake folder opened), 9 and 10: the screens' text the same as 0.40's; a test program's records for `$`, `$:K*` and `$=P` (the host folder: the header and BLOCKS FREE only) the same in all three, a locked, a splat and a CBM entry patched in.

### Its users (0.82)

The user: "f_dir in bench and chooser". Options added to fdir.inc (txed64's build unchanged, byte for byte): `FDR_NMAX` the name's bytes (16; Bench 26, sd2iec's long names), `FDR_LMAX` a line's (40; Bench 79), `FDR_BSS` the line and record in BSS, `FDR_NOTYPE` without `DE_TYPE` and `DEF_DIR` (82 bytes less: Bench and the choosers go by `DE_TEXT`); chooser.inc's `CH_FFIND`: `fc_find` before each read (a program that has no start of its own for it).

- **Bench 0.81** (all four builds): `read_dir` through `fdr_open`/`fdr_next` (the library, else the stub: XDOS64S and no xdos64; `$=P` too), `parse_line` and `mb_fake` from the record, the header from the line as sent (a host folder's ID keeps its column), fakedir.inc out; `d_sum`, xdos64's cache stamp, from each line's bytes; OPEN's own error (5) still NO DRIVE, the bus's an empty list and the drive's answer. In: the stub, the switch, fdir.inc; out: 250 bytes of its own: **+426** in each: UBENCH 19672 → 20098, BENCH 19096 → 19522, MB64 15628 → 16054, the plain disk's UBENCH 16629 → 17055.
- **CHOOSE 0.29**: 5759 → 6154 (+395). **KLANG 0.30**: 22447 → 22864 (+417 in the file; the switch in FONT2, fakedir.inc's place after the font; 1073 bytes left in TABLES).
- **Not converted, no room** (the stub, the switch and fdir.inc are 661 bytes, the chooser's own 269 out: about +390 and 70 of BSS): **READ** (the stub in rd_kern's place too: 63 bytes over $51FF in BSS, 27 left in CODE), **CHECKLIST** (tried: MAIN2 370 bytes over, HIGH 62), **KLING** (1 byte free in HIGH, MAIN full), **MIDIPLAY** (26 bytes in HICODE, 227 in CODE; and another agent's file this round). CALC and ISHOWSPEED have no chooser.

## As built (0.83): step 4

The user: "assigngs and what depends on them we will move to next release." (0.82), then "merge suspend, apl scrolling, assigns, forth".

- **The table**: a page of XDOS's partition in the REU (`RX_AS`), so it lasts through programs, XDOS64 put again and a reset (the REU keeps it; [XDOS.md](XDOS.md#assigns)). 8 entries of 32 bytes (`AS_` in [ultapi.inc](../common/ultapi.inc)): a header ("AS" 1), then each the name (4, spaces after), the drive, the path's length and the path (26, as the drive takes it: `//MUSIC/`). Made anew, with the given ones alone, when XDOS's blocks are. No REU: no assigns (the user's "no REU: essentials only").
- **The given ones**: `PROG:` the program's drive (KEEP's `k_dev`), `SYS:` the system's (`k_shdev`, the shell's), both 8 when KEEP has no shell; entries like the others (cleared, set again as any). **Home** ([INSTALL.md](INSTALL.md#what-must-change)) is `SYS:` for now: its path comes with the installer's `RUN64.HOM`, which will fill `SYS:`'s entry; no `HOME:` of its own.
- **Names through `f_open`** (and so `f_dir`'s `$`): 1-4 letters and `:` at the start (after a `$` or `@`, kept), not on channel 15. `M:FILE` with M = `10//MUSIC/` opens `//MUSIC/:FILE` on drive 10; with no path, `FILE` (no `:`: VICE's drive refused `:FILE`). `FA` is the drive after it (the FCB is not changed). An assign not set: carry, `FE_AS` ($41). Other names go as they are.
- **`f_assign`** (function 39, API 15): A = `FAS_GET` / `FAS_PUT` (X/Y a page in plain RAM: the table read or written whole; the program edits it, so the core keeps no logic for it), `FAS_RES` (the name SETNAM and SETLFS set made the assign's at `AS_BUF`, ult_cbuf's place, as `f_open` does: for a program that opens with the KERNAL). Carry, A = 0: none (no REU, XDOS64S, an older xdos64).
- **The code is in the REU**: ASLIB, 252 bytes, a page of its own (`RX_ASC`), brought over the program cache's list page in the window (only `xc_save` writes that back) by two RXLIB entries (`as_fo0`, `as_ask0`, `as_pdma`: 53 bytes of RXLIB, 135 left). The library under the KERNAL: 13 bytes (the table's entry, `xa_res`/`xa_ask` before `xb_ask`, which now falls into `xr_call`; `xf_aop` before OPEN). So an `f_open` with an REU costs one RXLIB call more (about 10 ms; Bench's listing too). XDOS64S: none.
- **The stub** ([fstub.inc](../common/fstub.inc), `fs_as`, 58 bytes): a name with an assign answers `FE_AS`, others as now; left out with `FS_DIR` (directory readers open `$` names only: Bench, CHOOSE, KLANG, txed64 unchanged) or `FS_NOAS`. FORTRAN and COBOL take it at their next build (+64 bytes, +80 for COBOL128; their `.r64` files here are not rebuilt).
- **ASSIGN** (`cmds/assign.s`, 0.01, 791 bytes; in BIN; CLI.APP's `ASSIGN *:ASSIGN %`, CLI 0.24): `ASSIGN` lists (`M:    10 //MUSIC/`, drives right-aligned), `ASSIGN M: 10//MUSIC/` sets, `ASSIGN M:` clears ([CLI.md](CLI.md#commands)); HELP's `ASSIGN.MD`.
- **Who gains them**: FORTRAN's and COBOL's LOAD and SAVE (`LOAD "M:HELLO"`, `LOAD "SYS:DICE"`, `LOAD "PROG:CIRCLE"`; FORTRAN adds `.FOR` only below 13 characters, the assign counted). **Not txed64**: it opens with the KERNAL's OPEN (reading and writing through the API), so a typed `M:NOTES` goes to its drive as it is; it needs `FAS_RES` before its OPENs and the save's scratch, and room (14 bytes over with the stub's check). CLI's typed program names and its `$` (TALK/ACPTR) neither: next.
- **Tested** (VICE 3.10, PAL and NTSC; REU 16 MB and none; the host folder on 10; XDOS64, its DEV build, XDOS64O, XDOS64S, none): ASSIGN's list, set, clear and its errors; the table after a reset and XDOS64 run again; FORTRAN's `LOAD "M:HELLO"` from drive 10; Bench's drive 8 as before. VICE's host folder ignores `//MUSIC/` (the file came from its root): the path itself on a real drive is to test.

## In order

1. The serial bus with the switch, `f_open`/`f_read`/`f_write`/`f_close`, the stub; first users the languages (one shared file runtime, `languages/rt.asm`).
2. READ, txed64, MIDIPLAY's loader (0.81).
3. `f_dir`, `common/fdir.inc` (0.82): the chooser in txed64 first, then Bench, CHOOSE and KLANG; PIP, GETINFO, UPDATEDB later.
4. Assigns and ASSIGN in CLI (0.83).
5. The Ultimate's source, then the REU RAM disk.

Until then (0.78): xdos64 hooks the KERNAL's ICHKIN/ICKOUT and ICLRCH to run serial-bus files at 1 MHz for every program unchanged; the API later does it in its own calls.
