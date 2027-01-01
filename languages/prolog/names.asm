; nmtest for PROLOG (../editor.asm, NAMES and LIST NAME): a clause's name, in
; column 1. NAMES alone: only where another begins
nmtest: LDY #3
        LDA (Z1),Y
        JSR nmlet
        BCC nmt9
        LDX NMA
        LDA IBUF,X
        BEQ nmt1
        JMP nmcmp
nmt1:   LDX #0                  ; the same as the last one?
        STX NMY
nmt2:   LDA (Z1),Y
        JSR nmch
        BCS nmt3
        LDA #0
nmt3:   CMP NMLAST,X
        BEQ nmt4
        INC NMY
        STA NMLAST,X
nmt4:   INX
        INY
        CMP #0
        BNE nmt2
        LDA #0
        CMP NMY                 ; (C set: 0, the same)
        BCC nmt5
        CLC
        RTS
nmt5:   SEC
nmt9:   RTS
NMLAST: .res 80
