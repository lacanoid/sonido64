; ===========================================================================
; home64 - the starters INSTALLER puts at a big drive's root (docs/INSTALL.md,
; The way back): files BOOT64, UBENCH and CLI there, each this program with
; two fields filled: home's path (home.inc's hm_field) and the file to run.
; They make LOAD"BOOT64",10 work from the root (after power-on), and the
; launcher's "//:UBENCH" (common/launcher.inc) from any folder, without
; an REU: it sets HOME, goes to the folder (CD//, CD:RUN64) and runs the
; file it names there (BOOT64: RUN64; a file RUN64 cannot be beside a
; folder RUN64), over itself, as RUN64 runs a shell. KEEP is
; left as it is, so a shell knows it is back from its program.
; Started from the Ultimate's menu, FA is not the drive the file is on (it
; stays 8): the folder or the file not on FA's drive, 11, 10, 9 and 8 are
; tried, and FA's again; not there either: said, with that drive's answer,
; then READY.
; ===========================================================================

        .include "sys.inc"

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"
        .word l1, 64
        .byte $9E, "2061", 0     ; 64 SYS start
l1:     .word 0

        .segment "CODE"
start:  .assert start = 2061, error, "the SYS address is wrong"
        jmp go
ho_nlen: .byte 0                ; the file's name (INSTALLER: byte 17 of the
ho_name: .res 12, 0             ;  file, its load address with it)
HM_FIELD = 1
HM_PBUF = BUF
        .include "home.inc"

LAUNCH_ONLY = 1
        .include "launcher.inc"
        .import __LAUNCH_LOAD__, __LAUNCH_RUN__, __LAUNCH_SIZE__
        .segment "CODE"

LF      = 14
go:     cld
        lda FA
        cmp #8
        bcs :+
        lda #8
:       sta drive
        sta first
        lda #12                 ; (after FA's: 11 to 8)
        sta try
@try:   lda drive
        jsr hm_set
        lda #0                  ; the command channel, kept open
        jsr SETNAM
        lda #15
        ldx drive
        tay
        jsr SETLFS
        jsr OPEN
        lda #'/'                ; CD// (the last try's CD:NAME is there)
        sta cd+2
        sta cd+3
        ldx #4
        jsr send
        ldy #0                  ; CD:NAME, each folder of the path
@d:     ldx #0
@c:     lda hm_fpath,y
        iny
        cmp #'/'
        beq @s
        sta cd+3,x
        inx
        bne @c
@s:     lda #':'
        sta cd+2
        inx
        inx
        inx
        sty py
        jsr send
        bcs @no
        ldy py
        cpy hm_flen
        bcc @d
        jsr name                ; the file there?
        jsr SETNAM
        lda #LF
        ldx drive
        ldy #0
        jsr SETLFS
        jsr OPEN
        jsr answer
        php
        lda #LF
        jsr CLOSE
        plp
        bcs @no
        lda #15
        jsr CLOSE
        ldx #0                  ; the launcher to the tape buffer
:       lda __LAUNCH_LOAD__,x
        sta __LAUNCH_RUN__,x
        inx
        cpx #<__LAUNCH_SIZE__
        bne :-
        lda IERROR+1            ; READY as it is, for l_hook (a launcher's
        cmp #>l_hook            ;  hook, run from a shell: k_old is right)
        beq :+
        cmp #>N_HOOK
        beq :+
        sta k_old+1
        lda IERROR
        sta k_old
:       jsr name                ; the name, no arguments
        sta k_len
        sta COUNT
        tax
        lda #0
        sta BUF,x
        lda drive
        sta k_dev
        ldx #$FA                ; a fresh stack for BASIC
        txs
        jmp l_run

@no:    lda #15
        jsr CLOSE
        ldx try
        beq @say
        dex                     ; the next drive; after 8 FA's again, and
        cpx #8                  ;  its answer is the one said
        bcs :+
        ldx #0
:       stx try
        txa
        bne :+
        lda first
:       sta drive
        jmp @try
@say:   ldx #0                  ; NO UBENCH IN //RUN64/: and the answer
        jsr px
        ldy #0
:       lda ho_name,y
        jsr CHROUT
        iny
        cpy ho_nlen
        bne :-
        jsr px
        ldy #0
:       lda hm_fpath,y
        jsr CHROUT
        iny
        cpy hm_flen
        bne :-
        lda #13
        jsr CHROUT
        ldy #0
:       lda BUF,y
        jsr CHROUT
        iny
        cmp #13
        bne :-
        rts

; name: A, X/Y (BUF) the file's name with home's path: RUN64 is
; "//RUN64/SYSTEM/:RUN64"
name:   ldx #0
        jsr hm_pre
        ldy #0
:       lda ho_name,y
        sta BUF,x
        inx
        iny
        cpy ho_nlen
        bne :-
        txa
        ldx #<BUF
        ldy #>BUF
        rts

; send: X bytes of cd to the drive, its answer (answer)
send:   stx n
        ldx #15
        jsr CHKOUT
        bcs nodev
        ldy #0
:       lda cd,y
        jsr CHROUT
        iny
        cpy n
        bne :-
        jsr CLRCHN
; answer: the drive's to BUF, its CR last; carry set: not 00-19
answer: ldx #15
        jsr CHKIN
        bcs nodev
        ldy #0
:       jsr CHRIN
        sta BUF,y
        iny
        cpy #80
        bcs :+
        ldx STATUS
        bne :+
        cmp #13
        bne :-
:       lda #13
        sta BUF,y
        jsr CLRCHN
        lda BUF
        cmp #'2'
        rts
nodev:  jsr CLRCHN              ; no such drive (CHRIN would wait for a key)
        lda #13
        sta BUF
        sec
        rts

; px: the text at t+X, to its 0 (X after it)
px:     lda t,x
        inx
        cmp #0
        beq :+
        jsr CHROUT
        bne px
:       rts
t:      .byte 13, "NO ", 0
        .byte " IN //", 0
cd:     .byte "CD//"
        .res 16

        .segment "BSS"
drive:  .res 1
first:  .res 1                  ; FA's
try:    .res 1                  ; the drive tried now; 0: FA's, the last time
n:      .res 1
py:     .res 1
