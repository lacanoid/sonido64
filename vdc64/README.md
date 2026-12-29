# VDC64

80 columns in C64 mode, on a C128: the C128's own screen editor, moved to $C000-$CF10. Programs that print through the KERNAL (BASIC's too) then show on the 80-column screen, with the C128's escape codes and windows.

- **Start**: `VDC64` from the C128 disk, in C64 mode. Its letters say `!B`: Bench boots it on an empty machine, as it covers xdos64's core ($CC00-$CFFF). On a machine without the VDC: `NO VDC. TRY ON C128.`
- **`CTRL-[` then `X`** (or `PRINT CHR$(27)"X"`) switches between 40 and 80 columns; STOP+RESTORE turns it off, `SYS 49152` on again.
- The VDC's letters must be there already: they are after a C128 start and GO64 (or the boot block), not when the machine starts in C64 mode at once (seen in VICE; C= held and KICK64 not tried).

| File | |
| --- | --- |
| `vdc64.s` | our part: the start, the jump table, variables, interrupt, CHRIN and CHROUT; options at the top (`feature_...`) |
| `vdc_ed1.inc` - `vdc_ed7.inc`, `vdc_routines.inc` | the editor |
| `names.inc` | its names for the system's addresses |

From [run64](https://github.com/lacanoid/run64/tree/master/vdc64) (commit 16a5c70). The editor is **Commodore's** EDITOR 128 ([source](https://github.com/mist64/cbmsrc/tree/master/EDITOR_C128)), adapted for run64; Commodore's copyright, so run64's MIT licence covers the adaptation only. The code at $C000 is byte for byte run64's VDC64 0.6; only the start has our header.

## Next

- **Beside xdos64**: it is 785 bytes too long for EDITOR ($C000-$CBFF). Without the split screen and the 40-column half it may fit; then the shells and txed64 (its text width is ready) could use it.
- SCREEN and PLOT are patched in the RAM under the KERNAL, which programs do not see (the banner says 40X25 in 80 columns): right only with the KERNAL in RAM, as PATCH64 has it.
- Load the VDC's letters itself when they are not there.
