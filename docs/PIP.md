# pip, the file tool

pip 0.03 (`cmds/pip.s`, `PIP` in BIN on every disk): the first run64's pip done again ([FROM-RUN64.md](FROM-RUN64.md)), with its name, its `/A` and its `DEST=SRC`. It works on files; [DUP](DUP.md) works on the disk. 4590 bytes, 19 blocks.

| Typed | Does |
| --- | --- |
| `PIP NAME` | prints the file (control codes shown reversed, as run64's pip) |
| `PIP NAME /A` | prints an ASCII file: the lower case set, ASCII to PETSCII |
| `PIP NAME /H` | the bytes, as Supermon's `M`: `.:0801 0B 08 0A 00 9E 32 30 36 .....206`, 8 a line. A PRG's addresses start at its load address, any other file's at 0 |
| `PIP DEST=SRC`, `PIP SRC [TO] DEST` | a copy (run64's order; AmigaDOS's, which CLI's `COPY` gives); `9:` before a name means drive 9; `9:` alone means the same name there |
| `PIP A=B+C+D`, `PIP A=B,C,D`, `PIP B C D A` | B, C and D joined into A, in that order (the user: "A=B+C+D concatenate files B,C and D into A"; CP/M and RT-11 write commas). A takes B's type; a PRG after a PRG loses its load address (two bytes), so PRGs join as one program; SEQ and USR join byte for byte. The sources on one drive |
| `PIP 9:=A,B`, `PIP A B 9:` | several sources to a drive: each copied by itself (RT-11's `/X`) |
| `PIP SRC DEST /V` | verify: the copy read back (LOAD's VERIFY) and compared with the buffer; `VERIFIED`, or `?VERIFY ERROR` and the copy scratched. Only for a copy that fits in the buffer (`?TOO BIG FOR /V` else) |
| `PIP SRC DEST /F` | force (the user: "you can add a switch /f to pip and dup to suppress questions and force things"): a file of DEST's name is scratched first, then written (as `@:` would, without its trouble); without `/F` the drive's `63,FILE EXISTS` ends the copy. It covers only that: pip asks nothing else |
| `PIP 9:=*.R64` | `*` and `?` in SRC copy every file they match (PRG, SEQ, USR), to a drive only |
| `PIP $ [9:][PATTERN]` | the directory, with the fake folders as Bench shows them: first the files in no folder, then each folder's line (`TEXTS DIR`) with its files under it, indented |
| `PIP $ TEXTS/` | that folder's files alone |
| `/L` with `$` | each PRG's load address and machine (`$0801 C64`, `$1C01 C128`, `common/loadaddr.inc`; the user: "pip can also show load address") |
| `/B` with `$` | reads each file through for its true size in bytes, and shows `/L`'s too |
| `PIP` | a loop at `PIP>`: one command a line. RETURN on an empty line ends it ([DUP.md](DUP.md#its-prompt)) |

`/A` swaps the cases, LF and CR, and `\ _ { | }` with run64's PETSCII for them, both ways. So the same switch on a copy turns an ASCII file into PETSCII, or PETSCII into ASCII (PETSCII's shifted capitals become ASCII capitals). A `+` or `,` in a name splits it; a quoted name (`"A+B"`) is not split.

**Help**: `PIP.MD` in HELP, opened by CLI's `HELP PIP` or `PIP /?` (CLI 0.19, [CLI.md](CLI.md#help): CLI's, no code in pip; at `PIP>` there is none).

**From CLI**: `COPY A B` is `*:PIP A B` (CLI.APP). `DIR` stays the built-in `$`. A `/` and a letter after it (`DIR /B`, `DIR TEXTS/ /L`, `$/L`) makes CLI 0.18 run `*:PIP $8: ...` with its current drive (`dir_pip`, amon.inc; CLI is 135 bytes longer). pip itself uses the drive it was loaded from (the rule), so with CLI on another drive, copies need the drive written: `COPY 9:A 9:B`.

## The copy's buffer

The user: "then it can be upgraded to buffer data it is copying in memory so that it goes faster", "drive doesn't have to seek so much". A copy reads as much of the source as fits into memory, then writes it all, and again for what is left: a file that fits is one read and one write, so a copy on one drive moves the head between the two files once, and a copy across drives changes the bus between them once.

- **Where**: from the page after the directory's table to $BFFF, BASIC's ROM switched out while pip copies (pip calls no BASIC; the KERNAL and the I/O stay in) and back when the command ends, however it ends. pip's code and variables end at $1B76, the table starts at $1C00 (`cmds/pip.cfg`), so a single file has $1D00-$BFFF: **41.75 KB, 164 blocks** (0.02: 15.5 KB at $6200-$9FFF, 61 blocks). A wildcard copy's table is a page per 8 files, taken from the buffer. Nothing lives under BASIC's ROM between programs yet; when the core keeps its lists there ([XDOS.md](XDOS.md#where-the-lists-would-live-and-why-under-basics-rom)), pip's buffer stops at $9FFF.
- **Reading**: a file that fits (its blocks from the directory, 254 bytes each) is **LOADed** into the buffer: with JiffyDOS, LOAD is 5 to 11 times faster than reading byte by byte ([SPEED.md](SPEED.md#loading-a-whole-file-load)). LOAD keeps a file's first two bytes as its load address, so pip reads those two itself (OPEN, two CHRINs, CLOSE) and LOADs the rest to the buffer + 2 (secondary address 0, any type: `NAME,S` loads a SEQ). That costs a second open of the file, about a second on a stock drive. A file bigger than the buffer, one not closed (`*`), or a copy with `/A` is read with CHRIN, a buffer at a time; RUN/STOP is looked at once a page.
- **Writing**: CHROUT from the buffer. SAVE would write the buffer's address as the first two bytes, and it is no faster than CHROUT (JiffyDOS too: 511 against 519 bytes a second on the U64's 1581). After each buffer the destination's error channel is read: a full disk ends the copy there.
- **Errors leave no half file**: the destination is scratched when the copy stops for any reason (an error of the drive, `72,DISK FULL`, RUN/STOP, a failed verify); a write-protected disk answers `26,WRITE PROTECT ON` at the open, before anything is written.

**Measured** (VICE 3.10, true drives, stock ROMs, PAL, the emulated time from VICE's stopwatch in cycles; a 40-block PRG, 10,000 bytes):

| Copy | pip 0.02 | pip 0.03 |
| --- | --- | --- |
| 1541 8 to 1541 9 | 58.3 s | 58.2 s |
| 1541 8 to 8 | 58.8 s | 58.0 s |
| 1581 8 to 1581 9 | 35.8 s | @@ |
| 1581 8 to 8 | 37.8 s | @@ |
| 1581, 60,000 bytes (237 blocks) 8 to 9 | 206.0 s | @@ |

With the stock KERNAL a 40-block file already fitted 0.02's buffer, and LOAD reads at CHRIN's speed: the same time, the second open paid for by LOAD's quicker loop. The gain is for JiffyDOS (the user's machine), where the reading part of a copy should drop to a fifth or less: to measure on the U64. The jiffy clock is no use for timing disk work: the KERNAL's serial routines read CIA 1's interrupt register and lose its ticks (it counted 20 s for a 58 s copy).

## Beside CP/M and RT-11

The user: "also look what CP/M and RT11 pip do and what we might be missing". As I recall them:

| | CP/M PIP | RT-11 PIP | pip |
| --- | --- | --- | --- |
| copy, `DEST=SRC`, wildcards | `B:=A:*.COM` | `*OUT=IN` | yes (`9:=*.R64`) |
| several sources | joined (commas) | joined; `/X` each separately | joined (`+` or `,`) to a file; each separately to a drive |
| verify | `[V]` | | `/V` |
| replace | `[W]` write over read-only | | `/F` |
| ASCII, binary | `[U]` `[L]` case; `[O]` object | `/A` ASCII, `/I` image, `/B` binary | `/A`; else bytes as they are |
| devices: `CON:`, `LST:`, `PRN:`, `NUL:` | `PIP LST:=F` prints, `PIP F=CON:` types into a file until ^Z | devices as volumes | not yet: `4:` the printer as DEST, the keyboard as SRC (an empty line ends it): cheap, worth it |
| line numbers, tabs, form feeds, page eject | `[N]`, `[T]`, `[F]`, `[P]` | | not yet: `/N` cheap, worth it; the others not |
| a part of a file | `[Q...^Z]` stop at, `[S...^Z]` start at a string | | not yet: worth it for pulling a part out of a text |
| confirm each | `[C]` (CP/M 3) | `/Q` | not yet: `/Q`, cheap, worth it with wildcards |
| hex check, system files, user area, archive bit | `[H]`, `[R]`, `[G]`, `[A]` | `/Y` system files | none (no such things on a CBM disk) |
| delete, rename | (ERA, REN) | `/D`, `/R` | not yet (the drive's `S:` and `R:` commands, CLI's) |
| today's files, ignore errors, swap volumes on one drive | | `/C`, `/G`, `/W` | not: no dates on a CBM disk; `/W` maybe for a one-drive machine |
| an interactive prompt | `*` | `*` | `PIP>` |
| listing, squeeze, boot | (DIR, STAT) | DIR, DUP | `$` here; DUP the disk |

**Not yet**: copying REL files, the separators (DEL entries), or real directories' paths (`//BIN/:`); a name longer than 16 characters; joining sources from several drives (`?SOURCES ON ONE DRIVE`); `/V` for a copy bigger than the buffer; the devices and switches marked above. A listing's line stops at 39 columns, so a long machine name is cut (`VIC/264` in a folder with `/B`).

Its prompt, the command channel's answer and the text out are shared with DUP: `common/repl.inc`, `common/dosch.inc`, `common/textout.inc` (unchanged by 0.03). How it reads the directory (TALK, ACPTR, as CLI's `$`: right on a U64 in turbo mode), the separators (`common/fakedir.inc`), the error channel after every open (an error of 20 or more is shown and ends the command), RUN/STOP (`STOPPED`) and SPACE (`common/more.inc`), 24-bit byte counts: as 0.02.
