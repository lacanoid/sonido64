# Commands and apps (planned)

A list says what can be run and where it is:

- **Commands**, for a shell (amon): a word typed at the prompt and the program it runs.
- **Apps**, for the desktop (Minibench, the file chooser): the programs Minibench starts, with the documents they open.

They are the same programs seen from two sides, so the two lists have one line format (below), in two files: `COMMANDS` and `APPS`. Both are made and changed in the editor, TXED64, like any text: there is no command for defining commands.

Today imon runs a PRG of the typed name from the current drive (and stays that way: small), and Minibench knows by heart that `.SN64` opens in SONIDO64 and SEQ/USR in TXED64. With the lists, both are data the user can change: a command can run a program from any drive, folder or partition under a short name, and a new app can claim its documents without a new Minibench.

## Where a program is: the file spec

One string names a file anywhere, as a URL or a VAX/VMS file spec does. CBM names already go part of the way (`0:NAME`, sd2iec's `//BIN/:NAME`); the spec adds the device in front:

    DEVICE:PATH

| Device | Meaning | Path, as that device takes it |
| --- | --- | --- |
| `8` … `30` | an IEC drive | the CBM name with its path: `TXED64`, `//BIN/:TXED64`, `/GAMES/:FOO`, `2/:NAME` (a CMD partition) |
| `*` | the drive the shell was loaded from (so a disk works in any drive) | as above |
| `.` | the current drive and directory | as above |
| `U` | the Ultimate's own file system (the DOS target) | `/Usb0/bin/txed64.prg` |
| `=` | built into the shell | the built-in's name: `=$`, `=@` |
| `RES` (later) | a resident part (the core, an REU) | its name |

Examples: `8://BIN/:INFO`, `*:TXED64`, `U:/Usb0/c64/tools/sidplay.prg`. Quotes are needed only around a spec with spaces. The same spec is what CHOOSE prints, what Minibench passes as an argument, and what `LOAD` would take in a shell that understands it.

## Two lists, one line format

A line describes a program: its name, where it is, what it opens, what it needs and what it promises. `COMMANDS` and `APPS` are files of such lines, one a program, stored as BASIC programs are (below: The files are BASIC programs).

`APPS`, for Minibench: the programs that open documents.

    ; name     spec          opens                 bits
    SONIDO64   *:SONIDO64    .SN64 .SON64 ,U       +PNEAJKG #TB
    TXED64     *:TXED64      .TXT .S ,S ,U ,P      +PNEAKLF #T
    SIDPLAY    U:/Usb0/c64/sidplay.prg .SID        !U #TL

`COMMANDS`, for amon: short names for programs anywhere, with arguments.

    ; name     spec          args    bits
    INFO       8://BIN/:INFO         +PNEAOKT #T
    CAT        9:CAT         /P      +PNEAOT #T
    ED         *:TXED64              +PNEAKLF #T

The words, separated by spaces (`;` starts a comment), each told by its first character, so their order does not matter after the name and spec:

| Word | What |
| --- | --- |
| first | the **name**, what is typed; a unique prefix is enough (`IN` for INFO), as in VMS |
| second | the **spec**: where the program is (above) |
| `.EXT` | an extension (suffix) it opens: `.SN64`, `.TXT` |
| `,T` | a CBM type it opens: `,S` SEQ, `,U` USR, `,P` PRG (as in a CBM file name) |
| `/X` | an argument put before what is typed (`CAT X` runs `9:CAT /P X`), as pip's options |
| `+LETTERS` | its **capabilities**: what it has and promises, a letter a bit |
| `!LETTERS` | its **requirements**: what it needs from the machine, a letter a bit |
| `#LETTERS` | the **memory** it writes (a requirement too: these areas must be free), a letter an area |

Opening a document in Minibench: the first line whose `.EXT` matches the file's name, else the first whose `,T` matches its type; RETURN runs that program with the file's spec as the argument (as EDIT does now: SHELL.md, Arguments). E (edit) is the program that opens `,S`.

### The letters

Each letter is one bit, as each of pip's options is one letter: the letters' table gives the byte and the bit, so reading `+PNEAJKG` is a loop that ORs a bit in for each letter, and writing it back (INFO, a program's info in Minibench) prints the letters of the bits set. The same letters describe the machine in INFO's report (`HAS: P R S F U`), so what a program needs and what the machine has read alike. A missing word means the defaults for programs that say nothing (SYS.md, Capabilities and requirements): `#` all memory, `!` nothing, `+PNJ`.

`+` capabilities (SYS.md: `PC_MACH`, `PC_BEHAVE`, `PC_UI`):

| Letter | Bit |
| --- | --- |
| P | runs on PAL |
| N | runs on NTSC |
| C | runs on a C128 in C64 mode |
| E | ends back in BASIC or the shell (no reset, no hang) |
| I | leaves the IRQ and NMI vectors as it found them |
| O | keeps the KERNAL's I/O usable: its output can be redirected |
| D | leaves the drives alone (no resets, no drive code) |
| A | takes arguments |
| X | knows the core (uses it, leaves it) |
| J | reads the joystick where it is expected (port 2, or the setting) |
| R | relocatable: runs from any TXTTAB |
| T | text only (CHROUT and GETIN) |
| F | full-screen text |
| G | graphical (its own font, sprites, raster interrupts) |
| K | can be used with the keyboard alone |
| S | can be used with a joystick alone |
| L | works in lower case |

`!` requirements (as `CAP_MACH`, `CAP_INPUT`, `CAP_ULT`):

| Letter | Needs |
| --- | --- |
| R | a REU |
| S | a second SID |
| V | the VDC, 80 columns |
| F | JiffyDOS (a fast loader) |
| C | a C128 |
| U | an Ultimate (its command interface) |
| M | a mouse |
| J | a joystick |
| P | paddles |
| N | a network (the Ultimate's) |

`#` memory written (SYS.md, Named areas; `PR_MEM`):

| Letter | Area |
| --- | --- |
| T | TPA |
| E | EDITOR, $C000-$CBFF |
| C | CORE, $CC00-$CEFF |
| N | NUCLEUS, $CF00-$CFFF |
| K | KEEP, $0110-$013E |
| L | LAUNCH, $0334-$03FB |
| B | UNDERBASIC, $A000-$BFFF |
| H | UNDERKERNAL, $E000-$FFFF (high) |
| R | the REU |

Letters are capitals, so a list reads the same in either character set; within one kind each letter is used once (`+R` relocatable and `!R` a REU are different kinds, told by the sign). A new bit takes a free letter; one kind can grow past eight letters into a second byte without changing the text.

**Built in for a start.** amon and Minibench carry a small default list (lines as above, in the same linked form, in the program), so they work with no file. A `COMMANDS` (amon) or `APPS` (Minibench) file on the drive they start from replaces it (later: is added to it, the file's lines first). A program that carries its bits in its file (SYS.md) may have them shown in the same letters.

## The files are BASIC programs

A list is kept, in memory and on disk, as BASIC keeps a program: lines linked one to the next, each `link (2) number (2) text 0`, the end two zeros; the file is a PRG with a load address. So:

- **Loading is the KERNAL's LOAD**: the file goes into memory as it is, with nothing to read line by line, split or convert; then the links are set for where it landed (our LNKPRG, below). Less code than reading a SEQ file, and faster.
- **Less space**: no conversion buffer, and a line is found by following links, not by reading text.
- **The text is stored as typed, not tokenized**: the words are read as they are, so a shell compares them byte by byte (no keyword tokens to undo: `SONIDO64` would otherwise hold the token for ON).
- **The line numbers** give the order (the first matching line wins), and room to insert between, as in BASIC.
- **The load address says where it lives**: `$A000` for a list the core keeps under BASIC's ROM (a LOAD with `,1` writes it straight into that RAM: writes always go to the RAM under a ROM), or wherever the shell loads it.

**The editor** opens such a file in a third mode, **lines**: numbered as BASIC, but nothing tokenized; it is told by the load address (a BASIC program loads at $0801, a list elsewhere), and saved with the same address. A SEQ file of the same lines is read too (one line a CR), for lists made elsewhere, but the PRG is the normal form.

```
10 ; NAME     SPEC          OPENS                 BITS
20 SONIDO64   *:SONIDO64    .SN64 .SON64 ,U       +PNEAJKG #TB
30 TXED64     *:TXED64      .TXT .S ,S ,U ,P      +PNEAKLF #T
```

**Assigns** later use the same scheme: an `ASSIGNS` file, a line a name and the spec it stands for, as AmigaDOS's assigns:

```
10 SYS     8://SYS/
20 GAMES   U:/Usb0/games/
30 TOOLS   9://TOOLS/
```

so `SYS:INFO` means `8://SYS/:INFO` wherever a spec is taken (a command's line, LOAD in a shell, CHOOSE). A device is a number, `*`, `.`, `U` or `=`; a name of two letters or more is an assign.

## Lines in memory, and our own LNKPRG

One format for programs, text, lists and assigns means one set of routines, `common/lines.inc`, taken out of TXED64:

| Routine | What |
| --- | --- |
| `ln_load` | LOAD a list's file to an address and relink it; or read a SEQ file into lines (CR ends a line) |
| `ln_relink` | our **LNKPRG**: set every link from a start address, return the end |
| `ln_next`, `ln_find` | walk the lines; find one by number (as FINDLN) |
| `ln_word` | find the line whose first word starts with a given word (the commands' lookup) |
| `ln_insert`, `ln_delete` | make room or close it (the editor's `replace`) |

**Why not BASIC's own LNKPRG ($A533) and FINDLN ($A613):** they work only on the BASIC program, at TXTTAB. A list is not the BASIC program, and it must survive the programs a shell runs, so it lives elsewhere: next to amon, or kept by the core where programs do not write ([XDOS.md](XDOS.md), Where the lists would live). Our own versions work on lines anywhere. (TXED64's `relink` already does this for its text; it moves into lines.inc.)

So, where the lists live:

| Where | When |
| --- | --- |
| inside amon / Minibench | the built-in default |
| next to amon in the TPA | read from disk each time amon comes back (it is reloaded after every program): fine for a short list, slow on a 1541 for a long one |
| kept by the core (xdos64) | read once and kept for every shell, so coming back is quick (XDOS.md) |

## What a shell does with a typed line

1. The first word is looked up: amon's commands list, then the built-ins, then a file of that name on the current drive (as imon does), so every PRG still runs by its name.
2. The spec gives the device and the name for LOAD; the args are put before what was typed; the line goes to BUF and COUNT for the program (SHELL.md, Arguments).
3. The bits (the letters) are checked against the machine's (SYS.md, Capabilities and requirements), and memory against what is resident: `NEEDS: R` (a REU), `WRITES: C, RUN ANYWAY? Y/N`.
4. The launcher loads it and runs it, and comes back.

## imon and amon

- **imon** stays really small: it runs a program by its file name, with arguments, and has its few built-ins (`$ @ # X ?`). No lists. It uses xdos64 when it is there.
- **amon** is the bigger imon: the `COMMANDS` list (user-defined commands, made in the editor), the file specs, the letter checks, and more built-ins, with **build options** for what goes in (as Minibench's builds). It can carry some parts of the core itself (the lines routines, the Ultimate library), so it needs xdos64 less.

## Settled

- Two files, `COMMANDS` and `APPS`, one line format.
- They are BASIC-format files (PRG, linked numbered lines), the text not tokenized; SEQ is read too.
- Assigns, later, the same way (`ASSIGNS`).
- The spec is `8:` (not VMS's `8::`).
- Commands are defined by editing `COMMANDS` in the editor; no command for it.

## To settle

- Whether an app also names its icon (a glyph, GLYPHS.md) on its line.
- Whether `0:`, a CBM drive number, may follow the device (`8:0:NAME`).
- Where a program's own bits win over a list's: the list overrides (it is the user's), or the stricter of the two.
- amon's build options and built-ins: history, wildcards, output redirection through the core.
