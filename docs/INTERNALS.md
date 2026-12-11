# Implementation notes

Details of how things are (or will be) built, kept here for reference, out of the pages that describe what the programs do. Each section names the page it belongs to.

## Lines in memory, and our own LNKPRG

For: resources ([RESOURCES.md](RESOURCES.md)): the definitions and assigns files ([COMMANDS.md](COMMANDS.md)), the apps list ([MINIBENCH.md](MINIBENCH.md#opening-documents-the-apps-table)), the editor's lines mode ([EDITOR.md](EDITOR.md)).

These files are kept as BASIC keeps a program: lines linked one to the next, each `link (2) number (2) text 0`, the end two zeros; the file is a PRG with a load address. So:

- **Loading is the KERNAL's LOAD**: the file goes into memory as it is, with nothing to read line by line, split or convert; then the links are set for where it landed. Less code than reading a SEQ file, and faster.
- **Less space**: no conversion buffer, and a line is found by following links, not by reading text.
- **The text is stored as typed, not tokenized**: a shell compares the words byte by byte (no keyword tokens to undo: `SONIDO64` would otherwise hold the token for ON).
- **The line numbers** give the order (the first matching line wins), and room to insert between.
- **The load address says where it lives**: `$A000` for a list the core keeps under BASIC's ROM (a LOAD with `,1` writes it straight into that RAM: writes always go to the RAM under a ROM), or wherever the shell loads it.

The editor tells such a file from a BASIC program by its load address (a BASIC program loads at $0801, a list elsewhere) and saves it with the same address. Only this form is read: the shells and the core do not read SEQ files for their lists, which saves the code for reading a file byte by byte and splitting it into lines. A list made elsewhere as text is converted in the editor: opened as a SEQ file, saved in lines mode.

One set of routines for programs, text, lists and assigns, `common/lines.inc`, taken out of TXED64 (planned):

| Routine | What |
| --- | --- |
| `ln_load` | LOAD a list's file to an address and relink it |
| `ln_relink` | our **LNKPRG**: set every link from a start address, return the end |
| `ln_next`, `ln_find` | walk the lines; find one by number (as FINDLN) |
| `ln_word` | find the line whose first word starts with a given word (the commands' lookup) |
| `ln_insert`, `ln_delete` | make room or close it (the editor's `replace`) |

**Why not BASIC's own LNKPRG ($A533) and FINDLN ($A613):** they work only on the BASIC program, at TXTTAB. A list is not the BASIC program, and it must survive the programs a shell runs, so it lives elsewhere. And while BASIC's ROM is switched out (to reach a list kept in the RAM under it, [XDOS.md](XDOS.md#where-the-lists-would-live-and-why-under-basics-rom)) BASIC's routines cannot run at all, since they are in that ROM. Our own versions work on lines anywhere. (TXED64's `relink` already does this for its text; it moves into lines.inc.)

Where the lists live:

| Where | When |
| --- | --- |
| inside the shell | a built-in default |
| next to the shell in the TPA | read from disk each time the shell comes back (it is reloaded after every program): fine for a short list, slow on a 1541 for a long one |
| kept by the core (xdos64) | read once and kept for every shell, so coming back is quick |

## Assigns in the core

For: [COMMANDS.md](COMMANDS.md#file-specs-and-assigns).

The core never parses `ASSIGNS`. The shell or the ASSIGN program reads it and hands the core fixed-size entries: the name in 4 bytes (padded with spaces), a length, the spec. The lookup compares the 4 bytes before the `:` (padded the same way) with each entry and copies the spec in front of the rest of the name. Eight entries of 32 bytes fill one page.
