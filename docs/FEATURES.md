# Features

What run64 can do that a C64 usually does not, the fanciest first. Each line links to its page; what a feature needs is said where it needs more than a plain C64.

## The showpieces

1. **Freeze any program and carry on later.** CTRL + RESTORE puts the whole running machine into the REU and brings the shell back; TASKS resumes it exactly where it was. Needs xdos64 and an REU. [SUSPEND.md](SUSPEND.md)
2. **Up to 24 voices.** The sound apps find every SID in the machine, up to eight, and play on all of them: MIDI files, layered and chained instruments, a live organ, the deep note. [SOUND.md](SOUND.md), [DEEPNOTE.md](DEEPNOTE.md)
3. **Ten languages on the machine itself**, most behind one editor: FORTRAN, COBOL, APL, FORTH, SNOBOL, PROLOG, xBase, compiled BASIC, an assembler and symbolic math. Several make stand-alone programs. [LANGUAGES.md](languages/LANGUAGES.md)
4. **Algebra, not just arithmetic.** ALJABR64 expands, differentiates, integrates and solves on a worksheet, with exact numbers. [ALJABR64.md](languages/ALJABR64.md)
5. **The C64 as a live instrument.** ORGEL: a piano, an organ's two manuals, accordion basses or a Jankó keyboard under your fingers, with an arpeggiator, a sequencer, drums, and the chord you hold named and written on a staff. [ORGEL.md](ORGEL.md)
6. **An additive synthesizer.** HARMONIX: sixteen harmonics as an organ's drawbars, each a SID voice with its own envelope, and 128 instruments. [HARMONIX.md](HARMONIX.md)
7. **A music course as a game.** Forty lessons on stacks of cards, from pitch to writing a tune, with exercises, points, stars and best scores. [LESSONS.md](LESSONS.md), [CARDS.md](CARDS.md)

## Making sound

8. **MIDI files, played properly**: a library of instruments, seeking, a keyboard or staff per voice, the harmony named as it plays. Files stay in the REU, so they load again at once. [MIDI.md](MIDI.md)
9. **A drum machine whose drums you design**, with 48 ready patterns in ten meters, random beats and kits, and songs. [DRUM.md](DRUM.md)
10. **An instrument editor** (KLANG) and **a sound effect editor** (KLING), whose small sound driver a game can use as it is. [KLANG.md](KLANG.md), [SPEC.md](SPEC.md)
11. **Music written as text**: MULANG turns it into MIDI files, on the PC. [MULANG.md](languages/MULANG.md)

## The desktop and the shells

12. **Programs come back.** Quit any program, even one that ends in an error, and the shell is there again, in the same folder with the same file chosen. [RUNNING.md](RUNNING.md)
13. **Documents open in their app.** Pick a file and the program that claims its type starts with it. New programs announce themselves; nothing is set up by hand. [MINIBENCH.md](MINIBENCH.md), [RESOURCES.md](RESOURCES.md)
14. **A desktop of icons**, on several pages, dragged with the mouse, in PETSCII. [DESK.md](DESK.md)
15. **A Mac-like interface everywhere**: its own font, windows, menus, sliders, toggles, a file chooser and a 1351 mouse, with the same keys in every program. The joystick works as the cursor keys. [GUI.md](GUI.md)
16. **Every click has a sound**, by meaning: chosen, opened, refused. [XDOS.md](XDOS.md#the-sound-driver)
17. **A clipboard between programs**, text and other kinds. [CLIPBOARD.md](CLIPBOARD.md)
18. **A command line that speaks your dialect**: AmigaDOS's words at first, others defined in a file; patterns, batch files. [CLI.md](CLI.md), [COMMANDS.md](COMMANDS.md)

## Starting up

19. **A boot cartridge with a menu.** KICK64 looks at every drive, shows its type and its disk, and lists what can be started, run64, C64 OS, GEOS or a disk's own program, one key each. Your own lines come from a small text file. It survives resets and leaves nothing behind. [CARTRIDGE.md](CARTRIDGE.md)
20. **Patched ROMs that survive a reset.** PATCH64 copies BASIC and the KERNAL to RAM and applies patch files: colours, the banner, the default drive; it can write a patch from what you changed. [PATCH64.md](PATCH64.md)
21. **Disks that start themselves** on a C128, or on a C64 with KICK64: DISKUTIL writes the boot block. [DISKUTIL.md](DISKUTIL.md#bootblock)

## Disks and files

22. **A disk utility with undo.** Drag files into order, sort, repair, label, see the disk's map; the last change can be taken back (with an REU). [DISKUTIL.md](DISKUTIL.md), [DUP.md](DUP.md)
23. **Names for places.** `M:` can be a drive, a folder, or several folders searched in turn, as on the Amiga and VMS. Needs xdos64 and an REU. [FILEAPI.md](FILEAPI.md)
24. **An installer** that copies the system to a folder on a big drive, checks each file and runs from there. [INSTALL.md](INSTALL.md)
25. **Folders on plain disks**: separators in the directory open and close like folders. [MINIBENCH.md](MINIBENCH.md)

## On an Ultimate 64

26. **Up to 64 MHz, only when it is safe**: a program marked as fit for it gets the U64's full speed (48 MHz, an Elite-II 64), the rest run at 1 MHz. [SYS.md](SYS.md)
27. **The network**: look up names, ping, finger, whois. [NETUTIL.md](NETUTIL.md)
28. **The Ultimate's own clock, drives and colours**: the time in ALARM CLOCK, its files in the shell, its palette edited live. [PALETTE.md](PALETTE.md)

## Tools and toys

29. **An RPN calculator** with scientific functions, statistics, 64-bit integers and keystroke programs. [CALC.md](CALC.md)
30. **Regular expressions** for the programs to share. [REGEX.md](REGEX.md)
31. **vi on the C128's 80 columns.** [VI128.md](VI128.md)
32. **Demos**: 32 balls on a Lissajous curve, each with its own voice while there are voices; the planets where they are today; balloons to inflate; raster effects written as data. [RASTER.md](RASTER.md), [SPRITES.md](SPRITES.md)
33. **An alarm clock** with six faces, from words to falling sand.

## Behind the scenes

34. **A core of about half a kilobyte** that stays while programs come and go; the rest lives under the KERNAL and in the REU. [XDOS.md](XDOS.md)
35. **Reports from the real machine**: checklists ticked off on the C64 and one-line feedback with the screen, sent over the network. [CHECKLIST.md](CHECKLIST.md), [FEEDBACK.md](FEEDBACK.md)
36. **A language of its own to write programs in**, CLAY64, measured against assembler. [CLAY64.md](languages/CLAY64.md)

What comes next is in [ROADMAP.md](ROADMAP.md).
