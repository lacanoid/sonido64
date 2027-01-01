# run64 APL

run64 APL is a small APL for the C64, part of run64. APL ("A Programming Language") was invented by Kenneth Iverson in the 1960s. It has its own symbols, one for each thing it can do: `⍳` counts, `⍴` shapes, `⌽` turns around. A whole list of numbers can be added, multiplied or sorted at once, with no loops.

You type an expression, press RETURN, and the C64 shows the answer.

```
      2+3
5
      ⍳10
1 2 3 4 5 6 7 8 9 10
      +/⍳10
55
```

## Starting

The disk starts Bench, run64's desktop: `LOAD"*",8,1` and `RUN`. Choose APL and press RETURN, or a .APL file to open it in APL. The manuals open in READ. For the command line, open SYSTEM and choose IMON, then type `APL`.

- In imon or CLI: `APL`
- With a workspace: `APL TABLES` (loads TABLES.APL), `APL TABLES /R` (and runs it)
- From BASIC: `LOAD"APL.R64",8` and `RUN`

The screen changes to APL's own letters. Under APL's name is the room for your names' values, `3310 WORKSPACE BYTES FREE`; `)CLEAR` shows it again. The C64 waits with the cursor six spaces in, as APL always did. `)EXIT` (or `)OFF`) goes back to the shell (or BASIC), and the C64's own letters come back.

## The keys

The symbols are on the letter keys. Hold SHIFT for most of them, and C= for a few more. `)KEYS` shows this table on the screen too.

| SHIFT + | gives | means |
|---|---|---|
| A | ⍺ | alpha: the left argument in a function |
| B | ⋄ | diamond: the next statement |
| C | ⍝ | lamp: a comment follows |
| D | ⌊ | floor, smaller of |
| E | ∊ | member of |
| F | ⍕ | format: a number as text |
| G | ∇ | del: this function again |
| H | ⍉ | transpose |
| I | ⍳ | iota: count, index of |
| J | ∘ | jot: for the outer product ∘. |
| K | ⍞ | quote-quad: type text |
| L | ⎕ | quad: type a number, or show |
| M | \| | absolute value, remainder |
| N | ¯ | high minus: a negative number, ¯3 |
| O | ○ | times pi |
| P | ⌽ | reverse, rotate |
| Q | ≠ | not equal |
| R | ⍴ | rho: shape, reshape |
| S | ⌈ | ceiling, bigger of |
| T | ~ | not, without |
| U | ↓ | drop |
| V | ÷ | divide |
| W | ⍵ | omega: the right argument in a function |
| X | × | times |
| Y | ↑ | take, first |
| Z | ⍬ | zilde: the empty list |

| C= + | gives | means |
|---|---|---|
| A | ∧ | and |
| R | ∨ | or |
| L | ≤ | less or equal |
| G | ≥ | greater or equal |
| U | ⍋ | grade up: the order for sorting |
| D | ⍒ | grade down |
| E | ⍎ | execute: run text |
| B | { | a function starts |
| N | } | a function ends |

And three keys of the C64 itself: `←` (top left) puts a value in a name, `£` is `\` (scan), and `↑` is take, as SHIFT + Y is.

## Reading APL: right to left

APL works from right to left. `2×3+4` is 14: first `3+4`, then `2×7`. There is no "times before plus". Use brackets when you want another order: `(2×3)+4` is 10.

Most symbols have two meanings. With something on both sides, `5-2`, it is minus. With something only on the right, `-2`, it is negate. `⍳5` counts to 5, and `3 5 7⍳5` says where 5 is: 2.

Negative numbers are written with the high minus, `¯3`, so that `¯3` is a number and `-3` is "negate 3".

## Lists and tables

Numbers side by side make a list. Arithmetic works on every number in it at once:

```
      1 2 3×10
10 20 30
      2*⍳8
2 4 8 16 32 64 128 256
```

`⍴` makes tables, and tells their shape:

```
      T←3 4⍴⍳12
      T
1  2  3  4
5  6  7  8
9 10 11 12
      ⍴T
3 4
      +/T
10 26 42
```

Text goes in quotes. A quote inside text is written twice: `'IT''S'`.

```
      ⌽'HELLO'
OLLEH
      ⍴'HELLO'
5
```

## Names

`←` gives a value a name. The answer is not shown then:

```
      PRICES←3 5 2
      +/PRICES
10
```

Names are letters and digits, starting with a letter, up to 15 characters. `)VARS` lists your names, `)ERASE PRICES` forgets one.

`X[2]` is the second element, `T[2;3]` row 2 column 3, `T[2;]` the whole of row 2, and `X[3 1]` two elements at once.

## The symbols

With one argument (on the right) and with two:

| symbol | one: `f B` | two: `A f B` |
|---|---|---|
| `+` | the same | plus |
| `-` | negate | minus |
| `×` | sign: ¯1, 0 or 1 | times |
| `÷` | 1 divided by | divide |
| `⌈` `⌊` | round up, down | bigger, smaller of |
| `\|` | absolute value | remainder: `3\|10` is 1 |
| `*` | | power: `2*10` |
| `!` | factorial: `!5` is 120 | |
| `?` | a random number: `?6` | `5?50`: 5 different random numbers |
| `○` | times pi | |
| `= ≠ < ≤ > ≥` | | compare: 1 is true, 0 false |
| `∧ ∨ ~` | `~` not | and, or; `A~B`: A without B |
| `⍳` | count: `⍳5` | where: `A⍳B` |
| `⍴` | shape | reshape: `2 3⍴⍳6` |
| `,` | all in one list | join: `1 2,3` |
| `⌽` | reverse | rotate: `1⌽1 2 3` |
| `⍉` | transpose | |
| `↑` `↓` | first | take, drop: `2↑⍳5` |
| `∊` | | member: `3∊1 2 3` is 1 |
| `⍋` `⍒` | the order to sort, up or down: `X[⍋X]` sorts X | |
| `⍕` | a number as text | |
| `⍎` | run text: `⍎'2+3'` | |
| `A/B` | | compress: `1 0 1/7 8 9` is 7 9; `3/5` is 5 5 5 |

And the operators, which make new functions out of the others:

- `f/` reduce: `+/1 2 3` is `1+2+3`, `×/` multiplies them all, `⌈/` finds the biggest
- `f\` scan: `+\1 2 3` is 1 3 6, the running totals
- `∘.f` outer product: `(⍳5)∘.×⍳5` is the 5 times table
- `f.g` inner product: `+.×` is matrix multiplication

## Your own functions

A function goes in braces. Inside it, `⍵` is the argument on the right and `⍺` the one on the left:

```
      SQUARE←{⍵×⍵}
      SQUARE 1 2 3
1 4 9
      AVG←{(+/⍵)÷⍴⍵}
      AVG 3 4 8
5
      PLUS←{⍺+⍵}
      2 PLUS 3
5
```

`⋄` separates statements. A statement `TEST: VALUE` is a guard: when TEST is 1 the function's answer is VALUE; when it is 0 the function goes on to the next statement. `∇` is the function itself, so a function can call itself:

```
      FACT←{⍵≤1:1 ⋄ ⍵×∇ ⍵-1}
      FACT 10
3628800
```

That is how APL repeats things. A function whose last step calls a function again (`∇ ⍵-1`, or another function's name) does not use up memory, so it can go round as many times as you like:

```
      COUNTDOWN←{⍵=0:'LIFT OFF!' ⋄ ⎕←⍵ ⋄ ∇ ⍵-1}
```

Names given values inside a function belong to it, and are gone when it ends.

## Talking to the user

- `⎕←X` shows X, also inside a function.
- `⎕` on its own waits for the user to type a number (or any expression): `N←⎕`
- `⍞` waits for a line of text: `NAME←⍞`

## Fun with the C64

These are system functions: `⎕` and a name.

- `⎕CLS`: clear the screen
- `⎕COLOR 0 6`: the border and the screen colour (0 black, 1 white, 2 red, 5 green, 6 blue, 7 yellow)
- `⎕INK 7`: the colour of the text
- `⎕LOCATE 10 5`: where the next text goes, row and column
- `⎕PLOT X Y CH C`: a character (a screen code: 81 a ball, 160 a block, 42 a star) at column X, row Y, in colour C
- `X Y ⎕PLOT M` or `X Y C ⎕PLOT M`: many at once, straight onto the screen, much faster than `⎕←`: M a list of screen codes (one row), a table (its rows down) or text (`1 22 ⎕PLOT 'HELLO'`), from column X, row Y, in colour C (or the ink); what falls off the screen is left out
- `⎕SOUND 440 30`: a note, its pitch and its length (30 is half a second)
- `⎕WAIT 60`: wait, in sixtieths of a second
- `⎕KEY`: the key pressed now, 0 if none
- `⎕JOY 2`: the joystick in port 2: 1 up, 2 down, 4 left, 8 right, 16 fire
- `⎕PEEK 53280` and `⎕POKE 53280 0`: read and write memory
- `⎕TI`: the time since APL started, in sixtieths of a second (BASIC's `TI`): `T←⎕TI`, then later `⎕TI-T`

- `⎕GETKEY`: waits for a key, and gives its code
- `⎕POS`: where the cursor is, row and column; `⎕SCREEN X Y`: the screen code and the colour at column X, row Y
- `⎕COLORS`: the border's, the screen's and the text's colours
- `⎕RVS 1`: reversed text, to the end of the line
- `⎕VOICE 2`, `⎕WAVE 32`, `⎕VOLUME 9`: the next `⎕SOUND`'s voice (1-3), waveform (16 triangle, 32 saw, 64 pulse, 128 noise) and loudness (0-15)
- `⎕TS`: the clock, hours minutes seconds; `⎕CLOCK 13 45 0` sets it
- `⎕WA`: the workspace's bytes free
- `⎕SYS 65517 0 0 0`: calls a machine code routine with A X Y, and gives A X Y and the flags back

Use `,` to give them numbers worked out: `⎕SOUND (200+?800),10`.

## Files

A file is read or written whole, as text on the disk (a SEQ file):

```
      'SCORES' ⎕FWRITE 10 7 3
      ⍎⎕FREAD 'SCORES'
10 7 3
```

- `'NAME' ⎕FWRITE X` writes X as APL shows it (a table: a line a row), over the old file
- `⎕FREAD 'NAME'` gives the file's text (its lines with RETURN between); `⍎` turns numbers back into numbers (up to 255 characters)
- `⎕DS`: the drive's answer to the last of them, 0 when all went well (62: no such file; then `⎕FREAD` gives empty text); `⎕DM` the drive's whole message; `⎕ST` the status (64: the end of the file)
- `⎕DOS 'S0:SCORES'`: a command for the drive (here: delete SCORES), and its answer's number


## Workspaces

Your names and functions are your workspace.

- `)SAVE GAME`: saves them as GAME.APL, a text file (txed64 opens it too)
- `)LOAD GAME`: forgets the old ones and loads GAME.APL (`LOADING...` while it reads)
- `)SAVE` alone: saves again to the file last loaded or saved, on its drive
- `)WSID`: shows that name; `)WSID GAME` changes it
- `)CLEAR`: forget everything (the name too); `)CLEAR GAME`: start a new workspace called GAME
- `)VARS` and `)FNS`: list your names and your functions
- `)LIST`: every name as `NAME←VALUE` lines, as )SAVE writes them; `)LIST FACT`: that one. A function's name alone shows it too: `FACT` prints `FACT←{⍵≤1:1 ⋄ ⍵×∇ ⍵-1}`
- To change a function, move the cursor up onto its line, edit it and press RETURN: the new definition is taken. A line of up to 80 characters (two rows on 40 columns) can be edited so; a longer one is shown but must be typed again
- On the top row, CRSR up shows the name listed before the first one on the screen; on the bottom row, CRSR down the one after the last. So you can walk through all your names and edit any of them without typing `)LIST` again. After the last name, CRSR down gives you empty rows to type in
- C= + CRSR down: an empty row below everything on the screen. C= + CRSR right: jump to the end of the line the cursor is on. HOME: back to where you were typing; C= + HOME: the top left
- `)DIR`: your APL files on the disk (`)DIR *`: every file); `)DRIVE 9`: use drive 9
- `)RUN`: run `⎕LX`; `)RUN NAME`: run the program NAME, then come back with the workspace
- `)EXIT` (or `)QUIT`, `)OFF`): leave

**Keys**: F1 `)RUN`, F3 `)FNS`, F5 `)LOAD `, F7 `)HELP` (the C128's HELP key too), F8 `)SAVE` (the workspace's file, at once), F2 `)DIR`, F4 `)VARS`, F6 `)MAKE ` (the line under the banner shows the first five).

**RUN/STOP + RESTORE**: stops a running line or function and comes back to the session, the workspace kept; at the prompt it leaves; a workspace not saved is asked about first: Y saves it, N leaves, RUN/STOP stays. )OFF does not ask. RESTORE alone does nothing.

If the workspace has a name `⎕LX` (latent expression) holding text, )LOAD runs that text at the end (but not when Bench's OPEN loads it: RUN, or RETURN, does). So `⎕LX←'PLAY TUNE'` makes a workspace start by itself.

`)MAKE GAME` saves a program that runs by itself, without run64 APL: it runs `⎕LX` and ends. It is a normal program: run it from the shell, Minibench, or `LOAD"GAME",8` and `RUN`.

## When something goes wrong

APL says what went wrong and waits for the next line:

- `SYNTAX ERROR`: it cannot read the line (a bracket missing?)
- `VALUE ERROR`: a name without a value
- `DOMAIN ERROR`: it cannot do that with these values, like `1÷0` or `'A'+1`
- `LENGTH ERROR`: the lists are not the same length: `1 2+1 2 3`
- `RANK ERROR`: a table where a list should be
- `INDEX ERROR`: `X[9]` when X has 5 elements
- `WS FULL`: the memory is full: lists too big, or a function that called itself too often (about 30 times) without the call as the last step
- `DEPTH ERROR`: brackets too deep in each other

## Try these

The workspaces on the disk run when they are loaded:

- `)LOAD HELLO`: a greeting. Change the text in ⎕LX.
- `)LOAD TABLES`: the times table, made by `(⍳9)∘.×⍳9`. Make it go to 12.
- `)LOAD PRIMES`: the prime numbers to 20. Try `PRIMES 25`.
- `)LOAD STATS`: the average, the biggest, the smallest, the data sorted.
- `)LOAD BARS`: a bar chart of stars. Try `BARS 1 2 3 4 5`.
- `)LOAD DICE`: 60 dice thrown and counted, as bars. Is 6 the luckiest?
- `)LOAD FACT`: factorials and Fibonacci numbers, by recursion.
- `)LOAD WORDS`: playing with text: reverse, sort, count the L's.
- `)LOAD GUESS`: guess the computer's number from 1 to 100.
- `)LOAD MUSIC`: plays Twinkle, Twinkle, Little Star. Change TUNE: 262 is C, 294 D, 330 E, 349 F, 392 G, 440 A, 494 B, 523 the next C.
- `)LOAD STARS`: stars and sounds, until you press a key.
- `)LOAD LIFE`: the Game of Life, a glider and an R-pentomino on a 20 by 38 board whose edges join, for 200 generations. Each step is one line, `NEXT←{⍵ {3=⍵-⍺×4=⍵} H H ⍵}`: H adds each cell's row neighbours, then (turned with ⍉) its column ones, so `H H ⍵` is the 3 by 3 sum. A cell lives with a sum of 3, or 4 if it was alive. Put your own shapes with PUT: rows on the left, columns on the right. T tweaks the board (`TWEAK`: the 6 cells of E flipped, E rotated to a random place first).
- `)LOAD LIFESND`: Life in sight and sound: each generation plays a note, higher when more cells live, on a pentatonic scale so that it always sounds right. T tweaks the board, as in LIFE.
- `)LOAD HISCORE`: throws 10 dice and keeps the five best throws in the file HISCORES. `FORGET 0` deletes it.

## What it cannot do

This is a toy: no `⌿ ⍀ ⊂ ⊃ ¨ ⍣`, no nested arrays, no logarithms or trigonometry, no assigning into `X[I]←`, at most two dimensions, and numbers with up to 9 digits and 4 decimals after a division. Lines in a function are separated with `⋄`, and a function fits on one line.
