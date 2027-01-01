# RUN64 SNOBOL: reference manual

Everything run64's SNOBOL understands, each thing with a short example. Version 0.02. The [short manual](../../../languages/snobol/manual.md) is also on the disk; how it works inside is in [SNOBOL.md](../SNOBOL.md).

SNOBOL (Bell Labs, 1962; this is a part of its last form, SNOBOL4) is a language for text. You describe what a piece of text looks like, a **pattern**, and SNOBOL finds it, takes it apart or replaces it. Patterns are values like numbers: you keep them in variables and build larger ones from them.

**Contents**

- [First steps](#first-steps)
- [How a program is written](#how-a-program-is-written): [lines](#lines), [the statement](#the-statement), [succeeding and failing](#succeeding-and-failing), [going on elsewhere](#going-on-elsewhere)
- [Values](#values): [texts and numbers](#texts-and-numbers), [names](#names), [tables](#tables), [arrays](#arrays), [kinds of values](#kinds-of-values)
- [Operators](#operators)
- [Patterns](#patterns): [finding and replacing](#finding-and-replacing), [keeping what was found](#keeping-what-was-found), [pattern functions](#pattern-functions), [pattern variables](#pattern-variables), [this or that](#this-or-that), [patterns that use themselves](#patterns-that-use-themselves), [how a match is done](#how-a-match-is-done), [REGEX](#regex)
- [Functions](#functions): [texts](#functions-for-texts), [tests](#tests), [the rest](#other-functions)
- [Your own functions](#your-own-functions), [records](#records), [text as program](#text-as-program)
- [Printing, asking, files](#printing-asking-files)
- [Keywords](#keywords)
- [Commands](#commands)
- [Error messages](#error-messages)
- [Limits](#limits), [the C64 and the C128](#the-c64-and-the-c128), [what SNOBOL4 has more](#what-snobol4-has-more)
- [The programs on the disk](#the-programs-on-the-disk), [index](#index)

## First steps

Start SNOBOL (from Bench, or `SNOBOL` in CLI). A line without a number is done at once:

```snobol
X = 'ABRACADABRA'
X 'CAD' = '-'
OUTPUT = X
```
```text
ABRA-ABRA
```

The first line gives X a text. The second looks for `CAD` in X and puts `-` in its place. The third prints: whatever is given to `OUTPUT` appears on the screen.

A line with a number in front is kept, and `RUN` does them all:

```
10  OUTPUT = 'YOUR NAME?'
20  N = INPUT
30  OUTPUT = 'HELLO ' N
40 END
RUN
```

The numbers belong to the [editor](EDITOR.md), as in BASIC. **After the number comes one blank, then the line itself**; its first column is for labels, so a line without a label has a second blank. From here on, examples are shown without the numbers, as they are in the file: this is the same program.

<!-- keys: ADA -->
```snobol
 OUTPUT = 'YOUR NAME?'
 N = INPUT
 OUTPUT = 'HELLO ' N
END
```
```text
YOUR NAME?
ADA
HELLO ADA
```

(`ADA` in the answer is what was typed.) `'HELLO ' N` with nothing but a blank between joins two texts.

## How a program is written

### Lines

- In the first column: a label, or a blank, or one of these signs:

| First column | Means |
| --- | --- |
| a letter or digit | a **label**, up to the next blank |
| a blank | a statement without a label |
| `*` | a remark, the whole line |
| `+` | the line before goes on here |
| `-` | passed over, for programs from elsewhere |

- `;` between two statements on a line. What follows it is a new line: a blank or a label first.
- `END` in the first column is the last line; what comes after it is not read. It may be left out.
- Small and capital letters are the same in names and labels.
- A line has at most 80 characters in the editor.

```snobol
* A REMARK
 X = 'ONE, '
+ 'TWO'
 OUTPUT = X
 A = 1; B = 2; OUTPUT = A + B
END
```
```text
ONE, TWO
3
```

### The statement

There is only one kind, and each of its parts may be left out:

```
LABEL  SUBJECT PATTERN = REPLACEMENT  :GOTO
```

| Written | Does |
| --- | --- |
| `X = 5` | give X a value |
| `X =` | give it the empty text |
| `X 'A'` | is there an A in X? |
| `X 'A' = 'U'` | the first A in X becomes a U |
| `X 'A' =` | the first A is taken out |
| `F(X)` | just work it out |

The `=` has a blank before it. A blank between subject and pattern is what divides them; if the subject is made of several parts, put it in brackets: `(A B) 'X'`.

### Succeeding and failing

SNOBOL has no IF. **Every statement succeeds or fails**, and the goto at its end asks which. A statement fails when its pattern is not found, when a [test](#tests) is not true, when there is nothing more to read, when a place is outside an array. A statement that fails does nothing: no value is given, nothing is printed.

At the prompt, a failure prints `FAILED`:

```snobol
'HELLO' 'X'
OUTPUT = GT(3,5) 'BIGGER'
OUTPUT = GT(5,3) 'BIGGER'
```
```text
FAILED
FAILED
BIGGER
```

`GT(5,3)` is a test, greater than. When it is true it gives an empty text, so it can stand in front of anything.

### Going on elsewhere

| Written | Goes on at |
| --- | --- |
| `:(L)` | label L, always |
| `:S(L)` | L if the statement succeeded, else the next line |
| `:F(L)` | L if it failed |
| `:S(A)F(B)` | A or B |
| `:(END)` | the end of the program |
| `:($X)` | the label whose name is in X; any text works: `:($('CASE' N))` |
| `:(RETURN)`, `:(FRETURN)` | back from [a function](#your-own-functions) |
| `:<C>` | into [a piece of code](#text-as-program) |

The loop every program has, counting to 5:

```snobol
 N = 0
LOOP N = LT(N,5) N + 1 :F(DONE)
 OUTPUT = N * N :(LOOP)
DONE OUTPUT = 'DONE'
END
```
```text
1
4
9
16
25
DONE
```

As long as N is less than 5, `LT` gives nothing, and N becomes N + 1. Then `LT` fails, N stays, and `:F` leaves the loop.

A label that depends on a value:

```snobol
 DAY = 'SAT'
 :($DAY)
MON OUTPUT = 'WORK' :(END)
SAT OUTPUT = 'GARDEN' :(END)
END
```
```text
GARDEN
```

## Values

### Texts and numbers

- **Texts** stand in `'...'` or `"..."`; to have one of the quotes in a text, use the other around it. Any characters, up to 8192.
- **Numbers** are whole, from -8388608 to 8388607.
- Where a number is needed, a text of digits is one; where a text is needed, a number becomes its digits. The empty text counts as 0.

```snobol
 OUTPUT = '12' + '30'
 OUTPUT = 12 30
 OUTPUT = "IT'S " 5
 OUTPUT = '' + 1
END
```
```text
42
1230
IT'S 5
1
```

### Names

- Letters, digits, `.` and `_`, a letter first, up to 24 characters: `X`, `LINE.NO`.
- Nothing is declared. A variable not used before is an empty text.
- `.X` is the name of X as a value, `$N` the variable whose name is in N. So a text can become a variable:

```snobol
 N = 'COLOUR'
 $N = 'RED'
 OUTPUT = COLOUR
 $('A' 1) = 'FIRST'
 OUTPUT = A1
END
```
```text
RED
FIRST
```

### Tables

A table keeps values under keys of any kind. `<` `>` or `[` `]` around the key.

```snobol
 AGE = TABLE()
 AGE<'ANN'> = 31
 AGE<'BOB'> = 27
 AGE<'ANN'> = AGE<'ANN'> + 1
 OUTPUT = 'ANN IS ' AGE<'ANN'>
 OUTPUT = 'EVE IS ' AGE<'EVE'>
 A = CONVERT(AGE,'ARRAY')
L I = I + 1
 OUTPUT = A<I,1> ' ' A<I,2> :S(L)
END
```
```text
ANN IS 32
EVE IS
ANN 32
BOB 27
```

- A key that is not there gives the empty text.
- The number 1 and the text `'1'` are two different keys. Write `T<+X>` when X may be either.
- There is no way to go through a table itself: `CONVERT(T,'ARRAY')` makes an array of it, keys in column 1, values in column 2, in the order they came. It fails for an empty table.

### Arrays

Places numbered from 1, in one or more directions.

| Written | Makes |
| --- | --- |
| `ARRAY(10)` | ten places |
| `ARRAY('3,4')` | 3 by 4 |
| `ARRAY(10,'X')` | ten, each an X; else they are empty |

```snobol
 B = ARRAY('3,3','.')
 B<2,2> = 'O'
 OUTPUT = B<2,1> B<2,2> B<2,3>
 B<4,1> = 'X' :F(OUT)
OUT OUTPUT = 'NO SUCH PLACE'
END
```
```text
.O.
NO SUCH PLACE
```

A place outside the array makes the statement fail. `A = B` is the same array twice, not a copy; tables and records too.

### Kinds of values

| `DATATYPE(X)` | |
| --- | --- |
| `STRING` | a text |
| `INTEGER` | a number |
| `PATTERN` | a pattern |
| `NAME` | a name, `.X` |
| `TABLE`, `ARRAY` | |
| `CODE` | from `CODE()` |
| your own | a [record](#records)'s |

Printing one of these that is no text or number prints its kind: `OUTPUT = TABLE()` prints `TABLE`.

## Operators

From the loosest to the tightest:

| Operator | Means | Example |
| --- | --- | --- |
| a bar (SHIFT and `-`) | this pattern or that | `'CAT' \| 'DOG'` |
| a blank | joined; in a pattern: then | `'A' B` |
| `+` `-` | add, subtract | `N + 1` |
| `/` | divide, the rest dropped | `7 / 2` is 3 |
| `*` | multiply | `N * 2` |
| `**` or `↑` | to the power of; from the right | `2 ** 10` is 1024 |
| `.` `$` | [keep what was found](#keeping-what-was-found) | `LEN(1) . C` |

In front of a value, without a blank after it:

| Sign | Means |
| --- | --- |
| `-X`, `+X` | the other sign; X as a number |
| `.X`, `$X` | [its name; the variable it names](#names) |
| `&X` | [a keyword](#keywords) |
| `*X` | [the value X has later](#patterns-that-use-themselves) |
| `@X` | [the place reached](#keeping-what-was-found) |

Two rules are not what you may expect:

- **`+ - * / **` have a blank on both sides, or on neither.** `5 -2` is 5 and -2 joined: `5-2` as a text.
- **`*` is done before `/`**: `12 / 2 * 3` is 12 / 6.

```snobol
 OUTPUT = 2 + 3 * 4
 OUTPUT = 12 / 2 * 3
 OUTPUT = (12 / 2) * 3
 OUTPUT = 2 ** 3 ** 2
 OUTPUT = 5 -2
 OUTPUT = 'SUM: ' 1 + 2
END
```
```text
14
2
18
512
5-2
SUM: 3
```

## Patterns

### Finding and replacing

Any text is a pattern: itself. It is looked for from the left, and the first place counts.

```snobol
 S = 'BANANA'
 S 'AN' = '**'
 OUTPUT = S
L S 'A' = 'O' :S(L)
 OUTPUT = S
END
```
```text
B**ANA
B**ONO
```

The line `L` repeats itself as long as it finds an A: that is how everything is replaced. (Take care that the new text does not have the old one in it: it would never end.)

Patterns written one after the other must match one after the other: `LEN(2) '-' REM` is two characters, a dash, the rest.

### Keeping what was found

| Written | Means |
| --- | --- |
| `P . X` | what P took goes into X, when the **whole** pattern has matched |
| `P $ X` | into X **at once**, also when the rest fails |
| `@X` | the place reached, counted from 0, into X at once |

X may also be a place in a table or array, a field of a record, or `OUTPUT`.

```snobol
 L = 'NAME: ADA'
 L BREAK(':') . KEY ': ' REM . VALUE
 OUTPUT = VALUE ' IS THE ' KEY
 'HELLO WORLD' 'O' @P
 OUTPUT = 'AFTER ' P ' CHARACTERS'
 'XYZ' LEN(1) $ OUTPUT FAIL
END
```
```text
ADA IS THE NAME
AFTER 5 CHARACTERS
X
Y
Z
```

The last statement shows what `$` is good for: `FAIL` makes the match try every place, and each one is printed on the way.

### Pattern functions

| Pattern | Matches |
| --- | --- |
| `LEN(N)` | any N characters |
| `ANY(S)` | one character that is in S |
| `NOTANY(S)` | one that is not |
| `SPAN(S)` | as many characters of S as there are, one at least |
| `BREAK(S)` | everything up to a character of S, perhaps nothing. That character must come |
| `POS(N)` | nothing, but only after N characters: `POS(0)` is the beginning |
| `RPOS(N)` | nothing, but only N before the end: `RPOS(0)` is the end |
| `TAB(N)` | everything up to there, counted from the start |
| `RTAB(N)` | everything up to there, counted from the end |
| `ARBNO(P)` | P as often as needed, or not at all |
| `REGEX(S)` | [a regular expression](#regex) |

Taking a line apart, column by column and word by word:

```snobol
 D = '19830912SONG'
 D LEN(4) . Y LEN(2) . M LEN(2) . DAY REM . WHAT
 OUTPUT = DAY '.' M '.' Y ' ' WHAT
 T = 'THE QUICK, BROWN FOX'
W T SPAN(&UCASE) . WORD = :F(NEXT)
 OUTPUT = WORD :(W)
NEXT 'DISK.D81' RTAB(4) . NAME
 OUTPUT = NAME
 'AABAA' POS(0) ARBNO('A') . X 'B'
 OUTPUT = X
END
```
```text
12.09.1983 SONG
THE
QUICK
BROWN
FOX
DISK
AA
```

Is a text **all** digits? Hold it at both ends: `X POS(0) SPAN('0123456789') RPOS(0)`.

### Pattern variables

These names have a pattern in them when SNOBOL starts.

| Pattern | Matches |
| --- | --- |
| `REM` | all the rest |
| `ARB` | any text, as short as will do |
| `BAL` | a piece whose brackets are in pairs: `(A+B)*C`, not `A)`; at least one character |
| `FAIL` | nothing: go back and try the next way |
| `FENCE` | nothing, but there is no way back past here |
| `ABORT` | ends the match: it has failed |
| `SUCCEED` | always, also when tried again |

```snobol
 'A(B)C' 'A' ARB . X 'C'
 OUTPUT = X
 'F(A,(B,C)),D' 'F(' BAL . X ')'
 OUTPUT = X
END
```
```text
(B)
A,(B,C)
```

### This or that

A bar between two patterns: the first, or else the second. It is the key SHIFT and `-`, and the loosest of all, so brackets are often needed.

```snobol
 PET = 'CAT' | 'DOG' | 'FISH'
 'A HOT DOG' PET . X
 OUTPUT = X
 'GREY' 'GR' ('A' | 'E') . V 'Y'
 OUTPUT = V
END
```
```text
DOG
E
```

A pattern is a value: make it once, before the loop, and give it a name. Larger ones are built from smaller ones:

```snobol
 DIGITS = SPAN('0123456789')
 TIME = DIGITS . H ':' DIGITS . M
 'AT 18:45 SHARP' TIME
 OUTPUT = H ' HOURS ' M
END
```
```text
18 HOURS 45
```

### Patterns that use themselves

`*X` is the value X has **when the match gets there**, not when the pattern is made. Anything may stand behind it: `*F(N)`, `*(N + 1)`. With it a pattern can use what it has just found, and even itself:

```snobol
* A LETTER THAT COMES TWICE IN A ROW
 'BALLOON' LEN(1) $ C *C
 OUTPUT = C
* AS MANY A'S AS B'S
 P = 'A' *P 'B' | 'X'
 'AAAXBBB' POS(0) P RPOS(0) :F(NO)
 OUTPUT = 'YES'
* A NUMBER SAYS HOW LONG THE TEXT IS
NO '5:HELLOWORLD' SPAN('0123456789') $ N ':' LEN(*N) . T
 OUTPUT = T
END
```
```text
L
YES
HELLO
```

### How a match is done

- It begins at the first character of the subject. When the pattern does not fit, it goes back to the last place where there was another way (`ARB` one longer, the other side of a bar) and tries that. When there is none left, it begins at the second character, and so on.
- `&ANCHOR = 1`: only at the first character. `POS(0)` in front does the same for one pattern.
- It stops with `?MATCH TOO LONG` after 20,000 steps (`&MATCHLIMIT`), and with `?MATCH TOO DEEP` when too many ways are open at once. Help it with `POS(0)`, or with `BREAK` and `SPAN` in place of `ARB`: they do not try other lengths.
- RUN/STOP stops it.

### REGEX

`REGEX('[0-9]+')` makes a pattern from a regular expression, for what is shorter to say that way. The signs are in [REGEX.md](../../REGEX.md).

```snobol
 L = 'CALL 555-1234 NOW'
 L REGEX('[0-9]+-[0-9]+') . TEL
 OUTPUT = TEL
 'SIZE=42' REGEX('([A-Z]+)=([0-9]+)',.G)
 OUTPUT = G<1> ' ' G<2>
END
```
```text
555-1234
SIZE 42
```

- With a second argument, the name of a variable, the **groups** go into an array there: `G<1>` the first. A group that took no part is empty.
- It gives one match, its first, and is not tried again for another length: `'AAAB' REGEX('A+') 'AB'` fails.
- `[A-Z]` are the capitals, `&UCASE`.
- On the C64 type the **pound key** for the backslash, SHIFT with `@` and SHIFT with `*` for the braces, SHIFT with `-` for the bar. After the pound key the letter is a capital: £D a digit, £W a letter or digit. `^`, `$` and £B look at the whole subject.
- It sees 254 characters of a longer subject. A match that would go on after them is `?TEXT TOO LONG`. `A*` over more than 127 characters is `?MATCH TOO DEEP`; `SPAN` has no such limit.
- The expression has at most 254 characters, 9 groups.
- It is made each time the statement is done: make it once, before the loop.

## Functions

An argument left out is empty, one too many is not used. The name and the `(` stand together.

### Functions for texts

| Function | Gives |
| --- | --- |
| `SIZE(S)` | how many characters |
| `TRIM(S)` | S without the blanks at its end |
| `REVERSE(S)` | backwards |
| `DUPL(S,N)` | S, N times |
| `REPLACE(S,A,B)` | each character that is in A becomes the one at the same place in B. A and B must be of one length, else it fails |
| `SUBSTR(S,I,N)` | N characters from the I-th on, the first is 1; without N all the rest. Outside S it fails |
| `LPAD(S,N,C)` | S made N long with C in front; without C blanks. A longer S stays |
| `RPAD(S,N,C)` | the same at the end |
| `CHAR(N)` | the character with this PETSCII code, 0 to 255 |
| `ORD(S)` | the code of the first character; fails for an empty text |

```snobol
 OUTPUT = SIZE('HELLO') ' ' REVERSE('HELLO')
 OUTPUT = DUPL('-',10) TRIM('END   ') '!'
 OUTPUT = REPLACE('BANANA','AN','OX')
 OUTPUT = SUBSTR('SNOBOL',2,3) ' ' SUBSTR('SNOBOL',4)
 OUTPUT = '[' LPAD(42,6) '] [' RPAD(42,6,'.') ']'
 OUTPUT = CHAR(65) ' ' ORD('A')
 OUTPUT = REPLACE('SECRET',&UCASE,REVERSE(&UCASE))
END
```
```text
5 OLLEH
----------END!
BOXOXO
NOB BOL
[    42] [42....]
A 65
HVXIVG
```

### Tests

They give an empty text when true, and **fail** when not.

| Test | True when |
| --- | --- |
| `EQ(A,B)` | A = B, as numbers |
| `NE(A,B)` | not equal |
| `LT(A,B)` | A less than B |
| `LE(A,B)` | less or equal |
| `GT(A,B)` | greater |
| `GE(A,B)` | greater or equal |
| `IDENT(A,B)` | the same value of the same kind: 5 and `'5'` are not |
| `DIFFER(A,B)` | not the same. `DIFFER(X)`: X is not empty; `IDENT(X)`: it is |
| `LGT(A,B)` | A comes after B in the alphabet |
| `INTEGER(X)` | X is a number, or a text that is one |

```snobol
 N = 7
 OUTPUT = EQ(N,7) 'SEVEN'
 OUTPUT = INTEGER('X7') 'A NUMBER'
 OUTPUT = IDENT(5,'5') 'THE SAME'
 OUTPUT = LGT('PEAR','APPLE') 'PEAR IS LATER'
 OUTPUT = DIFFER(N) 'NOT EMPTY'
END
```
```text
SEVEN
PEAR IS LATER
NOT EMPTY
```

### Other functions

| Function | Gives |
| --- | --- |
| `TABLE()` | [a table](#tables) |
| `ARRAY(SIZE,VALUE)` | [an array](#arrays) |
| `CONVERT(X,KIND)` | X as `'STRING'`, `'INTEGER'`, or a table as `'ARRAY'`; fails when it cannot be done |
| `DATATYPE(X)` | [its kind](#kinds-of-values) |
| `TIME()` | sixtieths of a second since `RUN` |
| `DEFINE`, `DATA` | [your own functions](#your-own-functions), [records](#records) |
| `EVAL`, `CODE` | [text as program](#text-as-program) |
| `INPUT`, `OUTPUT`, `ENDFILE`, `DETACH` | [files](#printing-asking-files) |

## Your own functions

```snobol
 DEFINE('FACT(N)') :(START)
FACT FACT = 1
 FACT = GT(N,1) N * FACT(N - 1) :(RETURN)
START OUTPUT = FACT(5)
 OUTPUT = FACT(10)
END
```
```text
120
3628800
```

- `DEFINE('F(A,B)C,D')`: a function F with the arguments A and B; C and D are its own variables too. All of them, and F, have their old values again after the call.
- A call goes on at the **label** of the same name; `DEFINE('F(A)','L')`: at the label L.
- The value is what the variable F has at `:(RETURN)`.
- `:(FRETURN)`: the call fails, as a test does.
- `DEFINE` is a statement and must be done before the first call. The function's lines are ordinary lines: jump over them, as `:(START)` does.
- It may call itself, as deep as memory goes (`?CALLS TOO DEEP`).

A test of your own, which fails with `FRETURN`:

```snobol
 DEFINE('EVEN(N)') :(GO)
EVEN EQ((N / 2) * 2,N) :S(RETURN)F(FRETURN)
GO I = LT(I,6) I + 1 :F(END)
 OUTPUT = EVEN(I) I ' IS EVEN' :(GO)
END
```
```text
2 IS EVEN
4 IS EVEN
6 IS EVEN
```

## Records

`DATA('NODE(VALUE,NEXT)')` makes a kind of your own: a NODE, with the fields VALUE and NEXT. Then `NODE(...)` makes one, and `VALUE(A)` is the field of A, to read and to change.

```snobol
 DATA('PERSON(NAME,AGE)')
 P = PERSON('ADA',36)
 AGE(P) = AGE(P) + 1
 OUTPUT = NAME(P) ' ' AGE(P) ' ' DATATYPE(P)
* A LIST: EACH NODE KNOWS THE NEXT
 DATA('NODE(VALUE,NEXT)')
 L = NODE('ONE',NODE('TWO',NODE('THREE')))
LOOP OUTPUT = DIFFER(L) VALUE(L) :F(END)
 L = NEXT(L) :(LOOP)
END
```
```text
ADA 37 PERSON
ONE
TWO
THREE
```

- A field left out is empty.
- `B = A` is the same record under two names, not a copy.
- The same field name may be in several kinds. A name that is one of SNOBOL's functions cannot be used: `?IN USE: SIZE`.

## Text as program

| Written | Does |
| --- | --- |
| `EVAL(S)` | works out the formula in the text S; a pattern too |
| `CODE(S)` | makes statements of the text S, `;` between them. `:<C>` goes there |

Both fail when the text is no program. Each statement of a `CODE` begins with a blank, or with a label, which the rest of the program can go to from then on. After its last statement the program ends, so let it go back.

```snobol
 OUTPUT = EVAL('2 * (3 + 4)')
 OUTPUT = EVAL('2 * ') :S(ON)
 OUTPUT = 'THAT IS NO FORMULA'
ON C = CODE(' OUTPUT = "FROM THE TEXT" :(BACK)')
 :<C>
BACK OUTPUT = 'BACK AGAIN'
END
```
```text
14
THAT IS NO FORMULA
FROM THE TEXT
BACK AGAIN
```

## Printing, asking, files

| Written | Does |
| --- | --- |
| `OUTPUT = X` | print X and a new line |
| `X = INPUT` | read a line from the keyboard. A `.` alone is the end: it fails |
| `INPUT(.L,'NAME')` | from now on L is the next line of that file, each time it is used. Fails when there is no such file |
| `OUTPUT(.L,'NAME')` | from now on each value given to L is a line of that new file. An old one is replaced |
| `OUTPUT(.L,'NAME','A')` | the same, at the end of the file that is there |
| `INPUT(.L)`, `OUTPUT(.L)` | L is the keyboard, the screen |
| `ENDFILE(.L)` | close the file; what you wrote is safe only then |
| `DETACH(.L)` | L is an ordinary variable again, its file closed |

At the end of a file reading fails, so a loop ends by itself. Write a file, then read it:

```snobol
 OUTPUT(.F,'SHOPPING')
 F = 'MILK'
 F = 'BREAD'
 ENDFILE(.F)
 OUTPUT(.F,'SHOPPING','A')
 F = 'TEA'
 ENDFILE(.F)
 INPUT(.L,'SHOPPING') :F(NO)
NEXT X = L :F(END)
 N = N + 1
 OUTPUT = N '. ' X :(NEXT)
NO OUTPUT = 'NO SUCH FILE'
END
```
```text
1. MILK
2. BREAD
3. TEA
```

- **Each use of L reads a line**: put it into a variable, as `X = L`, before you look at it twice.
- The end of the program closes all files. At most 4 are open at once.
- A name as on the disk, up to 16 characters. `'9:STORY'`: on drive 9. Files are SEQ text; `'NAME,U'` a USR one.
- A line longer than 1000 characters comes in pieces.
- Before you read numbers or words, `&TRIM = 1` takes the blanks off the ends of lines.

**The directory** is a file too: `'$'`. Each line is `NAME,TYPE,BLOCKS`. `'$:*.SNO'` only names that end so (a 1541 or 1581 looks only at what stands before the `*`), `'9:$'` the one of drive 9.

With a text file NOTES.TXT on the disk:

<!-- file: NOTES.TXT -->
```snobol
REMEMBER THE MILK
```

```snobol
 INPUT(.D,'$:*.TXT')
L E = D :F(END)
 E BREAK(',') . N ',' BREAK(',') . T ',' REM . B
 OUTPUT = RPAD(N,18) T :(L)
END
```
```text
NOTES.TXT         SEQ
```

## Keywords

Names with `&`. The first six can be changed.

| Keyword | At the start | Means |
| --- | --- | --- |
| `&ANCHOR` | 0 | 1: a pattern may begin only at the subject's first character |
| `&TRIM` | 0 | 1: blanks at the end of every line read come off |
| `&STLIMIT` | -1 | stop after so many statements, `?STATEMENT LIMIT`; below 0: never |
| `&STCOUNT` | 0 | counts the statements done |
| `&MAXLNGTH` | 8192 | the longest text allowed |
| `&MATCHLIMIT` | 20000 | the most steps one match may take |
| `&UCASE` | | the capital letters |
| `&LCASE` | | the small letters |
| `&ALPHABET` | | all 256 characters |
| `&ARG` | | what was typed behind the program's name when it was started: `SNOBOL WORDS STORY.TXT` in CLI, or `RUN "WORDS" STORY.TXT`; at most 80 characters |

```snobol
 OUTPUT = &UCASE ' ' SIZE(&ALPHABET)
 &ANCHOR = 1
 'CONCAT' 'CAT' :F(NO)
NO OUTPUT = 'NOT AT THE START'
END
```
```text
ABCDEFGHIJKLMNOPQRSTUVWXYZ 256
NOT AT THE START
```

## Commands

Typing programs, `LIST`, `RUN`, `LOAD`, `SAVE`, `NEW`, `RENUM`, `DIR`, `DRIVE`, `HELP`, `EXIT` and the keys are those of [the editor](EDITOR.md). Here it is different in this:

- **A line that is no command is a statement and done at once**, with the variables the program has. After a run, or after an error, `OUTPUT = N` shows how far it got. Changing the program, `LOAD` and `RUN` clear the variables; on the C64, with a big program or much data, `DIR`, `NAMES`, `RENUM`, `AUTO`, `ZEROS`, `NUMBERS` and CTRL + G do so too.
- **There is no `MAKE`**: a SNOBOL program needs SNOBOL to run. F6 types `SAVE"`. To start a program from CLI: `SNOBOL NAME /R`, or `SNOBOL NAME` and what it should find in `&ARG`.
- `RUN "NAME" TEXT` runs another program, TEXT in its `&ARG`, and comes back.
- Programs end in `.SNO`; you need not type that.
- So a variable cannot be called like a command at the start of a typed line: `LIST = 5` lists. In a program it may.

## Error messages

With a `?` in front, and the line: `?DIVISION BY ZERO IN 20`. All of these stop the program; what a program can handle is a failure, not an error.

Before the program runs:

| Message | Means |
| --- | --- |
| SYNTAX | not understood |
| TWO BLANKS BEFORE A STATEMENT | the word in the first column was taken as a label; a line without one needs a second blank after the number |
| A BLANK IS MISSING | an operator needs blanks on both sides |
| LABEL TWICE: L | two lines have the label L |
| UNDEFINED LABEL: L | a goto to a label that is not there |
| NOT A VARIABLE | `5 = X`, `&UCASE = 1`, and numbers with a decimal point |
| A NAME IS MISSING, ) IS MISSING, A QUOTE IS MISSING | |
| NAME TOO LONG | more than 24 characters |
| LINE TOO LONG | with its `+` lines |
| TOO COMPLEX | a formula with too many brackets in each other |
| NO SUCH KEYWORD: X | |
| NUMBER TOO BIG | beyond 8388607; also while it runs |

While it runs:

| Message | Means |
| --- | --- |
| NOT A NUMBER | `'X' + 1` |
| ILLEGAL TYPE | a pattern or a table where a text is needed, and the like |
| ILLEGAL ARGUMENT | `CHAR(256)`, `2 ** -1`, `ARRAY(0)` |
| DIVISION BY ZERO | |
| NOT AN ARRAY OR A TABLE | `X<1>` and X is neither |
| WRONG NUMBER OF INDEXES | `A<1>` for an array made with `'3,4'` |
| NO SUCH FUNCTION: F | not one of SNOBOL's, and no `DEFINE` was done for it |
| RETURN WITHOUT A CALL | the program ran into a function's lines |
| IN USE: F | `DEFINE` or `DATA` with the name of one of SNOBOL's functions |
| TOO MANY NAMES | more than 21 arguments and own variables in one `DEFINE` or `DATA` |
| TEXT TOO LONG | above `&MAXLNGTH`, or [too long for REGEX](#regex) |
| MATCH TOO LONG, MATCH TOO DEEP | [see there](#how-a-match-is-done) |
| TOO MANY . IN A MATCH | more than 48 `P . X` in one |
| REGEX: ) MISSING AT 3 | a mistake in the expression, and at which character |
| STATEMENT LIMIT | `&STLIMIT` is reached |
| CALLS TOO DEEP | a function that calls itself without an end |
| TOO DEEP | values inside values, too many |
| OUT OF MEMORY | |
| BREAK | RUN/STOP |
| TOO MANY FILES | more than 4 open |
| READ ERROR | the disk |
| NO DRIVE, TOO MANY DRIVES, NO SUCH DISK NAME | the part before the `:` in a file's name |
| DISK: 26,WRITE PROTECT ON,... | the drive's own message |

From the commands: `?NO NAME ERROR` (`SAVE`, and it has none yet), `?NO SHELL` (`RUN "NAME"` works only when CLI or Bench started SNOBOL), `?SOURCE LOST` (the other program needed the memory).

## Limits

| | C64 | C128 |
| --- | --- | --- |
| memory | about 16,100 bytes for source, program and values | about 13,800 for the source, and as much for program and values |
| a line in the editor | 80 characters | 80 |
| a text | 8192 characters (`&MAXLNGTH`) | 8192 |
| a line read from a file | 1000 characters, then in pieces | 1000 |
| numbers | -8388608 to 8388607 | the same |
| a name or a label | 24 characters | 24 |
| `P . X` in one match | 48 | 48 |
| open files | 4 | 4 |

Values nobody has any more are cleared away by themselves.

## The C64 and the C128

SNOBOL128 runs in C128 mode, in 40 or 80 columns: the same language and the same files. There a program and its source do not share the memory, so a long source leaves more room for values.

## What SNOBOL4 has more

Not here: numbers with a decimal point; `NRETURN`; `OPSYN`, `APPLY`, `LOAD` and `UNLOAD`, `TRACE`, `SETEXIT`, `DUMP`, `COPY`, `PROTOTYPE`, `ARG`, `FIELD`, `LOCAL`, `COLLECT`, `DATE`, `REWIND`, `BACKSPACE`, `CLEAR`; the operator `?`; arrays whose places begin with another number than 1 (`ARRAY('0:9')`); a label after `END` to begin at; formats for `INPUT` and `OUTPUT`; keywords such as `&FULLSCAN`, `&DUMP`, `&TRACE`, `&CODE`, `&ABEND`.

More here than in the first SNOBOL4: `REGEX`, `LPAD`, `RPAD`, `REVERSE`, `SUBSTR`, `CHAR`, `ORD`, `&UCASE`, `&LCASE`, `;` between statements also at the prompt, the directory as a file.

The [table in LANGUAGES.md](../LANGUAGES.md) compares the languages.

## The programs on the disk

In SNOBOL's folder: `LOAD "WORDS"`, `LIST`, `RUN`.

| For | Programs |
| --- | --- |
| a start | HELLO, ROT13, PALIN (palindromes), HANOI |
| text files | WORDS (counts words), NUMBERED (numbers the lines), DATES (finds and turns round dates), MAIL (finds mail addresses), DIRLIST (the directory) |
| patterns and records | CALC and DESK (calculators), CIPHER (a secret alphabet), TREE (words sorted in a tree) |
| talking | CHAT, CAVE (an adventure) |

## Index

| | |
| --- | --- |
| [Patterns](#pattern-functions) | `ABORT` `ANY` `ARB` `ARBNO` `BAL` `BREAK` `FAIL` `FENCE` `LEN` `NOTANY` `POS` `REGEX` `REM` `RPOS` `RTAB` `SPAN` `SUCCEED` `TAB` |
| [Texts](#functions-for-texts) | `CHAR` `DUPL` `LPAD` `ORD` `REPLACE` `REVERSE` `RPAD` `SIZE` `SUBSTR` `TRIM` |
| [Tests](#tests) | `DIFFER` `EQ` `GE` `GT` `IDENT` `INTEGER` `LE` `LGT` `LT` `NE` |
| [Values](#other-functions) | `ARRAY` `CONVERT` `DATATYPE` `TABLE` `TIME` |
| [Your own](#your-own-functions) | `CODE` `DATA` `DEFINE` `EVAL` |
| [Files](#printing-asking-files) | `DETACH` `ENDFILE` `INPUT` `OUTPUT` |
| [Gotos](#going-on-elsewhere) | `END` `FRETURN` `RETURN` |
| [Keywords](#keywords) | `&ALPHABET` `&ANCHOR` `&ARG` `&LCASE` `&MATCHLIMIT` `&MAXLNGTH` `&STCOUNT` `&STLIMIT` `&TRIM` `&UCASE` |
| [Commands](#commands) | `BYE` `DIR` `DRIVE` `EXIT` `HELP` `LIST` `LOAD` `NEW` `QUIT` `RENUM` `RUN` `SAVE` |
