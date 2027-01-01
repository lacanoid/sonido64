# RUN64 COBOL: reference manual

Everything run64's COBOL understands, each thing with a short example. Version 0.27 (C64), 0.29 (C128). To learn by doing, begin with the [short manual](../../../languages/cobol/manual.md) that is also on the disk; how it works inside is in [languages/cobol](../../../languages/cobol/README.md).

COBOL (COmmon Business-Oriented Language, 1959) was made for shops, banks and offices. It reads almost like English: `ADD PRICE TO TOTAL.` This one is a part of COBOL-74, with `END-IF` and `END-PERFORM` from COBOL-85 and forms on the screen.

**Contents**

- [A first program](#a-first-program)
- [How a program is written](#how-a-program-is-written): lines, names, texts, numbers, periods
- [The four divisions](#the-four-divisions)
- [A program in several files](#a-program-in-several-files): COPY
- [Data](#data): [level numbers](#level-numbers), [PICTURE](#picture), [VALUE](#value), [OCCURS](#occurs), [groups](#groups), [FILLER](#filler), [REDEFINES](#redefines), [a piece of a text](#a-piece-of-a-text)
- [Moving and working out](#moving-and-working-out): [MOVE](#move), [ADD](#add), [SUBTRACT](#subtract), [MULTIPLY](#multiply), [DIVIDE](#divide), [COMPUTE](#compute), [how numbers behave](#how-numbers-behave)
- [Deciding](#deciding): [IF](#if), [conditions](#conditions)
- [Repeating and jumping](#repeating-and-jumping): [paragraphs](#paragraphs-and-sections), [PERFORM](#perform), [GO TO](#go-to), [STOP RUN](#stop-run), [EXIT](#exit), [CONTINUE](#continue)
- [Printing and asking](#printing-and-asking): [DISPLAY](#display), [ACCEPT](#accept)
- [Forms](#forms): [AT and WITH](#at-and-with), [SCREEN SECTION](#screen-section)
- [Files of lines](#files-of-lines): [SELECT](#select), [FD](#fd), [OPEN](#open), [WRITE](#write), [READ](#read), [CLOSE](#close), [FILE STATUS](#file-status)
- [Relative files](#relative-files): [READ](#read-by-number), [WRITE](#write-by-number), [REWRITE](#rewrite), [DELETE](#delete), [START](#start)
- [dBase files](#dbase-files)
- [CALL: the C64's own things](#call-the-c64s-own-things): [screen](#the-screen), [sound](#sound), [keys, time, chance](#keys-time-chance), [memory](#memory), [the disk](#the-disk)
- [Error messages](#error-messages)
- [Reserved words](#reserved-words)
- [Limits](#limits), [the C64 and the C128](#the-c64-and-the-c128), [what standard COBOL has more](#what-standard-cobol-has-more)

## A first program

Start COBOL (from Bench, or `COBOL` in CLI) and type:

```
10 IDENTIFICATION DIVISION.
20 PROGRAM-ID. SQUARES.
30 DATA DIVISION.
40 WORKING-STORAGE SECTION.
50 01 N PIC 99.
60 01 SQUARE PIC ZZZ9.
70 PROCEDURE DIVISION.
80     PERFORM VARYING N FROM 1 BY 1 UNTIL N > 10
90         COMPUTE SQUARE = N * N
100        DISPLAY N " " SQUARE
110    END-PERFORM.
120    STOP RUN.
RUN
```

The numbers in front belong to the [editor](EDITOR.md): they keep the lines in order, as in BASIC, and are not part of the program. `SAVE "SQUARES"` keeps it as `SQUARES.CBL`, `MAKE "SQUARES"` makes a program that runs without COBOL (about 120 blocks). From here on, examples are shown without those numbers, as they are in the file.

## How a program is written

- In capital letters, lines up to 80 characters. Standard COBOL has fixed columns; here a line may begin anywhere. Indent as you like.
- A statement may go over several lines, and a line may hold several statements. Commas and semicolons count as spaces.
- **A sentence ends with a period.** A missing or an extra period is the most common mistake in COBOL.
- **Names** have letters, digits and hyphens, and at least one letter: `TOTAL`, `BEST-SCORE`, `1ST`. Only the first 30 characters count. A name cannot be a [reserved word](#reserved-words).
- So **a minus needs spaces around it**: `A - B` subtracts, `A-B` is a name.
- **Remarks**: a line that begins with `*`, or anything after `*>`. So do not begin a line of a formula with the `*` of a multiplication.
- **Texts** stand in quotes, `"HELLO"` or `'HELLO'`, up to 80 characters, on one line. The quote itself is written twice: `'IT''S'`.
- **Numbers**: `42`, `-7`, `3.5`, `.5`.
- Words for values: `ZERO`, `ZEROS`, `ZEROES` and `SPACE`, `SPACES`.

```cobol
PROCEDURE DIVISION.
* THIS IS A REMARK
    DISPLAY "ONE, "     *> AND SO IS THIS
        "TWO, " 'IT''S'.
    DISPLAY 3.5 " " -7 " " .5.
```
```text
ONE, TWO, IT'S
3.5 -7 0.5
```

`RUN` first reads the whole program: the data, the names and the paragraphs are checked then. A mistake inside a statement is found only when the program gets there.

## The four divisions

In this order. Only the PROCEDURE DIVISION must be there.

| Division | What is in it |
| --- | --- |
| `IDENTIFICATION DIVISION.` (or `ID DIVISION.`) | the program's name, `PROGRAM-ID. SHOP.` It is passed over, and so are `AUTHOR.` and other lines there |
| `ENVIRONMENT DIVISION.` | the [files](#select): only the `SELECT` sentences are read |
| `DATA DIVISION.` | the variables. `FILE SECTION.` (the files' records), `WORKING-STORAGE SECTION.`, `SCREEN SECTION.` |
| `PROCEDURE DIVISION.` | what the program does |

```cobol
IDENTIFICATION DIVISION.
PROGRAM-ID. SHOP.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 PRICE  PIC 999V99 VALUE 2.50.
01 TOTAL  PIC ZZZ9.99.
PROCEDURE DIVISION.
MAIN.
    MULTIPLY PRICE BY 3 GIVING TOTAL.
    DISPLAY "TOTAL:" TOTAL.
    STOP RUN.
```
```text
TOTAL:   7.50
```

Do not leave out `WORKING-STORAGE SECTION.`: without it the items after `DATA DIVISION.` are passed over, and their names are then `?UNDEFINED`. A `SCREEN SECTION` comes after it (or after an `FD`).

## A program in several files

### COPY

`COPY NAME.` puts in the lines of `NAME.CBL` from the disk, as if they stood there. So a long program can be several files, and programs that use the same file can share its description.

The file PRICES.CBL:

<!-- file: PRICES -->
```cobol
01 TEA    PIC 9V99 VALUE 1.20.
01 COFFEE PIC 9V99 VALUE 2.50.
```

The program:

```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
COPY PRICES.
01 BILL PIC ZZ9.99.
PROCEDURE DIVISION.
    COMPUTE BILL = TEA * 2 + COFFEE.
    DISPLAY BILL.
    STOP RUN.
```
```text
  4.90
```

- It may stand anywhere, also inside a record or a paragraph. The period belongs to it: the text goes on behind it.
- A name with a character other than letters, digits and `-`, or with an ending of its own, goes in quotes: `COPY "PRICES.TXT".`
- `RUN` reads the files from the drive the program came from, so `SAVE` a part before you RUN the main program.
- Only the part you work on must fit into memory. A file that is copied is not kept there, only its translation: it can be longer than the free memory shown.
- A mistake names its file, while the program runs, too: `?SUBSCRIPT ERROR IN 30 OF PRICES.CBL`.
- A copied file cannot copy another one (`?COPY IN A COPY`), as in the standard. `REPLACING` is not there.
- `MAKE` puts all of them into the program it writes, so that one needs no other file. Here they must fit together with the program's own text; an error in it says the line only.

On the disk: SIGN writes a guest book and GUESTS shows it; both copy GUESTREC.

## Data

Variables are called data items. Every one is declared:

```
01 name PIC picture VALUE value OCCURS n TIMES.
```

### Level numbers

`01` starts an item, or a [group](#groups) of items. The items in a group have higher numbers: `05`, `10`. `77` is the same as `01`. Levels 66 and 88 are not there.

### PICTURE

`PIC` (or `PICTURE`, or `PIC IS`) draws what the item holds, a sign for each character:

| Sign | Means |
| --- | --- |
| `9` | a digit |
| `X`, `A` | any character. `A` does not check that it is a letter |
| `V` | where the decimal point is; it takes no place and is not shown |
| `S` | the number may be negative; the minus is shown, a plus is not |
| `Z` | a digit, but a zero in front is shown as a space |
| `.` | a decimal point that is shown |
| `-` | the number may be negative; a minus or a space is shown in front of the first digit |
| `9(5)` | the sign before the bracket, 5 times: `99999` |

An item is a **number** (`9 Z V S . -`) or a **text** (`X A`), not a mixture.

```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 A PIC 9(5)    VALUE 42.
01 B PIC S999    VALUE -7.
01 C PIC 999V99  VALUE 12.5.
01 D PIC ZZ9     VALUE 7.
01 E PIC ZZ9.99  VALUE 3.5.
01 F PIC -ZZ9    VALUE -5.
01 G PIC -ZZ9    VALUE 5.
01 H PIC X(5)    VALUE "HI".
PROCEDURE DIVISION.
    DISPLAY "[" A "][" B "][" C "][" D "]".
    DISPLAY "[" E "][" F "][" G "][" H "]".
```
```text
[00042][-007][01250][  7]
[  3.50][  -5][   5][HI   ]
```

- **To show decimals, use `.`**: work with `PIC 999V99` and move it to a `PIC ZZ9.99` before you DISPLAY it. Unlike in standard COBOL, a number with `Z` or `.` may be worked with too.
- **A number keeps only the digits its picture has**: 1234 in a `PIC 99` is 34. Without `S` or `-` it forgets its minus.
- A number has 1 to 36 digits. Those with up to 9 are much faster.
- Each `-` is only a sign, not a digit: `PIC --9` holds one digit. A minus after the digits is shown in front all the same.
- A `Z` behind the point is a decimal digit, as `9` is: `ZZZ.ZZ` of 12.34 is ` 12.34`.
- A text has at most 255 characters: `PIC X(300)` is a `?PICTURE ERROR`.
- No commas, `$`, `*`, `CR`, `DB`, `B`, `/` or `P` in pictures.

### VALUE

What the item holds when the program starts: a number for a number, a text for a text, `ZERO` or `SPACES`. `VALUE IS` and `VALUES` are the same. Without it, a number is 0 and a text is spaces. A text too long is cut.

With [OCCURS](#occurs), every element gets it. A group cannot have one: give it to the items inside.

Mind the quotes: `PIC 99 VALUE "12"` is 0, and `PIC XX VALUE 12` is spaces.

### OCCURS

A table: several items of one name, numbered from 1.

```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 SCORE PIC 999 OCCURS 5 TIMES.
01 I     PIC 9.
PROCEDURE DIVISION.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > 5
        COMPUTE SCORE(I) = I * I
    END-PERFORM.
    MOVE 3 TO I.
    DISPLAY SCORE(I) " " SCORE(I + 1) " " SCORE(5).
```
```text
009 016 025
```

- The number in brackets may be a formula: `SCORE(I * 2 - 1)`. Outside the table it is a `?SUBSCRIPT ERROR`.
- 1 to 255 elements, else `?OCCURS SIZE ERROR`.
- One dimension only: `OCCURS` inside `OCCURS` is `?2 DIMENSIONS`.

### Groups

A name without a picture holds the items below it with higher level numbers. Used by its own name, it is one long text.

```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 PLAYER.
   05 NAME   PIC X(6) VALUE "ADA".
   05 POINTS PIC 9(4) VALUE 150.
01 BEST.
   05 B-NAME   PIC X(6).
   05 B-POINTS PIC 9(4).
PROCEDURE DIVISION.
    MOVE PLAYER TO BEST.
    DISPLAY B-NAME B-POINTS.
    DISPLAY PLAYER.
    IF PLAYER = BEST DISPLAY "THE SAME".
    MOVE "BOB   0070" TO PLAYER.
    DISPLAY POINTS.
```
```text
ADA   0150
ADA   0150
THE SAME
0070
```

- A group may be DISPLAYed, MOVEd, compared, ACCEPTed and written to a file. As a text it has at most 255 characters.
- Groups may stand in groups, 8 deep.
- A group with `OCCURS` is a table of records, each item with the number behind it:

```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 STOCK.
   05 THING OCCURS 3.
      10 NAME   PIC X(5).
      10 PIECES PIC 99.
PROCEDURE DIVISION.
    MOVE "BOLT" TO NAME(2).
    MOVE 40 TO PIECES(2).
    MOVE THING(2) TO THING(3).
    SUBTRACT 1 FROM PIECES(3).
    DISPLAY THING(3).
```
```text
BOLT 39
```

### FILLER

A place in a group that needs no name: `05 FILLER PIC X(2) VALUE ": ".`

### REDEFINES

Another view of the same characters. Here a text becomes a table:

```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 DAY-TEXT PIC X(21) VALUE "MONTUEWEDTHUFRISATSUN".
01 DAYS REDEFINES DAY-TEXT.
   05 DAY-NAME PIC X(3) OCCURS 7.
01 TODAY PIC 9(8) VALUE 20261224.
01 PARTS REDEFINES TODAY.
   05 YY PIC 9(4).
   05 MM PIC 99.
   05 DD PIC 99.
PROCEDURE DIVISION.
    DISPLAY DAY-NAME(3) " " DAY-NAME(7).
    ADD 1 TO DD.
    DISPLAY DD "." MM "." YY " " TODAY.
```
```text
WED SUN
25.12.2026 20261225
```

- It comes after the item it redefines and must not be longer. A sign has a place of its own here: `PIC S99` is 3 wide.
- The new view gets no VALUE of its own.
- Numbers seen like this are slower. A text redefined costs nothing.
- `?REDEFINES ERROR`: no such item, too long, more than 254 characters, or a REDEFINES inside what is redefined.

### A piece of a text

`NAME(start:length)`, or `NAME(start:)` for the rest. It can be read and changed.

```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WHO PIC X(12) VALUE "ADA LOVELACE".
01 T   PIC X(4) OCCURS 2 VALUE "ABCD".
PROCEDURE DIVISION.
    DISPLAY WHO(5:4) "/" WHO(5:) "/" T(2)(1:2).
    MOVE "X" TO WHO(1:1).
    DISPLAY WHO.
```
```text
LOVE/LOVELACE/AB
XDA LOVELACE
```

Start and length may be formulas. Only for texts, not for numbers and groups (give those another view with REDEFINES). A piece that is not inside the text is a `?SUBSCRIPT ERROR`.

## Moving and working out

### MOVE

```
MOVE value TO name name ...
```

| From | To a number | To a text |
| --- | --- | --- |
| a number | the decimals and the digits in front that have no place are cut | its digits, from the left: 7 becomes `7` and spaces |
| a text | read as a number: a sign, digits, a point, up to the first other character | from the left, filled with spaces, or cut |
| `ZERO` | 0 | `0` |
| `SPACES` | 0 | spaces |

```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 999.
01 M PIC 99V9.
01 T PIC X(6).
PROCEDURE DIVISION.
    MOVE 12.75 TO N M.
    DISPLAY N " " M.
    MOVE "42 APPLES" TO N T.
    DISPLAY N "/" T "/".
    MOVE -5.5 TO T.
    DISPLAY T "/".
    MOVE 1234 TO N.
    DISPLAY N.
```
```text
012 127
042/42 APP/
-5.5  /
234
```

### ADD

```
ADD value value ... TO name name ...
ADD value value ... GIVING name name ...
ADD value TO value GIVING name ...
```

With `TO` alone the sum is added to each name. With `GIVING` the sum goes into the names after it, and nothing else changes.

```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 A PIC 99 VALUE 10.
01 B PIC 99 VALUE 20.
01 C PIC 99.
PROCEDURE DIVISION.
    ADD 1 2 TO A B.
    DISPLAY A " " B.
    ADD A B GIVING C.
    DISPLAY C.
    ADD 5 TO A GIVING C.
    DISPLAY C " " A.
```
```text
13 23
36
18 13
```

### SUBTRACT

```
SUBTRACT value value ... FROM name name ...
SUBTRACT value value ... FROM value GIVING name name ...
```

### MULTIPLY

```
MULTIPLY value BY name name ...
MULTIPLY value BY value GIVING name name ...
```

Without `GIVING` the answer goes into the **second** one: `MULTIPLY 2 BY A` doubles A.

### DIVIDE

```
DIVIDE value INTO name name ...
DIVIDE value INTO value GIVING name ... REMAINDER name
DIVIDE value BY value GIVING name ... REMAINDER name
```

`BY` needs `GIVING`. `REMAINDER`, what is left over, may be left out.

```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 A PIC 99 VALUE 50.
01 B PIC 99 VALUE 8.
01 Q PIC 99.
01 R PIC 99.
PROCEDURE DIVISION.
    SUBTRACT 1 FROM A.
    MULTIPLY 2 BY B.
    DISPLAY A " " B.
    DIVIDE A BY B GIVING Q REMAINDER R.
    DISPLAY Q " " R.
    DIVIDE 7 INTO A.
    DISPLAY A.
```
```text
49 16
03 01
07
```

### COMPUTE

```
COMPUTE name name ... = formula
```

| Sign | Meaning |
| --- | --- |
| `**` | power |
| `*` `/` | times, divided by |
| `+` `-` | plus, minus; with spaces around the minus |

Brackets go first, then `**`, then `*` and `/`, then `+` and `-`. `EQUAL` may stand for `=`.

```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WIDE  PIC 99 VALUE 7.
01 HIGH  PIC 99 VALUE 5.
01 AREA  PIC 9(4).
01 P     PIC -ZZ9.99.
PROCEDURE DIVISION.
    COMPUTE AREA = (WIDE + 3) * HIGH.
    DISPLAY AREA.
    COMPUTE AREA = 2 ** 10.
    DISPLAY AREA.
    COMPUTE P = HIGH - WIDE / 4.
    DISPLAY P.
```
```text
0050
1024
   3.25
```

- A power is a whole number: `4 ** 0.5` is worked out as `4 ** 0`. Below 0 the answer is 0.
- A minus in front of a number goes before `**`: `-2 ** 2` is 4.
- `2 ** 3 ** 2` is 2 to the power of 9.

### How numbers behave

- Decimals are exact, not rounded as in BASIC: 0.1 is 0.1.
- A division has 4 decimals, 6 when it takes more than 9 digits. A multiplication keeps at most 6 with numbers of up to 9 digits.
- **What does not fit is cut**, at both ends and without a word. Make items big enough; there is no `ON SIZE ERROR`.
- **`ROUNDED` is accepted but does nothing**: the answer is cut. To round to cents, add half a cent: `COMPUTE PRICE = X * 1.2 + 0.005`.
- A result of more than 36 digits is `?NUMBER TOO BIG`. A multiplication counts the digits of both numbers together.
- Dividing by 0 stops the program: `?DIVIDE BY ZERO`.

```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 A PIC 999V99.
01 BIG PIC 9(30).
PROCEDURE DIVISION.
    COMPUTE A ROUNDED = 2 / 3.
    DISPLAY A.
    COMPUTE A = 2 / 3 + 0.005.
    DISPLAY A.
    COMPUTE BIG = 2 ** 90.
    DISPLAY BIG.
```
```text
00066
00067
001237940039285380274899124224
```

## Deciding

### IF

```
IF condition
    statements
ELSE
    statements
END-IF
```

`THEN` may stand after the condition. `ELSE` may be left out.

```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 AGE PIC 99.
PROCEDURE DIVISION.
MAIN.
    MOVE 9 TO AGE.   PERFORM SAY-IT.
    MOVE 15 TO AGE.  PERFORM SAY-IT.
    MOVE 40 TO AGE.  PERFORM SAY-IT.
    STOP RUN.
SAY-IT.
    IF AGE < 13
        DISPLAY "A KID"
    ELSE
        IF AGE < 20
            DISPLAY "A TEENAGER"
        ELSE
            DISPLAY "A GROWN-UP"
        END-IF
    END-IF.
```
```text
A KID
A TEENAGER
A GROWN-UP
```

**A period ends every IF that is still open.** So no periods between `IF` and `END-IF`; and `IF A = 1 DISPLAY "ONE".` needs no `END-IF`.

### Conditions

| Sign | Words |
| --- | --- |
| `=` | `IS EQUAL TO`, `EQUALS` |
| `<` | `IS LESS THAN` |
| `>` | `IS GREATER THAN` |
| `<=` | `IS LESS THAN OR EQUAL TO` |
| `>=` | `IS GREATER THAN OR EQUAL TO` |
| `NOT =` | `IS NOT EQUAL TO`; `NOT` goes before the others too |
| | `IS POSITIVE`, `IS NEGATIVE`, `IS ZERO` (numbers only) |

`IS`, `THAN` and `TO` may be left out. Join conditions with `NOT`, `AND`, `OR`; they are done in this order.

```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 A    PIC 99 VALUE 5.
01 NAME PIC X(10) VALUE "ALICE".
PROCEDURE DIVISION.
    IF A > 1 AND A < 10 DISPLAY "IN BETWEEN".
    IF A IS NOT EQUAL TO 6 DISPLAY "NOT SIX".
    IF NOT A = 6 OR A IS ZERO DISPLAY "NOR NOW".
    IF A + 1 = 2 * 3 DISPLAY "SUMS TOO".
    IF NAME = "ALICE" DISPLAY "HI ALICE".
    IF NAME NOT = SPACES DISPLAY "HAS A NAME".
    IF NAME < "BOB" DISPLAY "BEFORE BOB".
```
```text
IN BETWEEN
NOT SIX
NOR NOW
SUMS TOO
HI ALICE
HAS A NAME
BEFORE BOB
```

- Texts of different lengths are compared as if the shorter had spaces after it.
- What stands first says how to compare. A number first: both as numbers. A text first: both as texts, a number as DISPLAY shows it.
- A number first cannot be compared with a text in quotes: `IF A = "5"` is a `?SYNTAX ERROR`. Write `IF A = 5`.
- **Brackets are for sums only**: `IF (A = 1) AND (B = 2)` is a `?SYNTAX ERROR`. Write it without them.
- Each comparison is written out in full: `IF A = 1 OR A = 2`, not `IF A = 1 OR 2`.
- There is no `<>`; write `NOT =`.

## Repeating and jumping

### Paragraphs and sections

A name and a period begin a paragraph. It goes on to the next one. `NAME SECTION.` is accepted and is the same as a paragraph: `PERFORM` of a section does **not** run the paragraphs that follow in it. Use `THRU` for that.

Without a `STOP RUN` the program runs on from one paragraph into the next. So put `STOP RUN` at the end of the main one.

### PERFORM

Runs a paragraph and comes back, or repeats the statements up to `END-PERFORM`.

| Form | Runs it |
| --- | --- |
| `PERFORM P` | once |
| `PERFORM P THRU Q` (or `THROUGH`) | the paragraphs P to Q |
| `PERFORM P 3 TIMES` | 3 times; a number or an item |
| `PERFORM P UNTIL condition` | until it is true. It is asked first, so perhaps never |
| `PERFORM P VARYING I FROM 1 BY 1 UNTIL I > 10` | with I counting |

Leave out the paragraph's name, and it is for the statements after it:

```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 99.
01 N PIC 999 VALUE 3.
PROCEDURE DIVISION.
MAIN.
    PERFORM SAY-HI 2 TIMES.
    PERFORM ONE THRU TWO.
    PERFORM VARYING I FROM 10 BY -3 UNTIL I < 2
        DISPLAY I " " WITH NO ADVANCING
    END-PERFORM.
    DISPLAY " ".
    PERFORM UNTIL N > 100
        MULTIPLY 2 BY N
    END-PERFORM.
    DISPLAY N.
    STOP RUN.
SAY-HI.
    DISPLAY "HI!".
ONE.
    DISPLAY "ONE".
TWO.
    DISPLAY "TWO".
```
```text
HI!
HI!
ONE
TWO
10 07 04 
192
```

- The counter must be able to pass the end: a `PIC 9` never gets above 9, so `UNTIL I > 9` never stops. To count down past 0 it needs an `S`.
- `BY` is always written. The step may have decimals or be negative.
- No period inside, before `END-PERFORM`.
- PERFORMs can be inside each other 9 deep (`?TOO DEEP`). A paragraph that performs itself soon gets there, and so does one that is left with `GO TO` again and again.

### GO TO

Goes on at a paragraph. `TO` may be left out.

With `DEPENDING ON`, at the first, second, third ... of several. When there is no such one, the next statement follows.

```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9 VALUE 0.
PROCEDURE DIVISION.
AGAIN.
    ADD 1 TO N.
    GO TO RED, GREEN DEPENDING ON N.
    DISPLAY "NO COLOUR " N.
    STOP RUN.
RED.
    DISPLAY "RED".
    GO TO AGAIN.
GREEN.
    DISPLAY "GREEN".
    GO TO AGAIN.
```
```text
RED
GREEN
NO COLOUR 3
```

### STOP RUN

Ends the program, from anywhere. Files are closed. After the last line the program ends too.

### EXIT

`EXIT.` does nothing: it fills an empty paragraph at the end of a `PERFORM ... THRU`. `EXIT PROGRAM.` ends the program.

### CONTINUE

Does nothing, where a statement is needed: `IF A = 1 CONTINUE ELSE DISPLAY "NOT 1" END-IF`.

## Printing and asking

### DISPLAY

```
DISPLAY value value ...
DISPLAY value value ... WITH NO ADVANCING
```

Writes the values side by side, without spaces between, and begins a new line; with `NO ADVANCING` it stays on the line. An item is shown as its [picture](#picture) says, a number in the program without zeros in front. `SPACE` is one space, `ZERO` one zero. `UPON CONSOLE` is accepted.

```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 999 VALUE 7.
PROCEDURE DIVISION.
    DISPLAY "N IS " N SPACE 007.
    DISPLAY "SAME " WITH NO ADVANCING.
    DISPLAY "LINE".
```
```text
N IS 007 7
SAME LINE
```

An empty line is `DISPLAY " ".` To write at a place of your own choice: [AT](#at-and-with).

### ACCEPT

```
ACCEPT name
ACCEPT name FROM TIME
```

Waits for a line from the keyboard, up to 80 characters. It shows no question, so DISPLAY one first. A number is read as [MOVE](#move) does it: what is not a number is 0.

<!-- keys: ADA | 36 -->
```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 NAME PIC X(10).
01 AGE  PIC 99.
PROCEDURE DIVISION.
    DISPLAY "YOUR NAME? " WITH NO ADVANCING.
    ACCEPT NAME.
    DISPLAY "YOUR AGE? " WITH NO ADVANCING.
    ACCEPT AGE.
    ADD 1 TO AGE.
    DISPLAY NAME "NEXT YEAR: " AGE.
```
```text
YOUR NAME? ADA
YOUR AGE? 36
ADA       NEXT YEAR: 37
```

`FROM TIME` gives the clock as HHMMSS00, for a `PIC 9(8)`. `CALL "CLOCK"` sets it. There is no `FROM DATE`: a C64 does not know it.

```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 T PIC 9(8).
01 PARTS REDEFINES T.
   05 HH PIC 99.
   05 MM PIC 99.
PROCEDURE DIVISION.
    CALL "CLOCK" USING 12 30 0.
    ACCEPT T FROM TIME.
    DISPLAY HH ":" MM.
```
```text
12:30
```

## Forms

### AT and WITH

`AT` puts a text or a field anywhere on the screen. Line 1 is the top line, column 1 the left edge (`CALL "LOCATE"` counts from 0).

```
DISPLAY value ... AT LINE n COL m WITH ...
ACCEPT name       AT LINE n COL m WITH ...
```

`COLUMN` is the same as `COL`. `AT 1215` is line 12, column 15. With only one of the two, the other is where the cursor is. After a `DISPLAY ... AT` no new line begins.

```cobol
PROCEDURE DIVISION.
    DISPLAY "SCORE:" AT LINE 5 COL 3.
    DISPLAY "GAME OVER" AT 1215 WITH REVERSE-VIDEO.
    CALL "LOCATE" USING 20 0.
    DISPLAY "DONE".
```

`ACCEPT ... AT` shows the item as a field in reverse, as wide as the item, with what it holds now. You type in it:

| Key | Does |
| --- | --- |
| a character | the first one clears the field; for a number only digits, `+`, `-`, `.`, `,`, `/` and space |
| CRSR left, right | moves in the field, to change a part of it |
| DEL, INST | takes a character out, makes room for one |
| HOME, CLR | to the start; clears the field |
| RETURN, CRSR up, down | done |

After the place, or without one, with or without the word `WITH`:

| Word | Does |
| --- | --- |
| `REVERSE-VIDEO`, `HIGHLIGHT` | reverse letters, both the same |
| `FOREGROUND-COLOR 2` | the colour, [0 to 15](#the-screen) |
| `BLANK SCREEN` | clears the screen first |
| `BELL` | a beep |
| `AUTO` | the field is done when it is full: for one key, with a `PIC X` |
| `SECURE` | shows `*` for what is typed |

<!-- keys: !KATE{13}Y -->
```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 NAME PIC X(8).
01 YN   PIC X.
PROCEDURE DIVISION.
    DISPLAY "NAME:" AT LINE 3 COL 2 WITH BLANK SCREEN.
    ACCEPT NAME AT LINE 3 COL 8.
    DISPLAY "SURE (Y/N)?" AT LINE 5 COL 2.
    ACCEPT YN AT LINE 5 COL 14 WITH AUTO.
    CALL "LOCATE" USING 20 0.
    DISPLAY " ".
    DISPLAY NAME YN.
```
```text
...
KATE    Y
```

### SCREEN SECTION

A whole form, described once, after `WORKING-STORAGE`:

<!-- keys: !EVA{13}7{13} -->
```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 NAME PIC X(6) VALUE "ADA".
01 AGE  PIC 99   VALUE 36.
SCREEN SECTION.
01 CARD BLANK SCREEN.
   05 LINE 3 COL 2 VALUE "NAME:".
   05 COL 10 USING NAME REVERSE-VIDEO.
   05 LINE 4 COL 2 VALUE "AGE:".
   05 COL 10 USING AGE.
PROCEDURE DIVISION.
    DISPLAY CARD.
    ACCEPT CARD.
    CALL "LOCATE" USING 20 0.
    DISPLAY " ".
    DISPLAY NAME AGE.
```
```text
...
EVA   07
```

- `01 name` starts a form; each entry below it (any level, with a name or without) is a text or a field.
- `VALUE "text"` and `FROM name` are only shown, `TO name` is only filled in, `USING name` is both.
- Without `LINE` an entry stays on the line of the one before. Without `COL` it comes right after it.
- The words of the table above (`REVERSE-VIDEO`, `BELL`, ...) work here too. A `PIC` is read but not used: a field is as wide as its item.
- `DISPLAY form` shows everything. `ACCEPT form` goes through the fields: RETURN or CRSR down to the next, CRSR up to the one before, RETURN on the last one ends it. DISPLAY it first: `ACCEPT` shows only the fields.
- A form is used alone: nothing else in the same `DISPLAY` or `ACCEPT`.

## Files of lines

A file is text on the disk, a record on each line. Other programs and text editors can read it.

```cobol
ENVIRONMENT DIVISION.
INPUT-OUTPUT SECTION.
FILE-CONTROL.
    SELECT SCORES ASSIGN TO "HISCORE".
DATA DIVISION.
FILE SECTION.
FD SCORES.
01 SCORE-REC.
   05 POINTS PIC 9(5).
   05 PLAYER PIC X(10).
WORKING-STORAGE SECTION.
01 DONE PIC 9 VALUE 0.
PROCEDURE DIVISION.
    OPEN OUTPUT SCORES.
    MOVE 150 TO POINTS.
    MOVE "ADA" TO PLAYER.
    WRITE SCORE-REC.
    WRITE SCORE-REC FROM "00099BOB".
    CLOSE SCORES.
    OPEN INPUT SCORES.
    PERFORM UNTIL DONE = 1
        READ SCORES
            AT END MOVE 1 TO DONE
            NOT AT END DISPLAY PLAYER POINTS
        END-READ
    END-PERFORM.
    CLOSE SCORES.
```
```text
ADA       00150
BOB       00099
```

### SELECT

```
SELECT file ASSIGN TO "NAME" FILE STATUS IS item.
```

In the `ENVIRONMENT DIVISION`. `file` is the name in your program, `"NAME"` the one on the disk, at most 16 characters. Without one in quotes, the program's own name is used; the name cannot come from an item. Up to 5 files. `ORGANIZATION IS LINE SEQUENTIAL` may be written. A name that ends in `.DBF` makes it a [dBase file](#dbase-files), `ORGANIZATION IS RELATIVE` a [relative file](#relative-files).

### FD

```
FD file.
01 record.
   05 ...
```

In the `FILE SECTION`: the record's items, side by side in the line, each as wide as its picture. A number with an `S` takes one place more, for the sign. A `V` is not written; `PIC 999V99` is five digits. Clauses such as `LABEL RECORDS ARE STANDARD` are passed over. One `01` for each FD: a second one is taken as more of the same record.

**Keep a line to 80 characters.** A READ gives only the first 80.

### OPEN

| Statement | What |
| --- | --- |
| `OPEN INPUT file` | to read |
| `OPEN OUTPUT file` | to write a new one; an old one of that name is replaced |
| `OPEN EXTEND file` | to write on at its end; when there is none, a new one |
| `OPEN I-O file` | to read and change: [relative files](#relative-files) only |

Several at once: `OPEN INPUT A B OUTPUT C`. Nothing stops when it goes wrong: look at the [FILE STATUS](#file-status). A file that is not there is at its end at once.

### WRITE

`WRITE record` writes a line from the record's items. `WRITE record FROM value` writes that text or number instead. Mind: **the record** is written, **the file** is read.

### READ

```
READ file INTO name
    AT END statements
    NOT AT END statements
END-READ
```

Puts the next line into the record's items. All after the file's name may be left out. With `INTO` the whole line goes into that item too. `AT END` is done when there is no more line, `NOT AT END` when there was one. `NEXT` and `RECORD` may stand after the file.

Without `AT END`, nothing tells you: the items keep what they had.

### CLOSE

`CLOSE file file ...`. A file you write is only complete after it. The end of the program closes them too.

### FILE STATUS

An item of yours, `PIC XX`, that tells after each statement how it went:

| Status | Means |
| --- | --- |
| `00` | all right |
| `10` | the end: no more records |
| `22` | WRITE: there is such a record already |
| `23` | no such record |
| `35` | OPEN: no such file |
| `30` | anything else; `CALL "DOSERR"` tells what |

```cobol
ENVIRONMENT DIVISION.
    SELECT F ASSIGN TO "NOTHERE" FILE STATUS IS ST.
DATA DIVISION.
FILE SECTION.
FD F.
01 R PIC X(20).
WORKING-STORAGE SECTION.
01 ST  PIC XX.
01 MSG PIC X(25).
PROCEDURE DIVISION.
    OPEN INPUT F.
    CALL "DOSERR" USING MSG.
    DISPLAY ST " " MSG.
```
```text
35 62,FILE NOT FOUND,00,00
```

For a [dBase file](#dbase-files), `OPEN` does not set it: ask `CALL "DOSERR"`.

## Relative files

A box of numbered cards: any record is found at once by its number, and changed without touching the others.

```
SELECT file ASSIGN TO "NAME"
    ORGANIZATION IS RELATIVE
    ACCESS MODE IS DYNAMIC
    RELATIVE KEY IS item
    FILE STATUS IS item.
```

- `RELATIVE KEY` is an item of yours in `WORKING-STORAGE`, a number: which record.
- `ACCESS MODE IS`: `SEQUENTIAL` one after the other (also when it is left out), `RANDOM` by number, `DYNAMIC` both.
- `OPEN OUTPUT` makes a new, empty file, `OPEN I-O` opens one to read and change, `OPEN INPUT` only to read. No `EXTEND`.
- A record has at most 254 characters (`?RECORD TOO LONG`), and always the same length for a file.

```cobol
ENVIRONMENT DIVISION.
    SELECT STOCK ASSIGN TO "STOCK.REL"
        ORGANIZATION IS RELATIVE
        ACCESS MODE IS DYNAMIC
        RELATIVE KEY IS NR
        FILE STATUS IS ST.
DATA DIVISION.
FILE SECTION.
FD STOCK.
01 CARD.
   05 NAME   PIC X(8).
   05 PIECES PIC 999.
WORKING-STORAGE SECTION.
01 NR   PIC 9(4).
01 ST   PIC XX.
01 DONE PIC 9 VALUE 0.
PROCEDURE DIVISION.
MAIN.
    OPEN OUTPUT STOCK.
    MOVE 7 TO NR.
    WRITE CARD FROM "BOLT    120".
    MOVE 3 TO NR.
    WRITE CARD FROM "NUT     099".
    WRITE CARD INVALID KEY DISPLAY "3 IS TAKEN " ST END-WRITE.
    CLOSE STOCK.
    OPEN I-O STOCK.
    MOVE 7 TO NR.
    READ STOCK INVALID KEY DISPLAY "NO CARD" END-READ.
    SUBTRACT 20 FROM PIECES.
    REWRITE CARD.
    MOVE 5 TO NR.
    READ STOCK INVALID KEY DISPLAY "NO CARD " NR END-READ.
    MOVE 1 TO NR.
    START STOCK KEY IS >= NR.
    PERFORM UNTIL DONE = 1
        READ STOCK NEXT
            AT END MOVE 1 TO DONE
            NOT AT END DISPLAY NR " " NAME PIECES
        END-READ
    END-PERFORM.
    CLOSE STOCK.
```
```text
3 IS TAKEN 22
NO CARD 0005
0003 NUT     099
0007 BOLT    100
```

Each of the statements below may have `INVALID KEY statements`, `NOT INVALID KEY statements` and its own end word: `END-READ`, `END-WRITE`, `END-REWRITE`, `END-DELETE`, `END-START`. The word `KEY` may be left out.

### READ by number

`READ file` takes the record with the number in the RELATIVE KEY. `READ file NEXT` (or any READ with SEQUENTIAL access) takes the next one that is there, passes over empty ones and puts its number into the key; at the end comes `AT END`. `INTO` works as for lines.

### WRITE by number

`WRITE record` puts in a new one. If that number is taken, `INVALID KEY`, status 22. With SEQUENTIAL access the records get the numbers 1, 2, 3, ...

### REWRITE

`REWRITE record`, or `REWRITE record FROM value`, changes one that is there; else `INVALID KEY`, status 23. The file must be open `I-O`. With SEQUENTIAL access: the one read last.

### DELETE

`DELETE file`, or `DELETE file RECORD`, takes one out. As REWRITE, else status 23.

### START

`START file KEY IS >= item` says where `READ NEXT` goes on; also with `=` and `>`. Without `KEY` it is `=`. Status 23 when there is none.

## dBase files

A file whose name ends in `.DBF` is a dBase III table, which spreadsheets on a PC can open. Nothing else in the program changes.

```cobol
ENVIRONMENT DIVISION.
    SELECT PEOPLE ASSIGN TO "PEOPLE.DBF".
DATA DIVISION.
FILE SECTION.
FD PEOPLE.
01 PERSON.
   05 NAME PIC X(10).
   05 BORN PIC 9(4).
PROCEDURE DIVISION.
    OPEN OUTPUT PEOPLE.
    MOVE "ADA" TO NAME.
    MOVE 1815 TO BORN.
    WRITE PERSON.
    CLOSE PEOPLE.
    OPEN INPUT PEOPLE.
    READ PEOPLE AT END DISPLAY "EMPTY" END-READ.
    DISPLAY NAME BORN.
    CLOSE PEOPLE.
```
```text
ADA       1815
```

- Each item of the record is a field: `PIC X` a text field, `PIC 9` a number field with its decimals. `FILLER` is none. The field's name is the item's, its first 10 characters, with `_` for `-`.
- READ fills each item from the field of the same name, or, when there is none, from the field in the same place. Records marked as deleted are passed over.
- `OPEN INPUT`, `OUTPUT` and `EXTEND`; `I-O` is a `?SYNTAX ERROR`.
- CLOSE writes the file, with a helper file (`DBFTMP0` to `DBFTMP4`) until then. So there must be room for it twice on the disk, and a program that stops before CLOSE loses it.
- Small letters of the PC become shifted letters, and back.
- A record has at most 255 characters. Only the first 16 fields are read.
- `?DBF ERROR`: not a dBase III file, a record too long, or a file that cannot be opened.

## CALL: the C64's own things

```
CALL "NAME" USING value value ...
```

The name is always in quotes. Where a table below shows a small letter, the answer goes into that item of yours. The values are whole numbers; the word `USING` may be left out.

### The screen

Columns X are 0 to 39, rows Y 0 to 24. Colours are 0 to 15: 0 black, 1 white, 2 red, 3 cyan, 4 purple, 5 green, 6 blue, 7 yellow, 8 orange, 9 brown, 10 light red, 11 dark grey, 12 grey, 13 light green, 14 light blue, 15 light grey.

| Call | Does |
| --- | --- |
| `CALL "CLS"` | clears the screen |
| `CALL "COLOR" USING B S` | the border's and the screen's colour |
| `CALL "INK" USING C` | the colour of what is displayed next |
| `CALL "LOCATE" USING ROW COL` | the next DISPLAY goes there |
| `CALL "REVERS" USING 1` | reverse letters to the end of the line; 0: normal |
| `CALL "PLOT" USING X Y CH C` | the character with screen code CH, in colour C. 81 is a ball, 160 a block, 42 a star, 32 a space |
| `CALL "TEXT" USING X Y T C` | a text there, in colour C: much faster than DISPLAY, and the cursor stays. It ends at the edge |
| `CALL "SCREEN" USING X Y a` | the screen code that is there |
| `CALL "SCOLOR" USING X Y a` | its colour |
| `CALL "POS" USING a`, `CALL "ROW" USING a` | the cursor's column, row |
| `CALL "BORDER" USING a`, `CALL "PAPER" USING a` | the border's, the screen's colour |

Mind the order: `LOCATE` takes the row first, the others the column.

```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 A PIC 999.
01 B PIC 999.
PROCEDURE DIVISION.
    CALL "COLOR" USING 2 6.
    CALL "PLOT" USING 3 2 81 7.
    CALL "TEXT" USING 0 12 "HI" 1.
    CALL "SCREEN" USING 3 2 A.
    CALL "SCREEN" USING 1 12 B.
    DISPLAY A " " B.
    CALL "BORDER" USING A.
    CALL "PAPER" USING B.
    DISPLAY A " " B.
```
```text
081 009
002 006
```

### Sound

| Call | Does |
| --- | --- |
| `CALL "SOUND" USING HZ T` | a note of HZ for T sixtieths of a second; the program waits |
| `CALL "VOICE" USING N` | the voice, 1 to 3, for what follows |
| `CALL "WAVE" USING W` | its sound: 16 soft, 32 buzzy, 64 square, 128 noise |
| `CALL "VOLUME" USING V` | 0 to 15 |

```cobol
PROCEDURE DIVISION.
    CALL "WAVE" USING 32.
    CALL "SOUND" USING 262 20.
    CALL "SOUND" USING 330 20.
    CALL "SOUND" USING 392 40.
```

C is 262, D 294, E 330, F 349, G 392, A 440, B 494; twice as much is an octave higher.

### Keys, time, chance

| Call | Does |
| --- | --- |
| `CALL "KEY" USING a` | the key pressed (its PETSCII code), 0 if none |
| `CALL "GETKEY" USING a` | waits for a key |
| `CALL "JOY" USING N a` | the joystick in port N: 1 up, 2 down, 4 left, 8 right, 16 fire, added together |
| `CALL "WAIT" USING T` | waits T sixtieths of a second |
| `CALL "TIMER" USING a` | the time since RUN, in sixtieths of a second; take it twice and subtract |
| `CALL "CLOCK" USING H M S` | sets the clock that [ACCEPT FROM TIME](#accept) reads |
| `CALL "RANDOM" USING N a` | a random whole number from 1 to N, at most 32767; of 0 it is 0 |

<!-- keys: !A -->
```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 K PIC 999.
01 D PIC 9.
PROCEDURE DIVISION.
    CALL "GETKEY" USING K.
    DISPLAY "KEY " K.
    CALL "RANDOM" USING 6 D.
    IF D >= 1 AND D <= 6 DISPLAY "A DIE".
```
```text
KEY 065
A DIE
```

### Memory

| Call | Does |
| --- | --- |
| `CALL "PEEK" USING ADDR a` | a byte of memory |
| `CALL "POKE" USING ADDR V` | writes one |
| `CALL "SYS" USING ADDR A X Y` | runs machine code with these registers, 0 for those left out. Items given there then hold what the registers held. BASIC's ROM is switched out |
| `CALL "FRE" USING a` | the bytes still free while the program runs |

```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 V PIC 999.
PROCEDURE DIVISION.
    CALL "POKE" USING 53248 77.
    CALL "PEEK" USING 53248 V.
    DISPLAY V.
```
```text
077
```

### The disk

| Call | Does |
| --- | --- |
| `CALL "DOS" USING "S0:NAME"` | a command to the drive, at most 23 characters. `S0:NAME` deletes a file, `R0:NEW=OLD` gives it a new name |
| `CALL "DOSERR" USING a` | the drive's answer to the last OPEN, CLOSE or DOS. A number item: 0 all right, 62 no such file, 255 no drive. A text item: the whole line |
| `CALL "STATUS" USING a` | after a READ of a file of lines: 64 when that was the last line |

## Error messages

The program stops with the message and the line: `?SYNTAX ERROR IN 70`.

| Message | Means |
| --- | --- |
| SYNTAX | a mistake in a statement: a word missing, a period missing or too much, a [reserved word](#reserved-words) as a name, a statement COBOL does not have |
| UNDEFINED NAME | `?UNDEFINED TOTL`, without a line. A name that is neither an item nor a paragraph: mostly a typing mistake, or a word of bigger COBOLs, as in `?UNDEFINED EVALUATE` |
| REDEFINED | the same name twice |
| FILE NOT FOUND | the file of a [COPY](#copy) is not on the disk |
| COPY IN A COPY | a copied file has a [COPY](#copy) itself |
| NO PROCEDURE DIVISION | that line is missing |
| STRING | a text without its second quote on the same line |
| OCCURS SIZE | `OCCURS` with 0 or more than 255 |
| PICTURE | a PIC it does not know, or longer than 255 |
| 2 DIMENSIONS | `OCCURS` inside `OCCURS` |
| REDEFINES | see [REDEFINES](#redefines) |
| SUBSCRIPT | a number in brackets that is outside the table or the text |
| DIVIDE BY ZERO | |
| NUMBER TOO BIG | more than 36 digits; a number of more than 9 where a small one is needed, as in `TIMES` or `CALL` |
| UNKNOWN CALL | `CALL` with a name it does not know |
| FILE NOT OPEN | not opened, closed already, or opened for something else: a READ after `OPEN OUTPUT` |
| RECORD TOO LONG | a relative file's record of more than 254 characters |
| DBF | see [dBase files](#dbase-files) |
| TOO DEEP | more than 9 PERFORMs inside each other |
| TOO COMPLEX | a formula with too many brackets |
| TABLE FULL | too many names, items, paragraphs or files: see [Limits](#limits) |
| OUT OF MEMORY | the program or its data is too big |
| BREAK | you pressed RUN/STOP |

```cobol
PROCEDURE DIVISION.
    DISPLAY "SO FAR SO GOOD".
    MOVE 1 2.
```
```text
SO FAR SO GOOD

?SYNTAX ERROR IN 30
```

## Reserved words

These cannot be names of yours. Some of them do nothing here, but are kept all the same.

- **Statements**: `ACCEPT ADD CALL CLOSE COMPUTE CONTINUE DELETE DISPLAY DIVIDE ELSE EXIT GO IF MOVE MULTIPLY OPEN PERFORM READ REWRITE START STOP SUBTRACT WRITE`
- **Ends**: `END END-DELETE END-IF END-PERFORM END-READ END-REWRITE END-START END-WRITE`
- **In statements**: `ADVANCING AND AT BY CONSOLE DEPENDING EQUAL EQUALS FROM GIVING GREATER INTO IS LESS NEGATIVE NO NOT ON OR POSITIVE PROGRAM REMAINDER ROUNDED RUN THAN THEN THROUGH THRU TIME TIMES TO UNTIL UPON USING VARYING WITH`
- **Values**: `SPACE SPACES ZERO ZEROES ZEROS`
- **Divisions and data**: `DATA DIVISION ENVIRONMENT FD FILLER ID IDENTIFICATION OCCURS PIC PICTURE PROCEDURE PROGRAM-ID REDEFINES SECTION SELECT VALUE VALUES WORKING-STORAGE`
- **Files**: `DYNAMIC EXTEND I-O INDEXED INPUT INVALID KEY NEXT OUTPUT RANDOM RECORD RELATIVE STATUS`
- **Forms**: `AUTO BELL BLANK COL COLUMN FOREGROUND-COLOR HIGHLIGHT LINE REVERSE-VIDEO SCREEN SECURE`

An item with such a name gives no error where it is declared, but a `?SYNTAX ERROR` where it is used.

## Limits

| | |
| --- | --- |
| a line | 80 characters |
| a name | 30 characters |
| a text in quotes | 80 characters |
| a text item, a group as text | 255 characters |
| digits in a number | 36 |
| elements of a table | 255 |
| items, groups and fillers counted | 80 |
| groups inside each other | 8 |
| paragraphs | 64 |
| all names together | 849 characters, and one more for each name |
| files | 5 |
| PERFORMs inside each other | 9 |
| a line of a file | 80 characters to read |
| a relative record, a dBase record | 254, 255 characters |

**Memory.** COBOL says at the start how much is free. The program's text, its translation and its data share this room while it runs.

| | C64 | C64 with REU and xdos64 | C128 |
| --- | --- | --- | --- |
| free | about 14,200 bytes | 14,200 | 8,900 |
| the text may be | about 12,100 | 12,100 | 8,900 |
| room while it runs | what the text leaves | about 13,900 | 8,900 |

With an REU and on the C128, the text waits elsewhere while the program runs, so its data gets the whole room. A longer program: in parts, with [COPY](#copy).

## The C64 and the C128

COBOL128 runs in C128 mode, in 40 or 80 columns. The language is the same, and so are the files; the same program runs on both. It has less room for the text, but all of it is free again for the data while the program runs. On 80 columns, X in the calls goes up to 79 and `COL` to 80.

## What standard COBOL has more

Not here:

- **Statements**: `EVALUATE`, `INITIALIZE`, `SET`, `SEARCH`, `SORT`, `STRING`, `UNSTRING`, `INSPECT`, `NEXT SENTENCE`, `EXIT PARAGRAPH`, `EXIT PERFORM`, `ALTER`, `MOVE CORRESPONDING`, `END PROGRAM`
- **In statements**: `ON SIZE ERROR`, real rounding with `ROUNDED`, `WITH TEST AFTER`, `VARYING ... AFTER`, `WRITE ... ADVANCING`, `END-COMPUTE`, `END-ADD` and the like, `ACCEPT ... FROM DATE`
- **Data**: condition names (88), `USAGE`, `COMP`, `SIGN`, `JUSTIFIED`, `INDEXED BY`, tables of two dimensions, `VALUE ALL`, `HIGH-VALUES`, `LOW-VALUES`, names with `OF`, `LINKAGE SECTION`, `COPY ... REPLACING`; commas and money signs in pictures
- **Files**: `ORGANIZATION IS INDEXED`, two records for one file, `USE`, file names from an item
- **Programs**: `CALL` of other COBOL programs, paragraphs that perform themselves, intrinsic functions (`FUNCTION ...`)
- **Forms**: `LINE PLUS`, `BACKGROUND-COLOR`, `UNDERLINE`, `BLINK`, `REQUIRED`, `CRT STATUS`

The [table in LANGUAGES.md](../LANGUAGES.md) compares it with the standards and with older COBOLs for the C64.
