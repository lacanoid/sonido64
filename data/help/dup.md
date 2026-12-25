# DUP

The disk tool: the directory and the blocks ([PIP](PIP.MD) does files).

- `DUP INFO` name, DOS, blocks free
- `DUP CHECK` the directory and BAM
- `DUP BLOCK 18 1` a block in hex
- `DUP SORT` by name, `/T` type, `/S` size
- `DUP MOVE A TO FOLDER` (`BEFORE B`)
- `DUP FOLDER NAME` a new folder
- `DUP TYPE A SEQ`, `LOCK A`, `UNLOCK A`
- `DUP LABEL "NAME,ID"` renames the disk
- `DUP NEW "NAME,ID"` formats it
- `VALIDATE`, `INIT`, `SCRATCH`, `RENAME`
- `DUP DRIVE` its DOS, `DUP @CMD`
- `DUP UNDO` the directory as before the last write (an REU)
- `DUP` alone: `DUP>`, a verb a line; `9:` alone: on to drive 9

`9:` another drive. Every verb that writes asks first, Y or N (RUN/STOP: N); `/F` does it without asking. Copying a disk: later. In CLI: `FORMAT`, `RELABEL`, `VALIDATE` run DUP.

[All the help](HELP.MD)
