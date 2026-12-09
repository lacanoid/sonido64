# Minibench (mb64)

A small shell for the C64 in the style of Sonido64: it lists the files on the current drive and runs the one chosen. When the program ends, Minibench comes back by itself.

## Starting

`make mbd64` builds `build/mb64.d64`: Minibench is its first file, so `LOAD"*",8` and `RUN` start it (in VICE: drag the image in). The disk also has Sonido64 and the JOUST64 table.

## Use

| Key | What it does |
| --- | --- |
| CRSR up/down | choose a file |
| CRSR left/right | a page up/down |
| HOME | the first file |
| RETURN, R | run the chosen file (PRG only) |
| L | read the directory again (after changing the disk) |
| D | the next drive: 8, 9, 10, 11, 8 ... |
| Q, C= + Q | quit to BASIC (`RUN` starts Minibench again): only with `MB_QUIT = 1` |

Mouse (1351 in port 1): click a file to choose it, double-click it to run it; click a button; the arrows at the right scroll; the close box at the top left quits (with `MB_QUIT = 1`). Joystick (port 2, or port 1 until a mouse is seen): up/down choose, fire runs.

The bottom line shows the blocks free and the number of files, the drive's error message when there is one, and how the last program ended when it ended with a BASIC error.

## Settings

In [mb/config.inc](../mb/config.inc); change and rebuild:

- `MB_QUIT`: 0 (the default) leaves out the close box, the QUIT button and the keys Q and C= + Q, so Minibench is the machine's shell; 1 puts them in.
- `DCLICK`: the time for a double click, in frames.
- `MB_FILE`: the file Minibench is loaded again from when a program ends (`MB64`).

## How a program is run and how Minibench comes back

At start Minibench copies a small launcher (`mb/launcher.inc`, 192 bytes: the whole tape buffer) into the tape buffer ($033C). To run a file it gives the machine back as it found it (IRQ, VIC-II registers, colours), fills in the file's name and drive, and jumps there. The launcher:

1. hooks BASIC's error/READY vector ($0300);
2. loads the file to the start of BASIC (like `LOAD"NAME",8`: a program saved for another address is moved to $0801);
3. RUNs it (as run64's loader: LINKPRG, RUNC, STXTPT, NEWSTT).

When the program ends, BASIC goes to READY (or an error, or RUN/STOP + RESTORE) through $0300. The launcher then takes its hook out and keeps how it ended. It waits until no key is held (at most about a second) and empties the keyboard buffer, so the keys that ended the program (C= + Q in Sonido64) are not typed into anything; then it loads `MB64` again from the drive Minibench came from. Minibench reads what the launcher kept (the drive, the file, the list's position, the error) and shows the list as it was. Holding RUN/STOP while the program ends stays in BASIC instead.

So a program returns nicely when it ends through BASIC (an `RTS` from its `SYS`, `END`, the end of a BASIC program) and leaves the tape buffer and $0300 alone. Sonido64 does since V0.20. If the disk in Minibench's drive was changed, `MB64` is not found and the machine stays in BASIC.

## Shared with Sonido64

`common/`: `theme.inc` (all the colours, in one place to change), `font.inc` (the chars14_mac codes and the `fcode`/`stext` macros), `text.inc` (text output and numbers), `ports.inc` (control ports, mouse movement, the pointer sprite).
