# PALETTE: the Ultimate 64's colours

**PALETTE** 0.03 (`cmds/palette.s`, PALETTE.R64 in TOOLS on the main disk) shows the 16 colours with their names, changes their R G B, picks a preset palette, and saves the result to `PALETTE.DAT`. The user said: "Palette preferences: new firmware supports setting color palette. make a nice app for that, we might integrate this into prefs further on."

## How it is set

A program on the C64 has no palette register: the palette lives in the FPGA, behind the Ultimate's own CPU. It is set through the **Ultimate Command Interface** ($DF1C-$DF1F, `common/uci.inc`), using the control target `$04`. That needs **firmware 3.15** or later (the user's U64 runs it), and the Command Interface switched on in the Ultimate's menu:

| Command | Bytes | Answer |
| --- | --- | --- |
| GET_PALETTE | `04 51` | 48 bytes: R G B for each colour, 0-255 |
| SET_PALETTE | `04 52` + 48 bytes | `00,OK` |
| SET_PALETTE_COLOR | `04 53 i R G B` | `00,OK` (`81,INVALID PARAMS` if i is over 15) |
| RESET_PALETTE | `04 54` | the firmware's default colours |

Sources: [the control target's documentation](https://1541u-documentation.readthedocs.io/en/latest/uci/control_target.html); `software/io/command_interface/control_target.cc` in [GideonZ/1541ultimate](https://github.com/GideonZ/1541ultimate); the commit that added them, "Add UCI runtime palette commands (#791)", in 3.15. A change made this way lasts until the palette is chosen again in the Ultimate's menu or the machine is restarted. Nothing is written to the Ultimate's flash, and the menu's "Palette Definition" (a `.vpl` file) is left as it was. The UCI has no command to set a single configuration item, so PALETTE cannot store the palette in the Ultimate's own configuration. Keeping it is `PALETTE.DAT`'s job.

**Elsewhere** (VICE, a plain C64, a 1541 Ultimate, older firmware, or the interface switched off), PALETTE says `NEEDS ULTIMATE 64 FIRMWARE 3.15` and works as an editor only. The numbers can still be changed, saved and loaded, but the screen keeps showing the machine's own colours.

## The window

The bar holds **APPLY** (send all 16 colours), **LIVE** (a toggle, lit when on: each change is sent as it is made, on from the start when the Ultimate can do it), **SAVE** and **LOAD** (`PALETTE.DAT` on the drive PALETTE came from), **RESET** (the palette as it was when PALETTE started), **TEST** (a toggle), and **QUIT**. The same commands are in the right button's menu, also opened with SHIFT+RETURN.

- **The swatches**: 4 × 4, each with an ink line round it so that white still shows on white, and the name underneath. The name of the chosen colour is lit.
- **TEST**: rows 3-18 in the ROM's lower case set. Row 3 + i has colour i as its background (a raster split per row), with "Aa" in each of the 16 colours on it. On the right is a strip of the 16 colours sorted by brightness, which shows the palette's own gradient. Clicking a row, a letter or the strip chooses that colour.
- **The editor**: the colour's number, name, `#RRGGBB` and brightness (2R + 5G + B) / 8. Below it, R, G and B each have `-`, a bar (drag it, 2 values a pixel), `+` and the value. `-` and `+` repeat while held, and step by 16 with the right button. Keys: `,` and `.` choose a colour, CRSR up/down a channel, CRSR left/right step by one, `-` and `+` step by 16.
- **PRESET**: a select control listing **U64** (the firmware's `default_colors` in `software/u64/u64_config.cc`), **PEPTO**, **COLODORE**, **VICE**, **C64HQ** and **COMMUNITY** (the values from VICE's files, [vice/data/C64/*.vpl](https://github.com/VICE-Team/svn-mirror/tree/main/vice/data/C64)), and our own **GREYS**: each of the U64's colours as a grey of the same brightness, to judge contrast without hue. `P` steps to the next preset. After any edit the control shows CUSTOM.

The firmware has no named built-in palettes: its menu lists "" (its default) and the `.vpl` files in `/flash/data`.

## PALETTE.DAT and the boot

`PALETTE.DAT` is a PRG of 52 bytes: `PAL`, the format number (1), then R G B for each of the 16 colours. `common/palboot.inc` holds the code:

- `pb_load` loads the file and checks it. PALETTE's LOAD uses it.
- `pb_send` sends it as SET_PALETTE with no other library.
- `pb_boot` (drive in A) loads the file, reads the drive's error channel, then sends.

These come to about 190 bytes. **The hook, for later**: RUN64, or BOOT64, would call `lda drive / jsr pb_boot` once the tiny preferences are in. Without the file, or without an Ultimate, nothing happens. Nothing calls it yet.

## Into PREFS later

For now PALETTE stays an app of its own (the user, 2026-12-18).

PREFS could take this over as a page of its own, PALETTE's swatches and three bars. Its SAVE would write `PALETTE.DAT` beside the boot sector's bytes, and the palette would become one more system preference that RUN64 applies at the start (above). A flag bit in KEEP could say "a palette was sent", so that a shell coming back knows the colours are not the machine's own. Two things stand in the way for now: PREFS' size, and a palette needing 48 bytes where the boot sector's preferences need a few.
