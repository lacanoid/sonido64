# Glossary

The words these docs use for the system's parts, each with where it is explained. Pictures and tables are listed in [FIGURES.md](FIGURES.md).

| Word | Meaning | Read |
| --- | --- | --- |
| **CLI** | the bigger command-line shell: imon built with CLI, its commands from its program file CLI.APP; carries xdos64's REU part | [CLI.md](CLI.md#cli) |
| **.APP** | a program file: a resource saying how a program is run, what it needs and opens, and its own lines (CLI's commands) | [RESOURCES.md](RESOURCES.md#program-files-app) |
| **.R64** | an app made for run64, to be clicked: the program with its resource lines inside (title, what it opens), as REMX lines (`REM` and `X`, [RESOURCES.md](RESOURCES.md#the-line-format-remx)) after its `SYS` line; found by its name alone (`MIDIPLAY` runs `MIDIPLAY.R64`) | [RESOURCES.md](RESOURCES.md#program-files-app) |
| **assign** | a name standing for a drive and directory (`SYS:`), as on AmigaDOS | [COMMANDS.md](COMMANDS.md#file-specs-and-assigns) |
| **back button** | the navigation bar's button at the left: `←` and the level above | [GUI.md](GUI.md#the-navigation-bar-row-1-levels-and-the-way-back) |
| **base32** | how a resource writes bytes as text: `A`-`Z`, `2`-`7` | [RESOURCES.md](RESOURCES.md#binary-data-as-text-base32) |
| **block** (REU) | something kept in the REU under a name: a program, a shell | [XDOS.md](XDOS.md#the-ebr) |
| **BUF** | BASIC's input buffer: where a shell leaves a program's command line | [SHELL.md](SHELL.md#arguments) |
| **button bar** | row 23: the screen's buttons, each with a key | [GUI.md](GUI.md#the-screen) |
| **capabilities** | bytes in the nucleus saying what the machine has (REU, Ultimate, drives) | [SYS.md](SYS.md#capabilities) |
| **chars14_mac** | our font: black ink on a paper colour per cell | [FONT.md](FONT.md) |
| **close box** | the title bar's `*` at the left: a click quits | [GUI.md](GUI.md#the-title-bar-row-0) |
| **command interface** (UCI) | the Ultimate's interface for programs: its DOS, its drives, its clock | [XDOS.md](XDOS.md#the-ultimate-library) |
| **core** | what stays resident between programs: xdos64 | [XDOS.md](XDOS.md) |
| **CORE, NUCLEUS, UNDERKERNAL** | named memory areas the core uses | [MEMORY.md](MEMORY.md#named-areas) |
| **defined command** | a command of CLI's made from a line of CLI.APP | [COMMANDS.md](COMMANDS.md#defined-commands) |
| **drive U** | the Ultimate's own file system (SD card, USB), in Minibench until 0.78; now its software IEC drive shows it | [MINIBENCH.md](MINIBENCH.md#directories) |
| **EBR** | the expansion boot record: the REU's last page, its partitions and blocks | [XDOS.md](XDOS.md#the-ebr) |
| **effect** | a sound: rows of 12 bytes played by the sound driver | [SPEC.md](SPEC.md#1-the-effect-format-12-bytes-per-row) |
| **full screen** | C= + F: the program's own view alone | [GUI.md](GUI.md#c--key-the-program-wide-commands) |
| **glyph** | a symbol of the interface (arrow, check box) by function, for each font | [GLYPHS.md](GLYPHS.md) |
| **header** | row 1: where we are; the navigation bar | [GUI.md](GUI.md#the-screen) |
| **imon** | the small command-line shell | [CLI.md](CLI.md#imon) |
| **sound driver** | `apps/kling/sound.s`, which plays every effect; a small build (`SND_SMALL`) in xdos64 | [SPEC.md](SPEC.md#2-the-sound-driver) |
| **KEEP** | the memory where a shell keeps its state while a program runs | [RUNNING.md](RUNNING.md#memory-the-shell-keeps) |
| **launcher** | the small code that runs a program and brings the shell back | [SHELL.md](SHELL.md#the-launcher) |
| **memory model** | where a program runs and what it may use | [MEMORY.md](MEMORY.md#memory-models-where-a-program-runs) |
| **Minibench** | the desktop: the files on a drive, as a list | [MINIBENCH.md](MINIBENCH.md) |
| **navigation bar** | the header of a program with levels: the back button, the level shown | [GUI.md](GUI.md#the-navigation-bar-row-1-levels-and-the-way-back) |
| **nucleus** | the core's resident page at $CF00: a signature, the launcher | [XDOS.md](XDOS.md#the-nucleus-cf00) |
| **partition** (REU) | a named range of the REU's pages; xdos64's is XDOS | [XDOS.md](XDOS.md#partitions) |
| **resource** | data kept as numbered text lines, like a BASIC program | [RESOURCES.md](RESOURCES.md) |
| **REU** | RAM Expansion Unit: memory the core keeps programs and shells in | [XDOS.md](XDOS.md#the-reu) |
| **RXLIB** | the REU's code, kept in the REU and run in a window under the KERNAL | [XDOS.md](XDOS.md#the-reus-code) |
| **shell** | a program that starts other programs and comes back after them | [SHELL.md](SHELL.md#what-a-shell-is) |
| **signature** | bytes that say a part is there (`XD` the nucleus, `XU` the stub) | [XDOS.md](XDOS.md#the-nucleus-cf00) |
| **.SN64** | a KLING sound table file | [FILES.md](FILES.md#table-file-usr) |
| **status line** | row 24: status, messages, questions | [GUI.md](GUI.md#the-status-line-row-24-status-messages-questions) |
| **stub** | the core's entry at $CE00: a call (`xcall`) goes through it | [XDOS.md](XDOS.md#memory) |
| **tab bar** | row 23 of a program with views: one tab each | [GUI.md](GUI.md#the-tab-bar-row-23-a-programs-views) |
| **theme** | the interface's colours by function (`COL_BTN`, `COL_SEL` ...) | [GUI.md](GUI.md#colours) |
| **title bar** | row 0: the close box, the program's name, stripes | [GUI.md](GUI.md#the-title-bar-row-0) |
| **txed64** | the text and BASIC editor | [EDITOR.md](EDITOR.md) |
| **Ultimate** | the Ultimate 64 / 1541 Ultimate: its drives, its file system, its command interface | [XDOS.md](XDOS.md#the-ultimate-library) |
| **window** (REU) | $F100-$FEFF, lent to the REU's code for one call | [XDOS.md](XDOS.md#the-reus-code) |
| **work area** | rows 2-22: the program's own view | [GUI.md](GUI.md#the-screen) |
| **xdos64** | the core: nucleus, stub, the Ultimate library, sounds, the REU | [XDOS.md](XDOS.md) |
