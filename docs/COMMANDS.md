# Commands (planned)

The commands typed in a shell (imon): those **internal** to the shell, those **defined** in a text file, and the **assigns**, the device names before `:` in a file name. Pages for single parts (a command set, a command program) are linked from here as they are written.

Now imon has its internal commands and runs any other word as a program of that name on the current drive ([SHELL.md](SHELL.md#imon)). **amon** ([SHELL.md](SHELL.md#amon)) has the defined commands: they are the command lines of its program file `AMON.APP` ([RESOURCES.md](RESOURCES.md#program-files-app)), with a built-in AmigaDOS set when it is not there. Assigns, `C:` and the requirement checks are designed, not built.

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

Candidates for more internal commands, kept only if they stay small: `TYPE` (print a text file), `ASSIGN` (set an assign in the core).

## Defined commands

In a program file, `AMON.APP` (built: amon), a line a command, each starting with its name (a line starting with a letter is a command; the other kinds of line are the program file's, [RESOURCES.md](RESOURCES.md#program-files-app)): its name, then what it runs. The set amon ships, and has built in: `data/amon/amon.app.txt`. The example below is from before the program files: its line numbers, comments and `SYS:` specs still apply.

```
10 ; AMIGADOS COMMANDS FOR IMON
20 DIR      $%
30 TYPE     SYS:TYPE %
40 COPY     SYS:COPY %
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
- `;` starts a comment.

The file is made and changed in the editor, txed64, like any text: there is no command for defining commands. It is a resource file ([RESOURCES.md](RESOURCES.md)): numbered lines, as a BASIC program is but not tokenized, so it loads fast and the editor opens it in its LINES mode.

Where the definitions are kept between programs (imon is loaded again after each one, and reading the file from a 1541 every time is slow): by the core, in the REU or under BASIC's ROM ([XDOS.md](XDOS.md#where-the-lists-would-live-and-why-under-basics-rom)). To settle.

## Command sets

The names a user types are a matter of habit, so a definitions file can make imon feel like another system's shell. A set is one `COMMANDS` file; a few small programs (TYPE, COPY, ASSIGN) serve every set. The sets ship as files (`AMIGADOS.CMD`, `CPM.CMD`, …), and the one in use is copied to `COMMANDS` (or named by a setting: to settle).

The full comparison, with more commands and notes on each system: [CMDSETS.md](CMDSETS.md).

**AmigaDOS is the preferred one**: its names are plain words, its assigns (`SYS:`, `C:`) are what we want anyway (below), and it is close in spirit to a small machine.

| Does | How, in imon | AmigaDOS | CP/M | MS-DOS | Unix | VMS | RT-11 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| list a directory | `$` | DIR, LIST | DIR | DIR | ls | DIRECTORY | DIR |
| show a text file | TYPE (program) | TYPE | TYPE | TYPE | cat | TYPE | TYPE |
| copy a file | COPY (program); on one drive `@C:NEW=OLD` | COPY | PIP | COPY | cp | COPY | COPY |
| delete a file | `@S:NAME` | DELETE | ERA | DEL | rm | DELETE | DELETE |
| rename a file | `@R:NEW=OLD` | RENAME | REN | REN | mv | RENAME | RENAME |
| change directory | `@CD:DIR` | CD | | CD | cd | SET DEFAULT | |
| make a directory | `@MD:DIR` | MAKEDIR | | MD | mkdir | CREATE/DIRECTORY | |
| change drive | `#N` | CD DF1: | B: | B: | | SET DEFAULT | |
| name a device | ASSIGN | ASSIGN | | SUBST | ln -s | DEFINE | ASSIGN |
| the system | INFO | INFO, VERSION | STAT | VER, MEM | uname | SHOW SYSTEM | SHOW |
| edit a text | TXED64 | ED | ED | EDIT | vi | EDIT | EDIT |
| leave | `X` | ENDCLI | | EXIT | exit | LOGOUT | |
| help | `?` | | | HELP | man | HELP | HELP |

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

**Assigns** are device names, as on the Amiga (`SYS:`, `C:`, `FONTS:`) or VMS (logical names): what comes before the `:` stands for a device and a path. `SYS:INFO` with `SYS` assigned to `8://SYS/` is `8://SYS/:INFO`, wherever a spec is taken: a defined command, a typed program name, `$`, LOAD in a shell, CHOOSE.

- **Names are short**: 1 to 4 letters (`SYS`, `C`, `LIBS`, `FONT`), `U` taken by the Ultimate. A fixed size keeps the table and the lookup small.
- **The file is the same format** as the definitions: `ASSIGNS`, a line a name and its spec, edited in the editor.

```
10 SYS     8://SYS/
20 C       8://C/
30 GAME    U:/Usb0/games/
40 TOOL    9://TOOLS/
```

- **The core keeps them small.** The core does not read the text file: the shell (or the ASSIGN program) reads it and hands the core a compact table ([INTERNALS.md](INTERNALS.md#assigns-in-the-core)). Where the table lives (a page under the KERNAL, or in the REU's XDOS partition) is to settle.
- **Everywhere, through the KERNAL**: a special build of xdos64 hooks the KERNAL's OPEN, LOAD and SAVE (their vectors at $031A, $0330, $0332), so any program, not only our shells, can open `SYS:NOTES` and get a file on any device and in any directory. The hook changes the name and the device, then goes on to the KERNAL's own routine; a name without an assign passes untouched.
- **Search paths**: an assign may stand for several places (`C:` = `8://C/`, `9://TOOLS/`, as the Amiga's multiple assigns and `PATH`); a file not found in the first is looked for in the next. Through the hook, a program finds its files wherever they are on the system.
- **A command directory**, as the Amiga's `C:`: when a typed name is neither internal nor defined, imon looks for the program on the current drive, then in `C:` if it is assigned.

## What imon does with a typed line

1. An **internal** command (`$ @ # X ?`) is done at once.
2. Else the first word is looked up in the **defined** commands; its line, with `%` filled in, is what runs (an internal command or a program).
3. Else it is a **program**: on the current drive, then in `C:`.
4. An assign at the start of a spec is replaced by what it stands for.
5. The program gets the rest of the line as its arguments (BUF and COUNT, [SHELL.md](SHELL.md#arguments)); the launcher loads it, runs it, and comes back.

## A bigger shell, amon

Built: amon 0.01 has the defined commands, TYPE, directory patterns and `*:` / `8:` before a program's name ([SHELL.md](SHELL.md#amon)). imon stays small. What does not fit it may go into amon, a bigger build of the same shell: the requirement checks (a program's letters against the machine's, [SYS.md](SYS.md#capabilities)), history, wildcards, output redirection through the core.

## Settled

- Commands are defined by editing a text file in the editor; no command for it.
- The definitions and the assigns are BASIC-format files (PRG, numbered lines), not tokenized. The shells and the core read only that form, not SEQ files, to keep their code small; text from elsewhere is converted in the editor.
- AmigaDOS is the preferred command set.
- Assign names are 1 to 4 letters.
- The spec is `8:` (not VMS's `8::`).

## To settle

- Where the core keeps the definitions and the assigns: the REU, or the RAM under BASIC or the KERNAL.
- The hooking build: which KERNAL calls it catches (OPEN, LOAD, SAVE; the drive commands sent on channel 15 too?), and how a search path is tried (each place, until the drive does not answer `62, FILE NOT FOUND`).
- How a set is chosen: copied to `COMMANDS`, or named by a setting.
- Which commands become internal (TYPE, ASSIGN) and which stay programs.
- Whether `0:`, a CBM drive number, may follow the device (`8:0:NAME`).
