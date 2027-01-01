; ===================================================================
; COMPLEX for RUN64 FORTRAN (docs/languages/FORTRAN.md; the C64's build only, FREAL).
; Three parts, in the RAM under the I/O ($D000) while FORTRAN is there
; (boot), each brought to its place when it is wanted (ioget, comp.asm):
; the compiler's part, below its tables; and cx_..., what a
; program with COMPLEX needs while it runs, at the start of its code. Behind
; them comm.asm's part and the editor's DIR and modes. HELP's text and the
; editor's NAMES lie at the top of the programs' room (HLPAT): a program that
; needs that place has it, and they say so then (sumck).
;
; A COMPLEX is two REALs, 10 bytes. The value while it is worked out is in
; CXA, an operand in memory at A/Y, as with a REAL's FAC. ETYP $C0.
; ===================================================================
payio:
        .org HLPAT
hlp1:   LDA #4                  ; a character: 6 bits (build.py, pack6)
        STA hlpc
hlp2:   ASL hlpb
        BNE hlp4
hlp3:   LDA hlpt                ; (the next byte, a 1 behind it: C is set)
        INC hlp3+1
        BNE hlp3a
        INC hlp3+2
hlp3a:  ROL
        STA hlpb
hlp4:   ROL hlpc
        BCC hlp2
        LDA hlpc
        CMP #62                 ; the end
        BEQ hlp9
        CMP #60                 ; a RETURN
        BNE hlp5
        LDA #13-32
hlp5:   CLC
        ADC #32
        JSR CHROUT
        JMP hlp1
hlp9:   LDA #$80                ; (as it was: its sum, and the next time)
        STA hlpb
        LDA #0
        STA hlpc
        LDA #<hlpt
        STA hlp3+1
        LDA #>hlpt
        STA hlp3+2
        JSR keyhelp
        JMP cmdok
hlpb:   .byte $80
hlpc:   .byte 0
hlpt:
;@PACK
        .byte "EDIT: 10 TEXT (A LINE)  10 (DELETES IT)",13
        .byte "CMDS: LIST [A-B] RUN NEW RENUM DIR [*]",13
        .byte "      LOAD",34,"F",34," SAVE[",34,"F",34,"] (.FOR) MAKE",34,"F",34,13
        .byte "      RUN",34,"P",34," (A PROGRAM) DRIVE N  EXIT",13
        .byte "      NAMES AUTO ZEROS NUMBERS  CTRL+G",13
        .byte "FUNCS: ABS MOD MIN MAX PEEK RND KEY JOY",13
        .byte "  ITIME() FRE() STATUS() IDOS() IREG(N)",13
        .byte "  ICLOCK(N) SCREEN(X,Y) SCOLOR MOUSE(N)",13
        .byte "  POS() ROW() GETKEY() BORDER() PAPER()",13
        .byte "REAL: SQRT EXP LOG SIN COS TAN ATAN2",13
        .byte "COMPLEX: CMPLX REAL AIMAG CONJG ABS ..",13
        .byte "CALL: CLS COLOR(B,S) INK(C) POKE(A,V)",13
        .byte "  LOCATE(R,C) PLOT(X,Y,CH,C) WAIT(T)",13
        .byte "  SOUND(HZ,T) NOTE(HZ) QUIET VOLUME(V)",13
        .byte "  VOICE(N) WAVE(W) REVERS SYS(AD,A,X,Y)",13
        .byte "  CLOCK(H,M,S) DOS('CMD')",13
        .byte "  TEXT(X,Y,'HI',C) PLOTS(X,Y,A,N,C)",13
        .byte "DATA A /1,2/ INTEGER B(9) INCLUDE 'F'",13
        .byte "OPEN (2, FILE='F', STATUS='NEW')",13
        .byte "  WRITE (2,*) X  READ (2,*) X  CLOSE(2)",13
        .byte "COMMON /N/ A,B  PARAMETER (W=40)",13
;@END
HLPEND:
; NAMES, LIST NAME, CTRL + G (editor.asm): there too
EDPART1
ED1END:
IOOV   = $D000
payhl  = payio+HLPEND-HLPAT
payov  = payio+ED1END-HLPAT

; ===================================================================
; the compiler's part, from COVL up to its tables
; ===================================================================
        .org COVL
; tocx: the value just worked out as a COMPLEX
tocx:   BIT ETYP
        BVS ctp9
        JSR toreal
        LDA #<cx_f2c
        LDX #>cx_f2c
ccall:  JSR ejsr                ; (a call that leaves a COMPLEX)
ctype:  LDA #L_NONE
        STA LKIND
        LDA #$C0
        STA ETYP
ctp9:   RTS
; cbin: rbin's operation (ROP), one of the two a COMPLEX
cbin:   LDA ROP
        CMP #O_EQ+2             ; + - * .EQ. .NE.
        BCC cbi1
        CMP #O_DIV
        BEQ cbi1
        CMP #O_POW
        BEQ cbi1
        JMP tyerr
cbi1:   JSR cdrop
        LDA ROP
        CMP #O_POW
        BNE cbi2
        LDA ETYP
        BNE cbi2
        JSR eseq                ; Z**N: multiplied
        .byte 4,$85,ARG,$86,ARG+1
        JSR copl
        LDA #<cx_powi
        LDX #>cx_powi
        JMP ccall
cbi2:   JSR tocx
        JSR copl
        LDX ROP
        LDA cbmask,X
        BEQ cbi3
        PHA                     ; a comparison: LDX # which
        LDA #$A2
        JSR eb
        PLA
        JSR eb
        LDA #<cx_cmp
        LDX #>cx_cmp
        JSR ejsr
        JMP knone
cbi3:   TXA
        ASL
        TAY
        LDA cbops,Y
        LDX cbops+1,Y
        JMP ccall
cbmask: .byte 0,0,0,2,5,0,0,0,0,0,0
cbops:  .word cx_add,cx_sub,cx_mul,0,0,0,0,0,0,cx_div,cx_pow
; cdrop: the left one's place free again, when it was a new one
cdrop:  LDA LTY
        AND #$BF
        CMP #$80
        BNE cdr9
        DEC RTD
cdr9:   RTS
; copl: A/Y the left one, made COMPLEX when it is not
copl:   LDA LTY
        BMI cop1
        LDA #<cx_il
        LDX #>cx_il
        JMP ejsr
cop1:   JSR opl
        BIT LTY
        BVS cdr9
        LDA #<cx_lr
        LDX #>cx_lr
        JMP ejsr
; cpair: (A, B), CMPLX(A, B): the first is read, TOK the comma
cpair:  JSR toreal
        JSR bcomma
        JSR toreal
        JSR cdrop
        JSR opl
        LDA #<cx_mk
        LDX #>cx_mk
        JMP ccall
; cfind: a function of ours? (rfuntab does not have it)
cfind:  LDA #<cfuntab
        STA Z0
        LDA #>cfuntab
        STA Z0+1
        JSR lookup
        BCS cfi1
        JMP ec_usr
cfi1:   LDA ARGCTX
        PHA
        LDY #0
        STY ARGCTX
cfi2:   LDA (Z0),Y
        PHA
        INY
        CPY #3
        BNE cfi2
        JSR next
        JSR next
        JSR e_or
        PLA
        STA RFA+1
        PLA
        STA RFA
        PLA
        BNE cfi4
        LDA TOK                 ; CMPLX
        CMP #','
        BNE cfi3
        JSR cpair
        JMP cfi9
cfi3:   JSR tocx
        JMP cfi9
cfi4:   LSR                     ; 1: a COMPLEX, 2: a REAL result
        PHP
        JSR tocx
        LDA RFA
        LDX RFA+1
        JSR ccall
        PLP
        BCS cfi9
        JSR rres
cfi9:   PLA
        STA ARGCTX
        JMP rparen
cfuntab: .byte "CMPLX",0,0,0,0
        .byte "CONJG",0,1
        .word cx_conj
        .byte "AIMAG",0,2
        .word cx_im
        .byte "CABS",0,2
        .word cx_abs
        .byte "CSQRT",0,1
        .word cx_sqrt
        .byte "CEXP",0,1
        .word cx_exp
        .byte "CLOG",0,1
        .word cx_log
        .byte "CSIN",0,1
        .word cx_sin
        .byte "CCOS",0,1
        .word cx_cos
        .byte 0
; cgen: SQRT(Z) ...: a REAL's function (RFA) of a COMPLEX (called by rit4)
cgen:   PLA
        PLA
        LDX #cgtabn-4
cge1:   LDA cgtab,X
        CMP RFA
        BNE cge2
        LDA cgtab+1,X
        CMP RFA+1
        BEQ cge3
cge2:   DEX
        DEX
        DEX
        DEX
        BPL cge1
        JMP tyerr
cge3:   LDA cgtab+2,X
        PHA
        LDA cgtab+3,X
        TAX
        PLA
        JSR ccall
        JMP rit7
cgtab:  .word SQR,cx_sqrt,EXP,cx_exp,LOG,cx_log,SIN,cx_sin,COS,cx_cos
cgtabn = 20
; cdat: DATA's (1.5, -2)
cdat:   LDA DNEG
        BNE cda8
        LDA #'('
        JSR expect
        JSR cda1
        JSR next
        JSR comma
        JSR cda1
        JSR next
        LDA TOK
        CMP #')'
        BNE cda8
        LDA #10
        RTS
cda8:   JMP synerr
cda1:   LDA #0
        STA DNEG
        LDA TOK
        CMP #'-'
        BNE cda2
        INC DNEG
        JSR next
cda2:   JMP rdat
COVEND:
IORT   = IOOV+COVEND-COVL
payrt  = payov+COVEND-COVL

; ===================================================================
; what a program with COMPLEX needs, at the start of its code (OBJ+10)
; ===================================================================
CXR    = rt_end+10
        .org CXR
; cxrun: the steps behind the call: an operation, for the first ones its
; operand (counted from CXV); 0 ends them
C_LD   = 2
C_ST   = 4
C_ADD  = 6
C_SUB  = 8                      ; the operand - FAC
C_MUL  = 10
C_DIV  = 12                     ; the operand / FAC
C_MAX  = 14
C_AT2  = 16                     ; the angle of (FAC, the operand)
C_NEG  = 18
C_ABS  = 20
C_SQR  = 22
C_EXP  = 24
C_LOG  = 26
C_SIN  = 28
C_COS  = 30
cxrun:  PLA
        STA cxf1+1
        PLA
        STA cxf1+2
cxr1:   JSR cxf
        BEQ cxr9
        TAY
        LDA cxops-2,Y
        STA cxj+1
        LDA cxops-1,Y
        STA cxj+2
        CPY #C_NEG
        BCS cxj
        JSR cxf
        CLC
        ADC #<CXV
        TAX
        LDA #>CXV
        ADC #0
        TAY
        TXA
cxj:    JSR cxrun
        JMP cxr1
cxr9:   LDA cxf1+2
        PHA
        LDA cxf1+1
        PHA
        RTS
cxf:    INC cxf1+1
        BNE cxf1
        INC cxf1+2
cxf1:   LDA CXV
        RTS
cxops:  .word MOVFM,MOVMF,FADD,FSUB,FMULT,FDIV,rl_max,rl_atan2
        .word NEGOP,ABS,SQR,EXP,LOG,SIN,COS

; the one at A/X, A/Y to CXA (cxb: to CXB)
cx_ldx: PHA
        TXA
        TAY
        PLA
cx_ld:  LDX #CA+9
cxget:  STA PTR
        STY PTR+1
        LDY #9
cxg1:   LDA (PTR),Y
        STA CXV,X
        DEX
        DEY
        BPL cxg1
        RTS
cxb:    LDX #CB+9
        BNE cxget
; CXA to X/Y
cx_st:  STX PTR
        STY PTR+1
        LDY #9
cxs1:   LDA CXV+CA,Y
        STA (PTR),Y
        DEY
        BPL cxs1
        RTS
; AX = ARG + (AX-1)*10
cx_ea:  STX M1
        ASL
        ROL M1                  ; (2*AX - 1, then a REAL's)
        SEC
        SBC #1
        LDX M1
        BCS cxe1
        DEX
cxe1:   JMP rl_ea
; FAC to CXA
cx_f2c: LDX #<CXV+CA
        LDY #>CXV+CA
        JSR MOVMF
        LDA #0
        LDX #4
cxz1:   STA CXV+CA+5,X
        DEX
        BPL cxz1
        RTS
; the left one a REAL, at A/Y, or an integer, pushed: a COMPLEX, at A/Y
cx_lr:  JSR MOVFM
        JMP cxl1
cx_il:  PLA
        STA cxj+1
        PLA
        STA cxj+2
        PLA
        TAX
        PLA
        TAY
        LDA cxj+2
        PHA
        LDA cxj+1
        PHA
        TXA
        JSR GIVAYF
cxl1:   LDX #<CXV+CB
        LDY #>CXV+CB
        JSR MOVMF
        LDA #0
        LDX #4
cxl2:   STA CXV+CB+5,X
        DEX
        BPL cxl2
        LDA #<CXV+CB
        LDY #>CXV+CB
        RTS
; (the REAL at A/Y, FAC) to CXA
cx_mk:  PHA
        TYA
        PHA
        LDX #<CXV+CA+5
        LDY #>CXV+CA+5
        JSR MOVMF
        PLA
        TAY
        PLA
        JSR MOVFM
        LDX #<CXV+CA
        LDY #>CXV+CA
        JMP MOVMF
; its parts
cx_re:  JSR cxrun
        .byte C_LD,CA,0
        RTS
cx_im:  JSR cxrun
        .byte C_LD,CA+5,0
        RTS
cx_neg: JSR cxrun
        .byte C_LD,CA,C_NEG,C_ST,CA,0
cx_conj: JSR cxrun
        .byte C_LD,CA+5,C_NEG,C_ST,CA+5,0
        RTS
cx_add: JSR cxb
        JSR cxrun
        .byte C_LD,CB,C_ADD,CA,C_ST,CA,C_LD,CB+5,C_ADD,CA+5,C_ST,CA+5,0
        RTS
cx_sub: JSR cxb
        JSR cxrun
        .byte C_LD,CA,C_SUB,CB,C_ST,CA,C_LD,CA+5,C_SUB,CB+5,C_ST,CA+5,0
        RTS
cx_mul: JSR cxb
cxm1:   JSR cxrun
        .byte C_LD,CB+5,C_MUL,CA+5,C_ST,CT,C_LD,CB,C_MUL,CA+5,C_ST,CT+5
        .byte C_LD,CB+5,C_MUL,CA,C_ADD,CT+5,C_ST,CA+5
        .byte C_LD,CB,C_MUL,CA,C_ST,CT+5,C_LD,CT,C_SUB,CT+5,C_ST,CA,0
        RTS
; the one at A/Y divided by CXA: both by CXA's greater part first
cx_div: JSR cxb
        JSR cxmax
        JSR cxrun
        .byte C_LD,CU,C_DIV,CA,C_ST,CA,C_LD,CU,C_DIV,CA+5,C_ST,CA+5
        .byte C_LD,CU,C_DIV,CB,C_ST,CB,C_LD,CU,C_DIV,CB+5,C_ST,CB+5
        .byte C_LD,CA,C_MUL,CA,C_ST,CT,C_LD,CA+5,C_MUL,CA+5,C_ADD,CT,C_ST,CU,0
        JSR cx_conj
        JSR cxm1
        JSR cxrun
        .byte C_LD,CU,C_DIV,CA,C_ST,CA,C_LD,CU,C_DIV,CA+5,C_ST,CA+5,0
        RTS
cxmax:  JSR cxrun
        .byte C_LD,CA,C_ABS,C_ST,CU,C_LD,CA+5,C_ABS,C_MAX,CU,C_ST,CU,0
        RTS
; its size, to FAC
cx_abs: JSR cxmax
        LDA FACEXP
        BEQ cxa9
        JSR cxrun
        .byte C_LD,CU,C_DIV,CA,C_ST,CT,C_MUL,CT,C_ST,CT
        .byte C_LD,CU,C_DIV,CA+5,C_ST,CT+5,C_MUL,CT+5,C_ADD,CT
        .byte C_SQR,C_MUL,CU,0
cxa9:   RTS
; the same as the one at A/Y? (X: 2 .EQ., 5 .NE.): 1 or 0
cx_cmp: STX rlv_s
        JSR cxb
        JSR cxrun
        .byte C_LD,CB,C_SUB,CA,C_ST,CT,C_LD,CB+5,C_SUB,CA+5,0
        LDX #2
        LDA FACEXP
        ORA CXV+CT
        BEQ cxc1
        DEX
cxc1:   TXA
        AND rlv_s
        BEQ cxc2
        LDA #1
cxc2:   LDX #0
        RTS
; the one at A/Y ** ARG, an integer
cx_powi: LDX #CP0+9
        JSR cxget
        LDA ARG+1
        STA rlv_s
        BPL cxp1
        LDA ARG
        LDX ARG+1
        JSR rt_neg
        STA ARG
        STX ARG+1
cxp1:   LDA #<CXV               ; (1, 0)
        LDY #>CXV
        JSR cx_ld
        LDA ARG
        ORA ARG+1
        BEQ cxa9
        LDX #16
cxp2:   DEX
        ASL ARG
        ROL ARG+1
        BCC cxp2
        STX rlv_n
        LDA #<CXV+CP0
        LDY #>CXV+CP0
        JSR cx_ld
cxp3:   DEC rlv_n
        BMI cxp5
        LDA #<CXV+CA
        LDY #>CXV+CA
        JSR cx_mul
        ASL ARG
        ROL ARG+1
        BCC cxp3
        JSR cxmp
        JMP cxp3
cxp5:   BIT rlv_s
        BPL cxa9
        LDA #<CXV
        LDY #>CXV
        JMP cx_div
cxp9:   RTS
cxmp:   LDA #<CXV+CP0
        LDY #>CXV+CP0
        JMP cx_mul
; the one at A/Y ** CXA
cx_pow: PHA
        TYA
        PHA
        LDX #<CXV+CP0
        LDY #>CXV+CP0
        JSR cx_st
        PLA
        TAY
        PLA
        JSR cx_ld
        LDA CXV+CA
        ORA CXV+CA+5
        BEQ cxp9                ; (0)
        JSR cx_log
        JSR cxmp
cx_exp: JSR cxrun
        .byte C_LD,CA,C_EXP,C_ST,CT,C_LD,CA+5,C_COS,C_MUL,CT,C_ST,CA
        .byte C_LD,CA+5,C_SIN,C_MUL,CT,C_ST,CA+5,0
        RTS
cx_log: JSR cx_abs
        JSR cxrun
        .byte C_LOG,C_ST,CT,C_LD,CA,C_AT2,CA+5,C_ST,CA+5,C_LD,CT,C_ST,CA,0
        RTS
; the root with the real part 0 or more
cx_sqrt: JSR cx_abs
        LDA FACEXP
        BEQ cxq9
        JSR cxrun
        .byte C_ST,CT,C_LD,CA,C_ABS,C_ADD,CT,C_MUL,CHALF,C_SQR,C_ST,CU
        .byte C_ADD,CU,C_DIV,CA+5,C_ST,CU+5,0
        LDA CXV+CA
        BEQ cxq1
        LDA CXV+CA+1
        BMI cxq2
cxq1:   JSR cxrun
        .byte C_LD,CU,C_ST,CA,C_LD,CU+5,C_ST,CA+5,0
        RTS
cxq2:   LDA CXV+CA+5
        BEQ cxq3
        LDA CXV+CA+6
cxq3:   PHA
        JSR cxrun
        .byte C_LD,CU+5,C_ABS,C_ST,CA,C_LD,CU,C_ST,CA+5,0
        PLA
        BPL cxq9
        JMP cx_conj
cxq9:   RTS
cx_sin: JSR cxhyp
        JSR cxrun
        .byte C_LD,CA,C_COS,C_MUL,CU+5,C_ST,CA+5
        .byte C_LD,CA,C_SIN,C_MUL,CU,C_ST,CA,0
        RTS
cx_cos: JSR cxhyp
        JSR cxrun
        .byte C_LD,CA,C_SIN,C_MUL,CU+5,C_NEG,C_ST,CA+5
        .byte C_LD,CA,C_COS,C_MUL,CU,C_ST,CA,0
        RTS
; cosh and sinh of the second part, to CU (near 0 sinh by its series)
cxhyp:  JSR cxrun
        .byte C_LD,CA+5,C_EXP,C_ST,CT,C_DIV,0,C_ST,CT+5
        .byte C_ADD,CT,C_MUL,CHALF,C_ST,CU
        .byte C_LD,CT+5,C_SUB,CT,C_MUL,CHALF,C_ST,CU+5,C_LD,CA+5,0
        LDA FACEXP
        CMP #$7F                ; (0.25)
        BCS cxq9
        LDA #<cxsh
        LDY #>cxsh
        JSR POLYX
        LDX #<CXV+CU+5
        LDY #>CXV+CU+5
        JMP MOVMF
cxsh:   .byte 3
        .byte $74,$50,$0D,$00,$D0       ; 1/5040
        .byte $7A,$08,$88,$88,$89       ; 1/120
        .byte $7E,$2A,$AA,$AA,$AB       ; 1/6
        .byte $81,0,0,0,0
; printed: a space, (1.5,-2)
cx_prt: LDA #32
        JSR CHROUT
        LDA #'('
        JSR CHROUT
        JSR cx_re
        JSR cxnum
        LDA #','
        JSR CHROUT
        JSR cx_im
        JSR cxnum
        LDA #')'
        JMP CHROUT
cxnum:  JSR FOUT
        LDY #0
        LDA FBUFFR
        CMP #32
        BNE cxn1
        INY
cxn1:   JMP rlq2
; READ: its two numbers
cx_rd:  JSR rl_rd
        JSR cx_f2c
        JSR rl_rd
        LDX #<CXV+CA+5
        LDY #>CXV+CA+5
        JMP MOVMF
; the places, counted from CXV: 1 and 0, a half; CXA, CXB, others
CXV:    .byte $81,0,0,0,0, 0,0,0,0,0, $80,0,0,0,0
CXEND:
CHALF  = 10
CA     = 15
CB     = 25
CT     = 35
CU     = 45
CP0    = 55
CXTOP  = CXV+65
IOCM   = IORT+CXEND-CXR
paycm  = payrt+CXEND-CXR
        .org COML
COMMPART
; the editor's seldom used commands (editor.asm's ;@PART 2)
IOED2  = IOCM+CMEND-COML
payed2 = paycm+CMEND-COML
        .org EDPAT
EDPART2
ED2END:
payload = payed2+ED2END-EDPAT
