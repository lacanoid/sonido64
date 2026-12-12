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

## The stack

X Y Z T and LAST X. ENTER and CLx turn the stack lift off: the next number replaces X. Every other key turns it on: the next number pushes X into Y.

ERROR 0: an impossible result (a division by 0, too large); 1: a register's arithmetic; 2: statistics (FLOAT), a bit number (INTEGER); 3: no such register. Any key clears it.

More: the manual page CALC.md in the docs.
