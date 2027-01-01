# PROLOG

You say what is true. Then you ask, and PROLOG finds the answers.

```
10 parent(ana, eva).
20 parent(eva, tine).
30 parent(eva, lea).
40 grandparent(X, Z) :-
50   parent(X, Y), parent(Y, Z).
grandparent(ana, Who).
Who = tine ;
Who = lea.
```

A line with a number goes into the program. A line without one is a question, answered at once. When there may be more answers PROLOG waits: `;` or SPACE shows the next, RETURN is enough. `no.` means: nothing (more) fits.

## The keys

- Small letters make names: `ana`, `parent`. A capital first makes a variable: `Who`, `X`.
- `\` is the pound key, and looks like it.
- `|` is SHIFT and -.
- `_` is C= and @, or the arrow left of 1.

## Commands

- `run`, `list`, `list 10-50`, `new`, `renum`.
- `names`: where each predicate begins; `list old`: from `old` on; CTRL + G: to the name under the cursor, again: back.
- `auto`, `auto 100`: the next number after each line (RETURN alone ends it). `zeros`: `00100`. `numbers`: files with the numbers in them.
- `load"f"`, `save"f"`, `save`, `dir`, `dir *`, `drive 9`: files, `.PL`.
- `run"p"` runs another program, then comes back here.
- `help`, `exit`.

F1 RUN, F3 LIST, F5 LOAD, F7 HELP, F2 DIR, F4 DIR *, F8 SAVE. RUN/STOP stops a search; if that does not help, RUN/STOP + RESTORE. HOME puts the cursor back where you were typing, C= + HOME at the top left.

`run` reads the program, then asks `main` if there is one. It is not needed before a question: a changed program is read by itself.

## Facts and rules

A fact is a name, its parts and a full stop. A rule says when something is true: `:-` is "if", a comma is "and". Several facts or rules of one name are tried from the top. A clause may go on over several lines; several may stand in one.

`%` begins a remark, to the line's end.

A line that starts with a digit is always a program line. To ask about `1 = X` write `X = 1`.

## Values

- **Names**: `ana`, `[]`, or anything in quotes: `'New York'`.
- **Numbers**: whole, from -32768 to 32767.
- **Terms**: `date(24, december)`, one inside the other as you like, up to 31 parts.
- **Lists**: `[a, b, c]`. `[First | Rest]` takes one apart. `"abc"` is the list of its letters' codes.
- **Variables**: `X`; `_` is anything, never mind what.

A variable gets a value once, by matching. If the search has to go back, it loses it again.

`ONLY ONCE: X IN 40` when a program is read: that variable stands in one place only. Often a typing mistake; if not, write `_`.

## What is built in

- `X = Y` the two match; `X \= Y` they cannot.
- `X == Y` the same already; `X \== Y` not.
- `X is 2 + 3 * 4` works it out: `+ - * // mod`. `/` is `//`, whole numbers too.
- `=:= =\= < > =< >=` compare sums.
- `var nonvar atom integer number`: what a value is.
- `write(X)`, `nl` a new line, `tab(N)` blanks.
- `true`, `fail`, `halt` (back to the shell).
- `!` the cut: from here on no other way for this rule.

`:- write(hello), nl.` in a program is done while it is read.

## Lists

```
10 app([], L, L).
20 app([X|A], B, [X|C]) :- app(A, B, C).
30 len([], 0).
40 len([_|T], N) :- len(T, M), N is M + 1.
app(A, B, [1, 2]).
```

It shows every way to split the list. The same rule joins two: `app([1], [2], X).`

## Every answer

```
all :- grandparent(ana, C), write(C), nl, fail.
all.
```

`fail` sends the search back for the next one, until there is none; the second `all` makes it end well.

## When it says no

- `?NO SUCH RULE: foo/1 IN 40`: nothing is called `foo` with 1 part.
- `?a variable without a value`: a sum with an unknown in it.
- `?out of memory`, `?too many choices`: often a rule that calls itself without an end. Put the case that ends it first.
- `?syntax`: a bracket, a comma or the full stop.

## Examples

`load"family`, `run`, then ask: `aunt(A, nika).` MAP colours six countries so that no two neighbours are alike.
