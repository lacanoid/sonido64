# READ: a text reader

READ (`cmds/read.s`, `READ.R64`, version 0.02) shows a text file a screen at a time, as `more` and `less` do on Unix, More on the Amiga and Preview on the Mac: for reading, not changing. It is CHECKLIST's reading part without the checklist (the user, 2026-12-12: "checklist is very nice text reader. perhaps we should make a simpler version, for text reading only"), with a small part of Markdown and a button to go on to the editor.

<img src="img/screens/read.png" alt="READ 0.01: README.TXT, the word BACH found" width="640">
<img src="img/screens/read_md.png" alt="READ 0.01: HELP.MD, its headings, bullets, bold, code and links, the last link chosen" width="640">

## Starting it

- From **Minibench**: RETURN on a text: `.TXT` and `.MD` files, and any SEQ or USR file whose extension no other app claims (READ.R64's resource lines, [RESOURCES.md](RESOURCES.md#minibenchs-apps-table--apps)). E in Minibench still opens the file in txed64; in READ, EDIT does.
- From a shell: `READ ["]NAME["] [,S|,U|,P] [/Dn]` ([SHELL.md](SHELL.md#arguments)); without a name, the file chooser first (cancelled: back to the shell).
- On the .d81 only (the .d64 has 19 blocks free, READ is 54): on the .d64 the texts open in txed64 as before (Minibench's built-in rule for SEQ and USR files; its `-APPS` is made without READ). `READ.MD` (in HELP on the .d81 and the CLI disk; `HELP.MD` in TEXTS up to CLI 0.19, the name now the help pages' index, [CLI.md](CLI.md#help)) is a short Markdown help for READ, with links to try; `HELP READ` in CLI opens it.

## The screen

The title bar: the close box, `READ  V0.01`, the file's name, the feedback corner (@). The button bar (row 1): ` OPEN `, ` EDIT `, ` QUIT `, then two small buttons, `/` (find) and `←` (back). The text on rows 2-23, the scroll bar in column 39 when it is longer than a screen. The status line: `ROWS 1-22 OF 140` and where the screen is, `TOP`, `END`, `ALL` or `45%`; messages for a few seconds.

Long lines wrap at a word (a space); a word longer than the row is cut where the row ends. At 40 columns when the whole text fits on one screen, else at 38 (column 0 a margin, 39 the scroll bar). A line of `-` or `=` (two or more) is drawn as a rule, single or double, as CHECKLIST draws a heading's underline.

## Keys and the mouse

| Key | Does |
| --- | --- |
| SPACE, F7 | the next page (21 rows: one stays) |
| F1, B | the page before |
| CRSR down / up | a row on / back |
| HOME | the top |
| CLR (SHIFT + HOME) | the end |
| `/`, C= + F | find: the text typed on the status line (`/ ` and the text, edited as every field: CRSR, DEL, HOME; the last search is there again), RETURN finds it from the top row shown on, case not mattering; at the end, once from the top (`FOUND FROM THE TOP`); the match lit (`COL_SEL`) and shown two rows below the top when it was off the screen |
| N | the next match |
| CRSR right / left | the next / previous link, lit (a `.MD` text) |
| RETURN | open the link lit, when it is on the screen; else the first link on the screen |
| ← | back to the file before (a link or OPEN took you on), at the row it was at; 4 are kept |
| O, F3, C= + O | another file: CHOOSE through xdos64's swap (0.05: with xdos64 0.18 and an REU; READ waits in the REU, its text left where it is, and comes back as it was), else READ's own chooser in its skin; drives 8-11 ([GUI.md](GUI.md#choosing-a-file)) |
| E | EDIT: txed64 on this file |
| Q, RUN/STOP, C= + Q | back to the shell |

The mouse (a 1351 in port 1): the buttons, the close box, the scroll bar (arrows a row, the track a page, both repeating while held; the thumb dragged), a click on a link opens it. There is no wheel. A joystick in port 2 gives the cursor keys and RETURN.

## Markdown, a small part of it

In a file whose name ends in `.MD` (in any other text everything is shown as it is):

| Written | Shown |
| --- | --- |
| `# Title`, `## Part` (up to six `#`) | the text, then a rule under it as long as it: double for `#`, single for `##` and more |
| `Title` then `===` or `---` | the text, then the rule drawn (as in any text) |
| `- item`, `* item` | a bullet, the item's next rows indented under it |
| `**bold**` | in `COL_ON` (light green; orange in dark), the stars hidden |
| `` `code` `` | in `COL_BTN` (light grey; grey), the marks hidden. The C64 has no backtick: SHIFT + * ($C0, shown as a line) is the mark, and `tools/asc2pet.py` makes a `` ` `` into that; $60 is taken too |
| `[text](FILE)` | the text in the link colour (light blue; purple), `(FILE)` hidden. RETURN or a click opens FILE from the same drive (and the directory the text is in; a path as `/DIR/:FILE` works where the drive has them), its type found as it opens (SEQ, then USR, then PRG) |

Not there: tables, images, HTML, nested lists, numbered lists as lists (they show as written), emphasis with one `*` or `_`, a mark that spans lines.

## The file

A text in PETSCII (the lower and upper case set: as `tools/asc2pet.py` makes it from ASCII, CR at each line's end; an LF is left out, so a file from a PC reads too, its cases swapped), SEQ, USR or PRG (a PRG's first two bytes, its load address, are left out). It is opened as its type says (Minibench gives it), else tried as SEQ, then USR, then PRG; the drive's answer when it does not open (`NOT OPENED: 62,FILE NOT FOUND,00,00`), and the text shown before stays.

**A text longer than memory.** READ keeps the text as it was read, up to 26.75 KB (TXT, $6100-$CBFF: 27392 bytes; 27 KB before 0.03), and a table of its rows, up to 1536 rows (each row's start and its flags, 3 bytes). A text longer than that is read up to the room there is and cut at its last whole line; `TOO LONG: ONLY ITS FIRST PART` says so, and at the end the status line says `CUT` instead of `END`. Paging from the disk was not built: a text over 27 KB is rare on a C64 (`MANUAL.TXT` and the others are 1-2 KB, a full 1541 is 170 KB), and the reading would wait for the drive at every page; a later version could read the file again from the start to show the part after (a drive can skip forward, not back).

The file is read 256 bytes a call (LOAD cannot take a SEQ file at an address without losing its first two bytes), each block's LFs left out, the rows made after it: about a second for 30 KB. **Release 0.81**: through xdos64's files library when it is there ([FILEAPI.md](FILEAPI.md), the bus at 1 MHz inside the call only), else READ's own CHRIN loop (`rd_kern`: no room for the stub).

## EDIT: on to txed64

E or EDIT runs txed64 on the same file, the way a shell runs a program with arguments ([SHELL.md](SHELL.md#arguments), [the launcher](SHELL.md#the-launcher)): the command line `//:TXED64.R64 "NAME",T` (T the type it was opened as; `/Dn` when the file is on another drive than READ's) in BUF, COUNT at the arguments, txed64 from READ's drive, then the launcher (xdos64's nucleus when READY is hooked to it, else the tape buffer's: READ carries its resident part, `common/launcher.inc` with `LAUNCH_ONLY`, 188 bytes, and copies it there, the same bytes as every shell's). READ is no shell: it does not name itself to come back to, so txed64, when it quits, goes back to the shell that started READ (Minibench at the same place, CLI), as KEEP already says. Run from BASIC (no shell, READY not hooked), txed64 ends in BASIC. txed64 takes no line number, so it opens at the top, not at the row READ showed (a `/Ln` option in txed64 would do it: on the roadmap).

**READ waits meanwhile** (0.02, with xdos64 0.18 and an REU: `+W`, [XDOS.md](XDOS.md#swapping-a-program-out-to-the-reu)): EDIT keeps READ in the REU ($0800-$4DFF, its code and variables: an 82-page frame) instead, and when txed64 quits READ is back as it was, the file read again (txed64 may have changed it) and shown at the same row, its history (←) and search kept. Without them (or no room), as above.

## Memory

| Where | What |
| --- | --- |
| $0801-$1FFF | the code (the main loop, keys, links, the screen, the rows, the mouse) and the launcher's copy |
| $2000-$27BF | chars14_mac (its $9F the ROM's ←, $E4 a bullet, $E5 the `_`), the pointer's sprite at $27C0 |
| $2800-$40C7 | more code (the scroll bar, files, the file chooser, the line editor, the feedback line, the wheel since 0.03, `chooseswap.inc` since 0.05) and the texts |
| $40C8-$5049 | the variables (the chooser's too) |
| $5100-$62FF | the rows: each row's start (low, high) and flags, 1536 rows ($4F00- before 0.05, $4E00- before 0.03) |
| $6300-$CBFF | the text (26.25 KB; 26.75 before 0.05, 27 before 0.03), BASIC's ROM switched out while READ runs (letters `#TBE`), a CR after it |
| $22-$29, $57-$5C | zero page: BASIC's temporaries (lent to the chooser), its floating point scratch |

`cmds/read.cfg`. The file is 59 blocks (14.5 KB, 0.81's file API 191 bytes more: the code, the font, no gap): CHECKLIST's 72 less the checklist, the answers file, SEND and the pop-up menus. Letters `+PNCEIDAGKJHW #TBE` (turbo-OK: it waits for frames).

## Inside

- A row's flags: the Markdown state where it starts (bold, code, in a link's text), its kind (text, a rule, a heading's rule), whether it goes on from the row before (a wrapped line: it then ends where the next row starts), a bullet's first row, a bullet's next rows. The rows are made once after reading (`build`), at 40 columns and again at 38 when the text is longer than a screen.
- One routine, `md_step`, reads a character with its marks, for both making the rows (so the wrap counts only what is shown) and drawing them, so they agree.
- What is lit (a match, the chosen link) is a range of the text, `hl_a`-`hl_b`, coloured as the rows are drawn.
- A click on a link: the row drawn again without showing (`probe`), the column found in it.
- Shared: `common/app.inc`, `ports.inc`, `chooser.inc` (with `CH_STAY`: the drive stays in the file's directory, so its links are found beside it), `lineed.inc` (the search's field), `feedback.inc`, `launcher.inc` (`LAUNCH_ONLY`).
