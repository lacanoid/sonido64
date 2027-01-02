; ===================================================================
; REAL for RUN64 FORTRAN (docs/languages/FORTRAN.md; the C64's build only, FREAL).
; At $C000 (EDITOR, docs/MEMORY.md): rl_..., what a program with REALs
; needs while it runs (MAKE puts RL0 to RLEND in the file, rmake), then the
; compiler's part, up to RREND, its variables after it. The build adds up
; RL0 to RREND (rsum); rneed (comp.asm) checks that before the first use.
;
; A REAL is 5 bytes, BASIC's. Its value while it is worked out is in FAC,
; an operand in memory at A/Y: the BASIC ROM's own way. The ROM is in from
; rl_begin to rl_end: a program and its data end at $5C00.
; ===================================================================
NEGOP  = $BFB4        ; the ROM's, by common/rom.inc's names
FADD   = $B867
FSUB   = $B850
FMULT  = $BA28
FDIV   = $BB0F
FPWRT  = $BF7B
CONUPK = $BA8C
MOVFM  = $BBA2
MOVMF  = $BBD4
ROUND  = $BC1B
SIGN   = $BC2B
ABS    = $BC58
FCOMP  = $BC5B
QINT   = $BC9B
INT    = $BCCC
MUL10  = $BAE2
DIV10  = $BAFE
FADDH  = $B849
FIN    = $BCF3
FOUT   = $BDDD
GIVAYF = $B391
SNGFLT = $B3A2
SQR    = $BF71
LOG    = $B9EA
EXP    = $BFED
RND    = $E097
COS    = $E264
SIN    = $E26B
TAN    = $E2B4
POLYX  = $E043
ATN    = $E30E
FONE   = $B9BC
FHALF  = $BF11
PIVAL  = $AEA8
PI2    = $E2E0
FACEXP = $61
FACHO  = $62
FACSGN = $66
CHRGOT = $79
BITS   = $68
TXTPTR = $7A
RNDX   = $8B
FBUFFR = $0100

RL0:
; rl_begin: the first call of a program with REALs: BASIC's ROM in, its
; errors and RUN/STOP + RESTORE (a made program's) ours, the constants
; behind the call put in their places (address, 5 bytes; a high byte 0
; ends them); rt_stop comes back through rl_end
rl_begin: LDA #0                ; (BITS 0, as BASIC keeps it)
        STA BITS
        LDA R6510
        STA rlv_01
        ORA #1
        STA R6510
        LDX #1
rlb1:   LDA IERROR,X
        STA rlv_ie,X
        LDA NMIQUIT,X
        STA rlv_nq,X
        LDA rl_vecs,X
        STA IERROR,X
        LDA rl_vecs+2,X
        STA NMIQUIT,X
        DEX
        BPL rlb1
        STX rlv_hk              ; ($FF)
        LDA TIME+2              ; RAND(): another row each time
        EOR RNDX+3
        STA RNDX+3
        PLA
        STA PTR
        PLA
        STA PTR+1
        LDA #>rl_end-1
        PHA
        LDA #<rl_end-1
        PHA
        TSX
        STX SAVESP
rlb2:   JSR rlnext
        STA ARG
        JSR rlnext
        STA ARG+1
        TAX
        BEQ rlb4
        LDY #0
rlb3:   JSR rlnext
        STA (ARG,X)
        INC ARG
        BNE rlb3a
        INC ARG+1
rlb3a:  INY
        CPY #5
        BNE rlb3
        BEQ rlb2
rlb4:   JSR rlnext              ; (past the 0)
        JMP (PTR)
rl_cons: PLA                    ; (a part's constants: PARTS.md)
        STA PTR
        PLA
        STA PTR+1
        JMP rlb2
rlnext: INC PTR
        BNE rln1
        INC PTR+1
rln1:   LDX #0
        LDA (PTR,X)
        RTS
rl_vecs: .word rl_err, rl_quit
; rl_off: everything as rl_begin found it (once)
rl_end:
rl_off: BIT rlv_hk
        BPL rlo9
        LDX #1
rlo1:   LDA rlv_ie,X
        STA IERROR,X
        LDA rlv_nq,X
        STA NMIQUIT,X
        DEX
        BPL rlo1
        LDA rlv_01
        STA R6510
        LDA #0
        STA rlv_hk
rlo9:   RTS
rl_quit: JSR rl_off
        JMP (NMIQUIT)
; rl_err: BASIC's errors (X its number), said as the runtime says its own
rl_err: CPX #14
        BEQ rle1
        CPX #15
        BEQ rle2
        JSR rt_prs
        .byte 13,"?DIVISION BY ZERO",13,0
        JMP rt_stop
rle1:   JSR rt_prs
        .byte 13,"?ILLEGAL QUANTITY",13,0
        JMP rt_stop
rle2:   JSR rt_prs
        .byte 13,"?OVERFLOW",13,0
        JMP rt_stop
rlbig:  JSR rt_prs
        .byte 13,"?TOO BIG FOR AN INTEGER",13,0
        JMP rt_stop

; an integer (A/X, low and high) to FAC
rl_i2f: TAY
        TXA
        JMP GIVAYF
; FAC, rounded to the nearest integer: A/X
rl_nint: LDA FACSGN
        PHP
        LDA #0
        STA FACSGN
        LDA #<FHALF
        LDY #>FHALF
        JSR FADD
        PLP
        BPL rl_f2i
        JSR NEGOP
; FAC, the part after the point dropped: A/X
rl_f2i: JSR ROUND
        LDA FACEXP
        CMP #$90
        BCS rlf2
        LDA FACSGN
        PHP
        LDA #0
        STA FACSGN
        JSR QINT
        LDA FACHO+3
        LDX FACHO+2
        PLP
        BPL rlf1
        JMP rt_neg
rlf1:   RTS
rlf2:   BNE rlbig               ; (-32768 itself)
        LDA FACSGN
        BPL rlbig
        LDA FACHO
        CMP #$80
        BNE rlbig
        LDA FACHO+1
        BNE rlbig
        LDX #$80
        RTS
; FAC's sign, -1, 0 or 1: A/X
rl_sgn: JSR SIGN
        LDX #0
        CMP #0
        BPL rlf1
        DEX
        RTS
; the address in A/X: that number to FAC
rl_ld:  PHA
        TXA
        TAY
        PLA
        JMP MOVFM
; AX = ARG + (AX-1)*5
rl_ea:  STA M0
        STX M1
        SEC
        SBC #1
        STA PTR
        TXA
        SBC #0
        ASL PTR
        ROL
        ASL PTR
        ROL
        STA PTR+1
        CLC                     ; (4 * (I-1) + I - 1 + ARG)
        LDA PTR
        ADC M0
        STA PTR
        LDA PTR+1
        ADC M1
        STA PTR+1
        CLC
        LDA PTR
        ADC ARG
        TAY
        LDA PTR+1
        ADC ARG+1
        TAX
        TYA
        BNE rlea1
        DEX
rlea1:  SEC
        SBC #1
        RTS
; an integer left (pushed), a REAL right (FAC): the left one at A/Y
rl_il:  LDX #<rlv_b
        LDY #>rlv_b
        JSR MOVMF
        PLA
        STA rlv_p
        PLA
        STA rlv_p+1
        PLA
        STA rlv_s
        PLA
        TAY
        LDA rlv_p+1
        PHA
        LDA rlv_p
        PHA
        LDA rlv_s
        JSR GIVAYF
        LDX #<rlv_a
        LDY #>rlv_a
        JSR MOVMF
        LDA #<rlv_b
        LDY #>rlv_b
        JSR MOVFM
        LDA #<rlv_a
        LDY #>rlv_a
        RTS
; FAC - the one in memory
rl_rsub: JSR FSUB
        JMP NEGOP
rl_pow: JSR CONUPK
        LDA FACEXP
        JMP FPWRT
; the one in memory ** ARG, an integer: multiplied
rl_powi: JSR rlkeep
        LDA ARG+1
        STA rlv_s
        BPL rlp1
        LDA ARG
        LDX ARG+1
        JSR rt_neg
        STA ARG
        STX ARG+1
rlp1:   LDA ARG
        ORA ARG+1
        BNE rlp2
        LDA #<FONE
        LDY #>FONE
        JMP MOVFM
rlp2:   LDX #16
rlp3:   DEX
        ASL ARG
        ROL ARG+1
        BCC rlp3
        STX rlv_n
        JSR rlback
rlp4:   DEC rlv_n
        BMI rlp5
        LDX #<rlv_b
        LDY #>rlv_b
        JSR MOVMF
        LDA #<rlv_b
        LDY #>rlv_b
        JSR FMULT
        ASL ARG
        ROL ARG+1
        BCC rlp4
        JSR rlptr
        JSR FMULT
        JMP rlp4
rlp5:   BIT rlv_s
        BPL rlk1
        LDA #<FONE
        LDY #>FONE
        JMP FDIV
rlkeep: STA rlv_p
        STY rlv_p+1
rlk1:   RTS
rlback: JSR rlptr
        JMP MOVFM
rlptr:  LDA rlv_p
        LDY rlv_p+1
        RTS
; FAC against the one in memory: 1 or 0 (X: 1 less, 2 the same, 4 greater)
rl_cmp: STX rlv_s
        JSR FCOMP
        TAX
        INX
        LDA rlbits,X
        AND rlv_s
        BEQ rlc1
        LDA #1
rlc1:   LDX #0
        RTS
rlbits: .byte 1,2,4
rl_min: JSR rlkeep
        JSR FCOMP
        CMP #1
        BEQ rlback
        RTS
rl_max: JSR rlkeep
        JSR FCOMP
        CMP #$FF
        BEQ rlback
        RTS
; the one in memory's rest, divided by FAC
rl_mod: JSR rlkeep
        LDX #<rlv_b
        LDY #>rlv_b
        JSR MOVMF
        JSR rlptr
        JSR FDIV
        JSR rl_aint
        LDA #<rlv_b
        LDY #>rlv_b
        JSR FMULT
        JSR rlptr
        JMP FSUB
rl_aint: LDA FACSGN
        PHA
        LDA #0
        STA FACSGN
        JSR INT
        PLA
        LDX FACEXP
        BEQ rlai1               ; (no -0)
        STA FACSGN
rlai1:  RTS
; the one in memory with FAC's sign; the integers' (AX, ARG)
rl_sign: JSR rlkeep
        JSR SIGN
        PHA
        JSR rlback
        JSR ABS
        PLA
        BPL rlai1
        JMP NEGOP
rl_isgn: JSR rt_abs
        BIT ARG+1
        BPL rlai1
        JMP rt_neg
; the angle of (FAC, the one in memory): ATAN2(Y, X)
rl_atan2: JSR rlkeep
        LDA FACSGN
        STA rlv_s
        LDA FACEXP
        BNE rla1
        JSR rlback              ; X 0: 0, or half pi with Y's sign
        JSR SIGN
        BEQ rlai1
        PHA
        LDA #<PI2
        LDY #>PI2
        JSR MOVFM
        PLA
        BPL rla9
        JMP NEGOP
rla1:   JSR rlptr
        JSR FDIV
        JSR ATN
        BIT rlv_s
        BPL rla9
        JSR SIGN
        CMP #1
        BEQ rla2
        LDA #<PIVAL
        LDY #>PIVAL
        JMP FADD
rla2:   LDA #<PIVAL
        LDY #>PIVAL
        JSR FSUB
        JMP NEGOP
rla9:   RTS
rl_log10: JSR LOG
        LDA #<rl_lg
        LDY #>rl_lg
        JMP FMULT
rl_lg:  .byte $7F,$5E,$5B,$D8,$A9
rl_rand: LDY #1
        JSR SNGFLT
        JMP RND
; FAC printed: a space, then BASIC's own form
rl_prf: JSR FOUT
        LDA FBUFFR
        CMP #32
        BEQ rlq1
        LDA #32
        JSR CHROUT
rlq1:   LDY #0
rlq2:   LDA FBUFFR,Y
        BEQ rla9
        JSR CHROUT
        INY
        BNE rlq2
; READ: the next number of the line typed (or the file's) to FAC
rl_rd:  LDX IBPOS
rlr1:   CPX IBLEN
        BCS rlr3
        LDA IBUF,X
        CMP #'-'
        BEQ rlr4
        JSR rlnum
        BCS rlr4
        INX
        BNE rlr1
rlr3:   LDA IBLEN               ; none: rt_rdi reads a line with one
        STA IBPOS
        JSR rt_rdi
        LDA #0
        STA IBPOS
        STA FACEXP
        STA FACSGN
        LDX IBLEN
        BNE rl_rd
        RTS                     ; (the file's end: 0)
rlr4:   STX rlv_n
rlr5:   INX
        CPX IBLEN
        BCS rlr6
        LDA IBUF,X
        JSR rlnum
        BCS rlr5
        CMP #'E'
        BEQ rlr5
        CMP #'+'
        BEQ rlr7
        CMP #'-'
        BNE rlr6
rlr7:   LDA IBUF-1,X
        CMP #'E'
        BEQ rlr5
rlr6:   STX IBPOS
        LDA IBUF,X              ; a 0 behind it for FIN, which passes spaces
        PHA
        LDA #0
        STA IBUF,X
        LDA rlv_n
        LDY #>IBUF
        JSR rl_fin
        LDX IBPOS
        PLA
        STA IBUF,X
        RTS
rlnum:  CMP #'.'                ; C set: a digit or a point
        BEQ rlnu1
        CMP #'0'
        BCC rlnu1
        CMP #'9'+1
        BCC rlnu2
        CLC
        RTS
rlnu2:  SEC
rlnu1:  RTS
; the text at A/Y, a 0 behind it, to FAC
rl_fin: LDX #0
        STX BITS
        LDX TXTPTR
        STX rlv_t
        LDX TXTPTR+1
        STX rlv_t+1
        STA TXTPTR
        STY TXTPTR+1
        JSR CHRGOT
        JSR FIN
        LDA rlv_t
        STA TXTPTR
        LDA rlv_t+1
        STA TXTPTR+1
        RTS
RLEND:

; ===================================================================
; the compiler's part
; ===================================================================
; rinit: (rneed) the first REAL of a program: IMPLICIT's letters, no
; constants, nothing hooked
rinit:  LDA #0
        LDX #RVEND-IMPT-1
rin1:   STA IMPT,X
        DEX
        BPL rin1
        STA rlv_hk
        RTS
tyerr:  JSR cerr
        .byte "TYPE MISMATCH",0

; a number with a point or an exponent, from LXS: RCON
lexreal: LDA LXS
        STA TP
        LDA LXS+1
        STA TP+1
        LDX #0
        STX RXS                 ; 1 past the point, 2 past the E
rlx1:   LDY #0
        LDA (TP),Y
        CMP #'.'
        BNE rlx2
        LDA RXS
        BNE rlx8
        INC RXS
        LDA #'.'
        BNE rlx4
rlx2:   JSR rlnum
        BCS rlx4
        LDA RXS
        CMP #2
        BCS rlx8
        JSR lxexp
        BCC rlx8
        LDA #2
        STA RXS
        LDA #'E'
        JSR rlx9                ; the E, then the sign or the first digit
        LDA (TP),Y
rlx4:   JSR rlx9
        JMP rlx1
rlx9:   CPX #RBUFN
        BCS rlx10
        STA RBUF,X
        INX
rlx10:  LDY #0
        JMP inctp
rlx8:   LDA #0
        STA RBUF,X
        LDA #T_REAL
        STA TOK
        LDA R6510               ; the ROM in, its error ours
        PHA
        ORA #1
        STA R6510
        LDA IERROR
        PHA
        LDA IERROR+1
        PHA
        LDA #<rlx6
        STA IERROR
        LDA #>rlx6
        STA IERROR+1
        TSX
        STX RXS
        LDA #<RBUF
        LDY #>RBUF
        JSR rl_fin
        LDX #<RCON
        LDY #>RCON
        JSR MOVMF
        CLC
rlx7:   PLA
        STA IERROR+1
        PLA
        STA IERROR
        PLA
        STA R6510
        BCS rlx5
        RTS
rlx6:   LDX RXS
        TXS
        SEC
        BCS rlx7
rlx5:   JSR cerr
        .byte "OVERFLOW",0

; opnd: LDA #, LDY # of the address OAD (A 1), or of the one kept there (2)
opnd:   CMP #2
        BEQ opn2
        LDA #$A9
        JSR eb
        LDA OAD
        JSR eb
        LDA #$A0
        JSR eb
        LDA OAD+1
        JMP eb
opn2:   LDA #$AD
        JSR eb
        LDA OAD
        LDX OAD+1
        JSR ew
        LDA #$AC
        JSR eb
        LDX OAD+1
        LDA OAD
        CLC
        ADC #1
        BCC opn3
        INX
opn3:   JMP ew
; opr: opnd for the operand just read (LKIND, LADDR); opl: the left one
opr:    LDA LADDR
        STA OAD
        LDA LADDR+1
        STA OAD+1
        LDA LKIND
        CMP #L_RPTR
        BNE opr1
        LDA #2
        BNE opnd
opr1:   LDA #1
        BNE opnd
opl:    LDA LAD
        STA OAD
        LDA LAD+1
        STA OAD+1
        LDA LTY
        AND #3
        CMP #2
        BEQ opnd
        BNE opr1
; eload: a REAL operand (LKIND, LADDR; ETYP which) loaded
eload:  LDA CP
        STA LSTART
        LDA CP+1
        STA LSTART+1
        JSR opr
        LDX #TY_LD
        JMP ejte
; estf: FAC stored at OAD
estf:   LDA #$A2
        JSR eb
        LDA OAD
        JSR eb
        LDA #$A0
        JSR eb
        LDA OAD+1
        JSR eb
estf1:  LDX #TY_ST
        JMP ejte
; cpls: what was written since LSTART taken back
cpls:   LDA LSTART
        STA CP
        LDA LSTART+1
        STA CP+1
        RTS
; ecadr: the constant RCON's place, LADDR: the one there, or a new one. A
; table from KP up to CTABS: the place in the data area, the 5 bytes
ecadr:  LDA KP
        STA Z1
        LDA KP+1
        STA Z1+1
eca1:   LDA Z1
        CMP KTOP
        BNE eca2
        LDA Z1+1
        CMP KTOP+1
        BEQ eca4
eca2:   LDY #6
eca3:   LDA (Z1),Y
        CMP RCON-2,Y
        BNE eca5
        DEY
        CPY #1
        BNE eca3
        LDA (Z1),Y
        STA LADDR+1
        DEY
        LDA (Z1),Y
        STA LADDR
        RTS
eca5:   CLC
        LDA Z1
        ADC #7
        STA Z1
        BCC eca1
        INC Z1+1
        BNE eca1
eca4:   JSR alloc5
        SEC
        LDA KP
        SBC #7
        STA KP
        STA Z1
        BCS eca6
        DEC KP+1
eca6:   LDA KP+1
        STA Z1+1
        LDY #6
eca7:   LDA RCON-2,Y
        STA (Z1),Y
        DEY
        CPY #1
        BNE eca7
        LDA TMPW+1
        STA (Z1),Y
        STA LADDR+1
        DEY
        LDA TMPW
        STA (Z1),Y
        STA LADDR
        RTS
alloc5: LDA #5
        LDX #0
        JMP alloc
econst: JSR ecadr
        LDA #L_RCON
        STA LKIND
        LDA #$80
        STA ETYP
        JMP eload
; cint: the integer constant loaded by the code at Z2 (CNEG: made negative)
; to RCON; cint1: A/X
cint:   LDY #3
        LDA (Z2),Y
        TAX
        LDY #1
        LDA (Z2),Y
        LDY CNEG
        BEQ cint1
        JSR rt_neg
cint1:  STA RCON+2
        STX RCON+1
        LDX #0
        STX RCON+3
        STX RCON+4
        ORA RCON+1
        BEQ cint4
        LDX #$90
cint2:  LDA RCON+1
        BMI cint3
        DEX
        ASL RCON+2
        ROL RCON+1
        JMP cint2
cint3:  AND #$7F
        LDY CNEG
        BEQ cint5
        ORA #$80
cint5:  STA RCON+1
cint4:  STX RCON
        RTS
; toreal: the value just worked out as a REAL
toreal: LDA ETYP
        BEQ trl0
        JMP trlc
trl0:
        LDA LKIND
        CMP #L_CONST
        BEQ trl1
        LDA #<rl_i2f
        LDX #>rl_i2f
rcalle: JSR ejsr                ; (a call that leaves a REAL)
rres:   JSR knone
        LDA #$80
        STA ETYP
trl9:   RTS
trl1:   LDA LSTART
        STA Z2
        LDA LSTART+1
        STA Z2+1
        JSR cint
        JSR cpls
        JMP econst

; ---------------- two operands ----------------
; rbinl: the left one, a REAL: where it is (LTY $81 at LAD, $82 at the
; address there: its load taken back) or stored in a place of its own ($80)
rbinl:  LDA LKIND
        CMP #L_RVAR
        BCC rbl2
        LDX #1
        CMP #L_RPTR
        BNE rbl1
        INX
rbl1:   TXA
        ORA ETYP
        STA LTY
        LDA LADDR
        STA LAD
        LDA LADDR+1
        STA LAD+1
        JSR cpls
        STA BPT+1
        LDA CP
        STA BPT
        RTS
rbl2:   LDX RTD
        CPX #8
        BCC rbl3
        JMP toomany
rbl3:   CPX RTM
        BCC rbl4
        INC RTM
        LDA CUSED
        ORA #$80
        JSR allocty
        LDX RTD
        LDA TMPW
        STA RTML,X
        LDA TMPW+1
        STA RTMH,X
rbl4:   INC RTD
        LDA ETYP
        STA LTY
        LDA RTML,X
        STA LAD
        STA OAD
        LDA RTMH,X
        STA LAD+1
        STA OAD+1
        JMP estf
; rbin: the operation A (optab's number, or O_MOD ...), one of the two a REAL
rbin:   STA ROP
        LDA ETYP
        ORA LTY
        ASL
        BPL rbi0
        JMP cbin
rbi0:
        LDA LTY
        CMP #$80
        BNE rbi1
        DEC RTD
rbi1:   LDA ETYP
        BNE rbi3
        LDA ROP
        CMP #O_POW
        BNE rbi2
        JSR eseq
        .byte 4,$85,ARG,$86,ARG+1
        JSR opl
        LDA #<rl_powi
        LDX #>rl_powi
        JMP rcalle
rbi2:   JSR toreal
rbi3:   LDA LTY
        BPL rbi3a
        JMP rbi7
rbi3a:
        LSR
        BCS rbi5
        LDX #3                  ; the left one an integer
        JSR rdir
        BCC rbi4
        JSR cpbpt
        LDA #<rl_i2f
        LDX #>rl_i2f
        JSR ejsr
        JMP rmir
rbi4:   LDA #<rl_il
        LDX #>rl_il
        JSR ejsr
        JMP rfw2
rbi5:   STA CNEG                ; a constant: its 7 bytes taken back, or
        SEC                     ;  jumped over
        LDA BPT
        SBC #4
        STA Z2
        LDA BPT+1
        SBC #0
        STA Z2+1
        LDA LADDR
        PHA
        LDA LADDR+1
        PHA
        JSR cint
        JSR ecadr
        LDA LADDR
        STA LAD
        LDA LADDR+1
        STA LAD+1
        PLA
        STA LADDR+1
        PLA
        STA LADDR
        LDA #$81
        STA LTY
        LDX #3
        JSR rdir1
        BCC rbi6
        JSR bfcp                ; (CP = Z2)
        JSR eload
        JMP rfw
rbi6:   LDY #0
        LDA #$4C
        STA (Z2),Y
        INY
        CLC
        LDA BPT
        ADC #3
        STA (Z2),Y
        INY
        LDA BPT+1
        ADC #0
        STA (Z2),Y
        JMP rfw
rbi7:   CMP #$80                ; both REAL
        BNE rfw
        LDX #7
        JSR rdir
        BCC rfw
        JSR cpbpt
; rmir: the left one in FAC, the right one in memory
rmir:   JSR opr
        LDX #6
        LDA ROP
        CMP #O_SUB
        BNE rfw3
        LDA #<rl_rsub
        LDX #>rl_rsub
        JMP rcalle
; rfw: the right one in FAC, the left one in memory
rfw:    JSR opl
rfw2:   LDX #0
        LDA ROP
rfw3:   CMP #O_EQ
        BCC rfw4
        CMP #O_EQ+6
        BCS rfw4
        STX TMPW                ; a comparison: LDX # which
        CLC
        ADC TMPW
        TAX
        LDA #$A2
        JSR eb
        LDA rmasks-O_EQ,X
        JSR eb
        LDA #<rl_cmp
        LDX #>rl_cmp
        JSR ejsr
        JMP knone
rfw4:   ASL
        TAX
        LDA rops+1,X
        TAY
        LDA rops,X
        PHA
        TYA
        TAX
        PLA
        JMP rcalle
rmasks: .byte 2,5,4,6,1,3       ; EQ NE LT LE GT GE, FAC the right one
        .byte 2,5,1,3,4,6       ; FAC the left one
rops:   .word FADD,FSUB,FMULT,0,0,0,0,0,0,FDIV,rl_pow,0,0
        .word rl_mod,rl_min,rl_max,rl_sign,rl_atan2
; rdir: C set: the right one is in memory, its load stands X after BPT, and
; the operation works the other way round too (rdir1: any)
rdir:   LDA ROP
        CMP #O_DIV
        BCS rdi9
rdir1:  LDA LKIND
        CMP #L_RVAR
        BCC rdi9
        TXA
        CLC
        ADC BPT
        TAX
        LDA BPT+1
        ADC #0
        CMP LSTART+1
        BNE rdi9
        CPX LSTART
        BNE rdi9
        SEC
        RTS
rdi9:   CLC
        RTS
cpbpt:  LDA BPT
        STA CP
        LDA BPT+1
        STA CP+1
        RTS

; ---------------- names, functions, arguments ----------------
; rid: a REAL variable or dummy as an operand (A its kind)
rid:    CMP #K_VAR
        BNE rid2
        LDA PAREN
        BEQ rid1
        JMP e_calld             ; (REAL F, then F(X): a function)
rid1:   LDA #L_RVAR
        BNE rid3
rid2:   LDA PAREN
        BEQ rid2a
        JMP notarr
rid2a:  LDA #L_RPTR
rid3:   STA LKIND
        JSR symaddr
        STA LADDR
        STX LADDR+1
        JSR eload
        JMP next
; rintr: a function of ours: rfuntab's data at Z0
rintr:  LDA ARGCTX
        PHA
        LDY #0
        STY ARGCTX
rit1:   LDA (Z0),Y
        PHA
        INY
        CPY #3
        BNE rit1
        JSR next
        JSR next
        PLA                     ; the address (the operation, forced REAL)
        STA RFA+1
        PLA
        STA RFA
        PLA
        BEQ rit5                ; 0: RAND
        PHA
        LDA RFA
        PHA
        LDA RFA+1
        PHA
        JSR e_or
        PLA
        STA RFA+1
        PLA
        STA RFA
        PLA
        CMP #2
        BCC rit4                ; 1: REAL to REAL
        BEQ rit6                ; 2: two
        CMP #4
        BCC rit8                ; 3: INT
        BEQ rit9                ; 4: NINT
        JSR toreal              ; 5: REAL
        JMP rit7
rit4:   JSR rit4c
rit5:   LDA RFA
        LDX RFA+1
        JSR rcalle
rit7:   PLA
        STA ARGCTX
        LDA #')'
        JMP expect
rit8:   JSR wantint
        JMP rit7
rit9:   LDA ETYP
        BEQ rit7
        JSR trlc
        LDA #<rl_nint
        LDX #>rl_nint
        JSR ejsr
        JSR knone
        JMP rit7
rit6:   LDA RFA
        PHA
        LDA RFA+1
        PHA
        BEQ rit6a
        JSR toreal
rit6a:  JSR bcomma
        PLA
        BEQ rit6b
        JSR toreal
rit6b:  LDA ETYP
        ORA LTY
        BMI rit6c
        PLA                     ; (SIGN of integers)
        JSR bfpop
        LDA #<rl_isgn
        LDX #>rl_isgn
        JSR ejsr
        JSR knone
        JMP rit7
rit6c:  PLA
        JSR rbin
        JMP rit7
; name, 0, how, the routine
rfuntab: .byte "SQRT",0,1
        .word SQR
        .byte "SIN",0,1
        .word SIN
        .byte "COS",0,1
        .word COS
        .byte "INT",0,3,0,0
        .byte "REAL",0,5,0,0
        .byte "FLOAT",0,5,0,0
        .byte "EXP",0,1
        .word EXP
        .byte "LOG",0,1
        .word LOG
        .byte "ALOG",0,1
        .word LOG
        .byte "LOG10",0,1
        .word rl_log10
        .byte "ALOG10",0,1
        .word rl_log10
        .byte "TAN",0,1
        .word TAN
        .byte "ATAN",0,1
        .word ATN
        .byte "ATAN2",0,2,O_ATAN2,1
        .byte "RAND",0,0
        .word rl_rand
        .byte "NINT",0,4,0,0
        .byte "IFIX",0,3,0,0
        .byte "AINT",0,1
        .word rl_aint
        .byte "SIGN",0,2,O_SIGN,0
        .byte "AMOD",0,2,O_MOD,1
        .byte "AMIN1",0,2,O_MIN,1
        .byte "AMAX1",0,2,O_MAX,1
        .byte 0
; rftyp: the type of the function called (Z1, its entry): FTYP
rftyp:  LDY #10
        LDA (Z1),Y
        AND #$10
        BEQ rft2                ; (not known yet)
        LDA (Z1),Y
        AND #$C0
        STA FTYP
        LDX ECTY
        CPX #$FF
        BEQ rft0
        CMP ECTY
        BEQ rft0
        JMP tyerr
rft0:   RTS
rft2:   LDA ECTY
        CMP #$FF
        BNE rft3
        JSR ntype
rft3:   STA FTYP
        ORA #$10
        ORA (Z1),Y
        STA (Z1),Y
rline:  LDY #12                 ; the line it was first called in
        LDA (Z1),Y
        INY
        ORA (Z1),Y
        BNE rft0
        LDA CURLINE+1
        STA (Z1),Y
        DEY
        LDA CURLINE
        STA (Z1),Y
        RTS
; rmask: the arguments' types (ATM) against the other calls', the routine's
rmask:  LDY #10
        LDA (Z1),Y
        AND #$20
        BNE rmk1
        LDA (Z1),Y
        ORA #$20
        STA (Z1),Y
        INY
        LDA ATM
        STA (Z1),Y
        LDY #14
        LDA ATC
        STA (Z1),Y
        JMP rline
rmk1:   JSR rmsame
        BNE rmk2
        RTS
rmk2:   JMP tyerr
; rstore: a REAL variable set (lv_prep's LVK, LVA)
rstore: JSR tolvt
        LDA LVA
        STA OAD
        LDX LVA+1
        STX OAD+1
        LDA LVK
        CMP #2
        BCS rst2
        JMP estf
rst2:   BNE rst3
        LDA #$AE                ; a dummy: LDX, LDY its address
        JSR eb
        LDA OAD
        LDX OAD+1
        JSR ew
        LDA #$AC
        JSR eb
        LDA OAD
        LDX OAD+1
        CLC
        ADC #1
        BCC rst2a
        INX
rst2a:  JSR ew
        JMP estf1
rst3:   JSR eseq
        .byte 4,$68,$A8,$68,$AA
        JMP estf1

; ---------------- types declared ----------------
; rdcl: REAL or INTEGER (DCLT) for a name that is there already
rdcl:   LDA DCLT
        AND #$C0
        STA RTY
        JSR symtyp
        CMP RTY
        BEQ rdc9
rdc0:   JSR symkind             ; retyped: a dummy, the function's result
        CMP #K_DVAR
        BEQ rdc2
        CMP #K_VAR
        BNE rdc8
        LDA UNIT
        CMP #3
        BNE rdc8
        LDA SYM
        CMP #<LOCSYM
        BNE rdc8
        LDA SYM+1
        CMP #>LOCSYM
        BNE rdc8
        LDA RTY
        JSR allocty
        LDY #7
        LDA TMPW
        STA (SYM),Y
        STA UNITRES
        INY
        LDA TMPW+1
        STA (SYM),Y
        STA UNITRES+1
        LDA #K_VAR
        .byte $2C               ; (BIT abs: the LDA skipped)
rdc2:   LDA #K_DVAR
        ORA RTY
        LDY #6
        STA (SYM),Y
rdc9:   RTS
rdc8:   JMP rederr
; ---------------- DATA, the program's start, MAKE ----------------
; rdat: DATA's number (TOK, DNEG) in the item's type, written; A its bytes
rdat:   LDA TOK
        CMP #T_REAL
        BEQ rda1
        CMP #T_NUM
        BEQ rda3
        JMP synerr
rda1:   LDA LVT
        BNE rda2
        JMP tyerr
rda2:   LDA DNEG
        BEQ rda5
        LDA RCON
        BEQ rda5
        LDA RCON+1
        EOR #$80
        STA RCON+1
        JMP rda5
rda3:   LDA TOKV
        LDX TOKV+1
        LDY LVT
        BEQ rda4
        LDY DNEG
        STY CNEG
        JSR cint1
rda5:   LDX #0
rda6:   LDA RCON,X
        JSR eb
        INX
        CPX #5
        BNE rda6
        TXA
        RTS
rda4:   LDY DNEG
        BEQ rda7
        JSR rt_neg
rda7:   JSR ew
        LDA #2
        RTS
RREND:
; the variables, not in the file: rl_..., then the compiler's
rlv_01  = RREND
rlv_ie  = rlv_01+1
rlv_nq  = rlv_ie+2
rlv_hk  = rlv_nq+2
rlv_a   = rlv_hk+1
rlv_b   = rlv_a+5
rlv_p   = rlv_b+5
rlv_s   = rlv_p+2
rlv_n   = rlv_s+1
rlv_t   = rlv_n+1
RBUF    = rlv_t+2
RBUFN   = 30
RXS     = RBUF+RBUFN+1
RCON    = RXS+1
OAD     = RCON+5
RTML    = OAD+2
RTMH    = RTML+8
ROP     = RTMH+8
RFA     = ROP+1
RTY     = RFA+2
RL1     = RTY+1
RL2     = RL1+1
IMPT    = RL2+1                 ; IMPLICIT's letters, $80 REAL, $C0 COMPLEX
RVEND   = IMPT+26
;@MAIN
; ---------------- in the compiler, from here (comp.asm; $C000 is full) ----
; rimpl: IMPLICIT REAL (A-H,O-Z), INTEGER (I-N): the letters' types, then
; the routine's own names (its header stands before this line)
rimpl:  LDX #$80
        LDA #<s_real
        LDY #>s_real
        JSR rword
        BCS rim1
        LDX #$C0
        LDA #<s_cplx
        LDY #>s_cplx
        JSR rword
        BCS rim1
        LDX #0
        LDA #<s_int
        LDY #>s_int
        JSR rword
        BCS rim1
        LDA #<s_logi
        LDY #>s_logi
        JSR rword
        BCS rim1
        JMP synerr
rim1:   JSR next
        LDA #'('
        JSR expect
rim2:   JSR rletter
        STX RL1
        LDA TOK
        CMP #'-'
        BNE rim3
        JSR next
        JSR rletter
rim3:   INX
        STX RL2
        LDX RL1
        LDA RTY
rim4:   STA IMPT,X
        INX
        CPX RL2
        BCC rim4
        LDA TOK
        CMP #','
        BNE rim5
        JSR next
        JMP rim2
rim5:   LDA #')'
        JSR expect
        LDA TOK
        CMP #','
        BNE rim6
        JSR next
        JMP rimpl
rim6:   LDA #<LOCSYM            ; the names there: the result, the dummies
        STA SYM
        LDA #>LOCSYM
        STA SYM+1
        LDA #0
        STA RL1
rim7:   LDA RL1
        CMP NLOC
        BEQ rle10
        LDY #0
        LDA (SYM),Y
        TAX
        LDA IMPT-65,X
        STA RTY
        JSR symtyp
        CMP RTY
        BEQ rim8
        JSR symkind             ; (its type said in FUNCTION's line: kept)
        CMP #K_VAR
        BNE rim7a
        LDA FUNX
        BNE rim8
rim7a:  JSR rdc0
rim8:   LDA SYM
        CLC
        ADC #10
        STA SYM
        BCC rim9
        INC SYM+1
rim9:   INC RL1
        JMP rim7
rletter: LDA TOK
        CMP #T_ID
        BNE rle9
        LDA NAME+1
        BNE rle9
        LDA NAME
        SEC
        SBC #65
        PHA
        JSR next
        PLA
        TAX
rle10:  RTS
rle9:   JMP synerr
rword:  STX RTY                 ; C set: the word at A/Y
        PHA
        TYA
        TAX
        PLA
        JMP chkname
; rendu: a routine's end: its result's and dummies' types against its calls
rendu:  LDA UPROC
        JSR procptr
        LDA #<LOCSYM
        STA SYM
        LDA #>LOCSYM
        STA SYM+1
        LDY #9
        LDA (Z1),Y
        STA RL1
        LDA UNIT
        CMP #3
        BNE rnu2
        JSR symtyp
        ORA #$10
        STA RTY
        LDY #10
        LDA (Z1),Y
        AND #$10
        BEQ rnu1
        LDA (Z1),Y
        AND #$D0
        CMP RTY
        BNE rnuerr
rnu1:   LDA (Z1),Y
        ORA RTY
        STA (Z1),Y
        JSR rnusym
rnu2:   LDA #0
        STA ATM
        STA ATC
rnu3:   LDA RL1
        BEQ rnu4
        JSR symtyp
        ASL
        ROL ATM
        ASL
        ROL ATC
        JSR rnusym
        DEC RL1
        JMP rnu3
rnu4:   LDY #10
        LDA (Z1),Y
        AND #$20
        BEQ rnu5
        JSR rmsame
        BNE rnuerr
        RTS
rnu5:   JMP rmask
rmsame: LDY #11                 ; Z set: the arguments' types the same
        LDA (Z1),Y
        CMP ATM
        BNE rms9
        LDY #14
        LDA (Z1),Y
        CMP ATC
rms9:   RTS
rnuerr: LDY #12
        LDA (Z1),Y
        STA CURLINE
        INY
        LDA (Z1),Y
        STA CURLINE+1
        JMP tyerr
rnusym: LDA SYM
        CLC
        ADC #10
        STA SYM
        BCC rnu9
        INC SYM+1
rnu9:   RTS

; ronea: an argument: a REAL by its address, a value in a place of its own
ronea:  LDA LKIND
        CMP #L_RPTR
        BEQ ron2
        CMP #L_RVAR
        BEQ ron1
        LDA ETYP
        JSR allocty
        LDA TMPW
        STA OAD
        STA LADDR
        LDA TMPW+1
        STA OAD+1
        STA LADDR+1
        JSR estf
        JMP ron3
ron1:   JSR cpls
ron3:   LDA LADDR
        LDX LADDR+1
        JSR e_ldc
        JMP epush
ron2:   JSR cpls
        LDA LADDR
        LDX LADDR+1
        JSR e_ldv
        JMP epush
; rcdata: rl_begin's call and the constants, moved down behind it
rcdata: LDA #<rl_begin
        LDX #>rl_begin
        LDY PMODE               ; (a part's: BASIC's ROM is in already)
        DEY
        BNE rcd0
        LDA #<rl_cons
        LDX #>rl_cons
rcd0:   JSR ejsr
rcd1:   LDY #0
        LDA KP
        CMP KTOP
        LDA KP+1
        SBC KTOP+1
        BCS rcd3
        LDA (KP),Y
        JSR eb
        INC KP
        BNE rcd1
        INC KP+1
        BNE rcd1
rcd3:   TYA
        TAX
        JMP ew
; rmake: MAKE: behind the program the REAL routines, before them what puts
; them at RL0 (where the made program starts: MKENT)
RLPAGES = >RLEND-RL0+255
rmake:  LDA CP
        STA MKENT
        LDA CP+1
        STA MKENT+1
        CMP #>DATATOP-RLEND+RL0-288
        BCC rmk3
        JMP oom
rmk3:   JSR eseq
        .byte rmk9-rmk8
rmk8:   .byte $A0,0,$A2,RLPAGES           ; LDY #0, LDX #
        .byte $B9,0,0,$99,<RL0,>RL0,$C8   ; LDA blob,Y STA RL0,Y INY
        .byte $D0,$F7                     ; BNE
        .byte $EE,0,0,$EE,0,0             ; INC both high bytes
        .byte $CA,$D0,$EE                 ; DEX BNE
        .byte $4C,<rt_main,>rt_main
rmk9:   LDA MKENT
        STA Z1
        LDA MKENT+1
        STA Z1+1
        LDX #2                  ; the addresses in it
rmk4:   LDY rmkat,X
        CLC
        LDA Z1
        ADC rmkto,X
        STA (Z1),Y
        INY
        LDA Z1+1
        ADC #0
        STA (Z1),Y
        DEX
        BPL rmk4
        LDA #<RL0
        STA Z2
        LDA #>RL0
        STA Z2+1
        LDX #RLPAGES
        LDY #0
rmk5:   LDA (Z2),Y
        STA (CP),Y
        INY
        BNE rmk5
        INC Z2+1
        INC CP+1
        DEX
        BNE rmk5
        RTS
rmkat:  .byte 5,14,17
rmkto:  .byte rmk9-rmk8,6,9

; ---- COMPLEX (cplx.asm), what of it is always here ----
; ejte: JSR to the one of the two routines X that is for ETYP; ejty: for A
ejte:   LDA ETYP
ejty:   AND #$40
        BEQ ejt1
        INX
        INX
ejt1:   LDA tytab,X
        PHA
        LDA tytab+1,X
        TAX
        PLA
        JMP ejsr
TY_LD  = 0
TY_ST  = 4
TY_LDX = 8
TY_EA  = 12
TY_PR  = 16
TY_RD  = 20
TY_NEG = 24
TY_ABS = 28
tytab:  .word MOVFM,cx_ld,MOVMF,cx_st,rl_ld,cx_ldx,rl_ea,cx_ea
        .word rl_prf,cx_prt,rl_rd,cx_rd,NEGOP,cx_neg,ABS,cx_abs
; allocty: room for a value of type A
allocty: LDX #2
        ASL
        BCC aty1
        LDX #5
        ASL
        BCC aty1
        LDX #10
aty1:   TXA
        LDX #0
        JMP alloc
; tolvt: the value as LVT's type; trlc: a COMPLEX's real part
tolvt:  BIT LVT
        BVC tol1
        JMP tocx
tol1:   JMP toreal
rit4c:  BIT ETYP
        BVC tol1
        JMP cgen
trlc:   BIT ETYP
        BVC trc9
        LDA #<cx_re
        LDX #>cx_re
        JMP rcalle
trc9:   RTS
; cneed: (prescan) COMPLEX is used: its two parts from under the I/O
cneed:  JSR rneed
        BIT CUSED
        BVS trc9
        LDY #0
        JSR ioget
        LDY #5
        JSR ioget
        LDY #6
        JSR sumck
        LDY #12
        JSR sumck
        LDA #$40
        STA CUSED
        LDA #<COVL
        STA KTOP
        STA KP
        LDA #>COVL
        STA KTOP+1
        STA KP+1
        BIT XUSED               ; (comm.asm's part is lower)
        BPL cne9
        JMP xktop
cne9:   RTS
; ioget: iotab's Y: from, to, pages
ioget:  LDX #0
iog1:   LDA iotab,Y
        STA Z1,X
        INY
        INX
        CPX #4
        BNE iog1
        LDX iotab,Y
        SEI
        LDA R6510
        PHA
        AND #$FC
        STA R6510
        LDY #0
iog2:   LDA (Z1),Y
        STA (Z2),Y
        INY
        BNE iog2
        INC Z1+1
        INC Z2+1
        DEX
        BNE iog2
        PLA
        STA R6510
        CLI
        RTS
iotab:  .word IOOV,COVL
        .byte >COVEND-COVL+255
        .word IORT,CXR
        .byte >CXEND-CXR+255
        .word IOCM,COML
        .byte >CMEND-COML+255
        .word IOED2,EDPAT
        .byte >ED2END-EDPAT+255
