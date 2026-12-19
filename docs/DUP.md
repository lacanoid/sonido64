# DUP, the disk tool

DUP 0.04 (`cmds/dup.s`, `DUP` in BIN on the .d81 and the CLI disk; not on the .d64, which has no block for it): the disk's directory and blocks, as [pip](PIP.md) works on files. Named after RT-11's Device Utility Program, PIP's companion there (the user, 2026-12-13: "call the disk tool DUP"). 6494 bytes, 26 blocks.

## What it does

The verbs (the user, 2026-12-13: "verb names for dup are ok"):

| Typed | Does | Writes |
| --- | --- | --- |
| `DUP` | its prompt, a verb a line (below) | - |
| `DUP INFO` | the disk's name and ID, its kind (1541, 1571, 1581) and DOS, blocks free, directory blocks, entries free | no |
| `DUP CHECK` | follows the directory's chain (on its track, no loop, not too long), each directory block used in the BAM, no two entries on the same first block | no |
| `DUP BLOCK T S` | a block in hex and characters, 8 bytes a line, as pip's `/H` (decimal or `$hex`) | no |
| `DUP SORT [/N /T /S /A]` | sorted by name (the default), type or size inside each fake folder, the folders kept in their order; `/A` the folders too, by their labels (those without one last) | the directory |
| `DUP MOVE PAT TO FOLDER` | the entries moved to the end of that folder; `BEFORE NAME` or `AFTER NAME` in place of `TO` | the directory |
| `DUP FOLDER NAME [AFTER OTHER]` | a new separator (`----NAME----`, 8 letters at most, else `--NAME--`, 12), DEL, 0 blocks, in an empty entry | the directory |
| `DUP TYPE PAT PRG\|SEQ\|USR` | the file type (not REL, not DEL) | the entries |
| `DUP LOCK PAT`, `UNLOCK PAT` | the type byte's lock bit (`<` in a listing) | the entries |
| `DUP LABEL "NAME,ID"` | the disk renamed (the header block); `NAME` alone keeps the ID | the header |
| `DUP NEW "NAME,ID"` | formats the disk (`N0:`) | the disk |
| `DUP VALIDATE` | the drive's `V0`; never run by DUP itself | the BAM |
| `DUP INIT` | `I0` | no |
| `DUP SCRATCH PAT` | `S0:PAT` | the directory |
| `DUP RENAME OLD [TO] NEW` | `R0:NEW=OLD` | one entry |
| `DUP DRIVE` | `UI`: the drive's DOS in its answer (`73,CBM DOS V2.6 1541`); the drive is reset | no |
| `DUP @[CMD]` | the drive's answer, or the command sent and its answer (one starting with `N`, `S`, `R`, `C`, `V` or `B` asked) | as the command |

`9:` before a word, or alone, means drive 9 (`DUP INFO 9:`, `DUP TYPE 9:NOTES SEQ`, `DUP @9:I0`); else DUP's own drive. `PAT` takes `*` and `?` as the DOS's do; a folder is named by its label (`TO GAMES`). **Every verb that writes asks first** (0.04; the user: "PIP,DUP,INFO/SYSINFO ok"), naming the drive and the disk as read from its header, as [DISKUTIL.md](DISKUTIL.md#safety) does: `SORT DRIVE 9, "OLD NAME" T9? (Y/N)` (NEW says `FORMAT`). Y goes on, any other key (RUN/STOP too) says `CANCELLED` and nothing is written. SORT, MOVE, FOLDER, TYPE, LOCK and UNLOCK ask before their first block is written (`NO CHANGE`: not asked); 0.03 asked only NEW, VALIDATE, SCRATCH and `@N`/`@S`. INFO, CHECK, BLOCK, INIT and DRIVE write nothing and ask nothing. (0.03 sent its own `U1` in place of an asked `@N...` or `@S...`: fixed.) **`/F` (force) on any verb asks nothing** (the user: "you can add a switch /f to pip and dup to suppress questions and force things").

**From CLI**: `FORMAT` runs `*:DUP NEW %`, `RELABEL` `*:DUP LABEL %`, `VALIDATE` `*:DUP VALIDATE %` (CLI.APP, CLI 0.19), as COPY runs pip. DUP uses the drive it came from, so with CLI on another drive the drive is written: `FORMAT 9: "NAME,ID"`.

## Its prompt

With a verb, DUP does it and ends. Without one it **loops** (the user, 2026-12-13: "dup and pip should run in REPL loops which end on empty input line (enter)"): `DUP>`, a line, the verb, its result or the drive's error, and again; an empty line ends it. pip does the same at `PIP>` (both from `common/repl.inc`).

## How it works

- **The kind** from the header: 40,0 with `D` a 1581, else 18,0 with `A` a 1541 (a 1571 when its double-sided flag is set and 53,0 reads). The BAM: 18,0 (and 53,0), or 40,1 and 40,2.
- **The directory read** by `U1` through a `#` channel, each block straight into a page of ENT ($3B00, 37 pages at most): the 8 entries of a block in place, the links kept aside. A verb that needs it reads it again (no cache between lines yet).
- **The new order** is a list of entry pointers (ORD): a sort is an insertion sort of the pointers in each group; MOVE builds a second list with the marked entries at their place. The used entries first, the empty ones after; the chain's links as they were, no file's data moved.
- **Written back** by `B-P` and `U2`, only the blocks whose entries changed, each read again and compared (`?VERIFY FAILED T S`), then `I0`. RUN/STOP is not looked at while it writes.
- **Errors**: the error channel after every command; an error is shown as the drive gives it (`26,WRITE PROTECT ON,18,00`) and the verb ends. No drive: `?NO DRIVE`. A disk that is none of the three: `?NOT A 1541, 1571 OR 1581 DISK`.
- Shared with pip: `common/repl.inc`, `common/dosch.inc` (the command channel, its answer), `common/textout.inc` (out, msg, hex2, 24-bit decimal), `common/more.inc`, `common/fakedir.inc`, `common/args.inc`. Zero page: BASIC's temporaries $22-$29 and its floating point scratch $57-$5C; no BASIC ROM routine.

## Help

`DUP.MD` in HELP (`data/help/dup.md`), opened by CLI's `HELP DUP` or `DUP /?` (CLI 0.19, [CLI.md](CLI.md#help)): CLI's, no code in DUP.

## Not yet

- **EDIT**, the directory as a list to move about in (text and keys only, as imon: the user, "dup list like imon, keys only").
- **The copy of the directory first** (to the REU or `DUP.UNDO`) and `DUP UNDO`, against a write stopped half way.
- **Copying a whole disk** (the user: "dup: format yes, diskcopy later"). A draft exists (U1/U2 between two drives, the blocks the BAM uses).
- A new directory block for FOLDER when no entry is empty (now `?DIRECTORY FULL`); Bench running `DUP MOVE`; GEOS disks and the 1581's partitions are not refused yet, REL files' side sectors are never touched.
