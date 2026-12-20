# DISKUTIL

DISK UTILITY: the drives and their disks in a window, with the mouse or the keys ([DUP](DUP.MD) is the command).

- left: drives 8-11, each one's kind (1541, 1571, 1581, SD2IEC, CMD, ULT)
- right: the chosen disk: its name and ID, DOS, blocks free and used, the directory, its C128 boot block (BOOT: RUN64, C128 or NONE), a map of the BAM a cell a track

## Keys

- CRSR up and down, or 8 9 0 1: the drive
- I: INFO, the disk read again
- A: FIRST AID, DUP CHECK's tests; nothing is written
- L: LABEL, a new name (NAME,ID)
- F: FORMAT (NAME,ID formats; NAME alone clears the directory)
- R: the drives asked again (a disk was changed)
- SHIFT RETURN or the right button: the menu
- Q, RUN/STOP or C= Q: back to the shell

LABEL and FORMAT ask first, naming the drive and the disk (FORMAT twice): Y goes on, any other key cancels. With an REU (and xdos64) the directory's track is kept first: `DUP UNDO` puts it back.

[All the help](HELP.MD)
