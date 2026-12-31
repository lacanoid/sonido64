# Standard places

Where things are kept, and the short name of each place. **The names and folders of step 1 are built (0.86); the rest is a proposal.**

The user, 2026-12-30: "3 letters names are kind of neat and unix has them too. for important directories. that's what assigns are for. folders on the disk may look ugly with such names."

## The rule

- **A place has a short name**, three letters and `:`, to type and for programs to use: `GAM:BALLS`, `MUS:BACH.MID`.
- **Its folder has a full name**, to look at: MUSIC.
- **The short name is an assign.** When nothing is assigned, it is the folder in home (`//RUN64/`). `ASSIGN MUS: 8://SONGS/` moves the place, and every program that says `MUS:` follows.
- **No `/` in a command's name** (the user: "/ in command names could cause problems", "forbidding / in command names is fine"): it begins an option ([SHELL.md](SHELL.md#arguments)). A folder in APPS gets a short name instead: `GAM:BALLS`. `GAMES/BALLS` is only for run64's own tables, Bench's and DESK's.
- **`C:` is the exception**, one letter in both, as on the Amiga.
- Any other name of 1-4 letters is the folder of that name in home, so `C128:` works too.

## The places

**The system's**: replaced by an upgrade, nothing of yours in them.

| Place | Folder | Has | State |
| --- | --- | --- | --- |
| `SYS:` | home | a few files to look at, the folders, the disk images | built |
| – | SYSTEM | what a start needs: Bench, CLI, XDOS64, the settings; found by name, no short name | built |
| `C:` | C | commands: INFO, PIP, DUP ... | built |
| `APP:` | APPS | programs: KLING, ORGEL, MIDIPLAY, READ, DISKUTIL; in folders in it LANGS, DEMOS, GAMES, each with a short name of its own (below). **Not installed: the disk the system started from** | built |
| `ACC:` | ACCS | desk accessories, small ones beside the work: GETINFO, PREFS, SYSINFO, TASKS, KEYCAPS ... ([ACCESSORIES.md](ACCESSORIES.md): later over the program that runs) | built |
| `MAN:` | HELP | help pages (the manual) | built |
| `LIB:` | LIBS | parts for programs: patches; later symbol tables, libraries | built |

**Yours**, as on a modern computer (the user: "we will likely want those for modern inventions, like documents, music, movies ..."). Programs open and save there; an upgrade adds examples but replaces nothing of yours.

| Place | Folder | Has | Opened by | State |
| --- | --- | --- | --- | --- |
| `DOC:` | DOCS | documents: texts, sheets, databases | TXED64, READ, CALC, XBASE | built; run64's own texts are in it too |
| `MUS:` | MUSIC | songs | MIDIPLAY, KLANG, ORGEL, HARMONIX, DRUM | built |
| `SND:` | SOUNDS | sounds and instruments | KLING, the sound programs | built |
| `PIC:` | PICTURES | pictures | none yet | [set at start](#assigns-set-at-start) when you have the folder |
| `LNG:` | `APPS/LANGS` | the languages: `LNG:FORTRAN` | Bench, CLI | built: [set at start](#assigns-set-at-start) by `make u64-install` |
| `GAM:`, `DEM:` | (`APPS/GAMES`, `APPS/DEMOS`, then yours) | games, demos (the user: "likely to be on user's disk already", "not necessarily in run64 folder") | Bench, CLI | built: [set at start](#assigns-set-at-start) |
| `MOV:` | MOVIES | movies: the ASCII movies of the video project | its player, when it comes | the name works; no folder made |
| `DAT:` | DATA | tables: bookmarks, contacts, events, the media library ([TABLES.md](TABLES.md)) | XBASE, COBOL | **proposed** |
| `PRG:` | SOURCES | programs you write; a folder a language with its examples | the languages, CEDIT | the folder built (`make u64-install`); `PRG:` **proposed** |

**Behind the scenes**:

| Place | Folder | Has | State |
| --- | --- | --- | --- |
| `ETC:` | SETTINGS | settings (the user: "etc: would be good for storing settings") | **proposed** |
| `LOG:` | RESULTS | reports, FEEDBACK's records, crash dumps | **proposed** |
| `TMP:` | TEMP | what may be deleted at any time | **proposed** |

## Assigns set at start

**Built** (0.86; the user: "installation can preconfigure needed assigns and they can be loaded when run64 starts"). The file `ASSIGNS`, in SYSTEM (on a disk: beside the shell), is loaded by XDOS64 at each start; assigns already there, from before a reset or from another run64's start (a floppy's, then the installed one), stay as they are, and the names not there are added. It needs an REU, as all assigns do.

- **Changed** in PREFS's page [ASSIGNS](PREFERENCES.md#the-assigns-page), or in CLI: `ASSIGN PIC: 10://PICS/ /S`; `ASSIGN /S` keeps them all as they are.
- **What `make u64-install` presets**: `LNG:` the languages; `GAM:` run64's games, then your folder `GAMES` (or `GAME`); `DEM:` run64's demos, then `DEMOS` (`DEMO`); `PIC:` the folder `PICTURES`, `PICS`, `PICTURE` or `GFX`. Yours is looked for beside run64's folder and used when it is there. Elsewhere, or others: *Assigns set at start* in `make config`, `GAM: 9://GAMES/, PIC: 10://ART/`; the names left out there are set as above.
- An upgrade leaves your `ASSIGNS` alone. INSTALLER and the main disk have `GAM:` and `DEM:` for run64's own.

## `ETC:`, the settings

Today they lie loose in home, some with a `-` before the name so that they are not listed:

| File | Whose | Written by |
| --- | --- | --- |
| `-APPS` | which program opens what | PREFS, UPDATEDB |
| `-DESK`, `-ICONS` | DESK's pages and icons | DESK, UPDATEDB |
| `CLI.APP` | CLI's defined commands | ALIAS |
| `ALARMS.SN64` | the alarm's sounds | KLING |
| `MB64.CFG` | Bench's view | Bench |
| `PALETTE.DAT` | the Ultimate's colours | PALETTE (the drive in use) |
| `CARDS.SAV` | the lessons' scores | CARDS (the stack's drive) |
| `ASSIGNS` | the assigns set at start | `ASSIGN /S`, PREFS |

What it gives:

- **An upgrade cannot touch them**: the system's places may be replaced whole, or come from a disk image. This is what running from images needs.
- **One folder to copy** keeps all you have set.
- The `-` before a name is not needed there.

How: a program asks for `ETC:NAME`; when it is not there, for NAME in home, as now. So an old install goes on working, and a system on one disk, which has no folders, changes nothing. It writes to `ETC:`.

What stays out: the tiny preferences (colours, theme, shell), which are in the boot sector and in memory, because they are needed before any file can be read ([PREFERENCES.md](PREFERENCES.md)).

## Bookmarks: the places in Bench and the file chooser

The user: "we could have such bookmarks in file chooser and bench, so one can get to places easily."

- **One more button in the drive selector**, after ` 8  9 10 11`: `PLACES`. It shows the places as a list, instead of the directory; one more press, or `_`, goes back.
- **A place is a row**: `MUS:  MUSIC  10`. RETURN or a click opens its folder; then the list is that folder's, as if walked to.
- **What is listed**: the assigns there are, then the standard places whose folders exist. Your own assigns appear by themselves, so `ASSIGN GAM: 9://GAMES/` makes a bookmark.
- **In the chooser, the program's own place comes first**: MIDIPLAY's is `MUS:`, KLING's `SND:`. `SAVE` starts there too, when the file has no folder yet.
- **In Bench**, C= + P on a folder makes it a place (a name of three letters is asked); the same on a place clears it. Saved in the file `ASSIGNS`.
- **Without an REU** the list has the standard places in home only.

Cost, estimated: 250-350 bytes each. CHOOSE has about 2.5 KB left below its limit ($3FFF), Bench some 600 bytes in two pieces. MIDIPLAY and the others with the chooser built in have it only through CHOOSE.

## To decide

| | Question | Default |
| --- | --- | --- |
| 1 | Settings in `ETC:`, folder SETTINGS | **yes**, 0.87 |
| 2 | Folder names of the places in English words, or as on Unix (ETC, TMP) | words |
| 3 | `LOG:` for reports; on the Ultimate they go to `RESULTS` in its own way already | **yes**, the same folder |
| 4 | `PRG:`: a language's LOAD and SAVE start there | not at first; the current folder, as now |
| 5 | `TMP:` | when a program needs it (SUSPEND to a file would) |
| 6 | `DOC:` for your documents alone, run64's own texts to HELP | **yes**, 0.87 |
| 7 | One folder over yours (`HOME`, as on Unix), for a backup in one copy | no: folders beside each other are shorter to reach |
| 8 | `PLACES` as a button beside the drives, or the places always at the head of the list | **the button** |
| 9 | The old name `TOOL:` | gone |

## Who knows the short names today

- **A folder after a short name** (0.86, in the core): `LOAD "SYS:HELP/PIP.MD"` in a language, `BOOT APP:GAMES/BALLS`.
- **CLI's own commands and PIP** (0.86): `CD DEM:`, `DIR MUS:BACH/`, `TYPE SYS:README.TXT`, `COPY MUS:TOUR.MID GAM:`. Of a name with several places the first is meant. `CD` goes there a folder at a time, and that drive is then the current one.
- **CLI**, for running a program: `GAM:BALLS`, `ACC:PREFS.R64`. CLI, Bench and DESK also look through `C:`, `ACC:`, `APP:` for a bare name.
- **CLI's DELETE, RENAME, MAKEDIR; txed64** (0.87): `DELETE GAM:OLD`, `RENAME GAM:OLD NEW`, `TXED64 DOC:NOTES`. A place alone is refused where it would mean everything in it.
- **One piece asks the core for all of them**: `common/asname.inc` (0.87).
- **The languages** with files through run64's file calls: FORTRAN's and COBOL's LOAD and SAVE.
- **Not yet**: the file chooser, Bench.

## Order

1. **Built, 0.86**: the names above, their folders, the search for programs in `C:`, `ACC:`, `APP:`, then home ([INSTALL.md](INSTALL.md#programs-in-folders)).
2. **Built, 0.86 and 0.87**: names in CLI's commands, PIP, txed64.
3. **Built, 0.86**: the file `ASSIGNS`, read at the start ([above](#assigns-set-at-start)).
4. `ETC:`: one shared routine for "there, else in home"; then the programs of the table, one by one.
5. The bookmarks above, in the chooser first, then in Bench.
6. Places that point into disk images ([INSTALL.md](INSTALL.md#beside-the-images)).

**Limits**: the short names need XDOS64 and an REU. Without them programs still find their folders, but `MUS:` cannot be typed. The table has room for about ten assigns of your own; the standard places take none of it, being known without an entry.
