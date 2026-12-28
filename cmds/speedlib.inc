; ===========================================================================
; speedlib.inc - what the speed tests share (ULTSPEED, NETSPEED): the bytes
; sent and checked, the clock (CIA 2's timers), a result's line, numbers,
; and the text on the screen and in the report, sent by usave.inc.
; The includer sets TBUF, PAGES (the test's memory), the macro `say`, the
; zero page tp and bp, CIA2_*; includes usave.inc.
; ===========================================================================

; ---------------------------------------------------------------------------
; The bytes: each its address's low byte EOR its page

bstart: lda #<TBUF
        sta bp
        lda #>TBUF
        sta bp+1
        rts

pattern:
        jsr bstart
        ldy #0
:       tya
        eor bp+1
        sta (bp),y
        iny
        bne :-
        jsr bnext
        bcc :-
        rts

clear:  jsr bstart
        ldy #0
:       tya                     ; (each wrong)
        eor bp+1
        eor #$FF
        sta (bp),y
        iny
        bne :-
        jsr bnext
        bcc :-
        rts

; check: carry set when a byte is wrong
check:  jsr bstart
        ldy #0
:       tya
        eor bp+1
        cmp (bp),y
        bne @bad
        iny
        bne :-
        jsr bnext
        bcc :-
        clc
        rts
@bad:   sec
        rts

bnext:  inc bp+1
        lda bp+1
        cmp #>TBUF+PAGES
        rts

; ---------------------------------------------------------------------------
; The clock

t_start:
        lda #0
        sta CIA2_CRA
        sta CIA2_CRB
        lda #$FF
        sta CIA2_TA
        sta CIA2_TA+1
        sta CIA2_TB
        sta CIA2_TB+1
        lda #$51                ; B counts A's underflows
        sta CIA2_CRB
        lda old_cra
        and #$80
        ora #$11
        sta CIA2_CRA
        rts

; t_stopc: cyc the cycles since t_start; the carry kept as fail
t_stopc:
        lda #0
        sta CIA2_CRA            ; (the carry is not touched)
        ldx #3
:       lda CIA2_TA,x
        eor #$FF
        sta cyc,x
        dex
        bpl :-
        lda #0
        sta CIA2_CRB
        rol a
        sta fail
        rts

; ---------------------------------------------------------------------------
; A result: its time, bytes a second, OK or BAD

result: jsr check
        lda #0
        rol a
        ora fail
        sta fail
result_w:
        lda #1
        jsr res_n
        lda fail
okbad:  bne :+
        say "OK"
        jmp crlf
:       say "BAD"
        jmp crlf

; res_n: cyc as milliseconds, and A x 16 KB a second (A 0: the time and
; OK or BAD alone)
res_n:  sta rn
        ldx #1                  ; tenths of a ms: cycles x 2 / 197 (PAL),
        lda PALNTS              ;  x 4 / 409 (NTSC)
        and #1
        eor #1
        tay                     ; Y 0 PAL, 1 NTSC
        bne :+
        ldx #0
:
@sh:    asl cyc
        rol cyc+1
        rol cyc+2
        rol cyc+3
        dex
        bpl @sh
        ldx #3
:       lda cyc,x
        sta num,x
        dex
        bpl :-
        lda #0
        sta den+2
        sta den+3
        lda dv_lo,y
        sta den
        lda dv_hi,y
        sta den+1
        jsr div32
        ldx #3
:       lda num,x
        sta tms,x
        dex
        bpl :-
        lda #7                  ; the ms, then a tenth
        ldx #1
        jsr dec32
        lda rn
        bne :+
        say "             "
        lda fail
        jmp okbad
:       ldx #3
:       lda tms,x
        sta den,x
        dex
        bpl :-
        lda #0
        sta num
        sta num+1
        sta num+2
        sta num+3
        ldy rn                  ; the bytes x 10000
@add:   ldx #0
        clc
        php
:       plp
        lda bytes_k,x
        adc num,x
        sta num,x
        php
        inx
        cpx #4
        bcc :-
        plp
        dey
        bne @add
        lda den
        ora den+1
        ora den+2
        ora den+3
        bne :+
        inc den
:       jsr div32
        lda #9
        ldx #0
        jsr dec32
        lda #' '
        jsr out
        jmp out

; div32: num = num / den, rem the rest
div32:  lda #0
        sta rem
        sta rem+1
        sta rem+2
        sta rem+3
        ldy #32
@l:     asl num
        rol num+1
        rol num+2
        rol num+3
        rol rem
        rol rem+1
        rol rem+2
        rol rem+3
        sec
        lda rem
        sbc den
        pha
        lda rem+1
        sbc den+1
        pha
        lda rem+2
        sbc den+2
        tax
        lda rem+3
        sbc den+3
        bcc @no
        sta rem+3
        stx rem+2
        pla
        sta rem+1
        pla
        sta rem
        inc num
        bcs @n
@no:    pla
        pla
@n:     dey
        bne @l
        rts

; dec32: num right-aligned in A columns, X digits after a point
dec32:  sta wid
        stx pts
        lda #10
        sta den
        lda #0
        sta den+1
        sta den+2
        sta den+3
        ldx #0
@d:     stx dn
        jsr div32
        ldx dn
        lda rem
        ora #'0'
        sta dg,x
        inx
        cpx pts                 ; (a point after so many)
        bne :+
        lda #'.'
        sta dg,x
        inx
        stx dn
        jmp @d                  ; (a digit before it, always)
:       lda num
        ora num+1
        ora num+2
        ora num+3
        bne @d
        stx dn
        lda wid
        sec
        sbc dn
        bcc @p
        beq @p
        tax
:       lda #' '
        jsr out
        dex
        bne :-
@p:     ldx dn
:       dex
        lda dg,x
        jsr out
        txa
        bne :-
        rts

; ---------------------------------------------------------------------------
; Output: the screen and the report. X and Y kept

out:    sta oc
        stx ox
        sty oy
        jsr CHROUT
        lda rp
        sta tp
        lda rp+1
        sta tp+1
        cmp #>(rep_end-1)
        bcs :+
        ldy #0
        lda oc
        sta (tp),y
        inc rp
        bne :+
        inc rp+1
:       ldx ox
        ldy oy
        lda oc
        rts

outs:   pla
        sta sp_
        pla
        sta sp_+1
:       inc sp_
        bne :+
        inc sp_+1
:       lda sp_
        sta tp
        lda sp_+1
        sta tp+1
        ldy #0
        lda (tp),y
        beq :+
        jsr out
        jmp :--
:       lda sp_+1
        pha
        lda sp_
        pha
        rts

yesno:  bne :+
        say "NO"
        rts
:       say "YES"
        rts

dec8:   sta num
        lda #0
        sta num+1
        sta num+2
        sta num+3
        tax
        jmp dec32

; usave.inc's: the report's bytes
us_rewind:
        lda #<rep
        sta sp_
        lda #>rep
        sta sp_+1
        rts
us_byte:
        lda sp_
        cmp rp
        lda sp_+1
        sbc rp+1
        bcs @r
        lda sp_
        sta tp
        lda sp_+1
        sta tp+1
        inc sp_
        bne :+
        inc sp_+1
:       ldy #0
        lda (tp),y
        clc
@r:     rts

        .segment "RODATA"
bytes_k: .dword PAGES*256*10000
dv_lo:  .byte 197, <409
dv_hi:  .byte 0, >409

        .segment "BSS"
old_cra: .res 1
old_crb: .res 1
fail:    .res 1
rn:      .res 1
cyc:     .res 4
tms:     .res 4
num:     .res 4
den:     .res 4
rem:     .res 4
wid:     .res 1
pts:     .res 1
dn:      .res 1
dg:      .res 13
oc:      .res 1
ox:      .res 1
oy:      .res 1
rp:      .res 2
sp_:     .res 2
rep:     .res 1024
rep_end:

        .segment "CODE"
