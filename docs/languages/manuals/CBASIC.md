# RUN64 CBASIC: reference manual

Everything run64's CBASIC understands, each thing with a short example. Version 0.04, for the C64 (`CBASIC`) and the C128 (`CBASIC128`). There is a [short manual](../../../languages/cbasic/manual.md) on the disk too; how it works inside is in [CBASIC.md](../CBASIC.md).

CBASIC is compiled BASIC. You write the BASIC that is built into the C64 (BASIC V2), with a few words more. `RUN` first turns the whole program into machine code, then starts it. The results are the same as in BASIC, but loops, `IF`, `GOSUB`, `PEEK` and `POKE` are many times as fast.

**Contents**

- [A first program](#a-first-program)
- [How a program is written](#how-a-program-is-written): lines, names, spaces
- [Numbers and texts](#numbers-and-texts): [numbers](#numbers), [whole numbers](#whole-numbers), [hex numbers](#hex-numbers), [texts](#texts), [arrays and DIM](#arrays-and-dim), [LET](#let), [CLR](#clr)
- [Formulas](#formulas): [arithmetic](#arithmetic), [comparing](#comparing), [AND, OR, NOT](#and-or-not), [what goes first](#what-goes-first)
- [Deciding and repeating](#deciding-and-repeating): [GOTO](#goto), [IF](#if), [FOR and NEXT](#for-and-next), [GOSUB and RETURN](#gosub-and-return), [ON](#on), [END and STOP](#end-and-stop), [RUN](#run-in-a-program), [REM](#rem)
- [Printing](#printing): [PRINT](#print), [TAB and SPC](#tab-and-spc), [PRINT @](#print-), [PLOT](#plot), [colours and the cursor](#colours-and-the-cursor)
- [Asking](#asking): [INPUT](#input), [GET](#get)
- [Data in the program](#data-in-the-program): [DATA, READ, RESTORE](#data-read-restore)
- [Functions](#functions): [numbers](#functions-for-numbers), [texts](#functions-for-texts), [DEF FN](#def-fn), [time and the rest](#time-and-the-rest)
- [The machine](#the-machine): [POKE and PEEK](#poke-and-peek), [WAIT](#wait), [SYS](#sys), [USR](#usr), [LOAD](#load)
- [Files](#files): [OPEN and CLOSE](#open-and-close), [PRINT#](#print-to-a-file), [INPUT# and GET#](#input-and-get-from-a-file), [CMD](#cmd), [ST](#st)
- [Directives](#directives): [REM ** FI](#rem--fi), [REM ** DL](#rem--dl), [REM ** KF](#rem--kf), [::](#lines-for-basic-itself)
- [The editor](#the-editor), [MAKE](#make-a-program-of-its-own), [larger programs](#larger-programs)
- [CBASIC128](#cbasic128): [loops](#do-and-loop), [ELSE, BEGIN, BEND](#else-begin-bend), [other statements](#other-statements), [functions](#functions-of-basic-7), [PRINT USING](#print-using), [screen](#colours-and-windows), [sprites](#sprites), [sound](#sound), [drawing](#drawing), [disk](#disk-commands), [memory expansion](#memory-expansion), [words that are not accepted](#basic-7-words-that-are-not-accepted)
- [Error messages](#error-messages)
- [Limits](#limits), [what differs from Commodore's BASIC](#what-differs-from-commodores-basic), [what it does not do](#what-it-does-not-do)

## A first program

Start CBASIC (from Bench, or `CBASIC` in CLI) and type:

```basic
10 FOR I=1 TO 3
20 PRINT I;I*I
30 NEXT
```
```text
 1  1
 2  4
 3  9
```

Then type `RUN`. It says `COMPILING...` and how long that took, and the numbers appear. `SAVE "SQUARES"` keeps the program, `MAKE "SQUARES2"` makes one that runs without CBASIC.

What you need to know about typing, `LIST`, `SAVE` and the keys is in [the editor's manual](EDITOR.md); what is different here is [below](#the-editor).

If you know nothing of BASIC yet, read down to [INPUT](#input) and try each example. The rest is for looking things up.

## How a program is written

- **Each line begins with a number**, 0 to 63999. The program runs in the order of the numbers. Count by tens, so that there is room between two lines.
- **Several statements on a line** have a colon between them: `10 A=1:PRINT A`.
- **A line** may have 80 characters when you type it. A file may have lines of up to 250.
- **Spaces** between words do not matter, only inside quotes: `FORI=1TO3` is right, if hard to read.
- Type letters without SHIFT. In this manual they are capitals, as the C64 shows them when it starts.

**Names** of variables begin with a letter, then letters or digits. Two things catch every beginner:

- **Only the first two characters count.** `SPEED` and `SPRITE` are both `SP`, the same variable.
- **No BASIC word may be inside a name**: `SCORE` has `OR` in it, `TOTAL` has `TO`, `NOTE` has `NOT`. You get `?SYNTAX ERROR`; if the name begins with a word CBASIC does not know, `?CBASIC CANNOT DO THIS`.

```basic
10 SPEED=5
20 SPRITE=7
30 PRINT SPEED
```
```text
 7
```

The names `TI`, `TI$` and `ST` are [the clock](#time-and-the-rest) and [the state of a file](#st); `GO`, `IF`, `ON`, `OR`, `TO` and `FN` are words.

## Numbers and texts

There are three kinds of variables. The last character of the name says which; `A`, `A%` and `A$` are three different ones.

| Name | Holds | Before it is set |
| --- | --- | --- |
| `A` | any number | 0 |
| `A%` | a whole number, -32768 to 32767 | 0 |
| `A$` | a text, up to 255 characters | an empty text |

### Numbers

Written `5`, `-3`, `.5`, `1.25`, `2E6` (2 times 10 to the 6th: 2000000), `1E-3` (.001). About 9 digits count. The largest is 1.70141183E+38; above it is `?OVERFLOW ERROR`.

```basic
10 PRINT 1/3
20 PRINT 123456789*10
30 PRINT .5*.01
40 PRINT 1000000
```
```text
 .333333333
 1.23456789E+09
 5E-03
 1000000
```

A number is printed with a space before it, or its minus, and a space after it. Very large and very small ones are printed with `E`.

CBASIC keeps a number as a whole number for as long as it is one between -32768 and 32767, and as a fraction otherwise. You do not see that, but it is why programs that count are so much faster than programs that divide.

### Whole numbers

A name with `%`. A fraction put into it is rounded down. Too large: `?ILLEGAL QUANTITY ERROR`.

```basic
10 A%=3.9:B%=-3.9
20 PRINT A%;B%
30 A%=32768
```
```text
 3 -4

?ILLEGAL QUANTITY ERROR IN 30
```

In CBASIC they are the fastest variables (in BASIC the slowest), and they may count a loop: `FOR I%=1 TO 100`. [REM ** FI](#rem--fi) makes whole numbers of names without `%`.

### Hex numbers

Ours. `$` and one to four digits 0 to 9, A to F: 0 to 65535. Addresses are mostly given that way in books.

```basic
10 PRINT $FF;$D020;$0400+39
20 A%=$D020
30 PRINT A%;PEEK(A%)=PEEK($D020)
```
```text
 255  53280  1063
-12256 -1
```

A whole-number variable takes all four digits, though it then prints as a negative number; `POKE`, `PEEK`, `SYS` and `WAIT` understand it all the same.

`VAL("$FF")` is 0, and `INPUT` and `DATA` do not read hex either.

### Texts

Between quotes: `"HELLO"`. At the end of a line the second quote may be left out. `+` joins two texts.

```basic
10 A$="RUN"
20 B$=A$+"64"
30 PRINT B$;LEN(B$)
```
```text
RUN64 5
```

A text has at most 255 characters, else `?STRING TOO LONG ERROR`. A quote cannot stand inside quotes: use `CHR$(34)`.

To take a text apart, see the [functions for texts](#functions-for-texts).

### Arrays and DIM

Many values under one name, told apart by a number in brackets. `DIM` says how many.

```
DIM name(last), name(last, last), ...
```

```basic
10 DIM A(20),N$(5),B%(39,24)
20 A(20)=7:N$(0)="ZERO":B%(39,24)=-1
30 PRINT A(20);N$(0);B%(39,24);A(3)
```
```text
 7 ZERO-1  0
```

- Places are numbered from 0, so `DIM A(20)` has 21.
- Without `DIM` an array has places 0 to 10 in each direction.
- The size may be a formula: `INPUT N:DIM A(N)`.
- Up to 12 numbers in the brackets. An array always has the same count of them; `A(1)` and `A(1,2)` in one program is `?BAD SUBSCRIPT ERROR`.
- A place that is not there is `?BAD SUBSCRIPT ERROR`. `DIM` of an array that is there already is `?REDIM'D ARRAY ERROR`.
- `A` and `A(1)` have nothing to do with each other.
- Each place takes 5 bytes for a number, 2 for a whole number (`%`), 3 and the text itself for a text.

### LET

`LET A=5` is the same as `A=5`. Nobody types it.

### CLR

Forgets all variables and arrays, closes the files, and `READ` begins with the first `DATA` again. It also forgets the `FOR` loops it stands in. In BASIC it even forgets where `GOSUB` came from; here `RETURN` still works, but do not count on it if the program is to run in BASIC too.

```basic
10 A=5:CLR:PRINT A
```
```text
 0
```

## Formulas

### Arithmetic

| Sign | Meaning | Example |
| --- | --- | --- |
| `↑` (here `^`) | power | `2^10` is 1024 |
| `-` in front | the negative | `-A` |
| `*` `/` | times, divided by | `7/2` is 3.5 |
| `+` `-` | plus, minus | |

The key for power is the arrow up, next to RESTORE. Text editors show it as `^`.

```basic
10 PRINT 7/2;INT(7/2);2^10
20 PRINT 2+3*4;(2+3)*4;-2^2
30 PRINT 7-INT(7/3)*3
```
```text
 3.5  3  1024
 14  20 -4
 1
```

The last line is the rest of a division: 7 divided by 3 leaves 1. `INT(A/B)` of whole numbers is specially quick.

Dividing by 0 is `?DIVISION BY ZERO ERROR`.

### Comparing

| Sign | Meaning |
| --- | --- |
| `=` | equal |
| `<>` | not equal (also `><`) |
| `<` `>` | less, greater |
| `<=` `>=` | less or equal, greater or equal (also `=<`, `=>`) |

The answer is a number: -1 for true, 0 for false. Texts are compared letter by letter, as in a dictionary.

```basic
10 PRINT 3<5;3>5;3=3
20 PRINT "ANNA"<"BOB";"AB"<"ABC"
30 A=B=0
40 PRINT A
```
```text
-1  0 -1
-1 -1
-1
```

Line 30 is not two assignments: it puts the answer to "is B 0?" into A.

Numbers with a fraction are rarely exact in a computer. Do not ask `IF X=.3` after a long sum, but `IF ABS(X-.3)<.0001`.

### AND, OR, NOT

They join conditions: `IF X>0 AND X<40 THEN ...`. Really they work on the 16 bits of whole numbers, which is useful with `PEEK` and `POKE`.

```basic
10 X=5
20 IF X>0 AND X<40 THEN PRINT "ON THE SCREEN"
30 IF NOT X=3 THEN PRINT "NOT 3"
40 PRINT 13 AND 7;8 OR 1;NOT 0
50 PRINT 255 AND NOT 8
```
```text
ON THE SCREEN
NOT 3
 5  9 -1
 247
```

`PEEK(A) AND 15` keeps the lowest four bits; `PEEK(A) OR 8` switches bit 3 on; `PEEK(A) AND NOT 8` switches it off. Numbers outside -32768 to 32767 are `?ILLEGAL QUANTITY ERROR`.

### What goes first

From the first to the last: brackets, `^`, the minus in front, `*` and `/`, `+` and `-`, comparisons, `NOT`, `AND`, `OR`. Equals go from left to right. When in doubt use brackets; they cost nothing.

## Deciding and repeating

### GOTO

Goes on at another line. `GO TO` is the same.

```basic
10 PRINT "A"
20 GOTO 40
30 PRINT "B"
40 PRINT "C"
```
```text
A
C
```

A line that is not there is found when compiling: `?UNDEF'D STATEMENT ERROR IN 20`, before anything has run.

### IF

```
IF condition THEN statements
IF condition THEN line
IF condition GOTO line
```

If the condition is false, **the whole rest of the line is skipped**, also what comes after a colon.

```basic
10 N=7
20 IF N>5 THEN PRINT "BIG":PRINT "REALLY"
30 IF N<5 THEN PRINT "SMALL":PRINT "NEVER SEEN"
40 IF N=7 THEN 60
50 PRINT "SKIPPED"
60 IF N THEN PRINT "NOT ZERO"
```
```text
BIG
REALLY
NOT ZERO
```

Any number is a condition: 0 is false, all others are true. There is no `ELSE` on the C64 ([on the C128](#else-begin-bend) there is); write the opposite on the next line, or jump.

### FOR and NEXT

Does what is between them again and again, counting.

```
FOR name = first TO last
FOR name = first TO last STEP step
NEXT
NEXT name, name ...
```

```basic
10 FOR I=1 TO 3:PRINT I;:NEXT:PRINT
20 FOR I=10 TO 0 STEP -5:PRINT I;:NEXT:PRINT
30 FOR Y=1 TO 2:FOR X=1 TO 3
40 PRINT X*Y;
50 NEXT X,Y:PRINT
60 FOR I=5 TO 1:PRINT "ONCE";I:NEXT
```
```text
 1  2  3
 10  5  0
 1  2  3  2  4  6
ONCE 5
```

- The loop runs **at least once**, even if the first number is already past the last (line 60).
- After the loop the name is one step past the end: 4 after `FOR I=1 TO 3`.
- `NEXT` alone belongs to the last `FOR`, and is a little faster than `NEXT I`.
- You may leave a loop with `GOTO`. Starting a loop with the same name again forgets the old one.
- Counting with whole numbers is fast. With `STEP .1` errors add up: count to 10 and divide instead.
- An empty loop used as a pause is over much sooner than in BASIC: see [REM ** DL](#rem--dl), or wait with [TI](#time-and-the-rest).

A `NEXT` without its `FOR` is `?NEXT WITHOUT FOR ERROR`.

### GOSUB and RETURN

`GOSUB` goes to a line; `RETURN` comes back to just behind the `GOSUB`. For a piece of program that is needed in several places.

```basic
10 A$="HELLO":GOSUB 100
20 A$="BYE":GOSUB 100
30 END
100 FOR I=1 TO 2:PRINT A$;" ";:NEXT:PRINT
110 RETURN
```
```text
HELLO HELLO
BYE BYE
```

Put an `END` before the subroutines, or the program runs into them: `?RETURN WITHOUT GOSUB ERROR`. 24 calls may be inside each other, the `FOR` loops counted too; a `GOSUB` left with `GOTO` each time ends in `?OUT OF MEMORY ERROR`.

### ON

Chooses a line by a number: 1 takes the first, 2 the second ...

```
ON number GOTO line, line, ...
ON number GOSUB line, line, ...
```

```basic
10 FOR I=1 TO 3
20 ON I GOSUB 100,200
30 NEXT:END
100 PRINT "ONE":RETURN
200 PRINT "TWO":RETURN
```
```text
ONE
TWO
```

0, or a number for which there is no line, goes on behind the `ON`. Below 0 or above 255 is `?ILLEGAL QUANTITY ERROR`.

### END and STOP

`END` ends the program, as its last line does. `STOP` does too, and says where: good for finding a mistake.

```basic
10 A=5
20 STOP
30 PRINT "NEVER"
```
```text
BREAK IN 20
```

The RUN/STOP key does the same at any `NEXT` or jump backwards. There is no `CONT`.

### RUN in a program

`RUN` starts the program from the top with empty variables. `RUN 100` in a program is not possible: `GOTO 100`, perhaps after `CLR`.

### REM

The rest of the line is for you; the program passes over it, and it takes no time or memory in the compiled program.

```basic
10 REM COUNT THE LIVES: NOT THE COINS
20 L=3:REM THREE OF THEM
30 PRINT L
```
```text
 3
```

A `REM` that begins with `**` may be an order to the compiler: [Directives](#directives).

## Printing

### PRINT

```
PRINT value ; value , value ...
```

| Between values | |
| --- | --- |
| `;` | the next one right after it |
| `,` | the next one at the next column 0, 10, 20 or 30 |
| `;` or `,` at the end | the next `PRINT` goes on in the same line |
| nothing at the end | a new line |

`?` is short for `PRINT`. `PRINT` alone makes an empty line.

```basic
10 PRINT "A","B","C"
20 PRINT "A";"B";"C"
30 PRINT "X =";5;"Y =";-5
40 PRINT "NO END";
50 PRINT " YET"
60 ? "SHORT"
```
```text
A         B         C
ABC
X = 5 Y =-5
NO END YET
SHORT
```

### TAB and SPC

Only inside `PRINT`. `TAB(n)` goes to column n of the line (0 is the first); it never goes back. `SPC(n)` makes n steps. Both take 0 to 255.

```basic
10 PRINT "NAME";TAB(10);"POINTS"
20 PRINT "ANNA";TAB(10);75
30 PRINT "A";SPC(3);"B"
```
```text
NAME      POINTS
ANNA       75
A   B
```

### PRINT @

Ours. `@X,Y;` moves the cursor: column X (0 to 39), line Y (0 to 24), the top left being 0,0. It may stand anywhere in a `PRINT`, several times too.

```basic
10 PRINT CHR$(147);
20 PRINT @3,1;"HERE";@10,2;"AND HERE"
30 PRINT @0,4;
```
```text

   HERE
          AND HERE
```

Outside the screen is `?ILLEGAL QUANTITY ERROR`. A `PRINT` in the last line that is not ended by `;` moves the screen up.

### PLOT

Ours. Puts one character straight into the screen's memory, the quickest way to draw with characters. The cursor stays where it is.

```
PLOT column, line, code
PLOT column, line, code, colour
```

```basic
10 PRINT CHR$(147)
20 FOR I=0 TO 39:PLOT I,10,64,I AND 15:NEXT
30 PLOT 20,10,81,7
40 PRINT PEEK($0400+10*40+20);PEEK($D800+10*40+20) AND 15
```
```text
 81  7
```

- **The code is a screen code, not the one of `CHR$`**: letters A to Z are 1 to 26, digits 48 to 57, a space 32, a ball 81, a full block 160. Add 128 for reversed.
- The colours are 0 to 15, [below](#colours-and-the-cursor); without one the text's colour is used.
- `PLOT` followed by `=`, `(`, `$` or `%` is an ordinary variable (really `PL`).

### Colours and the cursor

A program changes colours and moves the cursor by printing special characters. You can type them inside quotes, where they look strange, or write `CHR$`:

| `CHR$` | Does | `CHR$` | Does |
| --- | --- | --- | --- |
| 147 | clears the screen | 19 | cursor to the top left |
| 17, 145 | cursor down, up | 29, 157 | cursor right, left |
| 18, 146 | reversed letters on, off | 13 | new line |
| 14, 142 | small and capital letters; capitals and signs | 34 | a quote |
| 20 | deletes the character to the left | | |

| Colour | `CHR$` | Number | Colour | `CHR$` | Number |
| --- | --- | --- | --- | --- | --- |
| black | 144 | 0 | orange | 129 | 8 |
| white | 5 | 1 | brown | 149 | 9 |
| red | 28 | 2 | light red | 150 | 10 |
| cyan | 159 | 3 | dark grey | 151 | 11 |
| purple | 156 | 4 | grey | 152 | 12 |
| green | 30 | 5 | light green | 153 | 13 |
| blue | 31 | 6 | light blue | 154 | 14 |
| yellow | 158 | 7 | light grey | 155 | 15 |

The number is for `POKE $D020,n` (the border), `POKE $D021,n` (the background), `POKE 646,n` (the text on the C64) and `PLOT`.

## Asking

### INPUT

Prints a question mark and waits for an answer and RETURN.

```
INPUT name, name ...
INPUT "text"; name, name ...
```

<!-- keys: ANNA | 7 -->
```basic
10 INPUT "YOUR NAME";N$
20 INPUT A
30 PRINT "HELLO ";N$
40 PRINT "TWICE";A;"IS";A*2
```
```text
HELLO ANNA
TWICE 7 IS 14
```

- Several names want several answers, with commas: `INPUT X,Y` and `3,4`. Too few: `??` asks for the rest. Too many: `?EXTRA IGNORED`.
- A word where a number belongs: `?REDO FROM START`, and it asks again.
- An answer with a comma or a colon in it must be in quotes.
- RETURN alone leaves the variable as it was.
- At most 88 characters. The text before the semicolon must be in quotes; a variable cannot stand there, so `PRINT` it first with a `;` at the end.

<!-- keys: TWO | 2 -->
```basic
10 INPUT "HOW MANY";N
20 PRINT N*10
```
```text
?REDO FROM START
...
 20
```

### GET

Takes one key if one was pressed, and does not wait: no key is an empty text.

<!-- keys: <A> | <Q> -->
```basic
10 GET K$:IF K$="" THEN 10
20 PRINT "KEY ";K$;ASC(K$)
30 IF K$<>"Q" THEN 10
```
```text
KEY A 65
KEY Q 81
```

The cursor keys give `CHR$(17)`, `CHR$(145)`, `CHR$(29)` and `CHR$(157)`, RETURN `CHR$(13)`, F1 to F8 `CHR$(133)` to `CHR$(140)` in the order F1, F3, F5, F7, F2, F4, F6, F8.

`GET N` into a number gives 0 for no key, and a letter is `?SYNTAX ERROR`: better take a text. `GET A$,B$` takes two keys.

## Data in the program

### DATA, READ, RESTORE

`DATA` lines hold values; `READ` takes the next one each time, from the first `DATA` to the last. `RESTORE` begins again with the first.

```basic
10 FOR I=1 TO 2
20 READ N$,A
30 PRINT N$;" IS";A
40 NEXT
50 RESTORE:READ N$:PRINT N$
60 DATA ANNA,31,"BOB, JR",28
```
```text
ANNA IS 31
BOB, JR IS 28
ANNA
```

- Where the `DATA` lines are does not matter; the program passes over them.
- A text needs quotes only if it has a comma, a colon or spaces at its start.
- No more values: `?OUT OF DATA ERROR`. A text where a number is wanted: `?SYNTAX ERROR`.

## Functions

A function stands in a formula and gives back a value. What is in the brackets may be a formula too.

### Functions for numbers

| Function | Gives |
| --- | --- |
| `ABS(X)` | X without its minus |
| `INT(X)` | the whole number below: `INT(-1.5)` is -2 |
| `SGN(X)` | -1, 0 or 1: below, equal to or above 0 |
| `SQR(X)` | the square root; X not below 0 |
| `RND(1)` | a random number, from 0 to just below 1, a new one each time |
| `RND(0)` | one taken from the clocks; `RND(-5)`: always the same one, and the same row of them after it |
| `SIN(X)` `COS(X)` `TAN(X)` | of an angle in radians: 360 degrees are 2*π |
| `ATN(X)` | the angle whose tangent is X |
| `EXP(X)` | 2.71828183 to the power X |
| `LOG(X)` | the natural logarithm; X above 0. To base 10: `LOG(X)/LOG(10)` |
| `π` | 3.14159265, SHIFT and the arrow up |

```basic
10 PRINT ABS(-3);INT(-1.5);SGN(-7);SQR(16)
20 PRINT SIN(1);COS(0);ATN(1)*4
30 PRINT EXP(1);LOG(100)/LOG(10)
40 X=RND(-1):A=RND(1):X=RND(-1):B=RND(1)
50 PRINT A=B
60 D=INT(RND(1)*6)+1:PRINT D>=1 AND D<=6
```
```text
 3 -2 -1  4
 .841470985  1  3.14159266
 2.71828183  2
-1
-1
```

`INT(RND(1)*6)+1` is a dice: 1 to 6. These functions are the C64's own and no faster than in BASIC; work out what you need often once, into an array.

To round to two digits: `INT(X*100+.5)/100`.

### Functions for texts

| Function | Gives |
| --- | --- |
| `LEN(A$)` | how many characters |
| `LEFT$(A$,N)` | the first N |
| `RIGHT$(A$,N)` | the last N |
| `MID$(A$,P,N)` | N characters from the Pth on |
| `MID$(A$,P)` | all from the Pth on |
| `CHR$(N)` | the character with the code N, 0 to 255 |
| `ASC(A$)` | the code of the first character; an empty text is `?ILLEGAL QUANTITY ERROR` |
| `STR$(X)` | a number as a text, as `PRINT` shows it, with its leading space |
| `VAL(A$)` | the number at the start of a text; 0 if there is none |

```basic
10 A$="COMMODORE"
20 PRINT LEN(A$);LEFT$(A$,3);" ";RIGHT$(A$,3);" ";MID$(A$,4,2);" ";MID$(A$,6)
30 PRINT ASC("A");CHR$(66);STR$(7);LEN(STR$(7))
40 PRINT VAL("12 APPLES")+1;VAL("X")
50 FOR I=LEN(A$) TO 1 STEP -1:PRINT MID$(A$,I,1);:NEXT:PRINT
```
```text
 9 COM ORE MO DORE
 65 B 7 2
 13  0
ERODOMMOC
```

Asking for more characters than there are gives what there is. To print numbers below each other: `PRINT RIGHT$("     "+STR$(X),5)`.

### DEF FN

A function of your own, in one line, for numbers.

```
DEF FN name(name) = formula
```

```basic
10 DEF FN D(X)=INT(RND(1)*X)+1
20 DEF FN C(F)=(F-32)*5/9
30 PRINT FN C(212);FN C(32)
40 A=FN D(6):PRINT A>0 AND A<7
```
```text
 100  0
-1
```

The name in the brackets belongs to the function: a variable of that name keeps its value. Other variables in the formula are the program's. The `DEF` must have been run before the function is used, else `?UNDEF'D FUNCTION ERROR`.

### Time and the rest

| Function | Gives |
| --- | --- |
| `TI` | 60ths of a second since the C64 was switched on |
| `TI$` | the clock: 6 digits, `"HHMMSS"`. `TI$="120000"` sets it |
| `FRE(0)` | the bytes free for variables and texts |
| `POS(0)` | the column the cursor is in |
| `ST` | the [state of the last file command](#st) |

```basic
10 TI$="123000"
20 PRINT LEFT$(TI$,4)
30 PRINT "ABC";POS(0)
40 T=TI
50 IF TI-T<30 THEN 50
60 PRINT "HALF A SECOND LATER"
```
```text
1230
ABC 3
HALF A SECOND LATER
```

`TI` cannot be set, `TI$` can. Lines 40 and 50 are the way to wait: they take the same time however fast the program is.

## The machine

### POKE and PEEK

`PEEK(address)` reads a byte of the memory, `POKE address,value` writes one. The address is 0 to 65535, the value 0 to 255.

```basic
10 POKE $0400,1:PRINT PEEK(1024)
20 POKE $D020,0:PRINT PEEK($D020) AND 15
```
```text
 1
 0
```

Some useful addresses on the C64:

| Address | |
| --- | --- |
| `$0400` to `$07E7` | the screen, 40 characters a line, in screen codes |
| `$D800` to `$DBE7` | their colours |
| `$D020`, `$D021` | the border's and the background's colour |
| `$0286` (646) | the text's colour |
| `$C5` (197) | the key held down now; 64: none |
| `$C6` (198) | how many keys wait for `GET`; `POKE 198,0` forgets them |
| `$DC00`, `$DC01` | joystick 2, joystick 1: bits 0 to 4 are up, down, left, right, fire; **0** means pressed |
| `$D400` to `$D418` | the sound chip |

CBASIC and its programs use `$0801` to `$CFFF`. Do not POKE there, except into what [REM ** KF](#rem--kf) keeps free.

### WAIT

Stops until a byte of the memory has certain bits.

```
WAIT address, bits
WAIT address, bits, flip
```

It goes on when `(PEEK(address) XOR flip) AND bits` is not 0; `flip` is 0 if it is left out. So `WAIT 198,1` waits for a key. RUN/STOP gets you out.

```basic
10 POKE 820,6
20 WAIT 820,2:PRINT "BIT 1 IS SET"
30 WAIT 820,1,1:PRINT "BIT 0 IS NOT"
```
```text
BIT 1 IS SET
BIT 0 IS NOT
```

### SYS

Runs machine code at an address; its `RTS` comes back.

```
SYS address
```

The registers A, X, Y and the flags are taken from 780, 781, 782 and 783 first and are put there again afterwards. This prints a letter with the C64's own routine at `$FFD2`:

```basic
10 POKE 780,65:SYS $FFD2
20 PRINT
30 POKE 820,169:POKE 821,7:POKE 822,96
40 SYS 820:PRINT PEEK(780)
```
```text
A
 7
```

To write your own routines there is [MASM64](MASM64.md). `SYS a,x` is not possible on the C64.

### USR

`USR(X)` is a function in machine code. Its address is in 785 (low byte) and 786; X is handed over, and the answer taken, in the C64's floating-point accumulator at 97. Without an address it is `?ILLEGAL QUANTITY ERROR`.

```basic
10 POKE 820,96:POKE 785,820 AND 255:POKE 786,3
20 PRINT USR(5)
```
```text
 5
```

### LOAD

| In a program | |
| --- | --- |
| `LOAD "NAME",8,1` | loads machine code, a font or a picture to the address in the file. Then the program **starts again at its first line, with its variables kept** |
| `LOAD "NEXT",8` | goes on with another program. Only in a program made by `MAKE`; with `RUN` it is `?CBASIC CANNOT DO THIS` |

Because the program starts again, it must know that the loading is done:

```
10 IF A=0 THEN A=1:LOAD "FONT",8,1
20 PRINT "THE FONT IS THERE"
```

Keep the place free with [REM ** KF](#rem--kf).

## Files

### OPEN and CLOSE

```
OPEN number, device, channel, "name,type,way"
CLOSE number
```

- **number**: 1 to 255, yours, for the commands that follow. 10 files may be open at once.
- **device**: 0 keyboard, 1 tape, 3 screen, 4 or 5 printer, 8 to 30 disk drives.
- **channel**: for the disk 2 to 14, another for each open file; 15 is for commands.
- **type**: `S` a file of data, `P` a program, `U` a user file; **way**: `R` read, `W` write, `A` add at the end. Without them it reads.

```basic
10 OPEN 2,8,2,"SCORES,S,W"
20 PRINT#2,"ANNA":PRINT#2,75
30 CLOSE 2
40 OPEN 2,8,2,"SCORES,S,R"
50 INPUT#2,N$,P
60 CLOSE 2
70 PRINT N$;P
```
```text
ANNA 75
```

**Always `CLOSE` a file you wrote**, or it is lost. To write over a file, delete it first.

The command channel takes orders and tells how things went:

```basic
10 OPEN 15,8,15,"S0:NOTHERE"
20 INPUT#15,E,E$,T,S
30 PRINT E;E$;T;S
40 CLOSE 15
```
```text
 1 FILES SCRATCHED 0  0
```

| Order | |
| --- | --- |
| `S0:NAME` | delete NAME |
| `R0:NEW=OLD` | rename OLD to NEW |
| `C0:COPY=NAME` | copy NAME |
| `I0` | start the drive afresh |

The answer's first number is 0 or 1 when all is well, else an error: 62 no such file, 63 it exists already, 72 the disk is full, 74 no disk.

Device 2 (RS-232) is `?ILLEGAL DEVICE NUMBER ERROR`.

### PRINT to a file

`PRINT#number, value; value ...` writes what `PRINT` would show. Put each value in a `PRINT#` of its own, or a `","` between them: they must be told apart when they are read.

```
20 PRINT#2,N$;",";P
```

`PRINT#` is one word; `?#2` and `PRINT #2` do not work.

### INPUT and GET from a file

- `INPUT#number, name, name ...` reads values, each up to a comma or the end of a line, at most 88 characters.
- `GET#number, name$` reads one character. A byte 0 comes as an empty text: `A=ASC(A$+CHR$(0))`.

```basic
10 OPEN 2,8,2,"T,S,W":PRINT#2,"AB,C":CLOSE 2
20 OPEN 2,8,2,"T,S,R"
30 GET#2,A$:S=ST:PRINT ASC(A$+CHR$(0));
40 IF S=0 THEN 30
50 CLOSE 2
```
```text
 65  66  44  67  13
```

### CMD

`CMD number` sends what `PRINT` prints to that file from now on. `PRINT#number` and `CLOSE number` end it.

```basic
10 OPEN 2,8,2,"LOG,S,W":CMD 2
20 PRINT "INTO THE FILE"
30 PRINT#2:CLOSE 2
40 PRINT "ON THE SCREEN"
50 OPEN 2,8,2,"LOG,S,R":INPUT#2,A$:CLOSE 2
60 PRINT A$
```
```text
ON THE SCREEN
INTO THE FILE
```

With `OPEN 4,4:CMD 4` the printer gets it.

### ST

The state after the last command that used a file: 0 all well, 64 that was the last byte, other numbers an error (-128: no such device). Look at it right after reading and before using what was read, as above: the next command changes it.

## Directives

Orders to the compiler, in a `REM`, so that BASIC passes over them and the program still runs there. Put them at the start of the program.

### REM ** FI

`REM ** FI A,B,X`: these number variables are whole numbers, as if they were written `A%`. For counters and positions the program gets faster. Up to 32 names.

```basic
10 REM ** FI A,B
20 A=7:B=2
30 C=A/B:A=A/B
40 PRINT C;A
```
```text
 3.5  3
```

It counts from that line on, for the whole program below it.

### REM ** DL

Delay loops. From here on an empty loop (`FOR I=1 TO 500:NEXT`) takes as long as in BASIC, so old programs keep their pauses.

```basic
10 T=TI:FOR I=1 TO 1000:NEXT:A=TI-T
20 REM ** DL
30 T=TI:FOR I=1 TO 1000:NEXT:B=TI-T
40 PRINT B>A*3
```
```text
-1
```

### REM ** KF

Keep free. The program, its variables and texts stay out of this memory, where you POKE sprites, letters or a picture. Up to 8 areas, with commas; hex or not.

```
10 REM ** KF $3000-$3FFF,$2000-$20FF
20 IF A=0 THEN A=1:LOAD "FONT",8,1
```

- Areas are counted in pages of 256 bytes.
- On the C64 a place from `$1300` to `$8FFF` is possible: with `RUN` only if there is an REU (else your text may be there: `THIS MEMORY IS IN USE: TRY MAKE`), and always in a program that `MAKE` wrote. Those may use `$A000` to `$BFFF` too.
- `$0800` to `$12FF`, `$9000` to `$9FFF` and `$C000` to `$CFFF` are CBASIC's own.
- Without it, what you POKE at `$3000` may land on the program itself.

Other `REM **` lines, such as Blitz!'s `SE`, `NE` or `SP`, are ordinary remarks here: nothing is done and nothing is said.

### Lines for BASIC itself

What follows `::` is not compiled. The BASIC in the C64 runs it, as slowly as ever. It is for what CBASIC does not know.

```basic
10 A=5:N$="HI"
20 ::PRINT A;N$:A=A*2
30 PRINT A
```
```text
 5 HI
 10
```

- Simple variables are the same on both sides. Arrays and `DEF FN` are not: BASIC has its own there, and a line that names an array of the program is refused.
- `FOR` and `NEXT` must both be on the line.
- Refused after `::`: `GOTO`, `GOSUB`, `RETURN`, `RUN`, `THEN` with a line, `READ`, `DATA`, `RESTORE`, `CLR`, `NEW`, `LIST`, `CONT`, `LOAD`, `SAVE`. Hex numbers are a `?SYNTAX ERROR` there.
- BASIC gets 1 KB for its variables in these lines; the program grows by about 1.5 KB.

BASIC itself does not know `::`, so such a program runs only here.

## The editor

It is the one in [EDITOR.md](EDITOR.md). What is different:

| | |
| --- | --- |
| Files | `.BAS`: text **with** the line numbers, as `GOTO` needs them |
| `LOAD "NAME"` | reads `.BAS` files, and BASIC's own programs as you saved them in BASIC. `SAVE "NAME"` writes text |
| A line | up to 250 characters in a file |
| `RUN 100` | compiles, then starts at line 100 |
| `RENUM` | the numbers after `GOTO`, `GOSUB` and `THEN` change with the lines |
| `NAMES` | lists the lines that name something: a `REM` at a line's start, `DIM`, `DEF FN`. `NAMES S`: those whose name begins with S |
| `LIST DRAW` | lists from the first such line with DRAW in it. So a `REM` is a bookmark |
| `MAKE "NAME"` | [below](#make-a-program-of-its-own) |
| no direct mode | `PRINT 5` without a number is `?SYNTAX ERROR` |

<!-- keys: RENUM | LIST -->
```basic
5 A=A+1
7 IF A<3 THEN 5
9 PRINT A:GOTO 11
11 END
```
```text
10 A=A+1
20 IF A<3 THEN 10
30 PRINT A:GOTO 40
40 END
```

<!-- keys: NAMES -->
```basic
10 REM COUNTS THE STARS
20 DIM S(9)
30 S(1)=1
40 REM DRAWS THEM
50 PRINT S(1)
```
```text
10 REM COUNTS THE STARS
20 DIM S(9)
40 REM DRAWS THEM
```

## MAKE: a program of its own

`MAKE "MAZE2"` writes the program to the disk as machine code. It runs without CBASIC: from Bench, CLI, or with `LOAD` and `RUN` in BASIC. It is 36 blocks or more, as it brings what it needs along. An older file of that name is replaced. At its end the screen stays and the colours go back.

From CLI: `CBASIC MAZE.BAS MAZE2 /M` makes it and comes back. Without the second name it is called `MAZE.CMP`.

`RUN` stops at the first mistake. `MAKE` goes on and shows up to ten:

<!-- keys: MAKE "X" -->
```basic
10 PRINT "A"
20 PRIMT "B"
30 A$=5
```
```text
MAKE "X"
...
?SYNTAX ERROR IN 20
...
?TYPE MISMATCH ERROR IN 30
```

Jumps to lines that are not there are looked at last: you see the first of them, once all else is right.

`RUN "MAZE2"` runs a program from the disk and comes back to your text (start CBASIC from Bench or CLI for this, else `?NO SHELL`). Without an REU a text over about 8000 characters is loaded again from its file, and you are asked first if it is not saved.

## Larger programs

| | `RUN` | `MAKE` |
| --- | --- | --- |
| C64 without an REU | about 8,000 characters of text; above it `NO ROOM BESIDE THE TEXT: TRY MAKE` | about 18,000 |
| C64 with an REU, started from Bench or CLI | about 18,000 | about 18,000 |
| C128 | 8,930 | 8,930 |

## CBASIC128

On the C128, in its own mode, use `CBASIC128`, in 40 or 80 columns. All of the above is the same; `PRINT @` and `PLOT` go to column 79 in 80 columns. It also knows most of BASIC 7's words. Those for loops and decisions are compiled and fast. Those marked **R** are done by the C128's ROM with your values: they work as in BASIC 7 and take as long.

Some addresses are others: how many keys wait is in `$D0` (208), the text's colour in `$F1` (241), and `POKE` and `PEEK` see the memory as with `BANK 15`. The program is at `$1C01` and above, its data below `$8000`.

### DO and LOOP

```
DO ... LOOP
DO WHILE condition ... LOOP          DO UNTIL condition ... LOOP
DO ... LOOP WHILE condition          DO ... LOOP UNTIL condition
EXIT
```

Repeats what is between them: for ever, while a condition is true, or until it is. `EXIT` goes on behind the `LOOP`.

```basic7
10 I=0
20 DO WHILE I<3:PRINT I;:I=I+1:LOOP
30 PRINT
40 DO:I=I-1:PRINT I;:LOOP UNTIL I=0
50 PRINT
60 DO:I=I+1:IF I=5 THEN EXIT
70 LOOP:PRINT "OUT AT";I
```
```text
 0  1  2
 2  1  0
OUT AT 5
```

With the condition at `DO` the loop may run not at all; at `LOOP` it runs at least once. 24 may be inside each other, `BEGIN` counted too. A `LOOP` without its `DO` or the other way round is said before the program starts.

### ELSE, BEGIN, BEND

`:ELSE` on the same line as `THEN` is for when the condition is false. `BEGIN` ... `BEND` make one piece of several lines.

```basic7
10 FOR N=1 TO 2
20 IF N=1 THEN PRINT "ONE":ELSE PRINT "NOT ONE"
30 NEXT
40 IF N=3 THEN BEGIN
50 PRINT "N IS 3"
60 PRINT "NOW"
70 BEND:ELSE PRINT "N IS NOT 3"
```
```text
ONE
NOT ONE
N IS 3
NOW
```

The colon before `ELSE` is needed. An `ELSE` belongs to the last `IF`.

### Other statements

| Statement | |
| --- | --- |
| `GETKEY A$` | waits for a key, and takes it as `GET` does |
| `SLEEP n` | waits n seconds, 0 to 65535 |
| `SCNCLR`, `SCNCLR 0`, `SCNCLR 5` | clears the screen you look at, the 40-column one, the 80-column one |
| `RESTORE 200` | the next `READ` takes the `DATA` from line 200 on |
| `SYS a,a,x,y,s` | the registers A, X, Y and the flags after the address; each may be left out from the end |
| `FAST`, `SLOW` | 2 MHz, and back. The 40-column screen is blank meanwhile |
| `BANK 15`, `BANK 0` | accepted, change nothing; other numbers are refused |

<!-- keys: <Y> -->
```basic7
10 RESTORE 60:READ A$:PRINT A$
20 GETKEY K$:PRINT "KEY ";K$
30 SYS $FFD2,65:PRINT
40 T=TI:SLEEP 1:PRINT TI-T>=59
50 DATA FIRST
60 DATA SECOND
```
```text
SECOND
KEY Y
A
-1
```

### Functions of BASIC 7

| Function | Gives |
| --- | --- |
| `HEX$(N)` | 4 hex digits |
| `DEC("FF")` | the number of up to 4 hex digits |
| `INSTR(A$,B$)` `INSTR(A$,B$,P)` | where B$ is in A$ (from character P on); 0: nowhere |
| `XOR(A,B)` | the bits that are in one of them only |
| `ERR$(N)` **R** | the text of error number N |
| `JOY(1)` `JOY(2)` **R** | the joystick: 0 nothing, 1 up, then clockwise to 8; 128 more with fire |
| `POT(N)` **R** | paddle 1 to 4, 0 to 255; 256 more with its button |
| `PEN(N)` **R** | the light pen: 0 and 1 column and line in 40 columns, 2 and 3 in 80, 4: pressed |
| `RGR(0)` **R** | the `GRAPHIC` mode |
| `RCLR(N)` **R** | the colour of source N, [below](#colours-and-windows) |
| `RWINDOW(N)` **R** | 0: the window's last line, 1: its last column, 2: 40 or 80 |
| `RDOT(N)` **R** | the drawing cursor: 0 column, 1 line, 2 the colour source there |
| `RSPRITE` `RSPPOS` `RSPCOLOR` `BUMP` **R** | [sprites](#sprites) |
| `DS`, `DS$` **R** | how the last disk command went: number, text |

```basic7
10 PRINT HEX$(53280);DEC("D020")
20 PRINT INSTR("HELLO WORLD","O");INSTR("HELLO WORLD","O",6)
30 PRINT XOR(5,3);ERR$(11)
```
```text
D020 53280
 5  8
 6 SYNTAX
```

### PRINT USING

**R**. Prints numbers and texts in a given form.

```
PRINT USING "form"; value, value ...
PRINT#n, USING "form"; value ...
```

| In the form | |
| --- | --- |
| `#` | one digit or letter |
| `.` | the decimal point |
| `,` | a comma between the thousands |
| `+` or `-` | the place of the sign |
| `$` | a dollar before the number |
| `=` `>` | a text in the middle, at the right |
| `↑↑↑↑` | with an exponent |

```basic7
10 PRINT USING "###.##";3.14159
20 PRINT USING "###.##";125.5
30 PRINT USING ">#######";"AB"
40 PUDEF "*":PRINT USING "#####";200
```
```text
  3.14
125.50
      AB
**200
```

A number that does not fit is printed as stars. `PUDEF "abcd"` sets the characters for the empty places, the comma, the point and the dollar.

### Colours and windows

All **R**.

| Statement | |
| --- | --- |
| `COLOR source, colour` | colours are **1 to 16** here: one more than the numbers [above](#colours-and-the-cursor). Sources: 0 background, 1 to 3 the colours for drawing, 4 border, 5 text, 6 the 80-column background |
| `CHAR source, x, y, "text", r` | prints at column x, line y; r = 1: reversed. The source counts on a drawing only |
| `WINDOW left, top, right, bottom, clear` | the text stays in this part of the screen; clear = 1 clears it. Two HOMEs end it: `PRINT CHR$(19);CHR$(19)` |
| `WIDTH 1`, `WIDTH 2` | lines drawn single or double |

```basic7
10 PRINT CHR$(147):COLOR 5,2
20 WINDOW 5,5,20,12
30 PRINT RCLR(5);RWINDOW(0);RWINDOW(1);RWINDOW(2)
```
```text
 2  7  15  40
```

### Sprites

All **R**. Sprites are small pictures that move over the screen (40 columns), 1 to 8.

| Statement or function | |
| --- | --- |
| `SPRITE n,on,colour,behind,wide,high,mode` | each 0 or 1 but the colour (1 to 16); mode 1: several colours |
| `MOVSPR n,x,y` | puts it there. `+x,-y`: from where it is; `d;a`: distance d at angle a |
| `MOVSPR n,angle#speed` | lets it fly by itself, speed 0 to 15; 0 degrees is up, 90 right |
| `SPRCOLOR a,b` | the two colours shared by all sprites of mode 1 |
| `SPRSAV a,b` | copies a picture: sprite number or text variable, to sprite number or text variable |
| `RSPRITE(n,k)` | what `SPRITE` set: k = 0 on, 1 colour, 2 behind, 3 wide, 4 high, 5 mode |
| `RSPPOS(n,k)` | k = 0 x, 1 y, 2 speed |
| `RSPCOLOR(1)`, `(2)` | what `SPRCOLOR` set |
| `BUMP(1)`, `BUMP(2)` | which sprites met another, met the picture; one bit each |

Their pictures are at 3584 (`$0E00`), 64 bytes a sprite, 3 bytes a line, 21 lines.

```basic7
10 FOR I=0 TO 62:POKE 3584+I,255:NEXT
20 SPRITE 1,1,3
30 MOVSPR 1,100,80
40 PRINT RSPRITE(1,1);RSPPOS(1,0);RSPPOS(1,1)
50 MOVSPR 1,90#2:SLEEP 1
60 SPRITE 1,0
```
```text
 3  100  80
```

When the program ends its sprites are switched off.

### Sound

All **R**.

| Statement | |
| --- | --- |
| `VOL n` | loudness, 0 to 15. First of all: it may be 0 |
| `SOUND voice, pitch, time, way, low, step, wave, width` | voice 1 to 3, pitch 0 to 65535, time in 60ths; the rest may be left out: way 0 up, 1 down, 2 to and fro, from pitch to low in steps; wave 0 triangle, 1 sawtooth, 2 pulse, 3 noise |
| `PLAY "notes"` | notes `A` to `G`; `#` sharp, `$` flat; before them the length: `W H Q I S`, `.` half as long again; `R` a rest. `V1` to `V3` voice, `O0` to `O6` octave, `T0` to `T9` instrument, `U0` to `U9` loudness, `X1` filter on, `M` wait for all voices |
| `TEMPO n` | speed of `PLAY`, 1 to 255; 8 at the start |
| `ENVELOPE n,a,d,s,r,wave,width` | instrument n, 0 to 9: attack, decay, sustain, release, 0 to 15 |
| `FILTER f,low,band,high,res` | the filter: 0 to 2047, three switches, resonance 0 to 15 |

```
10 VOL 8:TEMPO 12
20 PLAY "V1 O4 T0 Q C D E F H G"
30 SOUND 1,8000,30
```

Sound stops when the program ends.

### Drawing

All **R**. For the 40-column screen. A program with these words is made for another place in the memory, as the picture takes 9 KB.

| Statement | |
| --- | --- |
| `GRAPHIC mode, clear, line` | 0 text, 1 drawing, 2 drawing with text below line, 3 and 4 the same with four colours, 5 the 80-column text. clear = 1 clears it |
| `GRAPHIC CLR` | here only shows the text again |
| `DRAW source, x,y TO x,y TO ...` | a point, or lines |
| `BOX source, x1,y1, x2,y2, angle, filled` | |
| `CIRCLE source, x,y, rx,ry, from, to, turned, step` | also ovals, arcs; step 120 is a triangle, 90 a square |
| `PAINT source, x,y, mode` | fills an area |
| `LOCATE x,y` | the drawing cursor |
| `SCALE 1, xmax, ymax` | other numbers for the corners; `SCALE 0` off |
| `SSHAPE A$, x1,y1, x2,y2` | a part of the picture into a text |
| `GSHAPE A$, x,y, mode` | and back onto it |

The source is a colour source: 0 rubs out, 1 is the drawing colour; 2 and 3 only in modes 3 and 4. x is 0 to 319 (159 in modes 3 and 4), y 0 to 199.

```
10 COLOR 0,1:COLOR 1,8:GRAPHIC 1,1
20 BOX 1,20,20,300,180
30 CIRCLE 1,160,100,60,50
40 PAINT 1,160,100
50 GETKEY A$:GRAPHIC 0
```

### Disk commands

All **R**. Names may be texts in quotes or a variable in brackets, `(F$)`; numbers that are formulas are in brackets too. `D0` or `D1` is the drive of a double one, `U9` the device; without them drive 0, device 8.

| Statement | |
| --- | --- |
| `DOPEN#n,"NAME"`, `...,W`, `...,L80` | opens a file to read, to write, with records of 80 bytes |
| `APPEND#n,"NAME"` | opens it to write on at its end |
| `DCLOSE#n`, `DCLOSE` | closes file n, all files |
| `RECORD#n,r,b` | goes to record r, byte b |
| `DIRECTORY`, `CATALOG`, `DIRECTORY "T*"` | shows the disk's contents |
| `SCRATCH "NAME"` | deletes, in a program without asking |
| `RENAME "OLD" TO "NEW"` | |
| `COPY "A" TO "B"`, `CONCAT "A" TO "B"` | copies A; writes A at the end of B |
| `HEADER "NAME",Iid` | **formats the disk: all is lost** |
| `COLLECT` | puts the disk's list of free blocks in order |
| `BACKUP D0 TO D1` | copies a whole disk in a double drive |
| `DCLEAR` | starts the drive afresh, closes all |
| `BLOAD "NAME",Bbank,Paddress` | loads to a place in the memory; the program goes on behind it |
| `BSAVE "NAME",Bbank,Pfirst TO Plast` | saves a part of the memory; last is one more than the last byte |

<!-- skip: the simulator has no serial bus for BASIC 7's DOPEN; tests/b7dsk.bas shows the same in VICE -->
```basic7
10 DOPEN#2,"SCORES",W:PRINT#2,"ANNA":DCLOSE#2
20 PRINT DS
30 DOPEN#2,"SCORES":INPUT#2,A$:DCLOSE#2
40 PRINT A$
50 SCRATCH "SCORES":PRINT LEFT$(DS$,18)
```
```text
 0
ANNA
01,FILES SCRATCHED
```

### Memory expansion

All **R**, with an REU.

| Statement | |
| --- | --- |
| `STASH n, here, there, bank` | copies n bytes from the C128's address `here` to the REU's `there`, 64 KB bank 0 to 15 |
| `FETCH n, here, there, bank` | back |
| `SWAP n, here, there, bank` | exchanges them |

`RREG A,X,Y,S` **R** puts the registers after the last `SYS` into these variables.

### BASIC 7 words that are not accepted

They are `?CBASIC CANNOT DO THIS`, with the line:

- **Catching errors**: `TRAP`, `RESUME`, `COLLISION`
- **The disk**: `DLOAD`, `DSAVE`, `DVERIFY`, `BOOT`
- **About the program itself**: `AUTO`, `DELETE`, `RENUMBER`, `HELP`, `TRON`, `TROFF`, `KEY`, `MONITOR`, `SPRDEF`
- `POINTER`, `SCNCLR` 1 to 4, `BANK` 1 to 14, `QUIT`, `OFF`

`ER` and `EL` are refused, as `TRAP` is; `GO 64` is a `?SYNTAX ERROR`.

`MID$(A$,2)="X"`, which changes a part of a text, is not there either. Write `A$=LEFT$(A$,1)+"X"+MID$(A$,3)`.

After `::` BASIC 7 does a line with all it knows, with up to 16 of your variables in it.

## Error messages

With the line, as in BASIC: `?SYNTAX ERROR IN 20`. What can be seen from the text is said **before the program starts**.

Before it starts:

| Message | Means |
| --- | --- |
| SYNTAX | a typing mistake, a missing bracket, a BASIC word in a name |
| CBASIC CANNOT DO THIS | a word [it does not do](#what-it-does-not-do). While it runs: a [LOAD](#load) of another program. Also a number too many in the brackets of an array |
| UNDEF'D STATEMENT | `GOTO`, `GOSUB`, `THEN` or `ON` with a line that is not there |
| TYPE MISMATCH | a text where a number belongs, or the other way round |
| BAD SUBSCRIPT | an array with two numbers in one place and one in another |
| OVERFLOW | a number in the program above 1.7E38 |
| OUT OF MEMORY | too large, or too many variables: [Limits](#limits) |
| LOOP NOT FOUND, LOOP WITHOUT DO, BEND NOT FOUND | C128: see [DO](#do-and-loop) and [BEGIN](#else-begin-bend) |
| NO ROOM BESIDE THE TEXT: TRY MAKE | see [Larger programs](#larger-programs) |
| THIS MEMORY IS IN USE: TRY MAKE | see [REM ** KF](#rem--kf) |

While it runs:

| Message | Means |
| --- | --- |
| ILLEGAL QUANTITY | a number outside what is allowed: `POKE 1024,256`, `SQR(-1)`, `CHR$(300)` |
| BAD SUBSCRIPT | a place outside the array |
| REDIM'D ARRAY | `DIM` for an array that is there already |
| DIVISION BY ZERO, OVERFLOW | |
| NEXT WITHOUT FOR, RETURN WITHOUT GOSUB | |
| OUT OF DATA | `READ` after the last value |
| OUT OF MEMORY | arrays and texts too large; or loops and subroutines too deep |
| STRING TOO LONG | over 255 characters |
| FORMULA TOO COMPLEX | too many texts joined in one formula |
| UNDEF'D FUNCTION | `FN` before its `DEF` |
| SYNTAX | a text in `DATA` where `READ` wants a number |
| FILE OPEN, FILE NOT OPEN, TOO MANY FILES, FILE NOT FOUND, DEVICE NOT PRESENT, NOT INPUT FILE, NOT OUTPUT FILE, MISSING FILE NAME, ILLEGAL DEVICE NUMBER | about files: see [OPEN](#open-and-close) |
| FILE DATA | `INPUT#` read a text into a number |
| LOAD | the file could not be read to its end |
| BREAK IN 20 | RUN/STOP or `STOP` |

And in the editor:

| Message | Means |
| --- | --- |
| MACHINE CODE BEHIND IT: LEFT OUT | the BASIC program you loaded has machine code after its last line; only the lines were read |
| SOURCE LOST | the program run with `RUN "NAME"` used the memory where your text was |
| NO SHELL | `RUN "NAME"` needs CBASIC started from Bench or CLI |

## Limits

| | C64 | C128 |
| --- | --- | --- |
| text in the editor | 21,500 characters | 8,930 |
| the compiled program with its data | 21 KB, shared with the text; 32 KB with an REU or `MAKE` | 19,968 bytes; 10,752 if it draws |
| a line | 80 typed, 250 in a file | the same |
| variables | 255 | 255 |
| arrays | 64 | 64 |
| numbers in an array's brackets | 12 | 12 |
| different numbers that are not whole, or above 32767 | 170 | 170 |
| loops and subroutines inside each other | 24 | 24 |
| text | 255 characters | 255 |
| an `INPUT` | 88 characters | 88 |
| `REM ** FI`, `REM ** KF` | 32 names, 8 areas | the same |
| your variables in one **R** command or `::` line | | 16 |

## What differs from Commodore's BASIC

- **More**: hex numbers, `PRINT @`, `PLOT`, `FOR I%=`, the directives, `::`.
- Typing mistakes, missing lines and mixed-up kinds are found before the program starts, not when it gets there.
- It is faster, so loops for waiting are too short: [REM ** DL](#rem--dl) or [TI](#time-and-the-rest).
- RUN/STOP is looked at in `NEXT` and jumps backwards, not in every statement.
- Making room for texts ("garbage collection") takes no noticeable time.
- Programs that POKE into BASIC's own memory or into their own lines do not work, nor does machine code that looks for BASIC's variables.
- `FOR` loops and subroutines inside each other share 24 places.
- `CLR` in a subroutine does not lose the way back.

## What it does not do

- `SAVE`, `VERIFY`, `LIST`, `CONT`, `NEW` in a program; `RUN` with a number; `SYS` with registers on the C64
- RS-232 (device 2)
- commands without a line number
- commands that an extension added to BASIC (Simons' BASIC, JiffyDOS's `@`), except perhaps after `::`
- the [BASIC 7 words](#basic-7-words-that-are-not-accepted) named above

[LANGUAGES.md](../LANGUAGES.md) compares it with the other languages.
