# DESK: a desktop of icons

A shell for starting programs, as the Amiga's Workbench has icons: pictures made of PETSCII characters and colours, of any size, anywhere on the screen, on several pages. Lighter than Bench: no directory, no file handling. `DESK.R64`, version 0.01 (`cmds/desk.s`). Run it from Bench or type `DESK` in CLI; quitting goes back there.

## Using it

| | |
| --- | --- |
| a click, the cursor keys, the joystick | chooses an icon |
| two clicks, RETURN, fire | starts it |
| C | CLI; its X comes back here |
| another letter | the next icon whose name starts with it, on any page |
| a click on a tab or on the screen's left or right edge, 1-8, F3, F5, CRSR past the last icon | another page |
| dragging | moves the icon; onto a tab: to that page |
| C= + M | moves it with the cursor keys, over the side to the next page; RETURN ends |
| C= + A | adds an icon, from the list of the disk's programs; OTHER ... types a name (`9:GAME` for drive 9) |
| DEL, twice | takes the icon away; on an empty page, the page |
| C= + N, C= + R | a new page (up to 8), another name for this one |
| C= + S | saves the desk |
| C= + B, the `@` | feedback (development builds) |
| C= + Q, the close box | quits |

- A changed desk is **saved by itself** before a program starts and on quitting. When it cannot be (a protected disk) that is said, and the same key again goes on without.
- A program is looked for as in Bench and CLI: `C:`, `ACC:`, `APP:`, then home ([INSTALL.md](INSTALL.md#programs-in-folders)). Back from it, DESK shows the same page and icon; with an REU it comes from there.
- **Transitions**: pages slide in from their side; with xdos64 and an REU a program's start grows from its icon and the TV is switched on when DESK is back ([GUI.md](GUI.md#transitions-2026-12-12)). PREFS's EFFECTS turns them off.

## Icons

An icon is a resource line of its program ([RESOURCES.md](RESOURCES.md)): **4352** ($1100) as it is, **4353** when chosen. Without a 4353 the chosen icon is drawn in one colour. A program without any gets the general picture. The text after `%` is the picture, cell by cell:

| | |
| --- | --- |
| `/` | the next row |
| `#7` | the colour, `0`-`9`, `A`-`F` |
| `[` `]` | reversed on, off |
| `.` | a cell left out: the desk shows |
| `^A` `_A` | the graphic on SHIFT + A, on C= + A |
| `'A` | the character itself, for one with a meaning here |
| a space, any other | itself |

The colour and `[` go on over the rows. At most 12 by 10 cells; the ROM's upper case and graphics set.

```
4352 %#8[      /      /#9 ]_I_I_I_I[ /
```

Sources: `data/apps/NAME.r64.txt` (in the program), `data/icons/` (general ones, and those of programs with no room for their own: KLING, MIDIPLAY, or no `.R64`: Bench, CLI, the demos). See one: `python3 tools/icons.py --png OUT.png CHARGEN FILE.txt`.

## Files

Both are resource files, next to `-APPS`:

- **`-ICONS`**: every program with an icon, `^*://:NAME.R64` and its `%` lines. DESK reads it only for the list, so no program is opened to find its icon. `UPDATEDB` makes it again with `-APPS`; an entry whose program has no icon in its file is kept.
- **`-DESK`**: the desk. `:NAME` a page, then for each of its icons `^` what it starts (arguments too), `@XX,YY NAME` and its pictures, copied in: DESK starts with this one small file. INSTALLER never writes over it. As it comes: `data/icons/desk.txt`.

Limits: 8 pages, 64 icons, 11.5 KB of lines.

**The shell at start**: PREFS, SHELL AT START, DESK (PREFS 0.16).

## FLY, a trial

`cmds/fly.s`, 0.01 (2026-12-31): DESK with one level above its pages, to play with; what is liked goes into DESK, and FLY goes. `FLY` in CLI, or FLY in Bench. Its desk is **`-FLY`** (as it comes: `data/icons/fly.txt`), so your `-DESK` stays as it is. All is as in DESK but:

| | |
| --- | --- |
| the left arrow, STOP, the right button | up to the groups: a box for each page; a click, RETURN or 1-9 goes into one |
| a click at the screen's edge, where the pointer is an arrow; CRSR past the last icon | the group on that side: left, right, above, below, as the boxes lie, three to a row |

A group grows out of its box and shrinks back into it. Limits: 9 pages, 64 icons, 9.5 KB of lines.

## Later

- PREFS's SCAN making `-ICONS` too (it has no room now).
- An icon editor. Icons for disks and folders, opening Bench there.
