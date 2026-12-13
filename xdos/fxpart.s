; ===========================================================================
; fxpart - xdos64's effects part, FX (docs/XDOS.md, Effects): fx.inc's
; ZOOM, TV and FADE, for any program. xdos64 keeps it in the REU as the
; block FX; fx_get (RXLIB) brings it by one DMA into a buffer the caller
; lends (FX_PAGES pages on a page boundary), relocates it there, and the
; caller then calls the buffer: the effect runs with the interrupts on (its
; pointer, its sounds) and returns.
;
; Linked twice (xdos/fxpart.cfg, at $1000 and $2000): tools/fxreloc.py
; finds the high bytes that differ and writes build/fxpart.bin: the code as
; linked at $0000, then a bitmap of those bytes (a bit a byte of code).
; fx_get adds the buffer's page to each. The variables follow the code, on
; the bitmap (it is done with once the code is relocated).
;
;   0  JMP the entry
;   3  the code's length (the bitmap's offset)
;
; The entry: the parameters at fxp_eff ... (common/ultapi.inc), the screen
; at $0400; 13 frames by default (260 ms), the grow eased in, cubed
; (fx_ease 3, fx_es 255); then it waits while xdos64's sound plays
; (sfx_busy, at most 50 frames); zero page $FB-$FE used and put back;
; carry clear.
; ===========================================================================

        .include "sys.inc"
        .include "caps.inc"
ULT_XDOS = 1
        .include "ultapi.inc"
        .include "theme.inc"            ; (fx.inc's defaults; FX_XP used)

SCREEN   = $0400
COLRAM   = $D800
VIC_BORDER = $D020
FX_ZP    = $FB                  ; (kept: fx_zs)
FX_XP    = 1
FX_ZOOM  = 1
FX_TV    = 1
FX_FADE  = 1
FX_EASE  = 1                    ; the grow's curve: in, cubed, full
FX_N_PAL = 13                   ; 260 ms (NTSC 15, 250 ms; the user,
                                ;  2026-12-13: "about 250ms")
FX_BLANK = $A0
app_caps = CAP_MACH             ; (CM_PAL: bit 7)

        .segment "CODE"
        jmp entry
        .word __CODE_SIZE__

        .include "fx.inc"

entry:  ldx #3                  ; the zero page kept
:       lda FX_ZP,x
        sta fx_zs,x
        dex
        bpl :-
        ldx #3                  ; dir, paper, row, col: as fx.inc's
:       lda fxp_dir,x
        sta fx_dir,x
        dex
        bpl :-
        lda fxp_dur
        sta fx_dur
        lda fxp_bord
        sta fx_bord
        lda #255
        sta fx_es
        lda #0                  ; the TV, the fade: as the frames go
        sta fx_ease
        lda fxp_eff
        bne :+
        lda #3                  ; the grow accelerating (the user, 2026-12-13:
        sta fx_ease             ;  "more acceleration"): in, p*p*p
        jsr fx_zoom
        jmp @x
:       cmp #FXE_TV
        bne :+
        jsr fx_tv
        jmp @x
:       cmp #FXE_FADE
        bne @x
        jsr fx_fade
@x:     lda #50                 ; the sound heard to its end (the user,
        sta fx_i                ;  2026-12-13: "effects also let you play
@w:     xcall "sfx_busy"        ;  sound effect in its entirety before i/o
        beq @q                  ;  interrupts it"): at most a second more
        jsr fx_wait
        dec fx_i
        bne @w
@q:     ldx #3
:       lda fx_zs,x
        sta FX_ZP,x
        dex
        bpl :-
        clc
        rts

        .assert fx_paper = fx_dir+1 && fx_row = fx_dir+2 && fx_col = fx_dir+3, error, "fx.inc's dir, paper, row, col"
        .assert fxp_paper = fxp_dir+1 && fxp_row = fxp_dir+2 && fxp_col = fxp_dir+3, error, "fxp_dir ... fxp_col"

        .segment "BSS"
fx_zs:  .res 4

        .import __CODE_SIZE__, __BSS_SIZE__
