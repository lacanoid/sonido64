# Partitions and big drives

A design note (2026-12-18; the user, after the U64's firmware upgrade: "we will need better partition support, in a nice user friendly way (so that they look kind of like directories, i guess). big disk drive support is still a bit confusing to the user"). The code: `common/parts.inc` (the DOS side, shared: Bench now, the installer later), Bench's hooks in `mb/parts.inc`.

## Where partitions live

| Drive | Partitions | Directories | Names | Free blocks |
| --- | --- | --- | --- | --- |
| 1541, 1571, 1581 | none (a 1581's CBM "partitions" are files of type CBM) | none | 16 | real |
| sd2iec | one per medium (`CP n`, `$=P`, `G-P`); usually one | `CD:NAME`, `CD←`, `CD//` | 16 | real |
| CMD HD, FD, RAMLink | many, each a native or a 1541/1571/1581 one (`CP n`, `$=P`, `G-P`) | in native ones | 16 | real (up to 65535) |
| the Ultimate's software IEC drive (firmware 3.15a and later) | the partition list (the menu's partition config, an `.IPR` file): each a folder of the Ultimate's file system (`/SD/...`, `/USB0/...`) or a disk image; with no config only `1 RAMDISK`, `/Temp` | `CD:NAME`, `CD←`, `CD//` (each partition keeps its own) | cut to 16, **no aliases**: long names alike in 16 list alike | at most 65535 (`$FFFF`: "16 MB or more") |

The firmware's software IEC drive (GideonZ/1541ultimate, `software/io/iec`, "completely renewed" in 3.15a, 2026-09-11) speaks CMD's dialect: `CP n` answers `02,PARTITION SELECTED`, a bad one `77`; `G-P` gives 31 bytes (type, number, name); `$=P` lists the partitions, the number in the blocks column; a directory that cannot be gone to is `71,DIRECTORY ERROR`. Why `CD←` gave 71 in `MUSIC/BONZILLOSCOPE` (FEEDBACK-0.73-015) is not clear from the source (3.15a's turns `←` into `..`): only the U64 can tell, so going up does not depend on it (below).

## Bench

- **A drive with partitions** (`G-P` answers with a type byte, or it is the Ultimate's software IEC drive) **and more than one** shows, at its top, its **partitions as folder rows**: `#SD`, `#RAMDISK`, type DIR. RETURN goes in: `CP n`, `CD//`, the partition's root. At a partition's root the back button says `←PARTITIONS` and goes back to the list, the partition chosen. A drive with one partition (most sd2iec) looks as before.
- **The location**: in a partition the navigation bar shows the whole path, `SD/MUSIC/BONZILLOSCOPE` (cut from the left with `...`), the back button the level above.
- **Up**: `CD←` first; if the drive refuses it, the path is gone down again from the root (`CD//`, `CD:NAME` for each level kept), as after a program; if that fails too, the root.
- **Kept**: the partition per drive while Bench runs, and in the place kept (`MB64.STATE`, `MB64.CFG`); back from a program without them, the drive's own current partition (`G-P`).
- **Names alike**: names of 16 characters that are the same are marked `(1)`, `(2)` ... after the name; the drive opens the first of them only (use the Ultimate's menu for the others).
- **Free**: 65535 blocks shows as `16 MB+ FREE`; the partition list shows `PARTITIONS`.
- Help: `DRIVES.TXT` on the disk.

## What only the real drives tell

VICE has no Ultimate and no CMD HD ROM here: the commands and their parsing are tested with a fake drive (`mb/parts.inc`, `MB_FAKEPT`: VICE's host-folder drive behind canned `G-P`, `CP` and `$=P` answers). The real answers are the U64's.
