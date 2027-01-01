# The languages' editor

FORTRAN, COBOL, CBASIC, MASM64, SNOBOL and PROLOG are used the same way: you type a program with line numbers, as in BASIC, and give short commands. This page is the reference for all of them; what differs is in each language's manual. APL, FORTH, ALJABR64 and XBASE answer each line at once and have ways of their own.

[Starting](#starting) · [Typing a program](#typing-a-program) · [Commands](#commands) · [Going to a name](#going-to-a-name) · [Numbers](#numbers) · [Keys](#keys) · [Errors](#errors) · [Files](#files)

## Starting

| From | How |
| --- | --- |
| Bench | choose the language, RETURN; or a program of it (`.FOR`, `.CBL`, ...) |
| CLI or imon | `FORTRAN`; with a program loaded: `FORTRAN GUESS`; loaded and run: `FORTRAN GUESS /R` |
| BASIC | `LOAD"FORTRAN.R64",8` and `RUN` |
| the C128's shell, CLI128 | `FORTRAN128` |

The banner says the version and how many bytes are free. `EXIT` goes back to where you came from.

## Typing a program

A line that begins with a number is kept, in the order of the numbers. A line without one is a command.

```
20 PRINT *, 'WORLD'
10 PRINT *, 'HELLO'
LIST
```

- **Change a line**: type it again with the same number; or `LIST`, move the cursor up to it, change it, RETURN.
- **Delete a line**: its number alone.
- **Put a line between**: any number between the two. Out of numbers: `RENUM`.
- Spaces at the start of a line are kept, so you can indent.
- **A line has at most 80 characters.** A longer one in a file you load is cut there, and `LOAD` says how many were: `1 LINE CUT TO 80`. In APL and CBASIC a line may have 250.

## Commands

| Command | What it does |
| --- | --- |
| `RUN` | compile the program and run it |
| `RUN "NAME"` | run another program from the disk, then come back; your source is kept |
| `LIST` | show the program. `LIST 100`: one line; `LIST 10-50`, `LIST -50`, `LIST 30-`: a part. SPACE pauses, RUN/STOP stops |
| `NEW` | forget the program. `NEW "NAME"`: and the next one is called NAME |
| `LIST NAME` | from the line that defines NAME ([below](#going-to-a-name)) |
| `NAMES` | every line that defines a name; `NAMES SHOW`: the lines that define SHOW |
| `RENUM` | number the lines 10, 20, 30, ... |
| `AUTO`, `AUTO 100` | the next number is offered after each line ([below](#numbers)); `AUTO` again: no more |
| `ZEROS` | numbers with five digits, `00100`; again: without |
| `NUMBERS` | files with line numbers in them; again: without (not in CBASIC, whose files always have them) |
| `LOAD "NAME"` | load a program; the language's extension (`.FOR`) need not be typed |
| `SAVE "NAME"` | save it as a text file |
| `SAVE` | save it again under the name it has; `?NO NAME ERROR` if it has none |
| `MAKE "NAME"` | save the compiled program: it runs by itself, from the shell or with `LOAD` and `RUN` in BASIC (not in SNOBOL and PROLOG) |
| `DIR` | this language's programs on the disk; `DIR *`: every file |
| `DRIVE 9` | use drive 9 from now on |
| `HELP` | a short reminder |
| `EXIT`, `QUIT`, `BYE` | leave. Save first: these do not ask |

## Going to a name

Put the cursor on a name in the listing and press **CTRL + G**: the page begins at the line that defines it. Press it again there: back to where you were. With the cursor on a line's number it goes back, too.

| Language | What defines a name |
| --- | --- |
| FORTRAN | `PROGRAM`, `SUBROUTINE`, `FUNCTION`; a label (`GOTO 77`) |
| COBOL | a paragraph, a section, an item with its level (`05 PRICE`), `FD`, `SELECT` |
| CBASIC | a `REM` alone in its line (`1000 REM DRAW THE SCREEN`), `DIM`, `DEF FN`; on a number (`GOSUB 1000`), that line |
| MASM64 | the first word of a line that is no instruction: a label, `NAME = VALUE` |
| SNOBOL | a label |
| PROLOG | a rule or fact: the first with that name |

`NAMES` lists these lines, `LIST NAME` shows the program from there. The editor reads the text each time, so nothing has to be compiled first. A name in quotes or in a remark counts as well: the editor does not know the difference.

**In a program of several files** (FORTRAN's `INCLUDE`, COBOL's `COPY`, MASM64's `.INCLUDE`) CTRL + G goes to the other files when the name is not in this one. It loads the right one, so a text that was changed is saved first: you are asked, and N stays where you are. If no file has the name you are back at the same line.

`RUN` and `MAKE` then use the **main file**, the one you started from, whatever part is in the editor: they load it first. `LOAD` and `NEW` begin another program.

## Numbers

- **Typed**: up to seven digits with zeros in front, up to 65535: `000100 STOP RUN.` is line 100.
- **`AUTO`**: after a line goes in, the next number (10 more) stands in the new row. RETURN right after it ends that, until the next line you type with a number. A line that is there already is never offered. To give a command, go to a free row or press RETURN first.
- **`ZEROS`** changes only how numbers are shown. COBOL starts with them on.
- **`NUMBERS`**: `SAVE` writes each line's number and `LOAD` takes it from the file, also in the parts a program includes. COBOL writes six digits, columns 1 to 6, as the standard has it; a `*` right behind them makes the line a remark.

## Keys

| Key | What it does |
| --- | --- |
| F1 | `RUN` |
| F2, F4 | `DIR`, `DIR *` |
| F3 | `LIST` |
| F5 | `LOAD"` |
| F6 | `MAKE"` (SNOBOL, PROLOG: `SAVE"`) |
| F7 (C128: HELP too) | `HELP` |
| F8 | `SAVE` |
| CRSR up on the top row, CRSR down on the bottom row | the listing scrolls |
| HOME | the cursor back to where you were typing |
| C= + HOME | the cursor to the top left of the screen |
| SHIFT + HOME | clears the screen |
| C= + CRSR right | to the end of the line |
| C= + CRSR down | to an empty row below everything on the screen |
| C= + F1, F3, F5, F7 | the program's first page, a page up, a page down, its last page with an empty row below |
| RETURN | the line goes in |
| SHIFT + RETURN | to the next row; the line does not go in |
| C= + RETURN | the line goes in, and an empty row opens below it: to put lines between others |
| CTRL + G | go to where the name under the cursor is defined, and back ([below](#going-to-a-name)) |
| RUN/STOP | stops a listing; at the prompt: silence |
| RUN/STOP + RESTORE | while a program runs: stop it, back to the editor, the source is kept. At the prompt: leave; you are asked first if the program is not saved (Y saves, N leaves, RUN/STOP stays) |

## Errors

A mistake is shown with its line, as in BASIC: `?SYNTAX ERROR IN 30`. `LIST 30`, correct it, RUN again. Most languages stop at the first mistake; MASM64 shows all of them at once.

## Files

Programs are plain PETSCII text without the editor's line numbers (with them after [`NUMBERS`](#numbers)); `LOAD` numbers the lines 10, 20, 30, ... TXED64 and other text editors can open them.
