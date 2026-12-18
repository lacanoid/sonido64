; ===========================================================================
; fakept.inc - a test build only (MB_FAKEPT = 1, docs/PARTITIONS.md): drive
; FK_DRV, VICE's host-folder drive, made to look like the Ultimate's
; software IEC drive. Its folder holds one folder a partition (FK_DIRS)
; and PARTS.LST (a "$=P" listing as the Ultimate sends it, in each). Every
; command to it passes cmd_status's start (fk_cmd):
;   G-P      answered here: type 1, the partition, its name
;   CPn      the host's root (CD:.. as deep as it is), then CD:its folder;
;            answered 02,PARTITION SELECTED
;   CD//     the same, to the partition's folder (VICE's drive takes no //)
;   CD← and CD:..  71,DIRECTORY ERROR when fk_bug says (1: CD←, 2: both:
;            the Ultimate's answer in FEEDBACK-0.73-015), else CD:..
;   CD:NAME  sent, the depth counted
; ===========================================================================

FK_DRV = 9
        .segment "CODE"         ; (build it with MB_DRIVE_U=0: room in MAIN)

fk_dirp: .byte "PARTS.LST"
FK_DIRN = * - fk_dirp

; fk_cmd: cmd_status's start: A = length, X/Y -> the command
fk_cmd: sta fk_a
        stx fk_x
        sty fk_y
        lda fk_in
        bne @pass
        lda drive
        cmp #FK_DRV
        bne @pass
        ldy #0
        jsr fk_ch
        cmp #'G'
        jeq @gp
        cmp #'C'
        bne @pass
        iny
        jsr fk_ch
        cmp #'P'
        jeq @cp
        cmp #'D'
        bne @pass
        iny
        jsr fk_ch
        cmp #'/'
        jeq @root
        cmp #$5F
        beq @up1
        cmp #':'
        bne @pass
        iny
        jsr fk_ch
        cmp #'.'
        beq @up2
        jsr fk_real             ; CD:NAME
        lda d_ok
        jeq @done
        inc fk_dep
        jmp @done
@pass:  lda fk_a
        ldx fk_x
        ldy fk_y
        rts
@up1:   lda fk_bug
        bne @e71
        beq @up
@up2:   lda fk_bug
        cmp #2
        beq @e71
@up:    jsr fk_dotdot
        jmp @done
@e71:   ldx #fk_71n-1
:       lda fk_71,x
        sta d_buf,x
        dex
        bpl :-
        lda #fk_71n
        sta d_n
        lda #0
        sta d_ok
        beq @done
@gp:    lda #1
        sta d_buf
        lda #$E2
        sta d_buf+1
        lda fk_part
        sta d_buf+2
        ldx #15
        lda #$A0
:       sta d_buf+3,x
        dex
        bpl :-
        jsr fk_name             ; (ptr3, Y = its length)
        dey
        bmi :++
:       lda (ptr3),y
        sta d_buf+3,y
        dey
        bpl :-
:       lda #19
        sta d_n
        lda #1
        sta d_ok
        bne @done
@cp:    iny
        jsr fk_ch
        and #$0F
        sta fk_part
@root:  jsr fk_top
        ldx #fk_02n-1
:       lda fk_02,x
        sta d_buf,x
        dex
        bpl :-
        lda #fk_02n
        sta d_n
        lda #1
        sta d_ok
@done:  pla                     ; (cmd_status's caller)
        pla
        rts

; fk_ch: A = the command's byte Y
fk_ch:  lda fk_x
        sta @a+1
        lda fk_y
        sta @a+2
@a:     lda $FFFF,y
        rts

; fk_real: the command (fk_a, fk_x, fk_y) sent to the drive as it is
fk_real:
        inc fk_in
        lda fk_a
        ldx fk_x
        ldy fk_y
        jsr cmd_status
        dec fk_in
        rts

; fk_dotdot: CD:.. once, the depth counted
fk_dotdot:
        inc fk_in
        lda #fk_ddn
        ldx #<fk_dd
        ldy #>fk_dd
        jsr cmd_status
        dec fk_in
        lda d_ok
        beq :+
        lda fk_dep
        beq :+
        dec fk_dep
:       rts

; fk_top: to the host's root, then into the partition's folder
fk_top: lda fk_dep
        beq @in
        jsr fk_dotdot
        jmp fk_top
@in:    lda fk_part
        beq @r
        jsr fk_name
        lda #'C'
        sta fk_cd
        lda #'D'
        sta fk_cd+1
        lda #':'
        sta fk_cd+2
        sty fk_t
        dey
:       lda (ptr3),y
        sta fk_cd+3,y
        dey
        bpl :-
        lda fk_t
        clc
        adc #3
        ldx #<fk_cd
        ldy #>fk_cd
        inc fk_in
        jsr cmd_status
        dec fk_in
        lda #1
        sta fk_dep
@r:     rts

; fk_name: ptr3 = the partition fk_part's name, Y = its length
fk_name:
        ldx #<fk_n1
        ldy #fk_n1n
        lda fk_part
        cmp #2
        bne :+
        ldx #<fk_n2
        ldy #fk_n2n
:       stx ptr3
        lda #>fk_n1
        sta ptr3+1
        rts
        .assert >fk_n1 = >fk_n2, error, "fk_name: one page"

fk_n1:  .byte "SD"
fk_n1n = * - fk_n1
fk_n2:  .byte "RAMDISK"
fk_n2n = * - fk_n2
fk_dd:  .byte "CD:.."
fk_ddn = * - fk_dd
fk_71:  .byte "71,DIRECTORY ERROR,00,00"
fk_71n = * - fk_71
fk_02:  .byte "02,PARTITION SELECTED,01,00"
fk_02n = * - fk_02

        .segment "BSS"
fk_a:    .res 1
fk_x:    .res 1
fk_y:    .res 1
fk_in:   .res 1
fk_dep:  .res 1                 ; the host folder's depth below FK_DRV's root
fk_part: .res 1                 ; the partition chosen (0: none yet)
fk_bug:  .res 1                 ; 1: CD← refused, 2: CD:.. too (71)
fk_t:    .res 1
fk_cd:   .res 3+16
        .segment "HICODE2"
