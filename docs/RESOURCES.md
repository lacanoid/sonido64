# Resources (planned)

A **resource** is a list of numbered text lines in memory, linked one to the next as BASIC keeps a program, but not tokenized. A **resource file** is one on disk: a PRG whose load address is not BASIC's $0801. The editor, txed64, opens and saves them in its LINES mode ([EDITOR.md](EDITOR.md)), so every resource is made and changed as plain text.

```
10 ; AMIGADOS COMMANDS FOR IMON
20 DIR      $%
30 DELETE   @S:%
```

Programs read only this form, never a SEQ file, to keep their code small: text made elsewhere is opened in the editor as a SEQ file, switched to LINES with F1, and saved. How the lines are kept and found: [INTERNALS.md](INTERNALS.md#lines-in-memory-and-our-own-lnkprg).

## What is kept as resources

| Resource | What | Where it is described |
| --- | --- | --- |
| `COMMANDS` | the shell's defined commands, a command set | [COMMANDS.md](COMMANDS.md#defined-commands) |
| `ASSIGNS` | device names and paths (`SYS:`, `C:`) | [COMMANDS.md](COMMANDS.md#file-specs-and-assigns) |
| `APPS` | which program opens which documents | [MINIBENCH.md](MINIBENCH.md#opening-documents-apps-planned) |
| icons | Minibench's file icons, a program's own icon | below |
| sprites | mouse pointers, a game's figures | below |
| characters | custom characters, a whole font | below |

## Finding a resource by its number

A resource's line number is its **identifier**: two bytes, found by following the links and comparing the number, with no name to read or compare (as BASIC's FINDLN finds a line). The high byte can name a **group** and the low byte the member, so a group is found by one byte: all lines from $1000 to $10FF, say, are the pointers, and `$1003` is the fourth. The numbers can be kept in the source as constants, and a resource file keeps them as they are when the editor saves it.

| Lines | A group (example) |
| --- | --- |
| 10-999 | text: commands, assigns, apps |
| $1000-$10FF | mouse pointers |
| $1100-$11FF | icons |
| $2000-$20FF | characters (the low byte the screen code) |

A program wanting pointer 3 looks for line $1003; one wanting all icons walks from the first line at $1100 or above while the high byte is $11.

## Pictures as text

Pictures are small grids of bits, so they can be written as lines of text, a character a pixel, and edited in the editor as text:

```
100 SPRITE POINTER
110 **......................
120 ***.....................
130 ****....................
140 *****...................
```

- **A sprite**: its name, then 21 lines of 24 pixels (`*` set, `.` clear). A multicolour sprite: 12 pixels a line, a character for each of its four colours (`.`, `1`, `2`, `3`).
- **A character**: 8 lines of 8 pixels, after a line with its code; a font is many of them.
- **An icon**: a few characters with their codes, or the pixels of each, as the glyph tables are ([GLYPHS.md](GLYPHS.md)).

A program turns them into bytes when it loads them (or a build tool does, for the ones built in). The text is larger than the bytes (a sprite: about 600 bytes of text for 63 of data), so resources are for what a user changes; what is built in stays bytes.

## To settle

- The line format of pictures: the header word, the characters for the colours.
- Whether one file may hold resources of several kinds (an app's icon in its `APPS` line, a set of pointers).
- Which groups (high bytes) are which kinds.
- A picture over several lines (a sprite's 21 rows) against one identifier a resource: its first line's number names it, or a picture fits one line (a sprite's 63 bytes are 126 hex digits, under the 250 a line holds).
- Where a program finds its resources: beside it, through an assign (`RES:`), kept by the core.
