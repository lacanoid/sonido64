# RUN64 COBOL

A toy COBOL interpreter that runs on the Commodore 64. It is a run64 app (`COBOL.R64`), a sister of RUN64 FORTRAN (`..`). The two share the editor, the disk commands, the runtime and the run64 conventions.

```
8> COBOL                  the editor, empty
8> COBOL SHOP             loads SHOP.CBL
8> COBOL SHOP /R          loads it and runs it
8> SHOP                   a program made with MAKE runs by itself
```

The manual for kids is `manual.md`, on the disk as `MANUAL.MD`.

## How it works

RUN works in three steps:

1. It reads the DATA DIVISION into items, each with its picture, its place in memory and its starting VALUE.
2. It turns the PROCEDURE DIVISION into tokens, as BASIC tokenizes its lines. Keywords become one byte, names become item or paragraph numbers, and literals are stored ready to use. Line marks are kept for error messages.
3. It interprets the tokens. PERFORM keeps a frame (where the paragraph ends, the count or condition, the VARYING item) and runs the paragraph's sentences until its end.

Numbers are 32-bit signed integers with a decimal scale, so `PIC 9(5)V99` holds 12345.67 exactly. Arithmetic lines up the scales, and division keeps up to 4 decimals. A store truncates to the item's digits, as COBOL does. The speed is about 300 simple statements a second at 1 MHz, roughly BASIC's.

## The language

- **Divisions**: IDENTIFICATION (or ID) and PROGRAM-ID are skipped, and of ENVIRONMENT only `SELECT f ... "NAME" ...` is read. DATA DIVISION has a FILE SECTION (`FD f`, then its record) and a WORKING-STORAGE SECTION. PROCEDURE DIVISION holds paragraphs (`NAME.` or `NAME SECTION.`).
- **Items**: `01` or `77` (another level of an elementary item works too; group headers without a PIC are skipped). Each has `PIC`, `VALUE` (a number, text, ZERO, SPACES) and `OCCURS n [TIMES]`.
- **PICTURE**: `9 X A S V Z . -` and repeats like `9(5)`, with up to 9 digits and up to 255 characters of text.
- **Verbs**:
  - DISPLAY (`WITH NO ADVANCING`, `UPON CONSOLE`) and ACCEPT
  - MOVE (to several names)
  - ADD (TO, GIVING), SUBTRACT (FROM, GIVING), MULTIPLY (BY, GIVING), DIVIDE (INTO, BY, GIVING, REMAINDER)
  - COMPUTE (`+ - * / **`, brackets); ROUNDED is accepted but the result is truncated
  - IF / ELSE / END-IF (a period closes every open IF)
  - PERFORM, in each of these forms, out of line or inline with END-PERFORM: a paragraph, THRU, `n TIMES`, UNTIL, VARYING ... FROM ... BY ... UNTIL
  - GO TO, STOP RUN, EXIT [PROGRAM], CONTINUE
  - CALL "name" USING ...
  - OPEN INPUT / OUTPUT / EXTEND, READ [INTO] [AT END] [NOT AT END] [END-READ], WRITE [FROM], CLOSE
- **Conditions**: `= < > <= >=` and the word forms (`IS [NOT] EQUAL TO`, `GREATER THAN OR EQUAL TO`, ...), AND, OR, NOT, `IS POSITIVE / NEGATIVE / ZERO`. Text compares padded with spaces, so `NAME = SPACES` works.
- **C64 extras** through CALL: CLS, COLOR, INK, LOCATE, PLOT, WAIT, SOUND, POKE, and RANDOM, KEY, JOY, PEEK, TIMER (sixtieths of a second since RUN), which give their answer in the last item. 0.15: SYS (A, X, Y in and back), DOS, DOSERR, STATUS, FRE, CLOCK, SCREEN, SCOLOR, POS, ROW, GETKEY, BORDER, PAPER, VOLUME, WAVE, VOICE, REVERS (rt.asm's FORTRAN extras, `ff_*`, the same code), and `ACCEPT T FROM TIME` (HHMMSS00).
- **Files** (0.15): line sequential, up to 4. A file is a SEQ file of lines; a record is its FD's items side by side, each as wide as its PICTURE (a text its length; a number as DISPLAY shows it, right-aligned to its digits, sign and point), so the file is readable text and a READ cuts the line into the same columns (a number without a point gets its V's decimals). File f is the KERNAL's file f+2; OPEN sends `@0:NAME,S,W`, `NAME,S,R` or `NAME,S,A` (EXTEND of no file: OUTPUT) and reads the error channel (rt.asm's `rt_fopen`); a failed OPEN INPUT makes READ at its end at once. The end of the program, an error and BREAK close every file (`rt_fclall`).
- **Not there**: groups and REDEFINES (a group in an FD only names the record), RELATIVE and INDEXED files, REWRITE, FILE STATUS, EVALUATE, STRING/UNSTRING, INSPECT, commas or CR/DB in pictures, 2-dimensional tables, recursion.

## run64

The same as RUN64 FORTRAN (`../README.md`), checked by `tests_run64.py`:

- the `prog_info` head (`20 REMX +PNCEIODAJKLTH #TB`, `21 REMX ?RUN64 COBOL, A TOY COBOL INTERPRETER`, `22 REMX .CBL`)
- `sys_init` and `sys_quit` (here keeping all of $02-$8F)
- the arguments from BUF+COUNT
- the drive from FA
- the error channel, scratch before save, `.CBL` added only to a name with no dot
- `more` in LIST and DIR
- KEEP, $0300, LAUNCH and $C000-$CFFF left alone; BASIC's ROM is switched out while it runs (made programs too), and put back at the end

The memory, all in the TPA:

| What | Where |
| --- | --- |
| the code | $0801-$4E91 |
| the source | from $4F00 (up to $A900) |
| the tokens | above the source |
| the items | down from $B100 |
| the tables | $B100-$BFE3 (under BASIC's ROM) |

MAKE saves $0801 up to the end of the source, with a program's own head. The program starts at `rt_main`, which does RUN's three steps and then ends as RUN64 FORTRAN's programs do: a program that only printed text leaves its output on the screen, and one that took the screen ends with `sys_quit`. A made program is about 75 blocks, because the interpreter comes along.

## C128 mode

`python3 cbuild.py c128` makes `cobol128.prg`, the same COBOL for the 128's own mode (`../README.md`, C128 mode): at $1C01, the source from $6300 (19967 bytes free, the C64's 25087), the tables at $B100 as on the C64. Compared with Abacus's COBOL 64 and COBOL 128 of the 1980s, and with COBOL-74: [docs/LANGUAGES.md](../../docs/LANGUAGES.md).

## Files

| File | What |
| --- | --- |
| the disk | `build/languages.d81` (`make languages` in the repo): 11 examples as `.CBL`, and GUESS, SHOP, STARS made with MAKE |
| `cob.asm` | the interpreter: the COBOL lexer, the DATA DIVISION, the tokenizer, decimal arithmetic, the statements |
| `cbuild.py` | the build: `../rt.asm`, the editor from `../comp.asm` with RUN, MAKE and HELP of its own, `cob.asm`, the keyword table |
| `tests.py`, `tests_run64.py` | the language tests and the run64 tests (`ctest.py`: run a .cbl in the simulator) |
| `examples/*.cbl`, `run_examples.py` | the examples and the disk |

Build and test, from this folder: `python3 cbuild.py && python3 tests.py && python3 tests_run64.py`, then `python3 run_examples.py && python3 ../make_disks.py --pkl /tmp`.
