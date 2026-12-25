# System abstractions

How our programs (KLING, Minibench, the [editor](EDITOR.md), xdos64) deal with the machine underneath the screen: the ROM, memory, starting and quitting, files and drives, the keyboard, the hardware they run on. The screen and the controls are in [GUI.md](GUI.md) (user interface abstractions); running programs from a shell in [SHELL.md](SHELL.md). Where something is only planned, it says so.

## The ROM and system addresses

- Programs include [common/sys.inc](https://github.com/lacanoid/sonido64/blob/main/common/sys.inc): the documented KERNAL jump table and RAM vectors, whole, and of the undocumented ROM routines and the system variables only those in use.
- [common/rom.inc](https://github.com/lacanoid/sonido64/blob/main/common/rom.inc) is the reference, where names and addresses are settled first, in three parts: documented, undocumented, system variables. Names come from pagetable.com's c64ref maps, else the 1994 C64 ROM map (zimmers.net), else our own (marked).
- A new entry goes into rom.inc, then into sys.inc with the same name and value; `make` checks that they agree (`tools/syscheck.py`) and warns about unused entries.
- **The languages keep their own subset** (FORTRAN, COBOL, APL: their own assembler, no includes; the user, 2026-12-13: "keep separate variations fo languages as they use more ROM"): each source names what it uses, more of BASIC's ROM than our programs need; `make` checks those names against rom.inc (`syscheck.py --subset`), so sys.inc stays the programs' and loses entries no program uses (SIGN and TAN, 2026-12-13).
- No bare ROM or system address in the code. Hardware registers (VIC-II, SID, CIA) are named in each program.
- Our own names in the memory areas' part (marked): `KEEP` and its parts, among them the **tiny preferences** (2026-12-12): `KEEP_TINY` $0136 (9 bytes), `KEEP_MARK` $0137, `KEEP_DRIVE` $013A, `KEEP_PREFS2` $013B, `KEEP_COLS` $013C (2 bytes), `KEEP_PREFS` $013E; their bits and the routines that read them in `common/prefs.inc` ([PREFERENCES.md](PREFERENCES.md#the-map)). `RPTFLG` ($028A, key repeat) joined sys.inc for them. `KOUNT`, `DELAY` ($028B-$028C, the repeat's counters) and `LSTX` ($C5) joined it for KEYCAPS 0.07, which shows the repeat live.
- Prefer the documented KERNAL calls; undocumented routines only where the KERNAL has nothing (relinking BASIC, running a program, the keyword table).

## Memory and devices

- **[MEMORY.md](MEMORY.md)**: the memory map, the free zero page and the zero page we use, the named areas, resident and transient programs, three kinds of programs, memory models, more memory (the RAM under the ROMs, the REU and what is kept there).
- **[DEVICES.md](DEVICES.md)**: interrupts and timing, the machine (PAL or NTSC, the SID, an Ultimate), files and drives (the error channel, names, types and extensions, loading, saving, text files, directories, the listing), the keyboard.

## Capabilities

A **capability** is something about the machine a program may use or must work around: a REU, a second SID, JiffyDOS, an Ultimate and its firmware's commands, what each drive can do. Each one is a yes or a no, so it is **one bit**, and a byte holds eight. A group of related capabilities is one byte: the whole picture fits in a few dozen bytes.

- **Found out once, by testing.** INFO already runs the real tests (the SIDs' registers, the VDC, the REU, JiffyDOS in the KERNAL, the Ultimate's commands and what they answer, each drive's reply to `UI`). It turns what it finds into the capability bytes. A program that needs one capability and finds none known can test that one itself, the same way.
- **Kept in the core.** The bytes live at a fixed place in the nucleus, so they outlive the programs that come and go in the TPA. A byte saying which groups have been tested comes first: a clear bit there means "not known yet", not "no".
- **Asked quickly.** A program reads a byte and masks it: `lda CAP_MACH` / `and #CM_REU` / `beq @none`; several at once with `and #(A|B)` / `cmp #(A|B)`. No commands to drives, no waiting. The names and bits go in `common/caps.inc`.

The groups, as proposed (one byte each):

| Byte | Bits |
| --- | --- |
| `CAP_KNOWN` | which of the groups below have been tested |
| `CAP_MACH`, the machine | PAL, NTSC (one of the two: the video standard), C128 (in C64 mode), REU, second SID, VDC, JiffyDOS KERNAL, an Ultimate (command interface) |
| `CAP_TYPE`, the machine type | a MEGA65 or C65, an Ultimate 64, an SX-64, an Ultimate cartridge, a Turbo Chameleon 64, fast (the CPU faster than a C64's when tested); none: a plain C64; a C128 is `CM_C128` above (below, The machine type) |
| `CAP_ULT`, the Ultimate's firmware | a U64 (not a cartridge), the DOS target, the software IEC drive on, GET_FATNAME (firmware 3.15 and later), the IEC drive's own `CD` into folders and images (the newest firmware, as sd2iec), emulated drive A on, drive B on, the turbo registers on (`$D031`, *Turbo Control* in its menu: the speed can be set), network |
| `CAP_INPUT`, input and display | a 1351 mouse (port 1, proportional), a joystick in port 2, one in port 1, paddles, a light pen, 80 columns (the VDC, on a C128), the C128's extra keys, a keyboard that is there (not a game console setup) |
| `CAP_PREFS`, the user's settings | the joystick's port: 1 or 2 (a bit: port 1, swapped), the mouse's port, keys only (joystick and mouse ignored), left-handed mouse (buttons swapped) |
| `CAP_DRV`+8 … +30, one per drive | there, JiffyDOS, folders (`CD`, `←`), partitions, images taken as folders (`CD:image.d64`), the Ultimate's software IEC drive, an Ultimate emulated drive (images mount on it), a 1571 or 1581 (burst, double-sided) |

**How a drive or device handles things** is capabilities too, so programs need not know drive models: which commands it takes and how it answers. For a drive: `CD:NAME` and `CD←` (or only `CD:←`, or `CD:_`), `//` for the root, an absolute path, partitions (`CP`), long names, how it lists names (the Ultimate's IEC drive shows `NAME.PRG` as `NAME`), images as folders, `UI` and `UJ` resets without hanging, `M-R`/`M-W` and drive code (a real 1541 does; sd2iec and the Ultimate's IEC drive do not), JiffyDOS and burst transfers, a NUL in a name, **save with replace (`@0:`) safe** (the user, 2026-12-12: it is a drive's capability, not a rule for all; early 1541 DOS can damage a disk with it, later 1541 ROMs, the 1571/1581, sd2iec and the Ultimate are believed safe; ISHOWSPEED tests it on its own file, [SPEED.md](SPEED.md)): a program saving over a file uses `@0:` where the bit is set and scratch-then-write elsewhere. For other devices the same way: a printer's character set, a modem's speeds. These take a second byte per drive (`CAP_DRV2`), filled by the same tests INFO runs (the `UI` answer names the drive; a command it refuses tells the rest).

So the old and the new Ultimate firmware are told apart by two bits, and Minibench's choice between drive U and browsing the IEC drive like sd2iec becomes `lda CAP_ULT` / `and #CU_IECDIRS`. In the nucleus's page the launcher ends at $CFD6; xdos64's version is at $CFDB-$CFDE (4 characters), and the bytes are at $CFDF-$CFFA (`CAP_REU`, `CAP_KNOWN`, `CAP_MACH`, `CAP_ULT`, 23 drives, `CAP_TYPE`). **Now (xdos64 0.03):** xdos64 runs the machine's quick tests at its start (`common/detect.inc`, shared with INFO, in the part of xdos64 that is not kept) and fills `CAP_MACH`: PAL or NTSC, C128, REU, JiffyDOS, an Ultimate's command interface (a second SID and the VDC are not tested there yet, so their bits stay 0); `CAP_REU` ($CFDF) holds the REU's last 64 KB bank, so its size is (`CAP_REU` + 1) × 64 KB; `CAP_KNOWN` says `CK_MACH`. The names are in `common/caps.inc`. Still to settle: saving them in a file so a cold start can load them instead of testing again. **Without the core**, a program gets the same bits from `sys_init` (`common/app.inc`): `app_caps` in `CAP_MACH`'s layout, xdos64's when its nucleus is there and has tested the machine (`CAP_KNOWN` has `CK_MACH`), else its own quick tests: PAL or NTSC always, the C128, JiffyDOS and a REU with `APP_DETECT` (`common/detect.inc`), a second SID with `APP_SID2` (`common/sidfind.inc`); `app_known` the bits tested. So a program tests `app_caps` and need not care where the bits came from. `sys_init` also checks the program's `!` letters against them (below, The letters): a need that is tested and missing stops the program before it starts, with `NEEDS A REU`.

**The drives' configuration** (proposed 2026-12-13, the user: "drive configuration bits (capabilites, etc) for four drives 8-11 can be stored in 4 bytes. ... programs which scan the hardware in complicated ways would store their findings here. other programs and os would use it to query for drive capabilities quick."). One byte a drive, for **drives 8-11 only**: `CAP_DRV`'s 23 bytes for 8-30 (zeroed by xdos64 and filled by nothing so far) become 4, and the nucleus gets 19 bytes back. Each byte:

| Bits | Says |
| --- | --- |
| 0-2, the kind | 0 not known, 1 a 1541, 2 a 1571, 3 a 1581, 4 sd2iec, 5 a CMD drive, 6 the Ultimate's IEC drive, 7 another (the RAM disk): which driver it takes ([XDOS.md](XDOS.md#planned), Device drivers) |
| 3 | JiffyDOS in the drive |
| 4 | drive code works (`M-W`, `M-E`: a speed loader can be uploaded; a real 1541, not sd2iec) |
| 5 | folders (`CD`) |
| 6 | there (it answered) |
| 7 | tested (clear: not known yet, not "no") |

- **Who fills them**: whoever tests the drives the long way (INFO, SYSINFO, KICK64 at power-on, a driver when it is chosen) writes what it found; everyone else reads a byte and masks it, as for the other capabilities.
- **KD_KICK** (bit 6 of `KEEP_DRIVE`, sys.inc, 2026-12-13): KICK64 is there and staying, its stub at $8000 (`common/cartstub.inc`, [CARTRIDGE.md](CARTRIDGE.md#kick64-the-boot-cartridge-built)); set and cleared by KICK64's handover, valid with KEEP_MARK's `P`, never saved to a disk. A program that uses $8000-$8029 may write the stub back (`cart_stub cs_none`) when it is set, as Bench does.
- **KEEP_DRIVES: a nybble a drive, kept through a reset** (decided 2026-12-13, the user: "use the kick nybbles for drives 8-11"; "drivers don't survive reset, typically"): $0138-$0139 (KEEP_TINY's spare, saved with the preferences in the boot sector), drive 8 in $0138's low nybble, 9 its high, 10 and 11 in $0139. Valid with KEEP_MARK's `P`; all zero means not known.

  | Bit 3 | Bits 0-2 (`common/caps.inc`) |
  | --- | --- |
  | 0 | the drive's **kind**, `KK_`: 0 not known, 1 a 1541, 2 a 1571 (or 1570), 3 a 1581, 4 sd2iec, 5 a CMD drive, 6 the Ultimate's software IEC drive, 7 tested: none there. Eight are enough for now: another kind is "not known" and is tested again |
  | 1 | the **slot** of its driver, resident (DRIVERn, [XDOS.md](XDOS.md#device-drivers)): used only while that slot's `DRV_MAP` bit is set (the core there); xdos64 at its start drops a stale slot to 0, and turns a kind into the slot of a driver it brought back from the REU |

  KICK64 writes the kinds at boot (it tests the drives); shells and programs read them within a session, as for the other capabilities. `CAP_DRV`'s byte (below the table's bits) has the kind in bits 0-2 while the core runs; xdos64's built-in driver fills it for a 1541 or 1571 when it first asks the drive (`CD_TESTED`, `CD_THERE`).
- **A swapper for KEEP** (the user: "perhaps we can make some kind of swapper for capability bytes in KEEP. some are needed for after the reset and not much after"): what KEEP holds is needed at different times, the boot's bytes just after a reset, the launcher's while programs run. So KEEP could keep the boot's bytes only until the core has them (in the nucleus or the EBR), and then lend their room to something else, giving them back before a reset can need them (to design: who swaps, and when a reset can come).
- **Trusted, then checked cheaply**: kept bytes are believed, the "there" bit tried again at boot (one OPEN of the error channel each); a drive that no longer answers, or answers with another DOS string, is tested again.

**The machine type** (the user, 2026-12-12: "machine type: c64, c128, u64, vice, c65, etc..."; "there aren't very many of those"; then: as bits, so a program tests one bit for what matters, and a bit for a fast CPU). What the machine is, as bits in `CAP_TYPE` ($CFFA, with `CK_TYPE` in `CAP_KNOWN`; xdos64 0.13 fills it, CLI's REU part does not), named `CT_...` in `common/caps.inc` and tested by `det_type` in `common/machine.inc` (about 185 bytes with the speed test, shared by INFO and xdos64's start, not kept). No bit set: a plain C64. Several may be: a C128 with an Ultimate II cartridge, an Ultimate 64 in turbo (`CT_U64`, `CT_FAST`). **A C128 is `CM_C128` in `CAP_MACH`**, not a second bit here: it was there already, programs need it as a requirement (`PR_MACH`), and `CAP_TYPE` keeps its bit ($20) clear so the two OR into one byte (INFO does). `det_type` now decides it, and xdos64 puts its answer into `CAP_MACH`: $D030 alone also answers on a U64 with the TurboEnable bit and on a MEGA65. `lda CAP_TYPE` / `and #CT_U64` / `bne @u64`. The tests are harmless on every machine, in this order:

| Bit | Machine | Told by |
| --- | --- | --- |
| `CT_C65` $01 | a MEGA65 or a C65, in C64 mode | a CPU that is not a 6510: `$1A` is a NOP on the 6510 and 8502, `INC A` on the 65C02, 65CE02, 45GS02 and 65816 (as cc65's `detect_c65` does); only then the VIC-III is knocked (`$A5`, `$96` to its KEY register $D02F) and $D040 is a register of its own instead of a mirror of $D000; locked again with 0. Then only the speed is tested. A SuperCPU (a 65816 with a VIC-II) goes on to the tests below |
| `CT_U64` $02 | an Ultimate 64 (the machine) | its command interface says so (`GET_HWINFO`, `common/uci.inc`) |
| `CT_ULTC` $08 | an Ultimate cartridge (II, II+, II+L) | the command interface, not a U64 (or an Ultimate that did not say which) |
| (`CM_C128`) | a C128 in C64 mode | the VIC-IIe's clock register $D030 is not $FF, and not a U64 (a U64 with *Turbo Control: TurboEnable Bit* has a $D030 too) |
| `CT_TC64` $10 | a Turbo Chameleon 64 | `$2A` written to $D0FE reads back as other than $FF (its programming manual; the old value put back); elsewhere $D0FE is a mirror of the VIC-II's unused $D03E |
| `CT_SX64` $04 | an SX-64 | its KERNAL: $FF80 is $43 (a C64 with an SX-64 KERNAL looks the same) |
| `CT_FAST` $40 | the CPU faster than a C64's, now | loops of 102 cycles counted through one frame (line 0 to line 0, by the raster's bit 8 in $D011, so a loop longer than a line cannot miss it), interrupts off: 179 on a PAL C64 in VICE, 154 on NTSC, 363 on a C128 at 2 MHz, 2331 on a SuperCPU; 256 or more is fast (1.3 times a PAL C64, 1.5 times an NTSC one). The VIC is read once a loop, as the CPU's own work is what counts (a U64 in turbo reads the machine's chips at 1 MHz). The speed when tested: a U64's can be switched later (Minibench's TURBO measures its own, one raster line) |

`CT_MACHS` is the machines' bits (C65, U64, SX-64), against the cartridges'. Not told apart: **VICE**: VICE 3.8 has no identification a program can read (its manual and `x64sc -help` have none; the debug cartridge, `-debugcart`, only takes writes to $D7FF, which end the emulator, so it is no test), so in VICE the type is the machine it emulates: a C64 in x64sc, a C128 in x128's C64 mode, an SX-64 with `-model sx64pal`, fast in xscpu64; THEC64 (no known signature); an Ultimate 64 with its command interface off (a C64, or with the TurboEnable bit a C128).

**Capabilities and requirements.** Two kinds of bits, written the same way:

- A **capability** is what something has, can do, or promises: the machine has a REU; a drive takes `CD`; a program runs on NTSC, or ends back in the shell.
- A **requirement** is what something needs from the other side: a program needs a REU, a mouse, 80 columns, or EDITOR free.

The machine, its devices and the user's settings have capabilities. **Programs have both**, and so do the resident parts (the editor's resident build, xdos64, output redirection): they offer something and they need something. A program fits when each side has what the other requires. To make that one test, **a requirement byte has the bit layout of the capability byte it is checked against**, so what is missing is the requirements without the capabilities:

    lda CAP_MACH        ; what the machine has
    eor #$FF
    and PR_MACH         ; what the program needs, and the machine has not
    bne @missing        ; the bits set say which

![Capabilities against requirements: one AND](img/diagrams/sys_caps.svg)


The **video standard** is the one where both sides have a set, not a single yes: the machine is PAL or NTSC (one of two bits in `CAP_MACH`), and a program runs on PAL, on NTSC, or on both (the same two bits in the program's `PC_MACH`: KLING sets both, since it skips every sixth frame on NTSC; a game timed for PAL sets PAL alone). It fits when the two share a bit: `lda CAP_MACH` / `and PC_MACH` / `and #(CM_PAL|CM_NTSC)` / `beq @wrong`.

A program's bytes:

| Byte | Kind | Bits |
| --- | --- | --- |
| `PC_MACH` | capability | runs on PAL, runs on NTSC (both: either), runs on a C128 in C64 mode, runs on an Ultimate (its cartridge and I/O 2 there), runs correctly in turbo mode (below) |
| `PR_MACH` | requirement (as `CAP_MACH`) | a REU, a second SID, the VDC, JiffyDOS, an Ultimate's command interface, a C128 |
| `PR_INPUT` | requirement (as `CAP_INPUT`) | a mouse, a joystick, 80 columns, a keyboard |
| `PR_MEM` | requirement: the memory it writes, so needs free | one bit per named area (Named areas, above): TPA (all programs), EDITOR, CORE, NUCLEUS, LAUNCH, UNDERBASIC, UNDERKERNAL, and the REU |
| `PC_BEHAVE` | capability: what it promises | ends back in BASIC or the shell (does not reset or hang the machine), leaves the IRQ and NMI vectors as it found them, keeps the KERNAL's I/O usable (no fast loader of its own, no CLRCHN behind a redirection), leaves the drives alone (no resets, no drive code), takes arguments from the shell, knows the core (uses it, does not overwrite it), reads the joystick where it is expected: port 2, or the port `CAP_PREFS` names (a program that wants it in port 1 misbehaves), **relocatable**: runs from any TXTTAB, loaded with `LOAD"NAME",8` wherever BASIC's program starts (BASIC programs without machine code; machine code that finds its own address, as Supermon64 does) |
| `PC_UI` | capability: its user interface | text only (it prints through CHROUT and reads through GETIN: its output can be redirected, it runs in imon as well as anywhere), full-screen text (it writes the screen itself), graphical (its own font, sprites, raster interrupts: Minibench, KLING), can be used with the keyboard alone (every action has a key), can be used with a joystick alone (no keyboard: a console-like setup, a cabinet), works in lower case |

Memory is checked against what is resident now, not against a capability: `lda PR_MEM` / `and RES_MEM` / `bne @conflict`. The shell can warn, refuse, or (later) save the part that would be lost and bring it back from disk or an REU when the program ends. The resident parts declare theirs the same way: the editor's resident build uses EDITOR, xdos64 CORE, NUCLEUS and UNDERKERNAL. And their requirements are checked against the program's capabilities: output redirection requires `PC_BEHAVE`'s "keeps the KERNAL's I/O usable" and `PC_UI`'s "text only"; the nucleus requires "ends back in BASIC or the shell".

**Settings are bits in the same place.** Not everything is found by testing: which port the joystick is in is the user's choice, and many games and programs fix it (most read port 2, some port 1). `CAP_PREFS` holds it: one bit, joystick in port 1 (swapped) or 2. A program that follows it (`PC_BEHAVE`: reads the joystick where it is expected) reads `lda CAP_PREFS` / `and #CP_JOY1` and picks the CIA register once at the start: $DC00 for port 2, $DC01 for port 1. Our programs read both ports now (`common/ports.inc`: port 2, and port 1 until a mouse is seen); with the setting they read the one the user named, and a mouse in port 1 never looks like a joystick. The setting is made in a small settings command (or Minibench), kept in the core, and saved with the other settings in a file so it outlives a cold start.

**Written as letters**, one a bit, where people read and write them (the programs list, INFO's report): `+PNEAJKG` capabilities, `!R` requirements, `#TB` memory written (below).

### Finding the SIDs

One search, `sid_find` in `common/sidfind.inc` (the user, 2026-12-25: "consider common SID detection routines; now each program ... seems to detect a different number so SIDs. deepnote seems to work to detect them fine"): $D400, then each $20 of $D420-$D7E0 and $DE00-$DEE0 (not $D600 on a C128, its VDC) that is no mirror of one found and answers as a 6581 or an 8580; at most 8. It gives `nsid`, `sid_lo`, `sid_hi`, `sid_os`. At 1 MHz (a U64's turbo off meanwhile), the timed read outside the VIC's bad lines. Used by DEEPNOTE, MIDIPLAY and KLANG (they show how many there are, and play the first two), INFO, SYSINFO, KICK64 (without $DE00, its own cartridge's place). Before, all but DEEPNOTE tried $D420, $D500 and $DE00 only. VICE answers only with its sound on.

### Drive capabilities

How a drive's kind is told (SYSINFO 0.05, the user: "sysinfo: display drive capabilities"; `drive_id`, `classify`, `extras` in `cmds/sysinfo.s`). Read only: `M-R`, the directory, `T-RA`; no drive code, nothing written. A drive that does not answer the bus (LISTEN) is skipped at once.

| Kind | Told by |
| --- | --- |
| the Ultimate's drive A or B | its number in GET_DRVINFO (the command interface), the kind it emulates with it |
| the Ultimate's software IEC drive | its number at `UCI_IEC_ID` |
| 1541, 1571 | `M-R` of 2 bytes at $E5C5 (`DOS_SIG`): "54", "57" (as xdos64's built-in driver and imon's `#`) |
| 1581 | "1581" in its name: the power-on message, or CBM DOS's own at $A6DB read with `M-R` |
| sd2iec, uIEC | "SD2IEC" or "UIEC" in the `73` message: the power-on one, else `UI`'s (on sd2iec `UI` only sets the message: its README says to tell it so, not by `M-R`, which it fakes) |
| CMD FD, HD | "CMD FD", "CMD HD" in the message, or "FD", "HD" at $FEA4 (`CMD_SIG`, GEOS's test; not seen here) |
| another | none of these (VICE's virtual drive: everything `?`) |

`UI` is sent only when nothing above told the kind and no name was found (as ISHOWSPEED: a soft reset on a CBM drive). A 1571 on a C64 starts as a 1541: bit 5 (2 MHz) of its VIA 1 port A, $180F, read with `M-R`, says which; in its own mode the BAM's byte 3 (`M-R` $0703, after the directory is read) says a double-sided disk. Blocks free: the last line of a directory of no files (`$0:` and a name no file has). JiffyDOS in the drive: "JIFFY" in its name (none in a "CBM DOS" name). A clock: `T-RA` on sd2iec and CMD (an answer not starting with a number, or `31`: there). The rest is the kind's (REL files, partitions or subdirectories, burst with a C128, disk images, RAM, the disk's size); what is not known shows `?`. Not shared with INFO and imon: theirs stays the one `M-R` (imon) or the `UJ` answer (INFO).

### The letters

Each letter is one bit, as each of pip's options is one letter: the letters' table gives the byte and the bit, so reading `+PNEAJKG` is a loop that ORs a bit in for each letter, and writing it back (INFO, a program's info in Minibench) prints the letters of the bits set. The same letters describe the machine in INFO's report (`HAS: P R S F U`), so what a program needs and what the machine has read alike. A missing word means the defaults for programs that say nothing (SYS.md, Capabilities and requirements): `#` all memory, `!` nothing, `+PNJ`.

**A letter switched off** is the same letter in lower case, $61-$7A (bit 5 set; the user: "or maybe upper and lowercase"): `+PNCeID` has no E. So the line keeps its length and what was there (GETINFO's toggles switch a letter in the file's first block, [MINIBENCH.md](MINIBENCH.md#the-file-menu)); every reader compares the capital, so it passes over one (Bench's `pi_let`, the apps table, UPDATEDB's copy, `prog_info`).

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
| H | runs correctly in turbo mode (a CPU faster than 1 MHz: a U64's turbo; later a C128's 2 MHz, a SuperCPU) |
| W | can wait in the REU while another program runs, and be brought back (built: xdos64 0.18's `sw_run`, [XDOS.md](XDOS.md#swapping-a-program-out-to-the-reu); READ 0.02's EDIT) |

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
| X | the core, xdos64 (a native program, below: Three kinds of programs) |
| B | a clean boot (the user 2026-12-12; **built in Minibench 0.62**: RETURN on such a program boots it, B and SHIFT + RETURN boot any PRG, [MINIBENCH.md](MINIBENCH.md#booting-a-program)): the program runs right only on a machine as empty as after power-on (a "nasty" program: it expects the KERNAL's defaults, free memory everywhere, nothing resident). The shell does not LOAD and RUN it but **boots** it, as kmon64's `B` command does: a reset, with a fake cartridge (a `CBM80` header at $8000, as run64's `autostart64`) that, on the fresh machine, loads the program and runs it; nothing of ours stays (no core, no shell to come back to: the program ends in a reset) |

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


Where a program's bits are written: in its file, right after the BASIC `SYS` line (after BASIC's end, `$00 $00`), **`PI` and the letters as text**, as a program file's lines write them (`+PNCEIDGK #T`), and a 0; the code starts after them, and the `SYS` names that place. A shell reads them with the file's first block before running it (as it already finds the start address), with the same parser as for a `.APP` file; a dump shows them as they are (`...SYS2076...PI+PNCEIDGK #T.`). Text and not packed bits: a few bytes more, read the same way everywhere. `common/proginfo.inc` writes the line and the letters (`prog_info "+PNCEIDGK #T"` in the EXEHDR segment) and sets `PI_START`.

**Our programs' letters** (2026-12-10), in their files (since 2026-12-12 also `H` where [Turbo (H): which programs](#turbo-h-which-programs) says yes):

| Program | `+` capabilities | `!` needs | `#` writes |
| --- | --- | --- | --- |
| KLING | `PNCEIDAJGKH`: PAL and NTSC, ends in the shell, IRQ put back, drives alone, takes a file name, joystick, graphical (own font, sprites, raster IRQ), keyboard alone, any CPU speed (0.52) | | `TB`: its data runs into the RAM under BASIC ($A000) |
| Minibench (all builds) | `PNCEIDXJGKS`: knows the core, joystick alone too (up, down, fire) | | `TKLR`: KEEP and LAUNCH (a shell), the REU (itself kept there, through the core) |
| txed64 | `PNCEIDAFKL`: full-screen text, works in lower case | | `TE`: its variables, buffers and tables at $C000-$C613 |
| imon | `PNCEIODATKL`: text only (CHROUT and GETIN), its output redirectable | | `TKL` |
| CLI | `PNCEIODAXTKL` | | `TKLCNHR`: with an REU, the REU part of xdos64 it carries (CORE, NUCLEUS, UNDERKERNAL, the REU) |
| CHOOSE | `PNCEIDAFK` | | `T` |
| INFO | `PNCEIOAXTK`: not D, `/D` resets the drives | | `T` |
| ALARM CLOCK | `PNCEIDGK`: sprites (the analog face, the mouse's pointer) | | `T` |
| BOXES | `PNCEIDGK`: the mouse's pointer | | `T` |
| UILAB | `PNCEIDGK`: the mouse's pointer | | `T` |
| PLANETS | `PNCEIDGK`: sprites (the planets, the mouse's pointer) | | `T` |
| SYSINFO | `PNCEIDGKJ`: not `H` (its line count and machine timing count loops: [below](#turbo-h-which-programs)) | | `T` |
| XDOS64 | `PNCEIODAXT`: `REU:` as an argument | | `TCNHR` |

**Turbo (`H`)**: the program does the same at any CPU speed. It times what it does by the raster, the jiffy clock, the CIAs' timers or the TOD clock, never by counting loops; its music and sounds play from an interrupt, not from the main loop; nothing in it is cycle-exact (a raster split timed by NOPs, a sprite multiplexer, a fast loader, a timing loop for the drives). A program only faster at a task is still `H` (BOXES draws more boxes a second); one that comes out wrong is not (a game twice as fast, a delay too short to see, a loader that fails).

What the shell does with it: on a machine with a turbo (`CAP_ULT`: the U64's turbo registers on), a program without `H` is run at 1 MHz and the speed put back when it comes back to the shell; with `H` it may run fast. A program with no letters (most old ones) has no `H`, so it gets 1 MHz: the safe side. **Minibench does this since 0.54** with its TURBO set to AUTO, the default ([MINIBENCH.md](MINIBENCH.md#turbo-a-u64)). The user's policy (0.77): "when disabled no turbo either in bench nor for programs. when auto then turbo in bench and in programs marked as turbo safe. when enabled turbo in all programs." So OFF: 1 MHz everywhere; AUTO: the shell fast, `H` programs fast, the others 1 MHz; ON: everything fast. Whatever the setting, file I/O and the program's LOAD are at 1 MHz: since 0.78 xdos64 hooks the KERNAL's file vectors for every program and its launcher sets the program's speed after the LOAD ([XDOS.md](XDOS.md#the-turbo)); without xdos64, Minibench's own 0.77 hooks, for the shell only, and its first-statement stub; it takes the letters just before running it: since 0.62 from its apps table when there is an `-APPS` (the letters of every app, written there by SCAN and the build), else from the program's first block ([MINIBENCH.md](MINIBENCH.md#a-programs-letters-the-table-or-its-first-block)). imon, CLI and CHECKLIST's run lines do not choose yet: they run a program at the speed they are at. A program that switches the turbo itself (UILAB 0.17's TURBO, to compare its experiments) uses `common/turbo.inc`: `tb_find` (an Ultimate's command interface there, and the speed measured to change when `$D031` is written; with `$D031` there but slow, `$D030` bit 0 set first: the menu's *TurboEnable Bit*), `turbo_now` (Minibench's raster measure); it puts back the speed it found when it quits. **The menu decides** (the firmware's [u64_config.cc](https://github.com/GideonZ/1541ultimate/blob/master/software/u64/u64_config.cc), the docs' [Turbo mode settings](https://1541u-documentation.readthedocs.io/en/latest/config/turbo_mode.html)): *Turbo Control* Off (the default) or Manual, the registers do nothing and read `$FF`; *U64 Turbo Registers*, `$D031` sets the speed; *TurboEnable Bit*, `$D031` too while `$D030` bit 0 is 1. Off: `tb_find` carry clear and X = 1 on a U64, and the programs say `ENABLE TURBO REGISTERS IN THE U64 MENU` (Minibench, UILAB, BOXES, SYSINFO, INFO; 0.74).

### The background screen (planned)

The user, 2026-12-13: "app could contain a settings byte describing the background screen. if it was on, GUI could provide background screen functionality automatically for applications that need it." One byte in the program's `PI` block (beside its letters), read by the GUI before it runs the program:

| Bits | Says |
| --- | --- |
| 0-1 | what is behind: 0 none (as now), 1 the shell's screen (Bench's, kept in the REU), 2 a bitmap the program names, 3 the program's own second screen (two screens of its own) |
| 2 | its screen may be dragged down (the title bar, as UILAB's experiment) |
| 3 | it draws in the background itself (a hook called with the split line); else the GUI keeps it as it was |

With it set the GUI does the rest: the RASTER driver's two lists ([RASTER.md](RASTER.md), the top screen's and the program's, the split line the drag), the dragging, the pointer's hand, putting the screen back on quit. Not in the letters, since it is not one bit; `+G` programs that leave it 0 keep their own raster code, as now.

### Turbo (H): which programs

**0.77: `H` taken off what reads files a byte at a time** (the user: "mark broken turbo programs as not turbo friendly for 0.77. mark the as turbo friendly again when fixed."): at 48 MHz such reads get single wrong bytes (FORTRAN, 0.76, a crash dump). Until xdos64's 1 MHz switch for files (0.78, [FILEAPI.md](FILEAPI.md)): Minibench, imon, CLI, txed64, READ, CHECKLIST, CHOOSE, GETINFO, UPDATEDB, PIP, DUP, PREFS, ALARM CLOCK, KLING, MIDIPLAY, KLANG. The table below says what each would be with that fix; put `H` back then. **0.78**: xdos64's guard is there ([XDOS.md](XDOS.md#the-turbo)); in VICE with `faketurbo` no bus byte moved at speed in Bench, txed64, READ, CHECKLIST, MIDIPLAY, FORTRAN's LOAD, PREFS, CHOOSE, ALARM CLOCK, KLING; CLI's and imon's DIR (TALK and ACPTR) still did, 3233 bytes; **0.79**: they run at 1 MHz themselves (imon 0.16, CLI 0.23: `bus_slow`), 0 at speed for `$`, `T`, `@`, `#` in VICE. `H` waits for the U64. **0.80**: FORTRAN 0.22 and COBOL 0.19 read and write through the file API ([FILEAPI.md](FILEAPI.md)), the bus at 1 MHz inside its calls only (with `faketurbo`: LOAD, SAVE, POLYSORT 0 at speed, with and without xdos64).

**0.79: `H` back** (the user: "put the turbo-safe mark back on the tested programs"; xdos64 0.23 runs every KERNAL file call at 1 MHz): on Minibench, txed64, READ, CHECKLIST, CHOOSE, PREFS, ALARM CLOCK, KLING, MIDIPLAY, PIP, DUP, the ones tested (VICE `faketurbo`: no bus byte at speed; READ and CHECKLIST on the U64). imon and CLI too (the user: "put the mark on imon and CLI too"; their own bus code at 1 MHz since 0.79, VICE `faketurbo`: none at speed; CLI128 0.07 with it). Still off: GETINFO, UPDATEDB, KLANG.

**Testing it in VICE** (`tools/vicetest.py`, option `faketurbo`): VICE has no `$D031`, so every absolute access to it in RAM is rewritten to a stand-in at $0313 when a program starts (its SYS), `tb_find` answers "found" and `uci_detect` "a U64"; checkpoints on the KERNAL's ACPTR and CIOUT count the bus bytes, and those moved while the stand-in was not 0. The step `turbo` prints them (`turbo 0` resets the count).

Decided 2026-12-12 from the code (the user: "mark appropriate programs (all?) as turbo compatible"); not yet tried one by one on the U64. **How the U64's turbo works** (its documentation, *Turbo mode settings*): the CPU runs at up to 48 MHz and its accesses to the machine's own chips, the VIC, the SID and the CIAs, are not slowed down (only the cartridge port's bus, and SIDs in the sockets, go at 1 MHz); the CIAs' timers and the TOD clock still count at 1 MHz and 50/60 Hz, the VIC still draws 50 or 60 frames a second. So a loop that waits for a raster line, a frame, a timer or the jiffy clock lasts as long, and a loop that counts instructions is 48 times shorter. **The IEC bus at 48 MHz** (the KERNAL's serial routines, JiffyDOS, real drives) is not described there: uncertain. The user has run programs with TURBO on since Minibench 0.33, and the one fault seen was a directory read through OPEN and CHRIN in imon (fixed 2026-12-10 by reading the bus with ACPTR); the drives' I/O at full speed is still to be tried on purpose (TO TEST). Seen again 2026-12-18 (JiffyDOS, U64): FORTRAN's LOAD through OPEN and CHRIN got single wrong bytes, one every 50-100 past about 1.5 KB; the languages (FORTRAN 0.19, COBOL and APL 0.17) now go to 1 MHz (`$D031` = 0) around their drive calls only (`io_slow`, `io_fast` in languages/rt.asm).

| Program | `H` | Why |
| --- | --- | --- |
| Minibench | yes | waits by the raster and the frame; its TURBO itself measured by the raster |
| txed64 | yes | text; the frame IRQ (the cursor, the scroll bars' repeat) |
| imon, CLI | yes | text; the directory read with ACPTR (above) |
| CHOOSE | yes | the mouse's POT lines waited for by raster lines (2026-12-11), not a counted loop |
| ALARM CLOCK | yes | the CIA's TOD clock, the Ultimate's time; ALARMS.SN64 from its drive |
| BOXES | yes | only faster (more boxes a second) |
| PLANETS | yes | the time from the Ultimate or the TOD clock; one frame a step |
| LISSAJOUS, KEYCAPS | yes | one step a frame, waited for by the raster |
| BALLS | yes | at most one step a frame (fewer with many balls: slower, the status line says); the sprites, the pointer and the sounds from the frame's IRQ |
| RASTER | yes | its display list waits for raster lines; the moving bar's step from the frame |
| PUZZLE | yes | its split (font and colour) a display list (`raster.inc`), on lines in plain rows; the sounds from the frame |
| CHECKLIST | yes | text, the frame IRQ (it runs its items at the speed it is at) |
| XDOS64 | yes | its tests time by the raster; what it leaves resident runs from the IRQ |
| KLING | yes (0.52) | `detect_sid` tells a 6581 from an 8580 by reading voice 3 four NOPs (12 cycles) after a write: since 0.52 at 1 MHz, `$D031` set to 0 for it and put back |
| MIDIPLAY, KLANG | yes (0.29, 0.25) | the SIDs by `sidfind.inc` ([above](#finding-the-sids)), right at any speed. The music plays from the raster IRQ |
| INFO, SYSINFO | **no** | the SID tests are right, but `video.inc`'s `vid_lines` counts 48 x 256 reads (about 6 frames at 1 MHz) and `machine.inc` times a frame by a counted loop: wrong at 48 MHz |
| UILAB | **no** | the screen drag's split (`cmds/uidrag.inc`): stores timed by NOPs (`DG_PAD` cycles) after a raster line, to land in the border |
| ISHOWSPEED | **no** | it measures the disk as a stock C64 does: its CPU copy and the byte-by-byte tests would measure the turbo CPU, and its `cycles` would no longer be the CPU's (the CIA timers it times with run at 1 MHz anyway, so the times as such would be true) |
| FBLINE, HELLO, OOPS, TBUF | no letters | tools and tests: 1 MHz |

To make a **no** a yes: time by raster lines or a CIA timer instead of counted loops. Also counted, but long enough to matter less: the Ultimate's command interface waits up to 65536 loops for an answer (`uci_wait` in `common/uci.inc`: about a second at 1 MHz, 1/50 s at 48 MHz), so a slow command (a mount) could time out in turbo. Since 0.74 it is timed by the frames (bit 7 of the raster line, 50 frames), the same at any speed.

**Joystick alone (`S`)**: only Minibench (up, down and fire: choose and run; the drives and the rest need keys or the mouse). The joystick can stand for the keys or for the mouse's pointer ([GUI.md](GUI.md), Input: `joy_keys`, `joy_pointer` in `common/ports.inc`); `S` says the program works with a joystick alone either way, its docs say which (UILAB has both: `J` switches). The others need the keyboard or the mouse; there is no letter for "the mouse alone" yet (`K` and `S` are the keyboard's and the joystick's). None needs anything (`!`): the mouse, an REU, an Ultimate are used when there, not required. `C` (a C128 in C64 mode) is set for all: none does anything a C128 minds, but only Minibench has been seen running on one (VICE's x128, booting the disk). Programs may read both joystick ports now, so `J` means "a joystick works", until `CAP_PREFS` is followed. A program without them gets **defaults for what most programs do**, and the worst case only where a wrong guess does harm:

- `PR_MEM`: every bit set: it may write anywhere, so the core is warned about first.
- `PR_MACH`, `PR_INPUT`: nothing required: most programs need no REU and no mouse.
- `PC_MACH`: PAL and NTSC both set: run it, as now (a game timed for the other standard runs, too fast or too slow).
- `PC_BEHAVE`: nothing promised, except the joystick: most programs read port 2, so that bit is set.
- `PC_UI`: nothing promised (not known to be text only, so no redirection).
- Relocatable: set for a program that is BASIC alone (no `SYS` in it, which the shell sees in its first block), else not.

**Relocatable programs** let a shell move BASIC's start: with TXTTAB raised (to $1001, say), $0801-$0FFF is free for something resident (a small part of the core, a buffer, the editor's text kept while a program runs), and a relocatable program loaded at the new TXTTAB runs as before. A program that is not relocatable is loaded at $0801 as now, and what was below its end is lost, or saved first (`PR_MEM`). So old programs and games still run, but they never overwrite the core without a warning.

## Starting and quitting

How programs are started by a shell, come back to it, and what they must keep and give back: [SHELL.md](SHELL.md) (and [RUNNING.md](RUNNING.md) for Minibench's launcher in detail). The keeping and giving back is shared code, `common/app.inc` (`sys_init`, `sys_quit`, `sys_back`): [SHELL.md](SHELL.md#what-a-program-gives-back-commonappinc).

### Started from a CLI or a GUI (planned)

The user, 2026-12-13: "devise a way program can use to know if they were started from CLI or GUI." The launcher already says who ran a program: KEEP's `k_id` is the running shell's `SHELL_ID` (`common/launcher.inc`), and READY's hook (IERROR, `sh_hooked`) is in place while a shell waits for it. So, with no new byte in KEEP (it is full to `KEEP_TINY`):

- **Bit 7 of `SHELL_ID` set: a GUI shell.** Minibench becomes `'M' | $80`; imon `'U'` and CLI `'A'` stay as they are (CLI). A new shell picks its letter and its bit.
- **`sys_how`** in `common/app.inc` (about 15 bytes) gives A = 0 not from a shell (RUN from BASIC, RUN64, a reset: no hook, or `k_sig` not `"SH"`, or `k_id` 0), 1 a CLI, 2 a GUI; N set for a GUI.
- **What a program does with it:** from a GUI, it may open its own screen at once, show errors in a box and wait for a key or click before going back; from a CLI, print and return (no screen of its own unless it is a full-screen program), and errors as one line, so the shell's screen stays readable. From BASIC: as from a CLI.

The arguments say how too, but not reliably: a GUI passes a document's name, a CLI the user's words, and either may pass none.

## Versions and builds

- Each program has a `version.inc`; the version is in the title bar and goes up with every build.
- `make` builds everything (after `syscheck`); `make prebuilt` keeps `prebuilt/kling.prg` current; the disk image (`build/sonido64.d81`, and the same as `build/sonido64.d64`: the one disk with everything) is built, not kept in the repository.
- Tests run in VICE (`tools/vicetest.py`: keys, memory, screen text and pictures). Hardware VICE does not have (the Ultimate's command interface) is tried in a small 6502 interpreter with a stand-in for the device.
