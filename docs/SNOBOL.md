# SNOBOL: a language for text, with patterns

**Steps 1 to 4 built** (0.01, [languages/snobol](../languages/snobol/README.md)). The rest is a design: [As built](#as-built) says where they differ. **RUN64 SNOBOL** (`SNOBOL.R64`; C128 mode: `SNOBOL128`): a subset of SNOBOL4, the string language whose patterns are values, built and stored like numbers, with our REGEX engine as one more kind of pattern. A run64 app and shell like the other languages ([LANGUAGES.md](LANGUAGES.md)), sharing their editor, runtime and file API. Written by us from the language's features as commonly known; no SNOBOL4 implementation's source (SPITBOL, CSNOBOL4) or manual's text is copied, the examples are ours. "Should" is required, "could" a suggestion.

## What it is

- **Text processing on our own files**: word counts, a file converted line by line, a report from a `.DAT`, a `.CHK` list made from a list of names, filters for txed64's and READ's texts. What BASIC does slowly with `MID$` and loops, a pattern does in one statement.
- **One statement form**: `label  subject  pattern = replacement  :S(yes)F(no)`, every part but the subject optional. A statement **succeeds or fails**; failure is not an error, it is how a program branches (a read past the end fails, a pattern that does not match fails).
- **Patterns are values**: `WORD = SPAN(LETTERS)` makes a pattern and keeps it in a variable; `WORD ' ' WORD` puts two together; `|` gives a choice. A program builds its grammar from parts, then matches with it.
- **The name**: SNOBOL, files `NAME.SNO` (PETSCII SEQ, USR read too). Nothing on our disks or in the docs uses `SNOBOL` or `.SNO` (checked: `disks/`, `data/`, `docs/`, the languages' folder).

## A short session and programs

At the prompt a statement without a number runs at once (the other languages' READY):

```
X = 'ABRACADABRA'
X 'CAD' = '-'
OUTPUT = X
ABRA-ABRA
OUTPUT = SIZE(X) * 2
18
```

**A word count** of a text file (`&LCASE`, `&UCASE`: PETSCII's two sets of letters, [REGEX.md](REGEX.md#the-syntax)):

```
* WORDS.SNO: HOW MANY WORDS, AND EACH ONE HOW OFTEN
        INPUT(.LINE, 'STORY.TXT')               :F(NOFILE)
        LETTER = &UCASE &LCASE "'"
        WORD = BREAK(LETTER) SPAN(LETTER) . W
        COUNT = TABLE()
READ    TEXT = LINE                             :F(SHOW)
NEXT    TEXT WORD =                             :F(READ)
        W = REPLACE(W, &LCASE, &UCASE)
        COUNT<W> = COUNT<W> + 1
        N = N + 1                               :(NEXT)
SHOW    OUTPUT = N ' WORDS'
        LIST = CONVERT(COUNT, 'ARRAY')          :F(END)
PRINT   I = I + 1
        OUTPUT = RPAD(LIST<I,1>, 14) LIST<I,2>  :S(PRINT)F(END)
NOFILE  OUTPUT = 'NO STORY.TXT'
END
```

**Replacing in every line**, one file into another:

```
        INPUT(.IN, 'NOTES.TXT')
        OUTPUT(.OUT, 'NOTES2.TXT')
LOOP    L = IN                                  :F(END)
FIX     L 'COLOUR' = 'COLOR'                    :S(FIX)
        OUT = L                                 :(LOOP)
END
```

**A pattern built from parts and stored**: dates as `19.12.2026` turned round to `2026-12-19`:

```
        NUM  = SPAN('0123456789')
        DATE = NUM . D '.' NUM . M '.' NUM . Y
        LINE = POS(0) DATE ' ' REM . REST
LOOP    L = INPUT                               :F(END)
        L LINE = Y '-' M '-' D ' ' REST
        OUTPUT = L                              :(LOOP)
END
```

**REGEX inside a pattern**: the addresses in a text, the regex compiled once when `MAIL` is made (`\` is the £ key):

```
        MAIL = REGEX('\w+@\w+(\.\w+)+') . ADDR
LOOP    L = INPUT                               :F(END)
        L MAIL                                  :F(LOOP)
        OUTPUT = ADDR                           :(LOOP)
END
```

## What is in (a SNOBOL4 subset)

- **Types**: strings, integers, patterns, arrays (`ARRAY('10')`, `ARRAY('3,4')`, `A<I,J>`), tables (`TABLE()`, `T<'KEY'>`), names (`.X`, for `INPUT` and `.` assignment). `DATATYPE(X)` says which.
- **Operators**: concatenation by a blank, `+ - * / **`, unary `-`, `|`, `.` (assign on success) and `$` (assign at once), `@X` (the cursor), `*X` (a pattern taken when the match gets there: recursive patterns), unary `$` (the variable named by a string), `&` keywords.
- **Gotos**: `:(L)`, `:S(L)`, `:F(L)`, `:S(A)F(B)`, `:($X)` (a label computed); `END`, and `RETURN`, `FRETURN` in functions.
- **Pattern functions**: `LEN ANY NOTANY SPAN BREAK POS RPOS TAB RTAB REM ARB ARBNO BAL FAIL ABORT FENCE SUCCEED`, and ours: `REGEX`.
- **Functions**: `SIZE DUPL REPLACE TRIM REVERSE SUBSTR LPAD RPAD` (the last three from later dialects), `INTEGER CONVERT DATATYPE`, `IDENT DIFFER EQ NE LT LE GT GE LGT`, `ARRAY TABLE`, `DEFINE` (functions with arguments and locals, recursion: `DEFINE('FACT(N)')`), `INPUT OUTPUT ENDFILE DETACH`, `CHAR ORD` (ours).
- **Keywords**: `&ANCHOR` (match at the start only), `&TRIM` (trailing blanks off what `INPUT` reads), `&STLIMIT &STCOUNT` (statements), `&ALPHABET &UCASE &LCASE`, `&MAXLNGTH`, and ours, `&MATCHLIMIT` (the matcher's steps, below).
- **Source form**: a label in column 1, a statement after a blank; `*` in column 1 a comment; `+` in column 1 continues the line before; `;` between statements on one line.

**Left out at first**: `CODE` and `EVAL` (a program made at run time: step 4, cheap here since statements are compiled at `RUN` anyway), real numbers (step 4, on the BASIC ROM's FAC as CALC and FORTH's plan, each routine listed in [ROM.md](ROM.md)), `DATA` (record types: step 4), `OPSYN`, `APPLY`, `LOAD`'s external functions, `NRETURN`, `TRACE`, the full keyword set (`&FULLSCAN` is always on, below), the binary `?` match operator, `SETEXIT`.

## The user interface: as the other languages

- **The editor** is comp.asm's ([languages/README.md](../languages/README.md#the-editor)): a numbered line is stored, `LIST`, `RENUM`, `NEW`, `RUN` (F1), `LOAD`/`SAVE` (F5, F8; `.SNO` added, the file worked on remembered), `DIR` (F2), `DRIVE 9`, `HELP` (F7), `RUN "NAME"`, `BYE` (`EXIT`, `QUIT`). After the number and one blank comes column 1: `30 LOOP L = IN :F(END)` has the label `LOOP`, `30  L = IN` none. A line without a number runs at once as a statement (a calculator, a test of a pattern); the editor's commands are taken first only when the line is that command alone.
- **Errors**, BASIC-style with the line: `?UNDEFINED LABEL NEXT IN 70`, `?ILLEGAL TYPE IN 40` (an integer where a pattern goes is turned into its string; a table added to a number is not), `?NO SUCH FUNCTION`, `?OUT OF MEMORY`, `?MATCH TOO LONG IN 120`, `?STATEMENT LIMIT` (`&STLIMIT`). An error ends the run and goes to READY with the variables kept, so `OUTPUT = N` shows how far it got.
- **RUN/STOP + RESTORE**: rt.asm's NMI, as the others: the screen, the SID, the IRQ put back, files closed, READY, the source and variables kept. RUN/STOP alone stops a run between statements and in long matches (the matcher tests it every 256 steps).
- **Bench**: `22 REMX .SNO/R`: RETURN loads and runs, OPEN loads ([LANGUAGES.md](LANGUAGES.md#as-shells)). `SNOBOL NAME /R /Dn` as the others' arguments. A program that only filters files could later be run from CLI with its file names: `SNOBOL WORDS STORY.TXT` puts `STORY.TXT` in `&ARG` (ours).

## Files: INPUT and OUTPUT

A variable is **associated** with a file: each time the program reads it, a line comes in; each time it is given a value, a line goes out. `OUTPUT` (the screen) and `INPUT` (a line typed) are there from the start.

| Call | Does |
| --- | --- |
| `INPUT(.L, 'NAME')` | `L` reads `NAME`, a line a reference; fails at the end (and the statement with it); fails at once when there is no such file |
| `OUTPUT(.L, 'NAME')`, `OUTPUT(.L, 'NAME', 'A')` | each value given to `L` written as a line (replacing the file: scratched first, as `SAVE`; `'A'` appends) |
| `INPUT(.D, '$')`, `'$:*.SNO'` | the directory: a line a file, `NAME,TYPE,BLOCKS` (`common/fdir.inc`'s record, so the same on every drive) |
| `ENDFILE(.L)`, `DETACH(.L)` | the file closed; the variable an ordinary one again |
| `PROG:`, `9:NAME`, `MUSIC:` | names as the file API resolves them ([FILEAPI.md](FILEAPI.md#names-and-assigns)) |

Through the file API (`f_open`, `f_read` a 256-byte block at a time, `f_write`, `f_close`, `f_dir`; rt.asm's, xdos64's library when there, else the stub). Lines end at CR; an LF after it is dropped (a PC's text reads as well). Four files open at once (a 16-byte FCB and a 256-byte buffer each). `INPUT` and `OUTPUT` keep their screen meaning unless associated again.

## How it works

- **Statements compiled at `RUN`** (as COBOL tokenizes): each line into a short postfix code (push a variable, a literal, call a function, concatenate, match, assign, goto) in the heap's lower end; labels into a table. The source is read once; a loop runs from the code, not the text. An immediate line is compiled the same way and thrown away.
- **Values**: a 4-byte descriptor, a type byte and 3 bytes: an integer, or the address of a heap object (a string, a pattern node, an array, a table). Variables: a hash table of names (64 chains), each holding a descriptor and its flags (associated with a file, a keyword).
- **Strings**: counted (2 bytes of length), immutable, on the heap; the longest `&MAXLNGTH`, 8192 by default and at most 32767. The null string is one shared value. Literals stay in the compiled code and are not copied until changed.
- **Integers: 24 bits** (recommended), -8388608 to 8388607: a character count of a whole 1581 disk (800 KB) fits, the descriptor stays 4 bytes, and SNOBOL programs do little arithmetic, so its speed hardly counts.
- **Case**: names are folded (`count` is `COUNT`) and shown in capitals, as SNOBOL was written; the C64's upper-case screen suits it. Strings keep both cases; `&UCASE`, `&LCASE` hold PETSCII's.

### The pattern matcher

- **A pattern is a tree of nodes** in the heap: a leaf for each primitive (a literal, `LEN 3`, `SPAN` with its set, `REGEX` with its program), `CAT` and `ALT` with two children, `ASSIGN` (`.` or `$`) with a child and a name, `DEFER` with a name (`*X`), `ARBNO` with a child. A set for `ANY NOTANY SPAN BREAK` is made into a 32-byte bitmap once, when the pattern is made, so a character is one bit test.
- **The cursor** is a place in the subject (0 to its length). Each node tries to move it on; `CAT` tries its left child, then its right from where the left ended.
- **Backtracking with a stack**: a node with other ways to go (`ALT`'s right child, `ARB` one character longer, `ARBNO` once more, `SPAN` never: it takes the longest) pushes a choice point (the node, the cursor, its state); on failure the top one is popped and tried. `.` assignments are recorded on a list and made only when the whole match succeeds; `$` ones at once. `FENCE` and `ABORT` cut the stack.
- **Unanchored** matches try every start from 0 on, unless `&ANCHOR` is 1. No "quick scan" heuristics (SNOBOL4's shortcuts that skip starts by counting lengths, and surprise with side effects): every start is tried, simple and predictable.
- **The bound**: every node entered is a step; at `&MATCHLIMIT` (20000 by default, about 1-2 s) the statement ends with `?MATCH TOO LONG IN 120`, not a hang; the choice stack is 256 entries (1.5 KB): `?MATCH TOO DEEP`. A loop that matches nothing (`ARBNO('')`, `*X` calling itself at the same cursor) is stopped as REGEX stops `(a*)*` ([REGEX.md](REGEX.md#the-engine)).

### The regex bridge

- `REGEX('[0-9]+')` calls `rx_compile` once and keeps its program (at most 224 bytes) in the pattern node; a bad regex is an error at that statement, with the place (`?REGEX: UNCLOSED ( AT 7 IN 30`).
- **Matching**: the program copied into `rx_prog` (cheap: 224 bytes at most), the subject from the cursor given to `rx_exec`, tried at the cursor only; the cursor moves to the match's end. regex.inc needs one small addition for that: a flag to try `rx_start` alone instead of each start on (a few bytes; its tests extended).
- **Atomic**: a regex gives one way (its first, as Python's would) and is not retried for other lengths when the rest of the pattern fails; the regex's own `*?` and `{n,m}` choose inside it. `rx_limit` takes the steps left of `&MATCHLIMIT`.
- **Limits**: `rx_exec` sees at most 254 bytes from the cursor (lines of text are shorter); groups are not given back at first (`REGEX(P) . X` takes the whole match; groups into an array: step 4).
- **Shared as an include**: `common/regex.inc` as REGEX's app includes it (`RX_ZP` 2 bytes of zero page): 2306 bytes of code, 584 of variables.

### The heap and its collector

- **One heap** for everything made at run time: strings, pattern nodes, arrays, tables, the compiled statements below them. Objects carry a 4-byte header (type, length, and a word for the collector).
- **Compacting mark-sweep** (recommended): mark from the roots (the variables, the descriptors on the evaluation stack, the choice stack, the open files' names), then slide every live object down (forwarding addresses in the header's word), then fix every pointer. No free lists, no fragmentation, allocation is a pointer moved up. A guess: 0.3-0.6 s for a full 20 KB heap at 1 MHz; a word count of a long text collects now and then, not each line.
- **ALJABR64's collector** (built, step 1: [aljabr/README.md](../languages/aljabr/README.md)) is its own: 4-byte cells marked by pointer reversal, a byte heap slid together, no sweep. SNOBOL's objects vary in size, so its collector is written for them; what could be shared is the byte heap's compaction.

## Memory (guesses)

| C64 | |
| --- | --- |
| the runtime (rt.asm's start, end, NMI, files), the editor and arguments (comp.asm's, as FORTH borrows them) | $0801-$1800 (about 4 KB) |
| the interpreter: the compiler of statements, the evaluator, functions, the matcher, the collector | $1800-$3E00 (8-10 KB) |
| regex.inc (step 3) | $3E00-$4800 (2.9 KB with its variables) |
| the heap: compiled statements, then strings, patterns, tables | $4800-$9000 (18 KB) |
| the stacks (evaluation, choices), the hash table, four files' buffers and FCBs | $9000-$9800 (2 KB) |
| the source | $9800-$BF00 (9983 bytes, as FORTH 0.02; a fixed split at first) |

BASIC's ROM out while it runs (R6510), so the zero page $02-$8F is free for the interpreter's pointers; KEEP, $0300, the launcher and $C000-$CFFF left alone ([MEMORY.md](MEMORY.md)). **C128 mode** (built, [SNOBOL128](../languages/snobol/README.md#snobol128)): the same build at $1C01; the source in bank 1 while `RUN` runs. **With an REU**: big tables or a whole file held there (later).

## Speed at 1 MHz (estimates)

- A statement's dispatch about 1000 cycles (1 ms); a literal compared or a `SPAN` stepping 20-40 cycles a character; a table lookup (hash, compare) about 1 ms.
- The word count above on a 10 KB text (about 2000 words, 250 lines): some 4 ms a word, 8-10 s, against perhaps 2 minutes in BASIC V2 with `MID$`. Reading the file: 30 s on a 1541 (3 ms a byte, [languages/README.md](../languages/README.md#the-editor)), a few with JiffyDOS: the disk is the slow part, as for FORTRAN.
- Measured, when built, beside the others' benchmarks ([LANGUAGES.md](LANGUAGES.md#benchmarks)); a text benchmark (WORDS on a fixed file) added for all.

## Decisions (the user, 2026-12-19: "Take both")

| Question | Decided |
| --- | --- |
| The name | **SNOBOL** (`SNOBOL.R64`, "RUN64 SNOBOL"), files `.SNO`: no clash on our disks |
| Integers: 16, 24 or 32 bits | **24 bits**: big enough for file sizes, a 4-byte descriptor |
| Real numbers | not at first; step 4 on the BASIC ROM's FAC |
| Statements: interpreted from the text, or compiled at `RUN` | **compiled at `RUN`** into postfix code: loops run fast, errors of form found before the run starts |
| The collector | **compacting mark-sweep**, one heap |
| Backtracking: unbounded as SNOBOL4, or bounded | **bounded**: `&MATCHLIMIT` steps and a 256-entry stack, each with its own message; never a hang |
| SNOBOL4's quick-scan heuristics | **left out** (always a full scan): predictable |
| A regex inside a pattern: atomic, or retried for other lengths | **atomic** at first (simple, as REGEX's engine works) |
| Labels in the editor: column 1 after the number and a blank, or a label guessed | **column 1** as SNOBOL's: the file is plain SNOBOL text |
| `.SNO` files: with the editor's numbers, or without | **without** (SNOBOL's own form, readable on a PC); LOAD numbers them 10, 20, ... |
| Names: case folded, or as typed | **folded**, shown in capitals; strings keep case |
| `CODE`/`EVAL`, `DATA` | step 4 |

## As built

- **Memory**: no fixed split. The source ($80EB up), its code and the heap grow up, the variables down from $BF00: 15,892 bytes for all of it. SNOBOL itself is 18 KB with regex.inc (guessed: 8-10), the editor and runtime 8.5 KB.
- **Step 2** took 2.2 KB, step 3 3.2 KB: regex.inc 2.0 KB of code (its single bytes in the zero page) and 0.5 KB of variables, `REGEX` and the directory 0.9 KB, less what was shortened elsewhere.
- **`REGEX`**: regex.inc unchanged; its one-start flag (`RX_ONCE`) was there already, for VI128. It sees the whole subject up to 254 characters, so `^` and `\b` know what is before the cursor; of a longer one the 254 from one before the cursor on. The message is `?REGEX: ) MISSING AT 7`.
- **Functions**: their frames are in the heap, so recursion goes as deep as there is memory. `NRETURN` is not built. `TIME()` (jiffies) is ours.
- **`/`** is looser than `*`, as in SNOBOL4: `12 / 2 * 3` is 2.
- **`&LCASE`, `&UCASE`**: the C64's own view: capitals $41-$5A, small letters $C1-$DA. An ASCII file's small letters ($61-$7A) are in neither.
- **`'$'`**: the text of the drive's own directory, so `$:*.SNO` is the drive's to answer: a 1541 and a 1581 ignore what is after the `*`.
- **Step 4, the C64's half**, 1.1 KB:
  - `EVAL` and `CODE` (about 430 bytes): their code is an object in the heap and goes when nothing has it. A text that is no program fails; `:<C>` goes to a code; its end is the run's end.
  - `DATA` (about 330): `DATA('NODE(VALUE,NEXT)')`; `VALUE(A)` also where a name is wanted.
  - A regex's groups (about 150): `REGEX(P, .G)`, the array `G` made as soon as the regex matches, as `$` does.
  - `&ARG` (about 195, 82 of them the text): `SNOBOL WORDS STORY.TXT` runs WORDS. A second word means that it is run, without `/R`; what follows the name is the program's own, options too, but `/R` and `/D9` right after the name are ours. `RUN"NAME" ARGS` gives them to a program in the same way.
  - Not built: real numbers, tables in the REU.
- **Step 4, SNOBOL128**: 28,188 bytes; 13,540 bytes for the source and as much for the program and its data, one in bank 1 while the other is worked on ([how](../languages/snobol/README.md#snobol128)). The C64's has 15,892 for both together: a source of 8 KB that is out of memory there runs here. The variables stay after a run here too, which FORTRAN128 and COBOL128 do not need.
- **Demos**: of those below, CIPHER, DIRLIST, CHAT and CAVE, MAIL (the regex above), and TREE and DESK (`DATA`, `EVAL`). MAKECHK, REPORT, PRETTY and MDTXT are not written.
- **A full collection** takes 1.0-1.5 s with 14 KB of small objects in use (guessed: 0.3-0.6).
- The word count and the date examples above run as shown, but for the texts' case.

## In order

| Step | What | Size |
| --- | --- | --- |
| **1** | statements compiled and run, strings, integers, the heap and collector, simple patterns (literals, `LEN ANY NOTANY SPAN BREAK POS RPOS TAB RTAB REM`, concatenation, `\|`, `.`), gotos, the string functions, `INPUT`/`OUTPUT` to the screen and files; READY and immediate lines, errors, RUN/STOP + RESTORE, BYE; HELLO, WORDS | 6-7 KB (+4 KB borrowed) |
| **2** | the full pattern set (`ARB ARBNO BAL FAIL ABORT FENCE SUCCEED`, `$`, `@`, `*X`), `&MATCHLIMIT`; arrays, tables, `CONVERT`; `DEFINE`, `RETURN FRETURN`, recursion; `:($X)`; the test suite | 2-3 KB |
| **3** | `REGEX` patterns (regex.inc, its one-start flag); the editor, `LOAD`/`SAVE`, `.SNO/R` from Bench, the directory as a file; the demos below | 3.5 KB (2.9 of it regex.inc) |
| **4** | `CODE EVAL DATA`, regex groups into an array, `&ARG` from CLI (built); SNOBOL128 with the source in bank 1 (built) | 1.1 KB; the 128's own part 0.6 KB |
| later | real numbers, big tables in the REU | |

## Testing

`languages/snobol/tests.py` on `../sim.py` (py65, the fake KERNAL and drive), as the others: a statement, what it prints, whether it failed; every pattern primitive with its edge cases (`LEN(0)`, `TAB` behind the cursor, `BAL` on `(A)(B`), backtracking through `ARB` and `|`, `.` undone when a match fails, the bound's two messages, the collector run on purpose mid-loop with tables alive. REGEX's 136 cases (`make regextest`) again through `REGEX(...)`. VICE for the screen, the files, Bench.

## Demos

On the disk's SNOBOL folder as `.SNO`, small to elaborate, all our own text:

- **Small**: **HELLO** (`OUTPUT = 'HELLO!'`); **WORDS** (the word count above); **ROT13** (`REPLACE` with two alphabets turned 13 places: a line typed comes back scrambled, and back again); **CIPHER** (a keyword cipher: the alphabet built from a word, `REPLACE` both ways); **PALIN** (palindromes in a list: `REVERSE`, punctuation dropped with a pattern).
- **Medium**: **MAKECHK** (a list of program names into a `.CHK` checklist for CHECKLIST, [CHECKLIST.md](CHECKLIST.md)); **REPORT** (POLYSORT's `PEOPLE.DAT` read, totals by town in a table, printed padded); **DIRLIST** (the directory as a file, sizes added up by type); **DATES** (the date pattern above on a whole file, a regex for times beside it).
- **Elaborate**: **PRETTY** (a BASIC listing, as text, indented under `FOR`/`NEXT` and `IF`, keywords spaced: patterns for each statement); **CAVE** (a text adventure's parser: `VERB NOUN` patterns with `|` lists of synonyms, rooms in a table); **ELIZA**-style **CHAT** (a few dozen patterns of the user's sentence, each with answers that reuse its parts: `'I FEEL ' REM . F` gives `'WHY DO YOU FEEL ' F '?'`); **CALC** (an expression parser with recursive patterns, `*EXPR`, computing as it matches); **MDTXT** (READ's little Markdown turned into plain text with underlines, or back).
