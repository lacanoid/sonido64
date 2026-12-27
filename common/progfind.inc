; ===========================================================================
; progfind.inc - where a program is (docs/INSTALL.md, Programs in folders;
; the user: "cli and bench can use assigns to find bin and tools, no?"):
; its name in C:, TOOL: and home. C: and TOOL: are assigns (xdos64 with an
; REU), else the folders BIN and TOOLS in home. CLI's find (imon/amon.inc)
; and hm_line with HM_FIND (home.inc) go through the places in turn.
;
; The includer gives: fd_buf (89 bytes: the command line as it was), fd_len
; (its name's length), fd_nm (where the bare name starts in it), fd_i (the
; place), fd_exp (32 bytes or more), FD_LDEV (a variable: the drive a name
; without one means), fd_xd (Z set: xdos64 is there), home.inc's names,
; ultapi.inc (xcall), keep.inc. FD_THERE = 1: sh_there here (no shell's
; launcher), fd_sht its byte. FD_XDHERE = 1: fd_xd here
; ===========================================================================

; fd_at: BUF, k_len, COUNT, k_dev for the name in the place X (0 C:,
; 1 TOOL:, 2 home); carry set: no such place, or no room for its path
fd_at:  cpx #2
        beq @home
        ldy fd_as_i,x           ; "C:" or "TOOL:" and the name
        ldx #0
:       lda fd_txt,y
        sta fd_exp,x
        inx
        iny
        cmp #':'
        bne :-
        ldy fd_nm
:       lda fd_buf,y
        sta fd_exp,x
        inx
        iny
        cpy fd_len
        bcc :-
        txa
        ldx #<fd_exp
        ldy #>fd_exp
        jsr fd_as
        bcc fd_ok
        ldx fd_i                ; not assigned: the folder in home
@home:  lda HM_MARK
        cmp #HM_SET
        bne fd_no
        lda HM_DRV
        sta k_dev
        ldy fd_hm_i,x           ; (home: "" after the path)
        ldx #0
        lda #'/'
        sta BUF
        sta BUF+1
:       lda HM_PATH,x
        sta BUF+2,x
        inx
        cpx HM_LEN
        bne :-
:       lda fd_txt,y            ; "BIN/", "TOOLS/", then ":"
        sta BUF+2,x
        inx
        iny
        cmp #':'
        bne :-
        inx
        inx
        ldy fd_nm
:       lda fd_buf,y
        sta BUF,x
        inx
        iny
        cpy fd_len
        bcc :-
; fd_args: the name in BUF, X long: the rest of the line after it
fd_args:
        stx k_len
        stx COUNT
        ldy fd_len
:       lda fd_buf,y
        sta BUF,x
        beq fd_ok
        inx
        iny
        cpx #89
        bcc :-
fd_no:  sec                     ; (too long)
        rts
fd_ok:  clc
        rts

; fd_as: A, X/Y a name NAME:REST: with an assign NAME:, in BUF as its
; drive takes it, k_dev the drive, the arguments after it; else carry set
fd_as:  jsr SETNAM
        jsr fd_xd
        bne fd_no
        lda #1                  ; (channel 15's names are left alone)
        ldx FD_LDEV
        ldy #0
        jsr SETLFS
        lda #FAS_RES
        xcall "f_assign"
        bcs fd_no
        lda FNADR+1             ; (as it was: not an assign's form)
        cmp #>AS_BUF
        bne fd_no
        lda FA
        sta k_dev
        ldx #0
:       cpx FNLEN
        beq fd_args
        lda AS_BUF,x
        sta BUF,x
        inx
        cpx #60
        bcc :-
        rts

fd_txt: .byte "C:"
fd_t1:  .byte "TOOL:"
fd_h0:  .byte "BIN/:"
fd_h1:  .byte "TOOLS/"
fd_h2:  .byte ":"
fd_as_i: .byte 0, fd_t1-fd_txt
fd_hm_i: .byte fd_h0-fd_txt, fd_h1-fd_txt, fd_h2-fd_txt

.ifdef FD_THERE
SH_LF   = 14
sh_t    = fd_sht
        .include "there.inc"
.endif
.ifdef FD_XDHERE
fd_xd:  lda XSIG                ; (the core's stub there?)
        cmp #'X'
        bne :+
        lda XSIG+1
        cmp #'U'
:       rts
.endif
