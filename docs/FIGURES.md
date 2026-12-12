# Figures and tables

Every picture and table in the documentation, in reading order (the docs as [README.md](README.md) lists them). Made by `tools/docindex.py` at each `make`: do not edit by hand. Words used throughout are in the [glossary](GLOSSARY.md).

## Figures (47)

| # | Figure | Where |
| --- | --- | --- |
| 1 | [The parts: shells, the launcher, programs, the core](img/diagrams/overview.svg) | [README](README.md#the-core-its-parts), The core: its parts |
| 2 | [The parts and what each is responsible for](img/diagrams/components.svg) | [README](README.md#the-core-its-parts), The core: its parts |
| 3 | [Minibench's screen: the list's columns](img/diagrams/minibench_screen.svg) | [MINIBENCH](MINIBENCH.md#use), Use |
| 4 | [What RETURN does with each kind of file](img/diagrams/minibench_open.svg) | [MINIBENCH](MINIBENCH.md#use), Use |
| 5 | [A line of APPS word by word, and its letters as bits](img/diagrams/commands_line.svg) | [MINIBENCH](MINIBENCH.md#the-first-design-2026-12-10-for-the-record), The first design (2026-12-10), for the record |
| 6 | [Shells: Minibench, imon, amon, all through BUF and the launcher](img/diagrams/shell_kinds.svg) | [SHELL](SHELL.md#our-shells), Our shells |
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
| 40 | [The shells and the core by source file, to one scale](img/sizes/overview.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 41 | [Minibench, mb64u: the Ultimate library built in: by source file and in memory](img/sizes/mb64u.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 42 | [Minibench, mb64: the library from xdos64: by source file and in memory](img/sizes/mb64.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 43 | [Minibench, mb64m: the ROM font: by source file and in memory](img/sizes/mb64m.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 44 | [amon: imon with defined commands and xdos64's REU part: by source file and in memory](img/sizes/amon.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 45 | [imon: the command-line shell: by source file and in memory](img/sizes/imon.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 46 | [xdos64: the core: by source file and in memory](img/sizes/xdos64.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 47 | [What is done and what is next](img/diagrams/roadmap.svg) | [ROADMAP](ROADMAP.md#roadmap), Roadmap |

## Tables (143)

| # | Table | Columns | Rows | Where |
| --- | --- | --- | --- | --- |
| 1 | Apps: opened from Minibench | App, Opens, Version, Read | 3 | [README](README.md#apps-opened-from-minibench) |
| 2 | Shells: where programs are started | Shell, What, Version, Read | 3 | [README](README.md#shells-where-programs-are-started) |
| 3 | Commands: run from a shell's command line | Command, Does, Version, Read | 18 | [README](README.md#commands-run-from-a-shells-command-line) |
| 4 | The core: its parts | Part, What, Read | 5 | [README](README.md#the-core-its-parts) |
| 5 | What Sonido64 builds for itself | Part, In Sonido64, Shared now, Who else has one | 14 | [NEEDS](NEEDS.md#what-sonido64-builds-for-itself) |
| 6 | In order | #, Need, Where it lives, Size, roughly | 7 | [NEEDS](NEEDS.md#in-order) |
| 7 | Use | Key, What it does | 12 | [MINIBENCH](MINIBENCH.md#use) |
| 8 | The disks' folders | Where, .d81, .d64 | 8 | [MINIBENCH](MINIBENCH.md#the-disks-folders) |
| 9 | Turbo (a U64) | Setting, The button, Minibench itself, A program it runs | 3 | [MINIBENCH](MINIBENCH.md#turbo-a-u64) |
| 10 | Our shells | Shell, What, Status | 4 | [SHELL](SHELL.md#our-shells) |
| 11 | The launcher | Bytes, What | 7 | [SHELL](SHELL.md#the-launcher) |
| 12 | imon | Command, What | 7 | [SHELL](SHELL.md#imon) |
| 13 | amon | amon's own, more than imon's, What | 5 | [SHELL](SHELL.md#amon) |
| 14 | Typeahead (an idea, from kmon64) | Mark, Typed | 4 | [SHELL](SHELL.md#typeahead-an-idea-from-kmon64) |
| 15 | Commands | Command, What | 14 | [SHELL](SHELL.md#commands) |
| 16 | What a program gives back: `common/app.inc` | Entry, Does | 3 | [SHELL](SHELL.md#what-a-program-gives-back-commonappinc) |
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
| 27 | Its parts, and what they share | Part, From, New | 5 | [MIDI](MIDI.md#its-parts-and-what-they-share) |
| 28 | Keys and the mouse | Key, Does | 11 | [KLANG](KLANG.md#keys-and-the-mouse) |
| 29 | Two builds | TPA build (`txed64`), first, Resident build (`txed64r`), later | 5 | [EDITOR](EDITOR.md#two-builds) |
| 30 | How BASIC stores text | Bytes, What | 4 | [EDITOR](EDITOR.md#how-basic-stores-text) |
| 31 | Keys | Key, What | 20 | [EDITOR](EDITOR.md#keys) |
| 32 | Memory | Where, What | 3 | [EDITOR](EDITOR.md#memory) |
| 33 | The tests | Test, What is timed | 13 | [ISHOWSPEED](ISHOWSPEED.md#the-tests) |
| 34 | The screen | Tab (key), Shows | 4 | [SYSINFO](SYSINFO.md#the-screen) |
| 35 | 1. The SID, for synth people | Bit, Waveform, Sound | 4 | [SYNTHESIS](SYNTHESIS.md#1-the-sid-for-synth-people) |
| 36 | 1. The SID, for synth people | Value, Attack, Decay, release, Value, Attack, Decay, release | 8 | [SYNTHESIS](SYNTHESIS.md#1-the-sid-for-synth-people) |
| 37 | 4. An instrument as a synth patch | Byte, KLANG, Synth term, What it does | 14 | [SYNTHESIS](SYNTHESIS.md#4-an-instrument-as-a-synth-patch) |
| 38 | 6. Pitch | Note, MIDI, PAL, NTSC, Hz | 6 | [SYNTHESIS](SYNTHESIS.md#6-pitch) |
| 39 | 1. Start from an example | You are writing, Start from, Why | 9 | [APPS](APPS.md#1-start-from-an-example) |
| 40 | The screen | Row, What | 5 | [GUI](GUI.md#the-screen) |
| 41 | Colours | Name, Light, Dark, Meaning | 13 | [GUI](GUI.md#colours) |
| 42 | Fonts | Variant, Characters, Highlight, Status | 3 | [GUI](GUI.md#fonts) |
| 43 | Keys used everywhere | Key, Meaning | 8 | [GUI](GUI.md#keys-used-everywhere) |
| 44 | C= + key: the program-wide commands | Keys, Command | 12 | [GUI](GUI.md#c--key-the-program-wide-commands) |
| 45 | Typing text | Key, In a text field | 6 | [GUI](GUI.md#typing-text) |
| 46 | Choosing a file | Byte, What, ROM skin, chars14_mac skin | 8 | [GUI](GUI.md#choosing-a-file) |
| 47 | Abstract sounds | Sound, Row, It means, Minibench plays it | 15 | [GUI](GUI.md#abstract-sounds) |
| 48 | Transitions (2026-12-12) | Effect, Open, Close, Bytes | 7 | [GUI](GUI.md#transitions-2026-12-12) |
| 49 | Capabilities | Byte, Bits | 7 | [SYS](SYS.md#capabilities) |
| 50 | Capabilities | Bit, Machine, Told by | 7 | [SYS](SYS.md#capabilities) |
| 51 | Capabilities | Byte, Kind, Bits | 6 | [SYS](SYS.md#capabilities) |
| 52 | The letters | Letter, Bit | 18 | [SYS](SYS.md#the-letters) |
| 53 | The letters | Letter, Needs | 12 | [SYS](SYS.md#the-letters) |
| 54 | The letters | Letter, Area | 9 | [SYS](SYS.md#the-letters) |
| 55 | The letters | Program, +` capabilities, !` needs, #` writes | 13 | [SYS](SYS.md#the-letters) |
| 56 | Turbo (H): which programs | Program, H, Why | 17 | [SYS](SYS.md#turbo-h-which-programs) |
| 57 | Memory | Where, Who | 10 | [MEMORY](MEMORY.md#memory) |
| 58 | Free zero page | Block, Bytes, Labels, Free when, Who of ours uses it | 12 | [MEMORY](MEMORY.md#free-zero-page) |
| 59 | The zero page we deal with | Address, Label, What, Free, Ours | 45 | [MEMORY](MEMORY.md#the-zero-page-we-deal-with) |
| 60 | Named areas | Name, Where, Size, What | 8 | [MEMORY](MEMORY.md#named-areas) |
| 61 | Three kinds of programs | Kind, The core (xdos64), Its letters, Examples | 3 | [MEMORY](MEMORY.md#three-kinds-of-programs) |
| 62 | Three kinds of programs | Service, Now, Where it would live | 12 | [MEMORY](MEMORY.md#three-kinds-of-programs) |
| 63 | Memory models: where a program runs | Model, Where, Starts with, Stays?, Examples | 5 | [MEMORY](MEMORY.md#memory-models-where-a-program-runs) |
| 64 | Files and drives | Type, What, Extension | 3 | [DEVICES](DEVICES.md#files-and-drives) |
| 65 | Files and drives | Extension, CBM type, What, Opened with | 5 | [DEVICES](DEVICES.md#files-and-drives) |
| 66 | Two kinds, two places | Kind, What, Kept in | 2 | [PREFERENCES](PREFERENCES.md#two-kinds-two-places) |
| 67 | The system's preferences: a few bytes, in the boot sector | Byte, run64's name, What, On our disks now | 5 | [PREFERENCES](PREFERENCES.md#the-systems-preferences-a-few-bytes-in-the-boot-sector) |
| 68 | Kept together with the capabilities, in memory | The system's preferences, The capabilities ([SYS.md](SYS.md#capabilities)) | 3 | [PREFERENCES](PREFERENCES.md#kept-together-with-the-capabilities-in-memory) |
| 69 | What is kept as resources | Resource, What, Where it is described | 7 | [RESOURCES](RESOURCES.md#what-is-kept-as-resources) |
| 70 | Program files (.APP) | First character, The line, Example | 8 | [RESOURCES](RESOURCES.md#program-files-app) |
| 71 | Finding a resource by its number | Lines, A group (example) | 4 | [RESOURCES](RESOURCES.md#finding-a-resource-by-its-number) |
| 72 | Binary data as text: base32 | Data, Bytes, Base32 | 4 | [RESOURCES](RESOURCES.md#binary-data-as-text-base32) |
| 73 | Layout | Codes, What | 7 | [FONT](FONT.md#layout) |
| 74 | Interface pieces ($00-$3F) | Code, Name, Piece | 11 | [FONT](FONT.md#interface-pieces-00-3f) |
| 75 | Characters in common | Characters, PETSCII graphics, PETSCII text, chars14_mac (gui64) | 14 | [GLYPHS](GLYPHS.md#characters-in-common) |
| 76 | What is available everywhere | Name, Function, PETSCII, gui64 | 16 | [GLYPHS](GLYPHS.md#what-is-available-everywhere) |
| 77 | Arrows and keys | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 10 | [GLYPHS](GLYPHS.md#arrows-and-keys) |
| 78 | Controls | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 11 | [GLYPHS](GLYPHS.md#controls) |
| 79 | Scroll bars | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 4 | [GLYPHS](GLYPHS.md#scroll-bars) |
| 80 | Lines, frames, windows | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 12 | [GLYPHS](GLYPHS.md#lines-frames-windows) |
| 81 | Fills | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 6 | [GLYPHS](GLYPHS.md#fills) |
| 82 | Objects and text | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 16 | [GLYPHS](GLYPHS.md#objects-and-text) |
| 83 | The sets' layouts | Codes, PETSCII (screen codes), IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 4 | [GLYPHS](GLYPHS.md#the-sets-layouts) |
| 84 | Memory | Area, Where, What xdos64 puts there | 3 | [XDOS](XDOS.md#memory) |
| 85 | The nucleus ($CF00) | Address, What | 8 | [XDOS](XDOS.md#the-nucleus-cf00) |
| 86 | The Ultimate library | Address, What | 3 | [XDOS](XDOS.md#the-ultimate-library) |
| 87 | The sound driver | Function, Does | 4 | [XDOS](XDOS.md#the-sound-driver) |
| 88 | The EBR | Offset, What | 4 | [XDOS](XDOS.md#the-ebr) |
| 89 | The EBR | Function, Does | 5 | [XDOS](XDOS.md#the-ebr) |
| 90 | Builds (planned) | Build, For, The library | 3 | [XDOS](XDOS.md#builds-planned) |
| 91 | Internal commands | Command, Does | 5 | [COMMANDS](COMMANDS.md#internal-commands) |
| 92 | Built-in commands: letters, a guideline | kmon64, Does, Ours now | 14 | [COMMANDS](COMMANDS.md#built-in-commands-letters-a-guideline) |
| 93 | Command sets | Does, How, in imon, AmigaDOS, CP/M, MS-DOS, Unix, VMS, RT-11 | 13 | [COMMANDS](COMMANDS.md#command-sets) |
| 94 | File specs and assigns | Device, Meaning, Path | 5 | [COMMANDS](COMMANDS.md#file-specs-and-assigns) |
| 95 | Batch files | Bytes, What | 5 | [COMMANDS](COMMANDS.md#batch-files) |
| 96 | Files | Does, C64 (drive, imon), AmigaDOS, CP/M, RT-11, MS-DOS, Unix, VMS | 12 | [CMDSETS](CMDSETS.md#files) |
| 97 | Directories and drives | Does, C64 (drive, imon), AmigaDOS, CP/M, RT-11, MS-DOS, Unix, VMS | 12 | [CMDSETS](CMDSETS.md#directories-and-drives) |
| 98 | Programs and the shell | Does, C64 (drive, imon), AmigaDOS, CP/M, RT-11, MS-DOS, Unix, VMS | 12 | [CMDSETS](CMDSETS.md#programs-and-the-shell) |
| 99 | The system | Does, C64 (drive, imon), AmigaDOS, CP/M, RT-11, MS-DOS, Unix, VMS | 7 | [CMDSETS](CMDSETS.md#the-system) |
| 100 | The family | App, Makes or plays, A sound is, Played by | 4 | [SOUND](SOUND.md#the-family) |
| 101 | An effect and an instrument | Effect (Sonido64), Instrument | 6 | [SOUND](SOUND.md#an-effect-and-an-instrument) |
| 102 | How other SID players do it | Player, Instrument, Changes over time, Hard restart | 6 | [SOUND](SOUND.md#how-other-sid-players-do-it) |
| 103 | An instrument, the second proposal (16 bytes) | Byte, Name, Meaning | 13 | [SOUND](SOUND.md#an-instrument-the-second-proposal-16-bytes) |
| 104 | Layers, as built (2026-12-11) | Bank 8 program, Instrument, Layers, Voices | 12 | [SOUND](SOUND.md#layers-as-built-2026-12-11) |
| 105 | Chains, as built (2026-12-12) | Bank 8 program, Instrument, The chain, How | 5 | [SOUND](SOUND.md#chains-as-built-2026-12-12) |
| 106 | The file (`.IN64`, USR), version 4 | Bytes, What | 12 | [SOUND](SOUND.md#the-file-in64-usr-version-4) |
| 107 | The budget: a frame | PAL, NTSC | 4 | [SPEED](SPEED.md#the-budget-a-frame) |
| 108 | The CPU and memory | Operation, Cost | 7 | [SPEED](SPEED.md#the-cpu-and-memory) |
| 109 | The REU | Operation, Cost | 3 | [SPEED](SPEED.md#the-reu) |
| 110 | Loading a whole file (LOAD) | Drive, Stock KERNAL, JiffyDOS | 9 | [SPEED](SPEED.md#loading-a-whole-file-load) |
| 111 | Reading a file a byte at a time (OPEN, CHKIN, CHRIN): SEQ, USR, any file | Question | 4 | [SPEED](SPEED.md#reading-a-file-a-byte-at-a-time-open-chkin-chrin-seq-usr-any-file) |
| 112 | Saving and writing | Operation | 5 | [SPEED](SPEED.md#saving-and-writing) |
| 113 | Directories | Operation | 6 | [SPEED](SPEED.md#directories) |
| 114 | VICE | Test (16 KB), (a) true drive emulation, 1541, (a) the same, 1581, (b) virtual device traps (`+drive8truedrive -virtualdev8`), a .d64, (c) the filesystem device on the serial bus (`-drive8type 0 -iecdevice8 -device8 1 -fs8 DIR`) | 9 | [SPEED](SPEED.md#vice) |
| 115 | Finding a place in a file (seeking) | Drive | 4 | [SPEED](SPEED.md#finding-a-place-in-a-file-seeking) |
| 116 | Opening a file |  | 4 | [SPEED](SPEED.md#opening-a-file) |
| 117 | The programs | Program, Bytes, Blocks, What | 17 | [SIZES](SIZES.md#the-programs) |
| 118 | What the shells and the core are made of | File, MB64U, MB64, MB64M, AMON, IMON, XDOS64 | 28 | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of) |
| 119 | Minibench's build options | Build, ROMFONT, DRIVE_U, ULT_BUILTIN, Bytes, Blocks, Code + data, Font, BSS | 7 | [SIZES](SIZES.md#minibenchs-build-options) |
| 120 | Modules | Module, Bytes, Where it runs, In | 11 | [SIZES](SIZES.md#modules) |
| 121 | Modules | Routine, Bytes, For, What it does | 20 | [SIZES](SIZES.md#modules) |
| 122 | Modules | Routine, Bytes, For, What it does | 17 | [SIZES](SIZES.md#modules) |
| 123 | Lines in memory, and our own LNKPRG | Routine, What | 5 | [INTERNALS](INTERNALS.md#lines-in-memory-and-our-own-lnkprg) |
| 124 | Lines in memory, and our own LNKPRG | Where, When | 3 | [INTERNALS](INTERNALS.md#lines-in-memory-and-our-own-lnkprg) |
| 125 | What the Ultimate emulates | Type (.crt number), Size, window, Writable, U64, U2+, For us | 5 | [CARTRIDGE](CARTRIDGE.md#what-the-ultimate-emulates) |
| 126 | The memory map | Area, Ours now | 6 | [CARTRIDGE](CARTRIDGE.md#the-memory-map) |
| 127 | The memory map | Place, Room, For it, Against | 4 | [CARTRIDGE](CARTRIDGE.md#the-memory-map) |
| 128 | What would go on it | Part, Bytes | 13 | [CARTRIDGE](CARTRIDGE.md#what-would-go-on-it) |
| 129 | The programs | Program, Now, Status, Next | 21 | [ROADMAP](ROADMAP.md#the-programs) |
| 130 | The core (xdos64) | Item, Status, Notes | 15 | [ROADMAP](ROADMAP.md#the-core-xdos64) |
| 131 | The REU | Item, Status, Notes | 10 | [ROADMAP](ROADMAP.md#the-reu) |
| 132 | Shells, commands and files | Item, Status, Notes | 14 | [ROADMAP](ROADMAP.md#shells-commands-and-files) |
| 133 | The interface | Item, Status, Notes | 6 | [ROADMAP](ROADMAP.md#the-interface) |
| 134 | The documentation | Item, Status | 3 | [ROADMAP](ROADMAP.md#the-documentation) |
| 135 | Waiting for a decision | Question, Proposal, Where | 12 | [UNSETTLED](UNSETTLED.md#waiting-for-a-decision) |
| 136 | Chosen while building, to confirm | Choice, Made, Where | 7 | [UNSETTLED](UNSETTLED.md#chosen-while-building-to-confirm) |
| 137 | The file | A line, Is | 15 | [CHECKLIST](CHECKLIST.md#the-file) |
| 138 | Keys and the mouse | Key, Does | 17 | [CHECKLIST](CHECKLIST.md#keys-and-the-mouse) |
| 139 | The answers file | Line, Is | 2 | [CHECKLIST](CHECKLIST.md#the-answers-file) |
| 140 | Bytes | Program, FEEDBACK=0, FEEDBACK=1, more | 8 | [FEEDBACK](FEEDBACK.md#bytes) |
| 141 | The fast loader | Drive, What works, Expected (16 KB, from [SPEED.md](SPEED.md)) | 4 | [BOOT64](BOOT64.md#the-fast-loader) |
| 142 | What the first run64 has | Part, Where, What it is | 17 | [FROM-RUN64](FROM-RUN64.md#what-the-first-run64-has) |
| 143 | What to bring, and how | Part, Proposal, Why | 15 | [FROM-RUN64](FROM-RUN64.md#what-to-bring-and-how) |
