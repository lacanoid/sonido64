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
| $0334-$03FB | the shells' launcher (8 unused bytes and the tape buffer): leave alone |
| TXTTAB - MEMSIZ ($0801-$9FFF) | the **TPA** (below) |
| $C000-$CFFF | free RAM, not used by BASIC: the editor, resident (planned) |

**The TPA** (transient program area, as CP/M calls it): the main RAM from TXTTAB to MEMSIZ, normally $0801-$9FFF, 38 KB. A program is loaded at its start and runs there; BASIC keeps its program text from TXTTAB to VARTAB and its variables and strings above. It belongs to whatever runs now, and is lost when the next program is loaded (Minibench reloads itself into it). A program that must survive in memory (the editor) lives outside it, at $C000; data it keeps in the TPA (the editor's text, undo log, clipboard) lasts only until the TPA is used for something else.

### More memory (later)

For now our programs use only the TPA and $C000-$CFFF. Kept for later:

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

**No extension is added** to what the user types: a name gets `.txt` (or any other) only when the user types it. (Sonido64's export adds `.S`: the file is assembler source.)

A USR file must be opened by its type (`NAME,U`); a load that does not know the type opens the name as it is first, then with `,U` when the drive answers 64, FILE TYPE MISMATCH (Sonido64 does this).

A shell can then tell what matters: Minibench (and the file chooser) may hide files that are not important by type and extension (to settle: which, and a key to show them all). Sonido64's tables are USR files from V0.23 (PRG before, and those still load). Program names stay as they are for now (`MB64`, `SONIDO64`).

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
- `make` builds everything (after `syscheck`); `make prebuilt` keeps `prebuilt/sonido64.prg` current; disk images (`make d64`, `make mbd64`) are built, not kept in the repository.
- Tests run in VICE (`tools/vicetest.py`: keys, memory, screen text and pictures). Hardware VICE does not have (the Ultimate's command interface) is tried in a small 6502 interpreter with a stand-in for the device.
