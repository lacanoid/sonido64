# One editor for BASIC, the languages and txed64

**A design; the first two pieces are built; the plan for 0.87 is [below](#the-plan-for-087-one-source-built-in), step 1 built.** The user, 2026-12-27: "think about how could we combine cedit and languages to be more compact and modular"; the shared CEDIT "could have hooks, etc, to set tokenization table and modes (similar to ones in txed). it should provide fundamental editing core. renum, io to seq and like can perhaps be swapped in as needed"; "if cedit for basic fits into EDITOR area, so should the editors for languages"; "perhaps even txed could just be a frontend/client for cedit?"

## What there is (bytes, measured)

| Part | CEDIT | the languages' (`languages/editor.asm`) |
| --- | --- | --- |
| lines on the screen: scrolling, pages, a line typed, found, put in | about 1,000 | 1,500 |
| keys: the F-keys' texts, the prompt | 100 | 290 |
| LIST, NEW, RENUM, a command's arguments | 450 | 650 |
| files: names, LOAD, SAVE, the drive's answer, the progress block | 700 | 1,350 |
| DIR | – | 250 |

So each language carries about 4 KB that does what CEDIT does in 2.5 (6.1-6.3 KB with its tables, texts and the mouse, by the 0.86 builds), and a fix in one is not in the other (APL has a third).

**The keys**, the same in every client: C= + F1, F3, F5, F7 the pages; C= + CRSR DOWN, RIGHT the bottom row, the line's end; **HOME** (first C= + HOME; swapped 2027-01-01) back to where the input in hand began, after the prompt. The core notes that row when it begins to wait, and moves it with the screen. Built in CEDIT 0.03 ([CEDIT.md](../CEDIT.md#using-it)) and, in 0.87, in the languages.

Built in 0.86:

- **`common/edpage.inc`**: the pages (C= + F1, F3, F5, F7) for CEDIT, `comp.asm` and APL: one source for both assemblers, 140 bytes. What a line is, the editor around it says (`ed_first`, `ed_next`, `ed_prev`, `ed_top`, `ed_bot`, `ed_show`).
- **CEDIT's parts swapped in** ([CEDIT.md](../CEDIT.md#memory-and-hooks)): a core of 1.4 KB and a slot of 512 bytes, its parts in the RAM under the I/O.

## The plan for 0.87: one source, built in

Instead of the resident core below: five of ten languages have tables at $C000 now, and the languages' editor is twice what fits there ([PROPOSALS.md](../PROPOSALS.md), 1).

**As it was** (measured 2026-12-31). One source existed already: 2,835 lines in the middle of FORTRAN's compiler, `languages/comp.asm`. The other languages' builds cut pieces out of it and exchanged lines of its text, each build 10 to 32 times. So a fix did reach them, but a changed line could break another language's build, and what differs between them was written nowhere. In the programs it is 5,100 to 5,500 bytes (CBASIC, SNOBOL, MASM64, PROLOG, FORTH; XBASE takes 1,800): the listing and its scrolling 1,040, LOAD and SAVE 790, the shell's part 470, DIR 250, RENUM up to 680.

| Step | What | Gives | How it is checked |
| --- | --- | --- | --- |
| 1, **built** | the editor in a file of its own, `languages/editor.asm`; what a language wants different is marked there, `;@IF SNOBOL* PROLOG` ... `;@ELSE` ... `;@FI`, in about 60 places (`languages/editor.py` says how) | no change for users; safe to work on | all 15 programs, the C128's too, are **the same to the byte** |
| 2, **built** | HOME back to the input in every language, the C128's too; 92 bytes. CEDIT's other keys were there already, except in XBASE, at ALJABR64's `>` and at FORTH's `OK`: no listing there to scroll, so no pages, and no C= + CRSR DOWN, RIGHT (to decide: these two would make sense there too) | the same keys everywhere | VICE, every language |
| 3 | DIR and RENUM as parts (`languages/parts.py`) | up to 900 bytes more for programs in each | tests, VICE |
| 4 | `/B`, `NAMES` in more languages (when wanted) | from the prototype, once instead of ten times | the CLI batch test: languages one after another |
| 5 | with an REU: the editor out of the way while a program runs, 6 ms each way | about 5 KB more data for COBOL, PROLOG, SNOBOL | measured first |

**CEDIT128** (the user, 2027-01-01: "i guess we will need cedit128 if we are to integrate it well with languages"): not built; what was found. The languages for the C128 have the editor already (`editor.asm` is one source for both), so it is for `READY.`, with BASIC 7.

- **It fits**: CEDIT's 1.4 KB and its slot of 512 bytes go to $1300-$1BFF, the C128's free low memory (2,304 bytes), its parts to bank 1's top, kept from BASIC by its limit there. BASIC 7 has the same vectors at $0302-$0309.
- **No RENUM in it** (the user, 2027-01-01): BASIC 7 has `RENUMBER`.
- **What is there already**: `RENUMBER`, `DELETE`, `AUTO`, `DLOAD`; the C128's own ESC keys (the line's end, scrolling). What is missing: the listing that scrolls under CRSR UP and DOWN, the pages, HOME back to the input, text mode, `MERGE`.
- **New work**: reading a row off the 80-column screen (the VDC; `rt_scrad` does it for the languages), tokens of two bytes, the ROM's addresses (`$AF00`'s table has `CRUNCH`, `FNDLIN`, `LINGET`).
- **A limit**: MASM128's programs go to $1300 too, as MASM64's go over CEDIT at $C000: one or the other.
- **With CBASIC128**: its editor is built in, as the others'. `READY.` with CEDIT128 is where the same program runs uncompiled.

**One walk over all lines, for clients** (the user, 2027-01-01: CEDIT could have a function for clients which goes through all the lines; "this could be used to do linkprg, renumber, etc... individual languages/clients could provide functions to change source code to fix GOSUBs and such"). To be designed with step 3, where RENUM becomes a part. As proposed: the editor calls the client for each line with its number and text; the client answers *go on*, *changed* (a new text in the editor's buffer, perhaps of another length: the editor moves what is behind and links again) or *stop*.

| Who | What its routine does |
| --- | --- |
| RENUM | one walk for the new numbers, one in which the client changes those in its line: `GOTO`, `GOSUB`, `THEN` in BASIC, `GO TO` and `DO` in FORTRAN, paragraphs need none in COBOL |
| relinking (LINKPRG) | the links only; BASIC's format |
| `NAMES`, `LIST NAME`, FIND, later replace | reads only |
| SAVE as text | each line written as the client spells it |

CBASIC's RENUM does it this way already, but for itself: two walks, the first only to see that all fits.

**A byte of flags for the modes, hooks for the rest** (the user, 2027-01-01: "a byte of flags for editor modes"; clients "can provide hooks that editor can call to do these things, in case very special handling is required"). Not built. A flag for what several clients want and the editor can do itself; a hook where only the client knows how. As proposed:

| Bit | Flag | On |
| --- | --- | --- |
| 0 | AUTO | after a line is put in, the next number stands on the new line: the last one and the step; RETURN on a bare number ends it and does not delete that line |
| 1 | ZEROS | numbers are shown with zeros in front, 5 digits: `00100`. Output only: the line in memory is the same |
| 2 | NUMBERS IN FILES | SAVE writes each line's number, LOAD takes it from the line; off: numbered 10, 20, 30 ... |
| 3 | TEXT | files are text (SEQ, USR); off: a PRG, as BASIC's |
| 4 | ASCII | cases swapped, LF line ends in files (txed64's) |
| 5 | HEX | numbers in 4 hex digits (txed64's), for resource files |
| 6, 7 | | 6 kept free; 7 the client's own |

The client sets the byte when it starts (COBOL: ZEROS, TEXT); the user changes a flag with a command, `AUTO` or `ZEROS`, once to turn it on, again to turn it off.

**Numbers typed**: up to 7 digits with zeros in front, the value as now (16 bits). Standard COBOL has 6 digits, in columns 1-6; column 7 is the mark for a comment or a continued line (`*`, `/`, `-`). So `000100*` is line 100 and its comment.

| Hook | Called | If the client has none |
| --- | --- | --- |
| tokenize, list | a line put in; a line shown | text as typed |
| number out, number in | a number shown; read | decimal, by the flags |
| next number | AUTO | the last one and the step |
| line to file, line from file | SAVE, LOAD as text | as listed; as typed |
| line changed | after any change | nothing |
| where is it defined | go to definition | the name at a line's start |

A hook is an address in the client's table, 0 for none. The first table is in [The first plan](#the-first-plan-a-resident-core).

**The editor's place, lent while it is not needed** (the user, 2027-01-01: clients "could swap it out when running / compiling a program to put other useful utilities there (debugger, libraries, drivers)"). Step 5, and more than room for data: one place, one guest at a time. To be designed with the shared libraries.

| While | A guest |
| --- | --- |
| compiling | the compiler's second half, its tables |
| running | a library (`REAL`, big numbers, `.DBF`), a driver, or the program's data |
| debugging | a monitor for the language's own variables and lines |

- A guest has a fixed address and a table of entries at its start, as the [parts](#the-plan-for-087-one-source-built-in) have.
- The editor must come back after an error, STOP and RESTORE too: from an REU, on the C128 from bank 1 (CBASIC128 does it so already), else from disk or not at all.
- **The EDITOR area** ($C000-$C7FF, [MEMORY.md](../MEMORY.md)) is this for the whole system. The user: "it hosts editors for differents things, but it actually quite good for many utilities which need to be resident". Its guests today: CEDIT, SCREEN's FULL or BITMAP part, FBLINE for a while, FORTRAN's `REAL`, CBASIC's runtime; planned: [MEMTOOL](../ACCESSORIES.md#memtool-design), a debugger.
- **imon** (the user: "special build of imon could maybe fit there"): yes, by its size: the whole program is 1,868 bytes, with its start; 2,048 are there. A resident build, entered by `SYS`, a key or BRK, would be the first debugger. Not built.
- **Missing: one rule for taking turns.** CEDIT goes when a program has the letter E, FBLINE puts aside what was there, SCREEN and CEDIT refuse each other: three ways. Proposed: a guest begins with its name and an entry "leave"; who wants the place calls it, or with an REU puts the guest aside and brings it back.

LOAD and SAVE stay in the program: a part runs in LOAD's own buffer. **CEDIT** stays BASIC's, with its own lines and tokens; it shares pieces such as `edpage.inc`. **txed64** can take the line and file routines after step 1; its screen is its own. The C128 builds go along in step 1, the parts are for the C64.

## The first plan: a resident core

**CEDIT is the core**, resident at $C000-$C7FF; a language is a client of it.

| | |
| --- | --- |
| **The core** | the keys, lines on the screen, a line put in and found, LIST's loop, the table of commands, the file's name kept |
| **Parts, swapped into the slot** | SCROLL, FILE (text and PRG), TOOLS (RENUM, MERGE), DIR; later FIND, a language's own |
| **One line format**: BASIC's | link, number, text, 0. The languages' (length, number, text, 0) is one byte shorter; with BASIC's, the core needs no hook for lines, and txed64 has it already |

**The hooks**, a table the client hands over when it starts:

| Hook | BASIC | A language |
| --- | --- | --- |
| the source's start and its limit | TXTTAB, MEMSIZ | its own |
| the token table | RESLST | none: text as typed; or its own list |
| the mode | BASIC or TEXT | TEXT, LINES: txed64's names |
| the commands | CEDIT's | RUN, MAKE, CHECK ... with their addresses |
| the file's ending, its type | none, PRG | `.FOR`, USR |
| a line changed | variables cleared | "not compiled" noted |
| the F-keys' texts | – | its own |

**txed64 is to be remade on the shared editor** (the user, 2026-12-28: it is not good enough as it is); until then only bugs are fixed in it. It can take the lines, the token table and the files from the core, not the screen: it edits in the whole window with a pointer, menus and a selection, CEDIT on the KERNAL's screen editor. So a client for the text, with its own front.

**APL** keeps names, not lines: it takes the keys, the files and the pages.

## New BASIC commands

Now CEDIT looks at every direct line **after** BASIC has tokenized it (ICRNCH) and compares its start with a fixed list. The proposal:

- **One table**: a word, its part, its address. CEDIT's own commands are its first entries; a client or another resident program (MML64's `PLAY`) adds a table of its own, linked by a pointer.
- **Direct mode only, by the first word**. They are not tokens: a program saved with CEDIT on is plain BASIC and runs without it.
- **In a program**, a word of ours is refused by BASIC (`?SYNTAX`). Commands meant for programs come after `@` (as CBASIC's `PRINT @`), through IGONE, only when their part is loaded.

## What stands in the way

- **$C000 is used while programs run**: FORTRAN's REAL and CBASIC's runtime sit there. The core has to come back afterwards: from an REU, or without one from the language's own memory, which costs 2 KB of what is gained there. To measure first.
- **The C128** builds print in 80 columns through other calls; they keep `comp.asm` until the core has them.
- The languages are assembled by `asm6502.py`, CEDIT by ca65: they meet at a jump table at $C000, as CEDIT's `SYS` addresses are now.

## Steps of the first plan

| Step | What | Gives |
| --- | --- | --- |
| 1 | `edpage.inc`; CEDIT's parts | built |
| 2 | CEDIT: the table of commands, the hooks; BASIC as the first client | the interface, tried where it is easy |
| 3 | FORTRAN on it (the line format, `comp.asm`'s editor left out) | about 3 KB more room, if the way back to $C000 is cheap; decides the rest |
| 4 | COBOL, CBASIC, FORTH; MASM64 starts on it | |
| 5 | APL's keys and files; txed64's text | |
