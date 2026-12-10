# xdos64, the core

xdos64 (`xdos/xdos64.s`, V0.02) puts the system's **core** in memory: the small part that stays while programs come and go. It is a normal program: run once (from Minibench, imon, or `LOAD"XDOS64",8` and `RUN`), it puts the core in place and ends. Running it again says `THERE` and puts it again.

Without it everything still works; with it:

- **Programs come back** to the shell even when they overwrite the tape buffer, where the shells' launcher is (a fast loader, a program keeping data there). The test program TBUF shows it: without xdos64 the machine stays in BASIC, with it the shell comes back.
- **The Ultimate library is there for every program**, so they need not carry it: Minibench's MB64 and MB64M use it for drive U and mounting images (MB64U has its own copy; without either: `U NEEDS XDOS64 LOADED (OR MB64U)`).

The core is our version of what the DOS wedge was: a few pages that BASIC programs do not touch. It and the DOS wedge cannot both be loaded (with JiffyDOS the wedge is not needed).

## Memory

The named areas ([SYS.md](SYS.md#named-areas)) xdos64 uses:

| Area | Where | What xdos64 puts there |
| --- | --- | --- |
| CORE | $CC00-$CEFF | the exchange area for the Ultimate library, and its stub |
| NUCLEUS | $CF00-$CFFF | the nucleus: a signature, jumps, the launcher |
| UNDERKERNAL | $E000-$FFFF | the Ultimate library, in the RAM under the KERNAL ROM |

Programs see none of it: BASIC ends at $9FFF, and the RAM under the KERNAL is only reached with the ROM switched out. A program that writes $C000-$CFFF anyway (many games do) destroys the core; the shells find out by the signatures and go on without it.

## The nucleus ($CF00)

The smallest resident part, one page. For now it holds a copy of the shells' launcher ([SHELL.md](SHELL.md), The launcher):

| Address | What |
| --- | --- |
| $CF00 | `XD`, the signature |
| $CF02 | the launcher's version (`LAUNCH_VERSION`) |
| $CF03 | `JMP`: run a program (the launcher's run code) |
| $CF06 | `JMP`: the hook for READY and errors (IERROR) |
| $CF09-$CFC5 | the launcher, the same code as in the tape buffer |
| $CFE0- | free: planned for the capability bytes ([SYS.md](SYS.md), Capabilities) |

A shell that finds `XD` and its own launcher's version uses the nucleus: READY is hooked to $CF06 and programs are run through $CF03.

## The Ultimate library

The functions for an Ultimate's command interface (`common/ult.inc`; the list in `common/ultapi.inc`): detect, cmd, next, stop, drive, mount, cd, up, nameat, fatmnt, opendir.

| Address | What |
| --- | --- |
| $CC00 | the exchange area: `uci_kind`, the answer's length and parts, `ult_nlen`, `ult_drv`, `ult_step`, `XFN` (the function to call); $CC10 the status text, $CC30 the answer, $CCB0 a name (`ult_name`), $CD30 the command buffer |
| $CDFE | `XU`, the signature; at $CE00 the **stub** |
| $E000 | `XU`, the API's version, a table of 11 words, the library (about 730 bytes); NMI and IRQ under the KERNAL point at an RTI |

A program calls a function with `ucall "name"`. With the library built in (MB64U) that is a `jsr`; otherwise it sets `XFN` and calls the stub at $CE00, which switches the KERNAL out (interrupts off, $01 = $35), calls the function, and puts back A, X, Y, $01 and $FB-$FC; carry and A are the answer. The program checks `XU` at $CDFE first; the stub checks `XU` and the version at $E000 on every call and answers carry set, A = 0 when the library is gone.

## Builds (planned)

The Ultimate library is most of xdos64, and much of it is there for older firmware (before 3.15, as on the user's U64): drive U's listing through the DOS target, and mounting an image from U's folder when the software IEC drive cannot say where it is (`fatmnt`). Newer firmware, as on the **Commodore 64 Ultimate** and on Ultimates updated to it, does these through the software IEC drive itself: it goes into folders and images with `CD` as sd2iec does, and names the file it is on (GET_FATNAME). So a second build:

| Build | For | The library |
| --- | --- | --- |
| `XDOS64` | every Ultimate, old firmware too (now) | detect, cmd, next, stop, drive, mount, cd, up, nameat, fatmnt, opendir: about 730 bytes |
| `XDOS64N` | new firmware (3.15 and later, the C64 Ultimate) | detect, cmd, next, stop, drive, mount: the rest is not needed, since Minibench browses the software IEC drive as an sd2iec; roughly half the size |

Both put the same API table at $E000, with the functions a build leaves out answering carry set (not there), so programs work with either and find out at the first call. A build option (`XDOS_NEWFW = 1`) in the same source, as Minibench's builds. Minibench would do the same (its U button only where the old way is needed), and the choice can be made by the capability bits (`CAP_ULT`: the IEC drive's own `CD`, GET_FATNAME), so one disk can carry both and a small loader pick.

To test it a machine with the new firmware is needed: the user's U64 has the old one, and VICE has no Ultimate.

## Planned

- **The capability bytes** in the nucleus ($CFE0-): what the machine has, found by INFO or by xdos64's own quick tests at the start ([SYS.md](SYS.md), Capabilities).
- **Lists kept for the shells**: the commands and apps lists ([COMMANDS.md](COMMANDS.md)) read once from disk and kept in memory no program uses (below), so a shell does not read them from disk every time it comes back.
- **Output redirection**: `NAME ARGS >FILE` in a shell; the core keeps the file open and catches what the program prints (a CHROUT hook) until it returns.
- **Parts brought in**: the nucleus loading other parts of the core when they are needed, from disk, later from an REU.
- **What amon takes over**: amon, the bigger shell, may carry some of these parts itself (the lists, the Ultimate library), so it works well without xdos64; imon stays small and relies on xdos64.

### Where the lists would live, and why under BASIC's ROM

A shell is reloaded each time a program ends (the program took its memory). If its commands list lived next to it, it would have to be read from disk again every time: slow on a 1541. So the list should be kept where programs do not write.

The C64 has 8 KB of RAM at $A000-$BFFF that almost no program uses: it is hidden under BASIC's ROM. The CPU sees the ROM there; the RAM is reached by switching the ROM out for a moment (as the stub does for the KERNAL). A BASIC program never touches it; most machine-code programs do not either (those that do say so: `#B`, COMMANDS.md). xdos64 would read the lists into that RAM once, and a shell would look a command up there.

One catch: while BASIC's ROM is switched out, BASIC's own routines cannot run, since they are in that ROM. BASIC's LNKPRG (relink the lines) and FINDLN (find a line) are such routines, and they only work on the BASIC program anyway. So the core needs its own small versions, which work on lines anywhere: the same routines TXED64 already has for its text (`common/lines.inc`, COMMANDS.md).

## To settle

- Whether xdos64 runs the machine's quick tests itself, and where it keeps more than one page of parts.
- How a program asks the nucleus for a part.
- Bringing the core back after a program destroyed it: from disk, automatically, when a shell finds the signatures gone.
