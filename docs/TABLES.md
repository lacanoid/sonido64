# Tables for everyone: bookmarks, contacts, events, notes

**Proposed for 0.87, nothing built** (2026-12-30). The user: "we make tabular data of run64 comfortably available to the languages, like cobol and xbase. this includes things like bookmarks, history, preferences... contacts, calendar events, notes"; "but bookmarks, those are important"; "also bookmarks to places on the disk"; "a way to list these in those languages".

## The idea

**One format, `.DBF` (dBase III)**, which XBASE and COBOL read and write already ([XBASE.md](languages/XBASE.md)), in **one place, `DAT:`** (folder DATA, [PLACES.md](PLACES.md)). A table made by one program is open to all: Bench shows it, XBASE edits it, COBOL prints it, a PC opens it.

| Table | Fields | Written by |
| --- | --- | --- |
| **BOOKMARK** | NAME, KIND, PLACE, OPENER, KEY, USED | Bench, the file chooser, DESK, KICK64; later WWW64 |
| HISTORY | WHEN, KIND, PLACE, OPENER | the shells: what was opened last |
| CONTACTS | NAME, PHONE, EMAIL, ADDRESS, BORN, NOTE | an address book (XBASE) |
| EVENTS | DATE, TIME, TEXT, REPEAT, SOUND | a calendar (XBASE); ALARM CLOCK rings them |
| NOTES | DATE, TITLE, TEXT, FILE | short ones in the table, long ones a text file it names |
| **MEDIA** | NAME, KIND, TITLE, AUTHOR, YEAR, LENGTH, VOICES, OPENER, PLACE, STARS, PLAYED | a scan of `MUS:`, `SND:`, `MOV:`, `PIC:`; the players |
| PLAYLIST | LIST, NUMBER, NAME | MIDIPLAY and the other players |

## Bookmarks first

One list for all of run64, so a bookmark set in Bench is there in the file chooser, in KICK64's menu and in a language.

- **KIND**: `P` a place (folder, disk image, drive), `F` a file, `A` a program, `W` a web page.
- **PLACE**: as it is typed: `10//RUN64/MUSIC/`, `MUS:BACH.MID`, `10//SD/GAMES.D81/`.
- **KEY**: a letter for it, where there is a menu.
- The standard places are not in it: they are known ([PLACES.md](PLACES.md#bookmarks-the-places-in-bench-and-the-file-chooser)), and listed before it.

**Listing and using them**, from each language:

| Language | Now | Proposed |
| --- | --- | --- |
| XBASE | `USE BOOKMARK`, `LIST NAME,PLACE FOR KIND="P"` | the name found in `DAT:` when it is not here; `RUN` a record's PLACE |
| COBOL | a `.DBF` file, its record written by hand | `COPY BOOKMARK`: the record made from the table |
| CBASIC, FORTRAN, FORTH ... | – | a small shared library: open, next record, a field by its name |
| CLI | – | `LIST BOOKMARK`, for any table |

## Music, sounds and movies

The user: "musics and movies and sounds"; "and all the music stuff". **MEDIA is the library**: a row a file, whatever plays it. It comes second, right after the bookmarks (the user: "nice access to media libraries").

- **KIND**: a song (`.MID`, `.ORG64`, `.HAR64`, `.DRM64`), sounds (`.SN64`), instruments (`.IN64`), a movie, a picture; OPENER follows from it.
- **A scan fills it**, as UPDATEDB does for programs: a MIDI file's title is in it, its length and voices are counted; what a file does not say is left empty for you to type. Scanning again keeps what you typed.
- **What it gives**: "the songs I play most", "all by Bach, longest first", a jukebox (PLAYLIST), a file chooser that shows titles instead of names.
- **The instruments too**: a library's list as rows (its number, name, bank, kind), so one sound can be looked for through all of them. The sounds themselves stay in their `.IN64` and `.SN64` files: a table holds words and numbers, not waveforms.
- **Sprites and icons** (the user): a row each: NAME, KIND, SIZE, COLOURS, FILE, NUMBER; the pictures stay in their files in `PIC:` (a sheet of sprites, DESK's `-ICONS`), the table says which is where. So a program in any language asks for a sprite by its name, and DESK's icons can be chosen from a list.
- **A song is not a table** of notes, though a language may want one: MIDIPLAY could write it (BAR, BEAT, CHANNEL, NOTE, LENGTH), to count or change in XBASE. Later, if it is missed.

## What else `.DBF` gives

- **It describes itself**: one BROWSE, one form, one LIST for every table.
- **The outside**: spreadsheets and databases on a PC open it; `tools/dbf.py` makes it from CSV and back.
- **The system as tables**: a directory, the instruments, lesson scores, benchmark results; asked in one line.
- **Records of one length**: the n-th is found without reading the others.

**Not for**: long texts (each record has room for the longest), names over 10 letters, or what a start reads each time.

## Preferences

They stay where they are: a few bytes in memory and small texts, read at a start without an REU. A language sees them as a table made on the spot (`PREFS`: NAME, VALUE), read only at first; PREFS remains the one to change them.

## What it needs

1. `DAT:` and its folder, never touched by an upgrade.
2. **The shared table library**: open, next, a field by name, append, write back; about 1 KB in assembly, estimated. XBASE and COBOL have their own code for it now: they stay, and must agree with it.
3. BOOKMARK: Bench and the file chooser read and add; then DESK and KICK64.
   MEDIA: the scan, then MIDIPLAY's list by title.
4. XBASE looks in `DAT:`; COBOL's `COPY`; CLI's `LIST`.
5. The small apps, each an XBASE program: contacts, calendar, notes.

**Bench and speed**: Bench reads BOOKMARK only when its list is opened, not at the start. 40 bookmarks of 80 bytes are 3.2 KB, 13 blocks.

**Two writers**: a program reads the table, changes it and writes it whole, as a new file first. With one program running at a time that is enough; a suspended program must read it again.

## To revisit: relative files

The user, 2026-12-31: "could we use commodore relative files to store DBF files better?" **Open, to be looked at again.** What is known so far:

- **They fit**: records of one length, 254 bytes at most, which is XBASE's planned limit too ([XBASE.md](languages/XBASE.md)).
- **For**: record n read without the rest; one record written, not the whole file; tables as big as the disk, without an REU.
- **Against**: a PC does not open them; PIP does not copy them yet; going through all records is slower than in memory (not measured).
- **There already**: COBOL's relative files (`languages/rel.inc`, [its README](../languages/cobol/README.md#relative-files-026)), with the remedy for the 1541's fault.
- **A first idea**: `.DBF` stays the usual format (bookmarks too: about 3 KB); XBASE's `USE` opens either kind, `COPY TO` makes one from the other; the fields' names in the first records.
- **To check first**: do the Ultimate's drive 10 and the sd2iec take relative files? COBOL's example `STOCK`, run on each.

## To decide

| | Question | Default |
| --- | --- | --- |
| 1 | `.DBF` for all of these | **yes** |
| 2 | `DAT:`, folder DATA | **yes** |
| 3 | Bookmarks in the table, or as assigns too (`ASSIGN GAM: ...`) | both: an assign is a name to type, a bookmark a row to pick |
| 4 | History: kept at all, how long | the last 20, off in PREFS |
| 5 | The first app | contacts |
| 6 | Contacts and events are private: feedback reports never include them | **yes** |
