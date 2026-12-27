; ===========================================================================
; staff.inc - the notes sounding on a grand staff, in three sprites one
; above the other, 24 x 63 pixels (ORGEL: docs/ORGEL.md, The staff;
; MIDIPLAY: docs/MIDI.md). A line every 4 pixels, a step of the scale 2:
; middle C in the middle (row 31), B-1 to D-6 around it; a note beyond comes
; an octave nearer, with an 8 above or below. Heads, sharps, ledger lines.
;
; st_on puts the sprites in place; staff makes the picture and shows it
; (the main loop's: when the notes have changed; st_on sets st_chg).
;
; The program gives: ST_COL, ST_ROW (its place on the screen, column and row,
; past pixel 255), ST_SN (its first sprite), ST_SPR (192 bytes the VIC sees,
; 64-aligned), st_buf (195 bytes to make it in; up to 256 are written),
; st_has (Z clear: note st_n sounds; X, Y free), the .defines ST_CODE,
; ST_CODE2, ST_RODATA, ST_BSS (segments), COL_INK, SPR_PTRS, VIC_SPREN,
; VIC_SPRXHI (ports.inc).
; ===========================================================================

ST_BITS  = 7 << ST_SN
ST_N     = 63*3                 ; the picture's bytes, in rows of three
ST_C4    = 28                   ; steps from C-0: middle C, the lowest and
ST_LOW   = 13                   ;  the highest shown
ST_HIGH  = 43
VIC_SPR0X  = $D000
VIC_SPR0Y  = $D001
VIC_SPREXY = $D017
VIC_SPRMC  = $D01C
VIC_SPREXX = $D01D
VIC_SPR0C  = $D027
        .assert 24+ST_COL*8 > 255, error, "ST_COL: the 9th bit"
        .assert (ST_SPR & 63) = 0, error, "ST_SPR: 64-aligned"

        .segment ST_CODE2
; st_on: the sprites placed, coloured; shown when the picture is made
st_on:  ldx #2
:       txa
        clc
        adc #<(ST_SPR/64)
        sta SPR_PTRS+ST_SN,x
        lda #COL_INK
        sta VIC_SPR0C+ST_SN,x
        txa
        asl a
        tay
        lda #<(24+ST_COL*8)
        sta VIC_SPR0X+ST_SN*2,y
        lda st_ys,x
.ifdef ST_ROWV                  ; (CARDS: 8 x its row; ST_ROW 0)
        clc
        adc ST_ROWV
.endif
        sta VIC_SPR0Y+ST_SN*2,y
        dex
        bpl :-
        php                     ; (the pointer's bit: the IRQ's)
        sei
        lda VIC_SPRXHI
        ora #ST_BITS
        sta VIC_SPRXHI
        plp
        lda #0
        sta VIC_SPREXY
        sta VIC_SPRMC
        sta VIC_SPREXX
        inc st_chg
        rts

; staff: the picture made, then shown
        .segment ST_CODE
staff:  lda #0
        sta st_chg
        sta st_p
        sta st_o
        sta st_hi
        sta st_lo
        sta st_s
        sta st_b
        tax
:       sta st_buf,x
        inx
        cpx #ST_N
        bne :-
        ldx #11*3               ; the lines: F-5 to E-4, A-3 to G-2
@l:     lda #$FF
        sta st_buf,x
        sta st_buf+1,x
        sta st_buf+2,x
        txa
        clc
        adc #4*3
        cmp #31*3
        bne :+
        lda #35*3
:       tax
        cmp #55*3
        bne @l
        ldy #0                  ; the clefs
        ldx #8*3
@c:     lda st_cl,y
        ora st_buf,x
        sta st_buf,x
        inx
        inx
        inx
        iny
        cpy #ST_NG
        bne :+
        ldx #35*3
:       cpy #ST_NC
        bne @c
        lda #12                 ; the notes, from C-0 up
        sta st_n
@n:     jsr st_has
        beq :+
        jsr st_note
:       inc st_s
        lda st_s
        cmp #12
        bcc :+
        lda #0
        sta st_s
        lda st_b
        adc #6                  ; (carry set: 7)
        sta st_b
:       inc st_n
        lda st_n
        cmp #120
        bcc @n
        ldx #0                  ; the 8s
        lda st_hi
        beq :+
        jsr st_8
:       ldx #58*3
        lda st_lo
        beq :+
        jsr st_8
:       ldx #62
:       lda st_buf,x
        sta ST_SPR,x
        lda st_buf+63,x
        sta ST_SPR+64,x
        lda st_buf+126,x
        sta ST_SPR+128,x
        dex
        bpl :-
        lda VIC_SPREN
        ora #ST_BITS
        sta VIC_SPREN
        rts

        .segment ST_CODE2
st_8:   ldy #4
:       lda st_8t,y
        sta st_buf,x
        inx
        inx
        inx
        dey
        bpl :-
        rts

; st_note: the note st_s (from C) of the octave whose C is st_b steps up:
; its head, at the right of one it would touch, its sharp, its ledger lines
st_note:
        ldx st_s
        lda st_d,x
        sta st_a
        and #$7F
        clc
        adc st_b
@hi:    cmp #ST_HIGH+1
        bcc @lo
        sbc #7
        sta st_hi               ; (not 0)
        bne @hi
@lo:    cmp #ST_LOW
        bcs :+
        adc #7
        sta st_lo
        bne @lo
:       sta st_t
        sec
        sbc st_p
        sta st_i
        cmp #2
        lda #0
        bcs :+
        lda st_o
        eor #1
:       sta st_o
        tay
        lda st_t
        sta st_p
        lda st_i                ; a third above the last, both in spaces: the
        cmp #2                  ;  line between them away, else they are one
        php
        lda st_t
        jsr st_x
        plp
        bne :+
        lda st_t
        lsr a
        bcc :+
        lda st_buf+7,x
        and #$F0
        sta st_buf+7,x
        lda st_buf+8,x
        and #$7F
        sta st_buf+8,x
:
        lda st_h1,y
        ora st_buf+1,x
        sta st_buf+1,x
        lda st_h2,y
        ora st_buf+2,x
        sta st_buf+2,x
        lda st_e1,y
        ora st_buf-2,x
        sta st_buf-2,x
        lda st_e1,y
        ora st_buf+4,x
        sta st_buf+4,x
        lda st_e2,y
        ora st_buf-1,x
        sta st_buf-1,x
        lda st_e2,y
        ora st_buf+5,x
        sta st_buf+5,x
        bit st_a
        bpl @led
        txa                     ; the sharp: five rows, from two above
        sec
        sbc #6
        tax
        ldy #4
:       lda st_buf,x
        ora #$01
        sta st_buf,x
        lda st_sh,y
        ora st_buf+1,x
        sta st_buf+1,x
        inx
        inx
        inx
        dey
        bpl :-
@led:   lda st_t                ; middle C's line, those above from A-5,
        cmp #ST_C4              ;  below from E-2
        beq st_led
        cmp #ST_C4+12
        bcc @low
        and #$FE
:       jsr st_led
        sbc #2                  ; (carry set)
        cmp #ST_C4+12
        bcs :-
@r:     rts
@low:   cmp #ST_C4-11
        bcs @r
        adc #1
        and #$FE
:       jsr st_led
        clc
        adc #2
        cmp #ST_C4-10
        bcc :-
        rts
; st_led: a ledger line at step A (kept; carry set)
st_led: pha
        jsr st_x
        ldy st_o
        lda st_l1,y
        ora st_buf+1,x
        sta st_buf+1,x
        lda st_l2,y
        ora st_buf+2,x
        sta st_buf+2,x
        pla
        sec
        rts
; st_x: X = step A's row (31 - 2 x its steps from middle C) in st_buf
st_x:   asl a
        eor #$FF
        sec
        adc #31+2*ST_C4
        sta st_i
        asl a
        adc st_i
        tax
        rts

        .segment ST_RODATA
st_ys:  .byte 50+ST_ROW*8, 71+ST_ROW*8, 92+ST_ROW*8
st_d:   .byte 0, $80, 1, $81, 2, 3, $83, 4, $84, 5, $85, 6 ; steps; a sharp
st_h1:  .byte $0F, $00          ; the head: columns 12-16, or 17-21,
st_h2:  .byte $80, $7C
st_e1:  .byte $07, $00          ;  its top and bottom,
st_e2:  .byte $00, $38
st_l1:  .byte $1F, $00          ;  a ledger line
st_l2:  .byte $C0, $FE
st_sh:  .byte $40, $C0, $40, $C0, $40
st_8t:  .byte $E0, $A0, $E0, $A0, $E0
st_cl:                          ; the clefs, columns 0-5: the G's, from row 8
        .byte %00010000
        .byte %00101000
        .byte %00101000
        .byte %00101000
        .byte %00101000
        .byte %00110000
        .byte %00110000
        .byte %00100000
        .byte %01100000
        .byte %10100000
        .byte %10010000
        .byte %10010000
        .byte %10111000
        .byte %11010100
        .byte %11010100
        .byte %10010100
        .byte %01010100
        .byte %00111000
        .byte %00010000
        .byte %00010000
        .byte %00010000
        .byte %01010000
        .byte %01110000
        .byte %00100000
ST_NG = * - st_cl
        .byte %01100000         ; the F's, from row 35
        .byte %10010000
        .byte %11010100
        .byte %11010000
        .byte %00010000
        .byte %00010000
        .byte %00100100
        .byte %00100000
        .byte %01000000
        .byte %10000000
ST_NC = * - st_cl

        .segment ST_BSS
st_chg: .res 1                  ; 1: to be drawn again
st_n:   .res 1                  ; the note, from C, its octave's steps
st_s:   .res 1
st_b:   .res 1
st_t:   .res 1                  ; its step, the last one's, 1: at the right
st_p:   .res 1
st_o:   .res 1
st_a:   .res 1
st_i:   .res 1
st_hi:  .res 1                  ; an 8 above, below
st_lo:  .res 1
