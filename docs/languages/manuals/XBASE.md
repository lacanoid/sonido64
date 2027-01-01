# RUN64 XBASE: reference manual

Everything XBASE understands, each thing with a short example. Version 0.03, C64 and C128. A short introduction is [languages/xbase/manual.md](../../../languages/xbase/manual.md); how it works inside is in [XBASE.md](../XBASE.md).

XBASE keeps lists: addresses, records, plants, money. It is a small version of dBase III, the program with which small shops and clubs kept their lists in the 1980s. You ask at a dot, and it answers. What you ask often, you write into a program.

**Contents**

- [A first table](#a-first-table)
- [Starting and leaving](#starting-and-leaving)
- [At the dot](#at-the-dot): [the keys](#the-keys)
- [Tables](#tables): [records and fields](#records-and-fields), [CREATE](#create), [USE and CLOSE](#use-and-close), [when it is saved](#when-it-is-saved)
- [Looking](#looking): [LIST and DISPLAY](#list-and-display), [which records](#which-records-all-next-record-rest-for-while), [LIST STRUCTURE](#list-structure)
- [Moving and finding](#moving-and-finding): [GO and SKIP](#go-and-skip), [LOCATE and CONTINUE](#locate-and-continue)
- [Adding and changing](#adding-and-changing): [APPEND and EDIT: the form](#append-and-edit-the-form), [BROWSE](#browse), [REPLACE](#replace), [DELETE, RECALL, PACK, ZAP](#delete-recall-pack-zap)
- [Counting](#counting-count-sum-average)
- [Values](#values): [numbers](#numbers), [text](#text), [dates](#dates), [yes and no](#yes-and-no), [signs](#signs)
- [Variables](#variables)
- [Functions](#functions): [text](#text-functions), [numbers](#number-functions), [dates](#date-functions), [the table](#functions-about-the-table), [others](#other-functions)
- [Printing and asking](#printing-and-asking): [? and ??](#-and-), [ACCEPT, INPUT, WAIT](#accept-input-wait), [CLEAR](#clear)
- [Forms of your own](#forms-of-your-own): [@ ... SAY](#--say), [@ ... GET and READ](#--get-and-read), [PICTURE](#picture), [RANGE](#range)
- [Programs](#programs): [writing and running](#writing-and-running-one), [IF](#if), [DO CASE](#do-case), [DO WHILE](#do-while), [PROCEDURE](#procedure-and-return), [notes and long lines](#notes-and-long-lines)
- [SET](#set), [DIR, DRIVE, HELP](#dir-drive-help)
- [The .DBF file](#the-dbf-file)
- [Error messages](#error-messages)
- [Limits](#limits), [the C64 and the C128](#the-c64-and-the-c128), [what it does not do](#what-it-does-not-do)
- [All the words](#all-the-words)

## A first table

Start XBASE. It shows a dot: it is waiting for a command. Type each line with RETURN.

**1. Make a table.** It gets a name, and its columns: what is kept about each plant.

```
create plants (name c 12, height n 5 1, planted d)
append
```

NAME is text (C) of 12 characters, HEIGHT a number (N), 5 wide with 1 decimal, PLANTED a date (D).

**2. Fill it.** APPEND shows an empty form. Type `Basil`, RETURN, `12`, RETURN, `2026-04-01`, RETURN. That was one plant, and the next empty form is there: `Mint`, RETURN, `30.5`, RETURN, `2026-03-15`, RETURN. On an empty form, RETURN alone until it goes away (or RUN/STOP).

**3. Look at it.**

<!-- keys: Basil | RETURN | 12 | RETURN | 2026-04-01 | RETURN | Mint | RETURN | 30.5 | RETURN | 2026-03-15 | RETURN | RETURN | RETURN | RETURN -->
```xbase
create plants (name c 12, height n 5 1, planted d)
append
list
list name for height > 20
```
```text
       NAME         HEIGH PLANTED   
    1  Basil         12.0 2026-04-01
    2  Mint          30.5 2026-03-15
    2  Mint
```

**4. Save it**: `close`. Now PLANTS.DBF is on the disk. Another day: `use plants`, then `list`.

**How to read the examples.** The first box is what you type after the dot, a line at a time; the box under it is what comes back. FRIENDS.DBF in the examples is on the disk, ten people who do not exist. Programs are in boxes of their own, with their file's name.

## Starting and leaving

| From | How |
| --- | --- |
| Bench | choose XBASE, RETURN; or a table (`.DBF`), which is then in use; or a program (`.XB64`), which then runs |
| CLI or imon | `XBASE`; with a table: `XBASE FRIENDS`; with a program: `XBASE DECADES.XB64` |
| BASIC | `LOAD"XBASE.R64",8` and `RUN` |
| the C128's shell, CLI128 | `XBASE128` |

`QUIT`, `BYE` or `EXIT` leave. A changed table is saved first, without asking.

## At the dot

- Small or capital letters: both are right, for commands and for names.
- **Four letters of a command are enough**: `disp` for DISPLAY, `repl` for REPLACE. Functions too: `subs(...)`.
- A command is one line, up to 160 characters (four rows of the C64's screen).
- To give a line again, move the cursor up to it, change it if you want, RETURN.
- Words in quotes are kept as you type them: `"Kranj"` is not `"kranj"`.

### The keys

| Key | What it does |
| --- | --- |
| F1 | `DO`: type a program's name |
| F2, F4 | `DIR`, `DIR *` |
| F3 | `LIST` |
| F5 | `USE`: type a table's name |
| F6 | `EDIT` |
| F7 (C128: HELP too) | `HELP` |
| F8 | `CLOSE` |
| CRSR keys, INST/DEL | the whole screen can be used |
| HOME | the cursor back to where you were typing |
| C= + HOME | the cursor to the top left |
| SHIFT + HOME | clears the screen |
| RUN/STOP | stops a list or a program: `?BREAK` |
| RUN/STOP + RESTORE | while something runs, in a form too: back to the dot. At the dot: leaves XBASE; but if the table has changes that are not saved, only the dot again |

## Tables

### Records and fields

A **table** is a list with columns. A row is a **record**: one person, one plant. A column is a **field**: everybody's NAME. Records are numbered from 1.

One record is the **current** one. DISPLAY shows it, REPLACE changes it, a field's name in a calculation means its field. [GO and SKIP](#go-and-skip) choose it. After a command that went through all the records, as LIST, it is none of them: you are at the end, and fields are empty there.

One table is in use at a time.

### CREATE

```
create name (field type width, field type width decimals, ...)
create name
```

Makes an empty table, as a new file, and uses it. The types:

| Type | For | Width |
| --- | --- | --- |
| `C` | text | 1 to 254 characters |
| `N` | numbers | 1 to 14, point and minus counted; then the decimals, if any: `n 8 2` is up to 99999.99 |
| `D` | dates | none to give |
| `L` | yes or no | none to give |

- Names have letters, digits and `_`, begin with a letter and have up to 10 characters. A table has up to 32 fields.
- The type may be written out (`name char 20`), and the commas left out.
- The table's name becomes the file's: PLANTS.DBF. If there is one already: `?FILE EXISTS`.

Without the brackets it asks, a field a line; an empty line ends it:

<!-- keys: line:name c 10 | line:age n 3 | line: -->
```xbase
create kids
list structure
```
```text
FIELD 1: name c 10
FIELD 2: age n 3
FIELD 3:
kids.dbf: 0 RECORDS
kids.dbf: 0 RECORDS OF 14 BYTES
 NAME       C   10
 AGE        N    3
```

Fields cannot be changed afterwards. Think before you fill the table.

### USE and CLOSE

```
use name
use
close
```

USE opens a table and goes to its first record. `.DBF` need not be typed. The table that was in use before is saved and closed. `close`, or `use` alone, saves and closes it.

```xbase
use friends
? reccount(), name
close
list
```
```text
friends.dbf: 10 RECORDS
10 Ana Koval
?NO TABLE IN USE
```

### When it is saved

**Your changes are in memory until you say CLOSE** (or USE another table, or QUIT). Only then is the file written. So CLOSE after work that you would not like to do twice; `use friends` again goes on. The old file is kept until the new one is whole.

To throw changes away: switch the machine off, or reset it.

## Looking

### LIST and DISPLAY

```
list [which] [off] [what, what, ...] [for condition] [while condition]
display ...            the same, for the current record
```

LIST shows all the records, DISPLAY the current one. Without a "what" all fields are shown, with their names on top; a row too wide for the screen goes on in the next. A "what" is a field or anything worked out.

```xbase
use friends
list name, city for city = "Kranj"
go top
list next 2 off name, 2026 - year(born)
go 4
display name, phone
```
```text
    1  Ana Koval        Kranj
    2  Marko Pec        Kranj
    9  Nina Rozman      Kranj
RECORD 1
Ana Koval        55
Marko Pec        58
RECORD 4
    4  Tine Hrast       555-0163
```

- `off` leaves out the record numbers.
- A `*` after the number marks a [deleted](#delete-recall-pack-zap) record.
- The order matters: which records, then `off`, then what, then `for`.
- RUN/STOP stops a long list. Nothing holds it: for a page at a time use `list next 20` or [BROWSE](#browse).

### Which records: ALL, NEXT, RECORD, REST, FOR, WHILE

These words work with LIST, DISPLAY, COUNT, SUM, AVERAGE, REPLACE, DELETE and RECALL.

| Word | Which records |
| --- | --- |
| `all` | every one |
| `next 5` | five, from the current one on |
| `record 3` | number 3 only |
| `rest` | from the current one to the end |
| `for condition` | those for which it is true |
| `while condition` | from the current one, until it is not true for the first time |

- ALL, NEXT, RECORD and REST come right after the command; FOR and WHILE at the end. They can be used together: `list next 20 name for city = "Bled"`.
- **Without any of them**: LIST, COUNT, SUM and AVERAGE take all records. DISPLAY, REPLACE, DELETE and RECALL take the current one. With FOR, all of them take all.

```xbase
use friends
go 8
list rest name
go 3
list name while recno() < 6
list record 2 name
count for year(born) > 1989
```
```text
RECORD 8
    8  Jure Kos
    9  Nina Rozman
   10  Filip Golob
RECORD 3
    3  Eva Lipar
    4  Tine Hrast
    5  Maja Zupan
    2  Marko Pec
4 RECORDS
```

### LIST STRUCTURE

The fields of the table: name, type, width, decimals. `display structure` is the same. (`list memory` shows the [variables](#variables).)

```xbase
use friends
list structure
```
```text
friends.dbf: 10 RECORDS OF 44 BYTES
 NAME       C   16
 CITY       C   10
 PHONE      C    9
 BORN       D    8
```

A record has one byte more than its fields: the mark for deleted.

## Moving and finding

### GO and SKIP

| Command | Goes to |
| --- | --- |
| `go 5`, `goto 5`, `go to 5`, or only `5` | record 5 |
| `go top` | the first |
| `go bottom` | the last |
| `skip`, `skip 3` | the next, 3 on |
| `skip -1` | the one before |

```xbase
use friends
go 5
skip 2
? name
skip -1
go bottom
skip
? eof()
```
```text
RECORD 5
RECORD 7
Lea Vidmar
RECORD 6
RECORD 10
END OF FILE
.T.
```

Past the last record you are at the `END OF FILE`: EOF() is true there. Before the first you stay on the first, and BOF() is true.

### LOCATE and CONTINUE

```
locate for condition
continue
```

LOCATE goes to the first record for which the condition is true, CONTINUE to the next one. FOUND() tells whether there was one.

```xbase
use friends
locate for city = "Ljub"
? name
continue
? name, found()
continue
? found()
```
```text
RECORD 3
Eva Lipar
RECORD 7
Lea Vidmar       .T.
END OF FILE
.F.
```

`"Ljub"` is enough: see [comparing texts](#text). When you do not know how it was typed: `locate for upper(name) = "LEA"`; for a word anywhere in it: `locate for "Vid" $ name`.

## Adding and changing

### APPEND and EDIT: the form

```
append                 a new record, and another, and another
edit                   change the current one
edit 5                 change record 5
append blank           a new empty record, without the form
```

The form shows the fields of one record, a field a row.

| Key | What it does |
| --- | --- |
| RETURN | the next field; after the last one the next record |
| CRSR down, up | the next field, the one before |
| CRSR left, right | in the field; typing goes over what is there |
| HOME | to the start of the field |
| INST/DEL | takes out the character before the cursor; with SHIFT, makes room for one |
| SHIFT + HOME | empties the field |
| F3, F5 | the record before, after (in APPEND only F5) |
| RUN/STOP | done; what you typed stays |

- In APPEND, RETURN on an empty form ends it. An empty last record is not kept.
- A field takes only what fits: digits in a number, `2026-12-26` for a date, T or F (Y or N) for yes or no. Else a word at the bottom says what it wants.
- More than 20 fields: the form has more pages. A text longer than 28 characters is shown in part, and moves as you type.

### BROWSE

The table itself on the whole screen, a record a row.

<!-- keys: DOWN | RIGHT -->
```xbase
use friends
browse
```
```text
 friends.dbf  CITY C 10

  NAME             CITY       PHONE    >
  Ana Koval        Kranj      555-0142
  Marko Pec        Kranj      555-0177
  Eva Lipar        Ljubljana  555-0110
...
 2 OF 10       RETURN EDIT  DEL *  STOP
```

At the top is the field you are on, its type and width; at the bottom the record. A `>` says there are more fields to the right.

| Key | What it does |
| --- | --- |
| CRSR keys | move |
| F3, F5, or C= with them | a page up, down (20 records) |
| HOME or C= + F1 | the first record |
| C= + F7 | the last record |
| RETURN | change what is under the cursor |
| a letter or a digit | the same, but the old value goes |
| INST/DEL | marks the record deleted (`*`), or takes the mark off |
| RUN/STOP or ← | done |

While you change a value: RETURN keeps it, CRSR up and down keep it and move on, RUN/STOP leaves it as it was. What does not fit is not taken: `A number that fits here`, `A date is YYYY-MM-DD`, `T or F`.

BROWSE does not add records: that is APPEND.

### REPLACE

```
replace [which] field with value, field with value, ... [for condition]
```

Changes fields without a form. Without "which" and FOR, in the current record only.

```xbase
use friends
go 4
replace city with "Koper", phone with "555-0100"
display name, city
replace city with upper(city) for city = "Kranj"
go top
list next 2 name, city
```
```text
RECORD 4
1 RECORD CHANGED
    4  Tine Hrast       Koper
3 RECORDS CHANGED
RECORD 1
    1  Ana Koval        KRANJ
    2  Marko Pec        KRANJ
```

- The value must be of the field's type (`?WRONG TYPE`); a date field also takes a text, `"2026-12-26"`.
- A text that is too long is cut. A number is rounded to the field's decimals; one that is too big is refused: `?DOES NOT FIT THE FIELD`.
- After FOR you are at the end of the file. `go top`, then go on.

```xbase
create stock (item c 8, price n 6 2)
append blank
replace item with "Notebooks", price with 12.345
list
go 1
replace price with 1000
```
```text
       ITEM     PRICE
    1  Notebook  12.35
RECORD 1
?DOES NOT FIT THE FIELD
```

(12.345 is rounded up, 12.35.)

### DELETE, RECALL, PACK, ZAP

| Command | What it does |
| --- | --- |
| `delete` | marks the current record as deleted. It is still there, with a `*` |
| `recall` | takes the mark off |
| `pack` | the marked ones go for good; the others get new numbers |
| `zap` | **all** the records go. It asks first: Y |

DELETE and RECALL take [which records](#which-records-all-next-record-rest-for-while) too: `delete for year(born) < 1960`, `recall all`.

```xbase
use friends
delete for city = "Kranj"
list next 3 name
go top
list next 3 name
list name for .not. deleted() .and. year(born) > 1990
pack
```
```text
3 RECORDS CHANGED
RECORD 1
    1* Ana Koval
    2* Marko Pec
    3  Eva Lipar
    7  Lea Vidmar
    8  Jure Kos
   10  Filip Golob
7 RECORDS LEFT
```

- A marked record is still listed and counted. To leave it out: `for .not. deleted()`.
- (The first `list next 3` shows nothing: after DELETE FOR you are at the end.)

## Counting: COUNT, SUM, AVERAGE

```
count [which] [for condition] [to name]
sum what, what, ... [for condition] [to name, name, ...]
average what, what, ... [for condition] [to name, ...]
```

```xbase
use friends
count
count for city = "Kranj" to k
? k * 100 / reccount(), "% are from Kranj"
average 2026 - year(born)
sum 1, year(born) for city = "Kranj" to n, y
```
```text
10 RECORDS
3 RECORDS
30 % are from Kranj
44.8
3
5903
```

- No records: the sums are 0, and the averages too.
- Up to 8 things at once. A "what" is a number field or anything that gives a number.
- `to` keeps the result in a [variable](#variables).
- If there is no record to add up, SUM and AVERAGE print nothing and make no variable. COUNT gives 0.

## Values

### Numbers

Decimal and exact, up to 14 digits. 0.1 + 0.2 is 0.3, as with money it must be.

```xbase
? 0.1 + 0.2
? 1/3, 2/3, 10/4
? 99999999999999 * 10
? 2 + 3 * 4, (2 + 3) * 4, 2 ^ 10
```
```text
0.3
0.3333 0.6667 2.5
?NUMBER TOO BIG
14 20 1024
```

- **A division gives 4 decimals**, rounded. So multiply first and divide last: `7*3/3`, not `7/3*3`, which is 6.9999.
- A number too big is an error, never a wrong answer.
- There is no `1E3`: write 1000.
- Powers are whole numbers, 0 to 255: `2^0.5` is an error. `2^3^2` goes from the left: 64.

### Text

In `"..."`, `'...'` or `[...]`: take the sign that is not in the text. Up to 254 characters.

```xbase
? "it's", 'say "hi"', [both ' and "]
? "ab" + "cd", "ab  " + "cd", "ab  " - "cd"
? "na" $ "banana"
? "Kranj" = "Kr", "Kr" = "Kranj"
? "a" = "A", "a" < "b"
```
```text
it's say "hi" both ' and "
abcd ab  cd abcd
.T.
.T. .F.
.F. .T.
```

- `+` joins. `-` joins too, but the spaces at the end of the first go to the end of all.
- `$` is "is contained in".
- **`=` is true when the left text begins with the right one.** That is handy for looking up: `city = "Lj"`. For the same text exactly: `trim(a) = trim(b) .and. len(trim(a)) = len(trim(b))`.
- Capitals count. `upper(name) = "ANA"` finds Ana, ANA and ana.
- A text field is as wide as it was made, with spaces at its end: TRIM takes them away.

### Dates

Written and shown as `2026-12-26`. As a value: `ctod("2026-12-26")`. In SET DATE, and for REPLACE and GET, a text will do.

```xbase
d = ctod("2026-12-26")
? d + 14, d - 30
? d - ctod("2026-01-01"), "days"
? d > ctod("2026-06-30"), year(d)
```
```text
2027-01-09 2026-11-26
359 days
.T. 2026
```

- A date and a number of days give a date; two dates the days between.
- An empty date is shown as spaces and stays empty when you add to it. `born = ctod("")` finds the empty ones.
- Days that do not exist are refused: `ctod("2026-02-30")` is an empty date, and a form does not take it.
- The C64 has no calendar: say the day with [SET DATE](#set), or DATE() is 2026-12-26.

### Yes and no

`.T.` and `.F.` (also `.Y.` and `.N.`), with the dots. Comparing gives them, conditions want them. A field of type L is a condition by itself: `list for alive`.

### Signs

From the one that goes first to the last:

| Sign | Meaning |
| --- | --- |
| `( )` | first |
| `-` in front | minus. `-3^2` is 9 |
| `^` or `**` | power |
| `*` `/` | times, divided by |
| `+` `-` | plus, minus; join texts; days to a date |
| `=` `<>` or `#` `<` `>` `<=` `>=` `$` | compare; contained in |
| `.NOT.` or `!` | not |
| `.AND.` | both |
| `.OR.` | one of them, or both |

The dots belong to `.NOT. .AND. .OR.` Without them: `?SYNTAX` or `?NO SUCH NAME`.

```xbase
? 5 > 3 .and. "a" $ "cat"
? .not. 5 > 3, 5 <> 3, 5 # 5
? .t. .or. .f. .and. .f.
? 5 = "5"
```
```text
.T.
.F. .T. .F.
.T.
?WRONG TYPE
```

## Variables

A variable keeps a value under a name, apart from the table.

| Command | What it does |
| --- | --- |
| `x = 5` | X is 5 |
| `store 0 to a, b, c` | the same value to several |
| `list memory`, `display memory` | all of them, and how much memory is free |
| `release x, y` | forget these |
| `release all` | forget all |

```xbase
price = 12.50
store 0 to a, b
name = "Ana"
? price * 2, a, name
release a, b
list memory
```
```text
25.00 0 Ana
 PRICE      N 12.50
 NAME       C Ana
...
```

- Names as for fields: up to 10 characters; longer ones are cut. A variable can change its type.
- **When a field and a variable have the same name, the name means the field.** `m->name` is the variable. `name = ...` always sets the variable, never the field: that is REPLACE's work.

```xbase
use friends
name = "Zoe"
? name, m->name
```
```text
Ana Koval        Zoe
```

- Variables stay until RELEASE or QUIT, also after a program and with another table. A program's variables and those of the dot are the same ones.
- There are no arrays. Use a table.

## Functions

A function gives a value: `upper("ana")` is `"ANA"`. Use it wherever a value can stand. Brackets are always needed, also empty ones: `date()`.

### Text functions

| Function | Gives |
| --- | --- |
| `trim(t)`, `rtrim(t)` | without the spaces at the end |
| `ltrim(t)` | without the spaces at the start |
| `upper(t)`, `lower(t)` | all capitals, all small |
| `left(t,n)`, `right(t,n)` | the first, the last n characters |
| `substr(t,from,n)` | n characters from place "from"; without n, to the end |
| `at(what,t)` | the place where "what" begins in t; 0 if it is not there |
| `len(t)` | how long |
| `space(n)` | n spaces |
| `replicate(t,n)` | t n times |
| `chr(n)`, `asc(t)` | the character with that number (ASCII), the number of the first character |
| `str(x,width,decimals)` | a number as text, right-aligned. Width is 10, decimals 0 if not given. Stars if it does not fit |
| `val(t)` | the number at the start of a text, else 0 |

```xbase
use friends
? trim(name) + ", " + trim(city)
? upper("ana"), lower("ANA"), ltrim("  x") + "|"
? left("banana",3), right("banana",2), substr("banana",3,2), substr("banana",4)
? at("nan","banana"), at("x","banana"), len("banana")
? "[" + space(3) + "]", replicate("=",8)
? chr(65), asc("A")
? str(3.14159,6,2), str(42,5), str(42), str(12345,3)
? val("12.5 kg") * 2
```
```text
Ana Koval, Kranj
ANA ana x|
ban na na ana
3 0 6
[   ] ========
A 65
  3.14    42         42 ***
25.0
```

To join a number to a text: `"Age: " + ltrim(str(age))`.

### Number functions

| Function | Gives |
| --- | --- |
| `int(x)` | without its decimals: `int(-2.7)` is -2 |
| `round(x,n)` | rounded to n decimals, 0 to 8 |
| `abs(x)` | without its minus |
| `mod(a,b)` | what is left of a divided by b |
| `max(a,b)`, `min(a,b)` | the larger, the smaller |

```xbase
? int(2.7), round(2.345,2), abs(-5)
? mod(17,5), max(3,7), min(3,7)
```
```text
2 2.35 5
2 7 3
```

There are no SQRT, LOG, EXP and no random numbers.

### Date functions

| Function | Gives |
| --- | --- |
| `date()` | today, as [SET DATE](#set) said |
| `time()` | the time as text, `14:05:00`, from the machine's clock; it begins at 00:00:00 if nobody set it |
| `year(d)`, `month(d)`, `day(d)` | its parts, as numbers |
| `ctod(t)` | a text as a date |
| `dtoc(d)` | a date as text, `2026-12-26` |
| `dtos(d)` | the same without the lines, `20261226` |

```xbase
set date to "2027-01-05"
? date(), year(date()), month(date()), day(date())
? "Today: " + dtoc(date()), dtos(date())
```
```text
2027-01-05 2027 1 5
Today: 2027-01-05 20270105
```

### Functions about the table

| Function | Gives |
| --- | --- |
| `recno()` | the number of the current record |
| `reccount()` | how many records there are |
| `eof()` | true after the last record |
| `bof()` | true when SKIP tried to go before the first |
| `found()` | true if LOCATE or CONTINUE found one |
| `deleted()` | true if the current record has the `*` |

```xbase
use friends
? recno(), reccount(), eof(), deleted()
list off recno() * 10, name for recno() < 3
```
```text
1 10 .F. .F.
10 Ana Koval
20 Marko Pec
```

### Other functions

| Function | Gives |
| --- | --- |
| `iif(cond,a,b)` | a if the condition is true, else b |
| `type(x)` | the type of a value: `N`, `C`, `D` or `L`; `U` for a name that is nothing yet |
| `inkey()` | the number of a key that was pressed, 0 if none; it does not wait |

```xbase
use friends
list next 3 name, iif(year(born) < 1980, "older", "younger")
? type(5), type("x"), type(date()), type(.t.)
```
```text
    1  Ana Koval        older
    2  Marko Pec        older
    3  Eva Lipar        younger
N C D L
```

## Printing and asking

### ? and ??

`? a, b` prints values with a space between them, and ends the line. `?? a, b` prints them and does not end it: what comes next goes on there. `?` alone ends a line, or makes an empty one.

HELLO.XB64:

<!-- file: HELLO -->
```xbase
?? "Two and two:"
? " ", 2 + 2
?
? "Bye"
```

```xbase
do hello
```
```text
Two and two:  4

Bye
```

### ACCEPT, INPUT, WAIT

| Command | What it does |
| --- | --- |
| `accept "text" to x` | prints the text, waits for a line; X is that text |
| `input "text" to x` | the same, but what is typed is worked out: `5`, `3+4`, `"Ana"` in quotes, a name |
| `wait "text" to x` | waits for one key; X is that character, empty for RETURN |
| `wait` | says `PRESS ANY KEY` and waits |

The text and, in WAIT, the `to` may be left out.

ASK.XB64:

<!-- file: ASK -->
```xbase
accept "Your name? " to who
input "Born in? " to y
? "Hello " + who + ", you are about", year(date()) - y
wait "Again (Y/N)? " to k
if upper(k) = "N"
  ? "Bye"
endif
```

<!-- keys: n | line:Ana | line:1971 -->
```xbase
do ask
```
```text
Your name? Ana
Born in? 1971
Hello Ana, you are about 55
Again (Y/N)?
Bye
```

### CLEAR

`clear` empties the screen and drops the [GETs](#--get-and-read) that wait. `clear gets` only drops them.

## Forms of your own

### @ ... SAY

`@ row,column say value` prints at a place on the screen. Rows are 0 to 24, columns 0 to 39 (80 columns on the C128: 0 to 79); outside: `?OFF THE SCREEN`. With a PICTURE it is put in shape:

```xbase
@ 5,2 say 1234.5 picture "99999.99"
@ 6,2 say "ana" picture "@!"
```
```text
 1234.50
ANA
```

### @ ... GET and READ

`@ row,column get name` shows a variable or a field of the current record as a place to type in. SAY and GET can be one command: first the text, then the field. Nothing waits yet: **READ** lets the user fill in all the GETs there are, and then the program goes on.

FORM.XB64:

<!-- file: FORM -->
```xbase
who = space(16)
age = 0
clear
@ 5,2 say "Name" get who picture "!XXXXXXXXXXXXXXX"
@ 7,2 say "Age " get age picture "999" range 1,120
read
?
? trim(who), "is", age
```

The user types `ana`, RETURN, `42`, RETURN. Below the form then stands:

<!-- keys: ana | RETURN | 42 | RETURN -->
```xbase
do form
```
```text
Ana is 42
```

| Key | What it does |
| --- | --- |
| RETURN, CRSR down | the next GET. RETURN on the last one: done |
| CRSR up | the one before |
| CRSR left, right, HOME, INST/DEL, SHIFT + HOME | as in [APPEND's form](#append-and-edit-the-form) |
| F3 | the first GET |
| F5 | done |
| RUN/STOP | done; the one you were typing in stays as it was |

- **The variable must be there before**: `who = space(16)` for an empty text of 16. An empty text has no room: `?EMPTY: USE SPACE(20)`.
- In a number, the first digit you type takes the old number away.
- With a field, the record is changed at once. An [APPEND BLANK](#append-and-edit-the-form) before it makes a form for new records.
- Up to 24 GETs for one READ.

### PICTURE

A sign for each character that may be typed:

| Sign | Takes |
| --- | --- |
| `9` | a digit |
| `#` | a digit, a point or a minus |
| `A` | a letter |
| `N` | a letter or a digit |
| `!` | anything; a letter becomes a capital |
| `X` | anything |
| others | stand there by themselves: `"999-9999"` for a telephone number |
| `@!` alone | the whole text in capitals |

For numbers use 9s and a point: `"999.99"`.

### RANGE

`range 1,120` after a number's GET: smaller and larger ones are not accepted. A number that was not touched is not checked. Only for numbers.

## Programs

### Writing and running one

A program is a text file whose name ends in `.XB64`, with a command in each line, as you would type it at the dot. Write it in a text editor, TXED64 for example, and save it as text. XBASE has no editor for it.

`do name` runs it. F1 types the DO. From the shell, `XBASE NAME.XB64`.

SEVEN.XB64:

<!-- file: SEVEN -->
```xbase
* the table of seven
n = 1
do while n <= 3
  ? n, "x 7 =", n * 7
  n = n + 1
enddo
```

```xbase
do seven
? n
```
```text
1 x 7 = 7
2 x 7 = 14
3 x 7 = 21
4
```

- **A program is quiet**: `RECORD 5`, `3 RECORDS CHANGED` and the like are not shown, unless you say `set talk on`.
- RUN/STOP stops it. `cancel` in it ends it, and all that called it.
- An error stops it and shows the line: `?NO SUCH NAME IN LINE 2`.
- `quit` in a program leaves XBASE.

The commands below work only in programs: at the dot they say `?ONLY IN A PROGRAM`.

### IF

```
if condition
  ...
else
  ...
endif
```

ELSE may be left out. IFs can stand inside IFs.

### DO CASE

One of several. The first CASE that is true is done, OTHERWISE if none was.

SIZES.XB64:

<!-- file: SIZES -->
```xbase
use friends
do while recno() < 5
  do case
  case year(born) < 1970
    ? trim(name), "- before 1970"
  case year(born) < 1980
    ? trim(name), "- the seventies"
  otherwise
    ? trim(name), "- later"
  endcase
  skip
enddo
```

```xbase
do sizes
```
```text
Ana Koval - the seventies
Marko Pec - before 1970
Eva Lipar - later
Tine Hrast - later
```

### DO WHILE

Does the lines up to ENDDO again and again, as long as the condition is true.

- `loop` goes back to the DO WHILE at once.
- `exit` leaves the loop.
- Up to 16 loops inside each other.

To go through a table: `do while .not. eof()`, with a SKIP before ENDDO. Forget the SKIP and it never ends: RUN/STOP.

LATE.XB64:

<!-- file: LATE -->
```xbase
use friends
do while .not. eof()
  if city <> "Kranj"
    skip
    loop
  endif
  ? trim(name)
  if year(born) < 1970
    exit
  endif
  skip
enddo
? "stopped at", recno()
```

```xbase
do late
```
```text
Ana Koval
Marko Pec
stopped at 2
```

### PROCEDURE and RETURN

A part of a program with a name, called with `do`. It stands at the end of the file.

PARTS.XB64:

<!-- file: PARTS -->
```xbase
do line
? "REPORT"
do line
return
procedure line
? replicate("-", 10)
return
```

```xbase
do parts
```
```text
----------
REPORT
----------
```

- `do name` first looks for a PROCEDURE in the same file, then for the file NAME.XB64.
- `return` goes back to where it was called; in the main program it ends it. The end of the file, or the next PROCEDURE, does the same.
- Values cannot be handed over in brackets: set a variable before. All variables are common.
- DO in DO: up to 8 deep.

### Notes and long lines

| | |
| --- | --- |
| `* text` or `note text` | a line that is only a note |
| `&& text` | a note after a command |
| `;` at the end of a line | the command goes on in the next one. Up to 240 characters in all |

NOTES.XB64:

<!-- file: NOTES -->
```xbase
* prints a sum
note another note
? "the sum is", ;
  2 + 3              && five
```

```xbase
do notes
```
```text
the sum is 5
```

## SET

| Command | What it does |
| --- | --- |
| `set date to "2026-12-26"` | what DATE() gives. The machine does not remember it: once a session |
| `set talk on`, `set talk off` | programs tell what they do, or not |
| `set color to 1,6` | the ink, and the paper if you want: the C64's colours, 0 to 15 |
| `set default to 9` | the same as `drive 9` |

Other SETs of dBase: `?NOT IN THIS VERSION`.

## DIR, DRIVE, HELP

| Command | What it does |
| --- | --- |
| `dir` | the tables on the disk (`.DBF`) |
| `dir *` | every file |
| `drive 9` | tables and programs are on drive 9 from now on; 8 to 30 |
| `help` | a short reminder |

## The .DBF file

A table is a file as dBase III made it. So other programs can read it: spreadsheets and databases on a PC, and run64's COBOL.

| In the file | |
| --- | --- |
| the head | 32 bytes: the kind (3), the date it was written, the number of records, the length of the head and of a record |
| the fields | 32 bytes for each: its name, its type (C, N, D, L), width and decimals |
| the records | all of the same length. First a space, or a `*` for a deleted one; then the fields side by side, as plain ASCII text. A number is right-aligned, a date is `20261226`, yes or no is T or F |

Tables from elsewhere can be used if they fit into memory and have 32 fields at most. Memo fields (M) can be seen but not changed, and only as the number they hold: their texts are in another file.

On the disk a file's name has up to 16 characters with `.DBF`, so 12 without it.

## Error messages

A `?` stands before each. In a program `IN LINE 12` follows, and the line itself. Nothing is lost by an error: the table stays in use.

| Message | Means |
| --- | --- |
| SYNTAX | a typing mistake: an unknown command, a missing sign or quote, words in the wrong order |
| NO SUCH NAME | no field and no variable is called that. Text needs quotes; or the table is not in use |
| NO SUCH FIELD | REPLACE: the table has no such field |
| NO SUCH FUNCTION | |
| WRONG ARGUMENTS | too few or too many values in a function's brackets |
| WRONG TYPE | a text where a number should be, or the other way: see STR and VAL |
| NUMBER TOO BIG | more than 14 digits; see [Numbers](#numbers) |
| A POWER IS A WHOLE NUMBER, 0 TO 255 | `2^0.5`, `2^-1` |
| DIVISION BY ZERO | |
| TEXT TOO LONG | more than 254 characters |
| TOO MUCH TEXT | too many long texts in one command; divide it |
| TOO COMPLEX | too many brackets in one another |
| NO ROOM FOR VARIABLES | RELEASE some |
| NO TABLE IN USE | USE first |
| NO SUCH RECORD | GO, EDIT: there is no record of that number, or you are at the end |
| NO RECORDS YET: APPEND | BROWSE: the table is empty |
| NO LOCATE YET | CONTINUE needs a LOCATE before it |
| DOES NOT FIT THE FIELD | the number is too big for the field |
| NO ROOM FOR A RECORD | the memory is full |
| EIGHT AT MOST | SUM and AVERAGE |
| WHICH FILE | a name is missing, or is none |
| NOT A .DBF FILE | |
| TABLE TOO BIG | it does not fit into memory |
| FILE EXISTS | CREATE: there is a table of that name |
| 32 FIELDS AT MOST | |
| TYPES ARE C N D L | CREATE: another letter, or none |
| WIDTH: C 1-254, N 1-14 | CREATE: the width is missing or too large, or there are too many decimals for it |
| THE NAME IS THERE ALREADY | CREATE: two fields of one name |
| A DATE IS YYYY-MM-DD | SET DATE |
| NO DRIVE 9 | it is not there, or it is off |
| DRIVES ARE 8 TO 30 | |
| OFF THE SCREEN | @ with a row or column too large |
| TOO MANY GETS | more than 24, or too many long PICTUREs |
| EMPTY: USE SPACE(20) | GET of a text without room |
| ONLY IN A PROGRAM | IF, DO WHILE and the like at the dot |
| LINE TOO LONG | over 240 characters with its `;` lines |
| NO ROOM FOR THE PROGRAM | table and program together are too much |
| TOO MANY DOS, TOO MANY LOOPS | more than 8 DOs, 16 loops inside each other |
| NO END OF IT | an IF, DO WHILE or DO CASE without its end |
| ENDS DO NOT MATCH | an ENDIF, ENDDO, ELSE ... where none belongs; EXIT and LOOP outside a loop |
| BREAK | you pressed RUN/STOP |
| NOT IN THIS VERSION | a command of dBase that XBASE does not have |
| 62,file not found,00,00 and the like | the drive's own words |

```xbase
lst
? nobody
? upper("a", 2)
index on name to n
endif
```
```text
?SYNTAX
?NO SUCH NAME
?WRONG ARGUMENTS
?NOT IN THIS VERSION
?ONLY IN A PROGRAM
```

## Limits

| | C64 | C128 |
| --- | --- | --- |
| a table in memory | 18,740 bytes, shared with the programs | 47,872 bytes |
| programs in memory | with the table | 13,726 bytes |
| fields in a table | 32 | 32 |
| a text field | 254 characters | 254 |
| a number | 14 digits | 14 |
| variables, all together | 1,536 bytes | 1,536 |
| a name | 10 characters | 10 |
| a line at the dot, in a program | 160, 240 characters | 160, 240 |
| GETs in a READ | 24 | 24 |
| tables in use | 1 | 1 |

How many records? Divide the memory by the length of a record (`list structure` says it): FRIENDS has 44 bytes, so about 420 friends on a C64, with no program running, and over 1,000 on a C128.

## The C64 and the C128

- XBASE128 is for the C128's own mode, in 40 or 80 columns. The commands, functions and files are the same, and a program runs on both.
- With 80 columns LIST puts more in a row, and `@` goes up to column 79. BROWSE and the forms are as wide as on the C64.
- The HELP key is F7.

## What it does not do

- INDEX, SEEK, FIND and SORT: the records stay in the order they were added. LOCATE looks through them.
- Two tables at once (SELECT), COPY, MODIFY: a table's fields cannot be changed.
- PARAMETERS and functions of your own, macros (`&name`), arrays.
- Memo fields' texts.
- Tables larger than the memory.
- Printing on paper.
- SQRT and the like, and random numbers.

## All the words

**Commands**: `?` `??` `@` `*` ACCEPT APPEND AVERAGE BROWSE BYE CANCEL CASE CLEAR CLOSE CONTINUE COUNT CREATE DELETE DIR DISPLAY DO DRIVE EDIT ELSE ENDCASE ENDDO ENDIF EXIT GO GOTO HELP IF INPUT LIST LOCATE LOOP NOTE OTHERWISE PACK PROCEDURE QUIT READ RECALL RELEASE REPLACE RETURN SET SKIP STORE SUM USE WAIT ZAP

**Words inside them**: ALL BLANK BOTTOM COLOR DATE DEFAULT FOR GET GETS MEMORY NEXT OFF ON PICTURE RANGE RECORD REST SAY STRUCTURE TALK TO TOP WHILE WITH

**Functions**: ABS ASC AT BOF CHR CTOD DATE DAY DELETED DTOC DTOS EOF FOUND IIF INKEY INT LEFT LEN LOWER LTRIM MAX MIN MOD MONTH RECCOUNT RECNO REPLICATE RIGHT ROUND RTRIM SPACE STR SUBSTR TIME TRIM TYPE UPPER VAL YEAR

A field or a variable may have the name of a command (`list = 5` works), but it makes a program hard to read.

**On the disk**: FRIENDS (an address book with a menu), ADDRESS (the same table with a form and BROWSE), DECADES (records in bars), SETLIST (a band's songs), WORDS (learning words), BUDGET (money in and out), LOANS (who has what of yours), GUESS (a game). `do friends` runs the first. They are texts: read them, change them.
