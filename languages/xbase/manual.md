# run64 XBASE

run64 XBASE is a small dBase III for the C64, part of run64. dBase (1980) was how small shops, clubs and offices kept their lists on the first personal computers: a dot on the screen, and you ask.

A table is a list with columns: people, records, plants. XBASE keeps it in a .DBF file, the same as dBase's: a PC's spreadsheet opens it, and so does run64 COBOL.

## Starting

On a C128 in its own mode it is `XBASE128`: the same, in 40 or 80 columns, with room for a table of 47,872 bytes.

Choose XBASE in Bench and press RETURN, or a .DBF file to open it in XBASE. In CLI or imon: `XBASE`, `XBASE FRIENDS` (uses FRIENDS.DBF) or `XBASE DECADES.XB64` (runs a program).

A dot appears. Type this, with RETURN after each line:

```
use friends
list
list name, city for city = "Kranj"
? 2+2
```

CRSR up to a line and RETURN gives it again. F1 DO, F2 DIR, F3 LIST, F4 DIR *, F5 USE, F6 EDIT, F7 HELP, F8 CLOSE. RUN/STOP stops a list or a program; RUN/STOP + RESTORE ends XBASE (it asks when a table is not saved). HOME puts the cursor back where you were typing, C= + HOME at the top left.

## A table of your own

```
create plants (name c 12, height n 5 1, planted d, alive l)
append
```

Or `create plants` alone: it asks for a field a line. C is text (up to 254), N a number (up to 14 wide, then its decimals), D a date, L yes or no (T or F).

APPEND shows a form. Type, RETURN goes to the next field and, after the last, to the next record; RETURN on an empty form ends it. In a form: CRSR up and down between the fields, left and right in one, DEL, INST, HOME, CLR empties the field, F3 and F5 the record before and after, RUN/STOP ends.

BROWSE shows the table itself, a record a row, the fields side by side. CRSR moves (to the right for more fields), F3 and F5 a page, HOME the first record; C= with F1, F3, F5, F7: the first, a page up, a page down, the last. RETURN changes the field you are on, or just type and the old value goes; then RETURN keeps it, CRSR up or down keeps it and moves, RUN/STOP leaves it as it was. DEL puts the mark * (deleted) on a record, or takes it off. RUN/STOP ends BROWSE; everything you changed stays.

**Your changes are in memory until you say CLOSE** (or USE another, or QUIT): then the file is written, the old one kept until the new one is whole.

## Commands

Four letters are enough: `disp`, `repl`.

- USE NAME, USE, CLOSE: opens a table; writes and closes it
- LIST, DISPLAY: every record; the current one
- LIST NAME, AGE*2 FOR AGE > 10: some columns, some records; which records come first: LIST NEXT 5 NAME
- LIST OFF, LIST STRUCTURE, LIST MEMORY: without the numbers; the fields; the variables (DISPLAY too)
- GO 5 (or GOTO), GO TOP, GO BOTTOM, SKIP, SKIP -1: moves to a record
- LOCATE FOR CITY = "Kranj", CONTINUE: finds one; the next one
- APPEND, APPEND BLANK, EDIT, EDIT 5: a new record; changes one in a form
- BROWSE: the table on the whole screen, changed in place
- REPLACE AGE WITH AGE+1, CITY WITH "Bled": changes the current record
- DELETE, RECALL, PACK, ZAP: marks it (*), unmarks it; the marked gone; all gone
- COUNT, SUM AGE, AVERAGE AGE: over all records; TO X keeps it
- X = 5, STORE 5 TO X, Y, RELEASE X, RELEASE ALL: variables
- ? X, Y and ?? X: prints; ?? leaves the line open for the next
- DIR, DIR *, DRIVE 9 (or SET DEFAULT TO 9): the tables; every file; another drive
- SET DATE TO "2026-12-26": what DATE() says
- SET COLOR TO 1,6, SET TALK ON: ink and paper; programs report too
- @ 5,10 SAY X, @ 5,10 GET X, READ: a form (below)
- CLEAR, HELP, QUIT (or EXIT, BYE)

Which records: ALL, NEXT 5, RECORD 3, REST, FOR a condition, WHILE a condition. REPLACE, DELETE and RECALL without one do the current record only; LIST, COUNT, SUM and AVERAGE do all.

## Values

Numbers are decimal and exact, to 14 digits: 0.1+0.2 is 0.3. A division gives four decimals. Too big a number is an error, never a wrong answer. Text stands in "..." or '...'; dates look like 2026-12-26.

`+ - * / ^` compute, `+` joins text, `$` is "contained in", `= # <> < > <= >=` compare, `.AND. .OR. .NOT.` combine. "Kranj" = "Kr" is true: the left one begins with the right one. Capitals count; UPPER(NAME) = "ANA" finds both.

- text: TRIM LTRIM UPPER LOWER SUBSTR(T,FROM,N) LEFT RIGHT AT(WHAT,IN) LEN SPACE REPLICATE CHR ASC
- numbers: INT ROUND(X,N) ABS MOD MAX MIN STR(X,WIDTH,DECIMALS) VAL
- dates: DATE() TIME() YEAR MONTH DAY CTOD("2026-12-26") DTOC DTOS
- the table: RECNO() RECCOUNT() EOF() BOF() DELETED() FOUND()
- others: IIF(COND,A,B) INKEY() TYPE(X)

A field and a variable of one name: the field; `M->NAME` is the variable.

**Dates and days**: `DUE + 14` and `DUE - 14` are dates, `DATE() - DUE` the days between, so `LIST NAME, DATE()-DUE FOR DUE < DATE()` shows what is late and by how much. An empty date stays empty.

## Programs

A program is a text file, NAME.XB64, written in txed64 (saved as text, not as a BASIC program). DO NAME runs it. TIMES.XB64:

```
* the table of seven
n = 1
do while n <= 10
   ? n, "x 7 =", n*7
   n = n + 1
enddo
```

IF / ELSE / ENDIF, DO WHILE / LOOP / EXIT / ENDDO, DO CASE / CASE / OTHERWISE / ENDCASE; PROCEDURE NAME ... RETURN, called with DO NAME; ACCEPT "text" TO X (text), INPUT "text" TO X (a value), WAIT TO X (a key); @ 5,10 SAY X prints at a row and column; * or && begins a note; a ; at the end joins the next line.

## Forms

```
who = space(16)
age = 0
clear
@ 5,2 say "Name" get who picture "!XXXXXXXXXXXXXXX"
@ 7,2 say "Age " get age picture "999" range 1,120
read
? trim(who), age
```

GET shows a variable or a field of the current record as a field to type in; READ lets you fill in all of them, up to 24. RETURN and CRSR down go to the next, CRSR up back, F3 to the first. RETURN on the last one or F5: done. RUN/STOP: done too, the one you were typing in as it was. CLEAR drops the GETs without a READ, CLEAR GETS leaves the screen as it is.

The variable must be there first; a text is as long as it is (SPACE(20) for an empty one) or as its PICTURE. In a number the first digit you type empties it.

PICTURE for a text, a sign for each character: `9` a digit, `#` a digit, a point or a minus, `A` a letter, `N` a letter or a digit, `!` anything, made a capital, `X` anything; other signs stay where they are: "999-9999". "@!" makes all of it capitals. For a number, 9s and a point: "999.99". SAY takes a PICTURE too. RANGE 1,120 is for numbers; a number not touched is not tried.

An error shows its line: `?NO SUCH NAME IN LINE 12`.

## On the disk

FRIENDS.XB64, an address book with a menu, on FRIENDS.DBF; ADDRESS.XB64, the same table with a form and BROWSE; DECADES.XB64, a record collection in bars, on RECORDS.DBF; SETLIST.XB64, a band's songs: which to play and how long it takes, on SONGS.DBF; WORDS.XB64, learning words (Slovene: put in your own), on WORDS.DBF; BUDGET.XB64, money in and out, by kind and by month, on BUDGET.DBF; LOANS.XB64, who has what of yours and how late it is, on LOANS.DBF; GUESS.XB64, a game. The people and records are made up. In COBOL's folder PEOPLE.DBF, 150 people: `use people`.

## Not in this version

INDEX and SEEK, SORT, two tables at once, parameters, macros (&), memo fields, tables bigger than the memory (about 18500 bytes, 32 fields).
