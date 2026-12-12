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

`tools/fxtable.py --prg data/tables/game.s game.sn64` makes one from an assembler table; the Makefile does this for every table in `data/tables/`, written to the disk images as USR files: `GAME.SN64` (the built-in effects), `ARCADE`, `UI`, `DRUMS`, `SCIFI`, `ALARMS` (`.SN64`). `ALARMS.SN64` (0.27, `data/tables/alarms.s`) holds ALARM CLOCK's alarm sounds, first sketches to shape in Sonido64: BEEPBEEP (a digital watch), BELL (a twin-bell clock, struck 17 times a second), CHIME (C E G rising), CUCKOO, ROOSTER, KLAXON, SIREN, GENTLE (a slow attack, to wake gently), BUZZER and MORSE (SOS); 24 rows, every one on voice 1 (0), so a chain waits for the row before it in Sonido64 as in ALARM CLOCK's small driver, and ALARM CLOCK offers the rows no row chains to. A row of beeps or strikes is one row re-gated by its loop, with a short decay to sustain 0; a rest is a row with attack 15 and sustain 0 after a sound that has died away. Names: `.SN64` is added to a name typed without a dot ([SYS.md](SYS.md), File names).

## Export (SEQ)

X writes the table as assembler source, the format of `data/tables/*.s`: ASCII, CR LF line ends, one `.byte` line per effect, the length in decimal and everything else in hex, with the number and name as a comment.

```
; Sonido64 export
fx_tab:
        .byte $00, $80, $80, $08, $00, $00,   7, $70, $F0, $00, $00, $FF   ; 0 FLAP
```

The name prompt suggests the table's name with `.S`.
