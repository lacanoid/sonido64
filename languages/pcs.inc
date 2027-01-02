; ===================================================================
; (0.27) optional pieces (pieces.py; docs/languages/PARTS.md): loaded and
; linked when a program first asks for one.
;
; A piece goes below the items (DTOP), at any time: the tokens grow up from
; below, the items down. Each RUN begins without any (pcinit). The library
; is in bank 1 (C128), in the REU (once read, xdos64's block COBOL.LIB), or
; on the disk: COBOL.LIB, beside the language.
;
; A program made by MAKE has its pieces (PCTOT bytes) behind its source, as they
; are at the items' end; its start brings them there (pcmove). Nothing else is
; loaded then: no library is needed.
; ===================================================================
PCBN   = 32                     ; the library is read in pieces of this length
; a stub's JSR: the piece loaded, then on through the stub. All registers kept
pcget:  PHP
        STA PCA
        STX PCX
        STY PCY
        PLA
        STA PCP
        PLA                     ; the stub + 2
        STA PCR
        PLA
        STA PCR+1
        LDX #PCN-1              ; whose is it?
pcg1:   LDA PCR
        CMP pcsl,X
        LDA PCR+1
        SBC pcsh,X
        BCS pcg2
        DEX
        BPL pcg1
pcg2:   JSR pcload
        SEC
        LDA PCR
        SBC #2
        STA pcj+1
        LDA PCR+1
        SBC #0
        STA pcj+2
        LDA PCP
        PHA
        LDA PCA
        LDX PCX
        LDY PCY
        PLP
pcj:    JMP 0
; piece X, when it is not there yet
pcneed: LDA pcbit,X
        AND PCMSK
        BEQ pcload
        RTS
pcbit:  .byte 1,2,4,8,16,32,64,128
; piece X to below the items
pcload: LDA PCTOT
        ORA PCTOT+1
        BEQ pcl1
        JSR cerr                ; (a made program has all it needs)
        .byte "PIECE",0
pcl1:   STX PCI
        LDA pcbit,X
        ORA PCMSK
        STA PCMSK
        SEC
        LDA DTOP
        SBC pcszl,X
        STA PCTO
        LDA DTOP+1
        SBC pcszh,X
        STA PCTO+1
        BCC pcoom
        LDA CP                  ; room? while it runs, .DBF files have theirs
        LDY CP+1                ;  behind the tokens (dbf.inc)
        LDX PCRT
        BEQ pcl2
        LDA EOFPOS
        LDY EOFPOS+1
        INY
        INY
pcl2:   CMP PCTO
        TYA
        SBC PCTO+1
        BCC pcl3
pcoom:  JMP oom
pcl3:
.ifndef C128
        JSR pcreu               ; (it may begin RUN again)
.endif
        LDA PCTO
        STA DTOP
        STA PCRUN
        LDA PCTO+1
        STA DTOP+1
        STA PCRUN+1
        LDX PCI
; piece X to PCTO, to run at PCRUN; PCTO behind it then
pclink: STX PCI
        LDA Z3
        PHA
        LDA Z3+1
        PHA
        LDA pcofl,X
        STA PCPOS
        LDA pcofh,X
        STA PCPOS+1
        LDA pcszl,X
        STA PCLEN
        LDA pcszh,X
        STA PCLEN+1
        SEC                     ; how far it moves
        LDA PCRUN
        SBC #<PCAT
        STA PCD
        LDA PCRUN+1
        SBC #>PCAT
        STA PCD+1
        JSR pcopen
        LDX PCI                 ; its stubs: JMPs
        LDA pcsl,X
        STA Z3
        LDA pcsh,X
        STA Z3+1
pck1:   LDX PCI
        LDA Z3
        CMP pcsl+1,X
        BNE pck2
        LDA Z3+1
        CMP pcsh+1,X
        BEQ pck3
pck2:   LDY #0
        LDA #$4C
        STA (Z3),Y
        JSR pcword
        LDA #3
        JSR pcstep
        JMP pck1
pck3:   LDA PCTO                ; the code
        STA Z3
        LDA PCTO+1
        STA Z3+1
pck4:   JSR pcb
        LDY #0
        STA (Z3),Y
        LDA #1
        JSR pcstep
        LDA PCLEN
        BNE pck5
        DEC PCLEN+1
pck5:   DEC PCLEN
        LDA PCLEN
        ORA PCLEN+1
        BNE pck4
        LDA PCTO                ; its addresses
        LDX PCTO+1
        LDY Z3
        STY PCTO
        LDY Z3+1
        STY PCTO+1
        STA Z3
        STX Z3+1
pck6:   JSR pcb
        CMP #$C0
        BEQ pck9
        PHA
        AND #$3F
        JSR pcstep
        PLA
        CMP #$3F
        BEQ pck6
        LDY #0
        CMP #$40
        BCS pck7
        LDA (Z3),Y              ; a word
        CLC
        ADC PCD
        STA (Z3),Y
        INY
        LDA (Z3),Y
        ADC PCD+1
        STA (Z3),Y
        JMP pck6
pck7:   CMP #$80
        BCS pck8
        LDA (Z3),Y              ; a low byte
        CLC
        ADC PCD
        STA (Z3),Y
        JMP pck6
pck8:   JSR pcb                 ; a high byte
        LDY #0
        CLC
        ADC PCD
        LDA (Z3),Y
        ADC PCD+1
        STA (Z3),Y
        JMP pck6
pck9:   JSR pcclos
        PLA
        STA Z3+1
        PLA
        STA Z3
        RTS
pcstep: CLC
        ADC Z3
        STA Z3
        BCC pcs9
        INC Z3+1
pcs9:   RTS
; the library's next word, moved, to (Z3) + 1
pcword: JSR pcb
        STA PCW
        JSR pcb
        TAX
        CLC
        LDA PCW
        ADC PCD
        LDY #1
        STA (Z3),Y
        TXA
        ADC PCD+1
        INY
        STA (Z3),Y
        RTS
; the library's next byte
pcb:    LDX PCBI
        CPX #PCBN
        BCC pcb1
        JSR pcfill
        LDX #0
pcb1:   LDA PCBUF,X
        INX
        STX PCBI
        RTS

; before a program is read: no piece there; a made program's own in their place
pcinit: LDA #0
        STA PCRT
        STA PCMSK
        LDA PCTOT
        ORA PCTOT+1
        BNE pcmade
pcreset: LDX #0                 ; the stubs as they were
pcr1:   LDA #$20
        STA pcstub,X
        LDA #<pcget
        STA pcstub+1,X
        LDA #>pcget
        STA pcstub+2,X
        INX
        INX
        INX
        CPX #pcsl-pcstub
        BNE pcr1
        LDA #<DATAEND
        STA DTOP
        LDA #>DATAEND
        STA DTOP+1
        RTS
pcmade: LDA #$FF                ; (they are all there)
        STA PCMSK
        LDA PCMVD
        BNE pcm3
        INC PCMVD
        JSR srctail             ; from behind the source, the last byte first
        CLC
        LDA Z2
        ADC PCTOT
        STA Z2
        LDA Z2+1
        ADC PCTOT+1
        STA Z2+1
        LDA #<DATAEND
        STA Z3
        LDA #>DATAEND
        STA Z3+1
        LDX PCTOT
        LDY PCTOT+1
        STY PCW
        LDY #0
pcm1:   LDA Z3
        BNE pcm2
        DEC Z3+1
pcm2:   DEC Z3
        LDA (Z2),Y
        STA (Z3),Y
        LDA Z2
        BNE pcm2a
        DEC Z2+1
pcm2a:  DEC Z2
        TXA
        BNE pcm2b
        DEC PCW
pcm2b:  DEX
        BNE pcm1
        LDA PCW
        BNE pcm1
pcm3:   SEC
        LDA #<DATAEND
        SBC PCTOT
        STA DTOP
        LDA #>DATAEND
        SBC PCTOT+1
        STA DTOP+1
        RTS

; the length of the pieces in A (their bits) -> PCTOT
pcsum:  STA PCW
        LDX #0
        STX PCTOT
        STX PCTOT+1
pcq1:   LSR PCW
        BCC pcq2
        CLC
        LDA PCTOT
        ADC pcszl,X
        STA PCTOT
        LDA PCTOT+1
        ADC pcszh,X
        STA PCTOT+1
pcq2:   INX
        CPX #PCN
        BNE pcq1
        RTS
; MAKE: the pieces the program uses (PCUSE) to PCTO, behind all, to run at the
; items' end
pcmake: LDA PCUSE
        JSR pcsum
        CLC
        LDA PCTO
        ADC PCTOT
        TAX
        LDA PCTO+1
        ADC PCTOT+1
        CPX #<DATAEND
        SBC #>DATAEND
        BCS pcqoom
        JSR pcm3
        LDA DTOP
        STA PCRUN
        LDA DTOP+1
        STA PCRUN+1
        LDX #0
pcq3:   LDA pcbit,X
        AND PCUSE
        BEQ pcq4
        JSR pclink
        LDX PCI
        CLC
        LDA PCRUN
        ADC pcszl,X
        STA PCRUN
        LDA PCRUN+1
        ADC pcszh,X
        STA PCRUN+1
pcq4:   INX
        CPX #PCN
        BNE pcq3
        RTS
pcqoom: JMP oom

.ifdef C128
; ---------------- the library in bank 1 (parts.py's finish puts it there) ----------------
pcopen: CLC
        LDA PCPOS
        ADC #<PCLIB1
        STA PCPOS
        LDA PCPOS+1
        ADC #>PCLIB1
        STA PCPOS+1
        JSR fzinit
pcfill: LDA PCPOS
        STA FZS
        LDA PCPOS+1
        STA FZS+1
        LDA #<PCBUF
        STA FZD
        LDA #>PCBUF
        STA FZD+1
        LDA #PCBN
        STA FZC
        CLC
        ADC PCPOS
        STA PCPOS
        LDA #0
        STA FZC+1
        STA PCBI
        BCC pcf1
        INC PCPOS+1
pcf1:   LDA #$7F                ; (bank 1's RAM, all of it)
        LDX #CR_RAM0
        SEI                     ; (no KERNAL for its interrupt meanwhile)
        JSR b1copy
        CLI
pcclos: RTS
.else
; ---------------- the library in the REU, or on the disk ----------------
LIBLFN = 14
LIBMAX = 28                     ; the folder's name, at most
pcopen: LDA PCIN
        BEQ pcd1
        LDA #PCBN               ; the REU: filled when the first is asked for
        STA PCBI
pcclr:  RTS
pcd1:   JSR pcfile              ; the disk: on to its place
        LDA #PCBN
        STA PCBI
        LDA PCPOS
        SEC
        SBC #2                  ; (the mark is read)
        STA PCPOS
        BCS pcd2
        DEC PCPOS+1
pcd2:   LDA PCPOS
        ORA PCPOS+1
        BEQ pcclr
        JSR CHRIN
        LDA PCPOS
        BNE pcd3
        DEC PCPOS+1
pcd3:   DEC PCPOS
        JMP pcd2
pcclos: LDA PCIN
        BNE pcclr
pccl1:  JSR CLRCHN
        LDA #LIBLFN
        JSR CLOSE
        JMP io_fast
pcfill: LDA PCIN
        BNE pcfr
        LDY #0
        STY PCBI
pcfd:   JSR CHRIN               ; (behind its end: nothing of use, never looked at)
        STA PCBUF,Y
        INY
        CPY #PCBN
        BNE pcfd
        RTS
pcfr:   LDX #0                  ; (it was read to SRC+256: so far into its first page)
        STX PCBI
        CLC
        LDA PCPOS
        ADC #<SRC
        STA REU_ADDR
        LDA PCPOS+1
        ADC PCDP
        STA REU_ADDR+1
        LDA PCBK
        STA REU_BANK
        LDA #<PCBUF
        STA REU_C64
        LDA #>PCBUF
        STA REU_C64+1
        LDA #PCBN
        STA REU_LEN
        STX REU_LEN+1
        STX REU_ACR
        CLC
        ADC PCPOS
        STA PCPOS
        BCC pcfr1
        INC PCPOS+1
pcfr1:  LDA #$91
        STA REU_CMD
        RTS
; the library's file opened, input from it, its mark read: in the folder the
; language was started from (LIBNAM, pcwhere), then as the drive is now, then on
; the source's drive
pcfile: JSR io_slow
        LDX LIBDEV
        LDA LIBLEN
        BEQ pcw1
        LDY #0
        JSR pctry
        BCC pcfok
        LDX LIBDEV
pcw1:   LDY LIBLEN
        JSR pctry
        BCC pcfok
        LDX DEV
        LDY LIBLEN
        JSR pctry
        BCC pcfok
        JSR cerr
        .byte "NO COBOL.LIB: ITS DISK",0
pcfok:  RTS
; on drive X, the name from LIBNAM + Y on
pctry:  TYA
        PHA
        LDA #LIBLFN
        TAY
        JSR SETLFS
        PLA
        STA PCW
        CLC
        ADC #<LIBNAM
        TAX
        LDA #0
        ADC #>LIBNAM
        TAY
        SEC
        LDA LIBLEN
        SBC PCW
        CLC
        ADC #9
        JSR SETNAM
        LDA #0
        STA STATUS
        JSR OPEN
        BCS pct8
        LDX #LIBLFN
        JSR CHKIN
        BCS pct8
        JSR CHRIN
        LDX STATUS
        BNE pct8
        CMP pcid
        BNE pct8
        JSR CHRIN
        CMP pcid+1
        BNE pct8
        CLC
        RTS
pct8:   JSR CLRCHN
        LDA #LIBLFN
        JSR CLOSE
        SEC
        RTS
; at the start, before BUF is used: the drive, and the folder in the name we
; were started by (//RUN64/APPS/LANGS/:COBOL.R64)
pcwhere: LDA FA
        STA LIBDEV
        LDX #0
        STX LIBLEN
        LDA BUF
        BMI pch3
        LDX COUNT
        CPX #LIBMAX
        BCC pch1
        LDX #LIBMAX
pch1:   DEX
        BMI pch2
        LDA BUF,X
        CMP #':'
        BNE pch1
        INX
        STX LIBLEN
        TXA
        TAY
pch1a:  DEY
        BMI pch3
        LDA BUF,Y
        STA LIBNAM,Y
        JMP pch1a
pch2:   LDX #0
pch3:   LDX LIBLEN
        LDY #0
pch4:   LDA pcname,Y
        STA LIBNAM,X
        INX
        INY
        CPY #9
        BNE pch4
        RTS
pcname: .byte "COBOL.LIB"
; (RUN reads the program, the source is in the REU, the library not yet: it is
; read whole, to where the tokens begin, and kept. Then RUN begins again)
pcreu:  LDA PCIN
        ORA PCRT
        ORA PCNO
        BNE pcu9
        LDA SRCOUT
        BEQ pcu9
        INC PCNO                ; (once)
        JSR cpab                ; (a COPY's file)
        JSR pcfile
        LDA #<SRC+256
        STA Z3
        LDA #>SRC+256
        STA Z3+1
        LDY #0
        LDA pcid
        STA (Z3),Y
        INY
        LDA pcid+1
        STA (Z3),Y
pcu1:   INY
        BNE pcu2
        INC Z3+1
pcu2:   JSR CHRIN
        STA (Z3),Y
        LDA STATUS
        BEQ pcu1
        TYA
        PHA
        JSR pccl1
        JSR rxname
        LDX #2
pcu3:   LDA pcname+6,X
        STA rx_name+6,X
        DEX
        BPL pcu3
        LDA #<SRC+256
        STA rx_start
        LDA #>SRC+256
        STA rx_start+1
        PLA
        SEC
        ADC Z3
        STA rx_end
        LDA Z3+1
        ADC #0
        STA rx_end+1
        LDA #UF_RXPUT
        STA XFN
        JSR XSTUB
        LDX PCSP                ; again from the first line
        TXS
        JSR pcfind
        JMP prep1
pcu9:   RTS
; the library in the REU? PCIN 1, PCDP PCBK where. (The source must be there:
; SRC is used)
pcfind: LDA #<SRC+256
        LDX #>SRC+256
        JSR rxfind
        BCS pcu9
        STA PCDP
        STY PCBK
        INC PCIN
        LDA #0                  ; ours?
        STA PCPOS
        STA PCPOS+1
        JSR pcfill
        LDA PCBUF
        CMP pcid
        BNE pcn1
        LDA PCBUF+1
        CMP pcid+1
        BEQ pcu9
pcn1:   DEC PCIN
        RTS
PCIN:   .byte 0                 ; 1: in the REU, its first page PCDP, its bank PCBK
PCNO:   .byte 0                 ; 1: it was tried
.endif
PCTOT:  .word 0                 ; a made program: its pieces, bytes
PCMVD:  .byte 0
