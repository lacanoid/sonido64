# run64 on a cartridge (a study)

The user (2026-12-12): some or all of run64 could go on a cartridge "at some point", and "it could give it some real boost". This page is a study for that decision: what the Ultimate can do, what it means for our memory map, what would go on it, and a first step. The full cartridge is not built; KICK64, the boot cartridge, is (below). The open item is in [UNSETTLED.md](UNSETTLED.md).

**In short:** an **EasyFlash** image (.crt), whose code **copies what is asked for into RAM and switches itself off**, keeps today's memory map as it is. Everything we build is about 266 KB, a quarter of an EasyFlash's 1 MB. The cartridge needs only a small copy stub resident, about 40 bytes (where: [The memory map](#the-memory-map)). The boost is real for a cold start and for every program not yet in the REU: a copy from the cartridge takes about 0.2 s for 20 KB, against seconds from the serial bus. With an REU, coming back to the shell is already instant, so the gain there is small. Saving settings to the flash is possible but weak on the Ultimate (below), so .CFG files should stay on disk.

## KICK64, the boot cartridge (built)

A small boot program on a cartridge that gives a C64 an autoboot, as the 128 has, and boots the shell directly, so the U64 boots without the firmware's file browser; it "should turn itself off when done so it doesn't interfere" (the user, 2026-12-13). `make kick64` (or `make cart`): `cart/kick64.s` → `build/kick64.bin` (16 KB, two banks) and `build/kick64.crt` (`tools/crt.py`).

**The type: Magic Desk / Domark (.crt 19), banks of 8 KB at $8000 (ROML).** Its one register is $DE00: bits 0-5 the bank, **bit 7 the ROM off** (EXROM released: nothing at $8000). The Ultimate lists type 19 for the U64, U2 and U2+ ([Cartridges](https://1541u-documentation.readthedocs.io/en/latest/howto/cartridges.html)); its firmware maps it to its Ocean 8K mode with the Domark variant, where bit 7 of a write to $DE00-$DEFF sets the ROM-off bit (1541ultimate `c64_crt.cc`: `CART_DOMARK`; `all_carts_v5.vhd`: "DOMARK ROM disable"); it reserves only $DExx, so the **REU ($DF00) and the command interface ($DF1C) stay on**. VICE: the same (`cartconv` reads it as Magic Desk, 8k Game). Type 0 cannot go off; Ocean cannot; EasyFlash takes $DF00.

**What it does.** At reset the KERNAL finds `CBM80` and jumps in. KICK64 copies its first bank to the RAM under it, its second to $6000, writes $80 to $DE00 (off) and runs from the copy. Then the KERNAL's reset and BASIC's cold start by hand (the table below). The screen (the ROM font, run64's colours, `KICK64 0.08, ` and the build's date): the machine (C64, C128 in C64 mode, Ultimate 64, MEGA65, SX-64; PAL or NTSC; FAST when the CPU is), the KERNAL (JiffyDOS by its name, else its revision), the REU's size (det_reu: nine bytes written and put back), the SIDs (up to 8, [SYS.md](SYS.md#finding-the-sids); not at $DE00, its own register's place), the Ultimate (U64 or U2, firmware before 3.15 or not, the software IEC drive's number), drives 8-11 with their status line (the DOS after a reset: "CBM DOS V2.6 1541"), what it would boot, and a countdown of 2 s. The drives are looked for every 1/4 s during it (a drive just reset answers late), never while a device holds the bus's DATA line (below); it waits up to 5 s for the chosen one.

**At start, step by step**: the cartridge initializes the system properly, as the KERNAL would. The KERNAL's RESET (`SEI`, `LDX #$FF`, `TXS`, `CLD`, the `CBM80` test) jumps in before all of it; compared with VICE's KERNAL 901227-03 and BASIC 901226-01, disassembled:

| KERNAL / BASIC step | KICK64 |
| --- | --- |
| `STX $D016` (X = 5) | none: CINT's VIC table sets $D016 |
| IOINIT (CIAs, the timers, the IEC lines, $D418 = 0, R6510) | IOINIT |
| RAMTAS: pages 0, 2, 3 cleared ($0002-$03FF), TAPE1 = $033C, the RAM test from $0400, MEMSTR = $0800, MEMSIZ = $A000, HIBASE = 4 | the same stores, without the test (about 1.5 s); the test keeps every byte, leaves only STAL ($C1-$C2) at $A000, which LOAD and SAVE set before use |
| RESTOR, CINT (screen, VIC, PAL/NTSC, the jiffy timer) | RESTOR, CINT; again before the program (`leave`) |
| BASIC: INITV ($0300-$030B), INITCZ (CHRGET, the RND seed, TXTTAB, MEMSIZ, FRETOP, $01FC-$01FD) | INITV, INITCZ |
| INITMS: the banner, then NEW (a 0 link at $0801, VARTAB) and CLR (TXTPTR, DATPTR, ARYTAB, STREND, TEMPPT, CLALL) | NEW's stores, then RUNC (the same CLR); no banner |
| the stack at $FB, READY | its own screen; to the program with the stack at $FA (as CLR leaves it) |
| (the reset line: the SIDs and the REU cleared) | the tests' writes undone before the program (`hw_reset`): $D400, $D420, $D500 all 0, the REU's registers as at its reset |

Also before the program: STATUS 0 (the probes of absent drives leave 128). Left as KICK64 leaves them: the IEC CLK line released (IOINIT holds it until the first transfer), the open-file table's unused bytes, the pointer's shape at $3FC0. JiffyDOS: VICE ships no JiffyDOS KERNAL, and the user's copy could not be read here; KICK64 calls the KERNAL's own IOINIT, RESTOR and CINT, so JiffyDOS's versions of them run.

**No LISTEN while a drive holds DATA.** A 1541 holds DATA low from its reset until its RAM test and checksum are done (about 1.5 s); a LISTEN then makes the KERNAL wait for ever (its ATN acknowledge holds DATA for good). So KICK64 sends no LISTEN or OPEN while DATA is held (`bus_busy`, in `there` and `st_open`): the drive is not there yet, probed again 1/4 s later. (A 1581 holds nothing but answers ATN only when ready: KICK64 waits in the KERNAL for about 2 s.)

| Key | |
| --- | --- |
| RETURN, SPACE | boot now (after an error: try again) |
| 8 9 0 | KICK64: the floppy in drive 8, 9, 10 started ([the menu](#the-menu)); else, and KICK128's 8 9 0 1, as the next line |
| F1 F3 F5 F7 | drive 8, 9, 10, 11 chosen (the countdown stops) |
| D | the drive's programs (PRG), cursor keys, RETURN loads and RUNs one (`,1`), RUN/STOP back |
| I | INFO from the drive |
| B, RUN/STOP | plain BASIC |
| S | STAY on or off (below) |
| 1-7, the cursor keys | a line of [the menu](#the-menu), C64 OS among them |
| E | the REU's blocks |
| RUN/STOP or C= held at power-on | plain BASIC at once |
| any other, or the mouse moved | the countdown stops: `PRESS RETURN TO BOOT` |

**The mouse** (KICK64 and KICK128): a 1351 in port 1 (`common/ports.inc`, proportional): the pointer (sprite 7, at $3FC0) once it moves, and moving it stops the countdown as a key does. **Buttons look like buttons, text like text**: what can be clicked is a button ([GUI.md](GUI.md), `COL_BTN`, a space each side, its key in `COL_KEY`, lit `COL_ON` while pressed): each drive's ` DRIVE 8 ` (its key digit; the chosen one `COL_SEL`) and the button bar, ` RETURN BOOT `, ` DIR `, ` INFO `, ` BASIC `, ` STAY ` (`COL_ON` when on); the rest is plain text on the paper. A click on a drive's row chooses it, on a button is its key; in the directory a click on a name runs it, ` RUN/STOP BACK ` goes back. A joystick in port 1 moves no POT line, so its fire is no click.

**The REU's EBR**, rows 17-21, read only (`common/reulist.inc`, `common/reufree.inc`, the EBR's copy at $C900): `EBR  XDOS 25K, 444K FREE` (or `NO XDOS PARTITION, ...`; `NONE` on a fresh REU), then the blocks kept, two a row, `CACHE 21K  FX 2K` (the name cut to 9). No REU: no row. Not on KICK128's C128 screen (its C64 MODE has it).

<a id="the-menu"></a>
**The menu** (0.86, `cart/kickmenu.inc`; the user, 2026-12-29: "kick should present a nice menu of choices to boot, so i can do it with one key", "like different OSs and stuff", "could actually be also read from some file(s) somewhere"). Every drive there is looked at once, the chosen one first, and what it can start becomes a line, **1 to 7: that line at once**. Cursor and RETURN too, or a click. **8 9 0**: the disk in floppy drive 8, 9 or 10, at once: its line shows that key instead of its number (which works too); drive 11's keeps its number, 1 being the first line's. **The lit line is run64 when it was found** (the user), on any drive: installed first, then a run64 disk, then a file RUN64; else the chosen drive's first. After 2 seconds it starts by itself. Nothing to light: the menu waits.

- **Lines, in this order on a drive**: `KICK.MNU`'s; `RUN64 DISK` (its boot sector: RUN64's work done here, `common/runboot.inc`; nothing else is looked for then); `RUN64 INSTALLED` (`BOOT64`); a C128 boot block's program, by name; `RUN64`; `C64 OS`; `GEOS` (as `LOAD"GEOS",8,1`); with none of these `THE FIRST PROGRAM`. Numbers do not change while drives are still being looked at.
- **Your own lines**: a text file `KICK.MNU` at the root of a drive with folders, the first found:

      ; a comment
      MY GAMES=//GAMES/:MENU
      THE ASSEMBLER=TASM,8,1

  `TEXT=FILE`, then the drive and the `,1` if needed, as after LOAD. A PC's or Mac's text is fine.
- **The drives**, two by two: the type (`common/drive_id.inc`) and below it the disk's label, or `NO DISK`. F1 F3 F5 F7 (8 9 0 too, where they start nothing), or a click: that drive chosen and looked at again, as after another disk is put in. E: the REU's blocks (they were always shown before).
- **A file is only offered when it can be loaded**: it opens and its first byte comes. A drive with folders answers `00` for a folder's name too, so a folder `RUN64`, or a folder first in the directory, was offered, and LOAD said `?FILE NOT FOUND` (the user, 2026-12-29).
- **An empty 1541 or 1571** is asked once, quietly: its retries set to one and the head's bump off (`$6A`), then `I0`; `21` or `74` is no disk. In VICE about a second, the motor on, the head not moved; before, two rounds of bumps. A disk whose label track cannot be read at all looks the same: its drive's key asks the usual way.

<a id="installed-on-a-big-drive"></a>
**Installed on a big drive** (0.84; the user: "KICK64 should find the installed run64 on a big drive and offer it as a boot option. c64os too"). Each drive there is looked at once (`look`, again when its key is pressed): the starter `BOOT64` ([INSTALL.md](INSTALL.md)) and C64 OS's booter `C64OS`. What is found becomes lines of the menu.

- **How it looks**: `G-P` first (a partition's type: CMD's, sd2iec, the Ultimate's; nothing on the drive changed), then `//:BOOT64` and `//:C64OS` opened. A drive that refuses `G-P` gets `CD//`; if it takes that (VICE's CMD image, whose `//:NAME` does not work) the names alone, and it is then in its root. A 1541 or 1581 refuses both at once, its motor off.
- **The partition is left as it is** (no `CP`): a CMD device and the Ultimate start in their default one. run64 in another partition is not found.
- **Booting** is LOAD and RUN as typed (`plain`): in VICE KEEP, HOME, the vectors, the nucleus and the library were the same bytes as after `LOAD"BOOT64",10` and RUN by hand.
- **C64 OS**, from its [User's Guide](https://c64os.com/c64os/usersguide/configuration): `LOAD"1//:C64OS",10` and RUN; the booter is at the partition's root and may be started from any current folder. Not offered on **the Ultimate's IEC drive**: its author says it does not run from it ([2023, firmware 3.10a](https://c64os.com/post/softwareiecgap); no later word found). Tried here only with a stand-in file of that name. A renamed booter is not found.

**Turning itself off.** The ROM is off from its first instructions. Before the program starts, a 26-byte wipe in BASIC's input buffer ($0230) clears $8000-$9FFF (with STAY: from $802A), then goes to the launcher (tape buffer, as RUN64), a 72-byte loader (tape buffer: LOAD, then RUN as typed) or, for plain BASIC, the KERNAL's own reset (its banner, JiffyDOS's as usual). **Which resets bring it back** (without STAY): VICE's reset (the reset line) clears the Magic Desk's register, so the ROM is on again; `SYS 64738`, a program's reset (`JMP (RESETV)`) and RUN/STOP + RESTORE do not touch it: plain BASIC. The U64's reset keeps the ROM off (only a power cycle brought it back): hence STAY.

**STAY** (S, the STAY button; default on). Handing over, KICK64 leaves its first 42 bytes in the RAM at $8000: the header (`CBM80`, warm `NMI_STOP`: RESTORE as without a cartridge) and a stub. The ROM's bytes there are the same: the stub's `LDA #0 : STA $DE00` switches the ROM in, and the next instruction is then the ROM's `JMP cold`. So any reset that leaves the ROM off finds `CBM80` and comes back. Only the stub's JMP differs: to `cs_none` (no ROM came in: the mark cleared, the KERNAL's reset). B with STAY goes to BASIC by the KERNAL's reset after its cartridge test (`cs_basic`, the jump table, `JMP (BCOLDV)`). The header and the stub are one source, `common/cartstub.inc` (`cart_hdr`, `cart_stub`), assembled into the ROM and into every copy, so a copy is the ROM's bytes. Staying, the wipe also sets **`KD_KICK`** (bit 6 of KEEP_DRIVE, sys.inc; cleared otherwise; KEEP valid only): the stub is there. **A program that writes $8000-$8029 takes STAY away** (a reset then gives plain BASIC): in VICE BASIC, INFO and small programs keep it, txed64 does not. **Bench keeps it** (0.70; Bench uses $8000 for its boot already): it runs around it ($7400-$7FFF, $8030-$9CFF) and with `KD_KICK` writes the stub back at its start and before every program and its way out (`cs_put`, [MINIBENCH.md](MINIBENCH.md#booting-a-program)). `KD_KICK` is state, not a preference: `bb_write` never saves it. Not staying where there is no cartridge (a write under $8000 shows RAM: KICK128's C64 MODE): no button, the wipe as before. The choice: `KD_NOSTAY` (bit 5 of KEEP_DRIVE, [PREFERENCES.md](PREFERENCES.md), PREFS's KICK64 AT RESETS): KEEP's when valid, else the boot sector's, else on; S on the screen wins and goes into KEEP. No detector of ours reads `CBM80` (INFO, SYSINFO: none; `sidfind.inc` still writes $80 after its $DE00 test).

A hardware reset starts it again. Memory while it runs: $8000-$9FFF (its copy), $F7-$FE, $0230-$0249, the tape buffer, $C000-$CBF4 (the directory, the EBR's copy, the drives' lines, its variables from $CA80, filled with $FF at the start; left as they are, free RAM); KEEP only on the run64 path. **A SID test at $DE00 would switch it on again** (any write there without bit 7): `common/sidfind.inc` writes $80 to $DE00 after a test there (INFO, SYSINFO, MIDIPLAY, KLANG). A program of others writing $DE00 can still do it.

**Size**: two banks of 8 KB since 0.86. The first runs at $8000; the second (the menu, 3 KB at most: KICK128 carries it too) is copied to $6000 at the start. About 1 KB free in the first, 100 bytes in the second. A run64 disk whose shell (KEEP's) is not on it: the same lines as RUN64's under KICK64's, then the disk's own shell, or READY (after the wipe). Its screen still names KEEP's shell under BOOT.

**`make DEV=1`**: KICK64 with the [crash dump](XDOS.md#the-crash-dump-development-builds-only): a third 8 KB bank (`cart/kick64d.s`, the `.crt` 24 KB) takes it at reset before the KERNAL's work; cold's 13 bytes go there and back (NOPs without it: KICK128's copy), and a run64 disk boots by its RUN64, which saves it. The release build is as before.

**On the U64**: `U64_HOST=... make u64` copies `kick64.crt` by FTP to `/flash/carts` (`U64_CRT_DIR`); then F2, *C64 and Cartridge Settings*, *Cartridge*: `kick64.crt`, and a reset. Once: the REST API `POST /v1/runners:run_crt` ([below](#sending-a-crt-over-the-network)) runs it until the next reboot.

As an **external** cartridge on a C128, the .crt works as it is: the 128 sees a C64 cartridge and starts in C64 mode (KICK64 says "C128 IN C64 MODE"). For C128 mode, KICK128 (below).

### An idea: what was booted last

(The user, 2026-12-29: "kick could remember few recent disk images or programs booted".) Not built. The last four or so, under the found lines, a key each: `FALCON.D64`, `KLING`.

- **Who writes them**: those who boot: Bench's B, CLI's BOOT, KICK64 itself. The name with its whole path and the drive; the newest first, one twice only once.
- **Where**: a file `KICK.REC` beside `KICK.MNU` on the big drive (a cartridge can not write itself; the REU is empty after a power-off). `KICK.MNU` stays the user's own. No big drive: no list.
- **An image** has to be put in the Ultimate's drive first, as Bench's B does: KICK64 talks to the Ultimate already, but the mounting is not in it. A program: loaded by its path.
- **The lit line stays run64**; what is no longer there says so and goes from the list.

## KICK128, KICK64 as a C128 function ROM (built)

`make kick128`: `cart/kick128.s` → `build/kick128.bin` (32 KB, $8000-$FFFF) and `build/kick128.crt` (a C128 .crt: "C128 CARTRIDGE", generic, two 16 KB chips; `tools/crt.py ... c128`, the same bytes as VICE's `cartconv -t c128`). Inside: a 133-byte front at $8000 (the function ROM's header: `CBM` at $8007, ID 2 at $8006), `build/kick64.bin` unchanged at $8100, its second bank after it, then `cart/kick64.s` built with `C128` at $AD80 (4.4 KB; its variables at $1300), interrupt vectors at $BFFA and $FFFA; nothing else in the top 16 KB (no `CBM` at $C007).

**How the 128 calls it** (read from its KERNAL, 318020-05). At reset, after the C64-cartridge check, it looks at $8000 and $C000 of the external, then the internal function ROM and keeps each ID in `PAT` ($0AC1-$0AC4). ID 1 is called there and then, before IOINIT, the screen and the C=/RUN/STOP checks; every ID not 0 is called again by `PHOENIX` at the end of BASIC 7's cold start, just before the disk's boot sector. KICK128's ID 2 is called once, by PHOENIX: C= held still gives the 128's own C64 mode, RUN/STOP its monitor, and the screen (40 or 80 columns) is ready. The call is `JSRFAR`'s RTI with the ROM's bank at $8000-$FFFF, which may enable interrupts: the vectors answer one by setting I.

**What it does** (2026-12-13, the user: "just boot into c128 mode from kick128 (but present c64 mode as an option)"). The KERNAL back at $C000, then **KICK64's screen in C128 mode** (40 columns, the VIC): MACHINE (C128, PAL or NTSC, 80 COLUMNS when started on the VDC), drives 8-11, what it boots and the 2 s countdown; the mouse as KICK64's (sprite 7 at $0FC0). It boots **CLI128**, or IMON128 when KEEP's shell is imon (Bench has no C128 build), when the drive has it: RUN64's work (`runboot.inc`: KEEP, the boot sector's preferences on a run64 disk, the colours), the launcher from the tape buffer, BASIC 7 RUNs it. Without it: the disk's own C128 boot.

| Key (C128 mode) | |
| --- | --- |
| RETURN, SPACE | boot now |
| 8 9 0 1, F1 F3 F5 F7, D | as KICK64's (D runs a program in C128 mode) |
| **C** (the C64 MODE button) | C64 mode: KICK64 to RAM bank 0 (its first bank to $8000, its second to $6000), `C64MODE` ($FF4D); KICK64 runs as from a cartridge (as KICK128 did before) |
| **K** | the disk's own C128 boot (back to PHOENIX, which boots it: ours `BOOTING RUN64...`, into C64 mode and Bench) |
| B, RUN/STOP | BASIC 7's READY (its warm start), no boot |
| ALT held at reset | K at once |

File names in the ROM are read through the KERNAL's bank 12 (internal) or 13 (external: `SETBNK`); the stack is kept for PHOENIX (K returns to it). No INFO (a C64 program).

**Why ALT** (held at reset: the 128's own boot at once). C= at reset is the 128's GO64 and RUN/STOP its monitor; NO SCROLL held at power-on sets the editor's pause; 40/80 is a latching switch; HELP and ESC put keys in the buffer. ALT is a shift key and nothing else (row K2 of $D02F, bit 0 of $DC01; checked with the row off too, so a joystick in port 1 is not ALT).

**Fitting it.** A real 128: the internal function ROM socket (U36 on the flat 128) takes a 27256 EPROM with `kick128.bin` (a 27128 with its first 16 KB also works: it mirrors at $C000, and the ALT path then skips the mirror's second call). As an external function ROM: a C128 cartridge board with the 32 KB at $8000-$FFFF, or the U2+ with `kick128.crt` if its firmware takes C128 cartridges (untried); the U64 is a C64 only. VICE: `x128 -intfrom build/kick128.bin -intfunc 1` (internal), `-cartfrom build/kick128.bin` or `-cartcrt build/kick128.crt` (external).

**Seen in VICE 3.10 x128** (the .d81 on a true 1581; `-intfrom ... -intfunc 1` and `-cartcrt build/kick128.crt`): the screen, then CLI128 (2 s); C (key and click) KICK64's screen and UBENCH (it finds the big drives too; the C128 screen does not: BOOT64 and C64 OS are C64 programs); K `BOOTING RUN64...`; B READY; D the directory; the fake mouse (`rp_v`, a JMP in RAM the tests point elsewhere): DIR, BACK, drive 9 and 8, C64 MODE by clicks, a fire with no POT change ignored. PREFS128's SAVE, KEEP cleared, a reset: IMON128 as saved.

## What the Ultimate emulates

From the Ultimate's documentation ([Cartridges](https://1541u-documentation.readthedocs.io/en/latest/howto/cartridges.html)). It takes VICE's .crt format; the header's hardware type says which cartridge it is.

| Type (.crt number) | Size, window | Writable | U64, U2+ | For us |
| --- | --- | --- | --- | --- |
| Normal (0): 8 KB, 16 KB, Ultimax | ROML $8000; ROMH $A000 (or $E000) | no | yes | too small: xdos64 + BENCH is 18.3 KB |
| Ocean type 1 (5) | 8 KB banks at $8000, up to 512 KB; bank at $DE00 | no | yes | read-only; no way to switch it off |
| Magic Desk (19) | 8 KB banks at $8000; bank at $DE00, bit 7 switches it off | no | yes | read-only, but copy-and-off fits it exactly |
| EasyFlash (32) | 64 banks of 16 KB (ROML + ROMH), 1 MB flash; bank $DE00, mode $DE02; 256 bytes RAM at $DF00 | yes (see Saving) | yes | **the choice** |
| GMod2 (60) | 512 KB flash, 8 KB banks; a 2 KB serial EEPROM | EEPROM | U2+ and U64 only | the EEPROM looks made for settings, but the Ultimate does not keep it unless the .crt already holds it |

**EasyFlash and our I/O.** EasyFlash uses $DE00-$DFFF, as do the REU ($DF00) and the Ultimate's command interface ($DF1C-$DF1F). The Ultimate (firmware 3.10 and later) turns off what conflicts with the chosen cartridge: with a plain EasyFlash, the **REU, the command interface and the sampler are off**. That would take away Minibench's REU copy, MIDIPLAY's cache, CLI's REU part, xdos64's REU code, the Ultimate's mounting, ALARM CLOCK's time and SEND. The documentation names a sub-type for this (the .crt header's byte $1A = 1): **an REU-aware EasyFlash** that leaves $DF00-$DF1F free. Whether the REU and the command interface both stay on with it, on the user's firmware, must be tried first.

**The second SID at $DE00.** `common/sidfind.inc` (every program that looks for SIDs) tries $DE00-$DEE0 too (not in KICK64: `SID_NOCART`). Writing $DE00-$DE1F there with an EasyFlash in the port switches its bank ($DE00) and mode ($DE02). A write to $DE02 can switch the ROM on again over $8000-$BFFF while a program runs from there. So with a cartridge, the test at $DE00 must be skipped (a capability bit: "a cartridge is there"), and the U64's second SID must not be set to $DE00.

**A real cartridge in the U64's port** and the emulated one: the documentation says nothing. To find out.

## Sending a .crt over the network

`make u64` copies the disks by FTP (`tools/u64run.py --ftp-only`; every disk); `make u64-run` mounts the main .d81 through the REST API and types the LOAD; `--socket` uses the DMA service on TCP port 64 (`RUN_IMG`, $FF0B). For a cartridge:

- **REST API** (firmware 3.11 and later, [API calls](https://1541u-documentation.readthedocs.io/en/latest/api/api_calls.html)): `POST /v1/runners:run_crt` with the .crt as the request's body. The machine resets with the cartridge on; the Ultimate's settings are not changed, so it is gone after a reboot. `PUT /v1/runners:run_crt?file=...` does the same for a .crt already on the Ultimate. The password goes in `X-Password`, as `u64run.py` already sends it. So `make u64-crt` is a few lines in `u64run.py`.
- **The DMA service** (port 64): the firmware's source seems to have a `RUN_CRT` command beside `RUN_IMG`, but the documentation does not list it. To check; REST is enough.
- **For good:** copied by FTP to `/flash/carts`, then chosen in the menu (F2, *C64 and Cartridge Settings*, *Cartridge*): started at every power-on. `PUT /v1/machine:reboot` puts the chosen cartridge back after a `run_crt`.
- The DMA load ("Run" on a PRG from the menu, socket `DMARUN`) turns the configured cartridge off while it loads, the documentation says. Our way, mounting and typing LOAD, does not use it; `--socket`'s `RUN_IMG` may. To keep in mind.

## The memory map

While its ROM is mapped, a cartridge's area reads as ROM: in 16 KB mode, $8000-$9FFF (ROML) and $A000-$BFFF (ROMH, in BASIC's place). We use that RAM ([MEMORY.md](MEMORY.md#named-areas)):

| Area | Ours now |
| --- | --- |
| $0801-$9FFF, the TPA | every program; txed64 moves its editor to $7400-$9FFF (`apps/txed64/txed64.cfg`, HI) |
| $A000-$BFFF, UNDERBASIC | txed64's file chooser (`CHCODE`, UB), MIDIPLAY's instrument library at $A600 |
| $C000-$CBFF, EDITOR | txed64's variables, MIDIPLAY's |
| $CC00-$CFFF, CORE and NUCLEUS | xdos64: the exchange area, the stub and the turbo guard's entries ($CDFE-$CEFF), the nucleus and launcher ($CF00) |
| $E000-$EF7B, UNDERKERNAL | xdos64's library and sound driver ([XDOS.md](XDOS.md#memory)) |
| $0110-$013E, KEEP; $0334-$03FB, LAUNCH | the shells' data and launcher |

**Copy to RAM, then off.** The cartridge copies a program into RAM and switches its ROM off ($DE02 = $04 on an EasyFlash), so programs see the machine as they do now and nothing in the table moves. Two things make this easy:

- **A write to the ROM's area goes to the RAM under it**, as for BASIC's and the KERNAL's ROMs. So a part can be copied from the cartridge's $8000-$BFFF to the same addresses (txed64's editor, the chooser under BASIC), or under the KERNAL, with no second step.
- The programs already move their parts at their start (txed64's STARTUP, Minibench's font). So the cartridge copies **the PRG file as it is**, to its load address, and sets the end ($AE-$AF) as the KERNAL's LOAD does. The launcher then goes on as after a LOAD.

**What must stay resident: the stub.** The code that switches banks cannot run from the banks: switching changes the code under it. So a copy loop must be in RAM: set the bank, map ROML/ROMH, copy, go on to the next bank at $C000, switch the ROM off, return. About 40 bytes, with interrupts off while the ROM is in. Where it could live:

| Place | Room | For it | Against |
| --- | --- | --- | --- |
| CORE, the stub's page | 19 bytes left (the turbo guard took the rest) | protected like the core; next to the stub that already switches ROMs | too small now; only with xdos64 there |
| the nucleus ($CF00 page) | a few bytes free | already the launcher's second home | full |
| LAUNCH ($0334) | none left | where the launcher runs without xdos64 | full (186 bytes of launcher, the rest the tape buffer's) |
| the EasyFlash's own RAM ($DF00-$DFFF) | 256 bytes | outside the 64 KB; no program writes it | the REU's and the command interface's registers are there; with the REU-aware sub-type only $DF20-$DFFF, if that is how the Ultimate maps it (to test) |

CORE was the likeliest, but its stub page is full now: the EasyFlash's own RAM, or room made under the KERNAL (called through the stub), is what is left.

**The cartridge as a drive.** The launcher loads by drive and name (KEEP: the program's drive, the shell's drive). The cartridge can be one more "drive": a number that no real drive uses (0, or 31), and a small directory in bank 0: each file's name, its bank and offset, its length, its load address. The launcher's LOAD becomes "from the cartridge" when the drive is that number. The launcher is the same bytes in every shell, so this changes `common/launcher.inc` once, with its version (`LAUNCH_VERSION`). Programs that load their own files (MIDIPLAY's `GM.IN64`, KLING's tables) use the KERNAL's LOAD: xdos64 hooks the LOAD vector already, for the turbo guard ([XDOS.md](XDOS.md#the-turbo)), and the same hook could take a name from the cartridge. Read only: SAVE and OPEN for writing still go to a disk.

## What would go on it

The sizes from [SIZES.md](SIZES.md), and `build/` for what it does not list (2026-12-12; XDOS64 as of 0.29):

| Part | Bytes |
| --- | ---: |
| the boot code, the directory, the stub's copy | about 1 KB |
| XDOS64, the core | 14527 |
| UBENCH, Minibench (or BENCH, MB64) | 14152 (13567, 11491) |
| IMON, CLI | 1586, 5664 |
| KLING | 21681 |
| MIDIPLAY | 17852 |
| KLANG | 19465 |
| TXED64 | 13664 |
| CHOOSE, INFO, ALARM CLOCK | 4377, 3446, 5852 |
| GM.IN64, the instruments | 5965 |
| the `.SN64` tables, the `.APP` and `.R64` files | under 10 KB |
| the demos, CHECKLIST, ISHOWSPEED, the MIDI pieces | about 120 KB |
| **all 46 files in `build/`** | **about 266 KB** |

An EasyFlash takes all of it four times over. Files can be packed one after another across banks (the stub goes on to the next bank when it reaches $C000), or start on bank boundaries, which wastes about 8 KB a file on average but makes a file easy to replace. The disk stays for the user's documents (the songs, the texts, the .MID files) and for the settings.

**Without bank switching** (a plain 16 KB cartridge): xdos64 with imon (6.4 KB), or Minibench alone. Not worth a cartridge.

## From reset

An EasyFlash starts in Ultimax mode: bank 0's ROMH is at $E000-$FFFF, so the cartridge's reset vector runs first. The usual way:

1. The boot code (a page at the top of bank 0) checks whether a key is held to skip the cartridge (then it switches itself off and jumps into the KERNAL's reset: plain BASIC, JiffyDOS as usual).
2. It maps bank 0 in 16 KB mode, where the `CBM80` signature is at $8004, and jumps to the KERNAL's reset. The KERNAL finds the signature and calls the cartridge's start. The cartridge then does what the KERNAL would have done (IOINIT, RAMTAS, RESTOR, CINT, BASIC's start), so JiffyDOS is set up as without the cartridge.
3. It copies xdos64 in and runs it as from the disk: the core in place, the stub in CORE, the machine's tests.
4. **KEEP survives the reset** (RAMTAS clears pages 0, 2 and 3, not page 1, [SHELL.md](SHELL.md)). If KEEP is valid (`SH`), the shell to return to is brought back. Otherwise Minibench (or the shell chosen) is copied in and RUN.
5. The ROM is switched off; from here on, the machine is as after a boot from disk.

A reset turns the EasyFlash back to Ultimax mode, so **every reset goes through the cartridge**. Two gains for xdos64's open questions ([XDOS.md](XDOS.md#to-settle)): the core brought back after a program destroyed it is just a reset, or a copy from the flash, with no disk. And a cold start needs no disk at all.

## Saving settings (.CFG) to the flash

Possible, but it is the weakest part.

- **How:** an EasyFlash is written through EAPI, a driver for its flash chips that is kept in the cartridge (by habit at $B800 in bank 0, about 768 bytes) and copied to RAM to run. Flash is erased in 64 KB sectors (8 banks of ROML or of ROMH), and a write can only turn bits from 1 to 0. So a 100-byte .CFG cannot be rewritten in place. It needs a sector of its own, written as a log: each save appends a new copy in the erased space, the last one counts, and the sector is erased only when it is full.
- **Power off during an erase** loses everything in that sector. Two sectors used in turn avoid it, at 128 KB of the 1 MB.
- **Wear:** about 100,000 erases a sector. Not a concern with a log.
- **On the Ultimate, writes are kept only in its memory.** They are lost at power off unless the user saves the cartridge by hand from the menu (F5, *C64 Machine*, *Save Cartridge*, which writes a new .crt). So a setting saved to the "flash" on the U64 does not survive power off by itself. The disk (the Ultimate's SD card, through its drive) does.
- **In VICE**, the writes go back to the .crt only with `-easyflashcrtwrite` (on exit or detach).
- **EAPI takes 768 bytes of RAM** while it runs, and the flash must not be read during a write. That is fine for a save, but it is one more thing a program would have to make room for.

**So:** keep .CFG files on disk, as now. Flash settings are worth it only on a real EasyFlash on a C64 without a disk, and could come later, from the same code.

## A first step

**`run64.crt`: the boot alone.** An EasyFlash .crt that, at reset, puts xdos64 in place and starts Minibench (UBENCH), copied from the flash; everything else comes from the disk as now. No change to the launcher. It tests the hard parts first:

- the boot path (Ultimax, `CBM80`, the KERNAL's set-up done by hand, JiffyDOS still there);
- the copy-and-off stub, and PRGs copied to their load addresses;
- KEEP through a reset: a shell brought back by a reset;
- **on the U64: whether the REU and the command interface stay on** with the REU-aware sub-type (INFO's report says it at once).

Built by a new `make crt` (ca65 for the boot code; a small `tools/crt.py` to write the .crt, header byte $1A = 1, rather than VICE's `cartconv`, which may not set the sub-type). Tried in VICE with `x64sc -cartcrt build/run64.crt` and the .d81 on drive 8, an REU on. On the U64, with a `make u64-crt` that posts it to `/v1/runners:run_crt`. Then the time from reset to Minibench, against the disk's boot (TO TEST, on the hardware).

**Then**, if it is worth it: the cartridge as a drive in the launcher (the directory, `LAUNCH_VERSION` + 1), all the apps on it, the second SID's test made to skip $DE00, and the LOAD hook for the apps' own files.

## Open questions for the user

1. **For which machine?** Only the U64 (an emulated .crt, sent over the network), or also a real EasyFlash on a stock C64, where the gain is biggest (a 1541) but there is no REU and no Ultimate?
2. **On at every reset**, run64 as the machine's start (a key held to skip it), or a cartridge chosen from the menu when wanted?
3. **What goes on it:** everything (about 266 KB), or the core, the shells and the sound apps only, with the demos on disk?
4. **Settings:** on disk, as proposed, or also in the flash, with the U64's manual *Save Cartridge* to keep them?
5. **The REU and the command interface beside an EasyFlash** on your firmware: can you try an EasyFlash .crt and look at INFO (and the F4 *System Info*) once there is one to try?
6. **The second SID:** which address is it set to on your U64? $DE00 cannot be used with a cartridge.
7. Is it worth doing before the other open items ([UNSETTLED.md](UNSETTLED.md)), given that with the REU, coming back to the shell is already instant?
