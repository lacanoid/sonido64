# BOOT64: a tiny boot program for the C64 (planned)

The user, 2026-12-12: "a tiny boot program for c64 without jiffydos which could run some initial test and provide a turbo loader, perhaps load preferences. should be small. turbo loader could actually be in another file if that helps."

The disk's first file (what `LOAD"*",8,1` loads) becomes BOOT64, small, instead of the shell itself. It:

1. **Takes the colours as they are** (the system's default colours, [PREFERENCES.md](PREFERENCES.md)) and **tests the machine** once (`common/detect.inc`: PAL or NTSC, C128, REU, JiffyDOS, the Ultimate; the drive it was loaded from), filling the capabilities in the nucleus's page as xdos64 does, so the shell and the apps need not test again.
   **First, which machine at all.** The first run64's `c/uname` (BASIC) tells it by the reset vector's low byte (`LDA $FFFC`, from a 7-byte routine at 320, RAM on every one of them):

   | `$FFFC` | Reset | Machine |
   | --- | --- | --- |
   | `$E2` | $FCE2 | a C64 (or a C128 in C64 mode); a C64 DTV if `$D040` reads other than 255 with `$D03F` set to 1 |
   | `$22` | $FD22 | a VIC-20; its memory from where BASIC starts (`PEEK(44)`: 4 unexpanded, 18 with 8 KB or more, else +3 KB) |
   | `$F6` | $FFF6 | a C16 or Plus/4 |
   | `$3D` | $FF3D | a C128 in its own mode |

   On anything but a C64, BOOT64 says so (`RUN64 NEEDS A C64`) and stops instead of crashing: our disk may well be loaded on a VIC-20 or a Plus/4. So its BASIC line and first instructions must run on all of them. The DTV could get a `CT_` bit of its own (`$20` is free in `CAP_TYPE`). (uname also finds a VIC-20's Mega-Cart and its sjload, with its own names for each.)
2. **Loads the preferences**: the system's few bytes (the boot sector, or a small file), with what no test can find out (VICE).
3. **Uses a fast loader when there is none** (no JiffyDOS in the C64) and the preferences allow it, from **its own file** (FASTLOAD, loaded only when needed, so BOOT64 stays a few blocks).
4. **Loads the shell** (Bench, or the program the preferences name; with it the core when the preferences say so), fast, **and hands control to it**. BOOT64 and its loader are used **once** (the user: "loader loads only once and then handles control to shell"): nothing of them stays in memory, every place is the shell's and the programs' again.

## The fast loader

It loads the few big files of the start (the shell, the core) faster than the KERNAL can; it is not a resident fast loader. What it can do depends on the drive, told by the drive's answer (`docs/ISHOWSPEED.md`, row 3), never guessed:

| Drive | What works | Expected (16 KB, from [SPEED.md](SPEED.md)) |
| --- | --- | --- |
| **sd2iec**, a drive with a JiffyDOS ROM | the JiffyDOS protocol from the C64 side only, no drive code: the first run64's **sjload** (public domain, [FROM-RUN64.md](FROM-RUN64.md)) | as JiffyDOS: 3-8 KB a second instead of 0.4-0.5 |
| **stock 1541 or 1571**, the Ultimate's emulated 1541 | drive code sent with `M-W`/`M-E` (sjload's **VDOS** part) | several times faster |
| **1581** | its own drive code (to study) | |
| the Ultimate's software IEC drive (10), VICE's host folder, anything else | nothing: the KERNAL's LOAD | as now |

**Where it lives**: nowhere, after the start: it runs from memory the shell loads over (or clears) and leaves no vector changed; the drive code ends with the drive reset to its own ROM (`UI` or the drive's reset), so the drive is as before. A resident fast loader for every program is a later question (in the core, if ever).

**Size**: BOOT64 itself a few blocks (the tests are already written); FASTLOAD about 1 KB (C64 part and drive code). Nothing is added to the nucleus.

## To settle

- The 1581's drive code; whether the Ultimate's turbo (U64) changes what drive code may do (timing loops: run the loader at 1 MHz).
- On a C128, the boot sector (run64's `bootsect.128`) already starts things; BOOT64 is for the C64.
