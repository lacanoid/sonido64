; RUN, a program that draws: fetched to LINEB and run there, so no jumps into
; itself. The memory below rt_end to bank 1, the runtime $2400 higher, changed
; as gmhead does; then as a made program starts. Back: gates.inc, gback
GEND   = rt_end+$2400
grun2:  LDA #0
        STA PTR
        STA KLNP2
        STA ARG
        LDA #$1C
        STA PTR+1
        STA KLNP2+1
        LDA #GPAGES
        SEC
        JSR CPAGES
        LDX #GPAGES             ; up, the last page first
gu1:    DEC PTR+1
        LDA PTR+1
        CLC
        ADC #$24
        STA ARG+1
        LDY #0
gu2:    LDA (PTR),Y
        STA (ARG),Y
        INY
        BNE gu2
        DEX
        BNE gu1
        LDA #>RTAB              ; the list, here: the compiler's tables' room
        STA PTR+1
        LDA #$13
        STA KLNP2+1
        LDA #RTABN
        CLC
        JSR CPAGES
        LDA #<GHEAD
        STA PTR
        LDA #>GHEAD
        STA PTR+1
        LDA #$13
        STA ARG+1
gu3:    LDY #0
        LDA (ARG),Y
        TAX
        INC ARG
        BNE gu4
        INC ARG+1
gu4:    AND #$7F
        BNE gu5
        LDA #127
gu5:    CLC
        ADC PTR
        STA PTR
        BCC gu6
        INC PTR+1
gu6:    LDA PTR+1
        CMP #>GEND
        BCS gu8
        TXA
        BEQ gu3
        ASL A                   ; (C: a gate's)
        LDA #$24
        BCC gu7
        LDA #$EA
gu7:    CLC
        ADC (PTR),Y
        STA (PTR),Y
        BNE gu3
gu8:    LDA NMIGO+1             ; RESTORE, while it runs
        CLC
        ADC #$24
        STA NMIGO+$2401
        LDA NMINV
        PHA
        LDA NMINV+1
        PHA
        JSR mkgate+$2400        ; the gates below the ROM
        PLA
        STA GNMI-$1600+1
        PLA
        STA GNMI-$1600
        LDA B7_GRAPHIC
        STA G76-$1600
        INC GON-$1600
        LDX #5
gu9:    LDA ERRJ+$2400,X
        STA ERRJMP,X
        DEX
        BPL gu9
        LDX #CGN-1              ; CHRGOT: it jumps to a gate
guc:    LDA CGCODE+$2400,X
        STA CGOT,X
        DEX
        BPL guc
        LDX #$24                ; the bitmap, its colours
        LDA #$1C
        STA PTR+1
        LDY #0
        STY PTR
gua:    LDA PTR+1
        CMP #$20
        LDA #0
        BCS gub
        LDA B7_FGBG              ; (COLOR's, both)
gub:    STA (PTR),Y
        INY
        BNE gub
        INC PTR+1
        DEX
        BNE gua
        STY GRAPHM
        DEX
        STX B7_GRAPHIC          ; (there is one)
        PLA
        STA PTR+1
        PLA
        STA PTR
        JMP GO+$2400
