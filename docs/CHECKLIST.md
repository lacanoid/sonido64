# CHECKLIST: a list to tick off

CHECKLIST (`cmds/checklist.s`, version 0.01) shows a checklist, a text file with boxes, and lets the user mark each item: works, broken, not sure; fill in the blanks of a question; add a note to an item; and save it. It was made for the round trip of testing a build on the real machine: the list of what to test, `TO TEST.CHK`, is the second file on the .d81; the user goes through it on the C64, saves it and gives the disk (or the file) back; `tools/checkread.py` prints what needs acting on.

<img src="img/screens/checklist.png" alt="CHECKLIST: the TO TEST list, with marks, an answer and a note" width="640">
<img src="img/screens/checklist_dark.png" alt="CHECKLIST in dark, the pop-up menu" width="640">

## Starting it

- From **Minibench**: RETURN on a `.CHK` file (`CHECKLIST.APP` claims the extension). E still opens it in txed64: it is plain text.
- From a shell: `CHECKLIST ["]NAME["] [,U|,S] [/Dn]` ([SHELL.md](SHELL.md#arguments)); without a name `TO TEST.CHK` from the drive it was loaded from.
- On opening, the cursor is on the first item still open, a few lines from the top: where the user left off.

CHECKLIST is on the .d81 only (the .d64 is full); Minibench's apps table is the same on both disks.

## The file

A `.CHK` file is a text file in PETSCII (the lower and upper case set: as `tools/asc2pet.py` makes it from ASCII, CR at each line's end), USR (or SEQ). The source of `TO TEST.CHK` is `data/examples/totest.chk.txt`. Lines are at most 38 characters (40 are read); at most 250 lines (about 10 KB); a longer file, or a longer line, is refused with a message (`TOO BIG: OVER 250 LINES`, `NOT A LIST: A LINE OVER 40`).

| A line | Is |
| --- | --- |
| `[ ] text` | an item, open; its continuation lines are indented 4 spaces |
| `[x] text` | works |
| `[!] text` | broken |
| `[?] text` | not sure |
| `... ____ ...` | a **blank**: 4 or more underscores (`_`, PETSCII $A4) on an item's line, or on a line of its own: a question |
| `... _answer_ ...` | a blank filled in: the answer between two single underscores (shown on the screen with paper round it, the underscores hidden) |
| `    > text` | the **note** of the item above (one per item) |
| `Heading` then `-----` or `=====` | a heading (the rule drawn as a line) |
| anything else | text, shown as it is |

An **entry** is an item (or a line with a blank) with its indented lines and its note; the cursor moves between entries.

## Keys and the mouse

| Key | Does |
| --- | --- |
| CRSR up / down | the previous / next entry (text is skipped) |
| HOME | the first entry |
| F1 / F7 | a page up / down |
| SPACE | the cursor's item to its next state: `[ ]` → `[x]` → `[!]` → `[?]` → `[ ]` |
| RETURN | type the answer of the entry's blank (or change it); with no blank, its note |
| N | add or change the entry's note |
| SHIFT + RETURN | the pop-up menu: `[ ] OPEN`, `[x] WORKS`, `[!] BROKEN`, `[?] NOT SURE`, `NOTE`, `SEND` (and `ANSWER` when it has a blank) |
| S, C= + S | save |
| E | SEND: save (when changed), then send the list to the Ultimate (below) |
| F3, C= + O | open another list (the file chooser, in CHECKLIST's skin) |
| Q, RUN/STOP, C= + Q | quit |

Typing an answer or a note: the line itself is edited in place (yellow, the cursor light blue); letters, digits and signs are added at the cursor, DEL removes the one before it; RETURN keeps it, RUN/STOP or a click cancels. The line may grow to 38 characters. An empty answer puts the blank back; an empty note removes the line.

Mouse: a click on an item's box or line cycles its state (and moves the cursor there); on a blank or an answer, types it; on a note, edits it. The right button pops up the menu at the pointer ([GUI.md](GUI.md#controls), `common/popup.inc`). The scroll bar, the buttons on row 1 (OPEN, SAVE, SEND, QUIT; NOTE is N and in the pop-up) and the close box work as everywhere. A joystick in port 2 gives the cursor keys and RETURN.

The status line counts the items: `[x] 12  [!] 2  [?] 1  [ ] 30`; a message (SAVED, a drive's error) shows for a few seconds instead. The file's name is at the right of row 1, with `*` when there are changes.

## Saving and quitting

**Save** writes the whole list back: the file scratched (`S0:NAME`), then written again as its type (USR unless it was opened as SEQ), the drive's answer read after each step. When it cannot, the status line says so with the drive's words: `NOT SAVED: 26, WRITE PROTECT ON,40,03`.

**Quitting** or **opening** another list with changes not saved asks on the status line: `SAVE CHANGES? Y/N  (STOP: STAY)`. Y saves first (and stays if it could not), N goes on without, RUN/STOP stays.

## SEND: the results to the developers, without copying the disk

On an Ultimate (64, or a 1541 Ultimate II/II+ cartridge) with its **command interface** on (its menu: C64 and cartridge settings, Command Interface: enabled), **E** (or SEND in the pop-up) saves the list first when it has changes, then writes it as a new file into the Ultimate's own file system: `/SD/RUN64/RESULTS/TO TEST-001.CHK`, the next one `-002`, and so on (the first number free, up to 250: a send never overwrites one before it; the folders are made when missing). The status line says where it went: `SENT: /SD/RUN64/RESULTS/TO TEST-003.CHK`; or why not, with the Ultimate's words: `NOT SENT: FOLDER 83,...` (no SD card), `NOT SENT: WRITING 72,...`. Then tell us "sent".

Without an Ultimate (or with its command interface off) SEND does nothing but say `NO ULTIMATE: SAVE AND COPY THE DISK`.

On the computer that builds, the results arrive by FTP from the Ultimate (its FTP server on, in its network settings; the host from `U64_HOST`, never looked for on the network):

```
U64_HOST=192.168.x.y make u64watch   # stays running: every 10 s looks into /SD/RUN64/RESULTS,
                                     # fetches each new file into build/results/, reads it
                                     # (checkread.py) and prints the report; Ctrl-C stops it
U64_HOST=192.168.x.y make u64get     # once: the new files (none new: the newest again)
python3 tools/u64get.py --watch 30   # another interval; -H HOST, --dir, --out
```

The round trip: **SEND on the C64 → the watcher fetches → build/results/**, where each file is kept with its report beside it (`build/results/TO TEST-003.CHK.txt`). `tools/u64get.py` reads `.CHK` files with checkread.py and `.RES` files (ISHOWSPEED's) with `tools/speedread.py`; others are only fetched. A file is new when build/results/ has none of the same name and size. When the Ultimate does not answer, the watcher says so once and keeps trying, up to a minute apart.

**common/usave.inc**, for other programs (ISHOWSPEED): `us_send` with A/X the name, Y its length, and two routines of the program, `us_rewind` (the start) and `us_byte` (the next byte, carry set at the end), writes the bytes as `/SD/RUN64/RESULTS/NAME-nnn.EXT` through the command interface's DOS target 2 (target 1 is Minibench's drive U, left where it is): CHANGE_DIR and CREATE_DIR down the path, OPEN_FILE (write, create new: a number taken tries the next), WRITE_DATA in 124-byte pieces, CLOSE_FILE, each command's status read. Carry clear: sent, `us_fn` the name (`us_fnl` long), `us_num` the number, `us_dir` the folder; carry set: A is `US_E_NOULT`, `US_E_DIR`, `US_E_FULL` or `US_E_WRITE`, and `uci_st` (`uci_sn` bytes) the Ultimate's status. The command interface library (`common/uci.inc`, about 300 bytes) is built in, not xdos64's: smaller for one program than the stub's calls, and it works without the core. `US_DIR` (a `.define`) sends elsewhere. The header of the include has the details.

**Untested on a real Ultimate** as of 0.02 (VICE has no command interface): the commands follow the 1541ultimate firmware's DOS target as `common/ult.inc` uses it; the include was run on a 6502 emulator against a model of the command interface (the folders made, the numbering, the pieces, the errors), and CHECKLIST's no-Ultimate path in VICE.

## The round trip: tools/checkread.py

```
python3 tools/checkread.py build/sonido64.d81      # TO TEST.CHK from the disk (c1541)
python3 tools/checkread.py DISK.d81 "OTHER.CHK"    # another list on it
python3 tools/checkread.py "TO TEST.CHK"           # the file itself
    --ascii   the whole list as ASCII text (PETSCII converted back)
    --all     the items that work too
```

It prints the counts, then what to act on: the items **broken**, those **not sure**, the **answers** (and the questions not answered), the **notes** on the other items, and the items still **open**, each with its heading. From a test in VICE (three items marked, an answer, a note):

```
t1.d81: TO TEST.CHK: 35 items: 2 work [x], 2 broken [!], 1 not sure [?], 30 open [ ]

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

- chars14_mac at $2000 (the VIC's bank 0), the pointer's sprite at $27C0; the code below it and after it (the chooser, the files, the scroll bar); variables $4000-$57FF; the lines in 40-byte slots from $5800 (a table of 250 pointers and lengths: inserting a note moves the table, not the text). `cmds/checklist.cfg`.
- The file is read byte by byte (as txed64 reads text) and parsed into lines as it comes; saved line by line.
- A raster IRQ for the frame (the keyboard scan skipped while port 1's lines are pressed, so the 1351's buttons type no keys), as KLANG's.
- Shared: `common/app.inc`, `ports.inc`, `popup.inc`, `chooser.inc` (with `CH_STAY`: a save goes back where the file came from), `usave.inc` (SEND, with `uci.inc`).
