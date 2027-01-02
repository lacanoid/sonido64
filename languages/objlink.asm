; ===================================================================
; FORTRAN.LIB, 2: the linker (docs/languages/PARTS.md)
; ===================================================================
; The main file is compiled, where it stays; the parts come behind it, each
; at a page. First all their heads: how long each is, and its routines, put
; behind the main file's in PROCS (over the tables that are done with). Then
; each one's code, its addresses set: RUN's to memory, MAKE's to the disk.
; Both through the KERNAL: two files are open.
LBUF   = LOCSYM+256             ; what goes to the disk, 256 bytes
L2H    = LOCSYM+512             ; and behind it: a part's head,
LPE    = L2H+10                 ;  one of its routines,
LDL    = LPE+15                 ;  what its addresses move by,
L2FN   = LDL+7                  ;  MAKE's name,
LPA    = L2FN+21                ;  the addresses of what it calls
LPFIX  = LOCSYM                 ; the main file's calls (PFIX before)
LPMAX  = 96                     ; the routines, at most (1440 bytes)
        LDX #20
l2a:    LDA FNLEN,X             ; MAKE's name
        STA L2FN,X
        DEX
        BPL l2a
        JSR lcomm
        LDX #191
l2b:    LDA PFIX,X
        STA LPFIX,X
        DEX
        CPX #$FF
        BNE l2b
        LDA CP                  ; the parts from the next page on
        CMP #1
        LDA CP+1
        ADC #0
        STA LBASE
        JSR obfirst
        LDA #0
        STA LI
l2c:    JSR obnext
        BCC l2d
        LDA LP
        STA LLP
        LDA LP+1
        STA LLP+1
        JSR lhead
        JSR lclin
        JSR lnextp
        JMP l2c
l2d:    LDA LBASE               ; room for all?
        CMP DP+1
        BEQ l2e
        BCC l2e
l2oom:  JMP oom
l2e:    LDX OBWHAT
        BNE l2f
        CMP #SEG2H+1            ; (RUN: the linker itself)
        BCS l2oom
l2f:    LDA #0                  ; the code's end, FRE()
        STA OBJ+5
        LDA LBASE
        STA OBJ+6
        JSR lmain
        JSR lstub
        LDA OBWHAT
        BEQ l2g
        JSR lmake
l2g:    LDA #1                  ; the code
        STA LPASS
        JSR obfirst
        LDA #0
        STA LI
l2h:    JSR obnext
        BCC l2i
        LDA LP
        STA LLP
        LDA LP+1
        STA LLP+1
        JSR lhead
        JSR lbody
        JSR lclin
        JSR lnextp
        JMP l2h
l2i:    LDA #$FF
        STA CURLINE
        STA CURLINE+1
        LDA OBWHAT
        BNE l2j
        RTS
l2j:    JSR lreal
        LDA LBN
        BEQ l2j1
        JSR lflush
l2j1:   LDA #1
        JSR CLOSE
        JSR dstat0
        JSR close15
        PLA
        PLA
        LDA DSC
        BEQ l2k
        JMP derr
l2k:    JMP cmdok
lnextp: LDA LLP
        STA LP
        LDA LLP+1
        STA LP+1
        INC LI
        JMP obadv

; lhead: the .OBJ of the part whose name is the token, up to its code. The
; first time its routines into PROCS, the second time what it calls, to LPA
lhead:  JSR takename
        JSR obname
        JSR io_slow
        LDA #0
        TAX
        JSR mkopn
        LDA DEV
        LDX CURLEN
        BEQ lhd5
        LDA CURDEV
lhd5:   TAX
        LDA #3
        TAY
        JSR SETLFS
        LDA #0
        STA STATUS
        JSR OPEN
        LDA #3
        STA LIN
        TAX
        JSR CHKIN
        LDX #0
lhd6:   JSR lget
        CPX #4
        BCS lhd6a
        CMP obid,X
        BEQ lhd6a
        JMP ldisk               ; (ours a moment ago)
lhd6a:  STA L2H-4,X
        INX
        CPX #14
        BNE lhd6
        LDY LI
        LDA LPASS
        BNE lhd7
        LDA LBASE               ; its place
        STA LB,Y
        LDA L2H+3
        CMP #1
        LDA L2H+4
        ADC LBASE
        BCS lhdoom
        CMP #$D0
        BCS lhdoom
        STA LBASE
        LDA L2H+7
        STA LINL,Y
        LDA L2H+8
        STA LINH,Y
lhd7:   LDA LB,Y                ; what its addresses move by: its code
        SEC
        SBC #PBH+1
        STA LDL
        LDA OBVT,Y              ;  its variables
        SEC
        SBC #>PVTOP-256
        STA LDL+1
        LDX L2H+9               ; the texts: past them
        CPX #5
        BCS lhd9
lhd8:   DEX
        BMI lhd9
        LDY #19
lhd8a:  JSR lget
        DEY
        BNE lhd8a
        BEQ lhd8
lhdoom: JMP oom
lhd9:   JSR lget                ;  COMMON's blocks
        STA LN
        LDA #0
        STA LK
lhd10:  LDA LK
        CMP LN
        BEQ lhd14
        LDX #0
lhd11:  JSR lget
        STA LPE,X
        INX
        CPX #9
        BNE lhd11
        LDY #0
        LDX #0
lhd12:  STX LX
        LDX #0
        STX LY
lhd13:  LDA GCB,Y
        EOR LPE,X
        ORA LY
        STA LY
        INY
        INX
        CPX #6
        BNE lhd13
        INY
        INY
        INY
        LDX LX
        LDA LY
        BEQ lhd13a
        INX
        BNE lhd12
lhd13a: LDA LK
        ASL
        ASL
        ASL
        ASL
        ADC #$B1
        STA LY
        SEC
        LDA GCTOP,X
        SBC LY
        LDX LK
        STA LDL+2,X
        INC LK
        BNE lhd10
lhd14:  JSR lget                ;  the routines
        STA LN
        LDA #0
        STA LK
lhd15:  LDA LK
        CMP LN
        BEQ lhd19
        LDX #0
lhd16:  JSR lget
        STA LPE,X
        INX
        CPX #PROCN
        BNE lhd16
        LDX #5
lhd17:  LDA LPE,X
        STA NAME,X
        DEX
        BPL lhd17
        LDX LPASS
        LDA LPE+8
        BNE lhd18
        TXA
        BEQ lhd18a
        JSR lneeds
        JMP lhd18a
lhd18:  TXA
        BNE lhd18a
        JSR lhas
lhd18a: INC LK
        BNE lhd15
lhd19:  RTS
; a routine of the part: into PROCS, for those that wait for it
lhas:   CLC
        LDA LPE+8
        ADC LDL
        STA LPE+8
        JSR pfind
        BCC lha2
        LDY #8
        LDA (Z1),Y
        BNE lhadup
        JSR lcheck
        LDY #7
        LDA LPE+7
        STA (Z1),Y
        INY
        LDA LPE+8
        STA (Z1),Y
        RTS
lha2:   LDA NPROC
        CMP #LPMAX
        BCC lha3
        JMP toomany
lha3:   JSR procptr
        LDY #PROCN-1
lha4:   LDA LPE,Y
        STA (Z1),Y
        DEY
        BPL lha4
        INC NPROC
        RTS
lhadup: LDA #0
        JMP lsay
; one it calls: its address
lneeds: JSR pfind
        BCC lne1
        LDY #8
        LDA (Z1),Y
        BEQ lne1
        JSR lcheck
        LDA LK
        ASL
        TAX
        LDY #7
        LDA (Z1),Y
        STA LPA,X
        INY
        LDA (Z1),Y
        STA LPA+1,X
        RTS
lne1:   LDA #lm_und-lmsgs
        JMP lsay
; the caller's idea of it and the routine itself: PROCS' (Z1) and LPE
lcheck: LDY #6
        LDA (Z1),Y
        CMP LPE,Y
        BNE lhadup
        LDY #9
        LDA (Z1),Y
        CMP LPE,Y
        BEQ lch1
        LDA #lm_arg-lmsgs
        BNE lsay
lch1:
.ifdef FREAL
        INY
        LDA (Z1),Y
        EOR LPE,Y
        AND #$C0
        BNE lch8
        INY
        LDA (Z1),Y
        CMP LPE,Y
        BNE lch8
        LDY #14
        LDA (Z1),Y
        CMP LPE,Y
        BEQ lch9
lch8:   LDA #lm_typ-lmsgs
        BNE lsay
.endif
lch9:   RTS
; message A about the routine NAME, in the part's .OBJ at FNAME; all ends
lsay:   PHA
        LDA FNLEN
        SEC
        SBC #4
        STA LN
        LDX #11
lsy0:   LDA FNAME,X
        STA LPA,X
        DEX
        BPL lsy0
        JSR lclean
        LDA #13
        JSR CHROUT
        LDA #'?'
        JSR CHROUT
        PLA
        TAX
lsy1:   LDA lmsgs,X
        BEQ lsy2
        STX CY
        JSR CHROUT
        LDX CY
        INX
        BNE lsy1
lsy2:   LDX #0
lsy3:   LDA NAME,X
        BEQ lsy4
        STX CY
        JSR CHROUT
        LDX CY
        INX
        CPX #6
        BNE lsy3
lsy4:   LDA LI                  ; (the main file's own call: no part)
        CMP OBNP
        BCS lsy6
        JSR rt_prs
        .byte " IN ",0
        LDX #0
lsy5:   CPX LN
        BEQ lsy6
        LDA LPA,X
        STX CY
        JSR CHROUT
        LDX CY
        INX
        BNE lsy5
lsy6:   LDA #13
        JSR CHROUT
        LDX CSP
        TXS
        SEC
        RTS
lmsgs:  .byte "REDEFINED ",0
lm_und: .byte "UNDEFINED ",0
lm_arg: .byte "ARGUMENT COUNT: ",0
lm_typ: .byte "TYPE MISMATCH: ",0

; the main file's blocks of COMMON: as the parts have them
lcomm:  LDX #0
        LDY #0
lcm1:   CPX GCN
        BEQ lcm9
        LDA CBPL,X
        BNE lcm2
        LDA CBPH,X
        CMP GCTOP,X
        BEQ lcm3                ; (not used here)
lcm2:   SEC
        LDA #0
        SBC CBPL,X
        PHA
        LDA GCTOP,X
        SBC CBPH,X
        CMP GCB+7,Y
        BNE lcmdif
        PLA
        CMP GCB+6,Y
        BNE lcmdif
        LDA CHS,X
        CMP GCB+8,Y
        BNE lcmdif
lcm3:   TYA
        CLC
        ADC #9
        TAY
        INX
        BNE lcm1
lcm9:   RTS
lcmdif: LDA #$FF
        STA CURLINE
        STA CURLINE+1
        JSR cerr
        .byte "COMMON MISMATCH",0

; the main file's calls of the parts' routines
lmain:  LDA #0
        STA LX
lmn1:   LDA NPFIX
        BEQ lcm9
        DEC NPFIX
        LDX LX
        INC LX
        INC LX
        INC LX
        LDA LPFIX,X
        CMP #$FF
        BEQ lmn1
        LDY LPFIX+1,X
        STY Z2
        LDY LPFIX+2,X
        STY Z2+1
        JSR procptr
        LDY #7
        LDA (Z1),Y
        PHA
        INY
        LDA (Z1),Y
        BEQ lmn8
        LDY #1
        STA (Z2),Y
        DEY
        PLA
        STA (Z2),Y
        JMP lmn1
lmn8:   PLA
        LDY #5
lmn9:   LDA (Z1),Y
        STA NAME,Y
        DEY
        BPL lmn9
        LDA #lm_und-lmsgs
        JMP lsay
; the calls of the code that each part runs first
lstub:  LDA OBSTB
        STA Z2
        LDA OBSTB+1
        STA Z2+1
        LDX #0
        LDY #0
lst1:   CPX OBNP
        BEQ lst9
        LDA LINH,X
        BEQ zlst2
        LDA #$20
        STA (Z2),Y
        INY
        LDA LINL,X
        STA (Z2),Y
        INY
        CLC
        LDA LINH,X
        ADC LB,X
        SEC
        SBC #PBH+1
        STA (Z2),Y
        INY
        BNE zlst3
zlst2:   INY
        INY
        INY
zlst3:   INX
        BNE lst1
lst9:   RTS

; the code: from the disk, its addresses set
lbody:  LDX LI
        LDA #0
        STA Z2
        STA LCNT
        LDA LB,X
        STA Z2+1
lbo1:   JSR lget
        TAX
        BEQ lbo9
        BMI lbo3
        STA LN
lbo2:   JSR lget
        JSR zlstore
        DEC LN
        BNE lbo2
        BEQ lbo1
lbo3:   CMP #$C0
        BCS lbo5
        AND #$3F
        TAX
        JSR lget
        CLC
        ADC LDL,X
        JSR zlstore
        JMP lbo1
lbo5:   AND #$3F
        ASL
        TAX
        LDA LPA,X
        JSR zlstore
        LDA LPA+1,X
        JSR zlstore
        JMP lbo1
lbo9:   LDA OBWHAT              ; MAKE: to the next page
        BEQ lst9
lbo10:  LDA LCNT
        BEQ lst9
        LDA #0
        JSR zlstore
        JMP lbo10
zlstore: INC LCNT
        LDY OBWHAT
        BNE lput
        STA (Z2),Y
        INC Z2
        BNE lsr9
        INC Z2+1
lsr9:   RTS
lget:   STX L2X
        STY L2Y
        JSR CHRIN
        LDX L2X
        LDY STATUS
        BEQ lge1
        CPY #$40
        BNE ldisk
lge1:   LDY L2Y
        CMP #0
        RTS
ldisk:  JSR lclean
        LDA #$FF
        STA CURLINE
        STA CURLINE+1
        JSR cerr
        .byte "DISK",0
; A to the disk
lput:   LDY LBN
        STA LBUF,Y
        INC LBN
        BNE lsr9
lflush: STX L2X                 ; (up to LBN; 0: all)
        JSR CLRCHN
        LDX #1
        JSR CHKOUT
        LDY #0
lfl1:   STY L2Y
        LDA LBUF,Y
        JSR CHROUT
        LDY L2Y
        INY
        CPY LBN
        BNE lfl1
        LDA #0
        STA LBN
        JSR CLRCHN
        LDX LIN
        BEQ lfl2
        JSR CHKIN
lfl2:   LDX L2X
        RTS
lclin:  LDA #0
        STA LIN
        JSR CLRCHN
        LDA #3
        JSR CLOSE
        JMP io_fast
; it went wrong: the files closed, the half program away
lclean: JSR lclin
        LDA LOUT
        BEQ l2n9
        LDA #1
        JSR CLOSE
        JSR close15
        JSR l2name
        JSR mkscr
        JMP dstatus
l2name: LDX #20
l2n1:   LDA L2FN,X
        STA FNLEN,X
        DEX
        BPL l2n1
l2n9:   RTS

; MAKE: the program's file, the runtime and the main file in it
lmake:  JSR l2name
        JSR mkscr
        JSR dstatus
        LDA DSC
        CMP #20
        BCC lmk1
        JMP derr
lmk1:
.ifdef FREAL
        LDA LBASE               ; REAL's routines and what puts them there: below BASIC's ROM
        LDX RUSED
        BEQ lmk1a
        CLC
        ADC #RLPAGES+1
        CMP #$A1
        BCC lmk1a
        JMP oom
lmk1a:  LDA #32
        LDX RUSED
        BEQ lmk2
        LDA #'E'
lmk2:   STA proghdr+PHE1
        STA proghdr+PHE2
.endif
        JSR io_slow
        JSR open15
        LDA #4
        LDX #0
        JSR mkopn
        LDX FNLEN
        LDA #'P'
        STA OPNBUF+1,X
        LDA #1
        TAY
        LDX DEV
        JSR SETLFS
        JSR OPEN
        JSR dstat0
        LDA DSC
        BEQ lmk3
        LDA #1
        JSR CLOSE
        JMP derr
lmk3:   INC LOUT
        JSR io_slow
        JSR hswap
        LDA #<rt_main
        LDX #>rt_main
.ifdef FREAL
        LDY RUSED               ; (REAL's routines are behind all: to C000 first)
        BEQ lmk4
        LDA #0
        LDX LBASE
lmk4:
.endif
        STA entry+1
        STX entry+2
        LDA #>MKTOP
        STA zi1+3
        LDA #<PRGSTART
        JSR lput
        LDA #>PRGSTART
        JSR lput
        LDA #<PRGSTART
        STA Z2
        LDA #>PRGSTART
        STA Z2+1
lmk5:   LDY #0
        LDA (Z2),Y
        JSR lput
        INC Z2
        BNE lmk6
        INC Z2+1
lmk6:   LDA Z2
        CMP CP
        BNE lmk5
        LDA Z2+1
        CMP CP+1
        BNE lmk5
        LDX CP                  ; to the next page
        BEQ lmk8
lmk7:   LDA #0
        JSR lput
        INX
        BNE lmk7
lmk8:   JSR hswap               ; FORTRAN as it was
        LDA #<warm
        STA entry+1
        LDA #>warm
        STA entry+2
        LDA #>DATATOP
        STA zi1+3
        RTS
; MAKE: REAL's routines at the end
lreal:
.ifdef FREAL
        LDA RUSED
        BEQ lrl9
        LDA #<OBJ               ; (made where the main file was, for where they will be)
        STA CP
        LDA #>OBJ
        STA CP+1
        JSR rmake
        LDX #2
lrl1:   LDY rmkat,X
        SEC
        LDA OBJ,Y
        SBC #<OBJ
        STA OBJ,Y
        LDA OBJ+1,Y
        SBC #>OBJ
        CLC
        ADC LBASE
        STA OBJ+1,Y
        DEX
        BPL lrl1
        LDA #<OBJ
        STA Z2
        LDA #>OBJ
        STA Z2+1
lrl2:   LDY #0
        LDA (Z2),Y
        JSR lput
        INC Z2
        BNE lrl3
        INC Z2+1
lrl3:   LDA Z2
        CMP CP
        BNE lrl2
        LDA Z2+1
        CMP CP+1
        BNE lrl2
.endif
lrl9:   RTS

LPASS:  .byte 0
LOUT:   .byte 0
LIN:    .byte 0
LBN:    .byte 0
LBASE:  .byte 0
LI:     .byte 0
LN:     .byte 0
LK:     .byte 0
LX:     .byte 0
LY:     .byte 0
LCNT:   .byte 0
L2X:    .byte 0
L2Y:    .byte 0
LLP:    .res 2
LB:     .res 12
LINL:   .res 12
LINH:   .res 12
