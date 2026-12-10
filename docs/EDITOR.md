# The text editor (planned)

A screen editor for the C64 for text files and BASIC programs, working the way text editors do in 2026: a cursor that goes anywhere, typing that inserts, RETURN that splits a line, selections, find. Nothing is built yet; this is what we want and what we know so far. The look follows [GUI.md](GUI.md).

## What we want

- **Text files and BASIC programs**, edited as plain screen text in a modern way: no `LIST`, no typing a line number to change a line, no RETURN needed for a change to count.
- **Resident at $C000.** The editor stays in memory. It can be left back to BASIC and entered again (`SYS 49152`), with the text where it was: edit a bit, `RUN` to test, edit some more.
- **No text buffer of its own.** The text is the BASIC program in memory, starting at TXTTAB, in BASIC's own format. BASIC already stores text this way, so what the editor shows is what `LIST`, `RUN` and `SAVE` see, and nothing needs copying when going between the editor and BASIC.
- **Options (toggles):**
  - **Tokenization**: on, keywords are stored as BASIC V2 tokens (needed for real BASIC programs); off, the text is stored as typed (for text files).
  - **Line numbers shown or hidden**: hidden only for text files (tokenization off). A BASIC program always shows its numbers.
  - **Automatic line numbers** (for BASIC too): a new line gets its number by itself, so it need not be typed each time.
- **No automatic renumbering of BASIC programs**: `GOTO`, `GOSUB`, `THEN` and `ON ... GOTO` refer to line numbers, so the editor never changes the numbers of existing BASIC lines by itself.
- **Files**: load and save as a PRG, as BASIC's `LOAD` and `SAVE` do; or as a SEQ (or USR) file of plain text lines, as text files normally are.
- **The ROM font.** No custom character set for now: its 2 KB is too much beside the editor's code at $C000.

## How BASIC stores text

From TXTTAB ($2B/$2C, normally $0801), one record per line:

| Bytes | What |
| --- | --- |
| 2 | link: the address of the next line's record |
| 2 | the line number, 0-63999 |
| n | the text: PETSCII; outside quotes keywords are tokens ($80-$CB, $FF for π) |
| 1 | $00, the end of the line |

Two $00 bytes (a zero link) end the program; VARTAB ($2D/$2E) points just after them, and the variables start there. A line's text cannot hold $00. Lines are kept in order of their numbers.

BASIC's own routines the editor can use (their addresses are in [common/rom.inc](../common/rom.inc), with the other ROM entry points; these are among the undocumented ones):

- **CRUNCH** ($A579): tokenizes the text in the input buffer ($0200), as BASIC does for a typed line (not inside quotes or after `REM` and `DATA`).
- **The keyword table** ($A09E): the keywords, the last letter of each with bit 7 set, in token order: what `LIST` uses to print a token as its keyword.
- **LINKPRG** ($A533): sets every line's link after the text has changed.
- After editing, VARTAB must point after the end, and the variables are cleared (as BASIC does when a line is typed).

## How the editor works (proposed)

**Lines.** Each BASIC line is a line of text. The editor shows the text from TXTTAB, detokenized (tokens printed as keywords) when tokenization is on.

**Editing a line in a buffer.** Moving the rest of the program for every key typed is too slow (up to about 38 KB moved, a good part of a second). So, as BASIC does, the line with the cursor is edited in a buffer; when the cursor leaves the line (or the editor is left), the line is tokenized if that is on and put back into the program in one move. RETURN splits the line in two, DEL at the start of a line joins it to the one before; both put back one or two lines.

**Line numbers.**

- **BASIC programs** (tokenization on): the numbers are shown, at the start of each line, and can be edited; a line moves to its place when its number changes (as in BASIC). With automatic numbers on, a new line (RETURN at the end of a line, or a split) gets the previous line's number plus a step (10 by default), or, when that does not fit before the next line, a number halfway between. When no number fits at all, the new line is made without one and the cursor waits at its start for the user to type a number: the existing lines are never renumbered.
- **Text files** (tokenization off): the numbers can be hidden. They mean nothing to the text, only keep the lines in order, so the editor gives them out freely and may renumber all lines (step 1) when a new line has no room.
- A **RENUMBER** command that also changes `GOTO` and `GOSUB` targets would be a separate, explicit command, not part of editing (open question).

**Text mode (tokenization off).** Lines are stored as typed. Bytes $80-$FF (shifted letters, graphics) would read as tokens to `LIST`, so such text is meant for the editor and for SEQ files, not for BASIC.

**The screen** (ROM font, per [GUI.md](GUI.md)): a title bar with the file name and a mark for unsaved changes; the text; a status line with the line and column, the options (`NUM`, `TOK`), the bytes free, messages. Highlights by reverse video. Both character sets: upper case with graphics for BASIC, lower and upper case for text files (a toggle, C= + SHIFT as usual).

**Long lines.** BASIC lines can be longer than 40 characters (a typed line up to 80; stored ones up to about 250). The editor scrolls sideways rather than wrapping, so a screen line is a text line (open question: or wrap, as the C64's screen editor does).

**Keys** (proposed; the C= commands are the standard ones of [GUI.md](GUI.md)):

| Key | What |
| --- | --- |
| CRSR keys | move the cursor anywhere in the text |
| HOME / CLR | start of the line / of the text |
| F3 / F5 | a page up / down |
| RETURN | split the line (with automatic numbers: the new line numbered) |
| DEL, INST | delete before the cursor, delete under it (or insert a space) |
| SHIFT + CRSR | select |
| C= + O / S | open (load) / save |
| C= + N | new: an empty text (asks first when there are unsaved changes) |
| C= + W | close the file: as new, keeping the options |
| C= + X / C / V | cut / copy / paste |
| C= + Z | undo |
| C= + F, C= + G | find, go to a line |
| F1 | the options on the bottom line, as buttons: tokenization, line numbers shown, automatic numbers |
| C= + Q, RUN/STOP | back to BASIC (the text stays: it is the program) |

Typing always inserts. Mouse (click to place the cursor, drag to select) and joystick as in [GUI.md](GUI.md), if there is room.

## Files

- **PRG**: as BASIC's `SAVE`: the load address (TXTTAB) and the bytes from TXTTAB to VARTAB. Loading as `LOAD"NAME",8`: to TXTTAB, then LINKPRG and VARTAB set.
- **SEQ / USR**: each line's text (detokenized, without the line number) and a carriage return ($0D). Loading makes each text line a program line, numbered from 0 or 10 up, tokenized if that is on.
- On the drive the editor came from ($BA), with the error channel read after every command (as in [GUI.md](GUI.md)). Plain ASCII files (LF line ends, cases swapped) may need a conversion option (open question).

## Memory

| Where | What |
| --- | --- |
| $0801 (TXTTAB) - VARTAB | the text: the BASIC program |
| $C000-$CFFF | the editor: code and its variables, 4 KB |
| $0200-$0258 | BASIC's input buffer: CRUNCH works there |

4 KB is tight for all of the above; the first version will need to choose. Places for more: the line buffer, a clipboard and undo could go between the program's end and the top of BASIC memory (STREND to MEMSIZ, lost when BASIC runs), or in the 8 KB of RAM under the KERNAL ROM at $E000-$FFFF (kept while BASIC runs, read with the ROM switched out).

**Getting it to $C000.** A file saved for $C000 cannot be started from Minibench (it loads everything to $0801: see [RUNNING.md](RUNNING.md)). So the editor's file is a normal program at $0801 with a `SYS` line that copies the editor to $C000, sets the entry (`SYS 49152`, perhaps a key or a BASIC command through a vector such as $0308) and ends with `NEW`, leaving BASIC's memory empty.

## Open questions

- A RENUMBER command (explicit, with `GOTO` and `GOSUB` targets changed): wanted, and does it fit?
- The step for automatic numbers: fixed at 10, or set by the user (as an AUTO command would)?
- Long lines: sideways scrolling or wrapping?
- How to enter the editor: `SYS 49152` only, a key (say F1 at READY), or a command (`EDIT`)?
- Which of selection, clipboard, find and undo fit in the first 4 KB?
- Mouse and joystick: the code is in `common/ports.inc`, but it needs a sprite and room.
- ASCII files: convert on load and save, or not?
