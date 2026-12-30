# Command sets compared

The commands of six systems' command lines side by side, as material for imon's command sets ([COMMANDS.md](COMMANDS.md#command-sets)). The first column is what the C64 has: the drive's own commands (sent with imon's `@`), imon's internal commands, and our programs. "–" means the system has no such command (it may have a separate program for it).

The other systems, in the versions most people knew:

- **AmigaDOS**: the Amiga's shell (CLI, later Shell), Workbench 1.3 to 3.x. Commands are files in `C:`; `CMD ?` shows a command's argument template.
- **CP/M**: CP/M 2.2 (some from CP/M 3, marked 3). DIR, ERA, REN, TYPE, SAVE and USER are built into the command processor (CCP); PIP, STAT and the rest are programs.
- **RT-11**: DEC's small PDP-11 system. Its keyboard monitor takes words that may be shortened to a unique start, as VMS's do.
- **MS-DOS**: COMMAND.COM, versions 3 to 6. Internal commands (DIR, COPY, DEL ...) and external ones (FORMAT, XCOPY ...).
- **Unix**: the usual programs of a Bourne-style shell.
- **VMS**: DEC's DCL. Words may be shortened to a unique start (`DIR` for DIRECTORY); options are qualifiers (`/FULL`).

## Files

| Does | C64 (drive, imon) | AmigaDOS | CP/M | RT-11 | MS-DOS | Unix | VMS |
| --- | --- | --- | --- | --- | --- | --- | --- |
| list a directory | `$` | DIR | DIR | DIRECTORY | DIR | ls | DIRECTORY |
| list with details | `$` (blocks, type) | LIST | STAT | DIRECTORY/FULL | DIR | ls -l | DIRECTORY/FULL |
| show a text file | `T NAME` (CLI); READ | TYPE | TYPE | TYPE | TYPE | cat | TYPE |
| show it a page at a time | MORE (CLI), READ; SPACE pauses | MORE | – | – | MORE | more, less | TYPE/PAGE |
| copy a file | PIP (COPY in CLI); `@C:NEW=OLD` (one drive) | COPY | PIP NEW=OLD | COPY | COPY | cp | COPY |
| delete a file | `@S:NAME` | DELETE | ERA | DELETE | DEL, ERASE | rm | DELETE |
| rename a file | `@R:NEW=OLD` | RENAME | REN NEW=OLD | RENAME | REN | mv | RENAME |
| protect a file | (sd2iec, CMD: `@L:NAME`) | PROTECT | STAT NAME $R/O | PROTECT | ATTRIB +R | chmod | SET PROTECTION |
| find text in files | – | SEARCH | – | – | FIND | grep | SEARCH |
| sort lines | – | SORT | – | – | SORT | sort | SORT |
| print a file | – | COPY NAME TO PRT: | PIP LST:=NAME | PRINT | PRINT | lpr | PRINT |
| edit a text | TXED64 | ED | ED | EDIT | EDIT, EDLIN | vi, ed | EDIT |

## Directories and drives

| Does | C64 (drive, imon) | AmigaDOS | CP/M | RT-11 | MS-DOS | Unix | VMS |
| --- | --- | --- | --- | --- | --- | --- | --- |
| change directory | `@CD:DIR` (sd2iec, CMD) | CD DIR | USER N (user areas) | – (no directories) | CD | cd | SET DEFAULT [.DIR] |
| show the current one | – | CD | USER (3) | SHOW | CD | pwd | SHOW DEFAULT |
| make a directory | `@MD:DIR` (sd2iec, CMD) | MAKEDIR | – | – | MD | mkdir | CREATE/DIRECTORY |
| remove a directory | `@RD:DIR` (sd2iec, CMD) | DELETE | – | – | RD | rmdir | DELETE |
| change drive | `#N` | CD DF1: | B: | ASSIGN DL1: DK | B: | cd (a mounted path) | SET DEFAULT DUA1: |
| name a device or a path | ASSIGN (0.83) | ASSIGN | – | ASSIGN | SUBST | ln -s | DEFINE |
| format a disk | `@N:NAME,ID` | FORMAT | (a separate program) | INITIALIZE | FORMAT | mkfs | INITIALIZE |
| check a disk, tidy its free space | `@V` | DISKDOCTOR | – | SQUEEZE | CHKDSK | fsck | ANALYZE/DISK_STRUCTURE |
| free space | `$` (blocks free) | INFO | STAT | DIRECTORY (at the end) | DIR, CHKDSK | df | SHOW DEVICE |
| copy a whole disk | (a program) | DISKCOPY | – | COPY/DEVICE | DISKCOPY | dd | BACKUP |
| mount an image or a volume | MOUNT (0.86) | MOUNT | – | MOUNT | – | mount | MOUNT |
| the drive's status | `@` | – | – | – | – | – | – |

## Programs and the shell

| Does | C64 (drive, imon) | AmigaDOS | CP/M | RT-11 | MS-DOS | Unix | VMS |
| --- | --- | --- | --- | --- | --- | --- | --- |
| run a program | `NAME` | NAME | NAME | RUN NAME (or R) | NAME | name | RUN NAME |
| run a command file | `. NAME`, EXECUTE (CLI) | EXECUTE | SUBMIT | @FILE | NAME (.BAT) | sh file | @FILE |
| the start-up commands | `STARTUP.BAT` (CLI) | S:Startup-Sequence | PROFILE.SUB (3) | STARTS.COM | AUTOEXEC.BAT | .profile | LOGIN.COM |
| where commands are looked for | `C:`, `ACC:`, `APP:` (CLI) | PATH | – | – | PATH | PATH= | SET COMMAND |
| define a command | `ALIAS NAME WHAT` ([COMMANDS.md](COMMANDS.md#alias)) | ALIAS | – | – | DOSKEY (macros) | alias | NAME :== "..." (a symbol) |
| run in the background | – | RUN | – | FRUN | – | name & | SPAWN/NOWAIT |
| a new shell | – | NEWSHELL, NEWCLI | – | – | COMMAND | sh | SPAWN |
| the programs running | TASKS (those suspended) | STATUS | – | – | – | ps | SHOW SYSTEM |
| stop a program | RUN/STOP + RESTORE | CTRL+C, BREAK | CTRL+C | CTRL+C | CTRL+C | CTRL+C, kill | CTRL+Y, STOP |
| send output to a file | (`>FILE`, planned) | > | – | – | > | > | /OUTPUT=, DEFINE SYS$OUTPUT |
| print a line | – | ECHO | – | – | ECHO | echo | WRITE SYS$OUTPUT |
| leave the shell | `X` | ENDCLI | – | – | EXIT | exit | LOGOUT |

## The system

| Does | C64 (drive, imon) | AmigaDOS | CP/M | RT-11 | MS-DOS | Unix | VMS |
| --- | --- | --- | --- | --- | --- | --- | --- |
| help | `?`; `HELP NAME`, `NAME ?` (CLI) | CMD ? (the template) | HELP (3) | HELP | HELP | man | HELP |
| the system and its version | INFO | VERSION | – | SHOW | VER | uname | SHOW SYSTEM |
| free memory | INFO | AVAIL | STAT | SHOW MEMORY | MEM | free | SHOW MEMORY |
| date and time | – | DATE | DATE (3) | DATE, TIME | DATE, TIME | date | SHOW TIME |
| settings (variables) | – | SETENV, SET | – | SET | SET | export | DEFINE, symbols |
| clear the screen | SHIFT + CLR/HOME | – | – | – | CLS | clear | – |
| restart | (RUN/STOP + RESTORE) | (CTRL + both Amiga keys) | CTRL+C (warm start) | BOOT | (CTRL+ALT+DEL) | reboot | REBOOT (SYSMAN) |

## What follows for imon

- **Most of the file and directory rows are drive commands** on the C64: delete, rename, copy on one drive, make and change directories, format, validate. A command set needs only a defined line for each (`DELETE @S:%`), no program.
- **Argument order** differs: CP/M's `REN NEW=OLD` and `PIP NEW=OLD` are the drive's own order; AmigaDOS, RT-11, MS-DOS, Unix and VMS write the old name first, which `%2=%1` turns round.
- **Shortened words**, as in RT-11 and VMS (`DIR`, `REN`), come free with the lookup by a unique start (COMMANDS.md).
- **Programs a set needs** beyond the drive: TYPE (CLI's `T`), COPY between drives (PIP), ASSIGN, MOUNT, ALIAS, INFO, TXED64 and READ exist; perhaps SEARCH and SORT.
- **What no set can give** without more of the core: background programs, several shells, redirection (planned, xdos64).

These tables are from the systems' usual versions and were written from memory: a row may differ in a version not listed. Corrections are welcome.
