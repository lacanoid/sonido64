; ===================================================================
; RUN64 APL, part 2: the evaluator and the primitives
; ===================================================================
; the evaluator's own stack of words (arguments, functions)
epush:  LDY ESP
        CPY #254
        BCC ep1
        JMP wsfull
ep1:    STA ESTK,Y
        TXA
        STA ESTK+1,Y
        INY
        INY
        STY ESP
        RTS
epop:   LDY ESP
        DEY
        DEY
        STY ESP
        LDA ESTK+1,Y
        TAX
        LDA ESTK,Y
        RTS

; ---------------- expressions, right to left ----------------
expr:   JSR chkstk
        JSR tkat
        JSR isend
        BCC ex0
        JMP synerr
ex0:    JSR tkat
        CMP #TT_NAME
        BNE ex1
        JSR tknext
        CMP #TT_ASSIGN
        BNE ex1
        JMP assign
ex1:    JSR tkat
        CMP #TT_QUAD
        BNE ex2
        JSR tknext
        CMP #TT_ASSIGN
        BNE ex2
        INC TI
        INC TI
        JSR expr
        JSR pvalue
        LDA #1
        STA SHY
        RTS
ex2:    JSR isfunc
        BCC exdy
        LDA TTOP                ; the arena's mark: what is made from here on goes
        LDX TTOP+1
        JSR epush
        JSR pfunc
        LDA FP
        LDX FP+1
        JSR epush
        JSR expr
        JSR epop
        STA FP
        STX FP+1
        LDA AV
        STA AR
        LDA AV+1
        STA AR+1
        LDA #0
        STA AL+1
        STA MSHY
        JSR monadw
        LDA MSHY
        STA SHY
        JMP freeto
; an operand, then maybe a function and its right argument: as APL
; does it, the right argument first, then the operand on the left
exdy:   LDA TI
        STA XS0
        JSR skipopnd
        JSR tkat
        JSR isend
        BCC ex3
        LDA TI                  ; just a value
        PHA
        LDA XS0
        STA TI
        JSR poperand
        PLA
        CMP TI
        BEQ ex2a
        JMP synerr
ex2a:   RTS
ex3:    LDA TTOP
        LDX TTOP+1
        JSR epush
        LDA XS0
        LDX #0
        JSR epush
        JSR isfunc
        BCS ex4
        JMP synerr
ex4:    JSR pfunc
        LDA FP
        LDX FP+1
        JSR epush
        JSR expr
        JSR epop
        STA FP
        STX FP+1
        JSR epop                ; the operand's place
        STA XS0
        LDA AV
        LDX AV+1
        JSR epush
        LDA FP
        LDX FP+1
        JSR epush
        LDA TI
        LDX TEND
        JSR epush
        LDA XS0
        STA TI
        JSR poperand
        JSR epop
        STA TI
        STX TEND
        JSR epop
        STA FP
        STX FP+1
        JSR epop
        STA AR
        STX AR+1
        LDA AV
        STA AL
        LDA AV+1
        STA AL+1
        LDA #0
        STA MSHY
        JSR dyadw
        LDA MSHY
        STA SHY
; the result kept at the mark, the rest given back (not below a local's value)
freeto: JSR epop
        STA Z1
        STX Z1+1
        LDA LOCTOP+1
        CMP Z1+1
        BCC ft2
        BNE ft1
        LDA LOCTOP
        CMP Z1
        BCC ft2
ft1:    LDA LOCTOP
        STA Z1
        LDA LOCTOP+1
        STA Z1+1
ft2:    JMP keepres
; does an operand start here? (C set)
isopnd: JSR tkat
        LDX #opn_n-1
io1:    CMP opntab,X
        BEQ io2
        DEX
        BPL io1
        CLC
        RTS
io2:    SEC
        RTS
opntab: .byte TT_NUM,TT_LP,TT_STR,TT_NAME,TT_ALPHA,TT_OMEGA,TT_ZILDE,TT_QUAD,TT_QQUAD
opn_n = 9
; past an operand, without evaluating it
skipopnd: JSR tkat
        CMP #TT_NUM
        BNE so2
so1:    INC TI
        JSR tkat
        CMP #TT_NUM
        BEQ so1
        JMP so8
so2:    CMP #TT_LP
        BNE so3
        JSR skipgrp
        JMP so8
so3:    CMP #TT_SYS
        BEQ so4
        CMP #TT_STR
        BEQ so4
        CMP #TT_NAME
        BEQ so4
        CMP #TT_ALPHA
        BEQ so4
        CMP #TT_OMEGA
        BEQ so4
        CMP #TT_ZILDE
        BEQ so4
        CMP #TT_QUAD
        BEQ so4
        CMP #TT_QQUAD
        BEQ so4
        JMP synerr
so4:    INC TI
so8:    JSR tkat
        CMP #TT_LB
        BNE so9
        JSR skipgrp
        JMP so8
so9:    RTS
; past ( ... ) or [ ... ], nested
skipgrp: LDA #0
        STA SGD
sg_1:   JSR tkat
        CMP #TT_END
        BEQ sg_9
        CMP #TT_LP
        BEQ sg_in
        CMP #TT_LB
        BEQ sg_in
        CMP #TT_RP
        BEQ sg_out
        CMP #TT_RB
        BEQ sg_out
        INC TI
        JMP sg_1
sg_in:  INC SGD
        INC TI
        JMP sg_1
sg_out: INC TI
        DEC SGD
        BNE sg_1
sg_9:   RTS
; NAME <- expression
assign: JSR tkat
        JSR tkinfo
        LDA XT
        LDX XT+1
        JSR epush
        LDA TKA
        LDX #0
        JSR epush
        INC TI
        INC TI
        JSR tkat
        CMP #TT_DFN
        BNE asx
        JSR tknext
        JSR isend
        BCC asx
        JSR mkfnarr
        JMP asy
asx:    JSR expr
asy:    JSR epop
        STA NL
        JSR epop
        STA NP
        STX NP+1
        LDA DEPTH
        BEQ as2
        JSR setlocal
        JMP as3
as2:    JSR setglobal
        LDA #1                  ; (0.24) not saved (nmleave)
        STA WSCH
as3:    LDA #1
        STA SHY
        RTS
; does a function start at TI? (C set)
isfunc: JSR tkat
        CMP #TT_PRIM
        BEQ if1
        CMP #TT_SLASH
        BEQ if1
        CMP #TT_BSLASH
        BEQ if1
        CMP #TT_JOT
        BEQ if1
        CMP #TT_DFN
        BEQ if1
        CMP #TT_DEL
        BEQ if1
        CMP #TT_SYS
        BNE if2
        JSR tkid
        CMP #11                 ; CLS, KEY, TI ... COLORS take no argument
        BCS if1
        CLC
        RTS
if2:    CMP #TT_NAME
        BNE if0
        JSR tkinfo
        LDA XT
        STA NP
        LDA XT+1
        STA NP+1
        LDA TKA
        STA NL
        JSR findsym
        BCC if0
.ifdef C128
        LDY #18                 ; in bank 1: data, not a function
        LDA (SYMP),Y
        CMP #2
        BEQ if0
        BCS if1                 ; (3: a function's text there)
.endif
        LDY #16
        LDA (SYMP),Y
        STA Z0
        INY
        LDA (SYMP),Y
        STA Z0+1
        LDY #0
        LDA (Z0),Y
        CMP #2
        BNE if0
if1:    SEC
        RTS
if0:    CLC
        RTS
; a function's description (6 bytes): kind, code, pointer
mkfunc: STA MKK
        STX MKC
        LDA FP
        PHA
        LDA FP+1
        PHA
        LDA #6
        LDX #0
        JSR talloc
        LDY #0
        LDA MKK
        STA (AP),Y
        INY
        LDA MKC
        STA (AP),Y
        PLA
        LDY #3
        STA (AP),Y
        PLA
        DEY
        STA (AP),Y
.ifdef C128
        LDY #4                  ; its name + 1, when it is a global one
        LDA #0
        STA (AP),Y
.endif
        LDA AP
        STA FP
        LDA AP+1
        STA FP+1
        RTS
pfunc:  JSR tkat
        CMP #TT_JOT
        BNE pf1
        INC TI                  ; JOT . f : the outer product
        JSR tkat
        CMP #TT_DOT
        BEQ lb_10
        JMP pfsyn
lb_10:
        INC TI
        JSR tkat
        CMP #TT_PRIM
        BEQ lb_11
        JMP pfsyn
lb_11:
        JSR tkinfo
        INC TI
        LDA #K_OUTER
        LDX TKA
        JSR mkfunc
        JMP pfops
pfsyn:  JMP synerr
pf1:    CMP #TT_SLASH
        BNE pf2
        INC TI
        LDA #K_COMP
        LDX #0
        JSR mkfunc
        JMP pfops
pf2:    CMP #TT_BSLASH
        BNE pf3
        JMP domerr
pf3:    CMP #TT_PRIM
        BNE pf4
        JSR tkinfo
        INC TI
        LDA #K_PRIM
        LDX TKA
        JSR mkfunc
        JMP pfops
pf4:    CMP #TT_DFN
        BNE pf5
        JSR tkinfo
        INC TI
        LDA XT
        STA FP
        LDA XT+1
        STA FP+1
        LDA #K_DFN
        LDX TKA
        JSR mkfunc
        JMP pfops
pf5:    CMP #TT_DEL
        BNE pf6
        LDA DEPTH
        BNE pf5a
        JMP synerr
pf5a:   INC TI
        LDA CURDFN
        STA FP
        LDA CURDFN+1
        STA FP+1
        LDA #K_DFN
        LDX CURDL
        JSR mkfunc
.ifdef C128
        LDA CURFN
        LDY #4
        STA (FP),Y
.endif
        JMP pfops
pf6:    CMP #TT_SYS
        BNE pf7
        JSR tkid
        INC TI
        TAX
        LDA #K_SYS
        JSR mkfunc
        JMP pfops
pf7:    JSR tkinfo              ; a name bound to a function
        LDA XT
        STA NP
        LDA XT+1
        STA NP+1
        LDA TKA
        STA NL
        JSR getvar
        INC TI
        CLC
        LDA AV
        ADC #8
        STA FP
        LDA AV+1
        ADC #0
        STA FP+1
        LDY #6
        LDA (AV),Y
        TAX
        LDA #K_DFN
        JSR mkfunc
.ifdef C128
        LDY #18
        LDA (SYMP),Y
        CMP #3
        BNE pf8
        LDX SYMI
        INX
        TXA
        LDY #4
        STA (FP),Y
pf8:
.endif
; the operators that follow: / reduce, \ scan, . g inner product
pfops:  JSR tkat
        CMP #TT_SLASH
        BNE po1
        INC TI
        LDA #K_REDUCE
        LDX #0
        JSR mkfunc
        JMP pfops
po1:    CMP #TT_BSLASH
        BNE po2
        INC TI
        LDA #K_SCAN
        LDX #0
        JSR mkfunc
        JMP pfops
po2:    CMP #TT_DOT
        BNE po9
        INC TI
        JSR tkat
        CMP #TT_PRIM
        BEQ lb_12
        JMP pfsyn
lb_12:
        JSR tkinfo
        INC TI
        LDA #K_INNER
        LDX TKA
        JSR mkfunc
        JMP pfops
po9:    RTS

; ---------------- operands ----------------
nm_alpha: .byte C_ALPHA
nm_omega: .byte C_OMEGA
poperand: JSR tkat
        CMP #TT_NUM
        BNE pop2
        JMP strand
pop2:   CMP #TT_STR
        BNE pop3
        JMP strlit
pop3:   CMP #TT_NAME
        BNE pop4
        JSR tkinfo
        LDA XT
        STA NP
        LDA XT+1
        STA NP+1
        LDA TKA
        STA NL
        JSR getvar
        LDY #0
        LDA (AV),Y
        CMP #2
        BNE pop3a
        JMP synerr
pop3a:  INC TI
        JMP poidx
pop4:   CMP #TT_ALPHA
        BNE pop5
        LDA #<nm_alpha
        LDX #>nm_alpha
        JMP pop4a
pop5:   CMP #TT_OMEGA
        BNE pop6
        LDA #<nm_omega
        LDX #>nm_omega
pop4a:  STA NP
        STX NP+1
        LDA #1
        STA NL
        JSR getvar
        INC TI
        JMP poidx
pop6:   CMP #TT_ZILDE
        BNE pop7
        INC TI
        JSR emptynum
        JMP poidx
pop7:   CMP #TT_LP
        BNE pop8
        INC TI
        JSR expr
        JSR tkat
        CMP #TT_RP
        BEQ pop7a
        JMP synerr
pop7a:  INC TI
        JMP poidx
pop8:   CMP #TT_QUAD
        BNE pop9
        INC TI
        JSR quadin
        JMP poidx
pop9:   CMP #TT_QQUAD
        BNE pop10
        INC TI
        JSR qquadin
        JMP poidx
pop10:  CMP #TT_SYS
        BNE pop11
        JSR tkid
        INC TI
        JSR sysnil
        JMP poidx
pop11:  JMP synerr
poidx:  JSR tkat
        CMP #TT_LB
        BNE pox9
        JSR index
        JMP poidx
pox9:   LDA #0
        STA SHY
        RTS
emptynum: LDA #0
        STA NT
        STA ND0
        STA ND0+1
        STA ND1
        STA ND1+1
        LDA #1
        STA NR
        JMP newarr
; numbers side by side: a vector (one alone: a scalar)
strand: LDA TI
        STA SI
        LDA #0
        STA STN
st1:    JSR tkat
        CMP #TT_NUM
        BNE st2
        INC TI
        INC STN
        JMP st1
st2:    LDA SI
        STA TI
        LDA #0
        STA NT
        STA ND0+1
        STA ND1
        STA ND1+1
        LDA STN
        STA ND0
        LDA #0
        LDX STN
        CPX #1
        BEQ st3
        LDA #1
st3:    STA NR
        JSR newarr
        JSR datav
st4:    LDA STN
        BEQ st9
        JSR tkat
        JSR tkinfo
        JSR parsenum
        JSR stev
        JSR nextep
        INC TI
        DEC STN
        JMP st4
st9:    JMP poidx
; 'TEXT' (two quotes inside are one)
strlit: JSR tkinfo
        LDY #0
        LDX #0
sr1:    CPY TKA
        BEQ sr3
        LDA (XT),Y
        INY
        CMP #39
        BNE sr2
        INY
sr2:    INX
        JMP sr1
sr3:    STX ND0
        LDA #0
        STA ND0+1
        STA ND1
        STA ND1+1
        LDA #1
        STA NT
        LDA #0
        CPX #1
        BEQ sr4
        LDA #1
sr4:    STA NR
        JSR newarr
        JSR datav
        LDY #0
        LDX #0
sr5:    CPY TKA
        BEQ sr7
        LDA (XT),Y
        INY
        CMP #39
        BNE sr6
        INY
sr6:    STY SI
        LDY #0
        STA (EP),Y
        LDY SI
        INC EP
        BNE sr5
        INC EP+1
        JMP sr5
sr7:    INC TI
        JMP poidx

; X[I] and M[I;J] (an index left out: all of them)
index:  LDA AV
        LDX AV+1
        JSR epush
        INC TI
        LDA #0
        STA SN
ix1:    JSR tkat
        CMP #TT_SEMI
        BEQ ix2
        CMP #TT_RB
        BEQ ix2
        JSR expr
        LDA AV
        LDX AV+1
        JMP ix3
ix2:    LDA #0
        TAX
ix3:    JSR epush
        INC SN
        JSR tkat
        INC TI
        CMP #TT_SEMI
        BEQ ix1
        CMP #TT_RB
        BEQ ix4
        JMP synerr
ix4:    LDA SN
        CMP #2
        BEQ ix5
        CMP #1
        BEQ ix4a
        JMP rnkerr
ix4a:   JSR epop                ; one index
        STA IXJ
        STX IXJ+1
        LDA #0
        STA IXI+1
        JMP ix6
ix5:    JSR epop
        STA IXJ
        STX IXJ+1
        JSR epop
        STA IXI
        STX IXI+1
ix6:    JSR epop
        STA AR
        STX AR+1
        LDY #1
        LDA (AR),Y
        CMP SN
        BEQ ix7
        CMP #0
        BNE ix6a
        LDA SN
        CMP #1
        BEQ ix7                 ; a scalar, as a vector of one
ix6a:   JMP rnkerr
ix7:    JSR ixfast              ; V[I], I small numbers: a byte at a time
        BCS ix7a
        RTS
ix7a:   LDA IXJ                 ; (else the indices as numbers)
        STA AV
        LDA IXJ+1
        STA AV+1
        BEQ ix7b
        JSR widenav
        LDA AV
        STA IXJ
        LDA AV+1
        STA IXJ+1
ix7b:   LDA IXI
        STA AV
        LDA IXI+1
        STA AV+1
        BEQ ix7c
        JSR widenav
        LDA AV
        STA IXI
        LDA AV+1
        STA IXI+1
ix7c:   ; rows: IXI over d0 (when two), columns: IXJ over the last axis
        LDY #1
        LDA (AR),Y
        CMP #2
        BEQ ix8
        LDA #1
        STA IROWS
        LDA #0
        STA IROWS+1
        LDY #6
        LDA (AR),Y
        STA ICOLS
        INY
        LDA (AR),Y
        STA ICOLS+1
        JMP ix9
ix8:    LDY #2
        LDA (AR),Y
        STA IROWS
        INY
        LDA (AR),Y
        STA IROWS+1
        LDY #4
        LDA (AR),Y
        STA ICOLS
        INY
        LDA (AR),Y
        STA ICOLS+1
ix9:    ; the result's shape
        LDA #0
        STA NR
        LDA #1
        STA ND0
        STA ND1
        LDA #0
        STA ND0+1
        STA ND1+1
        LDA SN
        CMP #2
        BNE ixa
        LDA IXI+1
        BNE ixa1
        LDA IROWS               ; all the rows
        STA IRN
        STA ND0
        LDA IROWS+1
        STA IRN+1
        STA ND0+1
        INC NR
        JMP ixa
ixa1:   LDA IXI
        STA Z0
        LDA IXI+1
        STA Z0+1
        JSR idxchk
        JSR cntof
        STA IRN
        STX IRN+1
        LDY #1
        LDA (Z0),Y
        BEQ ixa
        LDA IRN
        STA ND0
        LDA IRN+1
        STA ND0+1
        INC NR
ixa:    LDA SN
        CMP #2
        BEQ ixa2
        LDA #1
        STA IRN
        LDA #0
        STA IRN+1
ixa2:   LDA IXJ+1
        BNE ixb1
        LDA ICOLS
        STA ICN
        LDA ICOLS+1
        STA ICN+1
        JMP ixb2
ixb1:   LDA IXJ
        STA Z0
        LDA IXJ+1
        STA Z0+1
        JSR idxchk
        JSR cntof
        STA ICN
        STX ICN+1
        LDY #1
        LDA (Z0),Y
        BEQ ixb3
ixb2:   LDX NR
        LDA ICN
        LDY ICN+1
        CPX #0
        BNE ixb2a
        STA ND0
        STY ND0+1
        JMP ixb2b
ixb2a:  STA ND1
        STY ND1+1
ixb2b:  INC NR
ixb3:   LDY #0
        LDA (AR),Y
        STA NT
        JSR newarr
        JSR datav
        ; each row r, each column c: AR[r;c]
        LDA #0
        STA IRK
        STA IRK+1
ixc1:   LDA IRK
        CMP IRN
        BNE ixc2
        LDA IRK+1
        CMP IRN+1
        BNE ixc2
        RTS
ixc2:   LDA SN
        CMP #2
        BEQ ixc2a
        LDA #0
        TAX
        JMP ixc2c
ixc2a:  LDA IXI+1
        BNE ixc2b
        LDA IRK
        LDX IRK+1
        JMP ixc2c
ixc2b:  LDA IXI
        LDX IXI+1
        LDY IRK
        STY IKK
        LDY IRK+1
        STY IKK+1
        JSR idxget
        LDX IROWS
        LDY IROWS+1
        JSR idxrange
ixc2c:  STA IRV
        STX IRV+1
        LDA #0
        STA ICK
        STA ICK+1
ixc3:   LDA ICK
        CMP ICN
        BNE ixc4
        LDA ICK+1
        CMP ICN+1
        BNE ixc4
        INC IRK
        BNE ixc1
        INC IRK+1
        JMP ixc1
ixc4:   LDA IXJ+1
        BNE ixc4a
        LDA ICK
        LDX ICK+1
        JMP ixc4b
ixc4a:  LDA ICK
        STA IKK
        LDA ICK+1
        STA IKK+1
        LDA IXJ
        LDX IXJ+1
        JSR idxget
        LDX ICOLS
        LDY ICOLS+1
        JSR idxrange
ixc4b:  STA ICV
        STX ICV+1
        ; element (IRV*ICOLS + ICV) of AR -> EP
        LDA IRV
        STA ND0
        LDA IRV+1
        STA ND0+1
        LDA ICOLS
        STA ND1
        LDA ICOLS+1
        STA ND1+1
        JSR mul16
        CLC
        LDA NCNT
        ADC ICV
        PHA
        LDA NCNT+1
        ADC ICV+1
        TAX
        PLA
        JSR elemar
        JSR copyel
        INC ICK
        BEQ lb_14
        JMP ixc3
lb_14:
        INC ICK+1
        JMP ixc3
; V[I]: V a vector of characters or small numbers, I a vector of small
; numbers -> AV, C clear (C set: not this way)
ixfast: LDA SN
        CMP #1
        BNE ixf9
        LDA IXJ+1
        BEQ ixf9
        STA Z0+1
        LDA IXJ
        STA Z0
        LDY #0
        LDA (Z0),Y
        CMP #3
        BNE ixf9
        INY
        LDA (Z0),Y
        CMP #1
        BNE ixf9
        LDA (AR),Y
        CMP #1
        BNE ixf9
        DEY
        LDA (AR),Y
        STA NT
        BEQ ixf9
        CMP #2
        BEQ ixf9
        JSR cntof               ; the result: I's length
        STA NCNT
        STX NCNT+1
        JSR newvec
        JSR datav
        JSR datar
        LDY #6                  ; V's length
        LDA (AR),Y
        STA ICOLS
        INY
        LDA (AR),Y
        STA ICOLS+1
        CLC
        LDA IXJ
        ADC #8
        STA E1
        LDA IXJ+1
        ADC #0
        STA E1+1
ixf1:   LDA NCNT
        ORA NCNT+1
        BNE ixf2
        CLC
        RTS
ixf9:   SEC
        RTS
ixf2:   LDY #0
        LDA (E1),Y              ; 1..length
        BEQ ixf8
        STA IRT
        LDA ICOLS+1
        BNE ixf3
        LDA ICOLS
        CMP IRT
        BCC ixf8
ixf3:   LDY IRT
        DEY
        LDA (E2),Y              ; (V up to 256: the index's byte)
        LDY #0
        STA (EP),Y
        INC E1
        BNE ixf4
        INC E1+1
ixf4:   INC EP
        BNE ixf5
        INC EP+1
ixf5:   LDA NCNT
        BNE ixf6
        DEC NCNT+1
ixf6:   DEC NCNT
        JMP ixf1
ixf8:   JMP idxerr
; an index array: numbers, rank 1 or 0
idxchk: LDY #0
        LDA (Z0),Y
        BEQ ic1
        JMP domerr
ic1:    LDY #1
        LDA (Z0),Y
        CMP #2
        BCC ic2
        JMP rnkerr
ic2:    RTS
; the element IKK of the index array A/X, as a whole number -> A/X
idxget: STA Z0
        STX Z0+1
        CLC
        LDA Z0
        ADC #8
        STA Z1
        LDA Z0+1
        ADC #0
        STA Z1+1
        LDA IKK
        LDX IKK+1
        LDY #0
        JSR datasize
        CLC
        ADC Z1
        STA Z1
        TXA
        ADC Z1+1
        STA Z1+1
        LDY #4
ig1:    LDA (Z1),Y
        STA RA,Y
        DEY
        BPL ig1
        JSR needint
        STA IRA
        STX IRA+1
        RTS
; 1..X/Y -> 0..X/Y-1, else INDEX ERROR
idxrange: STX IRT
        STY IRT+1
        LDA IRA
        ORA IRA+1
        BNE ir1
        JMP idxerr
ir1:    LDA RR+1                ; (rint left the number in RR too: A/X)
        LDA IRA
        SEC
        SBC #1
        STA IRA
        LDA IRA+1
        SBC #0
        STA IRA+1
        BCS ir2
        JMP idxerr
ir2:    LDA IRA
        CMP IRT
        LDA IRA+1
        SBC IRT+1
        BCC ir3
        JMP idxerr
ir3:    LDA IRA
        LDX IRA+1
        RTS
; E2 = AR's element A/X
elemar: STA Z1
        STX Z1+1
        LDY #0
        LDA (AR),Y
        TAY
        LDA Z1
        LDX Z1+1
        JSR datasize
        STA Z1
        STX Z1+1
        CLC
        LDA AR
        ADC #8
        STA E2
        LDA AR+1
        ADC #0
        STA E2+1
        CLC
        LDA E2
        ADC Z1
        STA E2
        LDA E2+1
        ADC Z1+1
        STA E2+1
        RTS
; the element at E2 (of AR's type) -> EP (of AV's), EP on
copyel: LDY #0
        LDA (AR),Y
        BNE ce2
        LDY #4
ce1:    LDA (E2),Y
        STA (EP),Y
        DEY
        BPL ce1
        JMP nextep
ce2:    LDY #0
        LDA (E2),Y
        STA (EP),Y
        JMP nextep

; ---------------- applying functions ----------------
monad:  LDY #0
        LDA (FP),Y
        BNE mo2
        INY
        LDA (FP),Y
        STA SCODE
        CMP #20
        BCS mo1
        JMP smon
mo1:    SEC
        SBC #20
        ASL
        TAX
        LDA montab,X
        STA JV
        LDA montab+1,X
        STA JV+1
        JMP (JV)
mo2:    CMP #K_REDUCE
        BNE mo3
        JMP reduce
mo3:    CMP #K_SCAN
        BNE mo4
        JMP scan
mo4:    CMP #K_DFN
        BNE mo5
        JMP calldfn
mo5:    CMP #K_SYS
        BNE mo6
        JMP sysmon
mo6:    JMP synerr
montab: .word f_iota,f_shape,f_ravel,f_rev,f_trans,f_first,synerr,f_ravel
        .word f_gup,f_gdn,f_fmt,f_exec
dyad:   LDY #0
        LDA (FP),Y
        BNE dy2
        INY
        LDA (FP),Y
        STA SCODE
        CMP #P_QUERY
        BNE dy0
        JMP f_deal
dy0:    CMP #P_TILDE
        BNE dy0a
        JMP f_without
dy0a:   CMP #20
        BCS dy1
        JMP sdy
dy1:    SEC
        SBC #20
        ASL
        TAX
        LDA dyatab,X
        STA JV
        LDA dyatab+1,X
        STA JV+1
        JMP (JV)
dy2:    CMP #K_OUTER
        BNE dy3
        JMP outer
dy3:    CMP #K_INNER
        BNE dy4
        JMP inner
dy4:    CMP #K_DFN
        BNE dy5
        JMP calldfn
dy5:    CMP #K_COMP
        BNE dy6
        JMP f_comp
dy6:    CMP #K_SYS
        BNE dy7
        JMP sysdy
dy7:    JMP synerr
dyatab: .word f_indexof,f_reshape,f_cat,f_rotate,domerr,f_take,f_drop,f_member
        .word domerr,domerr,domerr,domerr

; ---------------- small numbers: type 3, a byte each ----------------
; (0.16) A scalar function's result of 16 or more whole numbers 0-255 is
; kept as bytes (narrow): booleans and counts take a fifth of the room.
; Only some functions take them as they are (the scalar functions, ⍴ , ⌽ ⍉,
; a function in braces); for the others the argument is made numbers
; again first (widen), and so is a value printed or used as an index.
NARROWMIN = 16
; the function FP applied to AR alone / to AL and AR
monadw: LDY #0
        LDA (FP),Y
        CMP #K_DFN
        BEQ mw9
        CMP #K_REDUCE
        BNE mw0
        JSR fastsum             ; +/ of small numbers
        BCS mw1
        RTS
mw0:    CMP #0
        BNE mw1
        INY
        LDA (FP),Y
        CMP #P_RHO
        BCC mw1
        CMP #P_TRANS+1
        BCC mw9
        CMP #P_EPS
        BEQ mw9
mw1:    JSR widenr
mw9:    JMP monad
dyadw:  LDY #0
        LDA (FP),Y
        CMP #K_DFN
        BEQ dw9
        CMP #K_SYS              ; X Y QUAD-PLOT M: M as it is
        BNE dw0
        INY
        LDA (FP),Y
        CMP #15
        BEQ dw1
        DEY
        LDA (FP),Y
dw0:    CMP #0
        BNE dw2
        INY
        LDA (FP),Y
        CMP #P_QUERY
        BEQ dw2
        CMP #P_TILDE
        BEQ dw2
        CMP #20
        BCC dw9
        CMP #P_RHO
        BEQ dw1
        CMP #P_ROT
        BEQ dw1
dw2:    JSR widenr
dw1:    JSR widenl
dw9:    JMP dyad
; +/V, V a vector of small numbers -> AV, C clear (C set: not this way)
fastsum: LDY #0
        LDA (AR),Y
        CMP #3
        BNE fsu9
        INY
        LDA (AR),Y
        CMP #1
        BNE fsu9
        LDY #2
        LDA (FP),Y
        STA Z0
        INY
        LDA (FP),Y
        STA Z0+1
        LDY #0
        LDA (Z0),Y
        BNE fsu9
        INY
        LDA (Z0),Y
        CMP #P_PLUS
        BNE fsu9
        JSR cntar
        JSR datar
        LDA #0
        LDX #4
fsu1:   STA RA,X
        DEX
        BPL fsu1
        LDY #0
fsu2:   LDA SCNT
        ORA SCNT+1
        BEQ fsu5
        CLC
        LDA (E2),Y
        ADC RA
        STA RA
        BCC fsu3
        INC RA+1
        BNE fsu3
        INC RA+2
fsu3:   INC E2
        BNE fsu4
        INC E2+1
fsu4:   LDA SCNT
        BNE fsu4a
        DEC SCNT+1
fsu4a:  DEC SCNT
        JMP fsu2
fsu5:   JSR scalara
        CLC
        RTS
fsu9:   SEC
        RTS
; AL / AV / AR made numbers, if small numbers
widenl: LDY #0
        LDA (AL),Y
        CMP #3
        BNE wdn9
        LDA AR
        PHA
        LDA AR+1
        PHA
        LDA AL
        STA AR
        LDA AL+1
        STA AR+1
        JSR wdn1
        LDA AR
        STA AL
        LDA AR+1
        STA AL+1
        JMP wdna
widenav: LDY #0
        LDA (AV),Y
        CMP #3
        BNE wdn9
        LDA AR
        PHA
        LDA AR+1
        PHA
        LDA AV
        STA AR
        LDA AV+1
        STA AR+1
        JSR wdn1
        LDA AR
        STA AV
        LDA AR+1
        STA AV+1
wdna:   PLA
        STA AR+1
        PLA
        STA AR
wdn9:   RTS
widenr: LDY #0
        LDA (AR),Y
        CMP #3
        BNE wdn9
wdn1:   LDA AV                  ; AR's copy as numbers -> AR (AV kept)
        PHA
        LDA AV+1
        PHA
        JSR likear
        JSR datar
        JSR datav
        JSR cntar
wdn2:   LDA SCNT
        ORA SCNT+1
        BEQ wdn4
        LDY #0
        LDA (E2),Y
        STA (EP),Y
        TYA
        INY
        STA (EP),Y
        INY
        STA (EP),Y
        INY
        STA (EP),Y
        INY
        STA (EP),Y
        INC E2
        BNE wdn3
        INC E2+1
wdn3:   CLC
        LDA EP
        ADC #5
        STA EP
        BCC wdn3a
        INC EP+1
wdn3a:  LDA SCNT
        BNE wdn3b
        DEC SCNT+1
wdn3b:  DEC SCNT
        JMP wdn2
wdn4:   LDA AV
        STA AR
        LDA AV+1
        STA AR+1
        PLA
        STA AV+1
        PLA
        STA AV
        RTS
; AV (numbers, the arena's last block) as small numbers, when it has 16 or
; more elements and each is a whole number 0-255; the room given back
narrow: LDA AV
        STA Z0
        LDA AV+1
        STA Z0+1
        JSR cntof
        STA SCNT
        STX SCNT+1
        CPX #0
        BNE nr1
        CMP #NARROWMIN
        BCS nr1
        RTS
nr1:    JSR datav               ; all of them small?
        LDA EP
        STA E1
        LDA EP+1
        STA E1+1
        LDA SCNT
        STA SCL
        LDA SCNT+1
        STA SCL+1
nr2:    LDY #1
        LDA (E1),Y
        INY
        ORA (E1),Y
        INY
        ORA (E1),Y
        INY
        ORA (E1),Y
        BEQ nr3
        RTS
nr3:    CLC
        LDA E1
        ADC #5
        STA E1
        BCC nr4
        INC E1+1
nr4:    LDA SCL
        BNE nr5
        DEC SCL+1
nr5:    DEC SCL
        LDA SCL
        ORA SCL+1
        BNE nr2
        LDA EP                  ; yes: each to a byte, in place
        STA E1
        LDA EP+1
        STA E1+1
nr6:    LDY #0
        LDA (E1),Y
        STA (EP),Y
        INC EP
        BNE nr7
        INC EP+1
nr7:    CLC
        LDA E1
        ADC #5
        STA E1
        BCC nr8
        INC E1+1
nr8:    LDA SCNT
        BNE nr9
        DEC SCNT+1
nr9:    DEC SCNT
        LDA SCNT
        ORA SCNT+1
        BNE nr6
        LDY #0
        LDA #3
        STA (AV),Y
        LDA E1                  ; the arena's last block: its top after the
        CMP TTOP                ;  bytes
        BNE nr10
        LDA E1+1
        CMP TTOP+1
        BNE nr10
        LDA EP
        STA TTOP
        LDA EP+1
        STA TTOP+1
nr10:   RTS

FSL  = $4B          ; (zero page: fvloop reads them with LDA zp)
FSR  = $4C
FVN  = $4D
; the scalar function SCODE on small numbers, a byte at a time (0.16):
; X 0 the result shaped as AR, 1 as AL. C clear: done (AV); C set: not
; this way (a side not small numbers, a result not 0-255: nothing changed)
fastdy: STX FSHP
        LDA SCODE
        ASL
        TAX
        LDA fopt+1,X
        BNE fq0
fdno:   SEC
        RTS
fq0:    STA FJV+1
        LDA fopt,X
        STA FJV
        JSR datal
        JSR datar
        LDA STPL                ; the left side: small numbers, or one small
        BEQ fq1                 ;  whole number
        LDY #0
        LDA (AL),Y
        CMP #3
        BNE fdno
        BEQ fq2
fq1:    LDA AL
        STA Z0
        LDA AL+1
        STA Z0+1
        JSR fbyte1
        BCS fdno
        STA FSL
fq2:    LDA STPR
        BEQ fq3
        LDY #0
        LDA (AR),Y
        CMP #3
        BNE fdno
        BEQ fq4
fq3:    LDA AR
        STA Z0
        LDA AR+1
        STA Z0+1
        JSR fbyte1
        BCS fdno
        STA FSR
fq4:    LDA #3                  ; the result: small numbers
        STA NT
        LDA FSHP
        BNE fq5
        JSR likearn
        JMP fq6
fq5:    LDA AR
        PHA
        LDA AR+1
        PHA
        LDA AL
        STA AR
        LDA AL+1
        STA AR+1
        JSR likearn
        PLA
        STA AR+1
        PLA
        STA AR
fq6:    JSR datal
        JSR datar
        JSR datav
        LDA #$B1                ; LDA (E1),Y, or LDA FSL for one number
        LDX #E1
        LDY STPL
        BNE fq6a
        LDA #$A5
        LDX #FSL
fq6a:   STA fvl
        STX fvl+1
        LDA #$B1
        LDX #E2
        LDY STPR
        BNE fq6b
        LDA #$A5
        LDX #FSR
fq6b:   STA fvr
        STX fvr+1
        LDA FJV                 ; the function, called straight
        STA fvop+1
        LDA FJV+1
        STA fvop+2
        LDY #0
        LDX NCNT+1              ; whole pages, then the rest
        BEQ fq8
        STY FVN
fq7:    JSR fvloop
        BCS fdbail
        INC E1+1
        INC E2+1
        INC EP+1
        DEX
        BNE fq7
fq8:    LDA NCNT
        BEQ fq9
        STA FVN
        JSR fvloop
        BCS fdbail
fq9:    CLC
        RTS
fvloop: STX FVX
fvl:    LDA (E1),Y              ; (modified)
        STA FSL
fvr:    LDA (E2),Y
        STA FSR
fvop:   JSR fo_add              ; (modified)
        BCS fv9
        STA (EP),Y
        INY
        CPY FVN
        BNE fvl
        LDX FVX
        CLC
fv9:    RTS
fdbail: LDA AV                  ; given back: the numbers' way
        STA TTOP
        LDA AV+1
        STA TTOP+1
        SEC
        RTS
fdop:   JMP (FJV)
; Z0: one element, type 0 or 3, a whole number 0-255? (A, C clear)
fbyte1:  LDY #0
        LDA (Z0),Y
        CMP #3
        BNE fdo1
        LDY #8
        LDA (Z0),Y
        CLC
        RTS
fdo1:   CMP #0
        BNE fdo9
        LDY #9
        LDA (Z0),Y
        INY
        ORA (Z0),Y
        INY
        ORA (Z0),Y
        INY
        ORA (Z0),Y
        BNE fdo9
        LDY #8
        LDA (Z0),Y
        CLC
        RTS
fdo9:   SEC
        RTS
fopt:   .word fo_add,fo_sub,fo_mul,0,fo_max,fo_min,fo_res,0
        .word 0,0,0,0,fo_eq,fo_ne,fo_lt,fo_le
        .word fo_gt,fo_ge,fo_and,fo_or
fo_add: CLC
        LDA FSL
        ADC FSR
        RTS
fo_sub: SEC
        LDA FSL
        SBC FSR
        BCC fo_no
        CLC
        RTS
fo_no:  SEC
        RTS
fo_mul: LDA FSL                 ; (one side 0 or 1; else the numbers' way)
        CMP #2
        BCS fom1
        LDA FSR
        CMP #2
        BCS fom2
        AND FSL
        CLC
        RTS
fom1:   LDA FSR
        BEQ fo_0
        CMP #1
        BNE fo_no
        LDA FSL
        CLC
        RTS
fom2:   LDA FSL
        BEQ fo_0
        LDA FSR
        CLC
        RTS
fo_0:   LDA #0
        CLC
        RTS
fo_1:   LDA #1
        CLC
        RTS
fo_max: LDA FSL
        CMP FSR
        BCS fo_l
        LDA FSR
fo_l:   CLC
        RTS
fo_min: LDA FSL
        CMP FSR
        BCC fo_l
        LDA FSR
        CLC
        RTS
fo_res: LDA FSL                 ; (0.24) A|B: what is left of B (X free: FVX)
        BNE for1
        LDA FSR
        CLC
        RTS
for1:   LDA FSR                 ; (FSR itself kept: it may be one number for all)
        STA RA
        LDA #0
        LDX #8
for2:   ASL RA
        ROL
        BCS for3
        CMP FSL
        BCC for4
for3:   SBC FSL
for4:   DEX
        BNE for2
        CLC
        RTS
fo_eq:  LDA FSL
        CMP FSR
        BEQ fo_1
        BNE fo_0
fo_ne:  LDA FSL
        CMP FSR
        BNE fo_1
        BEQ fo_0
fo_lt:  LDA FSL
        CMP FSR
        BCC fo_1
        BCS fo_0
fo_ge:  LDA FSL
        CMP FSR
        BCS fo_1
        BCC fo_0
fo_gt:  LDA FSR
        CMP FSL
        BCC fo_1
        BCS fo_0
fo_le:  LDA FSR
        CMP FSL
        BCS fo_1
        BCC fo_0
fo_and: JSR fobool
        BCS fo_no2
        LDA FSL
        AND FSR
        RTS
fo_or:  JSR fobool
        BCS fo_no2
        LDA FSL
        ORA FSR
        RTS
fo_no2: SEC
        RTS
fobool: LDA FSL                 ; both 0 or 1? (C clear)
        ORA FSR
        CMP #2
        RTS
; MC bytes from MS to MD, forward (MD below MS or apart); MS, MD moved on
bmove:  LDY #0
        LDX MC+1
        BEQ bq2
bq1:    LDA (MS),Y
        STA (MD),Y
        INY
        BNE bq1
        INC MS+1
        INC MD+1
        DEX
        BNE bq1
bq2:    LDX MC
        BEQ bq9
bq3:    LDA (MS),Y
        STA (MD),Y
        INY
        DEX
        BNE bq3
bq9:    RTS

; ---------------- scalar functions ----------------
; a result shaped like AR (numbers)
likear: LDA #0
        STA NT
likearn: LDY #1                 ; (NT as it is)
        LDA (AR),Y
        STA NR
        INY
        LDA (AR),Y
        STA ND0
        INY
        LDA (AR),Y
        STA ND0+1
        INY
        LDA (AR),Y
        STA ND1
        INY
        LDA (AR),Y
        STA ND1+1
        JMP newarr
smon:   LDY #0
        LDA (AR),Y
        BEQ smo1
        JMP domerr
smo1:   JSR likear
        JSR datar
        JSR datav
        LDA NCNT
        STA SCNT
        LDA NCNT+1
        STA SCNT+1
smo2:   LDA SCNT
        ORA SCNT+1
        BEQ smo9
        LDY #4
smo3:   LDA (E2),Y
        STA RA,Y
        DEY
        BPL smo3
        JSR monop
        JSR stev
        JSR nexte2
        JSR nextep
        LDA SCNT
        BNE smo4
        DEC SCNT+1
smo4:   DEC SCNT
        JMP smo2
smo9:   JMP narrow
monop:  LDA SCODE
        ASL
        TAX
        LDA moptab,X
        STA JV
        LDA moptab+1,X
        STA JV+1
        JMP (JV)
moptab: .word m_id,nega,m_sgn,m_recip,m_ceil,floor,m_abs,domerr
        .word m_fact,m_roll,m_not,m_pi,domerr,domerr,domerr,domerr
        .word domerr,domerr,domerr,domerr
m_id:   RTS
m_sgn:  JSR sgnra
        CMP #$FF
        BNE ms1
        LDA #$FF
        TAX
        JMP ldint
ms1:    LDX #0
        JMP ldint
m_recip: JSR copyab
        JSR sgnrb
        BNE mr1
        JMP domerr
mr1:    LDA #1
        LDX #0
        JSR ldint
        JMP opdiv
m_ceil: JSR nega
        JSR floor
        JMP nega
m_abs:  LDA RA+3
        BPL ma9
        JMP nega
ma9:    RTS
m_fact: JSR needint
        STA FCN
        TXA
        BNE mf9
        LDA FCN
        CMP #13
        BCS mf9
        LDA #1
        LDX #0
        JSR ldint
mf1:    LDA FCN
        CMP #2
        BCC mf8
        LDX #4
mf2:    LDA RA,X
        STA RB,X
        DEX
        BPL mf2
        LDA FCN
        LDX #0
        JSR ldint
        JSR mul32
        DEC FCN
        JMP mf1
mf8:    RTS
mf9:    JMP domerr
m_roll: JSR needint
        STA FCN
        STX FCN+1
        TXA
        BMI mf9
        ORA FCN
        BEQ mf9
        LDA FCN
        LDX FCN+1
        JSR rt_rnd
        JMP ldint
m_not:  JSR boolra
        EOR #1
        LDX #0
        JMP ldint
m_pi:   LDX #4
mp1:    LDA piconst,X
        STA RB,X
        DEX
        BPL mp1
        JMP opmul
piconst: .byte $77,$5E,$DF,$01,7  ; 31415927 / 10^7
; RA is 0 or 1 -> A, else DOMAIN ERROR
boolra: LDA RA+3
        ORA RA+2
        ORA RA+1
        BNE bol9
        LDA RA
        BEQ bol1
        LDY RA+4
        BNE bol2
        CMP #1
        BEQ bol1
        JMP domerr
bol2:    JSR sgnra               ; 1 at a scale: 10^scale
        LDX #4
bol3:    LDA RA,X
        STA RB,X
        DEX
        BPL bol3
        LDA #1
        LDX #0
        JSR ldint
        JSR align
        JSR sub32
        JSR sgnra
        BNE bol9
        LDA #1
        RTS
bol1:    RTS
bol9:    JMP domerr
sgnrb:  LDA RB+3
        ORA RB+2
        ORA RB+1
        ORA RB
        RTS
; the floor of RA (a whole number at scale 0)
floor:  LDA RA+4
        BNE fl00
        RTS
fl00:   CMP #5
        BCS fl0
        LDX RA+3
        BMI fl0
        TAX                     ; (0.24) not negative, up to 4 decimals: divided
        LDA #0                  ;  by 10 to 10000 at once, what is left dropped
        STA RA+4
        STA RR
        STA RR+1
        LDA p10l-1,X
        STA RT
        LDA p10h-1,X
        STA RT+1
        LDX #32
        LDA RA+3                ; (a high byte of 0: 8 steps less)
        BNE flq1
        LDA RA+2
        STA RA+3
        LDA RA+1
        STA RA+2
        LDA RA
        STA RA+1
        LDX #24
        LDA #0
        STA RA
flq1:   ASL RA
        ROL RA+1
        ROL RA+2
        ROL RA+3
        ROL RR
        ROL RR+1
        LDA RR
        CMP RT
        LDA RR+1
        SBC RT+1
        BCC flq2
        STA RR+1
        LDA RR
        SBC RT
        STA RR
        INC RA
flq2:   DEX
        BNE flq1
        RTS
p10l:   .byte <10,<100,<1000,<10000
p10h:   .byte >10,>100,>1000,>10000
fl0:
        LDX #4
fl1:    LDA RA,X
        STA FL0,X
        DEX
        BPL fl1
        JSR toint
        LDX #4
fl2:    LDA RA,X
        STA FL1,X
        DEX
        BPL fl2
        LDA FL0+4
        STA TSC
        JSR setscale
        LDX #3
fl3:    LDA RA,X
        CMP FL0,X
        BNE fl4
        DEX
        BPL fl3
        LDX #4
flr:    LDA FL1,X
        STA RA,X
        DEX
        BPL flr
fl9:    RTS
fl4:    LDX #4
fl5:    LDA FL1,X
        STA RA,X
        DEX
        BPL fl5
        LDA FL0+3
        BPL fl9
        SEC                     ; a negative with a fraction: one lower
        LDX #0
        LDY #4
        LDA RA
        SBC #1
        STA RA
        LDA RA+1
        SBC #0
        STA RA+1
        LDA RA+2
        SBC #0
        STA RA+2
        LDA RA+3
        SBC #0
        STA RA+3
        RTS

; dyadic scalar functions, with a single element extended
sdy:    LDA AL
        STA Z0
        LDA AL+1
        STA Z0+1
        JSR cntof
        STA SCL
        STX SCL+1
        LDA AR
        STA Z0
        LDA AR+1
        STA Z0+1
        JSR cntof
        STA SCR
        STX SCR+1
        LDA #5
        STA STPL
        STA STPR
        LDY #0
        LDA (AL),Y
        BEQ asd0a
        LDA #1
        STA STPL
asd0a:   LDA (AR),Y
        BEQ asd0b
        LDA #1
        STA STPR
asd0b:   LDA SCL
        CMP #1
        BNE asd2
        LDA SCL+1
        BNE asd2
        LDA SCR                 ; the left one has one element
        CMP #1
        BNE asd1
        LDA SCR+1
        BNE asd1
        LDY #1
        LDA (AL),Y
        CMP (AR),Y
        BCC asd1
        BEQ asd1
        JMP asd3                 ; both one element: the higher rank
asd1:    LDA #0
        STA STPL
        JMP asdr
asd2:    LDA SCR
        CMP #1
        BNE asd4
        LDA SCR+1
        BNE asd4
asd3:    LDA #0
        STA STPR
        JMP asdl
asd4:    LDY #1                  ; the same shape?
        LDA (AL),Y
        CMP (AR),Y
        BEQ asd5
        JMP rnkerr
asd5:    LDY #2
asd6:    LDA (AL),Y
        CMP (AR),Y
        BEQ asd7
        JMP lenerr
asd7:    INY
        CPY #6
        BNE asd6
asdr:    LDX #0                  ; small numbers: a byte at a time
        JSR fastdy
        BCS asdr1
        RTS
asdr1:   JSR likear
        JMP asd8
asdl:    LDX #1
        JSR fastdy
        BCS asdl1
        RTS
asdl1:   LDA AL
        PHA
        LDA AL+1
        PHA
        LDA AR
        PHA
        LDA AR+1
        PHA
        LDA AL
        STA AR
        LDA AL+1
        STA AR+1
        JSR likear
        PLA
        STA AR+1
        PLA
        STA AR
        PLA
        STA AL+1
        PLA
        STA AL
asd8:    JSR datal
        JSR datar
        JSR datav
        LDA NCNT
        STA SCNT
        LDA NCNT+1
        STA SCNT+1
asd9:    LDA SCNT
        ORA SCNT+1
        BNE asd10
        JMP narrow
asd10:   JSR lde1
        JSR lde2
        LDY #0
        LDA (AL),Y
        CMP #3                  ; (small numbers: numbers)
        BNE asd10a
        TYA
asd10a:  STA CHL
        LDA (AR),Y
        CMP #3
        BNE asd10b
        TYA
asd10b:  STA CHR
        JSR dyop
        JSR stev
        JSR nextep
        CLC
        LDA E1
        ADC STPL
        STA E1
        BCC asd11
        INC E1+1
asd11:   CLC
        LDA E2
        ADC STPR
        STA E2
        BCC asd12
        INC E2+1
asd12:   LDA SCNT
        BNE asd13
        DEC SCNT+1
asd13:   DEC SCNT
        JMP asd9
; RA (op) RB -> RA; CHL/CHR: a character each side
dyop:   LDA SCODE
        CMP #P_EQ
        BEQ dyo1
        CMP #P_NE
        BEQ dyo1
        LDA CHL
        ORA CHR
        BEQ dyo2
        JMP domerr
dyo1:   LDA CHL
        CMP CHR
        BEQ dyo2
        LDA SCODE               ; a character and a number: never equal
        CMP #P_EQ
        BEQ dyo1a
        LDA #1
        LDX #0
        JMP ldint
dyo1a:  LDA #0
        TAX
        JMP ldint
dyo2:   LDA SCODE
        ASL
        TAX
        LDA doptab,X
        STA JV
        LDA doptab+1,X
        STA JV+1
        JMP (JV)
doptab: .word opadd,opsub,d_mul,d_div,d_max,d_min,d_res,d_pow
        .word domerr,domerr,domerr,domerr,d_eq,d_ne,d_lt,d_le
        .word d_gt,d_ge,d_and,d_or
; (0.24) A times B: whole numbers, one 0-255, the other 0-65535: 8 steps
d_mul:  LDA RA+4
        ORA RB+4
        ORA RA+2
        ORA RA+3
        ORA RB+2
        ORA RB+3
        BNE dmq9
        LDA RB+1
        BEQ dmq0
        LDA RA+1
        BNE dmq9
        JSR swapab
dmq0:   LDX #8
        LSR RB
dmq1:   BCC dmq2
        CLC
        LDA RB+1
        ADC RA
        STA RB+1
        LDA RB+2
        ADC RA+1
        STA RB+2
dmq2:   ROR RB+2
        ROR RB+1
        ROR RB
        DEX
        BNE dmq1
        JMP copyba
dmq9:   JMP opmul
d_div:  JSR sgnrb
        BNE dd1
        JSR sgnra
        BEQ dd0
        JMP domerr
dd0:    LDA #1                  ; 0 divided by 0 is 1
        LDX #0
        JMP ldint
dd1:    JMP opdiv
; compare RA with RB: A = -1 0 1 (both kept)
cmpab:  LDA RA+4                ; (0.24) the same scale: as they are
        CMP RB+4
        BNE cm0
        LDX #3
cmq1:   LDA RA,X
        CMP RB,X
        BNE cmq2
        DEX
        BPL cmq1
        LDA #0
        RTS
cmq2:   LDA RA
        CMP RB
        LDA RA+1
        SBC RB+1
        LDA RA+2
        SBC RB+2
        LDA RA+3
        SBC RB+3
        BVC cmq3
        EOR #$80
cmq3:   BMI cmq4
        LDA #1
        RTS
cmq4:   LDA #$FF
        RTS
cm0:    LDX #4
cm1:    LDA RA,X
        STA DA,X
        LDA RB,X
        STA DB,X
        DEX
        BPL cm1
        JSR align
        JSR sub32
        BVC cm1a                ; (past 32 bits: the other sign)
        LDA RA+3
        EOR #$80
        STA RA+3
        ORA #1                  ; (not 0)
        STA RA
cm1a:   JSR sgnra
        PHA
        LDX #4
cm2:    LDA DA,X
        STA RA,X
        LDA DB,X
        STA RB,X
        DEX
        BPL cm2
        PLA
        RTS
d_max:  JSR cmpab
        CMP #$FF
        BEQ dmb
        RTS
dmb:    JMP copyba
d_min:  JSR cmpab
        CMP #1
        BEQ dmb
        RTS
copyba: LDX #4
cba:    LDA RB,X
        STA RA,X
        DEX
        BPL cba
        RTS
d_eq:   JSR cmpab
        CMP #0
        JMP dbool
d_ne:   JSR cmpab
        CMP #0
        JMP dnot
d_lt:   JSR cmpab
        CMP #$FF
        JMP dbool
d_ge:   JSR cmpab
        CMP #$FF
        JMP dnot
d_gt:   JSR cmpab
        CMP #1
        JMP dbool
d_le:   JSR cmpab
        CMP #1
        JMP dnot
dbool:  BEQ dt
df:     LDA #0
        TAX
        JMP ldint
dnot:   BEQ df
dt:     LDA #1
        LDX #0
        JMP ldint
d_and:  JSR boolab
        AND BTMP
        LDX #0
        JMP ldint
d_or:   JSR boolab
        ORA BTMP
        LDX #0
        JMP ldint
boolab: LDX #4
ba1:    LDA RB,X
        STA DB,X
        DEX
        BPL ba1
        JSR boolra
        STA BTMP
        LDX #4
ba2:    LDA DB,X
        STA RA,X
        DEX
        BPL ba2
        JMP boolra
; A|B: B - A*floor(B/A)  (A is RA, B is RB)
; (0.24) whole numbers, A 1-255 and B 0-65535: 8 or 16 steps in place of a
; division to 4 decimals and a product
d_res:  JSR sgnra
        BNE drs1
        JMP copyba
drs1:   LDA RA+4
        ORA RB+4
        ORA RA+1
        ORA RA+2
        ORA RA+3
        ORA RB+2
        ORA RB+3
        BNE drs1a
        LDX #16
        LDY RB+1
        BNE drq1
        LDY RB
        STY RB+1
        LDX #8
drq1:   ASL RB
        ROL RB+1
        ROL
        BCS drq2
        CMP RA
        BCC drq3
drq2:   SBC RA
drq3:   DEX
        BNE drq1
        STA RA
        RTS
drs1a:  LDX #4
drs2:   LDA RA,X
        STA DA,X
        LDA RB,X
        STA DB,X
        STA RA,X
        DEX
        BPL drs2
        LDX #4
drs3:   LDA DA,X
        STA RB,X
        DEX
        BPL drs3
        JSR opdiv
        JSR floor
        LDX #4
drs4:   LDA DA,X
        STA RB,X
        DEX
        BPL drs4
        JSR opmul
        JSR copyab
        LDX #4
drs5:   LDA DB,X
        STA RA,X
        DEX
        BPL drs5
        JMP opsub
; A*B with B a whole number
d_pow:  LDX #4
dp1:    LDA RA,X
        STA DA,X
        LDA RB,X
        STA RA,X
        DEX
        BPL dp1
        JSR needint
        STA PWN
        STX PWN+1
        LDA #0
        STA PWNEG
        TXA
        BPL dp2
        INC PWNEG
        LDA PWN
        LDX PWN+1
        JSR ldint
        JSR nega
        LDA RA
        STA PWN
        LDA RA+1
        STA PWN+1
dp2:    LDA #1
        LDX #0
        JSR ldint
dp3:    LDA PWN
        ORA PWN+1
        BEQ dp5
        LDX #4
dp4:    LDA DA,X
        STA RB,X
        DEX
        BPL dp4
        JSR opmul
        LDA PWN
        BNE dp4a
        DEC PWN+1
dp4a:   DEC PWN
        JMP dp3
dp5:    LDA PWNEG
        BEQ dp9
        JSR copyab
        JSR sgnrb
        BNE dp6
        JMP domerr
dp6:    LDA #1
        LDX #0
        JSR ldint
        JMP opdiv
dp9:    RTS

; ---------------- reduce, scan, outer and inner product ----------------
; the row at E2, RN elements: f/ right to left -> RA
; (the function: FSUB, a primitive or a function in braces)
rowred: LDA RN
        ORA RN+1
        BNE rw1
        JMP identity
rw1:    SEC                     ; the last one first
        LDA RN
        SBC #1
        STA RK
        LDA RN+1
        SBC #0
        STA RK+1
        JSR rowel
        LDX #4
rw2:    LDA (Z2),Y
        DEY
        BPL rw2a
rw2a:   LDY #4
rw2b:   LDA (Z2),Y
        STA ACC,Y
        DEY
        BPL rw2b
        LDY #0
        LDA (AR),Y
        BEQ rw3
        LDA (Z2),Y
        STA ACC
        LDA #0
        STA ACC+1
        STA ACC+2
        STA ACC+3
        STA ACC+4
rw3:    LDA RK
        ORA RK+1
        BNE rw4
        LDX #4
rw3a:   LDA ACC,X
        STA RA,X
        DEX
        BPL rw3a
        RTS
rw4:    LDA RK
        BNE rw4a
        DEC RK+1
rw4a:   DEC RK
        JSR rowel
        LDY #4
rw5:    LDA (Z2),Y
        STA RA,Y
        DEY
        BPL rw5
        LDY #0
        LDA (AR),Y
        STA CHL
        STA CHR
        BEQ rw6
        LDA (Z2),Y
        JSR chra
rw6:    LDX #4
rw7:    LDA ACC,X
        STA RB,X
        DEX
        BPL rw7
        JSR applyf
        LDX #4
rw8:    LDA RA,X
        STA ACC,X
        DEX
        BPL rw8
        LDA #0
        STA CHR
        JMP rw3
; Z2 = the row's element RK (Y = 4)
rowel:  LDY #0
        LDA (AR),Y
        TAY
        LDA RK
        LDX RK+1
        JSR datasize
        CLC
        ADC E2
        STA Z2
        TXA
        ADC E2+1
        STA Z2+1
        LDY #4
        RTS
; RA FSUB RB -> RA: a scalar primitive, or a function in braces called
applyf: LDY #0
        LDA (FSUB),Y
        BNE ap2
        INY
        LDA (FSUB),Y
        CMP #20
        BCC lb_13
        JMP ap9
lb_13:
        CMP #P_QUERY
        BNE lb_21
        JMP ap9
lb_21:
        CMP #P_TILDE
        BNE lb_22
        JMP ap9
lb_22:
        STA SCODE
        JMP dyop
ap2:    CMP #K_DFN
        BNE ap9
        ; scalars for the arguments, the function called, its result
        LDA AL
        PHA
        LDA AL+1
        PHA
        LDA AR
        PHA
        LDA AR+1
        PHA
        LDA E2
        PHA
        LDA E2+1
        PHA
        LDA FP
        PHA
        LDA FP+1
        PHA
        JSR scalarb
        LDA AV
        STA AR
        LDA AV+1
        STA AR+1
        JSR scalara
        LDA AV
        STA AL
        LDA AV+1
        STA AL+1
        LDA FSUB
        STA FP
        LDA FSUB+1
        STA FP+1
        LDA FSUB
        PHA
        LDA FSUB+1
        PHA
        JSR calldfn
        PLA
        STA FSUB+1
        PLA
        STA FSUB
        LDY #0
        LDA (AV),Y
        BNE ap8
        LDY #12
ap3:    LDA (AV),Y
        STA RA-8,Y
        DEY
        CPY #7
        BNE ap3
        PLA
        STA FP+1
        PLA
        STA FP
        PLA
        STA E2+1
        PLA
        STA E2
        PLA
        STA AR+1
        PLA
        STA AR
        PLA
        STA AL+1
        PLA
        STA AL
        RTS
ap8:    JMP domerr
ap9:    JMP domerr
scalara: LDX #4                 ; a numeric scalar of RA -> AV (RA kept)
sca1:   LDA RA,X
        STA DA,X
        DEX
        BPL sca1
        LDA #0
        STA NT
        STA NR
        JSR newarr
        JSR datav
        LDX #4
sca2:   LDA DA,X
        STA RA,X
        DEX
        BPL sca2
        JMP stev
scalarb: LDX #4
scb1:   LDA RA,X
        STA DC,X
        LDA RB,X
        STA RA,X
        DEX
        BPL scb1
        JSR scalara
        LDX #4
scb2:   LDA DC,X
        STA RA,X
        DEX
        BPL scb2
        RTS
; f/ of nothing: the function's identity
identity: LDY #0
        LDA (FSUB),Y
        BNE id9
        INY
        LDA (FSUB),Y
        TAX
        LDA idtab,X
        CMP #2
        BEQ id9
        CMP #3
        BEQ idmin
        CMP #4
        BEQ idmax
        LDX #0
        JMP ldint
idmin:  LDX #3                  ; for MAX: the lowest number
idm1:   LDA lownum,X
        STA RA,X
        DEX
        BPL idm1
        LDA #0
        STA RA+4
        RTS
idmax:  JSR idmin
        JMP nega
id9:    JMP domerr
idtab:  .byte 0,0,1,1,3,4,0,1,1,2,2,2,1,0,0,1,0,1,1,0
lownum: .byte $01,$36,$65,$C4       ; -999999999
reduce: LDA FP
        PHA
        LDA FP+1
        PHA
        LDY #2
        LDA (FP),Y
        STA FSUB
        INY
        LDA (FP),Y
        STA FSUB+1
        LDY #1
        LDA (AR),Y
        BNE rd1
        PLA                     ; a scalar: itself
        PLA
        LDA AR
        STA AV
        LDA AR+1
        STA AV+1
        RTS
rd1:    CMP #1
        BNE rd2
        LDY #6
        LDA (AR),Y
        STA RN
        INY
        LDA (AR),Y
        STA RN+1
        JSR datar
        JSR rowred
        PLA
        STA FP+1
        PLA
        STA FP
        JMP scalara
rd2:    LDY #2                  ; a matrix: each row
        LDA (AR),Y
        STA ND0
        INY
        LDA (AR),Y
        STA ND0+1
        LDY #4
        LDA (AR),Y
        STA RN
        INY
        LDA (AR),Y
        STA RN+1
        LDA #0
        STA NT
        STA ND1
        STA ND1+1
        LDA #1
        STA NR
        JSR newarr
        JSR datav
        JSR datar
        LDA ND0
        STA RDI
        LDA ND0+1
        STA RDI+1
rd3:    LDA RDI
        ORA RDI+1
        BEQ rd5
        LDA EP
        PHA
        LDA EP+1
        PHA
        LDA AV
        PHA
        LDA AV+1
        PHA
        JSR rowred
        PLA
        STA AV+1
        PLA
        STA AV
        PLA
        STA EP+1
        PLA
        STA EP
        JSR stev
        JSR nextep
        LDY #0                  ; E2 to the next row
        LDA (AR),Y
        TAY
        LDA RN
        LDX RN+1
        JSR datasize
        CLC
        ADC E2
        STA E2
        TXA
        ADC E2+1
        STA E2+1
        LDA RDI
        BNE rd4
        DEC RDI+1
rd4:    DEC RDI
        JMP rd3
rd5:    PLA
        STA FP+1
        PLA
        STA FP
        RTS
; f\: each element the reduction of the ones up to it
scan:   LDY #2
        LDA (FP),Y
        STA FSUB
        INY
        LDA (FP),Y
        STA FSUB+1
        LDY #1
        LDA (AR),Y
        CMP #2
        BCC sc1
        JMP rnkerr
sc1:    JSR likear
        JSR datav
        JSR datar
        LDA NCNT
        STA SCNT
        LDA NCNT+1
        STA SCNT+1
        LDA #1
        STA RN
        LDA #0
        STA RN+1
sc2:    LDA SCNT
        ORA SCNT+1
        BEQ sc9
        LDA EP
        PHA
        LDA EP+1
        PHA
        LDA AV
        PHA
        LDA AV+1
        PHA
        LDA SCNT
        PHA
        LDA SCNT+1
        PHA
        LDA RN
        PHA
        LDA RN+1
        PHA
        JSR rowred
        PLA
        STA RN+1
        PLA
        STA RN
        PLA
        STA SCNT+1
        PLA
        STA SCNT
        PLA
        STA AV+1
        PLA
        STA AV
        PLA
        STA EP+1
        PLA
        STA EP
        JSR stev
        JSR nextep
        INC RN
        BNE sc3
        INC RN+1
sc3:    LDA SCNT
        BNE sc4
        DEC SCNT+1
sc4:    DEC SCNT
        JMP sc2
sc9:    RTS
; A JOT.f B: f between each of A and each of B
outer:  LDY #1
        LDA (FP),Y
        STA SCODE
        CMP #20
        BCC lb_15
        JMP ou9
lb_15:
        LDA (AL),Y
        CMP #2
        BCC lb_23
        JMP ou8
lb_23:
        LDA (AR),Y
        CMP #2
        BCC lb_24
        JMP ou8
lb_24:
        LDA (AL),Y
        CLC
        ADC (AR),Y
        STA NR
        LDA AL
        STA Z0
        LDA AL+1
        STA Z0+1
        JSR cntof
        STA OLN
        STX OLN+1
        LDA AR
        STA Z0
        LDA AR+1
        STA Z0+1
        JSR cntof
        STA ORN
        STX ORN+1
        LDA OLN
        STA ND0
        LDA OLN+1
        STA ND0+1
        LDA #0
        STA ND1
        STA ND1+1
        LDY #1
        LDA (AL),Y
        BNE ou1
        LDA ORN                 ; a scalar on the left: the right's length first
        STA ND0
        LDA ORN+1
        STA ND0+1
        JMP ou2
ou1:    LDA ORN
        STA ND1
        LDA ORN+1
        STA ND1+1
ou2:    LDA #0
        STA NT
        JSR newarr
        JSR datav
        JSR datal
        LDA OLN
        STA OI
        LDA OLN+1
        STA OI+1
ou3:    LDA OI
        ORA OI+1
        BEQ ou7
        JSR datar
        LDA ORN
        STA OJ
        LDA ORN+1
        STA OJ+1
ou4:    LDA OJ
        ORA OJ+1
        BEQ ou6
        JSR lde1
        JSR lde2
        LDY #0
        LDA (AL),Y
        STA CHL
        LDA (AR),Y
        STA CHR
        JSR dyop
        JSR stev
        JSR nextep
        JSR nexte2
        LDA OJ
        BNE ou5
        DEC OJ+1
ou5:    DEC OJ
        JMP ou4
ou6:    JSR nexte1
        LDA OI
        BNE ou6a
        DEC OI+1
ou6a:   DEC OI
        JMP ou3
ou7:    RTS
ou8:    JMP rnkerr
ou9:    JMP domerr
; A f.g B: L as m by k, R as k by n
inner:  LDY #2
        LDA (FP),Y
        STA FSUB
        INY
        LDA (FP),Y
        STA FSUB+1
        LDY #1
        LDA (FP),Y
        STA GCODE
        CMP #20
        BCC lb_16
        JMP ou9
lb_16:
        LDY #1
        LDA (AL),Y
        CMP #2
        BEQ in1
        LDA #1                  ; a vector: one row of k
        STA IM
        LDA #0
        STA IM+1
        LDY #6
        LDA (AL),Y
        STA IK
        INY
        LDA (AL),Y
        STA IK+1
        JMP in2
in1:    LDY #2
        LDA (AL),Y
        STA IM
        INY
        LDA (AL),Y
        STA IM+1
        LDY #4
        LDA (AL),Y
        STA IK
        INY
        LDA (AL),Y
        STA IK+1
in2:    LDY #1
        LDA (AR),Y
        CMP #2
        BEQ in3
        LDA #1                  ; a vector: k rows of one
        STA INN
        LDA #0
        STA INN+1
        LDY #6
        LDA (AR),Y
        CMP IK
        BEQ lb_5
        JMP in8
lb_5:
        INY
        LDA (AR),Y
        CMP IK+1
        BEQ lb_6
        JMP in8
lb_6:
        JMP in4
in3:    LDY #2
        LDA (AR),Y
        CMP IK
        BEQ lb_7
        JMP in8
lb_7:
        INY
        LDA (AR),Y
        CMP IK+1
        BEQ lb_8
        JMP in8
lb_8:
        LDY #4
        LDA (AR),Y
        STA INN
        INY
        LDA (AR),Y
        STA INN+1
in4:    ; the result: m by n, the ranks that were there
        LDA #0
        STA NR
        STA NT
        LDA #1
        STA ND0
        STA ND1
        LDA #0
        STA ND0+1
        STA ND1+1
        LDY #1
        LDA (AL),Y
        CMP #2
        BNE in5
        LDA IM
        STA ND0
        LDA IM+1
        STA ND0+1
        INC NR
in5:    LDY #1
        LDA (AR),Y
        CMP #2
        BNE in6
        LDX NR
        LDA INN
        LDY INN+1
        CPX #0
        BNE in5a
        STA ND0
        STY ND0+1
        JMP in5b
in5a:   STA ND1
        STY ND1+1
in5b:   INC NR
in6:    JSR newarr
        LDA AV
        STA IRES
        LDA AV+1
        STA IRES+1
        ; a row of k products, then f/ of it
        LDA #0
        STA NT
        LDA #1
        STA NR
        LDA IK
        STA ND0
        LDA IK+1
        STA ND0+1
        JSR newarr
        LDA AV
        STA IROW
        LDA AV+1
        STA IROW+1
        LDA IRES
        STA AV
        LDA IRES+1
        STA AV+1
        JSR datav
        LDA EP
        STA IEP
        LDA EP+1
        STA IEP+1
        LDA #0
        STA II
        STA II+1
in7:    LDA II
        CMP IM
        BNE in9
        LDA II+1
        CMP IM+1
        BNE in9
        LDA IRES
        STA AV
        LDA IRES+1
        STA AV+1
        RTS
in8:    JMP lenerr
in9:    LDA #0
        STA IJ
        STA IJ+1
in10:   LDA IJ
        CMP INN
        BNE in11
        LDA IJ+1
        CMP INN+1
        BNE in11
        INC II
        BNE in7
        INC II+1
        JMP in7
in11:   ; the products L[i;t] g R[t;j] into the row
        LDA IROW
        STA AV
        LDA IROW+1
        STA AV+1
        JSR datav
        LDA #0
        STA IT
        STA IT+1
in12:   LDA IT
        CMP IK
        BNE in13
        LDA IT+1
        CMP IK+1
        BNE lb_2
        JMP in14
lb_2:
in13:   LDA II                  ; L[i;t]: element i*k+t
        STA ND0
        LDA II+1
        STA ND0+1
        LDA IK
        STA ND1
        LDA IK+1
        STA ND1+1
        JSR mul16
        CLC
        LDA NCNT
        ADC IT
        PHA
        LDA NCNT+1
        ADC IT+1
        TAX
        PLA
        JSR elemal
        JSR lde1
        LDA IT                  ; R[t;j]: element t*n+j
        STA ND0
        LDA IT+1
        STA ND0+1
        LDA INN
        STA ND1
        LDA INN+1
        STA ND1+1
        JSR mul16
        CLC
        LDA NCNT
        ADC IJ
        PHA
        LDA NCNT+1
        ADC IJ+1
        TAX
        PLA
        JSR elemar
        JSR lde2
        LDY #0
        LDA (AL),Y
        STA CHL
        LDA (AR),Y
        STA CHR
        LDA GCODE
        STA SCODE
        JSR dyop
        JSR stev
        JSR nextep
        INC IT
        BEQ lb_9
        JMP in12
lb_9:
        INC IT+1
        JMP in12
in14:   ; f/ of the row
        LDA AR
        PHA
        LDA AR+1
        PHA
        LDA IROW
        STA AR
        LDA IROW+1
        STA AR+1
        JSR datar
        LDA IK
        STA RN
        LDA IK+1
        STA RN+1
        JSR rowred
        PLA
        STA AR+1
        PLA
        STA AR
        LDA IEP
        STA EP
        LDA IEP+1
        STA EP+1
        JSR stev
        CLC
        LDA IEP
        ADC #5
        STA IEP
        BCC in15
        INC IEP+1
in15:   INC IJ
        BNE in16
        INC IJ+1
in16:   JMP in10
elemal: STA Z1                  ; E1 = AL's element A/X
        STX Z1+1
        LDY #0
        LDA (AL),Y
        TAY
        LDA Z1
        LDX Z1+1
        JSR datasize
        STA Z1
        STX Z1+1
        CLC
        LDA AL
        ADC #8
        STA E1
        LDA AL+1
        ADC #0
        STA E1+1
        CLC
        LDA E1
        ADC Z1
        STA E1
        LDA E1+1
        ADC Z1+1
        STA E1+1
        RTS
