# System abstractions

How our programs (Sonido64, Minibench, the [editor](EDITOR.md), xdos64) deal with the machine underneath the screen: the ROM, memory, starting and quitting, files and drives, the keyboard, the hardware they run on. The screen and the controls are in [GUI.md](GUI.md) (user interface abstractions); running programs from a shell in [SHELL.md](SHELL.md). Where something is only planned, it says so.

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
| $CC00-$CEFF | **CORE**: the rest of the core, resident: 3 pages (below); xdos64 keeps the Ultimate library's exchange area ($CC00-$CDD4) and stub ($CDFE-$CE7C) there |
| $CF00-$CFFF | **NUCLEUS**: the core's last page: xdos64 puts the launcher there |

### Free zero page

Asked for in [NEEDS.md](NEEDS.md) (4). The free blocks, largest first, and when each is free. The labels are Commodore's own, from the BASIC and KERNAL sources (the names the ROM listings and *Mapping the Commodore 64* use; the ones we use in the code are in `common/rom.inc` and `sys.inc`). The KERNAL's and BASIC's use is from the standard C64 memory maps; JiffyDOS and the Ultimate's firmware are not checked for their own use of the tape and RS-232 bytes.

| Block | Bytes | Labels | Free when | Who of ours uses it |
| --- | ---: | --- | --- | --- |
| $03-$8F | 141 | BASIC's: ADRAY1 ... RNDX (the full map below) | BASIC is not running: saved at the program's start and given back on quitting (the rule above); a program that calls BASIC's ROM, or is SYSed from a BASIC program that goes on, must leave it | COUNT $0B: the shells leave the arguments' place in BUF there for the program they run ([SHELL.md](SHELL.md#arguments)), so a program reads it before using the byte; the chooser $22-$29 (lent), the pop-up menu $57-$5C, txed64 $57-$5A, Sonido64 $22-$31; the sound driver $1E-$1F, from its interrupt, wherever it runs |
| $A5-$AB | 7 | CNTDN, BUFPT, INBIT, BITCI, RINONE, RIDATA, RIPRTY | no tape and no RS-232 in use (tape sync and buffer pointer, RS-232 input bits) | – |
| $B0-$B6 | 7 | CMP0 (2), TAPE1 (2), BITTS, NXTBIT, RODATA | no tape and no RS-232 (tape timing, the tape buffer's address, RS-232 output bits) | – |
| $FB-$FE | 4 | FREKZP | always: free for programs (the KERNAL and BASIC never touch it) | txed64, CHECKLIST, KLANG, MIDIPLAY (`ZP2`) and others: taken by whichever program runs |
| $F7-$FA | 4 | RIBUF (2), ROBUF (2) | no RS-232 channel open (its two buffers' addresses, set by OPEN) | – |
| $BD-$BF | 3 | ROPRTY, FSBLK, MYCH | no tape and no RS-232 (parity, block count, tape scratch) | – |
| $9B-$9C | 2 | PRTY, DPSW | no tape (parity, the byte-received flag) | – |
| $9E-$9F | 2 | PTR1, PTR2 | no tape (the pass's error log) | – |
| $02 | 1 | – | always: unused by the ROMs | – |
| $92 | 1 | SVXT | no tape (timing) | – |
| $96 | 1 | SYNO | no tape (sync) | – |
| $FF | 1 | BASZPT | BASIC is not turning a number into text | – |

**Not free**, though often taken to be: $C0 CAS1 (the tape motor's flag, read by the KERNAL's interrupt every jiffy), $A3-$A4 R2D2, BSOUR1 (the serial bus's bit count and EOI: every disk access), $97 XSAV (the keyboard and CHRIN's scratch).

So with the KERNAL in use and BASIC's page lent, a program has the 141 bytes of $03-$8F, $02 and $FB-$FE: 146; without tape and RS-232, 28 more.

#### The whole zero page

**F** in the last column: free as in the table above (B: when BASIC is lent; T: without tape and RS-232; A: always).

| Address | Label | What | F |
| --- | --- | --- | :---: |
| $00 | D6510 | the processor port's direction | |
| $01 | R6510 | the processor port: the ROMs in or out, the tape | |
| $02 | – | unused | A |
| $03-$04 | ADRAY1 | the address of the float-to-integer routine | B |
| $05-$06 | ADRAY2 | the address of the integer-to-float routine | B |
| $07 | CHARAC | a character searched for | B |
| $08 | ENDCHR | the end character (quotes) | B |
| $09 | TRMPOS | the cursor's column before TAB/SPC | B |
| $0A | VERCK | LOAD 0 / VERIFY 1 (BASIC's) | B |
| $0B | COUNT | an index into the input buffer; ours: where a program's arguments start in BUF, set by the shell that runs it (read it first) | B |
| $0C | DIMFLG | DIM's flag | B |
| $0D | VALTYP | the type: string $FF, number 0 | B |
| $0E | INTFLG | integer $80, float 0 | B |
| $0F | GARBFL | quotes and garbage collection flag | B |
| $10 | SUBFLG | subscripts and FN allowed | B |
| $11 | INPFLG | INPUT 0, GET $40, READ $98 | B |
| $12 | TANSGN | TAN's sign, comparisons | B |
| $13 | CHANNL | the current I/O channel (CMD) | B |
| $14-$15 | LINNUM | a line number, an address (SYS, PEEK) | B |
| $16 | TEMPPT | the next string in the stack below | B |
| $17-$18 | LASTPT | the last string's address | B |
| $19-$21 | TEMPST | the stack of three temporary strings | B |
| $22-$25 | INDEX | temporary pointers (INDEX1, INDEX2) | B |
| $26-$2A | RESHO | the result of multiplying and dividing | B |
| $2B-$2C | TXTTAB | the start of the BASIC program | B |
| $2D-$2E | VARTAB | the start of the variables | B |
| $2F-$30 | ARYTAB | the start of the arrays | B |
| $31-$32 | STREND | the end of the arrays | B |
| $33-$34 | FRETOP | the bottom of the strings | B |
| $35-$36 | FRESPC | the newest string | B |
| $37-$38 | MEMSIZ | the top of BASIC's memory | B |
| $39-$3A | CURLIN | the line being run ($FF in the high byte: direct mode) | B |
| $3B-$3C | OLDLIN | the line where it stopped (CONT) | B |
| $3D-$3E | OLDTXT | the statement where it stopped | B |
| $3F-$40 | DATLIN | the line of the current DATA | B |
| $41-$42 | DATPTR | the next DATA item | B |
| $43-$44 | INPPTR | where INPUT reads | B |
| $45-$46 | VARNAM | the current variable's name | B |
| $47-$48 | VARPNT | the current variable's value | B |
| $49-$4A | FORPNT | FOR's variable | B |
| $4B-$4C | OPPTR | the operator table's place | B |
| $4D | OPMASK | the comparison's mask | B |
| $4E-$4F | DEFPNT | the FN being defined | B |
| $50-$52 | DSCPNT | a string's descriptor | B |
| $53 | FOUR6 | the garbage collection's step | B |
| $54-$56 | JMPER | a jump for the functions | B |
| $57-$60 | TEMPF1, TEMPF2 | two floating point scratch numbers | B |
| $61-$66 | FAC1 | floating point accumulator 1 (FACEXP, FACHO, FACSGN) | B |
| $67 | SGNFLG | the series' sign | B |
| $68 | BITS | FAC1's overflow | B |
| $69-$6E | ARG | floating point accumulator 2 (ARGEXP, ARGHO, ARGSGN) | B |
| $6F | ARISGN | the two signs compared | B |
| $70 | FACOV | FAC1's rounding byte | B |
| $71-$72 | FBUFPT | a pointer into the number buffer, the series | B |
| $73-$8A | CHRGET | the routine that reads the next character (CHRGOT $79, TXTPTR $7A-$7B) | B |
| $8B-$8F | RNDX | RND's seed | B |
| $90 | STATUS | the I/O status (ST) | |
| $91 | STKEY | RUN/STOP and the bottom keyboard row | |
| $92 | SVXT | tape timing | T |
| $93 | VERCK | LOAD 0 / VERIFY 1 (the KERNAL's) | |
| $94 | C3PO | a serial character waiting | |
| $95 | BSOUR | that character | |
| $96 | SYNO | tape sync | T |
| $97 | XSAV | the keyboard and CHRIN's scratch | |
| $98 | LDTND | open files | |
| $99 | DFLTN | the input device | |
| $9A | DFLTO | the output device | |
| $9B | PRTY | tape parity | T |
| $9C | DPSW | tape: a byte received | T |
| $9D | MSGFLG | the KERNAL's messages | |
| $9E | PTR1 | tape: pass 1's errors | T |
| $9F | PTR2 | tape: pass 2's errors | T |
| $A0-$A2 | TIME | the jiffy clock | |
| $A3 | R2D2 | the serial bus: bits (tape: PCNTR) | |
| $A4 | BSOUR1 | the serial bus: EOI (tape: FIRT) | |
| $A5 | CNTDN | tape: the sync countdown | T |
| $A6 | BUFPT | tape: the buffer's index | T |
| $A7 | INBIT | RS-232: the bit in (tape: a temporary) | T |
| $A8 | BITCI | RS-232: the bits in | T |
| $A9 | RINONE | RS-232: the start bit | T |
| $AA | RIDATA | RS-232: the byte in | T |
| $AB | RIPRTY | RS-232: its parity | T |
| $AC-$AD | SAL | LOAD and SAVE: the current address; the screen scroll | |
| $AE-$AF | EAL | LOAD and SAVE: the end address | |
| $B0-$B1 | CMP0 | tape timing | T |
| $B2-$B3 | TAPE1 | the tape buffer's address | T |
| $B4 | BITTS | RS-232: the bits out | T |
| $B5 | NXTBIT | RS-232: the next bit out | T |
| $B6 | RODATA | RS-232: the byte out | T |
| $B7 | FNLEN | the file name's length | |
| $B8 | LA | the logical file | |
| $B9 | SA | the secondary address | |
| $BA | FA | the device | |
| $BB-$BC | FNADR | the file name's address | |
| $BD | ROPRTY | RS-232: the parity out; tape: a byte | T |
| $BE | FSBLK | tape: the blocks to go | T |
| $BF | MYCH | tape: the byte being read | T |
| $C0 | CAS1 | the tape motor (the interrupt reads it) | |
| $C1-$C2 | STAL | LOAD and SAVE: the start address | |
| $C3-$C4 | MEMUSS | LOAD's address; a temporary | |
| $C5 | LSTX | the key held at the last scan | |
| $C6 | NDX | keys in the buffer | |
| $C7 | RVS | reverse on | |
| $C8 | INDX | the input line's end | |
| $C9-$CA | LXSP | where input started (row, column) | |
| $CB | SFDX | the key held now | |
| $CC | BLNSW | the cursor's blink off when not 0 | |
| $CD | BLNCT | the blink's countdown | |
| $CE | GDBLN | the character under the cursor | |
| $CF | BLNON | the cursor shown now | |
| $D0 | CRSW | input from the screen or the keys | |
| $D1-$D2 | PNT | the cursor's line in screen memory | |
| $D3 | PNTR | the cursor's column | |
| $D4 | QTSW | in quotes | |
| $D5 | LNMX | the logical line's length | |
| $D6 | TBLX | the cursor's row | |
| $D7 | DATA | the last character typed or printed | |
| $D8 | INSRT | inserts pending | |
| $D9-$F2 | LDTB1 | the screen's line links | |
| $F3-$F4 | USER | the cursor's line in colour memory | |
| $F5-$F6 | KEYTAB | the keyboard's decoding table | |
| $F7-$F8 | RIBUF | RS-232: the input buffer's address | T |
| $F9-$FA | ROBUF | RS-232: the output buffer's address | T |
| $FB-$FE | FREKZP | free for programs | A |
| $FF | BASZPT | BASIC: a number turned into text | B |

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
| **UNDERKERNAL** | $E000-$FFFF | 8 KB | the RAM under the KERNAL: xdos64's library at $E000-$E6AF (the Ultimate functions, the sound driver); $FB00-$FEFF lent to the REU's code during a call ([XDOS.md](XDOS.md#the-reus-code)) |

![The C64 memory map with the named areas](img/diagrams/sys_memory.svg)


"The core" in the text below means CORE and NUCLEUS together, $CC00-$CFFF, the DOS wedge's place; CORE alone is its first three pages.

**The TPA** (transient program area, as CP/M calls it): the main RAM from TXTTAB to MEMSIZ, normally $0801-$9FFF, 38 KB. A program is loaded at its start and runs there; BASIC keeps its program text from TXTTAB to VARTAB and its variables and strings above. It belongs to whatever runs now, and is lost when the next program is loaded (Minibench reloads itself into it). A program that must survive in memory (the editor) lives outside it, at $C000; data it keeps in the TPA (the editor's text, undo log, clipboard) lasts only until the TPA is used for something else.

**What a shell keeps across a program** (2026-12-12): KEEP is full (the launcher's data, the shell's state, the names to go back to), and it belongs to the launcher, not to whichever shell runs, so no shell puts more there; LAUNCH is the launcher's code. A shell kept in the REU (Minibench, amon) can keep more **in its own file**: the REU copy is brought back as it was, so a variable in the file's image (not in BSS) outlives the program if the shell keeps itself again before it runs one. amon does that for the previous command line (`!`, [SHELL.md](SHELL.md#amon)): 89 bytes in its file, amon kept again (`rx_keep`, MEM_TPA-VARTAB) before each program. Without an REU the shell is loaded from the disk again and that is lost. Page 1 above KEEP is the stack's; kmon64's $0160-$01B8 is not used.

### Resident and transient

A program is **transient** or **resident**:

- **Transient**: loaded into the TPA, run, and gone when the next program is loaded. Sonido64, Minibench, imon, CHOOSE, the editor's TPA build. Most programs are.
- **Resident**: lives outside the TPA and stays in memory while BASIC programs run and the TPA changes hands. It is entered by a `SYS`, a hook (a vector such as IERROR or ICRNCH) or a key. The editor's resident build is one (planned, at $C000).

The best-known resident program is the **DOS wedge** (DOS 5.1, from the 1541's test/demo disk), which lives at $CC00-$CFFF and gives BASIC the `@` and `/` commands. A JiffyDOS KERNAL has these built in, so with JiffyDOS the wedge is not needed and its place is free.

**The core**. Our own small resident part, in the wedge's place, $CC00-$CFFF, 4 pages: what must survive BASIC programs running and the TPA being reused. It and the DOS wedge cannot both be there (use JiffyDOS, or no wedge).

- **The nucleus**, $CF00-$CFFF, the core's last page: the very smallest resident part. It manages the rest and brings in other parts when they are needed (from disk, later from an REU or the RAM under the ROMs).
- The other three pages, $CC00-$CEFF: the parts the nucleus keeps resident.
- **The loader can live here** when the tape buffer, where the shells' launcher is now ($0334, [SHELL.md](SHELL.md)), is overwritten, for example by a program that uses the tape buffer for its own data or a fast loader.

A program that does not know about the core may still overwrite $CC00-$CFFF (many use $C000-$CFFF freely); the core has to find out (a signature, as KEEP has) and be brought back from disk. **xdos64** is the core for a start: its nucleus, the Ultimate library it keeps for programs, and what is planned for it are in [XDOS.md](XDOS.md). Also for the core: **output redirection** (`NAME ARGS >FILE` in a shell), which has to outlive the shell: a CHROUT hook (IBSOUT) that keeps what the program prints, or writes it to a file opened before the program runs, and closes it when the program returns. A program that resets drives or calls CLRCHN would get in the way; INFO resets drives only with `/D` for this reason.

### Three kinds of programs

**Proposed 2026-12-11.** By how much a program depends on the system:

| Kind | The core (xdos64) | Its letters | Examples |
| --- | --- | --- | --- |
| **native** | needed: it uses the core's services and does not carry its own | `!X` | (none yet) |
| **aware** | used when it is there, else the program does without, or carries a copy of its own | `+X` | Minibench (the REU copy, the sounds), amon, INFO |
| **unaware** | not known: any C64 program | none | BASIC programs, games, the first run64's programs, most software |

- **Unaware** programs are why the shells exist: run them, get the machine back when they end ([RUNNING.md](RUNNING.md)). They may overwrite anything outside KEEP and LAUNCH, the core too; the core finds that out by its signatures and is brought back (from the REU or the disk, [XDOS.md](XDOS.md#to-settle)).
- **Aware** programs are the rule for now: they run on a plain C64 with nothing loaded, and are smaller or better with the core.
- **Native** programs are small because the system carries the rest. A shell refuses to run one without the core, or loads the core first.

**What the core is for** (2026-12-11): above all, **managing the REU**, so that programs share it: who has which blocks, named blocks, services kept there and brought into a window when called, programs kept there and started fast. Without an REU the core is little more than a **resident loader high in memory**, which the shells need (coming back after a program, LAUNCH, KEEP); the services stay in the programs.

**What the system can give programs** (each written once, as a module): what is resident and shared, so it is in memory once instead of in every program:

| Service | Now | Where it would live |
| --- | --- | --- |
| the shells' launcher, coming back | the launcher in LAUNCH, the nucleus | as now |
| the Ultimate's library, the REU's blocks | xdos64 (under the KERNAL, through the stub at $CE00) | as now |
| the sound driver and the interface's sounds | xdos64 (`SND_SMALL`); Sonido64, BALLS, PUZZLE carry their own | the core, the whole driver with instruments ([SOUND.md](SOUND.md)) |
| instrument libraries, note tables | – (MIDIPLAY loads `GM.IN64` itself) | the core keeps the library loaded, in the REU or under the KERNAL, for every sound app |
| the file chooser, a save dialog, a question | `chooser.inc` built into each program (2.6 KB of code, 3.3 KB of data) | first: two sizes ([GUI.md](GUI.md#choosing-a-file)): the small one (a name typed) in the program, the big one (the list) in the REU, brought in fast when called |
| the frame IRQ, input (keys, mouse, joystick) | each program its own | an include first, then the core ([NEEDS.md](NEEDS.md), 3 and 5) |
| the mouse pointer | `ports.inc` in each program | with the frame |
| the disk layer (commands, the error channel) | each program its own | an include, then the core ([NEEDS.md](NEEDS.md), 8) |
| settings: the theme, the drive, the turbo | build options | a settings file the core reads |
| the clipboard | – | the core, in the REU ([GUI.md](GUI.md#selections-and-the-clipboard)) |
| file types and apps: which program opens which document | Minibench's own small table, from `-APPS` and the apps' resource lines (`NAME.R64`) ([RESOURCES.md](RESOURCES.md#minibenchs-apps-table--apps)) | the core, a fuller table kept in the REU: up to date across resets (the REU keeps its contents), so no program reads `-APPS` again after one |
| assigns (`SYS:`, `=` lines of the `.APP` files) | – | the core only: for unaware programs the names they give OPEN, LOAD and SAVE have to be changed by hooking the KERNAL's vectors (IOPEN, ILOAD, ISAVE), which needs resident code; xdos64 hooks none of them yet (only READY's) |

**One source, two builds**: a service is written once and built either into the core (for native and aware programs) or into a program (an aware program's copy, used without the core), as the sound driver already is (`SND_IN_CODE` in BALLS, the core's in Minibench) and as MB64U carries the Ultimate library. A program calls it the same way in both (through `xcall`, [XDOS.md](XDOS.md)), so which copy answers is decided at the first call.

**The cost** is the core's memory: the nucleus and the CORE pages are small and shared; services go under the KERNAL ($E000-$FFFF, 8 KB, called through the stub) or into the REU (brought into a window when called). Without an REU, what does not fit stays in the programs: that is what aware programs are for.

### Memory models: where a program runs

Where a program sits while it runs is its **memory model**. Five are common on the C64, and each tells what the program leaves free and whether it stays:

| Model | Where | Starts with | Stays? | Examples |
| --- | --- | --- | --- | --- |
| **LOW** | the bottom of the TPA, at TXTTAB, wherever that is | RUN | no | BASIC programs; machine code that finds itself (relocatable: the `R` capability) |
| **LOW8** | the bottom of the TPA, fixed at $0801 (loaded at $0801, its SYS line pointing at a fixed address) | RUN | no | most machine code with a SYS line: Sonido64, Minibench, imon |
| **HIGH** | the top of the TPA, right below MEMSIZ | SYS | it can: by lowering MEMSIZ | Supermon, BASIC extensions, many cartridges' BASIC parts |
| **EDITOR** | $C000-$CBFF, outside the TPA | SYS 49152 | yes | the classic "$C000 program"; the editor's resident build (planned) |
| **CORE** | $CC00-$CFFF (and under the KERNAL) | the nucleus | yes | xdos64; the DOS wedge (in the same place) |

![The memory models: where a program runs](img/diagrams/sys_models.svg)

**Making itself resident by lowering MEMSIZ.** A HIGH program can stay: it moves MEMSIZ (and FRETOP, as BASIC's `NEW`/`CLR` does) down to its own start, so BASIC and everything after it see a smaller TPA and leave it alone. Supermon does this, and so do many BASIC extensions and cartridges. The rules that follow for us:

- **Nobody puts MEMSIZ back up** behind such a program's back: shells and the launcher take MEMSIZ as it is, and the TPA is always TXTTAB to MEMSIZ (`MEM_TPA_END` in sys.inc is only its usual end).
- **A program asks how much it has**, MEMSIZ - TXTTAB, instead of assuming 38 KB; one that needs more says so (a requirement), and the shell can refuse to run it (`NEEDS ... KB`).
- **The core could keep a list** of the residents below MEMSIZ (where each starts, its name), so INFO can show them and a shell can tell the user what took the memory. Not yet.

### Capabilities

A **capability** is something about the machine a program may use or must work around: a REU, a second SID, JiffyDOS, an Ultimate and its firmware's commands, what each drive can do. Each one is a yes or a no, so it is **one bit**, and a byte holds eight. A group of related capabilities is one byte: the whole picture fits in a few dozen bytes.

- **Found out once, by testing.** INFO already runs the real tests (the SIDs' registers, the VDC, the REU, JiffyDOS in the KERNAL, the Ultimate's commands and what they answer, each drive's reply to `UI`). It turns what it finds into the capability bytes. A program that needs one capability and finds none known can test that one itself, the same way.
- **Kept in the core.** The bytes live at a fixed place in the nucleus, so they outlive the programs that come and go in the TPA. A byte saying which groups have been tested comes first: a clear bit there means "not known yet", not "no".
- **Asked quickly.** A program reads a byte and masks it: `lda CAP_MACH` / `and #CM_REU` / `beq @none`; several at once with `and #(A|B)` / `cmp #(A|B)`. No commands to drives, no waiting. The names and bits go in `common/caps.inc`.

The groups, as proposed (one byte each):

| Byte | Bits |
| --- | --- |
| `CAP_KNOWN` | which of the groups below have been tested |
| `CAP_MACH`, the machine | PAL, NTSC (one of the two: the video standard), C128 (in C64 mode), REU, second SID, VDC, JiffyDOS KERNAL, an Ultimate (command interface) |
| `CAP_ULT`, the Ultimate's firmware | a U64 (not a cartridge), the DOS target, the software IEC drive on, GET_FATNAME (firmware 3.15 and later), the IEC drive's own `CD` into folders and images (the newest firmware, as sd2iec), emulated drive A on, drive B on, the turbo registers on (`$D031`, *Turbo Control* in its menu: the speed can be set), network |
| `CAP_INPUT`, input and display | a 1351 mouse (port 1, proportional), a joystick in port 2, one in port 1, paddles, a light pen, 80 columns (the VDC, on a C128), the C128's extra keys, a keyboard that is there (not a game console setup) |
| `CAP_PREFS`, the user's settings | the joystick's port: 1 or 2 (a bit: port 1, swapped), the mouse's port, keys only (joystick and mouse ignored), left-handed mouse (buttons swapped) |
| `CAP_DRV`+8 … +30, one per drive | there, JiffyDOS, folders (`CD`, `←`), partitions, images taken as folders (`CD:image.d64`), the Ultimate's software IEC drive, an Ultimate emulated drive (images mount on it), a 1571 or 1581 (burst, double-sided) |

**How a drive or device handles things** is capabilities too, so programs need not know drive models: which commands it takes and how it answers. For a drive: `CD:NAME` and `CD←` (or only `CD:←`, or `CD:_`), `//` for the root, an absolute path, partitions (`CP`), long names, how it lists names (the Ultimate's IEC drive shows `NAME.PRG` as `NAME`), images as folders, `UI` and `UJ` resets without hanging, `M-R`/`M-W` and drive code (a real 1541 does; sd2iec and the Ultimate's IEC drive do not), JiffyDOS and burst transfers, a NUL in a name, **save with replace (`@0:`) safe** (the user, 2026-12-12: it is a drive's capability, not a rule for all; early 1541 DOS can damage a disk with it, later 1541 ROMs, the 1571/1581, sd2iec and the Ultimate are believed safe; ISHOWSPEED tests it on its own file, [SPEED.md](SPEED.md)): a program saving over a file uses `@0:` where the bit is set and scratch-then-write elsewhere. For other devices the same way: a printer's character set, a modem's speeds. These take a second byte per drive (`CAP_DRV2`), filled by the same tests INFO runs (the `UI` answer names the drive; a command it refuses tells the rest).

So the old and the new Ultimate firmware are told apart by two bits, and Minibench's choice between drive U and browsing the IEC drive like sd2iec becomes `lda CAP_ULT` / `and #CU_IECDIRS`. In the nucleus's page the launcher ends at $CFD6; xdos64's version is at $CFDB-$CFDE (4 characters), and the bytes are at $CFDF-$CFF9 (`CAP_REU`, `CAP_KNOWN`, `CAP_MACH`, `CAP_ULT`, 23 drives). **Now (xdos64 0.03):** xdos64 runs the machine's quick tests at its start (`common/detect.inc`, shared with INFO, in the part of xdos64 that is not kept) and fills `CAP_MACH`: PAL or NTSC, C128, REU, JiffyDOS, an Ultimate's command interface (a second SID and the VDC are not tested there yet, so their bits stay 0); `CAP_REU` ($CFDF) holds the REU's last 64 KB bank, so its size is (`CAP_REU` + 1) × 64 KB; `CAP_KNOWN` says `CK_MACH`. The names are in `common/caps.inc`. Still to settle: saving them in a file so a cold start can load them instead of testing again. **Without the core**, a program gets the same bits from `sys_init` (`common/app.inc`): `app_caps` in `CAP_MACH`'s layout, xdos64's when its nucleus is there and has tested the machine (`CAP_KNOWN` has `CK_MACH`), else its own quick tests: PAL or NTSC always, the C128, JiffyDOS and a REU with `APP_DETECT` (`common/detect.inc`), a second SID with `APP_SID2` (`common/sidfind.inc`); `app_known` the bits tested. So a program tests `app_caps` and need not care where the bits came from. `sys_init` also checks the program's `!` letters against them (below, The letters): a need that is tested and missing stops the program before it starts, with `NEEDS A REU`.

**Capabilities and requirements.** Two kinds of bits, written the same way:

- A **capability** is what something has, can do, or promises: the machine has a REU; a drive takes `CD`; a program runs on NTSC, or ends back in the shell.
- A **requirement** is what something needs from the other side: a program needs a REU, a mouse, 80 columns, or EDITOR free.

The machine, its devices and the user's settings have capabilities. **Programs have both**, and so do the resident parts (the editor's resident build, xdos64, output redirection): they offer something and they need something. A program fits when each side has what the other requires. To make that one test, **a requirement byte has the bit layout of the capability byte it is checked against**, so what is missing is the requirements without the capabilities:

    lda CAP_MACH        ; what the machine has
    eor #$FF
    and PR_MACH         ; what the program needs, and the machine has not
    bne @missing        ; the bits set say which

![Capabilities against requirements: one AND](img/diagrams/sys_caps.svg)


The **video standard** is the one where both sides have a set, not a single yes: the machine is PAL or NTSC (one of two bits in `CAP_MACH`), and a program runs on PAL, on NTSC, or on both (the same two bits in the program's `PC_MACH`: Sonido64 sets both, since it skips every sixth frame on NTSC; a game timed for PAL sets PAL alone). It fits when the two share a bit: `lda CAP_MACH` / `and PC_MACH` / `and #(CM_PAL|CM_NTSC)` / `beq @wrong`.

A program's bytes:

| Byte | Kind | Bits |
| --- | --- | --- |
| `PC_MACH` | capability | runs on PAL, runs on NTSC (both: either), runs on a C128 in C64 mode, runs on an Ultimate (its cartridge and I/O 2 there), runs correctly in turbo mode (below) |
| `PR_MACH` | requirement (as `CAP_MACH`) | a REU, a second SID, the VDC, JiffyDOS, an Ultimate's command interface, a C128 |
| `PR_INPUT` | requirement (as `CAP_INPUT`) | a mouse, a joystick, 80 columns, a keyboard |
| `PR_MEM` | requirement: the memory it writes, so needs free | one bit per named area (Named areas, above): TPA (all programs), EDITOR, CORE, NUCLEUS, LAUNCH, UNDERBASIC, UNDERKERNAL, and the REU |
| `PC_BEHAVE` | capability: what it promises | ends back in BASIC or the shell (does not reset or hang the machine), leaves the IRQ and NMI vectors as it found them, keeps the KERNAL's I/O usable (no fast loader of its own, no CLRCHN behind a redirection), leaves the drives alone (no resets, no drive code), takes arguments from the shell, knows the core (uses it, does not overwrite it), reads the joystick where it is expected: port 2, or the port `CAP_PREFS` names (a program that wants it in port 1 misbehaves), **relocatable**: runs from any TXTTAB, loaded with `LOAD"NAME",8` wherever BASIC's program starts (BASIC programs without machine code; machine code that finds its own address, as Supermon64 does) |
| `PC_UI` | capability: its user interface | text only (it prints through CHROUT and reads through GETIN: its output can be redirected, it runs in imon as well as anywhere), full-screen text (it writes the screen itself), graphical (its own font, sprites, raster interrupts: Minibench, Sonido64), can be used with the keyboard alone (every action has a key), can be used with a joystick alone (no keyboard: a console-like setup, a cabinet), works in lower case |

Memory is checked against what is resident now, not against a capability: `lda PR_MEM` / `and RES_MEM` / `bne @conflict`. The shell can warn, refuse, or (later) save the part that would be lost and bring it back from disk or an REU when the program ends. The resident parts declare theirs the same way: the editor's resident build uses EDITOR, xdos64 CORE, NUCLEUS and UNDERKERNAL. And their requirements are checked against the program's capabilities: output redirection requires `PC_BEHAVE`'s "keeps the KERNAL's I/O usable" and `PC_UI`'s "text only"; the nucleus requires "ends back in BASIC or the shell".

**Settings are bits in the same place.** Not everything is found by testing: which port the joystick is in is the user's choice, and many games and programs fix it (most read port 2, some port 1). `CAP_PREFS` holds it: one bit, joystick in port 1 (swapped) or 2. A program that follows it (`PC_BEHAVE`: reads the joystick where it is expected) reads `lda CAP_PREFS` / `and #CP_JOY1` and picks the CIA register once at the start: $DC00 for port 2, $DC01 for port 1. Our programs read both ports now (`common/ports.inc`: port 2, and port 1 until a mouse is seen); with the setting they read the one the user named, and a mouse in port 1 never looks like a joystick. The setting is made in a small settings command (or Minibench), kept in the core, and saved with the other settings in a file so it outlives a cold start.

**Written as letters**, one a bit, where people read and write them (the programs list, INFO's report): `+PNEAJKG` capabilities, `!R` requirements, `#TB` memory written (below).

#### The letters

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
| H | runs correctly in turbo mode (a CPU faster than 1 MHz: a U64's turbo; later a C128's 2 MHz, a SuperCPU) |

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
| Sonido64 | `PNCEIDAJGK`: PAL and NTSC, ends in the shell, IRQ put back, drives alone, takes a file name, joystick, graphical (own font, sprites, raster IRQ), keyboard alone | | `TB`: its data runs into the RAM under BASIC ($A000) |
| Minibench (all builds) | `PNCEIDXJGKS`: knows the core, joystick alone too (up, down, fire) | | `TKLR`: KEEP and LAUNCH (a shell), the REU (itself kept there, through the core) |
| txed64 | `PNCEIDAFKL`: full-screen text, works in lower case | | `TE`: its variables, buffers and tables at $C000-$C613 |
| imon | `PNCEIODATKL`: text only (CHROUT and GETIN), its output redirectable | | `TKL` |
| amon | `PNCEIODAXTKL` | | `TKLCNHR`: with an REU, the REU part of xdos64 it carries (CORE, NUCLEUS, UNDERKERNAL, the REU) |
| CHOOSE | `PNCEIDAFK` | | `T` |
| INFO | `PNCEIOAXTK`: not D, `/D` resets the drives | | `T` |
| CLOCK | `PNCEIDGK`: sprites (the analog face, the mouse's pointer) | | `T` |
| BOXES | `PNCEIDGK`: the mouse's pointer | | `T` |
| UILAB | `PNCEIDGK`: the mouse's pointer | | `T` |
| PLANETS | `PNCEIDGK`: sprites (the planets, the mouse's pointer) | | `T` |
| XDOS64 | `PNCEIODAXT`: `REU:` as an argument | | `TCNHR` |

**Turbo (`H`)**: the program does the same at any CPU speed. It times what it does by the raster, the jiffy clock, the CIAs' timers or the TOD clock, never by counting loops; its music and sounds play from an interrupt, not from the main loop; nothing in it is cycle-exact (a raster split timed by NOPs, a sprite multiplexer, a fast loader, a timing loop for the drives). A program only faster at a task is still `H` (BOXES draws more boxes a second); one that comes out wrong is not (a game twice as fast, a delay too short to see, a loader that fails).

What the shell does with it: on a machine with a turbo (`CAP_ULT`: the U64's turbo registers on), a program without `H` is run at 1 MHz and the speed put back when it comes back to the shell; with `H` it may run fast. A program with no letters (most old ones) has no `H`, so it gets 1 MHz: the safe side. **Minibench does this since 0.54** with its TURBO set to AUTO, the default ([MINIBENCH.md](MINIBENCH.md#turbo-a-u64): OFF and ON are the user's own and win); it reads the letters from the program's first block just before running it. imon, amon and CHECKLIST's run lines do not choose yet: they run a program at the speed they are at.

#### Turbo (H): which programs

Decided 2026-12-12 from the code (the user: "mark appropriate programs (all?) as turbo compatible"); not yet tried one by one on the U64. **How the U64's turbo works** (its documentation, *Turbo mode settings*): the CPU runs at up to 48 MHz and its accesses to the machine's own chips, the VIC, the SID and the CIAs, are not slowed down (only the cartridge port's bus, and SIDs in the sockets, go at 1 MHz); the CIAs' timers and the TOD clock still count at 1 MHz and 50/60 Hz, the VIC still draws 50 or 60 frames a second. So a loop that waits for a raster line, a frame, a timer or the jiffy clock lasts as long, and a loop that counts instructions is 48 times shorter. **The IEC bus at 48 MHz** (the KERNAL's serial routines, JiffyDOS, real drives) is not described there: uncertain. The user has run programs with TURBO on since Minibench 0.33, and the one fault seen was a directory read through OPEN and CHRIN in imon (fixed 2026-12-10 by reading the bus with ACPTR); the drives' I/O at full speed is still to be tried on purpose (TO TEST).

| Program | `H` | Why |
| --- | --- | --- |
| Minibench | yes | waits by the raster and the frame; its TURBO itself measured by the raster |
| txed64 | yes | text; the frame IRQ (the cursor, the scroll bars' repeat) |
| imon, amon | yes | text; the directory read with ACPTR (above) |
| CHOOSE | yes | the mouse's POT lines waited for by raster lines (2026-12-11), not a counted loop |
| CLOCK | yes | the CIA's TOD clock, the Ultimate's time |
| BOXES | yes | only faster (more boxes a second) |
| PLANETS | yes | the time from the Ultimate or the TOD clock; one frame a step |
| LISSAJOUS, BALLS, KEYS | yes | one step a frame, waited for by the raster; BALLS's sounds from the frame |
| PUZZLE | yes | its colour split waits for raster lines (`set_bg`), not cycles; the sounds from the frame |
| CHECKLIST | yes | text, the frame IRQ (it runs its items at the speed it is at) |
| XDOS64 | yes | its tests time by the raster; what it leaves resident runs from the IRQ |
| Sonido64 | **no** | `detect_sid` tells a 6581 from an 8580 by reading voice 3 four NOPs (12 cycles) after a write: at 48 MHz the model shown would be wrong |
| MIDIPLAY, KLANG | **no** | the second SID is found by `sidfind.inc`: `sid_mirror` reads `$D41B` eight times in a counted loop and `sid_model` reads 4 NOPs after a write; at 48 MHz a second SID would be taken for a mirror (or a wrong model), so one SID only. The music itself is fine (the raster IRQ) |
| INFO | **no** | the same SID tests: its SIDS lines would be wrong |
| UILAB | **no** | the screen drag's split (`cmds/uidrag.inc`): stores timed by NOPs (`DG_PAD` cycles) after a raster line, to land in the border |
| ISHOWSPEED | **no** | it measures the disk as a stock C64 does: its CPU copy and the byte-by-byte tests would measure the turbo CPU, and its `cycles` would no longer be the CPU's (the CIA timers it times with run at 1 MHz anyway, so the times as such would be true) |
| FBLINE, HELLO, OOPS, TBUF | no letters | tools and tests: 1 MHz |

To make a **no** a yes: time the SID tests by raster lines or a CIA timer instead of counted reads (`sidfind.inc`, Sonido64's `detect_sid`): MIDIPLAY, KLANG, INFO and Sonido64 would then be `H`. Also counted, but long enough to matter less: the Ultimate's command interface waits up to 65536 loops for an answer (`uci_wait` in `common/uci.inc`: about a second at 1 MHz, 1/50 s at 48 MHz), so a slow command (a mount) could time out in turbo; it should be timed by the raster too.

**Joystick alone (`S`)**: only Minibench (up, down and fire: choose and run; the drives and the rest need keys or the mouse). The joystick can stand for the keys or for the mouse's pointer ([GUI.md](GUI.md), Input: `joy_keys`, `joy_pointer` in `common/ports.inc`); `S` says the program works with a joystick alone either way, its docs say which (UILAB has both: `J` switches). The others need the keyboard or the mouse; there is no letter for "the mouse alone" yet (`K` and `S` are the keyboard's and the joystick's). None needs anything (`!`): the mouse, an REU, an Ultimate are used when there, not required. `C` (a C128 in C64 mode) is set for all: none does anything a C128 minds, but only Minibench has been seen running on one (VICE's x128, booting the disk). Programs may read both joystick ports now, so `J` means "a joystick works", until `CAP_PREFS` is followed. A program without them gets **defaults for what most programs do**, and the worst case only where a wrong guess does harm:

- `PR_MEM`: every bit set: it may write anywhere, so the core is warned about first.
- `PR_MACH`, `PR_INPUT`: nothing required: most programs need no REU and no mouse.
- `PC_MACH`: PAL and NTSC both set: run it, as now (a game timed for the other standard runs, too fast or too slow).
- `PC_BEHAVE`: nothing promised, except the joystick: most programs read port 2, so that bit is set.
- `PC_UI`: nothing promised (not known to be text only, so no redirection).
- Relocatable: set for a program that is BASIC alone (no `SYS` in it, which the shell sees in its first block), else not.

**Relocatable programs** let a shell move BASIC's start: with TXTTAB raised (to $1001, say), $0801-$0FFF is free for something resident (a small part of the core, a buffer, the editor's text kept while a program runs), and a relocatable program loaded at the new TXTTAB runs as before. A program that is not relocatable is loaded at $0801 as now, and what was below its end is lost, or saved first (`PR_MEM`). So old programs and games still run, but they never overwrite the core without a warning.

### More memory (later)

Our programs use the TPA; xdos64 also uses the core ($CC00-$CFFF), the RAM under the KERNAL and the REU ([XDOS.md](XDOS.md)); $C000-$CBFF is planned for the editor's resident build. What each place is good for:

- **The RAM under the ROMs and I/O**: $A000-$BFFF (under BASIC), $D000-$DFFF (under the I/O chips and the character ROM), $E000-$FFFF (under the KERNAL), 20 KB. Reached by switching the ROMs out (R6510, $01) with interrupts off or handled, and back before calling the ROM. It survives BASIC running a program.
- **An REU** (RAM Expansion Unit, 128 KB to 16 MB; also on the Ultimate): copied to and from by DMA through its registers at $DF00. Found by writing and reading back its registers; much room for undo, a clipboard, several texts.
  **What is kept there now**, each a named block in xdos64's `XDOS` partition (its first pages and the EBR at the REU's last page: [XDOS.md](XDOS.md#the-reu)); a program asks xdos64 for a block by name (`rx_put`, `rx_get`) and never picks REU addresses itself (the one exception, the slides' 16 pages for 400 ms, `common/fx.inc`, borrows them after XDOS's next free page):

  | Block | Pages | C64 address | What |
  | --- | --- | --- | --- |
  | `//:MB64`, `//:MB64U`, `//:MB64M` | about 60 each | $0801 up (as loaded) | the shell, brought back when a program ends ([MINIBENCH.md](MINIBENCH.md)) |
  | `MB64.STATE` | 1 | $9F00-$9FFF (fixed: a block comes back to where it was kept) | Minibench's place: the drive, the path, the fake folder, the chosen file by name, the scroll, the view, TURBO, the disk's name and ID; a mark (`MBS`, version 1) and a sum ([MINIBENCH.md](MINIBENCH.md#coming-back-to-the-same-place), `mb/persist.inc`). Its REU address is given by xdos64 the first time (the next free page of `XDOS`) and stays the same after; the EBR's block table says where |

  The REU keeps its contents through a reset (not a power-off), and so does the EBR's table: what is kept is found again after a reset. Minibench's $9D00-$9FFF (the block, and `MB64.CFG`'s text with `MB_CFG_TEXT`) is free RAM only while Minibench runs.
- **On disk**: data that should last, such as the editor's clipboard, saved as a file on the current drive, so it is still there next time.

## Starting and quitting

How programs are started by a shell, come back to it, and what they must keep and give back: [SHELL.md](SHELL.md) (and [RUNNING.md](RUNNING.md) for Minibench's launcher in detail). The keeping and giving back is shared code, `common/app.inc` (`sys_init`, `sys_quit`, `sys_back`): [SHELL.md](SHELL.md#what-a-program-gives-back-commonappinc).

## Interrupts and timing

- One raster IRQ per frame, below the text (line 250), which does the program's per-frame work and then goes on to the KERNAL's IRQ (`KEY`, $EA31: the clock, the keyboard, the cursor).
- Work that must run 50 times a second (Sonido64's sound driver) skips every sixth frame on NTSC (60 Hz).
- PAL or NTSC is found at start (the highest raster line) and shown where it matters.

## The machine

- PAL or NTSC (above); the SID model where it matters (Sonido64: 6581 or 8580).
- An Ultimate's command interface (Ultimate 64, 1541 Ultimate II): $DF1D reads $C9 when it is enabled; the control target's GET_HWINFO names the product. `common/uci.inc` sends commands and reads the answers, with time-outs, so a missing or silent interface never hangs the program. Shown as `C64`, `64U`, `U2`, `ULT`.

## Files and drives

**The drive.** The one the program was loaded from (FA, $BA; 8 if lower), and the user can change it (Minibench's buttons 8-11).

**The error channel.** After every command, open, load and save, read channel 15. Anything but `00` is shown on the status line as the drive gives it (`62,FILE NOT FOUND,00,00`). After a failed load too: it stops the drive's LED flashing. Call CLALL before reading it (a CLOSE to a missing drive leaves its file open in the KERNAL's table). No drive: `NO DRIVE 9`.

**File names.** At most 16 characters; `" * , : = ? @` are refused (they mean something to the drive). Typed as in [GUI.md](GUI.md).

**File types and extensions.**

| Type | What | Extension |
| --- | --- | --- |
| PRG | binaries: programs, commands, applications, as usual | `.c64` preferred for C64 binaries (so a C128 one can be `.c128`); none for programs that must keep a plain name |
| SEQ | data files: text, exports, lists | as the format asks (`.txt`, `.s`, ...) |
| USR | user files: what the user makes and saves (a document, a table of effects) | by the program; **the default type for files a user saves** |

**No extension is added** to what the user types, as a rule: a text gets `.txt` (or any other) only when the user types it. Where a program's own data files should be told apart, the program adds its **extension** to a name typed without a dot: Sonido64's tables are `.SN64` (`.SON64` before V0.26; `GAME` is saved and loaded as `GAME.SN64`, a name with a dot is taken as typed, and a load that finds no `.SN64` file tries the bare name, so tables saved before still load; an old `NAME.SON64` loads by its whole name). Sonido64's export suggests `.S` (the file is assembler source).

**Extensions decide the type, and the type the application.** Ultimately a file's extension (with its CBM type) says what kind of file it is, and so which programs can open it: a shell asked to open a file looks its extension up and runs that program with the file's name as the argument (SHELL.md, Arguments). The table, to grow:

| Extension | CBM type | What | Opened with |
| --- | --- | --- | --- |
| `.C64`, none | PRG | a program | itself (run) |
| `.SN64` (`.SON64` before) | USR | a Sonido64 table | SONIDO64 (Minibench's RETURN: `SONIDO64 "NAME",U`) |
| `.S` | SEQ | assembler source (Sonido64's export) | TXED64 |
| `.TXT`, none | USR, SEQ | text (the manual on the disk: `MANUAL.TXT` …) | TXED64 |
| `.D64`, `.D71`, `.D81`, `.DNP` | (on sd2iec, the Ultimate) | a disk image | gone into, or mounted |

Where it lives (a file on the boot disk, or built into the shells) and how a program gets the name it was asked to open (its first argument) are to settle; Minibench's RETURN on a non-program would then open it.

A USR file must be opened by its type (`NAME,U`); a load that does not know the type opens the name as it is first, then with `,U` when the drive answers 64, FILE TYPE MISMATCH (Sonido64 does this).

A shell can then tell what matters: Minibench (and the file chooser) may hide files that are not important by type and extension (to settle: which, and a key to show them all). Sonido64's tables are USR files from V0.23 (PRG before, and those still load), named `.SON64` from V0.25, `.SN64` from V0.26. Program names stay as they are for now (`MB64`, `SONIDO64`).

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
- **Results to the developers**: `common/usave.inc` writes a file into the Ultimate's own file system, `/SD/RUN64/RESULTS/NAME-nnn.EXT` (a new number each time, the folders made), through the command interface's DOS target 2; `tools/u64get.py` (`make u64get`, `make u64watch`) fetches it by FTP into build/results/. CHECKLIST's SEND uses it ([CHECKLIST.md](CHECKLIST.md#send-the-results-to-the-developers-without-copying-the-disk)).
- A file name with a path, `//:NAME`, loads from the root without changing the current directory (sd2iec, CMD; a 1541 ignores the path).

**The directory listing.** Read through a channel opened on `$` and parsed: a header (disk name, ID), one entry per file (blocks, name, type, flags), the blocks free. Minibench keeps up to 144 entries. It costs memory (23 bytes per entry, 3.3 KB for 144, and the code), so in other programs it is a build-time option: see the file chooser in [GUI.md](GUI.md).

## The keyboard

- Keys through GETIN (the KERNAL's buffer and repeat).
- With C= held, GETIN gives the key's PETSCII graphic (C= + Q is $AB): the C= commands of [GUI.md](GUI.md) are recognised by those codes.
- Before going back to BASIC or another program: wait for the keys to be let go and empty the buffer.

## Versions and builds

- Each program has a `version.inc`; the version is in the title bar and goes up with every build.
- `make` builds everything (after `syscheck`); `make prebuilt` keeps `prebuilt/sonido64.prg` current; the disk image (`build/sonido64.d81`, and the same as `build/sonido64.d64`: the one disk with everything) is built, not kept in the repository.
- Tests run in VICE (`tools/vicetest.py`: keys, memory, screen text and pictures). Hardware VICE does not have (the Ultimate's command interface) is tried in a small 6502 interpreter with a stand-in for the device.
