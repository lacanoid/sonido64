# Unsettled

Every question still open, from all the pages, in one list. Each links to where it is discussed. When one is decided, it goes from here into that page (its Settled list, or the text), and the [roadmap](ROADMAP.md) follows.

## Waiting for a decision

Questions put to the user, with a proposal on the table:

| Question | Proposal | Where |
| --- | --- | --- |
| Where the core's library lives: under the KERNAL (now), or in the REU, brought into a window for each call | decided for the REU's own functions (xdos64 0.07: kept in the REU, run in a window under the KERNAL, $FB00-$FEFF since 0.08, $F800-$FEFF since 0.15); still open for the Ultimate functions and the sound driver, which are to become optional in a build | [ROADMAP.md](ROADMAP.md#the-core-xdos64) |
| What else leaves the nucleus | the key-release wait (`l_keys`) moves to the shells; the unused `:*` path goes: about 50 bytes | [ROADMAP.md](ROADMAP.md#the-core-xdos64) |
| Skins for the chooser and dialogs | drawn with the program's font, glyphs and colours, chosen when the program is built: built for the chooser (Sonido64 0.36, KLANG 0.06 in chars14_mac, no font switch; the ROM's unchanged); open: a table at run time only for a chooser or dialog shared by several programs (in the REU or the core), prototyped in UILAB | [GUI.md](GUI.md#choosing-a-file) |
| Transitions on opening and closing | five in UILAB 0.08 (ZOOM, FADE, BLINDS, DISSOLVE, TV OFF), the user to pick one for opening and one for closing; then Minibench plays it before loading (not during: fast loaders turn the interrupts off) and `sys_quit` when a program asks | [GUI.md](GUI.md#transitions-2026-12-12) |
| The menus' click rule | three modes in UILAB 0.07 (MENUS: HYBRID, HOLD as the classic Mac, CLICK as Windows), the user to choose; HYBRID the default for other programs until then | [GUI.md](GUI.md#controls) |
| Pop-up menus and select controls: what is left | built (UILAB 0.06, `common/popup.inc`); open: which apps take it first (Sonido64's fields, KLANG, MIDIPLAY) and whether it moves into the core later (it can read a run-time skin, `PU_SKIN`); without a mouse, a joystick in port 2 as keys opens it with SHIFT+RETURN only | [GUI.md](GUI.md#controls) |
| Resources inside the program file | built for the apps (`NAME.R64`, 2026-12-12): REMX lines (2026-12-13) after the `SYS` line hold `.APP` lines (title, extensions, letters); open: defaults in them, and `NAME.CFG` beside the app overriding them (later) | [RESOURCES.md](RESOURCES.md#program-files-app) |
| RETURN on a `.APP` without a `^` line (and not itself a program): Minibench runs `NAME` from the same drive when it is there | chosen, to confirm (Minibench 0.48; the user was not sure of this last resort): else `NAME.APP NAMES NO PROGRAM` | [RESOURCES.md](RESOURCES.md#program-files-app) |
| Apps as `NAME.R64`, settings in `NAME.CFG`; Minibench's short list | **decided 2026-12-12 (the user), built**: one file for the program and its fixed resource lines (REMX lines); commands and shells keep plain names; every shell's `sh_run` tries `NAME.R64` when `NAME` is not there; the short list (Minibench 0.51, A): the first file, `.R64` apps, documents, directories and disk images, when the whole list does not fit on a screen. Still to build: the user's settings in `NAME.CFG` | [RESOURCES.md](RESOURCES.md#program-files-app) |
| Layered and chained instruments (fat sounds, D-50-style morphing) | built: layers (MIDIPLAY 0.08, KLANG 0.04, `.IN64` v3) and chains (MIDIPLAY 0.09, KLANG 0.07, `.IN64` v4: one or two steps, after n frames or the wave table's end, the envelope going on or a new attack, a glide or the pitch kept); open: whether two steps are enough, a chain step that loops back (a timbre that alternates), and the sounds in GM.IN64 (to be heard on the real machine) | [SOUND.md](SOUND.md#chains-as-built-2026-12-12) |
| Separators as virtual folders on drives without directories | a separator heads a folder in Minibench's list (and the chooser's); the disk unchanged | [MINIBENCH.md](MINIBENCH.md#directories) |
| pip's arguments, to look into more (the user, 2026-12-14: "make a note for us to look into pip arguments some more."): several sources (`PIP A B 9:` copied nothing in 0.73 and said nothing), the order (`DEST=SRC` and `SRC [TO] DEST`), drives and folders in names, switches' places, wildcards to a name | the standard forms (the user, 2026-12-14): `A` types A to the screen, `A=B` copies B to A, `A=B+C+D` joins B, C and D into A; and "look what CP/M and RT11 pip do and what we might be missing": pip 0.03 (being built) does `+` (and `,`), several sources and `/V`, and lists CP/M's and RT-11's other options in PIP.md to choose from (devices such as the printer, `/Q` confirm each, line numbers, start and stop at a string) | [PIP.md](PIP.md) |
| Minibench's builds: ubench, bench, mb64 | one build that uses xdos64 when it is there; depends on where the library lives | [ROADMAP.md](ROADMAP.md#shells-commands-and-files) |

## Chosen while building, to confirm

Small choices made along the way, easy to change:

| Choice | Made | Where |
| --- | --- | --- |
| Assign names are 1 to 4 letters, `U` kept for the Ultimate | so the table has fixed-size entries (the Amiga's `FONTS:` would need 5) | [COMMANDS.md](COMMANDS.md#file-specs-and-assigns) |
| A new LINES file loads at $A000 | the RAM under BASIC, where the core would keep lists | [EDITOR.md](EDITOR.md) |
| F1 in txed64 switches the mode (TEXT, LINES, BASIC) | F1 was planned for the options; the mode is the first of them | [EDITOR.md](EDITOR.md#keys) |
| txed64 starts at $7F00 (was $8300), its small tables in the tape buffer | 1 KB more for the code (LINES mode, the buttons, faster drawing), as much less for the text; the tape buffer not free while it runs | [EDITOR.md](EDITOR.md) |
| SHIFT+RETURN opens the focused item's pop-up menu | the right button acts as SHIFT elsewhere (BALLS, LISSAJOUS, PUZZLE) | [GUI.md](GUI.md#controls) |
| A run-time skin is a 24-byte table read as `lda skin+N` (UILAB) | apps keep build-time skins; the table is for a piece shared by all (a chooser or menu in the core or REU) | [GUI.md](GUI.md#choosing-a-file) |
| Without a table given, the core's REU partition, `XDOS`, is the REU's top two banks (128 KB; the top bank with a 128 KB REU; xdos64 0.24) | enough for Minibench, the other shells and a swap frame, and leaves the rest of the REU to the user | [XDOS.md](XDOS.md#partitions) |

## The core (xdos64)

- **Some or all of run64 on a cartridge** (the user, 2026-12-12: "at some point"). The study, with what the Ultimate emulates, the memory map, sizes, the start from reset, settings in the flash, a first step and the questions for the user: [CARTRIDGE.md](CARTRIDGE.md). To think through:
  - **Which kind:** a plain 8/16 KB ROM (ROML at $8000, ROMH at $A000) holds about the core and Minibench; a bank-switched one (EasyFlash: 1 MB of flash, writable, which the U64 emulates from a .crt) could hold every app, the instruments and the settings, and start them with no disk at all.
  - **The memory map:** while a cartridge's ROM is mapped, its area reads as ROM. We use that RAM: txed64's editor at $7400-$9FFF, the chooser under BASIC at $A000 (txed64), xdos64's library under the KERNAL. The usual way, and the simplest here: the cartridge copies what is asked for into RAM and switches itself off, so the map stays as it is now; only a few bytes (a bank switch and a copy loop, in the I/O area or the stack page) stay to fetch the next app.
  - **What it changes:** apps start in a moment (flash, not the serial bus); settings saved to the flash (.CFG); the disk keeps the user's documents. The launcher and KEEP would need a "load from the cartridge" path beside LOAD.
  - **To find out:** which cartridge types the U64 and the 1541 Ultimate II+ emulate and can be sent over its network interface (a .crt with `make u64`); whether stock C64 users (a real EasyFlash) are worth a build.

- The file chooser's mask (a program's types and extensions) and hidden files, before Minibench's views. ([GUI.md](GUI.md#choosing-a-file))
- Minibench's simple and full views (decided, to be built later; USR files always shown). ([MINIBENCH.md](MINIBENCH.md#the-short-list))
- The core is above all the REU's manager; without an REU, a resident loader for the shells. The file chooser in two sizes, the big one in the REU: first among the services. ([MEMORY.md](MEMORY.md#three-kinds-of-programs), [GUI.md](GUI.md#choosing-a-file))
- Three kinds of programs (native, aware, unaware) and which services the core gives: proposed; which come first, and whether the sound apps become native. ([MEMORY.md](MEMORY.md#three-kinds-of-programs))
- Where the core keeps more than one page of parts, and how a program asks the nucleus for one. ([XDOS.md](XDOS.md#to-settle))
- Bringing the core back after a program destroyed it: from disk or the REU, by itself, when a shell finds the signatures gone. ([XDOS.md](XDOS.md#to-settle))
- Keeping the capabilities in a file, so a cold start need not test again. ([ROADMAP.md](ROADMAP.md#the-core-xdos64))
- The REU: reusing the pages of replaced blocks, deleting a block (now only a new EBR frees them). ([ROADMAP.md](ROADMAP.md#the-reu))
- Where the core keeps the defined commands and the assigns: the REU, or the RAM under BASIC or the KERNAL. ([COMMANDS.md](COMMANDS.md#to-settle))
- The build with assigns: which KERNAL calls it catches (OPEN, LOAD, SAVE; drive commands on channel 15 too?), and how a search path is tried (each place until the drive no longer answers `62, FILE NOT FOUND`). ([COMMANDS.md](COMMANDS.md#to-settle))

## Shells and commands

- **Built-in commands as letters** (the user, 2026-12-12, a guideline): mostly symbols (no disk search, never a program's name), letters with care; one or two characters from tables, after kmon64's (Supermon's); the names in the defined commands. To agree: the letters and groups, and which of ours change ([COMMANDS.md](COMMANDS.md#built-in-commands-letters-a-guideline)).

- How a program returns a result beyond how it ended (an exit code). ([SHELL.md](SHELL.md#arguments)) Settled 2026-12-12: the last command line is CLI's, for `!`, kept in its file and so in the REU with it; without an REU only until the next program; imon keeps none.
- How a command set is chosen: copied into `CLI.APP` (now), or named by a setting; and whether `CLI.APP` is kept in the core instead of read at each start.
- Program files (`.APP`): the kinds of line beyond CLI's commands (`?` `^` `=` `.` `,` `+ ! #`) are designed, not read yet; whether `APPS` becomes an index made from them; whether a `.APP` folder may hold its program. ([RESOURCES.md](RESOURCES.md#program-files-app)) ([COMMANDS.md](COMMANDS.md#to-settle))
- Which commands become internal to imon (TYPE, ASSIGN) and which stay programs. ([COMMANDS.md](COMMANDS.md#to-settle))
- Whether `0:`, a CBM drive number, may follow the device in a file spec (`8:0:NAME`). ([COMMANDS.md](COMMANDS.md#to-settle))
- Batch files in CLI: settled 2026-12-14 (CLI 0.20): their state in CLI's copy in the REU and at $DFA7-$DFFF, under the I/O (a mark and a sum), not in the core; they go on after a program without xdos64 too. ([COMMANDS.md](COMMANDS.md#batch-files))
- What goes into CLI, beyond imon: requirement checks, history, wildcards, redirection. ([COMMANDS.md](COMMANDS.md#a-bigger-shell-cli))

## Apps and files

- What the system gives apps: dialogs from the core or carried by each app; a frame IRQ owned by the system or an include; dialogs in the app's font or the ROM's. ([NEEDS.md](NEEDS.md#questions))
- Whether an app names its icon on its `APPS` line. ([MINIBENCH.md](MINIBENCH.md#opening-documents-the-apps-table))
- Whose bits win when a program carries its own and the `APPS` line gives others: the list's (it is the user's), or the stricter of the two. ([SYS.md](SYS.md#capabilities))
- Which files Minibench and the chooser hide as unimportant, and the key that shows them all. ([DEVICES.md](DEVICES.md#files-and-drives))

## Resources

- The line format of pictures (sprites, characters, icons): the header word, the characters for the colours. ([RESOURCES.md](RESOURCES.md#to-settle))
- Whether one file may hold resources of several kinds. ([RESOURCES.md](RESOURCES.md#to-settle))
- Where a program finds its resources: beside it, through an assign (`RES:`), kept by the core. ([RESOURCES.md](RESOURCES.md#to-settle))
- Which identifier groups (the line number's high byte) are which kinds of resources. ([RESOURCES.md](RESOURCES.md#finding-a-resource-by-its-number))

## The editor

- Whether the resident build fits in 3 KB at $C000-$CBFF, or leaves something out, brings parts in through the nucleus, or puts them under the ROMs. The TPA build's code is now about 6.6 KB, so the resident build needs a cut-down editor or parts kept elsewhere. ([EDITOR.md](EDITOR.md#open-questions))

## The interface

- One way to ask a question and to type a name, shared by all programs (Sonido64 and Minibench each have their own). ([GUI.md](GUI.md#aims-not-yet-reached))
- Whether sounds can be switched off, and where that setting lives. ([ROADMAP.md](ROADMAP.md#the-interface))
