# RUN64 COBOL

A toy COBOL interpreter that runs on the Commodore 64. It is a run64 app (`COBOL.R64`), a sister of RUN64 FORTRAN (`..`). The two share the editor, the disk commands, the runtime and the run64 conventions.

```
8> COBOL                  the editor, empty
8> COBOL SHOP             loads SHOP.CBL
8> COBOL SHOP /R          loads it and runs it
8> SHOP                   a program made with MAKE runs by itself
```

The manual for kids is `manual.md`, on the disk as `COBOL.MD` in TEXTS.

## How it works

RUN works in three steps:

1. It reads the DATA DIVISION into items, each with its picture, its place in memory and its starting VALUE.
2. It turns the PROCEDURE DIVISION into tokens, as BASIC tokenizes its lines. Keywords become one byte, names become item or paragraph numbers, and literals are stored ready to use: a number in 6 bytes, a whole number 0-255 in 2 (`TK_SNUM`). Line marks are kept for error messages.
3. It interprets the tokens. PERFORM keeps a frame (where the paragraph ends, the count or condition, the VARYING item) and runs the paragraph's sentences until its end.

Numbers of up to 9 digits are 32-bit signed integers with a decimal scale, so `PIC 9(5)V99` holds 12345.67 exactly; longer ones, up to 36 digits, are packed decimal ([below](#big-numbers-026)). Arithmetic lines up the scales, and division keeps 4 decimals. A store truncates to the item's digits, as COBOL does. The speed: [docs/languages/LANGUAGES.md](../../docs/languages/LANGUAGES.md) (0.26: a subscript without a multiply loop, divisions that pass over empty bytes).

0.19: the files, LOAD and SAVE through the file API (`f_open` ... `f_close`, the runtime's: [docs/FILEAPI.md](../../docs/FILEAPI.md)), a READ a call, the bus at 1 MHz inside it only.

## The language

- **Divisions**: IDENTIFICATION (or ID) and PROGRAM-ID are skipped, and of ENVIRONMENT only `SELECT f ... "NAME" ...` is read. DATA DIVISION has a FILE SECTION (`FD f`, then its record) and a WORKING-STORAGE SECTION. PROCEDURE DIVISION holds paragraphs (`NAME.` or `NAME SECTION.`).
- **Items**: `01` or `77` or groups (0.26, [below](#groups-and-redefines-026)). Each has `PIC`, `VALUE` (a number, text, ZERO, SPACES) and `OCCURS n [TIMES]`.
- **PICTURE**: `9 X A S V Z . -` and repeats like `9(5)`, with up to 36 digits (0.26; 9 before) and up to 255 characters of text.
- **Verbs**:
  - DISPLAY (`WITH NO ADVANCING`, `UPON CONSOLE`) and ACCEPT
  - MOVE (to several names)
  - ADD (TO, GIVING), SUBTRACT (FROM, GIVING), MULTIPLY (BY, GIVING), DIVIDE (INTO, BY, GIVING, REMAINDER)
  - COMPUTE (`+ - * / **`, brackets); ROUNDED is accepted but the result is truncated
  - IF / ELSE / END-IF (a period closes every open IF)
  - PERFORM, in each of these forms, out of line or inline with END-PERFORM: a paragraph, THRU, `n TIMES`, UNTIL, VARYING ... FROM ... BY ... UNTIL
  - GO TO (0.26: `GO TO A B C DEPENDING ON N`, the N-th; none such: the next statement), STOP RUN, EXIT [PROGRAM], CONTINUE
  - CALL "name" USING ...
  - OPEN INPUT / OUTPUT / EXTEND / I-O, READ [NEXT] [INTO] [AT END] [NOT AT END] [END-READ], WRITE [FROM], CLOSE; for [relative files](#relative-files-026) also REWRITE, DELETE, START and INVALID KEY
- **Conditions**: `= < > <= >=` and the word forms (`IS [NOT] EQUAL TO`, `GREATER THAN OR EQUAL TO`, ...), AND, OR, NOT, `IS POSITIVE / NEGATIVE / ZERO`. Text compares padded with spaces, so `NAME = SPACES` works.
- **C64 extras** through CALL: CLS, COLOR, INK, LOCATE, PLOT, TEXT (0.16: a text straight onto the screen), WAIT, SOUND, POKE, and RANDOM, KEY, JOY, PEEK, TIMER (sixtieths of a second since RUN), which give their answer in the last item. 0.15: SYS (A, X, Y in and back), DOS, DOSERR, STATUS, FRE, CLOCK, SCREEN, SCOLOR, POS, ROW, GETKEY, BORDER, PAPER, VOLUME, WAVE, VOICE, REVERS (rt.asm's FORTRAN extras, `ff_*`, the same code), and `ACCEPT T FROM TIME` (HHMMSS00).
- **Files** (0.15): line sequential, up to 5 (a name ending `.DBF` is a dBase III file: below). A file is a SEQ file of lines; a record is its FD's items side by side, each as wide as its PICTURE (a text its length; a number as DISPLAY shows it, right-aligned to its digits, sign and point), so the file is readable text and a READ cuts the line into the same columns (a number without a point gets its V's decimals). File f is the KERNAL's file f+2; OPEN sends `@0:NAME,S,W`, `NAME,S,R` or `NAME,S,A` (EXTEND of no file: OUTPUT) and reads the error channel (rt.asm's `rt_fopen`); a failed OPEN INPUT makes READ at its end at once. The end of the program, an error and BREAK close every file (`rt_fclall`).
- **0.16**: a subscript is an expression (`X(I + 1)`, `X(I * 2 - 1)`); **reference modification**, a piece of a text item, `T(START:LENGTH)` or `T(START:)` (the rest), read and written, also of an element, `NM(2)(1:3)`, and in DISPLAY, MOVE, IF, CALL USING (outside the item: `?SUBSCRIPT ERROR`); a `:` is no longer read as a period.
- **Forms** (0.20): `DISPLAY ... AT LINE n COL m` (or `COLUMN`, or `AT nnmm`, from 1), `ACCEPT item AT ...`, and a `SCREEN SECTION`; below.
- **Not there**: INDEXED files, EVALUATE, EXIT PARAGRAPH, STRING/UNSTRING, INSPECT, conditions with names (88), ASSIGN TO an item, commas or CR/DB in pictures, tables of two dimensions, names with OF, recursion. Left out for good, as the later standards did or as no use here: ALTER, segments, the report writer, communication.

## run64

The same as RUN64 FORTRAN (`../README.md`), checked by `tests_run64.py`:

- the `prog_info` head (`20 REMX +PNCEIODAJKLTH #TEB`, `21 REMX ?RUN64 COBOL, A TOY COBOL INTERPRETER`, `22 REMX .CBL/R`)
- `sys_init` and `sys_quit` (here keeping all of $02-$8F)
- the arguments from BUF+COUNT
- the drive from FA
- the error channel, scratch before save, `.CBL` added only to a name with no dot
- `more` in LIST and DIR
- KEEP, $0300, LAUNCH and $CC00-$CFFF left alone; BASIC's ROM is switched out while it runs (made programs too), and put back at the end

The memory, all in the TPA:

| What | Where |
| --- | --- |
| the code | $0801-$7C48 |
| the source | from $7C48 (up to $B100) |
| the tokens | above the source; with xdos64 and an REU, while RUN runs, from 248 bytes after the source's start (the source in the REU: [below](#the-reu-cobol-022-release-083)) |
| the items | down from $B900 |
| the tables | $B900-$BF8B (under BASIC's ROM), $C000-$CBFF |

MAKE saves $0801 up to the end of the source, with a program's own head. The program starts at `rt_main`, which does RUN's three steps and then ends as RUN64 FORTRAN's programs do: a program that only printed text leaves its output on the screen, and one that took the screen ends with `sys_quit`. A made program is about 113 blocks, and the pieces it uses, because the interpreter comes along.

## POLYSORT, a polyphase merge sort to watch

`examples/polysort.cbl` sorts `PEOPLE.DAT` (150 made-up lines, a score and a name, from `../make_disks.py`) into `SORTED.DAT`, high scores first, with three "tapes", the SEQ files TAPE1-3, and shows each step:

1. **Runs**: 15 records at a time are read into an `OCCURS` table, kept in order as they come (an insertion sort, on screen), and written to T1 or T2 as a run, a sorted piece ended by a mark line (`==END RUN=`: clearer than spotting where the order breaks, and two runs that happen to follow in order stay two).
2. **Fibonacci**: 10 runs are made up to 13 = 8 + 5 with 3 dummy runs (empty, only counted), so T1 gets 8 (3 of them dummies), T2 5.
3. **Phases**: runs from the two inputs are merged onto the third until one input is empty (8 + 5: 5 merges; a dummy's partner is only copied); that tape is rewound (closed and opened again) as the next output, the old output is read. 8+5, 5+3, 3+2, 2+1, 1+1: 5 phases, one run left. A balanced merge needs 4 tapes; the Fibonacci numbers make one input run out while the other still has runs, so 3 do.
4. **Check**: the result is read back (all there, in order, the first and the last), renamed SORTED.DAT, the other tapes scratched.

POLYSORT 1.1 (COBOL 0.16) builds its DOS commands with reference modification (`MOVE T TO SCR(8:1)`, `S0:TAPE1` ... and the rename) and shifts with `TN(J - 1)`.

The screen: the tapes as bars of runs (dummies checked, IN/OUT), the step in words, the table in memory, the heads being compared and the record written, reads, writes and compares. A speed at the start (1 slow, 2 normal, 3 fast; the same keys while it runs); SPACE pauses, then RETURN does one step. The lines start with the score, so they compare as text as the scores do: one `PIC X(14)` a record, `READ ... INTO`, `WRITE ... FROM`. On a C128 it fits again since COBOL128 0.22 (the source in bank 1 while it runs, [below](#bank-1-cobol128-022-release-081)): in 80 columns at 2 MHz, in the same 40-column layout. `LOAD "POLYSORT"`, RUN. At speed 3, from a fast drive (VICE, no true drive): about 4 minutes on a C64, 2 on a C128 in 80 columns.


`python3 cbuild.py c128` makes `cobol128.prg`, the same COBOL for the 128's own mode (`../README.md`, C128 mode): at $1C01, the source from $951F up to the tables at $BD00, RUN's big tables at $1300 (0.22, below). Compared with Abacus's COBOL 64 and COBOL 128 of the 1980s, and with COBOL-74: [docs/languages/LANGUAGES.md](../../docs/languages/LANGUAGES.md).

## Files

| File | What |
| --- | --- |
| the disk | `build/lang1.d81` (`make languages` in the repo): 19 examples as `.CBL` (POLYSORT's and EDITDAT's PEOPLE.DAT and PEOPLE.DBF beside them), and SHOP made with MAKE |
| `cob.asm` | the interpreter: the COBOL lexer, the DATA DIVISION, the tokenizer, decimal arithmetic, the statements |
| `cobol.lib` | the C64's optional pieces (0.27: `;@PIECE` in the sources, `../pieces.py`, `../pcs.inc`; [PARTS.md](../../docs/languages/PARTS.md)) |
| `cbuild.py` | the build: `../rt.asm`, the editor from `../editor.asm` with RUN, MAKE and HELP of its own, `cob.asm`, the keyword table |
| `tests.py`, `tests_run64.py` | the language tests and the run64 tests (`ctest.py`: run a .cbl in the simulator) |
| `examples/*.cbl`, `run_examples.py` | the examples and the disk |

Build and test, from this folder: `python3 cbuild.py && python3 tests.py && python3 tests_run64.py`, then `python3 run_examples.py && python3 ../make_disks.py --pkl /tmp`.

### Forms (0.20)

- `DISPLAY ... AT LINE n COL m` (`COLUMN`; `AT nnmm`; one of the two: the cursor's line or column): the text there, no new line after. `ACCEPT item AT ...`: the item's field (as wide as DISPLAY shows it, up to 80) shown reverse with its old value and typed in place: the first character typed clears it, CRSR left/right, HOME, CLR, DEL, INST edit it, RETURN (or CRSR up/down) ends it; a number's field takes digits, `+ - .` and space; the value stored is shown again as DISPLAY shows it.
- `WITH`: `REVERSE-VIDEO`, `HIGHLIGHT` (reverse too: no bright text on a C64), `FOREGROUND-COLOR n` (0-15), `BLANK SCREEN`, `BELL` (SOUND's, 1760 Hz for a tenth of a second), `AUTO` (a full field is done: a one-key answer in a `PIC X`), `SECURE` (a `*` a character). A clause alone (`ACCEPT X WITH AUTO`) edits at the cursor.
- `SCREEN SECTION` (after WORKING-STORAGE): `01 name` starts a screen; each entry under it (any level, a name or FILLER or none) has the clauses above and `VALUE "text"` or `FROM x` (shown), `TO x` (typed into), `USING x` (both); LINE left out: the entry before's, COL left out: right after its field. `DISPLAY screen` shows every entry; `ACCEPT screen` takes its TO and USING fields in turn: RETURN or CRSR down the next, CRSR up the one before, RETURN on the last ends it. A PIC there is read and left out: a field is as wide as its item. The entries are kept as tokens (`scrtok` in the tokenizer, the screen an item of kind 3 whose address is its tokens) and read at run time by the same clause reader as DISPLAY's (`atcl`), so a `USING NM(I)` takes its subscript then.
- Left out: `LINE PLUS n`, `BLANK LINE`, `BACKGROUND-COLOR`, `UNDERLINE`, `BLINK`, `REQUIRED`, `FULL`, `JUSTIFIED`, `ZERO-FILL`, a screen's own PICTURE editing, `CRT STATUS` (which key ended an ACCEPT), groups of screen entries as names to DISPLAY on their own, and `DISPLAY` of a TO-only field. The words `SCREEN LINE COL COLUMN REVERSE-VIDEO HIGHLIGHT BLANK BELL AUTO SECURE FOREGROUND-COLOR` are now reserved: POLYSORT 1.3's COL and BLANK became CL and EMPTY. The last cell of the screen scrolls it, as PRINT does.
- Room: the code 1550 bytes bigger (the forms 1130, the keywords 120, DISPLAY's two passes and the tokenizer's part 300). To get some back: `SECURE`, `FOREGROUND-COLOR` and AT nnmm (about 120 bytes with their keywords).
- **EDITDAT** (`examples/editdat.cbl`): POLYSORT's PEOPLE.DAT on a form, a card a record (1.1: a score, a name, a city, a year, the FD `SCORE PIC 999, FILLER, NAME X(10), FILLER, CITY X(12), FILLER, BORN 9999`, so a line is as POLYSORT reads it): read into tables at the start (up to 200; the file has 150), N next (RETURN too), P back, F find (the next name that starts as typed, round to the start), A add (at the end: POLYSORT sorts them), C change, D delete (Y to confirm, with the bell), Q saves (OPEN OUTPUT: replaced) and quits, X quits. Then POLYSORT sorts the file as edited.

### .DBF files (release 0.80)

Step 1 of [docs/languages/XBASE.md](../../docs/languages/XBASE.md): `languages/dbf.inc`, to be shared with xBase; `tools/dbf.py` on the PC side.

- **Which**: a SELECT whose name ends in `.DBF` (`ASSIGN TO "PEOPLE.DBF"`): no new words, and a program moves from a line file to a dBase file by its name alone (EDITDBF and POLYDBF are EDITDAT and POLYSORT so changed, `twins.py`). `ORGANIZATION IS ...` would cost three keywords for the same.
- **The format**: dBase III ($03): the 32-byte header (the date, the record count, the header's and the record's lengths), a 32-byte descriptor a field (C or N, the width, the decimals), $0D, the records (a space or `*`, the fields as ASCII text), $1A. Checked byte for byte by `tools/dbf.py check` (and Python's own reading in tests.py).
- **The record's items are the fields**, one an elementary item; FILLER is none (so an FD laid out for a line file works as it is). Written: the names from the data names (`-` as `_`, 10 letters), C from a text, N from a number (its digits, a point when it has V, a sign when S; right-aligned with spaces, as dBase writes them). D and L fields are read as text.
- **Read**: each item takes the field of its name (case not minded), else the field in its own place (POLYSORT's `P-SCORE ...` read PEOPLE.DBF's SCORE ... so). Deleted (`*`) records are passed over. `READ ... INTO` gives the record as a line, as a line file has it; `WRITE ... FROM` cuts a line into the items, so POLYSORT's tapes stay line files.
- **Text**: ASCII in the file (a PC opens it as it is): COBOL's capitals are ASCII's, ASCII's a-z PETSCII's shifted $C1-$DA and back, so the case survives the round trip.
- **Written whole at CLOSE** (a CBM drive cannot seek, and the count is in the header): OPEN OUTPUT writes the records to DBFTMPn (n the file's number) and counts them; CLOSE writes the file, the header with the count, the records copied from DBFTMPn, $1A, and scratches DBFTMPn. EXTEND first copies the old records to DBFTMPn (the same fields assumed). Twice the bus time of a line file at CLOSE, but no memory and no limit: the alternative, the records held in memory, would not leave POLYSORT room. An open .DBF takes one drive channel, CLOSE two (the new file and DBFTMPn): on a 1541 with POLYSORT's three tapes open, a fourth file fails (no channel: `?DBF ERROR`, seen in VICE), so POLYSORT 1.4 closes its tapes before it writes SORTED. I-O and REWRITE: not there (a later step: the same copy, the record written back on the way).
- **A new file's date**: the last .DBF read, else this version's (cbuild.py's DBF_DATE: no calendar on a C64; the Ultimate's clock later).
- **Room**: the code 1700 bytes bigger (`dbf.inc` 1570, the rest in cob.asm: SELECT, OPEN, READ, WRITE, CLOSE). Running, 51 bytes a file above the tokens (up to the last .DBF's), then the record buffer, as long as a read needs (32 for the header; 256 before COBOL 0.21); `?OUT OF MEMORY ERROR` when there is no room, `?DBF ERROR` a bad header, a record over 255 or a file that does not open. With it: 5 files (4), 80 items (64; POOL 279 bytes smaller), the name pool's end checked to the byte. Records up to 255 bytes, 16 fields read by name or place (more are left blank), 65535 records.
- **Examples**: PEOPLE.DAT and PEOPLE.DBF, the same 150 invented records (`tools/dbf.py`'s `people()`, from `../make_disks.py`; POLYDBF sorts them in about 6.6 minutes in VICE with a 1541); EDITDBF (EDITDAT on PEOPLE.DBF), POLYDBF (POLYSORT on PEOPLE.DBF to SORTED.DBF; the last step copies the sorted tape into the output file, so POLYSORT writes SORTED.DAT the same way). POLYSORT fills the C64: a few hundred bytes left running without the REU.
- **Kept small** (0.21, release 0.82): the record buffer is as long as a read needs (a POLYDBF that stopped with `?DBF ERROR` for want of 358 bytes); rt.asm's parts only FORTRAN's compiled code calls are left out of COBOL's build (cbuild.py's `RT_UNUSED`, 978 bytes, found by following every jump and call from the start).
- **On the PC**: `python3 tools/dbf.py tocsv PEOPLE.DBF` (CSV), `fromcsv IN.CSV OUT.DBF NAME:C:10,SCORE:N:3`, `check FILE.DBF`.


### Bank 1 (COBOL128 0.22, release 0.81)

COBOL128 0.21 had 13865 bytes for the source, its tokens and its items together (with the source at most 11817): POLYSORT (13278 bytes as stored) did not even LOAD.

- **What moved**: the source, while RUN reads it. RUN copies it to bank 1 at $0400 (`srcout`, a block copy through a loop in the zero page, $30-$50, which both banks see: [docs/C128.md](../../docs/C128.md#bank-1-the-split)), the lexer takes it a line at a time from there into `LBUF` (`farline`), and the tokens and the items get all of bank 0's room. The prompt (`mready`: after the end, an error, RUN/STOP + RESTORE, a warm start) and MAKE copy it back (`srcback`, while `SRCOUT` says it is out). Also: RUN's big tables (ITEMS, PARAS, PSTK, 2160 bytes) to $1300-$1B70, the 128's free low RAM, where LOAD's and SAVE's buffer goes too (they never run at once), so the source reaches up to the tables at $B900.
- **Why this**: the source is read once per RUN, in order, so it is the one part that costs nothing to keep far: the tokens, the items and the tables are used all the time and stay in bank 0, and so the interpreter runs as fast as before; the editor, LOAD, SAVE and the KERNAL's file calls see the source in bank 0 as always (no SETBNK, no far buffers). The source permanently in bank 1 (47 KB to type) would need the editor shared with FORTRAN rewritten for far lines; a later step if programs grow.
- **Room** in 0.22 (now: [LANGUAGES.md](../../docs/languages/LANGUAGES.md#memory)): the source 15671 bytes (11817), the tokens and items 15672 whatever the source's size (13865 less the source). POLYSORT: 2393 bytes of source room left, 9449 while it runs. The code 241 bytes bigger (97 blocks). The C64's COBOL.R64 is unchanged, byte for byte.
- **Speed** (VICE x128 PAL, 40 columns, 1 MHz): RUN to the first statement 2% slower (EDITDAT 487 jiffies before, 496 after); running, the same. POLYSORT at speed 3 from a true 1541: 410 s in 40 columns (a C64: 396), 255 s in 80 columns at 2 MHz.

### The REU (COBOL 0.22, release 0.83)

The user: "definitely to try: big cobol with more memory". Step 1 of [ROADMAP.md](../../docs/ROADMAP.md)'s "Bigger programs for the languages": what COBOL128 does with bank 1, done with the REU.

- **How**: RUN (`prep`'s `lxinit`, `srcout`) keeps SRC-$B100, the whole source room, as xdos64's block `COBOL.SRC` (`rx_put`, [docs/XDOS.md](../../docs/XDOS.md#the-reu)), reads the EBR's block table (the REU's last page, 248 bytes) to find its pages, and the lexer fetches each line from there into LBUF (`farline`: one DMA of 248 bytes; LBUF at SRC, the tokens after it). The prompt (`mready`: the end, an error, RUN/STOP + RESTORE, a warm start) and MAKE bring it back (`srcback`, `rx_get`) while `SRCOUT` says it is out. Only through xdos64: nothing is written in the REU outside the block it hands out, and the block is always the whole room, so it goes back into its own pages at every RUN and never leaks. A block not found again (the EBR spoilt meanwhile) leaves an empty source, not a broken one.
- **When**: xdos64 (XDOS64S too) with its REU code (`XU`, `rxc_ok`). `rx_put` refused (the EBR's 7 entries taken, XDOS's partition full): as without. No REU or no xdos64: exactly as 0.21, the source read where it is.
- **A made program** (MAKE) has the same code: with xdos64 and an REU it keeps its source as `COBOL.SRC` too, so a program that needs the REU runs made as well (POLYBIG, in VICE); it ends without bringing it back (no prompt).
- **The room** (0.22's figures; 0.27: `13629 BYTES FREE, 13382 TO RUN`): the banner says `19669 BYTES FREE, 19422 TO RUN` with the REU (`rxroom`: the tokens' and items' room, whatever the source's size), `19669 BYTES FREE` without. The code 378 bytes bigger (93 blocks). Running (`DTOP - EOFPOS`, CALL "FRE"'s): POLYSORT 458 bytes without the REU, 13292 with it; POLYDBF 462 and 13293 (before its .DBF buffers); POLYBIG 11850 with it. Checked in VICE with xdos64 0.29 and a 16 MB REU, and without.
- **POLYBIG** (`examples/polybig.cbl`): POLYSORT with 60 records in memory, not 15 (`TN PIC X(32) OCCURS 60`, 1440 bytes more): 3 runs, 2 + 1, 2 phases. Without the REU `?OUT OF MEMORY ERROR IN 2720`; with it (VICE PAL, the languages disk, Bench, a true 1581, warp) the 150 records sorted, 0 out of order, 280 s; made (MAKE"PBIG", RUN"PBIG") the same.
- **FORTRAN** (step 2, a "could"): not done. Its C64 layout keeps the compiled program below the compiler ($0801-$6000) and the source above it, so the source's room freed is not next to the program's; it needs FORTRAN128's layout (the source where the programs go, 0.24) beside the one without an REU, in the shared editor.asm. editor.asm and rt.asm are unchanged.

### COPY (0.27)

`../cpy.inc`, about 1 KB. The translation goes through the source once, so a part is never kept: `lxline` takes its lines from the disk (256 bytes at a time in RELBUF, a line in IBUF), then the lexer goes on behind the period. **MAKE**: a made program translates its source at its start, so `cpmake` puts the parts behind the source, in the order of their COPYs (`PARTN`), and there COPY takes the next one. **Errors while it runs**: each part with statements leaves a note among the items (where its tokens begin and end, its name). Tests: `tests_copy.py [c128]`; with the REU in VICE.

### Keeping the source far always (step 3: a design, the user decides)

The source is out only while RUN runs; at the prompt it is in bank 0, so it is still at most what is free there (0.26: 15,086 bytes on a C64). To let it grow (with the REU what xdos64 gives; bank 1 47 KB):

- **What changes**: the shared editor (editor.asm, FORTRAN's too) walks the source with `(Z2),Y` in bank 0: `findline`, `srcend`, `insgap` and `deline` (the tail moved), LIST, RENUM, the scrolled listing (`edscrl`), LOAD, SAVE (KERNAL SAVE from memory), `shsum` and `shback` (RUN"P"), MAKE. Each would go through a line API ("line N into a buffer", "the next line", "insert or replace this buffer", "delete line N") over bank 0, bank 1 (the zero-page copy loop) or the REU (DMA), chosen at the start. A gap kept at the edit point, so a line typed moves only the gap (a 40 KB tail through the 128's copy loop is about 1 s a line). SAVE writes the file line by line (the file API) instead of KERNAL SAVE.
- **xdos64**: the REU's room must come from it, and `rx_put` keeps only a copy of the C64's memory (at most 255 pages): a source bigger than the C64's room needs a new call, pages kept for a name without a copy (`rx_alloc`), or a partition `COBOL` made by the user (`XDOS64 REU:`). A NEEDS.md item.
- **Costs**: about 1-1.5 KB more editor code in each language, which a C64 without an REU pays too (less room there) unless it is a build of its own; LIST and RENUM a DMA or a copy a line (fast with the REU, a few ms a line on the 128).
- **Risks**: the source then lives only in the REU or bank 1: a program that writes the REU outside xdos64's map (MIDIPLAY's cache without a partition, another system's RAM disk) or a crash loses it; suspend and the crash record keep the C64's 64 KB only. The editor is the heart of three languages: a regression there costs all of them.
- **Worth it?** Only with step 4: a 40 KB source makes some 20 KB of tokens and items, more than the 14.5 KB to run in, so it still could not RUN until the tokens or the data go far too. Step 2 (the editor, 5.3 KB, and the DATA and PROCEDURE readers, 2 KB, out of memory while a program runs) and step 4 (big tables in the REU) give running programs more for less risk; step 3 is for programs that are mostly text.

## Relative files (0.26)

`ORGANIZATION IS RELATIVE` in SELECT, with `ACCESS MODE IS SEQUENTIAL / RANDOM / DYNAMIC` and `RELATIVE KEY IS n`: the drive's own REL files, a record found by its number (`../rel.inc`; the example is `STOCK`).

- **The rules are COBOL-74's**: WRITE makes a record that is not there (else `INVALID KEY`, status 22), REWRITE and DELETE change one that is (else 23), READ takes the one RELATIVE KEY says, READ NEXT the next one there, START where NEXT goes on (`KEY IS = > >=`). Without RANDOM or DYNAMIC the records go one after the other, and RELATIVE KEY is told each one's number.
- **OPEN**: INPUT and I-O a file that is there (else 35), OUTPUT a new one, the old one scratched. EXTEND: no.
- **FILE STATUS IS s**, for every kind of file: 00 all right, 10 the end, 22 and 23 above, 35 no such file, 30 anything else the drive says (`CALL "DOSERR"` has its number).
- **A record** is its items side by side, as in a line file, 254 characters at most, the same length for the whole file. An empty one begins with $FF, as the drive makes them, so DELETE writes that.
- **On the bus**: `P` on the command channel (its RETURN is needed: the drive drops one among the last two bytes, a record 3328 to 3583's high byte), the record in one write, and the place set again after it, the 1541's remedy for a record written over its neighbour. A 1541 has room for one relative file and one other at a time.

## Groups and REDEFINES (0.26)

`../grp.inc`; the example is `CALENDAR`.

- **A group** has no storage of its own: used as a whole (DISPLAY, MOVE, IF, WRITE FROM, READ INTO) its items' text is put together, 255 characters at most, and a text moved to it is spread over them. So the items inside stay as fast as others.
- **OCCURS on a group** makes a table of records: `NAME(I)`, `PRICE(I)`, and the whole `LINE-ITEM(I)`. One dimension: OCCURS inside OCCURS is `?2 DIMENSIONS`.
- **REDEFINES**: the same storage seen otherwise. That storage is then text, as COBOL's DISPLAY numbers are, also for the item redefined; its numbers are read and written as digits, slower. A text redefined (month names as a table) costs nothing. The new view must not be longer. A sign takes a place of its own (`PIC S99` is 3 wide).
- A group's own VALUE is not taken; two records under one FD do not share their storage.

## Big numbers (0.26)

`../bcd.asm`; the example is `FACTOR` (factorials to 32, compound interest).

- **Which**: a PICTURE of up to 9 digits is a 32-bit integer. More digits, up to 36, make a big one: two digits a byte and a sign (18 is the standard's limit, 31 newer compilers').
- **A value** (`RA`, `RB`, the value stack: 4 bytes and a scale) keeps its size. Bit 7 of the scale says big: the bytes then point to its digits, in one of 8 places taken in turn. So a small number pays one test an operation.
- **Mixed**: an operation with a big operand, or a small sum, product or quotient that does not fit in 32 bits, is done in packed decimal; a result of at most 9 digits is small again. Past 36 digits decimals are dropped, then `?NUMBER TOO BIG`.
- **Tested** against Python's integers (`tests_big.py`).

The working tables are at $C000-$CBFF (letter E) since 0.26; COBOL128 runs with the KERNAL's ROM out for them (`../gates.py`, as APL128).

