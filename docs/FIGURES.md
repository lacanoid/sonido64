# Figures and tables

Every picture and table in the documentation, in reading order (the docs as [README.md](README.md) lists them). Made by `tools/docindex.py` at each `make`: do not edit by hand. Words used throughout are in the [glossary](GLOSSARY.md).

## Figures (55)

| # | Figure | Where |
| --- | --- | --- |
| 1 | [The parts: shells, the launcher, programs, the core](img/diagrams/overview.svg) | [README](README.md#the-core-its-parts), The core: its parts |
| 2 | [The parts and what each is responsible for](img/diagrams/components.svg) | [README](README.md#the-core-its-parts), The core: its parts |
| 3 | [What is done and what is next](img/diagrams/roadmap.svg) | [ROADMAP](ROADMAP.md#roadmap), Roadmap |
| 4 | [The 12 bytes of an effect](img/diagrams/spec_row.svg) | [SPEC](SPEC.md#1-the-effect-format-12-bytes-per-row), 1. The effect format: 12 bytes per row |
| 5 | [A voice, frame by frame](img/diagrams/spec_frame.svg) | [SPEC](SPEC.md#2-the-sound-driver), 2. The sound driver |
| 6 | [The four waveforms and four pulse widths](img/synth/waveforms.svg) | [SYNTHESIS](SYNTHESIS.md#1-the-sid-for-synth-people), 1. The SID, for synth people |
| 7 | [The envelope of a string and of a bass, from the chip's rules](img/synth/adsr.svg) | [SYNTHESIS](SYNTHESIS.md#1-the-sid-for-synth-people), 1. The SID, for synth people |
| 8 | [The filter's three modes around the cutoff, with resonance](img/synth/filter.svg) | [SYNTHESIS](SYNTHESIS.md#1-the-sid-for-synth-people), 1. The SID, for synth people |
| 9 | [A new note on a sounding voice: no hard restart, one frame, two frames](img/synth/hard_restart.svg) | [SYNTHESIS](SYNTHESIS.md#2-the-frame-the-control-rate), 2. The frame: the control rate |
| 10 | [Three effects: DIE, ESPAWN and OPEN, pitch by frame](img/synth/sfx_sweeps.svg) | [SYNTHESIS](SYNTHESIS.md#effects-klings-rows), Effects: KLING's rows |
| 11 | [The pulse sweep of 80 SQUARE LEAD and 93 METALLIC PAD](img/synth/pulse_sweep.svg) | [SYNTHESIS](SYNTHESIS.md#4-an-instrument-as-a-synth-patch), 4. An instrument as a synth patch |
| 12 | [Vibrato: the delay, then the triangle](img/synth/vibrato.svg) | [SYNTHESIS](SYNTHESIS.md#4-an-instrument-as-a-synth-patch), 4. An instrument as a synth patch |
| 13 | [The wave table: the kick, snare and tom of GM.IN64, and a chord](img/synth/wavetable.svg) | [SYNTHESIS](SYNTHESIS.md#4-an-instrument-as-a-synth-patch), 4. An instrument as a synth patch |
| 14 | [Glide against a plain note](img/synth/glide.svg) | [SYNTHESIS](SYNTHESIS.md#4-an-instrument-as-a-synth-patch), 4. An instrument as a synth patch |
| 15 | [The cutoff sweep of the synth basses, and on a bar of GROOVE.MID](img/synth/filter_sweep.svg) | [SYNTHESIS](SYNTHESIS.md#4-an-instrument-as-a-synth-patch), 4. An instrument as a synth patch |
| 16 | [Two chains: the piano's three sounds with the envelope going on, and the new age pad's pluck and swell](img/synth/chains.svg) | [SYNTHESIS](SYNTHESIS.md#5-voices-and-polyphony), 5. Voices and polyphony |
| 17 | [GROOVE.MID's bars 5 and 6: lead, bass and drums sharing three voices](img/synth/voices.svg) | [SYNTHESIS](SYNTHESIS.md#5-voices-and-polyphony), 5. Voices and polyphony |
| 18 | [A table file, byte by byte](img/diagrams/files_table.svg) | [FILES](FILES.md#table-file-usr), Table file (USR) |
| 19 | [TXED64 in memory, as loaded and running](img/diagrams/editor_memory.svg) | [EDITOR](EDITOR.md#what-is-built), What is built |
| 20 | [Lines in memory, and the three modes](img/diagrams/editor_lines.svg) | [EDITOR](EDITOR.md#what-is-built), What is built |
| 21 | [Minibench's screen: the list's columns](img/diagrams/minibench_screen.svg) | [MINIBENCH](MINIBENCH.md#use), Use |
| 22 | [What RETURN does with each kind of file](img/diagrams/minibench_open.svg) | [MINIBENCH](MINIBENCH.md#use), Use |
| 23 | [A line of APPS word by word, and its letters as bits](img/diagrams/commands_line.svg) | [MINIBENCH](MINIBENCH.md#the-first-design-2026-12-10-for-the-record), The first design (2026-12-10), for the record |
| 24 | [Shells: Minibench, imon, CLI, all through BUF and the launcher](img/diagrams/shell_kinds.svg) | [SHELL](SHELL.md#our-shells), Our shells |
| 25 | [A command line in BUF, and COUNT](img/diagrams/shell_args.svg) | [SHELL](SHELL.md#arguments), Arguments |
| 26 | [Running a program from Minibench and coming back: a sequence diagram](img/diagrams/running_seq.svg) | [RUNNING](RUNNING.md#coming-back), Coming back |
| 27 | [How imon finds what a typed line runs](img/diagrams/commands_lookup.svg) | [COMMANDS](COMMANDS.md#commands-planned), Commands (planned) |
| 28 | [A file spec, and an assign](img/diagrams/commands_spec.svg) | [COMMANDS](COMMANDS.md#file-specs-and-assigns), File specs and assigns |
| 29 | [The screen as one window](img/diagrams/gui_window.svg) | [GUI](GUI.md#the-screen), The screen |
| 30 | [The status line: question, message, status](img/diagrams/gui_bottom.svg) | [GUI](GUI.md#the-status-line-row-24-status-messages-questions), The status line (row 24): status, messages, questions |
| 31 | [Capabilities against requirements: one AND](img/diagrams/sys_caps.svg) | [SYS](SYS.md#capabilities), Capabilities |
| 32 | [The C64 memory map with the named areas](img/diagrams/sys_memory.svg) | [MEMORY](MEMORY.md#named-areas), Named areas |
| 33 | [The memory models: where a program runs](img/diagrams/sys_models.svg) | [MEMORY](MEMORY.md#memory-models-where-a-program-runs), Memory models: where a program runs |
| 34 | [What xdos64 puts in CORE, NUCLEUS and UNDERKERNAL](img/diagrams/xdos_memory.svg) | [XDOS](XDOS.md#memory), Memory |
| 35 | [A call through the stub: a sequence diagram](img/diagrams/xdos_call.svg) | [XDOS](XDOS.md#the-ultimate-library), The Ultimate library |
| 36 | [What the REU holds](img/diagrams/xdos_reu.svg) | [XDOS](XDOS.md#the-reus-code), The REU's code |
| 37 | [$00-$3F](img/chars14_mac_00-3F.png) | [FONT](FONT.md#interface-pieces-00-3f), Interface pieces ($00-$3F) |
| 38 | [$40-$FF](img/chars14_mac_40-FF.png) | [FONT](FONT.md#the-rest), The rest |
| 39 | [SCREEN BITMAP LOW with xdos64: BASIC from $4001, LOAD and RUN, a green paper](img/screen_bitmap_low.png) | [CONSOLE](CONSOLE.md#the-bitmap), The bitmap |
| 40 | [SCRTEST C: 16 inks on 4 papers, reversed, scrolled](img/screen_bitmap.png) | [CONSOLE](CONSOLE.md#the-bitmap), The bitmap |
| 41 | [SCREEN FULL: SCRTEST S's split (from row 12) dragged down 12 rows with the screen, the black band behind](img/screen_full_drag.png) | [CONSOLE](CONSOLE.md#full-the-raster-list-and-the-drag), FULL: the raster list and the drag |
| 42 | [The languages' speed on the C64: times as fast as BASIC V2 in LOOP, SIEVE, MULT, FILL, ORDER and TEXT; `tools/langchart.py` draws it](img/speeds_lang.svg) | [LANGUAGES](LANGUAGES.md#benchmarks), Benchmarks |
| 43 | [The languages' speed in C128 mode: times as fast as BASIC 7 in LOOP, SIEVE, MULT, FILL, ORDER and TEXT](img/speeds_lang128.svg) | [LANGUAGES](LANGUAGES.md#benchmarks), Benchmarks |
| 44 | [CBASIC's speed: times as fast as BASIC V2 in the examples and the benchmarks](img/speeds_cbasic.svg) | [LANGUAGES](LANGUAGES.md#benchmarks), Benchmarks |
| 45 | [CBASIC's speed: times as fast as BASIC V2 in the examples and the benchmarks; `tools/langchart.py` draws it](img/speeds_cbasic.svg) | [CBASIC](CBASIC.md#tried-the-speed), Tried: the speed |
| 46 | [Drive speeds measured so far: LOAD, reading and writing a 16 KB file on a stock 1541 and 1581 and a host folder (VICE), and a 1541, a 1581 and an sd2iec with JiffyDOS (the U64); `tools/speedchart.py` draws them](img/speeds.svg) | [SPEED](SPEED.md#disks-the-serial-bus), Disks: the serial bus |
| 47 | [The same, relative: times a stock 1541](img/speeds_rel.svg) | [SPEED](SPEED.md#disks-the-serial-bus), Disks: the serial bus |
| 48 | [Patching in place against rewriting](img/patch.svg) | [SPEED](SPEED.md#patching-in-place), Patching in place |
| 49 | [The shells and the core by source file, to one scale](img/sizes/overview.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 50 | [Minibench, ubench: the Ultimate library built in: by source file and in memory](img/sizes/ubench.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 51 | [Minibench, bench: the library from xdos64: by source file and in memory](img/sizes/bench.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 52 | [Minibench, mb64: the ROM font: by source file and in memory](img/sizes/mb64.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 53 | [CLI: imon with defined commands and xdos64's REU part: by source file and in memory](img/sizes/amon.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 54 | [imon: the command-line shell: by source file and in memory](img/sizes/imon.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |
| 55 | [xdos64: the core: by source file and in memory](img/sizes/xdos64.svg) | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of), What the shells and the core are made of |

## Tables (374)

| # | Table | Columns | Rows | Where |
| --- | --- | --- | --- | --- |
| 1 | Apps: opened from Minibench | App, Opens, Version, Read | 5 | [README](README.md#apps-opened-from-minibench) |
| 2 | Shells: where programs are started | Shell, What, Version, Read | 9 | [README](README.md#shells-where-programs-are-started) |
| 3 | Commands: run from a shell's command line | Command, Does, Version, Read | 44 | [README](README.md#commands-run-from-a-shells-command-line) |
| 4 | The core: its parts | Part, What, Read | 5 | [README](README.md#the-core-its-parts) |
| 5 | What KLING builds for itself | Part, In KLING, Shared now, Who else has one | 17 | [NEEDS](NEEDS.md#what-kling-builds-for-itself) |
| 6 | In order | #, Need, Where it lives, Size, roughly | 7 | [NEEDS](NEEDS.md#in-order) |
| 7 | The programs | Program, Status, Next | 28 | [ROADMAP](ROADMAP.md#the-programs) |
| 8 | The programs | Program, Status, Next | 14 | [ROADMAP](ROADMAP.md#the-programs) |
| 9 | Three main disks (built in 0.76; the user, 2026-12-18) | Disk, For, Format, On it, Free (0.83) | 3 | [ROADMAP](ROADMAP.md#three-main-disks-built-in-076-the-user-2026-12-18) |
| 10 | The core (xdos64) | Item, Status, Notes | 10 | [ROADMAP](ROADMAP.md#the-core-xdos64) |
| 11 | The REU | Item, Status, Notes | 6 | [ROADMAP](ROADMAP.md#the-reu) |
| 12 | Shells, commands and files | Item, Status, Notes | 9 | [ROADMAP](ROADMAP.md#shells-commands-and-files) |
| 13 | The interface | Item, Status, Notes | 6 | [ROADMAP](ROADMAP.md#the-interface) |
| 14 | The documentation | Item, Status | 3 | [ROADMAP](ROADMAP.md#the-documentation) |
| 15 | 1. Start from an example | You are writing, Start from, Why | 11 | [APPS](APPS.md#1-start-from-an-example) |
| 16 | 1. The effect format: 12 bytes per row | Byte, Name, Range, Meaning | 10 | [SPEC](SPEC.md#1-the-effect-format-12-bytes-per-row) |
| 17 | Memory (since 0.05) | Where, What | 10 | [MIDI](MIDI.md#memory-since-005) |
| 18 | Memory (since 0.05) | Bytes, Meaning | 7 | [MIDI](MIDI.md#memory-since-005) |
| 19 | Memory (since 0.05) | File, Raw, Compact | 5 | [MIDI](MIDI.md#memory-since-005) |
| 20 | Timing (0.27) | 0.26 gate on, 0.26 gate off, 0.27 gate on, 0.27 gate off | 4 | [MIDI](MIDI.md#timing-027) |
| 21 | Timing (0.27) | slots, CHASE gate on, PAL / NTSC, latency PAL, BOURREE PAL cycles, ELECTRO PAL cycles | 3 | [MIDI](MIDI.md#timing-027) |
| 22 | VOL and SPEED (0.33) | GROOVE.MID, 0.50, 1.00, 2.00, ratios | 2 | [MIDI](MIDI.md#vol-and-speed-033) |
| 23 | Loading, and the cache (0.10) | 0.09, 0.10 | 4 | [MIDI](MIDI.md#loading-and-the-cache-010) |
| 24 | Examples on the disk | File, What it shows, Length, Size | 6 | [MIDI](MIDI.md#examples-on-the-disk) |
| 25 | Examples on the disk | File, Piece, Bars, Notes at once, Size | 1 | [MIDI](MIDI.md#examples-on-the-disk) |
| 26 | The test disk | File, What | 10 | [MIDI](MIDI.md#the-test-disk) |
| 27 | ELECTRO: our own, in the spirit of Jarre and Kraftwerk | File, Like, Length, What | 5 | [MIDI](MIDI.md#electro-our-own-in-the-spirit-of-jarre-and-kraftwerk) |
| 28 | Its parts, and what they share | Part, From | 5 | [MIDI](MIDI.md#its-parts-and-what-they-share) |
| 29 | Keys and the mouse | Key, Does | 12 | [KLANG](KLANG.md#keys-and-the-mouse) |
| 30 | Keyboards | Layout, The rows, Good for | 5 | [ORGEL](ORGEL.md#keyboards) |
| 31 | Built on what we have, and what is new | Need, From, State | 9 | [ORGEL](ORGEL.md#built-on-what-we-have-and-what-is-new) |
| 32 | In order | Step, What | 5 | [ORGEL](ORGEL.md#in-order) |
| 33 | Step 1 as built | Memory | 7 | [ORGEL](ORGEL.md#step-1-as-built) |
| 34 | The examples | File | 14 | [ORGEL](ORGEL.md#the-examples) |
| 35 | Decisions (the user, 2026-12-25) | Question, Decided | 3 | [ORGEL](ORGEL.md#decisions-the-user-2026-12-25) |
| 36 | The instruments | Bank | 8 | [HARMONIC](HARMONIC.md#the-instruments) |
| 37 | The bars | Key | 4 | [HARMONIC](HARMONIC.md#the-bars) |
| 38 | The bars | Flues (triangle), Solo stops | 9 | [HARMONIC](HARMONIC.md#the-bars) |
| 39 | The shape | Slider | 9 | [HARMONIC](HARMONIC.md#the-shape) |
| 40 | Setups and files | File | 14 | [HARMONIC](HARMONIC.md#setups-and-files) |
| 41 | Playing | Key | 6 | [DRUM](DRUM.md#playing) |
| 42 | Chance | Key | 5 | [DRUM](DRUM.md#chance) |
| 43 | A drum |  | 6 | [DRUM](DRUM.md#a-drum) |
| 44 | Files | File, What | 5 | [DRUM](DRUM.md#files) |
| 45 | What is there already | Piece, From | 5 | [TRACKER](TRACKER.md#what-is-there-already) |
| 46 | Steps |  | 4 | [TRACKER](TRACKER.md#steps) |
| 47 | The musical objects | Object, Shows, Does | 6 | [LESSONS](LESSONS.md#the-musical-objects) |
| 48 | The lessons (the first stacks) | #, Stack, The theory, Played and shown, The questions | 10 | [LESSONS](LESSONS.md#the-lessons-the-first-stacks) |
| 49 | Built on what we have | Need, From, State | 8 | [LESSONS](LESSONS.md#built-on-what-we-have) |
| 50 | Built on what we have | New, Size (a guess), Also for | 7 | [LESSONS](LESSONS.md#built-on-what-we-have) |
| 51 | In order | Step, What | 5 | [LESSONS](LESSONS.md#in-order) |
| 52 | Decisions (the user, 2026-12-21, 2026-12-25) | Question, Decided | 7 | [LESSONS](LESSONS.md#decisions-the-user-2026-12-21-2026-12-25) |
| 53 | Disk 1: foundations and the ear | #, Lesson, In it | 8 | [CURRICULUM](CURRICULUM.md#disk-1-foundations-and-the-ear) |
| 54 | Disk 2: chords, inversions, voice leading | #, Lesson, In it | 8 | [CURRICULUM](CURRICULUM.md#disk-2-chords-inversions-voice-leading) |
| 55 | Disk 3: rhythm, groove, micro-timing | #, Lesson, In it | 8 | [CURRICULUM](CURRICULUM.md#disk-3-rhythm-groove-micro-timing) |
| 56 | Disk 4: counterpoint, three-voice texture | #, Lesson, In it | 8 | [CURRICULUM](CURRICULUM.md#disk-4-counterpoint-three-voice-texture) |
| 57 | Disk 5: modes, modulation, form | #, Lesson, In it | 8 | [CURRICULUM](CURRICULUM.md#disk-5-modes-modulation-form) |
| 58 | The text | Line, What | 13 | [CARDS](CARDS.md#the-text) |
| 59 | The actions | Action, Does | 23 | [CARDS](CARDS.md#the-actions) |
| 60 | 1. The SID, for synth people | Bit, Waveform, Sound | 4 | [SYNTHESIS](SYNTHESIS.md#1-the-sid-for-synth-people) |
| 61 | 1. The SID, for synth people | Value, Attack, Decay, release, Value, Attack, Decay, release | 8 | [SYNTHESIS](SYNTHESIS.md#1-the-sid-for-synth-people) |
| 62 | 4. An instrument as a synth patch | Byte, KLANG, Synth term, What it does | 14 | [SYNTHESIS](SYNTHESIS.md#4-an-instrument-as-a-synth-patch) |
| 63 | 6. Pitch | Note, MIDI, PAL, NTSC, Hz | 6 | [SYNTHESIS](SYNTHESIS.md#6-pitch) |
| 64 | The family | App, Makes or plays, A sound is, Played by | 4 | [SOUND](SOUND.md#the-family) |
| 65 | An effect and an instrument | Effect (KLING), Instrument | 6 | [SOUND](SOUND.md#an-effect-and-an-instrument) |
| 66 | How other SID players do it | Player, Instrument, Changes over time, Hard restart | 6 | [SOUND](SOUND.md#how-other-sid-players-do-it) |
| 67 | An instrument, the second proposal (16 bytes) | Byte, Name, Meaning | 13 | [SOUND](SOUND.md#an-instrument-the-second-proposal-16-bytes) |
| 68 | Layers, as built (2026-12-11) | Bank 8 program, Instrument, Layers, Voices | 12 | [SOUND](SOUND.md#layers-as-built-2026-12-11) |
| 69 | Chains, as built (2026-12-12) | Bank 8 program, Instrument, The chain, How | 5 | [SOUND](SOUND.md#chains-as-built-2026-12-12) |
| 70 | For the MIDI disk (2026-12-13) | GM program (bank 0 → 8), Plain, Fat (2 voices), Chain (1 voice) | 6 | [SOUND](SOUND.md#for-the-midi-disk-2026-12-13) |
| 71 | The file (`.IN64`, USR), version 5 | Bytes, What | 12 | [SOUND](SOUND.md#the-file-in64-usr-version-5) |
| 72 | Taken from Tunecraft | Text | 12 | [MULANG](MULANG.md#taken-from-tunecraft) |
| 73 | Added | Text, Why | 9 | [MULANG](MULANG.md#added) |
| 74 | How it works | Guesses | 3 | [MULANG](MULANG.md#how-it-works) |
| 75 | Where Tunecraft's page and program differ | The page, The program, Ours | 8 | [MULANG](MULANG.md#where-tunecrafts-page-and-program-differ) |
| 76 | Decisions (the user, 2026-12-28: "Yes, zocky agreed", step 1 begun as recommended) | Question | 6 | [MULANG](MULANG.md#decisions-the-user-2026-12-28-yes-zocky-agreed-step-1-begun-as-recommended) |
| 77 | In order | Step, What, Size | 4 | [MULANG](MULANG.md#in-order) |
| 78 | 1. C128 BASIC 7.0 | Element, Meaning | 11 | [MML](MML.md#1-c128-basic-70) |
| 79 | 1. C128 BASIC 7.0 | Command, Parameters | 5 | [MML](MML.md#1-c128-basic-70) |
| 80 | 2. GW-BASIC (IBM PC): the classic MML | Element, Meaning | 12 | [MML](MML.md#2-gw-basic-ibm-pc-the-classic-mml) |
| 81 | 3. Other dialects: what is worth taking | From, Idea, Taken as | 9 | [MML](MML.md#3-other-dialects-what-is-worth-taking) |
| 82 | What is better, in short | BASIC 7, GW-BASIC, run64 MML | 10 | [MML](MML.md#what-is-better-in-short) |
| 83 | The grammar | Text, Meaning, Default | 25 | [MML](MML.md#the-grammar) |
| 84 | Timing |  | 4 | [MML](MML.md#timing) |
| 85 | Compiled, not interpreted | Escape, Meaning | 5 | [MML](MML.md#compiled-not-interpreted) |
| 86 | Where it lives, and sizes (guesses) | Part, What, Where, About | 6 | [MML](MML.md#where-it-lives-and-sizes-guesses) |
| 87 | The ways in | From, How | 5 | [MML](MML.md#the-ways-in) |
| 88 | In order | Step, What, Size | 5 | [MML](MML.md#in-order) |
| 89 | KLANG's instruments | Text, The track's sound, from here | 7 | [MML](MML.md#klangs-instruments) |
| 90 | KLING's effects | Text, Plays | 4 | [MML](MML.md#klings-effects) |
| 91 | 6. Open questions | Question, Recommended | 11 | [MML](MML.md#6-open-questions) |
| 92 | Table file (USR) | Bytes, What | 6 | [FILES](FILES.md#table-file-usr) |
| 93 | Two builds | TPA build (`txed64`), built, Resident build (`txed64r`), not built | 5 | [EDITOR](EDITOR.md#two-builds) |
| 94 | How BASIC stores text | Bytes, What | 4 | [EDITOR](EDITOR.md#how-basic-stores-text) |
| 95 | Keys | Key, What | 20 | [EDITOR](EDITOR.md#keys) |
| 96 | Memory | Where, What | 4 | [EDITOR](EDITOR.md#memory) |
| 97 | Keys and the mouse | Key, Does | 13 | [READ](READ.md#keys-and-the-mouse) |
| 98 | Markdown, a small part of it | Written, Shown | 6 | [READ](READ.md#markdown-a-small-part-of-it) |
| 99 | Memory | Where, What | 7 | [READ](READ.md#memory) |
| 100 | Keys: FLOAT (the scientific calculator) | C64 key, face, f, g | 41 | [CALC](CALC.md#keys-float-the-scientific-calculator) |
| 101 | Error numbers (FLOAT) |  | 6 | [CALC](CALC.md#error-numbers-float) |
| 102 | Keys: INTEGER (the programmer's calculator) | C64 key, face, f, g | 22 | [CALC](CALC.md#keys-integer-the-programmers-calculator) |
| 103 | .CAL files | bytes | 9 | [CALC](CALC.md#cal-files) |
| 104 | The file | A line, Is | 15 | [CHECKLIST](CHECKLIST.md#the-file) |
| 105 | Keys and the mouse | Key, Does | 18 | [CHECKLIST](CHECKLIST.md#keys-and-the-mouse) |
| 106 | The answers file | Line, Is | 2 | [CHECKLIST](CHECKLIST.md#the-answers-file) |
| 107 | The screen | Tab (key), Shows | 4 | [SYSINFO](SYSINFO.md#the-screen) |
| 108 | Where it runs | Machine, What works | 3 | [DISKUTIL](DISKUTIL.md#where-it-runs) |
| 109 | INFO and FIRST AID | Finding, Repair offered | 6 | [DISKUTIL](DISKUTIL.md#info-and-first-aid) |
| 110 | The directory window | Action, Keys, Mouse, Is | 7 | [DISKUTIL](DISKUTIL.md#the-directory-window) |
| 111 | PARTITIONS | Drive, List, go in, Create, delete, When | 6 | [DISKUTIL](DISKUTIL.md#partitions) |
| 112 | In order | Step, What, Needs first | 6 | [DISKUTIL](DISKUTIL.md#in-order) |
| 113 | Where run64 expects its home | What, Found as, In a folder | 7 | [INSTALL](INSTALL.md#where-run64-expects-its-home) |
| 114 | Fast writing on the Ultimate | Step | 6 | [INSTALL](INSTALL.md#fast-writing-on-the-ultimate) |
| 115 | Programs in folders | Folder, Has | 4 | [INSTALL](INSTALL.md#programs-in-folders) |
| 116 | Answered on the U64 (DRVPROBE 0.01, 2026-12-19: PROBE-0.81-001) | Asked, Answer | 5 | [INSTALL](INSTALL.md#answered-on-the-u64-drvprobe-001-2026-12-19-probe-081-001) |
| 117 | The tests | Test, What is timed | 21 | [ISHOWSPEED](ISHOWSPEED.md#the-tests) |
| 118 | How it is set | Command, Bytes, Answer | 4 | [PALETTE](PALETTE.md#how-it-is-set) |
| 119 | The tabs | Tab (C= +), Does | 6 | [NETUTIL](NETUTIL.md#the-tabs) |
| 120 | The format | Word, Entry, Then, Does | 10 | [RASTER](RASTER.md#the-format) |
| 121 | Use | Key, What it does | 17 | [MINIBENCH](MINIBENCH.md#use) |
| 122 | The disks' folders | Where, sonido64.d81, plain.d64 | 10 | [MINIBENCH](MINIBENCH.md#the-disks-folders) |
| 123 | Turbo (a U64) | Setting, The button, Minibench itself, A program it runs | 3 | [MINIBENCH](MINIBENCH.md#turbo-a-u64) |
| 124 | Using it |  | 13 | [DESK](DESK.md#using-it) |
| 125 | Icons |  | 7 | [DESK](DESK.md#icons) |
| 126 | Our shells | Shell, What, Status | 6 | [SHELL](SHELL.md#our-shells) |
| 127 | The launcher | Bytes, What | 8 | [SHELL](SHELL.md#the-launcher) |
| 128 | What a program gives back: `common/app.inc` | Entry, Does | 3 | [SHELL](SHELL.md#what-a-program-gives-back-commonappinc) |
| 129 | Memory the shell keeps | Where, What | 3 | [RUNNING](RUNNING.md#memory-the-shell-keeps) |
| 130 | What a program must do to return nicely | What, Why | 7 | [RUNNING](RUNNING.md#what-a-program-must-do-to-return-nicely) |
| 131 | imon | Command, What | 8 | [CLI](CLI.md#imon) |
| 132 | CLI | CLI's own, more than imon's, What | 9 | [CLI](CLI.md#cli) |
| 133 | Typeahead (an idea, from kmon64) | Mark, Typed | 4 | [CLI](CLI.md#typeahead-an-idea-from-kmon64) |
| 134 | Commands | Command, What | 21 | [CLI](CLI.md#commands) |
| 135 | Internal commands | Command, Does | 5 | [COMMANDS](COMMANDS.md#internal-commands) |
| 136 | Built-in commands: letters, a guideline | kmon64, Does, Ours now | 14 | [COMMANDS](COMMANDS.md#built-in-commands-letters-a-guideline) |
| 137 | Defined commands | Written, The word typed, Put in as | 5 | [COMMANDS](COMMANDS.md#defined-commands) |
| 138 | Command sets | Does, How, in imon, AmigaDOS, CP/M, MS-DOS, Unix, VMS, RT-11 | 14 | [COMMANDS](COMMANDS.md#command-sets) |
| 139 | File specs and assigns | Device, Meaning, Path | 5 | [COMMANDS](COMMANDS.md#file-specs-and-assigns) |
| 140 | KICK64, the boot cartridge (built) | KERNAL / BASIC step, KICK64 | 8 | [CARTRIDGE](CARTRIDGE.md#kick64-the-boot-cartridge-built) |
| 141 | KICK64, the boot cartridge (built) | Key | 9 | [CARTRIDGE](CARTRIDGE.md#kick64-the-boot-cartridge-built) |
| 142 | KICK128, KICK64 as a C128 function ROM (built) | Key (C128 mode) | 6 | [CARTRIDGE](CARTRIDGE.md#kick128-kick64-as-a-c128-function-rom-built) |
| 143 | What the Ultimate emulates | Type (.crt number), Size, window, Writable, U64, U2+, For us | 5 | [CARTRIDGE](CARTRIDGE.md#what-the-ultimate-emulates) |
| 144 | The memory map | Area, Ours now | 6 | [CARTRIDGE](CARTRIDGE.md#the-memory-map) |
| 145 | The memory map | Place, Room, For it, Against | 4 | [CARTRIDGE](CARTRIDGE.md#the-memory-map) |
| 146 | What would go on it | Part, Bytes | 13 | [CARTRIDGE](CARTRIDGE.md#what-would-go-on-it) |
| 147 | pip, the file tool | Typed, Does | 16 | [PIP](PIP.md#pip-the-file-tool) |
| 148 | The copy's buffer | Copy, pip 0.02, pip 0.03 | 5 | [PIP](PIP.md#the-copys-buffer) |
| 149 | Beside CP/M and RT-11 | CP/M PIP, RT-11 PIP, pip | 14 | [PIP](PIP.md#beside-cpm-and-rt-11) |
| 150 | What it does | Typed, Does, Writes | 18 | [DUP](DUP.md#what-it-does) |
| 151 | The key | Pressed, What happens | 6 | [SUSPEND](SUSPEND.md#the-key) |
| 152 | The key | The program, The key | 4 | [SUSPEND](SUSPEND.md#the-key) |
| 153 | The frame | Part, Taken how, Put back, Not kept, and why | 13 | [SUSPEND](SUSPEND.md#the-frame) |
| 154 | Refused | Condition, Seen by, Why | 8 | [SUSPEND](SUSPEND.md#refused) |
| 155 | Where the frames live | REU, SUSPEND, Frames | 6 | [SUSPEND](SUSPEND.md#where-the-frames-live) |
| 156 | Costs (estimates) | Where, Bytes, Left after | 8 | [SUSPEND](SUSPEND.md#costs-estimates) |
| 157 | The builds | Build, Suspend | 4 | [SUSPEND](SUSPEND.md#the-builds) |
| 158 | Testing | What, VICE (`x64sc`, REU 512 KB and 16 MB), Only the U64 | 5 | [SUSPEND](SUSPEND.md#testing) |
| 159 | Where it lives | Store, Size, Speed (1 KB), Survives, Machines | 3 | [CLIPBOARD](CLIPBOARD.md#where-it-lives) |
| 160 | Measured: a small file on the drives | 1541, 1581 | 6 | [CLIPBOARD](CLIPBOARD.md#measured-a-small-file-on-the-drives) |
| 161 | The format | Offset, What | 6 | [CLIPBOARD](CLIPBOARD.md#the-format) |
| 162 | The format | Type, What, Its text | 5 | [CLIPBOARD](CLIPBOARD.md#the-format) |
| 163 | Which programs, in order | #, Program, Copies, Pastes, Cost (beyond clip.inc), Release | 9 | [CLIPBOARD](CLIPBOARD.md#which-programs-in-order) |
| 164 | Using it | Key or command, What | 12 | [CEDIT](CEDIT.md#using-it) |
| 165 | Memory and hooks | Where, What | 6 | [CEDIT](CEDIT.md#memory-and-hooks) |
| 166 | What there is (bytes, measured) | Part, CEDIT, FORTRAN's (`languages/comp.asm`) | 5 | [EDITORS](EDITORS.md#what-there-is-bytes-measured) |
| 167 | The plan |  | 3 | [EDITORS](EDITORS.md#the-plan) |
| 168 | The plan | Hook, BASIC, A language | 7 | [EDITORS](EDITORS.md#the-plan) |
| 169 | Steps | Step, What, Gives | 5 | [EDITORS](EDITORS.md#steps) |
| 170 | The syntax | Pattern, Matches | 12 | [REGEX](REGEX.md#the-syntax) |
| 171 | The app | Key, Does | 9 | [REGEX](REGEX.md#the-app) |
| 172 | Files | Does, C64 (drive, imon), AmigaDOS, CP/M, RT-11, MS-DOS, Unix, VMS | 12 | [CMDSETS](CMDSETS.md#files) |
| 173 | Directories and drives | Does, C64 (drive, imon), AmigaDOS, CP/M, RT-11, MS-DOS, Unix, VMS | 12 | [CMDSETS](CMDSETS.md#directories-and-drives) |
| 174 | Programs and the shell | Does, C64 (drive, imon), AmigaDOS, CP/M, RT-11, MS-DOS, Unix, VMS | 12 | [CMDSETS](CMDSETS.md#programs-and-the-shell) |
| 175 | The system | Does, C64 (drive, imon), AmigaDOS, CP/M, RT-11, MS-DOS, Unix, VMS | 7 | [CMDSETS](CMDSETS.md#the-system) |
| 176 | The screen | Row, What | 5 | [GUI](GUI.md#the-screen) |
| 177 | Colours | Name, Light, Dark, Meaning | 13 | [GUI](GUI.md#colours) |
| 178 | Fonts | Variant, Characters, Highlight, Status | 3 | [GUI](GUI.md#fonts) |
| 179 | Keys used everywhere | Key, Meaning | 9 | [GUI](GUI.md#keys-used-everywhere) |
| 180 | C= + key: the program-wide commands | Keys, Command | 12 | [GUI](GUI.md#c--key-the-program-wide-commands) |
| 181 | Typing text | Key, In a text field | 7 | [GUI](GUI.md#typing-text) |
| 182 | Choosing a file | Byte, What, ROM skin, chars14_mac skin | 8 | [GUI](GUI.md#choosing-a-file) |
| 183 | Abstract sounds | Sound, Row, It means, Minibench plays it | 17 | [GUI](GUI.md#abstract-sounds) |
| 184 | Transitions (2026-12-12) | Effect, Open, Close, Bytes | 7 | [GUI](GUI.md#transitions-2026-12-12) |
| 185 | Capabilities | Byte, Bits | 7 | [SYS](SYS.md#capabilities) |
| 186 | Capabilities | Bits, Says | 6 | [SYS](SYS.md#capabilities) |
| 187 | Capabilities | Bit, Machine, Told by | 7 | [SYS](SYS.md#capabilities) |
| 188 | Capabilities | Byte, Kind, Bits | 6 | [SYS](SYS.md#capabilities) |
| 189 | Memory taken (RES_MEM) | Bit, Letter, Area, Held by | 8 | [SYS](SYS.md#memory-taken-res_mem) |
| 190 | Drive capabilities | Kind, Told by | 7 | [SYS](SYS.md#drive-capabilities) |
| 191 | The letters | Letter, Bit | 19 | [SYS](SYS.md#the-letters) |
| 192 | The letters | Letter, Needs | 12 | [SYS](SYS.md#the-letters) |
| 193 | The letters | Letter, Area | 10 | [SYS](SYS.md#the-letters) |
| 194 | The letters | Program, +` capabilities, #` writes | 10 | [SYS](SYS.md#the-letters) |
| 195 | The background screen (planned) | Bits, Says | 3 | [SYS](SYS.md#the-background-screen-planned) |
| 196 | Turbo (H): which programs | Program, H, Why | 21 | [SYS](SYS.md#turbo-h-which-programs) |
| 197 | Memory | Where, Who | 15 | [MEMORY](MEMORY.md#memory) |
| 198 | Free zero page | Block, Bytes, Labels, Free when, Who of ours uses it | 12 | [MEMORY](MEMORY.md#free-zero-page) |
| 199 | The zero page we deal with | Address, Label, What, Free, Ours | 45 | [MEMORY](MEMORY.md#the-zero-page-we-deal-with) |
| 200 | Named areas | Name, Where, Size, What | 11 | [MEMORY](MEMORY.md#named-areas) |
| 201 | Three kinds of programs | Kind, The core (xdos64), Its letters, Examples | 3 | [MEMORY](MEMORY.md#three-kinds-of-programs) |
| 202 | Three kinds of programs | Service, Now, Where it would live | 12 | [MEMORY](MEMORY.md#three-kinds-of-programs) |
| 203 | Memory models: where a program runs | Model, Where, Starts with, Stays?, Examples | 5 | [MEMORY](MEMORY.md#memory-models-where-a-program-runs) |
| 204 | Files and drives | Type, What, Extension | 3 | [DEVICES](DEVICES.md#files-and-drives) |
| 205 | Files and drives | Extension, CBM type, What, Opened with | 5 | [DEVICES](DEVICES.md#files-and-drives) |
| 206 | Memory | Area, Where, What xdos64 puts there | 3 | [XDOS](XDOS.md#memory) |
| 207 | The nucleus ($CF00) | Address, What | 9 | [XDOS](XDOS.md#the-nucleus-cf00) |
| 208 | The Ultimate library | Address, What | 3 | [XDOS](XDOS.md#the-ultimate-library) |
| 209 | The sound driver | Function, Does | 5 | [XDOS](XDOS.md#the-sound-driver) |
| 210 | The EBR | Offset, What | 6 | [XDOS](XDOS.md#the-ebr) |
| 211 | The EBR | Function, Does | 6 | [XDOS](XDOS.md#the-ebr) |
| 212 | Who uses the REU | Program, Writes, Where in the REU, In the EBR?, Collides with | 12 | [XDOS](XDOS.md#who-uses-the-reu) |
| 213 | Who uses the REU | Fixed area, Where, Counted when | 1 | [XDOS](XDOS.md#who-uses-the-reu) |
| 214 | The crash record | Offset, What (`CR_` in `common/ultapi.inc`) | 6 | [XDOS](XDOS.md#the-crash-record) |
| 215 | Effects | Parameter (exchange area), What | 7 | [XDOS](XDOS.md#effects) |
| 216 | Device drivers | Byte, Where, Bit n | 3 | [XDOS](XDOS.md#device-drivers) |
| 217 | Device drivers | Offset, What | 3 | [XDOS](XDOS.md#device-drivers) |
| 218 | Builds | Build, For, Left out, Size | 4 | [XDOS](XDOS.md#builds) |
| 219 | Layout | Codes, What | 7 | [FONT](FONT.md#layout) |
| 220 | Interface pieces ($00-$3F) | Code, Name, Piece | 11 | [FONT](FONT.md#interface-pieces-00-3f) |
| 221 | Fonts for more languages | Half, Languages | 5 | [FONT](FONT.md#fonts-for-more-languages) |
| 222 | Characters in common | Characters, PETSCII graphics, PETSCII text, chars14_mac (gui64) | 14 | [GLYPHS](GLYPHS.md#characters-in-common) |
| 223 | What is available everywhere | Name, Function, PETSCII, gui64 | 16 | [GLYPHS](GLYPHS.md#what-is-available-everywhere) |
| 224 | Arrows and keys | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 10 | [GLYPHS](GLYPHS.md#arrows-and-keys) |
| 225 | Controls | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 12 | [GLYPHS](GLYPHS.md#controls) |
| 226 | Scroll bars | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 4 | [GLYPHS](GLYPHS.md#scroll-bars) |
| 227 | Lines, frames, windows | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 12 | [GLYPHS](GLYPHS.md#lines-frames-windows) |
| 228 | Fills | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 6 | [GLYPHS](GLYPHS.md#fills) |
| 229 | Objects and text | Name, Function, ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText, IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 16 | [GLYPHS](GLYPHS.md#objects-and-text) |
| 230 | Our own glyphs | Program, Code, Name, What it is, Replaces, Picture, Source | 38 | [GLYPHS](GLYPHS.md#our-own-glyphs) |
| 231 | Our own glyphs | Program, Its font, Free | 7 | [GLYPHS](GLYPHS.md#our-own-glyphs) |
| 232 | The sets' layouts | Codes, PETSCII (screen codes), IBM PC (CP437), Atari ST, Latin-1 (Amiga) | 4 | [GLYPHS](GLYPHS.md#the-sets-layouts) |
| 233 | Where | Memory, What | 10 | [CONSOLE](CONSOLE.md#where) |
| 234 | SCREEN MOUSE | Memory, What | 3 | [CONSOLE](CONSOLE.md#screen-mouse) |
| 235 | Mouse events through the keyboard | Code, Event | 4 | [CONSOLE](CONSOLE.md#mouse-events-through-the-keyboard) |
| 236 | The line format: REMX | Byte, What | 4 | [RESOURCES](RESOURCES.md#the-line-format-remx) |
| 237 | What is kept as resources | Resource, What, Where it is described | 7 | [RESOURCES](RESOURCES.md#what-is-kept-as-resources) |
| 238 | Program files (.APP) | First character, The line, Example | 11 | [RESOURCES](RESOURCES.md#program-files-app) |
| 239 | Finding a resource by its number | Lines, A group (example) | 4 | [RESOURCES](RESOURCES.md#finding-a-resource-by-its-number) |
| 240 | Binary data as text: base32 | Data, Bytes, Base32 | 4 | [RESOURCES](RESOURCES.md#binary-data-as-text-base32) |
| 241 | Two kinds, two places | Kind, What, Kept in | 2 | [PREFERENCES](PREFERENCES.md#two-kinds-two-places) |
| 242 | The system's preferences: a few bytes, in the boot sector | Byte, run64's name, What, On our disks now | 5 | [PREFERENCES](PREFERENCES.md#the-systems-preferences-a-few-bytes-in-the-boot-sector) |
| 243 | The map | KEEP, Name (sys.inc), What | 8 | [PREFERENCES](PREFERENCES.md#the-map) |
| 244 | Kept together with the capabilities, in memory | The system's preferences, The capabilities ([SYS.md](SYS.md#capabilities)) | 3 | [PREFERENCES](PREFERENCES.md#kept-together-with-the-capabilities-in-memory) |
| 245 | The shape | Call, Function, What | 5 | [FILEAPI](FILEAPI.md#the-shape) |
| 246 | As built (0.82): step 3 | Field, What | 7 | [FILEAPI](FILEAPI.md#as-built-082-step-3) |
| 247 | Languages | Language, What, C64 (app), C128 mode, Its README, manual | 10 | [LANGUAGES](LANGUAGES.md#languages) |
| 248 | Memory | FORTRAN, C64, C128 | 4 | [LANGUAGES](LANGUAGES.md#memory) |
| 249 | Memory | COBOL, C64, C128 | 3 | [LANGUAGES](LANGUAGES.md#memory) |
| 250 | Memory | APL, C64, C128 | 5 | [LANGUAGES](LANGUAGES.md#memory) |
| 251 | Memory | FORTH, C64, C128 mode | 4 | [LANGUAGES](LANGUAGES.md#memory) |
| 252 | Our own extras | Extra, FORTRAN, COBOL, APL | 37 | [LANGUAGES](LANGUAGES.md#our-own-extras) |
| 253 | Against their standards | FORTRAN 66 / IV, ours, notes | 13 | [LANGUAGES](LANGUAGES.md#against-their-standards) |
| 254 | Against their standards | COBOL-74, ours, notes | 15 | [LANGUAGES](LANGUAGES.md#against-their-standards) |
| 255 | Against their standards | APL\360 / ISO, ours, notes | 9 | [LANGUAGES](LANGUAGES.md#against-their-standards) |
| 256 | Compared with Abacus COBOL | Abacus COBOL 64 / 128, ours, worth adding? | 10 | [LANGUAGES](LANGUAGES.md#compared-with-abacus-cobol) |
| 257 | Compared with the IBM 1401's | IBM 1401 (1959), ours (C64) | 6 | [LANGUAGES](LANGUAGES.md#compared-with-the-ibm-1401s) |
| 258 | Benchmarks | C64, MASM64, CLAY64, FORTH, FORTRAN, CBASIC, SNOBOL, APL, COBOL, BASIC V2 | 6 | [LANGUAGES](LANGUAGES.md#benchmarks) |
| 259 | Benchmarks | C128 mode, FORTH128, FORTRAN128, SNOBOL128, APL128, COBOL128, BASIC 7 | 6 | [LANGUAGES](LANGUAGES.md#benchmarks) |
| 260 | The user interface: as the other languages | At `OK, Does | 10 | [FORTH](FORTH.md#the-user-interface-as-the-other-languages) |
| 261 | Our words | Kind, Words | 7 | [FORTH](FORTH.md#our-words) |
| 262 | Memory (guesses) | C64 | 4 | [FORTH](FORTH.md#memory-guesses) |
| 263 | In order | Step, What, Size | 7 | [FORTH](FORTH.md#in-order) |
| 264 | Decisions (the user, 2026-12-19: "yes, take forth recommendations.") | Question, Decided | 11 | [FORTH](FORTH.md#decisions-the-user-2026-12-19-yes-take-forth-recommendations) |
| 265 | The screen | Sinclair, What, C64 BASIC V2, FORTRAN, COBOL, APL, FORTH | 18 | [BASICWORDS](BASICWORDS.md#the-screen) |
| 266 | Keys, sound, time | Sinclair, What, C64 BASIC V2, FORTRAN, COBOL, APL, FORTH | 10 | [BASICWORDS](BASICWORDS.md#keys-sound-time) |
| 267 | Memory and the machine | Sinclair, What, C64 BASIC V2, FORTRAN, COBOL, APL, FORTH | 4 | [BASICWORDS](BASICWORDS.md#memory-and-the-machine) |
| 268 | 1. dBase II and III | Kind, Commands | 10 | [XBASE](XBASE.md#1-dbase-ii-and-iii) |
| 269 | The files | dBase II `.DBF, dBase III `.DBF | 6 | [XBASE](XBASE.md#the-files) |
| 270 | The files | dBase II (CP/M), dBase III | 5 | [XBASE](XBASE.md#the-files) |
| 271 | What is worth it | run64 xBase, why | 7 | [XBASE](XBASE.md#what-is-worth-it) |
| 272 | One reader and writer, in the runtime | Call, Does | 7 | [XBASE](XBASE.md#one-reader-and-writer-in-the-runtime) |
| 273 | Memory (guesses) | C64 | 4 | [XBASE](XBASE.md#memory-guesses) |
| 274 | Bench and the other programs | From, How | 4 | [XBASE](XBASE.md#bench-and-the-other-programs) |
| 275 | In order | Step, What, Size | 5 | [XBASE](XBASE.md#in-order) |
| 276 | Open questions | Question, Recommended | 5 | [XBASE](XBASE.md#open-questions) |
| 277 | Files: INPUT and OUTPUT | Call, Does | 5 | [SNOBOL](SNOBOL.md#files-input-and-output) |
| 278 | Memory (guesses) | C64 | 6 | [SNOBOL](SNOBOL.md#memory-guesses) |
| 279 | Decisions (the user, 2026-12-19: "Take both") | Question, Decided | 12 | [SNOBOL](SNOBOL.md#decisions-the-user-2026-12-19-take-both) |
| 280 | In order | Step, What, Size | 5 | [SNOBOL](SNOBOL.md#in-order) |
| 281 | How it works | C64 (guesses; SNOBOL's came out half as big again as guessed) | 3 | [PROLOG](PROLOG.md#how-it-works) |
| 282 | Decisions (the user, 2026-12-28: "then start on prolog step 1", the choices as recommended) | Question, Decided | 9 | [PROLOG](PROLOG.md#decisions-the-user-2026-12-28-then-start-on-prolog-step-1-the-choices-as-recommended) |
| 283 | In order | Step, What, Size | 4 | [PROLOG](PROLOG.md#in-order) |
| 284 | The flavour | Turbo Assembler, ca65, MASM64 | 11 | [ASSEMBLER](ASSEMBLER.md#the-flavour) |
| 285 | Memory |  | 4 | [ASSEMBLER](ASSEMBLER.md#memory) |
| 286 | Steps | Step, What | 4 | [ASSEMBLER](ASSEMBLER.md#steps) |
| 287 | Decided (the user, 2026-12-27) |  | 4 | [ASSEMBLER](ASSEMBLER.md#decided-the-user-2026-12-27) |
| 288 | Tables of names |  | 4 | [NAMES](NAMES.md#tables-of-names) |
| 289 | The format, version 1 | Bytes | 6 | [NAMES](NAMES.md#the-format-version-1) |
| 290 | The format, version 1 | Kind | 8 | [NAMES](NAMES.md#the-format-version-1) |
| 291 | How | Memory, What | 5 | [FORTRAN](FORTRAN.md#how) |
| 292 | How | 1000 times `S = S + X*1.5 - X/3, Jiffies (PAL, VICE) | 2 | [FORTRAN](FORTRAN.md#how) |
| 293 | Still to do | Step, What | 2 | [FORTRAN](FORTRAN.md#still-to-do) |
| 294 | Tried: the speed | BASIC, as designed, with the two below, times as fast | 8 | [CBASIC](CBASIC.md#tried-the-speed) |
| 295 | Tried: the speed | BASIC, CBASIC, times as fast | 3 | [CBASIC](CBASIC.md#tried-the-speed) |
| 296 | Directives | Directive, Here | 7 | [CBASIC](CBASIC.md#directives) |
| 297 | The BASIC ROM | For, Routines, In rom.inc | 5 | [CBASIC](CBASIC.md#the-basic-rom) |
| 298 | Our own extras | Now, with POKE and PEEK, Proposed | 6 | [CBASIC](CBASIC.md#our-own-extras) |
| 299 | Steps | Step, What, Shown by | 7 | [CBASIC](CBASIC.md#steps) |
| 300 | To decide | Question, Proposed | 3 | [CBASIC](CBASIC.md#to-decide) |
| 301 | Waiting for a decision | Question, Proposal, Where | 11 | [UNSETTLED](UNSETTLED.md#waiting-for-a-decision) |
| 302 | Chosen while building, to confirm | Choice, Made, Where | 4 | [UNSETTLED](UNSETTLED.md#chosen-while-building-to-confirm) |
| 303 | Where partitions live | Drive, Partitions, Directories, Names, Free blocks | 4 | [PARTITIONS](PARTITIONS.md#where-partitions-live) |
| 304 | Who reads a directory today | Program, Reads, Kept in memory, State per entry, where, UI, Code | 10 | [DIRLIST](DIRLIST.md#who-reads-a-directory-today) |
| 305 | Measured (VICE 3.8, PAL, virtual-device traps, 2026-12-18) | Way, Bytes, Cycles, Time | 4 | [DIRLIST](DIRLIST.md#measured-vice-38-pal-virtual-device-traps-2026-12-18) |
| 306 | Measured (VICE 3.8, PAL, virtual-device traps, 2026-12-18) | In memory, the same 98 entries, Bytes | 4 | [DIRLIST](DIRLIST.md#measured-vice-38-pal-virtual-device-traps-2026-12-18) |
| 307 | The format: the listing as LOAD"$" gives it | Byte, Bit, Name, What, Set by | 8 | [DIRLIST](DIRLIST.md#the-format-the-listing-as-load-gives-it) |
| 308 | The format: the listing as LOAD"$" gives it | Where, Free bits, Cost | 5 | [DIRLIST](DIRLIST.md#the-format-the-listing-as-load-gives-it) |
| 309 | The module: `common/dirlist.inc` | Routine, What, Bytes (estimate) | 8 | [DIRLIST](DIRLIST.md#the-module-commondirlistinc) |
| 310 | The list view: `common/listview.inc` | Input, Does | 10 | [DIRLIST](DIRLIST.md#the-list-view-commonlistviewinc) |
| 311 | Each program on it | Program, Uses, Room for `DL_BUF, Gains, Bytes | 7 | [DIRLIST](DIRLIST.md#each-program-on-it) |
| 312 | The order of work | Step, What, Risk | 5 | [DIRLIST](DIRLIST.md#the-order-of-work) |
| 313 | BUILD: the Makefile and the disks' manifests | Manifest, Image, On the Ultimate | 3 | [BUILD](BUILD.md#build-the-makefile-and-the-disks-manifests) |
| 314 | Options | Option, What, Standard | 10 | [BUILD](BUILD.md#options) |
| 315 | The budget: a frame | PAL, NTSC | 4 | [SPEED](SPEED.md#the-budget-a-frame) |
| 316 | The CPU and memory | Operation, Cost | 7 | [SPEED](SPEED.md#the-cpu-and-memory) |
| 317 | The REU | Operation, Cost | 4 | [SPEED](SPEED.md#the-reu) |
| 318 | Loading a whole file (LOAD) | Drive, Stock KERNAL, JiffyDOS | 9 | [SPEED](SPEED.md#loading-a-whole-file-load) |
| 319 | Reading a file a byte at a time (OPEN, CHKIN, CHRIN): SEQ, USR, any file | Question | 4 | [SPEED](SPEED.md#reading-a-file-a-byte-at-a-time-open-chkin-chrin-seq-usr-any-file) |
| 320 | JiffyDOS byte by byte: why so slow? | LOAD, READ PRG (CHRIN), READ SEQ, READ USR, WRITE SEQ, WRITE USR, SAVE | 5 | [SPEED](SPEED.md#jiffydos-byte-by-byte-why-so-slow) |
| 321 | Saving and writing | Operation | 5 | [SPEED](SPEED.md#saving-and-writing) |
| 322 | Directories | Operation | 6 | [SPEED](SPEED.md#directories) |
| 323 | VICE | Test (16 KB), (a) true drive emulation, 1541, (a) the same, 1581, (b) virtual device traps (`+drive8truedrive -virtualdev8`), a .d64, (c) the filesystem device on the serial bus (`-drive8type 0 -iecdevice8 -device8 1 -fs8 DIR`) | 9 | [SPEED](SPEED.md#vice) |
| 324 | Finding a place in a file (seeking) | Drive | 5 | [SPEED](SPEED.md#finding-a-place-in-a-file-seeking) |
| 325 | Patching in place | Drive, Block access (`#`, U1, B-P, U2), FIND OPEN ($18/$19) | 7 | [SPEED](SPEED.md#patching-in-place) |
| 326 | Patching in place | true drive 1541, true drive 1581, virtual drive (traps), .d64 / .d81, U64, 1541 JiffyDOS, U64, 1581 JiffyDOS, U64, sd2iec | 4 | [SPEED](SPEED.md#patching-in-place) |
| 327 | Opening a file |  | 4 | [SPEED](SPEED.md#opening-a-file) |
| 328 | It is probably not a crash | What you see, What it is, What to do | 5 | [VICE](VICE.md#it-is-probably-not-a-crash) |
| 329 | Fast or exact drives | Options, For | 2 | [VICE](VICE.md#fast-or-exact-drives) |
| 330 | The programs | Program, Bytes, Blocks, What | 20 | [SIZES](SIZES.md#the-programs) |
| 331 | What the shells and the core are made of | File, UBENCH, BENCH, MB64, AMON, IMON, XDOS64 | 42 | [SIZES](SIZES.md#what-the-shells-and-the-core-are-made-of) |
| 332 | Minibench's build options | Build, ROMFONT, SMALL, ULT_BUILTIN, Bytes, Blocks, Code + data, Font, BSS | 4 | [SIZES](SIZES.md#minibenchs-build-options) |
| 333 | Modules | Module, Bytes, Where it runs, In | 11 | [SIZES](SIZES.md#modules) |
| 334 | Modules | Routine, Bytes, For, What it does | 38 | [SIZES](SIZES.md#modules) |
| 335 | Modules | Routine, Bytes, For, What it does | 85 | [SIZES](SIZES.md#modules) |
| 336 | The programs | Program, Area, Left, Could move or be freed | 25 | [ROOM](ROOM.md#the-programs) |
| 337 | The shared areas | Area, Size, Left, Who, and when | 11 | [ROOM](ROOM.md#the-shared-areas) |
| 338 | The five tightest, and the cheapest win | Where, Left, Cheapest win, About | 4 | [ROOM](ROOM.md#the-five-tightest-and-the-cheapest-win) |
| 339 | Lines in memory, and our own LNKPRG | Routine, What | 5 | [INTERNALS](INTERNALS.md#lines-in-memory-and-our-own-lnkprg) |
| 340 | Lines in memory, and our own LNKPRG | Where, When | 3 | [INTERNALS](INTERNALS.md#lines-in-memory-and-our-own-lnkprg) |
| 341 | The undocumented routines used | Name, Address, For, Reads, Writes, Used by | 63 | [ROM](ROM.md#the-undocumented-routines-used) |
| 342 | By unit | Unit, Addresses, Bytes, What it does, Its RAM, Our entry points | 29 | [ROM](ROM.md#by-unit) |
| 343 | By program | Program, Routines, Zero page and low RAM | 48 | [ROM](ROM.md#by-program) |
| 344 | Memory (guesses, C64, at step 4's size) |  | 4 | [ALJABR64](ALJABR64.md#memory-guesses-c64-at-step-4s-size) |
| 345 | Decisions (the user, 2026-12-19: "Take both") | Question, Decided | 14 | [ALJABR64](ALJABR64.md#decisions-the-user-2026-12-19-take-both) |
| 346 | In order | Step, What, Size | 5 | [ALJABR64](ALJABR64.md#in-order) |
| 347 | Bank 1: the split | Bank 1, What | 3 | [C128](C128.md#bank-1-the-split) |
| 348 | What goes wrong in assembler | An example, What would have stopped it | 6 | [CLAY64](CLAY64.md#what-goes-wrong-in-assembler) |
| 349 | Libraries (proposed, not built) | Library, Who has it now, who would use it | 3 | [CLAY64](CLAY64.md#libraries-proposed-not-built) |
| 350 | Three ways to make a routine | For, Size, speed (guesses, hand-made assembler = 1) | 3 | [CLAY64](CLAY64.md#three-ways-to-make-a-routine) |
| 351 | The trial | By hand, CLAY64, Instructions run | 3 | [CLAY64](CLAY64.md#the-trial) |
| 352 | In order | Step, What, Decides | 3 | [CLAY64](CLAY64.md#in-order) |
| 353 | To decide | Question, Recommended | 4 | [CLAY64](CLAY64.md#to-decide) |
| 354 | What the first run64 has | Part, Where, What it is | 18 | [FROM-RUN64](FROM-RUN64.md#what-the-first-run64-has) |
| 355 | What to bring, and how | Part, Proposal, Why | 10 | [FROM-RUN64](FROM-RUN64.md#what-to-bring-and-how) |
| 356 | The command | Form, Does | 7 | [PATCH64](PATCH64.md#the-command) |
| 357 | Where patches can go | Area, Bytes, Free when, Watch | 7 | [PATCH64](PATCH64.md#where-patches-can-go) |
| 358 | The first patch files | File, Changes | 8 | [PATCH64](PATCH64.md#the-first-patch-files) |
| 359 | In order | Step, What | 4 | [PATCH64](PATCH64.md#in-order) |
| 360 | When it does not boot | Message, What it means, What to do | 4 | [RUN64](RUN64.md#when-it-does-not-boot) |
| 361 | The fast loader | Drive, What works, Expected (16 KB, from [SPEED.md](SPEED.md)) | 4 | [RUN64](RUN64.md#the-fast-loader) |
| 362 | Keys | Keys, What | 39 | [VI128](VI128.md#keys) |
| 363 | Patterns | Size, Has | 3 | [VI128](VI128.md#patterns) |
| 364 | What the network gives | Fact | 7 | [WWW64](WWW64.md#what-the-network-gives) |
| 365 | The protocol | The C64 sends, Contents, The proxy answers | 10 | [WWW64](WWW64.md#the-protocol) |
| 366 | The encoding of a screen | Byte, Then, Means | 16 | [WWW64](WWW64.md#the-encoding-of-a-screen) |
| 367 | Compression | A 38 × 22 screen of text, Bytes, Over the registers at 36,950 a second, At a tenth of that | 3 | [WWW64](WWW64.md#compression) |
| 368 | Drawing | Work, Cycles (estimates), At 1 MHz, PAL | 5 | [WWW64](WWW64.md#drawing) |
| 369 | Memory | Where, What (guesses) | 6 | [WWW64](WWW64.md#memory) |
| 370 | Links and forms | Key, Does | 9 | [WWW64](WWW64.md#links-and-forms) |
| 371 | Three views of a page | View, What, Key, Step | 3 | [WWW64](WWW64.md#three-views-of-a-page) |
| 372 | What run64 gets from it | Piece, Now, Who else, [NEEDS.md](NEEDS.md), Step | 9 | [WWW64](WWW64.md#what-run64-gets-from-it) |
| 373 | In order | Step, What, Size (guesses) | 7 | [WWW64](WWW64.md#in-order) |
| 374 | Decisions to take | Question, Recommended | 10 | [WWW64](WWW64.md#decisions-to-take) |
