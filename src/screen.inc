; ===========================================================================
; screen.inc - Sonido64's own output: tenths, names, multiplication (part of
; main.s; the shared text output is in common/text.inc)
; ===========================================================================

; print_tenths: num = tenths; sign from sgn (bit 7). 7 columns: "-1924.3"
print_tenths:
        jsr u16_digits
        lda dbuf+3
        cmp #CH_SPACE
        bne :+
        lda #CH_0               ; "0.5", not " .5"
        sta dbuf+3
:       lda #CH_SPACE
        sta obuf
        ldx #3
@c:     lda dbuf,x
        sta obuf+1,x
        dex
        bpl @c
        lda #CH_DOT
        sta obuf+5
        lda dbuf+4
        sta obuf+6
        bit sgn
        bpl @p
        ldx #1                  ; "-" before the first digit
@f:     lda obuf,x
        cmp #CH_SPACE
        bne @m
        inx
        bne @f
@m:     lda #CH_MINUS
        sta obuf-1,x
@p:     ldx #0
@o:     lda obuf,x
        jsr put_char
        inx
        cpx #7
        bne @o
        rts

; print_name: A = effect; its 8-character name (PETSCII -> screen codes)
print_name:
        ldx #0
        stx ptr3+1
        asl a
        rol ptr3+1
        asl a
        rol ptr3+1
        asl a
        rol ptr3+1
        clc
        adc #<fx_names
        sta ptr3
        lda ptr3+1
        adc #>fx_names
        sta ptr3+1
        ldy #0
@l:     lda (ptr3),y
        sty pc_y
        jsr ascii_to_font
        jsr put_char
        ldy pc_y
        iny
        cpy #8
        bne @l
        rts

; mul16: m_r (32 bits) = m_a * m_b (16 bits each). Destroys m_b.
mul16:
        lda #0
        sta m_r+2
        sta m_r+3
        ldx #16
@l:     lsr m_b+1
        ror m_b
        bcc @n
        lda m_r+2
        clc
        adc m_a
        sta m_r+2
        lda m_r+3
        adc m_a+1
        sta m_r+3
@n:     ror m_r+3
        ror m_r+2
        ror m_r+1
        ror m_r
        dex
        bne @l
        rts

; mul_hi: num = (m_a * A:X + $8000) >> 16  (A low, X high of the factor)
mul_hi:
        sta m_b
        stx m_b+1
        jsr mul16
        lda m_r+1
        clc
        adc #$80
        lda m_r+2
        adc #0
        sta num
        lda m_r+3
        adc #0
        sta num+1
        rts
