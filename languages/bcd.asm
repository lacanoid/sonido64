; ===================================================================
; (0.26) big numbers: more than 9 digits, in packed decimal. A value's
; scale with bit 7 set: its bytes 0 and 1 then point to BN digits' bytes
; (the lowest first) and a sign (0 or $80), in one of BSN places (BSLOT),
; taken in turn, those the value stack points to left alone. Work is done
; in BA, BB and BR: BW bytes (one more than a value has) and the sign.
; ===================================================================
BN     = 18                     ; 36 digits
BW     = 19
BSN    = 8
BO     = BW+1                   ; BB = BA+BO, BR = BA+BO2
BO2    = BO+BO
;@PIECE BIG
; RA -> BA, its scale BAS
bgla:   LDX #BW
        LDA #0
bla1:   STA BA,X
        DEX
        BPL bla1
        LDA RA+4
        AND #$7F
        STA BAS
        BIT RA+4
        BPL bla3
        LDY #BN
        LDA RA
        STA Z3
        LDA RA+1
        STA Z3+1
        LDA (Z3),Y
        STA BA+BW
        DEY
bla2:   LDA (Z3),Y
        STA BA,Y
        DEY
        BPL bla2
        RTS
bla3:   LDA RA+3                ; a small one: doubled bit by bit
        AND #$80
        STA BA+BW
        BPL bla4
        JSR nega
bla4:   LDY #32
        PHP
        SEI                     ; (the KERNAL's IRQ is no friend of SED)
        SED
bla5:   ASL RA
        ROL RA+1
        ROL RA+2
        ROL RA+3
        LDA BA
        ADC BA
        STA BA
        LDA BA+1
        ADC BA+1
        STA BA+1
        LDA BA+2
        ADC BA+2
        STA BA+2
        LDA BA+3
        ADC BA+3
        STA BA+3
        LDA BA+4
        ADC BA+4
        STA BA+4
        DEY
        BNE bla5
        PLP
        RTS
; RA -> BB (BBS), RB -> BA (BAS)
bgpair: JSR bgla
        LDX #BW
bpa1:   LDA BA,X
        STA BB,X
        DEX
        BPL bpa1
        LDA BAS
        STA BBS
        JSR swapab
        JMP bgla
; BA (BAS) -> RA: small when it has at most 9 digits and 9 decimals
bgpack: LDA BA+BN               ; more than 36 digits: decimals dropped
        BEQ bpk1
        LDA BAS
        BNE bpk0
bgtoo:  JSR rterr
        .byte "NUMBER TOO BIG",0
bpk0:   LDX #0
        JSR bgshr
        DEC BAS
        JMP bgpack
bpk1:   LDA #0
        LDX #BN-1
bpk2:   ORA BA,X
        DEX
        CPX #4
        BNE bpk2
        CMP #0
        BNE bpkb
        LDA BA+4
        CMP #$10
        BCS bpkb
        ORA BA+3
        ORA BA+2
        ORA BA+1
        ORA BA
        BNE bpk3
        JMP rzero
bpk3:   LDA BAS
        CMP #10
        BCS bpkb
        JSR rzero
        LDY #4
bpk4:   STY BCN
        LDA BA,Y
        PHA
        LSR
        LSR
        LSR
        LSR
        JSR bgdg
        PLA
        AND #$0F
        JSR bgdg
        LDY BCN
        DEY
        BPL bpk4
        LDA BAS
        STA RA+4
        BIT BA+BW
        BPL bpk5
        JMP nega
bpk5:   RTS
bpkb:   JSR bgnew
        LDY #BN
        LDA BA+BW
        STA (Z3),Y
        DEY
bpk6:   LDA BA,Y
        STA (Z3),Y
        DEY
        BPL bpk6
        LDA Z3
        STA RA
        LDA Z3+1
        STA RA+1
        LDA #$7F                ; (no index, no count: toint's users see it)
        STA RA+2
        STA RA+3
        LDA BAS
        ORA #$80
        STA RA+4
        RTS
bgdg:   PHA                     ; RA = RA * 10 + A
        JSR mul10
        PLA
        CLC
        ADC RA
        STA RA
        BCC bdg9
        INC RA+1
        BNE bdg9
        INC RA+2
        BNE bdg9
        INC RA+3
bdg9:   RTS
; a free place -> Z3
bgnew:  LDA #BSN
        STA BCN
bnw1:   LDX BSI
        INX
        CPX #BSN
        BCC bnw2
        LDX #0
bnw2:   STX BSI
        LDA bsllo,X
        STA Z3
        LDA bslhi,X
        STA Z3+1
        BIT RB+4
        BPL bnw3
        LDA RB
        CMP Z3
        BEQ bnw6
bnw3:   LDX VSP
bnw4:   CPX #0
        BEQ bnw9
        DEX
        DEX
        DEX
        DEX
        DEX
        LDA VSTK+4,X
        BPL bnw4
        LDA VSTK,X
        CMP Z3
        BNE bnw4
bnw6:   DEC BCN
        BNE bnw1
        JSR rterr
        .byte "TOO COMPLEX",0
bnw9:   RTS
bsllo:  .byte <BSLOT,<BSLOT+19,<BSLOT+38,<BSLOT+57,<BSLOT+76,<BSLOT+95,<BSLOT+114,<BSLOT+133
bslhi:  .byte >BSLOT,>BSLOT+19,>BSLOT+38,>BSLOT+57,>BSLOT+76,>BSLOT+95,>BSLOT+114,>BSLOT+133
; BA+X a digit to the left (* 10), to the right (/ 10, the digit dropped)
bgshl:  STX BSX
        LDA #4
        STA BSC
bsl1:   LDX BSX
        LDY #BW
        CLC
bsl2:   ROL BA,X
        INX
        DEY
        BNE bsl2
        DEC BSC
        BNE bsl1
        LDX BSX
        RTS
bgshr:  STX BSX
        LDA #4
        STA BSC
bsr1:   LDA BSX
        CLC
        ADC #BW-1
        TAX
        LDY #BW
        CLC
bsr2:   ROR BA,X
        DEX
        DEY
        BNE bsr2
        DEC BSC
        BNE bsr1
        LDX BSX
        RTS
; BA and BB to the same scale: the smaller one's up while there is room,
; then the larger one's down
bgeq:   LDA BAS
        CMP BBS
        BEQ beq9
        BCS beq3
        LDX #0
        LDA BA+BN-1
        CMP #$10
        BCS beq2
        JSR bgshl
        INC BAS
        JMP bgeq
beq2:   LDX #BO
        JSR bgshr
        DEC BBS
        JMP bgeq
beq3:   LDX #BO
        LDA BB+BN-1
        CMP #$10
        BCS beq4
        JSR bgshl
        INC BBS
        JMP bgeq
beq4:   LDX #0
        JSR bgshr
        DEC BAS
        JMP bgeq
beq9:   RTS
; RA + RB, RA - RB -> RA
bgsub:  JSR bgpair
        LDA BA+BW
        EOR #$80
        STA BA+BW
        JMP bgad1
bgadd:  JSR bgpair
bgad1:  JSR bgeq
        LDA BA+BW
        EOR BB+BW
        BMI bgad3
        LDX #0
        LDY #BW
        PHP
        SEI
        SED
        CLC
bgad2:  LDA BA,X
        ADC BB,X
        STA BA,X
        INX
        DEY
        BNE bgad2
        PLP
        JMP bgpack
bgad3:  LDX #0                  ; the signs differ: BB - BA, BB's sign
        LDY #BW
        PHP
        SEI
        SED
        SEC
bgad4:  LDA BB,X
        SBC BA,X
        STA BA,X
        INX
        DEY
        BNE bgad4
        LDA BB+BW
        STA BA+BW
        BCS bgad6
        LDX #0                  ; (below 0: turned round)
        LDY #BW
        SEC
bgad5:  LDA #0
        SBC BA,X
        STA BA,X
        INX
        DEY
        BNE bgad5
        LDA BA+BW
        EOR #$80
        STA BA+BW
bgad6:  PLP
        JMP bgpack
; how many digits BA+X has -> A
bglen:  TXA
        CLC
        ADC #BN-1
        TAX
        LDY #BN
bln1:   LDA BA,X
        BNE bln2
        DEX
        DEY
        BNE bln1
        TYA
        RTS
bln2:   CMP #$10                ; (C set: the byte has two)
        TYA
        BCC bln3
        ASL
        RTS
bln3:   ASL
        SBC #0
        RTS
; BR = 0
bgr0:   LDA #0
        LDX #BW
brz1:   STA BR,X
        DEX
        BPL brz1
        RTS
; RA * RB -> RA
bgmul:  JSR bgpair
        LDA BA+BW
        EOR BB+BW
        STA BSG
bmu1:   LDX #0                  ; the digits of the two: 36 at most, decimals
        JSR bglen               ;  dropped for it
        STA BLA
        LDX #BO
        JSR bglen
        STA BLB
        CLC
        ADC BLA
        CMP #37
        BCC bmu4
        LDX #0
        LDA BAS
        ORA BBS
        BNE bmu1a
        JMP bgtoo
bmu1a:  LDA BAS
        CMP BBS
        BCS bmu2
        LDX #BO
        DEC BBS
        BCC bmu3
bmu2:   DEC BAS
bmu3:   JSR bgshr
        JMP bmu1
bmu4:   JSR bgr0
        LDA BAS
        CLC
        ADC BBS
        STA BAS
        LDX BLB                 ; BB's digits from the left
        BEQ bmu9
bmu5:   DEX
        STX BLB
        LDX #BO2
        JSR bgshl
        LDA BLB
        LSR
        TAX
        LDA BB,X
        BCC bmu6
        LSR
        LSR
        LSR
        LSR
bmu6:   AND #$0F
        BEQ bmu8
        STA BDG
        PHP
        SEI
        SED
bmu7:   LDX #0
        LDY #BW
        CLC
bmu7a:  LDA BR,X
        ADC BA,X
        STA BR,X
        INX
        DEY
        BNE bmu7a
        DEC BDG
        BNE bmu7
        PLP
bmu8:   LDX BLB
        BNE bmu5
bmu9:   JSR bgr2a
        LDA BSG
        STA BA+BW
bmu10:  LDA BAS                 ; at most 9 decimals
        CMP #10
        BCC bmu11
        LDX #0
        JSR bgshr
        DEC BAS
        JMP bmu10
bmu11:  JMP bgpack
bgr2a:  LDX #BW-1
br2:    LDA BR,X
        STA BA,X
        DEX
        BPL br2
        RTS
; RA / RB -> RA, with 6 decimals or more when there is room
bgdiv:  JSR bgpre
bdi1:   SEC                     ; the quotient's scale: BBS - BAS
        LDA BBS
        SBC BAS
        BMI bdi2
        CMP BDG
        BCS bdi3
bdi2:   LDA BB+BN-1             ; (BB: what is divided, a digit up)
        CMP #$10
        BCS bdi2a
        LDX #BO
        JSR bgshl
        INC BBS
        JMP bdi1
bdi2a:  SEC
        LDA BBS
        SBC BAS
        BPL bdi3
        JMP bgtoo
bdi3:   PHA
        JSR bgdv
        PLA
        STA BAS
        LDA BSG
        STA BA+BW
        JMP bgpack
; the whole quotient dropped, RA the remainder (its sign what is divided's)
bgrem:  JSR bgpre
        JSR bgeq
        JSR bgdv
        JSR bgr2a
        LDA BBS
        STA BAS
        LDA BB+BW
        STA BA+BW
        JMP bgpack
bgpre:  JSR bgpair
        LDX #0
        JSR bglen
        CMP #0
        BNE bpr1
        JSR rterr
        .byte "DIVIDE BY ZERO",0
bpr1:   LSR                     ; (the bytes a subtraction needs)
        CLC
        ADC #2
        CMP #BW
        BCC bpr2
        LDA #BW
bpr2:   STA BLA
        LDA BA+BW
        EOR BB+BW
        STA BSG
        RTS
; BB / BA: the quotient in BA, the remainder in BR
bgdv:   JSR bgr0
        LDA #36
        STA BLB
bdv1:   LDA BB+BN-1             ; empty bytes on the left passed over
        BNE bdv3
        LDA BLB
        CMP #3
        BCC bdv3
        SBC #2
        STA BLB
        LDX #BN-2
bdv2:   LDA BB,X
        STA BB+1,X
        DEX
        BPL bdv2
        INX
        STX BB
        JMP bdv1
bdv3:   LDX #BO2
        JSR bgshl
        LDA BB+BN-1
        LSR
        LSR
        LSR
        LSR
        ORA BR
        STA BR
        LDX #BO
        JSR bgshl
        LDA #0
        STA BB+BN
bdv4:   PHP
        SEI
        SED
        LDX #0
        LDY BLA
        SEC
bdv5:   LDA BR,X
        SBC BA,X
        STA BR,X
        INX
        DEY
        BNE bdv5
        BCC bdv6
        INC BB                  ; (0-9: no carry out of the digit)
        PLP
        JMP bdv4
bdv6:   LDX #0                  ; one too many: given back
        LDY BLA
        CLC
bdv7:   LDA BR,X
        ADC BA,X
        STA BR,X
        INX
        DEY
        BNE bdv7
        PLP
        DEC BLB
        BNE bdv3
        LDX #BW-1
bdv8:   LDA BB,X
        STA BA,X
        DEX
        BPL bdv8
        RTS
; setscale's: RA to the scale TSC
bgsc:   JSR bgla
bgs1:   LDA BAS
        CMP TSC
        BEQ bgs9
        BCS bgs2
        LDA BA+BN-1
        CMP #$10
        BCC bgs1a
        JMP bgtoo
bgs1a:  LDX #0
        JSR bgshl
        INC BAS
        JMP bgs1
bgs2:   LDX #0
        JSR bgshr
        DEC BAS
        JMP bgs1
bgs9:   JMP bgpack
; -RA
bgneg:  JSR bgla
        LDA BA+BW
        EOR #$80
        STA BA+BW
        JMP bgpack
; RA's sign -> A: 1, $FF
bgsgn:  LDA RA
        STA Z3
        LDA RA+1
        STA Z3+1
        LDY #BN
        LDA (Z3),Y
        BMI bsg1
        LDA #1
        RTS
bsg1:   LDA #$FF
        RTS
; BA without the digits left of A (1-36)
bgcut:  LSR
        TAX
        BCC bct2
        LDA BA,X
        AND #$0F
        STA BA,X
        INX
bct2:   LDA #0
bct3:   STA BA,X
        INX
        CPX #BW
        BCC bct3
        RTS
; a big item's value: digits' bytes (the lowest first), its sign last
bgldi:  JSR bgld0
        LDY BCN
        LDA (DPTR),Y
        STA BA+BW
bli1:   DEY
        LDA (DPTR),Y
        STA BA,Y
        TYA
        BNE bli1
        LDY #2
        LDA (IP),Y
        STA BAS
        JMP bgpack
bgld0:  LDX #BW
        LDA #0
bli0:   STA BA,X
        DEX
        BPL bli0
        LDY #10                 ; its last byte
        LDA (IP),Y
        TAY
        DEY
        STY BCN
        RTS
; RA (at the item's scale) -> the big item
bgsti:  JSR bgla
        LDY #1
        LDA (IP),Y
        INY
        CLC
        ADC (IP),Y
        JSR bgcut
        INY
        LDA (IP),Y              ; (no S: no sign)
        AND #1
        BNE bti1
        STA BA+BW
bti1:   LDY #10
        LDA (IP),Y
        TAY
        DEY
        LDA BA+BW
        STA (DPTR),Y
bti2:   DEY
        LDA BA,Y
        STA (DPTR),Y
        TYA
        BNE bti2
        RTS
; the digits of RA -> DIGBUF, X of them (up to 36)
bgdig:  STX FIX
        JSR bgla
        LDX FIX
        LDY #0
bdg1:   DEX
        BMI bdg8
        TYA
        LSR
        STY FIX
        TAY
        LDA BA,Y
        BCC bdg2
        LSR
        LSR
        LSR
        LSR
bdg2:   AND #$0F
        ORA #48
        STA DIGBUF,X
        LDY FIX
        INY
        BNE bdg1
bdg8:   RTS
;@ENDPIECE
