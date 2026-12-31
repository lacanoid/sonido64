# CLI

A program's name and its arguments, `PIP $ /L`, or one of CLI's own:

- `$` the directory, `$A*` a part
- `@` the drive's status, `@CMD` a command
- `#9` drive 9 the current one (`CLI /D9` starts with it; Bench's key `C` starts CLI)
- `T NAME` the file shown
- `CD NAME` into a folder, `CD //` the top, `CD ..` one up, `CD -` back to the folder before (its drive too)
- `!` the line before again, `X` leave
- `?` the commands' names
- `INFO ; DIR ; #9` one after another (a space before the `;`); an error stops

- `RUN NAME ARGS` run NAME, even when a command has that name (short: `^NAME`)

Or a [defined command](COMMANDS.MD): DIR, COPY, HELP ... A program not in this folder is looked for in `C:`, `ACC:`, `APP:` and run64's own folder. `GAM:BALLS` runs a game, `DEM:BOXES` a demo, `LNG:FORTRAN` a language; `CD DEM:`, `DIR DEM:` (or `LIST`) go and look there. `*:NAME` runs NAME from CLI's drive, `9:NAME` from drive 9; `NAME ?` shows its template, `NAME /?` its help page.

**Batch files** `EXECUTE NAME A B` or `. NAME A B` runs `NAME.BAT`, numbered lines of commands (`%1` `A`, `%0` NAME; `;` a note; `-` before a line: on after an error); RUN/STOP stops it. `STARTUP.BAT` runs when CLI starts; hold C= to skip it.

**Switches** `/A` to `/Z` go to the program (`INFO /F`, or `INFO/F`), a value after the letter (`/D9`).

**Coming back** CLI says how the program ended: `-- END`, `-- ERROR 17`, `-- NOT LOADED`; the drive stays. Keys typed while it loads are its input.

[All the help](HELP.MD)
