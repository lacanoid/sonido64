# The file API (design, not built)

The user (2026-12-18): "perhaps we could make some use of a more sophisticated api for file handling (which would fall back to kernal on small and simple xdos builds or without xdos). sort of like cp/m. this could also handle other stuff we considered, such as assigns and possibly other abstractions as well." And: "stub version would have to be very tiny."

**Why now.** At the U64's turbo, files read a byte at a time come in with single wrong bytes ([SYS.md](SYS.md#turbo-h-which-programs); FORTRAN's ?SYNTAX ERROR of 0.76, proven by a crash dump). Every program that reads files has its own KERNAL loop, and each would need the same 1 MHz fix. One API fixes it once, and is the place for assigns, the REU RAM disk and the Ultimate's own file access, already planned in [XDOS.md](XDOS.md#planned).

## The shape

- **One entry, by number**: a "files" library behind xdos64's dispatcher (`JSR XCALL` + `.byte LIB, FN`, [XDOS.md](XDOS.md#planned)), as CP/M's BDOS.
- **The program owns the file's state**: a 16-byte **control block** (FCB) in its own memory; the handle is its address (A/X). The core keeps nothing per file, so any number of files can be open and the core stays small.
- **Blocks, not bytes**: read and write take a buffer and a length. The 1 MHz switch (`$D031`, [turbo.inc](../common/turbo.inc)) is done once inside, around the bus transfer only; the program, compiling or playing, keeps its speed.
- **Errors**: carry set, A a number (one table for every source: the drive's, the Ultimate's, the API's own); a call gives the text.

| Call | In | Out |
| --- | --- | --- |
| `f_open` | FCB (name, mode R/W/A, type) | FCB filled, or carry + error |
| `f_read` | FCB, buffer, length | bytes read; carry + `FE_EOF` at the end |
| `f_write` | FCB, buffer, length | carry + error |
| `f_close` | FCB | |
| `f_load`, `f_save` | name, address (and end) | the whole file, the fast way ([SPEED.md](SPEED.md)) |
| `f_dir` | FCB on a directory | one entry a call: name, type, blocks |
| `f_err` | error number | its text |
| `f_assign` | name, target | set or cleared (CLI's ASSIGN) |

**The control block** (16 bytes): the source (serial bus, Ultimate, REU, cartridge), the drive and channel, the mode, the state (open, EOF, error), a pointer to the name, and room for the source's own (the Ultimate's file number, the REU offset).

## Names and assigns

`NAME:FILE` resolves through a short table in the core, set by ASSIGN ([COMMANDS.md](COMMANDS.md)): `MUSIC:BACH.MID` → drive 10, folder MUSIC. Given ones: `PROG:` (where the program came from, KEEP), `SYS:` (the disk's SYSTEM folder), later `RAM:` (the REU RAM disk). A name without `:` is the current drive, as now; `8:` to `11:` are the drives.

## Sources behind the calls

1. **The serial bus** (the KERNAL), with the 1 MHz switch: first, the only one in the stub.
2. **The Ultimate's file access** (its command interface, `common/uci.inc`): its SD card and USB directly, 512 bytes a transfer, far faster than the bus.
3. **The REU RAM disk** ([XDOS.md](XDOS.md#planned)).
4. **The cartridge as a drive** ([CARTRIDGE.md](CARTRIDGE.md)).

## The stub: the fallback, very tiny

Without xdos64, or with a small build that has no files library, a program uses **`common/fstub.inc`**: the same four calls straight on the KERNAL, **60-100 bytes**:

- `f_open`: SETNAM, SETLFS, OPEN; `f_read` / `f_write`: CHKIN or CHKOUT, a loop of CHRIN or CHROUT into the buffer, ST checked, CLRCHN; `f_close`: CLOSE. Each with the `$D031` switch (about 10 bytes).
- Not in it: assigns (a name is drive and file), `f_dir`, `f_load`/`f_save` (the KERNAL's LOAD and SAVE as now), error texts (ST only), the other sources.

**The switch**: at start the program asks the dispatcher once whether the files library is there (carry set when not) and points one `JMP` (3 bytes) at it or at the stub; each call after is a plain `JSR` through it. A program that keeps its own KERNAL code needs no stub: it uses the API only when xdos64 has it.

## Sizes (guesses)

The files library in xdos64: 1-1.5 KB with the serial bus and assigns (under the KERNAL or in the REU's part), the Ultimate's source about 0.5 KB more. The stub: 60-100 bytes a program, less where it replaces the program's own loop (`common/dosch.inc`).

## In order

1. The serial bus with the switch, `f_open`/`f_read`/`f_write`/`f_close`, the stub; first users the languages (one shared file runtime, `languages/rt.asm`).
2. READ, txed64, MIDIPLAY's loader.
3. `f_dir`: Bench, the chooser, imon and CLI.
4. Assigns and ASSIGN in CLI.
5. The Ultimate's source, then the REU RAM disk.

Until then (0.78): xdos64 hooks the KERNAL's ICHKIN/ICKOUT and ICLRCH to run serial-bus files at 1 MHz for every program unchanged; the API later does it in its own calls.
