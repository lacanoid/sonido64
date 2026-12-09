; ===========================================================================
; scope.inc - a little oscilloscope of voice 3 (part of main.s)
;
; Only voice 3 can be read: its waveform ($D41B, 8 bits) and envelope
; ($D41C). Once a frame, right after the sound IRQ, 24 samples are read
; in a burst, spaced by the pitch so about two periods fit (at most ~4000
; cycles); each is scaled by the envelope and drawn as a trace in sprite 6
; (24 x 21, not stretched) beside the voices. A click on it plays the
; chosen effect on voice 3 ("scope play").
; ===========================================================================

SCOPE_SPR = 6
SCOPE_BIT = 1 << SCOPE_SPR
SCOPE_DATA = $0380              ; cassette buffer: block 14
SCOPE_COL = 34                  ; text cells it covers: columns 34-36,
SCOPE_ROW = 16                  ; rows 16-18
SCOPE_X = 24 + SCOPE_COL*8
SCOPE_Y = 50 + SCOPE_ROW*8
ENV_SPR = 5                     ; the envelope over time: sprite 5, to the
ENV_BIT = 1 << ENV_SPR          ; right of the scope (columns 37-39)
ENV_DATA = $03C0                ; cassette buffer: block 15
ENV_X = SCOPE_X + 24
SID_ENV3 = $D41C
COL_BLUE = 6

; scope_init: sprite 6 on, empty
scope_init:
        lda #SCOPE_DATA/64
        sta SPR_PTRS+SCOPE_SPR
        lda #<SCOPE_X
        sta $D000+SCOPE_SPR*2
        lda #SCOPE_Y
        sta $D001+SCOPE_SPR*2
        lda VIC_SPRXHI
        .if SCOPE_X > 255
        ora #SCOPE_BIT
        .else
        and #<~SCOPE_BIT
        .endif
        sta VIC_SPRXHI
        lda #COL_BLUE
        sta $D027+SCOPE_SPR
        sta $D027+ENV_SPR
        lda #ENV_DATA/64
        sta SPR_PTRS+ENV_SPR
        lda #<ENV_X
        sta $D000+ENV_SPR*2
        lda #SCOPE_Y
        sta $D001+ENV_SPR*2
        lda VIC_SPRXHI
        ora #ENV_BIT            ; (past x 255)
        sta VIC_SPRXHI
        ldx #62
        lda #0
:       sta ENV_DATA,x
        dex
        bpl :-
        lda VIC_SPREN
        ora #SCOPE_BIT|ENV_BIT
        sta VIC_SPREN
        rts

; scope: sample voice 3 and draw (once a frame)
scope:  jsr env_draw
        ldx sv_fhi+2                ; the gap between samples, by pitch
        lda scope_gap,x
        sta sc_gap
        lda SID_ENV3                ; the envelope: one of 16 levels
        lsr a
        lsr a
        lsr a
        lsr a
        sta sc_env
        ldx #0
@s:     lda SID_OSC3
        sta sbuf,x
        ldy sc_gap
        beq :++
:       dey
        bne :-
:       inx
        cpx #24
        bne @s
        lda sc_env                  ; ptr2 -> ytab + env * 32
        lsr a
        lsr a
        lsr a
        sta ptr2+1
        lda sc_env
        asl a
        asl a
        asl a
        asl a
        asl a
        clc
        adc #<scope_y
        sta ptr2
        lda ptr2+1
        adc #>scope_y
        sta ptr2+1
        ldx #23                     ; sample -> line 0-20
:       lda sbuf,x
        lsr a
        lsr a
        lsr a
        tay
        lda (ptr2),y
        sta sbuf,x
        dex
        bpl :-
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

; scope_play: the chosen effect (or idea, on the ideas page) on voice 3,
; to see it; an effect with its chain as set
scope_play:
        lda lmode
        beq :+
        lda #2
        jmp idea_play_v
:       jsr sel_row
        ldy #11
:       lda (ptr),y
        sta ibuf,y
        dey
        bpl :-
        lda #2                      ; voice 3
        sta ibuf
        lda #<ibuf
        sta ptr2
        lda #>ibuf
        sta ptr2+1
        lda chain
        sta pl_chain
        jmp play_scratch

        .segment "RODATA"

; the gap: a delay loop of 5 cycles a step; two periods of pitch hi*256
; take 2*65536/hi cycles over 23 gaps, less ~14 cycles of sampling
scope_gap:
        .repeat 256, h
        .if h = 0
        .byte 30
        .else
        .byte .max(0, .min(30, (131072 / (23 * h) - 14) / 5))
        .endif
        .endrepeat

; line 0-20 (0 at the top) for envelope level e (0-15) and sample s/8
scope_y:
        .repeat 16, e
        .repeat 32, s
        .byte 10 - ((s * 8 + 4 - 128) * (e * 16 + 8) * 10) / (256 * 128)
        .endrepeat
        .endrepeat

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

        .segment "CODE"

; env_draw: the envelope graph scrolls one pixel left a frame; the new
; column on the right is voice 3's envelope now, filled from the bottom
; (24 frames: about half a second)
env_draw:
        ldx #60
:       asl ENV_DATA+2,x
        rol ENV_DATA+1,x
        rol ENV_DATA,x
        dex
        dex
        dex
        bpl :-
        lda SID_ENV3
        lsr a
        lsr a
        lsr a
        tax
        lda env_h,x                 ; 0-21 lines
        beq @r
        tax
        ldy #60                     ; from the bottom line up
:       lda ENV_DATA+2,y
        ora #1
        sta ENV_DATA+2,y
        dey
        dey
        dey
        dex
        bne :-
@r:     rts

        .segment "RODATA"
env_h:  .byte 0, 1, 2, 2, 3, 4, 4, 5, 6, 6, 7, 8, 8, 9, 10, 10, 11, 11, 12, 13, 13, 14, 15, 15, 16, 17, 17, 18, 19, 19, 20, 21
        .segment "CODE"
