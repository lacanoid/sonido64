# Unsettled

Every question still open, from all the pages, in one list. Each links to where it is discussed. When one is decided, the decision goes into that page and the question leaves this list; the [roadmap](ROADMAP.md) follows.

## Waiting for a decision

Questions put to the user, with a proposal on the table:

| Question | Proposal | Where |
| --- | --- | --- |
| The Ultimate functions and the sound driver: under the KERNAL (now), or optional, in the REU as its own functions are (xdos64 0.07) | to become optional in a build | [ROADMAP.md](ROADMAP.md#the-core-xdos64) |
| What else leaves the nucleus | the key-release wait (`l_keys`) moves to the shells; the unused `:*` path goes: about 50 bytes | [ROADMAP.md](ROADMAP.md#the-core-xdos64) |
| Fonts for more languages, for every program (the user, 2026-12-28) | a base and 1 KB halves (Central and Western first), one table for all; how a text says which half it uses | [FONT.md](FONT.md#fonts-for-more-languages) |
| Skins at run time | skins are chosen when a program is built (the chooser's: KLING, KLANG); a table read at run time only for a chooser or dialog shared by several programs (in the REU or the core), prototyped in UILAB | [GUI.md](GUI.md#choosing-a-file) |
| The menus' click rule | three modes in UILAB (HYBRID, HOLD as the classic Mac, CLICK as Windows), the user to choose; HYBRID the default until then | [GUI.md](GUI.md#controls) |
| Pop-up menus and select controls (`common/popup.inc`): which apps take them next (KLING's fields, KLANG, MIDIPLAY; KLING's menu and Minibench have them), and whether they move into the core | the core could read a run-time skin (`PU_SKIN`); without a mouse, a joystick in port 2 as keys opens one with SHIFT+RETURN only | [GUI.md](GUI.md#controls) |
| Resources inside the program file (`NAME.R64`): defaults in them, overridden by `NAME.CFG` beside the app | later | [RESOURCES.md](RESOURCES.md#program-files-app) |
| RETURN on a `.APP` without a `^` line (and not itself a program) | Minibench runs `NAME` from the same drive when it is there (0.48), else `NAME.APP NAMES NO PROGRAM`: chosen, to confirm | [RESOURCES.md](RESOURCES.md#program-files-app) |
| Chained instruments (`.IN64` v4): are two steps enough; a step that loops back (a timbre that alternates); the sounds in GM.IN64 | to be heard on the real machine | [SOUND.md](SOUND.md#chains-as-built-2026-12-12) |
| pip's argument forms: what more to take from CP/M's and RT-11's PIP (devices such as the printer, line numbers, start and stop at a string) | `A`, `A=B`, `A=B+C+D`, several sources, `/V`, `/Q` built; the rest listed to choose from | [PIP.md](PIP.md#beside-cpm-and-rt-11) |
| Minibench's builds: ubench, bench, mb64 | one build that uses xdos64 when it is there; depends on where the library lives | [ROADMAP.md](ROADMAP.md#shells-commands-and-files) |

## Chosen while building, to confirm

Small choices made along the way, easy to change:

| Choice | Made | Where |
| --- | --- | --- |
| A new LINES file loads at $A000 | the RAM under BASIC, where the core would keep lists | [EDITOR.md](EDITOR.md) |
| SHIFT+RETURN opens the focused item's pop-up menu | the right button acts as SHIFT elsewhere (BALLS, LISSAJOUS, PUZZLE) | [GUI.md](GUI.md#controls) |
| A run-time skin is a 24-byte table read as `lda skin+N` (UILAB) | apps keep build-time skins; the table is for a piece shared by all (a chooser or menu in the core or REU) | [GUI.md](GUI.md#choosing-a-file) |
| Without a table given, the core's REU partition, `XDOS`, is the REU's top two banks (the top bank with a 128 KB REU; xdos64 0.24) | enough for Minibench, the other shells and a swap frame, and leaves the rest of the REU to the user | [XDOS.md](XDOS.md#partitions) |

## The core (xdos64)

- **More of run64 on a cartridge**: KICK64 (16 KB, boots a disk) is built; a bank-switched one (EasyFlash: every app, the instruments, settings in the flash, no disk) is a study, with its questions for the user. ([CARTRIDGE.md](CARTRIDGE.md))
- The file chooser's mask (a program's types and extensions) and hidden files. ([GUI.md](GUI.md#choosing-a-file))
- The core is above all the REU's manager; without an REU, a resident loader for the shells. The file chooser in two sizes, the big one in the REU: first among the services. ([MEMORY.md](MEMORY.md#three-kinds-of-programs), [GUI.md](GUI.md#choosing-a-file))
- Three kinds of programs (native, aware, unaware) and which services the core gives: proposed; which come first, and whether the sound apps become native. ([MEMORY.md](MEMORY.md#three-kinds-of-programs))
- Where the core keeps more than one page of parts, and how a program asks the nucleus for one. ([XDOS.md](XDOS.md#to-settle))
- Bringing the core back after a program destroyed it: from disk or the REU, by itself, when a shell finds the signatures gone. ([XDOS.md](XDOS.md#to-settle))
- Keeping the capabilities in a file, so a cold start need not test again. ([ROADMAP.md](ROADMAP.md#the-core-xdos64))
- The REU: reusing the pages of replaced blocks, deleting a block (now only a new EBR frees them). ([ROADMAP.md](ROADMAP.md#the-reu))
- Where the core keeps the defined commands: the REU, or the RAM under BASIC or the KERNAL. ([COMMANDS.md](COMMANDS.md#to-settle))
- The build with assigns for every program: which KERNAL calls it catches (OPEN, LOAD, SAVE; drive commands on channel 15 too?), and how a search path is tried (each place until the drive no longer answers `62, FILE NOT FOUND`). ([COMMANDS.md](COMMANDS.md#to-settle))

## Shells and commands

- **Built-in commands as letters** (a guideline, 2026-12-12): mostly symbols (no disk search, never a program's name), letters with care; one or two characters from tables, after kmon64's (Supermon's). To agree: the letters and groups, and which of ours change. ([COMMANDS.md](COMMANDS.md#built-in-commands-letters-a-guideline))
- How a program returns a result beyond how it ended (an exit code). ([SHELL.md](SHELL.md#arguments))
- How a command set is chosen: copied into `CLI.APP` (now), or named by a setting; and whether `CLI.APP` is kept in the core instead of read at each start.
- Resource lines: the kinds of line beyond CLI's commands (`?` `^` `=` `.` `,` `+ ! #`) not all read yet; whether a folder may hold an app's program. ([RESOURCES.md](RESOURCES.md#program-files-app), [COMMANDS.md](COMMANDS.md#to-settle))
- Whether `0:`, a CBM drive number, may follow the device in a file spec (`8:0:NAME`). ([COMMANDS.md](COMMANDS.md#to-settle))
- What else goes into CLI, beyond imon: requirement checks, redirection. ([COMMANDS.md](COMMANDS.md#a-bigger-shell-cli))

## Apps and files

- What the system gives apps: dialogs from the core or carried by each app; a frame IRQ owned by the system or an include; dialogs in the app's font or the ROM's. ([NEEDS.md](NEEDS.md#questions))
- Whose bits win when a program carries its own and the apps table gives others: the table's (it is the user's), or the stricter of the two. ([SYS.md](SYS.md#capabilities))
- Which files Minibench and the chooser hide as unimportant, and the key that shows them all. ([DEVICES.md](DEVICES.md#files-and-drives))

## Resources

- The line format of pictures (sprites, characters): the header word, the characters for the colours. ([RESOURCES.md](RESOURCES.md#to-settle))
- Where a program finds its resources: beside it, through an assign (`RES:`), kept by the core. ([RESOURCES.md](RESOURCES.md#to-settle))
- Which identifier groups (the line number's high byte) are which kinds of resources. ([RESOURCES.md](RESOURCES.md#finding-a-resource-by-its-number))

## The editor

- Whether the resident build fits in 3 KB at $C000-$CBFF, or leaves something out, brings parts in through the nucleus, or puts them under the ROMs. The TPA build's code is now about 10.4 KB, so the resident build needs a cut-down editor or parts kept elsewhere. ([EDITOR.md](EDITOR.md#open-questions))

## The interface

- One way to ask a question and to type a name, shared by all programs (KLING and Minibench each have their own). ([GUI.md](GUI.md#aims-not-yet-reached))
