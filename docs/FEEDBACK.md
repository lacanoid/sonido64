# The feedback line

A development aid (2026-12-12; the user: "build feedback/bug reporting into the apps directly. build option, for development purposes. could easily just be one line of text, initially"): in any app, one line typed about what is on the screen, sent with the screen to the Ultimate or saved on the disk, and read on the PC.

## Using it

- **C= + B** or **C= + @** (GETIN's $BF and $A4, used by no app's main loop: CHECKLIST takes $A4 as `_` only while typing), or **a click on the `@`** in the title bar's top right corner (column 39, in the key colour; `CH_FEEDBACK`, [GLYPHS.md](GLYPHS.md)): the five lowest rows (20-24) become a field to type in, `@` and the text, `FBLINE 0.02 RETURN SENDS STOP CANCELS` while it is empty.
- Up to 198 characters (space to `_`, PETSCII $20-$5F), running on over the five rows; edited at the cursor as any line ([GUI.md](GUI.md#typing-text), `common/lineed.inc`): DEL, INST, CRSR left/right, CRSR up/down a row, HOME, CLR (INST, CLR and CRSR up/down since FBLINE 0.02); a click does not move the cursor (FBLINE does not know the app's pointer). **RETURN sends**; **RUN/STOP** cancels, and so does RETURN on an empty field or one of only spaces: nothing is sent.
- Then `SENT` (to the Ultimate), `SAVED` (on the drive), `NOT SAVED:` and the drive's words, or `NO FBLINE` (FBLINE not in `ACCS` in the current folder, nor in that folder itself: a program started in another folder does not find it), on the status line for 2 seconds or until a key; then the rows are back as they were.
- The app's interrupt goes on meanwhile (music in KLING, MIDIPLAY, KLANG: its IRQ calls SCNKEY, the line reads GETIN); the app itself waits.

## One-click records

A program can send a short text of its own without the field: `fb_text` (`feedback.inc`, built when the program defines `FB_TEXT`), A/X the text (PETSCII $20-$5F, 0 at the end, up to 198), loads FBLINE as the `@` does and hands it the text (bit 7 of the drive parameter set, the text's address after the colours, FBLINE's parameter +5). FBLINE shows it, sends or saves it as if typed and RETURN pressed, and returns with carry set when it was sent or saved. The record is an ordinary one (`FBK UILAB V0.17: LIKE: FX ZOOM 400 MS, ...`). Used by UILAB's like buttons ([GUI.md](GUI.md#experiments-2026-12-12)). About 25 bytes in the program, 45 in FBLINE.

## Where it goes

- **On an Ultimate** (the command interface on): `/SD/RUN64/RESULTS/FEEDBACK-REL-nnn.FBK` (`common/usave.inc`, as CHECKLIST's SEND; REL run64's release, the file `RELEASE`, e.g. `FEEDBACK-0.84-001.FBK`; nnn the next free number). `make u64get` / `make u64watch` fetch and read it (`tools/u64get.py`, `tools/fbread.py`).
- **Else** (or when that fails), added at the end of the SEQ file **`FEEDBACK`** on the drive the app came from (made when not there; `,S,A`, `,S,W` after error 62). `tools/fbread.py build/x.d64` (or `.d81`, or the file itself) reads every record in it.

**Development builds** (`make DEV=1`): a crash dump beside the records, `DUMP-REL-nnn` ([XDOS.md](XDOS.md#the-crash-dump-development-builds-only)).

## The record

PETSCII, four lines ending in CR, then the screen:

```
RUN64 FEEDBACK 1          the kind, and its version
KLING V0.56               the program and its version (FB_ID)
RUN64 2612121234 D8       the build: the disk's name (the time it was made), the drive
BOOM: IT BROKE            the text typed (one line, up to 198 characters)
(1000 bytes)              the screen ($0400-$07E7) as it was before the field
```

`tools/fbread.py` prints the program, build and text (in lines of 70), and the screen in a frame of 25 lines (chars14_mac's codes and the ROM's both read). `tools/digest.py` reads them too.

## How it is built

- **`make FEEDBACK=1`** (the default) or **`FEEDBACK=0`**: with 0 no app has any of it, and FBLINE is not on the disks (the plain disk is built with 0).
- **Two halves**, to keep each app small:
  - `common/feedback.inc` (about 340 bytes in each app): `fb_key` after the main loop's `GETIN` (and the click on the corner when the app has a pointer: `ports.inc`'s `mouse_cell`), `fb_icon` where the app draws its title bar, loading and calling FBLINE, and `NO FBLINE`.
  - **FBLINE** (`cmds/fbline.s`, about 2 KB, 8 blocks, once on each disk): the field typed (its own `lineed.inc`), the record made, the Ultimate's send (`usave.inc`, `uci.inc` with `UCI_SMALL`) and the drive's, the rows put back. Loaded at $C100-$CBFF (EDITOR, [MEMORY.md](MEMORY.md)); what an app had there is kept in the RAM under the I/O ($D000-$DAFF) meanwhile; the apps with the line carry `#E`, so SCREEN parks for them. Its parameters: the program's name, the drive, COL_EDIT and COL_SEL (the app's theme); with `fb_text` also the text. **Its first 20 bytes are also a BASIC line**: `JMP fb_main` is the line's link and the low byte of its number, so FBLINE opened as a program (Bench's BIN) loads to $0801, reads `193 PRINT"FEEDBACK":END`, prints and ends; an app calls $C100.
- An app with FEEDBACK: `.include "feedback.inc"` (after `ports.inc`, `glyphs.inc` and `app.inc`; the drive it came from goes in `fb_par+2`) with `.define FB_ID "NAME V", VERSION`; `jsr fb_key` after `GETIN` (returns A = 0 when it took the key); `jsr fb_icon` after the title bar is drawn (an app whose font changes as it runs defines `FB_AT_VAR`, a byte holding the corner's glyph: UILAB's skins). Its IRQ must not use $C100-$CBFF.
- **The apps** with it: Minibench (bench, ubench, mb64), KLING, MIDIPLAY, KLANG, CHECKLIST, ISHOWSPEED, UILAB, ALARM CLOCK, txed64 (its own `app_drv` and click), PUZZLE, DEEPNOTE, CALC, READ, PREFS, SYSINFO, DISKUTIL, NETUTIL, CARDS, ORGEL, HARMONIX, DRUM, DESK. Not yet: the shells imon and CLI, PALETTE, REGEX, TASKS, LANGUAGES, INSTALLER, the small commands and the other demos.

## Bytes

Each app carries about 340 bytes for the line (FEEDBACK=1 minus FEEDBACK=0; e.g. KLING 339, Minibench 356, CLOCK 352, measured when it came). The first version, with the whole send in each app, cost 5-6 blocks an app; split in two, the app keeps only the key.
