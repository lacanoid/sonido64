; CBASIC's own part of its editor (cbbuild.py adds it to ../editor.asm's and
; ../rt.asm's): what differs from FORTRAN, and the way to the core.
CORE   = $C000          ; the core's calls (cbasic.s): compile and run,
CORER  = $C003          ;  put back what a run changes,
CSRCA  = $C006          ;  the source, its end, RUN's line
CSRCE  = $C008
CENTRY = $C00A
CMAKE  = $C00C          ;  MAKE: compile for CMORG, to CMEND, the lines' table
CSTART = $C00F          ;  from CMTAB on; a made program starts
CMORG  = $C012
CMEND  = $C014
CMTAB  = $C016
CLTOP  = $C020          ; the lines' table's end when the program runs
CFINI  = $C024          ; fini.inc: after the second pass; the time it prints
PTIME  = LDBUF+$103
CT0    = $C026          ; the jiffy clock when the compiler starts
CPLACE = $C022          ; keep.inc, for REM ** KF
CMAKE2 = $C018          ; MAKE's second pass, to the file (CHROUT)
CNMI   = $C01B          ; RUN/STOP + RESTORE: the editor back from the REU, then
CNMIV  = $C01E          ;  there
.ifdef C128
SRCTOP = $9700          ; (the temporaries' room and the compiler above it)
LDBUF  = $9700          ; LOAD's and SAVE's buffer: that room
.else
SRCTOP = $9000          ; the core's second part above, the line table down
LDBUF  = $9D00          ; LOAD's and SAVE's buffer: the temporaries' room
.endif
FREETOP = SRCTOP
LDBUFN = $0200
LNBUF  = LDBUF+LDBUFN   ; LOAD's line, up to 250 characters

; the bytes free: source and compiled program share them
pfree:  JSR rt_prs
        .byte " ",0
        JSR srcend
        CLC
        LDA #<FREETOP
        SBC Z2
        PHA
        LDA #>FREETOP
        SBC Z2+1
        TAX
        PLA
        JSR rt_pru
        JSR rt_prs
        .byte " BYTES FREE",13,0
        RTS

; RUN, RUN 100; c_run0: /R
c_run0: LDA RUNF
        CMP #2
        BNE cru00
        JMP mkcli
cru00:
        LDA #T_EOL
        STA TOK
c_run:  LDA #0
        STA CENTRY
        STA CENTRY+1
        LDA TOK
        BEQ cru1
        CMP #T_STR
        BEQ crnam
        CMP #T_NUM
        BNE crusyn
        LDA TOKV
        STA CENTRY
        LDA TOKV+1
        STA CENTRY+1
        JSR next
        LDA TOK
        BNE crusyn
cru1:   JSR csrc
        JSR cmsg
        LDA CSP
        PHA
        JSR CORE
        PLA
        STA CSP
        JSR rt_fclall
        JMP cmdok
crusyn: JMP synerr
crnam:  JSR takename            ; RUN "NAME": a program, and back
        JMP shrun
; the time starts here (the core prints it)
cmsg:   LDA TIME+2
        STA CT0
        LDA TIME+1
        STA CT0+1
        JSR rt_prs
        .byte "COMPILING... ",0
        RTS
csrc:   JSR srcend
        LDA Z2
        STA CSRCE
        LDA Z2+1
        STA CSRCE+1
        LDA #<SRC
        STA CSRCA
        LDA #>SRC
        STA CSRCA+1
        LDA #<rt_end            ; where the program goes: MAKE, RUN with the REU
        STA CMORG
        LDA #>rt_end
        STA CMORG+1
        LDA #<placer
        STA CPLACE
        LDA #>placer
        STA CPLACE+1
        LDA #<finish2
        STA CFINI
        LDA #>finish2
        STA CFINI+1
        RTS

; ---------------- RUN "NAME": the text kept while the program runs ------
; The program and our file, when it comes back, load over the text. So all
; from KPSUM to its end is kept elsewhere: with an REU and xdos64 in RUN's
; own block (the core's ROUT: the memory from rt_end's page to $9000), else
; under the BASIC ROM ($A000-$BFEF; boot moves it out of the way to KTMP).
; Too long for that: loaded again from its file, or, not saved, asked first.
; KPSUM is the sum of what is behind it
MEM_UNDERBASIC = $A000         ; (the RAM there)
KPROOM = $1FF0
kpend:  JSR srcend              ; ARG: behind the text's last 0
        CLC
        LDA Z2
        ADC #1
        STA ARG
        LDA Z2+1
        ADC #0
        STA ARG+1
        RTS
kpsum:  LDA #0
        STA SHS1
        STA SHS2
        JSR kpend
        LDA #<KPSUM+2
        STA PTR
        LDA #>KPSUM+2
        STA PTR+1
        JSR shadd
        LDA SHS1
        LDX SHS2
        RTS
shsave: LDX #2                  ; the shell above us, the drive
ks1:    LDA SHKEEP+2,X
        STA KPID,X
        DEX
        BPL ks1
        LDA SHUP
        STA KPUP
        LDA DEV
        STA KPDEV
        LDA #0
        STA KPHOW
        JSR kpsum
        STA KPSUM
        STX KPSUM+1
        JSR csrc
        JSR ROUT                ; the REU
        BCS ks2
        RTS
ks2:
.ifndef C128
        JSR kpsum               ; under the ROM
        STA KPSUM
        STX KPSUM+1
        SEC
        LDA ARG
        SBC #<KPSUM
        STA M0
        LDA ARG+1
        SBC #>KPSUM
        STA M1
        LDA M0
        CMP #<KPROOM
        LDA M1
        SBC #>KPROOM
        BCS ks5
        LDA #<KPSUM
        STA PTR
        LDA #>KPSUM
        STA PTR+1
        LDA #<MEM_UNDERBASIC
        LDX #>MEM_UNDERBASIC
; M0/M1 bytes from PTR to A/X, upwards
kpcopy: STA Z0
        STX Z0+1
        LDY #0
        LDX M1
        BEQ kc2
kc1:    LDA (PTR),Y
        STA (Z0),Y
        INY
        BNE kc1
        INC PTR+1
        INC Z0+1
        DEX
        BNE kc1
kc2:    CPY M0
        BEQ kc3
        LDA (PTR),Y
        STA (Z0),Y
        INY
        BNE kc2
kc3:    RTS
ks5:    LDA CHGD                ; too long: its file
        BNE ks6
        LDA CURLEN
        BEQ ks6
        INC KPHOW
        BNE ks8
ks6:    JSR rt_prs
        .byte "THIS TEXT IS NOT SAVED, AND TOO LONG TO",13
        .byte "KEEP WITHOUT AN REU. LOSE IT? Y/N ",0
ks7:    JSR qlkey
        CMP #'Y'
        BEQ ks7a
        CMP #3
        BEQ ks7b
        CMP #'N'
        BNE ks7
ks7b:   LDA #13
        JSR CHROUT
        PLA                     ; (shrun's)
        PLA
        JMP cmdok
ks7a:   JSR CHROUT
        LDA #13
        JSR CHROUT
        LDA #0
        STA CHGD
        STA CURLEN
ks8:    LDA #0
        STA SRC
        JMP ks2
.endif

; back: the text again, from the REU, else from KTMP, when its sum is right
kpback: LDA #0
        STA SRC
        JSR csrc
.ifdef C128
        LDA #>KPSUM             ; from bank 1 (gates.inc)
        JSR RFETCH
        JSR kpok
        BCC kb3
.else
        LDA $CDFE               ; (xdos64, its REU: rt2.inc's rout)
        CMP #'X'
        BNE kb1
        LDA $CDFF
        CMP #'U'
        BNE kb1
        LDA $CDD8
        CMP #1
        BNE kb1
        JSR RFIND
        BCS kb1
        LDA #0
        STA REUOUT
        STA $DF0A
        LDA #<KPSUM
        STA $DF02
        STA $DF04
        LDA #>KPSUM
        STA $DF03
        CLC
        ADC REUPG
        STA $DF05
        LDA REUBK
        STA $DF06
        SEC
        LDA #<SRCTOP
        SBC #<KPSUM
        STA $DF07
        LDA #>SRCTOP
        SBC #>KPSUM
        STA $DF08
        LDA #$91
        STA $DF01
        JSR kpok
        BCC kb3
kb1:    LDA #<KTMP
        STA PTR
        LDA #>KTMP
        STA PTR+1
        LDA #<KPROOM
        STA M0
        LDA #>KPROOM
        STA M1
        LDA #<KPSUM
        LDX #>KPSUM
        JSR kpcopy
        JSR kpok
        BCC kb3
.endif
        JSR src0
        JSR rt_prs
        .byte "?SOURCE LOST",13,0
        RTS
kb3:    LDX #2
kb4:    LDA KPID,X
        STA SHKEEP+2,X
        DEX
        BPL kb4
        LDA KPUP
        STA SHUP
        LDA KPHOW
        BEQ kb5
        LDX CURLEN              ; its file again
        STX FNLEN
kb6:    LDA CURNM-1,X
        STA FNAME-1,X
        DEX
        BNE kb6
        LDA CURDEV
        STA DEV
        JSR argload
kb5:    LDA KPDEV
        STA DEV
        RTS
; C clear: the lines are whole (each ends with its 0), the sum is right
kpok:   LDA #<SRC
        STA Z2
        LDA #>SRC
        STA Z2+1
kp1:    LDY #0
        LDA (Z2),Y
        BEQ kp9
        CMP #4
        BCC kpbad
        TAY
        DEY
        LDA (Z2),Y
        BNE kpbad
        INY
        TYA
        CLC
        ADC Z2
        STA Z2
        BCC kp2
        INC Z2+1
kp2:    LDA Z2+1
        CMP #>SRCTOP
        BCC kp1
kpbad:  SEC
        RTS
kp9:    JSR kpsum
        CMP KPSUM
        BNE kpbad
        CPX KPSUM+1
        BNE kpbad
        CLC
        RTS
shname: .byte "CBASIC.R64"
shname_end:
SHNLEN = shname_end-shname

; ---------------- NAME [NEW] /M: made, and back to the shell ----------------
mkarg:  LDX FNLEN               ; a second name: the first kept (A, Y too)
        BEQ mkar9
        STX MKNL
        PHA
mkar1:  LDA FNAME-1,X
        STA MKNM-1,X
        DEX
        BNE mkar1
        PLA
mkar9:  RTS
mkarg2: LDY MKNL                ; two names: the first is the file, the second
        BEQ mkar9               ;  waits
        LDX #15
mkar2:  LDA FNAME,X
        PHA
        LDA MKNM,X
        STA FNAME,X
        PLA
        STA MKNM,X
        DEX
        BPL mkar2
        LDA FNLEN
        STA MKNL
        STY FNLEN
        RTS
mkcli:  LDX MKNL
        BEQ mkcl2
        STX FNLEN
mkcl1:  LDA MKNM-1,X
        STA FNAME-1,X
        DEX
        BNE mkcl1
        BEQ mkcl5
mkcl2:  LDX #0                  ; none: NAME.CMP
mkcl3:  LDA FNAME,X
        CMP #'.'
        BEQ mkcl4
        INX
        CPX FNLEN
        BCC mkcl3
        CPX #13
        BCC mkcl4
        LDX #12
mkcl4:  LDY #0
mkcl6:  LDA s_cmp,Y
        STA FNAME,X
        INX
        INY
        CPY #4
        BNE mkcl6
        STX FNLEN
mkcl5:  JSR c_mk1
        LDA CMEND+1             ; errors: here, with the text, to be mended
        BEQ mkcl7
        LDA DSC                 ; (the drive's too)
        CMP #20
        BCS mkcl7
        JMP shquit
mkcl7:  RTS
s_cmp:  .byte ".CMP"
MKNL:   .byte 0
MKNM:   .res 16

; ---------------- MAKE "NAME" ----------------
; The file: $0801 to rt_end (its own header; mk_main starts it), the program
; compiled for rt_end (the first pass sees how long all is, the second writes
; it), the lines' table, the runtime as it stands
c_make: JSR takename
        LDA TOK
        BEQ c_mk1
        JMP synerr
c_mk1:  JSR csrc
        LDA #0
        STA CENTRY
        STA CENTRY+1
        JSR cmsg
        LDA CSP
        PHA
        JSR CMAKE
        PLA
        STA CSP
        LDA CMEND+1
        BNE cm1
        JMP cmdok               ; (its error is on the screen)
cm1:    JSR mkscr
        JSR dstatus
        LDA DSC
        CMP #20
        BCC cm2
cmerr:  LDA #13
        JSR CHROUT
        JMP derr
cm2:    JSR open15
        LDA #0
        LDX #0
        JSR mkopn
        LDA #2
        LDX DEV
        LDY #1
        JSR SETLFS
        JSR OPEN
        JSR dstat0
        LDA DSC
        BNE cmcl
        LDX #2
        JSR CHKOUT
        BCS cmcl
        JSR mkplan
        JSR hswap
        LDA #<PRGSTART
        JSR CHROUT
        LDA #>PRGSTART
        JSR CHROUT
        LDX #0
.ifdef C128
        LDA CGFX
        BEQ cm2b
        JSR gmhead
        JMP cm2c
cm2b:
.endif
        JSR cmpart
cm2c:   JSR hswap
        LDA CSP
        PHA
        JSR CMAKE2
        PLA
        STA CSP
        LDA CMEND+1
        BEQ cmbad
        LDX #2
        JSR CHKOUT
        BCS cmcl
        LDX #1
cm3:    JSR cmpart              ; (C128: the runtime is in the head)
.ifndef C128
        INX
        CPX #4
        BNE cm3
.endif
        JSR CLRCHN
cmcl:   LDA #2
        JSR CLOSE
        JSR dstat0
        LDA DSC
        BNE cmerr
        JSR close15
        LDX #0                  ; the time
cmo1:   LDA finish2,X
        STA LDBUF+$100,X
        INX
        BNE cmo1
        JSR PTIME
        JMP cmdok
cmbad:  LDA #2                  ; an error in the second pass (a line that is
        JSR CLOSE               ;  not there; told): no file
        JSR close15
        JSR mkscr
        JSR dstatus
        JMP cmdok
; the part X: the head, the lines' table, the runtime's two
cmpart: LDA mkfl,X
        STA PTR
        LDA mkfh,X
        STA PTR+1
        STX MKX
        LDY #0
cm4:    LDA (PTR),Y
        JSR CHROUT
        INC PTR
        BNE cm5
        INC PTR+1
cm5:    LDX MKX
        LDA PTR
        CMP mktl,X
        BNE cm4
        LDA PTR+1
        CMP mkth,X
        BNE cm4
        RTS
mkfl:   .byte <PRGSTART,0,0,0
mkfh:   .byte >PRGSTART,0,$90,$C0
mktl:   .byte <rt_end,0,0,0
mkth:   .byte >rt_end,>SRCTOP,$9D,$CC
; the parts' places, here and in the program (mk_main's)
mkplan:
        LDA CMTAB
        STA mkfl+1
        LDA CMTAB+1
        STA mkfh+1
        SEC                     ; the table's end in the file
        LDA CMEND
        SBC CMTAB
        STA mk_sl
        STA mk_sl+1
        STA mk_sl+2
        LDA CMEND+1
        SBC CMTAB+1
        CLC
        ADC #>SRCTOP
        STA mk_sh+2             ; (each its last page's start)
        DEC mk_sh+2
        CLC
        ADC #$0C                ; (behind it $0D pages, then $0C)
        STA mk_sh+1
        CLC
        ADC #$0C
        STA mk_sh
        SEC                     ; the table's pages
        LDA #<SRCTOP
        SBC CMTAB
        TAX
        LDA #>SRCTOP
        SBC CMTAB+1
        STA mk_n+2
        TXA
        BEQ mkp1
        INC mk_n+2
mkp1:   LDX CLTOP+1
        DEX
        STX mk_dh+2
        RTS
hswap:  LDX #0
hs1:    LDA PRGSTART,X
        LDY proghdr,X
        STA proghdr,X
        TYA
        STA PRGSTART,X
        INX
        CPX #HDRLEN+3
        BNE hs1
        RTS
proghdr: PROGHDR_BYTES
        JMP mk_main
lexdot: JMP synerr
.ifdef C128
; ---------------- a program that draws (docs/languages/CBASIC.md, The bitmap) -------
CGFX   = $C02C          ; (the compiler sets it)
; the head to the file, as it is for $4001: its own BASIC lines, then what the
; list in bank 1 says is higher (or lower, a gate): cbbuild.py, changes
gmhead: LDX #0
gm1:    LDA proghdr2,X
        JSR CHROUT
        INX
        CPX #HDRLEN
        BNE gm1
        LDA #<PRGSTART+HDRLEN
        STA PTR
        LDA #>PRGSTART+HDRLEN
        STA PTR+1
        LDA #<RTAB
        STA ARG
        LDA #>RTAB
        STA ARG+1
        JSR gmnext
gm2:    LDY #0
        LDA (PTR),Y
        DEC GMN
        BNE gm3
        CLC
        ADC GMD
        PHA
        JSR gmnext
        PLA
gm3:    JSR CHROUT
        INC PTR
        BNE gm4
        INC PTR+1
gm4:    LDA PTR+1
        CMP #>rt_end
        BNE gm2
        RTS
gmnext: JSR gmget
        TAY
        AND #$7F
        BNE gn1
        LDA #127                ; none so far
        LDX #0
        BEQ gn3
gn1:    LDX #$24
        CPY #$80
        BCC gn3
        LDX #$EA
gn3:    STA GMN
        STX GMD
        RTS
gmget:  LDY #0                  ; the list's next byte, from bank 1
        LDX #1
        LDA #ARG
        JSR INDFET
        INC ARG
        BNE gg1
        INC ARG+1
gg1:    RTS
GMN:    .byte 0
GMD:    .byte 0
.endif

c_bye:  JMP shquit

; ---------------- the line numbers in .BAS files ----------------
; (GOTO needs them: FORTRAN's files have none.) LOAD: the line in LNBUF by
; its own number; one without: the last one's + 10
lsnum:  LDY TLEN
        LDA #0
        STA LNBUF,Y
        LDA LNBUF
        CMP #48
        BCC lsn1
        CMP #58
        BCS lsn1
        JMP edline
lsn1:   JMP el5
; SAVE: the number and a space before the line Z1's text
svnum:  LDY #2
        LDA (Z1),Y
        TAX
        DEY
        LDA (Z1),Y
        JSR rt_pru
        LDA #32
        JMP CHROUT

; ---------------- BASIC's own programs ----------------
; LOAD of a tokenized file: it starts with $01 (a text never does). Each
; line made text again; the words are the ROM's (RESLST)
lotok:
        LDA TLEN
        ORA SRC
        BEQ tk0
        LDA LCH
        JMP lo1a
tk0:    JSR tkget               ; ($08)
        LDA #0
        STA TKE
tk1:    JSR tkget               ; the next line's address: 0, the end
        JSR tkget
.ifdef C128
        BNE tk1a
        JMP tk9
tk1a:
.else
        BEQ tk9
.endif
        JSR tkget
        STA LNUM
        JSR tkget
        STA LNUM+1
        LDA #0
        STA TLEN
        STA RNQ
        STA TKR
tk2:    JSR tkget
        BEQ tk6
        CMP #34
        BNE tk3
        TAX
        LDA RNQ
        EOR #1
        STA RNQ
        TXA
tk3:    TAX
        BPL tk5
        LDA RNQ
        ORA TKR
        BNE tk4
        CPX #$FF
        BEQ tk4
.ifdef C128
        LDA #<B7_RESLST
        LDY #>B7_RESLST
        CPX #$CE
        BEQ tk3c
        CPX #$FE
        BNE tk3d
        LDA #<B7_WORDS2
        LDY #>B7_WORDS2
        BNE tk3e
tk3c:   LDA #<B7_WORDS1
        LDY #>B7_WORDS1
tk3e:   PHA                     ; its second byte: from 2
        TYA
        PHA
        JSR tkget
        CLC
        ADC #$80-2
        TAX
        PLA
        TAY
        PLA
tk3d:   STA PTR
        STY PTR+1
.else
        CPX #$CC
        BCS tk3a
.endif
        CPX #$8F                ; REM: the rest as it is
        BNE tk3b
        STX TKR
tk3b:   JSR tkword
        JMP tk2
.ifndef C128
tk3a:   LDX #91                 ; (another BASIC's word: a syntax error there)
.endif
tk4:
tk5:    TXA
        JSR tkput
        JMP tk2
tk6:    LDA CUTF
        BEQ tk7
        INC CUTN
        LDA #0
        STA CUTF
tk7:    LDA TLEN
.ifdef C128
        BNE tk7a
        JMP tk1
tk7a:
.else
        BEQ tk1
.endif
        LDA #<LNBUF
        STA TP
        LDA #>LNBUF
        STA TP+1
        JSR el5
        JSR pgstep
        JMP tk1
tk9:    LDA LST                 ; more than the program?
        AND #$40
        BNE tk10
        INC TKE
tk10:   LDA #0                  ; (SAVE is not to write over it)
        STA CURLEN
        LDA TKE
        BEQ tk11
        JSR rt_prs
        .byte 13,"MACHINE CODE BEHIND IT: LEFT OUT",0
tk11:   JMP lo_end
; the next byte, Z; the file's end too early: done
tkget:  LDA LST
        AND #$40
        BEQ tkg1
        PLA
        PLA
        JMP tk10
tkg1:   JSR rt_getc
        STA LCH
        LDA RST
        STA LST
        AND #$BF
        BEQ tkg2
        PLA
        PLA
        JMP lo_ie
tkg2:   LDA LCH
        RTS
tkput:  LDX TLEN
        CPX #250
        BCC tkp1
        STA CUTF
        RTS
tkp1:   STA LNBUF,X
        INC TLEN
        RTS
; the word X; a space first when a letter is before it (T OR, not TOR)
tkword:
.ifndef C128
        LDA #<RESLST
        STA PTR
        LDA #>RESLST
        STA PTR+1
.endif
        LDY #0
tkw1:   CPX #$80
        BEQ tkw3
tkw2:   JSR tkrom
        BPL tkw2
        DEX
        BNE tkw1
tkw3:   JSR tkrom
        STA RNC
        AND #$7F
        CMP #'A'
        BCC tkw5
        PHA
        LDX TLEN
        BEQ tkw4
        LDA LNBUF-1,X
        CMP #'A'
        BCC tkw4
        CMP #91
        BCS tkw4
        LDA #32
        JSR tkput
tkw4:   PLA
tkw5:   JSR tkput
        LDA RNC
        BMI tkw6
        JSR tkrom
        STA RNC
        AND #$7F
        JMP tkw5
tkw6:   RTS
tkrom:
.ifdef C128
        LDA KWP                 ; (the core's pointer: lent)
        PHA
        LDA KWP+1
        PHA
        LDA PTR
        STA KWP
        LDA PTR+1
        STA KWP+1
        JSR KWRD
        STA RNK
        PLA
        STA KWP+1
        PLA
        STA KWP
        LDA RNK
.else
        INC R6510               ; a byte of the ROM's table, the flags its
        LDA (PTR),Y
        DEC R6510
.endif
        INY
        BNE tkr1
        INC PTR+1
tkr1:   ORA #0
        RTS

; ---------------- RENUM ----------------
; the numbers behind GOTO, GOSUB and THEN first (each line made again in
; RNB; twice: the first time only to see that it fits), then the lines' own
RNB    = LDBUF
c_renum: LDA #0
        STA RNP
        STA RNG
        STA RNG+1
rn0:    LDA #0
        STA LNUM
        STA LNUM+1
rn1:    JSR findline            ; the first line from LNUM on
        LDY #0
        LDA (Z1),Y
        BEQ rn8
        SEC
        SBC #4
        STA RNL
        INY
        LDA (Z1),Y
        STA LNUM
        INY
        LDA (Z1),Y
        STA LNUM+1
        JSR rnline
        LDA RNF
        BEQ rn7
        LDA RNP
        BNE rn5
        LDA RNO                 ; how much longer
        SEC
        SBC RNL
        BCC rn7
        CLC
        ADC RNG
        STA RNG
        BCC rn7
        INC RNG+1
        JMP rn7
rn5:    LDA #<RNB
        STA TP
        LDA #>RNB
        STA TP+1
        LDA RNO
        STA TLEN
        JSR el5
rn7:    INC LNUM
        BNE rn1
        INC LNUM+1
        BNE rn1
rn8:    LDA RNP
        BNE rn9
        JSR srcend
        INC RNG+1               ; (el6 looks at pages)
        CLC
        LDA Z2
        ADC RNG
        LDA Z2+1
        ADC RNG+1
        CMP #>SRCTOP
        BCC rn8a
        JMP oom
rn8a:   INC RNP
        JMP rn0
rn9:    JMP renhdr

; the line Z1 into RNB, the numbers changed: RNO its length, RNF: any
rnline: LDA #0
        STA RNF
        STA RNO
        STA RNQ
        LDA #3
        STA RNI
rl1:    LDY RNI
        LDA (Z1),Y
        BEQ rl9
        CMP #34
        BNE rl2
        LDA RNQ
        EOR #1
        STA RNQ
        JMP rl3
rl2:    LDA RNQ
        BNE rl3
        JSR rnkey
        BCS rl4
rl3:    JSR rncopy
        JMP rl1
rl4:    JSR rncopy              ; the word
        DEC RNK
        BNE rl4
        LDA RNJ
        BNE rl6
rl5:    JSR rncopy              ; REM: the rest as it is
        BNE rl5
        RTS
rl6:    JSR rnspc               ; numbers, commas between them
        SEC
        SBC #48
        BCC rl1
        CMP #10
        BCS rl1
        JSR rnnum
        JSR rnspc
        CMP #','
        BNE rl1
        JSR rncopy
        JMP rl6
rl9:    RTS
rncopy: LDY RNI                 ; a character over (Z: the line's end)
        LDA (Z1),Y
        BEQ rcp9
        INC RNI
rnput:  LDX RNO
        CPX #250
        BCS rnlong              ; (the first time through: nothing changed yet)
        STA RNB,X
        INC RNO
        LDA #1
rcp9:   RTS
rnlong: JMP oom
rnspc:  LDY RNI                 ; spaces over; A the character behind
        LDA (Z1),Y
        CMP #32
        BNE rcp9
        JSR rncopy
        JMP rnspc
; a word of rnwrd at RNI? C, RNK its length, RNJ 0: REM
rnkey:  LDX #0
rk1:    LDA rnwrd,X             ; its length (0: no more)
        BEQ rk9
        STA RNK
        STX RNX
        LDA rnwrd+1,X
        STA RNJ
        LDY RNI
        STY RNY
        LDA RNK
        STA RNC
rk2:    LDY RNY
        LDA (Z1),Y
        CMP rnwrd+2,X
        BNE rk3
        INC RNY
        INX
        DEC RNC
        BNE rk2
        SEC
        RTS
rk3:    LDA RNX
        CLC
        ADC RNK
        ADC #2
        TAX
        JMP rk1
rk9:    CLC
        RTS
rnwrd:  .byte 4,1,"GOTO"
        .byte 5,1,"GO TO"
        .byte 5,1,"GOSUB"
        .byte 4,1,"THEN"
        .byte 3,0,"REM"
.ifdef C128
        .byte 4,1,"ELSE"
        .byte 7,1,"RESTORE"
        .byte 2,1,$45,$CC
        .byte 3,1,$52,$45,$D3
.endif
        .byte 2,1,$47,$CF       ; (BASIC's short forms)
        .byte 3,1,$47,$4F,$D3
        .byte 2,1,$54,$C8
        .byte 0
; the number at RNI: its line's new one to RNB; no such line: as it is
rnnum:  LDA RNI
        STA RNY
        LDA Z1
        CLC
        ADC RNI
        STA TP
        LDA Z1+1
        ADC #0
        STA TP+1
        JSR lexnum
        LDA TP
        SEC
        SBC Z1
        STA RNX                 ; (behind it)
        LDA #<SRC
        STA Z2
        LDA #>SRC
        STA Z2+1
        LDA #10
        STA M0
        LDA #0
        STA M1
ru1:    LDY #0
        LDA (Z2),Y
        BEQ ru8
        INY
        LDA (Z2),Y
        CMP TOKV
        BNE ru2
        INY
        LDA (Z2),Y
        CMP TOKV+1
        BEQ ru4
ru2:    LDY #0
        LDA (Z2),Y
        CLC
        ADC Z2
        STA Z2
        BCC ru3
        INC Z2+1
ru3:    LDA M0
        CLC
        ADC #10
        STA M0
        BCC ru1
        INC M1
        JMP ru1
ru8:    JSR rncopy              ; no such line
        LDA RNI
        CMP RNX
        BNE ru8
        RTS
ru4:    LDA RNX
        STA RNI
        INC RNF
        LDX #0                  ; M0/M1 in decimal
        STX RNC
ru5:    LDY #48
ru6:    LDA M0
        CMP p10lo,X
        LDA M1
        SBC p10hi,X
        BCC ru7
        LDA M0
        SEC
        SBC p10lo,X
        STA M0
        LDA M1
        SBC p10hi,X
        STA M1
        INY
        JMP ru6
ru7:    CPY #48
        BNE ru7a
        LDA RNC
        BEQ ru7b                ; (no 0 in front)
ru7a:   INC RNC
        STX RNY
        TYA
        JSR rnput
        LDX RNY
ru7b:   INX
        CPX #5
        BNE ru5
        RTS

c_help: JSR rt_prs
        .byte 13,"EDIT: 10 PRINT ",34,"HI",34,"  (10=LINE NUMBER)",13
        .byte "      10 (ALONE) DELETES LINE 10",13
        .byte "CMDS: LIST [A-B] RUN [N] NEW RENUM",13
        .byte "      NAMES [X]  LIST X (REM, DIM, FN)",13
        .byte "      DIR [*] DRIVE N",13
        .byte "      LOAD",34,"F",34," SAVE[",34,"F",34,"] (TEXT, .BAS)",13
        .byte "      MAKE",34,"F",34," (A PROGRAM)  EXIT (QUIT)",13
        .byte "      RUN",34,"P",34," (A PROGRAM, THEN BACK)",13
        .byte "BASIC V2, BUT FOR SAVE, VERIFY,",13
        .byte "  LIST, CONT, NEW IN A PROGRAM",13
        .byte "HEX: POKE $D020,0",13
        .byte "SCREEN: PRINT @X,Y;A$   PLOT X,Y,CH,C",13
        .byte "REM ** FI A,B: A AND B ARE INTEGERS",13
        .byte ":: COMMAND: LEFT TO BASIC ITSELF",13,0
        JSR keyhelp
        JMP cmdok

; NAMES, LIST NAME: names.asm, a part (../parts.py)
.ifdef C128
c_names: JMP nmall
nmlist: JSR nmlst
        JMP ll3
.else
c_names: JSR ioget
        JMP LDBUF
nmlist: JSR ioget
        JSR LDBUF+3
        JMP ll3
.endif

cmdtab: .byte "NAMES",0
        .word c_names
        .byte 0
        .byte "MAKE",0
        .word c_make
        .byte 0
        .byte "LIST",0
        .word c_list
        .byte 0
        .byte "RUN",0
        .word c_run
        .byte 0
        .byte "NEW",0
        .word c_new
        .byte 0
        .byte "SAVE",0
        .word c_save
        .byte 0
        .byte "LOAD",0
        .word c_load
        .byte 0
        .byte "DIR",0
        .word c_dir
        .byte 0
        .byte "BYE",0
        .word c_bye
        .byte 0
        .byte "EXIT",0
        .word c_bye
        .byte 0
        .byte "QUIT",0
        .word c_bye
        .byte 0
        .byte "HELP",0
        .word c_help
        .byte 0
        .byte "DRIVE",0
        .word c_drive
        .byte 0
        .byte "RENUM",0
        .word c_renum
        .byte 0
        .byte 0
