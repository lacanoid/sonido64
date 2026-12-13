# run64 on a cartridge (a study)

The user (2026-12-12): some or all of run64 could go on a cartridge "at some point", and "it could give it some real boost". This page is a study for that decision: what the Ultimate can do, what it means for our memory map, what would go on it, and a first step. Nothing here is built. The open item is in [UNSETTLED.md](UNSETTLED.md).

**In short:** an **EasyFlash** image (.crt), whose code **copies what is asked for into RAM and switches itself off**, keeps today's memory map as it is. Everything we build is about 266 KB, a quarter of an EasyFlash's 1 MB. The cartridge needs only a small copy stub resident, about 40 bytes, which fits in CORE's free bytes. The boost is real for a cold start and for every program not yet in the REU: a copy from the cartridge takes about 0.2 s for 20 KB, against seconds from the serial bus. With an REU, coming back to the shell is already instant, so the gain there is small. Saving settings to the flash is possible but weak on the Ultimate (below), so .CFG files should stay on disk.

## What the Ultimate emulates

From the Ultimate's documentation ([Cartridges](https://1541u-documentation.readthedocs.io/en/latest/howto/cartridges.html)). It takes VICE's .crt format; the header's hardware type says which cartridge it is.

| Type (.crt number) | Size, window | Writable | U64, U2+ | For us |
| --- | --- | --- | --- | --- |
| Normal (0): 8 KB, 16 KB, Ultimax | ROML $8000; ROMH $A000 (or $E000) | no | yes | too small: xdos64 + BENCH is 18.3 KB |
| Ocean type 1 (5) | 8 KB banks at $8000, up to 512 KB; bank at $DE00 | no | yes | read-only; no way to switch it off |
| Magic Desk (19) | 8 KB banks at $8000; bank at $DE00, bit 7 switches it off | no | yes | read-only, but copy-and-off fits it exactly |
| EasyFlash (32) | 64 banks of 16 KB (ROML + ROMH), 1 MB flash; bank $DE00, mode $DE02; 256 bytes RAM at $DF00 | yes (see Saving) | yes | **the choice** |
| GMod2 (60) | 512 KB flash, 8 KB banks; a 2 KB serial EEPROM | EEPROM | U2+ and U64 only | the EEPROM looks made for settings, but the Ultimate does not keep it unless the .crt already holds it |

**EasyFlash and our I/O.** EasyFlash uses $DE00-$DFFF, as do the REU ($DF00) and the Ultimate's command interface ($DF1C-$DF1F). The Ultimate (firmware 3.10 and later) turns off what conflicts with the chosen cartridge: with a plain EasyFlash, the **REU, the command interface and the sampler are off**. That would take away Minibench's REU copy, MIDIPLAY's cache, amon's REU part, drive U, CLOCK's time and SEND. The documentation names a sub-type for this (the .crt header's byte $1A = 1): **an REU-aware EasyFlash** that leaves $DF00-$DF1F free. Whether the REU and the command interface both stay on with it, on the user's firmware (before 3.15), must be tried first.

**The second SID at $DE00.** `common/sidfind.inc` (MIDIPLAY, KLANG, INFO) looks for a second SID at $D420, $D500 and then $DE00. Writing $DE00-$DE1F there with an EasyFlash in the port switches its bank ($DE00) and mode ($DE02). A write to $DE02 can switch the ROM on again over $8000-$BFFF while a program runs from there. So with a cartridge, the test at $DE00 must be skipped (a capability bit: "a cartridge is there"), and the U64's second SID must not be set to $DE00.

**A real cartridge in the U64's port** and the emulated one: the documentation says nothing. To find out.

## Sending a .crt over the network

`make u64` copies the disks by FTP (`tools/u64run.py --ftp-only`; the .d64, the .d81 and midi.d81); `make u64-run` mounts the .d64 through the REST API and types the LOAD; `--socket` uses the DMA service on TCP port 64 (`RUN_IMG`, $FF0B). For a cartridge:

- **REST API** (firmware 3.11 and later, [API calls](https://1541u-documentation.readthedocs.io/en/latest/api/api_calls.html)): `POST /v1/runners:run_crt` with the .crt as the request's body. The machine resets with the cartridge on; the Ultimate's settings are not changed, so it is gone after a reboot. `PUT /v1/runners:run_crt?file=...` does the same for a .crt already on the Ultimate. The password goes in `X-Password`, as `u64run.py` already sends it. So `make u64-crt` is a few lines in `u64run.py`.
- **The DMA service** (port 64): the firmware's source seems to have a `RUN_CRT` command beside `RUN_IMG`, but the documentation does not list it. To check; REST is enough.
- **For good:** copied by FTP to `/flash/carts`, then chosen in the menu (F2, *C64 and Cartridge Settings*, *Cartridge*): started at every power-on. `PUT /v1/machine:reboot` puts the chosen cartridge back after a `run_crt`.
- The DMA load ("Run" on a PRG from the menu, socket `DMARUN`) turns the configured cartridge off while it loads, the documentation says. Our way, mounting and typing LOAD, does not use it; `--socket`'s `RUN_IMG` may. To keep in mind.

## The memory map

While its ROM is mapped, a cartridge's area reads as ROM: in 16 KB mode, $8000-$9FFF (ROML) and $A000-$BFFF (ROMH, in BASIC's place). We use that RAM ([MEMORY.md](MEMORY.md#named-areas)):

| Area | Ours now |
| --- | --- |
| $0801-$9FFF, the TPA | every program; txed64 moves its editor to $7400-$9FFF (`txed/txed64.cfg`, HI) |
| $A000-$BFFF, UNDERBASIC | txed64's file chooser (`CHCODE`, UB), MIDIPLAY's instrument library at $A600 (at $AA00 until 2026-12-13) |
| $C000-$CBFF, EDITOR | txed64's variables, MIDIPLAY's |
| $CC00-$CFFF, CORE and NUCLEUS | xdos64: the exchange area, the stub ($CDFE-$CE7C), the nucleus and launcher ($CF00) |
| $E000-$E6AF, UNDERKERNAL | xdos64's library and sound driver |
| $0110-$013E, KEEP; $0334-$03FB, LAUNCH | the shells' data and launcher |

**Copy to RAM, then off.** The cartridge copies a program into RAM and switches its ROM off ($DE02 = $04 on an EasyFlash), so programs see the machine as they do now and nothing in the table moves. Two things make this easy:

- **A write to the ROM's area goes to the RAM under it**, as for BASIC's and the KERNAL's ROMs. So a part can be copied from the cartridge's $8000-$BFFF to the same addresses (txed64's editor, the chooser under BASIC), or under the KERNAL, with no second step.
- The programs already move their parts at their start (txed64's STARTUP, Minibench's font). So the cartridge copies **the PRG file as it is**, to its load address, and sets the end ($AE-$AF) as the KERNAL's LOAD does. The launcher then goes on as after a LOAD.

**What must stay resident: the stub.** The code that switches banks cannot run from the banks: switching changes the code under it. So a copy loop must be in RAM: set the bank, map ROML/ROMH, copy, go on to the next bank at $C000, switch the ROM off, return. About 40 bytes, with interrupts off while the ROM is in. Where it could live:

| Place | Room | For it | Against |
| --- | --- | --- | --- |
| CORE, after xdos64's stub ($CE7D-$CEFF) | 131 bytes | protected like the core; next to the stub that already switches ROMs | only with xdos64 there; an unaware program can overwrite it (then a reset brings it back: below) |
| the nucleus ($CF00 page) | a few bytes free | already the launcher's second home | full |
| LAUNCH ($0334) | none left | where the launcher runs without xdos64 | full (205 bytes of launcher) |
| the EasyFlash's own RAM ($DF00-$DFFF) | 256 bytes | outside the 64 KB; no program writes it | the REU's and the command interface's registers are there; with the REU-aware sub-type only $DF20-$DFFF, if that is how the Ultimate maps it (to test) |

CORE is the likeliest: xdos64 copies the stub there from the cartridge at the start, like the rest of the core.

**The cartridge as a drive.** The launcher loads by drive and name (KEEP: the program's drive, the shell's drive). The cartridge can be one more "drive": a number that no real drive uses (0, or 31), and a small directory in bank 0: each file's name, its bank and offset, its length, its load address. The launcher's LOAD becomes "from the cartridge" when the drive is that number. The launcher is the same bytes in every shell, so this changes `common/launcher.inc` once, with its version (`LAUNCH_VERSION`). Programs that load their own files (MIDIPLAY's `GM.IN64`, Sonido64's tables) use the KERNAL's LOAD: xdos64's planned build with assigns hooks the LOAD vector ($0330, [XDOS.md](XDOS.md#builds-planned)), and the same hook could take a name from the cartridge. Read only: SAVE and OPEN for writing still go to a disk.

## What would go on it

The sizes from [SIZES.md](SIZES.md), and `build/` for what it does not list (2026-12-12):

| Part | Bytes |
| --- | ---: |
| the boot code, the directory, the stub's copy | about 1 KB |
| XDOS64, the core | 4790 |
| UBENCH, Minibench (or BENCH, MB64) | 14152 (13567, 11491) |
| IMON, AMON | 1586, 5664 |
| SONIDO64 | 21681 |
| MIDIPLAY | 17852 |
| KLANG | 19465 |
| TXED64 | 13664 |
| CHOOSE, INFO, CLOCK | 4377, 3446, 5852 |
| GM.IN64, the instruments | 6280 |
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
