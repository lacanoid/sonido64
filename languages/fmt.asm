; FORMAT's runtime (0.27), FORTRAN's only: put into rt.asm before rt_nl by
; build.py. The compiler's part: fmtsel, fnext, fmitem in comp.asm
; rt_fmi: A/X in Y columns (0: as many as it needs)
rt_fmi: STY FMVW
        LDY #0
        STY FMVS
        CPX #$80
        BCC fmi1r
        DEC FMVS
        JSR rt_neg
fmi1r:  STA M0
        STX M1
        LDY #0                  ; its digits: 5 - Y
fmi2r:  LDA M0
        CMP p10lo,Y
        LDA M1
        SBC p10hi,Y
        BCS fmi3r
        INY
        CPY #4
        BNE fmi2r
fmi3r:  STY M5
        LDA #5
        SEC
        SBC M5
        JSR rt_fpd
        BCS fmi9r
        LDA M0
        LDX M1
        JMP rt_pru
fmi9r:  RTS
; rt_fpd: spaces before A characters (and the sign FMVS, printed), C clear;
; too many: the field full of *, C set
rt_fpd: BIT FMVS
        BPL fpd1
        CLC
        ADC #1
fpd1:   STA M4
        LDA FMVW
        BEQ fpd4
        SEC
        SBC M4
        BCC fpd6
        TAX
        BEQ fpd4
        LDA #32
fpd3:   JSR fpch
        BNE fpd3
fpd4:   BIT FMVS
        BPL fpd5
        LDA #45
        JSR CHROUT
fpd5:   CLC
        RTS
fpd6:   LDX FMVW
        LDA #42
fpd7:   JSR fpch
        BNE fpd7
        SEC
        RTS
fpch:   STX M6                  ; A printed, X less one
        PHA
        JSR CHROUT
        PLA
        LDX M6
        DEX
        RTS
.ifdef FREAL
; rt_fmf: FAC in A columns, X decimals
rt_fmf: STA FMVW
        STX FMVD
        LDA #0
        STA FMVK
        STA FMVS
        LDA FACSGN
        STA FMVG
        LDA #0
        STA FACSGN
        LDA #<fmbig             ; 999999999 and more: stars
        LDY #>fmbig
        JSR FCOMP
        CMP #1
        BEQ fmst
fmf1:   LDA FMVK                 ; x 10 for each decimal, up to nine digits
        CMP FMVD
        BEQ fmf2
        LDA #<fmlim
        LDY #>fmlim
        JSR FCOMP
        CMP #1
        BEQ fmf2
        JSR MUL10
        INC FMVK
        BNE fmf1
fmst:   LDA FMVW
        BNE fmst1
        LDA #1
        STA FMVW
fmst1:  JMP fpd6
fmf2:   JSR fmdig
        SEC                     ; the digits before the point
        SBC FMVK
        STA FMVI
        TAX
        BEQ fmf3
        BPL fmf4
fmf3:   LDX #1
fmf4:   TXA
        SEC                     ; (the point)
        ADC FMVD
        JSR fmfit
        BCS fmf9
        LDA FMVI
        BEQ fmf5
        BMI fmf5
        STA FMVC
        JSR fmout
        JMP fmf6
fmf5:   JSR fmzer
fmf6:   LDA #'.'
        JSR CHROUT
        LDA FMVI                 ; .00 before the first digit
        BPL fmf8
fmf7:   LDA #'0'
        JSR CHROUT
        INC FMVI
        BNE fmf7
fmf8:   LDA FMVN                 ; what is left of them, zeros to the end
        SEC
        SBC FMVP
        STA FMVC
        JSR fmout
        LDA FMVD
        SEC
        SBC FMVK
        STA FMVC
fmout0: LDA FMVC
        BEQ fmf9
        LDA #'0'
        JSR CHROUT
        DEC FMVC
        BNE fmout0
fmf9:   RTS
; fmdig: FAC rounded: its digits from FBUFFR+1, how many: A, FMVN; the sign
; only when it is not 0
fmdig:  JSR FADDH
        JSR INT
        JSR FOUT
        LDX #0
fmd1:   INX
        LDA FBUFFR,X
        BNE fmd1
        DEX
        STX FMVN
        LDX #0
        STX FMVP
        LDA FBUFFR+1
        CMP #'0'
        BEQ fmd2
        LDA FMVG
        STA FMVS
fmd2:   LDA FMVN
        RTS
; fmfit: A characters and the sign: rt_fpd; one too many: without the 0
; before the point (FMVZ)
fmfit:  STA M5
        LDX #1
        STX FMVZ
        LDX FMVI
        BEQ fmt1
        BPL fmt3
fmt1:   LDA M5
        BIT FMVS
        BPL fmt2
        CLC
        ADC #1
fmt2:   SEC
        SBC #1
        CMP FMVW
        BNE fmt3
        DEC FMVZ
        DEC M5
fmt3:   LDA M5
        JMP rt_fpd
fmzer:  LDA FMVZ
        BEQ fmo9
        LDA #'0'
        JMP CHROUT
; fmout: FMVC digits more (0 where there are none)
fmout:  LDA FMVC
        BEQ fmo9
        DEC FMVC
        LDX FMVP
        INC FMVP
        LDA #'0'
        CPX FMVN
        BCS fmo1
        LDA FBUFFR+1,X
fmo1:   JSR CHROUT
        JMP fmout
fmo9:   RTS
; rt_fme: FAC as 0.123E+04 in A columns, X decimals (1 to 9)
rt_fme: STA FMVW
        CPX #10
        BCC fme0
        LDX #9
fme0:   TXA
        BNE fme1
        LDX #1
fme1:   STX FMVD
        STX FMVC
        LDA #0
        STA FMVS
        STA FMVX
        STA FMVI
        LDA FACSGN
        STA FMVG
        LDA #0
        STA FACSGN
        LDA FACEXP
        BEQ fme4
fme2:   LDA #<FONE              ; between .1 and 1
        LDY #>FONE
        JSR FCOMP
        CMP #$FF
        BEQ fme3
        JSR DIV10
        INC FMVX
        JMP fme2
fme3:   LDA #<fmtenth
        LDY #>fmtenth
        JSR FCOMP
        CMP #$FF
        BNE fme4
        JSR MUL10
        DEC FMVX
        JMP fme3
fme4:   JSR MUL10
        DEC FMVC
        BNE fme4
        JSR fmdig
        LDA FMVD
        CMP FMVN
        BCS fme5
        INC FMVX                 ; (.9996 to three: 1.00)
fme5:   LDA FMVD
        CLC
        ADC #6
        JSR fmfit
        BCS fmo9
        JSR fmzer
        LDA #'.'
        JSR CHROUT
        LDA FMVD
        STA FMVC
        JSR fmout
        LDA #'E'
        JSR CHROUT
        LDA FMVX
        BPL fme6
        LDA #'-'
        JSR CHROUT
        SEC
        LDA #0
        SBC FMVX
        JMP fme7
fme6:   PHA
        LDA #'+'
        JSR CHROUT
        PLA
fme7:   LDX #'0'
        SEC
fme8:   SBC #10
        BCC fme9
        INX
        BNE fme8
fme9:   ADC #'0'+10
        PHA
        TXA
        JSR CHROUT
        PLA
        JMP CHROUT
fmbig:  .byte $9E,$6E,$6B,$27,$FC   ; 999999999
fmlim:  .byte $9B,$3E,$BC,$1F,$E0   ; 99999999
fmtenth: .byte $7D,$4C,$CC,$CC,$CD
.endif
FMVW:  .res 1                ; (FORMAT) the field's width, decimals, sign
FMVD:  .res 1
FMVS:  .res 1
FMVG:  .res 1
FMVK:  .res 1                ;  decimals there are digits for
FMVI:  .res 1                ;  digits before the point
FMVN:  .res 1                ;  digits, printed so far, to print
FMVP:  .res 1
FMVC:  .res 1
FMVZ:  .res 1                ;  1: a 0 before the point
FMVX:  .res 1                ;  the exponent
