; ===========================================================================
; decimal.inc - a 16-bit number in decimal, our own LINPRT (the user,
; 2026-12-13: "LINPRT in ROM might be terribly stupid. can we make our own
; compact version?")
;
;   jsr prt16    A (high byte) and X (low) as an unsigned number, 0-65535,
;                no leading zeros, through CHROUT: LINPRT's interface
;
; LINPRT ($BDCD) goes through the floating point: FAC, ARG, BITS, INDEX,
; INDEX2, CHARAC, VALTYP, a string descriptor and page 1 from $00FF
; (docs/ROM.md), and needs BASIC's ROM in. This one subtracts 10000, 1000,
; 100 and 10 in turn: no zero page, no BASIC ROM, its 3 bytes of state in
; its own code (it is in RAM); A, X and Y used. Included in CODE.
; ===========================================================================

prt16:  sta d16_v+1
        stx d16_v
        ldy #3                  ; 10000, 1000, 100, 10
        lda #0
        sta d16_z               ; no digit printed yet
@dig:   ldx #'0'-1
        sec
@sub:   inx                     ; the digit: how many times it goes
        lda d16_v
        sbc d16_lo,y
        sta d16_v
        lda d16_v+1
        sbc d16_hi,y
        sta d16_v+1
        bcs @sub
        lda d16_v               ; once too many: added back
        adc d16_lo,y
        sta d16_v
        lda d16_v+1
        adc d16_hi,y
        sta d16_v+1
        txa
        cpx #'0'
        bne @put
        ldx d16_z               ; a leading zero: left out
        beq @next
@put:   jsr CHROUT              ; (X and Y kept)
        inc d16_z
@next:  dey
        bpl @dig
        lda d16_v               ; the ones: always
        ora #'0'
        jmp CHROUT

d16_lo: .byte <10, <100, <1000, <10000
d16_hi: .byte >10, >100, >1000, >10000
d16_v:  .res 2
d16_z:  .res 1
