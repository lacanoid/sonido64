# Preferences: the system's and the shell's

**A plan (2026-12-12), not built.** PREFERENCES (`PREFERENCES.R64`) is the GUI app that sets and saves two kinds of preferences ([ROADMAP.md](ROADMAP.md)). What the user said: "its for system preferences and shell (minibench) preferences. minibench goes into its file. system preferences go somewhere safe, so they stick around after reboot."

## Two kinds, two places

| Kind | What | Kept in |
| --- | --- | --- |
| **The shell's** (Minibench) | its view (the short list), turbo (OFF, AUTO, ON), the sounds, where it comes back to | its own file, `MB64.CFG` ([RESOURCES.md](RESOURCES.md#program-files-app)); already written by Minibench 0.57 and later for its place |
| **The system's** | a few bytes, the same for every program: the colours, a control byte of enable bits | **the boot disk's boot sector** (below), copied where programs find it fast |

## The system's preferences: a few bytes, in the boot sector

The first run64 already keeps them there: its boot sector (track 1, sector 0, the C128's boot block; our disks carry it, `data/boot/bootsect.128`, the sector marked used in the BAM) has, after the name `RUN64` at byte 7, four bytes at **byte 17**, and run64's `c/config` (a BASIC program) reads them with `U1` and `B-P 2 17`:

| Byte | run64's name | What | On our disks now |
| --- | --- | --- | --- |
| 17 | `bootctl` | the control byte: `$80` 80 columns (the VDC), `$40` run in C64 mode | `$00` |
| 18 | `bootbgc` | the background colour | 6 |
| 19 | `bootfgc` | the text colour | 1 |
| 20 | `bootexc` | the border colour | 6 |
| 21- | | the program to boot, to a zero (`:*`) | `:*` |

They are very small on purpose, so they can be kept in small places. Proposed, to settle:

- **Keep the layout** (bytes 17-20 as run64 has them), so a run64 disk and ours agree; new settings go into **free bits of the control byte** first, then into a second control byte after the name's zero if more are needed.
- **One new bit (the user's first example): whether the shell loads the core (xdos64) by itself** at start when it is not there. Off by default (as now: xdos64 is run by hand).
- Others to think about: the theme (light or dark) as a bit, or taken from the colours; the sounds on or off; turbo's default.
- **Where programs read them**: read from the boot sector once, at the shell's start (one block from the drive the shell came from, `U1` and `B-P`, a fraction of a second); kept while the machine runs in a place that **survives a reset**: in the REU with xdos64 (a named block, as `MB64.STATE`), else the nucleus's page ($CFxx, beside the capabilities: survives a reset while the core is there). Without either, the shell reads the sector again after a reset.
- **PREFERENCES writes them back** to the boot sector with `U2` (only those bytes changed, the rest of the sector as read), on the drive the system booted from; a write-protected disk, or a disk without the sector (`CBM` and `RUN64` not found): it says so and keeps them for this session only.

Open: which settings are the system's and which each app's (the theme is the first to decide); whether drives without a boot sector (sd2iec's folders, drive U) keep them in a file at the root instead (sd2iec boots from a `bootsect.128` file there).
