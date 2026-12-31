# BOOT

A program or a whole disk started on a freshly reset machine, as Bench's B: for games and programs that want the C64 empty. The shell does not come back by itself.

- `BOOT NAME` the program NAME: a reset, then it is loaded and run
- `BOOT GAME.D64` a disk image: put in drive 8, then its first program is loaded and run. On an Ultimate from its own drive (10, say), or in drive 8 on an sd2iec
- `BOOT` the disk in drive 8; `BOOT 9:` or `BOOT /D9` the one in drive 9
- `BOOT NAME /D9` or `BOOT 9:NAME` from drive 9
- `BOOT M:NAME` by an assign (ASSIGN)
- `BOOT /F` run64 itself, all of it loaded again: for when something odd stays after a reset, or after an update

## /F, a fresh start

run64 keeps its shells, programs just used, the assigns and the clipboard in the REU, and they last through a reset. `/F` drops these. **Lost**: the clipboard, and assigns not saved (`ASSIGN /S` saves them). **Kept**: suspended programs, and all that other programs have in the REU. With no REU it is a plain start. `/F` can follow a name too: `BOOT GAME /F`.

NAME is looked up first: when it is not there, nothing is reset.

[All the help](HELP.MD)
