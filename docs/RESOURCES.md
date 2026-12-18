# Resources (planned)

A **resource** is a list of numbered text lines in memory, linked one to the next as BASIC keeps a program, each line a **REMX line** (below): BASIC's `REM` token, `X` and a space, then the resource's text, not tokenized. A **resource file** is one on disk: a PRG (written at $A000 by the build and Minibench; its load address does not matter to the readers), its first line `0 PRINT"RUN64 RESOURCE":END`. As `LIST` shows one:

```
0 PRINT"RUN64 RESOURCE":END
10 REMX ; AMIGADOS COMMANDS FOR IMON
20 REMX DIR      $%
30 REMX DELETE   @S:%
```

### The line format: REMX

**Decided 2026-12-13 (the user: "it might be sensible to be able to begin each line with two bytes, a token for REM and letter X (possibly followed by space). These would show in basic as REMX (like rem extended or remix), followed by resource text.").** A resource line's text is:

| Byte | What |
| --- | --- |
| 1 | `$8F`, BASIC's `REM` token |
| 2 | `X` ($58) |
| 3 | a space ($20) in a file; in memory a program may keep bits of its own here (below) |
| 4 on | the resource's text: its first character its kind (`?` `^` `.` `,` `+` `!` `#` `=` `&` `;`, or a letter for the program's own), up to 247 characters, no $00 |

- **What it gives**: BASIC passes over REMX lines when it runs, so resource lines can sit anywhere among BASIC lines (a `NAME.R64`'s after its `SYS` line, below); `LIST` shows them as `REMX ...` ("rem extended", "remix"), and they are changed in BASIC's own screen editor (`LOAD`, `LIST`, a line typed over, `SAVE`) or in txed64's BASIC mode, where `REM` is tokenized and the rest kept as typed. Readers find them by two bytes.
- **Readers** take a line that starts with `$8F X` and read its text from the fourth byte; any other line (the stub line 0, a program's `SYS` line, ordinary BASIC) is passed over. Minibench (`ap_read`) takes the text after the third byte of a REMX line, and passes over any other by its first character not being a kind (it looks for its `SYS` line too); CLI (`at`, `imon/amon.inc`) takes REMX lines only; `tools/apps.py` likewise.
- **The third byte, in memory**: a program that keeps a resource in memory may use the space as bits of its own, one byte per line (marked, done, chosen, seen: whatever it needs), e.g. bit 7 set as a flag; nothing on disk ever has them: **every program that saves a resource writes the byte back as a space ($20)**, and a reader of a file takes the third byte as it comes (so a file with bits in it still reads). None uses it yet.
- **Costs**: 3 bytes a line more than plain text (`-APPS` 729 to 855 bytes, `CLI.APP` 935 to 1055; a `NAME.R64` 2 bytes a line more than its earlier `REM` lines).
- **Writers**: `tools/lines.py` (every resource PRG the build makes: `-APPS`, `CLI.APP`; an app's lines in its `NAME.R64` with `--rem`; CLI's built-in copy) and Minibench's SCAN (`ap_save`). Older files (lines without REMX, a `NAME.R64`'s `REM+...` lines) are no longer read: there are no old disks to care for yet.

**The first line of a resource file** (2026-12-12, the user: "making a first line of resource file something like PRINT "this is a run64 resource":END would make it better if one runs a resource file as a program accidentially"): `0 PRINT"RUN64 RESOURCE":END`, tokenized, so a resource file loaded and `RUN` says what it is instead of a syntax error, and `LIST` shows it first. Every resource file has it (`tools/lines.py` writes it into every resource PRG; Minibench's `ap_save` into `-APPS`); readers pass it over (it is not a REMX line). A `NAME.R64` has none: it is a program, its line 10 the `SYS`.

Programs read only this form, never a SEQ file, to keep their code small: text made elsewhere is opened in the editor as a SEQ file, switched to LINES with F1, and saved. How the lines are kept and found: [INTERNALS.md](INTERNALS.md#lines-in-memory-and-our-own-lnkprg).

## Two that already exist: BASIC programs and directory listings

The same form is older than this project: two things every C64 has are already resources.

- **A BASIC program** is a resource whose lines are tokenized (and a resource file is a BASIC program whose lines are REMX lines): the same links, the same line numbers, at $0801. The editor's BASIC mode is its LINES mode with the keywords tokenized; the routines that find a line by its number, walk the links and relink after a change are the same for both (BASIC's own FINDLN and LINKPRG do it for a program).
- **A directory listing**, as a drive sends it for `LOAD"$",8`, is one too: a load address ($0801), then a line for the header, one per file and one for the blocks free, each with a link and a number: the file's size in blocks, the header's drive number, the blocks free. `LIST` shows it because it has a BASIC program's form. So a program can read a directory as it reads any resource: by following the links, the number of each line its blocks, the text its name and type in quotes; and a listing saved to a file is a resource file whose numbers are blocks.

So the line number is an identifier in a resource file, a BASIC line's number in a program and a size in a listing: the form is the same, what the numbers mean is the file's kind. Minibench reads its listing from the drive as such lines (`read_dir`, channel 2: the link passed over, the number as blocks, the name in quotes, the type after it).

## What is kept as resources

| Resource | What | Where it is described |
| --- | --- | --- |
| `NAME.R64` | an app made for run64: the program with its resource lines inside, as REMX lines (title, what it opens, needs) | below |
| `NAME.APP` | a program file: what a program is, where, what it opens and needs; CLI's holds its commands (built: `CLI.APP`) | below |
| `ASSIGNS` | device names and paths (`SYS:`, `C:`) | [COMMANDS.md](COMMANDS.md#file-specs-and-assigns) |
| `-APPS` | which program opens which documents: Minibench's apps table, made from the apps' (`.R64`) lines | [below](#minibenchs-apps-table--apps), [MINIBENCH.md](MINIBENCH.md#opening-documents-the-apps-table) |
| icons | Minibench's file icons, a program's own icon | below |
| sprites | mouse pointers, a game's figures | below |
| characters | custom characters, a whole font | below |

## Program files (.APP)

A **program file**, `NAME.APP`, tells how to run a program, as Windows's `.PIF` (program information file) and a Linux `.desktop` file do: where it is, what it opens, what it needs. Its lines are a resource, and **a line's first character says what the line is**, so the line numbers are only its order:

| First character | The line | Example |
| --- | --- | --- |
| `?` | the title, a line of help | `?SONIDO64, THE SID SOUND EFFECT EDITOR` |
| `??` | the typed arguments' template (`common/args.inc`), line 11, put by `prog_info`; CLI's `NAME ?` prints it | `??IMAGE,/F,/D` |
| `^` | the executable: a file spec, or a folder where the program is (its name then the `.APP`'s) | `^*:SONIDO64`, `^U:/USB0/C64/SIDPLAY.PRG` |
| `=` | an assign the program wants ([COMMANDS.md](COMMANDS.md#file-specs-and-assigns)) | `=SND 8://SOUNDS/` |
| `.` `,` | documents it opens: an extension, a CBM type | `.SN64 .SON64 ,U` |
| `+` `!` `#` | its letters: capabilities, requirements, memory written ([SYS.md](SYS.md#the-letters)); `+...H` marks a program **turbo-OK** (runs right at a U64's 48 MHz), read by Minibench before it runs one ([MINIBENCH.md](MINIBENCH.md#turbo-a-u64)); a letter in lower case is one switched off | `+PNEAJKGH !M #TB` |
| `&` | data: a name, then bytes in base32 (below): a sprite, a character, a sound | `&POINTER AAAAAH...` |
| `;` | a note, for people | `; SAVE WITH S` |
| a letter | the program's own lines: CLI's commands | `DIR $%` |

```
10 ; CLI.APP: CLI'S PROGRAM FILE
100 ?CLI, THE SHELL: AMIGADOS'S COMMANDS
110 ^*:CLI
120 +PNEIODTK #TKL
1000 DIR      $%
1010 TYPE     T %
```

Every kind but the program's own is read the same way by every reader: Minibench, a shell, INFO. A reader takes the kinds it knows and passes over the rest, so a kind can be added later without breaking an old reader.

**Why a file of its own, beside the program.** A program we did not write (a game, a tool on the USB stick) cannot carry its letters in its first block ([SYS.md](SYS.md#the-letters)): its `.APP` can, and says where it is, so a folder of `.APP` files is a menu of programs kept anywhere. A program brings its own `.APP`; no shared list is edited. What it costs on a 1541: a directory entry and a block each, and a file read for each, so a listing reads only the `.APP` files whose programs (Minibench's table, below: the fast index, made from the `.APP` files) does not have yet.

**Resources in the program file itself (proposed 2026-12-12, the user; built the same day for the apps, `NAME.R64`; REMX lines since 2026-12-13).** A machine-code program starts with BASIC lines anyway (line 10, `SYS`); more lines after it, REMX lines, hold resource lines, so the program and its resources are one file. MIDIPLAY.R64, as `LIST` shows it:

```
10 SYS2157
20 REMX +PNCEIDAGKJ #TEBR
100 REMX ?MIDIPLAY, THE MIDI FILE PLAYER
120 REMX .MID
```

**How it is built** (the simplest layout: the code follows BASIC's end, as before, and the assembler moves the `SYS` address past the lines). The lines are written in `data/apps/NAME.r64.txt` (numbered from 21; `;` notes and `^` lines are left out: the program is the file itself); `tools/lines.py --rem` makes them `build/NAME.r64.inc` (`R64_LEN`, their bytes, and the macro `r64_lines`); the program includes it before its BASIC stub, and `prog_info` (`common/proginfo.inc`) puts line 20, the letters it is given (`REMX +... !... #...`: a resource line too, so every reader reads the letters as any other line), and then those lines between line 10 and BASIC's end (`$00 $00`); `PI` and the letters follow as before, then the code. The program skips them: `SYS` jumps past. Each line costs 8 bytes besides its text (link, number, `REMX` and its space, the 0).

- **The same lines as a `.APP`**: after REMX and its space comes what a `.APP` line holds, its first character its kind (`?` `^` `.` `,` `+` `!` `#`, a letter for the program's own). A reader of `.APP` files reads these too, the same way; a shell reading the first block or two gets the title, the extensions it opens, the needs and the defaults without a separate file. Minibench learns what an app opens from the app alone (`ap_read` takes REMX lines; at the `SYS` line of a `.R64` being scanned the file itself becomes the program; the reading stops at BASIC's end, a block or so).
- **Harmless to BASIC**: `RUN` goes to line 10's `SYS`; when the program returns, BASIC goes on through the REMX lines and ends. `LIST` shows them as they are: a readable description of the program. The program's code starts after BASIC's end ($00 $00), as now.
- **The program reads its own**: they are in memory from $0801 (TXTTAB), the line links and numbers as in any resource, so `find a line by number` (above) works on them without loading anything; a program's messages, help, icons, defaults ready to use.
- **Limits**: no $00 byte inside a line (it ends it), and LIST expands any byte $80 or above into a keyword even after REM, so binary data goes in as base32 (below) and text stays PETSCII below $80. Every line costs 8 bytes (link, number, REMX and its space, the 0) and stays in memory under the program. The letters are both line 20 (`REMX +... !... #...`, so LIST shows them and one parser reads all) and after BASIC's end (`prog_info`'s `PI` block, for programs without resource lines).
- **Precedence**: a `NAME.APP` next to the program (the user's own settings, written back) comes after the program's built-in lines and overrides them; the program's lines are the defaults.

**Apps as `NAME.R64`, settings in `NAME.CFG` (decided 2026-12-12, the user; replaces the proposal below; built the same day, `NAME.CFG` later).** The extension `.R64` (run64's, used by nothing else we know of; `.APP` was dropped: macOS takes `.app` for its own applications when files are copied off a card; `.RUN` is generic) marks **an app made for run64, to be clicked**: Minibench's short list is built on it (below). An app is one file, `NAME.R64`: the program, with its fixed resource lines inside it as `REM` lines (above): the title, the extensions it opens, its needs, its **default** settings. It is written once, by the build, and never by the program (rewriting a 50-block program to change one setting is slow, risky if it fails half way, impossible on a write-protected disk). What changes, the user's settings and other small data the program keeps, goes in a separate file, **`NAME.CFG`**, beside it: the same lines (`WORD VALUE`, a letter first), small, written when something changes (scratched, then written, or `@0:` where the drive allows it, [SYS.md](SYS.md)). At start the program reads its own defaults (its `REM` lines, already in memory), then `NAME.CFG` if there is one: its lines override the defaults. No `.CFG`, or one that cannot be written: the defaults, without a fuss. **The first one: `MB64.CFG`** (Minibench 0.57, one file for all three builds, on the drive Minibench is loaded from): its place, for after a power-off ([MINIBENCH.md](MINIBENCH.md#coming-back-to-the-same-place)). It is written rarely (on quitting, and before running a program when the last write was 10 minutes ago or more), so a lost one costs little. In the lines format it is `DRIVE 8`, `DISK NAME ID`, `PATH /GAMES/SUB`, `FOLDER 2`, `FILE NAME`, `INDEX 3`, `TOP 0`, `VIEW SHORT`, `TURBO AUTO`, a SEQ file, read tolerantly; that costs Minibench 1.1 KB of code (4 blocks), so the default build (`MB_CFG_TEXT = 0`) writes the place's binary block instead (a PRG of one block, checked by its mark and sum) until there is shared code for reading `.CFG` lines. Commands (INFO, CLOCK, ...) and the shells (Minibench, CLI, imon, xdos64) keep plain names (typed in CLI, not clicked). **Run by name, an app is found without its extension**: every shell's `sh_run` (`common/launcher.inc`: Minibench, imon, CLI, CHECKLIST's run lines) looks for a name without a `.` on the drive first (an OPEN, its first byte read: one directory search), and when it is not there runs `NAME.R64` instead, the arguments moved on (`MIDIPLAY CHASE.MID` typed in CLI runs `MIDIPLAY.R64 CHASE.MID`, COUNT at the arguments). The apps on the disks: MIDIPLAY, SONIDO64, KLANG, TXED64, and on the .d81 READ, CHECKLIST, ISHOWSPEED, UILAB, SYSINFO; Minibench's own names for them (EDIT's `//:TXED64.R64`, `.MID`, `.SN64`) and `-APPS` give the full name, so nothing is looked for twice. CHECKLIST, a shell for its run lines, comes back as `//:CHECKLIST.R64` (16 characters: the most KEEP holds). Old disks (a separate resource `.APP` beside the program) are no concern for now.

**Minibench's short list** (built in Minibench 0.51, A switches, [MINIBENCH.md](MINIBENCH.md#the-short-list); which view a directory opens in, decided once when it is read, the user: **the full list when it fits on one screen**, where a short list hides more than it helps; **the short list when it is longer**, on any disk, with or without a `.R64`, as the first file is always in it; either one key away from the other, and a directory the user switched stays as they left it): **the first file on the disk** (the one `LOAD"*",8,1` loads, whatever it is), **apps** (`.R64`, with their icon and title), **documents an app opens** (their extensions, from `-APPS`), **directories and disk images**. Hidden: plain PRGs (most of any old disk: "just about any file on any C64 disk is a PRG with no name", the user), `.CFG`, hidden files, the rest.

**A program's settings in its `.APP` (proposed 2026-12-11; replaced by `.CFG` above).** The program's own lines (a letter first) can hold its settings and preferences, small things it should remember between runs: KLANG's octave and the library it had open, MIDIPLAY's library, the last folder. Written as words and values, one a line (`OCTAVE 3`, `LIB GM.IN64`, `DRIVE 10`), so they can be read and changed in the editor as well. The program reads them at start (the shared init could do it: the `.APP` is found where the program was loaded from) and writes the file back when one changes (scratched, then written, the drive's answer read: a write-protected disk keeps the old settings without a fuss). Other readers pass over these lines, and Minibench's `-APPS` keeps only the `^ . ,` lines, so settings never reach the table. **Not here**: the machine's and the user's settings that every program shares (the theme, the joystick's port, a left-handed mouse: `CAP_PREFS`, [SYS.md](SYS.md#capabilities)), which belong to one file the core reads. Open: whether a program on someone else's disk (a read-only one, the USB stick) keeps its settings elsewhere, e.g. in a `.APP` of the same name on the home drive.

The name: `.APP` says it is about a program. On sd2iec and CMD drives a `NAME.APP` could later also be a folder holding the program and its files, as a Mac's `.app` is.

CLI reads `CLI.APP` (now: its commands, the letter lines). **Minibench reads the `^`, `.` and `,` lines** (Minibench 0.45, below) to open documents, and **runs the program a `.APP` is about** when it is chosen (RETURN, a double click; Minibench 0.48), with no arguments, the first of:

1. **the `.APP` itself**, when its first line is a `SYS` (token $9E after the link and the line number): a program with its resource lines in it (above), run as any program;
2. **its `^` line's program** (`*` the drive the `.APP` is on);
3. **`NAME`**, the `.APP`'s name without `.APP`, on the same drive, if a `$:NAME` listing finds it (the last resort, as a `^` line missing implies: chosen, to confirm, [UNSETTLED.md](UNSETTLED.md)); else `NAME.APP NAMES NO PROGRAM`.

A `NAME.R64` is a program and runs as itself. The other kinds the other kinds (the requirement check before a run, CLI's requirement checks) are still planned.

The disks carried `.APP` files for the document apps until 2026-12-12; now their lines are inside the apps (`data/apps/NAME.r64.txt`, above): `MIDIPLAY.R64` (`.MID`), `SONIDO64.R64` (`.SN64 .SON64`), `KLANG.R64` (`.IN64`), `CHECKLIST.R64` (`.CHK`, on the .d81 only), `CALC.R64` (`.CAL`, programs, on the .d81 only, since CALC 0.05, [CALC.md](CALC.md#cal-files)), `READ.R64` (`.TXT .MD ,S ,U`: the text reader, for SEQ and USR files of any name; on the .d81 only, since 2026-12-12, [READ.md](READ.md)) and `TXED64.R64` (`.CFG .BAT .CMD .BAS`, since READ took the texts; it claimed `.TXT ,S ,U` before; E in Minibench and EDIT in READ still open any text in it). The .d64 has no READ: its `-APPS` is made without it (`build/apps64.prg`), so its texts open in TXED64 by Minibench's built-in rule; `ISHOWSPEED.R64`, `UILAB.R64`, `SYSINFO.R64`, `ALARMCLOCK.R64` (CLOCK.R64 until 0.26) and `KEYCAPS.R64` (.d81; CLOCK and KEYS, now KEYCAPS, apps since 2026-12-12, the user: "clock and keys are apps, they should have .r64") have a title only. `CLI.APP` stays: CLI's commands.

### Minibench's apps table: -APPS

**Its first line** (2026-12-12, the user: "start -APPS with something like PRINT \"RUN64 RESOURCE\":END. it's easy to filter out."): `0 PRINT"RUN64 RESOURCE":END`, as every resource file's (above): written by the build (`tools/lines.py`) and by Minibench's SCAN (`ap_save`, which also writes every line's third byte as a space); readers pass it over (not a REMX line). Tested in VICE: SCAN, then LOAD, LIST, RUN in BASIC. (Until Bench 0.64 the stub sat between the scratch command's `S` and the name in Minibench's code, so SCAN's scratch named no file and an `-APPS` already there was not replaced: `-APPS NOT SAVED`.)

Minibench keeps **a small table of apps in memory**: for each program (up to 32) its drive and file name, its letters (since 0.62: `+... !... #...`, up to 23 characters, [SYS.md](SYS.md#the-letters)), and the document kinds they claim (up to 64 in all: an extension from a `.` line, a CBM type from a `,` line). It is filled:

- **At the start, from `-APPS`**, one file in Minibench's home (`//:-APPS` on the drive it was loaded from; the `-` makes it a system file, as `-BENCH*`). Fast: one short file. Without it, no reading at the start: the built-in rules alone, and the table fills on the go.
- **On the go** (only in a Bench built with its own scan, `MB_SCAN`, off since 0.65: [MINIBENCH.md](MINIBENCH.md#settings)): when Minibench reads a directory with apps (`NAME.R64`) the table does not have (by the file's name), it reads those (their first block, to BASIC's end, `READING n .R64 FILES...` on the status line), adds them and writes `-APPS` again, once for that directory. A disk that refuses (write protected, full) is passed over: `-APPS NOT SAVED` for a moment, the table is kept for the session.
- **All over again** with F7 or the SCAN button: Bench runs `PREFS /SCAN` (PREFERENCES's APPS page, [PREFERENCES.md](PREFERENCES.md#the-apps-page)) from its drive, or `UPDATEDB` where `-APPS` names no `PREFS.R64` (the .d64); either reads every `.R64` there and writes `-APPS`, and Bench, back, reads it as at any start. Slow on a 1541 (a file each), so it is done only when asked. (Bench's own SCAN, `MB_SCAN`: the table emptied, every `.R64` of the folder shown read, `7 APPS, SAVED`.)
- **From the shell: `UPDATEDB`** (a command in BIN, 2026-12-13; the user: "can you make a command line version of scan function from bench, for bin folder. call it updatedb. let it report what it finds as it goes along"): `UPDATEDB` scans the drive it was loaded from, `UPDATEDB /D9` (or `UPDATEDB 9`) another; every `.R64` (PRG) of the current directory, the whole directory (fake folders are only Bench's display, so the apps in TOOLS and DEMOS are found too), each told as it is read, a line an app (wrapped under its first word, 39 columns at most):

  ```
  UPDATEDB 0.06 DRIVE 8
  13 .R64 FILES
  SONIDO64    +PNCEIDAJGK #TB .SN64
              .SON64
  MIDIPLAY    +PNCEIDAGKJ #TEBR .MID
  ...
  GONE: KLANG.R64, NOT ON THE DISK
  13 APPS, 40 KINDS IN 9.2 SECONDS
  -APPS SAVED
  ```

  The end (0.06, 2026-12-14): the count of apps and of the kinds they claim (their `.` and `,` lines), and the time it took (TI, in tenths of a second); a `.R64` app of the old `-APPS` that is no longer on the disk is told (`GONE:`) and left out, as before. **`/Q`**, quiet: only errors, `GONE:` lines and the count (template `DRIVE/N,/D/N,/Q`). 2534 bytes (0.05: 2079).

  then `-APPS` written as SCAN writes it (scratched, then written; the same lines, at $A000), or `13 APPS, NOT SAVED` and the drive's answer on the next line; a drive that is not there, `?NO DRIVE` (asked as INFO asks: a file opened on a missing drive can hang); a `.R64` that is not a program (no `SYS` line) is told `NOT AN APP` and left out, one that cannot be read gets the drive's answer. RUN/STOP stops it before anything is written (`STOPPED, -APPS KEPT`). Its own code (`cmds/updatedb.s`, 1958 bytes, 8 blocks (0.02: 1523, 6); the reading and writing in `cmds/appscan.inc` since 0.02, shared with PREFS's SCAN, the telling through a hook), not Minibench's: built from `mb/apps.inc` (its reader, its table and `ap_save`) it came to 2.5 KB, 11 blocks, more than the .d64 had free; it makes `-APPS` in memory directly, without a table. Like SCAN it reads only `.R64` files: an app known only from a `.APP` (CLI's, `CLI.APP`, which the build puts in the disks' `-APPS`) is not in what it writes.

What a line becomes: `+`, `!` and `#` lines are the letters of the program of the last `^` line (several are joined, a space between; in a `NAME.R64` its line 20, `REMX +PNCEIDAGKJ #TEBR`, which `prog_info` writes); `^*:NAME` the program NAME on the drive the `.APP` was found on, in the root (`//:NAME`, where Minibench runs TXED64 from); `^9:NAME` on drive 9; a name with its own path (`^*://GAMES/:NAME`) kept as it is; another device (`^U:...`) is not run by Minibench, so that program is passed over. The `?`, `=`, `&` lines and the program's own are passed over: the table keeps only what opening a document and running a program need.

**What the letters are for** (Minibench 0.62; the user: "the program should store app's capabilities in -APPS. that way they can all be loaded once", "and look only if there is no -APPS. scan can figure this out"): when there is an `-APPS`, RUN goes by the table's letters alone (`!B` boots the program, `+H` lets it run fast with TURBO AUTO) and reads no program's first block; a program not in the table has no letters. Only with no `-APPS` at all does Minibench look in the program's first block (as 0.61 did). SCAN (F7) is what finds the letters: it reads every `.R64`'s line 20 and writes them to `-APPS` ([MINIBENCH.md](MINIBENCH.md#a-programs-letters-the-table-or-its-first-block)).

**Opening a document** (RETURN): first the name's extension, against the table's `.` kinds and then the built-in `.MID` (MIDIPLAY, any type) and `.SN64`/`.SON64` (SONIDO64, SEQ or USR); then the file's CBM type against the table's `,` kinds (not for a PRG: a program is run); then the built-in rules (SEQ and USR in TXED64, PRG run). So an extension always comes before a type: `GM.IN64` (USR) opens in KLANG, `X.MID` (USR) in MIDIPLAY, though TXED64 claims `,U`. Letters are compared in any PETSCII case (a name from the Ultimate's menu or a PC may have `$6D` or `$CD` for M). The program is run as `//:NAME "FILE",T` from its drive, with `/Dn` when the file is on another ([SHELL.md](SHELL.md), Arguments). A PRG with a claimed extension has the document icon. **A run action** (Bench 0.73; the user: "the first one should really be "run" not "open" on the menu for such programs"): a kind with a switch, `.FOR/R`, says the app runs such a document when given `/R`; RETURN, a double click and the menu's first item, RUN, pass it (`//:FORTRAN.R64 "F",U /R`), the menu's second, OPEN, does not. The languages declare `/R` ([LANGUAGES.md](LANGUAGES.md#as-shells)); any app may. Older readers keep the word as it is.

**`-APPS` is a resource file**, the same format as a `.APP` (line 0 the stub, then REMX lines, linked as BASIC keeps a program, at $A000), so `TYPE`, `LIST`, txed64 and Minibench's one reader take both. As the lines' texts (each line `REMX ` first, as `LIST` shows it): program n (from 0) is lines 100 × (n + 1) on: its `^` line, resolved, then **its letters** (since 0.62: one line, the `+`, `!` and `#` words as the program writes them; no line when it has none), then a line for each document kind it claims:

```
100 ^*://:MIDIPLAY.R64
101 +PNCEIDAGKJ #TEBR
102 .MID
200 ^*://:SONIDO64.R64
201 +PNCEIDAJGK #TB
202 .SN64
203 .SON64
300 ^*://:KLANG.R64
301 +PNCEIDAGKJ #T
302 .IN64
400 ^*://:READ.R64
401 +PNCEIDAGKJH #TBE
402 .TXT
403 .MD
404 ,S
405 ,U
500 ^*://:TXED64.R64
501 +PNCEIDAFKLH #TE
502 .CFG
...
1100 ^*://:CLI
1101 +PNCEIODAXTKLH #TKLCNHR
```

**Override lines** (PREFS's TYPES page, [PREFERENCES.md](PREFERENCES.md#the-types-page)): `=.MID *://:KLANG.R64`, a kind, a space, the app as its `^` line has it (without the `^`), lines 1-99, before the apps' lines; written only for a kind whose default is not its first claimer. Minibench (0.66, `ap_ovr`, 47 bytes) puts that app in its table at once and the kind first, so it wins over the first-claimer rule; the app's own `^` line later finds it there. `=` followed by a letter stays an assign (a `.APP`'s). SCAN and UPDATEDB (0.03) keep each one whose app is still there and claims the kind, and drop the rest; the build writes none (`tools/apps.py`).

A reader that does not know the letters line (Minibench before 0.62) passes over it, so an old Minibench reads a new `-APPS`; a new one reading an old `-APPS` (no letters) finds no letters until SCAN writes them.

`*` there is the drive `-APPS` is on (Minibench writes `*` for its own drive, a number for another), so a disk works in any drive. The disks carry it ready (`tools/apps.py`, from `data/apps/NAME.r64.txt` and CLI's `.APP` at build time; an app's letters from its built program, line 20, so they are written once, in the program's `prog_info`), so a fresh disk needs no reading.

**Later, in the core.** Minibench's table is small on purpose and needs nothing but Minibench (no xdos64, no REU). The core is to keep a fuller one: file types and apps with titles and letters, kept in the REU, so it stays up to date even across a reset (the REU keeps its contents) and neither Minibench nor any program has to read `-APPS` again after one. The core would also collect and manage the **assigns** (the `=` lines of the `.APP` files, and CLI's), kept in the REU across resets, with CLI their main user; Minibench does not need them. For assigns to work in unaware programs (ordinary C64 programs, [MEMORY.md](MEMORY.md#three-kinds-of-programs)), the names those give OPEN, LOAD and SAVE have to be rewritten by hooking the KERNAL's vectors (IOPEN, ILOAD, ISAVE), so assigns have to live in resident code: the core, xdos64 (which hooks none of them yet).

## Finding a resource by its number

A resource's line number is its **identifier**: two bytes, found by following the links and comparing the number, with no name to read or compare (as BASIC's FINDLN finds a line). The high byte can name a **group** and the low byte the member, so a group is found by one byte: all lines from $1000 to $10FF, say, are the pointers, and `$1003` is the fourth. The numbers can be kept in the source as constants, and a resource file keeps them as they are when the editor saves it.

| Lines | A group (example) |
| --- | --- |
| 10-999 | text: commands, assigns, apps |
| $1000-$10FF | mouse pointers |
| $1100-$11FF | icons |
| $2000-$20FF | characters (the low byte the screen code) |

A program wanting pointer 3 looks for line $1003; one wanting all icons walks from the first line at $1100 or above while the high byte is $11.

**Big resources in the REU (proposed 2026-12-11, the user).** A resource file too big to keep in the C64's memory (a help text, a font set, a big `.APP`, a library of sounds or pointers) can be kept by the core in the REU, with the [string store](XDOS.md#the-reu) (its lines are strings: a line number, the text up to 255 bytes) and an index the core builds when it loads the file: per line its number, its first character (the kind: `?` `^` `.` `,` `+` `=` `&` `;` or a letter) and its handle. A program then asks for lines instead of walking them:

- **by number**: line $1003 (exact), the first line at or after a number, or a range low-high (all of group $11: $1100-$11FF; the high byte alone, the low byte alone);
- **by kind**: the lines whose first character is `.` (the documents an app opens), `=` (assigns), `?` (help), or a letter (the program's own: `OCTAVE`);
- **both**: kind and range together (the `&` data lines from $1000 to $10FF);
- the answer one line at a time into the program's page (the first, then the next that matches: a cursor the core keeps), or its handle, or how many match.

The index is small (4-5 bytes a line, in the REU), the search a walk over it by DMA a page at a time, not over the text. Without an REU, the same calls walk the lines in the C64's memory (as now: links and numbers), so a program asks the same way either way; only the size that fits differs.

## Binary data as text: base32

Sprites, characters and sounds are bytes, but a resource is text, so it can be opened in the editor and passed around as text. Bytes are written in **base32**: RFC 4648's alphabet, `A`-`Z` for 0-25 and `2`-`7` for 26-31, without the `=` padding. Letters and digits only, upper case, so it reads the same in either character set, has nothing the editor or the shells treat specially (no spaces, quotes, colons), and a PC decodes it with standard tools.

| Data | Bytes | Base32 |
| --- | --- | --- |
| a sprite | 63 | 101 characters |
| a character | 8 | 13 |
| a sound's row (Sonido64's driver) | 12 | 20 |
| a whole effect of 8 rows | 96 | 154 |

Each fits one line (up to 250 characters), so **one line is one resource**, named by its line number, with a name word for people:

```
200 &POINTER AAAAAH777777...
210 &BEEP    GEZDGNBVGY3TQOJQ...
```

- 5 bytes are 8 characters; the last group is shorter (as many characters as its bits need, the rest of the byte zeros).
- Decoding is about 50 bytes of 6502: a letter less `A`, a digit less `2` plus 26, then 5 bits at a time into the bytes. A build tool encodes (`tools/lines.py` is the place).
- Hex was the other letters-and-digits choice: simpler to decode but twice the bytes; base32 is 1.6 times.

What a user draws by eye (a mouse pointer) can still be written as a picture, below; the data form is for what is made by a program (Sonido64's sounds, a font converted from a PC) or kept small.

## Pictures as text

Pictures are small grids of bits, so they can be written as lines of text, a character a pixel, and edited in the editor as text:

```
100 SPRITE POINTER
110 **......................
120 ***.....................
130 ****....................
140 *****...................
```

- **A sprite**: its name, then 21 lines of 24 pixels (`*` set, `.` clear). A multicolour sprite: 12 pixels a line, a character for each of its four colours (`.`, `1`, `2`, `3`).
- **A character**: 8 lines of 8 pixels, after a line with its code; a font is many of them.
- **An icon**: a few characters with their codes, or the pixels of each, as the glyph tables are ([GLYPHS.md](GLYPHS.md)).

A program turns them into bytes when it loads them (or a build tool does, for the ones built in). The text is larger than the bytes (a sprite: about 600 bytes of text for 63 of data), so resources are for what a user changes; what is built in stays bytes.

## To settle

- The line format of pictures: the header word, the characters for the colours.
- Whether one file may hold resources of several kinds (an app's icon in its `APPS` line, a set of pointers).
- Which groups (high bytes) are which kinds.
- A picture over several lines (a sprite's 21 rows) against one identifier a resource: settled for data, one line in base32 (above); for pictures drawn as text, its first line's number names it.
- Where a program finds its resources: beside it, through an assign (`RES:`), kept by the core.
