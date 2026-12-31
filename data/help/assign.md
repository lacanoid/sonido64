# ASSIGN

Names for places: `M:BACH.MID` is BACH.MID in drive 10's MUSIC folder once M: is assigned. Installed in a folder, run64 knows its own folders without one: `APP:` (the folder APPS; on a disk, that disk), `ACC:` (ACCS), `DOC:` (DOCS), `MAN:` (HELP), `MUS:` (MUSIC), `SND:` (SOUNDS), `LIB:` (LIBS), `C:`. Programs that open files through run64's file calls take them (FORTRAN's and COBOL's LOAD and SAVE).

- `ASSIGN` the assigns: name, drive, path
- `ASSIGN M: 10://MUSIC/` M: set; `ASSIGN M: 8:` the whole drive (`*:` the system's)
- `ASSIGN M: R:MUSIC/` M: the folder MUSIC in what `R:` is. Change `R:` and M: goes along
- `ASSIGN C: 9: /A` one more place for C:, looked in after the others (`+` in the list)
- `ASSIGN M:` M: cleared, all its places
- `ASSIGN M: 10://MUSIC/ /S` set, and kept for every start; `ASSIGN /S` keeps all as they are now

CLI and Bench look for programs in every place of `C:`, then of `ACC:` and `APP:`.

Given: `PROG:` the program's drive, `SYS:` the system's. A name is 1-4 letters; about ten more fit. They need XDOS64 and an REU, and stay there through programs and a reset; after power off, those kept with `/S`. PREFS has them too (page ASSIGNS).

[All the help](HELP.MD)
