# Shells

How our shells run programs and get the machine back, and what a program does to fit in. The machine underneath (ROM, memory, files) is in [SYS.md](SYS.md); the details of Minibench's launcher, step by step, in [RUNNING.md](RUNNING.md).

## What a shell is

A C64 has no operating system to return to: a program that ends goes back to BASIC and `READY.` A **shell** is a program that lists or takes commands, loads and runs other programs, and comes back when they end. It does this with a small **resident part** (the launcher) outside the TPA, hooked into BASIC's READY vector (IERROR, $0300): when the program ends through BASIC, the launcher loads the shell again.

The shell itself lives in the TPA like any program and is loaded again after each one; only the launcher stays.

## Our shells

| Shell | What | Status |
| --- | --- | --- |
| Minibench (`mb64`) | a GUI shell: the directory as a list with icons, drive buttons, directories and disk images, the Ultimate's mounting ([MINIBENCH.md](MINIBENCH.md)) | built |
| CHECKLIST | a checklist that runs the program an item is about (`    ^NAME ARGS` lines) and comes back to the same item ([CHECKLIST.md](CHECKLIST.md#running-programs-checklist-as-a-shell)) | built |
| imon | a very small command-line shell in the manner of run64's kmon64: type a program's name and its arguments, see how it ended; for testing running programs with arguments (below) | built |
| Minibench, small and large | Minibench may split into a smaller version (the list and running) and a larger one (more file handling, the editor's EDIT, ...) | an idea |

All of them use the same launcher and the same rules, so a program written for one runs from any of them, and from run64's loader.

The resident editor's C= + R ([EDITOR.md](EDITOR.md)) is a tiny shell of the same kind: its own hook on $0300 brings the editor back after the program runs.

![Shells: Minibench, imon, amon, all through BUF and the launcher](img/diagrams/shell_kinds.svg)

## The launcher

One launcher for all shells (`common/launcher.inc`), the same bytes in each, so it does not matter which shell put it there or if one copies it over another's. Its code lives at $0334-$03F2 (191 bytes since LAUNCH_VERSION 4; the 8 unused bytes before the tape buffer, and the tape buffer); what changes lives in **KEEP**.

- The shell runs a program by filling in the command line (BUF, COUNT) and KEEP, hooking READY ($0300) and jumping into the launcher (`sh_run`).
- **A program that is not a shell can run another** (READ's EDIT, 2026-12-12): it includes the launcher with `LAUNCH_ONLY = 1` (only the resident part, `l_run` and the rest, 191 bytes; the shells' bytes unchanged), fills in BUF, COUNT, `k_len` and `k_dev`, gives the machine back (`sys_back`) and jumps into the launcher, the nucleus's when READY is hooked to it (`N_RUN`), else its own copy at $0334 (then with `k_shlen` 0: no shell to come back to). KEEP still names the shell that started it, so the program run comes back to that shell, not to the one that ran it.
- The launcher loads the program to $0801 (secondary address 0, as `LOAD"NAME",8`) and RUNs it as BASIC's RUN does (LNKPRG, RUNC, STXTPT, NEWSTT). A program must therefore be at $0801 with a BASIC line (a `SYS` for machine language).
- On return: puts $0300 back, keeps the ending ($80 READY, a BASIC error number, $F0 + the KERNAL's error when it could not be loaded), waits for the keys to be let go (at most about a second) and empties the keyboard buffer, stays in BASIC if RUN/STOP is still held then (so RUN/STOP + RESTORE, let go, comes back to the shell; held a second longer, stays in BASIC), then loads the **shell to return to** and RUNs it.
- All it has to know about the shell is the name of its file and its drive. With no name, it loads `:*`, the first file, from that drive (on our disks BOOT64, which starts the shell again: [BOOT64.md](BOOT64.md)). BOOT64 itself starts the shell with this launcher (`LAUNCH_ONLY`), KEEP made valid first so the shell fills nothing. KEEP keeps the shell's name without a path (`MB64U`, 12 characters at most); the launcher loads `//:NAME` (the root on sd2iec and CMD drives; a 1541 ignores the `//`), built in BUF, and when that does not load, `NAME` in the current directory (since LAUNCH_VERSION 4, 2026-12-12: before, the names were kept with their `//:`, 16 bytes).

**KEEP** ($0110-$013E, see [SYS.md](SYS.md)) holds:

| Bytes | What |
| --- | --- |
| 2 | `SH` when the rest is valid (page 1 is random after power-on) |
| 2 | READY's vector as it was before the hook |
| 1 + 1 | the program's drive, the length of its name (the name is the start of the command line in BUF) |
| 1 | how it ended ($FF: nothing to report) |
| 1 + 2 | the shell that ran it (one character, `SHELL_ID`: `M` Minibench, `U` imon, `A` amon, `C` CHECKLIST) and that shell's own state (Minibench: the chosen file and the first row) |
| 1 + 1 + 12 | the shell to return to: its drive, the length of its file's name (0: `:*`), the name without `//:` ($011A-$0127; Minibench keeps its fake folder in the name's last 2 bytes) |
| 1 + 1 + 12 | the shell that started this one, if one did ($0128-$0135) |
| 9 | **the tiny preferences**, `KEEP_TINY` ($0136-$013E): a mark, the default drive, a byte of 2-bit fields, the colours (border, background, text, pointer: nybbles), the preference byte (turbo, activity, the core, sounds, dark, 80 columns, port 2); 3 bytes kept for more. The map: [PREFERENCES.md](PREFERENCES.md#the-map) |

A shell's name longer than 12 is refused when it is built (an `.assert` on `SHELL_FILE`); CHECKLIST, the one longer than that (`CHECKLIST.R64`, 13), is kept as `CHECKLIST.R*`. At its start (`sh_start`) a shell fills the tiny preferences when KEEP has none (`prefs_fill`: the colours as it finds them), and sets the key repeat from them.

Each shell defines `SHELL_ID` and `SHELL_FILE` (the file it is loaded again from, without `//:`: Minibench `MB64` (`MB64U`, `MB64M` by the build), imon `IMON`, amon `AMON`, CHECKLIST `CHECKLIST.R*`) in its config.inc, and uses these routines: `sh_start` (copy the launcher; fresh, back from its program, or started by another shell?), `sh_self` (the program about to run comes back to me), `sh_run`, and `sh_leave` when it is left.

**One shell started from another** (imon from Minibench): imon finds Minibench's hook still in READY, so it notes Minibench as the shell that started it. Its own programs come back to imon; leaving imon (X) goes back to Minibench rather than to BASIC. One level deep: a third shell started from imon would take over the note.

**Booting (later).** KEEP survives a reset (RAMTAS clears pages 0, 2 and 3, not page 1). run64's kmon64 and autostart keep a copy of the command line at $0160-$01B8 for the same reason: to reset the machine and then load and run a program (with its arguments) in a clean state. The same could start a shell after a reset.

## The current drive and directory

- The program finds the drive it was loaded from in FA ($BA): its "current drive".
- The current directory is the drive's own (sd2iec, CMD, the Ultimate): the shell goes there with `CD:` before running, so the program finds its files beside it by plain name.
- The shell does not keep a path: it lists whatever directory the drive is in when it comes back. A program that changes directory leaves the shell there.

## Arguments

The convention of run64's kmon64, so programs work with its shells and ours (pip from run64 reads its arguments this way):

- The shell leaves the **command line** in BASIC's input buffer (BUF, $0200-$0258): the program's name, then the arguments as typed, then $00 (`TXED64 NOTES.TXT`).
- **COUNT** ($0B) is the index in BUF where the arguments start: just after the name (at a space, or at the $00 when there are none).
- LOAD and RUN do not touch either, so they are there when the program starts. The program reads them at once, before anything that uses BUF (INPUT, the BASIC line editor).
- **Run from BASIC** (`RUN` typed): BUF holds the line as BASIC tokenized it, starting with the RUN token ($8A, bit 7 set). A program that finds bit 7 set in BUF's first byte was not started by a shell and has no arguments.
- Reading them, as kmon64 and pip do: from BUF + COUNT, skipping spaces; a name may be quoted (`"MY FILE"`); the arguments end at $00 (kmon64 also stops at `:`); options as `/A` (pip).
- Minibench gives the name alone (COUNT at the $00) when it runs a program; its EDIT runs `//:TXED64.R64` with the file's name and type as the argument (`TXED64.R64 "NAME",S /D9`), and RETURN on a `.SN64` table runs `//:SONIDO64.R64` the same way.
- **An app by its name alone** (2026-12-12): apps are `NAME.R64` ([RESOURCES.md](RESOURCES.md#program-files-app)). `sh_run` (every shell's: Minibench, imon, amon, CHECKLIST) looks for a name without a `.` on the drive first (an OPEN and its first byte); when it is not there, `.R64` goes after the name in BUF, the arguments 4 on and COUNT with them (`MIDIPLAY CHASE.MID` runs `MIDIPLAY.R64 CHASE.MID`); a line with no room for 4 more is left as it is. It costs one directory search per program run by a name without a `.`, and 130 bytes in each shell; xdos64's nucleus has none of it (it runs no program by name).

**Switches as a bit mask** (planned, 2026-12-13; the user: "also, parsing switches and calculating those 3 bytes that store them (see pip)"). pip's GETOPT (run64's `tools/pip.s`) reads `/A /B ...` before and after the names and keeps them as bits: the letter's code AND $1F is the bit number n, set in byte n / 8 of `CLIOPT` (A = bit 1 of byte 0, $02; H = bit 0 of byte 1; Z = bit 2 of byte 3). pip has 4 bytes for it, because Z is bit 26; 3 bytes hold A-W (bits 1-23), or A-X when A is bit 0 (code - 1). The plan: the shell (amon) does this once for every program, so programs need no GETOPT of their own:
- the switches are taken out of the command line (BUF keeps the names, COUNT as before) and their mask is left in a fixed place for the program (3 or 4 bytes: where, KEEP or the exchange area, is to decide with [MEMORY.md](MEMORY.md));
- a program that wants them as text still finds them (a letter in the letters, [SYS.md](SYS.md#the-letters), could ask for the line untouched);
- defined commands ([COMMANDS.md](COMMANDS.md#defined-commands)) can test or pass them: `%/` is the switches as typed (`/A/Q`), and a typed argument can be a switch (`/A`), with its arguments by type.
A switch with a value (`/D9`, the drive) stays a word of its own, as now.

A BASIC program can read them too: `A=PEEK(11)` first, then the characters from `PEEK(512+A)` up to a 0 (imon's test program HELLO does that).

![A command line in BUF, and COUNT](img/diagrams/shell_args.svg)


Still to settle: how a program returns a result beyond how it ended (an exit code). The last command line (settled 2026-12-12): amon keeps it for `!` (below), in its own file, so in the REU with amon; imon does not.

## imon

A small command-line shell (`imon/`; on the disk, `build/sonido64.d81`, with the BASIC test programs). It prints its prompt, the current drive (`8> `), and reads a line with the screen editor, so an earlier line can be run again by moving the cursor up to it and pressing RETURN.

<img src="img/screens/imon.png" alt="imon: the end of the .d81's directory, listed with $" width="640">

| Command | What |
| --- | --- |
| `NAME ARGS` | load NAME from the current drive (and directory) and RUN it with the arguments |
| `"NAME" ARGS` | the same, for a name with spaces or one that is also a command |
| `$` | the directory |
| `@` / `@CMD` | the drive's status / send CMD to the drive (`@CD:GAMES`, `@I`) |
| `#N` | the current drive is N (8-30) |
| `X` | back to BASIC |
| `?` | a short help, one line: `HELP: COMMAND OR $ @ # X ?` (also shown at the start) |

imon has no `!` (amon's, below): it would cost about 110 bytes, and without xdos64 nothing outlasts a program but KEEP (full) and LAUNCH, so the line would be lost at every program. The screen editor's way (the cursor up to an old line, RETURN) is imon's.

When the program ends, imon comes back and says how: `-- END`, `-- ERROR 17` (a BASIC error number), `-- NOT LOADED: FILE NOT FOUND`. The output of the program stays on the screen above.

## amon

The bigger shell: imon built with `AMON` (`imon/imon.s`, `imon/amon.inc`; `AMON` on the disk). Everything imon does, and **defined commands**, AmigaDOS's by default ([COMMANDS.md](COMMANDS.md#defined-commands)):

```
8> DIR A*          the directory, the names starting with A
8> TYPE README     the file shown
8> REN OLD NEW     RENAME: a name's unique start is enough
8> VERSION         INFO, from the drive amon came from
8> CLOCK           ALARM CLOCK, the same; back to amon after it
```

**amon carries xdos64's REU part** (`build/xdosemb.bin`, [XDOS.md](XDOS.md#builds-planned)): at its first start, when xdos64 is not there (no `XU` at $CDFE), it puts the nucleus, the stub and the REU's code, and says so (`XDOS64 V0.10 (AMON'S): THE NUCLEUS AT $CF00, THE REU'S PART ONLY`, then the REU's partitions). Then, as Minibench does, it **keeps itself in the REU**, so after a program the launcher brings it back from there at once instead of loading it (in VICE with a 512 KB REU, back under a second after CLOCK). Without an REU it puts nothing: the launcher runs from the tape buffer, as with imon, and $CC00-$CFFF stays free for programs. With xdos64 already loaded, it uses that one. What the REU part leaves out, the Ultimate library and the sounds, answers carry set: INFO says `NO LIBRARY`; the whole xdos64 loaded later puts them.

At each start amon loads **`AMON.APP`**, its program file ([RESOURCES.md](RESOURCES.md#program-files-app)), from its own drive. Its REMX lines ([RESOURCES.md](RESOURCES.md#the-line-format-remx)) whose text starts with a letter are the commands, a name and what it runs; the others are its title, where it is, its letters, notes. Without the file amon uses its built-in set, the same commands (both made from `data/amon/amon.app.txt` by `tools/lines.py`). It says nothing about it at its start; `?` lists the commands. Change the set by editing `AMON.APP` in BASIC (`LOAD`, `LIST`, a line typed over, `SAVE`) or txed64's BASIC mode: a new command is a line `1500 REMX NAME WHAT IT RUNS`.

| amon's own, more than imon's | What |
| --- | --- |
| `T NAME` | the file shown as it is (TYPE): PETSCII text, RUN/STOP stops it; the drive's status when it is not there |
| `$PATTERN` | the directory, only the names that match (`$A*`, sent to the drive as `$:A*`; a pattern with `:` as it is) |
| `*:NAME`, `8:NAME` | a program from the drive amon came from, or from drive 8, without changing the current drive |
| `?` | the help line, then the defined commands' names |
| `!` | the previous command line again, shown first (`8> !`, then `DIR A*` and what it does); spaces around it are allowed. Any other line becomes the previous one (not `!`, not an empty line; as typed, before a defined command makes its line). With nothing kept: `?NO PREVIOUS COMMAND` |

**Where the previous line is kept**: in amon's file itself (`prev`, 89 bytes in its `DATA` segment), so it is in RAM while amon runs and, as amon keeps itself in the REU again before each program (`rx_keep`), it comes back with amon from the REU. Without an REU amon is loaded again from the disk after a program, as it was: `!` then works only until the next program (`?NO PREVIOUS COMMAND` after it). KEEP is full, and the tape buffer is the launcher's. `!` is no command name in `AMON.APP` (its commands start with a letter; `!` there begins a resource line, skipped) nor a file spec; a program named `!` runs as `"!"`, and `!X` is a name as any other.

A word that is the start of more than one name (`C`: COPY, CD, CLOCK) says `?WHICH ONE`. The current drive is kept while a program runs (in KEEP's shell state), so `#9` then `CLOCK` comes back to `9>`.

Reading `AMON.APP` each time amon comes back costs a moment on a 1541 (4 blocks); keeping it in the core or the REU instead is still to settle.

## Pausing the output

**SPACE pauses** a long output and the next key goes on; RUN/STOP stops it, paused or not (the user, 2026-12-12: "pip kind of does this for console - you can pause and continue with spacebar, which is super useful"). Built in imon 0.12 and amon 0.13 (`$`, TYPE) with `common/more.inc`: one call, `more`, where a text loop called the KERNAL's STOP (Z set: stop). A rule for every program that prints text to the console (a command, a BASIC program's listing through ours later): call `more` after each line. For reading a whole text at leisure, a reader with pages and scrolling is the GUI's way (READ, planned).

## Typeahead (an idea, from kmon64)

Keys typed for a program before it runs: a text streamed into the keyboard buffer as the program takes it. For the old BASIC programs that ask with INPUT (a name, a number, "PLAY AGAIN?"), or to try a program the same way again. `make u64` does the same from the Mac (`tools/u64run.py`: a line longer than the buffer's 10 keys in pieces, each when the C64 has taken the one before).

**kmon64 has it** ([run64's tools/kmon.s](https://github.com/lacanoid/run64/blob/master/tools/kmon.s), `CMDKEYS`): `K TEXT` (or `' TEXT`) keeps the rest of the line, `_` for RETURN, up to 80 characters; a routine on the IRQ vector ($0314) puts **one key** into the buffer each interrupt when it is empty (NDX, $C6, is 0), and when the text has run out puts the vector back. The routine and its text are copied to $CC00 (its `EXT1`). A key at a time means a program that empties the buffer before it asks (`POKE 198,0`, common before GET) loses one key at most.

**The keyboard buffer at a program's start: the program decides** (the user, 2026-12-12). A **command-line program** (imon's commands, a BASIC program, anything that reads its input with CHRIN or GETIN) **does not clear** the buffer: what is typed ahead is its input. A **GUI program clears it by default** (`sys_init` in `common/app.inc`, Bench), so a key pressed while it loads (RETURN from the shell, a click's key) does nothing unwanted; a GUI program that takes typed-ahead keys says so (a flag before `sys_init`) and keeps them. Typeahead that must reach a GUI program goes in after its start, from the interrupt, one key at a time (as kmon64 does), so it comes after the clearing.

**Parameters as typeahead (planned, the user 2026-12-12: "a shell feature which turns defined command parameters into typeahead and runs the program").** Many programs, old BASIC ones most, take their parameters by asking (INPUT "FILE NAME"; "DRIVE"; "PLAY AGAIN?") rather than from a command line. A program's resources ([RESOURCES.md](RESOURCES.md), its `.APP` or `.R64` lines) can say **how its questions map to parameters**: a line such as `KEYS {1}_{2}_` (the first argument, RETURN, the second, RETURN). The shell then turns a command line into typeahead and runs the program:

```
CONVERT SONG.MID 9      → runs CONVERT with the keys "SONG.MID⏎9⏎"
```

so a program that only asks can be used like a command (in a batch file, from Bench's "run with arguments", from another program), and a program that reads its arguments the run64 way ([Arguments](#arguments)) needs no `KEYS` line. Without arguments the program runs and asks as before. **Small, with room to grow** (the user: "with interesting possibilities, but not too large"): the shell's part is a short loop over the line, a few marks only:

| Mark | Typed |
| --- | --- |
| `{1}`…`{9}` | that argument (nothing when it is missing) |
| `{*}` | all the arguments, as typed |
| `_` | RETURN (as kmon64) |
| `{1:8}` | the argument, or `8` when it is missing |

Everything else is typed as it stands. What this already allows: answering a menu (`KEYS 2_{1}_`: choose 2, then the name), a fixed answer to a question a program always asks (`Y_`), several programs set up the same way in a batch file. Not in it: conditions, waiting for a prompt, loops (a batch file or a program does that). Where the text waits: below.

imon and amon would take the same command (`K`, `'`, `_`), as better versions of kmon64, and mend what can go wrong there:

- **The text's length**: the copy counts up to 255 characters into a place of 80; ours stops at the end of its place.
- **`K` twice**: while the first text is still being typed the vector points at the routine already, and the second `K` keeps that as the vector to go on to, so the routine jumps to itself (the machine hangs). Ours keeps the text going: a second `K` replaces or adds to the text and leaves the vector alone.
- **Where it lives**: $CC00 is often a BASIC program's own (machine code at 49152), and xdos64's exchange area now. Ours: with xdos64, in the nucleus (protected as the core is) or the REU, any length; without, a short text in page 1 beside KEEP (kmon64 keeps its command line at $0160-$01B8 for the same reason: page 1 outlasts LOAD and RUN), the routine in the launcher.
- **What still breaks it**: a program that takes the IRQ vector for itself (most BASIC programs do not; games do: the text then waits, or the shell takes it out when the program ends), or reads the keyboard through the CIA instead of the KERNAL (GETIN and INPUT read the buffer).

## Commands

Planned: defined commands, command sets and assigns ([COMMANDS.md](COMMANDS.md)). Now:

Small programs meant to be run from a shell with arguments (in `cmds/`; XDOS64 in `xdos/`, TBUF in `imon/`; all on the .d81; the .d64 has CHOOSE, INFO, MIDIPLAY, KLANG and XDOS64, the sound apps and the system):

<img src="img/screens/info.png" alt="INFO 0.11 run from imon: the machine report, a 512 KB REU" width="640">

| Command | What |
| --- | --- |
| `XDOS64` | put the nucleus at $CF00, with a copy of the launcher that programs using the tape buffer do not overwrite ([SYS.md](SYS.md), Resident and transient) |
| `TBUF` | a BASIC test: clears the tape buffer, then ends (it comes back only with xdos64) |
| `INFO [/F] [/D] [IMAGE]` | the machine (`MACHINE`: the names of what it is, from the machine type, [SYS.md](SYS.md#capabilities): `C64` or `C128 IN C64 MODE`, `SX-64`, `ULTIMATE 64`, `MEGA65 OR C65`, then `ULTIMATE II`, `TURBO CHAMELEON`, `FAST` (the CPU faster than a C64's now): `MACHINE  C128 IN C64 MODE, ULTIMATE II`; VICE cannot be told), the KERNAL and JiffyDOS, PAL or NTSC, a VDC, the SIDs ($D400, and $D420, $D500, $DE00 for a second), an REU and its size, xdos64 (its version, its launcher's, the library's API, or `NOT LOADED`; `NO LIBRARY` when the RAM under the KERNAL was overwritten), an Ultimate's command interface (its kind and IEC drive, the firmware: 3.15 or later, or older, told by whether it has GET_FATNAME, since no command gives the version; then the answers), then each drive 8-30 and its status line. `/D` resets each drive with `UJ` first, so the status line names the DOS and its version; without it no drive is reset and the line is the drive's last answer (so a file left open on a drive, as an output redirection would leave one, stays open). With an image's name (on the Ultimate's software IEC drive), mounts it on drive 8 as Minibench does, showing each step's answer. `/F` also saves everything it prints as `INFO.TXT` (SEQ, replaced each time) on the drive INFO was loaded from: plain text, upper case, a CR after each line, to read on a PC (Ultimate: from its USB stick or SD card) |
| `ALARMCLOCK` | **ALARM CLOCK** (CLOCK until 0.26; an app since 2026-12-12: `ALARMCLOCK.R64`, in TOOLS on the .d81; `ALARMCLOCK` runs it, `sh_run` adding `.R64`, and amon's defined command `CLOCK` too) a clock, a stopwatch, a timer and an alarm, as four tabs (C, W, T, L: the tab bar at the bottom, each tab's buttons in the header, [GUI.md](GUI.md#the-tab-bar-row-23-a-programs-views)). **Setting the clock**: `S` (the SET button) enters set mode, where H and M move the hour and the minute on and Z sets the seconds to :00; `S` again, RETURN or another tab leaves it. Out of set mode those keys do nothing, so the time is not changed by a stray key. **The stopwatch**: SPACE or a click on the face starts and stops it, Z zeroes it; minutes, seconds and tenths, up to 99:59.9. **The timer**: M a minute more, S ten seconds, SPACE or a click on the face starts and stops, Z zeroes; at 0 it rings (the alarm's sound, below) and the border flashes, for a minute or until a key. Both go on counting in the other tabs, and show their minutes and seconds large, tenths small, or on the analog face the minute and second circles. **The clock**: the hours and minutes in large digits (made of reversed spaces in the ROM font), the seconds below with a bar that fills through the minute, a blinking colon. The time is the CIA's time-of-day clock (CIA 1, set to 50 or 60 Hz by the KERNAL's TV standard); on an Ultimate it is set at the start from the Ultimate's own clock (`GET_TIME`) and the status line shows the date; else CLOCK writes back the time it finds, so it counts (the CIA's clock stands still after a reset until it is set). Keys: `H` the hour up, `M` the minute up, `Z` the seconds to zero, `Q` or RUN/STOP to quit. **`A` the analog face**, a toggle (the ANALOG button, lit when on; `A` again for the digital face): the numbers 1-12 round a circle and three circles (sprites) going round: a dark grey ring round the hour's number (moving on with the minutes), and on a track a little inside, overlapping it a little, a filled dark grey circle the minute and a smaller light red one the second, in front; HH:MM:SS in the middle. They slide: the dot moves every tenth of a second, the rings every second, between the 60 places (so each passes right over its number). **C= + F full screen**: the face alone, without the bars (C= + F or RUN/STOP: back). **The mouse** (1351, port 1): the pointer shows once it moves; a click on a header button does its key, a tab chooses it, the close box quits, any click leaves full screen. **The alarm** (L, 0.27): its time in large digits; `H` and `M` move its hour and minute on, `O` turns it on and off (the ON button, lit when on), `S` chooses the next sound and plays it, `P` plays it again; its name below the time and on the status line. Checked once a second whatever tab is shown, full screen too: when the clock comes to the alarm's minute it rings, once in that minute (setting the alarm or turning it on does not ring in the minute it is set in). Ringing: the alarm's tab comes up (out of full screen), the sound again and again with half a second between, the border flashing, for a minute; **SPACE or Z (SNOOZE)**: again in 5 minutes (the status line says when), **S, RETURN or RUN/STOP (STOP)**: stopped, the alarm still on for the next day; other keys do nothing then. **The sounds**: `ALARMS.SN64` ([FILES.md](FILES.md); BEEPBEEP, BELL, CHIME, CUCKOO, ROOSTER, KLAXON, SIREN, GENTLE, BUZZER, MORSE), read from the drive ALARM CLOCK came from when the alarm tab is first shown (byte by byte, at most 1 KB, to $3200; a table of 1-50 rows): its sounds are the rows that no row chains to, up to 32. Without the file (or another table edited in Sonido64 under that name that does not fit), a beep of its own, BEEP (the status line says `NO ALARMS.SN64`). They play with the small sound driver (`src/sound.s`, `SND_SMALL`, as xdos64 and BALLS: chains on the same voice, no NTSC pitch scaling), stepped once a frame by the main loop. The timer rings with the same sound. **It rings only while ALARM CLOCK runs** (the screen says so): an idea for later, KEEP or the core keeping an alarm running in the background (the CIA's own TOD alarm and an IRQ). The TOD keeps counting after ALARM CLOCK ends, until the next reset or power-off; quitting silences the SID |
| `BOXES` | a demo, as the Amiga's Boxes: filled boxes in random colours, as fast as possible, in a window: the title bar with the close box (a click quits), the boxes below. Q or C= + Q (or RUN/STOP) quits, F or C= + F full screen (the boxes alone; again, or RUN/STOP, back). Then how many a second it drew (`648 A SECOND FOR 9 SECONDS` on a PAL C64, full screen; the keys and the mouse are looked at once a jiffy). Text mode: the screen is solid cells (reversed spaces), so a box is only its colour written into the colour RAM, a column at a time through 25 unrolled stores entered at its top row, an RTS put after its bottom row (5 cycles a cell). The corners and colour from a 16-bit xorshift. SPACE: one box a frame, or as many as it can (it starts fast). |
| `PLANETS` | a demo in three tabs (P M E). **PLANETS**: the solar system seen from the north, the eight planets (sprites) where they are, round the sun on dotted orbits (evenly spaced, not to scale), the equinox to the right. **MOON**: the moon as a big sphere in quarter blocks, lit as it is (from the north: waxing on the right), its seas in light grey, the dark side black with a grey rim; its phase, how much is lit, its age. **EARTH**: the earth as a big sphere seen from 20 N, the world map on it (`tools/worldmap.py`, drawn by hand), land green and sea light blue by day, dark grey and blue by night, the ice white; where the sun is overhead; `,` and `.` turn it. The date and time from the Ultimate's clock, else when it was built; a clock on local time: `make UTC_OFFSET=1` (hours). Within about 2 degrees of fuller calculations (Kepler's equation; Meeus' terms for the moon and sun). CRSR right / left a day, down / up 30 days, + / - an hour, SPACE runs (a day a frame, an hour on EARTH), T now, F or C= + F full screen (the picture alone, the border black; `PLANETS /F` starts so; RUN/STOP back), Q or RUN/STOP quits. **The mouse**: the pointer when it moves (sprite 7: on PLANETS Neptune is then a ball in the text); a click on the close box quits, on a tab shows it, on EARTH's globe turns it (the left or right half); in full screen any click leaves it. Light only (space is the screen's black). |
| `LISSAJOUS` | a demo: seven balls (sprites 0-6) along the Lissajous curve x = sin(A t + PHASE), y = sin(B t). In the button bar, each with its value: **A** and **B** (1-9), **PHASE** (0-338 degrees, 16 steps), **GAP** (0-31: the balls' distance along the curve), **SPEED** (0-9 steps a frame). The letter raises a value, shifted lowers it (round at the ends); a click on the button raises it, the right button lowers it. R: the values at the start; SPACE stops and goes on; F full screen; Q or the close box quits. In the ROM font, light or dark |
| `PUZZLE` | the 15 puzzle, as the classic Mac's: a 4 × 4 board of 15 sliding tiles and a hole, the tiles a PETSCII picture cut in 16 (SUNSET, CAT, HOUSE, C64, and NUMBERS, the Mac's 1-15). A click on a tile in the hole's row or column slides it and those between; the CRSR keys (or a joystick in port 2) move the tile next to the hole. Buttons: **NEW** (N, RETURN, fire: shuffled by 120 random moves), **PICTURE** (P; shifted or the right button: back), **SOLVE** (S), **QUIT** (Q, RUN/STOP, the close box). The moves are counted; solved, the hole is filled and a fanfare plays. Each picture has its own background colour (\$D021 changed at rows 2 and 23). Sounds from its own copy of the sound driver, as BALLS: a slide, a refused move, the shuffle's rattle, the fanfare. The pictures from `tools/puzzle_tab.py` |
| `KEYCAPS` | (an app since 2026-12-12: `KEYCAPS.R64`, in TOOLS on the .d81; `KEYCAPS` runs it, `sh_run` adding `.R64`; KEYS until 0.04) the keyboard on the screen, as the Mac's Key Caps: every key in its place, lit cyan while it is held (the keyboard matrix read once a frame, as many keys at once as it tells apart; RESTORE through the NMI). With SHIFT, C= or CTRL held, each one-character key shows what it types then, from the KERNAL's own tables: the PETSCII graphics are there to be found. What is typed goes into the line at the top (DEL, CLR as usual); the status line names the last key and the code it gave (hex and decimal). The mouse: a click on a key types it; on SHIFT, C= or CTRL holds it for the next key (lit yellow), on SHIFT LOCK until clicked again. Buttons: CLEAR, CASE (the other set, as SHIFT + C=), SOUND, QUIT. **Sounds** (0.05, SID voice 1): each key pressed or clicked sounds. A one-character key is a note of C major, left to right along its row, each row an octave above the one below (Z X C ... from C2, A S D ... C3, Q W E ... C4, the digits' row C5; PAL or NTSC pitch), so the keyboard plays music; SHIFT, C= and CTRL a tick, RETURN a bell, DEL and CLR/HOME a sweep down, RESTORE one up, SPACE a thump, the other keys a click. SOUND (light green while on) turns them off; off from the start when the system's sounds are off (PREFS); quitting silences the SID. Every key is there to be looked at, so none quits: RUN/STOP + RESTORE, the close box or QUIT |
| `MIDIPLAY ["NAME"]` | a MIDI file player ([MIDI.md](MIDI.md)): plays standard MIDI files of type 0 and 1 (up to 16 tracks; files up to about 48 KB, converted as they are read into a compact form in the RAM up to $BFFF, BASIC's ROM switched out) on the SID's three voices, timed exactly from the raster IRQ (the same tempo on PAL and NTSC). The sounds from an instrument library: `GM.IN64` (General MIDI, on the disk) at the start, another with LIB; without one a small set built in. Buttons: **OPEN** (O, C= + O: the file chooser), **PLAY** (P), **STOP** (S; again: to the start), **LIB** (L), **QUIT** (Q, C= + Q, the close box); SPACE or RETURN (fire in port 2) play and stop, RUN/STOP stops. Shows the file, the tempo, the time, a bar of how far, the three voices with their notes and instruments, and a piano keyboard (C2-E7) lit by the held notes. Type 2 files and SMPTE time are refused with a message |
| `KLANG ["NAME"]` | the instrument editor, a first sketch ([KLANG.md](KLANG.md)): the library NAME (or `GM.IN64`) as a list, the chosen instrument's 16 bytes as fields (CRSR left/right, `+` `-`), the C64's keys as a piano (Z S X D C ..., Q 2 W 3 E ...; F1/F7 the octave), a piano keyboard on the screen; OPEN (O), SAVE (C= + S), QUIT (C= + Q) |
| `BALLS` | a demo: up to seven balls (multicolour sprites 0-6) bouncing in gravity, off the window's sides and off each other (a collision of equal masses: the impulse along the line between their middles, so momentum is kept; pushed apart when they overlap). A click in the window adds a ball there (the eighth replaces the oldest). In the button bar: **GRAV** (0-9, 0 none), **BOUNCE** (0-8: the eighths of its speed a ball keeps in a bounce), **BIG** (twice the size, lit when on), **NEW** (a ball at a random place), **KICK** (every ball thrown up, and the screen shaken a little: the VIC's smooth scroll), **CLEAR**, **QUIT**. The letter raises a value, shifted lowers it; a click raises it, the right button lowers it. SPACE stops and goes on; F full screen. The floor slows a rolling ball; speeds stay below 10 pixels a frame. Sounds from its own copy of the sound driver (`src/sound.s` in its small form, as in xdos64) with BALLS' own table: a hard bounce off a wall or a ball, the kick (two voices), a new ball, a click for the other buttons |
| `SYSINFO` | INFO's report as an app with tabs, the mouse and the keys: the machine, the sound and video chips, memory and what is resident, the REU, the drives and the Ultimate ([SYSINFO.md](SYSINFO.md); `SYSINFO.R64`, on the .d81) |
| `CHOOSE [DRIVE]` | choose a file with the file chooser (keys or mouse), then print it as it can be loaded: `"/GAMES/:FOO",8` (GUI.md, Choosing a file) |

<img src="img/screens/clock.png" alt="ALARM CLOCK 0.27's analog face (dark): 10:09, the hour ring on 10, the minute circle and the second dot near 2" width="640">

## What a program does to fit in

The full list, with the reasons, is in [RUNNING.md](RUNNING.md); in short:

- At start, keep what will be changed: BASIC's zero page, the IRQ vector and interrupt sources, $01, the VIC-II registers, the colours, the cursor colour and SHIFT + C= (COLOR, MODE), the stack pointer.
- End through BASIC: `RTS` from the `SYS` with the stack as it was, `END`, or an error. Not a reset.
- On quitting: wait until no key is held (at most about a second), silence the SID, put everything back, empty the keyboard buffer (NDX), clear the screen editor's modes (QTSW, INSRT, RVS), clear the screen.
- Never RESTOR, IOINIT or CINT: they reset what the shell set up.
- Leave $0300-$0301, KEEP ($0110-$013E) and $0334-$03FB alone.
- Leave the KERNAL's cursor as new: not blinking, not shown, the colour under it the cursor's (below).

### What a program gives back: `common/app.inc`

The list above as shared code: a program that takes the screen calls `jsr sys_init` first thing (which also finds the capabilities and checks the program's needs: [APPS.md](APPS.md#4-starting), [SYS.md](SYS.md#capabilities)) and ends with `jmp sys_quit`, which returns to whoever ran it (BASIC's `SYS`, then READY and the shell) from any depth of subroutines.

| Entry | Does |
| --- | --- |
| `sys_init` | keeps the stack pointer (the `SYS`'s), VIC-II `$D011 $D015 $D018 $D01A $D020 $D021`, `COLOR`, `MODE`, `CINV`, `R6510`, and the zero page `QUIT_ZP_AT`.. (`QUIT_ZP_N` bytes) if defined |
| `sys_quit` | waits until no key is held (at most about a second; port 1's lines, a mouse's or a joystick's, are not counted), puts the stack back, then `sys_back`, whose `RTS` returns to the `SYS` |
| `sys_back` | all but the keys and the stack, for a program that goes on with BASIC's screen (CHOOSE and BOXES print an answer, Minibench runs a program): `quit_hook` (if `QUIT_HOOK`), the SID silent (gates off, volume 0; a second one at `QUIT_SID2`), the raster IRQ off and acknowledged, `CINV` back, CIA 1's timer IRQ on, the zero page, the VIC-II registers (the sprites off), `COLOR`, `MODE`, `R6510` (BASIC's ROM), NDX QTSW INSRT RVS 0, the screen cleared, **the cursor reset**, `CLI` |

Defined before the include, all optional: `QUIT_HOOK = 1` (the program's `quit_hook` is called first, the IRQ still running: its own sound driver silent, the NMI vector, sprite registers it changed, BASIC's pointers), `QUIT_ZP_AT`/`QUIT_ZP_N`, `QUIT_SID2` (a fixed address; a SID found at run time is silenced in `quit_hook`), `QUIT_DATA = 1` (its variables in DATA, for a program that clears its BSS after `sys_init`). Its variables are 16 bytes and the zero page kept; they and the code must be outside $A000-$BFFF ($01 is put back before the last of them is read). The size: [SIZES.md](SIZES.md#modules).

**The cursor.** The KERNAL blinks the cursor from its IRQ whenever `BLNSW` is 0, also while a program runs (its own IRQ goes on to the KERNAL's) and while BASIC prints READY. A blink "on" keeps the colour of the cell under it in `GDCOL` and sets `BLNON`; the next blink puts that colour back, at wherever the cursor is then. So a program that leaves the blink running, or turns it on before it clears the screen (MIDIPLAY up to 0.07 and CHOOSE up to 0.11 turned it on before clearing the screen), leaves a colour of its own screen as the cursor's: a white cursor at the shell's prompt. `sys_back` ends with `BLNON` 0, `GDCOL` = `COLOR` and `BLNSW` 1: the cursor stays off until BASIC's or the shell's input turns it on (the KERNAL's input loop sets `BLNSW` from `NDX` itself). txed64 does the same on its own way out (it ends through READY, keeping its text as the BASIC program); imon and amon (0.10, 0.09) also reset `BLNON`, `GDCOL` and `BLNSW` when a program comes back, so a program that does not use app.inc is mended too.

Used by Sonido64 (`QUIT_ZP_AT` = $02, 142 bytes; its driver silenced in `quit_hook`), Minibench (`sys_back` also before it runs a program; `quit_hook` lets the last sound finish), CLOCK, CHOOSE, BOXES, PLANETS, UILAB, LISSAJOUS, BALLS, PUZZLE and KEYCAPS (`quit_hook`: the NMI vector back), MIDIPLAY and KLANG (0.08, 0.04: the engine's 4 bytes of zero page; `quit_hook`: both SIDs silent).
