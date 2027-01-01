# ISHOWSPEED: how fast is this disk?

ISHOWSPEED (`cmds/ishowspeed.s`, version 0.21, on the diagnostics disk; the user's name for it) is the measuring program [SPEED.md](SPEED.md)'s "To measure" asked for: it times what programs do with a drive (directories, opening, LOAD, SAVE, reading and writing byte by byte, finding and patching a block in place) and, for comparison, the REU and the CPU, and writes the figures to a file that comes back to us. `tools/speedread.py` turns the file into a table for SPEED.md.

<img src="img/screens/ishowspeed.png" alt="ISHOWSPEED 0.14: a run in VICE with disk traps, the list scrolled down to FIND DIR, the scroll bar at the right" width="640">

## The screen

The gui64 skin (chars14_mac, the title bar with the close box, buttons on row 1, the status line), light and dark.

- **Row 1**: [TEST](#d-the-ultimates-drive-past-the-bus), RUN, ALL, SAVE, SEND, QUIT, and the drives **8 9 10 11** (the one tested lit; keys 8 9 0 1). A drive that is not there is not switched to: the status line says `NO DRIVE 9` and the drive stays (checked first with LISTEN and its status, as the file chooser does: the KERNAL would wait for it for ever).
- **Row 2, the machine**: PAL or NTSC, JiffyDOS (in the C64's KERNAL) yes or no, a REU, a C128: `app_caps` from `sys_init` with `APP_DETECT` ([SYS.md](SYS.md#capabilities)).
- **Row 3, the drive**: what it says it is, no drive code, in this order: the command channel's first answer when it is the power-on message (`73,CBM DOS V2.6 1541,00,00`); the ROM's own text read with `M-R` where CBM DOS keeps it ($E5B7 in a 1541 or 1571, $A6DB in a 1581) when it starts `CBM DOS`, or has `JIFFY` in it (shown as `1541 JIFFYDOS` or `1581 JIFFYDOS`); then `UI` is sent (a soft reset; its answer read half a second later) and taken when it is a `73`; then any printable text of 6 characters or more at those two ROM places; else the answer to `UI` exactly as it came (e.g. `31,SYNTAX ERROR,00,00`; on screen the first 29 characters, up to 38 in the results' `DRIVE` line), so a drive nothing recognises still tells us what it said. In VICE: a 1541 `CBM DOS V2.6 1541`, a 1581 `CBM DOS V10 1581` (`COPYRIGHT CBM DOS V10 1581` when the program finds the power-on message), disk traps `VIRTUAL DRIVE EMULATION V3.5`, the filesystem device `VICE FS DRIVER V2.0`.
- **Partitions** (0.17): a drive that answers `G-P` (the Ultimate's software IEC drive, CMD, sd2iec) has its `$=P` list read when it is chosen (up to 8); the row says the one picked, `DRIVE 10 SD  ...`, and **P** (or a click on the row) picks the next: `DRIVE 10 RAMDISK  ...`. A run selects it (`CP n`) after opening the command channel and puts the drive's own partition back (`CP`) before closing it, so SPEED.RES, the next run and quitting find the drive as it was. The results say the partition too (`DRIVE 10 RAMDISK  ...`), so the SD and the RAMDISK of the same drive compare side by side. In another partition than the drive's own every test is checked (nothing known there). A drive without partitions looks and runs as before (`P`: `NO PARTITIONS ON THIS DRIVE`). The code: `cmds/ishowspeed_pt.inc` with `common/parts.inc` ([PARTITIONS.md](PARTITIONS.md)); the variables past the test buffer ($9000). `IS_FAKEPT = 1` builds it to test in VICE (drive 10, VICE's host folder, as a partitioned drive).
- **Rows 5-20, the tests**, each with a check box (SPACE or a click), its time in seconds, bytes a second, and a note (files in a directory, `SAFE`/`BAD` for `@0:`, `E62` a drive's error, `SKIP` not allowed to write or write protected, `NOFL` the file it reads could not be written, `NAME` OPEN FIRST by the file's name, `STOP`, `-` no REU, `N/A` not for this drive or no TOD clock). Twenty-four tests: sixteen are shown at once, the list scrolls with the cursor (and to the test running), and **a scroll bar** at its right edge, column 39, as CHECKLIST's and Minibench's ([GUI.md](GUI.md)): the arrows scroll a line, the track a page, both repeating while held, the thumb is dragged; scrolling does not move the cursor (the keys bring it back into view).
- **Only what is not known yet is checked** (0.13; the user: "fix it so that it runs only the tests you don't know about. you can put it in the build, no need to bother with files"). At the start, and when the drive is switched, the program works out its setup: the drive's kind from what it says (`1541`, `1571`, `1581`, `SD2IEC`, `ULTIMATE` in its text; else none), JiffyDOS, an Ultimate (its command interface answers). The tests already measured for that setup start unchecked, their figure shown in grey (a time, or bytes a second); the others are checked. The figures are built in: `tools/speedknown.py` makes `build/speedknown.inc` from `tools/speedchart.py`'s numbers and its own table of the rest of [SPEED.md](SPEED.md)'s (VICE's 1541 and 1581 stock: all sixteen old tests; the U64's 1541, 1581 and sd2iec, stock and JiffyDOS: LOAD, SAVE, READ PRG, READ SEQ, WRITE SEQ). `SAVE @0:` is never checked by itself, as before. Every test known: `ALL KNOWN HERE` on the status line, none checked. A new measurement: into speedchart.py (or speedknown.py's `MORE`), then `make`.
- **Row 22, the build**: the name of the disk the program was loaded from (`run64 YYMMDDHHMM`: the time the disk was made); row 23 where the results go.

Keys: **T** TEST, CRSR up and down (or the scroll bar, with the mouse), SPACE checks, **RETURN** (or R) runs the cursor's test alone, **A** runs the checked ones, **S** saves the results, **E** sends them to the Ultimate, **P** the next partition, **I**, **U**, **D**, **N** [a group](#the-tests), Q / RUN/STOP / C= + Q / the close box quit (asking when the results are not saved). RUN/STOP during a run stops it.

## The tests

In this order; each makes the files it needs and a run scratches them before and after (`S0:SPEEDTEST.*`: nothing of the user's is touched). Before the first write on a drive the status line asks `WRITE SPEEDTEST.* ON DRIVE n? Y/N` (once a session); N, or a write-protected disk (`26,WRITE PROTECT ON`), skips the tests that write (`SKIP`). **One test's error does not skip the others**: only `26` stops the writes (the Ultimate's own DOS answers a scratch that matches nothing with `62`), and a test that reads a file that could not be written says `NOFL` (`NO FILE` in the results), without trying to write it again in that run.

| Test | What is timed |
| --- | --- |
| DIR FULL `$` | the directory read as a file (secondary address 0, the BASIC listing the drive makes) by CHRIN, to its end; its files counted |
| DIR NONE `$:Q#Q` | the same with a pattern no file has: the header and BLOCKS FREE |
| DIR ONE `$:NAME` | one name: the directory's last file |
| OPEN FIRST `*` | opening `*` and reading its first byte. A drive that answers `62` to `*` while its directory has files (the Ultimate's own DOS: its folder's first entry was not a file) gets the first PRG, SEQ or USR in the listing opened by its name instead, noted `NAME` (`BY NAME` in the results) |
| OPEN LAST | opening the directory's last file and reading its first byte: the last PRG, SEQ or USR in the listing, whatever comes after it (DEL separators, folders, REL files), opened with its own type (`0:NAME,S`) and secondary address 2 (`0:NAME` with secondary address 0, a LOAD, gives 64 FILE TYPE MISMATCH on the stock KERNAL). The names come from a directory read of their own (not timed) |
| SAVE PRG | KERNAL SAVE of 16 KB (16386 bytes with the address) |
| LOAD PRG | KERNAL LOAD of it to the buffer (secondary 0), then compared |
| READ PRG CHRIN | the same file read byte by byte (OPEN, CHKIN, CHRIN to the end) |
| WRITE SEQ, READ SEQ | 16 KB written byte by byte (CHROUT) as SEQ, then read back |
| WRITE USR, READ USR | the same as USR |
| READ SEQ TOD | READ SEQ again, **timed by CIA 1's TOD clock** with CIA 2's timers not running (the serial port is on CIA 2): the TOD's tenths are calibrated against CIA 2's cycles first (not timed; whatever the TOD's 50/60 Hz setting), the read starts on a tenth's edge, half a tenth is added at its end. Resolution a tenth of a second (0.12 s when the TOD counts 60 Hz on a 50 Hz machine, as in VICE), about 0.3% of a 30 s read |
| READ SEQ BLANK | that, and the **sprites off and the screen blank** (no badlines, no sprite DMA: the VIC steals no cycles); the screen goes blank while it runs |
| READ SEQ BARE | that, and **no IRQ at all** (CIA 1's timer IRQ off: the KERNAL's IRQ does not run; RUN/STOP is not seen until it ends) |
| WRITE SEQ BARE | WRITE SEQ the same BARE way (as `SPEEDTEST.WSB`) |
| SAVE @0: PRG | (not checked at the start) `@0:` save with replace over our own file; then checked: the drive's answer, the file loaded back and compared, one `SPEEDTEST.PRG` in the directory, the blocks free as before: **SAFE** or **BAD**, the drive's `@0:` capability ([SYS.md](SYS.md#capabilities)) |
| FIND DIR | SPEEDTEST.SEQ's first track and sector looked up in the directory's own blocks (SPEED.md, [Patching in place](SPEED.md#patching-in-place)): the buffer channel opened (`OPEN 5,dev,5,"#"`), `U1` of the first directory block, its link read, then each entry's type, track, sector and name (19 bytes from +2; `B-P` to each after the first), the next block by the link, to the file. Where the directory starts comes from the disk's header (40/0 with `D` at +2: a 1581's; else 18/0 with `A`), read before and not timed. Shown: the track/sector found and the entries looked at |
| FIND OPEN M-R | the same answer the drive's way: the file opened for reading (and the error channel read), then `M-R` of $18/$19, the last block header a 1541 or 1571 read: the file's first block. Compared with FIND DIR's: `SAME`, or `DIFF`. A 1581, an sd2iec, anything else: `N/A` |
| PATCH 8 BYTES | `PATCHED!` over the file's first 8 bytes, in place: the buffer channel, `U1` of the first block, `B-P` to 2, 8 bytes PRINTed (CHROUT), `U2`, closed. Then, not timed, the file read back: 16384 bytes, the 8 changed, the rest as written: `OK` or `BAD` |
| REWRITE SEQ | the same change (`REWRITE!`) the usual way: the file read whole (CHRIN), the 8 bytes changed in memory, scratched, written whole again (CHROUT); then read back as PATCH's |
| REU FETCH / STASH 64K | four 16 KB DMA transfers each way, bank 0; a stash puts back what was fetched just before, so the REU's contents (xdos64's) stay |
| CPU COPY 16K | `lda abs,x / sta abs,x / inx / bne`, 16 KB |

**Four groups of their own** (0.20; the user: "test the speed of disk vs image", "put the other speed tests we had in there too"), each run whole by its key:

| Key | Test | What is timed |
| --- | --- | --- |
| **I** | LOAD FOLDER, LOAD IMAGE | BALLS (14 KB) by LOAD from the installed `//RUN64/APPS/`, then from `//RUN64/RUN64-MAIN.D81/` ([INSTALL.md](INSTALL.md#one-folder-with-images-in-it)): on the drive chosen, 10 for the Ultimate's; `E62`: not there |
| | OPEN FOLDER, OPEN IMAGE | the same two only opened, a byte read: what finding it costs |
| **U** | ULT WRITE, OPEN, READ, TO REU | 16 KB in the Ultimate's own file system, past the drive ([FILEAPI.md](FILEAPI.md#next)); the last by `LOAD_REU`, bank 0 put back after |
| | ULT READ TURBO | the read at the turbo: wrong bytes (`BAD`) are what ULTSPEED saw |
| **D** | ULT TO REU, and 15 more | the Ultimate's drive past the serial bus: [below](#d-the-ultimates-drive-past-the-bus) |
| **N** | NET CONNECT, THERE+BACK, 1 KB | the network, with `make netspeed` running on a computer, whose address is typed once ([WWW64.md](WWW64.md#netspeed)): the connect; a byte there and back, the mean of 16; 1 KB asked for, the mean of 8 |
| | NET READ 256, 512, 880, TURBO; NET SEND | 16 KB in answers of so many bytes; sent, 512 a command |

No connection: the Ultimate's own words on the status line and in the results, and the other N tests are left out.

Every byte is checked. No Ultimate, or no turbo: `N/A`. U's are checked at the start on an Ultimate, I's and D's on its own drive, N's never. `make nettest` runs U's, D's and N's routines against a stand-in for the Ultimate.

### D: the Ultimate's drive past the bus

0.21, for [FASTDISK.md](FASTDISK.md): the Ultimate's software IEC drive has commands of its own for LOAD, SAVE and its open files, through the command interface. Whether they work, how fast, and what they cannot do. Only on that drive (10 for most); on others `N/A`. In the partition chosen (**P**), in the drive's current folder; most of the time is the checking.

**TEST** (T) is all of it in one click: it goes to the Ultimate's own drive, runs U's and D's tests, and for comparison SAVE, LOAD and READ PRG and I's four over the bus, and sends the results. It asks nothing: it writes only its own SPEEDTEST files. RUN/STOP ends it, and then nothing is sent.

| Test | What is timed, what is checked |
| --- | --- |
| DIRECT LOAD | SPEEDTEST.PRG (16 KB) loaded; compare with LOAD PRG |
| DIRECT LOAD*50, LOAD*50 TURBO | 50 times, at 1 MHz and at the turbo, each time every byte; the time is the last one's |
| DIRECT SAVE | 16 KB saved; loaded back over the bus |
| SAVE OVER IT | the same name again with other bytes: must be refused, the old file untouched |
| DIRECT FOLDER, IMAGE | BALLS, as I's LOAD FOLDER and LOAD IMAGE: the same bytes as over the bus? |
| DIRECT P* | the file by the pattern `SPEEDTEST.P*` |
| DIRECT $ | a directory: the same as over the bus? |
| DIRECT NO FILE | a name that is not there: how soon it says so |
| DIRECT TO D800, F100 | 256 bytes under the I/O and under the KERNAL: the note says where they went, `RAM` or `I/O`. What was there is put back |
| DIRECT READ | the file opened over the bus, read through the interface |
| READ ON FROM | 100 bytes of it over the bus, then the rest through the interface: does it go on at the right place? |
| DIRECT WRITE | opened over the bus, written through the interface, loaded back over the bus |

Each of them, and ULT TO REU, has a second line in the results, `=` and 12 bytes (`cmds/ishowspeed_d.inc` says which), which `tools/speedread.py` puts into words: the drive's status, where the file ended, the jiffies gone by (fewer than the time: the C64 stood still), how many bytes were wrong, the first one's place, what it was and what it should be.

The code runs at $C000-$C7FF; the 12 bytes of each test are kept under BASIC's ROM.

**The BARE rows** are there to find out why reading and writing byte by byte with JiffyDOS is so much slower than JiffyDOS's own figures ([SPEED.md](SPEED.md#jiffydos-byte-by-byte-why-so-slow)): READ SEQ against READ SEQ TOD tells whether CIA 2's timers running matter, TOD against BLANK the VIC (the pointer's sprite, badlines), BLANK against BARE the IRQ. On a stock drive all four read alike.

**Timing**: CIA 2's timers A (counting cycles) and B (counting A's underflows) chained into a 32-bit cycle counter (CIA 2's timers are free unless RS-232 is in use; their NMIs are turned off and their control registers given back on quitting). Cycles become seconds with PAL's 985248 Hz or NTSC's 1022727 Hz. During a test the KERNAL's own IRQ runs (CIA 1's timer: the keyboard, the clock), with the screen on, as in normal use; byte tests are timed from OPEN to CLOSE.

## The results: SPEED.RES

**S** appends the table to `SPEED.RES`, a SEQ text file (PETSCII, capitals, as the release list, RELEASE.CHK) on the drive the program was loaded from (written new when it is not there): one block a run, so several drives and machines collect in one file.

```
ISHOWSPEED V0.04  BUILD RUN64 2612121530
MACHINE PAL  JIFFYDOS NO  REU YES
DRIVE 8  CBM DOS V2.6 1541
DIR FULL $      1344 B  3.576 S  375 B/S  3523571 CYC  40 FILES
OPEN FIRST *    0.480 S  473898 CYC
LOAD PRG        16386 B  42.156 S  388 B/S  41535031 CYC
SAVE @0: PRG    16386 B  56.796 S  288 B/S  55958767 CYC  @0: SAFE
READ SEQ        ERROR 62
END
```

**E (SEND)** writes the same text into the Ultimate's own file system, `/SD/RUN64/RESULTS/SPEED-REL-nnn.RES` (`common/usave.inc`, as CHECKLIST's SEND; REL run64's release, `SPEED-0.58-001.RES`; the build, the disk's name, is in the results), for `tools/u64get.py` to fetch; the status line says the file's name (`SENT: SPEED-0.58-001.RES`); without an Ultimate it says so.

`tools/speedread.py DISK.d81` (or `.d64`, or the file itself, as u64get.py calls it) prints a markdown table, one row per drive and test, the figure in the Stock or the JiffyDOS column as the machine said; `--setup TEXT` adds a first column (where it was measured), `--raw` prints the file as text.

## Measured

The figures are in [SPEED.md](SPEED.md) (VICE 3.8 first; the user's machines when the file comes back).
