# pip, the file tool

pip 0.02 (`cmds/pip.s`, `PIP` in BIN on every disk): the first run64's pip done again ([FROM-RUN64.md](FROM-RUN64.md)), with its name, its `/A` and its `DEST=SRC`. It works on files; [DUP](DUP.md) works on the disk. 3682 bytes, 15 blocks.

| Typed | Does |
| --- | --- |
| `PIP NAME` | prints the file (control codes shown reversed, as run64's pip) |
| `PIP NAME /A` | prints an ASCII file: the lower case set, ASCII to PETSCII |
| `PIP NAME /H` | the bytes, as Supermon's `M`: `.:0801 0B 08 0A 00 9E 32 30 36 .....206`, 8 a line. A PRG's addresses start at its load address, any other file's at 0 |
| `PIP DEST=SRC`, `PIP SRC [TO] DEST` | a copy (run64's order; AmigaDOS's, which CLI's `COPY` gives); `9:` before a name means drive 9; `9:` alone means the same name there |
| `PIP SRC DEST /F` | force (the user: "you can add a switch /f to pip and dup to suppress questions and force things"): a file of DEST's name is scratched first, then written (as `@:` would, without its trouble); without `/F` the drive's `63,FILE EXISTS` ends the copy, as before. It covers only that: pip asks nothing else |
| `PIP 9:=*.R64` | `*` and `?` in SRC copy every file they match (PRG, SEQ, USR), to a drive only |
| `PIP $ [9:][PATTERN]` | the directory, with the fake folders as Bench shows them: first the files in no folder, then each folder's line (`TEXTS DIR`) with its files under it, indented |
| `PIP $ TEXTS/` | that folder's files alone |
| `/L` with `$` | each PRG's load address and machine (`$0801 C64`, `$1C01 C128`, `common/loadaddr.inc`; the user: "pip can also show load address") |
| `/B` with `$` | reads each file through for its true size in bytes, and shows `/L`'s too |
| `PIP` | a loop at `PIP>`: one command a line. RETURN on an empty line ends it ([DUP.md](DUP.md#its-prompt)) |

`/A` swaps the cases, LF and CR, and `\ _ { | }` with run64's PETSCII for them, both ways. So the same switch on a copy turns an ASCII file into PETSCII, or PETSCII into ASCII (PETSCII's shifted capitals become ASCII capitals).

**Help**: `PIP.MD` in HELP, opened by CLI's `HELP PIP` or `PIP /?` (CLI 0.19, [CLI.md](CLI.md#help): CLI's, no code in pip; at `PIP>` there is none).

**From CLI**: `COPY A B` is `*:PIP A B` (CLI.APP). `DIR` stays the built-in `$`. A `/` and a letter after it (`DIR /B`, `DIR TEXTS/ /L`, `$/L`) makes CLI 0.18 run `*:PIP $8: ...` with its current drive (`dir_pip`, amon.inc; CLI is 135 bytes longer). pip itself uses the drive it was loaded from (the rule), so with CLI on another drive, copies need the drive written: `COPY 9:A 9:B`.

**How**: the directory is read on the bus as CLI's `$` reads it (TALK, ACPTR; this way is right on a U64 in turbo mode) into a table of 32-byte entries at $3000 (400 of them). The separators are found with `common/fakedir.inc`. Each copy first reads `$:SRC`, for the names and the types; it then reads 15.5 KB at a time into $6200-$9FFF and writes that out, so a copy across drives changes the bus between them rarely. The drive's error channel is read after every open and after each directory: an error of 20 or more is shown and the command ends. RUN/STOP breaks a listing, a print, a dump or a copy (`STOPPED`): the half-written file is closed and scratched. SPACE pauses the output (`common/more.inc`). Byte sizes need 24 bits (a 1581 file can be up to 800 KB), so pip prints numbers with its own 24-bit loop, not `decimal.inc`'s 16-bit dec16.

Its prompt, the command channel's answer and the text out are shared with DUP: `common/repl.inc`, `common/dosch.inc`, `common/textout.inc` (pip 0.01's code moved there unchanged).

**Not yet**: copying REL files, the separators (DEL entries), or real directories' paths (`//BIN/:`); a name longer than 16 characters. A listing's line stops at 39 columns, so a long machine name is cut (`VIC/264` in a folder with `/B`).
