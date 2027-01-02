# run64 FORTRAN

run64 FORTRAN is a small FORTRAN for the C64, part of run64. You type a program, say RUN, and the C64 turns your formulas into machine code and runs it at once. FORTRAN means FORmula TRANslation: it was made in 1957 for scientists, and it is still used today.

## Starting

The disk starts Bench, run64's desktop: `LOAD"*",8,1` and `RUN`. Choose FORTRAN and press RETURN, or a .FOR file to open it in FORTRAN. The manuals open in READ. For the command line, open SYSTEM and choose IMON, then type `FORTRAN`.

- In imon or CLI: `FORTRAN`
- With a program: `FORTRAN GUESS` (loads GUESS.FOR)
- Load it and run it: `FORTRAN GUESS /R`
- From BASIC: `LOAD"FORTRAN.R64",8` and `RUN`

Under its name it shows the room for your program, as BASIC does: `6053 SOURCE, 15882 CODE BYTES FREE` (the text you type, and the machine code RUN makes from it; FORTRAN128 has more); NEW shows it again. The screen says READY. Type this, with RETURN after each line:

```
10 PROGRAM HELLO
20 PRINT *, 'HELLO, I AM A C64!'
30 X = 6 * 7
40 PRINT *, 'SIX TIMES SEVEN IS', X
50 END
RUN
```

The C64 answers HELLO, I AM A C64! and SIX TIMES SEVEN IS 42. EXIT goes back to the shell (or BASIC).

## The editor

Each line starts with a line number, and the lines are kept in number order: 15 goes between 10 and 20.

- Change a line: type it again with its number, or LIST, move the cursor up to it, change it, RETURN.
- Delete a line: its number alone, like `20`.
- A FORTRAN label comes after the line number: in `70 100 CONTINUE`, 70 is the line and 100 the label that `GOTO 100` jumps to.
- Spaces at the start of a line are kept: indent your loops.

Commands:

- `LIST`, `LIST 10-50`, `LIST -50`, `LIST 30-`: show the program (SPACE pauses, RUN/STOP stops)
- `RUN`: compile it and run it
- `NEW`: forget it (save it first!); `NEW "NAME"`: a new program called NAME
- `RENUM`: number the lines 10, 20, 30 again
- `NAMES`, `LIST NAME`, CTRL + G: find where a name is defined; `AUTO`, `ZEROS`, `NUMBERS`: line numbers (below)
- `SAVE "NAME"`: save it as NAME.FOR, a text file (txed64 opens it too)
- `SAVE`: save it again, under the name it was loaded or saved with (also a file opened from Bench); after `NEW`: `?NO NAME ERROR`
- `LOAD "NAME"`: load NAME.FOR; its lines are numbered 10, 20, 30 (`LOADING...` while it reads, a dot more every 25 lines or so: a long program takes a while)
- `MAKE "NAME"`: save a program that runs without run64 FORTRAN
- `DIR`: your FORTRAN programs on the disk; `DIR *`: every file
- `DRIVE 9`: use drive 9 (it starts with the drive it came from)
- `HELP`: a short help; `EXIT` (or `QUIT`, `BYE`): leave
- `RUN "NAME"`: run the program NAME, then come back

**Finding a name**: with the cursor on a name press CTRL + G: the page begins where it is defined, also in a file of an `INCLUDE`. Again: back. `LIST NAME` does the same by name, `NAMES` lists all of them. The main program stays the one that `RUN` and `MAKE` use, whatever part is in the editor.

**Line numbers**: `AUTO` offers the next number after each line (`AUTO 100` from there; RETURN alone ends it, `AUTO` again turns it off). `ZEROS` shows `00100`. `NUMBERS`: files have the numbers in them.

**Keys**: F1 `RUN`, F3 `LIST`, F5 `LOAD"`, F7 `HELP` (the C128's HELP key too), F8 `SAVE` (save again), F2 `DIR`, F4 `DIR *` (every file), F6 `MAKE"` (the line under the banner shows the first five). `RUN "NAME"` runs a program (one MAKE made) and comes back here with your source still there. HOME puts the cursor back where you were typing, C= + HOME at the top left.

**RUN/STOP + RESTORE**: stops a running program and comes back here, the source kept; at the READY prompt it leaves; a program not saved is asked about first: Y saves it, N leaves, RUN/STOP stays. EXIT does not ask. RESTORE alone does nothing.

## Numbers and formulas

A number is a whole number from -32768 to 32767, unless you ask for more (REAL, below). A variable is a name of letters and digits, starting with a letter: X, SCORE, LIVES2. Only the first 6 letters count.

- `+` add, `-` subtract, `*` multiply, `/` divide, `**` power
- `7/2` is 3: division drops the part after the point
- Brackets first, then `**`, then `*` and `/`, then `+` and `-`
- `MOD(17, 5)` is 2, what is left over; `ABS(-4)` is 4
- `MIN(A, B)` and `MAX(A, B)`: the smaller and the bigger

```
AREA = WIDTH * HEIGHT
F = C * 9 / 5 + 32
```

## Numbers with a point: REAL

```
REAL X, Y
X = 2.5
Y = SQRT(X) + X / 3
PRINT *, Y
```

A REAL variable has 9 digits and goes up to 1.7E38, like BASIC's numbers. Say REAL before you use it; every other variable is a whole number (an INTEGER).

- `1.5`, `.5`, `2.` and `1E-3` (0.001) are REAL numbers, `3` is a whole one. `7/2` is 3, but `7/2.0` is 3.5: one REAL makes the answer REAL
- `I = X` drops the part after the point; `NINT(X)` rounds. Above 32767 the C64 says TOO BIG FOR AN INTEGER
- Lists and tables: `REAL T(10)`; `DATA T /1.5, -2/` and `READ *, X` work too
- A function that gives a REAL: `REAL FUNCTION HALF(X)`, with `REAL X` in the line under it. Give it what it expects: `HALF(3.0)`, not `HALF(3)` (TYPE MISMATCH)
- Programs from books: `IMPLICIT REAL (A-H,O-Z)` as the first line makes all names REAL, except those from I to N
- DO counts with whole numbers only

The functions:

- `SQRT(X)`: the square root
- `SIN(X)` `COS(X)` `TAN(X)`: of an angle in radians (180 degrees is 3.14159265)
- `ATAN(X)`, `ATAN2(Y, X)`: the angle back
- `EXP(X)`, `LOG(X)`, `LOG10(X)`: e to the X, the natural logarithm, the one of 10
- `ABS(X)` `MOD(X, Y)` `MIN(X, Y)` `MAX(X, Y)`: as for whole numbers
- `SIGN(X, Y)`: X with Y's sign
- `INT(X)`, `NINT(X)`, `AINT(X)`: cut to a whole number, rounded to one, cut but still REAL
- `REAL(I)`: a whole number as a REAL
- `RAND()`: a random number from 0 up to 1

The old names `ALOG` `ALOG10` `AMOD` `AMIN1` `AMAX1` `FLOAT` `IFIX` work too. REAL is slower than whole numbers, so count with whole ones. On the C128 there is no REAL yet.

## Numbers in two parts: COMPLEX

```
COMPLEX Z
Z = (1.5, -2.0)
PRINT *, Z * Z, CSQRT(Z)
```

A COMPLEX number is two REAL ones, the real part and the imaginary part, in brackets. `+ - * / **` work, also with whole and REAL numbers; `.EQ.` and `.NE.` compare. The program needs a line with COMPLEX in it before it can use them.

- `CMPLX(X, Y)`: one made of two; `REAL(Z)`, `AIMAG(Z)`: its parts; `CONJG(Z)`: the second part's sign changed
- `CABS(Z)`: its size; `CSQRT` `CEXP` `CLOG` `CSIN` `CCOS`: as for REAL (`SQRT(Z)`, `ABS(Z)` and the others do the same)
- `DATA Z /(1.5, -2)/`; `READ *, Z` takes `(1.5,-2)` or two numbers
- `X = Z` takes the real part
- `COMPLEX FUNCTION F(Z)`, `COMPLEX T(10)` and `IMPLICIT COMPLEX (Z)` as with REAL

## Printing and asking

- `PRINT *, 'TEXT', X, 'MORE'`: text and numbers on one line
- A comma at the end keeps the next PRINT or READ on the same line
- `READ *, A, B`: the C64 shows ? and waits for numbers
- Text goes in 'single' or "double" quotes; `'IT''S'` prints IT'S

```
PRINT *, 'HOW OLD ARE YOU',
READ *, AGE
PRINT *, 'NEXT YEAR YOU WILL BE', AGE + 1
```

## Neat columns: FORMAT

A FORMAT says how wide each number is, so that columns line up:

```
REAL M
M = 100
DO Y = 1, 5
  M = M * 1.05
  PRINT 10, Y, M
END DO
10 FORMAT ('YEAR', I3, ' :', F9.2)
```

- `I3`: a whole number, 3 places wide
- `F9.2`: a number with 2 digits after the point, 9 places wide in all
- `E12.4`: with an exponent, 0.1234E+05
- `A8`: a text from the PRINT, 8 wide; `5X`: 5 spaces; `/`: a new line; `'TEXT'`: a text
- `3I5`: three of them; `4(I2,' ')`: four times what is in the ( )
- `$` at the end: stay on the line

Short ones can stand in the PRINT: `PRINT '(3I5)', A, B, C`. To the screen or a file: `WRITE (*,10) Y, M`, `WRITE (2,10) Y, M`. A number too big for its place shows `***`. (On the C128: `I`, `A` and texts.)

## Deciding: IF

Compare with `.EQ.` `.NE.` `.LT.` `.LE.` `.GT.` `.GE.` (or `==` `/=` `<` `<=` `>` `>=`), and join with `.AND.` `.OR.` `.NOT.`

```
IF (AGE .LT. 13) PRINT *, 'YOU ARE A KID'
IF (SCORE .GE. 100) THEN
  PRINT *, 'YOU WIN!'
ELSE IF (SCORE .GE. 50) THEN
  PRINT *, 'NOT BAD'
ELSE
  PRINT *, 'TRY AGAIN'
END IF
```

## Repeating: DO

```
DO I = 1, 10
  PRINT *, I, I*I
END DO
```

- `DO I = 10, 1, -1` counts down; `DO I = 0, 100, 5` counts in fives
- The old way: `DO 20 I = 1, 10` ... `20 CONTINUE`
- `DO WHILE (X .LT. 100)` ... `END DO` repeats while it is true
- `EXIT` leaves the loop; `GOTO 50` jumps to label 50; `STOP` ends the program
- RUN/STOP stops a program that runs forever

## Lists of numbers: arrays

```
INTEGER SCORE(10)
SCORE(1) = 75
SCORE(2) = SCORE(1) + 10
```

The places are numbered from 1.

A table has two numbers: `INTEGER BOARD(40,24)` is 40 across and 24 down, `BOARD(X,Y) = 1` a place in it. The first number can be up to 255.

Starting values: `DATA SCORE /75, 85, 90/, N /3/` puts them in before the program starts (in a table, the first column first: down the X's, then the next Y).

Watch out: nothing checks that a place is inside the list. `SCORE(11)` in a list of 10 changes something else.

## Your own subroutines and functions

Write them after the END of the main program:

```
PROGRAM SQUARES
DO I = 1, 5
  PRINT *, SQ(I)
END DO
CALL STARS(10)
END

INTEGER FUNCTION SQ(N)
SQ = N * N
END

SUBROUTINE STARS(N)
DO I = 1, N
  PRINT *, '*',
END DO
PRINT *
END
```

A function gives back its value by setting its own name. A subroutine is run with CALL, and it can change the variables it is given. Each has its own variables, up to 8 arguments, and none calls itself.

## A program in several files

A long program is easier to work on in parts. Put subroutines into a file of their own, and name it in the main program, after its END:

```
PROGRAM SQUARES
PRINT *, SQ(7)
END
INCLUDE 'MYMATH'
```

RUN and MAKE read MYMATH.FOR from the disk and compile it as if its lines stood there. It is compiled once and kept as MYMATH.OBJ; next time only what changed is. MAKE "NAME" /A compiles all again. A program of several files can be twice as large with MAKE.

- Only the part you work on is in the editor: it loads and saves fast, and all parts together can be far longer than the editor's room
- The way to work: `LOAD "MYMATH"`, change it, `SAVE`, `LOAD "SQUARES"`, `RUN`. RUN reads the parts from the disk, so SAVE first
- An error says which part: `?SYNTAX ERROR IN 20 OF MYMATH.FOR`, line 20 when you LOAD it
- Many programs can use the same part
- A part can have INCLUDEs itself, one level down: handy for a short file of COMMON and PARAMETER lines that every part needs (next section). A FORMAT is looked for in the same file. On the C64 the main program and one part must fit into the editor's room together
- `LOAD "FAIR"` is an example, with the parts SHAPES and TUNES

## Variables for all routines: COMMON and PARAMETER

A subroutine has its own variables. COMMON makes some of them the same ones in every routine that names them:

```
PROGRAM GAME
COMMON /STATE/ LIVES, MAP(10)
LIVES = 3
CALL HIT
PRINT *, LIVES
END
SUBROUTINE HIT
COMMON /STATE/ LIVES, MAP(10)
LIVES = LIVES - 1
END
```

- /STATE/ is the block's name; a block may also have none: COMMON A, B
- What counts is the place in the list, not the name: write the same line in each routine. A different size or type says COMMON MISMATCH
- COMMON comes first in a routine, before anything that does something. INTEGER, REAL and DIMENSION lines go before it
- Room for 8 blocks and 48 variables (an array is one)

PARAMETER gives a number a name, for the routine it stands in:

```
PARAMETER (W = 40, H = 25, N = W*H)
INTEGER SCR(N)
```

- The name works wherever a number does: sizes, DATA, DO
- Whole numbers can use + - * / and the names before; REAL: one number, PI = 3.14159
- It cannot be changed: N = 5 is then a SYNTAX ERROR. Up to 16 in a routine

In a program of several files, put these lines into a file of their own and start every routine with INCLUDE 'STATE'.

## Fun with the C64

- `CALL CLS`: clear the screen
- `CALL COLOR(BORDER, SCREEN)` and `CALL INK(C)`: colours 0-15 (0 black, 1 white, 2 red, 5 green, 6 blue, 7 yellow)
- `CALL LOCATE(ROW, COL)`: where the next PRINT goes (row 0-24, column 0-39)
- `CALL PLOT(X, Y, CH, C)`: put a character at column X, row Y in colour C (CH is a screen code: 81 a ball, 160 a block, 42 a star, 32 a space)
- `CALL SOUND(HZ, T)`: play a note: `CALL SOUND(440, 30)` is the A of a tuning fork for half a second
- `CALL NOTE(HZ)`: start a note and go on at once (the program does not wait); it plays until the next NOTE on its voice, `CALL NOTE(0)` (that voice stops) or `CALL QUIET` (all three stop). With `CALL VOICE(1)` to `VOICE(3)` before it, three notes at once
- `CALL TEXT(X, Y, 'HELLO', C)`: put a text on the screen at column X, row Y in colour C, much faster than LOCATE and PRINT; `CALL PLOTS(X, Y, A, N, C)`: N screen codes from a list A (or a table's row: `B(1,Y)`), as N PLOTs but about 5 times faster. Both stop at the line's end
- `CALL WAIT(T)`: wait T sixtieths of a second
- `RND(6)`: a random number from 1 to 6
- `KEY()`: the key pressed, 0 if none
- `JOY(2)`: the joystick in port 2: 1 up, 2 down, 4 left, 8 right, 16 fire (added together)
- `MOUSE(1)`, `MOUSE(2)`: how far a mouse (a 1351, in port 1) has moved across and down since you last asked; `MOUSE(3)`: its buttons, 1 left, 2 right
- `ITIME()`: the time since RUN, in sixtieths of a second (as BASIC's `TI`): `T = ITIME()`, then later `PRINT *, ITIME() - T`
- `PEEK(A)` and `CALL POKE(A, V)`: read and write memory

More, as BASIC has them:

- `GETKEY()`: waits for a key; `POS()`, `ROW()`: where the cursor is
- `SCREEN(X, Y)`, `SCOLOR(X, Y)`: the character and its colour at column X, row Y
- `BORDER()`, `PAPER()`: the colours; `CALL REVERS(1)`: reverse text to the end of the line
- `CALL VOLUME(V)` (0-15), `CALL WAVE(W)` (16 soft, 32 buzzy, 64 square, 128 noise), `CALL VOICE(N)` (1-3): how the next SOUND sounds
- `ICLOCK(1)`, `ICLOCK(2)`, `ICLOCK(3)`: the clock's hours, minutes, seconds; `CALL CLOCK(H, M, S)` sets it
- `FRE()`: how many bytes are left between your program and its variables
- `CALL SYS(ADDR, A, X, Y)`: run machine code; `IREG(1)` to `IREG(4)`: A, X, Y and the flags after it

```
CALL CLS
DO WHILE (KEY() .EQ. 0)
  CALL PLOT(RND(40)-1, RND(25)-1, 42, RND(15))
END DO
```

## Files

A file keeps numbers after the C64 is switched off, such as a high score:

```
OPEN (2, FILE='HISCORE', STATUS='REPLACE')
WRITE (2, *) SCORE
CLOSE (2)
OPEN (2, FILE='HISCORE')
READ (2, *) BEST
CLOSE (2)
```

- `STATUS='NEW'` makes a new file, `'REPLACE'` writes over an old one, none (or `'OLD'`) reads; `POSITION='APPEND'` adds to the end
- each `WRITE` is a line of the file, each `READ` reads the next line
- `IDOS()`: the drive's answer to the last OPEN: 0 all right, 62 no such file
- `STATUS()`: 64 after the last line was read
- `CALL DOS('S0:HISCORE')`: a command to the drive (here: delete the file)
- `LOAD "HISCORE"` on the disk: a guessing game that keeps its best score

## Programs that run by themselves

`MAKE "STARS"` compiles your program and saves it as STARS. Then type STARS in imon or CLI, or `LOAD"STARS",8` and `RUN` in BASIC: it runs without run64 FORTRAN, and your friends can run it too.

## Notes

- A line that starts with `C ` (C and a space) or `*` is a note for people, and so is anything after `!`. Careful: `C = 1` at the start of a line is a note too, so call that variable something else.
- `PROGRAM NAME` at the start is optional, and so is `INTEGER X` (variables are whole numbers unless you say REAL).

## When something goes wrong

The C64 says what and where, as BASIC does: `?SYNTAX ERROR IN 30` means line 30 has a mistake.

- SYNTAX: a typing mistake, a missing bracket or comma
- UNDEF'D STATEMENT: a GOTO to a label that is not there
- BLOCK: an IF without END IF, a DO without END DO
- NOT AN ARRAY: brackets after a name that is not an array
- ARGUMENT COUNT: a subroutine called with the wrong number of things
- UNDEFINED NAME: a subroutine or function you have not written yet
- DUPLICATE LABEL, REDEFINED: the same label or name twice
- TYPE MISMATCH: a whole number where a REAL is expected, or the other way round; COMPLEX numbers compared with .LT.
- NO COMPLEX DECLARED: `(1, 2)` in a program with no COMPLEX line
- REAL IN DO: DO counts with whole numbers
- DIVISION BY ZERO: while running, something was divided by 0
- ILLEGAL QUANTITY: while running, the root of a number below 0, or the LOG of 0
- OVERFLOW, TOO BIG FOR AN INTEGER: a number got too big
- FORTRAN OVERWRITTEN: a program POKEd where REAL or COMPLEX lives; LOAD FORTRAN again
- OUT OF MEMORY, TABLE FULL: the program is too big
- FILE NOT FOUND: INCLUDE names a file that is not on the disk
- INCLUDE TOO DEEP: a part's part cannot have parts
- COMMON MISMATCH: not the same size or type as in the routine before
- COMMON TOO LATE: it goes first in the routine
- Disk messages are the drive's own, like 62,FILE NOT FOUND,00,00

## Try these

Load an example, LIST it, RUN it, then change it and RUN it again. That's how programmers learn. If you break it, LOAD it again.

- `LOAD "COUNTDOWN"`: a rocket countdown. Start from 20 instead of 10. Make the beeps lower: change 50 to 20.
- `LOAD "DICE"`: rolls two dice until a double six. Make it wait for a double one. Try three dice.
- `LOAD "TEMPS"`: Celsius to Fahrenheit. Go from -40 to 100 in steps of 5. At -40 both numbers are the same: can you see it?
- `LOAD "QUIZ"`: ten times-table questions. Ask 5 questions, or make it harder with RND(20). Add a SOUND when the answer is right.
- `LOAD "MUSIC"`: plays Twinkle, Twinkle, Little Star. Change the notes to play your own tune: 262 is C, 294 D, 330 E, 349 F, 392 G, 440 A, 494 B, 523 the next C.
- `LOAD "CATCH"`: a game. Catch 10 falling stars with the joystick, or A and D. Make the stars fall faster: change WAIT(2) to WAIT(1). Give the stars another colour (the 7 in the first PLOT).
- `LOAD "PRIMES"`: change 200 to 1000 and see how fast the C64 is.
- `LOAD "BREAKOUT"`: knock out the bricks with the mouse, the joystick or Z and X. Make the bat wider (PW = 6 * XS), or the ball faster (S = MIN(LEVEL + 4, 9)). It is in four files: draw your own level in PATTRN, in SCORE.FOR.
- `LOAD "FFT"`: how a computer finds the notes in a sound, step by step. Change the loudness of the three tones (A(1) = 100), or leave the noise out (RND(9) - 5).
- `LOAD "LIFE"`: the Game of Life, with music. G, R and N start a glider, the R-pentomino or a random board; T tweaks it (6 cells flipped), and the run goes on. Change the scale in P (DATA P /...), or the colour (the 13 in PLOTS).
- `LOAD "CURVE"`: a wave that dies away. Change the 10 in EXP to 30, or try COS.
- `LOAD "ROOTS"`: solves A*X**2 + B*X + C = 0. Try 1, -3.5, 1.5, or 1, 2, 5: two COMPLEX ones.
- `LOAD "MANDEL"`: the Mandelbrot set, in about a minute. Look closer: `I * .02 - 1.6` and `J * .03`.
- `LOAD "CIRCLE"`: change R = 11 to R = 5. Use another character than 160 (try 81).

Or start a program of your own:

```
10 PROGRAM MINE
20 PRINT *, 'WHAT IS YOUR LUCKY NUMBER',
30 READ *, N
40 DO I = 1, N
50   PRINT *, 'LUCKY! ',
60 END DO
70 PRINT *
80 END
RUN
```

Then SAVE "MINE" keeps it, and MAKE "MINEPRG" makes it a program of its own.

## On the disk

Each example is there as a text (NAME.FOR, for LOAD) and as a ready program (NAME):

- HELLO: the first program
- TABLES: the times table
- PRIMES: prime numbers below 200
- GUESS: guess my number
- FUNCS: your own functions: GCD and Fibonacci
- CIRCLE: a rainbow disc from X*X + Y*Y <= R*R
- STARS: twinkling stars with sounds
- BOUNCE: a bouncing ball
- PAINT: paint with the joystick
- COUNTDOWN: a rocket countdown with sound
- DICE: roll until a double six
- TEMPS: Celsius to Fahrenheit
- QUIZ: a times-table quiz
- MUSIC: a tune, note by note
- CATCH: a game: catch the falling stars
- BREAKOUT: a game: knock out the bricks (mouse, joystick or keys)
- FFT: the Fast Fourier Transform finds the tones in a sound
- LIFE: Conway's Game of Life that plays its births and deaths as notes
- CURVE, ROOTS: with REAL numbers, a sine wave and a quadratic equation
- SAVINGS: money in a bank, in neat columns with FORMAT
- MANDEL: the Mandelbrot set with COMPLEX numbers
- FAIR: shapes and sounds, a program in three files with SHAPES and TUNES

## What it cannot do

No lists with three dimensions, no FORMAT for READ, no text variables, no functions that call themselves. A program can be about 6.5 KB of text in one file (more with INCLUDE) and 15 KB once compiled with its variables (on the C128 15 KB each).
