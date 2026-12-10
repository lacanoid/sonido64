# Resources (planned)

A **resource** is a list of numbered text lines in memory, linked one to the next as BASIC keeps a program, but not tokenized. A **resource file** is one on disk: a PRG whose load address is not BASIC's $0801. The editor, txed64, opens and saves them in its LINES mode ([EDITOR.md](EDITOR.md)), so every resource is made and changed as plain text.

```
10 ; AMIGADOS COMMANDS FOR IMON
20 DIR      $%
30 DELETE   @S:%
```

Programs read only this form, never a SEQ file, to keep their code small: text made elsewhere is opened in the editor as a SEQ file, switched to LINES with F1, and saved. How the lines are kept and found: [INTERNALS.md](INTERNALS.md#lines-in-memory-and-our-own-lnkprg).

## Two that already exist: BASIC programs and directory listings

The same form is older than this project: two things every C64 has are already resources.

- **A BASIC program** is a resource whose lines are tokenized: the same links, the same line numbers, at $0801. The editor's BASIC mode is its LINES mode with the keywords tokenized; the routines that find a line by its number, walk the links and relink after a change are the same for both (BASIC's own FINDLN and LINKPRG do it for a program).
- **A directory listing**, as a drive sends it for `LOAD"$",8`, is one too: a load address ($0801), then a line for the header, one per file and one for the blocks free, each with a link and a number: the file's size in blocks, the header's drive number, the blocks free. `LIST` shows it because it has a BASIC program's form. So a program can read a directory as it reads any resource: by following the links, the number of each line its blocks, the text its name and type in quotes; and a listing saved to a file is a resource file whose numbers are blocks.

So the line number is an identifier in a resource file, a BASIC line's number in a program and a size in a listing: the form is the same, what the numbers mean is the file's kind. Minibench reads its listing from the drive as such lines (`read_dir`, channel 2: the link passed over, the number as blocks, the name in quotes, the type after it).

## What is kept as resources

| Resource | What | Where it is described |
| --- | --- | --- |
| `NAME.APP` | a program file: what a program is, where, what it opens and needs; amon's holds its commands (built: `AMON.APP`) | below |
| `ASSIGNS` | device names and paths (`SYS:`, `C:`) | [COMMANDS.md](COMMANDS.md#file-specs-and-assigns) |
| `APPS` | which program opens which documents | [MINIBENCH.md](MINIBENCH.md#opening-documents-apps-planned) |
| icons | Minibench's file icons, a program's own icon | below |
| sprites | mouse pointers, a game's figures | below |
| characters | custom characters, a whole font | below |

## Program files (.APP)

A **program file**, `NAME.APP`, tells how to run a program, as Windows's `.PIF` (program information file) and a Linux `.desktop` file do: where it is, what it opens, what it needs. Its lines are a resource, and **a line's first character says what the line is**, so the line numbers are only its order:

| First character | The line | Example |
| --- | --- | --- |
| `?` | the title, a line of help | `?SONIDO64, THE SID SOUND EFFECT EDITOR` |
| `^` | the executable: a file spec, or a folder where the program is (its name then the `.APP`'s) | `^*:SONIDO64`, `^U:/USB0/C64/SIDPLAY.PRG` |
| `=` | an assign the program wants ([COMMANDS.md](COMMANDS.md#file-specs-and-assigns)) | `=SND 8://SOUNDS/` |
| `.` `,` | documents it opens: an extension, a CBM type | `.SN64 .SON64 ,U` |
| `+` `!` `#` | its letters: capabilities, requirements, memory written ([SYS.md](SYS.md#the-letters)) | `+PNEAJKG !M #TB` |
| `&` | data: a name, then bytes in base32 (below): a sprite, a character, a sound | `&POINTER AAAAAH...` |
| `;` | a note, for people | `; SAVE WITH S` |
| a letter | the program's own lines: amon's commands | `DIR $%` |

```
10 ; AMON.APP: AMON'S PROGRAM FILE
100 ?AMON, THE SHELL: AMIGADOS'S COMMANDS
110 ^*:AMON
120 +PNEIODTK #TKL
1000 DIR      $%
1010 TYPE     T %
```

Every kind but the program's own is read the same way by every reader: Minibench, a shell, INFO. A reader takes the kinds it knows and passes over the rest, so a kind can be added later without breaking an old reader.

**Why a file of its own, beside the program.** A program we did not write (a game, a tool on the USB stick) cannot carry its letters in its first block ([SYS.md](SYS.md#the-letters)): its `.APP` can, and says where it is, so a folder of `.APP` files is a menu of programs kept anywhere. A program brings its own `.APP`; no shared list is edited. What it costs on a 1541: a directory entry and a block each, and a file read for each, so a listing reads a `.APP` only when its program is opened, and `APPS` (Minibench's planned list) can stay as the fast index, made from the `.APP` files.

The name: `.APP` says it is about a program. On sd2iec and CMD drives a `NAME.APP` could later also be a folder holding the program and its files, as a Mac's `.app` is.

amon reads `AMON.APP` (now: its commands, the letter lines); the other kinds are planned for Minibench (opening documents, the requirement check before a run) and for amon's requirement checks.

## Finding a resource by its number

A resource's line number is its **identifier**: two bytes, found by following the links and comparing the number, with no name to read or compare (as BASIC's FINDLN finds a line). The high byte can name a **group** and the low byte the member, so a group is found by one byte: all lines from $1000 to $10FF, say, are the pointers, and `$1003` is the fourth. The numbers can be kept in the source as constants, and a resource file keeps them as they are when the editor saves it.

| Lines | A group (example) |
| --- | --- |
| 10-999 | text: commands, assigns, apps |
| $1000-$10FF | mouse pointers |
| $1100-$11FF | icons |
| $2000-$20FF | characters (the low byte the screen code) |

A program wanting pointer 3 looks for line $1003; one wanting all icons walks from the first line at $1100 or above while the high byte is $11.

## Binary data as text: base32

Sprites, characters and sounds are bytes, but a resource is text, so it can be opened in the editor and passed around as text. Bytes are written in **base32**: RFC 4648's alphabet, `A`-`Z` for 0-25 and `2`-`7` for 26-31, without the `=` padding. Letters and digits only, upper case, so it reads the same in either character set, has nothing the editor or the shells treat specially (no spaces, quotes, colons), and a PC decodes it with standard tools.

| Data | Bytes | Base32 |
| --- | --- | --- |
| a sprite | 63 | 101 characters |
| a character | 8 | 13 |
| a sound's row (Sonido64, the JOUST64 driver) | 12 | 20 |
| a whole effect of 8 rows | 96 | 154 |

Each fits one line (up to 250 characters), so **one line is one resource**, named by its line number, with a name word for people:

```
200 &POINTER AAAAAH777777...
210 &BEEP    GEZDGNBVGY3TQOJQ...
```

- 5 bytes are 8 characters; the last group is shorter (as many characters as its bits need, the rest of the byte zeros).
- Decoding is about 50 bytes of 6502: a letter less `A`, a digit less `2` plus 26, then 5 bits at a time into the bytes. A build tool encodes (`tools/lines.py` is the place).
- Hex was the other letters-and-digits choice: simpler to decode but twice the bytes; base32 is 1.6 times.

What a user draws by eye (a mouse pointer) can still be written as a picture, below; the data form is for what is made by a program (Sonido64's sounds, a font converted from a PC) or kept small.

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
- A picture over several lines (a sprite's 21 rows) against one identifier a resource: settled for data, one line in base32 (above); for pictures drawn as text, its first line's number names it.
- Where a program finds its resources: beside it, through an assign (`RES:`), kept by the core.
