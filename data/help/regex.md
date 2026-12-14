# REGEX

A tester of regular expressions: a pattern at the top, eight lines below, each line's match shown as you type (the match in one colour, groups 1-3 in three others). F1 in REGEX shows the syntax.

    REGEX [NAME.RX] [/Dn]

## Keys

- typing, CRSR left and right, DEL, HOME: edit the field
- CRSR up and down, RETURN: the pattern, the lines
- CLR: empties the field
- F1: the syntax; F3: the next example; F5: the compiled program
- C= O, C= S: load, save a test set (NAME.RX)
- C= D: light, dark
- RUN/STOP or C= Q: back to the shell

## Patterns

- `.` any character, `[a-z]` a class, `[^a-z]` not one
- `\d \w \s` a digit, a word character, a space; `\D \W \S` not one
- `\b` a word's edge
- `^` `$` the start, the end
- `*` `+` `?` repeats; `?` after one: lazy
- `(...)` a group, `\1` its text again
- either side: SHIFT and minus between them
- n to m times: SHIFT @, n,m, SHIFT *

[All the help](HELP.MD)
