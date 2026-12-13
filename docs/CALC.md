# CALC: an RPN calculator

CALC (`CALC.R64`, on the .d81) is a calculator in the way of the classic RPN pocket calculators, the scientific ones and the programmer's one (the user, 2026-12-12: "we of course need a calculator. HP 11C to HP 16C alike, RPN, with full functionality of said models"). Its own name and look: the functions and the RPN way of working are what it follows, not a copy of a faceplate.

It is built in four steps: **CALC 0.03 has steps 1-3**: the RPN core (0.01), the scientific functions and statistics (0.02), INTEGER mode, the programmer's calculator (0.03). Step 4, programs, is at the end.

<img src="img/screens/calc.png" alt="CALC 0.04: 4 ENTER 3, g →P: 5 and 53.1301 degrees; the keypad with f's and g's functions" width="640">

## The screen

```
o CALC  V0.03 ==========================@   the title bar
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
 F1 f F3 g F7 FLOAT/INT RETURN ENTER        the keys' lines
 C=N NEW C=D DARK C=Q QUIT STOP CANCELS
 STO _                                      the status line: what is asked
```

- **The keypad**: four rows of ten keys. Each key: its face (light grey), f's function above it (green), g's below (cyan). Its C64 key is shown in yellow: a letter of the face's name lit (SIN: S, LOG: G), or, for a short name, in its third cell (`√xQ`, `x⁻¹I`); no key shown where the C64 key is the face itself (digits, `+ - * / . %`), for f and g (F1, F3), RETURN and the back arrow. A click on a key presses it; a click on its f or g label presses f or g and the key.
- **The stack**: T, Z, Y on a row each, X large, LAST X above them.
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
| S C T | SIN COS TAN | SIN⁻¹ COS⁻¹ TAN⁻¹ | |
| E | EEX | π | RAN# |
| 4 5 6 | digits | INT, FRAC, Cy,x | RND, , Py,x |
| V | R↓ | R↑ | CLRG (the registers cleared) |
| X | x⇄y | | |
| ← (back arrow), DEL | while typing: the last character out; else CLx | CLx | |
| RETURN | ENTER | LAST X | |
| 1 2 3 | digits | x̄, s, L.R. | ŷ,r |
| O (M too) | STO n | | |
| R | RCL n | | |
| A | Σ+ | Σ- | CLΣ |
| % | % | | |
| Y | HYP (then SIN COS TAN) | HYP⁻¹ | |
| `+ - * /` `0` `.` | as on their keys | | |
| F1, F3 | f, g (again: off) | | |
| F7 | FLOAT and INTEGER in turn | | |
| RUN/STOP | lets go of f, g, HYP, an argument half typed | | |
| C= N | everything new (the stack, the registers, the modes) | | |
| C= D | light and dark | | |
| C= Q, the close box | quit | | |
| C= B, C= @, the @ | the feedback line (development builds) | | |

(0.01's N for CHS and M for STO still work.) After STO or RCL: a digit (R0-R9), `.` and a digit (R.0-R.9), `I` (the index register I), or first `+ - * /` for register arithmetic: `STO + 1` adds X to R1, `STO - 1` takes X from it (R1 - X), `STO * .3`, `STO / 2`; `RCL + 1` is X + R1 (X - R1 ...), LAST X set. The 21 registers: R0-R9, R.0-R.9, I.

### The functions

- One number (X): √x x² 1/x LN eˣ LOG 10ˣ, SIN COS TAN and their inverses in DEG, RAD or GRAD (shown in the header), HYP SIN (sinh) ... HYP⁻¹ TAN (artanh), →H.MS (hours to H.MMSS) and →H back, →RAD →DEG, INT FRAC (towards 0: INT -2.6 is -2), RND (X rounded as shown), ABS, x! (0-33 exactly; other numbers Γ(x+1): 0.5 x! is 0.8862269...). LAST X keeps X.
- Two numbers: yˣ (Y to the X), Cy,x and Py,x (combinations and permutations), % (Y × X / 100; Y stays), Δ% (the change from Y to X in %; Y stays).
- →P: x in X, y in Y to r in X, the angle in Y (`4 ENTER 3 →P` is 5, Y 53.1301 in DEG); →R back: the angle in Y, r in X.
- π, RAN# (0 to 1, started from the clock): a number pushed.
- **Statistics**: Σ+ adds the point (x in X, y in Y) to R0-R5: R0 n, R1 Σx, R2 Σx², R3 Σy, R4 Σy², R5 Σxy, and shows n; Σ- takes it out; CLΣ clears them. x̄: the means (x in X, y in Y); s: the standard deviations; L.R.: the line y = A + B x, A in X, B in Y; ŷ,r: ŷ for the x in X, r (the correlation) in Y.

### Error numbers (FLOAT)

| | |
| --- | --- |
| ERROR 0 | an impossible operation: a division by 0, √ or LN of a negative, a result too large (over about 1.7E38), x! of a negative integer or over 33 |
| ERROR 1 | a register's arithmetic out of range (STO + ... too large) |
| ERROR 2 | statistics with too few points (n 0; s with n 1) |
| ERROR 3 | no such register (RCL (i) with I out of 0-20) |

The stack is left as it was; the next key clears the message (and is not done).

## Keys: INTEGER (the programmer's calculator)

F7 (or FLT, the face's L, to go back) switches. The keypad changes:

| C64 key | face | f | g |
| --- | --- | --- | --- |
| A B C D E F | the digits A-F | SL SR RL RR RLn RRn | LJ ASR RLC RRC |
| 7 8 9 | digits | MASKL MASKR RMD | #B, ABS |
| / | ÷ | XOR | DBL÷ |
| H | HX (HEX) | 2's | RLCn |
| K | DC (DEC) | 1's | |
| T | OC (OCT) | UNSIGNED | RRCn |
| I | BN (BIN) | WSIZE | |
| 4 5 6 | digits | SB CB B? | |
| * | × | AND | DBL× |
| V X ← RETURN | R↓ x⇄y ← ENTER | R↑, , CLx, LAST X | CLRG |
| 1 2 3 | digits | OR NOT | |
| - | − | | DBLR |
| O R | STO RCL | | |
| Q | √x (the integer root) | | |
| S | CHS | | |
| L | FLOAT | | |

(MASKL and MASKR are MKL and MKR on the keypad.) The bases are 2 letters on the keypad (the header still says HEX DEC OCT BIN). A key not in its face's name shows in the face's empty third cell, in the key colour: DC K, OC T, BN I (DEC's own letters are hex digits; as DECK, the K in the gap, it read as a word).

- **The word**: 1-64 bits (WSIZE: X bits, 0 is 64; the stack drops), 16 at first; numbers are kept within it. **2's** complement (at first), **1's** complement (`0 CHS` is `-0` in DEC), **UNSIGNED**. The header: `HEX  16-BIT  2'S  C G`, C and G lit when set.
- **Typing**: a digit of the base shifts in from the right (HEX: 0-9 and A-F); a digit that would not fit the word is left out. ← takes the last one out.
- **The display**: HEX OCT BIN without leading zeros, DEC signed as the complement mode reads it. BIN: X in the font's own size, a space every 4 bits, up to 32 bits on a row, 64 on two rows. The stack's rows show their last 33 characters.
- **The flags**: **C** (carry, flag 4): + carries out of the word, − borrows, a shift or rotate's bit out, ÷ a remainder, √ a remainder. **G** (out of range, flag 5): + − × ÷ CHS ABS results the word cannot hold in the mode (2's, 8 bits: `7F 1 +` is 80, G). G stays until an operation clears it; the shifts leave it.
- **+ − × ÷ RMD**: in the mode (signed ÷ towards 0, RMD with the dividend's sign); STO and RCL arithmetic too.
- **Bits**: AND OR XOR NOT; SL SR (the bit out into C); ASR (the sign kept); RL RR (the bit round, and into C); RLC RRC (through C); RLn RRn RLCn RRCn (Y rotated X times; the stack drops); MASKL n, MASKR n (n bits set on the left, the right: MASKL 4 in 8 bits is F0); SB CB (bit X of Y set, cleared); B? (bit X of Y tested: TRUE or FALSE on the status line); #B (the bits set: FF is 8); LJ (X left-justified: Y that, X the shifts).
- **Double**: DBL× (Y × X: the 2-word product, its low word in Y, its high in X); DBL÷ (Y and Z a 2-word number, Y the high word, divided by X: the quotient; the stack drops twice); DBLR (the same: the remainder).
- **FLOAT ⇄ INTEGER**: the stack's numbers (X Y Z T, LAST X) are converted: to integers towards 0, within the word; to floating point as the mode reads them. The registers are left as they are.
- **Errors**: ERROR 0: ÷ by 0, √ of a negative, DBL÷'s quotient over the word; ERROR 2: a bit number, a count or a word size out of range.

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
- Every key is an **action** (`cmds/calc_tab.inc`: its name, its routine, its flags: its argument, typing, recorded or not), the keypad a table of actions per layer and mode, so a program step (step 4) is an action and its argument.
- **Memory** (`cmds/calc.cfg`): the code from $0801, the font (chars14_mac) at $2000 with X's large digits made from its own (two rows high, in $40-$7F) and CALC's symbols (√ Σ π ⇄ ← ...) drawn into its spare codes, the pointer at $27C0, the rest of the code and the tables from $2800 (to $5562 in 0.03; up to $7FFF), the state (what SAVE will write: the modes, the stack, the registers, 400 program steps) and the variables at $8000-$86F1 (up to $9FFF). Not $A000-$BFFF: BASIC's ROM is in. Zero page: $F7-$FE; BASIC's $02-$8F (its floating point's) kept and given back.
- Files: `cmds/calc.s` (the loop, the keys, the screen, the themes), `calc_tab.inc`, `calc_fp.inc` (entry, display, the functions), `calc_int.inc` (INTEGER mode), `calc_prg.inc` (step 4: empty in 0.03).

## What comes next

1. **The RPN core**: done in 0.01.
2. **The scientific functions and statistics**: done in 0.02.
3. **INTEGER mode**: done in 0.03.
4. **Programs**: PRGM mode, 400 steps, labels, GTO GSB RTN, tests (x≤y ... and B?), flags, DSE ISG DSZ ISZ and I, R/S, SST BST, PSE, editing, the listing with key codes; SAVE and LOAD of `NAME.CAL` (opened from Minibench). The keypad's empty faces (↓ J P U: SST GTO R/S GSB) are theirs.
