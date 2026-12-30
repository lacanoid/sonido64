; ===========================================================================
; homecd.inc - the drive's directory to run64's folder on a big drive
; (home.inc's HOME), and into a folder there: LANGUAGES, CARDS. A step at a
; time, CD// and CD:NAME, which the Ultimate's IEC drive, sd2iec and CMD's
; all take.
;
; The includer gives: cbuf (20 bytes), hm_y (a byte), HM_ (home.inc) and
; command: cbuf (0 at its end) to the drive's command channel; carry set: an
; error
;   cd_home  to home. Carry set: it would not
;   cd_in    A/X a folder's name (0 at its end), 16 letters at most: into it.
;            Carry set: not there, the directory as it was
; ===========================================================================

; cd_home: k_dev to home: CD//, then CD:FOLDER for each of the path. Carry
; set: it would not
cd_home:
        ldx #3
:       lda hc_txt,x
        sta cbuf,x
        dex
        bpl :-
        lda #0
        sta cbuf+4
        jsr command
        bcs @r
        ldy #0
@seg:   cpy HM_LEN
        bcs @ok
        jsr hc_cd
@c:     cpy HM_LEN
        bcs @e
        lda HM_PATH,y
        iny
        cmp #'/'
        beq @e
        sta cbuf,x
        inx
        bne @c
@e:     lda #0
        sta cbuf,x
        sty hm_y
        jsr command
        bcs @r
        ldy hm_y
        bne @seg
@ok:    clc
@r:     rts

cd_in:  sta hc_l+1
        stx hc_l+2
        jsr hc_cd
        ldy #0
hc_l:   lda $FFFF,y             ; (the name)
        sta cbuf,x
        beq :+
        inx
        iny
        bne hc_l
:       jmp command
hc_cd:  ldx #2                  ; "CD:"; X after it
:       lda hc_txt+4,x
        sta cbuf,x
        dex
        bpl :-
        ldx #3
        rts
hc_txt: .byte "CD//CD:"
