# xBase: a language with a dot prompt

**Built: XBASE 0.02**, a simple version (release 0.85; the user: "make a simple version of xbase as well"): [As built](#as-built-001). The rest of this page is the design it came from.

The user (2026-12-19): "dbase language is a fun idea too, but do the preliminary design only for now". Below: what dBase II and III were, then run64's xBase: a small dBase III on the C64 (and the C128 in 40 or 80 columns), its tables in `.DBF` files shared with COBOL's `.DBF` support (built, release 0.80: [cobol/README.md](../languages/cobol/README.md#dbf-files-release-080); the languages: [LANGUAGES.md](LANGUAGES.md)).

Written from memory, as [MML.md](MML.md) was: items marked **(?)** are to be checked against the manuals and a real `.DBF` before the reader is coded.

## 1. dBase II and III

**dBase II** (Ashton-Tate, 1980; from Wayne Ratliff's Vulcan; there was no dBase I): a database for CP/M-80, later MS-DOS. It ran on the **C128's CP/M mode** (CP/M 3.0, the Z80) from 1571 or 1581 disks; it is copyrighted, so it is not on our disks (a user's own copy runs in VICE's x128). **dBase III** (1984) and **III PLUS** (1985) were MS-DOS only; they set the language that Clipper, FoxBase and later xBase dialects followed.

**The dot prompt.** A `.` and a command typed, run at once; the same commands in a program file. `SET TALK ON` reports what a command did (`5 RECORDS REPLACED`).

| Kind | Commands |
| --- | --- |
| tables | `USE name [INDEX ...]`, `CLOSE`, `CREATE name` (a screen of fields), `MODIFY STRUCTURE`, `COPY TO`, `APPEND FROM`, `ZAP` |
| moving | `GO n`, `GO TOP`, `GO BOTTOM`, `SKIP [n]`, `LOCATE FOR cond` / `CONTINUE`; `RECNO()`, `EOF()`, `BOF()` |
| looking | `LIST`, `DISPLAY [ALL] [fields] [FOR cond] [WHILE cond]`, `?` an expression |
| changing | `APPEND` (a form for a new record), `APPEND BLANK`, `EDIT [n]` (a form), `BROWSE` (a full-screen table), `REPLACE field WITH expr [FOR ...]`, `DELETE` / `RECALL` (a mark), `PACK` (the marked ones gone) |
| order | `INDEX ON expr TO file`, `SET INDEX TO`, `FIND text` / `SEEK expr` (by the index), `REINDEX`, `SORT ON field TO file` (a sorted copy), `SET FILTER TO cond` |
| sums | `COUNT [FOR]`, `SUM fields`, `AVERAGE fields` [`TO` variables] |
| variables | `STORE expr TO name` (dBase II and III), `name = expr` (III), `RELEASE`, `SAVE TO` / `RESTORE FROM` (a `.MEM` file); fields shadow variables (`M->NAME` the variable) |
| forms | `@ row,col SAY expr [PICTURE p]`, `@ row,col GET var [PICTURE p] [RANGE a,b]`, `READ` (the GETs filled), `CLEAR`; a `.FMT` file of them for EDIT and APPEND |
| programs | `DO name` runs `NAME.PRG`; `IF/ELSE/ENDIF`, `DO WHILE/ENDDO` (`LOOP`, `EXIT`), `DO CASE/CASE/OTHERWISE/ENDCASE`, `PROCEDURE`, `PARAMETERS`, `RETURN`; `ACCEPT`, `INPUT`, `WAIT`; `&name` (a macro: the variable's text put in the line) |
| two tables | `SELECT 1`/`2` (II: PRIMARY, SECONDARY), `SET RELATION TO` (III: 10 work areas) |

**Expressions.** Types C (text), N (numbers), L (`.T.` `.F.`), D (dates, III). Operators `+ - * / ^`, `$` (contained in), `= # < >` and `<>`, `.AND. .OR. .NOT.`; text `+` joins, `-` joins with the trailing spaces moved to the end. Functions (III): `TRIM`, `LTRIM`, `UPPER`, `LOWER`, `SUBSTR`, `LEFT`, `RIGHT`, `AT`, `LEN`, `SPACE`, `REPLICATE`, `STR`, `VAL`, `INT`, `ROUND`, `ABS`, `MOD`, `CHR`, `ASC`, `IIF`, `DATE()`, `DTOC`, `CTOD`, `YEAR`, `MONTH`, `DAY`, `RECNO()`, `RECCOUNT()`, `EOF()`, `BOF()`, `DELETED()`, `FOUND()`, `TYPE`. dBase II had fewer, some as signs: `$(s,n,m)` for SUBSTR, `!(s)` for UPPER, `#` for RECNO, `*` for DELETED **(?)**.

### The files

| | dBase II `.DBF` | dBase III `.DBF` |
| --- | --- | --- |
| first byte | $02 | $03 ($83: with a `.DBT` of memos) |
| header | the record count (2 bytes), the date (M D Y), the record length (2), then 32 field slots of 16 bytes, $0D: 521 bytes, fixed **(?)** | the date (Y-1900 M D), the record count (4), the header's length (2), the record length (2), 20 reserved: 32 bytes; then a 32-byte descriptor a field, $0D |
| a field | name (11, NUL-padded), type, length, its place (2), decimals | name (11), type, 4 reserved, length, decimals, 14 reserved |
| types | C N L | C N L D (`YYYYMMDD`) M (a 10-digit block number in the `.DBT`, 512-byte blocks) |
| a record | a byte (space, or `*` deleted), then the fields as text, fixed width, numbers right-aligned | the same |
| the end | $1A | $1A |

Everything in a record is ASCII text: a `.DBF` is easy to read on any machine, which is why it outlived dBase as an exchange format.

**`.NDX`** (III): a B+ tree in 512-byte blocks; the header: the root block, the block count, the key's length, keys a block, its type (0 text, 1 number), the key expression as text at offset 24 **(?)**; an entry: the left block (4), the record number (4), the key. **Numbers and dates are 8-byte IEEE doubles** in it (?): poor on a 6502.

**Limits** (manuals' figures, from memory):

| | dBase II (CP/M) | dBase III |
| --- | --- | --- |
| fields a record, bytes a record | 32, 1000 | 128, 4000 |
| records a file | 65535 | about a billion |
| a C field, an N field | 254, 63 digits (?) | 254, 19 digits (15 decimals) |
| variables | 64, 1536 bytes (?) | 256, 6000 bytes (?) |
| tables open, indexes a table | 2, 7 | 10, 7 |

## 2. run64's xBase

### What is worth it

The dot prompt as the shell, **dBase III's language** (with II's STORE), the tables in memory. What makes it fun on a C64: CREATE a table in a minute, APPEND a few records in a form, BROWSE them with the mouse, LIST with a FOR, a ten-line `.XB64` that asks and files. Left out: `.DBT` memos and REPORT FORM at first, SET RELATION later, `&` macros later, networks and locks never.

| | run64 xBase | why |
| --- | --- | --- |
| file format | **`.DBF` III** (first byte $03); II's read (?) in a later step | the exchange format: the same file in COBOL, on a PC, in LibreOffice |
| text in the file | ASCII, converted to PETSCII at the screen and the keyboard | a PC reads it unchanged; the C64's lowercase set shows both cases |
| fields, a record | up to 32 fields, up to 254 bytes a record (?) | a C64 screen shows 32; 254 is a drive block, to keep options open |
| records | 65535 (2 bytes; the file's 4 kept) | memory and the REU set the real limit |
| numbers | N fields up to 18 wide, computed with **COBOL's decimal arithmetic** (BCD, no rounding surprises: `0.1 + 0.2 = 0.3`) | the code is there; dBase's own doubles would cost a float package |
| dates | D fields; `DATE()` from the Ultimate's clock, else the date set at start (`SET DATE`) | a C64 has no calendar clock |
| work areas | 1 in step 1; 2 later (`SELECT`) | |

### The tables live in memory

A CBM drive cannot seek in a sequential file (only REL files have records, and the 1541 has no position command for others), so GO 117, SKIP -1 and EDIT need the records at hand:

- **USE** reads the whole `.DBF` through the file API ([FILEAPI.md](FILEAPI.md), `f_read` in blocks): into the free memory, or **into the REU** when there is one (xdos64's REU blocks, [XDOS.md](XDOS.md#the-reu)), the C64 keeping a window of 8-16 records.
- Changes mark the table changed; **CLOSE**, USE of another, QUIT and EXIT write it back whole (`f_write`), the header's count and date updated. A crash loses the session's changes, not the file: it is written as a new file, then the old one scratched and the new renamed (?).
- Too big for memory without an REU: `?TABLE TOO BIG (REU)`; LIST and COUNT could stream it later (step 5).
- Later: the Ultimate's file access can seek (its SD card and USB), so a big table there need not be loaded.

What fits, on a C64 without an REU (guesses): about 22 KB for the table, so an address book of 300 records of 70 bytes, or 500 records of 40. With an REU: as many as the REU holds, to 65535.

### Indexes: our own, simple

**Recommended: not `.NDX`.** A run64 index, `NAME.IX64`: the key expression as text, then the keys in order, each with its record number (2 bytes); text keys as they are, numbers and dates as fixed-width text (dBase's own trick, `STR(N,8)` or `DTOS`). It is read whole with the table (memory or the REU), searched by halves for FIND and SEEK, kept in order on APPEND and REPLACE, written on CLOSE. Its header has the table's record count and date: a stale index is rebuilt by itself (`REINDEX` without asking). A B+ tree pays off on a disk you seek in; ours does not seek, so it would be only bigger. A PC never needs our indexes: the `.DBF` is the exchange, and dBase rebuilds an `.NDX` in a moment.

### One reader and writer, in the runtime

`languages/dbf.inc`, beside `rt.asm` (the languages' shared runtime), used by xBase and by COBOL:

| Call | Does |
| --- | --- |
| `db_open` | the header read, the fields into a table (name, type, width, decimals, offset); the records loaded (memory or REU) |
| `db_get n`, `db_put n` | record n to and from a record buffer |
| `db_append` | a blank record at the end |
| `db_delete n`, `db_recall n`, `db_pack` | the `*` mark; the marked removed |
| `db_field name` | a field's number, width and offset (for COBOL: the FD's items matched by name, else in order) |
| `db_close` | written back if changed; the header's count and date |
| `db_create` | a new file from a field table |

About 1.2 KB, the REU's window 0.3 KB more. COBOL's `.DBF` step (built) has `dbf.inc` without these calls yet (its own record walk does the fields, [In order](#in-order)); xBase adds them.

### BROWSE, EDIT and the forms

- **BROWSE**: the table on the whole screen ([GUI.md](GUI.md#the-screen)): the title bar (the table, the record, `DEL` when marked), a header row of field names, a record a row, the status line; CRSR keys move the cell, RETURN edits it (the field editor below), columns wider than the screen scroll sideways (40 columns on the C64; 80 on the C128's VDC shows twice the fields); **the mouse**: a click picks a cell, a double click edits it, the scroll bar and the wheel move by records, a click on a column's name sorts the view by it (an index for the session). F-keys and the SHIFT+RETURN pop-up: APPEND, DELETE / RECALL (one toggle, lit when marked), GO, FIND, FILTER, QUIT. Deleted records shown dim.
- **EDIT** and **APPEND**: a form of all the fields, one a line (or the `.FMT` file's `@ ... GET`s); PGUP/PGDN (F1/F2 (?)) to the record before and after.
- **`@ r,c SAY ... GET ...`, `READ`**: the GETs are COBOL's `ACCEPT ... AT` fields: the same field editor, and dBase's PICTURE maps onto COBOL's PIC (`"999"`, `"XXXXX"`, `"!"` for capitals, `"99/99/99"`). So **one form module for both** (the field editor and a list of fields with their places and pictures, RETURN and CRSR up/down between them), in the runtime, from COBOL's SCREEN SECTION (built, [cobol/README.md](../languages/cobol/README.md#forms-020)).

### Interpreted, by tokenised lines

As COBOL ([cobol/README.md](../languages/cobol/README.md#how-it-works)): a line is **tokenised** once, then run from its tokens.

- A command word becomes a byte (dBase takes the first 4 letters: `DISP`, `REPL`, so the table matches 4); field names become field numbers when a table is open (else looked up at run time), variable names a slot, numbers BCD ready, text literals counted.
- An expression becomes a little postfix code (operands, operators, function numbers): evaluated on a stack without parsing again.
- In a `.XB64`, `DO NAME` tokenises the file once, linking each `IF` to its `ELSE`/`ENDIF`, each `DO WHILE` to its `ENDDO` and each `CASE` to the next (errors with the line before anything runs: `12 ?ENDDO WITHOUT DO WHILE`). At the dot prompt a line is tokenised and run at once.
- `&name` (later): the line tokenised again with the text in.

### Memory (guesses)

| C64 | |
| --- | --- |
| the runtime (`rt.asm`: the editor's keys, files, the extras) and the interpreter, `dbf.inc`, BROWSE, the forms | $0801-$5800 (20 KB) |
| the `.XB64`'s tokens, the variables (256 at most), the record buffers | $5800-$6800 (4 KB) |
| the table and its index (or the REU's window) | $6800-$B100 (18.5 KB) |
| the tables (tokens, functions, messages) | $B100-$BFE3, as COBOL |

C128 mode: the same build with `C128` ([LANGUAGES.md](LANGUAGES.md#memory)), 5 KB less for the table, the screen it was started on (40 or 80 columns). No room is taken in xdos64 or in the shared areas.

### The extras

The languages' common set ([LANGUAGES.md](LANGUAGES.md#our-own-extras)) in xBase's spelling, as functions and commands: `CLEAR`, `SET COLOR TO b,s`, `@ r,c SAY` (LOCATE and TEXT), `INKEY()` (KEY), `SOUND hz,t`, `WAIT n` (dBase's WAIT asks for a key: `WAIT TIME n` here (?)), `PEEK()`, `POKE`, `SYS`, `DIR` (dBase's own: the `.DBF`s with their counts), `RUN "NAME"` (dBase's `RUN`/`!` ran a DOS command: here a program, and back), `QUIT` (EXIT and BYE too); F1-F8 as the others (F1 `DO`, F3 `LIST`, F5 `USE "`, F7 `HELP`, F2 `DIR`, F8 `SAVE`); RUN/STOP + RESTORE back to the dot prompt, the table written back first.

## Examples (invented data)

An address book, at the dot prompt:

```
. CREATE FRIENDS
  (a form: NAME C 20, CITY C 12, PHONE C 12, BORN D 8)
. USE FRIENDS
. APPEND
  (a form a record; an empty NAME ends it)
. LIST NAME, CITY FOR CITY = "KRANJ"
     2  ANA KOVAL           KRANJ
     5  MARKO PEC           KRANJ
. INDEX ON UPPER(NAME) TO FRIENDS
     6 RECORDS INDEXED
. FIND MARKO
. ? NAME, PHONE, YEAR(BORN)
MARKO PEC            555-0142      1971
. BROWSE
```

A record collection, `RECORDS.XB64`, entered with a form:

```
* RECORDS.XB64: NEW RECORDS FOR THE COLLECTION
USE RECORDS
DO WHILE .T.
   CLEAR
   APPEND BLANK
   @ 2,1 SAY "ARTIST" GET ARTIST
   @ 3,1 SAY "TITLE " GET TITLE
   @ 4,1 SAY "YEAR  " GET YEAR  PICTURE "9999" RANGE 1900,2026
   @ 5,1 SAY "SPEED " GET RPM   PICTURE "99"
   READ
   IF TRIM(ARTIST) = ""
      DELETE
      EXIT
   ENDIF
ENDDO
PACK
COUNT FOR RPM = 45 TO SINGLES
? "SINGLES:", SINGLES, "OF", RECCOUNT()
```

A report by decade, with a procedure:

```
* DECADES.XB64
USE RECORDS
D = 1950
DO WHILE D < 2030
   COUNT FOR YEAR >= D .AND. YEAR < D + 10 TO N
   IF N > 0
      DO BAR WITH D, N
   ENDIF
   D = D + 10
ENDDO
RETURN

PROCEDURE BAR
PARAMETERS DEC, CNT
? STR(DEC,4) + "S " + REPLICATE("*", CNT)
RETURN
```

## Bench and the other programs

| From | How |
| --- | --- |
| **Bench** | `.DBF/R` and `.XB64/R` claimed in XBASE's apps line ([MINIBENCH.md](MINIBENCH.md)): RETURN on a `.DBF` runs `USE` and `BROWSE`; on a `.XB64`, `DO` it; the menu's OPEN on a `.XB64` loads it to edit (`MODIFY COMMAND`), on a `.DBF` stops at the dot prompt with it in use |
| **COBOL** | the same `.DBF` files through `dbf.inc`; a COBOL program and an xBase session share a table |
| **txed64** | `MODIFY COMMAND NAME` runs txed64 on `NAME.XB64` and comes back (the languages are shells, [LANGUAGES.md](LANGUAGES.md#as-shells)); the dot prompt's own line editor for short ones |
| **the PC** | `tools/dbf.py`: `.DBF` to and from CSV, the example tables built for the disk |

## As built (0.01)

[README](../languages/xbase/README.md), [manual](../languages/xbase/manual.md). Step 2 but for BROWSE's kind of screen, and most of step 3: the dot prompt, `USE CLOSE CREATE LIST DISPLAY GO SKIP LOCATE CONTINUE APPEND EDIT REPLACE DELETE RECALL PACK ZAP COUNT SUM AVERAGE`, variables, 39 functions, `.XB64` programs with `IF`, `DO WHILE`, `DO CASE`, `PROCEDURE`, `ACCEPT INPUT WAIT`, `@ SAY`. 76 blocks, 23,006 bytes for the table and the programs.

**Since (0.02): `BROWSE`, `@ GET` and `READ`.** 93 blocks, 18,209 bytes for the table and the programs.

- **BROWSE**: title (the table, the field, its type), names, 20 records, the status line; the current record's cell reversed. CRSR, F3/F5, HOME, C= + F1 F3 F5 F7; RETURN or typing edits in place, RETURN or CRSR keeps, RUN/STOP gives up; DEL the mark; RUN/STOP or ← ends. A column is as wide as its field or its name, 37 at most (a wider text scrolls while it is typed). Not of the design: the mouse, sorting by a column, a pop-up, APPEND from it, `BROWSE FIELDS`.
- **`@ r,c [SAY x [PICTURE p]] [GET v [PICTURE p] [RANGE a,b]]`**, `READ`, `CLEAR GETS`: 24 GETs, variables or fields; PICTURE `9 # A N ! X`, `@!` and signs of its own for texts, 9s and a point for numbers. As dBase: a RANGE is tried only when the number was changed, `SAY` then `GET` a space apart. Other than dBase: a full field does not go on by itself, CRSR down stays on the last one.
- **One field editor** for EDIT, BROWSE and READ, grown from EDIT's; not shared with COBOL's.

Other than designed:

- **No tokens**: read from the text each time; simpler, slower in long loops.
- **Its own numbers**: 48 bits and a decimal scale (14 digits), not COBOL's 32 bits.
- **Records to 4,000 bytes**, as dBase's, not 254; N fields to 14 wide in CREATE.
- **LIST** puts the fields that do not fit in 40 columns on a second row, whole.
- **Bench** claims `.DBF` and `.XB64`: RETURN on a program runs it.
- Written its own way, not through `dbf.inc` (COBOL's is tied to its items).

**Not yet**: INDEX and SEEK, SORT, two tables, `PARAMETERS`, macros, memos, the REU, C128 mode.

## In order

| Step | What | Size |
| --- | --- | --- |
| **1** | `tools/dbf.py` and `languages/dbf.inc`, first used by **COBOL's `.DBF` support** (`PEOPLE.DBF`, the forms example on it). **Built** (release 0.80, [cobol/README.md](../languages/cobol/README.md#dbf-files-release-080)): no `db_*` calls yet, COBOL's record walk does the fields; written via a temporary file at CLOSE, not memory; EDITDBF, POLYDBF | host; 1.7 KB in COBOL (dbf.inc 1570 bytes) |
| **2** (**built**, 0.01) | XBASE: the dot prompt, USE/CLOSE, LIST/DISPLAY/`?`, GO/SKIP, APPEND/EDIT (plain forms), REPLACE, DELETE/RECALL/PACK, LOCATE/CONTINUE, COUNT/SUM/AVERAGE, variables, expressions and 25 functions, CREATE; the table in memory | 16 KB with the runtime |
| **3** (**partly**, 0.01, GET and READ 0.02: not PARAMETERS, MODIFY COMMAND) | programs: `.XB64`, DO, IF, DO WHILE, DO CASE, PROCEDURE/PARAMETERS; `@ SAY GET`/READ; MODIFY COMMAND | 4 KB |
| 4 (BROWSE **built**, 0.02, by keys) | BROWSE with the mouse; INDEX ON (`.IX64`), FIND/SEEK, SET FILTER, SORT; the REU for big tables | 3.5 KB |
| 5 | two work areas and SET RELATION, `&` macros, memos (`.DBT`), dBase II files read, streaming for tables bigger than memory, simple reports | 3 KB |

## Open questions

| Question | Recommended |
| --- | --- |
| The name | **XBASE** (`XBASE.R64`, XBASE128; "RUN64 XBASE"): dBASE is a trademark; or DOT, after its prompt |
| The program files' extension | **`.XB64`** (the user, 2026-12-26: ".prg is not a good extension for xbase programs"; it is the C64's word for a program); dBase's own is `.PRG`: rename one that comes from a PC |
| Indexes: `.NDX` or our own | our own `.IX64` (above); `.NDX` only if a user brings indexes from a PC, which nobody does |
| Text in `.DBF` files: ASCII or PETSCII | ASCII, converted at the screen: the files then open on a PC as they are |
| Tables bigger than memory without an REU | refused in steps 2-4 (`?TABLE TOO BIG (REU)`); streaming in step 5 |
