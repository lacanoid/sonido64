# The feedback line

A development aid (2026-12-12; the user: "build feedback/bug reporting into the apps directly. build option, for development purposes. could easily just be one line of text, initially"): in any app, one line typed about what is on the screen, sent with the screen to the Ultimate or saved on the disk, and read on the PC.

## Using it

- **C= + B**, or **a click on the `@`** in the title bar's top right corner (column 39, in the key colour; `CH_FEEDBACK`, [GLYPHS.md](GLYPHS.md)): the status line (row 24) becomes `@` and a line to type, `FEEDBACK: RETURN SENDS` while it is empty.
- Up to 37 characters (space to `_`, PETSCII $20-$5F), edited with CRSR left/right, typing inserts, DEL, HOME ([GUI.md](GUI.md#typing-text), `common/lineed.inc`, 2026-12-12); the cursor a cell in COL_SEL; **RETURN sends**; **RUN/STOP** cancels.
- Then `SENT` (to the Ultimate), `SAVED` (on the drive), `NOT SAVED:` and the drive's words, or `NO FBLINE` (FBLINE not on the drive); shown for 2 seconds or until a key, then the status line is back as it was (its characters and colours).
- The app's interrupt goes on meanwhile (music in Sonido64, MIDIPLAY, KLANG: its IRQ calls SCNKEY, the line reads GETIN); the app itself waits.

## Where it goes

- **On an Ultimate** (the command interface on): `/SD/RUN64/RESULTS/FEEDBACK-BUILD-nnn.FBK` (`common/usave.inc`, as CHECKLIST's SEND; BUILD the stamp in the disk's name, which the record carries anyway, e.g. `FEEDBACK-2612120708-001.FBK`; nnn the next free number; a disk without the stamp: `FEEDBACK-nnn.FBK`). `make u64get` / `make u64watch` fetch and read it (`tools/u64get.py`: `.FBK` read by `tools/fbread.py`).
- **Else** (or when that fails), added at the end of the SEQ file **`FEEDBACK`** on the drive the app came from (made when not there; `,S,A`, `,S,W` after error 62). `tools/fbread.py build/x.d64` (or `.d81`, or the file itself) reads every record in it.

## The record

PETSCII, four lines ending in CR, then the screen:

```
RUN64 FEEDBACK 1          the kind, and its version
SONIDO64 V0.40            the program and its version (FB_ID)
RUN64 2612121234 D8       the build: the disk's name (the time it was made), the drive
BOOM: IT BROKE            the line typed
(1000 bytes)              the screen ($0400-$07E7), its status line as it was
```

`tools/fbread.py` prints the program, build and line, and the screen in a frame of 25 lines (chars14_mac's codes and the ROM's both read).

## How it is built

- **`make FEEDBACK=1`** (the default for now) or **`FEEDBACK=0`**: with 0 no app has any of it, and FBLINE is not on the disks.
- **Two halves**, to keep each app small:
  - `common/feedback.inc` (about 510 bytes in each app): `fb_key` after the main loop's `GETIN` (C= + B, and the click on the corner when the app has a pointer: `ports.inc`'s `mouse_cell`), `fb_icon` where the app draws its title bar, the line typed, and loading FBLINE.
  - **FBLINE** (`cmds/fbline.s`, 1411 bytes, 6 blocks, once on each disk): the record made, the Ultimate's send (`usave.inc`, `uci.inc`) and the drive's. Loaded at $C480-$CBFF (the top of EDITOR, [SYS.md](SYS.md)); what an app had there is moved under the KERNAL ($E880-$EFFF) meanwhile and put back after.
- An app with FEEDBACK: `.include "feedback.inc"` (after `ports.inc`, `glyphs.inc` and `app.inc`; `app.inc` keeps `app_drv`, the drive it came from) with `.define FB_ID "NAME V", VERSION`; `jsr fb_key` after `GETIN` (returns A = 0 when it took the key); `jsr fb_icon` after the title bar is drawn. Its IRQ must not use $C480-$CBFF.
- **The apps** with it: Minibench (mb64, mb64u, mb64m), Sonido64, MIDIPLAY, KLANG, CHECKLIST, ISHOWSPEED, UILAB, CLOCK. Not yet: txed64 (no `app.inc`, MAIN nearly full), the shells imon and amon, the small commands and demos.

## Bytes

Each app 509-530 bytes more (2 blocks; CLOCK 3, its file ending near a block's edge); FBLINE 6 blocks, once on each disk. In bytes, and where each found the room:

| Program | FEEDBACK=0 | FEEDBACK=1 | Where |
| --- | --- | --- | --- |
| Sonido64 | 20901 | 21414 | CHCODE (HIGH: MAIN is full) |
| Minibench mb64 / mb64u / mb64m | 12460 / 13045 / 10384 | 12990 / 13575 / 10914 | MAIN |
| MIDIPLAY | 17130 | 17642 | HICODE: the tables to $4DFF, the variables from $4E00 (were $4C00) |
| KLANG | 18766 | 19275 | HICODE: the tables to $535F, the variables from $5360 (KLANG 0.13: $539F, $53A0), the library from $6500 (14.75 KB, was 15.5) |
| CHECKLIST | 17007 | 17520 | HICODE: the texts to $4CFF, the variables from $4D00; the launcher now loaded in MAIN |
| ISHOWSPEED | 12515 | 13029 | HICODE |
| UILAB | 14337 | 14846 | HICODE at $4000, after the font (MAIN filled to $3FFF: 226 bytes of fill in both builds), the variables from $4400 |
| CLOCK | 5325 | 5851 | CODE |

**The line editor** (2026-12-12, `common/lineed.inc`) added 119 bytes to each, shared with the program's own fields where it has them (Sonido64, CHECKLIST). Room: MIDIPLAY's tables to $4EFF (variables from $4F00), KLANG's to $55FF (variables $5600-$66FF, the library from $6700: 14.25 KB), CHECKLIST's texts to $4EFF (variables $4F00-$65FF, the lines from $6600), Minibench's feedback line in a HICODE segment copied up at start (mb/mb64.cfg). The table below is from before it.

The first version (2026-12-12, the whole send in each app: usave.inc, uci.inc, the record) cost 5-6 blocks an app; split in two, the app keeps only the line.
