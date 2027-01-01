# PROLOG: a language that finds the answers

**Step 1 is built** (0.01, 2026-12-28; C64; 22 KB, 22 KB free), written in [CLAY64](CLAY64.md): [README](../../languages/prolog/README.md), [manual](../../languages/prolog/manual.md); steps 2 to 4 are a design. **RUN64 PROLOG** (`PROLOG.R64`, files `.PL`): a small Edinburgh Prolog, a run64 app and shell like the other languages ([LANGUAGES.md](LANGUAGES.md)), with their editor, runtime and file API. Written by us from the language's definition; no code or examples taken over. The speeds below are guesses, but for those measured in the README.

## What it brings

- **You say what is true, not what to do.** Facts and rules go in; a question comes back with every answer there is, found by trying.
- **A program runs in several directions**: `append(A, B, [1,2,3])` lists every way to split a list; the rules that check a chord progression also make one.
- **Trees and lists as they are written**, no DIM, no pointers.
- **For us**: puzzles, families, adventures, small expert systems, reading simple sentences; harmony rules that ORGEL's and CARDS' songs can use; the questions behind a CARDS stack ([CARDS.md](../CARDS.md#more-than-music-lessons)).

## A session

In the small and capital letters (as XBASE and ALJABR64): in Prolog a name with a small letter is itself (`ana`), with a capital a variable (`Who`). So SHIFT makes a variable.

```
10 parent(ana, eva).
20 parent(eva, tine).
30 parent(eva, lea).
40 grandparent(X, Z) :- parent(X, Y), parent(Y, Z).
grandparent(ana, Who).
Who = tine ;
Who = lea.
grandparent(Who, ana).
no.
X is 6 * 7.
X = 42.
```

A numbered line goes into the program, one without a number is a question, asked at once. After an answer that may have others: `;` or SPACE the next, RETURN enough. No RUN is needed; the lines changed are read before the next question.

**Four countries, three colours**, no two neighbours alike:

```
colour(red). colour(green). colour(blue).
map(Slo, Ita, Aut, Hun) :-
   colour(Slo), colour(Ita), Slo \= Ita,
   colour(Aut), Slo \= Aut, Ita \= Aut,
   colour(Hun), Slo \= Hun, Aut \= Hun.
```

**Chords that may follow each other**, a song that comes home, and played:

```
next(c, [f, g, am]).  next(f, [c, g]).  next(g, [c, am]).  next(am, [f, g]).
song(1, c, [c]).
song(N, From, [From|Rest]) :- N > 1, next(From, L), member(To, L),
   M is N - 1, song(M, To, Rest).
?- song(5, c, S), play(S).
```

**A sentence read** (grammar rules, step 3): `command(take(X)) --> [take], thing(X).`

## What is in

- **Terms**: atoms (`ana`, `'Novo mesto'`, `[]`), whole numbers of 16 bits (`?NUMBER TOO BIG`, never a wrong one), variables, `_`, structures, lists `[a,b|T]`, `"text"` as a list of letters. Operators with their usual strengths: `:- , ; -> \+ = \= == \== is < > =< >= =:= =\= + - * // mod`; `op/3` later.
- **Control**: `,` `;` `->` `\+` `!` `call` `true` `fail` `repeat` `once` `forall` `between` `halt`.
- **Terms looked at**: `var nonvar atom number compound functor arg =.. copy_term`, `compare @<`.
- **The program changed**: `assert asserta assertz retract retractall`; a clause under way sees the program as it was when it was called.
- **All answers**: `findall`, `bagof` and `setof` later; `length append member reverse nth sort msort select permutation`, `atom_codes atom_length number_codes atomic_list_concat`.
- **Text and screen**: `write print nl tab`, `writeq`, `read`, `get_char`, and ours: `cls at(X,Y) plot(X,Y,C,Col) ink paper key(K) joy(P,D) random(N,X) time(T)`.
- **Sound**, as the other languages: `sound(V,Hz,Len) play(List) quiet`; `play` takes notes and chord names (`common/chordname.inc` the other way round).
- **Files**: `consult(name)` (LOAD adds nothing: it replaces), `see seen tell told`, `exists_file`, the rows of a `.DBF` as facts (`table(friends, F)`: step 4).
- **`listing`, `listing(name)`**, `trace` (each call, exit, fail and redo on a line; step 3).

**Not**: real numbers, modules, exceptions (`catch`: perhaps step 4), strings as a type, `assoc`, constraints, the check that a variable is not inside its own value (as in most Prologs; the printer stops at a depth).

## Errors

- **A name nobody defined**: `?NO SUCH RULE: grandparant/2 IN 40`, not a silent `no`: the commonest mistake.
- **A variable met only once in a rule**: `ONLY ONCE: Whoo IN 40`, a warning (`_Who` does not).
- **Loops**: RUN/STOP is looked at every call; full memory: `?OUT OF MEMORY`, with the call it was in and how deep. `?A VARIABLE WITHOUT A VALUE: X IN 70` for `is` with an empty variable.

## How it works

- **Clauses compiled when read** into a short code: the head's arguments to be matched, the body's goals to be built, variables as numbers. The source stays for LIST and SAVE, as in the others.
- **A value is 3 bytes**: what it is (variable, atom, number, structure, list) and 16 bits. Two bytes would save a third of the memory but need an unpacking at every step; 6502 code is slow at that.
- **One heap** for terms and for "what to do next": a call makes a frame there with the goals left and the place to return to. So **the last call of a rule leaves nothing behind**: a loop by recursion (`count(N) :- ..., count(M).`) runs forever, the collector clearing up.
- **Two stacks**: the **choices** (where another clause could be tried: the clause, the goal, how high the heap and the trail were) and the **trail** (variables to be emptied on going back). `!` cuts the choices.
- **The first argument looked at first**: a clause whose first argument cannot match is passed over in some 60 cycles, and when no later one can match either, no choice is kept. That is most of the speed, and most of the memory saved.
- **The collector**: mark and slide, keeping the order (going back cuts the heap at a height, so nothing may change places). SNOBOL's takes 1.0-1.5 s for 14 KB; its marking and sliding could be shared.
- **The library** (`append`, `member` ...) written in Prolog, compiled into the PRG at build time as ALJABR64's is; the hot ones (`length`, `member`, `between`) in 6502.

| C64 (as built, step 1) | |
| --- | --- |
| the runtime, the editor (editor.asm's) and Prolog | $0801-$5EF4 |
| its variables | to $6891 |
| the source, its code and the atoms up; the heap; the stacks down | $678C-$BF00 (22,387 bytes) |

That is about 100 facts and 40 rules with 12 KB left to think in. **C128**: the source in bank 1. **An REU**: big tables of facts, fetched by their first argument (later).

## Speed (guesses)

**200-400 calls a second** at 1 MHz (measured in step 1: 496 calls in about 2 seconds, [README](../../languages/prolog/README.md#how-it-works)): a family question at once; four countries under a second; six queens (all in Prolog) half a minute, eight minutes and more; an adventure's turn not felt. At the U64's 48 or 64 MHz all of it at once. The benchmarks: TEXT and MULT fit badly; a new one, QUEENS, which each language can do its own way.

## Decisions (the user, 2026-12-28: "then start on prolog step 1", the choices as recommended)

| Question | Decided |
| --- | --- |
| The letters | **small and capital** (the lower case set): Prolog needs both |
| The syntax | **Edinburgh's**, so books and examples fit; not micro-PROLOG's lists |
| Questions: a mode of their own (`?-`), or any line without a number | **any line without a number**, as the other languages; `?-` before it allowed |
| A name nobody defined | **an error**; `no` hides typing mistakes |
| Whole numbers: 16 bits, or bigger | **16 bits**, an error beyond; Prolog programs count little |
| A value: 2 bytes or 3 | **3**: faster, simpler; about 8,000 of them in 24 KB |
| The files' name | **`.PL`** |
| First the C64 only, or the C128 too | **C64 first** |
| When | **after SNOBOL's step 4**; before the shared editor, since it takes the editor as it is |

## In order

| Step | What | Size |
| --- | --- | --- |
| **1** (built) | the reader and writer, facts, rules, matching, going back, `!`, arithmetic, lists, `;` for more answers, `write`; the editor, LOAD, SAVE, errors, RUN/STOP; the collector; FAMILY, MAP | 9-10 KB |
| **2** | `; -> \+`, `assert retract`, `findall`, the terms' words, the library, the screen, keys and sound; QUEENS, SONG, an adventure (CAVE's rooms as facts) | 2-3 KB |
| **3** | grammar rules `-->`, `trace`, files, `sort setof bagof` (`.PL/R` from Bench: built in step 1); ADVISOR (which SID sound for what: a small expert) | 1-2 KB |
| **4** | `.DBF` rows as facts, `catch`, the C128, the REU; a stack of CARDS asking it | |

**Tested** as the others: `tests.py` on the simulator against a small Prolog in Python written for it (random programs: the same answers in the same order), the collector forced at every call, then VICE.
