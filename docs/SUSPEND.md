# SUSPEND: a whole program to the REU and back (a design)

The user, 2026-12-19: "suspending a whole program to the REU and back: this seems important and useful."

**State: steps 1 and 2 built in xdos64 0.28 (release 0.82), with part of step 3 ([In order](#in-order), [XDOS.md](XDOS.md#suspending-a-program-ctrl--restore)); TASKS 0.01.** It grows out of two things that exist: the swap ([XDOS.md](XDOS.md#swapping-a-program-out-to-the-reu), `sw_run`, which a program must call itself) and the development build's RESTORE dump ([XDOS.md](XDOS.md#the-crash-dump-development-builds-only), which takes the 64 KB and the registers but never puts them back). New here: any program, a key, putting everything back, and a list.

## What it is

- **Any program**, not only those with `W`: a key freezes it where it is, its whole machine goes to the REU, and Bench comes.
- **Later, from a list**, the program resumes at the instruction where it stopped: its memory, screen, sprites, raster interrupt and timers as they were.
- **Several at once**, each a frame in the REU, named by the program's name. A list (TASKS, below) shows them with RESUME and DROP.
- **It needs an REU and xdos64.** A plain C64 without an REU keeps a working Bench with the mouse and a shell ([ROADMAP.md](ROADMAP.md), the essentials). There the key does what RESTORE alone does, after the border flashes for one frame.

## The key

RESTORE is the only key that gives an NMI, so it is the only key that reaches a program that runs with interrupts off or never reads the keyboard. RESTORE alone is already used twice: RUN/STOP + RESTORE (the KERNAL's warm start, which the launcher turns into "back to the shell") and the DEV build's dump. So:

| Pressed | What happens |
| --- | --- |
| **CTRL + RESTORE** | **suspend** (the user, 2026-12-19: "let's use ctrl-restore."; C= + RESTORE opens the U64's firmware menu). The handler reads CTRL from the keyboard matrix itself (CIA 1 port A $7F, port B bit 2; ports and DDRs kept and put back), so it works where the KERNAL's IRQ is off. Port 1's joystick pushed left also reads as CTRL; not guarded (the user: "nobody ever does joy left + restore.") |
| RESTORE alone | as now: nothing (release builds), the dump (DEV) |
| RUN/STOP + RESTORE | as now: the program is left, the shell comes |
| CTRL + RESTORE in Bench or a shell, or no program running (the crash record not `CRS_RUN`) | nothing |
| CTRL + RESTORE in a program whose letters say `#C`, `#N` or `#H` (not armed, below) | nothing, as RESTORE alone |
| CTRL + RESTORE refused ([below](#refused)), or with no room | one red border frame, then as RESTORE alone |

Why not a double RESTORE: the RESTORE line is debounced in hardware, one NMI a press, but telling two presses from one needs a clock, and the jiffy clock stops when the program runs without the KERNAL's IRQ.

**How the NMI reaches us.** The DEV dump's path, made part of every build: NMINV points at the trampoline `DN_TR` ($CFFB-$CFFF: `ROR $01` twice, `BRK`), whose BRK goes through the RAM's $FFFE to the library. With the KERNAL switched out, the NMI goes through the RAM's $FFFA, which xdos64 now points at an RTI; it would point at a second entry (`su_ram`: `PHA`, `LDA $01`, `PHA`, then on). Who does not reach us:

| The program | The key |
| --- | --- |
| sets NMINV itself (KEYCAPS shows the RESTORE key) | goes to the program: no suspend. One that chains to the old NMINV (SCREEN) works |
| sets $FFFA under the KERNAL (most games and demos, often to an RTI so RESTORE does nothing) | goes to the program: no suspend. Only a freezer cartridge reaches these: out of scope |
| writes over the trampoline ($CFFB), the library's entry or $FFFE under the KERNAL, and leaves NMINV | **crashes**: the vector points at what is no longer code. The crash record catches it. The launcher therefore arms NMINV only for programs whose letters do not say `#C`, `#N` or `#H` ([SYS.md](SYS.md#the-letters)). An unlettered program is armed (an open question) |
| is inside an xdos64 call (the stub's KERNAL-out window; a PC in $CE00-$CEFF, or in $E000-$FEFF with the KERNAL out) | refused: RXLIB's window is borrowed then |

## Suspending, in order

The handler runs with interrupts off. The NMI and our pushes land in the stack below the program's S, which is dead space on a 6502 anyway: any IRQ writes there.

1. **Entry**: A, X, Y, `$00`, `$01` onto the stack (the NMI pushed P and PC). If a second NMI comes while the handler runs (CIA 2's sources, below), the entry sees the handler's flag, reads $DD0D, keeps the bits for the probe and returns with RTI.
2. **Refusals** ([below](#refused)): if one applies, the border flashes, the stack is unwound, and on to the KERNAL's NMI as RESTORE alone.
3. **Before the DMA**: the REU's registers $DF02-$DF0A and its status $DF00 (reading $DF00 clears it: the value kept) are read into the stack. They are the program's if it uses the REU.
4. **The 64 KB, in one DMA**, as the dump: the transfer armed for the write to $FF00, `$01` = $34 (all RAM), one STASH of length 0 (65,536 bytes) to the frame's bank, about 66 ms. The DMA reads RAM at $0000/$0001, not the CPU's port, so `$00`/`$01` come from step 1. From here **the C64's memory is ours**: everything is in the REU.
5. **SULIB** (the suspend and resume code, kept in the REU as RXLIB is) is fetched into RXLIB's window, and the rest runs from there. As built (0.28): 8 pages at `RX_SU`, run at $F100 in place of RXLIB's code (the window kept first, as a call keeps it); the header page at $FC00. Before the 64 KB is stashed, the window's pages are put back into the frame from their kept copy, so the frame holds the program's $F100-$FEFF.
6. **The I/O** is read into the header page ([the frame](#the-frame)). The write-only values are probed. The CIAs' timers keep counting through a DMA (the clock runs while the CPU waits), so the probes still see the program's timers.
7. **The header and the colour RAM** are stashed (5 pages).
8. **The machine for Bench**: every SID silent (`sid_off`), IOINIT, RAMTAS, RESTOR, CINT, INITV, INITCZ (KERNAL and BASIC routines by their `rom.inc` names). Then the core is fetched back from its image (xdos64 keeps $CC00-$CFFF, the library and the launcher in XDOS's partition, new), KEEP from the crash record's copy (taken at the program's start), `$D031` by the turbo policy. The crash record is marked `CRS_SUSP` (new: suspended, not lost), the launcher's return is taken with `k_err` $FD (suspended) and `rx_shell`, and Bench comes with `KLING SUSPENDED` on its status line.

About 0.2 s from the key to Bench's screen, most of it the probes.

## The frame

| Part | Taken how | Put back | Not kept, and why |
| --- | --- | --- | --- |
| RAM $0000-$FFFF | one DMA, ROMs and I/O out | one DMA, the last thing done | nothing: the RAM under the ROMs and the I/O too |
| A X Y P S PC, `$00`, `$01` | the NMI frame and the entry's pushes | RTI from the same frame | |
| VIC $D000-$D02E | CPU reads | written before the last DMA, `$D011` after it | $D012 reads the current line, not the compare line: **probed** (clear $D019 bit 0, wait for it, read the line: at most one frame). $D019's pending flags cannot be set again: a pending raster IRQ is lost, one frame. $D01E/$D01F (collisions) clear when read: lost |
| colour RAM $D800-$DBFF | a DMA, I/O in | a DMA | the upper nybbles (not RAM) |
| SID(s) | nothing can be read but $D419-$D41C | **silent**, left to the program | **write-only**: the program's next writes bring the sound back; a held note is cut, and an envelope starts again at its next gate. Recommended over shadow writes, which no unknown program does |
| CIA 1, CIA 2: ports, DDRs, CRA, CRB, the timers' counters | CPU reads | written; the CRs last, so the timers start together | the counters drift by the handler's cycles |
| the timers' latches | **probed**: a running continuous timer is watched until it underflows and reloads (the value just after it), at most 65 ms, all four at once | written, then loaded (CR bit 4) | a stopped or one-shot timer: the latch is taken to equal the counter |
| the ICR masks (which sources interrupt) | **probed**, once the latches are known: each timer made to underflow once (a short one-shot), ICR read (bit 7 set: enabled); CIA 2's come as the nested NMIs of step 1 | `$7F`, then the mask with bit 7 | the flags pending at the key (reading clears them): one tick lost. TOD alarm, serial shift register and FLAG are assumed off: the KERNAL never enables them, and RS-232 (FLAG) is refused anyway |
| TOD clocks | read hours to tenths | **left running**, not written (recommended): a clock in the program shows the real time, as a laptop woken from sleep | the TOD alarm (write-only) |
| CIA 2 port A | with the ports | with the ports | its bits 0-1 are the VIC's bank and bits 3-5 the bus lines' outputs: idle, since a transfer in progress is refused |
| the REU's registers | step 3 | by the resume tail (below), only when they are not xdos64's own last values | the status flags $DF00 (read-only) |
| U64: `$D030`, `$D031` (TurboEnable, the speed; [SYS.md](SYS.md#turbo-h-which-programs)) | read where `tb_find` found them | written before the last DMA | the U64's other registers: to list before step 3 of the order below. The Ultimate's command interface ($DF1C-$DF1F) busy: refused |
| C128 in C64 mode: `$D030` (2 MHz) | read | written | the VDC (a C64-mode program using it is rare) |

**The header page**: `SU`, a version, the state (free, kept, resuming); the name (from the crash record, 16 characters) and the start number; when it was suspended (TOD; the Ultimate's date and time when there is one); xdos64's version, and what was intact at the key (`XD` at $CF00, `XU` at $E000 and $CDFE, the launcher's version at $0334); the program's letters; the CPU's bytes; VIC 47 bytes, the probed compare line; per CIA 16 bytes, the probed latches and mask; the REU's 9; `$D030`/`$D031`; the waiting `sw_run` frames carried ([below](#with-the-rest-of-xdos64)); a mark and a sum of the header, and marks copied from the frame bank's first and last pages.

## Resuming, in order

TASKS (or CLI's RESUME) calls `su_resume` with a slot. The code runs from SULIB at $F500, KERNAL out, interrupts off.

1. **Check the frame**: the header's sum and the bank's marks. A program run since then that wrote the REU outside its partition may have spoilt it: `FRAME SPOILT: DROP ONLY`. A full sum of the 64 KB would be 0.85 s at 1 MHz, so it is a could.
2. **Patch the frame in the REU** (it is consumed now): where the header says the core was intact at the key, the current $CC00-$CFFF, library and launcher are stashed into the frame's image at their addresses, and the current `KEEP_TINY` too. So a program suspended before a new xdos64 (or a reset) wakes up with today's core, not a stale one that would call today's RXLIB with yesterday's numbers.
3. **Quiet the machine**: SID silent, the VIC's screen and sprites off, the CIAs' timers stopped and their masks $7F, the flags read off.
4. **The I/O, except the last bits**: the VIC's registers (the compare line by $D012 and `$D011` bit 7), the colour RAM by DMA, the CIAs' ports, DDRs, latches, masks and CRs, `$D030`/`$D031`.
5. **The resume tail**: the last DMA overwrites all 64 KB, including the code doing it. So the code that runs across it must be the same bytes in the frame as in memory. The tail is written in the dead stack, below the saved S and above KEEP ($013F). The same bytes are stashed into the frame's image at the same place. Then `TXS` with the saved S, jump to the tail. Its 40-85 bytes: arm the 64 KB FETCH, `$01` = $34, `STA $FF00` (the DMA); `$01` = $35; the REU's registers back (only if the program used them: the long form); `$D019` acknowledged; `$D011` (screen on, the compare line's bit 8); `$00`, `$01`; `PLA`s for Y, X, A; `RTI`. The RTI pops P and PC from the NMI's frame, which came back with the 64 KB.
6. A saved S too low for the tail (below about $0190): `NO STACK ROOM` (rare; one more refusal, told at the key instead when it is seen there).

The slot is freed as the tail starts. The crash record is set running again with the frame's name, so when the program ends, the launcher brings Bench back as for any program.

## Refused

Refused at the key, with the border flash and a reason on Bench's status line the next time it is there (a byte in the crash record's page):

| Condition | Seen by | Why |
| --- | --- | --- |
| a file open | `LDTND` ($98, a new name for `rom.inc`) not 0, with the KERNAL's file table plausible (LAT's numbers below 128, FA's 4-30) | the drive keeps the channel; Bench would reuse it. A program that keeps its own data at $98 may be refused falsely |
| a drive in a transfer | `DRV_BUSY` (bit 4: a call into the built-in driver); CIA 2 port A's ATN, CLK or DATA out not idle; the PC inside the KERNAL's serial bus code (`SER_LO`-`SER_HI`, $ED09-$EEBA; found in VICE: CHECKLIST taken inside ACPTR) | the bus's state cannot be put back. A loader's own code left in a drive cannot be seen: Bench talking to that drive may hang (said in TASKS' INFO for programs without `+D`) |
| the cassette | `$01` bit 5 low (motor on) with DDR bit 5 an output | as built it never refuses: the trampoline's two RORs pass bit 5 through the input bit 4, so the handler sees the sense line there |
| RS-232 | `ENABL` ($02A1) not 0 | its NMIs are a bit clock |
| a cartridge on | `CBM80` at $8004 with `$01` = $34 (the RAM would show it) | the DMA would take the ROM, not the RAM under it |
| an xdos64 call | the PC (above) | RXLIB's window is borrowed |
| no room | no free slot, or no `SUSPEND` partition | told: `NO ROOM: DROP ONE IN TASKS` |
| a sw_run frame waiting (READ's EDIT running) | EBR byte 8 not 0 | until step 5 of the order below carries them |

C128 mode: no xdos64 there, so nothing. Hardware outside the C64 (a MIDI interface, the Ultimate's network sockets) is not saved: a program using one resumes with whatever that device did meanwhile.

## Where the frames live

**A frame is one whole REU bank (the 64 KB, one DMA from page 0) plus 5 pages** (the header and the colour RAM): 261 pages, 65.25 KB. Bank-aligned so no transfer crosses a bank (whether every REU carries into the bank register mid-transfer is untested on the U64), and it costs almost nothing: the 5-page parts of 51 frames fill one bank.

They live in a partition of their own, **`SUSPEND`**, not in XDOS's: XDOS's two banks hold the blocks and the swap, and a frame is a bank. Its first bank holds the slots' small parts and room for carried `sw_run` frames. Each bank after it is one frame. The slots describe themselves (the header's `SU` and state), so the list is one small DMA a slot, and no index can go stale. Default partitions (an EBR with 0.24's default gets the new one, as 0.24 did; a table the user typed is kept, and suspend says `NO SUSPEND PARTITION`):

| REU | `SUSPEND` | Frames |
| --- | --- | ---: |
| 128 KB | none | 0 |
| 256 KB | banks 0-1 (MIDIPLAY's bank-0 cache is then off, as with any partition there) | 1 |
| 512 KB | banks 2-5 (0-1 stay for MIDIPLAY and the dump's bank pair) | 3 |
| 1 MB | banks 2-13 | 11 |
| 2 MB | banks 2-29 | 27 |
| 16 MB | banks 2-253 | 247 |

- **Across a reset**: kept. The EBR's table finds the partition, and the slots are in it. A fresh xdos64 keeps them, unlike `sw_run`'s frames, which it drops. Resume patches the core (step 2). The drives may have been reset meanwhile, which TASKS says for a frame older than the boot.
- **Across a power-off**: no, the REU forgets. Nothing is written to disk. Saving a frame as a file (261 blocks) is a could, left out.
- **A program that writes the REU** (`#R`, or none said): it may write the frames too if it ignores the partitions. That is caught at resume (step 1), not refused at the start.

## The list: TASKS, Bench, CLI

- **TASKS** (`TASKS.R64`, an app in the mac64 look; name open), run by the launcher as GETINFO is: one row a frame, newest first (`KLING  14:02  $0801-$A000`). The buttons are **RESUME** (RETURN, a double click) and **DROP** (DEL; asked first: `DROP KLING? IT CANNOT BE BROUGHT BACK`). The pop-up (right button, SHIFT+RETURN; [GUI.md](GUI.md)) has RESUME, DROP and INFO (the header: PC, `$01`, letters, what was refused or warned). Could: the chosen frame's text screen shown small (its screen page and colours, from $D018 and $DD00 in the header).
- **Bench**: the status line after a suspend. A small button `TASKS 2` on the button bar, shown only while frames exist (an action, not a setting, so not a toggle). The key Z. About 80 bytes: Bench's HICODE has 10 left, so in its main code (1714 left; [ROOM.md](ROOM.md)).
- **CLI, imon**: `TASKS` lists, `RESUME [N|NAME]` resumes (external commands: CLI has 92 bytes left).

## With the rest of xdos64

- **`sw_run`'s frames** ([XDOS.md](XDOS.md#swapping-a-program-out-to-the-reu)): `rx_shell` brings the lowest one back when any program ends, so a suspended txed64 run from READ would bring READ back instead of Bench. First refused (above). Then carried: the waiting frames copied into the slot's first-bank room (through C64 memory, which is free after step 4), EBR byte 8 set to 0, and both put back at resume (Bench never runs inside a swap, so the top bank is free then).
- **The program cache**: untouched. A resume is not a load.
- **The crash record**: `CRS_SUSP` (new) at the key, so a reset in Bench does not report the program as lost. At resume it is set running again. The name comes from it.
- **The dump (DEV)**: shares the trampoline and `dn_brk`, which first tests C=. Its bank pair stays below `SUSPEND` (banks 0-1).

## Costs (estimates)

| Where | Bytes | Left after |
| --- | ---: | --- |
| the nucleus | 5 (`DN_TR` in every build, not only DEV) | 2 |
| the library, resident (as built: the trampoline's path, the core's PC refused, the REU's registers kept, SULIB in and out, `su_ask`, `su_arm`) | about 190 | XDOS64 to $EF6E (DEV $F0F1: 14 left), XDOS64O $EFF1 |
| SULIB, in the REU (CTRL, the refusals, the probes, the I/O, the header, the machine for Bench, resume, the tail, list, drop, arm) | 2,065 as built (9 pages, `RX_SU`) | fetched only by these: no other call's window grows |
| RXLIB | about 40 (SULIB's dispatch, the new default partition) | about 60 |
| the core's image in XDOS's partition | 0 bytes, 22 pages of REU | |
| the exchange area | 0 | 0 |
| Bench | about 80 | |
| TASKS | 4,073 bytes, 17 blocks, a new program (.d81; not `plain.d64`) | |

## The builds

| Build | Suspend |
| --- | --- |
| `XDOS64` (new firmware, the default) | yes |
| `XDOS64O` (old firmware) | yes: the same code (only the Ultimate library differs). Not its DEV build: its library would reach the window (the dump alone, as before) |
| `XDOS64S` (small, a plain C64) | **not in 0.28**: its file is at 22 blocks, full (`plain.d64`); the resident part and SULIB's mount would take it to 24. Without suspend the key is RESTORE alone |
| `xdosemb.bin` (CLI's), UBENCH's built-in library | no: no nucleus loaded |

## Testing

| What | VICE (`x64sc`, REU 512 KB and 16 MB) | Only the U64 |
| --- | --- | --- |
| the key | `tools/vicetest.py`'s `nmi`; VICE's monitor cannot hold CTRL (its joyport command did not reach CIA 1), so a test build (`ca65 -D SU_FAKE=1`) reads bit 2 of $02A8 (vicetest's fake port byte) instead | the real CTRL + RESTORE |
| the 64 KB and the tail | yes: DMA, `$FF00`, the RTI | the REU's timing (its DMA at 48 MHz) |
| the probes | yes: x64sc's CIAs and VIC are exact | at 48 MHz the polling loops |
| `$D030`/`$D031` | `faketurbo` only | the real speed back after a resume |
| after a reset | VICE's reset keeps the REU | the U64's reset button |

**SUSTEST**, a test program for both (the user offered to run one): it sets a known machine (a raster IRQ at line 123 moving a bar, CIA 1 timer A at an odd latch, CIA 2 timer B as an NMI counter, sprites, `$D016`/`$D018`, a counter in the border, `$D031` on a U64). After a resume it checks each one and shows `PASS`/`FAIL` a line, saving `SUSTEST.RES` for the report.

## In order

Each step is one release.

**Built in 0.28** (tested in VICE, PAL and NTSC, REU 16 MB): steps 1 and 2 whole; of step 3 the raster line, the latch and mask probes and the REU's registers ($DF02-$DF0A, read in the library before SULIB's own DMAs, put back by the tail: 20 bytes more of it); TASKS lists, resumes (RETURN), drops (DEL, asked), shows the registers (I), with the pop-up menu. A resume in VICE gives the program's 64 KB back but the dead stack below S, the clock bytes and $02A8 (the test's fake CTRL), the VIC and colour RAM, the CIAs but their running counters, the CPU's registers and PC. Found and fixed on the way: RESTORE's way on to the KERNAL's NMI (`dn_out`, the DEV dump's since 0.27) rotated the CPU port back through its input bit 4, leaving bit 3 (the cassette's write line) at 1; the next RESTORE's trampoline then left the KERNAL in and its BRK became a warm start. Now `STA $01`, `PLA`, `RTI` below the stack. **Not yet**: the SIDs are silent at the key and stay so (decided: a program that set its volume once plays silent after a resume), `$D030`/`$D031`, the frame's check (step 1 of resuming), step 4's core patch, step 5, step 6 (Bench's status line says nothing: the launcher's return is `k_err` $80, as RUN/STOP + RESTORE), and the border flash for a refusal in the core (only SULIB's refusals flash).

1. **Take, list, drop**: CTRL + RESTORE takes the frame (the dump's path made general), the refusals, Bench comes. TASKS lists and drops, with no resume yet. The `SUSPEND` default partition. Tested: frames listed, kept across a reset.
2. **Resume, plainly**: memory, CPU, VIC, colour RAM, the CIAs' ports, DDRs and CRs, the tail. Programs without timers of their own (BASIC programs, READ, txed64) resume.
3. **The hard I/O**: the raster line, latch and mask probes; the SIDs; `$D030`/`$D031`; the REU's registers (the tail's long form). SUSTEST in VICE, then on the U64.
4. **The core patched at resume**, `KEEP_TINY`; resume after a reset and after a new xdos64.
5. **`sw_run`'s frames carried** (READ's EDIT suspended).
6. **Bench's button and Z, CLI's TASKS and RESUME.** Could: TASKS' screen preview; a key pressed inside an xdos64 call taken when the call returns rather than refused.

## Decisions (all taken, the user, 2026-12-19: "the other three are fine too")

| Question | Decided |
| --- | --- |
| The key | **decided: CTRL + RESTORE** (C= + RESTORE opens the U64's firmware menu) |
| Arm NMINV for programs without letters, which may overwrite the trampoline? | **decided: yes** (the user asked for any program; the worst case is a crash the crash record catches). Not for `#C`, `#N` or `#H` |
| A `SUSPEND` partition in the default table? | **decided: yes**, banks 2 up to XDOS's (256 KB: 0-1) |
| The TOD clocks: put back, or left running? | **decided: left running** |
| The SID: silence, or a shadow kept by programs that want one (a letter)? | **decided: silence** (the user, 2026-12-19). A shadow for our own apps later, if a resumed KLING or MIDIPLAY sounds wrong |
| A forced suspend past a refusal? | **decided: no** (the user, 2026-12-19): an open channel or a busy bus cannot be put back |
| The list's name: TASKS, WAITING, SUSPENDED? | **decided: TASKS**, kept in the REU's program cache so Bench opens it at once after the key (the user: "this probably needs to be cache in the REU."): pinned as Bench's copy is, put there when xdos64 starts or the first time it runs |
| A key inside an xdos64 call: refuse, or take it when the call returns? | **decided: refuse** (the user, 2026-12-19); deferring is a could (step 6) |
