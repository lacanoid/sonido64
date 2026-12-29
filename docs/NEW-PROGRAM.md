# A new run64 program: start here

For anyone, person or agent, who makes a program for run64 in a project of their own. This page is enough to begin; the links are for when you get there. The project: https://github.com/lacanoid/sonido64.

**run64** is a small system for the Commodore 64: shells (Bench with a mouse, CLI with commands), a core in memory (xdos64), and apps that look and behave alike. Your program is one of them: started from a shell, on the system's screen and keys, and the machine given back when it ends.

## Ground rules

- **Your code stays in your project.** Read a checkout of run64, do not change it. What should be in run64 itself, say so in your report.
- **No downloads, no network scans, no copied code, tunes or fonts** unless the user agreed to it. The user tests on the real machine and says when to commit.
- **Other agents run on this Mac.** Stop only what you started, by its process id.
- "Should" from the user is a requirement, "could" a suggestion.

## Read before you need it

| When you | Read |
| --- | --- |
| test in VICE | [VICE.md](VICE.md) |
| write for the Ultimate 64, or send to the user's | [U64.md](U64.md) |
| choose keys, draw a screen, ask something | [GUI.md](GUI.md#keys-used-everywhere), [C= + key](GUI.md#c--key-the-program-wide-commands) |
| need the ROM, the machine's kind, your letters | [SYS.md](SYS.md) |
| need memory, zero page, the REU | [MEMORY.md](MEMORY.md), [XDOS.md](XDOS.md) |
| open files, read the keyboard | [DEVICES.md](DEVICES.md), [FILEAPI.md](FILEAPI.md), [SPEED.md](SPEED.md) |
| take arguments, start a program, come back | [SHELL.md](SHELL.md) |

## Begin with the starter

[`starter/`](../starter/) is a whole small program: a title bar, a button, the status line, a frame loop, a file name taken from the command line, a clean end. Copy the folder and build it:

```
cp -R RUN64/starter myprogram
cd myprogram
make RUN64=/path/to/sonido64         # build/starter.prg and build/starter.d81
make RUN64=/path/to/sonido64 test    # runs it in VICE: build/shot.png
```

It needs `ca65` and `ld65` (cc65), Python 3 and VICE. Put your work where it says `YOURS`. It links with `cmds/cmds.cfg`: 8 KB of code from $0801, variables from $2801; a larger program brings a config of its own. A bigger example: the table in [APPS.md](APPS.md#1-start-from-an-example).

Written in something other than ca65? Keep the outside the same: the `SYS` line, the letters, the memory, the clean end.

## What makes it a run64 program

| | |
| --- | --- |
| **File** | `NAME.R64`, a PRG at $0801, line 10 its `SYS`. The lines after it (`REMX`) say its title and the extensions it opens, so RETURN on a document in Bench starts it ([RESOURCES.md](RESOURCES.md#program-files-app)) |
| **Letters** | `prog_info "+PNCEIDAK #T"`: what it can do, needs (`!R` a REU) and writes. Be honest: the shells rely on them ([SYS.md](SYS.md#the-letters)) |
| **Memory** | yours: $0801-$9FFF, $A000-$BFFF with BASIC out (`#B`), zero page $02-$8F. **Never** $0110-$013E, $0334-$03FB, $CC00-$CFFF. $C000-$CBFF only with `#E` ([MEMORY.md](MEMORY.md)) |
| **REU** | shared. Programs keep things there, so no fixed addresses: a partition by name, or what xdos64 gives ([XDOS.md](XDOS.md#partitions)). Say so when there is none |
| **Start, end** | `jsr sys_init` first, `jmp sys_quit` last ([app.inc](../common/app.inc)): screen, IRQ, SID and colours come back by themselves. The NMI vector and other chips you changed are yours to give back |
| **ROM addresses** | by name, from [`sys.inc`](../common/sys.inc); no bare numbers |
| **Machines** | PAL and NTSC, 1 MHz and a fast U64: time by the raster, never by counting loops |

## How it looks and behaves

- One window: title bar on row 0 with the close box, buttons below, status line on row 24. Black text on coloured paper, colours by meaning (`COL_PAPER`, `COL_KEY`), light and dark ([GUI.md](GUI.md)).
- **Keys**: cursor keys move, RETURN does, RUN/STOP cancels or stops, C= + Q quits, C= + O and C= + S open and save. The joystick (port 2) acts as the cursor keys.
- A toggle is one button, lit when on. Leave a space between different things on the screen.
- The mouse is a 1351 in port 1 (`common/ports.inc`). Everything works without it.
- Messages and questions go on the status line, in few words.

## Files

- From the drive it was started from (`FA`, 8 if lower), drives 8 to 11; paths as `//FOLDER/:NAME`.
- Through the KERNAL only. JiffyDOS and the Ultimate are fast already, and a fast loader of your own breaks on their drives. LOAD whole files; byte by byte is slow ([SPEED.md](SPEED.md)).
- Read the drive's answer after each command, and show its words.
- A format of your own: a signature, a version, unknown versions refused, one page that describes it.

## C128 mode, and the network

- **A program for C128 mode** (the starter is for the C64): at $1C01 with a `SYS` line; it leaves $0136-$013E and $0B00-$0BFF alone (the preferences; the shell's launcher and its data), and at the end puts back the MMU, the zero page it used and the VDC, so CLI128 comes back. Bank 1 is free while it runs; from $C000 it is meant for the system later ([C128.md](C128.md#bank-1-the-split)).
- **Something from the internet** comes through [cbmproxy](https://github.com/lacanoid/cbmproxy), on a computer at home, not from the C64 alone: frames over TCP, a length (2 bytes, low first, without these 4), a type, a sequence number, at most 1024 bytes of contents ([WWW64.md](WWW64.md#the-protocol)). A file format that is a row of such pieces works from a disk and from the proxy alike.

## If others could use part of it

Split that part off: a decoder, a player, a parser as a routine with no screen, keys or files of its own. Its caller says where the data is, where the result goes and which zero page it may use. Then Bench, CARDS or the browser can have it too.

## Testing in VICE

[VICE.md](VICE.md) before the first run, all of it: it is short, and it saves days ([U64.md](U64.md): the same for the Ultimate 64). The most important:

- **It is hardly ever a crash.** Exit code 137 or 143 means somebody stopped it. A screen that is not yours means two runs on one port.
- **Use `tools/vicetest.py`**: it finds a free port, types keys, reads memory by label, makes pictures. Always with a limit (`alarm`), `</dev/null`, and your own copy of the disk.
- **Never `pkill` or `killall`.** A VICE without `-binarymonitor` is the user's.
- Two or three runs at a time.
- Look at the picture yourself before you say it works.

```
perl -e 'alarm 60; exec @ARGV' python3 -u RUN64/tools/vicetest.py \
  /Applications/vice-x86-64-sdl2-3.10/bin/x64sc build/hello.prg - \
  "pal,nowait,rom,-warp,-drive8type,1581,+drive8truedrive,-trapdevice8,-8,COPY.d81" \
  'wait 4;key LOAD"CLI",8\r;wait 6;key RUN\r;wait 8;key MYPROG "FILE"\r;wait 6;png a.png' </dev/null
```

(`hello.prg`: any small program; `COPY.d81`: a copy of run64's main disk with your `myprog.r64` written on it.) That tests what matters most: started from a shell, with a file, and back in the shell after quitting. Then the same with `ntsc`.

**VICE cannot show** the Ultimate, its turbo, JiffyDOS, folders on real drives, how it sounds. Those are for the user: list them, do not call them tested.

## What to hand over

1. The program, a disk image with it and a sample file, its version on the screen.
2. Its size, its memory and zero page, what it needs, how fast it is.
3. A page about it: what it does, its keys, its file format.
4. What was tested and how, what was not, and what in run64 got in your way.
