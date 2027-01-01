# RUN64 APL: reference manual

Everything run64's APL understands, each thing with a short example. Version 0.25 (C64 and C128). To learn by doing, begin with the [short manual](../../../languages/apl/manual.md) that is also on the disk; how it works inside is in its [README](../../../languages/apl/README.md).

APL (A Programming Language, Kenneth Iverson, 1960s) works on whole lists and tables at once, with a symbol for each thing it can do. You type a line, APL answers. There are no loops to write and no programs with line numbers.

**Contents**

- [A first session](#a-first-session), [how to read the examples](#how-to-read-the-examples)
- [The symbols and their keys](#the-symbols-and-their-keys): [the table](#the-table-of-symbols), [the operators](#the-operators-in-short), [the other signs](#the-other-signs)
- [How a line is read](#how-a-line-is-read): right to left, remarks, several on a line
- [Values](#values): [numbers](#numbers), [text](#text), [lists and tables](#lists-and-tables), [names](#names), [picking elements](#picking-elements)
- [Arithmetic](#arithmetic): [`+ - × ÷`](#plus-minus-times-divide), [`*`](#power), [`|`](#remainder-and-size), [`⌈ ⌊`](#rounding-bigger-smaller), [`!`](#factorial), [`○`](#pi-times), [`?`](#random-numbers)
- [Comparing and logic](#comparing-and-logic)
- [Shaping and choosing](#shaping-and-choosing): [`⍴`](#shape-and-reshape), [`⍳`](#count-and-find), [`,`](#join), [`↑ ↓`](#take-and-drop), [`/`](#compress), [`⌽ ⍉`](#turning-round), [`∊ ~`](#member-and-without), [`⍋ ⍒`](#sorting), [`⍕ ⍎`](#text-and-values)
- [Operators](#operators): [reduce](#reduce), [scan](#scan), [outer product](#outer-product), [inner product](#inner-product)
- [Your own functions](#your-own-functions): [guards](#guards), [several steps](#several-steps), [repeating](#repeating)
- [Asking and showing](#asking-and-showing)
- [System functions](#system-functions): [the screen](#the-screen), [sound](#sound), [keys and joystick](#keys-and-joystick), [time](#time), [files and the drive](#files-and-the-drive), [the machine](#the-machine)
- [The ) commands](#the--commands), [programs that run by themselves](#programs-that-run-by-themselves)
- [Typing and editing](#typing-and-editing): functions changed in place, the keys
- [Error messages](#error-messages)
- [Limits](#limits), [the C64 and the C128](#the-c64-and-the-c128), [what bigger APLs have more](#what-bigger-apls-have-more)

## A first session

Start APL (from Bench, or `APL` in CLI or imon; from BASIC `LOAD"APL.R64",8` and `RUN`). The letters change to APL's own, and the cursor waits six places in: that is APL's prompt. Type:

```
      2+3
5
      PRICES←3 5 2
      +/PRICES
10
      2×PRICES
6 10 4
      )OFF
```

`←` is the key at the top left: it puts a value into a name. `×` is SHIFT and X. `+/` adds up a whole list. `)OFF` leaves APL.

`APL TABLES` starts with the workspace TABLES.APL loaded, `APL TABLES /R` runs it too.

## How to read the examples

From here on, the first box is what you type, a line at a time, without the six spaces; the second box is what APL answers. A line that gives a name its value answers nothing.

```apl
A←2+3
A
A×10
```
```text
5
50
```

## The symbols and their keys

Each symbol is on a letter key, with SHIFT or with C= (the Commodore key). `)KEYS` shows them on the screen.

### The table of symbols

`A` stands for the value on the left, `B` for the one on the right. Most symbols mean one thing with a value on the right only, and another with one on each side. "–" means there is no such use (`DOMAIN ERROR`).

| Symbol | Name | Key | One value: `f B` | Two values: `A f B` |
| --- | --- | --- | --- | --- |
| `+` | plus | `+` | B itself: `+5` is `5` | plus: `2+3` is `5` |
| `-` | minus | `-` | the other sign: `-5` is `¯5` | minus: `5-2` is `3` |
| `×` | times | SHIFT X | the sign, ¯1, 0 or 1: `×¯7` is `¯1` | times: `3×4` is `12` |
| `÷` | divide | SHIFT V | 1 divided by B: `÷4` is `0.25` | divided by: `7÷2` is `3.5` |
| `*` | star | `*` | – | A to the power B: `2*10` is `1024` |
| `⌈` | ceiling | SHIFT S | rounded up: `⌈3.2` is `4` | the bigger: `3⌈8` is `8` |
| `⌊` | floor | SHIFT D | rounded down: `⌊3.7` is `3` | the smaller: `3⌊8` is `3` |
| `\|` | stile | SHIFT M | without its sign: `\|¯7` is `7` | what is left of B divided by A: `3\|10` is `1` |
| `!` | factorial | `!` | 1×2×...×B: `!5` is `120` | – |
| `?` | roll, deal | `?` | a random number from 1 to B: `?6` | A different ones from 1 to B: `5?50` |
| `○` | circle | SHIFT O | B times pi: `○2` is `6.283185` | – |
| `=` | equal | `=` | – | 1 when equal, else 0: `3=3` is `1` |
| `≠` | not equal | SHIFT Q | – | `3≠3` is `0` |
| `<` | less | `<` | – | `2<3` is `1` |
| `≤` | less or equal | C= L | – | `3≤3` is `1` |
| `>` | greater | `>` | – | `2>3` is `0` |
| `≥` | greater or equal | C= G | – | `2≥3` is `0` |
| `∧` | and | C= A | – | 1 when both are 1: `1∧0` is `0` |
| `∨` | or | C= R | – | 1 when one of them is: `1∨0` is `1` |
| `~` | tilde | SHIFT T | not: `~1` is `0` | A without the elements of B: `1 2 3~2` is `1 3` |
| `⍳` | iota | SHIFT I | the numbers 1 to B: `⍳4` is `1 2 3 4` | where B is in A: `5 7 9⍳7` is `2` |
| `⍴` | rho | SHIFT R | the shape: `⍴7 8 9` is `3` | B in the shape A: `5⍴1 2` is `1 2 1 2 1` |
| `,` | comma | `,` | all in one list: `,2 2⍴⍳4` is `1 2 3 4` | joined: `1 2,3` is `1 2 3` |
| `⌽` | reverse, rotate | SHIFT P | turned round: `⌽1 2 3` is `3 2 1` | turned by A places: `1⌽1 2 3` is `2 3 1` |
| `⍉` | transpose | SHIFT H | rows become columns: `,⍉2 2⍴⍳4` is `1 3 2 4` | – |
| `↑` | take | SHIFT Y, or `↑` | the first element: `↑7 8 9` is `7` | the first A: `2↑7 8 9` is `7 8` |
| `↓` | drop | SHIFT U | – | all but the first A: `1↓7 8 9` is `8 9` |
| `∊` | member | SHIFT E | all in one list, as `,`: `∊2 2⍴⍳4` is `1 2 3 4` | is each of A in B: `2 5∊1 2 3` is `1 0` |
| `⍋` | grade up | C= U | the order that sorts B: `⍋30 10 20` is `2 3 1` | – |
| `⍒` | grade down | C= D | the same, biggest first: `⍒30 10 20` is `1 3 2` | – |
| `⍕` | format | SHIFT F | a number as text: `⍴⍕123` is `3` | – |
| `⍎` | execute | C= E | runs a text: `⍎'2+3'` is `5` | – |
| `/` | slash | `/` | (an operator: below) | each of B, A times: `1 0 1/7 8 9` is `7 9` |

### The operators in short

An operator makes a new function from one you have; `f` and `g` stand for symbols such as `+`, `f` also for a function of your own.

| Written | Name | Keys | What it does |
| --- | --- | --- | --- |
| `f/B` | reduce | `/` | puts f between all elements: `+/1 2 3` is `6` |
| `f\B` | scan | the pound key `£`, which shows `\` | the results on the way: `+\1 2 3` is `1 3 6` |
| `A∘.fB` | outer product | SHIFT J, `.` | f between each of A and each of B: a table |
| `A f.g B` | inner product | `.` | g between the elements, then f/ of that: `1 2 3+.×4 5 6` is `32` |

### The other signs

| Sign | Name | Key | What it is for |
| --- | --- | --- | --- |
| `←` | assign | `←` | gives a name a value: `X←5` |
| `¯` | high minus | SHIFT N | a number below 0: `¯5` |
| `⍬` | zilde | SHIFT Z | the empty list |
| `'` | quote | SHIFT 7 | round a text: `'HELLO'` |
| `( )` | brackets | SHIFT 8, SHIFT 9 | what goes first |
| `[ ; ]` | square brackets | SHIFT `:` and SHIFT `;` | [picking elements](#picking-elements) |
| `{ }` | braces | C= B, C= N | round a [function](#your-own-functions) |
| `⍵` | omega | SHIFT W | in a function: the value on its right |
| `⍺` | alpha | SHIFT A | in a function: the value on its left |
| `∇` | del | SHIFT G | in a function: the function itself |
| `:` | colon | `:` | in a function: a [guard](#guards) |
| `⋄` | diamond | SHIFT B | the next statement |
| `⍝` | lamp | SHIFT C | a remark: the rest of the line is not read |
| `⎕` | quad | SHIFT L | [asks and shows](#asking-and-showing); begins a [system name](#system-functions) |
| `⍞` | quote-quad | SHIFT K | asks for a text |

## How a line is read

**From right to left, and no symbol goes before another.** `2×3+4` is 2 times (3+4). `10-3-2` is 10-(3-2). Brackets change that.

```apl
2×3+4
(2×3)+4
10-3-2
(10-3)-2
```
```text
14
10
9
5
```

- Read it aloud from the left: "2 times (all that follows)".
- `⋄` puts several statements on a line; they are done from the left. `⍝` begins a remark.
- Spaces do not matter, except between two numbers or two names.
- A value is shown, unless the last thing done was to give it to a name.

```apl
A←5 ⋄ A×2 ⋄ A×3  ⍝ THREE STATEMENTS
```
```text
10
15
```

## Values

### Numbers

`42`, `3.5`, `.5`, `¯7`. A number below 0 has the high minus `¯` (SHIFT N), which belongs to it; `-` is something to do. So `¯3 5` is a list of two, and `-3 5` changes the sign of both.

```apl
¯3 5
-3 5
1÷3
2÷3
```
```text
¯3 5
¯3 ¯5
0.3333
0.6666
```

- A number has about 9 digits, with its decimals. The biggest whole one is 2147483647.
- **A result that is too big is wrong, without a word**: `2000000000+2000000000` is `¯294967296`. So is a number typed with too many digits.
- A division has up to 4 decimals, cut, not rounded. So `3×1÷3` is 0.9999, which is not equal to 1. Divide last: `(3×1)÷3`.
- There is no way to write `1E6`.

### Text

Characters between single quotes. A quote in a text is written twice. Text is a list of characters, so all that works on lists works on it.

```apl
'HELLO'
'IT''S'
⌽'HELLO'
⍴'HELLO'
```
```text
HELLO
IT'S
OLLEH
5
```

Numbers and characters do not mix in one list (`DOMAIN ERROR`): turn the number into text with [`⍕`](#text-and-values).

### Lists and tables

A value is a single one, a list, or a table with rows and columns. Numbers side by side are a list; [`⍴`](#shape-and-reshape) makes tables.

```apl
T←3 4⍴⍳12
T
⍴T
10×T
```
```text
1  2  3  4
5  6  7  8
9 10 11 12
3 4
10  20  30  40
50  60  70  80
90 100 110 120
```

- **Arithmetic, comparing and logic work on every element.** A single value goes with each element of the other side; two lists must have the same length (`LENGTH ERROR`), two tables the same shape.
- A list of one is not quite a single value: `⍴,5` is 1, `⍴5` is an empty list.
- `⍬` is the empty list of numbers, `''` the empty text. Both are shown as an empty line.

### Names

Letters and digits, beginning with a letter, **up to 15 characters**. `X←5` gives a value, and the same with another value changes it. A name can take more than one: `A←B←2`.

```apl
TOTAL←40
TOTAL←TOTAL+2
TOTAL
A←B←7
A+B
```
```text
42
14
```

- A name has at most 15 letters; a longer one is a `SYNTAX ERROR`.
- `)VARS` lists the names, `)ERASE X` forgets one.

### Picking elements

`X[I]`: the elements of X at the places I, counted from 1. In a table `T[ROW;COLUMN]`; left out, it means all of them.

```apl
X←10 20 30 40
X[2]
X[4 1]
T←2 3⍴⍳6
T[2;3]
T[2;]
T[;1]
'ABC'[3 1]
```
```text
20
40 10
6
4 5 6
1 4
CA
```

- A place that is not there is an `INDEX ERROR`. The places are a single number or a list, not a table.
- **Elements cannot be changed in place**: `X[2]←5` is a `SYNTAX ERROR`. Make a new list: `X←(1↑X),5,2↓X`.

## Arithmetic

### Plus, minus, times, divide

`A+B`, `A-B`, `A×B`, `A÷B`. With one value: `+B` is B, `-B` has the other sign, `×B` is the sign alone (¯1, 0 or 1), `÷B` is 1 divided by B.

```apl
1 2 3+10 20 30
12÷1 2 3 4
-4 ¯4
×¯4 0 5
÷8
```
```text
11 22 33
12 6 4 3
¯4 4
¯1 0 1
0.125
```

Dividing by 0 is a `DOMAIN ERROR`; only `0÷0` is 1.

### Power

`A*B`: A multiplied by itself B times. B is a whole number, below 0 too. `*B` alone is not known.

```apl
2*⍳8
2*¯1
1.1*3
```
```text
2 4 8 16 32 64 128 256
0.5
1.331
```

No roots: a power with a part after the point, like `2*1.5`, is a `DOMAIN ERROR`; but between 0 and 1 it is taken as 0, so `2*0.5` is 1. Do not use it.

### Remainder and size

`A|B` is what is left when B is divided by A (the divisor is on the left). `|B` is B without its sign.

```apl
3|10
2|⍳6
5|¯3
|¯7 7
```
```text
1
1 0 1 0 1 0
2
7 7
```

The remainder has the sign of A. `0|B` is B.

### Rounding, bigger, smaller

`⌊B` the whole number below, `⌈B` above. `A⌊B` the smaller, `A⌈B` the bigger.

```apl
⌊3.7 ¯3.2
⌈3.2
⌊0.5+2.6
3 9 2⌈5
```
```text
3 ¯4
4
3
5 9 5
```

`⌊0.5+X` rounds to the nearest.

### Factorial

`!B` is 1×2×3×...×B, for B from 0 to 12.

```apl
!5
!0 1 2 3
```
```text
120
1 1 2 6
```

### Pi times

`○B` is B times pi: `○R*2` is the area of a circle. There is no sine or cosine.

```apl
○1 2
○3*2
```
```text
3.141592 6.283185
28.274334
```

### Random numbers

`?B`: a random whole number from 1 to B, for each element. `A?B`: A different ones from 1 to B. B is at most 32767.

```apl
6≥?6
⍴3?10
+/5?5
```
```text
1
3
15
```

`?6 6` throws two dice. More different numbers than there are, `6?5`, is a `DOMAIN ERROR`.

## Comparing and logic

`= ≠ < ≤ > ≥` give 1 for true, 0 for false, for each element. `∧` and, `∨` or, `~` not: these take only 0 and 1 (else `DOMAIN ERROR`).

```apl
X←3 9 5 1
X>4
+/X>4
(X>2)∧X<8
~1 0
'BANANA'='A'
```
```text
0 1 1 0
2
1 0 1 0
0 1
0 1 0 1 0 1
```

- Since true is 1, `+/` counts how many.
- Characters can only be compared with `=` and `≠`. A character is never equal to a number.

## Shaping and choosing

### Shape and reshape

`⍴B`: how long a list is, or a table's rows and columns. `A⍴B`: B's elements, again and again as needed, in the shape A: one number for a list, two for a table.

```apl
⍴3 1 4 1 5
2 3⍴1 2
10⍴'AB'
3 3⍴1 0 0 0
```
```text
5
1 2 1
2 1 2
ABABABABAB
1 0 0
0 1 0
0 0 1
```

`⍴⍴B` is the rank: 0 for a single value, 1 for a list, 2 for a table. Three numbers on the left are a `RANK ERROR`.

### Count and find

`⍳B`: the numbers from 1 to B. `A⍳B`: where each element of B is first found in A; one more than A's length when it is not there.

```apl
⍳5
10×⍳3
3 5 7⍳5 8
'ABCDEF'⍳'FACE'
```
```text
1 2 3 4 5
10 20 30
2 4
6 1 3 5
```

### Join

`A,B` puts two lists after each other. `,B` makes one list of a table, row by row; of a single value a list of one.

```apl
1 2,3 4
'GOOD',' ','DAY'
,2 2⍴'ABCD'
```
```text
1 2 3 4
GOOD DAY
ABCD
```

Both sides must be numbers, or both characters. A table cannot be joined (`RANK ERROR`).

### Take and drop

`A↑B` the first A elements, `A↓B` all but them; with A below 0 from the end. `↑B` the first element alone.

```apl
2↑⍳5
¯2↑⍳5
2↓⍳5
¯2↓⍳5
5↑1 2
↑'HELLO'
```
```text
1 2
4 5
3 4 5
1 2 3
1 2 0 0 0
H
```

Taking more than there is adds zeros, or spaces to a text: handy for columns. Lists only, no tables.

### Compress

`A/B`: each element of B as often as A says: 1 keeps it, 0 leaves it out.

```apl
1 0 1/7 8 9
X←3 9 5 1
(X>4)/X
1 2 3/'ABC'
3/5
```
```text
7 9
9 5
ABBCCC
5 5 5
```

This is how APL says "only those that". A is one number for all, or one for each. Lists only.

### Turning round

`⌽B` backwards (each row of a table). `A⌽B` turned A places to the left, or to the right with A below 0; what falls off comes in at the other end. `⍉B` rows become columns.

```apl
⌽⍳4
1⌽'HELLO'
¯1⌽⍳4
M←2 3⍴⍳6
⌽M
⍉M
```
```text
4 3 2 1
ELLOH
4 1 2 3
3 2 1
6 5 4
1 4
2 5
3 6
```

All rows are turned by the same number. To turn a table's columns: `⍉1⌽⍉M`.

### Member and without

`A∊B`: 1 for each element of A that is somewhere in B. `A~B`: A without what is in B.

```apl
2 5∊1 2 3
'BANANA'∊'AN'
'BANANA'~'AN'
1 2 3 4~2 3
```
```text
1 0
0 1 1 1 1 1
B
1 4
```

### Sorting

`⍋B` gives the places of B's elements from the smallest to the biggest, `⍒B` from the biggest. Use them to pick: `X[⍋X]` is X sorted. The same order sorts a second list along with it.

```apl
X←30 10 20
⍋X
X[⍋X]
X[⍒X]
'CAB'[⍋X]
'HELLO'[⍋'HELLO']
```
```text
2 3 1
10 20 30
30 20 10
ABC
EHLLO
```

Equal ones stay as they were. Lists only.

### Text and values

`⍕B` turns numbers into the text APL would show, so that they can be joined with text. `⍎B` runs a text as if it were typed, and gives its value.

```apl
N←3
'YOU HAVE ',(⍕N),' LIVES'
⍎'2+3'
1+⍎'10 20'
```
```text
YOU HAVE 3 LIVES
5
11 21
```

`⍕` takes a value or a list (a table is a `RANK ERROR`) and gives at most about 250 characters. `⍎` takes one statement, up to 255 characters.

## Operators

### Reduce

`f/B` puts the function between all elements and works it out, from the right. Of a table: each row.

```apl
+/3 1 4
×/⍳5
⌈/3 9 2
-/10 3 2
+/2 3⍴⍳6
+/⍉2 3⍴⍳6
```
```text
8
120
9
9
6 15
5 7 9
```

- f is one of `+ - × ÷ * ⌈ ⌊ | = ≠ < ≤ > ≥ ∧ ∨`, or a function of your own: `BIG/3 9 2`.
- `∧/` is "all of them", `∨/` "any of them".
- Of an empty list: 0 for `+`, 1 for `×`, ¯999999999 for `⌈`.
- After a value, `/` is [compress](#compress): `X/Y`. After a function it is reduce: `+/Y`.

### Scan

`f\B` the results on the way: after one element, two, three, ... Lists only.

```apl
+\1 2 3 4
⌈\3 1 4 1 5
∨\0 0 1 0
```
```text
1 3 6 10
3 3 4 4 5
0 0 1 1
```

### Outer product

`A∘.fB`: f between each element of A and each of B: a table with a row for each of A.

```apl
(⍳4)∘.×⍳5
'ABC'∘.='CAB'
```
```text
1 2  3  4  5
2 4  6  8 10
3 6  9 12 15
4 8 12 16 20
0 1 0
0 0 1
1 0 0
```

f is one of the symbols listed under reduce, not a function of your own. A and B are lists or single values.

### Inner product

`A f.g B`: g between the elements of A and B, then f/ of the results. With two tables, each row of A with each column of B: `+.×` is the multiplication of matrices.

```apl
2 5 1+.×10 1 20
M←2 2⍴1 2 3 4
M+.×M
'CAT'+.='COT'
```
```text
45
 7 10
15 22
2
```

g is one of the symbols listed under reduce; f also a function of your own.

## Your own functions

A function is a formula in braces. In it, `⍵` is the value on the right, `⍺` the one on the left. Give it a name, and use it as a symbol: in front of a value, or between two.

```apl
SQUARE←{⍵×⍵}
SQUARE 1 2 3
MEAN←{(+/⍵)÷⍴⍵}
MEAN 3 4 8
PLUS←{⍺+⍵}
2 PLUS 3
{⍵+1} 5
```
```text
1 4 9
5
5
6
```

- A function has one line. It always has a value on its right: to run one that needs none, write `PLAY 0`.
- Only a function in braces can get a name: `F←+/` and `G←F` are a `SYNTAX ERROR`. Write `F←{+/⍵}`.
- The name of a function alone shows it: `SQUARE` prints `SQUARE←{⍵×⍵}`.
- **Names given a value in a function belong to it**, and are gone when it ends. It can read the names outside, and those of the function that called it, but not change them.
- A function that uses `⍺` needs a value on the left (`VALUE ERROR`; but when it was called by another function, it may find that one's `⍺`).

### Guards

`TEST: VALUE` in a function: when TEST is 1 the function's answer is VALUE; when it is 0, the next statement follows.

```apl
SIZE←{⍵<10:'SMALL' ⋄ ⍵<100:'MIDDLE' ⋄ 'BIG'}
SIZE 7
SIZE 50
SIZE 1000
```
```text
SMALL
MIDDLE
BIG
```

The test is one single 0 or 1. Anything else is a `DOMAIN ERROR`; for a list use `∧/` or `∨/`.

### Several steps

`⋄` separates the statements of a function. **The first one that is not an assignment gives the answer and ends the function**; statements like `X←5`, `⎕←5` and `⎕INK 7` do their work and go on.

```apl
SPREAD←{A←⌈/⍵ ⋄ B←⌊/⍵ ⋄ A-B}
SPREAD 3 9 5
SHOW←{⎕←'THE SUM IS' ⋄ +/⍵}
SHOW 1 2 3
```
```text
6
THE SUM IS
6
```

When all are assignments, the last one's value is the answer.

### Repeating

A function can call itself: `∇` is the function it stands in.

```apl
FACT←{⍵≤1:1 ⋄ ⍵×∇ ⍵-1}
FACT 10
COUNT←{⍵=0:'LIFT OFF!' ⋄ ⎕←⍵ ⋄ ∇ ⍵-1}
COUNT 3
```
```text
3628800
3
2
1
LIFT OFF!
```

- **When the call is the last thing done**, as in COUNT, it can go round as often as you like. To take a result along, use `⍺`:

```apl
SUM←{⍵=0:⍺ ⋄ (⍺+⍵) ∇ ⍵-1}
0 SUM 200
```
```text
20100
```

- When something is left to do after it, as `⍵×` in FACT, about 30 calls can wait for each other; then it is `WS FULL`.
- Often nothing need repeat: `×/⍳10` is FACT 10, `+/⍳200` the sum.

## Asking and showing

| Written | What it does |
| --- | --- |
| `⎕←X` | shows X, in the middle of a line or a function too; its value goes on to the left |
| `⎕` | shows `⎕:` and waits for a line, which is worked out: a number, a list, `2+3` |
| `⍞` | waits for a line and gives it as text, with no sign that it waits |

<!-- keys: ANNA | 3 4 -->
```apl
⎕←'YOUR NAME?' ⋄ N←⍞ ⋄ 'HELLO ',N
2×⎕
```
```text
YOUR NAME?
HELLO ANNA
⎕:
6 8
```

(Typed here: `ANNA`, then `3 4`.) A mistake in the answer ends the line that asked. A table is shown with its columns lined up. A list longer than the screen goes on in the next row.

## System functions

Names that begin with `⎕` talk to the machine. Those with no value are written alone; the others take their numbers on the right, all at once: `⎕COLOR 0 6`. Numbers you work out are joined with `,`: `⎕SOUND (200+?800),10`. Too few or too many are a `LENGTH ERROR`. Those marked * give nothing back.

### The screen

Columns are 0 to 39 (80 columns: 79), rows 0 to 24, colours 0 to 15: 0 black, 1 white, 2 red, 3 cyan, 4 purple, 5 green, 6 blue, 7 yellow, 8 orange, 9 brown, 10 light red, 11 dark grey, 12 grey, 13 light green, 14 light blue, 15 light grey.

| Name | What it does |
| --- | --- |
| `⎕CLS` * | clears the screen |
| `⎕COLOR B S` * | the border's colour, the screen's |
| `⎕INK C` * | the colour of what is shown next |
| `⎕COLORS` | the border's, the screen's and the ink's colour |
| `⎕LOCATE ROW COL` * | the next text goes there |
| `⎕POS` | the cursor's row and column |
| `⎕RVS 1` * | reversed letters to the end of the line; `⎕RVS 0`: normal |
| `⎕PLOT X Y CH C` * | the character with screen code CH at column X, row Y, in colour C. 81 is a ball, 160 a block, 42 a star, 32 a space |
| `X Y ⎕PLOT M` *, `X Y C ⎕PLOT M` * | many at once, from column X, row Y on: M is a text, or screen codes; a list is a row, a table its rows. In colour C, or the ink. What goes off the screen is left out |
| `⎕SCREEN X Y` | the screen code and the colour at column X, row Y |

Mind the order: `⎕LOCATE` takes the row first, the others the column. `⎕PLOT` with a whole table is much faster than `⎕←`.

```apl
⎕COLOR 0 6 ⋄ ⎕INK 7
⎕COLORS
⎕PLOT 3 2 81 5
⎕SCREEN 3 2
5 10 2 ⎕PLOT 2 3⍴42
⎕SCREEN 7 11
```
```text
0 6 7
81 5
42 2
```

### Sound

| Name | What it does |
| --- | --- |
| `⎕SOUND HZ T` * | a note of HZ for T sixtieths of a second; APL waits for it |
| `⎕VOICE N` * | the voice, 1 to 3, for what follows |
| `⎕WAVE W` * | its sound: 16 soft, 32 buzzy, 64 square, 128 noise |
| `⎕VOLUME V` * | 0 to 15 |

```apl
⎕WAVE 32
⎕SOUND 262 20 ⋄ ⎕SOUND 330 20 ⋄ ⎕SOUND 392 40
```

C is 262, D 294, E 330, F 349, G 392, A 440, B 494; twice as much is an octave higher. A tune, by a function that plays the first and calls itself with the rest: `PLAY←{0=⍴⍵:0 ⋄ ⎕SOUND (↑⍵),15 ⋄ ∇ 1↓⍵}`.

### Keys and joystick

| Name | Gives |
| --- | --- |
| `⎕KEY` | the key pressed (its PETSCII code), 0 if none |
| `⎕GETKEY` | waits for a key and gives its code |
| `⎕JOY N` | the joystick in port N: 1 up, 2 down, 4 left, 8 right, 16 fire, added together |

<!-- keys: A -->
```apl
⎕GETKEY
⎕KEY
```
```text
65
0
```

(The A key was pressed.)

### Time

| Name | What it does |
| --- | --- |
| `⎕WAIT T` * | waits T sixtieths of a second |
| `⎕TI` | the time since APL started, in sixtieths of a second |
| `⎕TS` | the clock: hours, minutes, seconds |
| `⎕CLOCK H M S` * | sets the clock |

```apl
⎕CLOCK 13 45 0
2↑⎕TS
T←⎕TI ⋄ ⎕WAIT 30 ⋄ 30≤⎕TI-T
```
```text
13 45
1
```

### Files and the drive

A file is written and read whole, as text (a SEQ file).

| Name | What it does |
| --- | --- |
| `'NAME' ⎕FWRITE X` * | writes X as APL shows it, a table's rows as lines; an old file of that name is replaced |
| `⎕FREAD 'NAME'` | the file's text, empty when it cannot be read. Its lines have a RETURN (code 13) between them |
| `⎕DOS 'S0:NAME'` | a command to the drive (here: delete a file); gives the answer's number |
| `⎕DS` | the number of the drive's last answer: 0 all right, 62 no such file |
| `⎕DM` | the whole answer, as text |
| `⎕ST` | the status after the last file: 64 when it was read to its end |

```apl
'SCORES' ⎕FWRITE 150 90 7
⍎⎕FREAD 'SCORES'
⌈/⍎⎕FREAD 'SCORES'
X←⎕FREAD 'NOSUCH'
⎕DS
⎕DM
⎕DOS 'S0:SCORES'
```
```text
150 90 7
150
62
62,FILE NOT FOUND,00,00
1
```

- Nothing stops when it goes wrong, so ask `⎕DS`.
- `⍎` turns the text back into numbers, up to 255 characters; of a table it makes one list, so give it its shape again: `2 2⍴⍎⎕FREAD 'T'`.
- Names and commands have at most 34 characters here. The drive is the one chosen with `)DRIVE`. A file must fit into the memory for one line, about 9,000 characters.

### The machine

| Name | What it does |
| --- | --- |
| `⎕PEEK A` | the byte at address A |
| `⎕POKE A V` * | puts a byte there |
| `⎕SYS ADR A X Y` | runs machine code at address ADR with these values in the registers A, X, Y; gives them back, and the flags |
| `⎕WA` | the bytes free in the workspace |

```apl
⎕POKE 53280 2
⎕PEEK 53280
```
```text
2
```

The C64's KERNAL prints a character with its routine at 65490; here 42, a star:

```apl
3↑⎕SYS 65490 42 0 0
```
```text
*42 0 0
```

It works the same in APL128.

Another name with `⎕` is an ordinary name: a `VALUE ERROR` until you give it a value. [`⎕LX`](#programs-that-run-by-themselves) is the one APL looks for itself.

## The ) commands

Your names with their values and functions are your **workspace**. These commands begin with `)` and are about it, or about the disk. A name can be in quotes, and then have spaces.

| Command | What it does |
| --- | --- |
| `)VARS`, `)FNS` | the names of values; of functions |
| `)LIST` | every name with its value or text, as lines you could type. `)LIST X F`: only these |
| `)ERASE X Y` | forgets these names |
| `)CLEAR` | forgets everything. `)CLEAR GAME`: and the new workspace is called GAME |
| `)SAVE GAME` | saves the workspace as GAME.APL, a text file; an old one is replaced |
| `)SAVE` | saves it again under the name it has |
| `)LOAD GAME` | forgets the workspace and loads GAME.APL; then runs its `⎕LX` |
| `)WSID` | the workspace's name and drive. `)WSID GAME`: gives it another |
| `)MAKE GAME` | saves a program that runs without APL: [below](#programs-that-run-by-themselves) |
| `)RUN` | runs `⎕LX`. `)RUN NAME`: runs the program NAME from the disk, then comes back |
| `)DIR` | the workspaces on the disk; `)DIR *`: every file |
| `)DRIVE 9` | use drive 9 from now on; `)DRIVE`: which one it is |
| `)HELP`, `)KEYS` | a short reminder; the symbols' keys |
| `)OFF`, `)EXIT`, `)QUIT`, `)BYE` | leave. Save first: these do not ask |

```apl
SQ←{⍵×⍵}
T←2 2⍴⍳4
NAME←'ANNA'
)VARS
)FNS
)LIST
)SAVE DEMO
)CLEAR
)LOAD DEMO
SQ 5
```
```text
T NAME 
SQ 
SQ←{⍵×⍵}
T←1 2 3 4
T←2 2⍴T
NAME←'ANNA'
DEMO.APL SAVED
CLEAR WS
...
DEMO.APL LOADED
25
```

A workspace file is exactly those lines, each run as if typed. So you can write one in a text editor, with lines up to 250 characters; `LINES CUT TO 250` tells of longer ones.

### Programs that run by themselves

Give the name `⎕LX` a text, and APL runs it after `)LOAD`, at `)RUN` (or F1), and with `APL NAME /R`. Bench's RUN runs it too, its OPEN only loads.

```apl
STARS←{⍵=0:'DONE' ⋄ ⎕←⍵⍴'*' ⋄ ∇ ⍵-1}
⎕LX←'STARS 3'
)RUN
```
```text
***
**
*
DONE
```

`)MAKE GAME` saves the workspace with APL's working parts as a program: it runs `⎕LX` and ends. Start it from the shell, or with `LOAD"GAME",8` and `RUN`. It is as big as APL itself, about 134 blocks.

## Typing and editing

APL has no line numbers and not the other languages' [editor](EDITOR.md); the screen is where you change things.

- **Change a function**: type its name alone. Its line is shown; move the cursor up onto it, change it, RETURN. That defines it again. Values work the same way, with `)LIST X`.
- **Do a line again**: move the cursor up to it, change it or not, RETURN.
- A line has at most 80 characters (two rows on 40 columns). A longer one, from a file, is shown but must be typed again in a shorter way.

| Key | What it does |
| --- | --- |
| F1, F2 | `)RUN`, `)DIR` |
| F3, F4 | `)FNS`, `)VARS` |
| F5, F6 | `)LOAD `, `)MAKE `: type the name |
| F7 (C128: HELP too) | `)HELP` |
| F8 | `)SAVE` |
| CRSR up on the top row, CRSR down on the bottom row | the name before the first one on the screen, after the last one: you can walk through the whole workspace |
| C= + F1, F3, F5, F7 | the first page of names, a page up, a page down, the last page |
| HOME | the cursor back to where you were typing |
| C= + HOME | the cursor to the top left of the screen |
| SHIFT + HOME | clears the screen |
| C= + CRSR right | to the end of the line |
| C= + CRSR down | to an empty row below everything on the screen |
| RUN/STOP | stops `⎕WAIT`, `⎕SOUND`, `⎕GETKEY`, and a function that counts by its last call, as COUNT above: `INTERRUPT`. At the prompt: silence |
| RUN/STOP + RESTORE | stops anything, the workspace is kept. At the prompt: leave; you are asked first if the workspace is not saved (Y saves, N leaves, RUN/STOP stays) |

## Error messages

After an error APL waits for the next line; the rest of the line is not done. What was done before it stays done.

| Message | Means |
| --- | --- |
| SYNTAX ERROR | the line cannot be read: a bracket or a quote missing, a value missing beside a symbol, `X[2]←5`, a function's name without a value, an unknown `⎕` name with one |
| VALUE ERROR | a name that has no value |
| DOMAIN ERROR | not possible with these values: `1÷0`, `'A'+1`, `⍳¯1`, a part after the point where a whole number is needed, a symbol without such a use |
| LENGTH ERROR | lists of different lengths; the wrong number of values for a `⎕` function |
| RANK ERROR | a table where a list is needed, one place for a table, more than two dimensions |
| INDEX ERROR | a place that is not there: `X[9]` of 5 elements |
| WS FULL | no room: values too big for one line, a full workspace, more than 64 names, too many calls waiting for each other, a line with more than 120 parts |
| DEPTH ERROR | too many brackets inside each other |
| INTERRUPT | RUN/STOP |

```apl
1÷0
1 2+3 4 5
Q
(⍳3)[4]
2×)3
```
```text
DOMAIN ERROR

LENGTH ERROR

VALUE ERROR

INDEX ERROR

SYNTAX ERROR
```

The commands say:

| Message | Means |
| --- | --- |
| INCORRECT COMMAND | no such `)` command |
| A NAME, PLEASE | `)LOAD` or `)MAKE` without a name |
| NOT FOUND | `)ERASE` or `)LIST` of a name that is not there |
| NO NAME: )SAVE NAME | `)SAVE` alone, and the workspace has no name yet |
| CLEAR WS | the workspace is empty, or (`)WSID`) has no name |
| NO ⎕LX: NOTHING TO RUN | `)RUN` or `)MAKE` without a `⎕LX` |
| NO DRIVE 9 | nothing answers there |
| 62,FILE NOT FOUND,00,00 | the drive's own words |
| ?NO SHELL | `)RUN NAME` needs run64's shell: start APL from Bench or CLI, not from BASIC |
| ?WORKSPACE LOST | the program started with `)RUN NAME` wrote over it |

**Not noticed**: results that are too big ([numbers](#numbers)); more than one number where one is needed: `⍳2 3` does the same as `⍳2`, only the first counts, and so on the left of `⌽ ↑ ↓ ?` and the right of `?` with two values; a number between 0 and 1 where a whole one is needed counts as 0.

## Limits

| | C64 | C128 |
| --- | --- | --- |
| the workspace: all values and functions | about 3,300 bytes (`)CLEAR` tells) | 48,128 |
| values made while one line runs | 9,472 bytes | 9,472 |
| a number | 5 bytes; in a list of 16 or more that holds only 0 to 255, mostly 1 | the same |
| the longest list, by `⍳` | about 1,850 | 1,850 |
| a table | 2 dimensions; shown right with up to 80 columns and 255 rows | the same |
| names, with those of the functions running | 64 | 64 |
| a name | 15 characters | 15 |
| a line typed; from a file | 80 characters; 250 | 80; 250 |
| parts (names, symbols, numbers) of a line or function | 120 | 120 |
| calls waiting for each other | about 30 | about 30 |

A value bigger than the workspace can be worked with in a line, but not kept in a name: `+/⍳1500` is fine, `X←⍳1500` is not.

## The C64 and the C128

APL128 runs in C128 mode, in 40 or 80 columns. It has the same symbols, functions and commands, the same files, and about 14 times the workspace. On 80 columns `⎕PLOT` and `⎕SCREEN` reach column 79.

## What bigger APLs have more

Not here: `⌿ ⍀` (along the columns: use `+/⍉M`), `⊂ ⊃ ¨` and lists inside lists, `⍣ ⍤`, `≡`, `⌹` (matrix division), `⍟` and `*B` (logarithms, e), sine and the other circle functions, `A!B`, `A⍕B`, `A⍉B`, `X[I]←5`, `+←`, more than two dimensions, `A⊤B` and `A⊥B`, functions of several lines with `∇` and labels, `⍺←5` for a left value that may be missing, names for functions made with operators, `⎕IO` (places always count from 1) and `⎕PP`.

The [table in LANGUAGES.md](../LANGUAGES.md#against-their-standards) compares it with APL\360 and the standard.
