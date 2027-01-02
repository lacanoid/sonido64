# run64 COBOL

run64 COBOL is a small COBOL for the C64, part of run64. COBOL (COmmon Business-Oriented Language) was made in 1959 for banks, shops and offices, and it still runs much of the world's money today. It reads almost like English: ADD PRICE TO TOTAL.

You type a program, say RUN, and the C64 runs it.

## Starting

The disk starts Bench, run64's desktop: `LOAD"*",8,1` and `RUN`. Choose COBOL and press RETURN, or a .CBL file to open it in COBOL. The manuals open in READ. For the command line, open SYSTEM and choose IMON, then type `COBOL`.

- In imon or CLI: `COBOL`
- With a program: `COBOL SHOP` (loads SHOP.CBL)
- Load it and run it: `COBOL SHOP /R`
- From BASIC: `LOAD"COBOL.R64",8` and `RUN`

Under its name it shows the room for your program and its data, as BASIC does: `19058 BYTES FREE`; NEW shows it again. With an REU (and xdos64, which Bench loads) it says `19058 BYTES FREE, 18811 TO RUN`: while a program runs, its text waits in the REU, so its data gets the room the text took. The screen says READY. Type this, with RETURN after each line:

```
10 IDENTIFICATION DIVISION.
20 PROGRAM-ID. HELLO.
30 PROCEDURE DIVISION.
40     DISPLAY "HELLO, I AM A C64!".
50     STOP RUN.
RUN
```

The C64 answers HELLO, I AM A C64! EXIT goes back to the shell (or BASIC).

## The editor

Each line starts with a line number, and the lines are kept in number order: 15 goes between 10 and 20.

- Change a line: type it again with its number, or LIST, move the cursor up to it, change it, RETURN.
- Delete a line: its number alone, like `20`.
- Spaces at the start of a line are kept: indent your statements.
- A line that starts with `*` is a note for people, and so is anything after `*>`.

Commands:

- `LIST`, `LIST 10-50`, `LIST -50`, `LIST 30-`: show the program (SPACE pauses, RUN/STOP stops)
- `RUN`: run it
- `NEW`: forget it (save it first!); `NEW "NAME"`: a new program called NAME
- `RENUM`: number the lines 10, 20, 30 again
- `NAMES`, `LIST NAME`, CTRL + G: find where a name is defined; `AUTO`, `ZEROS`, `NUMBERS`: line numbers (below)
- `SAVE "NAME"`: save it as NAME.CBL, a text file (txed64 opens it too)
- `SAVE`: save it again, under the name it was loaded or saved with (also a file opened from Bench); after `NEW`: `?NO NAME ERROR`
- `LOAD "NAME"`: load NAME.CBL; its lines are numbered 10, 20, 30 (`LOADING...` while it reads, a dot more every 25 lines or so: a long program takes a while)
- `MAKE "NAME"`: save a program that runs without run64 COBOL
- `DIR`: your COBOL programs on the disk; `DIR *`: every file
- `DRIVE 9`: use drive 9 (it starts with the drive it came from)
- `HELP`: a short help; `EXIT` (or `QUIT`, `BYE`): leave
- `RUN "NAME"`: run the program NAME, then come back

**Finding a name**: with the cursor on a name press CTRL + G: the page begins where it is defined, also in a file of a `COPY`. Again: back. `LIST NAME` does the same by name, `NAMES` lists all of them. The main program stays the one that `RUN` and `MAKE` use, whatever part is in the editor.

**Line numbers**: `AUTO` offers the next number after each line (`AUTO 100` from there; RETURN alone ends it, `AUTO` again turns it off). `ZEROS` shows `00100`. `NUMBERS`: files have the numbers in them.

**Keys**: F1 `RUN`, F3 `LIST`, F5 `LOAD"`, F7 `HELP` (the C128's HELP key too), F8 `SAVE` (save again), F2 `DIR`, F4 `DIR *` (every file), F6 `MAKE"` (the line under the banner shows the first five). `RUN "NAME"` runs a program (one MAKE made) and comes back here with your source still there. HOME puts the cursor back where you were typing, C= + HOME at the top left.

**RUN/STOP + RESTORE**: stops a running program and comes back here, the source kept; at the READY prompt it leaves; a program not saved is asked about first: Y saves it, N leaves, RUN/STOP stays. EXIT does not ask. RESTORE alone does nothing.

## A COBOL program

A program has parts called divisions:

```
IDENTIFICATION DIVISION.
PROGRAM-ID. SHOP.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 PRICE  PIC 999V99.
01 TOTAL  PIC 9999V99 VALUE 0.
PROCEDURE DIVISION.
MAIN.
    MOVE 2.50 TO PRICE.
    ADD PRICE TO TOTAL.
    DISPLAY TOTAL.
    STOP RUN.
```

- The IDENTIFICATION DIVISION names the program. run64 COBOL does not need it, but it is polite.
- The DATA DIVISION lists your variables, called data items, in the WORKING-STORAGE SECTION.
- The PROCEDURE DIVISION is what the program does. It is made of paragraphs (MAIN. above): a name and a period, then sentences.
- Every sentence ends with a period. A forgotten period is the most common mistake in COBOL!

## Data items and PICTURE

Each data item starts with 01 (or 77), a name, and a PIC (PICTURE) that shows what it holds:

- `PIC 999`: a number with 3 digits (0 to 999)
- `PIC 9(5)`: 5 digits; the number in brackets repeats the 9
- `PIC S999`: a number that can be negative (S for sign)
- `PIC 999V99`: 3 digits, then 2 after the decimal point (V marks where the point is, but it is not shown)
- `PIC X(10)`: 10 letters or other characters
- `VALUE 0` or `VALUE "HI"`: its starting value

PICTUREs for showing numbers nicely:

- `PIC ZZ9`: Z shows a space instead of a leading zero: 7 shows as "  7"
- `PIC ZZ9.99`: a real point is shown: 3.5 shows as "  3.50"
- `PIC -ZZ9`: a minus sign when it is negative

A number item keeps only the digits its PICTURE has: 1234 moved to PIC 99 becomes 34. And a PIC without S forgets the minus sign. That is COBOL's way, so make your items big enough.

Names are made of letters, digits and hyphens, like TOTAL-SCORE. That is why a minus needs spaces around it: `A - B` subtracts, but `A-B` is a name.

A number can have up to 36 digits: `PIC 9(18)`. Numbers of up to 9 digits are much faster.

A list of items: `01 SCORE PIC 999 OCCURS 5 TIMES.` makes SCORE(1) to SCORE(5). The number in brackets can be a sum: `SCORE(I + 1)` is the one after SCORE(I) (spaces around the minus or plus!).

A piece of a text: if `NAME` is `"ADA LOVELACE"`, `NAME(5:4)` is `"LOVE"` (from letter 5, 4 letters) and `NAME(5:)` is `"LOVELACE"` (from 5 to the end). `MOVE "X" TO NAME(1:1)` changes just the first letter.

Items that belong together make a **group**: a name without a PIC, then its items with a higher number in front:

```
01 PLAYER.
   05 NAME  PIC X(10).
   05 SCORE PIC 9(5).
```

`DISPLAY PLAYER.` shows both, `MOVE PLAYER TO BEST-PLAYER.` copies both. With `05 PLAYER OCCURS 10.` there are ten, and `NAME(3)` and `SCORE(3)` belong to the third.

**REDEFINES** looks at the same letters in another way. Twelve month names in one text, seen as a list:

```
01 MONTHS PIC X(36)
   VALUE "JANFEBMARAPRMAYJUNJULAUGSEPOCTNOVDEC".
01 MONTH-LIST REDEFINES MONTHS.
   05 MONTH-NAME PIC X(3) OCCURS 12.
```

## Doing things

- `DISPLAY "TOTAL: " TOTAL.` shows text and items on one line
- `DISPLAY "NAME? " WITH NO ADVANCING.` stays on the same line
- `ACCEPT NAME.` waits for the user to type something
- `MOVE 5 TO A.` and `MOVE A TO B C.` copy values
- `ADD 1 TO COUNTER.` and `ADD A B GIVING C.`
- `SUBTRACT 2 FROM A.` and `SUBTRACT A FROM B GIVING C.`
- `MULTIPLY A BY B.` (B becomes A times B) and `MULTIPLY A BY B GIVING C.`
- `DIVIDE 2 INTO A.` and `DIVIDE A BY B GIVING C REMAINDER R.`
- `COMPUTE AREA = WIDTH * HEIGHT.` for formulas: `+ - * /`, `**` (power) and brackets

## Deciding: IF

```
IF AGE < 13
    DISPLAY "YOU ARE A KID"
ELSE
    DISPLAY "YOU ARE A TEENAGER OR MORE"
END-IF.
```

Compare with `=` `<` `>` `<=` `>=`, or in words: `IS EQUAL TO`, `IS LESS THAN`, `IS GREATER THAN`, `NOT =`. Join with AND, OR and NOT. Other questions: `IF A IS POSITIVE`, `IS NEGATIVE`, `IS ZERO`, `IF NAME = SPACES`.

## Repeating: PERFORM

PERFORM runs a paragraph and comes back:

```
PROCEDURE DIVISION.
MAIN.
    PERFORM SAY-HI 3 TIMES.
    STOP RUN.
SAY-HI.
    DISPLAY "HI!".
```

- `PERFORM SAY-HI.` once
- `PERFORM SAY-HI 3 TIMES.`
- `PERFORM ASK UNTIL ANSWER = 42.`
- `PERFORM SHOW VARYING I FROM 1 BY 1 UNTIL I > 10.` counts I from 1 to 10
- `PERFORM A THRU C.` runs paragraphs A to C

Or put the statements right there, ending with END-PERFORM:

```
PERFORM VARYING I FROM 1 BY 1 UNTIL I > 5
    DISPLAY "LINE " I
END-PERFORM.
```

`GO TO PARA` jumps to a paragraph, `GO TO ONE TWO THREE DEPENDING ON N` to the N-th of them (N another number: it goes on with the next statement), `STOP RUN` ends the program, and RUN/STOP stops a program that runs forever.

## Fun with the C64: CALL

- `CALL "CLS".`: clear the screen
- `CALL "COLOR" USING 0 6.`: border and screen colours 0-15 (0 black, 1 white, 2 red, 5 green, 6 blue, 7 yellow)
- `CALL "INK" USING 1.`: the text colour
- `CALL "LOCATE" USING ROW COL.`: where the next DISPLAY goes (row 0-24, column 0-39)
- `CALL "PLOT" USING X Y CH C.`: a character at column X, row Y in colour C (CH is a screen code: 81 a ball, 160 a block, 42 a star, 32 a space)
- `CALL "TEXT" USING X Y T C.`: a text item or "LITERAL" at column X, row Y in colour C, as DISPLAY shows it but straight onto the screen (much faster, the cursor stays where it is); it stops at the line's end
- `CALL "SOUND" USING 440 30.`: a note: 440 Hz for half a second
- `CALL "WAIT" USING 60.`: wait a second (60 sixtieths)
- `CALL "RANDOM" USING 6 R.`: R becomes a random number from 1 to 6
- `CALL "KEY" USING K.`: K becomes the key pressed, 0 if none
- `CALL "JOY" USING 2 J.`: the joystick in port 2: 1 up, 2 down, 4 left, 8 right, 16 fire
- `CALL "PEEK" USING ADDR V.` and `CALL "POKE" USING ADDR V.`: read and write memory
- `CALL "TIMER" USING T.`: T becomes the time since RUN in sixtieths of a second (BASIC's `TI`); take it twice and subtract
- `ACCEPT T FROM TIME.`: the clock as HHMMSS00 (T a `PIC 9(8)`); `CALL "CLOCK" USING 12 30 0.` sets it to 12:30:00
- `CALL "GETKEY" USING K.`: waits for a key
- `CALL "SCREEN" USING X Y CH.` and `CALL "SCOLOR" USING X Y C.`: the screen code and the colour at column X, row Y
- `CALL "POS" USING C.` and `CALL "ROW" USING R.`: where the cursor is
- `CALL "BORDER" USING B.` and `CALL "PAPER" USING P.`: the colours now
- `CALL "REVERS" USING 1.`: reverse text to the end of the line (0: off)
- `CALL "VOLUME" USING 8.` (0-15), `CALL "VOICE" USING 2.` (1-3), `CALL "WAVE" USING 32.` (16 triangle, 32 saw, 64 pulse, 128 noise): for the SOUNDs after it
- `CALL "FRE" USING F.`: the bytes still free
- `CALL "SYS" USING 49152 A X Y.`: machine code at 49152, with the CPU's A, X and Y from A, X and Y; afterwards the items hold what the registers held (BASIC's ROM is switched out)

## Files on the disk

A file is lines of text on the disk, one record a line. Name it with SELECT and describe its record with FD:

```
ENVIRONMENT DIVISION.
INPUT-OUTPUT SECTION.
FILE-CONTROL.
    SELECT SCORES ASSIGN TO "SCORES".
DATA DIVISION.
FILE SECTION.
FD SCORES.
01 SCORE-REC.
   05 POINTS PIC 9(5).
   05 PLAYER PIC X(10).
WORKING-STORAGE SECTION.
```

- `OPEN OUTPUT SCORES.` makes the file (an old one is replaced), `OPEN EXTEND SCORES.` adds to its end, `OPEN INPUT SCORES.` reads it
- `WRITE SCORE-REC.` writes a line: the record's items side by side, each as wide as its PIC; `WRITE SCORE-REC FROM "TEXT"` writes the text instead
- `READ SCORES AT END MOVE 1 TO DONE END-READ.` reads the next line into the record's items. AT END runs when there is no more (or no file), NOT AT END when a line came; `READ SCORES INTO TEXT-ITEM` gives the whole line too
- `CLOSE SCORES.` (the end of the program closes them too)
- `CALL "DOSERR" USING E.`: the drive's answer to the last OPEN, CLOSE or DOS: a number (0 all right, 62 no such file), or with a text item the whole line, like 62,FILE NOT FOUND,00,00
- `CALL "DOS" USING "S0:SCORES".`: a command for the drive (S0: deletes a file, R0:NEW=OLD renames one)
- `CALL "STATUS" USING S.`: the C64's ST after a READ (64: that was the last line)

Up to 5 files. HISCORE shows them all.

### A record by its number: relative files

A relative file is like a box of numbered cards: card 37 is found at once, and changed without touching the others.

```
    SELECT STOCK ASSIGN TO "STOCK.REL"
        ORGANIZATION IS RELATIVE
        ACCESS MODE IS DYNAMIC
        RELATIVE KEY IS NR
        FILE STATUS IS ST.
```

- `NR` (your own item, like `01 NR PIC 9(4).`) says which card
- `OPEN OUTPUT STOCK.` makes an empty box, `OPEN I-O STOCK.` opens it to read and to change
- `MOVE 37 TO NR. READ STOCK INVALID KEY DISPLAY "NO CARD" END-READ.`
- `WRITE` puts a new card in, `REWRITE` changes one, `DELETE STOCK.` takes one out; `INVALID KEY` runs when that cannot be
- `READ STOCK NEXT AT END ...` goes through the cards in order; `START STOCK KEY IS >= NR.` says from where
- `ST` (`PIC XX`) tells how it went: 00 good, 10 the end, 22 there is one already, 23 there is none, 35 no such file

### dBase files (.DBF)

A file whose name ends in `.DBF` is a dBase III table, the kind PCs have read since 1984 (LibreOffice and Excel still open them): `SELECT PEOPLE ASSIGN TO "PEOPLE.DBF".` and nothing else changes. Each item of the record is a field (FILLER is not): a PIC X is a text field, a PIC 9 a number field. READ fills each item from the field of the same name (`CITY` from CITY), or from the field in the same place when no name matches; records marked deleted are skipped. WRITE adds a record, and CLOSE writes the whole file (with a helper file, DBFTMP0 ... DBFTMP4, while it is open for writing). The letters are stored as a PC has them, so a name typed with SHIFT comes back as a small letter there.

## A program in several files

`COPY NAME.` puts in the lines of NAME.CBL from the disk, as if they stood there. Write what two programs share once, or split a long program: only the part you LOAD takes memory. SAVE a part before you RUN the main program. LOAD "SIGN", RUN it, then LOAD "GUESTS": both COPY GUESTREC.

## Forms on the screen

A form is a screen with words and fields to fill in, like a card in a card box. `AT` puts things where you want them; LINE 1 is the top line, COL 1 the left edge:

- `DISPLAY "SCORE:" AT LINE 5 COL 3.` writes there (and stays there: no new line)
- `DISPLAY "GAME OVER" AT 1215.` is the same as `AT LINE 12 COL 15`
- `ACCEPT NAME AT LINE 5 COL 10.` shows NAME's field there, in reverse, with what NAME holds now. Type to replace it (the first letter clears the field), or move along it with CRSR left and right first to change a letter; DEL, INST, HOME and CLR work too; RETURN when done. A number's field takes only digits (and + - . and space).
- After AT, more with WITH: `WITH REVERSE-VIDEO` (reverse letters), `HIGHLIGHT` (reverse too), `FOREGROUND-COLOR 2` (red letters), `BLANK SCREEN` (clear it first), `BELL` (a beep), `AUTO` (a full field is done at once: `ACCEPT KEY1 AT 2010 WITH AUTO.` with `KEY1 PIC X` takes one key), `SECURE` (stars instead of letters, for a secret)

A whole form at once goes in a SCREEN SECTION, after WORKING-STORAGE:

```
SCREEN SECTION.
01 CARD.
 05 LINE 3 COL 2 VALUE "NAME:".
 05 COL 10 USING NAME REVERSE-VIDEO.
 05 LINE 4 COL 2 VALUE "AGE:".
 05 COL 10 USING AGE.
```

`DISPLAY CARD.` shows it: the words and what NAME and AGE hold. `ACCEPT CARD.` lets you fill in NAME, then AGE: RETURN or CRSR down goes to the next field, CRSR up back, RETURN on the last one ends it. `VALUE` or `FROM` only shows, `TO` only fills in, `USING` does both. Leave out LINE and it stays on the line before; leave out COL and it comes right after the field before.

Some words now belong to COBOL and cannot be names: SCREEN, LINE, COL, COLUMN, BLANK, BELL, AUTO, SECURE, HIGHLIGHT, REVERSE-VIDEO, FOREGROUND-COLOR.

## Programs that run by themselves

`MAKE "SHOPPER"` saves your program with the COBOL system inside it as SHOPPER. Type SHOPPER in imon or CLI, or `LOAD"SHOPPER",8` and `RUN` in BASIC, and it runs without run64 COBOL. It is about 119 blocks, because the interpreter comes along.

## When something goes wrong

The C64 says what and where: `?SYNTAX ERROR IN 70` means line 70 has a mistake (look for a missing period first).

- SYNTAX: a typing mistake, a missing period or word
- PICTURE: a PIC it cannot understand
- ?UNDEFINED and the name: PERFORM or GO TO a paragraph that is not there, or a name used but not in WORKING-STORAGE
- SUBSCRIPT: SCORE(6) when there are only 5, or NAME(5:9) past its end
- DIVIDE BY ZERO: something was divided by 0
- NO PROCEDURE DIVISION: the program has no PROCEDURE DIVISION line
- REDEFINED: the same name twice
- UNKNOWN CALL: CALL with a name it does not know
- FILE NOT OPEN: READ or WRITE a file before OPEN (or after CLOSE)
- OUT OF MEMORY, TABLE FULL, TOO DEEP, TOO COMPLEX: the program is too big
- Disk messages are the drive's own, like 62,FILE NOT FOUND,00,00

## Try these

Load an example, LIST it, RUN it, then change it and RUN it again. If you break it, LOAD it again.

- `LOAD "HELLO"`: asks your name. Make it ask your age too, and say how old you will be next year.
- `LOAD "TABLES"`: the times table. Make it go to 12. What happens to the last column, and why? (Hint: PIC ZZ9.)
- `LOAD "SHOP"`: a shopping bill with 20% tax. Change the tax to 10%. Add a discount when the total is more than 100.
- `LOAD "PIGGY"`: a piggy bank. Add a goal: say how many weeks it takes to save 100.
- `LOAD "GRADES"`: five test scores, the average and the best. Add the worst one too.
- `LOAD "TEMPS"`: Celsius to Fahrenheit. Start from -40: what is special about it?
- `LOAD "GUESS"`: guess the number. Make it 1 to 1000, and count how many tries.
- `LOAD "QUIZ"`: ten times-table questions. Give 2 points for each right answer.
- `LOAD "COUNTDOWN"`: a rocket. Count from 20, and change the sound.
- `LOAD "STARS"`: twinkling stars. Use 81 (a ball) instead of 42, or only red stars (colour 2).
- `LOAD "HISCORE"`: guess the number, and the fewest tries are kept on the disk in HISCORE.DAT. Keep the best three.
- `LOAD "CALENDAR"`: a month as a calendar. Give the weekend a colour of its own.
- `LOAD "FACTOR"`: very big numbers. How many digits has 32 x 31 x 30 ... x 1?
- `LOAD "STOCK"`: a box of cards in a relative file. Add a way to sell: take pieces away from a card.
- `LOAD "POLYSORT"`: watch a big sort: PEOPLE.DAT is cut into sorted pieces, and the pieces are merged on three files, the way computers sorted on tapes. Press 1 to go slowly; SPACE stops it, RETURN does one step. Make it sort 10 records at a time: change each 15 to 10, and the 14 to 9. How many runs and phases now?
- `LOAD "POLYBIG"`: POLYSORT with 60 records in memory, not 15: 3 runs, 2 phases. It needs an REU: without one it stops with `?OUT OF MEMORY`.

- `LOAD "EDITDAT"`: POLYSORT's PEOPLE.DAT as cards on a form (a score, a name, a city, a year). N and P go through them, F finds a name, A adds one, C changes it, D deletes it, Q saves and quits. Add yourself with a score of 999, then run POLYSORT: are you first? Give the NAME field a colour of its own with FOREGROUND-COLOR.
- `LOAD "EDITDBF"` and `LOAD "POLYDBF"`: the same two programs on PEOPLE.DBF, a dBase file; POLYDBF writes SORTED.DBF. LIST them: only the files' names are different. Copy SORTED.DBF to a PC and open it in a spreadsheet.

Or start a program of your own:

```
10 PROCEDURE DIVISION.
20 MAIN.
30     PERFORM 5 TIMES
40         DISPLAY "COBOL IS FUN! " WITH NO ADVANCING
50     END-PERFORM.
60     STOP RUN.
RUN
```

## Keep COBOL's disk in the drive

Forms, .DBF files, relative files, groups, COPY and numbers of more than 9 digits are in the file COBOL.LIB. RUN reads what a program asks for, so COBOL's disk must be in a drive then. With an REU it is read once. Programs made with MAKE do not need it.

## On the disk

Each example is there as a text (NAME.CBL, for LOAD): HELLO, TABLES, SHOP, PIGGY, GRADES, TEMPS, GUESS, QUIZ, COUNTDOWN, STARS, HISCORE, CALENDAR, FACTOR, STOCK, POLYSORT, POLYBIG and EDITDAT (with their PEOPLE.DAT), POLYDBF and EDITDBF (with PEOPLE.DBF), SIGN and GUESTS (with GUESTREC). SHOP is also there as a ready program.

## What it cannot do

No INDEXED files, no EVALUATE, no commas in PICTUREs, no tables in two dimensions, no STRING. A program can be about 12 KB of text.
