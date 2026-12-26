# run64 XBASE

run64 XBASE is a small dBase III for the C64, part of run64. dBase (1980) was how small shops, clubs and offices kept their lists on the first personal computers: a dot on the screen, and you ask.

A table is a list with columns: people, records, plants. XBASE keeps it in a .DBF file, the same as dBase's: a PC's spreadsheet opens it, and so does run64 COBOL.

## Starting

Choose XBASE in Bench and press RETURN, or a .DBF file to open it in XBASE. In CLI or imon: `XBASE`, `XBASE FRIENDS` (uses FRIENDS.DBF) or `XBASE DECADES.XB64` (runs a program).

A dot appears. Type this, with RETURN after each line:

```
use friends
list
list name, city for city = "Kranj"
? 2+2
```

CRSR up to a line and RETURN gives it again. F1 DO, F2 DIR, F3 LIST, F4 DIR *, F5 USE, F6 EDIT, F7 HELP, F8 CLOSE. RUN/STOP stops a list or a program; RUN/STOP + RESTORE brings the dot back.

## A table of your own

```
create plants (name c 12, height n 5 1, planted d, alive l)
append
```

Or `create plants` alone: it asks for a field a line. C is text (up to 254), N a number (up to 14 wide, then its decimals), D a date, L yes or no (T or F).

APPEND shows a form. Type, RETURN goes to the next field and, after the last, to the next record; RETURN on an empty form ends it. In a form: CRSR up and down between the fields, left and right in one, DEL, INST, HOME, CLR empties the field, F3 and F5 the record before and after, RUN/STOP ends.

**Your changes are in memory until you say CLOSE** (or USE another, or QUIT): then the file is written, the old one kept until the new one is whole.

## Commands

Four letters are enough: `disp`, `repl`.

- USE NAME, USE, CLOSE: opens a table; writes and closes it
- LIST, DISPLAY: every record; the current one
- LIST NAME, AGE*2 FOR AGE > 10: some columns, some records
- LIST OFF, LIST STRUCTURE, LIST MEMORY: without the numbers; the fields; the variables
- GO 5, GO TOP, GO BOTTOM, SKIP, SKIP -1: moves to a record
- LOCATE FOR CITY = "Kranj", CONTINUE: finds one; the next one
- APPEND, APPEND BLANK, EDIT, EDIT 5: a new record; changes one in a form
- REPLACE AGE WITH AGE+1, CITY WITH "Bled": changes the current record
- DELETE, RECALL, PACK, ZAP: marks it (*), unmarks it; the marked gone; all gone
- COUNT, SUM AGE, AVERAGE AGE: over all records; TO X keeps it
- X = 5, STORE 5 TO X, Y, RELEASE X: variables
- ? X, Y and ?? X: prints; on the same line
- DIR, DIR *, DRIVE 9: the tables; every file; another drive
- SET DATE TO "2026-12-26": what DATE() says
- SET COLOR TO 1,6, SET TALK ON: ink and paper; programs report too
- CLEAR, HELP, QUIT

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

An error shows its line: `?NO SUCH NAME IN LINE 12`.

## On the disk

FRIENDS.XB64, an address book with a menu, on FRIENDS.DBF; DECADES.XB64, a record collection in bars, on RECORDS.DBF; GUESS.XB64, a game. The people and records are made up. In COBOL's folder PEOPLE.DBF, 150 people: `use people`.

## Not in this version

BROWSE, INDEX and SEEK, SORT, @ ... GET and READ, two tables at once, parameters, macros (&), memo fields, tables bigger than the memory (about 23000 bytes, 32 fields).
