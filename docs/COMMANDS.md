# Commands

The commands typed in a shell (imon): those **internal** to the shell, those **defined** in a text file, and the **assigns**, the device names before `:` in a file name. Pages for single parts (a command set, a command program) are linked from here as they are written.

Now imon has its internal commands and runs any other word as a program of that name on the current drive ([CLI.md](CLI.md#imon)). **CLI** ([CLI.md](CLI.md#cli)) has the defined commands: they are the command lines of its program file `CLI.APP` ([RESOURCES.md](RESOURCES.md#program-files-app)), with a built-in AmigaDOS set when it is not there. Batch files are built (CLI 0.20, [below](#batch-files)), and assigns (0.83: xdos64's table, the ASSIGN command, names through the file API: [FILEAPI.md](FILEAPI.md#as-built-083-step-4)), with `C:` and several places for a name (0.86); arguments by type and the requirement checks are designed, not built.

![How imon finds what a typed line runs](img/diagrams/commands_lookup.svg)

## Internal commands

Built into imon, a character each, so they never clash with a name:

| Command | Does |
| --- | --- |
| `$` [PATTERN] | the directory |
| `@` [COMMAND] | the drive's status, or a command sent to it (`@S:NAME`, `@R:NEW=OLD`, `@CD:DIR`, `@MD:DIR`) |
| `#N` | change to drive N |
| `X` | leave the shell, back to BASIC |
| `?` | help |

The drive's own commands do most of what a DOS does: delete, rename, copy on one drive, change and make directories. So most commands of a command set need no program at all, only a line that turns them into a drive command.

CLI adds `T` (TYPE), `!`, `.` (a batch file) and the switches ([CLI.md](CLI.md#cli)); ASSIGN is a program.

### Built-in commands: letters, a guideline

**Proposed 2026-12-12 (the user); a guideline, not a strict rule.** The built-in commands are a small, terse instruction set; the friendly names are the defined commands (`CLI.APP`, below), which are lines turning a name into built-ins. So the shell stores no names for its built-ins, only a letter and an address each, and many functions fit in a few bytes; the defined commands build the "nice" commands on them.

- **Symbols first, letters with care** (the user, 2026-12-12). A built-in command needs no look on the disk (a word that is not one is searched for on the drive first), which matters most in **batch files**, where every line would otherwise cost a directory search; and a symbol (`$ @ # ! ? . ^ > ' + & %`) can never be a program's name, so it never hides one and is never looked for. So the built-ins are mostly symbols. Letters are a nice extra, used carefully: only where the letter is long known for the function (`X` exit, as kmon64 and Supermon), since a letter takes that name from every program.
- **One character, or two.** A table of characters, each a command or the start of a group whose second letter picks the function (a table of tables: `U` the Ultimate, then `UM` mount, `UC` change folder). About 3 bytes a function.
- **The letter reflects the function**, and is preferably the long command's initial: `Q` QUIT (as `X`, which stays), `T` TYPE, `D` DIR.
- **kmon64's letters are the model** (the first run64's shell, from Supermon64, which C64 users know), kept where they do not clash with ours:

| kmon64 | Does | Ours now |
| --- | --- | --- |
| `D` | directory | `$` (kmon: `$` is hex numbers) |
| `C` | change directory | `@CD:` |
| `E` | list a file | `T` (CLI) |
| `@` | drive status, a command | `@` |
| `R`, `^` | run | a program's name |
| `X` | exit | `X` |
| `.` | a batch file | `.` (CLI, [below](#batch-files)) |
| `K`, `'` | typeahead | designed ([CLI.md](CLI.md#typeahead-an-idea-from-kmon64)) |
| `N`, `O` | NEW, OLD | redone as memory operations (2026-12-13, [MEMORY.md](MEMORY.md#new-and-old-a-clean-tpa-and-back)); OLD's other meaning, Dartmouth BASIC's "load a program and edit it", becomes `LOAD NAME` |
| `B` | boot | CLI's defined command `BOOT` (`B` is enough; [CLI.md](CLI.md#commands)) |
| `M`, `I`, `H`, `>`, `G`, `J` | memory: dump, ASCII, hunt, alter, go, JSR (Supermon) | – |
| `L`, `S`, `V` | load, save, verify (Supermon) | – |
| `$ + & %` | numbers: hex, decimal, octal, binary | – |
| `#` | trigrams | `#N`: change to drive N |

- **Ours stay where people use them** (`$`, `#N`); `D` can come beside `$`, and `$` with a number later converts it, as kmon's (FROM-RUN64.md).
- **A letter, where there is one, is a built-in before a program of that name**: a program with that name is run as `*:Q` or `Q.R64`. A symbol never needs this.
- **Where**: most in CLI (the bigger build, in the REU anyway); imon keeps only the letters that cost a few bytes.

## Defined commands

In a program file, `CLI.APP` (built: CLI), a line a command, each starting with its name (a REMX line whose text starts with a letter is a command; the other kinds of line are the program file's, [RESOURCES.md](RESOURCES.md#program-files-app)): its name, then what it runs. The set CLI ships, and has built in: `data/amon/amon.app.txt`. The example below is from before the program files: its line numbers, comments and `SYS:` specs still apply.

```
10 ; AMIGADOS COMMANDS FOR IMON
20 DIR      $%
30 TYPE     SYS:TYPE %
40 COPY     SYS:PIP %
50 DELETE   @S:%
60 RENAME   @R:%2=%1
70 CD       @CD:%
80 MAKEDIR  @MD:%
90 ASSIGN   SYS:ASSIGN %
100 INFO    SYS:INFO %
110 ED      SYS:TXED64 %
120 ENDCLI  X
```

- The **name** is what is typed; a unique start is enough (`REN` for RENAME), as in VMS and AmigaDOS.
- What follows is either an **internal command** (it starts with `$ @ # X ?`) or a **program**, by its file spec (below), with arguments.
- `%` is everything typed after the name; `%1`, `%2` the first and second word of it. Without a `%` what was typed goes at the end. So `RENAME OLD NEW` becomes `@R:NEW=OLD`, the drive's order.
- `%1[TEXT]` (CLI 0.19): the word, or TEXT when it was not typed. `HELP *:PIP %1[HELP].MD /M`: `HELP PIP` reads `PIP.MD`, `HELP` alone `HELP.MD` ([CLI.md](CLI.md#help)).
- `;` starts a comment.
- **FORMAT, RELABEL and VALIDATE run DUP** (CLI 0.19): `FORMAT *:DUP NEW %`, `RELABEL *:DUP LABEL %`, `VALIDATE *:DUP VALIDATE %`; FORMAT and VALIDATE ask Y/N, `/F` does not ask ([DUP.md](DUP.md)). DELETE and RENAME stay the drive's own commands. DISKCOPY later, with DUP's disk copy.
- **COPY runs pip** (decided 2026-12-11): the program keeps run64's name, PIP; COPY is only the name CLI's users type. Since CLI 0.18 `CLI.APP` has `COPY *:PIP %` (was `@C:%2=%1`, the drive's copy, one drive only): [PIP.md](PIP.md).

**Arguments by type** (planned, 2026-12-13; the user: "specifying arguments by type. that would make is possible to parse args differently. strings: quoted and unquoted. numeric: stuff that conversion handles, so you could for example specify values as decimal or hex with $"). A letter after a `%N` says what the word must be and how it is put in; without one, the word goes in as typed (as now). The nearest model is AmigaDOS's argument templates (`ReadArgs`: `FROM/A,TO/A,QUIET/S`, `/N` numeric), but as letters on `%`, which fits our one-line definitions:

| Written | The word typed | Put in as |
| --- | --- | --- |
| `%1` | anything | as typed |
| `%1S` | a string, quoted (`"MY FILE"`, spaces kept) or not (`FILE`) | without its quotes |
| `%1Q` | the same | with quotes (`"MY FILE"`), for BASIC's LOAD and the drive's commands |
| `%1N` | a number, in any form the base conversion reads: `123`, `$7B`, `%1111011`, `&173` (as imon's `$ + & %`, [FROM-RUN64.md](FROM-RUN64.md)) | in decimal (`123`), for BASIC and most programs |
| `%1H` | the same | in hex, `$` and 4 digits (`$007B`), for SYS-like programs and the monitor |

A word that does not fit (a letter for `N`) stops the command with `?TYPE  %1` and runs nothing, so a program is never given a bad number. `%` (everything) stays as typed. The number reading is the base conversion's own code, so the two come together. (A program's own typed arguments, its template, are built: `common/args.inc`, [SHELL.md](SHELL.md#arguments).)

### ALIAS

`cmds/alias.s` (0.01, release 0.86; the user: "add (external) cli command alias to set and show cli defined commands, possibly load or merge another set"), as AmigaDOS's:

| Typed | Does |
| --- | --- |
| `ALIAS` | the commands, a line each; SPACE pauses |
| `ALIAS NAME` | that one, else those that start so |
| `ALIAS NAME WHAT`, `NAME=WHAT` | set: `ALIAS LS $%`. In place of the old one, or at the end |
| `ALIAS /D NAME` | taken out |
| `ALIAS /M FILE` | FILE's commands merged in, over the same names |
| `ALIAS /L FILE` | FILE's commands instead of these; without FILE, CLI's own again |
| `ALIAS /S FILE` | the file as it is now saved as FILE; not over one that is there |

- **The switch comes first**: what a command runs may end with one of its own (`/M`).
- **FILE** is a resource file as `CLI.APP` (`.APP` added), on the current drive (`9:NAME` another), else where `CLI.APP` is. Only its command lines are taken.
- **`CLI.APP`** is CLI's own, on its drive or in home. Its other lines (notes, title, letters) stay. It is written as `CLI.NEW`; when that went well the old one is scratched and the new one renamed, so a full or protected disk loses nothing. No `CLI.APP`: one is made from CLI's own set. CLI reads it when ALIAS ends, so a change works at once; CLI128 has the same file.
- **Limits**: 4.5 KB (CLI's batch files load at $4000 now, not $3400), a name of 16 characters, no `;` in a line (CLI ends the command there).
- By hand too: `LOAD"CLI.APP",8`, `LIST` shows `10 REMX DIR $%`; change it, scratch the old file, `SAVE`; or txed64's BASIC mode.

Where the definitions are kept between programs (imon is loaded again after each one, and reading the file from a 1541 every time is slow): by the core, in the REU or under BASIC's ROM ([XDOS.md](XDOS.md#where-the-lists-would-live-and-why-under-basics-rom)). To settle.

## Command sets

The names a user types are a matter of habit, so a definitions file can make imon feel like another system's shell. A set is one program file as `CLI.APP`; a few small programs (PIP, ASSIGN, INFO) serve every set. Only the AmigaDOS set ships; others (`CPM`, ...) would be files of the same kind, the one in use copied to `CLI.APP`, or loaded with `ALIAS /L CPM`.

The full comparison, with more commands and notes on each system: [CMDSETS.md](CMDSETS.md).

**AmigaDOS is the preferred one**: its names are plain words, its assigns (`SYS:`, `C:`) are what we want anyway (below), and it is close in spirit to a small machine.

| Does | How, in imon | AmigaDOS | CP/M | MS-DOS | Unix | VMS | RT-11 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| list a directory | `$` | DIR, LIST | DIR | DIR | ls | DIRECTORY | DIR |
| show a text file | TYPE (program) | TYPE | TYPE | TYPE | cat | TYPE | TYPE |
| copy a file | PIP (program, [PIP.md](PIP.md); COPY runs it); on one drive also `@C:NEW=OLD` | COPY | PIP | COPY | cp | COPY | COPY |
| delete a file | `@S:NAME` | DELETE | ERA | DEL | rm | DELETE | DELETE |
| rename a file | `@R:NEW=OLD` | RENAME | REN | REN | mv | RENAME | RENAME |
| change directory | `@CD:DIR` | CD | | CD | cd | SET DEFAULT | |
| make a directory | `@MD:DIR` | MAKEDIR | | MD | mkdir | CREATE/DIRECTORY | |
| change drive | `#N` | CD DF1: | B: | B: | | SET DEFAULT | |
| name a device | ASSIGN | ASSIGN | | SUBST | ln -s | DEFINE | ASSIGN |
| the system | INFO | INFO, VERSION | STAT | VER, MEM | uname | SHOW SYSTEM | SHOW |
| the apps table again | UPDATEDB (program; PREFS's SCAN) | | | | updatedb (locate's) | | |
| edit a text | TXED64 | ED | ED | EDIT | vi | EDIT | EDIT |
| leave | `X` | ENDCLI | | EXIT | exit | LOGOUT | |
| help | `?`; CLI's `HELP NAME` (`NAME.MD`, as MORE) | | | HELP | man | HELP | HELP |

Argument order differs (CP/M's `REN NEW=OLD` is the drive's own, MS-DOS's `REN OLD NEW` is not); `%1` and `%2` take care of it. Options are another matter (`DIR /W`, `ls -l`): a set takes the few that map to something we have, and ignores the rest.

The programs a set needs may be **resident**: kept in the REU as xdos64 keeps Minibench ([XDOS.md](XDOS.md#the-reu)), and brought in within milliseconds instead of loaded.

## File specs and assigns

A file spec names a file anywhere: a device, `:`, and a path as that device takes it.

    DEVICE:PATH

| Device | Meaning | Path |
| --- | --- | --- |
| `8` … `30` | an IEC drive | the CBM name with its path: `TXED64`, `//BIN/:TXED64`, `2/:NAME` (a CMD partition) |
| `*` | the drive the shell was loaded from (so a disk works in any drive) | as above |
| `.` | the current drive and directory | as above |
| `U` | the Ultimate's own file system (the DOS target) | `/Usb0/bin/txed64.prg` |
| an assign | a name standing for a device and a path | the rest of the name |

![A file spec, and an assign](img/diagrams/commands_spec.svg)

**Built (0.83)**: the table in xdos64 (in the REU), `ASSIGN NAME: DRIVEPATH` ([CLI.md](CLI.md#commands)), names through `f_open` (FORTRAN's and COBOL's LOAD); the given `PROG:` and `SYS:`. 0.86: assigns that name others, several places for a name. A typed program name too (CLI 0.26). Not yet: CLI's `$`, txed64, the `ASSIGNS` file, the hook for every program, `U` and `*` as devices ([FILEAPI.md](FILEAPI.md#as-built-083-step-4)).

**Assigns** are device names, as on the Amiga (`SYS:`, `C:`, `FONTS:`) or VMS (logical names): what comes before the `:` stands for a device and a path. `SYS:INFO` with `SYS` assigned to `8://SYS/` is `8://SYS/:INFO`, wherever a spec is taken: a defined command, a typed program name, `$`, LOAD in a shell, CHOOSE.

- **Names are short**: 1 to 4 letters (`SYS`, `C`, `LIBS`, `FONT`), `U` taken by the Ultimate. A fixed size keeps the table and the lookup small.
- **The file is the same format** as the definitions: `ASSIGNS`, a line a name and its spec, edited in the editor.

```
10 SYS     8://SYS/
20 C       8://C/
30 GAME    U:/Usb0/games/
40 ACC     9://ACCS/
```

- **The core keeps them small.** The core does not read the text file: the shell (or the ASSIGN program) reads it and hands the core a compact table ([INTERNALS.md](INTERNALS.md#assigns-in-the-core)). The table lives in the REU's XDOS partition (0.83: no room under the KERNAL).
- **Through disk images** (the user's idea, 2026-12-27): the Ultimate's IEC drive opens a file by a path that goes through an image, with no `CD`: `LOAD"//RUN64/RUN64-MAIN.D81/:INFO",10` works on the user's U64. So an assign can name a folder or an image (`C:` = `10://RUN64/BIN/`, `APP:` = `10://RUN64/RUN64-MAIN.D81/`), and run64 could run from its .d81 files, updated by copying one. To do, in this order: the `ASSIGNS` file read at boot (the table is lost with the REU's contents), assigns in the file chooser and Bench, then INSTALLER's "run from the image". Limits now: a path of 56 characters, about 12 assigns, an REU.
- **Everywhere, through the KERNAL** (planned): a special build of xdos64 hooks the KERNAL's OPEN, LOAD and SAVE (their vectors at $031A, $0330, $0332), so any program, not only our shells, can open `SYS:NOTES` and get a file on any device and in any directory. The hook changes the name and the device, then goes on to the KERNAL's own routine; a name without an assign passes untouched.
- **Search paths** (built for programs in `C:`, `ACC:` and `APP:`, 0.86; the hook planned): an assign may stand for several places (`C:` = `8://C/`, `9://C/`, as the Amiga's multiple assigns and `PATH`); a file not found in the first is looked for in the next. Through the hook, a program finds its files wherever they are on the system.
- **A command directory**, as the Amiga's `C:`: built in CLI 0.26 ([INSTALL.md](INSTALL.md#programs-in-folders)): the current folder, then `C:`, `ACC:`, `APP:`, and home.

## What imon does with a typed line

1. An **internal** command (`$ @ # X ?`) is done at once.
2. Else the first word is looked up in the **defined** commands; its line, with `%` filled in, is what runs (an internal command or a program).
3. Else it is a **program**: on the current drive, then (CLI) in `C:`, `ACC:`, `APP:`, and home.
4. An assign at the start of a spec is replaced by what it stands for.
5. The program gets the rest of the line as its arguments (BUF and COUNT, [SHELL.md](SHELL.md#arguments)); the launcher loads it, runs it, and comes back.

## A bigger shell, CLI

Built: CLI 0.01 has the defined commands, TYPE, directory patterns and `*:` / `8:` before a program's name ([CLI.md](CLI.md#cli)). imon stays small. What does not fit it may go into CLI, a bigger build of the same shell: the requirement checks (a program's letters against the machine's, [SYS.md](SYS.md#capabilities)), history, wildcards, output redirection through the core. History has begun: CLI 0.11's `!` runs the previous command line again ([CLI.md](CLI.md#cli)); more lines, kept in the REU, could follow.

## Batch files

**Built in CLI 0.20.** A batch file is a list of command lines that CLI runs one after another, as if they were typed: kmon's `.` command and `s/startup` in the first run64, AmigaDOS's `EXECUTE` and `S:Startup-Sequence`, CP/M's `SUBMIT`. CLI only (not CLI128, not imon).

**The file**, `NAME.BAT`: numbered lines, as a BASIC program's but not tokenized, the format of `CLI.APP` (txed64's LINES mode writes it). A line is a command line as typed; `;` starts a note; `-` before a line: go on whatever happens.

```
10 ; STARTUP.BAT: run when CLI first starts
20 #8
30 INFO
40 -OOPS
50 HELLO %1 %2
```

**Running one**: `EXECUTE NAME ARGS` or `. NAME ARGS` from the current drive; or `NAME ARGS` alone when there is no command or program `NAME` (nor `NAME.R64`) but there is a `NAME.BAT` (tried when the load came back `FILE NOT FOUND`, so it costs nothing otherwise). At its first start (not when coming back from a program) CLI runs `STARTUP.BAT` from its own drive, if it is there; **C= held** while CLI starts skips it. The name: up to 12 characters before the `.BAT`.

**Each line** is shown as if typed (`8> INFO`), then run. `%1`-`%9` are the words after the batch's name, `%0` the name, `%` before anything else itself; the name and the words are kept, 45 characters at most.

**Endings**: after each line CLI looks at how it ended. A program's (the launcher's ending, [SHELL.md](SHELL.md#the-launcher)): `-- END` goes on; a BASIC error, or a program not loaded, stops the batch: `-- ERROR IN T.BAT 30`, the line's number. A command's: any `?` message (`?DRIVE 8-30`, `?WHICH ONE`) or a drive status 20-69 (`T NOFILE`) stops it the same way. A `-` line goes on in any case. RUN/STOP pressed (or still held) between lines stops it: `-- BREAK IN T.BAT 40`. The end of the file ends it, silently. A batch line that runs another batch **replaces** it (chained, one at a time); `X` leaves CLI and the batch.

**Coming back, how.** A program run from a line takes the memory, CLI with it; when it ends CLI is loaded again and goes on. **The line number is the bookmark**: CLI keeps only the batch's state (56 bytes, `bst`: a mark, a sum, the drive, the number of the line run last, the next line's place and number, flags, the name and its words), and when back takes the first line with a higher number. The state lives in two places, checked by the mark and the sum, the first valid one taken:

1. **In CLI's own copy in the REU** (with xdos64 and an REU): `bst` lies after `prev` (the `!` line), in the part `rx_keep` keeps before each program, so it comes back with CLI. No byte of the core: the core has none to spare (CORE's exchange area is full to `XSIG`, the nucleus has 4 + 5 bytes).
2. **At `MEM_BATKEEP`, $DFA7-$DFFF**, in the RAM under the I/O (89 bytes; read and written with interrupts off, all RAM in), always: `bst`'s copy and the last program's line (33 bytes, for `NAME.BAT` when `NAME` was not there). Not page 2: SCREEN's stub and the pointer's picture are there ([MEMORY.md](MEMORY.md#page-2)). A program that writes the RAM under the I/O spoils it: then, without an REU, CLI says `-- BATCH LOST` and stops, never runs a wrong line. KEEP's `k_state+1` (CLI's own) says that a batch ran the program.

**The file again**: CLI loads it whole at $4000 (LOAD, one call: the fast way, [SPEED.md](SPEED.md)), and walks its lines in memory as `CLI.APP`'s, the next line's place (2 bytes) and number kept as a seek between lines. After each program it is loaded again from the disk, REU or not, so a batch edited meanwhile (txed64 on it, a copy over it) goes on as it is now: the first line with a higher number than the one run last, read from the start (no seek after a load: the place may be another line now). No drive seek: CBM DOS's `P` is for REL files only, and the whole file is one LOAD.

**What it cost**: 972 bytes in CLI; nothing in the core or KEEP but CLI's own `k_state+1`.

**Typeahead** ([CLI.md](CLI.md#typeahead-an-idea-from-kmon64)) is the other half, still to do: a batch line runs a program; typeahead would give that program its keys. `ECHO OFF` is not there (every line is shown).

## Settled

- Commands are defined by editing a text file in the editor; no command for it.
- The definitions and the assigns are BASIC-format files (PRG, numbered lines), not tokenized. The shells and the core read only that form, not SEQ files, to keep their code small; text from elsewhere is converted in the editor.
- AmigaDOS is the preferred command set.
- Assign names are 1 to 4 letters.
- **Commands for users are plain words** (the user, 2026-12-30: "commands in shell should be nice, no weird characters for user commands"): `RUN`, `COPY`; the signs (`^ $ @`) are short forms.
- The spec is `8:` (not VMS's `8::`).
- Batch files' state (CLI 0.20): in CLI's copy in the REU and at $DFA7-$DFFF (under the I/O) with a mark and a sum, not in the core; a batch goes on across a program without xdos64 too ([Batch files](#batch-files)).

## To settle

- Where the core keeps the definitions (the assigns are in the REU): the REU, or the RAM under BASIC or the KERNAL.
- The hooking build: which KERNAL calls it catches (OPEN, LOAD, SAVE; the drive commands sent on channel 15 too?), and how a search path is tried (each place, until the drive does not answer `62, FILE NOT FOUND`).
- Whether `0:`, a CBM drive number, may follow the device (`8:0:NAME`).
