; ===========================================================================
; sector1.inc - a file's first block: found, read, changed by the caller in
; place, written back (GETINFO's letters, docs/MINIBENCH.md, GET INFO).
; The file's length and its chain of blocks stay as they are: only the
; bytes of the one block change. With the DOS's block commands, so on a
; 1541, 1571, 1581 and their images (sd2iec's, VICE's); a drive without
; them (sd2iec on its card's files, the Ultimate's IEC drive) answers with
; an error, which is told.
;
;   s1_find   the file S1_NAME (s1_len characters, its name as the
;             directory has it) on drive s1_drv: its first block's track
;             and sector (s1_t, s1_s), from the directory (the header at
;             40/0, a 1581's, else 18/0)
;   s1_read   that block into S1_BUF (256 bytes; 0-1 the link to the next)
;   s1_write  S1_BUF written back to it (then a block of another track
;             read, so a 1581's track cache is written out; S1_BUF lost)
; Each: carry set on an error, s1_err the drive's answer's number (0-99;
; 62 for a file not found), the error channel read after every command.
; Needs: S1_BUF (256 bytes), S1_NAME; the channels 5 (the buffer) and 15
; (commands), kept open only while one of them runs. No zero page.
; ===========================================================================

S1_LF  = 5                      ; the block's channel (and secondary)

        .segment "CODE"

; s1_find: the file's first block (s1_t, s1_s)
s1_find:
        lda #40                 ; the header: a 1581's at 40/0, else 18/0
        sta s1_t
        lda #0
        sta s1_s
        jsr s1_rd
        bcs @old
        lda S1_BUF+2
        cmp #'D'
        beq @dir
@old:   lda #18
        sta s1_t
        lda #0
        sta s1_s
        jsr s1_rd
        bcs @r
@dir:   lda S1_BUF              ; the directory's first block
        ldx S1_BUF+1
@blk:   sta s1_t
        stx s1_s
        jsr s1_rd
        bcs @r
        lda #0                  ; its 8 entries, 32 bytes each
@ent:   sta s1_tmp
        tax
        lda S1_BUF+2,x          ; (a used entry: a type)
        beq @nx
        ldy #0
@ch:    lda S1_BUF+5,x          ; the name, padded with $A0
        cpy s1_len
        beq @end
        cmp S1_NAME,y
        bne @nx
        inx
        iny
        cpy #16
        bne @ch
        beq @hit
@end:   cmp #$A0
        bne @nx
@hit:   ldx s1_tmp
        lda S1_BUF+3,x
        sta s1_t
        lda S1_BUF+4,x
        sta s1_s
        clc
        rts
@nx:    lda s1_tmp              ; the next entry
        clc
        adc #32
        bne @ent
        lda S1_BUF              ; the next block of the directory
        beq @nf
        ldx S1_BUF+1
        jmp @blk
@nf:    lda #62                 ; FILE NOT FOUND
        sta s1_err
        sec
@r:     rts

; s1_read: the block s1_t, s1_s into S1_BUF
s1_read:
s1_rd:  jsr s1_open
        bcs s1_close
        lda #'1'                ; "U1 5 0 T S"
        jsr s1_u
        bcs s1_close
        jsr s1_bp
        bcs s1_close
        ldx #S1_LF
        jsr CHKIN
        ldy #0
:       jsr CHRIN
        sta S1_BUF,y
        iny
        bne :-
        clc
s1_close:
        php
        jsr CLRCHN
        lda #S1_LF
        jsr CLOSE
        lda #15
        jsr CLOSE
        plp
        rts

; s1_write: S1_BUF back to the block s1_t, s1_s
s1_write:
        jsr s1_open
        bcs s1_close
        jsr s1_bp
        bcs s1_close
        ldx #S1_LF
        jsr CHKOUT
        ldy #0
:       lda S1_BUF,y
        jsr CHROUT
        iny
        bne :-
        jsr CLRCHN
        lda #'2'                ; "U2 5 0 T S"
        jsr s1_u
        jsr s1_close
        bcs @r
        lda s1_t                ; a block of another track read: a 1581
        pha                     ;  writes its track's cache out then
        ldx #40                 ;  (not at once after U2: lost at a reset)
        cmp #40
        bne :+
        dex
:       stx s1_t
        lda s1_s
        pha
        lda #0
        sta s1_s
        jsr s1_rd               ; (its answer not looked at: 66 on a 1541)
        pla
        sta s1_s
        pla
        sta s1_t
        clc
@r:     rts

; s1_open: the command channel and a buffer ("#") on drive s1_drv
s1_open:
        jsr CLALL
        lda #0
        jsr SETNAM
        lda #15
        ldx s1_drv
        tay
        jsr SETLFS
        jsr OPEN
        bcs @no
        lda #1
        ldx #<s1_hash
        ldy #>s1_hash
        jsr SETNAM
        lda #S1_LF
        ldx s1_drv
        tay
        jsr SETLFS
        jsr OPEN
        bcs @no
        jmp s1_st
@no:    lda #74                 ; (no drive: as DRIVE NOT READY)
        sta s1_err
        sec
        rts

; s1_bp: "B-P 5 0": the buffer's pointer to its start
s1_bp:  ldx #0
:       lda s1_tbp,x
        sta s1_cmd,x
        inx
        cpx #S1_TBP_N
        bne :-
        jmp s1_send

; s1_u: "UA 5 0 T S" (A: 1 read, 2 write)
s1_u:   sta s1_cmd+1
        lda #'U'
        sta s1_cmd
        lda #' '
        sta s1_cmd+2
        lda #'5'
        sta s1_cmd+3
        lda #' '
        sta s1_cmd+4
        lda #'0'
        sta s1_cmd+5
        ldx #6
        lda s1_t
        jsr s1_dec
        lda s1_s
        jsr s1_dec
; s1_send: the command s1_cmd (X characters) sent; then the drive's answer
s1_send:
        stx s1_tmp
        ldx #15
        jsr CHKOUT
        ldx #0
:       lda s1_cmd,x
        jsr CHROUT
        inx
        cpx s1_tmp
        bne :-
        lda #$0D
        jsr CHROUT
        jsr CLRCHN
; s1_st: the drive's answer: s1_err its number; carry set when 20 or more
s1_st:  ldx #15
        jsr CHKIN
        jsr CHRIN               ; the two digits
        and #$0F
        sta s1_err
        asl a
        asl a
        adc s1_err
        asl a
        sta s1_err
        jsr CHRIN
        and #$0F
        adc s1_err
        sta s1_err
:       jsr CHRIN               ; the rest of the line
        cmp #$0D
        beq :+
        jsr READST
        beq :-
:       jsr CLRCHN
        lda s1_err
        cmp #20
        rts

; s1_dec: " " and A in decimal at s1_cmd + X (X past it)
s1_dec: pha
        lda #' '
        sta s1_cmd,x
        inx
        pla
        ldy #'0'-1
:       iny
        sec
        sbc #10
        bcs :-
        adc #10+'0'
        cpy #'0'
        beq :+
        pha
        tya
        sta s1_cmd,x
        inx
        pla
:       sta s1_cmd,x
        inx
        rts

        .segment "RODATA"
s1_hash: .byte "#"
s1_tbp:  .byte "B-P 5 0"
S1_TBP_N = * - s1_tbp

        .segment "BSS"
s1_drv:  .res 1
s1_len:  .res 1
s1_t:    .res 1
s1_s:    .res 1
s1_err:  .res 1
s1_tmp:  .res 1
s1_cmd:  .res 16
