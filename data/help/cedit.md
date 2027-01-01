# CEDIT

BASIC's editor made better, resident at $C000 (2 KB). Start it once; it stays till SYS 49155 or a reset.

- CRSR UP on the top row, CRSR DOWN on the bottom row: the line before or after, the screen scrolling (past the last line: empty rows)
- C= + F1, F3, F5, F7: the first page, a page up, a page down, the last page
- HOME: back to where you were typing
- C= + HOME: the screen's top left
- SHIFT + RETURN: the next row, the line does not go in
- C= + RETURN: the line goes in, and an empty row opens below it
- C= + CRSR DOWN: an empty row below it all; C= + CRSR RIGHT: the end of the line
- `LOAD "NAME"[,8]` keeps the name and drive; a SEQ or USR file loads as text (lines 10, 20, ...)
- `SAVE` saves over the file kept (it asks); `LOAD` alone loads it again
- `MERGE "NAME"` a program's lines by number; a text after the last line
- `RENUM [START[,STEP]]` every line (10,10); a program with GOTO 40 and the like is refused (`?GOTO IN` the line): its numbers are not changed
- `_T` text mode, `_B` BASIC mode, `_` what is kept (`_` the back arrow)

Text mode: lines are kept as typed, LIST shows them so, SAVE writes them back without the numbers. RUN is refused; NEW leaves it.

[All the help](HELP.MD)
