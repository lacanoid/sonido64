; ===================================================================
; RUN64 APL, part 3: structural functions, functions in braces, the
; system functions, the session and its commands, the font
; ===================================================================
; a vector of NCNT elements of type NT
newvec: LDA #1
        STA NR
        LDA NCNT
        STA ND0
        LDA NCNT+1
        STA ND0+1
        JMP newarr
cntar:  LDA AR                  ; AR's count -> A/X (and in SCNT)
        STA Z0
        LDA AR+1
        STA Z0+1
        JSR cntof
        STA SCNT
        STX SCNT+1
        RTS
cntal:  LDA AL
        STA Z0
        LDA AL+1
        STA Z0+1
        JSR cntof
        STA SCL
        STX SCL+1
        RTS
rank2no: LDY #1                 ; a matrix is not allowed here
        LDA (AR),Y
        CMP #2
        BCC r2n
        JMP rnkerr
r2n:    RTS
decscnt: LDA SCNT
        BNE dsc1
        DEC SCNT+1
dsc1:   DEC SCNT
        RTS

; IOTA N: 1 2 ... N
f_iota: JSR argint
        TXA
        BPL fi1
        JMP domerr
fi1:    STA NCNT+1
        LDA RR
        STA NCNT
        LDA #0
        STA NT
        JSR newvec
        JSR datav
        LDA #0
        STA FIK
        STA FIK+1
fi2:    LDA FIK
        CMP NCNT
        BNE fi3
        LDA FIK+1
        CMP NCNT+1
        BEQ fi9
fi3:    INC FIK
        BNE fi4
        INC FIK+1
fi4:    LDA FIK
        LDX FIK+1
        JSR ldint
        JSR stev
        JSR nextep
        JMP fi2
fi9:    JMP narrow              ; (0.24: up to 255 a byte each)
; RHO A: the shape
f_shape: LDY #1
        LDA (AR),Y
        STA NCNT
        STA FIK
        LDA #0
        STA NCNT+1
        STA NT
        JSR newvec
        JSR datav
        LDY #2
        LDA FIK
        BEQ fsh9
fsh1:    STY FIY
        LDA (AR),Y
        PHA
        INY
        LDA (AR),Y
        TAX
        PLA
        JSR ldint
        JSR stev
        JSR nextep
        LDY FIY
        INY
        INY
        DEC FIK
        BNE fsh1
fsh9:    RTS
; , A: all the elements in a vector
f_ravel: JSR cntar
        STA NCNT
        STX NCNT+1
        LDY #0
        LDA (AR),Y
        STA NT
        JSR newvec
        JMP copyall
; copy AR's data into AV's (the same number of bytes as AV's)
copyall: JSR datar
        JSR datav
        LDA AV
        STA Z0
        LDA AV+1
        STA Z0+1
        JSR cntof
        LDY NT
        JSR datasize
        STA MC
        STX MC+1
        LDA E2
        STA MS
        LDA E2+1
        STA MS+1
        LDA EP
        STA MD
        LDA EP+1
        STA MD+1
        JMP bmove
; ROTATE (reverse) A: each row backwards
f_rev:  LDA #0
        STA ROTN
        STA ROTN+1
        LDA #1
        STA ROTREV
        JMP rotate
f_rotate: LDA AR                ; A ROTATE B: B's rows turned by A
        PHA
        LDA AR+1
        PHA
        LDA AL
        STA AR
        LDA AL+1
        STA AR+1
        JSR argint
        STA ROTN
        STX ROTN+1
        PLA
        STA AR+1
        PLA
        STA AR
        LDA #0
        STA ROTREV
rotate: LDY #0
        LDA (AR),Y
        STA NT
        JSR likearn             ; (characters, small numbers: a byte each)
        LDY #1                  ; rows of length RLEN
        LDA (AR),Y
        CMP #2
        BEQ ro1
        JSR cntar
        STA RLEN
        STX RLEN+1
        LDA #1
        STA RROWS
        LDA #0
        STA RROWS+1
        JMP ro2
ro1:    LDY #2
        LDA (AR),Y
        STA RROWS
        INY
        LDA (AR),Y
        STA RROWS+1
        LDY #4
        LDA (AR),Y
        STA RLEN
        INY
        LDA (AR),Y
        STA RLEN+1
ro2:    LDA RLEN
        ORA RLEN+1
        BNE ro2a
        RTS
ro2a:   ; the turn, 0..RLEN-1
        LDA ROTN
        LDX ROTN+1
        JSR ldint
        LDX #4
ro3:    LDA RA,X
        STA DA,X
        DEX
        BPL ro3
        LDA RLEN
        LDX RLEN+1
        JSR ldint
        JSR copyab
        LDX #4
ro4:    LDA DA,X
        STA RA,X
        DEX
        BPL ro4
        JSR swapab
        JSR d_res
        LDA RA
        STA ROTK
        LDA RA+1
        STA ROTK+1
        JSR datav
        LDA #0
        STA ROWI
        STA ROWI+1
        LDA NT                  ; a byte each: a row in two moves
        BEQ ro5
        LDA ROTREV
        BNE ro5
        JMP rofast
ro5:    LDA ROWI
        CMP RROWS
        BNE ro6
        LDA ROWI+1
        CMP RROWS+1
        BNE ro6
        RTS
ro6:    LDA #0
        STA COLJ
        STA COLJ+1
ro7:    LDA COLJ
        CMP RLEN
        BNE ro8
        LDA COLJ+1
        CMP RLEN+1
        BNE lb_3
        JMP ro10
lb_3:
ro8:    ; the source column: (j + k) mod n, or n-1-j reversed
        LDA ROTREV
        BEQ ro8a
        SEC
        LDA RLEN
        SBC #1
        STA SRCJ
        LDA RLEN+1
        SBC #0
        STA SRCJ+1
        SEC
        LDA SRCJ
        SBC COLJ
        STA SRCJ
        LDA SRCJ+1
        SBC COLJ+1
        STA SRCJ+1
        JMP ro9
ro8a:   CLC
        LDA COLJ
        ADC ROTK
        STA SRCJ
        LDA COLJ+1
        ADC ROTK+1
        STA SRCJ+1
        LDA SRCJ
        CMP RLEN
        LDA SRCJ+1
        SBC RLEN+1
        BCC ro9
        SEC
        LDA SRCJ
        SBC RLEN
        STA SRCJ
        LDA SRCJ+1
        SBC RLEN+1
        STA SRCJ+1
ro9:    LDA ROWI
        STA ND0
        LDA ROWI+1
        STA ND0+1
        LDA RLEN
        STA ND1
        LDA RLEN+1
        STA ND1+1
        JSR mul16
        CLC
        LDA NCNT
        ADC SRCJ
        PHA
        LDA NCNT+1
        ADC SRCJ+1
        TAX
        PLA
        JSR elemar
        JSR copyel
        INC COLJ
        BEQ lb_17
        JMP ro7
lb_17:
        INC COLJ+1
        JMP ro7
ro10:   INC ROWI
        BEQ lb_18
        JMP ro5
lb_18:
        INC ROWI+1
        JMP ro5
; TRANSPOSE: rows become columns
f_trans: LDY #1
        LDA (AR),Y
        CMP #2
        BEQ tr1
        LDA AR
        STA AV
        LDA AR+1
        STA AV+1
        RTS
tr1:    LDY #0
        LDA (AR),Y
        STA NT
        LDA #2
        STA NR
        LDY #4
        LDA (AR),Y
        STA ND0
        STA RROWS
        INY
        LDA (AR),Y
        STA ND0+1
        STA RROWS+1
        LDY #2
        LDA (AR),Y
        STA ND1
        STA RLEN
        INY
        LDA (AR),Y
        STA ND1+1
        STA RLEN+1
        JSR newarr
        JSR datav
        LDA #0                  ; AV[i;j] = AR[j;i]
        STA ROWI
        STA ROWI+1
        LDA NT                  ; (a byte each: trfast)
        BEQ tr2
        JMP trfast
tr2:    LDA ROWI
        CMP RROWS
        BNE tr3
        LDA ROWI+1
        CMP RROWS+1
        BNE tr3
        RTS
tr3:    LDA #0
        STA COLJ
        STA COLJ+1
tr4:    LDA COLJ
        CMP RLEN
        BNE tr5
        LDA COLJ+1
        CMP RLEN+1
        BEQ tr6
tr5:    LDA COLJ
        STA ND0
        LDA COLJ+1
        STA ND0+1
        LDA RROWS
        STA ND1
        LDA RROWS+1
        STA ND1+1
        JSR mul16
        CLC
        LDA NCNT
        ADC ROWI
        PHA
        LDA NCNT+1
        ADC ROWI+1
        TAX
        PLA
        JSR elemar
        JSR copyel
        INC COLJ
        BNE tr4
        INC COLJ+1
        JMP tr4
tr6:    INC ROWI
        BNE tr2
        INC ROWI+1
        JMP tr2
; ROTATE and TRANSPOSE of characters and small numbers (0.16)
rofast: JSR datar
rof1:   LDA ROWI
        CMP RROWS
        BNE rof2
        LDA ROWI+1
        CMP RROWS+1
        BNE rof2
        RTS
rof2:   CLC                     ; B[k..n-1], then B[0..k-1]
        LDA E2
        ADC ROTK
        STA MS
        LDA E2+1
        ADC ROTK+1
        STA MS+1
        LDA EP
        STA MD
        LDA EP+1
        STA MD+1
        SEC
        LDA RLEN
        SBC ROTK
        STA MC
        STA ROLEN
        LDA RLEN+1
        SBC ROTK+1
        STA MC+1
        STA ROLEN+1
        JSR bmove
        LDA E2
        STA MS
        LDA E2+1
        STA MS+1
        CLC
        LDA EP
        ADC ROLEN
        STA MD
        LDA EP+1
        ADC ROLEN+1
        STA MD+1
        LDA ROTK
        STA MC
        LDA ROTK+1
        STA MC+1
        JSR bmove
        CLC
        LDA E2
        ADC RLEN
        STA E2
        LDA E2+1
        ADC RLEN+1
        STA E2+1
        CLC
        LDA EP
        ADC RLEN
        STA EP
        LDA EP+1
        ADC RLEN+1
        STA EP+1
        INC ROWI
        BNE rofa
        INC ROWI+1
rofa:   JMP rof1
trfast: JSR datar
trf1:   LDA ROWI
        CMP RROWS
        BNE trf2
        LDA ROWI+1
        CMP RROWS+1
        BNE trf2
        RTS
trf2:   CLC                     ; column ROWI of B, down
        LDA E2
        ADC ROWI
        STA MS
        LDA E2+1
        ADC ROWI+1
        STA MS+1
        LDA RLEN
        STA MC
        LDA RLEN+1
        STA MC+1
trf3:   LDA MC
        ORA MC+1
        BEQ trf5
        LDY #0
        LDA (MS),Y
        STA (EP),Y
        INC EP
        BNE trf4
        INC EP+1
trf4:   CLC
        LDA MS
        ADC RROWS
        STA MS
        LDA MS+1
        ADC RROWS+1
        STA MS+1
        LDA MC
        BNE trf4a
        DEC MC+1
trf4a:  DEC MC
        JMP trf3
trf5:   INC ROWI
        BNE trf1
        INC ROWI+1
        JMP trf1
; TAKE (first) A: the first element
f_first: LDY #0
        LDA (AR),Y
        STA NT
        LDA #0
        STA NR
        JSR newarr
        JSR datav
        JSR cntar
        ORA SCNT+1
        BNE ff1
        JSR rzero
        LDY #0
        LDA (AV),Y
        BEQ ff0
        LDA #32
ff0:    JMP fillep
ff1:    LDA #0
        TAX
        JSR elemar
        JMP copyel
fillep: LDY #0                  ; the fill: 0 or a space (A for characters)
        STA (EP),Y
        LDA (AV),Y
        BNE ff2
        JSR rzero
        JMP stev
ff2:    RTS
; GRADE UP / DOWN: the indices that sort it (equal ones keep their order)
f_gup:  LDA #1
        BNE grade
f_gdn:  LDA #$FF
grade:  STA GDIR
        JSR rank2no
        JSR cntar
        STA NCNT
        STX NCNT+1
        LDA #0
        STA NT
        JSR newvec
        JSR datav
        LDA AV                  ; 1..n, then an insertion sort
        STA GRV
        LDA AV+1
        STA GRV+1
        LDA #0
        STA FIK
        STA FIK+1
gr1:    LDA FIK
        CMP NCNT
        BNE gr2
        LDA FIK+1
        CMP NCNT+1
        BEQ gr3
gr2:    INC FIK
        BNE gr2a
        INC FIK+1
gr2a:   LDA FIK
        LDX FIK+1
        JSR ldint
        JSR stev
        JSR nextep
        JMP gr1
gr3:    LDA #1
        STA GI
        LDA #0
        STA GI+1
gr4:    LDA GI
        CMP SCNT
        BNE gr5
        LDA GI+1
        CMP SCNT+1
        BNE gr5
        LDA GRV
        STA AV
        LDA GRV+1
        STA AV+1
        RTS
gr5:    LDA GI
        STA GJ
        LDA GI+1
        STA GJ+1
gr6:    LDA GJ
        ORA GJ+1
        BEQ gr8
        ; compare the elements the indices GJ-1 and GJ point at
        SEC
        LDA GJ
        SBC #1
        STA GK
        LDA GJ+1
        SBC #0
        STA GK+1
        JSR grval
        LDX #4
gr6a:   LDA RA,X
        STA DC,X
        DEX
        BPL gr6a
        LDA GJ
        STA GK
        LDA GJ+1
        STA GK+1
        JSR grval
        JSR copyab
        LDX #4
gr6b:   LDA DC,X
        STA RA,X
        DEX
        BPL gr6b
        JSR cmpab
        CMP GDIR                ; out of order: swap them
        BNE gr8
        JSR grswap
        LDA GJ
        BNE gr7
        DEC GJ+1
gr7:    DEC GJ
        JMP gr6
gr8:    INC GI
        BEQ lb_19
        JMP gr4
lb_19:
        INC GI+1
        JMP gr4
; the element of AR that index GK of GRV names -> RA
grval:  JSR grslot
        LDY #4
grv1:    LDA (Z5),Y
        STA RA,Y
        DEY
        BPL grv1
        JSR needint
        SEC
        SBC #1
        PHA
        TXA
        SBC #0
        TAX
        PLA
        JSR elemar
        LDY #0
        LDA (AR),Y
        BEQ grv2
        LDA (E2),Y
        JMP chra
grv2:    LDY #4
grv3:    LDA (E2),Y
        STA RA,Y
        DEY
        BPL grv3
        RTS
grslot: LDA GK                  ; Z5 = GRV's element GK
        LDX GK+1
        LDY #0
        JSR datasize
        CLC
        ADC GRV
        STA Z5
        TXA
        ADC GRV+1
        STA Z5+1
        CLC
        LDA Z5
        ADC #8
        STA Z5
        BCC gs1
        INC Z5+1
gs1:    RTS
grswap: JSR grslot              ; GRV[GJ-1] and GRV[GJ] change places
        LDA Z5
        STA Z4
        LDA Z5+1
        STA Z4+1
        SEC
        LDA GK
        SBC #1
        STA GK
        LDA GK+1
        SBC #0
        STA GK+1
        JSR grslot
        LDY #4
gw1:    LDA (Z4),Y
        TAX
        LDA (Z5),Y
        STA (Z4),Y
        TXA
        STA (Z5),Y
        DEY
        BPL gw1
        RTS
; FORMAT A: the characters it is shown as
f_fmt:  LDY #0
        LDA (AR),Y
        BEQ fm0
        JMP f_ravel
fm0:    JSR rank2no
        JSR cntar
        LDA #1                  ; a character vector up to 250 long
        STA NT
        LDA #250
        STA NCNT
        LDA #0
        STA NCNT+1
        JSR newvec
        JSR datav
        JSR datar
        LDA #0
        STA FMK
fmt1:    LDA SCNT
        ORA SCNT+1
        BEQ fm8
        LDY #4
fmt2:    LDA (E2),Y
        STA RA,Y
        DEY
        BPL fmt2
        JSR fmtnum
        LDX #0
fmt3:    CPX NUMLEN
        BEQ fmt4
        LDA NUMBUF,X
        LDY FMK
        CPY #249
        BCS fmt4
        STA (EP),Y
        INC FMK
        INX
        JMP fmt3
fmt4:    JSR nexte2
        JSR decscnt
        LDA SCNT
        ORA SCNT+1
        BEQ fm8
        LDY FMK
        LDA #32
        STA (EP),Y
        INC FMK
        JMP fmt1
fm8:    LDY #6                  ; its real length
        LDA FMK
        STA (AV),Y
        STA ND0
        LDY #2
        STA (AV),Y
        RTS
; EXECUTE 'TEXT': the text evaluated
f_exec: LDY #0
        LDA (AR),Y
        CMP #1
        BEQ fx1
        JMP domerr
fx1:    JSR rank2no
        JSR cntar
        LDA SCNT+1
        BEQ fx2
        JMP lenerr
fx2:    LDA SCNT
        STA XL
        CLC
        LDA AR
        ADC #8
        STA XT
        LDA AR+1
        ADC #0
        STA XT+1
        JMP evaltext
; evaluate the text XT/XL as one expression (tokens of its own) -> AV
evaltext: JSR pushctx
        JSR tokenize
        LDA TEND
        BEQ et8
        JSR expr
        LDA TI
        CMP TEND
        BEQ et9
        JMP synerr
et8:    JSR emptynum
et9:    JSR popctx
        RTS
; the evaluator's context, saved on a stack of its own (16 bytes a frame)
pushctx: LDA FRM
        CMP #MAXFRM
        BCC pc1
        JMP chkdeep
pc1:    JSR frptr
        LDY #0
        LDX #0
pc2:    LDA ctxvars,X
        STA Z0
        LDA ctxvars+1,X
        STA Z0+1
        LDA (Z0),Y              ; (Y stays 0: the variable's own byte)
        STY PCY
        LDY PCK
        STA (Z5),Y
        INC PCK
        LDY PCY
        INX
        INX
        CPX #ctxend-ctxvars
        BNE pc2
        INC FRM
        RTS
popctx: DEC FRM
        JSR frptr
        LDX #0
        LDY #0
pp2:    LDA ctxvars,X
        STA Z0
        LDA ctxvars+1,X
        STA Z0+1
        STY PCY
        LDY PCK
        LDA (Z5),Y
        INC PCK
        LDY PCY
        STA (Z0),Y
        INX
        INX
        CPX #ctxend-ctxvars
        BNE pp2
        RTS
frptr:  LDA #0                  ; Z5 = FRAMES + 16*FRM, PCK = 0
        STA PCK
        STA Z5+1
        LDA FRM
        ASL
        ROL Z5+1
        ASL
        ROL Z5+1
        ASL
        ROL Z5+1
        ASL
        ROL Z5+1
        CLC
        ADC #<FRAMES
        STA Z5
        LDA Z5+1
        ADC #>FRAMES
        STA Z5+1
        RTS

ctxvars: .word TB,TB+1,TI,TEND,FULL,SEND,SCOL,LASTV,LASTV+1,LOCBASE,CURDFN,CURDFN+1,CURDL,CALLTOP,CALLTOP+1
.ifdef C128
        .word CURFN
.endif
ctxend:
chkdeep: JSR aerr
        .byte "DEPTH ERROR",0
; A IOTA B: where each of B is first found in A (1 + the length if not)
f_indexof: LDY #1
        LDA (AL),Y
        CMP #2
        BCC fio1
        JMP rnkerr
fio1:   JSR cntal
        JSR likear
        JSR datav
        JSR datar
        JSR cntar
fio2:   LDA SCNT
        ORA SCNT+1
        BNE fio3
        RTS
fio3:   JSR findin
        LDA FIK
        LDX FIK+1
        JSR ldint
        JSR stev
        JSR nextep
        JSR nexte2
        JSR decscnt
        JMP fio2
; the element at E2 in AL: FIK its index (1-based, SCL+1 if not there), C set when found
findin: JSR lde2
        LDY #0
        LDA (AR),Y
        STA CHR
        JSR datal
        LDA #0
        STA FIK
        STA FIK+1
fn1:    INC FIK
        BNE fn2
        INC FIK+1
fn2:    LDA FIK
        SEC
        SBC #1
        CMP SCL
        LDA FIK+1
        SBC #0
        CMP SCL+1
        BNE fn3
        LDA FIK
        SEC
        SBC #1
        CMP SCL
        BNE fn3
        CLC
        RTS
fn3:    LDY #0
        LDA (AL),Y
        CMP CHR
        BNE fn4
        JSR lde1
        LDY #0
        LDA (AL),Y
        BEQ fn3a
        LDA RA                  ; characters: their codes
        CMP RB
        BEQ fn5
        JMP fn4
fn3a:   JSR cmpab
        CMP #0
        BEQ fn5
fn4:    JSR nexte1
        JMP fn1
fn5:    SEC
        RTS
; A EPSILON B: is each of A in B?
f_member: LDA AL
        PHA
        LDA AL+1
        PHA
        LDA AR
        STA AL                  ; look in B ...
        LDA AR+1
        STA AL+1
        PLA
        STA AR+1                ; ... for each of A
        PLA
        STA AR
        JSR cntal
        JSR cntar               ; (0.24) 16 or more answers: a byte each, as
        LDY #3                  ;  narrow makes them, but made so at once
        CPX #0
        BNE fme0
        CMP #NARROWMIN
        BCS fme0
        LDY #0
fme0:   STY NT
        JSR likearn
        JSR datav
        JSR datar
        JSR cntar
fme1:   LDA SCNT
        ORA SCNT+1
        BNE fme2
        RTS
fme2:   JSR findin
        LDA #0
        ROL
        TAX
        LDY #0
        LDA (AV),Y
        BEQ fme3
        TXA
        STA (EP),Y
        INC EP
        BNE fme4
        INC EP+1
        BNE fme4
fme3:   TXA
        LDX #0
        JSR ldint
        JSR stev
        JSR nextep
fme4:   JSR nexte2
        JSR decscnt
        JMP fme1
; A WITHOUT B: the elements of A that are not in B
f_without: LDA AL
        PHA
        LDA AL+1
        PHA
        LDA AR
        STA AL
        LDA AR+1
        STA AL+1
        PLA
        STA AR+1
        PLA
        STA AR
        JSR rank2no
        JSR cntal
        JSR cntar
        STA NCNT
        STX NCNT+1
        LDY #0
        LDA (AR),Y
        STA NT
        JSR newvec
        JSR datav
        JSR datar
        LDA #0
        STA FMK
        STA FMK+1
fwo1:   LDA SCNT
        ORA SCNT+1
        BEQ fwo9
        LDA E2
        PHA
        LDA E2+1
        PHA
        JSR findin
        PLA
        STA E2+1
        PLA
        STA E2
        BCS fwo2
        JSR copyel2
        INC FMK
        BNE fwo2
        INC FMK+1
fwo2:   JSR nexte2
        JSR decscnt
        JMP fwo1
fwo9:   LDY #2                  ; its real length
        LDA FMK
        STA (AV),Y
        LDY #6
        STA (AV),Y
        LDY #3
        LDA FMK+1
        STA (AV),Y
        LDY #7
        STA (AV),Y
        RTS
copyel2: JMP copyel
; A RHO B: B's elements, again and again, in the shape A
f_reshape: LDY #0
        LDA (AL),Y
        BEQ frs1
        JMP domerr
frs1:   LDY #1
        LDA (AL),Y
        CMP #2
        BCC frs2
        JMP rnkerr
frs2:   JSR cntal
        LDA SCL+1
        BNE frs3
        LDA SCL
        CMP #3
        BCC frs4
frs3:   JMP rnkerr
frs4:   STA NR
        LDA #1
        STA ND0
        STA ND1
        LDA #0
        STA ND0+1
        STA ND1+1
        JSR datal
        LDA NR
        BEQ frs6
        JSR lde1
        JSR needint
        STA ND0
        STX ND0+1
        TXA
        BMI frs8
        LDA NR
        CMP #2
        BNE frs6
        JSR nexte1
        JSR lde1
        JSR needint
        STA ND1
        STX ND1+1
        TXA
        BMI frs8
frs6:   LDY #0
        LDA (AR),Y
        STA NT
        JSR newarr
        JSR datav
        JSR cntar
        LDA NCNT
        STA FIK
        LDA NCNT+1
        STA FIK+1
        LDA SCNT
        ORA SCNT+1
        BNE frs9
frs7:   LDA FIK                 ; B empty: the fill
        ORA FIK+1
        BEQ frs12
        LDA #32
        JSR fillep
        JSR nextep
        LDA FIK
        BNE frs7a
        DEC FIK+1
frs7a:  DEC FIK
        JMP frs7
frs8:   JMP domerr
frs9:   JSR datar
        LDA #0
        STA GI
        STA GI+1
frs10:  LDA FIK
        ORA FIK+1
        BEQ frs12
        JSR copyel
        JSR nexte2
        INC GI
        BNE frs11
        INC GI+1
frs11:  LDA GI
        CMP SCNT
        BNE frs11a
        LDA GI+1
        CMP SCNT+1
        BNE frs11a
        JSR datar               ; around again
        LDA #0
        STA GI
        STA GI+1
frs11a: LDA FIK
        BNE frs11b
        DEC FIK+1
frs11b: DEC FIK
        JMP frs10
frs12:  RTS
; A , B: one after the other (vectors and scalars)
f_cat:  JSR rank2no
        LDA AR
        PHA
        LDA AR+1
        PHA
        LDA AL
        STA AR
        LDA AL+1
        STA AR+1
        JSR rank2no
        PLA
        STA AR+1
        PLA
        STA AR
        JSR cntal
        JSR cntar
        ; the type: both the same (an empty one takes the other's)
        LDY #0
        LDA (AL),Y
        CMP (AR),Y
        BEQ fc2
        LDA SCL
        ORA SCL+1
        BNE fc1
        LDA (AR),Y
        JMP fc3
fc1:    LDA SCNT
        ORA SCNT+1
        BEQ fc2
        JMP domerr
fc2:    LDY #0
        LDA (AL),Y
fc3:    STA NT
        CLC
        LDA SCL
        ADC SCNT
        STA NCNT
        LDA SCL+1
        ADC SCNT+1
        STA NCNT+1
        JSR newvec
        JSR datav
        JSR datal
        LDA SCL
        STA FIK
        LDA SCL+1
        STA FIK+1
fc4:    LDA FIK
        ORA FIK+1
        BEQ fc6
        LDA AR                  ; (copyel copies from AR's E2)
        PHA
        LDA AR+1
        PHA
        LDA AL
        STA AR
        LDA AL+1
        STA AR+1
        LDA E1
        STA E2
        LDA E1+1
        STA E2+1
        JSR copyel
        PLA
        STA AR+1
        PLA
        STA AR
        JSR nexte1
        LDA FIK
        BNE fc5
        DEC FIK+1
fc5:    DEC FIK
        JMP fc4
fc6:    JSR datar
fc7:    LDA SCNT
        ORA SCNT+1
        BEQ fc9
        JSR copyel
        JSR nexte2
        JSR decscnt
        JMP fc7
fc9:    RTS
; A TAKE B, A DROP B (vectors): from the front, or the end when A is negative
f_take: LDA #0
        BEQ tkdr
f_drop: LDA #1
tkdr:   STA TDROP
        JSR rank2no
        LDA AR
        PHA
        LDA AR+1
        PHA
        LDA AL
        STA AR
        LDA AL+1
        STA AR+1
        JSR argint
        STA TKN
        STX TKN+1
        PLA
        STA AR+1
        PLA
        STA AR
        LDA #0
        STA TNEG
        LDA TKN+1
        BPL td1
        INC TNEG
        SEC
        LDA #0
        SBC TKN
        STA TKN
        LDA #0
        SBC TKN+1
        STA TKN+1
td1:    JSR cntar
        LDA TDROP
        BEQ td3
        ; DROP: n - |A| (at least 0), as a TAKE from the other end
        SEC
        LDA SCNT
        SBC TKN
        STA TKN
        LDA SCNT+1
        SBC TKN+1
        STA TKN+1
        BCS td2
        LDA #0
        STA TKN
        STA TKN+1
td2:    LDA TNEG
        EOR #1
        STA TNEG
td3:    LDA TKN
        STA NCNT
        LDA TKN+1
        STA NCNT+1
        LDY #0
        LDA (AR),Y
        STA NT
        JSR newvec
        JSR datav
        ; the first source index: 0, or n - |A| from the end (may be negative: fills first)
        LDA #0
        STA TSRC
        STA TSRC+1
        LDA TNEG
        BEQ td4
        SEC
        LDA SCNT
        SBC TKN
        STA TSRC
        LDA SCNT+1
        SBC TKN+1
        STA TSRC+1
td4:    LDA TKN
        ORA TKN+1
        BNE td5
        RTS
td5:    LDA TSRC+1              ; outside B: the fill
        BMI td6
        LDA TSRC
        CMP SCNT
        LDA TSRC+1
        SBC SCNT+1
        BCS td6
        LDA TSRC
        LDX TSRC+1
        JSR elemar
        JSR copyel
        JMP td7
td6:    LDA #32
        JSR fillep
        JSR nextep
td7:    INC TSRC
        BNE td8
        INC TSRC+1
td8:    LDA TKN
        BNE td9
        DEC TKN+1
td9:    DEC TKN
        JMP td4
; A / B: each of B, A times (A a number for all, or one for each)
f_comp: JSR rank2no
        LDY #0
        LDA (AL),Y
        BEQ fcp1
        JMP domerr
fcp1:   JSR cntal
        JSR cntar
        ; the lengths: equal, or one of them a single element
        LDA #5
        STA STPL
        STA STPR
        LDY #0
        LDA (AR),Y
        BEQ fcp1a
        LDA #1
        STA STPR
fcp1a:  LDA SCL
        CMP #1
        BNE fcp2
        LDA SCL+1
        BNE fcp2
        LDA #0
        STA STPL
        LDA SCNT
        STA CPN
        LDA SCNT+1
        STA CPN+1
        JMP fcp4
fcp2:   LDA SCNT
        CMP #1
        BNE fcp3
        LDA SCNT+1
        BNE fcp3
        LDA #0
        STA STPR
        LDA SCL
        STA CPN
        LDA SCL+1
        STA CPN+1
        JMP fcp4
fcp3:   LDA SCL
        CMP SCNT
        BNE fcp3a
        LDA SCL+1
        CMP SCNT+1
        BEQ fcp3b
fcp3a:  JMP lenerr
fcp3b:  LDA SCNT
        STA CPN
        LDA SCNT+1
        STA CPN+1
fcp4:   ; the result's length: the sum of the counts
        JSR datal
        LDA #0
        STA NCNT
        STA NCNT+1
        LDA CPN
        STA FIK
        LDA CPN+1
        STA FIK+1
fcp5:   LDA FIK
        ORA FIK+1
        BEQ fcp6
        JSR lde1
        JSR needint
        STA TKN
        TXA
        BPL lb_20
        JMP fcp9
lb_20:
        CLC
        LDA NCNT
        ADC TKN
        STA NCNT
        TXA
        ADC NCNT+1
        STA NCNT+1
        CLC
        LDA E1
        ADC STPL
        STA E1
        BCC fcp5a
        INC E1+1
fcp5a:  LDA FIK
        BNE fcp5b
        DEC FIK+1
fcp5b:  DEC FIK
        JMP fcp5
fcp6:   LDY #0
        LDA (AR),Y
        STA NT
        JSR newvec
        JSR datav
        JSR datal
        JSR datar
        LDA CPN
        STA FIK
        LDA CPN+1
        STA FIK+1
fcp7:   LDA FIK
        ORA FIK+1
        BEQ fcp8
        JSR lde1
        JSR needint
        STA TKN
        STX TKN+1
fcp7a:  LDA TKN
        ORA TKN+1
        BEQ fcp7c
        JSR copyel
        LDA TKN
        BNE fcp7b
        DEC TKN+1
fcp7b:  DEC TKN
        JMP fcp7a
fcp7c:  CLC
        LDA E1
        ADC STPL
        STA E1
        BCC fcp7d
        INC E1+1
fcp7d:  CLC
        LDA E2
        ADC STPR
        STA E2
        BCC fcp7e
        INC E2+1
fcp7e:  LDA FIK
        BNE fcp7f
        DEC FIK+1
fcp7f:  DEC FIK
        JMP fcp7
fcp8:   RTS
fcp9:   JMP domerr
; A ? B: A different numbers from 1 to B
f_deal: LDA AR
        PHA
        LDA AR+1
        PHA
        LDA AL
        STA AR
        LDA AL+1
        STA AR+1
        JSR argint
        STA NCNT
        STX NCNT+1
        PLA
        STA AR+1
        PLA
        STA AR
        JSR argint
        STA DLR
        STX DLR+1
        LDA DLR                 ; A <= B, both whole and not negative
        CMP NCNT
        LDA DLR+1
        SBC NCNT+1
        BCS fdl1
        JMP domerr
fdl1:   LDA NCNT+1
        BPL lb_4
        JMP fdl9
lb_4:
        LDA #0
        STA NT
        JSR newvec
        LDA AV
        STA AL
        LDA AV+1
        STA AL+1
        LDA #0
        STA SCL
        STA SCL+1
fdl2:   LDA SCL
        CMP NCNT
        BNE fdl3
        LDA SCL+1
        CMP NCNT+1
        BNE fdl3
        RTS
fdl3:   LDA DLR                 ; a number not taken yet
        LDX DLR+1
        JSR rt_rnd
        STA DLV
        STX DLV+1
        JSR datal
        LDA SCL
        STA FIK
        LDA SCL+1
        STA FIK+1
fdl4:   LDA FIK
        ORA FIK+1
        BEQ fdl5
        LDY #0
        LDA (E1),Y
        CMP DLV
        BNE fdl4a
        INY
        LDA (E1),Y
        CMP DLV+1
        BEQ fdl3
fdl4a:  JSR nexte1
        LDA FIK
        BNE fdl4b
        DEC FIK+1
fdl4b:  DEC FIK
        JMP fdl4
fdl5:   LDA E1
        STA EP
        LDA E1+1
        STA EP+1
        LDA DLV
        LDX DLV+1
        JSR ldint
        JSR stev
        INC SCL
        BNE fdl2
        INC SCL+1
        JMP fdl2
fdl9:   JMP domerr

; ---------------- functions in braces ----------------
; call the function FP (its text, its length) with AR (and AL if not 0)
calldfn: JSR spill
        LDA TTOP
        PHA
        LDA TTOP+1
        PHA
        JSR pushctx
        LDA TTOP
        STA CALLTOP
        LDA TTOP+1
        STA CALLTOP+1
        LDY #2
        LDA (FP),Y
        STA CURDFN
        INY
        LDA (FP),Y
        STA CURDFN+1
        LDY #1
        LDA (FP),Y
        STA CURDL
.ifdef C128
        LDY #4
        LDA (FP),Y
        STA CURFN
.endif
        LDA SYMN
        STA LOCBASE
        INC DEPTH
        LDA AR
        STA AV
        LDA AR+1
        STA AV+1
        LDA #<nm_omega
        STA NP
        LDA #>nm_omega
        STA NP+1
        LDA #1
        STA NL
        LDA #1
        JSR newsym
        LDA AL+1
        BEQ cd1
        LDA AL
        STA AV
        LDA AL+1
        STA AV+1
        LDA #<nm_alpha
        STA NP
        LDA #>nm_alpha
        STA NP+1
        LDA #1
        STA NL
        LDA #1
        JSR newsym
cd1:    LDA CURDFN
        STA XT
        LDA CURDFN+1
        STA XT+1
        LDA CURDL
        STA XL
        JSR tokenize
        JSR runbody
        LDA #0                  ; (a shy system function inside: not the call's)
        STA MSHY
        LDA LOCBASE
        STA SYMN
        DEC DEPTH
        JSR popctx
        PLA
        STA Z1+1
        PLA
        STA Z1
        LDA LOCTOP+1            ; the call's locals are gone
        CMP Z1+1
        BCC cd8
        BNE cd7
        LDA LOCTOP
        CMP Z1
        BCC cd8
cd7:    LDA Z1
        STA LOCTOP
        LDA Z1+1
        STA LOCTOP+1
cd8:    JSR keepres
        JMP unspill
; the result kept, the rest of what the call used given back
keepres: LDA AV+1
        CMP Z1+1
        BCC kr9
        BNE kr1
        LDA AV
        CMP Z1
        BCC kr9
kr1:    LDA AV
        STA Z0
        LDA AV+1
        STA Z0+1
        JSR arrsize
        STA MC
        STX MC+1
        LDA AV
        STA MS
        LDA AV+1
        STA MS+1
        LDA Z1
        STA MD
        STA AV
        CLC
        ADC MC
        STA TTOP
        LDA Z1+1
        STA MD+1
        STA AV+1
        ADC MC+1
        STA TTOP+1
        JMP bmove
kr9:    LDA Z1
        STA TTOP
        LDA Z1+1
        STA TTOP+1
        RTS
; the 6502's stack used since the line began is put aside, so that
; each call of a function in braces starts with the stack as it was
spill:  PLA                     ; (spill's own return address)
        STA SPR
        PLA
        STA SPR+1
        TSX
        STX SPX
        SEC
        LDA SPTOP
        SBC SPX
        STA SPN
        CLC                     ; room for SPN+1 more?
        LDA SPP
        ADC SPN
        STA Z4
        LDA SPP+1
        ADC #0
        STA Z4+1
        LDA Z4
        CMP #<SPILLN-1
        LDA Z4+1
        SBC #>SPILLN-1
        BCC sp1
        JMP chkdeep
sp1:    CLC
        LDA SPP
        ADC #<SPILL
        STA Z4
        LDA SPP+1
        ADC #>SPILL
        STA Z4+1
        LDY #0
        LDX SPX
sp2:    CPY SPN
        BEQ sp3
        LDA $0101,X
        STA (Z4),Y
        INX
        INY
        BNE sp2
sp3:    LDA SPN
        STA (Z4),Y
        SEC                     ; SPP += SPN + 1
        LDA SPP
        ADC SPN
        STA SPP
        BCC sp4
        INC SPP+1
sp4:    LDX SPTOP
        TXS
        LDA SPR+1
        PHA
        LDA SPR
        PHA
        RTS
; the stack put back (the stack is as spill left it), then back to the caller
unspill: LDA SPP
        BNE us1
        DEC SPP+1
us1:    DEC SPP
        CLC
        LDA SPP
        ADC #<SPILL
        STA Z4
        LDA SPP+1
        ADC #>SPILL
        STA Z4+1
        LDY #0
        LDA (Z4),Y
        STA SPN
        SEC
        LDA SPP
        SBC SPN
        STA SPP
        BCS us2
        DEC SPP+1
us2:    SEC
        LDA Z4
        SBC SPN
        STA Z4
        BCS us3
        DEC Z4+1
us3:    LDX SPTOP               ; (the stack is at SPTOP here)
        TXS
        LDY SPN
us4:    CPY #0
        BEQ us5
        DEY
        LDA (Z4),Y
        PHA
        JMP us4
us5:    RTS
; the statements of a function: guards (cond: result), diamonds; the
; first one that is not an assignment gives the result
runbody: LDA TEND
        STA FULL
rb0:    LDA #0
        STA LASTV+1
rb1:    LDA TI
        CMP FULL
        BCC rb2
        LDA LASTV+1
        BNE rb1a
        JSR emptynum
        LDA #1
        STA SHY
        RTS
rb1a:   LDA LASTV
        STA AV
        LDA LASTV+1
        STA AV+1
        LDA #1
        STA SHY
        RTS
rb2:    JSR stmtrange
        LDA SCOL
        CMP #$FF
        BEQ rb5
        STA TEND                ; a guard
        JSR fxguard             ; (0.24: the quick way, apl5.asm)
        BCC rbg1
        TAX
        BEQ rb4
        BNE rbg2
rbg1:   JSR expr
        JSR stmtend
        LDY #0
        LDA (AV),Y
        BNE rb3
        JSR cntav
        CMP #1
        BNE rb3
        TXA
        BNE rb3
        JSR datav
        LDY #4
rb2a:   LDA (EP),Y
        STA RA,Y
        DEY
        BPL rb2a
        JSR boolra
        CMP #0
        BEQ rb4
rbg2:   LDX SCOL
        INX
        STX TI
        LDA SEND
        STA TEND
        JSR fxbody
        BCC rbg3
        TAX
        BEQ rbg4
        JMP rb0
rbg3:   JSR tailtry
        BCC rb2b
        JMP rb0
rb2b:   JSR expr
        JSR stmtend
rbg4:   LDA #0
        STA SHY
        RTS
rb3:    JMP domerr
rb4:    JMP rb6
rb5:    LDA SEND
        STA TEND
        JSR fxbody
        BCC rbg5
        TAX
        BEQ rbg6
        JMP rb0
rbg5:   JSR tailtry
        BCC rb5b
        JMP rb0
rb5b:   JSR expr
        JSR stmtend
rbg6:   LDA SHY
        BNE rb5a
        RTS
rb5a:   LDA AV
        STA LASTV
        LDA AV+1
        STA LASTV+1
rb6:    LDX SEND
        INX
        STX TI
        LDA FULL
        STA TEND
        JMP rb1
; a call as the statement's result, [A] F B, F a function in braces (DEL
; or a name): no new call; the arguments bound again, F's body run from
; its start in this call's place (C set). Loops by recursion need no stack.
tailtry: LDA TI
        STA XS1
        JSR tailfn
        BCC tt2
        LDA TFT                 ; F B (F kept: B's calls use it too)
        LDX TFT+1
        JSR epush
        LDA TFL
        JSR epush
        INC TI
        JSR expr
        JSR stmtend
        JSR epop
        STA TFL
        JSR epop
        STA TFT
        STX TFT+1
        LDA #0
        STA AL+1
        JMP tt5
tt2:    LDA XS1
        STA TI
        JSR isopnd
        BCS tt2a
        JMP tt9
tt2a:   JSR skipopnd
        LDA TI
        STA XS2
        JSR tailfn
        BCS tt2b
        JMP tt9
tt2b:   LDA TFT                 ; A F B: B first (0.16: F and the places
        LDX TFT+1               ;  kept, B's calls use them too)
        JSR epush
        LDA TFL
        LDX XS1
        JSR epush
        LDA XS2
        JSR epush
        INC TI
        JSR expr
        JSR stmtend
        JSR epop
        STA XS2
        JSR epop
        STA TFL
        STX XS1
        JSR epop
        STA TFT
        STX TFT+1
        LDA AV
        LDX AV+1
        JSR epush
        LDA TFT
        LDX TFT+1
        JSR epush
        LDA TFL
        LDX XS2
        JSR epush
        LDA XS1
        STA TI
        JSR poperand
        JSR epop
        STA TFL
        STX XS2
        LDA TI
        CMP XS2
        BEQ tt3
        JMP synerr
tt3:    LDA AV
        STA AL
        LDA AV+1
        STA AL+1
        JSR epop
        STA TFT
        STX TFT+1
        JSR epop
        STA AV
        STX AV+1
tt5:    LDA CALLTOP             ; both copied to the top, then down to the
        STA TDS                 ;  call's start; when it calls itself, past
        LDA CALLTOP+1           ;  its tokens: those stay (0.24)
        STA TDS+1
        LDA #0
        STA TSELF
        LDA TFT
        CMP CURDFN
        BNE tt5a
        LDA TFT+1
        CMP CURDFN+1
        BNE tt5a
        INC TSELF
        LDA FULL                ; TB + 4 * (FULL + 1), as talloc_tokens
        CLC
        ADC #1
        ASL
        ASL
        TAY
        LDA #0
        ADC TB+1
        STA TDS+1
        TYA
        CLC
        ADC TB
        STA TDS
        BCC tt5a
        INC TDS+1
tt5a:
        LDA TTOP
        STA TTS
        LDA TTOP+1
        STA TTS+1
        LDA AV
        STA Z0
        LDA AV+1
        STA Z0+1
        JSR dupz0
        STA TW
        STX TW+1
        LDA #0
        STA TA+1
        LDA AL+1
        BEQ tt6
        LDA AL
        STA Z0
        LDA AL+1
        STA Z0+1
        JSR dupz0
        STA TA
        STX TA+1
tt6:    SEC                     ; the shift: TTS - TDS
        LDA TTS
        SBC TDS
        STA TSH
        LDA TTS+1
        SBC TDS+1
        STA TSH+1
        SEC
        LDA TTOP
        SBC TTS
        STA MC
        LDA TTOP+1
        SBC TTS+1
        STA MC+1
        LDA TTS
        STA MS
        LDA TTS+1
        STA MS+1
        LDA TDS
        STA MD
        LDA TDS+1
        STA MD+1
        JSR bmove
        SEC
        LDA TTOP
        SBC TSH
        STA TTOP
        LDA TTOP+1
        SBC TSH+1
        STA TTOP+1
        LDA LOCBASE             ; the locals gone, the arguments bound again
        STA SYMN
        SEC
        LDA TW
        SBC TSH
        STA AV
        LDA TW+1
        SBC TSH+1
        STA AV+1
        LDA #<nm_omega
        STA NP
        LDA #>nm_omega
        STA NP+1
        LDA #1
        STA NL
        JSR newsym
        LDA TA+1
        BEQ tt8
        SEC
        LDA TA
        SBC TSH
        STA AV
        LDA TA+1
        SBC TSH+1
        STA AV+1
        LDA #<nm_alpha
        STA NP
        LDA #>nm_alpha
        STA NP+1
        LDA #1
        STA NL
        JSR newsym
tt8:
.ifdef C128
        LDA TSELF               ; another global function: its text brought in
        BNE tt8d                ;  after the arguments
        LDA TFL
        BEQ tt8c
        LDA #0
        STA CURFN
        BEQ tt8d
tt8c:   LDA TFT
        STA CURFN
        SEC
        SBC #1
        JSR symptr
        LDY #16
        LDA (SYMP),Y
        STA AV
        INY
        LDA (SYMP),Y
        STA AV+1
        JSR farget
        LDY #6
        LDA (AV),Y
        STA TFL
        CLC
        LDA AV
        ADC #8
        STA TFT
        LDA AV+1
        ADC #0
        STA TFT+1
tt8d:
.endif
        LDA TFT                 ; the function's body: its tokens
        STA CURDFN
        STA XT
        LDA TFT+1
        STA CURDFN+1
        STA XT+1
        LDA TFL
        STA CURDL
        STA XL
        LDA TSELF
        BNE tt8a
        JSR tokenize
        JMP tt8b
tt8a:   LDA #0
        STA TI
        LDA FULL
        STA TEND
tt8b:   LDA TTOP
        STA LOCTOP
        LDA TTOP+1
        STA LOCTOP+1
        LDA TEND
        STA FULL
        SEC
        RTS
tt9:    LDA XS1
        STA TI
        CLC
        RTS
; is the token at TI a function in braces that can be jumped to? (C set:
; its text TFT, length TFL). Not one made in this call: it would move.
tailfn: JSR tkat
        CMP #TT_DEL
        BNE tf2
tf1:    LDA CURDFN
        STA TFT
        LDA CURDFN+1
        STA TFT+1
        LDA CURDL
        STA TFL
.ifdef C128
        JMP tf6                 ; (its text may be in this call's part: a text
.else                           ;  brought in by tt8c; it stays)
        JMP tf5
.endif
tf2:    CMP #TT_NAME
.ifdef C128
        BNE tf3a
.else
        BNE tf9
.endif
        JSR isfunc
        BCC tf9
.ifdef C128
        LDY #18                 ; a global function: not brought in yet (TFL 0,
        LDA (SYMP),Y            ;  TFT its name + 1); this one itself: as DEL
        CMP #3
        BNE tf3
        LDX SYMI
        INX
        CPX CURFN
        BEQ tf1
        STX TFT
        LDA #0
        STA TFT+1
        STA TFL
        BEQ tf6
tf3a:   CLC
        RTS
tf3:
.endif
        JSR tkat
        JSR tkinfo
        LDA XT
        STA NP
        LDA XT+1
        STA NP+1
        LDA TKA
        STA NL
        JSR getvar
        CLC
        LDA AV
        ADC #8
        STA TFT
        LDA AV+1
        ADC #0
        STA TFT+1
        LDY #6
        LDA (AV),Y
        STA TFL
tf5:    LDA TFT+1               ; made in this call: in the arena above its start
        CMP CALLTOP+1
        BCC tf6
        BNE tf5a
        LDA TFT
        CMP CALLTOP
        BCC tf6
tf5a:   LDA TFT+1
        CMP #>ARENAEND
        BCC tf9
tf6:    INC TI                  ; not with an operator after it
        JSR tkat
        DEC TI
        CMP #TT_SLASH
        BEQ tf9
        CMP #TT_BSLASH
        BEQ tf9
        CMP #TT_DOT
        BEQ tf9
        SEC
        RTS
tf9:    CLC
        RTS
; a copy of the array Z0 at the arena's top -> A/X
dupz0:  JSR arrsize
        STA MC
        STX MC+1
        PHA
        TXA
        PHA
        LDA Z0
        STA MS
        LDA Z0+1
        STA MS+1
        PLA
        TAX
        PLA
        JSR talloc
        LDA AP
        STA MD
        LDA AP+1
        STA MD+1
        JSR bmove
        LDA AP
        LDX AP+1
        RTS
cntav:  LDA AV
        STA Z0
        LDA AV+1
        STA Z0+1
        JMP cntof
; the statement from TI: SEND its end (a diamond or the end), SCOL its guard
; (0.24: kept in the token before the statement, for the first the end
; token: its second byte 1 and up (fxmark's), then SEND and SCOL)
stmtrange: LDA FULL
        STA TEND
        LDA TI
        PHA
        BNE srk1
        LDA FULL
        CLC
        ADC #1
srk1:   SEC
        SBC #1
        STA TI
        JSR tkz
        PLA
        STA TI
        LDA Z3
        STA SINF
        LDA Z3+1
        STA SINF+1
        LDY #1
        LDA (Z3),Y
        STA SFL
        BEQ srk2
        INY
        LDA (Z3),Y
        STA SEND
        INY
        LDA (Z3),Y
        STA SCOL
        RTS
srk2:   LDA TI
        PHA
        LDA #$FF
        STA SCOL
        LDA #0
        STA SDEP
srg1:   JSR tkz                 ; (the first; from there token by token)
        JSR tkat
srg2:   CMP #TT_END
        BEQ srg9
        CMP #TT_LP
        BEQ srgin
        CMP #TT_LB
        BEQ srgin
        CMP #TT_RP
        BEQ srgout
        CMP #TT_RB
        BEQ srgout
        LDX SDEP
        BNE srgn
        CMP #TT_DIAM
        BEQ srg9
        CMP #TT_COLON
        BNE srgn
        LDA SCOL
        CMP #$FF
        BNE srgn
        LDA TI
        STA SCOL
        JMP srgn
srgin:  INC SDEP
        JMP srgn
srgout: DEC SDEP
srgn:   INC TI
        LDA TI
        CMP TEND
        BCS srg9
        LDA Z3                  ; (C clear)
        ADC #4
        STA Z3
        BCC srgn1
        INC Z3+1
srgn1:  LDY #0
        LDA (Z3),Y
        JMP srg2
srg9:   LDA SINF
        STA Z3
        LDA SINF+1
        STA Z3+1
        LDY #1
        TYA
        STA (Z3),Y
        STA SFL
        INY
        LDA TI
        STA SEND
        STA (Z3),Y
        INY
        LDA SCOL
        STA (Z3),Y
        PLA
        STA TI
        RTS
stmtend: LDA TI                 ; the whole statement used?
        CMP TEND
        BEQ se9
        JMP synerr
se9:    RTS

; ---------------- the C64: system functions ----------------
; QUAD-CLS QUAD-KEY QUAD-TI ... QUAD-COLORS (no argument; A the id)
sysnil: ASL
        TAX
        LDA niltab,X
        STA JV
        LDA niltab+1,X
        STA JV+1
        JMP (JV)
niltab: .word n_cls,n_key,n_ti,n_st,n_ds,n_dm,n_ts,n_wa,n_pos,n_getk,n_cols
n_cls:  JSR rt_cls
        JMP sym6
n_key:  JSR rt_key
        JMP sysret
n_ti:   JSR rt_ti               ; QUAD-TI: jiffies since APL started, as TI
        STA RA
        STX RA+1
        STY RA+2
        LDA #0
        STA RA+3
        STA RA+4
        JMP scalara
n_st:   LDA FST
        JMP sysb
n_ds:   LDA FERR
sysb:   LDX #0
sysret: JSR ldint
        JMP scalara
; QUAD-SOUND 440 30 and the others: the numbers of the argument
sysmon: LDY #1
        LDA (FP),Y
        STA SYID
        CMP #27
        BCC sym0
        JMP systxt
sym0:   JSR cntar
        LDA #0
        STA SYI
        JSR datar
        LDY #0
        LDA (AR),Y
        BEQ sym1
        JMP domerr
sym1:   LDA SYI
        CMP #4
        BEQ sym3
        LDA SCNT
        ORA SCNT+1
        BEQ sym3
        LDY #4
sym2:   LDA (E2),Y
        STA RA,Y
        DEY
        BPL sym2
        JSR needw
        PHA
        LDA SYI
        ASL
        TAY
        PLA
        STA CARG,Y
        TXA
        STA CARG+1,Y
        JSR nexte2
        JSR decscnt
        INC SYI
        JMP sym1
sym3:   LDA SYID
        SEC
        SBC #11
        TAX
        LDA syscnt,X
        CMP SYI
        BEQ sym4
        JMP lenerr
sym4:   TXA
        ASL
        TAX
        LDA sysadr,X
        STA JV
        LDA sysadr+1,X
        STA JV+1
        LDX #7
sym5:   LDA CARG,X
        STA IA,X
        DEX
        BPL sym5
        LDA IA
        LDX IA+1
        JSR sysjmp
        LDY SYID                ; PEEK and JOY give a number (SYS, SCREEN: a list)
        CPY #23
        BCC sym6
        CPY #25
        BCS lb_29
        JMP sysret
lb_29:
        RTS
sym6:   JSR emptynum
        LDA #1
        STA MSHY
        RTS
sysjmp: JMP (JV)
syscnt: .byte 2,2,1,2,4,1,2,3,1,1,1,1,1,1,4,2
sysadr: .word rt_sound,rt_color,rt_ink,rt_locate,rt_plot,rt_wait,rt_poke
        .word m_clock,m_vol,m_wave,m_voice,m_rvs,rt_peek,rt_joy,m_sys,m_scr

; X Y [C] QUAD-PLOT M (0.16): M's screen codes (numbers, or characters
; as PETSCII) straight into the screen, a vector as a row, a matrix's rows
; down from column X, row Y; colour C (else the ink); cut at the edges
f_plot: JSR took
        LDA AR
        STA PLM
        LDA AR+1
        STA PLM+1
        LDA AL
        STA AR
        LDA AL+1
        STA AR+1
        LDY #0
        LDA (AR),Y
        BEQ fpl1
        JMP domerr
fpl1:   JSR cntar
        LDA SCNT+1
        BNE fpl1a
        LDA SCNT
        CMP #2
        BEQ fpl1b
        CMP #3
        BEQ fpl1b
fpl1a:  JMP lenerr
fpl1b:  STA PLN
        JSR datar
        LDA #0
        STA SYI
fpl2:   LDY #4
fpl2a:  LDA (E2),Y
        STA RA,Y
        DEY
        BPL fpl2a
        JSR needw
        PHA
        LDA SYI
        ASL
        TAY
        PLA
        STA CARG,Y
        TXA
        STA CARG+1,Y
        JSR nexte2
        INC SYI
        LDA SYI
        CMP PLN
        BNE fpl2
.ifdef C128
        JSR ink_get             ; the colour: C, or the ink
.else
        LDA COLOR               ; the colour: C, or the ink
.endif
        LDX PLN
        CPX #3
        BNE fpl3
        LDA CARG+4
fpl3:   STA PLC
        LDA PLM                 ; M: its rows and columns
        STA AR
        LDA PLM+1
        STA AR+1
        LDY #0
        LDA (AR),Y
        CMP #2
        BNE fpl3a
        JMP domerr
fpl3a:  STA PLT
        LDA #1
        STA PRN
        STA PCN
        LDA #0
        STA PRN+1
        STA PCN+1
        INY
        LDA (AR),Y
        BEQ fpl5
        LDY #6                  ; a vector: one row
        CMP #1
        BEQ fpl4
        LDY #2
        LDA (AR),Y
        STA PRN
        INY
        LDA (AR),Y
        STA PRN+1
        INY
fpl4:   LDA (AR),Y
        STA PCN
        INY
        LDA (AR),Y
        STA PCN+1
fpl5:   JSR datar
        JMP fpfast
; the columns seen worked out once, then a row at a time
fpfast: LDX #1                  ; ESZ: an element's bytes
        LDA PLT
        BNE fpf0
        LDX #5
fpf0:   STX PESZ
        LDA PCN                 ; ROWB: a row's bytes
        STA PROWB
        LDA PCN+1
        STA PROWB+1
        CPX #1
        BEQ fpf1
        ASL PROWB
        ROL PROWB+1
        ASL PROWB
        ROL PROWB+1
        CLC
        LDA PROWB
        ADC PCN
        STA PROWB
        LDA PROWB+1
        ADC PCN+1
        STA PROWB+1
fpf1:   LDA #40                 ; the end: min(PCN, width-X)
.ifdef C128
        BIT qu_80
        BPL fpf1w
        LDA PLC                 ; (and the VDC's attribute for C)
        AND #15
        TAX
        LDA COLOR
        AND #$F0
        ORA vdctab,X
        STA PLC80
        LDA #80
fpf1w:
.endif
        SEC
        SBC CARG
        STA PCE
        LDA #0
        SBC CARG+1
        STA PCE+1
        BMI fpfx                ; (X past the right edge)
        LDA PCE+1
        CMP PCN+1
        BCC fpf2
        BNE fpf1a
        LDA PCE
        CMP PCN
        BCC fpf2
fpf1a:  LDA PCN
        STA PCE
        LDA PCN+1
        STA PCE+1
fpf2:   LDA #0                  ; the start: -X if X < 0
        STA PCS
        STA PCS+1
        LDA CARG+1
        BPL fpf3
        SEC
        LDA #0
        SBC CARG
        STA PCS
        LDA #0
        SBC CARG+1
        STA PCS+1
fpf3:   LDA PCS+1               ; nothing seen: PCS >= PCE
        CMP PCE+1
        BCC fpf4
        BNE fpfx
        LDA PCS
        CMP PCE
        BCC fpf4
fpfx:   JMP fpf9
fpf4:   LDA PCE                 ; (PCE - PCS <= 40: 8 bits from here)
        SEC
        SBC PCS
        STA PCK
        LDA PCS                 ; PSKIP: PCS elements' bytes
        STA PSKIP
        LDA PCS+1
        STA PSKIP+1
        LDA PESZ
        CMP #1
        BEQ fpf5
        ASL PSKIP
        ROL PSKIP+1
        ASL PSKIP
        ROL PSKIP+1
        CLC
        LDA PSKIP
        ADC PCS
        STA PSKIP
        LDA PSKIP+1
        ADC PCS+1
        STA PSKIP+1
fpf5:   CLC                     ; the first column seen: X + PCS
        LDA CARG
        ADC PCS
        STA PCOL
        LDA #0
        STA PRI
        STA PRI+1
fpr1:   LDA PRI                 ; each row
        CMP PRN
        BNE fpr2
        LDA PRI+1
        CMP PRN+1
        BNE fpr2
fpf9:   JSR emptynum
        LDA #1
        STA MSHY
        RTS
fpr2:   CLC
        LDA CARG+2
        ADC PRI
        TAX
        LDA CARG+3
        ADC PRI+1
        BEQ fpr2c
        JMP fpr8
fpr2c:  TXA
.ifdef C128
        BIT qu_80
        BPL fpr2a
        JMP fpvdc
fpr2a:
.endif
        LDY #0
        JSR rt_scrad
        BCC fpr2b
        JMP fpr8
fpr2b:  LDA PTR                 ; Z0: its colours
        STA Z0
        LDA PTR+1
        CLC
        ADC #>COLOFF
        STA Z0+1
        CLC                     ; Z1: the first element seen
        LDA E2
        ADC PSKIP
        STA Z1
        LDA E2+1
        ADC PSKIP+1
        STA Z1+1
        LDA PCK
        STA PCX
        LDY PCOL
fpr3:   STY PCY
        LDY #0
        LDA (Z1),Y
        LDX PLT
        CPX #1
        BNE fpr4
        JSR pet2scr
fpr4:   LDY PCY
        STA (PTR),Y
        LDA PLC
        STA (Z0),Y
        LDA Z1
        CLC
        ADC PESZ
        STA Z1
        BCC fpr5
        INC Z1+1
fpr5:   INY
        DEC PCX
        BNE fpr3
.ifdef C128
        JMP fpr8
; (128) a row on the VDC: its address set once, then the bytes one after
; another (the VDC counts on by itself), the codes, then the attributes
fpvdc:  LDY PCOL
        JSR rt_scrad
        BCS fpr8
        JSR vdc_at
        CLC
        LDA E2
        ADC PSKIP
        STA Z1
        LDA E2+1
        ADC PSKIP+1
        STA Z1+1
        LDA PCK
        STA PCX
fpv1:   LDY #0
        LDA (Z1),Y
        LDX PLT
        CPX #1
        BNE fpv2
        JSR pet2scr
fpv2:   LDX #31
        JSR vdc_set
        LDA Z1
        CLC
        ADC PESZ
        STA Z1
        BCC fpv3
        INC Z1+1
fpv3:   DEC PCX
        BNE fpv1
        JSR rt_coladr
        JSR vdc_at
        LDA PCK
        STA PCX
fpv4:   LDA PLC80
        LDX #31
        JSR vdc_set
        DEC PCX
        BNE fpv4
.endif
fpr8:   CLC                     ; the next row
        LDA E2
        ADC PROWB
        STA E2
        LDA E2+1
        ADC PROWB+1
        STA E2+1
        INC PRI
        BNE fpr9
        INC PRI+1
fpr9:   JMP fpr1
; PETSCII A -> its screen code
pet2scr: CMP #$FF
        BNE p2s1
        LDA #$5E
        RTS
p2s1:   CMP #$C0
        BCC p2s2
        EOR #$80
        RTS
p2s2:   CMP #$A0
        BCS p2s4
        CMP #$80
        BCS p2s3
        CMP #$60
        BCS p2s5
        CMP #$40
        BCC p2s9
p2s4:   SEC
        SBC #$40
        RTS
p2s3:   CLC
        ADC #$40
        RTS
p2s5:   SEC
        SBC #$20
p2s9:   RTS

; ---------------- the system functions of 0.15 ----------------
; files whole (QUAD-FREAD, QUAD-FWRITE: file 3, sequential), the drive
; (QUAD-DOS, QUAD-DS, QUAD-DM; rt.asm's rt_fopen, rt_dos), the clock, SYS,
; the screen read back, the sound's voice. A list of bytes: bytvec.
n_dm:   LDY #0                  ; QUAD-DM: the drive's last message, text
dm1:    LDA DOSMSG,Y
        BEQ dm2
        INY
        BNE dm1
dm2:    STY NCNT
        LDA #0
        STA NCNT+1
        LDA #1
        STA NT
        JSR newvec
        JSR datav
        LDY #0
dm3:    CPY NCNT
        BEQ dm9
        LDA DOSMSG,Y
        STA (EP),Y
        INY
        BNE dm3
dm9:    RTS
n_ts:   JSR rt_clk              ; QUAD-TS: hours, minutes, seconds
        LDA #3
        LDX #<CLKH
        LDY #>CLKH
        JMP bytvec
n_wa:   JSR wafree
.ifdef C128
        JSR ldint               ; (bank 1: more than 32767, unsigned)
        LDA #0
        STA RA+2
        STA RA+3
        JMP scalara
.else
        JMP sysret
.endif
n_pos:  SEC                     ; QUAD-POS: the cursor's row and column
        JSR PLOT
        STX OUTB
        STY OUTB+1
        LDA #2
        BEQ lb_27
        JMP bvout
lb_27:
n_getk: JSR rt_brk              ; QUAD-GETKEY: a key, waited for
        JSR GETIN
        BEQ n_getk
        JMP sysb
n_cols: LDA PF_BORDER           ; QUAD-COLORS: the border, the screen, the ink
        AND #15
        STA OUTB
.ifdef C128
        JSR pap_get             ; (as the VIC's colours on either screen)
        STA OUTB+1
        JSR ink_get
.else
        LDA PF_BG
        AND #15
        STA OUTB+1
        LDA COLOR
        AND #15
.endif
        STA OUTB+2
        LDA #3
bvout:  LDX #<OUTB
        LDY #>OUTB
; a list of A numbers, the bytes at X/Y -> AV
bytvec: STX Z0
        STY Z0+1
        STA NCNT
        LDA #0
        STA NCNT+1
        STA NT
        STA BVI
        JSR newvec
        JSR datav
bv1:    LDY BVI
        CPY NCNT
        BEQ dm9
        LDA (Z0),Y
        LDX #0
        JSR ldint
        JSR stev
        JSR nextep
        INC BVI
        BNE bv1
m_clock: LDA IA                 ; QUAD-CLOCK H M S
        STA CLKH
        LDA IA+2
        STA CLKM
        LDA IA+4
        STA CLKS
        JMP rt_clkset
m_vol:  AND #15                 ; QUAD-VOLUME 0-15 (A: the argument)
        STA SVOL
        STA SID+24
        RTS
m_wave: AND #$F0                ; QUAD-WAVE 16 32 64 128
        STA SWAV
        LDA #8                  ; (the pulse: half)
        LDX SVOF
        STA SID+3,X
        RTS
m_voice: TAX                    ; QUAD-VOICE 1-3
        DEX
        CPX #3
        BCS m_bad
        LDA m_vof,X
        STA SVOF
        RTS
m_vof:  .byte 0,7,14
m_rvs:  STA RVS                 ; QUAD-RVS 1: reversed to the end of the line
        RTS
m_sys:  STA SYSAD               ; QUAD-SYS ADDRESS A X Y -> A X Y P
        STX SYSAD+1
        LDA IA+2
        STA SYSR
        LDA IA+4
        STA SYSR+1
        LDA IA+6
        STA SYSR+2
.ifdef C128
        JSR m_sysk              ; (the KERNAL's ROM in meanwhile)
.else
        JSR rt_sys
.endif
        LDA #4
        LDX #<SYSR
        LDY #>SYSR
        JMP bytvec
.ifdef C128
m_sysk: PHA
        JSR kgin
        JSR rt_sys
        JMP kgout
.endif
m_scr:  LDA IA+1                ; QUAD-SCREEN X Y -> the screen code, its colour
        ORA IA+3
        BEQ lb_25
        JMP m_bad
lb_25:
        LDA IA+2
        LDY IA
        JSR rt_scrad
        BCS m_bad
.ifdef C128
        JSR scr_ld              ; (either screen)
        STA OUTB
        JSR rt_coladr
        JSR col_ld
.else
        LDA (PTR),Y
        STA OUTB
        JSR rt_coladr
        LDA (PTR),Y
        AND #15
.endif
        STA OUTB+1
        LDA #2
        BEQ lb_28
        JMP bvout
lb_28:
m_bad:  JMP domerr
; the text functions (A the id): QUAD-FREAD 'NAME', QUAD-DOS 'S0:NAME'
systxt: CMP #28
        BCC f_fread
        BEQ f_dos
        JMP synerr
sysdy:  LDY #1                  ; 'NAME' QUAD-FWRITE VALUE
        LDA (FP),Y
        CMP #29
        BEQ f_fwrite
        CMP #15
        BNE sdy9
        JMP f_plot
sdy9:   JMP synerr
f_dos:  LDX #0                  ; the command, its answer's number
        JSR argtxt
        LDY #3
        JSR cps
        JSR fpre
        JSR rt_dos
fdone:  STA FERR
        JSR fpost
        LDA FERR
        JMP sysb
f_fwrite: LDA #1                ; (its answer, the drive's number, not shown)
        STA MSHY
        LDA AR                  ; the value, as it would be shown, to "@0:NAME,S,W"
        STA AV
        LDA AR+1
        STA AV+1
        LDA AL
        STA AR
        LDA AL+1
        STA AR+1
        LDX #0
        LDY #0
        JSR cps
        JSR argtxt
        LDY #9
        JSR cps
        JSR fpre
        LDA #3
        JSR rt_fopen
        BNE fdone
        LDA #3
        JSR rt_fout
        JSR pvalue
        JSR READST
        STA FST
        JSR CLRCHN
        LDA #3
        JSR rt_fclose           ; (0.17: at 1 MHz, rt.asm)
        JSR rt_dst
        JMP fdone
f_fread: LDX #0                 ; the text of "NAME,S,R" (no last RETURN);
        JSR argtxt              ;  empty when it cannot be read (QUAD-DS)
        LDY #4
        JSR cps
        JSR fpre
        LDA #3
        JSR rt_fopen
        STA FERR
        LDA #0
        STA NCNT
        STA NCNT+1
        STA FCNT
        STA FCNT+1
        LDA #1
        STA NT
        JSR newvec
        LDA FERR
        BNE fr8
        LDA #3
        JSR rt_fin
fr1:    JSR CHRIN
        PHA
        JSR READST
        STA FST
        AND #$BF
        BEQ fr2
        PLA
        JMP fr8
fr2:    LDA #1
        LDX #0
        JSR talloc
        PLA
        LDY #0
        STA (AP),Y
        INC FCNT
        BNE fr3
        INC FCNT+1
fr3:    BIT FST
        BVC fr1
        CMP #13
        BNE fr8
        LDA FCNT
        BNE fr4
        DEC FCNT+1
fr4:    DEC FCNT
fr8:    LDY #2
        JSR putc
        LDY #6
        JSR putc
; fpost: file 3 closed, and the command channel when APL had not opened it
fpost:  LDA C15
        BNE fp1
        JMP rt_fclall
fp1:    JSR CLRCHN
        LDA #3
        JMP rt_fclose
putc:   LDA FCNT
        STA (AV),Y
        INY
        LDA FCNT+1
        STA (AV),Y
        RTS
; fpre: rt.asm's drive APL's, its command channel open when APL's is
fpre:   LDA DEV
        STA FA
        LDA C15
        LSR
        ROR
        STA D15
        RTS
; argtxt: the text AR (up to 34 characters) to STBUF from X
argtxt: STX ATX
        LDY #0
        LDA (AR),Y
        CMP #1
        BEQ lb_26
        JMP m_bad
lb_26:
        JSR cntar
        CPX #0
        BNE at8
        CMP #35
        BCS at8
        JSR datar
        LDX ATX
        LDY #0
at1:    CPY SCNT
        BEQ at9
        LDA (E2),Y
        STA STBUF,X
        INX
        INY
        BNE at1
at8:    JMP lenerr
; cps: the text at sfx+Y to STBUF from X (X stays at its 0); PTR = STBUF
cps:    LDA sfx,Y
        STA STBUF,X
        BEQ cps9
        INX
        INY
        BNE cps
cps9:   LDA #<STBUF
        STA PTR
        LDA #>STBUF
        STA PTR+1
at9:    RTS
sfx:    .byte "@0:",0,",S,R",0,",S,W",0

; QUAD: a line typed, evaluated
quadin: JSR rt_prs
        .byte C_QUAD,":",13,0
        JSR readin
        JMP evaltext
; QUOTE-QUAD: a line typed, as characters
qquadin: JSR readin
        LDA XL
        STA NCNT
        LDA #0
        STA NCNT+1
        LDA #1
        STA NT
        JSR newvec
        JSR datav
        LDY #0
qq1:    CPY XL
        BEQ qq9
        LDA IBUF2,Y
        STA (EP),Y
        INY
        JMP qq1
qq9:    RTS
readin: LDX #0
rdi1:   STX GLX
        JSR CHRIN
        LDX GLX
        CMP #13
        BEQ rdi2
        CPX #88
        BCS rdi1
        STA IBUF2,X
        INX
        JMP rdi1
rdi2:
        LDA #13                 ; the KERNAL does not echo RETURN (BASIC prints it)
        JSR CHROUT
        STX XL
        LDA #<IBUF2
        STA XT
        LDA #>IBUF2
        STA XT+1
        RTS

; ---------------- one line: its statements, each result shown ----------------
execline: TSX
        STX ASP
        STX SPTOP
        LDA #<ARENA
        STA LOCTOP
        LDA #>ARENA
        STA LOCTOP+1
        LDA #0
        STA FRM
        STA SPP
        STA SPP+1
        LDA ESP
        STA ESP0
        LDA #<ARENA
        STA TTOP
        LDA #>ARENA
        STA TTOP+1
        LDA #0
        STA DEPTH
        STA LOCBASE
        LDA #$FF
        STA FXLB
        JSR droplocals
.ifndef C128
        ; the workspace gathered when it is three quarters full
        LDA VTOP+1
        CMP #>VCOMPACT
        BCC el0
        JSR compact
.endif
el0:    JSR tokenize
        LDA TEND
        STA FULL
el1:    LDA TI
        CMP FULL
        BCC el2
        CLC
        RTS
el2:    JSR stmtrange
        LDA SCOL
        CMP #$FF
        BEQ el3
        JMP synerr
el3:    LDA SEND
        STA TEND
        JSR expr
        JSR stmtend
        LDA SHY
        BNE el4
        JSR pvalue
el4:    LDX SEND
        INX
        STX TI
        LDA FULL
        STA TEND
        JMP el1
