# Shells

How our shells run programs and get the machine back, and what a program does to fit in. The machine underneath (ROM, memory, files) is in [SYS.md](SYS.md); the details of Minibench's launcher, step by step, in [RUNNING.md](RUNNING.md).

## What a shell is

A C64 has no operating system to return to: a program that ends goes back to BASIC and `READY.` A **shell** is a program that lists or takes commands, loads and runs other programs, and comes back when they end. It does this with a small **resident part** (the launcher) outside the TPA, hooked into BASIC's READY vector (IERROR, $0300): when the program ends through BASIC, the launcher loads the shell again.

The shell itself lives in the TPA like any program and is loaded again after each one; only the launcher stays.

## Our shells

| Shell | What | Status |
| --- | --- | --- |
| Minibench (`mb64`) | a GUI shell: the directory as a list with icons, drive buttons, directories and disk images, the Ultimate's mounting ([MINIBENCH.md](MINIBENCH.md)) | built |
| umon64 | a very small command-line shell in the manner of run64's kmon64: type a program's name and its arguments, see how it ended; for testing running programs with arguments (below) | built |
| Minibench, small and large | Minibench may split into a smaller version (the list and running) and a larger one (more file handling, the editor's EDIT, ...) | an idea |

All of them use the same launcher and the same rules, so a program written for one runs from any of them, and from run64's loader.

The resident editor's C= + R ([EDITOR.md](EDITOR.md)) is a tiny shell of the same kind: its own hook on $0300 brings the editor back after the program runs.

## The launcher

- Lives at $0334-$03FB (8 unused bytes and the tape buffer, 200 bytes); points $0300 at its hook while a program runs.
- Holds a signature (so the shell knows it is coming back rather than starting fresh), the program's drive and the length of its name (the name itself is the start of the command line in BUF), the shell's own file and drive, the shell's state to restore (Minibench: the chosen file and the first row), and how the program ended.
- Loads the program to $0801 (secondary address 0, as `LOAD"NAME",8`) and RUNs it as BASIC's RUN does (LNKPRG, RUNC, STXTPT, NEWSTT). A program must therefore be at $0801 with a BASIC line (a `SYS` for machine language).
- On return: puts $0300 back, keeps the ending (X: $80 READY, a BASIC error number, $F0 + the KERNAL's error when it could not be loaded), stays in BASIC if RUN/STOP is held, waits for the keys to be let go and empties the keyboard buffer, loads the shell again (by a name with a path, `//:MB64`, then by its plain name) and RUNs it.

Details: [RUNNING.md](RUNNING.md). The code: `common/launcher.inc`; each shell defines `SHELL_SIG` (two characters, so it knows the launcher is its own) and `SHELL_FILE` (the file it is loaded again from) in its config.inc.

## The current drive and directory

- The program finds the drive it was loaded from in FA ($BA): its "current drive".
- The current directory is the drive's own (sd2iec, CMD, the Ultimate): the shell goes there with `CD:` before running, so the program finds its files beside it by plain name.
- The shell does not keep a path: it lists whatever directory the drive is in when it comes back. A program that changes directory leaves the shell there.

## Arguments

The convention of run64's kmon64, so programs work with its shells and ours (pip from run64 reads its arguments this way):

- The shell leaves the **command line** in BASIC's input buffer (BUF, $0200-$0258): the program's name, then the arguments as typed, then $00 (`TXED64 NOTES.TXT`).
- **COUNT** ($0B) is the index in BUF where the arguments start: just after the name (at a space, or at the $00 when there are none).
- LOAD and RUN do not touch either, so they are there when the program starts. The program reads them at once, before anything that uses BUF (INPUT, the BASIC line editor).
- **Run from BASIC** (`RUN` typed): BUF holds the line as BASIC tokenized it, starting with the RUN token ($8A, bit 7 set). A program that finds bit 7 set in BUF's first byte was not started by a shell and has no arguments.
- Reading them, as kmon64 and pip do: from BUF + COUNT, skipping spaces; a name may be quoted (`"MY FILE"`); the arguments end at $00 (kmon64 also stops at `:`); options as `/A` (pip).
- Minibench gives the name alone (COUNT at the $00); its EDIT will add the file's name as an argument.

A BASIC program can read them too: `A=PEEK(11)` first, then the characters from `PEEK(512+A)` up to a 0 (umon64's test program HELLO does that).

Still to settle: how a program returns a result beyond how it ended (an exit code), and whether the shell keeps the last command line.

## umon64

A small command-line shell (`umon/`, `make umd64` for a disk with it and two BASIC test programs). It prints its prompt, the current drive (`8> `), and reads a line with the screen editor, so an earlier line can be run again by moving the cursor up to it and pressing RETURN.

| Command | What |
| --- | --- |
| `NAME ARGS` | load NAME from the current drive (and directory) and RUN it with the arguments |
| `"NAME" ARGS` | the same, for a name with spaces or one that is also a command |
| `$` | the directory |
| `@` / `@CMD` | the drive's status / send CMD to the drive (`@CD:GAMES`, `@I`) |
| `#N` | the current drive is N (8-30) |
| `X` | back to BASIC |

When the program ends, umon64 comes back and says how: `-- END`, `-- ERROR 17` (a BASIC error number), `-- NOT LOADED: FILE NOT FOUND`. The output of the program stays on the screen above.

## What a program does to fit in

The full list, with the reasons, is in [RUNNING.md](RUNNING.md); in short:

- At start, keep what will be changed: BASIC's zero page, the IRQ vector and interrupt sources, $01, the VIC-II registers, the colours, the cursor colour and SHIFT + C= (COLOR, MODE), the stack pointer.
- End through BASIC: `RTS` from the `SYS` with the stack as it was, `END`, or an error. Not a reset.
- On quitting: wait until no key is held (at most about a second), silence the SID, put everything back, empty the keyboard buffer (NDX), clear the screen editor's modes (QTSW, INSRT, RVS), clear the screen.
- Never RESTOR, IOINIT or CINT: they reset what the shell set up.
- Leave $0300-$0301 and $0334-$03FB alone.
