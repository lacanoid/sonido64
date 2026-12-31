# Minibench (bench)

A small shell for the C64 in the style of KLING: it lists the files on the current drive and runs the one chosen. When the program ends, Minibench comes back by itself.

<img src="img/screens/minibench.png" alt="Bench U 0.63: the top of the .d81, its apps and fake folders, the drive buttons, the blocks free" width="640">

## Starting

`make all` builds the disks, `build/sonido64.d81` and the smaller `build/plain.d64` ([BUILD.md](BUILD.md)): the first file is **RUN64** ([RUN64.md](RUN64.md)), so `LOAD"*",8` and `RUN` start it (in VICE: drag the image in), and it starts Minibench (ubench, with the Ultimate library built in, in SYSTEM: the system's colours from the boot sector first, xdos64 too when the preferences say so); **README.TXT** (the .d81) is the first thing to open. **A C128** starts it by itself: the disk has a C128 boot block (run64's, `boot`) that loads the first file (RUN64), switches to C64 mode and runs it. With **JiffyDOS**, SHIFT + RUN/STOP alone does it: it loads the first file on the disk and runs it.

## Use

**The list** has the layout of the Ultimate's own menu: the name from column 2 (up to 26 characters: sd2iec and the Ultimate's IEC drive give names longer than a 1541's 16), then the icon, the type, and the size in blocks at the right; a `*` before the name marks a file not closed, a `<` after the type a locked one; column 39 holds the scroll bar. **An app shows without `.R64`, its type `APP`** (0.60, less clutter): a PRG named `NAME.R64` (the extension in any PETSCII case) is listed as `NAME`, type `APP`, the program icon. Display only: its real name is used for everything else (running it, the apps table, the place kept in `MB64.CFG`, EDIT, the command line a launched program gets). Decided as each row is drawn (`file_ends` on the name, about 70 bytes in `draw_list`; nothing kept per file). The file chooser (`common/chooser.inc`) still shows the whole name. **A disk image's type is `DIR`** (0.83; the chooser too), as sd2iec lists it, when the drive says PRG or SEQ: told as its icon is.

![Minibench's screen: the list's columns](img/diagrams/minibench_screen.svg)


| Key | What it does |
| --- | --- |
| CRSR up/down | choose a file |
| CRSR right | into the chosen folder (a DIR, a partition, a disk image, a fake folder), as the Ultimate's menu; on a file nothing |
| CRSR left | out: the parent, as ←; in a folder opened in place, closes it |
| F3/F5 | a page up/down |
| HOME, SHIFT + CLR/HOME | the first file (the list back at the top) |
| RETURN, R | run the chosen file (a PRG), or open a document in the program that claims it ([Opening documents](#opening-documents-the-apps-table)): by its extension first (`.MID` in MIDIPLAY of any type, `.SN64` in KLING, `.IN64` in KLANG, `.TXT` in READ), then by its type (SEQ, USR in READ); a PRG with a claimed extension has the document icon (the Ultimate's menu copies files as PRG); on a DIR, or a [disk image](#disk-images), go into it |
| E | edit the chosen file (PRG, SEQ, USR) in txed64 |
| C | [CLI](CLI.md), from Bench's own drive, on the drive shown (`CLI /D9`); its `X` comes back (0.83; not on plain.d64, which has no CLI) |
| D | [DESK](DESK.md), the desktop of icons; its end comes back (0.86; not on plain.d64) |
| M | the chosen file's [menu](#the-file-menu) (the right button's) |
| B, SHIFT + RETURN | [boot](#booting-a-program) the chosen program (a PRG): a reset, then it is loaded and run on the empty machine; Minibench does not come back; on a disk image, [the whole disk](#booting-a-disk) (0.82) |
| SHIFT + B | boot [the disk in drive 8](#booting-a-disk) (0.82) |
| P, DEL, ← | back up (the navigation bar's back button): the parent directory, or out of a disk image or a fake folder; on drive 8 after an image booted from another drive, back to that drive; nothing at a drive's top |
| 8, 9, 0, 1 | drive 8, 9, 10, 11 (the buttons 8 9 10 11; the current one is lit); the current drive's key or button reads the directory again (after changing the disk) |
| F7 | nothing (SCAN until 0.78): the apps table is made by PREFS's SCAN ([PREFERENCES.md](PREFERENCES.md#the-apps-page)) or `UPDATEDB`; Bench reads the new `-APPS` when it starts again after them |
| A, . | the other view: the [short list](#the-short-list) or the whole directory (the `.` button) |
| SPACE, +, - | a fake folder's [disclosure triangle](#disclosure-triangles): SPACE opens or closes the chosen folder (its files shown below it), `+` opens, `-` closes; on a file shown so, SPACE and `-` close its folder, chosen |
| Q, C= + Q | quit to BASIC (`RUN` starts Minibench again): only with `MB_QUIT = 1` |

![What RETURN does with each kind of file](img/diagrams/minibench_open.svg)


Mouse (1351 in port 1): click a file to choose it, double-click it to run it; click a fake folder's triangle (columns 0-1 of its row) to open or close it; click a button; the scroll bar at the right (while the list is longer than the screen), as a desktop's: the arrows scroll the list a line, the track above or below the thumb a page, again and again while the button is held (the track's until the thumb reaches the pointer), and the thumb can be dragged; the thumb's size is the share of the list on the screen. Scrolling leaves the chosen file chosen (the keys bring it back on the list); the back button at the left of the header (the navigation bar) backs up; the close box at the top left and the QUIT button quit (with `MB_QUIT = 1`). The right button on a file chooses it and opens its [menu](#the-file-menu) at the pointer. Joystick (port 2, or port 1 until a mouse is seen): the cursor keys and RETURN, in the list and in the menus (0.82; [GUI.md](GUI.md)): up/down choose (held: repeated), right into a folder, left out of it, fire RETURN. Left and right work once a push, not repeated: held they would run through several folders.

### The file menu

0.69: to open a file in the editor or an app not the default's. The right button on a file, or M, pops up (`common/popup.inc`, at once: built from the apps table in memory, no disk, no effect; in VICE the menu is on the screen 2 frames after the press):

```
 OPEN                 the default (RETURN's)
 OPEN WITH READ       each other app that claims it (its extension or type), up to 3
 EDIT                 a PRG, SEQ or USR, in txed64 (E)
 BOOT                 a PRG, a disk image (B)
 MOUNT A, MOUNT B     a disk image on the Ultimate's IEC drive: in its drive A or B,
                      by the command MOUNT (0.86); Bench comes back where it was
 GET INFO...          the GETINFO program (below)
```

A fake folder has OPEN only. CRSR and RETURN, or the pointer and a click (the button held and let go on an item, or a click then a click); RUN/STOP, ← or a click outside close it, the list as it was. In HICODE (about 1.5 KB with `common/popup.inc`, run from HICODE and HIBSS: `PU_HISEG`); its saved cells and items at $4600-$48FF, the file's images there being dead after `copy_parts`.

**Programs** (CLI, READ, the apps) are found in `C:`, `ACC:`, `APP:` and home (0.84; [INSTALL.md](INSTALL.md#programs-in-folders)).

**GET INFO...** (as the Mac's Finder) runs `//:GETINFO` through the launcher with the file's name and drive, and Bench comes back after it. GETINFO is a separate program, graphical (mac64's skin): the name, its kind (APP, PRG, document), type, blocks, drive; for a PRG its load address and the machine it is for (`$0801 C64`, `$1C01 C128`, `$1001 VIC/264`, ..., else `ML`: `common/loadaddr.inc`); what it opens, its letters (CAN, NEEDS, WRITES, word by word) and resource lines; for a document the app it opens in and the others. **The letters are toggles**: a click on one (or CRSR to it and SPACE) switches it off or on in place (a letter switched off is the letter in lower case, [SYS.md](SYS.md#the-letters)), then APPLY (A) writes the file's first block back, asked first (`common/sector1.inc`: U1, B-P, U2; the length and the chain unchanged). Only letters in the first block. In the drive's current directory: a 1581's root (header 40/0), a 1541's or 1571's (18/0), or a 1581 partition selected with `/0:NAME` (the drive then reads only the partition's own tracks: its first is the header); files in fake folders are in the root. Where the drive has no blocks (a folder of files: sd2iec's card, the Ultimate's IEC drive, VICE's host folder) APPLY says `THIS DRIVE HAS NO BLOCKS HERE`. CMD native subdirectories are not looked for. OPEN (O) opens it as Bench would, OK (RETURN, RUN/STOP, ←, the close box) goes back. Not INFO, the shell's command for the machine ([CLI.md](CLI.md#commands)).

### The button bar

Row 23 ([GUI.md](GUI.md#controls), small buttons):

```
 RUN  [ 8 9 10 11 ]  TURBO              .
```

The strip has a grey cell each side, columns 7-17 (`[` `]` above), two cells of paper to RUN and TURBO; a click on an outer cell is the nearest drive (7: 8, 17: 11).

RUN and TURBO (a U64 only) with their padding, a space each side; the drives `8 9 10 11` (columns 8-16) and `.` (column 39) small buttons without it: the drives one grey strip, one space apart, the current one's digits lit (`COL_SEL`), the others' key digit yellow; `.` lit (`COL_ON`) while the whole list shows (hidden files too). TURBO at column 20, the rest paper up to `.`. A click on a drive is its digits and the space after them (8: columns 8-9, 9: 10-11, 10: 12-14, 11: 15-16); on `.` column 39 only, at the screen's edge where the pointer stops; on the paper nothing.

## Directories

On drives with directories (sd2iec, CMD HD / FD / RAMLink, VICE's host-folder drive), a DIR entry is gone into with `CD:NAME`, a disk image the same way (sd2iec), and back (←, the back button) sends `CD←` (`CD` and the left arrow, the CMD form sd2iec also takes). On an Ultimate with the Command Interface enabled, a disk image booted (B; until 0.83 one opened too) on its software IEC drive (the number $DF1B reports, 11 by default) is **mounted on the Ultimate's emulated drive** (the one of A and B that is on with the lower number, so 8 when either is; BENCH and MB64, through xdos64's library: A if it is on, else B), and Minibench shows that drive: the image's programs run from there like from any disk, fast loaders and all. To do it Minibench asks the software IEC target for the image's path on the Ultimate's file system (GET_FATNAME), changes the DOS target's directory to it (CHANGE_DIR) and mounts the file by its own name (MOUNT_DISK, on the drive GET_DRVINFO reports on). With both drives off it says `THE ULTIMATE'S DRIVES ARE OFF`. If the Ultimate refuses, the status line shows `COULD NOT MOUNT`, the step that failed (1 the path, 2 the directory, 3 the mount) and its answer (for example `3 90,DRIVE NOT PRESENT` when drive A is off or not at 8). Step 1 needs Ultimate firmware **3.15** or later, the first with GET_FATNAME (an older one: `COULD NOT MOUNT 1`). Without the Command Interface (the corner says `C64`) or on another drive, an image is gone into with `CD:`. PARENT on that drive goes back to the drive the image came from (until Minibench is loaded again after a program). Images on other drives (sd2iec) are gone into with `CD:` as before.

**Drive U** (the Ultimate's file system through the command interface, for firmware before 3.15) is gone since 0.78: the software IEC drive's partitions and folders do its work. ubench builds the library with `ULT_OLDFW = 0` (`common/ult.inc`; xdos64 keeps the old calls).

Entries such as `.` and `..`, when the drive lists them, work as directories too. Directories show no blocks (they are always 0). **The header is a navigation bar** ([GUI.md](GUI.md#the-navigation-bar-row-1-levels-and-the-way-back)): the back button at the left, `←` and the name of the level above (the directory gone down from, or the disk's name one level down; on the Ultimate's drive after a mount, the drive the image came from, `←11`); then the level shown (the directory's name, the disk's at the top); at the right the drive and the disk's ID. Minibench keeps, for each drive, the directories gone down into (8 levels named) and the line chosen in each, so back comes to the directory it left, that line chosen. At the top of a drive there is **no back button**, and ←, DEL and P do nothing there. To make sure the top is the drive's root, the first time a drive is read at its top in a session Minibench sends it `CD//` quietly (a drive without directories refuses it, harmlessly); a path kept from before (the REU, MB64.CFG) is gone down again from the root, after a program too (a drive is not trusted to be where it was left). The drive's answer appears at the bottom when it refuses (a 1541 says `31,SYNTAX ERROR`).

**Each drive keeps its place.** Switching to another drive (8-11) and back shows the list where it was: the chosen line and the first row, kept per drive while Minibench runs (`d_sel`, `d_top`). A disk mounted on a drive starts at its top. Coming back from a program keeps the place too, for the drive it is on (KEEP's `k_state`), and with xdos64 and an REU the whole place, after a reset too ([Coming back to the same place](#coming-back-to-the-same-place)).

**xdos64 at start**: started from BASIC without the nucleus, Bench runs XDOS64 from its drive first, once, unless PREFS's LOAD XDOS64 AT START is OFF ([PREFERENCES.md](PREFERENCES.md#the-systems-preferences-a-few-bytes-in-the-boot-sector)).

The status line shows the blocks free and the number of files, `XDOS` when xdos64 is loaded, the machine in the right corner (`C64`; `U64` on an Ultimate 64, `U2` with a 1541 Ultimate II / II+ cartridge, `ULT` for an Ultimate whose firmware does not say which: only when the Ultimate's "Command Interface" is enabled in its menu; see `common/uci.inc`), the drive's error message when there is one, and how the last program ended when it ended with a BASIC error. A program that did not come back is xdos64's to tell, at boot ([XDOS.md](XDOS.md#the-crash-record)).

Left of each name is an icon: a folder (DIR), a window (a program), a disk (a disk image, `NAME.D64` ..., or a CBM partition), a page (SEQ, USR, REL and the rest). **A disk image has the disk icon by its extension alone, whatever its type**: `.D64`, `.D71`, `.D81`, `.DNP`, `.G64`, `.G71` in any PETSCII case, a PRG, SEQ, USR or DIR (the Ultimate's software IEC drive lists them as files, sd2iec as DIR). RETURN on one goes into it (also by its extension). The folder and the window are in the font ($0D, $0E); Minibench draws the page and the disk into the font's unused codes $E0 and $E1.

**EDIT** (E; RETURN or a double click on a SEQ or USR file too, when no app claims it): the file opened in the [editor](EDITOR.md), txed64. Minibench runs `//:TXED64.R64` from its own drive (the root of an sd2iec or CMD drive, where TXED64.R64 is kept beside BENCH) with the command line `TXED64 "NAME",T` (T the type: P, S or U) and `/Dn` when the file is on another drive ([SHELL.md](SHELL.md), Arguments). The editor loads the file; C= + Q in it comes back to Minibench, on the same file. Other types: `EDIT: A PRG, SEQ OR USR FILE`.

**Fake folders: separators as folders** (0.55): for display only, everything else works as before. A **separator** is a directory entry, of any type (usually a 0-block DEL, `tools/dirsep.py`: our disks have `----TEXTS----`, `----MUSIC----`, `----SOUNDS----`, `----BIN----`, `----TOOLS----`, `----DEMOS----`, `----TESTS----`: [below](#the-disks-folders)), whose name starts and ends with two or more of the same one of `-` `=` `*`: `----DEMOS----`, `==GAMES==`, `-- LIBS --`, (no spaces before the first run or after the last). It heads the files after it, up to the next separator. A separator with **no label**, `--------` (only the runs, and spaces), is not a folder: it **ends** the folder before it, and the files after it are at the top level again. Our .d81 and .d64 end with one after their last group, so a file saved later (written at the directory's end) shows at the top. When a list has separators, the top level shows the files in no folder (before the first separator, after an empty one), then a folder for each separator with a label, in their order: its **label** (the name without the runs and the spaces next to them), the folder icon, type `DIR`, no blocks. RETURN or a double click on one opens it: only the files between that separator and the next are listed, **from memory**: the whole directory is read once and kept (up to 144 entries, the list's limit, separators counted: `fd_all`, 4.6 KB after HICODE), the list shown is made from it, so going into a folder and back out takes a frame or two, not a directory read; the directory is read again only when it may have changed (another drive or directory, a start, after a program); the navigation bar shows the label as the level, the level above (the disk's or directory's name) on the back button; back (←, DEL, P, the back button) comes to the top level with the folder chosen and the list where it was. One level only: all the folders are side by side, none inside another. Separators are not shown inside a folder. Everything else works as before: running, opening, EDIT, the names (a file's real name), the drives; the **short list** applies inside a folder too (there without the "first file always": the disk's first file is kept at the top level). Real directories (DIR, CBM partitions) work as before; a real directory gone into from a fake folder starts at its own top level; coming back from it shows the top level. It applies on any drive, but makes sense on those without directories (1541, 1581, a disk image's). A disk with no separators lists exactly as before. **Running a program from a fake folder** comes back into the folder, the file chosen: with xdos64 and an REU from the place kept there ([below](#coming-back-to-the-same-place)); without them from KEEP: the folder's number and its complement in the two bytes after Minibench's own name (`k_shname`, 16 bytes, `//:UBENCH` takes 8), the place in the folder in `k_state`; back out of it, the folder's line is found again and chosen. Opening a document from a fake folder gives the app the document. Code: the separator test in `common/fdir.inc` (`common/fakedir.inc` for the choosers without `CH_FDIR`), `mb_fake`, `fd_filter`, `fd_save`, `fd_open`, `fd_up` in `mb/mb64.s`, about 0.5 KB.

**How the directory is read** (0.81): through the file API's `f_dir`, a line a call, made a record by `common/fdir.inc` ([FILEAPI.md](FILEAPI.md#its-users-082)): with xdos64 its files library, the bus at 1 MHz inside each call only, the list's work between lines at Bench's speed; without it, or with XDOS64S, the stub (`common/fstub.inc`, its own 1 MHz switch).

### Disk images

A file is a disk image by its extension (`.D64 .D71 .D81 .DNP .G64 .G71`), whatever its type and size. **A cut name** (0.82; the user: "disk images on big disks not recognised as such, they appear as big SEQ files"): since firmware 3.15 the Ultimate's IEC drive cuts long names to 16 characters, the extension with them. So a file whose name has 16 characters or more and no extension is an image when it has as many blocks as one (`im_sz`: 683-692 and 768-778 `.D64`, 1303-1314 `.G64`, 1366-1383 `.D71`, 3200-3238 `.D81`). A `.DNP` with a cut name is not known (any size). RETURN goes **into** it with `CD`, as into a folder, on the Ultimate's IEC drive too (0.83; the user: "opening them should then just CD to them, not mount them"; before, it was mounted on drive 8). [B](#booting-a-disk) still mounts it, since a booted disk must be drive 8. A drive that cannot go into an image says `THIS DRIVE CANNOT OPEN DISK IMAGES`.

### Big files

(0.82; the user: "big files: ask before opening in editor".) A file of more than 96 blocks (24 KB, `BIG_BLKS`) about to be opened in TXED64 (27.6 KB of text, each line 4 bytes more than on the disk) or READ (26.25 KB) is asked first: `158 BLOCKS MAY NOT FIT. OPEN IT?`, NO (lit) and YES under its row; Y, or anything else for no.

### Partitions and big drives

(0.75.) A drive with more than one partition (the Ultimate's software IEC drive, CMD HD/FD, sd2iec with more than one) shows them at its top as folders, `#SD`, `#RAMDISK`; RETURN goes into one (`CP n`, its root), back at its root says `←PARTITIONS`. In a partition the navigation bar shows the whole path (`SD/MUSIC/BONZILLOSCOPE`), 65535 blocks free shows `16 MB+ FREE`, names of 16 characters that are the same get `(1)`, `(2)`. Going up: `CD←`, else `CD:..`, else the path again from the root. The design, what each drive supports, the code (`common/parts.inc`, `mb/mbparts.inc`, in HICODE3 at $4900-$4FFF): [PARTITIONS.md](PARTITIONS.md).

### Disclosure triangles

**Since 0.64**, for the fake folders only. At the top level each fake folder has a **triangle** before its name (column 1, where a file has its `*`): **closed** ▸, its files not shown, or **open** ▾, its files listed right below it, **indented** two columns (their names cut to 24 characters), part of the list: chosen, run, opened, edited (E), booted (B) like the files at the top, by their real names. **Opening and closing**: a click on the triangle (columns 0-1 of the folder's row; the folder chosen too), or with the folder chosen **SPACE** (open or close), **`+`** (open), **`-`** (close); on a file shown in an open folder, SPACE and `-` close that folder and choose it (CRSR left/right stay a page up/down, F3/F5 too). RETURN or a double click on the folder still goes **into** it, and back comes out to the top with the folders as they were. The list is made again from the directory kept (`rd_view`: no reading), the folder's line stays where it was.

- **Which files show**: what going into the folder would show. In the short view, an open folder's files are kept by the folder's own size: a folder that fits on a screen shows them all but `-` and `.CFG` files, a longer one its short list; the whole list (`.`) shows them all. The top level's view is decided by its own files and folders, not counting those shown in open folders (so opening BIN on the .d81 does not turn the top into the short list).
- **The counts**: `N OF M FILES` counts the rows of the list as it is, the files shown in open folders included.
- **Kept**: an open/closed bit for each of the first 16 folders, **per drive** (`fd_opn`, 2 bytes a drive; a folder after the 16th has no triangle and only opens by going into it), kept while Minibench runs (another drive and back, into a real directory and back). **Across a program**: in KEEP (two bytes after the folder's in `k_shname`'s spare room, checked with the folder's complement) and in the place kept ([below](#coming-back-to-the-same-place): the REU's block and `MB64.CFG`, the block's version 2). Running a file from an open folder comes back to it, chosen, the folder open. The text form of `MB64.CFG` (`MB_CFG_TEXT`) does not keep them.
- **Not on real directories** (DIR entries, CBM partitions): their rows have no triangle. The bits are the drive's, so a directory of that drive with separators of its own shows its folders open or closed by the same bits.
- **The glyphs**: drawn by Minibench into chars14_mac's spare codes $E2 (closed, pointing right) and $E3 (open, pointing down), `CH_DISCLOSE` and `CH_DISCLOSE_ON` ([GLYPHS.md](GLYPHS.md#controls)); mb64 (the ROM font) shows `+` and `-`, as tree views do.
- **Cost** (ubench): 367 bytes of code, 45 bytes of variables and 144 in HIBSS (`f_ind`: each row's folder). Code: `fd_filter`, `fd_bit`, `k_fold`, `v_keep`, `draw_list` in `mb/mb64.s`.

### The disks' folders

Our disks are laid out in fake folders, display only (everything is still loaded by its name; `disks/main.disk`, `disks/plain.disk`, [BUILD.md](BUILD.md)):

| Where | sonido64.d81 | plain.d64 |
| --- | --- | --- |
| the top | RUN64 (first; hidden by Bench), README.TXT, INSTALLER, the apps KLING, MIDIPLAY, KLANG, ORGEL, HARMONIX, DRUM, PREFS, SYSINFO, TASKS, LANGUAGES, DESK (`NAME.R64`), -APPS, -DESK, -ICONS | RUN64, KLING, MIDIPLAY, KLANG, -APPS |
| TEXTS | the manual's texts | - |
| HELP | the help pages, CALC.MD | - |
| MUSIC | the MIDI files, ORGEL's, HARMONIX's and DRUM's examples | TOUR, NOCTURNE, CHAIN |
| SOUNDS | KLING's tables (`.SN64`), but UI.SN64 | the same |
| MATH | CALC's .CAL examples | - |
| LESSONS | CARDS, and where the lessons are | - |
| BIN | the shell commands (`disks/bin.group`: IMON, CLI, CHOOSE, INFO, PIP, ASSIGN ...) | - |
| PATCHES | PATCH64's patch files; after them the C128 programs (CLI128, PREFS128, IMON128) | - |
| TOOLS | TXED64, READ, CALC, ALARM CLOCK, KEYCAPS, PALETTE, NETUTIL, DISKUTIL (apps), still run by name | - |
| DEMOS | PUZZLE, BOXES, LISSAJOUS, BALLS, DEEPNOTE (PLANETS, RASTER on the CLI disk) | BOXES, LISSAJOUS, BALLS, DEEPNOTE, KEYCAPS |
| TESTS (the diagnostics disk) | SCRTEST, HELLO, OOPS, TBUF, REGEX, UILAB | - |
| SYSTEM | the system's files, so they do not clutter: Bench (UBENCH, BENCH, MB64), GETINFO, XDOS64, CLI.APP, FBLINE (feedback builds), GM.IN64, UI.SN64; all loaded by name, so where they are listed changes nothing | UBENCH, XDOS64S, GM.IN64, UI.SN64 |

Each ends with the empty separator `--------`, so a file saved later shows at the top.

## Sounds

With xdos64 loaded Minibench has sounds, from the core's sound driver and its built-in table ([XDOS.md](XDOS.md#the-sound-driver)): TICK when the cursor keys move the chosen file, SELECT when a click chooses it and for another drive, ACTIVATE when a program runs, OPEN for going into a directory or an image and for E, ON and OFF for TURBO, BACK for PARENT, CLOSE for quitting, ERROR with a message that something is wrong (not a program, no Ultimate, ...). Without xdos64 it is quiet, and costs nothing; quiet too when the system's sounds are off (the tiny preferences, `KEEP_PREFS` bit 4: PREFS, [PREFERENCES.md](PREFERENCES.md#the-map)), from its next start. Before a program runs Minibench lets its sound be heard to the end (`sfx_busy`: the disk's I/O stops the IRQ that plays it), then silences the SID. **At each start** `sid_off` (`common/sidoff.inc`) silences every SID, `$D420` and `$D500` too, with or without the driver, so a voice a program left gated does not sound on in Bench.

## Effects

`MB_FX`, every build: with xdos64 and an REU, the grow from the chosen file's row, in the colour BASIC's screen will have, before any program runs (RETURN, an app, a document opened, a booted one: `keep_place`), and the TV switched on, to Bench's paper, when Bench comes back; in $4000-$45FF, lent to the part ([XDOS.md, Effects](XDOS.md#effects)). Off with PREFS's EFFECTS (`KD_NOFX`). Without the part: nothing, no wait. About 105 bytes, and 31 for the sound's wait.

## Turbo (a U64)

On an **Ultimate 64** the button bar has **TURBO** (key `T`): the C64 at its own 1 MHz or at full speed (48 MHz, an Elite-II 64), through the U64's turbo register (`$D031`: `POKE 53297,15` full, `POKE 53297,0` 1 MHz; on in the U64's menu, *Turbo Control: U64 Turbo Registers*). It has three settings, `T` going OFF → AUTO → ON → OFF:

| Setting | The button | Minibench itself | A program it runs |
| --- | --- | --- | --- |
| **AUTO** (the default) | ` T:AUTO` | full speed | full speed when it is **marked turbo-OK** (the letter `H`, [SYS.md](SYS.md#the-letters)), else 1 MHz |
| **ON** | ` TURBO `, lit (`COL_ON`) | full speed | full speed, marked or not (the user's choice); BASIC after QUIT too |
| **OFF** | ` TURBO ` | 1 MHz | 1 MHz, marked or not |

So an explicit OFF is obeyed: nothing goes fast. **Disk I/O is at 1 MHz whatever the setting** (at 48 MHz a file read a byte at a time gets single wrong bytes, [SYS.md](SYS.md#turbo-h-which-programs)). xdos64 does it for every program and loads Bench and programs at 1 MHz ([XDOS.md](XDOS.md#the-turbo)); what follows is Bench's fallback without xdos64, hooked only when xdos64's guard is not in IOPEN (`tb_xd`): while Bench runs it hooks the KERNAL's OPEN, CLOSE, CHKIN, CHKOUT, CLRCHN, CLALL, LOAD and SAVE vectors (`tb_hook`); each runs at 1 MHz, and Bench's speed comes back after it when no file is the input or output (`DFLTN`, `DFLTO`: the keyboard and the screen), so CHRIN and CHROUT between CHKIN and CLRCHN stay slow. That covers the directory, `-APPS`, MB64.CFG, the boot sector and a program's letters. The vectors are put back as found before a program runs and on QUIT. **A program is loaded at 1 MHz**: Minibench sets 0 and puts an 18-byte stub at $03EE-$03FF (the tape buffer's end, past the launcher; asserted) into BASIC's IGONE, so at the program's first statement, its SYS, the stub sets its speed and puts IGONE back; a booted one (B) gets its speed from the boot loader after its LOAD. About 300 bytes. With AUTO, just before a program is run (RETURN, a document opened in its app, a `.APP`), Minibench takes the program's letters ([Its letters](#a-programs-letters-the-table-or-its-first-block): from the apps table when there is an `-APPS`, a program not in it having none; else from its first block, `PI+...` after BASIC's end or `REM+...`, line 20 of a `NAME.R64`) and sets `$D031` to 15 when they have `H`, else to 0; the program is then loaded and run at that speed. **Back in Minibench, the setting is as the user left it**: it is kept in KEEP's preference byte (`KEEP_PREFS` bits 0-1, `$013E`: the system's turbo, set in PREFS too and saved in the boot sector) while the program runs, and Minibench sets the speed from it when it comes back (OFF: 1 MHz, AUTO and ON: full). At the first start, when KEEP had no preferences and the boot sector none of ours, Minibench times the speed (how many loops one raster line takes, about 5 at 1 MHz; the register does not read back): fast is ON, else AUTO. The button shows only when Minibench finds a U64: ubench always looks (its own Ultimate library), bench and mb64 only with xdos64 loaded. Elsewhere `T` does nothing and nothing changes. **Turbo registers off**: Minibench asks `tb_find` (`common/turbo.inc`, below) at each start; when the speed cannot be switched (*Turbo Control* Off or Manual in the U64's menu) the button is dimmed (`COL_FRAME`) and `T` or a click says `ENABLE TURBO REGISTERS IN THE U64 MENU`. *TurboEnable Bit* works too: `$D030` bit 0 is set first. Which of our programs are marked, and why the others are not: [SYS.md](SYS.md#turbo-h-which-programs).

## Room

Bench is full, and must slim down. Making room, in this order (the user, 2026-12-18): **(b)** the REU build (UBENCH) keeps features the cheaper builds (BENCH, MB64) leave out, as finding does; **(a)** rarely used parts loaded from the disk when needed; **(c)** KICK64's stub moved from $8000. And code trimmed wherever it can be.

## Settings

In [mb/config.inc](https://github.com/lacanoid/sonido64/blob/main/mb/config.inc); change and rebuild:

- `MB_QUIT`: 0 (the default) leaves out the close box and the keys Q and C= + Q, so Minibench is the machine's shell; 1 puts them in (there is no QUIT button either way).
- `MB_ROMFONT`: 0 (the default) KLING's font; 1 the ROM's own, with PETSCII icons ([GUI.md](GUI.md), Fonts). `make all` builds both: **bench** and **mb64** (the ROM font, nothing at $3800, and `MB_SMALL`, below; on the .d81 only). mb64 comes back to `//:MB64`.
- `MB_ULT_BUILTIN`: the Ultimate library (`common/ult.inc`: the command interface, mounting): 1 built in, the build **ubench** (the one RUN64 starts; it comes back to `//:UBENCH`); 0 (the default: **bench** and **mb64**) xdos64's copy under the KERNAL ([SYS.md](SYS.md), The core), used when xdos64 is loaded. Without xdos64 those two do not mount images.
- `MB_SMALL`: 1 for **mb64**, the small Bench (0.65; sizes: [SIZES.md](SIZES.md)). It keeps the triangles and TURBO, the list, the keys, the mouse and the scroll bar, paging, drives 8-11, directories and disk images, fake folders, the short list, RETURN (a program run, a document opened through `-APPS` or the built-in rules, EDIT), coming back (KEEP's few bytes: the drive, the folder, the line). It leaves out, each an option of its own (`mb/config.inc`; the triangles and TURBO can go too: `MB_TRIANGLES`, `MB_TURBO`, 0.3 KB, 0.6 KB): BOOT (`MB_BOOT`: B, SHIFT + RETURN, `!B` run as any program), and the place kept in the REU and MB64.CFG (`MB_PERSIST`). `!B` is not looked at (the program runs as any).
- `DCLICK`: the time for a double click, in frames.
- `SHELL_FILE`: the file Minibench is loaded again from when a program ends (with xdos64 and an REU it comes back from the REU instead, [XDOS.md](XDOS.md#the-reu)): `//:BENCH` (`//:UBENCH`, `//:MB64` for those builds), `BENCH` in the root directory on sd2iec and CMD drives, whatever directory the browsing left the drive in; a 1541 ignores the `//:`. If that fails, the launcher tries the name without `//:` (`BENCH`) in the current directory. Keep BENCH in the root directory of an SD card or CMD partition. (VICE's host-folder drive does not take `//:`, so there Minibench comes back only from its own folder.)

## The short list

Which view a directory opens in is decided once, when it is read: **the whole list when it fits on one screen** (20 files), where a short list hides more than it helps, but **without the system's own files** (names starting with `-`, such as `-APPS`, and `.CFG` files, such as `MB64.CFG`); **the short list when it is longer**, on any disk. Both count as the short view (the `.` button lit when files are hidden, `19 OF 20 FILES`); **A** or **`.`** gives the whole list, every file, in either case. The short list is:

- **the first file** on the disk (the one `LOAD"*",8,1` loads, whatever it is);
- **apps**: the files named `NAME.R64` ([RESOURCES.md](RESOURCES.md#program-files-app));
- **documents an app opens**: by their extension, from the apps table (`.MID`, `.IN64`, `.CHK`, `.TXT` ...), and the built-in `.MID`, `.SN64`;
- **directories and disk images**.

Hidden: plain PRGs (most of any old disk), `.CFG` files, `-` files (`-APPS`), separators, files of a type alone (a USR file without a claimed extension) and the rest. The status line says which view: `12 OF 59 FILES` in the short list (`FILES` left out when the numbers are long enough to reach XDOS), `59 FILES` in the whole one.

**A** or **`.`** switches to the other view, and so does a click on the **`.` button** (column 39, [the button bar](#the-button-bar)). The button is **lit** (`COL_ON`, as TURBO ON) while **the whole list** is shown, hidden files too, and plain in the short list. The status line says it in numbers as well. A directory the user switched **keeps its view while they are in it**: reading it again, running a program and coming back (a bit of KEEP's `k_state`: the list's first row is under 128); another directory or drive opens in the view that fits it.

How: the whole directory is read as before; when the short list is wanted, the list is made the short one **in place**, in one pass over it (the files kept moved down, about 0.1 s for 144 files); the apps of a directory new to the table are read first (`READING n .R64 FILES...`), so their documents are in it. The whole list again is made from the directory kept (as the fake folders: no reading). About 330 bytes of code.

## Opening documents: the apps table

A program claims its documents in its resource lines (in the app itself, `NAME.R64`: REMX lines after its `SYS` line, [RESOURCES.md](RESOURCES.md#program-files-app)): `.MID` for MIDIPLAY, `.IN64` for KLANG, `.CHK` for CHECKLIST (`RELEASE.CHK`, on the diagnostics disk: [CHECKLIST.md](CHECKLIST.md)), `.CAL` for CALC (its programs, [CALC.md](CALC.md#cal-files)), `.TXT .MD ,S ,U` for READ (the .d81; [READ.md](READ.md)), `.CFG .BAT .CMD .BAS` for TXED64. Minibench keeps them in a small table in memory (32 programs, 64 document kinds), saved as one file, `-APPS`, in its home (`//:-APPS` on its drive) and read from there when it starts; PREFS's SCAN ([PREFERENCES.md](PREFERENCES.md#the-apps-page)) or `UPDATEDB` makes it again from every `.R64`. How it is filled, what RETURN looks at first (an extension before a type) and the format of `-APPS`: [RESOURCES.md](RESOURCES.md#minibenchs-apps-table--apps). With no table at all the built-in rules hold: `.MID` in MIDIPLAY, `.SN64` in KLING, SEQ and USR in TXED64, PRG run. A program is run from the drive its `.APP` was on (`//:NAME`, the root), with `/Dn` when the document is on another. Extensions are compared with their letters in any PETSCII case. An override line in `-APPS` (set on PREFS's TYPES page, [PREFERENCES.md](PREFERENCES.md#the-types-page)) names a kind's app and wins over the first claimer. E (edit) is TXED64 still, whatever the table says. A kind with a run switch (`.FOR/R`, [RESOURCES.md](RESOURCES.md#minibenchs-apps-table--apps)) gets RUN as its menu's first item (RETURN and a double click do it) and OPEN, without the switch, second.

**An app, `NAME.R64`, is a program**: RETURN runs it as any PRG. **RETURN on a `.APP` runs its program** (such as `CLI.APP`'s). On `NAME.APP` (a PRG, its name in any case) Minibench reads the file's lines (`READING`, no message: one block) and runs, with no arguments, as from the program's own icon: (1) **the file itself** when its first line is a `SYS` (a program with its resource lines as `REM` lines, [RESOURCES.md](RESOURCES.md#program-files-app); reading stops there, so a big one costs a block); (2) else the program of its **`^` line** (`^*:KLANG`: `//:KLANG` on the drive the `.APP` is on); (3) else **`NAME`** on the same drive, when a `$:NAME` listing finds it; else the status line says `NOPROG.APP NAMES NO PROGRAM`. The program comes back to Minibench on the `.APP`. A `NAME.R64` (an app made for run64, [RESOURCES.md](RESOURCES.md#program-files-app)) is a program and runs as itself. Both have the program icon (the window).

The table costs about 1.4 KB of code and 1.4 KB of variables; it needs nothing but Minibench (no xdos64, no REU). A fuller one is for the core later.

### The first design (2026-12-10), for the record

A text file, `APPS`, edited in the editor as the shell's commands are ([COMMANDS.md](COMMANDS.md)), in the same format:

    ; name     spec          opens                 bits
    KLING      *:KLING       .SN64 .SON64 ,U       +PNEAJKG #TB
    TXED64     *:TXED64      .TXT .S ,S ,U ,P      +PNEAKLF #T
    SIDPLAY    U:/Usb0/c64/sidplay.prg .SID        !U #TL

On a line: the name, where the program is (a file spec, [COMMANDS.md](COMMANDS.md#file-specs-and-assigns)), `.EXT` an extension it opens, `,T` a CBM type it opens (`,S` SEQ, `,U` USR, `,P` PRG), and its capabilities, requirements and memory as letters ([SYS.md](SYS.md#the-letters)).

![A line of APPS word by word, and its letters as bits](img/diagrams/commands_line.svg)

Opening a document in Minibench: the first line whose `.EXT` matches the file's name, else the first whose `,T` matches its type; RETURN runs that program with the file's spec as the argument (as EDIT does now: SHELL.md, Arguments). E (edit) is the program that opens `,S`.

What was built instead: the `.APP` files, and `-APPS` the index made from them, a resource file in their format.

## Booting a program

As the first run64's kmon64 `B` does, "for nasty programs that won't run right" (the user, 2026-12-12). Some programs run right only on a machine as empty as after power-on: they expect the KERNAL's defaults, free memory everywhere, nothing resident. **B** or **SHIFT + RETURN** on a PRG boots it, and so does RETURN (or a double click, or a `.APP`) on a program whose letters have **`!B`** ([SYS.md](SYS.md#the-letters)), taken just before running it as below (the same look that finds `+H` for TURBO AUTO, so it is done once). No question is asked: B is the user's own choice, and `!B` is the program's.

### Booting a disk

(0.82; the user, 2026-12-25: "booting a disk image file should mount the image on drive 8 and reboot the machine, so that it loads the first program".) **B**, or BOOT in the file menu, on a [disk image](#disk-images): the place is kept as on quitting (first: the disk in drive 8 may be Bench's own), the image goes on the Ultimate's drive as with RETURN (one in drive 8 of an sd2iec: `CD` into it), its directory is read, then the machine is reset and `LOAD":*",8,1` and `RUN` are typed. **SHIFT + B** does it with the disk that is in drive 8; when Bench's own drive is 8 too, `MB64.CFG` is not written (the disk there may be the game's): the place is kept in the REU alone. Nothing is asked. A disk whose directory cannot be read is not booted (the drive's words stay).

The reset is the one below, but the stub writes the LOAD line on the screen and puts RETURN, `RUN`, RETURN in the keyboard buffer, then ends as BASIC's cold start does: the file is loaded by BASIC's own LOAD, so one that loads over the tape buffer or the vectors starts too. `:*`, not `*`: on a 1541 that is the last file loaded. 1 MHz whatever TURBO says, all SIDs silent, no KEEP, no core, `CBM80` gone.

`BOOT: NO ULTIMATE DRIVE IS NUMBER 8`: the image went on another number. `BOOT: THE IMAGE MUST BE ON DRIVE 8`: an image in a drive that is not the Ultimate's nor 8. Not in the small builds (`MB_BOOT` 0: MB64, the plain disk's).

### A program's letters: the table or its first block

The apps table keeps each app's letters (`+... !... #...`, up to 23 characters), read from `-APPS` at the start with the rest ([RESOURCES.md](RESOURCES.md#minibenchs-apps-table--apps)). Before a program is run (RETURN, a document opened, a `.APP`, B), Minibench takes its letters once (`pi_get`, `mb/boot.inc`):

- **There is an `-APPS`** (read at the start from Minibench's home, or saved since): **from the table alone**, the program found by its name (after its last `:`). `!B`: booted; `+H`: fast with TURBO AUTO. A program not in the table (a plain PRG, a command) has no letters: run normally, at 1 MHz with AUTO; B boots it. **Nothing is read from the disk**: no OPEN of the program before its LOAD, on any machine.
- **There is none**: from the program's first block (`pi_scan`): an OPEN on its drive and up to 256 bytes, `PI+...` after BASIC's end or `REMX +...` (line 20 of a `NAME.R64`).

The letters of new apps are found where the table's documents are: PREFS's SCAN (or `UPDATEDB`) reads every `.R64` and writes `-APPS` with them; a program's letters changed on the disk (an app rebuilt) are seen after that SCAN. Cost: 768 bytes of BSS (24 a program), 47 bytes in MAIN, 195 in HICODE.

How (`mb/boot.inc`, as kmon64's `B` with run64's `autostart64`): Minibench keeps its place (the REU, `MB64.CFG`), sets the speed for the program (TURBO AUTO: 1 MHz unless it has `H`), gives the machine back as BASIC knows it, waits until the keys are let go, clears KEEP's `SH` and the nucleus's `XD` (so on the fresh machine no shell or core is found, and nothing comes back), copies a **fake cartridge** to $8000 (`CART_COLD`: the cold and warm start addresses, `CBM80` at `CART_SIG`, the stub, the program's name and drive) and resets (`JMP (RESETV)`). RAM at $8000 is kept through a reset, and the KERNAL's reset, finding `CBM80`, jumps through $8000 before anything else. The stub first takes the signature away (the next reset is a normal one), then starts the machine as the KERNAL's reset and BASIC's cold start do: `IOINIT`, `RAMTAS` (pages 0, 2 and 3 cleared; its memory test leaves the RAM as it was, the stub too), `RESTOR`, `CINT`, BASIC's vectors, its RAM, the power-on banner and `NEW`. It copies its loader to the tape buffer (a long program may load over $8000) and that loads the program as `LOAD"NAME",8` (to $0801, `SEARCHING FOR`, `LOADING` shown), sets BASIC's pointers as RUN after a LOAD does and runs it. A load that fails shows the drive's message (its error channel read, the LED stops) and BASIC's error (`?FILE NOT FOUND ERROR`), then READY. The program ends where it ends (BASIC, a reset): Minibench is loaded again by hand, or by the next start, at the place kept.

The stub is `common/bootstub.inc`, shared with the command `BOOT` ([CLI.md](CLI.md#commands)), which does the same from the shells.

**The fake cartridge, shared with KICK64** (0.70): the boot stub's header is KICK64's (`cart_hdr`, `common/cartstub.inc`). And with KICK64 there and staying (`KD_KICK`, [CARTRIDGE.md](CARTRIDGE.md#kick64-the-boot-cartridge-built)) Bench writes KICK64's stay stub (42 bytes, `cart_stub`, the ROM's own bytes) to $8000 at its start, before every program it runs (RETURN, apps, documents, EDIT, the file menu, GETINFO: all through `sys_back`'s `quit_hook`) and on its way out, so a reset in a program it started brings KICK64 back. Not for a booted program: its own stub goes over it, and after it starts nothing of ours is left, by design. Bench itself leaves $8000-$802F alone (HICODE $7300-$7FFF, HICODE2, the place and the boot, and HIBSS from $8030: `mb/mb64.cfg`), so a reset while Bench is on screen brings KICK64 back too. Cost: 99 bytes (ubench, bench, mb64; the same blocks).

Not on a fake folder or a file that is neither a PRG nor a disk image: `BOOT: A PRG OR A DISK IMAGE`. Size: in HICODE, about 540 bytes (the stub about 200, 143 of them the loader with room for a 32-character name).

## How a program is run and how Minibench comes back

In short: Minibench leaves a 186-byte launcher at $0334-$03ED and points BASIC's READY vector ($0300) at it, then loads and RUNs the file from the directory the drive is in. When the program ends through BASIC, the launcher brings Minibench back: from the REU when xdos64 keeps it there, else from disk (`//:BENCH`, then `BENCH`; `UBENCH` and `MB64` for those builds: KEEP keeps the name, the launcher puts the `//:` before it), which shows the list as it was. Holding RUN/STOP while the program ends stays in BASIC.

The details, and what a program has to do (and leave alone) to come back, are in [RUNNING.md](RUNNING.md).

## Coming back to the same place

After a reboot, Bench comes up in the same directory with the same file chosen. KEEP holds only a few bytes of the place while a program runs. Minibench also keeps the **whole place**, where it survives a reset: the drive, the directory's path (the navigation bar's levels, up to 8 of 16 characters), the fake folder and the place above it, the drive's open fake folders, the chosen file **by its name** (its line as a hint), the list's first row, the view, TURBO, and the disk's name and ID to check it against.

- **In the REU**, with xdos64 and an REU: a block of one page, `MB64.STATE`, kept by xdos64 in XDOS's partition ([MEMORY.md](MEMORY.md#more-memory-later)). Written a second after the place last changed (a few milliseconds), before a program is run, and on quitting. It survives a reset, not a power-off.
- **On disk**, `MB64.CFG` on Minibench's own drive, in the directory the drive was started in (`//:` on sd2iec and CMD): the same block as a PRG of one block. Written on quitting, and before a program is run when the last write was 10 minutes ago or more, or not yet since the start; it is for after a power-off, when the REU has lost the block. Scratched, then saved (no `@:`, for the 1541's sake); a write that fails (a write-protected disk, no drive) is let be. With `MB_CFG_TEXT = 1` (`mb/config.inc`) it is written as `WORD VALUE` lines instead (`DRIVE 8`, `DISK NAME ID`, `PATH /GAMES/SUB`, `FOLDER 2`, `FILE NAME`, `INDEX 3`, `TOP 0`, `VIEW SHORT`, `TURBO AUTO`; read tolerantly: words not known and bad values passed over), about 1.1 KB more code, 4 blocks more in the file: not the default for now.

**At any start** (back from a program, a LOAD after a reset, a fresh start): the REU's block if there is one; else, when not back from a program, `MB64.CFG`; else as before (KEEP). Minibench then goes to the drive, down the path again with `CD//` and `CD:NAME` (after a reset or a LOAD: the drive may have been reset; back from a program the drive is still there), reads the directory, and chooses the file by its name. **The disk is checked**: a disk whose name and ID differ, a path that is gone, a drive not there: the top of that drive, or of Minibench's own drive, without a message. Without xdos64's REU and without `MB64.CFG`: KEEP's place.

**After a reset** the C64 does not start Minibench by itself: load it again (`LOAD"BENCH",8` and `RUN`, or a boot file) and it comes up where it was. (KEEP survives a reset too, so without the REU block a LOAD after a reset comes back with KEEP's place; `MB64.CFG` is read only when KEEP has nothing, after a power-off.)

Limits: a directory name longer than 16 characters, or a path deeper than 8 levels, comes back to the top; `MB64.CFG` is a new file on the disk, so in a fake folder's list it is in the last folder (a 1541, 1581 or image puts it in the directory's first free entry); it is listed only in the whole list (`.`), as `-APPS`. Code: `mb/persist.inc`, in HICODE: about 0.95 KB (the REU, the path, the name; 0.1 KB of it the disk file), 1.1 KB more with the text format.

## Shared with KLING

`common/`: `theme.inc` (all the colours, in one place to change), `font.inc` (the chars14_mac codes and the `fcode`/`stext` macros), `text.inc` (text output and numbers), `ports.inc` (control ports, mouse movement, the pointer sprite).

## Planned

- **A SHELL button** (the user, 2026-12-29: "bench could have a button which could let you switch to another shell such as cli (in the right directory), desk, ..."): a small menu, CLI, DESK, IMON, CARDS, the one chosen started in the folder shown. For 0.87, with a command that switches the shell; it needs room here first ([Room](#room)).
