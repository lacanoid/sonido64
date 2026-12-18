# CALC: an RPN calculator

CALC (`CALC.R64`, on the .d81) is a calculator in the way of the classic RPN pocket calculators, the scientific ones and the programmer's one (the user, 2026-12-12: "we of course need a calculator. HP 11C to HP 16C alike, RPN, with full functionality of said models"). Its own name and look: the functions and the RPN way of working are what it follows, not a copy of a faceplate.

It was built in four steps, all of them in **CALC 0.05**: the RPN core (0.01), the scientific functions and statistics (0.02), INTEGER mode, the programmer's calculator (0.03), keystroke programs and their files, `NAME.CAL` (0.05; [Programs](#programs), [.CAL files](#cal-files)). 0.06: the keys' tooltips, the C64's π key. 0.08: [the program editor](#the-program-editor). 0.09: flag 9, the overflow: X blinks ([Programs](#programs)).

    CALC [NAME.CAL] [/Dn]     a program file named: loaded (from drive n)

Minibench opens `.CAL` files in CALC (its `-APPS` line `.CAL`).

<img src="img/screens/calc.png" alt="CALC 0.04: 4 ENTER 3, g →P: 5 and 53.1301 degrees; the keypad with f's and g's functions" width="640">

## The screen

```
o CALC  V0.06 ==========================@   the title bar
 DEG  FIX 4                  f              the header: the modes, f or g
 LAST X                        3.0000       LAST X
 T                             0.0000       the stack: T Z Y
 Z                             0.0000
 Y                            53.1301
 X                             5.0000       X, two rows high

 x²  eˣ  10ˣ Δ%  x!  ABS FIX SCI ENG        f's functions above a key
 √xQ LN  LOG yˣ↑ x⁻¹I CHS 7  8   9   /      the keys: the face, its C64 key
 >H  HMS >RD >DG >P  >R  DEG RAD GRD        g's functions below
 ...
 F1 f F3 g F5 PRGM F7 FLT/INT C=D DARK      the keys' lines
 C=N NEW C=S SAVE C=L LOAD C=Q QUIT
 STO _                                      the status line: what is asked
```

- **The keypad**: four rows of ten keys. Each key: its face (light grey), f's function above it (green), g's below (cyan). Its C64 key is shown in yellow: a letter of the face's name lit (SIN: S, LOG: G), or, for a short name, in its third cell (`√xQ`, `x⁻¹I`); no key shown where the C64 key is the face itself (digits, `+ - * / . %`), for f and g (F1, F3), RETURN and the back arrow. A click on a key presses it; a click on its f or g label presses f or g and the key.
- **Tooltips** (0.06; the user: "add tooltips which display at the bottom and explain the keys"): the pointer resting on a key (about 0.4 s; from key to key at once) shows it on the bottom three rows, a row a layer as on the keypad: `f  eˣ   E TO THE POWER X`, `L  LN   NATURAL LOG OF X`, `g  HMS  HOURS TO H.MMSS` (the C64 key, the name in the keypad's colour, what it does, the stack in mind: Y and X). With f or g pending, `>` marks the row the next key does (and without the pointer the status line says `f: THE NEXT KEY'S FUNCTION ABOVE IT`). The pointer leaving the keys, or a key typed or clicked, takes it away (the keys' line and the status line come back; after a key, not again until the pointer moves). Every action has its tip (up to 31 characters), the fifth argument of its line in `calc_tab.inc`. No keyboard cursor on the keys, so the pointer only.
- **The stack**: T, Z, Y on a row each, X large, LAST X above them. In PRGM mode the program is shown there instead ([Programs](#programs)); while a program runs, X says RUNNING.
- **The status line**: what is being typed after STO or RCL (`STO+ ._`), messages (TRUE, FALSE).
- **Light and dark**: CALC starts in the system's theme (dark when the tiny preferences in KEEP say so: `KEEP_PREFS`'s `KP_DARK`, [PREFERENCES.md](PREFERENCES.md)); **C= D** swaps light and dark for the session. Dark: white ink on black, keys grey, f's labels orange, g's blue, the C64 keys purple (theme.inc's dark colours).

## Keys: FLOAT (the scientific calculator)

| C64 key | face | f | g |
| --- | --- | --- | --- |
| Q | √x | x² | →H |
| L | LN | eˣ | →H.MS |
| G | LOG | 10ˣ | →RAD |
| ↑ | yˣ | Δ% | →DEG |
| I | 1/x | x! (Γ(x+1) for other numbers) | →P |
| H (N too) | CHS | ABS | →R |
| 7 8 9 | digits | FIX n, SCI n, ENG n | DEG, RAD, GRAD |
| / | ÷ | x≤y | x<0 |
| ↓ (cursor down) | SST | LBL n | BST |
| J | GTO n | DSE | ISG |
| S C T | SIN COS TAN | SIN⁻¹ COS⁻¹ TAN⁻¹ | SF n, CF n, F? n |
| E | EEX | π | RAN# |
| π (SHIFT ↑) | π (0.06; INTEGER: nothing) | | |
| 4 5 6 | digits | INT, FRAC, Cy,x | RND, x⇄I, Py,x |
| * | × | x>y | x>0 |
| P | R/S | PSE | P/R (PRGM mode; F5 too) |
| U | GSB n | RTN | CLEAR PRGM |
| V | R↓ | R↑ | CLRG (the registers cleared) |
| X | x⇄y | | |
| ← (back arrow), DEL | while typing: the last character out; else CLx (PRGM mode: the step out) | CLx | |
| RETURN | ENTER | LAST X | |
| 1 2 3 | digits | x̄, s, L.R. | ŷ,r |
| - | − | x≠y | x≠0 |
| O (M too) | STO n | | |
| R | RCL n | | |
| A | Σ+ | Σ- | CLΣ |
| % | % | | |
| Y | HYP (then SIN COS TAN) | HYP⁻¹ | INTEGER |
| + | + | x=y | x=0 |
| `0` `.` | as on their keys | | |
| F1, F3 | f, g (again: off) | | |
| F5 | P/R: PRGM mode on, off | | |
| F6 | the program editor on, off (0.08; [below](#the-program-editor)) | | |
| ↑ (cursor up) | BST | | |
| F7 | FLOAT and INTEGER in turn | | |
| RUN/STOP | lets go of f, g, HYP, an argument half typed | | |
| C= S, C= L (C= O too) | save, load a program: `NAME.CAL` ([.CAL files](#cal-files)) | | |
| C= N | everything new (the stack, the registers, the modes, the program) | | |
| C= D | light and dark | | |
| C= Q, the close box | quit | | |
| C= B, C= @, the @ | the feedback line (development builds) | | |

(0.01's N for CHS and M for STO still work.) After STO or RCL: a digit (R0-R9), `.` and a digit (R.0-R.9), `I` (the index register I), `(` (SHIFT 8: (i), the register whose number is in I, 0-20), or first `+ - * /` for register arithmetic: `STO + 1` adds X to R1, `STO - 1` takes X from it (R1 - X), `STO * .3`, `STO / 2`; `RCL + 1` is X + R1 (X - R1 ...), LAST X set. The 21 registers: R0-R9, R.0-R.9, I.

### The functions

- One number (X): √x x² 1/x LN eˣ LOG 10ˣ, SIN COS TAN and their inverses in DEG, RAD or GRAD (shown in the header), HYP SIN (sinh) ... HYP⁻¹ TAN (artanh), →H.MS (hours to H.MMSS) and →H back, →RAD →DEG, INT FRAC (towards 0: INT -2.6 is -2), RND (X rounded as shown), ABS, x! (0-33 exactly; other numbers Γ(x+1): 0.5 x! is 0.8862269...). LAST X keeps X.
- Two numbers: yˣ (Y to the X), Cy,x and Py,x (combinations and permutations), % (Y × X / 100; Y stays), Δ% (the change from Y to X in %; Y stays).
- →P: x in X, y in Y to r in X, the angle in Y (`4 ENTER 3 →P` is 5, Y 53.1301 in DEG); →R back: the angle in Y, r in X.
- π, RAN# (0 to 1, started from the clock): a number pushed.
- **Statistics**: Σ+ adds the point (x in X, y in Y) to R0-R5: R0 n, R1 Σx, R2 Σx², R3 Σy, R4 Σy², R5 Σxy, and shows n; Σ- takes it out; CLΣ clears them. x̄: the means (x in X, y in Y); s: the standard deviations; L.R.: the line y = A + B x, A in X, B in Y; ŷ,r: ŷ for the x in X, r (the correlation) in Y.

### Error numbers (FLOAT)

| | |
| --- | --- |
| ERROR 0 | an impossible operation: a division by 0, √ or LN of a negative, x! of a negative integer or over 33, a number typed too large (over about 1.7E38); a result too large is no error since 0.09: flag 9 ([Programs](#programs)) |
| ERROR 1 | a register's arithmetic out of range (STO + ... too large) |
| ERROR 2 | statistics with too few points (n 0; s with n 1) |
| ERROR 3 | no such register (RCL (i) with I out of 0-20) |
| ERROR 4 | no such label (GTO, GSB; GTO I with I over 15), no such step (GTO . nnn), the program memory full |
| ERROR 5 | subroutines nested more than 4 deep |

The stack is left as it was; the next key clears the message (and is not done).

## Keys: INTEGER (the programmer's calculator)

F7 (or FLT, the face's L, to go back) switches. The keypad changes:

| C64 key | face | f | g |
| --- | --- | --- | --- |
| A B C D | the digits A-D | SL SR RL RR | LJ ASR RLC RRC |
| E F | the digits E, F | RLn RRn | RLCn RRCn |
| 7 8 9 | digits | MASKL MASKR RMD | #B, , DBLR |
| / | ÷ | XOR | DBL÷ |
| ↓ (cursor down) | SST | LBL n | BST |
| J | GTO n | DSZ | ISZ |
| H | HX (HEX) | 2's | SF n |
| K | DC (DEC) | 1's | CF n |
| T | OC (OCT) | UNSIGNED | F? n |
| I | BN (BIN) | WSIZE | x⇄I |
| 4 5 6 | digits | SB CB B? | x≤y x<0 x>y |
| * | × | AND | DBL× |
| P | R/S | PSE | P/R |
| U | GSB n | RTN | CLEAR PRGM |
| V X ← RETURN | R↓ x⇄y ← ENTER | R↑, , CLx, LAST X | CLRG |
| 1 2 3 | digits | OR NOT | x>0 x≠y x≠0 |
| - | − | | |
| O R | STO RCL | | |
| Q | √x (the integer root) | | |
| S | CHS | ABS | |
| 0 . | 0, . (nothing) | | x=y, x=0 |
| L | FLOAT | | |

(MASKL and MASKR are MKL and MKR on the keypad; 0.04's g keys for RLCn RRCn #B ABS DBL× DBLR moved in 0.05 to make room for the program keys.) The tests in INTEGER mode compare as the complement mode reads the numbers (UNSIGNED: FFFF is not under 0). The bases are 2 letters on the keypad (the header still says HEX DEC OCT BIN). A key not in its face's name shows in the face's empty third cell, in the key colour: DC K, OC T, BN I (DEC's own letters are hex digits; as DECK, the K in the gap, it read as a word).

- **The word**: 1-64 bits (WSIZE: X bits, 0 is 64; the stack drops), 16 at first; numbers are kept within it. **2's** complement (at first), **1's** complement (`0 CHS` is `-0` in DEC), **UNSIGNED**. The header: `HEX  16-BIT  2'S  C G`, C and G lit when set.
- **Typing**: a digit of the base shifts in from the right (HEX: 0-9 and A-F); a digit that would not fit the word is left out. ← takes the last one out.
- **The display**: HEX OCT BIN without leading zeros, DEC signed as the complement mode reads it. BIN: X in the font's own size, a space every 4 bits, up to 32 bits on a row, 64 on two rows. The stack's rows show their last 33 characters.
- **The flags**: **C** (carry, flag 4): + carries out of the word, − borrows, a shift or rotate's bit out, ÷ a remainder, √ a remainder. **G** (out of range, flag 5): + − × ÷ CHS ABS results the word cannot hold in the mode (2's, 8 bits: `7F 1 +` is 80, G). G stays until an operation clears it; the shifts leave it.
- **+ − × ÷ RMD**: in the mode (signed ÷ towards 0, RMD with the dividend's sign); STO and RCL arithmetic too.
- **Bits**: AND OR XOR NOT; SL SR (the bit out into C); ASR (the sign kept); RL RR (the bit round, and into C); RLC RRC (through C); RLn RRn RLCn RRCn (Y rotated X times; the stack drops); MASKL n, MASKR n (n bits set on the left, the right: MASKL 4 in 8 bits is F0); SB CB (bit X of Y set, cleared); B? (bit X of Y tested: TRUE or FALSE on the status line); #B (the bits set: FF is 8); LJ (X left-justified: Y that, X the shifts).
- **Double**: DBL× (Y × X: the 2-word product, its low word in Y, its high in X); DBL÷ (Y and Z a 2-word number, Y the high word, divided by X: the quotient; the stack drops twice); DBLR (the same: the remainder).
- **FLOAT ⇄ INTEGER**: the stack's numbers (X Y Z T, LAST X) are converted: to integers towards 0, within the word; to floating point as the mode reads them. The registers are left as they are.
- **Errors**: ERROR 0: ÷ by 0, √ of a negative, DBL÷'s quotient over the word; ERROR 2: a bit number, a count or a word size out of range.

## Programs

As the models: a program is the keys pressed, recorded as steps, then run. Up to **400 steps** (each one key with its argument: `STO + .3` is one step, as `LBL A`; a number is a step a digit); the status line in PRGM mode says how many are free.

- **P/R** (F5, or g P) turns PRGM mode on and off: `PRGM` in the header, the program where the stack was: six steps, the current one lit.

```
 DEG  FIX 4                       PRGM
 001-  41 21      LBL A
 002-     43      STO I
 003-      1      1                         the current step, lit
 004-  41 21      LBL 0
 005-     44      RCL I
 006-     20      *
 PRGM: 391 STEPS FREE, F5 ENDS
```

  Each line: the step's number, its **key code** (as the models: the key's row 1-4 and column 1-9, 0 on this keypad; f's functions after 41, g's after 42, f and g being keys 41 and 42; a digit as itself; none when the step's key is on the other mode's keypad), then its name as the keypad shows it, with its argument (`STO +.3`, `GTO I`, `RCL (i)`, `F? 4`).
- **In PRGM mode** every key that is a step goes in after the current one, which moves on to it. Not recorded, done at once: P/R, SST and BST, ← (the current step taken out, the one before it current), GTO `.` nnn (to step nnn: GTO, `.`, three digits), CLEAR PRGM (the program cleared), F7 (the other keypad: a program can switch modes with the recorded INTEGER (g Y) and FLOAT (L in INTEGER)).
- **Step 000** is the top: it does nothing; running past the last step is an RTN.
- **Labels**: LBL 0-9, A-F. **GTO n** jumps to the label (looked for from the current step on, round from the top; from the keys: there, nothing run), **GSB n** calls it as a subroutine (from the keys: runs it), **RTN** returns after the GSB, or, with none, stops at step 000. **4 levels** of subroutines (as both models; a fifth GSB: ERROR 5). `GTO I`, `GSB I`: the label in I (0-15).
- **R/S** (P) runs the program from the current step; in a program it stops (R/S again goes on). Any key stops a program that runs. **PSE** (f P) shows X for about a second and goes on.
- **SST** (↓): in PRGM mode the next step shown; else the current step done and the next one current (a GSB goes into the subroutine, a step at a time). **BST** (g ↓, or ↑): the step before, in both modes, nothing done.
- **The tests** do the next step only when they are true (else it is left out): `x≤y x<0 x>y x>0 x≠y x≠0 x=y x=0` (f and g on the column `/ * - +`; INTEGER: g 4 5 6, 1 2 3, 0 .), **F? n** (flag n set), **B?** (INTEGER: bit X of Y set). From the keys they say TRUE or FALSE on the status line. The stack is left as it is.
- **The flags**: SF n, CF n, F? n for flags 0-9 (g S C T; INTEGER g H K T); 4 is the carry C and 5 out of range G of INTEGER mode (in the header); **9 the overflow** (0.09; the user: "NUMBER ON DISPLAY SHOULD BLINK WHEN FLAG 9 IS SET"): as on the HP-15C, a result too large (over about 1.7E38) is the largest number, ±1.7014E38 (+ − its sign, × ÷ Y's and X's, else +), with LAST X and the stack as for any result, and sets flag 9 (a program goes on); while flag 9 is set, by that or SF 9, X blinks (12 frames shown, 12 hidden: about 2 Hz on PAL) until CF 9 or ← (DEL; not while typing: flag 9 cleared, X kept), the HP-15C's rule; other keys leave it blinking. Register arithmetic out of range is still ERROR 1. The others are the program's.
- **Loops on I**: **DSZ**, **ISZ** (INTEGER, f J and g J; FLOAT programs can have them too, from a `.CAL`): I - 1, I + 1, and the next step left out when I is then 0. **DSE**, **ISG** (FLOAT, f J and g J, as the 11C): I is a counter `nnnnn.xxxyy`: DSE takes yy (1 when 00) from nnnnn and leaves the next step out when nnnnn is then xxx or less; ISG adds yy and leaves it out when nnnnn is then over xxx. `5` in I counts 5, 4 ... 1 with DSE; `0.01001` counts up 1 ... 10 with ISG.
- **x⇄I** (g 5; INTEGER g I), STO I, RCL I, STO (i), RCL (i) (the register numbered by I: 0-9, 10-19 for .0-.9, 20 I), as the registers.
- **Numbers in a program** are their digits, a step each: a number right after another needs ENTER between them, as on the models. A number typed and an operation work as from the keys (the stack lift as there).
- **Programs work in both modes**: a step is done in the mode the calculator is in when it runs (a FLOAT function in INTEGER mode: ERROR 0, as from the keys).
- The program, the registers and the modes stay until C= N or CLEAR PRGM (in PRGM mode); C= S keeps them in a file.

Not done (yet): the 11C's USER mode (A-E as GSB A-E on the top row: on this keypad A-F are INTEGER's digits), labels .0-.9, GTO I to a step number (I negative), flag 3 (the 16C's leading zeros), the program's step shown while SST is held, a GTO or GSB's target when the label is in I.

### The example programs

On the .d81 in the MATH folder (a fake folder: the same directory as `CALC.R64`; the user: "put calculator example files in math directory"), made from these listings (`data/calc`): load one with C= L (or open it from Minibench), then run it as said. The listings are as `tools/calprg.py` takes them: one step a line, the action's name as `calc_tab.inc` calls it (`MUL` is ×, `SQ` x², `RDN` R↓, `XEQ0` x=0, `FQ` F?), its argument after it; `#` lines are the modes the file sets.

**FACT.CAL**: n! (n 1 or more), a DSE loop. `5`, GSB A (U A): 120.

```
#FLOAT
#FIX 0
LBL A
STO I           ; the counter
1               ; the product
LBL 0
RCL I
MUL
DSE             ; I - 1; 0 or less: the next step left out
GTO 0
RTN
```

**QUAD.CAL**: the roots of a x² + b x + c = 0, with a subroutine. a ENTER b ENTER c, GSB B: X and Y the roots (`1 ENTER 3 CHS ENTER 2`: 1 and 2). D = b² - 4ac under 0: ERROR 0 (no real roots).

```
#FLOAT
LBL B
STO 2           ; c
RDN
STO 1           ; b
RDN
STO 0           ; a
RCL 1
SQ              ; b^2
4
RCL * 0
RCL * 2         ; 4ac
SUB
SQRT
STO 3           ; sqrt(D)
GSB 1           ; -b + sqrt(D), / 2a
RCL 3
CHS
STO 3           ; - sqrt(D)
RDN             ; (X the first root again)
GSB 1           ; -b - sqrt(D), / 2a
RTN
LBL 1           ; X = (-b + R3) / 2a
RCL 1
CHS
RCL + 3
RCL / 0
2
DIV
RTN
```

**BITS.CAL** (INTEGER, HEX, 16 bits): the bits set in X (as #B does), by shifting X right until it is 0 and counting the carries in I. `FF`, GSB C: 8.

```
#INTEGER
#HEX
#WSIZE 16
LBL C
STO 0           ; the number
0
STO I           ; the count
LBL 1
RCL 0
XEQ0            ; nothing left: done
GTO 2
SR              ; the low bit into C
STO 0
F? 4            ; C set: counted
ISZ
GTO 1
LBL 2
RCL I
RTN
```

## The program editor

0.08 (the user, 2026-12-14: "program editor"): PRGM mode on the whole screen. **F6** shows it (PRGM mode on), F6 again the six-step window with the keypad, **F5** ends PRGM mode. Keys are still recorded as steps after the current one, as in PRGM mode.

```
o CALC  V0.08 =========================@
 DEG  FIX 0                       PRGM      the modes
 000-                      X                the listing: 20 steps, the current lit;
 001- 41 21 LBL B                   120.     labels on green, one cell to the left
 002-     2  2             Y
 003-    20  *                        5.    the stack beside it: X Y Z T,
 004- 41 32  RTN           Z                 LAST X, I
 005- 41 21 LBL A                     0.
 ...
 012-    22  GTO 0   →008  LAST X           a GTO, GSB: its label's step
 013- 41 32  RTN                      1.
 014-    43  STO +.3       I
                                      0.
                       ↑   : STEP NAME      the scroll bar (col 25); the editor's
                       █   C=G GO TO         keys, each clickable
                       █   C=M MARK
                       ░   C=X CUT
                       ░   C=C COPY
                       ░   C=V PASTE
                       ░   C=Z UNDO
                       ↓   DEL STEP OUT
 F5 CALC F6 KEYPAD F2 RUN F4 STEP
 C=S SAVE C=L LOAD C=D DARK C=Q QUIT
 EDIT: 386 STEPS FREE                       or BLOCK 010-013: C= X C= C DEL
```

- **Moving**: CRSR down, up (SST, BST: as in PRGM mode), CRSR right, left a page, HOME step 000, CLR the last step; a click on a step makes it current. The **wheel** and the scroll bar (arrows a line, the track a page) scroll the listing without moving the current step; the next key shows it again.
- **A step by name**: `:` asks `STEP:` on the status line; the name as the keypad shows it, then its argument: `STO +.3`, `RCL (I)`, `GTO A`, `X<>Y` (or `XY`), `FIX 4`, `Y^X`, `SQRT`, `X<=Y`, `X#0`, `RDN`, `S+`, `PI`. Symbols are typed `^2 ^X ^-1 <> <= # DN UP S D PI MEAN` (x² yˣ x⁻¹ ⇄ ≤ ≠ ↓ ↑ Σ Δ π x̄); a number (`120`, `1.5`) is put in as its digits. RETURN puts it in after the current step and asks for the next; RETURN on an empty line or STOP ends. Not a step: `NOT A STEP:`, the text kept to be put right.
- **C= G**, `GO TO:`: one character (`A`, `0`) to that label; digits (`012`, `.12`) to that step; else a step found by its name after the current one, round from the top (`RCL I`; `RCL` alone: any RCL); `GTO A`, `GSB A` to label A. (The J key itself is still recorded: GTO is a step.)
- **Blocks**: C= M marks one end, the current step the other (C= M again: none); without a mark the block is the current step. **C= X** cuts it, **C= C** copies it, **DEL** (or ←) takes it out; **C= V** puts the last cut or copied in after the current step. Moving: C= X, to the place, C= V.
- **C= Z** undoes the last edit (a step in or out, a block, a typed line, CLEAR PRGM); C= Z again redoes it. Also in PRGM mode's six-step window.
- **F2** runs the program from the current step (R/S), **F4** does the current step (SST) and shows the next, the stack beside: R/S and SST themselves are steps here. Numbers wider than 13 characters show their last 12 after `…`.
- C= S, C= L save and load as before; a file loaded in the editor stays in it.

## .CAL files

**C= S** saves, **C= L** (or C= O) loads: the status line asks for the name (`SAVE AS: FACT.CAL_`), offering the last one used (a key typed replaces it, DEL edits it; RETURN, STOP cancels). A name without a point gets `.CAL`. The file is on CALC's drive (the one it was loaded from, or `/Dn` on the command line); scratched first when it is there. The status line says `SAVED FACT.CAL`, `LOADED FACT.CAL`, the drive's answer when it is an error (`62,FILE NOT FOUND,00,00`), or `NOT A .CAL FILE`. `CALC NAME.CAL` loads one at the start, and Minibench opens `.CAL` files in CALC (`-APPS`).

**The format** (version `CAL1`): a PRG file, small (1 block for a program of up to 13 steps, 5 for 400 steps): CALC's state as it is in memory, so it is written and read in one piece.

| bytes | |
| --- | --- |
| 2 | the load address (where the state is in CALC: not used when reading) |
| 4 | `CAL1` |
| 1 each | the mode (0 FLOAT, 1 INTEGER), the angles (0 DEG, 1 RAD, 2 GRAD), the display (0 FIX, 1 SCI, 2 ENG), its digits (0-9), the base (0 HEX, 1 DEC, 2 OCT, 3 BIN), the word size (1-64), the complement (0 2's, 1 1's, 2 UNSIGNED) |
| 2 | the flags 0-9, a bit each (flag 0 the low bit of the first byte) |
| 1 | the stack lift (1 on) |
| 40 | X Y Z T and LAST X, 8 bytes each: a float in its first 5 (BASIC's packed form), an integer in all 8 (low byte first) |
| 168 | the registers R0-R9, R.0-R.9 and I, 8 bytes each, the same |
| 2, 2 | the program's length in steps (0-400), the current step |
| 2 a step | the steps: the action (its number in `cmds/calc_tab.inc`, in the order of the table) and its argument (a register: its number 0-20, 21 for (i), the operation × 32 (1 + 2 - 3 × 4 ÷); a label 0-15, 16 for I; a digit 0-9) |

CALC checks the mark, the modes' ranges and that all the steps are there; a longer file is read up to the 400 steps.

## How it works: RPN

Two numbers are put on the stack and the operation is pressed: `2 ENTER 3 +` gives 5. The rules (the classic ones):

- **ENTER** copies X into Y (Z into T ...) and turns the stack lift off: the next number typed replaces X.
- **CLx** (and ← when not typing) makes X 0, and turns the lift off too.
- Every other operation turns the lift on: a number typed after it pushes the stack (X into Y) first.
- An operation of two numbers (Y and X) leaves its result in X and the stack drops (Z into Y, T into Z; T stays, so a constant in T is used again and again).
- **LAST X** keeps X as it was before the last operation; f RETURN brings it back.
- R↓, R↑, x⇄y move the stack round.

## The display (FLOAT)

- **FIX n** (0-9): n decimals, thousands with commas (`12,345.0000`). A number too large (10 digits and more) or too small to show is shown in SCI.
- **SCI n**: d.ddd E-nn, n + 1 digits.
- **ENG n**: as SCI, the exponent a multiple of 3 (`12.3E03`).
- While a number is typed it is shown as typed (`1.5E03`).
- **Digits**: 10, as the models: CALC turns BASIC's 32-bit mantissa into decimal itself, exactly (BASIC's own FOUT gives 9 digits). The 32 bits hold 9 to 10 digits: the 10th is right for √ (`2 √x` is 1.414213562), LN and the like, can be 1 or 2 out after a long chain (Γ: 0.5 x! shows 0.886226927, the true value ...925), and a 10-digit number typed may come back 1 out in its last digit (9.999999999 is 10.00000000). Numbers up to about 1.7E38 (the models: 9.99E99).

## Inside

- Floating point is BASIC's, in its ROM, which stays in all the time: `FADD`, `FSUB`, `FMULT`, `FDIV`, `MOVFM`, `MOVMF`, `FIN` (a typed number), `LOG` `EXP` `SQR` `FPWRT` `SIN` `COS` `TAN` `ATN` `INT` `RND`, named in `common/rom.inc` (c64ref's names). The digits shown are CALC's own (an exact fixed-point conversion of the mantissa, `bn_digits`). BASIC's errors come to CALC through `IERROR` ($0300), kept and given back on quitting; the stack pointer goes back to the main loop and the message is ERROR 0 (ERROR 1 in register arithmetic).
- Γ: Stirling's series (to the z⁻⁹ term) at z ≥ 5, shifted down by a product.
- INTEGER: 64-bit numbers in the stack's 8-byte slots (a float is 5 bytes of a slot), worked on in 8- and 16-byte buffers: shift-and-add products (128 bits), shift-and-subtract division (128 / 64 for DBL÷), the integer root bit by bit.
- Every key is an **action** (`cmds/calc_tab.inc`: its name, its routine, its flags: its argument, typing, recorded or not), the keypad a table of actions per layer and mode, so a program step is an action and its argument (2 bytes). The actions' numbers are part of the `.CAL` format: new ones go at the end of the table.
- **Memory** (`cmds/calc.cfg`): the code from $0801, the font (chars14_mac) at $2000 with X's large digits made from its own (two rows high, in $40-$7F) and CALC's symbols (√ Σ π ⇄ ← ...) drawn into its spare codes, the pointer at $27C0, the rest of the code and the tables from $2800 (to $7E5B in 0.08, the tooltips' texts $7271-$7E5B, 3051 bytes; up to $7FFF), the state (what C= S writes: the modes, the stack, the registers, 400 program steps), a buffer for a `.CAL` read, the editor's clipboard and undo copy (800 bytes each) and the variables at $8000-$93D7 (up to $99FF; $9A00-$9FFF lent to the TV's switching off on quitting). 30 KB, 120 blocks on the disk. Not $A000-$BFFF: BASIC's ROM is in. Zero page: $F7-$FE; BASIC's $02-$8F (its floating point's) kept and given back.
- Files: `cmds/calc.s` (the loop, the keys, the screen, the themes), `calc_tab.inc`, `calc_fp.inc` (entry, display, the functions), `calc_int.inc` (INTEGER mode), `calc_prg.inc` (programs, the files), `calc_ed.inc` (the program editor); `tools/calprg.py` makes the example `.CAL` files from their listings (`data/calc/NAME.cal.txt`) at build time.


## The steps it was built in

1. **The RPN core**: done in 0.01.
2. **The scientific functions and statistics**: done in 0.02.
3. **INTEGER mode**: done in 0.03.
4. **Programs**: PRGM mode, 400 steps, labels, GTO GSB RTN, R/S, SST BST, PSE, the tests, flags, DSZ ISZ DSE ISG, I and (i), the listing with key codes; SAVE and LOAD of `NAME.CAL`, opened from Minibench: done in 0.05.
5. **The program editor**: done in 0.08.
