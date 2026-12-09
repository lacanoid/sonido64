; ===========================================================================
; text.inc - text output and numbers on the 40 x 25 screen, in the
; chars14_mac font (shared by Sonido64 and Minibench)
;
; put_char and the routines built on it write at scr and keep X.
; Needs from the program: SCREEN, COLRAM; in zero page (declared before
; any use, so ca65 sees them as such): scr and colp (the output position
; on the screen and in colour RAM), ptr, ptr3.
; ===========================================================================

        .segment "BSS"
cur_row:  .res 1
pcolor:   .res 1                ; paper colour for put_char
num:      .res 2
dbuf:     .res 5
pc_n:     .res 1
pc_t:     .res 1
pc_y:     .res 1
pc_w:     .res 1

        .segment "RODATA"
pow_lo: .byte <10000, <1000, <100, <10
pow_hi: .byte >10000, >1000, >100, >10

row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrepeat
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrepeat

        .segment "CODE"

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

