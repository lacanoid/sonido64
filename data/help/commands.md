# Defined commands

In `CLI.APP` (SYSTEM): a name, then what it runs.

- `DIR`, `LIST` the directory (`$`)
- `TYPE NAME` the file shown (`T`)
- `MORE NAME` a screen at a time, back and forth ([PIP](PIP.MD))
- `COPY A B` a copy ([PIP](PIP.MD))
- `DELETE A`, `RENAME OLD NEW`
- `CD DIR`, `MAKEDIR DIR`, `STATUS`
- `INFO`, `VERSION` ([INFO](INFO.MD))
- `ED NAME` txed64, `CLOCK`
- `HELP NAME` [these pages](HELP.MD)
- `ASSIGN M: 10//MUSIC/` a name for a place ([ASSIGN](ASSIGN.MD))
- `BOOT NAME` a program or a disk image, on an empty machine ([BOOT](BOOT.MD))
- `ENDCLI` leave (`X`)

`REN` is enough for RENAME. In a line `%` is what was typed after the name, `%1` its first word, `%1[X]` X when there is none. A new one: `LOAD"CLI.APP",8`, a line `1500 REMX NAME WHAT IT RUNS`, SAVE.

[All the help](HELP.MD)
