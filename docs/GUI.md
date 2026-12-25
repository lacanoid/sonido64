# User interface abstractions

How the programs made here (KLING, Minibench, and those to come, such as the [text editor](EDITOR.md)) look and behave, so that someone who knows one knows them all. What lies under the screen (the ROM, memory, starting and quitting, files and drives) is in [SYS.md](SYS.md), the system abstractions. Most of it is already built in KLING and Minibench; where something is still only an aim, it says so.

## Principles

- **Direct and visible.** What can be done is on the screen: the buttons name the actions, the chosen item is lit, the state is shown (the drive, the machine, the version). No hidden modes; when there is a mode (picking a target), the pointer and a message say so.
- **Every way of working, always.** Keyboard, joystick and mouse all work, at the same time, without settings. The program starts without a mouse and notices one when it moves.
- **Keyboard first.** Every action has a key, and the key is shown in its button. The mouse and the joystick add to the keys; nothing needs them.
- **Immediate.** A change takes effect at once (KLING plays every change); there is no "apply". Undo is offered where it is cheap (revert, A/B slots).
- **Forgiving.** Leaving with unsaved work asks first ("save changes?"). Deleting one item happens at once; deleting many (CLEAR) is a separate, named action.
- **A good citizen.** A program takes the machine as it finds it and gives it back on quitting, so a shell (Minibench, run64's loader) or BASIC carries on: see [RUNNING.md](RUNNING.md).
- **Modern where it helps, C64 where it fits.** The model is a 2026 desktop program in 40 × 25 characters: a window with a title bar and a close box, buttons, lists, a pointer. But it stays a C64 program: the cursor keys, RUN/STOP, the drive's own error messages, the C= key.

## The screen

A 40 × 25 text screen, laid out as one window:

| Row | What |
| --- | --- |
| 0 | **the title bar** (below) |
| 1 | **the header**: where we are (`DRIVE 8  GAMES  #8:0`, the effect being edited); in a program with levels, **the navigation bar** (below) |
| 2 ... | **the work area**: lists, fields, panels |
| 23 (or 21-23) | **the button bar**; or **the tab bar**, in a program with tabs (below) |
| 24 | **the status line**: status, messages, questions (below) |

![The screen as one window](img/diagrams/gui_window.svg)

These five names (six, with the tab bar) are the ones used for these parts everywhere: in the docs, in the source's comments, in labels (`draw_title`, `draw_buttons`, `draw_status`). Not "the top line", "the title line", "the status line" or "the button row".


The border is grey, plain cells are white, text is black. The version on screen goes up with every build.

**Drive numbers one under another are right-aligned** in two characters, ` 8` ` 9` `10` `11` (the user, 2026-12-20: "when stacking displays involving drives on screen, align device numbers 8,9,10,11 on the right side so that they look nicer"): SYSINFO's DRIVES (and the Ultimate's A and B), INFO's KEEP and drive lists, KICK64's drive rows, UILAB's DRIVE select list. A row of drive buttons side by side (`8 9 10 11`) is not a stack.

### The title bar (row 0)

The screen is a window, and its first row is the window's title bar, as on an Amiga or a Mac:

```
* TXED64 V0.09  BAS * ==================
= MINIBENCH  V0.28 =====================
```

Every program draws it the same way: the title in black, `=` stripes to the end. In chars14_mac (Minibench bench and ubench) on white: the font's own title bar stands out. **In the ROM font** (mb64, txed64, CHOOSE, ALARM CLOCK, BOXES, UILAB) the whole row is in **the title colour**, `COL_TITLE_ROM`: `COL_TITLE` from the theme (light blue; grey in dark), unless the program chooses its own, as suits it (ALARM CLOCK white in light), and `make TITLE_COLOR=n` sets one for all. The close box, when there is one, is part of the bar; in the ROM font it has a colour of its own, `COL_CLOSE` (yellow; orange in dark), to stand out as the one cell that does something.

- **The close box** (optional), at the left: `CH_CLOSE` (GLYPHS.md: a cross in the ROM's graphics set; `*` in txed64, which uses the lower-case set); a click quits, as C= + Q does. A program that is the machine's shell leaves it out (Minibench by default).
- **A space**, then **the title**: the program's name and version, or what is open in it (a file name, with a mark for unsaved changes in an editor).
- **Stripes** from after the title to the end of the line.
- **The feedback corner** (development builds, `make FEEDBACK=1`): an `@` (`CH_FEEDBACK`) in the last column, in the key colour; a click on it opens the feedback line, as C= + B and C= + @ do ([FEEDBACK.md](FEEDBACK.md)). Drawn by `fb_icon` each time the program draws its title bar; a program built with FEEDBACK=0 has none.

Nothing else goes there, so it reads the same in every program. (One exception, for test builds: UILAB 0.17 puts its TURBO and REU switches and the like buttons between the title and the `@`, [Experiments](#experiments-2026-12-12).)

### The navigation bar (row 1): levels, and the way back

A program that goes **down into levels** (Minibench: a drive, a directory, a disk image in it; a list, then one of its items) shows where it is in the header as a **navigation bar**, as an iPhone's apps do (Settings: `< General`, `About`):

```
 ←RUN64 2612191200  GAMES        8 S6
 ^ back: the level above ^ here ^ buttons, or what this is
```

- **The back button**, at the left: `←` (the C64's own key, top left, which is the way back everywhere) and **the name of the level above**, cut to fit (`←GAMES`, `←RUN64 2612191200` for a disk's root: its name, RUN64 and the build's date and time, YYMMDDHHMM); a grey button with the arrow in the key colour (yellow), as a key. At the top level there is none.
- **The title**: the level shown (a directory's name, the item being edited), in black on white, after the back button or in the middle.
- **At the right**, optional: one or two buttons for this level (`EDIT`, `NEW`), or what it is (the drive, the disk's ID).
- **The keys**: ← goes back (DEL too, where DEL deletes nothing); a click on the back button the same. Going in is the list's own RETURN or a double click.

So "back" has a place of its own and leaves the button bar, which in Minibench is full (its PARENT button goes there, and QUIT has room again). A program remembers **the names on the way down**, a short stack (Minibench: the directories gone into, per drive, as it keeps each drive's selected line), so the back button can name where it leads and the list comes back with the line that was chosen there.

The navigation bar and the tab bar go together, as on an iPhone: the tabs at the bottom choose a view, the navigation bar at the top goes down and back within it, and its right end holds the view's buttons (ALARM CLOCK's header is a navigation bar with buttons only, as it has no levels).

Built: Minibench 0.30 (`draw_header`, `nav_where` in `mb/mb64.s`). The file chooser has the same back button in the same place (2026-12-12, the user: "minibench and file chooser have back/parent button in different places"): row 1, the arrow at column 1 as a key, the header after it; a click on it (columns 0-2) goes up as ← does; the keys line no longer names it. Where it does not know the level above (just started in a directory), the button is the arrow alone.

### The tab bar (row 23): a program's views

A program with a few views of the same thing, each a screen of its own, shows them as **tabs**, as an iPhone's apps do (the Clock app's world clock, alarms, stopwatch, timer). The tab bar takes the button bar's place at the bottom, and **the buttons go up into the header**: the tab shown's own, changing with it.

```
 SPACE GO/STOP  ZERO  ANALOG  QUIT          (the header: this tab's buttons)
 ...
   CLOCK   STOPWATCH   TIMER     ALARM      (the tab bar)
```

- **Each tab** is a field of its own width (9 cells in ALARM CLOCK's four, 12 in its three before 0.27; one white cell between), its name in the middle; the tab shown in cyan (`COL_SEL`, as a chosen item), the others light grey (`COL_BTN`).
- **A key each**, a letter of the name in the key colour (yellow), as on a button (C, W, T); a click on a tab, where there is a mouse, does the same.
- **The status line** says what the tab shown is doing (`RUNNING`, `STOPPED`).
- Full screen (C= + F) hides the tab bar with the rest.
- The header holds only what the tab is used for; the settings and QUIT (the close box is there) go into the right button's [pop-up menu](#controls) with their keys (ALARM CLOCK 0.29).
- What goes on in a tab not shown goes on: ALARM CLOCK's stopwatch and timer keep counting, and its alarm is checked whatever tab is shown (when it rings, its tab comes up).

Built: ALARM CLOCK, PLANETS (its own simpler drawing, names only), KLANG 0.08 (its pages SOUND, LAYERS, CHAIN; its own drawing, the buttons staying on the button bar, and F6 the key of all three in turn, as their letters are the piano's; the SIDs found at the right). MIDIPLAY (VOICES and TRACKS, V and T; its buttons stay in the header, row 1). A routine draws a bar from one text, `^` before a key's letter, `* ... *` round a toggle (lit when on): `put_bar` in `cmds/alarmclock.s`, to move to `common/` when a second program has tabs.

### The status line (row 24): status, messages, questions

One line with three uses, in this order of precedence:

- **A question**, until it is answered: the question and its answers as buttons, each with its key (`SAVE CHANGES?  YES  NO  CANCEL`). Nothing else happens until it is answered or cancelled (RUN/STOP).
- **A message**, for a few seconds, in yellow: the result of an action (`COULD NOT MOUNT 90,DRIVE NOT PRESENT`), a hint (what to pick), a drive's error exactly as the drive gives it (`62,FILE NOT FOUND,00,00`). A message covers the whole line; then the status comes back.
- **The status**, otherwise: the state on the left (blocks free and files, the drive, PAL/NTSC, free memory) and the machine in the right corner (`C64`, `64U`).

![The status line: question, message, status](img/diagrams/gui_bottom.svg)


## Colours

All colours are in one file, [common/theme.inc](https://github.com/lacanoid/sonido64/blob/main/common/theme.inc), so every program can be restyled at once. Each colour has a meaning, not a place:

| Name | Light | Dark | Meaning |
| --- | --- | --- | --- |
| COL_INK | black | white | all text (the background colour, $D021) |
| COL_FRAME | grey | dark grey | the border |
| COL_PAPER | white | black | plain text |
| COL_SEL | cyan | blue | the chosen item: effect, field, file, the current drive's button |
| COL_BTN | light grey | grey | buttons |
| COL_KEY | yellow (light blue until 2026-12-12) | purple | the character of a button that is its key |
| COL_ON | light green (yellow until 2026-12-12) | orange | a button that is on: a toggle (Minibench's TURBO and `.` (the short list hiding files), ALARM CLOCK's ANALOG, SET and ON), an action armed (KLING's STORE and RECALL); in the dark theme not brown (hardly told from the grey buttons) nor yellow (the white letters lost on it) |
| COL_EDIT | yellow | brown | a value being typed; messages |
| COL_POINTER | red | yellow | the mouse pointer (arrow, and the pan hand); not white, lost among white text (ALARM CLOCK's numbers) |
| COL_HAND | orange | orange | the pointer while picking a target (hand) |
| COL_BUSY | blue | light blue | the pointer while busy (the sleeping cloud) |
| COL_TRACE | blue | light blue | traces in a display (KLING's scope) |
| COL_TITLE | light blue | grey | the title bar in the ROM font (`COL_TITLE_ROM`, what a program uses, is COL_TITLE unless the program chooses its own, ALARM CLOCK white in light, or `make TITLE_COLOR=n` sets one for all) |

### Light and dark

**Two modes, as a variant chosen when the program is built**, the way the font is (the ROM's or chars14_mac): **light**, black ink on light papers, and **dark**, white ink on dark papers. Our text is reversed (the ink is the screen's background colour, $D021, the paper each cell's colour RAM), so dark mode is $D021 white and the papers dark, and each light colour has its dark partner in the C64's own palette: yellow and brown, light blue and blue, light grey and dark grey, white and black (the table above).

- **A program says which modes it supports**, and which is its own, before it includes `theme.inc`: `THEME_MODES = 3` (light and dark; the default is light only), `THEME_DEFAULT = 2` (dark; the default is light when it can). The author decides: one mode, or both. `THEME_IS_DARK` then says which the build got, for the program's own colours (ALARM CLOCK's hands: dark grey on white, light grey on black).
- **`make THEME=dark`** (or `light`) builds every program that supports the mode in it; the others keep their own, with a warning. Unset, each is built in its own.
- **The theme is chosen per system** (planned, [PREFERENCES.md](PREFERENCES.md)): the system's preferences say light or dark; an app shows the most appropriate of the themes it was built with (both: the one asked for; one: that one). Which themes an app has stays a build-time choice.
- Now: Minibench (all three builds), txed64, CHOOSE, BOXES, UILAB support both, light their own; **ALARM CLOCK both, dark its own** (as a phone's clock); KLING light only, for now (its screen has more to check: the scope, the fields).

## Fonts

A program draws text and the window pieces through a **font**: a user interface abstraction with variants, chosen when the program is built. A variant is two things:

- **the characters**: a binary font file (2 KB, copied into RAM), or none for the ROM's own;
- **an include file of names** for what the program draws: the glyphs (`CH_CLOSE`, `CH_STRIPES`, `CH_UP`, `CH_DOWN`, `CH_BOX`, `CH_FOLDER`, ...), the conversion of text in the source to the codes to put on the screen (`fcode`, `stext`), and how a highlight is made.

The program's code uses only those names, so another variant is another build, not other code.

| Variant | Characters | Highlight | Status |
| --- | --- | --- | --- |
| chars14_mac | [the custom font](FONT.md) (in the spirit of Apple's MouseText): window pieces, check boxes, radio buttons, arrows, a folder, lines | paper colour: the font is stored "paper bits set", so each cell's colour RAM is its paper and the ink is black everywhere | built: `common/font.inc`; KLING, Minibench, KLANG (0.05) |
| ROM, upper case | the C64's upper case and graphics set | reverse video: chars14_mac keeps the ROM's codes for text ($80-$DF are the reversed letters, digits and signs), so the same text and colours look the same, only the pieces differ | built: Minibench's mb64 (`MB_ROMFONT`), CHOOSE; planned: the editor |
| ROM, lower case | the C64's lower and upper case set | reverse video | the editor (txed64) |

With the ROM font, the window pieces come from PETSCII graphics, and the colours keep their meanings. mb64 uses: `=` for the title bar's stripes, ↑ and V for scrolling, ╳ for the close box, and as icons ● a program, ♦ a directory, ○ a document, the chequered block ▒ a disk image (all reversed). A program can draw its own symbols into a custom font's spare codes ($E0-$FF in chars14_mac: KLING's waveforms, Minibench's icons); with the ROM font it has only what the ROM has.

**Upper and lower case** belong here too: which ROM set a program starts in (the one the screen is in), and C= + SHIFT to switch, where the program allows it. **ASCII and PETSCII**: text in the source is written in ASCII and turned into screen codes by the variant's `fcode`; converting files between ASCII and PETSCII is in [SYS.md](SYS.md).

**Two fonts on one screen** (PUZZLE 0.06, UILAB's SPLITS 0.21): the window in chars14_mac, a band of rows in the ROM's set (PETSCII pictures, lower case), another font (PUZZLE 0.08's multicolour tiles) or another text mode, split by a display list ([RASTER.md](RASTER.md#splits-a-band-in-another-font-or-mode)).

Planned: the build option (say `make FONT=rom`), a names file per variant beside `common/font.inc`, and `common/text.inc` taking the highlight from the variant.

## Glyphs

The symbols an interface needs, by what they are for, and where each character set has them. Each has one symbolic name (the first column), defined for each font in [common/glyphs.inc](https://github.com/lacanoid/sonido64/blob/main/common/glyphs.inc): a program sets `GLYPHS_FONT` (0 chars14_mac, 1 ROM graphics, 2 ROM text) and asks for `CH_CHECK`; where the font has none it gets a stand-in, so it builds with any font. KLING and Minibench (both builds) get them through `font.inc`, CHOOSE directly. The return key is still to come (the busy sign is a pointer shape, below: The busy pointer). The frames are named (2026-12-12): `CH_CORNER_*` and `CH_EDGE_*` are chars14_mac's thin lines along the cells' edges ($23 $28 $26 $2A, $60 $27 $25 $29), `CH_ROUND_*` its thin rounded corners (drawn into its spare $E8-$EB), `CH_DLG_*` a dialog's frame in each font (below, Dialogs).

The five sets (ASCII, PETSCII graphics, PETSCII text, chars14_mac, MouseText), the tables of which symbols each has, with pictures of the characters, and what is missing where: [GLYPHS.md](GLYPHS.md).

## Controls

**Buttons**: a word with a space on each side, light grey; its key character yellow (normally the first letter: ` RUN `, ` LIST `). A button that shows a state is lit cyan when on (the current drive). Buttons for alternatives that form one control (the drives `8 9 10 11`, a segmented choice) may sit side by side with no gap, as one control, especially when the whole group is small (a few short items, as the drives); a long group may have gaps. Clicking a button and pressing its key do the same.

**Small buttons need no padding** (the user, 2026-12-12: "when buttons are small (one or two letters) some (or maybe even all) padding can be omitted. see drive buttons in minibench. one space would be enough to separate them. also padding on '.'"). A button of one or two characters (`8`, `10`, `.`) has no spaces of its own: just its characters. Neighbouring small buttons are separated by one space; in a group of alternatives that is one control (the drives) that space is in the button colour, so the group reads as one strip, `8 9 10 11`, and a small button's click area is its characters and the space after them (so a click is not fiddly); between separate small buttons the space can be plain paper. A small button that is lit (the current drive in `COL_SEL`, a toggle in `COL_ON`) colours just its characters, its key character too (the key is the button's whole name). Longer buttons keep their padding, one space each side (` RUN `, ` SCAN `). Built: Minibench 0.61's button bar, ` RUN    8 9 10 11    SCAN     TURBO    .` (the `.` alone at the right end, column 39, where the pointer stops at the screen's edge). The file chooser's bottom line already had small drive buttons (`8 9 10 11`, one grey strip) but its words have no padding either (`RETURN OK`, `CANCEL`): left so, as MIDIPLAY has no room for more.

**Buttons in a row do not touch** (the user, 2026-12-12): between two buttons at least one cell of the bar's own colour (paper), so each reads as a button of its own and a click near the edge is not ambiguous. A button's own spaces (` RUN `) are part of it, in its grey: they do not count as the gap. Where a bar is full, shorten a word (`LIB` for `LIBRARY`) or move a button to a pop-up or a key, rather than butting them together. The rule is between separate buttons: a group of alternatives that is one control (above) and the tabs of a tab bar may touch inside, and have the gap around them as a whole. A click on the paper between two buttons does nothing (Minibench 0.49). The file chooser's bottom line follows it too: `RETURN OK`, the drives `8 9 10 11` (one control) and `CANCEL` as buttons on the paper (CHOOSE 0.15).

**Toggle buttons: on/off settings are one button** (the user, 2026-12-14: "prefer making turbo button a toggle, especially when space is tight."): TURBO and the like are a single button, not a pair of ON and OFF buttons or a separate state field. **Looks**: on, the whole button `COL_ON` (its key letter too); off, a plain button (`COL_BTN`, the key letter yellow); **greyed** where the setting is not to be had (TURBO on a plain C64): the word on the paper, no button behind it, no key colour (in a title bar, the border's grey). **Keys**: a click or its key flips it; with a keyboard focus, RETURN or SPACE the focused one. The status line says the new state (`MOVE: OFF`), or, greyed, why not (`NO TURBO HERE: A U64'S`). Built: [BOXES](../cmds/boxes.s) (TURBO, BITMAP, SLOW), UILAB 0.27's BARS tab (TURBO MOVE WRAP GRID, `cmds/uilab_x.inc`: a focus ring, the focused button's padding cyan with a line down each side, `|TURBO|`, CRSR left/right moving it; tooltips).

**Tooltips (a guideline, not built yet)** (2026-12-12; the user: "tooltips. when a button is small or uses an icon it can display its label/help in the status bar area", "not super necessary yet but useful as a GUI guideline"). When the mouse pointer rests on a button, an icon, a tab or the close box for a moment (about half a second, no movement), the status line shows its help: what it does and its key, e.g. `. SHORT LIST: ONLY APPS, DOCUMENTS, FOLDERS (.)`. It goes away when the pointer leaves it, at a key or a click, and the status line's own message or status comes back. Nothing for keyboard-only use (the keys are on the buttons). Texts short: up to 38 characters, one line. Most wanted where a button is small or a sign (Minibench's `.`, the drives, the back button, the @). Building it: a table of texts by button, found with the same hit test the clicks use ([ROADMAP.md](ROADMAP.md#the-interface)). First built in CALC 0.06, for its keypad: three rows at the bottom, one for each of a key's functions ([CALC.md](CALC.md#the-screen)); then UILAB 0.24's like buttons and `@` ([below](#experiments-2026-12-12)).

**Lists**: one item per row, the chosen one lit cyan across the row. Small icons left of the names where they help (folder, program, disk, document; a disk image by its extension, whatever its type). A file list may show a name shorter than the file's, for clutter's sake (Minibench 0.60: an app, `NAME.R64`, as `NAME`, type `APP`), but only in the display: everything else uses the real name. The last column holds the scroll bar whenever the list is longer than the screen: an arrow at each end, the track between with the thumb (its size the share of the list shown, its place where the list is). Keys: CRSR up/down one item, CRSR left/right or F3/F5 a page, HOME the first item. Mouse, as on a desktop: click chooses, double-click opens or runs; the arrows scroll a line, the track a page (both repeat while held), the thumb is dragged; scrolling does not change the chosen item. (Minibench since 0.42, txed64 since 0.19, the file chooser since CHOOSE 0.10.) Joystick: up/down choose, fire opens or runs.

**Disclosure triangles** (Minibench 0.64, 2026-12-13; the user: "basically a open/closed bit. controls the output and shows the following items if open"): a row that heads a group (Minibench's fake folders) has a triangle before its name, ▸ closed, ▾ open; open, the group's items are listed right below it, indented two columns, and are items of the list like the others. A click on the triangle opens or closes it; with the row chosen, SPACE opens or closes, `+` opens, `-` closes; on an item shown so, SPACE and `-` close its group and choose its row. RETURN or a double click on the row still opens it as before (goes into the folder). Glyphs: `CH_DISCLOSE`, `CH_DISCLOSE_ON` ([GLYPHS.md](GLYPHS.md#controls)): in the ROM fonts `+` and `-`. Not in the file chooser (yet).

**Fields** (KLING): one per line, the value as hex and as a readable unit (Hz, ms, %). CRSR up/down choose the field, left/right change the value (bigger steps with SHIFT); hex can be typed. Mouse: click a field, then drag left/right with the button held (small steps first, bigger the further). Switches are check boxes or radio buttons, toggled by a click.

**Menus** (UILAB 0.06: a menu bar with pull-down menus). **Keys**: RETURN or CRSR down on a focused title opens its menu (CRSR down since UILAB 0.17, the user), CRSR left/right the next menu. **Dragging**: press on a menu's title and keep the button held: the menu opens; move down the items (the one under the pointer lit) and let go on one to do it, elsewhere to do nothing; while held, sliding along the bar opens the other menus. A click without dragging (let go where it was pressed, or quickly, without having been over an item) opens the menu and leaves it open: then a click on an item does it, a click on another title opens that one, on its own title or anywhere else closes it. Keys: RETURN opens the focused menu with its first item lit, CRSR up/down the item, left/right the next menu, RETURN chooses, RUN/STOP or <- closes. (Before 0.06 only the press was seen: a menu opened on the press and nothing happened on letting go, so dragging did nothing.)

**Pop-up menus** (UILAB 0.06): the **right button** opens a small menu at the pointer, the choices that fit what is under it (UILAB: on a widget USE, DEFAULT, INFO; on a line of a list OPEN, DELETE, INFO; elsewhere ABOUT, HELP, QUIT; KLING 0.49: on an effect, on a field, elsewhere, [SPEC.md](SPEC.md#mouse-in-the-first-version)). A menu is also where rarely used buttons go, to keep the bars short (KLING: REVERT, COPY, EXPORT, RENAME). No bar, no title, no frame: the items in the button colour, the one lit in the selection colour. It opens beside the pointer, on its right; near the right edge on its left; near the bottom moved up: always whole on the screen. Drag to an item and let go to do it; let go elsewhere: nothing; a quick click (let go soon, nothing chosen) leaves it open to click in; a click outside closes it (with the right button: a new one there). Keys: CRSR up/down and RETURN in it, RUN/STOP closes it; **SHIFT+RETURN** opens it for the focused item, its first item lit (the right button stands for SHIFT, as in BALLS and LISSAJOUS). Quick: it opens in the frame of the press, and what was under it (the cells and their colours) is saved and put back when it closes, so the program draws nothing again.

**An item that goes on ends in `...`** (the user, 2026-12-13: "menu items which continue the dialog (open dialogs windows or apps) should normally end with ..."): `GET INFO...`, `OPEN WITH...`, `SAVE AS...`, as on the Mac: it tells the user in advance that more will come before anything happens ("it alert the user in advance"). An item that acts at once has none (`OPEN`, `DELETE`, `QUIT`). Buttons get the `...` only where there is a lot of room (the user: "buttons only if there is a lot of space").

**Select controls** (UILAB 0.06: WAVE TRI SAW PULSE NOISE, DRIVE 8 9 10 11, SKIN GUI64 ROM; 0.07: MENUS HYBRID HOLD CLICK): for a few choices, the current one shown as a button after the label. A click pops the choices up over the button with the current one lit, over the button itself, so a click and let go keeps it (open, to click in) and a drag up or down chooses; RETURN or SPACE opens it when focused. The same code as the pop-up menus and the pull-downs: `common/popup.inc` ([below](#shared-code-and-building-blocks)).

**Colour fields** (UILAB 0.20, the CONTROLS tab's COLOURS: BORDER, POINTER, STATUS, UILAB's own, live; the user, 2026-12-13: "make color selection show color swatches"; for PREFS next): a colour is chosen from **swatches**, not stepped through by name. **A swatch** is cells whose paper is the colour (the blank cell: the same in every font). **The field**: a swatch of 2 cells with an ink line down each side (`CH_EDGE_L`, `CH_EDGE_R`: white on white, black on black still show), then the colour's name as a button: `|##| LT.BLUE`. **The chooser**, popped up under the field (over it near the bottom): the 16 colours in 2 rows of 8, 2 cells each, side by side on a dithered grey ground (`CH_GREY`, so no colour is lost in it); **the chosen one grows** a cell into the ground, up in the top row and down in the bottom one (no row between them: the user, "color swatch selector could easily loose the middle row"), and opens on the field's colour. The field shows the lit colour (its swatch and name) while it is open, and the program may show it live (UILAB's border). Keys: CRSR left/right the next colour (round), up/down the other row, RETURN or SPACE chooses, CANCEL (RUN/STOP, ←) puts it back as it was. Mouse: the swatch under the pointer is lit as it moves; let go on a swatch to choose it (a click, or a drag from the field); a press outside cancels. Names: the C64's, `BLACK WHITE RED CYAN PURPLE GREEN BLUE YELLOW ORANGE BROWN LT.RED DK.GREY GREY LT.GREEN LT.BLUE LT.GREY` (8 cells at most). Code: `common/swatch.inc` ([below](#shared-code-and-building-blocks)).

**The click rule: three to try** (UILAB 0.07, the MENUS select control; the user to choose, then it becomes the rule for every program). What letting go of the button does, the same for the pull-downs, the pop-up menus and the select controls:
- **HYBRID** (the rule described above, and the default for other programs until the choice is made): let go where it was pressed, or within 20 frames without having been over an item: it stays open to click in; otherwise let go on an item: chosen, elsewhere: closed.
- **HOLD** (the classic Mac's): the menu is there only while the button is held: let go on an item: chosen, anywhere else: closed; a quick click opens and closes it again (a select control: chooses the current one).
- **CLICK** (Windows'): the press opens it and it stays open; letting go does nothing; the next click on an item chooses it, a click outside closes it.
A menu opened by a key is open to click in whatever the rule. In `popup.inc`: `PU_MODE` = `PU_HYBRID`, `PU_HOLD` or `PU_CLICK` fixes the rule when built (only its code assembled: 836-850 bytes), `PU_MODE_VAR` = a byte's address chooses it at run time (UILAB: 36 bytes more).

**Dialogs** (2026-12-12, UILAB's DIALOGS tab; the user: "the borders" were ugly): a box over the window, in the middle, its paper the window's. **The frame** (`common/frame.inc`): a **title strip** along its top, as the window's title bar (gui64: the stripes with the title in the middle, its letters chars14_mac's ruled ones, $40-$7F, so the frame's top line runs through; ROM graphics set: a strip in the title bar's colour with `=` and the title, square), **thin lines** down the sides and along the bottom (gui64: one pixel, along the cells' outer edges, so the frame's cells are a margin inside the line, $23 $25 $29 $26 $27 $2A $28; ROM graphics: PETSCII's two-pixel edge lines and corners, reversed: $74 $6A $4C $6F $7A; ROM text set, which has no two-pixel corners: the lines through the middle, ┌ ─ ┐ │ └ ┘, the title in the top line). Three to choose from, side by side on the tab, FRAME choosing the dialogs': **SQUARE** (the above), **SHADOW** (the same and a one-cell shadow: the colour RAM one cell to the right and one below in the border's grey, `COL_SHADOW`; what is under it still shows, in shade; colour only, no characters) and **ROUND** (gui64: thin rounded corners; ROM: PETSCII's rounded corners and lines through the middle, the title in the line: `╭─ ROUND ─╮`). Until the user picks one, `frame.inc` takes the style from glyphs.inc's `CH_DLG_*` (SQUARE) when built, `FR_SHADOW = 1` adds the shadow, or `FR_STYLE` (11 bytes: the eight pieces, the title's colour, what is added to its codes, the shadow) at run time (UILAB: by skin and FRAME). `frame`: `fr_r`, `fr_c`, `fr_w`, `fr_h` and A/X the title; it clears the inside; the program draws again what was under it afterwards (nothing is saved, to stay small). 325 bytes of code (UILAB's, the run-time style), 4 bytes of zero page.

**The options dialog** (`common/options.inc`, UILAB's OPTIONS...; generalised from txed64's options page): a table of options, each a byte: **on/off** (a check box before the label), **one of several** (the choices side by side as one control, the chosen one lit) and **a number** in a range (` - ` and ` + ` buttons, the value between); the title strip, then the options a row each, then `OK` and `CANCEL` at the right (a paper cell between them). Keys: CRSR up/down the focus (the options, then OK and CANCEL; the focused label lit), CRSR left/right the value down or up, SPACE or RETURN the next value (on a button: the button), each option's letter (light blue in its label) its next value, RUN/STOP or <- cancel; the values go round. Mouse: a click on a check box's row turns it, on a choice chooses it, on - or + steps, on OK or CANCEL. It works on a copy: OK writes the values back (carry clear, A how many changed), CANCEL leaves them (carry set). The table: `.byte N, W, V` (options, width, the controls' column), `.addr title`, then 8 bytes an option: `.byte type, key, lo, hi`, `.addr var, label` (one of several: its choices follow the label). The program gives `OP_TICK` (a frame; carry set for a left click at `mc_row`, `mc_col`) and the check box glyphs by name or at run time (`OP_BOX`, `OP_BOX_ON`). 933 bytes of code with frame.inc's own 325 apart, 2 bytes of zero page. txed64 keeps its own options page for now: the shared one is about 850 bytes more than its page and txed64's load area has 175 bytes left (README, changelog).

**Messages and questions**: on the status line (above).

**Picking** (a target for an action: a slot to store into, the next effect of a chain): the pointer becomes an orange hand and a message says what to pick; a click picks; a key cancels.

## Keys used everywhere

| Key | Meaning |
| --- | --- |
| CRSR keys | move; left/right also change a value |
| RETURN | open, run, play with the chain |
| HOME | the first item |
| C= + CRSR → | in an editor (txed64): the end of the line, as a PC's END (the C64 has none; the KERNAL gives plain CRSR right, the program reads C= held) |
| C= + F1, F3, F5, F7 | **top, page up, page down, bottom**, in every list, text and page (decided 2026-12-25; the user: "C= + function keys are very often available so this is a good choice"). The KERNAL gives the same codes as with SHIFT (F2, F4, F6, F8): the program tells them apart by C= held (`SHFLAG` bit 1) |
| F3 / F5 | a page up / down too, where the program has no more important use for them (F1, F7 for the program's own uses) |
| DEL | back up, or delete what is chosen (as fits the program) |
| RUN/STOP, ← | **CANCEL** (below); RUN/STOP held while a program ends: stay in BASIC |
| a button's key | that button |

### CANCEL: RUN/STOP and ←

**CANCEL** is an abstract command, as OK is (RETURN): leave what was opened or started without doing it, and be back where one was (close a menu, a dialog, a question, a chooser; give up a field being typed; leave a mode, such as full screen or a dragged screen). Two keys give it (2026-12-13, the user: "'cancel' seems like a good name for abstract command, which can be represented by run/stop and/or <- key"): **RUN/STOP**, the C64's own, and **←**, at the top left where a PC's Esc is, whose arrow reads as "back" and which the Ultimate's menu uses so. A button that cancels is named CANCEL (the dialogs', the file chooser's); its key is RUN/STOP, and ← does the same.

Where it is not cancel: in a list of files ← goes up a level (Minibench, the file chooser: the way back, [above](#the-navigation-bar-row-1-levels-and-the-way-back)); where text is typed ← is a character (txed64, the feedback line); on a program's main screen RUN/STOP quits or stops (it plays nothing more: KLING, MIDIPLAY), as there is nothing to cancel.

Built: both keys in the options dialog (`options.inc`), UILAB's dialogs, menus and dragged screen, MIDIPLAY's sound picker. Only RUN/STOP so far (← to be added where it is not a character nor "up"): `popup.inc` (← closes a menu only as an unused key), the questions and name fields of KLING, txed64, CHECKLIST, KLANG, ISHOWSPEED, READ's find, txed64's options page. CALC: ← cancels an argument being typed, RUN/STOP clears what is pending.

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
| C= + R | run: what is edited, and back (txed64: the BASIC program, back at the same place or at an error's line) |
| C= + B, C= + @ | feedback (development builds, FEEDBACK=1): a field typed on the five lowest rows (RETURN on an empty one sends nothing), sent with the screen ([FEEDBACK.md](FEEDBACK.md)); also a click on the `@` in the title bar's corner |
| C= + F | find, where there is something to search (a text, a list); else full screen: the program's own view alone, without the title bar, header, button bar and status line, and C= + F again (or RUN/STOP) brings them back (ALARM CLOCK) |

A program uses those that fit it and gives nothing else these keys. Built so far: C= + Q (KLING, txed64; Minibench when MB_QUIT is set), C= + O, C= + S (KLING, txed64; also C= + N and C= + R in txed64; KLING as its labelled keys L and S, which stay: a key named on screen is preferred). (With C= held, GETIN gives the key's graphic character: C= + Q is $AB.)

## Input devices

**Mouse events through the keyboard buffer** (ports.inc `PORTS_KEYS`; the file chooser, CHOOSE 0.25, Bench 0.76): one loop for keys and clicks, each click once, its cell kept with it ([CONSOLE.md](CONSOLE.md#mouse-events-through-the-keyboard)).

- **Keyboard**: the KERNAL's scan, read with GETIN; held keys repeat.
- **Mouse**: a 1351 in port 1, proportional mode (the SID's POT registers, read once a frame). A hardware sprite pointer, kept inside the screen. Left button clicks; right button opens a pop-up menu (KLING 0.49; before, it stopped the voices); a wheel scrolls ([below](#input-devices), Mouse: the wheel). It must not disturb a joystick in port 1 when no mouse is there.
- **Joystick**: port 2, or port 1 until a mouse is seen. **It behaves as the cursor keys** (fire as RETURN), unless there is a good reason not to (the user, 2026-12-25): left and right too, so in a file list left goes to the parent. Directions repeat while held; fire is the main action. Two ways, which is better depending on the program (`common/ports.inc`, with `PORTS_JOY` set):
  - **As keys** (`joy_keys`): the directions are the cursor keys (repeating after about a third of a second, then 12 a second), fire is RETURN, once a press. They go into the keyboard buffer as if typed, so a program that works with the keys works with the joystick with nothing more. For programs built round a list or a focus: Minibench, CHOOSE, menus, forms.
  - **As the pointer** (`joy_pointer`): the directions move the mouse's pointer, faster the longer they are held (1 to 4 pixels a frame), fire is the left button. For programs where things are pointed at: buttons all over the screen, a canvas.
  - The program picks its own (as UILAB, keys first) and may let the user switch (UILAB: `J`). Either way it can claim `S` (SYS.md, the letters: can be used with a joystick alone).

**Mouse: the wheel** (2026-12-13; the user: "can we add scrollwheel support to GUI?"). The 1351 has none; a wheel mouse speaks the Micromys protocol on top of the 1351's (Individual Computers' [Micromys protocol](https://wiki.icomp.de/wiki/Micromys_Protocol); VICE's "Mouse (Micromys)"; the Ultimate 64 from firmware 3.15, mouse mode Mouse+Wheel): a notch up pulls port 1's **left** line ($04 in $DC01) low for about 50 ms, a notch down the **right** line ($08), then 50 ms high before the next; one pulse a notch (the Ultimate's wheel sensitivity: pulses a notch, 1 is best here). The buttons stay where they were: left the fire line ($10), right the up line ($01), middle the down line ($02), all static levels, so nothing is mistaken for another.

- **What scrolls**: the list or text under the pointer, **3 lines a notch**, as on a desktop; a program with one list or text scrolls it wherever the pointer is. Like the scroll bar, it does not change the chosen item. A list that fits the screen and only chooses (MIDIPLAY's tracks and sounds) moves its choice instead, a row a notch, as CRSR up/down.
- **Only with a mouse**: the wheel counts once the 1351 has moved (its POT values; `m_seen`), so a joystick in port 1 (left and right on the same lines) is never a wheel; after another program or the file chooser, from the next movement.
- **No keys from it**: the KERNAL's key scan reads port 1's lines as keys, so while a wheel line is low the keyboard buffer is emptied.
- **Built** (`common/ports.inc`, `PORTS_WHEEL = 1`; `PORTS_WHEEL_HI` puts the code in HICODE): `wheel_poll` once a frame after read_ports and mdelta (`wheel` = +3, -3 or 0: a pulse counted when its line goes low; 47 bytes), `wheel_top` (A a list's top, X its highest: the top moved and kept in range, Z clear when it moved; 41 bytes), 3 bytes of BSS; the file chooser's list with it (`ch_wheel`). Bench 0.71, READ 0.03, CHOOSE 0.21, MIDIPLAY 0.24 (its list of files, tracks, sounds). CHECKLIST 0.27 (its variables a page up). Not yet: txed64, GETINFO, UILAB (no room without moving their memory).
- **Counted in the IRQ** (Bench 0.75, READ 0.07, CALC 0.10; the user, 2026-12-18: "wheel in bench was broken, it moved the mouse pointer up and down. it should scroll the list"): with `PORTS_IRQ`, `mouse_frame` counts the pulses every frame (`mf_wheel`, `m_wh`; `PORTS_WHEEL_HI2`: in HICODE2) and `wheel_poll` takes the count, so a busy main loop (Bench drawing the list) no longer merges two pulses into one. The pointer itself the wheel never moves: in the Ultimate's default mouse mode (Mouse, not Mouse+Wheel) its firmware adds the wheel to POT Y (`usb_hid.cc`), indistinguishable from moving the mouse, and the pointer moves up and down; Mouse+Wheel sends the pulses and leaves POT Y alone.

**The pointer in the IRQ** (2026-12-18; the user: "mouse pointer movement handling in interrupt. now in some busy programs, like MIDIPLAY the pointer movement gets a bits sluggish sometimes"). The mouse is read and the pointer moved by the frame IRQ, once a frame whatever the main loop is doing: `ports.inc` with `PORTS_IRQ = 1`. The IRQ calls `mouse_frame` first thing (the POT lines then measured a frame after the last keyboard scan; about 250 cycles: the lines, `mdelta`, `move_axis`, the sprite's X, its bit in $D010 and Y written every frame, so a main loop's own sprites cannot leave it wrong); a program without an IRQ gets one with `mouse_irq_on` (`PORTS_IRQ_OWN`: a raster IRQ at line 0, CIA 1's timer off, then the KERNAL's, as the file chooser does; again after the chooser). raster.inc's programs put `RS_CALL mouse_frame` before `RS_KERNAL`. The main loop calls `mouse_get` for `read_ports`: `in_p1`, `in_p2` are the lines held and those pressed since the last call (a click quicker than the loop is still seen; so a let-go seen while busy, Bench's `mb_watch` during the list's drawing, must leave the latched press as held, not a new one: in 0.74 one click on a fake folder's triangle opened and closed it, the user: "as if double clicked"; fixed in Bench 0.76), `mdx`, `mdy` the movement since (Z: none). `PORTS_IRQ_HI` = 1 puts the IRQ's code in HICODE, 2 all of it; 6 bytes of BSS (8 with `PORTS_IRQ_OWN`). Measured in VICE (a fake mouse moving a pixel a frame, sprite 7's X logged each frame): MIDIPLAY 0.27 playing BOURREE moved the pointer in 44% of the frames (PAL; 33% NTSC), in steps of 2-4 pixels; BOXES in 81-91%, PUZZLE solving in 85%: with the IRQ, every frame, a pixel each. Built: every program with a pointer but txed64 (no room: 256 bytes less text), UILAB (DECEL, the pan hand's own Y), SCREEN (its own, already in the IRQ); MIDIPLAY since 0.28; BALLS 0.10 calls `mouse_frame` from its list's frame CALL. A long frame IRQ must not cover lines 256-262 on NTSC, or code waiting for bit 8 of $D011 (xdos64's effects, `vid_lines`) waits for ever: Bench's (about 1000 cycles with the sounds) ran from line 251 to line 3 and RETURN hung in the grow (NTSC, 0.74 before the release); it is at line 0 now; so are SYSINFO's (0.07: from 251, with the mouse moved, it ran to line 0 on a 262-line NTSC and `vid_lines` saw no line 256) and `mouse_irq_on`'s (ALARM CLOCK, KEYCAPS, LISSAJOUS, PLANETS, PREFS: the KERNAL's IRQ after it, to line 0 too, and `uci.inc`'s timeouts count those lines).

**The pointer is hidden until the mouse moves**, in every program: at the start, and after coming back from another. It is switched on by the main loop, never from an interrupt, so it does not come on in the middle of disk I/O (the KERNAL's serial routines and the fast loaders do not get on with sprites). Not done yet: hiding it while typing, so it does not cover the text.

**The busy pointer** (Minibench 0.59, 2026-12-12; the user: "make a sprite shape for busy and use it as a mouse pointer when busy. make it look like amiga's cloud-with-zzz (but slightly different and better)"): while something slow runs, the pointer becomes a **sleeping cloud**, eyes closed, with a small "z" and a big "Z" rising from it to the upper right (Workbench's is an outlined cloud with "ZZ" inside; ours is a solid cloud with a face, the z's outside, growing as they rise). In blue (light blue in dark mode), the arrow's tip where the cloud's top left corner is (the same hot spot: clicks wait anyway). Still since 0.81 (the user: "sleepy mouse pointer really doesn't need to be animated. might save a few bytes."; the z's had risen one by one: 74 bytes in Minibench, CHOOSE and txed64). Minibench shows it while reading a directory (and again), during CD and the parent directory, SCAN, saving the place (MB64.CFG, the REU) before a program and when quitting, and until the launcher takes over (the screen goes to BASIC's, the pointer off).

`common/ports.inc`, with `PORTS_BUSY = 1` set before it is included (about 80 bytes: the shape and the code): `busy_on` (the cloud in place of the arrow or the hand; twice is once), `busy_off` (the shape there was before, the arrow if none). `PORTS_BUSY_HI` puts the code in HICODE (1) or CHCODE (2). Only the sprite's picture is changed (`pointer_shape` draws it, below: Pointer shapes): with the pointer off nothing shows, so they are safe to call before the mouse has moved; with it on, the cloud shows where the arrow was. The picture is drawn in the source, a row a line (`srow "....####...."`, `#` a pixel), so it is easy to change. Not in KLANG (about 180 bytes; the user, 2026-12-18, would not give its sound library a page for it) nor MIDIPLAY (full).

**The pan hand** (UILAB 0.19, the dragged screen, [Experiments](#experiments-2026-12-12)): MacPaint's grabber, shown where something can be grabbed and moved but nothing else can be done: an open hand (four fingers up, the thumb at the left), and a closed one, the fingers folded, while it is held and moving it. In the arrow's colour (`COL_POINTER`, or the one set in KEEP: PREFS), solid as the arrow, its hot spot the palm (8, 10). Shapes 2 and 3 of `ports.inc` with `PORTS_PAN = 1` (0.79; `pan`, `grab`; not with `PORTS_BUSY`), `cmds/uidrag.inc`'s `dg_shp` and `dg_ptr` showing them (ports.inc's `pointer_pos` has no hot spot for y: UILAB sets the sprite's y itself).

**Pointer shapes** (0.79; the user: "if we limit pointer sprites to 8x16 pixels (so only 16 bytes are stores), can we save some space?", then "16x16, keep the hand"): every shape is 16 x 16, stored as 16 rows of 2 bytes (32 bytes, not a 64-byte sprite), drawn in the source with `srow` (16 characters, `#` a pixel). `pointer_shape` clears the sprite's 63 bytes and puts row r's bytes at r x 3 and r x 3 + 1; `hot_x` the hot spot's x (arrow 0, hand 5, cloud 0, pan hands 8). The arrow is 8 x 14 as before; the hand lost one of its two widest rows (17 before), the pan hands their last; the cloud was redrawn smaller (22 x 21 before), the z's in rows 0-7. 32 bytes less a shape, 18 more code: 46 bytes less in a program with the arrow and the hand, 62 with the cloud (`PORTS_SHAPE_HI = 1`: `pointer_shape` in HICODE, KLING, MIDIPLAY and CHECKLIST, whose CODE is full).

The shared code for all three is in `common/ports.inc`.

## Typing text

**A text field can be changed without typing it all again** (the user, 2026-12-12: "text input fields should support cursor movement"), with one small shared line editor, `common/lineed.inc`: a name on the status line (KLING, txed64), an answer or a note in CHECKLIST, the feedback line in every app. Kept small on purpose ("it doesn't have to be super complete, just fix the annoyance of retyping"): about 120 bytes a program.

| Key | In a text field |
| --- | --- |
| CRSR right / left | the cursor along the text (not past its end, nor into a fixed part before it: CHECKLIST's `    > `) |
| a character | **inserted** at the cursor, the rest moved right; refused when the field is full |
| DEL | the character left of the cursor out, the rest closing up |
| HOME | the cursor to the field's start |
| C= + V | (0.81) the clipboard's text pasted at the cursor, its first line, as if typed: the field's own filter takes or drops each character ([CLIPBOARD.md](CLIPBOARD.md#as-built-081)); CHECKLIST, NETUTIL, REGEX, KLING's names (with xdos64 and an REU) |
| RETURN | accepts (each field as before) |
| RUN/STOP | cancels (each field as before) |

- **Why typing inserts**, unlike the C64's screen editor (which types over and opens room with SHIFT+INST): our fields have no INST, so any fix is CRSR to the place, DEL, type (the user: "in that case, autoinsert").
- **The cursor** is the cell under it in another paper colour: `COL_SEL` on the status line (the line itself in `COL_EDIT`), white (`COL_PAPER`) in CHECKLIST's line (yellow and cyan already); in the ROM font (txed64) a reversed cell, as the KERNAL's. It does not blink.
- **Left out** (bytes): an end key, clearing the field (SHIFT+CLR; DEL does it), INST, a click to place the cursor (a click elsewhere ends the typing: CHECKLIST keeps what was typed, as RETURN, since 0.22, the user: "don't lose what was already typed if focus goes elsewhere"; a field should not throw typing away on a click), scrolling (the fields fit their line). **C= + CRSR right** goes to the end of the line in txed64's own text (an editor's END, which the C64 lacks: a candidate for any editor-like program), not in the short fields.
- **The length and the characters allowed** are each field's own, as before (below).
- Not a text field: KLING's hex digits (pitch, slide: DEL takes one back) and imon's and CLI's command line (the KERNAL's own screen editor already).

**For a program**: `le_init` (A/Y the buffer; set `le_len`, the text's length, and `le_max` first), then for each key after its own RETURN and RUN/STOP: `jsr le_key` (carry clear: an editing key, draw again; carry set: not one, A unchanged), then its own filter of the characters and `jsr le_type`. `le_pos` is the cursor; the program draws the field from the buffer as before, the cursor's cell its own way. The buffer's address is kept in the code (no zero page; the code must be in RAM); a program with only one field defines `LE_BUF` (the feedback line does when it brings the editor itself), a little smaller. `LE_FIXED` (CHECKLIST) adds `le_min`, a fixed start, and `le_tail`, text after the field that moves along (an answer in the middle of a line).

### Typing a name

A file name (or another short name) is typed on the status line, as KLING does it:

```
LOAD KLING                     RETURN, STOP
```

- What it is for, then the name, starting from the current one (the file loaded, the effect's name) with the cursor after it; the keys to finish at the right.
- Edited as above (Typing text: CRSR, typing inserts, DEL, HOME); at most 16 characters (or fewer where the thing named is shorter); characters the drive would misread (`" * , : = ? @`) are refused.
- RETURN does it; RUN/STOP, or a click anywhere, cancels.

## Choosing a file

Two ways, one or both per program:

- **Typing its name**, as above: always there, and cheap.
- **A file chooser**: a small Minibench. It behaves like Minibench wherever it can, so what is learnt in one works in the other: the directory of the current drive as a list, going into directories and disk images, the parent, drives 8-11, the same keys (CRSR, F3/F5, HOME, RETURN, DEL or ←, 8 9 0 1, RUN/STOP), Its look is Minibench's: the theme's colours (GUI.md, Colours), the text reversed so the colour RAM is the paper, as with chars14_mac; the screen's own colours come back at the end. And the mouse as in Minibench (click a file to choose it, a double click opens it, the scroll bar at the right as in a list, the keys named on the status line can be clicked: **OK** (RETURN) and **CANCEL** (RUN/STOP), as a dialog's buttons are named; the close box at the top left cancels too). A key the chooser does not know (the 1351's button can read as one in the KERNAL's keyboard scan) changes nothing: before 2026-12-11 it brought the list back to the chosen file just after the scroll bar had moved it. Later: icons, the hiding of unimportant files ([SYS.md](SYS.md), File types), the joystick. The answer is a path from the directory the chooser started in (sd2iec / CMD syntax: `/GAMES/SUB/:FILE`, `/←/:FILE` for a parent), and the drive is put back in that directory. Going above the start needs the directory's name, which the drive gives as the directory listing's header; where it gives none (the root of VICE's host-folder drive) the chooser stays below.

  Built: `common/chooser.inc`, in the skin of the program (below), about 2.6 KB of code with the mouse (and `common/ports.inc`) and 3.3 KB of data (144 entries); while it runs it has its own raster IRQ, to read the mouse once a frame, and puts back the one there was; `CHOOSE` (`cmds/choose.s`) is an example command that prints the chosen file as it can be loaded (`"/GAMES/:FOO",8`). Because of its size it is a **build-time option**. txed64 (OPEN) has its code and variables under BASIC's ROM ($A000, switched out while it runs: `CH_SEGS`); KLING (LOAD) has its code in its own memory and its variables over its file buffer, idle while choosing (`CH_VARS`). Both build it with `CH_STAY`: the drive is left in the chosen file's directory and the answer is the name alone, so a save goes back where the file came from. A double click opens only after a click: a file chosen by keys and then clicked is chosen, not opened.

**CHOOSE through the swap** (2026-12-14, CHOOSE 0.23, xdos64 0.20, READ 0.05; the user: "make CHOOSE use our REU swapping magic", "make choose stay in reu once loaded"): a program can have CHOOSE choose instead of carrying `chooser.inc`. `common/chooseswap.inc` (about 220 bytes): `choose_swap` with A the drive and X/Y the arguments (the end page kept, CHOOSE's drive, flags: bit 0 `/S`, the title, the mask) keeps the program in the REU (`sw_run`), CHOOSE runs full screen in its own look (the ROM font), and the program comes back where it was, its screen as it left it; carry clear and `CS_LEN` (0: cancelled), `CS_NAME`, `CS_DRV`, `CS_TYPE`. **How a program tells**: carry set means not done (A: `CSE_OLD` no xdos64 0.18, `SWE_REU` no REU, `SWE_ROOM`, `CSE_NONE` no CHOOSE 0.23 answered): then its own chooser, or the typed name. CHOOSE keeps itself in the REU when run so ([XDOS.md](XDOS.md#programs-loaded-from-the-reu), pinned): the first open loads it (VICE, a true 1581: 21 blocks), every later one is a DMA, no drive. READ 0.05 is the first: its O; its own chooser stays as the fallback (without it READ would be 3,108 bytes and 12 blocks smaller on disk and its variables 6.2 KB shorter: the text could start 6 KB lower).

**At once, then the directory** (2026-12-12; CHOOSE 0.19, KLING 0.46, txed64 0.31, MIDIPLAY 0.20, KLANG 0.17, CHECKLIST 0.17): each time it reads (opening, a drive, a directory or disk image, the parent, a fake folder) the chooser is drawn first, the list empty, with READING THE DIRECTORY on the message line (Minibench's words); the entries appear as they are read (each of the first screenful, then every 8th, the scroll bar growing), and the message goes when the reading ends. With `PORTS_BUSY` in the program the pointer is the busy cloud meanwhile, and while a CD is sent (0.76, the user: "chooser could indicate that it is busy with a busy mouse pointer": CHOOSE, txed64, CHECKLIST, READ, KLING; about 180 bytes; not KLANG and MIDIPLAY, full). The file's own load after it is the program's, the pointer off by then.

**Fake folders** (2026-12-12; CHOOSE 0.17, KLING 0.43, txed64 0.28, MIDIPLAY 0.17, KLANG 0.14, CHECKLIST 0.13): separators in a directory (`----DEMOS----`, `==GAMES==`: an entry whose name starts and ends with two or more of the same one of `-` `=` `*`, any type; one with no label, `--------`, ends the folder before it, the files after it at the top again: CHOOSE 0.18, Minibench 0.59, 2026-12-12) are shown as folders, as in Minibench ([MINIBENCH.md](MINIBENCH.md), Directories): the top level lists the files before the first separator, then a `DIR` per separator under its label; RETURN or a double click on one reads the directory again and lists only the files up to the next separator, the label as the header; ← or the back button comes back, the folder chosen. One level; real directories as before; no separators, no change. The answer is the file's real name, as before (the drive's directory is not changed by a fake folder). `common/fakedir.inc` (the test, shared with Minibench) and `ch_fake` in `chooser.inc`, about 270 bytes of code and 6 of variables; `CH_NOFAKE` leaves them out. Where memory was full: MIDIPLAY has `ch_fake` and fakedir.inc in HICODE (`CH_FAKEHI`), KLANG fakedir.inc after its font (`CH_FDFONT`, segment FONT2) and its tables to $5407 (variables from $5408, full), CHECKLIST its code to $4DFF (variables $4E00-$64FF, the lines from $6500), txed64 its file to $3E00 (MAIN $3600).

**A mask, and hidden files** (proposed 2026-12-11): the program tells the chooser what it opens, so the list holds only that: MIDIPLAY's OPEN shows `.MID` files, its LIB `.IN64` files, KLING's `.SN64`. A mask is a few CBM types and extensions (`,U .MID`); folders, disk images and partitions are always shown, so the user can still go where the files are. A key (`.`, as in Minibench's views) shows every file, and back. Hidden files belong here even more than in Minibench: a program's chooser has no reason to show the system's files at all.

- Filtered in the chooser, not by the drive: the DOS can list one type (`$:*=U`, the type after `=`: `LOAD"$:*=U",8`), but not folders and images beside it, nor an extension on a 1541 (its `*` matches only at the end of a pattern).
- The chooser's call gets the mask as a pointer (0: everything), as it gets its title.

**Skins** (proposed 2026-12-12, the user; built in KLING 0.36 and KLANG 0.06): the chooser takes the **skin** of the program using it, its font, glyphs (arrows, close box, scroll bar, title-bar stripes) and colours, so it looks like part of the program, not a different one. A skin is what `common/glyphs.inc` and `common/theme.inc` already define: the glyph names (`CH_UP`, `CH_CLOSE`, `CH_SB_THUMB`, `CH_STRIPES`, `CH_LEFT`, ...), the colour names, the font. **A program's skin is chosen when it is built**: the chooser takes `GLYPHS_FONT` as the program sets it (glyphs.inc, or font.inc, before it), and every glyph and colour is an assembler constant, an immediate in the code: no table, no translation at run time, nothing per character drawn. Text needs nothing either: chars14_mac keeps the ROM's reversed codes for text ($80-$BF; `fcode` gives the same), and both draw black ink on a paper colour per cell, so the list, the header, the keys' line, the chosen file (`COL_SEL`) and the scroll bar (`COL_BTN`) are the same code in both. What differs, under `.if` in `chooser.inc`:

- **chars14_mac** (`GLYPHS_FONT 0`: KLING, KLANG): the title bar as the program's own, on the paper: the close box, the title, the stripes in its long run of spaces and after the drive (`KLING V0.36 LOAD ≡≡≡≡≡≡≡≡ DRIVE 8 ≡`), the scroll bar in chars14_mac's arrows, track and thumb; a graphic character in a file name ($A0-$BF) shows as `?` (chars14_mac's $E0-$FF are the program's own). No font switch: the program calls it in its own font, light or dark. 33 bytes more than the ROM skin.
- **The ROM** (`GLYPHS_FONT` 1 or 2: txed64, CHOOSE, MIDIPLAY): as before, the title bar in `COL_TITLE_ROM` with the close box in `COL_CLOSE`; their binaries are byte for byte what they were.

Before (to KLING 0.35, KLANG 0.05) it always ran in the ROM font: a program in chars14_mac switched `$D018` for it and back, and included it in a scope of its own with the ROM's glyphs (KLING 0.34 gave chars14's, so its LOAD showed a `4` for the close box). **A run-time skin** (a small table the caller passes) is needed only for a chooser or dialog shared by several programs, kept in the REU or the core, which must draw in the skin of whichever program calls it; it is prototyped in UILAB (below). Minibench has no chooser of its own (it is the list itself); its builds are its skins.

**The run-time skin table** (a prototype, in UILAB 0.06: its SKIN select control switches between gui64's skin, chars14_mac, the one it starts in since 0.07, and the ROM font's while it runs). Apps keep their skin fixed when built (the user, 2026-12-12: switching while running is not needed in general; it is for a piece shared by all, as a chooser or a menu kept in the REU or the core, which must draw in the skin of whichever program calls it). So the table is small and the drawing stays as fast: the code reads `lda skin+N` where it read `lda #CH_NAME` (one byte more a use), no translation in the loops. Text needs nothing: chars14_mac's text codes are the ROM font's reversed ones ($80-$BF). UILAB's table, 16 bytes (a dialog's frame is frame.inc's style, 11 bytes, chosen by the skin and FRAME: Dialogs, above):

| Byte | What | ROM skin | chars14_mac skin |
| --- | --- | --- | --- |
| 0 | a blank paper cell | `CH_BLOCK` ($A0) | the same |
| 1, 2 | a menu's items, the one lit (colours) | `COL_BTN`, `COL_SEL` | the same |
| 3 | the font: $D018's character set bits (1-3) | $04 (the ROM's upper case set) | $0E (the font copied to $3800) |
| 4, 5 | the title bar's colour, the close box's | `COL_TITLE_ROM`, `COL_CLOSE` | `COL_PAPER` (the font draws the bar) |
| 6, 7 | the title bar's stripes, the close box | `CH_STRIPES`, `CH_CLOSE` | chars14_mac's |
| 8-11 | check box, radio button; the same on | `CH_BOX`, `CH_RADIO`, `CH_BOX_ON`, `CH_RADIO_ON` | chars14_mac's |
| 12, 13 | a track (scroll bar, slider) and its thumb | `CH_SB_TRACK`, `CH_SB_THUMB` | chars14_mac's |
| 14, 15 | the scroll bar's arrows | `CH_UP`, `CH_DOWN` | chars14_mac's |

The bytes 0-2 are all `common/popup.inc` needs: built with `PU_SKIN` = the table's address it reads them there, else it uses the names when built. Both columns come from `glyphs.inc` by name (UILAB includes it a second time in a scope `k14` with `GLYPHS_FONT = 0`). Switching (`skin_set`) copies the 16 bytes, copies the font to $3800 for chars14_mac (2K, in the program), sets $D018 and draws everything again: about 70 bytes of code, 48 of tables, 24 of BSS, and 20 bytes in the drawing; the font itself 2K (a program in chars14_mac has it already). The colours stay the build's theme (light or dark): both skins draw black ink on paper colours. For the core: the program would give the table's address, the core's chooser and menus read it.

**Two sizes** (proposed 2026-12-11): a **small** chooser that only asks for a name (typed, with the drive), as programs did before, small enough to be in every program and on any machine; and the **big** one, the list above, kept in the REU by the core and brought in fast when called. A program asks for a file the same way in both; with no REU (or no core) it gets the small one, or the big one when it carries its own copy ([MEMORY.md](MEMORY.md#three-kinds-of-programs)).

## Selections and the clipboard

Where text or items can be chosen in a range (the editor's text, planned):

- SHIFT + CRSR, or dragging with the mouse, selects; the selection is lit as the chosen item is (cyan, or reversed with the ROM font).
- DEL with a selection deletes it; typing replaces it.
- C= + X cuts the selection to the clipboard, C= + C copies it, C= + V pastes at the cursor: the way to move text around.
- C= + Z undoes, as many steps back as memory allows.

The shared clipboard (where it lives, its format, the calls, SCREEN's copy and paste for BASIC and CLI): [CLIPBOARD.md](CLIPBOARD.md), a design.

## Abstract sounds

Programs name a sound by **what happened**, not by how it sounds: `SFX_TICK` means "the chosen item moved", whatever the table makes of it. The names are in `common/ultapi.inc`. They are numbers in the core's built-in table (`data/tables/ui.s`, `UI.SN64`, [XDOS.md](XDOS.md#the-sound-driver)); a program plays one with `xcall "sfx_play"`, and is quiet without xdos64. Another table with its rows in the same places (`sfx_init` with its address) is another set of sounds for the same events: a sound theme, as the colours are a theme.

| Sound | Row | It means | Minibench plays it |
| --- | --- | --- | --- |
| `SFX_CLICK` | 0 | a button pressed | (not yet) |
| `SFX_TICK` | 1 | the cursor moved: in a list, a menu, between fields (the keys, the joystick) | the cursor keys, HOME |
| `SFX_SELECT` | 2 | something chosen directly: an item clicked, one of a few (a drive, a tab) | a click on a file; D, 8-11, the drives' buttons |
| `SFX_OK` | 3 | done, confirmed (row 4 its second half) | (not yet) |
| `SFX_BACK` | 5 | back a level, cancelled (row 6 its second half) | PARENT, DEL, the back button |
| `SFX_ERROR` | 7 | **a big error**: the machine or a device failed (a drive's error, a file not loaded or not saved, no answer) | the messages of failure |
| `SFX_OPEN` | 8 | opening: a directory or disk image entered, a file opened in a program | RETURN on a directory or an image, E |
| `SFX_CLOSE` | 9 | closing: quitting, a window or dialog closed | Q, C= + Q, the close box |
| `SFX_KEY` | 10 | a key pressed (typed into a text field; KEYCAPS) | (not yet) |
| `SFX_ALERT` | 11 | attention without a question: a warning, something to notice | (not yet) |
| `SFX_ACTIVATE` | 12 | the chosen thing does what it does: a program run, a default button | RETURN, R, fire or a double click on a program |
| `SFX_DENIED` | 13 | **a small error**, the user's: nothing to do there (the end of a list, a button that is off, a click on nothing, a key that does nothing here) | (not yet) |
| `SFX_ON` | 14 | a toggle switched on | TURBO on |
| `SFX_OFF` | 15 | a toggle switched off | TURBO off |
| `SFX_DONE` | 16 | a longer job finished: saved, copied (row 17 its second half) | (not yet) |
| `SFX_KEYUP` | 18 | a key let go (with KEY: a key's press and release, 2026-12-12) | (not yet) |
| `SFX_QUESTION` | 19 | the program needs input: a yes/no, a name, a choice (the user, 2026-12-12) | (not yet) |

- **Two kinds of error** (the user, 2026-12-12: "small error (user error, like clicking something) big error (i/o failure)"): DENIED for what the user tried that cannot be done (soft, short: nothing broke), ERROR for what failed (a drive, a file: the user needs to look). Never ERROR for a user's slip.
- **One event, one sound, however it was done**, with one exception: moving the cursor (TICK) and pointing at a thing (SELECT) are different acts, so a click that chooses a file plays SELECT where the cursor keys play TICK.
- **Short and quiet**: a tenth of a second or so; nothing for what happens all the time (the pointer moving, the screen redrawn).
- **The sounds are a KLING file** (the user: "these can be made into sonido file"): `UI.SN64` in the SOUNDS folder is built from `data/tables/ui.s` and is KLING's own format; xdos64 carries the same rows built in. **Planned**: the system loads `UI.SN64` (or the file the preferences name: a sound theme) at start into the core's table (`xs_init` takes any table's address already), so a table edited in KLING and saved is heard at the next start, no rebuild; the built-in rows stay as the fallback.
- Rows 4, 6 and 17 are not events: OK, BACK and DONE chain to them (a two-note sound).
- **Shaping them**: the sounds are the rows of `UI.SN64` on the disk; edit it in KLING, save, and bring it back into the source with `tools/sn64src.py ui.sn64 data/tables/ui.s` (the next build of xdos64 carries them). The rows 12-17 are first sketches.

## Transitions (2026-12-12)

Proposed by the user: a short effect from one screen to the next, **when a program is opened from Minibench and when it closes**, "C64-funky", small. Tried in UILAB 0.08 (tab 5 FX: an EFFECT select control, OPEN and CLOSE buttons; the status line shows the frames and the jiffies it took), from `common/fx.inc`. After trying them on the U64 the user liked TV OFF best and asked for a TV ON to open with, slides from the right and from the bottom, a duration slider, and the REU to speed it up: UILAB 0.11.

- **400 ms, the standard**: 20 frames on PAL, 24 on NTSC (from `app_caps`), timed by the raster (each frame's work done from the bottom border on, only the cells that change, top to bottom, so it stays ahead of the raster and none takes longer than a frame; measured 23-24 jiffies). **Another duration**: `fx_dur`, in frames of 20 ms (PAL's; NTSC gets a fifth more), 0 the standard. UILAB's DURATION slider: 200-800 ms in steps of 40 ms (2 frames), 400 at the start.
- **Acceleration** (`FX_EASE`, UILAB 0.15; the user: "ADD ACCELERATION TO EFFECTS", "WITH SLIDER FOR SPEED"): `fx_ease` 1 in (starting slow, speeding up), 2 out (starting fast, slowing down), 0 none; `fx_es` the strength, 1-255: the progress each frame gets, p, bent towards p*p (in) or its mirror (out), by fx_es/256. About 60 bytes. The effects that follow the progress (ZOOM, BLINDS, DISSOLVE, the slides, the TV's) follow the curve; FADE steps by the frame and does not. UILAB's ACCEL slider: the middle NONE, right IN 1-8, left OUT 1-7 (strength 32 * n - 1).
- **The border first** (`fx_bord`, UILAB 0.18; the user: "zoom open and close effects should include changing border color a part of effect ... first set border to blue first and only then begin the animation"): before the first frame of any effect the border is set to the next screen's border colour (`FX_BORD` + the colour; 0 leaves it), so the border does not keep the old screen's colour while the new one grows. UILAB sets it to the colour the effect ends in (open: the paper; close: black) and puts its own grey back when it redraws.
- **The whole screen at once** (`fx_fill`, the TV's dark and the final clear): the colour RAM first, then the cells, four pages a pass: each pass keeps ahead of the raster (about 6,400 cycles), so only the cells' pass can be seen a frame late, on rows 1-6, and with black ink on black that does not show.
- **The effects**, each both ways (`fx_dir`: 0 open, 1 close), each ending with the whole screen blank in `fx_paper` (open: the new program's paper; close: black, or what comes next):

| Effect | Open | Close | Bytes |
| --- | --- | --- | ---: |
| ZOOM | a box with a lit edge growing from a cell (the file's row under the pointer) to the screen: the Mac's | the screen shrinking back into the cell | 285 |
| FADE | the colours through the C64's brightness order up to white (half the screen a frame: a funky split) | down to black | 94 |
| BLINDS | four bands of ten columns closing from their left | from their right | 108 |
| DISSOLVE | the cells in a random order (a 10-bit LFSR), 1024 / frames + 3 a frame (about 54) | the same | 113 |
| TV | **TV ON**: the screen dark, a dot in the middle growing to a bright line (the first 3/8), the line opening out to the new picture, its two edges bright | **TV OFF**: the picture shut from the top and bottom to the middle row, a bright line shrinking to a dot | 318 (one entry, `fx_tv`: ON to open, OFF to close) |
| SLIDE RT | the new screen slides in over the old from the right, its left edge lit (`COL_SEL`); the old stays | with the REU, the old screen slides away to the right, its left edge lit, revealing the new; without, the new slides in over it from the left | 195 for both slides; with the REU 364 more, and 178 to find its pages |
| SLIDE UP | the same from the bottom (the new rises over the old) | the old slides down, revealing the new (without the REU: the new comes down over it) | (above) |

  Plus 315 bytes shared (the frame loop and its step, a division by the frames; the rectangle fill; the whole-screen fill; a multiply) and 63 of BSS with everything built (the slides' and the REU's 22 of them). Fitting: ZOOM for opening (it says where the program came from) and for closing back into its file; TV ON and TV OFF as a pair (the user's favourite); FADE for closing; BLINDS, DISSOLVE and the slides either way.
- **The slides and the REU**. A slide that moves the whole picture writes 2,000 bytes a frame (the screen and the colour RAM): the CPU at about 9-10 cycles a byte cannot do it in a frame and keep ahead of the raster. So **without an REU** nothing old moves: the new screen slides over the old, and only the strip it covers this frame is written (a few hundred cycles). **With an REU**, a CLOSE slide moves the old screen by DMA (a byte a cycle): before the first frame `fx_skeep` puts in the REU, for the screen and for the colour RAM, the new screen (blank, by a DMA with the C64's address fixed), its edge and the old screen side by side: from the right 25 rows of 80 bytes (new 39, edge, old 40), from the bottom 50 rows of 40 (new 24, edge, old 25). Each frame is then a window on them: 25 DMAs of 40 bytes a plane (the row's screen and colours one after the other, top to bottom, so each row is done long before the raster reaches it, NTSC too), or one of 1,000 a plane from the bottom. About 3,500 cycles a frame. OPEN is the same with or without it (nothing old moves). UILAB's FX tab says which: `SLIDES: REU DMA, AT 000000` (where, as Supermon writes it), `SLIDES: CPU (NO REU)`, or `CPU (NO REU PAGES FREE)`.
- **Which REU pages** (`fx_reu`, A = the REU's last bank, from `CAP_REU` or the program's own test, `APP_DETECT`): 16 pages, used only while a slide runs, so nothing of anyone's is lost (docs/XDOS.md, The REU): if the REU has an **EBR** (xdos64 has set it up), the 16 pages after the next free page of the `XDOS` partition: xdos64 keeps nothing there yet (its blocks are given from that page up), and the next one kept simply writes over what the slide left; they must be in that page's bank, off its last page, and within the partition, else the slides use the CPU (another program's partitions are never touched, and an EBR without an `XDOS` partition with room means no REU for the slides). **Without an EBR** the REU has no partitions, it is no one's: its first 16 pages. A service in the core to lend REU pages for a moment would do this for every program ([NEEDS.md](NEEDS.md)).
- **Using it**: define the effects wanted (`FX_ZOOM = 1`, `FX_FADE`, `FX_BLINDS`, `FX_DISSOLVE`, `FX_TV`, `FX_SLIDE`, and `FX_REU` with the slides) before `.include "fx.inc"`; once at the start, with an REU, `jsr fx_reu` (else `fx_ru` = 0); then set `fx_dir`, `fx_paper`, `fx_dur` (and `fx_row`, `fx_col` for ZOOM) and `jsr fx_zoom` (`fx_fade`, `fx_blinds`, `fx_dissolve`, `fx_tv`, `fx_sright`, `fx_sbottom`); it returns when done, `fx_n` the frames. Only names: a blank cell (`FX_BLANK`, `CH_BLOCK`), theme colours (`COL_SEL` the zoom's and the slides' edge; the TV's dark and bright from `COL_INK` and `COL_PAPER`); 4 bytes of zero page (`FX_ZP`). Not a raster-bar effect yet (it needs an interrupt of its own).
- **Built, for every program** (xdos64 0.16, Bench 0.68; [XDOS.md, Effects](XDOS.md#effects)): ZOOM, TV and FADE kept in the REU by xdos64, brought into a buffer the program lends (`xfx`). Bench grows the box from the file's row before every program it runs (ACTIVATE's 17 frames heard to the end before the disk's I/O), and switches the TV on when it comes back; PREFS's EFFECTS turns both off. The part's standard is shorter: 13 frames, 260 ms (NTSC 15, 250 ms; the user: "about 250ms"), the grow eased in and cubed (`fx_ease` 3: p\*p\*p, blended by `fx_es` 255; 1 and 2 the old p\*p). fx.inc's own standard stays 20 frames (`FX_N_PAL`, which a program may set), so UILAB and the slides are as they were.
- **More to try** (UILAB 0.23; the user: "ADD A FEW MORE TRANSITIONS TO UILAB"): WIPE (a lit edge across, open from the left, close from the right), ROWS (five bands of five rows, from their top or bottom), CURTAIN (from the sides to the middle, or the middle out); `FX_WIPE` builds all three (318 bytes). Candidates for the system's part once tried on the machine.
- **The plan as it was**: Minibench plays an OPEN transition (ZOOM from the chosen row, or TV ON) **before** it loads the program, and leaves the cleared screen as the loading screen. Playing it in a raster interrupt **while** loading would hide the 400 ms, but JiffyDOS (and the other fast loaders, and the Ultimate's own) turn the interrupts off during each transfer, so it would stutter and stop: before is the one recommended; the duration (or none) in the settings. And `sys_quit` (`common/app.inc`) plays a CLOSE transition when the program defines one (`APP_FX_CLOSE`), before the machine is put back.

### Quitting: the TV switched off

The user (2026-12-13): "there should be a transition when a GUI program quits (tv off, for example)." The picture shuts to the middle row, a white line shrinks to a dot, then black, in 13 frames (260 ms; NTSC 15), the border black first: the TV's OFF, in black and white in both themes. With it **`SFX_CLOSE`**, played to its end before the program gives the machine back (and before the disk's I/O). Then Bench (or any shell coming back through the REU) switches the TV on: OFF and ON as a pair. Bench's grow before a program runs stays, with its border now set in the grow's last frame, before the load (Bench 0.72; the user: "border should be set to the right final color immediately when the transition ends"); between the two TVs Bench keeps the screen black while it sets itself up, so BASIC's colours show only for the launcher's 2 frames or so. Bench has no quit in its builds (`MB_QUIT` 0); with one it would switch the TV off too.

- **One call** (xdos64 0.19, [XDOS.md](XDOS.md#effects)): `fx_quit`, the program's last step, in 6 pages it lends; `APP_QUITFX` in `common/app.inc` makes it `sys_quit`'s (20 bytes a program). The program's IRQ is stopped for it (its splits, its sounds; the pointer off); the part runs the sound driver itself.
- **Off with the effects** (PREFS's EFFECTS, `KD_NOFX`): no transition, as Bench's. **Without an REU** (or with CLI's built-in core, or an older xdos64): none, and no sound; nothing to wait for.
- **In**: READ, MIDIPLAY, CHECKLIST, CHOOSE, KLANG, KLING, UILAB, txed64, GETINFO, PREFS, SYSINFO, ISHOWSPEED, CALC, and the demos LISSAJOUS, BALLS, BOXES, KEYCAPS, ALARM CLOCK, PLANETS. Not in PUZZLE and RASTER (their raster splits would stop half way: the picture in the wrong font or a bitmap).

## Experiments (2026-12-12)

Ideas tried in UILAB first; a program uses them only once they are worth it.

- **Switches for comparing** (UILAB 0.17; the user: "can you add turbo toggle? to uilab. REU (for the effects) toggle?"). In the title bar after the title, small buttons with no padding and a blank each side (`X UILAB  V0.17 = TURBO REU ===  ♥ ✗ ? !  @`, `cmds/uilab_x.inc`), lit (`COL_ON`) when on, else the key letter yellow. **TURBO** (T or a click): the U64's turbo off and on (`common/turbo.inc`: only when an Ultimate's command interface answers and writing 15 to `$D031` makes the CPU measurably fast, so not in VICE nor with *Turbo Control* off: greyed then, and T says why, 0.27; the speed found is put back on quitting). **REU** (R): the transitions' slides and the dragged screen's rows by the REU's DMA or by the CPU (`fx.inc`'s `fx_ru`; there only with a REU whose pages were found), the FX tab's `SLIDES:` line says which. **The REU follows TURBO**: at the start and each time TURBO is switched, the REU is on at 1 MHz and off in turbo (the user: "effects and such should probably default to cpu if in turbo mode"; [SPEED.md](SPEED.md#the-reu): the DMA is a byte a 1 MHz cycle, the turbo CPU faster); the user's REU choice holds until TURBO changes again. In turbo the drag's split (below) is cycle-timed and lands in the wrong place: expected, said on the FX tab, not redesigned yet.
- **DECEL, the pointer's fine moves** (UILAB 0.17, a slider on FX under ACCEL; the user wrote "deceleration?" next to it): the counterpart of an acceleration, small slow mouse moves scaled down for precise pointing. Of each frame's move the first 4 counts go at (16 − n)/16 (n the slider, 0 off, 15 a sixteenth), the rest as they are (a fast move is as before, no jump between the two); the sixteenths left over are kept per axis, so moves finer than a pixel a count add up and none is lost. (ACCEL is the transitions' easing, fx.inc's `fx_ease`, whose OUT already slows them down; another reading of "deceleration" is inertia, the Amiga's dragged screen gliding on and slowing when let go: not built.)
- **Like buttons, for test builds** (UILAB 0.17, with FEEDBACK; the user: "a bunch of small buttons (icons) for me to click when i like an experiment and send them as feedback"): four one-cell icons left of the `@`, ♥ like, ✗ dislike, ? unclear, ! more of this (chars14_mac: a heart and a cross drawn into its spare $E0-$E1; the ROM's graphics set has both), one blank apart; a click or **C= + 1-4** sends a record at once, nothing typed, through the feedback line ([FEEDBACK.md](FEEDBACK.md#one-click-records)): the kind, the tab and its main settings and the switches, `LIKE: FX ZOOM 400 MS, ACCEL 7, SKIN GUI64, MENUS HYBRID, TURBO OFF, REU ON, DECEL 0`, with the screen. The status line then says `SENT: LIKE FX` (or `NOT SENT:`). **Their tooltips** (UILAB 0.24; the user: "ADD SOME HELP/TOOLTIPS TO LIKE/DISLIKE BUTTONS YOU PUT IN THE HEADER"): the pointer resting half a second on one, or on the `@`, puts on the status line what it does, `LIKE: SENDS A THUMBS UP (C= + 1)`, `DISLIKE: SENDS A THUMBS DOWN (C= + 2)`, `UNCLEAR: SENDS I DON'T GET IT (C= + 3)`, `MORE OF THIS: SENDS A WISH (C= + 4)`, `FEEDBACK: TYPE A NOTE, A BUG (C= + B)`; the line under it comes back when the pointer leaves, or before a click or a key does its work ([Tooltips](#tooltips-a-guideline-not-built-yet); `lab_hover` in `cmds/uilab_x.inc`, about 360 bytes, 84 of BSS). A way for a tester to vote on experiments in passing; a program could keep them in its test builds.

- **Display lists** (RASTER 0.02, `common/raster.inc`, [RASTER.md](RASTER.md)): raster effects as a list of entries run by one IRQ; two lists at once (UILAB 0.22): the screen above until a split line, the screen below from it, written from its own top, so a drag moves only the split ([RASTER.md](RASTER.md#two-lists-two-screens)). UILAB's dragged screen and SPLITS both run on it.

- **The screen dragged down, as on the Amiga** (UILAB 0.12, `cmds/uidrag.inc`). Press on the title bar and drag down (or D: a row down, then CRSR down/up); let go and the screen stays there; drag it back to row 0 (or HOME, CANCEL: RUN/STOP or ←, D) and the program is back, its screen as it was to the byte. While it is down the program is **suspended** (the user: fine, it "would complicate things a lot"; 0.19: "it cannot do screen input/output in a normal way, because everything moved in memory"); the keys are the drag's: 0-7 the bitmap, + and - the next.
- **The hand: drag it anywhere** (UILAB 0.19; the user: "the only thing one can do is to drag it back up to the top. so this should be indicated by mouse cursor as a palm (macpaint "pan" hand) in the area (title bar pointer stays like it is). draging screen by grabbing below the title bar (where this hand is) should also drag the screen"). Over the dragged screen below its title bar the pointer is the **pan hand** (open; closed while held, [below](#input-devices)); a press there drags the screen as the title bar does, the row held staying under the pointer (up to row 0 and let go: the program is back). Over its title bar and above it, the arrow.
- **The screen behind to the front** (UILAB 0.19; the user: "clicking on the top "behind" screen should bring it too the front. clicking again or cancel (run/stop, <- , etc) should bring the other screen back to the front"). The screen behind is the bitmap shown above: a click on it brings it to the front, whole (the bitmap on all 25 rows, its border black, the arrow over it; bank 0's video matrix filled below too). A click anywhere, CANCEL or another key brings the program's screen back to the front **where it was**, as dragged (the Amiga's depth arrangement keeps each screen's position too); 0-7, + and - still choose the bitmap meanwhile, to look through memory whole. The program stays suspended throughout. The IRQ: with the bitmap in front only the one at line 14 runs (the bitmap's registers, black, the KERNAL's IRQ).
- **What shows above**: a hires bitmap, one of the 8 places the VIC-II can show one: 4 banks ($DD00) x 2 halves ($D018 bit 3), chosen with BITMAP on the FX tab (a select control) or 0-7 while down. Set bits white, clear ones dark grey ($1B in its video matrix), the border black. The VIC-II reads RAM everywhere, but for the character ROM at $1000-$1FFF and $9000-$9FFF in banks 0 and 2: **$0000** the zero page, the stack, the screen ($0400: the rows above the split hold $1B, the bitmap's colours), UILAB's code, then the ROM font; **$2000** code and data, the pointer's sprite ($3780) and chars14_mac ($3800); **$4000** UILAB's HICODE and variables; **$6000** free RAM (the bank's matrix at $7800 and sprite at $7C00 in its last rows); **$8000** free RAM, then the ROM font from $9000; **$A000** the RAM under BASIC; **$C000** the EDITOR area, the core ($CC00) and the RAM under the I/O (the bank's matrix and sprite at $D800); **$E000** the RAM under the KERNAL (xdos64's library). Each bank needs a video matrix and the pointer's sprite in it (the pointer shows over both parts): $0400/$3780 in bank 0, $7800/$7C00, $8800/$8C00, $D800/$DC00 (under the I/O), filled when chosen.
- **The frame** (UILAB 0.22: two display lists on RASTER, [RASTER.md](RASTER.md#two-lists-two-screens); before, a chain of 3-6 raster IRQs of its own, the same lines): A, the screen behind: at 14 (vertical blank on both) 25 rows and black, then with interrupts on the REU's step and the KERNAL's IRQ (once a frame: TIME counts frames); at 46 the bitmap's registers. B, the program's screen, from the split S = 48 + 8d: the text's $D011, $DD00, $D018 at about cycles 55-69 of the last bitmap line (after its last fetch, before the bad line's, room for the pointer's sprite DMA), the border last; at 249 24 rows (the borders stay open), at 251 the paper below; its bottom edge (251 + 8d, if seen: PAL to 299, NTSC to 12 after 262) in its border colour; on PAL at 300 black (the U64's HDMI shows those lines). In the opened border the VIC-II shows $3FFF: 0 while dragged.
- **Moving the screen**: rows d-24 of the screen are rows 0-(24-d) of the program's screen, kept at the start (2,000 bytes; with an REU also in the slides' 16 pages, fx.inc); rows the drag pushes off the bottom are not stashed in the hidden rows above, since bank 0's bitmap takes its colours from $0400's rows there. **Straight to the pointer's row** (UILAB 0.22; the user: "screen drag feature could pehaps move screen in bigger chunks than one line at a time. this could make it feel more responsive"; before, a row a step, about 2 frames a row: 40-45 frames, 0.8-0.9 s, from top to bottom): **with an REU** in one step, the rows fetched (25 DMAs of 40 bytes a plane, about 5 lines a row) and those hidden going down filled (about 6 lines a row) after the top IRQ with interrupts on, ahead of the raster (8 lines a row); **without**, the CPU copies from the top down from just below the split (old or new), behind the raster, about 15 lines a row: that frame shows the old screen whole, the next the new one whole; going up 10 rows at most a step, so the copy ends before the next frame shows its rows (bottom to top in two steps). Tear-free on PAL and NTSC (VICE). CRSR still a row a key (SHIFT+CRSR down is CRSR up on the C64: no second key there).

## Shared code and building blocks

`common/`: `sys.inc` (the ROM entry points and system variables the programs use) and `rom.inc` (the full reference they are taken from, documented and undocumented apart), `theme.inc` (colours), `font.inc` (font codes, the `fcode` and `stext` macros for text in the source), `text.inc` (writing text and numbers to the screen), `ports.inc` (the control ports, mouse movement, the pointer), `popup.inc` (pop-up menus, pull-down menus, select controls), `frame.inc` (a dialog's frame), `options.inc` (an options dialog), `swatch.inc` (a colour field and its chooser of swatches: `sw_draw` A the colour, X, Y the row and column, carry set lit; `sw_choose` the same, modal, carry clear: A chosen, set: cancelled; `SW_HOOK` called with each colour lit, for a live preview; about 630 bytes of code, 128 of names, 195 of BSS). A new program starts from these and from the layout above.

**`common/popup.inc`** (UILAB 0.06; for KLING, KLANG, MIDIPLAY next): one modal routine for the three kinds of menu above. A menu's data is `.byte N, W` (items, width in cells) and N strings ended by 0, in the codes put on the screen (`fcode` in chars14_mac; $80 + the screen code in the ROM fonts: the same codes for text). `popup` (at `pu_r`, `pu_c`: a pull-down), `popup_ptr` (at the pointer: a pop-up menu), `popup_select` (the current choice over a button): A/X the menu, Y the item lit, `pu_btn` the mouse button held when it opened (0 by a key). Carry clear: A the item chosen; carry set: nothing, `pu_why` says why (RUN/STOP or let go away; a click outside, the button still held, so the program can open another title; a key it does not use, in A: the next pull-down; its hook, for a menu bar's sliding). `pu_item` gives an item's string (for "FILE: SAVE" on the status line). It saves the cells and colour RAM under the menu (`PU_MAX` cells, 128 by default: 256 bytes) and puts them back. The program gives `pu_tick` (its once-a-frame routine: wait, read the ports, move the pointer), the 1351 from `ports.inc`, `SCREEN`, `COLRAM`, and 6 bytes of zero page (its own with `PU_ZP`). About 850 bytes of code, 280 of BSS. The mouse's buttons read as keys by the KERNAL's scan (a 1351's left button on port 1's fire line, the right on its up line): UILAB throws away the keys typed while a port 1 line is pressed, as KLING skips the scan.

## Aims not yet reached

- One way to ask a question and to type a name (KLING and Minibench each have their own).
- The C= + key commands in every program (C= + Q everywhere; C= + O, S, N in KLING and txed64).
- Help on screen: a key that shows all keys.
- Sounds ([above](#abstract-sounds)): Minibench plays them when xdos64 is loaded (the core's sound driver); the other programs not yet (BALLS has the driver built in, with its own table: a demo's sounds, not the abstract ones).
- Fonts as build-time variants (above): KLING in the ROM font, the lower-case set, one build option shared by all programs (Minibench has its own, `MB_ROMFONT`).
