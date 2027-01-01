# RUN64 FORTH: reference manual

Every word run64's FORTH knows, with its meaning and short examples. Version 0.09. How it works inside is in [FORTH.md](../FORTH.md).

FORTH (Charles Moore, about 1970) is a small language you talk to. You type words, it does them, one after the other. New words are made from old ones, and a program is a handful of words of your own. This one is a large part of the standard, Forth 2012, with words for the C64's screen, sound, keys and disk added. What you define becomes machine code at once, so it is fast.

**Contents**

- [First steps](#first-steps): [the stack](#the-stack), [defining a word](#defining-a-word), [when something goes wrong](#when-something-goes-wrong), [how to read this manual](#how-to-read-this-manual)
- [How FORTH reads](#how-forth-reads): [words and spaces](#words-and-spaces), [numbers](#numbers), [remarks](#remarks)
- [The words](#the-words)
  - [Moving things on the stack](#moving-things-on-the-stack)
  - [Arithmetic](#arithmetic), [large in-between results](#large-in-between-results), [bits](#bits)
  - [Comparing](#comparing)
  - [Deciding](#deciding), [counted loops](#counted-loops), [other loops](#other-loops), [leaving a word](#leaving-a-word)
  - [Making words](#making-words), [variables, constants, values](#variables-constants-values), [memory](#memory), [words that make words](#words-that-make-words)
  - [Printing](#printing), [texts](#texts), [number bases](#number-bases)
  - [Keys and typed lines](#keys-and-typed-lines), [joystick and mouse](#joystick-and-mouse)
  - [The screen](#the-screen), [sound](#sound), [time, chance and the machine](#time-chance-and-the-machine)
  - [Files](#files)
- [Writing a program](#writing-a-program): [the two prompts](#the-two-prompts), [the editor's words](#the-editors-words), [looking around](#looking-around), [keys](#keys), [starting and leaving](#starting-and-leaving)
- [Programs that run by themselves](#programs-that-run-by-themselves)
- [Error messages](#error-messages)
- [Limits](#limits), [the C64 and the C128](#the-c64-and-the-c128), [what standard FORTH has more](#what-standard-forth-has-more)
- [LOGO](#logo), the turtle language written in this FORTH: [drawing](#logo-drawing), [procedures](#logo-procedures), [all its words](#logo-all-its-words), [its editor](#logo-the-editor), [its messages](#logo-messages)
- [The programs on the disk](#the-programs-on-the-disk)
- [Index of all words](#index-of-all-words)

## First steps

Start FORTH (from Bench, or `FORTH` in CLI). It says how much memory is free, then `OK`: it waits for you. Type a line and press RETURN.

```forth
2 3 + .
```
```text
5 OK
```

`2` and `3` are numbers, `+` adds them, `.` prints the result. `OK` means: done, next please.

### The stack

Where were the 2 and the 3 in the meantime? On the **stack**: a pile of numbers.

- A number puts itself **on top** of the pile.
- A word takes what it needs **from the top**, and leaves its answer there.

So the numbers come first and the word after them. `.S` shows the pile without changing it: how many, then the numbers, the top one on the right.

```forth
1 2 3 .S
+ .S
+ .S
.
```
```text
<3> 1 2 3 OK
<2> 1 5 OK
<1> 6 OK
6 OK
```

There are no brackets and no order of `*` and `+` to remember. (2 + 3) * 4 and 2 + 3 * 4 are written so:

```forth
2 3 + 4 * .
2 3 4 * + .
```
```text
20 OK
14 OK
```

What stays on the stack at the end of a line is still there on the next.

### Defining a word

`:` begins a new word, its name follows, then what it does, and `;` ends it.

```forth
: SQUARE DUP * ;
7 SQUARE .
3 SQUARE 4 SQUARE + .
```
```text
OK
49 OK
25 OK
```

`DUP` copies the top number, `*` multiplies the two. From now on `SQUARE` is a word like all the others, and the next word can use it:

```forth
: SQUARE DUP * ;
: CUBE DUP SQUARE * ;
: TABLE 6 1 DO I . I SQUARE . I CUBE . CR LOOP ;
TABLE
```
```text
OK
OK
OK
1 1 1
2 4 8
3 9 27
4 16 64
5 25 125
OK
```

That is all there is to programming in FORTH: small words, tried at once, then used in bigger ones.

### When something goes wrong

FORTH says what, and empties the stack. The rest of the line is not done.

```forth
5 HELLO 6
.S
.
```
```text
?UNDEFINED WORD HELLO
OK
<0> OK
0 ?STACK EMPTY
OK
```

Nothing else is lost: your words are still there. All messages are [listed below](#error-messages).

### How to read this manual

Each word has a **stack comment**: what it takes, `--`, what it leaves. The top is always on the right.

- `( a b -- c )`: takes two numbers, leaves one. `( -- )`: leaves the stack as it is.
- `n` a number, `u` one without a sign (0 to 65535), `c` a character's code, `f` a **flag**: 0 is no, anything else is yes (words leave -1 for yes), `addr` an address in memory, `addr u` a text: where it is and how long, `xt` a word's address, to be done by `EXECUTE`, `d` a number in two cells (see [large in-between results](#large-in-between-results)), `ior` 0 when it went well, else the drive's error number.

In the examples the grey box has what you type, the one below what FORTH answers. Every line ends with `OK`, so the answers have one `OK` for each line you type.

**In a definition only**: the words marked so can only stand between `:` and `;`. Typed at the prompt they say `?COMPILE ONLY`.

## How FORTH reads

### Words and spaces

- Everything is a word or a number, and **spaces divide them**. `2 3+` does not add: `3+` is a word FORTH does not know.
- Any characters may be in a name: `+`, `.S`, `2DUP`, `OK?`, `->X` are names like `SQUARE`. At most 31 characters, all of them count.
- Small and capital letters are the same.
- A line you type has at most 88 characters. A definition can go over several lines; `OK` comes back only after the `;`.
- A word that is defined twice: the new one counts from now on. Words made before keep using the old one. `FORGET` brings the old one back.
- A word must be defined before it is used, and it does not see itself until its `;`: see [RECURSE](#leaving-a-word).

```forth
: GREET
  ." HOW "
  ." DO YOU DO" ;
GREET
```
```text
OK
HOW DO YOU DOOK
```

### Numbers

Whole numbers from -32768 to 32767, or 0 to 65535 when you read them without a sign: the same 16 bits.

| Written | Means |
| --- | --- |
| `42`, `-7` | in the present base: ten, unless you changed it ([number bases](#number-bases)) |
| `$FF`, `$-10` | base 16 |
| `%1010` | base 2 |
| `#10` | base 10, always |
| `'A'` | the code of a character: 65 |

Nothing tells you that a number got too big: it starts again at the other end.

```forth
32767 1 + .
65535 . 65535 U.
$D020 U. %101 . 'A' .
```
```text
-32768 OK
-1 65535 OK
53280 5 65 OK
```

### Remarks

| Word | Stack | Meaning |
| --- | --- | --- |
| `(` | `( -- )` | a remark up to `)`; or to the end of the line. A space after the `(` |
| `\` | `( -- )` | a remark to the end of the line. On the C64 this is the **£ key** |

The remark everybody writes is the stack comment of a word:

```forth
: AREA ( WIDTH HEIGHT -- N ) * ;  \ OF A BOX
6 7 AREA .
```
```text
OK
42 OK
```

## The words

### Moving things on the stack

| Word | Stack | Meaning |
| --- | --- | --- |
| `DUP` | `( a -- a a )` | copy the top |
| `?DUP` | `( a -- a a )` or `( 0 -- 0 )` | copy it only when it is not 0 |
| `DROP` | `( a -- )` | throw the top away |
| `SWAP` | `( a b -- b a )` | exchange the two |
| `OVER` | `( a b -- a b a )` | copy the second |
| `NIP` | `( a b -- b )` | throw the second away |
| `TUCK` | `( a b -- b a b )` | copy the top under the second |
| `ROT` | `( a b c -- b c a )` | the third comes to the top |
| `-ROT` | `( a b c -- c a b )` | the top goes under the other two |
| `PICK` | `( ... u -- ... a )` | copy the one that lies `u` deep: `0 PICK` is `DUP`, `1 PICK` is `OVER` |
| `2DUP` | `( a b -- a b a b )` | copy two |
| `2DROP` | `( a b -- )` | throw two away |
| `2SWAP` | `( a b c d -- c d a b )` | exchange two and two |
| `2OVER` | `( a b c d -- a b c d a b )` | copy the second two |
| `DEPTH` | `( -- n )` | how many numbers are on the stack |
| `.S` | `( -- )` | show the stack, change nothing |

```forth
1 2 SWAP .S 2DROP
1 2 OVER .S 2DROP DROP
1 2 3 ROT .S 2DROP DROP
1 2 3 -ROT .S 2DROP DROP
10 20 30 2 PICK . DEPTH .
```
```text
<2> 2 1 OK
<3> 1 2 1 OK
<3> 2 3 1 OK
<3> 3 1 2 OK
10 3 OK
```

There is a second pile, the **return stack**, where FORTH keeps its way back. In a word you may put a number aside there, but take it away again before the word, or a loop, ends.

| Word | Stack | Meaning |
| --- | --- | --- |
| `>R` | `( a -- )` | put the top aside. In a definition only |
| `R>` | `( -- a )` | take it back. In a definition only |
| `R@` | `( -- a )` | look at it without taking it. In a definition only |

```forth
: SUM3 ( A B C -- N ) >R + R> + ;
1 2 3 SUM3 .
```
```text
OK
6 OK
```

Too much moving about is a sign that the word does too much: cut it in two, or use a [VARIABLE](#variables-constants-values).

### Arithmetic

| Word | Stack | Meaning |
| --- | --- | --- |
| `+` | `( a b -- n )` | a + b |
| `-` | `( a b -- n )` | a - b |
| `*` | `( a b -- n )` | a times b |
| `/` | `( a b -- n )` | a divided by b, the rest dropped: `-7 2 /` is -3 |
| `MOD` | `( a b -- n )` | what is left over; it has the sign of a |
| `/MOD` | `( a b -- rest n )` | both |
| `1+` | `( a -- n )` | one more |
| `1-` | `( a -- n )` | one less |
| `2*` | `( a -- n )` | twice |
| `2/` | `( a -- n )` | half, rounded down: `-5 2/` is -3 |
| `NEGATE` | `( a -- n )` | the other sign |
| `ABS` | `( a -- n )` | without the sign |
| `MIN` | `( a b -- n )` | the smaller |
| `MAX` | `( a b -- n )` | the larger |

```forth
17 5 / . 17 5 MOD .
17 5 /MOD . .
-7 2 / . -7 2 MOD . -7 ABS .
3 9 MIN . 3 9 MAX .
```
```text
3 2 OK
3 2 OK
-3 -1 7 OK
3 9 OK
```

Dividing by 0 is an error: `?DIVISION BY ZERO`.

### Large in-between results

300 * 300 does not fit into one number. These words work with a **double** number `d` in between: two cells, the high one on top.

| Word | Stack | Meaning |
| --- | --- | --- |
| `*/` | `( a b c -- n )` | a times b, divided by c, with a large product in between |
| `*/MOD` | `( a b c -- rest n )` | the same, with the rest |
| `M*` | `( a b -- d )` | a times b, whole |
| `UM*` | `( u1 u2 -- d )` | the same, without signs |
| `UM/MOD` | `( d u -- rest u2 )` | d divided by u, without signs |
| `SM/REM` | `( d n -- rest n2 )` | with signs, rounded towards 0, as `/` does |
| `FM/MOD` | `( d n -- rest n2 )` | with signs, rounded down |
| `S>D` | `( n -- d )` | a number as a double |

`*/` is how FORTH does without decimals. 17.5 percent of 1200, and 1000 times pi:

```forth
1200 175 1000 */ .
1000 355 113 */ .
-7 S>D 2 SM/REM . .
-7 S>D 2 FM/MOD . .
```
```text
210 OK
3141 OK
-3 -1 OK
-4 1 OK
```

### Bits

| Word | Stack | Meaning |
| --- | --- | --- |
| `AND` | `( a b -- n )` | the bits set in both |
| `OR` | `( a b -- n )` | the bits set in one or both |
| `XOR` | `( a b -- n )` | the bits set in just one |
| `INVERT` | `( a -- n )` | every bit the other way round |
| `LSHIFT` | `( a u -- n )` | u places to the left |
| `RSHIFT` | `( a u -- n )` | u places to the right, 0 coming in |

```forth
%1100 %1010 AND . %1100 %1010 OR . %1100 %1010 XOR .
1 5 LSHIFT . 256 2 RSHIFT . 0 INVERT .
```
```text
8 14 6 OK
32 64 -1 OK
```

`AND`, `OR` and `INVERT` also join flags, because yes is -1, all bits set.

### Comparing

Each leaves a flag: -1 for yes, 0 for no.

| Word | Stack | Meaning |
| --- | --- | --- |
| `=` | `( a b -- f )` | the same? |
| `<>` | `( a b -- f )` | different? |
| `<` | `( a b -- f )` | a smaller than b? |
| `>` | `( a b -- f )` | a greater than b? |
| `U<` | `( u1 u2 -- f )` | smaller, without signs; for addresses |
| `U>` | `( u1 u2 -- f )` | greater, without signs |
| `0=` | `( a -- f )` | is it 0? Also turns a flag round |
| `0<>` | `( a -- f )` | is it not 0? |
| `0<` | `( a -- f )` | below 0? |
| `0>` | `( a -- f )` | above 0? |
| `TRUE` | `( -- f )` | -1 |
| `FALSE` | `( -- f )` | 0 |

```forth
3 5 < . 3 5 > . 5 5 = .
-1 1 < . -1 1 U< .
: TEEN? ( AGE -- F ) DUP 12 > SWAP 20 < AND ;
15 TEEN? . 30 TEEN? .
```
```text
-1 0 -1 OK
-1 0 OK
OK
-1 0 OK
```

### Deciding

All in a definition only.

| Word | Stack | Meaning |
| --- | --- | --- |
| `IF` | `( f -- )` | go on here when f is not 0, else behind `ELSE` or `THEN` |
| `ELSE` | `( -- )` | the other way |
| `THEN` | `( -- )` | both go on here |

The flag comes before the `IF`, and `THEN` means "then go on".

```forth
: SIZE? ( N -- ) 10 < IF ." SMALL" ELSE ." BIG" THEN CR ;
5 SIZE? 50 SIZE?
: PAY ( N -- ) ?DUP IF ." PAY " . ELSE ." NOTHING TO PAY" THEN ;
7 PAY
0 PAY
```
```text
OK
SMALL
BIG
OK
OK
PAY 7 OK
NOTHING TO PAYOK
```

### Counted loops

All in a definition only.

| Word | Stack | Meaning |
| --- | --- | --- |
| `DO` | `( end start -- )` | count from start up to end, the end **not** included. Done once at least |
| `?DO` | `( end start -- )` | the same, but not at all when the two are equal |
| `LOOP` | `( -- )` | one further, and again |
| `+LOOP` | `( n -- )` | n further; below 0 it counts down, and then includes the end |
| `I` | `( -- n )` | the count |
| `J` | `( -- n )` | the count of the loop around this one |
| `LEAVE` | `( -- )` | out of the loop at once |
| `UNLOOP` | `( -- )` | needed before `EXIT` in a loop, once for each loop you leave |

```forth
: COUNT5 5 0 DO I . LOOP ;
COUNT5
: BY3 10 0 DO I . 3 +LOOP ;
BY3
: DOWN 0 10 DO I . -2 +LOOP ;
DOWN
: STARS ( N -- ) 0 ?DO ." *" LOOP ;
5 STARS 0 STARS
```
```text
OK
0 1 2 3 4 OK
OK
0 3 6 9 OK
OK
10 8 6 4 2 0 OK
OK
*****OK
```

Loops inside each other, and one that is left early:

```forth
: TIMES 4 1 DO 4 1 DO I J * 4 .R LOOP CR LOOP ;
TIMES
: FIRST7 100 1 DO I 7 MOD 0= IF I . LEAVE THEN LOOP ." FOUND" ;
FIRST7
```
```text
OK
   1   2   3
   2   4   6
   3   6   9
OK
OK
7 FOUNDOK
```

With `DO`, equal numbers are a trap: `0 0 DO` goes round 65536 times. Use `?DO` when the count may be 0. RUN/STOP stops a loop.

### Other loops

All in a definition only.

| Word | Stack | Meaning |
| --- | --- | --- |
| `BEGIN` | `( -- )` | the loop starts here |
| `UNTIL` | `( f -- )` | back to `BEGIN` unless f is yes |
| `WHILE` | `( f -- )` | go on when f is yes, else out of the loop |
| `REPEAT` | `( -- )` | back to `BEGIN`; belongs to `WHILE` |
| `AGAIN` | `( -- )` | back to `BEGIN`, for ever |

```forth
: COUNTDOWN ( N -- ) BEGIN DUP . 1- DUP 0= UNTIL DROP ;
5 COUNTDOWN
: HALVE ( N -- ) BEGIN DUP 1 > WHILE DUP . 2/ REPEAT . ;
20 HALVE
```
```text
OK
5 4 3 2 1 OK
OK
20 10 5 2 1 OK
```

An `AGAIN` loop ends with [EXIT](#leaving-a-word), an error or RUN/STOP.

### Leaving a word

| Word | Stack | Meaning |
| --- | --- | --- |
| `EXIT` | `( -- )` | out of this word, back to the one that called it. At the prompt: leave FORTH |
| `RECURSE` | `( -- )` | call the word being defined. In a definition only |
| `QUIT` | `( -- )` | stop everything, back to the prompt; the stack stays. Typed at the prompt: leave FORTH |
| `ABORT` | `( -- )` | stop everything, empty the stack, no message |
| `ABORT"` | `( f -- )` | when f is yes: print the text up to the next `"`, and stop as `ABORT` does. In a definition only |
| `EXECUTE` | `( xt -- )` | do the word whose address this is |
| `'` | `( -- xt )` | the address of the next word of the line |
| `[']` | `( -- xt )` | the same in a definition: the word is looked up when defining. In a definition only |

```forth
: FACT ( N -- N! ) DUP 1 > IF DUP 1- RECURSE * THEN ;
7 FACT .
: HALF ( N -- N ) DUP 1 AND ABORT" NOT EVEN" 2/ ;
8 HALF .
7 HALF .
: TWICE ( XT -- ) DUP >R EXECUTE R> EXECUTE ;
3 ' DUP TWICE .S
```
```text
OK
5040 OK
OK
4 OK
?NOT EVEN
OK
OK
<3> 3 3 3 OK
```

### Making words

| Word | Stack | Meaning |
| --- | --- | --- |
| `:` | `( -- )` | define a word: the name comes next |
| `;` | `( -- )` | its end. In a definition only |
| `FORGET` | `( -- )` | take away the word named next, and everything defined after it |
| `[` | `( -- )` | in a definition: stop defining, do what follows at once |
| `]` | `( -- )` | go on defining |
| `LITERAL` | `( n -- )` | put n, worked out between `[` and `]`, into the word. In a definition only |
| `IMMEDIATE` | `( -- )` | the newest word is done also in a definition, instead of becoming part of it |
| `POSTPONE` | `( -- )` | put the next word, an immediate one too, into the word that will be defined. In a definition only |
| `STATE` | `( -- addr )` | where FORTH keeps whether it is defining: 0 no |

`[ ... ] LITERAL` works a sum out once, when the word is made:

```forth
: WEEK ( -- SECONDS/10 ) [ 7 24 * 360 * ] LITERAL ;
WEEK U.
```
```text
OK
60480 OK
```

`POSTPONE` with `IMMEDIATE` makes new words for deciding and looping:

```forth
: UNLESS POSTPONE 0= POSTPONE IF ; IMMEDIATE
: CHECK UNLESS ." ZERO" ELSE ." NOT ZERO" THEN CR ;
0 CHECK 5 CHECK
```
```text
OK
OK
ZERO
NOT ZERO
OK
```

### Variables, constants, values

| Word | Stack | Meaning |
| --- | --- | --- |
| `VARIABLE` | `( -- )` | make a variable of the next name; it is 0. The name leaves its **address** |
| `CONSTANT` | `( n -- )` | make a constant of the next name. The name leaves n |
| `VALUE` | `( n -- )` | the same, but it can be changed with `TO` |
| `TO` | `( n -- )` | give the `VALUE` named next a new number |
| `@` | `( addr -- n )` | fetch the number at an address |
| `!` | `( n addr -- )` | store it there |
| `+!` | `( n addr -- )` | add n to what is there |

A variable leaves its address because fetching and storing are words of their own:

```forth
VARIABLE SCORE
100 SCORE !
5 SCORE +!
SCORE @ .
10 CONSTANT LIVES
LIVES 2* .
3 VALUE LEVEL
LEVEL 1+ TO LEVEL
LEVEL .
```
```text
OK
OK
OK
105 OK
OK
20 OK
OK
OK
4 OK
```

### Memory

A number takes a **cell**, two bytes, the low one first. A character takes one byte.

| Word | Stack | Meaning |
| --- | --- | --- |
| `C@` | `( addr -- c )` | fetch a byte |
| `C!` | `( c addr -- )` | store a byte |
| `HERE` | `( -- addr )` | the next free place behind your words |
| `ALLOT` | `( n -- )` | keep n bytes there; below 0 gives them back |
| `,` | `( n -- )` | keep a cell there and store n in it |
| `C,` | `( c -- )` | the same with a byte |
| `CELLS` | `( n -- n2 )` | how many bytes n cells are |
| `CELL+` | `( addr -- addr2 )` | the next cell |
| `CHARS` | `( n -- n )` | how many bytes n characters are: as many |
| `CHAR+` | `( addr -- addr2 )` | the next byte |
| `FILL` | `( addr u c -- )` | u bytes all c |
| `MOVE` | `( addr1 addr2 u -- )` | copy u bytes from addr1 to addr2; the two may overlap |
| `FREE` | `( -- u )` | bytes left for words and source |

An array is a name with room behind it. `CREATE` makes the name:

```forth
CREATE DAYS 31 , 28 , 31 , 30 , 31 , 30 ,
: DAY ( MONTH -- N ) 1- CELLS DAYS + @ ;
2 DAY .
CREATE BUF 10 ALLOT
BUF 10 '*' FILL
65 BUF C!
BUF 5 TYPE
```
```text
OK
OK
28 OK
OK
OK
OK
A****OK
```

These reach the whole machine: `6 $D021 C!` makes the background blue. Nothing stops you from storing into FORTH itself.

### Words that make words

| Word | Stack | Meaning |
| --- | --- | --- |
| `CREATE` | `( -- )` | make a word of the next name that leaves the address behind it |
| `DOES>` | `( -- addr )` | what words made with this one do: they start with that address. In a definition only |
| `>BODY` | `( xt -- addr )` | that address, from the word's `xt` |

With the two you make your own kinds of things. An array that does its own sums:

```forth
: ARRAY ( N -- ) CREATE CELLS ALLOT DOES> ( I -- ADDR ) SWAP CELLS + ;
10 ARRAY SCORES
75 3 SCORES !
3 SCORES @ .
: TIMES CREATE , DOES> @ * ;
12 TIMES DOZEN
4 DOZEN .
```
```text
OK
OK
OK
75 OK
OK
OK
48 OK
```

### Printing

| Word | Stack | Meaning |
| --- | --- | --- |
| `.` | `( n -- )` | print a number and a space |
| `U.` | `( u -- )` | the same, without a sign: 0 to 65535 |
| `.R` | `( n width -- )` | print it at the right of a field; no space after it |
| `."` | `( -- )` | print the text up to the next `"`. One space after the `."` is not part of it |
| `.(` | `( -- )` | print up to the next `)`, at once, also in a definition |
| `EMIT` | `( c -- )` | print one character |
| `TYPE` | `( addr u -- )` | print a text |
| `CR` | `( -- )` | a new line |
| `SPACE` | `( -- )` | a space |
| `SPACES` | `( n -- )` | n of them |
| `BL` | `( -- c )` | the code of a space, 32 |

```forth
: LIST3 5 4 .R CR 120 4 .R CR -7 4 .R CR ;
LIST3
." HI" SPACE 72 EMIT 73 EMIT 3 SPACES ." THERE"
```
```text
OK
   5
 120
  -7
OK
HI HI   THEREOK
```

`EMIT` takes the C64's control codes too: `147 EMIT` clears the screen, `18 EMIT` turns reverse on.

### Texts

There are no text variables. A text is two numbers: where it begins and how long it is.

| Word | Stack | Meaning |
| --- | --- | --- |
| `S"` | `( -- addr u )` | the text up to the next `"` |
| `COUNT` | `( addr -- addr+1 u )` | from a text with its length in the first byte to address and length |
| `WORD` | `( c -- addr )` | the next piece of the line you typed, up to the character c; as a text with its length first |
| `CHAR` | `( -- c )` | the code of the first character of the next word |
| `[CHAR]` | `( -- c )` | the same in a definition. In a definition only |
| `FIND` | `( addr -- xt n )` or `( addr -- addr 0 )` | look a word up: its name with the length first. n is -1, or 1 for an immediate word |

```forth
: NAME S" COMMODORE" ;
NAME TYPE
NAME NIP .
NAME DROP 3 TYPE
CHAR A . BL WORD SQUARE COUNT TYPE
```
```text
OK
COMMODOREOK
9 OK
COMOK
65 SQUAREOK
```

At the prompt there is one place for the text of `S"`: the next `S"` or `WORD` writes over it. In a definition each text has its own.

### Number bases

| Word | Stack | Meaning |
| --- | --- | --- |
| `DECIMAL` | `( -- )` | read and print numbers in base 10 |
| `HEX` | `( -- )` | in base 16 |
| `BASE` | `( -- addr )` | the address of the base, for any other |

```forth
255 HEX . DECIMAL
HEX D020 DECIMAL U.
2 BASE ! 10 DUP * . DECIMAL
```
```text
FF OK
53280 OK
100 OK
```

A base stays until you change it. Lost? `DECIMAL` always works.

### Keys and typed lines

| Word | Stack | Meaning |
| --- | --- | --- |
| `KEY` | `( -- c )` | wait for a key, leave its code |
| `KEY?` | `( -- f )` | is there one waiting? |
| `GETKEY?` | `( -- c )` | the key if there is one, else 0; does not wait |
| `K-F1` | `( -- c )` | the code of F1, 133; so for the other seven: |
| `K-F2` `K-F3` `K-F4` `K-F5` `K-F6` `K-F7` `K-F8` | `( -- c )` | 137, 134, 138, 135, 139, 136, 140 |
| `ACCEPT` | `( addr n -- n2 )` | read a line from the keyboard into n bytes at addr; leaves how many came. n at most 255 |
| `REFILL` | `( -- f )` | read a line and let FORTH go on with it; always yes |

<!-- keys: X | ADA -->
```forth
: WAIT KEY DUP . EMIT ;
WAIT
CREATE NAME 20 ALLOT
: ASK ." YOUR NAME? " NAME 20 ACCEPT ." HELLO " NAME SWAP TYPE ;
ASK
```
```text
OK
88 XOK
OK
OK
YOUR NAME? ADA
HELLO ADAOK
```

A game looks at the keys without stopping: `GETKEY? DUP K-F1 = IF ... THEN`.

### Joystick and mouse

| Word | Stack | Meaning |
| --- | --- | --- |
| `JOY` | `( port -- n )` | the joystick in port 1 or 2: 1 up, 2 down, 4 left, 8 right, 16 fire, added up |
| `MOUSE` | `( n -- n2 )` | a 1351 mouse in port 1. 1: how far it moved to the right since you last asked, 2: how far down, 3: the buttons (1 left, 2 right), 0: 1 once a mouse was seen |

```
: FIRE? ( -- F ) 2 JOY 16 AND ;
: LEFT? ( -- F ) 2 JOY 4 AND ;
```

### The screen

Columns and rows count from 0, the top left is `0 0`. Colours: 0 black, 1 white, 2 red, 3 cyan, 4 purple, 5 green, 6 blue, 7 yellow, 8 orange, 9 brown, 10 light red, 11 dark grey, 12 grey, 13 light green, 14 light blue, 15 light grey.

| Word | Stack | Meaning |
| --- | --- | --- |
| `CLS` | `( -- )` | clear the screen |
| `PAGE` | `( -- )` | the same, its standard name |
| `AT-XY` | `( column row -- )` | the cursor there |
| `AT-XY?` | `( -- column row )` | where it is |
| `COLOR` | `( border background -- )` | their colours |
| `COLOR?` | `( -- border background )` | what they are |
| `INK` | `( colour -- )` | the colour of what is printed from now on |
| `INK?` | `( -- colour )` | what it is |
| `REVERS` | `( f -- )` | reverse printing on or off; a new line turns it off too |
| `PLOT` | `( column row char colour -- )` | one character straight to the screen, as a **screen code**: 1 is A, 81 a ball, 160 a full block. Nothing happens off the screen |
| `TEXT` | `( column row addr u colour -- )` | a text there, without moving the cursor; what passes the right edge is cut |
| `SCREEN@` | `( column row -- char colour )` | what is there: screen code and colour; `0 0` off the screen |

`PLOT` and `TEXT` are quick and never scroll: for games.

```forth
10 5 81 7 PLOT
10 5 SCREEN@ . .
: TITLE 15 2 S" MY GAME" 1 TEXT ;
TITLE 15 2 SCREEN@ . .
5 INK INK? .
2 0 COLOR COLOR? . .
```
```text
OK
7 81 OK
OK
1 13 OK
5 OK
0 2 OK
```

### Sound

| Word | Stack | Meaning |
| --- | --- | --- |
| `SOUND` | `( hz jiffies -- )` | a tone for so many sixtieths of a second, and wait for its end |
| `NOTE` | `( hz -- )` | start a tone and go on; `0 NOTE` ends it |
| `QUIET` | `( -- )` | all voices off |
| `VOLUME` | `( n -- )` | 0 to 15; 15 at the start |
| `VOICE` | `( n -- )` | 1, 2 or 3: which voice the next ones use; 1 at the start |
| `WAVE` | `( n -- )` | 16 triangle, 32 sawtooth, 64 pulse, 128 noise; 16 at the start |
| `SFX` | `( n -- )` | one of xdos64's sound effects, in the background. Silent without xdos64, and on the C128 |
| `SFX-TABLE` | `( addr -- )` | your own effects for `SFX`: rows of 12 bytes ([their form](../../XDOS.md#the-sound-driver)); `0 SFX-TABLE` takes xdos64's again |

440 is the A that orchestras tune to. A chord, held for a second:

```
: CHORD 1 VOICE 262 NOTE 2 VOICE 330 NOTE 3 VOICE 392 NOTE ;
CHORD 1000 MS QUIET
440 30 SOUND
```

Some of xdos64's effects: 0 click, 1 tick, 2 select, 3 OK, 5 back, 7 error, 8 open, 9 close, 11 alert, 16 done, 19 question.

### Time, chance and the machine

| Word | Stack | Meaning |
| --- | --- | --- |
| `MS` | `( u -- )` | wait u thousandths of a second; really in steps of 1/60 |
| `TICKS` | `( -- u )` | the clock that counts 60 a second; begins again at 0 after 65535, 18 minutes |
| `TIME&DATE` | `( -- sec min hour day month year )` | the time of day; the date is 0 0 0 |
| `RANDOM` | `( n -- n2 )` | a random number from 0 to n-1 |
| `TURBO` | `( f -- )` | an Ultimate 64's high speed on or off; does nothing elsewhere |
| `TURBO?` | `( -- f )` | is it on? |
| `SYS` | `( a x y addr -- a x y p )` | call machine code with the three registers, and get them back with the flags |
| `DOS"` | `( -- )` | send the text up to the next `"` to the drive as a command: `DOS" S:OLD"` deletes OLD |
| `DS` | `( -- n )` | the drive's last answer as a number: 0 all is well, 62 file not found |

```forth
: DIE 6 RANDOM 1+ ;
: DICE? 100 0 DO DIE DUP 1 < SWAP 6 > OR ABORT" LOADED" LOOP ." FAIR" ;
DICE?
65 0 0 $FFD2 SYS 2DROP 2DROP
```
```text
OK
OK
FAIROK
AOK
```

`$FFD2` is the KERNAL's routine that prints the character in A. How long something takes: `TICKS MYWORD TICKS SWAP - .`

### Files

You open a file and get a number for it, the `fileid`; the other words want that number. Each leaves an `ior`: 0 when it went well, so `ABORT" DISK"` right after it is enough of a check.

| Word | Stack | Meaning |
| --- | --- | --- |
| `R/O` | `( -- fam )` | how to open: to read |
| `W/O` | `( -- fam )` | to write a new file |
| `R/W` | `( -- fam )` | to write **at the end** of a file that is there |
| `BIN` | `( fam -- fam2 )` | a PRG file instead of a SEQ text file |
| `OPEN-FILE` | `( addr u fam -- fileid ior )` | open the file with this name |
| `CREATE-FILE` | `( addr u fam -- fileid ior )` | the same, for a new file |
| `CLOSE-FILE` | `( fileid -- ior )` | close it. What you wrote is safe only then |
| `READ-LINE` | `( addr u fileid -- u2 f ior )` | read a line of at most u characters to addr; u2 came, f is no at the end of the file |
| `READ-FILE` | `( addr u fileid -- u2 ior )` | read u bytes; fewer came when the file ended |
| `WRITE-LINE` | `( addr u fileid -- ior )` | write a text and an end of line |
| `WRITE-FILE` | `( addr u fileid -- ior )` | write u bytes |
| `DELETE-FILE` | `( addr u -- ior )` | delete a file; 0 also when there was none |

- `W/O` replaces a file of that name without asking.
- `R/O` finds SEQ files and FORTH's own sources (USR).
- A name has at most 16 characters. At most 4 files are open at once.
- An `ior` is the drive's number: 62 no such file, 63 it exists, 72 disk full; 61 the file is not open, 70 no more files.
- Back at the prompt after an error, all files are closed.

Write two lines, then read them back:

```forth
VARIABLE F  CREATE BUF 80 ALLOT
: OK? ABORT" DISK" ;
: PUT ( ADDR U -- ) F @ WRITE-LINE OK? ;
: WRITE S" NOTES.TXT" W/O CREATE-FILE OK? F !
  S" BUY MILK" PUT S" CALL ADA" PUT F @ CLOSE-FILE OK? ;
: GET ( -- U F ) BUF 80 F @ READ-LINE OK? ;
: READ S" NOTES.TXT" R/O OPEN-FILE OK? F !
  BEGIN GET WHILE BUF SWAP TYPE CR REPEAT DROP F @ CLOSE-FILE OK? ;
WRITE READ
S" NOWHERE" R/O OPEN-FILE . DROP
```
```text
OK
OK
OK
OK
OK
OK
BUY MILK
CALL ADA
OK
62 OK
```

## Writing a program

Words typed at `OK` are gone when you leave. A program you want to keep is a **source**: numbered lines in the editor, saved on the disk.

### The two prompts

FORTH has two: `OK`, where lines are done at once, and `EDIT`, where a line that begins with a number is kept. F4 changes from one to the other.

```forth
EDIT
10 : SQUARE DUP * ;
20 : SHOW 5 1 DO I SQUARE . LOOP ;
30 SHOW
LIST
RUN
6 SQUARE .
```
```text
EDIT
10 : SQUARE DUP * ;
20 : SHOW 5 1 DO I SQUARE . LOOP ;
30 SHOW
EDIT
1 4 9 16 OK
36 OK
```

- `RUN` reads the source from the top, as if you typed it: definitions are made, other lines are done. Then you are at `OK` and can try each word by itself.
- `RUN` again begins afresh: what the last `RUN` defined is forgotten first. What you typed at `OK` before it stays.
- At `EDIT` a line **without** a number is done at once, as at `OK`. A line **with** a number at `OK` is just FORTH: a number, then words.
- Change a line: type it again, or `LIST` and go over it with the cursor. Delete it: its number alone. Nothing between two lines? `RENUM`.
- The line numbers are not part of the program. A mistake is told with its number: `?UNDEFINED WORD FOO IN 10`.

### The editor's words

| Word | Stack | Meaning |
| --- | --- | --- |
| `EDIT` | `( -- )` | to the `EDIT` prompt. `EDIT NAME` lists from the line where `: NAME` stands |
| `OK` | `( -- )` | to the `OK` prompt |
| `LIST` | `( -- )` | show the source. `LIST 10` a line; `LIST 10-50`, `LIST -50`, `LIST 30-` a part. SPACE pauses, RUN/STOP stops |
| `RUN` | `( -- )` | do the source. `RUN "NAME"` runs another program from the disk and comes back |
| `NEW` | `( -- )` | forget the source. Words stay |
| `RENUM` | `( -- )` | number the lines 10, 20, 30, ... |
| `LOAD` | `( -- )` | `LOAD NAME` or `LOAD "NAME"`: a source from the disk, `.FTH` added |
| `SAVE` | `( -- )` | `SAVE "NAME"`; `SAVE` alone: under the name it has. Asks before it replaces another file |
| `INCLUDE` | `( -- )` | `INCLUDE NAME`: do the lines of a file straight from the disk, the source in the editor untouched |
| `DIR` | `( -- )` | the FORTH sources on the disk; `DIR *` all files |
| `DRIVE` | `( -- )` | `DRIVE 9`: use drive 9 from now on, 8 to 30. The number comes **after** it |

`INCLUDE` is how a program is cut into parts, or uses words you keep in a file. It may stand in a source or in an included file, three deep.

<!-- file: TOOLS -->
```forth
: SQUARE DUP * ;
: CUBE DUP SQUARE * ;
```

```forth
INCLUDE TOOLS
3 CUBE .
```
```text
OK
27 OK
```

An error in it is told with the file and the line: `?UNDEFINED WORD FOO IN TOOLS.FTH 2`.

### Looking around

| Word | Stack | Meaning |
| --- | --- | --- |
| `WORDS` | `( -- )` | all words, the newest first |
| `VLIST` | `( -- )` | the same, its old name |
| `SEE` | `( -- )` | `SEE NAME`: how a word was made |
| `HELP` | `( -- )` | a page to remind you |

```forth
: SIGN ( N -- ) 0< IF ." MINUS" ELSE ." PLUS" THEN ;
SEE SIGN
SEE DUP
```
```text
OK
: SIGN 0< IF ." MINUS" ELSE ." PLUS" THEN ;
OK
CODE DUP
OK
```

`SEE` works it out from the machine code, so remarks are gone, and `WHILE` with `REPEAT` comes back as `IF` ... `AGAIN THEN`, which is the same. `CODE` is a word of FORTH's own.

### Keys

| Key | What it types |
| --- | --- |
| F1 | `RUN` |
| F2 | `DIR` |
| F3 | `LIST` |
| F4 | `EDIT`, or at the `EDIT` prompt `OK` |
| F5 | `LOAD "`, you add the name |
| F6 | `MAKE` |
| F7 (C128: HELP too) | `HELP` |
| F8 | `SAVE` |
| RUN/STOP | stops what is running: `?BREAK` |
| RUN/STOP + RESTORE | stops what RUN/STOP cannot; your words and the source stay. At the prompt: leave, asking first if the source is not saved |

The cursor keys work as in the [other languages' editor](EDITOR.md#keys).

### Starting and leaving

- `FORTH` from CLI, Bench or imon; `FORTH NAME` loads a source, `FORTH NAME /R` runs it too. On the C128's shell: `FORTH128`. From BASIC: `LOAD"FORTH.R64",8` and `RUN`.
- FORTH's sources end in `.FTH`; you need not type that. They are text files without line numbers.

| Word | Stack | Meaning |
| --- | --- | --- |
| `BYE` | `( -- )` | leave. `EXIT` and `QUIT` at the prompt do the same. Save first: they do not ask |

## Programs that run by themselves

Three words make a program you start from CLI, Bench or BASIC, without FORTH.

| Word | Stack | Meaning |
| --- | --- | --- |
| `MAKE` | `( -- )` | `MAKE NAME WORD`: a **small** program that does WORD and ends. Only what WORD needs is in it, from about 2,000 bytes |
| `TURNKEY` | `( -- )` | `TURNKEY NAME WORD`: a program with all of FORTH in it that does WORD; about 26,500 bytes |
| `SAVE-SYSTEM` | `( -- )` | `SAVE-SYSTEM NAME`: FORTH itself with all your words in it: it starts with them at the prompt |

```forth
: MAIN ." HELLO FROM FORTH" CR ;
MAKE HELLO MAIN
```
```text
OK
SAVING "HELLO" ON 8
...
OK
```

- `MAKE` alone takes the source's name and the newest word.
- **What MAKE cannot do**: words that need FORTH itself while the program runs: those that read its line or the dictionary or make words (`WORD`, `FIND`, `'`, `CREATE`, `,`, `ALLOT`, `FORGET`, `INCLUDE`, `WORDS` ...). It says which one and where: `?NEEDS THE INTERPRETER: , IN SQUARES`. Using them **when defining** is fine: `CREATE DAYS 31 , 28 ,` in the source is no problem. For the others there is `TURNKEY`.

## Error messages

A message begins with `?`. In `RUN` it ends with the line, `IN 20`; in `INCLUDE` with file and line, `IN TOOLS.FTH 2`. After it both stacks are empty and all files closed.

| Message | Means |
| --- | --- |
| UNDEFINED WORD x | not a word and not a number. A space missing? Defined further down? |
| STACK EMPTY | a word wanted more numbers than there were |
| STACK FULL | more than 48 |
| RETURN STACK FULL | a word that calls itself (`RECURSE`) without an end |
| COMPILE ONLY | this word works only between `:` and `;` |
| UNBALANCED | an `IF` without `THEN`, a `DO` without `LOOP`, or the wrong one |
| MISSING ; | the source ended in a definition |
| NAME MISSING | a name should follow: `:`, `VARIABLE`, `FORGET`, `LOAD` ... |
| DIVISION BY ZERO | |
| NOT A VALUE | `TO` with a name that `VALUE` did not make |
| NOT CREATED | `DOES>` when the newest word was not made by `CREATE` |
| PROTECTED | `FORGET` of one of FORTH's own words |
| OUT OF MEMORY | words and source fill it; see `FREE` |
| BREAK | RUN/STOP |
| your own text | from `ABORT"` |
| NO NAME | `SAVE` or `MAKE`, and the source has no name yet |
| NOT IN THE SOURCE | `EDIT NAME`: no line has `: NAME` |
| INCLUDES TOO DEEP | more than three files inside each other |
| NEEDS THE INTERPRETER: x IN y | see [MAKE](#programs-that-run-by-themselves) |
| NOT SAVED | `MAKE`, `TURNKEY`, `SAVE-SYSTEM`: the drive's message follows |
| NO SHELL | `RUN "NAME"` works only when CLI or Bench started FORTH |
| WORDS LOST, SOURCE LOST | the program run with `RUN "NAME"` needed that memory |
| NO DRIVE 9, 62,FILE NOT FOUND,00,00 | without a `?`: no such drive; the drive's own message |

## Limits

| | C64 | C128 |
| --- | --- | --- |
| words and source together | about 20,100 bytes | about 13,100 |
| a line you type | 88 characters | 88 |
| a name | 31 characters | 31 |
| numbers | -32768 to 32767 | the same |
| the stack | 48 numbers | 48 |
| the return stack | about 100 places: calls, loops (2 or more each) and `>R` | the same |
| `INCLUDE` inside each other | 3 | 3 |
| open files | 4 | 4 |

`RECURSE` watches the return stack: a word that calls itself without an end stops with `?RETURN STACK FULL`. `>R` in a loop is not watched, and crashes FORTH.

## The C64 and the C128

FORTH128 runs in C128 mode, in 40 or 80 columns, with the same 212 words. Different:

- less memory (see above);
- in 80 columns the columns go from 0 to 79, and `COLOR` sets the background only: that screen has no border;
- `SFX` is silent;
- `MAKE`, `TURNKEY` and `SAVE-SYSTEM` make C128 programs;
- the big demos CAVE, LANDER and LOGO are for the C64 only.

Sources are the same for both.

## What standard FORTH has more

Not here: numbers with a decimal point; double numbers beyond the [in-between ones](#large-in-between-results) (`D+`, `D.`, `2@`, `2VARIABLE`); `CASE` ... `ENDCASE`; `:NONAME`, `DEFER`; `EVALUATE`; `PAD`, `<# # #>`, `U.R`, `?`; `ROLL`, `WITHIN`, `ERASE`, `CMOVE`; `>NUMBER`, `PARSE`; words for comparing and searching texts; `BLOCK`; `REPOSITION-FILE`, `FILE-SIZE`; `CATCH` and `THROW`; `ASSEMBLER` and `CODE`; locals. Many are a line to make:

```forth
: WITHIN ( N LOW HIGH -- F ) OVER - >R - R> U< ;
: ? ( ADDR -- ) @ . ;
: ERASE ( ADDR U -- ) 0 FILL ;
5 1 10 WITHIN . 50 1 10 WITHIN .
```
```text
OK
OK
OK
-1 0 OK
```

`R/W` adds at the end of a file here; the standard reads and writes anywhere. The [table in LANGUAGES.md](../LANGUAGES.md) compares the languages.

## LOGO

`LOGO.R64` (C64 only) is a program written in this FORTH: a language of its own, made for drawing. A **turtle** sits in the middle of the picture and draws where it walks. You type after the `?` at the bottom.

```
FD 50                         forward 50 steps
RT 90                         turn right, 90 degrees
REPEAT 4 [FD 40 RT 90]        a square
REPEAT 36 [FD 60 RT 100]      a star
DRAW                          clean the picture, the turtle home
```

Start it from Bench, `LOGO` in CLI, or `LOAD"LOGO.R64",8` and `RUN`. `BYE` leaves.

### LOGO: drawing

- The middle is `0 0`, x goes right, y goes up; heading 0 is up, 90 right. The picture is 320 steps wide; 152 rows of it are seen above the text, all 200 with `FULLSCREEN`. Over one edge the turtle comes in at the other.
- Keys: **F1** text only, **F3** both, **F5** picture only. **CTRL + G** stops a drawing, **CTRL + W** makes it wait until the next key. **CRSR up** brings your last line back.

### LOGO: procedures

`TO` begins one; the editor opens. Type it, then press RUN/STOP (or CTRL + C) to define it. A name with a `:` in front is the value it was given.

```
TO SQUARE :SIZE
REPEAT 4 [FD :SIZE RT 90]
END

SQUARE 30
SQUARE 60
```

`OP` gives a value back, `STOP` just ends. A procedure may call itself:

```
TO FACT :N                    TO TREE :SIZE
IF :N < 2 [OP 1]              IF :SIZE < 5 [STOP]
OP :N * FACT :N - 1           FD :SIZE LT 25
END                           TREE :SIZE * 7 / 10 RT 50
                              TREE :SIZE * 7 / 10 LT 25
PRINT FACT 7                  BK :SIZE
5040                          END
```

`"NAME` is the word NAME itself, `:NAME` its value: `MAKE "X 10`, then `PRINT :X * 2` prints 20. A value typed by itself is shown: `7 / 2` answers `RESULT: 3`.

### LOGO: all its words

Short and long names are the same word. Numbers are whole, -32768 to 32767.

| Word | Example | What it does |
| --- | --- | --- |
| `FD`, `FORWARD` | `FD 50` | walk forward |
| `BK`, `BACK` | `BK 50` | walk back |
| `RT`, `RIGHT` | `RT 90` | turn right, in degrees |
| `LT`, `LEFT` | `LT 90` | turn left |
| `PU`, `PENUP` | `PU` | walk without drawing |
| `PD`, `PENDOWN` | `PD` | draw again |
| `PC`, `PENCOLOR` | `PC 2` | the pen's colour, 0 to 15; -1 rubs out |
| `BG`, `BACKGROUND` | `BG 6` | the picture's colour |
| `HOME` | `HOME` | to the middle, looking up |
| `SETXY` | `SETXY 50 (-20)` | to that place, up to 340 from the middle; draws when the pen is down |
| `SETX`, `SETY` | `SETX 50` | the same in one direction |
| `SETH`, `SETHEADING` | `SETH 90` | look that way |
| `XCOR`, `YCOR`, `HEADING` | `PRINT XCOR` | where it is, where it looks |
| `HT`, `HIDETURTLE` | `HT` | do not show the turtle; quicker |
| `ST`, `SHOWTURTLE` | `ST` | show it |
| `DRAW` | `DRAW` | a clean picture, the turtle home |
| `CS`, `CLEARSCREEN` | `CS` | a clean picture, the turtle stays |
| `ND`, `NODRAW` | `ND` | away with the picture, text only |
| `TS`, `TEXTSCREEN` | `TS` | as F1: text |
| `SS`, `SPLITSCREEN` | `SS` | as F3: both |
| `FS`, `FULLSCREEN` | `FS` | as F5: the picture |
| `CT`, `CLEARTEXT` | `CT` | clear the text |
| `REPEAT` | `REPEAT 4 [FD 40 RT 90]` | do the list so many times; lists up to 8 deep |
| `IF` `THEN` `ELSE` | `IF :X < 5 THEN PR "SMALL ELSE PR "BIG` | decide. `IF :X < 5 [STOP]` too; a second list needs the word `ELSE` |
| `TEST` | `TEST :X = 10` | decide now, use it later: |
| `IFT`, `IFTRUE` | `IFT PR "YES` | when the last `TEST` was true |
| `IFF`, `IFFALSE` | `IFF PR "NO` | when it was false |
| `+` `-` `*` `/` | `3 + 4 * 2` | arithmetic, `*` and `/` first; brackets `( )` |
| `<` `>` `=` | `:X = 5` | compare; `=` also compares words |
| `REMAINDER` | `REMAINDER 7 2` | what is left over: 1 |
| `QUOTIENT` | `QUOTIENT 7 2` | as `/`: 3 |
| `RANDOM` | `RANDOM 6` | 0 to 5 |
| `NOT` | `NOT :X = 5` | the opposite |
| `AND`, `ALLOF` | `ALLOF :X > 1 :X < 9` | both true? |
| `OR`, `ANYOF` | `ANYOF :X < 1 :X > 9` | one of them true? |
| `MAKE` | `MAKE "X 10` | give a name a value |
| `THING` | `THING "X` | the value, as `:X` |
| `PR`, `PRINT` | `PR [HELLO THERE]` | print and a new line. In brackets several things: `(PRINT "A 5 "B)` |
| `PRINT1` | `PRINT1 "A` | print, no new line |
| `RC`, `READCHARACTER` | `MAKE "K RC` | wait for a key |
| `RC?` | `IF RC? [MAKE "K RC]` | is there one? |
| `CHAR`, `ASCII` | `CHAR 65`, `ASCII "A` | from a code to a character and back |
| `JOYSTICK` | `JOYSTICK 1` | where it points: 0 up, then clockwise to 7; -1 nowhere. 0 is the joystick in port 1, 1 the one in **port 2** |
| `JOYBUTTON` | `JOYBUTTON 1` | its button, numbered the same |
| `WAIT` | `WAIT 60` | wait, 60 is a second |
| `TO` `END` | `TO SQUARE :SIZE` | define a procedure |
| `OP`, `OUTPUT` | `OP :N * 2` | end the procedure and give this back |
| `STOP` | `STOP` | end the procedure |
| `ED`, `EDIT` | `ED "SQUARE`, `ED ALL` | change it in the editor |
| `PO`, `PRINTOUT` | `PO "SQUARE`, `PO ALL` | show it |
| `POTS` | `POTS` | the first lines of all procedures |
| `ER`, `ERASE` | `ERASE "SQUARE`, `ERASE ALL` | forget it |
| `SAVE` | `SAVE "MINE` | all procedures and names to the disk, as MINE.LGO. Names up to 12 characters; an old file is replaced |
| `READ`, `LOAD` | `READ "MINE` | back from the disk, added to what is there |
| `HELP` | `HELP` | all words |
| `BYE` | `BYE` | leave |
| `;` | `FD 50 ; A REMARK` | the rest of the line is a remark |

`READ "DEMOS` brings ready drawings: `SQUARE`, `STAR`, `SPIRAL`, `PETAL`, `FLOWER`, `TREE`, `SIDE`, `SNOWFLAKE`, `SKY`, `SHOW`; `DEMO` shows them all.

### LOGO: the editor

`TO`, `ED`. Typing puts characters in; RETURN begins a new line.

| Key | What it does |
| --- | --- |
| RUN/STOP, CTRL + C | done: define what is there |
| CTRL + G | leave, change nothing |
| CRSR keys; ← and ↑; CTRL + P, CTRL + N | move; a line up, a line down |
| CTRL + A, CTRL + L | to the beginning, the end of the line |
| CTRL + F, CTRL + B | a page on, a page back |
| HOME | the cursor's line to the middle of the screen |
| CTRL + O | open a line here |
| DEL | delete the character before the cursor |
| CTRL + D | delete the one under it |
| CTRL + K | delete the rest of the line |

They work in the line you type after `?` too, as far as they make sense there; SHIFT + CLR empties the line and the text.

### LOGO: messages

After an error in a procedure a second line says where: `AT LEVEL 1 OF SQUARE`.

| Message | Means |
| --- | --- |
| THERE IS NO PROCEDURE NAMED x | not a word of LOGO, and not one of yours |
| THERE IS NO NAME x | `:X` without a `MAKE "X` before |
| x NEEDS MORE INPUTS | `FD` without a number |
| x NEEDS SOMETHING BEFORE IT | `+ 5` |
| x DOESN'T LIKE y AS INPUT | the wrong kind, or too far: `SETXY 400 0` |
| x DIDN'T OUTPUT | a value was needed, and the procedure gave none back |
| YOU DON'T SAY WHAT TO DO WITH x | a value stands alone in a procedure |
| x SHOULD BE USED ONLY INSIDE A PROCEDURE | `STOP`, `OUTPUT` |
| x IS A LOGO PRIMITIVE | that name is taken |
| WHICH PROCEDURE?, NOT IN A PROCEDURE | `PO`, `ED` or `ERASE` without a name; a line that is in no procedure |
| TO GOES FIRST ON ITS LINE, END LAST | in the editor |
| NUMBER TOO LARGE OR TOO SMALL, CAN'T DIVIDE BY ZERO | |
| PROCEDURE NESTING TOO DEEP | it calls itself too often, about 35 deep: no end to it? |
| NO STORAGE LEFT! | memory full |
| THIS LINE IS TOO LONG, TOO MANY [ | more than 8 `[` inside each other |
| ] WITHOUT [, ) WITHOUT (, MISSING ) AFTER ( | |
| THE DISK SAYS NO TO x | no such file, disk full |
| STOPPED! | CTRL + G or RUN/STOP |

Not in it: decimals, lists and words taken apart, `LOCAL`, `TOWARDS`, sprites, music.

## The programs on the disk

In FORTH's folder, to run, read and change: `LOAD HELLO`, `RUN`, `LIST`.

| For | Programs |
| --- | --- |
| a start | HELLO, TABLES, PRIMES, FIZZBUZZ, BASES, BOX, DICE |
| algorithms | HANOI, SORT, LIFE, MANDEL, RPN (a calculator) |
| the machine | JUKEBOX (sound), SKETCH (painting with mouse, joystick or keys), NOTES (files) |
| large, C64 only | CAVE (an adventure), LANDER (a moon lander), LOGO |

## Index of all words

All 212, in the order of their characters, signs first.

| | |
| --- | --- |
| **Signs** | [`!`](#variables-constants-values) · [`'`](#leaving-a-word) · [`(`](#remarks) · [`*`](#arithmetic) · [`*/`](#large-in-between-results) · [`*/MOD`](#large-in-between-results) · [`+`](#arithmetic) · [`+!`](#variables-constants-values) · [`+LOOP`](#counted-loops) · [`,`](#memory) · [`-`](#arithmetic) · [`-ROT`](#moving-things-on-the-stack) · [`.`](#printing) · [`."`](#printing) · [`.(`](#printing) · [`.R`](#printing) · [`.S`](#moving-things-on-the-stack) · [`/`](#arithmetic) · [`/MOD`](#arithmetic) · [`:`](#making-words) · [`;`](#making-words) · [`<`](#comparing) · [`<>`](#comparing) · [`=`](#comparing) · [`>`](#comparing) · [`>BODY`](#words-that-make-words) · [`>R`](#moving-things-on-the-stack) · [`?DO`](#counted-loops) · [`?DUP`](#moving-things-on-the-stack) · [`@`](#variables-constants-values) · [`[`](#making-words) · [`[']`](#leaving-a-word) · [`[CHAR]`](#texts) · [`\`](#remarks) · [`]`](#making-words) |
| **0-2** | [`0<`](#comparing) · [`0<>`](#comparing) · [`0=`](#comparing) · [`0>`](#comparing) · [`1+`](#arithmetic) · [`1-`](#arithmetic) · [`2*`](#arithmetic) · [`2/`](#arithmetic) · [`2DROP`](#moving-things-on-the-stack) · [`2DUP`](#moving-things-on-the-stack) · [`2OVER`](#moving-things-on-the-stack) · [`2SWAP`](#moving-things-on-the-stack) |
| **A** | [`ABORT`](#leaving-a-word) · [`ABORT"`](#leaving-a-word) · [`ABS`](#arithmetic) · [`ACCEPT`](#keys-and-typed-lines) · [`AGAIN`](#other-loops) · [`ALLOT`](#memory) · [`AND`](#bits) · [`AT-XY`](#the-screen) · [`AT-XY?`](#the-screen) |
| **B** | [`BASE`](#number-bases) · [`BEGIN`](#other-loops) · [`BIN`](#files) · [`BL`](#printing) · [`BYE`](#starting-and-leaving) |
| **C** | [`C!`](#memory) · [`C,`](#memory) · [`C@`](#memory) · [`CELL+`](#memory) · [`CELLS`](#memory) · [`CHAR`](#texts) · [`CHAR+`](#memory) · [`CHARS`](#memory) · [`CLOSE-FILE`](#files) · [`CLS`](#the-screen) · [`COLOR`](#the-screen) · [`COLOR?`](#the-screen) · [`CONSTANT`](#variables-constants-values) · [`COUNT`](#texts) · [`CR`](#printing) · [`CREATE`](#words-that-make-words) · [`CREATE-FILE`](#files) |
| **D** | [`DECIMAL`](#number-bases) · [`DELETE-FILE`](#files) · [`DEPTH`](#moving-things-on-the-stack) · [`DIR`](#the-editors-words) · [`DO`](#counted-loops) · [`DOES>`](#words-that-make-words) · [`DOS"`](#time-chance-and-the-machine) · [`DRIVE`](#the-editors-words) · [`DROP`](#moving-things-on-the-stack) · [`DS`](#time-chance-and-the-machine) · [`DUP`](#moving-things-on-the-stack) |
| **E** | [`EDIT`](#the-editors-words) · [`ELSE`](#deciding) · [`EMIT`](#printing) · [`EXECUTE`](#leaving-a-word) · [`EXIT`](#leaving-a-word) |
| **F** | [`FALSE`](#comparing) · [`FILL`](#memory) · [`FIND`](#texts) · [`FM/MOD`](#large-in-between-results) · [`FORGET`](#making-words) · [`FREE`](#memory) |
| **G** | [`GETKEY?`](#keys-and-typed-lines) |
| **H** | [`HELP`](#looking-around) · [`HERE`](#memory) · [`HEX`](#number-bases) |
| **I** | [`I`](#counted-loops) · [`IF`](#deciding) · [`IMMEDIATE`](#making-words) · [`INCLUDE`](#the-editors-words) · [`INK`](#the-screen) · [`INK?`](#the-screen) · [`INVERT`](#bits) |
| **J** | [`J`](#counted-loops) · [`JOY`](#joystick-and-mouse) |
| **K** | [`K-F1`](#keys-and-typed-lines) · [`K-F2`](#keys-and-typed-lines) · [`K-F3`](#keys-and-typed-lines) · [`K-F4`](#keys-and-typed-lines) · [`K-F5`](#keys-and-typed-lines) · [`K-F6`](#keys-and-typed-lines) · [`K-F7`](#keys-and-typed-lines) · [`K-F8`](#keys-and-typed-lines) · [`KEY`](#keys-and-typed-lines) · [`KEY?`](#keys-and-typed-lines) |
| **L** | [`LEAVE`](#counted-loops) · [`LIST`](#the-editors-words) · [`LITERAL`](#making-words) · [`LOAD`](#the-editors-words) · [`LOOP`](#counted-loops) · [`LSHIFT`](#bits) |
| **M** | [`M*`](#large-in-between-results) · [`MAKE`](#programs-that-run-by-themselves) · [`MAX`](#arithmetic) · [`MIN`](#arithmetic) · [`MOD`](#arithmetic) · [`MOUSE`](#joystick-and-mouse) · [`MOVE`](#memory) · [`MS`](#time-chance-and-the-machine) |
| **N** | [`NEGATE`](#arithmetic) · [`NEW`](#the-editors-words) · [`NIP`](#moving-things-on-the-stack) · [`NOTE`](#sound) |
| **O** | [`OK`](#the-editors-words) · [`OPEN-FILE`](#files) · [`OR`](#bits) · [`OVER`](#moving-things-on-the-stack) |
| **P** | [`PAGE`](#the-screen) · [`PICK`](#moving-things-on-the-stack) · [`PLOT`](#the-screen) · [`POSTPONE`](#making-words) |
| **Q** | [`QUIET`](#sound) · [`QUIT`](#leaving-a-word) |
| **R** | [`R/O`](#files) · [`R/W`](#files) · [`R>`](#moving-things-on-the-stack) · [`R@`](#moving-things-on-the-stack) · [`RANDOM`](#time-chance-and-the-machine) · [`READ-FILE`](#files) · [`READ-LINE`](#files) · [`RECURSE`](#leaving-a-word) · [`REFILL`](#keys-and-typed-lines) · [`RENUM`](#the-editors-words) · [`REPEAT`](#other-loops) · [`REVERS`](#the-screen) · [`ROT`](#moving-things-on-the-stack) · [`RSHIFT`](#bits) · [`RUN`](#the-editors-words) |
| **S** | [`S"`](#texts) · [`S>D`](#large-in-between-results) · [`SAVE`](#the-editors-words) · [`SAVE-SYSTEM`](#programs-that-run-by-themselves) · [`SCREEN@`](#the-screen) · [`SEE`](#looking-around) · [`SFX`](#sound) · [`SFX-TABLE`](#sound) · [`SM/REM`](#large-in-between-results) · [`SOUND`](#sound) · [`SPACE`](#printing) · [`SPACES`](#printing) · [`STATE`](#making-words) · [`SWAP`](#moving-things-on-the-stack) · [`SYS`](#time-chance-and-the-machine) |
| **T** | [`TEXT`](#the-screen) · [`THEN`](#deciding) · [`TICKS`](#time-chance-and-the-machine) · [`TIME&DATE`](#time-chance-and-the-machine) · [`TO`](#variables-constants-values) · [`TRUE`](#comparing) · [`TUCK`](#moving-things-on-the-stack) · [`TURBO`](#time-chance-and-the-machine) · [`TURBO?`](#time-chance-and-the-machine) · [`TURNKEY`](#programs-that-run-by-themselves) · [`TYPE`](#printing) |
| **U** | [`U.`](#printing) · [`U<`](#comparing) · [`U>`](#comparing) · [`UM*`](#large-in-between-results) · [`UM/MOD`](#large-in-between-results) · [`UNLOOP`](#counted-loops) · [`UNTIL`](#other-loops) |
| **V** | [`VALUE`](#variables-constants-values) · [`VARIABLE`](#variables-constants-values) · [`VLIST`](#looking-around) · [`VOICE`](#sound) · [`VOLUME`](#sound) |
| **W** | [`W/O`](#files) · [`WAVE`](#sound) · [`WHILE`](#other-loops) · [`WORD`](#texts) · [`WORDS`](#looking-around) · [`WRITE-FILE`](#files) · [`WRITE-LINE`](#files) |
| **X** | [`XOR`](#bits) |
