# Defined commands

In `CLI.APP` (SYSTEM): a name, then what it runs.

- `DIR`, `LIST` the directory (`$`)
- `TYPE NAME` the file shown (`T`)
- `MORE NAME` a screen at a time, back and forth ([PIP](PIP.MD))
- `COPY A B` a copy ([PIP](PIP.MD))
- `DELETE A`, `RENAME OLD NEW`; `DELETE GAM:A`, `RENAME GAM:OLD NEW`
- `CD DIR` (`CD ..` one up, `CD -` back), `MAKEDIR DIR`, `STATUS`
- `INFO`, `VERSION` ([INFO](INFO.MD))
- `ED NAME` txed64, `CLOCK`
- `HELP NAME` [these pages](HELP.MD)
- `ASSIGN M: 10://MUSIC/` a name for a place ([ASSIGN](ASSIGN.MD))
- `BOOT NAME` a program or a disk image, on an empty machine ([BOOT](BOOT.MD))
- `RUN NAME ARGS` a program: `RUN BALLS`, `RUN GAM:BALLS` ([CLI](CLI.MD))
- `ENDCLI` leave (`X`)

`REN` is enough for RENAME. In a line `%` is what was typed after the name, `%1` its first word, `%1[X]` X when there is none. A new one: `ALIAS NAME WHAT IT RUNS` ([ALIAS](ALIAS.MD)).

[All the help](HELP.MD)
