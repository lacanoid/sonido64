# xdos64, the core

xdos64 (`xdos/xdos64.s`, V0.29) puts the system's **core** in memory: the small part that stays while programs come and go. It is a normal program: run once (from Minibench, imon, or `LOAD"XDOS64",8` and `RUN`), it puts the core in place and ends. Running it again says `THERE` and puts it again.

Without it everything still works; with it:

- **Programs come back** to the shell even when they overwrite the tape buffer, where the shells' launcher is (a fast loader, a program keeping data there). The test program TBUF shows it: without xdos64 the machine stays in BASIC, with it the shell comes back.
- **The Ultimate library is there for every program**, so they need not carry it: Minibench's BENCH and MB64 use it for drive U and mounting images (UBENCH has its own copy; without either: `U NEEDS XDOS64 LOADED (OR UBENCH)`).

The core is our version of what the DOS wedge was: a few pages that BASIC programs do not touch. It and the DOS wedge cannot both be loaded (with JiffyDOS the wedge is not needed).

## Memory

The named areas ([MEMORY.md](MEMORY.md#named-areas)) xdos64 uses:

| Area | Where | What xdos64 puts there |
| --- | --- | --- |
| CORE | $CC00-$CEFF | the built-in driver's header ([Device drivers](#device-drivers)), the exchange area for the Ultimate library, and its stub |
| NUCLEUS | $CF00-$CFFF | the nucleus: a signature, jumps, the launcher |
| UNDERKERNAL | $E000-$EBC9 | the Ultimate library and the sound driver, in the RAM under the KERNAL ROM (both to become optional in a build); $F100-$FEFF only lent for an REU call ($F500 before 0.27), put back after it (so SCREEN's parked pages, $F200-$FCFF, and SCREEN MOUSE can share it: [CONSOLE.md](CONSOLE.md#the-guard)) |

![What xdos64 puts in CORE, NUCLEUS and UNDERKERNAL](img/diagrams/xdos_memory.svg)


Programs see none of it: BASIC ends at $9FFF, and the RAM under the KERNAL is only reached with the ROM switched out. A program that writes $C000-$CFFF anyway (many games do) destroys the core; the shells find out by the signatures and go on without it.

## The nucleus ($CF00)

The smallest resident part, one page. For now it holds a copy of the shells' launcher ([SHELL.md](SHELL.md), The launcher):

| Address | What |
| --- | --- |
| $CF00 | `XD`, the signature |
| $CF02 | the launcher's version (`LAUNCH_VERSION`) |
| $CF03 | `JMP`: run a program (the launcher's run code) |
| $CF06 | `JMP`: the hook for READY and errors (IERROR) |
| $CF09-$CFD6 | the launcher, the same code as in the tape buffer, and (here only) the shell brought back from the REU |
| $CFDB-$CFDE | xdos64's version, 4 characters as it shows it ("0.12"; before 0.12 two BCD bytes at $CFDD), for INFO and other programs |
| $CFDF-$CFF9 | the capability bytes: `CAP_REU`, `CAP_KNOWN`, `CAP_MACH`, `CAP_ULT`, one per drive ([SYS.md](SYS.md), Capabilities; `common/caps.inc`) |
| $CFFA | `CAP_TYPE`, what the machine is: bits (`CT_C65`, `CT_U64`, `CT_SX64`, `CT_ULTC`, `CT_TC64`, `CT_FAST`; 0 a plain C64; since 0.13, with `CK_TYPE`; [SYS.md](SYS.md#capabilities), `common/machine.inc`) |

A shell that finds `XD` and its own launcher's version uses the nucleus: READY is hooked to $CF06 and programs are run through $CF03.

## The Ultimate library

The library's 31 functions (the list in `common/ultapi.inc`, API 9): for an Ultimate's command interface (`common/ult.inc`) detect, cmd, next, stop, drive, mount, cd, up, nameat, fatmnt, opendir; the sound driver's sfx_init, sfx_play, sfx_stop, sfx_frame ([below](#the-sound-driver)); the REU's rx_mount, rx_put, rx_get, rx_shell, rx_part ([below](#the-reu)), the program cache's xc_get, xc_put, xc_stamp (API 5, [below](#programs-loaded-from-the-reu)); since API 6 (xdos64 0.16) the effects' fx_get ([below](#effects)), dec16 and hex16 ([below](#numbers-as-text)) and sfx_busy; since API 7 (0.17) dv_find and dv_chg ([below](#device-drivers)); since API 8 (0.18) sw_run ([below](#swapping-a-program-out-to-the-reu)); since API 9 (0.19) fx_quit ([below](#effects)).

| Address | What |
| --- | --- |
| $CC00 | the built-in driver's header (3 bytes), `DRV_MAP`, `DRV_BUSY` ([below](#device-drivers)); from $CC06 the exchange area: `uci_kind`, the answer's length and parts, `ult_nlen`, `ult_drv`, `ult_step`, `XFN` (the function to call); $CC15 the status text, $CC33 the answer, $CCB3 a name (`ult_name`), $CD33 the command buffer, $CDB7 the effects' parameters, $CDC1 the REU's; $CDDA `xl_load`, the nucleus's LOAD through the program cache (33 bytes, [below](#programs-loaded-from-the-reu)) |
| $CDFE | `XU`, the signature; at $CE00 the **stub** |
| $E000 | `XU`, the API's version (13), a table of 38 words, then the code: the Ultimate functions (about 730 bytes), the sound driver and its table (809 bytes, the table 216): about 2.1 KB in all (2,381 bytes in 0.18, 2,221 in 0.17, 1,771 in 0.16; the REU's functions are kept in the REU since xdos64 0.07: [below](#the-reus-code)); NMI and IRQ under the KERNAL point at an RTI |

A program calls a function with `ucall "name"`. With the library built in (UBENCH) that is a `jsr`; otherwise it sets `XFN` and calls the stub at $CE00, which switches the KERNAL out (interrupts off, $01 = $35), calls the function, and puts back A, X, Y, $01 and $FB-$FC; carry and A are the answer. The program checks `XU` at $CDFE first; the stub checks `XU` and the version at $E000 on every call and answers carry set, A = 0 when the library is gone.

![A call through the stub: a sequence diagram](img/diagrams/xdos_call.svg)


## The turbo

On a U64 whose turbo registers switch (`tb_find`, `common/turbo.inc`), xdos64 0.23 runs **every serial-bus file call at 1 MHz** (at 48 MHz a file read a byte at a time gets single wrong bytes: [SYS.md](SYS.md#turbo-h-which-programs)). At its start it points the KERNAL's IOPEN, ICLOSE, ICHKIN, ICKOUT, ICLRCH, ICLALL, ILOAD and ISAVE at 8 entries of 5 bytes in the stub's page (`tg_e`, one page: `jmp ($xxFF)`), each chaining to the vector it found (SCREEN's and the others' hooks too; a vector already in RAM below $E000 is chained, not replaced). `tg` keeps the speed it finds in `$D031` (so UILAB, `sid_model` and the languages' `io_slow` still switch it themselves), writes 0, calls the old vector, and puts the speed back once no file is the input or output (`DFLTN`, `DFLTO` 0-3): CHRIN, CHROUT and GETIN between CHKIN and CLRCHN stay slow. Elsewhere (no U64, the registers off) nothing is hooked. The launcher puts the vectors back after its RESTOR (`tb_in`, in the library), so they last through program runs; xdos64 started again takes ours out first (`tg_out`).

**The program's speed** (`tb_go`, after the launcher's LOAD and after a swap's `sw_run`): Bench and the program are loaded at 1 MHz, then `$D031` is set by the policy in `KEEP_PREFS` bits 0-1, the user's: "when disabled no turbo either in bench nor for programs. when auto then turbo in bench and in programs marked as turbo safe. when enabled turbo in all programs." OFF 0, ON 15, AUTO 15 for Bench (`KEEP_MARK` `P`) and for a program whose letters (`PI` after BASIC's end) have `H`, else 0. A shell's own TALK and LISTEN (imon's and CLI's DIR and drive check) do not go through the vectors: since imon 0.16 and CLI 0.23 they slow themselves (`bus_slow`, `$D031` kept, 0 written where it does not read `$FF`, put back after).

About 330 bytes: the entries and `tg` in the stub's page (19 bytes left there), `tb_in`, `tb_go` and `xr_call` in the library (it ends at $ED12, $EF1C in DEV builds; below $F200, asserted). The library growing past the MAIN area moved `XD_HIGH` to $3200 ($3600 with `DEV=1`); the files (0.25) to $3300 ($3700). Tested in VICE with `tools/vicetest.py`'s `faketurbo` ([SYS.md](SYS.md#turbo-h-which-programs)).

## The sound driver

Since xdos64 0.03 the core also carries KLING's sound driver (`src/sound.s`) and a built-in table, the 20 rows of `UI.SN64` (18 until 0.14: KEYUP and QUESTION added) (`data/tables/ui.s`), named by what they mean ([GUI.md, Abstract sounds](GUI.md#abstract-sounds)). Both sit under the KERNAL with the library, 809 bytes (API 2 brought them; it is 4 now).

Since xdos64 0.10 the driver is built small (`SND_SMALL`), 212 bytes less, as the interface's sounds need no more: no NTSC pitch scaling (there a note is 4 % sharp; the lengths stay right, as before), one table (no ideas table), chains on the same voice only, no record of each voice's effect number. A table's rows play as in KLING otherwise. KLING keeps the whole driver as it was (its build is the same byte for byte).

| Function | Does |
| --- | --- |
| `sfx_init` | silence; X = 0: the built-in table, else A/X the address of a table of 12-byte rows (anywhere in RAM, under the ROMs too) |
| `sfx_play` | A = the effect: on its voice, or on a free one (voice $FF) |
| `sfx_stop` | A = the voice: it fades out |
| `sfx_frame` | once a video frame, from the program's raster IRQ; on NTSC every sixth call is left out, so lengths stay 50 Hz |
| `sfx_busy` | A = 0 when every voice is silent, its release done too (the driver's 12 idle frames); else a sound is playing (0.16). Before disk I/O, which stops the IRQ and so the sound, a program waits for it: Minibench does, and the effects' part |

The built-in effects have names in `common/ultapi.inc`, by what they mean: `SFX_CLICK`, `SFX_TICK`, `SFX_SELECT`, `SFX_OK`, `SFX_BACK`, `SFX_ERROR`, `SFX_OPEN`, `SFX_CLOSE`, `SFX_KEY`, `SFX_ALERT`, `SFX_ACTIVATE`, `SFX_DENIED`, `SFX_ON`, `SFX_OFF`, `SFX_DONE` ([GUI.md, Abstract sounds](GUI.md#abstract-sounds)).

A program calls them with `xcall "sfx_play"` (always through the stub, also in a program with the library built in, as UBENCH). It checks `XU` at $CDFE, then calls `sfx_init`: carry set means an older xdos64 without sound, and the program stays quiet. An IRQ that calls the stub keeps `XFN` (pushes it first and puts it back), since the main program may be just setting it; the stub reads its answer before it turns the interrupts on again, for the same reason.

```mermaid
sequenceDiagram
    participant M as Minibench
    participant I as its raster IRQ
    participant S as the stub #36;CE00
    participant D as the driver #36;E000
    M->>S: sfx_init (X = 0)
    S->>D: the UI table, silence
    M->>S: sfx_play SFX_TICK
    S->>D: the effect on a free voice
    loop 50 a second
        I->>S: sfx_frame (XFN kept)
        S->>D: one step: pitch, slide, gate
    end
    M->>S: sfx_init (before a program runs)
```

## The REU

With an REU (RAM Expansion Unit), xdos64 keeps things in it, so they come back in a moment instead of being loaded from disk. The first use is the shell: Minibench keeps a copy of itself in the REU when it starts, and when a program ends the launcher in the nucleus brings Minibench back from there (about 9 KB in a few milliseconds, against half a minute from a 1541). Without an REU, or if the copy is not there, the launcher loads from disk as before.

### Partitions

The REU is shared: it is divided into **partitions**, each a name and a range of pages. xdos64 uses the one named `XDOS`; the others are for other programs (a RAM disk, a game), which find theirs by name. Ranges are written as **Supermon writes addresses**: in hex, without `$`, start and end both included:

```text
XDOS 060000 07FFFF,RAMDISK 000000 03FFFF
```

- A name (up to 12 characters), then the first address and the last; partitions separated by commas.
- **Six digits** a full REU address (bank, page, byte), **four** a bank and a page, **two** a bank: `XDOS 06 07` is `060000-07FFFF`. A first address ends in `00`, a last in `FF` (whole pages).
- **No last address**: to the REU's end. `XDOS 07` on a 512 KB REU is the top bank.
- At most 4 partitions; they must fit in the REU and must not overlap, else xdos64 says `REU: BAD RANGE` and keeps the table it had.
- A range that reaches the REU's end gives up its last page to the EBR (below): xdos64 shows it as ending in `FEFF`.

**Where the table comes from**, first that applies:

1. **XDOS64's command line**: `XDOS64 REU:XDOS 06 07,RAMDISK 00 03` (from imon, or a COMMANDS line). It replaces the table; if XDOS's own range changed, its blocks start empty.
2. **The table in the EBR**, when there is one: it survives xdos64 being put again and a reset, so a table set once stays.
3. **The build's default**: `make XDOS_REU="XDOS 07 07,RAMDISK 00 03"` (`tools/setdef.py` writes it into `build/xdosreu.inc`, so xdos64 is rebuilt when it changes).
4. **Otherwise**: `XDOS` is the REU's top two banks (xdos64 0.24; the top bank alone with 128 KB): room for a swap frame (READ's EDIT) above the cache, FX and Bench's copy. An EBR whose table is 0.23's default (`XDOS` the top bank, nothing else) gets the new one, its blocks empty once.

xdos64 shows the table at its start, as it would be typed: `REU: 512 KB, THE EBR KEPT:` (or `A NEW EBR:`), then one line a partition, `XDOS 060000 07FEFF`. INFO shows the same lines under its REU line.

### The EBR

**The expansion boot record** is the REU's **last page**, always (as a disk's boot record is its first sector): a fixed place, so it is found after a reset, whatever the partitions are.

| Offset | What |
| --- | --- |
| 0 | `XEBR`, the version (3; 2 before xdos64 0.07: an EBR of version 2 is made new) |
| 5 | the next free page in XDOS's partition (2 bytes: page, bank) |
| 7 | the pages before the blocks (`RX_RES`, 56 since xdos64 0.29 (the assigns' table and ASLIB), 54 since 0.28 (SULIB's 9 pages), 45 since 0.27, 21 since 0.21, 17 since 0.18, 13 since 0.15): another value, and the blocks start empty (the version stays 3) |
| 8 | the swap's frames: how many, the lowest's first page (2 bytes: page, bank) ([below](#swapping-a-program-out-to-the-reu); 0.18) |
| 16 | 4 partitions of 16 bytes: a name (12 bytes, a 0 after it if shorter; 0: none), its first page and its last (2 bytes each: page, bank, as the REU's address registers take them) |
| 80 | 7 blocks of 24 bytes: a name (16 bytes) and its length, where it goes in the C64's memory (start, end), its first page in the REU (page, bank), how many pages |

Everything moves in **whole pages**: one DMA a block, the length register's high byte the number of pages, which keeps the code short. A block stays in one bank and off the bank's last page, so it never touches the EBR. A block kept again under the same name goes in its old place if it fits, else in new pages (the old ones are not reused yet). INFO's REU test writes back the bytes it writes, so it does not spoil what is kept.

**A transfer in 4 bytes** (for the services apps will get, 2026-12-11): with whole pages every low byte is 0, so a transfer is the C64's page, the REU's page and bank, and the number of pages (0: 256, a whole bank): `C64PAGE REUPAGE REUBANK NPAGES`, the direction by the call (stash or fetch). The REU's address registers take the page and bank as they are, the length's high byte the number of pages: a few stores and the command, no arithmetic. Pages are plentiful (a 512 KB REU has 2048), so rounding up to a page costs nothing worth counting. An app's block (the MIDI editor's song, MIDIPLAY's long files: [NEEDS.md](NEEDS.md#not-yet-met-but-kling-will-need)) is then a first page and bank and a count, and a piece of it one of these 4-byte transfers.

**Small pieces by name: a string store** (proposed 2026-12-11, the user). Many things are smaller than a page: a message, a help line, a file's name, a resource line, a MIDI track's name, an undo step. For them the same control bytes with a flag bit (e.g. bit 7 of the count: `NPAGES` becomes a length in bytes, 1-127, or a separate command byte with the flag) and a **handle** instead of an REU address: the program stores a string of up to 255 bytes and gets back a handle (a number); later it fetches it by its handle into a fixed place. The core keeps where each one is: an index in the REU (a handle's entry: the page and bank and the byte in the page, and the length, 4 bytes, so the index of 256 handles is 4 pages), and packs the strings one after another in their own pages; fetching is two DMAs, the entry and then the string, with no arithmetic beyond reading the entry. **Where it comes to**: not BUF (BASIC's input buffer, 89 bytes at $0200: too short, and BASIC's), but a page the program names (its own buffer, the first byte of the 4 the C64's page), or by default a page of the core's own. So strings are addressed logically (string 17, not $06:3A40), and a set of them (a program's messages, a help text, the lines of a resource file such as `-APPS` or `.APP` settings) can live in the REU and come in one at a time. Open: handles of 1 byte (256 a set) or 2; sets (a handle range a program owns, freed together when it quits); whether a string can be changed in place (same length or shorter) or is stored anew; with no REU, the same calls kept in the C64's memory, few and small, so a program works either way.

| Function | Does |
| --- | --- |
| `rx_mount` | at xdos64's start: the EBR read, or a new one made; the table at `rx_tab` ($CC33), A = 1 to use it (the command line), 0 only for a new EBR (the default); back: the table in use, A = 1 blocks kept, 0 new, $80 no `XDOS` partition |
| `rx_part` | the partition `rx_name`: `rx_start` its first page, `rx_end` its last (page, bank) |
| `rx_put` | keep `rx_start`-`rx_end` as `rx_name` (`rx_nlen`): the parameters at $CDC1 in the exchange area |
| `rx_get` | bring `rx_name` back to where it was; X/Y and `rx_end` its end; carry set: not there |
| `rx_shell` | the same for the shell named in KEEP: what the launcher calls |
| `xc_get`, `xc_put`, `xc_stamp` | the program cache ([below](#programs-loaded-from-the-reu)) |

### The REU's code

The REU's functions (RXLIB, 1,994 bytes (0.24) with the program cache and its checks, fx_get, the disk check, the swap and the pinned programs, in 8 pages; 1,772 in 7 in 0.20) are **kept in the REU itself**: they are of use only with one. xdos64 puts them, when it starts, in the first pages of XDOS's partition: 9 pages (8 of code, then the program cache's list), then 10 where a call keeps the C64's memory it borrows, then the [crash record](#the-crash-record)'s 2 (21 in all, in one bank; XDOS's blocks start after them; 17 in 0.18-0.20). The C64 keeps nothing of them but their dispatch, `xr_call` (in the library since 0.23, about 100 bytes; in the stub before, and still in UBENCH's embedded build), and 3 bytes in the exchange area (`rxc_pg`, `rxc_ok`, at $CDD6). Pages may be wasted for this, never leaked (the user: "it is ok to waste (but not leak!) some small amounts of REU space if that helps with whole page alignment and fitting various library functions onto pages.").

A call (`xcall "rx_put"` and the others, through the stub at $CE00) borrows a **window under the KERNAL, $F100-$FEFF** ($F500 in 0.21-0.26, $F600 in 0.18-0.20, $F800 in 0.15-0.17), with the KERNAL switched out and the interrupts off:

1. the window's 14 pages are kept in the REU;
2. the code's 13 pages come to $F100;
3. the function runs; the EBR is read into the window's last page ($FE00) and written back after a change;
4. the window's pages are put back, as they were.

Interrupts stay off through a call but in the disk check's KERNAL calls (`dv_chg`, from `xc_disk`: ACPTR ends with CLI), where CINV and, since 0.22, NMINV are the KERNAL's own meanwhile: SCREEN MOUSE's trampoline (page 2) would jump to its code under the KERNAL ($FB00-$FED8), which is the window then. So the RAM under the KERNAL holds nothing of the REU's between calls: a program may use it (a bitmap at $E000-$FF3F) and finds it unchanged after a call, though what a call borrows shows for its few milliseconds if it is on the screen. A block kept or brought back must not be in the window. `rx_mount` is not part of the code kept: it runs once, at xdos64's start, from where xdos64 was loaded (it is what puts the code in the REU), so it is not called through the stub (its number answers carry set). A call costs three DMAs: 41 pages, 10,496 bytes moved, about 10.5 ms (29 in 0.21-0.26, 26 in 0.18-0.20).

What made it smaller (xdos64 0.08, from 896 bytes in 4 pages): `rx_mount` and what only it uses (264 bytes) left out of the code kept; `rx_put` copies its parameters into a block's entry in one loop, since they lie in the entry's order (`rx_name`, `rx_nlen`, `rx_start`, `rx_end`; an `.assert` keeps them so).

![What the REU holds](img/diagrams/xdos_reu.svg)

### Who uses the REU

Audited 2026-12-12 (every program in `cmds/`, `mb/`, `txed/`, `src/`, `xdos/`, `imon/`, `common/` that sets the REU's registers or calls `rx_put`), to tell whether the free space the EBR gives can be trusted. Addresses as bank:page.

| Program | Writes | Where in the REU | In the EBR? | Collides with |
| --- | --- | --- | --- | --- |
| xdos64, and CLI's built-in core (`xdosemb.bin`) | the EBR; the REU's code (3 pages) and the window kept during a call (4 pages); the blocks | the REU's last page; XDOS's first 7 pages; then from the next free page (offset 5) | yes: the partitions, the next free page, the blocks | nothing |
| Minibench (itself, MB64.CFG's block), CLI, CHECKLIST | their copy and settings, through `rx_put` | XDOS's partition, after the code | yes: blocks | nothing |
| xdos64's program cache (0.15) | the programs the launcher loads | the block `CACHE`, 80 pages; its list in the code's last page | yes: a block | nothing |
| MIDIPLAY 0.21 (its cache) | two slots of 86 pages (a head, the file converted) | the partition named `MIDIPLAY`, when there is one; else **00:00-00:AB** (43 KB), when the REU has 128 KB or more and no partition starts in bank 0 | **no**, unless a `MIDIPLAY` partition is made | any other program using bank 0 without a partition (another system's RAM disk); not with xdos64's: a partition in bank 0 turns the cache off |
| xdos64's effects (0.16) | the part FX, 6 pages, at its start | the block `FX` | yes: a block | nothing |
| xdos64's swap (0.18) | a waiting program's frame, while another runs | XDOS's partition, from its last page down | yes: their number and the lowest (offset 8), not as blocks | nothing: the blocks end below the lowest frame, 16 pages kept free for UILAB's slides |
| UILAB 0.17 (`common/fx.inc`, the slides by DMA) | 16 pages, only while a slide runs | with an EBR (version 3): XDOS's next free page and the 15 after it; without one: 00:00-00:0F | no (for a moment, in pages no one holds) | without an EBR, MIDIPLAY's cache's first slot (MIDIPLAY caches only with an EBR, so only when the EBR is gone and the cache still there); its head's mark then fails and the file is read from disk |
| xdos64's suspend (0.28) | a frame's 64 KB, its header and colour RAM | the partition `SUSPEND` (default banks 2 to below XDOS's; 256 KB: 0-1) | yes: a partition | nothing: on 256 KB it starts in bank 0, so MIDIPLAY's cache is off and the DEV dump has no free bank; 512 KB and up keep banks 0-1 for both |
| ISHOWSPEED 0.13 (the REU's speed test) | bank 0, 64 KB | 00:00-00:FF, fetched and stashed back as it was | no (put back) | nothing |
| the REU's detection (`common/detect.inc`: INFO, SYSINFO, xdos64, every app with `APP_DETECT`) | one byte a bank | offset 0 of banks 0, 1, 3, 7 ... 255, kept and put back | no (put back) | nothing |
| INFO, SYSINFO, the launcher (`rx_shell`), the other `rx_get` callers | nothing: they read | the EBR, the blocks | | |
| txed64, KLING, KLANG, READ and the rest | nothing | | | |

So the only lasting area outside the EBR is MIDIPLAY's cache. **The free space** (SYSINFO 0.02, `common/reufree.inc`, for Bench's toolbar later): every page of the REU, less the EBR's, less each partition's, plus what is left of XDOS's partition after its next free page, less the known fixed areas no EBR records:

| Fixed area | Where | Counted when |
| --- | --- | --- |
| MIDIPLAY's cache | 00:00-00:AB, 172 pages (43 KB) | an EBR, the REU of 128 KB or more, no `MIDIPLAY` partition, no partition starting in bank 0 |

In whole pages, KB = pages / 4 rounded down. A 512 KB REU with the default partition (XDOS, the top two banks, 511 pages), the program cache and CLI kept: 2047 - 511 + 394 - 172 = 1758 pages, `FREE 439K  XDOS 29K USED`. Without an EBR nothing is recorded: `FREE ?  NO EBR: NOT RECORDED`. To have MIDIPLAY's cache recorded, make it a partition: `XDOS64 REU:XDOS 07,MIDIPLAY 00 00` (a bank; it then lives there and is counted with the partitions).

### Programs loaded from the REU

**The program cache** (xdos64 0.15; the user, 2026-12-13: "loading programs from reu instead of disk. this would perhaps help with things like file info, prefs, file chooser"). The nucleus's launcher loads a program through `xl_load` (in the core, $CDDA): `xc_get` looks for it in the cache and, kept there, DMAs it to $0801 and returns what LOAD would (X/Y and EAL its end, carry clear); else the KERNAL's LOAD from the disk, then `xc_put` keeps it. The second start of PREFS, CHOOSE, INFO, UPDATEDB or an app is a DMA instead of a load. The launcher in the tape buffer (no xdos64) and xdos64 without an REU load as before; the nucleus is no bigger (its `l_hook` gave the 5 bytes `l_load` needed), the tape buffer's launcher 5 bytes smaller.

- **Which**: programs run by name (not the shell coming back: it keeps itself, `rx_shell`), from the shell's drive (`k_shdev`), names of 1-16 characters without `*` or `?`, not `$`. Keyed by the drive and the name as given (`//:PREFS.R64` and `PREFS.R64` are two). Not documents, nor what programs load themselves. CLI's built-in core has no cache.
- **Where**: the block `CACHE` in XDOS's partition, 80 pages (20 KB: a program up to 79 pages from $0800), its pages a ring; the list (7 entries: name, drive, end, first page, pages) is RXLIB's last page, so it comes in with the code. When full, the oldest goes.
- **Not stale**: a fresh xdos64 starts it empty (running `XDOS64` clears it; RUN64 with the core does at every boot). Minibench gives every directory it reads a stamp (`xc_stamp`: every byte of the listing); each program is kept with its drive's stamp then and found only while the drive's stamp is that one again (another disk, a file saved or scratched, another directory: not found). Before 0.24 another stamp dropped the drive's programs, so a folder gone into and left (a new stamp twice) lost them all: loaded from the disk again (VICE, a host-folder drive with a subfolder: PREFS 9468 bus bytes after the visit, now 55, its letters). A SAVE has no hook (it would mean hooking the KERNAL's vectors, which RUN/STOP + RESTORE puts back): it is seen at Bench's next listing. Since 0.17 `xc_get` also asks the drive's driver whether its disk changed (`dv_chg`, [Device drivers](#device-drivers): on a 1541 or 1571 one `M-R`), so a disk swapped under imon or CLI is seen at the next load; on other drives the stamps alone, as before. A file replaced by one of the same name and blocks is not told apart.
- **Checked** (0.21; the user, 2026-12-18: "there are sometimes crashes (freezes) on the blue loading screen when starting programs from bench"): `xc_put` keeps a 16-bit sum of the program's bytes ($0801 to its end) in its entry (bytes 22-23); `xc_get` takes an entry only when its pages lie inside the block, and after the DMA sums the bytes again: another sum drops the entry and the launcher loads from the disk (and keeps it again). The sum costs about 13 cycles a byte (0.15 s for DEEPNOTE's 11 KB: a start from the cache stays far quicker than a disk's). `rx_get` (the shell, pinned programs) refuses a block whose place is in the zero page or the stack, or reaches the core ($CC00): an EBR another program spoilt cannot write over the system.
- **The swap** ([below](#swapping-a-program-out-to-the-reu)) shares XDOS's partition and RXLIB: a waiting program comes back to its return address instead of starting fresh.
- **Pinned programs** (xdos64 0.20; the user, 2026-12-14: "make choose stay in reu once loaded"): the cache's ring drops programs and its stamps hide them (another directory listed by Bench hides a drive's others until it is back), so a program that should stay keeps itself as an EBR block named `^` and the name it was run as (CHOOSE: `^//:CHOOSE`, $0801 to its end, `rx_put`, every time it runs with `/X`: in its place again). `xc_get` looks for that block when the cache has not the file (the same conditions: from the shell's drive) and brings it with `rx_get`: no disk. A fresh xdos64 makes such blocks stale (their start 0: `xc_mount`), so a new disk's CHOOSE is loaded once, then kept again in the same pages. 50 bytes in RXLIB (20 left), 21 in `xc_mount`.

### Swapping a program out to the REU

**A program waits in the REU while another runs** (xdos64 0.18, API 8; the user, 2026-12-13: "a way to swap a nice behaving program (one marked as such) out to REU, while we run another program, then bring the first program back when we are done. bench already does this."). Bench keeps a copy of itself (`rx_put`) and starts again from it, its place in KEEP and `MB64.STATE`; `sw_run` keeps the program as it is, inside the call, and returns to it.

```
        ; BUF: TXED64.R64 "NOTES.TXT",S and a 0 (a shell's line)
        lda #8                  ; the drive
        ldy #$4E                ; the end page kept (0: MEMSIZ's)
        xcall "sw_run"
        bcs plain               ; not done: SWE_REU, SWE_W, SWE_ROOM, SWE_LINE
        ...                     ; back: A = how the other ended (k_err)
```

- **Who**: a program with `W` in its `+` letters (the library reads the `PI` after its BASIC lines at TXTTAB), xdos64 0.18 and an REU; else carry set and the program goes on its own way (READ runs txed64 as before). Before the call it gives the machine back as on quitting (`sys_back`), as for any program it runs; after it, it sets its own again and draws its screen.
- **How**: the library checks the letters and the line and sets KEEP as a shell does (`k_len`, `COUNT`, `k_dev`, `k_err`); RXLIB writes the frame, hooks READY to the nucleus and puts `l_run` where the stub returns. When the other ends (READY, an error, RUN/STOP + RESTORE, a load that failed), `l_hook` calls `rx_shell`, which brings the lowest frame back before any shell: the stack pointer and the stub's bytes as they were in the call, so `sw_run` returns through the stub like any call, carry clear. The REU's STASH and FETCH, 4 transfers each way.
- **The frame** (end: the end page): end + 4 pages in one bank: the zero page ($02-$FF), the colour RAM, a 13-byte header (the stack pointer, the stub's `xs_01` `xs_i` `xs_zp`, the frame below, the end page, the VIC's $D011 $D016 $D018 $D020 $D021), then $0140 to the end in one piece (the stack above KEEP, $0200-$03FF with the vectors and the tape buffer, the screen, the program). Not kept: KEEP, the RAM under the ROMs and from $CC00, the SID, the CIAs. TXTTAB to MEMSIZ ($A000) is 164 pages (41 KB); READ's own extent ($4E00) 82 (20.5 KB).
- **How many fit**: frames stack down from the top of XDOS's partition; blocks end below the lowest, and 16 pages stay free above the next free page (UILAB's slides). The top bank alone with the cache, FX and Bench's copy (78 pages) left 69 pages, 53 past the 16: no READ frame (86), `SWE_ROOM`, so READ's EDIT ran txed64 plainly and came back to Bench. Since xdos64 0.24 the default is two banks: the frames have the top bank to themselves (255 pages: a TPA frame and READ's, or two of READ's), the blocks below in the other (VICE, 512 KB and 16 MB: READ, E, txed64, RUN/STOP, back in READ at its row).
- **Not listed**: the frames are not EBR blocks (a frame lives only while another program runs, and the 7 entries are the shells', the cache's, FX's, the drivers'), so `common/reulist.inc` and SYSINFO's free space leave them out; byte 8 says how many there are. A fresh xdos64 drops them; a program left with RUN/STOP held (BASIC) leaves its frame, and the next program to end brings it back. The other program should not be a shell: a program that shell runs would bring the frame back when it ends.
- **CHOOSE through the swap** (2026-12-14; the user: "make CHOOSE use our REU swapping magic"): `common/chooseswap.inc`'s `choose_swap` runs `//:CHOOSE D /S /X /T"TITLE" /M"MASK"` with `sw_run`; CHOOSE 0.23 writes its answer to the exchange area's name buffer (`CS_ANS`, $CCB3, ult_name's: nothing between CHOOSE's end and `sw_back` uses it) and ends; the caller comes back with it. CHOOSE uses $0801-$3FFF only (asserted), so a caller keeps only what is below $4000 and its own (READ: to R_BASE, 84 pages, which fits the default partition); above that its memory is not touched. The caller puts its IRQ and sprites away before (not `sys_back`: its screen is kept as it is), and sets them again after. [GUI.md](GUI.md#choosing-a-file).
- **Costs**: the library 160 bytes (`xs_swrun`, the letters' reader `sw_w`), RXLIB 444 (7 pages of code, so the window grew by 2 pages), the stub and the nucleus none: the stub's page is full, so number 29 goes to the library, which sends it to RXLIB in `rx_mount`'s place (never called through the stub). XDOS64 on disk 35 blocks (33).

### The clipboard

**The REU clip and both stores' code** (xdos64 0.27, API 12; [CLIPBOARD.md](CLIPBOARD.md#as-built-081)): `cb_ask` (function 36; A the call, X/Y the caller's `cb_blk`) is a 13-byte trampoline in the library that sends it to RXLIB, so it answers only with an REU (none: carry set, A = 0, and `clip.inc` uses its own copy). In the window it does the RAM clip ($DD00-$DDFF) and the REU clip (16 pages, XDOS's partition's first page + 29 to 44, `RX_CLIP`), the newer by serial. Costs: RXLIB about 880 bytes, so its code grew from 9 to 13 pages and the window from $F500 to $F100; the library under the KERNAL stays below the window (asserted); the variables over `ult_cbuf` (`CBVARS`, 63 bytes); `RX_RES` 21 to 45, so the blocks and the crash record start empty once; XDOS64 on disk 4 blocks more.

### The crash record

**What was running when the machine froze** (xdos64 0.21, API 10; the user, 2026-12-18: "when a program is started, it could store information about that in the REU. if the system crashes or is reset, this can be found and thus deduced that the system has crashed."). Two fixed pages after the window's (`RX_CR`: XDOS's partition's first page + 27, + 28; + 19, + 20 before 0.27), written by small DMAs straight from where the bytes are:

| Offset | What (`CR_` in `common/ultapi.inc`) |
| --- | --- |
| 0 | `CR`; then the state: 1 running, 2 back, 3 lost (logged) |
| 3 | how it ended (`k_err`, when back; $FE: left on purpose, PREFS's REBOOT) |
| 4 | the starts counted (2 bytes), the jiffy clock at the start (3, `TIME`), the drive |
| 10 | the name as run (length, 16 bytes) |
| 27 | the log: its next entry, how many (0-8), 1 when the last lost one is not told yet |
| 32 | KEEP at the start ($0110-$013E, 47 bytes: the shell, the drive, the preferences) |

- **Written** when the launcher's `xl_load` asks the cache (`xc_get` calls the library's `cr_start`, when the library is there) for a program run (`k_err` $FF), and marked back when `xl_shell` asks for the shell (`rx_shell`: `cr_back`). The shell itself (`k_shname`) is not recorded: a reset in Bench or CLI is no crash. A program that runs another directly (GETINFO's RUN) is simply replaced.
- **Found**: a record still saying running when RUN64, XDOS64 or the shell is started, or when xdos64 starts, did not come back (a freeze, a reset; the U64's reset keeps the REU): its first 32 bytes go to the log page, a ring of 8, and xdos64 prints `LAST RUN: NAME DID NOT RETURN`. (Bench said it too, by `cr_ask` `CRA_TELL`, until 0.82.)
- **Read**: `INFO /C` lists the last one (with KEEP in hex) and the log, newest first; `/C/F` saves it as `CRASHLOG.TXT`, `/C/E` empties the log. `cr_ask` (A = `CRA_LOOK`, `CRA_TELL`, `CRA_LOG`, `CRA_REC`, `CRA_CLEAR`, `CRA_DONE`; X/Y a buffer) in the library, 592 bytes at its end (after the sound driver; FBLINE keeps a program's EDITOR under the I/O since 2026-12-18: from $E800 its load overwrote the library's last 1 KB), RXLIB 44; no REU or no xdos64: nothing.

### Assigns

xdos64 0.29 (API 15; [FILEAPI.md](FILEAPI.md#as-built-083-step-4)): `NAME:` in a name `f_open` takes stands for a drive and a path, from a table in the REU. XDOS's partition's pages 54 and 55 (`RX_AS`, `RX_ASC`, after SULIB): the table (8 entries of 32 bytes, the first a header) and **ASLIB**, its code (252 bytes), which RXLIB's `as_fo0` and `as_ask0` bring over `RX_LIST` in the window (that page goes back to the REU only by `xc_save`). The table comes to the EBR's page there. `as_mount` (at the start) puts ASLIB in the REU and makes the table anew, the given `PROG:` and `SYS:` alone, when XDOS's blocks are new or its header is wrong; else it stays, through a reset and XDOS64 put again. The library: 13 bytes (`xa_res`, `xa_ask` falling into `xr_call` with `xb_ask`; `xf_aop` before OPEN). Not in XDOS64S.

### Suspending a program (CTRL + RESTORE)

xdos64 0.28 (API 14; the user: "suspending a whole program to the REU and back: this seems important and useful."): CTRL + RESTORE puts the running program whole into the REU and Bench comes; TASKS resumes it where it stopped. The design and what is built: [SUSPEND.md](SUSPEND.md).

- **The key** reaches the library by the DEV dump's path, now in XDOS64 and XDOS64O (not XDOS64S, not XDOS64O's DEV build: no room): NMINV at `DN_TR`, $FFFE at `dn_brk`. After each load the launcher arms it (`su_arm`, SULIB's `SUA_ARM`) unless the program's letters say `#C`, `#N` or `#H`, else NMINV goes back to the KERNAL's. The resident part refuses a PC in $CD00-$CFFF (the stub, the nucleus) and RS-232 (`ENABL`); an NMI inside a library call (the KERNAL out) goes through the RAM's $FFFA and is lost. Then SULIB comes to the window and reads CTRL itself; without it, on as RESTORE alone (DEV: the dump).
- **SULIB**: the suspend and resume code, 2,065 bytes in 9 pages at `RX_SU` (XDOS's partition's page 45, after the clip), run at $F100 as RXLIB is. `su_ask` (function 38): `SUA_LIST`, `SUA_DROP`, `SUA_RESUME` (`common/ultapi.inc`'s `SUA_`, `SUE_`, `SUH_`).
- **The frames**: the partition `SUSPEND`, by default banks 2 to the one below XDOS's (16 MB: `020000-FDFFFF`; 256 KB: banks 0-1; 128 KB: none). Its first bank holds the slots' headers (5 pages each: the header, the colour RAM), each later bank one frame's 64 KB; 16 slots at most. Kept across a reset.
- **The REU's registers** ($DF02-$DF0A) are read by the resident part before its own DMAs and put back by the resume's tail. RESTORE's way on to the KERNAL's NMI (`dn_out`) writes the CPU port whole (`STA $01`, `PLA`, `RTI` below the stack): rotated back, as before, its bit 3 came back as 1 and the next RESTORE warm-started.
- **Memory**: the library ends at $EF6E ($F0F1 in the DEV build, 14 bytes left; XDOS64O $EFF1); xdos64's BSS at $4000 ($4400 DEV); its file 2.5 KB longer. With the assigns (0.29): $EF7B, the DEV build $F0FE (1 byte left), XDOS64O $EFFE (its DEV build $F0EF, 16 left); the BSS at $4400 ($4800 DEV).

### The crash dump (development builds only)

The user (2026-12-18): "when c64 is reset it keeps most of it's memory. if crash was detected, memory dump can be saved like other feedback in your report to aid debugging. other relevant info, too. this is for development builds only, it is currently not planned for end users."

Built with **`make DEV=1`** (0.76; `build/devset.inc`): RUN64 and KICK64, as the user wanted ("this should probably be done by development version of run64. it is run only once and thus really doesn't belong in shell"), and for RESTORE (0.76) a "development-build-only piece of xdos64" (the user); nothing in Bench or CLI; the release builds are byte for byte as before. `common/crashdump.inc`, `cmds/run64dev.inc`, `cart/kick64d.s`.

**`make u64` and `make release` build DEV=1** unless DEV is given (the user: "fix the makefile so you get crash reports"): the user's own Ultimate runs the development build, and `make u64get` / `u64watch` fetch its dumps; plain `make`, the files sent as a release, stays DEV=0.

**A reset's dump is not necessarily a bug report** (the user: "dump from reset is not necessarily a bug report. with restore beforehand it is more so."): dumpview says which (`kind:`); RESTORE before the reset adds the registers and the PC.

- **When**: the [crash record](#the-crash-record) says a program is running (xdos64's "XU", `rxc_ok`, the record's "CR" and `CRS_RUN`), an REU answers, and its bank is free: **bank B**, the lowest with B and B+1 in no partition and below XDOS's (`rx_tab` as xdos64 left it; the default 512 KB: bank 0, over MIDIPLAY's cache, which its marks then refuse). An REU of 128 KB has none: no dump. One dump a crash: the header carries the record's start number and time.
- **In the REU**: B the 64 KB, taken by one DMA with the ROMs out (`$01` = $34, the DMA armed to start at the write to $FF00); B+1's page 0 the header (`CDH_`: "DM", the record's id, taken or saved, who, the I/O taken, the bytes the taker wrote), its pages 1-14 $D000-$DDFF.
- **With KICK64** (DEV: a second 8 KB bank, the `.crt` 16 KB): at reset, before anything is written but $01FE-$01FF (the KERNAL's own JSR to the cartridge test), it goes to bank 1, puts 16 bytes of the stack page aside in the record's page, takes the I/O (the VIC as it was; the CIAs and the SID the reset line has reset; the colour RAM) and the 64 KB, then boots the disk by its RUN64, which saves it.
- **Without KICK64**: RUN64's first instructions take what is left: not $0002-$0101, $0200-$03FF (RAMTAS), the screen (CINT), RUN64's own file ($0801 to about $16AA) nor the stack's top (the boot's LOAD and RUN: the program's deeper calls stay). So a program at $0801 is mostly lost; KICK64 is the way to see it.
- **Asked** first (the user, 2026-12-25: "run64 should ask if it should make a core dump."): the 64 KB are in the REU already, silently; then `NAME DID NOT RETURN`, `SAVE A CORE DUMP? Y/N (NO IN 10 S)`. N, RUN/STOP or 10 s: the header says saved, so this one is not asked again.
- **Saved** by RUN64 on Y: to the Ultimate's `/SD/RUN64/RESULTS/DUMP-0.76-nnn` (`usave.inc`, the next number: `make u64get` fetches it and runs dumpview), else on the drive, `DUMP-0.76-NNN` (NNN the record's start number; the one before scratched: the newest only; 260 blocks, so a full disk says `NOT SAVED: 72,...`); then the header says saved (the REU's copy free). On a 1541 without JiffyDOS about two minutes.
- **The file**: a header page (text lines: `RUN64 DUMP 1`, RUN64's version and build, the machine's letters; at $80 the REU's header, $90 the bank, the machine, the REU's last bank, $A0 the record with KEEP), the 64 KB, then the I/O's 14 pages when KICK64 took it.
- **Read** with `tools/dumpview.py [DUMP | IMAGE.d81]` (none: the newest in `build/results`): the header, the program and its labels (`build/NAME.lbl` from the record's name, `--lbl` more), the stack's return addresses (each a JSR's, as names, and what it called: the deepest is where it hung, or below), a disassembly around them, the zero page by name (the program's labels, then `rom.inc`'s), the VIC.
- **RESTORE first** (xdos64's DEV build): press RESTORE while the program hangs, then reset: the dump has the registers and the exact PC. NMINV points at a trampoline in the nucleus's last 5 bytes, **$CFFB-$CFFF** (`DN_TR`: `ROR $01` twice, `BRK`: the KERNAL out without a register), whose BRK goes through the RAM's $FFFE to `dn_brk` in the library (any other IRQ or BRK there: an RTI, as before). While the record says running it takes $D000-$DBFF (the VIC, the SID, the colour RAM; not the CIAs, which reading changes) and the 64 KB, the header `N` (taken: RUN64 saves it at the next boot, KICK64 and RUN64 do not take another; the registers on the stack from `CDH_LOST`'s first byte: $01, Y, X, A, the BRK's 3, the NMI's P and PC). Then on to the KERNAL's NMI with A, X, Y and $01 as they were, by `ROR $01` twice and an RTI written below the stack's top: RUN/STOP + RESTORE as before. 5 bytes in the nucleus, 515 in the library ($EBED-$EDF2, `crashdump.inc`'s 169 with it), xdos64's BSS at $3400 (the file is 0.3 KB longer).
- **Bypassed** by programs that set NMINV themselves (KEYCAPS), or $FFFE under the KERNAL. NMINV is set only when it is the KERNAL's (`NMI_KERNAL`), at xdos64's start and again at each program's start (`cr_start`: after a RESTOR, as RUN/STOP + RESTORE does); SCREEN hooked after it chains to it; `dv_chg` puts it back after its disk check. A program running with the cassette's write line high ($01 bit 3) would get a warm start instead.

## Effects

**Transitions for every program** (xdos64 0.16; the user, asked whether only Bench or any app may call them: "any app."). The grow (ZOOM) and the TV of `common/fx.inc`, and FADE ([GUI.md, Transitions](GUI.md#transitions-2026-12-12)), are a separately linked part, `xdos/fxpart.s`, that xdos64 keeps in the REU as the block `FX` when it starts. It is not run in the REU's window (the interrupts are off there, and 13-20 frames without them would freeze the pointer and the sounds): `fx_get` brings it by one DMA into memory **the caller lends** and makes it fit there, and the caller runs it there with its interrupts on.

```
        ; fxp_eff ... fxp_bright set (common/ultapi.inc)
        xfx BUF         ; lda #>BUF, xcall "fx_get", bcs past, jsr BUF
```

| Parameter (exchange area) | What |
| --- | --- |
| `fxp_eff` $CDB7 | `FXE_ZOOM` 0, `FXE_TV` 1, `FXE_FADE` 2, `FXE_QUIT` 3 (fx_quit's: the others ignored) |
| `fxp_dir` $CDB8 | 0 open (ZOOM grows, TV switched on, FADE to white), 1 close |
| `fxp_paper` $CDB9 | the colour the screen ends in |
| `fxp_row`, `fxp_col` | the zoom's cell (a file's row) |
| `fxp_dur` $CDBC | frames of 20 ms; 0 the part's standard: 13, 260 ms (NTSC 15) |
| `fxp_bord` | 0, or `FXP_BORD` + the border's colour, set first, or (0.19) `FXP_BEND` + it, set in the effect's last frame (Bench's grow: the user, "border should be set to the right final color immediately when the transition ends") |
| `fxp_edge`, `fxp_dark`, `fxp_bright` $CDBE-$CDC0 | the zoom's edge (`COL_SEL`), the TV's dark and bright (light theme: `COL_INK`, `COL_PAPER`): the caller's theme |

- **The lent buffer**: `FX_PAGES` (6) pages from a page boundary, below $CC00 (not the core; not $F600-$FEFF), in plain RAM (under BASIC's ROM only for a caller running with it out); the part's code, its variables and, while it is put there, its bitmap. Lost after the call: the caller's own scratch (Bench: $4000-$45FF since 0.69, its file's images dead after `copy_parts`).
- **The call**: `fx_get` (A = the buffer's page) answers carry set when the part is not there: no REU, CLI's built-in core, an older xdos64 (its stub says so), or a buffer that reaches $CC00; the program just goes on, no effect. Carry clear: `jsr BUF` runs it (the screen at $0400, the colour RAM; the zero page $FB-$FE used and put back) and returns with carry clear when done and when the sound playing has ended (`sfx_busy`, at most 50 frames more).
- **The quit** (0.19, API 9; [GUI.md](GUI.md#quitting-the-tv-switched-off)): `fx_quit` (A = the buffer's page; `xfq BUF`) is the library's: carry set when the effects are off (`KD_NOFX`); else the sprites off, `FXE_QUIT`, and on to `fx_get` (as `sw_run` goes on), the stub then leaving the interrupts **off** (the program's IRQ stopped: its splits, its own sounds). The part's `FXE_QUIT`: the TV off to black, border black first, black and white, 13 frames; `sfx_init` (the program's notes cut), `SFX_CLOSE` (not with `KP_QUIET`), and `sfx_frame` itself once a frame (fx.inc's `FX_FRAME` hook) up to the end of the sound. 43 bytes in the library, 110 in the part (with `FXP_BEND`).
- **Relocation by pages**: the part is linked at $1000 and at $2000; `tools/fxreloc.py` keeps the bytes that differ (the high bytes of its own addresses, 251) as a bitmap after the code, a bit a byte; fx_get adds the buffer's page to each (in RXLIB, 170 bytes). The part's variables lie over the bitmap.
- **Sizes**: the part 1,356 bytes of code and 53 of variables (0.18: 1,246 and 52), 1,526 bytes in the REU (6 pages) with its bitmap; the library 10 bytes more for it (its table) and fx_quit's 41 (2 more in the table), the nucleus and the stub none.
- **The grow's curve**: eased in, cubed (the user, 2026-12-13: "more acceleration"; fx.inc's `fx_ease` 3, `fx_es` 255): a slow start from the cell, a fast arrival; the TV and the fade as the frames go.

## Numbers as text

**One converter for every program** (0.16; the user: "Yes, share it"): `dec16` puts A (high) X (low) in decimal, no leading zeros, as ASCII digits at `xd_num` ($CC15, the place of the Ultimate's status text, which it overwrites), Y how many (1-5); `hex16` 4 hex digits, or with Y = 2 the 2 of X. Programs print them themselves (CHROUT in the ROM font; `fcode`'s mapping for ours). The decimal is `common/decimal.inc`, the same source programs include for their own copy (`prt16` prints, `dec16` converts): 74 bytes in the library, the hex 44, `sfx_busy` 12. Their numbers come after the REU's (24-26): the stub sends 15-23 to the REU's code, the others to the library.

## Device drivers

**One small driver a device, behind one set of functions** (the user, 2026-12-13: "what we need are the "drivers" for each device, which support this abstract function"). Built in 0.17: the slots and their two bytes, the header, the built-in driver with its first function (has the disk changed, for the program cache), drivers kept in the REU brought back at xdos64's start. `common/driver.inc` has the names.

**Slots**: the 8 pages $C800-$CFFF, `DRIVER0`-`DRIVER7` (sys.inc), a bit each, a slot named by its 3 bits n ($C800 + n × 256), valid only while the core is up. DRIVER0-3 (DRIVERS, $C800-$CBFF) take loaded drivers, one page each, their variables included; DRIVER4 ($CC00, the core's first page) is the built-in driver; DRIVER5-7 (the rest of the core and the nucleus) are the OS's pages, not drivers. A driver may be for a drive, the screen, the mouse ...: its class says which.

| Byte | Where | Bit n |
| --- | --- | --- |
| `DRV_MAP` | $CC03 | slot n holds a driver (bits 4-7 always set) |
| `DRV_BUSY` | $CC04 | slot n in use: a call into it now, a file open through it, an IRQ hook of its, pinned by a program; 0 may be swapped out. Bits 5-7 always set; bit 4 the core sets around each call into the built-in |
| `DRV_SWAP` (planned) | $CC05 | slot n's driver swapped out to the REU (its page free for another; a call brings it back first); further bytes of the same kind as needed, a bit a slot each (the user: "for drivers, one can keep them as bits in a byte ... and swapped and such.") |

**Matching bytes (planned)** (the user: "a byte in driver header and a driver byte in nucleus. then one can perform logical operations on them to quickly check for stuff. it might help if bits are positioned right."): a flags byte in each driver's header (what it can do: has the disk-change function, a fast load, an IRQ part, may be swapped) and a byte in the nucleus with its bits in the same places (what the system wants or allows now: e.g. a fast load wanted, swapping allowed); `LDA` the header's, `AND` the nucleus's, and one branch answers "does this driver give what is wanted"; and the same bit in the same place across the slot bytes (`DRV_MAP`, `DRV_BUSY`, `DRV_SWAP`) so `DRV_MAP AND NOT DRV_BUSY` is the slots that may be swapped out, in two instructions.

One bit a slot rather than an in-use byte in each header: one byte tells the core what it may swap, and the header has no byte to spare; why a driver is held is its holder's business (a driver with files open keeps its own count). With the map a page needs no signature.

**The header**, at the slot's start, 2 bytes and one a function (the built-in's: 3):

| Offset | | What |
| --- | --- | --- |
| +0 | `DV_KIND` | bits 4-6 the class (`DC_DISK` 0, `DC_SCREEN`, `DC_POINTER`, `DC_SOUND`, `DC_REU`), bits 0-3 the kind in it (a disk driver's: the drive's kind, `KK_`; 0 any, the built-in) |
| +1 | `DV_N` | how many functions follow; the rest are not there |
| +2 | `DV_FN` | a byte each, in the class's order: the entry's offset in the page, called as `JMP (page + offset)`; 0 not there. The built-in's: the library's function number (through the stub) |

A byte an entry, not a 3-byte `JMP`: the page is all a driver has. A disk driver's functions: `DF_CHG` has the disk changed, `DF_NAME` the disk's name and ID, `DF_FREE` the blocks free, `DF_STAT` the drive's status, `DF_LOAD` a file loaded (fast where it can be); A the drive, carry set: not there or not told. What a driver needs only now and then stays out of its page, in its file, or in the REU when it is loaded (the user: "more of driver code and resources could of course be stored in REU when loaded"): a drive-side fast loader to upload by `M-W`, rare functions, and **its icon** (the user: "skip the icon in memory for sure, but it could be defined for a driver somewhere. gui can use thos when building and/or loading system font"): 8 bytes in its file, put into a spare character of the font when the GUI builds or loads it, never resident.

**Drives 8-11** name their driver in KEEP's nybbles, `KEEP_DRIVES` ([SYS.md](SYS.md#capabilities): bit 3 clear the drive's kind, set the slot of its resident driver; all zero not known). A slot there is believed only with its `DRV_MAP` bit; other drives, and drives without a slot, are the built-in's. `dv_find` (27): A = a drive, X = its driver's page.

**The built-in driver** (DRIVER4): the KERNAL's serial bus, for any drive; its code in the library under the KERNAL, its KERNAL calls through `xk_call` in the stub's page (13 bytes: the KERNAL in, the routine, `SEI` again since ACPTR and TKSA end with `CLI`, the KERNAL out). During a call the IRQ vector is the KERNAL's own and the VIC's interrupts are off, so a program's IRQ (one that calls the stub) cannot come inside it. Its one function so far, `DF_CHG`, is `dv_chg` (28); name, free blocks, status and load are not there (`DV_N` 1): the shells read the directory and the error channel themselves, and LOAD is the KERNAL's.

**Has the disk changed** (`dv_chg`, A = the drive, 8-15): once a drive, `M-R` $E5C5 (2 bytes) asks its DOS: "54" a 1541, "57" a 1570 or 1571 (VICE's ROMs: the 1581 answers $FF there); the kind goes into `CAP_DRV`. Then each call is one `M-R` of the disk's name and ID in the DOS's BAM buffer ($0790, 20 bytes); a 2-byte stamp of them other than the last: another disk. **Which is reliable** (VICE 3.8, a 1541 emulated exactly, three disks swapped under imon): neither of the zero page's. The change flag at $1C is set by the swap but cleared again before the `M-R` is answered: the DOS reads the new disk's BAM when the command comes, so the call never sees it set. The ID at $12/$13 is right (another ID was seen), but disks formatted alike share one (the disk set's all had `S6`: such a swap was missed, the program brought stale from the REU). The BAM buffer, read by then, has the new disk's name too: all three swaps seen. Two disks of the same name and ID are not told apart. Other drives (a 1581, sd2iec, the Ultimate's): carry set, and the program cache keeps Minibench's directory stamps alone, as before. The cache asks it in `xc_get` (RXLIB, 27 bytes) for each program it would bring from the REU: one `M-R` on the bus, cheap next to the LOAD it saves.

**Kept in the REU**: a loaded driver is kept as the block `DRIVERn` (n its slot); at its start xdos64 brings DRIVER0-3 back into their slots (`rx_get`, one DMA each), sets their `DRV_MAP` bits and fixes the nybbles: a slot whose driver did not come back becomes 0, a kind becomes the slot of a disk driver of that kind that did. Nothing makes such blocks yet. `common/reulist.inc` (194 bytes, no core needed) lists the EBR's blocks, a driver's class and kind with them, for KICK64's screen. KICK never brings drivers back from the REU (the user, 2026-12-13: "no need to restore drivers from kick in general", and for a fast loader: "no, not even fastload. it can be bundled on a cartridge."): xdos64 does it at its start; a fast loader for the boot goes into the cartridge's own ROM instead.

**Not built yet**: loading drivers (by the drive's kind, from disk or the REU), the call by slot and offset with `DRV_BUSY` around it, the other disk functions, the other drives' drivers (a 1581's own change flag, sd2iec, the U64's mounted image's name), fast loaders (`M-W`, `M-E`; JiffyDOS drives and the Ultimate's DMA load need none), the RAM disk (above). The first loaded driver is **SCREEN** (0.01, [CONSOLE.md](CONSOLE.md)): the mouse and the console, in DRIVER0-2, installing itself (with the core: `DRV_MAP` bits 0-2, refused when taken). Programs that use $C800-$CBFF today and must stop where drivers are loaded: CHECKLIST (loaded at $C100-$CBFF), MIDIPLAY (its chooser's variables $C000-$CBA0), READ (its text up to $CBFF), FBLINE (lent $C100-$CBFF, kept under the KERNAL meanwhile: it may stay so); with SCREEN installed: `SCREEN OFF` before them.

## Builds

**The user, 2026-12-19: "the xdos64 should be default for new firmware. xdos64o for old firmware. perhaps also another smaller variation for a feeble plain c64?"**, and "XDOS64S for small." Three builds from the one source (`xdos/xdos64.s`, options as Minibench's: `-D XDOS_OLD=1`, `-D XDOS_SMALL=1`; `make` builds all three), xdos64 0.29:

| Build | For | Left out | Size |
| --- | --- | --- | --- |
| `XDOS64` | the Ultimate on firmware 3.15 and later (the C64 Ultimate; the user's U64 since 2026-12-18): the default | drive U's old way (`common/ult.inc`, `ULT_OLDFW = 0`): opendir, cd, up, mount, nameat (133 bytes). fatmnt (GET_FATNAME) stays: it is what mounts an image on the software IEC drive | 14,527 bytes, 58 blocks (0.29 with the assigns; 14,047, 56 with suspend; 11,492, 46 before) |
| `XDOS64O` | old firmware (before 3.15) | nothing: 0.27's library whole. No program of ours calls the five any more (Bench's drive U went in 0.78): the build is for programs that still do. Old firmware is no longer a priority, as the user's U64 is on the latest | 14,660 bytes, 58 blocks (14,180, 56 before the assigns; 11,625, 46 before suspend) |
| `XDOS64S` | a plain C64, a 1541, an REU or none ([ROADMAP.md](ROADMAP.md): the essentials) | the Ultimate library (detect answers none, `MK_C64`), the turbo guard, the effects (FX), the swap (sw_run, fx_quit), the file library (`fcall.inc`'s probe then takes the program's own stub), the crash record, the built-in driver's dv_find and dv_chg (Bench's directory stamps alone tell the cache another disk), the drivers kept in the REU (drv_back), the `REU:` argument | 5,572 bytes, 22 blocks (no suspend, no assigns: [SUSPEND.md](SUSPEND.md#the-builds)) |
| `xdosemb.bin` (CLI 0.03 on) | CLI: the REU from CLI's first start | the library and the sound driver: the nucleus, the stub and the REU's code only (`XDOS_EMBED = 1`, `xdos/xdosemb.cfg`, 2,753 bytes) | |

XDOS64S keeps the nucleus and its launcher, the capabilities, the sound driver (Bench's and the apps' sounds), dec16 and hex16, and with an REU its code: the partitions, the shell kept there, the program cache (a 1541's slow loads, once), the clipboard (KLING's COPY and PASTE). All builds put the same API table at $E000: a function a build leaves out keeps its slot and answers carry set, A = 0, so programs work with any and find out at the first call. In every build the launcher's shell part, which xdos64 never called, is gone (`LAUNCH_ONLY`, about 290 bytes of the file). The crash record takes `XDOS64O` and `XDOS64S` for xdos64 itself (a start, not a lost program).

**The build's letter** is at `XD_BLD` ($CFDA, `common/caps.inc`, before `XD_VER`): 0 for XDOS64, `O`, `S`; written at the start, so INFO and SYSINFO show `XDOS64O 0.28`. Older ones did not write it: shown only when it is a letter.

**Which disk has which.** The .d81s (main, CLI, MIDI, languages) carry XDOS64 and XDOS64O, in SYSTEM; RUN64 and Bench's "load xdos64 at start" (KP_NOCORE clear) load `XDOS64` by name, so the new firmware's is the default. On old firmware: run XDOS64O from Bench (or copy it to the disk as XDOS64); everything of ours works with XDOS64 too, but fatmnt cannot mount there (it never could). A self-check (XDOS64 asking the firmware and saying "USE XDOS64O") would cost a UCI command and a message, about 40 bytes of the file: not done, as old firmware is no longer a priority. plain.d64 carries XDOS64S (2 blocks are left free); its boot sector does not load it (KP_NOCORE: a stock 1541, about 400 bytes a second, would take some 14 s); run it from Bench for the sounds and, with an REU, the cache and the clipboard. c128.d81: none. (`tools/mkdisk.py`: a disk full only while the folders' separators hold a block each is written again, each freed as it comes.)

**A build with assigns** (planned, [COMMANDS.md](COMMANDS.md#file-specs-and-assigns)): xdos64 hooking the KERNAL's OPEN, LOAD and SAVE vectors, so a name such as `SYS:NOTES` works in every program, and an assign can be a search path. It costs a little code in the core and the assigns' table; a build option, so the plain build stays as small as it is.

## Planned

- **The file API** ([FILEAPI.md](FILEAPI.md)): one call set for files, blocks not bytes, the 1 MHz switch inside, assigns; a stub on the KERNAL without xdos64. **0.25: the serial bus source**, `f_open` .. `f_close` (API 11, functions 32-35): one entry, `xf_call`, guarded as `dv_chg`, around `common/fstub.inc` with its KERNAL calls through `xk_call`; 377 bytes, the library to $EE8B ($F095 with `DEV=1`). **0.28: `f_dir`** (function 37, API 13): a `$` listing's next line, 21 bytes; `common/fdir.inc` makes it a record in the program (only 197 bytes are left under the KERNAL in XDOS64's DEV build, 45 in XDOS64O's). XDOS64S answers carry, A = 0: the program's stub reads it.
- **Lists kept for the shells**: the defined commands, the assigns ([COMMANDS.md](COMMANDS.md)) and the apps list ([MINIBENCH.md](MINIBENCH.md#opening-documents-the-apps-table)) read once from disk and kept in memory no program uses (below), so a shell does not read them from disk every time it comes back.
- **Calls by number: one dispatcher, libraries and functions** (2026-12-13, the user: "xdos/core could have several "libraries" and "functions" in them. two bytes to represent them, one for each ... a function call dispatcher on one address and not use up too much address space, like jump tables do. one could even have a different dispatcher for primm like functions. API which needs to be fast should stay fast"). As CP/M's BDOS (one entry, the function's number in C, a parameter block in memory: the FCB): `JSR XCALL` then `.byte LIB, FN` (5 bytes a call instead of 3; the dispatcher reads the two bytes after the JSR, finds the library in a short table, its function in the library's own, and returns past them), and an `XCALLP` for PRIMM-like calls whose parameters follow too (a name, a string). Parameters otherwise in registers or, for many, a block in zero page. **Two entries** (the user: "JSR XCALL already follows primm-like convetion for lib and func. it probably has startup cost. using two registers for lib and function can be a faster alternative sometimes ... primm form is shorter in memory, so it is good for calls where primm cost is neglible"): `JSR XCALL` + `.byte LIB, FN` (5 bytes; reading the return address off the stack and stepping it past the two bytes costs some 30 cycles) where the call's own work dwarfs that (opening a file, a disk command); `LDX #LIB : LDY #FN : JSR XCALLR` (7 bytes, A and the carry left free for a parameter) where a call is cheap and frequent, or in a loop; both meet in the same table lookup. What it buys: no fixed addresses in the API (a library may move, change size, or be absent: the dispatcher says so with carry, or brings it in from the REU or the disk, as **Parts brought in** above), and one address for all instead of a table of 20 words. What it costs: a dispatcher of some 40 bytes in the nucleus and about 50 cycles a call (about 20 by `XCALLR`), so it is for the slow things (files, the Ultimate's commands, the REU's lists); the sound driver's frame call and anything per frame stay direct JSRs.
- **JSRFAR, JMPFAR in the nucleus** (the user, 2026-12-13: "perhaps some kind of JSRFAR/JMPFAR would make sense for core (or nucleus). c128 has a version of. not entirely sure about the need, but it could be used for system roms and such"). As the C128 KERNAL's JSRFAR ($FF6E: a bank, an address, the registers in zero page, called, the bank put back): here the "bank" is a value for $01 (BASIC's ROM in or out, the KERNAL in or out, the RAM under I/O) or, later, a cartridge's or the REU's. Its first users: programs that live under BASIC's ROM and still call it (the languages, [their list of BASIC's routines](../languages/HANDOFF.md)), and a part of the core kept under the KERNAL. It must sit where every map sees it (the nucleus at $CF00: RAM in all of them), with the registers and the flags carried both ways; about 40 bytes. Not built until a second user needs it: each language has its own small trampoline for now.
- **A RAM disk in the REU, as a device** (the user, 2026-12-13: "when we add i/o hooks in xdos (for system supported assigns and such) we might want to add standard disk i/o operations for REU (ramdisk) and make it look more like device. should speed up SEQ files a lot. there is a commodore driver that does that (ramdos) ... we can do better, i'm sure."). With the KERNAL's I/O vectors hooked (IOPEN, ICLOSE, ICHKIN, ICKOUT, IBASIN, IBSOUT, ILOAD, ISAVE: as the output redirection below needs too), a device number (e.g. 7, settable) is served by xdos64 from a partition of the REU: OPEN, GET#/PRINT#, LOAD/SAVE, the directory as `$`, scratch and rename on channel 15, so any program uses it unchanged. Files as a chain of pages in the partition with a directory page; SEQ read and write a byte at a time from a page buffer in the core, a page DMA'd at a time; LOAD and SAVE one DMA. Commodore's RAMDOS 4.2 (1987) did this as a loadable driver; old run64 has it, never got running. **Read 2026-12-13** (disassembled): one resident page (at $CF00 by default: our nucleus, hence the clash) and the rest in the REU's first 8 KB, swapped with C64 $6000-$7FFE (the REU's swap command, $B2) for each slow call. Worth taking: a byte path that never enters the driver (after a slow GET#/PRINT#, each byte is a 1-byte DMA straight into an `LDA #` operand in the page, the file's position left in the REU's address registers); the KERNAL's own file table used (OPEN through it with FA 0, LOOKUP for CHKIN/CKOUT); other devices chained to the old vector after the swap back; VERIFY by the REU's verify command; RUN/STOP-RESTORE survived through NMINV; install and re-install apart (the files kept); the 1541's device-number commands. To avoid: files contiguous (a scratch moves everything after it), the REU's registers holding state between calls (any other REU user breaks the stream), SEI for a whole call, a fixed area at the REU's start and a size test that writes every bank, RESTOR at install, many stock-KERNAL internals. The program cache above is then the same store.
- **Device drivers**: the rest of [Device drivers](#device-drivers) (loading them, the other functions and drives, fast loaders).
- **Output redirection**: `NAME ARGS >FILE` in a shell; the core keeps the file open and catches what the program prints (a CHROUT hook) until it returns.
- **Parts brought in**: the nucleus loading other parts of the core when they are needed, from disk or from the REU (the shell already comes back from the REU).
- **What CLI takes over**: CLI, the bigger shell, may carry some of these parts itself (the lists, the Ultimate library), so it works well without xdos64; imon stays small and relies on xdos64.

### Where the lists would live, and why under BASIC's ROM

A shell is reloaded each time a program ends (the program took its memory). If its commands list lived next to it, it would have to be read from disk again every time: slow on a 1541. So the list should be kept where programs do not write.

The C64 has 8 KB of RAM at $A000-$BFFF that almost no program uses: it is hidden under BASIC's ROM. The CPU sees the ROM there; the RAM is reached by switching the ROM out for a moment (as the stub does for the KERNAL). A BASIC program never touches it; most machine-code programs do not either (those that do say so: `#B`, [SYS.md](SYS.md#the-letters)). xdos64 would read the lists into that RAM once, and a shell would look a command up there.

BASIC's own routines for lines cannot be used for such lists; the core needs small ones of its own ([INTERNALS.md](INTERNALS.md#lines-in-memory-and-our-own-lnkprg)).

## To settle

- Where it keeps more than one page of parts (xdos64 runs the machine's quick tests itself since 0.03).
- How a program asks the nucleus for a part.
- Bringing the core back after a program destroyed it: from disk, automatically, when a shell finds the signatures gone.
