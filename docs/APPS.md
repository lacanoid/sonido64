# Writing an app for run64

How to write a program that fits into run64: started from a shell, on the system's screen and keys, using the shared code, and giving the machine back when it ends. This page is the way in: it says what to do, in order, and points to the pages that define each convention ([GUI.md](GUI.md), [SYS.md](SYS.md), [SHELL.md](SHELL.md), [RUNNING.md](RUNNING.md)). KLING is the worked example of a whole app; LISSAJOUS the smallest program with a window, buttons and the mouse.

In a project of your own, begin with [NEW-PROGRAM.md](NEW-PROGRAM.md) and its starter.

**Keeping this page.** run64's conventions are being found by writing apps. When building one shows a rule, a trap or a piece worth sharing, it goes into the page that defines it and is summed up here, so the next app starts from it. What the system does not give yet, and should: [NEEDS.md](NEEDS.md).

## 1. Start from an example

| You are writing | Start from | Why |
| --- | --- | --- |
| a small program with a window, buttons, the mouse, in the ROM font | `cmds/lissajous.s` (1700 lines, a third of them its sound) | the frame loop, the title bar, a button bar, the status line, the mouse, quitting |
| the same with sounds | `cmds/balls.s`, `cmds/puzzle.s` | the sound driver built in, a table of the program's own sounds |
| something that reads the keyboard itself | `cmds/keycaps.s` | the keyboard matrix, the NMI (RESTORE), the KERNAL's key tables |
| a program that reads a file and plays it from a raster IRQ, in the ROM font with the chooser | `cmds/midiplay.s` | arguments, the chooser lent the zero page with its own IRQ stopped around it, a file read through the file API (`fcall.inc`) with the drive's errors and converted as it comes into a compact form, BASIC's ROM switched out for the RAM under it, its own linker config |
| an app with a list, fields and the C64's keys as a piano, in chars14_mac (since KLANG 0.05), the chooser in the same skin (0.06) | `cmds/klang.s` | a list with the scroll bar, fields decoded, the keyboard matrix read for key releases (port 1 masked), the instrument engine `common/instr.inc` shared with MIDIPLAY, saving over a file |
| a document app in chars14_mac that edits text lines in place, with a pop-up menu | `cmds/checklist.s` | a text file read into lines (slots and a table), a line typed in place, the right button's pop-up (`popup.inc`), a status-line question, saving over a file with the write-protect message ([CHECKLIST.md](CHECKLIST.md)) |
| a document viewer in chars14_mac that runs another app on its file | `cmds/read.s` | a long text read (the file API) into high memory (BASIC's ROM out), rows made once with word wrap, the scroll bar for 16-bit row counts, a search typed on the status line (`lineed.inc`), running another program with arguments through the launcher without being a shell (`LAUNCH_ONLY`) ([READ.md](READ.md)) |
| an app with documents (open, save) in chars14_mac | KLING (`apps/kling/`) | the font, a raster IRQ, lists, fields, the name prompt, the file chooser, disk errors, arguments |
| a text-mode app in the ROM font with a file chooser | txed64 (`apps/txed64/`) | the chooser under BASIC's ROM, a scroll bar, a program that moves itself up in memory |
| something that searches text with patterns | `common/regex.inc`, `cmds/regex.s` | the shared regular expression engine (compile once, match each line, a step limit) and its test app ([REGEX.md](REGEX.md)) |
| a command for the shells, text only | `cmds/info.s`, `cmds/choose.s` | CHROUT output, arguments, no screen of its own |

A program in `cmds/` is built by the Makefile's rule for commands: add it to `CMD_PRGS`, and a line to the disk's manifest, `disks/NAME.disk`, where it should show ([BUILD.md](BUILD.md)). It links with `cmds/cmds.cfg` (the code at $0801, up to 8 KB; the variables from $2801), or with `cmds/NAME.cfg` when it has one. A larger app gets its own folder and rules, as KLING (`apps/kling/`) and txed64 (`apps/txed64/`) have.

## 2. The file's head

```
        .include "sys.inc"              ; ROM and system names (SYS.md)
        .include "proginfo.inc"
THEME_MODES = 3                         ; light and dark
        .include "theme.inc"            ; colours by name (GUI.md, Colours)
GLYPHS_FONT = 1                         ; the ROM's upper case set
        .include "glyphs.inc"           ; CH_CLOSE, CH_UP, CH_SB_THUMB ...

.define NAME_VERSION "0.01"

        .segment "LOADADDR"
        .word $0801
        .segment "EXEHDR"               ; 10 SYS ..., then the letters
        prog_info "+PNCEIDGK #T"
```

- **No bare ROM or system address**: names from `sys.inc` (`GETIN`, `NDX`, `MODE`, `STKEY`, `NMINV`, `KBD_NORM` ...). A name that is missing goes into `common/rom.inc` first, then into `sys.inc` (`make` checks them). Hardware registers (VIC, SID, CIA) are defined in the program, by their usual names.
- **The letters** (`prog_info`) say what the program is and needs ([SYS.md](SYS.md#the-letters)): `P N` PAL and NTSC, `C` a C128 in C64 mode, `E` ends cleanly, `I` leaves the IRQ and NMI vectors as found, `D` leaves the drives alone, `A` takes arguments, `G` graphical, `K` keyboard alone, `J` a joystick; `!M` needs a mouse; `#T` writes only the TPA (add `B`, `E` ... for the areas it uses).
- **The version** is shown in the title (`NAME  V0.01`) and goes up with every build given out ([CLAUDE.md](https://github.com/lacanoid/sonido64/blob/main/CLAUDE.md), How the user works).

## 3. Memory

The program has the TPA, $0801 to $9FFF ([MEMORY.md](MEMORY.md)); BASIC's ROM may be switched out for the RAM under it, $A000-$BFFF (say `B` in the letters). It must leave alone: **KEEP** ($0110-$013E), **LAUNCH** ($0334-$03ED: the shells' launcher), **HOME** ($03EE-$03FB: run64's folder), **CORE** and **NUCLEUS** ($CC00-$CFFF: xdos64). $C000-$CBFF (EDITOR) is free when no resident editor is there (say `E`).

- **Zero page**: $02-$8F is BASIC's; a program may use it. The sound driver, where it is built in, uses $1E-$1F. cmds.cfg gives a command $22-$29.
- **The VIC sees** $0000-$3FFF (bank 0): the screen at $0400, a font at $3800 (KLING, Minibench), sprites in a free 64-byte block (the pointer: `SPR_DATA`). $1000-$1FFF shows the ROM font to the VIC, not RAM.
- **When it does not fit**: a dialog's data can lie over a buffer the program does not need while the dialog is open (KLING lays the file chooser's over its file buffer, `CH_VARS`); code can run under BASIC's ROM with the ROM switched out while it runs (txed64's chooser, `CH_SEGS`). `make sizes` ([SIZES.md](SIZES.md)) shows where the bytes went.

## 4. Starting

1. `jsr sys_init` first thing (`common/app.inc`, [SHELL.md](SHELL.md#what-a-program-gives-back-commonappinc)). **It keeps** what the end gives back, `$D011 $D015 $D018 $D01A $D020 $D021`, the IRQ vector, `MODE` ($0291, SHIFT + C=), the cursor colour, the stack pointer, and with `QUIT_ZP_AT`/`QUIT_ZP_N` the zero page you use (`$01` is set to $37, the ROMs in, at both ends). What else you change (the NMI vector, other sprite registers) you keep yourself and give back in `quit_hook`. [RUNNING.md](RUNNING.md) lists what the shells expect. **It finds the capabilities**: `app_caps`, in `CAP_MACH`'s layout (`common/caps.inc`), the same whether xdos64 is loaded or not (its tested bits when its nucleus is there, else PAL or NTSC; with `APP_DETECT` the C128, JiffyDOS and a REU, with `APP_SID2` a second SID); `app_known` says which bits were tested, `app_xd` whether the core is there; test them with `lda app_caps` / `and #CM_REU`. **It checks the needs**: the `!` letters of your `prog_info` (step 2, [SYS.md](SYS.md#the-letters)): a REU (`!R`), a second SID (`!S`), JiffyDOS, a C128, an Ultimate, the core (`!X`). One missing prints `NEEDS A REU` and ends back in BASIC before anything is changed, so you declare what you need once, in the letters, and never start without it.

The skeleton:

        .include "sys.inc"
        .include "proginfo.inc"
        .segment "LOADADDR"
        .word $0801
        .segment "EXEHDR"
        prog_info "+PNCEIDGK !R #T"     ; needs a REU (det_p: 2 bytes of zero page for its test)
        .segment "CODE"
start:  jsr sys_init            ; kept, capabilities, needs
        ...                     ; the program, any depth
quit:   jmp sys_quit            ; given back, then RTS to BASIC and the shell
        .include "app.inc"
2. Read the arguments if it takes any: `NAME ARGS` in BASIC's input buffer ([SHELL.md](SHELL.md#arguments); KLING's `take_args`), or with `common/args.inc`.
3. The drive: the one the program was loaded from, `FA` ($BA), 8 if it is lower.
4. PAL or NTSC: from the raster (`detect_system`) or, with xdos64 loaded, from `CAP_MACH` ([SYS.md](SYS.md#capabilities)).
5. The font and the colours: `$D018` for the font (the ROM's upper case set: `and #$F1 / ora #$04`), `$D021` to `COL_INK`, the border `COL_FRAME`.
6. `mouse_init` (`ports.inc`) if there is a pointer.

**Typed arguments** (`common/args.inc`, [SHELL.md](SHELL.md#arguments)): write the template once, `.define ARGS_TEMPLATE "FROM/A,TO/K,/D/N,/F"`, give it to `prog_info` as its second argument (line 11, `REMX ??`, which CLI's `NAME ?` and HELP print), then `ARGS_TMPL = pi_tmpl` and `.include "args.inc"` (it is code: after the start, before the code that uses its `arg_test` macro); `jsr args_read` before anything uses BUF: carry set, the error was told (`?REQUIRED ARGUMENT: FROM`), go back to the shell; else `arg_given` bit n says item n was there, `arg_at,n`/`arg_len,n` where (a number: its value), `arg_test 'F'` a switch. A program that only wants switches and a name uses `args_mask` and `args_word` (INFO), about 200 bytes instead of 650. Started by Bench, imon or BASIC it works the same: it reads BUF itself.

## 5. The screen

[GUI.md](GUI.md#the-screen): 40 × 25, a window.

- **Row 0, the title bar**: the close box (`CH_CLOSE`, colour `COL_CLOSE` in the ROM font), a space, the title (`NAME  Vx.yy`), stripes (`CH_STRIPES`) to the end; in the ROM font the row in `COL_TITLE_ROM`.
- **The buttons**: a row of words, the key letter of each in `COL_KEY`, the rest `COL_BTN`; on row 1 (the demos) or row 23 (Minibench, txed64). A click on a button does what its key does.
- **Row 24, the status line**: what the program is doing, messages, questions, a name being typed.
- **Text is reversed**: black ink on a paper colour, the paper is the colour RAM ($D021 holds the ink). In the ROM font a reversed screen code is `$80 +` the code; in chars14_mac the font is drawn that way ([FONT.md](FONT.md)).
- **Colours by meaning**, never by number: `COL_PAPER`, `COL_SEL` (the chosen item), `COL_BTN`, `COL_KEY`, `COL_ON` (a toggle on), `COL_EDIT` (a value being typed, messages) ([GUI.md](GUI.md#colours)). Built light and dark (`THEME_MODES`, `make THEME=dark`).
- **Symbols by name** from `glyphs.inc` (`CH_UP`, `CH_DOWN`, `CH_SB_TRACK`, `CH_SB_THUMB`, `CH_CLOSE` ...), so the program builds in any font ([GLYPHS.md](GLYPHS.md)).
- **Lists** have a scroll bar in their last column when they are longer than the screen: arrows a line, the track a page (both repeating while held), the thumb dragged; scrolling does not change the chosen item ([GUI.md](GUI.md#controls); Minibench's `sb_*`, txed64's `sb_*`).

## 6. The frame

Everything that moves runs once a frame: the pointer, sounds, animation, the keys. Two ways:

- **Poll the raster** in the main loop (the demos): wait for a line below the text (`FRAME_LINE = 251`), do the frame's work, look at the keys and the mouse.
- **A raster IRQ** (KLING, Minibench): the frame's work in the interrupt, then on to the KERNAL's (`KEY`). Put the KERNAL's IRQ back on quitting.

Work that must run 50 times a second (the sound driver) skips every sixth frame on NTSC ([DEVICES.md](DEVICES.md#interrupts-and-timing)).

## 7. Keys, the mouse, the joystick

- **Keys** with `GETIN`. The keys every program shares ([GUI.md](GUI.md#keys-used-everywhere)): RUN/STOP cancels or leaves, C= + Q quits, C= + O and C= + S open and save, F1 the options; the cursor keys move; RETURN does.
- **The mouse**: a 1351 in port 1 ([GUI.md](GUI.md#input-devices), `ports.inc`). With `PORTS_IRQ` (the way now) the frame IRQ calls `mouse_frame` and moves the pointer, the main loop calls `mouse_get` ([GUI.md](GUI.md#input-devices), The pointer in the IRQ); without, once a frame `read_ports`, then `mdelta` on the POT values, `move_axis`, `pointer_pos`; the pointer comes on (`pointer_on`) when the mouse first moves, so a joystick in port 1 still works. `mouse_cell` gives the cell under the pointer. A click is the left button going down; a double click, a second click on the same item within `PORTS_DCLICK` (25) frames.
- **Trap: the button is a key.** The 1351's buttons pull port 1's lines, which the KERNAL's keyboard scan reads as keys (often a space). Do not take "any key" as meaning something about the mouse: a double click was lost that way (Minibench 0.39). Filter: ignore keys while a button is held (txed64), or act only on keys that are yours (Minibench, the chooser), or mask port 1's lines when reading the matrix (KEYCAPS).
- **The joystick** in port 2 (`PORTS_JOY`, `joy_keys` in `ports.inc`): up and down choose, fire does.

## 8. Files

- **Names and types**: a document has an extension and a file type that say what it is (KLING: `.SN64`, USR; [DEVICES.md](DEVICES.md#files-and-drives), [FILES.md](FILES.md) for KLING's format, with a header that is checked on loading).
- **The drive's answers**: read the error channel after every command and after a failed load (or the drive's light keeps flashing); show the drive's own text (`62,FILE NOT FOUND`) on the status line. KLING's `cmd_open`, `read_status`, `status_msg` (apps/kling/disk.inc).
- **Saving over a file**: scratch it, then write (`S0:NAME`), and say so if the scratch fails.
- **Choosing a file**: `common/chooser.inc` ([GUI.md](GUI.md#choosing-a-file)). It needs four zero-page pointers (`ch_p`, `ch_q`, `ch_t`, `ch_c`: lend it yours and keep them around the call), `ch_t_title` ("DRIVE" ending at column 35; in chars14_mac a long run of spaces in it shows the title bar's stripes), the skin (`GLYPHS_FONT`, from glyphs.inc or font.inc included before: it draws in your font, no switch) and its own raster IRQ (it puts the CIA's back: start yours again after it). Options: `CH_VARS` (its variables at an address you lend), `CH_SEGS` (its code and variables in segments of their own), `CH_STAY` (the drive left in the file's directory, the answer the name alone). The answer: `ch_out`, `ch_olen`, `ch_drive`, the type letter in `ch_t1`. KLING's `choose_load` and txed64's `choose` are the two ways of calling it. **Or CHOOSE itself**, run through xdos64's swap (`common/chooseswap.inc`, `+W` in the letters): no chooser in your program (READ's O).
- **Reading files** at any speed, through xdos64's files library or a small stub: `common/fcall.inc` ([FILEAPI.md](FILEAPI.md); CHOOSE, MIDIPLAY, READ use it).
- **A document's file, for a new app**: `common/dfile.inc` (DRUM's): the arguments, reading and writing the file, text on the screen; KLANG and ORGEL still have their own copies.
- **Typing a name**: on the status line ([GUI.md](GUI.md#typing-a-name); KLING's `prompt_start`), edited (CRSR, typing inserts, DEL, HOME) by `common/lineed.inc` ([GUI.md](GUI.md#typing-text): `le_init`, `le_key`, `le_type`; the program draws).

## 9. Sounds

The interface's sounds are abstract, by meaning ([GUI.md](GUI.md#abstract-sounds)): a tick when the choice moves, a select, OK, an error. Two ways to play them:

- **Through xdos64**, when it is loaded (Minibench): its driver and its table of abstract sounds.
- **Built in**: `apps/kling/sound.s` in its small form, in the program's code (`SND_CORE`, `SND_SMALL`, `SND_IN_CODE`; `fx_tab` the program's own table of 12-byte rows, [SPEC.md](SPEC.md)), driven from the frame (`snd_frame`, the NTSC skip). BALLS and PUZZLE do this; their tables were made in KLING.

Stop every voice on quitting (`sys_quit` silences the SID; a driver of your own, or a second SID found at run time, in `quit_hook`).

## 10. Quitting

- The close box, C= + Q, a QUIT button, or (where every key is the program's, as in KEYCAPS) RUN/STOP + RESTORE.
- With unsaved changes, ask first, on the status line ("SAVE CHANGES? Y/N").
- **The tiny preferences** (`common/prefs.inc`, included by app.inc and ports.inc): read them from KEEP when `KEEP_MARK` is `P`; the mouse pointer's colour comes from there already (ports.inc's arrow), the colours on quitting too (sys_back); for long byte-by-byte work, `ACTIVITY` at each step (the border flickers when the user asked for it) and the border put back after. A tight program includes `prefs.inc` first in a segment with room (KLING's CHCODE, MIDIPLAY's and UILAB's HICODE): about 50 bytes.
- `jmp sys_quit` (`common/app.inc`), from anywhere: the keys let go, your `quit_hook` (`QUIT_HOOK = 1`: your own driver's silence, the NMI vector), the voices silent, the IRQ, the VIC registers (the sprites off), then **the system's colours** (border, background, text colour) when KEEP has them (`prefs_colours`, `common/prefs.inc`: the user's, set in PREFS or taken from the boot sector; [PREFERENCES.md](PREFERENCES.md#the-smallest-ones-in-keep)), `MODE`, `$01`, the zero page back, the screen cleared, the KERNAL's cursor reset (else it comes back in a colour of your screen), then `RTS` to BASIC and from there to the shell ([RUNNING.md](RUNNING.md#coming-back)). To print an answer first, `jsr sys_back` instead, print, then `ldx qu_sp / txs / rts` (CHOOSE).
- **The TV switched off** ([GUI.md](GUI.md#quitting-the-tv-switched-off)): `APP_QUITFX = $XX00` before including app.inc, 6 pages free by then, and `sys_quit` calls xdos64's `fx_quit` before it gives the machine back (20 bytes; `APP_TVOFF` and `jsr sys_tvoff` before `sys_back`).
- **Running another program and coming back** (xdos64 0.18): put `W` in the `+` letters and call `sw_run` with the other's command line in BUF, A the drive, Y the end page of what you need kept (0: up to MEMSIZ; less is cheaper and fits more often). First `jsr sys_back`, as for any program you run; carry clear means you are back at the call, everything below the end page as it was: set up your IRQ, font and VIC again, draw the screen and re-read what the other may have changed. Carry set (no REU, an older xdos64, no room): run it the ordinary way. READ's EDIT is the example (`sw_edit`; [XDOS.md](XDOS.md#swapping-a-program-out-to-the-reu)).

## 11. Testing

- **VICE**: `tools/vicetest.py` (its header lists the steps) runs the program in `x64sc` through the binary monitor: keys typed, memory read by label (the `-Ln` file), the screen as text or a PNG, a fake mouse (`fake_ports`, then `poke pos ...` and the buttons in `$02A8`). Run it from the disk through a shell (`build/cli.prg`, then type the name), PAL and NTSC, light and dark.
- **What VICE cannot be driven to do** through the monitor: hold keys in the matrix (`key` fills the keyboard buffer), press RESTORE, hold RUN/STOP. Those wait for the real machine.
- **The real machine**: the user's Ultimate 64 (`make u64` copies the disks there, [BUILD.md](BUILD.md)); a line in the TO TEST list (`data/examples/totest.chk.txt`) for what the user should look at.
- **The feedback line** ([FEEDBACK.md](FEEDBACK.md)): `.include "feedback.inc"` with `FB_ID`, `jsr fb_key` after the main loop's `GETIN`, `jsr fb_icon` after the title bar; then C= + B, C= + @ (or the `@`) in the app sends a text (up to 198 characters, typed in FBLINE) and the screen from the real machine. About 340 bytes; keep $C100-$CBFF out of the IRQ.

## 12. Before it is given out

- The version up, the title showing it.
- The program in `docs/README.md`'s table (with its version), a row in [CLI.md](CLI.md#commands) for a command, a page of its own for an app.
- A changelog entry in `docs/CHANGELOG.md`, under its release, newest first.
- `make prebuilt sizes docindex`; the program in its disks' manifests (`disks/NAME.disk`) and on the built disks.
- What it taught: into the convention pages and this page; what it missed: into [NEEDS.md](NEEDS.md).
