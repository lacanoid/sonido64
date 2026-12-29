# The C128 boot block

Track 1, sectors 0 and 1 of every disk we make: a C128 started with the disk in drive 8 runs it by itself. A C64 ignores it (KICK64 reads its settings).

| Source | Becomes | What it does |
| --- | --- | --- |
| `bootsect.s` | sector 0, `build/bootsect.128`, at $0B00 | colours, 40 or 80 columns; loads the disk's first program (`:*`, RUN64) in burst mode and RUNs it |
| `autostart128.s` | sector 1, `build/autostart64.128`, at $0C00 | a C64 program's `SYS` meets the zeros left at $0800, a BRK: the program is moved to $0801, a cartridge's header put at $8000, then C64 mode |
| `autostart64.s` | the same sector | the C64's reset finds the header: BASIC's cold start, the program linked and RUN, with the C128 shell's command line if one was left at $0160 ([C128.md](../docs/C128.md#a-command-line-that-goes-on-in-c64-mode)) |

- **The settings**: byte 17 on, our preferences at 26, the disk's own shell at 240 ([PREFERENCES.md](../docs/PREFERENCES.md#the-systems-preferences-a-few-bytes-in-the-boot-sector)). `tools/bootprefs.py` writes them for each disk, PREFS changes them. The message `BOOTING RUN64...` has 5 letters: what comes after is at fixed places.
- **Room**: 45 bytes at the end of sector 0 (the shell's name in the last 16), none in sector 1.
- **CLI128** carries `autostart64.128` and starts C64 programs with it (`c128/go64.inc`).
- **DISKUTIL's BOOTBLOCK** puts both on any disk (`cmds/diskutil_boot.inc`), with one jump changed; the sources check that it stays in its place.

From [run64](https://github.com/lacanoid/run64/tree/master/boot) (commit 16a5c70), begun from Richard Halkyard's [128boot64](https://github.com/rhalkyard/128boot64). MIT: [LICENSE](LICENSE). Changed here: our names for the addresses; `autostart64.s` calls IOINIT, RAMTAS, RESTOR and CINT through the KERNAL's jump table.

## Ideas

- A LOAD that fails is not noticed: whatever is in memory is run. Say so, and stop.
- C128 mode by a held key or the 80-column key, with CLI128: one disk for both.
- xdos64 and the shell loaded in burst mode too, before C64 mode: the fastest start on a 1571 or 1581.
