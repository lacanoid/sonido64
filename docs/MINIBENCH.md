# Minibench (mb64)

A small shell for the C64 in the style of Sonido64: it lists the files on the current drive and runs the one chosen. When the program ends, Minibench comes back by itself.

<img src="img/screens/minibench.png" alt="Minibench: the files on the .d81, the drive buttons, the blocks free" width="640">

## Starting

`make` builds the one disk, `build/sonido64.d81` (and the same as `build/sonido64.d64`): Minibench (mb64u, with the Ultimate library built in) is its first file, so `LOAD"*",8` and `RUN` start it (in VICE: drag the image in); **README.TXT** is the second, the first thing to open. **A C128** starts it by itself: the disk has a C128 boot block (run64's, `data/boot`) that loads the first file, switches to C64 mode and runs it. With **JiffyDOS**, SHIFT + RUN/STOP alone does it: it loads the first file on the disk and runs it. The disk also has Sonido64.

## Use

**The list** has the layout of the Ultimate's own menu: the name from column 2 (up to 26 characters: sd2iec, the Ultimate's IEC drive and drive U give names longer than a 1541's 16), then the icon, the type, and the size in blocks at the right; a `*` before the name marks a file not closed, a `<` after the type a locked one; column 39 holds the scroll bar. **An app shows without `.R64`, its type `APP`** (0.60; the user: "remove .r64 extension (from display, that is) and show PRG as APP for such files. should reduce screen clutter."): a PRG named `NAME.R64` (the extension in any PETSCII case) is listed as `NAME`, type `APP`, the program icon. Display only: its real name is used for everything else (running it, the apps table, the place kept in `MB64.CFG`, EDIT, the command line a launched program gets). Decided as each row is drawn (`file_ends` on the name, about 70 bytes in `draw_list`; nothing kept per file). The file chooser (`common/chooser.inc`) still shows the whole name: the same there is a possible follow-up (MIDIPLAY has about 3 bytes left in its HICODE).

![Minibench's screen: the list's columns](img/diagrams/minibench_screen.svg)


| Key | What it does |
| --- | --- |
| CRSR up/down | choose a file |
| CRSR left/right, F3/F5 | a page up/down |
| HOME, SHIFT + CLR/HOME | the first file (the list back at the top) |
| RETURN, R | run the chosen file (a PRG), or open a document in the program that claims it ([Opening documents](#opening-documents-the-apps-table)): by its extension first (`.MID` in MIDIPLAY of any type, `.SN64` in Sonido64, `.IN64` in KLANG, `.TXT` in the editor), then by its type (SEQ, USR in the editor); a PRG with a claimed extension has the document icon (the Ultimate's menu copies files as PRG); on a DIR, or a disk image (`NAME.D64`, `.D71`, `.D81`, `.DNP`), go into it |
| E | edit the chosen file (PRG, SEQ, USR) in txed64 |
| B, SHIFT + RETURN | [boot](#booting-a-program) the chosen program (a PRG, not on drive U): a reset, then it is loaded and run on the empty machine; Minibench does not come back |
| P, DEL, ← | back up (the navigation bar's back button): the parent directory, or out of a disk image or a fake folder; on drive 8 after mounting an image (below), back to the drive it came from; nothing at a drive's top |
| 8, 9, 0, 1 | drive 8, 9, 10, 11 (the buttons 8 9 10 11; the current one is lit); the current drive's key or button reads the directory again (after changing the disk) |
| U | drive U: the Ultimate's own file system (hidden: no button; below) |
| F7 | the apps table made again from every app (`NAME.R64`) in the folder shown, and saved (the SCAN button; slow: a file each) |
| A, . | the other view: the [short list](#the-short-list) or the whole directory (the `.` button) |
| Q, C= + Q | quit to BASIC (`RUN` starts Minibench again): only with `MB_QUIT = 1` |

![What RETURN does with each kind of file](img/diagrams/minibench_open.svg)


Mouse (1351 in port 1): click a file to choose it, double-click it to run it; click a button; the scroll bar at the right (while the list is longer than the screen), as a desktop's: the arrows scroll the list a line, the track above or below the thumb a page, again and again while the button is held (the track's until the thumb reaches the pointer), and the thumb can be dragged; the thumb's size is the share of the list on the screen. Scrolling leaves the chosen file chosen (the keys bring it back on the list); the back button at the left of the header (the navigation bar) backs up; the close box at the top left and the QUIT button quit (with `MB_QUIT = 1`). Joystick (port 2, or port 1 until a mouse is seen): up/down choose, fire runs (or goes into a directory).

### The button bar

Row 23 (0.61; [GUI.md](GUI.md#controls), small buttons):

```
 RUN    8 9 10 11    SCAN     TURBO    .
```

RUN, SCAN and TURBO (a U64 only) with their padding, a space each side; the drives `8 9 10 11` (columns 8-16) and `.` (column 39) small buttons without it: the drives one grey strip, one space apart, the current one's digits lit (`COL_SEL`), the others' key digit yellow; `.` lit (`COL_ON`) while the short list hides files. Three cells of paper between the groups. A click on a drive is its digits and the space after them (8: columns 8-9, 9: 10-11, 10: 12-14, 11: 15-16); on `.` column 39 only, at the screen's edge where the pointer stops; on the paper nothing. Before 0.61: ` RUN    8  9  10  11   SCAN   TURBO   . ` (each drive and `.` padded).

## Directories

On drives with directories (sd2iec, CMD HD / FD / RAMLink, VICE's host-folder drive), a DIR entry is gone into with `CD:NAME`, a disk image the same way (sd2iec), and back (←, the back button) sends `CD←` (`CD` and the left arrow, the CMD form sd2iec also takes). On an Ultimate with the Command Interface enabled, a disk image chosen on its software IEC drive (the number $DF1B reports, 11 by default) is instead **mounted on the Ultimate's emulated drive** (drive A if it is on, else B, at whatever number it is set to: 8 by default), and Minibench shows that drive: the image's programs run from there like from any disk, fast loaders and all. To do it Minibench asks the software IEC target for the image's path on the Ultimate's file system (GET_FATNAME), changes the DOS target's directory to it (CHANGE_DIR) and mounts the file by its own name (MOUNT_DISK, on the drive GET_DRVINFO reports on). With both drives off it says `THE ULTIMATE'S DRIVES ARE OFF`. If the Ultimate refuses, the status line shows `COULD NOT MOUNT`, the step that failed (1 the path, 2 the directory, 3 the mount) and its answer (for example `3 90,DRIVE NOT PRESENT` when drive A is off or not at 8). Step 1 needs Ultimate firmware **3.15** or later (September 2026), the first with GET_FATNAME; an older one answers `$01` (its answer to any command it does not know). Then Minibench (with drive U built in) looks for the same name in drive U's folder (the DOS target's; letters in either case, a name the list cut by its start) and mounts that: it is the right one when U's folder is the IEC drive's, as after a PRG run from U, or when both are still where they started. When it is not there: `NOT IN U'S FOLDER: MOUNT IT FROM U`. Without drive U: `COULD NOT MOUNT 1 OLD FIRMWARE: USE U`. Without the Command Interface (the corner says `C64`) or on another drive, an image is gone into with `CD:`, which the Ultimate's software IEC drive does not take. PARENT on that drive goes back to the drive the image came from (until Minibench is loaded again after a program). Images on other drives (sd2iec) are gone into with `CD:` as before.

**Drive U** (the U key; hidden since 0.45, no button: it is kept for Ultimate firmware before 3.15, and with the firmware workaround the software IEC drive, 10 on the user's machine, mounts images while it is browsed, so the button was not needed) is an Ultimate's own file system (SD card, USB stick), read through the command interface's DOS target as GUI64 does, so it works with older firmware too (the software IEC drive's mount above needs 3.15). It lists the folder the Ultimate's DOS is in (it stays there while programs run, so U opens where it was left): folders (DIR), files with their extension as the type (D64, PRG ...), no blocks; the header shows the folder's path. RETURN or a double click goes into a folder or mounts a disk image (D64, D71, D81, DNP, G64, G71) on the Ultimate's drive (A, else B, as above) and shows that drive; PARENT goes up a folder, and on that drive after such a mount back to U. A program (`.PRG`) is run through the software IEC drive: Minibench sends that drive to the same folder (`CD:` and the folder's path, which firmware 3.14 and later take), goes to it, finds the program there (listed without `.PRG`) and runs it, so the program comes back to that drive and folder. Other files are not run from U (`ON U: FOLDERS, DISK IMAGES, PRG`). Names are listed up to 26 characters, in capitals; the whole name is read again when one is chosen. Without an Ultimate, U says `NO ULTIMATE (COMMAND INTERFACE)`. On firmware before 3.15, an image chosen on the software IEC drive is mounted from U's folder when it is there (above).

Entries such as `.` and `..`, when the drive lists them, work as directories too. Directories show no blocks (they are always 0). **The header is a navigation bar** ([GUI.md](GUI.md#the-navigation-bar-row-1-levels-and-the-way-back)): the back button at the left, `←` and the name of the level above (the directory gone down from, or the disk's name one level down; on the Ultimate's drive after a mount, the drive the image came from, `←U` or `←11`); then the level shown (the directory's name, the disk's at the top); at the right the drive and the disk's ID. Minibench keeps, for each drive, the directories gone down into (8 levels named) and the line chosen in each, so back comes to the directory it left, that line chosen. At the top of a drive there is **no back button**, and ←, DEL and P do nothing there (0.61; the user: "no backbutton needed when on root of the disk"; before, the arrow alone was shown where Minibench had started, as it did not know what was above). To make sure the top is the drive's root, the first time a drive is read at its top in a session Minibench sends it `CD//` quietly (a drive without directories refuses it, harmlessly); a path kept from before (the REU, MB64.CFG) is gone down again from the root, after a program too (0.60 trusted the drive to be where it was left after a program: on the Ultimate's software IEC drive the header said `MUSIC` over the root's list, and a `71,DIRECTORY ERROR` followed). On drive U the names come from the folder's path. The drive's answer appears at the bottom when it refuses (a 1541 says `31,SYNTAX ERROR`).

**Each drive keeps its place.** Switching to another drive (8-11, U) and back shows the list where it was: the chosen line and the first row, kept per drive while Minibench runs (`d_sel`, `d_top`). A disk mounted on a drive starts at its top. Coming back from a program keeps the place too, for the drive it is on (KEEP's `k_state`), and with xdos64 and an REU the whole place, after a reset too ([Coming back to the same place](#coming-back-to-the-same-place)).

The status line shows the blocks free and the number of files, `XDOS` when xdos64 is loaded, the machine in the right corner (`C64`; `U64` on an Ultimate 64, `U2` with a 1541 Ultimate II / II+ cartridge, `ULT` for an Ultimate whose firmware does not say which: only when the Ultimate's "Command Interface" is enabled in its menu; see `common/uci.inc`), the drive's error message when there is one, and how the last program ended when it ended with a BASIC error.

Left of each name is an icon: a folder (DIR), a window (a program), a disk (a disk image, `NAME.D64` ..., or a CBM partition), a page (SEQ, USR, REL and the rest). **A disk image has the disk icon by its extension alone, whatever its type** (0.60; the user: "disk images (here on drive 10) show document icon, it should be disk"): `.D64`, `.D71`, `.D81`, `.DNP` in any PETSCII case, a PRG, SEQ, USR or DIR (the Ultimate's software IEC drive lists them as files, sd2iec as DIR), the rule drive U already followed (where the type is the extension: also G64, G71). Before, only a PRG got it, so an image listed as SEQ or USR had the page. RETURN on one goes into it or mounts it, as before (also by its extension). The folder and the window are in the font ($0D, $0E); Minibench draws the page and the disk into the font's unused codes $E0 and $E1.

**EDIT** (E, and RETURN or a double click on a SEQ or USR file): the file opened in the [editor](EDITOR.md), txed64. Minibench runs `//:TXED64.R64` from its own drive (the root of an sd2iec or CMD drive, where TXED64.R64 is kept beside MB64) with the command line `TXED64 "NAME",T` (T the type: P, S or U) and `/Dn` when the file is on another drive ([SHELL.md](SHELL.md), Arguments). The editor loads the file; C= + Q in it comes back to Minibench, on the same file. Not on drive U (`EDIT: A PRG, SEQ OR USR FILE`).

**Fake folders: separators as folders** (0.55, 2026-12-12; the user: "this is really only needed for display of 'directories' to the user for browsing, everything else should work like before"). A **separator** is a directory entry, of any type (usually a 0-block DEL, `tools/dirsep.py`: our disks have `----TEXTS----`, `----MUSIC----`, `----SOUNDS----`, `----BIN----`, `----TOOLS----`, `----DEMOS----`, `----TESTS----`: [below](#the-disks-folders)), whose name starts and ends with two or more of the same one of `-` `=` `*`: `----DEMOS----`, `==GAMES==`, `-- LIBS --`, (no spaces before the first run or after the last). It heads the files after it, up to the next separator. A separator with **no label**, `--------` (only the runs, and spaces), is not a folder: it **ends** the folder before it, and the files after it are at the top level again (0.59; the user: "add empty separator at the end of this. this should make it go to the root directory again. this way new files will appear in the root"). Our .d81 and .d64 end with one after their last group, so a file saved later (written at the directory's end) shows at the top. When a list has separators, the top level shows the files in no folder (before the first separator, after an empty one), then a folder for each separator with a label, in their order: its **label** (the name without the runs and the spaces next to them), the folder icon, type `DIR`, no blocks. RETURN or a double click on one opens it: only the files between that separator and the next are listed, **from memory** (since 0.59; the user: "you may not need to reread directory"): the whole directory is read once and kept (up to 144 entries, the list's limit, separators counted: `fd_all`, 4.6 KB after HICODE, $79F0-$8C7F since 0.61), the list shown is made from it, so going into a folder and back out takes a frame or two, not a directory read; the directory is read again only when it may have changed (another drive or directory, SCAN, a start, after a program); the navigation bar shows the label as the level, the level above (the disk's or directory's name) on the back button; back (←, DEL, P, the back button) comes to the top level with the folder chosen and the list where it was. One level only: all the folders are side by side, none inside another. Separators are not shown inside a folder. Everything else works as before: running, opening, EDIT, the names (a file's real name), the drives; the **short list** applies inside a folder too (there without the "first file always": the disk's first file is kept at the top level). Real directories (DIR, CBM partitions) work as before; a real directory gone into from a fake folder starts at its own top level; coming back from it shows the top level. It applies on any drive but U, but makes sense on those without directories (1541, 1581, a disk image's). A disk with no separators lists exactly as before. **Running a program from a fake folder** comes back into the folder, the file chosen: with xdos64 and an REU from the place kept there ([below](#coming-back-to-the-same-place)); without them (0.61; the user: "running hello return to root") from KEEP: the folder's number and its complement in the two bytes after Minibench's own name (`k_shname`, 16 bytes, `//:MB64U` takes 8), the place in the folder in `k_state`; back out of it, the folder's line is found again and chosen. Opening a document from a fake folder gives the app the document (0.58 gave it the name of the file at the folder's place in the top level: MIDIPLAY said `FILE MUSIC`, `62, FILE NOT FOUND`). Code: `common/fakedir.inc` (the separator test, shared with the file chooser), `mb_fake`, `fd_filter`, `fd_save`, `fd_open`, `fd_up` in `mb/mb64.s`, about 0.5 KB.

### The disks' folders

Our disks (0.61's round, 2026-12-12; the user: "put .sn64 files in a folder", "found gm.in64. put it into music", the commands "should go to bin folder (xdos and CLI tools)", CLOCK and KEYS "are apps" and "can go into tools folder") are laid out in fake folders, display only (everything is still loaded by its name; `DISK_FILES`, `DISK_D81` in the Makefile):

| Where | .d81 | .d64 |
| --- | --- | --- |
| the top | MB64U (first), RELEASE.CHK, RELEASE2.CHK, README.TXT, the apps SONIDO64, MIDIPLAY, KLANG, TXED64, CHECKLIST, ISHOWSPEED, SYSINFO (`NAME.R64`), -APPS | the same without the .CHK lists, CHECKLIST, ISHOWSPEED, SYSINFO |
| TEXTS | the manual's texts | the same |
| MUSIC | GM.IN64, the MIDI files | GM.IN64, TOUR, NOCTURNE, PRELUDE |
| SOUNDS | Sonido64's tables (`.SN64`) | the same |
| BIN | the shells and commands: MB64, MB64M, XDOS64, IMON, AMON, AMON.APP, CHOOSE, INFO, FBLINE | the same without MB64M |
| TOOLS | CLOCK, KEYS (apps: `CLOCK.R64`, `KEYS.R64`) | - |
| DEMOS | PUZZLE, BOXES, UILAB, PLANETS, LISSAJOUS, BALLS | - |
| TESTS | HELLO, OOPS, TBUF | - |

Each ends with the empty separator `--------`, so a file saved later shows at the top. ISHOWSPEED and SYSINFO could go into TOOLS too (small utility apps); they stay at the top for now.

## Sounds

With xdos64 loaded (0.03 or later) Minibench has sounds, from the core's sound driver and its built-in table ([XDOS.md](XDOS.md#the-sound-driver)): TICK when the cursor keys move the chosen file, SELECT when a click chooses it and for another drive, ACTIVATE when a program runs, OPEN for going into a directory or an image and for E, ON and OFF for TURBO, BACK for PARENT, CLOSE for quitting, ERROR with a message that something is wrong (not a program, no Ultimate, ...). Without xdos64 it is quiet, and costs nothing. Before a program runs Minibench lets the last sound be heard (a fifth of a second) and silences the SID.

## Turbo (a U64)

On an **Ultimate 64** the button bar has **TURBO** (key `T`): the C64 at its own 1 MHz or at full speed (48 MHz), through the U64's turbo register (`$D031`: `POKE 53297,15` full, `POKE 53297,0` 1 MHz; on in the U64's menu, *Turbo Control: U64 Turbo Registers*). **Since 0.54 it has three settings**, `T` going OFF → AUTO → ON → OFF:

| Setting | The button | Minibench itself | A program it runs |
| --- | --- | --- | --- |
| **AUTO** (the default) | ` T:AUTO` | 1 MHz | full speed when it is **marked turbo-OK** (the letter `H`, [SYS.md](SYS.md#the-letters)), else 1 MHz |
| **ON** | ` TURBO `, lit (`COL_ON`) | full speed | full speed, marked or not (the user's choice) |
| **OFF** | ` TURBO ` | 1 MHz | 1 MHz, marked or not |

So an explicit OFF is obeyed: nothing goes fast. With AUTO, just before a program is run (RETURN, a document opened in its app, a `.APP`), Minibench takes the program's letters ([Its letters](#a-programs-letters-the-table-or-its-first-block): since 0.62 from the apps table when there is an `-APPS`, a program not in it having none; else from its first block, `PI+...` after BASIC's end or `REM+...`, line 20 of a `NAME.R64`) and sets `$D031` to 15 when they have `H`, else to 0; the program is then loaded and run at that speed. **Back in Minibench, the setting is as the user left it**: it is kept in KEEP's last byte (`$013E`, which programs leave alone) while the program runs, and Minibench sets the speed from it when it comes back (AUTO and OFF: 1 MHz, ON: full). At the first start (nothing kept) Minibench times the speed as before (how many loops one raster line takes, about 5 at 1 MHz; the register does not read back): fast is ON, else AUTO. The button shows only when Minibench finds a U64: mb64u always looks (its own Ultimate library), mb64 and mb64m only with xdos64 loaded. Elsewhere `T` does nothing and nothing changes. Which of our programs are marked, and why the others are not: [SYS.md](SYS.md#turbo-h-which-programs). About 210 bytes (0.54).

## Settings

In [mb/config.inc](https://github.com/lacanoid/sonido64/blob/main/mb/config.inc); change and rebuild:

- `MB_QUIT`: 0 (the default) leaves out the close box and the keys Q and C= + Q, so Minibench is the machine's shell; 1 puts them in (there is no QUIT button either way).
- `MB_ROMFONT`: 0 (the default) Sonido64's font; 1 the ROM's own, with PETSCII icons ([GUI.md](GUI.md), Fonts). `make` builds both: **mb64** and **mb64m** (mb64m on the .d81 only since 2026-12-12: the .d64 is full) (ROM font, 2 KB less: about 9.2 KB on disk, 37 blocks, and nothing at $3800). mb64m comes back to `//:MB64M`.
- `MB_DRIVE_U`: 1 (the default) drive U, the Ultimate's file system through its DOS target (`mb/ufs.inc`): the support for Ultimate firmware before 3.15, so the binaries work with both; 0 leaves it out (about 800 bytes smaller), and then an image on the software IEC drive mounts only with firmware 3.15 or later (`NEEDS FIRMWARE 3.15` otherwise).
- `MB_ULT_BUILTIN`: the Ultimate library (`common/ult.inc`: the command interface, drive U's commands, mounting): 1 built in, the build **mb64u** (about 11.7 KB on disk, 48 blocks, the first file on the disk, so `LOAD"*",8` starts it; it comes back to `//:MB64U`); 0 (the default: **mb64** and **mb64m**) xdos64's copy under the KERNAL ([SYS.md](SYS.md), The core), used when xdos64 is loaded. Without xdos64 those two have no drive U and no mounting (`U NEEDS XDOS64 LOADED (OR MB64U)`).
- `DCLICK`: the time for a double click, in frames.
- `SHELL_FILE`: the file Minibench is loaded again from when a program ends (with xdos64 and an REU it comes back from the REU instead, [XDOS.md](XDOS.md#the-reu)): `//:MB64` (`//:MB64U`, `//:MB64M` for those builds), `MB64` in the root directory on sd2iec and CMD drives, whatever directory the browsing left the drive in; a 1541 ignores the `//:`. If that fails, the launcher tries the name without `//:` (`MB64`) in the current directory. Keep MB64 in the root directory of an SD card or CMD partition. (VICE's host-folder drive does not take `//:`, so there Minibench comes back only from its own folder.)

## The short list

**Since 0.51** (decided 2026-12-12, the user; it replaces the planned "simple and all" views of 2026-12-11). Which view a directory opens in is decided once, when it is read: **the whole list when it fits on one screen** (20 files), where a short list hides more than it helps; **the short list when it is longer**, on any disk. The short list is:

- **the first file** on the disk (the one `LOAD"*",8,1` loads, whatever it is);
- **apps**: the files named `NAME.R64` ([RESOURCES.md](RESOURCES.md#program-files-app));
- **documents an app opens**: by their extension, from the apps table (`.MID`, `.IN64`, `.CHK`, `.TXT` ...), and the built-in `.MID`, `.SN64`, `.SON64`;
- **directories and disk images**.

Hidden: plain PRGs (most of any old disk), `.CFG` files, `-` files (`-APPS`), separators, files of a type alone (a USR file without a claimed extension) and the rest. The status line says which view: `12 OF 59 FILES` in the short list (`FILES` left out when the numbers are long enough to reach XDOS), `59 FILES` in the whole one.

**A** or **`.`** switches to the other view, and so does a click on the **`.` button** at the right end of the button row (0.60, columns 37-39; since 0.61 column 39 alone, no padding: [the button bar](#the-button-bar); the user: "in minibench i don't know if i am in short mode. add a visible button. can be short ('.'). make it toggle on '.' key."). The button is **lit** (`COL_ON`, as TURBO ON) while the short list is shown **and hides files**; plain in the whole list, and plain too when a short list happens to hide nothing (every file is an app, a document or a folder): lit means "files are hidden", which is what the user needs to know; `.` still switches there. The status line says it in numbers as well. A directory the user switched **keeps its view while they are in it**: reading it again, running a program and coming back (a bit of KEEP's `k_state`: the list's first row is under 128); another directory or drive opens in the view that fits it.

How: the whole directory is read as before; when the short list is wanted, the list is made the short one **in place**, in one pass over it (the files kept moved down, about 0.1 s for 144 files); the apps of a directory new to the table are read first (`READING n .R64 FILES...`), so their documents are in it. The whole list again is made from the directory kept (since 0.59, as the fake folders: no reading). About 330 bytes of code.

## Opening documents: the apps table

**Since 0.45** a program claims its documents in its resource lines (since 0.51 in the app itself, `NAME.R64`: `REM` lines after its `SYS` line, [RESOURCES.md](RESOURCES.md#program-files-app); before, a separate `NAME.APP`): `.MID` for MIDIPLAY, `.IN64` for KLANG, `.CHK` for CHECKLIST (`RELEASE.CHK`, the .d81's second file: [CHECKLIST.md](CHECKLIST.md)), `.TXT ,S ,U` for TXED64. Minibench keeps them in a small table in memory (32 programs, 64 document kinds), saved as one file, `-APPS`, in its home (`//:-APPS` on its drive) and read from there when it starts; a directory with apps (`NAME.R64`) it does not know yet is read as it is listed (`READING n .R64 FILES...`: each one's first block, up to BASIC's end, the app itself the program, its letters too, since 0.62), and `-APPS` written again; **F7** or the **SCAN** button makes the table again from every `.R64` in the folder (`7 APPS, SAVED`). How it is filled, what RETURN looks at first (an extension before a type) and the format of `-APPS`: [RESOURCES.md](RESOURCES.md#minibenchs-apps-table--apps). With no table at all the built-in rules hold: `.MID` in MIDIPLAY, `.SN64` in SONIDO64, SEQ and USR in TXED64, PRG run. A program is run from the drive its `.APP` was on (`//:NAME`, the root), with `/Dn` when the document is on another. Extensions are compared with their letters in any PETSCII case. E (edit) is TXED64 still, whatever the table says.

**An app, `NAME.R64`, is a program**: RETURN runs it as any PRG. **RETURN on a `.APP` runs its program** (since 0.48; for `.APP` files such as `AMON.APP`, the user: "clicking an .app prg file in minibench should just start its appropriate program"). On `NAME.APP` (a PRG, its name in any case) Minibench reads the file's lines (`READING`, no message: one block) and runs, with no arguments, as from the program's own icon: (1) **the file itself** when its first line is a `SYS` (a program with its resource lines as `REM` lines, [RESOURCES.md](RESOURCES.md#program-files-app); reading stops there, so a big one costs a block); (2) else the program of its **`^` line** (`^*:KLANG`: `//:KLANG` on the drive the `.APP` is on); (3) else **`NAME`** on the same drive, when a `$:NAME` listing finds it; else the status line says `NOPROG.APP NAMES NO PROGRAM`. The program comes back to Minibench on the `.APP`. A `NAME.R64` (an app made for run64, [RESOURCES.md](RESOURCES.md#program-files-app)) is a program and runs as itself. Both have the program icon (as before: the window). About 270 bytes.

The table costs about 1.4 KB of code and 1.4 KB of variables; it needs nothing but Minibench (no xdos64, no REU). A fuller one is for the core later.

### The first design (2026-12-10), for the record

A text file, `APPS`, edited in the editor as the shell's commands are ([COMMANDS.md](COMMANDS.md)), in the same format:

    ; name     spec          opens                 bits
    SONIDO64   *:SONIDO64    .SN64 .SON64 ,U       +PNEAJKG #TB
    TXED64     *:TXED64      .TXT .S ,S ,U ,P      +PNEAKLF #T
    SIDPLAY    U:/Usb0/c64/sidplay.prg .SID        !U #TL

On a line: the name, where the program is (a file spec, [COMMANDS.md](COMMANDS.md#file-specs-and-assigns)), `.EXT` an extension it opens, `,T` a CBM type it opens (`,S` SEQ, `,U` USR, `,P` PRG), and its capabilities, requirements and memory as letters ([SYS.md](SYS.md#the-letters)).

![A line of APPS word by word, and its letters as bits](img/diagrams/commands_line.svg)

Opening a document in Minibench: the first line whose `.EXT` matches the file's name, else the first whose `,T` matches its type; RETURN runs that program with the file's spec as the argument (as EDIT does now: SHELL.md, Arguments). E (edit) is the program that opens `,S`.

What was built instead: the `.APP` files, and `-APPS` the index made from them, a resource file in their format.

## Booting a program

**Since 0.62** (built for 0.61, released in 0.62; the user, 2026-12-12: "minibench should be able to boot a program", as the first run64's kmon64 `B` does, "for nasty programs that won't run right"). Some programs run right only on a machine as empty as after power-on: they expect the KERNAL's defaults, free memory everywhere, nothing resident. **B** or **SHIFT + RETURN** on a PRG boots it, and so does RETURN (or a double click, or a `.APP`) on a program whose letters have **`!B`** ([SYS.md](SYS.md#the-letters)), taken just before running it as below (the same look that finds `+H` for TURBO AUTO, so it is done once). No question is asked: B is the user's own choice, and `!B` is the program's.

### A program's letters: the table or its first block

**Since 0.62** (the user: "the program should store app's capabilities in -APPS. that way they can all be loaded once", "and look only if there is no -APPS. scan can figure this out"): the apps table keeps each app's letters (`+... !... #...`, up to 23 characters), read from `-APPS` at the start with the rest ([RESOURCES.md](RESOURCES.md#minibenchs-apps-table--apps)). Before a program is run (RETURN, a document opened, a `.APP`, B), Minibench takes its letters once (`pi_get`, `mb/boot.inc`):

- **There is an `-APPS`** (read at the start from Minibench's home, or saved since): **from the table alone**, the program found by its name (after its last `:`). `!B`: booted; `+H`: fast with TURBO AUTO. A program not in the table (a plain PRG, a command) has no letters: run normally, at 1 MHz with AUTO; B boots it. **Nothing is read from the disk**: no OPEN of the program before its LOAD, on any machine.
- **There is none**: from the program's first block (`pi_scan`, as 0.61 did on every RUN): an OPEN on its drive and up to 256 bytes, `PI+...` after BASIC's end or `REM+...` (line 20 of a `NAME.R64`).

The letters of new apps are found where the table's documents are: a directory's `.R64` files the table lacks are read as the directory is listed (line 20 is in their first block), and **F7**, **SCAN**, reads them all again; both write `-APPS` with them. A program's letters changed on the disk (an app rebuilt) are seen after SCAN. Cost: 768 bytes of BSS (24 a program), 47 bytes in MAIN, 195 in HICODE.

How (`mb/boot.inc`, as kmon64's `B` with run64's `autostart64`): Minibench keeps its place (the REU, `MB64.CFG`), sets the speed for the program (TURBO AUTO: 1 MHz unless it has `H`), gives the machine back as BASIC knows it, waits until the keys are let go, clears KEEP's `SH` and the nucleus's `XD` (so on the fresh machine no shell or core is found, and nothing comes back), copies a **fake cartridge** to $8000 (`CART_COLD`: the cold and warm start addresses, `CBM80` at `CART_SIG`, the stub, the program's name and drive) and resets (`JMP (RESETV)`). RAM at $8000 is kept through a reset, and the KERNAL's reset, finding `CBM80`, jumps through $8000 before anything else. The stub first takes the signature away (the next reset is a normal one), then starts the machine as the KERNAL's reset and BASIC's cold start do: `IOINIT`, `RAMTAS` (pages 0, 2 and 3 cleared; its memory test leaves the RAM as it was, the stub too), `RESTOR`, `CINT`, BASIC's vectors, its RAM, the power-on banner and `NEW`. It copies its loader to the tape buffer (a long program may load over $8000) and that loads the program as `LOAD"NAME",8` (to $0801, `SEARCHING FOR`, `LOADING` shown), sets BASIC's pointers as RUN after a LOAD does and runs it. A load that fails shows the drive's message (its error channel read, the LED stops) and BASIC's error (`?FILE NOT FOUND ERROR`), then READY. The program ends where it ends (BASIC, a reset): Minibench is loaded again by hand, or by the next start, at the place kept.

Not on drive U, a fake folder or a file that is not a PRG: `BOOT: A PRG, NOT ON U`. Size: HICODE ($79F0-$7C08 in 0.61, with `pi_scan` moved there from MAIN; 0.62 adds the table's letters, above): the key, the stub (about 200 bytes, 143 of them the loader with room for a 32-character name), about 540 bytes in all; MAIN is 97 bytes smaller for it.

## How a program is run and how Minibench comes back

In short: Minibench leaves a 200-byte launcher at $0334-$03FB and points BASIC's READY vector ($0300) at it, then loads and RUNs the file from the directory the drive is in. When the program ends through BASIC, the launcher brings Minibench back: from the REU when xdos64 keeps it there, else from disk (`//:MB64`, then `MB64`; `MB64U` and `MB64M` for those builds), which shows the list as it was. Holding RUN/STOP while the program ends stays in BASIC.

The details, and what a program has to do (and leave alone) to come back, are in [RUNNING.md](RUNNING.md).

## Coming back to the same place

(0.57, 2026-12-12; the user: "if rebooted, it would come up in the exact same directory with the right highlighted file".) KEEP holds only a few bytes of the place while a program runs. Minibench also keeps the **whole place**, where it survives a reset: the drive, the directory's path (the navigation bar's levels, up to 8 of 16 characters), the fake folder and the place above it, the chosen file **by its name** (its line as a hint), the list's first row, the view, TURBO, and the disk's name and ID to check it against.

- **In the REU**, with xdos64 and an REU: a block of one page, `MB64.STATE`, kept by xdos64 in XDOS's partition ([MEMORY.md](MEMORY.md#more-memory-later)). Written a second after the place last changed (a few milliseconds), before a program is run, and on quitting. It survives a reset, not a power-off.
- **On disk**, `MB64.CFG` on Minibench's own drive, in the directory the drive was started in (`//:` on sd2iec and CMD): the same block as a PRG of one block. Written on quitting, and before a program is run when the last write was 10 minutes ago or more, or not yet since the start; it is for after a power-off, when the REU has lost the block. Scratched, then saved (no `@:`, for the 1541's sake); a write that fails (a write-protected disk, no drive) is let be. With `MB_CFG_TEXT = 1` (`mb/config.inc`) it is written as `WORD VALUE` lines instead (`DRIVE 8`, `DISK NAME ID`, `PATH /GAMES/SUB`, `FOLDER 2`, `FILE NAME`, `INDEX 3`, `TOP 0`, `VIEW SHORT`, `TURBO AUTO`; read tolerantly: words not known and bad values passed over), about 1.1 KB more code, 4 blocks more in the file: not the default for now.

**At any start** (back from a program, a LOAD after a reset, a fresh start): the REU's block if there is one; else, when not back from a program, `MB64.CFG`; else as before (KEEP). Minibench then goes to the drive (U only with an Ultimate), down the path again with `CD//` and `CD:NAME` (after a reset or a LOAD: the drive may have been reset; back from a program the drive is still there), reads the directory, and chooses the file by its name. **The disk is checked**: a disk whose name and ID differ, a path that is gone, a drive not there: the top of that drive, or of Minibench's own drive, without a message. Without xdos64's REU and without `MB64.CFG` everything is as before.

**After a reset** the C64 does not start Minibench by itself: load it again (`LOAD"MB64",8` and `RUN`, or a boot file) and it comes up where it was. (KEEP survives a reset too, so without the REU block a LOAD after a reset comes back with KEEP's place, as before; `MB64.CFG` is read only when KEEP has nothing, after a power-off.)

Limits: drive U's folder is the Ultimate's own (its DOS target keeps it until the Ultimate is switched off), so it is not saved; a directory name longer than 16 characters, or a path deeper than 8 levels, comes back to the top; `MB64.CFG` is a new file on the disk, so in a fake folder's list it shows in the last folder (a 1541, 1581 or image puts it in the directory's first free entry). Code: `mb/persist.inc`, in HICODE: about 0.95 KB (the REU, the path, the name; 0.1 KB of it the disk file), 1.1 KB more with the text format.

## Shared with Sonido64

`common/`: `theme.inc` (all the colours, in one place to change), `font.inc` (the chars14_mac codes and the `fcode`/`stext` macros), `text.inc` (text output and numbers), `ports.inc` (control ports, mouse movement, the pointer sprite).
