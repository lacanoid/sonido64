# RUN64 FORTRAN: reference manual

Everything run64's FORTRAN understands, each thing with a short example. Version 0.29 (C64), 0.31 (C128). To learn by doing, begin with the [short manual](../../../languages/manual.md) that is also on the disk; how it works inside is in [FORTRAN.md](../FORTRAN.md).

FORTRAN (FORmula TRANslation, 1957) turns formulas into machine code. This one is a small FORTRAN 77 with some of FORTRAN 90: `DO` ... `END DO`, `DO WHILE`, `==`, free lines without columns.

**Contents**

- [A first program](#a-first-program)
- [How a program is written](#how-a-program-is-written): lines, names, remarks, the order of things
- [Kinds of values](#kinds-of-values): INTEGER, REAL, COMPLEX, LOGICAL, texts
- [Declarations](#declarations): [INTEGER, REAL, COMPLEX, LOGICAL](#integer-real-complex-logical), [DIMENSION](#dimension), [IMPLICIT](#implicit), [PARAMETER](#parameter), [COMMON](#common), [DATA](#data)
- [Formulas](#formulas): [arithmetic](#arithmetic), [comparing](#comparing), [logic](#logic)
- [Deciding and repeating](#deciding-and-repeating): [IF](#if), [DO](#do), [DO WHILE](#do-while), [EXIT](#exit), [GOTO](#goto), [CONTINUE](#continue), [STOP](#stop)
- [Printing and asking](#printing-and-asking): [PRINT](#print), [READ](#read), [FORMAT](#format)
- [Files](#files): [OPEN](#open), [WRITE](#write), [READ](#read-from-a-file), [CLOSE](#close)
- [Routines](#routines): [PROGRAM](#program), [SUBROUTINE](#subroutine-and-call), [FUNCTION](#function), [RETURN](#return), [INCLUDE](#include)
- [Functions](#functions): [numbers](#numbers), [REAL](#functions-for-real), [COMPLEX](#functions-for-complex), [the machine](#functions-for-the-machine)
- [Subroutines for the C64](#subroutines-for-the-c64): [screen](#the-screen), [sound](#sound), [the rest](#the-rest)
- [Error messages](#error-messages)
- [Limits](#limits), [the C64 and the C128](#the-c64-and-the-c128), [what standard FORTRAN has more](#what-standard-fortran-has-more)

## A first program

Start FORTRAN (from Bench, or `FORTRAN` in CLI) and type:

```
10 PRINT *, 'HOW MANY',
20 READ *, N
30 DO I = 1, N
40   PRINT *, I, I*I
50 END DO
60 END
RUN
```

The numbers in front belong to the [editor](EDITOR.md): they keep the lines in order, as in BASIC, and are not part of the program. `SAVE "SQUARES"` keeps it, `MAKE "SQUARES"` makes a program that runs without FORTRAN. From here on, examples are shown without those numbers, as they are in the file.

## How a program is written

- One statement on a line, in capital letters, up to 80 characters. Spaces may stand anywhere between words, so indent as you like.
- **Names** have letters and digits and begin with a letter: `X`, `SCORE`, `LIVES2`. Only the first 6 characters count: `LONGNAME` and `LONGNAMES` are the same variable.
- **Remarks**: anything after `!`; a whole line that begins with `*`, or with `C` and a space. So do not call a variable `C` at the start of a line.
- **Labels** are numbers at the start of a line (after the editor's own number) that `GOTO`, `DO` and `FORMAT` refer to. They count in their own routine only.
- **Order** in a routine: its first line (`PROGRAM`, `SUBROUTINE`, `FUNCTION`), `IMPLICIT`, the declarations, `COMMON`, `DATA`, the statements, `END`.
- Every variable is 0 when the program starts.

```fortran
PROGRAM NOTES
* THIS IS A REMARK
C SO IS THIS
WIDTH = 8      ! AND THIS
PRINT *, WIDTH * 2
END
```
```text
 16
```

## Kinds of values

| Kind | Values | Written |
| --- | --- | --- |
| `INTEGER` | whole numbers, -32768 to 32767 | `42`, `-7` |
| `REAL` (C64) | 9 digits, up to 1.7E38 | `1.5`, `.5`, `2.`, `1E-3` |
| `COMPLEX` (C64) | two REAL numbers, the real and the imaginary part | `(1.5, -2.0)` |
| `LOGICAL` | true or false; kept as 1 and 0 | `.TRUE.`, `.FALSE.` |
| text | only in quotes, to print: there are no text variables | `'HELLO'`, `"IT'S"`, `'IT''S'` |

**A variable that is not declared is an INTEGER**, whatever its first letter (standard FORTRAN makes those from A to H and O to Z REAL; [IMPLICIT](#implicit) gives you that).

Whole numbers that get too big start again at the other end, without a word:

```fortran
PRINT *, 32767 + 1, 300 * 300
END
```
```text
 -32768 24464
```

## Declarations

### INTEGER, REAL, COMPLEX, LOGICAL

Say what kind of value a variable holds, and how many places an array has. Before the first statement that does something.

```
INTEGER name, name(size), name(columns, rows), ...
```

```fortran
INTEGER SCORE(10), BOARD(40,25)
REAL X
LOGICAL DONE
SCORE(1) = 75
BOARD(3,2) = 81
X = 2.5
DONE = .TRUE.
PRINT *, SCORE(1), BOARD(3,2), X, DONE
END
```
```text
 75 81 2.5 1
```

- The places of an array are numbered from 1. An array has one or two sizes; the first of two is at most 255.
- Nothing checks that a place is inside the array: `SCORE(11)` changes something else.
- In a subroutine, an array that is an argument is declared too: `INTEGER A(1)` is enough for one size; with two sizes give the real ones, `INTEGER B(40,25)`.

### DIMENSION

Only the sizes; the kind stays what it was.

```fortran
DIMENSION A(3)
A(2) = 5
PRINT *, A(2)
END
```
```text
 5
```

### IMPLICIT

What undeclared names are, by their first letter. The first line of a routine; each routine needs its own.

```fortran
IMPLICIT REAL (A-H, O-Z)
X = 1
N = 7
PRINT *, X / 3, N / 2
END
```
```text
 .333333333 3
```

`IMPLICIT COMPLEX (Z)` works too. With `IMPLICIT NONE` at the start of a routine every name in it must be declared, else `?NOT DECLARED ERROR`. The names in the brackets after `SUBROUTINE` or `FUNCTION` are not checked.

### PARAMETER

A name for a number that does not change. It works wherever a number can stand: in sizes, in `DATA`, in `DO`.

```
PARAMETER (name = value, name = value, ...)
```

```fortran
PARAMETER (W = 40, H = 25, N = W*H, PI = 3.14159)
INTEGER SCR(N)
REAL R
R = 2
SCR(N) = 7
PRINT *, N, SCR(N), PI * R**2
END
```
```text
 1000 7 12.56636
```

- A whole number may be worked out with `+ - * /` from numbers and the names before it; no brackets. `*` and `/` go first.
- A REAL one is a single number, with a minus or not. A name declared `REAL` may get a whole number.
- It belongs to the routine it stands in, up to 16 in each. Setting it (`N = 5`) is a `?SYNTAX ERROR`.

### COMMON

Variables that several routines share. Without it, each routine has its own and gets others only as arguments.

```
COMMON name, name(size), ...
COMMON /block/ name, name(size), ...
```

```fortran
PROGRAM GAME
COMMON /STATE/ LIVES, MAP(10)
LIVES = 3
CALL HIT
PRINT *, LIVES, MAP(2)
END
SUBROUTINE HIT
COMMON /STATE/ LIVES, MAP(10)
LIVES = LIVES - 1
MAP(2) = 77
END
```
```text
 2 77
```

- What counts is **the place in the block, not the name**. Use the same line everywhere; a different kind or size is `?COMMON MISMATCH`.
- A block may have a name between slashes, or none. A program can have 8 blocks and 48 variables in them, an array counting as one.
- It stands before anything that does something, and after the declarations of its variables (`?COMMON TOO LATE`, `?REDEFINED`).
- In a program of several files, put the lines into one small file and [INCLUDE](#include) it in every routine.

### DATA

Values that variables have when the program starts.

```
DATA name /value, value, .../, name /.../
```

```fortran
INTEGER A(3), T(3,2)
REAL X
DATA A /10, 20, 30/, N /5/, X /-1.5/
DATA T /1, 2, 3, 4, 5, 6/
PRINT *, A(3), N, X, T(3,1), T(1,2)
END
```
```text
 30 5 -1.5 3 4
```

- A table is filled with the first number running fastest: `T(1,1)`, `T(2,1)`, `T(3,1)`, `T(1,2)`, ...
- Each value is written out: `3*0` for three zeros is not known.

## Formulas

### Arithmetic

| Sign | Meaning | Example |
| --- | --- | --- |
| `**` | power | `2**10` is 1024 |
| `*` `/` | times, divided by | `7/2` is 3, `7/2.0` is 3.5 |
| `+` `-` | plus, minus | |

Brackets go first, then `**`, then `*` and `/`, then `+` and `-`. So `-2**2` is -4.

```fortran
F = 30 * 9 / 5 + 32
PRINT *, F, -7 / 2, 7 / 2 * 2, 2 + 3 * 4**2
END
```
```text
 86 -3 6 50
```

- Dividing whole numbers drops the part after the point.
- One REAL in an operation makes its answer REAL; one COMPLEX makes it COMPLEX. But only from there on: in `I / 2 * 2.0`, `I / 2` is still whole.
- Storing a REAL in an INTEGER cuts it: `I = 2.9` is 2.

### Comparing

| New | Old | True when |
| --- | --- | --- |
| `==` | `.EQ.` | equal |
| `/=` | `.NE.` | not equal |
| `<` | `.LT.` | less |
| `<=` | `.LE.` | less or equal |
| `>` | `.GT.` | greater |
| `>=` | `.GE.` | greater or equal |

COMPLEX numbers can only be equal or not.

### Logic

`.NOT.`, `.AND.`, `.OR.`, in this order.

```fortran
LOGICAL OK
A = 5
OK = A > 1 .AND. A < 10
IF (OK .AND. .NOT. A == 7) PRINT *, 'FINE', OK
END
```
```text
FINE 1
```

## Deciding and repeating

### IF

One statement, when it is true:

```
IF (condition) statement
```

Or a block, with as many `ELSE IF` as you like, and perhaps an `ELSE`:

```fortran
DO SCORE = 20, 100, 40
  IF (SCORE >= 100) THEN
    PRINT *, 'YOU WIN!'
  ELSE IF (SCORE >= 50) THEN
    PRINT *, 'NOT BAD'
  ELSE
    PRINT *, 'TRY AGAIN'
  END IF
END DO
END
```
```text
TRY AGAIN
NOT BAD
YOU WIN!
```

`ENDIF` and `ELSEIF` may be written as one word. The oldest form jumps to one of three labels, for a number below 0, 0, or above:

<!-- keys: -4 -->
```fortran
READ *, X
IF (X) 1, 2, 3
1 PRINT *, 'BELOW ZERO'
GOTO 4
2 PRINT *, 'ZERO'
GOTO 4
3 PRINT *, 'ABOVE'
4 END
```
```text
BELOW ZERO
```

### DO

Repeats with a counter.

```
DO name = first, last
DO name = first, last, step
```

```fortran
DO I = 1, 3
  PRINT *, I, I * I
END DO
DO I = 10, 0, -5
  PRINT *, I,
END DO
END
```
```text
 1 1
 2 4
 3 9
 10 5 0
```

- The counter is a whole number. When the first is already past the last, nothing is done.
- The old form ends at a label: `DO 20 I = 1, 10` ... `20 CONTINUE`. Two loops may end at the same label.

### DO WHILE

Repeats as long as something is true.

```fortran
N = 1
DO WHILE (N < 100)
  N = N * 3
END DO
PRINT *, N
END
```
```text
 243
```

### EXIT

Leaves the loop it stands in.

```fortran
DO I = 1, 100
  IF (I * I > 50) EXIT
END DO
PRINT *, I
END
```
```text
 8
```

### GOTO

Goes on at a label of the same routine. `GO TO` is the same.

```fortran
N = 3
10 PRINT *, N
N = N - 1
IF (N > 0) GOTO 10
END
```
```text
 3
 2
 1
```

### CONTINUE

Does nothing; a place for a label.

### STOP

Ends the program, from any routine.

## Printing and asking

### PRINT

```
PRINT *, value, value, ...
PRINT label, value, ...            (with a FORMAT)
PRINT '(format)', value, ...
```

```fortran
PRINT *, 'TOTAL', 3 + 4, 'IT''S', "IT'S"
PRINT *
PRINT *, 'SAME ',
PRINT *, 'LINE'
END
```
```text
TOTAL 7 IT'S IT'S

SAME LINE
```

- A space comes before each number, and before a text that follows a number.
- A comma at the end keeps the next `PRINT` or `READ` on the same line.
- A REAL is shown with up to 9 digits; very big or small ones as `1E+10`. A COMPLEX as `(1.5,-2)`.

### READ

Shows `?` and waits for numbers, as BASIC's INPUT.

<!-- keys: 3,4 -->
```fortran
PRINT *, 'TWO NUMBERS',
READ *, A, B
PRINT *, 'SUM', A + B
END
```
```text
SUM 7
```

- Several numbers: on one line with commas between, or on lines of their own. What is not a number is asked for again.
- An element of an array can be read too: `READ *, A(3)`. Only numbers: for a single letter use [`GETKEY()`](#functions-for-the-machine).

### FORMAT

Says how each value is laid out, so that columns line up. Either a line of its own with a label, anywhere in the routine, or a text in the `PRINT` itself.

```fortran
REAL M
M = 100
DO Y = 1, 3
  M = M * 1.05
  PRINT 10, Y, M
END DO
10 FORMAT ('YEAR', I3, ' :', F9.2)
PRINT '(3I5)', 1, 22, 333
END
```
```text
YEAR  1 :   105.00
YEAR  2 :   110.25
YEAR  3 :   115.76
    1   22  333
```

| Item | What it prints |
| --- | --- |
| `I5` | a whole number, 5 places wide, to the right |
| `F9.2` (C64) | a REAL, 9 wide, 2 digits after the point |
| `E12.4` (C64) | a REAL with an exponent, 12 wide: `0.1500E+04` |
| `A`, `A8` | a text from the `PRINT`; 8 wide, to the right (a longer one is cut) |
| `5X` | 5 spaces |
| `'TEXT'`, `4HTEXT` | the text itself |
| `/` | a new line |
| `$` | at the end: stay on the line |
| `3I5` | the item 3 times |
| `4(I2,' ')` | the group 4 times |

- A number too big for its width is shown as `***`.
- More values than items: the format starts again on a new line.
- A COMPLEX takes two `F` or `E`, one for each part.
- A label nobody has is `?NO SUCH FORMAT`. `READ` has no formats.

## Files

Numbers, kept on the disk as lines of text.

```fortran
OPEN (2, FILE='HISCORE', STATUS='REPLACE')
WRITE (2, *) 150, 7
WRITE (2, *) 99
CLOSE (2)
OPEN (2, FILE='HISCORE')
READ (2, *) BEST, LEVEL
READ (2, *) SECOND
PRINT *, BEST, LEVEL, SECOND
CLOSE (2)
END
```
```text
 150 7 99
```

### OPEN

```
OPEN (unit, FILE='NAME', STATUS='...', POSITION='APPEND')
```

`unit` is a number of yours that the other statements use; `UNIT=2` is the same as `2`.

| `STATUS=` | What |
| --- | --- |
| none, or `'OLD'` | an existing file, to read |
| `'NEW'` | a new file, to write; an old one of that name is an error |
| `'REPLACE'` | to write; an old one of that name is deleted |

`POSITION='APPEND'` writes on at the end of an existing file. Nothing stops when it goes wrong, so ask:

```fortran
OPEN (3, FILE='NOTHERE')
IF (IDOS() /= 0) PRINT *, 'DISK SAYS', IDOS()
END
```
```text
DISK SAYS 62
```

### WRITE

`WRITE (unit, *) values` writes one line; `WRITE (unit, 10) values` or `WRITE (unit, '(3I5)') values` with a format. `WRITE (*, 10)` goes to the screen, as `PRINT 10` does.

### READ from a file

`READ (unit, *) A, B` reads the next line. After the last one `STATUS()` is 64, before it 0.

```fortran
OPEN (2, FILE='NUMS', STATUS='NEW')
DO I = 1, 4
  WRITE (2, *) I * 10
END DO
CLOSE (2)
OPEN (2, FILE='NUMS')
10 READ (2, *) N
TOTAL = TOTAL + N
IF (STATUS() == 0) GOTO 10
CLOSE (2)
PRINT *, TOTAL
END
```
```text
 100
```

### CLOSE

`CLOSE (unit)`. A file you write is only complete after it.

## Routines

### PROGRAM

`PROGRAM NAME` names the main program. It may be left out. The main program ends with `END`; routines follow after it, or stand before it.

### SUBROUTINE and CALL

A piece of program with a name, run with `CALL`. It can change the variables it is given.

```fortran
CALL DOUBLE(N, 21)
PRINT *, N
CALL STARS(5)
END
SUBROUTINE DOUBLE(RESULT, X)
RESULT = X * 2
END
SUBROUTINE STARS(N)
DO I = 1, N
  PRINT *, '*',
END DO
PRINT *
END
```
```text
 42
*****
```

- Up to 8 arguments, and as many in the `CALL` (`?ARGUMENT COUNT`). Each must be of the kind the routine expects: `2.0` for a REAL, not `2` (`?TYPE MISMATCH`).
- Its other variables are its own, and keep their values from one call to the next.
- A routine cannot call itself.

### FUNCTION

Gives back a value: set its own name.

```
INTEGER FUNCTION name(arguments)
```

`REAL`, `COMPLEX` and `LOGICAL FUNCTION` too; `FUNCTION` alone is INTEGER.

```fortran
PRINT *, SQ(7), HALF(3.0)
END
INTEGER FUNCTION SQ(N)
SQ = N * N
END
REAL FUNCTION HALF(X)
REAL X
HALF = X / 2
END
```
```text
 49 1.5
```

An array as an argument:

```fortran
INTEGER A(3)
DATA A /1, 2, 3/
PRINT *, SUM(A, 3)
END
INTEGER FUNCTION SUM(B, N)
INTEGER B(1)
SUM = 0
DO I = 1, N
  SUM = SUM + B(I)
END DO
END
```
```text
 6
```

### RETURN

Leaves a routine before its `END`.

### INCLUDE

`INCLUDE 'NAME'` compiles the lines of `NAME.FOR` from the disk as if they stood there, so a long program can be several files.

The file MYMATH.FOR:

<!-- file: MYMATH -->
```fortran
INTEGER FUNCTION CUBE(N)
CUBE = N**3
END
```

The program:

```fortran
PRINT *, CUBE(5)
END
INCLUDE 'MYMATH'
```
```text
 125
```

- `RUN` reads the files from the disk, so `SAVE` a part before you RUN the main program.
- A file included behind the main program's `END` is compiled once and kept as `MYMATH.OBJ`; the next `RUN` and `MAKE` compile only what changed. `MAKE "NAME" /A` compiles everything again: use it when a file was changed with another editor. You can delete `.OBJ` files at any time.
- So made, a program can be twice as large as one that `RUN` can hold: with `MAKE`, 33 KB with its variables (C128: 36 KB).
- On the C64 this needs `FORTRAN.LIB`, which is on FORTRAN's disk. Without it everything still works, as one program.
- When such files do not fit together: `?UNDEFINED`, `?REDEFINED`, `?ARGUMENT COUNT`, `?TYPE MISMATCH` and `?COMMON MISMATCH`, with the routine's name and its file. A `REAL` function must be declared `REAL` where it is called.
- A mistake names its file: `?SYNTAX ERROR IN 20 OF MYMATH.FOR`.
- An included file may include others, but those may not (`?INCLUDE TOO DEEP`).
- A `FORMAT` is looked for in the same file. The examples on the disk: `LOAD "FAIR"`.

## Functions

### Numbers

| Function | Gives |
| --- | --- |
| `ABS(X)` | X without its sign |
| `MOD(A, B)` | what is left of A / B, with A's sign |
| `MIN(A, B)`, `MAX(A, B)` | the smaller, the bigger of two |
| `RND(N)` | a random whole number from 1 to N |

```fortran
PRINT *, ABS(-4), MOD(17, 5), MOD(-7, 2), MIN(3, 8), MAX(3, 8)
IF (RND(6) > 6) PRINT *, 'NEVER'
END
```
```text
 4 2 -1 3 8
```

With REAL values `ABS`, `MOD`, `MIN` and `MAX` give a REAL.

### Functions for REAL

C64 only. Angles are in radians: 180 degrees are 3.14159265.

| Function | Gives |
| --- | --- |
| `SQRT(X)` | the square root |
| `SIN(X)`, `COS(X)`, `TAN(X)` | sine, cosine, tangent |
| `ATAN(X)`, `ATAN2(Y, X)` | the angle whose tangent is X, or Y/X |
| `EXP(X)` | e to the X |
| `LOG(X)`, `LOG10(X)` | the logarithm, natural or of 10 |
| `SIGN(X, Y)` | X with the sign of Y |
| `INT(X)` | a whole number, cut |
| `NINT(X)` | a whole number, rounded |
| `AINT(X)` | cut, but still REAL |
| `REAL(I)` | a whole number as REAL |
| `RAND()` | a random number from 0 up to 1 |

The old names `ALOG`, `ALOG10`, `AMOD`, `AMIN1`, `AMAX1`, `FLOAT` and `IFIX` are known too.

```fortran
PRINT *, SQRT(2.0), ATAN(1.0) * 4, LOG10(1000.0)
PRINT *, INT(-2.9), NINT(2.9), SIGN(3.0, -1.0), EXP(1.0)
END
```
```text
 1.41421356 3.14159266 3
 -2 3 -3 2.71828183
```

### Functions for COMPLEX

C64 only, in a program that has a `COMPLEX` line (`?NO COMPLEX DECLARED`).

| Function | Gives |
| --- | --- |
| `CMPLX(X, Y)` | a COMPLEX from two REAL |
| `REAL(Z)`, `AIMAG(Z)` | its parts |
| `CONJG(Z)` | the second part's sign changed |
| `CABS(Z)` | its size, a REAL |
| `CSQRT`, `CEXP`, `CLOG`, `CSIN`, `CCOS` | as for REAL; `SQRT(Z)`, `EXP(Z)` and so on are the same |

```fortran
COMPLEX Z
Z = (1.5, -2)
PRINT *, Z * Z, CONJG(Z)
PRINT *, CABS(Z), AIMAG(Z), CSQRT((-4, 0))
END
```
```text
 (-1.75,-6) (1.5,2)
 2.5 -2 (0,2)
```

### Functions for the machine

| Function | Gives |
| --- | --- |
| `KEY()` | the key pressed (its PETSCII code), 0 if none |
| `GETKEY()` | waits for a key |
| `JOY(N)` | the joystick in port N: 1 up, 2 down, 4 left, 8 right, 16 fire, added together |
| `MOUSE(1)`, `MOUSE(2)` | how far a 1351 mouse in port 1 has moved across, down since you last asked |
| `MOUSE(3)` | its buttons: 1 left, 2 right |
| `ITIME()` | the time since RUN, in sixtieths of a second |
| `ICLOCK(1)`, `(2)`, `(3)` | the clock's hours, minutes, seconds |
| `POS()`, `ROW()` | the cursor's column and row |
| `SCREEN(X, Y)`, `SCOLOR(X, Y)` | the character (its screen code), its colour at column X, row Y |
| `BORDER()`, `PAPER()` | the border's and the screen's colour |
| `PEEK(A)` | a byte of memory |
| `IREG(1)` to `IREG(4)` | A, X, Y and the flags after `CALL SYS` |
| `STATUS()` | of the last file read: 64 after its last line |
| `IDOS()` | the drive's answer: 0 all right, 62 no such file |
| `FRE()` | the bytes left between the program and its variables |

## Subroutines for the C64

Columns are 0 to 39, rows 0 to 24, colours 0 to 15: 0 black, 1 white, 2 red, 3 cyan, 4 purple, 5 green, 6 blue, 7 yellow, 8 orange, 9 brown, 10 light red, 11 dark grey, 12 grey, 13 light green, 14 light blue, 15 light grey.

### The screen

| Call | Does |
| --- | --- |
| `CALL CLS` | clears the screen |
| `CALL COLOR(B, S)` | the border's and the screen's colour |
| `CALL INK(C)` | the colour of what is printed next |
| `CALL LOCATE(ROW, COL)` | the next PRINT goes there |
| `CALL REVERS(1)` | reverse letters to the end of the line; 0: normal |
| `CALL PLOT(X, Y, CH, C)` | the character with screen code CH at column X, row Y, in colour C. 81 is a ball, 160 a block, 42 a star, 32 a space |
| `CALL PLOTS(X, Y, A, N, C)` | N characters from the array A, about 5 times faster than N times PLOT; from a table: `B(1, Y)` |
| `CALL TEXT(X, Y, 'HELLO', C)` | a text there, much faster than LOCATE and PRINT |

Mind the order: `LOCATE` takes the row first, the others the column.

```fortran
CALL CLS
CALL LOCATE(5, 10)
PRINT *, ROW(), POS()
CALL PLOT(3, 2, 81, 7)
CALL TEXT(0, 12, 'HI', 1)
PRINT *, SCREEN(3, 2), SCREEN(1, 12)
END
```
```text
...
 81 9
```

### Sound

| Call | Does |
| --- | --- |
| `CALL SOUND(HZ, T)` | a note of HZ for T sixtieths of a second; the program waits |
| `CALL NOTE(HZ)` | starts a note and goes on at once; `NOTE(0)` stops it |
| `CALL QUIET` | all three voices stop |
| `CALL VOICE(N)` | the voice, 1 to 3, for what follows |
| `CALL WAVE(W)` | its sound: 16 soft, 32 buzzy, 64 square, 128 noise |
| `CALL VOLUME(V)` | 0 to 15 |

A chord:

```fortran
CALL VOICE(1)
CALL NOTE(262)
CALL VOICE(2)
CALL NOTE(330)
CALL VOICE(3)
CALL NOTE(392)
CALL WAIT(60)
CALL QUIET
END
```

C is 262, D 294, E 330, F 349, G 392, A 440, B 494; twice as much is an octave higher.

### The rest

| Call | Does |
| --- | --- |
| `CALL WAIT(T)` | waits T sixtieths of a second |
| `CALL CLOCK(H, M, S)` | sets the clock |
| `CALL POKE(A, V)` | a byte into memory |
| `CALL SYS(ADDR, A, X, Y)` | runs machine code with these registers |
| `CALL DOS('S0:NAME')` | a command to the drive (here: delete a file) |

## Error messages

While compiling, with the line: `?SYNTAX ERROR IN 30`, or `... IN 30 OF MYMATH.FOR`.

| Message | Means |
| --- | --- |
| SYNTAX | a typing mistake, a missing bracket or comma |
| STRING | a text without its second quote |
| BLOCK | an `IF ... THEN` without `END IF`, a `DO` without `END DO`, or the other way round |
| UNDEF'D STATEMENT | a label that is not in this routine |
| DUPLICATE LABEL | the same label twice |
| REDEFINED | the same name for two things |
| NOT AN ARRAY | brackets after a name with no size |
| NOT DECLARED | a name without a declaration under `IMPLICIT NONE` |
| NO RECURSION | a function that calls itself |
| ARGUMENT COUNT | too many or too few arguments |
| TYPE MISMATCH | a whole number where a REAL is expected, or the other way round; COMPLEX numbers compared with `<` |
| UNDEFINED NAME | `?UNDEFINED DRAW`: a routine that is nowhere |
| NO COMPLEX DECLARED | `(1, 2)` in a program with no COMPLEX line |
| REAL IN DO | a DO that counts with a REAL |
| FORMAT, NO SUCH FORMAT | a mistake in a format; its label is not in this file |
| COMMON MISMATCH, COMMON TOO LATE | see [COMMON](#common) |
| FILE NOT FOUND, INCLUDE TOO DEEP | see [INCLUDE](#include) |
| OUT OF MEMORY, TABLE FULL | the program is too big; see [Limits](#limits) |
| NO PROGRAM | nothing to run: routines only, or nothing at all |
| NO REAL ON THE C128 YET | |

While the program runs:

| Message | Means |
| --- | --- |
| DIVISION BY ZERO | |
| ILLEGAL QUANTITY | the root of a number below 0, the LOG of 0 |
| OVERFLOW | a REAL above 1.7E38 |
| TOO BIG FOR AN INTEGER | a REAL beyond 32767 stored in an INTEGER |
| FORTRAN OVERWRITTEN | a program POKEd where FORTRAN lives: LOAD it again |

## Limits

| | C64 | C128 |
| --- | --- | --- |
| source in the editor | 6,053 characters | 15,295 |
| the program with its variables | 15,882 bytes; with REAL, COMPLEX, COMMON or PARAMETER somewhat less; [with INCLUDE and MAKE](#include) 33 KB | 15,552; 36 KB |
| a line | 80 characters | 80 |
| variables in a routine | 64 | 64 |
| labels in a routine | 64 | 64 |
| routines in a program | 32 | 32 |
| loops and IF blocks inside each other | 16 | 16 |
| arguments | 8 | 8 |
| COMMON: blocks, variables | 8, 48 | 8, 48 |
| PARAMETER names in a routine | 16 | 16 |

With [INCLUDE](#include) the source can be several times as long.

## The C64 and the C128

FORTRAN128 runs in C128 mode, in 40 or 80 columns. It has more room for the source, but no `REAL`, no `COMPLEX` and so none of their functions; `FORMAT` has `I`, `A`, `X`, `/`, `$` and texts. The rest is the same, and so are the files.

## What standard FORTRAN has more

Not here: text variables (`CHARACTER`), arrays with three sizes or other first numbers than 1, `EQUIVALENCE`, `BLOCK DATA`, `SAVE` (variables are always kept), `DOUBLE PRECISION`, statement functions, `GOTO (10, 20), I`, `3*0` in `DATA`, whole arrays in a formula or in `PRINT`, `READ` with a format, several statements on a line, continued lines, routines that call themselves.

The [table in LANGUAGES.md](../LANGUAGES.md) compares it with the standards.
