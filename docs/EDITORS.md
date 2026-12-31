# One editor for BASIC, the languages and txed64

**A design; the first two pieces are built; the plan for 0.87 is [below](#the-plan-for-087-one-source-built-in), not begun.** The user, 2026-12-27: "think about how could we combine cedit and languages to be more compact and modular"; the shared CEDIT "could have hooks, etc, to set tokenization table and modes (similar to ones in txed). it should provide fundamental editing core. renum, io to seq and like can perhaps be swapped in as needed"; "if cedit for basic fits into EDITOR area, so should the editors for languages"; "perhaps even txed could just be a frontend/client for cedit?"

## What there is (bytes, measured)

| Part | CEDIT | FORTRAN's (`languages/comp.asm`) |
| --- | --- | --- |
| lines on the screen: scrolling, pages, a line typed, found, put in | about 1,000 | 1,500 |
| keys: the F-keys' texts, the prompt | 100 | 290 |
| LIST, NEW, RENUM, a command's arguments | 450 | 650 |
| files: names, LOAD, SAVE, the drive's answer, the progress block | 700 | 1,350 |
| DIR | – | 250 |

So each language carries about 4 KB that does what CEDIT does in 2.5 (6.1-6.3 KB with its tables, texts and the mouse, by the 0.86 builds), and a fix in one is not in the other (APL has a third).

**The keys**, the same in every client: C= + F1, F3, F5, F7 the pages; C= + CRSR DOWN, RIGHT the bottom row, the line's end; **C= + HOME** (the user, 2026-12-31: "for CEDIT and future language editor") back to where the input in hand began, after the prompt. The core notes that row when it begins to wait, and moves it with the screen. Built in CEDIT 0.03 ([CEDIT.md](CEDIT.md#using-it)).

Built in 0.86:

- **`common/edpage.inc`**: the pages (C= + F1, F3, F5, F7) for CEDIT, `comp.asm` and APL: one source for both assemblers, 140 bytes. What a line is, the editor around it says (`ed_first`, `ed_next`, `ed_prev`, `ed_top`, `ed_bot`, `ed_show`).
- **CEDIT's parts swapped in** ([CEDIT.md](CEDIT.md#memory-and-hooks)): a core of 1.4 KB and a slot of 512 bytes, its parts in the RAM under the I/O.

## The plan for 0.87: one source, built in

**Proposed**, instead of the resident core below: five of ten languages have tables at $C000 now, and the languages' editor is twice what fits there ([PROPOSALS.md](PROPOSALS.md), 1).

**As it is** (measured 2026-12-31). One source exists already: 2,835 lines in the middle of FORTRAN's compiler, `languages/comp.asm`. The other languages' builds cut pieces out of it and exchange lines of its text, each build 10 to 32 times. So a fix does reach them, but a changed line can break another language's build, and what differs between them is written nowhere. In the programs it is 5,100 to 5,500 bytes (CBASIC, SNOBOL, MASM64, PROLOG, FORTH; XBASE takes 1,800): the listing and its scrolling 1,040, LOAD and SAVE 790, the shell's part 470, DIR 250, RENUM up to 680.

| Step | What | Gives | How it is checked |
| --- | --- | --- | --- |
| 1 | the editor in a file of its own, `languages/editor.asm`; what a language wants different is an option there (`.ifdef`), not an exchanged line. FORTRAN first, then SNOBOL, MASM64, PROLOG (nearly alike), CBASIC, COBOL, FORTH, XBASE, ALJABR64, APL | no change for users; safe to work on | every language's file must stay **the same to the byte** |
| 2 | C= + HOME, and other keys CEDIT has and the languages do not | the same keys everywhere | tests, VICE |
| 3 | DIR and RENUM as parts (`languages/parts.py`) | up to 900 bytes more for programs in each | tests, VICE |
| 4 | `/B`, `NAMES` in more languages (when wanted) | from the prototype, once instead of ten times | the CLI batch test: languages one after another |
| 5 | with an REU: the editor out of the way while a program runs, 6 ms each way | about 5 KB more data for COBOL, PROLOG, SNOBOL | measured first |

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
