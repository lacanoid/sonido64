; kickreu.inc - KICK64's REU page (E), in its second bank (kickmenu.inc)

        .segment "CODE2"

; draw_reu: the REU's EBR (xdos64's, read only: reulist.inc, reufree.inc):
; XDOS's partition and the free space, then the blocks kept, two a row
draw_reu:
        lda mach
        and #CM_REU
        bne :+
        rts
:       ldx #R_EBR
        ldy #1
        jsr at
        T t_ebr
        jsr pt
        lda #10
        sta col
        lda det_rlast
        jsr rl_read
        bcc :+
        T t_noebr           ; none: a fresh REU, nothing recorded
        jmp pt
:       lda det_rlast
        jsr reu_free
        T t_noxdos
        ldx rf_xp
        beq :+
        T t_xuses
        jsr pt
        lda rf_xused
        ldx rf_xused+1
        sec                     ; (rounded up)
        jsr pkb
        T t_comma
:       jsr pt
        lda rf_free
        ldx rf_free+1
        clc
        jsr pkb
        T t_free
        jsr pt
        lda #0
        sta rb_n
        sta rb_y
@b:     ldx rb_n                ; the blocks
        cpx #7
        bcs @r
        inc rb_n
        jsr rl_block
        bcs @b
        cmp #9                  ; its name, cut to 9
        bcc :+
        lda #9
:       sta rb_l
        lda rb_y
        lsr a
        ldy #10
        bcc :+
        ldy #25
:       clc
        adc #R_EBR+1
        tax
        jsr at
        inc rb_y
        ldx rl_e
:       lda RL_EBR,x
        stx rb_x
        jsr pchr
        ldx rb_x
        inx
        dec rb_l
        bne :-
        lda #' '
        jsr pchr
        lda rl_pages
        ldx #0
        sec
        jsr pkb
        jmp @b
@r:     rts

; pkb: A/X pages as KB, "439K" (carry set: rounded up)
pkb:    sta pw
        stx pw+1
        lda #0
        bcc :+
        lda #3
:       adc pw                  ; (carry clear here)
        sta pw
        bcc :+
        inc pw+1
:       ldx #2
:       lsr pw+1
        ror pw
        dex
        bne :-
        jsr pdw
        lda #'K'
        jmp pchr

