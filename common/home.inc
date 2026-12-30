; ===========================================================================
; home.inc - home: the folder run64 is installed in on a big drive
; (docs/INSTALL.md, Home). A system on a disk of its own (the .d81) has
; none, and nothing here changes a name then.
;
; HOME (MEM_HOME, $03EE-$03FB, the tape buffer's end after the launcher:
; 14 bytes; a reset clears it, a program that uses the tape buffer loses
; it with the launcher):
;   HM_MARK  "H" when the rest is there
;   HM_DRV   the drive
;   HM_LEN   the path's length
;   HM_PATH  the path from the partition's root, its last "/" with it
;            ("RUN64/", "C64/RUN64/"): HM_MAX bytes
; Set by RUN64 and the root's starters (cmds/home64.s) from the field in
; their files (hm_field), which INSTALLER fills; so "//:NAME" on that
; drive, the system's own file, becomes "//RUN64/SYSTEM/:NAME" (its folder
; there; the folders C, APPS, HELP ... are beside it, in home).
;
; What the includer asks for (no zero page; not on a C128: no HOME there):
;   (always)        hm_ok     A = a drive: carry clear when home is on it
;                             (A kept; X lost)
;   HM_LINE  = 1    hm_line   A = the program's drive: the command line in
;                             BUF starting "//:" gets the path (k_len and
;                             COUNT, the same before, with it; keep.inc);
;                             HM_SURE: it does start so, and is short:
;                             not looked at. HM_FIND = 1 too: C:, ACC:...
;                             first (sh_there from launcher.inc, and what
;                             progfind.inc asks for)
;   HM_STRIP = 1    (with HM_FIND) hm_line with no home there: a folder
;                             in the name left out (GAMES/BALLS)
;   HM_NAMES = 1    hm_name   A, X/Y a name as SETNAM takes it, on drive
;                             HM_DEV (a variable): the same with the path
;                             before its ":" (at HM_BUF, default BUF), or
;                             as it was
;   HM_PBUF  = a buffer  hm_pre: "//RUN64/SYSTEM/:" put there from X on (X
;                             its end; Y lost): for names made by hand
;   HM_FIELD = 1    hm_field  the file's field ("HOME:", the length, the
;                             path); hm_set: A = the drive: HOME from it
;                             (length 0: none)
; ===========================================================================

.ifndef HM_MARK
HM_MARK = MEM_HOME
HM_DRV  = MEM_HOME+1
HM_LEN  = MEM_HOME+2
HM_PATH = MEM_HOME+3
HM_N    = MEM_HOME_END - MEM_HOME + 1
HM_MAX  = HM_N - 3
HM_SET  = 'H'
.endif

.ifndef HM_NOCODE
.ifdef HM_OKCODE                ; (hm_ok alone in CODE: READ)
        .pushseg
        .segment "CODE"
.endif
hm_ok:  cmp HM_DRV
        bne @no
        ldx HM_MARK
        cpx #HM_SET
        bne @no
        clc
        rts
@no:    sec
        rts
.ifdef HM_OKCODE
        .popseg
.endif

.ifdef HM_FIND
.ifdef HM_FINDHI3               ; (Bench: HICODE3)
        .pushseg
        .segment "HICODE3"
.endif
; hm_line: A = the program's drive, the command line in BUF starting "//:":
; where the program is (0.86): in C:, ACC:, APP:, SYSTEM (progfind.inc), else
; home's path before it. On another drive than home's, or with no home and no
; assign, as it was, and the drive is asked nothing
hm_line:
        sta k_dev
        sta FD_LDEV
        ldx HM_MARK
        cpx #HM_SET
.ifdef HM_STRIP
        bne @flat
.else
        bne :+
.endif
        cmp HM_DRV
.ifdef HM_STRIP
        bne @flat
.else
        bne @r
.endif
:
.ifndef HM_SURE
        lda BUF+2
        cmp #':'
        bne @r
.endif
        ldx #88
:       lda BUF,x
        sta fd_buf,x
        dex
        bpl :-
        lda k_len
        sta fd_len
        lda #3
        sta fd_nm
        ldx #0                  ; C:, ACC:, APP:, SYSTEM
        stx fd_pl
@p:     stx fd_i
        jsr fd_at
        bcs @n
        jsr sh_there
        beq @r
        inc fd_pl               ; (the name's next place)
        ldx fd_i
        bpl @p
@n:     ldx fd_i
        inx
        cpx #FD_HOME
        bne @p
        lda FD_LDEV             ; home
        sta k_dev
        stx fd_i
        jsr fd_at
        bcc @r
        ldx #88                 ; (none: as it was)
:       lda fd_buf,x
        sta BUF,x
        dex
        bpl :-
        lda fd_len
        sta k_len
        sta COUNT
@r:     rts
.ifdef HM_STRIP                 ; (DESK) no home: its disk has no folders,
@flat:  ldx k_len               ;  "//:GAMES/BALLS" is "//:BALLS"
:       dex
        cpx #3
        bcc @r
        lda BUF,x
        cmp #'/'
        bne :-
        ldy #2
:       inx
        iny
        lda BUF,x
        sta BUF,y
        beq :+
        cpx #88
        bcc :-
:       ldx #0                  ; k_len: to a space or the end
:       lda BUF,x
        beq :+
        cmp #' '
        beq :+
        inx
        bne :-
:       stx k_len
        stx COUNT
        rts
.endif
        .include "progfind.inc"
.ifdef HM_FINDHI3
        .popseg
.endif
.elseif .defined(HM_LINE)
hm_line:
        jsr hm_ok
        bcs @r
.ifndef HM_SURE
        lda BUF+2
        cmp #':'
        bne @r
.endif
        lda #88                 ; from the ":" on, the path's length to
        tax                     ;  the right (BUF: 89 bytes)
        sec
        sbc HM_LEN
        tay
:       lda BUF,y
        sta BUF,x
        dex
        dey
        cpy #1
        bne :-
.ifndef HM_SURE
        sty BUF+88              ; (cut: it ends)
        dec BUF+88
.endif
        ldy HM_LEN
:       lda HM_PATH-1,y
        sta BUF+1,y
        dey
        bne :-
        lda k_len
        clc
        adc HM_LEN
        sta k_len
        sta COUNT
@r:     rts
.endif

.ifdef HM_NAMES
.ifndef HM_BUF
HM_BUF = BUF
.endif
.ifdef HM_NAMECODE              ; (hm_name alone in CODE: Bench)
        .pushseg
        .segment "CODE"
.endif
hm_name:
        sta hm_n
        stx hm_r+1
        sty hm_r+2
        lda HM_DEV
        jsr hm_ok
        bcs @as
        ldx #0
        ldy #0
@c:     jsr hm_r
        iny
        cmp #':'
        bne @s
        sty hm_y                ; the path, SYSTEM/, then the ":"
        ldy #0
:       lda HM_PATH,y
        sta HM_BUF,x
        inx
        iny
        cpy HM_LEN
        bne :-
        ldy #0
:       lda hm_sys,y
        sta HM_BUF,x
        inx
        iny
        cpy #7
        bne :-
        ldy hm_y
        lda #':'
@s:     sta HM_BUF,x
        inx
        cpy hm_n
        bne @c
        txa
        ldx #<HM_BUF
        ldy #>HM_BUF
        rts
@as:    lda hm_n
        ldx hm_r+1
        ldy hm_r+2
        rts
hm_r:   lda $FFFF,y
        rts
hm_sys: .byte "SYSTEM/"
hm_n:   .byte 0
hm_y:   .byte 0
.ifdef HM_NAMECODE
        .popseg
.endif
.endif

.ifdef HM_PBUF
        .pushseg
.ifdef HM_PREHI                 ; (its segment: MIDIPLAY; ORGEL)
        .segment "HICODE"
.else
        .segment "CODE"
.endif
hm_pre: lda #'/'
        sta HM_PBUF,x
        inx
        sta HM_PBUF,x
        inx
        ldy #0
:       lda HM_PATH,y
        sta HM_PBUF,x
        inx
        iny
        cpy HM_LEN
        bne :-
        ldy #0
:       lda hm_psys,y
        sta HM_PBUF,x
        inx
        iny
        cpy #8
        bne :-
        rts
        .popseg
hm_psys: .byte "SYSTEM/:"
.endif

.ifdef HM_FIELD
hm_field: .byte "HOME:"         ; (INSTALLER finds it by this)
hm_flen: .byte 0
hm_fpath: .res HM_MAX, 0
hm_set: sta HM_DRV
        ldx #HM_MAX
:       lda hm_flen,x
        sta HM_LEN,x
        dex
        bpl :-
        tax                     ; (the length: 0, no home)
        beq :+
        ldx #HM_SET
:       stx HM_MARK
        rts
.endif
.endif
