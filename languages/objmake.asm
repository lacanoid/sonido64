; ===================================================================
; FORTRAN.LIB, 1: the parts' .OBJ files (docs/languages/PARTS.md)
; ===================================================================
; Each part is compiled twice, the second time a page higher, its variables
; a page lower, COMMON's blocks a page higher: a byte whose lowest bit has
; changed is the high byte of an address, and where it points says of what.
; The first pass leaves one bit for each byte (BMAP).
; The file: "FO", the compiler's sum; the source's blocks, what it needs of
; the runtime (1 REAL, $40 COMPLEX), the code's and the variables' size, where
; the code that runs first is (0: none): OH. Then how many texts it includes,
; each its name and sum; COMMON's blocks: name, size, sum of types; the
; routines (PROCS); the code: n (1-127) and so many bytes, $80+k and an
; address's high byte (k: 0 code, 1 variables, 2.. COMMON's blocks), $C0+p a
; call of routine p; 0.
PNM    = OBX-107                ; (behind objstay.asm) the part's name, as h_incl makes it,
OH     = PNM+21                 ;  the .OBJ's head,
ODL    = OH+10                  ;  the texts it includes
OCSP   = OBX+114
OLP    = OBX+115                ;  (and what is wanted after a compile)
OCL    = OBX+117
PEX    = OBX+119
ODEV   = OBX+120
OFRSH  = OBX+121                ;  1: written just now, good as it is
ODN    = OBX+122
OGY    = OBX+123
OCB    = LOCSYM+0               ;  (between compiles only: COMMON's blocks of the .OBJ)
OBL    = LOCSYM+45
OFA    = LOCSYM+47
OFP    = LOCSYM+49
OBTS   = LOCSYM+50
OBTB   = LOCSYM+51
OCBN   = LOCSYM+52
OCN    = LOCSYM+53
ODX    = LOCSYM+54
        JMP o1go
        JMP odep
o1go:    LDA CSP
        STA OCSP
        LDX #20
o1a:    LDA FNLEN,X             ; MAKE's name
        STA OFN,X
        DEX
        BPL o1a
        LDA #0
        STA GCN
        STA OBFL
        LDA #>DATATOP
        LDX OBWHAT
        BEQ o1a1
        LDA #>MKTOP
o1a1:   STA OBTOP
        JSR obfirst
o1b:    JSR obnext
        BCS o1b1
        JMP o1z
o1b1:   LDA OBNP
        CMP #OBMAX
        BCC o1b2
        JMP toomany
o1b2:   ASL
        TAX
        LDA LP
        STA OBLPS,X
        STA OLP
        LDA LP+1
        STA OBLPS+1,X
        STA OLP+1
        LDA CURLINE
        STA OCL
        LDA CURLINE+1
        STA OCL+1
        JSR takename
        JSR addext
        LDX #20
o1b3:   LDA FNLEN,X
        STA PNM,X
        DEX
        BPL o1b3
        LDA EXTF
        STA PEX
        LDA #0
        STA OFRSH
        LDA OBALL
        BNE o1b4
        JSR ohead
        BCC o1c
o1b4:
        JSR opart
        LDA OCSP
        STA CSP
        BCS o1x
        INC OFRSH
        JSR ohead
        BCS o1p
o1c:    LDA #0
        STA INPART
        LDA OCL
        STA CURLINE
        LDA OCL+1
        STA CURLINE+1
        JSR oacct
        INC OBNP
        LDA OLP
        STA LP
        LDA OLP+1
        STA LP+1
        JSR obadv
        JMP o1b
o1x:    LDA #0
        STA PMODE
        STA INPART
        SEC
        RTS
o1p:    LDA #0                  ; it could not be written: as one program
        STA OBNP
        STA PMODE
        BEQ o1y
o1z:    LDX #OBCM-1             ; all there: COMMON's places for the main file
o1z1:   LDA GCTOP,X
        STA CBPH,X
        LDA #0
        STA CBPL,X
        STA CHS,X
        DEX
        BPL o1z1
        LDA #2
        STA CP+1                ; (as opass: below all)
        STA PMODE
o1y:    LDA #0
        STA INPART
        LDX #20
o1y1:   LDA OFN,X
        STA FNLEN,X
        DEX
        BPL o1y1
        CLC
        RTS

; the drive the source came from; the one that was
odon:   LDA DEV
        STA ODEV
        LDA CURLEN
        BEQ odo9
        LDA CURDEV
        STA DEV
odo9:   RTS
odoff:  LDA ODEV
        STA DEV
        RTS
; the file at FNAME opened to be read (rt_getc); C set: no
orin:   JSR ropen
        BCC ori1
        RTS
ori1:   LDA #2
        JSR rt_fin
        JSR pbufs
        JSR rt_frst
        JSR io_fast
        CLC
        RTS
orend:  JSR rt_fend
        LDA #2
        JSR rt_fclose
        JMP close15
; FNAME: the part's name; its .OBJ's
osrc:   LDX #20
osr1:   LDA PNM,X
        STA FNLEN,X
        DEX
        BPL osr1
        LDA PEX
        STA EXTF
        RTS
oname:  JSR osrc
        JMP obname

; ohead: the part's .OBJ: C clear: it is there, of this compiler, and the
; source as it was; its head in OH, ODL, OCB
ohead:  JSR oname
        JSR odon
        JSR orin
        BCC ohd1
        JSR close15
        JMP ohd3a
ohd1:   LDX #0
ohd2:   JSR oget
        CMP obid,X
        BNE ohd3
        INX
        CPX #4
        BNE ohd2
        LDX #0
ohd4:   JSR oget
        STA OH,X
        INX
        CPX #10
        BNE ohd4
        LDX #0                  ; the texts it includes: 19 bytes each
        LDA OH+9
        BEQ ohd6
        CMP #$FF
        BEQ ohd6
        STA OCN
ohd5:   LDY #19
ohd5a:  JSR oget
        STA ODL,X
        INX
        DEY
        BNE ohd5a
        DEC OCN
        BNE ohd5
ohd6:   JSR oget                ; COMMON's blocks: 9 each
        STA OCBN
        STA OCN
        LDX #0
        TAY
        BEQ ohd8
ohd7:   LDY #9
ohd7a:  JSR oget
        STA OCB,X
        INX
        DEY
        BNE ohd7a
        DEC OCN
        BNE ohd7
ohd8:   JSR orend
        LDA OFRSH
        BNE ohdy
        JSR ostale
        PHP
        JSR odoff
        PLP
        RTS
ohdy:   JSR odoff
        CLC
        RTS
ohd3:   JSR orend
ohd3a:  JSR odoff
        SEC
        RTS
oget:   STX OGX
        STY OGY
        JSR rt_getc
        LDX OGX
        LDY OGY
        RTS
; C set: the source or a text it includes is another than it was
ostale: JSR osrc
        JSR oblk
        AND OBL+1
        CMP #$FF
        BEQ ost1                ; (no source there: the .OBJ alone will do)
        LDA OBL
        CMP OH
        BNE ost9
        LDA OBL+1
        CMP OH+1
        BNE ost9
ost1:   LDA OH+9
        BEQ ost8
        CMP #$FF
        BEQ ost9
        STA OCN
        LDX #0
ost2:   STX ODX
        LDY #0
ost3:   LDA ODL,X
        STA FNLEN,Y
        INX
        INY
        CPY #17
        BNE ost3
        JSR osum
        LDX ODX
        BCS ost4
        LDA OSM
        CMP ODL+17,X
        BNE ost9
        LDA OSM+1
        CMP ODL+18,X
        BNE ost9
ost4:   TXA
        CLC
        ADC #19
        TAX
        DEC OCN
        BNE ost2
ost8:   CLC
        RTS
ost9:   SEC
        RTS
; OSM: the sum of the text FNAME; C set: it is not there
osum:   JSR orin
        BCC osm1
        JSR close15
        SEC
        RTS
osm1:   LDA #0
        STA OSM
        STA OSM+1
osm2:   JSR rt_getc
        CLC
        ADC OSM
        STA OSM
        CLC
        ADC OSM+1
        STA OSM+1
        LDA RST
        BEQ osm2
        JSR orend
        CLC
        RTS
; OBL: the blocks of the source in the directory (without .FOR when that is
; not there); $FFFF: none
oblk:   JSR obk_0
        AND OBL+1
        CMP #$FF
        BNE obk_y
        LDA PEX
        BEQ obk_y
        JSR dropext
        JMP obk_0
obk_y:  LDA OBL
        RTS
obk_0:   JSR io_slow
        LDA #'$'
        STA OPNBUF
        LDX #1
        LDY #0                  ; $:NAME, or $ and the name with its folder
        STY OCN
obk_1:   LDA FNAME,Y
        CMP #':'
        BNE obk_1a
        INY
        STY OCN                 ; (the name behind it)
        DEY
obk_1a:  INY
        CPY FNLEN
        BNE obk_1
        LDA OCN
        BNE obk_2
        LDA #':'
        STA OPNBUF+1
        INX
obk_2:   LDY #0
obk_3:   LDA FNAME,Y
        STA OPNBUF,X
        INX
        INY
        CPY FNLEN
        BNE obk_3
        TXA
        LDX #<OPNBUF
        LDY #>OPNBUF
        JSR SETNAM
        LDA #3
        LDX DEV
        LDY #0
        JSR SETLFS
        LDA #0
        STA STATUS
        JSR OPEN
        LDX #3
        JSR CHKIN
        JSR CHRIN
        JSR CHRIN
        LDA #$FF
        STA OBL
        STA OBL+1
obk_4:   JSR CHRIN               ; a line: the link, the blocks, the name in quotes
        JSR CHRIN
        LDX STATUS
        BNE obk_8
        JSR CHRIN
        STA OSM
        JSR CHRIN
        STA OSM+1
obk_5:   JSR CHRIN
        LDX STATUS
        BNE obk_8
        TAX
        BEQ obk_4
        CMP #34
        BNE obk_5
        LDA OCN
        STA ODX
obk_6:   JSR CHRIN
        LDX ODX
        CPX FNLEN
        BEQ obk_7
        INC ODX
        CMP FNAME,X
        BEQ obk_6
        TAX                     ; (another: to the line's end)
        BEQ obk_4
        BNE obk_5x
obk_7:   CMP #34
        BNE obk_5x
        LDA OSM
        STA OBL
        LDA OSM+1
        STA OBL+1
obk_8:   JSR CLRCHN
        LDA #3
        JSR CLOSE
        JSR io_fast
obk_9:   LDA OBL
        RTS
obk_5x:  JSR CHRIN
        LDX STATUS
        BNE obk_8
        TAX
        BNE obk_5x
        BEQ obk_4

; oacct: its variables' place, COMMON's blocks, what it needs
oacct:  LDA OH+2
        ORA OBFL
        STA OBFL
        LDX OBNP
        LDA OBTOP
        STA OBVT,X
        LDX OH+6
        LDA OH+5
        JSR opages
        LDA OCBN
        BNE oac0
        RTS
oac0:   STA OCN
        LDX #0
oac1:   STX ODX
        LDA #0
        STA OGX
oac2:   LDY OGX                 ; known?
        CPY GCN
        BEQ oac5
        TYA
        JSR x9
        TAY
        LDX ODX
        LDA #9
        STA OGY
oac3:   LDA OCB,X
        CMP GCB,Y
        BNE oac4
        INX
        INY
        DEC OGY
        BNE oac3
        BEQ oac8
oac4:   LDA OGY                 ; (the name is the same, 6 bytes: another size, type)
        CMP #4
        BCC oacdif
        INC OGX
        BNE oac2
oac5:   CPY #OBCM
        BCC oac6
        JMP toomany
oac6:   INC GCN
        LDA OBTOP
        STA GCTOP,Y
        TYA
        JSR x9
        TAY
        LDX ODX
        LDA #9
        STA OGY
oac7:   LDA OCB,X
        STA GCB,Y
        INX
        INY
        DEC OGY
        BNE oac7
        LDA OCB-3,X
        PHA
        LDA OCB-2,X
        TAX
        PLA
        JSR opages
oac8:   CLC
        LDA ODX
        ADC #9
        TAX
        DEC OCN
        BNE oac1
oac9:   RTS
oacdif: JSR cerr
        .byte "COMMON MISMATCH",0
x9:     STA OSM
        ASL
        ASL
        ASL
        ADC OSM
        RTS
; A/X bytes off OBTOP, whole pages
opages: CMP #1
        TXA
        ADC #0
        STA OSM
        SEC
        LDA OBTOP
        SBC OSM
        BCC opg9
        CMP #PBH
        BCC opg9
        STA OBTOP
        RTS
opg9:   JMP oom

; odep: (h_incl) a text the part includes: its name, once
odep:   LDA OBP2
        BEQ odp9
        LDX #0
        STX OGX
        LDY STRLEN
        CPY #17
        BCC odp1
        LDY #16
odp1:   STY OSM
odp2:   LDA OGX
        CMP ODN
        BEQ odp5
        LDA OSM
        CMP ODL,X
        BNE odp4
        TXA
        PHA
        LDY #0
odp3:   CPY OSM
        BEQ odp8
        LDA STRBUF,Y
        CMP ODL+1,X
        BNE odp3a
        INX
        INY
        BNE odp3
odp3a:  PLA
        TAX
odp4:   TXA
        CLC
        ADC #19
        TAX
        INC OGX
        BNE odp2
odp5:   CMP #4
        BCC odp6
        LDA #$FF                ; (more than 4: compiled each time)
        STA OH+9
        BNE odp9a
odp6:   INC ODN
        LDA OSM
        STA ODL,X
        LDY #0
odp7:   CPY OSM
        BEQ odp9a
        LDA STRBUF,Y
        STA ODL+1,X
        INX
        INY
        BNE odp7
odp8:   PLA
odp9a:
odp9:   RTS

; opart: the part compiled, its .OBJ written. C set: an error in it, said
opart:  JSR osrc
        JSR odon
        JSR oblk
        LDA OBL
        STA OH
        LDA OBL+1
        STA OH+1
        JSR osrc
        LDA #0
        STA PMODE
        STA INPART
        STA ODN
        STA OH+9
        STA OBP2
        JSR pinit
        LDA INTOP
        STA INPST
        STA OPST
        LDX INTOP+1
        STX INPST+1
        STX OPST+1
.ifdef FREAL
        CMP #<PBUF
        TXA
        SBC #>PBUF
        LDA #P_FULL
        BCS opt1
.endif
        JSR pread
opt1:
.ifdef FREAL
        LDX #BMAPH              ; (the code's limit)
        STX OBLIM
        CMP #P_FULL
        BEQ opt10
        JSR optend
        JMP opt2
; no room behind the main file's text: into the programs' room, then up to its
; end, the code below it
opt10:  LDA #0
        STA INPST
        LDA #PBH
        STA INPST+1
        JSR pread
        CMP #0
        BNE opt2
        LDA INTOP               ; (what it includes goes behind the main file's)
        STA OPND
        LDA INTOP+1
        STA OPND+1
        SEC                     ; from INPP, the 0 at its end, down
        LDA #0
        SBC INPP
        LDA #BMAPH
        SBC INPP+1
        STA OSM                 ; (whole pages up)
        CLC
        ADC #PBH
        STA OPST+1
        STA OBLIM
        LDA #0
        STA OPST
        STA Z0
        STA Z1
        LDA INPP+1
        STA Z0+1
        CLC
        ADC OSM
        STA Z1+1
        LDY INPP
opt11:  LDA (Z0),Y
        STA (Z1),Y
        TYA
        BNE opt12
        LDA Z0+1
        CMP #PBH
        BEQ opt13
        DEC Z0+1
        DEC Z1+1
opt12:  DEY
        JMP opt11
opt13:  LDA #0
.else
        JSR optend
.endif
opt2:   PHA
        JSR odoff
        PLA
        BEQ opt2a
        TAX
        DEX
        TXA
        JMP incer
optend: PHA                     ; behind it: what it includes
        CLC
        LDA INPP
        ADC #1
        STA OPND
        LDA INPP+1
        ADC #0
        STA OPND+1
        PLA
        RTS
opt2a:
        LDX #20
opt3:   LDA PNM,X
        STA INNLEN,X
        DEX
        BPL opt3
        LDA #1
        STA PMODE
        LDA #PBH
        JSR opass
        BCS opt9
        LDA CP
        STA OH+3
        SEC
        LDA CP+1
        SBC #PBH
        STA OH+4
        JSR omap
        INC OBP2
        LDA #PBH+1
        JSR opass
        BCS opt9
        LDA #13
        JSR CHROUT
        JSR osums
        JSR owrite
        CLC
opt9:   RTS
; a pass at page A
opass:  STA OPB
        STA CP+1                ; (obroom is asked before CP is set: prescan)
        SEC
        SBC #PBH
        CLC
        ADC #$B0
        LDX #0
ops1:   STA CBPH,X
        PHA
        LDA #0
        STA CBPL,X
        STA CHS,X
        PLA
        CLC
        ADC #$10
        INX
        CPX #OBCM
        BNE ops1
        LDA OCSP
        STA CSP
        JMP compile
; omap: the lowest bit of each byte
omap:   LDA #0
        STA Z0
        STA Z1
        LDA #PBH
        STA Z0+1
        LDA #BMAPH
        STA Z1+1
omp1:   LDX #8
omp2:   LDY #0
        LDA (Z0),Y
        LSR
        ROR OGX
        INC Z0
        BNE omp3
        INC Z0+1
omp3:   DEX
        BNE omp2
        LDA OGX
        STA (Z1),Y
        INC Z1
        BNE omp4
        INC Z1+1
omp4:   LDA Z0
        CMP CP
        LDA Z0+1
        SBC CP+1
        BCC omp1
        RTS
; the included texts' sums
osums:  LDA ODN
        BEQ osq9
        STA OCN
        JSR odon
        LDX #0
osq1:   STX ODX
        LDY #0
osq2:   LDA ODL,X
        STA FNLEN,Y
        INX
        INY
        CPY #17
        BNE osq2
        JSR addext              ; (as h_incl; the name in the list with it)
        LDX ODX
        LDY #0
osq3:   LDA FNLEN,Y
        STA ODL,X
        INX
        INY
        CPY #17
        BNE osq3
        JSR osum
        BCC osq4
        LDA #$FF                ; (without .FOR, or gone: compiled each time)
        STA OH+9
osq4:   LDX ODX
        LDA OSM
        STA ODL+17,X
        LDA OSM+1
        STA ODL+18,X
        TXA
        CLC
        ADC #19
        TAX
        DEC OCN
        BNE osq1
        JSR odoff
osq9:   LDA OH+9
        BNE osq8
        LDA ODN
        STA OH+9
osq8:   RTS

; owrite: NAME.OBJ (should it fail, ohead finds none)
owrite: JSR oname
        JSR odon
        JSR mkscr
        JSR dstatus
        JSR open15
        LDA #4                  ; NAME,U,W -> ,P,W
        LDX #0
        JSR mkopn
        LDX FNLEN
        LDA #'P'
        STA OPNBUF+1,X
        JSR fopen2
        JSR dstat0
        LDA DSC
        BNE owr9
        LDA #2
        JSR rt_fout
        JSR pbufs
        JSR rt_fwst
        JSR io_fast
        JSR owhead
        JSR owcode
        JSR rt_fend
        LDA #2
        JSR rt_fclose
        JSR dstat0
        JSR close15
        LDA DSC
        CMP #20
        BCC owr8
        JSR mkscr               ; (half of it: away)
        JSR dstatus
owr8:   JMP odoff
owr9:   LDA #2
        JSR rt_fclose
        JSR close15
        JMP odoff
; A/X: X bytes from A/Y .. : to the file
owr:    STA Z0
        STY Z0+1
        STX OCN
        LDY #0
ows1:   CPY OCN
        BEQ ows9
        LDA (Z0),Y
        STY OGY
        JSR CHROUT
        LDY OGY
        INY
        BNE ows1
ows9:   RTS
owhead: LDX #4
        LDA #<obid
        LDY #>obid
        JSR owr
        LDA #0
.ifdef FREAL
        LDX RUSED
        BEQ owh1
        LDA #1
owh1:   ORA CUSED
.endif
        STA OH+2
        SEC
        LDA #0
        SBC DP
        STA OH+5
        LDA #>PVTOP-256
        SBC DP+1
        STA OH+6
        LDA OBJ+8
        STA OH+7
        LDA OBJ+9
        STA OH+8
        BNE owh2
        STA OH+7
owh2:   LDX #10
        LDA #<OH
        LDY #>OH
        JSR owr
        LDA OH+9                ; the texts
        CMP #5
        BCC owh3
        LDA #0
owh3:   TAX
        LDA #0
owh3a:  DEX
        BMI owh3b
        CLC
        ADC #19
        BNE owh3a
owh3b:  TAX
        LDA #<ODL
        LDY #>ODL
        JSR owr
        LDX CMNB                ; COMMON's blocks
.ifdef FREAL
        BIT XUSED
        BMI owh4
        LDX #0
owh4:
.endif
        STX ODX
        TXA
        JSR CHROUT
        LDA #0
        STA OGX
owh5:   LDX OGX
        CPX ODX
        BEQ owh6
        TXA
        ASL
        STA OSM
        ASL
        ADC OSM
        ADC #<CMBLK
        PHA
        LDA #0
        ADC #>CMBLK
        TAY
        PLA
        LDX #6
        JSR owr
        LDX OGX
        TXA
        ASL
        ASL
        ASL
        ASL
        ADC #$B1                ; (its top, the second time)
        STA OSM+1
        SEC
        LDA #0
        SBC CBPL,X
        STA OSM
        LDA OSM+1
        SBC CBPH,X
        STA OSM+1
        CMP #$10
        BCC owh5a
        JMP oom
owh5a:  LDA OSM
        JSR CHROUT
        LDA OSM+1
        JSR CHROUT
        LDX OGX
        LDA CHS,X
        JSR CHROUT
        INC OGX
        BNE owh5
owh6:   LDA NPROC               ; the routines
        JSR CHROUT
        LDA #0
        STA OGX
owh7:   LDA OGX
        CMP NPROC
        BEQ owh9
        JSR procptr
        LDA Z1
        LDY Z1+1
        LDX #PROCN
        JSR owr
        INC OGX
        BNE owh7
owh9:   RTS

; the code. Z1: where; Z2: BMAP; OSM: the bytes not written yet (before Z1)
owcode: LDA #0
        STA Z1
        STA Z2
        STA OSM
        LDA #PBH+1
        STA Z1+1
        LDA #BMAPH
        STA Z2+1
        LDA #1
        STA OBTS
        JSR ofnext
owc1:   LDA Z1
        CMP CP
        BNE owc2
        LDA Z1+1
        CMP CP+1
        BNE owc2
        JSR oflush
        LDA #0
        JMP CHROUT
owc2:   LDA Z1                  ; a call of another part's routine
        CMP OFA
        BNE owc4
        LDA Z1+1
        CMP OFA+1
        BNE owc4
        JSR oflush
        LDA OFP
        ORA #$C0
        JSR CHROUT
        JSR obit
        JSR obit
        JSR onx
        JSR onx
        JSR ofnext
        JMP owc1
owc4:   JSR obit
        LDY #0
        LDA (Z1),Y
        ADC #0                  ; C: the bit it had
        LSR
        BCS owc5
        JSR onx                 ; (the same)
        INC OSM
        LDA OSM
        CMP #127
        BNE owc1
        JSR oflush
        JMP owc1
owc5:   JSR oflush
        LDY #0
        LDA (Z1),Y
        LDX #$80
        CMP CP+1
        BCC owc7
        BEQ owc7
        INX
        CMP #$A1
        BCC owc7
        SBC #$A1
        LSR
        LSR
        LSR
        LSR
        CLC
        ADC #$82
        TAX
owc7:   TXA
        JSR CHROUT
        LDY #0
        LDA (Z1),Y
        JSR CHROUT
        JSR onx
        JMP owc1
onx:    INC Z1
        BNE onx9
        INC Z1+1
onx9:   RTS
; C: the next bit of BMAP
obit:   DEC OBTS
        BNE obi1
        LDY #0
        LDA (Z2),Y
        STA OBTB
        INC Z2
        BNE obi0
        INC Z2+1
obi0:   LDA #8
        STA OBTS
obi1:   LSR OBTB
        RTS
oflush: LDA OSM
        BEQ onx9
        JSR CHROUT
        SEC
        LDA Z1
        SBC OSM
        PHA
        LDA Z1+1
        SBC #0
        TAY
        PLA
        LDX OSM
        JSR owr
        LDA #0
        STA OSM
        RTS
; OFA, OFP: the next address of PFIX from Z1 on
ofnext: LDA #$FF
        STA OFA
        STA OFA+1
        LDX #0
        LDY NPFIX
ofn1:   DEY
        BMI onx9
        LDA PFIX,X
        CMP #$FF
        BEQ ofn3
        LDA PFIX+1,X
        CMP Z1
        LDA PFIX+2,X
        SBC Z1+1
        BCC ofn3
        LDA PFIX+1,X
        CMP OFA
        LDA PFIX+2,X
        SBC OFA+1
        BCS ofn3
        LDA PFIX+1,X
        STA OFA
        LDA PFIX+2,X
        STA OFA+1
        LDA PFIX,X
        STA OFP
ofn3:   INX
        INX
        INX
        BNE ofn1
OFN:    .res 21                 ; MAKE's name
OGX:    .byte 0
OSM:    .res 2
