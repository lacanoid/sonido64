# Speed: what is fast on a C64 and what is slow

Started 2026-12-12 (the user): "some operations take forever ... loading files is fast, on the other hand, which is why we use it for resources ... many combinations, so that's why it makes sense to collect this information. Understanding them better will help us make better software."

What things cost on our machines, so that designs prefer the fast ways and avoid the slow ones. Each figure says how sure it is:

- **known**: well established, approximate (an order of magnitude is what matters);
- **believed**: likely, from experience or reasoning, not checked by us;
- **to measure**: a question; the answer goes here when measured (in VICE with true drive emulation, and on the user's U64), with the date and how.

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
| copy a byte, a simple loop (`lda abs,x` / `sta abs,x` / `inx` / `bne`) | about 14 cycles: 1 KB in about 14000 cycles, most of a frame | known |
| the same, unrolled | about 9-10 cycles a byte | known |
| fill the screen (1000 bytes) and its colours (1000) | about a frame | known |
| KERNAL's `CHROUT` to the screen | hundreds of cycles a character; scrolling the screen thousands | known |
| redraw only what changed | the difference between smooth and not | (our rule: GUI.md) |
| the instrument engine (`common/instr.inc`), a chain waiting (2026-12-12) | a load and a branch a sounding voice a frame (about 7 cycles); the step's frames are counted on the voice, nothing looked up | known (the code) |
| a chain's switch | the voice set up again from the next instrument: a few hundred cycles, up to about 1300 with a glide and a vibrato to work out (two 16-bit divisions); as much as a note on, on the frame it is due only | believed (counted from the code) |

## The REU

| Operation | Cost | |
| --- | --- | --- |
| a DMA transfer, either way | 1 byte a cycle: about 1 MB a second; 64 KB in about 3-4 frames, a page (256 bytes) in 256 cycles | known |
| setting up a transfer | a few register writes: tens of cycles | known |
| the CPU stops during the transfer | interrupts wait (a long transfer can delay the music's frame: keep a transfer under a few KB inside the music's frame, or do it between) | known |

**So**: the REU is the fastest storage there is, about a thousand times the speed of a stock drive. Anything read twice is worth keeping in the REU: Minibench itself (it comes back from the REU, [XDOS.md](XDOS.md#the-reu)), the instrument library, the apps table, a song (the MIDI editor, [NEEDS.md](NEEDS.md)). Page-sized transfers (XDOS.md, "a transfer in 4 bytes") cost nothing to set up.

## Disks: the serial bus

Every disk drive on the IEC serial bus is limited by how bytes cross the bus. The C64's KERNAL sends a byte at a time with a slow handshake; **JiffyDOS** (in the user's C64 and drives) and fast loaders change the protocol. On the Ultimate, the emulated drives behave like the real ones on the bus.

### Loading a whole file (LOAD)

| Drive | Stock KERNAL | JiffyDOS | |
| --- | --- | --- | --- |
| 1541 | about 400 bytes a second (a 40-block program: about 25 s) | 5-10 times faster | known |
| 1571 (in a C64) | about the same as the 1541 | the same speedup | known |
| 1581 | about the same as the 1541 on a C64 (its burst mode needs a C128) | the same speedup | believed |
| sd2iec | about the same as the 1541 (the bus limits it) | the same speedup; also its own fast loaders | believed |
| the Ultimate's emulated 1541 (drives 8, 9) | as a 1541 | as a 1541 | believed |
| the Ultimate's software IEC drive (10 on the user's machine) | as on the bus | to measure | to measure |
| the Ultimate's DMA load (from its menu, or its command interface) | the whole file at once: instant | | known |
| drive U: the Ultimate's file system through the command interface (`mb/ufs.inc`) | no serial bus: bytes read from a register, fast | | to measure |

### Reading a file a byte at a time (OPEN, CHKIN, CHRIN): SEQ, USR, any file

| Question | | |
| --- | --- | --- |
| on a stock C64, is CHRIN much slower than LOAD? | LOAD uses the same byte routine; the difference is the call overhead per byte (tens of cycles), small next to the bus | believed |
| with JiffyDOS, is CHRIN as fast as LOAD? | the user suspects SEQ reading stays slow even with JiffyDOS. JiffyDOS speeds up the byte protocol for both, but LOAD may get more of the speedup than reading byte by byte | to measure |
| does the file's type (SEQ, USR, PRG) matter? | the drive reads all the same way; only the type in the directory differs | believed |

**So, for now**: when a program needs a whole file, LOAD it (to an address it chooses: the secondary address 0 and `LOAD`'s X/Y). Resources, `-APPS`, `.APP` files, `.IN64` libraries are loaded whole for that reason. A catch for text files (SEQ, USR): LOAD takes a file's first two bytes as its load address, so a text file loaded whole loses them (or they must be dummy bytes our own formats put there; CHECKLIST and txed64 read text byte by byte for now). Byte-by-byte reading is for what has to be streamed or is too big (MIDIPLAY reads a MIDI file as it converts it).

### Saving and writing

| Operation | | |
| --- | --- | --- |
| SAVE / writing a file on a 1541, stock | slower than reading (the drive verifies as it writes) | believed |
| scratching then writing (`S0:NAME`, then the file) | scratching a file is quick; the write is the cost | believed |
| `@0:` (save with replace) | one command instead of two. Its bug (a damaged disk) is reported on early 1541 DOS, and said to be fine on later 1541 ROMs and the 1571/1581 (the user; sd2iec and the Ultimate are believed fine). Which of the user's drives are safe is open, so we scratch then write, which works on every drive and costs little more | believed, to check |
| VALIDATE | reads the whole disk: minutes; and it frees our C128 boot block (2 blocks). Never in our builds | known |

### Directories

| Operation | | |
| --- | --- | --- |
| a full directory (`$`), a 1541 | all 144 entries possible: seconds, at the bus's speed (about 32 bytes a file) | known |
| **free space only**: `$:` with a pattern that matches nothing (e.g. `$:Q#Q`, a name no file has) | the header and the BLOCKS FREE line only: two lines, at once. The drive still scans its directory, but on its side, without sending it | known (the user) |
| one file's entry: `$:NAME` | the header, the file, the blocks free: three lines | known |
| one type only: `$:*=U` | only those files are sent | known |
| reading the directory as a file (`OPEN 2,8,2,"$"`): the raw blocks | faster than the BASIC listing; no line formatting | believed |
| a big directory on sd2iec / the Ultimate | as many files as the folder has: listing a folder of thousands is slow; use a pattern | believed |

### Finding a place in a file (seeking)

| Drive | | |
| --- | --- | --- |
| 1541, 1571, 1581: SEQ/PRG/USR files | **no seeking**: to read from the middle, read everything before it | known |
| REL files (all CBM drives) | position to a record with the `P` command: fast | known |
| sd2iec: `P` on any file | supported (an sd2iec extension) | believed |
| the Ultimate: drive U (its file system) | seeking through the command interface | to measure |

**So**: a format we design is read from its start, or loaded whole; an index at the start of a file (where things are) is worth it only if it can be used without reading what comes before.

### Opening a file

| | | |
| --- | --- | --- |
| a file early in the directory | found quickly | believed |
| a file at the end of a long directory, a 1541 | the drive reads the directory's blocks first (track 18), then moves the head to the file: noticeable | believed |
| `*` (the first file) | the fastest name to open | known |
| reading the error channel after each command | a few bytes: cheap; always do it (it also stops the LED flashing) | (our rule: CLAUDE.md) |

## Tricks: the fast ways (collected)

- **Load, don't read**: whole files by LOAD to the address wanted ([RESOURCES.md](RESOURCES.md)).
- **One consolidated file instead of many**: Minibench's `-APPS` (all `.APP` files in one, loaded at once) rather than opening every `.APP`; read the many only on request (F7).
- **Keep in the REU what is used again**: the shell, libraries, tables, songs; a page at a time.
- **Ask the drive for less**: a directory pattern (free space with a pattern matching nothing; one type with `=T`); `$:NAME` to test whether a file exists.
- **Free space without the listing** (the user): `$:` + a name nothing matches: two lines.
- **Do work between frames, not in them**: what the music needs each frame comes first; drawing and disk work fit around it.
- **Redraw only what changed**.

## Traps: the slow ways (collected)

- Reading a SEQ file byte by byte where a LOAD would do (to measure how much this costs with JiffyDOS).
- Seeking in the middle of a file on a CBM drive (there is none: it means reading).
- Listing a whole directory to find one file or the free space.
- `CHROUT` for screen drawing in a hurry.
- VALIDATE; `@0:` on a drive not known to be safe (scratch, then write).
- A long REU transfer inside the music's frame.

## To measure

A small measuring program would answer the questions above on the real machines: time with the CIA's clock (to a thousandth of a second) a LOAD and a byte-by-byte read of the same file (16 KB, as PRG and as SEQ), a write, a full directory and a pattern one, on each drive (8, 9, 10, U), with and without JiffyDOS (VICE can run without it; the user's machine has it), and print a table to paste here. In VICE with true drive emulation it gives the stock and JiffyDOS figures for the 1541 and 1581; on the U64, the real ones for its drives.
