# DUP, the disk tool (a design)

**Proposed 2026-12-13, for review** (the user: "propose a design for dup"). DUP works on a disk's directory and sectors; pip works on files ([ROADMAP.md](ROADMAP.md)). Named after RT-11's Device Utility Program, PIP's companion there. In BIN, a command with arguments like any other ([SHELL.md](SHELL.md)).

## What it does

The verbs: agreed (the user, 2026-12-13: "verb names for dup are ok").

| Verb | Does | Writes |
| --- | --- | --- |
| `DUP` | its prompt, a verb a line (below) | - |
| `EDIT` | the directory as a list to move about in (below) | on W |
| `DUP INFO` | the disk's name and ID, the drive's DOS, free blocks, directory blocks used and entries free | no |
| `DUP SORT [/N /T /S /A]` | sorts by name (the default), type or size; inside each fake folder, the folders kept in their order (`/A`: all, the folders too) | the directory |
| `DUP MOVE "NAME" TO "FOLDER"` | the entry moved to the end of that folder; `BEFORE "OTHER"` or `AFTER "OTHER"` in place of `TO` | the directory |
| `DUP FOLDER "NAME" [AFTER "OTHER"]` | a new separator (`----NAME----`, DEL, 0 blocks) | the directory, the BAM |
| `DUP TYPE "NAME" PRG\|SEQ\|USR` | changes the file type (not REL, not DEL) | one entry |
| `DUP LOCK "NAME"`, `UNLOCK` | the type byte's lock bit (`<` in a listing) | one entry |
| `DUP LABEL "NAME,ID"` | renames the disk (the header block) | the header |
| `DUP CHECK` | follows the directory's chain and counts the entries: no loops, no entry twice, the BAM marks the directory's blocks used | no |
| `DUP BLOCK T S` | a block in hex and characters, 8 bytes a line, as pip's hex mode shows a file's bytes | no |

Its verbs and switches are read through the typed arguments (queued before pip: "pip and dup might use them"). Wildcards (`*`, `?`) choose several entries, as the DOS's do. Bench runs `DUP MOVE` when a file is put into a folder, the way it runs PREFS, and reads the directory again when DUP returns.

## Its prompt

With a verb, DUP does it and ends (`DUP SORT` from the shell). Without one, it **loops** (a REPL, as RT-11's DUP and PIP at their `*`; the user, 2026-12-13: "dup and pip should run in REPL loops which end on empty input line (enter)"): it prints `DUP>`, reads a line, does the verb, prints the result or the drive's error, and asks again; **an empty line (RETURN alone) ends it**, back to the shell. The disk is read again only when a verb changed it or the drive's disk changed. pip does the same at `PIP>`.

## The list (EDIT)

Text and keys only, as imon (the user, 2026-12-13: "dup list like imon, keys only"): the ROM font, no mouse, no buttons.

The directory one entry a line, the fake folders as headings with their files under them, as Bench shows them. CRSR up and down choose, **SPACE** marks, **+**/**−** move the marked entries up or down, **F** puts them into a folder (a list of the folders), **S** sorts, **N** a new folder, **T** the type, **L** lock, **W** writes, **←** leaves (asking SAVE CHANGES? if anything changed, as PREFS does). Nothing reaches the disk before W.

## How it works

- **The directory read once:** the chain from the first directory block (1541 and 1571: track 18 sector 1; 1581: track 40 sector 3), each block by `U1` into memory, its track and sector noted. The 1541's 18 blocks are 4.5 KB; the 1581's 37 are 9.3 KB, in the TPA after DUP's code. The drive's type comes from its DOS string (`UI` or `M-R`), later from its driver ([XDOS.md](XDOS.md#planned)).
- **The new order** is a list of entry numbers; the 30-byte entries are copied into the same blocks in that order. The empty entries go to the end, and the chain's links stay as they are. No file's data moves, so it is quick.
- **Written back** by `B-P` and `U2`, block by block in the chain's order, then `I0`, so the drive drops what it remembers of the old directory. A 1541 needs about 0.1 s a block (to measure); RUN/STOP is off while it writes.
- **A new folder:** an entry in a free slot (or a new directory block: the DOS's own allocation, by opening an empty file, then its type and BAM fixed as `tools/dirsep.py` does).
- **After writing:** it reads the blocks again and compares them, and says so if anything differs.

## What can go wrong

- **Stopped mid-write** (a reset, the power): the blocks written have the new order and the others the old, so an entry can be in two places or none. Two entries for one file are the danger: scratching one frees the other's blocks. So DUP writes a copy of the directory first, to the REU when there is one, else to a file `DUP.UNDO` on the same disk, and `DUP UNDO` puts it back; `DUP CHECK` finds the doubles.
- **Write-protected disk:** the drive's `26`, shown, nothing changed.
- **Not touched:** REL files' side sectors, the 1581's partitions (CBM entries are moved as entries, never entered), GEOS disks (their VLIR entries are refused by MOVE and SORT).

## Size and where it lives

About 3 KB of code plus the directory (4.5-9.3 KB), in the TPA; a command in BIN, loaded only when used ("so that they stay external if not needed", the user). It shares the directory reading and the fake folders with pip's DIR (one include) and `U1`/`U2` with the planned device drivers.

## Help

`DUP.MD` in HELP (`data/help/dup.md`), opened by CLI's `HELP DUP` or `DUP /?` (CLI 0.19, [CLI.md](CLI.md#help)): CLI's, no code in DUP. Written from this design and DUP 0.01's verbs as it was being built; to check against DUP when merged (the verb names, NEW for formatting, `/F`, `DUP>`).

## Open questions

- Formatting a disk (`N`) and copying a whole disk: DUP's or not yet.
