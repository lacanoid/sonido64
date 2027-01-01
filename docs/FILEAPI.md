# The file API (steps 1-4 built, 0.80-0.83)

The user (2026-12-18): "perhaps we could make some use of a more sophisticated api for file handling (which would fall back to kernal on small and simple xdos builds or without xdos). sort of like cp/m. this could also handle other stuff we considered, such as assigns and possibly other abstractions as well."

**Why.** At the U64's turbo, files read a byte at a time come in with single wrong bytes ([SYS.md](SYS.md#turbo-h-which-programs)). Every program that reads files had its own KERNAL loop, each needing the same 1 MHz fix. One API fixes it once, and is the place for assigns, the REU RAM disk and the Ultimate's own file access ([XDOS.md](XDOS.md#planned)).

## The shape

- **Calls by number** in xdos64's library, [ultapi.inc](../common/ultapi.inc), through the stub (`XFN`, `JMP XSTUB`); one library entry, `xf_call`, guarded as `dv_chg`, around [fstub.inc](../common/fstub.inc) assembled with `FS_LIB`. Y the function, A/X the FCB; carry clear, or carry and A = `FE_EOF` ($40), `FE_IO` ($80), `FE_AS` ($41), `FE_STOP` ($20) or the KERNAL's 1-9.
- **`FE_STOP`** (0.86, `f_read`): RUN/STOP was held. Looked at every 256 bytes, in reads of 256 bytes or more (not a line's or a directory's). It returns once the key is let go, and forgotten (`NDX`, `STKEY`), so it does not act as a key too; the program closes the file, says `STOPPED` and never takes it for the file's end. A program's stub has it with `FS_BRK` defined (47 bytes: txed64; the languages not yet). XDOS64O (no room) and programs that read by CHRIN (MIDIPLAY and READ without xdos64: no room for the stub) do not stop.
- **The program owns the file's state**: a 16-byte **control block** (FCB) in its own memory, the handle its address. The core keeps nothing per file.
- **Blocks, not bytes**: read and write take a buffer and a length. The 1 MHz switch (`$D031`, [turbo.inc](../common/turbo.inc)) is done inside, around the bus transfer only; the program keeps its speed.

| Call | Function | What |
| --- | --- | --- |
| `f_open` | 32 | SETNAM, SETLFS, OPEN from the FCB; the name through the assigns |
| `f_read`, `f_write` | 33, 34 | a block; bytes done in X/Y; `FE_EOF` at the end |
| `f_close` | 35 | |
| `f_dir` | 37 | the next line of a `$` listing (API 13) |
| `f_assign` | 39 | the assigns' table read or written whole, or a name made the assign's (API 15) |

(36 is the clipboard's, [CLIPBOARD.md](CLIPBOARD.md).)

**The FCB**: `FC_NLEN`, `FC_LFN`, `FC_SA`, `FC_DEV`, `FC_NAME` in the KERNAL's order (`FNLEN` .. `FNADR`: one copy into zero page sets SETNAM's and SETLFS's), `FC_LEN` (2), `FC_STOP` (13: a line), `FC_SRC` (0: the bus), `FC_BUF` (2). No mode byte: the type and mode are in the name, as the drive takes them.

## The stub and the switch

Without xdos64, or with XDOS64S (no file library), a program uses **fstub.inc** without `FS_LIB`: the same calls straight on the KERNAL, 225 bytes (the user wanted it "very tiny", 60-100 bytes; the block loops, the stop byte, the length and the switch kept it bigger). The C128 builds use the stub only. Both assemblers take it (ca65, `languages/asm6502.py`).

The switch, on the first call: when "XU" is at `XSIG` and an `f_close` of file 0 answers, one `JMP` points at the library, else at the stub. The languages do it in `fprobe` (`languages/rt.asm`); ca65 programs with [fcall.inc](../common/fcall.inc)'s `fc_find` (93-97 bytes), then `f_call` to the library or to `FC_NONE` (the stub, the program's own small `f_read`, or nothing). [fbuf.inc](../common/fbuf.inc) gives byte readers on blocks: `fb_get`, `fb_put` in CHRIN's and CHROUT's places, 256 bytes a call through a page of the program's (`FB_BUF`, not at $D000-$DFFF: the library runs with the I/O in); 181 bytes, 134 without `fb_put`.

Until the Ultimate's source: xdos64 still hooks the KERNAL's ICHKIN, ICKOUT and ICLRCH, so serial-bus files run at 1 MHz for every program unchanged (0.78).

## Its users

- **FORTRAN, COBOL** (C64 and C128): lines and LOAD/SAVE through `f_read`/`f_write`, LOAD and SAVE the free memory as one buffer (about 550 bytes of runtime, [LANGUAGES.md](LANGUAGES.md)). **APL keeps its own KERNAL calls** (`KFILES`): its C128 build has no room.
- **READ 0.11**: `f_read` straight into the text; no room for the stub, so without xdos64 its own `rd_kern`.
- **txed64 0.40**: loads and saves through `fb_get`/`fb_put`; the stub, switch and blocks (499 bytes) copied at the start to EDITOR after its variables.
- **MIDIPLAY 0.33**: the .MID, GM.IN64 and NAME.IN64 through `fb_get` with the library, CHRIN without.
- **`f_dir` users**: txed64 0.41, Bench 0.81, CHOOSE 0.29, KLANG 0.30 (below).
- Speed (VICE, true drive): the bus is the time; the library costs about 100 cycles a byte (FORTRAN's LOAD 15.7 s, was 18.1; COBOL's POLYSORT 2% slower; READ, txed64, MIDIPLAY 1-14% slower). What it changes is the turbo: only the calls run at 1 MHz, so on a U64 the work between them runs at speed.
- No buffer or name under the KERNAL or at $D000 (banking checked).

## As built (0.82): step 3

**`f_dir`**: as `f_read`, but ended by the line's 0 (the link, the blocks, the text: `FC_LEN` at most); 21 bytes in the library, 19 in the stub with `FS_DIR`. The bus at 1 MHz inside the call only, so a chooser drawing between lines runs at the program's speed. The parsing is the program's (there is little room under the KERNAL, [ROOM.md](ROOM.md#the-shared-areas)).

**[fdir.inc](../common/fdir.inc)** (fcall.inc with `FC_DIR`: its probe an `f_dir` of file 0, A = 3 "not open" when there, 0 from XDOS64S or an older xdos64): `fdr_open` (A the name's length, X/Y the name: `$`, `$:PAT`, `$=P`; `fdr_fcb+FC_DEV` the drive), `fdr_next`, `fdr_close`. 426 bytes, 70 of BSS. **The record** (`fdr_rec`, 29 bytes, the same for every drive):

| Field | What |
| --- | --- |
| `DE_NAME` 16 (`FDR_NMAX`), `DE_NLEN` | the name without quotes (the header's: its padding off) |
| `DE_TEXT` 5 | after the name: the type's letters (`PRG`, `NAT`), the header's ID and DOS type (`S6 3D`); no `*`, `<` |
| `DE_KIND` | `DEK_FILE` 0, `DEK_HEAD` 1 (the first line), `DEK_FREE` 2 (BLOCKS FREE, `DE_BLK` the blocks free; 65535: 16 MB or more) |
| `DE_FLAG` | `DEF_LOCK` (`<`), `DEF_SPLAT` (`*`), `DEF_SEP` (a separator, [fakedir.inc](../common/fakedir.inc)'s rule), `DEF_DIR` (DIR, CBM, a `$=P` row) |
| `DE_TYPE` | 0 DEL, SEQ, PRG, USR, REL, CBM, 6 DIR, 7 other, 8 a `$=P` row (`DET_PART`) |
| `DE_BLK` 2 | the blocks (a `$=P` row: the partition's number) |
| `DE_LOFF`, `DE_LLEN` | a separator's label in `DE_NAME` (length 0: no label, a fake folder's end) |

### Its users (0.82)

Options: `FDR_NMAX` the name's bytes (16; Bench 26, sd2iec's long names), `FDR_LMAX` a line's (40; Bench 79), `FDR_BSS` the line and record in BSS, `FDR_NOTYPE` without `DE_TYPE` and `DEF_DIR` (82 bytes less), chooser.inc's `CH_FFIND` (`fc_find` before each read).

- **txed64 0.41** (`CH_FDIR` in [chooser.inc](../common/chooser.inc)), **Bench 0.81** (all four builds: `read_dir`, `parse_line`, `mb_fake` from the record; +426 bytes each), **CHOOSE 0.29**, **KLANG 0.30**.
- **Not converted, no room** (the stub, the switch and fdir.inc are 661 bytes, the chooser's own 269 out): READ, CHECKLIST, KLING, MIDIPLAY. Nor PIP, GETINFO, UPDATEDB and PREFS SCAN (`appscan.inc`), CLI's DIR and imon's (TALK/ACPTR to the screen, kept), DUP.

## Names and assigns

`NAME:FILE` resolves through a table in the core, set by ASSIGN: `M:FILE` with M = `10://MUSIC/` opens `//MUSIC/:FILE` on drive 10. A name without `:` is the current drive, as before. How it is built: [As built (0.83): step 4](#as-built-083-step-4).

![M:BACH.MID: from a short name to the file, by two assigns](img/diagrams/assign_path.svg)

## As built (0.83): step 4

- **The table**: a page of XDOS's partition in the REU (`RX_AS`), so it lasts through programs, XDOS64 put again and a reset ([XDOS.md](XDOS.md#assigns)). Its entries: [below](#as-built-086-the-table). No REU: no assigns (the user's "no REU: essentials only").
- **The given ones**: `PROG:` the program's drive (KEEP's `k_dev`), `SYS:` the system's (`k_shdev`, the shell's), both 8 when KEEP has no shell. **Home** ([INSTALL.md](INSTALL.md#home-as-built-084)) is `SYS:`: xdos64 0.30 gives it home's path (`10://RUN64/`) when run64 is installed in a folder.
- **Names through `f_open`** (and so `f_dir`'s `$`): 1-4 letters and `:` at the start (after a `$` or `@`, kept), not on channel 15. With no path, `FILE` (no `:`: VICE's drive refused `:FILE`). `FA` is the drive after it (the FCB is not changed). An assign not set: carry, `FE_AS`.
- **`f_assign`**: A = `FAS_GET` / `FAS_PUT` (X/Y a page in plain RAM: the program edits the table, the core keeps no logic for it), `FAS_RES` (the name SETNAM and SETLFS set made the assign's at `AS_BUF`, for a program that opens with the KERNAL). Carry, A = 0: none (no REU, XDOS64S, an older xdos64).
- **The code is in the REU**: ASLIB, a page, brought into the window by RXLIB's `as_fo0` and `as_ask0`; 13 bytes in the library under the KERNAL. An `f_open` with an REU costs one RXLIB call more (about 10 ms).
- **The stub** (`fs_as`, 58 bytes): a name with an assign answers `FE_AS`; left out with `FS_DIR` (directory readers open `$` names only) or `FS_NOAS`.
- **ASSIGN** (`cmds/assign.s`, 0.03; in BIN; CLI.APP's `ASSIGN *:ASSIGN %`): `ASSIGN` lists, `ASSIGN M: 10://MUSIC/` sets, `ASSIGN M:` clears ([CLI.md](CLI.md#commands)).
- **Who gains them**: FORTRAN's and COBOL's LOAD and SAVE (`LOAD "M:HELLO"`, `LOAD "SYS:DICE"`; FORTRAN adds `.FOR` only below 13 characters, the assign counted). **Not yet**: txed64 (it opens with the KERNAL's OPEN; it needs `FAS_RES` and room), CLI's `$`. CLI's typed program names since 0.86.
- **To test on a real drive**: the path (VICE's host folder ignores `//MUSIC/`).

## As built (0.86): the table

The user's ideas (2026-12-27): entries of variable length, an assign that names another, several places for one name (VMS's search lists).

- **An entry** (`AS_` in `common/ultapi.inc`): a byte with its length (bits 0-5, so 63 at most) and two flags, the drive, then name and path as one text, `M://MUSIC/`: 12 bytes in all. A 0 ends the table. 176 bytes of the page are entries, about 12 usual ones; 63 bytes at its end are code, for which ASLIB's page had no room.
- **Bit 7, `AS_F_AS`**: the path starts with another assign: `R: 10://RUN64/MAIN.D81/`, `M: R:MUSIC/` gives `10://RUN64/MAIN.D81/MUSIC/`. A new disk image is one ASSIGN. Four names in a row at most; more, a circle or a missing one is `FE_AS`. The name is made from its end backwards in `AS_BUF`'s page, 119 characters at most; `FNADR` points at its start.
- **Bit 6, `AS_F_MORE`**: one more place for the name before it, without the name. `f_assign`'s `FAS_NTH` gives the place X (0 the first), carry when there are no more. `ASSIGN C: 9: /A` adds one.
- **A folder after the name goes before the `:`** (`as_fin`): `APP:GAMES/BALLS` is `//RUN64/APPS/GAMES/:BALLS`, as the drives take it (the first builds of 0.86 gave `//RUN64/APPS/:GAMES/BALLS`: not found, unless the program moved it itself, as CLI, Bench and PIP do). Not for an assign without a path: on a disk without folders a name may have a `/`. RXLIB is full now, to the byte.
- **Who looks in all places**: CLI and Bench for programs in `C:`, `ACC:` and `APP:` (`common/progfind.inc`). `f_open`, and a name typed with its assign (`C:PIP`), take the first; to try the others `f_open` would have to read the error channel after each open.
- **A name that is no assign is a folder in home** (`as_dir`; three letters for the standard ones, ASLIB3, [PLACES.md](PLACES.md)): `MUS:SONG.MID` is `SYS:MUSIC/SONG.MID` when run64 is installed in a folder ([INSTALL.md](INSTALL.md#the-folders)); no such folder: the drive's error. Without home `APP:` is `SYS:`, the disk the system started from; the others `FE_AS` as before.
- **The file `ASSIGNS`** (`as_file` in xdos64, `tools/assigns.py`, `common/asgedit.inc`; [PLACES.md](PLACES.md#assigns-set-at-start)): a PRG, its load address, then the entries as in the table without `PROG:` and `SYS:`, a 0. Loaded at XDOS64's start when the table has no other entries.
- **`FAS_GET` and `FAS_PUT` have new numbers** (3 and 4): a program that knows the old table is told there are none. An old table in the REU is made anew, so assigns are set once more after the update.

## Next

**Decided: fast access in the core** (the user, 2027-01-01: "we'll need to implement fast i/o (u64 stuff used in installer) in the core"). So `f_open`, `f_read`, `f_write` go to the Ultimate's storage themselves when the drive is its own, for every program, and over the bus otherwise; `cmds/instult.inc` has the parts (the file's place, 512 bytes a command, all at 1 MHz, reading back). To settle first: where the code goes (RXLIB is full; a library of its own in the REU, as SULIB), and `LOAD`, which most programs and Bench use and which is not in this API.

The Ultimate's own file access (`common/uci.inc`: its SD card and USB, 512 bytes a transfer; or `LOAD_REU`, a file straight into the REU), if ULTSPEED's figures are worth its memory; then the REU RAM disk ([XDOS.md](XDOS.md#planned)), then the cartridge as a drive ([CARTRIDGE.md](CARTRIDGE.md)).

**First user: INSTALLER** (the user, 2026-12-26: "a very good candidate for fast ultimate disk access"). It copies some 2900 blocks, most of its time is the serial bus. To the Ultimate's drive it writes by the DOS target now ([INSTALL.md](INSTALL.md#fast-writing-on-the-ultimate)); the .d81 is read so too ([INSTALL.md](INSTALL.md#fast-reading-on-the-ultimate)).

**ULTSPEED** (ISHOWSPEED's key U has its tests since 0.20, [ISHOWSPEED.md](ISHOWSPEED.md#the-tests); `cmds/ultspeed.s`, 0.01; on the diagnostics disk when built with `OLD_TOOLS=1`, [BUILD.md](BUILD.md)): the same 16 KB on the Ultimate's software IEC drive through the KERNAL (SAVE, LOAD, CHRIN) and through the DOS target (written, opened, read; read four times at the turbo; `LOAD_REU`, then DMA), each in milliseconds and bytes a second, each byte checked (`OK`, `BAD`). `PATH` says where the drive's file is, as `GET_FATNAME` gives it: both should be on the same card to compare. The report is sent as `/SD/RUN64/RESULTS/ULTSPEED-REL-nnn.TXT`; its own files are deleted, the REU's bytes put back.

Its first report (2026-12-26, the user's U64, 16 KB, drive 10, bytes a second): the drive SAVE 2990, LOAD 8911, CHRIN 1642; the DOS target at 1 MHz WRITE 36768, READ 36950 (OPEN 14.5 ms), all OK. **Read at the turbo: BAD bytes; `LOAD_REU`: BAD bytes** (why is not known yet), so read at 1 MHz, as INSTALLER does. The file it wrote was right, byte for byte.
