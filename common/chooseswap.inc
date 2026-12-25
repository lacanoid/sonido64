; ===========================================================================
; chooseswap.inc - a file chosen with CHOOSE, run through xdos64's swap
; (docs/GUI.md, Choosing a file; docs/XDOS.md, Swapping a program out)
;
; choose_swap: A = the drive to choose on, X/Y = the arguments: the end
; page kept (sw_run's Y; 0: MEMSIZ's), the drive CHOOSE is loaded from
; (the shell's, for it to stay in the REU), flags (bit 0: CHOOSE's /S, the
; drive left in the file's directory, the answer its name alone), the
; title (ASCII, at most 29 characters, $00) and the mask ($00; empty:
; every file; "S,U,.MD": SEQ, USR and names ending .MD, folders and disk
; images always). The program has +W in its letters, and has put its IRQ
; and sprites away (what CHOOSE must not find) before; after, it sets
; them again: its zero page, colour RAM, screen and memory to the end
; page are as they were, and the VIC's $D011 $D016 $D018 $D020 $D021.
;
; Carry clear: CHOOSE ran; CS_LEN the path's length (0: cancelled),
; CS_NAME the path (from the directory the drive was in: NAME, or
; /DIR/:NAME; with /S the name), CS_DRV its drive, CS_TYPE its type's letter (S P U R).
; Carry set: not done, A why: CSE_OLD (no xdos64 0.18 or later), sw_run's
; SWE_REU (no REU), SWE_W, SWE_ROOM, SWE_LINE, or CSE_NONE (CHOOSE did not
; answer: not on the drive, older than 0.23): the program's own chooser
; then, or the typed name.
;
; The answer's place (CHOOSE 0.23 writes it, started with /X): the
; exchange area's name buffer (ult_name's, 128 bytes), which nothing
; between CHOOSE's end and the caller's return touches. With CS_NOCODE
; only the names (CHOOSE's own include). Needs sys.inc, ultapi.inc
; (ULT_XDOS = 1); 3 bytes of BSS.
; ===========================================================================

CS_ANS   = XCHG+$B3             ; (ult_name's place)
CS_LEN   = CS_ANS               ; the path's length; 0 cancelled, $FF none
CS_DRV   = CS_ANS+1
CS_TYPE  = CS_ANS+2
CS_NAME  = CS_ANS+3
CS_MAX   = 125
CSE_OLD  = $FE
CSE_NONE = $FF
.ifndef CK_MACH
        .include "caps.inc"     ; (XD_VER: xdos64's version)
.endif

.ifndef CS_NOCODE
cs_old: lda #CSE_OLD
        sec
        rts
choose_swap:
        sta cs_drv
        stx cs_rd+1
        sty cs_rd+2
        lda XSIG                ; the stub there
        cmp #'X'
        bne cs_old
        lda XSIG+1
        cmp #'U'
        bne cs_old
        ldx #0                  ; xdos64 0.18 or later ("0.18" ...)
:       lda XD_VER,x
        cmp cs_v18,x
        bcc cs_old
        bne :+
        inx
        cpx #4
        bne :-
:       ldy #0                  ; BUF: //:CHOOSE 8 /X /T"TITLE" /M"MASK"
        ldx #cs_file-cs_strs
        jsr cs_str
        lda cs_drv              ; the drive (8-30)
        ldx #'0'-1
:       inx
        sec
        sbc #10
        bcs :-
        adc #10+'0'
        pha
        cpx #'0'
        beq :+
        txa
        sta BUF,y
        iny
:       pla
        sta BUF,y
        iny
        ldx #2                  ; the flags: bit 0, /S
        jsr cs_rd
        lsr a
        bcc :+
        ldx #cs_stay-cs_strs
        jsr cs_str
:       ldx #cs_tit-cs_strs
        jsr cs_str
        ldx #3                  ; the title
        jsr cs_arg
        lda #'"'
        sta BUF,y
        iny
        jsr cs_rd               ; a mask?
        beq :+
        txa
        pha
        ldx #cs_msk-cs_strs
        jsr cs_str
        pla
        tax
        jsr cs_arg
        lda #'"'
        sta BUF,y
        iny
:       lda #0
        sta BUF,y
.ifdef HM_LINE                  ; (run64 in a folder: home's path; home.inc)
        ldx #1
        jsr cs_rd
        jsr hm_line
.endif
        lda #$FF                ; no answer yet
        sta CS_LEN
        ldx #0                  ; the end page
        jsr cs_rd
        pha
        inx                     ; CHOOSE's drive
        jsr cs_rd
        tax
        pla
        tay
        txa                     ; (A: CHOOSE's drive, Y: the end page)
        xcall "sw_run"
        bcs @r
        lda CS_LEN
        cmp #CS_MAX+1
        lda #CSE_NONE
        rts                     ; (carry set: no answer)
@r:     rts

; cs_arg: the string at argument X to BUF (Y), X after its $00; at most
; to BUF's column 84
cs_arg: jsr cs_rd
        inx
        cmp #0
        beq @r
        cpy #84
        bcs cs_arg
        sta BUF,y
        iny
        bne cs_arg
@r:     rts

; cs_str: the string at cs_strs + X to BUF (Y)
cs_str: lda cs_strs,x
        beq :+
        sta BUF,y
        iny
        inx
        bne cs_str
:       rts

cs_rd:  lda $FFFF,x             ; (the arguments' address: choose_swap's X/Y)
        rts

cs_v18:  .byte "0.18"
cs_strs:
cs_file: .byte "//:CHOOSE ", 0
cs_stay: .byte " /S", 0
cs_tit:  .byte " /X /T", '"', 0
cs_msk:  .byte " /M", '"', 0

        .pushseg
        .segment "BSS"
cs_drv: .res 1
        .popseg
.endif
