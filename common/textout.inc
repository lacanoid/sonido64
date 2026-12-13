; ===========================================================================
; textout.inc - text out, counted, pip's and DUP's:
;
;   out      A printed (CHROUT), the column counted (col); X, Y kept
;   msg      the text at t_msg + X, to its $00
;   hex2     A as two hex digits
;   pr24     n24 (3 bytes) in decimal; pr24w: right-aligned in A columns
;
; The program gives: col, tmp, tmp2, n24 (3), t_msg.
; ===========================================================================

; out: A printed (CHROUT), the column counted (col); X, Y kept
out:    pha
        cmp #$0D
        bne :+
        lda #$FF
        sta col
:       inc col
        pla
        jmp CHROUT

; msg: the text at t_msg + X ($00 at its end)
msg:    lda t_msg,x
        beq :+
        jsr out
        inx
        bne msg
:       rts

; hex2: A as two hex digits
hex2:   pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr :+
        pla
        and #$0F
:       cmp #10
        bcc :+
        adc #6
:       adc #'0'
        jmp out

; pr24: n24 (3 bytes) in decimal; pr24w: right-aligned in A columns.
; 24 bits, for a file's bytes (a 1581's reach 800 KB; decimal.inc's dec16
; is 16): n24 divided by 10 until it is 0, the digits on the stack
pr24:   lda #0
pr24w:  sta tmp
        lda #0
        sta tmp2                ; the digits
@d:     lda #0
        ldx #24
:       asl n24
        rol n24+1
        rol n24+2
        rol a
        cmp #10
        bcc :+
        sbc #10
        inc n24
:       dex
        bne :--
        pha
        inc tmp2
        lda n24
        ora n24+1
        ora n24+2
        bne @d
        lda tmp                 ; the spaces before
        sec
        sbc tmp2
        bcc :++
        tax
        beq :++
:       lda #' '
        jsr out
        dex
        bne :-
:       pla
        ora #'0'
        jsr out
        dec tmp2
        bne :-
        rts
