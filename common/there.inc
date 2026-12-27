; ===========================================================================
; there.inc - is a file there: the launcher's (launcher.inc) for the shells,
; progfind.inc's (FD_THERE) for the programs without that part. SH_LF: a
; file number; sh_t: a byte
; ===========================================================================

; sh_there: Z set (sh_t 0) when an OPEN of BUF's name (k_len) on k_dev
; reads something
sh_there:
        lda k_len
        ldx #<BUF
        ldy #>BUF
        jsr SETNAM
        lda #SH_LF
        ldx k_dev
        ldy #0
        jsr SETLFS
        sty sh_t                ; (Y 0: not 0 when it is not there)
        dec sh_t
        jsr OPEN                ; (no device: carry set, so not looked at)
        bcs @cl
        ldx #SH_LF
        jsr CHKIN
        bcs @cl
        jsr CHRIN               ; its first byte: read, or a timeout
        jsr READST
        sta sh_t
@cl:    jsr CLRCHN
        lda #SH_LF
        jsr CLOSE
        lda sh_t
        rts
