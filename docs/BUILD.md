# BUILD: the Makefile and the disks' manifests

The `Makefile` builds the programs (`make` alone lists what can be made, `make all` builds every program and the main disks); **what goes on each disk, in which order, is the disk's manifest**, `disks/NAME.disk`, a plain text file. `tools/mkdisk.py` reads it and writes the image with `c1541` (in the manifest's order: the directory's order, what the user sees), then makes the folders' separators 0-block DEL entries (`tools/dirsep.py`) and prints the blocks free. With `--deps` it names the files the disk needs: the Makefile's rule for each disk is two lines (`DISK_NEEDS`, `DISK_MAKE`), so a disk is rebuilt when a file on it, or its manifest, changes, and only then. `--args` prints c1541's arguments, to check a change.

| Manifest | Image | On the Ultimate |
| --- | --- | --- |
| `main.disk` | build/sonido64.d81 | run64-main.d81 |
| `cli.disk`, `midi.disk`, `lessons.disk`, `lang1.disk`, `lang2.disk`, `c128.disk`, `diag.disk` | build/NAME.d81 | run64-NAME.d81 |
| `plain.disk` | build/plain.d64 (its programs in build/plain) | run64-plain.d64 |

Groups that several disks share are `disks/NAME.group`, put in with `include`: `texts`, `help`, `bin` (the shells and commands), `c128` (C128 mode's programs), `system`, `lang1`, `lang2` (the languages' folders), `langsys`. The main disk's last line, `install`, makes [`INSTALL.INF`](INSTALL.md#installer-as-built-002), the list INSTALLER copies by, from the files above it: a file added to the disk is in it.

![From the source to your C64: programs, disk images, the Ultimate, folders](img/diagrams/build_path.svg)

![The disks, and what each is for](img/diagrams/disks_what.svg)

## The manifest's lines

```
label "run64 cli,c1"           the disk's name and id; "$(VOLNAME)": run64 and the build time
boot bootcli.128 autostart64.128    the C128 boot block (track 1, sectors 0 and 1)
file readme.pet readme.txt,u   one file: from, name on the disk[,s|u|p]
prg hello oops                 HELLO.PRG as HELLO, ...
r64 prefs sysinfo              PREFS.PRG as PREFS.R64, ...
each man_%.pet %.txt,s manual kling    a file per word (% the word); a word with * the stems it matches
glob languages/disk/apl/*.prg %        each match, sorted (% its stem); a name already on the disk is left out
folder tools                   a separator, ----TOOLS---- (---BENCHMARKS---: 16 characters at most)
folder                         the empty one, --------: the files after it at the top again
include system.group           a group's lines here
place apps kling.r64 prefs.r64  for INSTALLER: these, shown elsewhere on the disk, go into this folder (install ... help=man~: a whole folder under another name; ~: scratched loose in home)
if DEV ... end                 when DEV is set (not empty or 0); if DISK=lang1: on that disk only
```

A source with a `/` is from the repository's top (`data/midi/test/elytra.mid`), else built (`build/`, or `build/plain` for the plain disk). `#` starts a comment. The make variables a manifest can see: `DEV`, `OLD_TOOLS` (ULTSPEED, U64PROBE), `FEEDBACK` (FBLINE), `VOLNAME`, `DISK` (the manifest's name).

**A program to a disk**: its build rule in the Makefile as before (a command in `cmds/`: `CMD_PRGS`, [APPS.md](APPS.md)), then a line in the disk's manifest where it should show. A disk's own `-APPS` list is still made in the Makefile (`R64S`, `CLI_APPS`, `MIDI_APPS`, `LESSONS_APPS`, `DIAG_APPS`, `PLAIN_R64S`).

## Not in manifests

The programs' own rules (each has its sources, options and configs), the `-APPS` lists, KICK64's cartridges, xdos64 and the languages' builders. (2026-12-19: the manifests replaced the Makefile's file lists; every disk came out the same, byte for byte, but the build time.)

## Options

**`make config`** (`tools/config.py`) shows the build's options in a menu in the terminal: arrows choose and change, RETURN types a value, S saves, B saves and builds, R puts the standard back. What differs from the standard is kept in `config.mk` at the top of the repository (not in git), which the `Makefile` reads as `NAME ?= VALUE`: a setting on the command line (`make THEME=dark all`) or in the environment wins. Without the menu: `tools/config.py --show`, `--set THEME=dark`.

**Tests on the U64** (`U64_TESTS`, off unless switched on there): whether `make netspeed-run`, or an agent, may start programs on the user's C64, type on it and read its screen over the network. Off: nobody does. On: say first what will run, as each start resets the machine; only at the address set, never by looking for it.

| Option | What | Standard |
| --- | --- | --- |
| `THEME` | `light` or `dark`, for every program that can be both | each its own |
| `TITLE_COLOR` | the title bar in the ROM-font programs, 0-15 | each its own |
| `FEEDBACK` | the feedback line ([FEEDBACK.md](FEEDBACK.md)) | 1 |
| `MP_VIS` | MIDIPLAY's graphics and staff | 1 |
| `VI128_SEARCH` | VI128's searching: 0 text, 1 patterns, 2 REGEX's engine | 1 |
| `DU_PROFILE` | DISK UTILITY's PROFILE | 1 |
| `UTC_OFFSET` | PLANETS: hours the Ultimate's clock is ahead of UTC | 0 |
| `DEV` | the crash dump, the test tools | 1 for `make u64`, `u64-install` and `release`, else 0 |
| `OLD_TOOLS` | the test tools no longer needed (U64PROBE, ULTSPEED) on the diagnostics disk too | 0 |
| `XDOS_REU` | the REU's partitions ([XDOS.md](XDOS.md#partitions)) | XDOS the top two banks |
| `U64_HOST`, `U64_DIR` | the Ultimate's address, and its folder for the disks | none, `/SD/RUN64` |
| `U64_ASSIGNS` | the assigns `make u64-install` sets at start ([PLACES.md](PLACES.md#assigns-set-at-start)) | what it finds |
