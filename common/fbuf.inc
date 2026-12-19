; ===========================================================================
; fbuf.inc - a program's byte reads and writes on the file API's blocks
; (docs/FILEAPI.md, step 2): CHRIN's and CHROUT's places taken, 256 bytes
; a call (f_call, common/fcall.inc) through the page FB_BUF (the
; program's; not at $D000-$DFFF: the library runs with the I/O in).
;
;   fb_init   A = the open file's number (its secondary address the same),
;             X = the drive: a new file (the next fb_get reads a block)
;   fb_get    A = the next byte, STATUS as CHRIN leaves it ($40 after the
;             last byte, else the error: FE_IO or the KERNAL's 1-9);
;             X, Y kept
;   fb_put    A out (the block written when full); X, Y kept
;   fb_flush  what fb_put holds written (at the end, before CLOSE)
; ===========================================================================

fb_init:
        sta fb_fcb+FC_LFN
        sta fb_fcb+FC_SA
        stx fb_fcb+FC_DEV
        lda #0
        sta fb_r
        lda #1
        sta fb_nd
        rts

fb_get: stx fb_xs
        sty fb_ys
        lda fb_nd
        beq @tk
        ldx #0                  ; a block: 256 bytes, or what is left
        lda #1
        ldy #FN_READ
        jsr fb_do
        bcs :+
        lda #0
:       sta fb_st               ; (0, or the end, or the error)
        stx fb_e
        txa
        bne :+
        tya
        bne :+
        lda fb_st               ; none came
        sta STATUS
        bne @r
:       lda #0
        sta fb_nd
        sta fb_r
        sta STATUS
@tk:    ldx fb_r
        lda FB_BUF,x
        inx
        stx fb_r
        cpx fb_e
        bne @r
        ldx fb_st               ; the block's last byte: its status
        stx STATUS
        inc fb_nd
@r:     ldx fb_xs
        ldy fb_ys
        rts

.ifndef FB_NOPUT
fb_put: stx fb_xs
        ldx fb_r
        sta FB_BUF,x
        inx
        stx fb_r
        bne :+
        pha                     ; 256: written
        sty fb_ys
        lda #1
        jsr fb_wr
        ldy fb_ys
        pla
:       ldx fb_xs
        rts

fb_flush:
        ldx fb_r
        beq :+
        lda #0
fb_wr:  ldy #0
        sty fb_r
        ldy #FN_WRITE
.endif
; fb_do: f_call with fb_fcb, the length X (low) and A (high)
fb_do:  stx fb_fcb+FC_LEN
        sta fb_fcb+FC_LEN+1
        lda #<fb_fcb
        ldx #>fb_fcb
        jmp f_call
.ifndef FB_NOPUT
:       rts
.endif

fb_fcb: .byte 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, <FB_BUF, >FB_BUF
fb_r:   .byte 0                 ; the next byte's place in FB_BUF
fb_e:   .byte 0                 ; the block's end there (0: 256)
fb_nd:  .byte 1                 ; 1: a block to read first
fb_st:  .byte 0                 ; the block's status (f_read's error)
fb_xs:  .byte 0
fb_ys:  .byte 0
