# PIP

The file tool, on CLI's current drive unless a name says `9:`.

- `PIP NAME` the file printed
- `/A` an ASCII file, `/N` line numbers, `/H` its bytes in hex
- `MORE NAME` (`PIP NAME /M`) a screen at a time: SPACE on, B back, RETURN and K a line, G the start, SHIFT+G the end, `/` looks for a text, N the next, A ASCII, Q quits
- `PIP A TO B`, `PIP B=A` a copy
- `PIP 9:=A` A to drive 9, the same name
- `PIP A B 9:`, `PIP 9:=A,B` each to drive 9
- `PIP A=B+C` B and C joined into A
- `PIP 9:=*.R64` every file that matches
- `/A` on a copy: ASCII to PETSCII, or back
- `MUS:NAME`: a short name wherever a name goes: `PIP MUS:A 8:`, `PIP $ DEM:`
- `PIP $` the directory, by folders
- `PIP $ 9:A*`, `PIP $ TEXTS/` a part
- `/L` with `$`: load addresses, `/B` sizes
- `/F` a copy onto a file of that name replaces it
- `/V` the copy read back and compared
- `/Q` each file asked: Y, N, A all, Q stop
- `PIP` alone: `PIP>`, a command a line

RETURN alone ends `PIP>`. SPACE pauses, RUN/STOP stops (a half copy is scratched). CLI's `COPY` is pip, `DIR /B` its listing. The disk itself: [DUP](DUP.MD).

[All the help](HELP.MD)
