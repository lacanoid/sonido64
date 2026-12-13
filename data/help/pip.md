# PIP

The file tool, on its own drive unless a name says `9:`.

- `PIP NAME` the file printed
- `/A` an ASCII file, `/H` its bytes in hex
- `PIP A TO B`, `PIP B=A` a copy
- `PIP 9:=A` A to drive 9, the same name
- `PIP 9:=*.R64` every file that matches
- `/A` on a copy: ASCII to PETSCII, or back
- `PIP $` the directory, by folders
- `PIP $ 9:A*`, `PIP $ TEXTS/` a part
- `/L` with `$`: load addresses, `/B` sizes
- `/F` a copy onto a file of that name replaces it
- `PIP` alone: `PIP>`, a command a line

RETURN alone ends `PIP>`. SPACE pauses, RUN/STOP stops (a half copy is scratched). CLI's `COPY` is pip, `DIR /B` its listing. The disk itself: [DUP](DUP.MD).

[All the help](HELP.MD)
