# CEDIT: BASIC's editor, made better

The user (2026-12-19): "our own version of this, with scrolling and load/save (remembers file name) like in other languages", "try squishing basedit in 2k at $c000 so DRIVERS remain free", "disables tokenization. and provides text file save/load", "and renum and merge", "basedit can be called cedit (console or commodore edit)". Built in 0.82 (CEDIT 0.01; `cmds/cedit.s`, help page `data/help/cedit.md`). A full-screen editor is [txed64](EDITOR.md); CEDIT keeps BASIC's own screen editor and adds to it.

## Using it

`LOAD "CEDIT",8` and `RUN` (or from Bench or CLI: BIN): CEDIT goes to $C000, says `CEDIT 0.03 ON. SYS 49155 OFF` and does a NEW. Started again: `CEDIT IS ON`. Off: `SYS 49155`, or a reset. `SYS 49152` shows the mode and the file kept. RUN/STOP + RESTORE and RUN leave it on.

| Key or command | What |
| --- | --- |
| CRSR UP on the top row | the line before the first one on the screen, listed at the top (the screen moves down) |
| CRSR DOWN on the bottom row | the line after the last one on the screen, at the bottom (the screen scrolls); past the last line, or no numbered line on the screen: the key as usual (an empty row comes in) |
| C= + F1, F3, F5, F7 | the program's first page, a page up, a page down, its last page |
| HOME | (0.03; the user: "goes back to input field where current input started") the cursor back to where this input began: the row BASIC waited on, after its prompt, also when the screen has scrolled since; scrolled away, the bottom row. After CLR or a page, where the cursor was put then. In quotes: a character, as in BASIC |
| C= + HOME | the screen's top left, as HOME was |
| RETURN | the line goes in |
| SHIFT + RETURN | the next row, nothing goes in (the C64's own) |
| C= + RETURN | the line goes in, and an empty row is put in below it to write the next one on |
| C= + CRSR DOWN | an empty row below everything on the screen; none left: the screen goes up |
| C= + CRSR RIGHT | the cursor after the last character of its line (two rows: the whole line) |
| `LOAD "NAME"[,DRIVE]` | the name and drive kept; a SEQ or USR file is read as text: text mode |
| `LOAD` | the file kept, again |
| `SAVE "NAME"[,DRIVE]` | as BASIC's (text mode: the text, as SEQ); the name kept |
| `SAVE` | `SAVE "NAME" ON 8? Y/N`: Y scratches the file and saves it again (as the languages do), in its type |
| `MERGE "NAME"[,DRIVE]` | BASIC mode: a program's lines put in by number (BASIC's own line insert: the same number replaces); text mode: a text appended after the last line, numbered on by 10; the file kept stays |
| `RENUM [START[,STEP]]` | every line, 10 and 10 if not given; over 63999: `?ILLEGAL QUANTITY`, nothing changed. BASIC mode: see below |
| `_T`, `_B`, `_` | text mode, BASIC mode, what is kept (`_` is the back arrow) |

The drive is the one last used, at first the one CEDIT was loaded from (8 if lower). A name with `$`, `*` or `?` goes to BASIC as typed and is not kept; so does a LOAD or SAVE with more after the drive (`,8,1`).

**Text mode.** A numbered line is stored as typed, not tokenized, after the number and one space (more spaces are kept: indentation); LIST shows it as it is; RUN says `?TEXT` and runs nothing; NEW or `_B` leave it. A text file is read in lines numbered 10, 20, ... (room to insert between them): CR ends a line, LF is dropped (a file with LF alone comes in as one long line), a line longer than 250 characters is split, an empty line is kept as one shifted space (BASIC's line links need a character; SAVE writes it empty again). SAVE writes each line's text and a CR, without the numbers. A SEQ is saved as SEQ, a USR as USR; a new name as SEQ. Tested: a text loaded, a line changed, saved: only that line differs (c1541's copy).

**RENUM in BASIC mode** renumbers the lines but not the numbers in them. The user (2026-12-19): "no need to fix the goto targets, perhaps...". So it first looks for a line that uses a line number: GOTO, GOSUB, THEN, RUN, LIST or GO TO followed (after spaces, TO, `-`) by a digit, not in quotes or after REM (ON ... GOTO 10,20 is a GOTO with a digit). If there is one, nothing is changed and that line is shown: `?GOTO IN 20 GOTO 40`. A program with no such line (straight code, `GOTO A`) is renumbered as a text is. Fixing the targets did not fit in 2 KB (about 430 bytes in the first build); the check takes about 85, made room for by sharing code.

**The C= keys.** The KERNAL's C= table gives CRSR UP ($91) for C= + CRSR DOWN and CRSR LEFT ($9D) for C= + CRSR RIGHT; CEDIT takes those with C= alone held (SHFLAG 2). C= + CRSR UP is not done: CRSR UP is SHIFT + CRSR DOWN, and C= + SHIFT is the case switch (HOME is the top row). C= + HOME gives CLR ($93) too, so SHFLAG tells it from SHIFT + HOME. The row where the input began is CEDIT's own (INROW, set each time IMAIN waits): the KERNAL has one too, LXSP, and counts it down at each scroll, but halves it at every new line; so CEDIT sets LXSP to 0 before each character and adds what the scroll made of it.

## Memory and hooks

| Where | What |
| --- | --- |
| $C000-$C5E7 | CEDIT's core and variables; free to $C5FF |
| $C600-$C7FF | the slot, 512 bytes: the part in use. $C800 up (DRIVERS) untouched |
| $D000-$D5FF | under the I/O: the three parts, 512 bytes each: scrolling and pages; text files; RENUM and MERGE. Copied into the slot when wanted (13 ms) and summed: one a program wrote over says `?FILE DATA ERROR`; start CEDIT again. RES_MEM has E and I set ([SYS.md](SYS.md)) |
| $0302-$0309 | BASIC's vectors IMAIN, ICRNCH, IQPLOP, IGONE, the old ones kept and put back by `SYS 49155` (if IMAIN is still CEDIT's); RESTORE leaves these vectors |
| $0200-$0258 | BUF: the name in hand at BUF+2 (where BASIC's LOAD and SAVE find it), the drive's answer at BUF+48 |
| zero page | FREKZP $FB-$FE; BASIC's $03-$06, $09-$0A, $0C-$0D, $10-$11, $14-$15 (LINNUM), $22-$23, $2A, between BASIC's statements; the tape's $AA-$AB, $B0-$B1, $B4, $B6; TXTPTR while a command or the screen is read |

- **IMAIN**: BASIC's direct mode waits for its line here: CEDIT reads the keys as the KERNAL's input loop does (the cursor blinking, the key taken out of the buffer with LP2) and does the scrolling and C= keys itself (not in quote mode; C= from SHFLAG, the line's end from PNT and LNMX); RETURN and SHIFT + RUN/STOP go on to BASIC's INLIN. While a program is merged, each of its lines in turn.
- **ICRNCH**: a direct line is tokenized by BASIC, then checked for LOAD, SAVE, NEW, RUN, the back arrow, MERGE, RENUM; a bare LOAD or SAVE is rewritten (`LOAD"NAME",08`) for BASIC to run. In text mode a numbered line is copied as typed.
- **IQPLOP**: in text mode LIST prints every byte as it is.
- **IGONE**: at a program's first statement, if its letters ([SYS.md](SYS.md), the letters) have a space, `#` and an E (it writes EDITOR: txed64, SCREEN's programs), CEDIT turns itself off first. SCREEN FULL or BITMAP (their part in EDITOR): CEDIT does not start (`CEDIT: SCREEN USES $C000`). FBLINE keeps what it lends ($C100-$CBFF) and puts it back.

The drive's answer is read after every file (printed unless it starts with 0); the command channel is taken out of the KERNAL's table (LDTND) rather than closed, since closing it closes every file on the drive.

**ROM routines used** ([ROM.md](ROM.md), `common/rom.inc`): KERNAL CHROUT, GETIN, PLOT, SETNAM, SETLFS, OPEN, CLOSE, CHKIN, CHKOUT, CHRIN, CLRCHN, LOAD; the KERNAL's LP2, SETPNT, MOVLIN, CLRLN and its table LDTB2 (moving the screen down a row, as its insert does); BASIC's LINPRT, LINGET, CHRGET (and CHRGOT, its second entry), LNKPRG, READY, INSLIN (the main loop's line insert, $A4A2), LISTCH (LIST's print, $A6F3), the keyword table RESLST, and through the vectors its MAIN, CRUNCH, QPLOP, GONE.
