# run64 CBASIC

CBASIC is Compiled BASIC: you type a program as in the C64's own BASIC, say RUN, and it is turned into machine code first. The same program with the same results, but loops, IF, GOSUB, PEEK and POKE go 7 to 29 times as fast.

## Starting

Choose CBASIC in Bench and press RETURN, or a .BAS file to run it. In CLI or imon: `CBASIC`, `CBASIC MAZE` (loads MAZE.BAS) or `CBASIC MAZE /R` (loads and runs it).

```
10 for i=1 to 10
20 print i;i*i
30 next
run
```

## The editor

It is the one FORTRAN has. A line with a number goes into the program, a number alone deletes that line. CRSR up at the top of the screen and down at the bottom scroll the listing.

- LIST, LIST 100, LIST 100-200
- NAMES: the lines that name a place: a REM alone in its line, DIM, DEF FN. NAMES S: those with a name that begins with S
- LIST DRAW: from the first such line with DRAW in it, `1000 REM DRAW THE SCREEN`. A REM is a bookmark. The options, `REM ** FI A`, are not counted
- RUN, RUN 100: compiles, then runs (from line 100)
- RUN "NAME": runs a program from the disk, one of MAKE's or any other, then comes back to your text (below)
- NEW, NEW "NAME"
- RENUM: 10, 20, 30 ...; GOTO, GOSUB and THEN follow
- AUTO, AUTO 100: the next number is offered after each line (RETURN alone ends it, AUTO again turns it off). ZEROS: numbers as 00100
- CTRL + G: to the line whose number is under the cursor (GOSUB 1000), or that defines the name there; again: back
- MAKE "NAME": a program of its own on the disk (below)
- LOAD "NAME", SAVE "NAME", SAVE: .BAS files, text with the line numbers. LOAD reads BASIC's own programs, too; SAVE "NAME" then writes a .BAS file
- DIR, DIR *: the .BAS files, all files; DRIVE 9
- HELP, EXIT (QUIT, BYE)

F1 RUN, F2 DIR, F3 LIST, F4 DIR *, F5 LOAD, F6 MAKE, F7 HELP, F8 SAVE. RUN/STOP stops a program; RUN/STOP + RESTORE brings back READY, and at READY leaves; a program not saved is asked about first (EXIT does not ask). HOME puts the cursor back where you were typing, C= + HOME at the top left.

A mistake is shown with its line, before the program starts: `?SYNTAX ERROR IN 20`.

## What it knows

All of BASIC V2 but SAVE, VERIFY, LIST, CONT, NEW and `RUN 10` in a program, and on the C64 `SYS` with more than the address:

- LET, IF THEN, GOTO, GOSUB, RETURN, ON, FOR TO STEP NEXT, DIM, PRINT, INPUT, GET, DATA, READ, RESTORE, DEF FN, POKE, SYS, CLR, RUN, REM, STOP, END
- + - * / and the arrow up, = < >, AND OR NOT
- ABS INT SGN SQR RND SIN COS TAN ATN LOG EXP PEEK FRE POS, TI, TI$, ST, TAB, SPC
- OPEN, CLOSE, PRINT#, INPUT#, GET#, CMD, WAIT, USR
- LOAD "NAME",8,1: machine code, a font; then the program starts again with its variables, as in BASIC
- LEN LEFT$ RIGHT$ MID$ STR$ VAL ASC CHR$, + joins strings
- arrays of numbers, whole numbers and strings: A(100), A%(20,20), A$(5,5,5)

`LOAD "NEXT",8` in a program MAKE made goes on with that program, as in BASIC (RUN in the editor cannot: it would load over your text).

**Not there**: RS-232 (device 2), SAVE, VERIFY. It says `?CBASIC CANNOT DO THIS` with the line.

## A program of its own

`MAKE "MAZE2"` writes the program as machine code, 36 blocks and more; an older file of that name is replaced. It runs without CBASIC: from Bench, CLI or with LOAD and RUN in BASIC. What it printed stays on the screen when it ends; the colours go back.

From CLI: `CBASIC MAZE.BAS MAZE2 /M` makes it and comes back to CLI; without the second name it is MAZE.CMP.

## Another program, and back

`RUN "MAZE2"` runs a program file and comes back to CBASIC: the text, its name and whether it is saved are as they were. Start CBASIC from Bench or CLI for this (else `?NO SHELL`).

- With a RAM expansion (REU) and xdos64 any text is kept.
- Without one up to about 8000 characters. A longer one is loaded again from its file; if it is not saved, CBASIC asks first (Y goes on and loses it).
- `?SOURCE LOST`: the program used the memory the text was in. SAVE first when you are not sure.

## Lines for BASIC itself

What follows `::` on a line is not compiled: BASIC does it when the program runs, as slowly as always. It is for what CBASIC does not know, such as commands added to BASIC (these not tried yet).

```
10 a=5:n$="hi"
20 ::print a;n$:a=a*2
30 print a
```

- Simple variables are the same on both sides: A, A%, A$.
- Arrays and DEF FN are not: BASIC has its own there. A line that uses one of the program's arrays is refused.
- `FOR` and `NEXT` must both be on the line.
- Not after `::`: GOTO, GOSUB, RETURN, RUN, THEN with a line number, READ, DATA, RESTORE, CLR, NEW, LIST, CONT, LOAD, SAVE. It says `?CBASIC CANNOT DO THIS` with the line. Hex numbers are BASIC's `?SYNTAX ERROR` there.
- BASIC gets 1 KB for its variables, arrays and strings, and the program is about 1.5 KB larger in memory. A program without `::` stays as it was.

## Larger programs

- With a RAM expansion (REU) and started from Bench or CLI, RUN keeps your text there: programs up to about 18,000 characters.
- Without one the text and the compiled program share the memory: about 8000 characters. A larger program: `NO ROOM BESIDE THE TEXT: TRY MAKE`. MAKE takes up to 18,000 as well; run the program it writes.

`COMPILING...` shows a block that fills up and the lines done, then the time it took.

## The screen

- PRINT @X,Y;"HI" prints at column X (0-39), line Y (0-24). It may stand anywhere in a PRINT.
- PLOT X,Y,CH,C puts screen code CH there in colour C; without C in the colour of the text.

```
10 print chr$(147);@15,11;"hello"
20 for i=0 to 39:plot i,13,81,i and 15:next
```

## Hex numbers

`$` before a number, one to four digits, 0 to 65535. BASIC itself does not know them.

```
10 poke $d020,0
20 for i=$0400 to $07e7:poke i,81:next
```

## Faster

- `A%` is always a whole number, -32768 to 32767. So are the names in `REM ** FI A,B` (below).
- Whole numbers are fast; fractions and numbers over 32767 gain only half as much again.
- An empty loop used as a pause is over much sooner. `REM ** DL` keeps its time, or wait with TI: `T=TI`, then `IF TI-T<60 THEN` the same line.

## Options in a REM

BASIC passes over them, so the program still runs there. Put them at the start.

- `REM ** FI A,B`: A and B are always whole numbers, as `A%`.
- `REM ** DL` (delay loops): an empty loop, `FOR I=1 TO 500:NEXT`, takes as long as in BASIC.
- `REM ** KF $3000-$3FFF` (keep free): the program stays out of this memory, where you POKE sprites, letters or a picture. Several with commas, up to 8; `12288-16383` will do, too.

Where a program may keep such things: $1300 to $8FFF, for RUN only with an REU (else your text is there), or in a program MAKE wrote. $A000 to $BFFF only in a program MAKE wrote. $0800 to $12FF, $9000 to $9FFF and $C000 to $CFFF never: CBASIC's own part is there. Without KF your data at $3000 may well land on the program itself.

## Examples

In the CBASIC folder: PHONE (a phone book in a file), WORDS (guess the word), NAMES (sorts them), CLOCK, MAZE, PRIMES, BALLS, WAVES, MANDEL. All but CLOCK run in BASIC as well, to compare: `LOAD"BALLS.BAS",8` and RUN there. BALLS, PRIMES and MANDEL say how long they took. In BENCHMARKS the six .BAS files; the same names without .BAS are for BASIC, to compare.

## On the C128

`CBASIC128` is the same in the C128's own mode, in 40 or 80 columns: the same programs, 9 to 38 times as fast as BASIC 7 where there are loops, IF, GOSUB, PEEK and POKE. What differs:

- Of BASIC 7's own words it has: `DO LOOP WHILE UNTIL EXIT`, `ELSE`, `BEGIN BEND`, `GETKEY`, `SLEEP`, `SCNCLR`, `FAST SLOW`, `RESTORE 100`, `SYS A,X,Y,Z`, `HEX$ DEC INSTR XOR`; `BANK 0` and `BANK 15` change nothing. They work as in BASIC 7.
- BASIC itself does these, with your values: `SPRITE MOVSPR SPRCOLOR SPRSAV`, `COLOR CHAR WINDOW WIDTH`, `VOL SOUND PLAY ENVELOPE TEMPO FILTER`, `PRINT USING`, `PUDEF`, `STASH FETCH SWAP`, `RREG`, the disk commands (`DOPEN DCLOSE APPEND RECORD DIRECTORY CATALOG SCRATCH RENAME COPY CONCAT COLLECT HEADER BACKUP BLOAD BSAVE DCLEAR`), and `JOY BUMP POT PEN RSPRITE RSPPOS RSPCOLOR RWINDOW RCLR RGR RDOT ERR$ DS DS$`.
- When a program ends, its sprites go, sound stops and the window is the whole screen again.
- **Drawing**: `GRAPHIC DRAW BOX CIRCLE PAINT LOCATE SCALE SSHAPE GSHAPE`, `CHAR` too. With `RUN` and with `MAKE`. Such a program has 10,752 bytes for itself and its data; `GRAPHIC CLR` in it shows the text, but gives no memory back. The pictures are BASIC 7's, and it draws them: `KALEIDO` is 1.7 times as fast.
- Not there: `TRAP`, `RESUME`, `COLLISION`, `POINTER`, `DLOAD`, `DSAVE`, `DVERIFY`, `BOOT`. `RUN` says `?CBASIC CANNOT DO THIS`.
- A `LOOP` without `DO`, a `DO` without `LOOP` or a `BEGIN` without `BEND` is said before the program starts.
- `LOAD"FISH"`: a game with sprites and sound (40 columns); `LOAD"HEXVIEW"`: memory in hex; `LOAD"KALEIDO"`: lines in eight mirrors.
- After `::` you have BASIC 7's language, with up to 16 of your variables in the line; `DEF FN` there may use its own variable only.
- Text up to 8,930 characters; RUN needs no REU.
- In 80 columns PLOT and PRINT @ go to column 79. POKEs to the screen at 1024 show only in 40 columns.
- `POKE 53296,1` is the C128's 2 MHz: twice as fast, for 80 columns (the 40-column screen is unreadable until `POKE 53296,0`).
