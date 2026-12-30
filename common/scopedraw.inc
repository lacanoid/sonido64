; ===========================================================================
; scopedraw.inc - an oscilloscope's trace: 24 samples drawn as a line in a
; sprite (24 x 21), as KLING has it since its scope (apps/kling/scope.inc);
; shared with KLANG's scopes (0.20, cmds/klang.s).
;
; scope_trace: the sprite at SCOPE_DATA cleared, then each of the 24
; columns a vertical line from the last sample's height to this one's:
; sbuf (24 bytes) holds the heights, lines 0-20 (0 at the top). The
; includer gives SCOPE_DATA and the variables sbuf, sc_prev, sc_to, sc_y;
; X and Y used. Included where the code is to be (KLING: inside its
; scope routine, which goes on into it); its tables go to RODATA (or,
; with SC_SEGS = 1, the .define SCOPE_RODATA's).
; ===========================================================================

.ifndef SC_SEGS                     ; (the tables' segment: RODATA, or
.define SCOPE_RODATA "RODATA"       ;  with SC_SEGS SCOPE_RODATA's)
.endif
scope_trace:
        lda #0                      ; clear the sprite
        ldx #62
:       sta SCOPE_DATA,x
        dex
        bpl :-
        ldx #0                      ; each column: a line from the last
        lda sbuf
        sta sc_prev                 ; sample's height to this one's
@c:     lda sbuf,x
        cmp sc_prev
        bcs :+
        ldy sc_prev                 ; going up: from this one to the last
        sta sc_prev
        tya
:       sta sc_to                   ; from sc_prev (top) to sc_to
        ldy sc_prev
@p:     lda scope_row3,y
        clc
        adc scope_xbyte,x
        sty sc_y
        tay
        lda SCOPE_DATA,y
        ora scope_xmask,x
        sta SCOPE_DATA,y
        ldy sc_y
        cpy sc_to
        iny
        bcc @p
        lda sbuf,x
        sta sc_prev
        inx
        cpx #24
        bne @c
        rts

        .pushseg
        .segment SCOPE_RODATA
scope_row3:
        .repeat 21, i
        .byte i * 3
        .endrepeat
scope_xbyte:
        .repeat 24, i
        .byte i / 8
        .endrepeat
scope_xmask:
        .repeat 24, i
        .byte $80 >> (i .mod 8)
        .endrepeat
        .popseg
