; ===========================================================================
; screen.inc - text output, numbers and multiplication (part of main.s)
;
; put_char and the routines built on it write at scr and keep X.
; ===========================================================================

; clear_screen: spaces everywhere, light grey text
clear_screen:
        ldx #0
@l:     lda #CH_SPACE
        sta SCREEN,x
        sta SCREEN+$100,x
        sta SCREEN+$200,x
        sta SCREEN+$2E8,x
        lda #COL_PAPER
        sta COLRAM,x
        sta COLRAM+$100,x
        sta COLRAM+$200,x
        sta COLRAM+$2E8,x
        inx
        bne @l
        rts

; set_pos: X = row, A = column
set_pos:
        stx cur_row
        clc
        adc row_lo,x
        sta scr
        lda row_hi,x
        adc #0
        sta scr+1
        clc                     ; colour RAM: $D400 further
        adc #>(COLRAM-SCREEN)
        sta colp+1
        lda scr
        sta colp
        rts

; at_col: A = column on the row of the last set_pos
at_col:
        ldx cur_row
        jmp set_pos

; put_char: A = character, in paper colour pcolor; then the next column
put_char:
        ldy #0
        sta (scr),y
        lda pcolor
        sta (colp),y
        inc scr
        inc colp
        bne :+
        inc scr+1
        inc colp+1
:       rts

put_space:
        lda #CH_SPACE
        jmp put_char

; put_spaces: A = how many
put_spaces:
        sta pc_n
@l:     jsr put_space
        dec pc_n
        bne @l
        rts

; read_byte: A = (ptr), ptr + 1. Keeps X.
read_byte:
        ldy #0
        lda (ptr),y
        inc ptr
        bne :+
        inc ptr+1
:       rts

; print_texts: ptr -> entries (row, column, paper colour, characters, $FF),
; $FF at the end
print_texts:
@ent:   jsr read_byte
        cmp #$FF
        beq @done
        tax
        jsr read_byte
        jsr set_pos
        jsr read_byte           ; paper colour
        sta pcolor
@ch:    jsr read_byte
        cmp #$FF
        beq @ent
        jsr put_char
        jmp @ch
@done:  lda #COL_PAPER
        sta pcolor
        rts

; print_n: X = count, ptr3 -> screen codes
print_n:
        ldy #0
@l:     lda (ptr3),y
        sty pc_y
        jsr put_char
        ldy pc_y
        iny
        dex
        bne @l
        rts

; print_hex: A as two hex digits; print_hex1: low nibble of A
print_hex:
        pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr print_hex1
        pla
print_hex1:
        and #$0F
        cmp #10
        bcc @dig
        sbc #9                  ; carry set: 10 -> 1
        ora #CH_A-1             ; "A"
        jmp put_char
@dig:   ora #CH_0
        jmp put_char

; print_dec3: A as 3 decimal digits, leading zeros as spaces
print_dec3:
        sta num
        lda #0
        sta num+1
        ldx #3
        jmp print_u16w

; u16_digits: num -> dbuf (5 screen code digits, leading zeros as spaces).
; Destroys num.
u16_digits:
        ldx #0
@p:     ldy #0
@s:     lda num
        sec
        sbc pow_lo,x
        sta pc_t
        lda num+1
        sbc pow_hi,x
        bcc @d
        sta num+1
        lda pc_t
        sta num
        iny
        bne @s
@d:     tya
        ora #CH_0
        sta dbuf,x
        inx
        cpx #4
        bne @p
        lda num
        ora #CH_0
        sta dbuf+4
        ldx #0
@z:     lda dbuf,x
        cmp #CH_0
        bne @e
        lda #CH_SPACE
        sta dbuf,x
        inx
        cpx #4
        bne @z
@e:     rts

; print_u16w: num, right-aligned in X columns (1-5)
print_u16w:
        stx pc_n
        jsr u16_digits
        lda #5
        sec
        sbc pc_n
        tax
@l:     lda dbuf,x
        jsr put_char
        inx
        cpx #5
        bne @l
        rts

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

; ascii_to_font: A = a name's character (PETSCII upper case = ASCII
; $20-$5F) -> its code in the font
ascii_to_font:
        cmp #$20
        bcc @q
        cmp #$40
        bcs :+
        ora #$80                ; space, digits, punctuation: $A0-$BF
        rts
:       cmp #$60
        bcs @q
        adc #$40                ; letters: $80-$9F (carry clear)
        rts
@q:     lda #CH_QUEST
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
