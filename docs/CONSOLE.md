# The console driver (design)

A new console for run64 (working name **CON**), "with the fancy stuff we are developing" (the user). Not built yet.

## What it gives

- **Text mode, the default**: the KERNAL's own screen editor, CHROUT ($FFD2) and CHRIN as now; every BASIC and KERNAL program behaves the same.
- **Screen dragging**: Bench's pull-down screen, for every program.
- **Raster lists**: the display lists of [RASTER.md](RASTER.md) run from one IRQ, so a program splits the screen without interrupt code of its own.
- **A mouse driver**: the 1351 read once a frame in that IRQ (what [ports.inc](../common/ports.inc) does inside each program now), a pointer sprite, the position and buttons at fixed addresses.
- **Bitmap mode, optional**: CHROUT draws into a hires bitmap, as on the ZX Spectrum: text and graphics on one screen, our own font.

## Bitmap mode

| Memory | What |
| --- | --- |
| $E000-$FF3F | the bitmap, under the KERNAL (VIC bank 3) |
| $D800-$DBE7, the RAM under I/O | the colours, a byte a cell: ink in the high nibble, paper in the low; the place of the colour RAM |
| $DBF8-$DBFF | the sprite pointers (the pointer's sprite in the RAM under I/O, $D000-$D7FF) |
| $D000-$D7FF, the RAM under I/O | the text, to read the screen back (80×25 = 2000 bytes; 40×25 = 1000) |

- **COLOR** sets ink and paper at once: one byte, `ink × 16 + paper`.
- The colours are written with I/O switched out, once a character, interrupts off for that moment; the bitmap is written straight (writes go to the RAM under the KERNAL).
- 40 columns in chars14_mac, or 80 in a 4-pixel font; scrolling copies 8 KB, the slow part.
- **Offered only when the RAM under the KERNAL is free** (UNDERKERNAL, [MEMORY.md](MEMORY.md)): not while xdos64's library is there. Later xdos64's parts there may become drivers, loaded only when needed, to make room.

## The model: 80columns

The first run64's disk had 80COLUMNS (third-party, 3013 bytes packed), measured in VICE: the bitmap at $E000-$FF3F, the colours at $D800 under I/O ($D0, light green on black), about 1.8 KB at $D000-$D7FF, its code at $C000-$CFFF; IRQ, CHRIN, CHROUT and $032E pointed there; BASIC keeps its 38911 bytes. Ours must be smaller: $C000-$CFFF is the programs' space and our core's.
