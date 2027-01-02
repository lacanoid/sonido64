cold:   JSR basout
;@IF SNOBOL*
        JSR sninit
;@ELIF MASM64 MASM128
        JSR brkon
        JSR tabdrop
        LDA #0
        STA TABNO
        STA INCK
;@ELIF PROLOG
        JSR plinit
;@FI
        LDA #<warm
        STA entry+1
        LDA #>warm
        STA entry+2
        LDA FA                  ; the drive we came from (8 if lower)
        CMP #8
        BCS co1
        LDA #8
co1:    STA DEV
        STA SHSELF
;@IF CBASIC*
        LDA #<nmrepl
        STA CNMIV
        LDA #>nmrepl
        STA CNMIV+1
        LDA #<CNMI              ; (0.15) RUN/STOP + RESTORE: a program
;@ELSE
        LDA #<nmrepl            ; (0.15) RUN/STOP + RESTORE: a program
;@FI
        STA NMIGO               ;  running: the prompt; at it: EXIT
;@IF CBASIC*
        LDA #>CNMI
;@ELSE
        LDA #>nmrepl
;@FI
        STA NMIGO+1
        LDA #<nmleave
        STA NMIQUIT
        LDA #>nmleave
        STA NMIQUIT+1
        LDA #$80
        STA NMIRUN
        LDA #0
        STA C15
        STA RUNF
        STA FNLEN
.ifdef FREAL
        STA RUSED
        STA XUSED               ; (looked at by every word typed)
.endif
.ifdef INCL
        STA NPAR                ; (so is this)
.endif
;@IF COBOL
        JSR pcwhere             ; where COBOL.LIB is
;@FI
        JSR shstart             ; KEEP: back from a program we ran?
        CMP #1
        BNE co2
.ifdef FBANK1
        JSR s1in                ; (0.24) the source back from bank 1
.endif
;@IF SNOBOL128
        JSR s1in
        JSR shback              ; the source kept, if it is whole
;@ELIF CBASIC*
        JSR kpback              ; the source kept, if it is whole
;@ELSE
        JSR shback              ; the source kept, if it is whole
;@FI
        JSR shend
        JMP mready
co2:
;@IF MASM64 MASM128
        JSR symclr
;@FI
        LDA #0
        STA SRC
        STA CHGD
        STA CURLEN              ; (0.17) no file yet
;@IF FORTRAN* COBOL* MASM64 MASM128
        STA NMF
        STA NMF+17
;@FI
        JSR getargs             ; BUF and COUNT, before anything uses them
;@IF COBOL*
        JSR cmdmode
;@FI
        LDA #147
        JSR CHROUT
        JSR rt_prs
        .byte 13,@BANNER@,13,13,0
        JSR pfree
        JSR rt_prs
        .byte @TITLE@,13,0
        JSR keyhelp
        LDA FNLEN
        BEQ mready
;@IF CBASIC*
        JSR mkarg2
;@FI
        JSR argload
        JMP mready
;@IF CBASIC128
warmhi:                         ; (from warm, below $4000: cbbuild.py)
;@ELSE
warm:   JSR sys_init
;@FI
        JSR basout
;@IF MASM64 MASM128
        JSR brkon
;@FI
mready:
;@IF COBOL*
        JSR srcback             ; (0.22) the source back from bank 1 or the REU
;@FI
        JSR io_fast              ; (0.19) the speed back after a command
.ifdef FBANK1
        JSR s1back              ; (0.24) the source back from bank 1
.endif
        JSR rt_prs
        .byte 13,"READY.",13,0
;@IFNOT APL ALJABR64 XBASE* FORTH
        LDA #$FF                ; (AUTO: a number only after a line)
        STA EDNX+1
;@FI
mloop:  LDA #0
        STA NMIRUN
        JSR getline
        LDA #$80
        STA NMIRUN
        LDA #<IBUF
        STA TP
        LDA #>IBUF
        STA TP+1
        LDA #$FF
        STA CURLINE
        STA CURLINE+1
        JSR docmd
        BCS mready
        CMP #0
        BNE mready
        JMP mloop

nmrepl: LDX qu_sp
        TXS
;@IF SNOBOL* PROLOG
        JSR nmfix
;@ELIF MASM64 MASM128
        JSR pgback
        LDA #0
        STA PACT
;@ELIF CBASIC*
        JSR CORER
;@FI
.ifdef FREAL
        LDA RUSED               ; (a program with REALs: the ROM out again)
        BEQ nmr1
        JSR rl_off
nmr1:
.endif
        JMP mready
getline: JSR edwait             ; (0.80) the line typed, up to RETURN
        LDX #0
gl1:    STX GLX
        JSR CHRIN
        LDX GLX
        CMP #13
        BEQ gl2
        CPX #88
        BCS gl1
        STA IBUF,X
        INX
        JMP gl1
gl2:
        LDA #13                 ; the KERNAL does not echo RETURN (BASIC prints it)
        JSR CHROUT
        LDA #0
        STA IBUF,X
        RTS

; prline: the line at Z1 as LIST prints it, its number, a space, its text
prline: LDY #2
        LDA (Z1),Y
        TAX
        DEY
        LDA (Z1),Y
;@IFNOT APL ALJABR64 XBASE* FORTH
        JSR prnum
;@ELSE
        JSR rt_pru
;@FI
        LDA #32
        JSR CHROUT
        LDY #3
ll5:    LDA (Z1),Y
        BEQ ll6
        STY LLY
        JSR CHROUT
        LDY LLY
        INY
        BNE ll5
ll6:    RTS
; edscrl: (0.80) the listing scrolled, the user: "some c64 programs,
; especially monitors have a feature where one can "scroll" the listing by
; using CRSR up/down when on the top or bottom screen line." A, a key from
; edwait: CRSR up on the top row brings in the line before the first one
; on the screen (a row that begins a line with its number and a space,
; that line in the program), CRSR down on the bottom row the line after the
; last one; none on the screen: the program's last, its first. C set: not
; ours (in quotes or inserting too), A kept for the echo. (0.82, the user
; on a long line's blank row: "Fix it") a line takes all its rows: the
; rows made first, then it is printed in them; the screen kept full (the
; C64's scroll takes a top line's two rows: lines after it fill the room)
; and whole (a line's first row left at the bottom: the line before
; brought in too; none: the row blank), so the rows' links (LDTB1) stay
; right and RETURN on either row of a line edits all of it
EDK = LISTHI                    ; (the key, the column: LIST's)
EDC = LISTHI+1
EDR = TLEN                      ; (a row; the first free one; the rows put in)
EDN = LISTLO                    ; (digits; a line's rows)
EDP = LISTLO+1                  ; (the cursor's row; $80: a line cut)
EDG = MVN                       ; (the rows printing a line goes over)
qsno:   LDA EDK
        SEC
        RTS
;@IF FORTH
edscr2: STA EDK
;@ELSE
edscrl: STA EDK
;@FI
        SEC
        SBC #$89                ; C= + F1, F3, F5, F7 (fkwait's: $89-$8C)
        CMP #4
        BCS qspl
;@IF SNOBOL128
        JSR srcin
;@FI
        JSR edpage
        JMP inmark              ; (HOME: here from now on)
qspl:   SEC
        JSR PLOT                ; X the row, Y the column
        STY EDC
        LDA QTSW
        ORA INSRT
        BNE qsno
        LDA SHFLAG              ; (0.82) C= held: the user's "a key
        AND #2                  ;  combination to quickly go to the bottom
        BEQ qs3                 ;  line, perhaps C=DOWN? C=RIGHT could mean
        LDA EDK                 ;  end of line." (the KERNAL's C= + CRSR
        AND #$7F                ;  keys are SHIFT's: $91, $9D)
        CMP #29
        BNE qs2c
        JMP edend
qs2c:   CMP #17
        BNE qs3
        JMP edbot
qs3:    LDA EDK
        CMP #17                 ; CRSR down
        BEQ qs4
        CMP #145                ; CRSR up
        BNE qsno
        TXA
        BNE qsno
        JMP qs1
qs4:    CPX #24
        BNE qsno
        JSR edlast
        INC LNUM                ; the line after it (none: $FFFF + 1, the
        BNE qs7                 ;  first)
        INC LNUM+1
qs7:    JSR findline
        LDA #25                 ; no free row at the bottom yet
        STA EDR
        STA EDP
        LDY #0
        LDA (Z1),Y
        BNE qw1
        LDA #1                  ; (0.82) past the end, the user: "it should
        STA EDG                 ;  continue scrolling up empty lines": a row
        BNE qw2                 ;  made, empty, the cursor on it
qw1:    JSR edlen
qw2:    LDA EDR                 ; room for the rows it goes over?
        CLC
        ADC EDG
        CMP #26
        BCC qw4
qw3:
.ifdef C128
        LDX #1                  ; (128: its scroll takes a row: a top line's
        JSR edcont              ;  second row goes after it)
        PHP
.endif
        LDX #24                 ; no: the screen up, a RETURN on the bottom
        LDY #0                  ;  row (the C64's: the top line's rows all)
        CLC
        JSR PLOT
        LDA #13
        JSR CHROUT
        SEC
        JSR PLOT                ; X: 25 - the rows gone
qw7:    DEC EDR
        DEC EDP
        DEC INROW               ; (the input's row goes up with the rest)
        INX
        CPX #25
        BCC qw7
.ifdef C128
        PLP
        BCS qw3
.endif
        JMP qw2
qw4:    LDY #0
        LDA (Z1),Y
        BEQ qw8
        LDX EDR
        JSR esline
        LDA EDR
        CLC
        ADC EDN
        STA EDR
        CMP #25
        BCS qw6
        LDY #0                  ; rows left: the next line in them
        CLC
        LDA Z1
        ADC (Z1),Y
        STA Z1
        BCC qw5
        INC Z1+1
qw5:    LDA (Z1),Y
        BNE qw1
qw6:    LDX EDP                 ; the cursor: the first new line's row
        .byte $2C               ; (BIT abs: the LDX skipped)
qw8:    LDX #24                 ; (past the end: the bottom row)
.ifndef C128
        LDA EDC                 ; (a line's second row: its column there)
        CMP #40
        BCC qs8
        SBC #40
        STA EDC
.endif
qs8:    LDY EDC                 ; the cursor back on its column
qs8a:   CLC
        JSR PLOT
qs9:    CLC
        RTS
qs1:    JSR ed_top              ; (none: the end)
        JSR edprev              ; the line before it
        BCS qs9
        LDA #0                  ; the rows put in at the top
        STA EDR
qv1:    JSR edlen
        LDA EDR
        CLC
        ADC EDN
        STA EDR
        LDA #25                 ; the rows that go at the bottom: a line's
        SEC                     ;  first row left there?
        SBC EDN
        TAX
        LDA #0
        STA EDP
        JSR edcont
        ROR EDP
.ifdef C128
        LDA #27                 ; (128) the editor's ESC W: the screen down
        JSR CHROUT              ;  a row (the VDC's block copy on 80
        LDA #'W'                ;  columns; a long line's second row: the
        JSR CHROUT              ;  editor's own, as it is printed)
.else
qv5:    JSR edsdn
        DEC EDN
        BNE qv5
.endif
        LDX #0
        JSR esline
        BIT EDP
        BPL qv8
        JSR edprev              ; a line cut: the line before too
        BCC qv1
.ifdef C128
        LDX #24                 ; none: the row blank (128: ESC Q)
        LDY #0
        CLC
        JSR PLOT
        LDA #27
        JSR CHROUT
        LDA #'Q'
        JSR CHROUT
.else
        LDY #39                 ; none: the row blank
qv6:    LDA #32
        STA SCREEN+960,Y          ; (row 24: 24 * 40)
        LDA COLOR
        STA COLRAM+960,Y
        DEY
        BPL qv6
.endif
qv8:    CLC                     ; the input's row went down with the rest
        LDA INROW
        ADC EDR
        STA INROW
        LDX EDR                 ; the cursor: the row above the old top one
        DEX
        JMP qs8
; the lines as common/edpage.inc wants them (Z1 the one in hand)
EPK = EDP
EPN = EDC
        .include "edpage.inc"
; edlast: LNUM the last line on the screen (C set), else $FFFF
edlast: LDX #24
qs5:    STX EDR
        JSR edcont
        BCS qs5b
        TXA
        JSR edrow
        BCS qs6
qs5b:   LDX EDR
        DEX
        BPL qs5
        CLC
qs6:    RTS
ed_bot: JSR edlast
        BCC edno
        JSR findline
        CLC
        RTS
edno:   SEC
        RTS
ed_top: LDX #0                  ; Z1 the first line on the screen; none (C
qs1a:   STX EDR                 ;  set): the end
        JSR edcont
        BCS qs1b
        TXA
        JSR edrow
        BCS qs2
qs1b:   LDX EDR
        INX
        CPX #25
        BCC qs1a
        JSR findline
        SEC
        RTS
qs2:    JSR findline
        CLC
        RTS
ed_first: LDA #0
        STA LNUM
        STA LNUM+1
        JSR findline
edat:   LDY #0                  ; C set: Z1 is the end
        LDA (Z1),Y
        CMP #1
        LDA #0
        ROL
        EOR #1
        LSR
        RTS
ed_end: LDA #$FF
        STA LNUM
        STA LNUM+1
        JMP findline
ed_next: LDY #0
        CLC
        LDA Z1
        ADC (Z1),Y
        STA Z1
        BCC edat
        INC Z1+1
        BCS edat
ed_full: LDA EPN
        CMP #24
        RTS
ed_show: JSR prline
        LDA #0
        STA QTSW
        STA RVS
        RTS
; edend: (0.82) C= + CRSR right: the cursor after the last character of
; its line (its two rows one; the spaces after it not counted), as
; txed64's END
edend:  TXA                     ; (X the cursor's row) up to the line's first
        BEQ qn2
        JSR edcont
        BCC qn2
        DEX
        BPL edend
qn2:    STX EDR
        LDA #0                  ; its rows: a second (bit 7)?
        STA EDN
        INX
        CPX #25
        BCS qn1
        JSR edcont
        ROR EDN
qn1:
.ifdef C128
        LDA #40                 ; (128: 80 a row on 80 columns)
        BIT qu_80
        BPL qn1a
        ASL
qn1a:   STA EDG
        BIT EDN
        BPL qn1b
        ASL
qn1b:   TAY
.else
        LDY #40
        BIT EDN
        BPL qn1b
        LDY #80
qn1b:
.endif
        DEY                     ; its last column
qn3:    STY EDN
        LDA EDR
        LDY #0
        JSR rt_scrad
        LDY EDN
qn4:
.ifdef C128
        JSR edld
.else
        LDA (PTR),Y
.endif
        CMP #32
        BNE qn5
        DEY
        CPY #$FF
        BNE qn4
qn5:    INY                     ; the column after it (a full line: its last)
        CPY EDN
        BCC qn6
        LDY EDN
qn6:    TYA
        LDX EDR
.ifdef C128
        CMP EDG
        BCC qn7
        SBC EDG
.else
        CMP #40
        BCC qn7
        SBC #40
.endif
        INX
qn7:    TAY
        JMP qs8a
; edbot: C= + CRSR down: an empty row below all there is on the screen (the
; user, 2027-01-01: "in an empty line below the last line of the listing");
; none free: the screen up. The input begins there
edbot:  LDX #24
edb1:   STX EDP
        JSR edend               ; column 0: the row is empty
        SEC
        JSR PLOT
        TYA
        BNE edb2
        LDX EDP
        DEX
        BPL edb1
        BMI edb3                ; (an empty screen: the top)
edb2:   LDA #13
        JSR CHROUT
edb3:   JMP inmark
.ifdef C128
; edld: (128) A the character Y on from PTR (80 columns: the VDC's)
edld:   BIT qu_80
        BMI qy1
        LDA (PTR),Y
        RTS
qy1:    LDA PTR+1
        PHA
        LDA PTR
        PHA
        TYA
        CLC
        ADC PTR
        STA PTR
        BCC qy2
        INC PTR+1
qy2:    JSR scr_ld
        STA EDK
        PLA
        STA PTR
        PLA
        STA PTR+1
        LDA EDK
        RTS
.endif
; edprev: Z1 the line before Z1's (C set: none, Z1 the first)
ed_prev:
edprev: LDA Z1
        STA Z2
        LDA Z1+1
        STA Z2+1
        LDA #<SRC
        STA Z1
        LDA #>SRC
        STA Z1+1
        CMP Z2+1
        BNE qp1
        LDA Z1
        CMP Z2
        BEQ qp9
qp1:    LDA Z1
        STA Z3
        LDA Z1+1
        STA Z3+1
        LDY #0
        CLC
        LDA Z1
        ADC (Z1),Y
        STA Z1
        BCC qp2
        INC Z1+1
qp2:    CMP Z2
        BNE qp1
        LDA Z1+1
        CMP Z2+1
        BNE qp1
        LDA Z3
        STA Z1
        LDA Z3+1
        STA Z1+1
        CLC
qp9:    RTS
; edlen: EDN the rows the line Z1 takes as prline prints it (its number, a
; space, its text; 40 characters a row, 80 on the 128's 80 columns; a
; line two rows at most, then another one), EDG the rows the cursor goes
; over while it is printed (the row after a line of 80 too)
edlen:  LDY #3
qe1:    LDA (Z1),Y
        BEQ qe2
        INY
        BNE qe1
qe2:    DEY                     ; the text's length + 2, a digit more for
        STY EDG                 ;  each of 10 100 1000 10000 the number
        LDX #3                  ;  reaches: its characters
qe3:
;@IFNOT APL ALJABR64 XBASE* FORTH
        LDA EDM                 ; (ZEROS: all five digits)
        AND #EDM_ZERO
        BNE qe3a
;@FI
        LDY #1
        LDA (Z1),Y
        CMP p10lo,X
        INY
        LDA (Z1),Y
        SBC p10hi,X
        BCC qe4
qe3a:   INC EDG
qe4:    DEX
        BPL qe3
        LDA EDG
        LDX #0
.ifdef C128
        LDY #40
        BIT qu_80
        BPL qe5
        LDY #80
qe5:    STY EDN
qe6:    CMP EDN
        BCC qe7
        SBC EDN
.else
qe6:    CMP #40
        BCC qe7
        SBC #40
.endif
        INX
        BNE qe6
qe7:    INX
        STX EDG
        STX EDN
        TAY                     ; (a line of 80, 160: the cursor's row after
        BNE qe9                 ;  it is not its)
        TXA
        LSR
        BCC qe9
        DEC EDN
qe9:    RTS
; edcont: C set: row X goes on from the row above, a line's second (X kept)
edcont:
.ifdef C128
        TXA                     ; (128) its bit in BITABL
        LSR
        LSR
        LSR
        TAY
        LDA BITABL,Y
        PHA
        TXA
        AND #7
        TAY
        PLA
qt1:    ASL
        DEY
        BPL qt1
        RTS
.else
        LDA LDTB1,X             ; (bit 7 clear)
        EOR #$80
        ASL
        RTS
.endif
; esline: the line Z1 printed on row X, from its start (the C64's AUTODN
; off: a line's second row is the one made for it; curoff puts it back)
esline:
.ifndef C128
        LDA #0
        STA AUTODN
.endif
        LDY #0
        CLC
        JSR PLOT
        JSR prline
        LDA #0                  ; (no RETURN after it: quotes, reverse off)
        STA QTSW
        STA RVS
        RTS
; edrow: row A's number (LNUM; C set: a line of the program begins the
; row: digits, then a space); LNUM $FFFF when it is not
edrow:  LDY #0
        JSR rt_scrad
        STY LNUM
        STY LNUM+1
        STY EDN
qr1:
.ifdef C128
        JSR scr_ld
.else
        LDA (PTR),Y
.endif
        CMP #32
        BEQ qr5
        SEC
        SBC #'0'
        CMP #10
        BCS qr9
;@IFNOT APL ALJABR64 XBASE* FORTH
        JSR edmul
;@ELSE
        PHA
        LDA LNUM                ; LNUM * 10 + the digit
        LDX LNUM+1
        ASL LNUM
        ROL LNUM+1
        ASL LNUM
        ROL LNUM+1
        CLC
        ADC LNUM
        STA LNUM
        TXA
        ADC LNUM+1
        STA LNUM+1
        ASL LNUM
        ROL LNUM+1
        PLA
        CLC
        ADC LNUM
        STA LNUM
        BCC qr2
        INC LNUM+1
;@FI
qr2:    INC PTR
        BNE qr3
        INC PTR+1
qr3:    LDY #0
        INC EDN
        LDA EDN
        CMP #6
        BCC qr1
qr9:    LDA #$FF
        STA LNUM
        STA LNUM+1
        CLC
        RTS
qr5:    LDA EDN
        BEQ qr9
        JSR findline
        BCC qr9
        RTS
.ifndef C128
; edsdn: (C64) the screen and its colours a row down from the top, the top
; row blank in the ink's colour; the line links (LDTB1) moved with them
edsdn:  LDX #0                  ; the rows from the top on down a row; edsdx: from X on
edsdx:  STX EDT
        LDX #23
        BNE qz1a
qz1:    TXA
        PHA
        LDY #0
        JSR rt_scrad
        JSR qzrow
        JSR rt_coladr
        JSR qzrow
        PLA
        TAX
        DEX
        BMI qz1b
qz1a:   CPX EDT
        BCS qz1
qz1b:   LDA EDT                 ; that row blank
        LDY #0
        JSR rt_scrad
        LDA #32
        JSR qz2
        JSR rt_coladr
        LDA COLOR
        JSR qz2
        LDX #24
qz3:    CPX EDT                 ; (row 24 alone: no row to take from)
        BEQ qz4
        LDA LDTB1-1,X           ; bit 7 from the row above, the rest its own
        EOR LDTB1,X
        AND #$80
        EOR LDTB1,X
        STA LDTB1,X
        DEX
        BPL qz3
qz4:    LDA LDTB1,X
        ORA #$80
        STA LDTB1,X
        RTS
qz2:    LDY #39
qz2a:   STA (PTR),Y
        DEY
        BPL qz2a
        RTS
EDT:    .byte 0
qzrow:  CLC
        LDA PTR
        ADC #40
        STA ARG
        LDA PTR+1
        ADC #0
        STA ARG+1
        LDY #39
qzr1:   LDA (PTR),Y
        STA (ARG),Y
        DEY
        BPL qzr1
        RTS
.endif

docmd:  TSX
        STX CSP
;@IF COBOL*
        JSR cmdmode
;@FI
        LDY #0
dc0:    LDA (TP),Y
        CMP #32
        BNE dc1
        JSR inctp
        JMP dc0
dc1:    CMP #0
        BEQ dcnone
        CMP #48
        BCC dc2
        CMP #58
        BCS dc2
        JMP edline
;@IF SNOBOL* PROLOG
dc2:    JMP repl
;@ELIF MASM64 MASM128
dc2:    JSR next
        LDA TP                  ; where its arguments start
        STA ATP
        LDA TP+1
        STA ATP+1
        LDA TOK
        CMP #'.'
        BNE dc3
        JMP c_dot
dc3:    CMP #':'
        BNE dc4
        JMP c_colon
dc4:    CMP #T_ID
        BNE dcsyn
        LDA #<cmdtab
        STA Z0
        LDA #>cmdtab
        STA Z0+1
        JSR lookup
        BCC dcsyn
        LDY #0
        LDA (Z0),Y
        STA KWH
        INY
        LDA (Z0),Y
        STA KWH+1
        JSR next
        JMP (KWH)
;@ELSE
dc2:    JSR next
        LDA TOK
        CMP #T_ID
        BNE dcsyn
        LDA #<cmdtab
        STA Z0
        LDA #>cmdtab
        STA Z0+1
        JSR lookup
        BCC dcsyn
        LDY #0
        LDA (Z0),Y
        STA KWH
        INY
        LDA (Z0),Y
        STA KWH+1
        JSR next
        JMP (KWH)
;@FI
dcnone: CLC
        LDA #0
        RTS
dcsyn:  JMP synerr
cmdok:  CLC
        LDA #1
        RTS
argload: TSX
        STX CSP
        LDA #$FF
        STA CURLINE
        STA CURLINE+1
        JSR lnamed
        BCS ag9
        LDA RUNF
        BEQ ag9
;@IF SNOBOL* MASM64 MASM128 PROLOG CBASIC*
        JMP c_run0
;@ELSE
        JMP c_run
;@FI
ag9:    RTS

; the arguments (run64's convention): BUF from COUNT on: a name, maybe
; quoted and followed by ,T (its type), and the options /R (run it) and
; /Dn (the drive). A token first in BUF: run from BASIC, no arguments.
getargs: LDA BUF
        BMI ga9
        LDY COUNT
ga1:    LDA BUF,Y
        BEQ ga9
        CMP #32
        BNE ga2
        INY
        BNE ga1
ga9:    RTS
ga2:    CMP #'/'
        BNE ga5
        LDA BUF+1,Y
        CMP #'R'
        BNE ga3
        LDA #1
        STA RUNF
        BNE ga4
;@IF CBASIC*
ga3:    CMP #'M'
        BNE ga3m
        LDA #2
        STA RUNF
        BNE ga4
ga3m:   CMP #'D'
;@ELSE
ga3:    CMP #'D'
;@FI
;@IF SNOBOL*
        BNE ga5b
;@ELSE
        BNE ga4
;@FI
        LDA #0
        STA GAD
        INY
        INY
gad1:   LDA BUF,Y
        SEC
        SBC #48
        BCC gad2
        CMP #10
        BCS gad2
        PHA
        LDA GAD
        ASL
        STA GAT
        ASL
        ASL
        CLC
        ADC GAT
        STA GAD
        PLA
        CLC
        ADC GAD
        STA GAD
        INY
        BNE gad1
gad2:   LDA GAD
        CMP #8
        BCC ga1
        CMP #31
        BCS ga1
        STA DEV
        JMP ga1
ga4:    LDA BUF,Y
        BEQ ga9
        CMP #32
        BEQ ga1
        INY
        BNE ga4
;@IF SNOBOL*
ga5b:   LDX FNLEN
        BEQ ga4
        JMP garest
ga5:    LDX FNLEN
        BEQ ga5a
        JMP garest
ga5a:   CMP #34
;@ELIF CBASIC*
ga5:    JSR mkarg
        LDX #0
        CMP #34
;@ELSE
ga5:    LDX #0
        CMP #34
;@FI
        BNE ga7a
        INY
ga6:    LDA BUF,Y
        BEQ ga8
        CMP #34
        BEQ ga6b
        CPX #16
        BCS ga6a
        STA FNAME,X
        INX
ga6a:   INY
        BNE ga6
ga6b:   INY
        JMP ga8
ga7a:   LDA BUF,Y
        BEQ ga8
        CMP #32
        BEQ ga8
        CMP #','
        BEQ ga8
        CPX #16
        BCS ga7b
        STA FNAME,X
        INX
ga7b:   INY
        BNE ga7a
ga8:    STX FNLEN
        LDA BUF,Y
        CMP #','
        BEQ ga8a
        JMP ga1
ga8a:   INY
        INY
        JMP ga1

; more (run64's common/more.inc): after each line printed. Z set: stop.
; SPACE pauses until the next key; RUN/STOP stops.
more:   JSR STOP
        BEQ mo9
        JSR GETIN
        CMP #32
        BNE mo8
mo1:    JSR GETIN
        CMP #0
        BEQ mo1
        CMP #3
        BEQ mo9
mo8:    LDA #1
mo9:    RTS

;@IF SNOBOL
edline: JSR dropf
        JSR ednum
;@ELIF SNOBOL128
edline: JSR dropf
        JSR srcin
        JSR ednum
;@ELSE
edline: JSR ednum
;@FI
        BCC edl0                ; (over 65535)
        JMP synerr
edl0:
        LDY #0
        LDA (TP),Y
        CMP #32
        BNE el1
        JSR inctp
el1:    LDY #0
el2:    LDA (TP),Y
        BEQ el3
        CMP #32
        BNE el4
        INY
        BNE el2
el3:    LDA #0
        STA TLEN
        JMP el5
el4:    LDY #0
el4a:   LDA (TP),Y
        BEQ el4b
        INY
        BNE el4a
el4b:   STY TLEN
;@IF SNOBOL* PROLOG
el5:    LDA #1
;@ELSE
el5:    LDA #1                  ; (not saved: nmleave)
;@FI
        STA CHGD
;@IF SNOBOL*
        STA STALE               ; (the variables were behind the source)
;@ELIF PROLOG
        STA STALE
;@FI
        JSR findline
        BCC el6
        LDY #0
        LDA (Z1),Y
        STA MVN
        JSR deline
el6:    LDA TLEN
        BEQ elok
        CLC
        ADC #4
        STA MVN
        JSR srcend
        CLC
        LDA Z2
        ADC MVN
        LDA Z2+1
        ADC #0
        CMP #>SRCTOP
        BCC el7
        JMP oom
el7:    JSR insgap
        LDY #0
        LDA MVN
        STA (Z1),Y
        INY
        LDA LNUM
        STA (Z1),Y
        INY
        LDA LNUM+1
        STA (Z1),Y
        CLC
        LDA Z1
        ADC #3
        STA Z2
        LDA Z1+1
        ADC #0
        STA Z2+1
        LDY #0
el8:    CPY TLEN
        BEQ el9
        LDA (TP),Y
        STA (Z2),Y
        INY
        JMP el8
el9:    LDA #0
        STA (Z2),Y
;@IFNOT APL ALJABR64 XBASE* FORTH
elok:   LDA TLEN
        BEQ elo1                ; (a line gone, or nothing typed after AUTO's
        JSR ednxt               ;  number: none offered)
        .byte $2C               ; (BIT abs: the LDA skipped)
elo1:   LDA #$FF
        STA EDNX+1
        CLC
        LDA #0
        RTS
; ---------------- the modes (docs/languages/EDITORS.md) ----------------
; EDM, a bit each; a command turns it over
EDM_AUTO = 1                    ; the next line's number is offered
EDM_ZERO = 2                    ; numbers are shown with five digits
EDM_NUMS = 4                    ; SAVE writes them, LOAD takes them
EDM:    .byte @EDMODE@
EDNX:   .word $FFFF             ; the number to offer; $FFxx: none
; ednxt: EDNX = the line after LNUM (A its high byte)
ednxt:  CLC
        LDA LNUM
        ADC #10
        STA EDNX
        LDA LNUM+1
        ADC #0
        RTS
; edoffr: the number at the cursor, if no such line is there and the row
; does not begin with one
edoffr: LDA EDM
        LSR
        BCC eof9
        LDX EDNX+1
        INX
        BEQ eof9
        SEC
        JSR PLOT
        TXA
        JSR edrow
        BCS eof9
        LDA EDNX
        STA LNUM
        LDA EDNX+1
        STA LNUM+1
        JSR findline
        BCS eof9
        LDA EDNX
        LDX EDNX+1
        JSR prnum
        LDA #32
        JMP CHROUT
eof9:   RTS
; prnum: A/X, as rt_pru, with zeros before it or not
prnum:  STA M0
        STX M1
        LDA EDM
        AND #EDM_ZERO
        JMP rt_prz
;@PART 2
; AUTO [first number]; ZEROS; NUMBERS
c_auto: LDA TOK
        CMP #T_NUM
        BEQ cau2
        LDA #EDM_AUTO
        JSR edtog
        LDA EDM
        LSR
        BCC cau9
        JSR ed_end              ; from the last line on
        LDA #0
        STA LNUM
        STA LNUM+1
        JSR ed_prev
        BCS cau1
        LDY #1
        LDA (Z1),Y
        STA LNUM
        INY
        LDA (Z1),Y
        STA LNUM+1
cau1:   JSR ednxt
        JMP cau3
cau2:   LDA EDM
        ORA #EDM_AUTO
        STA EDM
        LDA TOKV
        STA EDNX
        LDA TOKV+1
cau3:   STA EDNX+1
cau9:   CLC
        LDA #0
        RTS
c_zero: LDA #EDM_ZERO
;@IFNOT CBASIC*
        .byte $2C               ; (BIT abs: the LDA skipped)
c_nums: LDA #EDM_NUMS
;@FI
        JSR edtog
        JMP cmdok
edtog:  PHA
        EOR EDM
        STA EDM
        JSR rt_prs
        .byte "O",0
        PLA
        AND EDM
        BEQ etg1
        JSR rt_prs
        .byte "N",13,0
        RTS
etg1:   JSR rt_prs
        .byte "FF",13,0
        RTS
;@ENDPART
; ednum: LNUM = the number at TP, seven digits at most, TP behind it; C set:
; over 65535
ednum:  LDY #0
        STY LNUM
        STY LNUM+1
enu1:   LDA (TP),Y
        SEC
        SBC #'0'
        CMP #10
        BCS enu8
        LDX LNUM+1
        CPX #$1A                ; (6656 * 10)
        BCS enu9
        JSR edmul
        BCS enu9
        INY
        CPY #7
        BCC enu1
enu8:   TYA
        CLC
        ADC TP
        STA TP
        BCC enu9
        INC TP+1
        CLC
enu9:   RTS
; edmul: LNUM * 10 + the digit A; C set: more than 65535
edmul:  PHA
        LDA LNUM
        LDX LNUM+1
        ASL LNUM
        ROL LNUM+1
        ASL LNUM
        ROL LNUM+1
        CLC
        ADC LNUM
        STA LNUM
        TXA
        ADC LNUM+1
        STA LNUM+1
        ASL LNUM
        ROL LNUM+1
        PLA
        BCS emu9
        ADC LNUM
        STA LNUM
        BCC emu9
        INC LNUM+1
        BEQ emu9                ; (C set)
        CLC
emu9:   RTS
;@ELSE
elok:   CLC
        LDA #0
        RTS
;@FI

;@IF SNOBOL128
findline: JSR srcin
        LDA #<SRC
;@ELSE
findline: LDA #<SRC
;@FI
        STA Z1
        LDA #>SRC
        STA Z1+1
fn1:    LDY #0
        LDA (Z1),Y
        BEQ fn9
        LDY #2
        LDA (Z1),Y
        CMP LNUM+1
        BCC fn2
        BNE fn9
        DEY
        LDA (Z1),Y
        CMP LNUM
        BCC fn2
        BNE fn9
        SEC
        RTS
fn2:    LDY #0
        CLC
        LDA Z1
        ADC (Z1),Y
        STA Z1
        BCC fn1
        INC Z1+1
        JMP fn1
fn9:    CLC
        RTS

;@IF SNOBOL128
srcend: JSR srcin
        LDA #<SRC
;@ELSE
srcend: LDA #<SRC
;@FI
        STA Z2
        LDA #>SRC
        STA Z2+1
se1:    LDY #0
        LDA (Z2),Y
        BEQ se9
        CLC
        ADC Z2
        STA Z2
        BCC se1
        INC Z2+1
        JMP se1
se9:    RTS

deline: JSR srcend
        CLC
        LDA Z1
        ADC MVN
        STA MS
        LDA Z1+1
        ADC #0
        STA MS+1
        LDA Z1
        STA MD
        LDA Z1+1
        STA MD+1
        SEC
        LDA Z2
        SBC MS
        STA MC
        LDA Z2+1
        SBC MS+1
        STA MC+1
        INC MC
        BNE movf
        INC MC+1
movf:   LDY #0
mf1:    LDA MC
        ORA MC+1
        BEQ mf9
        LDA (MS),Y
        STA (MD),Y
        INC MS
        BNE mf2
        INC MS+1
mf2:    INC MD
        BNE mf3
        INC MD+1
mf3:    LDA MC
        BNE mf4
        DEC MC+1
mf4:    DEC MC
        JMP mf1
mf9:    RTS

insgap: JSR srcend
        SEC
        LDA Z2
        SBC Z1
        STA MC
        LDA Z2+1
        SBC Z1+1
        STA MC+1
        INC MC
        BNE ig1
        INC MC+1
ig1:    LDA Z2
        STA MS
        LDA Z2+1
        STA MS+1
        CLC
        LDA Z2
        ADC MVN
        STA MD
        LDA Z2+1
        ADC #0
        STA MD+1
        LDY #0
mb1:    LDA MC
        ORA MC+1
        BEQ mb9
        LDA (MS),Y
        STA (MD),Y
        LDA MS
        BNE mb2
        DEC MS+1
mb2:    DEC MS
        LDA MD
        BNE mb3
        DEC MD+1
mb3:    DEC MD
        LDA MC
        BNE mb4
        DEC MC+1
mb4:    DEC MC
        JMP mb1
mb9:    RTS

; ---------------- commands ----------------
;@IF SNOBOL* PROLOG
c_new:  LDA #1
        STA STALE
        LDA #0
;@ELIF MASM64 MASM128
c_new:  JSR symclr
        LDA #0
;@ELSE
c_new:  LDA #0
;@FI
        STA SRC
        STA CHGD
        STA CURLEN              ; NEW forgets the file's name,
;@IF FORTRAN* COBOL* MASM64 MASM128
        STA NMF
        STA NMF+17
;@FI
        LDA TOK                 ; NEW "NAME" names the new one
        BEQ cnw1
        JSR takename
        LDA FNLEN
        BEQ cnw1
        JSR addext
        JSR setcur
cnw1:   JSR pfree
        JMP cmdok

; BASIC's ROM out, the RAM under it ours (KERNAL and I/O stay in; nothing
; here calls BASIC). sys_quit puts R6510 back; so does RUN/STOP + RESTORE
; (the KERNAL's NMI calls IOINIT before it goes to BASIC).
basout:
.ifndef C128                    ; (C128: sys_init chose the MMU's configuration)
        LDA R6510
        AND #$FE
        STA R6510
.endif
        RTS

; the bytes free, as BASIC shows them: FREETOP-1 less the source's end
pfree:  JSR rt_prs
        .byte " ",0
        JSR srcend
        CLC                     ; the borrow takes the source's last 0 off
        LDA #<FREETOP
        SBC Z2
        PHA
        LDA #>FREETOP
        SBC Z2+1
        TAX
        PLA
        JSR rt_pru
        JSR rt_prs
;@IF SNOBOL* MASM64 MASM128 PROLOG
        .byte " BYTES FREE",13,0
;@ELIF COBOL
        .byte " BYTES FREE",0
        JSR rxroom
        LDA #13
        JSR CHROUT
;@ELIF COBOL128
        .byte " BYTES FREE, ",0
        LDA #<DATAEND-SRC
        LDX #>DATAEND-SRC
        JSR rt_pru
        JSR rt_prs
        .byte " TO RUN",13,0
;@ELSE
        .byte " SOURCE, ",0     ; FORTRAN: the compiled program's room too
        LDA #<CODEFREE
        LDX #>CODEFREE
        JSR rt_pru
        JSR rt_prs
        .byte " CODE BYTES FREE",13,0
;@FI
        RTS

c_list: LDA #0
        STA LISTLO
        STA LISTLO+1
        LDA #$FF
        STA LISTHI
        STA LISTHI+1
        LDA TOK
;@IF SNOBOL* PROLOG
        CMP #'A'                ; LIST NAME: from its place on
        BCC ll0
;@ELIF APL ALJABR64 XBASE* FORTH
        JMP ll0
;@ELSE
        CMP #T_ID               ; LIST NAME: from its place on
        BNE ll0
;@FI
        JSR c_lname
        JMP ll3
ll0:    CMP #T_NUM
        BNE ll1
        LDA TOKV
        STA LISTLO
        STA LISTHI
        LDA TOKV+1
        STA LISTLO+1
        STA LISTHI+1
        JSR next
        LDA TOK
        CMP #@MINUS@
        BNE ll3
        LDA #$FF
        STA LISTHI
        STA LISTHI+1
ll1:    LDA TOK
        CMP #@MINUS@
        BNE ll3
        JSR next
        LDA TOK
        CMP #T_NUM
        BNE ll3
        LDA TOKV
        STA LISTHI
        LDA TOKV+1
        STA LISTHI+1
        JSR next
ll3:    LDA #<SRC
        STA Z1
        LDA #>SRC
        STA Z1+1
ll4:    LDY #0
        LDA (Z1),Y
        BEQ llend
        LDY #1
        LDA (Z1),Y
        STA LNUM
        INY
        LDA (Z1),Y
        STA LNUM+1
        LDA LNUM
        CMP LISTLO
        LDA LNUM+1
        SBC LISTLO+1
        BCC llnext
        LDA LISTHI
        CMP LNUM
        LDA LISTHI+1
        SBC LNUM+1
        BCC llend
        JSR prline
        LDA #13
        JSR CHROUT
        JSR more
        BEQ llend
llnext: LDY #0
        CLC
        LDA Z1
        ADC (Z1),Y
        STA Z1
        BCC ll4
        INC Z1+1
        JMP ll4
llend:  JMP cmdok
;@IFNOT APL ALJABR64 XBASE* FORTH
;@PART 1
; ---------------- names: NAMES, LIST NAME, CTRL + G ----------------
; (docs/languages/EDITORS.md, Going to a name) No table is kept: the lines are
; asked, each time. What a name is, is the language's business, nmtest in
; its names.asm: C set: the line at Z1 defines the name that begins at NMA in
; IBUF (a 0 there: any name)
; NAMES [X]: the lines that define one
c_names: JSR nmset
nma1:   JSR nmtest
        BCC nma2
        JSR prline
        LDA #13
        JSR CHROUT
        JSR more                ; RUN/STOP, SPC
        BEQ nma9
nma2:   JSR nmnext
        BNE nma1
nma9:   JMP cmdok
; LIST NAME: LISTLO = the first line with that name
c_lname: JSR nmset
        JSR nmfind
        BCS nmf2
        JSR cerr
        .byte "NO SUCH NAME",0
nmf2:   LDY #1
        LDA (Z1),Y
        STA LISTLO
        INY
        LDA (Z1),Y
        STA LISTLO+1
        RTS
; CTRL + G: to the name under the cursor; on its own line, or on none: back
; to where it was asked
c_go:
;@IF FORTRAN* COBOL* MASM64 MASM128
        LDA GOST                ; (a file it wanted is here)
        BEQ ngo0
        JMP ngk0
ngo0:
;@FI
        SEC
        JSR PLOT
        STX NGR
        STY NGC
        LDA #$FF                ; the line the cursor is in
        STA NGL+1
ngo1:   JSR edcont              ; (its first row)
        BCC ngo2
        DEX
        BPL ngo1
        INX
ngo2:   STX NGF
        TXA
        JSR edrow
        BCC ngo3
        LDA LNUM
        STA NGL
        LDA LNUM+1
        STA NGL+1
ngo3:   LDA NGR
        LDY #0
        JSR rt_scrad
        LDY NGC                 ; the word's start
        JSR ngch
        BCC ngback
ngo4:   DEY
        BMI ngo5
        JSR ngch
        BCS ngo4
ngo5:   INY
        BNE ngo6                ; (the line's number: none)
        LDA NGR
        CMP NGF
        BNE ngo6
        BIT NGL+1
        BPL ngback
ngo6:   LDX #0                  ; the word to IBUF
ngo7:   JSR ngch
        BCC ngo8
        STA IBUF,X
        INY
        INX
        CPX #40
        BCC ngo7
ngo8:   LDA #0
        STA IBUF,X
        STA NMA
;@IF CBASIC*
        LDA IBUF                ; a number: that line
        CMP #'9'+1
        BCS ngo9
        LDA #<IBUF
        STA TP
        LDA #>IBUF
        STA TP+1
        JSR ednum
        JSR findline
        BCS ngo10
        RTS
ngo9:
;@FI
        JSR nmfirst
        JSR nmfind
;@IF FORTRAN* COBOL* MASM64 MASM128
        BCC ngfar
;@ELSE
        BCC ngx
;@FI
ngo10:  LDY #1                  ; its own line: back
        LDA (Z1),Y
        CMP NGL
        BNE ngo11
        INY
        LDA (Z1),Y
        CMP NGL+1
        BEQ ngback
ngo11:
;@IF FORTRAN* COBOL* MASM64 MASM128
        LDA #0                  ; (in this file)
        STA NMF+17
;@FI
        JSR ngsav
ngshow: LDA #0                  ; a page from there, the cursor on it
        STA LISTLO+1            ; (EPK: edpage.inc's)
;@IF FORTRAN* COBOL* MASM64 MASM128
        JSR epg2
        CLC
        RTS
;@ELSE
        JMP epg2
;@FI
ngsav:  LDA NGL
        STA NGB
        LDA NGL+1
        STA NGB+1
        RTS
ngback: LDX NGB+1
        INX
        BEQ ngx
;@IF FORTRAN* COBOL* MASM64 MASM128
        LDA NMF+17              ; asked in another file: that one first
        BEQ ngbk
        LDX #17
        JSR isfile
        BEQ ngbk
        LDA #$80
        STA GOST
        SEC
        RTS
ngbk0:  LDX NGB+1               ; (it was asked on no line: the first)
        INX
        BNE ngbk
        JSR nmfirst
        JMP ngshow
ngbk:
;@FI
        LDA NGB
        STA LNUM
        LDA NGB+1
        STA LNUM+1
        LDA #$FF
        STA NGB+1
        JSR findline
        BCS ngshow
;@IF FORTRAN* COBOL* MASM64 MASM128
ngx:    CLC
        RTS
; not in this file: the word, then the names of the files to look in, to
; STRBUF, a 0 behind each and another behind all
ngfar:  LDX #$FF
ngf1:   INX
        LDA IBUF,X
        STA STRBUF,X
        BNE ngf1
        INX
        STX NGI
        LDA NMF
        BEQ ngf3
        LDX #0
        JSR isfile
        BEQ ngf3
        LDX NGI                 ; a part: the main file, its names later
        LDY #0
ngf2:   LDA NMF+1,Y
        STA STRBUF,X
        INX
        INY
        CPY NMF
        BCC ngf2
        JSR ngi9
        BEQ ngf4
ngf3:   LDX NGI                 ; the main file: does it name any?
        JSR nginc
        LDX NGI
        LDA STRBUF,X
        BEQ ngx
ngf4:   JSR ngsav
        SEC
        RTS
; a file is here: look again
ngk0:   BMI ngbk0
        LDX #$FF
ngk1:   INX
        LDA STRBUF,X
        STA IBUF,X
        BNE ngk1
        STA NMA
        INX
        STX NGI
        JSR nmfirst
        JSR nmfind
        BCC ngk2
        JMP ngshow
ngk2:   LDA GOST                ; the next file: the list's first,
        LSR
        BNE ngk3
        LDA NGI
        STA GOST
ngk3:   LDX #0
        JSR isfile
        BNE ngk4
        LDX GOST                ; (the main file is here: the names in it)
        JSR nginc
ngk4:   LDX GOST
        LDY #0
ngk5:   LDA STRBUF,X
        BEQ ngk6
        CPY #16
        BCS ngk5a
        STA FNAME,Y
        INY
ngk5a:  INX
        BNE ngk5
ngk6:   INX
        STX GOST
        STY FNLEN
        TYA
        BEQ ngk8                ; none left: back to where it was asked
ngk7:   LDA FNAME-1,Y           ; (not the one it was asked in)
        CMP NMF+17,Y
        BNE ngk9
        DEY
        BNE ngk7
        LDY FNLEN
        CPY NMF+17
        BEQ ngk4
        LDA NMF+18,Y
        CMP #'.'
        BEQ ngk4
ngk9:   SEC
        RTS
ngk8:   LDA #$80
        STA GOST
        SEC
        RTS
; the names the text's lines give, to STRBUF,X on
nginc:  STX NGX2
        JSR nmfirst
ngi1:   LDY #0
        LDA (Z1),Y
        BEQ ngi8
        LDY #3                  ; the word,
        JSR nmblk
        LDX #0
ngi2:   LDA nminw,X
        BEQ ngi3
        CMP (Z1),Y
        BNE ngi7
        INX
        INY
        BNE ngi2
ngi3:   JSR nmblk               ; the name, in quotes or not
        LDX NGX2
        CPX #60
        BCS ngi8
        CMP #34
        BEQ ngi4
        CMP #39
        BNE ngi5
ngi4:   INY
ngi5:   LDA (Z1),Y
        BEQ ngi6
        CMP #34
        BEQ ngi6
        CMP #39
        BEQ ngi6
        CMP #32
        BEQ ngi6
;@IF COBOL*
        CMP #'.'                ; the period at the end
        BNE ngi5a
        INY
        LDA (Z1),Y
        DEY
        CMP #33
        BCC ngi6
        LDA #'.'
ngi5a:
;@FI
        STA STRBUF,X
        INX
        CPX #78
        BCC ngi4
ngi6:   LDA #0
        STA STRBUF,X
        INX
        STX NGX2
ngi7:   JSR nmnext
        JMP ngi1
ngi8:   LDX NGX2
ngi9:   LDA #0
        STA STRBUF,X
        STA STRBUF+1,X
        RTS
;@ELSE
ngx:    RTS
;@FI
; ngch: A = the character Y on in the cursor's row, as PETSCII; C set: a
; name's
ngch:
.ifdef C128
        STX NGX                 ; (80 columns: the VDC's reading takes X)
        JSR edld
        LDX NGX
.else
        LDA (PTR),Y
.endif
        AND #$7F
        CMP #32
        BCC ngc1
        CMP #64
        BCC nmch
        CMP #96
        BCS ngc1
        ORA #$80                ; (64-95: $C0-$DF)
        BNE nmch
ngc1:   CLC
        ADC #64
; nmch: C set: A is a name's character
nmch:   CMP #'0'
        BCC ngc5
        CMP #'9'+1
        BCC ngc8
nmlet:  CMP #'A'                ; nmlet: a letter
        BCC ngc5
        CMP #$5B
        BCC ngc8
        CMP #$C1
        BCC ngc5
        CMP #$DB
        BCC ngc8
ngc5:
@NAMECH@
        CLC
        RTS
ngc8:   SEC
        RTS
; Z1 = the source; NMA = where in IBUF the name asked for begins (at the 0: any)
nmset:  LDY #$FF
ngs1:   INY                     ; blanks,
        LDA IBUF,Y
        CMP #32
        BEQ ngs1
ngs2:   LDA IBUF,Y              ; the command,
        JSR nmlet
        BCC ngs3
        INY
        BNE ngs2
ngs3:   LDA IBUF,Y              ; blanks
        CMP #32
        BNE ngs4
        INY
        BNE ngs3
ngs4:   STY NMA
nmfirst: LDA #<SRC
        STA Z1
        LDA #>SRC
        STA Z1+1
        RTS
; the first line from Z1 on that defines it (C set)
nmfind: JSR nmtest
        BCS ngn2
        JSR nmnext
        BNE nmfind
        CLC
ngn2:   RTS
; the next line; Z set: the end
nmnext: LDY #0
        CLC
        LDA Z1
        ADC (Z1),Y
        STA Z1
        BCC ngn1
        INC Z1+1
ngn1:   LDA (Z1),Y
        RTS
;@IFNOT CBASIC*
; nmcmp: C set: the name at Y is the one asked for (none: any); Y kept
nmcmp:  STY NMN
        LDX NMA
        LDA IBUF,X
        BEQ nmq8
nmq1:   LDA IBUF,X
        JSR nmch
        BCC nmq2                ; (the asked one's end: this one's too?)
        EOR (Z1),Y
        AND #$7F                ; (capitals of either kind)
        BNE nmq7
        INX
        INY
        BNE nmq1
nmq2:   LDA (Z1),Y
        JSR nmch
        BCC nmq8
nmq7:   CLC
        .byte $24               ; (BIT: over the SEC)
nmq8:   SEC
        LDY NMN
        RTS
; nmblk: Y past blanks; A the character there
nmblk:  LDA (Z1),Y
        CMP #32
        BNE nmb9
        INY
        BNE nmblk
nmb9:   RTS
; nmskip: Y past the name there
nmskip: LDA (Z1),Y
        JSR nmch
        BCC nmb9
        INY
        BNE nmskip
;@FI
@NAMETEST@
NGVARS:                         ; (FORTRAN's sum goes to here)
;@IFNOT CBASIC*
NMN:    .byte 0
NMY:    .byte 0                 ; (nmtest's)
;@FI
NMA:    .byte 0                 ; the name in IBUF
NGR:    .byte 0                 ; the cursor's row, column; its line's first row
NGC:    .byte 0
NGF:    .byte 0
NGL:    .word 0                 ; that line's number
;@IF FORTRAN* COBOL* MASM64 MASM128
NGI:    .byte 0                 ; where the files' names begin
NGX2:   .byte 0                 ; (nginc's)
;@FI
.ifdef C128
NGX:    .byte 0
.endif
;@ENDPART
NGB:    .word $FFFF             ; where CTRL + G was asked last; $FFxx: nowhere
;@IF FORTRAN* COBOL* MASM64 MASM128
; ---------------- a program in several files (docs/languages/EDITORS.md) ----------------
; (to the next dashes: FORTRAN's build puts it where BASIC's ROM would be)
; The main file names the others (INCLUDE, COPY, .INCLUDE). NMF: its name's
; length and name, 0: the text here is it; NMF+17: the file CTRL + G was asked
; in, 0: this one. All on the drive the text came from.
NMF:    .res 34
GOST:   .byte 0                 ; 0 asked; $80 back; else the next name's place in STRBUF
; CTRL + G: part 1 looks through the text. C set from there: a file is wanted
; first (GOST says which), then it looks again. C set from here: an error, told
gogo:   LDA #0
        STA GOST
gog1:   TSX                     ; (an error while loading comes back from here)
        STX CSP
        JSR c_go
        BCC gog9
        LDA GOST
        BMI gog3
        BNE gog4
        LDA #147                ; begins: the text goes, so it is saved first
        JSR CHROUT
        JSR saveq
        INC GOST
        LDX #17
        JSR setf
        LDA NMF
        BNE gog1
        TAX                     ; (the text here is the main file)
        JSR setf
        JMP gog1
gog3:   LDA #147
        JSR CHROUT
        JSR saveq
        TSX
        STX CSP
        LDX #17
        JSR getf
        JMP gog5
gog4:   JSR loadf
gog5:   BCS gog9
        LDA CURLEN              ; (stopped: no more)
        BNE gog1
        SEC
gog9:   RTS
; saveq: back only if nothing would be lost
saveq:  LDA CHGD
        BEQ svq9
        JSR qlask
        CMP #'N'
        BNE svq9
        JMP qlstop
svq9:   RTS
; setf: NMF,X = the file here
setf:   LDY #0
        LDA CURLEN
stf1:   STA NMF,X
        LDA CURNM,Y
        INX
        INY
        CPY #17
        BCC stf1
        RTS
; isfile: Z set: NMF,X is the file here
isfile: LDY #0
        LDA CURLEN
isf1:   CMP NMF,X
        BNE isf9
        CPY CURLEN
        BEQ isf9
        LDA CURNM,Y
        INX
        INY
        BNE isf1
isf9:   RTS
; getf: the file NMF,X into the editor; loadf: the one in FNAME. C set: an error
getf:   LDY #0
        LDA NMF,X
        STA FNLEN
gtf1:   INX
        LDA NMF,X
        STA FNAME,Y
        INY
        CPY #16
        BCC gtf1
loadf:  LDA DEV
        PHA
        LDA CURDEV
        STA DEV
        JSR lnamed
        PLA
        STA DEV
        LDA #0                  ; (C as it is)
        RTS
; tomain: RUN, MAKE: another file of the program is here: the main one in, and
; the command again from its start
tomain: LDA NMF
        BEQ tom9
        LDX #0
        JSR isfile
        BEQ tom9
        JSR saveq
        JSR tomx                ; (the line typed: LOAD needs its place)
        TSX
        INX
        INX
        STX CSP
        LDX #0
        JSR getf
        JSR tomx
        PLA
        PLA
        LDA #<IBUF
        STA TP
        LDA #>IBUF
        STA TP+1
        JMP docmd
;@IFNOT MASM64 MASM128
; numoff: NUMBERS: the number before a part's line at IBUF+3 (a 0 behind it)
; off; X its length, before and after
numoff: LDA EDM
        AND #EDM_NUMS
        BEQ nof9
        LDY #0
nof1:   LDA IBUF+3,Y
        SEC
        SBC #'0'
        CMP #10
        BCS nof2
        INY
        CPY #7
        BCC nof1
nof2:   TYA
        BEQ nof9
        LDA IBUF+3,Y
        CMP #32
        BNE nof3
        INY
nof3:   LDX #0
nof4:   LDA IBUF+3,Y
        STA IBUF+3,X
        BEQ nof9
        INY
        INX
        BNE nof4
nof9:   RTS
;@FI
tomx:   LDX #79                 ; IBUF and STRBUF change places
tom1:   LDA IBUF,X
        LDY STRBUF,X
        STA STRBUF,X
        TYA
        STA IBUF,X
        DEX
        BPL tom1
tom9:   RTS
; ----------------
;@FI
;@FI
;@IFNOT SNOBOL* MASM64 MASM128 PROLOG

c_run:  LDA TOK                 ; RUN "NAME": a program, and back
        CMP #T_STR
        BNE crs
        JSR takename
        JMP shrun
;@IF COBOL*
crs:    JSR tomain
        JSR prep
        JSR cobrun
        JSR rt_fclall           ; its files closed (and CLRCHN)
;@ELSE
crs:
;@IF FORTRAN*
        JSR tomain
        LDA #0                  ; the parts first (obj.asm)
        JSR obgo
        BCS cr9
;@FI
        LDA CSP
        PHA
        JSR compile
        PLA
        STA CSP
        BCS cr9
;@IF FORTRAN*
        JSR oblink
;@FI
        LDA DEV
        STA FA
        JSR OBJ
        JSR rt_fclall
;@FI
        JMP cmdok
;@IFNOT COBOL*
cr9:    SEC
        RTS
;@FI
;@FI

c_drive: LDA TOK
        CMP #T_NUM
        BNE cdv9
        LDA TOKV+1
        BNE cdv9
        LDA TOKV
        CMP #8
        BCC cdv9
        CMP #31
        BCS cdv9
        STA DEV
        JSR next
        JMP cmdok
cdv9:   JMP synerr

;@IF CBASIC*
renhdr: LDA #<SRC
        STA Z1
        LDA #>SRC
        STA Z1+1
        LDA #10
        STA LNUM
        LDA #0
        STA LNUM+1
rnm1:    LDY #0
        LDA (Z1),Y
        BEQ rnm9
        INY
        LDA LNUM
        STA (Z1),Y
        INY
        LDA LNUM+1
        STA (Z1),Y
        CLC
        LDA LNUM
        ADC #10
        STA LNUM
        BCC rnm2
        INC LNUM+1
rnm2:    LDY #0
        CLC
        LDA Z1
        ADC (Z1),Y
        STA Z1
        BCC rnm1
        INC Z1+1
        JMP rnm1
rnm9:    LDA #1
        STA CHGD
        JMP cmdok
;@ELSE
;@PART 2
c_renum: LDA #<SRC
        STA Z1
        LDA #>SRC
        STA Z1+1
        LDA #10
        STA LNUM
        LDA #0
        STA LNUM+1
rnm1:    LDY #0
        LDA (Z1),Y
        BEQ rnm9
        INY
        LDA LNUM
        STA (Z1),Y
        INY
        LDA LNUM+1
        STA (Z1),Y
        CLC
        LDA LNUM
        ADC #10
        STA LNUM
        BCC rnm2
        INC LNUM+1
rnm2:    LDY #0
        CLC
        LDA Z1
        ADC (Z1),Y
        STA Z1
        BCC rnm1
        INC Z1+1
        JMP rnm1
rnm9:    LDA #1
        STA CHGD
        JMP cmdok
;@ENDPART
;@FI

; ---------------- files (docs/DEVICES.md) ----------------
takename: LDA TOK
        CMP #T_STR
        BEQ tn1
        JMP synerr
tn1:    LDX STRLEN
        CPX #17
        BCC tn2
        LDX #16
tn2:    STX FNLEN
        LDY #0
tn3:    CPY FNLEN
        BEQ tn4
        LDA STRBUF,Y
        STA FNAME,Y
        INY
        BNE tn3
tn4:    JMP next
; a name typed without a dot gets .FOR (when there is room)
addext: LDA #0
        STA EXTF
        LDY #0
ax1:    CPY FNLEN
        BEQ ax2
        LDA FNAME,Y
        CMP #'.'
        BEQ ax9
        INY
        BNE ax1
ax2:    CPY #13
        BCS ax9
        LDX #0
ax3:    LDA s_ext,X
        STA FNAME,Y
        INY
        INX
;@IF PROLOG
        CPX #3
;@ELSE
        CPX #4
;@FI
        BNE ax3
        STY FNLEN
        INC EXTF
ax9:    RTS
dropext: SEC
        LDA FNLEN
;@IF PROLOG
        SBC #3
;@ELSE
        SBC #4
;@FI
        STA FNLEN
        RTS
s_ext:  .byte @EXT@
sfxtab: .byte ",U,W"
; SETNAM with FNAME and A bytes of sfxtab from X
mkopn:  STA MKL
        STX MKX
        LDY #0
mk1:    CPY FNLEN
        BEQ mk2
        LDA FNAME,Y
        STA OPNBUF,Y
        INY
        BNE mk1
mk2:    LDX MKX
mk3:    LDA MKL
        BEQ mk4
        LDA sfxtab,X
        STA OPNBUF,Y
        INY
        INX
        DEC MKL
        JMP mk3
mk4:    TYA
.ifndef KFILES
        STA RTFCB+FC_NLEN       ; (0.80: fopen2's too)
.endif
        LDX #<OPNBUF
        LDY #>OPNBUF
        JMP SETNAM
; SETNAM "S:NAME" (scratch)
mkscr:  LDA #'S'
        STA OPNBUF
        LDA #':'
        STA OPNBUF+1
        LDY #0
ms1:    CPY FNLEN
        BEQ ms2
        LDA FNAME,Y
        STA OPNBUF+2,Y
        INY
        BNE ms1
ms2:    INY
        INY
        TYA
        LDX #<OPNBUF
        LDY #>OPNBUF
        JMP SETNAM
; the drive's error channel: DSC = its number ($FF: no drive), STBUF its text.
; While a file is open the channel stays open (open15 .. close15): a drive
; closes all its files when its command channel is closed.
open15: JSR io_slow              ; (0.19) the drives at 1 MHz (rt.asm)
        LDA C15
        BNE o15x
        LDA #0
        JSR SETNAM
        LDA #15
        LDX DEV
        LDY #15
        JSR SETLFS
        JSR OPEN
        INC C15
o15x:   RTS
close15: LDA C15
        BEQ c15x
.ifndef KFILES
        JSR io_slow             ; (0.80: LOAD and SAVE run fast between)
.endif
        LDA #15
        JSR CLOSE
        LDA #0
        STA C15
c15x:   JMP io_fast
dstat0:
.ifndef KFILES
        JSR io_slow
.endif
        LDA C15
        BEQ ds0
        JMP dsread
ds0:    LDA #0
        JSR SETNAM
dstatus: JSR io_slow             ; a command (SETNAM) and its answer
        LDA #15                 ; (1 MHz until close15 or the prompt)
        LDX DEV
        LDY #15
        JSR SETLFS
        JSR OPEN
        JSR dsread
        LDA #15
        JMP CLOSE
dsread: LDA #0                  ; there at all? The KERNAL would wait for it
        STA STATUS              ;  for ever when another drive is on the bus
        LDA DEV
        JSR LISTEN
        LDA #$6F
        JSR SECOND
        JSR UNLSN
        LDA STATUS
        BMI dsnd
        LDX #15
        JSR CHKIN
        BCS dsnd
        LDY #0
ds1:    STY DSY
        JSR CHRIN
        STA DSCH
        JSR READST
        STA DSST
        LDY DSY
        AND #$80
        BNE dsnd
        LDA DSCH
        CMP #13
        BEQ ds2
        CPY #39
        BCS ds1b
        STA STBUF,Y
        INY
ds1b:   LDA DSST
        AND #$42
        BEQ ds1
ds2:    LDA #0
        STA STBUF,Y
        JSR CLRCHN
        LDA STBUF
        SEC
        SBC #48
        ASL
        STA DSC
        ASL
        ASL
        CLC
        ADC DSC
        STA DSC
        LDA STBUF+1
        SEC
        SBC #48
        CLC
        ADC DSC
        STA DSC
        RTS
dsnd:   JSR CLRCHN
        LDA #$FF
        STA DSC
        RTS
; show the drive's answer as it gives it, and abort the command
derr:   JSR close15
.ifndef KFILES
        JSR rt_fend             ; (0.80)
.endif
        JSR CLALL
        LDA #13
        JSR CHROUT
        LDA DSC
        CMP #$FF
        BNE de1
        JSR rt_prs
        .byte "NO DRIVE",0
        LDA DEV
        LDX #0
        JSR rt_pri
        JMP de3
de1:    LDY #0
de2:    LDA STBUF,Y
        BEQ de3
        STY DSY
        JSR CHROUT
        LDY DSY
        INY
        BNE de2
de3:    LDA #13
        JSR CHROUT
        LDX CSP
        TXS
        SEC
        RTS
; open FNAME for reading as file 2: as it is, then ,U when the drive
; answers 64 (FILE TYPE MISMATCH). C clear: open.
ropen:  JSR open15
        LDA #0
        STA UTRY
ro1:    LDA UTRY
        BEQ ro2
        LDA #2
ro2:    LDX #0
        JSR mkopn
.ifdef KFILES
        LDA #2
        LDX DEV
        LDY #2
        JSR SETLFS
        JSR OPEN
.else
        JSR fopen2
.endif
        JSR dstat0
        LDA DSC
        BNE ro4
        CLC
        RTS
ro4:    LDA #2
.ifdef KFILES
        JSR CLOSE
.else
        JSR rt_fclose
.endif
        LDA DSC
        CMP #64
        BNE ro5
        LDA UTRY
        BNE ro5
        INC UTRY
        JMP ro1
ro5:    SEC
        RTS
.ifndef KFILES
; fopen2: file 2 on DEV, the name mkopn made (OPNBUF): f_open (0.80)
fopen2: LDA DEV
        STA FA
        LDA #2
        JSR rt_fcb
        LDA #<OPNBUF
        STA RTFCB+FC_NAME
        LDA #>OPNBUF
        STA RTFCB+FC_NAME+1
        LDY #FN_OPEN
        JMP rt_fdo
; ldbuf: the big buffer for LOAD and SAVE (LDBUF, LDBUFN: the build's
; free room), no stop byte (0.80)
;@IF SNOBOL* PROLOG
ldbuf:  LDA WRF
        BNE svbuf
        LDA #1
        STA STALE
        LDA #<LDBUF
;@ELIF MASM64 MASM128
ldbuf:  JSR symclr              ; (the names were there)
        LDA #<LDBUF
;@ELIF FORTH
ldbuf:  LDA DP
;@ELSE
ldbuf:  LDA #<LDBUF
;@FI
        STA RBP
;@IF FORTH
        LDA DP+1
;@ELSE
        LDA #>LDBUF
;@FI
        STA RBP+1
;@IF FORTH
        SEC
        LDA SRCV
        SBC DP
;@ELSE
        LDA #<LDBUFN
;@FI
        STA RBN
;@IF FORTH
        LDA SRCV+1
        SBC DP+1
;@ELSE
        LDA #>LDBUFN
;@FI
        STA RBN+1
        LDA #0
        STA RSTOP
        RTS
;@IFNOT FORTH

;@FI
.endif

; LOAD "NAME": a PETSCII text file, numbered 10, 20, 30 ...
c_load: JSR takename
;@IF FORTRAN* COBOL* MASM64 MASM128
        LDA #0                  ; (a program of its own: no other's part)
        STA NMF
        STA NMF+17
;@FI
lnamed: JSR rt_prs              ; (0.21; the user: "languages should display
        .byte "LOADING...",0    ;  a message when loading a program as this
        JSR pginit              ;  tends to take long"; how far: pgstep)
        JSR addext
        JSR ropen
        BCC lo_ok
        LDA EXTF
        BEQ lo_er
        LDA DSC
        CMP #62
        BNE lo_er
        JSR dropext
        JSR ropen
        BCC lo_ok
lo_er:  JMP derr
lo_ok:  JSR setcur               ; the file worked on (SAVE alone saves it)
        LDA #2                  ; (0.80) in blocks, f_read: LDBUF
        JSR rt_fin
        JSR ldbuf
        JSR rt_frst
        JSR io_fast             ; (the bus at 1 MHz inside f_read only)
        LDA #0
        STA SRC
        STA TLEN
        STA CUTN
        STA CUTF
        STA ZERN
        STA LNUM+1
        LDA #10
        STA LNUM
lo1:    JSR rt_getc
        STA LCH
        LDA RST
        STA LST
        AND #$BF
        BNE lo_ie
        LDA LCH
;@IF CBASIC*
        CMP #1
        BNE lo1a
        JMP lotok
lo1a:
        LDA LCH
;@FI
        CMP #13
        BEQ lo_eol
        CMP #0
        BNE lo2
        INC ZERN
        JMP lo_nx
lo2:    LDX TLEN
;@IF CBASIC*
        CPX #250
;@ELSE
        CPX #80
;@FI
        BCC lo3
        LDA #1
        STA CUTF
        JMP lo_nx
;@IF CBASIC*
lo3:    STA LNBUF,X
;@ELSE
lo3:    STA IBUF,X
;@FI
        INC TLEN
lo_nx:  LDA LST
        AND #$40
        BEQ lo1
        LDA TLEN
        BEQ lo_end
        JSR lstln
        JMP lo_end
lo_eol: JSR lstln
        JMP lo_nx
lo_ie:  JSR rt_fend
        LDA #2
        JSR rt_fclose
        LDA #0                  ; (half of it: not to be saved over the file)
        STA CURLEN
        LDA LST
        AND #$20
        BNE lo_st
        JSR dstat0
        JMP derr
lo_st:  JSR close15             ; RUN/STOP (0.86): NEW
        JSR rt_prs
        .byte 13,"STOPPED",13,0
        LDA #0
        STA SRC
        STA CHGD
        JSR pfree
        JMP cmdok
lo_end: JSR rt_fend
        LDA #2
        JSR rt_fclose
        JSR close15
        JSR pglines             ; LOADING... 57 LINES
        LDA #13
        JSR CHROUT
        LDA CUTN
        BEQ lo_e1
        LDX #0
        JSR nlines
        JSR rt_prs
;@IF CBASIC*
        .byte " CUT TO 250",13,0
;@ELSE
        .byte " CUT TO 80",13,0
;@FI
lo_e1:  LDA ZERN
        BEQ lo_e2
        LDX #0
        JSR rt_pri
        JSR rt_prs
        .byte " ZERO BYTES DROPPED",13,0
lo_e2:  LDA #0
        STA CHGD
        JMP cmdok
lstln:  LDA CUTF
        BEQ lsl0
        INC CUTN
        LDA #0
        STA CUTF
lsl0:   LDA TLEN
        BNE lsl1
        LDA #32
;@IF CBASIC*
        STA LNBUF
;@ELSE
        STA IBUF
;@FI
        INC TLEN
;@IF CBASIC*
lsl1:   LDA #<LNBUF
;@ELSE
lsl1:   LDA #<IBUF
;@FI
        STA TP
;@IF CBASIC*
        LDA #>LNBUF
;@ELSE
        LDA #>IBUF
;@FI
        STA TP+1
;@IF CBASIC*
        JSR lsnum
;@ELIF APL ALJABR64 XBASE* FORTH
        JSR el5
;@ELSE
        JSR lsnum
;@FI
        CLC
        LDA LNUM
        ADC #10
        STA LNUM
        BCC lsl2
        INC LNUM+1
;@IFNOT APL ALJABR64 XBASE* FORTH
;@IFNOT CBASIC*
        JMP lsl2
; lsnum: NUMBERS: the line's own number, if it has one
lsnum:  LDA EDM
        AND #EDM_NUMS
        BEQ lsn5
        LDA LNUM
        PHA
        LDA LNUM+1
        PHA
        LDY TLEN
        LDA #0
        STA IBUF,Y
        JSR ednum
        PLA
        TAX
        PLA
        BCS lsn2
        LDY TP                  ; (none: TP has not moved)
        CPY #<IBUF
        BNE lsn3
lsn2:   STA LNUM
        STX LNUM+1
lsn3:   LDY #0                  ; the space behind it, and the text's length
        LDA (TP),Y
        BEQ lsn4                ; (nothing: an empty line, one space)
        CMP #32
        BNE lsn6
        JSR inctp
        LDA (TP),Y
        BEQ lsn4
lsn6:   JMP el4
lsn4:   LDA #32
        STA (TP),Y
        INY
        TYA
        STA TLEN
lsn5:   JMP el5
;@FI
;@FI
lsl2:   LDA #0
        STA TLEN
; how far (0.86; the user: "something distinctive petscii ... that works in
; upper and lowercase. perhaps a block that gets filled in 8 steps ...
; followed by a number"): pgstep a line more: each fourth a step of the
; block and the lines so far, where the cursor is and stays. pginit: none
; yet. pglines: " 57 LINES" over it
pgstep: INC PGN
        BNE pgs1
        INC PGN+1
pgs1:   LDA PGN
        AND #3
        BNE pgs9
        SEC
        JSR PLOT                ; (X the row, Y the column)
        STX PGX
        STY PGY
        LDA #32
        JSR CHROUT
        LDA PGN
        LSR A
        LSR A
        AND #7
        TAX
        LDA #$92
        CPX #4                  ; (the fuller four: others, reversed)
        BCC pgs2
        LDA #$12
pgs2:   JSR CHROUT
        LDA pgblk,X
        JSR CHROUT
        LDA #$92
        JSR CHROUT
        JSR pgnum
        LDX PGX
        LDY PGY
        CLC
        JMP PLOT
pglines: LDA PGN
        LDX PGN+1
nlines: PHA                     ; A/X lines: "1 LINE", "57 LINES"
        TXA
        PHA
        TSX
        LDA $0102,X
        PHA
        LDA $0101,X
        TAX
        PLA
        JSR rt_pri
        JSR rt_prs
        .byte " LINE",0
        PLA
        TAX
        PLA
        CPX #0
        BNE pgs8
        CMP #1
        BEQ pgs9
pgs8:   LDA #'S'
        JMP CHROUT
pgs9:   RTS
pgnum:  LDA PGN
        LDX PGN+1
        JMP rt_pri
pginit: LDA #0
        STA PGN
        STA PGN+1
        RTS
pgblk:  .byte $A4,$AF,$B9,$A2,$B8,$B7,$A3,$20

; (0.17) the file worked on: CURNM (CURLEN, 0: none) on drive CURDEV, set by
; LOAD (and a file from the shell), SAVE and NEW "NAME"; NEW clears it
setcur: LDA DEV
        STA CURDEV
        LDX FNLEN
        STX CURLEN
        BEQ scu9
scu1:   LDA FNAME-1,X
        STA CURNM-1,X
        DEX
        BNE scu1
scu9:   RTS
; SAVE "NAME": the text without line numbers, a USR file (scratched first);
; SAVE alone (or SAVE ""): the file worked on, on its drive
c_save: LDA DEV
        STA SVDEV
        LDA TOK
        BEQ csv0
        JSR takename
        LDA FNLEN
        BNE csv1
csv0:   LDX CURLEN
        BNE csv3
        JSR cerr
        .byte "NO NAME",0
csv3:   STX FNLEN
csv4:   LDA CURNM-1,X
        STA FNAME-1,X
        DEX
        BNE csv4
        LDA CURDEV
        STA DEV
        JSR rt_prs
        .byte "SAVING ",34,0
csv5:   LDA FNAME,X
        STX LLY
        JSR CHROUT
        LDX LLY
        INX
        CPX FNLEN
        BNE csv5
        JSR rt_prs
        .byte 34," ON",0
        LDA DEV
        LDX #0
        JSR rt_pri
        LDA #13
        JSR CHROUT
        JMP csv2
csv1:   JSR addext
csv2:   JSR mkscr
        JSR dstatus
        LDA DSC
        CMP #20
        BCC sv1
        JMP derr
sv1:    JSR open15
        LDA #4
        LDX #0
        JSR mkopn
        JSR fopen2
        JSR dstat0
        LDA DSC
        BEQ sv2
        LDA #2
        JSR rt_fclose
        JMP derr
sv2:    LDA #2                  ; (0.80) collected in LDBUF, f_write
        JSR rt_fout
        JSR ldbuf
        JSR rt_fwst
        JSR io_fast
        LDA #<SRC
        STA Z1
        LDA #>SRC
        STA Z1+1
sv3:    LDY #0
        LDA (Z1),Y
        BEQ sv6
;@IF CBASIC*
        JSR svnum
;@ELIF APL ALJABR64 XBASE* FORTH
;@ELSE
        LDA EDM
        AND #EDM_NUMS
        BEQ sv3a
        JSR svnum
sv3a:
;@FI
        LDY #3
        LDA (Z1),Y
        CMP #32
        BNE sv4
        INY
        LDA (Z1),Y
        BEQ sv5
        LDY #3
sv4:    LDA (Z1),Y
        BEQ sv5
        STY LLY
        JSR CHROUT
        LDY LLY
        INY
        BNE sv4
sv5:    LDA #13
        JSR CHROUT
        LDY #0
        CLC
        LDA Z1
        ADC (Z1),Y
        STA Z1
        BCC sv3
        INC Z1+1
        JMP sv3
sv6:    JSR rt_fend
        LDA #2
        JSR rt_fclose
        JSR dstat0
        JSR close15
        LDA DSC
        CMP #20
        BCC sv7
        JMP derr
sv7:    JSR setcur
;@IF FORTRAN*
        JSR obsave              ; its .OBJ goes (obj.asm)
;@FI
        LDA #0
        STA CHGD
        LDA SVDEV               ; the drive as it was (SAVE alone)
        STA DEV
        JMP cmdok

;@IFNOT APL ALJABR64 XBASE* FORTH
;@IFNOT CBASIC*
; svnum: NUMBERS: the line Z1's number and a space
svnum:
;@IF COBOL*
        LDA #'0'                ; (standard COBOL: six digits, then column 7)
        JSR CHROUT
;@FI
        LDY #2
        LDA (Z1),Y
        TAX
        DEY
        LDA (Z1),Y
;@IF COBOL*
        STA M0
        STX M1
        LDA #1
        JSR rt_prz
        LDY #3                  ; (a remark's * goes there itself)
        LDA (Z1),Y
        CMP #'*'
        BEQ svn9
;@ELSE
        JSR prnum
;@FI
        LDA #32
        JSR CHROUT
svn9:   RTS
;@FI
;@FI

; nmleave: RUN/STOP + RESTORE at the prompt: out, as EXIT, but a program
; changed since it was loaded or saved can be saved first (0.86, the user:
; "ask to save first", "instead of just quitting and losing it"; EXIT
; itself does not ask). RUN/STOP: back to the prompt
nmleave: LDX qu_sp
        TXS
;@IF SNOBOL* PROLOG
        JSR nmfix
;@FI
        LDA #0                  ; (the cursor went with the screen)
        STA BLNON
;@IF APL
        LDA WSCH
;@ELSE
        LDA CHGD
;@FI
        BNE ql0
qlq:    JMP shquit
;@IF APL
ql0:    JSR basout
        JSR fontinit
        JSR rt_prs
;@ELSE
ql0:
;@IF FORTRAN* COBOL* MASM64 MASM128
        JSR qlask
        JMP shquit
qlask:
;@FI
        JSR rt_prs
;@FI
        .byte "NOT SAVED. SAVE IT FIRST? Y/N ",0
ql1:    JSR qlkey
        CMP #'N'
;@IF FORTRAN* COBOL* MASM64 MASM128
        BEQ qla9
;@ELSE
        BEQ qlq
;@FI
        CMP #3
        BEQ qlstop
        CMP #'Y'
        BNE ql1
        JSR CHROUT
        LDA #13
        JSR CHROUT
        LDA #$80                ; (RUN/STOP + RESTORE now: the prompt)
        STA NMIRUN
        JSR qlsv
;@IF APL
        LDA WSCH                ; (an error, or not saved after all: the prompt)
;@ELSE
        LDA CHGD                ; (an error, or not saved after all: the prompt)
;@FI
;@IF FORTRAN* COBOL* MASM64 MASM128
        BNE qlback
qla9:   RTS
;@ELSE
        BEQ qlq
;@FI
qlback: JMP nmrepl
qlstop: LDA #13
        JSR CHROUT
        JMP nmrepl
qlsv:   TSX                     ; (an error comes back from here, C set)
        STX CSP
;@IF APL
        LDX WSNL
;@ELSE
        LDA DEV
        STA SVDEV
        LDX CURLEN
;@FI
        BEQ qln
;@IF APL
        LDX #0
        STX FNLEN
        JMP c_save
;@ELSE
        JMP csv3
;@FI
qln:    JSR rt_prs              ; no name yet
        .byte "NAME: ",0
        LDA #0
        STA FNLEN
qln1:   JSR qlkey
        LDX FNLEN
        CMP #13
        BEQ qln4
        CMP #3
        BEQ qlstop
        CMP #20
        BNE qln2
        CPX #0
        BEQ qln1
        DEC FNLEN
        JMP qln3
qln2:   CMP #32
        BCC qln1
        CMP #34
        BEQ qln1
        CMP #$5B
        BCS qln1
        CPX #16
        BCS qln1
        STA FNAME,X
        INC FNLEN
qln3:   JSR CHROUT
        JMP qln1
qln4:   JSR CHROUT
        CPX #0
        BEQ qlback
;@IF FORTH
        JMP svnamed
;@ELIF APL
        JMP c_save
;@ELSE
        JMP csv1
;@FI
; qlkey: a key, the cursor blinking until it comes
qlkey:  LDA #0
        STA BLNSW
qlk1:   JSR GETIN
        CMP #0
        BEQ qlk1
        PHA
        JSR curoff
        PLA
        RTS
; (nmleave's end: APL takes it from here too)
;@IFNOT SNOBOL* MASM64 MASM128 PROLOG

; MAKE "NAME": compile, then save PRGSTART ($0801, C128 $1C01) up to the code's end as a program
; that runs by itself (its own header, entry rt_main)
c_make:
;@IF FORTRAN* COBOL*
        JSR tomain
;@FI
        JSR takename
;@IF COBOL*
        JSR prep                ; RUN's first two steps: the program checked
        JSR cpmake              ; (0.22) the source back from bank 1 or the REU;
                                ;  the parts COPY names behind it (cpy.inc)
;@ELSE
;@IF FORTRAN*
        LDA #1                  ; the parts first (obj.asm)
        JSR obgo
        BCS cm2
;@FI
        LDA CSP
        PHA
        JSR compile
        PLA
        STA CSP
        BCC cm3
cm2:    SEC
        RTS
;@FI
cm3:
;@IF FORTRAN*
        JSR oblink
;@FI
        JSR mkscr
        JSR dstatus
        LDA DSC
        CMP #20
        BCC cm4
        JMP derr
cm4:
.ifdef FREAL
        LDA #32                 ; (REAL's routines go to $C000: #TE)
        LDX RUSED
        BEQ cm4e
        LDA #'E'
cm4e:   STA proghdr+PHE1
        STA proghdr+PHE2
.endif
        JSR hswap
        LDA #<rt_main
        STA entry+1
        LDA #>rt_main
        STA entry+2
.ifdef FREAL
        LDA RUSED               ; (the REAL routines go with it)
        BEQ cm4a
        JSR rmake
        LDA MKENT
        STA entry+1
        LDA MKENT+1
        STA entry+2
cm4a:
.endif
        LDA #0
        LDX #0
        JSR mkopn
        LDA #1
        LDX DEV
        LDY #0
        JSR SETLFS
        LDA #<PRGSTART
        STA MS
        LDA #>PRGSTART
        STA MS+1
;@IF COBOL*
        LDA #MS                 ; (the source, its parts and pieces: cpmake)
        LDX PCTO
        LDY PCTO+1
;@ELSE
        LDA #MS
        LDX CP
        LDY CP+1
;@FI
        JSR SAVE
        JSR hswap
        LDA #<warm
        STA entry+1
        LDA #>warm
        STA entry+2
        JSR dstat0
        LDA DSC
        BEQ cm5
        JMP derr
cm5:    JMP cmdok
hswap:  LDX #0
hs1:     LDA PRGSTART,X
        LDY proghdr,X
        STA proghdr,X
        TYA
        STA PRGSTART,X
        INX
        CPX #HDRLEN
        BNE hs1
        RTS
;@FI

; DIR: the language's own files (s_ext), with the disk's name and the blocks
;@PART 2
; free; DIR *: every file (0.84; the user: "should by default show only disk
; files for that language (ext)"). EXTF 0: all
;@IF APL
c_dir:  LDX FNLEN
        DEX
        BNE dra1
        LDA FNAME
;@ELSE
c_dir:  LDY #0                  ; (the last character next took)
        LDA TP
        BNE dra0
        DEC TP+1
dra0:   DEC TP
        LDA (TP),Y
;@FI
        SEC
        SBC #'*'
;@IF APL
        .byte $2C
dra1:   LDA #1
;@FI
        STA EXTF
c_dir1: JSR open15              ; (EXTF set: FORTH's, APL's)
        LDA #1
        LDX #<dirnam
        LDY #>dirnam
        JSR SETNAM
        LDA #2
        LDX DEV
        LDY #0
        JSR SETLFS
        JSR OPEN
        JSR dstat0
        LDA DSC
        BEQ dr0
        LDA #2
        JSR CLOSE
        JMP derr
dr0:    LDX #2
        JSR CHKIN
        BCS dirx
        JSR CHRIN
        JSR CHRIN
dr1:    JSR CHRIN
        STA LNUM
        JSR CHRIN
        ORA LNUM
        BEQ dirx
        JSR READST
        CMP #0
        BNE dirx
        JSR CHRIN
        STA LNUM
        JSR CHRIN
        STA LNUM+1
        LDA #0                  ; the line into STBUF, then shown or not
        STA DSY
dr2:    JSR CHRIN
        LDY DSY
        CPY #40
        BCS dr2a
        STA STBUF,Y
        INC DSY
dr2a:   CMP #0
        BNE dr2
        STA STBUF+40
        JSR dirown
        BCC dr3
        LDA LNUM
        LDX LNUM+1
        JSR rt_pru
        LDA #32
        JSR CHROUT
        LDY #0
dr2b:   LDA STBUF,Y
        BEQ dr2c
        STY DSY
        JSR CHROUT
        LDY DSY
        INY
        BNE dr2b
dr2c:   LDA #13
        JSR CHROUT
dr3:
        JSR CLRCHN              ; more's GETIN would read the directory's channel
        JSR more
        BEQ dirx
        LDX #2
        JSR CHKIN
        JMP dr1
dirx:   JSR CLRCHN
        LDA #2
        JSR CLOSE
        JSR close15
        JMP cmdok
dirnam: .byte "$"
; dirown: carry set when the line in STBUF (DSY its length + 1) is shown:
; no name in it (blocks free), the disk's (RVS), or the name ends in s_ext
dirown: LDA EXTF
        BEQ dow8
        LDA STBUF
        CMP #18
        BEQ dow8
        LDY DSY
dow1:   DEY
        BMI dow8
        LDA STBUF,Y
        CMP #34
        BNE dow1
;@IF PROLOG
        CPY #4
;@ELSE
        CPY #5
;@FI
        BCC dow9
;@IF PROLOG
        LDX #2
;@ELSE
        LDX #3
;@FI
dow2:   DEY
        LDA STBUF,Y
        CMP s_ext,X
        BNE dow7
        DEX
        BPL dow2
dow8:   SEC
        RTS
dow7:   CLC
dow9:   RTS

;@ENDPART

; ---------------- the shell (docs/SHELL.md; 0.14) ----------------
; The language is a shell, as imon and CLI are: RUN "NAME" runs a program
; through the launcher with KEEP naming the language (SH_ID, shname, the
; drive it came from), so the program comes back to it; the source is kept
; when nothing overwrote it (shsave and shback: its sum in SHKEEP).
; shstart: KEEP looked at, first thing: SHHOW 1 back from a program it
; ran, 2 run by a shell (that one kept in k_up..., for EXIT), 3 KEEP there
; but run from BASIC, 0 no KEEP (no programs run: no launcher known)
shstart: LDA #<L_RUN-1
        STA SHLRUN
        LDA #>L_RUN-1
        STA SHLRUN+1
        LDA #<L_HOOK
        STA SHLHOOK
        LDA #>L_HOOK
        STA SHLHOOK+1
.ifndef C128
        LDA MEM_NUCLEUS         ; xdos64's nucleus: its launcher
        CMP #'X'
        BNE hss0
        LDA MEM_NUCLEUS+1
        CMP #'D'
        BNE hss0
        LDA MEM_NUCLEUS+2
        CMP #LAUNCH_V
        BNE hss0
        LDA #<MEM_NUCLEUS+2     ; (N_RUN - 1)
        STA SHLRUN
        LDA #>MEM_NUCLEUS+2
        STA SHLRUN+1
        LDA #<MEM_NUCLEUS+6     ; (N_HOOK)
        STA SHLHOOK
        LDA #>MEM_NUCLEUS+6
        STA SHLHOOK+1
hss0:
.endif
        LDA #0
        STA SHHOW
        STA SHUP
        LDA K_SIG
        CMP #'S'
        BNE hss9
        LDA K_SIG+1
        CMP #'H'
        BNE hss9
        JSR shhooked
        BNE hssnoh
        LDA K_ID                ; run by a shell (READY hooked)
        CMP #SH_ID
        BEQ hss2                 ; (by itself: k_up as it was)
        LDX #K_NAME+1           ; that shell: the one to go back to
hss1:    LDA K_SHDEV,X
        STA K_UPDEV,X
        DEX
        BPL hss1
        LDX #2                  ; and its k_id and k_state, for EXIT
hssa:    LDA K_ID,X
        STA SHKEEP+2,X
        DEX
        BPL hssa
        LDA #$80
        STA SHUP
hss2:    LDA #2
        BNE hss8
hssnoh:  LDA K_ID                ; back from our own program?
        CMP #SH_ID
        BNE hssfr
        LDA K_ERR
        CMP #$FF
        BEQ hssfr
        LDA #1
        BNE hss8
hssfr:   LDA #0                  ; from BASIC: no shell to go back to
        STA K_UPLEN
        LDA #3
hss8:    STA SHHOW
hss9:    LDA SHHOW
        RTS
; shhooked: Z set when READY is a launcher's hook
shhooked: LDA IERROR+1
        CMP #>L_HOOK
        BNE hshk1
        LDA IERROR
        CMP #<L_HOOK
        BEQ hshk9
hshk1:
.ifndef C128
        LDA IERROR+1
        CMP #>MEM_NUCLEUS+6
        BNE hshk9
        LDA IERROR
        CMP #<MEM_NUCLEUS+6
.endif
hshk9:   RTS
; sharm: READY hooked to the launcher (the vector it had kept)
sharm:  JSR shhooked
        BEQ hsha1
        LDA IERROR
        STA K_OLD
        LDA IERROR+1
        STA K_OLD+1
hsha1:   LDA SHLHOOK
        STA IERROR
        LDA SHLHOOK+1
        STA IERROR+1
        RTS
; shrun: RUN "NAME": the program FNAME (FNLEN) from drive DEV, back here
shrun:  LDA SHHOW
        CMP #1
        BEQ hsr1
        CMP #2
        BEQ hsr1
        JSR rt_prs
        .byte "?NO SHELL",13,0
        JMP cmdok
hsr1:    JSR shsave              ; the source's sum (the language's)
        LDA DEV                 ; KEEP: the program, and us to come back to
        STA K_DEV
        LDA SHSELF
        STA K_SHDEV
        LDA #SH_ID
        STA K_ID
        LDA #$FF
        STA K_ERR
        LDX #SHNLEN
        STX K_SHLEN
hsr2:    LDA shname-1,X
        STA K_SHNAME-1,X
        DEX
        BNE hsr2
hsr3:    LDA FNAME,X             ; the command line: the name alone
        STA BUF,X
        INX
        CPX FNLEN
        BNE hsr3
;@IFNOT SNOBOL*
        LDA #0
        STA BUF,X
;@FI
        STX K_LEN
        STX qu_zp+COUNT-QUIT_ZP_AT  ; (COUNT: the zero page sys_back gives back)
;@IF SNOBOL*
        JSR sharg
;@FI
        JSR sharm
        LDX qu_sp               ; the stack as the SYS had it; sys_back's
        TXS                     ; RTS goes to the launcher
        LDA SHLRUN+1
        PHA
        LDA SHLRUN
        PHA
        JMP sys_back
; shquit: EXIT, QUIT, BYE: back to the shell that started the language
; (KEEP names it again when we ran a program), else BASIC
shquit: LDA SHHOW
        CMP #1
        BNE hshq9
        LDA K_UPLEN
        BEQ hshq9
        LDX #K_NAME+1
hshq1:   LDA K_UPDEV,X
        STA K_SHDEV,X
        DEX
        BPL hshq1
        LDA #0
        STA K_UPLEN
        STA K_ID                ; (it starts afresh, unless:)
        BIT SHUP
        BPL hshq2
        LDX #2                  ; its own k_id and k_state back, as if
hshq3:   LDA SHKEEP+2,X          ; its program had just ended
        STA K_ID,X
        DEX
        BPL hshq3
        LDA #$80
        STA K_ERR
hshq2:   JSR sharm
hshq9:   JMP sys_quit
; shadd: the sum SHS1/SHS2 over PTR up to ARG (not included)
shadd:  LDY #0
hsad1:   LDA PTR
        CMP ARG
        LDA PTR+1
        SBC ARG+1
        BCS hsad9
        LDA (PTR),Y
        CLC
        ADC SHS1
        STA SHS1
        CLC
        ADC SHS2
        STA SHS2
        INC PTR
        BNE hsad1
        INC PTR+1
        BNE hsad1
hsad9:   RTS
; shtrail: SHKEEP's bytes after the sum added; A/X the sum
shtrail: LDA #<SHKEEP+2
        STA PTR
        LDA #>SHKEEP+2
        STA PTR+1
        LDA #<SHKEEP+16
        STA ARG
        LDA #>SHKEEP+16
        STA ARG+1
        JSR shadd
        LDA SHS1
        LDX SHS2
        RTS
; shend: how the program ended, when it could not be loaded
shend:  LDA K_ERR
        CMP #$F0
        BCC hshe9
        JSR rt_prs
        .byte "?NOT LOADED",13,0
hshe9:   LDA #$FF
        STA K_ERR
        RTS
; fkwait: before a line is read, until a key: a function key becomes its
; command typed (fkeys: the language's, F1-F8), as if typed
fkwait: LDA #0                  ; the cursor on while we wait
        STA BLNSW
.ifdef C128
        JSR vdccur              ; (80 columns: the VDC's)
.endif
hfw0:    LDA NDX
        BNE hfw1
.ifdef C128
        LDA KYNDX               ; a function key's text pending: which key
        BEQ hfw0
        SEI
        LDX #0
        LDA #0
hfwc:    CMP KEYIDX
        BEQ hfwk
        CLC
        ADC PKYBUF,X
        INX
        CPX #10
        BCC hfwc
hfwk:   CPX #8                  ; SHIFT + RUN/STOP's own text, or none
        BEQ hfwx                ;  found: dropped (0.80: edwait reads KEYD)
        CPX #10
        BCC hfwn
hfwx:   LDA #0
        STA KYNDX
        CLI
        JMP fkwait
hfwn:
        LDA #0
        STA KYNDX
        CLI
        TXA
        CMP #9                  ; HELP: as F7
        BNE hfwf
        LDA #6
        BNE hfwf
.else
        BEQ hfw0
.endif
hfw1:    LDA KEYD
        SEC
        SBC #$85                ; F1 F3 F5 F7 F2 F4 F6 F8: $85-$8C
        CMP #8
        BCS hfw9
        TAX
        LDA hfknum,X
hfwf:    LSR                     ; F2 F4 F6 F8 with C= held, not SHIFT: C= +
        BCC hfwg                ;  F1 F3 F5 F7, edscrl's ($89-$8C)
        PHA
        LDA SHFLAG
        AND #3
        CMP #2
        BNE hfwh
        PLA
        ORA #$88                ; (0-3: + $89 with the carry)
        ADC #0
        STA KEYD
        LDX #1
        STX NDX
        RTS
hfwh:   PLA
        SEC
hfwg:   ROL
        ASL
        TAX
        LDA fkeys,X
        STA PTR
        LDA fkeys+1,X
        STA PTR+1
        SEI
        LDY #0
hfw2:    LDA (PTR),Y
        BEQ hfw3
        STA KEYD,Y
        INY
        BNE hfw2
hfw3:    STY NDX
        CLI
        TYA
        BNE hfw9
        JMP fkwait              ; (a key with nothing: passed over)
hfw9:    RTS
hfknum:  .byte 0,2,4,6,1,3,5,7
; edwait: (0.80) the keys of a line up to RETURN, echoed as the editor's
; CHRIN echoes them (it reads the line when RETURN comes, from the cursor
; put at the start of its line). RUN/STOP: the sounds off (rt_hush; the
; user: "languages: if run/stop is pressed at the toplevel REPL silence
; the sounds."); CRSR up on the top row, down on the bottom one: edscrl
; (FORTRAN and COBOL). HOME (the user, 2026-12-31: a key "which goes
; back to input field where current input started"): the cursor back to where
; this input began, after the prompt, also when the screen has scrolled
; since; scrolled away: the bottom row. C= + HOME: the screen's top left,
; as HOME was (the user, 2027-01-01: "swap" the two). As CEDIT's
edwait:
;@IFNOT APL ALJABR64 XBASE*
        LDA EDOPN               ; C= + RETURN was it: a row opened here
        BEQ edw9
        JSR edopen
edw9:
;@FI
;@IFNOT APL ALJABR64 XBASE* FORTH
        JSR edoffr              ; AUTO: the next line's number
;@FI
        JSR inmark
edw0:   JSR fkwait
        JSR curoff
        LDA KEYD
        CMP #13
;@IF APL ALJABR64 XBASE*
        BEQ ewcr
;@ELSE
        BNE edwa
        JMP ewcr
edwa:   CMP #$8D                ; C= + RETURN (the user, 2027-01-01: "could input
        BNE edwb                ;  and open a new line below"): a RETURN, and the
        LDX SHFLAG              ;  next input on a row put in for it
        CPX #2
        BNE edwb
        EOR #$80
        STA KEYD
        STA EDOPN
        JMP ewcr
edwb:
;@FI
        JSR GETIN
        CMP #3
        BNE ew1
;@IF ALJABR64
        JMP edsh
;@ELSE
        JSR rt_hush
        JMP edw0
;@FI
;@IFNOT APL ALJABR64 XBASE* FORTH
ew1:    CMP #7                  ; CTRL + G: to where the name here is defined
        BNE ew1g
;@IF FORTRAN* COBOL* MASM64 MASM128
        JSR gogo
        BCC ew1f
        JMP nmrepl              ; (a file could not be read: READY.)
ew1f:
;@ELSE
        JSR c_go
;@FI
        JSR inmark
        JMP edw0
ew1g:   CMP #$13
;@ELSE
ew1:    CMP #$13
;@FI
        BEQ ew1a
        CMP #$93                ; HOME with SHIFT, or with C= (its table: CLR's too)
        BNE ew2
ew1a:
        LDX QTSW                ; (in quotes, inserting: a character)
        BNE ew2
        LDX INSRT
        BNE ew2
        CMP #$13
        BEQ ewhm
        LDX SHFLAG
        CPX #2
        BEQ ew1b
        JSR CHROUT              ; CLR: the input begins at the top
        JMP edwait
ew1b:   LDA #$13                ; C= + HOME: the top left
        JSR CHROUT
        JMP edw0
ewhm:   LDX INROW
        LDY INCOL
        CPX #25
        BCC ewh1
        LDX #24
        LDY #0
ewh1:   CLC
        JSR PLOT
        JMP edw0
ew2:    JSR edscrl              ; C clear: scrolled
        BCS ew2a
        JMP edw0
ew2a:
                                ; the KERNAL counts LXSP down for each row the
                                ;  screen goes up: INROW goes with it
.ifdef C128
        LDX #2                  ; (128: a row at a time; a cursor key then
        STX LXSP                ;  halves it and sets bit 7: $81, $80 after a
        JSR CHROUT              ;  scroll; 2, as a row put in above it is
        LDA LXSP
        BPL ew3                 ;  counted up: rows 0-2 only, no scroll there)
        ASL
ew3:    CMP #2
        BCS ew4
        DEC INROW
.else
        LDX #0
        STX LXSP
        JSR CHROUT
        CLC
        LDA LXSP
        ADC INROW
        STA INROW
.endif
ew4:    JMP edw0
;@IFNOT APL ALJABR64 XBASE*
; edopen: an empty row put in at the cursor's (in column 0), the rest down
edopen: LDA #0
        STA EDOPN
        SEC
        JSR PLOT
        TYA
        BNE edo9
.ifdef C128
        LDA #27                 ; (128: the editor's ESC I)
        JSR CHROUT
        LDA #'I'
        JMP CHROUT
.else
        JMP edsdx
.endif
edo9:   RTS
EDOPN:  .byte 0
;@FI
; inmark: the input begins at the cursor (C clear, as edscrl's when done)
inmark: SEC
        JSR PLOT
        STX INROW
        STY INCOL
        CLC
        RTS
INROW:  .byte 0
INCOL:  .byte 0
ewcr:   SEC
        JSR PLOT                ; X: the cursor's row
.ifdef C128
ewc1:   TXA                     ; (128) up to its line's first row (CHRIN
        BEQ ewc3                ;  reads from where it begins, on that row)
        AND #7
        TAY
        LDA #$80
ewc2:   DEY
        BMI ewc4
        LSR
        BNE ewc2
ewc4:   PHA
        TXA
        LSR
        LSR
        LSR
        TAY
        PLA
        AND BITABL,Y
        BEQ ewc3
        DEX
        BNE ewc1
ewc3:
.else
        TYA                     ; (on column 0 already: as it is)
        BEQ ewc9
ewc1:   LDA LDTB1,X             ; up to its line's first row
        BMI ewc3
        DEX
        BNE ewc1
ewc3:
.endif
        LDY #0
        CLC
        JMP PLOT
; curoff: the cursor off, the character under it back (as CHRIN does when
; a key comes; 80 columns: vdccur moves the VDC's); the C64's AUTODN on:
; a line that grows to a second row (typed, or scrolled in) pushes the rows
; below down, as CHRIN's echo does
curoff: SEI
        LDA #1
        STA BLNSW
.ifndef C128
        STA AUTODN              ; (as CHRIN's: a typed line's next row put in)
.endif
.ifdef C128
        BIT MODE80
        BMI cof9
        LDA BLNON
        BPL cof9
        AND #$40
.else
        LDA BLNON
        BEQ cof9
        LDA #0
.endif
        STA BLNON
        LDY PNTR
        LDA GDBLN
        STA (PNT),Y
        LDA GDCOL
        STA (USER),Y
cof9:   CLI
ewc9:   RTS

; ---------------- end of the shell ----------------

c_bye:  JMP shquit

.ifdef FREAL
c_help: LDY #36                 ; (its text and what follows: cplx.asm)
        JSR sumck
        JMP hlp1
.else
c_help: JSR rt_prs
;@IF SNOBOL* MASM64 MASM128 PROLOG COBOL*
@HELP@
;@ELSE
        .byte 13,"EDIT: 10 PRINT *, 'HI'  (10=LINE NO.)",13
        .byte "      10 (ALONE) DELETES LINE 10",13
        .byte "CMDS: LIST [A-B] RUN NEW RENUM DIR [*]",13
        .byte "      LOAD",34,"F",34," SAVE[",34,"F",34,"] (TEXT, .FOR)",13
        .byte "      MAKE",34,"F",34," (STAND-ALONE PROGRAM)",13
        .byte "      RUN",34,"P",34," (A PROGRAM, THEN BACK)",13
        .byte "      DRIVE N  EXIT (QUIT, BYE)",13
        .byte "      NAMES AUTO ZEROS NUMBERS  CTRL+G",13
        .byte "FUNCS: ABS MOD MIN MAX PEEK RND KEY JOY",13
        .byte "  ITIME() FRE() STATUS() IDOS() IREG(N)",13
        .byte "  ICLOCK(N) SCREEN(X,Y) SCOLOR MOUSE(N)",13
        .byte "  POS() ROW() GETKEY() BORDER() PAPER()",13
        .byte "CALL: CLS COLOR(B,S) INK(C) POKE(A,V)",13
        .byte "  LOCATE(R,C) PLOT(X,Y,CH,C) WAIT(T)",13
        .byte "  SOUND(HZ,T) NOTE(HZ) QUIET VOLUME(V)",13
        .byte "  VOICE(N) WAVE(W) REVERS SYS(AD,A,X,Y)",13
        .byte "  CLOCK(H,M,S) DOS('CMD')",13
        .byte "  TEXT(X,Y,'HI',C) PLOTS(X,Y,A,N,C)",13
        .byte "DATA A /1,2,3/  INTEGER B(40,25)",13
        .byte "FILES: OPEN (2, FILE='F', STATUS='NEW')",13
        .byte "  WRITE (2,*) X  READ (2,*) X  CLOSE (2)",13,0
;@FI
        JSR keyhelp
        JMP cmdok
.endif

; the function keys (docs/languages/LANGUAGES.md; the same in the three languages):
; what each types, F1-F8, and the line that names them
keyhelp: JSR rt_prs
        .byte " F1 RUN F3 LIST F5 LOAD F7 HELP F8 SAVE",13,0
        RTS
fkeys:  .word fk1,fk2,fk3,fk4,fk5,fk6,fk7,fk8
fk1:    .byte "RUN",13,0
fk2:    .byte "DIR",13,0
fk3:    .byte "LIST",13,0
fk4:    .byte "DIR *",13,0        ; (0.85: every file)
fk5:    .byte "LOAD",34,0
;@IF SNOBOL* PROLOG
fk6:    .byte "SAVE",34,0
;@ELSE
fk6:    .byte "MAKE",34,0
;@FI
fk7:    .byte "HELP",13,0
fk8:    .byte "SAVE",13,0          ; (0.17) the file worked on
shname: .byte @FILE@
shname_end:
SHNLEN = shname_end-shname
; shsave: before a program runs: the source's sum and SHKEEP's state
shsave: LDA SHUP
        STA SHKEEP+5
        JSR shsum
        STA SHKEEP
        STX SHKEEP+1
.ifdef FBANK1
        JMP s1out               ; (0.24) kept in bank 1 while it runs
.else
;@IF SNOBOL128
        JMP s1keep
;@ELSE
        RTS
;@FI
.endif
; shsum: the source's lines and SHKEEP's state, summed (A/X)
shsum:  LDA #0
        STA SHS1
        STA SHS2
        JSR srcend
        LDA #<SRC
        STA PTR
        LDA #>SRC
        STA PTR+1
        CLC
        LDA Z2
        ADC #1
        STA ARG
        LDA Z2+1
        ADC #0
        STA ARG+1
        JSR shadd
        LDA #<CURLEN            ; (0.17) and the file's name
        STA PTR
        LDA #>CURLEN
        STA PTR+1
        LDA #<CUREND
        STA ARG
        LDA #>CUREND
        STA ARG+1
        JSR shadd
        JMP shtrail
; shback: back from a program: the source kept when its lines are whole
; and its sum is the one shsave left; else none
shback: LDA #<SRC
        STA Z2
        LDA #>SRC
        STA Z2+1
hsk1:   LDY #0
        LDA (Z2),Y
        BEQ hsk9
        CMP #4
        BCC hskbad
        TAY
        DEY
        LDA (Z2),Y              ; (each line ends with a 0)
        BNE hskbad
        INY
        TYA
        CLC
        ADC Z2
        STA Z2
        BCC hsk2
        INC Z2+1
hsk2:   LDA Z2+1
        CMP #>SRCTOP
        BCC hsk1
        BCS hskbad
hsk9:   JSR shsum
        CMP SHKEEP
        BNE hskbad
        CPX SHKEEP+1
        BNE hskbad
        LDA SHKEEP+5
        STA SHUP
        RTS
hskbad: LDA #0
        STA SRC
        STA CURLEN
        JSR rt_prs
        .byte "?SOURCE LOST",13,0
        RTS
.ifdef FBANK1
; ---------------- (0.24) the source in bank 1 while programs run ----------------
; The user: "FORTRAN128, yes, second bank". The source is kept where the
; compiled programs go (SRC = OBJ); compiling copies it to bank 1 (s1out;
; docs/C128.md's split: blocks through the common RAM, as COBOL128 does),
; reads it a line at a time from there (s1line), and the program gets all
; of bank 0's room. The prompt (mready: after the end, an error, RUN/STOP +
; RESTORE) copies it back (s1back); RUN "NAME" leaves it there, with its
; length first, for s1in when we are loaded again (shback checks its sum).
FZ   = $30              ; the copy loop, in the zero page (both banks see
FZS  = $4A              ;  it; QUIT_ZP_N gives $02-$50 back): FZ+1 the
FZD  = $4C              ;  source's configuration, FZ+8 the destination's;
FZN  = $4E              ;  FZN Y's end, FZC the count
FZC  = $4F
SRC1H = $4000           ; bank 1: the source's length, then the source (the
                        ;  middle: a BASIC 7 program RUN "NAME" ran fills
                        ;  bank 1 from $0400 up, its strings from $FF00 down)
SRC1 = SRC1H+2
CR_RAM1 = $4E           ; RAM 1 up to $BFFF, the I/O, the KERNAL's ROMs
fzcode: LDX #CR_RAM0
        STX MMU_CR
        LDA (FZS),Y
        LDX #CR_RAM0
        STX MMU_CR
        STA (FZD),Y
        INY
        CPY FZN
        BNE fzcode
        LDX #CR_RAM0
        STX MMU_CR
        RTS
fzend:
fzinit: LDX #fzend-fzcode-1
fzi1:   LDA fzcode,X
        STA FZ,X
        DEX
        BPL fzi1
        RTS
; FZC bytes from FZS (configuration A) to FZD (X)
b1copy: STA FZ+1
        STX FZ+8
        LDY #0
        LDA FZC+1
        BEQ b1c2
        STY FZN
b1c1:   JSR FZ
        INC FZS+1
        INC FZD+1
        DEC FZC+1
        BNE b1c1
b1c2:   LDA FZC
        BEQ b1c9
        STA FZN
        JMP FZ
b1c9:   RTS
; FZS = A/X, FZD = Z0, FZC = SRCN
fzset:  STA FZS
        STX FZS+1
        LDA Z0
        STA FZD
        LDA Z0+1
        STA FZD+1
        LDA SRCN
        STA FZC
        LDA SRCN+1
        STA FZC+1
        RTS
; the source's length (its last 0 too) to SRCN, then the two to bank 1
s1out:  JSR fzinit
        LDA SRCOUT
        BNE so9                 ; (out already: the program has bank 0)
        JSR srcend
        SEC
        LDA Z2
        SBC #<SRCM1
        STA SRCN
        LDA Z2+1
        SBC #>SRCM1
        STA SRCN+1
        LDA #<SRC1
        STA Z0
        LDA #>SRC1
        STA Z0+1
        LDA #<SRC
        LDX #>SRC
        JSR fzset
        LDA #CR_RAM0
        LDX #CR_RAM1
        JSR b1copy
        LDA #<SRC1H
        STA Z0
        LDA #>SRC1H
        STA Z0+1
        LDA #<SRCN
        LDX #>SRCN
        JSR fzset
        LDA #2
        STA FZC
        LDA #0
        STA FZC+1
        LDA #CR_RAM0
        LDX #CR_RAM1
        JSR b1copy
        INC SRCOUT
so9:    RTS
s1back: LDA SRCOUT
        BEQ sb9
        JSR fzinit
        LDA #<SRC
        STA Z0
        LDA #>SRC
        STA Z0+1
        LDA #<SRC1
        LDX #>SRC1
        JSR fzset
        LDA #CR_RAM1
        LDX #CR_RAM0
        JSR b1copy
        LDA #0
        STA SRCOUT
sb9:    RTS
; loaded again after RUN "NAME": the length from bank 1, then the source
; (too long: none; shback says so)
s1in:   JSR fzinit
        LDA #<SRCN
        STA Z0
        LDA #>SRCN
        STA Z0+1
        LDA #2
        STA SRCN
        LDA #0
        STA SRCN+1
        LDA #<SRC1H
        LDX #>SRC1H
        JSR fzset
        LDA #CR_RAM1
        LDX #CR_RAM0
        JSR b1copy
        LDA SRCN
        CMP #<SRCMAX+1
        LDA SRCN+1
        SBC #>SRCMAX+1
        BCS si9
        INC SRCOUT
        JMP s1back
si9:    LDA #0
        STA SRC
        RTS
; the line at LP in bank 1 -> FLBUF: its length byte, then the line
s1line: LDA #<FLBUF
        STA Z0
        LDA #>FLBUF
        STA Z0+1
        LDA LP
        LDX LP+1
        JSR fzset
        LDA #1
        STA FZC
        LDA #0
        STA FZC+1
        LDA #CR_RAM1
        LDX #CR_RAM0
        JSR b1copy
        LDA FLBUF
        CMP #FLBUFN+1
        BCC s1l1
        LDA #FLBUFN             ; (none is: 92 at most)
s1l1:   STA FZC
        LDA #<FLBUF             ; (b1copy moved FZD on only by pages)
        STA FZD
        LDA LP
        STA FZS
        LDA #CR_RAM1
        LDX #CR_RAM0
        JMP b1copy
SRCOUT: .byte 0                 ; 1: the source is in bank 1 (in the file:
SRCN:   .word 0                 ;  0 at every start), its length
.endif

