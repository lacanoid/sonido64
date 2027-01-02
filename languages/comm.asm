; ===================================================================
; COMMON and PARAMETER (0.29; docs/languages/FORTRAN.md). On the C64 only for a
; program that has one of them: from under the I/O to COML, below COMPLEX's
; part (xneed, incl.asm); on the C128 in the compiler.
; ===================================================================
; COMMON /NAME/ A, B(10), or COMMON A, B (the one without a name). The
; variables of a block are told apart by their place in it, not by their
; names: CITEMS has each one's block, type, address, first dimension, size.
; The first routine that names a block makes its variables; in the others
; the same places must have the same type and size, and get the address.
; What such a variable had of its own (INTEGER A(500), then COMMON A) is
; given back, so nothing may have been compiled with it yet.
h_comm: LDA CP
        CMP CMCP
        BNE hcmlat
        LDA CP+1
        CMP CMCP+1
        BEQ hcm1
hcmlat: JSR cerr
        .byte "COMMON TOO LATE",0
hcm1:   LDX #5                  ; the block's name; none: six 0s
        LDA #0
hcm2:   STA CMN,X
        DEX
        BPL hcm2
        LDA TOK
        CMP #'/'
        BNE hcm5
        JSR next
        LDA TOK
        CMP #T_ID
        BNE hcm4
        LDX #5
hcm3:   LDA NAME,X
        STA CMN,X
        DEX
        BPL hcm3
        JSR next
hcm4:   LDA #'/'
        JSR expect
hcm5:   LDA #<CMBLK             ; the block known?
        STA Z1
        LDA #>CMBLK
        STA Z1+1
        LDX #0
hcm6:   CPX CMNB
        BEQ hcm8
        LDY #5
hcm7:   LDA (Z1),Y
        CMP CMN,Y
        BNE hcm7a
        DEY
        BPL hcm7
        BMI hcm10
hcm7a:  LDA #6
        JSR z1add
        INX
        BNE hcm6
hcm8:   CPX #CMBLKN
        BCC hcm8a
        JMP toomany
hcm8a:  LDY #5
hcm9:   LDA CMN,Y
        STA (Z1),Y
        DEY
        BPL hcm9
        INC CMNB                ; (CMPOS: 0 since the routine began)
hcm10:  STX CMB
hcm11:  LDA TOK                 ; a variable, perhaps with its size
        CMP #T_ID
        BEQ hcm12
        JMP synerr
hcm12:  JSR declname
        JSR citem
        LDA TOK
        CMP #','
        BNE hcm13
        JSR next
        LDA TOK
        CMP #'/'
        BNE hcm11
        BEQ hcm1j
hcm13:  CMP #'/'                ; COMMON /A/ X /B/ Y
        BNE hcm14
hcm1j:  JMP hcm1
hcm14:  RTS
z1add:  CLC
        ADC Z1
        STA Z1
        BCC z1a9
        INC Z1+1
z1a9:   RTS
; citem: the variable at SYM is the next of block CMB
citem:  JSR symkind
        CMP #K_VAR
        BEQ cit1
        CMP #K_ARR
        BEQ cit1
cired:  JMP rederr
cit1:   LDA #<LOCSYM            ; its size: LSZ, by its number
        STA Z1
        LDA #>LOCSYM
        STA Z1+1
        LDX #0
cit2:   LDA Z1
        CMP SYM
        BNE cit2a
        LDA Z1+1
        CMP SYM+1
        BEQ cit3
cit2a:  LDA #10
        JSR z1add
        INX
        INX
        BNE cit2
cit3:   LDA LSZ,X
        STA CMS
        LDA LSZ+1,X
        STA CMS+1
        LDX CMB                 ; its place in the block
        LDA CMPOS,X
        INC CMPOS,X
        STA CMP0
        LDA #<CITEMS-5          ; (from 5 lower: 6-9 are at 6-9 as at SYM)
        STA Z1
        LDA #>CITEMS-5
        STA Z1+1
        LDX #0
cit4:   CPX CMNI
        BEQ cit6
        LDY #5
        LDA (Z1),Y
        CMP CMB
        BNE cit5
        DEC CMP0
        BMI cit8
cit5:   LDA #7
        JSR z1add
        INX
        BNE cit4
cit6:   CPX #CITEMN             ; a new one
        BCC cit7
        JMP toomany
cit7:   INC CMNI
        LDA PMODE
        BEQ cit7c
        JSR OBXC+18             ; (objstay.asm)
        LDA #<CITEMS-5          ; (Z1 again: number CMNI)
        STA Z1
        LDA #>CITEMS-5
        STA Z1+1
        LDX CMNI
cit7b:  DEX
        BEQ cit7c
        LDA #7
        JSR z1add
        BNE cit7b
cit7c:
        LDY #5
        LDA CMB
        STA (Z1),Y
cit7a:  INY                     ; type, address, first dimension
        LDA (SYM),Y
        STA (Z1),Y
        CPY #9
        BNE cit7a
        INY
        LDA CMS
        STA (Z1),Y
        LDA CMS+1
        INY
        STA (Z1),Y
        RTS
cit8:   LDY #6                  ; there: the same type, size?
        LDA (SYM),Y
        CMP (Z1),Y
        BNE citdif
        LDY #9
        LDA (SYM),Y
        CMP (Z1),Y
        BNE citdif
        INY
        LDA CMS
        CMP (Z1),Y
        BNE citdif
        INY
        LDA CMS+1
        CMP (Z1),Y
        BEQ cit9
citdif: JSR cerr
        .byte "COMMON MISMATCH",0
cit9:   LDY #7                  ; its address, when its own is given back
        LDA (Z1),Y
        PHA
        INY
        LDA (Z1),Y
        PHA
        JSR giveup
        LDY #8
        PLA
        STA (SYM),Y
        DEY
        PLA
        STA (SYM),Y
        RTS
; giveup: the room of the variable at SYM (CMS bytes, a 2-D array's column
; table below it too): what this routine has below it moves up
giveup: JSR symaddr
        STA CMA
        STX CMA+1
        CMP CMDP                ; (this routine's? else it is COMMON already)
        TXA
        SBC CMDP+1
        BCC gvu1
        JMP rederr
gvu1:   LDX #0                  ; its column table: TAB2L without it
        LDY NTAB2
        BEQ gvu5
gvu2:   LDA TAB2L,X
        CMP CMA
        BNE gvu4
        LDA TAB2L+1,X
        CMP CMA+1
        BNE gvu4
        LDA TAB2L+2,X
        STA CMT
        LDA TAB2L+3,X
        STA CMT+1
        ASL
        PHA
        LDA #0
        ROL
        TAY
        STA CMT+2
        PLA
        CLC
        ADC CMS
        STA CMS
        TYA
        ADC CMS+1
        STA CMS+1
        DEC NTAB2
        LDA NTAB2
        ASL
        ASL
        TAY
        LDA #4                  ; (the last one in its place)
        STA CMX
gvu3:   LDA TAB2L,Y
        STA TAB2L,X
        INX
        INY
        DEC CMX
        BNE gvu3
        BEQ gvu5
gvu4:   INX
        INX
        INX
        INX
        DEY
        BNE gvu2
gvu5:   LDA #<LOCSYM+7
        STA Z1
        LDA #>LOCSYM+7
        LDX NLOC
        LDY #10
        JSR gvmove
        LDA #<CITEMS+2
        STA Z1
        LDA #>CITEMS+2
        LDX CMNI
        LDY #7
        JSR gvmove
        LDA #<TAB2L
        STA Z1
        LDA #>TAB2L
        LDX NTAB2
        LDY #4
        JSR gvmove
        CLC
        LDA DP
        ADC CMS
        STA DP
        LDA DP+1
        ADC CMS+1
        STA DP+1
        RTS
; X addresses from Z1 (A its high byte), Y bytes apart: those below CMA move
; CMS up
gvmove: STA Z1+1
        STY CMX
        TXA
        BEQ gvm9
gvm1:   LDY #0
        LDA (Z1),Y
        CMP CMA
        INY
        LDA (Z1),Y
        SBC CMA+1
        BCS gvm2
        DEY
        CLC
        LDA (Z1),Y
        ADC CMS
        STA (Z1),Y
        INY
        LDA (Z1),Y
        ADC CMS+1
        STA (Z1),Y
gvm2:   LDA CMX
        JSR z1add
        DEX
        BNE gvm1
gvm9:   RTS


; PARAMETER (W = 40, H = W*2 + 1, PI = 3.14159): names for numbers, in this
; routine. PARS: name, type ($80 a REAL), value. The lexer gives the number
; where the name stands (plook), so they can be used wherever a number can.
h_para: LDA #'('
        JSR expect
hpa1:   LDA TOK
        CMP #T_ID
        BEQ hpa2
        JMP synerr
hpa2:   LDA NPAR
        CMP #PARN
        BCC hpa3
        JMP toomany
hpa3:   JSR paradr
        LDY #5
hpa4:   LDA NAME,Y
        STA (LXT),Y
        DEY
        BPL hpa4
        LDA #1                  ; its type; 1: nothing says it
        STA CMB
        JSR findloc
        BCC hpa5
        JSR symkind
        CMP #K_VAR
        BEQ hpa4a
        JMP rederr
hpa4a:
.ifdef FREAL
        JSR symtyp
        STA CMB
        JMP hpa5a
hpa5:   JSR ntype               ; (IMPLICIT REAL (A-H))
        BEQ hpa5a
        STA CMB
hpa5a:
.else
hpa5:
.endif
        JSR next
        LDA #'='
        JSR expect
        JSR pexpr               ; A its type, the value in CMV
.ifdef FREAL
        TAX
        BEQ hpa6
        LDA CMB                 ; a REAL for a name that is INTEGER
        BNE hpa8
        JMP tyerr
hpa6:   BIT CMB                 ; a whole number for a REAL one
        BPL hpa7
        LDA #0
        STA CNEG
        LDA CMV
        LDX CMV+1
        BPL hpa6a
        INC CNEG
        JSR rt_neg
hpa6a:  JSR cint1
        JSR rcmv
        LDA #$80
        .byte $2C
hpa7:   LDA #0
        .byte $2C
hpa8:   LDA #$80
.endif
        PHA
        JSR paradr
        PLA
        LDY #6
        STA (LXT),Y
        LDX #0
hpa9:   INY
        LDA CMV,X
        STA (LXT),Y
        INX
        CPX #5
        BNE hpa9
        INC NPAR
        LDA TOK
        CMP #','
        BNE hpa10
        JSR next
        JMP hpa1
hpa10:  JMP rparen
; LXT: the place of the next one
paradr: JSR parbeg
        BEQ pad9
pad1:   JSR lxtadd
        DEX
        BNE pad1
pad9:   RTS
lxtadd: CLC
        LDA LXT
        ADC #12
        STA LXT
        BCC pad9
        INC LXT+1
        RTS
parbeg: LDA #<PARS
        STA LXT
        LDA #>PARS
        STA LXT+1
        LDX NPAR
        RTS
; the value: a REAL with its sign, or whole numbers with + - * /
pexpr:  LDA #0
        STA CMV
        STA CMV+1
pex2:   LDA TOK                 ; (the first sign, or the one between)
        STA CMX
        CMP #'+'
        BEQ pex3
        CMP #'-'
        BNE pex4
pex3:   JSR next
pex4:
.ifdef FREAL
        LDA TOK
        CMP #T_REAL
        BNE pex5
        LDA CMV
        ORA CMV+1
        BEQ pex4b
        JMP synerr
pex4b:
        LDA CMX
        CMP #'-'
        BNE pex4a
        LDA RCON+1
        EOR #$80
        STA RCON+1
pex4a:  JSR rcmv
        JSR next
        LDA #$80
        RTS
.endif
pex5:   JSR pnum                ; a product
        STA CMS
        STX CMS+1
pex6:   LDA TOK
        CMP #'*'
        BEQ pex7
        CMP #'/'
        BNE pex9
pex7:   PHA
        JSR next
        JSR pnum
        STA ARG
        STX ARG+1
        PLA
        CMP #'*'
        BNE pex8
        LDA CMS
        LDX CMS+1
        JSR rt_mul
        JMP pex8a
pex8:   LDA ARG
        ORA ARG+1
        BEQ pexsyn
        LDA CMS
        LDX CMS+1
        JSR rt_div              ; (A/X by ARG)
pex8a:  STA CMS
        STX CMS+1
        JMP pex6
pex9:   LDA CMS                 ; to the sum
        LDX CMS+1
        LDY CMX
        CPY #'-'
        BNE pex10
        JSR rt_neg
pex10:  CLC
        ADC CMV
        STA CMV
        TXA
        ADC CMV+1
        STA CMV+1
        LDA TOK
        CMP #'+'
        BEQ pex11
        CMP #'-'
        BEQ pex11
        LDA #0
        RTS
pex11:  JMP pex2
pexsyn: JMP synerr
pnum:   LDA TOK
        CMP #T_NUM
        BNE pexsyn
        LDA TOKV
        PHA
        LDA TOKV+1
        PHA
        JSR next
        PLA
        TAX
        PLA
        RTS
.ifdef FREAL
rcmv:   LDX #4
rcm1:   LDA RCON,X
        STA CMV,X
        DEX
        BPL rcm1
        RTS
.endif
; the name just read: one of them? Then the number
plook:  JSR parbeg
plk1:   LDY #5
plk2:   LDA (LXT),Y
        CMP NAME,Y
        BNE plk4
        DEY
        BPL plk2
        LDY #6
.ifdef FREAL
        LDA (LXT),Y
        BEQ plk3
        LDX #0
plk2a:  INY
        LDA (LXT),Y
        STA RCON,X
        INX
        CPX #5
        BNE plk2a
        LDA #T_REAL
        JMP pfound
.endif
plk3:   INY
        LDA (LXT),Y
        STA TOKV
        INY
        LDA (LXT),Y
        STA TOKV+1
        ASL                     ; (below 0: e_prim and DATA want to know)
        LDA #0
        ROL
        STA PNEG
        LDA #T_NUM
        JMP pfound
plk4:   JSR lxtadd
        DEX
        BNE plk1
        RTS
CMEND:
CMBLKN = 8
CITEMN = 48
PARN   = 16
