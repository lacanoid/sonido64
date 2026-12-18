# Partitions and big drives

A design note (2026-12-18; the user, after the U64's firmware upgrade: "we will need better partition support, in a nice user friendly way (so that they look kind of like directories, i guess). big disk drive support is still a bit confusing to the user"). The code: `common/parts.inc` (the DOS side, shared: Bench now, the installer later), Bench's hooks in `mb/mbparts.inc`.

## Where partitions live

| Drive | Partitions | Directories | Names | Free blocks |
| --- | --- | --- | --- | --- |
| 1541, 1571, 1581 | none (a 1581's CBM "partitions" are files of type CBM) | none | 16 | real |
| sd2iec | one per medium (`CP n`, `$=P`, `G-P`); usually one | `CD:NAME`, `CD←`, `CD//` | 16 | real |
| CMD HD, FD, RAMLink | many, each a native or a 1541/1571/1581 one (`CP n`, `$=P`, `G-P`) | in native ones | 16 | real (up to 65535) |
| the Ultimate's software IEC drive (firmware 3.15a and later) | the partition list (the menu's partition config, an `.IPR` file): each a folder of the Ultimate's file system (`/SD/...`, `/USB0/...`) or a disk image; with no config only `1 RAMDISK`, `/Temp` | `CD:NAME`, `CD←`, `CD//` (each partition keeps its own) | cut to 16, **no aliases**: long names alike in 16 list alike | at most 65535 (`$FFFF`: "16 MB or more") |

The firmware's software IEC drive (GideonZ/1541ultimate, `software/io/iec`, "completely renewed" in 3.15a, 2026-09-11) speaks CMD's dialect: `CP n` answers `02,PARTITION SELECTED`, a bad one `77`; `G-P` gives 31 bytes (type, number, name); `$=P` lists the partitions, the number in the blocks column; a directory that cannot be gone to is `71,DIRECTORY ERROR`. Why `CD←` gave 71 in `MUSIC/BONZILLOSCOPE` (FEEDBACK-0.73-015): **Bench's bug**, not the firmware's (3.15a turns `←` into `..`). Since 0.59 `cd_send` called `busy_on` between setting the command's length in A and sending it, and `busy_on` returns the pointer's Y position in A: `CD←` went out as long as that (or 2 bytes, `CD`, when the pointer was busy already), the rest junk. VICE's host-folder drive refused it the same way; fixed in 0.74 (`CD:NAME` had the same junk after the name, which drives forgave). Going up still falls back (below), for drives that refuse `CD←`.

## Bench

- **A drive with partitions** (`G-P` answers with a type byte, or it is the Ultimate's software IEC drive) **and more than one** shows, at its top, its **partitions as folder rows**: `#SD`, `#RAMDISK`, type DIR. RETURN goes in: `CP n`, `CD//`, the partition's root. At a partition's root the back button says `←PARTITIONS` and goes back to the list, the partition chosen. A drive with one partition (most sd2iec) looks as before.
- **The location**: in a partition the navigation bar shows the whole path, `SD/MUSIC/BONZILLOSCOPE` (cut from the left with `...`), the back button the level above.
- **Up**: `CD←` first; if the drive refuses it `CD:..`; then the path gone down again from the root (`CD//`, `CD:NAME` for each level kept), as after a program; if that fails too, the root.
- **Kept**: the partition per drive while Bench runs, and in the place kept (`MB64.STATE`, `MB64.CFG`); back from a program without them, the drive's own current partition (`G-P`).
- **Names alike**: names of 16 characters that are the same are marked `(1)`, `(2)` ... after the name; the drive opens the first of them only (use the Ultimate's menu for the others).
- **Free**: 65535 blocks shows as `16 MB+ FREE` (the most the bus can say; VICE's host folder says it too); the partition list shows `PARTITIONS:`.
- **The cost** (ubench, 0.75): about 1 KB. Most of it in **HICODE3**, a new part run at $4900-$4CFF (free RAM between the menu's buffer, MN_RAM $4600-$48FF, and the BSS; its image the file's last part, copied after HICODE and HICODE2, whose images lie under it); `cd_cmd` in MAIN, `st_free` in HICODE2. HIRUN2 reaches $9EFF (the boot sector's 34 bytes read at the start went to $9F00, PS_BUF; with `MB_CFG_TEXT` an assert keeps HIBSS below $9D00). Room left in ubench: MAIN 186 bytes, HICODE 20, HICODE3 107, HIRUN2 478, BSS 57. All three builds keep everything (mb64 too).
- Help: `DRIVES.TXT` on the disk.

## ISHOWSPEED

0.17 measures a partition: `P` picks one of the drive's `$=P` list, a run selects it with `CP n` and puts the drive's own back after; the results say `DRIVE 10 RAMDISK` ([ISHOWSPEED.md](ISHOWSPEED.md)). Its fake drive for VICE, `IS_FAKEPT = 1`, is `mb/fakept.inc`'s idea in small (`cmds/ishowspeed_pt.inc`).

## For a home (docs/INSTALL.md)

`common/parts.inc` with `PT_PATHS` has the path pieces a `home_name` needs (not in Bench): `pt_rootnm` builds `//PATH/:NAME` (sd2iec, CMD, the Ultimate), `pt_cdseg` the `CD:PART` commands for a drive that takes no path in a name (VICE's host folder: there `CD//` is a syntax error, so first `CD←` to the top). A home is then a drive, a partition (`pt_cpstr`) and a path string; `home_name` picks `pt_rootnm` or the `CD` walk by the drive's kind (`KEEP_DRIVES`, `G-P`).

## What only the real drives tell

VICE has no Ultimate and no CMD HD ROM here. Tested (VICE 3.10): the strings of `common/parts.inc` (`CP1` ... `CP255`, `G-P`'s answer and a 1541's, `//SD/RUN64/:UBENCH`, `CD:SD`: 16 checks, a test program in the scratch folder), and Bench with a fake drive (`mb/fakept.inc`, `MB_FAKEPT = 1`, built with `MB_DRIVE_U = 0`: VICE's host-folder drive 9 behind canned `G-P`, `CP` and `$=P` answers, `fk_bug` to refuse `CD←` and `CD:..` with 71): the list, in and out, the path, up with each fallback, back from a program with the REU. Names alike on a .d81 with three patched entries. The real answers (the list, `CP`, `G-P`'s number on 3.15a) are the U64's.
