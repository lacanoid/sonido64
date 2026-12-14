# CALC

An RPN calculator: two numbers, then what to do with them. `2 RETURN 3 +` gives 5. F7: FLOAT (scientific) or INTEGER (HEX DEC OCT BIN).

## Keys

Each key on the screen shows its C64 key in yellow (a letter of its name, or after it), f's function above it, g's below; a click presses it.

- 0-9 and `.`: a number; E: its exponent (EEX); H: its sign (CHS)
- RETURN: ENTER, X copied into Y
- `+ - * /`: Y and X, the result in X; the stack drops
- the back arrow or DEL: a character out; else X cleared
- V: roll down; X: swap X and Y
- O: STO, R: RCL, then a digit, or `.` and a digit, or I; first `+ - * /` for STO+ and RCL+
- F1: f; F3: g (press again: off)
- FLOAT: Q square root, L LN, G LOG, the up arrow y^x, I 1/x, S C T SIN COS TAN, Y HYP, A sigma+; f and g for the rest (x^2, e^x, FIX SCI ENG, DEG RAD GRAD, x!, statistics ...)
- INTEGER: A-F digits, H K T I: HEX DEC OCT BIN; f and g: the shifts, rotates, masks, AND OR XOR NOT, WSIZE, 1's 2's UNSIGNED, DBL* DBL/
- RUN/STOP: lets go of f, g, STO ...
- C= N: all new; C= D: light or dark; C= Q: quit

## Programs

- F5 (or g P): PRGM mode on and off; the keys pressed are recorded as steps (400), the program shown with its step numbers and key codes
- the cursor down: SST (a step on); the cursor up: BST (a step back); the back arrow in PRGM mode: the step out
- f cursor down: LBL 0-9, A-F; J: GTO; U: GSB; f U: RTN; P: R/S (runs, stops); f P: PSE
- the tests (f and g on the / * - + column; INTEGER g 4 5 6 1 2 3 0 .): the next step is done only when true
- I: DSE ISG (FLOAT f J, g J), DSZ ISZ (INTEGER); g S C T: SF CF F? (INTEGER g H K T); STO I, RCL (i): the ( key
- GTO . and 3 digits: to a step; g U: CLEAR PRGM (in PRGM mode the program cleared)
- F6: the program editor (the whole screen): CRSR keys, HOME, CLR, a click or the wheel to move; `:` a step typed by its name (STO +.3, GTO A, X<>Y); C= G go to a label, a step or a step by name; C= M mark, C= X cut, C= C copy, C= V paste, DEL a step or the block out, C= Z undo (again: redo); F2 run, F4 a step with the stack shown; F6 the keypad again, F5 ends
- C= S: save, C= L: load NAME.CAL (the name asked for; RETURN). On the disk: FACT.CAL (5 GSB A), QUAD.CAL (1 ENTER 3 CHS ENTER 2 GSB B), BITS.CAL (FF GSB C)

## The stack

X Y Z T and LAST X. ENTER and CLx turn the stack lift off: the next number replaces X. Every other key turns it on: the next number pushes X into Y.

ERROR 0: an impossible result (a division by 0, too large); 1: a register's arithmetic; 2: statistics (FLOAT), a bit number (INTEGER); 3: no such register; 4: no such label or step, the program full; 5: subroutines too deep. Any key clears it.

More: the manual page CALC.md in the docs.
