# Changelog

The last three releases. **Older ones, 0.84 and before: [CHANGELOG-OLD.md](CHANGELOG-OLD.md).**

By release, newest first; within a release by component (`### The system`, `### Languages` ...), the newest first for each program there. The README shows the last three as headlines, written from here by `make docindex` (`tools/changelog.py`).

## 0.87 (in progress)

### The system

- **Programs load at once from the Ultimate's own drive** (xdos64 0.33; the user: "Fast LOAD first"): `LOAD` from drive 10 on a U64 asks the drive through the command interface instead of the serial bus; measured 0.05 s for 16 KB instead of 1.8. For every program, from folders and disk images too, without an REU. Other drives as before. PREFS 0.17 has a switch (`FAST DISK`, until power-off), SYSINFO 0.16 says `DIRECT` ([docs/FASTDISK.md](FASTDISK.md)).
- **COBOL: programs in several files, `COPY`**: `COPY NAME.` puts in NAME.CBL from the disk, anywhere in a program. Programs can share a record's description, and a long one can be split: a part is never kept in memory, only its translation. Errors name the part, also while the program runs: `?SUBSCRIPT ERROR IN 30 OF OOPS.CBL`. `MAKE` puts the parts into the program. Examples SIGN and GUESTS. The room is 1,050 bytes smaller (C128: 1,060) ([the manual](languages/manuals/COBOL.md#copy)).
- **One piece for short names** (`common/asname.inc`): CLI, PIP, BOOT, txed64 and the search for programs ask xdos64 in the same way ([docs/PLACES.md](PLACES.md#who-knows-the-short-names-today)).

### Bench, CLI and DESK

- **FLY 0.01, a trial beside DESK** (the user, after SGI's buttonfly): groups of icons as boxes above the pages, and at the screen's edge an arrow that slides to the neighbouring group ([docs/DESK.md](DESK.md#fly-a-trial)). On the CLI disk; `make u64-install` puts it beside DESK. It has a desk of its own, `-FLY`.
- **CLI 0.27: `DELETE GAM:OLD`, `RENAME GAM:OLD NEW`, `MAKEDIR GAM:MINE`** (the user): short names in the commands that change files, and in `@S:`, `@R:`, `@MD:`, `@RD:`. The new name of RENAME stays in the same folder. A place alone, `DELETE GAM:`, is refused (`?FILE NAME`): it would have meant everything in it.
- **CLI: `ENDSHELL` is gone** (the user); `ENDCLI` or `X` leaves.

### Languages

- **FORTRAN: compiled parts** (the user: "a bit like make, really"): a file that the main program includes behind its `END` is compiled once, kept as `NAME.OBJ` and linked. `RUN` and `MAKE` compile only what changed; with `MAKE` a program can be twice as large, 33 KB with its variables (C128: 36 KB). Nothing new to type; `MAKE "NAME" /A` compiles all. On the C64 it needs `FORTRAN.LIB`, on its disk. The editor's room is 690 bytes smaller on the C64 (FFT is in two files now); a C128 program has 256 bytes more ([PARTS.md](languages/PARTS.md#compiled-parts-built-fortrans-087)).
- **FORTRAN: `INTEGER F`** and then `F(3)` calls a function, as `REAL F` did; it was `?NOT AN ARRAY`.
- **COBOL: 5.4 KB more for your programs, 6 KB on the C128** (the user: "optional pieces are important, especially if we want to add more"). Forms, `.DBF` files, relative files, groups, `COPY` and big numbers are loaded only when a program uses them: 19,058 bytes free instead of 13,629 (C128: 14,721, not 8,763). On the C64 they are in `COBOL.LIB`, which must be on a disk in the drive at `RUN`; with an REU it is read once. Programs made by `MAKE` have what they use in them ([PARTS.md](languages/PARTS.md)).
- **BREAKOUT works again in FORTRAN**: it no longer fitted; it is in four files now (`INCLUDE`). An `INCLUDE` with no room left says `OUT OF MEMORY`, not `FILE NOT FOUND`. A new test loads every example of six languages on both machines.
- **Going to a name, in six languages** (the user): with the cursor on a name, CTRL + G shows the line that defines it: a routine, a paragraph, a label; again: back. In FORTRAN, COBOL and MASM64 also in the program's other files, which it loads (a changed text is saved first), and `RUN` and `MAKE` use the main file whatever part is in the editor. `NAMES` lists the names and `LIST NAME` shows the place, as in CBASIC ([docs/languages/manuals/EDITOR.md](languages/manuals/EDITOR.md#going-to-a-name)). FORTRAN, COBOL, CBASIC, MASM64, SNOBOL, PROLOG.
- **Line numbers: `AUTO`, `ZEROS`, `NUMBERS`** (the user: "a byte of flags for editor modes"), in the same six: the next number offered after each line; `00100` instead of `100`, COBOL's from the start; files with the numbers in them. A number typed may have up to seven digits with zeros in front.
- **The C128's languages have more room**: HELP's text and the seldom-used parts of the editor wait in the second bank. FORTRAN 256 bytes more, CBASIC 768, SNOBOL 513; COBOL has 103 less. On the C64 the new commands take 8 to 190 bytes of a program's room in CBASIC, PROLOG and SNOBOL, about 500 in FORTRAN, COBOL and MASM64.
- **Faults found while writing the manuals**, all with a test now:
  - **APL**: a result too big is a `DOMAIN ERROR` instead of a wrong number, `1.2.3`, `⍳2.5` and names over 15 letters are errors, `6?5` too; tables of more than 255 rows or wider than 81 columns print right (a wide one wrote over memory); `○` uses pi to all its digits; `⎕SYS` works on the C128.
  - **COBOL**: a `READ` of a line over 87 characters spoilt its beginning; `OCCURS` and `PIC` over 255 are errors; `ZZZ.ZZ` has two decimals; `OPEN` of a .DBF sets the FILE STATUS; `RANDOM` of 0 is 0.
  - **FORTRAN**: `IMPLICIT NONE` works (`?NOT DECLARED`); a function that calls itself is `?NO RECURSION`; `STATUS()` is 0 after `OPEN`.
  - **FORTH**: a `RECURSE` without an end stops with `?RETURN STACK FULL`.
  - **PROLOG**: an error in a `:-` line names its line; a term of more than 31 parts is `?TERM TOO BIG`.
  - **CBASIC**: `LOAD` under `RUN` names its line; `SCORE`, `TOTAL` are a `?SYNTAX ERROR` every time; `ER` and `EL` are refused on the C128.
  - **MASM64**: three letters alone on a line that are no instruction (`RTX`) are an error, a label there needs a colon; `.BYTE "A"+1`.
  - **ALJABR64**: `sqrt(0)` is 0; `=` works as a rule's condition; `taylor` of a function it does not know comes back as it was.
  - **XBASE**: 30 February is refused; `2^0.5` is an error instead of 1; `2^3^2`; `TYPE()` of no name is `U`; `SUM` and `AVERAGE` of no records are 0.
- **Reference manuals** of every language, for reading on a modern computer: all commands, functions and errors with examples, which a test runs (`languages/manualtest.py`). The pages about the languages have a folder of their own with an index, [docs/languages](languages/README.md).
- **FORTRAN: `COMMON` and `PARAMETER`**: variables that several routines share, and names for numbers (`PARAMETER (W = 40, H = W/2)`), which work wherever a number does. A part can have an `INCLUDE` of its own now, so these lines can stand in one small file. On the C128 a program has 1.8 KB less room.
- **FORTRAN: programs in several files** (the user: "split big programs into smaller parts stored in separate files"): `INCLUDE 'NAME'` in the main program compiles NAME.FOR from the disk as if it stood there. Only the part you work on is in the editor, and all together can be far longer than its room: 37,000 characters in the tests, 6,600 fit in the editor. Errors name the part: `?SYNTAX ERROR IN 20 OF SQ.FOR`. Example FAIR, in three files. FORTRAN 0.29 (C128 0.31); the editor's own room is 771 bytes smaller (C128: 528) ([docs/languages/FORTRAN.md](languages/FORTRAN.md#include)).
- **HOME in every language**: the cursor back to where your input began, after the prompt, also after the screen has scrolled; as in CEDIT ([languages/README.md](../languages/README.md#the-editor)). C= + HOME goes to the top left. FORTRAN 0.28 (C128 0.30), COBOL for the C128 0.29, ALJABR64 0.06, the others as below.
- **ALJABR64: a full memory is safe**: after `?OUT OF MEMORY` the next answers could be wrong (`x+expand(?b)`), and in the end it crashed: the allocator went on past the end of its bitmap. In 0.86 too.
- **CBASIC: `TI` is right after nine minutes**: from 32768 on, `TI` gave wrong numbers. In 0.86 too, and in programs its `MAKE` wrote: make them again.
- **CBASIC: NAMES and LIST NAME**: `NAMES` lists the lines that name a place, a `REM` alone in its line, `DIM` and `DEF FN`; `LIST DRAW` lists from `1000 REM DRAW THE SCREEN` on. The first part that is code: it is loaded from under the I/O when you type it ([languages/cbasic/manual.md](../languages/cbasic/manual.md)).
- **More room for your programs** (the user: parts first): the text of HELP moved out of their room into the RAM under the I/O. SNOBOL 701 bytes more, FORTH 646, XBASE 606, MASM64 572, COBOL 457, CBASIC and APL about 350, PROLOG about 260; no REU needed ([docs/languages/LANGUAGES.md](languages/LANGUAGES.md#memory)). COBOL 0.27, APL 0.25, FORTH 0.09, XBASE 0.03, CBASIC 0.04, MASM64, SNOBOL and PROLOG 0.02.

### Commands and tools

- **ISHOWSPEED 0.21: the Ultimate's drive past the serial bus** (key D), the first step to fast loading for every program ([docs/FASTDISK.md](FASTDISK.md)): 15 tests of its own LOAD, SAVE, read and write commands, every byte checked. One button, **TEST**, does all of it and sends the results (the user) ([docs/ISHOWSPEED.md](ISHOWSPEED.md#d-the-ultimates-drive-past-the-bus)). To run on the U64.
- **LOGO: the editing keys work**: DEL, CRSR, CLR and the CTRL keys ended the line or the editor. LOGO can be built with this FORTH again.
- **CEDIT and the languages' editor: C= + RETURN** puts the line in and opens an empty row below it, so a new line can go between two others. C= + CRSR DOWN and C= + F7 end on an empty row below the listing. SHIFT + RETURN still leaves a line without putting it in.
- **CEDIT 0.03: HOME goes back to what you were typing** (the user): the cursor returns to where this input began, after a HOME by mistake or a walk about the screen, also when the screen has scrolled ([docs/CEDIT.md](CEDIT.md)). C= + HOME goes to the top left, where HOME went before.
- **txed64 0.46: short names** in the name asked for and on the command line: `TXED64 DOC:NOTES`, save as `DOC:PLAN`; also a name with a path, `//TEXTS/:PLAN`, over an old file.
- **The README on the disk** describes run64 as it is now; it still spoke of Minibench's first disk.

### The C128

- **Fixed: C128 programs after `GRAPHIC 1`** (the user's idea). BASIC then loads them at $4001, and each ended in the monitor. Their first lines now let BASIC move them back: CLI128 0.11, PREFS128 0.06, VI128 0.05, all languages and what they make ([docs/C128.md](C128.md#the-head)). The commands have their titles in the file too. **LOAD and MAKE again** what CBASIC128 or MASM128's HEX made before.
- **CBASIC128 draws**: `GRAPHIC DRAW BOX CIRCLE PAINT CHAR LOCATE SCALE SSHAPE GSHAPE`, by `RUN` and `MAKE`; the user's idea makes it possible: such a program moves itself behind the bitmap ([docs/languages/CBASIC.md](languages/CBASIC.md#the-bitmap-step-d)). Example KALEIDO.
- **CBASIC128: sprites, sound, windows, `PRINT USING`, disk commands**: BASIC 7's ROM runs them with the compiled program's values; `JOY BUMP RSPPOS DS$` and the like too, and `::`. Example FISH, a small game.
- **CBASIC128 knows BASIC 7's control**: `DO LOOP WHILE UNTIL EXIT`, `ELSE`, `BEGIN BEND`, 26 to 30 times as fast as BASIC 7; `GETKEY SLEEP SCNCLR FAST SLOW`, `RESTORE n`, `SYS` with registers, `HEX$ DEC INSTR XOR`. All BASIC 7 programs load and list; an example: `HEXVIEW.BAS`.
- **CBASIC128** (new, 0.04; the user: "make it work on basic v2 programs first"): Compiled BASIC in C128 mode, 40 or 80 columns, for programs in BASIC V2's language. 9 to 38 times as fast as BASIC 7 in loops, `GOSUB`, `PEEK` and `POKE`, 1.7 times with fractions. The text waits in the second bank while a program runs, no REU needed ([how](../languages/cbasic/README.md#cbasic128)).
- **Found out**: BASIC 7's own commands (graphics, sprites, sound) can be done by its ROM for a compiled program, without touching it; what they need: [CBASIC.md](languages/CBASIC.md#what-basic-7s-own-programs-need).
- **XBASE128** (new, 0.03; the user: "do xbase for c128"): dBase tables in the C128's own mode, 40 or 80 columns. The table has the second bank to itself: 47,872 bytes, two and a half times the C64's ([how](../languages/xbase/README.md#xbase128)).
- **MASM128** (new, 0.02; the user: "and masm as well"): the assembler and its monitor in C128 mode, 40 or 80 columns, with the C128's names (`C128.SYM`, 285 of them). Names are kept in the second bank, so there is 21 KB for the source and room for over a thousand names. RASTER, SPRITE and HEX have C128 versions ([how](../languages/masm/README.md#masm128)).
- **The C128 disk** has both, their examples and manuals, and SNOBOL's examples, which were missing.
- **Designed**: what CEDIT128 would take ([EDITORS.md](languages/EDITORS.md#the-plan-for-087-one-source-built-in)).

### Disks, building and documentation

- **tools/fload_test.py**: fast `LOAD` against a pretend Ultimate, 34 cases. **tools/vicetest.py**: `faketurbo` no longer takes the core's own code under the KERNAL for bytes on the bus.
- **`make u64-install` works again**: it stopped at the C128 disk's new folder CBASIC128. FFT is no longer on the first languages' disk ready made (its source is; `MAKE` builds it): no room.
- **The languages' editor has a file of its own**, `languages/editor.asm`: it was in the middle of FORTRAN's compiler, and the others' builds patched its text. Now what each wants different is marked in it. Nothing changes for users: all 15 programs came out the same to the byte. Step 1 of [EDITORS.md](languages/EDITORS.md#the-plan-for-087-one-source-built-in).

## 0.86 (2026-12-31)

### The system

- **A folder after a short name works everywhere** (xdos64): `BOOT APP:GAMES/BALLS`, and `LOAD "SYS:HELP/PIP.MD"` in the languages, said `FILE NOT FOUND`. The core gives the name as the drives take it ([docs/FILEAPI.md](FILEAPI.md#as-built-086-the-table)).
- **Assigns set at start** (the user; [docs/PLACES.md](PLACES.md#assigns-set-at-start)): xdos64 loads the file `ASSIGNS`; `ASSIGN /S` and PREFS write it. `APP:` is the disk the system started from when run64 is not installed.
- **A shell is found in the installed `APPS/LANGS` too** when a program ends (xdos64): a language in the install folder that ran a program came back to BASIC's READY.
- **The grow spills onto the border** (xdos64's effects, UILAB; the user): the growing box's edge is in the border's coming colour, and the border takes it as the box arrives ([GUI.md](GUI.md#transitions-2026-12-12)).
- **Fixed**: BASIC programs ended in ERROR 16 (out of memory) from a CLI that had put its own nucleus in the REU (started from BASIC, no xdos64); `?NAME TOO LONG` left CLI and imon.
- **The turbo check waits for the new speed** (`common/turbo.inc`): it looked at once, could say NO TURBO on a U64 that has it, and then left the turbo on (NETSPEED's report, 2026-12-29). NETSPEED 0.03 asks for the turbo for about 4 seconds: started from the computer, the U64 gives it late, 2.5 seconds measured; it reports how long.
- **ASSIGN: `ASSIGN TOOL`** without the `:` clears the assign (it said `?BAD ARGUMENT`).
- **RUN/STOP ends a slow read without xdos64 too** in txed64: the check is in the stub it carries.
- **RUN/STOP ends a slow load** (the user: "make stop key abort the load", "perhaps xdos should handle stop"): xdos64's `f_read` looks at the key every 256 bytes and gives `FE_STOP` ([docs/FILEAPI.md](FILEAPI.md#the-shape)). Hold STOP: MIDIPLAY (songs and sound libraries), READ and txed64 0.45 say STOPPED and go on; the key does not quit them too. READ shows the part it has, txed64 and the languages' `LOAD` start empty, so half a text is not saved over the whole one. With xdos64 only.
- **The mouse wheel in more programs**: KLING 0.59 (values, the list), MIDIPLAY 0.37 (the bar: on, back), BALLS 0.12, BOXES 0.19, PLANETS 0.14, RASTER 0.07, PUZZLE 0.13, which also keeps the fewest moves for each picture.
- **ASSIGN 0.03: assigns that name others, and several places for one name** (the user's ideas; [docs/FILEAPI.md](FILEAPI.md#as-built-086-the-table)): `ASSIGN M: R:MUSIC/`; `ASSIGN C: 9 /A` adds a place, and CLI and Bench look for programs in each. About 12 assigns instead of 7, paths up to 56 characters. Assigns kept in the REU from before are to be set again.
- **What memory is in use** (the user's idea; xdos64 0.32, [docs/SYS.md](SYS.md#memory-taken-res_mem)): a byte in the nucleus says which areas resident programs hold. A program whose `#` letters clash with it is asked about before it runs (`MEMORY IN USE! RUN IT? Y/N`; with an REU); INFO shows it. New letter `I`, the RAM under the I/O, in the programs that use it. CEDIT 0.02 and SCREEN 0.08 say when they come and go; imon 0.19 has `X`.

### Bench, CLI and DESK

- **Bench: D starts DESK** (the user), as C starts CLI; quitting it comes back. DESK has C for CLI already.
- **CLI: `CD ..` and `CD -`** (the user): the parent folder, and back to the folder before, on its drive ([docs/CLI.md](CLI.md)). A path is gone down a folder at a time, so a wrong name in its middle leaves you before it.
- **CLI: `CD DEM:`, `DIR DEM:` (and `LIST`), `TYPE MUS:NOTES`** (the user): short names, with a folder or a pattern after them (`DIR MUS:BACH/`, `DIR GAM:B*`), in the commands CLI does itself ([docs/PLACES.md](PLACES.md)). `CD` changes the current drive with it. A `DIR` that finds no such folder shows what the drive says.
- **PREFS: a page ASSIGNS** (the user), key G: the assigns shown, changed, new, taken out, and saved for every start ([docs/PREFERENCES.md](PREFERENCES.md#the-assigns-page)).
- **Fixed**: CLI and CLI128: `RENAME "MY FILE" NEW`, `DELETE "MY FILE"`, `CD` with quotes: a name with spaces was cut at the space, or its quotes sent to the drive.
- **A new parser in CLI, CLI128 and imon** ([docs/CLI.md](CLI.md#how-a-line-is-read)): one routine says what a word is, one reads the drive numbers, a table has the one-letter commands. CLI is 250 bytes smaller, imon 240 (1865). imon gave up the drive's kind after `#9` and `NAME /?`. `EXECUTE` is a defined command (`EXEC` is enough); `make clitest` tests it all.
- **Fixed**: `TYPE` in CLI lost letters (since 0.64): its look for a key read the file. `TYPE "MY FILE"` and `DIR "A*"` take quotes; a batch file's arguments that are too long are told, not cut.
- **CLI, CLI128 and imon: `INFO/F`**, an option without a space before it (the user). A command's name has no `/`; a file that has one runs in quotes.
- **CLI: `RUN NAME ARGS`** (the user), short `^NAME`: a program by its name or path, never a command. Games, demos and languages by their short names: `GAM:BALLS`. `NAME /?` finds the help page of a name with a drive or folder too.
- **Bench knows 38 programs** (32 before): all the languages and the apps together.
- **Any program can be a disk's shell** (the user: "probably we should just store a shell name somewhere"): its name in the boot sector ([docs/PREFERENCES.md](PREFERENCES.md#the-disks-own-shell)), read by RUN64 and KICK64; PREFS shows DISK'S.
- **Fixed**: Bench's bottom line wrote `FILESXDOS` for a long count of files: `FILES` is left out when no space is left after it.
- **Bench reads a new disk's directory once**: with an REU and a disk other than the one it was left on (a new build), it read it twice at the start (the feedback); in a folder, too, and it stays there.
- **Bench finds programs in `C:`, `ACC:` and `APP:` too** (0.86, Bench 0.84), as CLI does: CLI, the editor, READ and every app may be in those folders, or where the assigns say; GETINFO, READ, PREFS and UPDATEDB the same ([docs/INSTALL.md](INSTALL.md#programs-in-folders)).
- **The file chooser shows sizes**, in blocks, right of the type (the user: "file chooser could really show file sizes"), in every program that has it.
- **CLI: `NAME ?` ends with `MORE WITH /?`** (the user): the template as before, and where the help page is.
- **MORE in CLI and CLI128**: a text a screen at a time, back and forth, with the keys of unix's less, `/` to look for a text (`PIP NAME /M`, [PIP.md](PIP.md#more)). **HELP** shows its pages this way too, in the terminal; `READ` opens them in a window.
- **Several commands on a line** (CLI 0.26; the user, of the first run64): `INFO ; DIR ; #9`, each when the one before is done, an error stops ([CLI.md](CLI.md#several-commands-on-a-line)).
- **CLI finds programs in `C:`, `ACC:` and `APP:`** (0.86, CLI 0.26; the user: "cli and bench can use assigns to find bin and tools, no?"; "use C: instead of BIN: for better conformity with amiga convetions"): a name not in the current folder is looked for there, then in home ([docs/INSTALL.md](INSTALL.md#programs-in-folders)); they are assigns, or without one the folders `C`, `ACCS` and `APPS` in home, so it works without an REU. `X:NAME` runs a program through any assign. PIP, DUP, CLIP, INFO and CHOOSE now work on CLI's current drive, wherever they were found.
- **ALIAS** (new, 0.01; the user): CLI's defined commands from the shell: shown, set (`ALIAS LS $%`), taken out, merged from another file, a whole set loaded or saved. It changes `CLI.APP` safely and works at once ([COMMANDS.md](COMMANDS.md#alias)).
- **From the feedback**: DESK: C starts CLI, a click on the screen's left or right edge turns the page, the pointer is bright red. ALARM CLOCK: DEL zeroes the stopwatch. RASTER left the plain .d64, for room (it is on the CLI disk).
- **DESK and CARDS as the shell at start** (the user: "add desk as a shell choice in prefs", "maybe cards as well"): PREFS and PREFS128, SHELL AT START; RUN64 and KICK64 start them, INFO names them.
- **DESK 0.01, a desktop of icons** (0.86, new; the user: "a shell with "icons" to run programs, like amiga workbench"): icons of PETSCII characters in colours, moved about with the mouse or the keys, on several pages with names (the user: "make it have several pages"); RETURN or two clicks starts, C= + A adds a program, dropping on a tab moves an icon to that page. Pages slide, a program grows from its icon (the user: "desk should have transitions"). On the main disk ([docs/DESK.md](DESK.md)).
- **Our programs have icons** (the user: "add some icons to the programs we have already"), in their resource lines, so 17 programs are a version up for that alone; UPDATEDB collects them into `-ICONS`.

### Installing and starting

- **`APPS` has folders: `LANGS`, `DEMOS`, `GAMES`** (the user); LANGUAGES is beside them. An older test install is put in order by `make u64-install`, your DESK and Bench table corrected ([INSTALL.md](INSTALL.md#the-folders)).
- **Fixed: `LNG:` missing after an install** (the user): assigns stay in the REU through a reset, and with some there the file `ASSIGNS` was not read. Now the names it has and the REU does not are added at each start, also when the installed run64 is started after a floppy's; those there stay as they are.
- **`LNG:`, `GAM:`, `DEM:` and `PIC:` are set by the install** (the user): run64's languages, games and demos, then your own folders beside run64's, or what `make config` says.
- **`make u64-install` installs everything** (the user): the languages with their examples and manuals, the MIDI songs, the lessons, C128 mode's programs; all but the diagnostics. Bench opens each example with its language, LANGUAGES and CARDS find theirs. The next time only what changed is sent ([INSTALL.md](INSTALL.md#installed-by-make)).
- **ALARM CLOCK and CALC are in `APPS`** (the user), the feedback line's FBLINE (test builds) in `ACCS`: programs look for it there, then beside themselves.
- **Few files loose in the install folder** (the user): what programs load by name is in `SYSTEM`, with the settings; README, DESK, CARDS and a song stay to look at, beside the folders and the disk images. `make u64-install` moves your settings along ([INSTALL.md](INSTALL.md#the-folders)).
- **One `.cfg` for the Ultimate**, `run64.cfg` (the user), instead of one a disk: REU, 8 SIDs (24 voices), mouse, command interface; the menu applies it when RUN64 is run in its folder. RUN64 starts from there too now ([DEVICES.md](DEVICES.md#the-u64s-cfg)).
- **One folder** (the user): INSTALLER puts run64 into `RUN64`, beside the disk images, instead of `SYS64` ([INSTALL.md](INSTALL.md#beside-the-images)).
- **INSTALLER finds the image of the disk it was started from** (the user) on its second page, and says so: `FAST:` and its path; the source list offers it too, and RETURN on the Ultimate's own drive there opens its folder.
- **The install folder tidied** (the user): the programs (demos too), desk accessories, texts, help, songs, sounds and C128 programs in folders of their own, `APPS`, `ACCS`, `DOCS`, `HELP`, `MUSIC`, `SOUNDS`, `LIBS`, `C128`, beside `C`. **Three letters stand for each** without an `ASSIGN`: `APP:`, `ACC:`, `DOC:`, `MAN:`, `MUS:`, `SND:`, `LIB:` ([PLACES.md](PLACES.md)).
- **`make u64-install`** (the user): the finished install written to the Ultimate's storage over the network, without INSTALLER ([INSTALL.md](INSTALL.md#installed-by-make)).
- **INSTALLER updates** ([INSTALL.md](INSTALL.md#updating)): it shows the release on the disk and the one in the folder (`RUN64 0.85, OLDER`), asks `UPDATE 0.85 TO 0.86: 40 FILES?` and copies only the files that changed or are gone; going back to an older one and copying the same again are asked too.
- **INSTALLER 0.03 puts the programs in folders**: the commands in `C`, the tools and the demos in folders of their own (`ACCS` and `APPS` since, above); CLI, Bench, DESK, READ and GETINFO find them there. An older install is tidied up ([docs/INSTALL.md](INSTALL.md#programs-in-folders)).
- **Fixed**: BOOT64, UBENCH and CLI in the root, started from the Ultimate's menu, said `NO RUN64 IN //RUN64/`, `30,SYNTAX ERROR`: the C64 then takes drive 8 for the file's. They now look on drives 11 to 8 when the folder is not on that one, in whatever folder those are ([docs/INSTALL.md](INSTALL.md)).
- **KICK64 and KICK128: a calm countdown** (the user: "flashes a lot when counting down"): whole seconds, drawn only when the number changes; it was cleared and written again all the time.
- **KICK64 starts run64 by itself when it finds it** (the user), installed or on a disk, on any drive; **8, 9 and 0 start the floppy in that drive** ([CARTRIDGE.md](CARTRIDGE.md#the-menu)). KICK128's C64 mode too.
- **KICK64 0.08: a menu, one key each** ([docs/CARTRIDGE.md](CARTRIDGE.md#the-menu)): what every drive can start, run64, C64 OS, GEOS, a disk's own program, and your own lines from `KICK.MNU`; keys 1 to 7. Each drive shows its type and its disk's label or `NO DISK`. Fixed: a folder was offered as a program, and LOAD said `?FILE NOT FOUND`. An empty 1541 is asked once, without the head's bumping. Drive 11 is F7 now; the REU's blocks on E.

### Sound programs

- **HARMONIC is now HARMONIX** (the user), the same program; its songs stay `.HAR64`. An update deletes the old `HARMONIC.R64`; PREFS SCAN lists the new one.
- **ORGEL 0.03 and HARMONIX 0.02: the pattern's meter**: 4/4, 3/4, 2/4, 5/4, 6/8, 7/8, 9/8, 12/8, with bar lines and beats in the grid; C= on LENGTH goes a bar. Files as before.
- **ORGEL 0.03, HARMONIX 0.02: songs of 64 patterns** (16 before; the user: "allow for longer song"). A new file format; **files saved before do not open** (the user: "never mind old format"). The examples redone with longer songs, and WALTZ and REGGAE new for both.
- **HARMONIX 0.02, ORGEL 0.03: the sound list by mouse** (the user: "clicking on the selected sound in bars page should go to sound selection"): and the list has a close box, back to the page it was opened from.
- **ORGEL, HARMONIX: volumes for SYNTH, ARP and DRUMS** (the user: "volume sliders where one can adjust volumes for synth, arp and drums"): a row above the tabs, by the mouse, `+` `-` or the wheel; a click on a name mutes. ARP is the sequencer's too. Kept in each setup ([docs/ORGEL.md](ORGEL.md)).
- **ORGEL, HARMONIX: a red box when the synth is full** (the user's wish), after the voices' lights.
- **ORGEL, HARMONIX: BALKAN, ARABIC, GIGUE and BREAKBEAT**, an example each for both (the user's wish), with the rhythms of those names. CHASE.MID moved to the MIDI disk to make room.
- **DRUM 0.02: chance** (the user: "add some randomization features to it"; [docs/DRUM.md](DRUM.md#chance)): B a new beat to suit the drums and the meter, A alters a few steps (SHIFT: the chosen row only), SHIFT + N and V eight new or varied drums, L LUCK: small changes by itself while it plays.
- **DRUM 0.01, a drum machine** ([docs/DRUM.md](DRUM.md)): eight pads whose drums you make from 16 ideas and their variations, on as many voices as the SIDs give; 48 ready patterns in ten meters, from rock to maqsum, six kits, swing, recording, a song of 16 patterns. After the LinnDrum in its layout. Four example songs.
- **PRELUDE15MIX: the sounds follow the note lengths** (the user: "try changing the instruments when the note length changes ... switch the instruments back and forth a bit"): runs of 16ths on the grand piano and the harpsichord, the longer notes on an electric piano and the electric grand, the two of each pair taking turns.
- **MIDIPLAY: tracks without music do not count** (the user's CHRONO6.MID: 18 tracks, 9 of them only text, refused as `OVER 16 TRACKS`): 16 with something in them. PLAY after a file did not load tries it again and says why, not `NO FILE`.
- **MIDIPLAY: the list of sounds has a close box** (the user: "option to close instrument list ... perhaps a close box?"), at the left of its head; a click on the track already chosen closes it too.
- **PRELUDE15MIX: closer sounds, pianos** (the user: "use more similar instuments, so that changes are more subtle"; "try with pianos and piano like sounds"): six pianos and a clavinet, 7 sounds in 44 changes.
- **Notes start on time after a slow release**: the SID could hold a fast attack back by 33 ms; the release is now written after the gate (`instr.inc`: ORGEL, HARMONIX, KLANG, MIDIPLAY).

### Lessons

- **Fixed**: CARDS' lessons page (F5) left out the last lesson, SKETCHPAD, and kept 40 scores for 41 lessons.
- **CARDS 0.03: notes on a staff, practice in the lessons** ([docs/CARDS.md](CARDS.md)), and a new first lesson, NOTES.

### Languages

- **Fixed**: `.ASM` files did not open from Bench on the second languages' disk (its table named `MASM.R64`; the program is `MASM64.R64`).
- **LANGUAGES** (new, 0.01): the ten languages in a list; RETURN starts one from the images in run64's folder, or from a disk in a drive, and says what is missing. INSTALLER's last page points to it.
- **Made programs are apps** (the user): the ready programs on the language disks are `.R64`, with the letters of what they need and an icon, so Bench lists them; a line in the head names the language.
- **Fixed**: in the C128 languages the clock and RUN/STOP could stand still from the start; in SNOBOL a file left open at the prompt was written over by lines typed into the program.
- **The languages' disk is two** (the user): LANG1 has FORTRAN, COBOL, XBASE and CBASIC, LANG2 has APL, ALJABR64 and FORTH, each with Bench, its manuals, examples, benchmarks and C128 builds, and room to grow. FORTRAN's FFT, LIFE and the other made programs are back. `run64-languages.d81` on the Ultimate is the old one: delete it.
- **C= with F1, F3, F5, F7**: the top, a page up, a page down, the end, in CEDIT and the languages' editors.
- **The languages show how far they are**: `LOADING...` in FORTRAN, COBOL, APL, FORTH and CBASIC, and FORTRAN's `COMPILING...`, with CBASIC's block that fills in 8 steps and the lines so far; then `57 LINES`, and for compiling the time.
- **Fixed**: the languages waited for ever for a drive that is not there; now `NO DRIVE 11`.
- **The languages ask before a program is lost** (the user: "if stop+restore is pressed and programs was changed and not saved ask to save first"): RUN/STOP + RESTORE at the prompt asks `NOT SAVED. SAVE IT FIRST? Y/N`: Y saves it (a name asked for when it has none), N leaves, RUN/STOP stays. `EXIT` does not ask. FORTRAN 0.26, COBOL 0.25, APL 0.24, FORTH 0.08, CBASIC, and ALJABR64 0.05's worksheet; the C128 builds too. XBASE writes its tables by itself.
- **The benchmarks again**, with SNOBOL, MASM64 and CLAY64 ([the figures and graphs](languages/LANGUAGES.md#benchmarks)); `tools/langbench.py` runs them all in VICE, the C128's too (SNOBOL128: 1.7 to 8 times as fast as BASIC 7). CLAY64 is as fast as assembler by hand in all but LOOP; SNOBOL 1.5 to 6 times as fast as BASIC.
- **The six benchmarks for MASM64** (`languages/benchmarks/*.asm`, on LANG2): what the machine itself can do. LOOP 13 jiffies, SIEVE 2, MULT 20, FILL 2, ORDER 3, TEXT 2.
- **TEXT, a sixth benchmark**: words taken out of a text, counted and compared, in FORTRAN, COBOL, APL, FORTH, SNOBOL and BASIC; [the figures](languages/LANGUAGES.md#benchmarks).
- **ORDER, a benchmark APL does well** (the user): 100 numbers put in order in each language; APL's `X[⍋X]` is 6 times as fast as BASIC. It found a bug, fixed in APL 0.24: what `X[...]` gives, compared with or added to another vector, was a LENGTH ERROR.
- **The languages' speed measured again**, with a graph ([docs/languages/LANGUAGES.md](languages/LANGUAGES.md)).
- **Speed graphs** of the languages in docs/languages/LANGUAGES.md and docs/languages/CBASIC.md; **ASM64**, an assembler, designed (docs/languages/ASSEMBLER.md).
- **CBASIC's `NAMES` runs again**, found by the screenshots: its text was garbled on the disk (capitals in the source; make refuses them now). SNOBOL's examples: comments in capitals, not graphics characters.
- **CBASIC: `RUN "NAME"` and `::`**: `RUN "NAME"` runs any program from the disk and comes back to your text, its name and its unsaved mark; without an REU up to 8 KB of text is kept, a longer one is loaded again or asked about. What follows `::` on a line is left to the BASIC interpreter, with the same simple variables. The editor is larger: 21 KB for source and program, 23 before.
- **CBASIC: `CBASIC NAME NEW /M`** in CLI makes the program and comes back; `LOAD "NEXT",8` in a made program goes on with the next one ([docs/languages/CBASIC.md](languages/CBASIC.md)).
- **CBASIC: larger programs** (the user: "cbasic: do larger programs"): up to about 18 KB of text, three times as much. With an REU `RUN` keeps the text there and gives the program 32 KB; `MAKE` writes straight to the disk and needs no REU. Compiling is about 4 times as fast; a program that does not fit is compiled once more in a shorter form.
- **CBASIC: `REM ** KF $3000-$3FFF`** keeps memory free for sprites, letters and pictures; **`REM ** DL`** lets empty loops wait as long as in BASIC (both the user's ideas).
- **CBASIC shows how far it is**: `COMPILING...` with a block that fills in 8 steps and the lines done, then the time it took (the user's idea), in place of dots.
- **CBASIC 0.03: `MAKE`, files, BASIC's own programs** (step 3): `MAKE "NAME"` writes a program that runs without CBASIC. `OPEN`, `CLOSE`, `PRINT#`, `INPUT#`, `GET#`, `CMD`, `WAIT`, `USR` and `LOAD "NAME",8,1` work in programs, with BASIC's results. `LOAD` in the editor reads tokenized BASIC programs, too. New example PHONE. Its examples, all but CLOCK, run in the C64's BASIC as well, to compare: BALLS, MANDEL and PRIMES say how long they took (CBASIC 14, 10 and 6 times as fast).
- **CBASIC 0.02: strings and the rest of BASIC but files**: strings and their functions, `INPUT`, `GET`, `DATA`, `ON`, `DEF FN`, arrays of more dimensions, `TI$`, `SYS`, `CLR`; the screens the same as BASIC's in every test. Ours: `PRINT @X,Y;"HI"` (the user: "you can use print @") and `PLOT X,Y,CH,C`. Three more examples: WORDS, NAMES, CLOCK ([manual](../languages/cbasic/manual.md)). To make room on the languages disk FORTRAN's made CIRCLE, FUNCS, TABLES and TEMPS are off it; their sources stay.
- **CBASIC, Compiled BASIC** (0.01, on the languages disk; the user: "make it like other languages, with editor, etc..."): BASIC V2 in FORTRAN's editor; `RUN` says `COMPILING...` and runs the program as machine code, 7 to 29 times as fast. `.BAS` text files, hex numbers (`POKE $D020,0`), `RENUM` that changes `GOTO` too, five examples. Numbers only so far: strings, `INPUT` and `MAKE` come next ([manual](../languages/cbasic/manual.md), [docs/languages/CBASIC.md](languages/CBASIC.md)). In BENCHMARKS `NAME.BAS` is now text for CBASIC, `NAME` the program for BASIC.
- **CBASIC's speed tried** (the user: "to see if it is fast enough"): the code it would write runs loops, `GOSUB`, arrays and `POKE` 7 to 29 times as fast as BASIC, fractions and large numbers 1.5 times, with the same results ([docs/languages/CBASIC.md](languages/CBASIC.md#tried-the-speed)). No compiler yet.
- **CBASIC designed**, a compiler for BASIC programs ([docs/languages/CBASIC.md](languages/CBASIC.md); the user: "basic compiler would be nice"): for after 0.86, nothing built.
- **FORTRAN 0.27 has `FORMAT`** (C128 0.29, integers and texts): `PRINT 100, I, X`, `WRITE (*, '(I5,F8.3)')`, with `I F E A X H / $`, texts, repeats and groups.
- **FORTRAN has `COMPLEX` numbers** (the user: "do fortran complex"; C64): `Z = (1.5,-2)`, arithmetic, `Z**N`, `CMPLX AIMAG CONJG CABS CSQRT CEXP CLOG CSIN CCOS`, in lists, functions, `DATA` and `READ`. New example MANDEL; ROOTS now gives the complex roots, too. Room for 300 bytes more source; HELP fits the screen again. COUNTDOWN's and DICE's made programs left the languages' disk (`MAKE` makes them).
- **FORTRAN has `REAL` numbers and math functions** (the user: "so that it is not so feeble anymore"; C64): BASIC's 9 digits, in variables, lists, functions, `DATA` and `READ`, with `SQRT EXP LOG LOG10 SIN COS TAN ATAN ATAN2` and more; in plain arithmetic almost 3 times as fast as BASIC. `IMPLICIT REAL (A-H,O-Z)` for programs from books. New examples CURVE and ROOTS. ([docs/languages/FORTRAN.md](languages/FORTRAN.md))
- **COBOL: big numbers, relative files, groups** (the user; 0.26, C128 0.28; [README](../languages/cobol/README.md)): a PICTURE up to 36 digits (packed decimal; numbers of 9 digits and less stay fast). Records found by number: `ORGANIZATION RELATIVE`, `REWRITE`, `DELETE`, `START`, `INVALID KEY`, `FILE STATUS`. Groups of items, a group with `OCCURS`, `REDEFINES`. Examples FACTOR, STOCK, CALENDAR. There is less room for a program: 15,128 bytes (was about 18,000), on the C128 10,267.
- **COBOL 0.26 (C128 0.28): `GO TO A B C DEPENDING ON N`**. Loops up to 1.7 times as fast since 0.25; numbers of more than 9 digits designed.
- **XBASE, dates and days**: `DUE + 14`, `DATE() - DUE`.
- **XBASE, four more examples**: SETLIST (a band's songs, the set's time), WORDS (learning words, the least known first), BUDGET (by kind in bars, by month), LOANS (who has what, how many days late), each with its table.
- **XBASE: `BROWSE` and forms** (the user): the table on the whole screen, a record a row, changed in place; `@ row,col SAY ... GET ...` with `PICTURE` and `RANGE`, filled in with `READ`. A value that does not fit says why. Example ADDRESS. There is less room for a table: 18,872 bytes (was 22,935).
- **APL stays when the file named on the line is not there** (`APL NOSUCH`): it ended in BASIC with `?SYNTAX ERROR IN 10`.
- **APL is faster** (the user): whole numbers have quick ways of their own through `|`, `×`, `⌊A÷B` and the comparisons, and `⍳N` and `∊` make a byte a number. SIEVE 3553 to 178 jiffies, MULT 1012 to 153 (both now faster than BASIC), FILL a third less. Fixed: comparing very large numbers of opposite signs gave the wrong answer.
- **APL128 keeps functions' texts in bank 1** (the user: "more memory on c128"): 48 KB for them and the values together; there were about 250 bytes, so LIFE and LIFESND did not run. They do again.
- **APL 0.24: loops by recursion up to 1.5 times as fast**: a function that calls itself last keeps its tokens.
- ALJABR64 and CLI had the same letter in KEEP, so ALJABR64 could take CLI's mark for its own (started from BASIC after CLI). It is `J` now ([SHELL.md](SHELL.md)).
- **ALJABR64: RUN/STOP + RESTORE on the worksheet goes back to Bench** (the user: "stop+restore in worksheet DOESN'T go back to bench"), as in every program; at the `>` prompt it is the worksheet, all kept.
- **LOGO is more like Commodore's** (the user): `TO` opens a full screen editor, RUN/STOP leaves it and keeps the changes, CTRL-G does not. F1 text, F3 both, F5 picture; a turtle that turns; `IF THEN ELSE`, `TEST`, `DRAW`, `PC`, `BG`, keys and joystick; CRSR up brings the last line back ([its words](../languages/forth/README.md#logo)).
- **LANDER** (the user): fly off the screen, over the scores or at a side, and the ship is lost in space, with a sound of its own. The side jets hiss.
- **FORTH**: `MAKE` has more room for big programs (its table goes over the variables). The tests take seconds: `languages/fastsim.py`, the simulator's processor in C.
- **LOGO** (FORTH's folder, C64): a turtle language written in our FORTH, a program with its own prompt: `REPEAT 4 [FD 50 RT 90]`. `LOAD "DEMOS`, then `DEMO`: a flower, a tree, a snowflake and more.
- **FORTH**: a program made with `MAKE` now keeps all of the file code (LANDER's best score was not saved). `mkdemo.py` makes the ready programs, LANDER and LOGO.
- **LANDER, a game in FORTH** (the user: "something less text based"; C64; [docs/languages/FORTH.md](languages/FORTH.md)): bring the ship down softly on a pad before the fuel is gone. A sprite, random mountains, engine noise and a landing tune; nine levels with a solar wind; a joystick in port 2 or the keys; the best score kept. Ready to run on LANG2, or `INCLUDE LANDER`. FORTH: `VLIST` is `WORDS`, too.
- **SNOBOL128** (new, 0.01): SNOBOL for the C128's own mode, 40 or 80 columns; the source waits in bank 1 while a program runs, so each has 13,540 bytes. WORDS takes its text from the command line: `SNOBOL WORDS STORY.TXT`.
- **SNOBOL, step 4, the C64's half**: `EVAL` and `CODE` (a text run as a program), records with `DATA`, a regex's groups into an array (`REGEX(P,.G)`), `&ARG` from CLI and `RUN"NAME" ARGS`; examples TREE and DESK. `DUPL` of a number fixed. 15,892 bytes free.
- **SNOBOL, step 2** (still 0.01): the whole set of patterns (`ARB ARBNO BAL FENCE FAIL ABORT SUCCEED`; `$` and `@` give a value at once; `*X` is looked up during the match, so a pattern can use itself), places in arrays and tables after `.` and `$`, functions of your own with `DEFINE`, `RETURN` and `FRETURN`, as deep as memory allows, `TIME()`. Examples: CALC, HANOI; the benchmark TEXT.
- **SNOBOL, step 3**: `REGEX('...')` as a pattern (`common/regex.inc`, translated at each build); the directory as a file (`INPUT(.D, '$')`); examples CIPHER, DIRLIST, MAIL, CHAT, CAVE; 17,006 bytes free.
- **SNOBOL 0.01**, a new language on LANG2 (step 1 of [docs/languages/SNOBOL.md](languages/SNOBOL.md)): text and patterns, a subset of SNOBOL4, with the other languages' editor. Statements are compiled at `RUN` or done at once at the prompt; texts to 8192 characters, whole numbers of 24 bits, tables and arrays; the patterns `LEN ANY NOTANY SPAN BREAK POS RPOS TAB RTAB REM`, joined, one or the other, `.` to keep a part; text files read, written, added to. Examples: HELLO, WORDS, ROT13, PALIN, DATES, NUMBERED.
- **PROLOG** (new, 0.01, on LANG2; [PROLOG.md](languages/PROLOG.md) step 1): facts, rules and questions, `;` for the next answer; lists, the cut, whole numbers, errors with their line. Examples FAMILY and MAP. The first program written in CLAY64.
- **PROLOG designed** ([docs/languages/PROLOG.md](languages/PROLOG.md)): facts, rules, questions. CARDS for more than lessons: an idea ([docs/CARDS.md](CARDS.md#more-than-music-lessons)).
- **MASM64 0.01, new: an assembler** (the user; [docs/languages/ASSEMBLER.md](languages/ASSEMBLER.md)) for small programs and learning, on LANG2. The languages' editor; RUN assembles and starts the program; errors come all at once, each with its line. A monitor in the same place: M memory, D disassemble, A assemble, R registers, Z one step; BRK and RUN/STOP show where a program stopped. Examples HELLO, COLOURS, RASTER, TUNE, SPRITE. **`MAKE`** writes a program to the disk; `@LOOP` names, `.INCLUDE`, `SYM`; `CHROUT`, `BORDER` and 233 more names are there from **C64.SYM**, a table any program can read (the user: "distribute names table separately"; [docs/languages/NAMES.md](languages/NAMES.md)). HEX, a command for CLI, is made with it.
- The CLAY64 programs (ASSIGN's trial, the benchmarks, PROLOG) are commented throughout, the same code; how to comment is a rule now ([CLAY64.md](languages/CLAY64.md#the-language)).
- **CLAY64 designed** ([docs/languages/CLAY64.md](languages/CLAY64.md)): a language to write our own programs in, and its trial ([what came out](languages/CLAY64.md#the-trial)): plain code 1.05 and 1.15 times the size by hand; the dense byte code 0.80, less gain than hoped. Since then: 16-bit sums, jump tables, programs in several files.
- **MULANG, step 1** ([docs/languages/MULANG.md](languages/MULANG.md)): a language for music, after Tunecraft by zocky; `tools/mulang.py` makes `.MID` files of it. Five tunes on the MIDI disk, folder MULANG.

### Commands and tools

- **ASSIGN: a drive is written `8:`** (the user): `ASSIGN Q: 8:`, `ASSIGN M: 10://MUSIC/`, and so in its list, PREFS and SYSINFO. `ASSIGN Q: 8` is refused, `?A DRIVE IS 8: TO 30:, OR *:`. Saved assigns stay as they are.
- **PIP (`COPY`, `MORE`) takes short names and paths** (the user): `COPY MUS:TOUR.MID 8:`, `PIP $ DEM:`, `COPY //SONGS/:A GAM:`. `COPY A A /F`, a file onto itself, is refused (`?SAME FILE`): it was deleted.
- **Fixed in ISHOWSPEED** (the user): the cursor after the computer's address was an `A` that could not be erased, and keys typed quickly were lost. It says that `make netspeed` must be running; with no connection it tells the Ultimate's own words and leaves the other network tests out.
- **ISHOWSPEED 0.20: an installed folder against a disk image** (key I), **the Ultimate's own files** (U) and **its network** (N) (the user: "put the other speed tests we had in there too"): ULTSPEED's and NETSPEED's tests are in it ([ISHOWSPEED.md](ISHOWSPEED.md#the-tests)); NETSPEED is off the diagnostics disk.
- **SYSINFO 0.15: a RUN64 tab** (the user): installed or from a disk, the drive and folder, the release, the assigns, CLI's commands ([SYSINFO.md](SYSINFO.md)).
- **Fixed**: PREFS started without a shell showed garbage in the settings it had no values for.
- **MOUNT** (new, 0.01; the user: "we need a cli mount command"): a disk image in the Ultimate's drive A or B, by name, path or assign; alone, what the two drives are. On an sd2iec the image is opened in its drive. **Bench**: MOUNT A and MOUNT B in the file menu of an image on the Ultimate's drive.
- **`BOOT /F`: run64 started fresh** (the user): what it keeps in the REU is dropped and all of it loaded again. Suspended programs and other programs' part of the REU stay.
- **Fixed**: after `BOOT` the next start took it for a crash (in the development build it asked for a core dump).
- **BOOT 0.03 takes assigns**, `BOOT M:GAME`; **KEYREPEAT.PATCH** for PATCH64: every key repeats, the cursor faster.
- **DISKUTIL 0.05: BOOTBLOCK** ([docs/DISKUTIL.md](DISKUTIL.md#bootblock); the user: "take autobooter stuff from old run64 project. you can then teach diskutil to write such bootblocks to disks"): a disk that starts by itself on a C128, or on a C64 with KICK64: its first program, or the one chosen in DIR; C64 or C128 mode, 80 columns, colours; removed again. The old loader's C64 mode without a `SYS` ended in the C128's monitor: right in the blocks written here. VALIDATE and UNDO keep both of the block's sectors marked (VALIDATE kept one); FIRST AID no longer counts the second as lost. KICK64 0.08 starts the program such a block names. 
- **Fixed**: `PATCH64 /L` lists the patches of home's folder on a CMD drive too.
- **PATCH64 0.03 lists the patches there are**, each with its description: `PATCH64 /L`, or `PATCH64` alone; `/G NAME "TEXT"` gives a patch yours ([PATCH64.md](PATCH64.md)).
- **STATUS.PATCH**: `@` in BASIC shows the drive's status.
- **ALARM CLOCK 0.34: four more faces** (the user: "make few more creative clock faces"): WORDS (IT IS TWENTY FIVE PAST TEN), LAMPS (Berlin's clock), SKY (the sun, the moon and the stars over a house) and SAND (an hourglass, for the stopwatch and the timer too). `A` the next, `1`-`6` one of them.
- **Fixed**: UPDATEDB called the languages in `APPS/LANGS` gone; the installed table named MASM64 wrongly, so an `.ASM` did not open from Bench. CHECKLIST looks in the folders of `APPS` too.
- **CHECKLIST 0.34 finds its programs on other drives** ([docs/CHECKLIST.md](CHECKLIST.md#where-the-programs-are)): its own, where run64 is installed, then 8 to 11; or where the list's `RUN FROM:` says.
- **Fixed**: CHECKLIST and DEEPNOTE did not say that they use $C000 (for the feedback line), so SCREEN did not step aside.
- ULTSPEED (DEV builds) moved to the CLI disk, for room.
- **NETSPEED's first figures from the user's U64** ([docs/WWW64.md](WWW64.md#netspeed)): 41 KB a second read at 1 MHz, 309 at the turbo, 4 ms there and back.
- **NETSPEED 0.01**, a network speed test for the Ultimate (the user; [docs/WWW64.md](WWW64.md#netspeed)): connect, a byte there and back, 1 KB asked for, 16 KB read and sent, at 1 MHz and at the turbo. `make netspeed` on the computer, NETSPEED in TOOLS on the CLI disk (`make u64`). **WWW64**, a web browser through a proxy: designed.

### Demos

- **BALLS: `GAME OVER`** (the user) when the balloon being inflated pops, in turn with `CLICK TO BLOW`, until the next one is begun; full screen too.
- **Fixed**: BALLS' CLEAR left the balls on the screen until the next one (`common/spritemux.inc`: no sprites at all did not turn the last ones off).
- **BALLS: gravity both ways** (the user): GRAV from +36 to -36 in quarters of the old steps, below 0 the balls fall up and rest on the ceiling. A click on a ball pops it. A balloon let go sinks (an eighth of the gravity, before a 32nd) and is a ball again once it lands; a ball asleep on another falls when that one goes.
- **BALLS 0.12: balloons** (the user's idea): a click held inflates one, hissing; let go, it floats off with the pointer's speed, wandering, and scores by its size; too big, it pops and the score is 0. Balls of every size (the sprite multiplexer expands each by itself, `MUX_EX`), odder sounds, pitched by size.
- **LISSAJOUS: up to 32 balls, up to 24 voices** (the user): 24 to start with, `+` and `-`; a small sprite multiplexer of its own; with 8 SIDs ten hums and fourteen plucks.
- **LISSAJOUS 0.10 sounds** (the user: "some sounds corresponding to the motion", then "for each ball"): A and B are two tones, 3:2 a fifth; each ball hums and plucks where it turns, one or two voices a ball on all the SIDs. A second row for the sound: MUTE, KEY, TONE, DEC, CHORD, HUM. Finer steps: A, B and SPEED in tenths, PHASE in 256. N a new figure.
- **DEEPNOTE 0.15** (the user): the waveform chosen from a row of small pictures in its button bar, as the drive selector; a click or W, heard at once.
- **UILAB 0.30** (the user): WIDGETS (W, or its button on CONTROLS): the controls the sound programs use on one page, with a sound: slider with a knob, waves two ways, a number, drawbars, voices, PLAY, picking with the hand.

### The C128

- **C64 programs from C128 mode** (CLI128 0.10): they start in C64 mode with their arguments, and `CLI ; VDC64 ; HELLO` goes on there ([C128.md](C128.md#a-command-line-that-goes-on-in-c64-mode)).
- **VDC64** ([apps/vdc64/](../apps/vdc64/README.md); the user), from run64: the C128's screen editor in C64 mode, 80 columns there. Its source here, the program on the C128 disk.
- **The C128 boot block has its source here** ([boot/](../boot/README.md); the user), from run64: the boot sector and autostart64, built with everything else. The same bytes as before, but for four calls that go through the KERNAL's jump table now.
- **VI128 0.04: patterns in `/` and `:s`** (`. * [a-z] ^ $ \`), `:set ic`, and `~` (SHIFT + ↑) for the other case. `make config` can make it text only, or REGEX's whole engine (the user's idea; [docs/VI128.md](VI128.md#patterns)).

### Disks, building and documentation

- **The Ultimate's SD card in [SPEED.md](SPEED.md#the-ultimates-sd-card-folders-and-disk-images)** and its charts (the user): from a folder and out of a disk image, equally fast.
- **The changelog of 0.83 and before** has a file of its own, [CHANGELOG-OLD.md](CHANGELOG-OLD.md) (the user).
- **`apps/` in the repository** (the user): the programs with a folder of their own, KLING (was `src/`), txed64 (`txed/`), VI128 and VDC64.
- **[EVOLUTION.md](EVOLUTION.md)** (the user): how the programs looked, from the first day to now, with dates and a comment each. Old pictures are kept in `docs/img/old/`; `make screenshots` keeps one before it takes a new one in a later release.
- **[PROPOSALS.md](PROPOSALS.md)**: designs for 0.87, languages above all, with what was measured and a default for each question.
- **Four more diagrams**: what is in a language and how long one takes to load ([LANGUAGES.md](languages/LANGUAGES.md#what-is-in-a-language)), the installed folders ([INSTALL.md](INSTALL.md#programs-in-folders)), the sound programs' engines ([SOUND.md](SOUND.md#the-sound-layer)).
- **The documentation checked against the programs**, twice: about 60 pages corrected each time (versions, sizes, keys, addresses, what is built and what is not).
- Written down, not built: [PANELS.md](PANELS.md), describing a program's screen as a list of controls in CLAY64 (the user's idea).
- **Notes for agents**: what we learned about the Ultimate 64 ([U64.md](U64.md)), and what to read before which work ([NEW-PROGRAM.md](NEW-PROGRAM.md#read-before-you-need-it), CLAUDE.md).
- **Four more diagrams**: from an assign to the file ([FILEAPI.md](FILEAPI.md#names-and-assigns)), how the languages run a program ([LANGUAGES.md](languages/LANGUAGES.md)), suspending ([SUSPEND.md](SUSPEND.md)), the disks ([BUILD.md](BUILD.md)).
- **New diagrams in the docs**: run64 in layers ([docs/README.md](README.md#the-core-its-parts)), the memory behind the ROMs ([MEMORY.md](MEMORY.md#named-areas)), a line typed in CLI ([CLI.md](CLI.md#cli)), from the source to the C64 ([BUILD.md](BUILD.md)).
- **`OLD_TOOLS`** (`make config`): U64PROBE and ULTSPEED, no longer needed, are left off the diagnostics disk unless asked for ([BUILD.md](BUILD.md)).
- **Designed**: accessories, small programs in a window over a waiting program ([ACCESSORIES.md](ACCESSORIES.md)); run64 installed as disk images in one folder ([INSTALL.md](INSTALL.md#one-folder-with-images-in-it)).
- **The diagnostics disk starts in CHECKLIST** (the user), with a list of its own, `HOME.CHK`: every diagnostic with a line on what it shows, R or a click runs it, and it comes back there; the TO TEST lists open from it too. **CHECKLIST 0.35** ([docs/CHECKLIST.md](CHECKLIST.md#the-home-list)): `HOME.CHK` first when no list is named, a list opened from a list, Q back to it; a text a program leaves on the screen waits for a key.
- **Fixed**: `make -j` could fail at random on the TO TEST lists (all four wrote one temporary file).
- **[docs/SCREENSHOTS.md](SCREENSHOTS.md)** (the user): a picture of every program, two in a row, taken in VICE by `make screenshots` (`tools/screenshots.py`; `SHOTS="orgel drum"` those alone).
- **The diagnostics disk**, `build/diag.d81` (`make diag`; `make u64` copies it, a release leaves it out; the user: "another disk, diagnostics, which would contain all the diagnostic stuff we don't want to ship to the end user"): the TO TEST lists (`RELEASE.CHK`, `CLI.CHK`, `LANG1.CHK`, `LANG2.CHK`), CHECKLIST, ISHOWSPEED, ULTSPEED, NETSPEED, U64PROBE, SCRTEST, REGEX, UILAB, HELLO, OOPS, TBUF. They are off the other disks (CHECKLIST stays on the lessons' too, for the course): the main disk has over 200 blocks more.
- **[docs/NEW-PROGRAM.md](NEW-PROGRAM.md) and `starter/`**: how to begin a run64 program in a project of its own, for people and agents (the user), with a small program that builds and runs.
- [docs/FEATURES.md](FEATURES.md): the features, the fanciest first.
- **`make netspeed-run`** (the user): NETSPEED started on the U64 from the computer, nothing to mount or type. `make config` has a switch for such tests, off by default.
- **The disks** (full with DRUM and the larger languages): VI128, PLANETS and RASTER are on the CLI disk now (VI128 on the C128 disk too), GROOVE, NOCTURNE and FAT on the MIDI disk ([docs/BUILD.md](BUILD.md)).
- **Designed**: one editor core for CEDIT and the languages ([docs/languages/EDITORS.md](languages/EDITORS.md)), the assembler MASM64 ([docs/languages/ASSEMBLER.md](languages/ASSEMBLER.md)), a tracker ([docs/TRACKER.md](TRACKER.md)).
- **The changelog by release**, all of it in docs/CHANGELOG.md, the last three in the README.
- **`make config`**, the build's options in a menu in the terminal (the user: "a unix terminal program to configure system build options in a nice menu"): the theme, the title bar's colour, the feedback line, development builds, the Ultimate's address ...; kept in `config.mk`, so `make release` needs no `U64_HOST=` in front ([docs/BUILD.md](BUILD.md#options)).
- **`make` alone shows what can be made** (the user: "make make by itself show a user friendly list of what can be made"); **`make all`** builds everything, as `make` did.
- **XDOS64O is off the main disk**, DESK's room: it is for firmware before 3.15, and still on the CLI, MIDI, languages and lessons disks.
- **WWW64's design fits cbmproxy** ([docs/WWW64.md](WWW64.md)): the frames settled, every other character a glyph from the proxy, one byte each. Nothing built.
- **Fonts for more languages**: a design ([docs/FONT.md](FONT.md#fonts-for-more-languages)).

## 0.85 (2026-12-27)

### The system

- **The mouse wheel over a value changes it by a step** (the user: "in valuators, make mouse wheel change the value by one step"): ORGEL, HARMONIC, KLANG's fields, MIDIPLAY's VOL and SPEED. In ORGEL and HARMONIC `+` and `-` change the value with the focus.
- **RUN/STOP + RESTORE goes back to the shell in turbo too** (the user: "drops into basic blue ready screen"): the launcher's second for letting go of STOP was a counted loop, over in 30 ms at 48 MHz; it goes by the clock now. For every program.
- **Small fixes**: INFO 0.22 and SYSINFO 0.13 run in turbo (`H`), so with TURBO AUTO they show the speed programs get, not 1 MHz. DUP 0.07: `9:` alone goes on to drive 9. pip 0.07: `/N`, line numbers. MIDIPLAY 0.36: CRSR left and right switch VOICES and TRACKS (the joystick too).
- **TURBO AUTO works** (xdos64 0.31): since 0.83 every program ran at 1 MHz with it, READ too. Eleven more programs are marked turbo safe: ORGEL, CARDS, KLANG, CALC, REGEX, PALETTE, NETUTIL, GETINFO, UPDATEDB, ASSIGN, CLIP ([docs/SYS.md](SYS.md#turbo-h-which-programs)).

### Bench, CLI and DESK

- **The file chooser no longer closes by itself in MIDIPLAY** (the user: "choose closing by itself still a problem"): a click made while the directory was read counted when the list was there, on whatever the pointer was over by then, OK or CANCEL too; the same in the other programs with this chooser. A RETURN still held after a folder opened does not open its first file.
- **Bench: C starts CLI** (the user: "a hotkey to bench to start CLI"), on the drive Bench shows; CLI's `X` comes back. **CLI `/D9`**: started with drive 9 the current one.
- **The file chooser stays open, and opens where it was** (the user: "sometimes directory gets loaded but then chooser closes by itself", "chooser forgets what directory we were browsing"): a second RETURN or click while a directory was being read opened the new list's first file; what is pressed during the reading is left out now. Opened again it is in the same folder, on the same entry (KLING, KLANG, ORGEL, CARDS, READ, CHECKLIST, txed64, MIDIPLAY; in MIDIPLAY after CANCEL too).
- **The file chooser: the drive lit on the bottom line** (the user), no longer named in the title.
- **Disk images are `DIR`** in Bench's list and the file chooser, as an sd2iec lists them, no longer SEQ or PRG on the Ultimate's drive (the user: "list them like sd2iec"); Bench's icon tells them from folders. RETURN goes into one with CD, no longer mounting it on drive 8 (the user: "opening them should then just CD to them"); B still mounts and boots it. Bench 0.83, CHOOSE 0.31.
- **CLI's COPY works again (PIP 0.08)**: since PIP 0.06, so in 0.84 too, a copy said `1 BYTES` and wrote nothing; joining files (`A=B+C`) was not affected.

### Installing and starting

- **INSTALLER: INSTALL FROM and INSTALL ON on its second page** (the user: "we should not presuppose '/sd/' or 'run64' folder, let the user choose the image anywhere"): from the drive it was started from, or, by SOURCE (S), another drive or a .d81 anywhere in the Ultimate's storage, mounted or not. INSTALL ON leaves that drive out. Without a choice the mounted disk's image is found by what is in it, whatever its name and folder.
- **INSTALLER reads the disk straight from the Ultimate too**: the .d81 it is on, found as `RUN64-MAIN.D81` (or `SONIDO64.D81`) in `RUN64/` or the root of the SD card or a USB stick, is read by the DOS target, not over the serial bus; it must hold the very `INSTALL.INF` of the mounted disk, and every file's sum is checked. Else the bus, as before. The page says `READING: DIRECT` and `WRITING: DIRECT`, or `BUS` and why. On the user's U64: 2:17, all checked (7:04 with only the writing direct, 11 minutes over the bus).
- **INSTALLER says when it copies over the bus, and why** (it changed over without a word): on an Ultimate, `OVER THE BUS: 5 21` under the time and on the last page: the step that did not work and the Ultimate's answer ([INSTALL.md](INSTALL.md)). After an install with the version before, `BOOT64` from drive 10 starts Bench on the user's U64.
- **INSTALLER checks every file it writes to the Ultimate** (the user: 6 minutes now, not 11, but `BOOT64` from drive 10 crashed): the writing is at 1 MHz, as all disk work is (INSTALLER ran at the U64's full speed, where single bytes can go wrong), each file is read back and compared, and written again if it differs. The last page says `ALL CHECKED`, and how many were written `TWICE`.
- **INSTALLER writes straight to the Ultimate's storage** ([docs/INSTALL.md](INSTALL.md#fast-writing-on-the-ultimate); the user: "build fast ultimate i/o into installer"), when the destination is the Ultimate's own drive: 512 bytes a command instead of the serial bus. The first file is read back and compared; anything wrong, and it goes on over the bus as before. The page says `ULTIMATE: DIRECT`. Reading from the .d81 is still over the bus. Still 0.02; checked on a simulated Ultimate, not yet on a real one.
- **INSTALLER: more folders**: HELP (the 24 help pages), PATCHES and LESSONS besides TEXTS, MUSIC, SOUNDS, MATH, DEMOS, TESTS (the user: "sort of like files are grouped on disks"). Over an older install, ours of these names in home are removed. READ 0.13 opens a help page from home's HELP when it is not in the current folder, so `HELP PIP`, `PIP /?` and the pages' links work from any folder; CLI128 (0.09), which shows the pages itself, looks in the folder HELP of the current one. PATCH64 finds `BANNER` in home's PATCHES the same way. The programs stay beside RUN64: they are started by name.
- **INSTALLER shows the time**: while it copies, and what it took when done or stopped (still 0.02; the user: "it could show the time"). By CIA 2's clock, which goes on while the serial bus stops the KERNAL's.

### Sound programs

- **HARMONIC: the drawbars have a page of their own again, BARS** (the user: "bring back the drawbars as well, those were very cool!!!"): a tab beside DRUMS, F3 or a click; RETURN is SHAPE (envelope, pitch, filter) and back; CTRL stays the list of instruments. The number of SIDs made room: the voices' lights show it.
- **ORGEL, HARMONIC: HOLD plays no new note when no voice is left** (the user's idea): what is on stays on; take a note off to make room.
- **ORGEL, HARMONIC: a light for each voice** under the setups (the user: "compact, but lets user see how full the synth is"): empty free, green a held note, cyan its other bars or doubles (they give way to a new note), grey fading out.
- **ORGEL, HARMONIC: a play triangle** on the buttons that start and stop playing (the user's wish): SPACE PLAY, C= + P PLAY, C= + D DRUM (it was DRUMS: room for the triangle).
- **ORGEL, HARMONIC: HOLD without ARP makes each key a switch** (the user: "a toggle mode ... so keys toggle notes on and off"): a key puts its note on, again off, so your hands are free for the sliders; HOLD off or RUN/STOP ends them. SUSTAIN stays a pedal.
- **HARMONIC: ROTOR (F7) is heard at once**, in the notes that sound already, not only the next ones (the user's wish).
- **HARMONIC: a list of 128 instruments** (the user: "it need more instrument presets, like orgel has", "make a lot of nice instruments for the list"): CTRL opens it, in eight banks: synths, organs, strings, brass and winds, keys and bells, basses and leads, effects; RETURN there for the sliders. A `.HAR64` keeps only the instruments changed; older files open.
- **ORGEL, HARMONIC: setups 9 and 0** ("to cover all the number keys"); `.ORG64` is 912 bytes, older files open. The open file's name is in the title bar.
- **ORGEL, HARMONIC: SPACE plays and stops the sequencer**, SHIFT + SPACE the drums, C= + SPACE both (the user's wish); while recording SPACE is still a rest. RUN/STOP silences.
- **HARMONIC 0.01, a synthesizer of harmonics** (the user: "an additive synthesizer, in the style of electric organs with drawbars", "more for a synthesizer feel than hammond clone", "like RMI harmonic synthesizer"): each SID voice one harmonic; 16 sliders with organ stops' names and their footage, RETURN for 16 more: envelope, BLOOM and FADE (high harmonics later, or gone sooner), bend, filter. ORGEL's keyboards, arpeggiator, sequencer, drums and setups; eight examples in MUSIC (`docs/HARMONIX.md`).
- **ORGEL: the mouse wheel changes the sound on the page SOUND only**: on the other pages it did too, unseen.
- **ORGEL: F1 and the left arrow go to PLAY** (the user): F1 (F2) on another page goes to PLAY and only there on to the next keyboard; the left arrow key, top left, goes to PLAY too. RUN/STOP no longer quits (C= + Q or the close box do): it silences everything.
- **ORGEL shows the notes on a staff** (the user: "a little widget on play screen which would also show staff notation"): treble and bass at the right of PLAY and ARP, the heads, sharps and ledger lines of what sounds, the arpeggiator's and the sequencer's notes too. OCT, VOL and SIDS are under each sound's name. C= + O lists only folders, `.ORG64` and `.IN64`; on the main disk GM.IN64 was past the end of the list.
- **ORGEL: CTRL goes to the list of sounds and back** (the user: "make ctrl work like a toggle to change between current screen (such as play) and instrument selection screen"): from any page, back to the same one.
- **ORGEL: the layout MANUALS is ORGAN** (the user), and F1 and F2 go to the page PLAY, where the layout's keys are.
- **ORGEL has a drum machine, as old organs did** ([docs/ORGEL.md](ORGEL.md#the-drums); the user: "add to orgel a drum machine in the style of old drum machines on organs", "with nice drum sounds"): C= + D, and a page DRUMS with twenty rhythms: ROCK, DISCO, BREAKBEAT, FUNK, BALLAD, SWING, MARCH, CHARLESTON, WALTZ, POLKA, GALLOP, GIGUE, TANGO, RUMBA, SAMBA, BOSSA NOVA, CHA CHA, REGGAE, BALKAN, ARABIC. Fills by themselves or with C= + F, a start with your first key, in time with the sequencer and the arpeggiator. SUSTAIN stays on SHIFT LOCK; its reminder made room for the buttons.
- **ORGEL has eight examples to play with** ([docs/ORGEL.md](ORGEL.md#the-examples); the user: "add more example for orgel, with fun sequences"), in MUSIC: ACID, BERLIN, BOOGIE, FUNK, SEVEN, FAIR, ARCADE and RAIN: eight patterns and a song each, moved with the lower keys while the upper play over them.
- **ORGEL 0.02: the mouse wheel** (the user: "mouse wheel doesn't work on instrument list in ORGEL"): it scrolls SOUND's list, three rows a notch, and the file chooser's.
- **GM.IN64: our own sounds a group a bank** (the user: "Reorder them"): I the drums, the TR-808 kit and the bells, J the fat sounds and variations, K organs, harpsichords, accordions, the chained piano and recorders, L strings and winds. MIDI files play as before; ORGEL gives setups saved before their sounds' new numbers as it opens them. `GM.IN64` and ORGEL go together: copy both.
- **PRELUDE15MIX on the MIDI disk** (the user: "make a version of bach's prelude 15 ... but change instruments a lot while playing it"): the notes as they are, the sounds changing.
- **MIDIPLAY: longer songs with a REU** (the user: "can we support longer song in midiplay with reu?"): 63 KB of events in place of 16 (a file of about 100-200 KB), played from the REU; with xdos64. Without one a song has 16 KB at most (16.75 before).
- **MIDIPLAY loads files from any folder** (the user: "sometimes the file doesn't get loaded"): it was given the path, and one over 16 letters was dropped without a word. The drive stays in the file's folder now.
- **MIDIPLAY: a click on the bar goes there** (the user), `:` and `;` a cell back and on; the programs, the tempo and the time are right from there.
- **MIDIPLAY shows the chord** (the user: "show the harmony currently being played"): its name above the voices, from the notes struck and held in the last beat, those without a voice too.
- **MIDIPLAY: a staff in place of the oscilloscopes** (the user: "these staff images are cool! you should put them into midiplay as well, instead of oscilloscopes which don't work quite right anyway"): the notes of every voice held, treble and bass; no drums, no layers. ORGEL's, shared (`common/staff.inc`).
- **MIDIPLAY 0.36: every SID plays, up to 8, 24 voices** ([docs/MIDI.md](MIDI.md); the user: "midiplay should support more voices and SIDs"): two at most before. The voices in columns; ORGEL's way of freeing a voice whose sound has died away keeps the time a frame as on two SIDs. The songs in memory are packed tighter, so the long ones still fit.
- **Sounds in banks of 16: MIDIPLAY, KLANG, ORGEL** (the user: "user can select bank and/or patch in the bank, which is quick and easy and familiar from synths"): letters `A` to `O` above numbered names; `C05` is sound 05 of bank C, A to H General MIDI's 128. A click on a letter (F3, F5 in MIDIPLAY's panel, SHIFT with + and - in the others) goes to another bank, the same place in it; the wheel steps through the sounds.
- **Instruments with their full names** (the user: "instrument names are quite shortened", "you can probably make instument list wider"): 16 letters in place of 12, `ACOUSTIC GRA` is `GRAND PIANO`, `DISTORTION G` `DISTORTED GUITAR`; `GM.IN64` is smaller all the same. A new version of `.IN64` (5): the three programs read the older ones too, older programs not the new one.

### Lessons

- **Lessons: the notes' names under every keyboard** (the user: "lessons: display note names under keyboards for reference"): the white keys', on from the start (a black key's name when a card marks it); the C64's letters stay on the keys. A scale's steps 1-7 come below the names, not in their place. `SET NAMES FLIP` still turns them off.
- **Lessons 33 to 40, MODES, MINORS, EXTENSIONS, MODULATION, PACE, FORM, DRILL and SKETCHPAD: the course's disk 5, Keys and form, and its end** ([docs/CURRICULUM.md](CURRICULUM.md); the user: "make lessons for volume 5"): four modes over a drone; what the leading note costs; 9, 11 and 13 with three voices; three roads to a new key; how often chords change; AABA to rondo; ten mixed questions, half of them drawn anew each time; sixteen bars of one's own.
- **Lessons 25 to 32, TEXTURE, BASSLINES, MOTION, CANON, ROOM, HOCKET, SUSPEND and ARRANGE: the course's disk 4, Lines** ([docs/CURRICULUM.md](CURRICULUM.md); the user: "make lessons for volume 4"): the SID's three voices as an ensemble. One tune in six dresses; what a bass does; voices that go against each other; a round for three; room by octave, sound, filter and turns; one line shared by three voices, and bass and drums on one; a note held too long; seven parts put on three voices.
- **Lessons 17 to 24, OFFBEAT, SIXEIGHT, SWING, TRIPLETS, CROSSING, RIFFS, BREATH and BUILDS: the course's disk 3, Groove** ([docs/CURRICULUM.md](CURRICULUM.md); the user: "make lessons for volume 3"): not which note, but when. The ands between the beats; six as two threes or three twos; swing, in the C64's frames; three where two were; three against two and four against three; a riff kept alive by gate and filter; room to breathe; builds, holes and drops. Thirteen rhythms to tap.
- **CARDS: `HOME` goes to the home stack** (the user: "cards should have an option to return to home stack"), the key or the button on the bar; SHIFT+HOME is the stack's first card.
- **The lessons disk has CHECKLIST**, with the course as a list to tick (COURSE.CHK), **and SYSINFO**.
- **Lessons 11 to 16, SEVENTHS, FUNCTIONS, VISITORS, BORROWED, LOOPS and REHARM: the course's disk 2 is complete** ([docs/CURRICULUM.md](CURRICULUM.md)): a fourth note in the chord; what each chord is for: home, away, pull; and a pull for a moment, D7 before G; chords from C minor; four chords that go round; new chords under an old tune. A chord of four notes can be asked for on one SID too.
- **CARDS keeps your score** ([docs/CARDS.md](CARDS.md#scores-and-the-lessons-page); the user: "make them a bit like a game, where a user can come back again and again to improve the score"): points for right, quick and in a row, stars, a title, the best of each lesson in CARDS.SAV; `make u64` keeps that file. `CARDS` alone opens HOME.CRD, all the lessons with their stars; F5 lists them.
- **The lessons are on their own disk only**: the main disk keeps CARDS and a note where they are, and has some 250 blocks free again.
- **Lesson 10, VOICES, and an A/B switch** ([docs/CURRICULUM.md](CURRICULUM.md)): a chord as three singers: what stays, who steps, going against the bass, the 7 up. CARDS 0.02's `AB`: two versions of a phrase go round in step, and a button switches between them while they play, at the same place in the music; INVERSIONS' walking bass uses it too.
- **Lessons disk 2 begun: INVERSIONS** ([docs/CURRICULUM.md](CURRICULUM.md); the user: "start on lessons disk 2"): the ninth lesson, chords turned round: root, first and second inversion, `C/E`, a bass that walks, the shortest way from chord to chord. CARDS 0.02 can ask for a chord with a given note at the bottom (`HOLD C/E`).
- **A lessons disk, `build/lessons.d81`** (run64-lessons.d81 on the U64; `make lessons`): CARDS and every lesson, with ORGEL and KLANG to play on. The main disk is full: it keeps the first eight.

### Languages

- **Fixed: a mouse button was a key** in FORTH (0.07), FORTRAN and ALJABR64's worksheet (the user: "mouse click stops the program and returns to ok"). In port 1 a button pulls a keyboard line low, which the KERNAL reads as a key; the languages' runtime now says there is none, as run64's own programs do. And `MOUSE` works in FORTH128: it crashed the C128.
- **F4 lists every file in FORTRAN and COBOL** (`DIR *`), **F8 in APL saves at once**, as in the others. FORTRAN 0.25, COBOL 0.24, APL 0.23. The languages disk no longer has COBOL's SHOP as a made program (its source is there, `MAKE` makes it): the room went to XBASE.
- **XBASE's programs are `.XB64` files** (the user: ".prg is not a good extension for xbase programs. use .xb64 instead").
- **XBASE 0.01, a small dBase III** ([docs/languages/XBASE.md](languages/XBASE.md#as-built-001); the user: "make a simple version of xbase as well"): a dot prompt, tables in `.DBF` files that COBOL and a PC open too, forms to fill in, `LIST ... FOR`, sums, programs in `.XB64` text files, run with RETURN in Bench. Exact decimal numbers. With an address book, a record collection and a game, on the languages disk. BROWSE, GET and INDEX are for later.
- **ALJABR64: always a way back to the worksheet** (the user: "i got into a console mode, but couldn't return to the worksheet. stop+restor took me to the blue ready screen"): at the `>` prompt F3 or RUN/STOP goes back whatever is on the line (F3 typed `sheet` after it), and RUN/STOP + RESTORE comes to the worksheet too, all kept, where it left ALJABR64 without asking.
- **ALJABR64: `quo`, `rem`, `gcd` and `cancel`** ([docs/languages/ALJABR64.md](languages/ALJABR64.md#division-gcd-and-cancel-as-built-004-release-085); the user: "continue with aljabr, polynomial division and GCD"), for whole numbers and polynomials; SIMPLIFY cancels: `(x^2-1)/(x-1)` is `x+1`.
- **ALJABR64 0.04: `integrate` and `taylor`** ([docs/languages/ALJABR64.md](languages/ALJABR64.md#integrate-and-taylor-as-built-004)): integrals by rules, by parts, between two ends; INTEG on the worksheet (I); a new demo, AREA.
- **SKETCH, FORTH's example, is a little PETSCII paint program** (the user: "a little petscii paint program of sorts"): sixteen colours, twenty brushes, lines without gaps, the right button erases; a mouse, a joystick or the cursor keys; CLEAR, SAVE and LOAD (SKETCH.PET).
- **FORTH's MAKE** no longer takes the letters of a string for addresses: some programs come out smaller.

### Commands and tools

- **INFO's lines are shorter** (still 0.22; the user: "so that they don't wrap unless really necessary"): the drives under one heading, `,00,00` left out of their status; the Ultimate's answers without `ST:00,OK` and `DATA:`; the hardware's bytes as plain hex; the crash log `#12`, not `START 12`.
- **Fixed**: `BOOT 9:` and `BOOT /D9` start the disk in drive 9 (BOOT 0.02; it was an error). PATCH64 0.02 takes `20:NAME` to `30:NAME` too, and says `?BAD DRIVE` for a number that is none. DISKUTIL: a space between REREAD and PROFILE (the user's report).
- **DISKUTIL 0.03**: FEEDBACK no longer hangs it (the user: "it hung when i started feedback"); a 1581 with JiffyDOS and an sd2iec are named, no longer OTHER, and VICE's own drive is `VICEFS`.
- **ULTSPEED's first report** from the U64: the Ultimate's own file access reads and writes 37 KB a second at 1 MHz, its drive's LOAD 9 KB, SAVE 3 KB; reading at the turbo and straight into the REU gave wrong bytes ([docs/FILEAPI.md](FILEAPI.md#next)).
- **ULTSPEED 0.01**, a small test on the DEV disk (TOOLS): how fast is the Ultimate's own file access, beside its drive, at the turbo and straight into the REU? ([docs/FILEAPI.md](FILEAPI.md#next)).

### Demos

- **DEEPNOTE 0.13: a bar shorter** (the user: "it is too long. shorten the deep note section (bars 6-8) by one bar"): the full chord in bar 6, the fade in bar 7; 28 s, the shake and the picture fitted to it.

### Disks, building and documentation

- **UILAB is on the CLI disk now**: HARMONIC needed its room on the main disk.
- **`make clean` keeps `build/results`**: the reports fetched from the Ultimate are deleted there once here, so `make release` lost them.
- **TO TEST**: FORTH's, ALJABR's and XBASE's items are on the languages disk's list, where the programs are, no longer on the main disk's.

## Older releases

0.83 and before: [CHANGELOG-OLD.md](CHANGELOG-OLD.md).
