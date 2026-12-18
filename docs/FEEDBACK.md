# The feedback line

A development aid (2026-12-12; the user: "build feedback/bug reporting into the apps directly. build option, for development purposes. could easily just be one line of text, initially"): in any app, one line typed about what is on the screen, sent with the screen to the Ultimate or saved on the disk, and read on the PC.

## Using it

- **C= + B** or **C= + @** (2026-12-12, the user: "C= @ IS A GOOD SHORTCUT FOR FEEDBACK"; GETIN's $A4, used by no app's main loop: CHECKLIST takes it as `_` only while typing), or **a click on the `@`** in the title bar's top right corner (column 39, in the key colour; `CH_FEEDBACK`, [GLYPHS.md](GLYPHS.md)): the five lowest rows (20-24) become a field to type in, `@` and the text, `FBLINE 0.02 RETURN SENDS STOP CANCELS` while it is empty (FBLINE's version) (2026-12-12, the user: "FEEDBACK LINE IS WAY TOO SHORT": it was 37 characters on the status line).
- Up to 198 characters (space to `_`, PETSCII $20-$5F), running on over the five rows; edited at the cursor (a cell in COL_SEL): typing inserts there, DEL takes out the character left of it, INST (SHIFT + INST/DEL) puts a space there, CRSR left/right move it, CRSR up/down a row (40) back or on, HOME to the start, CLR (SHIFT + CLR/HOME) to the end ([GUI.md](GUI.md#typing-text), `common/lineed.inc`; INST, CLR and CRSR up/down since FBLINE 0.02, 2026-12-18, the user: "FEEDBACK EDITING IS BROKEN, TYPING ADDS AT THE END EVEN WHEN CURSOR IS ELSEWHERE"; in VICE typing went in at the cursor before too, with the keys; a click does not move the cursor: FBLINE does not know the app's pointer); the text always fits the field, so it does not scroll; **RETURN sends**; **RUN/STOP** cancels, and so does RETURN on an empty field or one of only spaces: nothing is sent (the user: "DO NOT SEND EMPTY FEEDBACK", after two empty records).
- Then `SENT` (to the Ultimate), `SAVED` (on the drive), `NOT SAVED:` and the drive's words on the status line, or `NO FBLINE` (FBLINE not on the drive); shown for 2 seconds or until a key, then the rows are back as they were (their characters and colours).
- The app's interrupt goes on meanwhile (music in Sonido64, MIDIPLAY, KLANG: its IRQ calls SCNKEY, the line reads GETIN); the app itself waits.

## One-click records

(2026-12-12; the user: like buttons in UILAB, "send them as feedback", and "perhaps feedback engine could be used to send such stuff in short strings, not much new code".) A program can send a short text of its own without the field: `fb_text` (`feedback.inc`, built when the program defines `FB_TEXT`), A/X the text (PETSCII $20-$5F, 0 at the end, up to 198), loads FBLINE as the `@` does and hands it the text: bit 7 of the drive parameter set, the text's address after the colours (FBLINE's parameter +5). FBLINE shows it in the field, sends or saves it as if typed and RETURN pressed (the same record, the same answer on the status line for 2 seconds) and returns with carry set when it was sent or saved. So the record is an ordinary one and `tools/fbread.py` and `tools/digest.py` read it as any (`FBK UILAB V0.17: LIKE: FX ZOOM 400 MS, ...`). Used by UILAB's like buttons ([GUI.md](GUI.md#experiments-2026-12-12)). The cost: about 25 bytes in the program, 45 in FBLINE (which made room by keeping the field's colours two to a byte).

## Where it goes

- **On an Ultimate** (the command interface on): `/SD/RUN64/RESULTS/FEEDBACK-REL-nnn.FBK` (`common/usave.inc`, as CHECKLIST's SEND; REL run64's release, the file `RELEASE`, e.g. `FEEDBACK-0.58-001.FBK`; nnn the next free number; the build itself, the disk's name, is in the record). `make u64get` / `make u64watch` fetch and read it (`tools/u64get.py`: `.FBK` read by `tools/fbread.py`).
- **Else** (or when that fails), added at the end of the SEQ file **`FEEDBACK`** on the drive the app came from (made when not there; `,S,A`, `,S,W` after error 62). `tools/fbread.py build/x.d64` (or `.d81`, or the file itself) reads every record in it.

**Development builds** (`make DEV=1`): a crash dump beside the records, `DUMP-0.76-nnn` ([XDOS.md](XDOS.md#the-crash-dump-development-builds-only)).

## The record

PETSCII, four lines ending in CR, then the screen:

```
RUN64 FEEDBACK 1          the kind, and its version
SONIDO64 V0.40            the program and its version (FB_ID)
RUN64 2612121234 D8       the build: the disk's name (the time it was made), the drive
BOOM: IT BROKE            the text typed (one line, up to 198 characters)
(1000 bytes)              the screen ($0400-$07E7) as it was before the field
```

`tools/fbread.py` prints the program, build and text (in lines of 70), and the screen in a frame of 25 lines (chars14_mac's codes and the ROM's both read).

## How it is built

- **`make FEEDBACK=1`** (the default for now) or **`FEEDBACK=0`**: with 0 no app has any of it, and FBLINE is not on the disks.
- **Two halves**, to keep each app small:
  - `common/feedback.inc` (about 340 bytes in each app): `fb_key` after the main loop's `GETIN` (C= + B or C= + @, and the click on the corner when the app has a pointer: `ports.inc`'s `mouse_cell`), `fb_icon` where the app draws its title bar, loading and calling FBLINE, and `NO FBLINE`.
  - **FBLINE** (`cmds/fbline.s`, 2027 bytes, 8 blocks, once on each disk; with the one-click text since 2026-12-12): the field typed (with its own `lineed.inc`), the record made, the Ultimate's send (`usave.inc`, `uci.inc`) and the drive's, the rows put back. Loaded at $C100-$CBFF (EDITOR, [MEMORY.md](MEMORY.md); was $C480 with the one-line field); what an app had there is moved to the RAM under the I/O ($D000-$DAFF; under the KERNAL at $E800-$F2FF until 2026-12-18, when xdos64 0.21's library reached $EBD2 and FBLINE's load overwrote its last kilobyte for good) meanwhile; the apps with the line carry `#E`, so SCREEN parks for them and put back after (two swaps of 2.75 KB with interrupts off, about 70 ms each). Its parameters: the program's name, the drive, COL_EDIT and COL_SEL (the app's theme); with `fb_text` also the text, the drive's bit 7 set ([One-click records](#one-click-records)). **Its first 20 bytes are also a BASIC line** (2026-12-13; the user: "feedback seems to crash when activated from bench": FBLINE opened in Bench's BIN was loaded to the start of BASIC by the launcher and RUN, its code read as BASIC): `JMP fb_main` is the line's link and the low byte of its number, so loaded to $0801 it reads `193 PRINT"FEEDBACK":END`, prints and ends, and the launcher goes back to the shell; an app still calls $C100. FBLINE had 25 bytes left under $CC00 (CORE), then 5; since 0.02, 8: its keys paid for by `uci.inc`'s `UCI_SMALL` (the Ultimate's kind not asked, about 70 bytes: one that does not answer fails at the first command instead, and the record goes to the drive).
- An app with FEEDBACK: `.include "feedback.inc"` (after `ports.inc`, `glyphs.inc` and `app.inc`; `app.inc` keeps `app_drv`, the drive it came from) with `.define FB_ID "NAME V", VERSION`; `jsr fb_key` after `GETIN` (returns A = 0 when it took the key); `jsr fb_icon` after the title bar is drawn (an app whose font changes as it runs defines `FB_AT_VAR`, a byte holding the corner's glyph: UILAB's skins, the ROM font's `@` $80, chars14_mac's $C0; with $80 in chars14_mac UILAB showed a copyright sign). Its IRQ must not use $C100-$CBFF (MIDIPLAY's chooser variables and Sonido64's `orig_tab` are there: not used by their IRQs, and moved away and back).
- **The apps** with it: Minibench (bench, ubench, mb64), Sonido64, MIDIPLAY, KLANG, CHECKLIST, ISHOWSPEED, UILAB, ALARM CLOCK (CLOCK until 0.26), txed64 (0.32: without `app.inc`, its own `app_drv`; its editor moved down to $7400 for the 357 bytes, the text 512 bytes shorter; a click on the @ through its own `t_click`, which takes the clicks first), PUZZLE (0.04, the first demo with it), DEEPNOTE (0.04). Not yet: the shells imon and CLI, the small commands and the other demos.

## Bytes

Since FBLINE types the text itself (2026-12-12), each app carries about 340 bytes (FEEDBACK=1 minus FEEDBACK=0); before, with the line typed in the app and its own copy of the line editor, about 630:

| Program | FEEDBACK=0 | FEEDBACK=1 | more |
| --- | --- | --- | --- |
| Sonido64 | 21308 | 21647 | 339 |
| Minibench bench / ubench / mb64 | 14348 / 14933 / 12276 | 14704 / 15289 / 12632 | 356 |
| MIDIPLAY | 17340 | 17678 | 338 |
| KLANG | 18956 | 19291 | 335 |
| CHECKLIST | 17518 | 17857 | 339 |
| ISHOWSPEED | 12517 | 12857 | 340 |
| UILAB | 15987 | 16331 | 344 |
| CLOCK | 5326 | 5678 | 352 |

Where each found the room (the first version): Sonido64 CHCODE (HIGH: MAIN is full), Minibench a HICODE segment copied up at start (mb/mb64.cfg), MIDIPLAY, KLANG, CHECKLIST, ISHOWSPEED and UILAB HICODE, CLOCK CODE. The first version of all (the whole send in each app: usave.inc, uci.inc, the record) cost 5-6 blocks an app; split in two, the app keeps only the key.
