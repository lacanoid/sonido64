# SNOBOL

A language for text: you describe what a piece of text looks like, a pattern, and SNOBOL finds it, takes it apart or replaces it.

```
X = 'ABRACADABRA'
X 'CAD' = '-'
OUTPUT = X
ABRA-ABRA
```

A line without a number is done at once. With a number it is kept, for `RUN`:

```
10  LINE = 'NAME: ADA'
20  LINE BREAK(':') . KEY ': ' REM . VALUE :F(BAD)
30  OUTPUT = VALUE :(END)
40 BAD OUTPUT = 'NO : IN IT'
50 END
```

After the number and one blank comes the first column: a word there is a label, so a line without a label has two blanks.

## Commands

- `RUN`, `LIST`, `LIST 10-50`, `NEW`, `RENUM`.
- `NAMES`: the lines with a label; `LIST LOOP`: from LOOP on; CTRL + G: to the label under the cursor, again: back.
- `AUTO`, `AUTO 100`: the next number after each line (RETURN alone ends it). `ZEROS`: `00100`. `NUMBERS`: files with the numbers in them.
- `LOAD"F"`, `SAVE"F"`, `SAVE`, `DIR`, `DIR *`, `DRIVE 9`: files, `.SNO`.
- `RUN"P"` runs another program, then comes back here; `RUN"P" STORY` gives it STORY as its arguments.
- `HELP`, `EXIT`.

F1 RUN, F3 LIST, F5 LOAD, F7 HELP, F2 DIR, F4 DIR *, F8 SAVE. RUN/STOP stops a program; if that does not help, RUN/STOP + RESTORE. HOME puts the cursor back where you were typing, C= + HOME at the top left.

After a run or an error the variables are still there: `OUTPUT = N` shows how far it got. Changing the program clears them; with a big program or much data `NAMES`, `DIR`, `RENUM`, `AUTO`, `ZEROS`, `NUMBERS` and CTRL + G do so too (not in SNOBOL128).

On a C128 in its own mode: `SNOBOL128`, the same language, in 40 or 80 columns. There a program and its source do not share the memory: 13,825 bytes for each.

## A statement

`LABEL SUBJECT PATTERN = NEW :S(YES)F(NO)`, each part may be left out.

- `X = 'CAT'`: X is CAT now.
- `X 'A'`: is there an A in X?
- `X 'A' = 'U'`: the first A in X becomes a U. `X 'A' =` takes it out.
- A statement **succeeds or fails**. `:S(L)` goes on at L if it succeeded, `:F(L)` if it failed, `:(L)` always. `:(END)` ends. At the prompt a failure prints `FAILED`.
- `:($X)`: the label whose name is in X.
- `*` in the first column: a note. `+` there: the line before goes on. `;` between two statements on a line.
- Names: letters, digits, `.`, `_`, up to 24; small and capital letters are the same. A variable not used before is an empty text.

## Values

- Texts, in `'...'` or `"..."`; numbers from -8388608 to 8388607. A text of digits is a number where one is needed, and the other way round. An empty text counts as 0.
- `A B`, a blank between: joined. `+ - * / **`: with blanks on both sides or on none. `*` is done before `/`: `12 / 2 * 3` is 2.
- `$X`: the variable whose name is in X. `.X`: the name of X itself.
- **Tables**: `T = TABLE()`, `T<'ANN'> = 5`. A number and a text are different keys. `[` and `]` work too.
- **Arrays**: `A = ARRAY(10)`, `A<3>`; `ARRAY('3,4')`, `A<2,4>`; `ARRAY(10,'X')` fills it. Outside it, the statement fails.
- `A = CONVERT(T,'ARRAY')`: a table's keys `A<I,1>` and values `A<I,2>`, in the order they came.

## Patterns

A text is a pattern: itself. Then:

- `LEN(3)`: any 3 characters.
- `ANY('AEIOU')`, `NOTANY('AEIOU')`: one that is, is not, one of these.
- `SPAN('0123456789')`: as many of these as there are, at least one.
- `BREAK(',')`: all up to one of these, perhaps nothing.
- `REM`: all the rest.
- `POS(0)`, `RPOS(0)`: only here, counted from the start, from the end.
- `TAB(5)`, `RTAB(1)`: all up to here, counted from the start, from the end.
- `P Q`: P, then Q. P, the bar (SHIFT and -), Q: P, or else Q.
- `ARB`: any text, the shortest that will do. `ARBNO(P)`: P as often as needed, or not at all.
- `BAL`: a part whose brackets are in pairs: `(A+B)*C`, not `A)`.
- `P . X`: what P took goes into X, once the whole pattern has matched. `X` may be a place, `T<'KEY'>`.
- `P $ X`: into X at once, even if the rest fails. `@X`: the place reached, counted from 0, into X at once.
- `*X`: the value X has when the match gets there. So a pattern can use what it has just found: `LEN(1) $ C ARB *C`, `LEN(*N)`; and it can use itself: `P = 'A' *P 'B'` and the bar and `'X'`. Any value can come after the `*`: `*F(N)`, `*(N + 1)`.
- `FAIL`: go back and try the next way. `FENCE`: no way back past here. `ABORT`: no match at all. `SUCCEED`: always goes on, also when tried again.
- Patterns are values: `WORD = SPAN(&UCASE)`, then `X WORD ' ' WORD`.

A pattern may start anywhere in the text; with `&ANCHOR = 1` only at its start.

A failed match goes back and tries the other ways. It stops with `?MATCH TOO LONG` after 20000 steps (`&MATCHLIMIT`), or with `?MATCH TOO DEEP` when too many ways are open. RUN/STOP stops it too.

### REGEX

`REGEX('[0-9]+')` is a pattern too, for what is short to say as a regular expression (`REGEX.md` has its signs): `L REGEX('[0-9]+-[0-9]+') . X`.

- It gives one match, its first, and is not tried again for another length: `'AAAB' REGEX('A+') 'AB'` fails.
- The bytes count: the capitals (`&UCASE`) are what the regex pages call a-z, so `[A-Z]` here are the capitals.
- Where `REGEX.md` has a backslash, type the pound key: pound and `D` is a digit, pound and `W` a letter or digit. SHIFT and `-` is the bar, SHIFT and `@`, SHIFT and `*` the braces. `^`, `$` and pound with `B` look at the whole subject.
- It is made when the statement runs, so make it once, before the loop. A mistake is told with its place: `?REGEX: ) MISSING AT 3`.
- It sees at most 254 characters of a longer subject, from one before the cursor on; a match that would go on after them is `?TEXT TOO LONG`. `A*` over more than 127 characters is `?MATCH TOO DEEP`: `SPAN` has no such limit.
- `REGEX('([A-Z]+)=([0-9]+)', .G)`: the groups go into the array G, as soon as it matches: `G<1>`, `G<2>`. A group that took no part is an empty text. `. X` after it gets the whole match.
- `&MATCHLIMIT` counts its steps too.

## Functions

- `SIZE(S)`, `TRIM(S)` (blanks at the end off), `REVERSE(S)`, `DUPL(S,N)` (N times).
- `REPLACE(S,'AB','XY')`: each A becomes X, each B Y.
- `SUBSTR(S,FROM,N)`, `LPAD(S,N,C)`, `RPAD(S,N,C)`, `CHAR(65)`, `ORD('A')`.
- Tests, which give an empty text or fail: `EQ NE LT LE GT GE` for numbers, `IDENT DIFFER` for any two values (5 and `'5'` differ), `LGT(A,B)` A after B in the alphabet, `INTEGER(X)`.
- `DATATYPE(X)`, `CONVERT(X,'INTEGER')`, `CONVERT(X,'STRING')`.

So `N = LT(N,10) N + 1 :S(LOOP)` counts to 10.

`TIME()`: jiffies (1/60 second) since `RUN`.

## Your own functions

```
10  DEFINE('FACT(N)') :(START)
20 FACT FACT = 1
30  FACT = GT(N,1) N * FACT(N - 1) :(RETURN)
40 START OUTPUT = FACT(5)
```

- `DEFINE('F(A,B)C,D')`: F with the arguments A and B; C and D are its own too. A call goes on at the label F. `DEFINE('F(A)','L')`: at the label L.
- What F has at `:(RETURN)` is the call's value. `:(FRETURN)`: the call fails.
- After the call A, B, C, D and F are what they were before it.
- `DEFINE` is done when the program gets to it, so jump over the function's lines, as above.
- A function may call itself, as deep as there is memory: `?CALLS TOO DEEP`.

## Records

`DATA('NODE(VALUE,NEXT)')` makes a type of your own: a NODE has a VALUE and a NEXT.

```
10  DATA('NODE(VALUE,NEXT)')
20  A = NODE(1, NODE('TWO'))
30  OUTPUT = VALUE(NEXT(A))
40  VALUE(A) = 'ONE'
```

- `NODE(1)` makes one; what is left out is an empty text. `VALUE(A)` is a field: to use, and to change with `=`, `.`, `$` and `@`.
- `B = A` is the same record twice, not a copy. `DATATYPE(A)` is NODE.
- The same field name may be in several types.

## Text as program

- `EVAL('2 * N')`: the value of what is in the text. A pattern too: `P = EVAL("LEN(3) . X")`.
- `C = CODE(' X = X + 1; OUTPUT = X :(BACK)')`: statements, `;` between them; `:<C>` goes there. Each begins with a blank or, right after the `;`, with a label, which `:(L)` finds from then on. After the last one the program ends.
- A text that is no program fails (`:F(BAD)`); an error while it runs is an error.
- Both are gone when nothing has them any more, so a loop may make thousands.

## Files

- `OUTPUT = X` prints a line, `X = INPUT` reads one from the keyboard; a `.` alone is the end: it fails.
- `INPUT(.L,'STORY')`: from now on `L` is the next line of STORY each time it is used. It fails at the end, and at once if there is no such file.
- `OUTPUT(.L,'NEW')`: each value given to `L` becomes a line of NEW. A file of that name is replaced. `OUTPUT(.L,'NEW','A')` adds at its end.
- `ENDFILE(.L)` closes it. The end of the run closes all.
- `INPUT(.D,'$')`: the directory, a file a line: `NAME,TYPE,BLOCKS` (`STORY,SEQ,12`). `'$:*.SNO'`: those that end in .SNO; a 1541 and a 1581 look only at what is before the `*`. `'9:$'`: of drive 9.
- `'9:STORY'`: on drive 9. Four files at once. A line longer than 1000 comes in pieces.

## Keywords

`&UCASE` the capitals, `&LCASE` the small letters, `&ALPHABET` all 256 characters. `&TRIM = 1`: blanks at the end of what is read come off. `&STLIMIT = 1000` stops after so many statements, `&STCOUNT` counts them. `&MAXLNGTH`: the longest text, 8192. `&ARG`: what was typed after the program's name when it was started from CLI: `SNOBOL WORDS STORY.TXT` runs WORDS, `&ARG` is `STORY.TXT`; else empty.

## Not yet

Real numbers; `NRETURN`.
