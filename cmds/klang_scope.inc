; ===========================================================================
; klang_scope.inc - KLANG's scopes (0.20, part of klang.s; docs/KLANG.md)
;
; The user: "add oscilloscopes from sonido to klang". One scope a voice,
; below the list (rows 15-17), each Sonido64's trace (24 samples, about
; two periods, scaled by the envelope; common/scopedraw.inc draws it) in
; a sprite (4-6), the voice's number left of it in its colour. Two SIDs:
; each sprite two traces, half high: voice n above, voice n + 3 below.
;
; The SID lets only voice 3 be read (OSC3, ENV3), so the traces are
; worked out from the engine's state: the waveform (sh_ctrl, combined ones
; ANDed; two periods shown, whatever the pitch), the pulse width (v_pwh,
; v_pwl), noise from a shift register; and an envelope of their own, from the voice's AD/SR
; (v_ad, v_sr) and its gate, a frame at a time (sc_lh: 0-255; the SID's
; rates, its decay and release exponential by the same steps). The sound is not touched: all of it in the main loop,
; reading the engine's variables.
;
; Once a frame (sc_tick): every voice's envelope; then a trace sampled,
; the next voice that sounds (or has yet to be drawn flat), and drawn the
; frame after: a note alone at 25 a second, three voices at about 8 each.
; All but the placing in common/scopes.inc since 2026-12-18 (shared
; with MIDIPLAY 0.30; KLANG's program the same, byte for byte).
; ===========================================================================

SC_SPR   = 4                    ; sprites 4-6 (the pointer: 7)
SC_BITS  = 7 << SC_SPR
SC_ROW   = 15                   ; rows 15-17, below the list
SC_Y     = 50 + SC_ROW*8 + 2          ; (in the middle of the three rows)
VIC_SPR0 = $D000                ; sprite 0's x, y (then 1's ...)
VIC_SPREXY = $D017              ; sprites stretched up, in front or behind
VIC_SPRPRI = $D01B              ;  the text, in multicolour, stretched
VIC_SPRMC  = $D01C              ;  across
VIC_SPREXX = $D01D
VIC_SPRC0  = $D027              ; sprite 0's colour

; scope_on: the sprites placed, coloured and on, the voices' numbers; all
; drawn again (draw_screen)
scope_on:
        ldx #2
@s:     txa
        clc
        adc #<(sc_spr/64)
        sta SPR_PTRS+SC_SPR,x
        lda #COL_TRACE
        sta VIC_SPRC0+SC_SPR,x
        txa
        asl a
        tay
        lda sc_x,x
        sta VIC_SPR0+SC_SPR*2,y
        lda #SC_Y
        sta VIC_SPR0+SC_SPR*2+1,y
        lda #0
        sta sc_flat,x
        sta sc_flat+3,x
        lda #$FF                    ; (0.29, SC_FAST: no trace drawn yet,
        sta sc_ke,x                 ;  not even flat)
        sta sc_ke+3,x
        dex
        bpl @s
        lda #<~SC_BITS
        and VIC_SPRXHI
        sta VIC_SPRXHI
        lda #<~SC_BITS
        and VIC_SPREXY
        sta VIC_SPREXY
        lda #<~SC_BITS
        and VIC_SPRPRI
        sta VIC_SPRPRI
        lda #<~SC_BITS
        and VIC_SPRMC
        sta VIC_SPRMC
        lda #<~SC_BITS
        and VIC_SPREXX
        sta VIC_SPREXX
        lda #SC_BITS
        ora VIC_SPREN
        sta VIC_SPREN
        lda #$5A                    ; (the noise's shift register: not 0)
        sta sc_rnd
        lda #0                      ; the numbers: row 16; two SIDs: 15
        sta sc_i                    ;  (voices 1-3) and 17 (4-6)
@n:     ldx #SC_ROW+1
        lda nchips
        cmp #2
        bcc :+
        ldx #SC_ROW
        lda sc_i
        cmp #3
        bcc :+
        ldx #SC_ROW+2
:       ldy sc_i
        lda sc_lc,y
        tay
        jsr at
        lda sc_i
        clc
        adc #'1'
        jsr scr_rev
        ldy #0
        sta (dp),y
        ldx sc_i
        lda v_lit_col,x
        sta (ep),y
        inc sc_i
        lda sc_i
        cmp nvoices
        bcc @n
        rts

; scope_off: the sprites off (the file chooser's screen)
scope_off:
        lda #<~SC_BITS
        and VIC_SPREN
        sta VIC_SPREN
        rts

        .macro sc_own_tables    ; (scopes.inc: ours, before its own)
sc_x:   .byte 24 + 3*8, 24 + 8*8, 24 + 13*8     ; the sprites' x: columns
sc_lc:  .byte 2, 7, 12, 2, 7, 12                ;  3, 8, 13; the numbers'
sc_hb:  .byte 0, 64, 128, 33, 97, 161           ; each voice's place in sc_spr
        .endmacro
SC_FAST  = 1                        ; (0.29: MIDIPLAY 0.31's, the traces only
        .include "scopes.inc"       ;  as they change) sc_tick ... (common/scopes.inc)

        .pushseg
        .segment "SCOPES"           ; (klang.cfg: $3740-$37FF, the VIC's
sc_spr: .res 192                    ;  first 16 KB) the three sprites
        .assert (sc_spr & 63) = 0, error, "the scopes' sprites: 64-aligned"

        .popseg
