# ISHOWSPEED: how fast is this disk?

ISHOWSPEED (`cmds/ishowspeed.s`, version 0.07; the user's name for it) is the measuring program [SPEED.md](SPEED.md)'s "To measure" asked for: it times what programs do with a drive (directories, opening, LOAD, SAVE, reading and writing byte by byte) and, for comparison, the REU and the CPU, and writes the figures to a file that comes back to us. `tools/speedread.py` turns the file into a table for SPEED.md. On the .d81 only (the .d64 is full).

<img src="img/screens/ishowspeed.png" alt="ISHOWSPEED: a run on a stock 1541 in VICE" width="640">

## The screen

The gui64 skin (chars14_mac, the title bar with the close box, buttons on row 1, the status line), light and dark.

- **Row 1**: RUN, ALL, SAVE, SEND, QUIT, and the drives **8 9 10 11** (the one tested lit; keys 8 9 0 1). A drive that is not there is not switched to: the status line says `NO DRIVE 9` and the drive stays (checked first with LISTEN and its status, as the file chooser does: the KERNAL would wait for it for ever).
- **Row 2, the machine**: PAL or NTSC, JiffyDOS (in the C64's KERNAL) yes or no, a REU, a C128: `app_caps` from `sys_init` with `APP_DETECT` ([SYS.md](SYS.md#capabilities)).
- **Row 3, the drive**: what it says it is, no drive code, in this order: the command channel's first answer when it is the power-on message (`73,CBM DOS V2.6 1541,00,00`); the ROM's own text read with `M-R` where CBM DOS keeps it ($E5B7 in a 1541 or 1571, $A6DB in a 1581) when it starts `CBM DOS`, or has `JIFFY` in it (shown as `1541 JIFFYDOS` or `1581 JIFFYDOS`); then `UI` is sent (a soft reset; its answer read half a second later) and taken when it is a `73`; then any printable text of 6 characters or more at those two ROM places; else the answer to `UI` exactly as it came (e.g. `31,SYNTAX ERROR,00,00`; on screen the first 29 characters, up to 38 in the results' `DRIVE` line), so a drive nothing recognises still tells us what it said. (Before 0.03 that case was `?`: the user's U64 with JiffyDOS showed `drive 8 ?`.) In VICE: a 1541 `CBM DOS V2.6 1541`, a 1581 `CBM DOS V10 1581` (`COPYRIGHT CBM DOS V10 1581` when the program finds the power-on message), disk traps `VIRTUAL DRIVE EMULATION V3.5`, the filesystem device `VICE FS DRIVER V2.0`.
- **Rows 5-20, the tests**, each with a check box (SPACE or a click), its time in seconds, bytes a second, and a note (files in a directory, `SAFE`/`BAD` for `@0:`, `E62` a drive's error, `SKIP`, `STOP`, `-` no REU).
- **Row 22, the build**: the name of the disk the program was loaded from (`run64 YYMMDDHHMM`: the time the disk was made); row 23 where the results go.

Keys: CRSR up and down, SPACE checks, **RETURN** (or R) runs the cursor's test alone, **A** runs the checked ones, **S** saves the results, **E** sends them to the Ultimate, Q / RUN/STOP / C= + Q / the close box quit (asking when the results are not saved). RUN/STOP during a run stops it.

## The tests

In this order; each makes the files it needs and a run scratches them before and after (`S0:SPEEDTEST.*`: nothing of the user's is touched). Before the first write on a drive the status line asks `WRITE SPEEDTEST.* ON DRIVE n? Y/N` (once a session); N, or a write-protected disk (`26,WRITE PROTECT ON`), skips the tests that write.

| Test | What is timed |
| --- | --- |
| DIR FULL `$` | the directory read as a file (secondary address 0, the BASIC listing the drive makes) by CHRIN, to its end; its files counted |
| DIR NONE `$:Q#Q` | the same with a pattern no file has: the header and BLOCKS FREE |
| DIR ONE `$:NAME` | one name: the directory's last file |
| OPEN FIRST `*` | opening `*` and reading its first byte |
| OPEN LAST | opening the directory's last file and reading its first byte: the last PRG, SEQ or USR (our disks end with a DEL separator: the file before it), opened with its own type (`0:NAME,S`) and secondary address 2 (0.12; before, `0:NAME` with secondary address 0, a LOAD: 64 FILE TYPE MISMATCH or 62 on the stock KERNAL; JiffyDOS let it through) |
| SAVE PRG | KERNAL SAVE of 16 KB (16386 bytes with the address) |
| LOAD PRG | KERNAL LOAD of it to the buffer (secondary 0), then compared |
| READ PRG CHRIN | the same file read byte by byte (OPEN, CHKIN, CHRIN to the end) |
| WRITE SEQ, READ SEQ | 16 KB written byte by byte (CHROUT) as SEQ, then read back |
| WRITE USR, READ USR | the same as USR |
| SAVE @0: PRG | (not checked at the start) `@0:` save with replace over our own file; then checked: the drive's answer, the file loaded back and compared, one `SPEEDTEST.PRG` in the directory, the blocks free as before: **SAFE** or **BAD**, the drive's `@0:` capability ([SYS.md](SYS.md#capabilities)) |
| REU FETCH / STASH 64K | four 16 KB DMA transfers each way, bank 0; a stash puts back what was fetched just before, so the REU's contents (xdos64's) stay |
| CPU COPY 16K | `lda abs,x / sta abs,x / inx / bne`, 16 KB |

**Timing**: CIA 2's timers A (counting cycles) and B (counting A's underflows) chained into a 32-bit cycle counter (CIA 2's timers are free unless RS-232 is in use; their NMIs are turned off and their control registers given back on quitting). Cycles become seconds with PAL's 985248 Hz or NTSC's 1022727 Hz. During a test the KERNAL's own IRQ runs (CIA 1's timer: the keyboard, the clock), with the screen on, as in normal use; byte tests are timed from OPEN to CLOSE. Not tested: drive U (the Ultimate's file system through `mb/ufs.inc`) is left for later.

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
