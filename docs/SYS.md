# System abstractions

How our programs (Sonido64, Minibench, the planned [editor](EDITOR.md)) deal with the machine underneath the screen: the ROM, memory, starting and quitting, files and drives, the keyboard, the hardware they run on. The screen and the controls are in [GUI.md](GUI.md) (user interface abstractions); running programs from a shell in [SHELL.md](SHELL.md). Where something is only planned, it says so.

## The ROM and system addresses

- Programs include [common/sys.inc](https://github.com/lacanoid/sonido64/blob/main/common/sys.inc): the documented KERNAL jump table and RAM vectors, whole, and of the undocumented ROM routines and the system variables only those in use.
- [common/rom.inc](https://github.com/lacanoid/sonido64/blob/main/common/rom.inc) is the reference, where names and addresses are settled first, in three parts: documented, undocumented, system variables. Names come from pagetable.com's c64ref maps, else the 1994 C64 ROM map (zimmers.net), else our own (marked).
- A new entry goes into rom.inc, then into sys.inc with the same name and value; `make` checks that they agree (`tools/syscheck.py`) and warns about unused entries.
- No bare ROM or system address in the code. Hardware registers (VIC-II, SID, CIA) are named in each program.
- Prefer the documented KERNAL calls; undocumented routines only where the KERNAL has nothing (relinking BASIC, running a program, the keyword table).

## Memory

| Where | Who |
| --- | --- |
| $02-$8F | BASIC's zero page: a program may use it, but saves it at start and gives it back on quitting |
| $0100-$010F | BASIC's number output (and the bottom of the 6502 stack) |
| $0110-$013E | **KEEP**: free to BASIC and the KERNAL (without tape), and kept through a reset: the shells' data ([SHELL.md](SHELL.md)); leave alone |
| $013F-$01FF | the stack (BASIC never lets it below $013F) |
| $0200-$0258 | BASIC's input buffer: the command line ([SHELL.md](SHELL.md), Arguments) |
| $0334-$03FB | **LAUNCH**: the shells' launcher (8 unused bytes and the tape buffer): leave alone |
| TXTTAB - MEMSIZ ($0801-$9FFF) | the **TPA** (below) |
| $C000-$CBFF | **EDITOR**: free RAM, not used by BASIC, 3 KB: a resident program (the editor's resident build, planned) |
| $CC00-$CEFF | **CORE**: the rest of the core, resident: 3 pages (below); xdos64 keeps the Ultimate library's exchange area ($CC00-$CDB3) and stub ($CDFE-$CE78) there |
| $CF00-$CFFF | **NUCLEUS**: the core's last page: xdos64 puts the launcher there |

### Named areas

The areas have names, so the docs, the code and the capability bits can say which one they mean. In the source the names are constants in `common/sys.inc` (start and end, `MEM_` before the name: `MEM_EDITOR`, `MEM_EDITOR_END`), and each area is a bit in `PR_MEM` and `RES_MEM` (`RM_EDITOR` …).

| Name | Where | Size | What |
| --- | --- | --- | --- |
| **TPA** | TXTTAB-MEMSIZ ($0801-$9FFF) | 38 KB | the transient program area: the program that runs now |
| **EDITOR** | $C000-$CBFF | 3 KB | a resident program: the editor's resident build (planned) |
| **CORE** | $CC00-$CEFF | 3 pages | the resident parts the nucleus keeps: xdos64's exchange area and the Ultimate library's stub |
| **NUCLEUS** | $CF00-$CFFF | 1 page | the smallest resident part: the launcher, the capability bytes |
| **KEEP** | $0110-$013E | 47 bytes | the shells' data, kept through a reset |
| **LAUNCH** | $0334-$03FB | 200 bytes | the shells' launcher (the tape buffer) |
| **UNDERBASIC** | $A000-$BFFF | 8 KB | the RAM under BASIC's ROM |
| **UNDERKERNAL** | $E000-$FFFF | 8 KB | the RAM under the KERNAL: xdos64's Ultimate library |

"The core" in the text below means CORE and NUCLEUS together, $CC00-$CFFF, the DOS wedge's place; CORE alone is its first three pages.

**The TPA** (transient program area, as CP/M calls it): the main RAM from TXTTAB to MEMSIZ, normally $0801-$9FFF, 38 KB. A program is loaded at its start and runs there; BASIC keeps its program text from TXTTAB to VARTAB and its variables and strings above. It belongs to whatever runs now, and is lost when the next program is loaded (Minibench reloads itself into it). A program that must survive in memory (the editor) lives outside it, at $C000; data it keeps in the TPA (the editor's text, undo log, clipboard) lasts only until the TPA is used for something else.

### Resident and transient

A program is **transient** or **resident**:

- **Transient**: loaded into the TPA, run, and gone when the next program is loaded. Sonido64, Minibench, imon, CHOOSE, the editor's TPA build. Most programs are.
- **Resident**: lives outside the TPA and stays in memory while BASIC programs run and the TPA changes hands. It is entered by a `SYS`, a hook (a vector such as IERROR or ICRNCH) or a key. The editor's resident build is one (planned, at $C000).

The best-known resident program is the **DOS wedge** (DOS 5.1, from the 1541's test/demo disk), which lives at $CC00-$CFFF and gives BASIC the `@` and `/` commands. A JiffyDOS KERNAL has these built in, so with JiffyDOS the wedge is not needed and its place is free.

**The core**. Our own small resident part, in the wedge's place, $CC00-$CFFF, 4 pages: what must survive BASIC programs running and the TPA being reused. It and the DOS wedge cannot both be there (use JiffyDOS, or no wedge).

- **The nucleus**, $CF00-$CFFF, the core's last page: the very smallest resident part. It manages the rest and brings in other parts when they are needed (from disk, later from an REU or the RAM under the ROMs).
- The other three pages, $CC00-$CEFF: the parts the nucleus keeps resident.
- **The loader can live here** when the tape buffer, where the shells' launcher is now ($0334, [SHELL.md](SHELL.md)), is overwritten, for example by a program that uses the tape buffer for its own data or a fast loader.

A program that does not know about the core may still overwrite $CC00-$CFFF (many use $C000-$CFFF freely); the core has to find out (a signature, as KEEP has) and be brought back from disk. **xdos64** (`xdos/xdos64.s`, V0.01) is the core for a start: a normal program that, run once, puts the nucleus at $CF00 and ends. The nucleus is for now a copy of the shells' launcher, so it fits in the one page:

| Address | What |
| --- | --- |
| $CF00 | `XD`, the signature |
| $CF02 | the version of the launcher in it (`LAUNCH_VERSION`) |
| $CF03 | `JMP` to the launcher's run code |
| $CF06 | `JMP` to its hook (READY, IERROR) |
| $CF09-$CFC5 | the launcher, the same code as in the tape buffer |

xdos64 V0.02 also keeps the **Ultimate library** (`common/ult.inc`, the API in `common/ultapi.inc`), so programs need not carry it: Minibench's mb64 and mb64m use it, mb64u has its own copy. The library itself is in the RAM under the KERNAL, which BASIC programs leave alone:

| Address | What |
| --- | --- |
| $CC00 | the exchange area: `uci_kind`, the answer's length and parts, `ult_nlen`, `ult_drv`, `ult_step`, `XFN` (the function); $CC10 the status text, $CC30 the answer, $CCB0 a name (`ult_name`), $CD30 the command buffer |
| $CDFE | `XU`, then at $CE00 the **stub**: interrupts off, $01 = $35 (KERNAL and BASIC out, I/O in), function `XFN` called with A, X, Y, $01 and $FB-$FC back as they were; carry and A out |
| $E000 | `XU`, `ULT_API`, a table of 11 words, then the library (about 730 bytes); NMI and IRQ under the KERNAL point at an RTI |

A program calls a function with `ucall "name"` (detect, cmd, next, stop, drive, mount, cd, up, nameat, fatmnt, opendir): with the library built in it is a `jsr ult_name`, otherwise it sets `XFN` and calls $CE00. It checks `XU` at $CDFE first (xdos64 is loaded); the stub checks `XU` and the API's version at $E000 on every call and returns carry set and A = 0 when the library is gone.

A shell that finds the nucleus with its own launcher's version uses it: READY is hooked to $CF06 and programs are run through $CF03, so a program that overwrites the tape buffer still comes back (the BASIC test program TBUF does: without xdos64 the machine does not come back, with it the shell does). Running xdos64 again says the nucleus is there. To settle: how a program asks the nucleus for a part, and bringing parts in from disk or an REU. Also for the core: **output redirection** (`NAME ARGS >FILE` in a shell), which has to outlive the shell: a CHROUT hook (IBSOUT) that keeps what the program prints, or writes it to a file opened before the program runs, and closes it when the program returns. A program that resets drives or calls CLRCHN would get in the way; INFO resets drives only with `/D` for this reason.

### Capabilities (planned)

A **capability** is something about the machine a program may use or must work around: a REU, a second SID, JiffyDOS, an Ultimate and its firmware's commands, what each drive can do. Each one is a yes or a no, so it is **one bit**, and a byte holds eight. A group of related capabilities is one byte: the whole picture fits in a few dozen bytes.

- **Found out once, by testing.** INFO already runs the real tests (the SIDs' registers, the VDC, the REU, JiffyDOS in the KERNAL, the Ultimate's commands and what they answer, each drive's reply to `UI`). It turns what it finds into the capability bytes. A program that needs one capability and finds none known can test that one itself, the same way.
- **Kept in the core.** The bytes live at a fixed place in the nucleus, so they outlive the programs that come and go in the TPA. A byte saying which groups have been tested comes first: a clear bit there means "not known yet", not "no".
- **Asked quickly.** A program reads a byte and masks it: `lda CAP_MACH` / `and #CM_REU` / `beq @none`; several at once with `and #(A|B)` / `cmp #(A|B)`. No commands to drives, no waiting. The names and bits go in `common/caps.inc`.

The groups, as proposed (one byte each):

| Byte | Bits |
| --- | --- |
| `CAP_KNOWN` | which of the groups below have been tested |
| `CAP_MACH`, the machine | PAL, NTSC (one of the two: the video standard), C128 (in C64 mode), REU, second SID, VDC, JiffyDOS KERNAL, an Ultimate (command interface) |
| `CAP_ULT`, the Ultimate's firmware | a U64 (not a cartridge), the DOS target, the software IEC drive on, GET_FATNAME (firmware 3.15 and later), the IEC drive's own `CD` into folders and images (the newest firmware, as sd2iec), emulated drive A on, drive B on, network |
| `CAP_INPUT`, input and display | a 1351 mouse (port 1, proportional), a joystick in port 2, one in port 1, paddles, a light pen, 80 columns (the VDC, on a C128), the C128's extra keys, a keyboard that is there (not a game console setup) |
| `CAP_PREFS`, the user's settings | the joystick's port: 1 or 2 (a bit: port 1, swapped), the mouse's port, keys only (joystick and mouse ignored), left-handed mouse (buttons swapped) |
| `CAP_DRV`+8 … +30, one per drive | there, JiffyDOS, folders (`CD`, `←`), partitions, images taken as folders (`CD:image.d64`), the Ultimate's software IEC drive, an Ultimate emulated drive (images mount on it), a 1571 or 1581 (burst, double-sided) |

**How a drive or device handles things** is capabilities too, so programs need not know drive models: which commands it takes and how it answers. For a drive: `CD:NAME` and `CD←` (or only `CD:←`, or `CD:_`), `//` for the root, an absolute path, partitions (`CP`), long names, how it lists names (the Ultimate's IEC drive shows `NAME.PRG` as `NAME`), images as folders, `UI` and `UJ` resets without hanging, `M-R`/`M-W` and drive code (a real 1541 does; sd2iec and the Ultimate's IEC drive do not), JiffyDOS and burst transfers, a NUL in a name. For other devices the same way: a printer's character set, a modem's speeds. These take a second byte per drive (`CAP_DRV2`), filled by the same tests INFO runs (the `UI` answer names the drive; a command it refuses tells the rest).

So the old and the new Ultimate firmware are told apart by two bits, and Minibench's choice between drive U and browsing the IEC drive like sd2iec becomes `lda CAP_ULT` / `and #CU_IECDIRS`. In the nucleus's page the launcher ends at $CFC5; the bytes fit at $CFE0-$CFF9 (`CAP_KNOWN`, `CAP_MACH`, `CAP_ULT`, 23 drives). To settle: whether xdos64 runs the quick tests itself at the start (the machine's, without drive commands), and saving them in a file so a cold start can load them instead of testing again.

**Capabilities and requirements.** Two kinds of bits, written the same way:

- A **capability** is what something has, can do, or promises: the machine has a REU; a drive takes `CD`; a program runs on NTSC, or ends back in the shell.
- A **requirement** is what something needs from the other side: a program needs a REU, a mouse, 80 columns, or EDITOR free.

The machine, its devices and the user's settings have capabilities. **Programs have both**, and so do the resident parts (the editor's resident build, xdos64, output redirection): they offer something and they need something. A program fits when each side has what the other requires. To make that one test, **a requirement byte has the bit layout of the capability byte it is checked against**, so what is missing is the requirements without the capabilities:

    lda CAP_MACH        ; what the machine has
    eor #$FF
    and PR_MACH         ; what the program needs, and the machine has not
    bne @missing        ; the bits set say which

The **video standard** is the one where both sides have a set, not a single yes: the machine is PAL or NTSC (one of two bits in `CAP_MACH`), and a program runs on PAL, on NTSC, or on both (the same two bits in the program's `PC_MACH`: Sonido64 sets both, since it skips every sixth frame on NTSC; a game timed for PAL sets PAL alone). It fits when the two share a bit: `lda CAP_MACH` / `and PC_MACH` / `and #(CM_PAL|CM_NTSC)` / `beq @wrong`.

A program's bytes:

| Byte | Kind | Bits |
| --- | --- | --- |
| `PC_MACH` | capability | runs on PAL, runs on NTSC (both: either), runs on a C128 in C64 mode, runs on an Ultimate (its cartridge and I/O 2 there) |
| `PR_MACH` | requirement (as `CAP_MACH`) | a REU, a second SID, the VDC, JiffyDOS, an Ultimate's command interface, a C128 |
| `PR_INPUT` | requirement (as `CAP_INPUT`) | a mouse, a joystick, 80 columns, a keyboard |
| `PR_MEM` | requirement: the memory it writes, so needs free | one bit per named area (Named areas, above): TPA (all programs), EDITOR, CORE, NUCLEUS, LAUNCH, UNDERBASIC, UNDERKERNAL, and the REU |
| `PC_BEHAVE` | capability: what it promises | ends back in BASIC or the shell (does not reset or hang the machine), leaves the IRQ and NMI vectors as it found them, keeps the KERNAL's I/O usable (no fast loader of its own, no CLRCHN behind a redirection), leaves the drives alone (no resets, no drive code), takes arguments from the shell, knows the core (uses it, does not overwrite it), reads the joystick where it is expected: port 2, or the port `CAP_PREFS` names (a program that wants it in port 1 misbehaves), **relocatable**: runs from any TXTTAB, loaded with `LOAD"NAME",8` wherever BASIC's program starts (BASIC programs without machine code; machine code that finds its own address, as Supermon64 does) |
| `PC_UI` | capability: its user interface | text only (it prints through CHROUT and reads through GETIN: its output can be redirected, it runs in imon as well as anywhere), full-screen text (it writes the screen itself), graphical (its own font, sprites, raster interrupts: Minibench, Sonido64), can be used with the keyboard alone (every action has a key), can be used with a joystick alone (no keyboard: a console-like setup, a cabinet), works in lower case |

Memory is checked against what is resident now, not against a capability: `lda PR_MEM` / `and RES_MEM` / `bne @conflict`. The shell can warn, refuse, or (later) save the part that would be lost and bring it back from disk or an REU when the program ends. The resident parts declare theirs the same way: the editor's resident build uses EDITOR, xdos64 CORE, NUCLEUS and UNDERKERNAL. And their requirements are checked against the program's capabilities: output redirection requires `PC_BEHAVE`'s "keeps the KERNAL's I/O usable" and `PC_UI`'s "text only"; the nucleus requires "ends back in BASIC or the shell".

**Settings are bits in the same place.** Not everything is found by testing: which port the joystick is in is the user's choice, and many games and programs fix it (most read port 2, some port 1). `CAP_PREFS` holds it: one bit, joystick in port 1 (swapped) or 2. A program that follows it (`PC_BEHAVE`: reads the joystick where it is expected) reads `lda CAP_PREFS` / `and #CP_JOY1` and picks the CIA register once at the start: $DC00 for port 2, $DC01 for port 1. Our programs read both ports now (`common/ports.inc`: port 2, and port 1 until a mouse is seen); with the setting they read the one the user named, and a mouse in port 1 never looks like a joystick. The setting is made in a small settings command (or Minibench), kept in the core, and saved with the other settings in a file so it outlives a cold start.

Where a program's bits are written: in its file, right after the BASIC `SYS` line, a signature and the bytes, which a shell reads with the first block before running it (as it already finds the start address). A program without them gets **defaults for what most programs do**, and the worst case only where a wrong guess does harm:

- `PR_MEM`: every bit set: it may write anywhere, so the core is warned about first.
- `PR_MACH`, `PR_INPUT`: nothing required: most programs need no REU and no mouse.
- `PC_MACH`: PAL and NTSC both set: run it, as now (a game timed for the other standard runs, too fast or too slow).
- `PC_BEHAVE`: nothing promised, except the joystick: most programs read port 2, so that bit is set.
- `PC_UI`: nothing promised (not known to be text only, so no redirection).
- Relocatable: set for a program that is BASIC alone (no `SYS` in it, which the shell sees in its first block), else not.

**Relocatable programs** let a shell move BASIC's start: with TXTTAB raised (to $1001, say), $0801-$0FFF is free for something resident (a small part of the core, a buffer, the editor's text kept while a program runs), and a relocatable program loaded at the new TXTTAB runs as before. A program that is not relocatable is loaded at $0801 as now, and what was below its end is lost, or saved first (`PR_MEM`). So old programs and games still run, but they never overwrite the core without a warning.

### More memory (later)

For now our programs use only the TPA (and, planned, $C000-$CBFF and the core at $CC00-$CFFF). Kept for later:

- **The RAM under the ROMs and I/O**: $A000-$BFFF (under BASIC), $D000-$DFFF (under the I/O chips and the character ROM), $E000-$FFFF (under the KERNAL), 20 KB. Reached by switching the ROMs out (R6510, $01) with interrupts off or handled, and back before calling the ROM. It survives BASIC running a program.
- **An REU** (RAM Expansion Unit, 128 KB to 16 MB; also on the Ultimate): copied to and from by DMA through its registers at $DF00. Found by writing and reading back its registers; much room for undo, a clipboard, several texts.
- **On disk**: data that should last, such as the editor's clipboard, saved as a file on the current drive, so it is still there next time.

## Starting and quitting

How programs are started by a shell, come back to it, and what they must keep and give back: [SHELL.md](SHELL.md) (and [RUNNING.md](RUNNING.md) for Minibench's launcher in detail).

## Interrupts and timing

- One raster IRQ per frame, below the text (line 250), which does the program's per-frame work and then goes on to the KERNAL's IRQ (`KEY`, $EA31: the clock, the keyboard, the cursor).
- Work that must run 50 times a second (Sonido64's sound driver) skips every sixth frame on NTSC (60 Hz).
- PAL or NTSC is found at start (the highest raster line) and shown where it matters.

## The machine

- PAL or NTSC (above); the SID model where it matters (Sonido64: 6581 or 8580).
- An Ultimate's command interface (Ultimate 64, 1541 Ultimate II): $DF1D reads $C9 when it is enabled; the control target's GET_HWINFO names the product. `mb/uci.inc` sends commands and reads the answers, with time-outs, so a missing or silent interface never hangs the program. Shown as `C64`, `64U`, `U2`, `ULT`.

## Files and drives

**The drive.** The one the program was loaded from (FA, $BA; 8 if lower), and the user can change it (Minibench's buttons 8-11).

**The error channel.** After every command, open, load and save, read channel 15. Anything but `00` is shown on the bottom line as the drive gives it (`62,FILE NOT FOUND,00,00`). After a failed load too: it stops the drive's LED flashing. Call CLALL before reading it (a CLOSE to a missing drive leaves its file open in the KERNAL's table). No drive: `NO DRIVE 9`.

**File names.** At most 16 characters; `" * , : = ? @` are refused (they mean something to the drive). Typed as in [GUI.md](GUI.md).

**File types and extensions.**

| Type | What | Extension |
| --- | --- | --- |
| PRG | binaries: programs, commands, applications, as usual | `.c64` preferred for C64 binaries (so a C128 one can be `.c128`); none for programs that must keep a plain name |
| SEQ | data files: text, exports, lists | as the format asks (`.txt`, `.s`, ...) |
| USR | user files: what the user makes and saves (a document, a table of effects) | by the program; **the default type for files a user saves** |

**No extension is added** to what the user types, as a rule: a text gets `.txt` (or any other) only when the user types it. Where a program's own data files should be told apart, the program adds its **extension** to a name typed without a dot: Sonido64's tables are `.SON64` (`JOUST64` is saved and loaded as `JOUST64.SON64`, a name with a dot is taken as typed, and a load that finds no `.SON64` file tries the bare name, so tables saved before still load). Sonido64's export suggests `.S` (the file is assembler source).

**Extensions decide the type, and the type the application.** Ultimately a file's extension (with its CBM type) says what kind of file it is, and so which programs can open it: a shell asked to open a file looks its extension up and runs that program with the file's name as the argument (SHELL.md, Arguments). The table, to grow:

| Extension | CBM type | What | Opened with |
| --- | --- | --- | --- |
| `.C64`, none | PRG | a program | itself (run) |
| `.SON64` | USR | a Sonido64 table | SONIDO64 |
| `.S` | SEQ | assembler source (Sonido64's export) | TXED64 (planned) |
| `.TXT`, none | USR, SEQ | text | TXED64 (planned) |
| `.D64`, `.D71`, `.D81`, `.DNP` | (on sd2iec, the Ultimate) | a disk image | gone into, or mounted |

Where it lives (a file on the boot disk, or built into the shells) and how a program gets the name it was asked to open (its first argument) are to settle; Minibench's RETURN on a non-program would then open it.

A USR file must be opened by its type (`NAME,U`); a load that does not know the type opens the name as it is first, then with `,U` when the drive answers 64, FILE TYPE MISMATCH (Sonido64 does this).

A shell can then tell what matters: Minibench (and the file chooser) may hide files that are not important by type and extension (to settle: which, and a key to show them all). Sonido64's tables are USR files from V0.23 (PRG before, and those still load), named `.SON64` from V0.25. Program names stay as they are for now (`MB64`, `SONIDO64`).

**Loading.**

- A program or data file (PRG): LOAD to the address the program chooses (secondary 0), or to the address in the file.
- A text file (SEQ, USR): read through a channel, byte by byte, a line per carriage return ($0D).

**Saving.**

- A file that exists is replaced: scratch it first (`S:NAME`), check the error channel, and stop on an error (a write-protected disk answers there); then save. Not `@:`, which is unreliable on some drives.
- PRG: as SAVE does: the load address and the bytes.
- Text: each line's bytes and a carriage return.

**Text files.**

- PETSCII, lines ending in a carriage return ($0D).
- A $00 byte cannot be kept (BASIC lines end in one): it is dropped, and the user is told how many were.
- A line longer than the program can keep is cut at the limit, and the user is told.
- **ASCII conversion** (an option when loading and saving): letters swapped between ASCII and PETSCII cases (ASCII $41-$5A and $61-$7A against PETSCII $C1-$DA and $41-$5A), LF or CR LF line ends read as one line end and written as LF, other control characters kept as they are.

**Directories and disk images** (sd2iec, CMD HD / FD / RAMLink, the Ultimate's software IEC drive, VICE's host-folder drive):

- Into a directory: `CD:NAME`; back: `CD←` (CD and the left arrow); the root: `CD//`.
- Into a disk image on sd2iec: `CD:NAME.D64`, as a directory.
- On an Ultimate with the command interface, an image on its software IEC drive is mounted on drive 8 instead (GET_FATNAME, CHANGE_DIR, MOUNT_DISK): see [MINIBENCH.md](MINIBENCH.md).
- A file name with a path, `//:NAME`, loads from the root without changing the current directory (sd2iec, CMD; a 1541 ignores the path).

**The directory listing.** Read through a channel opened on `$` and parsed: a header (disk name, ID), one entry per file (blocks, name, type, flags), the blocks free. Minibench keeps up to 144 entries. It costs memory (23 bytes per entry, 3.3 KB for 144, and the code), so in other programs it is a build-time option: see the file chooser in [GUI.md](GUI.md).

## The keyboard

- Keys through GETIN (the KERNAL's buffer and repeat).
- With C= held, GETIN gives the key's PETSCII graphic (C= + Q is $AB): the C= commands of [GUI.md](GUI.md) are recognised by those codes.
- Before going back to BASIC or another program: wait for the keys to be let go and empty the buffer.

## Versions and builds

- Each program has a `version.inc`; the version is in the title bar and goes up with every build.
- `make` builds everything (after `syscheck`); `make prebuilt` keeps `prebuilt/sonido64.prg` current; the disk image (`build/sonido64.d64`, the one disk with everything) is built, not kept in the repository.
- Tests run in VICE (`tools/vicetest.py`: keys, memory, screen text and pictures). Hardware VICE does not have (the Ultimate's command interface) is tried in a small 6502 interpreter with a stand-in for the device.
