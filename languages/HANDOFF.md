# run64 languages: notes for developers

What the languages are, their versions, memory and extras: [docs/languages/LANGUAGES.md](../docs/languages/LANGUAGES.md). Each one's README has its design and its run64 conventions ([README.md](README.md#how-it-fits-into-run64) for FORTRAN, [cobol/README.md](cobol/README.md), [apl/README.md](apl/README.md)); the changes, release by release, are in [docs/CHANGELOG.md](../docs/CHANGELOG.md).

## The toolchain

- `asm6502.py`: our own two-pass assembler (not ca65). It supports `.byte .word .res .bss .org .align .padto .ifdef`, `<`/`>` and `'c'` literals. It has no `*`, and an expression cannot multiply or divide. Zero-page mode is used only when the value is already known and below 256, so zero-page equates must come before their use.
- **Builds**: `build.py` (FORTRAN), `cobol/cbuild.py`, `apl/abuild.py` (run `apl/fixbr.py` to fix out-of-range branches, then build); `c128` as an argument for the C128 mode's build.
  - The COBOL and APL builds take pieces out of `editor.asm` (the editor and disk helpers) and `cobol/cob.asm` (the decimal arithmetic) by text sections. They rename clashing labels with a prefix.
  - Undefined names in APL become BSS variables automatically, sized from `SIZES`. An undefined lowercase name is an error.
- `rt.asm`: the shared runtime: sys_init/sys_quit (a port of run64's common/app.inc), printing and arithmetic, the C64 extras, `rt_main` for made programs.
- **Tests** (need `pip install py65`; `sim.py` has no C128 model and no screen, so the C128 builds and the scrolling are checked in VICE only):
  - `tests.py` and `tests_run64.py` in each directory.
  - `run_examples.py` in each directory saves and runs the examples and leaves `/tmp/disk.pkl`, `/tmp/cdisk.pkl` and `/tmp/adisk.pkl`.
- `make_disks.py`: fills `disk/` (the manuals in PETSCII, the sources and made programs; `--pkl DIR` takes them fresh from run_examples.py's pickles) for the repo's `make languages` (`build/lang1.d81, lang2.d81`, [disks/lang1.disk](../disks/lang1.disk), [lang2.disk](../disks/lang2.disk)). The APL manual on disk spells each symbol as `[rho]` and so on, because PETSCII has none of them.
- `asc2pet.py`: run64's ASCII→PETSCII rules. Texts are USR PETSCII.

## BASIC ROM routines called

Two languages use them, with BASIC's ROM in while a program runs: FORTRAN's `REAL` (`real.asm`, [docs/languages/FORTRAN.md](../docs/languages/FORTRAN.md)) and CBASIC ([docs/languages/CBASIC.md](../docs/languages/CBASIC.md#the-basic-rom)). The others: **none**, only the KERNAL, and CLSR $E544, which is the KERNAL's; they run with BASIC's ROM switched out. [docs/ROM.md](../docs/ROM.md), made from the sources, lists them.

## Traps

- Closing the command channel (SA 15) makes a CBM drive close *all* its files: `open15` keeps channel 15 open while a file is in use, `close15` closes it after the data file (0.10).
- With a true drive in VICE, the last track written reaches the image file only when the head moves away, so a file saved just before VICE quits shows as `*PRG` 0 blocks (not a bug of ours).

## Possible next steps

1. Rerun the sim tests with py65 where it is installed.
2. APL: more arena (5-byte booleans are heavy), cached tokens for faster calls; `⌿`, `¨`, indexed assignment; multi-line functions (an editor).
3. Compare FORTRAN with Abacus FORTRAN, as COBOL is compared with Abacus COBOL ([docs/languages/LANGUAGES.md](../docs/languages/LANGUAGES.md#compared-with-abacus-cobol)).
