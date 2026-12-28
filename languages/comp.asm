; ===================================================================
; RUN64 FORTRAN - resident editor + one-pass compiler (runs at $5C00)
; ===================================================================
; zero page used by the compiler (BASIC's area; BASIC is not running)
TP   = $02
CP   = $04
DP   = $06
LP   = $08
TOK  = $0A
TOKV = $0B
Z0   = $0D
Z1   = $0F
Z2   = $11
Z3   = $13
SYM  = $15
CTL  = $17
MS   = $19
MD   = $1B
MC   = $1D
LXT  = $1F
KP   = MD                      ; (0.26, REAL) the constants' table (real.asm)

T_EOL = 0
T_NUM = 1
T_ID  = 2
T_STR = 3
T_REAL = 4              ; (0.26) 1.5: its 5 bytes in RCON (real.asm)
T_POW = $80
T_EQ  = $81
T_NE  = $82
T_LT  = $83
T_LE  = $84
T_GT  = $85
T_GE  = $86
T_AND = $87
T_OR  = $88
T_NOT = $89
T_TRUE = $8A
T_FALSE = $8B

K_VAR  = 1
K_DVAR = 2
K_ARR  = 3
K_DARR = 4
L_NONE = 0
L_CONST = 1
L_SCALAR = 2
L_IND = 3
L_ADDR = 4
L_RVAR = 5              ; REALs in memory at LADDR: a variable,
L_RCON = 6              ;  a constant,
L_RPTR = 7              ;  a dummy (its address at LADDR)
C_IF = 1
C_DO = 2
C_WHILE = 3
SH_ID = 'F'             ; the shell's letter (KEEP's k_id; docs/SHELL.md)

; ===================================================================
; editor
; ===================================================================
cold:   JSR basout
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
        LDA #<nmrepl            ; (0.15) RUN/STOP + RESTORE: a program
        STA NMIGO               ;  running: the prompt; at it: EXIT
        LDA #>nmrepl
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
.endif
        JSR shstart             ; KEEP: back from a program we ran?
        CMP #1
        BNE co2
.ifdef FBANK1
        JSR s1in                ; (0.24) the source back from bank 1
.endif
        JSR shback              ; the source kept, if it is whole
        JSR shend
        JMP mready
co2:    LDA #0
        STA SRC
        STA CHGD
        STA CURLEN              ; (0.17) no file yet
        JSR getargs             ; BUF and COUNT, before anything uses them
        LDA #147
        JSR CHROUT
        JSR rt_prs
        .byte 13,"     **** RUN64 FORTRAN V0.10 ****",13,13,0
        JSR pfree
        JSR rt_prs
.ifdef C128
        .byte " A TOY FORMULA TRANSLATOR FOR THE C128",13
.else
        .byte " A TOY FORMULA TRANSLATOR FOR THE C64",13
.endif
        .byte " TYPE HELP FOR HELP",13,0
        JSR keyhelp
        LDA FNLEN
        BEQ mready
        JSR argload
        JMP mready
warm:   JSR sys_init
        JSR basout
mready: JSR io_fast              ; (0.19) the speed back after a command
.ifdef FBANK1
        JSR s1back              ; (0.24) the source back from bank 1
.endif
        JSR rt_prs
        .byte 13,"READY.",13,0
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
        JSR rt_pru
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
edscrl: STA EDK
        SEC
        SBC #$89                ; C= + F1, F3, F5, F7 (fkwait's: $89-$8C)
        CMP #4
        BCS qspl
        JMP edpage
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
        LDX #24                 ; C= + CRSR down: the bottom row, column 0
        LDY #0
        JMP qs8a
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
qv8:    LDX EDR                 ; the cursor: the row above the old top one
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
qe3:    LDY #1
        LDA (Z1),Y
        CMP p10lo,X
        INY
        LDA (Z1),Y
        SBC p10hi,X
        BCC qe4
        INC EDG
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
edsdn:  LDX #23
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
        BPL qz1
        LDY #39
qz2:    LDA #32
        STA SCREEN,Y
        LDA COLOR
        STA COLRAM,Y
        DEY
        BPL qz2
        LDX #24
qz3:    LDA LDTB1-1,X           ; bit 7 from the row above, the rest its own
        EOR LDTB1,X
        AND #$80
        EOR LDTB1,X
        STA LDTB1,X
        DEX
        BNE qz3
        LDA LDTB1
        ORA #$80
        STA LDTB1
        RTS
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
        JMP c_run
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
ga3:    CMP #'D'
        BNE ga4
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
ga5:    LDX #0
        CMP #34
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

edline: JSR next
        LDA TOKV
        STA LNUM
        LDA TOKV+1
        STA LNUM+1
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
el5:    LDA #1                  ; (not saved: nmleave)
        STA CHGD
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
elok:   CLC
        LDA #0
        RTS

findline: LDA #<SRC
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

srcend: LDA #<SRC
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
c_new:  LDA #0
        STA SRC
        STA CHGD
        STA CURLEN              ; NEW forgets the file's name,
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
        .byte " SOURCE, ",0     ; FORTRAN: the compiled program's room too
        LDA #<CODEFREE
        LDX #>CODEFREE
        JSR rt_pru
        JSR rt_prs
        .byte " CODE BYTES FREE",13,0
        RTS

c_list: LDA #0
        STA LISTLO
        STA LISTLO+1
        LDA #$FF
        STA LISTHI
        STA LISTHI+1
        LDA TOK
        CMP #T_NUM
        BNE ll1
        LDA TOKV
        STA LISTLO
        STA LISTHI
        LDA TOKV+1
        STA LISTLO+1
        STA LISTHI+1
        JSR next
        LDA TOK
        CMP #'-'
        BNE ll3
        LDA #$FF
        STA LISTHI
        STA LISTHI+1
ll1:    LDA TOK
        CMP #'-'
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

c_run:  LDA TOK                 ; RUN "NAME": a program, and back
        CMP #T_STR
        BNE crs
        JSR takename
        JMP shrun
crs:    LDA CSP
        PHA
        JSR compile
        PLA
        STA CSP
        BCS cr9
        LDA DEV
        STA FA
        JSR OBJ
        JSR rt_fclall
        JMP cmdok
cr9:    SEC
        RTS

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
        CPX #4
        BNE ax3
        STY FNLEN
        INC EXTF
ax9:    RTS
dropext: SEC
        LDA FNLEN
        SBC #4
        STA FNLEN
        RTS
s_ext:  .byte ".FOR"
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
ldbuf:  LDA #<LDBUF
        STA RBP
        LDA #>LDBUF
        STA RBP+1
        LDA #<LDBUFN
        STA RBN
        LDA #>LDBUFN
        STA RBN+1
        LDA #0
        STA RSTOP
        RTS

.endif

; LOAD "NAME": a PETSCII text file, numbered 10, 20, 30 ...
c_load: JSR takename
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
        CMP #13
        BEQ lo_eol
        CMP #0
        BNE lo2
        INC ZERN
        JMP lo_nx
lo2:    LDX TLEN
        CPX #80
        BCC lo3
        LDA #1
        STA CUTF
        JMP lo_nx
lo3:    STA IBUF,X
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
        JSR rt_pri
        JSR rt_prs
        .byte " LINES CUT TO 80",13,0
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
        STA IBUF
        INC TLEN
lsl1:   LDA #<IBUF
        STA TP
        LDA #>IBUF
        STA TP+1
        JSR el5
        CLC
        LDA LNUM
        ADC #10
        STA LNUM
        BCC lsl2
        INC LNUM+1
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
pglines: JSR pgnum
        JSR rt_prs
        .byte " LINES",0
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
        LDA #0
        STA CHGD
        LDA SVDEV               ; the drive as it was (SAVE alone)
        STA DEV
        JMP cmdok

; nmleave: RUN/STOP + RESTORE at the prompt: out, as EXIT, but a program
; changed since it was loaded or saved can be saved first (0.86, the user:
; "ask to save first", "instead of just quitting and losing it"; EXIT
; itself does not ask). RUN/STOP: back to the prompt
nmleave: LDX qu_sp
        TXS
        LDA #0                  ; (the cursor went with the screen)
        STA BLNON
        LDA CHGD
        BNE ql0
qlq:    JMP shquit
ql0:    JSR rt_prs
        .byte "NOT SAVED. SAVE IT FIRST? Y/N ",0
ql1:    JSR qlkey
        CMP #'N'
        BEQ qlq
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
        LDA CHGD                ; (an error, or not saved after all: the prompt)
        BEQ qlq
qlback: JMP nmrepl
qlstop: LDA #13
        JSR CHROUT
        JMP nmrepl
qlsv:   TSX                     ; (an error comes back from here, C set)
        STX CSP
        LDA DEV
        STA SVDEV
        LDX CURLEN
        BEQ qln
        JMP csv3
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
        JMP csv1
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

; MAKE "NAME": compile, then save PRGSTART ($0801, C128 $1C01) up to the code's end as a program
; that runs by itself (its own header, entry rt_main)
c_make: JSR takename
        LDA CSP
        PHA
        JSR compile
        PLA
        STA CSP
        BCC cm3
        SEC
        RTS
cm3:    JSR mkscr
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
        LDA #MS
        LDX CP
        LDY CP+1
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

; DIR: the language's own files (s_ext), with the disk's name and the blocks
; free; DIR *: every file (0.84; the user: "should by default show only disk
; files for that language (ext)"). EXTF 0: all
c_dir:  LDY #0                  ; (the last character next took)
        LDA TP
        BNE dra0
        DEC TP+1
dra0:   DEC TP
        LDA (TP),Y
        SEC
        SBC #'*'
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
        CPY #5
        BCC dow9
        LDX #3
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
        LDA #0
        STA BUF,X
        STX K_LEN
        STX qu_zp+COUNT-QUIT_ZP_AT  ; (COUNT: the zero page sys_back gives back)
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
; (FORTRAN and COBOL)
edwait: JSR fkwait
        JSR curoff
        LDA KEYD
        CMP #13
        BEQ ewcr
        JSR GETIN
        CMP #3
        BNE ew1
        JSR rt_hush
        JMP edwait
ew1:    JSR edscrl              ; C clear: scrolled
        BCC edwait
        JSR CHROUT
        JMP edwait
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
c_help: LDY #10                 ; (its text and what follows: cplx.asm)
        JSR ioget
        JMP LDBUF
.else
c_help: JSR rt_prs
        .byte 13,"EDIT: 10 PRINT *, 'HI'  (10=LINE NO.)",13
        .byte "      10 (ALONE) DELETES LINE 10",13
        .byte "CMDS: LIST [A-B] RUN NEW RENUM DIR [*]",13
        .byte "      LOAD",34,"F",34," SAVE[",34,"F",34,"] (TEXT, .FOR)",13
        .byte "      MAKE",34,"F",34," (STAND-ALONE PROGRAM)",13
        .byte "      RUN",34,"P",34," (A PROGRAM, THEN BACK)",13
        .byte "      DRIVE N  EXIT (QUIT, BYE)",13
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
        JSR keyhelp
        JMP cmdok
.endif

; the function keys (docs/LANGUAGES.md; the same in the three languages):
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
fk6:    .byte "MAKE",34,0
fk7:    .byte "HELP",13,0
fk8:    .byte "SAVE",13,0          ; (0.17) the file worked on
shname: .byte "FORTRAN.R64"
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
        RTS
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

; ===================================================================
; lexer
; ===================================================================
inctp:  INC TP
        BNE ic1
        INC TP+1
ic1:    RTS

isletter: CMP #65
        BCC il9
        CMP #91
        BCC il8
        CMP #$C1
        BCC il9
        CMP #$DB
        BCS il9
        AND #$7F
il8:    SEC
        RTS
il9:    CLC
        RTS

next:   LDY #0
nx0:    LDA (TP),Y
        CMP #32
        BNE nx1
        JSR inctp
        JMP nx0
nx1:    CMP #0
        BEQ nxeol
        CMP #33
        BNE nx2
nxeol:  LDA #T_EOL
        STA TOK
        RTS
nx2:    CMP #48
        BCC nx3
        CMP #58
        BCS nx3
        JMP lexnum
nx3:    JSR isletter
        BCC nx4
        JMP lexid
nx4:    CMP #39
        BEQ nxstr
        CMP #34
        BNE nx5
nxstr:  JMP lexstr
nx5:    CMP #46
        BNE nx6
        JMP lexdot
nx6:    STA LXQ
        JSR inctp
        LDY #0
        LDA LXQ
        CMP #'*'
        BNE nx7
        LDA (TP),Y
        CMP #'*'
        BNE nxs
        LDA #T_POW
        JMP nx2c
nx7:    CMP #'/'
        BNE nx8
        LDA (TP),Y
        CMP #'='
        BNE nxs
        LDA #T_NE
        JMP nx2c
nx8:    CMP #'='
        BNE nx9
        LDA (TP),Y
        CMP #'='
        BNE nxs
        LDA #T_EQ
        JMP nx2c
nx9:    CMP #'<'
        BNE nx10
        LDA (TP),Y
        CMP #'='
        BEQ nx9a
        LDA #T_LT
        STA TOK
        RTS
nx9a:   LDA #T_LE
        JMP nx2c
nx10:   CMP #'>'
        BNE nx11
        LDA (TP),Y
        CMP #'='
        BEQ nx10a
        LDA #T_GT
        STA TOK
        RTS
nx10a:  LDA #T_GE
        JMP nx2c
nx11:   LDX #6
nx12:   CMP singles,X
        BEQ nxs
        DEX
        BPL nx12
        JMP synerr
nxs:    LDA LXQ
        STA TOK
        RTS
nx2c:   STA TOK
        JMP inctp
singles: .byte 40,41,43,44,45,58,61

lexnum: LDA #0
        STA TOKV
        STA TOKV+1
.ifdef FREAL
        STA LXOV
        JSR lxs
.endif
ln1:    LDY #0
        LDA (TP),Y
        SEC
        SBC #48
        BCC ln9
        CMP #10
        BCS ln9
        PHA
        LDA TOKV
        STA LXT
        LDA TOKV+1
        STA LXT+1
        ASL TOKV
        ROL TOKV+1
        ASL TOKV
        ROL TOKV+1
        CLC
        LDA TOKV
        ADC LXT
        STA TOKV
        LDA TOKV+1
        ADC LXT+1
        STA TOKV+1
        ASL TOKV
        ROL TOKV+1
.ifdef FREAL
        ROL LXOV                ; (past 65535)
.endif
        PLA
        CLC
        ADC TOKV
        STA TOKV
        BCC ln2
        INC TOKV+1
.ifdef FREAL
        BNE ln2
        INC LXOV
.endif
ln2:    JSR inctp
        JMP ln1
ln9:    LDA #T_NUM
        STA TOK
.ifdef FREAL
        LDA CURLINE+1           ; (at the prompt: a line's number)
        CMP #$FF
        BEQ ln9x
        LDA LXOV                ; too big for an integer: a REAL
        BNE lnr
        SEC
        LDA TP
        SBC LXS
        CMP #6
        BCS lnr
        LDY #0
        LDA (TP),Y
        CMP #'.'
        BNE ln9a
        INY                     ; 1.5, 1., 1.E5; not 1.EQ.
        LDA (TP),Y
        JSR isletter
        BCC lnr
ln9a:   JSR lxexp
        BCC ln9x
lnr:    JSR rneed
        JMP lexreal
; lxs: LXS where the number starts; lxexp: C set: an exponent at (TP),Y
lxs:    LDA TP
        STA LXS
        LDA TP+1
        STA LXS+1
        RTS
lxexp:  LDA (TP),Y
        CMP #'E'
        BNE lxe9
        INY
        LDA (TP),Y
        CMP #'+'
        BEQ lxe8
        CMP #'-'
        BEQ lxe8
        SEC
        SBC #48
        CMP #10
        BCS lxe9
lxe8:   SEC
        RTS
lxe9:   CLC
.endif
ln9x:   RTS
; rneed: REALs are used: their routines at $C000 whole (a program may have
; POKEd there)? then the compiler's tables for them
.ifdef FREAL
rneed:  LDA RUSED
        BNE rnd9
        TAY
        JSR sumck
        INC RUSED
        JMP rinit
; sumck: rsum's Y: up to, from, the sum there should be
sumck:  LDX #0
        STX SHS1
        STX SHS2
smk1:   LDA rsum,Y
        STA ARG,X
        INY
        INX
        CPX #4
        BNE smk1
        TYA
        PHA
        JSR shadd
        PLA
        TAY
        LDA SHS1
        CMP rsum,Y
        BNE rnd8
        LDA SHS2
        CMP rsum+1,Y
        BEQ rnd9
rnd8:   JSR cerr
        .byte "FORTRAN OVERWRITTEN: LOAD IT AGAIN",0
rsum:   .word RREND,RL0,0       ; (the sums: build.py)
        .word COVEND,COVL,0,CXEND,CXR,0
rnd9:   RTS
.endif

lexid:  LDX #0
li1:    LDY #0
        LDA (TP),Y
        JSR isletter
        BCS li2
        CMP #48
        BCC li9
        CMP #58
        BCS li9
li2:    CPX #10
        BCS li3
        STA NAME,X
        INX
li3:    JSR inctp
        JMP li1
li9:    LDA #0
li10:   CPX #11
        BCS li11
        STA NAME,X
        INX
        BNE li10
li11:   LDA #T_ID
        STA TOK
        RTS

lexstr: STA LXQ
        JSR inctp
        LDX #0
ls1:    LDY #0
        LDA (TP),Y
        BEQ lserr
        JSR inctp
        CMP LXQ
        BNE ls2
        LDA (TP),Y
        CMP LXQ
        BNE ls9
        JSR inctp
ls2:    CPX #80
        BCS ls1
        STA STRBUF,X
        INX
        JMP ls1
ls9:    STX STRLEN
        LDA #T_STR
        STA TOK
        RTS
lserr:  JSR cerr
        .byte "STRING",0

lexdot: JSR inctp
        LDY #0                  ; .5
        LDA (TP),Y
        SEC
        SBC #48
        CMP #10
.ifdef FREAL
        BCS ldt1
        JSR lxs                 ; (from the point)
        LDA LXS
        BNE ldt2
        DEC LXS+1
ldt2:   DEC LXS
        JMP lnr
ldt1:
.else
        BCS ldt1
        JMP noreal
ldt1:
.endif
        JSR lexid
        LDY #0
        LDA (TP),Y
        CMP #46
        BNE ldsyn
        JSR inctp
        LDA #<dottab
        STA Z0
        LDA #>dottab
        STA Z0+1
        JSR lookup
        BCC ldsyn
        LDY #0
        LDA (Z0),Y
        STA TOK
        RTS
ldsyn:  JMP synerr

; lookup NAME in table at Z0. entries: string,0,3 data bytes. table ends with 0.
lookup:
lk0:    LDY #0
        LDA (Z0),Y
        BEQ lknf
lk1:    LDA (Z0),Y
        CMP NAME,Y
        BNE lk2
        CMP #0
        BEQ lkfound
        INY
        BNE lk1
lk2:    LDA (Z0),Y
        BEQ lk3
        INY
        BNE lk2
lk3:    INY
        INY
        INY
        INY
        TYA
        CLC
        ADC Z0
        STA Z0
        BCC lk0
        INC Z0+1
        BNE lk0
lkfound: INY
        TYA
        CLC
        ADC Z0
        STA Z0
        BCC lk4
        INC Z0+1
lk4:    SEC
        RTS
lknf:   CLC
        RTS

chkname: STA Z0
        STX Z0+1
        LDA TOK
        CMP #T_ID
        BNE cn9
        LDY #0
cn1:    LDA (Z0),Y
        CMP NAME,Y
        BNE cn9
        CMP #0
        BEQ cn8
        INY
        BNE cn1
cn8:    SEC
        RTS
cn9:    CLC
        RTS

peekparen: LDY #0
pp1:    LDA (TP),Y
        INY
        CMP #32
        BEQ pp1
        CMP #40
        BEQ pp2
        CLC
        RTS
pp2:    SEC
        RTS

comma:  LDA #','
        .byte $2C               ; (BIT abs: the LDA skipped)
rparen: LDA #')'
expect: CMP TOK
        BNE synerr
        JMP next
synerr: JSR cerr
        .byte "SYNTAX",0
oom:    JSR cerr
        .byte "OUT OF MEMORY",0
toomany: JSR cerr
        .byte "TABLE FULL",0
notarr: JSR cerr
        .byte "NOT AN ARRAY",0
blkerr: JSR cerr
        .byte "BLOCK",0
argerr: JSR cerr
        .byte "ARGUMENT COUNT",0
rederr: JSR cerr
        .byte "REDEFINED",0

skiprest: LDA TOK
        BEQ sk9
        JSR next
        JMP skiprest
sk9:    RTS

; print ?MSG ERROR [IN line] and abort to the level that saved CSP
cerr:   PLA
        STA Z0
        PLA
        STA Z0+1
.ifndef KFILES
        JSR rt_fend             ; (0.80) the file runtime's input and output
        LDA #0                  ;  back; the command channel gone with CLALL
        STA C15                 ;  (DIR after LOAD's OUT OF MEMORY: NO DRIVE)
.endif
        JSR CLALL
        LDA #13
        JSR CHROUT
        LDA #63
        JSR CHROUT
ce1:    INC Z0
        BNE ce2
        INC Z0+1
ce2:    LDY #0
        LDA (Z0),Y
        BEQ ce3
        JSR CHROUT
        JMP ce1
ce3:    JSR rt_prs
        .byte " ERROR",0
        LDA CURLINE
        AND CURLINE+1
        CMP #$FF
        BEQ ce4
        JSR rt_prs
        .byte " IN ",0
        LDA CURLINE
        LDX CURLINE+1
        JSR rt_pru
ce4:    LDA #13
        JSR CHROUT
        LDX CSP
        TXS
        SEC
        RTS

; ===================================================================
; code emission
; ===================================================================
eb:     LDY #0
        STA (CP),Y
        INC CP
        BNE eb1
        INC CP+1
eb1:    RTS
ew:     JSR eb
        TXA
        JMP eb
ejsr:   PHA
        LDA #$20
        JSR eb
        PLA
        JMP ew
ejmp:   PHA
        LDA #$4C
        JSR eb
        PLA
        JMP ew
eseq:   PLA
        STA Z3
        PLA
        STA Z3+1
        LDY #1
        LDA (Z3),Y
        TAX
es1:    INY
        LDA (Z3),Y
        STY ESY
        JSR eb
        LDY ESY
        DEX
        BNE es1
        TYA
        CLC
        ADC Z3
        STA Z3
        LDA Z3+1
        ADC #0
        PHA
        LDA Z3
        PHA
        RTS
epush:  JSR eseq
        .byte 3,$48,$8A,$48
        RTS
e_ldc:  PHA
        LDA #$A9
        JSR eb
        PLA
        JSR eb
        LDA #$A2
        JSR eb
        TXA
        JMP eb
e_ldv:  LDY #$AD
        STY EO1
        LDY #$AE
        BNE e_pair
e_stv:  LDY #$8D
        STY EO1
        LDY #$8E
e_pair: STY EO2
        STA TMPW
        STX TMPW+1
        LDA EO1
        JSR eb
        LDA TMPW
        LDX TMPW+1
        JSR ew
        LDA EO2
        JSR eb
        JSR tmpw1
        JMP ew
tmpw1:  LDA TMPW
        CLC
        ADC #1
        LDX TMPW+1
        BCC tw1
        INX
tw1:    RTS
e_argc: STA TMPW
        STX TMPW+1
        LDA #$A0
        JSR eb
        LDA TMPW
        JSR eb
        LDA #$84
        JSR eb
        LDA #ARG
        JSR eb
        LDA #$A0
        JSR eb
        LDA TMPW+1
        JSR eb
        LDA #$84
        JSR eb
        LDA #ARG+1
        JMP eb
e_argv: STA TMPW
        STX TMPW+1
        LDA #$AC
        JSR eb
        LDA TMPW
        LDX TMPW+1
        JSR ew
        LDA #$84
        JSR eb
        LDA #ARG
        JSR eb
        LDA #$AC
        JSR eb
        JSR tmpw1
        JSR ew
        LDA #$84
        JSR eb
        LDA #ARG+1
        JMP eb
ejrt:   JMP ejsr
knone:  LDA #L_NONE
        STA LKIND
        STA ETYP
        RTS

; chain of forward JMPs: Z1 points to 2-byte chain head
jchain: LDA #$4C
        JSR eb
        LDY #0
        LDA (Z1),Y
        PHA
        INY
        LDA (Z1),Y
        TAX
        LDY #0
        LDA CP
        STA (Z1),Y
        INY
        LDA CP+1
        STA (Z1),Y
        PLA
        JMP ew
pch:    LDY #0
        LDA (Z1),Y
        STA Z2
        INY
        LDA (Z1),Y
        STA Z2+1
        LDA #0
        STA (Z1),Y
        DEY
        STA (Z1),Y
pc1:    LDA Z2
        ORA Z2+1
        BEQ pc9
        LDY #0
        LDA (Z2),Y
        PHA
        INY
        LDA (Z2),Y
        PHA
        LDA CP+1
        STA (Z2),Y
        DEY
        LDA CP
        STA (Z2),Y
        PLA
        STA Z2+1
        PLA
        STA Z2
        JMP pc1
pc9:    RTS
jfalse: JSR eseq
        .byte 6,$86,$22,$05,$22,$D0,$03
        JMP jchain
jtrue:  JSR eseq
        .byte 6,$86,$22,$05,$22,$F0,$03
        JMP jchain

; ===================================================================
; tables: symbols, procedures, labels, blocks
; ===================================================================
clrunit: LDA #0
        STA NLOC
        STA NLAB
        STA NLFIX
        STA NCTL
        STA RTD
        STA RTM
        RTS
alloc2: LDA #2
        LDX #0
alloc:  STA TMPW2
        STX TMPW2+1
        SEC
        LDA DP
        SBC TMPW2
        STA DP
        STA TMPW
        LDA DP+1
        SBC TMPW2+1
        STA DP+1
        STA TMPW+1
        BCC al9
        RTS
al9:    JMP oom

findloc: LDA #<LOCSYM
        STA SYM
        LDA #>LOCSYM
        STA SYM+1
        LDX NLOC
fl1:    BEQ flnf
        LDY #5
fl2:    LDA (SYM),Y
        CMP NAME,Y
        BNE fl3
        DEY
        BPL fl2
        SEC
        RTS
fl3:    CLC
        LDA SYM
        ADC #10
        STA SYM
        BCC fl4
        INC SYM+1
fl4:    DEX
        JMP fl1
flnf:   CLC
        RTS
addloc: LDX NLOC
        CPX #64
        BCC adl1
        JMP toomany
adl1:   LDY #6
        STA (SYM),Y
        INY
        LDA TMPW
        STA (SYM),Y
        INY
        LDA TMPW+1
        STA (SYM),Y
        LDY #5
adl2:   LDA NAME,Y
        STA (SYM),Y
        DEY
        BPL adl2
        LDY #9                  ; (0.18) a 2-D array's first dimension; 0: 1-D
        LDA #0
        STA (SYM),Y
        INC NLOC
        RTS
newvar:
.ifdef FREAL
        JSR ntype
        PHA
        JSR allocty
        PLA
        ORA #K_VAR
.else
        JSR alloc2
        LDA #K_VAR
.endif
        JMP addloc
symkind: LDY #6
        LDA (SYM),Y
.ifdef FREAL
        AND #$3F                ; (bit 7: REAL, 6 with it: COMPLEX)
.endif
        RTS
.ifdef FREAL
symtyp: LDY #6
        LDA (SYM),Y
        AND #$C0
        RTS
; ntype: A = $80 when NAME is REAL, $C0 COMPLEX (as declared now, or IMPLICIT's rule), 0
ntype:  LDA DCLT
        BNE ntp1
        LDA RUSED
        BEQ ntp1
        LDX NAME
        LDA IMPT-65,X
ntp1:   AND #$C0
        RTS
.endif
symaddr: LDY #8
        LDA (SYM),Y
        TAX
        DEY
        LDA (SYM),Y
        RTS

procptr: LDX #<PROCS           ; (32 of PROCN bytes)
        STX Z1
        LDX #>PROCS
        STX Z1+1
        TAX
        BEQ ppt9
ppt1:   LDA Z1
        CLC
        ADC #PROCN
        STA Z1
        BCC ppt2
        INC Z1+1
ppt2:   DEX
        BNE ppt1
ppt9:   RTS
findproc: STA FPK
        JSR pfind
        BCC fpnew
        LDY #6
        LDA (Z1),Y
        CMP FPK
        BEQ fp2a
        JMP rederr
fp2a:   LDA FPI
        RTS
; pfind: C set: NAME is a routine's (FPI, Z1)
pfind:  LDA #0
        STA FPI
fp1:    LDA FPI
        CMP NPROC
        BEQ fpnf
        JSR procptr
        LDY #5
fp2:    LDA (Z1),Y
        CMP NAME,Y
        BNE fp3
        DEY
        BPL fp2
        SEC
        RTS
fpnf:   CLC
        RTS
fp3:    INC FPI
        JMP fp1
fpnew:  LDA FPI
        CMP #32
        BCC fp4
        JMP toomany
fp4:    JSR procptr
        LDY #5
fp5:    LDA NAME,Y
        STA (Z1),Y
        DEY
        BPL fp5
        LDY #6
        LDA FPK
        STA (Z1),Y
        INY
        LDA #0
        STA (Z1),Y
        INY
        STA (Z1),Y
        INY
        LDA #$FF
        STA (Z1),Y
.ifdef FREAL
        LDA #0                  ; bits 7, 6 the result's type, 4 known, 5
fp6:    INY                     ;  the arguments' types known: a bit each;
        STA (Z1),Y              ;  the line of the first call (real.asm);
        CPY #14                 ;  the COMPLEX ones' bits
        BNE fp6
.endif
        INC NPROC
        LDA FPI
        RTS
addpfix: LDA NPFIX
        CMP #64
        BCC apf1
        JMP toomany
apf1:   STA TMPW2
        ASL
        CLC
        ADC TMPW2
        TAX
        LDA FPI
        STA PFIX,X
        LDA CP
        STA PFIX+1,X
        LDA CP+1
        STA PFIX+2,X
        INC NPFIX
        RTS
patchpfix: LDX #0
        LDY NPFIX
ppf1:   CPY #0
        BEQ ppf9
        LDA PFIX,X
        CMP FPI
        BNE ppf2
        LDA PFIX+1,X
        STA Z2
        LDA PFIX+2,X
        STA Z2+1
        STY DLY
        LDY #0
        LDA CP
        STA (Z2),Y
        INY
        LDA CP+1
        STA (Z2),Y
        LDY DLY
        LDA #$FF
        STA PFIX,X
ppf2:   INX
        INX
        INX
        DEY
        JMP ppf1
ppf9:   RTS

findlab: LDX #0
        LDY NLAB
fb1:    CPY #0
        BEQ fbnf
        LDA LABS,X
        CMP JLN
        BNE fb2
        LDA LABS+1,X
        CMP JLN+1
        BNE fb2
        SEC
        RTS
fb2:    INX
        INX
        INX
        INX
        DEY
        JMP fb1
fbnf:   CLC
        RTS
deflab: LDA CURLAB
        STA JLN
        LDA CURLAB+1
        STA JLN+1
        JSR findlab
        BCC dl1
        JSR cerr
        .byte "DUPLICATE LABEL",0
dl1:    LDA NLAB
        CMP #64
        BCC dl1a
        JMP toomany
dl1a:   ASL
        ASL
        TAX
        LDA JLN
        STA LABS,X
        LDA JLN+1
        STA LABS+1,X
        LDA CP
        STA LABS+2,X
        LDA CP+1
        STA LABS+3,X
        INC NLAB
        LDX #0
        LDY NLFIX
dl2:    CPY #0
        BEQ dl9
        LDA LFIX,X
        CMP JLN
        BNE dl3
        LDA LFIX+1,X
        CMP JLN+1
        BNE dl3
        LDA LFIX+2,X
        STA Z2
        LDA LFIX+3,X
        STA Z2+1
        STY DLY
        LDY #0
        LDA CP
        STA (Z2),Y
        INY
        LDA CP+1
        STA (Z2),Y
        LDY DLY
        LDA #0
        STA LFIX,X
        STA LFIX+1,X
dl3:    INX
        INX
        INX
        INX
        DEY
        JMP dl2
dl9:    RTS
; jump to label JLN (TMPW on entry), A=1: add STOP-key check for backward jumps
jmplab: STA JLB
        LDA TMPW
        STA JLN
        LDA TMPW+1
        STA JLN+1
        JSR findlab
        BCC jl2
        LDA LABS+2,X
        STA JLA
        LDA LABS+3,X
        STA JLA+1
        LDA JLB
        BEQ jl1
        LDA #<rt_brk
        LDX #>rt_brk
        JSR ejsr
jl1:    LDA JLA
        LDX JLA+1
        JMP ejmp
jl2:    LDA #$4C
        JSR eb
        LDA NLFIX
        CMP #64
        BCC jl3
        JMP toomany
jl3:    ASL
        ASL
        TAX
        LDA JLN
        STA LFIX,X
        LDA JLN+1
        STA LFIX+1,X
        LDA CP
        STA LFIX+2,X
        LDA CP+1
        STA LFIX+3,X
        INC NLFIX
        LDA #0
        TAX
        JMP ew

cpush:  LDX NCTL
        CPX #16
        BCC cpu1
        JMP toomany
cpu1:   PHA
        TXA
        JSR cptr
        INC NCTL
        LDY #15
        LDA #0
cpu2:   STA (CTL),Y
        DEY
        BPL cpu2
        PLA
        LDY #0
        STA (CTL),Y
        RTS
ctop:   LDA NCTL
        BEQ ct9
        SEC
        SBC #1
        JSR cptr
        LDY #0
        LDA (CTL),Y
ct9:    RTS
cptr:   ASL
        ASL
        ASL
        ASL
        CLC
        ADC #<CTLS
        STA CTL
        LDA #>CTLS
        ADC #0
        STA CTL+1
        RTS
cfield: CLC
        ADC CTL
        STA Z1
        LDA CTL+1
        ADC #0
        STA Z1+1
        RTS

; ===================================================================
; expressions  (result in A/X at run time)
; ===================================================================
bpush:  LDA CP
        STA BPT
        LDA CP+1
        STA BPT+1
        JSR epush
        LDA BPT
        LDX BPT+1
        RTS
; finish binary operand: P (position of push) in A/X
bfin:   STA Z2
        STX Z2+1
        LDA LKIND
        CMP #L_CONST
        BNE bf2
        JSR chkls3
        BCC bfpop
        LDY #4
        LDA (Z2),Y
        STA TMPW
        LDY #6
        LDA (Z2),Y
        TAX
        JSR bfcp
        LDA TMPW
        JMP e_argc
bf2:    CMP #L_SCALAR
        BNE bfpop
        JSR chkls3
        BCC bfpop
        LDY #4
        LDA (Z2),Y
        STA TMPW
        INY
        LDA (Z2),Y
        TAX
        JSR bfcp
        LDA TMPW
        JMP e_argv
bfpop:  JSR eseq
        .byte 7,$85,$FB,$86,$FC,$68,$AA,$68
        RTS
bfcp:   LDA Z2
        STA CP
        LDA Z2+1
        STA CP+1
        RTS
chkls3: CLC
        LDA Z2
        ADC #3
        CMP LSTART
        BNE ck9
        LDA Z2+1
        ADC #0
        CMP LSTART+1
        BNE ck9
        SEC
        RTS
ck9:    CLC
        RTS
; ex: an expression, its operators of level A and up (optab's; 3 .NOT., 5
; a sign before it): the value's code, the right one's after the left one's
e_or:   LDA #1
ex:     STA EXL
        PHA
        LDX EXL
        LDA TOK
        CMP #T_NOT
        BNE ex1
        CPX #4
        BCS ex3
        JSR next
        LDA #3
        JSR ex
.ifdef FREAL
        JSR etruth
.endif
        LDA #<rt_not
        LDX #>rt_not
        JSR ejsr
        JSR knone
        JMP exl
ex1:    CPX #6
        BCS ex3
        CMP #'-'
        BNE ex2
        JSR next
        LDA #6
        JSR ex
        JSR eneg
        JMP exl
ex2:    CMP #'+'
        BNE ex3
        JSR next
        LDA #6
        JSR ex
        JMP exl
ex3:    JSR e_prim
exl:    PLA
        STA EXL
        LDX #OPN4-4
exl1:   LDA optab,X
        CMP TOK
        BEQ exl2
        DEX
        DEX
        DEX
        DEX
        BPL exl1
exl9:   RTS
exl2:   LDA optab+1,X
        CMP EXL
        BCC exl9
        LDA EXL
        PHA
        TXA
        PHA
.ifdef FREAL
        CPX #O_AND4            ; .AND. .OR.: 0 or not
        BCC exl3
        JSR etruth
        PLA
        PHA
        TAX
exl3:
.endif
        LDA optab+1,X           ; (** from the right)
        CMP #7
        BCS exl4
        ADC #1
exl4:   JSR bside
        PLA
        TAX
.ifdef FREAL
        CPX #O_AND4
        BCC exl5
        PHA
        JSR etruth
        PLA
        TAX
exl5:   LDA ETYP
        ORA LTY
        BPL exl6
        TXA
        LSR
        LSR
        JSR rbin
        JMP exl
exl6:
.endif
        LDA optab+2,X
        PHA
        LDA optab+3,X
        PHA
        LDA BPT
        LDX BPT+1
        JSR bfin
        PLA
        TAX
        PLA
        JSR ejsr
        JSR knone
        JMP exl
; bside: the value just read kept (BPT where; a REAL: LTY, LAD), the
; operator passed, the right one's code, of level A and up. bcomma: both
; of a function's, after the comma
bcomma: LDA #','
        CMP TOK
        BEQ bsi0
        JMP synerr
bsi0:   LDA #1
bside:  STA EXL
        JSR next
        LDA CP
        STA BPT
        LDA CP+1
        STA BPT+1
.ifdef FREAL
        LDA ETYP
        BEQ bsi1
        JSR rbinl
        JMP bsi3
bsi1:   LDX LKIND               ; (an integer; 1 a constant, 3 below 0)
        CPX #L_CONST
        BNE bsi2
        LDA CNEG
        SEC
        ROL
bsi2:   STA LTY
.endif
        JSR epush
bsi3:   LDX #BSTN-1
bsi4:   LDA BPT,X
        PHA
        DEX
        BPL bsi4
        LDA EXL
        JSR ex
        LDX #0
bsi5:   PLA
        STA BPT,X
        INX
        CPX #BSTN
        BNE bsi5
        RTS
; eneg: the value's sign changed (a constant's where it stands)
eneg:
.ifdef FREAL
        LDA ETYP
        BEQ eng1
        LDX #TY_NEG
        JSR ejty
        LDA #L_NONE
        STA LKIND
        RTS
eng1:
.endif
        LDA LKIND
        CMP #L_CONST
        BNE eng2
        LDA LSTART
        STA Z2
        LDA LSTART+1
        STA Z2+1
        LDY #3
        LDA (Z2),Y
        TAX
        LDY #1
        LDA (Z2),Y
        JSR rt_neg
        LDY #1
        STA (Z2),Y
        TXA
        LDY #3
        STA (Z2),Y
.ifdef FREAL
        LDA CNEG
        EOR #1
        STA CNEG
.endif
        RTS
eng2:   LDA #<rt_neg
        LDX #>rt_neg
        JSR ejsr
        JMP knone
; the operators: the token, the level, the integers' routine; their numbers
OPN4   = 52                     ; (4 bytes each)
O_SUB  = 1
O_EQ   = 3
O_DIV  = 9
O_POW  = 10
O_AND4 = 44
O_MOD  = 13                     ; (functions of two: real.asm's rops)
O_MIN  = 14
O_MAX  = 15
O_SIGN = 16
O_ATAN2 = 17
optab:  .byte '+',5
        .word rt_add
        .byte '-',5
        .word rt_sub
        .byte '*',6
        .word rt_mul
        .byte T_EQ,4
        .word rt_eq
        .byte T_NE,4
        .word rt_ne
        .byte T_LT,4
        .word rt_lt
        .byte T_LE,4
        .word rt_le
        .byte T_GT,4
        .word rt_gt
        .byte T_GE,4
        .word rt_ge
        .byte '/',6
        .word rt_div
        .byte T_POW,7
        .word rt_pow
        .byte T_AND,2
        .word rt_land
        .byte T_OR,1
        .word rt_lor
.ifdef FREAL
; e_int: an expression where only an integer will do: a REAL cut to one;
; etruth: a REAL's sign, for IF and the logical ones
e_int:  JSR e_or
wantint: LDA ETYP
        BEQ wni9
        JSR trlc
        LDA #<rl_f2i
        LDX #>rl_f2i
wni1:   JSR ejsr
        JMP knone
etruth: LDA ETYP
        BEQ wni9
        ASL
        BMI etr1
        LDA #<rl_sgn
        LDX #>rl_sgn
        BNE wni1
etr1:   JMP tyerr
wni9:   RTS
.else
e_int = e_or
.endif

e_prim: LDA TOK
        CMP #T_NUM
        BNE ep1
        LDA TOKV
        LDX TOKV+1
ep0:    LDY CP
        STY LSTART
        LDY CP+1
        STY LSTART+1
        JSR e_ldc
        JSR knone
        STA CNEG
        LDA #L_CONST
        STA LKIND
        JMP next
ep1:    CMP #T_TRUE
        BNE ep2
        LDA #1
        LDX #0
        BEQ ep0
ep2:    CMP #T_FALSE
        BNE ep3
        LDA #0
        TAX
        BEQ ep0
ep3:    CMP #'('
        BNE ep4
        JSR next
        LDA ARGCTX
        PHA
        LDA #0
        STA ARGCTX
        JSR e_or
.ifdef FREAL
        LDA TOK                 ; (1.5, -2.0)
        CMP #','
        BNE ep3a
        BIT CUSED
        BVS ep3b
        JSR cerr
        .byte "NO COMPLEX DECLARED",0
ep3b:   JSR cpair
ep3a:
.endif
        PLA
        STA ARGCTX
        JMP rparen
ep4:
.ifdef FREAL
        CMP #T_REAL
        BNE ep5
        JSR econst
        JMP next
ep5:
.endif
        CMP #T_ID
        BEQ e_id
        JMP synerr

e_id:   JSR peekparen
        LDA #0
        ROL
        STA PAREN
        JSR findloc
        BCS ei1
        LDA PAREN
        BEQ ei0
        JMP e_call
ei0:    JSR newvar
ei1:
.ifdef FREAL
        JSR symtyp
        STA ETYP
        STA ECTY
        JSR symkind
        LDX ETYP
        BEQ ei1b
        CMP #K_DVAR+1
        BCS ei3
        JMP rid
ei1b:
.else
        JSR symkind
.endif
        CMP #K_VAR
        BNE ei2
        LDA PAREN
        BEQ ei1a
.ifdef FREAL
        LDA RUSED               ; (INTEGER F, then F(X): a function)
        BEQ ei1c
        JMP e_calld
ei1c:
.endif
        JMP notarr
ei1a:   JSR symaddr
        STA LADDR
        STX LADDR+1
        LDY CP
        STY LSTART
        LDY CP+1
        STY LSTART+1
        JSR e_ldv
        LDA #L_SCALAR
        STA LKIND
        JMP next
ei2:    CMP #K_DVAR
        BNE ei3
        LDA PAREN
        BEQ ei2a
        JMP notarr
ei2a:   JSR symaddr
        JSR e_ldv
        JSR ejld
        JMP next
ei3:    JSR next
        LDA TOK
        CMP #'('
        BEQ ei5
        LDA ARGCTX
        BEQ ei3s
        LDA TOK
        CMP #','
        BEQ ei4
        CMP #')'
        BEQ ei4
ei3s:   JMP synerr
ei4:    JSR symkind
        CMP #K_ARR
        BNE ei4d
        JSR symaddr
        JSR e_ldc
        JMP ei4e
ei4d:   JSR symaddr
        JSR e_ldv
ei4e:   LDA #L_ADDR
        STA LKIND
        RTS
ei5:    JSR subscr
.ifdef FREAL
        JSR symtyp
        STA ETYP
        BEQ ejld
        LDX #TY_LDX
        JSR ejty
        JMP ejl2
.endif
ejld:   LDA #<rt_ld
        LDX #>rt_ld
        JSR ejsr
ejl2:   LDA #L_IND
        STA LKIND
        RTS

; TOK = '(' ; SYM = array. Emits code leaving element address in A/X.
subscr: LDA SYM
        PHA
        LDA SYM+1
        PHA
        LDA ARGCTX
        PHA
        LDY #9                  ; (0.18) N1: a 2-D array's first dimension
        LDA (SYM),Y
        PHA
        LDA #0
        STA ARGCTX
        JSR next
        JSR e_int
        PLA
        PHA
        BEQ sb0
        LDA #','                ; B(I,J), column-major: AX = I, ARG = J
        JSR expect
        JSR epush
        JSR e_int
        JSR bfpop
sb0:    LDA #')'
        JSR expect
        PLA
        STA SBN1
        PLA
        STA ARGCTX
        PLA
        STA SYM+1
        PLA
        STA SYM
        JSR symkind
        LDX SBN1
        BEQ sb0a
        CMP #K_ARR
        BNE sb0b
.ifdef FREAL
        JSR symtyp              ; (a REAL one's has none)
        BNE sb0b
.endif
        JSR symaddr             ; an array's own: its column table (rt_ea2)
        STA TMPW
        STX TMPW+1
        LDA #$A0
        JSR eb
        LDA TMPW
        JSR eb
        LDA #$84
        JSR eb
        LDA #PTR
        JSR eb
        LDA #$A0
        JSR eb
        LDA TMPW+1
        JSR eb
        LDA #$84
        JSR eb
        LDA #PTR+1
        JSR eb
        LDA #<rt_ea2
        LDX #>rt_ea2
        JMP ejsr
sb0b:   LDA #$A0                ; a dummy: I + (J-1)*N1, as 1-D
        JSR eb
        LDA SBN1
        JSR eb
        LDA #<rt_ix2
        LDX #>rt_ix2
        JSR ejsr
        JSR symkind
sb0a:   CMP #K_ARR
        BNE sb1
        JSR symaddr
        JSR e_argc
        JMP sb2
sb1:    JSR symaddr
        JSR e_argv
sb2:
.ifdef FREAL
        JSR symtyp
        BEQ sb2r
        LDX #TY_EA
        JMP ejty
sb2r:
.endif
        LDA #<rt_ea
        LDX #>rt_ea
        JMP ejsr

; NAME( ... ) in an expression that is not an array: intrinsic or user function
e_call:
.ifdef FREAL
        LDA #$FF
        STA ECTY
e_calld:                        ; (ECTY: its type, declared here)
.endif
        LDA #<ifuntab
        STA Z0
        LDA #>ifuntab
        STA Z0+1
        JSR lookup
.ifdef FREAL
        BCS ec_in
        JSR pfind               ; the program's own before the new ones
        BCS ec_usr
        JSR rneed
        LDA #<rfuntab
        STA Z0
        LDA #>rfuntab
        STA Z0+1
        JSR lookup
        BCS ec_rl
        BIT CUSED
        BVC ec_usr
        JMP cfind
ec_rl:  JMP rintr
.else
        BCS ec_in
.endif
ec_usr: JMP ec_user
ec_in:
        LDA ARGCTX
        PHA
        LDY #0
        STY ARGCTX
        LDA (Z0),Y              ; how many, and rops' number * 4 (0: integers)
        PHA
        INY
        INY
        LDA (Z0),Y
        PHA
        DEY
        LDA (Z0),Y
        PHA
        JSR next
        JSR next
        PLA
        STA ICA
        PLA
        STA ICA+1
        PLA
        BEQ ec0
        PHA                     ; (kept while the arguments are read)
        LDA ICA+1
        PHA
        LDA ICA
        PHA
        JSR e_or
        JSR ecint
        AND #2
        BEQ ec1
        JSR bcomma
        JSR ecint
.ifdef FREAL
        LDA ETYP
        ORA LTY
        BPL ec2
        PLA
        PLA
        PLA
        LSR
        LSR
        JSR rbin
        JMP ec9
ec2:
.endif
        JSR bfpop
ec1:    PLA
        STA ICA
        PLA
        STA ICA+1
        PLA
.ifdef FREAL
        LDA ETYP
        BEQ ec0
        LDX #TY_ABS             ; (ABS of a REAL)
        JSR ejty
        JSR rres
        JMP ec9
.endif
ec0:    LDA ICA
        LDX ICA+1
        JSR ejsr
        JSR knone
ec9:    PLA
        STA ARGCTX
        JMP rparen
; ecint: A how many of the function whose arguments are read (on the stack,
; under its address); one of integers only: the argument made one
ecint:  TSX
        LDA $0105,X
.ifdef FREAL
        CMP #4
        BCS eci1
        JSR wantint
        TSX
        LDA $0105,X
eci1:
.endif
        RTS
ec_user: LDA #2
        JSR findproc
        PHA
.ifdef FREAL
        LDA #0
        STA FTYP
        LDA RUSED
        BEQ ecu1
        JSR rftyp
ecu1:   LDA FTYP
        PHA
.endif
        JSR next
        JSR callargs
.ifdef FREAL
        PLA
        STA FTYP
.endif
        PLA
        JSR fincall
.ifdef FREAL
        JSR knone
        LDA FTYP
        STA ETYP
        RTS
.else
        JMP knone
.endif

; parse ( args ) of a user procedure; pushes each argument address at run time
callargs: LDA #0
        STA NARGS
        STA ATM
        STA ATC
        LDA TOK
        CMP #'('
        BNE ca9
        JSR next
        LDA TOK
        CMP #')'
        BEQ ca8
ca1:    LDA NARGS
        CMP #8
        BCC ca2
        JMP argerr
ca2:    PHA
.ifdef FREAL
        LDA ATM
        PHA
        LDA ATC
        PHA
        JSR onearg
        PLA
        STA ATC
        PLA
        STA ATM
        LDA ETYP
        ASL
        ROL ATM
        ASL
        ROL ATC
.else
        JSR onearg
.endif
        PLA
        CLC
        ADC #1
        STA NARGS
        LDA TOK
        CMP #','
        BNE ca7
        JSR next
        JMP ca1
ca7:    LDA #')'
        JMP expect
ca8:    JSR next
ca9:    RTS
onearg: LDA CP
        PHA
        LDA CP+1
        PHA
        LDA #1
        STA ARGCTX
        JSR e_or
        LDA #0
        STA ARGCTX
        PLA
        STA Z2+1
        PLA
        STA Z2
        LDA LKIND
        CMP #L_SCALAR
        BNE oa2
        LDA LSTART
        CMP Z2
        BNE oa3
        LDA LSTART+1
        CMP Z2+1
        BNE oa3
        JSR bfcp
        LDA LADDR
        LDX LADDR+1
        JSR e_ldc
        JMP epush
oa2:    CMP #L_IND
        BNE oa4
        SEC
        LDA CP
        SBC #3
        STA CP
        BCS oa2a
        DEC CP+1
oa2a:   JMP epush
oa4:    CMP #L_ADDR
        BEQ oa2a
oa3:
.ifdef FREAL
        LDA ETYP
        BEQ oa5
        JMP ronea
oa5:
.endif
        JSR alloc2
        LDA TMPW
        PHA
        LDA TMPW+1
        PHA
        TAX
        LDA TMPW
        JSR e_stv
        PLA
        TAX
        PLA
        JSR e_ldc
        JMP epush
; A = proc index, NARGS = count: check, pop args into ARGV, emit JSR
fincall: STA FPI
        JSR procptr
        LDY #9
        LDA (Z1),Y
        CMP #$FF
        BNE fc1
        LDA NARGS
        STA (Z1),Y
        JMP fc2
fc1:    CMP NARGS
        BEQ fc2
        JMP argerr
fc2:
.ifdef FREAL
        LDA RUSED
        BEQ fc2a
        JSR rmask
fc2a:
.endif
        LDA NARGS
        STA FCI
fc3:    LDA FCI
        BEQ fc4
        DEC FCI
        LDA FCI
        ASL
        CLC
        ADC #<ARGV
        STA TMPW
        LDA #$68
        JSR eb
        LDA #$8D
        JSR eb
        LDA TMPW
        CLC
        ADC #1
        LDX #>ARGV
        JSR ew
        LDA #$68
        JSR eb
        LDA #$8D
        JSR eb
        LDA TMPW
        LDX #>ARGV
        JSR ew
        JMP fc3
fc4:    LDA FPI
        JSR procptr
        LDY #8
        LDA (Z1),Y
        TAX
        DEY
        LDA (Z1),Y
        BNE fc5
        CPX #0
        BNE fc5
        LDA #$20
        JSR eb
        JSR addpfix
        LDA #0
        TAX
        JMP ew
fc5:    JMP ejsr

; ===================================================================
; compiler driver
; ===================================================================
compile: TSX
        STX CSP
        JSR rt_prs              ; (0.20, the user: "language compilers should say
        .byte "COMPILING...",0  ;  \"compiling...\" when compiling")
        JSR pginit
        LDA TIME+2
        STA PGT
        LDA TIME+1
        STA PGT+1
.ifdef FBANK1
        JSR s1out               ; (0.24) the source to bank 1, the room ours
.endif
        LDA #0
        STA NPROC
        STA NPFIX
        STA UNIT
        STA MAINSET
        STA NDATA
        STA NTAB2
        STA INLIF
        STA ARGCTX
        STA CURLINE
        STA CURLINE+1
        STA DCLT
.ifdef FREAL
        STA RUSED
        STA CUSED
        LDA #<CTABS
        STA KP
        STA KTOP
        LDA #>CTABS
        STA KP+1
        STA KTOP+1
        JSR prescan
.endif
        JSR clrunit
        LDA #<OBJ
        STA CP
        LDA #>OBJ
        STA CP+1
        LDA #<DATATOP
        STA DP
        LDA #>DATATOP
        STA DP+1
        LDA #<rt_init
        LDX #>rt_init
        JSR ejsr
        LDA #0
        TAX
        JSR ew
        LDA #0                  ; (0.15) the code's end, for FRE()
        TAX
        JSR ew
        LDA #0
        TAX
        JSR ejmp
.ifdef FREAL
        BIT CUSED               ; (COMPLEX's routines are there: cneed)
        BVC cp0
        LDA #<CXTOP
        STA CP
        LDA #>CXTOP
        STA CP+1
cp0:
.endif
.ifdef FBANK1
        LDA #<SRC1              ; (0.24) a line at a time from bank 1
        STA LP
        LDA #>SRC1
        STA LP+1
cp1:    JSR s1line
        LDA FLBUF
        BEQ cp9
        LDA FLBUF+1
        STA CURLINE
        LDA FLBUF+2
        STA CURLINE+1
        LDA #<FLBUF+3
        STA TP
        LDA #>FLBUF+3
        STA TP+1
        JSR cline
        CLC
        LDA LP
        ADC FLBUF
        STA LP
        BCC cp1
        INC LP+1
        JMP cp1
.else
        JSR lpfirst
cp1:    JSR lpline
        BEQ cp9
        JSR cline
        JSR lpnext
        JMP cp1
.endif
cp9:    LDA UNIT
        BEQ cp10
        JSR endunit
cp10:   LDA MAINSET
        BNE cp11
        JSR cerr
        .byte "NO PROGRAM",0
cp11:   LDA #0
        STA FPI
cp12:   LDA FPI
        CMP NPROC
        BEQ cp14
        JSR procptr
        LDY #7
        LDA (Z1),Y
        INY
        ORA (Z1),Y
        BNE cp13
        JSR rt_prs
        .byte 13,"?UNDEFINED ",0
        LDY #0
cpu5:   LDA (Z1),Y
        BEQ cpu6
        STY CY
        JSR CHROUT
        LDY CY
        INY
        CPY #6
        BNE cpu5
cpu6:   LDA #13
        JSR CHROUT
        LDX CSP
        TXS
        SEC
        RTS
cp13:   INC FPI
        JMP cp12
cp14:   JSR cdata               ; (0.18) DATA's values first
        JSR room
        LDA DP
        STA OBJ+3
        LDA DP+1
        STA OBJ+4
        LDA CP
        STA OBJ+5
        LDA CP+1
        STA OBJ+6
; COMPILING... 57 LINES, 1.2 S
        JSR pglines
        LDA #','
        JSR CHROUT
        LDX #0                  ; X: the seconds
        SEC
        LDA TIME+2
        SBC PGT
        TAY
        LDA TIME+1
        SBC PGT+1
        STA PGY
cpt1:   TYA
        SEC
        SBC #60
        STA PGX
        LDA PGY
        SBC #0
        BCC cpt2
        STA PGY
        LDY PGX
        INX
        BNE cpt1
cpt2:   STY PGX
        TXA
        LDX #0
        JSR rt_pri
        LDA #'.'
        JSR CHROUT
        LDA PGX
        LDX #'0'-1
        SEC
cpt3:   INX
        SBC #6
        BCS cpt3
        TXA
        JSR CHROUT
        JSR rt_prs
        .byte " S",13,0
        CLC
        RTS

.ifdef FREAL
; lpfirst, lpnext: LP the program's first line, the next one; lpline: that
; line's number (CURLINE) and text (TP); Z set: none
lpfirst: LDA #<SRC
        STA LP
        LDA #>SRC
        STA LP+1
        RTS
lpnext: LDY #0
        CLC
        LDA LP
        ADC (LP),Y
        STA LP
        BCC lpl9
        INC LP+1
lpl9:   RTS
lpline: LDY #0
        LDA (LP),Y
        BEQ lpl9
        INY
        LDA (LP),Y
        STA CURLINE
        INY
        LDA (LP),Y
        STA CURLINE+1
        CLC
        LDA LP
        ADC #3
        STA TP
        LDA LP+1
        ADC #0
        STA TP+1                ; (not 0)
        RTS
; prescan: before the first line: is REAL declared anywhere (rneed), and the
; functions of the program, REAL FUNCTION F's type known where F is called
prescan: JSR lpfirst
psc1:   JSR lpline
        BEQ lpl9
        LDY #0
psc2:   LDA (TP),Y              ; the first word (a label before it)
        INY
        CMP #32
        BEQ psc2
        CMP #48
        BCC psc8
        CMP #58
        BCC psc2
        JSR isletter
        BCC psc8
        JSR next
        LDA TOK
        CMP #T_NUM
        BNE psc3
        JSR next
psc3:   LDX #0
        STX DCLT
        LDA #<s_impl
        LDX #>s_impl
        JSR chkname
        BCC psc4
psci:   JSR next                ; IMPLICIT: REAL, COMPLEX anywhere in it
        LDA TOK
        BEQ psc8
        JSR ptype
        JMP psci
psc4:   JSR ptype
        BCS psc6
psc5:   LDA #<s_int
        LDX #>s_int
        JSR chkname
        BCC psc7
        LDA #$10                ; (known)
psc6:   STA DCLT
        JSR next
psc7:   LDA #<s_func
        LDX #>s_func
        JSR chkname
        BCC psc8
        JSR next
        LDA TOK
        CMP #T_ID
        BNE psc8
        LDA #2
        JSR findproc
        LDA DCLT
        LDY #10
        STA (Z1),Y
psc8:   JSR lpnext
        LDA #0
        STA DCLT
        JMP psc1
; ptype: C set: REAL or COMPLEX, wanted; A what says it is known
ptype:  LDA #<s_cplx
        LDX #>s_cplx
        JSR chkname
        BCC pty1
        JSR cneed
        LDA #$D0
        SEC
        RTS
pty1:   LDA #<s_real
        LDX #>s_real
        JSR chkname
        BCC pty9
        JSR rneed
        LDA #$90
        SEC
pty9:   RTS
.endif
cline:  JSR pgstep
        LDY #0
        LDA (TP),Y
        CMP #'*'
        BEQ clr
        CMP #'C'
        BNE cl2
        INY
        LDA (TP),Y
        BEQ clr
        CMP #32
        BEQ clr
cl2:    LDA #0
        STA CURLAB
        STA CURLAB+1
        JSR next
        LDA TOK
        BEQ clr
        CMP #T_NUM
        BNE cl3
        LDA TOKV
        STA CURLAB
        LDA TOKV+1
        STA CURLAB+1
        JSR ensureunit
        JSR deflab
        JSR next
        LDA TOK
        BEQ cl4
cl3:    JSR stmt
cl4:    LDA TOK
        BEQ cl5
        JMP synerr
cl5:    JSR lclose
room:   LDA CP                  ; the code below the variables
        CMP DP
        LDA CP+1
        SBC DP+1
.ifdef FREAL
        BCS clo
        LDA CP                  ;  and the tables
        CMP KP
        LDA CP+1
        SBC KP+1
.endif
        BCC clr
clo:    JMP oom
clr:    RTS

stmt:   LDA TOK
        CMP #T_ID
        BEQ st1
        JMP synerr
st1:    LDX #10
st2:    LDA NAME,X
        STA SNAME,X
        DEX
        BPL st2
        LDA #<kwtab
        STA Z0
        LDA #>kwtab
        STA Z0+1
        JSR lookup
        LDA #0
        ROL
        STA KWF0
        LDY #0
        LDA (Z0),Y
        STA KWH
        INY
        LDA (Z0),Y
        STA KWH+1
        INY
        LDA (Z0),Y
        STA KWFL
        JSR next
        LDA TOK
        CMP #'='
        BEQ st_asg
        LDA KWF0
        BEQ st3
        LDA KWFL
        AND #2
        BEQ st4
        LDA INLIF
        BEQ st4
        JMP synerr
st4:    LDA KWFL
        AND #1
        BNE st5
        JSR ensureunit
st5:    JMP (KWH)
st3:    LDA TOK
        CMP #'('
        BEQ st_asg
        JMP synerr
st_asg: JSR sn2n
        JSR ensureunit
        JSR lv_prep
        LDA #'='
        JSR expect
        JSR e_or
        JMP lstore
sn2n:   LDX #10
sn2a:   LDA SNAME,X
        STA NAME,X
        DEX
        BPL sn2a
        RTS
n2sn:   LDX #10
n2sa:   LDA NAME,X
        STA SNAME,X
        DEX
        BPL n2sa
        RTS

ensureunit: LDA UNIT
        BEQ begmain
        RTS
begmain: LDA MAINSET
        BEQ bm1
        JMP rederr
bm1:    LDA #1
        STA MAINSET
        STA UNIT
        JSR clrunit
        LDA CP
        STA OBJ+8
        LDA CP+1
        STA OBJ+9
        RTS

endunit: LDA NCTL
        BEQ eu1
        JMP blkerr
eu1:    JSR emitret
        LDX #0
        LDY NLFIX
eu2:    CPY #0
        BEQ eu4
        LDA LFIX,X
        ORA LFIX+1,X
        BEQ eu3
        JSR cerr
        .byte "UNDEF'D STATEMENT",0
eu3:    INX
        INX
        INX
        INX
        DEY
        JMP eu2
eu4:
.ifdef FREAL
        LDA UNIT
        CMP #2
        BCC eu5
        LDA RUSED
        BEQ eu5
        JSR rendu
eu5:
.endif
        LDA #0
        STA UNIT
        RTS
emitret: LDA UNIT
        CMP #1
        BNE er1
        LDA #<rt_stop
        LDX #>rt_stop
        JMP ejmp
er1:    CMP #3
        BNE er2
.ifdef FREAL
        LDA LOCSYM+6            ; (the result, its first name)
        AND #$C0
        BEQ er3
        STA ETYP
        LDA UNITRES
        STA LADDR
        LDA UNITRES+1
        STA LADDR+1
        LDA #L_RVAR
        STA LKIND
        JSR eload
        JMP er2
er3:
.endif
        LDA UNITRES
        LDX UNITRES+1
        JSR e_ldv
er2:    LDA #$60
        JMP eb

; ---------------- assignment targets ----------------
lv_prep: JSR findloc
        BCS lp1
        LDA TOK
        CMP #'('
        BNE lp0
        JMP notarr
lp0:    JSR newvar
lp1:
.ifdef FREAL
        JSR symtyp
        STA LVT
.endif
        JSR symkind
        CMP #K_VAR
        BNE lp2
        LDA #1
lp1a:   STA LVK
        LDA TOK
        CMP #'('
        BNE lp1b
        JMP notarr
lp1b:   JSR symaddr
        STA LVA
        STX LVA+1
        RTS
lp2:    CMP #K_DVAR
        BNE lp3
        LDA #2
        BNE lp1a
lp3:    LDA TOK
        CMP #'('
        BEQ lp4
        JMP synerr
lp4:    JSR subscr
        JSR epush
        LDA #3
        STA LVK
        RTS
lstore:
.ifdef FREAL
        LDA LVT
        BEQ lst0
        JMP rstore
lst0:   JSR wantint
.endif
        LDA LVK
        CMP #1
        BNE lst2
        LDA LVA
        LDX LVA+1
        JMP e_stv
lst2:   CMP #2
        BNE lst3
        JSR eseq
        .byte 4,$85,$FB,$86,$FC
        LDA #$AD
        JSR eb
        LDA LVA
        LDX LVA+1
        JSR ew
        LDA #$85
        JSR eb
        LDA #PTR
        JSR eb
        LDA #$AD
        JSR eb
        LDA LVA
        STA TMPW
        LDA LVA+1
        STA TMPW+1
        JSR tmpw1
        JSR ew
        LDA #$85
        JSR eb
        LDA #PTR+1
        JSR eb
        JMP ejst
lst3:   JSR eseq
        .byte 10,$85,$FB,$86,$FC,$68,$85,$FE,$68,$85,$FD
ejst:   LDA #<rt_st
        LDX #>rt_st
        JMP ejsr
lvid:   JSR n2sn
        JSR next
        JSR sn2n
        JMP lv_prep

; ===================================================================
; statements
; ===================================================================
h_cont: RTS
h_impl:
.ifdef FREAL
        LDA RUSED               ; (no REAL: nothing to say)
        BEQ him1
        LDA #<s_none
        LDX #>s_none
        JSR chkname
        BCS him1
        JMP rimpl
.else
        LDA #<s_real
        LDX #>s_real
        JSR chkname
        BCS noreal
.endif
him1:   JMP skiprest
.ifndef FREAL
h_real:
noreal: JSR cerr
        .byte "NO REAL ON THE C128 YET",0
.endif
h_stop: LDA #<rt_stop
        LDX #>rt_stop
        JMP ejmp
h_return: JMP emitret

h_program: LDA UNIT
        BEQ hpg1
        JMP synerr
hpg1:   JSR skiprest
        JMP begmain

h_sub:  LDA #1
        BNE hproc
h_func: LDA #2
hproc:  STA HPK
        LDA UNIT
        BEQ hp0
        JMP synerr
hp0:    LDA TOK
        CMP #T_ID
        BEQ hp0a
        JMP synerr
hp0a:   LDA HPK
        JSR findproc
        STA FPI
        LDY #7
        LDA (Z1),Y
        INY
        ORA (Z1),Y
        BEQ hp1
        JMP rederr
hp1:    LDA FPI
        STA UPROC
        LDY #7
        LDA CP
        STA (Z1),Y
        INY
        LDA CP+1
        STA (Z1),Y
        JSR patchpfix
        JSR clrunit
        LDA HPK
        CLC
        ADC #1
        STA UNIT
        CMP #3
        BNE hp2
        JSR findloc
        JSR newvar
        JSR symaddr
        STA UNITRES
        STX UNITRES+1
hp2:    LDA DCLT
        STA FUNX
        LDA #0
        STA DCLT
        STA NARGS
        JSR next
        LDA TOK
        CMP #'('
        BEQ hp2a
        JMP hp9
hp2a:   JSR next
        LDA TOK
        CMP #')'
        BNE hp3
        JMP hp8
hp3:    LDA TOK
        CMP #T_ID
        BEQ hp3a
        JMP synerr
hp3a:   LDA NARGS
        CMP #8
        BCC hp3b
        JMP argerr
hp3b:   JSR findloc
        BCC hp4
        JMP rederr
hp4:    JSR alloc2
.ifdef FREAL
        JSR ntype
        ORA #K_DVAR
.else
        LDA #K_DVAR
.endif
        JSR addloc
        LDA NARGS
        ASL
        CLC
        ADC #<ARGV
        STA AV
        JSR symaddr
        STA SL
        STX SL+1
        LDA #$AD
        JSR eb
        LDA AV
        LDX #>ARGV
        JSR ew
        LDA #$8D
        JSR eb
        LDA SL
        LDX SL+1
        JSR ew
        LDA #$AD
        JSR eb
        LDA AV
        CLC
        ADC #1
        LDX #>ARGV
        JSR ew
        LDA #$8D
        JSR eb
        LDA SL
        CLC
        ADC #1
        LDX SL+1
        BCC hp5
        INX
hp5:    JSR ew
        INC NARGS
        JSR next
        LDA TOK
        CMP #','
        BNE hp7
        JSR next
        JMP hp3
hp7:    LDA #')'
        JSR expect
        JMP hp9
hp8:    JSR next
hp9:    LDA FPI
        JSR procptr
        LDY #9
        LDA (Z1),Y
        CMP #$FF
        BEQ hp10
        CMP NARGS
        BEQ hp11
        JMP argerr
hp10:   LDA NARGS
        STA (Z1),Y
hp11:   RTS

.ifdef FREAL
h_cplx: JSR cneed
        LDA #$C0
        BNE hi0
h_real: JSR rneed
        LDA #$80
        BNE hi0
h_int:  LDA #1
hi0:    STA DCLT
        LDA #<s_func
.else
h_int:  LDA #<s_func
.endif
        LDX #>s_func
        JSR chkname
        BCC hi1
        JSR next
        JMP h_func
hi1:    JSR ensureunit
        LDA TOK
        CMP #':'
        BNE hdecl
        JSR next
        LDA #':'
        JSR expect
hdecl:
hd1:    LDA TOK
        CMP #T_ID
        BEQ hd2
        JMP synerr
hd2:    JSR declname
        LDA TOK
        CMP #','
        BNE hd9
        JSR next
        JMP hd1
hd9:    LDA #0
        STA DCLT
        RTS
h_dim:  JMP hdecl

; DATA A /1, 2, -3/, N /5/ (0.18): initial values, set once before the main
; program starts (cdata). The block is jumped over where it stands: the
; item's address - 3, the bytes + 2, the values (rt_data).
h_data: LDA TOK
        CMP #T_ID
        BEQ hda0
        JMP synerr
hda0:
        JSR findloc
        BCS hda1
        JSR newvar
hda1:
.ifdef FREAL
        JSR symtyp
        STA LVT
.endif
        JSR symkind
        CMP #K_VAR
        BEQ hda2
        CMP #K_ARR
        BEQ hda2
        JMP rederr
hda2:   LDA NDATA
        CMP #16
        BCC hda3
        JMP toomany
hda3:   ASL
        STA DIX
        INC NDATA
        LDA #$4C                ; JMP over the block (patched at its end)
        JSR eb
        LDA CP
        STA DJMP
        LDA CP+1
        STA DJMP+1
        JSR ew                  ; (the JMP's address, any for now)
        LDX DIX
        LDA CP                  ; the block
        STA DLIST,X
        LDA CP+1
        STA DLIST+1,X
        JSR symaddr
        SEC
        SBC #3
        BCS hda4
        DEX
hda4:   JSR ew
        LDA CP
        STA DCNTP
        LDA CP+1
        STA DCNTP+1
        LDA #2
        STA DCNT
        JSR eb
        JSR next
        LDA #'/'
        JSR expect
hda5:   LDA #0
        STA DNEG
        LDA TOK
        CMP #'-'
        BNE hda6
        INC DNEG
        JSR next
hda6:
.ifdef FREAL
        LDA RUSED
        BEQ hda6a
        BIT LVT
        BVC hda6b
        JSR cdat
        JMP hda7b
hda6b:  JSR rdat
        JMP hda7b
hda6a:
.endif
        LDA TOK
        CMP #T_NUM
        BNE hda8
        LDA TOKV
        LDX TOKV+1
        LDY DNEG
        BEQ hda7
        JSR rt_neg
hda7:   JSR ew
        LDA #2
hda7b:  CLC
        ADC DCNT
        STA DCNT
        CMP #252
        BCC hda7a
        JMP toomany
hda7a:  JSR next
        LDA TOK
        CMP #','
        BNE hda9
        JSR next
        JMP hda5
hda8:   JMP synerr
hda9:   LDA #'/'
        JSR expect
        LDA DCNTP
        STA Z2
        LDA DCNTP+1
        STA Z2+1
        LDY #0
        LDA DCNT
        STA (Z2),Y
        LDA DJMP
        STA Z2
        LDA DJMP+1
        STA Z2+1
        LDA CP                  ; the JMP past the block
        STA (Z2),Y
        INY
        LDA CP+1
        STA (Z2),Y
        LDA TOK
        CMP #','
        BNE hda10
        JSR next
        JMP h_data
hda10:  RTS
; at the end of the compile: LDA/LDX/JSR rt_data for each DATA block, then
; JMP to the main program, which now starts here
cdata:  LDA NDATA
        ORA NTAB2
.ifdef FREAL
        ORA RUSED
.endif
        BNE cdt9a
        RTS
cdt9a:
        LDA OBJ+8
        STA DSZ
        LDA OBJ+9
        STA DSZ+1
        LDA CP
        STA OBJ+8
        LDA CP+1
        STA OBJ+9
.ifdef FREAL
        LDA RUSED
        BEQ cdt1a
        JSR rcdata
cdt1a:
.endif
        LDX #0
        LDA NTAB2
        BEQ cdt0
cdt2:   STX DLY                 ; LDA #N1 STA ARG LDY #N2 LDA #<A LDX #>A
        LDA #$A9                ; JSR rt_tab2, each 2-D array
        JSR eb
        LDX DLY
        LDA TAB2L+2,X
        JSR eb
        LDA #$85
        JSR eb
        LDA #ARG
        JSR eb
        LDA #$A0
        JSR eb
        LDX DLY
        LDA TAB2L+3,X
        JSR eb
        LDA #$A9
        JSR eb
        LDX DLY
        LDA TAB2L,X
        JSR eb
        LDA #$A2
        JSR eb
        LDX DLY
        LDA TAB2L+1,X
        JSR eb
        LDA #<rt_tab2
        LDX #>rt_tab2
        JSR ejsr
        LDA DLY
        CLC
        ADC #4
        TAX
        DEC NTAB2
        BNE cdt2
        LDX #0
cdt0:   LDA NDATA
        BEQ cdt8
cdt1:   STX DLY
        LDA #$A9
        JSR eb
        LDX DLY
        LDA DLIST,X
        JSR eb
        LDA #$A2
        JSR eb
        LDX DLY
        LDA DLIST+1,X
        JSR eb
        LDA #<rt_data
        LDX #>rt_data
        JSR ejsr
        LDX DLY
        INX
        INX
        DEC NDATA
        BNE cdt1
cdt8:   LDA DSZ
        LDX DSZ+1
        JMP ejmp
cdt9:   RTS

declname: JSR findloc
        LDA #0
        ROL
        STA DNF
        JSR next
        LDA TOK
        CMP #'('
        BEQ dn2
        LDA DNF
        BNE dn1
        JMP newvar
dn1:
.ifdef FREAL
        LDA RUSED
        BEQ dn1a
        LDA DCLT
        BEQ dn1a
        JMP rdcl
dn1a:
.endif
        RTS
dn2:    LDA DNF
        BEQ dn5
        JSR symkind
        CMP #K_DVAR
        BEQ dn3
        JMP rederr
dn3:
.ifdef FREAL
        LDA DCLT                ; (DIMENSION: its type as it was)
        BNE dn3a
        JSR symtyp
dn3a:   AND #$C0
        ORA #K_DARR
.else
        LDA #K_DARR
.endif
        LDY #6
        STA (SYM),Y
        JSR next                ; (0.18) A(N1,...): a 2-D dummy array, N1 a number
        LDA TOK
        CMP #T_NUM
        BNE dn4a
        LDA TOKV
        STA DSZ
        LDA TOKV+1
        STA DSZ+1
        JSR next
        LDA TOK
        CMP #','
        BNE dn4a
        LDA DSZ+1
        BNE dn3f
        LDA DSZ
        BEQ dn3f
        LDY #9
        STA (SYM),Y
dn4:    JSR next
        LDA TOK
        BNE dn4a
        JMP synerr
dn3f:   JMP oom
dn4a:   CMP #')'
        BNE dn4
        JMP next
dn5:    JSR next
        LDA TOK
        CMP #T_NUM
        BEQ dn6
dn8:    JMP synerr
dn3e:   JMP oom
dn6:    LDA TOKV
        STA DSZ
        LDA TOKV+1
        STA DSZ+1
        CMP #$40
        BCS dn3e
        LDA #0
        STA DN1
        JSR next
        LDA TOK                 ; (0.18) B(N1,N2): 2-D, N1 up to 255
        CMP #','
        BNE dn7
        LDA DSZ+1
        BNE dn3e
        LDA DSZ
        BEQ dn3e
        STA DN1
        JSR next
        LDA TOK
        CMP #T_NUM
        BNE dn8
        LDA TOKV+1
        BNE dn3e
        LDX TOKV
        STX DN2
        LDA #0
        STA DSZ
        STA DSZ+1
        TXA
        BEQ dn6b
dn6a:   CLC
        LDA DSZ
        ADC DN1
        STA DSZ
        BCC dn6c
        INC DSZ+1
dn6c:   DEX
        BNE dn6a
dn6b:   LDA DSZ+1
        CMP #$40
        BCS dn3e
        JSR next
dn7:    LDA DSZ
        ASL
        PHA
        LDA DSZ+1
        ROL
        TAX
        PLA
.ifdef FREAL
        PHA
        STX DN3
        JSR ntype
        LDX DN3
        STA LVT
        TAY
        BEQ dn7c
        PLA                     ; * 2 * 2 + 1: a REAL's 5 bytes
        CPX #$40
        BCC dn7d
        JMP oom
dn7d:   STX DN3
        ASL
        ROL DN3
        CLC
        ADC DSZ
        PHA
        LDA DN3
        ADC DSZ+1
        TAX
        BIT LVT                 ; (a COMPLEX's 10)
        BVC dn7c
        PLA
        ASL
        PHA
        TXA
        ROL
        TAX
        BCC dn7c
        JMP oom
dn7c:   PLA
.endif
        JSR alloc
        LDA #K_ARR
.ifdef FREAL
        ORA LVT
.endif
        JSR addloc
        LDY #9
        LDA DN1
        STA (SYM),Y
        BEQ dn7b
.ifdef FREAL
        LDA LVT                 ; (a REAL one: no column table)
        BNE dn7b
.endif
        LDA NTAB2               ; 2-D: its column table under it, 2*N2 bytes,
        CMP #8                  ;  filled at the start (cdata, rt_tab2)
        BCC dn7a
        JMP toomany
dn7a:   ASL
        ASL
        TAX
        INC NTAB2
        LDA TMPW
        STA TAB2L,X
        LDA TMPW+1
        STA TAB2L+1,X
        LDA DN1
        STA TAB2L+2,X
        LDA DN2
        STA TAB2L+3,X
        ASL
        PHA
        LDA #0
        ROL
        TAX
        PLA
        JSR alloc
dn7b:   LDA #')'
        JMP expect

h_end:  LDA #<s_if
        LDX #>s_if
        JSR chkname
        BCC he1
        JSR next
        JMP h_endif
he1:    LDA #<s_do
        LDX #>s_do
        JSR chkname
        BCC he2
        JSR next
        JMP h_enddo
he2:    JSR skiprest
        JMP endunit

h_goto: LDA TOK
        CMP #T_NUM
        BEQ hg1
        JMP synerr
hg1:    LDA TOKV
        STA TMPW
        LDA TOKV+1
        STA TMPW+1
        LDA #1
        JSR jmplab
        JMP next
h_go:   LDA #<s_to
        LDX #>s_to
        JSR chkname
        BCS hgo1
        JMP synerr
hgo1:   JSR next
        JMP h_goto

h_if:   LDA #'('
        JSR expect
        JSR e_or
.ifdef FREAL
        JSR etruth
.endif
        JSR rparen
        LDA TOK
        CMP #T_NUM
        BNE hf2
        JSR eseq
        .byte 4,$E0,$80,$90,$03
        JSR aiflab
        JSR comma
        JSR eseq
        .byte 6,$86,$22,$05,$22,$D0,$03
        JSR aiflab
        JSR comma
        JMP aiflab
hf2:    LDA #<s_then
        LDX #>s_then
        JSR chkname
        BCC hf3
        JSR next
        LDA #C_IF
        JSR cpush
        LDA #3
        JSR cfield
        JMP jfalse
hf3:    LDA #0
        STA LIFCH
        STA LIFCH+1
        JSR lifz1
        JSR jfalse
        LDA #1
        STA INLIF
        JSR stmt
        LDA #0
        STA INLIF
        JSR lifz1
        JMP pch
lifz1:  LDA #<LIFCH
        STA Z1
        LDA #>LIFCH
        STA Z1+1
        RTS
aiflab: LDA TOK
        CMP #T_NUM
        BEQ af1
        JMP synerr
af1:    LDA TOKV
        STA TMPW
        LDA TOKV+1
        STA TMPW+1
        LDA #0
        JSR jmplab
        JMP next

needif: JSR ctop
        CMP #C_IF
        BEQ ni1
        JMP blkerr
ni1:    RTS
h_else: LDA #<s_if
        LDX #>s_if
        JSR chkname
        BCC hl1
        JSR next
        JMP h_elseif
hl1:    JSR needif
        LDA #5
        JSR cfield
        JSR jchain
        LDA #3
        JSR cfield
        JMP pch
h_elseif: JSR needif
        LDA #5
        JSR cfield
        JSR jchain
        LDA #3
        JSR cfield
        JSR pch
        LDA #'('
        JSR expect
        JSR e_or
.ifdef FREAL
        JSR etruth
.endif
        JSR rparen
        LDA #<s_then
        LDX #>s_then
        JSR chkname
        BCS hei1
        JMP synerr
hei1:   JSR next
        JSR ctop
        LDA #3
        JSR cfield
        JMP jfalse
h_endif: JSR needif
        LDA #3
        JSR cfield
        JSR pch
        LDA #5
        JSR cfield
        JSR pch
        DEC NCTL
        RTS

h_do:   LDA #C_DO
        JSR cpush
        LDA TOK
        CMP #T_NUM
        BNE hda
        LDY #1
        LDA TOKV
        STA (CTL),Y
        INY
        LDA TOKV+1
        STA (CTL),Y
        JSR next
        LDA TOK
        CMP #','
        BNE hda
        JSR next
hda:    LDA #<s_while
        LDX #>s_while
        JSR chkname
        BCC hdb
        JSR next
        JSR ctop
        LDY #0
        LDA #C_WHILE
        STA (CTL),Y
        JSR settop
        LDA #<rt_brk
        LDX #>rt_brk
        JSR ejsr
        LDA #'('
        JSR expect
        JSR e_or
.ifdef FREAL
        JSR etruth
.endif
        JSR rparen
        JSR ctop
        LDA #5
        JSR cfield
        JMP jfalse
hdb:    LDA TOK
        CMP #T_ID
        BEQ hdb1
        JMP synerr
hdb1:   JSR findloc
        BCS hdc
        JSR newvar
hdc:
.ifdef FREAL
        JSR symtyp
        BEQ hdc2
        JSR cerr
        .byte "REAL IN DO",0
hdc2:
.endif
        JSR symkind
        CMP #K_VAR
        BEQ hdc1
        JMP synerr
hdc1:   JSR symaddr
        LDY #7
        STA (CTL),Y
        INY
        TXA
        STA (CTL),Y
        JSR next
        LDA #'='
        JSR expect
        JSR e_int
        JSR dovar
        JSR e_stv
        JSR comma
        JSR e_int
        JSR alloc2
        JSR ctop
        LDY #9
        LDA TMPW
        STA (CTL),Y
        INY
        LDA TMPW+1
        STA (CTL),Y
        TAX
        LDA TMPW
        JSR e_stv
        LDA #1
        STA STEPV
        LDA #0
        STA STEPV+1
        LDA TOK
        CMP #','
        BNE hdd
        JSR next
        LDA #0
        STA DNEG
        LDA TOK
        CMP #'-'
        BNE hde
        INC DNEG
        JSR next
hde:    LDA TOK
        CMP #T_NUM
        BEQ hde1
        JMP synerr
hde1:   LDA TOKV
        STA STEPV
        LDA TOKV+1
        STA STEPV+1
        LDA DNEG
        BEQ hdf
        LDA STEPV
        LDX STEPV+1
        JSR rt_neg
        STA STEPV
        STX STEPV+1
hdf:    JSR next
hdd:    JSR ctop
        LDY #11
        LDA STEPV
        STA (CTL),Y
        INY
        LDA STEPV+1
        STA (CTL),Y
        JSR settop
        LDA #<rt_brk
        LDX #>rt_brk
        JSR ejsr
        JSR dovar
        JSR e_ldv
        JSR ctop
        LDY #10
        LDA (CTL),Y
        TAX
        DEY
        LDA (CTL),Y
        JSR e_argv
        LDA STEPV+1
        BMI hdg
        LDA #<rt_gt
        LDX #>rt_gt
        JMP hdh
hdg:    LDA #<rt_lt
        LDX #>rt_lt
hdh:    JSR ejsr
        JSR ctop
        LDA #5
        JSR cfield
        JMP jtrue
settop: JSR ctop
        LDY #3
        LDA CP
        STA (CTL),Y
        INY
        LDA CP+1
        STA (CTL),Y
        RTS
dovar:  JSR ctop
        LDY #8
        LDA (CTL),Y
        TAX
        DEY
        LDA (CTL),Y
        RTS
closedo: JSR ctop
        CMP #C_WHILE
        BEQ cd1
        JSR dovar
        JSR e_ldv
        JSR ctop
        LDY #12
        LDA (CTL),Y
        TAX
        DEY
        LDA (CTL),Y
        JSR e_argc
        LDA #<rt_add
        LDX #>rt_add
        JSR ejsr
        JSR dovar
        JSR e_stv
cd1:    JSR ctop
        LDY #4
        LDA (CTL),Y
        TAX
        DEY
        LDA (CTL),Y
        JSR ejmp
        JSR ctop
        LDA #5
        JSR cfield
        JSR pch
        DEC NCTL
        RTS
h_enddo: JSR ctop
        CMP #C_DO
        BEQ closedo
        CMP #C_WHILE
        BEQ closedo
        JMP blkerr
lclose: LDA CURLAB
        ORA CURLAB+1
        BEQ lc9
lc1:    JSR ctop
        CMP #C_DO
        BEQ lc2
        CMP #C_WHILE
        BNE lc9
lc2:    LDY #1
        LDA (CTL),Y
        CMP CURLAB
        BNE lc9
        INY
        LDA (CTL),Y
        CMP CURLAB+1
        BNE lc9
        JSR closedo
        JMP lc1
lc9:    RTS
h_exit: LDA NCTL
        STA XI
hx1:    LDA XI
        BNE hx1a
        JMP blkerr
hx1a:   DEC XI
        LDA XI
        JSR cptr
        LDY #0
        LDA (CTL),Y
        CMP #C_DO
        BEQ hx2
        CMP #C_WHILE
        BNE hx1
hx2:    LDA #5
        JSR cfield
        JMP jchain

h_print: LDA #0
        STA FMF
        LDA TOK
        CMP #'*'
        BEQ pr0
        JSR fmtsel              ; (0.27) PRINT 100, X; PRINT '(F8.3)', X
        BCC pr1
        JSR next
        LDA TOK
        BEQ pr1
        JSR comma
        JMP pr1
pr0:
        JSR next
        LDA TOK
        CMP #','
        BNE pr1
        JSR next
pr1:    LDA #0
        STA PRC
        LDA TOK
        BEQ jprnl
pr2:    LDA FMF
        BEQ pr2d
        JSR fmitem
        JMP pr4
jprnl:  JMP prnl
pr2d:   LDA TOK
        CMP #T_STR
        BNE pr3
        LDA #<rt_prs
        LDX #>rt_prs
        JSR ejsr
        LDA PRC
        BEQ pr2c
        LDA #32
        JSR eb
pr2c:   LDX #0
pr2a:   CPX STRLEN
        BEQ pr2b
        LDA STRBUF,X
        JSR eb
        INX
        JMP pr2a
pr2b:   LDA #0
        JSR eb
        JSR next
        JMP pr4
pr3:    JSR e_or
        LDA #<rt_pri
        LDX #>rt_pri
.ifdef FREAL
        LDY ETYP
        BEQ pr3a
        LDX #TY_PR
        JSR ejte
        JMP pr4
pr3a:
.endif
        JSR ejsr
pr4:    INC PRC
        LDA TOK
        CMP #','
        BNE prnl
        JSR next
        LDA TOK
        BNE pr2
        LDA FMF
        BEQ prn9
        JMP fmend
prnl:   LDA FMF
        BEQ prn1
        JSR fmend
        LDA FNL
        BNE prn9
prn1:   LDA #<rt_nl
        LDX #>rt_nl
        JMP ejsr
prn9:   RTS
h_format = skipln               ; (read where it is used: fmtsel)
h_write: LDA #0
        STA FMF
        LDA #'('
        JSR expect
        LDA TOK                 ; (0.15) WRITE (U, *): to file U
        CMP #'*'
        BEQ hw1
        JSR e_int
        LDA #<rt_fout
        LDX #>rt_fout
        JSR ejsr
        JSR hw1
fhwend:  LDA #<rt_fend
        LDX #>rt_fend
        JMP ejsr
hw1:    LDA TOK
        BNE hw1a
        JMP synerr
hw1a:   CMP #')'
        BEQ hw2
        JSR fmtsel
        BCS hw1b
        LDA TOK
        CMP #T_NUM
        BNE hw1b
        JSR cerr
        .byte "NO SUCH FORMAT",0
hw1b:   JSR next
        JMP hw1
hw2:    JSR next
        JMP pr1

; ---------------- FORMAT (0.27) ----------------
; Settled as it is compiled: the list's items are known, so each is given
; its field's width and decimals (rt_fmi, rt_fmf, rt_fme), the texts between
; are printed as PRINT's.
skipln: LDA #T_EOL              ; FORMAT: the rest of the line passed over
        STA TOK
        RTS
fmterr: JSR cerr
        .byte "FORMAT",0
; fmtsel: TOK a text '(...)' or a FORMAT's label: it in FMTB, FMF 1, C set;
; else C clear, TOK as it was
fmtsel: LDA TOK
        CMP #T_NUM
        BEQ fsl
        CMP #T_STR
        BNE fsno
        LDX STRLEN
        BEQ fsno
        LDA STRBUF
        CMP #'('
        BNE fsno
        LDA #0
        STA FMTB,X
fs1:    LDA STRBUF-1,X
        STA FMTB-1,X
        DEX
        BNE fs1
fsok:   LDX #1
        STX FX
        STX FRV
        STX FMF
        DEX
        STX FRC
        STX FGD
        STX FANY
        STX FNL
        LDA FMTB
        CMP #'('
        BNE fmterr
        SEC
        RTS
fsno:   CLC
        RTS
fsl:    LDA TOKV                ; the label looked for in the whole program:
        STA FLN                 ;  the next after this line, before the
        LDA TOKV+1              ;  unit's END; else the last before it
        STA FLN+1
        LDA TP
        PHA
        LDA TP+1
        PHA
        LDA CURLINE
        PHA
        LDA CURLINE+1
        PHA
        LDA LP
        STA FLP
        LDA LP+1
        STA FLP+1
        LDA #0
        STA FMTB
        STA FPAST
.ifdef FBANK1
        LDA #<SRC1
        STA LP
        LDA #>SRC1
        STA LP+1
fsl1:   JSR s1line
        LDA FLBUF
        BEQ fsl9j
        LDA #<FLBUF+3
        STA TP
        LDA #>FLBUF+3
        STA TP+1
.else
        JSR lpfirst
fsl1:   JSR lpline
        BEQ fsl9j
.endif
        LDA LP
        CMP FLP
        BNE fsl2
        LDA LP+1
        CMP FLP+1
        BNE fsl2
        INC FPAST
        BNE fsl8
fsl2:   LDY #0                  ; (its first word only when it can matter:
        LDA (TP),Y              ;  a label, an E)
        CMP #32
        BNE fsl2a
        JSR inctp
        JMP fsl2
fsl2a:  CMP #'E'
        BEQ fsl2b
        CMP #48
        BCC fsl8
        CMP #58
        BCS fsl8
fsl2b:  JSR next
        LDA TOK
        CMP #T_NUM
        BNE fsl5
        LDA TOKV
        CMP FLN
        BNE fsl5a
        LDA TOKV+1
        CMP FLN+1
        BNE fsl5a
        JSR next
        LDA #<s_fmt
        LDX #>s_fmt
        JSR chkname
        BCC fsl5
        LDY #0
fsl3:   LDA (TP),Y              ; its text (the spaces before the ( not)
        CMP #32
        BNE fsl3a
        JSR inctp
        JMP fsl3
fsl3a:  LDA (TP),Y
        STA FMTB,Y
        BEQ fsl4
        INY
        CPY #87
        BNE fsl3a
fsl4:   LDA FPAST
        BNE fsl9
        BEQ fsl8
fsl9j:  JMP fsl9
fsl5a:  JSR next                ; (20 END)
fsl5:   LDA FPAST
        BEQ fsl8
        LDA #<s_end
        LDX #>s_end
        JSR chkname
        BCC fsl8
        JSR next
        LDA TOK
        BEQ fsl9
fsl8:
.ifdef FBANK1
        CLC
        LDA LP
        ADC FLBUF
        STA LP
        BCC fsl8a
        INC LP+1
fsl8a:
.else
        JSR lpnext
.endif
        JMP fsl1
fsl9:   LDA FLP
        STA LP
        LDA FLP+1
        STA LP+1
.ifdef FBANK1
        JSR s1line
.endif
        PLA
        STA CURLINE+1
        PLA
        STA CURLINE
        PLA
        STA TP+1
        PLA
        STA TP
        LDA #T_NUM
        STA TOK
        LDA FLN
        STA TOKV
        LDA FLN+1
        STA TOKV+1
        LDA FMTB
        BNE fsok1
        CLC
        RTS
fsok1:  JMP fsok
; fmend: after the last item: what is left up to the next field or the end
fmend:  LDA #1
        .byte $2C               ; (BIT abs)
fnext:  LDA #0                  ; fnext: up to the next field: FDT its
        STA FEND                ;  letter, FW, FD
        LDA FRC
        BEQ fn0
        LDA FEND
        BNE ft_fn9
        DEC FRC
ft_fn9: RTS
fn0:    LDX FX                  ; the next piece starts here
        STX FST
        LDA #1
        STA FN
ft_fn1: LDX FX
        LDA FMTB,X
        BEQ fnerr
        INC FX
        CMP #32
        BEQ ft_fn1
        CMP #','
        BEQ fn0
        CMP #48
        BCC ft_fn2
        CMP #58
        BCS ft_fn2
        DEC FX
        JSR fnum
        STA FN
        JMP ft_fn1
ft_fn2: CMP #')'
        BEQ fnclo
        CMP #'('
        BEQ fnopn
        CMP #'/'
        BEQ fnsl
        CMP #'$'
        BEQ fndol
        CMP #39
        BEQ fnjt
        CMP #34
        BNE fn2b
fnjt:   JMP fntxt
fndatj: JMP fndat
fn2b:   CMP #'X'
        BEQ fnsp
        CMP #'H'
        BEQ fnhol
        LDX #3
fn3:    CMP fmtlt,X
        BEQ fndatj
        DEX
        BPL fn3
fnerr:  JMP fmterr
fmtlt:  .byte "IFEA"
fnsl:   LDA #<rt_nl
        LDX #>rt_nl
        JSR ejsr
        JMP fn0
fndol:  STA FNL
        JMP fn0
fnopn:  LDA FGD                 ; n( : one level
        BNE fnerr
        LDA FN
        STA FGD
        LDX FX
        STX FGX
        LDX FST
        STX FRV
        JMP fn0
fnclo:  LDA FGD
        BEQ fnend
        DEC FGD
        BEQ fnjn
        LDX FGX
        STX FX
fnjn:   JMP fn0
fnend:  LDA FEND                ; the end: more items: a new line, again
        BEQ fnen1               ;  from the last group
        RTS
fnen1:
        LDA FANY
        BEQ fnerr
        LDA #0
        STA FANY
        LDX FRV
        STX FX
        BNE fnsl
fnsp:   JSR eprs                ; nX
fnsp1:  LDA #32
        JSR eb
        DEC FN
        BNE fnsp1
        JMP fnz
fnhol:  JSR eprs                ; nH, as on the cards
fnh1:   JSR fnch
        JSR eb
        DEC FN
        BNE fnh1
        JMP fnz
fntxt:  STA FQ
        JSR eprs
fnt1:   JSR fnch
        CMP FQ
        BNE fnt2
        LDX FX                  ; (two: one in the text)
        CMP FMTB,X
        BNE fnz
        INC FX
fnt2:   JSR eb
        JMP fnt1
fnz:    LDA #0
        JSR eb
        JMP fn0
fndat:  STA FDT
        STA FANY
        LDA FN
        STA FRC
        JSR fnum
        STA FW
        LDA #0
        STA FD
        LDX FX
        LDA FMTB,X
        CMP #'.'
        BNE fnd1
        INC FX
        JSR fnum
        STA FD
fnd1:   LDA FEND
        BNE fnd9
        DEC FRC
fnd9:   RTS
; fnch: the next character (none: an error)
fnch:   LDX FX
        LDA FMTB,X
        BEQ fnerr1
        INC FX
        RTS
fnerr1: JMP fmterr
; fnum: a number at FX: A (up to 99; none: 0)
fnum:   LDA #0
fnu1:   STA FNT
        LDX FX
        LDA FMTB,X
        SEC
        SBC #48
        BCC fnu9
        CMP #10
        BCS fnu9
        INC FX
        PHA
        LDA FNT
        CMP #10
        BCS fnerr1
        ASL
        STA FNT
        ASL
        ASL
        ADC FNT
        STA FNT
        PLA
        ADC FNT
        JMP fnu1
fnu9:   LDA FNT
        RTS
eprs:   LDA FN
        BEQ fnerr1
        LDA #<rt_prs
        LDX #>rt_prs
        JMP ejsr
; fmitem: an item of the list in its field
fmitem: JSR fnext
        LDA TOK
        CMP #T_STR
        BNE fmi1
        LDA FDT                 ; a text: A, padded here
        CMP #'A'
        BNE fmbad
        JSR eprs
        LDX STRLEN
        LDA FW
        BEQ fms2
        CMP STRLEN
        BCS fms1
        TAX                     ; (too long: its start)
fms1:   STX FNT
        SEC
        SBC FNT
        BEQ fms2
        STA FNT
        TXA
        PHA
fms1a:  LDA #32
        JSR eb
        DEC FNT
        BNE fms1a
        PLA
        TAX
fms2:   STX FNT
        LDX #0
fms3:   CPX FNT
        BEQ fms4
        LDA STRBUF,X
        JSR eb
        INX
        BNE fms3
fms4:   LDA #0
        JSR eb
        JMP next
fmbad:  JMP fmterr
fmi1:   LDA FDT
        CMP #'A'
        BEQ fmbad
.ifdef FREAL
        CMP #'I'
        BEQ fmi1a
        JSR rneed               ; (F or E: the ROM's numbers)
fmi1a:  JSR e_or
        LDA FDT
        CMP #'I'
        BEQ fmi2
        LDA ETYP
        ASL
        BPL fmr1
        JSR trlc                ; COMPLEX: two fields
        JSR fmreal
        JSR fnext
        LDA FDT
        CMP #'F'
        BEQ fmc1
        CMP #'E'
        BNE fmbad
fmc1:   LDA #<cx_im
        LDX #>cx_im
        JSR ejsr
        JMP fmreal
fmr1:   JSR toreal
fmreal: LDA #$A9                ; LDA #width, LDX #decimals
        JSR eb
        LDA FW
        JSR eb
        LDA #$A2
        JSR eb
        LDA FD
        JSR eb
        LDY FDT
        LDA #<rt_fmf
        LDX #>rt_fmf
        CPY #'F'
        BEQ fmr2
        LDA #<rt_fme
        LDX #>rt_fme
fmr2:   JSR ejsr
        JMP knone
fmi2:   JSR wantint
.else
        CMP #'I'
        BEQ fmi1a
        JMP h_real
fmi1a:  JSR e_or
.endif
        LDA #$A0                ; LDY #width
        JSR eb
        LDA FW
        JSR eb
        LDA #<rt_fmi
        LDX #>rt_fmi
        JMP ejsr

h_read: LDA TOK
        CMP #'*'
        BNE hr0
        JSR next
        JSR comma
        JMP hr1
hr0:    LDA #'('
        JSR expect
        LDA TOK                 ; (0.15) READ (U, *): from file U
        CMP #'*'
        BEQ hr0a
        JSR e_int
        LDA #<rt_fin
        LDX #>rt_fin
        JSR ejsr
        JSR hr0a
        JMP fhwend
hr0a:   LDA TOK
        BNE hr0b
        JMP synerr
hr0b:   CMP #')'
        BEQ hr0c
        JSR next
        JMP hr0a
hr0c:   JSR next
hr1:    LDA #<rt_rdbeg
        LDX #>rt_rdbeg
        JSR ejsr
hr2:    LDA TOK
        CMP #T_ID
        BEQ hr3
        JMP synerr
hr3:    JSR lvid
        LDA #<rt_rdi
        LDX #>rt_rdi
.ifdef FREAL
        LDY LVT
        BEQ hr4
        LDX #TY_RD
        TYA
        JSR ejty
        JMP hr4a
hr4:    JSR ejsr
hr4a:   JSR knone
        LDA LVT
        STA ETYP
.else
        JSR ejsr
.endif
        JSR lstore
        LDA TOK
        CMP #','
        BNE hr9
        JSR next
        JMP hr2
hr9:    RTS

h_call: LDA TOK
        CMP #T_ID
        BEQ hc0
        JMP synerr
hc0:    LDA #<isubtab
        STA Z0
        LDA #>isubtab
        STA Z0+1
        JSR lookup
        BCS hc0a
        JMP hcuser
hc0a:   LDY #2
        LDA (Z0),Y
        PHA
        DEY
        LDA (Z0),Y
        PHA
        LDY #0
        LDA (Z0),Y
        PHA
        JSR next
        PLA
        PHA
        CMP #$FF                ; (0.15) DOS('...'): a text, after the JSR
        BNE fhc0a
        JMP fhcstr
fhc0a:  CMP #$FD                ; (0.18) TEXT(X,Y,'S',C), PLOTS(X,Y,A,N,C)
        BCC fhc0b
        JMP fhtext
fhc0b:   LDA #0
        STA NARGS
        LDA TOK
        CMP #'('
        BNE hc5
        JSR next
        LDA TOK
        CMP #')'
        BEQ hc4
hc1:    LDA NARGS
        PHA
        JSR e_int
        JSR epush
        PLA
        CLC
        ADC #1
        STA NARGS
        LDA TOK
        CMP #','
        BNE hc3
        JSR next
        JMP hc1
hc3:    LDA #')'
        JSR expect
        JMP hc5
hc4:    JSR next
hc5:    PLA
        CMP NARGS
        BEQ hc6
        JMP argerr
hc6:    LDA NARGS
        STA FCI
hc7:    LDA FCI
        BEQ hc8
        DEC FCI
        LDA FCI
        ASL
        CLC
        ADC #IA
        JSR epopz
        JMP hc7
; emit PLA, STA zp+1, PLA, STA zp (A = zp): a value pushed, into zp
epopz:  STA HCZ
        LDA #$68
        JSR eb
        LDA #$85
        JSR eb
        LDA HCZ
        CLC
        ADC #1
        JSR eb
        LDA #$68
        JSR eb
        LDA #$85
        JSR eb
        LDA HCZ
        JMP eb
hc8:    PLA
        STA TMPW
        PLA
        TAX
        LDA TMPW
        JMP ejsr
fhcstr:  PLA
        LDA #'('
        JSR expect
        LDA TOK
        CMP #T_STR
        BEQ fhc1
        JMP synerr
fhc1:   PLA
        STA TMPW
        PLA
        TAX
        LDA TMPW
        JSR ejsr
        JSR fhstr
        JSR next
        JMP rparen
; TEXT: X, Y pushed, C into IA+6, then JSR rt_text with the length, the
; text, 0; PLOTS: X, Y, the array's address, N pushed, C into IA+6, then
; N into IA+4, the address into ARG, Y, X (JSR rt_plots)
fhtext: PLA
        STA TXK
        LDA #'('
        JSR expect
        JSR e_int
        JSR epush
        JSR comma
        JSR e_int
        JSR epush
        JSR comma
        LDA TXK
        CMP #$FE
        BNE ftx2
        LDA TOK
        CMP #T_STR
        BEQ ftx1
        JMP synerr
ftx1:   JSR next
        JMP ftx3
ftx2:   JSR onearg
.ifdef FREAL
        LDA ETYP
        BEQ ftx2a
        JMP tyerr
ftx2a:
.endif
        JSR comma
        JSR e_int
        JSR epush
ftx3:   LDA #','
        JSR expect
        JSR e_int
        JSR rparen
        JSR eseq
        .byte 4,$85,IA+6,$86,IA+7
        LDA TXK
        CMP #$FE
        BEQ ftx4
        LDA #IA+4
        JSR epopz
        LDA #ARG
        JSR epopz
ftx4:   LDA #IA+2
        JSR epopz
        LDA #IA
        JSR epopz
        PLA
        STA TMPW
        PLA
        TAX
        LDA TMPW
        JSR ejsr
        LDA TXK
        CMP #$FE
        BNE ftx9
        LDA STRLEN
        JSR eb
        JMP fhstr
ftx9:   RTS
fhstr:   LDX #0                  ; the string's bytes and a 0, emitted
fhq1:    CPX STRLEN
        BEQ fhs2
        LDA STRBUF,X
        JSR eb
        INX
        BNE fhq1
fhs2:    LDA #0
        JMP eb

; OPEN (U, FILE='NAME', STATUS='NEW'/'REPLACE'/'OLD', POSITION='APPEND')
; (0.15): JSR ff_open with the CBM name after it, "@0:NAME,S,W" and the like
h_open: LDA #'('
        JSR expect
        JSR e_int
        LDA #0
        STA OPM
        STA OPNL
fho1:    LDA TOK
        CMP #','
        BNE fho8
        JSR next
        LDA TOK
        CMP #T_ID
        BNE fhoerr
        LDA #<foptab
        STA Z0
        LDA #>foptab
        STA Z0+1
        JSR lookup
        BCC fhoerr
        LDY #0
        LDA (Z0),Y
        STA OPK
        JSR next
        LDA #'='
        JSR expect
        LDA TOK
        CMP #T_STR
        BNE fhoerr
        LDA OPK
        BNE fho3
        LDX #0
fho2:    CPX STRLEN
        BEQ fho2b
        CPX #20
        BCS fho2b
        LDA STRBUF,X
        STA OPBUF,X
        INX
        BNE fho2
fho2b:   STX OPNL
        JMP fho6
fho3:    LDA STRBUF
        LDX #3
fho4:    CMP fopmc,X
        BEQ fho5
        DEX
        BNE fho4
        BEQ fho6
fho5:    STX OPM
fho6:    JSR next
        JMP fho1
fhoerr:  JMP synerr
fho8:    LDA #')'
        JSR expect
        LDA #<ff_open
        LDX #>ff_open
        JSR ejsr
        LDA OPM
        CMP #2
        BNE fho9
        LDA #'@'
        JSR eb
        LDA #'0'
        JSR eb
        LDA #':'
        JSR eb
fho9:    LDX #0
fho10:   CPX OPNL
        BEQ fho11
        LDA OPBUF,X
        JSR eb
        INX
        BNE fho10
fho11:   LDA #','
        JSR eb
        LDA #'S'
        JSR eb
        LDA #','
        JSR eb
        LDX OPM
        LDA fopmw,X
        JSR eb
        LDA #0
        JMP eb
fopmc:   .byte 0,"NRA"
fopmw:   .byte "RWWA"
foptab:  .byte "FILE",0,0,0,0
        .byte "STATUS",0,1,0,0
        .byte "POSITION",0,1,0,0
        .byte "ACCESS",0,1,0,0
        .byte 0
h_close: LDA #'('
        JSR expect
        JSR e_int
        JSR rparen
        LDA #<rt_fclose          ; (0.19: at 1 MHz)
        LDX #>rt_fclose
        JMP ejsr

hcuser: LDA #1
        JSR findproc
        PHA
        JSR next
        JSR callargs
        PLA
        JMP fincall

REALMAIN
; ===================================================================
; tables
; ===================================================================
s_then: .byte "THEN",0
s_while: .byte "WHILE",0
s_if:   .byte "IF",0
s_do:   .byte "DO",0
s_to:   .byte "TO",0
s_func: .byte "FUNCTION",0
s_real: .byte "REAL",0
.ifdef FREAL
s_int:  .byte "INTEGER",0
s_logi: .byte "LOGICAL",0
s_impl: .byte "IMPLICIT",0
s_none: .byte "NONE",0
.endif

kwtab:  .byte "PRINT",0
        .word h_print
        .byte 0
        .byte "IF",0
        .word h_if
        .byte 2
        .byte "DO",0
        .word h_do
        .byte 2
s_end:  .byte "END",0
        .word h_end
        .byte 2
        .byte "ENDIF",0
        .word h_endif
        .byte 2
        .byte "ENDDO",0
        .word h_enddo
        .byte 2
        .byte "ELSE",0
        .word h_else
        .byte 2
        .byte "ELSEIF",0
        .word h_elseif
        .byte 2
        .byte "GOTO",0
        .word h_goto
        .byte 0
        .byte "GO",0
        .word h_go
        .byte 0
        .byte "CONTINUE",0
        .word h_cont
        .byte 0
        .byte "STOP",0
        .word h_stop
        .byte 0
        .byte "RETURN",0
        .word h_return
        .byte 0
        .byte "CALL",0
        .word h_call
        .byte 0
        .byte "READ",0
        .word h_read
        .byte 0
        .byte "WRITE",0
        .word h_write
        .byte 0
s_fmt:  .byte "FORMAT",0
        .word h_format
        .byte 2
        .byte "OPEN",0
        .word h_open
        .byte 0
        .byte "CLOSE",0
        .word h_close
        .byte 0
        .byte "EXIT",0
        .word h_exit
        .byte 0
        .byte "INTEGER",0
        .word h_int
        .byte 3
        .byte "REAL",0
        .word h_real
        .byte 3
.ifdef FREAL
s_cplx: .byte "COMPLEX",0
        .word h_cplx
        .byte 3
.else
        .byte "COMPLEX",0
        .word h_real
        .byte 3
.endif
        .byte "LOGICAL",0
        .word h_int
        .byte 3
        .byte "DIMENSION",0
        .word h_dim
        .byte 2
        .byte "DATA",0
        .word h_data
        .byte 2
        .byte "IMPLICIT",0
        .word h_impl
        .byte 2
        .byte "PROGRAM",0
        .word h_program
        .byte 3
        .byte "SUBROUTINE",0
        .word h_sub
        .byte 3
        .byte "FUNCTION",0
        .word h_func
        .byte 3
        .byte 0

dottab: .byte "EQ",0,T_EQ,0,0
        .byte "NE",0,T_NE,0,0
        .byte "LT",0,T_LT,0,0
        .byte "LE",0,T_LE,0,0
        .byte "GT",0,T_GT,0,0
        .byte "GE",0,T_GE,0,0
        .byte "AND",0,T_AND,0,0
        .byte "OR",0,T_OR,0,0
        .byte "NOT",0,T_NOT,0,0
        .byte "TRUE",0,T_TRUE,0,0
        .byte "FALSE",0,T_FALSE,0,0
        .byte 0

ifuntab: .byte "ABS",0,$81
        .word rt_abs
        .byte "MOD",0,54       ; (O_MOD * 4 + 2)
        .word rt_mod
        .byte "MIN",0,58       ; (O_MIN * 4 + 2)
        .word rt_min
        .byte "MAX",0,62       ; (O_MAX * 4 + 2)
        .word rt_max
        .byte "PEEK",0,1
        .word rt_peek
        .byte "RND",0,1
        .word rt_rnd
        .byte "KEY",0,0
        .word rt_key
        .byte "JOY",0,1
        .word rt_joy
        .byte "MOUSE",0,1
        .word rt_mouse
        .byte "ITIME",0,0
        .word rt_ti
        .byte "FRE",0,0
        .word ff_fre
        .byte "STATUS",0,0
        .word ff_st
        .byte "IDOS",0,0
        .word ff_dosn
        .byte "IREG",0,1
        .word ff_reg
        .byte "ICLOCK",0,1
        .word ff_clk
        .byte "SCREEN",0,2
        .word ff_scr
        .byte "SCOLOR",0,2
        .word ff_scol
        .byte "POS",0,0
        .word ff_pos
        .byte "ROW",0,0
        .word ff_row
        .byte "GETKEY",0,0
        .word ff_getk
        .byte "BORDER",0,0
        .word ff_bord
        .byte "PAPER",0,0
        .word ff_pap
        .byte 0

isubtab: .byte "POKE",0,2
        .word rt_poke
        .byte "CLS",0,0
        .word rt_cls
        .byte "COLOR",0,2
        .word rt_color
        .byte "INK",0,1
        .word rt_ink
        .byte "LOCATE",0,2
        .word rt_locate
        .byte "PLOT",0,4
        .word rt_plot
        .byte "WAIT",0,1
        .word rt_wait
        .byte "SOUND",0,2
        .word rt_sound
        .byte "NOTE",0,1
        .word rt_note
        .byte "TEXT",0,$FE
        .word rt_text
        .byte "PLOTS",0,$FD
        .word rt_plots
        .byte "QUIET",0,0
        .word rt_quiet
        .byte "SYS",0,4
        .word ff_sys
        .byte "CLOCK",0,3
        .word ff_setclk
        .byte "VOLUME",0,1
        .word ff_vol
        .byte "WAVE",0,1
        .word ff_wave
        .byte "VOICE",0,1
        .word ff_voice
        .byte "REVERS",0,1
        .word ff_rvs
        .byte "DOS",0,$FF
        .word ff_dos
        .byte 0

cmdtab: .byte "LIST",0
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
        .byte "MAKE",0
        .word c_make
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
proghdr: PROGHDR_BYTES
compend:
; ---------------- not in the file: tables, variables, the source ----------------
        .bss
        .align 16
KWH:    .res 2
RUSED:                          ; (0.26, REAL; early here: read with the ROM in)
        .res 1
NAME:   .res 12
SNAME:  .res 12
STRBUF: .res 84
STRLEN: .res 1
FMTB:   .res 88                 ; (0.27) the FORMAT in use, 0 behind it
FMF:    .res 1                  ;  1: there is one
FX:     .res 1                  ;  where in it
FST:    .res 1                  ;  a piece's start
FRV:    .res 1                  ;  where it starts again
FRC:    .res 1                  ;  the field once more so many times
FGD:    .res 1                  ;  the group's turns left, its start
FGX:    .res 1
FANY:   .res 1                  ;  a field seen
FNL:    .res 1                  ;  $: no new line
FEND:   .res 1
FN:     .res 1
FNT:    .res 1
FQ:     .res 1
FDT:    .res 1                  ;  the field: its letter, width, decimals
FW:     .res 1
FD:     .res 1
FLN:    .res 2                  ;  a label looked for
FLP:    .res 2
FPAST:  .res 1
CURLINE: .res 2
CURLAB: .res 2
UNIT:   .res 1
UNITRES: .res 2
MAINSET: .res 1
NLOC:   .res 1
NPROC:  .res 1
NPFIX:  .res 1
NLAB:   .res 1
NLFIX:  .res 1
NCTL:   .res 1
LKIND:  .res 1
LSTART: .res 2
LADDR:  .res 2
ARGCTX: .res 1
CSP:    .res 1
INLIF:  .res 1
LIFCH:  .res 2
NARGS:  .res 1
TMPW:   .res 2
TMPW2:  .res 2
STEPV:  .res 2
KWFL:   .res 1
KWF0:   .res 1
FPK:    .res 1
FPI:    .res 1
FCI:    .res 1
HCZ:    .res 1
LVK:    .res 1
LVA:    .res 2
JLB:    .res 1
JLN:    .res 2
JLA:    .res 2
DLY:    .res 1
PAREN:  .res 1
DNF:    .res 1
DNEG:   .res 1
DN1:    .res 1                  ; (0.18) 2-D arrays, DATA
DSZ:    .res 2
NDATA:  .res 1
DCNT:   .res 1
DCNTP:  .res 2
DJMP:   .res 2
DLIST:  .res 32
DIX:    .res 1
TXK:    .res 1
DN2:    .res 1
SBN1:   .res 1
NTAB2:  .res 1
TAB2L:  .res 32
XI:     .res 1
HPK:    .res 1
AV:     .res 1
SL:     .res 2
EO1:    .res 1
EO2:    .res 1
BPT:    .res 2                  ; the left operand (bside): where its value
LTY:    .res 1                  ;  was kept; 0 an integer, 1 (3) a constant
LAD:    .res 2                  ;  (below 0), $80 on a REAL, at LAD
.ifdef FREAL
BSTN = 5
.else
BSTN = 2
.endif
EXL:    .res 1
ETYP:   .res 1                  ; the value's type: $80 a REAL, 0
CNEG:   .res 1                  ; the integer constant's sign was changed
ICA:    .res 2
DCLT:   .res 1                  ; the type being declared: $80, 1, 0 none
LVT:    .res 1
ECTY:   .res 1                  ; a function's type, declared ($FF not)
FTYP:   .res 1
ATM:    .res 1                  ; the arguments' types, a bit each
ATC:    .res 1                  ;  ($80 on), the COMPLEX ones
UPROC:  .res 1                  ; the routine being compiled, its type said
FUNX:   .res 1                  ;  in its first line
RTD:    .res 1                  ; the REALs kept now, at most (rbinl)
RTM:    .res 1
DN3:    .res 1
CUSED:  .res 1                  ; $40: the program has COMPLEX (cneed)
KTOP:   .res 2                  ; the constants' table's end
LXS:                            ; (lines of their own: cbbuild.py's variables())
        .res 2
LXOV:                           ;
        .res 1
MKENT:  .res 2                  ; where a made program with REALs starts
ESY:    .res 1
LXQ:    .res 1
LNUM:   .res 2
TLEN:   .res 1
MVN:    .res 1
LISTLO: .res 2
LISTHI: .res 2
LLY:    .res 1
GLX:    .res 1
FNLEN:  .res 1
FNAME:  .res 20
CURLEN: .res 1                  ; (0.17) the file worked on (setcur)
CURDEV: .res 1
CURNM:  .res 16
CHGD:   .res 1                  ; 1: changed since LOAD or SAVE (nmleave)
CUREND:
SVDEV:  .res 1
CY:     .res 1
PRC:    .res 1
DEV:    .res 1
OPK:    .res 1                ; (0.15) OPEN: the option, the mode, the name
OPM:    .res 1
OPNL:   .res 1
OPBUF:  .res 20
RUNF:   .res 1
GAD:    .res 1
GAT:    .res 1
EXTF:   .res 1
MKL:    .res 1
MKX:    .res 1
UTRY:   .res 1
DSC:    .res 1
C15:    .res 1
DSY:    .res 1
DSCH:   .res 1
DSST:   .res 1
LCH:    .res 1
LST:    .res 1
CUTN:   .res 1
PGN:    .res 2                  ; pgstep: the lines; the cursor
PGX:    .res 1
PGY:    .res 1
.ifdef FORTRAN
PGT:    .res 2                  ; when COMPILING started (TIME's low two)
.endif
CUTF:   .res 1
ZERN:   .res 1
OPNBUF: .res 24
STBUF:  .res 42
.ifdef FREAL
; (0.26) the tables a program is compiled with: at the top of its own room,
; where only its variables come, when it runs (cline: the code stays below)
CTABS  = DATATOP-2080
LOCSYM = CTABS
PROCS  = LOCSYM+640
PFIX   = PROCS+480
LABS   = PFIX+192
LFIX   = LABS+256
CTLS   = LFIX+256
PROCN  = 15
.else
LOCSYM: .res 640
PROCS:  .res 320
PFIX:   .res 192
LABS:   .res 256
LFIX:   .res 256
CTLS:   .res 256
PROCN = 10
.endif
.ifdef FBANK1
FLBUF:  .res 96                 ; (0.24) a line from bank 1
FLBUFN = 96
TBLEND:                         ; (build.py: COMPBASE so that this is $BF00 at most)
SRC = OBJ                       ; the source where the programs go (s1out)
SRCTOP = DATATOP                ; (page-aligned: el6's check)
SRCM1 = SRC-1
SRCMAX = SRCTOP-SRC
.else
SRC:                            ; (0.17: not page-aligned, 256 bytes more)
SRCTOP = SHKEEP-$F0                  ; (SHKEEP above: the shell's, rt.asm)
.endif
FREETOP = SRCTOP
CODEFREE = DATATOP-OBJ

