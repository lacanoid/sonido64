# Files

Sonido64 reads and writes files on the drive it was loaded from (`$BA`, 8 when lower). After every command it reads the drive status (channel 15) and shows an error on the status line. Channel 15 stays open while a file is open, because closing it closes the drive's other channels too.

## Table file (USR)

Saved with S or C= + S, loaded with L or C= + O. Saved as a USR file (a user file: [SYS.md](SYS.md), File types); older tables saved as PRG load too (the file is opened on a data channel as named, and once more with `,U` when the drive answers 64, FILE TYPE MISMATCH). A save first scratches a file of the same name and stops if the drive answers with an error (26, write protect on).

| Bytes | What |
| --- | --- |
| 2 | $C000 (once a load address, when tables were PRG files; not used: the file is read byte by byte) |
| 3 | `SFX` (ASCII) |
| 1 | format: 1 |
| 1 | n, the number of effects, 1-255 |
| n × 12 | the rows, as in `fx_tab` (docs/SPEC.md, section 3) |
| n × 8 | the names, PETSCII upper case, padded with spaces |

![A table file, byte by byte](img/diagrams/files_table.svg)


A file is 7 + 20 × n bytes: 467 for 23 effects, 5107 at most. Load stops after 7 bytes when the header is not this one ("NOT A SONIDO64 TABLE").

`tools/fxtable.py --prg data/joust64_fx.s joust64.sn64` makes one from an assembler table; the Makefile does this for the example table, written to the disk images as the USR file `JOUST64.SN64`, and four more from `data/tables/`: `ARCADE`, `UI`, `DRUMS`, `SCIFI` (`.SN64`). Names: `.SN64` is added to a name typed without a dot ([SYS.md](SYS.md), File names).

## Export (SEQ)

X writes the table as assembler source, the format of `data/joust64_fx.s`: ASCII, CR LF line ends, one `.byte` line per effect, the length in decimal and everything else in hex, with the number and name as a comment.

```
; Sonido64 export
fx_tab:
        .byte $00, $80, $80, $08, $00, $00,   7, $70, $F0, $00, $00, $FF   ; 0 FLAP
```

The name prompt suggests the table's name with `.S`.
