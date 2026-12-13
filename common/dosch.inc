; ===========================================================================
; dosch.inc - the drive's command channel and its answer, pip's and DUP's
; (docs/DEVICES.md, The error channel):
;
;   f_open   the file obuf (obl) opened as A (its secondary the same) on
;            drive X, then st_get on channel Y
;   st_get   the answer from command channel X into sbuf (slen); carry
;            set when it is an error (20 or more)
;   st_chk   st_get; an error shown, then abort
;   pr_st    the answer printed, a line (crlf: a RETURN)
;   copen    the command channel Y opened to drive A: ?NO DRIVE and abort
;            when it does not answer (talked to, it would hang)
;
; The program gives: tmp, tmp2, tmp3, obuf, obl, sbuf (40), slen, out,
; msg, t_msg, t_nodrv, abort.
; ===========================================================================

; f_open: the file obuf (obl) opened as A (its secondary the same) on
; drive X; its drive's answer (st_get, channel dcl or LF_C1 in Y)
f_open: sta tmp
        stx tmp2
        sty tmp3
        lda obl
        ldx #<obuf
        ldy #>obuf
        jsr SETNAM
        lda tmp
        ldx tmp2
        tay
        jsr SETLFS
        jsr OPEN
        ldx tmp3
        ; (falls into st_get)

; st_get: the drive's answer from command channel X into sbuf (slen);
; carry set when it is an error (20 or more)
st_get: lda #'0'
        sta sbuf
        jsr CHKIN
        ldy #0
        bcs @e
@r:     jsr CHRIN
        cmp #$0D
        beq @e
        sta sbuf,y
        iny
        cpy #39
        bcs @e
        lda STATUS
        beq @r
@e:     sty slen
        jsr CLRCHN
        lda sbuf
        cmp #'2'
        rts

; st_chk: st_get on channel X; an error shown, then abort
st_chk: jsr st_get
        bcc :+
        jsr pr_st
        jmp abort
:       rts

; pr_st: the drive's answer (sbuf), a line
pr_st:  ldx #0
:       cpx slen
        bcs crlf
        lda sbuf,x
        jsr out
        inx
        bne :-
crlf:   lda #$0D
        jmp out

; copen: the command channel Y (LF_C1, LF_C2) to drive A; ?NO DRIVE and
; abort when it does not answer (talked to, it would hang)
copen:  sta tmp
        sty tmp2
        lda #0
        sta STATUS
        lda tmp
        jsr LISTEN
        lda #$6F
        jsr SECOND
        jsr UNLSN
        bit STATUS
        bpl :+
        ldx #t_nodrv-t_msg
        jsr msg
        jmp abort
:       lda #0
        jsr SETNAM
        lda tmp2
        ldx tmp
        ldy #15
        jsr SETLFS
        jmp OPEN
