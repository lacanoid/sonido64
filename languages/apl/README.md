# RUN64 APL

A toy APL interpreter that runs on the Commodore 64: a run64 app (`APL.R64`), a sister of RUN64 FORTRAN and RUN64 COBOL. It has its own font with APL's symbols, and the symbols are typed with SHIFT and C= on the letter keys. APL symbols drawn from BESCII by Damian Vila (CC0) (`glyphs.py`, 0.76): its glyph where it has the character (ρ ι ε α ω ○ ◊ × ÷ ≠ ≤ ≥ ↑ ↓ ~ { } | \\), the overstrikes made of its parts as APL terminals made them (⌽ = ○ + |), the rest drawn by hand in its strokes (two dots wide upright, one across, as the C64's own letters).

```
8> APL                    an empty workspace
8> APL TABLES /R          loads TABLES.APL and runs its QUAD-LX (without /R: loaded)
8> SKY                    a program made with )MAKE runs by itself
```

The manual for kids is `manual.md`. On the disk it is `APL.MD` in TEXTS, with each APL symbol written as its name, like `[rho]`, because PETSCII has no codes for them.

## Building and testing

```
python3 abuild.py         # apl.r64 (fixbr.py also fixes long branches, then builds)
python3 tests.py          # the language: 126 cases
python3 tests_run64.py    # run64 conventions and the ) commands
python3 run_examples.py   # loads and runs examples/*.apl, makes SKY, writes /tmp/adisk.pkl
python3 ../make_disks.py --pkl /tmp  # disk/; the .d81: make languages
```

The tests run in `../sim.py`, a py65 6502 with a fake KERNAL and a fake 1541. `atest.py` types APL as Unicode and turns the screen's PETSCII back into Unicode. Checked in VICE too, x64sc and x128 PAL, true 1541 and 1581 (the tests typed through the monitor: all pass but `⎕PEEK` of the VIC and the ROM).

## The source

- `apl1.asm`: the zero page, errors, the arena, arrays, names and the workspace's memory (compaction), the tokenizer, number input and output, printing.
- `apl2.asm`: the evaluator, right to left (the right argument is evaluated before the operand on its left), functions and operators, indexing, the scalar functions, reduce, scan, outer and inner product.
- `apl3.asm`: the structural functions, functions in braces (guards, diamonds, locals, ∇, tail calls), the system functions, statement execution.
- `apl4.asm`: the session, the ) commands, the font, )SAVE / )LOAD / )MAKE.
- `apl5.asm`: the quick way for whole numbers (0.24): a statement in braces or a guard whose values are all -32768 to 32767 is worked out on 16-bit numbers, no arrays made; anything else, and the evaluator does it.
- `../gates.py`: APL128's calls to the KERNAL, whose ROM is out ($C000-$CFFF is the arena's).
- `glyphs.py`: the 8×8 symbols, patched into a copy of the ROM font at $3800.
- `abuild.py`: puts it together with `../rt.asm`, pieces of `../editor.asm` (arguments, `more`, the disk helpers, DIR) and COBOL's decimal arithmetic (`../cobol/cob.asm`). It places the pieces so that the font's 2 KB at $3800 stays free. It leaves out the runtime's routines APL does not use (`RT_CUT`: FORTRAN's arithmetic, comparisons, memory access, number input, `rt_init`), and turns RUN/STOP in `⎕WAIT` and `⎕SOUND` into APL's INTERRUPT. Variables are allocated automatically: an undefined lowercase name is an error.

## How it works

- An array is an 8-byte header (type: numbers, characters or a function's text; rank 0-2; two dimensions; a count) followed by its data. A number takes 5 bytes: a 32-bit signed integer and a decimal scale, the same as COBOL's. Division keeps 4 decimals.
- **Memory**:
  - code $0801-$87B1, with the font at $3800-$3FFF
  - the names $87B1
  - the workspace (global values) to $9A00 (3310 bytes)
  - the arena (values made while a line runs) $9A00-$BE00 (9 KB)
  - tables $C000-$CB9F (0.24; BASIC's ROM is switched out while APL runs, made programs too)
- **Values**:
  - A global's value is copied into the workspace, and the workspace is compacted between lines.
  - The arena is reset at each line. After every function call the result is moved down to where the call began, so the temporary values in between are given back. This stops at a local's value.
- **Small numbers** (0.16): an array of 16 or more whole numbers 0-255 is kept a byte each (type 3), so Life's 20 by 38 board takes 768 bytes, not 3808. The scalar functions `+ - × ⌈ ⌊ = ≠ < ≤ > ≥ ∧ ∨` work on them a byte at a time (a result out of 0-255 goes the numbers' way), and so do `⌽ ⍉`, `V[I]` and `+/V`; `∊` and `⍳N` (N up to 255) make them, and `|` takes them (0.24); the other functions see them widened to numbers first (`widenr`, `monadw`, `dyadw` in `apl2.asm`).
- **Whole numbers' quick ways** (0.24): `A|B` with A 1-255 and B 0-65535, `A×B` with one of them 0-255 and the other 0-65535, `⌊` of a number with decimals (not negative) and comparisons at the same scale skip the 32-bit decimal arithmetic (`d_res`, `d_mul`, `floor`, `cmpab`): SIEVE from 3553 to 178 jiffies, MULT from 1012 to 153.
- **`X Y [C] ⎕PLOT M`** (0.16): screen codes straight into the screen and colour RAM, a row at a time (`fpfast`: the columns seen worked out once; on the 128's 80 columns the VDC's address is set once a row and the bytes written one after another, `fpvdc`). Characters are turned from PETSCII into screen codes. Life's 20 by 38 board: 6 jiffies, against 42-52 through `⎕←` and about 10000 a cell at a time with `⎕PLOT X Y CH C` (C128; on 80 columns 10 against 102); a generation of LIFE went from 113 to 90 jiffies on the C64, 129 to 93 on the C128.
- **Functions in braces**:
  - They are kept as their text and tokenized at each call.
  - Calls save their context on a stack of their own, and spill the 6502's stack, so the depth is limited by the arena rather than by page 1.
  - A call in tail position (`∇ ⍵-1`, or another function's name) re-binds the arguments and jumps, so loops by recursion run for as long as they need.
- **Listing** (0.18): `)LIST [NAMES]` prints names through `wrsym`, the lines )SAVE writes (`NAME←{TEXT}`, `NAME←VALUE`), and a function's name alone at the prompt does the same (`barefn` in `mloop`). The input is the KERNAL's screen editor (`getline`: CHRIN, editor.asm's `edwait` before it; RUN/STOP there silences the SID), so RETURN on a listed line reads it back from the screen and it is entered as typed: one logical line, 80 characters on the C64 and the C128 (`IBUF` takes 88).
- **Scrolling** (0.20): CRSR up on the top row brings in the name before the first one on the screen, CRSR down on the bottom row the one after the last, in )LIST's order (none there: the last, the first). A row is a name's when a line begins there (C64: LDTB1, C128: BITABL) with the name and `←` (`aprow`, then `findsym`). A name's lines are `wrsym`'s, CHROUT hooked (`afilt`) so the last RETURN is left out and, going up, a blank row is put in at each RETURN (C128: the editor's ESC I). RETURN on one enters it as typed: a function is defined again, a value assigned (a long vector's later lines are `V←V,...`: entered alone they add to V). 0.21, as FORTRAN's 0.23: a name's rows are counted first (`acount`: its lines through a CHROUT that only counts), made (down: RETURNs on the bottom row; up, C64: `sdown`, the screen a row down; C128: ESC I as before), then its lines printed in them (C64: AUTODN off), the screen kept full (names after it fill the room the C64's double scroll leaves) and whole (a line's first row left at the bottom: the name before brought in too); past the last name CRSR down scrolls empty rows in; C= + CRSR down: the bottom row, C= + CRSR right: the line's end (editor.asm's `edend`, borrowed). On the C128 a RETURN right after a full row takes no row (its editor's); a long line's half that the editor's own scroll leaves at the top (`)LIST` itself) stays. `)LOAD` prints `LOADING...` first (LIFE.APL takes about 15 s on a 1541 before its first output).
- **Files** (0.15): `⎕FREAD` and `⎕FWRITE` read and write a whole SEQ file as file 3 (`../rt.asm`'s `rt_fopen`), `⎕FWRITE` through the printing (`pvalue`), so a value is written as it is shown. Text read back keeps its RETURNs (the last one dropped); the tokenizer takes RETURN as a blank, so `⍎` reads numbers back. The command channel is rt.asm's, shared with APL's own (`C15`) while a workspace loads, closed after each function otherwise; an error closes the files properly (`rt_fclall`).
- **Workspaces**:
  - The workspace's name (0.16): the file last loaded or saved, or named by `)CLEAR NAME` or `)WSID NAME`, with its drive; `)SAVE` alone saves there again, `)WSID` shows it, `)CLEAR` forgets it. (Not kept across `)RUN NAME`.)
  - )SAVE writes `NAME←value` lines (long arrays in chunks) as PETSCII USR text.
  - )LOAD runs the lines, then `⎕LX`.
  - )MAKE saves $0801 up to the workspace's top with a program header. The made program starts at `autorun`, runs `⎕LX`, and gives the ROM font back.
- **run64**:
  - The header and letters come from `prog_info`, with resource lines `?RUN64 APL…` and `.APL/R`.
  - It follows sys_init/sys_quit, keeps the zero page $02-$8F, and leaves KEEP, $0300, the launcher area and $CC00-$CFFF alone.
  - Arguments come as `NAME`, `"NAME",T /Dn`.
  - The drive's own error text is shown, and a file is scratched before it is saved.

## C128 mode

`python3 abuild.py c128` makes `apl128.prg` for the 128's own mode (`../README.md`, C128 mode): code $1C01-$A4F3 (the font's hole at $3800-$3FFF kept), the names $A4F3, the tables $AB00-$ACDE, the arena $AD00-$D000 (8.75 KB); the stacks (`SPILL FRAMES ESTK SYMIX`) at $1300-$1C00.

- **Bank 1** (0.17, the split in [docs/C128.md](../../docs/C128.md)): the globals' values go to bank 1 $0400-$C000 (48 KB, `⎕WA` 48128 at the start), flag 2 in the name's entry. A value is copied in and out a block at a time by a loop in the zero page ($31-$49, so in the RAM both banks share) that switches the MMU's configuration per byte (`fcopy`, about 31 cycles a byte); `farget` brings a far value into the arena, `farset` puts one out, `fcompact` closes the gaps. )MAKE copies bank 1's blocks after the workspace so they are saved with the program, and the made program puts them back. The benchmarks did not move (MULT 1077 to 1078 jiffies, SIEVE 4587 to 4667).
- **Functions' texts in bank 1 too** (0.24; there had been about 250 bytes for them, too few for LIFE), flag 3. A call by name brings the text into the arena, below what the call makes, so it goes with the call. The function is known by its name's number + 1 (`CURFN`): one that calls itself last, by `∇` or its name, keeps its text and tokens; a jump to another brings that one in after the arguments (`tt8c`).
- **The C64's REU**: not used yet. On the C64 the arena (9 KB, the values of one line) is the limit rather than the workspace, and the REU is xdos64's store; an REU arena would need a second path through every function. The font: the VIC's charset at $3800 in bank 0, VM1 $1E; on 80 columns also copied into the VDC's character RAM (both sets, 16 bytes a character), the ROM's put back with `DLCHR` at the end. Compared with APL\360, ISO APL and APL2: [docs/languages/LANGUAGES.md](../../docs/languages/LANGUAGES.md).

## Not there

`⌿ ⍀ ⊂ ⊃ ¨ ⍣`, nested arrays, indexed assignment, logarithms and trigonometry, rank 3, multi-line functions. Numbers other than small ones take 5 bytes an element, so `X∘.|X` fits for X up to about 25 elements.
