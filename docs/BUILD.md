# BUILD: the Makefile and the disks' manifests

The user, 2026-12-19: "Makefile/build system is getting big and hairy, with many files listed. can we use some manifest files of what to put where, etc, so that this would be nicer?"

The `Makefile` builds the programs; **what goes on each disk, in which order, is the disk's manifest**, `disks/NAME.disk`, a plain text file. `tools/mkdisk.py` reads it and writes the image with `c1541` (in the manifest's order: the directory's order, what the user sees), then makes the folders' separators 0-block DEL entries (`tools/dirsep.py`) and prints the blocks free. With `--deps` it names the files the disk needs: the Makefile's rule for each disk is two lines (`DISK_NEEDS`, `DISK_MAKE`), so a disk is rebuilt when a file on it, or its manifest, changes, and only then. `--args` prints c1541's arguments, to check a change.

| Manifest | Image | On the Ultimate |
| --- | --- | --- |
| `main.disk` | build/sonido64.d81 | run64-main.d81 |
| `cli.disk`, `midi.disk`, `languages.disk`, `c128.disk` | build/NAME.d81 | run64-NAME.d81 |
| `plain.disk` | build/plain.d64 (its programs in build/plain) | run64-plain.d64 |

Groups that several disks share are `disks/NAME.group`, put in with `include`: `texts`, `help`, `bin` (the shells and commands), `c128` (C128 mode's programs), `system`, `langs` (the languages' folders). The main disk's last line, `install`, makes [`INSTALL.INF`](INSTALL.md#installer-as-built-001), the list INSTALLER copies by, from the files above it: a file added to the disk is in it.

## The manifest's lines

```
label "run64 cli,c1"           the disk's name and id; "$(VOLNAME)": run64 and the build time
boot bootcli.128 data/boot/autostart64.128    the C128 boot block (track 1, sectors 0 and 1)
file readme.pet readme.txt,u   one file: from, name on the disk[,s|u|p]
prg hello oops                 HELLO.PRG as HELLO, ...
r64 prefs sysinfo              PREFS.PRG as PREFS.R64, ...
each man_%.pet %.txt,s manual kling    a file per word (% the word); a word with * the stems it matches
glob languages/disk/apl/*.prg %        each match, sorted (% its stem); a name already on the disk is left out
folder tools                   a separator, ----TOOLS---- (---BENCHMARKS---: 16 characters at most)
folder                         the empty one, --------: the files after it at the top again
include system.group           a group's lines here
if DEV ... end                 when DEV is set (not empty or 0); if DISK=languages: on that disk only
```

A source with a `/` is from the repository's top (`data/midi/test/elytra.mid`), else built (`build/`, or `build/plain` for the plain disk). `#` starts a comment. The make variables a manifest can see: `DEV` (DRVPROBE on the DEV disks), `FEEDBACK` (FBLINE), `VOLNAME`, `DISK` (the manifest's name).

**A program to a disk**: its build rule in the Makefile as before (a command in `cmds/`: `CMD_PRGS`, [APPS.md](APPS.md)), then a line in the disk's manifest where it should show. A disk's own `-APPS` list is still made in the Makefile (`R64S`, `CLI_APPS`, `MIDI_APPS`, `PLAIN_R64S`).

## Checked when it came (2026-12-19)

Every disk built by the old Makefile and by the manifests, DEV=0 and DEV=1, FEEDBACK=0 and 1: c1541's arguments the same, word for word, and the images the same byte for byte but the header's build time and PLANETS (it holds the time it was assembled, `.time`).

Not in manifests: the programs' own rules (the build is per program, its sources, options and configs; a list of programs would save few lines, as most have their own options), the `-APPS` lists, KICK64's cartridges, xdos64 and the languages' builders.
