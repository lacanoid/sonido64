# RUN64 ALJABR64 0.01

Symbolic math for the C64, a run64 app and shell (`ALJABR.R64`, on `build/languages.d81`): exact numbers, symbols, definitions, at a `>` prompt in the lowercase character set. The design and the steps still to come: [docs/ALJABR64.md](../../docs/ALJABR64.md). This is **step 1**, the core: no rules, no canonical form, no library, no editor yet.

```
> 1/3+1/6                   1/2
> 30!                       265252859812191058636308480000000
> 2*x/3+1                   2*x/3+1 (a name with no value is itself)
> x := 5                    x set (x := x unsets it)
> f(x) := x^2-1             f defined
> f(7)                      48
> f(y+1)                    (y+1)^2-1
> %                         the last result; %2 the second
> time(100!)                the jiffies it took (14)
> gc()                      a collection: the cells free
> bye                       back to the shell (exit, quit)
```

## What is built

- **Numbers**: small integers (-16384..16383) and bignums (sign and magnitude, base 256, up to 255 bytes: 614 digits, else `?NUMBER TOO BIG`; 200! fits, 300! does not), fractions in lowest terms with the denominator positive. `+ - * /` and `^` with a whole exponent are exact; `!` of a small integer. A sum or product of numbers is folded (`2+a+3` is `a+5`, `x*2*y*3` is `6*x*y`), `+` and `*` flattened, 0 and 1 dropped; anything else comes back as it was (`2^(1/2)`, `n!`).
- **The language**: names (letters, then digits; case matters), `f(a,b)` calls, `[a,b]` lists, `a=b` equations, `x := e`, `f(x,y) := e` (arguments bound for the body, given back after), `%` and `%n` (the last 255 results).
- **Output is input**: the printer writes what the reader reads back, the fewest parentheses (`a-b`, `x/y^2`, `-2*x/3`, `(a+b)^2`); RETURN on a result line enters it again.
- **Errors** (BASIC's style): `?SYNTAX ERROR IN COLUMN n`, `?DIVISION BY ZERO`, `?NUMBER TOO BIG`, `?OUT OF MEMORY` (after a collection; also an expression nested about 24 deep), `?NO SUCH RESULT`, `?BUILT-IN FUNCTION` (defining `gc`, `time`, `+`...). RUN/STOP + RESTORE in a long line: `BREAK`, back at `>`, the definitions kept; at the prompt: `bye`.
- **F keys**: F7 `help`.
- **Demos** (`examples/`, the disk's ALJABR folder, lines to type until `LOAD` comes in step 4): FRACTIONS (the harmonic numbers, `1/2+1/3+1/7+1/42`, a continued fraction), FACTORIAL (100!, 200!, binomials, 2^128-1).

## How it works

A value is 16 bits: bit 0 set a small integer, else a pointer to a 4-byte cell, a pair (car, cdr) or, bit 1 set, an atom (a bignum's length and digits' address, a fraction's pair). Symbols live outside the cells, never collected (value, definition, link, built-in handler, name). Expressions are lists: `a-b` is `(+ a (* -1 b))`, `a/b` is `(* a (^ b -1))`.

- **The GC**: mark by pointer reversal (Deutsch-Schorr-Waite; which field is reversed kept in bit 0 of the way back, so no stack and no second bitmap), the byte heap (digits, 3-byte headers naming their owner) slid together; **no sweep**: the mark bits are the cells in use, the allocator takes the next clear bit (a lazy sweep). Roots: $02-$19, the eval stack, the bindings, the history, the symbols.
- **Numbers** are worked on in 8 registers of 256 bytes (multiply by a table of squares, divide bit by bit, a binary GCD), then boxed; nothing is allocated while printing.
- **For the worksheet** (step 4): `evbuf` evaluates the text at `RDP` from any caller (C clear: done, A=1 an assignment; C set: an error, printed, the caller's stack and bindings restored), every character goes out through `OUTV`, the results are numbered in `HISTV`.

| C64 | |
| --- | --- |
| the runtime (../rt.asm's start, end, NMI, print; comp.asm's line and F keys) | $0801-$0C8F |
| the core | $0C8F-$3483 |
| the registers, the squares, the eval stack, the bindings, the history, the digits, the GC's tables | $3500-$4E00 |
| the byte heap (up), the symbols (down) | $4E00-$6600 (6 KB) |
| 5,504 cells, then their mark bitmap | $6600-$BEB0 |
| zero page | $02-$8C ($02-$8F kept and given back) |

## Files

| File | What |
| --- | --- |
| `aljabr.asm` | the core; `p"..."` is PETSCII as the lowercase set shows it; `;@SYM` lines the built-in symbols |
| `abuild.py` | the build: `python3 abuild.py` makes `aljabr.r64` (ALJABR.R64, 45 blocks) and `build.lbl`, from aljabr.asm and the pieces of rt.asm and comp.asm it cuts out (read, not changed); the memory map after the code |
| `tests.py`, `tests_run64.py` | 236 tests (120 random exact expressions checked against Python's `fractions`, factorials to 200!, the printer's forms, the errors and their columns, `:=`, definitions, `%n`, the GC under load, the two demos) and the run64 conventions (the head, `bye exit quit`, the zero page and NMI given back), on `../sim.py` |
| `examples/*.alj` | the demos (`../make_disks.py` puts them in `../disk/aljabr/`) |
