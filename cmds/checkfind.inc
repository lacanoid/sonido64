; ===========================================================================
; checkfind.inc - CHECKLIST: where an entry's program is (docs/CHECKLIST.md,
; Where the programs are). The lists are on the diagnostics disk, the
; programs on others: the list's line "RUN FROM: _ANY_" says where.
;   ANY       CHECKLIST's drive, home's, then drives 8 to 11
;   10        that drive
;   10//DIR/  that folder of it (or disk image), and its ACCS, C, APPS (its GAMES,
;             DEMOS, LANGS too), SYSTEM
; ===========================================================================
        .segment "HICODE"

; find_prog: BUF the command line, its name ru_n long: found, with its
; path and .R64 if that is its name (BUF, k_len, COUNT, k_dev); carry set:
; nowhere, and said so
find_prog:
        lda #<txt_look
        ldy #>txt_look
        jsr msg_e
        ldx #0
:       lda BUF,x
        sta fp_line,x
        beq :+
        inx
        bne :-
:       jsr fp_from
        lda fp_drv
        beq @any
        ldx fp_bn
        bne @path
        jsr fp_drive
        bcs @no
        rts
@path:  sta k_dev
        jsr fp_folders
        bcs @no
        rts
@any:   lda mydrv
        jsr fp_drive
        bcc @r
        jsr fp_home
        bne :+
        lda HM_DRV
        cmp mydrv
        beq :+
        jsr fp_drive
        bcc @r
:       lda #8
@d:     sta fp_d
        cmp mydrv               ; (looked at already)
        beq @nx
        cmp HM_DRV
        bne :+
        jsr fp_home
        beq @nx
        lda fp_d
:       jsr fp_drive
        bcc @r
@nx:    ldx fp_d
        inx
        txa
        cmp #12
        bcc @d
@no:    lda #<txt_nowhere
        ldy #>txt_nowhere
        jsr msg_e
        sec
@r:     rts

; fp_home: Z set: there is a home (common/home.inc)
fp_home:
        lda HM_MARK
        cmp #HM_SET
        rts

; fp_drive: A a drive: the name as it is, then in run64's folder there:
; home's path, else //RUN64/. Carry set: not there
fp_drive:
        sta k_dev
        lda #0
        sta fp_n
        jsr fp_try
        bcc @r
        jsr fp_gp               ; folders?
        bcs @r
        ldx #0
:       lda txt_run64,x
        sta fp_base,x
        inx
        cpx #8
        bne :-
        jsr fp_home
        bne @go
        lda HM_DRV
        cmp k_dev
        bne @go
        ldx #0
:       lda HM_PATH,x
        sta fp_base+2,x
        inx
        cpx HM_LEN
        bcc :-
        inx
        inx
@go:    stx fp_bn
        jmp fp_folders
@r:     rts

; fp_folders: fp_base (fp_bn long, its last "/" with it) on k_dev: the name
; there, and in its ACCS, C, APPS and SYSTEM
fp_folders:
        ldy #0
@f:     ldx #0
:       lda fp_base,x
        sta fp_pre,x
        inx
        cpx fp_bn
        bne :-
:       lda txt_dirs,y          ; "ACCS/:" ...
        sta fp_pre,x
        inx
        iny
        cmp #':'
        bne :-
        stx fp_n
        sty fp_y
        jsr fp_try
        bcc @r
        ldy fp_y
        cpy #txt_dirs_len
        bcc @f
@r:     rts

; fp_try: fp_pre (fp_n long) and the line on k_dev; carry clear: there
fp_try: ldx #0
:       cpx fp_n
        beq :+
        lda fp_pre,x
        sta BUF,x
        inx
        bne :-
:       ldy #0
:       cpx #BK_AT-5            ; (room for .R64 and the $00)
        bcs @r
        lda fp_line,y
        sta BUF,x
        beq :+
        inx
        iny
        bne :-
:       lda fp_n
        clc
        adc ru_n
        sta k_len
        sta COUNT
        jsr sh_r64              ; (NAME.R64 when no NAME)
        jsr sh_there
        clc
        beq @r
        sec
@r:     rts

; fp_gp: carry clear when k_dev has folders: G-P answered with a
; partition's type, not with an error's digits
fp_gp:  lda #3
        ldx #<txt_gp
        ldy #>txt_gp
        jsr SETNAM
        lda #15
        ldx k_dev
        tay
        jsr SETLFS
        jsr OPEN
        bcs @cl
        ldx #15
        jsr CHKIN
        bcs @cl
        jsr CHRIN
        cmp #'0'                ; (carry set: an error's)
@cl:    php
        jsr CLRCHN
        lda #15
        jsr CLOSE
        plp
        rts

; fp_from: the list's "RUN FROM: " line: fp_drv its drive (0: any), fp_base
; its path (fp_bn long, 0: none)
fp_from:
        lda #0
        sta fp_drv
        sta fp_bn
        ldx #0
@l:     cpx n
        beq @r0
        jsr line
        ldy #0
:       cpy kl
        beq @nl
        jsr fp_chr
        cmp txt_from,y
        bne @nl
        iny
        cpy #txt_from_len
        bne :-
        beq @got
@nl:    inx
        bne @l
@r0:    rts
@got:
:       cpy kl                  ; the drive's digits
        beq @r
        jsr fp_chr
        iny
        cmp #' '
        beq :-
        cmp #CH_US
        beq :-
        cmp #'8'
        beq @one
        cmp #'9'
        beq @one
        cmp #'1'                ; 10, 11
        bne @r
        cpy kl
        beq @r
        jsr fp_chr
        iny
        cmp #'0'
        beq :+
        cmp #'1'
        bne @r
:       and #1
        ora #10
        bne @dr
@one:   and #$0F
@dr:    sta fp_drv
        ldx #0                  ; the path
:       cpy kl
        beq :+
        jsr fp_chr
        cmp #CH_US
        beq :+
        cmp #' '
        beq :+
        sta fp_base,x
        inx
        iny
        bne :-
:       cpx #0
        beq @r
        lda fp_base-1,x
        cmp #'/'
        beq :+
        lda #'/'
        sta fp_base,x
        inx
:       stx fp_bn
@r:     rts

; fp_chr: the line's character Y, a shifted letter as the plain one
fp_chr: lda (lp),y
        cmp #$C1
        bcc @r
        cmp #$DB
        bcs @r
        and #$7F
@r:     rts

CH_US = $A4                     ; the "_" round an answer

        .segment "RODATA"
txt_from:    .byte "RUN FROM:"
txt_from_len = * - txt_from
txt_gp:      .byte "G-P"
txt_run64:   .byte "//RUN64/"
txt_dirs:    .byte ":ACCS/:C/:APPS/:APPS/GAMES/:APPS/DEMOS/:APPS/LANGS/:SYSTEM/:"
txt_dirs_len = * - txt_dirs
txt_look:    fcode "LOOKING FOR IT"
             .byte 0
txt_nowhere: fcode "NOT FOUND: ITS DISK IN? SEE RUN FROM"
             .byte 0

        .segment "BSS"
fp_drv:    .res 1
fp_d:      .res 1
fp_y:      .res 1
fp_n:      .res 1               ; fp_pre's length
fp_bn:     .res 1               ; fp_base's
fp_base:   .res 40
fp_pre:    .res 48
fp_line:   .res BK_AT
        .segment "HICODE"
