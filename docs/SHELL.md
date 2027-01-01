# Shells

How our shells run programs and get the machine back, and what a program does to fit in. The machine underneath (ROM, memory, files) is in [SYS.md](SYS.md); the details of Minibench's launcher, step by step, in [RUNNING.md](RUNNING.md).

## What a shell is

A C64 has no operating system to return to: a program that ends goes back to BASIC and `READY.` A **shell** is a program that lists or takes commands, loads and runs other programs, and comes back when they end. It does this with a small **resident part** (the launcher) outside the TPA, hooked into BASIC's READY vector (IERROR, $0300): when the program ends through BASIC, the launcher loads the shell again.

The shell itself lives in the TPA like any program and is loaded again after each one; only the launcher stays.

This page is what every shell shares; imon and CLI, the command-line shells, are in [CLI.md](CLI.md).

## Our shells

| Shell | What | Status |
| --- | --- | --- |
| Minibench (`bench`) | a GUI shell: the directory as a list with icons, drive buttons, directories and disk images, the Ultimate's mounting ([MINIBENCH.md](MINIBENCH.md)) | built |
| DESK | a desktop of icons, for starting programs only: pages of icons, moved about ([DESK.md](DESK.md)) | built |
| CHECKLIST | a checklist that runs the program an item is about (`    ^NAME ARGS` lines) and comes back to the same item ([CHECKLIST.md](CHECKLIST.md#running-programs-checklist-as-a-shell)) | built |
| imon, CLI | command-line shells in the manner of run64's kmon64: type a program's name and its arguments, see how it ended; CLI with defined commands ([CLI.md](CLI.md)) | built |
| FORTRAN, COBOL, APL, CBASIC, SNOBOL | the languages ([LANGUAGES.md](languages/LANGUAGES.md#as-shells)): `RUN "NAME"` (APL `)RUN NAME`) runs a program and comes back to the editor, the source kept; shell ids F, O, L, B, N (MASM64 S, PROLOG Y, FORTH H, XBASE X, ALJABR64 J); EXIT puts back the shell that started them | built (0.14) |
| Minibench, small and large | Minibench may split into a smaller version (the list and running) and a larger one (more file handling, the editor's EDIT, ...) | an idea |

All of them use the same launcher and the same rules, so a program written for one runs from any of them, and from run64's loader.

The resident editor's C= + R ([EDITOR.md](EDITOR.md)) is a tiny shell of the same kind: its own hook on $0300 brings the editor back after the program runs.

![Shells: Minibench, imon, CLI, all through BUF and the launcher](img/diagrams/shell_kinds.svg)

## The launcher

One launcher for all shells (`common/launcher.inc`), the same bytes in each, so it does not matter which shell put it there or if one copies it over another's. Its code lives at $0334-$03ED (186 bytes, `LAUNCH_VERSION` 5, whose nucleus copy loads through xdos64's program cache; the 8 unused bytes before the tape buffer, and the tape buffer); what changes lives in **KEEP**.

- The shell runs a program by filling in the command line (BUF, COUNT) and KEEP, hooking READY ($0300) and jumping into the launcher (`sh_run`).
- **A program that is not a shell can run another** (READ's EDIT): it includes the launcher with `LAUNCH_ONLY = 1` (only the resident part, `l_run` and the rest, 191 bytes; the shells' bytes unchanged), fills in BUF, COUNT, `k_len` and `k_dev`, gives the machine back (`sys_back`) and jumps into the launcher, the nucleus's when READY is hooked to it (`N_RUN`), else its own copy at $0334 (then with `k_shlen` 0: no shell to come back to). KEEP still names the shell that started it, so the program run comes back to that shell, not to the one that ran it.
- The launcher loads the program to $0801 (secondary address 0, as `LOAD"NAME",8`) and RUNs it as BASIC's RUN does (LNKPRG, RUNC, STXTPT, NEWSTT). A program must therefore be at $0801 with a BASIC line (a `SYS` for machine language).
- On return: puts $0300 back, keeps the ending ($80 READY, a BASIC error number, $F0 + the KERNAL's error when it could not be loaded), waits for the keys to be let go (at most about a second) and empties the keyboard buffer, stays in BASIC if RUN/STOP is still held then (so RUN/STOP + RESTORE, let go, comes back to the shell; held a second longer, stays in BASIC), then loads the **shell to return to** and RUNs it.
- All it has to know about the shell is the name of its file and its drive. With no name, it loads `:*`, the first file, from that drive (on our disks RUN64, which starts the shell again: [RUN64.md](RUN64.md)). RUN64 itself starts the shell with this launcher (`LAUNCH_ONLY`), KEEP made valid first so the shell fills nothing. KEEP keeps the shell's name without a path (`UBENCH`, 12 characters at most); the launcher loads `//:NAME` (the root on sd2iec and CMD drives; a 1541 ignores the `//`), built in BUF, and when that does not load, `NAME` in the current directory.

**KEEP** ($0110-$013E, see [SYS.md](SYS.md)) holds:

| Bytes | What |
| --- | --- |
| 2 | `SH` when the rest is valid (page 1 is random after power-on) |
| 2 | READY's vector as it was before the hook |
| 1 + 1 | the program's drive, the length of its name (the name is the start of the command line in BUF) |
| 1 | how it ended ($FF: nothing to report) |
| 1 + 2 | the shell that ran it (one character, `SHELL_ID`: `M` Minibench, `U` imon, `A` CLI, `C` CHECKLIST, `D` DESK, `F` FLY) and that shell's own state (Minibench: the chosen file and the first row) |
| 1 + 1 + 12 | the shell to return to: its drive, the length of its file's name (0: `:*`), the name without `//:` ($011A-$0127; Minibench keeps its fake folder in the name's last 2 bytes) |
| 1 + 1 + 12 | the shell that started this one, if one did ($0128-$0135) |
| 9 | **the tiny preferences**, `KEEP_TINY` ($0136-$013E): a mark, the default drive, a byte of 2-bit fields, the colours (border, background, text, pointer: nybbles), the preference byte (turbo, activity, the core, sounds, dark, 80 columns, port 2), the kinds of drives 8-11 (`KEEP_DRIVES`, 2 bytes), one byte almost spare. The map: [PREFERENCES.md](PREFERENCES.md#the-map) |

A shell's name longer than 12 is refused when it is built (an `.assert` on `SHELL_FILE`); CHECKLIST, the one longer than that (`CHECKLIST.R64`, 13), is kept as `CHECKLIST.R*`. At its start (`sh_start`) a shell fills the tiny preferences when KEEP has none (`prefs_fill`: the colours as it finds them), and sets the key repeat from them.

Each shell defines `SHELL_ID` and `SHELL_FILE` (the file it is loaded again from, without `//:`: Minibench `BENCH` (`UBENCH`, `MB64` by the build), imon `IMON`, CLI `CLI`, CHECKLIST `CHECKLIST.R*`) in its config.inc, and uses these routines: `sh_start` (copy the launcher; fresh, back from its program, or started by another shell?), `sh_self` (the program about to run comes back to me), `sh_run`, and `sh_leave` when it is left.

**One shell started from another** (imon from Minibench): imon finds Minibench's hook still in READY, so it notes Minibench as the shell that started it. Its own programs come back to imon; leaving imon (X) goes back to Minibench rather than to BASIC. One level deep: a third shell started from imon would take over the note.

**Booting.** KEEP survives a reset (RAMTAS clears pages 0, 2 and 3, not page 1), so a shell can reset the machine and then load and run a program in a clean state: Minibench's boot (`!B` programs, B, SHIFT + RETURN: [MINIBENCH.md](MINIBENCH.md#booting-a-program)). Starting a shell after a reset the same way: not yet.

## The current drive and directory

- The program finds the drive it was loaded from in FA ($BA): its "current drive". CLI may have found it on another drive (`*:NAME`, `C:`), so a command that works on files takes `cur_drive` (`common/curdrv.inc`): the drive of CLI's prompt when CLI ran it, else FA (PIP, DUP, CLIP, INFO, CHOOSE; BOOT and PATCH64 have their own).
- The current directory is the drive's own (sd2iec, CMD, the Ultimate): the shell goes there with `CD:` before running, so the program finds its files beside it by plain name.
- The shell does not keep a path: it lists whatever directory the drive is in when it comes back. A program that changes directory leaves the shell there.

## Arguments

The convention of run64's kmon64, so programs work with its shells and ours (pip from run64 reads its arguments this way):

- The shell leaves the **command line** in BASIC's input buffer (BUF, $0200-$0258): the program's name, then the arguments as typed, then $00 (`TXED64 NOTES.TXT`).
- **COUNT** ($0B) is the index in BUF where the arguments start: just after the name (at a space, or at the $00 when there are none).
- LOAD and RUN do not touch either, so they are there when the program starts. The program reads them at once, before anything that uses BUF (INPUT, the BASIC line editor).
- **Run from BASIC** (`RUN` typed): BUF holds the line as BASIC tokenized it, starting with the RUN token ($8A, bit 7 set). A program that finds bit 7 set in BUF's first byte was not started by a shell and has no arguments.
- **`NAME/A`** typed in imon, CLI or CLI128 (0.86; the user) is put into BUF as `NAME /A`, so there is always a space at COUNT. A program's name has no `/`.
- Reading them, as kmon64 and pip do: from BUF + COUNT, skipping spaces; a name may be quoted (`"MY FILE"`); the arguments end at $00 (kmon64 also stops at `:`); options as `/A` (pip).
- Minibench gives the name alone (COUNT at the $00) when it runs a program; its EDIT runs `//:TXED64.R64` with the file's name and type as the argument (`TXED64.R64 "NAME",S /D9`), and RETURN on a `.SN64` table runs `//:KLING.R64` the same way.
- **An app by its name alone**: apps are `NAME.R64` ([RESOURCES.md](RESOURCES.md#program-files-app)). `sh_run` (every shell's: Minibench, imon, CLI, CHECKLIST) looks for a name without a `.` on the drive first (an OPEN and its first byte); when it is not there, `.R64` goes after the name in BUF, the arguments 4 on and COUNT with them (`MIDIPLAY CHASE.MID` runs `MIDIPLAY.R64 CHASE.MID`); a line with no room for 4 more is left as it is. It costs one directory search per program run by a name without a `.`, and 130 bytes in each shell; xdos64's nucleus has none of it (it runs no program by name).

**Reading them: `common/args.inc`** (pip, dup and others). One small include, no zero page:

- **The switches alone** (`args_mask`, 195 bytes with `args_word`): words split on spaces, a quoted name one word; every `/X` (A-Z) sets a bit of the 4-byte `arg_mask` as pip's GETOPT does (the letter AND $1F is bit n: `/A` $02 in byte 0, `/Z` bit 2 of byte 3); `arg_test 'F'` tests one. A switch is `/` and a letter, then the word's end, digits (`/D9`) or the next switch (`/F/D`); `/GAMES/:X` and anything in quotes are names. `args_word` gives the next word that is not a switch.
- **Typed** (`args_read`, about 450 bytes more): the words read against a **template**, AmigaDOS's ReadArgs made tiny, e.g. `FROM/A,TO/K,ALL/S,DRIVE/K/N,/D/N,/F`: `NAME` a word by its place, `/K` a keyword and its value (`TO X`), `/S` a keyword alone, `/L` a switch (`/L/N`: `/D9`), `/A` required, `/N` a number (decimal or `$hex`, 16 bits). Up to 8 items; item n gives bit n of `arg_given`, and `arg_at,n` / `arg_len,n` (where in BUF and how long, quotes left out; a number: low and high). Errors as the system's (CLI.md): `?REQUIRED ARGUMENT: FROM`, `?BAD ARGUMENT: B` (a word too many, a keyword without its value, not a number); carry set. The template is a string (`.define ARGS_TEMPLATE`) given to `prog_info` as well, so it is in the file as line 11, `REMX ??TEMPLATE` ([RESOURCES.md](RESOURCES.md#program-files-app)), which CLI's `NAME ?` and HELP print: what the help says is what the program reads. The item tables are made from it when it is assembled.
- **CLI leaves the mask for the program** at **`ARG_MASK`** ($010C-$010F, our name: the last 4 bytes of page 1 below KEEP, which BASIC's number output, $0100-$010B, does not reach, and which LOAD and RUN leave alone). Valid when KEEP's `k_id` is CLI's `'A'` (a BASIC program: `IF PEEK(279)=65 THEN M=PEEK(268)`); Minibench, imon, CHECKLIST and RUN from BASIC leave it as it was, so a program that may be started by them parses for itself with `args_mask`. Not KEEP (full) nor the exchange area (only there with xdos64; without an REU CLI leaves $CC00 free). The switches stay in BUF as typed, so the first run64's programs (pip reads its own `/A`) work as before; imon does not make the mask (its bytes kept).

A BASIC program can read them too: `A=PEEK(11)` first, then the characters from `PEEK(512+A)` up to a 0 (imon's test program HELLO does that).

![A command line in BUF, and COUNT](img/diagrams/shell_args.svg)


**A result beyond how it ended** (CHOOSE 0.23): a program run through xdos64's swap (`sw_run`, [XDOS.md](XDOS.md#swapping-a-program-out-to-the-reu)) leaves it in the exchange area, which the swap does not keep and so does not put back: CHOOSE's chosen file at `CS_ANS` ($CCB3: its length, 0 cancelled, the drive, the type, the path; `common/chooseswap.inc`). The caller sets the length to $FF first, so $FF after is "no answer" (CHOOSE not there or older). Arguments go the usual way (BUF). Still to settle: a result for programs run by a shell (an exit code). The last command line: CLI keeps it for `!` ([CLI.md](CLI.md#cli)), in its own file, so in the REU with CLI; imon does not.

## What a program does to fit in

The full list, with the reasons, is in [RUNNING.md](RUNNING.md); in short:

- At start, keep what will be changed: BASIC's zero page, the IRQ vector and interrupt sources, $01, the VIC-II registers, the colours, the cursor colour and SHIFT + C= (COLOR, MODE), the stack pointer.
- End through BASIC: `RTS` from the `SYS` with the stack as it was, `END`, or an error. Not a reset.
- On quitting: wait until no key is held (at most about a second), silence the SID, put everything back, empty the keyboard buffer (NDX), clear the screen editor's modes (QTSW, INSRT, RVS), clear the screen.
- Never RESTOR, IOINIT or CINT: they reset what the shell set up.
- Leave $0300-$0301, KEEP ($0110-$013E) and $0334-$03FB alone.
- Leave the KERNAL's cursor as new: not blinking, not shown, the colour under it the cursor's (below).

### What a program gives back: `common/app.inc`

The list above as shared code: a program that takes the screen calls `jsr sys_init` first thing (which also finds the capabilities and checks the program's needs: [APPS.md](APPS.md#4-starting), [SYS.md](SYS.md#capabilities)) and ends with `jmp sys_quit`, which returns to whoever ran it (BASIC's `SYS`, then READY and the shell) from any depth of subroutines.

| Entry | Does |
| --- | --- |
| `sys_init` | keeps the stack pointer (the `SYS`'s), VIC-II `$D011 $D015 $D018 $D01A $D020 $D021`, `COLOR`, `MODE`, `CINV`, `R6510`, and the zero page `QUIT_ZP_AT`.. (`QUIT_ZP_N` bytes) if defined |
| `sys_quit` | waits until no key is held (at most about a second; port 1's lines, a mouse's or a joystick's, are not counted), puts the stack back, then `sys_back`, whose `RTS` returns to the `SYS` |
| `sys_back` | all but the keys and the stack, for a program that goes on with BASIC's screen (CHOOSE and BOXES print an answer, Minibench runs a program): `quit_hook` (if `QUIT_HOOK`), the SID silent (gates off, volume 0; a second one at `QUIT_SID2`), the raster IRQ off and acknowledged, `CINV` back, CIA 1's timer IRQ on, the zero page, the VIC-II registers (the sprites off), `COLOR`, `MODE`, `R6510` (BASIC's ROM), NDX QTSW INSRT RVS 0, the screen cleared, **the cursor reset**, `CLI` |

Defined before the include, all optional: `QUIT_HOOK = 1` (the program's `quit_hook` is called first, the IRQ still running: its own sound driver silent, the NMI vector, sprite registers it changed, BASIC's pointers), `QUIT_ZP_AT`/`QUIT_ZP_N`, `QUIT_SID2` (a fixed address; a SID found at run time is silenced in `quit_hook`), `QUIT_DATA = 1` (its variables in DATA, for a program that clears its BSS after `sys_init`). Its variables are 16 bytes and the zero page kept; they and the code must be outside $A000-$BFFF ($01 is put back before the last of them is read). The size: [SIZES.md](SIZES.md#modules).

**The cursor.** The KERNAL blinks the cursor from its IRQ whenever `BLNSW` is 0, also while a program runs (its own IRQ goes on to the KERNAL's) and while BASIC prints READY. A blink "on" keeps the colour of the cell under it in `GDCOL` and sets `BLNON`; the next blink puts that colour back, at wherever the cursor is then. So a program that leaves the blink running, or turns it on before it clears the screen, leaves a colour of its own screen as the cursor's: a white cursor at the shell's prompt. `sys_back` ends with `BLNON` 0, `GDCOL` = `COLOR` and `BLNSW` 1: the cursor stays off until BASIC's or the shell's input turns it on (the KERNAL's input loop sets `BLNSW` from `NDX` itself). txed64 does the same on its own way out (it ends through READY, keeping its text as the BASIC program); imon and CLI also reset `BLNON`, `GDCOL` and `BLNSW` when a program comes back, so a program that does not use app.inc is mended too.

Used by KLING (`QUIT_ZP_AT` = $02, 142 bytes; its driver silenced in `quit_hook`), Minibench (`sys_back` also before it runs a program; `quit_hook` lets the last sound finish), ALARM CLOCK, CHOOSE, BOXES, PLANETS, UILAB, LISSAJOUS, BALLS, PUZZLE and KEYCAPS (`quit_hook`: the NMI vector back), MIDIPLAY and KLANG (the engine's 4 bytes of zero page; `quit_hook`: both SIDs silent), and the other apps.
