# PATCH64

BASIC and the KERNAL copied to the RAM under them, changed by patch files, and started from there. The machine is then a BASIC machine: a shell or a big program puts the ROMs back.

- `PATCH64 COLOURS BANNER` the patches applied, in turn, and the C64 started afresh
- `PATCH64 9:BANNER` the patch from drive 9 (8 to 30)
- `PATCH64` what is patched, and the patches there are
- `PATCH64 /L` the patches there are, each with what it is
- `PATCH64 /L BANNER` what a patch does, nothing changed
- `PATCH64 /C` the ROMs copied, no patch: change them with POKE
- `PATCH64 /G MINE "WHAT IT IS"` your changes saved as MINE.PATCH
- `PATCH64 /R` the ROMs again
- `/F` though the patch is for another ROM

In BASIC: `LOAD"PATCH64",8` and `RUN`, then type the rest (`/G MINE`) when it asks. `SYS 64738` starts patched again; the reset button and power-off bring the ROMs back.

## The patches

- COLOURS: black on white, lower case
- PROMPT: `RUN64.` for `READY.`
- BANNER: another start message
- DEVICE8: `LOAD` and `SAVE` without `,8`
- KEYREPEAT: every key repeats, the cursor faster
- STATUS: `@` shows the drive's status (`10 @` too)

## Your own banner

- `LOAD"BANNER.PATCH",8` and `LIST`
- change the text in the line 58485, still 35 characters
- `SAVE"MYBANNER.PATCH",8`
- `PATCH64 MYBANNER`

## A patch file

A BASIC file, each line `REMX` and the bytes. The line number is the address (from $FA00 less 32768: 31232 for $FA00).

- `41848 REMX "RUN64."` characters; `\"` a quote, `\Y` a Y with bit 7 set
- `58677 REMX $00` bytes in hex, `$0D0A` two
- `41848 REMX *6,2E` six times $2E
- `1 REMX ?TEXT` what it is, at most 28 letters
- `2 REMX !E535=0E` what the ROM must have there, else it is not applied

[All the help](HELP.MD)
