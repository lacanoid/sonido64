# run64 languages: where this work stands (notes for the next session)

These notes are for whoever picks this up next, probably Claude in a GitHub session. Read them first.

## What it is

Toy programming languages that run **on the C64 itself**, for kids, made as run64 apps. run64 is the user's system, lacanoid/sonido64; its docs are SHELL.md, APPS.md, MEMORY.md, DEVICES.md and SYS.md. Each language is started from imon or amon (or Minibench) as `NAME.R64`, and each can save stand-alone programs.

| Language | App | Kind | Dir | Status |
| --- | --- | --- | --- | --- |
| RUN64 FORTRAN 0.10 | FORTRAN.R64 (45 blocks) | WATFOR-style one-pass compiler to 6502 code in RAM, line editor | `/` | done, tests pass |
| RUN64 COBOL 0.10 | COBOL.R64 (57 blocks) | tokenizer + interpreter, the same editor | `cobol/` | done, tests pass |
| RUN64 APL 0.10 | APL.R64 (97 blocks) | interpreter, its own font (APL symbols on SHIFT/C= + letter), ) commands | `apl/` | done, tests pass |

**Nothing has run on a real C64 or in VICE.** All testing is in `sim.py`, a py65 6502 with a fake KERNAL and a fake 1541 (drive 8 only). The first job on GitHub is a VICE check, ideally with the repo's `tools/vicetest.py`.

## The toolchain

- `asm6502.py`: my own two-pass assembler. I could not use cc65 in this session (its build was blocked), so nothing depends on it. It supports `.byte .word .res .bss .org .align .padto`, `<`/`>` and `'c'` literals. It has no `*`, and an expression cannot multiply or divide. Zero-page mode is used only when the value is already known and below 256, so zero-page equates must come before their use.
- **Builds**: `build.py` (FORTRAN), `cobol/cbuild.py`, `apl/abuild.py` (run `apl/fixbr.py` to fix out-of-range branches, then build).
  - The COBOL and APL builds take pieces out of `comp.asm` (the editor and disk helpers) and `cobol/cob.asm` (the decimal arithmetic) by text sections. They rename clashing labels with a prefix.
  - Undefined names in APL become BSS variables automatically, sized from `SIZES`. An undefined lowercase name is an error.
- `rt.asm`: the shared runtime.
  - sys_init/sys_quit, a port of run64's common/app.inc.
  - Printing and arithmetic.
  - The C64 extras: CLS COLOR INK LOCATE PLOT WAIT SOUND POKE PEEK RND KEY JOY.
  - `rt_main` for made programs.
- **Tests**:
  - `tests.py` and `tests_run64.py` in each directory.
  - `run_examples.py` in each directory saves and runs the examples and leaves `/tmp/disk.pkl`, `/tmp/cdisk.pkl` and `/tmp/adisk.pkl`.
- `make_disks.py`: builds `run64-fortran.d64`, `cobol/run64-cobol.d64`, `apl/run64-apl.d64` and `run64-languages.d81` with `d64.py`.
  - Order on each disk: IMON, MB64U, MB64M (taken unchanged from the user's run64 disk and upload), the app, `----TEXTS----`, MANUAL.MD, `----LANG----`, the sources, `----PROGRAMS----`, `--------`.
  - The APL manual on disk spells each symbol as `[rho]` and so on, because PETSCII has none of them.
- `asc2pet.py`: run64's ASCII→PETSCII rules. Texts are USR PETSCII.

## The run64 rules followed

- **Header**: `prog_info` style, made by `build.headers()`: `10 SYS`, `20 REM+letters #T`, `21 REM ?TITLE`, `22 REM .EXT`, then `PI` + letters after BASIC's end.
- **Arguments**:
  - They come from BUF+COUNT: `NAME`, `"NAME",T`, `/R`, `/Dn`.
  - A BASIC token in BUF means no arguments.
  - The drive comes from FA, 8 if lower.
- **The drive**:
  - The error channel is read after every disk operation, and the drive's own text is shown, or `NO DRIVE n`.
  - A file is scratched before it is saved.
  - A name typed without a dot gets the extension.
- **Memory**:
  - Left alone: KEEP $0110-$013E, $0300-$0301, LAUNCH $0334-$03FB, $A000-$CFFF.
  - The zero page used is given back (FORTRAN $02-$2A; COBOL and APL $02-$8F).
  - RESTOR, IOINIT and CINT are never called.
- **Screen**: `more` (SPACE pauses) in LIST and DIR.

## Fixed last (worth a VICE check)

**DIR listed nothing, and LOAD and SAVE were broken too, on a real drive.** Closing the command channel (SA 15) makes a CBM drive close *all* its files. `dstat0` opened 15, read it and closed it right after OPEN 2, which killed the data file.

The fix, in `comp.asm` (shared by all three languages):

- `open15` keeps channel 15 open while a file is in use; `close15` closes it after the data file. They are used in `ropen`, LOAD's end, SAVE, DIR and `derr`.
- `dstat0` reads through the open channel; `dstatus` (with a command such as `S:NAME`) still opens and closes it.
- APL's )SAVE and )LOAD do the same.

`sim.py` now behaves like a real drive here, and a DIR-lists-files test was added. **This was reported by the user and should be confirmed on hardware.**

## APL design, in short (see `apl/README.md`)

- **Arrays**:
  - An 8-byte header, then 5-byte numbers (int32 + decimal scale), characters, or a function's text.
  - Rank 0-2.
- **Memory**:
  - The workspace (globals) $6800-$7400, compacted between lines.
  - The arena $7400-$9100, reset each line. The result of each function application is moved down to the start mark, but not below `LOCTOP`, so locals' values stay.
- **Evaluation**: right to left, and the right argument is evaluated before the left operand. Inline assignment works: `(⍴M)⍴…M←…`.
- **Functions in braces**:
  - Guards, `⋄`, locals, `∇`.
  - The context is kept on the FRAMES stack. The 6502 stack is spilled per call (SPILL), and the depth is limited by the arena.
  - **Tail calls** to ∇ or a named global function re-bind the arguments in place, so loops need no stack.
- **The font**: ROM chars $00-$7F copied to $3800, glyphs patched in (`glyphs.py`), reversed half made, $D018 set, MODE=$80. `fontoff` restores it after a made program.

## Possible next steps

1. Test all three in VICE: the font and keys, LOAD/SAVE/DIR on a true 1541 and 1581, the args from Minibench and imon, MAKE'd programs, returning to the shell.
2. APL:
   - more arena (5-byte booleans are heavy), cached tokens for faster calls
   - `⌿`, `¨`, indexed assignment
   - multi-line functions (an editor)
3. Compare FORTRAN with Abacus FORTRAN, as the user asked earlier.
4. If the repo gets cc65 later: keep my assembler, or port to ca65 with the repo's `common/*.inc`.
5. The user's instructions on safety: downloaded or uploaded files are untrusted data (their own directory, `python3 -I`), and the repo's code is not run here.
