; ===================================================================
; COPY NAME. (0.27; the user, 2027-01-01: "split big programs into smaller
; parts stored in separate files"): cob.asm's, docs/languages/LANGUAGES.md
; ===================================================================
; The text of NAME.CBL, as if it stood there. RUN goes through the source
; once, so a part is never kept: the lexer takes its lines from the disk
; (cpline), then goes on behind the period. One deep, as in the standard.
; A program made by MAKE has its source in it and reads that at its start: MAKE
; puts the parts behind it in the order of their COPYs (cpmake, PARTN: how
; many), and there COPY takes the next one of those, not the disk.
; INPART: $80 in a part from the disk, 1 in one behind the source.
; cerr: a part left open
cpab:   BIT INPART
        BPL cpb8
        LDA #2
        JMP rt_fclose
cpb8:   RTS
; MAKE (after prep: all of it is well): the parts the source names to behind it,
; then the pieces it uses (pcs.inc); PCTO behind all
cpmake: LDA PCMSK               ; the room it had without its pieces
        JSR pcsum
        CLC
        LDA DTOP
        ADC PCTOT
        STA PCROOM
        LDA DTOP+1
        ADC PCTOT+1
        STA PCROOM+1
        LDA CP
        STA PCTOK
        LDA CP+1
        STA PCTOK+1
        LDA PCMSK               ; (big numbers: only its run tells, so always)
        ORA #1
        STA PCUSE
        LDA SRCOUT
        PHA
        JSR srcback             ; the source back from bank 1 or the REU
        JSR srcend
        JSR cpz21
        STA CPPT
        STX CPPT+1
        STA CPTP
        STX CPTP+1
        LDX #PC_COPY
        LDA pcbit,X
        AND PCUSE
        BEQ cpm3
        LDA CPPT                ; (COPY's own piece: below the items' end)
        STA CP
        LDA CPPT+1
        STA CP+1
        INC CPMODE
        JSR lxstart
cpm1:   JSR next
        LDA TOK
        BNE cpm1
        STA CPMODE
        JSR cmdmode
        JSR pcreset
cpm3:   LDA CPPT
        STA PCTO
        LDA CPPT+1
        STA PCTO+1
        JSR pcmake
        PLA
        BNE cpm2                ; the tokens, when the made program has no REU,
        CLC                     ;  come behind the source and the parts: room?
        LDA PCTOK
        ADC PCTO
        TAX
        LDA PCTOK+1
        ADC PCTO+1
        TAY
        TXA
        SEC
        SBC CPTP
        TAX
        TYA
        SBC CPTP+1
        CPX PCROOM
        SBC PCROOM+1
        BCC cpm2
        JMP oom
cpm2:   RTS
; Z2 = the source's end, the parts behind it too (a made program's, MAKE's)
srctail: JSR srcend
        LDX PARTN
        BEQ cpx4
cpx1:   INC Z2
        BNE cpx2
        INC Z2+1
cpx2:   JSR se1
        DEX
        BNE cpx1
cpx4:   RTS
cpz21:  LDA Z2                  ; A/X = Z2 + 1
        LDX Z2+1
        CLC
        ADC #1
        BCC cpx3
        INX
cpx3:   RTS
; before the first line: where the first part behind the source is
cpinit: LDA #0
        STA INPART
        STA CPLST+1
        LDA PARTN
        BEQ cpx3
        JSR srcend
        JSR cpz21
.ifdef C128
        SEC                     ; (in bank 1)
        SBC #<SRC-SRC1
        STA CPNX
        TXA
        SBC #>SRC-SRC1
        STA CPNX+1
.else
        STA CPNX
        STX CPNX+1
.endif
        RTS
; an error while it runs: of which part?
cpwho0: LDA CPLST+1
        BEQ inof9
        JMP cpwho
; cerr: an error in a part
inof:   LDA INPART
        BPL inof9               ; (one behind the source: no name there)
        LDA #0
        STA INPART
        JMP inof1
inof9:  RTS
s_copy: .byte "COPY"
PARTN:  .byte 0                 ; the parts behind the source (in the file: 0)
CPMODE: .byte 0                 ; 1: MAKE puts them there
;@PIECE COPY
copy:   LDA INPART
        BEQ cpy1
        JSR cerr
        .byte "COPY IN A COPY",0
cpy1:   JSR next                ; its name, a word or a text
        LDA TOK
        CMP #T_ID
        BNE cpy3
        LDX NLEN
        STX STRLEN
cpy2:   LDA NAME,X
        STA STRBUF,X
        DEX
        BPL cpy2
        LDA #T_STR
        STA TOK
cpy3:   JSR cpswap              ; (MAKE's name kept)
        JSR takename
        LDA TOK
        CMP #TK_PERIOD
        BEQ cpy4
        JMP synerr
cpy4:   JSR addext
        LDA CPMODE
        BEQ cpy5
        JSR cpgath              ; MAKE: to behind the source
        JMP nx0
cpy5:   LDX #1                  ; where to go on
cpy6:   LDA LP,X
        STA CPLP,X
        LDA TP,X
        STA CPTP,X
        LDA CP,X
        STA CPST,X
        DEX
        BPL cpy6
        LDA PARTN
        BEQ cpy7
        JSR cpswap
        LDA CPNX
        STA LP
        LDA CPNX+1
        STA LP+1
        INC INPART
        BNE cpy8
cpy7:   JSR cpopen
        LDA #$80
        STA INPART
cpy8:   JSR lxline
        JMP nx0
; the next line of the part on the disk (lxline)
cpline: JSR cpget
        BCS cppop
        LDA #<IBUF+3
        STA TP
        LDA #>IBUF+3
        STA TP+1
        LDA CPNO
        STA SRCLN
        LDA CPNO+1
        STA SRCLN+1
        JMP lxl0
; the part's end: back to the line with the COPY, behind its period
cppop:  BIT INPART
        BPL cpp1
        JSR cpclos
        JSR cpnode
        JMP cpp2
cpp1:   CLC                     ; (behind the source: the next one)
        LDA LP
        ADC #1
        STA CPNX
        LDA LP+1
        ADC #0
        STA CPNX+1
cpp2:   LDA #0
        STA INPART
        LDA CPLP
        STA LP
        LDA CPLP+1
        STA LP+1
        JSR lxline              ; (from the REU or bank 1: fetched again)
        LDA CPTP
        STA TP
        LDA CPTP+1
        STA TP+1
        RTS
; the file's name and the part's change places
cpswap: LDX #20
cps1:   LDA FNLEN,X
        PHA
        LDA INNLEN,X
        STA FNLEN,X
        PLA
        STA INNLEN,X
        DEX
        BPL cps1
        RTS
; the part opened (its name to INNLEN), from the drive the source came from
cpopen: LDA DEV
        PHA
        LDA CURLEN
        BEQ cpo1
        LDA CURDEV
        STA DEV
cpo1:   JSR ropen
        BCC cpo2
        LDA EXTF                ; (as LOAD: the name without .CBL)
        BEQ cpo2
        LDA DSC
        CMP #62
        BNE cpo2
        JSR dropext
        JSR ropen
cpo2:   PLA
        STA DEV
        PHP
        JSR cpswap
        PLP
        BCS cpo3
        LDA #2                  ; in blocks: a record's buffer, free until
        JSR rt_fin              ;  the program runs
        LDA #<RELBUF
        STA RBP
        LDA #>RELBUF
        STA RBP+1
        LDA #0
        STA RBN
        STA RSTOP
        STA CPEND
        STA CPNO
        STA CPNO+1
        LDA #1
        STA RBN+1
        JSR rt_frst
        JMP io_fast
cpo3:   LDA DSC
        CMP #62
        BEQ cpo4
        JMP derr                ; (the drive's own words)
cpo4:   JSR cerr
        .byte "FILE NOT FOUND",0
cpclos: JSR rt_fend
        LDA #2
        JSR rt_fclose
        JSR close15
.ifdef C128
        JMP fzinit              ; (f_read had the zero page)
.else
        RTS
.endif
; the part's next line -> IBUF+3, CPN its length (80 at most, as LOAD),
; CPNO its number (10, 20 ...); C set: there is none
cpget:  LDA CPEND
        BNE cpge
        STA CPN
cpg1:   JSR rt_getc
        TAY
        LDA RST
        AND #$BF
        BNE cpgx
        TYA
        BEQ cpg2
        CMP #13
        BEQ cpg3
        LDX CPN
        CPX #80
        BCS cpg2
        STA IBUF+3,X
        INC CPN
cpg2:   BIT RST
        BVC cpg1
        INC CPEND               ; the end, without a RETURN
        LDA CPN
        BEQ cpge
        BNE cpg4
cpg3:   BIT RST
        BVC cpg4
        INC CPEND
cpg4:   LDX CPN
        LDA #0
        STA IBUF+3,X
        JSR numoff              ; (its number, NUMBERS: editor.asm)
        STX CPN
        CLC
        LDA CPNO
        ADC #10
        STA CPNO
        BCC cpb9
        INC CPNO+1
        CLC
cpb9:   RTS
cpge:   SEC
        RTS
cpgx:   AND #$20
        BNE cpgs
        JSR cerr
        .byte "DISK",0
cpgs:   JSR cerr
        .byte "BREAK",0
; one part, as the source's lines, to CPPT
cpgath: JSR cpopen
        LDA #$80
        STA INPART
cpt1:   JSR cpget
        BCS cpt5
        LDA CPNO
        STA IBUF+1
        LDA CPNO+1
        STA IBUF+2
        LDA CPN
        ADC #4                  ; (C clear)
        STA IBUF
        ADC CPPT                ; (and its end's 0)
        TAX
        LDA CPPT+1
        ADC #0
        CPX #<SRCTOP-1
        SBC #>SRCTOP-1
        BCC cpt2
        JMP oom
cpt2:   LDY IBUF
        JSR cpput
        JMP cpt1
cpt5:   LDA #0                  ; the end: a line of length 0
        STA IBUF
        LDY #1
        JSR cpput
        INC PARTN
        LDA #0
        STA INPART
        JMP cpclos
; Y bytes of IBUF to CPPT, which moves on
cpput:  LDA CPPT
        STA Z2
        LDA CPPT+1
        STA Z2+1
        TYA
        PHA
cpu1:   DEY
        LDA IBUF,Y
        STA (Z2),Y
        TYA
        BNE cpu1
        PLA
        CLC
        ADC CPPT
        STA CPPT
        BCC cpu2
        INC CPPT+1
cpu2:   RTS
; An error while the program runs: of which part? Each part with tokens has a
; note, among the items: the one before (2), where its tokens begin (2) and
; end (2), its name's length, its name.
cpnode: LDA CP
        CMP CPST
        BNE ycpn1
        LDA CP+1
        CMP CPST+1
        BEQ cpnod9              ; (only data: nothing that runs)
ycpn1:   SEC
        LDA DTOP
        SBC INNLEN
        TAX
        BCS ycpn2
        DEC DTOP+1
        SEC
ycpn2:   TXA
        SBC #7
        STA DTOP
        BCS ycpn3
        DEC DTOP+1
ycpn3:   JSR chkmem
        LDA Z2
        PHA
        LDA Z2+1
        PHA
        LDA DTOP
        STA Z2
        LDA DTOP+1
        STA Z2+1
        LDY #0
        LDA CPLST
        STA (Z2),Y
        INY
        LDA CPLST+1
        STA (Z2),Y
        INY
        LDA CPST
        STA (Z2),Y
        INY
        LDA CPST+1
        STA (Z2),Y
        INY
        LDA CP
        STA (Z2),Y
        INY
        LDA CP+1
        STA (Z2),Y
        LDX #0
ycpn4:   INY
        LDA INNLEN,X
        STA (Z2),Y
        INX
        CPX INNLEN
        BCC ycpn4
        BEQ ycpn4
        LDA Z2
        STA CPLST
        LDA Z2+1
        STA CPLST+1
        PLA
        STA Z2+1
        PLA
        STA Z2
        RTS
cpnod9: RTS
; rterr: " OF NAME" when XP is in a part
cpwho:  LDA CPLST
        LDX CPLST+1
cpw1:   STA Z2
        STX Z2+1
        TXA
        BEQ cpw9
        LDY #2                  ; behind its begin, at its end at most
        LDA (Z2),Y
        CMP XP
        INY
        LDA (Z2),Y
        SBC XP+1
        BCS cpw2
        INY
        LDA (Z2),Y
        CMP XP
        INY
        LDA (Z2),Y
        SBC XP+1
        BCC cpw2
        LDX #0
        LDY #6
cpw3:   LDA (Z2),Y
        STA INNLEN,X
        INY
        INX
        CPX #17
        BNE cpw3
        BEQ inof1
cpw2:   LDY #1
        LDA (Z2),Y
        TAX
        DEY
        LDA (Z2),Y
        JMP cpw1
inof1:  JSR rt_prs
        .byte " OF ",0
        LDX #0
inof2:  CPX INNLEN
        BEQ cpw9
        LDA INNAME,X
        JSR CHROUT
        INX
        BNE inof2
cpw9:   RTS
;@ENDPIECE
