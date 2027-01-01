# RUN64 PROLOG: reference manual

Everything run64's PROLOG understands, each thing with a short example. Version 0.02 (C64). To learn by doing, begin with the [short manual](../../../languages/prolog/manual.md) that is also on the disk; how it works inside, and what is planned, is in [PROLOG.md](../PROLOG.md) and its [README](../../../languages/prolog/README.md).

PROLOG (PROgrammation en LOGique, 1972) is told what is true, not what to do. You give it facts and rules; you ask, and it looks for the answers. This one is a small Edinburgh PROLOG, the kind most books use.

**Contents**

- [A first program](#a-first-program), [how to read the examples](#how-to-read-the-examples)
- [How a program is written](#how-a-program-is-written): [facts](#facts), [rules](#rules), [questions](#questions), [things done while reading](#things-done-while-reading), [remarks](#remarks)
- [Kinds of values](#kinds-of-values): [names](#names), [numbers](#numbers), [variables](#variables), [terms](#terms), [lists](#lists), [text](#text)
- [How answers are found](#how-answers-are-found): [matching](#matching), [going back](#going-back), [the cut](#the-cut)
- [What is built in](#what-is-built-in): [matching and comparing](#matching-and-comparing-values), [sums](#sums), [comparing numbers](#comparing-numbers), [what a value is](#what-a-value-is), [writing](#writing), [control](#control)
- [Signs between and before values](#signs-between-and-before-values)
- [Rules worth having](#rules-worth-having): lists, counting, all the answers
- [Commands and keys](#commands-and-keys)
- [Messages](#messages)
- [Limits](#limits), [what bigger PROLOGs have more](#what-bigger-prologs-have-more)

## A first program

Start PROLOG (from Bench, or `PROLOG` in CLI or imon) and type:

```
10 parent(ana, eva).
20 parent(eva, tine).
30 parent(eva, lea).
40 grandparent(X, Z) :-
50   parent(X, Y), parent(Y, Z).
grandparent(ana, Who).
```

The lines with numbers are the program: ana is a parent of eva, and so on; X is a grandparent of Z if X is a parent of some Y, and that Y a parent of Z. The last line has no number, so it is a question: of whom is ana a grandparent? PROLOG answers

```
Who = tine
```

and waits, since there may be more. Press `;` for the next answer:

```
Who = tine ;
Who = lea.
```

The numbers belong to the [editor](EDITOR.md) and are not part of the program. There is no need to type `run` before asking: a changed program is read again by itself.

PROLOG uses small and capital letters, and they matter: **`ana` is a name, `Who` a variable.** So SHIFT makes a variable.

## How to read the examples

From here on, the first box shows a program without the editor's numbers, as it is in a file. A line that begins with `?-` is a question, typed afterwards, without a number. (You may type the `?-` or leave it out.) The second box has the answers, in order; after each that waited, `;` was pressed.

```prolog
likes(ana, music).
likes(eva, chess).
likes(eva, music).
?- likes(eva, What).
?- likes(ana, chess).
```
```text
What = chess ;
What = music.
no.
```

## How a program is written

- A program is a row of **clauses**: facts and rules. Each ends with a **full stop**, and after it a space or the line's end.
- A clause may go on over several lines, and a line may hold several clauses. Spaces may stand anywhere between the parts, but not between a name and its `(`.
- All clauses with the same name and the same number of parts belong together, and are tried from the top. They need not stand side by side.
- `likes/2` is how one writes "likes, with 2 parts". `likes/1` would be something else.

### Facts

A name and its parts: `likes(ana, music).` Or a name alone: `raining.`

What the parts mean, and their order, is up to you. Keep the order the same everywhere.

### Rules

```
head :- goal, goal, ... .
```

The head is true **if** all the goals are. `:-` is read "if", the comma "and".

```prolog
age(ana, 70).
age(eva, 41).
age(tine, 12).
adult(X) :- age(X, A), A >= 18.
older(X, Y) :- age(X, A), age(Y, B), A > B.
?- adult(tine).
?- older(ana, Who).
```
```text
no.
Who = eva ;
Who = tine.
```

For "or", write two rules with the same head:

```prolog
pet(X) :- cat(X).
pet(X) :- dog(X).
cat(tom).
dog(rex).
?- pet(P).
```
```text
P = tom ;
P = rex.
```

### Questions

A line without a number: one goal or several, and a full stop. It must fit on one line; two questions may stand on it.

| PROLOG says | Means |
| --- | --- |
| `X = tom.` | with this value it is true, and there is no other answer |
| `X = tom` and waits | with this value; there may be more. `;` or SPACE: look for the next. RETURN: enough |
| `yes.` | it is true, and there was no variable to show |
| `no.` | nothing fits, or nothing more |

- After `;` there may be a `no.`: PROLOG had to look to know that there is no more.
- Any other key than `;` or SPACE ends the question too, and begins the next line.
- A variable that begins with `_` is not shown.
- A line that begins with a digit always goes into the program: to ask `1 < X`, write `X > 1`, or `true, 1 < X`.

### Things done while reading

A clause that is only `:- goals.` is done at once, when PROLOG comes to it while reading the program. If it fails, PROLOG says so and goes on: `NO: IN 40`.

`run` reads the program, then asks `main`, if the program has a `main` without parts.

```prolog
:- write('reading'), nl.
colour(red).
:- colour(blue).
main :- colour(X), write(X), nl.
run
```
```text
reading
NO: IN 30
red
yes.
```

The program is read again after each change, and these lines are done again too.

### Remarks

Anything after `%`, to the end of the line.

```prolog
% the whole line
p(1). % or what follows
?- p(X). % here too
```
```text
X = 1.
```

## Kinds of values

### Names

A thing of its own, standing for whatever you like (PROLOG books say "atom").

| Written | Examples |
| --- | --- |
| a small letter, then letters, digits and `_` | `ana`, `novo_mesto`, `x2` |
| anything in single quotes; a quote in it twice | `'New York'`, `'it''s'`, `'Ana'` |
| signs: one or more of `+ - * / \ ^ < > = ~ : . ? @ # & $` | `+`, `=<`, `-->` |
| the empty list, and two alone | `[]`, `!`, `;` |

`'ana'` and `ana` are the same. When shown, a name has no quotes. `_` is C= and @, or the arrow left of the 1; `\` is the pound key; `|` is SHIFT and `-`.

### Numbers

Whole ones, from -32768 to 32767. Beyond that `?NUMBER TOO BIG`, never a wrong result. There are no numbers with a point.

### Variables

A capital letter or `_`, then letters, digits and `_`: `X`, `Who`, `_Rest`.

- A variable stands for one value, which is found by matching. Once it has one it keeps it: there is no changing it, as in other languages, only [going back](#going-back).
- It means the same throughout its clause, and has nothing to do with an `X` in another.
- `_` alone is "anything, never mind what", a new one each time.
- When a program is read, `ONLY ONCE: Cuont IN 40` warns of a variable that stands in one place only: often a typing mistake. If not, write `_` or begin it with `_`.
- A variable without a value is shown as `_` and a number, such as `_26374`.

### Terms

A name with parts in brackets, 1 to 31 of them: `date(24, december)`, `book(title(emma), author(austen))`. A term does nothing; it keeps things together.

```prolog
born(ana, date(3, may, 1950)).
born(eva, date(24, december, 1979)).
?- born(Who, date(_, december, _)).
?- born(ana, date(D, M, _)).
```
```text
Who = eva.
D = 3,
M = may.
```

### Lists

Values in a row, in square brackets: `[a, b, c]`, `[]` the empty one. `[First|Rest]` takes one apart: its first element and the list of the others; `[A, B|Rest]` the first two.

```prolog
?- [H|T] = [red, green, blue].
?- [A, B|R] = [1, 2].
?- L = [a|[b, c]].
?- [H|T] = [].
```
```text
H = red,
T = [green,blue].
A = 1,
B = 2,
R = [].
L = [a,b,c].
no.
```

The elements can be anything, lists too. There is no "third element": one goes along a list from the front, with a [rule](#rules-worth-having).

### Text

`"abc"` in double quotes is the list of its letters' codes, as the C64 has them (PETSCII): small `a` is 65, capital `A` 193. To show a text, use a name in single quotes.

```prolog
?- X = "abc".
?- write('Hello there'), nl.
```
```text
X = [65,66,67].
Hello there
yes.
```

## How answers are found

### Matching

`=`, and every call of a rule, makes two values the same, if it can:

- a name or a number matches only itself;
- a variable without a value matches anything, and then has that value;
- terms match when name and number of parts are the same, and each part matches. Lists likewise.

```prolog
?- date(D, may) = date(3, M).
?- f(X, X) = f(1, 2).
?- X = 2 + 3.
```
```text
D = 3,
M = may.
no.
X = 2+3.
```

The last one shows that `=` does not work out sums. That is what [`is`](#sums) does.

Nothing checks whether a variable would be inside its own value: `X = f(X)` is accepted, and shown up to a depth, then `...`.

### Going back

PROLOG does the goals from the left, and tries the clauses from the top. When a goal fails, it goes back to the last place where another clause could fit, takes back the values given since then, and tries on from there.

```prolog
p(1).
p(2).
p(3).
pair(X, Y) :- p(X), p(Y), X < Y.
?- pair(X, Y).
```
```text
X = 1,
Y = 2 ;
X = 1,
Y = 3 ;
X = 2,
Y = 3 ;
no.
```

What was written stays on the screen; only values are taken back. Clauses whose first part cannot match are passed over at once, so put the part that tells them apart first.

### The cut

`!` is always true, and means: **this is the one**. The other clauses of this rule are no longer tried, nor other ways for the goals before the `!`.

```prolog
p(1).
p(2).
first(X) :- p(X), !.
max(X, Y, X) :- X >= Y, !.
max(_, Y, Y).
?- first(X).
?- max(7, 4, M).
?- p(X), !.
```
```text
X = 1.
M = 7.
X = 1.
```

"Not" is made of `!` and `fail`: if it is true, fail for good; otherwise all right.

```prolog
bird(tweety).
bird(pingu).
penguin(pingu).
flies(X) :- penguin(X), !, fail.
flies(X) :- bird(X).
?- flies(tweety).
?- flies(pingu).
```
```text
yes.
no.
```

## What is built in

All of it is here. A program cannot have rules of its own with these names and numbers of parts (`?BUILT IN: write/1`).

### Matching and comparing values

| Goal | True when |
| --- | --- |
| `X = Y` | they match; the variables get their values |
| `X \= Y` | they cannot match |
| `X == Y` | they are the same already; no variable gets a value |
| `X \== Y` | they are not the same |

```prolog
?- a \= b.
?- X = 1, X == 1.
?- X == 1.
?- f(X) \= f(2).
```
```text
yes.
X = 1.
no.
no.
```

Use `\=` only when both sides have values: as long as one is open they could still match, and it says no.

### Sums

`X is SUM` works out the sum on the right, and matches the result with the left.

| Sign | Meaning | Example |
| --- | --- | --- |
| `+` `-` `*` | plus, minus, times | `X is 2 + 3 * 4` is 14 |
| `//` `/` | divided by, cut: both the same | `7 // 2` is 3, `-7 // 2` is -3 |
| `mod` | what is left; it has the sign of what one divides by | `7 mod 2` is 1, `-7 mod 2` is 1, `7 mod -2` is -1 |
| `-` `+` | before a value | `-(3 + 4)` is -7 |

```prolog
?- X is 2 + 3 * 4.
?- A = 17, B is A // 5, C is A mod 5.
?- X is -7 // 2, Y is -7 mod 2.
?- 5 is 2 + 3.
```
```text
X = 14.
A = 17,
B = 3,
C = 2.
X = -3,
Y = 1.
yes.
```

- Every variable on the right must have a value (`?A VARIABLE WITHOUT A VALUE`).
- `X is X + 1` is never true: take a new variable, `Y is X + 1`.
- These are all: `^`, `abs`, `max` and others are `?NOT A SUM: ^/2`.

### Comparing numbers

Both sides are worked out first.

| Goal | True when |
| --- | --- |
| `A =:= B` | equal |
| `A =\= B` | not equal |
| `A < B`, `A > B` | less, greater |
| `A =< B`, `A >= B` | less or equal (mind the order of the signs), greater or equal |

```prolog
?- true, 2 + 2 =:= 4.
?- true, 3 * 3 < 10.
?- true, 5 =< 4.
```
```text
yes.
yes.
no.
```

### What a value is

| Goal | True when X is |
| --- | --- |
| `var(X)` | a variable without a value |
| `nonvar(X)` | anything else |
| `atom(X)` | a name, `[]` too |
| `integer(X)`, `number(X)` | a number |

```prolog
what(X) :- var(X), !, write(nothing), nl.
what(X) :- atom(X), !, write(name), nl.
what(X) :- integer(X), !, write(number), nl.
what(_) :- write('list or term'), nl.
?- what(ana).
?- what(12).
?- what([a, b]).
?- what(_).
```
```text
name
yes.
number
yes.
list or term
yes.
nothing
yes.
```

### Writing

| Goal | Does |
| --- | --- |
| `write(X)` | shows X |
| `nl` | a new line |
| `tab(N)` | N spaces; N may be a sum. Nothing when it is below 0 or above 255 |

```prolog
show(Name, N) :- write(Name), write(': '), tab(N), write('*'), nl.
?- show(ana, 3), show(eva, 1 + 4).
```
```text
ana:    *
eva:      *
yes.
```

Sums and signs are shown as one would write them: `2+3*4`, `1-(2-3)`. Lists have no spaces: `[a,b]`.

### Control

| Goal | Does |
| --- | --- |
| `true` | nothing; is always true |
| `fail`, `false` | is never true: go back |
| `!` | [the cut](#the-cut) |
| `halt` | leaves PROLOG. Save first: it does not ask |

There is nothing to read from the keyboard or the disk while a program runs.

## Signs between and before values

Some names can stand between two values or before one: `2 + 3` is the term `+(2, 3)`. The table says which go first: the lower the number, the tighter. Brackets change it.

| Strength | Signs | In a row |
| --- | --- | --- |
| 2 | `^` between; `-` and `+` before a value | `2^3^4` is `2^(3^4)` |
| 4 | `*` `/` `//` `mod` | from the left |
| 5 | `+` `-` | from the left: `8-3-2` is 3 |
| 7 | `=` `\=` `==` `\==` `is` `=:=` `=\=` `<` `>` `=<` `>=` `=..` | not: `1 < X < 3` is `?SYNTAX` |
| 9 | `\+` before a goal | |
| 11 | `,` | |
| 12 | `->` | |
| 13 | `;` | |
| 14 | `:-` `-->` between; `:-` `?-` before | not |

`^`, `=..`, `\+`, `->`, `;` and `-->` can be read and shown, and be parts of a term, but **do nothing yet**: as a goal they are `?NO SUCH RULE: ;/2`. You cannot make new signs.

- `-5` without a space is a number; `- 5` is the sign before 5, which a sum works out all the same.
- A full stop right behind a sign would belong to it: write `X = + .` with a space.

## Rules worth having

These are in most PROLOGs, but not built in here. Type those you need; the names and the order of the parts are the usual ones.

**Lists.** Nearly every rule about lists has two clauses: one for the empty list, or for the element found, and one for the first element and the rest.

```prolog
member(X, [X|_]).
member(X, [_|T]) :- member(X, T).
append([], L, L).
append([X|A], B, [X|C]) :- append(A, B, C).
length([], 0).
length([_|T], N) :- length(T, M), N is M + 1.
reverse(L, R) :- rev(L, [], R).
rev([], R, R).
rev([X|T], A, R) :- rev(T, [X|A], R).
?- member(X, [red, green]).
?- append([1, 2], [3], L).
?- length([a, b, c], N).
?- reverse([1, 2, 3], R).
```
```text
X = red ;
X = green ;
no.
L = [1,2,3].
N = 3.
R = [3,2,1].
```

The same rule answers other questions too. Which two lists make `[1, 2]`?

```prolog
append([], L, L).
append([X|A], B, [X|C]) :- append(A, B, C).
?- append(A, B, [1, 2]).
```
```text
A = [],
B = [1,2] ;
A = [1],
B = [2] ;
A = [1,2],
B = [] ;
no.
```

**Adding up, and the biggest:**

```prolog
sum([], 0).
sum([X|T], S) :- sum(T, R), S is R + X.
biggest([X], X).
biggest([X|T], X) :- biggest(T, Y), X >= Y, !.
biggest([_|T], Y) :- biggest(T, Y).
?- sum([3, 4, 5], S).
?- biggest([3, 9, 2], B), !.
```
```text
S = 12.
B = 9.
```

**Counting.** There is no loop: a rule calls itself with the next number. Put the clause that ends it first, with a `!`.

```prolog
count(N, N) :- !, write(N), nl.
count(A, N) :- write(A), tab(1), B is A + 1, count(B, N).
?- count(1, 5).
```
```text
1 2 3 4 5
yes.
```

When the call is the last goal of the last clause, as here, it can go on as long as you like. When goals follow it, as in `length`, each call waits, and some hundreds to a thousand fit.

**Every answer, without pressing `;`.** `fail` sends PROLOG back for the next one; the second clause makes it end well.

```prolog
parent(ana, eva).
parent(ana, tine).
parent(eva, lea).
all :- parent(P, C), write(P), write(' - '), write(C), nl, fail.
all.
?- all.
```
```text
ana - eva
ana - tine
eva - lea
yes.
```

**A puzzle.** Three countries in a ring, two neighbours never alike: say what colours there are, and what must differ.

```prolog
colour(red).
colour(green).
colour(blue).
map(A, B, C) :- colour(A), colour(B), A \= B,
  colour(C), A \= C, B \= C.
?- map(red, B, C).
```
```text
B = green,
C = blue ;
B = blue,
C = green ;
no.
```

Test as early as you can, as `A \= B` here before C is chosen: then PROLOG does not try what cannot be.

## Commands and keys

They are the languages' [editor](EDITOR.md)'s, in small letters or capitals: `list`, `new`, `renum`, `load"f"`, `save"f"`, `dir`, `drive 9`, `help`, `exit`. Programs are `.PL` files. Different here:

- `run` reads the program and asks `main`. It is not needed before a question.
- `run"p"` runs a program from the disk, which another language made, and comes back.
- **There is no `make`**: a PROLOG program needs PROLOG. So F6 is `save"` instead. From the shell, `PROLOG FAMILY /R` loads FAMILY.PL and runs it; from Bench, RETURN on the file does.
- A command word followed by something that does not belong to it is a question: `new(X).` asks for your rule `new`. A command has no full stop.
- **RUN/STOP stops a search**: `?STOPPED IN 20`. If that does not help, RUN/STOP + RESTORE. The program is kept.

```prolog
p(1).
p(2).
list
save"test"
save
```
```text
10 p(1).
20 p(2).

saving "test.pl" on 8
```

(`save` alone saves under the same name again, and says so.) On the disk: `load"family`, `run`, then ask `aunt(A, nika).` or `ancestor(A, zoja).`; and `load"map`, six countries in four colours.

## Messages

About the program or the question. The line named is where the clause begins; a question has none.

| Message | Means |
| --- | --- |
| `?SYNTAX` | a bracket, a comma or the full stop is missing or too many. When a full stop is missing, the line named is often the next one |
| `?NO END OF TEXT` | a quote without its second one |
| `?NO SUCH RULE: foo/1 IN 40` | nothing in the program is called foo with 1 part: a typing mistake, or the number of parts |
| `?BUILT IN: write/1` | a rule of yours has the name of a built-in one |
| `?NOT A GOAL` | a number where something true or false should be |
| `?A VARIABLE AS A GOAL: NOT YET` | `p(X) :- X.` is not possible here |
| `?A VARIABLE WITHOUT A VALUE` | in a sum |
| `?NOT A NUMBER` | a name or a list in a sum |
| `?NOT A SUM: foo/1` | a sign or function that sums do not know |
| `?NUMBER TOO BIG` | beyond -32768 to 32767 |
| `?DIVISION BY ZERO` | |
| `?NAME TOO LONG`, `?TOO MANY VARIABLES`, `?TERM TOO BIG` | see [Limits](#limits) |
| `?TOO MANY CHOICES`, `?OUT OF MEMORY` | often a rule that calls itself without an end: put the clause that ends it first. Or the program is too big |
| `?STOPPED` | RUN/STOP |
| `ONLY ONCE: X IN 40` | a warning: [variables](#variables) |
| `NO: IN 40` | a `:- goals.` line of the program failed |

```prolog
p(X) :- q(X).
?- p(1).
?- X is Y + 1.
?- X is 30000 + 30000.
?- X = [1, 2.
```
```text
?NO SUCH RULE: q/1 IN 10
?A VARIABLE WITHOUT A VALUE
?NUMBER TOO BIG
?SYNTAX
```

A mistake in the program stops its reading, and is told again at every question until it is corrected.

## Limits

| | |
| --- | --- |
| memory for the source, what is made of it, and the search | about 22,400 bytes; the first screen tells |
| a line in the editor, with its number; a question | 80 characters |
| a name | 60 letters |
| parts of a term; variables in a clause | 31 (more parts: `?TERM TOO BIG`) |
| variables' names in a clause, together | about 250 letters |
| values inside each other | about 26 deep, brackets too |
| elements typed in one list | no limit but the lines |
| numbers | -32768 to 32767 |

A quarter of the memory left after the program is for going back, the rest for values. What is no longer needed is cleared up by itself. About 250 calls are done in a second on a C64.

There is no PROLOG for the C128's own mode; it runs in the C128's C64 mode.

## What bigger PROLOGs have more

Not here: `;` (or), `->`, `\+` and `not`, `call` and a variable as a goal, `repeat`, `once`, `between`, `forall`; `assert` and `retract` (a program that changes itself); `findall`, `bagof`, `setof`; `functor`, `arg`, `=..`, `copy_term`, `compound`, `compare`, `@<`; `append`, `member`, `length`, `sort` and the other rules for lists ([write your own](#rules-worth-having)); `atom_codes` and its kin; `read`, `get_char`, `writeq`, `print`, `format`; `consult`, `see` and `tell`; `listing` (use `list`), `trace`; `-->` grammar rules; `op`; `catch`; numbers with a point, `0'a`, `{ }`, `/* */` remarks, modules. Nothing for the C64's screen, colours, sound and joystick yet.

Some of these are planned: [PROLOG.md](../PROLOG.md#in-order).
