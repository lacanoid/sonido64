; ===========================================================================
; lines.inc - the frame's raster lines by name, not by number (docs/RASTER.md,
; Lines by the machine): a frame has 312 lines on PAL, 263 on NTSC, 262 on
; the old NTSC (6567R56A), so a line near the bottom is not the same place
; on each. Included by raster.inc and ports.inc; constants only.
;
;   RS_TOP      line 0, the top border: where a long IRQ goes (the mouse's,
;               Bench's, SYSINFO's): it has the whole border to finish in
;   RS_BOTTOM   251, the first line under the 25 text rows (PAL and NTSC)
;   RS_LAST(n)  n lines (1-200) before the frame's end: in a raster.inc list
;               (RS_LASTS = 1) the IRQ makes it 312 - n on PAL, 263 - n or
;               262 - n on NTSC, from rs_start's count of the lines
;   RS_VBLANK   RS_LAST(12): PAL 300 (its vertical blank), NTSC 251, old
;               NTSC 250 (under the text); never a line of 256 and up on
;               NTSC, where a wait for bit 8 of $D011 may never end
; ===========================================================================

.ifndef RS_TOP
RS_TOP    = 0
RS_BOTTOM = 251
.define RS_LAST(n) ($200 - (n))
RS_VBLANK = RS_LAST(12)
.endif
