; ===========================================================================
; pipmore.inc - PIP NAME /M: a text a screen at a time, as unix's less
; (docs/PIP.md, MORE; CLI.APP's MORE, and its HELP)
;
; The file is read into the copy's buffer as far as it is looked at, and
; stays there: back and forth without the drive. 38 KB of it at most.
; Words wrapped at the screen's width less one (KSCREEN: 40 or 80, so a
; line never wraps by the screen editor), the lower case set. A .MD file
; without its marks: ` ** (NAME.MD) dropped, a # line reversed; when it is
; not there, looked for in home's HELP folder, or on pip's own drive.
; Everything by CHROUT and PLOT.
; ===========================================================================

VIC_MEMSETUP = $D018            ; bit 1: the lower case set

        .segment "CODE"
do_more:
        jsr pg_open
        lda R6510               ; BASIC's ROM out: the buffer to $BFFF
        and #$FE
        sta R6510
        jsr KSCREEN
        dex
        stx pg_w
        dey
        sty pg_h
        lda VIC_MEMSETUP
        and #$02
        sta pg_set
        lda #14
        jsr CHROUT
        lda #$93
        jsr CHROUT
        lda #0
        sta pg_eof
        sta pg_pn
        sta bp
        sta top
        lda #>TAB
        sta bp+1
        sta top+1
        arg_test 'A'
        sta pg_asc
        jsr pg_draw
pg_key: jsr GETIN
        beq pg_key
        ldx #PG_KEYS-1
:       cmp pg_kt,x
        beq :+
        dex
        bpl :-
        bmi pg_key
:       lda #>(pg_key-1)        ; (each comes back to pg_key)
        pha
        lda #<(pg_key-1)
        pha
        ldy pg_ka,x
        lda pg_at+1,y
        pha
        lda pg_at,y
        pha
        rts

; what the keys do
pg_quit:
        pla                     ; (not back to pg_key)
        pla
pg_out: jsr pg_last
        jsr pg_blank
        jsr pg_last
        lda pg_set              ; the set as it was; the capitals' one: the
        bne :+                  ;  text would be graphics, so it goes
        lda #$8E
        jsr CHROUT
        lda #$93
        jsr CHROUT
:       ldx #LF_C1              ; a read error?
        jmp st_chk

pg_down:                        ; a line on: the screen scrolls
        jsr pg_bot
        jsr pg_line
        bcs pg_r
        jsr pg_last
        jsr pg_put
        lda wp
        sta bot
        lda wp+1
        sta bot+1
        jsr pg_top
        jsr pg_line
        jsr pg_settop
        jmp pg_prompt
pg_up:  lda #1
        bne pg_bwd
pg_pgup:
        lda pg_h
        bne pg_bwd
pg_hup: lda pg_h
        lsr a
pg_bwd: sta pg_n                ; A lines back
:       jsr pg_prev
        bcs :+
        dec pg_n
        bne :-
:       jmp pg_draw
pg_hdn: lda pg_h
        lsr a
        bpl pg_fwd
pg_pgdn:
        lda pg_h
pg_fwd: sta pg_n                ; A lines on, fewer when there are fewer
        jsr pg_bot
        lda #0
        sta pg_k
:       jsr pg_line
        bcs :+
        inc pg_k
        dec pg_n
        bne :-
:       lda pg_k
        beq pg_r
        jsr pg_top
:       jsr pg_line
        dec pg_k
        bne :-
        jsr pg_settop
        jmp pg_draw
pg_r:   rts
pg_first:
        lda #0
        sta top
        lda #>TAB
        sta top+1
        jmp pg_draw
pg_end: lda pg_eof              ; the rest read, then a screen back
        bne :+
        jsr pg_fill
        jmp pg_end
:       lda bp
        sta top
        lda bp+1
        sta top+1
        lda pg_h
        bne pg_bwd
pg_ascii:
        ldx #0                  ; ASCII or PETSCII
        lda pg_asc
        bne :+
        inx
:       stx pg_asc
        jmp pg_draw
pg_help:
        ldx #<pg_tkeys
        ldy #>pg_tkeys
        jmp pg_say

; / and N: the text typed, looked for from the second line on, whatever
; its case; its line at the top
pg_find:
        jsr pg_last
        jsr pg_blank
        jsr pg_last
        lda #'/'
        jsr CHROUT
        ldx #0
        stx pg_i
:       jsr CHRIN               ; (the screen editor's line)
        cmp #$0D
        beq :+
        jsr pg_fold
        ldx pg_i
        cpx #PG_PMAX
        bcs :-
        sta pg_p,x
        inc pg_i
        bne :-
:       lda pg_i                ; (nothing typed: the one before)
        beq pg_next
        sta pg_pn
pg_next:
        lda pg_pn
        beq pg_pr
        jsr pg_top
        jsr pg_line
@s:     jsr pg_get
        bcs @no
        jsr pg_fold
        cmp pg_p
        bne @s
        lda wp                  ; its first letter: the rest?
        sta tgt2
        lda wp+1
        sta tgt2+1
        lda #1
        sta pg_i
@m:     ldx pg_i
        cpx pg_pn
        beq @yes
        jsr pg_get
        bcs @no
        jsr pg_fold
        ldx pg_i
        inc pg_i
        cmp pg_p,x
        beq @m
        lda tgt2
        sta wp
        lda tgt2+1
        sta wp+1
        jmp @s
@yes:   jsr pg_line_of
        jmp pg_draw
@no:    ldx #<pg_tnot
        ldy #>pg_tnot
        jmp pg_say
pg_pr:  jmp pg_prompt

; pg_fold: A a capital of either kind as the small one's code
pg_fold:
        and #$7F
        cmp #$60
        bcc :+
        sbc #$20
:       rts

pg_top: lda top                 ; wp at the screen's first line
        sta wp
        lda top+1
        sta wp+1
        rts
pg_settop:
        lda wp
        sta top
        lda wp+1
        sta top+1
        rts
pg_bot: lda bot                 ; ... past its last
        sta wp
        lda bot+1
        sta wp+1
        rts

; pg_prev: top a line back; carry set: it is the first
pg_prev:
        lda top
        sta tgt2
        lda top+1
        sta tgt2+1
        cmp #>TAB
        bne pg_line_of
        lda top
        bne pg_line_of
        sec
        rts
; pg_line_of: top = the line on the screen the byte before tgt2 is in: from
; the start of its line in the file (8 KB back at most). Carry clear
pg_line_of:
        lda #32
        sta pg_i
        lda tgt2
        sta wp
        lda tgt2+1
        sta wp+1
        jsr @dec
@b:     lda wp+1                ; back to the byte after a RETURN
        cmp #>TAB
        bne :+
        lda wp
        beq @go
:       jsr @dec
        jsr pg_peek
        cmp #$0D
        beq @on
        lda wp
        bne @b
        dec pg_i
        bne @b
        beq @go
@on:    inc wp
        bne @go
        inc wp+1
@go:    jsr pg_settop           ; then on, line by line, to it
        jsr pg_line
        bcs @r
        lda wp
        cmp tgt2
        lda wp+1
        sbc tgt2+1
        bcc @go
@r:     clc
        rts
@dec:   lda wp
        bne :+
        dec wp+1
:       dec wp
        rts

; pg_draw: the screen from top; bot = past it
pg_draw:
        lda #$13
        jsr CHROUT
        jsr pg_top
        lda pg_h
        sta pg_i
:       jsr pg_line
        jsr pg_put
        dec pg_i
        bne :-
        lda wp
        sta bot
        lda wp+1
        sta bot+1
; pg_prompt: the last row: NAME  45%  SPACE B / Q, ?: KEYS
pg_prompt:
        ldx #<pg_thint
        ldy #>pg_thint
; pg_say: the last row: the name, how far, the text X/Y
pg_say: stx pg_t
        sty pg_t+1
        jsr pg_last
        lda #$12
        jsr CHROUT
        lda #0
        sta pg_x
        ldx pg_from             ; (its name without a path)
:       lda obuf,x
        jsr pg_ch
        inx
        cpx obl
        bcc :-
        lda #' '
        jsr pg_ch
        jsr pg_far
        lda #' '
        jsr pg_ch
        lda pg_t
        sta np
        lda pg_t+1
        sta np+1
        ldy #0
:       lda (np),y
        beq :+
        jsr pg_ch
        iny
        bne :-
:       lda #' '
        jsr pg_ch
        bcc :-
        lda #$92
        jmp CHROUT
; pg_ch: A on the last row, when there is room (carry set: none). X, Y kept
pg_ch:  sta tmp
        lda pg_x
        cmp pg_w
        bcs :+
        inc pg_x
        lda tmp
        jsr CHROUT
        clc
:       rts

; pg_far: END, or how much of the file is above the screen's end: known
; when it was read to its end
pg_far: jsr pg_bot
        jsr pg_peek
        bcc :+
        jmp @end
:       lda pg_eof
        bne :+
        rts
:
        lda bot                 ; (bot - TAB) x 100 / (bp - TAB)
        sta n24
        lda bot+1
        sec
        sbc #>TAB
        sta n24+1
        lda bp+1
        sbc #>TAB
        sta tmp2
        lda #0
        sta tmp3
        sta tmp4                ; the remainder; X: the percents
        ldy #100
        ldx #0
@a:     lda tmp3                ; + part, - whole when it is there
        clc
        adc n24
        sta tmp3
        lda tmp4
        adc n24+1
        sta tmp4
        bcs @s
        lda tmp3
        cmp bp
        lda tmp4
        sbc tmp2
        bcc @n
@s:     lda tmp3
        sec
        sbc bp
        sta tmp3
        lda tmp4
        sbc tmp2
        sta tmp4
        inx
@n:     dey
        bne @a
        txa
        ldx #'0'-1
        sec
:       inx
        sbc #10
        bcs :-
        adc #10
        pha
        cpx #'0'
        beq :+
        txa
        jsr pg_ch
:       pla
        ora #'0'
        jsr pg_ch
        lda #'%'
        jmp pg_ch
@end:   ldx #0
        lda pg_eof
        cmp #2
        bne :+
        ldx #pg_tfull-pg_tend
:       lda pg_tend,x
        beq @r
        jsr pg_ch
        inx
        bne :-
@r:     rts

; pg_last: the cursor at the last row's start; pg_blank: spaces over it
pg_last:
        ldx pg_h
        ldy #0
        clc
        jmp PLOT
pg_blank:
        ldx pg_w
        lda #' '
:       jsr CHROUT
        dex
        bne :-
        rts

; pg_line: the next line of the screen, from wp: pg_b, pg_l its length,
; pg_rv not 0: reversed; wp past it. Carry set: there is none
pg_line:
        ldx #0
        stx pg_l
        stx pg_rv
        stx pg_br
        jsr pg_peek
        bcc @c
        rts
@c:     jsr pg_get
        bcs @e0
        cmp #$0D
        bne :+
@e0:    clc
        rts
:
        cmp #$0A                ; (an ASCII file's CR LF: one of them)
        beq @c
        ldy pg_md
        beq @t
        cmp #$C0                ; ` dropped
        beq @c
        cmp #'*'
        bne :+
        jsr pg_peek             ; ** dropped
        bcs @star
        cmp #'*'
        bne @star
        jsr pg_get
        jmp @c
@star:  lda #'*'
:       cmp #'('                ; ](NAME.MD) dropped
        bne :++
        ldx pg_l
        beq :+
        ldy pg_b-1,x
        cpy #']'
        bne :+
@l:     jsr pg_get
        bcs @e0
        cmp #')'
        bne @l
        beq @c
:       lda #'('
:       cmp #'#'                ; a # line: reversed
        bne @t
        ldx pg_l
        bne @t
        inc pg_rv
@h:     jsr pg_peek
        bcs @e0
        cmp #'#'
        beq :+
        cmp #' '
        bne @c
:       jsr pg_get
        jmp @h
@t:     cmp #9                  ; a TAB: to the next 8
        bne @p
:       lda #' '
        ldx pg_l
        cpx pg_w
        bcs @sp
        sta pg_b,x
        inx
        stx pg_l
        txa
        and #7
        bne :-
        beq @br
@p:     ldx pg_l
        cpx pg_w
        bcs @full
        sta pg_b,x
        inx
        stx pg_l
        cmp #' '
        bne @c1
@br:    lda pg_l                ; (a line may end here)
        sta pg_br
        lda wp
        sta pg_bp
        lda wp+1
        sta pg_bp+1
@c1:    jmp @c
@sp:    clc
        rts
@full:  cmp #' '                ; no more room: a space ends it
        beq @e
        ldx pg_br
        beq @hard
        stx pg_l
        lda pg_bp
        sta wp
        lda pg_bp+1
        sta wp+1
@e:     clc
        rts
@hard:  lda wp                  ; no space in it: cut, the letter next
        bne :+
        dec wp+1
:       dec wp
        clc
        rts

; pg_put: that line printed (carry set: a blank one), the row filled, RETURN
pg_put: lda #0
        bcs :+
        lda pg_l
:       sta tmp3
        ldx #0
        stx pg_x
        lda pg_rv
        beq @l
        lda #$12
        jsr CHROUT
@l:     cpx tmp3
        bcs @f
        lda pg_b,x
        and #$7F                ; a control code: its letter, reversed
        cmp #$20
        bcs :+
        lda #$12
        jsr CHROUT
        lda pg_b,x
        ora #$40
        jsr CHROUT
        lda #$92
        bne :++
:       lda pg_b,x
:       jsr CHROUT
        lda #0
        sta QTSW
        inx
        bne @l
@f:     stx pg_x
        lda #$92
        jsr CHROUT
:       lda #' '
        jsr pg_ch
        bcc :-
        lda #$0D
        jmp CHROUT

; pg_get: A = the next byte (converted), wp past it; pg_peek: wp stays.
; Carry set: the end
pg_get: jsr pg_peek
        bcs :+
        inc wp
        bne :+
        inc wp+1
:       rts
pg_peek:
        lda wp
        cmp bp
        bne @h
        lda wp+1
        cmp bp+1
        bne @h
        lda pg_eof
        bne @no
        jsr pg_fill
        jmp pg_peek
@no:    sec
        rts
@h:     ldy #0
        lda (wp),y
        ldy pg_asc
        beq :+
        jsr conv
:       clc
        rts

; pg_fill: more of the file, to the next page; pg_eof 1: its end, 2: the
; buffer's. RUN/STOP: out
pg_fill:
        ldx #LF_IN
        jsr CHKIN
@l:     jsr CHRIN
        ldy #0
        sta (bp),y
        ldx STATUS
        inc bp
        bne :+
        inc bp+1
:       txa
        beq :+
        lda #1
        sta pg_eof
        jmp CLRCHN
:       lda bp
        bne @l
        lda bp+1
        cmp #>CBUF_END
        bcc :+
        lda #2
        sta pg_eof
:       jsr CLRCHN
        jsr STOP
        bne :+
        ldx cmd_sp              ; (from any depth)
        txs
        jsr pg_out
        jmp done
:       rts

; pg_open: the word opened: from its drive, else, for a .MD, from home's
; HELP or pip's own drive. pg_md: a .MD
pg_open:
        lda #0
        sta pg_from
        sta pg_md
        lda drive
        sta defdrv
        lda #0
        sta tgt
        ldx w_at
        ldy w_end
        jsr spec
        ldx ln                  ; .MD?
        cpx #4
        bcc :+
        lda nm-3,x
        cmp #'.'
        bne :+
        lda nm-2,x
        and #$7F
        cmp #'M'
        bne :+
        lda nm-1,x
        and #$7F
        cmp #'D'
        bne :+
        inc pg_md
:       lda drv
        jsr @open
        bcc @r
        lda pg_md
        beq @bad
        lda sbuf                ; (62, not there)
        cmp #'6'
        bne @bad
        lda HM_MARK
        cmp #HM_SET
        bne @own
        ldx #0                  ; //RUN64/HELP/:NAME.MD
        lda #'/'
        sta obuf
        sta obuf+1
:       lda HM_PATH,x
        sta obuf+2,x
        inx
        cpx HM_LEN
        bcc :-
        ldy #0
:       lda pg_hdir,y
        sta obuf+2,x
        inx
        iny
        cpy #PG_HDIR
        bcc :-
        inx
        inx
        stx pg_from
        ldy #0
:       lda nm,y
        sta obuf,x
        inx
        iny
        cpy ln
        bcc :-
        stx obl
        lda HM_DRV
        jsr @again
        bcc @r
        bcs @bad
@own:   lda own
        cmp ddrv
        beq @bad
        jsr @open
        bcc @r
@bad:   jsr pr_st
        jmp abort
@r:     rts
@open:  pha
        ldx #0
        jsr ob_nm
        pla
@again: sta ddrv
        lda #LF_IN
        jsr CLOSE
        lda #LF_C1
        jsr CLOSE
        lda ddrv
        ldy #LF_C1
        jsr copen
        lda #LF_IN
        ldx ddrv
        ldy #LF_C1
        jmp f_open

HM_NOCODE = 1
        .include "home.inc"

        .segment "RODATA"
pg_hdir: .byte "HELP/:"
PG_HDIR = * - pg_hdir
pg_kt:  .byte " F", $87                 ; F5
        .byte "B", $14, $86             ; DEL, F3
        .byte "J", $0D, $11             ; RETURN, cursor down
        .byte "K", $91
        .byte "D", "U"
        .byte "G", $13, $85             ; HOME, F1
        .byte $C7, $93, $88             ; SHIFT+G, CLR, F7
        .byte "/", "N", "A", "?H"
        .byte "Q", $03, $5F, $AB        ; RUN/STOP, the left arrow, C= + Q
PG_KEYS = * - pg_kt
pg_ka:  .byte 0,0,0, 2,2,2, 4,4,4, 6,6, 8, 10, 12,12,12, 14,14,14
        .byte 16, 18, 20, 22,22, 24,24,24,24
        .assert * - pg_ka = PG_KEYS, error, "pipmore: a key, what it does"
pg_at:  .word pg_pgdn-1, pg_pgup-1, pg_down-1, pg_up-1, pg_hdn-1, pg_hup-1
        .word pg_first-1, pg_end-1, pg_find-1, pg_next-1, pg_ascii-1
        .word pg_help-1, pg_quit-1
pg_thint: .byte "SPACE B / Q, ?: KEYS", 0
pg_tkeys: .byte "RET K D U G / N A Q", 0
pg_tnot:  .byte "NOT THERE", 0
pg_tend:  .byte "END", 0
pg_tfull: .byte "FULL", 0

        .segment "BSS"
PG_PMAX = 24
own:    .res 1                  ; the drive pip was loaded from
top:    .res 2                  ; the screen's first line, in the buffer,
bot:    .res 2                  ;  and past its last
tgt2:   .res 2
pg_w:   .res 1                  ; a line's room, the text's rows
pg_h:   .res 1
pg_set: .res 1                  ; not 0: the lower case set was there
pg_eof: .res 1
pg_asc: .res 1                  ; not 0: ASCII
pg_md:  .res 1
pg_from: .res 1                 ; where the name is in obuf
pg_n:   .res 1
pg_k:   .res 1
pg_i:   .res 1
pg_x:   .res 1
pg_t:   .res 2
pg_l:   .res 1                  ; the line, laid out (pg_line)
pg_rv:  .res 1
pg_br:  .res 1                  ; where it may end, and the place after it
pg_bp:  .res 2
pg_pn:  .res 1                  ; the text looked for
pg_p:   .res PG_PMAX
pg_b:   .res 80

        .segment "CODE"         ; (what is included after this)
