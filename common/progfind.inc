; ===========================================================================
; progfind.inc - where a program is (docs/INSTALL.md, Programs in folders;
; the user: "cli and bench can use assigns to find bin and tools, no?"):
; its name in C:, ACC:, APP: and home. These are assigns (xdos64 with an
; REU), each with one place or more (ASSIGN C: ... /A: fd_pl counts them),
; else the folders C, ACCS and APPS in home. Then home's SYSTEM (UBENCH,
; CLI, XDOS64 ...: a folder only, as SYS: is home) and home. CLI's find (imon/amon.inc)
; and hm_line with HM_FIND (home.inc) go through the places in turn.
;
; A name with a folder, GAMES/BALLS (APPS has LANGS, DEMOS, GAMES), is in
; APP: only: one look, no other place.
;
; The includer gives: fd_buf (89 bytes: the command line as it was), fd_len
; (its name's length), fd_nm (where the bare name starts in it), fd_i (the
; place), fd_exp (32 bytes or more), FD_LDEV (a variable: the drive a name
; without one means), fd_xd (Z set: xdos64 is there), home.inc's names,
; ultapi.inc (xcall), keep.inc. FD_THERE = 1: sh_there here (no shell's
; launcher), fd_sht its byte. FD_XDHERE = 1: fd_xd here
; ===========================================================================

; fd_at: BUF, k_len, COUNT, k_dev for the name in the place X (0 C:,
; 1 ACC:, 2 APP:, 3 SYSTEM, 4 home), the place's fd_pl'th; carry set: no such place, or no
; room for its path (fd_pl 0 again). Not there: INC fd_pl, the same X
FD_SYS  = 3                     ; home's SYSTEM
FD_HOME = 4                     ; the last place
FD_APP  = 2                     ; APP:, the one for GAMES/BALLS
fd_at:  ldy fd_len              ; a folder in the name?
:       cpy fd_nm
        beq :+
        dey
        lda fd_buf,y
        cmp #'/'
        bne :-
        cpx #FD_APP
        bne @no
:       cpx #FD_SYS
        bcs @home
        ldy fd_hm_i,x           ; "C:", "ACC:", "APP:" (the folder's
        ldx #0                  ;  first three letters) and the name
:       cpx #3
        beq :+
        lda fd_txt,y
        cmp #'/'
        beq :+
        sta fd_exp,x
        inx
        iny
        bne :-
:       lda #':'
        sta fd_exp,x
        inx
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
        bcs @nas
        lda BUF                 ; (no path, the program's own drive: where
        cmp #'/'                ;  it is looked for anyway; APP: on a disk)
        beq @ok
        lda k_dev
        cmp FD_LDEV
        beq @no
@ok:    clc
        rts
@no:    jmp fd_no
@nas:   ldx fd_i                ; not assigned: the folder in home
@home:  lda fd_pl               ; (one only)
        bne @no
        lda HM_MARK
        cmp #HM_SET
        bne @no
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
:       lda fd_txt,y            ; "C/", "ACCS/", "APPS/" ..., then ":"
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
        jsr fd_split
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
fd_no:  lda #0                  ; (or too long)
        sta fd_pl
fd_ns:  sec                     ; (fd_as's too: fd_pl kept, fd_at asks)
        rts
fd_ok:  clc
        rts
fd_pl:  .byte 0
fd_nc:   .byte 0                 ; the name in BUF, its last "/"
fd_sl:   .byte 0

; fd_as: A, X/Y a name NAME:REST: with an assign NAME:, in BUF as its
; drive takes it, k_dev the drive, the arguments after it; else carry set
fd_as:  jsr SETNAM
        jsr fd_xd
        bne fd_ns
        lda #1                  ; (channel 15's names are left alone)
        ldx FD_LDEV
        ldy #0
        jsr SETLFS
        lda #FAS_NTH
        ldx fd_pl
        xcall "f_assign"
        bcs fd_ns
        lda FNADR+1             ; (as it was: not an assign's form)
        cmp #>AS_BUF
        bne fd_ns
        lda FA
        sta k_dev
        ldy #0
:       lda (FNADR),y
        sta BUF,y
        iny
        cpy #60
        bcs fd_ns
        cpy FNLEN
        bne :-
        tya
        tax
        jsr fd_split
        jmp fd_args

; fd_split: a folder in the name in BUF (X its end) goes before the ":",
; "//RUN64/APPS/:GAMES/BALLS": "//RUN64/APPS/GAMES/:BALLS"; no path there (a
; disk without folders): it is left out, "BALLS"
fd_split:
        txa
        tay
:       dey
        bmi @r
        lda BUF,y
        cmp #':'
        beq @r
        cmp #'/'
        bne :-
        sty fd_sl               ; its last "/"
:       dey
        bmi @no
        lda BUF,y
        cmp #':'
        bne :-
        tya
        beq @no
:       lda BUF+1,y
        sta BUF,y
        iny
        cpy fd_sl
        bcc :-
        lda #':'
        sta BUF,y
@r:     rts
@no:    stx fd_nc
        ldy fd_sl
        ldx #0
:       iny
        cpy fd_nc
        bcs @r
        lda BUF,y
        sta BUF,x
        inx
        bne :-

fd_txt:
fd_h0:  .byte "C/:"
fd_h1:  .byte "ACCS/:"
fd_h2:  .byte "APPS/:"
fd_h3:  .byte "SYSTEM/:"
fd_hm_i: .byte fd_h0-fd_txt, fd_h1-fd_txt, fd_h2-fd_txt, fd_h3-fd_txt, 2 ; (home: the ":" of "C/:")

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
