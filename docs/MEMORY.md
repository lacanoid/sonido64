# Memory

Where our programs live in the C64's memory, and what they may use: the map, the zero page, the named areas, kinds of programs and memory models, more memory (the RAM under the ROMs, the REU, the disk). Part of the [system abstractions](SYS.md).

What is left in each area and program, and where to win more: [ROOM.md](ROOM.md).


| Where | Who |
| --- | --- |
| $02-$8F | BASIC's zero page: a program may use it, but saves it at start and gives it back on quitting |
| $0100-$010B | BASIC's number output (and the bottom of the 6502 stack) |
| $010C-$010F | `ARG_MASK`: the switches CLI leaves for the program it runs ([SHELL.md](SHELL.md#arguments)); read it first: BASIC printing a number with an exponent (FOUT, [ROM.md](ROM.md)) writes up to $010F |
| $0110-$013E | **KEEP**: free to BASIC and the KERNAL (without tape), and kept through a reset: the shells' data ([SHELL.md](SHELL.md)), its last 9 bytes ($0136-$013E, `KEEP_TINY`) the system's tiny preferences ([PREFERENCES.md](PREFERENCES.md#the-map)); leave alone (read the preferences) |
| $013F-$01FF | the stack (BASIC never lets it below $013F) |
| $0200-$0258 | BASIC's input buffer: the command line ([SHELL.md](SHELL.md), Arguments) |
| $02A7-$02FF | <a id="page-2"></a>**Page 2's free bytes** (`MEM_P2FREE`, unused by the KERNAL and BASIC): $02A7-$02AA vicetest's fake ports (tests only); $02AB-$02BC SCREEN's stub while parked (`P2_STUB`, to $02BF), or SCREEN MOUSE's trampoline ($02AB-$02BD, never both); $02C0-$02FF the pointer's picture, sprite block 11 (`P2_SPRITE`: txed64, SCREEN, ALJABR64; a sprite of FORTH's LANDER). Nothing else: a new user gets bytes here and an assert ([CONSOLE.md](CONSOLE.md)) |
| $0334-$03ED | **LAUNCH**: the shells' launcher (8 unused bytes and the tape buffer): leave alone |
| $03EE-$03FB | **HOME**: run64's folder on a big drive ([INSTALL.md](INSTALL.md#home-as-built-084)); on a disk image Bench's TURBO stub ($03EE-$03FF, while a program is loaded): leave alone |
| TXTTAB - MEMSIZ ($0801-$9FFF) | the **TPA** (below) |
| $C000-$CBFF | **EDITOR**: free RAM, not used by BASIC, 3 KB: a resident program: [CEDIT](CEDIT.md) at $C000-$C7FF (2 KB, the DRIVERS left free; its hooks $0302-$0309); lent to FBLINE ($C100-$CBFF, [FEEDBACK.md](FEEDBACK.md)) while feedback is typed, what was there kept under the I/O ($D000-$DAFF); MIDIPLAY: its visualizers' overlay at $C200-$CB72 ([MIDI.md](MIDI.md)); FORTRAN: its REAL numbers, $C000-$CBC5 ([FORTRAN.md](languages/FORTRAN.md#how)) |
| $CC00-$CEFF | **CORE**: the rest of the core, resident: 3 pages (below); xdos64 keeps the built-in driver's header ($CC00-$CC04, DRIVER4), the exchange area ($CC06-$CDD9) and the stub ($CDFE-$CEFF) there |
| $CF00-$CFFF | **NUCLEUS**: the core's last page: xdos64 puts the launcher there |
| $DD00-$DDFF | under the I/O: **the clipboard's RAM clip** (`MEM_CLIP`, [CLIPBOARD.md](CLIPBOARD.md)), a page: a reset keeps it, power-off loses it |
| $DFA7-$DFFF | under the I/O: CLI's batch state (`MEM_BATKEEP`, [COMMANDS.md](COMMANDS.md#batch-files)); the rest of the RAM under the I/O: SCREEN's bitmap part, UILAB's bank 3, FBLINE's keep ($D000-$DAFF while the feedback line is open); MIDIPLAY parks its overlay at $D000 while its chooser runs; FORTRAN keeps COMPLEX and HELP's text at $D000-$DCFC ([FORTRAN.md](languages/FORTRAN.md#how)) |

## Free zero page

Asked for in [NEEDS.md](NEEDS.md) (4). The free blocks, largest first, and when each is free. The labels are Commodore's own, from the BASIC and KERNAL sources (the names the ROM listings and *Mapping the Commodore 64* use; the ones we use in the code are in `common/rom.inc` and `sys.inc`). The KERNAL's and BASIC's use is from the standard C64 memory maps; JiffyDOS and the Ultimate's firmware are not checked for their own use of the tape and RS-232 bytes.

| Block | Bytes | Labels | Free when | Who of ours uses it |
| --- | ---: | --- | --- | --- |
| $03-$8F | 141 | BASIC's: ADRAY1 ... RNDX (the full map below) | BASIC is not running: saved at the program's start and given back on quitting (the rule above); a program that calls BASIC's ROM, or is SYSed from a BASIC program that goes on, must leave it | COUNT $0B: the shells leave the arguments' place in BUF there for the program they run ([SHELL.md](SHELL.md#arguments)), so a program reads it before using the byte; the chooser $22-$29 (lent), the pop-up menu $57-$5C, txed64 $57-$5A, KLING $22-$31; the sound driver $1E-$1F, from its interrupt, wherever it runs |
| $A5-$AB | 7 | CNTDN, BUFPT, INBIT, BITCI, RINONE, RIDATA, RIPRTY | no tape and no RS-232 in use (tape sync and buffer pointer, RS-232 input bits) | – |
| $B0-$B6 | 7 | CMP0 (2), TAPE1 (2), BITTS, NXTBIT, RODATA | no tape and no RS-232 (tape timing, the tape buffer's address, RS-232 output bits) | – |
| $FB-$FE | 4 | FREKZP | always: free for programs (the KERNAL and BASIC never touch it) | txed64, CHECKLIST, KLANG, MIDIPLAY (`ZP2`) and others: taken by whichever program runs |
| $F7-$FA | 4 | RIBUF (2), ROBUF (2) | no RS-232 channel open (its two buffers' addresses, set by OPEN) | CALC, REGEX, KICK64 |
| $BD-$BF | 3 | ROPRTY, FSBLK, MYCH | no tape and no RS-232 (parity, block count, tape scratch) | – |
| $9B-$9C | 2 | PRTY, DPSW | no tape (parity, the byte-received flag) | – |
| $9E-$9F | 2 | PTR1, PTR2 | no tape (the pass's error log) | – |
| $02 | 1 | – | always: unused by the ROMs | – |
| $92 | 1 | SVXT | no tape (timing) | – |
| $96 | 1 | SYNO | no tape (sync) | – |
| $FF | 1 | BASZPT | BASIC is not turning a number into text | – |

**Not free**, though often taken to be: $C0 CAS1 (the tape motor's flag, read by the KERNAL's interrupt every jiffy), $A3-$A4 R2D2, BSOUR1 (the serial bus's bit count and EOI: every disk access), $97 XSAV (the keyboard and CHRIN's scratch).

So with the KERNAL in use and BASIC's page lent, a program has the 141 bytes of $03-$8F, $02 and $FB-$FE: 146; without tape and RS-232, 28 more.

### The zero page we deal with

Only the bytes our programs use or may use: the free ones (**A** always, **B** when BASIC is lent, **T** without tape and RS-232) and the system's bytes our code reads or writes (by its name in `common/rom.inc` and `sys.inc`).

| Address | Label | What | Free | Ours |
| --- | --- | --- | :---: | --- |
| $01 | R6510 | the processor port: the ROMs in or out | | banking: the RAM under BASIC and the KERNAL (xdos64, txed64, the chooser under BASIC) |
| $02 | – | unused by the ROMs | A | – |
| $03-$0A | ADRAY1 ... VERCK | BASIC's | B | – |
| $0B | COUNT | an index into the input buffer | B | where a program's arguments start in BUF, set by the shell that runs it (read it first) |
| $0C-$1D | DIMFLG ... TEMPST | BASIC's | B | – |
| $1E-$1F | TEMPST | BASIC's temporary strings | B | the sound driver (`sfx_x`), from its interrupt |
| $20-$21 | TEMPST | BASIC's temporary strings | B | – |
| $22-$29 | INDEX, RESHO | BASIC's temporary pointers | B | the chooser's four pointers (lent by each app), most programs' `ZP`; KLING $22-$31 |
| $2A | RESHO | BASIC's | B | (KLING) |
| $2B-$2C | TXTTAB | the start of the BASIC program | B | the launcher, txed64 (the text), the shells (the TPA's start) |
| $2D-$2E | VARTAB | the start of the variables | B | the launcher, txed64 (the text's end) |
| $2F-$30 | ARYTAB | the start of the arrays | B | set with VARTAB (txed64, the launcher) |
| $31-$32 | STREND | the end of the arrays | B | as ARYTAB |
| $33-$34 | FRETOP | the bottom of the strings | B | txed64's C= + R (lowered with MEMSIZ) |
| $35-$36 | FRESPC | BASIC's newest string | B | – |
| $37-$38 | MEMSIZ | the top of BASIC's memory | B | txed64's C= + R: the editor's start while it runs |
| $39-$56 | CURLIN ... JMPER | BASIC's | B | – |
| $57-$60 | TEMPF1, TEMPF2 | BASIC's floating point scratch | B | the pop-up menu $57-$5C (`ZPX`), txed64 $57-$5A |
| $61-$72 | FAC1 ... FBUFPT | BASIC's floating point | B | – (BITS $68 must stay 0: FADD, and all built on it, LINPRT too, shift it in; [ROM.md](ROM.md)) |
| $73-$8A | CHRGET (TXTPTR $7A-$7B) | the routine that reads BASIC's next character | B | TXTPTR: txed64's C= + R (where an error was) |
| $8B-$8F | RNDX | RND's seed | B | – |
| $90 | STATUS | the I/O status (ST) | | every disk routine (READST) |
| $91 | STKEY | RUN/STOP | | RUN/STOP tests |
| $92 | SVXT | tape timing | T | – |
| $96 | SYNO | tape sync | T | – |
| $9A | DFLTO | the output device | | (the shells) |
| $9B-$9C | PRTY, DPSW | tape | T | – |
| $9D | MSGFLG | the KERNAL's messages | | the shells (LOAD's messages off) |
| $9E-$9F | PTR1, PTR2 | tape | T | – |
| $A0-$A2 | TIME | the jiffy clock | | ALARM CLOCK, timeouts, ISHOWSPEED |
| $A5-$AB | CNTDN ... RIPRTY | tape, RS-232 in | T | – |
| $B0-$B1 | CMP0 | tape timing | T | – |
| $B2-$B3 | TAPE1 | the tape buffer's address | T | (the launcher's place, the tape buffer) |
| $B4-$B6 | BITTS, NXTBIT, RODATA | RS-232 out | T | – |
| $BA | FA | the device last used | | the drive a program was loaded from: every program |
| $BD-$BF | ROPRTY, FSBLK, MYCH | tape, RS-232 | T | – |
| $C6 | NDX | keys in the buffer | | the keyboard buffer: typeahead, the launcher, every key loop |
| $C7 | RVS | reverse on | | (printing) |
| $CC | BLNSW | the cursor's blink off | | the cursor off in every full-screen program |
| $CF | BLNON | the cursor shown now | | as BLNSW |
| $D4 | QTSW | in quotes | | (printing control codes) |
| $D8 | INSRT | inserts pending | | (printing control codes) |
| $F7-$FA | RIBUF, ROBUF | RS-232 buffers' addresses | T | CALC, REGEX, KICK64 |
| $FB-$FE | FREKZP | free for programs | A | `ZP2` in txed64, CHECKLIST, KLANG, MIDIPLAY and others |
| $FF | BASZPT | BASIC: a number turned into text | B | – |

## Named areas

The areas have names, so the docs, the code and the capability bits can say which one they mean. In the source the names are constants in `common/sys.inc` (start and end, `MEM_` before the name: `MEM_EDITOR`, `MEM_EDITOR_END`), and each area is a bit in `PR_MEM` and `RES_MEM` (`RM_EDITOR` …).

| Name | Where | Size | What |
| --- | --- | --- | --- |
| **TPA** | TXTTAB-MEMSIZ ($0801-$9FFF) | 38 KB | the transient program area: the program that runs now |
| **EDITOR** | $C000-$C7FF | 2 KB | a resident program: [CEDIT](CEDIT.md) (0.82; it turns itself off for a program whose letters have E, and does not start beside SCREEN FULL or BITMAP), the editor's resident build (planned), SCREEN's FULL part or its bitmap part (SCREEN FULL, SCREEN BITMAP, [CONSOLE.md](CONSOLE.md); its bitmap LOW at $2000-$3F3F and $0C00, TXTTAB $4001, or HIGH at $E000); $C000-$CBFF until drivers are loaded |
| **DRIVERS** | $C800-$CBFF | 4 pages | loaded device drivers, DRIVER0-DRIVER3, one page each ([XDOS.md](XDOS.md#device-drivers)); SCREEN takes DRIVER0-2, SCREEN MOUSE 96 bytes of DRIVER0 (a copy) ([CONSOLE.md](CONSOLE.md)) |
| **CORE** | $CC00-$CEFF | 3 pages | the resident parts the nucleus keeps: the built-in driver's header, xdos64's exchange area and the Ultimate library's stub |
| **NUCLEUS** | $CF00-$CFFF | 1 page | the smallest resident part: the launcher, the capability bytes |
| **KEEP** | $0110-$013E | 47 bytes | the shells' data, kept through a reset: the launcher's 38 ($0110-$0135), the tiny preferences 9 (`KEEP_TINY` $0136-$013E: `KEEP_MARK`, `KEEP_DRIVE`, `KEEP_PREFS2`, `KEEP_COLS`, `KEEP_PREFS`) |
| **LAUNCH** | $0334-$03ED | 186 bytes | the shells' launcher (the tape buffer) |
| **HOME** | $03EE-$03FB | 14 bytes | the drive and the folder run64 is installed in ([INSTALL.md](INSTALL.md#home-as-built-084)) |
| **UNDERBASIC** | $A000-$BFFF | 8 KB | the RAM under BASIC's ROM |
| **UNDERIO** | $D000-$DCFF | 3.25 KB | the RAM under the I/O ($01 = $34, interrupts off): SCREEN BITMAP's copy of the screen; the languages' HELP and FORTRAN's COMPLEX, FBLINE's keep, MIDIPLAY's overlay while they run. $DD00-$DFFF above it is the core's: the clipboard, CLI's batch |
| **UNDERKERNAL** | $E000-$FFFF | 8 KB | the RAM under the KERNAL: xdos64's library at $E000-$F0F4 (the Ultimate functions, the sound driver); SCREEN's guard at $F200-$FCFF and $FE00-$FFF9 (its pages kept while a `#E` program runs, [CONSOLE.md](CONSOLE.md#the-guard)), or SCREEN MOUSE at $FB00-$FD26 and $FD50-$FED8; **$FD30-$FD4F is RESTOR's**: VECTOR's `STA ($C3),Y` writes the ROM's table at $FD30 to the RAM under it at every RESTOR (RUN/STOP + RESTORE too), so nothing lives there; $F100-$FEFF lent to the REU's code during a call ([XDOS.md](XDOS.md#the-reus-code)) |

![The C64 memory map with the named areas](img/diagrams/sys_memory.svg)

What lies behind the ROMs and the I/O:

![The same addresses twice: what a program sees, and the RAM behind it](img/diagrams/memory_behind.svg)


"The core" in the text below means CORE and NUCLEUS together, $CC00-$CFFF, the DOS wedge's place; CORE alone is its first three pages. **DRIVER0-DRIVER7** name the 8 pages $C800-$CFFF (sys.inc): DRIVER0-3 (DRIVERS, the top of EDITOR) take loaded drivers, DRIVER4 is the core's first page and the built-in driver, DRIVER5-7 the OS's ([XDOS.md](XDOS.md#device-drivers)).

**The TPA** (transient program area, as CP/M calls it): the main RAM from TXTTAB to MEMSIZ, normally $0801-$9FFF, 38 KB. A program is loaded at its start and runs there; BASIC keeps its program text from TXTTAB to VARTAB and its variables and strings above. It belongs to whatever runs now, and is lost when the next program is loaded (Minibench reloads itself into it). A program that must survive in memory (the editor) lives outside it, at $C000; data it keeps in the TPA (the editor's text, undo log, clipboard) lasts only until the TPA is used for something else.

**What a shell keeps across a program**: KEEP is full (the launcher's data, the shell's state, the names to go back to, the system's tiny preferences; its spare bits: [PREFERENCES.md](PREFERENCES.md#the-smallest-ones-in-keep)), and it belongs to the launcher, not to whichever shell runs, so no shell puts more there; LAUNCH is the launcher's code. A shell kept in the REU (Minibench, CLI) can keep more **in its own file**: the REU copy is brought back as it was, so a variable in the file's image (not in BSS) outlives the program if the shell keeps itself again before it runs one. CLI does that for the previous command line (`!`, [CLI.md](CLI.md#cli)): 89 bytes in its file, CLI kept again (`rx_keep`, MEM_TPA-VARTAB) before each program. Without an REU the shell is loaded from the disk again and that is lost. Page 1 above KEEP is the stack's; kmon64's $0160-$01B8 is not used.

## Resident and transient

A program is **transient** or **resident**:

- **Transient**: loaded into the TPA, run, and gone when the next program is loaded. KLING, Minibench, imon, CHOOSE, the editor's TPA build. Most programs are.
- **Resident**: lives outside the TPA and stays in memory while BASIC programs run and the TPA changes hands. It is entered by a `SYS`, a hook (a vector such as IERROR or ICRNCH) or a key. The editor's resident build is one (planned, at $C000).

The best-known resident program is the **DOS wedge** (DOS 5.1, from the 1541's test/demo disk), which lives at $CC00-$CFFF and gives BASIC the `@` and `/` commands. A JiffyDOS KERNAL has these built in, so with JiffyDOS the wedge is not needed and its place is free.

**The core**. Our own small resident part, in the wedge's place, $CC00-$CFFF, 4 pages: what must survive BASIC programs running and the TPA being reused. It and the DOS wedge cannot both be there (use JiffyDOS, or no wedge).

- **The nucleus**, $CF00-$CFFF, the core's last page: the very smallest resident part. It manages the rest and brings in other parts when they are needed (from disk, later from an REU or the RAM under the ROMs).
- The other three pages, $CC00-$CEFF: the parts the nucleus keeps resident.
- **The loader can live here** when the tape buffer, where the shells' launcher is now ($0334, [SHELL.md](SHELL.md)), is overwritten, for example by a program that uses the tape buffer for its own data or a fast loader.

A program that does not know about the core may still overwrite $CC00-$CFFF (many use $C000-$CFFF freely); the core has to find out (a signature, as KEEP has) and be brought back from disk. **xdos64** is the core for a start: its nucleus, the Ultimate library it keeps for programs, and what is planned for it are in [XDOS.md](XDOS.md). Also for the core: **output redirection** (`NAME ARGS >FILE` in a shell), which has to outlive the shell: a CHROUT hook (IBSOUT) that keeps what the program prints, or writes it to a file opened before the program runs, and closes it when the program returns. A program that resets drives or calls CLRCHN would get in the way; INFO resets drives only with `/D` for this reason.

## Three kinds of programs

By how much a program depends on the system (2026-12-11):

| Kind | The core (xdos64) | Its letters | Examples |
| --- | --- | --- | --- |
| **native** | needed: it uses the core's services and does not carry its own | `!X` | (none yet) |
| **aware** | used when it is there, else the program does without, or carries a copy of its own | `+X` | Minibench (the REU copy, the sounds), CLI, INFO |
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
| the sound driver and the interface's sounds | xdos64 (`SND_SMALL`); KLING, BALLS, PUZZLE carry their own | the core, the whole driver with instruments ([SOUND.md](SOUND.md)) |
| instrument libraries, note tables | – (MIDIPLAY loads `GM.IN64` itself) | the core keeps the library loaded, in the REU or under the KERNAL, for every sound app |
| the file chooser, a save dialog, a question | `chooser.inc` built into each program (2.6 KB of code, 3.3 KB of data), or CHOOSE kept in the REU and run through the swap (READ) | two sizes ([GUI.md](GUI.md#choosing-a-file)): a name typed in the program, the list from the REU |
| the frame IRQ, input (keys, mouse, joystick) | each program its own | an include first, then the core ([NEEDS.md](NEEDS.md), 3 and 5) |
| the mouse pointer | `ports.inc` in each program | with the frame |
| the disk layer (commands, the error channel) | each program its own | an include, then the core ([NEEDS.md](NEEDS.md), 8) |
| settings: the theme, the drive, the turbo | build options | a settings file the core reads |
| the clipboard | the RAM clip under the I/O ($DD00-$DDFF) on every machine, the REU clip with xdos64 ([CLIPBOARD.md](CLIPBOARD.md), 0.81) | as now |
| file types and apps: which program opens which document | Minibench's own small table, from `-APPS` and the apps' resource lines (`NAME.R64`) ([RESOURCES.md](RESOURCES.md#minibenchs-apps-table--apps)) | the core, a fuller table kept in the REU: up to date across resets (the REU keeps its contents), so no program reads `-APPS` again after one |
| assigns (`SYS:`, `=` lines of the `.APP` files) | xdos64 0.29, through `f_open` ([XDOS.md](XDOS.md#assigns)) | the core only: for unaware programs the names they give OPEN, LOAD and SAVE would be changed in the KERNAL's vectors, which xdos64 hooks already for the turbo guard ([XDOS.md](XDOS.md#the-turbo)) |

**One source, two builds**: a service is written once and built either into the core (for native and aware programs) or into a program (an aware program's copy, used without the core), as the sound driver already is (`SND_IN_CODE` in BALLS, the core's in Minibench) and as UBENCH carries the Ultimate library. A program calls it the same way in both (through `xcall`, [XDOS.md](XDOS.md)), so which copy answers is decided at the first call.

**The cost** is the core's memory: the nucleus and the CORE pages are small and shared; services go under the KERNAL ($E000-$FFFF, 8 KB, called through the stub) or into the REU (brought into a window when called). Without an REU, what does not fit stays in the programs: that is what aware programs are for.

## Memory models: where a program runs

Where a program sits while it runs is its **memory model**. Five are common on the C64, and each tells what the program leaves free and whether it stays:

| Model | Where | Starts with | Stays? | Examples |
| --- | --- | --- | --- | --- |
| **LOW** | the bottom of the TPA, at TXTTAB, wherever that is | RUN | no | BASIC programs; machine code that finds itself (relocatable: the `R` capability) |
| **LOW8** | the bottom of the TPA, fixed at $0801 (loaded at $0801, its SYS line pointing at a fixed address) | RUN | no | most machine code with a SYS line: KLING, Minibench, imon |
| **HIGH** | the top of the TPA, right below MEMSIZ | SYS | it can: by lowering MEMSIZ | Supermon, BASIC extensions, many cartridges' BASIC parts |
| **EDITOR** | $C000-$CBFF, outside the TPA | SYS 49152 | yes | the classic "$C000 program"; the editor's resident build (planned) |
| **CORE** | $CC00-$CFFF (and under the KERNAL) | the nucleus | yes | xdos64; the DOS wedge (in the same place) |

![The memory models: where a program runs](img/diagrams/sys_models.svg)

**Making itself resident by lowering MEMSIZ.** A HIGH program can stay: it moves MEMSIZ (and FRETOP, as BASIC's `NEW`/`CLR` does) down to its own start, so BASIC and everything after it see a smaller TPA and leave it alone. Supermon does this, and so do many BASIC extensions and cartridges. The rules that follow for us:

- **Nobody puts MEMSIZ back up** behind such a program's back: shells and the launcher take MEMSIZ as it is, and the TPA is always TXTTAB to MEMSIZ (`MEM_TPA_END` in sys.inc is only its usual end).
- **A program asks how much it has**, MEMSIZ - TXTTAB, instead of assuming 38 KB; one that needs more says so (a requirement), and the shell can refuse to run it (`NEEDS ... KB`).
- **The core could keep a list** of the residents below MEMSIZ (where each starts, its name), so INFO can show them and a shell can tell the user what took the memory. Not yet.

**A graphics model, as the C128's** (2026-12-18): on the C128, BASIC 7's `GRAPHIC` puts the bitmap at $2000-$3FFF and moves the program's start to $4000; the screen editor finds its screens through its pointers (`VM1` $0A2C, the text screen and font; `VM2` $0A2D, the bitmap and its colours; `GRAPHM` $D8, the mode). **Built for the C64 in SCREEN 0.06, `SCREEN BITMAP LOW`** (the default with xdos64): the bitmap at $2000-$3F3F, its colours at $0C00 (VIC bank 0; the text screen stays at $0400, `HIBASE`), **TXTTAB moved to $4001**, so BASIC programs run above it and nothing under the KERNAL is taken (xdos64's library and window, FBLINE stay). The pointers, as `VM2`: `SC_BMP` and `SC_MTX` beside SCREEN's mouse bytes (`common/screen.inc`). A program loaded at $0801 ends it: TXTTAB back there ([CONSOLE.md](CONSOLE.md#the-bitmap)).

## NEW and OLD: a clean TPA, and back

Planned (2026-12-13, the user: "OLD and NEW are user commands. it is a memory operation."):

- **NEW** makes a new, clean TPA above what is there: TXTTAB is moved past the shell's things (the program in memory, the shell's own parts), to the next page + 1 (so a program starts at $xx01, as at $0801), with a 0 link there and BASIC's NEW done on it; MEMSIZ and FRETOP may be lowered as well, to keep what is above. A BASIC program can then be loaded and run in the new TPA without disturbing what is below it.
- **OLD** is the inverse: TXTTAB (and MEMSIZ, FRETOP) back where they were before the NEW, so the program that was there is BASIC's program again. NEWs can nest, so the old values are kept on a small stack (where: KEEP or the core, to decide).
- **The overload, and LOAD:** OLD also means "load a BASIC program file and drop into the editor" (READY., the program LISTable, not run): so it was in Dartmouth BASIC, where OLD fetched a saved program and NEW began one (and had to be given its name). That becomes **`LOAD NAME`**, as BASIC's own LOAD: the program loaded, READY., not run (`RUN NAME` runs one); so OLD means only the inverse of NEW. Our NEW may take a name too, optional: `NEW [NAME]`, the name kept as the program's, not required. **`SAVE` with no name saves it under that name**, as txed64 keeps a file's name: the name from `NEW NAME` or from `LOAD NAME`; the old file scratched first (`@S:` and save, the drive's error read); with no name kept, SAVE asks for one. `SAVE NAME` saves under NAME and keeps it from then on.

## More memory (later)

Our programs use the TPA; xdos64 also uses the core ($CC00-$CFFF), the RAM under the KERNAL and the REU ([XDOS.md](XDOS.md)); $C000-$CBFF is planned for the editor's resident build. What each place is good for:

- **The RAM under the ROMs and I/O**: $A000-$BFFF (under BASIC), $D000-$DFFF (under the I/O chips and the character ROM), $E000-$FFFF (under the KERNAL), 20 KB. Reached by switching the ROMs out (R6510, $01) with interrupts off or handled, and back before calling the ROM. It survives BASIC running a program.
- **An REU** (RAM Expansion Unit, 128 KB to 16 MB; also on the Ultimate): copied to and from by DMA through its registers at $DF00. Found by writing and reading back its registers; much room for undo, a clipboard, several texts.
  **What is kept there now**, each a named block in xdos64's `XDOS` partition (its first pages and the EBR at the REU's last page: [XDOS.md](XDOS.md#the-reu)); a program asks xdos64 for a block by name (`rx_put`, `rx_get`) and never picks REU addresses itself (the one exception, the slides' 16 pages for 400 ms, `common/fx.inc`, borrows them after XDOS's next free page):

  | Block | Pages | C64 address | What |
  | --- | --- | --- | --- |
  | `//:BENCH`, `//:UBENCH`, `//:MB64` | about 60 each | $0801 up (as loaded) | the shell, brought back when a program ends ([MINIBENCH.md](MINIBENCH.md)) |
  | `CBASIC.MEM` | 126 | $1200-$8FFF | CBASIC while a program `RUN` compiled is running: its editor and the source ([README](../languages/cbasic/README.md#how-it-works)) |
  | `MB64.STATE` | 1 | $9F00-$9FFF (fixed: a block comes back to where it was kept) | Minibench's place: the drive, the path, the fake folder, the chosen file by name, the scroll, the view, TURBO, the disk's name and ID, the drive's open fake folders; a mark (`MBS`, version 3) and a sum ([MINIBENCH.md](MINIBENCH.md#coming-back-to-the-same-place), `mb/persist.inc`). Its REU address is given by xdos64 the first time (the next free page of `XDOS`) and stays the same after; the EBR's block table says where |

  Not a block: **the crash record** (xdos64 0.21), 2 fixed pages after the REU's code and its window (XDOS's first page + 27, + 28): the program started last and a log of 8 that did not come back ([XDOS.md](XDOS.md#the-crash-record)).

  The REU keeps its contents through a reset (not a power-off), and so does the EBR's table: what is kept is found again after a reset. Minibench's $9D00-$9FFF (the block, and `MB64.CFG`'s text with `MB_CFG_TEXT`) is free RAM only while Minibench runs.
- **On disk**: data that should last, such as the editor's clipboard, saved as a file on the current drive, so it is still there next time.
