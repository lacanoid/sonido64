; ===========================================================================
; clip - the clipboard from the shell (docs/CLIPBOARD.md), to see it and
; test it:
;
;   CLIP            what is there: its serial, each flavour's type and
;                   length (CUT: shortened to fit), then its text
;   CLIP "TEXT"     TEXT and a RETURN put, as text ('T')
;   CLIP OFF        the clipboard emptied
;   CLIP SAVE       saved whole as CLIPBOARD.CLP on the drive CLIP came
;                   from (8 if lower), the old one scratched first
;   CLIP LOAD       CLIPBOARD.CLP loaded and put again (a new serial)
;
; Through common/clip.inc: xdos64's library with an REU (both stores),
; else clip.inc's own copy (the RAM clip). A transient command and not
; CLI's own: CLI has 30 bytes left (docs/ROOM.md), this is about 1.2 KB.
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
        .include "curdrv.inc"   ; cur_drive
ULT_XDOS = 1
        .include "ultapi.inc"

.define CLIP_VERSION "0.03"

KEY_RETURN = $0D
IMG     = $3000                 ; CLIPBOARD.CLP made or loaded here (4 KB)
IMG_MAX = CB_PAGES * 256

        .segment "ZEROPAGE"
cb_zp:  .res 2                  ; (clip.inc)
pp:     .res 2                  ; a text
CB_ZP = cb_zp

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"
        prog_info "+PNCEIOATKH #T", "TEXT,OFF/S,SAVE/S,LOAD/S"

        .segment "CODE"

start:
        cur_drive               ; CLI's current drive, else its own
        sta drive
        lda BUF                 ; a token: run from BASIC, no arguments
        bmi show
        ldy COUNT
@sp:    lda BUF,y
        beq show
        iny
        cmp #' '
        beq @sp
        cmp #'"'
        beq put
        ldx #k_off-k_words      ; OFF, SAVE, LOAD
        jsr word
        beq clear
        ldx #k_save-k_words
        jsr word
        bne :+
        jmp save
:       ldx #k_load-k_words
        jsr word
        bne :+
        jmp load
:
        ldx #t_bad-t_msg        ; ?BAD ARGUMENT
        jmp msgr

; CLIP "TEXT": the text to the next quote or the end, a RETURN after it
put:    sty pp                  ; (its start in BUF)
:       lda BUF,y
        beq :+
        cmp #'"'
        beq :+
        iny
        bne :-
:       lda #KEY_RETURN
        sta BUF,y
        iny
        tya
        sec
        sbc pp
        sta cb_len
        lda #0
        sta cb_len+1
        lda pp
        clc
        adc #<BUF
        tax
        lda #>BUF
        adc #0
        tay
        lda #'T'
        jsr clip_put
        jsr clip_done
        bcc show
        ldx #t_cut-t_msg
        jmp msgr

clear:  jsr clip_clear
        ldx #t_off-t_msg
        jmp msgr

; CLIP: the header, then the text in parts of 256
show:   lda #0
        sta cb_max
        sta cb_max+1
        jsr hdr
        bcc :+
        ldx #t_empty-t_msg
        jmp msgr
:       ldx #t_clip-t_msg       ; CLIPBOARD 12: T 6, E 28 (CUT)
        jsr msg
        ldx cb_hdr+CH_SER
        lda cb_hdr+CH_SER+1
        jsr LINPRT
        lda #':'
        jsr CHROUT
        ldy #CH_TAB
@t:     lda #' '
        jsr CHROUT
        lda cb_hdr,y
        jsr CHROUT
        lda #' '
        jsr CHROUT
        ldx cb_hdr+1,y
        lda cb_hdr+2,y
        sty ty                  ; (LINPRT: BASIC's temporaries, pp's)
        jsr LINPRT
        lda ty
        clc
        adc #3
        tay
        cpy hlen
        bcs :+
        lda #','
        jsr CHROUT
        bne @t
:       lda cb_hdr+CH_FLAG
        lsr a
        bcc :+
        ldx #t_cuts-t_msg
        jsr msg
:       lda #KEY_RETURN
        jsr CHROUT
        lda #0                  ; the text, 255 bytes a get
        sta cb_off
        sta cb_off+1
        sta cb_max+1
        lda #255
        sta cb_max
@p:     lda #'T'
        ldx #<IMG
        ldy #>IMG
        jsr clip_get
        bcs @e
        ldx #0
:       cpx cb_len
        beq :+
        lda IMG,x
        jsr CHROUT
        inx
        bne :-
:       cpx #255                ; a whole part: more
        bne @e
        txa
        clc
        adc cb_off
        sta cb_off
        bcc :+
        inc cb_off+1
:       jsr STOP
        bne @p
@e:     rts

; hdr: the clipboard's header (a get of nothing): carry set when none,
; else hlen its length
hdr:    lda #0
        ldx #<IMG
        ldy #>IMG
        jsr clip_get            ; (type 0: none, but the header read)
        lda cb_hdr+CH_N
        beq @no
        cmp #4
        bcs @no
        sta pp                  ; (the length: CH_TAB + 3 a flavour)
        asl a
        adc pp
        adc #CH_TAB
        sta hlen
        ldx #2                  ; the mark: read, not left from before
:       lda cb_hdr,x
        cmp sig,x
        bne @no
        dex
        bpl :-
        clc
        rts
@no:    sec
        rts

; CLIP SAVE: the image made at IMG (the header, each flavour got after
; it), the old file scratched, then SAVEd
save:   jsr hdr
        bcc :+
        ldx #t_empty-t_msg
        jmp msgr
:       ldx hlen
:       dex
        lda cb_hdr,x
        sta IMG,x
        txa
        bne :-
        lda hlen
        sta ip
        lda #>IMG
        sta ip+1
        ldy #CH_TAB
@f:     sty pp+1
        lda cb_hdr,y
        pha
        lda #0
        sta cb_off
        sta cb_off+1
        lda #<IMG_MAX
        sta cb_max
        lda #>IMG_MAX
        sta cb_max+1
        pla
        ldx ip
        ldy ip+1
        jsr clip_get
        lda ip
        clc
        adc cb_len
        sta ip
        lda ip+1
        adc cb_len+1
        sta ip+1
        lda pp+1
        clc
        adc #3
        tay
        cpy hlen
        bcc @f
        jsr scratch
        lda #f_name_n
        ldx #<f_name
        ldy #>f_name
        jsr SETNAM
        lda #1
        ldx drive
        ldy #0
        jsr SETLFS
        lda #<IMG
        sta pp
        lda #>IMG
        sta pp+1
        lda #pp
        ldx ip
        ldy ip+1
        jsr SAVE
        jmp status

; CLIP LOAD: CLIPBOARD.CLP to IMG, its flavours put again
load:   lda #f_name_n
        ldx #<f_name
        ldy #>f_name
        jsr SETNAM
        lda #1
        ldx drive
        ldy #0                  ; at IMG
        jsr SETLFS
        lda #0
        ldx #<IMG
        ldy #>IMG
        jsr LOAD
        bcc :+
        jmp status              ; (its answer: the light stops)
:       ldx #2                  ; the mark and 1-3 flavours
:       lda IMG,x
        cmp sig,x
        bne @bad
        dex
        bpl :-
        lda IMG+CH_N
        beq @bad
        cmp #4
        bcs @bad
        sta pp
        asl a
        adc pp
        adc #CH_TAB
        sta ip                  ; the first flavour's bytes
        lda #>IMG
        sta ip+1
        lda #0
        sta cb_blk+CB_N
        ldy #CH_TAB
@f:     lda IMG+1,y
        sta cb_len
        lda IMG+2,y
        sta cb_len+1
        lda IMG,y
        sty pp+1
        ldx ip
        ldy ip+1
        jsr clip_add
        lda ip
        clc
        adc cb_len
        sta ip
        lda ip+1
        adc cb_len+1
        sta ip+1
        dec pp
        beq :+
        lda pp+1
        clc
        adc #3
        tay
        bne @f
:       jsr clip_done
        jmp show
@bad:   ldx #t_notclp-t_msg
        jmp msgr

; scratch: S0:CLIPBOARD.CLP, the answer read (none there: fine)
scratch:
        lda #s_name_n
        ldx #<s_name
        ldy #>s_name
        jsr SETNAM
        lda #15
        ldx drive
        tay
        jsr SETLFS
        jsr OPEN
        jsr rd_st
        lda #15
        jmp CLOSE

; status: the drive's answer printed (after a SAVE or LOAD)
status: lda #0
        jsr SETNAM
        lda #15
        ldx drive
        tay
        jsr SETLFS
        jsr OPEN
        jsr rd_st
        lda #15
        jsr CLOSE
        ldx #0
:       lda stbuf,x
        jsr CHROUT
        inx
        cpx stlen
        bcc :-
        rts

; rd_st: the command channel's answer to stbuf (stlen), to its RETURN
rd_st:  ldx #15
        jsr CHKIN
        ldx #0
        bcs @e
:       jsr CHRIN
        sta stbuf,x
        inx
        cmp #KEY_RETURN
        beq @e
        cpx #40
        bcs @e
        jsr READST
        beq :-
@e:     stx stlen
        jmp CLRCHN

; word: Z set when the word at BUF+Y-1 is k_words + X (its letters, then 0)
word:   sty pp
        dey
:       lda k_words,x
        beq @end
        cmp BUF,y
        bne @r
        inx
        iny
        bne :-
@end:   lda BUF,y               ; (the word's end there too)
        beq @r
        cmp #' '
@r:     php
        ldy pp
        plp
        rts

; msgr: the text at t_msg + X, then a RETURN; msg: without it
msgr:   jsr msg
        lda #KEY_RETURN
        jmp CHROUT
msg:    lda t_msg,x
        beq :+
        jsr CHROUT
        inx
        bne msg
:       rts

CLIP_PUT = 1
        .include "clip.inc"

        .segment "RODATA"
sig:     .byte "CB", CB_VER
k_words:
k_off:   .byte "OFF", 0
k_save:  .byte "SAVE", 0
k_load:  .byte "LOAD", 0
f_name:  .byte "CLIPBOARD.CLP"
f_name_n = * - f_name
s_name:  .byte "S0:CLIPBOARD.CLP"
s_name_n = * - s_name
t_msg:
t_clip:  .byte "CLIPBOARD ", 0
t_empty: .byte "CLIPBOARD EMPTY", 0
t_off:   .byte "CLIPBOARD EMPTIED", 0
t_cut:   .byte "PUT, CUT", 0
t_cuts:  .byte " (CUT)", 0
t_bad:   .byte "?BAD ARGUMENT (CLIP ", '"', "TEXT", '"', ", OFF, SAVE, LOAD)", 0
t_notclp: .byte "?NOT A CLIPBOARD FILE", 0
        .assert * - t_msg <= 256, error, "msg: the texts in 256 bytes"

        .segment "BSS"
drive:  .res 1
hlen:   .res 1
ty:     .res 1                  ; show: the table's place
ip:     .res 2
stbuf:  .res 40
stlen:  .res 1
