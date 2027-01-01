; ===================================================================
; INCLUDE 'NAME' (0.29; the user: "split big programs into smaller parts
; stored in separate files"): comp.asm's, put in where it says @INCL
; ===================================================================
; The lines of NAME.FOR, compiled as if they stood here. The part is read as
; LOAD reads it, its lines numbered 10, 20 ..., to behind the source: on the
; C128 in bank 1, on the C64 in what the editor has free. The C64 goes
; through the program twice (prescan): the parts that fit one behind the
; other stay for the second time (INKEEP); when one does not, each has all of
; the room for itself and is read twice. One deep.
; INPART: in a part (INPST its start, INNAME its name, INLP the line to go on
; after); INCGO: one to go into, after this line.
h_incl: LDA TOK
        CMP #T_STR
        BEQ inc0
        JMP synerr
inc0:   LDA INPART
        BEQ inc1
        JSR cerr
        .byte "INCLUDE IN A PART",0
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
        LDA INPNX                 ; the next free place; there already?
        LDX INPNX+1
        BIT INKEEP
        BVS inc8
        BMI inc3
inc2a:  LDA INTOP
        LDX INTOP+1
.else
        LDA INTOP
        LDX INTOP+1
.endif
inc3:   STA INPST
        STX INPST+1
        JSR pread
.ifdef FREAL
        CMP #P_FULL
        BNE inc5
        LDA INKEEP               ; no room behind the others: alone, then
        BPL inc4
        LDA #0
        STA INKEEP
        BEQ inc2a
inc4:   LDA #P_FULL
.endif
inc5:   TAX                     ; what went wrong: the drive and the name
        LDA INDEV                ;  back first
        STA DEV
        JSR pswap
        LDA #T_EOL
        STA TOK
        DEX
        BMI inc9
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
        LDA #0
        BEQ inc5
.endif
inc9:   RTS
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
pread:  JSR ropen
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
.ifdef FBANK1
        JSR ldbuf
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
; the line in IBUF+3 (TLEN) to INPP, which moves on; C set: no room
pline:  LDX TLEN
        BNE pln1
        LDA #32
        STA IBUF+3
        INX
pln1:   LDA #0
        STA IBUF+3,X
        STA TLEN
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
        SBC #>PLIMIT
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
        RTS
; the line is done and LP at the next: into the part it asked for
pgoin:  LDA INCGO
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
.ifdef FREAL
        CLC
        LDA LP
        ADC #1
        STA INPNX
        LDA LP+1
        ADC #0
        STA INPNX+1
.endif
        LDA INLP
        STA LP
        LDA INLP+1
        STA LP+1
        DEC INPART
        SEC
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
