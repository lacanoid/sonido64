; APL's own sums (0.25, release 0.87): COBOL's went past 32 bits without a
; word. RA, RB: 32 bits, signed, and the decimals (+4). What does not fit
; loses decimals; when it has none left, DOMAIN ERROR
toobig: JMP domerr
opadd:  JSR align
        JSR add32
        BVS toobig
        RTS
opsub:  JSR align
        JSR sub32
        BVS toobig
        RTS
; RA and RB to the same scale: the smaller one's up; no room: the other's down
align:  LDA RA+4
        CMP RB+4
        BEQ al9
        BCC al1
        JSR swapab
        JSR al1
        JMP swapab
al1:    LDA RA+3                ; RA the smaller scale
        BPL al2
        EOR #$FF
al2:    CMP #$0C
        BCS al3
        JSR mul10
        INC RA+4
        BNE al4
al3:    JSR swapab
        JSR sdiv10
        DEC RA+4
        JSR swapab
al4:    LDA RA+4
        CMP RB+4
        BNE al1
al9:    RTS
; RA * RB: both 16 bits by mul32, else the whole product, RT (high) and RR;
; decimals cut until it has 31 bits and at most 6 of them
opmul:  CLC
        LDA RA+4
        ADC RB+4
        STA TSC
        LDA RA+3
        EOR RB+3
        PHA
        LDA RA+3
        BPL om1
        JSR nega
om1:    LDA RB+3
        BPL om2
        JSR negb
om2:    LDA #0
        LDX #3
om3:    STA RT,X
        DEX
        BPL om3
        LDA RA+3
        ORA RA+2
        ORA RB+3
        ORA RB+2
        BNE om4
        JSR mul32
        JMP om8
om4:    LDY #32
om5:    LSR RB+3
        ROR RB+2
        ROR RB+1
        ROR RB
        BCC om6
        CLC
        LDA RT
        ADC RA
        STA RT
        LDA RT+1
        ADC RA+1
        STA RT+1
        LDA RT+2
        ADC RA+2
        STA RT+2
        LDA RT+3
        ADC RA+3
        STA RT+3
om6:    LDX #3
om7:    ROR RT,X
        DEX
        BPL om7
        LDX #3
om7a:   ROR RR,X
        DEX
        BPL om7a
        DEY
        BNE om5
om8:    LDA RT
        ORA RT+1
        ORA RT+2
        ORA RT+3
        BNE om9
        LDA RR+3
        BMI om9
        LDA TSC
        CMP #7
        BCC om12
om9:    LDA TSC                 ; a decimal less: the 64 bits by 10
        BEQ omover
        DEC TSC
        LDA #0
        LDY #64
om10:   ASL RR
        ROL RR+1
        ROL RR+2
        ROL RR+3
        ROL RT
        ROL RT+1
        ROL RT+2
        ROL RT+3
        ROL
        CMP #10
        BCC om11
        SBC #10
        INC RR
om11:   DEY
        BNE om10
        BEQ om8
omover: JMP domerr
om12:   STA RA+4
        LDX #3
om13:   LDA RR,X
        STA RA,X
        DEX
        BPL om13
        PLA
        BPL om14
        JMP nega
om14:   RTS
; the number SP1/SL1 -> RA (decimals it has no room for dropped)
parsestr: JSR rzero
        LDA #0
        STA NSG
        STA PAFT
        TAY
pa1:    CPY SL1
        BEQ pa9
        LDA (SP1),Y
        INY
        CMP #32
        BEQ pa1
        CMP #'-'
        BNE pa3
        INC NSG
        BNE pa4
pa3:    CMP #'+'
        BEQ pa4
        DEY
pa4:    CPY SL1
        BEQ pa9
        LDA (SP1),Y
        INY
        CMP #'.'
        BNE pa5
        LDA PAFT
        BNE pabad               ; (1.2.3)
        INC PAFT
        BNE pa4
pa5:    SEC
        SBC #48
        BCC pa9
        CMP #10
        BCS pa9
        STA FCH
        LDX RA+3
        LDA PAFT
        BEQ pa6
        CPX #$0C
        BCS pa4
        LDA RA+4
        CMP #9
        BCS pa4
        INC RA+4
pa6:    CPX #$0D
        BCS pa8
        STY FIX
        JSR mul10
        LDY FIX
        CLC
        LDA RA
        ADC FCH
        STA RA
        BCC pa7
        INC RA+1
        BNE pa7
        INC RA+2
        BNE pa7
        INC RA+3
pa7:    LDA RA+3
        BPL pa4
pa8:    JMP domerr
pa9:    LDA NSG
        BEQ pa10
        JMP nega
pa10:   RTS
pabad:  JMP synerr
