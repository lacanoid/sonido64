# SYSINFO: what is this machine?

SYSINFO (`cmds/sysinfo.s`, `SYSINFO.R64`, version 0.01) is [INFO](SHELL.md#commands)'s report as an app: the same tests, shown in a window with tabs, the mouse and the keys, in the gui64 skin (chars14_mac), light and dark. INFO stays the small text command (for a shell's command line, `/F` to a file, the Ultimate's raw answers); SYSINFO is the one to click in Minibench. On the .d81 only (the .d64 has 28 blocks free, SYSINFO is 50).

<img src="img/screens/sysinfo.png" alt="SYSINFO's MACHINE tab in VICE: a C64, xdos64 loaded, a 512 KB REU" width="640">

## The screen

The window of [GUI.md](GUI.md#the-screen): the title bar with the close box, the header with the buttons **REFRESH** and **QUIT**, the work area, **the tab bar** (row 23: MACHINE, SOUND, MEMORY, DRIVES, the one shown lit cyan, each with its key letter in yellow) and the status line: what the machine is in words (`C128 IN C64 MODE`, `ULTIMATE 64, FAST`) and PAL or NTSC in the right corner; while it looks, `LOOKING AT THE MACHINE`, then `ASKING THE DRIVES`. What is there is lit **light green** (`COL_ON`); what is not stays on the paper.

| Tab (key) | Shows |
| --- | --- |
| **MACHINE** (M) | the type: a badge for each bit of the machine type ([SYS.md](SYS.md#capabilities)): C64 (none of the others), C128, SX-64, U64, ULTIMATE II (a cartridge), MEGA65, CHAMELEON, FAST; the KERNAL's revision byte and its name; JiffyDOS and where its name is; the CPU's speed as times a C64's (the loops `det_speed` counts in a frame against a stock C64's in VICE, 179 PAL and 154 NTSC, rounded to a tenth); the Ultimate (its kind and software IEC drive, the firmware told by GET_FATNAME); **the capabilities**: xdos64's bytes (`CAP_KNOWN`, `CAP_MACH`, `CAP_TYPE`) with `CAP_MACH`'s letters lit, and the same letters for what SYSINFO found now (P N C R S V F U, the `!` letters of [SYS.md](SYS.md#the-letters)) |
| **SOUND** (S) | the SIDs: $D400, $D420, $D500, $DE00, each `6581` or `8580` (lit, with the byte the test read), `A MIRROR` (of $D400) or `NONE`; the first is THE SID, the next found A SECOND SID; how many and their voices. The video: the VIC-II, PAL or NTSC by the raster lines counted (312, 263), the KERNAL's own flag (PALNTS), the VDC of a C128 (`8563/8568` and its version, 80 columns) |
| **MEMORY** (Y) | a map of the 64 KB, a cell a KB in two rows: the system's first 2 KB, the TPA (cyan, up to MEMSIZ; above it, when something lowered MEMSIZ, resident), BASIC's ROM, EDITOR ($C000-$CBFF: resident when 256 bytes or more there are other than $00 and $FF, what RAM holds at power on), the core ($CC00-$CFFF, xdos64's), I/O, the KERNAL (green: xdos64's library under it). Then the TPA (from TXTTAB to MEMSIZ, its bytes), the shell kept in KEEP (its name and drive, `//:AMON ON DRIVE 8`), EDITOR, CORE (xdos64's stub), NUCLEUS (xdos64, its version, its launcher's), LIBRARY (under the KERNAL, its API). The REU: its size and banks, a bar of 32 cells with xdos64's partitions in their colours, and the partitions as INFO lists them (the EBR, [XDOS.md](XDOS.md#the-ebr)) |
| **DRIVES** (D) | drives 8-11: the number lit when the drive answers, what it says it is (ISHOWSPEED's way, [ISHOWSPEED.md](ISHOWSPEED.md#the-screen): the power-on message, the DOS's name read with M-R, else the answer to `UI`), and below what it is to us: `ULTIMATE DRIVE A`, `ULTIMATE IEC`, `SYSINFO'S DRIVE`. Then the Ultimate: drive U (its files: the DOS target's folder, GET_PATH), the software IEC drive, drives A and B (number, 1541/1571/1581, ON or OFF: GET_DRVINFO), the firmware |

**Keys**: M S Y D a tab, CRSR left and right the tab before and after (a joystick in port 2 too); **R** looks again, the drives too (ask again after a disk is changed or a drive switched on); **Q**, RUN/STOP, C= + Q or the close box quit back to the shell. C= + B the feedback line (development builds). **Mouse** (a 1351 in port 1): a click on a tab, a button, the close box.

## How it works

- **The tests are INFO's**, shared in `common/`: `machine.inc` (the type bits, the speed), `detect.inc` (JiffyDOS, the REU), `sidfind.inc` (the SIDs), `video.inc` (the raster lines and the VDC: taken out of INFO for SYSINFO, INFO 0.11), `uci.inc` (the Ultimate's command interface). A drive's name is ISHOWSPEED's `drive_id`, copied (a candidate for `common/` when a third program wants it).
- **Everything is found first, then drawn**: `detect` fills the variables (the drives last, the page already drawn), each tab draws from them, so switching tabs asks nothing again.
- **Letters**: `+PNCEIDGKJ #T`. Not `H`: the SID's model is told by reading its oscillator a few cycles after it is started, which a faster CPU reads too soon, so SYSINFO wants 1 MHz (Minibench's TURBO AUTO gives it that). `D` as ISHOWSPEED: the `UI` sent to a drive that names itself no other way is a soft reset.
- **Memory**: code to $1FFF, the font at $2000 and the pointer's sprite at $27C0, more code and the texts from $2800, the variables from $4000 (`cmds/sysinfo.cfg`, as ISHOWSPEED's). 12.2 KB on disk, 50 blocks.

## Seen in VICE

x64sc 3.8, PAL and NTSC (`C64`, 176 and 152 loops: `1.0 X A C64`), with a 512 KB REU and xdos64 (its stub, nucleus V0.13 launcher 3, library API 4, the XDOS partition $070000-$07FEFF), light and dark; a 1581 and a 1541 with true drive emulation (`CBM DOS V10 1581`, `CBM DOS V2.6 1541`), the virtual drive (`VIRTUAL DRIVE EMULATION V3.5`); x128 in C64 mode (`C128 IN C64 MODE`, the VDC version $02). VICE's SID reads nothing with its sound off (`-sounddev dummy`: INFO says `NONE ($00)` too); with sound on, an 8580. Not seen: an Ultimate (the real machine's job: TO TEST in `RELEASE2.CHK`).
