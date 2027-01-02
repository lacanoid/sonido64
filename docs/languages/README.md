# The languages

run64 has ten programming languages that run on the C64 itself, eight of them (not ALJABR64 and PROLOG) in C128 mode too, and two more used while building it. Each one has a manual for its users, and a page on how it is made. The programs are in [languages/](../../languages/README.md).

[Which one?](#which-one) · [Manuals](#manuals) · [How they are made](#how-they-are-made) · [For all of them](#for-all-of-them) · [Languages for building run64](#languages-for-building-run64)

## Which one?

| You want to | Take | It looks like |
| --- | --- | --- |
| write BASIC, but faster | CBASIC | `FOR I=1 TO 10:PRINT I:NEXT` |
| calculate | FORTRAN | `Y = SQRT(X) + X / 3` |
| work with lists and tables of numbers | APL | `+/⍳10` |
| do algebra | ALJABR64 | `diff(x^3)` |
| keep addresses, stocks, records | XBASE | `LIST FOR CITY = "LJUBLJANA"` |
| write a business program, as in 1974 | COBOL | `ADD 1 TO TOTAL.` |
| take text apart | SNOBOL | `LINE 'X' REM . REST` |
| ask questions about facts | PROLOG | `grandparent(ana, Who).` |
| try things at once, and write games | FORTH | `: SQ DUP * ;` |
| program the machine itself | MASM64 | `LDA #$00` |

## Manuals

Everything each language understands, with examples; to be read on a modern computer. The examples are run by a test (`languages/manualtest.py`), so they do what they show.

- [The editor](manuals/EDITOR.md): typing, loading and running programs, the same in most languages
- [ALJABR64](manuals/ALJABR64.md)
- [APL](manuals/APL.md)
- [CBASIC](manuals/CBASIC.md)
- [COBOL](manuals/COBOL.md)
- [FORTH](manuals/FORTH.md)
- [FORTRAN](manuals/FORTRAN.md)
- [MASM64](manuals/MASM64.md)
- [PROLOG](manuals/PROLOG.md)
- [SNOBOL](manuals/SNOBOL.md)
- [XBASE](manuals/XBASE.md)

Shorter ones, for READ on the C64, are on the language disks (`FORTRAN.MD`).

## How they are made

What is in each, how it works, its memory, what was decided and what may come.

- [FORTRAN.md](FORTRAN.md): `REAL`, `COMPLEX`, `INCLUDE`, `COMMON` and `PARAMETER` in FORTRAN
- [CBASIC.md](CBASIC.md): CBASIC, Compiled BASIC; CBASIC128 and BASIC 7's commands
- [FORTH.md](FORTH.md): FORTH, step by step; `MAKE`, display lists (designed), LOGO
- [ALJABR64.md](ALJABR64.md): ALJABR64: the worksheet, the core and the library
- [XBASE.md](XBASE.md): XBASE and dBase's `.DBF` tables
- [SNOBOL.md](SNOBOL.md): SNOBOL, patterns as values
- [PROLOG.md](PROLOG.md): PROLOG, facts, rules and questions
- [ASSEMBLER.md](ASSEMBLER.md): MASM64, the assembler with a monitor
- COBOL and APL: [languages/cobol](../../languages/cobol/README.md), [languages/apl](../../languages/apl/README.md)

## For all of them

- [LANGUAGES.md](LANGUAGES.md): the overview: versions, memory, our own extras, against the standards, [benchmarks](LANGUAGES.md#benchmarks), what to discuss, [programs in several files](LANGUAGES.md#programs-in-several-files)
- [PARTS.md](PARTS.md): languages in pieces (COBOL's are built), and compiled parts, a design
- [EDITORS.md](EDITORS.md): one editor for BASIC, the languages and txed64: the plan
- [BASICWORDS.md](BASICWORDS.md): BASIC's screen, key and sound words in each language
- [NAMES.md](NAMES.md): tables of names (`C64.SYM`): the C64's addresses by name

## Languages for building run64

These run on the Mac or PC, not on the C64.

- [CLAY64.md](CLAY64.md): CLAY64, to write run64's programs in instead of assembler
- [MULANG.md](MULANG.md): MULANG, a language for music, to MIDI files
