; at the start: the drive, and the folder in the name we were started by
pcwhere: LDA FA
        STA LIBDEV
        LDX #0
        STX LIBLEN              ; (and in ARG: BASIC's ROM is over it still)
        STX ARG
        LDA BUF
        BMI pch3
        LDX COUNT
        CPX #LIBMAX
        BCC pch1
        LDX #LIBMAX
pch1:   DEX
        BMI pch3
        LDA BUF,X
        CMP #':'
        BNE pch1
        INX
        STX LIBLEN
        STX ARG
        TXA
        TAY
pch1a:  DEY
        BMI pch3
        LDA BUF,Y
        STA LIBNAM,Y
        JMP pch1a
pch3:   LDX ARG
        LDY #0
pch4:   LDA pcname,Y
        STA LIBNAM,X
        INX
        INY
        CPY #11
        BNE pch4
        RTS
pcname: .byte "FORTRAN.LIB"
