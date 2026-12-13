# Preferences: the system's and the shell's

**Partly built (2026-12-12).** The system's tiny preferences are built: kept in KEEP, filled by the shells (and RUN64), saved in the boot sector, set by **PREFS 0.03** (`PREFS.R64`, title PREFERENCES, in TOOLS on the .d81): [below](#the-smallest-ones-in-keep). The rest is a plan: PREFERENCES (`PREFERENCES.R64`) is the GUI app that sets and saves two kinds of preferences ([ROADMAP.md](ROADMAP.md)). What the user said: "its for system preferences and shell (minibench) preferences. minibench goes into its file. system preferences go somewhere safe, so they stick around after reboot."

## Two kinds, two places

| Kind | What | Kept in |
| --- | --- | --- |
| **The shell's** (Minibench) | its view (the short list), turbo (OFF, AUTO, ON), the sounds, where it comes back to | its own file, `MB64.CFG` ([RESOURCES.md](RESOURCES.md#program-files-app)); already written by Minibench 0.57 and later for its place |
| **The system's** | a few bytes, the same for every program: the colours, a control byte of enable bits | **the boot disk's boot sector** (below), copied where programs find it fast |

## The system's preferences: a few bytes, in the boot sector

The first run64 already keeps them there: its boot sector (track 1, sector 0, the C128's boot block; our disks carry it, `data/boot/bootsect.128`, the sector marked used in the BAM) has, after the name `RUN64` at byte 7, four bytes at **byte 17**, and run64's `c/config` (a BASIC program) reads them with `U1` and `B-P 2 17`:

| Byte | run64's name | What | On our disks now |
| --- | --- | --- | --- |
| 17 | `bootctl` | the control byte: `$80` 80 columns (the VDC), `$40` run in C64 mode | `$00` |
| 18 | `bootbgc` | the background colour | 6 |
| 19 | `bootfgc` | the text colour | 1 |
| 20 | `bootexc` | the border colour | 6 |
| 21- | | the program to boot, to a zero (`:*`) | `:*` |

They are very small on purpose, so they can be kept in small places. Proposed, to settle:

- **Keep the layout** (bytes 17-20 as run64 has them), so a run64 disk and ours agree; new settings go into **free bits of the control byte** first, then into a second control byte after the name's zero if more are needed.
- **One new bit (the user's first example): whether the shell loads the core (xdos64) by itself** at start when it is not there. Off by default (as now: xdos64 is run by hand).
- **The theme is the system's** (decided 2026-12-12, the user: "theme is selected per system and apps display the one most appropriate of those they support. theme for apps is chosen at build time."): a bit of the control byte says light or dark. Which themes an app has is chosen when it is built (`make THEME=...`, [GUI.md](GUI.md)); an app built with both shows the one the system asks for, an app built with one shows that one.
- **The colours: what is there at the start is the default** (the user, 2026-12-12: "another good source of defaults for this is current settings, before we mess with them. when going back to the blue screen one can restore them nicely"). The boot sector's colours are set by the boot (run64's `bootsect.128` on a C128; its `autostart64` carries them over from the C128 side into C64 mode, so they last); a shell takes the border, background and text colours **as it finds them** at its first start (`$D020`, `$D021`, `COLOR` $0286) as the system's colours, keeps them with the preferences in memory, and every program that changes them puts them back when it goes back to BASIC (the "blue screen", or whatever colours the user had): the screen looks as before. PREFERENCES shows them, lets the user change them, and saves them in the boot sector's bytes 18-20.
- **Activity on the border** (the user, 2026-12-12: "show activity on the border, where you can inc and dec border color in interesting places in the code, to show when you are busy. that way user wouldn't think the computer froze"): a bit of the control byte. When it is on, long work flickers the border as a tape load does: an `INC` of the border colour at interesting places (each directory entry read, each block or each 256 bytes read or written byte by byte, each file a scan reads, each step of a long computation) and the colour put back when the work ends. A shared macro (`ACTIVITY`, a `BIT` of the preference and an `INC $D020` when set: a few bytes and cycles at each place) so every program does it the same way; off, nothing shows (the border stays the theme's). **Built** (2026-12-12; the user: "also border effects when busy"): the macro `ACTIVITY`, in Minibench's directory read and READ's file read ([below](#the-map)). It works where the busy pointer (Minibench's cloud) cannot: without a mouse and in programs with no pointer, and it shows the work is moving, not only that it started. (Not inside the KERNAL's own LOAD: no code of ours runs there; a program reading byte by byte can flicker per block.)
- Others to think about: the sounds on or off; turbo's default.
- **Where programs read them**: read from the boot sector once, at the shell's start (one block from the drive the shell came from, `U1` and `B-P`, a fraction of a second); kept while the machine runs with the capabilities ([below](#kept-together-with-the-capabilities-in-memory)).
- **PREFERENCES writes them back** to the boot sector with `U2` (only those bytes changed, the rest of the sector as read), on the drive the system booted from; a write-protected disk, or a disk without the sector (`CBM` and `RUN64` not found): it says so and keeps them for this session only.

## The smallest ones in KEEP

The user, 2026-12-12: "a good place for tiny preferences is KEEP as well", "that could keep the colors and stuff from the bootblock. boot64 would put it there if found", "we should try to make tiny preferences", "we should try to squeeze in more bytes for the tiny prefs". **Built** (2026-12-12): Minibench 0.63, imon 0.13, CLI 0.14, CHECKLIST 0.20, PREFS 0.01, and every app through `common/app.inc` and `common/ports.inc`.

KEEP ($0110-$013E, [SHELL.md](SHELL.md#the-launcher)) is the one place every program leaves alone that **survives a reset** (RAMTAS clears pages 0, 2 and 3, not page 1) and needs neither the core nor a REU. To make room the launcher's two shell names lost their `//:` (the launcher puts it before them when it loads a shell) and are 12 bytes each (were 16): the last **9 bytes**, `KEEP_TINY` ($0136-$013E), are the tiny preferences.

### The map

| KEEP | Name (sys.inc) | What |
| --- | --- | --- |
| $0136 | (`KEEP_TINY`) | kept for more (0; not saved) |
| $0137 | `KEEP_MARK` | `P` when the bytes after it are there: set by the shell that filled them (or RUN64, or the boot sector's copy); a shell that finds no `SH` in KEEP clears it |
| $0138-$0139 | | kept for more (0; saved) |
| $013A | `KEEP_DRIVE` | the default drive, 8 + the low nybble (8-23); bit 4 the effects off (`KD_NOFX`: Bench's grow and TV, PREFS 0.05's EFFECTS); bit 5 KICK64 not back at every reset (`KD_NOSTAY`: its STAY off, PREFS 0.06's KICK64 AT RESETS, [CARTRIDGE.md](CARTRIDGE.md#kick64-the-boot-cartridge-built)); bit 6 KICK64 staying (`KD_KICK`, sys.inc: its state, never saved, [SYS.md](SYS.md)); bit 7 kept for more |
| $013B | `KEEP_PREFS2` | four fields of 2 bits: 0-1 the shell to start (0 Bench, 1 imon, 2 CLI, 3 another), 2-3 the mouse's speed (0 normal, 1 fast, 2 faster, 3 slow), 4-5 the double-click time (0 normal, 1 long, 2 longer, 3 short), 6-7 key repeat (0 the cursors and space: the KERNAL's, 1 all keys, 2 none) |
| $013C | `KEEP_COLS` | the border (high nybble), the background (low) |
| $013D | `KEEP_COLS+1` | the text colour (high nybble), the mouse pointer (low; the user: "free nybble = mouse pointer color (for the preferred mode)") |
| $013E | `KEEP_PREFS` | bits 0-1 turbo (0 OFF, 1 AUTO, 2 ON: Minibench's TURBO), 2 activity on the border, 3 load the core at start, 4 the system's sounds off, 5 the dark theme, 6 80 columns (a C128's VDC), 7 the mouse in port 2 |

The bit and field names are in `common/prefs.inc` (`KP_TURBO KP_ACT KP_CORE KP_QUIET KP_DARK KP_80COL KP_PORT2`, `KD_NOFX KD_NOSTAY`, `K2_SHELL K2_MSPD K2_DCLK K2_REP`). Every program may read them (valid when `KEEP_MARK` is `P`); only the shells, RUN64 and PREFS write them.

**Used now**: the colours (border, background, text: `prefs_colours`, called by `sys_back`, so every app puts them back on the way to BASIC, and by imon and CLI when they are left; the pointer's colour: `ports.inc`'s arrow, in every program with a pointer), TURBO (Minibench's button reads and writes bits 0-1; it is the system's default now, not MB64.CFG's), the key repeat (`prefs_repeat`: RPTFLG, by every shell at its start and by PREFS on USE), the activity on the border (below), the system's sounds off (Minibench starts no sound driver). **Kept for the programs to come, used nowhere yet**: load the core, the theme, 80 columns, the mouse's port, the shell to start (RUN64 0.01 reads it), the mouse's speed, the double-click time, the default drive.

**Activity on the border, built**: the macro `ACTIVITY` (`common/prefs.inc`, 9 bytes: `KEEP_PREFS` bit 2 set, `INC $D020`), in Minibench's directory read (each entry: `parse_line`; the border back to its frame colour when the list is read) and READ's file read (each 256 bytes; the border back after). Not in CHECKLIST yet (its memory is tight).

**Who fills them**: RUN64 ([RUN64.md](RUN64.md)) when it starts the system; a shell started without it, when `KEEP_MARK` is not `P` (`prefs_fill` in `sh_start`, `common/launcher.inc`): the colours **as it finds them** (`$D020`, `$D021`, `COLOR`), the shell's theme's pointer colour and dark bit, TURBO AUTO, the rest 0. Minibench then also reads **the boot sector** of the drive it came from (`bb_read`, `bb_take`: only at that first start; about 130 bytes, in its HICODE), and takes ours from it, else run64's colours (bytes 18-20); its TURBO is timed as before only when the boot sector had none of ours. imon, CLI and CHECKLIST take only the colours as found.

**Other spare places**, for more tiny ones: the drive bytes' bits 5-7 (`k_dev`, `k_shdev`, `k_updev`: drives are 8-30), `k_len`'s bit 7 (a name of 88 at most). Not kept through a reset, but left alone by the programs by convention: the tape buffer's end after the launcher ($03F3-$03FB: 9 bytes today, the launcher is 191) and $03FC-$03FF: for preferences of the session only, filled again from the boot sector after a reset.

### On the disk: the boot sector

The first run64's boot sector (track 1, sector 0; [above](#the-systems-preferences-a-few-bytes-in-the-boot-sector)) keeps run64's bytes 17-20 as they are (17 its `bootctl`, 18-20 the colours). Ours are in the room after run64's name (the user: "could we put in more in the beginning so we M-R less from the drive?"): the name `:*` and its 0 at $15-$17, and run64's code starts at $22, so **$1A-$21**, 8 bytes, hold `P` (the mark) and `KEEP_MARK+1`-`KEEP_PREFS` as KEEP has them (`$1A` = `KEEP_MARK`'s copy). One read of $00-$21 (34 bytes) has `CBM`, `RUN64`, run64's colours and ours. They count only when run64's name ends (its 0) before $1A: **a boot name of at most 4 characters** (`:*` is 2). run64's `setup` writes up to 10 characters and a 0 there ($15-$1F, `LEFT$(PP$,10)`); a name longer than 4 hides ours (they are then not taken, and PREFS says so rather than write over the name). Its `config` only reads.

**PREFS** writes them: SAVE reads the sector (`U1`), checks `CBM` and `RUN64` and the name's room, then `U1` again into its own buffer, `B-P` to byte 18 and those 16 bytes (18-33: run64's three colours, the name as it was, ours), `U2`, and reads the error channel each time. A write-protected disk (`26`), a disk without run64's sector, a long boot name, a disk error: said on the status line, the settings used only (in KEEP until the power goes off).

### PREFS 0.03

`PREFS.R64` (`cmds/prefs.s`, title PREFERENCES; the ROM font, light or dark, as KEYCAPS and ALARMCLOCK): a row for each setting, its value as a button at the right: BORDER, BACKGROUND, TEXT, MOUSE POINTER (a colour field, `|##| LT.BLUE`; RETURN, SPACE or a click opens the chooser of 16 swatches, [GUI.md](GUI.md) Colour fields, `common/swatch.inc`, the border and the pointer shown live while it is open; CRSR left and right still step; the user: "now put the swatches in prefs"), TURBO (ULTIMATE 64), BORDER WHEN BUSY, LOAD THE CORE, SYSTEM SOUNDS, EFFECTS (ON OFF, 0.05), THEME, 80 COLUMNS (C128), MOUSE IN (PORT 1, 2), SHELL AT START (BENCH IMON CLI OTHER), MOUSE SPEED, DOUBLE-CLICK, KEY REPEAT (CURSORS ALL NONE), DEFAULT DRIVE (8-23), KICK64 AT RESETS (ON OFF, 0.06; the hints moved down a row for it). The cursor keys choose a row (up, down) and step its value (right, SPACE, RETURN, + on; left, - back); a click on a row steps it on. **USE** (U) puts them in KEEP (the key repeat at once; the colours when the next program goes back to BASIC) and closes PREFS; **SAVE** (S) uses them and writes the boot sector of the drive PREFS came from, says SAVED for a second and closes (a disk it cannot write: said, PREFS stays; 0.02, the user: "SAVE AND USE SHOULD CLOSE PREFS"); **QUIT** (Q, RUN/STOP, the close box) leaves what was not used; **REBOOT** (R, at the right; 0.02, the user: "PERHAPS A REBOOT BUTTON, RIGHT SIDE") uses them and starts RUN64 again from PREFS's drive as after a reset: READY BASIC's own again (`NERROR`, $E38B), the launcher in the tape buffer, KEEP kept (as through a reset), so RUN64 sets the colours and key repeat and starts the shell (and the core) the settings name; changed since the last SAVE (or the start), it asks first (0.03, the user: "reboot in prefs probably needs to ask to save changes if needed"): `SAVE CHANGES?  YES  NO  CANCEL` on the status line, Y saves and reboots (not saved: said, PREFS stays), N reboots with them used only, RUN/STOP or ← stays. The buttons have a space of their colour each side, paper between them (0.02, the user: "CAN HAVE MORE PADDING INSIDE BUTTONS"; 0.01 had none); a click on the padding counts. Started without them in KEEP (no shell ran it), it starts from the colours as it finds them. Turbo and 80 columns are shown on every machine (they only matter on an Ultimate 64 and a C128). It does not write run64's boot name. 9080 bytes, 36 blocks (0.02: 4268, 17): on the .d81 only (TOOLS).

<img src="img/screens/prefs.png" alt="PREFS 0.02: the settings as RUN64 left them, BORDER chosen" width="640">

**PREFS128** (`PREFS128`, on the .d81s; [C128.md](C128.md#c128-mode-built)): the same bytes, USE and SAVE in the 128's own mode, text only (the screen editor: 40 or 80 columns), with the shell shown with its C128 build (`IMON (C128: IMON128)`); TURBO and LOAD THE CORE (the C64's) kept as they are, not shown. KICK64 AT RESETS too (0.03).

### The APPS page

PREFS 0.03 (the user: "we could perhaps move the a lot scan stuff to preferences from bench anyway. it is rarely used and kind of belongs there. scan button would the open the prefs and start the scan there. there could even be a page in prefs showing this stuff."): three pages, a tab each on the tab bar (row 23, [GUI.md](GUI.md#the-tab-bar-row-23-a-programs-views); the buttons stay on the button bar): **PREFS** (P), the settings above, and **APPS** (A): the apps table, `-APPS` on PREFS's drive ([RESOURCES.md](RESOURCES.md#minibenchs-apps-table--apps)), a line an app: its name, its letters ([SYS.md](SYS.md#the-letters)), the documents it opens, wrapped under the first word; the cursor keys scroll it (up, down a line; left, right, F3, F5 a page; HOME the top), the scroll bar in column 39 (a click above or below its thumb, a page). **SCAN** (S) makes it again as `UPDATEDB` does (the code shared, `cmds/appscan.inc`): every `NAME.R64` of the drive's current directory read, each app shown as it is read, `-APPS` written, then the new table shown (`13 APPS, -APPS SAVED`); RUN/STOP stops it before anything is written (`STOPPED, -APPS KEPT`), a drive's error is shown as the drive said it. QUIT goes back as on the other page.

SCAN keeps `-APPS`'s override lines (below) whose app is still there and claims the kind; the others go.

- `PREFS /APPS` opens on the APPS page, `PREFS /TYPES` on the TYPES page; `PREFS /SCAN` on the APPS page with SCAN started at once ([SHELL.md](SHELL.md#arguments)). Minibench's F7 and SCAN run `//:PREFS.R64 /SCAN` ([MINIBENCH.md](MINIBENCH.md#settings)); back in Bench, it reads the new `-APPS`.

### The TYPES page

The user: "file types page in prefs." **TYPES** (T): a row for each document kind in `-APPS`, the extensions (`.MID`) in the order of their letters, then the CBM types (`,S`): the kind, the app that opens it, and after a `/` the others that claim it (`.TXT    READ         / TXED64`). The same list as APPS (the cursor keys, the page keys, HOME, the scroll bar), with a row chosen. RETURN, SPACE, + or a click makes the next claimer the default (after the last, the first), - the one before; a pop-up was not needed for two or three apps. **SAVE** (S) writes `-APPS` again with an override line for each kind whose default is not its first claimer ([RESOURCES.md](RESOURCES.md#minibenchs-apps-table--apps)), and says `14 APPS, -APPS SAVED`; Minibench goes by them at its next start. QUIT as on the other pages.

## Kept together with the capabilities, in memory

The user: "preferences go nicely together with machine capabilities, those are worth remembering too as it takes a long time and lots of code to figure them out. but maybe not permanently remembering, such as on a disk." So:

| | The system's preferences | The capabilities ([SYS.md](SYS.md#capabilities)) |
| --- | --- | --- |
| what | chosen by the user | found by testing the machine: PAL or NTSC, the machine type, JiffyDOS, the REU and its size, the SIDs, the drives, FAST |
| on disk | **yes**: the boot sector, so they last a power-off | **no**: a machine, its cartridges and its drives change between sessions; tested again after a power-off. Except what no test can find out (below) |
| in memory | yes | yes |

**Except what cannot be found out** (the user: "capabilities could be stored on disk if it is something we can't find out. for example that we are using vice."): a fact about the machine no test can tell, the user states once in PREFERENCES and it is kept on disk with the preferences, as a bit of the control byte (or the second one): first **running in VICE** (VICE 3.8 has no way for a program to know: [SYS.md](SYS.md#capabilities)), then perhaps THEC64, or an Ultimate 64 whose command interface is off. It joins the tested capabilities in memory (the type bits gain a "said by the user" one), and programs read it the same way; SYSINFO shows it as stated, not found.

**One block in memory for both**, kept where a reset does not wipe it: the nucleus's page (the capabilities are already there, $CFDF-$CFFA, [XDOS.md](XDOS.md#the-nucleus-cf00)), the preferences beside them, and the same block in the REU with xdos64 (survives a reset even when a program has written over $CF00). A mark and a sum on the block say it is whole. At a start a shell (or xdos64) looks for the block first: found and whole, it uses it and **skips the tests** (the slow part: the drives, the SIDs, the REU's size); not found, it tests, reads the preferences from the boot sector, and writes the block. After a power-off the REU and memory are empty, so everything is tested again, as it should be. A program or the user can ask for the tests again (SYSINFO's R, a key in PREFERENCES), for after a drive or a cartridge is changed with the power on.

Open: which other settings are the system's and which each app's; whether drives without a boot sector (sd2iec's folders, drive U) keep them in a file at the root instead (sd2iec boots from a `bootsect.128` file there).
