# CLAY: a language to write run64 in

**A design, nothing built.** The user, 2026-12-28: "zocky suggested one more thing: that you design a high level language for yourself to use instead of assembler to implement all of this. one that would suit you and the project." "You" is Claude, who writes nearly all the code here. So this is for one writer, one machine and one project; it runs on the PC (Python, as our other tools) and is not a language for run64's users. Files `.clay`; the name open.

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

It looks like Python and Pascal, on purpose: what looks like something known is written right the first time. SNOBOL's `findvar`, 63 lines of assembler:

```
proc findvar() -> e: ptr Entry            # the entry of `name`, a new one when there is none
    var h: byte = 0
    for i in len(name) - 1 downto 0
        h = h * 2 + name[i]
    h = h & 63
    e = heads[h]
    while e != none
        if e.name == name
            return
        e = e.next
    e = new_entry(len(name))
    e.next = heads[h]
    heads[h] = e
    e.name = name

test findvar
    name = "AB"
    let a = findvar()
    assert findvar() == a and a.name == "AB"
    budget 110 bytes, 900 cycles
```

- **Types**: `byte word long` (8, 16, 24 bits), `int` (signed), `bool`, `ptr T`, `text` (its length first), arrays, records. An array of records of up to 256 lies as a table a field (what X can reach), without being told.
- **No stack for variables.** Each has a fixed place; those of routines that can never be active together share it. The compiler knows who calls whom; the interrupt's routines are kept apart. A routine that calls itself says `recursive`.
- **Zero page** goes to the pointers and to what is used most in loops; a program says which bytes it may have ([MEMORY.md](MEMORY.md)).
- **`asm` inside**, with the same names, saying what it takes and leaves (`asm in A = ch uses A, Y`): checked. For the raster, the drive code, the inner loops.
- **What the project has**: `use rom.inc`: ROM routines by name with what they take and spoil, so `chrout(ch)`; `"text"` in font codes or PETSCII; `far` data in the REU or the C128's bank 1, fetched by the block; `when C128`, `when DEV`.
- **Nothing hidden**: no memory taken at run time, no library that comes along unasked. What is not called is not there.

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
| The name | CLAY; anything |
