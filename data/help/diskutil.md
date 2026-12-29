# DISKUTIL

DISK UTILITY: the drives and their disks in a window, with the mouse, the keys or a joystick ([DUP](DUP.MD) is the command).

- left: drives 8-11 and their kinds
- right: the chosen disk, free and used blocks, its boot block, a map of the BAM

## Keys

- CRSR up and down, or 8 9 0 1: the drive
- D or RETURN: DIR, the directory window
- A: FIRST AID, a check; nothing is written
- L: LABEL (NAME,ID)
- F: FORMAT (NAME,ID; NAME alone: QUICK, the directory only)
- U: UNDO, the directory as before the last change
- V: VALIDATE, the drive makes the BAM again
- B: BOOTBLOCK, the disk starts by itself on a C128, or on a C64 with KICK64: its first program. M the machine, L the look, W writes it; one that is there can be removed
- P: PROFILE, which commands the drive knows (M tries more, S saves)
- R: asked again (a disk was changed)
- SHIFT RETURN or the right button: the menu
- Q, RUN/STOP or C= Q: quit

## DIR

- M: MOVE, then CRSR and RETURN; or drag
- S SORT, T TYPE, L LOCK, R RENAME, F a new FOLDER
- W: WRITE the changes. Nothing is written before
- C: SCRATCH, at once, asked
- B: BOOTBLOCK that starts the chosen program
- SPACE closes a folder; RETURN goes into one on a big drive
- P: a drive's partitions
- The left arrow: back

Every write is asked first and names the drive and the disk. Changes to a directory need an REU and xdos64, which keep the undo copy (`DUP UNDO` takes it too).

[All the help](HELP.MD)
