# RUN64 ALJABR64: reference manual

Everything ALJABR64 understands, each thing with a short example. Version 0.06. How it works inside is in [ALJABR64.md](../ALJABR64.md).

ALJABR64 does algebra: it calculates with letters as well as with numbers. It multiplies out `(x+1)^3`, finds the x in `x^2-5*x+6=0`, differentiates and integrates. Its numbers are exact: 1/3 stays 1/3, and 100! has all its 158 digits.

**Contents**

- [A first worksheet](#a-first-worksheet)
- [Starting and leaving](#starting-and-leaving)
- [The worksheet](#the-worksheet): [the screen](#the-screen), [the commands](#the-commands), [moving and removing](#moving-and-removing), [typing a line](#typing-a-line), [mouse and joystick](#mouse-and-joystick), [files](#the-worksheets-files), [messages](#the-worksheets-messages)
- [The prompt](#the-prompt): [commands](#commands-at-the-prompt), [keys](#keys-at-the-prompt), [the results before: % and #](#the-results-before--and-)
- [How things are written](#how-things-are-written): [numbers](#numbers), [names](#names), [signs](#signs), [lists](#lists), [equations](#equations), [what it tidies by itself](#what-it-tidies-by-itself)
- [Names for values, and functions of your own](#names-for-values-and-functions-of-your-own)
- [Algebra](#algebra): [expand](#expand), [factor](#factor), [simplify](#simplify), [cancel](#cancel), [subst](#subst), [solve](#solve)
- [Calculus](#calculus): [diff](#diff), [integrate](#integrate), [taylor](#taylor)
- [Dividing](#dividing): [quo and rem](#quo-and-rem), [gcd](#gcd)
- [Square roots, sin, exp and the others](#square-roots-sin-exp-and-the-others)
- [Smaller functions](#smaller-functions): [coeffs](#coeffs), [join](#join), [free, integer, number](#free-integer-number), [hold, distrib, rewrite, ratio](#hold-distrib-rewrite-ratio)
- [Rules](#rules): [a rule](#a-rule), [patterns](#patterns), [conditions](#conditions), [sets of rules](#sets-of-rules), [trace](#trace), [steps](#steps)
- [Files: use](#files-use)
- [Time and memory: time, gc](#time-and-memory-time-gc)
- [Error messages](#error-messages)
- [Limits](#limits), [the C64 and the C128](#the-c64-and-the-c128), [what it does not do](#what-it-does-not-do)
- [All the names](#all-the-names)

## A first worksheet

ALJABR64 starts with an empty worksheet: a list of expressions, and buttons below. One letter gives a command. Press these keys:

1. **A** (AUTHOR: write one), then type `(x-3)*(x+1)^2` and RETURN. It is there as `#1`.
2. **E** (EXPAND): multiplied out, as `#2`.
3. **D** (DIFF): its derivative, `#3`.
4. **V** (SOLVE): where that is 0, `#4`.

<!-- keys: worksheet -->
```aljabr
A (x-3)*(x+1)^2
E
D
V
```
```text
 #1   (x-3)*(x+1)^2
 #2   x^3-x^2-5*x-3        expand(#1)
 #3   3*x^2-2*x-5          diff(#2,x)
 #4   [x=5/3,x=-1]        solve(#3,x)
```

Each command works on the line that is highlighted, and its result becomes the new one. At the right is how it was made. Nothing is ever changed behind your back: each step is a new line, and you can go back to any of them with CRSR up.

C= + S saves the worksheet, Q with C= leaves. F3 goes to the [prompt](#the-prompt), where you type everything as text, and back.

**How to read the examples.** From here on, most examples are for the prompt. The first box is what you type, a line at a time, each with RETURN; the box under it is what comes back. Lines that answer nothing (a definition, a rule) leave nothing there.

```aljabr
1/3 + 1/6
expand((x+1)^3)
30!
```
```text
1/2
x^3+3*x^2+3*x+1
265252859812191058636308480000000
```

On the worksheet the same lines go after A.

## Starting and leaving

| From | How |
| --- | --- |
| Bench | choose ALJABR64, RETURN; or a file of it (`.ALJ`), which then opens on the worksheet |
| CLI or imon | `ALJABR`; with a file: `ALJABR CUBIC`; from another drive: `ALJABR CUBIC /D9` |
| BASIC | `LOAD"ALJABR.R64",8` and `RUN` |

| To leave | |
| --- | --- |
| on the worksheet | C= + Q, RUN/STOP, or a click on the box at the top left |
| at the prompt | `bye`, `exit` or `quit` |
| anywhere else | RUN/STOP + RESTORE on the worksheet |

If the worksheet has changes that are not saved, you are asked first.

## The worksheet

### The screen

- **The title**: the name of the file; a `*` after it when there is something to save.
- **The list**: an expression a line. One is highlighted. A long one is cut with `..`; highlighted, it is shown whole, over up to 17 rows.
- At the right: **how it was made**, when there is room. For the highlighted one it is always on the bottom line.
- Definitions (`f(x) := x^2`), rules and `use` lines stand in the list too, without a number.
- **The buttons**, and at the bottom the **status line** with the cells of memory that are free.

### The commands

| Key | Button | What it does | It is the same as |
| --- | --- | --- | --- |
| A | AUTHOR | type a new line | |
| S | SIMPLIFY | makes it simpler | `simplify(#1)` |
| E | EXPAND | multiplies it out | `expand(#1)` |
| F | FACTOR | splits it into factors | `factor(#1)` |
| V | SOLVE | solves it | `solve(#1,x)` |
| D | DIFF | the derivative | `diff(#1,x)` |
| I | INTEG | the integral | `integrate(#1,x)` |
| B | SUBST | puts a value in place of a letter | `subst(#1,x,value)` |
| F3 | F3 > | to the prompt | |
| F7 | | to the prompt, with its help | |

- SOLVE, DIFF, INTEG and SUBST need to know which letter you mean. When the expression has only one, it is taken. When it has several, `VARIABLE:` asks, with x already there if it is one of them: RETURN takes it, or DEL and type another.
- SUBST then asks for the `VALUE:`, a number or an expression.
- What each command can do is explained with its function, under [Algebra](#algebra) and [Calculus](#calculus).
- An expression can name others: after A, `#1+#2` adds two of them, and `#4=0` makes an equation of `#4`.

<!-- keys: worksheet -->
```aljabr
A x^2*y
B
RETURN
3
RETURN
```
```text
 #1   x^2*y
 #2   9*y               subst(#1,x,3)
```

(B asks `VARIABLE: x`: RETURN. Then `VALUE:`: 3, RETURN.)

The commands work on an expression. On a definition or a rule they say `NONE HIGHLIGHTED`.

### Moving and removing

| Key | What it does |
| --- | --- |
| CRSR up, down | the line before, after |
| C= + F3, C= + F5 | a page up, down |
| HOME or C= + F1 | the first line |
| SHIFT + HOME or C= + F7 | the last line |
| CRSR left, right | move the light from button to button |
| RETURN | presses the lit button. At the start AUTHOR is lit: then RETURN gives you a copy of the highlighted line to change |
| INST/DEL | removes the highlighted line |

- RETURN on a line does not change it: the changed copy is added at the end. To change it in its place, write `#2 := ...` after A.
- **Removing** a result leaves its number unused; the others keep theirs. What was made from it stays, and is saved as its value.
- Removing a definition or a rule from the list does not undo it: the function still works until C= + N or the end.

### Typing a line

On the status line, after A or when something is asked:

| Key | What it does |
| --- | --- |
| CRSR left, right, HOME | move in the line; HOME to its start |
| letters | are put in where the cursor is |
| INST/DEL | takes out the one before the cursor |
| RETURN | done |
| RUN/STOP or ← | never mind |

A line has up to 88 characters; a longer one than the screen moves sideways. If it has a mistake, the message stands there until you press a key; then your line is back to be corrected.

### Mouse and joystick

- **A mouse** (1351, port 1): click a line to highlight it, twice to get a copy to change. Click the buttons. The box at the top left leaves; the small arrows at the right, seen when there is more above or below, go a page.
- **A joystick** (port 2, or port 1 if no mouse is there): up and down are CRSR up and down, left and right move the light between the buttons, fire presses the lit one.

### The worksheet's files

| Key | Button | What it does |
| --- | --- | --- |
| C= + N | C=N NEW | an empty worksheet. Your names, functions and rules are forgotten too |
| C= + O | C=O OPEN | another worksheet in place of this one |
| C= + S | C=S SAVE | saves it; the name it has is offered |
| C= + Q or RUN/STOP | | leave |

- With changes not saved, NEW, OPEN and leaving ask `SAVE CHANGES?`: **Y** saves, **N** does not, RUN/STOP or ← goes back.
- `.ALJ` is put after a name without a dot. A name has up to 20 characters with it on the line; the disk keeps 16. `" * ? : , = @ $ /` cannot be in it.
- The drive is the one ALJABR64 was started from, or the one given with `/D9`.
- **The file is plain text**, a line for each entry, as you would type it. A text editor can write one:

```
; the biggest open box from a sheet 12 by 12
#1 := x*(12-2*x)^2
#2 := diff(#1,x)
#3 := solve(#2=0,x)
```

Opening it works it all out again. `;` begins a remark; remarks are not kept when you save from the worksheet.

### The worksheet's messages

| Message | Means |
| --- | --- |
| WORKING... | it is thinking; RUN/STOP + RESTORE stops it |
| NONE HIGHLIGHTED | no expression is highlighted: the list is empty, or it is a definition |
| NO VARIABLE IN IT | there is no letter to solve for, as in `7` |
| TOO LONG FOR A LINE | more than 88 characters |
| `#2` REMOVED | |
| A LONG ONE USES IT | not removed: another line was made from it and is too long to be saved by itself |
| SAVED | |
| NOT A FILE'S NAME | one of the signs above is in it |

The others are under [Error messages](#error-messages).

## The prompt

F3 takes you there. You type a line after `>`, RETURN, and the answer stands below. It works on the same list: what you do here is on the worksheet when you go back, and `#1` there is `#1` here.

Letters are small and capital, as in mathematics, and they differ: `a` is not `A`.

### Commands at the prompt

A command is the only word on its line. Small or capital letters are both right.

| Command | What it does |
| --- | --- |
| `help` | a short reminder |
| `list` | every line so far, as it would be saved |
| `sheet` | back to the worksheet (F3 does it too) |
| `bye`, `exit`, `quit` | leave. You are asked about changes that are not saved only if you made some on the worksheet |

```aljabr
f(x) := x^2
f(5)
%+1
list
```
```text
25
26
f(x) := x^2
#1 := f(5)
#2 := #1+1
```

Saving is done on the worksheet: F3, then C= + S.

### Keys at the prompt

| Key | What it does |
| --- | --- |
| F3, RUN/STOP | back to the worksheet, whatever is on the line |
| F7 | `help` |
| CRSR keys, RETURN | the whole screen can be used: go up to a line, change it, RETURN enters it again. An answer is valid input too |
| HOME | the cursor back to where you were typing |
| C= + HOME | the cursor to the top left of the screen |
| SHIFT + HOME | clears the screen |
| RUN/STOP + RESTORE | while it works: stops it (`BREAK`), your definitions are kept. At the prompt: to the worksheet |

### The results before: % and \#

| | |
| --- | --- |
| `%` | the last result |
| `#3` or `%3` | result number 3 |
| `#3 := x+1` | puts a result in the place of number 3 |

```aljabr
2+3
%*10
#1 - 1
#9
```
```text
5
50
4
?NO SUCH RESULT
```

Only results are counted, not definitions or errors. The list keeps 128 lines. When it is full, the worksheet says `?LIST FULL`; the prompt goes on, but what it answers is no longer kept.

## How things are written

### Numbers

Whole numbers and fractions, always exact. There are no decimals: 2.5 is written `5/2`.

```aljabr
6/4
2^100
(2/3)^-2
2.5
```
```text
3/2
1267650600228229401496703205376
9/4
?SYNTAX ERROR IN COLUMN 2
```

- A fraction is always in its lowest terms.
- The biggest number has 614 digits (`?NUMBER TOO BIG`).

### Names

A name has letters and digits and begins with a letter: `x`, `a1`, `Total`. Up to 31 characters. A name that has no value stands for itself: that is what makes it algebra.

Only the names in [the list at the end](#all-the-names) mean something to ALJABR64. `pi` and `e` do not: they are letters like the others.

### Signs

From the one that goes first to the last:

| Sign | Meaning | Example |
| --- | --- | --- |
| `( )` | first | `2*(3+4)` is 14 |
| `!` | factorial: 5! is 5·4·3·2·1 | `5!` is 120 |
| `^` | power; from the right | `2^3^2` is 2^9, 512 |
| `-` in front | minus | `-2^2` is -4 |
| `*` `/` | times, divided by | |
| `+` `-` | plus, minus | |
| `=` `<` `>` | equation; less, greater | |
| `:=` | gets the value | [below](#names-for-values-and-functions-of-your-own) |

- **The `*` must be written**: `2*x`, not `2x`; `x*(x+1)`, not `x(x+1)` (that is a function x).
- Spaces may stand anywhere between.
- `;` begins a remark, to the end of the line.

```aljabr
2^3^2
-2^2
2x
7 > 5    ; true or false, for numbers
a < 5
n!
```
```text
512
-4
?SYNTAX ERROR IN COLUMN 2
true
a<5
n!
```

A sign of two parts as `<=` does not exist. `=` between two numbers is not worked out: `2=2` stays `2=2`.

### Lists

Things in square brackets, with commas: `[1,2,x]`. Several answers come as a list. [join](#join) puts lists together. Arithmetic with lists is not done: `[1,2]+[1,2]` is `2*[1,2]`.

### Equations

`x^2=4` is an equation, a thing like any other: give it a name, [solve](#solve) it, take both sides' [derivative](#diff). Arithmetic does not go into its sides: `(x=3)+1` stays as it is.

### What it tidies by itself

Every answer is put in one fixed order, without being asked:

```aljabr
x+x+y
x*x^2
b+a
x+0*y-3+5
(x*y)^3/x
x/x
```
```text
2*x+y
x^3
a+b
x+2
x^2*y^3
1
```

- The highest power comes first, the number last.
- What it does **not** do by itself: multiply out brackets ([expand](#expand)), look for factors ([factor](#factor)), put fractions together ([cancel](#cancel)).
- `x/x` is 1 and `0*x` is 0, whatever x may be.

**An expression that comes back as it was** is its way to say "I cannot do more with that". It is still true. So does the name of a function that it does not know: `abs(-3)` is `abs(-3)`.

## Names for values, and functions of your own

```
name := expression
name(a, b, ...) := expression
```

```aljabr
x := 5
x^2+1
x := x
x^2+1
area(w,h) := w*h
area(3,4)
area(a,a+1)
```
```text
26
x^2+1
12
a*(a+1)
```

- `x := x` takes the value away again.
- **A name with a value is that value everywhere.** With `x := 5`, `diff(x^2,x)` is no longer about x. When an answer is strange, look if a letter still has a value.
- The value is worked out when you set it; a function's right side each time it is used.
- A function used with another number of things than it was defined with comes back as it was. It may have none: `g() := 5`.
- A function may use itself. Say where it ends with a [rule](#a-rule):

```aljabr
fact(n) := n*fact(n-1)
rule fact(0) -> 1
fact(5)
```
```text
120
```

- Some names belong to ALJABR64 (`?BUILT-IN FUNCTION`), others are functions of its library: define `expand` or `lin` and you replace what it uses itself. [The list](#all-the-names).

## Algebra

### expand

```
expand(e)
```

Multiplies out.

```aljabr
expand((x+1)*(x-2))
expand((a+b)^2)
expand((x+1)/(x-1))
```
```text
x^2-x-2
a^2+2*a*b+b^2
x/(x-1)+1/(x-1)
```

- It works on sums, products and whole powers. It does not go into a function (`sin((x+1)^2)`), a list or an equation.
- At normal speed `expand((x+1)^10)` takes some 2 seconds.

### factor

```
factor(e)
factor(e, x)
```

A whole number into its primes, a polynomial into its factors.

```aljabr
factor(360)
factor(x^2-5*x+6)
factor(6*x^2+5*x-6)
factor(x^3+x^2)
factor(x^2-2)
```
```text
2^3*3^2*5
(x-3)*(x-2)
(2*x+3)*(3*x-2)
x^2*(x+1)
x^2-2
```

- It finds the factors that come from whole numbers and fractions. `x^2-2` has only √2, so it stays. So does `x^4+4`, which has factors but no such roots.
- With more letters, name the one that counts: `factor(x*y+2*y,y)` is `y*(x+2)`. Only its powers are taken out.
- A number's divisors are tried up to about 65,000. What is left of a very large number may not be prime.

### simplify

```
simplify(e)
simplify(e, set)
```

Puts fractions together and shortens them, as [cancel](#cancel), and uses sin² + cos² = 1.

```aljabr
simplify((x^2-1)/(x-1))
simplify(sin(t)^2+cos(t)^2+1)
simplify((x+1)^2)
```
```text
x+1
2
(x+1)^2
```

With a second word it uses only that [set of rules](#sets-of-rules). `trig` is the one that is built in: `simplify(e,trig)`.

It is not clever: there is no general "simplest form". Try `expand`, `factor` and `cancel` too, and take what you like best.

### cancel

```
cancel(e)
```

One fraction out of several, and what is above and below the line alike goes.

```aljabr
cancel(1/x+1/(x+1))
cancel((x^2-1)/(x-1))
cancel((2*x+2)/(4*x+8))
```
```text
(2*x+1)/(x^2+x)
x+1
(x+1)/(2*x+4)
```

Of an equation, both sides.

### subst

```
subst(e, x, value)
```

The expression with something else in the place of x.

```aljabr
subst(x^2+x,x,3)
subst(x^2+x,x,a+1)
subst(x+y=10,y,2*x)
```
```text
12
a+(a+1)^2+1
3*x=10
```

- x may be a whole expression: `subst(x^2,x^2,y)` is `y`. But it must be there as such: in `x^4` there is no `x^2`.
- It does not look into functions of more than three things.

### solve

```
solve(equation, x)
solve(e, x)            the same as e=0
```

```aljabr
solve(3*x+4=10-x,x)
solve(x^2-5*x+6=0,x)
solve(x^2=2,x)
solve(a*x+b=c,x)
solve(x^2+1=0,x)
solve(x=x,x)
```
```text
x=3/2
[x=2,x=3]
[x=-sqrt(2),x=sqrt(2)]
x=-b/a+c/a
?NO REAL SOLUTION
x=x
```

- One answer comes alone, several as a list. `x=x` means: every x.
- It solves polynomials: the first and second degree always, higher ones as far as they have factors with fractions. What is left is shown as another `solve`:

```aljabr
solve(x^3-6*x^2+11*x-6=0,x)
solve((x-1)*(x^3-2)=0,x)
solve(sin(x)=x,x)
```
```text
[x=1,x=2,x=3]
[solve(x^3-2=0,x),x=1]
solve(sin(x)=x,x)
```

- Only real numbers: where a root of a number below 0 would be needed, there is no answer.
- With letters in it, it is taken that you do not divide by 0: `x=-b/a+c/a` is wrong for a = 0.
- x under a fraction's line or in a root is not solved: `solve(1/x=2,x)` comes back. Multiply it out yourself first.
- To put an answer to use: `subst(e,x,5/3)`.

## Calculus

Angles are in radians. `log` is the natural logarithm, `exp(x)` is e to the x.

### diff

```
diff(e, x)
diff(e, x, n)          n times
```

The derivative: how fast e changes with x.

```aljabr
diff(x^3-2*x,x)
diff(x*sin(x),x)
diff(sqrt(x),x)
diff(2^x,x)
diff(x^5,x,3)
diff(a*x^2,a)
```
```text
3*x^2-2
x*cos(x)+sin(x)
1/(2*sqrt(x))
2^x*log(2)
60*x^2
x^2
```

- It knows `+ - * / ^`, `sqrt`, `sin`, `cos`, `tan`, `exp`, `log`, one inside another. A function it does not know stays: `diff(g(x),x)`.
- All other letters are taken as fixed numbers.
- Of an equation, both sides.

### integrate

```
integrate(e, x)
integrate(e, x, a, b)
```

The integral: the function whose derivative e is; or, with two ends, the area from a to b.

```aljabr
integrate(x^2,x)
integrate(x*sin(x),x)
integrate(x*exp(x^2),x)
integrate(4-x^2,x,-2,2)
integrate(exp(x^2),x)
```
```text
x^3/3
-x*cos(x)+sin(x)
exp(x^2)/2
32/3
integrate(exp(x^2),x)
```

- What it can do: sums, powers, `exp`, `sin`, `cos`, `tan`, `log`, `a^x`, `sin(x)^2` and `cos(x)^2`; a function inside another when its derivative stands beside it, as `x*exp(x^2)`; a polynomial times one of these functions.
- What it cannot do comes back. So do integrals that need an arctangent, as `1/(x^2+1)`, or partial fractions, as `1/(x^2-1)`.
- No "+ c" is added.
- With two ends, it does not see whether the function is infinite between them: `integrate(1/x,x,-1,1)` gives an answer that means nothing.
- To check an answer, differentiate it: `diff(%,x)`.

### taylor

```
taylor(e, x, a, n)
```

The polynomial of degree n that is closest to e near x = a.

```aljabr
taylor(exp(x),x,0,4)
taylor(sin(x),x,0,5)
taylor(log(x),x,1,2)
```
```text
x^4/24+x^3/6+x^2/2+x+1
x^5/120-x^3/6+x
x-(x-1)^2/2-1
```

With a = 0 you get powers of x, else of `x-a`. With a function that [diff](#diff) does not know it comes back as it was: `taylor(f(x),x,0,2)`.

## Dividing

### quo and rem

```
quo(a, b)        rem(a, b)
quo(a, b, x)     rem(a, b, x)
```

The whole part of a divided by b, and what is left. For whole numbers and for polynomials.

```aljabr
quo(17,5)
rem(17,5)
rem(-7,2)
quo(x^3-1,x-1)
rem(x^3+2,x-1)
```
```text
3
2
-1
x^2+x+1
3
```

With several letters, x says which one counts: `quo(x^2-a^2,x-a,x)` is `a+x`. Without it, it is the first letter in a.

### gcd

```
gcd(a, b)
```

The greatest common divisor: the biggest thing both can be divided by.

```aljabr
gcd(12,18)
gcd(x^4-1,x^6-1)
gcd(x+1,x+2)
```
```text
6
x^2-1
1
```

Two at a time: for three, `gcd(gcd(12,18),24)`. Polynomials with several letters only when one divides the other.

## Square roots, sin, exp and the others

`sqrt(x)` is the square root, and the same as `x^(1/2)`. Of numbers, what can come out comes out:

```aljabr
sqrt(16)
sqrt(12)
sqrt(2/3)
1/sqrt(2)
sqrt(8)*sqrt(2)
sqrt(x)^2
sqrt(-4)
```
```text
4
2*sqrt(3)
sqrt(6)/3
sqrt(2)/2
4
x
sqrt(-4)
```

`sqrt(x^2)` stays: it would be x only for an x that is not below 0. Other roots are written as powers, `x^(1/3)`, and are not worked out: `8^(1/3)` stays.

`sin`, `cos`, `tan`, `exp` and `log` are known to `diff`, `integrate`, `taylor` and `simplify`. Their values are only worked out where they are simple:

```aljabr
sin(0)+cos(0)+exp(0)+log(1)
sin(1)
log(exp(x))
```
```text
2
sin(1)
log(exp(x))
```

## Smaller functions

### coeffs

`coeffs(e, x)`: the numbers in front of 1, x, x², ... as a list.

```aljabr
coeffs((x+1)^3,x)
coeffs(a*x^2+b*x+c,x)
coeffs(sin(x),x)
```
```text
[1,3,3,1]
[c,b,a]
coeffs(sin(x),x)
```

Up to x^127. `factor([c0,c1,...],x)` goes the other way and factors at once.

### join

`join(a, b, ...)`: one list out of several lists and single things.

```aljabr
join([1,2],a,[3])
```
```text
[1,2,a,3]
```

### free, integer, number

They answer `true` or `false`; made for the [conditions](#conditions) of rules.

| Function | True when |
| --- | --- |
| `free(e, x)` | there is no x in e |
| `integer(e)` | e is a whole number |
| `number(e)` | e is a number, whole or not |

```aljabr
free(a^2+b,x)
integer(1/2)
number(1/2)
```
```text
true
false
true
```

### hold, distrib, rewrite, ratio

The library's own tools. You may use them in rules.

| Function | Gives |
| --- | --- |
| `hold(f, a, b)` | `f(a,b)` without working f out |
| `distrib(a, b)` | each term of a times each term of b |
| `rewrite(e, set)` | e with a set of rules: what `simplify(e,set)` does |
| `ratio(a, b)` | a/b shortened; comes back when there is nothing to shorten |

```aljabr
hold(solve,x,y)
distrib(a+b,c+d)
ratio(x^2-1,x-1)
```
```text
solve(x,y)
a*c+a*d+b*c+b*d
x+1
```

## Rules

A rule says: wherever something looks like this, put that in its place. `diff`, `solve` and `integrate` are nothing but rules, and you can add your own.

### A rule

```
rule left -> right
rule left -> right if condition
```

Derivatives, in six rules:

```aljabr
rule d(?a+?b,?x) -> d(?a,?x)+d(?b,?x)
rule d(?a*?b,?x) -> d(?a,?x)*?b+?a*d(?b,?x)
rule d(?u^?n,?x) -> ?n*?u^(?n-1)*d(?u,?x) if free(?n,?x)
rule d(sin(?u),?x) -> cos(?u)*d(?u,?x)
rule d(?c,?x) -> 0 if free(?c,?x)
rule d(?x,?x) -> 1
d(x^3+2*x,x)
d(sin(x^2),x)
```
```text
3*x^2+2
2*x*cos(x^2)
```

- The left side must be a function, as `d(...)`. Such a rule is on from then on.
- The newest rule is tried first. So write the general rule first and the exceptions after it. Yours go before the library's.
- Rules go before a definition `f(x) := ...` of the same name.
- The result of a rule is worked out again, with all the rules.

### Patterns

| On the left | Fits |
| --- | --- |
| `?a` | anything |
| `?a` twice | the same thing in both places |
| `x`, `3` | only itself |
| `?f(?u)` | any function of one thing; `?f(?a,?b)` of two |
| `[?a,?b]` | a list of two |
| `?a+?b`, `?a*?b` | a sum, a product, in any order; the last one takes all the rest |
| `?u^?n` | a power |

```aljabr
rule swap([?a,?b]) -> [?b,?a]
swap([1,2])
rule same(?a,?a) -> true
same(x+1,1+x)
same(1,2)
```
```text
[2,1]
true
same(1,2)
```

### Conditions

After `if`; the rule is used when it gives `true`. Useful are `<`, `>`, [free, integer and number](#free-integer-number), and your own functions that answer `true`.

```aljabr
rule size(?n) -> small if ?n<10
rule size(?n) -> big if ?n>9
size(7)
size(100)
size(y)
```
```text
small
big
size(y)
```

`=` is true when both sides, worked out, are the same:

```aljabr
rule parity(?n) -> even if rem(?n,2)=0
rule parity(?n) -> odd if rem(?n,2)=1
parity(10)
parity(7)
```
```text
even
odd
```

There is no "and", "or" and "not", and only one condition. Write two rules instead.

### Sets of rules

```
rule set: left -> right
simplify(e, set)
use set
use none
```

Rules for sums, products and powers would be tried on everything. So they belong to a set with a name and are used when you ask for it.

```aljabr
rule logs: log(?a*?b) -> log(?a)+log(?b)
rule logs: log(?a^?n) -> ?n*log(?a)
simplify(log(x^2*y),logs)
rule s: a+b -> c
use s
a+b+d
use none
a+b+d
rule a+b -> c
```
```text
2*log(x)+log(y)
c+d
a+b+d
?RULE NEEDS A SET
```

- `use s` turns the set on for every line after it, `use none` turns all sets off. Up to 8 can be on.
- A rule on a sum also fits when there are more terms.
- `trig` is built in. You can add to it: `rule trig: tan(?a) -> sin(?a)/cos(?a)`; then `simplify(e)` uses it too.

### trace

`trace on` shows each rule as it is used, `trace off` stops that.

```aljabr
trace on
diff(x^2,x)
trace off
```
```text
  diff(x^2,x) -> 2*x^(2-1)*diff(x,x)
  diff(x,x) -> 1
2*x
```

### steps

`steps(n)`: how many rules one line may use, 1000 at the start, 16383 at most. It ends rules that go round and round.

```aljabr
rule g(?a) -> g(?a+1)
g(1)
steps(2000)
```
```text
?TOO MANY STEPS IN G
2000
```

A big `expand` or `integrate` may need more than 1000.

## Files: use

`use "NAME"` reads NAME.ALJ from the disk and does its lines as if you typed them. Good for rules and definitions of your own.

The file POWERS.ALJ:

<!-- file: POWERS -->
```aljabr
; sums of powers
p1(n) := n*(n+1)/2
p2(n) := n*(n+1)*(2*n+1)/6
p1(100)
```

Then:

```aljabr
use "powers"
p2(10)
```
```text
5050
385
```

- `.ALJ` is added when the name has no dot. The drive is the one ALJABR64 came from.
- An error ends it and names the line: `IN LINE 2`. What came before stays.
- A file may `use` another, 3 deep (`?TOO MANY USE` beyond that).
- In a file, `#1` is the first result of that file, not of your list. So a worksheet's file works too.
- Lines have up to 88 characters.
- Do not mix up `use "logs"`, a file, and `use logs`, a [set](#sets-of-rules).

**On the disk**, in the folder ALJABR: FRACTIONS, FACTORIAL, PASCAL (Pascal's triangle), ALGEBRA, FACTOR, SOLVE, CALCULUS, AREA (integrals), DERIV (derivatives by your own rules), OPENBOX (a worksheet: the biggest box from a sheet of card). LIB.ALJ is the text of the library: all of `expand`, `diff`, `solve` and `integrate`. It is built in already; you need not load it.

## Time and memory: time, gc

| | |
| --- | --- |
| `time(e)` | works e out and answers how long it took, in sixtieths of a second (16383 at most) |
| `gc()` | tidies the memory and answers how many cells are free |

Memory is counted in cells of 4 bytes; about 1,000 are free at the start. Every result stays in the list and holds some of them. When it gets tight: remove lines on the worksheet, or begin a new one. The worksheet shows the cells on its bottom line.

## Error messages

`IN COLUMN 5` says where in the line it stopped understanding. `BREAK` is RUN/STOP + RESTORE.

```aljabr
1+*2
(1+2
f(x+1) := 2
factor(x) := 1
1/(2-2)
```
```text
?SYNTAX ERROR IN COLUMN 3
?SYNTAX ERROR IN COLUMN 5
?SYNTAX ERROR
?BUILT-IN FUNCTION
?DIVISION BY ZERO
```

| Message | Means |
| --- | --- |
| ?SYNTAX ERROR | a typing mistake: a missing `*` or bracket, a decimal point; a name over 31 characters. Without a column: the left side of `:=` or of a rule cannot be that |
| ?DIVISION BY ZERO | |
| ?NO REAL SOLUTION | `solve`: there is none among the real numbers |
| ?NO SUCH RESULT | no `#n` of that number, or it was removed |
| ?NUMBER TOO BIG | more than 614 digits |
| ?BUILT-IN FUNCTION | that name cannot be defined |
| ?RULE NEEDS A SET | a rule on `+`, `*` or `^`: see [sets](#sets-of-rules) |
| ?TOO MANY STEPS IN ... | a rule goes round and round, or the line is a big one: see [steps](#steps) |
| ?OUT OF MEMORY | no cells left; or brackets inside brackets too deep (see [Limits](#limits)) |
| ?LIST FULL | 128 lines on the worksheet |
| ?TOO MANY USE | a file that uses a file that uses a file that uses a fourth |
| ?TOO LONG FOR A LINE | |
| IN LINE 3 | the line of the file where it happened |
| ?FILE NOT FOUND and the like | the drive's own words |
| ?DEVICE NOT PRESENT | there is no such drive |

After an error nothing is lost: names, functions and the list are as before.

## Limits

| | |
| --- | --- |
| a number | 614 digits: 200! fits, 300! does not |
| a name | 31 characters |
| a line | 88 characters on the worksheet and in files; at the prompt two rows of the screen |
| lines in the list | 128 |
| brackets inside brackets | 16 |
| functions inside functions | 11 |
| terms in a sum, factors in a product | 255 |
| the degree for `coeffs`, `factor`, `solve` | 127 |
| sets of rules on at once | 8 |
| `use` inside `use` | 3 |
| memory | 2,112 cells, about 1,000 of them free |

## The C64 and the C128

There is no ALJABR64 for the C128's own mode: on a C128, use it in C64 mode. A faster machine (an Ultimate 64) makes it faster by as much. It does not use an REU.

## What it does not do

- Decimals, and approximate values of `sqrt(2)` or `sin(1)`; pi and e as numbers; complex numbers.
- `if ... then ... else`, loops, texts: use rules and functions that call themselves.
- Taking a list apart other than by [patterns](#patterns); matrices and vectors.
- Solving several equations together, and inequalities; limits; integrals with an arctangent, partial fractions.
- `and`, `or`, `not`, `<=`, `>=`.
- Plots, and formulas drawn with raised powers and fraction lines.

## All the names

**Built in**, cannot be defined: `coeffs` `distrib` `factor` `free` `gc` `gcd` `hold` `integer` `join` `number` `quo` `ratio` `rem` `rewrite` `sols` `sqrt` `steps` `time`, and the signs. (`sols` is `solve`'s own: it turns a list of answers into what you see.)

**Words of the language** at the start of a line: `rule` `use` `trace`; in a rule `if`; after `trace` `on` `off`; after `use` `none`. As the only word on a line: `help` `list` `sheet` `bye` `exit` `quit`.

**The library's functions**, which you use: `expand` `subst` `simplify` `cancel` `diff` `solve` `integrate` `taylor`; with rules for a few values: `sin` `cos` `tan` `exp` `log`; the set `trig`.

**The library's helpers**. Better not to use these names for functions of your own, or the functions above may go wrong: `byp` `cn2` `cnr` `expow` `expw` `fr` `frp` `frs` `frt` `inn` `itd` `itg` `itx` `lin` `prm` `slp` `slq` `slr` `slv` `tt` `ty`. As simple letters, as in `ty+1`, they are free.
