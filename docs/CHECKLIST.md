# CHECKLIST: a list to tick off

CHECKLIST (`cmds/checklist.s`, version 0.30) shows a checklist, a text file with boxes, and lets the user mark each item: works, broken, not sure, or "I don't understand the question"; fill in the blanks of a question; add a note to an item; save it; and run the program an item is about, coming back to the list when it quits (a small **shell**). It was made for the round trip of testing a build on the real machine: the list of what to test, `RELEASE.CHK`, is the second file on the .d81; the user goes through it on the C64, saves it and gives the disk (or the file) back; `tools/checkread.py` prints what needs acting on.

<img src="img/screens/checklist.png" alt="CHECKLIST 0.20: RELEASE.CHK, with marks (works, needs more work, broken, not sure), a note and an answer" width="640">
<img src="img/screens/checklist_dark.png" alt="CHECKLIST 0.20 in dark (make THEME=dark): the pop-up menu" width="640">

## Starting it

- From **Minibench**: RETURN on a `.CHK` file (CHECKLIST.R64 claims the extension in its resource lines). E still opens it in txed64: it is plain text.
- From a shell: `CHECKLIST ["]NAME["] [,U|,S] [/Dn]` ([SHELL.md](SHELL.md#arguments)); without a name `RELEASE.CHK` from the drive it was loaded from.
- On opening, the cursor is on the first entry still to do, scrolled into view: an item still `[ ]`, or one whose blank is still empty (answer some, save, test some, answer more, over several sittings); none left: the top.
- Back from a program it ran (below): the same list, the cursor on the same entry, the list scrolled as it was.

CHECKLIST is on the .d81 only (the .d64 is full); Minibench's apps table is the same on both disks.

## The file

A `.CHK` file is a text file in PETSCII (the lower and upper case set: as `tools/asc2pet.py` makes it from ASCII, CR at each line's end), USR (or SEQ). The source of `RELEASE.CHK` is `data/examples/totest.chk.txt`. **What goes in it** (the user, 2026-12-13: "focus more on the items I reported as broken ... no need for me to test them. only if i reported them as broken, so i can check if it works now. new stuff for me to look at at the top you can leave as it is ... and things that are u64 that you can't test"): three parts only, *New: have a look first*, *Fixed: you reported it*, *Only on the U64*; what passed in VICE and was never reported broken is not listed. One list (`RELEASE2.CHK` dropped). Lines are at most 38 characters (40 are read); at most 250 lines (about 10 KB), your notes and items included. A **longer list** is not refused: its first entries up to 230 lines are read (cut before the entry that would cross it, so no entry is cut in half), leaving 20 lines of room for notes and items of your own, and the status line says so instead of the counts for as long as the list is open: `TOO LONG: ONLY THE FIRST 228 LINES` (messages still show for a few seconds, then the warning comes back). Those lines are marked, answered, saved (their answers in `NAME.ANS`) and sent as usual; the rest is not shown, not sent, and its answers are not touched (none are written for it). Split such a list in two (a run line `^CHECKLIST OTHER.CHK` opens the second). A line over 40 characters means it is not a list: refused (`NOT A LIST: A LINE OVER 40`).

| A line | Is |
| --- | --- |
| `[ ] text` | an item, open; its continuation lines are indented 4 spaces |
| `[x] text` | works |
| `[←] text` | **needs more work**: works partly (0.18, the user: "ADD 'NEEDS MORE WORK' OPTION"; yellow). The box holds the **back arrow** ← (PETSCII $5F) since 0.19, the user: "as returning to you and we need to work on it a bit more"; 0.18 wrote `[/]`, which is still read as `[←]` (shown and saved as `[←]` from then on). On the screen it is the ROM's ←, reversed, drawn into chars14_mac's $9F (which was its `_`; a blank's underscore moved to the spare $E5). In the ASCII source (`data/examples/*.chk.txt`, UTF-8) it is written `←`, which `tools/asc2pet.py` makes $5F |
| `[!] text` | broken |
| `[?] text` | not sure (the result: does it work?) |
| `[*] text` | **say what?** (0.19; was "don't understand"): I don't understand the question; the developers rewrite it |
| `[-] text` | **never mind** (0.19; was "doesn't matter"): the item does not apply or is not worth testing; counts as done (shown in a quiet grey; opening a list does not stop on it, nor on its blank) |
| `#BUILD RUN64 2612121530 D8 V0.04` | the build the list was tested on: written (or brought up to date) as the first line whenever CHECKLIST saves or sends the list; the name of the disk CHECKLIST was loaded from (the build's stamp, `VOLNAME` in the Makefile), that drive, CHECKLIST's version. The disk's name is read once at the start, from the header of a listing that matches no file (`$:Q#Q`, [SPEED.md](SPEED.md)) |
| `... ____ ...` | a **blank**: 4 or more underscores (`_`, PETSCII $A4) on an item's line, or on a line of its own: a question |
| `... _answer_ ...` | a blank filled in: the answer between two single underscores (shown on the screen with paper round it, the underscores hidden) |
| `    > text` | the **note** of the item above; a note typed longer than a line goes on over more `    > ` lines (0.18), joined again by checkread.py |
| `    ^NAME ARGS` | a **run line**: the program the entry is about, with its arguments (`^` as in `.APP` files: the executable); shown as a run sign (a small triangle) and the command in the key colour |
| `[ ] + text` | an item **of your own** (A, NEW ITEM in the pop-up): kept in the answers file, not in the list; DEL removes it (asked first: `DELETE YOUR ITEM? Y/N`); the list's own items cannot be deleted (`ONLY YOUR OWN ITEMS (+) CAN GO`) |
| `Heading` then `-----` or `=====` | a heading (the rule drawn as a line) |
| anything else | text, shown as it is |

An **entry** is an item (or a line with a blank) with its indented lines and its note; the cursor moves between entries.

## Keys and the mouse

| Key | Does |
| --- | --- |
| CRSR up / down | the previous / next entry (text is skipped) |
| HOME | the first entry |
| F1 / F7 | a page up / down |
| SPACE | the cursor's item to its next state: `[ ]` → `[x]` → `[←]` → `[!]` → `[?]` → `[*]` → `[-]` → `[ ]` |
| ←, / | the cursor's item to `[←]`, needs more work (`/` as in 0.18) |
| ? | the cursor's item to `[*]`, I don't understand the question |
| - | the cursor's item to `[-]`, doesn't matter |
| RETURN | type the answer of the entry's blank (or change it); with no blank, its note |
| N | add or change the entry's note |
| A | a new item of your own after the cursor's entry: `[ ] + ` and the text typed in place (as a note; up to 38 columns; RUN/STOP or an empty one: gone again); then marked, answered and noted like any |
| DEL | delete the cursor's item, if it is your own (`[ ] + ...`), after a question on the status line (Y) |
| SHIFT + RETURN | the pop-up menu: `[ ] OPEN`, `[x] WORKS`, `[←] NEEDS MORE WORK`, `[!] BROKEN`, `[?] NOT SURE`, `[*] SAY WHAT?`, `[-] NEVER MIND`, `NOTE`, `NEW ITEM`, `SEND` (and `ANSWER` when it has a blank, `RUN` when it has a run line) |
| S, C= + S | save |
| E | SEND: save (when changed), then send the list to the Ultimate (below) |
| F3, C= + O | open another list (the file chooser, in CHECKLIST's skin) |
| R | run the entry's program (its run line); CHECKLIST comes back when it quits |
| C= + F | find (0.23; the user: "ADD SEARCH FEATURE TO CHECKLIST, C= F"): `FIND: ` and the text typed on the status line (edited as a field; the last search there again); each change finds it, case not mattering, in the entries' lines from the cursor's entry on, round past the end; RETURN or C= + F again: the next match; the match is the cursor's entry, scrolled into view; `NOT FOUND` after the text when none. RUN/STOP closes it; CRSR up/down, F1, F7 or a click close it and are done. No FIND button: row 1 has no room |
| Q, RUN/STOP, C= + Q | quit (saved first when changed) |

Typing an answer or a note: the line itself is edited in place (yellow, the cursor a white cell; it was in COL_KEY before 0.14, yellow like the line now): CRSR left/right move the cursor, letters, digits and signs are inserted at it, DEL removes the one before it, HOME goes to the start of the answer (or after `> `) ([GUI.md](GUI.md#typing-text), `common/lineed.inc`, 0.14); RETURN keeps it, RUN/STOP cancels. **Leaving it keeps it** (0.22, the user: "don't lose what was already typed if focus goes elsewhere"): a click anywhere (another item, a button, the scroll bar) or CRSR up/down, F1, F7 ends the typing as RETURN does, then does what it was for (ticks the item clicked, saves, moves); only RUN/STOP throws the typing away. So nothing is a draft: what was typed is in the list, kept through scrolling and redraws, and saved. The line may grow to 38 characters; a **note** wraps (0.18, the user: "no wrapping when entering notes"): a character typed at the end of a full note line goes on a new `    > ` line under it, with the word it was in (as a screen editor wraps), and the typing goes on there; once it has wrapped, RUN/STOP keeps what was typed (as RETURN), so the moved word is not lost. An empty answer puts the blank back; an empty note removes the line.

Mouse: a click on an item's box or line cycles its state (and moves the cursor there); on a blank or an answer, types it; on a note, edits it; on a run line, runs it. The right button pops up the menu at the pointer ([GUI.md](GUI.md#controls), `common/popup.inc`). The **wheel** scrolls the list 3 lines a notch, the scroll bar with it, the cursor where it was (0.27, the user: "MOUSEWHEEL SCROLL DESIRED"; [GUI.md](GUI.md#input-devices), Mouse: the wheel; in the file chooser too); only in the list itself, not while a line is typed or a menu or question is open. The scroll bar, the buttons on row 1 (OPEN, SAVE, SEND, QUIT; NOTE is N and in the pop-up) and the close box work as everywhere. A joystick in port 2 gives the cursor keys and RETURN.

The **title** says how many items are ticked, of all (0.22, the user: "a count of ticked items in the title"): `CHECKLIST  V0.22 12/36`, any state but `[ ]` counting, kept current as items are marked. The status line counts the items: `[x]12[←]1[!]2[?]1[*]1[-]3[ ]30` (seven counts since 0.18, no spaces, the brackets between them, to fit); a message (SAVED, a drive's error) shows for a few seconds instead. The file's name is at the right of row 1, with `*` when there are changes.

## Saving and quitting

**Save** writes only **the answers file**, `NAME.ANS` beside the list (`RELEASE.CHK` → `RELEASE.ANS`: the extension replaced; a name without one gets `.ANS`, cut to fit 16), a USR file: scratched (`S0:NAME.ANS`), then written, the drive's answer read after each step. The list itself (`NAME.CHK`) is the build's and is never written by CHECKLIST. The answers file holds only what changed: typically a block or two (RELEASE.CHK with a few dozen marks: about 1-2 KB at most, against the 25 blocks or so of the list that 0.06 wrote back each time; with JiffyDOS on a 1541 a block or two is well under a second, [SPEED.md](SPEED.md)). Scratch, then write, rather than `@0:`: the file is small, and `@0:` is not safe on every drive.

### The answers file

One line per line of the list that changed, and per line of your own:

| Line | Is |
| --- | --- |
| `=IIIIOO TEXT` | the list's line with id `IIII` (four hex digits: a sum of the line's text as it is in the list) at place `OO` (hex) among the list's lines, now reads `TEXT` (`[x] ...`, the line with its answer) |
| `+IIIIOO TEXT` | a line of your own (a note, an item `[ ] + ...`, the `#BUILD` line) after the list's line `IIIIOO` (and after your lines already there); `+000000`: at the top |

Opening a list reads `NAME.CHK`, then applies `NAME.ANS` if it is there. A line is found by its id, at its place if it is still there, else the first line with that id: so the answers survive when the list is edited between builds (lines added, items pruned). A line whose list line is gone (its text was changed in the list, or it was removed) is dropped, counted once on the status line: `OLD ANSWERS DROPPED: 3`. Lists saved by 0.06 and before (the answers inside the .CHK) open as they are. When it cannot, the status line says so with the drive's words: `NOT SAVED: 26, WRITE PROTECT ON,40,03`.

**No question**: quitting, opening another list, running a program and SEND save the list first by themselves when it has changes. When the save fails (a write-protected disk, a disk error) the status line says so with the drive's words and CHECKLIST stays, so nothing is lost; doing it again (Q again, R again) goes on without saving.

## Running programs: CHECKLIST as a shell

An entry names the program it is about with a run line, `    ^NAME ARGS` under its item (`    ^CLOCK`, `    ^MIDIPLAY CHASE.MID`); R, RUN in the pop-up or a click on the run line saves the list when changed and runs it, the way Minibench runs a program ([RUNNING.md](RUNNING.md), [SHELL.md](SHELL.md#the-launcher)): the command line in BUF (the name, then the arguments; COUNT at them), the launcher (`common/launcher.inc`, in the tape buffer, or xdos64's nucleus) loads NAME from the drive CHECKLIST came from and RUNs it, with CHECKLIST (`//:CHECKLIST.R64`, `SHELL_ID` `C`) as the shell to return to; a NAME not on the disk is run as `NAME.R64` (`^MIDIPLAY CHASE.MID` runs MIDIPLAY.R64, [SHELL.md](SHELL.md#arguments)). When the program quits, CHECKLIST comes back: from the REU when xdos64 has one (CHECKLIST keeps a copy of itself there at its start, as Minibench and CLI do: the launcher's `rx_shell` finds it by name), else loaded from disk. It reads the list again (as saved) and puts the cursor and the scroll back. A program that could not be loaded, or ended with a BASIC error, is reported on the status line (`NOT LOADED: NAME`, `IT ENDED WITH AN ERROR: nn`).

What is kept while the program runs: in KEEP, the cursor's entry and the first row shown (`k_state`, 2 bytes); the list's name, drive and type in BASIC's input buffer past the command line (`BUF+$40`, 22 bytes with a sum), since KEEP has no room for a name. A program that uses BUF itself (BASIC's INPUT) may overwrite it: then CHECKLIST opens `RELEASE.CHK` and says `BACK; THE LIST'S NAME WAS LOST`. Not in the file (no `#AT` line): reading the place from KEEP needs no save when nothing changed.

**Its own arguments only** (0.30; the user on 0.81: "NO LOADED "UZZLE". WHERE IS "P"", and "IT LOST A FILE AFTER RETURNING FROM POLYSORT"): a launcher that brings CHECKLIST back leaves in BUF the program's line (from the REU) or `//:CHECKLIST.R*` (from disk), and COUNT as the program left it. When CHECKLIST did not know it was back (KEEP's `k_id` not `C`: COBOL's BYE after a RUN can clear it), it read that as its arguments, from the stale COUNT: `UZZLE`, `T.R*`. Now BUF is a command line for it only when the name before COUNT has `CHECKLIST` in it and COUNT is at a space or the $00; else no arguments (`RELEASE.CHK`).

Quitting CHECKLIST goes back to the shell that started it (Minibench, CLI), as one shell started from another does (`sh_leave`); Minibench then starts afresh at the top of its list.

## SEND: the results to the developers, without copying the disk

On an Ultimate (64, or a 1541 Ultimate II/II+ cartridge) with its **command interface** on (its menu: C64 and cartridge settings, Command Interface: enabled), **E** (or SEND in the pop-up) saves the list first when it has changes, then writes it as a new file into the Ultimate's own file system: `/SD/RUN64/RESULTS/RELEASE-0.58-001.CHK`, the next one `-002`, and so on: run64's release (the file `RELEASE`, bumped by hand for each release sent for testing; the TO TEST list's first line says it too) and a number, the first free, up to 250 (a send never overwrites one before it; the folders are made when missing). With the release in the name, files of a new release never look like the old ones fetched before, even when old files are deleted from the card and the numbers start at 001 again; the build itself (the disk's name) is in the `#BUILD` line. The status line says the file's name: `SENT: RELEASE-0.58-003.CHK` (the folder too would be more than 40 columns); or why not, with the Ultimate's words: `NOT SENT: FOLDER 83,...` (no SD card), `NOT SENT: WRITING 72,...`. Then tell us "sent".

Without an Ultimate (or with its command interface off) SEND does nothing but say `NO ULTIMATE: SAVE AND COPY THE DISK`.

On the computer that builds, the results arrive by FTP from the Ultimate (its FTP server on, in its network settings; the host from `U64_HOST`, never looked for on the network):

```
U64_HOST=192.168.x.y make u64watch   # stays running: every 10 s looks into /SD/RUN64/RESULTS,
                                     # fetches each new file into build/results/, reads it
                                     # (checkread.py) and prints the report; Ctrl-C stops it
U64_HOST=192.168.x.y make u64get     # once: the new files (none new: the newest again)
python3 tools/u64get.py --watch 30   # another interval; -H HOST, --dir, --out
```

A new release, in one go (the user's routine, 2026-12-13: "make this a target"):

```
U64_HOST=192.168.x.y make release    # git pull, make clean, make, make u64 (the three disks),
                                     # then make u64watch until Ctrl-C
```

The round trip: **SEND on the C64 → the watcher fetches → build/results/**, where each file is kept with its report beside it (`build/results/RELEASE-003.CHK.txt`). `tools/u64get.py` reads `.CHK` files with checkread.py and `.RES` files (ISHOWSPEED's) with `tools/speedread.py`; others are only fetched. A file is new when build/results/ has none of the same name and size. When the Ultimate does not answer, the watcher says so once and keeps trying, up to a minute apart.

**common/usave.inc**, for other programs (ISHOWSPEED): `us_send` with A/X the name, Y its length, and two routines of the program, `us_rewind` (the start) and `us_byte` (the next byte, carry set at the end), writes the bytes as `/SD/RUN64/RESULTS/NAME-REL-nnn.EXT` (REL run64's release, `RUN64_RELEASE` from `build/release.inc`, which the Makefile makes from the file `RELEASE`; an empty release: `NAME-nnn.EXT`) through the command interface's DOS target 2 (target 1 is Minibench's drive U, left where it is): CHANGE_DIR and CREATE_DIR down the path, FILE_STAT for the first free number (it makes nothing: until 0.63 an OPEN tried each number, and a lost or slow answer made an empty file for each, up to 250: RELEASE-0.60-002 ... -248.CHK, CHECKLIST 0.17), then one OPEN_FILE (write, create new; any failure stops the send, the file deleted again if it was made), WRITE_DATA in 124-byte pieces, CLOSE_FILE, each command's status read. Carry clear: sent, `us_fn` the name (`us_fnl` long), `us_num` the number, `us_dir` the folder; carry set: A is `US_E_NOULT`, `US_E_DIR`, `US_E_FULL` or `US_E_WRITE`, and `uci_st` (`uci_sn` bytes) the Ultimate's status. The command interface library (`common/uci.inc`, about 300 bytes) is built in, not xdos64's: smaller for one program than the stub's calls, and it works without the core. `US_DIR` (a `.define`) sends elsewhere. The header of the include has the details.

**Untested on a real Ultimate** as of 0.02 (VICE has no command interface): the commands follow the 1541ultimate firmware's DOS target as `common/ult.inc` uses it; the include was run on a 6502 emulator against a model of the command interface (the folders made, the numbering, the pieces, the errors), and CHECKLIST's no-Ultimate path in VICE.

## The round trip: tools/checkread.py

```
python3 tools/checkread.py build/sonido64.d81      # RELEASE.CHK from the disk (c1541)
python3 tools/checkread.py DISK.d81 "OTHER.CHK"    # another list on it
python3 tools/checkread.py "RELEASE.CHK"           # the file itself (and RELEASE.ANS
                                                   #  beside it, if there)
python3 tools/checkread.py LIST.CHK LIST.ANS       # a list and its answers
    --ascii   the whole list as ASCII text (PETSCII converted back)
    --all     the items that work too
```

From a disk image it reads `NAME.ANS` too, and applies it as CHECKLIST does (SEND sends the merged list: its answers already in). Items of your own are listed in their own group, `NEW FROM YOU`. It prints the build (`build: RUN64 2612121530 D8 V0.04`, from the `#BUILD` line), the counts, then what to act on: the items **not understood** (`NOT UNDERSTOOD [*]`: questions to rewrite), the items **broken**, those that **need more work** (`NEEDS MORE WORK [←]`: PETSCII $5F printed as `←`; an old `[/]` counts as one), those **not sure**, the **answers** (and the questions not answered), the **notes** on the other items, and the items still **open**, each with its heading. From a test in VICE (three items marked, an answer, a note):

```
build: RUN64 2612101935 D8 V0.01   (0.04 and later: before, "no #BUILD line")
t1.d81: RELEASE.CHK: 35 items: 2 work [x], 2 broken [!], 1 not sure [?], 0 not understood [*], 30 open [ ]

BROKEN [!] (2)
  CHECKLIST (this list): SPACE, a click on a box or a line: open, works, broken, not sure
  CHECKLIST (this list): N: a note under an item

NOT SURE [?] (1)
  CHECKLIST (this list): right button, SHIFT+RETURN: the states and NOTE as a pop-up

ANSWERS (1 of 3)
  CHECKLIST (this list): this one's answer: [2 sids found]
  MIDIPLAY: ORFF.MID: TIME at the end ____   (not answered)
  MIDIPLAY: SIDS line shows: ____   (not answered)

NOTES (on items not broken or unsure) (1)
  CHECKLIST (this list): a blank: type in it, DEL, RETURN; this one's answer: [2 sids found]
      > works VERY well
...
```

## Inside

- chars14_mac at $2000 (the VIC's bank 0; the run sign drawn into its spare code $E4; since 0.19 the ROM's ← at $9F, where PETSCII $5F lands, and chars14_mac's `_` moved from there to $E5 for the blanks), the pointer's sprite at $27C0; the code below it and after it (the chooser, the files, the scroll bar, running, the launcher copied to the tape buffer at start); variables $5500-$6A7F ($5400 before the clipboard, 0.81, $5300 before the wheel, 0.27, $4E00-$64FF before the line editor, 0.14, $4F80 before 0.22, $5000-$65FF before the pointer in the IRQ and find, 0.23, 0.23; with each line's id, the sum of its text as read: what saving compares against); the lines in 40-byte slots from $6B00 ($6A00 before 0.81; a table of 250 pointers and lengths: inserting a note moves the table, not the text). `cmds/checklist.cfg`.
- The file is read byte by byte (as txed64 reads text) and parsed into lines as it comes; the answers file then applied; only the changed lines saved.
- A raster IRQ for the frame (the keyboard scan skipped while port 1's lines are pressed, so the 1351's buttons type no keys), as KLANG's.
- Shared: `common/app.inc`, `ports.inc`, `popup.inc`, `chooser.inc` (with `CH_STAY`: a save goes back where the file came from), `usave.inc` (SEND, with `uci.inc`), `launcher.inc` (running programs).
