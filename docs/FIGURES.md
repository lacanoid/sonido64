# Figures and tables

Every picture and table in the documentation, in reading order (the docs as [README.md](README.md) lists them). Made by `tools/docindex.py` at each `make`: do not edit by hand. Words used throughout are in the [glossary](GLOSSARY.md).

## Figures (48)

| # | Figure | Where |
| --- | --- | --- |
| 1 | [The parts: shells, the launcher, programs, the core](img/diagrams/overview.svg) | [README](README.md#the-core-its-parts), The core: its parts |
| 2 | [The parts and what each is responsible for](img/diagrams/components.svg) | [README](README.md#the-core-its-parts), The core: its parts |
| 3 | [Minibench's screen: the list's columns](img/diagrams/minibench_screen.svg) | [MINIBENCH](MINIBENCH.md#use), Use |
| 4 | [What RETURN does with each kind of file](img/diagrams/minibench_open.svg) | [MINIBENCH](MINIBENCH.md#use), Use |
| 5 | [A line of APPS word by word, and its letters as bits](img/diagrams/commands_line.svg) | [MINIBENCH](MINIBENCH.md#the-first-design-2026-12-10-for-the-record), The first design (2026-12-10), for the record |
| 6 | [Shells: Minibench, imon, CLI, all through BUF and the launcher](img/diagrams/shell_kinds.svg) | [SHELL](SHELL.md#our-shells), Our shells |
| 7 | [A command line in BUF, and COUNT](img/diagrams/shell_args.svg) | [SHELL](SHELL.md#arguments), Arguments |
| 8 | [Running a program from Minibench and coming back: a sequence diagram](img/diagrams/running_seq.svg) | [RUNNING](RUNNING.md#coming-back), Coming back |
| 9 | [The 12 bytes of an effect](img/diagrams/spec_row.svg) | [SPEC](SPEC.md#1-the-effect-format-12-bytes-per-row), 1. The effect format: 12 bytes per row |
| 10 | [A voice, frame by frame](img/diagrams/spec_frame.svg) | [SPEC](SPEC.md#2-the-sound-driver), 2. The sound driver |
| 11 | [A table file, byte by byte](img/diagrams/files_table.svg) | [FILES](FILES.md#table-file-usr), Table file (USR) |
| 12 | [TXED64 in memory, as loaded and running](img/diagrams/editor_memory.svg) | [EDITOR](EDITOR.md#what-is-built-006), What is built (0.06) |
| 13 | [Lines in memory, and the three modes](img/diagrams/editor_lines.svg) | [EDITOR](EDITOR.md#what-is-built-006), What is built (0.06) |
| 14 | [The four waveforms and four pulse widths](img/synth/waveforms.svg) | [SYNTHESIS](SYNTHESIS.md#1-the-sid-for-synth-people), 1. The SID, for synth people |
| 15 | [The envelope of a string and of a bass, from the chip's rules](img/synth/adsr.svg) | [SYNTHESIS](SYNTHESIS.md#1-the-sid-for-synth-people), 1. The SID, for synth people |
| 16 | [The filter's three modes around the cutoff, with resonance](img/synth/filter.svg) | [SYNTHESIS](SYNTHESIS.md#1-the-sid-for-synth-people), 1. The SID, for synth people |
| 17 | [A new note on a sounding voice: no hard restart, one frame, two frames](img/synth/hard_restart.svg) | [SYNTHESIS](SYNTHESIS.md#2-the-frame-the-control-rate), 2. The frame: the control rate |
| 18 | [Three effects: DIE, ESPAWN and OPEN, pitch by frame](img/synth/sfx_sweeps.svg) | [SYNTHESIS](SYNTHESIS.md#effects-sonido64s-rows), Effects: Sonido64's rows |
| 19 | [The pulse sweep of 80 SQUARE LEAD and 93 METALLIC PAD](img/synth/pulse_sweep.svg) | [SYNTHESIS](SYNTHESIS.md#4-an-instrument-as-a-synth-patch), 4. An instrument as a synth patch |
| 20 | [Vibrato: the delay, then the triangle](img/synth/vibrato.svg) | [SYNTHESIS](SYNTHESIS.md#4-an-instrument-as-a-synth-patch), 4. An instrument as a synth patch |
| 21 | [The wave table: the kick, snare and tom of GM.IN64, and a chord](img/synth/wavetable.svg) | [SYNTHESIS](SYNTHESIS.md#4-an-instrument-as-a-synth-patch), 4. An instrument as a synth patch |
| 22 | [Glide against a plain note](img/synth/glide.svg) | [SYNTHESIS](SYNTHESIS.md#4-an-instrument-as-a-synth-patch), 4. An instrument as a synth patch |
| 23 | [The cutoff sweep of the synth basses, and on a bar of GROOVE.MID](img/synth/filter_sweep.svg) | [SYNTHESIS](SYNTHESIS.md#4-an-instrument-as-a-synth-patch), 4. An instrument as a synth patch |
| 24 | [Two chains: the piano's three sounds with the envelope going on, and the new age pad's pluck and swell](img/synth/chains.svg) | [SYNTHESIS](SYNTHESIS.md#5-voices-and-polyphony), 5. Voices and polyphony |
| 25 | [GROOVE.MID's bars 5 and 6: lead, bass and drums sharing three voices](img/synth/voices.svg) | [SYNTHESIS](SYNTHESIS.md#5-voices-and-polyphony), 5. Voices and polyphony |
| 26 | [The screen as one window](img/diagrams/gui_window.svg) | [GUI](GUI.md#the-screen), The screen |
| 27 | [The status line: question, message, status](img/diagrams/gui_bottom.svg) | [GUI](GUI.md#the-status-line-row-24-status-messages-questions), The status line (row 24): status, messages, questions |
| 28 | [Capabilities against requirements: one AND](img/diagrams/sys_caps.svg) | [SYS](SYS.md#capabilities), Capabilities |
| 29 | [The C64 memory map with the named areas](img/diagrams/sys_memory.svg) | [MEMORY](MEMORY.md#named-areas), Named areas |
| 30 | [The memory models: where a program runs](img/diagrams/sys_models.svg) | [MEMORY](MEMORY.md#memory-models-where-a-program-runs), Memory models: where a program runs |
| 31 | [$00-$3F](img/chars14_mac_00-3F.png) | [FONT](FONT.md#interface-pieces-00-3f), Interface pieces ($00-$3F) |
| 32 | [$40-$FF](img/chars14_mac_40-FF.png) | [FONT](FONT.md#the-rest), The rest |
| 33 | [What xdos64 puts in CORE, NUCLEUS and UNDERKERNAL](img/diagrams/xdos_memory.svg) | [XDOS](XDOS.md#memory), Memory |
| 34 | [A call through the stub: a sequence diagram](img/diagrams/xdos_call.svg) | [XDOS](XDOS.md#the-ultimate-library), The Ultimate library |
| 35 | [What the REU holds](img/diagrams/xdos_reu.svg) | [XDOS](XDOS.md#the-reus-code), The REU's code |
| 36 | [How imon finds what a typed line runs](img/diagrams/commands_lookup.svg) | [COMMANDS](COMMANDS.md#commands-planned), Commands (planned) |
| 37 | [A file spec, and an assign](img/diagrams/commands_spec.svg) | [COMMANDS](COMMANDS.md#file-specs-and-assigns), File specs and assigns |
| 38 | [Drive speeds measured so far: LOAD, reading and writing a 16 KB file on a stock 1541 and 1581 and a host folder (VICE), and a 1541, a 1581 and an sd2iec with JiffyDOS (the U64); `tools/speedchart.py` draws them](img/speeds.svg) | [SPEED](SPEED.md#disks-the-serial-bus), Disks: the serial bus |
| 39 | [The same, relative: times a stock 1541](img/speeds_rel.svg) | [SPEED](SPEED.md#disks-the-serial-bus), Disks: the serial bus |
| 40 | [Patching in place against rewriting](img/patch.svg) | [SPEED](SPEED.md#patching-in-place), Patching in place |
| 41 | [The shells and the core by source file, to one scale](img/sizes/overview.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 42 | [Minibench, ubench: the Ultimate library built in: by source file and in memory](img/sizes/ubench.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 43 | [Minibench, bench: the library from xdos64: by source file and in memory](img/sizes/bench.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 44 | [Minibench, mb64: the ROM font: by source file and in memory](img/sizes/mb64.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 45 | [CLI: imon with defined commands and xdos64's REU part: by source file and in memory](img/sizes/amon.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 46 | [imon: the command-line shell: by source file and in memory](img/sizes/imon.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 47 | [xdos64: the core: by source file and in memory](img/sizes/xdos64.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 48 | [What is done and what is next](img/diagrams/roadmap.svg) | [ROADMAP](ROADMAP.md#roadmap), Roadmap |

## Tables (172)

| # | Table | Columns | Rows | Where |
| --- | --- | --- | --- | --- |
| 1 | Apps: opened from Minibench | App, Opens, Version, Read | 4 | [README](README.md#apps-opened-from-minibench) |
| 2 | Shells: where programs are started | Shell, What, Version, Read | 6 | [README](README.md#shells-where-programs-are-started) |
| 3 | Commands: run from a shell's command line | Command, Does, Version, Read | 23 | [README](README.md#commands-run-from-a-shells-command-line) |
| 4 | The core: its parts | Part, What, Read | 5 | [README](README.md#the-core-its-parts) |
| 5 | What Sonido64 builds for itself | Part, In Sonido64, Shared now, Who else has one | 14 | [NEEDS](NEEDS.md#what-sonido64-builds-for-itself) |
| 6 | In order | #, Need, Where it lives, Size, roughly | 7 | [NEEDS](NEEDS.md#in-order) |
| 7 | Use | Key, What it does | 13 | [MINIBENCH](MINIBENCH.md#use) |
| 8 | The disks' folders | Where, .d81, .d64 | 9 | [MINIBENCH](MINIBENCH.md#the-disks-folders) |
| 9 | Turbo (a U64) | Setting, The button, Minibench itself, A program it runs | 3 | [MINIBENCH](MINIBENCH.md#turbo-a-u64) |
| 10 | Our shells | Shell, What, Status | 4 | [SHELL](SHELL.md#our-shells) |
| 11 | The launcher | Bytes, What | 8 | [SHELL](SHELL.md#the-launcher) |
| 12 | What a program gives back: `common/app.inc` | Entry, Does | 3 | [SHELL](SHELL.md#what-a-program-gives-back-commonappinc) |
| 13 | imon | Command, What | 7 | [CLI](CLI.md#imon) |
| 14 | CLI | CLI's own, more than imon's, What | 6 | [CLI](CLI.md#cli) |
| 15 | Typeahead (an idea, from kmon64) | Mark, Typed | 4 | [CLI](CLI.md#typeahead-an-idea-from-kmon64) |
| 16 | Commands | Command, What | 15 | [CLI](CLI.md#commands) |
| 17 | Memory the shell keeps | Where, What | 3 | [RUNNING](RUNNING.md#memory-the-shell-keeps) |
| 18 | What a program must do to return nicely | What, Why | 7 | [RUNNING](RUNNING.md#what-a-program-must-do-to-return-nicely) |
| 19 | 1. The effect format: 12 bytes per row | Byte, Name, Range, Meaning | 10 | [SPEC](SPEC.md#1-the-effect-format-12-bytes-per-row) |
| 20 | Table file (USR) | Bytes, What | 6 | [FILES](FILES.md#table-file-usr) |
| 21 | Memory (since 0.05) | Where, What | 8 | [MIDI](MIDI.md#memory-since-005) |
| 22 | Memory (since 0.05) | Bytes, Meaning | 5 | [MIDI](MIDI.md#memory-since-005) |
| 23 | Memory (since 0.05) | File, Raw, Compact | 5 | [MIDI](MIDI.md#memory-since-005) |
| 24 | Loading, and the cache (0.10) | 0.09, 0.10 | 4 | [MIDI](MIDI.md#loading-and-the-cache-010) |
| 25 | Examples on the disk | File, What it shows, Length, Size | 6 | [MIDI](MIDI.md#examples-on-the-disk) |
| 26 | Examples on the disk | File, Piece, Bars, Notes at once, Size | 1 | [MIDI](MIDI.md#examples-on-the-disk) |
| 27 | The test disk | File, Blocks, What | 9 | [MIDI](MIDI.md#the-test-disk) |
| 28 | Its parts, and what they share | Part, From, New | 5 | [MIDI](MIDI.md#its-parts-and-what-they-share) |
| 29 | Keys and the mouse | Key, Does | 11 | [KLANG](KLANG.md#keys-and-the-mouse) |
| 30 | Two builds | TPA build (`txed64`), first, Resident build (`txed64r`), later | 5 | [EDITOR](EDITOR.md#two-builds) |
| 31 | How BASIC stores text | Bytes, What | 4 | [EDITOR](EDITOR.md#how-basic-stores-text) |
| 32 | Keys | Key, What | 20 | [EDITOR](EDITOR.md#keys) |
| 33 | Memory | Where, What | 3 | [EDITOR](EDITOR.md#memory) |
| 34 | Keys and the mouse | Key, Does | 13 | [READ](READ.md#keys-and-the-mouse) |
| 35 | Markdown, a small part of it | Written, Shown | 6 | [READ](READ.md#markdown-a-small-part-of-it) |
| 36 | Memory | Where, What | 7 | [READ](READ.md#memory) |
| 37 | The tests | Test, What is timed | 21 | [ISHOWSPEED](ISHOWSPEED.md#the-tests) |
| 38 | The screen | Tab (key), Shows | 4 | [SYSINFO](SYSINFO.md#the-screen) |
| 39 | Keys: FLOAT (the scientific calculator) | C64 key, face, f, g | 39 | [CALC](CALC.md#keys-float-the-scientific-calculator) |
| 40 | Error numbers (FLOAT) |  | 6 | [CALC](CALC.md#error-numbers-float) |
| 41 | Keys: INTEGER (the programmer's calculator) | C64 key, face, f, g | 22 | [CALC](CALC.md#keys-integer-the-programmers-calculator) |
| 42 | .CAL files | bytes | 9 | [CALC](CALC.md#cal-files) |
| 43 | The format | Word, Entry, Then, Does | 7 | [DLIST](DLIST.md#the-format) |
| 44 | 1. The SID, for synth people | Bit, Waveform, Sound | 4 | [SYNTHESIS](SYNTHESIS.md#1-the-sid-for-synth-people) |
| 45 | 1. The SID, for synth people | Value, Attack, Decay, release, Value, Attack, Decay, release | 8 | [SYNTHESIS](SYNTHESIS.md#1-the-sid-for-synth-people) |
| 46 | 4. An instrument as a synth patch | Byte, KLANG, Synth term, What it does | 14 | [SYNTHESIS](SYNTHESIS.md#4-an-instrument-as-a-synth-patch) |
| 47 | 6. Pitch | Note, MIDI, PAL, NTSC, Hz | 6 | [SYNTHESIS](SYNTHESIS.md#6-pitch) |
| 48 | 1. Start from an example | You are writing, Start from, Why | 10 | [APPS](APPS.md#1-start-from-an-example) |
| 49 | The screen | Row, What | 5 | [GUI](GUI.md#the-screen) |
| 50 | Colours | Name, Light, Dark, Meaning | 13 | [GUI](GUI.md#colours) |
| 51 | Fonts | Variant, Characters, Highlight, Status | 3 | [GUI](GUI.md#fonts) |
| 52 | Keys used everywhere | Key, Meaning | 8 | [GUI](GUI.md#keys-used-everywhere) |
| 53 | C= + key: the program-wide commands | Keys, Command | 12 | [GUI](GUI.md#c--key-the-program-wide-commands) |
| 54 | Typing text | Key, In a text field | 6 | [GUI](GUI.md#typing-text) |
| 55 | Choosing a file | Byte, What, ROM skin, chars14_mac skin | 8 | [GUI](GUI.md#choosing-a-file) |
| 56 | Abstract sounds | Sound, Row, It means, Minibench plays it | 17 | [GUI](GUI.md#abstract-sounds) |
| 57 | Transitions (2026-12-12) | Effect, Open, Close, Bytes | 7 | [GUI](GUI.md#transitions-2026-12-12) |
| 58 | Capabilities | Byte, Bits | 7 | [SYS](SYS.md#capabilities) |
| 59 | Capabilities | Bits, Says | 6 | [SYS](SYS.md#capabilities) |
| 60 | Capabilities | Bit, Machine, Told by | 7 | [SYS](SYS.md#capabilities) |
| 61 | Capabilities | Byte, Kind, Bits | 6 | [SYS](SYS.md#capabilities) |
| 62 | The letters | Letter, Bit | 19 | [SYS](SYS.md#the-letters) |
| 63 | The letters | Letter, Needs | 12 | [SYS](SYS.md#the-letters) |
| 64 | The letters | Letter, Area | 9 | [SYS](SYS.md#the-letters) |
| 65 | The letters | Program, +` capabilities, !` needs, #` writes | 13 | [SYS](SYS.md#the-letters) |
| 66 | The background screen (planned) | Bits, Says | 3 | [SYS](SYS.md#the-background-screen-planned) |
| 67 | Turbo (H): which programs | Program, H, Why | 18 | [SYS](SYS.md#turbo-h-which-programs) |
| 68 | Memory | Where, Who | 11 | [MEMORY](MEMORY.md#memory) |
| 69 | Free zero page | Block, Bytes, Labels, Free when, Who of ours uses it | 12 | [MEMORY](MEMORY.md#free-zero-page) |
| 70 | The zero page we deal with | Address, Label, What, Free, Ours | 45 | [MEMORY](MEMORY.md#the-zero-page-we-deal-with) |
| 71 | Named areas | Name, Where, Size, What | 9 | [MEMORY](MEMORY.md#named-areas) |
| 72 | Three kinds of programs | Kind, The core (xdos64), Its letters, Examples | 3 | [MEMORY](MEMORY.md#three-kinds-of-programs) |
| 73 | Three kinds of programs | Service, Now, Where it would live | 12 | [MEMORY](MEMORY.md#three-kinds-of-programs) |
| 74 | Memory models: where a program runs | Model, Where, Starts with, Stays?, Examples | 5 | [MEMORY](MEMORY.md#memory-models-where-a-program-runs) |
| 75 | The undocumented routines used | Name, Address, For, Reads, Writes, Used by | 45 | [ROM](ROM.md#the-undocumented-routines-used) |
| 76 | By program | Program, Routines, Zero page and low RAM | 29 | [ROM](ROM.md#by-program) |
| 77 | Files and drives | Type, What, Extension | 3 | [DEVICES](DEVICES.md#files-and-drives) |
| 78 | Files and drives | Extension, CBM type, What, Opened with | 5 | [DEVICES](DEVICES.md#files-and-drives) |
| 79 | Two kinds, two places | Kind, What, Kept in | 2 | [PREFERENCES](PREFERENCES.md#two-kinds-two-places) |
| 80 | The system's preferences: a few bytes, in the boot sector | Byte, run64's name, What, On our disks now | 5 | [PREFERENCES](PREFERENCES.md#the-systems-preferences-a-few-bytes-in-the-boot-sector) |
| 81 | The map | KEEP, Name (sys.inc), What | 8 | [PREFERENCES](PREFERENCES.md#the-map) |
| 82 | Kept together with the capabilities, in memory | The system's preferences, The capabilities ([SYS.md](SYS.md#capabilities)) | 3 | [PREFERENCES](PREFERENCES.md#kept-together-with-the-capabilities-in-memory) |
| 83 | The line format: REMX | Byte, What | 4 | [RESOURCES](RESOURCES.md#the-line-format-remx) |
| 84 | What is kept as resources | Resource, What, Where it is described | 7 | [RESOURCES](RESOURCES.md#what-is-kept-as-resources) |
| 85 | Program files (.APP) | First character, The line, Example | 9 | [RESOURCES](RESOURCES.md#program-files-app) |
| 86 | Finding a resource by its number | Lines, A group (example) | 4 | [RESOURCES](RESOURCES.md#finding-a-resource-by-its-number) |
| 87 | Binary data as text: base32 | Data, Bytes, Base32 | 4 | [RESOURCES](RESOURCES.md#binary-data-as-text-base32) |
| 88 | Layout | Codes, What | 7 | [FONT](FONT.md#layout) |
| 89 | Interface pieces ($00-$3F) | Code, Name, Piece | 11 | [FONT](FONT.md#interface-pieces-00-3f) |
| 90 | Characters in common | Characters, PETSCII graphics, PETSCII text, chars14_mac (gui64) | 14 | [GLYPHS](GLYPHS.md#characters-in-common) |
| 91 | What is available everywhere | Name, Function, PETSCII, gui64 | 16 | [GLYPHS](GLYPHS.md#what-is-available-everywhere) |
| 92 | Arrows and keys | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 10 | [GLYPHS](GLYPHS.md#arrows-and-keys) |
| 93 | Controls | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 12 | [GLYPHS](GLYPHS.md#controls) |
| 94 | Scroll bars | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 4 | [GLYPHS](GLYPHS.md#scroll-bars) |
| 95 | Lines, frames, windows | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 12 | [GLYPHS](GLYPHS.md#lines-frames-windows) |
| 96 | Fills | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 6 | [GLYPHS](GLYPHS.md#fills) |
| 97 | Objects and text | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 16 | [GLYPHS](GLYPHS.md#objects-and-text) |
| 98 | Our own glyphs | Program, Code, Name, What it is, Replaces, Picture, Source | 35 | [GLYPHS](GLYPHS.md#our-own-glyphs) |
| 99 | Our own glyphs | Program, Its font, Free | 7 | [GLYPHS](GLYPHS.md#our-own-glyphs) |
| 100 | The sets' layouts | Codes, PETSCII (screen codes), IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 4 | [GLYPHS](GLYPHS.md#the-sets-layouts) |
| 101 | Memory | Area, Where, What xdos64 puts there | 3 | [XDOS](XDOS.md#memory) |
| 102 | The nucleus ($CF00) | Address, What | 8 | [XDOS](XDOS.md#the-nucleus-cf00) |
| 103 | The Ultimate library | Address, What | 3 | [XDOS](XDOS.md#the-ultimate-library) |
| 104 | The sound driver | Function, Does | 5 | [XDOS](XDOS.md#the-sound-driver) |
| 105 | The EBR | Offset, What | 5 | [XDOS](XDOS.md#the-ebr) |
| 106 | The EBR | Function, Does | 6 | [XDOS](XDOS.md#the-ebr) |
| 107 | Who uses the REU | Program, Writes, Where in the REU, In the EBR?, Collides with | 10 | [XDOS](XDOS.md#who-uses-the-reu) |
| 108 | Who uses the REU | Fixed area, Where, Counted when | 1 | [XDOS](XDOS.md#who-uses-the-reu) |
| 109 | Effects | Parameter (exchange area), What | 7 | [XDOS](XDOS.md#effects) |
| 110 | Device drivers | Byte, Where, Bit n | 2 | [XDOS](XDOS.md#device-drivers) |
| 111 | Device drivers | Offset, What | 3 | [XDOS](XDOS.md#device-drivers) |
| 112 | Builds (planned) | Build, For, The library | 3 | [XDOS](XDOS.md#builds-planned) |
| 113 | Internal commands | Command, Does | 5 | [COMMANDS](COMMANDS.md#internal-commands) |
| 114 | Built-in commands: letters, a guideline | kmon64, Does, Ours now | 14 | [COMMANDS](COMMANDS.md#built-in-commands-letters-a-guideline) |
| 115 | Defined commands | Written, The word typed, Put in as | 5 | [COMMANDS](COMMANDS.md#defined-commands) |
| 116 | Command sets | Does, How, in imon, AmigaDOS, CP/M, MS-DOS, Unix, VMS, RT-11 | 14 | [COMMANDS](COMMANDS.md#command-sets) |
| 117 | File specs and assigns | Device, Meaning, Path | 5 | [COMMANDS](COMMANDS.md#file-specs-and-assigns) |
| 118 | Batch files | Bytes, What | 5 | [COMMANDS](COMMANDS.md#batch-files) |
| 119 | Files | Does, C64 (drive, imon), AmigaDOS, CP/M, RT-11, MS-DOS, Unix, VMS | 12 | [CMDSETS](CMDSETS.md#files) |
| 120 | Directories and drives | Does, C64 (drive, imon), AmigaDOS, CP/M, RT-11, MS-DOS, Unix, VMS | 12 | [CMDSETS](CMDSETS.md#directories-and-drives) |
| 121 | Programs and the shell | Does, C64 (drive, imon), AmigaDOS, CP/M, RT-11, MS-DOS, Unix, VMS | 12 | [CMDSETS](CMDSETS.md#programs-and-the-shell) |
| 122 | The system | Does, C64 (drive, imon), AmigaDOS, CP/M, RT-11, MS-DOS, Unix, VMS | 7 | [CMDSETS](CMDSETS.md#the-system) |
| 123 | The family | App, Makes or plays, A sound is, Played by | 4 | [SOUND](SOUND.md#the-family) |
| 124 | An effect and an instrument | Effect (Sonido64), Instrument | 6 | [SOUND](SOUND.md#an-effect-and-an-instrument) |
| 125 | How other SID players do it | Player, Instrument, Changes over time, Hard restart | 6 | [SOUND](SOUND.md#how-other-sid-players-do-it) |
| 126 | An instrument, the second proposal (16 bytes) | Byte, Name, Meaning | 13 | [SOUND](SOUND.md#an-instrument-the-second-proposal-16-bytes) |
| 127 | Layers, as built (2026-12-11) | Bank 8 program, Instrument, Layers, Voices | 12 | [SOUND](SOUND.md#layers-as-built-2026-12-11) |
| 128 | Chains, as built (2026-12-12) | Bank 8 program, Instrument, The chain, How | 5 | [SOUND](SOUND.md#chains-as-built-2026-12-12) |
| 129 | For the MIDI disk (2026-12-13) | GM program (bank 0 → 8), Plain, Fat (2 voices), Chain (1 voice) | 6 | [SOUND](SOUND.md#for-the-midi-disk-2026-12-13) |
| 130 | The file (`.IN64`, USR), version 4 | Bytes, What | 12 | [SOUND](SOUND.md#the-file-in64-usr-version-4) |
| 131 | The budget: a frame | PAL, NTSC | 4 | [SPEED](SPEED.md#the-budget-a-frame) |
| 132 | The CPU and memory | Operation, Cost | 7 | [SPEED](SPEED.md#the-cpu-and-memory) |
| 133 | The REU | Operation, Cost | 4 | [SPEED](SPEED.md#the-reu) |
| 134 | Loading a whole file (LOAD) | Drive, Stock KERNAL, JiffyDOS | 9 | [SPEED](SPEED.md#loading-a-whole-file-load) |
| 135 | Reading a file a byte at a time (OPEN, CHKIN, CHRIN): SEQ, USR, any file | Question | 4 | [SPEED](SPEED.md#reading-a-file-a-byte-at-a-time-open-chkin-chrin-seq-usr-any-file) |
| 136 | JiffyDOS byte by byte: why so slow? | LOAD, READ PRG (CHRIN), READ SEQ, READ USR, WRITE SEQ, WRITE USR, SAVE | 5 | [SPEED](SPEED.md#jiffydos-byte-by-byte-why-so-slow) |
| 137 | Saving and writing | Operation | 5 | [SPEED](SPEED.md#saving-and-writing) |
| 138 | Directories | Operation | 6 | [SPEED](SPEED.md#directories) |
| 139 | VICE | Test (16 KB), (a) true drive emulation, 1541, (a) the same, 1581, (b) virtual device traps (`+drive8truedrive -virtualdev8`), a .d64, (c) the filesystem device on the serial bus (`-drive8type 0 -iecdevice8 -device8 1 -fs8 DIR`) | 9 | [SPEED](SPEED.md#vice) |
| 140 | Finding a place in a file (seeking) | Drive | 5 | [SPEED](SPEED.md#finding-a-place-in-a-file-seeking) |
| 141 | Patching in place | Drive, Block access (`#`, U1, B-P, U2), FIND OPEN ($18/$19) | 7 | [SPEED](SPEED.md#patching-in-place) |
| 142 | Patching in place | true drive 1541, true drive 1581, virtual drive (traps), .d64 / .d81, U64, 1541 JiffyDOS, U64, 1581 JiffyDOS, U64, sd2iec | 4 | [SPEED](SPEED.md#patching-in-place) |
| 143 | Opening a file |  | 4 | [SPEED](SPEED.md#opening-a-file) |
| 144 | The programs | Program, Bytes, Blocks, What | 20 | [SIZES](SIZES.md#the-programs) |
| 145 | What the shells and the core are made of | File, UBENCH, BENCH, MB64, AMON, IMON, XDOS64 | 31 | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of) |
| 146 | Minibench's build options | Build, ROMFONT, DRIVE_U, ULT_BUILTIN, Bytes, Blocks, Code + data, Font, BSS | 7 | [SIZES](SIZES.md#minibenchs-build-options) |
| 147 | Modules | Module, Bytes, Where it runs, In | 11 | [SIZES](SIZES.md#modules) |
| 148 | Modules | Routine, Bytes, For, What it does | 20 | [SIZES](SIZES.md#modules) |
| 149 | Modules | Routine, Bytes, For, What it does | 22 | [SIZES](SIZES.md#modules) |
| 150 | Lines in memory, and our own LNKPRG | Routine, What | 5 | [INTERNALS](INTERNALS.md#lines-in-memory-and-our-own-lnkprg) |
| 151 | Lines in memory, and our own LNKPRG | Where, When | 3 | [INTERNALS](INTERNALS.md#lines-in-memory-and-our-own-lnkprg) |
| 152 | KICK64, the boot cartridge (built) | Key | 7 | [CARTRIDGE](CARTRIDGE.md#kick64-the-boot-cartridge-built) |
| 153 | What the Ultimate emulates | Type (.crt number), Size, window, Writable, U64, U2+, For us | 5 | [CARTRIDGE](CARTRIDGE.md#what-the-ultimate-emulates) |
| 154 | The memory map | Area, Ours now | 6 | [CARTRIDGE](CARTRIDGE.md#the-memory-map) |
| 155 | The memory map | Place, Room, For it, Against | 4 | [CARTRIDGE](CARTRIDGE.md#the-memory-map) |
| 156 | What would go on it | Part, Bytes | 13 | [CARTRIDGE](CARTRIDGE.md#what-would-go-on-it) |
| 157 | The programs | Program, Now, Status, Next | 24 | [ROADMAP](ROADMAP.md#the-programs) |
| 158 | The core (xdos64) | Item, Status, Notes | 15 | [ROADMAP](ROADMAP.md#the-core-xdos64) |
| 159 | The REU | Item, Status, Notes | 10 | [ROADMAP](ROADMAP.md#the-reu) |
| 160 | Shells, commands and files | Item, Status, Notes | 18 | [ROADMAP](ROADMAP.md#shells-commands-and-files) |
| 161 | The interface | Item, Status, Notes | 6 | [ROADMAP](ROADMAP.md#the-interface) |
| 162 | The documentation | Item, Status | 3 | [ROADMAP](ROADMAP.md#the-documentation) |
| 163 | What it does | Verb, Does, Writes | 11 | [DUP](DUP.md#what-it-does) |
| 164 | Waiting for a decision | Question, Proposal, Where | 12 | [UNSETTLED](UNSETTLED.md#waiting-for-a-decision) |
| 165 | Chosen while building, to confirm | Choice, Made, Where | 7 | [UNSETTLED](UNSETTLED.md#chosen-while-building-to-confirm) |
| 166 | The file | A line, Is | 15 | [CHECKLIST](CHECKLIST.md#the-file) |
| 167 | Keys and the mouse | Key, Does | 17 | [CHECKLIST](CHECKLIST.md#keys-and-the-mouse) |
| 168 | The answers file | Line, Is | 2 | [CHECKLIST](CHECKLIST.md#the-answers-file) |
| 169 | Bytes | Program, FEEDBACK=0, FEEDBACK=1, more | 8 | [FEEDBACK](FEEDBACK.md#bytes) |
| 170 | What the first run64 has | Part, Where, What it is | 18 | [FROM-RUN64](FROM-RUN64.md#what-the-first-run64-has) |
| 171 | What to bring, and how | Part, Proposal, Why | 16 | [FROM-RUN64](FROM-RUN64.md#what-to-bring-and-how) |
| 172 | The fast loader | Drive, What works, Expected (16 KB, from [SPEED.md](SPEED.md)) | 4 | [RUN64](RUN64.md#the-fast-loader) |
