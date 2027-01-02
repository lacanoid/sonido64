# RUN64 FORTRAN

A toy FORTRAN compiler that runs **on the Commodore 64 itself**. It works like
WATFOR on the old IBM machines: a small resident system where you type a program,
say `RUN`, and it is compiled to 6502 machine code in RAM and run at once. `MAKE`
saves a compiled program that loads and runs without the compiler.

It's written for kids to learn FORmula TRANslation and have fun. The compiler
turns `X*X + Y*Y .LE. R*R` into machine code, and the extras (colours, `PLOT`,
`SOUND`, `RND`, `KEY()`, `JOY()`) are enough for small games.

It is a run64 app (`FORTRAN.R64`), so `FORTRAN` runs it from imon or CLI.

```
8> FORTRAN                  the editor, empty
8> FORTRAN GUESS            loads GUESS.FOR
8> FORTRAN GUESS /R         loads it and runs it
8> GUESS                    a program made with MAKE runs by itself
```

## Files

The sister programs, RUN64 COBOL (an interpreter) and RUN64 APL (an interpreter with APL's symbols), are in `cobol/` and `apl/`, each with its own README and disk. RUN64 FORTH is in `forth/` ([forth/README.md](forth/README.md)), ALJABR64 in `aljabr/` ([aljabr/README.md](aljabr/README.md)), XBASE in `xbase/` ([xbase/README.md](xbase/README.md)), CBASIC in `cbasic/` ([cbasic/README.md](cbasic/README.md)), MASM64 in `masm/` ([masm/README.md](masm/README.md)), SNOBOL in `snobol/` ([snobol/README.md](snobol/README.md)), PROLOG in `prolog/` ([prolog/README.md](prolog/README.md)); all of them: [docs/languages/LANGUAGES.md](../docs/languages/LANGUAGES.md). All are on the repo's `build/lang1.d81` and `build/lang2.d81` (`make languages`), which boot into Bench with READ, IMON, CLI, CHOOSE and INFO, and use run64's fake folders. `make_disks.py` fills `disk/`, what the disks hold from here.

| File | What |
| --- | --- |
| the disk | `build/lang1.d81` (FORTRAN, COBOL, XBASE, CBASIC) and `build/lang2.d81` (APL, ALJABR64, FORTH, SNOBOL, PROLOG, MASM64; `make languages` in the repo): the languages, their manuals and examples, Bench |
| `manual.md` | the manual for kids, in Markdown; on the disk as `FORTRAN.MD` in TEXTS (PETSCII, SEQ: READ or txed64) |
| `fortran.r64`, `fortran128.prg` | the compiler alone (110 blocks), and its C128-mode build (85 blocks) |
| `benchmarks/` | the same 6 benchmarks in FORTRAN, COBOL, APL, FORTH, SNOBOL, MASM64 and BASIC V2 (the disk's BENCHMARKS folder; results in docs/languages/LANGUAGES.md) |
| `editor.asm`, `editor.py` | the editor of all the languages, and what puts it into each: where one differs is marked there, `;@IF COBOL*` ... `;@FI` ([docs/languages/EDITORS.md](../docs/languages/EDITORS.md)) |
| `comp.asm`, `rt.asm`, `fmt.asm` | the compiler, the runtime library, FORMAT's part of it (6502 assembly) |
| `asm6502.py`, `build.py` | a small two-pass 6502 assembler, and the build (`python3 build.py`) |
| `sim.py` | a 6502 simulator (py65) with a fake KERNAL and drive 8, for the tests |
| `fastsim.py` | the same with the processor in C (made and compiled into `build/` by itself): some 200 times as fast; FORTH's tests and `mkdemo.py` use it |
| `tests.py`, `tests_run64.py` | the language tests and the run64 conventions tests |
| `incl.asm`, `comm.asm`; `obj.asm`, `objmake.asm`, `objstay.asm`, `objlink.asm` | FORTRAN's `INCLUDE`, `COMMON`; its compiled parts and their linker, FORTRAN.LIB ([PARTS.md](../docs/languages/PARTS.md)); `tests_include.py`, `tests_parts.py` |
| `examples/*.f` | the example programs (on the disk as NAME.FOR and NAME; BREAKOUT is in four files, FFT in two, `examples/parts/`; FFT, LIFE and MANDEL made and checked in VICE, not run by run_examples.py) |
| `d64.py`, `make_disks.py`, `run_examples.py`, `asc2pet.py` | the disk image; the manual to PETSCII (run64's rules) |

Build and test: `pip install py65`, then `python3 build.py && python3 tests.py && python3 tests_run64.py`.
For the disks: `make all` in the repo, then `python3 run_examples.py` here and in `cobol/`, `apl/`, then `python3 make_disks.py --pkl /tmp` (or without `--pkl`: the files in `disk/` as they are), then `make languages` in the repo.

## C128 mode: FORTRAN128, COBOL128, APL128

(FORTH128, SNOBOL128, XBASE128, MASM128 and CBASIC128 too: [forth](forth/README.md), [snobol](snobol/README.md#snobol128), [xbase](xbase/README.md#xbase128), [masm](masm/README.md#masm128), [cbasic](cbasic/README.md#cbasic128); the others are for the C64 only. `sim128.py` is the simulator's C128: the MMU, bank 1, the interrupt.)

These are also built for the 128's own mode, from the same sources: `python3 build.py c128` (`fortran128.prg`), `cobol/cbuild.py c128`, `apl/abuild.py c128`. On the languages' disks they are in the C128 folder, with CLI128 to start them: `FORTRAN128 GUESS /R`, or `RUN"FORTRAN128"` in BASIC 7.

- **The build**: `asm6502.py` takes `.ifdef C128` and the names of the repo's `c128/sys.inc` (a name there replaces the C64 value of the same name: NDX, COUNT, COLOR, RVS, QTSW, INSRT, MODE, ...). At $1C01, with line 9 `IF PEEK(65534)<>23 THEN PRINT "C128 MODE ONLY":END` (`common/proginfo.inc`) first.
- **Memory, one configuration**: `sys_init` sets the MMU to $0E (bank 0's RAM up to $BFFF, the I/O, the KERNAL and the editor's ROM) and `SETBNK` 0, 0; `sys_quit` (and a made program's end) put the 128's configuration back, so BASIC 7 and CLI128 work after. FORTRAN128 (0.24) keeps the source in bank 1 while a program is compiled and runs, so the source and the program each get the room between the runtime and the compiler ([Bank 1](#bank-1-fortran128-024-release-081)); APL128 (0.17) keeps its globals' values in bank 1 at $0400-$BFFF ([apl/README.md](apl/README.md)) and COBOL128 (0.22) the source while RUN reads it ([cobol/README.md](cobol/README.md#bank-1-cobol128-022-release-081)), each through a small copy loop in the zero page that both banks see; $C000-$FFFF are the 128's ROMs (APL128, COBOL128 and SNOBOL128 use the RAM at $C000, the KERNAL's ROM in only for its calls: `gates.py`); everything starts 5 KB later ($1C01): the tables, memory maps per build in [docs/languages/LANGUAGES.md](../docs/languages/LANGUAGES.md#memory).
- **The screen it was started on** (0.16): 40 columns (the VIC) or 80 (the VDC), as `MODE80` ($D7) says; text through the editor's CHROUT on both, so lines wrap at the width. On 80 columns `PLOT`, `SCREEN()`, `SCOLOR()` (APL's ⎕PLOT, ⎕SCREEN) go to the VDC's RAM (row × 80 + column from its registers 12 and 20), colours as the VIC's 0-15 through the editor's VIC-to-VDC table; `COLOR`'s paper is also the VDC's register 26, `INK` the VDC's attribute in COLOR; the prompt's cursor is the VDC's (`vdccur`); the VDC's colours are put back at the end. APL's font goes into the VDC's character RAM too, both sets (`vdcfont`), and the ROM's back with the KERNAL's `DLCHR` at the end.
- **What differs**: the IRQ is the 128's own (the VIC's raster: `sys_quit` leaves the CIA alone); the screen is cleared with CHR$(147), the editor keeping its own cursor; no R6510 switching. APL's font is at $3800 as on the C64, set through VM1 ($0A2C, which the editor's IRQ copies to $D018), the character ROM read through the MMU's bit 0.
- **MAKE** writes C128-mode programs (the runtime's C128 build, at $1C01 with line 9).

### Bank 1 (FORTRAN128 0.24, release 0.81)

The user: "FORTRAN128, yes, second bank". FORTRAN128 0.23 had 7111 bytes for the source (above the compiler) and 14136 for a compiled program (below it).

- **What moved**: the compiler and its tables to the top, and the source down to where the programs go (the addresses now: [LANGUAGES.md](../docs/languages/LANGUAGES.md#memory)). Compiling copies the source to bank 1 at $4002, its length at $4000 (the middle: a BASIC 7 program run by `RUN "NAME"` fills bank 1 from both ends; editor.asm `s1out`; the copy loop in the zero page $30-$50, as COBOL128's: [docs/C128.md](../docs/C128.md#bank-1-the-split)); the compiler reads it a line at a time from there (`s1line`, into `FLBUF`), and the program gets the room. The prompt (`mready`: after the end, an error, RUN/STOP + RESTORE) copies it back (`s1back`). `RUN "NAME"` leaves it in bank 1: loaded again, FORTRAN128 takes it back (`s1in`), and shback checks its sum as before. LOAD's and SAVE's buffer: $1300-$1BFF.
- **Why this**: the editor, LOAD, SAVE and the KERNAL's file calls see the source in bank 0 as always (editor.asm's editor is COBOL's too), and the compiled program runs as fast as before; the source is read once per compile, in order. The source always in bank 1 (47 KB to type) would need far lines in the editor; a program's data in bank 1, far arrays: both later steps if programs grow.
- **Room** in 0.31: the source 16831 bytes (with `INCLUDE`'s parts more), a program's code and data 16832 whatever the source's size (0.24: 20497 and 20498; the language has grown since).
- **Checked** in VICE x128 PAL (40 and 80 columns): the examples, and a 13.7 KB source compiled to 17 KB of code and run; the source back byte for byte after RUN/STOP + RESTORE and `RUN "NAME"`.

## The editor

Like BASIC: a line with a number is stored, the number alone deletes it, and the
screen editor works (cursor up to a listed line, change it, RETURN).
The keys of a line go through `edwait` (editor.asm; APL's too), which echoes them as
the KERNAL's CHRIN does and leaves it the RETURN; `edscrl` scrolls (C64: its own copy of
the screen and colours a row down, LDTB1 moved with them; C128: the editor's ESC W).
A line's rows are made first (`edlen`), then it is printed in them, so a long line's
half is never left at an edge.

```
10 PROGRAM HELLO
20 PRINT *, 'HELLO!'
30 END
RUN
```

The first number is the editor's line number. A FORTRAN label comes after it:
`70 100 CONTINUE` is editor line 70, with FORTRAN label 100.

| Command | What |
| --- | --- |
| `LIST`, `LIST 10-50`, `LIST -50`, `LIST 30-` | list (SPACE pauses, RUN/STOP stops) |
| `RUN` | compile and run |
| `NEW`, `NEW "NAME"` | forget the program (and its name); with a name: the new one's, for `SAVE` |
| `RENUM` | number the lines 10, 20, 30 ... |
| `SAVE "NAME"`, `SAVE` | save the source as text: `NAME.FOR`, a USR file, scratched first. `SAVE` alone (or `SAVE ""`, F8): the file worked on, the one last loaded, saved or named by `NEW "NAME"` (or opened from Bench), on its drive (shown: `SAVING "NAME" ON 8`; none: `?NO NAME ERROR`); kept across `RUN "NAME"` |
| `LOAD "NAME"` | load `NAME.FOR` (or `NAME`); any PETSCII text, SEQ or USR (txed64's too). `LOADING...` at once, a dot each 25.6 lines (0.21). Through the file API (`f_read`, the free memory one buffer, [docs/FILEAPI.md](../docs/FILEAPI.md); 0.22): BREAKOUT, 7.4 KB, 15.7 s in VICE's true 1541; SAVE likewise, `f_write` |
| `MAKE "NAME"` | compile and save a stand-alone program `NAME` (PRG) |
| `DIR`, `DIR *` | the disk's `.FOR` files (each language its own), every file (SPACE pauses) |
| `DRIVE 9` | use another drive (it starts with the one it was loaded from) |
| `HELP` | a short help |
| `EXIT`, `QUIT`, `BYE` | back to the shell that started it (or BASIC) |
| `RUN "NAME"` | run a program and come back, the source kept (a shell: [LANGUAGES.md](../docs/languages/LANGUAGES.md#as-shells)) |
| F1-F8 | `RUN`, `DIR`, `LIST`, `DIR *`, `LOAD"`, `MAKE"`, `HELP` (and the 128's HELP key), `SAVE` |
| RUN/STOP + RESTORE | a running program stopped: back to READY, the source kept; at READY: out, a program not saved asked about first (0.26, `nmleave`; `EXIT` does not ask) |
| CRSR up on the top row, CRSR down on the bottom row | (0.80, COBOL too) the listing scrolls: the line before the first program line on the screen comes in at the top, the one after the last at the bottom, as LIST prints them (RETURN on one edits it). A program line on the screen: a row that begins with digits and a space, that line in the program; none on the screen: the program's last line (up) or its first (down); at the start: nothing; past the end (0.23, COBOL 0.21): the screen up, an empty row at the bottom for a new line. A line LIST wraps over two rows comes in whole, the screen kept full |
| C= + RETURN | (0.87; not APL, ALJABR64, XBASE) a RETURN, and the next input on an empty row put in at the cursor (`edopen`) |
| C= + CRSR down, C= + CRSR right | (0.23, COBOL 0.21) an empty row below everything on the screen (`edbot`; 0.87); the end of the cursor's line (after its last character, a line's two rows one: txed64's C= + CRSR right); APL 0.21 too. C= + CRSR up would need SHIFT, which with C= switches the character set: not given |
| HOME | (0.28, all the languages) back to where this input began (`INROW`, `INCOL`), after the prompt; the row goes with the screen when it scrolls. The KERNAL's own row (`LXSP`) counts the scrolls: from 0 on the C64; on the C128 from 2, since a cursor key there halves it and sets bit 7. C= + HOME: the screen's top left; SHIFT + HOME: clear |
| RUN/STOP at READY | (0.80, COBOL and APL too) the sounds off: the SID's three gates, its volume (as at a program's end by RUN/STOP + RESTORE) |

## The language

It's a subset of FORTRAN 77, with a little FORTRAN 90 and C64 extras.
**An INTEGER has 16 bits** (-32768 to 32767); on the C64 there are `REAL` and `COMPLEX`
too ([docs/languages/FORTRAN.md](../docs/languages/FORTRAN.md)). Variable names are significant to 6 letters,
as in old FORTRAN.

```
PROGRAM NAME            SUBROUTINE S(A, B)      INTEGER FUNCTION F(N)   END
INTEGER A(100), N       DIMENSION B(10)          LOGICAL OK              IMPLICIT NONE (accepted)
X = (A + B) * C / 2 - MOD(N, 3) ** 2
IF (X .GT. 0) PRINT *, 'POSITIVE'
IF (X .LT. 0) THEN ... ELSE IF (X == 0) THEN ... ELSE ... END IF
IF (X) 10, 20, 30       (arithmetic IF: negative, zero, positive)
DO 10 I = 1, N, 2  ...  10 CONTINUE
DO I = 10, 1, -1  ...  END DO
DO WHILE (X .NE. 1)  ...  END DO               EXIT
GOTO 10   GO TO 10   CONTINUE   STOP   RETURN   CALL S(X, A(3))
PRINT *, 'X =', X       WRITE (*,*) X           READ *, A, B
```

- **Operators**: `+ - * / **`, `.EQ. .NE. .LT. .LE. .GT. .GE.` (and `== /= < <= > >=`),
  `.AND. .OR. .NOT.`, `.TRUE. .FALSE.`. Division truncates toward zero, as FORTRAN's does.
- **PRINT**: text as written, each number with a space in front. A comma at the end
  keeps the cursor on the line (an extension): `PRINT *, 'YOUR GUESS',` then `READ`.
- **FORMAT** (0.27): `PRINT 100, I, X`, `WRITE (*,100)`, `WRITE (2,100)`, or the text itself,
  `PRINT '(I5,F8.2)', I, X`. `Iw`, `Fw.d`, `Ew.d`, `Aw` (a text in the list), `nX`, texts, `nH`,
  `/`, a count before a field or one level of `( )`, `$` last: no new line. Width 0: as wide as
  needed. Too wide: stars. More items than fields: a new line, again from the last group. The first
  character is printed, not a line printer's control. Settled while compiling (`fmtsel`, `fnext`);
  the fields' routines are `rt_fmi`, `rt_fmf`, `rt_fme`. `READ` with one reads as `*`. Integers in
  an `F` and reals in an `I` are converted.
- **Strings**: `'IT''S'` or `"..."`. Inside double quotes the screen editor's quote
  mode works, so colour and cursor codes can be typed into a string.
- **Comments**: a line starting with `C ` or `*`, or anything after `!`. Watch out:
  `C = 1` at the start of a line is a comment, as on the old punch cards.
- **Subroutines and functions** take their arguments by reference, as FORTRAN does,
  with up to 8 arguments. Array arguments are declared `INTEGER A(N)` or `A(*)`.
  There's no recursion, because all variables are static.
- **Arrays** have one or two dimensions, from 1 (0.18: `INTEGER B(40,25)`, `B(X,Y)`).
  Column-major as FORTRAN's (B(1,1), B(2,1), ... first), so a 2-D array passed to a
  1-D dummy, or `DATA`, sees the same order as in any FORTRAN; the first dimension up to
  255. Each of the program's own 2-D arrays has a column table under it (2 bytes a
  column, filled at the start), so `B(X,Y)` costs an add, not a multiply; a 2-D dummy
  (`INTEGER A(40,*)`, the first dimension a number) multiplies. As with 1-D arrays,
  subscripts are not checked.
- **DATA** (0.18): `DATA P /262, 294, -330/, N /7/`: whole scalars or arrays from their
  first element, up to 124 values an item, 16 items; set once before the main program
  starts, wherever the DATA stands (also in a subroutine). No repeat counts or `A(3)`.

### Extras for the C64

| Functions | Subroutines (`CALL ...`) |
| --- | --- |
| `ABS(X)` `MOD(A,B)` `MIN(A,B)` `MAX(A,B)` | `CLS` clear the screen |
| `RND(N)`: a random number 1..N | `COLOR(BORDER, SCREEN)`, `INK(C)`: colours 0-15 |
| `KEY()`: the key pressed (0 for none) | `LOCATE(ROW, COL)`: the cursor |
| `JOY(P)`: joystick port P: 1 up, 2 down, 4 left, 8 right, 16 fire | `PLOT(X, Y, CHAR, COLOUR)`: a screen code at column X, row Y |
| `PEEK(ADDR)` | `POKE(ADDR, V)` |
| `ITIME()`: sixtieths of a second since RUN (BASIC's `TI`) | `WAIT(T)`: T sixtieths of a second (the jiffy clock) |
| | `SOUND(HZ, T)`: a note, e.g. `SOUND(440, 30)` |
| | `NOTE(HZ)` (0.18): SOUND's note that does not wait: the pitch, the gate on, back at once; `NOTE(0)` this VOICE's gate off; `QUIET`: all three off (and at the program's end) |
| | `TEXT(X, Y, 'HI', C)`, `PLOTS(X, Y, A, N, C)` (0.18): a text, or N screen codes from an array (a 2-D array's row: `B(1,Y)`), straight into the screen and colour RAM as PLOT, clipped at the line's end (below) |
| `FRE()`: bytes free between the code and the data | `SYS(ADDR, A, X, Y)`: machine code; `IREG(1..4)`: A, X, Y, P after it |
| `ICLOCK(1..3)`: the clock's hours, minutes, seconds (BASIC's `TI$`) | `CLOCK(H, M, S)`: set it |
| `SCREEN(X, Y)`, `SCOLOR(X, Y)`: the screen code and colour there | `VOLUME(V)`, `WAVE(W)` (16, 32, 64, 128), `VOICE(N)`: for SOUND |
| `POS()`, `ROW()`: the cursor | `REVERS(ON)`: reverse text to the end of the line |
| `GETKEY()`: a key, waited for | `DOS('S0:OLD')`: a command to the drive |
| `BORDER()`, `PAPER()`: the colours | |
| `MOUSE(N)`: a 1351 in port 1 (0.16, below) | |
| `STATUS()`: ST; `IDOS()`: the drive's error from the last OPEN or DOS | |

**Files** (SEQ, text: one number a line, as PRINT writes it):
`OPEN (2, FILE='HISCORE', STATUS='REPLACE')` (`'NEW'`: write a new file,
`'REPLACE'`: write over, `'OLD'` or none: read; `POSITION='APPEND'`: add to it),
`WRITE (2, *) A, B`, `READ (2, *) N` (0 and `STATUS()` 64 at the end), `CLOSE (2)`.
Units 1-14; files left open are closed when the program ends.

RUN/STOP breaks a running program (it's checked in every loop).

**The mouse** (C64 0.16, C128 0.17): `MOUSE(1)`, `MOUSE(2)` the X and Y movement since last asked (in the 1351's steps, about a pixel; down is +), `MOUSE(3)` the buttons held or pressed since (1 left, 2 right), `MOUSE(0)` 1 once a mouse has moved. In the runtime, not in FORTRAN with PEEK, so the motion is smooth whatever the program does: the first `MOUSE()` puts a small reader in front of the IRQ (as run64's `common/ports.inc` does, docs/GUI.md "The pointer in the IRQ"): once a frame the SID's POT lines, the 1351's mod-64 deltas (bit 0 noise), the buttons latched; the program's end, BREAK and RUN/STOP + RESTORE put the IRQ back. A joystick in port 1 is not taken for a mouse (its POT lines do not move). The left button is also the KERNAL's SPACE, the right one `1` (port 1's lines are the keyboard's). 350 bytes of the runtime (rt.asm, `FMOUSE`: FORTRAN's builds only, COBOL's unchanged).

**TEXT and PLOTS**: the row's place is found once, then the characters, then their colours. On the 128's 80 columns two streams: the VDC's address set once (registers 18, 19), register 31 chosen once, the characters written one after another to $D601 as the VDC counts on, then the attributes the same way (their top bits, the character set, from the row's first cell). A whole 40 x 24 screen from an array, jiffies, VICE PAL: C64 PLOTS 8.8, 960 PLOTs 50 (5.7 times); C128 40 columns 9.2 and 56; 80 columns 10.8 and 83 (7.7 times; one character at a time it was 49), 80 x 24 19.9 and 166 (was 97). TEXT's string is converted as PRINT shows it (control codes skipped). COBOL has `CALL "TEXT"` too (its manual).

## Errors

The messages are BASIC-style, with the editor's line number:
`?SYNTAX ERROR IN 30`, `?UNDEF'D STATEMENT ERROR IN 90`,
`?BLOCK ERROR IN 50` (an IF or DO not closed), `?NOT AN ARRAY`, `?ARGUMENT COUNT`,
`?DUPLICATE LABEL`, `?REDEFINED`, `?TABLE FULL`, `?OUT OF MEMORY`,
`?UNDEFINED NAME` (a subroutine never written). At run time:
`?DIVISION BY ZERO`, `BREAK`. Disk errors show the drive's own text,
for example `62,FILE NOT FOUND,00,00` or `NO DRIVE 9`.

## How it fits into run64

The conventions are from `docs/SHELL.md`, `APPS.md`, `MEMORY.md`, `DEVICES.md`,
`common/app.inc`, `proginfo.inc` and `more.inc`. `tests_run64.py` checks each of them.

- **The file's head** follows `prog_info`: `10 SYS2168`, `20 REMX +PNCEIODAJKLTH #TEBI`,
  `21 REMX ?RUN64 FORTRAN, A TOY FORTRAN COMPILER`, `22 REMX .FOR/R`, then BASIC's end,
  `PI`, the letters, and the code. It loads at $0801 and is named `FORTRAN.R64`.
- **Start and end** use a port of `app.inc`. `sys_init` keeps the SYS's stack pointer,
  $02-$2A, the VIC-II registers, COLOR, MODE, CINV and R6510. `BYE` is `sys_quit`:
  the keys let go, the SID silenced, everything given back, the cursor reset, then RTS.
  It never resets the machine and never calls RESTOR, IOINIT or CINT.
- **Arguments** are read from BUF+COUNT before anything else: a name, maybe quoted
  with `,T`, and `/R` and `/Dn`. A token in BUF means it was run from BASIC, with
  no arguments. Minibench's form `FORTRAN.R64 "GUESS.FOR",U` works.
- **Memory**: the TPA and the RAM under BASIC's ROM, switched out while it
  runs (nothing calls BASIC; BYE puts it back). The runtime is at $0801-$1DE6,
  compiled programs (code and data) go up to $5C00, the compiler and its
  tables are at $5C00-$9FB8, the source is up to $BF00, `REAL`'s part at $C000-$CBDE ([docs/languages/LANGUAGES.md](../docs/languages/LANGUAGES.md#memory));
  $BFF0-$BFFF keep the shell's sum while `RUN "NAME"` runs.
  KEEP, $0300, LAUNCH ($0334-$03FB) and $CC00-$CFFF are left alone.
  A program made by MAKE needs no RAM under the ROM.
- **Disk**: it uses the drive it came from (FA, 8 if lower) and reads the error
  channel after every open, load, save and scratch, showing the drive's text. A
  file is scratched before it's saved. Sources are PETSCII text (USR). `.FOR` is
  added only to a name typed without a dot, and a USR file is retried as `,U`
  when the drive answers 64.
- **`more`**: SPACE pauses LIST and DIR.
- **Programs made by MAKE** have their own head (`20 REMX +PNCEIOJKH #T`,
  `21 REMX ?MADE WITH RUN64 FORTRAN`, and an icon with its name, line 4352) and start with `sys_init`. A program
  that only printed text ends as INFO does, with its output left on the screen.
  One that took the screen (colours, PLOT, CLS, SOUND, POKE) ends through `sys_quit`.

Two exceptions, on purpose. A compiled program's own PRINT output doesn't call
`more`, because that would eat the keys a game reads with `KEY()`. And it's built
with its own assembler, not ca65, so it doesn't include `app.inc` but carries a
port of it.

## Limits

Integers of 16 bits, arrays of one or two dimensions, no REAL in FORTRAN128, no FORMAT
for READ, no CHARACTER variables or recursion. Up to 64 names and 64 labels per program unit, 32
subroutines and functions, and 16 nested blocks. About 8 KB of source and
15.9 KB for the compiled program and its data (FORTRAN128: 17.6 KB each).
