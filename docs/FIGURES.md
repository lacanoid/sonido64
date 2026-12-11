# Figures and tables

Every picture and table in the documentation, in reading order (the docs as [README.md](README.md) lists them). Made by `tools/docindex.py` at each `make`: do not edit by hand. Words used throughout are in the [glossary](GLOSSARY.md).

## Figures (26)

| # | Figure | Where |
| --- | --- | --- |
| 1 | [The parts: shells, the launcher, programs, the core](img/diagrams/overview.svg) | [README](README.md#the-core), The core |
| 2 | [The parts and what each is responsible for](img/diagrams/components.svg) | [README](README.md#the-core), The core |
| 3 | [What is done and what is next](img/diagrams/roadmap.svg) | [ROADMAP](ROADMAP.md#roadmap), Roadmap |
| 4 | [The 12 bytes of an effect](img/diagrams/spec_row.svg) | [SPEC](SPEC.md#1-the-effect-format-12-bytes-per-row), 1. The effect format: 12 bytes per row |
| 5 | [A voice, frame by frame](img/diagrams/spec_frame.svg) | [SPEC](SPEC.md#2-the-sound-driver), 2. The sound driver |
| 6 | [A table file, byte by byte](img/diagrams/files_table.svg) | [FILES](FILES.md#table-file-usr), Table file (USR) |
| 7 | [TXED64 in memory, as loaded and running](img/diagrams/editor_memory.svg) | [EDITOR](EDITOR.md#what-is-built-006), What is built (0.06) |
| 8 | [Lines in memory, and the three modes](img/diagrams/editor_lines.svg) | [EDITOR](EDITOR.md#what-is-built-006), What is built (0.06) |
| 9 | [Minibench's screen: the list's columns](img/diagrams/minibench_screen.svg) | [MINIBENCH](MINIBENCH.md#use), Use |
| 10 | [What RETURN does with each kind of file](img/diagrams/minibench_open.svg) | [MINIBENCH](MINIBENCH.md#use), Use |
| 11 | [A line of APPS word by word, and its letters as bits](img/diagrams/commands_line.svg) | [MINIBENCH](MINIBENCH.md#opening-documents-apps-planned), Opening documents: APPS (planned) |
| 12 | [Running a program from Minibench and coming back: a sequence diagram](img/diagrams/running_seq.svg) | [RUNNING](RUNNING.md#coming-back), Coming back |
| 13 | [Shells: Minibench, imon, amon, all through BUF and the launcher](img/diagrams/shell_kinds.svg) | [SHELL](SHELL.md#our-shells), Our shells |
| 14 | [A command line in BUF, and COUNT](img/diagrams/shell_args.svg) | [SHELL](SHELL.md#arguments), Arguments |
| 15 | [How imon finds what a typed line runs](img/diagrams/commands_lookup.svg) | [COMMANDS](COMMANDS.md#commands-planned), Commands (planned) |
| 16 | [A file spec, and an assign](img/diagrams/commands_spec.svg) | [COMMANDS](COMMANDS.md#file-specs-and-assigns), File specs and assigns |
| 17 | [What xdos64 puts in CORE, NUCLEUS and UNDERKERNAL](img/diagrams/xdos_memory.svg) | [XDOS](XDOS.md#memory), Memory |
| 18 | [A call through the stub: a sequence diagram](img/diagrams/xdos_call.svg) | [XDOS](XDOS.md#the-ultimate-library), The Ultimate library |
| 19 | [What the REU holds](img/diagrams/xdos_reu.svg) | [XDOS](XDOS.md#the-reus-code), The REU's code |
| 20 | [The screen as one window](img/diagrams/gui_window.svg) | [GUI](GUI.md#the-screen), The screen |
| 21 | [The status line: question, message, status](img/diagrams/gui_bottom.svg) | [GUI](GUI.md#the-status-line-row-24-status-messages-questions), The status line (row 24): status, messages, questions |
| 22 | [The C64 memory map with the named areas](img/diagrams/sys_memory.svg) | [SYS](SYS.md#named-areas), Named areas |
| 23 | [The memory models: where a program runs](img/diagrams/sys_models.svg) | [SYS](SYS.md#memory-models-where-a-program-runs), Memory models: where a program runs |
| 24 | [Capabilities against requirements: one AND](img/diagrams/sys_caps.svg) | [SYS](SYS.md#capabilities), Capabilities |
| 25 | [$00-$3F](img/chars14_mac_00-3F.png) | [FONT](FONT.md#interface-pieces-00-3f), Interface pieces ($00-$3F) |
| 26 | [$40-$FF](img/chars14_mac_40-FF.png) | [FONT](FONT.md#the-rest), The rest |

## Tables (90)

| # | Table | Columns | Rows | Where |
| --- | --- | --- | --- | --- |
| 1 | Apps: opened from Minibench | App, Opens, Version, Read | 2 | [README](README.md#apps-opened-from-minibench) |
| 2 | Shells: where programs are started | Shell, What, Version, Read | 3 | [README](README.md#shells-where-programs-are-started) |
| 3 | Commands: run from a shell's command line | Command, Does, Version, Read | 14 | [README](README.md#commands-run-from-a-shells-command-line) |
| 4 | The core | Part, What, Read | 5 | [README](README.md#the-core) |
| 5 | The programs | Program, Now, Status, Next | 16 | [ROADMAP](ROADMAP.md#the-programs) |
| 6 | The core (xdos64) | Item, Status, Notes | 15 | [ROADMAP](ROADMAP.md#the-core-xdos64) |
| 7 | The REU | Item, Status, Notes | 10 | [ROADMAP](ROADMAP.md#the-reu) |
| 8 | Shells, commands and files | Item, Status, Notes | 13 | [ROADMAP](ROADMAP.md#shells-commands-and-files) |
| 9 | The interface | Item, Status, Notes | 5 | [ROADMAP](ROADMAP.md#the-interface) |
| 10 | The documentation | Item, Status | 3 | [ROADMAP](ROADMAP.md#the-documentation) |
| 11 | 1. The effect format: 12 bytes per row | Byte, Name, Range, Meaning | 10 | [SPEC](SPEC.md#1-the-effect-format-12-bytes-per-row) |
| 12 | Table file (USR) | Bytes, What | 6 | [FILES](FILES.md#table-file-usr) |
| 13 | Two builds | TPA build (`txed64`), first, Resident build (`txed64r`), later | 5 | [EDITOR](EDITOR.md#two-builds) |
| 14 | How BASIC stores text | Bytes, What | 4 | [EDITOR](EDITOR.md#how-basic-stores-text) |
| 15 | Keys | Key, What | 19 | [EDITOR](EDITOR.md#keys) |
| 16 | Memory | Where, What | 3 | [EDITOR](EDITOR.md#memory) |
| 17 | Use | Key, What it does | 9 | [MINIBENCH](MINIBENCH.md#use) |
| 18 | Memory the shell keeps | Where, What | 3 | [RUNNING](RUNNING.md#memory-the-shell-keeps) |
| 19 | What a program must do to return nicely | What, Why | 7 | [RUNNING](RUNNING.md#what-a-program-must-do-to-return-nicely) |
| 20 | Our shells | Shell, What, Status | 3 | [SHELL](SHELL.md#our-shells) |
| 21 | The launcher | Bytes, What | 7 | [SHELL](SHELL.md#the-launcher) |
| 22 | imon | Command, What | 7 | [SHELL](SHELL.md#imon) |
| 23 | amon | amon's own, more than imon's, What | 4 | [SHELL](SHELL.md#amon) |
| 24 | Commands | Command, What | 11 | [SHELL](SHELL.md#commands) |
| 25 | Internal commands | Command, Does | 5 | [COMMANDS](COMMANDS.md#internal-commands) |
| 26 | Command sets | Does, How, in imon, AmigaDOS, CP/M, MS-DOS, Unix, VMS, RT-11 | 13 | [COMMANDS](COMMANDS.md#command-sets) |
| 27 | File specs and assigns | Device, Meaning, Path | 5 | [COMMANDS](COMMANDS.md#file-specs-and-assigns) |
| 28 | Batch files | Bytes, What | 5 | [COMMANDS](COMMANDS.md#batch-files) |
| 29 | Memory | Area, Where, What xdos64 puts there | 3 | [XDOS](XDOS.md#memory) |
| 30 | The nucleus ($CF00) | Address, What | 7 | [XDOS](XDOS.md#the-nucleus-cf00) |
| 31 | The Ultimate library | Address, What | 3 | [XDOS](XDOS.md#the-ultimate-library) |
| 32 | The sound driver | Function, Does | 4 | [XDOS](XDOS.md#the-sound-driver) |
| 33 | The EBR | Offset, What | 4 | [XDOS](XDOS.md#the-ebr) |
| 34 | The EBR | Function, Does | 5 | [XDOS](XDOS.md#the-ebr) |
| 35 | Builds (planned) | Build, For, The library | 3 | [XDOS](XDOS.md#builds-planned) |
| 36 | The screen | Row, What | 5 | [GUI](GUI.md#the-screen) |
| 37 | Colours | Name, Light, Dark, Meaning | 12 | [GUI](GUI.md#colours) |
| 38 | Fonts | Variant, Characters, Highlight, Status | 3 | [GUI](GUI.md#fonts) |
| 39 | Keys used everywhere | Key, Meaning | 7 | [GUI](GUI.md#keys-used-everywhere) |
| 40 | C= + key: the program-wide commands | Keys, Command | 10 | [GUI](GUI.md#c--key-the-program-wide-commands) |
| 41 | Abstract sounds | Sound, Row, It means, Minibench plays it | 15 | [GUI](GUI.md#abstract-sounds) |
| 42 | Memory | Where, Who | 10 | [SYS](SYS.md#memory) |
| 43 | Named areas | Name, Where, Size, What | 8 | [SYS](SYS.md#named-areas) |
| 44 | Memory models: where a program runs | Model, Where, Starts with, Stays?, Examples | 5 | [SYS](SYS.md#memory-models-where-a-program-runs) |
| 45 | Capabilities | Byte, Bits | 6 | [SYS](SYS.md#capabilities) |
| 46 | Capabilities | Byte, Kind, Bits | 6 | [SYS](SYS.md#capabilities) |
| 47 | The letters | Letter, Bit | 18 | [SYS](SYS.md#the-letters) |
| 48 | The letters | Letter, Needs | 10 | [SYS](SYS.md#the-letters) |
| 49 | The letters | Letter, Area | 9 | [SYS](SYS.md#the-letters) |
| 50 | The letters | Program, +` capabilities, !` needs, #` writes | 12 | [SYS](SYS.md#the-letters) |
| 51 | Files and drives | Type, What, Extension | 3 | [SYS](SYS.md#files-and-drives) |
| 52 | Files and drives | Extension, CBM type, What, Opened with | 5 | [SYS](SYS.md#files-and-drives) |
| 53 | Layout | Codes, What | 7 | [FONT](FONT.md#layout) |
| 54 | Interface pieces ($00-$3F) | Code, Name, Piece | 11 | [FONT](FONT.md#interface-pieces-00-3f) |
| 55 | Characters in common | Characters, PETSCII graphics, PETSCII text, chars14_mac (gui64) | 14 | [GLYPHS](GLYPHS.md#characters-in-common) |
| 56 | What is available everywhere | Name, Function, PETSCII, gui64 | 16 | [GLYPHS](GLYPHS.md#what-is-available-everywhere) |
| 57 | Arrows and keys | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 10 | [GLYPHS](GLYPHS.md#arrows-and-keys) |
| 58 | Controls | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 11 | [GLYPHS](GLYPHS.md#controls) |
| 59 | Scroll bars | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 4 | [GLYPHS](GLYPHS.md#scroll-bars) |
| 60 | Lines, frames, windows | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 11 | [GLYPHS](GLYPHS.md#lines-frames-windows) |
| 61 | Fills | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 5 | [GLYPHS](GLYPHS.md#fills) |
| 62 | Objects and text | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 14 | [GLYPHS](GLYPHS.md#objects-and-text) |
| 63 | The sets' layouts | Codes, PETSCII (screen codes), IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 4 | [GLYPHS](GLYPHS.md#the-sets-layouts) |
| 64 | The programs | Program, Bytes, Blocks, What | 14 | [SIZES](SIZES.md#the-programs) |
| 65 | Minibench's build options | Build, ROMFONT, DRIVE_U, ULT_BUILTIN, Bytes, Blocks, Code + data, Font, BSS | 7 | [SIZES](SIZES.md#minibenchs-build-options) |
| 66 | Modules | Module, Bytes, Where it runs, In | 6 | [SIZES](SIZES.md#modules) |
| 67 | Modules | Routine, Bytes, For | 62 | [SIZES](SIZES.md#modules) |
| 68 | Waiting for a decision | Question, Proposal, Where | 3 | [UNSETTLED](UNSETTLED.md#waiting-for-a-decision) |
| 69 | Chosen while building, to confirm | Choice, Made, Where | 5 | [UNSETTLED](UNSETTLED.md#chosen-while-building-to-confirm) |
| 70 | Files | Does, C64 (drive, imon), AmigaDOS, CP/M, RT-11, MS-DOS, Unix, VMS | 12 | [CMDSETS](CMDSETS.md#files) |
| 71 | Directories and drives | Does, C64 (drive, imon), AmigaDOS, CP/M, RT-11, MS-DOS, Unix, VMS | 12 | [CMDSETS](CMDSETS.md#directories-and-drives) |
| 72 | Programs and the shell | Does, C64 (drive, imon), AmigaDOS, CP/M, RT-11, MS-DOS, Unix, VMS | 12 | [CMDSETS](CMDSETS.md#programs-and-the-shell) |
| 73 | The system | Does, C64 (drive, imon), AmigaDOS, CP/M, RT-11, MS-DOS, Unix, VMS | 7 | [CMDSETS](CMDSETS.md#the-system) |
| 74 | What is kept as resources | Resource, What, Where it is described | 6 | [RESOURCES](RESOURCES.md#what-is-kept-as-resources) |
| 75 | Program files (.APP) | First character, The line, Example | 8 | [RESOURCES](RESOURCES.md#program-files-app) |
| 76 | Finding a resource by its number | Lines, A group (example) | 4 | [RESOURCES](RESOURCES.md#finding-a-resource-by-its-number) |
| 77 | Binary data as text: base32 | Data, Bytes, Base32 | 4 | [RESOURCES](RESOURCES.md#binary-data-as-text-base32) |
| 78 | Lines in memory, and our own LNKPRG | Routine, What | 5 | [INTERNALS](INTERNALS.md#lines-in-memory-and-our-own-lnkprg) |
| 79 | Lines in memory, and our own LNKPRG | Where, When | 3 | [INTERNALS](INTERNALS.md#lines-in-memory-and-our-own-lnkprg) |
| 80 | 1. Start from an example | You are writing, Start from, Why | 6 | [APPS](APPS.md#1-start-from-an-example) |
| 81 | The family | App, Makes or plays, A sound is, Played by | 4 | [SOUND](SOUND.md#the-family) |
| 82 | An effect and an instrument | Effect (Sonido64), Instrument | 6 | [SOUND](SOUND.md#an-effect-and-an-instrument) |
| 83 | How other SID players do it | Player, Instrument, Changes over time, Hard restart | 6 | [SOUND](SOUND.md#how-other-sid-players-do-it) |
| 84 | An instrument, the second proposal (16 bytes) | Byte, Name, Meaning | 13 | [SOUND](SOUND.md#an-instrument-the-second-proposal-16-bytes) |
| 85 | Examples on the disk | File, Piece, Bars, Notes at once, Size | 1 | [MIDI](MIDI.md#examples-on-the-disk) |
| 86 | Its parts, and what they share | Part, From, New | 5 | [MIDI](MIDI.md#its-parts-and-what-they-share) |
| 87 | What Sonido64 builds for itself | Part, In Sonido64, Shared now, Who else has one | 14 | [NEEDS](NEEDS.md#what-sonido64-builds-for-itself) |
| 88 | In order | #, Need, Where it lives, Size, roughly | 7 | [NEEDS](NEEDS.md#in-order) |
| 89 | What the first run64 has | Part, Where, What it is | 17 | [FROM-RUN64](FROM-RUN64.md#what-the-first-run64-has) |
| 90 | What to bring, and how | Part, Proposal, Why | 14 | [FROM-RUN64](FROM-RUN64.md#what-to-bring-and-how) |
