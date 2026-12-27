; ===========================================================================
; match.inc - VI128's patterns, for / ? n N * # and :s (docs/VI128.md). Three
; sizes, one of them built in (VI_RX, the Makefile's VI128_SEARCH):
;   0  text only
;   1  a small matcher: . * [...] [^...] ^ $ and \ (the next one is itself)
;   2  REGEX's engine (common/regex.inc)
; With :set ic (ic $80) upper and lower case are the same, in all three.
;
;   m_prep  spat, slen: the pattern got ready; carry set: a bad one (said)
;   m_at    carry clear: it matches at p, m_len characters (0 can be). Only
;           m_... changed, and the registers. A match never passes a CR: 254
;           characters at most
; ===========================================================================

; fold: A's upper case letters as lower, with :set ic (X, Y kept)
fold:   bit ic
        bpl :+
        cmp #$C1
        bcc :+
        cmp #$DB
        bcs :+
        and #$7F
:       rts

.if VI_RX > 0
; m_quick: m_q the character every match starts with (folded), 0 not known:
; most places are passed over by it
m_quick:
        lda #0
        sta m_q
.if VI_RX = 2
        ldx slen                ; (either side of a |: not known)
:       lda spat-1,x
        cmp #RXC_BAR
        beq @r
        dex
        bne :-
.endif
        lda spat
        jsr cls
        cmp #1
        bne @r
        ldx slen
        cpx #2
        bcc @y
        lda spat+1
        cmp #'*'
        beq @r
.if VI_RX = 2
        cmp #'?'
        beq @r
        cmp #RXC_LBR
        beq @r
.endif
@y:     lda spat
        jsr fold
        sta m_q
@r:     rts
.endif

; ---------------------------------------------------------------------------
.if VI_RX = 0
m_prep: lda #CR                 ; (before the text: a line's end)
        sta tbeg-1
        clc
        rts

m_at:   ldy #0
@m:     lda spat,y
        jsr fold
        sta m_c
        lda (p),y
        jsr fold
        cmp m_c
        bne @no
        iny
        cpy slen
        bne @m
        sty m_len
        clc
        rts
@no:    sec
        rts

; ---------------------------------------------------------------------------
.elseif VI_RX = 1
M_DEPTH = 16                    ; the most * at work at once
M_TRIES = 8                     ; x 256: ways tried at one place, then no

m_prep: lda #CR
        sta tbeg-1
        jsr m_quick
        clc
        rts

m_no:   sec
        rts
m_at:   ldy #0
        lda m_q
        beq :+
        lda (p),y
        jsr fold
        cmp m_q
        bne m_no
:       sty m_d
        sty m_try
        ldx #M_TRIES
        stx m_try+1
        ldx #0
        lda spat
        cmp #'^'
        bne m_here
        dec16 p                 ; a line's start?
        lda (p),y
        tax
        inc16 p
        cpx #CR
        bne m_no
        ldx #1
; the pattern from X on, the text from Y on
m_here: cpx slen
        bcs @ok
        lda spat,x
        cmp #'$'
        bne @it
        inx
        cpx slen
        bcs @end
        dex                     ; (not the last: itself)
@it:    jsr m_item
        sty m_y
        ldx m_nx
        cpx slen
        bcs @one
        lda spat,x
        cmp #'*'
        beq @star
@one:   jsr m_one
        bcs @fail
        iny
        cpy #$FF
        beq @fail
        ldx m_nx
        jmp m_here
@end:   lda (p),y
        cmp #CR
        bne @fail
@ok:    sty m_len
        clc
        rts
@no:    sec
        rts
@star:  jsr m_one               ; as many as there are
        bcs :+
        iny
        cpy #$FF
        bne @star
:       ldx m_d
        cpx #M_DEPTH
        bcs @no
        inc m_d
        lda m_y
        sta m_lo,x
        tya
        sta m_hi,x
        lda m_nx
        adc #1                  ; (C clear)
        sta m_go,x
        tax
        jmp m_here
@fail:  inc m_try
        bne :+
        dec m_try+1
        beq @no
:       ldx m_d                 ; the last * one less
        beq @no
        lda m_hi-1,x
        cmp m_lo-1,x
        bne :+
        dec m_d                 ; none left there: the * before it
        jmp :-
:       dec m_hi-1,x
        ldy m_hi-1,x
        lda m_go-1,x
        tax
        jmp m_here

; m_item: the item at X: m_k 0 the character m_c, 1 any, 2 a class (from
; m_cs on, m_neg $FF: not in it); m_nx after it. Y kept
m_item: sty m_y
        lda #0
        sta m_k
        sta m_neg
        lda spat,x
        inx
        cmp #'.'
        beq @any
        cmp #'['
        beq @cls
        cmp #'\'
        bne @chr
        cpx slen                ; (the last: itself)
        bcs @chr
        lda spat,x
        inx
@chr:   jsr fold
        sta m_c
@nx:    stx m_nx
        ldy m_y
        rts
@any:   inc m_k
        bne @nx
@cls:   sta m_c
        stx m_nx                ; (no ]: the [ itself)
        lda spat,x
        cmp #'^'
        bne :+
        dec m_neg
        inx
:       stx m_cs
:       inx                     ; (the first: in it, a ] too)
        cpx slen
        bcs @noc
        lda spat,x
        cmp #']'
        bne :-
        lda #2
        sta m_k
        inx
        bne @nx
@noc:   ldy m_y
        rts

; m_one: carry clear: the item takes the text's character Y (Y kept)
m_one:  lda (p),y
        cmp #CR
        beq @no
        jsr fold
        ldx m_k
        beq @chr
        dex
        beq @yes
        sta m_ch
        ldx m_cs
@l:     inx
        cpx m_nx                ; (m_nx-1: the ])
        bcs @not
        lda spat-1,x
        jsr fold
        sta m_c
        lda spat,x              ; a-z
        cmp #'-'
        bne @sgl
        inx
        inx
        cpx m_nx
        bcs @dash               ; (a - last: itself)
        lda spat-1,x
        jsr fold
        cmp m_ch                ; the end below it?
        bcc @l
        lda m_ch
        cmp m_c
        bcc @l
        bcs @in
@dash:  dex
        dex
@sgl:   lda m_c
        cmp m_ch
        bne @l
@in:    lda m_neg
        bne @no
@yes:   clc
        rts
@not:   lda m_neg
        bne @yes
@no:    sec
        rts
@chr:   cmp m_c
        beq @yes
        bne @no

; ---------------------------------------------------------------------------
.else
RX_ZP = rxz
RX_ONCE = 1                     ; (only the place asked for)
        .include "regex.inc"

m_prep: lda #CR
        sta tbeg-1
        jsr m_quick
        lda #0                  ; no line in m_buf yet
        sta m_ls+1
        ldy #0                  ; the pattern folded, but for \W \S \D \B
:       lda spat,y
        jsr fold
        sta m_buf,y
        cmp #'\'
        bne :+
        iny
        lda spat,y
        sta m_buf,y
:       iny
        cpy slen
        bcc :--
        lda #<m_buf
        ldy #>m_buf
        sta rxz
        sty rxz+1
        lda slen
        jsr rx_compile
        bcc :+
        lda #<m_badpat
        ldy #>m_badpat
        jsr msg_set
        sec
:       rts

m_at:   lda m_q
        beq :+
        ldy #0
        lda (p),y
        jsr fold
        cmp m_q
        beq :+
        sec
        rts
:       lda m_ls+1              ; p in m_buf's line?
        beq @new
        cmp16 p, m_ls
        bcc @new
        cmp16 m_le, p
        bcc @new
        jmp m_have
@new:   ld16 rxz, p             ; its line's start
:       dec16 rxz
        ldy #0
        lda (rxz),y
        cmp #CR
        bne :-
        inc16 rxz
        ld16 m_ls, rxz
        ldy #0                  ; the line, folded
:       lda (rxz),y
        cmp #CR
        beq :+
        jsr fold
        sta m_buf,y
        iny
        cpy #254
        bne :-
:       sty m_n
        tya
        clc
        adc m_ls
        sta m_le
        lda m_ls+1
        adc #0
        sta m_le+1
        cmp16 m_le, p
        bcs m_have
m_no:   sec                     ; (past 254)
        rts
m_have: lda #<m_buf
        ldy #>m_buf
        sta rxz
        sty rxz+1
        sec
        lda p
        sbc m_ls
        sta rx_start
        lda #<5000
        ldy #>5000
        sta rx_limit
        sty rx_limit+1
        lda m_n
        jsr rx_exec
        bcs m_no
        lsr a
        bcc m_no
        sec
        lda rx_slot+1
        sbc rx_slot
        sta m_len
        clc
        rts
.endif
