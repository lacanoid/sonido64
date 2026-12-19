# txed64, the text editor

A screen editor for the C64 for text files and BASIC programs, working the way text editors do in 2026: a cursor that goes anywhere, typing that inserts, RETURN that splits a line, selections, cut and paste, find, undo. **Version 0.06 is built** (`txed/`, below: The first version); the rest of this page is what we have decided and what is still open. The look and the keys follow [GUI.md](GUI.md) (user interface abstractions), files and memory [SYS.md](SYS.md) (system abstractions).

<img src="img/screens/txed64.png" alt="txed64 0.33: HELLO, a BASIC program, its long lines not wrapped" width="640">

## What is built (0.06)

The TPA build, the way the section Two builds calls likelier: **the editor moves itself to the top of the TPA** ($7400-$9FFF: the code, about 10.4 KB; $7800 before the line editor, $7600 before the feedback corner (0.32), 2026-12-12; its variables, buffers and tables at $C000-$C613, in EDITOR: not in the tape buffer, where the shells' launcher is when xdos64 is not loaded), and **the text is the BASIC program at $0801**, so it has $0801-$73FF (about 27.6 KB) and what the editor leaves behind is the program BASIC sees.

- `TXED64 ["]NAME["][,P|,S|,U] [/Dn]`, or from Minibench (EDIT). A PRG (or, without a type, a file starting with $01 $08) is a BASIC program: tokenized, its numbers shown, saved as a PRG. A SEQ or USR file is text: one line each (CR ends a line, LF is dropped, lines over 250 bytes are cut), numbers hidden, saved as its type (USR for a new one).
- The cursor anywhere (CRSR keys, HOME the line's start, CLR the text's start, F3 / F5 a page); typing inserts; DEL; RETURN splits the line (BASIC: the new line numbered, the step as below); DEL at a line's start joins it to the line before; INST makes the next key go in as its code. Long lines wrap at 40 columns (39 while the scroll bar is shown), or (an option) each line stays one row and the screen scrolls sideways with the cursor.
- The line with the cursor is edited spelled out and put back when the cursor leaves it: tokenized by the editor's own tokenizer and lister (RESLST, BASIC's rules). For BASIC the line number is part of the line's text: typed, changed or deleted like the rest (no number: the line keeps its own).
- Text is shown in the lower and upper case set (SHIFT + C= switches it; BASIC's set again on quitting).
- RUN/STOP quits when nothing is unsaved (else it says `NOT SAVED: C= + S SAVES, C= + Q QUITS`).
- **The title bar** as the other ROM-font programs' ([GUI.md](GUI.md#the-title-bar-row-0)): in the title colour (`COL_TITLE`: light blue; grey in a dark build; `make TITLE_COLOR=n`), the close box (`*`), the name and `*` when unsaved, then `=` stripes to the end.
- **Looks like Minibench (mb64)**: the ROM font, reversed: black ink on white paper, a grey border, messages and prompts in yellow (`common/theme.inc`; `make THEME=dark`: white ink on black, [GUI.md](GUI.md#light-and-dark)); the cursor is the one character not reversed.
- **A scroll bar** in column 39 while the text is longer than the screen, as Minibench's: the arrows scroll a line, the track a page (both repeat while the button is held), the thumb is dragged; its size is the share of the lines on the screen. The cursor stays where it is while it is on the screen, else it goes to the nearest line that is. With the bar the text is 39 columns wide, without it 40: the lines wrap again when it comes or goes (a width kept in a variable, `tw`, for 80 columns later).
- **Buttons** on row 23, as Minibench's: NEW, OPEN, SAVE, F1 OPTIONS, UP, DOWN (a page), QUIT, their keys in yellow (COL_KEY); a click does what the key does.
- Mouse (a 1351 in port 1, `common/ports.inc`): a click in the text puts the cursor there; the close box at the top left (`*` in yellow, COL_CLOSE, before the title) quits as C= + Q. While a button is pressed keys are dropped (the KERNAL's scan reads port 1's lines as keys).
- C= + S saves (the name asked on the status line, the current one there, edited with CRSR left/right, typing inserts, DEL, HOME; the cursor a reversed cell; [GUI.md](GUI.md#typing-text), 0.29), C= + O opens (the file chooser: GUI.md, Choosing a file; the drive is left in the file's directory, so a save goes back there), C= + N a new text, C= + Q back to BASIC or Minibench (asking first when there are unsaved changes, `*` in the title).
- **Line numbers right-aligned** (BASIC and LINES): in 5 columns, spaces before them; a digit typed in those spaces goes in front of the number. **Hex** (an option): 4 hex digits, typed and shown, for resource files. A number over 65535 is taken as 65535; in BASIC, over 63999 as 63999. LINES may use 0-65535.
- **The options page** (F1 or the OPTIONS button), over the text: the mode (T, L, B), line wrap (W) and hex line numbers (H), by key or a click; RETURN, F1, RUN/STOP or a click elsewhere go back. Further options go there too.
- **The cursor after the number** (0.34): in LINES and BASIC a line starts with its number, right-aligned in 5 columns, and a space; at the top of a text (a new one, a mode switched, a file opened) the cursor goes after them, where the text starts. At column 0 it was in the spaces before the number, so what was typed went in front of it (an empty text switched to BASIC: `PRINT 1  10`).
- **Three modes**, shown on the status line, chosen on the options page: TEXT, LINES, BASIC; the whole text converted at once, in one pass (about 6 seconds for a 17 KB program, 300 lines). **TEXT**: lines without numbers, saved as a SEQ or USR file. **LINES**: numbered lines stored as typed (not tokenized), saved as a PRG at their own load address ($A000 for a new one), the links set for that address: a resource file ([RESOURCES.md](RESOURCES.md)). Since 2026-12-13 a resource file's lines are REMX lines (the REM token, X and a space before the text) after a line 0 `PRINT"RUN64 RESOURCE":END`: LINES shows the token as one character, BASIC mode as `REMX` (and keeps the rest as typed), so one is easier to change in BASIC mode. **BASIC**: numbered and tokenized, saved at $0801. Going from TEXT the lines are numbered 10, 20, 30 ..., unless every line already starts with a number (BASIC typed as text: `10 PRINT 1`): then those numbers are the lines' (0.34; before, `10 REM` became `20 10 REM`); but text that came from BASIC or LINES keeps its numbers (a line added in TEXT gets the one before's + 1, and the line it was split from keeps its own), so GOTO and GOSUB still find their lines; going from BASIC the editor first checks that the spelled-out text fits.
- Opening: a PRG at $0801 is BASIC, a PRG elsewhere is LINES (also without a type, when a link follows the address); SEQ and USR files are TEXT.
- **Drawing**: a key redraws only what changed: the cursor's line; moving to the next or the previous line puts the old cursor back and draws the new line, scrolling the screen up or down when it leaves it; the title and the buttons only when they change. BASIC's keywords are spelled out through a table of where each starts in the ROM's list. So the cursor keeps up with the key repeat (about a frame a key); before 0.08 every move to another line redrew all 22 rows (about 12 frames).
- Not yet: selections, cut and paste, undo, find, go to, RENUMBER, the other options, ASCII conversion, the resident build, dragging to select.

![TXED64 in memory, as loaded and running](img/diagrams/editor_memory.svg)


![Lines in memory, and the three modes](img/diagrams/editor_lines.svg)


## What we want

- **Text files and BASIC programs**, edited as plain screen text in a modern way: no `LIST`, no typing a line number to change a line, no RETURN needed for a change to count. What you see is what is stored.
- **Two builds** (below): an ordinary program in the TPA, built first, and a version resident at $C000 that stays in memory, can be left back to BASIC and entered again with the text where it was: edit a bit, run, edit some more.
- **No text buffer of its own.** The text is the BASIC program in memory, starting at TXTTAB, in BASIC's own format. So what the editor shows is what `LIST`, `RUN` and `SAVE` see, and nothing needs copying when going between the editor and BASIC.
- **Options (toggles):**
  - **Tokenization**: on, keywords are stored as BASIC V2 tokens (for BASIC programs); off, the text is stored as typed (for text files). Switching it converts the whole text at once (every line tokenized, or every line spelled out), so the screen does not change: WYSIWYG.
  - **Line numbers shown or hidden**: hidden only for text files (tokenization off). A BASIC program always shows its numbers.
  - **Automatic line numbers** (for BASIC too): a new line gets its number by itself, so it need not be typed each time.
- **Line numbers are the user's**: any number, in any order, repeated if wanted (as in a directory listing). A new line goes where the cursor is, whatever its number. The editor never renumbers BASIC lines by itself (`GOTO`, `GOSUB`, `THEN`, `ON ... GOTO` refer to them).
- **Moving text around** with cut and paste; deleting by selecting and pressing DEL.
- **Long lines wrap**, so everything can be seen.
- **Files**: PRG (as BASIC's `LOAD` and `SAVE`), or SEQ / USR text files, with ASCII conversion as an option.
- **The ROM font.** No custom character set for now: its 2 KB is too much beside the editor's code.

## Two builds

The same source, built two ways (a setting in the editor's config file, as Minibench's MB_QUIT):

| | TPA build (`txed64`), first | Resident build (`txed64r`), later |
| --- | --- | --- |
| Where the editor is | at the top of the TPA ($7400-$9FFF), moved there from $0801 at the start; its code may be larger than 3 KB | $C000-$CBFF, 3 KB, outside BASIC's memory (the core has $CC00-$CFFF) |
| Where the text is | at TXTTAB ($0801): it is the BASIC program | at TXTTAB ($0801): it is the BASIC program |
| Starting | `LOAD` and `RUN`, or from Minibench like any program (EDIT: with a file); a file opened with C= + O | `SYS 49152` after its loader has put it there; EDIT from Minibench |
| Leaving | C= + Q asks to save, then ends: back to BASIC or Minibench; the text stays as the BASIC program until something else is loaded | back to BASIC with the text kept; `SYS 49152` returns |
| Running the program | C= + R (0.29), back at the same place or at the error | C= + R, and back at the error |

What does not apply to the TPA build: re-entering and checking a text BASIC may have changed, `SYS 49152`, the 3 KB limit, installing at $C000. Both builds share the editing itself, the tokenizer and lister, files, undo, the clipboard and the screen.

In the TPA build the text does not start at $0801, so saving a PRG writes the load address $0801 and the lines' links as they would be there (relinked for $0801 on the way out), and loading one relinks it for where the text is. Later the TPA build could also run the program: point TXTTAB at the text, hook $0300, RUN, and come back to the editor's code below it.

**Where the text and the editor go: two other ways** (to decide before the TPA build is written):

- **The editor moves itself to the top of the TPA.** Loaded at $0801 like any program, it copies its code just below MEMSIZ (assembled for that address, for example $8800-$9FFF), lowers MEMSIZ to its start so BASIC's strings stay below it, and leaves the text at $0801. The text is then the BASIC program exactly as in the resident build: `RUN` works, a PRG saved or loaded needs no relinking, a program that expects $0801 (a `SYS 2061` stub) runs. It lives as long as nothing loads over it, and BASIC programs run from it do not touch it. This makes the TPA build and the resident build alike, apart from the address (and `SYS`), and is the likelier choice.
- **TXTTAB is moved** after the editor's code (as in the table above). BASIC runs a program wherever TXTTAB points, so `RUN` works there too; what does not is a program that assumes $0801 (machine code after a `SYS 2061` line), and every PRG saved or loaded is relinked.

## How BASIC stores text

From TXTTAB ($2B/$2C, normally $0801), one record per line:

| Bytes | What |
| --- | --- |
| 2 | link: the address of the next line's record |
| 2 | the line number, 0-63999 |
| n | the text: PETSCII; outside quotes keywords are tokens ($80-$CB, $FF for π) |
| 1 | $00, the end of the line |

Two $00 bytes (a zero link) end the program; VARTAB ($2D/$2E) points just after them, and the variables start there. A line's text cannot hold $00.

**How long a line can be.** Nothing in the format limits a line: there is no length byte, a line ends at its $00, and RUN reads the text with a 16-bit pointer. But the ROM routines that walk a line index it with the Y register (8 bits): LNKPRG (relinking, called after every change and after LOAD) and LIST. So a line must stay under 256 bytes with its 4-byte header: the editor keeps lines to **at most 250 bytes** as stored (tokenized). A longer line in a text file being loaded is cut there, and the user is told.

**Tokenizing and spelling out.** BASIC's CRUNCH ($A579) only works in its input buffer: it reads the line from BUF ($0200) and writes the tokens back over it, and BUF is 89 bytes, with the KERNAL's file tables and keyboard buffer right after it. LIST spells tokens out only by printing them (CHROUT). Neither works on a buffer of our own. So the editor has its **own tokenizer and its own lister**, short loops over BASIC's keyword table (RESLST, $A09E: the keywords in token order, the last letter of each with bit 7 set), on the editor's line buffer. They follow BASIC's rules: no tokens inside quotes or after `REM` and `DATA`; at each place the first keyword in the table's order that matches is taken, as CRUNCH does (so a variable named `TOTAL` becomes `TO` and `TAL`, as in BASIC).

**Other ROM routines used:** LNKPRG ($A533) to relink after a change. After editing, VARTAB points after the end, and the variables are cleared (as BASIC does when a line is typed). Their names come from [common/sys.inc](https://github.com/lacanoid/sonido64/blob/main/common/sys.inc) (see [SYS.md](SYS.md)).

**Line numbers out of order.** BASIC itself is fine with them for running straight through, but `GOTO` and `GOSUB` search from the start for the first line whose number is not below the target (FNDLIN), and a line typed at `READY` is put in by its number. With numbers out of order or repeated, those can go to the wrong line: the user's choice, and the editor does not warn about it.

## How the editor works

**Lines on the screen.** Each BASIC line is a text line, spelled out when tokenization is on. A line longer than the screen wraps onto the next screen rows (after the number column, so the text stays in its column); the cursor moves through the wrapped rows as through one line. With wrap off (an option) each line is one row, and all of them scroll sideways together to keep the cursor on the screen.

**The number column.** From none (hidden, text files only) to 5 digits, as narrow as the text allows: as wide as the widest number in the text. Numbers right aligned, one space between the number and the text. A line's number is edited by moving the cursor into it and typing; it may be any number 0-63999.

**Editing a line in a buffer.** Moving the rest of the text for every key typed would be too slow (up to about 38 KB moved, a good part of a second). So the line with the cursor is edited in a buffer, spelled out; when the cursor leaves the line (or the editor is left, or a command needs the text), the line is tokenized if that is on and put back into the program in one move. RETURN splits the line in two, DEL at the start of a line joins it to the one before.

**Automatic numbers.** With them on, a new line (RETURN, or a split) gets the previous line's number plus a step, whatever comes after it. The step is the difference between the previous line and the one before it (so a text numbered 100, 105, 110 goes on with 115); a step of 0 is fine (two lines with the same number: the new one gets it too); when there is no step (no line before it, or the numbers go down), it is 10. Off, a new line gets the same number as the line before it (every BASIC line must have one; repeats are allowed), shown in the number column, to be changed by the user if wanted.

**RENUMBER** (F7): the one way existing numbers change, and only when asked. It asks on the status line for the first number and the step (10, 10), renumbers the whole text and changes the targets of `GOTO`, `GOSUB`, `THEN`, `ON ... GOTO / GOSUB`, `RUN` and `LIST` to match. With numbers repeated or out of order, a target goes to the line `GOTO` would have found (the first whose number is not below it, as FNDLIN does), so the program runs as before.

**Selections, cut and paste** (as in [GUI.md](GUI.md)): SHIFT + CRSR selects, across lines; DEL deletes the selection, typing replaces it; C= + X cuts, C= + C copies, C= + V pastes at the cursor. Pasted lines keep their numbers.

**Undo**: C= + Z, as many steps back as memory allows: a log of the changes (the lines as they were), kept in the free part of the TPA after the text (below). Running the program uses that memory for its variables, so in the first version undo starts afresh after a run.

**Find** (C= + F): case does not matter; with tokenization on, the search text is tokenized too, so keywords match as keywords. **Go to** (C= + G): by line number (the first line with it), or by position (the n-th line).

**Characters.**

- The character set: C= + SHIFT switches between upper case with graphics and lower case with upper case, as usual; the editor starts in the one the screen is in.
- C= + a letter is a command outside quotes; inside quotes it types the letter's graphic character, as BASIC programs need.
- Control codes in strings (colours, cursor moves, clear screen): INST makes the next key go in as its code, as Ctrl-V does elsewhere; the status line shows `CODE` until that key is pressed (INST again or RUN/STOP cancels). Codes are shown reversed, as the C64 shows them in quote mode.

**Running from the editor** (built in the TPA build, 0.29). C= + R (in BASIC mode; in TEXT or LINES the status line says `C= + R RUNS BASIC: F1, THE MODE`) puts the line back, keeps the editor's place (its line, its top line, the column), hooks BASIC's error vector IERROR ($0300, as the shells' launcher does: READY comes through it too, with X $80), and RUNs the program (RUNC, STXTPT, NEWSTT, as the launcher). BASIC's top, MEMSIZ, is the editor's start ($7400) while the editor is there (set at its start, put back on quitting), so the program's strings stay below the editor. When the program ends (READY, END, RUN/STOP + RESTORE), its screen stays as it left it, `PRESS A KEY` (reversed) on a line under what it printed, until a key (0.32, the user: "should pause after basic run"), so its output can be read; then the editor's screen comes back at the same place; with an error (RUN/STOP's BREAK too, as BASIC reports it), at the line BASIC was reading (the last line starting before TXTPTR: line numbers can repeat), that line at the top, and BASIC's words on the status line: `DIVISION BY ZERO ERROR IN 20`. The hook takes itself out first, so a shell's hook (Minibench's) is there again. **A program that writes into the editor** ($7400-$9FFF, the chooser under BASIC at $A000, the variables at $C000) breaks it: the editor then cannot come back. Not built: RUN/STOP held at the end staying in BASIC. Tested in VICE: `10 PRINT 1`, `20 X=1/0`, C= + R: back on line 20 with the message; a program without errors: back at the same line and column; C= + Q then: MEMSIZ $A000 again.

**The resident build's plan** (not built). A key (C= + R) puts the line back, saves the editor's place, hooks $0300 (as Minibench's launcher does: see [RUNNING.md](RUNNING.md)) and RUNs the program. When it ends, the editor comes back at the same place; when it ends with an error, the editor opens at the line where the error happened (found by the address BASIC was reading, since numbers can repeat) and shows the error on the status line. RUN/STOP held at the end stays in BASIC.

**Leaving and coming back** (resident build). C= + Q or RUN/STOP leave to BASIC, with the line put back; `SYS 49152` comes back: the one way in, no hooks into BASIC. BASIC may have changed the text meanwhile (lines typed, LOAD, NEW), so the editor keeps its place as a position (the n-th line, the column), never as an address, and checks it against the text when it comes back.

**Unsaved changes.** A checksum of the text when it was loaded or saved; when it differs, the text counts as unsaved (marked in the title bar; C= + Q, W, N and O ask first). This also catches changes made from BASIC. Erring towards "unsaved" is fine (a change undone by hand still counts).

**Saving is quick.** C= + S asks for the name every time on the status line, as [GUI.md](GUI.md) describes (Typing a name), with the current name already there: RETURN saves (C= + S, RETURN), or change the name first to save under another one. RUN/STOP cancels. On the drive the text came from.

**The screen** (ROM font; layout and meanings as in [GUI.md](GUI.md)): the title bar with the close box, the file name and the unsaved mark; the text; the status line with the line and column, the options (`TOK`, `NUM`, `AUTO`), `CODE` while INST waits for a key, the bytes free, messages and questions. Highlights (selection, buttons) by reverse video.

## Keys

The C= commands are the standard ones of [GUI.md](GUI.md).

| Key | What |
| --- | --- |
| CRSR keys | move the cursor anywhere in the text |
| C= + CRSR → | the end of the line (as a PC's END, which the C64 lacks; 0.29) |
| HOME / CLR | start of the line / of the text |
| F3 / F5 | a page up / down |
| RETURN | split the line (with automatic numbers: the new line numbered) |
| DEL | delete before the cursor, or the selection |
| INST | the next key goes in as a control code (`CODE` on the status line) |
| F7 | RENUMBER |
| SHIFT + CRSR | select |
| C= + O | open (load): the file chooser |
| C= + S | save: the name prompt with the current name, RETURN to save |
| C= + N | new: an empty text (asks first when there are unsaved changes) |
| C= + W | close the file: as new, keeping the options |
| C= + X / C / V | cut / copy / paste |
| C= + Z | undo |
| C= + F, C= + G | find, go to a line |
| C= + R | run the BASIC program, and come back (0.29): at the same place, or at the line of an error with its words on the status line |
| C= + SHIFT | switch the character set |
| F1 | the options page (built): the mode (TEXT, LINES, BASIC), line wrap, hex line numbers; later automatic numbers, ASCII conversion |
| C= + Q, RUN/STOP | back to BASIC (the text stays: it is the program) |

Typing always inserts. The mouse places the cursor with a click (built); dragging to select and the joystick come later, if there is room.

## Files

As in [SYS.md](SYS.md):

- **PRG**: as BASIC's `SAVE`: the load address (TXTTAB) and the bytes from TXTTAB to VARTAB. Loading as `LOAD"NAME",8`: to TXTTAB, then LNKPRG, and VARTAB set.
- **SEQ / USR**: each line's text (spelled out, without the line number) and a carriage return ($0D). Loading makes each text line a program line, numbered 0, 1, 2 ... (text files) or 10, 20, 30 ... (tokenization on), tokenized if that is on. A $00 byte is dropped and a line over 250 bytes is cut, and the user is told how many.
- **ASCII conversion** (an option): cases swapped, LF line ends.
- The file name typed as in [GUI.md](GUI.md); the file chooser (`common/chooser.inc`) in the TPA build, a build setting leaves it out for a smaller version; the resident build has none (it would not fit). Opening from Minibench's list (above) is the other way.
- Text files are saved as **USR** (a user file, [SYS.md](SYS.md)), BASIC programs as PRG; no extension is added: `.txt` only when the user types it.
- **The type in the name**: `NOTES,S` opens or saves a SEQ file, `NOTES,U` a USR file, as the drive's own syntax, so both kinds can be worked with. Without one, saving makes USR, and opening tries the name as it is, then with `,U` (as KLING).
- **Options as arguments**, as pip takes them, after the file's name: `/A` ASCII (cases swapped, LF line ends), `/T` tokenization on (loading text as a BASIC program, saving it spelled out), `/N` line numbers on (the columns shown, automatic numbering). Example: `TXED64 NOTES,S /A`.
- On the drive the editor came from ($BA), with the error channel read after every command; a file that exists is scratched first, then saved.
- **Through the file API** (release 0.81, [FILEAPI.md](FILEAPI.md)): reads and writes 256 bytes a call (`common/fbuf.inc`), xdos64's files library when it is there, else the stub (`common/fstub.inc`); that code (FCODE, 499 bytes) is copied to EDITOR after the variables ($C642) at the start, its block is EDITOR's last page ($CB00). Since 0.41 the chooser's directory too: `f_dir` through `common/fdir.inc` (`CH_FDIR`), the same listing, at 1 MHz only inside the calls.

## Memory

The first version works with the RAM a plain C64 has, no hidden areas:

| Where | What |
| --- | --- |
| $C000-$CBFF | resident build: the editor (code, variables, the line buffer), 3 KB |
| $CC00-$CFFF | the core and the nucleus ([SYS.md](SYS.md), Resident and transient): not the editor's |
| TXTTAB - MEMSIZ ($0801-$9FFF) | the TPA (see [SYS.md](SYS.md)). Resident build: the text from TXTTAB to VARTAB, then free. TPA build: the text from TXTTAB to VARTAB, then free, then the editor at $8000. In both, the undo log and the clipboard in the free part, from the top down |

The undo log and the clipboard share the free TPA with the text: as the text grows, the oldest undo steps are dropped, then (with a warning) the clipboard. Running the program takes the free TPA for its variables, so both start afresh after a run, in the first version.

Later (see [SYS.md](SYS.md)): the RAM under the ROMs and I/O, an REU, and the clipboard kept on disk so it lasts, also between sessions.

**Getting it to $C000** (resident build). A file saved for $C000 cannot be started from Minibench (it loads everything to $0801: see [RUNNING.md](RUNNING.md)). So the editor's file is a normal program at $0801 with a `SYS` line that copies the editor to $C000 and starts it with an empty text (`NEW`); or, started from Minibench, ends and leaves it resident (below).

## With Minibench

**EDIT.** Minibench offers EDIT (a button and a key) on SEQ, USR and PRG files.

**Opening a text** (RETURN) is READ's since 2026-12-12 (txed64 0.33): on the .d81 `READ.R64` claims `.TXT .MD ,S ,U` ([READ.md](READ.md)), txed64 only `.CFG .BAT .CMD .BAS`; E in Minibench, and EDIT (E) in READ, still open a text in txed64 (`//:TXED64.R64 "NAME",T`). On the .d64, which has no READ, RETURN on a text opens txed64 as before (Minibench's built-in rule).

- **TPA build**: EDIT runs `txed64` with the file's name as its argument ([SHELL.md](SHELL.md), Arguments), from the current drive and directory (or Minibench's own, where txed64 is); the editor loads the file and opens it: a PRG as BASIC text (tokenized), a SEQ or USR file as text. Without an argument it starts with an empty text. Quitting (C= + Q, asking to save first) returns to Minibench, which shows the file just edited.
- **Resident build**: Minibench and the text both live at $0801, so the editor, resident at $C000, loads the file itself. Running `TXED64R` from Minibench installs it at $C000 and ends, back to Minibench, which then finds the editor's signature at $C000. EDIT gives the machine back as for running a program and starts the editor at $C000 with the file's name (the same command line in BUF); the editor loads it into the TPA (over Minibench). Quitting ends through BASIC, so the launcher loads Minibench again. C= + R works as without Minibench: the editor's own $0300 hook brings it back.

## Fonts

The editor starts with the ROM font, upper or lower case as the screen is. Fonts are a user interface abstraction with build-time variants ([GUI.md](GUI.md)); the editor uses the ROM variant, and could later be built with chars14_mac if memory allows.

## Building and testing

- The source in `txed/`, the program `txed64` (as `bench`), its version in `txed/version.inc`, on screen in the title bar; `common/` for what is shared.
- The ROM font variants ([GUI.md](GUI.md), Fonts): their names files, and `common/text.inc` taking the highlight from the variant.
- Tests: the tokenizer and the lister run on many lines in the 6502 interpreter (tokenize, spell out, compare: the line must come back unchanged, as LIST would show it); the editor itself in VICE with `tools/vicetest.py`.

## Open questions

- Resident build: does the code fit in **3 KB** at $C000-$CBFF (the core has $CC00-$CFFF)? To be measured on the TPA build: if its code is over about 2.5 KB (leaving room for the variables and the 250-byte line buffer), the resident build leaves something out, or brings parts in through the nucleus (SYS.md), or puts them under the ROMs.
