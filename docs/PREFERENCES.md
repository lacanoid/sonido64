# Preferences: the system's and the shell's

**A plan (2026-12-12), not built.** PREFERENCES (`PREFERENCES.R64`) is the GUI app that sets and saves two kinds of preferences ([ROADMAP.md](ROADMAP.md)). What the user said: "its for system preferences and shell (minibench) preferences. minibench goes into its file. system preferences go somewhere safe, so they stick around after reboot."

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
- **Activity on the border** (the user, 2026-12-12: "show activity on the border, where you can inc and dec border color in interesting places in the code, to show when you are busy. that way user wouldn't think the computer froze"): a bit of the control byte. When it is on, long work flickers the border as a tape load does: an `INC` of the border colour at interesting places (each directory entry read, each block or each 256 bytes read or written byte by byte, each file a scan reads, each step of a long computation) and the colour put back when the work ends. A shared macro (`ACTIVITY`, a `BIT` of the preference and an `INC $D020` when set: a few bytes and cycles at each place) so every program does it the same way; off, nothing shows (the border stays the theme's). It works where the busy pointer (Minibench's cloud) cannot: without a mouse and in programs with no pointer, and it shows the work is moving, not only that it started. (Not inside the KERNAL's own LOAD: no code of ours runs there; a program reading byte by byte can flicker per block.)
- Others to think about: the sounds on or off; turbo's default.
- **Where programs read them**: read from the boot sector once, at the shell's start (one block from the drive the shell came from, `U1` and `B-P`, a fraction of a second); kept while the machine runs with the capabilities ([below](#kept-together-with-the-capabilities-in-memory)).
- **PREFERENCES writes them back** to the boot sector with `U2` (only those bytes changed, the rest of the sector as read), on the drive the system booted from; a write-protected disk, or a disk without the sector (`CBM` and `RUN64` not found): it says so and keeps them for this session only.

## The smallest ones in KEEP

The user, 2026-12-12: "a good place for tiny preferences is KEEP as well." KEEP ($0110-$013E, [SHELL.md](SHELL.md#the-launcher)) is the one place every program leaves alone that **survives a reset** (RAMTAS clears pages 0, 2 and 3, not page 1) and needs neither the core nor a REU. It is nearly full: $0110-$013D are the launcher's (the signature, the program, the shell to go back to and the one that started it), and its last byte, **$013E**, is Minibench's TURBO choice (0 OFF, 1 AUTO, 2 ON: two bits).

So $013E becomes **the system's preference byte**, a bit each (the same bits as the boot sector's control byte where they match, so copying one to the other is a byte):

| Bits | What |
| --- | --- |
| 0-1 | turbo: OFF, AUTO, ON (Minibench's TURBO today; the system's default from now) |
| 2 | activity on the border (above) |
| 3 | load the core at start |
| 4 | the sounds off (the system's sounds, [GUI.md](GUI.md)) |
| 5-7 | free |

Every program may read it (`lda KEEP_PREFS`); only the shells and PREFERENCES write it. It is lost at power-off; the boot sector keeps it over that. KEEP itself will not grow (the launcher owns it; $0100-$010F below it is BASIC's number buffer, $013F above it the stack's end).

**And the boot sector's colours, from the start** (the user: "that could keep the colors and stuff from the bootblock. boot64 would put it there if found"). The boot sector's four bytes (17 control, 18 background, 19 text, 20 border) fit in KEEP as **three**: the preference byte above, and the three colours as nybbles in two bytes (border and background; text and one free nybble). The two bytes come from the launcher's name of the shell that started this one (`k_upname`, 16 → 14 bytes: a shell's file name is at most 8, `//:MB64U`), so KEEP keeps its size and place:

| KEEP | What |
| --- | --- |
| $013C | border (high nybble), background (low) |
| $013D | text colour (high nybble), free (low) |
| $013E | the preference byte (table above) |

**Who puts them there**: BOOT64 ([BOOT64.md](BOOT64.md)), first thing: the boot sector of the disk it was loaded from (`RUN64` at byte 7) if there is one, else the colours as it finds them (the C128's boot and `autostart64` have set them already; on a plain C64 the KERNAL's own); a shell started without BOOT64 does the same when KEEP has no `SH`. After that every program reads them from KEEP (no disk, no core, no REU), puts them back when it goes to BASIC, and PREFERENCES changes them (in KEEP at once, in the boot sector when saved). They hold through every program and every reset; the boot sector keeps them over a power-off.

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
