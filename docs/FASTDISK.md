# Fast disk access on the Ultimate: a proposal

**Proposed** (2027-01-01); step 1, the test, is built: ISHOWSPEED 0.21, its button TEST, [key D](ISHOWSPEED.md#d-the-ultimates-drive-past-the-bus). In the core nothing yet. Decided by the user: "we'll need to implement fast i/o (u64 stuff used in installer) in the core." Here: how, where the code goes, and how `LOAD` gets it.

## In short

- **Use the drive's own commands, not the installer's way.** The Ultimate's software IEC drive (drive 10 on the user's machine) also takes `LOAD`, `SAVE`, `OPEN` and reading through the command interface, past the serial bus. The names are the drive's own: its folder, its partitions, paths, disk images.
- **`LOAD` and `SAVE` first, for every program**, through the hook the core already has on them for the turbo. No program changes.
- **Small enough for the library under the KERNAL**: no library in the REU, and no REU needed.
- **Anything unusual goes over the bus**, as now.
- **First a test on the U64**: VICE cannot show any of this, and all that is said below about these commands is read from the firmware's source, not tried.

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

## `LOAD` and `SAVE`

The launcher, Bench, the shells and the programs all call the KERNAL's `LOAD`, which goes through its vector at $0330. xdos64 points that vector, and `SAVE`'s, at its turbo guard already, and again before each program it starts ([XDOS.md](XDOS.md#the-turbo)). There we ask first:

1. Is the drive the Ultimate's (`$DF1B`), the command interface there and idle? Else the bus.
2. `$10` with the name. Found: `$11`, done. Not found: error 4 at once, as the KERNAL says it.
3. Any other answer, or none in time: the bus, as if nothing had been tried.

The program cache in the REU still comes first. A program that has the command interface in use itself keeps it: then the bus.

**Assigns** come free where the name is already resolved (CLI, Bench, `f_open`). Assigns in every `LOAD` stay a question of their own ([XDOS.md](XDOS.md#builds)).

## Where the code goes

Estimates, from the size of the routines we have:

| | Bytes |
| --- | ---: |
| `LOAD` and `SAVE`, in the library; sending a command is there already (`uci_cmd`) | about 150 |
| `SEARCHING`, `LOADING` for a `LOAD` typed in BASIC | about 40 |
| `f_read` | about 80 |
| the way from the hook into the library, in memory seen with the KERNAL in | about 15 |

- **The library has 282 bytes left**: enough.
- **The developer build, which `make u64` makes, has 2.** Its RESTORE dump takes the rest. I would move that into the REU, beside SULIB, before anything else.
- **The 15 bytes are the tight spot**: the stub's page is full, and 3 are free before it. First candidate: `xl_fail`, 16 bytes there, which looks for a language in its folder after a failed `LOAD`.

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

## To find out on the U64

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

## Steps

| Step | What | Shown by |
| --- | --- | --- |
| 1, built | **A test** in ISHOWSPEED (key D, the diagnostics disk): the table above, each load verified; the report sent as the others are | the user's U64 |
| 2 | `LOAD` in the core; the developer build's dump moved | the same programs start faster; LOAD PRG in ISHOWSPEED |
| 3 | `SAVE`, each new file read back in the developer build | |
| 4 | `f_read` and `f_write` | FORTRAN's and COBOL's file tests |
| 5 | INSTALLER by these commands, its own code out | |

After each step a switch in PREFS (`FAST DISK`, on) lets the user go back to the bus if something looks wrong.

## To decide

| Question | Proposed |
| --- | --- |
| The drive's own commands, or the installer's way? | the drive's own; the installer's if the test says no |
| `LOAD` for every program, or only for those that ask? | every program |
| In the library or in the REU? | the library: then it works without an REU |
| The developer build's dump into the REU? | yes |
| Silent, or shown? | silent; SYSINFO says `DRIVE 10: DIRECT` |

Sources: [softiec_target.cc](https://github.com/GideonZ/1541ultimate/blob/master/software/io/command_interface/softiec_target.cc), [uci.s](https://github.com/GideonZ/1541ultimate/blob/master/roms/c64rom/kernal/uci.s), [the target's manual](https://github.com/GideonZ/1541ultimate/blob/master/doc/uci_softiec_target_v1.0.pdf) (not read yet).
