# Documentation

Sonido64, a SID sound effect editor for the Commodore 64, and the small system around it: Minibench and imon (shells), CHOOSE (a file chooser), and the planned text editor txed64. Back to the [project page](https://github.com/lacanoid/sonido64/blob/main/README.md) (download, building, keys, changelog).

## Programs

| Program | Status | Read |
| --- | --- | --- |
| **Sonido64**, the sound effect editor | working | [SPEC.md](SPEC.md): the effect format, the sound driver, what the editor does · [FILES.md](FILES.md): its table and export files · keys: [project page](https://github.com/lacanoid/sonido64/blob/main/README.md#keys) |
| **Minibench** (mb64), a shell with a file list | working | [MINIBENCH.md](MINIBENCH.md): use, directories, settings · [RUNNING.md](RUNNING.md): how it runs a program and comes back |
| **imon**, a command-line shell | working, small | [SHELL.md](SHELL.md#imon) |
| **xdos64**, the core: the nucleus at $CF00, the Ultimate library under the KERNAL | working, small | [XDOS.md](XDOS.md) |
| **CHOOSE**, a file chooser command | working | [SHELL.md](SHELL.md#commands) · [GUI.md](GUI.md#choosing-a-file) |
| **txed64**, a text and BASIC editor | first version (0.02) | [EDITOR.md](EDITOR.md) |

## Conventions for every program

So that someone who knows one program knows them all:

- [GUI.md](GUI.md): **user interface abstractions**: the screen, colours, fonts, controls, keys used everywhere, input devices, typing a name, choosing a file, selections and the clipboard.
- [SYS.md](SYS.md): **system abstractions**: ROM names, memory (the TPA, KEEP, the core, capabilities), starting and quitting, interrupts, files and drives, file types and names, the keyboard, versions and builds.
- [SHELL.md](SHELL.md): **shells**: the launcher they share, arguments, coming back from a program, commands.
- [FONT.md](FONT.md): the chars14_mac font: ink and paper, the interface pieces.
- [GLYPHS.md](GLYPHS.md): the interface symbols by function, compared across ASCII, PETSCII (graphics and text), chars14_mac and Apple's MouseText, with a symbolic name for each and pictures of the characters.
- [SIZES.md](SIZES.md): the sizes of the programs, of Minibench's build options and of the modules (made by `make sizes`).

## Where to start

- **Commands and apps** (planned): [COMMANDS.md](COMMANDS.md): lists of what a shell and the desktop can run, as text; file specs (`8://BIN/:INFO`); our own LNKPRG.
- **On the disk:** a short user's manual in text files, `MANUAL.TXT` and the others it lists (sources in `data/manual/`); open them from Minibench.
- **To use Sonido64:** the [project page](https://github.com/lacanoid/sonido64/blob/main/README.md) (download, keys), then [SPEC.md](SPEC.md) section 1 for what the fields mean.
- **To use the shells:** [MINIBENCH.md](MINIBENCH.md), then [SHELL.md](SHELL.md).
- **To write a program that fits in:** [GUI.md](GUI.md), [SYS.md](SYS.md), [SHELL.md](SHELL.md) (what a program does to fit in).
- **To work on the code:** [CLAUDE.md](https://github.com/lacanoid/sonido64/blob/main/CLAUDE.md) (the rules and the layout of the repository), then the file for the program.

## Pictures

Screenshots are in [img/](img/).
