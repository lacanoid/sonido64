# Fast disk access on the Ultimate

**`LOAD` is in the core** (xdos64 0.33, 2027-01-02; the user: "Fast LOAD first"); `SAVE` and the rest are proposed. The test before it (ISHOWSPEED 0.21, its button TEST, [key D](ISHOWSPEED.md#d-the-ultimates-drive-past-the-bus)) ran on the user's U64: [LOAD and SAVE work](#what-the-test-found). The core's own code: tested with a pretend Ultimate (`tools/fload_test.py`) and, over the bus, in VICE; not yet on the U64. Decided by the user: "we'll need to implement fast i/o (u64 stuff used in installer) in the core." Here: how, where the code goes, and how `LOAD` gets it.

## In short

- **Use the drive's own commands, not the installer's way.** The Ultimate's software IEC drive (drive 10 on the user's machine) also takes `LOAD`, `SAVE`, `OPEN` and reading through the command interface, past the serial bus. The names are the drive's own: its folder, its partitions, paths, disk images.
- **`LOAD` and `SAVE` first, for every program**, through the hook the core already has on them for the turbo. No program changes.
- **Small enough for the library under the KERNAL**: no library in the REU, and no REU needed.
- **Anything unusual goes over the bus**, as now.
- **Tested on the U64**: a program of 16 KB in 0.05 s instead of 1.8, 50 times right at 1 MHz and at the turbo.

## What we have

| | 16 KB | bytes a second |
| --- | ---: | ---: |
| `LOAD` over the bus | 1.84 s | 8,911 |
| `SAVE` over the bus | 5.48 s | 2,990 |
| byte by byte (CHRIN) | 9.97 s | 1,642 |
| the installer's way, read | 0.44 s | 36,950 |
| the installer's way, written | 0.45 s | 36,768 |
| a file into the REU by the Ultimate itself (`LOAD_REU`) | 0.024 s | 694,237, **bytes wrong** |

The user's U64, 2026-12-26 ([FILEAPI.md](FILEAPI.md#next)). The last row's fault was never found; its time shows what the card can do when no C64 program moves the bytes.

The installer asks where the file is (`GET_FATNAME`), opens it in the Ultimate's own file system and fetches it a byte at a time. In the core that would mean some 500 bytes and a library in the REU, and it does not do disk images, which the languages are on.

## The drive's commands

Target 5 of the command interface, from the firmware's `softiec_target.cc`; its own C64 KERNAL (`roms/c64rom/kernal/uci.s`) uses them for the same purpose.

| Command | What | Given |
| --- | --- | --- |
| `$10` LOAD_SU | opens the file, gives its load address | secondary address, verify, address, name |
| `$11` LOAD_EX | **puts the file into memory itself**, by DMA with the C64 stopped; or compares it (verify) | gives the end address |
| `$12` SAVE | writes memory to a file, by DMA | start, end, name |
| `$13`, `$14` | OPEN, CLOSE | channel, name |
| `$15` CHKIN | the channel's bytes, in packets of up to 256 | channel |
| `$16` CHKOUT | bytes to the channel | channel, bytes |

What that gives us:

- **No byte passes through the program**, so the turbo cannot spoil one.
- **The same channels as over the bus**, by the source: a file opened as now could be read by `$15`. Then `f_open` stays as it is and `f_read` alone gets faster.
- **Verify costs little**, so a test can check every load.

How fast, we do not know. It should be well above the installer's way, because nothing is copied by the 6510.

## `LOAD`, as built

The launcher, Bench, the shells and the programs all call the KERNAL's `LOAD`, which goes through its vector at $0330. xdos64 points that vector at its turbo guard, and again before each program it starts ([XDOS.md](XDOS.md#the-turbo)). There (`fl_e`, then `xf_load` in the library) it asks the drive first:

1. Is the drive the Ultimate's (`$DF1B`), the command interface there and idle?
2. `$10` with the name. Found: `$11`, done. Not there: error 4 at once, as the KERNAL says it.

**Over the bus instead**, as if nothing had been tried: another drive, `VERIFY`, no name or one over 127 characters, a file that starts below $0200 or from $CC00 up (the stack, the core itself), an empty file, no answer, any other answer.

- **Only where the turbo's hooks are**: a U64 whose turbo registers are on. A 1541 Ultimate II, and XDOS64O and XDOS64S, load as before.
- **A file that goes past $CBFF** overwrites the core while it loads, as it did with the turbo's guard.
- **The program cache** in the REU still comes first. A program that has the command interface in use keeps it: then the bus.
- **The switch**: PREFS, `FAST DISK`, until power-off (`KT_BUS` in `KEEP_TINY`; the boot sector's bytes are full, so it is not saved). SYSINFO says `SOFTWARE IEC DRIVE 10, DIRECT`.
- **A `LOAD` typed in BASIC** says `LOADING`, without `SEARCHING FOR`.

`SAVE` would go the same way, by `$12`.

**Assigns** come free where the name is already resolved (CLI, Bench, `f_open`). Assigns in every `LOAD` stay a question of their own ([XDOS.md](XDOS.md#builds)).

## Where the code went

- **The library**: 11 bytes are left of its room in the normal build, 79 in the developer build. `SAVE` and `f_read` need more: the next step starts with making room.
- **The developer build's RESTORE dump** is in the REU now (`DNLIB`, two pages after the assigns', 0.33), so without an REU there is none, as before.
- **The stub's page** is full. Its 14 bytes for the hook came from `xl_fail`, which went into the library (`xl_put`).

## Who gains

Times over the bus at 8,911 bytes a second, without the search:

| | Bytes | Now |
| --- | ---: | ---: |
| HARMONIX | 40,401 | 4.5 s |
| APL | 34,215 | 3.8 s |
| COBOL | 30,451 | 3.4 s |
| CBASIC | 27,259 | 3.1 s |
| Bench | 21,877 | 2.5 s |

- **With `LOAD`**: every program's start; songs, pictures and sources that are loaded whole; the languages out of `RUN64-LANG1.D81` too.
- **With `SAVE`**: txed64, `MAKE` in the languages, the songs.
- **With `f_read`**: FORTRAN's and COBOL's files, MIDIPLAY, txed64, READ. They read byte by byte or in small blocks, so they may gain most.
- **Not**: drives 8 and 9, VICE, a plain C64, C128 mode. They stay exactly as they are.

## What the test found

The user's U64, drive 10 on the SD card, 2027-01-02; 16 KB unless said:

| | Over the bus | The drive's commands |
| --- | ---: | ---: |
| `LOAD` | 1.835 s | **0.046 s**; 50 loads, each right; turbo 0.032 s |
| `SAVE` | 28.8 s (5.5 s on 2026-12-26: not explained) | **0.173 s** |
| a program in a folder, 14 KB | 1.691 s | 0.136 s |
| a program in a `.D81`, 14 KB | 1.682 s | 0.126 s |
| `P*`, `$` | | as over the bus |
| no such file; a file that exists | | 62; 63 |
| written to a channel (`$16`) | | 0.513 s, right |
| **read from a channel (`$15`)** | 26.9 s (CHRIN) | **wrong**: nothing after the first packet |

- **Loaded to $D800 it goes into the I/O**: a file that reaches $D000-$DFFF goes over the bus. Under the KERNAL it goes into the RAM.
- **The C64 stands still** for 1 to 8 jiffies a load: music stumbles shortly.
- **`f_read` cannot use `$15` as tried.** The installer's way reads 39,082 bytes a second, 222,640 in turbo; or the fault is in our test.
- **`LOAD_REU` gave the right bytes** this time, 0.033 s.

## What was to be found out

| Question | If not |
| --- | --- |
| Is a file loaded 50 times right each time, at 1 MHz and at the turbo? | no fast `LOAD` |
| How long does it take? Slower than the installer's way? | the installer's way, in the REU |
| A path, a pattern (`NAME*`), a file inside a `.D81`, another partition? | those over the bus |
| `LOAD"$",10`? | over the bus |
| What is loaded at $D000-$FFFF, under the I/O and the ROMs? | those over the bus |
| Does music go on, with the C64 stopped meanwhile? | said in the docs |
| A file opened over the bus, read by `$15`: the right bytes, and from the right place after part of it? | `f_open` too has to use the interface |
| Why `LOAD_REU` gives wrong bytes: the first wrong one and how many | left alone |

## SEQ and USR files

The user, 2027-01-02: "could we use it to speed up SEQ and USR file reads and writes too?" Yes; three ways, by what the test showed:

| | How | 16 KB now | then | |
| --- | --- | ---: | ---: | --- |
| a whole file into memory (txed64, READ, songs, the languages' sources) | `$10` and `$11`, as `LOAD`: the "address" in `$10`'s answer is the file's first two bytes, `$11` puts the rest behind them | 10-27 s | about 0.05 s | the commands work; not tried with SEQ |
| read bit by bit (FORTRAN's and COBOL's data, `f_read`) | the installer's way, or `$13`, `$15` | 10-27 s | 0.4 s, turbo 0.07 s | the installer's way works; `$15` gave nothing for a file opened over the bus: to be tried with `$13` |
| written bit by bit (`f_write`) | `$16` | 5-29 s | 0.5 s | works |

In `f_open`, `f_read` and `f_write`, so every program that uses them gains without a change; one that reads by `CHRIN` itself does not. The library is full, so this code goes into the REU, or room is made first.

**Two buffers** (the user: "a tiny buffer in the core and a bigger one in reu, perhaps?"):

- **With an REU**: a partition holds the next part of the file, or all of it. The Ultimate can fill it itself (`LOAD_REU`, 16 KB in 0.033 s; right in this test, wrong in the one of 2026-12-26, so each byte is to be checked first). A block goes from there to the program by DMA; single bytes through the small buffer.
- **The small one in the core**, for single bytes and for writing: full, it goes to the drive in one `$16`. Its place is to be found: the exchange area has none free.
- **Without an REU**: the small one alone, filled a packet at a time.
- **Bytes in the REU** (the user: "a use case for special REU I/O functions which handle bytes"): `rx_put` and `rx_get` move whole pages; the REU itself moves any number of bytes. One pair of calls, N bytes at position P of a block, to or from an address, would serve this buffer, the [string store](XDOS.md#the-ebr) and records of files alike. To be built first, then the files on it.
- **As a driver** (the user: "page swaps in and becomes a driver, stays resident. then it can be called repeatedly without having to swap in each call"): the first `f_open` puts a file driver, its code and the small buffer, into a free [driver page](XDOS.md#device-drivers) ($C800-$CBFF). It stays there, so a byte costs no transfer, and a block only its own bytes. While a file is open it is marked in use (`DRV_BUSY`) and nothing may take its page.
- **"One needs to be careful with this"**: a program that crashes or never closes would hold the page for good, so the launcher sends what is unwritten and clears the mark when a program ends. A program that uses those pages itself (letter `E`) goes without the driver: over the bus.
- **The driver pages shared with the editor** (the user: "DRIVER0-DRIVER3 areas could actually be shared between the editor and core/xdos. with in use bits and allocation bitmap this could be managed"): who needs a page asks `DRV_MAP`, takes a free one, else one that is not in use. The editor's parts can be fetched again at any time, so they give way; a driver with an open file does not. One routine in the core for everybody, so nobody takes a page on their own.
- **Empty by default** (the user: "by default, DRIVER0-DRIVER3 should remain unused"): nothing is put there at a start. The file driver comes with the first file opened through `f_open` and its page is free again when the last one is closed; without a free page, the bus.
- **To settle**: two files open at once; a file changed while it is buffered; what was written but not sent when a program ends without closing.

## Steps

| Step | What | Shown by |
| --- | --- | --- |
| 1, built | **A test** in ISHOWSPEED (key D, the diagnostics disk): the table above, each load verified; the report sent as the others are | the user's U64 |
| 2, built | `LOAD` in the core; the developer build's dump moved | the same programs start faster; LOAD PRG in ISHOWSPEED |
| 3 | `SAVE`, each new file read back in the developer build | |
| 4 | bytes in the REU; then `f_read` and `f_write` with the file driver ([above](#seq-and-usr-files)) | FORTRAN's and COBOL's file tests |
| 5 | INSTALLER by these commands, its own code out | |

The switch in PREFS (`FAST DISK`, on) goes back to the bus if something looks wrong.

## Decided with `LOAD`

The drive's own commands; `LOAD` for every program; the code in the library, so it works without an REU; the developer build's dump in the REU; silent.

Sources: [softiec_target.cc](https://github.com/GideonZ/1541ultimate/blob/master/software/io/command_interface/softiec_target.cc), [uci.s](https://github.com/GideonZ/1541ultimate/blob/master/roms/c64rom/kernal/uci.s), [the target's manual](https://github.com/GideonZ/1541ultimate/blob/master/doc/uci_softiec_target_v1.0.pdf) (not read yet).
