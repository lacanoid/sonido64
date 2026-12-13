# Running programs from a shell, and coming back

The shells in general, and arguments: [SHELL.md](SHELL.md). CHECKLIST runs programs the same way ([CHECKLIST.md](CHECKLIST.md#running-programs-checklist-as-a-shell)), keeping its place in KEEP and the list's name past the command line in BUF. This file: how Minibench (`mb/`) starts a program and gets the machine back when it ends, and what a program has to do (and leave alone) so that it returns nicely. Sonido64 is written to these rules; run64's loader (`tools/loader.s` and `kmon.s` in the run64 repository) works the same way, and Minibench's launcher is modelled on it.

## The idea

A C64 has no operating system to return to: a program that ends goes back to BASIC, which prints `READY.` That passes through one vector, IERROR at $0300 (BASIC's error and READY handler; X holds the error number, $80 for READY). A shell leaves a small resident part in memory that programs do not use, points $0300 at it, and loads and runs the program. When the program ends, BASIC jumps through $0300 into the resident part, which loads the shell again.

## Memory the shell keeps

| Where | What |
| --- | --- |
| $0300-$0301 | IERROR: points into the launcher while a program runs |
| $0110-$013E | KEEP: the shells' data ([SHELL.md](SHELL.md)) |
| $0334-$03FB | the launcher: 8 unused bytes and the tape buffer ($033C-$03FB) |

Everything else belongs to the program. The tape buffer is free on a machine with no tape in use, and most programs leave it alone; a program that uses the tape, or keeps its own data there, cannot return.

The launcher is the same in every shell; KEEP holds the program's drive and name length, Minibench's own drive and file name, the list's position (the chosen file and the first row), and how the program ended ([SHELL.md](SHELL.md), The launcher).

## Starting a program

1. **Choosing it.** Minibench lists the current directory of the current drive. Going into a directory or a disk image sends `CD:NAME` to the drive (sd2iec, CMD HD / FD / RAMLink), and PARENT sends `CD←`; the drive keeps its current directory itself. So when a program is chosen the drive is already in its directory: nothing more has to be sent.
2. **Giving the machine back.** Minibench undoes what it changed at start: its raster IRQ (the IRQ vector at $0314 back to the KERNAL's, CIA 1's timer on), the VIC-II registers ($D011, $D015, $D018, $D01A, $D020, $D021), the cursor colour ($0286) and the SHIFT + C= switch ($0291). It clears the screen, prints `LOADING NAME`, and gives BASIC a fresh stack (the stack pointer at $FA, as after RUN).
3. **The command line.** Minibench puts the file's name in BASIC's input buffer (BUF, $0200) with a $00 after it, and COUNT ($0B) at that $00: a command line with no arguments ([SHELL.md](SHELL.md), Arguments).
4. **The launcher** (`common/launcher.inc`, shared with imon) waits until RETURN or fire is let go, points $0300 at its hook (keeping the old value), and loads the file by its name (taken from the command line in BUF) from the program's drive, with secondary address 0: like `LOAD"NAME",8`, to the start of BASIC ($0801; a file saved for another address is moved there). The KERNAL leaves the drive's number in $BA (FA), so the program finds "the current drive" where it was loaded from, and its own files beside it in the same directory.
5. **RUN.** As BASIC's `RUN` would: LNKPRG ($A533) relinks the lines, VARTAB is set to the program's end, RUNC ($A659) clears the variables, STXTPT ($A68E) points at the first line, NEWSTT ($A7AE) runs it. A machine-language program with a `SYS` line starts that way like any BASIC program.

**Booting instead** (Minibench 0.62): a program whose letters have `!B`, or one chosen with B or SHIFT + RETURN, is not started this way but booted: a reset with a fake cartridge at $8000 that, on the empty machine, loads it the same way (`LOAD"NAME",8`, to $0801) and RUNs it; nothing is hooked, so it does not come back ([MINIBENCH.md](MINIBENCH.md#booting-a-program)).

A file that is not at $0801 with a BASIC line (code meant for `LOAD"NAME",8,1` and a `SYS` typed by hand) cannot be started like this: it is loaded to $0801 and runs as nonsense.

## Coming back

When the program ends through BASIC, BASIC goes to READY through $0300, and so into the launcher's hook (`l_hook`):

1. It puts the old $0300 back, and keeps X: $80 for READY, a BASIC error number otherwise ($F0 + the KERNAL's error number when the program could not be loaded: $F4 file not found, $F5 no device).
2. If RUN/STOP is held, it stays in BASIC: `READY.` as usual. (Minibench can be started again with `RUN` if it is still in memory, or loaded again.)
3. It waits until no key is held (at most about a second), then empties the keyboard buffer (NDX, $C6). Otherwise the keys that ended the program, C= + Q in Sonido64 for example, would be typed into BASIC's `READY.` line.
4. It brings Minibench back. With xdos64 and an REU, the nucleus's launcher first asks xdos64 for the copy Minibench keeps in the REU (`rx_shell`, [XDOS.md](XDOS.md#the-reu)): a few milliseconds, no disk. Otherwise it loads it: `SHELL_FILE` (`//:BENCH`, `//:UBENCH` or `//:MB64` by the build, from the root directory on sd2iec and CMD drives; a 1541 ignores `//:`), and if that fails, `BENCH` from the current directory.

With xdos64 and an REU the program itself (step 4 of starting) comes from the REU when it was loaded before: the nucleus's launcher asks the program cache first ([XDOS.md](XDOS.md#programs-loaded-from-the-reu)). Loading by a name with a path does not change the drive's current directory.
5. It RUNs Minibench the same way. Minibench finds its own mark in KEEP and an ending to report, reads what was kept, reads the directory and shows the list as it was, with how the program ended on the status line when it was an error.

If neither name loads (the disk was changed, the drive is off), the machine stays at `READY.`

![Running a program from Minibench and coming back: a sequence diagram](img/diagrams/running_seq.svg)

## What a program must do to return nicely

**End through BASIC.** Any of these works:

- `RTS` from the code a `SYS` started, with the stack as it was then (keep the stack pointer at start with `TSX`, put it back with `TXS` before the `RTS`, and the stack page below it untouched);
- `END`, or the end of a BASIC program;
- a BASIC error;
- RUN/STOP + RESTORE: the ROM's NMI handler resets the KERNAL's vectors ($0314-$0333) and the screen, then BASIC's warm start goes through $0300, so the launcher brings the shell back (tested from txed64 in VICE). RUN/STOP is still held at that moment: the launcher waits for it to be let go, about a second at most, and only if it is still held then stays in BASIC (before launcher 3 it stayed whenever RUN/STOP was down, so RUN/STOP + RESTORE always ended in BASIC).

A reset (`SYS 64738`, a cartridge's reset, a jump into the KERNAL's start) cannot return: it clears $0300 and the tape buffer (KEEP survives it).

**Leave alone:** $0300-$0301, $0110-$013E (KEEP), and $0334-$03FB.

**Don't reset the machine's state when quitting:** no RESTOR ($FF8A), IOINIT ($FF84) or CINT ($FF81). They put the KERNAL's vectors ($0314-$0333), the I/O chips and the screen editor back to their power-on state, not to the state the shell left: a shell's own IRQ, vectors, colours and settings are lost. Give back what was kept instead (below). Sonido64 called them until V0.19 and did not come back to run64's loader (its sprites in the tape buffer did not help either).

**Give back what was changed**, and keep a copy at start so it can be:

| What | Why |
| --- | --- |
| BASIC's zero page ($02-$8F) | BASIC's pointers (TXTTAB, VARTAB, the line being run, CHRGET) are there; BASIC carries on after `SYS` |
| the IRQ vector ($0314) and the interrupt sources (VIC-II IRQ off, CIA 1's timer IRQ on) | the KERNAL's IRQ scans the keyboard and blinks the cursor |
| the stack pointer | to `RTS` back to the `SYS` |
| $01 ($37: BASIC and KERNAL ROMs in) | BASIC must be there to carry on |
| VIC-II: screen and font ($D018), sprites ($D015), $D011, colours ($D020, $D021) | so the shell, or BASIC, looks as it did |
| the cursor colour ($0286), SHIFT + C= ($0291) | the same |
| the SID's volume | silence: a note left playing goes on |

and **before returning**: wait until the keys are let go, empty the keyboard buffer ($C6) and clear the screen editor's modes (quotes $D4, inserts $D8, reverse $C7), so nothing stray is typed or printed.

All of this is shared code: `sys_init` (at start) and `sys_quit` in `common/app.inc` ([SHELL.md](SHELL.md#what-a-program-gives-back-commonappinc)), used by Sonido64, Minibench and the commands; it also leaves the KERNAL's cursor as new (not blinking, not shown, `GDCOL` = `COLOR`), else it comes back in a colour of the program's screen.

**What need not be given back:** the screen's contents and colour RAM (the shell draws its own), the memory from $0801 up (the program's own; the shell is loaded again), the SID's other registers.

## The drive's state

Minibench does not track the path. It relies on the drive keeping its current directory while the program runs and after it ends, and lists whatever directory the drive is in when it comes back. A program that changes directory itself leaves Minibench there; one that resets the drive (`UJ`, `UI`) brings it back to the root.
