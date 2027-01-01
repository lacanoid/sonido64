# Figures and tables

Every picture and table in the documentation, in reading order (the docs as [README.md](README.md) lists them). Made by `tools/docindex.py` at each `make`: do not edit by hand. Words used throughout are in the [glossary](GLOSSARY.md).

## Figures (68)

| # | Figure | Where |
| --- | --- | --- |
| 1 | [run64 in layers: shells, programs, shared source, the core, the machine](img/diagrams/overview.svg) | [README](README.md#the-core-its-parts), The core: its parts |
| 2 | [What each language's file holds](img/diagrams/language_parts.svg) | [PROPOSALS](PROPOSALS.md#what-was-measured), What was measured |
| 3 | [The panel, running: a volume slider, waves, a pitch, three drawbars, a list, PLAY](img/proposal-panel.png) | [PROPOSALS](PROPOSALS.md#9-panels), 9. Panels |
| 4 | [The sound programs and the code that plays](img/diagrams/sound_engines.svg) | [PROPOSALS](PROPOSALS.md#10-sound), 10. Sound |
| 5 | [What is done and what is next](img/diagrams/roadmap.svg) | [ROADMAP](ROADMAP.md#roadmap), Roadmap |
| 6 | [The 12 bytes of an effect](img/diagrams/spec_row.svg) | [SPEC](SPEC.md#1-the-effect-format-12-bytes-per-row), 1. The effect format: 12 bytes per row |
| 7 | [A voice, frame by frame](img/diagrams/spec_frame.svg) | [SPEC](SPEC.md#2-the-sound-driver), 2. The sound driver |
| 8 | [The four waveforms and four pulse widths](img/synth/waveforms.svg) | [SYNTHESIS](SYNTHESIS.md#1-the-sid-for-synth-people), 1. The SID, for synth people |
| 9 | [The envelope of a string and of a bass, from the chip's rules](img/synth/adsr.svg) | [SYNTHESIS](SYNTHESIS.md#1-the-sid-for-synth-people), 1. The SID, for synth people |
| 10 | [The filter's three modes around the cutoff, with resonance](img/synth/filter.svg) | [SYNTHESIS](SYNTHESIS.md#1-the-sid-for-synth-people), 1. The SID, for synth people |
| 11 | [A new note on a sounding voice: no hard restart, one frame, two frames](img/synth/hard_restart.svg) | [SYNTHESIS](SYNTHESIS.md#2-the-frame-the-control-rate), 2. The frame: the control rate |
| 12 | [Three effects: DIE, ESPAWN and OPEN, pitch by frame](img/synth/sfx_sweeps.svg) | [SYNTHESIS](SYNTHESIS.md#effects-klings-rows), Effects: KLING's rows |
| 13 | [The pulse sweep of 80 SQUARE LEAD and 93 METALLIC PAD](img/synth/pulse_sweep.svg) | [SYNTHESIS](SYNTHESIS.md#4-an-instrument-as-a-synth-patch), 4. An instrument as a synth patch |
| 14 | [Vibrato: the delay, then the triangle](img/synth/vibrato.svg) | [SYNTHESIS](SYNTHESIS.md#4-an-instrument-as-a-synth-patch), 4. An instrument as a synth patch |
| 15 | [The wave table: the kick, snare and tom of GM.IN64, and a chord](img/synth/wavetable.svg) | [SYNTHESIS](SYNTHESIS.md#4-an-instrument-as-a-synth-patch), 4. An instrument as a synth patch |
| 16 | [Glide against a plain note](img/synth/glide.svg) | [SYNTHESIS](SYNTHESIS.md#4-an-instrument-as-a-synth-patch), 4. An instrument as a synth patch |
| 17 | [The cutoff sweep of the synth basses, and on a bar of GROOVE.MID](img/synth/filter_sweep.svg) | [SYNTHESIS](SYNTHESIS.md#4-an-instrument-as-a-synth-patch), 4. An instrument as a synth patch |
| 18 | [Two chains: the piano's three sounds with the envelope going on, and the new age pad's pluck and swell](img/synth/chains.svg) | [SYNTHESIS](SYNTHESIS.md#5-voices-and-polyphony), 5. Voices and polyphony |
| 19 | [GROOVE.MID's bars 5 and 6: lead, bass and drums sharing three voices](img/synth/voices.svg) | [SYNTHESIS](SYNTHESIS.md#5-voices-and-polyphony), 5. Voices and polyphony |
| 20 | [The sound programs and the code that plays: one engine for four of them, DRUM and KLING with their own](img/diagrams/sound_engines.svg) | [SOUND](SOUND.md#the-sound-layer), The sound layer |
| 21 | [A table file, byte by byte](img/diagrams/files_table.svg) | [FILES](FILES.md#table-file-usr), Table file (USR) |
| 22 | [TXED64 in memory, as loaded and running](img/diagrams/editor_memory.svg) | [EDITOR](EDITOR.md#what-is-built), What is built |
| 23 | [Lines in memory, and the three modes](img/diagrams/editor_lines.svg) | [EDITOR](EDITOR.md#what-is-built), What is built |
| 24 | [An installed run64: its folders, and the order a typed name is looked for in them](img/diagrams/installed_folders.svg) | [INSTALL](INSTALL.md#programs-in-folders), Programs in folders |
| 25 | [Minibench's screen: the list's columns](img/diagrams/minibench_screen.svg) | [MINIBENCH](MINIBENCH.md#use), Use |
| 26 | [What RETURN does with each kind of file](img/diagrams/minibench_open.svg) | [MINIBENCH](MINIBENCH.md#use), Use |
| 27 | [A line of APPS word by word, and its letters as bits](img/diagrams/commands_line.svg) | [MINIBENCH](MINIBENCH.md#the-first-design-2026-12-10-for-the-record), The first design (2026-12-10), for the record |
| 28 | [Shells: Minibench, imon, CLI, all through BUF and the launcher](img/diagrams/shell_kinds.svg) | [SHELL](SHELL.md#our-shells), Our shells |
| 29 | [A command line in BUF, and COUNT](img/diagrams/shell_args.svg) | [SHELL](SHELL.md#arguments), Arguments |
| 30 | [Running a program from Minibench and coming back: a sequence diagram](img/diagrams/running_seq.svg) | [RUNNING](RUNNING.md#coming-back), Coming back |
| 31 | [A line typed in CLI, from RETURN to the next prompt](img/diagrams/cli_command.svg) | [CLI](CLI.md#cli), CLI |
| 32 | [How imon finds what a typed line runs](img/diagrams/commands_lookup.svg) | [COMMANDS](COMMANDS.md#commands), Commands |
| 33 | [A file spec, and an assign](img/diagrams/commands_spec.svg) | [COMMANDS](COMMANDS.md#file-specs-and-assigns), File specs and assigns |
| 34 | [Suspending a program to the REU, and going on with it](img/diagrams/suspend_resume.svg) | [SUSPEND](SUSPEND.md#what-it-is), What it is |
| 35 | [The screen as one window](img/diagrams/gui_window.svg) | [GUI](GUI.md#the-screen), The screen |
| 36 | [The status line: question, message, status](img/diagrams/gui_bottom.svg) | [GUI](GUI.md#the-status-line-row-24-status-messages-questions), The status line (row 24): status, messages, questions |
| 37 | [Capabilities against requirements: one AND](img/diagrams/sys_caps.svg) | [SYS](SYS.md#capabilities), Capabilities |
| 38 | [The C64 memory map with the named areas](img/diagrams/sys_memory.svg) | [MEMORY](MEMORY.md#named-areas), Named areas |
| 39 | [The same addresses twice: what a program sees, and the RAM behind it](img/diagrams/memory_behind.svg) | [MEMORY](MEMORY.md#named-areas), Named areas |
| 40 | [The memory models: where a program runs](img/diagrams/sys_models.svg) | [MEMORY](MEMORY.md#memory-models-where-a-program-runs), Memory models: where a program runs |
| 41 | [What xdos64 puts in CORE, NUCLEUS and UNDERKERNAL](img/diagrams/xdos_memory.svg) | [XDOS](XDOS.md#memory), Memory |
| 42 | [A call through the stub: a sequence diagram](img/diagrams/xdos_call.svg) | [XDOS](XDOS.md#the-ultimate-library), The Ultimate library |
| 43 | [What the REU holds](img/diagrams/xdos_reu.svg) | [XDOS](XDOS.md#the-reus-code), The REU's code |
| 44 | [$00-$3F](img/chars14_mac_00-3F.png) | [FONT](FONT.md#interface-pieces-00-3f), Interface pieces ($00-$3F) |
| 45 | [$40-$FF](img/chars14_mac_40-FF.png) | [FONT](FONT.md#the-rest), The rest |
| 46 | [SCREEN BITMAP LOW with xdos64: BASIC from $4001, LOAD and RUN, a green paper](img/screen_bitmap_low.png) | [CONSOLE](CONSOLE.md#the-bitmap), The bitmap |
| 47 | [SCRTEST C: 16 inks on 4 papers, reversed, scrolled](img/screen_bitmap.png) | [CONSOLE](CONSOLE.md#the-bitmap), The bitmap |
| 48 | [SCREEN FULL: SCRTEST S's split (from row 12) dragged down 12 rows with the screen, the black band behind](img/screen_full_drag.png) | [CONSOLE](CONSOLE.md#full-the-raster-list-and-the-drag), FULL: the raster list and the drag |
| 49 | [M:BACH.MID: from a short name to the file, by two assigns](img/diagrams/assign_path.svg) | [FILEAPI](FILEAPI.md#names-and-assigns), Names and assigns |
| 50 | [RUN in the languages: compiled, word by word, interpreted](img/diagrams/language_run.svg) | [languages/LANGUAGES](languages/LANGUAGES.md#languages), Languages |
| 51 | [What each language's file holds: code that stands in five or more of them, and its own](img/diagrams/language_parts.svg) | [languages/LANGUAGES](languages/LANGUAGES.md#what-is-in-a-language), What is in a language |
| 52 | [Starting COBOL: 79 seconds from a stock 1541, 5 with JiffyDOS, 0.4 from the REU](img/diagrams/language_load.svg) | [languages/LANGUAGES](languages/LANGUAGES.md#what-is-in-a-language), What is in a language |
| 53 | [The languages' speed on the C64: times as fast as BASIC V2 in LOOP, SIEVE, MULT, FILL, ORDER and TEXT; `tools/langchart.py` draws it](img/speeds_lang.svg) | [languages/LANGUAGES](languages/LANGUAGES.md#benchmarks), Benchmarks |
| 54 | [The languages' speed in C128 mode: times as fast as BASIC 7 in LOOP, SIEVE, MULT, FILL, ORDER and TEXT](img/speeds_lang128.svg) | [languages/LANGUAGES](languages/LANGUAGES.md#benchmarks), Benchmarks |
| 55 | [CBASIC's speed: times as fast as BASIC V2 in the examples and the benchmarks](img/speeds_cbasic.svg) | [languages/LANGUAGES](languages/LANGUAGES.md#benchmarks), Benchmarks |
| 56 | [From the source to your C64: programs, disk images, the Ultimate, folders](img/diagrams/build_path.svg) | [BUILD](BUILD.md#build-the-makefile-and-the-disks-manifests), BUILD: the Makefile and the disks' manifests |
| 57 | [The disks, and what each is for](img/diagrams/disks_what.svg) | [BUILD](BUILD.md#build-the-makefile-and-the-disks-manifests), BUILD: the Makefile and the disks' manifests |
| 58 | [Drive speeds measured so far: LOAD, reading and writing a 16 KB file on a stock 1541 and 1581 and a host folder (VICE), and a 1541, a 1581, an sd2iec and the Ultimate's SD card (drive 10) with JiffyDOS (the U64); `tools/speedchart.py` draws them](img/speeds.svg) | [SPEED](SPEED.md#disks-the-serial-bus), Disks: the serial bus |
| 59 | [The same, relative: times a stock 1541](img/speeds_rel.svg) | [SPEED](SPEED.md#disks-the-serial-bus), Disks: the serial bus |
| 60 | [Patching in place against rewriting](img/patch.svg) | [SPEED](SPEED.md#patching-in-place), Patching in place |
| 61 | [The shells and the core by source file, to one scale](img/sizes/overview.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 62 | [Minibench, ubench: the Ultimate library built in: by source file and in memory](img/sizes/ubench.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 63 | [Minibench, bench: the library from xdos64: by source file and in memory](img/sizes/bench.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 64 | [Minibench, mb64: the ROM font: by source file and in memory](img/sizes/mb64.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 65 | [CLI: imon with defined commands and xdos64's REU part: by source file and in memory](img/sizes/amon.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 66 | [imon: the command-line shell: by source file and in memory](img/sizes/imon.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 67 | [xdos64: the core: by source file and in memory](img/sizes/xdos64.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 68 | [CBASIC's speed: times as fast as BASIC V2 in the examples and the benchmarks; `tools/langchart.py` draws it](img/speeds_cbasic.svg) | [languages/CBASIC](languages/CBASIC.md#tried-the-speed), Tried: the speed |

## Tables (638)

| # | Table | Columns | Rows | Where |
| --- | --- | --- | --- | --- |
| 1 | Apps: opened from Minibench | App, Opens, Version, Read | 5 | [README](README.md#apps-opened-from-minibench) |
| 2 | Shells: where programs are started | Shell, What, Version, Read | 11 | [README](README.md#shells-where-programs-are-started) |
| 3 | Commands: run from a shell's command line | Command, Does, Version, Read | 47 | [README](README.md#commands-run-from-a-shells-command-line) |
| 4 | The core: its parts | Part, What, Read | 5 | [README](README.md#the-core-its-parts) |
| 5 | What KLING builds for itself | Part, In KLING, Shared now, Who else has one | 17 | [NEEDS](NEEDS.md#what-kling-builds-for-itself) |
| 6 | In order | #, Need, Where it lives, Size, roughly | 7 | [NEEDS](NEEDS.md#in-order) |
| 7 | To decide | Question, Default, Tried | 13 | [PROPOSALS](PROPOSALS.md#to-decide) |
| 8 | 2. Parts loaded when wanted | FORTRAN, Room for a program's text | 3 | [PROPOSALS](PROPOSALS.md#2-parts-loaded-when-wanted) |
| 9 | 4. /B in a batch file |  | 4 | [PROPOSALS](PROPOSALS.md#4-b-in-a-batch-file) |
| 10 | 6. Libraries in CLAY64 | Bytes | 2 | [PROPOSALS](PROPOSALS.md#6-libraries-in-clay64) |
| 11 | 9. Panels | Bytes | 3 | [PROPOSALS](PROPOSALS.md#9-panels) |
| 12 | A quick start from the REU | Read, Bytes, U64, From the REU | 6 | [PROPOSALS](PROPOSALS.md#a-quick-start-from-the-reu) |
| 13 | A quick start from the REU |  | 4 | [PROPOSALS](PROPOSALS.md#a-quick-start-from-the-reu) |
| 14 | Trying the prototypes |  | 4 | [PROPOSALS](PROPOSALS.md#trying-the-prototypes) |
| 15 | The programs | Program, Status, Next | 28 | [ROADMAP](ROADMAP.md#the-programs) |
| 16 | The programs | Program, Status, Next | 14 | [ROADMAP](ROADMAP.md#the-programs) |
| 17 | Three main disks (built in 0.76; the user, 2026-12-18) | Disk, For, Format, On it | 3 | [ROADMAP](ROADMAP.md#three-main-disks-built-in-076-the-user-2026-12-18) |
| 18 | The core (xdos64) | Item, Status, Notes | 10 | [ROADMAP](ROADMAP.md#the-core-xdos64) |
| 19 | The REU | Item, Status, Notes | 8 | [ROADMAP](ROADMAP.md#the-reu) |
| 20 | Shells, commands and files | Item, Status, Notes | 9 | [ROADMAP](ROADMAP.md#shells-commands-and-files) |
| 21 | The interface | Item, Status, Notes | 6 | [ROADMAP](ROADMAP.md#the-interface) |
| 22 | The documentation | Item, Status | 3 | [ROADMAP](ROADMAP.md#the-documentation) |
| 23 | Read before you need it | When you, Read | 7 | [NEW-PROGRAM](NEW-PROGRAM.md#read-before-you-need-it) |
| 24 | What makes it a run64 program |  | 7 | [NEW-PROGRAM](NEW-PROGRAM.md#what-makes-it-a-run64-program) |
| 25 | 1. Start from an example | You are writing, Start from, Why | 11 | [APPS](APPS.md#1-start-from-an-example) |
| 26 | 1. The effect format: 12 bytes per row | Byte, Name, Range, Meaning | 10 | [SPEC](SPEC.md#1-the-effect-format-12-bytes-per-row) |
| 27 | Memory (since 0.05) | Where, What | 10 | [MIDI](MIDI.md#memory-since-005) |
| 28 | Memory (since 0.05) | Bytes, Meaning | 7 | [MIDI](MIDI.md#memory-since-005) |
| 29 | Memory (since 0.05) | File, Raw, Compact | 5 | [MIDI](MIDI.md#memory-since-005) |
| 30 | Timing (0.27) | 0.26 gate on, 0.26 gate off, 0.27 gate on, 0.27 gate off | 4 | [MIDI](MIDI.md#timing-027) |
| 31 | Timing (0.27) | slots, CHASE gate on, PAL / NTSC, latency PAL, BOURREE PAL cycles, ELECTRO PAL cycles | 3 | [MIDI](MIDI.md#timing-027) |
| 32 | VOL and SPEED (0.33) | GROOVE.MID, 0.50, 1.00, 2.00, ratios | 2 | [MIDI](MIDI.md#vol-and-speed-033) |
| 33 | Loading, and the cache (0.10) | 0.09, 0.10 | 4 | [MIDI](MIDI.md#loading-and-the-cache-010) |
| 34 | Examples on the disk | File, What it shows, Length, Size | 6 | [MIDI](MIDI.md#examples-on-the-disk) |
| 35 | Examples on the disk | File, Piece, Bars, Notes at once, Size | 1 | [MIDI](MIDI.md#examples-on-the-disk) |
| 36 | The test disk | File, What | 11 | [MIDI](MIDI.md#the-test-disk) |
| 37 | ELECTRO: our own, in the spirit of Jarre and Kraftwerk | File, Like, Length, What | 5 | [MIDI](MIDI.md#electro-our-own-in-the-spirit-of-jarre-and-kraftwerk) |
| 38 | Its parts, and what they share | Part, From | 5 | [MIDI](MIDI.md#its-parts-and-what-they-share) |
| 39 | Keys and the mouse | Key, Does | 12 | [KLANG](KLANG.md#keys-and-the-mouse) |
| 40 | Keyboards | Layout, The rows, Good for | 5 | [ORGEL](ORGEL.md#keyboards) |
| 41 | Built on what we have, and what is new | Need, From, State | 9 | [ORGEL](ORGEL.md#built-on-what-we-have-and-what-is-new) |
| 42 | In order | Step, What | 5 | [ORGEL](ORGEL.md#in-order) |
| 43 | Step 1 as built | Memory | 7 | [ORGEL](ORGEL.md#step-1-as-built) |
| 44 | The examples | File | 14 | [ORGEL](ORGEL.md#the-examples) |
| 45 | Decisions (the user, 2026-12-25) | Question, Decided | 3 | [ORGEL](ORGEL.md#decisions-the-user-2026-12-25) |
| 46 | The instruments | Bank | 8 | [HARMONIX](HARMONIX.md#the-instruments) |
| 47 | The bars | Key | 4 | [HARMONIX](HARMONIX.md#the-bars) |
| 48 | The bars | Flues (triangle), Solo stops | 9 | [HARMONIX](HARMONIX.md#the-bars) |
| 49 | The shape | Slider | 9 | [HARMONIX](HARMONIX.md#the-shape) |
| 50 | Setups and files | File | 14 | [HARMONIX](HARMONIX.md#setups-and-files) |
| 51 | Playing | Key | 6 | [DRUM](DRUM.md#playing) |
| 52 | Chance | Key | 5 | [DRUM](DRUM.md#chance) |
| 53 | A drum |  | 6 | [DRUM](DRUM.md#a-drum) |
| 54 | Files | File, What | 5 | [DRUM](DRUM.md#files) |
| 55 | What is there already | Piece, From | 5 | [TRACKER](TRACKER.md#what-is-there-already) |
| 56 | Steps |  | 4 | [TRACKER](TRACKER.md#steps) |
| 57 | The musical objects | Object, Shows, Does | 6 | [LESSONS](LESSONS.md#the-musical-objects) |
| 58 | The lessons (the first stacks) | #, Stack, The theory, Played and shown, The questions | 10 | [LESSONS](LESSONS.md#the-lessons-the-first-stacks) |
| 59 | Built on what we have | Need, From, State | 8 | [LESSONS](LESSONS.md#built-on-what-we-have) |
| 60 | Built on what we have | New, Size (a guess), Also for | 7 | [LESSONS](LESSONS.md#built-on-what-we-have) |
| 61 | In order | Step, What | 5 | [LESSONS](LESSONS.md#in-order) |
| 62 | Decisions (the user, 2026-12-21, 2026-12-25) | Question, Decided | 7 | [LESSONS](LESSONS.md#decisions-the-user-2026-12-21-2026-12-25) |
| 63 | Disk 1: foundations and the ear | #, Lesson, In it | 8 | [CURRICULUM](CURRICULUM.md#disk-1-foundations-and-the-ear) |
| 64 | Disk 2: chords, inversions, voice leading | #, Lesson, In it | 8 | [CURRICULUM](CURRICULUM.md#disk-2-chords-inversions-voice-leading) |
| 65 | Disk 3: rhythm, groove, micro-timing | #, Lesson, In it | 8 | [CURRICULUM](CURRICULUM.md#disk-3-rhythm-groove-micro-timing) |
| 66 | Disk 4: counterpoint, three-voice texture | #, Lesson, In it | 8 | [CURRICULUM](CURRICULUM.md#disk-4-counterpoint-three-voice-texture) |
| 67 | Disk 5: modes, modulation, form | #, Lesson, In it | 8 | [CURRICULUM](CURRICULUM.md#disk-5-modes-modulation-form) |
| 68 | The text | Line, What | 13 | [CARDS](CARDS.md#the-text) |
| 69 | The actions | Action, Does | 23 | [CARDS](CARDS.md#the-actions) |
| 70 | 1. The SID, for synth people | Bit, Waveform, Sound | 4 | [SYNTHESIS](SYNTHESIS.md#1-the-sid-for-synth-people) |
| 71 | 1. The SID, for synth people | Value, Attack, Decay, release, Value, Attack, Decay, release | 8 | [SYNTHESIS](SYNTHESIS.md#1-the-sid-for-synth-people) |
| 72 | 4. An instrument as a synth patch | Byte, KLANG, Synth term, What it does | 14 | [SYNTHESIS](SYNTHESIS.md#4-an-instrument-as-a-synth-patch) |
| 73 | 6. Pitch | Note, MIDI, PAL, NTSC, Hz | 6 | [SYNTHESIS](SYNTHESIS.md#6-pitch) |
| 74 | The family | App, Makes or plays, A sound is, Played by | 4 | [SOUND](SOUND.md#the-family) |
| 75 | An effect and an instrument | Effect (KLING), Instrument | 6 | [SOUND](SOUND.md#an-effect-and-an-instrument) |
| 76 | How other SID players do it | Player, Instrument, Changes over time, Hard restart | 6 | [SOUND](SOUND.md#how-other-sid-players-do-it) |
| 77 | An instrument, the second proposal (16 bytes) | Byte, Name, Meaning | 13 | [SOUND](SOUND.md#an-instrument-the-second-proposal-16-bytes) |
| 78 | Layers, as built (2026-12-11) | Bank 8 program, Instrument, Layers, Voices | 12 | [SOUND](SOUND.md#layers-as-built-2026-12-11) |
| 79 | Chains, as built (2026-12-12) | Bank 8 program, Instrument, The chain, How | 5 | [SOUND](SOUND.md#chains-as-built-2026-12-12) |
| 80 | For the MIDI disk (2026-12-13) | GM program (bank 0 → 8), Plain, Fat (2 voices), Chain (1 voice) | 6 | [SOUND](SOUND.md#for-the-midi-disk-2026-12-13) |
| 81 | The file (`.IN64`, USR), version 5 | Bytes, What | 12 | [SOUND](SOUND.md#the-file-in64-usr-version-5) |
| 82 | Taken from Tunecraft | Text | 12 | [languages/MULANG](languages/MULANG.md#taken-from-tunecraft) |
| 83 | Added | Text, Why | 9 | [languages/MULANG](languages/MULANG.md#added) |
| 84 | How it works | Guesses | 3 | [languages/MULANG](languages/MULANG.md#how-it-works) |
| 85 | Where Tunecraft's page and program differ | The page, The program, Ours | 8 | [languages/MULANG](languages/MULANG.md#where-tunecrafts-page-and-program-differ) |
| 86 | Decisions (the user, 2026-12-28: "Yes, zocky agreed", step 1 begun as recommended) | Question | 6 | [languages/MULANG](languages/MULANG.md#decisions-the-user-2026-12-28-yes-zocky-agreed-step-1-begun-as-recommended) |
| 87 | In order | Step, What, Size | 4 | [languages/MULANG](languages/MULANG.md#in-order) |
| 88 | 1. C128 BASIC 7.0 | Element, Meaning | 11 | [MML](MML.md#1-c128-basic-70) |
| 89 | 1. C128 BASIC 7.0 | Command, Parameters | 5 | [MML](MML.md#1-c128-basic-70) |
| 90 | 2. GW-BASIC (IBM PC): the classic MML | Element, Meaning | 12 | [MML](MML.md#2-gw-basic-ibm-pc-the-classic-mml) |
| 91 | 3. Other dialects: what is worth taking | From, Idea, Taken as | 9 | [MML](MML.md#3-other-dialects-what-is-worth-taking) |
| 92 | What is better, in short | BASIC 7, GW-BASIC, run64 MML | 10 | [MML](MML.md#what-is-better-in-short) |
| 93 | The grammar | Text, Meaning, Default | 25 | [MML](MML.md#the-grammar) |
| 94 | Timing |  | 4 | [MML](MML.md#timing) |
| 95 | Compiled, not interpreted | Escape, Meaning | 5 | [MML](MML.md#compiled-not-interpreted) |
| 96 | Where it lives, and sizes (guesses) | Part, What, Where, About | 6 | [MML](MML.md#where-it-lives-and-sizes-guesses) |
| 97 | The ways in | From, How | 5 | [MML](MML.md#the-ways-in) |
| 98 | In order | Step, What, Size | 5 | [MML](MML.md#in-order) |
| 99 | KLANG's instruments | Text, The track's sound, from here | 7 | [MML](MML.md#klangs-instruments) |
| 100 | KLING's effects | Text, Plays | 4 | [MML](MML.md#klings-effects) |
| 101 | 6. Open questions | Question, Recommended | 10 | [MML](MML.md#6-open-questions) |
| 102 | Table file (USR) | Bytes, What | 6 | [FILES](FILES.md#table-file-usr) |
| 103 | Two builds | TPA build (`txed64`), built, Resident build (`txed64r`), not built | 5 | [EDITOR](EDITOR.md#two-builds) |
| 104 | How BASIC stores text | Bytes, What | 4 | [EDITOR](EDITOR.md#how-basic-stores-text) |
| 105 | Keys | Key, What | 20 | [EDITOR](EDITOR.md#keys) |
| 106 | Memory | Where, What | 4 | [EDITOR](EDITOR.md#memory) |
| 107 | Keys and the mouse | Key, Does | 13 | [READ](READ.md#keys-and-the-mouse) |
| 108 | Markdown, a small part of it | Written, Shown | 6 | [READ](READ.md#markdown-a-small-part-of-it) |
| 109 | Memory | Where, What | 7 | [READ](READ.md#memory) |
| 110 | Keys: FLOAT (the scientific calculator) | C64 key, face, f, g | 41 | [CALC](CALC.md#keys-float-the-scientific-calculator) |
| 111 | Error numbers (FLOAT) |  | 6 | [CALC](CALC.md#error-numbers-float) |
| 112 | Keys: INTEGER (the programmer's calculator) | C64 key, face, f, g | 22 | [CALC](CALC.md#keys-integer-the-programmers-calculator) |
| 113 | .CAL files | bytes | 9 | [CALC](CALC.md#cal-files) |
| 114 | The file | A line, Is | 15 | [CHECKLIST](CHECKLIST.md#the-file) |
| 115 | Keys and the mouse | Key, Does | 18 | [CHECKLIST](CHECKLIST.md#keys-and-the-mouse) |
| 116 | The answers file | Line, Is | 2 | [CHECKLIST](CHECKLIST.md#the-answers-file) |
| 117 | Running programs: CHECKLIST as a shell | RUN FROM: , Looked at | 3 | [CHECKLIST](CHECKLIST.md#running-programs-checklist-as-a-shell) |
| 118 | The screen | Tab (key), Shows | 5 | [SYSINFO](SYSINFO.md#the-screen) |
| 119 | Where it runs | Machine, What works | 3 | [DISKUTIL](DISKUTIL.md#where-it-runs) |
| 120 | INFO and FIRST AID | Finding, Repair offered | 6 | [DISKUTIL](DISKUTIL.md#info-and-first-aid) |
| 121 | The directory window | Action, Keys, Mouse, Is | 7 | [DISKUTIL](DISKUTIL.md#the-directory-window) |
| 122 | PARTITIONS | Drive, List, go in, Create, delete, When | 6 | [DISKUTIL](DISKUTIL.md#partitions) |
| 123 | In order | Step, What, Needs first | 6 | [DISKUTIL](DISKUTIL.md#in-order) |
| 124 | Where run64 expects its home | What, Found as, In a folder | 7 | [INSTALL](INSTALL.md#where-run64-expects-its-home) |
| 125 | Fast writing on the Ultimate | Step | 6 | [INSTALL](INSTALL.md#fast-writing-on-the-ultimate) |
| 126 | Installed by make | From, To | 7 | [INSTALL](INSTALL.md#installed-by-make) |
| 127 | The folders | Name, Folder, Has, On the disk | 9 | [INSTALL](INSTALL.md#the-folders) |
| 128 | Answered on the U64 (DRVPROBE 0.01, 2026-12-19: PROBE-0.81-001) | Asked, Answer | 5 | [INSTALL](INSTALL.md#answered-on-the-u64-drvprobe-001-2026-12-19-probe-081-001) |
| 129 | The places | Place, Folder, Has, State | 7 | [PLACES](PLACES.md#the-places) |
| 130 | The places | Place, Folder, Has, Opened by, State | 9 | [PLACES](PLACES.md#the-places) |
| 131 | The places | Place, Folder, Has, State | 3 | [PLACES](PLACES.md#the-places) |
| 132 | `ETC:`, the settings | File, Whose, Written by | 8 | [PLACES](PLACES.md#etc-the-settings) |
| 133 | To decide | Question, Default | 9 | [PLACES](PLACES.md#to-decide) |
| 134 | The idea | Table, Fields, Written by | 7 | [TABLES](TABLES.md#the-idea) |
| 135 | Bookmarks first | Language, Now, Proposed | 4 | [TABLES](TABLES.md#bookmarks-first) |
| 136 | To decide | Question, Default | 6 | [TABLES](TABLES.md#to-decide) |
| 137 | The tests | Test, What is timed | 21 | [ISHOWSPEED](ISHOWSPEED.md#the-tests) |
| 138 | The tests | Key, Test, What is timed | 7 | [ISHOWSPEED](ISHOWSPEED.md#the-tests) |
| 139 | D: the Ultimate's drive past the bus | Test, What is timed, what is checked | 12 | [ISHOWSPEED](ISHOWSPEED.md#d-the-ultimates-drive-past-the-bus) |
| 140 | How it is set | Command, Bytes, Answer | 4 | [PALETTE](PALETTE.md#how-it-is-set) |
| 141 | The tabs | Tab (C= +), Does | 6 | [NETUTIL](NETUTIL.md#the-tabs) |
| 142 | The format | Word, Entry, Then, Does | 10 | [RASTER](RASTER.md#the-format) |
| 143 | Use | Key, What it does | 18 | [MINIBENCH](MINIBENCH.md#use) |
| 144 | The disks' folders | Where, sonido64.d81, plain.d64 | 13 | [MINIBENCH](MINIBENCH.md#the-disks-folders) |
| 145 | Turbo (a U64) | Setting, The button, Minibench itself, A program it runs | 3 | [MINIBENCH](MINIBENCH.md#turbo-a-u64) |
| 146 | Using it |  | 13 | [DESK](DESK.md#using-it) |
| 147 | Icons |  | 7 | [DESK](DESK.md#icons) |
| 148 | FLY, a trial |  | 2 | [DESK](DESK.md#fly-a-trial) |
| 149 | Our shells | Shell, What, Status | 6 | [SHELL](SHELL.md#our-shells) |
| 150 | The launcher | Bytes, What | 8 | [SHELL](SHELL.md#the-launcher) |
| 151 | What a program gives back: `common/app.inc` | Entry, Does | 3 | [SHELL](SHELL.md#what-a-program-gives-back-commonappinc) |
| 152 | Memory the shell keeps | Where, What | 4 | [RUNNING](RUNNING.md#memory-the-shell-keeps) |
| 153 | What a program must do to return nicely | What, Why | 7 | [RUNNING](RUNNING.md#what-a-program-must-do-to-return-nicely) |
| 154 | imon | Command, What | 7 | [CLI](CLI.md#imon) |
| 155 | CLI | CLI's own, more than imon's, What | 14 | [CLI](CLI.md#cli) |
| 156 | Typeahead (an idea, from kmon64) | Mark, Typed | 4 | [CLI](CLI.md#typeahead-an-idea-from-kmon64) |
| 157 | Commands | Command, What | 23 | [CLI](CLI.md#commands) |
| 158 | Internal commands | Command, Does | 5 | [COMMANDS](COMMANDS.md#internal-commands) |
| 159 | Built-in commands: letters, a guideline | kmon64, Does, Ours now | 14 | [COMMANDS](COMMANDS.md#built-in-commands-letters-a-guideline) |
| 160 | Defined commands | Written, The word typed, Put in as | 5 | [COMMANDS](COMMANDS.md#defined-commands) |
| 161 | ALIAS | Typed, Does | 7 | [COMMANDS](COMMANDS.md#alias) |
| 162 | Command sets | Does, How, in imon, AmigaDOS, CP/M, MS-DOS, Unix, VMS, RT-11 | 14 | [COMMANDS](COMMANDS.md#command-sets) |
| 163 | File specs and assigns | Device, Meaning, Path | 5 | [COMMANDS](COMMANDS.md#file-specs-and-assigns) |
| 164 | When it does not boot | Message, What it means, What to do | 4 | [RUN64](RUN64.md#when-it-does-not-boot) |
| 165 | The fast loader | Drive, What works, Expected (16 KB, from [SPEED.md](SPEED.md)) | 4 | [RUN64](RUN64.md#the-fast-loader) |
| 166 | KICK64, the boot cartridge (built) | KERNAL / BASIC step, KICK64 | 8 | [CARTRIDGE](CARTRIDGE.md#kick64-the-boot-cartridge-built) |
| 167 | KICK64, the boot cartridge (built) | Key | 11 | [CARTRIDGE](CARTRIDGE.md#kick64-the-boot-cartridge-built) |
| 168 | KICK128, KICK64 as a C128 function ROM (built) | Key (C128 mode) | 6 | [CARTRIDGE](CARTRIDGE.md#kick128-kick64-as-a-c128-function-rom-built) |
| 169 | What the Ultimate emulates | Type (.crt number), Size, window, Writable, U64, U2+, For us | 5 | [CARTRIDGE](CARTRIDGE.md#what-the-ultimate-emulates) |
| 170 | The memory map | Area, Ours now | 6 | [CARTRIDGE](CARTRIDGE.md#the-memory-map) |
| 171 | The memory map | Place, Room, For it, Against | 4 | [CARTRIDGE](CARTRIDGE.md#the-memory-map) |
| 172 | What would go on it | Part, Bytes | 13 | [CARTRIDGE](CARTRIDGE.md#what-would-go-on-it) |
| 173 | pip, the file tool | Typed, Does | 18 | [PIP](PIP.md#pip-the-file-tool) |
| 174 | MORE | Key, Does | 8 | [PIP](PIP.md#more) |
| 175 | The copy's buffer | Copy, pip 0.02, pip 0.03 | 5 | [PIP](PIP.md#the-copys-buffer) |
| 176 | Beside CP/M and RT-11 | CP/M PIP, RT-11 PIP, pip | 14 | [PIP](PIP.md#beside-cpm-and-rt-11) |
| 177 | What it does | Typed, Does, Writes | 18 | [DUP](DUP.md#what-it-does) |
| 178 | The key | Pressed, What happens | 6 | [SUSPEND](SUSPEND.md#the-key) |
| 179 | The key | The program, The key | 4 | [SUSPEND](SUSPEND.md#the-key) |
| 180 | The frame | Part, Taken how, Put back, Not kept, and why | 13 | [SUSPEND](SUSPEND.md#the-frame) |
| 181 | Refused | Condition, Seen by, Why | 8 | [SUSPEND](SUSPEND.md#refused) |
| 182 | Where the frames live | REU, SUSPEND, Frames | 6 | [SUSPEND](SUSPEND.md#where-the-frames-live) |
| 183 | Costs (estimates) | Where, Bytes, Left after | 8 | [SUSPEND](SUSPEND.md#costs-estimates) |
| 184 | The builds | Build, Suspend | 4 | [SUSPEND](SUSPEND.md#the-builds) |
| 185 | Testing | What, VICE (`x64sc`, REU 512 KB and 16 MB), Only the U64 | 5 | [SUSPEND](SUSPEND.md#testing) |
| 186 | The command | Form, Does | 8 | [PATCH64](PATCH64.md#the-command) |
| 187 | Where patches can go | Area, Bytes, Free when, Watch | 7 | [PATCH64](PATCH64.md#where-patches-can-go) |
| 188 | The first patch files | File, Changes | 9 | [PATCH64](PATCH64.md#the-first-patch-files) |
| 189 | In order | Step, What | 4 | [PATCH64](PATCH64.md#in-order) |
| 190 | Where it lives | Store, Size, Speed (1 KB), Survives, Machines | 3 | [CLIPBOARD](CLIPBOARD.md#where-it-lives) |
| 191 | Measured: a small file on the drives | 1541, 1581 | 6 | [CLIPBOARD](CLIPBOARD.md#measured-a-small-file-on-the-drives) |
| 192 | The format | Offset, What | 6 | [CLIPBOARD](CLIPBOARD.md#the-format) |
| 193 | The format | Type, What, Its text | 5 | [CLIPBOARD](CLIPBOARD.md#the-format) |
| 194 | Which programs, in order | #, Program, Copies, Pastes, Cost (beyond clip.inc), Release | 9 | [CLIPBOARD](CLIPBOARD.md#which-programs-in-order) |
| 195 | Using it | Key or command, What | 17 | [CEDIT](CEDIT.md#using-it) |
| 196 | Memory and hooks | Where, What | 6 | [CEDIT](CEDIT.md#memory-and-hooks) |
| 197 | What there is (bytes, measured) | Part, CEDIT, the languages' (`languages/editor.asm`) | 5 | [languages/EDITORS](languages/EDITORS.md#what-there-is-bytes-measured) |
| 198 | The plan for 0.87: one source, built in | Step, What, Gives, How it is checked | 5 | [languages/EDITORS](languages/EDITORS.md#the-plan-for-087-one-source-built-in) |
| 199 | The plan for 0.87: one source, built in | Who, What its routine does | 4 | [languages/EDITORS](languages/EDITORS.md#the-plan-for-087-one-source-built-in) |
| 200 | The plan for 0.87: one source, built in | Bit, Flag, On | 7 | [languages/EDITORS](languages/EDITORS.md#the-plan-for-087-one-source-built-in) |
| 201 | The plan for 0.87: one source, built in | Hook, Called, If the client has none | 6 | [languages/EDITORS](languages/EDITORS.md#the-plan-for-087-one-source-built-in) |
| 202 | The plan for 0.87: one source, built in | While, A guest | 3 | [languages/EDITORS](languages/EDITORS.md#the-plan-for-087-one-source-built-in) |
| 203 | The first plan: a resident core |  | 3 | [languages/EDITORS](languages/EDITORS.md#the-first-plan-a-resident-core) |
| 204 | The first plan: a resident core | Hook, BASIC, A language | 7 | [languages/EDITORS](languages/EDITORS.md#the-first-plan-a-resident-core) |
| 205 | Steps of the first plan | Step, What, Gives | 5 | [languages/EDITORS](languages/EDITORS.md#steps-of-the-first-plan) |
| 206 | The syntax | Pattern, Matches | 12 | [REGEX](REGEX.md#the-syntax) |
| 207 | The app | Key, Does | 9 | [REGEX](REGEX.md#the-app) |
| 208 | Files | Does, C64 (drive, imon), AmigaDOS, CP/M, RT-11, MS-DOS, Unix, VMS | 12 | [CMDSETS](CMDSETS.md#files) |
| 209 | Directories and drives | Does, C64 (drive, imon), AmigaDOS, CP/M, RT-11, MS-DOS, Unix, VMS | 12 | [CMDSETS](CMDSETS.md#directories-and-drives) |
| 210 | Programs and the shell | Does, C64 (drive, imon), AmigaDOS, CP/M, RT-11, MS-DOS, Unix, VMS | 12 | [CMDSETS](CMDSETS.md#programs-and-the-shell) |
| 211 | The system | Does, C64 (drive, imon), AmigaDOS, CP/M, RT-11, MS-DOS, Unix, VMS | 7 | [CMDSETS](CMDSETS.md#the-system) |
| 212 | The screen | Row, What | 5 | [GUI](GUI.md#the-screen) |
| 213 | Colours | Name, Light, Dark, Meaning | 13 | [GUI](GUI.md#colours) |
| 214 | Fonts | Variant, Characters, Highlight, Status | 3 | [GUI](GUI.md#fonts) |
| 215 | Keys used everywhere | Key, Meaning | 12 | [GUI](GUI.md#keys-used-everywhere) |
| 216 | C= + key: the program-wide commands | Keys, Command | 12 | [GUI](GUI.md#c--key-the-program-wide-commands) |
| 217 | Typing text | Key, In a text field | 7 | [GUI](GUI.md#typing-text) |
| 218 | Choosing a file | Byte, What, ROM skin, chars14_mac skin | 8 | [GUI](GUI.md#choosing-a-file) |
| 219 | Abstract sounds | Sound, Row, It means, Minibench plays it | 17 | [GUI](GUI.md#abstract-sounds) |
| 220 | Transitions (2026-12-12) | Effect, Open, Close, Bytes | 7 | [GUI](GUI.md#transitions-2026-12-12) |
| 221 | What is there already | Piece, State | 5 | [ACCESSORIES](ACCESSORIES.md#what-is-there-already) |
| 222 | Opening and closing | When, What it looks like | 4 | [ACCESSORIES](ACCESSORIES.md#opening-and-closing) |
| 223 | To decide | Question, Proposed | 3 | [ACCESSORIES](ACCESSORIES.md#to-decide) |
| 224 | Capabilities | Byte, Bits | 7 | [SYS](SYS.md#capabilities) |
| 225 | Capabilities | Bits, Says | 6 | [SYS](SYS.md#capabilities) |
| 226 | Capabilities | Bit, Machine, Told by | 7 | [SYS](SYS.md#capabilities) |
| 227 | Capabilities | Byte, Kind, Bits | 6 | [SYS](SYS.md#capabilities) |
| 228 | Memory taken (RES_MEM) | Bit, Letter, Area, Held by | 8 | [SYS](SYS.md#memory-taken-res_mem) |
| 229 | Drive capabilities | Kind, Told by | 7 | [SYS](SYS.md#drive-capabilities) |
| 230 | The letters | Letter, Bit | 19 | [SYS](SYS.md#the-letters) |
| 231 | The letters | Letter, Needs | 12 | [SYS](SYS.md#the-letters) |
| 232 | The letters | Letter, Area | 10 | [SYS](SYS.md#the-letters) |
| 233 | The letters | Program, +` capabilities, #` writes | 10 | [SYS](SYS.md#the-letters) |
| 234 | The background screen (planned) | Bits, Says | 3 | [SYS](SYS.md#the-background-screen-planned) |
| 235 | Turbo (H): which programs | Program, H, Why | 22 | [SYS](SYS.md#turbo-h-which-programs) |
| 236 | Memory | Where, Who | 15 | [MEMORY](MEMORY.md#memory) |
| 237 | Free zero page | Block, Bytes, Labels, Free when, Who of ours uses it | 12 | [MEMORY](MEMORY.md#free-zero-page) |
| 238 | The zero page we deal with | Address, Label, What, Free, Ours | 45 | [MEMORY](MEMORY.md#the-zero-page-we-deal-with) |
| 239 | Named areas | Name, Where, Size, What | 11 | [MEMORY](MEMORY.md#named-areas) |
| 240 | Three kinds of programs | Kind, The core (xdos64), Its letters, Examples | 3 | [MEMORY](MEMORY.md#three-kinds-of-programs) |
| 241 | Three kinds of programs | Service, Now, Where it would live | 12 | [MEMORY](MEMORY.md#three-kinds-of-programs) |
| 242 | Memory models: where a program runs | Model, Where, Starts with, Stays?, Examples | 5 | [MEMORY](MEMORY.md#memory-models-where-a-program-runs) |
| 243 | Files and drives | Type, What, Extension | 3 | [DEVICES](DEVICES.md#files-and-drives) |
| 244 | Files and drives | Extension, CBM type, What, Opened with | 5 | [DEVICES](DEVICES.md#files-and-drives) |
| 245 | Memory | Area, Where, What xdos64 puts there | 3 | [XDOS](XDOS.md#memory) |
| 246 | The nucleus ($CF00) | Address, What | 9 | [XDOS](XDOS.md#the-nucleus-cf00) |
| 247 | The Ultimate library | Address, What | 3 | [XDOS](XDOS.md#the-ultimate-library) |
| 248 | The sound driver | Function, Does | 5 | [XDOS](XDOS.md#the-sound-driver) |
| 249 | The EBR | Offset, What | 6 | [XDOS](XDOS.md#the-ebr) |
| 250 | The EBR | Function, Does | 6 | [XDOS](XDOS.md#the-ebr) |
| 251 | Who uses the REU | Program, Writes, Where in the REU, In the EBR?, Collides with | 12 | [XDOS](XDOS.md#who-uses-the-reu) |
| 252 | Who uses the REU | Fixed area, Where, Counted when | 1 | [XDOS](XDOS.md#who-uses-the-reu) |
| 253 | The crash record | Offset, What (`CR_` in `common/ultapi.inc`) | 6 | [XDOS](XDOS.md#the-crash-record) |
| 254 | Effects | Parameter (exchange area), What | 7 | [XDOS](XDOS.md#effects) |
| 255 | Device drivers | Byte, Where, Bit n | 3 | [XDOS](XDOS.md#device-drivers) |
| 256 | Device drivers | Offset, What | 3 | [XDOS](XDOS.md#device-drivers) |
| 257 | Builds | Build, For, Left out, Size | 4 | [XDOS](XDOS.md#builds) |
| 258 | Layout | Codes, What | 7 | [FONT](FONT.md#layout) |
| 259 | Interface pieces ($00-$3F) | Code, Name, Piece | 11 | [FONT](FONT.md#interface-pieces-00-3f) |
| 260 | Fonts for more languages | Half, Languages | 5 | [FONT](FONT.md#fonts-for-more-languages) |
| 261 | Characters in common | Characters, PETSCII graphics, PETSCII text, chars14_mac (gui64) | 14 | [GLYPHS](GLYPHS.md#characters-in-common) |
| 262 | What is available everywhere | Name, Function, PETSCII, gui64 | 16 | [GLYPHS](GLYPHS.md#what-is-available-everywhere) |
| 263 | Arrows and keys | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 10 | [GLYPHS](GLYPHS.md#arrows-and-keys) |
| 264 | Controls | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 12 | [GLYPHS](GLYPHS.md#controls) |
| 265 | Scroll bars | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 4 | [GLYPHS](GLYPHS.md#scroll-bars) |
| 266 | Lines, frames, windows | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 12 | [GLYPHS](GLYPHS.md#lines-frames-windows) |
| 267 | Fills | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 6 | [GLYPHS](GLYPHS.md#fills) |
| 268 | Objects and text | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 16 | [GLYPHS](GLYPHS.md#objects-and-text) |
| 269 | Our own glyphs | Program, Code, Name, What it is, Replaces, Picture, Source | 39 | [GLYPHS](GLYPHS.md#our-own-glyphs) |
| 270 | Our own glyphs | Program, Its font, Free | 7 | [GLYPHS](GLYPHS.md#our-own-glyphs) |
| 271 | The sets' layouts | Codes, PETSCII (screen codes), IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 4 | [GLYPHS](GLYPHS.md#the-sets-layouts) |
| 272 | Where | Memory, What | 10 | [CONSOLE](CONSOLE.md#where) |
| 273 | SCREEN MOUSE | Memory, What | 3 | [CONSOLE](CONSOLE.md#screen-mouse) |
| 274 | Mouse events through the keyboard | Code, Event | 4 | [CONSOLE](CONSOLE.md#mouse-events-through-the-keyboard) |
| 275 | The line format: REMX | Byte, What | 4 | [RESOURCES](RESOURCES.md#the-line-format-remx) |
| 276 | What is kept as resources | Resource, What, Where it is described | 8 | [RESOURCES](RESOURCES.md#what-is-kept-as-resources) |
| 277 | Program files (.APP) | First character, The line, Example | 11 | [RESOURCES](RESOURCES.md#program-files-app) |
| 278 | Finding a resource by its number | Lines, A group (example) | 4 | [RESOURCES](RESOURCES.md#finding-a-resource-by-its-number) |
| 279 | Binary data as text: base32 | Data, Bytes, Base32 | 4 | [RESOURCES](RESOURCES.md#binary-data-as-text-base32) |
| 280 | Two kinds, two places | Kind, What, Kept in | 2 | [PREFERENCES](PREFERENCES.md#two-kinds-two-places) |
| 281 | The system's preferences: a few bytes, in the boot sector | Byte, run64's name, What, On our disks now | 5 | [PREFERENCES](PREFERENCES.md#the-systems-preferences-a-few-bytes-in-the-boot-sector) |
| 282 | The map | KEEP, Name (sys.inc), What | 8 | [PREFERENCES](PREFERENCES.md#the-map) |
| 283 | Kept together with the capabilities, in memory | The system's preferences, The capabilities ([SYS.md](SYS.md#capabilities)) | 3 | [PREFERENCES](PREFERENCES.md#kept-together-with-the-capabilities-in-memory) |
| 284 | The shape | Call, Function, What | 5 | [FILEAPI](FILEAPI.md#the-shape) |
| 285 | As built (0.82): step 3 | Field, What | 7 | [FILEAPI](FILEAPI.md#as-built-082-step-3) |
| 286 | What we have | 16 KB, bytes a second | 6 | [FASTDISK](FASTDISK.md#what-we-have) |
| 287 | The drive's commands | Command, What, Given | 6 | [FASTDISK](FASTDISK.md#the-drives-commands) |
| 288 | Where the code goes | Bytes | 4 | [FASTDISK](FASTDISK.md#where-the-code-goes) |
| 289 | Who gains | Bytes, Now | 5 | [FASTDISK](FASTDISK.md#who-gains) |
| 290 | To find out on the U64 | Question, If not | 8 | [FASTDISK](FASTDISK.md#to-find-out-on-the-u64) |
| 291 | Steps | Step, What, Shown by | 5 | [FASTDISK](FASTDISK.md#steps) |
| 292 | To decide | Question, Proposed | 5 | [FASTDISK](FASTDISK.md#to-decide) |
| 293 | Which one? | You want to, Take, It looks like | 10 | [languages/README](languages/README.md#which-one) |
| 294 | Languages | Language, What, C64 (app), C128 mode, Its README, manual | 10 | [languages/LANGUAGES](languages/LANGUAGES.md#languages) |
| 295 | Memory | FORTRAN, C64, C128 | 4 | [languages/LANGUAGES](languages/LANGUAGES.md#memory) |
| 296 | Memory | COBOL, C64, C128 | 3 | [languages/LANGUAGES](languages/LANGUAGES.md#memory) |
| 297 | Memory | APL, C64, C128 | 5 | [languages/LANGUAGES](languages/LANGUAGES.md#memory) |
| 298 | Memory | FORTH, C64, C128 mode | 4 | [languages/LANGUAGES](languages/LANGUAGES.md#memory) |
| 299 | Our own extras | Extra, FORTRAN, COBOL, APL | 38 | [languages/LANGUAGES](languages/LANGUAGES.md#our-own-extras) |
| 300 | Against their standards | FORTRAN 66 / IV, ours, notes | 14 | [languages/LANGUAGES](languages/LANGUAGES.md#against-their-standards) |
| 301 | Against their standards | COBOL-74, ours, notes | 16 | [languages/LANGUAGES](languages/LANGUAGES.md#against-their-standards) |
| 302 | Against their standards | APL\360 / ISO, ours, notes | 9 | [languages/LANGUAGES](languages/LANGUAGES.md#against-their-standards) |
| 303 | Compared with Abacus COBOL | Abacus COBOL 64 / 128, ours, worth adding? | 10 | [languages/LANGUAGES](languages/LANGUAGES.md#compared-with-abacus-cobol) |
| 304 | Compared with the IBM 1401's | IBM 1401 (1959), ours (C64) | 6 | [languages/LANGUAGES](languages/LANGUAGES.md#compared-with-the-ibm-1401s) |
| 305 | Benchmarks | C64, MASM64, CLAY64, FORTH, FORTRAN, CBASIC, SNOBOL, APL, COBOL, BASIC V2 | 6 | [languages/LANGUAGES](languages/LANGUAGES.md#benchmarks) |
| 306 | Benchmarks | C128 mode, FORTH128, FORTRAN128, CBASIC128, SNOBOL128, APL128, COBOL128, BASIC 7 | 6 | [languages/LANGUAGES](languages/LANGUAGES.md#benchmarks) |
| 307 | Programs in several files | Language, The main file says | 7 | [languages/LANGUAGES](languages/LANGUAGES.md#programs-in-several-files) |
| 308 | To decide | Proposed | 4 | [PANELS](PANELS.md#to-decide) |
| 309 | The head | Line, What for | 3 | [C128](C128.md#the-head) |
| 310 | Bank 1: the split | Bank 1, What | 3 | [C128](C128.md#bank-1-the-split) |
| 311 | Keys | Keys, What | 39 | [VI128](VI128.md#keys) |
| 312 | Patterns | Size, Has | 3 | [VI128](VI128.md#patterns) |
| 313 | What the network gives | Fact | 7 | [WWW64](WWW64.md#what-the-network-gives) |
| 314 | The protocol | The C64 sends, Contents, The proxy answers | 10 | [WWW64](WWW64.md#the-protocol) |
| 315 | The encoding of a screen | Byte, Then, Means | 16 | [WWW64](WWW64.md#the-encoding-of-a-screen) |
| 316 | Compression | A 38 × 22 screen of text, Bytes, Over the registers at 36,950 a second, At a tenth of that | 3 | [WWW64](WWW64.md#compression) |
| 317 | Drawing | Work, Cycles (estimates), At 1 MHz, PAL | 5 | [WWW64](WWW64.md#drawing) |
| 318 | Memory | Where, What (guesses) | 6 | [WWW64](WWW64.md#memory) |
| 319 | Links and forms | Key, Does | 9 | [WWW64](WWW64.md#links-and-forms) |
| 320 | Three views of a page | View, What, Key, Step | 3 | [WWW64](WWW64.md#three-views-of-a-page) |
| 321 | What run64 gets from it | Piece, Now, Who else, [NEEDS.md](NEEDS.md), Step | 9 | [WWW64](WWW64.md#what-run64-gets-from-it) |
| 322 | In order | Step, What, Size (guesses) | 7 | [WWW64](WWW64.md#in-order) |
| 323 | NETSPEED | Test, At 1 MHz, B/s, At the turbo, B/s | 7 | [WWW64](WWW64.md#netspeed) |
| 324 | Decisions to take | Question, Recommended | 10 | [WWW64](WWW64.md#decisions-to-take) |
| 325 | Waiting for a decision | Question, Proposal, Where | 11 | [UNSETTLED](UNSETTLED.md#waiting-for-a-decision) |
| 326 | Chosen while building, to confirm | Choice, Made, Where | 4 | [UNSETTLED](UNSETTLED.md#chosen-while-building-to-confirm) |
| 327 | Where partitions live | Drive, Partitions, Directories, Names, Free blocks | 4 | [PARTITIONS](PARTITIONS.md#where-partitions-live) |
| 328 | Who reads a directory today | Program, Reads, Kept in memory, State per entry, where, UI, Code | 10 | [DIRLIST](DIRLIST.md#who-reads-a-directory-today) |
| 329 | Measured (VICE 3.8, PAL, virtual-device traps, 2026-12-18) | Way, Bytes, Cycles, Time | 4 | [DIRLIST](DIRLIST.md#measured-vice-38-pal-virtual-device-traps-2026-12-18) |
| 330 | Measured (VICE 3.8, PAL, virtual-device traps, 2026-12-18) | In memory, the same 98 entries, Bytes | 4 | [DIRLIST](DIRLIST.md#measured-vice-38-pal-virtual-device-traps-2026-12-18) |
| 331 | The format: the listing as LOAD"$" gives it | Byte, Bit, Name, What, Set by | 8 | [DIRLIST](DIRLIST.md#the-format-the-listing-as-load-gives-it) |
| 332 | The format: the listing as LOAD"$" gives it | Where, Free bits, Cost | 5 | [DIRLIST](DIRLIST.md#the-format-the-listing-as-load-gives-it) |
| 333 | The module: `common/dirlist.inc` | Routine, What, Bytes (estimate) | 8 | [DIRLIST](DIRLIST.md#the-module-commondirlistinc) |
| 334 | The list view: `common/listview.inc` | Input, Does | 10 | [DIRLIST](DIRLIST.md#the-list-view-commonlistviewinc) |
| 335 | Each program on it | Program, Uses, Room for `DL_BUF, Gains, Bytes | 7 | [DIRLIST](DIRLIST.md#each-program-on-it) |
| 336 | The order of work | Step, What, Risk | 5 | [DIRLIST](DIRLIST.md#the-order-of-work) |
| 337 | What the first run64 has | Part, Where, What it is | 18 | [FROM-RUN64](FROM-RUN64.md#what-the-first-run64-has) |
| 338 | Its third-party programs, and ours | There, What it is, Ours | 14 | [FROM-RUN64](FROM-RUN64.md#its-third-party-programs-and-ours) |
| 339 | What to bring, and how | Part, Proposal, Why | 10 | [FROM-RUN64](FROM-RUN64.md#what-to-bring-and-how) |
| 340 | BUILD: the Makefile and the disks' manifests | Manifest, Image, On the Ultimate | 3 | [BUILD](BUILD.md#build-the-makefile-and-the-disks-manifests) |
| 341 | Options | Option, What, Standard | 12 | [BUILD](BUILD.md#options) |
| 342 | The budget: a frame | PAL, NTSC | 4 | [SPEED](SPEED.md#the-budget-a-frame) |
| 343 | The CPU and memory | Operation, Cost | 7 | [SPEED](SPEED.md#the-cpu-and-memory) |
| 344 | The REU | Operation, Cost | 4 | [SPEED](SPEED.md#the-reu) |
| 345 | Loading a whole file (LOAD) | Drive, Stock KERNAL, JiffyDOS | 9 | [SPEED](SPEED.md#loading-a-whole-file-load) |
| 346 | The Ultimate's SD card: folders and disk images | From a folder, Out of a .d81 on the card, The 1581 (drive 8), to compare | 8 | [SPEED](SPEED.md#the-ultimates-sd-card-folders-and-disk-images) |
| 347 | Reading a file a byte at a time (OPEN, CHKIN, CHRIN): SEQ, USR, any file | Question | 4 | [SPEED](SPEED.md#reading-a-file-a-byte-at-a-time-open-chkin-chrin-seq-usr-any-file) |
| 348 | JiffyDOS byte by byte: why so slow? | LOAD, READ PRG (CHRIN), READ SEQ, READ USR, WRITE SEQ, WRITE USR, SAVE | 5 | [SPEED](SPEED.md#jiffydos-byte-by-byte-why-so-slow) |
| 349 | Saving and writing | Operation | 5 | [SPEED](SPEED.md#saving-and-writing) |
| 350 | Directories | Operation | 6 | [SPEED](SPEED.md#directories) |
| 351 | VICE | Test (16 KB), (a) true drive emulation, 1541, (a) the same, 1581, (b) virtual device traps (`+drive8truedrive -virtualdev8`), a .d64, (c) the filesystem device on the serial bus (`-drive8type 0 -iecdevice8 -device8 1 -fs8 DIR`) | 9 | [SPEED](SPEED.md#vice) |
| 352 | Finding a place in a file (seeking) | Drive | 5 | [SPEED](SPEED.md#finding-a-place-in-a-file-seeking) |
| 353 | Patching in place | Drive, Block access (`#`, U1, B-P, U2), FIND OPEN ($18/$19) | 7 | [SPEED](SPEED.md#patching-in-place) |
| 354 | Patching in place | true drive 1541, true drive 1581, virtual drive (traps), .d64 / .d81, U64, 1541 JiffyDOS, U64, 1581 JiffyDOS, U64, sd2iec | 4 | [SPEED](SPEED.md#patching-in-place) |
| 355 | Opening a file |  | 4 | [SPEED](SPEED.md#opening-a-file) |
| 356 | It does not answer | What you see, What it is, What to do | 4 | [U64](U64.md#it-does-not-answer) |
| 357 | It is probably not a crash | What you see, What it is, What to do | 5 | [VICE](VICE.md#it-is-probably-not-a-crash) |
| 358 | Fast or exact drives | Options, For | 2 | [VICE](VICE.md#fast-or-exact-drives) |
| 359 | The programs | Program, Bytes, Blocks, What | 20 | [SIZES](SIZES.md#the-programs) |
| 360 | What the shells and the core are made of | File, UBENCH, BENCH, MB64, AMON, IMON, XDOS64 | 43 | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of) |
| 361 | Minibench's build options | Build, ROMFONT, SMALL, ULT_BUILTIN, Bytes, Blocks, Code + data, Font, BSS | 4 | [SIZES](SIZES.md#minibenchs-build-options) |
| 362 | Modules | Module, Bytes, Where it runs, In | 11 | [SIZES](SIZES.md#modules) |
| 363 | Modules | Routine, Bytes, For, What it does | 40 | [SIZES](SIZES.md#modules) |
| 364 | Modules | Routine, Bytes, For, What it does | 85 | [SIZES](SIZES.md#modules) |
| 365 | The programs | Program, Area, Left, Could move or be freed | 25 | [ROOM](ROOM.md#the-programs) |
| 366 | The shared areas | Area, Size, Left, Who, and when | 11 | [ROOM](ROOM.md#the-shared-areas) |
| 367 | The five tightest, and the cheapest win | Where, Left, Cheapest win, About | 4 | [ROOM](ROOM.md#the-five-tightest-and-the-cheapest-win) |
| 368 | Lines in memory, and our own LNKPRG | Routine, What | 5 | [INTERNALS](INTERNALS.md#lines-in-memory-and-our-own-lnkprg) |
| 369 | Lines in memory, and our own LNKPRG | Where, When | 3 | [INTERNALS](INTERNALS.md#lines-in-memory-and-our-own-lnkprg) |
| 370 | The undocumented routines used | Name, Address, For, Reads, Writes, Used by | 65 | [ROM](ROM.md#the-undocumented-routines-used) |
| 371 | By unit | Unit, Addresses, Bytes, What it does, Its RAM, Our entry points | 29 | [ROM](ROM.md#by-unit) |
| 372 | By program | Program, Routines, Zero page and low RAM | 52 | [ROM](ROM.md#by-program) |
| 373 | Decisions (the user, 2026-12-19: "Take both") | Question, Decided | 14 | [languages/ALJABR64](languages/ALJABR64.md#decisions-the-user-2026-12-19-take-both) |
| 374 | In order | Step, What, Size | 5 | [languages/ALJABR64](languages/ALJABR64.md#in-order) |
| 375 | The flavour | Turbo Assembler, ca65, MASM64 | 11 | [languages/ASSEMBLER](languages/ASSEMBLER.md#the-flavour) |
| 376 | Steps | Step, What | 5 | [languages/ASSEMBLER](languages/ASSEMBLER.md#steps) |
| 377 | Decided (the user, 2026-12-27) |  | 4 | [languages/ASSEMBLER](languages/ASSEMBLER.md#decided-the-user-2026-12-27) |
| 378 | The screen | Sinclair, What, C64 BASIC V2, FORTRAN, COBOL, APL, FORTH | 18 | [languages/BASICWORDS](languages/BASICWORDS.md#the-screen) |
| 379 | Keys, sound, time | Sinclair, What, C64 BASIC V2, FORTRAN, COBOL, APL, FORTH | 10 | [languages/BASICWORDS](languages/BASICWORDS.md#keys-sound-time) |
| 380 | Memory and the machine | Sinclair, What, C64 BASIC V2, FORTRAN, COBOL, APL, FORTH | 4 | [languages/BASICWORDS](languages/BASICWORDS.md#memory-and-the-machine) |
| 381 | Tried: the speed | BASIC, as designed, with the two below, times as fast | 8 | [languages/CBASIC](languages/CBASIC.md#tried-the-speed) |
| 382 | Tried: the speed | BASIC, CBASIC, times as fast | 3 | [languages/CBASIC](languages/CBASIC.md#tried-the-speed) |
| 383 | Directives | Directive, Here | 7 | [languages/CBASIC](languages/CBASIC.md#directives) |
| 384 | The BASIC ROM | For, Routines, In rom.inc | 5 | [languages/CBASIC](languages/CBASIC.md#the-basic-rom) |
| 385 | Our own extras | Now, with POKE and PEEK, Proposed | 6 | [languages/CBASIC](languages/CBASIC.md#our-own-extras) |
| 386 | Steps | Step, What, Shown by | 7 | [languages/CBASIC](languages/CBASIC.md#steps) |
| 387 | CBASIC for BASIC 7, the C128 | BASIC 7, CBASIC128, times as fast | 7 | [languages/CBASIC](languages/CBASIC.md#cbasic-for-basic-7-the-c128) |
| 388 | CBASIC for BASIC 7, the C128 | BASIC 7, CBASIC128, times as fast | 5 | [languages/CBASIC](languages/CBASIC.md#cbasic-for-basic-7-the-c128) |
| 389 | CBASIC for BASIC 7, the C128 | BASIC 7, CBASIC128 | 4 | [languages/CBASIC](languages/CBASIC.md#cbasic-for-basic-7-the-c128) |
| 390 | What BASIC 7's own programs need | Words, What it takes | 5 | [languages/CBASIC](languages/CBASIC.md#what-basic-7s-own-programs-need) |
| 391 | What BASIC 7's own programs need | Step, What, Shown by | 4 | [languages/CBASIC](languages/CBASIC.md#what-basic-7s-own-programs-need) |
| 392 | The bitmap (step D) | The program, Its line, Made for | 2 | [languages/CBASIC](languages/CBASIC.md#the-bitmap-step-d) |
| 393 | To decide | Question, Proposed | 3 | [languages/CBASIC](languages/CBASIC.md#to-decide) |
| 394 | What goes wrong in assembler | An example, What would have stopped it | 6 | [languages/CLAY64](languages/CLAY64.md#what-goes-wrong-in-assembler) |
| 395 | Libraries (proposed, not built) | Library, Who has it now, who would use it | 3 | [languages/CLAY64](languages/CLAY64.md#libraries-proposed-not-built) |
| 396 | Three ways to make a routine | For, Size, speed (guesses, hand-made assembler = 1) | 3 | [languages/CLAY64](languages/CLAY64.md#three-ways-to-make-a-routine) |
| 397 | The trial | By hand, CLAY64, Instructions run | 3 | [languages/CLAY64](languages/CLAY64.md#the-trial) |
| 398 | In order | Step, What, Decides | 3 | [languages/CLAY64](languages/CLAY64.md#in-order) |
| 399 | Decided | Question | 4 | [languages/CLAY64](languages/CLAY64.md#decided) |
| 400 | The user interface: as the other languages | At `OK, Does | 10 | [languages/FORTH](languages/FORTH.md#the-user-interface-as-the-other-languages) |
| 401 | Our words | Kind, Words | 7 | [languages/FORTH](languages/FORTH.md#our-words) |
| 402 | In order | Step, What, Size | 7 | [languages/FORTH](languages/FORTH.md#in-order) |
| 403 | Compiled files: INCLUDE once, then LOAD (designed, for after 0.86) | Checked, Because | 4 | [languages/FORTH](languages/FORTH.md#compiled-files-include-once-then-load-designed-for-after-086) |
| 404 | Display lists: RASTER.FTH (designed, for after 0.86) | Word, Does | 9 | [languages/FORTH](languages/FORTH.md#display-lists-rasterfth-designed-for-after-086) |
| 405 | Display lists: RASTER.FTH (designed, for after 0.86) | Way, What puts the screen back | 3 | [languages/FORTH](languages/FORTH.md#display-lists-rasterfth-designed-for-after-086) |
| 406 | Decisions (the user, 2026-12-19: "yes, take forth recommendations.") | Question, Decided | 11 | [languages/FORTH](languages/FORTH.md#decisions-the-user-2026-12-19-yes-take-forth-recommendations) |
| 407 | How | Memory, What | 5 | [languages/FORTRAN](languages/FORTRAN.md#how) |
| 408 | How | 1000 times `S = S + X*1.5 - X/3, Jiffies (PAL, VICE) | 2 | [languages/FORTRAN](languages/FORTRAN.md#how) |
| 409 | Still to do | Step, What | 2 | [languages/FORTRAN](languages/FORTRAN.md#still-to-do) |
| 410 | Tables of names |  | 4 | [languages/NAMES](languages/NAMES.md#tables-of-names) |
| 411 | The format, version 1 | Bytes | 6 | [languages/NAMES](languages/NAMES.md#the-format-version-1) |
| 412 | The format, version 1 | Kind | 8 | [languages/NAMES](languages/NAMES.md#the-format-version-1) |
| 413 | How it works | C64 (as built, step 1) | 3 | [languages/PROLOG](languages/PROLOG.md#how-it-works) |
| 414 | Decisions (the user, 2026-12-28: "then start on prolog step 1", the choices as recommended) | Question, Decided | 9 | [languages/PROLOG](languages/PROLOG.md#decisions-the-user-2026-12-28-then-start-on-prolog-step-1-the-choices-as-recommended) |
| 415 | In order | Step, What, Size | 4 | [languages/PROLOG](languages/PROLOG.md#in-order) |
| 416 | Files: INPUT and OUTPUT | Call, Does | 5 | [languages/SNOBOL](languages/SNOBOL.md#files-input-and-output) |
| 417 | Decisions (the user, 2026-12-19: "Take both") | Question, Decided | 12 | [languages/SNOBOL](languages/SNOBOL.md#decisions-the-user-2026-12-19-take-both) |
| 418 | In order | Step, What, Size | 5 | [languages/SNOBOL](languages/SNOBOL.md#in-order) |
| 419 | 1. dBase II and III | Kind, Commands | 10 | [languages/XBASE](languages/XBASE.md#1-dbase-ii-and-iii) |
| 420 | The files | dBase II `.DBF, dBase III `.DBF | 6 | [languages/XBASE](languages/XBASE.md#the-files) |
| 421 | The files | dBase II (CP/M), dBase III | 5 | [languages/XBASE](languages/XBASE.md#the-files) |
| 422 | What is worth it | run64 xBase, why | 7 | [languages/XBASE](languages/XBASE.md#what-is-worth-it) |
| 423 | One reader and writer, in the runtime | Call, Does | 7 | [languages/XBASE](languages/XBASE.md#one-reader-and-writer-in-the-runtime) |
| 424 | Bench and the other programs | From, How | 4 | [languages/XBASE](languages/XBASE.md#bench-and-the-other-programs) |
| 425 | In order | Step, What, Size | 5 | [languages/XBASE](languages/XBASE.md#in-order) |
| 426 | Open questions | Question, Recommended | 5 | [languages/XBASE](languages/XBASE.md#open-questions) |
| 427 | Starting and leaving | From, How | 3 | [languages/manuals/ALJABR64](languages/manuals/ALJABR64.md#starting-and-leaving) |
| 428 | Starting and leaving | To leave | 3 | [languages/manuals/ALJABR64](languages/manuals/ALJABR64.md#starting-and-leaving) |
| 429 | The commands | Key, Button, What it does, It is the same as | 10 | [languages/manuals/ALJABR64](languages/manuals/ALJABR64.md#the-commands) |
| 430 | Moving and removing | Key, What it does | 7 | [languages/manuals/ALJABR64](languages/manuals/ALJABR64.md#moving-and-removing) |
| 431 | Typing a line | Key, What it does | 5 | [languages/manuals/ALJABR64](languages/manuals/ALJABR64.md#typing-a-line) |
| 432 | The worksheet's files | Key, Button, What it does | 4 | [languages/manuals/ALJABR64](languages/manuals/ALJABR64.md#the-worksheets-files) |
| 433 | The worksheet's messages | Message, Means | 8 | [languages/manuals/ALJABR64](languages/manuals/ALJABR64.md#the-worksheets-messages) |
| 434 | Commands at the prompt | Command, What it does | 4 | [languages/manuals/ALJABR64](languages/manuals/ALJABR64.md#commands-at-the-prompt) |
| 435 | Keys at the prompt | Key, What it does | 7 | [languages/manuals/ALJABR64](languages/manuals/ALJABR64.md#keys-at-the-prompt) |
| 436 | The results before: % and \# |  | 3 | [languages/manuals/ALJABR64](languages/manuals/ALJABR64.md#the-results-before--and-) |
| 437 | Signs | Sign, Meaning, Example | 8 | [languages/manuals/ALJABR64](languages/manuals/ALJABR64.md#signs) |
| 438 | free, integer, number | Function, True when | 3 | [languages/manuals/ALJABR64](languages/manuals/ALJABR64.md#free-integer-number) |
| 439 | hold, distrib, rewrite, ratio | Function, Gives | 4 | [languages/manuals/ALJABR64](languages/manuals/ALJABR64.md#hold-distrib-rewrite-ratio) |
| 440 | Patterns | On the left, Fits | 7 | [languages/manuals/ALJABR64](languages/manuals/ALJABR64.md#patterns) |
| 441 | Time and memory: time, gc |  | 2 | [languages/manuals/ALJABR64](languages/manuals/ALJABR64.md#time-and-memory-time-gc) |
| 442 | Error messages | Message, Means | 15 | [languages/manuals/ALJABR64](languages/manuals/ALJABR64.md#error-messages) |
| 443 | Limits |  | 11 | [languages/manuals/ALJABR64](languages/manuals/ALJABR64.md#limits) |
| 444 | The table of symbols | Symbol, Name, Key, One value: `f B, Two values: `A f B | 33 | [languages/manuals/APL](languages/manuals/APL.md#the-table-of-symbols) |
| 445 | The operators in short | Written, Name, Keys, What it does | 4 | [languages/manuals/APL](languages/manuals/APL.md#the-operators-in-short) |
| 446 | The other signs | Sign, Name, Key, What it is for | 15 | [languages/manuals/APL](languages/manuals/APL.md#the-other-signs) |
| 447 | Asking and showing | Written, What it does | 3 | [languages/manuals/APL](languages/manuals/APL.md#asking-and-showing) |
| 448 | The screen | Name, What it does | 10 | [languages/manuals/APL](languages/manuals/APL.md#the-screen) |
| 449 | Sound | Name, What it does | 4 | [languages/manuals/APL](languages/manuals/APL.md#sound) |
| 450 | Keys and joystick | Name, Gives | 3 | [languages/manuals/APL](languages/manuals/APL.md#keys-and-joystick) |
| 451 | Time | Name, What it does | 4 | [languages/manuals/APL](languages/manuals/APL.md#time) |
| 452 | Files and the drive | Name, What it does | 6 | [languages/manuals/APL](languages/manuals/APL.md#files-and-the-drive) |
| 453 | The machine | Name, What it does | 4 | [languages/manuals/APL](languages/manuals/APL.md#the-machine) |
| 454 | The ) commands | Command, What it does | 14 | [languages/manuals/APL](languages/manuals/APL.md#the--commands) |
| 455 | Typing and editing | Key, What it does | 14 | [languages/manuals/APL](languages/manuals/APL.md#typing-and-editing) |
| 456 | Error messages | Message, Means | 9 | [languages/manuals/APL](languages/manuals/APL.md#error-messages) |
| 457 | Error messages | Message, Means | 10 | [languages/manuals/APL](languages/manuals/APL.md#error-messages) |
| 458 | Limits | C64, C128 | 10 | [languages/manuals/APL](languages/manuals/APL.md#limits) |
| 459 | Numbers and texts | Name, Holds, Before it is set | 3 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#numbers-and-texts) |
| 460 | Arithmetic | Sign, Meaning, Example | 4 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#arithmetic) |
| 461 | Comparing | Sign, Meaning | 4 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#comparing) |
| 462 | PRINT | Between values | 4 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#print) |
| 463 | Colours and the cursor | CHR$, Does, CHR$, Does | 5 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#colours-and-the-cursor) |
| 464 | Colours and the cursor | Colour, CHR$, Number, Colour, CHR$, Number | 8 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#colours-and-the-cursor) |
| 465 | Functions for numbers | Function, Gives | 11 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#functions-for-numbers) |
| 466 | Functions for texts | Function, Gives | 9 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#functions-for-texts) |
| 467 | Time and the rest | Function, Gives | 5 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#time-and-the-rest) |
| 468 | POKE and PEEK | Address | 8 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#poke-and-peek) |
| 469 | LOAD | In a program | 2 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#load) |
| 470 | OPEN and CLOSE | Order | 4 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#open-and-close) |
| 471 | The editor |  | 9 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#the-editor) |
| 472 | Larger programs | RUN, MAKE | 3 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#larger-programs) |
| 473 | Other statements | Statement | 7 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#other-statements) |
| 474 | Functions of BASIC 7 | Function, Gives | 14 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#functions-of-basic-7) |
| 475 | PRINT USING | In the form | 7 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#print-using) |
| 476 | Colours and windows | Statement | 4 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#colours-and-windows) |
| 477 | Sprites | Statement or function | 9 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#sprites) |
| 478 | Sound | Statement | 6 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#sound) |
| 479 | Drawing | Statement | 10 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#drawing) |
| 480 | Disk commands | Statement | 14 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#disk-commands) |
| 481 | Memory expansion | Statement | 3 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#memory-expansion) |
| 482 | Error messages | Message, Means | 10 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#error-messages) |
| 483 | Error messages | Message, Means | 15 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#error-messages) |
| 484 | Error messages | Message, Means | 3 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#error-messages) |
| 485 | Limits | C64, C128 | 12 | [languages/manuals/CBASIC](languages/manuals/CBASIC.md#limits) |
| 486 | The four divisions | Division, What is in it | 4 | [languages/manuals/COBOL](languages/manuals/COBOL.md#the-four-divisions) |
| 487 | PICTURE | Sign, Means | 8 | [languages/manuals/COBOL](languages/manuals/COBOL.md#picture) |
| 488 | MOVE | From, To a number, To a text | 4 | [languages/manuals/COBOL](languages/manuals/COBOL.md#move) |
| 489 | COMPUTE | Sign, Meaning | 3 | [languages/manuals/COBOL](languages/manuals/COBOL.md#compute) |
| 490 | Conditions | Sign, Words | 7 | [languages/manuals/COBOL](languages/manuals/COBOL.md#conditions) |
| 491 | PERFORM | Form, Runs it | 5 | [languages/manuals/COBOL](languages/manuals/COBOL.md#perform) |
| 492 | AT and WITH | Key, Does | 5 | [languages/manuals/COBOL](languages/manuals/COBOL.md#at-and-with) |
| 493 | AT and WITH | Word, Does | 6 | [languages/manuals/COBOL](languages/manuals/COBOL.md#at-and-with) |
| 494 | OPEN | Statement, What | 4 | [languages/manuals/COBOL](languages/manuals/COBOL.md#open) |
| 495 | FILE STATUS | Status, Means | 6 | [languages/manuals/COBOL](languages/manuals/COBOL.md#file-status) |
| 496 | The screen | Call, Does | 11 | [languages/manuals/COBOL](languages/manuals/COBOL.md#the-screen) |
| 497 | Sound | Call, Does | 4 | [languages/manuals/COBOL](languages/manuals/COBOL.md#sound) |
| 498 | Keys, time, chance | Call, Does | 7 | [languages/manuals/COBOL](languages/manuals/COBOL.md#keys-time-chance) |
| 499 | Memory | Call, Does | 4 | [languages/manuals/COBOL](languages/manuals/COBOL.md#memory) |
| 500 | The disk | Call, Does | 3 | [languages/manuals/COBOL](languages/manuals/COBOL.md#the-disk) |
| 501 | Error messages | Message, Means | 21 | [languages/manuals/COBOL](languages/manuals/COBOL.md#error-messages) |
| 502 | Limits |  | 14 | [languages/manuals/COBOL](languages/manuals/COBOL.md#limits) |
| 503 | Limits | C64, C64 with REU and xdos64, C128 | 3 | [languages/manuals/COBOL](languages/manuals/COBOL.md#limits) |
| 504 | Starting | From, How | 4 | [languages/manuals/EDITOR](languages/manuals/EDITOR.md#starting) |
| 505 | Commands | Command, What it does | 13 | [languages/manuals/EDITOR](languages/manuals/EDITOR.md#commands) |
| 506 | Keys | Key, What it does | 19 | [languages/manuals/EDITOR](languages/manuals/EDITOR.md#keys) |
| 507 | Numbers | Written, Means | 5 | [languages/manuals/FORTH](languages/manuals/FORTH.md#numbers) |
| 508 | Remarks | Word, Stack, Meaning | 2 | [languages/manuals/FORTH](languages/manuals/FORTH.md#remarks) |
| 509 | Moving things on the stack | Word, Stack, Meaning | 16 | [languages/manuals/FORTH](languages/manuals/FORTH.md#moving-things-on-the-stack) |
| 510 | Moving things on the stack | Word, Stack, Meaning | 3 | [languages/manuals/FORTH](languages/manuals/FORTH.md#moving-things-on-the-stack) |
| 511 | Arithmetic | Word, Stack, Meaning | 14 | [languages/manuals/FORTH](languages/manuals/FORTH.md#arithmetic) |
| 512 | Large in-between results | Word, Stack, Meaning | 8 | [languages/manuals/FORTH](languages/manuals/FORTH.md#large-in-between-results) |
| 513 | Bits | Word, Stack, Meaning | 6 | [languages/manuals/FORTH](languages/manuals/FORTH.md#bits) |
| 514 | Comparing | Word, Stack, Meaning | 12 | [languages/manuals/FORTH](languages/manuals/FORTH.md#comparing) |
| 515 | Deciding | Word, Stack, Meaning | 3 | [languages/manuals/FORTH](languages/manuals/FORTH.md#deciding) |
| 516 | Counted loops | Word, Stack, Meaning | 8 | [languages/manuals/FORTH](languages/manuals/FORTH.md#counted-loops) |
| 517 | Other loops | Word, Stack, Meaning | 5 | [languages/manuals/FORTH](languages/manuals/FORTH.md#other-loops) |
| 518 | Leaving a word | Word, Stack, Meaning | 8 | [languages/manuals/FORTH](languages/manuals/FORTH.md#leaving-a-word) |
| 519 | Making words | Word, Stack, Meaning | 9 | [languages/manuals/FORTH](languages/manuals/FORTH.md#making-words) |
| 520 | Variables, constants, values | Word, Stack, Meaning | 7 | [languages/manuals/FORTH](languages/manuals/FORTH.md#variables-constants-values) |
| 521 | Memory | Word, Stack, Meaning | 13 | [languages/manuals/FORTH](languages/manuals/FORTH.md#memory) |
| 522 | Words that make words | Word, Stack, Meaning | 3 | [languages/manuals/FORTH](languages/manuals/FORTH.md#words-that-make-words) |
| 523 | Printing | Word, Stack, Meaning | 11 | [languages/manuals/FORTH](languages/manuals/FORTH.md#printing) |
| 524 | Texts | Word, Stack, Meaning | 6 | [languages/manuals/FORTH](languages/manuals/FORTH.md#texts) |
| 525 | Number bases | Word, Stack, Meaning | 3 | [languages/manuals/FORTH](languages/manuals/FORTH.md#number-bases) |
| 526 | Keys and typed lines | Word, Stack, Meaning | 7 | [languages/manuals/FORTH](languages/manuals/FORTH.md#keys-and-typed-lines) |
| 527 | Joystick and mouse | Word, Stack, Meaning | 2 | [languages/manuals/FORTH](languages/manuals/FORTH.md#joystick-and-mouse) |
| 528 | The screen | Word, Stack, Meaning | 12 | [languages/manuals/FORTH](languages/manuals/FORTH.md#the-screen) |
| 529 | Sound | Word, Stack, Meaning | 8 | [languages/manuals/FORTH](languages/manuals/FORTH.md#sound) |
| 530 | Time, chance and the machine | Word, Stack, Meaning | 9 | [languages/manuals/FORTH](languages/manuals/FORTH.md#time-chance-and-the-machine) |
| 531 | Files | Word, Stack, Meaning | 12 | [languages/manuals/FORTH](languages/manuals/FORTH.md#files) |
| 532 | The editor's words | Word, Stack, Meaning | 11 | [languages/manuals/FORTH](languages/manuals/FORTH.md#the-editors-words) |
| 533 | Looking around | Word, Stack, Meaning | 4 | [languages/manuals/FORTH](languages/manuals/FORTH.md#looking-around) |
| 534 | Keys | Key, What it types | 10 | [languages/manuals/FORTH](languages/manuals/FORTH.md#keys) |
| 535 | Starting and leaving | Word, Stack, Meaning | 1 | [languages/manuals/FORTH](languages/manuals/FORTH.md#starting-and-leaving) |
| 536 | Programs that run by themselves | Word, Stack, Meaning | 3 | [languages/manuals/FORTH](languages/manuals/FORTH.md#programs-that-run-by-themselves) |
| 537 | Error messages | Message, Means | 23 | [languages/manuals/FORTH](languages/manuals/FORTH.md#error-messages) |
| 538 | Limits | C64, C128 | 8 | [languages/manuals/FORTH](languages/manuals/FORTH.md#limits) |
| 539 | LOGO: all its words | Word, Example, What it does | 57 | [languages/manuals/FORTH](languages/manuals/FORTH.md#logo-all-its-words) |
| 540 | LOGO: the editor | Key, What it does | 10 | [languages/manuals/FORTH](languages/manuals/FORTH.md#logo-the-editor) |
| 541 | LOGO: messages | Message, Means | 18 | [languages/manuals/FORTH](languages/manuals/FORTH.md#logo-messages) |
| 542 | The programs on the disk | For, Programs | 4 | [languages/manuals/FORTH](languages/manuals/FORTH.md#the-programs-on-the-disk) |
| 543 | Index of all words |  | 26 | [languages/manuals/FORTH](languages/manuals/FORTH.md#index-of-all-words) |
| 544 | Kinds of values | Kind, Values, Written | 5 | [languages/manuals/FORTRAN](languages/manuals/FORTRAN.md#kinds-of-values) |
| 545 | Arithmetic | Sign, Meaning, Example | 3 | [languages/manuals/FORTRAN](languages/manuals/FORTRAN.md#arithmetic) |
| 546 | Comparing | New, Old, True when | 6 | [languages/manuals/FORTRAN](languages/manuals/FORTRAN.md#comparing) |
| 547 | FORMAT | Item, What it prints | 10 | [languages/manuals/FORTRAN](languages/manuals/FORTRAN.md#format) |
| 548 | OPEN | STATUS=, What | 3 | [languages/manuals/FORTRAN](languages/manuals/FORTRAN.md#open) |
| 549 | Numbers | Function, Gives | 4 | [languages/manuals/FORTRAN](languages/manuals/FORTRAN.md#numbers) |
| 550 | Functions for REAL | Function, Gives | 11 | [languages/manuals/FORTRAN](languages/manuals/FORTRAN.md#functions-for-real) |
| 551 | Functions for COMPLEX | Function, Gives | 5 | [languages/manuals/FORTRAN](languages/manuals/FORTRAN.md#functions-for-complex) |
| 552 | Functions for the machine | Function, Gives | 15 | [languages/manuals/FORTRAN](languages/manuals/FORTRAN.md#functions-for-the-machine) |
| 553 | The screen | Call, Does | 8 | [languages/manuals/FORTRAN](languages/manuals/FORTRAN.md#the-screen) |
| 554 | Sound | Call, Does | 6 | [languages/manuals/FORTRAN](languages/manuals/FORTRAN.md#sound) |
| 555 | The rest | Call, Does | 5 | [languages/manuals/FORTRAN](languages/manuals/FORTRAN.md#the-rest) |
| 556 | Error messages | Message, Means | 20 | [languages/manuals/FORTRAN](languages/manuals/FORTRAN.md#error-messages) |
| 557 | Error messages | Message, Means | 5 | [languages/manuals/FORTRAN](languages/manuals/FORTRAN.md#error-messages) |
| 558 | Limits | C64, C128 | 10 | [languages/manuals/FORTRAN](languages/manuals/FORTRAN.md#limits) |
| 559 | The registers | Register | 5 | [languages/manuals/MASM64](languages/manuals/MASM64.md#the-registers) |
| 560 | The flags | Flag, Is 1 when, Asked by | 7 | [languages/manuals/MASM64](languages/manuals/MASM64.md#the-flags) |
| 561 | Numbers in bits | You write | 4 | [languages/manuals/MASM64](languages/manuals/MASM64.md#numbers-in-bits) |
| 562 | Saying where: the addressing modes | Written, Name, The byte is, Bytes, Time | 13 | [languages/manuals/MASM64](languages/manuals/MASM64.md#saying-where-the-addressing-modes) |
| 563 | All the instructions, A to Z | Flags, Forms | 56 | [languages/manuals/MASM64](languages/manuals/MASM64.md#all-the-instructions-a-to-z) |
| 564 | Loading and storing |  | 2 | [languages/manuals/MASM64](languages/manuals/MASM64.md#loading-and-storing) |
| 565 | Counting |  | 2 | [languages/manuals/MASM64](languages/manuals/MASM64.md#counting) |
| 566 | Comparing | After `CMP, Branch | 4 | [languages/manuals/MASM64](languages/manuals/MASM64.md#comparing) |
| 567 | Jumping on a condition | Jumps if | 8 | [languages/manuals/MASM64](languages/manuals/MASM64.md#jumping-on-a-condition) |
| 568 | Jumps and subroutines |  | 4 | [languages/manuals/MASM64](languages/manuals/MASM64.md#jumps-and-subroutines) |
| 569 | Bits | A becomes, For | 4 | [languages/manuals/MASM64](languages/manuals/MASM64.md#bits) |
| 570 | Shifting |  | 3 | [languages/manuals/MASM64](languages/manuals/MASM64.md#shifting) |
| 571 | The stack |  | 2 | [languages/manuals/MASM64](languages/manuals/MASM64.md#the-stack) |
| 572 | Setting and clearing flags |  | 4 | [languages/manuals/MASM64](languages/manuals/MASM64.md#setting-and-clearing-flags) |
| 573 | Numbers and sums | First | 3 | [languages/manuals/MASM64](languages/manuals/MASM64.md#numbers-and-sums) |
| 574 | The C64's names | Routines of the KERNAL | 7 | [languages/manuals/MASM64](languages/manuals/MASM64.md#the-c64s-names) |
| 575 | The C64's names | Places | 11 | [languages/manuals/MASM64](languages/manuals/MASM64.md#the-c64s-names) |
| 576 | SYM |  | 4 | [languages/manuals/MASM64](languages/manuals/MASM64.md#sym) |
| 577 | Error messages | Names, Means | 11 | [languages/manuals/MASM64](languages/manuals/MASM64.md#error-messages) |
| 578 | Error messages | The line, Means | 12 | [languages/manuals/MASM64](languages/manuals/MASM64.md#error-messages) |
| 579 | Error messages | Numbers, Means | 6 | [languages/manuals/MASM64](languages/manuals/MASM64.md#error-messages) |
| 580 | Error messages | Files and memory, Means | 7 | [languages/manuals/MASM64](languages/manuals/MASM64.md#error-messages) |
| 581 | Where programs may be | C64 | 5 | [languages/manuals/MASM64](languages/manuals/MASM64.md#where-programs-may-be) |
| 582 | Limits | C64, C128 | 7 | [languages/manuals/MASM64](languages/manuals/MASM64.md#limits) |
| 583 | Questions | PROLOG says, Means | 4 | [languages/manuals/PROLOG](languages/manuals/PROLOG.md#questions) |
| 584 | Names | Written, Examples | 4 | [languages/manuals/PROLOG](languages/manuals/PROLOG.md#names) |
| 585 | Matching and comparing values | Goal, True when | 4 | [languages/manuals/PROLOG](languages/manuals/PROLOG.md#matching-and-comparing-values) |
| 586 | Sums | Sign, Meaning, Example | 4 | [languages/manuals/PROLOG](languages/manuals/PROLOG.md#sums) |
| 587 | Comparing numbers | Goal, True when | 4 | [languages/manuals/PROLOG](languages/manuals/PROLOG.md#comparing-numbers) |
| 588 | What a value is | Goal, True when X is | 4 | [languages/manuals/PROLOG](languages/manuals/PROLOG.md#what-a-value-is) |
| 589 | Writing | Goal, Does | 3 | [languages/manuals/PROLOG](languages/manuals/PROLOG.md#writing) |
| 590 | Control | Goal, Does | 4 | [languages/manuals/PROLOG](languages/manuals/PROLOG.md#control) |
| 591 | Signs between and before values | Strength, Signs, In a row | 9 | [languages/manuals/PROLOG](languages/manuals/PROLOG.md#signs-between-and-before-values) |
| 592 | Messages | Message, Means | 16 | [languages/manuals/PROLOG](languages/manuals/PROLOG.md#messages) |
| 593 | Limits |  | 8 | [languages/manuals/PROLOG](languages/manuals/PROLOG.md#limits) |
| 594 | Lines | First column, Means | 5 | [languages/manuals/SNOBOL](languages/manuals/SNOBOL.md#lines) |
| 595 | The statement | Written, Does | 6 | [languages/manuals/SNOBOL](languages/manuals/SNOBOL.md#the-statement) |
| 596 | Going on elsewhere | Written, Goes on at | 8 | [languages/manuals/SNOBOL](languages/manuals/SNOBOL.md#going-on-elsewhere) |
| 597 | Arrays | Written, Makes | 3 | [languages/manuals/SNOBOL](languages/manuals/SNOBOL.md#arrays) |
| 598 | Kinds of values | DATATYPE(X) | 7 | [languages/manuals/SNOBOL](languages/manuals/SNOBOL.md#kinds-of-values) |
| 599 | Operators | Operator, Means, Example | 7 | [languages/manuals/SNOBOL](languages/manuals/SNOBOL.md#operators) |
| 600 | Operators | Sign, Means | 5 | [languages/manuals/SNOBOL](languages/manuals/SNOBOL.md#operators) |
| 601 | Keeping what was found | Written, Means | 3 | [languages/manuals/SNOBOL](languages/manuals/SNOBOL.md#keeping-what-was-found) |
| 602 | Pattern functions | Pattern, Matches | 11 | [languages/manuals/SNOBOL](languages/manuals/SNOBOL.md#pattern-functions) |
| 603 | Pattern variables | Pattern, Matches | 7 | [languages/manuals/SNOBOL](languages/manuals/SNOBOL.md#pattern-variables) |
| 604 | Functions for texts | Function, Gives | 10 | [languages/manuals/SNOBOL](languages/manuals/SNOBOL.md#functions-for-texts) |
| 605 | Tests | Test, True when | 10 | [languages/manuals/SNOBOL](languages/manuals/SNOBOL.md#tests) |
| 606 | Other functions | Function, Gives | 8 | [languages/manuals/SNOBOL](languages/manuals/SNOBOL.md#other-functions) |
| 607 | Text as program | Written, Does | 2 | [languages/manuals/SNOBOL](languages/manuals/SNOBOL.md#text-as-program) |
| 608 | Printing, asking, files | Written, Does | 8 | [languages/manuals/SNOBOL](languages/manuals/SNOBOL.md#printing-asking-files) |
| 609 | Keywords | Keyword, At the start, Means | 10 | [languages/manuals/SNOBOL](languages/manuals/SNOBOL.md#keywords) |
| 610 | Error messages | Message, Means | 12 | [languages/manuals/SNOBOL](languages/manuals/SNOBOL.md#error-messages) |
| 611 | Error messages | Message, Means | 23 | [languages/manuals/SNOBOL](languages/manuals/SNOBOL.md#error-messages) |
| 612 | Limits | C64, C128 | 8 | [languages/manuals/SNOBOL](languages/manuals/SNOBOL.md#limits) |
| 613 | The programs on the disk | For, Programs | 4 | [languages/manuals/SNOBOL](languages/manuals/SNOBOL.md#the-programs-on-the-disk) |
| 614 | Index |  | 9 | [languages/manuals/SNOBOL](languages/manuals/SNOBOL.md#index) |
| 615 | Starting and leaving | From, How | 4 | [languages/manuals/XBASE](languages/manuals/XBASE.md#starting-and-leaving) |
| 616 | The keys | Key, What it does | 13 | [languages/manuals/XBASE](languages/manuals/XBASE.md#the-keys) |
| 617 | CREATE | Type, For, Width | 4 | [languages/manuals/XBASE](languages/manuals/XBASE.md#create) |
| 618 | Which records: ALL, NEXT, RECORD, REST, FOR, WHILE | Word, Which records | 6 | [languages/manuals/XBASE](languages/manuals/XBASE.md#which-records-all-next-record-rest-for-while) |
| 619 | GO and SKIP | Command, Goes to | 5 | [languages/manuals/XBASE](languages/manuals/XBASE.md#go-and-skip) |
| 620 | APPEND and EDIT: the form | Key, What it does | 8 | [languages/manuals/XBASE](languages/manuals/XBASE.md#append-and-edit-the-form) |
| 621 | BROWSE | Key, What it does | 8 | [languages/manuals/XBASE](languages/manuals/XBASE.md#browse) |
| 622 | DELETE, RECALL, PACK, ZAP | Command, What it does | 4 | [languages/manuals/XBASE](languages/manuals/XBASE.md#delete-recall-pack-zap) |
| 623 | Signs | Sign, Meaning | 9 | [languages/manuals/XBASE](languages/manuals/XBASE.md#signs) |
| 624 | Variables | Command, What it does | 5 | [languages/manuals/XBASE](languages/manuals/XBASE.md#variables) |
| 625 | Text functions | Function, Gives | 12 | [languages/manuals/XBASE](languages/manuals/XBASE.md#text-functions) |
| 626 | Number functions | Function, Gives | 5 | [languages/manuals/XBASE](languages/manuals/XBASE.md#number-functions) |
| 627 | Date functions | Function, Gives | 6 | [languages/manuals/XBASE](languages/manuals/XBASE.md#date-functions) |
| 628 | Functions about the table | Function, Gives | 6 | [languages/manuals/XBASE](languages/manuals/XBASE.md#functions-about-the-table) |
| 629 | Other functions | Function, Gives | 3 | [languages/manuals/XBASE](languages/manuals/XBASE.md#other-functions) |
| 630 | ACCEPT, INPUT, WAIT | Command, What it does | 4 | [languages/manuals/XBASE](languages/manuals/XBASE.md#accept-input-wait) |
| 631 | @ ... GET and READ | Key, What it does | 6 | [languages/manuals/XBASE](languages/manuals/XBASE.md#--get-and-read) |
| 632 | PICTURE | Sign, Takes | 8 | [languages/manuals/XBASE](languages/manuals/XBASE.md#picture) |
| 633 | Notes and long lines |  | 3 | [languages/manuals/XBASE](languages/manuals/XBASE.md#notes-and-long-lines) |
| 634 | SET | Command, What it does | 4 | [languages/manuals/XBASE](languages/manuals/XBASE.md#set) |
| 635 | DIR, DRIVE, HELP | Command, What it does | 4 | [languages/manuals/XBASE](languages/manuals/XBASE.md#dir-drive-help) |
| 636 | The .DBF file | In the file | 3 | [languages/manuals/XBASE](languages/manuals/XBASE.md#the-dbf-file) |
| 637 | Error messages | Message, Means | 43 | [languages/manuals/XBASE](languages/manuals/XBASE.md#error-messages) |
| 638 | Limits | C64, C128 | 10 | [languages/manuals/XBASE](languages/manuals/XBASE.md#limits) |
