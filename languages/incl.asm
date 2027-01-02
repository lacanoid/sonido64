; ===================================================================
; INCLUDE 'NAME' (0.29; the user: "split big programs into smaller parts
; stored in separate files"): comp.asm's, put in where it says @INCL
; ===================================================================
; The lines of NAME.FOR, compiled as if they stood here. The part is read as
; LOAD reads it, its lines numbered 10, 20 ..., to behind the source: on the
; C128 in bank 1, on the C64 in what the editor has free. The C64 goes
; through the program twice (prescan): the parts that fit one behind the
; other stay for the second time (INKEEP); when one does not, all begins again
; and each is read when it is wanted, into the same room. Two deep.
; INPART: in a part (INPST its start, INNAME its name, INLP the line to go on
; after); INCGO: one to go into, after this line.
h_incl: LDA TOK
        CMP #T_STR
        BEQ inc0
        JMP synerr
inc0:   LDA PMODE               ; (a part compiled on its own: not here)
        BEQ inc0x
        JSR OBXC
        BCC inc0x
        JMP next
inc0x:  LDA INPART
        BEQ inc1
        CMP #2
        BCC inc0a
        JSR cerr
        .byte "INCLUDE TOO DEEP",0
inc0a:  LDX #26                 ; the part around this one: kept
inc0b:  LDA INNLEN,X
        STA INSAV,X
        DEX
        BPL inc0b
inc1:   JSR pswap               ; (MAKE's name kept)
        JSR takename
        JSR addext
        LDA DEV                 ; the drive the source came from
        STA INDEV
        LDA CURLEN
        BEQ inc2
        LDA CURDEV
        STA DEV
inc2:   INC INCGO
.ifdef FREAL
        LDA INPNX               ; the next free place; there already?
        LDX INPNX+1
        BIT INKEEP
        BVC inc2b
        JMP inc8
inc2b:  BMI inc3
.endif
        LDA INTOP
        LDX INTOP+1
        LDY INPART
        BEQ inc3
        LDA INEND
        LDX INEND+1
inc3:   STA INPST
        STX INPST+1
.ifdef FREAL
        CMP #<PBUF              ; (the source is where the part is read through: no room)
        TXA
        SBC #>PBUF
        LDA #P_FULL
        BCS inc4
.endif
        JSR pread
inc4:
.ifdef FREAL
        CMP #P_FULL
        BNE inc5
        BIT INKEEP              ; no room for all: again from the first line,
        BPL inc5                ;  each part read when it is wanted
        LDA INDEV
        STA DEV
        JSR pswap
        LDX CSP
        TXS
        LDA #0
        JMP cpk
.endif
inc5:   TAX                     ; what went wrong: the drive and the name
        LDA INDEV                ;  back first
        STA DEV
        JSR pswap
        LDA #T_EOL
        STA TOK
        DEX
        BMI inc9
        TXA
        PHA
        LDA INPART              ; (the line is of the part around it)
        BEQ inc5a
        JSR inpop
inc5a:  PLA
incer:  TAX
        BEQ incnf
        DEX
        BEQ incfu
        DEX
        BEQ incbr
        JSR cerr
        .byte "DISK",0
incnf:  JSR cerr
        .byte "FILE NOT FOUND",0
incfu:  JMP oom
incbr:  JSR cerr
        .byte "BREAK",0
.ifdef FREAL
inc8:   STA INPST
        STX INPST+1
        STA Z2
        STX Z2+1
        JSR se1                 ; (to its end)
        LDA Z2
        STA INPP
        LDA Z2+1
        STA INPP+1
        LDA #0
        BEQ inc5
.endif
inc9:   CLC                     ; behind it: the next, one in it
        LDA INPP
        ADC #1
        STA INEND
        STA INPNX
        LDA INPP+1
        ADC #0
        STA INEND+1
        STA INPNX+1
        RTS
inpop:  LDX #26
inp1:   LDA INSAV,X
        STA INNLEN,X
        DEX
        BPL inp1
        RTS
; the file's name and the part's change places
pswap:  LDY #20
psw1:   LDA FNLEN,Y
        PHA
        LDA INNLEN,Y
        STA FNLEN,Y
        PLA
        STA INNLEN,Y
        DEY
        BPL psw1
        RTS
; FNAME on DEV to INPST; A: how it went
P_NONE = 1
P_FULL = 2
P_STOP = 3
P_DISK = 4
pread:
.ifdef FREAL
        LDX #>PLIMIT
        LDA INPST+1
        CMP #$A0
        BCS prdx
        LDX #BMAPH-1            ; (a part, into the programs' room: objmake.asm)
prdx:   STX PLIM
.endif
        JSR ropen
        BCC prd1
        LDA EXTF                ; (as LOAD: the name without .FOR)
        BEQ prd0
        LDA DSC
        CMP #62
        BNE prd0
        JSR dropext
        JSR ropen
        BCC prd1
prd0:   LDX #P_NONE
        LDA DSC
        CMP #62
        BEQ prd0a
        LDX #P_DISK
prd0a:  TXA
        PHA
        JMP prd9
prd1:   LDA #2
        JSR rt_fin
        JSR pbufs
        JSR rt_frst
        JSR io_fast
        LDA INPST
        STA INPP
        LDA INPST+1
        STA INPP+1
        LDA #0
        STA TLEN
        STA LNUM+1
        LDA #10
        STA LNUM
prd2:   JSR rt_getc
        STA LCH
        LDA RST
        STA LST
        AND #$BF
        BNE prd7
        LDA LCH
        BEQ prd4
        CMP #13
        BEQ prd3
        LDX TLEN
        CPX #80
        BCS prd4                ; (cut, as LOAD does)
        STA IBUF+3,X
        INC TLEN
        BNE prd4
prd3:   JSR pline
        BCS prd6
prd4:   BIT LST
        BVC prd2
        LDA TLEN
        BEQ prd5
        JSR pline
        BCS prd6
prd5:   LDA #0                  ; the end: a line of length 0
        STA IBUF
        LDX #1
        JSR pput
        LDA #0
        .byte $2C
prd6:   LDA #P_FULL
        .byte $2C
prd6a:  LDA #P_STOP
        .byte $2C
prd6b:  LDA #P_DISK
        PHA
        JSR rt_fend
        LDA #2
        JSR rt_fclose
prd9:   JSR close15
        PLA
        RTS
prd7:   AND #$20
        BNE prd6a
        BEQ prd6b
; the buffer a file is read and written through
pbufs:
.ifdef FBANK1
        JSR ldbuf
        LDA #5                  ; (the compiler's tables behind it: comp.asm)
        STA RBN+1
.else
        LDA #<PBUF              ; (the programs' room is in use)
        STA RBP
        LDA #>PBUF
        STA RBP+1
        LDA #0
        STA RBN
        STA RSTOP
        LDA #1
        STA RBN+1
.endif
        RTS
; the line in IBUF+3 (TLEN) to INPP, which moves on; C set: no room
pline:  LDX TLEN
        BNE pln1
        LDA #32
        STA IBUF+3
        INX
pln1:   LDA #0
        STA IBUF+3,X
        STA TLEN
        JSR numoff              ; (its number, NUMBERS)
        TXA
        CLC
        ADC #4
        STA IBUF
        TAX
        LDA LNUM
        STA IBUF+1
        LDA LNUM+1
        STA IBUF+2
        CLC                     ; (and its end's 0)
        LDA INPP
        ADC IBUF
        TAY
        LDA INPP+1
        ADC #0
        CPY #<PLIMIT
.ifdef FREAL
        SBC PLIM
.else
        SBC #>PLIMIT
.endif
        BCS pln9
        JSR pput
        CLC
        LDA INPP
        ADC IBUF
        STA INPP
        BCC pln2
        INC INPP+1
        CLC
pln2:   LDA LNUM
        ADC #10
        STA LNUM
        BCC pln9
        INC LNUM+1
        CLC
pln9:   RTS
; X bytes of IBUF to INPP
.ifdef FBANK1
pput:   STX FZC
        LDA INPP
        STA FZD
        LDA INPP+1
        STA FZD+1
        LDA #<IBUF
        STA FZS
        LDA #>IBUF
        STA FZS+1
        LDA #0
        STA FZC+1
        JSR fzinit              ; (f_read had the zero page)
        LDA #CR_RAM0
        LDX #CR_RAM1
        JMP b1copy
.else
pput:   LDA INPP
        STA Z2
        LDA INPP+1
        STA Z2+1
        LDY #0
ppt1a:  LDA IBUF,Y
        STA (Z2),Y
        INY
        DEX
        BNE ppt1a
        RTS
.endif
; INTEGER F, then F(X): a function, when there is one of that name or another
; part may have it; not the one that is being compiled
eifun:  LDA UNIT
        CMP #3
        BNE eif1
        LDA SYM                 ; (its result is its first name)
        CMP #<LOCSYM
        BNE eif1
        LDA SYM+1
        CMP #>LOCSYM
        BEQ eif2
.ifdef FREAL
eif1:   LDA PMODE               ; (one program: prescan has them all)
        BNE eif3
        JSR pfind
        BCS eif3
.else
eif1:   JMP e_call              ; (no prescan: UNDEFINED if there is none)
.endif
eif2:   JMP notarr
.ifdef FREAL
eif3:   JMP e_calld
.endif
; before the first line: no part, and where they go
pinit:  LDA #0
        STA INPART
        STA INCGO
.ifdef FBANK1
        CLC
        LDA #<SRC1
        ADC SRCN
        STA INTOP
        LDA #>SRC1
        ADC SRCN+1
        STA INTOP+1
.else
        JSR srcend
        CLC
        LDA Z2
        ADC #1
        STA INTOP
        STA INPNX
        LDA Z2+1
        ADC #0
        STA INTOP+1
        STA INPNX+1
.endif
        LDA PMODE
        BNE obh3
        RTS
obh3:   JMP OBXC+3
; the line is done and LP at the next: into the part it asked for
pgoin:  LDA PMODE
        BEQ pgo1
        JSR OBXC+12
pgo1:
        LDA INCGO
        BEQ pgo9
        LDA LP
        STA INLP
        LDA LP+1
        STA INLP+1
        LDA INPST
        STA LP
        LDA INPST+1
        STA LP+1
        LDA #0
        STA INCGO
        INC INPART
pgo9:   RTS
; the end at LP: a part's? C set: back behind its INCLUDE
pback:  LDA INPART
        BEQ pbk9
        CMP PMODE               ; (a part compiled on its own ends: 1, 1)
        BEQ pbk9
        LDA INLP
        STA LP
        LDA INLP+1
        STA LP+1
        DEC INPART
        BEQ pbk1
        JSR inpop
pbk1:   SEC
        RTS
pbk9:   CLC
        RTS
; an error's line: of a part, which one (cerr)
inof:   LDA INPART
        BEQ inof9
        JSR rt_prs
        .byte " OF ",0
        LDX #0
inof1:   CPX INNLEN
        BEQ inof9
        LDA INNAME,X
        STX CY
        JSR CHROUT
        LDX CY
        INX
        BNE inof1
inof9:  RTS
; (0.29) plook's end: the number's kind, the name before it back
pfound: STA TOK
        LDX #5
pfo1:   LDA PNAME,X
        STA NAME,X
        DEX
        BPL pfo1
        RTS
; (0.29) comm.asm's calls from the compiler: a routine begins; a name's size
inunit:
.ifdef FREAL
        BIT XUSED
        BPL inu9
.endif
        LDA DP
        STA CMDP
        LDA DP+1
        STA CMDP+1
        LDA CP
        STA CMCP
        LDA CP+1
        STA CMCP+1
        LDX #CMBLKN-1
        LDA #0
cmu1:   STA CMPOS,X
        DEX
        BPL cmu1
        RTS
insize:
.ifdef FREAL
        BIT XUSED
        BPL inu9
.endif
        LDA NLOC
        ASL
        TAX
        LDA TMPW2
        STA LSZ,X
        LDA TMPW2+1
        STA LSZ+1,X
        RTS
.ifdef FREAL
; (prescan) COMMON, PARAMETER: their part from under the I/O, the constants'
; table below it
xneed:  BIT XUSED
        BMI inu9
        LDY #10
        JSR ioget
        LDY #18
        JSR sumck
        LDA #$80
        STA XUSED
xktop:  LDA PMODE               ; (a part compiled on its own: below its map)
        LSR
        BCC xkt1
        LDA #0
        LDX #BMAPH
        BNE xkt2
xkt1:   LDA #<COML
        LDX #>COML
xkt2:   STA KTOP
        STA KP
        TXA
        STA KTOP+1
        STA KP+1
inu9:   RTS
.endif
;@OBJ
