# CLAY64: a language to write run64 in

**Step 1, the trial, is done: [what came out](#the-trial).** The user, 2026-12-28: "zocky suggested one more thing: that you design a high level language for yourself to use instead of assembler to implement all of this. one that would suit you and the project." "You" is Claude, who writes nearly all the code here. So this is for one writer, one machine and one project; it runs on the PC (Python, as our other tools) and is not a language for run64's users. Files `.clay`. The name: the user, 2026-12-28 ("yes, do the CLAY trial before prolog. call it clay64").

## What goes wrong in assembler

From this project's own changelog and hunts, by how often:

| | An example | What would have stopped it |
| --- | --- | --- |
| **a register not what it was thought to be** | SNOBOL, today: a loop that cleared a table with A, which a new line above had filled with the clock; `RUN` hung one time in four | a value has a name; registers are the compiler's |
| **no room** | most programs end within a few hundred bytes of their limit; days go into squeezing | code that can be made dense where speed does not matter |
| **two uses of one zero page byte**, or of one buffer | by hand in every program, kept in comments | places given out by who calls whom |
| **carry, sign, 16 bits** | a missing CLC; a compare off by one page | types |
| **the simulator too clean** | zeroed memory, a clock at 0 | tests that start from junk |
| **branches too far, names taken twice** | small, every day | not the writer's business |

What does not go wrong much: algorithms, tables, talking to the hardware. And what I need besides: to see a piece whole (assembler takes 5-8 lines for one thought, so a routine fills the view), and to be told of a mistake in words with its line.

## The language

It is **Python's own grammar** (its `ast` reads it, so there is no parser to write or to get wrong), with a few words of ours. SNOBOL's `findvar`, 63 lines of assembler, is [clay/findvar.clay](../clay/findvar.clay); a piece of ASSIGN ([clay/assign.clay](../clay/assign.clay)):

```python
pos: byte = reg("y")                    # the place in BUF, kept in Y

@rom("CHROUT", "a", keeps="axy")
def out(ch: byte): ...

def same(e: byte) -> bool:
    """is the entry nm's?"""
    j: byte = 0
    while TAB[e + AS_TXT] == nm[j]:
        if nm[j] == ':':
            return True
        e += 1
        j += 1
    return False
```

**Built in the trial**: `byte word ptr bool`, arrays, tables, constants from our `.inc` files; `if while for`, procedures; `@rom` and `@asm`; `print` and `fail` (a message, and out of the program from any depth); places shared by who calls whom. **Since the trial** (for the benchmarks and PROLOG):

- 16-bit sums of any depth, `& | ^`, shifts and `*` by a constant, `word(lo, hi)`, `.lo .hi` of a sum; all comparisons without a sign; `addr(X)`.
- `from NAME import *`: another `.clay` file's lines. `@entry`: a procedure called from outside. `select(i, f, g, ...)`: a jump table.
- `zeropage = range(a, b)`, `charset = "petscii"` (small and capital letters), an array from a text, numbers in `print`; more than 256 bytes of texts through the program's own `clay_msg` and `clay_fail`.

**Refused, with the line**: a variable used before it is set, a word put into a byte, a way out without a value, a call that changes what the same line reads, a loop that changes its own counter. The rest of this section is the design's, not built:

- **Types**: `byte word long` (8, 16, 24 bits), `int` (signed), `bool`, `ptr T`, `text` (its length first), arrays, records. An array of records of up to 256 lies as a table a field (what X can reach), without being told.
- **No stack for variables.** Each has a fixed place; those of routines that can never be active together share it. The compiler knows who calls whom; the interrupt's routines are kept apart. A routine that calls itself says `recursive`.
- **Zero page** goes to the pointers and to what is used most in loops; a program says which bytes it may have ([MEMORY.md](MEMORY.md)).
- **`asm` inside**, with the same names, saying what it takes and leaves (`asm in A = ch uses A, Y`): checked. For the raster, the drive code, the inner loops.
- **What the project has**: `use rom.inc`: ROM routines by name with what they take and spoil, so `chrout(ch)`; `"text"` in font codes or PETSCII; `far` data in the REU or the C128's bank 1, fetched by the block; `when C128`, `when DEV`.
- **Nothing hidden**: no memory taken at run time, no library that comes along unasked. What is not called is not there.

**Comments** (the user, 2026-12-29: "comment stuff you write in clay"). Every `.clay` file is commented as it is written:

- each procedure says what it does, what it takes and leaves (also in shared variables, as `T, V`);
- each variable, array and constant that its name does not explain, one line;
- inside, a line before each step that says **why**, or what holds there; not what the next line says itself;
- `@rom` and `@asm`: what the routine does and in which registers.

They cost nothing: the compiled program is the same byte for byte.

## Libraries (proposed, not built)

The user: "perhaps clay64 could benefit from some support for various runtime libs, such as forth, bignums, minilisp".

`use NAME` takes `clay/lib/NAME.clay`. What it adds to `from NAME import *`:

- **Only what is called**: a routine nobody reaches is not in the program, nor are its variables and texts.
- **Memory is declared**: the library says how much zero page and which buffers it needs, the program where they are. Two that clash, or too little room, stop the build with both names.
- **One source, several users**: the same file for a CLAY64 program, a language's runtime (as ca65 or `asm6502.py` source) and a program written by hand, by a table of its entries.
- **Tests with it**: each library has its random runs against Python.

| | Library | Who has it now, who would use it | |
| --- | --- | --- | --- |
| 1 | **bignums** (decimal, any length) | COBOL and ALJABR64 have one each; SNOBOL, PROLOG | first: small, clear edges, easy to test |
| 2 | **a heap of cells with its collector** | PROLOG's; ALJABR64's own; a small Lisp, LOGO's lists | then: it decides how a Lisp or a better LOGO would be made |
| 3 | **FORTH's core** (threaded words) | the `cold` byte code does much of this | last, if at all |

Step 1 would be `use` and bignums, with SNOBOL as the first user. COBOL's and ALJABR64's stay until theirs need work.

**A panel** (proposed): a program's screen written as a list of controls, kept as a resource, with CLAY64 only for what they do: [PANELS.md](PANELS.md).

## Three ways to make a routine

The point where it may beat assembler by hand, which nobody writes in three ways:

| | For | Size, speed (guesses, hand-made assembler = 1) |
| --- | --- | --- |
| `hot` | inner loops: registers kept, loops opened | 1.1-1.3 the size, about 1.1 the time |
| plain | most | 1.1-1.2, 1.2-1.5 |
| `cold` | menus, options, error messages, file handling: **not 6502 code but a dense byte code**, run by an interpreter of about 700 bytes | **0.5-0.6**, 15-30 the time |

Much of a program is cold: in Bench or the languages' editors perhaps two thirds. 20 KB with 12 KB cold would come to 7 + 8.5 + 0.7, about 16 KB. After that the whole program is squeezed as ALJABR64's is (equal pieces made one).

## Checked

- **Budgets** in the text (`budget 110 bytes, 900 cycles`; `fits $C000-$CBFF`): the build says who grew, not only that it no longer fits.
- **`test` blocks** run on the simulator, from junk in memory and registers, each time with other junk.
- **Used before it is set, set and never used, a byte too small for what goes in**: said when compiling.
- **Mistakes** as `file:line: what, and what was meant`.
- **A listing** with the assembler beside each line: to look at, and for the monitor.

## With what is there

It writes ca65's source (or `asm6502.py`'s, for the languages), so a `.clay` file is one more part of a program beside its `.s` files, calls them and is called. **Nothing is rewritten for its own sake**: 286,000 lines work and are tested. New programs and new parts use it; an old routine when it is changed anyway.

## Why not one that exists?

C (cc65, Oscar64, KickC), Prog8, Millfork, Action! are real and good, and I would write C with fewer mistakes than anything new. Against them: none has the dense code for cold parts beside fast code for hot ones in the way wanted here (to be checked for Oscar64, which has a byte code too); each brings its own idea of memory, where ours is shared by agreement; tests, budgets, the REU and the font would be around it, not in it; and a tool to be installed. **A fair trial includes one of them**: the same piece in Oscar64's C, if the user agrees to the download.

## The trial

2026-12-28. `python3 tools/clay.py NAME.clay OUT.s INC...` (`-d`: byte code). ASSIGN, a whole command, and SNOBOL's name lookup written again; code in bytes:

| | By hand | CLAY64 | | Instructions run |
| --- | --- | --- | --- | --- |
| ASSIGN, plain | 874 | 916 | **1.05** | 1.2 times |
| the name lookup, plain | 121 | 139 | **1.15** | 1.2 times |
| ASSIGN, all of it `cold` | 874 | 700, and the interpreter's 598 | **0.80** | 39 times |

- **Plain passes** (the limit was 1.25). The compiler tries each byte variable in X and in Y and keeps the smallest.
- **`cold` does not** (the limit was 0.7; the design guessed 0.5-0.6). The routines written by hand are already short where Y or X walks along a text; byte code gains at calls and variables only. The interpreter pays for itself after about 3 KB of cold code, and 12 KB would save about 2 KB, not 5. Not tuned; 0.7 may be in reach, 0.5 is not.
- **Right?** ASSIGN: the same as by hand on 6,000 command lines (cold: 600). The lookup: 7,200 names. Random programs against Python: 963 of 1,500 run, none wrong. (The byte code's and the words' own runs turned out to have repeated the plain ones, a fault in the test; run for real since, they found five faults in the compiler, four with words and one in the byte code; fixed, and 1,082 more programs were right.) The runs before found about a dozen faults in the compiler. Words and pointers have random programs of their own since (`clay64_test.py -w`). Neither piece has run on a C64 or in VICE; the benchmarks have, in VICE.
- **What it found**: a fault in the ASSIGN by hand (`ASSIGN TOOL` without `:`), a carry-and-flags mistake that cannot be written in CLAY64. What it did not stop: a buffer I declared too short (43 for 61).
- **Not done**: a comparison with Oscar64 (a download), budgets, `test` in the text.

## Speed

The six benchmarks of the languages (`clay/benchmarks/`; [the table](LANGUAGES.md#benchmarks)), in jiffies: LOOP 19, SIEVE 2, MULT 21, FILL 2, ORDER 4, TEXT 2; MASM64's, written by hand, 13, 1, 21, 2, 4, 2; BASIC V2's 2501, 345, 868, 2439, 2587, 994. The programs are 183 to 298 bytes.

## Risks

- **A compiler's own bugs**, in every program at once. Against it: each construct tested against Python's result on random values, the simulator, small steps.
- **Bigger or slower than by hand.** Then it is used for cold code only, or dropped; the trial says it.
- **Readers**: anyone reading the source learns one more thing; the listing and a page of rules help.
- **Time** taken from the sound apps. So: a trial first, with a limit.

## In order

| Step | What | Decides |
| --- | --- | --- |
| **1, the trial** | the compiler for plain and `cold`, no `hot`: about 2,000 lines of Python. Two pieces that exist, written again: a hot one (SNOBOL's names and hash), a cold one (a program with menus and files: PREFS or ALARM CLOCK's settings) | **go on if** the cold piece is under 0.7 of today's size and the plain one under 1.25; else stop, and keep the tests from junk and the budgets for assembler |
| 2 | `hot`, records, `far`, the squeezer; a new program in it from the start | **PROLOG** ([PROLOG.md](PROLOG.md)): 12-14 KB, new, mostly plain and cold |
| 3 | cold parts of what is too full: Bench, the main disk's programs, as they are changed | room |

## To decide

| Question | Recommended |
| --- | --- |
| Try it at all | **yes, the trial**; it costs little and answers the size question |
| Before PROLOG or after | **the trial before**: PROLOG is the best first program for it; a no costs PROLOG nothing |
| Oscar64's C beside it in the trial | **yes**, if the download is all right |
| The name | **CLAY64** |
