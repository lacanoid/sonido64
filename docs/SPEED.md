# Speed: what is fast on a C64 and what is slow

Started 2026-12-12 (the user): "some operations take forever ... loading files is fast, on the other hand, which is why we use it for resources ... many combinations, so that's why it makes sense to collect this information. Understanding them better will help us make better software."

What things cost on our machines, so that designs prefer the fast ways and avoid the slow ones. Each figure says how sure it is:

- **known**: well established, approximate (an order of magnitude is what matters);
- **believed**: likely, from experience or reasoning, not checked by us;
- **to measure**: a question; the answer goes here when measured (in VICE with true drive emulation, and on the user's U64), with the date and how;
- **measured**: timed by [ISHOWSPEED](ISHOWSPEED.md) (CPU cycles, CIA 2's timers chained; the KERNAL's IRQ on and the screen on, as in normal use), with where, when and how.

## The budget: a frame

The unit that matters for anything the user sees or hears is the frame: the screen is drawn and the music steps once a frame.

| | PAL | NTSC | |
| --- | --- | --- | --- |
| frames a second | 50 | 60 | known |
| CPU cycles a frame (63 × 312, 65 × 263) | 19656 | 17095 | known |
| lost to the VIC with the screen on (badlines: 40 cycles every 8th line) | about 1000 a frame | about 1000 | known |
| lost to each sprite on its lines | about 2 cycles a line | the same | known |

So a program has about 18000 cycles a frame; the music (Sonido64's driver, MIDIPLAY's engine) takes a slice of it every frame, and what it takes cannot be taken by drawing.

## The CPU and memory

| Operation | Cost | |
| --- | --- | --- |
| copy a byte, a simple loop (`lda abs,x` / `sta abs,x` / `inx` / `bne`) | about 14 cycles: 1 KB in about 14000 cycles, most of a frame. 16 KB in 247,000 cycles (0.25 s, 65 KB a second): **15.1 cycles a byte** with the KERNAL's IRQ and the screen's badlines taking their share | known; measured (VICE 3.8, true drive, stock ROMs, 2026-12-12) |
| the same, unrolled | about 9-10 cycles a byte | known |
| fill the screen (1000 bytes) and its colours (1000) | about a frame | known |
| KERNAL's `CHROUT` to the screen | hundreds of cycles a character; scrolling the screen thousands | known |
| redraw only what changed | the difference between smooth and not | (our rule: GUI.md) |
| the instrument engine (`common/instr.inc`), a chain waiting (2026-12-12) | a load and a branch a sounding voice a frame (about 7 cycles); the step's frames are counted on the voice, nothing looked up | known (the code) |
| a chain's switch | the voice set up again from the next instrument: a few hundred cycles, up to about 1300 with a glide and a vibrato to work out (two 16-bit divisions); as much as a note on, on the frame it is due only | believed (counted from the code) |

## The REU

| Operation | Cost | |
| --- | --- | --- |
| a DMA transfer, either way | 1 byte a cycle: about 1 MB a second; 64 KB in about 3-4 frames, a page (256 bytes) in 256 cycles. With the screen on, 64 KB (four 16 KB transfers) took **70,400-70,800 cycles** each way: 1.075 cycles a byte (the VIC's badlines stop the DMA as they stop the CPU), about 913 KB a second on PAL | known; measured (VICE 3.8, REU 512 KB, 2026-12-12) |
| setting up a transfer | a few register writes: tens of cycles | known |
| a SWAP (command type 2: the C64's bytes and the REU's exchanged in one transfer) | 2 cycles a byte: a zero page in about 510 cycles plus the set-up | known (REC docs); to measure |
| the CPU stops during the transfer | interrupts wait (a long transfer can delay the music's frame: keep a transfer under a few KB inside the music's frame, or do it between) | known |

**So**: the REU is the fastest storage there is, about a thousand times the speed of a stock drive. Anything read twice is worth keeping in the REU: Minibench itself (it comes back from the REU, [XDOS.md](XDOS.md#the-reu)), the instrument library, the apps table, a song (the MIDI editor, [NEEDS.md](NEEDS.md)). Page-sized transfers (XDOS.md, "a transfer in 4 bytes") cost nothing to set up.

**In turbo, the CPU first** (the user, 2026-12-12, on UILAB's switches: "effects and such should probably default to cpu if in turbo mode"). The REU moves a byte a **1 MHz cycle** whatever the CPU's speed (its DMA runs on the C64's bus clock), while a U64 in turbo copies with the CPU at up to 48 MHz: some 13 cycles a byte at 48 MHz is about 4 bytes a 1 MHz cycle, four times the DMA. So **in turbo use the CPU's paths** for copies the size of a screen or less (transitions, scrolling, a dragged screen's rows), and the REU for storage (what the C64's RAM has no room for: kept programs, tables, songs) and big moves; at 1 MHz the REU wins from about 5 bytes on (below). Built: UILAB 0.17's REU switch follows its TURBO switch ([GUI.md](GUI.md#experiments-2026-12-12)): the REU at 1 MHz, the CPU in turbo, the user's choice until TURBO changes again.

**Short transfers too** (the user, 2026-12-12: "short transfers from REU (strings) could be useful for fast zero page swaps"). The set-up is fixed (the C64 and REU addresses, the length, the command: about 10 register writes, 40-50 cycles), then a byte a cycle, so a transfer beats the CPU's copy (`LDA abs,X` / `STA abs,X` / `INX` / `BNE`: about 13 cycles a byte) from about **4-5 bytes** on. Uses:
- **Zero page swaps**: a program, the shell or the core keeps its zero page in the REU and swaps it with the one in use, in one SWAP (2 cycles a byte: $02-$FF in about 550 cycles all told, against about 6,600 by the CPU both ways). So a program can use all of the zero page and give BASIC's back on leaving, the core can have its own while it runs (a call into the core: swap in, work, swap out), a shell switching tasks swaps theirs. **Not $00-$01**: the DMA writes the RAM under the CPU's port, not the port itself; start at $02. The same for the stack page ($0100), with the stack pointer kept by the CPU.
- **Strings and small records**: a name, a line, a table entry fetched straight to where it is used (a directory entry, an -APPS line, a message), rather than through a buffer: a REU address per string, a length, done.
- Keep the REU's registers set between calls where they repeat (the REU keeps them; with autoload, a register set kept for the next transfer: `REC_ADDR` reloads its address and length after each one), so a short transfer is 2-3 writes.

## Disks: the serial bus

![Drive speeds measured so far: LOAD, reading and writing a 16 KB file on a stock 1541 and 1581 and a host folder (VICE), and a 1541, a 1581 and an sd2iec with JiffyDOS (the U64); `tools/speedchart.py` draws them](img/speeds.svg)

![The same, relative: times a stock 1541](img/speeds_rel.svg)

With JiffyDOS, LOAD is about 11 times faster than reading the same file a byte at a time (6418 against 582 bytes a second, the U64's 1581, ISHOWSPEED 2026-12-12; 3013 against 526 on its 1541, 8241 against 603 on an sd2iec): the byte-by-byte reads gain little. The real 1541 with the C64's stock KERNAL (the U64, 2026-12-12) measured as VICE's: LOAD 384, CHRIN 382, SAVE 384, WRITE SEQ 360 bytes a second (VICE: 388, 381, 349, 325), so VICE's true-drive numbers can be trusted for a stock 1541. An sd2iec with the stock KERNAL: LOAD and every read 499 bytes a second, SAVE 829, writing byte by byte 860 (with JiffyDOS: LOAD 8241, reading still 603).

Every disk drive on the IEC serial bus is limited by how bytes cross the bus. The C64's KERNAL sends a byte at a time with a slow handshake; **JiffyDOS** (in the user's C64 and drives) and fast loaders change the protocol. On the Ultimate, the emulated drives behave like the real ones on the bus.

### Loading a whole file (LOAD)

| Drive | Stock KERNAL | JiffyDOS | |
| --- | --- | --- | --- |
| 1541 | about 400 bytes a second (a 40-block program: about 25 s). **388-399 bytes a second**: 16 KB (65 blocks) in 41-42 s | 5-10 times faster | known; measured (VICE 3.8, true drive, stock ROMs, 2026-12-12) |
| 1571 (in a C64) | about the same as the 1541 | the same speedup | known |
| 1581 | about the same as the 1541 on a C64 (its burst mode needs a C128): **494 bytes a second**, a quarter faster (16 KB in 33 s) | the same speedup | measured (VICE 3.8, true drive, stock ROMs, 2026-12-12); JiffyDOS believed |
| sd2iec | about the same as the 1541 (the bus limits it) | the same speedup; also its own fast loaders | believed |
| VICE's host-folder drive (a folder of the host as drive 8, IEC-level: `-fs8 DIR -device8 1 -iecdevice8`) | **LOAD 725, CHRIN 741, SAVE 871, CHROUT 905 bytes a second**: faster than a true drive, still the bus's speed (the KERNAL's serial routines); pattern directories (`$:NAME`) answer 62 | | measured (VICE 3.8, ISHOWSPEED 0.11, stock ROMs, 2026-12-12) |
| the Ultimate's emulated 1541 (drives 8, 9) | as a 1541 | as a 1541 | believed |
| the Ultimate's software IEC drive (10 on the user's machine) | as on the bus | to measure | to measure |
| the Ultimate's DMA load (from its menu, or its command interface) | the whole file at once: instant | | known |
| drive U: the Ultimate's file system through the command interface (`mb/ufs.inc`) | no serial bus: bytes read from a register, fast | | to measure |

### Reading a file a byte at a time (OPEN, CHKIN, CHRIN): SEQ, USR, any file

| Question | | |
| --- | --- | --- |
| on a stock C64, is CHRIN much slower than LOAD? | **no**: the same 16 KB file read byte by byte (OPEN, CHKIN, CHRIN to the end, OPEN to CLOSE timed) took 2% longer than LOADing it: 381 against 388 bytes a second on a 1541, 491 against 494 on a 1581. The bus is the cost, not the call | measured (VICE 3.8, true drive, stock ROMs, 2026-12-12) |
| with JiffyDOS, is CHRIN as fast as LOAD? | **no, far from it**: the U64's 1581 with JiffyDOS loaded at 6418 bytes a second and read byte by byte at 582; and that is about 4 times slower than JiffyDOS's own figures for reading byte by byte: [below](#jiffydos-byte-by-byte-why-so-slow) | measured (the U64, ISHOWSPEED 0.13, 2026-12-12); the cause to find |
| does the file's type (SEQ, USR, PRG) matter? | **no**: PRG, SEQ and USR read at 378-383 bytes a second on a 1541, 487-495 on a 1581 | measured (VICE 3.8, true drive, stock ROMs, 2026-12-12) |
| work done on each byte as it is read (MIDIPLAY converting a MIDI file) | **adds to the bus's time** unless the drive is slow enough to hide it. A 35.9 KB file: the conversion alone (the virtual drive) took 13.4 s in MIDIPLAY 0.09 (about 350 cycles a byte: 66 of them the KERNAL's CHRIN and READST) and 6.7 s in 0.10 (about 175: CHRIN 40, a cheaper parser, `STATUS` read instead of READST's call). On a 1581 that was 84.8 s against 73.1 s, the bus's time alone (35.9 KB at 491 bytes a second); on a 1541, 96.9 s against 91.7 s (its slower bus hid most of it). With a fast bus (JiffyDOS) the CPU's part counts most: 350 cycles a byte alone is a limit of about 2.8 KB a second. ACPTR instead of CHRIN saves about 27 cycles a byte more ([MIDI.md](MIDI.md#loading-and-the-cache-010)) | measured (VICE 3.8, stock ROMs, PAL, VICE's profiler, 2026-12-12) |

### JiffyDOS byte by byte: why so slow?

The user (2026-12-12, ISHOWSPEED 0.13 on the U64, drive 8 its 1581 with JiffyDOS 6.0, the C64 with the JiffyDOS KERNAL): "SOMETHING SEEMS OFF, TOO SLOW BUT I'M NOT SURE IT REALLY IS". The figures, bytes a second:

| | LOAD | READ PRG (CHRIN) | READ SEQ | READ USR | WRITE SEQ | WRITE USR | SAVE |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1581, JiffyDOS (U64) | 6418 | 582 | 584 | 572 | 519 | 492 | 511 |
| 1541, JiffyDOS (U64) | 3013 | 526 | 478 | | 321 | | 358 |
| sd2iec, JiffyDOS (U64) | 8241 | 603 | 603 | | 564 | | 553 |
| 1541, stock (U64) | 384 | 382 | 378 | | 360 | | 384 |
| sd2iec, stock (U64) | 499 | 499 | 499 | | 860 | | 829 |

**JiffyDOS's own manual** says a 125-block SEQ or USR file reads in 15 seconds with JiffyDOS against 84 stock (5.6 times; about 2100 bytes a second on a 1541, even from BASIC's `GET#`). Ours gain a fifth to two fifths over the stock protocol (sd2iec 499 to 603, 1541 380 to 478-526), about **4 times slower than the manual's**: the user's hunch is right. And writing gets *slower* with JiffyDOS on the sd2iec (860 to 564, SAVE 829 to 553). A constant small gain on every drive, writes losing, looks like either the stock protocol through JiffyDOS's KERNAL or JiffyDOS's 2-bit transfer held up before every byte: not JiffyDOS's byte transfer at its speed. LOAD gets it (its own block protocol), byte by byte does not.

**What it is not** (the code read, 0.14): ISHOWSPEED's read loop is OPEN, CHKIN once, then per byte CHRIN and a look at `STATUS` (and `STKEY` every 256 bytes): no TALK again per byte, some 50 cycles of ours a byte, nothing near the 1.7 ms a byte measured. CIA 2's timers (the timing) touch none of the serial lines: the IEC lines are CIA 2's port A, the timers can drive only port B (the user port) and only with their control registers' bit 1 set, which ours never are; their NMIs are off, and they are set before the OPEN and read after the CLOSE. JiffyDOS's C64 side is not known to use CIA 2's timers (the stock KERNAL times the bus with CIA 1's timer B, left alone).

**The candidates** (VICE has no JiffyDOS ROMs here to try them):

1. **The VIC stealing cycles.** JiffyDOS's transfer is timed to the cycle, two bits at a time with no handshake; masking interrupts is not enough, the C64's side must keep the VIC from stealing cycles: wait out the badlines (40 cycles every eighth line) and sprite DMA, or blank the screen (MEGA65's Open ROMs, notes on the JiffyDOS protocol). During ISHOWSPEED's tests the screen is on and the pointer's sprite may be: if JiffyDOS waits for a safe moment before each byte, or falls back, that costs per byte.
2. **The IRQ** (the KERNAL's, from CIA 1's timer, 60 a second, as in normal use).
3. **CIA 2's timers running**: unlikely, as above, but cheap to rule out.
4. **None of ours**: JiffyDOS's byte transfers are this slow with these drives on the U64 (its KERNAL's per-byte path, the drives' own per-byte work); then a program's only fast way with JiffyDOS is LOAD.

**How ISHOWSPEED 0.14 tells** ([ISHOWSPEED.md](ISHOWSPEED.md#the-tests)): four new rows, run in one go with the others: **READ SEQ TOD** (timed by CIA 1's TOD clock, CIA 2's timers off), **READ SEQ BLANK** (that, sprites off and the screen blank), **READ SEQ BARE** (that, and no IRQ at all), **WRITE SEQ BARE**. Against READ SEQ: TOD faster, CIA 2 matters (3); BLANK faster, the VIC (1); BARE faster, the IRQ (2); all the same, none of ours (4). In VICE with stock ROMs all read alike (VICE 3.8, PAL, 2026-12-12: a true-drive 1541, READ SEQ 380 bytes a second (43.1 s), READ SEQ BARE **389** (42.06 s): 2% faster, the CPU no longer sharing its cycles with the VIC and the IRQ; disk traps: 13,660 against 14,370 for all three TOD rows, the TOD's tenth of a second, 0.12 s in VICE, being the resolution on a 1.2 s read). On the U64: to measure (TO TEST).

If it is the VIC or the IRQ, the fix is for every program that streams a file with JiffyDOS: blank the screen and the sprites (or at least the sprites) and hold the IRQ while it reads, as fast loaders do; and ISHOWSPEED's normal tests would say so.

**Sprites break even the KERNAL's own protocol** (KLANG 0.28, VICE 3.8 true drive, 1541 and 1581, PAL and NTSC, 2026-12-18): three sprites on the badlines' rows (KLANG's scopes) take so many cycles that ACPTR misses a bit the drive clocks out: bad bytes, or it waits forever for a bit (KLANG hung reading GM.IN64). A plain CHRIN loop with three sprites on rows 172-192 hangs the same; with one or two it read the file whole. So: sprites off while reading a file (more than the pointer), as KLANG's `cmd_open` / `cmd_close` do, and MIDIPLAY's since 0.32 (every read: the .MID, GM.IN64, NAME.IN64; its chooser already had the scopes off).

**So, for now**: when a program needs a whole file, LOAD it (to an address it chooses: the secondary address 0 and `LOAD`'s X/Y). Resources, `-APPS`, `.APP` files, `.IN64` libraries are loaded whole for that reason. A catch for text files (SEQ, USR): LOAD takes a file's first two bytes as its load address, so a text file loaded whole loses them (or they must be dummy bytes our own formats put there; CHECKLIST and txed64 read text byte by byte for now). Byte-by-byte reading is for what has to be streamed or is too big (MIDIPLAY reads a MIDI file as it converts it).

### Saving and writing

| Operation | | |
| --- | --- | --- |
| SAVE / writing a file on a 1541, stock | slower than reading: SAVE **349 bytes a second** (16 KB in 47 s, LOAD 42 s); written byte by byte (CHROUT) 318-331 | measured (VICE 3.8, true drive, stock ROMs, 2026-12-12) |
| SAVE / writing on a 1581, stock | **faster** than reading: SAVE 656 bytes a second (25 s, LOAD 33 s), byte by byte 658-702 (the 1581 takes a track into its buffer and writes it whole) | measured (VICE 3.8, true drive, stock ROMs, 2026-12-12) |
| scratching then writing (`S0:NAME`, then the file) | scratching a file is quick; the write is the cost | believed |
| `@0:` (save with replace) | one command instead of two. Its bug (a damaged disk) is reported on early 1541 DOS, and said to be fine on later 1541 ROMs and the 1571/1581 (the user; sd2iec and the Ultimate are believed fine). It is a **drive's capability**, `@0:` safe ([SYS.md](SYS.md#capabilities), per-drive capabilities): a program uses `@0:` where the drive has it, scratch then write elsewhere. ISHOWSPEED's `SAVE @0:` test checks it on its own file (the drive's answer, the file read back, one entry, the blocks free unchanged): **`@0:` SAFE** on VICE's 1541 (CBM DOS V2.6) and 1581 (V10). Not faster: 57 s on the 1541 against 47 s for a plain SAVE (it writes the new file, then frees the old), 26 s against 25 s on the 1581. The user's drives: to check (their SPEED.RES) | measured (VICE 3.8, true drive, stock ROMs, 2026-12-12); the user's drives to check |
| VALIDATE | reads the whole disk: minutes; and it frees our C128 boot block (2 blocks). Never in our builds | known |

### Directories

| Operation | | |
| --- | --- | --- |
| a full directory (`$`), a 1541 | all 144 entries possible: seconds, at the bus's speed (about 32 bytes a file): 40 files, 1344 bytes, **3.6 s**; a 1581 with 59 files, 1952 bytes, 3.9 s | known; measured (VICE 3.8, true drive, stock ROMs, 2026-12-12) |
| **free space only**: `$:` with a pattern that matches nothing (e.g. `$:Q#Q`, a name no file has) | the header and the BLOCKS FREE line only: two lines (64 bytes); on a 1541 with 40 files **1.3 s** against 3.6 s for the whole listing (the drive's own scan is most of it), on a 1581 with 59 files **0.2 s** against 3.9 s (measured (VICE 3.8, true drive, stock ROMs, 2026-12-12)). The drive still scans its directory, but on its side, without sending it | known (the user) |
| one file's entry: `$:NAME` | the header, the file, the blocks free: three lines: 1.4 s on the 1541 (40 files), 0.27 s on the 1581 | known; measured (VICE 3.8, true drive, stock ROMs, 2026-12-12) |
| one type only: `$:*=U` | only those files are sent | known |
| reading the directory as a file (`OPEN 2,8,2,"$"`): the raw blocks | faster than the BASIC listing; no line formatting | believed |
| a big directory on sd2iec / the Ultimate | as many files as the folder has: listing a folder of thousands is slow; use a pattern | believed |

### VICE

VICE (the user, 2026-12-12: "very widespread and can be a lot faster and better than a plain 64") runs the same programs in three ways for disks, each its own speed. ISHOWSPEED in VICE 3.8, stock ROMs, PAL, REU 512 KB (2026-12-12; run in warp to save time, after checking that warp gives the same cycles as a run without it, below; a 1541 with a 40-file .d64, a 1581 with the build's .d81, a host folder with 40 small files):

| Test (16 KB) | (a) true drive emulation, 1541 | (a) the same, 1581 | (b) virtual device traps (`+drive8truedrive -virtualdev8`), a .d64 | (c) the filesystem device on the serial bus (`-drive8type 0 -iecdevice8 -device8 1 -fs8 DIR`) |
| --- | --- | --- | --- | --- |
| LOAD | 388 B/s (42.2 s) | 494 B/s (33.1 s) | 9653 B/s (1.7 s) | 723 B/s (22.7 s) |
| read byte by byte (CHRIN), PRG / SEQ / USR | 378-383 B/s | 487-495 B/s | **13,660 B/s (1.2 s)**: faster than LOAD | 740 B/s |
| SAVE | 349 B/s (46.8 s) | 656 B/s (24.9 s) | 6955 B/s (2.4 s) | 868 B/s (18.9 s) |
| write byte by byte (CHROUT), SEQ / USR | 318-331 B/s | 658-702 B/s | 10,067 B/s | 902 B/s |
| `$` (whole listing) | 40 files 3.6 s | 59 files 3.9 s | 0.21 s | 44 entries 2.1 s (691 B/s) |
| `$:Q#Q`, `$:NAME` | 1.3 s, 1.4 s | 0.20 s, 0.27 s | 0.012 s, 0.017 s | not taken: `62,FILE NOT FOUND` |
| open `*` / the last file | 0.48 s / 1.58 s | 1.14 s / 0.82 s | 1 ms / 2 ms | `*` refused / 0.03 s |
| `@0:` save with replace | SAFE (56.8 s) | SAFE (26.0 s) | SAFE (2.4 s) | not taken (`62`) |
| what the drive says it is (ISHOWSPEED's row 3) | CBM DOS V2.6 1541 | CBM DOS V10 1581 | `?` | `?` |

- **(a) True drive emulation** is the real machine: the figures above for the 1541 and 1581 are the stock ones (VICE has no JiffyDOS ROMs here). Cycle-exact: in **warp** (a user's choice in VICE's menu) the same test gave the same cycles to the millisecond (LOAD 42.108 s, 42.109 s in warp): warp changes only the wall-clock time, so timings counted in cycles hold either way.
- **(b) Virtual device traps** (true drive off): VICE catches the KERNAL's serial routines and answers from the image itself. Not instant: LOAD runs at about 9.7 KB a second (still the KERNAL's byte loop), byte-by-byte reading at 13.7 KB a second, more than LOAD; directories and opening are near instant. Programs with their own fast loaders or drive code do not work this way.
- **(c) The filesystem device** (a host folder as drive 8, on the emulated serial bus): bus speed, about 700-900 bytes a second, writing faster than reading. It lists the folder (`65535 BLOCKS FREE`), goes into subfolders (`CD:SUB` answers `00, OK`), but **cannot open a disk image from the C64 side**: `CD:TEST.D64` answers `62,FILE NOT FOUND`. It takes no directory patterns (`$:Q#Q` `62`), no `*`, no `@0:`, and `S0:SPEEDTEST.*` left the files there (a pattern in a scratch: not taken either).
- **Images are attached only from VICE's side**: its menu, its command line (`-8 IMAGE`) or its monitor (the remote monitor too), not by a command from the C64 as sd2iec's or the Ultimate's `CD:IMAGE.D64`.
- **Can a program tell it runs in VICE?** Not cheaply and surely; ISHOWSPEED does not try: the user notes the setup, and its file records what it can see (PAL or NTSC, JiffyDOS, the REU, the drive's answer: `?` for (b) and (c)).
- A VICE trap of its own when testing: VICE writes a changed track of an image back to the file when the head leaves the track; quitting VICE through the binary monitor right after a write (the BAM last) left the image's BAM unwritten (the blocks of a scratched file still used). Moving the head first (a `U1` of a sector on another track) writes it. Not a fault of the drive or the program.

### Finding a place in a file (seeking)

| Drive | | |
| --- | --- | --- |
| 1541, 1571, 1581: SEQ/PRG/USR files | **no seeking**: to read from the middle, read everything before it | known |
| REL files (all CBM drives) | position to a record with the `P` command: fast | known |
| sd2iec: `P` on any file | supported (an sd2iec extension) | believed |
| changing bytes inside a file (not seeking: patching a block) | `U1`, `B-P`, `U2` on its block: see [Patching in place](#patching-in-place) | measured (VICE) |
| the Ultimate: drive U (its file system) | seeking through the command interface | to measure |

**So**: a format we design is read from its start, or loaded whole; an index at the start of a file (where things are) is worth it only if it can be used without reading what comes before.

### Patching in place

The user (2026-12-12): "can we replace only a few bytes at the beginning of a file without copying the whole file?" and "can you find this first block quickly?". **Yes, on a drive with block access**: a file's bytes live in blocks of 256, each starting with a link (track and sector of the next block; track 0 on the last, its sector then the last byte used), so a file's byte *n* in its first block is the block's byte *n* + 2. Changing a few bytes is: find the first block, read it into a drive buffer, change the bytes there, write it back. The rest of the file, its length and its directory entry stay as they were.

**The method** (ISHOWSPEED's PATCH, [ISHOWSPEED.md](ISHOWSPEED.md#the-tests)):

1. `OPEN 15,dev,15` (the command channel) and `OPEN 5,dev,5,"#"` (a buffer in the drive, secondary 5).
2. `U1:5 0 T S` reads block T/S into the buffer (`U1` is `B-R` without its quirk: all 256 bytes, the pointer at 0). Read the error channel.
3. `B-P:5 2` points the buffer to the file's first byte (+2: past the link). For a PRG file, +2 and +3 are its load address: the program's own first byte is at +4.
4. PRINT#5 the bytes (CHROUT), then `U2:5 0 T S` writes the block back. Read the error channel; `CLOSE 5`.

**Finding the first block** (FIND DIR): read the directory's blocks as blocks, not as the listing. The header's link (18/0 on a 1541 or 1571, 40/0 on a 1581: its +0, +1) points to the first directory block (18/1, 40/3); each directory block has the link at +0/+1 and eight entries of 32 bytes from +2: **+2 the type** ($80 closed, + 1 SEQ, 2 PRG, 3 USR), **+3/+4 the first track and sector**, **+5..+20 the name** (padded with $A0), +30/+31 the blocks. `U1` the block, read the link, then `B-P` to each entry (2, 34, 66 ... 226) and read 19 bytes; follow the link to the next block. Or **by OPEN** (FIND OPEN): open the file for reading and read $18/$19 of a 1541's or 1571's memory with `M-R`: the header of the last block it read, the file's first (verified in VICE, true drives, a 1541 and a 1571, 2026-12-12: right after the OPEN, and after other files opened before it). Two traps found on the way: $80/$81 (the 1541's TRACK and SECTOR) are 0 after an OPEN; and **FILTRK/FILSEC** ($0280/$0285 in a 1541 and 1571, $0297/$029C in a 1581: the first block of each file the last command named) hold the answer right after the OPEN but are cleared by the next command, the `M-R` itself. A 1581 has no fixed place with it (its job headers, $0B-$1C, two bytes a buffer, depend on which buffer the file got): FIND OPEN is N/A there, as on an sd2iec and the Ultimate's own DOS.

**Where it works**:

| Drive | Block access (`#`, U1, B-P, U2) | FIND OPEN ($18/$19) | |
| --- | --- | --- | --- |
| 1541, 1571 | yes | yes | known; verified (VICE, true drive) |
| 1581 | yes (directory at 40/3) | no fixed place | known; the M-R places looked for in VICE (true drive); PATCH to test |
| the Ultimate's emulated 1541 (and 1581) | yes: it runs the drive's own ROM | as the drive's | believed; to check |
| sd2iec, inside a disk image (.d64, .d81) | yes | no (sd2iec has no 1541 RAM) | believed; to check |
| sd2iec, a FAT folder | no (no blocks: the file is a host file) | no | known (sd2iec's docs); ISHOWSPEED says N/A |
| the Ultimate's own IEC drive (its DOS) | unknown | no | to check |
| VICE's virtual drive (disk traps) | yes, on an image | no | measured |

**VICE** (3.8, stock ROMs, PAL, 2026-12-12; ISHOWSPEED 0.13, SPEEDTEST.SEQ 16384 bytes, 65 blocks; a disk with 12 files, so the file's entry is the 12th, in the second directory block):

| | true drive 1541 | true drive 1581 | virtual drive (traps), .d64 / .d81 | U64, 1541 JiffyDOS | U64, 1581 JiffyDOS | U64, sd2iec |
| --- | --- | --- | --- | --- | --- | --- |
| FIND DIR (12 entries, 2 blocks) | 1.284 s | to test | 0.061 s / 0.061 s | ____ s | **5.322 s** (73 entries, the .d81's 10 blocks) | ____ s |
| FIND OPEN (OPEN + M-R) | 0.888 s, SAME | N/A | N/A | ____ s | N/A | N/A |
| PATCH 8 bytes (U1, B-P, U2) | to test | to test | 0.020 s / 0.020 s | ____ s | **0.788 s**, read back OK | ____ s |
| REWRITE (read, scratch, write 16 KB) | about 93 s (READ SEQ + WRITE SEQ above: 43 + 50 s) | about 57 s (33 + 24 s) | 3.14 s / 3.14 s | ____ s | **62.115 s**, read back OK | ____ s |

(Only short runs in VICE: the 1541's PATCH and the 1581's are left for the U64's drives, which run the same ROMs. JiffyDOS: VICE has no JiffyDOS ROMs here.)

**So**: finding the block and patching it should cost a second or two on a stock 1541 (FIND DIR 1.28 s for two directory blocks: B-P to each entry costs about as much as reading the whole block, 256 bytes at 380 a second being 0.67 s; PATCH's own time to test), rewriting a 16 KB file a minute and a half: **some 50 times faster, and the difference grows with the file**. FIND OPEN beats FIND DIR when the file is far down the directory (the drive searches on its side, sending nothing), but only a 1541 or 1571 gives the answer. A program that patches the same file often keeps the track and sector it found (they change only when the file is written again). The fastest of all: a format that keeps what changes in a small file of its own, or at a known block. Not for a file being written (its blocks are not final) or a REL file's side sectors; the drive's BAM is not touched, so nothing else changes. ![Patching in place against rewriting](img/patch.svg)

**On the U64** (ISHOWSPEED 0.13, its 1581 with JiffyDOS 6.0, the release 0.66 .d81, 2026-12-12; `SPEED-0.66-001.RES`): PATCH **0.79 s** against REWRITE **62 s**, about **80 times** faster. Finding the block the slow way is the cost now: FIND DIR took **5.3 s** for 73 entries (10 directory blocks, a B-P and 19 bytes an entry: some 70 ms an entry, the commands' round trips, not the bytes). So on a big directory: B-P only to entries whose first name byte matches (one byte read, not 19), or read each block whole (256 bytes at about 570 a second, 0.45 s a block), or keep the track and sector once found (Bench has the directory already). FIND OPEN: n/a on the 1581, as expected. The same run: READ USR 572 B/s, WRITE USR 492 B/s (JiffyDOS does not speed the 1581's byte transfers much here), OPEN FIRST 0.97 s, OPEN LAST 0.45 s, the REU 0.91 MB/s, the CPU's copy 65 KB/s (1 MHz).

### Opening a file

| | | |
| --- | --- | --- |
| a file early in the directory | found quickly | believed |
| a file at the end of a long directory, a 1541 | the drive reads the directory's blocks first (track 18), then moves the head to the file: noticeable. Opening and reading the first byte: the 40th file **1.6 s**, `*` 0.5 s. On a 1581 (59 files) the last 0.8 s, `*` 1.1 s (its first file, `UBENCH`, lies further away: the head's travel counts more than the directory's length) | measured (VICE 3.8, true drive, stock ROMs, 2026-12-12) |
| `*` (the first file) | the fastest name to open | known |
| reading the error channel after each command | a few bytes: cheap; always do it (it also stops the LED flashing) | (our rule: CLAUDE.md) |

## Tricks: the fast ways (collected)

- **Load, don't read**: whole files by LOAD to the address wanted ([RESOURCES.md](RESOURCES.md)).
- **One consolidated file instead of many**: Minibench's `-APPS` (all the apps' lines in one, loaded at once) rather than opening every `.R64`; read the many only on request (F7).
- **Keep in the REU what is used again**: the shell, libraries, tables, songs; a page at a time.
- **Ask the drive for less**: a directory pattern (free space with a pattern matching nothing; one type with `=T`); `$:NAME` to test whether a file exists.
- **Free space without the listing** (the user): `$:` + a name nothing matches: two lines.
- **Do work between frames, not in them**: what the music needs each frame comes first; drawing and disk work fit around it.
- **Redraw only what changed**.

## Traps: the slow ways (collected)

- Reading a SEQ file byte by byte where a LOAD would do: on a stock C64 it costs nothing more (2%, measured); with JiffyDOS **11 times slower** (582 against 6418 bytes a second, the U64's 1581), and slower than JiffyDOS's own figures: [why](#jiffydos-byte-by-byte-why-so-slow), to find.
- Seeking in the middle of a file on a CBM drive (there is none: it means reading).
- Listing a whole directory to find one file or the free space.
- `CHROUT` for screen drawing in a hurry.
- VALIDATE; `@0:` on a drive not known to be safe (scratch, then write).
- A long REU transfer inside the music's frame.

## To measure: ISHOWSPEED

The measuring program planned here is built: **[ISHOWSPEED](ISHOWSPEED.md)** (on the .d81). Since 0.13 (the user: "fix it so that it runs only the tests you don't know about. you can put it in the build, no need to bother with files") it checks at the start only the tests not yet measured for the setup it finds (the drive's kind, JiffyDOS, an Ultimate): the known figures are built into the program from this page's numbers (`tools/speedknown.py`, from `tools/speedchart.py`), shown in grey; a new measurement goes into speedchart.py and the next build stops asking for it. It times, on drive 8, 9, 10 or 11, a full directory, a pattern that matches nothing, one name, opening the first and the last file, SAVE, LOAD and a byte-by-byte read of a 16 KB program, writing and reading 16 KB byte by byte as SEQ and as USR, `@0:` (checked afterwards), and for comparison the REU (64 KB each way) and a CPU copy of 16 KB, in CPU cycles; it appends the figures to `SPEED.RES` (or SENDs them to the Ultimate), and `tools/speedread.py` makes the table to paste here.

Measured so far: VICE 3.8 with stock ROMs (above, marked). Still to measure, from the user's file: the U64 with JiffyDOS on drives 8, 9 and 10 (the Ultimate's emulated 1541s and its software IEC drive), the JiffyDOS speedup for LOAD against CHRIN (the user's question: is SEQ slow even with JiffyDOS?), and which drives have `@0:` safe. Not measured yet: drive U (the Ultimate's file system through `mb/ufs.inc`), NTSC, sd2iec.

| To measure | How (ISHOWSPEED 0.17) | In the results |
| --- | --- | --- |
| **the U64's RAMDISK** (the user, 2026-12-18: "add u64 ramdisk speed measurement to ishowspeed so we can figure out how fast it really works") | drive 10 (`0`), then **P** until the drive's row says `RAMDISK`; A runs the checked tests there (all of them: nothing is known), SEND | `DRIVE 10 RAMDISK  ...`, beside the same drive's `DRIVE 10 SD  ...` |
