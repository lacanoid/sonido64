# Implementation notes

Details of how things are (or will be) built, out of the pages that describe what the programs do. Each section names the page it belongs to.

## Lines in memory, and our own LNKPRG

For: resources ([RESOURCES.md](RESOURCES.md)): the definitions and assigns files ([COMMANDS.md](COMMANDS.md)), the apps list ([MINIBENCH.md](MINIBENCH.md#opening-documents-the-apps-table)), the editor's lines mode ([EDITOR.md](EDITOR.md)).

These files are kept as BASIC keeps a program: lines linked one to the next, each `link (2) number (2) text 0`, the end two zeros; the file is a PRG with a load address. So:

- **Loading is the KERNAL's LOAD**: the file goes into memory as it is, with nothing to read line by line, split or convert; then the links are set for where it landed. Less code than reading a SEQ file, and faster.
- **Less space**: no conversion buffer, and a line is found by following links, not by reading text.
- **The text is stored as typed, not tokenized**: a shell compares the words byte by byte (no keyword tokens to undo: `KLING` would otherwise hold the token for ON).
- **The line numbers** give the order (the first matching line wins), and room to insert between.
- **The load address says where it lives**: `$A000` for a list the core keeps under BASIC's ROM (a LOAD with `,1` writes it straight into that RAM: writes always go to the RAM under a ROM), or wherever the shell loads it.

The editor tells such a file from a BASIC program by its load address (a BASIC program loads at $0801, a list elsewhere) and saves it with the same address. Only this form is read: the shells and the core do not read SEQ files for their lists, which saves the code for reading a file byte by byte and splitting it into lines. A list made elsewhere as text is converted in the editor: opened as a SEQ file, saved in lines mode.

One set of routines for programs, text and lists, taken out of txed64 (planned, not built; its file needs a name: `common/lines.inc` now holds the raster lines' names, [RASTER.md](RASTER.md)):

| Routine | What |
| --- | --- |
| `ln_load` | LOAD a list's file to an address and relink it |
| `ln_relink` | our **LNKPRG**: set every link from a start address, return the end |
| `ln_next`, `ln_find` | walk the lines; find one by number (as FINDLN) |
| `ln_word` | find the line whose first word starts with a given word (the commands' lookup) |
| `ln_insert`, `ln_delete` | make room or close it (the editor's `replace`) |

**Why not BASIC's own LNKPRG ($A533) and FINDLN ($A613):** they work only on the BASIC program, at TXTTAB. A list is not the BASIC program, and it must survive the programs a shell runs, so it lives elsewhere. And while BASIC's ROM is switched out (to reach a list kept in the RAM under it, [XDOS.md](XDOS.md#where-the-lists-would-live-and-why-under-basics-rom)) BASIC's routines cannot run at all, since they are in that ROM. Our own versions work on lines anywhere. (txed64's `relink` already does this for its text.)

Where the lists live:

| Where | When |
| --- | --- |
| inside the shell | a built-in default |
| next to the shell in the TPA | read from disk each time the shell comes back (it is reloaded after every program): fine for a short list, slow on a 1541 for a long one |
| kept by the core (xdos64) | read once and kept for every shell, so coming back is quick |

## Assigns in the core

For: [COMMANDS.md](COMMANDS.md#file-specs-and-assigns).

The core never parses an assigns file: it keeps a table (a page in the REU) of entries of varying length (flags, the drive, the name and its path of up to 63 bytes; a name may have several places), which ASSIGN reads and writes whole through `f_assign`. `f_open` compares the 1-4 letters before the `:` with each entry. Built in 0.83, the table so since 0.86: [FILEAPI.md](FILEAPI.md#as-built-086-the-table).
