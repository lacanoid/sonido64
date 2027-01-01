# The languages' editor

FORTRAN, COBOL, CBASIC, MASM64, SNOBOL and PROLOG are used the same way: you type a program with line numbers, as in BASIC, and give short commands. This page is the reference for all of them; what differs is in each language's manual. APL, FORTH, ALJABR64 and XBASE answer each line at once and have ways of their own.

[Starting](#starting) · [Typing a program](#typing-a-program) · [Commands](#commands) · [Keys](#keys) · [Errors](#errors) · [Files](#files)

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
| `RENUM` | number the lines 10, 20, 30, ... |
| `LOAD "NAME"` | load a program; the language's extension (`.FOR`) need not be typed |
| `SAVE "NAME"` | save it as a text file |
| `SAVE` | save it again under the name it has; `?NO NAME ERROR` if it has none |
| `MAKE "NAME"` | save the compiled program: it runs by itself, from the shell or with `LOAD` and `RUN` in BASIC (not in SNOBOL and PROLOG) |
| `DIR` | this language's programs on the disk; `DIR *`: every file |
| `DRIVE 9` | use drive 9 from now on |
| `HELP` | a short reminder |
| `EXIT`, `QUIT`, `BYE` | leave. Save first: these do not ask |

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
| RUN/STOP | stops a listing; at the prompt: silence |
| RUN/STOP + RESTORE | while a program runs: stop it, back to the editor, the source is kept. At the prompt: leave; you are asked first if the program is not saved (Y saves, N leaves, RUN/STOP stays) |

## Errors

A mistake is shown with its line, as in BASIC: `?SYNTAX ERROR IN 30`. `LIST 30`, correct it, RUN again. Most languages stop at the first mistake; MASM64 shows all of them at once.

## Files

Programs are plain PETSCII text without the editor's line numbers; `LOAD` numbers the lines 10, 20, 30, ... TXED64 and other text editors can open them.
