# RUN64: a tiny boot program for the C64

**Named RUN64 since 0.70** (was BOOT64; the user, 2026-12-13: "rename boot64 to run64 and use the build version"): the file `run64`, `cmds/run64.s`; its line on the screen says the release it was built with (`RUN64 0.70`, from `RELEASE`), not a version of its own.

**KICK64**, the boot cartridge, does the same work from ROM: steps 3-5 are `common/runboot.inc`, shared ([CARTRIDGE.md](CARTRIDGE.md#kick64-the-boot-cartridge-built)).

**0.01 is built** (2026-12-12, the user: "make a simple implementation so we can see how well it integrates"): `cmds/run64.s`, 1.2 KB (5 blocks), the first file on both disks, Minibench (UBENCH) second. What it does and does not do yet is in [RUN64 0.01](#run64-001-what-is-built); the rest of this page is the plan.


The user, 2026-12-12: "a tiny boot program for c64 without jiffydos which could run some initial test and provide a turbo loader, perhaps load preferences. should be small. turbo loader could actually be in another file if that helps."

The disk's first file (what `LOAD"*",8,1` loads) becomes RUN64, small, instead of the shell itself. It:

1. **Takes the colours as they are** (the system's default colours, [PREFERENCES.md](PREFERENCES.md)) and **tests the machine** once (`common/detect.inc`: PAL or NTSC, C128, REU, JiffyDOS, the Ultimate; the drive it was loaded from), filling the capabilities in the nucleus's page as xdos64 does, so the shell and the apps need not test again.
   **First, which machine at all.** The first run64's `c/uname` (BASIC) tells it by the reset vector's low byte (`LDA $FFFC`, from a 7-byte routine at 320, RAM on every one of them):

   | `$FFFC` | Reset | Machine |
   | --- | --- | --- |
   | `$E2` | $FCE2 | a C64 (or a C128 in C64 mode); a C64 DTV if `$D040` reads other than 255 with `$D03F` set to 1 |
   | `$22` | $FD22 | a VIC-20; its memory from where BASIC starts (`PEEK(44)`: 4 unexpanded, 18 with 8 KB or more, else +3 KB) |
   | `$F6` | $FFF6 | a C16 or Plus/4 |
   | `$3D` | $FF3D | a C128 in its own mode |

   On anything but a C64, RUN64 says so (`RUN64 NEEDS A C64`) and stops instead of crashing: our disk may well be loaded on a VIC-20 or a Plus/4. So its BASIC line and first instructions must run on all of them. The DTV could get a `CT_` bit of its own (`$20` is free in `CAP_TYPE`). (uname also finds a VIC-20's Mega-Cart and its sjload, with its own names for each.)
2. **Loads the preferences**: the system's few bytes (the boot sector, or a small file), with what no test can find out (VICE).
3. **Uses a fast loader when there is none** (no JiffyDOS in the C64) and the preferences allow it, from **its own file** (FASTLOAD, loaded only when needed, so RUN64 stays a few blocks).
4. **Loads the shell** (Bench, or the program the preferences name; with it the core when the preferences say so), fast, **and hands control to it**. RUN64 and its loader are used **once** (the user: "loader loads only once and then handles control to shell"): nothing of them stays in memory, every place is the shell's and the programs' again.

## RUN64 0.01: what is built

1. **Which machine.** Two BASIC lines: `0 IF PEEK(65532)<>226 AND PEEK(791)<>12 THEN PRINT"RUN64 NEEDS A C64":END`, `1 SYS 2xxx`. BASIC, so it runs wherever a VIC-20 or a Plus/4 puts the program (`LOAD"*",8` relocates it to their BASIC start; a SYS address would be wrong there). `PEEK(791)=12`: a C128 booted by run64's boot sector (its BRK vector at $0C00, `autostart64`); its `SYS` finds the zeros the boot sector left at $0800-$08FF, a BRK, and autostart64 copies RUN64 into C64 mode and runs it (as it did Minibench's `SYS` before). A C128 in its own mode not booted from our disk says `RUN64 NEEDS A C64`.
2. **The machine's quick tests** (`common/detect.inc`'s `det_mach`: PAL or NTSC, C128, JiffyDOS, the REU). **Not kept**: the capabilities' place is the nucleus's page, which only xdos64 sets up and protects; without the core there is none, so the shell and the apps test as before. Kept for RUN64's own choices later (the fast loader: JiffyDOS or not).
3. **The tiny preferences into KEEP** ([PREFERENCES.md](PREFERENCES.md#the-smallest-ones-in-keep), `common/prefs.inc`): those KEEP has when it has `SH` and the mark (kept through a reset), else filled as a shell fills them (the colours as they are, TURBO AUTO); then the boot sector of the drive RUN64 came from (`bb_read`: `U1` of track 1, sector 0, its first 34 bytes, the error channel read): ours after the mark (`bb_take`), else run64's colours (bytes 18-20). Then **KEEP's launcher part made valid**: `SH`, `k_err` $FF, `k_id` 0 (no shell ran anything), `k_uplen` 0, the shell to come back to (`k_shdev`, `k_shname`). A shell starting next finds `SH` and the mark, so its `sh_start` fills nothing and Minibench does not read the boot sector again (no change to the shells' code).
4. **The colours set** (`prefs_colours`), the screen cleared, one line: `RUN64 0.01`.
5. **The shell, by the launcher** (`common/launcher.inc` with `LAUNCH_ONLY`, as READ's EDIT): the launcher copied to the tape buffer, the name in BUF, `l_run`: loaded over RUN64 at $0801 and RUN, exactly as `LOAD` and `RUN` would (READY not hooked: Minibench starts as from BASIC, its REU copy and KEEP as always). The shell is `K2_SHELL`'s: 0 Bench (UBENCH, which runs on every C64, an Ultimate or not), 1 IMON, 2 CLI, 3 (another: its name is not kept yet) UBENCH. **Unless `KP_NOCORE`** (LOAD XDOS64 AT START OFF; on by default since 2026-12-13): XDOS64 is run first (`KT_XTRIED` set, so Bench does not run it again: [PREFERENCES.md](PREFERENCES.md#the-systems-preferences-a-few-bytes-in-the-boot-sector)), READY hooked to the launcher, so when xdos64 ends the launcher loads the shell (`k_shname`) as after any program.


**The CLI disk** (`build/cli.d81`, `make cli`; the user, 2026-12-13: "make another .d81 for primary use with CLI, but include GUI essentials and ubench") boots into CLI this way: its boot sector carries our preferences with `K2_SHELL` 2 (`tools/bootprefs.py`, the rest as RUN64 fills them). On it: READ, PREFS, CHECKLIST, SYSINFO, the texts, BIN, TESTS and SYSTEM (UBENCH and BENCH, xdos64, FBLINE); `UBENCH` at CLI's prompt starts Bench. VICE: booted into CLI V0.15, UBENCH started Bench (2026-12-13).

Not yet: **the fast loader** (below); the capabilities kept; the shell's own name for `K2_SHELL` 3.

**`make DEV=1`**: RUN64's development build (`cmds/run64dev.inc`, 3.7 KB, 15 blocks) takes the [crash dump](XDOS.md#the-crash-dump-development-builds-only) and asks before saving it (`SAVE A CORE DUMP? Y/N`, no after 10 s); its line says `RUN64 0.76 DEV`.

## When it does not boot

Every disk's boot sector carries the tiny preferences, its shell among them (`tools/bootprefs.py`: Bench on the main disks, MIDI and languages; CLI on the CLI disk; since 0.73), and RUN64 takes them at each boot, so a shell left in KEEP by another disk does not carry over.

The user, 2026-12-14: "sometime run64 doesn't boot and just drop back to basic. might be some drive configuration issue, but it gives no indication what went wrong." The case found: **KEEP outlives a reset**, so the shell the CLI disk chose (CLI) was still the shell when the MIDI disk, which has only UBENCH, was booted next: both of the launcher's tries failed and READY came under RUN64's line.

Since 2026-12-14 RUN64 (and KICK64, `common/runboot.inc`'s `rb_find`) first opens the shell's file on the drive and reads the error channel (one OPEN, no byte read; a missing XDOS64 is still skipped without a word, the shell loaded after it). Under its line, before READY:

| Message | What it means | What to do |
| --- | --- | --- |
| `NO CLI ON DRIVE 8:` `62,FILE NOT FOUND,00,00` `UBENCH INSTEAD` | the shell KEEP names is not on this disk; the first of UBENCH, BENCH, CLI, IMON that is there starts (KEEP's preference is kept) | nothing; PREFS to change the shell |
| ... `NO OTHER SHELL`, READY | none of the four on the disk | another disk, or LOAD a program by hand |
| `NO UBENCH ON DRIVE 8:` `74,DRIVE NOT READY,00,00` (or `21,READ ERROR`, ...) | the drive has no disk, or one it cannot read: a .d81 on a drive set as a 1541, a .d64 on a 1581 | on the Ultimate: the drive's type in its menu to match the image (1581 for run64-main.d81, 1541 for .d64), or the other image |
| `NO DRIVE 8` | no drive 8 answers (RUN64 started from elsewhere: the Ultimate's menu, drive 8 off) | turn drive 8 on, or mount the image on the drive RUN64 is loaded from |

Before RUN64 runs nothing of ours can speak: a disk the drive cannot read makes `LOAD"*",8` end in BASIC's own `?FILE NOT FOUND ERROR` (VICE: a .d81 on a 1541 and a .d64 on a 1581 both). A shell that loads and then breaks off (a read error in the middle) still ends at READY after the launcher's two tries (`//:NAME`, `NAME`; no loop back to RUN64).

## The fast loader

It loads the few big files of the start (the shell, the core) faster than the KERNAL can; it is not a resident fast loader. What it can do depends on the drive, told by the drive's answer (`docs/ISHOWSPEED.md`, row 3), never guessed:

| Drive | What works | Expected (16 KB, from [SPEED.md](SPEED.md)) |
| --- | --- | --- |
| **sd2iec**, a drive with a JiffyDOS ROM | the JiffyDOS protocol from the C64 side only, no drive code: the first run64's **sjload** (public domain, [FROM-RUN64.md](FROM-RUN64.md)) | as JiffyDOS: 3-8 KB a second instead of 0.4-0.5 |
| **stock 1541 or 1571**, the Ultimate's emulated 1541 | drive code sent with `M-W`/`M-E` (sjload's **VDOS** part) | several times faster |
| **1581** | its own drive code (to study) | |
| the Ultimate's software IEC drive (10), VICE's host folder, anything else | nothing: the KERNAL's LOAD | as now |

**Where it lives**: nowhere, after the start: it runs from memory the shell loads over (or clears) and leaves no vector changed; the drive code ends with the drive reset to its own ROM (`UI` or the drive's reset), so the drive is as before. A resident fast loader for every program is a later question (in the core, if ever).

**Size**: RUN64 itself a few blocks (the tests are already written); FASTLOAD about 1 KB (C64 part and drive code). Nothing is added to the nucleus.

## To settle

- The 1581's drive code; whether the Ultimate's turbo (U64) changes what drive code may do (timing loops: run the loader at 1 MHz).
- On a C128, the boot sector (run64's `bootsect.128`) already starts things; RUN64 is for the C64 (0.01: the boot sector loads RUN64, which goes into C64 mode through autostart64).
