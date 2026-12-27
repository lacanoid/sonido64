# ALJABR64: symbolic math, interactive (designed, decided; step 3, the worksheet and integrate built: 0.04)

The user (2026-12-19): "is there a nice symbolic math language which could be implemented?", then the name: ALJABR64.

**The name**: *al-jabr*, "restoring", from al-Khwarizmi's 9th-century book on solving equations (moving a subtracted term to the other side); the word *algebra* comes from it.

**RUN64 ALJABR64** (`ALJABR.R64`, C128 mode `ALJABR128`, files `.ALJ`): a small computer algebra system, a run64 app and shell like FORTH ([FORTH.md](FORTH.md)) and the others ([LANGUAGES.md](LANGUAGES.md)), sharing their editor, runtime and file API. A small Lisp core in 6502; the algebra written in ALJABR64 itself, as rewrite rules and functions loaded as a library. Exact numbers: big integers and fractions. Designed from general knowledge, in our own words: no other CAS's source, manual or rule set is copied. "Should" is required, "could" a suggestion.

## A session

    > 1/3+1/6
    1/2
    > expand((x+1)^3)
    x^3+3*x^2+3*x+1
    > diff(x*sin(x),x)
    x*cos(x)+sin(x)
    > solve(x^2-5*x+6=0,x)
    [x=2,x=3]
    > solve(x^2=2,x)
    [x=-sqrt(2),x=sqrt(2)]
    > 30!
    265252859812191058636308480000000
    > f(x) := x^3-2*x
    > diff(f(x),x)
    3*x^2-2
    > rule trig: sin(?a)^2+cos(?a)^2 -> 1
    > simplify(sin(t)^2+cos(t)^2+1, trig)
    2
    > integrate(exp(x^2),x)
    integrate(exp(x^2),x)

The last line is "can't do that": the expression comes back as it was, still true. Output is valid input, so RETURN on a result line (the KERNAL's screen editor, as FORTH's `OK`) enters it again; `%` is the last result, `%3` the third.

## The user interface: as the other languages

Two prompts, as FORTH's: **`>`**, where lines are evaluated, and **`EDIT`**, comp.asm's numbered lines ([languages/README.md](../languages/README.md#the-editor)) for a `.ALJ` file of definitions and rules. `EDIT`, `LIST`, `RUN` (F1: every line evaluated in order), `LOAD "NAME"` (F5), `SAVE` (F8, the file worked on remembered), `DIR` (F2), `DRIVE 9`, `HELP` (F7), `RUN "NAME"`, `BYE` (`EXIT`, `QUIT`); `USE "TRIG"` evaluates a file straight from the disk (FORTH's `INCLUDE`). Errors in their style, RUN/STOP + RESTORE back to `>` with the definitions kept, RUN/STOP at the prompt silences the SID. Bench: `.ALJ/R` on line 22 ([MINIBENCH.md](MINIBENCH.md#opening-documents-the-apps-table)).

## The core and the library

**In 6502 (the core)**: cells and the GC, numbers, symbols, the reader and printer, eval, the **canonical form** and the **rule engine** (matcher, rewriter). **In rules and functions (the library, `LIB.ALJ`)**: `simplify` sets, `expand`, `diff`, `integrate`, `solve`, `factor`, `subst`, `taylor`. Speed decides what moves down: a hot path in rules (expand's distribution, polynomial division) becomes a 6502 primitive when measured slow.

- **Values**: 16 bits. Bit 0 set: a small integer, -16384..16383, overflowing into a bignum. Else a pointer to a 4-byte cell (cells 4-byte aligned): bit 1 clear a pair (car, cdr), set an atom cell (a kind byte, then a symbol's entry, a bignum's length and digits' address, a fraction's (num . den) pair). One allocator, one GC.
- **Expressions** are lists, n-ary and flattened: `x^2+2*x+1` is `(+ (^ x 2) (* 2 x) 1)`; `a-b` is `(+ a (* -1 b))`, `a/b` is `(* a (^ b -1))`; the printer turns them back. `[a,b]` is a list, `x=2` an equation.
- **The canonical form** (the core, never rules): numbers folded, `+ *` flattened and their terms sorted in one fixed order, like terms collected (`x+x` → `2*x`, `x*x^2` → `x^3`), `0` and `1` dropped, `sqrt(12)` → `2*sqrt(3)`. Commutativity and associativity are then nobody's rules, so no rule can loop on them. A result is marked done and not visited again. **As built** (0.02): the done marks are a second bitmap beside the mark bits (a cdr has no spare bit: pairs and atoms use both low bits), cleared each line; a sum's terms by their factors (base, then the higher power first), numbers last; a product's factors by base, then exponent.
- **The language**: `f(x) := ...` defines, `x := 3` assigns, `if ... then ... else`, lists with `first rest map`, recursion; enough to write `solve` and `factor` in.

### diff, solve, factor (as built, 0.03)

- **`diff(e,x)`**, `diff(e,x,n)`: sums, products, quotients, powers (`x^x` too), the chain rule, sin cos tan exp log sqrt, both sides of an equation. An unknown function comes back: `diff(g(x),x)`.
- **`solve(e,x)`**, `solve(a=b,x)`: the polynomial's factors solved one by one, linear and quadratic, letters in the coefficients allowed. Differs from the draft: several answers are a **list** (`[x=2,x=3]`: valid input; `x=2, x=3` is not), one answer is bare. No complex numbers: `?NO REAL SOLUTION` (also for `1=2`); every x: `x=x`. A factor of a higher degree comes back as `solve(...=0,x)`. With letters, a leading coefficient is taken not to be 0.
- **`factor(e)`**: integers (`2^3*3^2*5`; divisors tried to about 65,000, so what is left above 2^32 may not be prime), polynomials in one variable by common factors and rational roots; no rational root: as it was (`x^4+4` too). With letters in the coefficients only the variable's powers come out.
- **Square roots** by the primes: any positive number or fraction (`sqrt(2/3)` is `sqrt(6)/3`).

### Division, GCD and cancel (as built, 0.04, release 0.85)

- **`quo(a,b)`**, **`rem(a,b)`**: whole numbers (cut toward 0) or polynomials; a third argument names the letter when there are several. Coefficients may hold letters: `rem(a*x^2+1,b*x+1,x)` is `a/b^2+1`.
- **`gcd(a,b)`**: whole numbers, fractions, polynomials in one letter (Euclid, the coefficients kept whole); in several letters only when one divides the other.
- **`cancel(e)`**: one fraction, its common factor out: `cancel(1/x+1/(x+1))` is `(2*x+1)/(x^2+x)`; an equation, both sides. `simplify` does it too, so S on the worksheet turns `(x^2-1)/(x-1)` into `x+1`.
- **Speed** at 1 MHz: `quo(x^10-1,x-1)` 1.2 s, a GCD of degrees 5 and 3 4.6 s.
- **Room**: 134 blocks; 1,043 cells free. Every answer stays in the history, so some 70 long polynomials in one session fill it.

### integrate and taylor (as built, 0.04)

Rules only, no new code.

- **`integrate(e,x)`**: sums, constants, powers, exp sin cos tan log, `a^x`, sin² and cos²; `f*g(u)` when f is the derivative of u but for a number (`x*exp(x^2)`, `sin(x)*cos(x)`, `log(x)/x`); by parts, a polynomial times a function of a linear u, or times `log(x)`; else expanded. What it has no rule for comes back, a part of a sum too: `integrate(exp(x^2),x)`. No arctangent, so `1/(x^2+1)` stays; no partial fractions. No constant added.
- **`integrate(e,x,a,b)`**: between two ends; it does not look for a pole between them.
- **`taylor(e,x,a,n)`**: the polynomial of degree n nearest e at a, in powers of `x-a`.
- **Speed** at 1 MHz: `integrate(x^2*exp(3*x),x)` some 5 s, `taylor(exp(x),x,0,8)` 3.4 s.
- **Room**: the library 922 cells (520 before), 1,573 free.

### Rules

    rule diff(?u*?v,?x) -> diff(?u,?x)*?v+?u*diff(?v,?x)
    rule diff(?u^?n,?x) -> ?n*?u^(?n-1)*diff(?u,?x) if free(?n,?x)
    rule integrate(?c,?x) -> ?c*?x if free(?c,?x)

- **Pattern variables** are `?a`; the same one twice must match equal expressions. **Conditions** after `if`: `free(?c,?x)` (no `x` in it), `integer(?n)`, `number(?n)`, any function giving true.
- **Where a rule lives**: on the name at its left's head. Rules on a function (`diff`, `integrate`, the user's `f`) are always on. Rules whose head is `+ * ^` are identities, kept in a **named set** (`rule trig: ...`) applied only when asked (`simplify(e, trig)`, `use trig`), since they would be tried on every sum.
- **Sums and products match without order**: a pattern term is tried against each term; a pattern variable left over in a sum takes the remaining terms (`?a+?rest`). The search is bounded.
- **Order**: newest first, so the user's rules override the library's; within a set, the first that matches wins.
- **Termination**: bottom up, each node simplified once (the done bit), a rule's result simplified again; a **step limit** per line (1000, `steps(n)`) ends a loop with `?TOO MANY STEPS IN DIFF`. Rule writers make the right side smaller or nearer done than the left. `trace on` prints each rule as it fires (the step-by-step demo).
- **As built** (0.02): a rule's left side is made canonical as a pattern when the rule is read; a set's rule on a sum or product with no variable term gets a hidden `?_` for the other terms (`sin(?a)^2+cos(?a)^2 -> 1` fits inside a longer sum); a right side that is a call is evaluated in the same frame, a loop the step limit ends. `simplify(e, set)` and `expand` are library functions on `rewrite` and `distrib`, two small primitives. **0.03**: `diff` and `solve` are rules too (`?x` variables, so a user's `e` or `x := 5` can not get in their way); `factor(e)`, `factor(e,x)`, `coeffs(e,x)`, `join` and `hold(f,a,..)` (`f(a,..)` left as it is) are 6502. `use "NAME"` reads NAME.ALJ through the file API, a line at a time, 3 deep.

## Numbers

- **Exact**: small integers, bignums (sign and magnitude, base 256, up to 255 bytes: 614 digits; `?NUMBER TOO BIG`: 200! fits, 300! does not), fractions in lowest terms (`6/4` is `3/2`, the denominator positive). `^` with a whole exponent exact; `2^(1/2)` stays `sqrt(2)`.
- **Speed at 1 MHz** (measured, 0.01: the simulator's cycles, VICE PAL's `time()` agreeing, the same with an REU): adding two 100-digit numbers 13 ms (the line's eval and boxing included; the guess was 1.5 ms); multiplying them 0.11 s; a GCD of 50-digit numbers 0.3 s (binary; fractions pay it on every operation); a 200-digit fraction over a 100-digit one reduced 1.6 s (the guess, 0.15 s, was for a division alone: the binary GCD dominates); printing 100 digits 0.1 s; 100! 0.21 s, 200! 0.93 s; `1/3+1/6` typed and printed 57 ms. `expand((x+1)^10)` 2.3 s, `expand((x+1)^20)` 9.5 s (0.03, `time()` in VICE PAL; 0.02 the same way 2.2 and 9.1 s). `diff(x^3-2*x,x)` 0.4 s, `solve(x^2-5*x+6=0,x)` 1.0 s, a cubic with three rational roots 2.2 s, `factor(2^32+1)` 1.5 s. The U64's turbo divides all of these by 20-40.
- **Floats: later** (step 5): `approx(e)` on the BASIC ROM's FAC, as CALC ([CALC.md](CALC.md)): an exact number packed into the FAC by our own code, then MOVFM, MOVMF, FADD, FSUB, FMULT, FDIV, FPWRT, SQR, SIN, COS, TAN, ATN, LOG, EXP, PIVAL, and FIN for a typed `1.5`; the digits shown by CALC's exact conversion, not FOUT. The ROM switched in around each call, the FAC's zero page ($56-$73, BITS $68 kept 0) saved around it; each routine listed with its zero page in [ROM.md](ROM.md), the project's rule.

## The garbage collector

**Mark-sweep** (recommended): cells never move, so 6502 code may hold pointers across an allocation. Marking by pointer reversal (no stack: a deep expression cannot overflow the 6502's 256 bytes), the mark bits in a bitmap (1 bit a cell, 750 bytes for 6,000 cells; could sit in the RAM under the I/O, interrupts off); the sweep builds the free list. Roots: the symbols, the eval stack (in memory, not the 6502's), the history. **As built** (0.01): the reversed field's side kept in bit 0 of the way back (pairs end in 00), so one bitmap, no flags; **no sweep**: the mark bits stay as the cells in use and the allocator takes the next clear bit. Measured: 0.92 s with 2,046 cells live of 5,504 (the guess was 0.3-0.5 s), 15 ms on an empty heap. The reader, eval and the printer recurse on the 6502's stack: 16 parentheses or 11 calls deep, then `?OUT OF MEMORY` (0.03; 24 before, but past 20 the stack ran into KEEP). Bignums' digits and names in a separate byte heap, slid together after the mark (each block's header points back at its owner).

A **copying** collector (Cheney's) is simpler and compacts, but keeps half the heap idle: 12 KB, too dear here. With an REU it could come back later: the live cells copied out by DMA and back, packed.

## The printer

**1D first**: as typed, `x^3+3*x^2+3*x+1`, the highest power first, the fewest parentheses, `-` and `/` restored. **2D later** (step 4): fractions over a line of `-`, powers raised a row, in the PETSCII font as it is:

     2
    x  + 1
    ------
      3

`display 1` turns it on; 1D stays the default, being valid input.

## The worksheet: a GUI (decided: the start screen)

The user (2026-12-20): "think of a GUI like derive". Derive, the 1988 DOS algebra program, worked on a list of numbered expressions and a menu of commands acting on the one highlighted. Ours takes that way of working, drawn by our own conventions ([GUI.md](GUI.md)); none of Derive's screens, names or keys are copied.

    ALJABR64  CUBIC.ALJ ============================
     #1   (x+1)^3
     #2   x^3+3*x^2+3*x+1              expand(#1)
     #3   3*x^2+6*x+3                  diff(#2,x)
     #4   x=-1                         solve(#3=0,x)
    ...
    AUTHOR SIMPLIFY EXPAND FACTOR SOLVE DIFF INTEG ...
    #4: solve(#3=0,x)                      5100 CELLS

### As built (0.03)

`languages/aljabr/sheet.asm`, in the ROM's lowercase set.

- **The list** (rows 3-19): a line each, 32 characters, cut with `..`; the highlighted one whole, over more rows (17 at most). At the right how it was made, when it fits; always on the status line, with the cells free (a collection after each command, so it is exact). Definitions, rules and `use set` lines are in the list too, without a number. Moving past an end jumps half a screen.
- **The commands**, a button and a letter each: **A**UTHOR (RETURN: a copy of the highlighted one to edit), **S**IMPLIFY (`simplify(#n,trig)`), **E**XPAND, **F**ACTOR, SOL**V**E, **D**IFF, **I**NTEG, SU**B**ST. The variable is asked for only when there is more than one, `x` offered first. Results are appended. An error on the status line, any key, and the line typed is there again.
- **Keys**: CRSR up and down the highlight, left and right the button that RETURN presses, so the joystick (port 2; port 1 until a mouse has moved) reaches everything. F3 is the prompt (there F3, RUN/STOP or RUN/STOP + RESTORE comes back, whatever is on the line; RUN/STOP + RESTORE on the worksheet ends ALJABR64, unsaved lines not asked about), so page up and down are C= + F3 and C= + F5, top and bottom C= + F1 and C= + F7 (HOME, CLR), as [GUI.md](GUI.md) has them. F7 help (at the prompt). INST/DEL removes. C= + N O S Q; RUN/STOP leaves too; unsaved work asks. The 1351: click, twice to edit, the buttons, the close box, the arrows (a page).
- **One history** with the `>` prompt (`list`, `sheet` there): 128 entries. `#n` the nth result, `#n := e` puts it there; a removed one's number stays taken. Each entry holds its value and its line's text, in the byte heap: a long session of long lines fills it (`?OUT OF MEMORY`: remove some, or C= + N).
- **Files**: `#2 := expand(#1)` a line each, definitions as typed, at most 88 characters; a USR file, also for `use`. In a `use` `#n` counts from the file's first result. What was made from a removed entry is saved as its value; when that is too long for a line the entry is not removed (`A LONG ONE USES IT`). Removing a definition from the list does not undo it. `.ALJ/R` is claimed: Bench opens them.
- **Not built**: 2D, the pop-up on the right button, a term inside an expression, a file chooser (names are typed), the wheel.

### Still to come

- **2D** in the list, when the printer is there; a pop-up of the commands that fit (an equation: SOLVE first).
- **Later, a part of one**: CRSR left and right pick a term inside the highlighted expression, framed in the 2D layout; a command then acts on that term and the result is the whole expression with it replaced.
- **Plots** (step 5): PLOT on the highlighted expression splits the screen, the bitmap over the list ([CONSOLE.md](CONSOLE.md#the-bitmap)).

## Memory (guesses, C64, at step 4's size)

| | |
| --- | --- |
| the runtime (rt.asm), the core, comp.asm's editor | $0801-$4C00 (about 17 KB) |
| symbols and names, the byte heap (bignums' digits) | $4C00-$5800 (3 KB) |
| the cells | $5800-$B000 (22 KB: 5,600 cells; the library about 1,500 of them) |
| the source in the editor, the mark bitmap | $B000-$BF00 ($BFF0-$BFFF the shell's) |

The zero page in $02-$8F (BASIC's ROM out), KEEP, $0300 and $C000-$CFFF left alone. **The library built in**: the build runs `LIB.ALJ` through the simulator and saves the heap into the PRG, so ALJABR64 starts at once; the text is on the disk too. **C128 mode** (later): the same build at $1C01; then the cells in bank 1 (about 15,000), the core in bank 0 reaching them through the MMU (each access a bank switch: to measure). **The REU** (later): history and big results kept by name ([XDOS.md](XDOS.md#the-reu)), seldom-used rule sets (integrate's table) brought in when first called, and the compacting copy above.

### Room (0.03)

- **squeeze.py**, at build time: repeated code made subroutines, equal endings shared, what nobody calls dropped; the hot loops left alone. The runtime and core 23,109 bytes before, 21,418 after (448 cells more), about 4% slower.
- **Smaller tables** (one of squares, not two), the start's code overlaid by the heap, the library's equal cells shared (889 became about 520), the byte heap 5 KB (6 before).
- **The result**: 3,061 cells free with step 3 in (0.02: 2,792). Rule sets on disk, loaded by `use`, would give back at most those 520 cells: not worth it yet.
- **The worksheet** (part of step 4): 4.5 KB of code; 1,973 cells free. To fit: one line buffer for all levels of `use`, the history 128 entries (255), the GC's page table in the bytes after the bitmap, the pointer's picture and the variables' zeroes set by the start, a shorter `help`. The rest of step 4 needs an overlay, the C128 or an REU.
- **More room**: The C128's bank 1 would give about 15,000 cells (every access through the MMU), an REU the history, big results and seldom-used rule sets; neither started.

## Decisions (the user, 2026-12-19: "Take both")

| Question | Decided |
| --- | --- |
| The program and its files | `ALJABR.R64` (`ALJABR128`), "RUN64 ALJABR64" on screen; files **`.ALJ`** |
| Infix only, or Lisp's s-expressions visible too | **infix only**, the library too; `tree(e)` shows the internal list for the curious |
| Floats | **exact only first**; `approx()` on the FAC in step 5 |
| The rule syntax | **`rule L -> R if C`**, pattern variables `?a` (alternatives: `a_`, or names declared as patterns) |
| Rules on `+ * ^` | in **named sets**, applied when asked; rules on functions always on |
| Rule order | **newest first** (the user overrides the library) |
| 2D output | **step 4**; 1D first (it is valid input) |
| Case of names | the **lowercase character set** (C= SHIFT), as math is written; names case-sensitive (`A` is not `a`), the built-ins lowercase, commands in either case |
| Errors | BASIC's style: `?SYNTAX ERROR` with the column, `?DIVISION BY ZERO`, `?OUT OF MEMORY` (after a collection), `?TOO MANY STEPS IN DIFF`, `?NUMBER TOO BIG`; in `RUN`, `IN 30` |
| "Can't do that" | the expression **returned unevaluated**; `trace on` shows the rules tried |
| The library | **built into the PRG** as a heap image, the text on the disk |
| The GC | **mark-sweep**; copying later with an REU |
| The prompt | `>`, `%` the last result, `%n` the nth |
| The start screen (2026-12-20) | **the worksheet** (a Derive-like list of numbered expressions), the `>` prompt on F3 |

## Testing

`languages/aljabr/tests.py` on `../sim.py`, as the others: lines typed, the screen read back; a file of `expression -> expected` lines. Numbers checked against Python's `fractions`; the library checked against itself: `diff(integrate(f,x),x)` simplifies back to `f`, a `solve`'s roots put back give 0, `expand(factor(p))` is `p`.

## In order

| Step | What | Size |
| --- | --- | --- |
| 1 | the core: cells, the GC, small integers, bignums and fractions, symbols, the reader and the 1D printer, eval and `:=`, the prompt (`>`, `%`, errors, RUN/STOP + RESTORE, BYE) | 8 KB (the runtime 2 KB); **built** (0.01, [README](../languages/aljabr/README.md)): the core 10.2 KB, the runtime 1.2 KB, ALJABR.R64 45 blocks, 5,504 cells free |
| 2 | the canonical form, the rule engine (patterns, conditions, sets, the step limit, `trace`), `USE` through the file API; the library: `simplify`, `expand`, `subst` | 3 KB, the library 1 KB of text; **built** (0.02): the core 9.3 KB more (19.6 KB), the library 0.9 KB of text, its image 2.5 KB (in the file only), ALJABR.R64 93 blocks, 2,792 cells free with the library |
| 3 | `diff`, `factor` (common factors, rational roots, quadratics), `solve` (linear, quadratic, exact roots), `taylor`; primitives for polynomials (degree, coefficients, division, GCD) | 1.5 KB, the library 3 KB; **built** (0.03; `taylor` 0.04); division and GCD in release 0.85: about 3.8 KB of code before squeezing, the library 2.4 KB of text, ALJABR.R64 98 blocks, 3,061 cells free |
| 4 | `integrate` (polynomials, a table of basics, linearity, `a*x+b` inside), the 2D printer, the editor and files (`EDIT`, `LIST`, `RUN`, `LOAD`, `SAVE`), `.ALJ/R` from Bench | 4 KB, the library 2 KB; **built** (0.04 `integrate`; 0.03): the worksheet, its files, `.ALJ/R` (in place of an editor), 5 KB with its variables, ALJABR.R64 118 blocks, 1,973 cells free |
| 5 | `plot(f,x,a,b)` on the hires bitmap ([CONSOLE.md](CONSOLE.md#the-bitmap)), `approx()` on the FAC, the REU, ALJABR128 and bank 1 | 2-3 KB |

FORTH's step 2 came in at twice its guess, ALJABR64's at three times (the matcher and the canonical form's sorting), at the cells' cost: 5,504 free became 2,792. Step 3 fitted because the core was made smaller first ([Room](#room-003)).

## Demos

On the disk's ALJABR folder as `.ALJ`:

- **Small**: **FRACTIONS** (a table of 1/n sums: the harmonic numbers exact, `1+1/2+1/3+1/4` is `25/12`); **PASCAL** (built: `expand((x+1)^n)`, n to 12); **DERIV** (built: derivatives as seven rules); **ALGEBRA** (built: the canonical form, the library, a set of the user's); **CALCULUS**, **SOLVE** (with `trace on` at its end), **FACTOR** (built, 0.03); **AREA** (integrals and series, built, 0.04); **FACTORIAL** (100!, all 158 digits; `ifactor(2^32+1)` finds 641).
- **Medium**: **DRILL** (a derivatives quiz: a random polynomial, the answer typed, checked by `simplify(answer-diff(p,x))` being 0); **QUADRATIC** (`solve` with `trace on`: each rule shown as it fires, completing the square to the formula); **TAYLOR** (`taylor(exp(x),x,0,8)`, exact coefficients down to 1/40320, then `sin` and `cos`); **NEWTON** (Newton's method on `x^2-2` in exact fractions: 3/2, 17/12, 577/408, 665857/470832, the digits doubling).
- **Elaborate**: **PLOT** (a function and its derivative drawn together on the bitmap, step 5); **RULES** (a small algebra of the user's own: the rules for a new function written and tested at the prompt); **SERIES** (sums in closed form: `sum(k^2,k,1,n)` by solving for a polynomial's coefficients).
