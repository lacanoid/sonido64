# RUN64 ALJABR64 0.06

Symbolic math for the C64, a run64 app and shell (`ALJABR.R64`, on `build/lang2.d81`): exact numbers, symbols, definitions, on a worksheet (the start screen) and at a `>` prompt (F3), in the lowercase character set. The design and the steps still to come: [docs/languages/ALJABR64.md](../../docs/languages/ALJABR64.md). Built: **step 3** (the core, the canonical form, rules and rule sets, `USE`, the library: `expand`, `subst`, `simplify`, `diff`, `solve`, `integrate`, `taylor`; `factor`) and of step 4 the worksheet and `integrate`; not its 2D printer.

## The worksheet

```
 #1   (x-3)*(x+1)^2
 #2   x^3-x^2-5*x-3        expand(#1)
 #3   3*x^2-2*x-5          diff(#2,x)
 #4   3*x^2-2*x-5=0              #3=0
 #5   [x=5/3,x=-1]        solve(#4,x)
```

A types an expression (`#3` in it is the third); S E F V D I B simplify, expand, factor, solve, differentiate, integrate, substitute the highlighted one; RETURN edits a copy; DEL removes; C= + N O S Q new, open, save, quit; C= + F1 F3 F5 F7 top, page up, page down, bottom; F3 the prompt and back. The mouse and the joystick work too. All of it: [ALJABR64.md](../../docs/languages/ALJABR64.md#as-built-003).

## The prompt

```
> 1/3+1/6                   1/2
> 30!                       265252859812191058636308480000000
> 2*x/3+1                   2*x/3+1 (a name with no value is itself)
> x := 5                    x set (x := x unsets it)
> f(x) := x^2-1             f defined
> f(7)                      48
> f(y+1)                    (y+1)^2-1
> x*x^2+x+x                 x^3+2*x
> sqrt(12)                  2*sqrt(3)
> expand((x+1)^3)           x^3+3*x^2+3*x+1
> subst(x^2+x,x,3)          12
> diff(x*sin(x),x)          x*cos(x)+sin(x)
> solve(x^2-5*x+6=0,x)      [x=2,x=3]
> integrate(x*sin(x),x)     -x*cos(x)+sin(x)
> integrate(x^2,x,0,3)      9
> taylor(sin(x),x,0,5)      x^5/120-x^3/6+x
> solve(x^2=2,x)            [x=-sqrt(2),x=sqrt(2)]
> factor(x^4-5*x^2+4)       (x-2)*(x-1)*(x+1)*(x+2)
> factor(360)               2^3*3^2*5
> gcd(x^4-1,x^6-1)          x^2-1
> quo(x^3-1,x-1)            x^2+x+1 (rem: the rest)
> cancel((x^2-1)/(x-1))     x+1
> coeffs((x+1)^3,x)         [1,3,3,1]
> rule g(?a) -> ?a^2 if integer(?a)
> simplify(sin(x)^2+cos(x)^2,trig)   1
> use "deriv"               DERIV.ALJ's lines, as typed
> %                         the last result; #2 (or %2) the second
> #2 := x+1                 in its place
> list                      the history, as it is saved
> sheet                     (F3) the worksheet
> time(100!)                the jiffies it took (14)
> gc()                      a collection: the cells free
> bye                       back to the shell (exit, quit)
```

## What is built

- **Numbers**: small integers (-16384..16383) and bignums (sign and magnitude, base 256, up to 255 bytes: 614 digits, else `?NUMBER TOO BIG`; 200! fits, 300! does not), fractions in lowest terms with the denominator positive. `+ - * /` and `^` with a whole exponent are exact; `!` of a small integer. A sum or product of numbers is folded (`2+a+3` is `a+5`, `x*2*y*3` is `6*x*y`), `+` and `*` flattened, 0 and 1 dropped; anything else comes back as it was (`n!`).
- **The canonical form** (0.02): the terms of a sum sorted (by their factors' bases, the higher power first, numbers last), a product's factors by their bases, like terms collected (`3*x-x` is `2*x`, `x*x^2` is `x^3`, `x/x` is 1), `(a*b)^2` is `a^2*b^2`, `(x^2)^3` is `x^6`, `sqrt(12)` is `2*sqrt(3)`. A result is marked done (a bit a cell) and not evaluated again on that line.
- **Rules** (0.02): `rule f(?a,?b) -> R if C`, kept on the head's name, newest first, tried before its definition; `?a` a pattern variable (twice: equal), `?f(?a)` matches any call; sums and products matched in any order, a variable term taking the rest (none: 0 or 1). Rules headed `+ * ^` only in a set (`rule trig: ...`, else `?RULE NEEDS A SET`; a hidden `?_` takes the other terms), used by `simplify(e,set)` or `use set` (`use none`). Conditions: `free(e,x)`, `integer`, `number`, `<`, `>`, `=` (both sides the same once worked out, 0.06), anything giving `true`. `steps(n)` (1000 at the start) rules a line may fire, then `?TOO MANY STEPS IN NAME`; `trace on` shows each as it fires.
- **The library** (`lib.alj`, built in as a heap image, its text on the disk): `expand` (through `distrib`), `subst(e,x,v)`, `simplify(e,set)` (through `rewrite`), the set `trig` (sin²+cos²); 0.03: `diff(e,x)`, `diff(e,x,n)`, `solve(e,x)`.
- **0.03**: `factor`, `coeffs`, `join`, `hold`, square roots by the primes; what each does and does not: [ALJABR64.md](../../docs/languages/ALJABR64.md#diff-solve-factor-as-built-003). `?NO REAL SOLUTION`.
- **0.04**: `integrate(e,x)`, `integrate(e,x,a,b)`, `taylor(e,x,a,n)`: [ALJABR64.md](../../docs/languages/ALJABR64.md#integrate-and-taylor-as-built-004).
- **`use "NAME"`**: NAME.ALJ (`.ALJ` added when no dot; a USR file too) from the drive ALJABR64 came from, its lines as typed, results printed; an error ends it with `IN LINE n`; 3 deep, else `?TOO MANY USE`. `;` starts a comment.
- **The language**: names (letters, then digits; case matters), `f(a,b)` calls, `[a,b]` lists, `a=b` equations, `x := e`, `f(x,y) := e` (arguments bound for the body, given back after), `%` and `%n`, `#n` (128 lines kept; then, at the prompt, no more are).
- **Output is input**: the printer writes what the reader reads back, the fewest parentheses (`a-b`, `x/y^2`, `-2*x/3`, `(a+b)^2`); RETURN on a result line enters it again.
- **Errors** (BASIC's style): `?SYNTAX ERROR IN COLUMN n`, `?DIVISION BY ZERO`, `?NUMBER TOO BIG`, `?OUT OF MEMORY` (after a collection; also an expression nested deeper than 16 parentheses or 11 calls), `?NO SUCH RESULT`, `?BUILT-IN FUNCTION` (defining `gc`, `time`, `+`...). RUN/STOP + RESTORE in a long line: `BREAK`, back at `>`, the definitions kept; at the prompt: the worksheet, all kept; on the worksheet: back to the shell, after SAVE CHANGES? if there are any.
- **F keys**: F3 the worksheet, F7 `help`.
- **Demos** (`examples/`, the disk's ALJABR folder, `use "pascal"`): FRACTIONS (the harmonic numbers, a continued fraction), FACTORIAL (100!, 200!, binomials, 2^128-1), PASCAL (`expand((x+1)^n)`, n to 12), DERIV (derivatives as seven rules), ALGEBRA (the canonical form, the library, a rule set of the user's), CALCULUS, SOLVE, FACTOR (0.03), OPENBOX (a worksheet: the biggest open box from a sheet), AREA (integrals and series, 0.04). Bench opens them on the worksheet.
- **Speed** (`time()`, VICE PAL): `expand((x+1)^10)` 2.3 s, `expand((x+1)^20)` 9.5 s, `solve(x^2-5*x+6=0,x)` 1.0 s, `diff(x*sin(x),x)` 0.3 s.

## How it works

A value is 16 bits: bit 0 set a small integer, else a pointer to a 4-byte cell, a pair (car, cdr) or, bit 1 set, an atom (a bignum's length and digits' address, a fraction's pair). Symbols live outside the cells, never collected (value, definition, link, built-in handler, name). Expressions are lists: `a-b` is `(+ a (* -1 b))`, `a/b` is `(* a (^ b -1))`.

- **The GC**: mark by pointer reversal (Deutsch-Schorr-Waite; which field is reversed kept in bit 0 of the way back, so no stack and no second bitmap), the byte heap (digits, 3-byte headers naming their owner) slid together; **no sweep**: the mark bits are the cells in use, the allocator takes the next clear bit (a lazy sweep). Roots: $02-$19, the eval stack, the bindings, the history, the symbols.
- **Numbers** are worked on in 8 registers of 256 bytes (multiply by a table of squares, divide bit by bit, a binary GCD), then boxed; nothing is allocated while printing.
- **Rules**: a goal list matched with backtracking (bindings on the binding stack from the match's start), sums and products by trying a pattern term on each term; a rule's left side made canonical as a pattern (symbols themselves, only `+ * ^ sqrt` run); a right side that is a call evaluated in the same frame (a loop: the step limit stops a rule that loops).
- **The library's image**: abuild.py runs lib.alj in `../sim.py` (py65, else `mpushim.py` over tools/sim6502.py), then saves the byte heap, the symbols and the cells after the code; the start copies them into place before that memory is used.
- **The worksheet** (`sheet.asm`) makes each command a line for `evbuf`, the prompt's evaluator (the text at `RDP`; C set: an error, printed, the caller's stack and bindings restored); every character goes out through `OUTV`: the screen, a cell of the list, a text in memory, a file. The history (`HISTV`) holds pairs (value . the line's text, its bytes a bignum's digits); a statement's value is 0.

| C64 | |
| --- | --- |
| the runtime (../rt.asm's start, end, NMI, print; editor.asm's line and F keys) | $0801-$0BD0 |
| the core and the worksheet (the file API's stub, the library's image in the file after it) | $0BD0-$74F8 |
| the registers, the squares, the eval stack, the bindings, the history, the digits | $7500-$8700 |
| the byte heap (up), the symbols (down) | $8700-$9B00 (5 KB) |
| 2,112 cells (1,039 free with the library), their mark and done bitmaps, the GC's page table, 100 bytes for dividing (`d100r`, made by the start) | $9B00-$BEE8 |
| the pointer's picture | $02C0-$02FE |
| zero page | $02-$8E ($02-$8F kept and given back) |

## Files

| File | What |
| --- | --- |
| `aljabr.asm` | the core; `p"..."` is PETSCII as the lowercase set shows it; `;@SYM` lines the built-in symbols |
| `sheet.asm` | the worksheet, put into aljabr.asm by the build |
| `abuild.py` | the build: `python3 abuild.py` makes `aljabr.r64` (ALJABR.R64, 134 blocks) and `build.lbl`, from aljabr.asm and the pieces of rt.asm and editor.asm it cuts out (read, not changed); the memory map after the code |
| `squeeze.py` | the program made smaller at build time (`;@HOT` parts left alone; `abuild.py -plain`: without it) |
| `lib.alj` | the library, built in |
| `mpushim.py` | py65's MPU on tools/sim6502.py, when py65 is not installed |
| `sheettest.py` | the worksheet in the simulator: keys in, the screen read back (tests.py's part 5) |
| `tests.py`, `tests_run64.py` | 617 tests, in five parts to run side by side (`tests.py 1` .. `5`; 5 the worksheet): 120 random exact expressions checked against Python's `fractions`, factorials to 200!, the printer's forms, the errors and their columns, `:=`, definitions, `%n`, the canonical form, rules, sets, the step limit, `trace`, the library, `USE` on a simulated disk, the GC under load, the demos; random polynomials factored and solved, random derivatives against the measured slope; and the run64 conventions (the head, `bye exit quit`, the zero page and NMI given back, KEEP safe from a deep expression), on `../sim.py` |
| `examples/*.alj` | the demos (`../make_disks.py` puts them in `../disk/aljabr/`) |
