; ===================================================================
; FORTRAN.LIB, 1, behind objmake.asm: what it leaves beside the compiler's
; tables (OBXC) for the time that a program in parts is compiled
; (docs/languages/PARTS.md)
; ===================================================================
        JMP obskip              ; (obj.asm, incl.asm, comm.asm call these)
        JMP obpin
        JMP obbase2
        JMP obtail2
        JMP obroom
        JMP cms1
        JMP obcit
; COMPILING BAT.FOR...
cms1:   LDA OBP2                ; a part: once, its name
        BNE cms9
        JSR rt_prs
        .byte "COMPILING ",0
        LDX #0
cms2:   LDA INNAME,X
        STX CY
        JSR CHROUT
        LDX CY
        INX
        CPX INNLEN
        BNE cms2
        JSR rt_prs
        .byte "...",0
cms9:   RTS
; the parts' includes: text (C clear), or a part of the program, done already
obskip: LDA PMODE
        CMP #2
        BCC obk9
        LDA INPART
        BNE obk8
        LDX OBNP
        BEQ obk8
        LDY #0
obk1:   LDA OBLPS,Y
        CMP LP
        BNE obk2
        LDA OBLPS+1,Y
        CMP LP+1
        BEQ obk7
obk2:   INY
        INY
        DEX
        BNE obk1
obk8:   CLC
        RTS
obk9:   LSR                     ; (a part's: what it includes is noted)
        BCC obk8
        JSR SEG1+3
        CLC
obk7:   RTS
; before the first line (pinit): a part's start; what the parts need of the runtime
obpin:  LDX PMODE
        BEQ obp9
        DEX
        BNE obp2
        INC INPART
        LDA OPST
        STA INPST
        LDA OPST+1
        STA INPST+1
        LDA OPND
        STA INTOP
        STA INPNX
        STA INEND
        LDA OPND+1
        STA INTOP+1
        STA INPNX+1
        STA INEND+1
obp9:   RTS
obp2:
.ifdef FREAL
        LDA OBFL
        LSR
        BCC obp3
        JSR rneed
obp3:   LDA OBFL
        AND #$40
        BEQ obp9
        JMP cneed
.else
        RTS
.endif
; the header is written: where the code and the variables go
obbase2: LDX PMODE
        BEQ obb9
        LDA #0
        STA DP
        DEX
        BNE obb2
        STA CP
        STA OBJ+9               ; (the code that runs first, cdata: none yet)
        LDA OPB
        STA CP+1
        LDA #1
        STA MAINSET
.ifdef FBANK1
        LDA INPST
        STA LP
        LDA INPST+1
        STA LP+1
.endif
        SEC                     ; the variables a page lower the second time
        LDA #PVH+PBH
        SBC OPB
        STA DP+1
        RTS
obb2:   LDA OBTOP
        STA DP+1
obb9:   RTS
; the end of the code that runs first (cdata): on to the program at DSZ. A
; part's comes back; the main file's calls the parts' (the linker fills them in)
obtail2: LDX PMODE
        BEQ obt2
        DEX
        BNE obt1
        LDA #$60
        JMP eb
obt1:   LDA CP
        STA OBSTB
        LDA CP+1
        STA OBSTB+1
        LDA OBNP
        ASL
        ADC OBNP
        STA ESY
obt1a:  LDA #$EA
        JSR eb
        DEC ESY
        BNE obt1a
obt2:   LDA DSZ
        LDX DSZ+1
        JMP ejmp
; the code of a part below the map of its first pass
obroom: LDA PMODE
        LSR
        LDA CP+1
        BCS obr1
        CMP #OBXH-1             ; (the main file: below all this)
        BCC obb9
obr2:   JMP oom
.ifdef FREAL
obr1:   ADC #0                  ; (C set: a page kept free)
        CMP OBLIM
.else
obr1:   CMP #BMAPH-1
.endif
        BCC obb9
        BCS obr2
; obcit: (a program in parts, obj.asm) a block's new variable: its place is in
; the block, the same in every file. A part: block CMB from its page; the main
; file: the block of that name among the parts'; none has it: as it is
obcit:  LDX CMB
        LDA PMODE
        LSR
        BCS obc4
        LDX #0
        LDY #0
obc1:   CPX GCN
        BEQ obb9                ; (RTS)
        STX CMG
        LDX #0
        STX CMA
obc2:   LDA GCB,Y
        EOR CMN,X
        ORA CMA
        STA CMA
        INY
        INX
        CPX #6
        BNE obc2
        INY
        INY
        INY
        LDX CMG
        LDA CMA
        BEQ obc5
        INX
        BNE obc1
obc4:   CPX #OBCM
        BCC obc5
        JMP toomany
obc5:   STX CMG
        LDA CMS
        PHA
        LDA CMS+1
        PHA
        LDA #0
        STA CMT+1
        STA CMT+2
        JSR giveup              ; (CMS: with a 2-D array's column table)
        LDX CMG
        SEC
        LDA CBPL,X
        SBC CMS
        STA CBPL,X
        LDA CBPH,X
        SBC CMS+1
        STA CBPH,X
        LDY #7                  ; the variable above its table
        LDA CMT+1
        ASL
        CLC
        ADC CBPL,X
        STA (SYM),Y
        INY
        LDA CMT+2
        ADC CBPH,X
        STA (SYM),Y
        LDA CMT+1
        BEQ obc7
        LDA NTAB2
        ASL
        ASL
        TAX
        INC NTAB2
        LDA (SYM),Y
        STA TAB2L+1,X
        DEY
        LDA (SYM),Y
        STA TAB2L,X
        LDA CMT
        STA TAB2L+2,X
        LDA CMT+1
        STA TAB2L+3,X
obc7:   PLA
        STA CMS+1
        PLA
        STA CMS
        LDX CMG                 ; the sum: types, dimensions, sizes
        LDA CHS,X
        ASL
        LDY #6
        ADC (SYM),Y
        ADC CMS
        LDY #9
        ADC (SYM),Y
        ADC CMS+1
        STA CHS,X
        RTS
