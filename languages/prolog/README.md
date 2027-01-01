# RUN64 PROLOG

A small Edinburgh Prolog behind the languages' editor: facts, rules, questions ([the design](../../docs/languages/PROLOG.md), [the manual](manual.md)). 0.02, step 1, C64. The first program written in [CLAY64](../../docs/languages/CLAY64.md).

| File | What |
| --- | --- |
| `terms.clay` | values, matching (`unify`), a clause's code to values (`build`) and against a goal (`match`) |
| `read.clay` | text to terms (operators by precedence, no recursion), terms to code |
| `heap.clay` | the collector |
| `solve.clay` | goals, choices, the cut, sums, the built-in predicates |
| `show.clay` | terms to text |
| `prolog.clay` | the program read, questions, answers, errors |
| `prolog.asm` | between the editor (`../editor.asm`) and those: the prompt's commands, messages |
| `pbuild.py` | `python3 languages/prolog/pbuild.py` makes `prolog.r64`; the built-in atoms, operators and predicates are tables made here |
| `tests.py`, `model.py`, `ptest.py` | the tests in the simulator against a small Prolog in Python; `tests_run64.py` the system's conventions |

## How it works

- **A value** is a cell of 3 bytes: a kind and a word. The heap is nothing but cells: variables, terms, lists, and the rules under way (`ENV`: the caller, where to go on, the choices to cut to, the variables).
- **A clause** is code: the head's parts are matched, the goals' parts are built when they are called. The last goal does not keep its rule. A choice is kept only when another clause's first part can fit.
- **The stacks**: a quarter of the memory left after the program, at its top: what was set, to be undone (up), and the choices (down). While text is read its terms lie there.
- **The collector** marks, then slides, in place and in order, since going back cuts the heap at a height (Morris: what points to a cell hangs from it as a chain; what points down first, then what points up). It comes only at a call. Less than 512 bytes found: out of memory.
- **An atom's or a predicate's entry** a clause brings lies in the middle of its code, passed over. A question's go again when it is answered.
- **The zero page** from $23 is CLAY64's.

About 500 to 800 instructions a call; reversing 30 items (496 calls) takes about 2 seconds.
