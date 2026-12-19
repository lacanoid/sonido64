# pip, the file tool

pip 0.06 (`cmds/pip.s`, `PIP` in BIN on every disk): the first run64's pip done again ([FROM-RUN64.md](FROM-RUN64.md)), with its name, its `/A` and its `DEST=SRC`. It works on files; [DUP](DUP.md) works on the disk. 5051 bytes, 20 blocks.

| Typed | Does |
| --- | --- |
| `PIP NAME` | prints the file (control codes shown reversed, as run64's pip) |
| `PIP NAME /A` | prints an ASCII file: the lower case set, ASCII to PETSCII |
| `PIP NAME /H` | the bytes, as Supermon's `M`: `.:0801 0B 08 0A 00 9E 32 30 36 .....206`, 8 a line. A PRG's addresses start at its load address, any other file's at 0 |
| `PIP DEST=SRC`, `PIP SRC [TO] DEST` | a copy (run64's order; AmigaDOS's, which CLI's `COPY` gives); `9:` before a name means drive 9; `9:` alone means the same name there |
| `PIP A=B+C+D`, `PIP A=B,C,D`, `PIP B C D A` | B, C and D joined into A, in that order (the user: "A=B+C+D concatenate files B,C and D into A"; CP/M and RT-11 write commas). A takes B's type; a PRG after a PRG loses its load address (two bytes), so PRGs join as one program; SEQ and USR join byte for byte. The sources on one drive |
| `PIP 9:=A,B`, `PIP A B 9:` | several sources to a drive: each copied by itself (RT-11's `/X`) |
| `PIP SRC DEST /V` | verify: the copy read back (LOAD's VERIFY) and compared with the buffer; `VERIFIED`, or `?VERIFY ERROR` and the copy scratched. Only for a copy that fits in the buffer (`?TOO BIG FOR /V` else) |
| `PIP SRC DEST /F` | force (the user: "you can add a switch /f to pip and dup to suppress questions and force things"): a file of DEST's name is scratched first, then written (as `@:` would, without its trouble); without `/F` the drive's `63,FILE EXISTS` ends the copy. It covers only that (`/Q` asks) |
| `PIP 9:=*.R64 /Q` | each file asked first, `COPY NAME? (Y/N/A/Q)` (0.06; CP/M's `[C]`, RT-11's `/Q`): Y copies it, N skips it, A copies it and the rest unasked, Q or RUN/STOP stops (`STOPPED`); other keys wait. One key, no RETURN; A so that 40 files need not be 40 answers, Q to get out of a wrong start (the user: "PIP,DUP,INFO/SYSINFO ok"). On every copy to a drive, a wildcard's or several sources' (not a join); CLI's `COPY` passes it (`COPY *.R64 9: /Q`) |
| `PIP 9:=*.R64` | `*` and `?` in SRC copy every file they match (PRG, SEQ, USR), to a drive only. pip matches the names itself (`*` any characters, `?` one): a 1541 takes nothing after a `*`, so `$:*.MD` gives every file (0.02 copied them all) |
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

- **Where**: from the page after the directory's table to $BFFF, BASIC's ROM switched out while pip copies (pip calls no BASIC; the KERNAL and the I/O stay in) and back when the command ends, however it ends. pip's code and variables end at $1D4B, the table starts at $1E00 (`cmds/pip.cfg`), so a single file has $1F00-$BFFF: **41.25 KB, 165 pages** (0.05: 166; `/Q` took the page) (0.02: 15.5 KB at $6200-$9FFF, 61 blocks). A wildcard copy's table is a page per 8 files, taken from the buffer. Nothing lives under BASIC's ROM between programs yet; when the core keeps its lists there ([XDOS.md](XDOS.md#where-the-lists-would-live-and-why-under-basics-rom)), pip's buffer stops at $9FFF.
- **Reading**: CHRIN, a buffer at a time; RUN/STOP looked at once a page. **With JiffyDOS** (its name in the KERNAL, found as `common/detect.inc` finds it) a file that fits (its blocks from the directory) is **LOADed** instead: there LOAD is 5 to 11 times faster than reading byte by byte ([SPEED.md](SPEED.md#loading-a-whole-file-load)). LOAD keeps a file's first two bytes as its load address, so pip reads those two itself (OPEN, two CHRINs, CLOSE) and LOADs the rest to the buffer + 2 (secondary address 0, any type: `NAME,S` loads a SEQ). That second open costs 1-2 s, which a stock KERNAL's LOAD (no faster than CHRIN) never pays back: so without JiffyDOS, no LOAD. Not LOADed: a file bigger than what is left of the buffer, one not closed (`*`), a copy with `/A`.
- **One byte**: a CBM drive sends a block holding a single byte as four, `X 00 02 X` (the byte, the block's link, the byte; the DOS's empty file is such a block, a CR: dumped from the 1581 image). pip 0.02 copied the four; 0.03 takes a one-block file read so as the one byte, and `/V` allows for it.
- **Writing**: CHROUT from the buffer. SAVE would write the buffer's address as the first two bytes, and it is no faster than CHROUT (JiffyDOS too: 511 against 519 bytes a second on the U64's 1581). After each buffer the destination's error channel is read: a full disk ends the copy there.
- **Errors leave no half file**: the destination is scratched when the copy stops for any reason (an error of the drive, `72,DISK FULL`, RUN/STOP, a failed verify); a write-protected disk answers `26,WRITE PROTECT ON` at the open, before anything is written. After a full disk the 1541's DOS keeps the scratched file's blocks (0 blocks free, none listed; checked in VICE), so pip says `?BLOCKS LOST: DUP VALIDATE` ([DUP.md](DUP.md)); reading the free blocks first would cost every copy a directory read.

**Measured** (VICE 3.10, true drives, stock ROMs, PAL; the emulated time from VICE's stopwatch in cycles, warp off; a 40-block PRG of 10,000 bytes, two runs on the 1541):

| Copy | pip 0.02 | pip 0.03 |
| --- | --- | --- |
| 1541 8 to 1541 9 | 58.1, 58.1 s | 57.7, 57.8 s |
| 1541 8 to 8 | 58.2, 58.2 s | 58.2, 57.9 s |
| 1581 8 to 1581 9 | 35.8 s | 35.1 s |
| 1581 8 to 8 | 37.7 s | 36.4 s |
| 1581, 60,000 bytes (237 blocks) 8 to 9 (warp: to a second) | 206.0 s | 199.8 s |

Without JiffyDOS the bus is nearly all of it: reading 10,000 bytes at the 1541's 381 bytes a second ([SPEED.md](SPEED.md#disks-the-serial-bus)) is 26 s, writing them at about 325 is 31 s, together 57 of the 58 s; the opens and `$:NAME` take the rest. The head moves little either way: 0.02's 15.5 KB already held the whole file, so it too read it all and then wrote it all, a move between the two files once. Seeks would count if the files alternated every block (a move of a few tracks and half a turn, 0.1-0.2 s, 80 times: 8-16 s), which neither does; VICE's true drive turns the disk and steps the head as the real one does, so it hides nothing. What 0.03 saves on a stock machine is the buffer changes of a long file (the 237 blocks: 4 pieces in 0.02, 2 in 0.03) and a little CPU time a byte. With JiffyDOS, the reading half of a copy should drop to a fifth or less: to measure on the U64. The jiffy clock is no use for timing disk work: the KERNAL's serial routines read CIA 1's interrupt register and lose its ticks (it counted 20 s for a 58 s copy).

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
| confirm each | `[C]` (CP/M 3) | `/Q` | `/Q` (0.06, 104 bytes) |
| hex check, system files, user area, archive bit | `[H]`, `[R]`, `[G]`, `[A]` | `/Y` system files | none (no such things on a CBM disk) |
| delete, rename | (ERA, REN) | `/D`, `/R` | not yet (the drive's `S:` and `R:` commands, CLI's) |
| today's files, ignore errors, swap volumes on one drive | | `/C`, `/G`, `/W` | not: no dates on a CBM disk; `/W` maybe for a one-drive machine |
| an interactive prompt | `*` | `*` | `PIP>` |
| listing, squeeze, boot | (DIR, STAT) | DIR, DUP | `$` here; DUP the disk |

**Not yet**: copying REL files, the separators (DEL entries), or real directories' paths (`//BIN/:`); a name longer than 16 characters; joining sources from several drives (`?SOURCES ON ONE DRIVE`); `/V` for a copy bigger than the buffer; the devices and switches marked above. A listing's line stops at 39 columns, so a long machine name is cut (`VIC/264` in a folder with `/B`).

Its prompt, the command channel's answer and the text out are shared with DUP: `common/repl.inc`, `common/dosch.inc`, `common/textout.inc` (unchanged by 0.03). How it reads the directory (TALK, ACPTR, as CLI's `$`: right on a U64 in turbo mode), the separators (`common/fakedir.inc`), the error channel after every open (an error of 20 or more is shown and ends the command), RUN/STOP (`STOPPED`) and SPACE (`common/more.inc`), 24-bit byte counts: as 0.02.
