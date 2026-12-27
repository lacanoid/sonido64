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
- RUN, RUN 100: compiles, then runs (from line 100)
- NEW, NEW "NAME"
- RENUM: 10, 20, 30 ...; GOTO, GOSUB and THEN follow
- LOAD "NAME", SAVE "NAME", SAVE: .BAS files, text with the line numbers
- DIR, DIR *: the .BAS files, all files; DRIVE 9
- HELP, EXIT (QUIT, BYE)

F1 RUN, F2 DIR, F3 LIST, F4 DIR *, F5 LOAD, F7 HELP, F8 SAVE. RUN/STOP stops a program; RUN/STOP + RESTORE brings back READY, and at READY leaves; a program not saved is asked about first (EXIT does not ask).

A mistake is shown with its line, before the program starts: `?SYNTAX ERROR IN 20`.

## What it knows

- LET, IF THEN, GOTO, GOSUB, RETURN, FOR TO STEP NEXT, DIM, PRINT, POKE, REM, STOP, END
- + - * / and the arrow up, = < >, AND OR NOT
- ABS INT SGN SQR RND SIN COS TAN ATN LOG EXP PEEK, TI, ST; in PRINT also TAB, SPC, CHR$ and "text"
- arrays with one number: A(100), A%(100)

**Not yet**: strings (A$), arrays with two numbers, INPUT, GET, DATA and READ, ON, DEF FN, files, SYS. It says `?CBASIC CANNOT DO THIS YET` with the line.

## Hex numbers

`$` before a number, one to four digits, 0 to 65535. BASIC itself does not know them.

```
10 poke $d020,0
20 for i=$0400 to $07e7:poke i,81:next
```

## Faster

- `A%` is always a whole number, -32768 to 32767. So are the names in a line like `REM ** FI A,B`, which BASIC passes over.
- Whole numbers are fast; fractions and numbers over 32767 gain only half as much again.
- An empty loop used as a pause is much shorter. Wait with TI: `T=TI`, then `IF TI-T<60 THEN` the same line.

## Examples

In the CBASIC folder: MAZE, PRIMES, BALLS, WAVES, MANDEL. In BENCHMARKS the four .BAS files; the same names without .BAS are for BASIC, to compare.
