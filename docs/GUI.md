# The user interface of our C64 programs

How the programs made here (Sonido64, Minibench, and those to come, such as the [text editor](EDITOR.md)) look and behave, so that someone who knows one knows them all. Most of it is already built in Sonido64 and Minibench; where something is still only an aim, it says so.

## Principles

- **Direct and visible.** What can be done is on the screen: the buttons name the actions, the chosen item is lit, the state is shown (the drive, the machine, the version). No hidden modes; when there is a mode (picking a target), the pointer and a message say so.
- **Every way of working, always.** Keyboard, joystick and mouse all work, at the same time, without settings. The program starts without a mouse and notices one when it moves.
- **Keyboard first.** Every action has a key, and the key is shown in its button. The mouse and the joystick add to the keys; nothing needs them.
- **Immediate.** A change takes effect at once (Sonido64 plays every change); there is no "apply". Undo is offered where it is cheap (revert, A/B slots).
- **Forgiving.** Leaving with unsaved work asks first ("save changes?"). Deleting one item happens at once; deleting many (CLEAR) is a separate, named action.
- **A good citizen.** A program takes the machine as it finds it and gives it back on quitting, so a shell (Minibench, run64's loader) or BASIC carries on: see [RUNNING.md](RUNNING.md).
- **Modern where it helps, C64 where it fits.** The model is a 2026 desktop program in 40 × 25 characters: a window with a title bar and a close box, buttons, lists, a pointer. But it stays a C64 program: the cursor keys, RUN/STOP, the drive's own error messages, the C= key.

## The screen

A 40 × 25 text screen, laid out as one window:

| Row | What |
| --- | --- |
| 0 | the top line: the window's title bar (below) |
| 1 | a header: where we are (`DRIVE 8  GAMES  #8:0`, the effect being edited) |
| 2 ... | the work area: lists, fields, panels |
| 23 (or 21-23) | the buttons |
| 24 | the bottom line: status, messages, questions (below) |

The border is grey, plain cells are white, text is black. The version on screen goes up with every build.

### The top line: the title bar

The screen is a window, and its top line is the window's bar, as on an Amiga or a Mac:

```
o MINIBENCH  V0.07 =====================
```

- **The close box** (optional), at the left: a click quits, as C= + Q does. A program that is the machine's shell leaves it out (Minibench by default).
- **A space**, then **the title**: the program's name and version, or what is open in it (a file name, with a mark for unsaved changes in an editor).
- **Stripes** from after the title to the end of the line.

Nothing else goes there, so it reads the same in every program.

### The bottom line: status, messages, questions

One line with three uses, in this order of precedence:

- **A question**, until it is answered: the question and its answers as buttons, each with its key (`SAVE CHANGES?  YES  NO  CANCEL`). Nothing else happens until it is answered or cancelled (RUN/STOP).
- **A message**, for a few seconds, in yellow: the result of an action (`COULD NOT MOUNT 90,DRIVE NOT PRESENT`), a hint (what to pick), a drive's error exactly as the drive gives it (`62,FILE NOT FOUND,00,00`). A message covers the whole line; then the status comes back.
- **The status**, otherwise: the state on the left (blocks free and files, the drive, PAL/NTSC, free memory) and the machine in the right corner (`C64`, `64U`).

## Colours

All colours are in one file, [common/theme.inc](../common/theme.inc), so every program can be restyled at once. Each colour has a meaning, not a place:

| Name | Colour | Meaning |
| --- | --- | --- |
| COL_INK | black | all text (the background colour, $D021) |
| COL_FRAME | grey | the border |
| COL_PAPER | white | plain text |
| COL_SEL | cyan | the chosen item: effect, field, file, the current drive's button |
| COL_BTN | light grey | buttons |
| COL_KEY | light blue | the character of a button that is its key |
| COL_EDIT | yellow | a value being typed; messages |
| COL_POINTER | red | the mouse pointer (arrow) |
| COL_HAND | orange | the pointer while picking a target (hand) |
| COL_TRACE | blue | traces in a display (Sonido64's scope) |

## Characters

The custom font [chars14_mac](FONT.md) (in the spirit of Apple's MouseText) gives the window pieces: the close box, title-bar stripes, check boxes, radio buttons, scroll arrows, a folder, lines. It is stored "paper bits set", so every cell has its own paper colour from colour RAM and the ink is black everywhere: a highlight is a different paper colour, not reverse video. A program draws its own symbols into the font's spare codes ($E0-$FF): Sonido64's waveforms, Minibench's document and disk icons.

**With the ROM font** (where 2 KB for a font is too much, as in the editor): keep the same layout and meanings, using what the ROM has. Reverse video stands in for paper colour (a button or the chosen line is reversed text in its colour), PETSCII graphics for the window pieces (a bar of `▀` or reversed spaces for the title bar, `▲` `▼` style arrows from the graphic characters). The colours keep their meanings.

## Controls

**Buttons**: a word with a space on each side, light grey; its key character light blue (normally the first letter: ` RUN `, ` LIST `). A button that shows a state is lit cyan when on (the current drive). Buttons for alternatives sit side by side with no gap (` 8  9  10  11 `). Clicking a button and pressing its key do the same.

**Lists**: one item per row, the chosen one lit cyan across the row. Small icons left of the names where they help (folder, program, disk, document). The last column holds the scroll arrows, both shown whenever the list is longer than the screen. Keys: CRSR up/down one item, CRSR left/right or F3/F5 a page, HOME the first item. Mouse: click chooses, double-click opens or runs, the arrows scroll. Joystick: up/down choose, fire opens or runs.

**Fields** (Sonido64): one per line, the value as hex and as a readable unit (Hz, ms, %). CRSR up/down choose the field, left/right change the value (bigger steps with SHIFT); hex can be typed. Mouse: click a field, then drag left/right with the button held (small steps first, bigger the further). Switches are check boxes or radio buttons, toggled by a click.

**Messages and questions**: on the bottom line (above).

**Picking** (a target for an action: a slot to store into, the next effect of a chain): the pointer becomes an orange hand and a message says what to pick; a click picks; a key cancels.

## Keys used everywhere

| Key | Meaning |
| --- | --- |
| CRSR keys | move; left/right also change a value |
| RETURN | open, run, play with the chain |
| HOME | the first item |
| F3 / F5 | a page up / down (F1, F7 for the program's own uses) |
| DEL | back up, or delete what is chosen (as fits the program) |
| RUN/STOP | cancel; held while a program ends: stay in BASIC |
| a button's key | that button |

### C= + key: the program-wide commands

The C= key is the modifier for commands that work the same in every program, as the command key on a Mac or Ctrl on a PC, with the same letters:

| Keys | Command |
| --- | --- |
| C= + Q | quit (asks first when there are unsaved changes) |
| C= + O | open: load a file |
| C= + W | close what is open (asks first when there are unsaved changes) |
| C= + N | new: start an empty one |
| C= + S | save |
| C= + X | cut |
| C= + C | copy |
| C= + V | paste |
| C= + Z | undo |

A program uses those that fit it and gives nothing else these keys. Built so far: C= + Q (Sonido64; Minibench when MB_QUIT is set). Sonido64 loads and saves with L and S: to move to C= + O and C= + S. (With C= held, GETIN gives the key's graphic character: C= + Q is $AB.)

## Input devices

- **Keyboard**: the KERNAL's scan, read with GETIN; held keys repeat.
- **Mouse**: a 1351 in port 1, proportional mode (the SID's POT registers, read once a frame). A hardware sprite pointer, kept inside the screen. Left button clicks; right button is a second action (Sonido64: stop). It must not disturb a joystick in port 1 when no mouse is there.
- **Joystick**: port 2, or port 1 until a mouse is seen. Directions repeat while held; fire is the main action.

The shared code for all three is in `common/ports.inc`.

## Disks

- Use the drive the program was loaded from ($BA; 8 if lower), and let the user change it (Minibench's drive buttons).
- After every command, read the drive's error channel; show any error as the drive gives it.
- On drives with directories (sd2iec, CMD, the Ultimate), go into directories and disk images with `CD:`, back with `CD←` (Minibench's PARENT).

## Shared code and building blocks

`common/`: `sys.inc` (the ROM entry points and system variables the programs use) and `rom.inc` (the full reference they are taken from, documented and undocumented apart), `theme.inc` (colours), `font.inc` (font codes, the `fcode` and `stext` macros for text in the source), `text.inc` (writing text and numbers to the screen), `ports.inc` (the control ports, mouse movement, the pointer). A new program starts from these and from the layout above.

## Aims not yet reached

- One way to ask a question and to type a name (Sonido64 and Minibench each have their own).
- The C= + key commands in every program (only C= + Q so far).
- Help on screen: a key that shows all keys.
- A short sound for a click or an error, as an option (Sonido64 has the driver).
- The same look with the ROM font, worked out once in `common/` for programs that cannot spare the font's 2 KB.
