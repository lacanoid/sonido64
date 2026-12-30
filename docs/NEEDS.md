# What an app needs from run64

**A draft (2026-12-11), for review.** KLING is run64's example program: a whole app on the system's conventions, the one that has met every part of them first. This page sets down what building it (and txed64, KEYCAPS and PUZZLE after it) showed that an app needs from the system, what the system gives now, and what it should give. It is a list of needs, not a design. Each need, once agreed, goes into the page it belongs to ([GUI.md](GUI.md), [SYS.md](SYS.md), [SHELL.md](SHELL.md), [XDOS.md](XDOS.md)) and onto the [roadmap](ROADMAP.md).

"Should" here is a requirement, "could" a suggestion (as everywhere in these pages).

## What KLING builds for itself

KLING is about 23 KB. Most of it is the editor: the effects, their fields, the ideas and variations, the scope. About a third is things every app needs, written in KLING first and shared with the others only in part:

| Part | In KLING | Shared now | Who else has one |
| --- | --- | --- | --- |
| The font and writing text | chars14_mac at $3800, `text.inc` | `font.inc`, `text.inc` | Minibench (bench, ubench); the ROM-font programs write their own text |
| The frame: a raster IRQ, 50 times a second | `irq_init`, `irq` (main.s) | no | Minibench, txed64 (polls the jiffy clock), the demos (poll the raster), the chooser (its own IRQ) |
| The mouse, the joystick, the pointer | `ports.inc`, `mouse.inc` | `ports.inc`; SCREEN's driver gives every program the pointer ([CONSOLE.md](CONSOLE.md)) | every program with a pointer; each has its own `mouse_poll` |
| Buttons in a bar, clicks on them | a table per row (`button` macro, `click_tab`) | no | Minibench, txed64, LISSAJOUS, BALLS, PUZZLE, KEYCAPS: five more formats |
| A list with a scroll bar | the effect list: arrows only | no | Minibench and txed64 (scroll bars, 2026-12-11), UILAB, the chooser |
| Typing a name | the status-line prompt (load, save, export, rename, copy, "save changes?") | the editing keys: `lineed.inc` (2026-12-12, [GUI.md](GUI.md#typing-text)); the prompt itself no ([GUI.md](GUI.md#typing-a-name) describes it) | txed64 (`ask_name`), CHECKLIST, the feedback line: the same keys |
| Choosing a file | the chooser, built in since 0.30 | `chooser.inc`; CHOOSE run through xdos64's swap (`chooseswap.inc`) | txed64, CHOOSE, READ |
| Disk: the error channel, names, saving over a file | `disk.inc`: `cmd_open`, `read_status`, `set_name`, `scratch`, `open_write` | reading files: the file API (`fcall.inc`, [FILEAPI.md](FILEAPI.md)), not in KLING yet | Minibench, txed64, ALARM CLOCK, INFO, each its own; on the file API: CHOOSE, DISKUTIL, DRUM, KLANG, MIDIPLAY, Minibench, ORGEL, READ, txed64 |
| The arguments (`KLING "NAME",U`) | `take_args` | the convention ([SHELL.md](SHELL.md#arguments)) | txed64, CHOOSE, INFO |
| Quitting: the machine given back | `sys_init`, `quit` | `common/app.inc` (2026-12-11) | MIDIPLAY (0.08), KLANG (0.04), txed64 (its own, through READY) |
| The machine: PAL/NTSC, the SID | `detect_system`, `detect_sid` | `detect.inc` (xdos64, INFO); the capability bytes when xdos64 is loaded | BALLS, PUZZLE (PAL/NTSC for the sound) |
| The sound driver | the whole driver (`sound.s`) | `sound.s` in its small form: xdos64, BALLS, PUZZLE | Minibench through xdos64 |
| Colours, light and dark | `theme.inc` | yes | every program |
| Glyphs (close box, arrows, the scroll bar) | its own font's codes | `glyphs.inc` | every program |
| Searching text with patterns | – | `regex.inc` ([REGEX.md](REGEX.md)) | VI128 (its own search, or this one: [VI128.md](VI128.md#patterns)), txed64 (find, to come), the shells' wildcards: to use it |
| Menus and dialog frames | its menu (`menu.inc`), the right button's pop-ups | `popup.inc`, `frame.inc` ([GUI.md](GUI.md#controls)) | Minibench, ALARM CLOCK, CHECKLIST, DISKUTIL, NETUTIL, PALETTE, TASKS, UILAB |
| Copy and paste | COPY and PASTE of an effect | `clip.inc` ([CLIPBOARD.md](CLIPBOARD.md), 0.81) | the typed fields (`lineed.inc`), CHECKLIST, INFO, SYSINFO, REGEX, NETUTIL |

The rows marked "no" are what every new app writes again. KEYCAPS and PUZZLE each took their frame loop, mouse handling and button bar from LISSAJOUS by copying.

## What went wrong, and what it says

Each of these happened while building KLING or the programs after it.

1. **Memory for a dialog.** The file chooser is about 2.4 KB of code and 3.3 KB of data. txed64 could only take it by putting it under BASIC's ROM and switching the ROM out while it runs; KLING by moving its "as loaded" table to $C000 and laying the chooser's data over its file buffer. Each app solved it differently, and the next will have to solve it again.
   *Need:* a dialog that does not live in the app. **Should:** when xdos64 is loaded, the chooser (and the other dialogs below) is the core's: kept in the REU or under the KERNAL, brought in when called, its data in an area the app lends it. **Should:** an app says how much scratch memory it can lend (a buffer it does not need while a dialog is open), so a dialog has somewhere to work. **Could:** the include stays, for an app that must run without xdos64.

2. **Two fonts on one screen.** KLING is in chars14_mac, the chooser was in the ROM font; choosing a file switched the character set and back. It worked, and it looked like two programs. Answered by skins (2026-12-12, GUI.md, Choosing a file): the chooser is built in the program's font, glyphs and colours.
   *Need:* **should** dialogs drawn in the app's font: the glyph names (`glyphs.inc`) already make code font-independent; text needs the same (`fcode` for chars14_mac, screen codes for the ROM font) through one macro.

3. **The interrupt.** The chooser installs its own raster IRQ and, leaving, puts back the CIA's timer; KLING must call its `irq_init` again afterwards, or its sound and mouse stop. Every program with a frame loop does it its own way: a raster IRQ (KLING, Minibench), the jiffy clock (txed64), polling the raster line (the demos).
   *Need:* **should** one frame for everyone: a raster IRQ the system owns (in the nucleus, or a shared include) that counts frames, skips every sixth on NTSC for the 50 Hz work, reads the ports and calls the app's frame routine through a vector. A dialog then uses the same frame and leaves the app's routine in place.

4. **Zero page.** The chooser needs four pointers; each app has to lend it four of its own (txed64 aliases `r`, `s`, `scr`, `w`; KLING `scr`, `colp`, `ptr`, `ptr2`) and save them around the call. The sound driver uses $1E/$1F wherever it is built in.
   *Need:* **should** a zero-page map in SYS.md: the bytes the system's code (dialogs, the driver, the frame) uses, the bytes an app owns, and which are saved by whom. The free blocks are listed (2026-12-12): [MEMORY.md](MEMORY.md#free-zero-page); who owns which bytes, still to do.

5. **The mouse button is a key.** The 1351's button pulls a joystick line in port 1, which the KERNAL's keyboard scan reads as a key. Minibench 0.39 took that key as "chosen by the keyboard" and every double click became two single ones (fixed in 0.40). Each program has its own guard: txed64 drops keys for a few frames, Minibench ignores what does not change the choice, KEYCAPS masks the port's lines out of the matrix.
   *Need:* **should** one input routine, used by every app and dialog: keys (with C= and SHIFT as GUI.md defines them), the mouse (moves, clicks, double clicks, a button held: for scroll bars and dragging) and the joystick, as one stream of events, with the port-1 ghost keys filtered once.

6. **Typing a name, three times.** KLING and txed64 each have their own prompt; GUI.md describes KLING's as the model. Since 2026-12-12 they (and CHECKLIST's lines, the feedback line) share the editing, `common/lineed.inc` (CRSR, typing inserts, DEL, HOME); the drawing and the prompt are still each its own. Saving still means typing the name, even where opening has a chooser.
   *Need:* **should** one line-input routine (the status-line prompt: a label, a starting text, the characters refused, RETURN and RUN/STOP), and **should** a save dialog: the chooser with a name line, so a file is saved where it was opened from (KLING and txed64 now leave the drive in that directory, `CH_STAY`, as a first step).

7. **Files of one kind.** KLING opens `.SN64` tables; the chooser shows every file, and a wrong one is found only when it is loaded (the header check, "SFX").
   *Need:* **should** the chooser told what the app opens: a type (`U`, `S`, `P`) and an extension, its files shown first or alone, the others greyed. **Could:** the app's files named in its `APPS` line ([MINIBENCH.md](MINIBENCH.md#opening-documents-the-apps-table)), so Minibench opens a `.SN64` with KLING and the chooser knows the same list.

8. **The drive's answers.** Every program reads the error channel, shows `62,FILE NOT FOUND` its own way, and handles a missing drive its own way (KLING waits for a time-out; INFO tests first).
   *Need:* **should** a small disk layer: send a command, read the status into a buffer, tell an error from `00` and `01`, show it on the status line as GUI.md says. Shared code, not a service: an include.

9. **The sound.** KLING has the whole driver, xdos64 the small one with the abstract sounds, BALLS and PUZZLE a copy of the small one with tables of their own. A program that wants a click when a button is pressed has three ways to get it.
   *Need:* **should** one way: `snd_play` with an abstract sound (GUI.md, Abstract sounds) or a row of the app's own table; through xdos64's driver when it is loaded, a built-in copy otherwise (the `SND_IN_CODE` build BALLS uses), the same calls either way. **Could:** an app's table handed to the core's driver, so it need not carry a copy.

10. **Widgets copied, not shared.** The scroll bar was written for Minibench, then for txed64 (two days, the same rules), and UILAB had a third, the chooser has its own. The button bar exists in six formats.
    *Need:* **should** the widgets GUI.md describes as includes: the title bar with the close box, the button bar (one table format: text, key, action), the list with its scroll bar, the status line with messages. Each drawn in either font. A program then lays out its screen and gives them its data.

11. **Quitting.** Each program keeps its own list of what to give back ($D011, $D015, $D018, $D020, $D021, the IRQ, MODE, the cursor colour) and some forget one (txed64's white cursor, fixed in 0.14).
    **Done** (2026-12-11): `common/app.inc`, `sys_init` and `sys_quit` ([SHELL.md](SHELL.md#what-a-program-gives-back-commonappinc)).

12. **The machine, tested again.** KLING tests PAL/NTSC and the SID itself; xdos64 has already tested them and keeps the answers in the capability bytes ([SYS.md](SYS.md#capabilities)).
    **Done** (2026-12-11): `app_caps` in `sys_init` (`common/app.inc`), from the core or its own tests, the `!` letters checked against it.

13. **Versions and builds.** Every changed program gets a new version shown on screen, kept in step with the table in docs/README.md by hand; xdos64 now keeps its version as four characters in the nucleus.
    *Need:* **could** a program's version in one place its title, `INFO` and the docs all read (the `prog_info` header, [SYS.md](SYS.md#versions-and-builds)).

14. **Tests.** KLING is tested in VICE through `tools/vicetest.py`: keys, memory by label, screenshots, a fake mouse. That works for any program built with labels. The keyboard matrix (KEYCAPS) and RESTORE cannot be driven that way.
    *Need:* **could** a test hook in the frame routine (3 above): the events of 5 fed from memory, so a test can hold keys and press RESTORE.

15. **A home.** Every program finds the system's files at the drive's root (`//:NAME`) or in the current directory; installed in a folder of a big drive (INSTALLER), neither is home.
    *Need:* **should** a home (drive and path) set at boot and one routine that puts it before a name. **Done** (0.84): `common/home.inc` ([INSTALL.md](INSTALL.md#home-as-built-084)).

The sound apps (KLING, an instrument editor, the MIDI player, [SOUND.md](SOUND.md)) are where these are built and tried first.

## Not yet met, but KLING will need

- **Files read right at any speed, by one API**: built ([FILEAPI.md](FILEAPI.md), steps 1-4, 0.80-0.83); KLING still has its own byte loop.
- **Help on screen** (GUI.md, Aims): a key that shows the keys; the text kept as a resource ([RESOURCES.md](RESOURCES.md)), not in the program.
- **A MIDI editor's data in the REU** (planned 2026-12-11): a song's events, kept in the REU and brought into C64 memory a piece at a time, for editing and playing. So the core's REU services are needed by an app: named blocks an app allocates and frees, fast copies in and out (the REU's DMA), the blocks surviving a reset (an editor's work not lost). The MIDI editor is a reason to build them, and to build them first for it. Without an REU it would edit what fits in memory, as MIDIPLAY plays it. MIDIPLAY can then use the same storage for longer files: the converted events in the REU, fetched a page at a time ahead of the player. **The REU is an extra, never a requirement**: MIDIPLAY, and the MIDI editor's basic version, work on a C64 without one, with what fits in memory; with an REU (and the core) they do more. So no `!R` in their letters.
- **Undo** beyond REVERT (the table as loaded): a few steps, kept in the REU when there is one ([XDOS.md](XDOS.md#the-reu), named blocks).
- **Pasting into txed64**: an effect copied in KLING (the clipboard, [CLIPBOARD.md](CLIPBOARD.md)) arriving as text (the SEQ export's format), when txed64 has selections.
- **The C= + key commands** everywhere (GUI.md): KLING has C= + O, S, Q; the rest wait for 5 above.
- **REU pages lent for a moment** (the slides of [GUI.md](GUI.md#transitions-2026-12-12)): a program that needs scratch in the REU for a short job (a transition's two screens, a copy, a sort) finds it now by reading the EBR itself (`fx_reu` in `common/fx.inc`: the pages after XDOS's next free one). The core could lend pages and say where, so each program need not know the EBR.

## Who carries it

The services below are what the core can give to the programs that know it ([MEMORY.md](MEMORY.md#three-kinds-of-programs): native, aware and unaware programs). Each is written once and built either into the core or into an aware program that must run without it.

## In order

What would help the next app most, for what it costs:

| # | Need | Where it lives | Size, roughly |
| --- | --- | --- | --- |
| 1 | the zero-page map, the scratch area an app lends (4, 1) | SYS.md: rules only | – |
| 2 | one frame routine and one input stream (3, 5) | an include; later the nucleus | 300-500 bytes |
| 3 | the widgets: title bar, button bar, list and scroll bar, status line, line input (10, 6) | includes, in either font | 1-1.5 KB |
| 4 | the disk layer and `sys_save`/`sys_restore` (8, 11; 11 done: `common/app.inc`) | includes | 300 bytes |
| 5 | dialogs from the core: open, save, a question (1, 2, 6, 7) | xdos64, in the REU or under the KERNAL | 3 KB outside the app |
| 6 | one sound API (9) | xdos64's driver, or the built-in copy | – |
| 7 | capabilities read, versions in one place, test hooks (12-14) | small changes | – |

KLING would be the first to move onto each of these, and so the test that they are enough.

## Questions

- Should the dialogs (open, save, a question) be the core's when xdos64 is loaded, with the include only as a fallback, or should every app keep carrying them?
- Is a frame IRQ owned by the system acceptable to apps that want the raster for themselves (a split screen, as PUZZLE has)? Or should the frame be an include the app may leave out?
- One font for dialogs, or the app's font (which needs the dialog code in two forms, or text through a font-independent macro)?
