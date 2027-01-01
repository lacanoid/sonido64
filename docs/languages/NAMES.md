# Tables of names

A **table of names** is a file that says what the addresses are called: `C64.SYM` has the C64's, 235 of them (the KERNAL's calls, the system's variables, the registers of the VIC, the SID and the CIAs) in 1,999 bytes. It is a file of its own so that every program can use it: MASM64 does now ([ASSEMBLER.md](ASSEMBLER.md)); CLI and the languages' monitors could ([below](#clis-set-and-show-a-design-not-built)). A program's own labels go into the same format: MASM64's `SYM"NAME"` writes `NAME.SYM`.

| | |
| --- | --- |
| [data/names/c64.names](../../data/names/c64.names) | the source, a line a name: name, address, kind, remark |
| [tools/names.py](../../tools/names.py) | builds the table; `names.py -l FILE.SYM` shows one |
| [common/names.inc](../../common/names.inc) | the reader, for ca65 and `languages/asm6502.py`: 273 bytes |
| `languages/masm/tnames.py` | its test: every name and address both ways |

**The names**: the ROM's and the system's are [common/rom.inc](../../common/rom.inc)'s, checked by `names.py`; the chips' are those C64 books use. Where two are common both are there, the first one is shown (`BORDER`, `EXTCOL`).

## The format, version 1

A PRG, so one `LOAD` brings it in, anywhere (secondary address 0; its own address is $A000).

| Bytes | |
| --- | --- |
| 3 | `SYM` |
| 1 | the version, 1 |
| 1 | the machine: 64, 128, 0 for a program's own names |
| 2 | how many names |
| ... | the names, by address, lowest first |
| 1 | 0, the end |

A name: a byte with the kind (bits 5-7) and the length (bits 0-4, 1 to 16), the address (2), for a list or a text how many bytes (2), the letters (upper case ASCII).

| Kind | | |
| --- | --- | --- |
| 0 | name | no more known: a program's label or number |
| 1 | routine | |
| 2 | byte | |
| 3 | word | the low byte first |
| 4 | list | so many bytes |
| 5 | text | so many bytes |
| 6 | write | a byte that is only written (the SID): reading it says nothing |
| 7 | read | only read |

Both ways are looked up from the start: 55,000 cycles (1/18 s) at most for C64.SYM. A second index would cost 470 bytes. By address, a name also answers for the bytes it covers: $A2 is `TIME+2`.

A reader takes version 1 only (`nm_open`: carry set for any other): a new version may change anything after the fourth byte.

## The C128's

`C128.SYM`, the same way from `data/names/c128.names`: 285 names, for MASM128, on the C128 disk. A place that does the same as on the C64 has the same name. `names.py NAMES OUT 128` checks those `c128/sys.inc` has against it.

## CLI's SET and SHOW: a design, not built

With a table loaded, CLI could read and set things by name:

```
SHOW BORDER            $D020 BORDER 14 $FE
SHOW SP*               all that start so, 20 a screen
SHOW TIME              $00A0 TIME 0 12 200
SHOW KEYD              $0277 KEYD "..."
SHOW CHROUT            $FFD2 CHROUT A ROUTINE
SHOW SIGVOL            $D418 SIGVOL ONLY WRITTEN
SET BORDER 0
SET CINV $EA31         ?IT MAY CRASH: /F TO DO IT
SET BUFFER "TEXT"      a text: at most its length, the rest 0
```

- **`SHOW NAME`**: by kind: a byte in decimal and hex, a word in both, a list's bytes, a text in quotes. A colour register's upper four bits are not there: shown as read. `*` ends a pattern. An address instead of a name (`SHOW $D020`) shows its name too.
- **`SET NAME VALUE`**: decimal, `$` or `%`; a byte over 255, a word over 65535, too many bytes: refused. A list takes as many values as given (`SET SPRPTR 11 12`). A routine or a read-only name is refused, always.
- **`/F`, forced**, for what can stop CLI or the machine. By address, a short list in CLI, not in the table (what is dangerous is CLI's matter; MASM64 does not care): the zero page but `$FB-$FE`, the stack, `$0300-$0333`, the CIAs, `$D011 $D018 $D01A`, `$CC00-$CFFF`. So `BORDER BGCOL0 COLOR RPTFLG` and the SID need no `/F`.
- **What it changes stays** until CLI or a program sets it: CLI puts its own colours back after a program, so `SET BORDER` should go through the preferences or be told so on the page.
- **Where the table is kept**: CLI is small and so is its memory. With an REU: loaded once, kept there, looked up through a 256-byte window. Without: loaded for each `SHOW` where programs go ($0801 up), since CLI keeps nothing there: 8 blocks, perhaps a second with JiffyDOS, five on a plain 1541 (not measured). The reader wants the table in one piece in memory; with the REU, fetch it whole to $0801 too.
- **Size**: the reader 273 bytes, `SHOW` about 400, `SET` about 300: a kilobyte. That is much for CLI: a command of its own, `SET.R64`, or both in one program (`SHOW` its other name), costs CLI nothing and needs no table kept.

**Proposed**: a program first, as DUP and PIP are, then into CLI if it proves used daily.

## The languages' monitors: a design, not built

- **What there is**: MASM64's monitor (`M D A R Z G`) takes names for addresses and shows them behind `D`'s instructions: your own, then the table's.
- **FORTH** gains most: `CHROUT` as a word that gives its address, when the dictionary has none (the lookup before `?`), as MASM64 does: loaded when it is first needed.
- **CBASIC, FORTRAN, COBOL**: `PEEK(BORDER)` as a constant, found when compiling: nothing of the table is in the program made. COBOL has no addresses: no use.
- **Two tables at once** (the C64's and a program's `NAME.SYM`): the reader is called for each, the program's first.
- **Where**: MASM64 keeps it under BASIC's ROM ($A000-$A7CC), beside its own names, so it takes nothing from the source. The compilers use that memory for the compiler's tables or the program: they would load it, look up and forget it.
