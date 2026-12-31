# INSTALLER: run64 on a big drive

The user, 2026-12-18: "some kind if installer app, which copies/updates run64 to the big disk drive (u64 internal, etc), so we can run comfortably from there. mac classing has a cute nice installer app."

**State (0.86): [home](#home-as-built-084), [INSTALLER 0.03](#installer-as-built-002) (Easy install) and [the update by differences](#updating) built; Custom install not yet.** The rest of this page is the design of 2026-12-18.

Where the disks and the folders come from, in a drawing: [BUILD.md](BUILD.md).

## Home, as built (0.84)

**HOME** (`common/home.inc`, `MEM_HOME` $03EE-$03FB, the 14 bytes after the launcher): `H`, the drive, the length, the path (`RUN64/`, 11 characters with its last `/`). With it, `//:NAME` on home's drive becomes `//RUN64/:NAME`. Without it (every disk image) no name changes. Neither KEEP nor the nucleus changed.

- **Who sets it**: RUN64 and the **starters**, from a field in their own files (`HOME:`, a length, 11 bytes) that the installer fills; 0 on our disks.
- **The starters** (`cmds/home64.s`, 3 blocks each) at the partition's root: `BOOT64`, `UBENCH`, `CLI`. Each sets HOME, goes to the folder and runs the real RUN64, UBENCH or CLI. So `LOAD"BOOT64",10` starts run64 after power-on, and the launcher's `//:UBENCH` finds its way back from any folder **without an REU**. (Not `RUN64`: a folder may have that name.)
- **Who reads through it**: Bench (`MB64.CFG`, `-APPS`, the programs it opens a file with; it starts in home), GETINFO, READ, CHOOSE's swap, PREFS and UPDATEDB (`-APPS`), CLI (`CLI.APP`, `*:NAME`), MIDIPLAY (`GM.IN64`, when not beside the file). `SYS:` is home's path (xdos64 0.30).
- **A program that uses the tape buffer** takes HOME with it: Bench (its place in the REU) and CLI (its copy there) put it back. Without an REU such a program never came back.
- **TURBO's stub** was at the same bytes: with HOME it goes to BUF's end; a command line longer than 70 characters then runs at 1 MHz.

**Limits**: the path is at most 10 characters and its `/`, no `.` in a folder's name; no partition in it (Bench on partition 2: `//` is that one's root); no way back without an REU for BENCH, IMON and CHECKLIST as the shell (no starter); bare names only while the folder is home (but help pages, READ 0.13, and patches: home's MAN and LIBS are looked in). **KICK64** (0.07) finds the starter BOOT64 on any drive and offers it ([CARTRIDGE.md](CARTRIDGE.md#installed-on-a-big-drive)).

**Seen in VICE 3.10** with a CMD native partition (a D2M image, drive 10), with and without an REU. VICE changes the current folder when a file is opened by a path, so a document in another folder than home could not be opened there by the program started from home; whether the Ultimate does the same is the first thing to try on it.

## Where run64 expects its home

Its home today is **the root of the drive it booted from**: a .d81 has no folders, so "the root" and "the disk" are the same. On a big drive (the Ultimate's software IEC drive, sd2iec, CMD HD) it would be a folder, e.g. `10:/SD/RUN64/`.

| What | Found as | In a folder |
| --- | --- | --- |
| RUN64, the shell, XDOS64 (XDOS64O, old firmware: run by hand, [XDOS.md](XDOS.md#builds)) | RUN64 loads them by name from its drive's current directory (`common/runboot.inc`) | works: the current directory is where RUN64 was loaded from |
| back to the shell after a program | the launcher: `//:UBENCH`, then `UBENCH` in the current directory (`common/launcher.inc`); xdos64 first takes it from the REU (`xl_shell`) | **breaks** without an REU once a program (or Bench) has gone into another folder: READY, no message |
| Bench's `MB64.CFG`, `-APPS`; GETINFO, PREFS SCAN, UPDATEDB, CHOOSE, the apps opened with a document (`//:TXED64.R64`, `*://:MIDIPLAY.R64`) | `//:NAME`, the root (`mb/persist.inc`, `mb/apps.inc`, `cmds/getinfo.s`, `common/chooseswap.inc`) | the drive's root, not home: sd2iec writes `MB64.CFG` at the card's root, the Ultimate's root (its devices) takes no files |
| HELP pages (`HELP PIP` runs `READ.R64 PIP.MD`), `GM.IN64`, `ALARMS.SN64`, `RELEASE.CHK`, `FBLINE`, `UI.SN64` | the bare name, the current directory | found only while the current directory is home |
| the fake folders (TEXTS, HELP, ... ) | DEL separators in the directory (`tools/dirsep.py`) | a FAT folder has no DEL entries: the files are one long list, or real folders (below) |
| KEEP's shell, `k_shdev` | the drive and a name of 12 characters at most (`common/keep.inc`) | no room for a path |
| the REU cache | the shell by name, from where it was loaded | works, and hides the launcher's problem (above) |

**Tried in VICE 3.10** (2026-12-18): the .d81's files extracted into a host folder, drive 10 that folder (`-drive10type 0 -devicebackend10 1 -busdevice10 -fs10 DIR`), `CD:RUN64` and `LOAD"RUN64",10`: RUN64, XDOS64 and UBENCH 0.73 started, Bench in `10:RUN64` with its 88 files. Then into a folder `DEMOS` and HELLO run: **without an REU, READY** (UBENCH not found in DEMOS); with one, back in Bench (from the REU). Bench wrote `MB64.CFG` into `DEMOS` (VICE drops the `//` path and uses the current directory). VICE's host-folder drive: `MD:`, `CD:NAME`, `CD←` work, `RUN64/A` opens a file in a folder; `CD//` answers 30 SYNTAX ERROR and `//RUN64/:A` ignores the path; `..` goes above the folder given to `-fs10`; the CBM file types are not kept (every file a PRG) unless `-fs10savep00` (P00/S00/U00 files).

## INSTALLER, as built (0.02)

`INSTALLER.R64` on the main disk, after RUN64 (`cmds/installer.s`, 64 blocks, the starters in it). Keys, mouse, joystick (the cursor keys, fire RETURN).

1. **Welcome**: what it does.
2. **Where from and where to**, one page. INSTALL FROM: the drive INSTALLER was started from, with its disk's release, blocks and files; SOURCE (S, a click, or cursor up to it and RETURN) [chooses another](#where-from). INSTALL ON: the other drives with their kinds (the Ultimate's IEC drive `U64`), the first one with folders chosen. FOLDER types its name (`RUN64`, [below](#beside-the-images); 10 letters, digits, `-`).
3. **Copying**: the bar, the file, `12 OF 100`, the time so far (CIA 2's clock; the last page says what it took). Each file is read whole, its sum checked, then `S:NAME` and a write under its own type. RUN/STOP stops: the file being written is scratched.
4. **Finished**: `LOAD"BOOT64",10`. Or not: the file, the drive's answer, TRY AGAIN (all of it over again).

- **`INSTALL.INF`**, on the disk and, written last, in home: `RUN64 0.84,BLOCKS,FILES`, then a line a file: `FOLDER,NAME,TYPE,BLOCKS,SUM[,K]`. The manifest's last line makes it (`install`, [BUILD.md](BUILD.md)): which folders are real ([below](#the-folders)); the rest is home's. A line of type `X` (a folder with a `~` in the manifest) is a name to scratch in home, where it was in an earlier release.
- **Kept when there already** (`K`, the user's changes): `-APPS`, `-DESK`, `-ICONS`, `ALARMS.SN64`. After a newer release PREFS SCAN makes `-APPS` new. Files of your own names are not touched; one that has a name of ours is replaced, so a folder that is there is asked about first.
- **The folder is made at the root of the partition the drive is in** (`CD//`), reached with `CD:`; no path in a name is needed to copy.
- **A root file `BOOT64`, `UBENCH` or `CLI` that is not a starter stays**, and the last page says so (without that starter, no way back from another folder without an REU).
- **A drive without folders** (`CD//` refused: a 1581, 1541): asked (again when the blocks free are too few), then everything in its directory, no home, no starters; start with `RUN64`.
- **Room**: a new folder needs the blocks free, else it is removed again; over an old one the drive's `72,DISK FULL` tells.
- **Limits**: a file over 26112 bytes (DISKUTIL of `make u64`) is copied in parts, both files open, its sum checked at its end; 63488 at most (the build checks). The list 4351.

### Beside the images

(0.86; the user: "really, we should keep this in one folder".) The folder is `RUN64`, which is `/SD/RUN64` when the drive's partition 1 is the card: where `make u64` puts the disk images. (Until 0.86 it was `SYS64`, kept apart; that one can be deleted.)

- A folder with files but no `INSTALL.INF`, such as one with only the images, is asked about: `THAT FOLDER IS THERE. INTO IT?`. The images stay.
- **INSTALLER does not copy the languages** ([`make u64-install`](#installed-by-make) does). **LANGUAGES** (`cmds/languages.s`, 0.01) lists the ten; RETURN starts one, looked for in this order: home, `NAME.R64`; `APPS/LANGS`, the drive then in `SOURCES/NAME`; the image beside it, `RUN64-LANG1.D81` or `RUN64-LANG2.D81` (gone into with `CD:`); drives 8 to 11. Not found: it says which file to copy, or which disk to put in a drive. INSTALLER's last page names it.
- A language ends in the shell that ran LANGUAGES.

### Updating

(0.86; `cmds/instupd.inc`; the user: "installer should also display what version we are about to install and what version is installed in behave inteligently".) What is there is told by its `INSTALL.INF`.

- **Page 2**, under the folder: `THERE:  RUN64 0.85, OLDER`, `THE SAME`, `NEWER`, or `NO FINISHED RUN64`. Only the list's first bytes are read, by its path, so the drive's own directory stays.
- **INSTALL** reads the list whole and compares it with the disk's, line by line: a file with the same name, size and sum is not copied, when it is there. It asks:
  - `UPDATE 0.85 TO 0.86: 40 FILES? (Y/N)`; the same release built again: `UPDATE 0.86: 3 FILES?`;
  - `0.86 IS THERE. COPY IT AGAIN?` when no file differs: Y copies everything (a repair);
  - `0.86 IS THERE: BACK TO 0.85?`;
  - `IT IS THERE. REPLACE OUR FILES?`: the folder without a list; everything is copied.
- `RUN64` and the starters are written always (home's name is in them): the last page counts `RUN64` too.
- The list there is scratched before the first change and written again last. An update that was stopped leaves none: the next one copies everything.
- **Not seen**: a file of ours the user changed (its line is the same): it stays. INSTALL again over the same release puts it back.

## Fast writing on the Ultimate

(0.02, release 0.85; `cmds/instult.inc`; the user: "build fast ultimate i/o into installer".) When the destination is the Ultimate's software IEC drive (`UCI_IEC_ID`), with folders:

1. The drive makes the file, over the bus: its name in the Ultimate's file system (`KLING.prg`) is the firmware's business.
2. `GET_FATNAME` with `NAME,P` (S, U) says where it is. Without the type the answer is a pattern, `NAME.???`.
3. The DOS target writes it: `OPEN_FILE`, `WRITE_DATA` 512 bytes a command, `CLOSE_FILE`.
4. Every file is read back (`READ_DATA`) and its sum compared; not the same, it is written again, five in all, then the bus. The first one is read over the bus too.

All of it at 1 MHz: at a U64's 48 single bytes may go wrong ([SYS.md](SYS.md#turbo-h-which-programs)).

Anything refused, wrong or silent: that file again and all the rest over the bus. Firmware before 3.15, a path over 99 letters, a folder with a dot in its name (it may be a disk image) go over the bus from the start. `WRITING: DIRECT` under the time says it works; the last page `ALL CHECKED`, and `TWICE: 2` when two were written again. Else, on an Ultimate, `WRITING: BUS 5 21`: the step that did not work, then the Ultimate's answer (`-` none):

| Step | |
| --- | --- |
| 2 | to a disk image, or a drive without folders |
| 3 | the drive is not the Ultimate's software IEC drive |
| 4 | where the file is (`GET_FATNAME`) |
| 5, 6, 7 | the file opened, written, closed |
| 8 | read back |
| 9 | read back, not the same |

On the user's U64: 7:04 with this alone, all checked; 11 minutes over the bus; 2:17 with the reading below. Checked on a simulated Ultimate (each refusal too) and in VICE without one.

## Fast reading on the Ultimate

(0.02; `cmds/instsrc.inc`.) The disk INSTALLER is on is a .d81 in the Ultimate's storage: its files are read from there.

1. When page 2 opens (0.86; before, at the start of the copying, unseen). Nothing says which file is mounted, so the .d81 files of the whole storage are looked at, whatever their names and folders: the top's first, then a level down at a time, for half a minute at most (RUN/STOP ends it).
2. It is the one whose `INSTALL.INF` is, byte for byte, the one read from the mounted disk. Under INSTALL FROM: `FAST: /SD/RUN64/RUN64-MAIN.D81`. Looked at once more when the copying starts.
3. The DOS target (1: the image stays open while target 2 writes) reads the directory and the files' blocks: `FILE_SEEK`, `READ_DATA` 256 bytes. The sums of `INSTALL.INF` are checked as before.

Anything wrong: that file again and the rest over the bus. Under the time and on the last page, on an Ultimate: `READING: DIRECT`, or `READING: BUS 1`: 1 no .d81 there, 2 none of them is this disk, 3 not read, 4 a sum wrong, 5 not found in the half minute (choose the image instead).

### Where from

(0.02; `cmds/instpick.inc`.) The list has the drives, and on an Ultimate its storage after them: every folder and .d81 file (255 in a folder at most, names of 61 letters at most, not the hidden ones). The image found for the mounted disk has a row of its own, `FAST`. RETURN or a second click takes a drive or a disk, or opens a folder; **the Ultimate's own drive opens too**, at the folder it is in (the user, 2026-12-29: "i couldn't get to the image on the ultimate drive"); UP (U, ←, DEL) the folder above, F3 and F5 a page, BACK (B). An image taken is the only source, mounted or not. There is no bus to go back to then: a file read wrong ends the copy (TRY AGAIN). A source without an `INSTALL.INF`, or one that is an installed run64, is said so and not copied.

## Installed by make

`make u64-install` (`tools/u64tree.py`; the user, 2026-12-29: "make could probably upload finished installation faster than running install") writes the finished install over the network. **Everything on the disks but the diagnostics'** (the user, 2026-12-30: "including languages and examples and set them up so they just run"), some 500 files, 4 MB:

| From | To |
| --- | --- |
| the main disk | its folders, by `INSTALL.INF`, as INSTALLER does; the starters above |
| the languages | `APPS/LANGS` (the user); LANGUAGES, their list, in `APPS`; C128 mode's in `C128`; the manuals in `HELP` (`HELP FORTRAN`) |
| their examples | `SOURCES/FORTRAN`, `SOURCES/COBOL` ...; `SOURCES/BENCHMARKS` |
| the MIDI disk | `MUSIC/BACH`, `FOLK`, `ROMANTIC`, `ELECTRO`, `MULANG` |
| the lessons | `LESSONS`; CARDS goes there by itself; CHECKLIST in `APPS` |
| the CLI and C128 disks | what the others do not have: PLANETS, RASTER (`APPS/DEMOS`), VI128, VDC64, texts |
| made here | `SYSTEM/ASSIGNS`, the [assigns set at start](PLACES.md#assigns-set-at-start) |

- **`-APPS` has them all**: RETURN on a `.FOR` in Bench runs it in FORTRAN, `.BAS` in CBASIC. A table of yours gets the programs it lacks; what you chose stays.
- **LANGUAGES** starts one with the drive in its examples' folder.
- **A program run from a language** (`RUN"NAME"`) comes back to it: a shell is looked for in `APPS/LANGS` too, after the root and the current folder (xdos64's `sh_path`), with or without an REU. Not in test builds (`DEV`), which have no room for it: there BASIC's READY.
- **RUN64 in the folder** (a starter, not SYSTEM's RUN64) starts run64 from there, from the Ultimate's menu too.
- **The next time** only the files that changed go (`SYSTEM/UPLOADED.INF`); an example you changed stays until a release changes it too. `tools/u64tree.py --all`: every file.
- Your settings (`K`) and files of your own names stay (a program that moved is corrected in your `-APPS`, `-DESK` and `-ICONS`), moved files are deleted, `INSTALL.INF` goes last. A disk's new folder must be named in `SETS` there: else it stops and says so.
- Not for a drive on the serial bus.

Tried against an FTP server on the Mac and in VICE. **To see on the Ultimate**: whether its drive stays in the folder when a program is loaded by a path (VICE's does not, and then the example is `FILE NOT FOUND`).

**What goes in files, what in images**: files for everything `make u64-install` puts there; images for what is put in a drive (a real one, a C128's boot), for INSTALLER, and for the diagnostics. Which is faster on the Ultimate, ISHOWSPEED's key I says ([ISHOWSPEED.md](ISHOWSPEED.md#the-tests)).

## Programs in folders

**CLI, built** (0.26; `find` in `imon/amon.inc`). A name is looked for, as NAME then NAME.R64, in:

1. the current folder (`*:NAME`: home); a `NAME.BAT` there comes before the rest
2. `C:`, `ACC:`, then `APP:`: the assign, each of its places ([FILEAPI.md](FILEAPI.md#as-built-086-the-table)), else the folder in home (`C`, `ACCS`, `APPS`)
3. home's `SYSTEM`, then home

`8:NAME` and a typed path are looked for there alone; `X:NAME` through the assign X. **What is typed is a short name**, `GAM:BALLS`. A name with a folder, `GAMES/BALLS`, is for the tables of Bench and DESK (in CLI the `/` begins an option): it is looked for in `APP:` alone, so more folders in APPS cost no more looking (the user: "do not add looking into too many places", "somethin like app:games/balls"). On a disk without folders the folder is left out, and `APP:` is the disk the system started from. With no assign and no home (a system on a disk) the drive is asked nothing more than before. A program found on another drive works on CLI's current one when it uses `common/curdrv.inc` ([SHELL.md](SHELL.md#the-current-drive-and-directory)).

Seen in VICE on a CMD partition, with and without an REU; not yet on the Ultimate. VICE goes to the folder of a path it is given, even when the file is not there.

**Bench and the others, built** (0.86: Bench 0.84, GETINFO, READ, UPDATEDB, PREFS; `common/progfind.inc`): `C:`, `ACC:`, `APP:`, then home, by the same rule.

- `-APPS` keeps its format, `^*://:NAME.R64` (`^*://:LANGS/FORTRAN.R64` for one in a folder of APPS): a program's place is looked for when it is started, so the folders can change without a new SCAN. SCAN and UPDATEDB read the apps of all five, and of LANGS, DEMOS and GAMES in APPS (one twice: the first counts).
- An assign goes before the folder: with `C:` set elsewhere, what is only in the folder C is not found.
- VICE's CMD drive stays in the folder a program was loaded from, so there (not in 0.85's Bench either) a document may not be found, and without an REU Bench does not come back. To see on the Ultimate.

![An installed run64: its folders, and the order a typed name is looked for in them](img/diagrams/installed_folders.svg)

### The folders

**Built** (0.86). Short names to type, folders with full names to look at ([PLACES.md](PLACES.md)). A short name is the assign when there is one, else **its folder in home**. An assign may point into a disk image, so folders and images mix.

| Name | Folder | Has | On the disk |
| --- | --- | --- | --- |
| `C:` | C | the commands: INFO, PIP, DUP ... | BIN |
| `APP:` | APPS | KLING, MIDIPLAY, KLANG, ORGEL, HARMONIX, DRUM, TXED64, READ, DISKUTIL, NETUTIL, LANGUAGES, INSTALLER, CALC, ALARMCLOCK, CHECKLIST; in folders in it **LANGS** (the languages), **DEMOS** (BOXES, LISSAJOUS, DEEPNOTE ...), **GAMES** (BALLS, PUZZLE) | loose, TOOLS, DEMOS |
| `ACC:` | ACCS | desk accessories: GETINFO, PREFS, SYSINFO, TASKS, KEYCAPS, PALETTE; in test builds FBLINE | TOOLS, loose |
| `DOC:` | DOCS | the texts, CALC's sheets, the lessons' list | TEXTS, MATH, LESSONS |
| `MAN:` | HELP | the help pages | HELP |
| `MUS:` | MUSIC | songs | MUSIC |
| `SND:` | SOUNDS | KLING's sound tables | SOUNDS |
| `LIB:` | LIBS | the patches | PATCHES |
| `C128:` | C128 | CLI128, IMON128, PREFS128 | loose |

**`SYSTEM`** (0.86; the user: "move all files to subdirectories except disk images and those important ones that really need to stay"): what programs load by its name: RUN64 itself, UBENCH, BENCH, MB64, CLI, XDOS64, CHOOSE, CLI.APP, `GM.IN64`, `ALARMS.SN64`, `-APPS`, `-DESK`, `-ICONS`, `ASSIGNS`, `INSTALL.INF`, and Bench's settings, `MB64.CFG`. `hm_name` and `hm_pre` (`common/home.inc`) put `SYSTEM/` into such a name; it is a folder, not an assign (`SYS:` is home).

**Loose in home**, so it is quick to read and nice to look around in: README.TXT, DESK, CARDS, a song (TOUR.MID), RUN64 (a starter: from the Ultimate's menu, or `LOAD"RUN64",10` in the folder), IMON (found by its name alone), the disk images and `run64.cfg`.

- **The disks keep their look**; the manifest's `install` line (`bin=c~`) and its `place` lines say where a file goes ([BUILD.md](BUILD.md)).
- **Over an older run64** the files that moved are scratched in home. The old folders (TEXTS, MATH, TOOLS ...) stay, as they may hold files of yours: delete them by hand.
- **The settings** (`-APPS`, `-DESK`, `-ICONS`, `ALARMS.SN64`, `MB64.CFG`) move to SYSTEM with `make u64-install`. INSTALLER cannot move a file: it puts new ones there and leaves yours in home, unused.
- **An install from before 0.86's release** (APP, DOC, LIB, TOOL, MAN, MUS, SND, DEMOS): `make u64-install` renames its folders and takes our demos out of DEMOS; INSTALLER makes the new ones beside them.
- **INSTALLER over an install from before APPS had folders** (0.86's test builds) leaves the old copies in APPS, and your `-DESK` naming them; `make u64-install` does both.
- **Without an REU** there are no assigns: programs still look in the folders, but a typed `MUS:` is not known.

**Not built**: a file chooser that starts in `MUS:` or `SND:`; `GM.IN64` and `UI.SN64` through `LIB:`.

## One folder with images in it

**Proposed; its first step is built** ([one folder, LANGUAGES](#beside-the-images)). The rest is for 0.87 (the user): "we should have the option one install directory such as run64, which could contain images and directories. what exactly gets used can be handled through assigns. this way we can also quickly upgrade large parts of the system, by uploading new images."

```
//RUN64/                  home: what is written, and what is yours
  README.TXT  DESK  ...   a few to look at
  SYSTEM/                 what a start needs, the settings
  ASSIGNS                 what is taken from where
  MB64.CFG  FEEDBACK ...
  RUN64-MAIN.D81  RUN64-CLI.D81  RUN64-LANG1.D81 ...
  C/  ACCS/  APPS/ ...    folders, for what is started often
```

- **It works on the Ultimate's drive**: a path goes through an image with no `CD` ([COMMANDS.md](COMMANDS.md#file-specs-and-assigns)), and `make u64` puts the images in such a folder already. sd2iec has to change into an image first, so there it stays with folders.
- **The assigns choose**: `C:` and `APP:` = `10://RUN64/RUN64-MAIN.D81/`, or the folder, or both: an assign may stand for several places, tried in turn. With the folder first, a file put there wins over the image's: one program can be tried without a new image.
- **Upgrading**: new images over the old ones; the folder's own files, with the user's settings, stay. An image is not to be replaced while a program runs from it.
- **Writing** goes to the folder, never into an image: else an upgrade would lose it.
- **Little to install** (the user: "build options already specify the directory and install should probably offer this as default, along with correct image for fast install. and it might not be needed to install much, really."): the build puts `U64_DIR`'s folder (`/SD/RUN64`: `RUN64` on the drive's partition 1) and the main image's name (`tools/u64name.py`) into INSTALLER, which offers them when they are there. Then it copies the few files of the start, some 100 blocks, and writes `ASSIGNS`: seconds, not two minutes.

**Measured** on the user's U64 (2026-12-30, drive 10, JiffyDOS, ISHOWSPEED's I, two runs): BALLS (14 KB) by LOAD from the folder 1.69 s, out of the image 1.68 s (8.3 and 8.4 KB/s); only opened, 0.16 and 0.14 s. **The image is as fast as the folder.** Not measured: the directory of each, a big image's last files.

**Speed decides** (the user: "important consideration here is speed"). To measure first, on the U64, in ISHOWSPEED (built: key I, [ISHOWSPEED.md](ISHOWSPEED.md#the-tests)): the same file by LOAD from the folder and through the image, a small one (mostly the opening) and a big one, and the directory of each. If the image is slower at opening, the places are asked in the order that finds most at the first try (each miss is an opening too), and what runs often comes from the REU's cache as now.

**What it needs**, in this order:

1. That measurement.
2. The `ASSIGNS` file, read at each start (now the table is given, and lost with the REU's contents).
3. Bench, the file chooser and the apps' own files (`GM.IN64`, `-APPS`, help pages) through the assigns: today they look in home. Home's path has 11 characters, too few for an image's, so home stays the folder.
4. INSTALLER: `COPY AS: FOLDERS / IMAGES`; IMAGES is the default when the image is in the folder already; else it copies it there.
5. The version of what is there against the images', to say when the few files are older.

**Limits**: assigns need an REU, and a place is 56 characters at most (26 until 0.86).

## What was missing (checked in the code before home, 0.83)

- **Built since the design**: `SYS:` and `PROG:` (xdos64 with an REU, [FILEAPI.md](FILEAPI.md#as-built-083-step-4)): names through `f_open` only, and `SYS:` has a drive, no path. The REU's shell (`xl_shell`) comes back from any folder.
- **No path anywhere**: KEEP has the shell's drive and name (12); nothing knows the folder.
- **`//:NAME` is the partition's root, not home**: the launcher (`l_hook`; then the bare name), Bench (`MB64.CFG`, `-APPS`, GETINFO, TXED64, KLING, MIDIPLAY, every app of its table), GETINFO (`-APPS`, its EDIT), READ (TXED64), CHOOSE's swap (KLANG, READ, KLING), PREFS SCAN and UPDATEDB (`-APPS`).
- **The bare name is the current folder**: CLI's `CLI.APP` and its `*:NAME` commands, Bench's `XDOS64`, MIDIPLAY's `GM.IN64`, HELP's pages (0.85: home's HELP).
- **Bench started from a folder shows the root**: its first listing sends `CD//` (`ps_root`).
- **Without an REU** the way back is the disk: lost when a program was run from another folder.

## Decided (the user, 2026-12-18)

The home (below) it is, not the disk image ("not so nice"). Two helps to look at with it: **KICK64 finding the system** itself (the cartridge looks for RUN64 on the drives and partitions, then boots it from its home), and **assigns, logical names** (`SYS:`, `HELP:`, as AmigaDOS's), so a program names `SYS:UBENCH` and the home is said once. Fake folders only where a drive has no real ones.

## What must change

(Built, smaller: [above](#home-as-built-084).) The one big change: **a home** (a drive and a path, `10` and `//SD/RUN64/`), set at boot and kept while programs run, and **every `//:` and bare system name read through it**. It belongs to the partitions work's path layer; the installer only writes it. Its parts:

1. **Where it lives**: 20-40 bytes that outlive a program run and a reset, as KEEP does (KEEP is full: a page-1 or nucleus place to find, [MEMORY.md](MEMORY.md)), filled by RUN64 from a file beside it (`RUN64.HOM`, written by the installer: the path RUN64 was installed in; no drive tells its current path in a common form).
2. **One routine, `home_name`**: NAME in, the name with the home's path out (`//SD/RUN64/:NAME` on CMD and sd2iec; on the Ultimate, the form its firmware takes, to test), used where `//:` is written now: the launcher, `MB64.CFG`, `-APPS`, GETINFO, CHOOSE, the apps opened with a document, HELP, `GM.IN64`, `FBLINE`. A drive that takes no path in a name gets `CD` to home before, and back after (VICE).
3. **The launcher's way back**: home's path before the shell's name (or `CD` home), and a message when the shell is not found (`NO UBENCH IN 10:/SD/RUN64`), as RUN64 has.
4. **KEEP's shell name**: stays 12 characters; the path is home's, not the name's.

Small, done here: none yet. Every one of the places above is the path layer's (they wait for its routine rather than each getting its own `//SD/RUN64/:` now).

### Folders on a real drive

Programs look their files up by name, so **home holds every file a program names** (the programs of the root, BIN, TOOLS, SYSTEM; HELP's pages; `GM.IN64`, `ALARMS.SN64`, `UI.SN64`, `RELEASE.CHK`, `-APPS`). Real folders for what is only browsed: TEXTS, MUSIC, SOUNDS (but `ALARMS.SN64`), MATH, DEMOS, TESTS, LANGUAGES. A program run from a folder comes back through home (3 above). Bench's short list still groups home's files by kind (APP, PRG, document).

### The disk image instead

**Copying the .d81 itself** to `/SD/RUN64/` and mounting it on the Ultimate's drive 8 (the command interface, `MOUNT_DISK`): everything as on the disk, nothing in the system to change, 3200 blocks at most. `make u64` already puts `run64-main.d81` there, so for the Ultimate this mode needs no installer: Bench mounts it from drive 10 (RETURN on the image). What it does not give: a big drive's space and speed, the files usable by other programs, an update file by file. Copying an image from the C64 costs reading 3200 blocks over the bus (minutes), so the installer offers it only as **"COPY THE DISK IMAGE"** on an Ultimate (the DOS target writes the file), after the main mode works.

## The installer

(The design; what 0.02 does is [above](#installer-as-built-002).) INSTALLER 0.01, `INSTALLER.R64`, the main .d81's first file after RUN64; mac64 skin, the mouse ([GUI.md](GUI.md)); the screens, each a window as the classic Mac Installer's:

1. **Welcome**: what it does, the release it installs (`RUN64 0.84`), from which disk (`8: RUN64 2612180703`). CONTINUE, QUIT.
2. **Easy Install / Custom Install** (a pop-up): Easy is everything; Custom a list with a check box and the blocks of each group (the main disk today: the system 321, the apps 533, BIN 265, TOOLS 384, MUSIC 154, DEMOS 330, HELP 55, TEXTS 49, SOUNDS 10, MATH 5, TESTS 3; 2109 in all; LANGUAGES when on the source). The system and the root's apps cannot be unticked.
3. **The destination**: the drives present (8-11, their kind as SYSINFO's detection names it: `10 ULTIMATE`), the partition and folder (default `10:/SD/RUN64`, the Ultimate's SD), SWITCH DISK, NEW FOLDER; `NEEDS 2109 BLOCKS, 65535 FREE`, INSTALL lit only when it fits.
4. **Installing**: a progress bar, the file (`CALC.R64`, 12 of 88), STOP. Copies as pip 0.03 does (`docs/PIP.md`: buffered, LOAD with JiffyDOS; its routines moved to `common/` for it), the type kept (PRG, SEQ, USR), the folders made (`MD:`). STOP finishes no file half: the one being copied is scratched, and the screen says what is there and that INSTALL again completes it (an update, below).
5. **Finished**: `INSTALLATION WAS SUCCESSFUL`, and how to start: `LOAD"RUN64",10` in that folder; on an error, the drive's message (`72,DISK FULL,00,00`), what was copied, TRY AGAIN.

**Updating** ([as built](#updating)): the installer writes **`INSTALL.INF`** in home, a SEQ, one line a file: the folder, name, type, blocks, version (the program's, else the release) and a 16-bit checksum, made by the build from the disk's files. Finding one at the destination, the destination screen says `UPDATE 0.83 TO 0.84`, and only the lines that differ are copied (the old checksum against the new: two small files read, no file compared byte by byte). A file the installer did not write is never touched; one it wrote that is no longer on the disk stays, listed.

**Kept, never written over** (written by the user or by the programs at run time): `MB64.CFG` and other `NAME.CFG`, `FEEDBACK` (FBLINE), `PALETTE.DAT`, `SPEED.RES` and `SPEEDTEST.*`, `INFO.TXT`, and the user's own documents (`.SN64`, `.CAL`, `.IN64`, `.CHK`, texts). Shipped files a user may change (`-APPS` by PREFS and UPDATEDB, `ALARMS.SN64`, `RELEASE.CHK` with the answers): changed since installed (checksum) means kept, and the finish screen names them (`KEPT: RELEASE.CHK, CHANGED`); a new `-APPS` is then made by PREFS SCAN.

**Booting from it**: the installed `RUN64` loads from its folder; the installer writes `RUN64.HOM` beside it. On the U64: Bench or the Ultimate's menu into `/SD/RUN64`, then `LOAD"RUN64",10` and RUN. (The Ultimate's own start-up settings, to set a program run at power-on, are named on the finish screen as instructions only.)

## Answered on the U64 (DRVPROBE 0.01, 2026-12-19: PROBE-0.81-001)
<a id="to-find-out-on-the-u64-latest-firmware"></a>

The user's machine answers `GET_HWINFO` with **C64 ULTIMATE**; drive 10 is the software IEC target (`IEC IDENTIFY`: SOFTWARE IEC TARGET V1.0; `UI`: `73,U64HD ULTIMATE DOS V2.0`), with JiffyDOS on the C64.

| Asked | Answer |
| --- | --- |
| A path in a name | **yes, CMD's form**: `//DIR/:NAME` from the partition's root, `/DIR/:NAME` and `/DIR:NAME` from the current folder all opened `PROBE.TMP`; `DIR/:NAME` is `30,SYNTAX ERROR` |
| `//SD/RUN64/:UBENCH` | `77,SELECTED PARTITION ILLEGAL`: `//` is partition 1's root, which **is** `/SD`; so `/SD/RUN64` is `//RUN64/:` (UBENCH was not there: `/SD/RUN64` holds the disk images, not the files) |
| Folders | `MD:`, `RD:`, `CD:NAME`, `CD←` (up) and `CD//` (to the root) work; `CD:..` is `71,DIRECTORY ERROR`; `G-P` stays on the partition in a folder (no folder in its answer) |
| Partitions | CMD's: `$=P` lists **1 "U64 SD"** and **2 "RAMDISK"** (8175 blocks free, about 2 MB), both type $01 (native); `G-P` gives 31 bytes; `CP1`, `CP2` answer `02,PARTITION SELECTED`; in partition 1 `//:BOING` and `BOING` open the same file |
| Speed, JiffyDOS, at 1 MHz | LOAD **35 blocks/s** (63 blocks in 1.7 s); SAVE **11.7 blocks/s** (64 in 5.4 s) |

**What it means for home and the installer:**
- **Home can be a folder on drive 10 named with a path**: `//RUN64/:UBENCH` (partition 1, `/SD/RUN64`), so the launcher's `//:UBENCH` becomes home's path plus the name (`home_name`, [FILEAPI.md](FILEAPI.md) step 4) and works from any folder. KEEP's 12 characters are too few for `//RUN64/:UBENCH` (15): home's path needs its own few bytes.
- **The copy**: 2109 blocks written at 11.7 blocks/s is about **3 minutes** for the writes, plus the reads from the .d81 on 8 (that drive's speed not measured: a second probe on drive 8 would tell); STOP and a progress bar are worth having.
- **The RAMDISK partition** (`CP2`, 2 MB) is a fast scratch drive for nothing: a place for DISK UTILITY's copies and an installer's staging, gone at power-off.
- Not asked: whether a partition can be **made** from the C64 (the command interface's partition calls); DISK UTILITY keeps the Ultimate's partitions list-only until then.

**DRVPROBE asks these** (0.01; the code `common/drvprobe.inc`, now DISK UTILITY's PROBE in its DEV build, `make u64`, P; [DISKUTIL.md](DISKUTIL.md#what-only-the-u64-can-tell-probe)): RUN it, RETURN takes the Ultimate's IEC drive, Y allows `MD:PROBE` and a 64-block `PROBE.TMP` (scratched, `RD` after). It tries the path forms with `OPEN`, `CD:NAME` `CD←` `CD:..` `CD//`, `G-P` in hex, `$=P` and `CP n` for each partition (with `//:NAME` there), `LOAD`/`SAVE` timed in blocks a second, `UI` and the command interface's answers; every command and its answer go to the report `PROBE-0.81-nnn`, sent to `/SD/RUN64/RESULTS` (`make u64watch`) or saved on its own drive. In VICE (host folder on 10) it gives what is above: `G-P` 30, no path form found, `CD//` 30; `MD`, `CD`, `RD` work; 3.4 blocks a second SAVE, 2.8 LOAD (the bus emulated, no JiffyDOS).
