# CALC

An RPN calculator: two numbers, then what to do with them. `2 RETURN 3 +` gives 5.

## Keys

- 0-9 and `.`: a number; E: its exponent (EEX); N: its sign (CHS)
- RETURN: ENTER, X copied into Y
- `+ - * /`: Y and X, the result in X; the stack drops
- the back arrow or DEL: a character out; else X cleared (CLx)
- V: roll down; X: swap X and Y
- M: STO, R: RCL, then a digit, or `.` and a digit, or I; first `+ - * /` for STO+ and RCL+
- F1: f; F3: g (press again: off)
- f 7, f 8, f 9: FIX, SCI, ENG, then a digit
- f V: roll up; f RETURN: LAST X; f back arrow: CLx
- g V: the registers cleared
- RUN/STOP: lets go of f, g, STO ...
- C= N: all new; C= Q: quit

Each key on the screen shows its C64 key in yellow, f's function above it, g's below; a click presses it.

## The stack

X Y Z T and LAST X. ENTER and CLx turn the stack lift off: the next number replaces X. Every other key turns it on: the next number pushes X into Y.

ERROR 0: an impossible result (a division by 0, too large); any key clears it.

More: the manual page CALC.md in the docs.
