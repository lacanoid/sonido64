# CALC: an RPN calculator

CALC (`CALC.R64`, on the .d81) is a calculator in the way of the classic RPN pocket calculators, the scientific ones and the programmer's one (the user, 2026-12-12: "we of course need a calculator. HP 11C to HP 16C alike, RPN, with full functionality of said models"). Its own name and look: the functions and the RPN way of working are what it follows, not a copy of a faceplate.

It is built in four steps; **CALC 0.01 is step 1, the RPN core**. What comes next is at the end.

## The screen

```
o CALC  V0.01 ==========================@   the title bar
 DEG  FIX 4                  f              the header: the modes, f or g
 LAST X                        3.0000       LAST X
 T                             0.0000       the stack: T Z Y
 Z                             0.0000
 Y                             2.0000
 X                             5.0000       X, two rows high
                                            
              FIX SCI ENG                   f's functions above a key
         ...  CHS N 7   8   9   /           the keys: the face, its C64 key
              EEX E 4   5   6   *
         R^       CLx LSTx
         Rv V x<>y X <- <- ENT  1   2   3   -
         CLRG                               g's functions below
 f   g   STO M RCL R      0   .       +
 F1 f  F3 g  RETURN ENTER  DEL <- CLx       the keys' lines
 C=N NEW  C=Q QUIT  STOP CANCELS
 STO _                                      the status line: what is asked
```

- **The keypad**: four rows of ten keys. Each key: its face (light grey), the C64 key that is it (yellow, where it is not the face's own character), f's function above it (green), g's below (cyan). A click on a key presses it; a click on its f or g label presses f or g and the key. In 0.01 the keys of later steps are not drawn.
- **The stack**: T, Z, Y on a row each, X large, LAST X above them.
- **The status line**: what is being typed after STO or RCL (`STO+ ._`), messages.

## Keys

| C64 key | does |
| --- | --- |
| 0-9, `.` | digits, the point |
| E | EEX: the exponent (typed with no number: 1 E ...) |
| N | CHS: the sign; while the exponent is typed, the exponent's sign |
| RETURN | ENTER |
| `+` `-` `*` `/` | Y + X, Y - X, Y * X, Y / X |
| ← (back arrow), DEL | while typing: the last character out (all of them out: X is 0, as CLx); else CLx |
| V | R↓ (roll down) |
| X | x⇄y |
| M | STO n: X into register n |
| R | RCL n: register n into X |
| F1 | f (again: f off) |
| F3 | g |
| f 7, f 8, f 9 | FIX n, SCI n, ENG n (n a digit) |
| f V | R↑ (roll up) |
| f ← | CLx |
| f RETURN | LAST X |
| g V | CLRG: the registers cleared |
| RUN/STOP | lets go of f, g, an argument half typed |
| C= + N | everything new (the stack, the registers, the modes) |
| C= + Q, the close box | quit |
| C= + B, C= + @, the @ | the feedback line (development builds) |

After STO or RCL: a digit (R0-R9), `.` and a digit (R.0-R.9), `I` (the index register I), or first `+ - * /` for register arithmetic: `STO + 1` adds X to R1, `STO - 1` takes X from it (R1 - X), `STO * .3`, `STO / 2`; `RCL + 1` is X + R1 (X - R1 ...), LAST X set. The 21 registers: R0-R9, R.0-R.9, I.

## How it works: RPN

Two numbers are put on the stack and the operation is pressed: `2 ENTER 3 +` gives 5. The rules (the classic ones):

- **ENTER** copies X into Y (Z into T ...) and turns the stack lift off: the next number typed replaces X.
- **CLx** (and ← when not typing) makes X 0, and turns the lift off too.
- Every other operation turns the lift on: a number typed after it pushes the stack (X into Y) first.
- An operation of two numbers (Y and X) leaves its result in X and the stack drops (Z into Y, T into Z; T stays, so a constant in T is used again and again).
- **LAST X** keeps X as it was before the last operation; f RETURN brings it back.
- R↓, R↑, x⇄y move the stack round.

## The display

- **FIX n** (0-9): n decimals, thousands with commas (`12,345.0000`). A number too large (10 digits and more) or too small to show is shown in SCI.
- **SCI n**: d.ddd E-nn, n + 1 digits.
- **ENG n**: as SCI, the exponent a multiple of 3 (`12.3E03`).
- While a number is typed it is shown as typed (`1.5E03`).
- Digits: BASIC's floating point keeps 9 significant digits (the models had 10), and numbers up to about 1.7E38 (theirs to 9.99E99). A result out of range, a division by 0: **ERROR 0**; the stack is left as it was; the next key clears the message.

## Inside

- Floating point is BASIC's, in its ROM, which stays in all the time: `FADD`, `FSUB`, `FMULT`, `FDIV`, `MOVFM`, `MOVMF`, `FIN` (a typed number), `FOUT` (the digits shown), named in `common/rom.inc` (c64ref's names). BASIC's errors come to CALC through `IERROR` ($0300), kept and given back on quitting; the stack pointer goes back to the main loop and the message is ERROR 0.
- A number is 5 bytes (BASIC's MFLPT) in an 8-byte slot: the INTEGER mode of step 3 will keep 64-bit integers in the same slots.
- Every key is an **action** (`cmds/calc_tab.inc`: its 4-character name, its routine, its flags: its argument, typing, recorded or not), the keypad a table of actions per layer, so a program step (step 4) is an action and its argument.
- **Memory** (`cmds/calc.cfg`): the code from $0801, the font (chars14_mac) at $2000 with X's large digits made from its own (two rows high, in $40-$7F) and CALC's symbols (√ Σ π ⇄ ← ...) drawn into its spare codes, the pointer at $27C0, the rest of the code and the tables from $2800 (to about $4600 in 0.01; up to $7FFF), the state (what SAVE will write: the modes, the stack, the registers, 400 program steps) and the variables at $8000-$9FFF. Not $A000-$BFFF: BASIC's ROM is in. Zero page: $F7-$FE; BASIC's $02-$8F (its floating point's) kept and given back.
- Files: `cmds/calc.s` (the loop, the keys, the screen), `calc_tab.inc`, `calc_fp.inc` (entry, display, the functions), `calc_int.inc` and `calc_prg.inc` (steps 3 and 4: empty in 0.01).

## What comes next

1. **The RPN core**: done in 0.01.
2. **The scientific functions** (written, not yet tested nor on the keypad): x², √x, 1/x, yˣ, LN, eˣ, LOG, 10ˣ, %, Δ%, SIN COS TAN and their inverses (DEG RAD GRAD), →H.MS →H, →RAD →DEG, →P →R, INT FRAC RND ABS, x! (and Γ for other numbers), π, RAN#, Cy,x Py,x, the statistics (Σ+ Σ- x̄ s L.R. ŷ,r), HYP and HYP⁻¹; ERROR 2 for statistics.
3. **INTEGER mode**: HEX DEC OCT BIN, word sizes 1-64, 1's and 2's complement and unsigned, the C and G flags, AND OR XOR NOT, the shifts and rotates (through the carry too), masks, bits, #B, LJ, ASR, DBL×, DBL÷, DBLR, RMD; binary on two rows.
4. **Programs**: PRGM mode, 400 steps, labels, GTO GSB RTN, tests, flags, DSE ISG and I, R/S, SST BST, PSE, editing, the listing with key codes; SAVE and LOAD of `NAME.CAL` (opened from Minibench).
