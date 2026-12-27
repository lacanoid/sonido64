# Sprites: the multiplexer

`common/spritemux.inc`: up to 64 **virtual sprites** on the VIC-II's 8 (or fewer) hardware sprites, each hardware sprite used again further down the frame. It runs inside [RASTER](RASTER.md)'s display list, not an IRQ of its own. First user: BALLS (0.10), which keeps to 8: as many as its physics move every frame on PAL and NTSC (built with `MAXB` 64, it goes to 64).

## Using it

Before the include: `RS_SOON = 1` (and raster.inc), `MUX_N` (8-64), `MUX_HW0` and `MUX_HWN` (the hardware sprites used: 0 and 8 by default), `MUX_ZP` (2 bytes of zero page), `MUX_SPTR` (the screen + $3F8).

- `jsr mux_init` once.
- Each frame the program fills `mux_y`, `mux_xl`, `mux_xh` (bit 8 of X), `mux_col`, `mux_ptr` for sprites 0 to `mux_n`-1, and `mux_h` (21, or 42 Y-expanded). With `MUX_EX` defined, each has its own size instead: `mux_ex` 1 expanded both ways, 0 not; the hardware sprite free first is then taken (BALLS).
- Then `jsr mux_build`, X/Y the **template** (the program's own list: its WAITs, POKEs, CALLs, KERNAL, END; no JUMP). It returns X/Y the frame's list for `rs_set`.
- Build again only after `rs_frame` has changed since the last `rs_set`. There are two buffers: the list being shown is never written.
- `mux_shown` and `mux_dropped` say how many sprites were shown and dropped this frame.

## How it works

- **Sorted by Y**: an insertion sort on the last frame's order. Sprites move little between frames, so the sort is nearly linear.
- **Hardware sprites round robin.** A hardware sprite is used again once it is free: `MUX_GAP` (1) line below the end of its last use, so 21 + 1 lines on (42 + 1 expanded). At most `MUX_HWN` sprites can be shown in any band of 22 lines.
- **Groups**: sprites due at about the same line are written in one IRQ point, a `SOON` and a `CALL mux_grp` merged into the template at their line. The point comes `MUX_LEAD` (2) lines before the group's first top, and its sprites' writes must fit before that.
- **Each sprite's registers**: colour, pointer, X (its bit in $D010 per group), and Y last, so a late write leaves the sprite hidden rather than torn. `mux_top` at line 0 sets $D015 for the frame.
- **Dropping**: a sprite that no hardware sprite or IRQ point can take is dropped this frame. Next frame it is put first among the sprites within `MUX_T` (4) lines of it, so in a crowded band the sprites take turns. This gives **flicker, never tearing**.
- **Sprites it leaves alone**: those outside `MUX_HW0`-`MUX_HW0+MUX_HWN-1`. BALLS keeps the mouse pointer on sprite 0, which is not multiplexed and has the highest priority, so the pointer stays in front of the balls. The pointer is moved in the frame IRQ, so it moves every frame however long the physics takes.

## Cost

- **Bytes**: 1,141 of code and tables; 2,482 of BSS for `MUX_N` 64 with 7 hardware sprites. Of the BSS, 936 bytes are the two lists of 468 bytes each. raster.inc's `RS_SOON` adds 47 bytes of code and 2 of BSS.
- **In the IRQ**, per group: about 3 lines for the IRQ and its overhead, then 55 cycles (under a line) per sprite. A full screen of 7 groups of 7 costs about 20 lines a frame.
- **mux_build**, in the main loop, measured in VICE (PAL, BALLS built with `MAXB` 64, cycles a frame):

  | Sprites | Sort | Assignment | List | Turns (when some are dropped) |
  | --- | --- | --- | --- | --- |
  | 16 | 1,100-2,450 | 4,300-5,000 | 2,200-2,650 | 2,250-2,550 |
  | 32 | about 3,000 | about 9,200 | about 2,700 | about 3,200 |
  | 64 | 8,700-9,900 | 11,700-23,000 | about 2,200 | 10,500-12,600 |

  The sort at 64 is about 140 cycles a sprite, measured with the balls bunched at the start: on the last frame's order it is close to linear. At 16 sprites the whole build takes about 10,000 cycles, half a PAL frame. Most of that is the assignment (about 300 cycles a sprite) and the merge into the list.

## Limits

- At most `MUX_HWN` sprites in any 22 lines. A pile of balls (BALLS) has more than that, so it flickers.
- A group's line is at least `MUX_POST` + `MUX_OVH` lines after the last group's writes end. Sprites closer than that join the last group, or are dropped if they cannot.
- A WAIT in the template near a group's line may make that group late, which drops sprites rather than tearing them.

LISSAJOUS has its own, smaller one (`sm_build`, `sm_irq` in cmds/lissajous.s): all its balls are alike, 12 lines high, so they take sprites 0-6 strictly in turn and each is written once the one before it is past its 12 lines. 32 balls and 24 voices then fit in a PAL frame, where `mux_build` alone would take most of one.
