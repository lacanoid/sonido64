# Preferences: the system's and the shell's

**Built**: the system's tiny preferences, kept in KEEP, filled by the shells (and RUN64), saved in the boot sector, set by **PREFS 0.16** (`PREFS.R64`, title PREFERENCES, at the top of the main, CLI and MIDI disks; PREFS128 on the C128 disks): [below](#the-smallest-ones-in-keep). **Planned**: the capabilities kept with them ([below](#kept-together-with-the-capabilities-in-memory)). What the user said: "its for system preferences and shell (minibench) preferences. minibench goes into its file. system preferences go somewhere safe, so they stick around after reboot."

## Two kinds, two places

| Kind | What | Kept in |
| --- | --- | --- |
| **The shell's** (Minibench) | its view (the short list), the sounds, where it comes back to | its own file, `MB64.CFG` ([RESOURCES.md](RESOURCES.md#program-files-app)) |
| **The system's** | a few bytes, the same for every program: the colours, turbo, enable bits | KEEP in memory, and **the boot disk's boot sector** (below) |

## The system's preferences: a few bytes, in the boot sector

The first run64 keeps them there: its boot sector (track 1, sector 0, the C128's boot block; our disks carry it, `boot/bootsect.s`, the sector marked used in the BAM) has, after the name `RUN64` at byte 7, four bytes at **byte 17**, which run64's `c/config` reads with `U1` and `B-P 2 17`:

| Byte | run64's name | What | On our disks now |
| --- | --- | --- | --- |
| 17 | `bootctl` | the control byte: `$80` 80 columns (the VDC), `$40` run in C64 mode | `$00` |
| 18 | `bootbgc` | the background colour | 6 |
| 19 | `bootfgc` | the text colour | 1 |
| 20 | `bootexc` | the border colour | 6 |
| 21- | | the program to boot, to a zero (`:*`) | `:*` |

We keep run64's layout, so a run64 disk and ours agree; ours are after the name ([On the disk](#on-the-disk-the-boot-sector)).

- **Load xdos64 at start**: `KP_NOCORE`, **0 = on**, so a fresh KEEP and old boot sectors give the default. RUN64 and KICK64 run XDOS64 before the shell; **Bench**, started any other way (`LOAD"UBENCH",8`, an Ultimate's menu), runs XDOS64 from its drive before it draws anything when the nucleus (`XD`) is not there, **once** a session (`KT_XTRIED`, set before XDOS64 runs, cleared by a start that finds the nucleus; not there on the disk: Bench goes on at once). imon and CLI do not (CLI puts xdos64's REU part itself).
- **The theme is the system's** (decided 2026-12-12, the user: "theme is selected per system and apps display the one most appropriate of those they support. theme for apps is chosen at build time."): `KP_DARK`. Which themes an app has is chosen when it is built (`make THEME=...`, [GUI.md](GUI.md)); an app built with both shows the one the system asks for.
- **The colours: what is there at the start is the default.** A shell takes the border, background and text colours **as it finds them** at its first start (`$D020`, `$D021`, `COLOR` $0286), and every program puts them back when it goes back to BASIC, so the screen looks as before. PREFS changes them and saves them in the boot sector.
- **Activity on the border**: when on, long work flickers the border as a tape load does: the macro `ACTIVITY` (`common/prefs.inc`, 9 bytes: `KEEP_PREFS` bit 2 set, `INC $D020`) at each step, the colour put back when the work ends. In Minibench's directory read (each entry), READ's and CHECKLIST's file reads (each 256 bytes) and MIDIPLAY's (each 256 bytes of a MIDI file and of the sounds). It works where the busy pointer cannot: without a mouse, and it shows the work is moving. (Not inside the KERNAL's own LOAD: no code of ours runs there.)

## The smallest ones in KEEP

KEEP ($0110-$013E, [SHELL.md](SHELL.md#the-launcher)) is the one place every program leaves alone that **survives a reset** (RAMTAS clears pages 0, 2 and 3, not page 1) and needs neither the core nor a REU. Its last **9 bytes**, `KEEP_TINY` ($0136-$013E), are the tiny preferences (the launcher's two shell names are 12 bytes each to make room).

### The map

| KEEP | Name (sys.inc) | What |
| --- | --- | --- |
| $0136 | (`KEEP_TINY`) | bit 0 `KT_XTRIED` (XDOS64 tried at a start, its nucleus not found since; not saved), bit 1 `KT_BUS` (FAST DISK off, 0.17; not saved); the rest kept for more (0) |
| $0137 | `KEEP_MARK` | `P` when the bytes after it are there: set by the shell that filled them (or RUN64, or the boot sector's copy); a shell that finds no `SH` in KEEP clears it |
| $0138-$0139 | `KEEP_DRIVES` | the kinds of drives 8-11, a nybble each ([SYS.md](SYS.md#capabilities); saved) |
| $013A | `KEEP_DRIVE` | the default drive, 8 + the low nybble (8-23); bit 4 the effects off (`KD_NOFX`: Bench's grow and TV); bit 5 KICK64 not back at every reset (`KD_NOSTAY`: its STAY off, [CARTRIDGE.md](CARTRIDGE.md#kick64-the-boot-cartridge-built)); bit 6 KICK64 staying (`KD_KICK`: its state, never saved, [SYS.md](SYS.md)); bit 7 `KD_SHELL4`: the shell to start is CARDS or the disk's own |
| $013B | `KEEP_PREFS2` | four fields of 2 bits: 0-1 the shell to start (0 Bench, 1 imon, 2 CLI, 3 DESK; 4 CARDS, 5 the disk's own: `KEEP_DRIVE`'s bit 7 and 0, 1 here), 2-3 the mouse's speed (0 normal, 1 fast, 2 faster, 3 slow), 4-5 the double-click time (0 normal, 1 long, 2 longer, 3 short), 6-7 key repeat (0 the cursors and space: the KERNAL's, 1 all keys, 2 none) |
| $013C | `KEEP_COLS` | the border (high nybble), the background (low) |
| $013D | `KEEP_COLS+1` | the text colour (high nybble), the mouse pointer (low) |
| $013E | `KEEP_PREFS` | bits 0-1 turbo (0 OFF, 1 AUTO, 2 ON), 2 activity on the border, 3 xdos64 not loaded at start (`KP_NOCORE`), 4 the system's sounds off, 5 the dark theme, 6 80 columns (a C128's VDC), 7 the mouse in port 2 |

The bit and field names are in `common/prefs.inc` (`KP_TURBO KP_ACT KP_NOCORE KP_QUIET KP_DARK KP_80COL KP_PORT2`, `KD_NOFX KD_NOSTAY`, `K2_SHELL K2_MSPD K2_DCLK K2_REP`). Every program may read them (valid when `KEEP_MARK` is `P`); only the shells, RUN64 and PREFS write them.

**Used now**: the colours (`prefs_colours`, called by `sys_back`, so every app puts them back on the way to BASIC, and by imon and CLI when they are left; the pointer's colour, in every program with a pointer), TURBO (the system's default; xdos64's launch and Minibench's button), the key repeat (`prefs_repeat`, by every shell at its start and by PREFS on USE), the activity on the border, the system's sounds off, load xdos64 at start, the effects, KICK64's STAY, the theme (CALC, REGEX), the shell to start (RUN64). INFO shows them. **Kept for the programs to come, used nowhere yet**: 80 columns, the mouse's port, the mouse's speed, the double-click time.

<a id="the-disks-own-shell"></a>
**The disk's own shell** (5, `DISK'S` in PREFS; 0.86): its file's name, up to 12 letters and a 0, at `$F0` of the boot sector (`BB_SHELL`), so any program can be the shell a disk starts. `tools/bootprefs.py IN OUT 'CHECKLIST.R*'` writes it; `bb_shell` (`common/runboot.inc`) reads it, for RUN64 and KICK64. No name there: Bench. Not the name at byte 21: that is the file the C128 loads first, RUN64.

**Who fills them**: RUN64 ([RUN64.md](RUN64.md)) when it starts the system; a shell started without it, when `KEEP_MARK` is not `P` (`prefs_fill` in `sh_start`, `common/launcher.inc`): the colours as it finds them, the shell's theme's pointer colour and dark bit, TURBO AUTO, the rest 0. Minibench then also reads **the boot sector** of the drive it came from (`bb_read`, `bb_take`, only at that first start), and takes ours from it, else run64's colours (bytes 18-20). imon, CLI and CHECKLIST take only the colours as found.

**Other spare places**, for more tiny ones: the drive bytes' bits 5-7 (`k_dev`, `k_shdev`, `k_updev`: drives are 8-30), `k_len`'s bit 7. Not kept through a reset, but left alone by convention: the tape buffer's end after the launcher and HOME ($03FC-$03FF), for preferences of the session only.

### On the disk: the boot sector

run64's bytes 17-20 stay as they are. Ours are in the room after run64's name: the name `:*` and its 0 at $15-$17, and run64's code starts at $22, so **$1A-$21**, 8 bytes, hold `P` (the mark) and `KEEP_MARK+1`-`KEEP_PREFS` as KEEP has them. One read of $00-$21 (34 bytes) has `CBM`, `RUN64`, run64's colours and ours. They count only when run64's name ends (its 0) before $1A: **a boot name of at most 4 characters**. run64's `setup` writes up to 10 characters there; a longer name hides ours (not taken, and PREFS says so rather than write over the name).

**PREFS** writes them: SAVE reads the sector (`U1`), checks `CBM` and `RUN64` and the name's room, `B-P` to byte 18 and those 16 bytes (run64's three colours, the name as it was, ours), `U2`, and reads the error channel each time. A write-protected disk, a disk without run64's sector, a long boot name, a disk error: said on the status line, the settings used only (in KEEP until the power goes off).

### PREFS 0.03

`PREFS.R64` (`cmds/prefs.s`, title PREFERENCES; the ROM font, light or dark): a row for each setting, its value as a button at the right: BORDER, BACKGROUND, TEXT, MOUSE POINTER (a colour field: RETURN, SPACE or a click opens the chooser of 16 swatches, [GUI.md](GUI.md) Colour fields, `common/swatch.inc`), TURBO (ULTIMATE 64), BORDER WHEN BUSY, LOAD XDOS64 AT START, SYSTEM SOUNDS, EFFECTS, THEME, 80 COLUMNS (C128), MOUSE IN, SHELL AT START (BENCH IMON CLI DESK CARDS DISK'S), MOUSE SPEED, DOUBLE-CLICK, KEY REPEAT (CURSORS ALL NONE), DEFAULT DRIVE (8-23), KICK64 AT RESETS, FAST DISK (ULTIMATE) (0.17: [FASTDISK.md](FASTDISK.md); `KT_BUS` in `KEEP_TINY`'s first byte, so until power-off, not saved). The cursor keys choose a row (up, down) and step its value (right, SPACE, RETURN, + on; left, - back); a click on a row steps it; an ON/OFF row is a toggle button, ON lit (`COL_ON`).

- **USE** (U) puts them in KEEP (the key repeat at once; the colours when the next program goes back to BASIC) and closes PREFS.
- **SAVE** (S) uses them and writes the boot sector of the drive PREFS came from, says SAVED for a second and closes (a disk it cannot write: said, PREFS stays).
- **QUIT** (Q, RUN/STOP, the close box) leaves what was not used.
- **REBOOT** (R, at the right) uses them and starts RUN64 again from PREFS's drive as after a reset (READY BASIC's own again, `NERROR`; KEEP kept), so RUN64 starts the shell and the core the settings name. Changed since the last SAVE, it asks first: `SAVE CHANGES?  YES  NO  CANCEL`.

Started without them in KEEP (no shell ran it), it starts from the colours as it finds them. Turbo and 80 columns are shown on every machine. It does not write run64's boot name. About 10 KB, 40 blocks.

<img src="img/screens/prefs.png" alt="PREFS: the settings as RUN64 left them, BORDER chosen" width="640">

**PREFS128** (PREFS128 0.05, [C128.md](C128.md#c128-mode-built)): the same bytes, USE and SAVE in the 128's own mode, text only (40 or 80 columns), the shell shown with its C128 build (`IMON (C128: IMON128)`); TURBO and LOAD XDOS64 AT START (the C64's) kept as they are, not shown.

### The APPS page

Four pages, a tab each on the tab bar ([GUI.md](GUI.md#the-tab-bar-row-23-a-programs-views)): **PREFS** (P), the settings above, **APPS** (A), **TYPES** (T) and [**ASSIGNS**](#the-assigns-page) (G). APPS is the apps table, `-APPS` on PREFS's drive ([RESOURCES.md](RESOURCES.md#minibenchs-apps-table--apps)), a line an app: its name, its letters ([SYS.md](SYS.md#the-letters)), the documents it opens; the cursor keys scroll it (up, down a line; left, right, F3, F5 a page; HOME the top), the scroll bar in column 39. **SCAN** (S) makes it again as `UPDATEDB` does (`cmds/appscan.inc`, shared): every `NAME.R64` of the drive's current directory read, each app shown as it is read, `-APPS` written (`13 APPS, -APPS SAVED`); RUN/STOP stops it before anything is written (`STOPPED, -APPS KEPT`). SCAN keeps `-APPS`'s override lines whose app is still there and claims the kind.

- `PREFS /APPS` opens on the APPS page, `PREFS /TYPES` on the TYPES page; `PREFS /SCAN` on the APPS page with SCAN started at once ([SHELL.md](SHELL.md#arguments)). Back in Bench (run from it), the new `-APPS` is read.

### The ASSIGNS page

(0.86; the user: "it should be possible to set them in prefs, for example".) **ASSIGNS** (G, or `PREFS /G`): the assigns, a line each, as `ASSIGN` lists them ([PLACES.md](PLACES.md)). RETURN or a click changes one, **N** a new one (`PIC: 10://PICS/`), **-** or DEL takes it out; **SAVE** (S) writes them to the file `ASSIGNS`, read at every start. They work at once, saved or not. Without an REU the page says there are none.

### The TYPES page

**TYPES** (T): a row for each document kind in `-APPS`, the extensions (`.MID`) in the order of their letters, then the CBM types (`,S`): the kind, the app that opens it, and after a `/` the others that claim it (`.TXT    READ         / TXED64`). RETURN, SPACE, + or a click makes the next claimer the default, - the one before. **SAVE** (S) writes `-APPS` again with an override line for each kind whose default is not its first claimer ([RESOURCES.md](RESOURCES.md#minibenchs-apps-table--apps)); Minibench goes by them at its next start.

## Kept together with the capabilities, in memory

**Planned.** The user: "preferences go nicely together with machine capabilities, those are worth remembering too as it takes a long time and lots of code to figure them out. but maybe not permanently remembering, such as on a disk." So:

| | The system's preferences | The capabilities ([SYS.md](SYS.md#capabilities)) |
| --- | --- | --- |
| what | chosen by the user | found by testing the machine: PAL or NTSC, the machine type, JiffyDOS, the REU and its size, the SIDs, the drives, FAST |
| on disk | **yes**: the boot sector | **no**: tested again after a power-off, except what no test can find out (below) |
| in memory | yes | yes |

**Except what cannot be found out**: a fact no test can tell (first **running in VICE**: VICE 3.8 has no way for a program to know, [SYS.md](SYS.md#capabilities)), the user states once in PREFS, kept on disk with the preferences; SYSINFO shows it as stated, not found.

**One block in memory for both**, where a reset does not wipe it: beside the capabilities in the nucleus's page ([XDOS.md](XDOS.md#the-nucleus-cf00)), and the same block in the REU with xdos64. A mark and a sum say it is whole. A shell finding it whole **skips the tests** (the drives, the SIDs, the REU's size); else it tests, reads the boot sector and writes the block. SYSINFO's R (or a key in PREFS) tests again, after a drive or a cartridge is changed with the power on.

Open: whether drives without a boot sector (sd2iec's folders) keep them in a file at the root instead (sd2iec boots from a `bootsect.128` file there).

## The palette (PALETTE, for PREFS later)

The Ultimate 64's colours are set by PALETTE and kept in `PALETTE.DAT`. RUN64 could send them at the start with `pb_boot` (`common/palboot.inc`, not wired in yet), and PREFS can take them over as a page: [PALETTE.md](PALETTE.md#into-prefs-later).
