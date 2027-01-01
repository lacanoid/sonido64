; A program is compiled: the time it took, its first line (RUN 100), the lines'
; table to its place (REM ** KF), and off. Runs at LINEB ($9E00), kept in the
; editor's part (cbbuild.py), by then only in the REU if there is one. The
; editor's MAKE uses ptime.
        .assert * = LINEB, error
        jmp fini
; how long it took: 12.3 S
ptime:  BASIN
        ldx #0
        stx WP
        sec
        lda TIME+2
        sbc ct0
        sta VX
        lda TIME+1
        sbc ct0+1
        sta VX+1
@l:     sec
        lda VX
        sbc #60
        tay
        lda VX+1
        sbc #0
        bcc @d
        sta VX+1
        sty VX
        inx
        bne @l
        inc WP
        bne @l
@d:     lda WP
        jsr LINPRT
        lda #'.'
        jsr CHROUT
        lda VX
        ldx #'0'-1
        sec
@t:     inx
        sbc #6
        bcs @t
        txa
        jsr CHROUT
        BASOUT
        jsr rt_ptxt
        .byte " S  ", 13, 0
        rts
fini:   jsr ptime
        lda code
        ldx code+1
        ldy entry
        bne @at
        ldy entry+1
        beq @go
@at:    lda entry
        sta LINNUM
        lda entry+1
        sta LINNUM+1
        lda #$FF
        sta CURLIN+1
        jsr findln
        lda WP
        ldx WP+1
@go:    sta R
        stx R+1
        lda htop+1              ; the lines' table to its place (KF)
        sta WP+1
        clc
        adc ltop+1
        sec
        sbc #>BASTOP
        sta VX+1
        lda #0
        sta WP
        sta VX
        ldy htop
@mt:    lda (WP),y
        sta (VX),y
        iny
        bne @mt
        inc VX+1
        inc WP+1
        lda WP+1
        cmp #>BASTOP
        bne @mt
.ifdef C128
        jmp off
.else
        jmp go
.endif
