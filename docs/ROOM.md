# Room: what is left, and where to win more

The 0.78 plan's "a memory check, before adding features". Measured 2026-12-18 on main (6424d86): `make`, `make sizes` ([SIZES.md](SIZES.md)), the segment lists in `build/*.map` against each `.cfg`'s areas, the asserts, the languages' build banners (APL, DEEPNOTE and KLANG again after their wins, 1, 4 and 5 below). Again after 0.79's pointer shapes (16 x 16, 32 bytes each: 46-68 bytes less in every program with a pointer, [GUI.md](GUI.md#input-devices), Pointer shapes) and KLANG's fast scopes: MIDIPLAY, KLING, the Benches, KLANG. The map and the area names are in [MEMORY.md](MEMORY.md); this page lists only the room. "Left" is the bytes between a segment's end and its area's end, or the assert that stops it.

## The programs

| Program | Area | Left | Could move or be freed |
| --- | --- | ---: | --- |
| APL (C64) | tables $B100-$BEF1, SHKEEP at $BFF0 (`abuild.py`) | 254 | 0.18: the arena's end a page down ($B100: 9.25 KB); the workspace 4129 (158 to `)LIST` and `LOADING...`); more: tables into EDITOR with `#E` (2 KB) |
| **xdos64** nucleus | $CF00-$CFFF: the launcher to $CFD8, `XD_VER` from $CFDB | **2** (+5: `DN_TR`, $CFFB-$CFFF, is a DEV build's only) | `CAP_DRV` holds drives 8-30 (23 bytes): 8-15 frees 15 |
| **ubench** | BSS to $73FF | 369 (was 4) | 0.78: `nav_r` (192) to HIBSS, drive U's BSS gone; its UCI buffers (about 426) are the BSS it has more than bench |
| | HICODE at $7400-$7FFF | 9 | |
| | HICODE2 + HIBSS to $9EFF | **32** (was 200: `nav_r` there) | |
| | HICODE3 to $4CFF | 50 | |
| | code to the pointer's sprite, $3700 (asserted) | 1196 (0.79: 68 more, the pointer shapes; was 841) | 0.78: SCAN, drive U and the pre-3.15 paths gone (library 131, `ULT_OLDFW = 0`) |
| **bench**, mb64 | BSS; HICODE; HIRUN2; HICODE3; code | 795; 10 (mb64 32); 32 (mb64 1364); 50 (84); 1714 | as ubench (0.78) |
| DEEPNOTE | $0801-$37FF | 1866 (plain 2296) | 0.07: the font loaded at $3800, BSS (181) in bank 1 from $54E8 (to $5FFF: 2659 left); the file is padded to $3EFF |
| KLANG | TABLES to $657F | 1490 | 0.29: the fast scopes (366 bytes), HIGH $100 down; 0.27: LIB and HIGH 2 KB up: LIB $7800-$9FFF (10 KB, GM.IN64 6280) |
| | MAIN to $373F; HIGH $6580-$77FF; the font page | 46; 139; 41 | |
| **KLING** | MAIN to $36FF; HIGH to $BFFF; EDMEM ($C000-$CBFF) | **63; 59; 12** (0.79: `pointer_shape` to HICODE, the shapes 32 bytes; were 10; 34) | INIT is already over `filebuf`; the chooser (CHCODE, 4262) as CHOOSE through the swap with xdos64 and an REU, a small one kept ([GUI.md](GUI.md#choosing-a-file)): about 3 KB |
| **txed64** | HI $7400-$9FFF; UB (under BASIC); EDITOR | 42; 1343; 1468 | code to UB (1343) |
| **MIDIPLAY** | MAIN to $3EFF | 87 (0.31: 34; 0.79: `pointer_shape` to HICODE, 53 more) | code used rarely (loading, the track list) to HICODE: TABLES has 325 to $56BF |
| | the overlay $C200-$CB62, up to `dname` $CBA1 (asserted); parked under the I/O at $D000-$D961 while the chooser runs (inside FBLINE's keep) | 63 (0.31: the fast scopes) | `MP_VIS=0` drops it ([MIDI.md](MIDI.md)) |
| | VARS; VARS2 | 0; 4 | |
| **CLI** (amon) | code to $2780; BSS to $28FF (CLI.APP at $2900) | 92; 77 | `xdosemb.bin` (2736) loaded only when xdos64 is not there |
| **SCREEN** | DRIVER0-2 ($C800-$CAF4) | 11 | |
| | FULL; BITMAP (to $C77F); raster's BSS ($C780-$C7FF) | 400; 248; 101 | |
| | the guard $FE00-$FF3F; $FF40-$FFF9 | 129; 10 | |
| | SCREEN MOUSE: $02AB-$02BF; $FB00-$FD2F; $FD50-$FFF9 | 2; 9; 289 | |
| **FBLINE** | $C100-$CBFF | 22 | |
| **FORTRAN** | the compiler $6000-$90CA; the source $99E9-$BFFF (9751) | 5655 to `SRC < $B000` (asserted) | |
| **COBOL** | code $0801-$52DC; source $52DC-$A900; items, tables $B100-$BFE0 | 16 to SHKEEP; code grows into the source | |
| imon; the others | | over 1 KB each (CHECKLIST 126-305, READ 166-233, SYSINFO 90, ISHOWSPEED 134: their code below the font at $2000) | |

## The shared areas

| Area | Size | Left | Who, and when |
| --- | ---: | ---: | --- |
| KEEP $0110-$013E | 47 | 0 | the launcher's 38, the tiny preferences' 9; spare bits only ([PREFERENCES.md](PREFERENCES.md#the-smallest-ones-in-keep)) |
| page 2 $02A7-$02FF | 89 | 0 | vicetest $02A7-$02AA; SCREEN's stub or SCREEN MOUSE $02AB-$02BF; the pointer $02C0-$02FF |
| page 3 | | 1 | $0313 (between USRPOK and CINV); $03FC-$03FF now Bench's |
| the tape buffer $0334-$03FF | 204 | 0 | the launcher $0334-$03ED (186); Bench 0.77's IGONE stub `TBS_AT` $03EE-$03FF (18, asserted in `mb64.s` only); KICK64's loader before them |
| EDITOR $C000-$CBFF | 3 KB | one at a time | txed64 $C000-$C643; KLING $C000-$CBF3; MIDIPLAY's chooser $C000-$CBFF, its overlay $C200-$C8EF; FBLINE $C100-$CBFF (what was there kept under the I/O); SCREEN's part $C000-$C79A and driver $C800-$CAF4 (parked for `#E`); KICK64 $CA80-$CBFF at boot |
| the exchange $CC00-$CDD9 | 474 | 0 | full, with overlays in time: `rx_tab` on `uci_buf` (start only), `xd_num` on `uci_st`, CHOOSE's answer on `ult_name` ([XDOS.md](XDOS.md)) |
| `xl_load` $CDDA-$CDFD; the stub $CDFE-$CEFF | 36; 258 | 3; 0 | the stub's page full: function 29 goes through the library |
| the library under the KERNAL | $E000-$EE9B (3740; $F0A5 with `DEV=1`) | 612 to $F0FF (90 with `DEV=1`) | the REU's window $F100-$FEFF lent during a call (0.27: the clipboard in RXLIB); SCREEN's parked pages from $F200; RXLIB 202 left in its pages |
| under the I/O $D000-$DFFF | 4 KB | $DC40-$DCFF, $DF00-$DFA6 | FBLINE's keep $D000-$DAFF; MIDIPLAY's parked overlay $D000-$D961 (while its chooser runs); SCREEN BITMAP $D000-$D3E7, $D800-$DBE7, $DC00-$DC3F; UILAB's bank 3 $D800-$DC3F; the clipboard $DD00-$DDFF (0.81, [CLIPBOARD.md](CLIPBOARD.md)); CLI's batch state $DFA7-$DFFF |
| the REU: `XDOS` | the top two banks, 511 pages (0.24; 255 with 128 KB) | about 392 less the shell's copy (60-79) and CLI's (32) | code, list, window, crash record, clipboard 45; `CACHE` 80; `FX` 6; swap frames from the top; 16 kept for UILAB's slides ([XDOS.md](XDOS.md#swapping-a-program-out-to-the-reu)): the frames in the top bank (a READ frame is 86) |
| the REU: outside the EBR | | | MIDIPLAY's cache 00:00-00:AB; UILAB's slides 00:00-00:0F without an EBR |

## Conflicts

- **The clipboard** (0.81): its code did not fit the library under the KERNAL (884 bytes left, 362 with `DEV=1`), so it runs in the REU's window, which grew to $F100; the library must now end below $F100 (asserted).
- **SCREEN BITMAP's bytes under the I/O** ($D000-$D3E7, $D800-$DBE7) are written over by MIDIPLAY's parked overlay while its chooser runs (`ov_save` copies, it does not swap): to check that SCREEN draws them again when it comes back.
- **The tape buffer's end**: `MEM_LAUNCH_END` ($03FB) and MEMORY.md's LAUNCH (200 bytes) predate Bench's stub to $03FF; the launcher can no longer grow by a byte, and only Bench's link checks it.
- **The REU's bank 0** (known): MIDIPLAY's cache and UILAB's slides without an EBR.

By design, not conflicts: FBLINE's keep ($D000-$DAFF) and SCREEN BITMAP's bytes or UILAB's bank 3 ($D800-$DC3F): FBLINE swaps $C100-$CBFF with it (`fb_swap`), so both come back as they were, and it blocks the main program meanwhile (the user: "fbline blocks or should block the main program anyway, perhaps this helps with conflicts."); only an IRQ or the VIC reading $D000-$DAFF while FBLINE is open sees it (UILAB's bank 3 shows junk for that time: cosmetic). The REU's window and SCREEN MOUSE or the guard under the KERNAL (put back after each call); EDITOR and DRIVERS for `#E` programs (SCREEN parks); the exchange's overlays.

## The five tightest, and the cheapest win

| | Where | Left | Cheapest win | About |
| --- | --- | ---: | --- | ---: |
| 1 | APL's tables | 1 | the arena's end (`ARENAEND`, `BSSORG`) a page down: done, APL 0.18 (254 left) | 256 |
| 2 | the nucleus | 2 (7) | `CAP_DRV` for drives 8-15 only | 15 |
| 3 | ubench's BSS | 4 | `nav_r` to HIBSS (HIRUN2), drive U and SCAN gone: done, Bench 0.78 (369 left; HIRUN2 now 32) | 365 |
| 4 | DEEPNOTE | 4 | the font loaded in place at $3800, BSS to bank 1: done, DEEPNOTE 0.07 (1866 left after its shake, close box and 2-SID chord) | 1992 |
| 5 | KLANG's TABLES | 0 | LIB 2 KB higher (GM.IN64 is 6 KB of its 12): done, KLANG 0.27 (2048 left) | 2048 |

Next: KLING (10, 34, 12: the chooser through CHOOSE, about 3 KB), MIDIPLAY's MAIN (44: code to HICODE, about 300), the exchange and the stub (0: what grows goes to the library, 1555 left).
