# Devices

How our programs deal with the hardware and the drives: interrupts and timing, the machine, files and drives, the keyboard. Part of the [system abstractions](SYS.md).

## Interrupts and timing

- One raster IRQ per frame, below the text (line 250), which does the program's per-frame work and then goes on to the KERNAL's IRQ (`KEY`, $EA31: the clock, the keyboard, the cursor).
- Work that must run 50 times a second (KLING's sound driver) skips every sixth frame on NTSC (60 Hz).
- PAL or NTSC is found at start (the highest raster line) and shown where it matters.
- Several raster effects a frame (colour bars, a font or bitmap from a line on, the open border): a display list, `common/raster.inc` ([RASTER.md](RASTER.md)): one raster IRQ runs a list of WAIT, POKE, CALL ... entries, CIA 1's timer IRQ off meanwhile, the KERNAL's IRQ once a frame where the list says, all put back by `rs_stop`.

## The machine

- PAL or NTSC (above); the SID model where it matters (KLING: 6581 or 8580).
- An Ultimate's command interface (Ultimate 64, 1541 Ultimate II): $DF1D reads $C9 when it is enabled; the control target's GET_HWINFO names the product (a `6` anywhere in it: a U64, as "Ultimate 64", "ULTIMATE 64", "Ultimate 64-II"; else 11 letters or more: a cartridge; not said, a `$D031` that reads back: a U64; 0.74). `common/uci.inc` sends commands and reads the answers, with time-outs, so a missing or silent interface never hangs the program. Shown as `C64`, `64U`, `U2`, `ULT`.

## Files and drives

**The drive.** The one the program was loaded from (FA, $BA; 8 if lower), and the user can change it (Minibench's buttons 8-11).

**The error channel.** After every command, open, load and save, read channel 15. Anything but `00` is shown on the status line as the drive gives it (`62,FILE NOT FOUND,00,00`). After a failed load too: it stops the drive's LED flashing. Call CLALL before reading it (a CLOSE to a missing drive leaves its file open in the KERNAL's table). No drive: `NO DRIVE 9`.

**File names.** At most 16 characters; `" * , : = ? @` are refused (they mean something to the drive). Typed as in [GUI.md](GUI.md).

**File types and extensions.**

| Type | What | Extension |
| --- | --- | --- |
| PRG | binaries: programs, commands, applications, as usual | `.c64` preferred for C64 binaries (so a C128 one can be `.c128`); none for programs that must keep a plain name |
| SEQ | data files: text, exports, lists | as the format asks (`.txt`, `.s`, ...) |
| USR | user files: what the user makes and saves (a document, a table of effects) | by the program; **the default type for files a user saves** |

**No extension is added** to what the user types, as a rule: a text gets `.txt` (or any other) only when the user types it. Where a program's own data files should be told apart, the program adds its **extension** to a name typed without a dot: KLING's tables are `.SN64` (`.SON64` before V0.26; `GAME` is saved and loaded as `GAME.SN64`, a name with a dot is taken as typed, and a load that finds no `.SN64` file tries the bare name, so tables saved before still load; an old `NAME.SON64` loads by its whole name). KLING's export suggests `.S` (the file is assembler source).

**Extensions decide the type, and the type the application.** Ultimately a file's extension (with its CBM type) says what kind of file it is, and so which programs can open it: a shell asked to open a file looks its extension up and runs that program with the file's name as the argument (SHELL.md, Arguments). The table, to grow:

| Extension | CBM type | What | Opened with |
| --- | --- | --- | --- |
| `.C64`, none | PRG | a program | itself (run) |
| `.SN64` (`.SON64` before) | USR | a KLING table | KLING (Minibench's RETURN: `KLING "NAME",U`) |
| `.S` | SEQ | assembler source (KLING's export) | TXED64 |
| `.TXT`, none | USR, SEQ | text (the manual on the disk: `MANUAL.TXT` …) | TXED64 |
| `.D64`, `.D71`, `.D81`, `.DNP`, `.G64`, `.G71` | (on sd2iec, the Ultimate) | a disk image | gone into, or mounted |

Where it lives (a file on the boot disk, or built into the shells) and how a program gets the name it was asked to open (its first argument) are to settle; Minibench's RETURN on a non-program would then open it.

A USR file must be opened by its type (`NAME,U`); a load that does not know the type opens the name as it is first, then with `,U` when the drive answers 64, FILE TYPE MISMATCH (KLING does this).

A shell can then tell what matters: Minibench (and the file chooser) may hide files that are not important by type and extension (to settle: which, and a key to show them all). KLING's tables are USR files from V0.23 (PRG before, and those still load), named `.SON64` from V0.25, `.SN64` from V0.26. Program names stay as they are for now (`BENCH`, `KLING`).

**Loading.**

- A program or data file (PRG): LOAD to the address the program chooses (secondary 0), or to the address in the file.
- A text file (SEQ, USR): read through a channel, byte by byte, a line per carriage return ($0D).

**Saving.**

- A file that exists is replaced: scratch it first (`S:NAME`), check the error channel, and stop on an error (a write-protected disk answers there); then save. Not `@:`, which is unreliable on some drives.
- PRG: as SAVE does: the load address and the bytes.
- Text: each line's bytes and a carriage return.

**Text files.**

- PETSCII, lines ending in a carriage return ($0D).
- A $00 byte cannot be kept (BASIC lines end in one): it is dropped, and the user is told how many were.
- A line longer than the program can keep is cut at the limit, and the user is told.
- **ASCII conversion** (an option when loading and saving): letters swapped between ASCII and PETSCII cases (ASCII $41-$5A and $61-$7A against PETSCII $C1-$DA and $41-$5A), LF or CR LF line ends read as one line end and written as LF, other control characters kept as they are.

**Directories and disk images** (sd2iec, CMD HD / FD / RAMLink, the Ultimate's software IEC drive, VICE's host-folder drive):

- Into a directory: `CD:NAME`; back: `CD←` (CD and the left arrow); the root: `CD//`.
- Into a disk image on sd2iec: `CD:NAME.D64`, as a directory.
- On an Ultimate with the command interface, an image on its software IEC drive is mounted on drive 8 instead (GET_FATNAME, CHANGE_DIR, MOUNT_DISK): see [MINIBENCH.md](MINIBENCH.md).
- **Results to the developers**: `common/usave.inc` writes a file into the Ultimate's own file system, `/SD/RUN64/RESULTS/NAME-REL-nnn.EXT` (REL run64's release, set by hand in the file `RELEASE` and built in through `build/release.inc`, `RELEASE-0.58-001.CHK`, so that two releases' files never share a name; a new number each time; the folders made; an empty release: `NAME-nnn.EXT`; the build itself, the disk's name, goes into the records), through the command interface's DOS target 2; `tools/u64get.py` (`make u64get`, `make u64watch`) fetches it by FTP into build/results/. CHECKLIST's SEND uses it ([CHECKLIST.md](CHECKLIST.md#send-the-results-to-the-developers-without-copying-the-disk)).
- A file name with a path, `//:NAME`, loads from the root without changing the current directory (sd2iec, CMD; a 1541 ignores the path).

**The directory listing.** Read through a channel opened on `$` and parsed: a header (disk name, ID), one entry per file (blocks, name, type, flags), the blocks free. Minibench keeps up to 144 entries. It costs memory (23 bytes per entry, 3.3 KB for 144, and the code), so in other programs it is a build-time option: see the file chooser in [GUI.md](GUI.md).

## The U64's .cfg

The user, 2026-12-18: "add a .cfg file for the u64 used to start run64 disks". `make u64` puts one beside each disk in `/SD/RUN64`, the same name (`run64-main.cfg` for `run64-main.d81`), made by `tools/u64cfg.py` from one table (`make u64cfg`: `build/u64cfg/`).

- **When**: firmware 3.15 and later, only on the menu's **Run Disk** on the image (mount, read `NAME.cfg`, apply, then `LOAD"*",8,1` and RUN; a PRG or CRT the same, a PRG also `NAME.usr`). Not on Mount Disk, nor Bench's UCI mount from drive 10.
- **The format**: the menu's *Save to File* one: `[store]`, then `Item=Value`, the names as the menu shows them; `;` or `#` a comment; an unknown store or item is skipped (so it does no harm on an Ultimate II).
- **Not put back**: the settings hold until power off or *Reset from Flash*. They are not written to flash, but leaving the menu's settings afterwards asks "Save changes to Flash?" (Auto Save Config: Ask; Yes saves them without asking).
- **What it sets**: REU on, 16 MB; the command interface on (xdos64, SEND, NETUTIL, PALETTE); Mouse + Wheel with wheel sensitivity 1 (the wheel as pulses, [GUI.md](GUI.md#input-devices)). Not the turbo (0.80): Turbo Control and CPU Speed are left as the U64 has them; the user's firmware refused "U64 Turbo Registers" ("Value 'u64 turbo registers' is not a valid choice for item Turbo Control"), and Run Disk with that .cfg hung at the boot, black; without the two lines it boots (the user: "now it seems to work fine"). Left out: the drive type (the mount sets 1581 for a .d81 already, and a changed type resets the drive), its bus ID (the user's own), anything not in the firmware's source.
- **The plain disk's** (`run64-plain.cfg`, [ROADMAP.md](ROADMAP.md#three-main-disks-built-in-076-the-user-2026-12-18)): the U64 as a stock C64, so the disk is tried as it is meant: REU off, the command interface off, Mouse (a 1351, no wheel). These last until the next Run Disk with another .cfg (the main disk's turns them on again) or a reset from flash; mounted by hand after it, the main disk finds no REU and no command interface. The C128 disk has none (the U64 is a C64).
- **To change**: the table in `tools/u64cfg.py` (`PER_DISK` for one disk), the names from the sources below; or save one from the menu (Configuration, *Save to File*) and copy its lines.
- Sources: [release notes 3.15](https://1541u-documentation.readthedocs.io/en/latest/howto/release_3.15.html#automatic-per-title-configuration); 1541ultimate v3.15a, `software/`: `filetypes/filetype_d64.cc` (runDisk_st), `userinterface/configio.cc` (S_load_associated_config, S_read_from_file), `userinterface/config_menu.cc` (on_exit), `io/c64/c64.cc`, `u64/u64_config.cc`, `drive/c1541.cc` (the stores and items).

## The keyboard

- Keys through GETIN (the KERNAL's buffer and repeat).
- With C= held, GETIN gives the key's PETSCII graphic (C= + Q is $AB): the C= commands of [GUI.md](GUI.md) are recognised by those codes.
- Before going back to BASIC or another program: wait for the keys to be let go and empty the buffer.
