# REGEX: regular expressions

A small regular expression engine, `common/regex.inc`, and **REGEX** (`REGEX.R64`, TOOLS on the .d81), a toy app for testing it (the user, 2026-12-14: "build a toy regular expression testing GUI app for the 64. this is to help us develop regexp engine which might use later elsewhere"). Later users: VI128's `/` and `:s`, txed64's find, CLI's and PIP's wildcards.

<img src="img/screens/regex.png" alt="REGEX 0.01: (\w+)@(\w+)\.(\w+) on eight lines; the third matched, its groups in three colours" width="640">

## The syntax

| Pattern | Matches |
| --- | --- |
| `a` | itself (case counts) |
| `.` | any byte but CR and LF |
| `[abc]` `[a-z]` `[^...]` | one of a class; `]` first and `-` first or last are themselves |
| `\d \w \s` | a digit, a word character, white space; `\D \W \S` not one (in a class only `\d \w \s`) |
| `\b` `\B` | a word's edge, not one |
| `^` `$` | the start, the end of the text |
| `*` `+` `?` | 0 or more, 1 or more, 0 or 1 times, greedy; `*?` `+?` `??` lazy |
| `{n}` `{n,}` `{n,m}` `{,m}` | n, n or more, n to m times (`?` after: lazy); a `{` that is not one is itself, as in Python |
| `a\|b` | either (the lowest precedence) |
| `( )` `(?: )` | a group, captured (1-9); not captured |
| `\1`-`\9` | a group's text again |
| `\t \n \r`, `\.` | $09 $0A $0D; any sign as itself (an unknown letter: an error) |

The bytes are PETSCII: a-z are $41-$5A, A-Z $C1-$DA; a word character is 0-9, either case's letters, $61-$7A and $5F. The meta characters are ASCII's codes: `\` is $5C (the £ key), `^` $5E (↑), and `|` `{` `}` are $7C $7B $7D, which REGEX types with SHIFT + `-`, SHIFT + `@`, SHIFT + `*`.

Left out: case folding, `\A \Z`, named groups, look-around, possessive repeats, `$` before a last newline, multi-line `^ $`.

## The engine

    RX_ZP = $22                 ; 2 bytes of zero page (required)
            .include "regex.inc"
    rx_compile  RX_ZP -> the pattern, A its length
                carry clear: rx_ngrp groups; carry set: A the error (RXE_*), rx_epos where
    rx_exec     RX_ZP -> the text, A its length (to 254); rx_start, rx_limit (steps)
                carry clear: A 1 a match, 0 none; carry set: RXE_STEPS or RXE_STACK
                rx_slot: 0/1 the match's start and end, 2k/2k+1 group k's ($FF: none); rx_steps

- **Compiled** into a program of 1-2 byte instructions (a class longer; `MATCH CHR ANY CLS BOL EOL SPL SPLR JMP SAVE EMPT BREF BND`, listed in regex.inc), at most 224 bytes. Jumps are relative, so `{n,m}` copies its atom as it is. REGEX's F5 shows the program in hex.
- **Matched** by backtracking: each start from `rx_start` on (only 0 after `^`), the first way that matches (leftmost, then Python's order). The stack holds the ways not yet tried and the groups' old values, so a failed way gives the groups back.
- **No hang**: every instruction is a step, and `rx_limit` ends the search (`(a*)*b` on 25 a's and a c: TOO MANY STEPS). A loop over a group marks where each pass began and stops on a pass that took nothing, so `(a*)*` ends. The stack is bounded (`RX_STACK`, 128): TOO DEEP.
- **Sizes**: 2306 bytes of code and tables (`rx_compile` 1649, `rx_exec` 657), 584 bytes of variables with the defaults (`RX_PROGMAX` 224, `RX_STACK` 128, `RX_DEPTH` 8), 2 bytes of zero page. A step is about 30 instructions: 5000 steps, about half a second.

## The app

    REGEX [NAME.RX] [/Dn]       a test set named: loaded

A pattern at the top, eight lines below, each matched as the pattern or the line is typed: the match in one paper colour, groups 1-3 in three others, the spans under the line (`9-25 1:9-13 ...`, Python's), NO MATCH, TOO MANY STEPS. A bad pattern: the error and an arrow under its place. The status line: the steps (5000 a line at most). One line is matched a frame, so typing is never held up.

| Key | Does |
| --- | --- |
| typing, CRSR left/right, DEL, HOME | edits the field (`lineed.inc`) |
| CRSR up/down, RETURN | the pattern, the lines |
| CLR | empties the field |
| F1 | the syntax and the keys |
| F3 | the next example pattern (10) |
| F5 | the compiled program, in hex |
| C= O, C= S | load, save a test set (`NAME.RX`, SEQ: the pattern and the lines, a CR each) |
| C= D | light, dark |
| RUN/STOP, C= Q, the close box | quit |

The mouse: a click on a field puts the cursor there; the keys on rows 22-23 can be clicked.

## Testing

`make regextest` (`tools/regex_test.py`) runs 136 cases (patterns and texts; the empty ones, anchors, nested groups, alternation, `a*a`, `(a|ab)c`, classes, counted and lazy repeats, back references, errors) against the engine and compares Python's `re.search` (`re.ASCII`). The cases are assembled with the engine into `tools/regex_test.s` and run in a 6502 simulator, `tools/sim6502.py` (no VICE); `--vice` runs the same PRG in x64sc. Three differences are decided, and listed when it runs: the two exponential cases end with TOO MANY STEPS and TOO DEEP, and groups nest 7 deep at most. Where an error is, Python sometimes says one place earlier or later.
