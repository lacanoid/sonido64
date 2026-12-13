; ===================================================================
; RUN64 COBOL - the interpreter (the editor comes from the FORTRAN's)
; RUN: the DATA DIVISION read into items, the PROCEDURE DIVISION turned
; into tokens (names resolved), then the tokens interpreted.
; Numbers: 32-bit signed integers with a decimal scale (PIC 9(5)V99).
; ===================================================================
; zero page (BASIC's; kept and given back: $02-$8F)
TP   = $02
CP   = $04
XP   = $06
LP   = $08
TOK  = $0A
Z0   = $0D
Z1   = $0F
Z2   = $11
Z3   = $13
IP   = $15
DPTR = $17
MS   = $19
MD   = $1B
MC   = $1D
LXT  = $1F
RA   = $57          ; value registers: 4 bytes signed + 1 byte scale
RB   = $5C
RR   = $61
RT   = $66
SP1  = $6B
SL1  = $6D
SP2  = $6E
SL2  = $70
TOKV = $73          ; a number from the lexer: 4 bytes, TOKS its scale
TOKS = $77
PF   = $79          ; the current PERFORM frame
POOLP = $7B         ; the next free byte of the name pool

; lexer tokens (and token codes in the token stream)
T_EOL   = 0
TK_EOF  = 0
TK_LINE = 1
T_NUM   = 2
TK_NUM  = 2
T_STR   = 3
TK_STR  = 3
TK_DATA = 4
TK_PARA = 5
TK_PERIOD = 6
T_ID    = 7
TK_LP   = $10
TK_RP   = $11
TK_PLUS = $12
TK_MINUS = $13
TK_STAR = $14
TK_SLASH = $15
TK_POW  = $16
TK_EQ   = $17
TK_LT   = $18
TK_GT   = $19
TK_LE   = $1A
TK_GE   = $1B

F_MODE  = 0         ; a PERFORM frame (24 bytes)
F_INL   = 1
F_START = 2
F_END   = 4
F_CNT   = 6
F_COND  = 8
F_VAR   = 10
F_AFTER = 12
F_BY    = 14
F_RES   = 19

; ===================================================================
; the lexer: a command line (LXMODE 0) or the program (1, across lines)
; ===================================================================
lxinit: LDA #<SRC
        STA LP
        LDA #>SRC
        STA LP+1
        LDA #1
        STA LXMODE
        LDA #0
        STA PUSHED
        STA LXEOF
lxline: LDY #0
        LDA (LP),Y
        BNE lxl1
        LDA #1
        STA LXEOF
        RTS
lxl1:   INY
        LDA (LP),Y
        STA SRCLN
        INY
        LDA (LP),Y
        STA SRCLN+1
        CLC
        LDA LP
        ADC #3
        STA TP
        LDA LP+1
        ADC #0
        STA TP+1
        LDY #0
lxl2:   LDA (TP),Y
        CMP #32
        BNE lxl3
        INY
        BNE lxl2
lxl3:   CMP #'*'
        BEQ lxnl
        RTS
lxnl:   LDY #0
        CLC
        LDA LP
        ADC (LP),Y
        STA LP
        BCC lxline
        INC LP+1
        JMP lxline
cmdmode: LDA #0
        STA LXMODE
        STA LXEOF
        STA PUSHED
        RTS

skipws: LDA LXEOF
        BEQ sw0
        LDA #0
        RTS
sw0:    LDY #0
        LDA (TP),Y
        BEQ sweol
        CMP #32
        BEQ swadv
        CMP #','
        BEQ swadv
        CMP #59
        BEQ swadv
        RTS
swadv:  JSR inctp
        JMP sw0
sweol:  LDA LXMODE
        BNE swnl
        LDA #0
        RTS
swnl:   JSR lxnl
        JMP skipws

unget:  LDX #31
ug1:    LDA NAME,X
        STA PNAME,X
        DEX
        BPL ug1
        LDA NLEN
        STA PNLEN
        LDA #1
        STA PUSHED
        RTS

next:   LDA PUSHED
        BEQ nx0
        LDA #0
        STA PUSHED
        LDA TOK
        CMP #T_ID
        BNE nxp9
        LDX #31
nxp1:   LDA PNAME,X
        STA NAME,X
        DEX
        BPL nxp1
        LDA PNLEN
        STA NLEN
nxp9:   LDA TOK
        RTS
nx0:    JSR skipws
        CMP #0
        BNE nx1
        LDA #T_EOL
        STA TOK
        RTS
nx1:    STA LXC
        LDA LXMODE
        BEQ nx1a
        LDA SRCLN
        STA TLINE
        STA CURLINE
        LDA SRCLN+1
        STA TLINE+1
        STA CURLINE+1
nx1a:   LDA LXC
        CMP #48
        BCC nx2
        CMP #58
        BCS nx2
        JMP numorword
nx2:    JSR isletter
        BCC nx3
        JMP lexword
nx3:    CMP #34
        BEQ nxstr
        CMP #39
        BNE nx4
nxstr:  JMP lexstr
nx4:    CMP #'.'
        BNE nx5
        LDY #1
        LDA (TP),Y
        CMP #48
        BCC nxper
        CMP #58
        BCS nxper
        JMP lexnum
nxper:  LDA #TK_PERIOD
        JMP nxone
nx5:    CMP #'*'
        BNE nx6
        LDY #1
        LDA (TP),Y
        CMP #'*'
        BNE nx5a
        JSR inctp
        LDA #TK_POW
        JMP nxone
nx5a:   CMP #'>'
        BNE nx5b
nx5c:   LDY #0                  ; *> a comment to the end of the line
        LDA (TP),Y
        BEQ nx5d
        JSR inctp
        JMP nx5c
nx5d:   JMP nx0
nx5b:   LDA #TK_STAR
        JMP nxone
nx6:    LDX #6
nx6a:   CMP opch,X
        BEQ nx6b
        DEX
        BPL nx6a
        CMP #'<'
        BEQ nx7
        CMP #'>'
        BEQ nx8
        JMP synerr
nx6b:   LDA opcd,X
nxone:  STA TOK
        JMP inctp
nx7:    LDY #1
        LDA (TP),Y
        CMP #'='
        BNE nx7a
        JSR inctp
        LDA #TK_LE
        JMP nxone
nx7a:   LDA #TK_LT
        JMP nxone
nx8:    LDY #1
        LDA (TP),Y
        CMP #'='
        BNE nx8a
        JSR inctp
        LDA #TK_GE
        JMP nxone
nx8a:   LDA #TK_GT
        JMP nxone
opch:   .byte 40,41,43,45,47,61,58
opcd:   .byte TK_LP,TK_RP,TK_PLUS,TK_MINUS,TK_SLASH,TK_EQ,TK_PERIOD

; a run of digits, letters and hyphens: a word if it has a letter, else a number
numorword: LDY #0
nw1:    LDA (TP),Y
        JSR isletter
        BCS nw9
        CMP #'-'
        BEQ nw2
        CMP #48
        BCC nw3
        CMP #58
        BCS nw3
nw2:    INY
        BNE nw1
nw3:    JMP lexnum
nw9:    JMP lexword

lexword: LDX #0
lw1:    LDY #0
        LDA (TP),Y
        JSR isletter
        BCS lw2
        CMP #'-'
        BEQ lw2
        CMP #48
        BCC lw9
        CMP #58
        BCS lw9
lw2:    CPX #30
        BCS lw3
        STA NAME,X
        INX
lw3:    JSR inctp
        JMP lw1
lw9:    STX NLEN
        LDA #0
        STA NAME,X
        LDA #T_ID
        STA TOK
        RTS

lexnum: LDA #0
        STA TOKV
        STA TOKV+1
        STA TOKV+2
        STA TOKV+3
        STA TOKS
        STA LXD
ln1:    LDY #0
        LDA (TP),Y
        CMP #'.'
        BNE ln2
        LDA LXD
        BNE ln9
        INY
        LDA (TP),Y
        CMP #48
        BCC ln9
        CMP #58
        BCS ln9
        INC LXD
        JSR inctp
        JMP ln1
ln2:    SEC
        SBC #48
        BCC ln9
        CMP #10
        BCS ln9
        PHA
        JSR tokv10
        PLA
        CLC
        ADC TOKV
        STA TOKV
        BCC ln3
        INC TOKV+1
        BNE ln3
        INC TOKV+2
        BNE ln3
        INC TOKV+3
ln3:    LDA LXD
        BEQ ln4
        INC TOKS
ln4:    JSR inctp
        JMP ln1
ln9:    LDA #T_NUM
        STA TOK
        RTS
tokv10: LDX #3
tv1:    LDA TOKV,X
        STA RT,X
        DEX
        BPL tv1
        JSR tvx2
        JSR tvx2
        CLC
        LDX #0
        LDY #4
tv2:    LDA TOKV,X
        ADC RT,X
        STA TOKV,X
        INX
        DEY
        BNE tv2
tvx2:   ASL TOKV
        ROL TOKV+1
        ROL TOKV+2
        ROL TOKV+3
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

; PIC [IS] picture: the picture as it is written, into PICBUF
lexpic: JSR skipws
        CMP #'I'
        BNE lp1
        LDY #1
        LDA (TP),Y
        CMP #'S'
        BNE lp1
        INY
        LDA (TP),Y
        CMP #32
        BNE lp1
        JSR inctp
        JSR inctp
        JSR skipws
lp1:    LDX #0
lp2:    LDY #0
        LDA (TP),Y
        BEQ lp8
        CMP #32
        BEQ lp8
        CMP #','
        BEQ lp8
        CPX #30
        BCS lp3
        STA PICBUF,X
        INX
lp3:    JSR inctp
        JMP lp2
lp8:    CPX #0
        BEQ lp9
        LDA PICBUF-1,X
        CMP #'.'
        BNE lp9
        DEX
        LDA TP
        BNE lp8a
        DEC TP+1
lp8a:   DEC TP
lp9:    STX PICLEN
        RTS

kwcode: LDA #<kwtab
        STA Z0
        LDA #>kwtab
        STA Z0+1
        JSR lookup
        BCC kc9
        LDY #0
        LDA (Z0),Y
        RTS
kc9:    LDA #0
        RTS

; ===================================================================
; 32-bit decimal arithmetic
; ===================================================================
add32:  CLC
        LDX #0
        LDY #4
a32:    LDA RA,X
        ADC RB,X
        STA RA,X
        INX
        DEY
        BNE a32
        RTS
sub32:  SEC
        LDX #0
        LDY #4
s32:    LDA RA,X
        SBC RB,X
        STA RA,X
        INX
        DEY
        BNE s32
        RTS
nega:   SEC
        LDX #0
        LDY #4
na1:    LDA #0
        SBC RA,X
        STA RA,X
        INX
        DEY
        BNE na1
        RTS
negb:   SEC
        LDX #0
        LDY #4
nb1:    LDA #0
        SBC RB,X
        STA RB,X
        INX
        DEY
        BNE nb1
        RTS
negr:   SEC
        LDX #0
        LDY #4
nr1:    LDA #0
        SBC RR,X
        STA RR,X
        INX
        DEY
        BNE nr1
        RTS
copyab: LDX #4
cab:    LDA RA,X
        STA RB,X
        DEX
        BPL cab
        RTS
swapab: LDX #4
swp:    LDA RA,X
        LDY RB,X
        STA RB,X
        STY RA,X
        DEX
        BPL swp
        RTS
rzero:  LDA #0
        LDX #4
rz1:    STA RA,X
        DEX
        BPL rz1
        RTS
mul32:  LDA RA+3
        EOR RB+3
        STA MSIGN
        LDA RA+3
        BPL m1
        JSR nega
m1:     LDA RB+3
        BPL m2
        JSR negb
m2:     LDA #0
        STA RR
        STA RR+1
        STA RR+2
        STA RR+3
        LDA #32
        STA MCNT
m3:     LSR RB+3
        ROR RB+2
        ROR RB+1
        ROR RB
        BCC m4
        CLC
        LDA RR
        ADC RA
        STA RR
        LDA RR+1
        ADC RA+1
        STA RR+1
        LDA RR+2
        ADC RA+2
        STA RR+2
        LDA RR+3
        ADC RA+3
        STA RR+3
m4:     ASL RA
        ROL RA+1
        ROL RA+2
        ROL RA+3
        DEC MCNT
        BNE m3
        LDX #3
m5:     LDA RR,X
        STA RA,X
        DEX
        BPL m5
        LDA MSIGN
        BPL m6
        JMP nega
m6:     RTS
udiv32: LDA #0
        STA RR
        STA RR+1
        STA RR+2
        STA RR+3
        LDA #32
        STA MCNT
ud1:    ASL RA
        ROL RA+1
        ROL RA+2
        ROL RA+3
        ROL RR
        ROL RR+1
        ROL RR+2
        ROL RR+3
        SEC
        LDA RR
        SBC RB
        STA RT
        LDA RR+1
        SBC RB+1
        STA RT+1
        LDA RR+2
        SBC RB+2
        STA RT+2
        LDA RR+3
        SBC RB+3
        BCC ud2
        STA RR+3
        LDA RT
        STA RR
        LDA RT+1
        STA RR+1
        LDA RT+2
        STA RR+2
        INC RA
ud2:    DEC MCNT
        BNE ud1
        RTS
sdiv32: LDA RB
        ORA RB+1
        ORA RB+2
        ORA RB+3
        BNE sdv1
        JSR rterr
        .byte "DIVIDE BY ZERO",0
sdv1:   LDA RA+3
        STA DSGN
        EOR RB+3
        STA QSGN
        LDA RA+3
        BPL sdv2
        JSR nega
sdv2:   LDA RB+3
        BPL sdv3
        JSR negb
sdv3:   JSR udiv32
        LDA QSGN
        BPL sdv4
        JSR nega
sdv4:   LDA DSGN
        BPL sdv5
        JMP negr
sdv5:   RTS
div10:  LDA #0
        STA DREM
        LDX #32
d10:    ASL RA
        ROL RA+1
        ROL RA+2
        ROL RA+3
        ROL DREM
        LDA DREM
        CMP #10
        BCC d11
        SBC #10
        STA DREM
        INC RA
d11:    DEX
        BNE d10
        LDA DREM
        RTS
sdiv10: LDA RA+3
        BPL div10
        JSR nega
        JSR div10
        JMP nega
mul10:  LDX #3
ml1:    LDA RA,X
        STA RT,X
        DEX
        BPL ml1
        JSR rax2
        JSR rax2
        CLC
        LDX #0
        LDY #4
ml2:    LDA RA,X
        ADC RT,X
        STA RA,X
        INX
        DEY
        BNE ml2
rax2:   ASL RA
        ROL RA+1
        ROL RA+2
        ROL RA+3
        RTS
; RA to the scale TSC (truncating)
setscale:
ss1:    LDA RA+4
        CMP TSC
        BEQ ss9
        BCS ss3
        JSR mul10
        INC RA+4
        JMP ss1
ss3:    JSR sdiv10
        DEC RA+4
        JMP ss1
ss9:    RTS
toint:  LDA #0
        STA TSC
        JMP setscale
; RA and RB to the same (the larger) scale
align:  LDA RA+4
        CMP RB+4
        BEQ al9
        BCS al2
        LDA RB+4
        STA TSC
        JMP setscale
al2:    JSR swapab
        LDA RB+4
        STA TSC
        JSR setscale
        JMP swapab
al9:    RTS
opadd:  JSR align
        JMP add32
opsub:  JSR align
        JMP sub32
opmul:  CLC
        LDA RA+4
        ADC RB+4
        PHA
        JSR mul32
        PLA
        STA RA+4
om1:    LDA RA+4
        CMP #7
        BCC om9
        JSR sdiv10
        DEC RA+4
        JMP om1
om9:    RTS
; RA / RB: the quotient with up to 4 decimals
opdiv:  JSR align
        LDA #0
        STA RA+4
        LDA #4
        STA DCNT
od1:    LDA RA+3
        BPL od2
        EOR #$FF
od2:    CMP #$0C
        BCS od3
        JSR mul10
        INC RA+4
        DEC DCNT
        BNE od1
od3:    LDA RA+4
        PHA
        JSR sdiv32
        PLA
        STA RA+4
        RTS
; RA ** RB (a whole exponent)
oppow:  JSR vpush
        JSR swapab
        JSR toint
        LDA RA
        STA PCNT
        LDA RA+1
        STA PCNT+1
        LDA RA+3
        STA PSGN
        JSR rzero
        INC RA
        LDA PSGN
        BMI pw8
qpw1:    LDA PCNT
        ORA PCNT+1
        BEQ pw9
        JSR vpeekb
        JSR opmul
        LDA PCNT
        BNE qpw2
        DEC PCNT+1
qpw2:    DEC PCNT
        JMP qpw1
pw8:    JSR rzero
pw9:    JMP vdrop
; keep RA within N digits (A): COBOL drops the high digits
truncd: CMP #10
        BCS tr9
        STA TRN
        LDA RA+3
        STA TSGN
        BPL tr1
        JSR nega
tr1:    LDA TRN
        ASL
        ASL
        TAX
        LDY #0
tr2:    LDA p10t,X
        STA RB,Y
        INX
        INY
        CPY #4
        BNE tr2
        SEC
        LDA RA
        SBC RB
        LDA RA+1
        SBC RB+1
        LDA RA+2
        SBC RB+2
        LDA RA+3
        SBC RB+3
        BCC tr3
        LDA RA+4
        PHA
        JSR udiv32
        LDX #3
tr4:    LDA RR,X
        STA RA,X
        DEX
        BPL tr4
        PLA
        STA RA+4
tr3:    LDA TSGN
        BPL tr9
        JMP nega
tr9:    RTS
p10t:   .word 1,0,10,0,100,0,1000,0,10000,0,34464,1,16960,15,38528,152,57600,1525,51712,15258

; the value stack: 40 values of 5 bytes
vpush:  LDX VSP
        CPX #195
        BCC vp1
        JSR rterr
        .byte "TOO COMPLEX",0
vp1:    LDY #0
vp2:    LDA RA,Y
        STA VSTK,X
        INX
        INY
        CPY #5
        BNE vp2
        STX VSP
        RTS
vpopa:  JSR vtop
        STX VSP
vpa1:   LDA VSTK,X
        STA RA,Y
        INX
        INY
        CPY #5
        BNE vpa1
        RTS
vpopb:  JSR vtop
        STX VSP
vpb1:   LDA VSTK,X
        STA RB,Y
        INX
        INY
        CPY #5
        BNE vpb1
        RTS
vpeeka: JSR vtop
        JMP vpa1
vpeekb: JSR vtop
        JMP vpb1
vdrop:  JSR vtop
        STX VSP
        RTS
vtop:   SEC
        LDA VSP
        SBC #5
        TAX
        LDY #0
        RTS

; ===================================================================
; numbers as text, text as numbers
; ===================================================================
; RA (any scale) as text, without leading zeros -> NUMBUF/NUMLEN
fmtlit: LDA RA+3
        STA NSG
        BPL fl1
        JSR nega
fl1:    LDA RA+4
        CMP #10
        BCC fl2
        LDA #9
fl2:    STA FSC
        LDX #10
fl3:    DEX
        BMI fl4
        STX FIX
        JSR div10
        LDX FIX
        ORA #48
        STA DIGBUF,X
        JMP fl3
fl4:    SEC
        LDA #9
        SBC FSC
        STA FLIM
        LDY #0
fl5:    CPY FLIM
        BEQ fl6
        LDA DIGBUF,Y
        CMP #48
        BNE fl6
        INY
        BNE fl5
fl6:    LDX #0
        LDA NSG
        BPL fl7
        LDA #'-'
        STA NUMBUF
        INX
fl7:    LDA DIGBUF,Y
        STA NUMBUF,X
        INX
        CPY FLIM
        BEQ fl8
        INY
        JMP fl7
fl8:    LDA FSC
        BEQ fl10
        LDA #'.'
        STA NUMBUF,X
        INX
fl9:    INY
        CPY #10
        BEQ fl10
        LDA DIGBUF,Y
        STA NUMBUF,X
        INX
        JMP fl9
fl10:   STX NUMLEN
        RTS
; an item's value RA (at its scale) as its PICTURE shows it
fmtitem: LDA RA+3
        STA NSG
        BPL fi0
        JSR nega
fi0:    LDY #1
        LDA (IP),Y
        STA FINT
        CLC
        LDY #2
        ADC (IP),Y
        STA FN
        TAX
fi1:    DEX
        BMI fi2
        STX FIX
        JSR div10
        LDX FIX
        ORA #48
        STA DIGBUF,X
        JMP fi1
fi2:    LDX #0
        LDA #0
        STA FSGN
        LDY #3
        LDA (IP),Y
        AND #1
        BEQ fi3
        LDA NSG
        BPL fi2a
        LDA #'-'
        STA FSGN
        JMP fi3
fi2a:   LDA (IP),Y
        AND #4
        BEQ fi3
        LDA #32
        STA FSGN
fi3:    LDA #1
        STA FLEAD
        LDY #4
        LDA (IP),Y
        STA FZC
        LDY #0
fi4:    CPY FINT
        BEQ fi6s
        LDA DIGBUF,Y
        STA FCH
        LDA FLEAD
        BEQ fi5
        LDA FCH
        CMP #48
        BNE fi4a
        CPY FZC
        BCS fi4a
        LDA #32
        STA NUMBUF,X
        INX
        INY
        JMP fi4
fi4a:   LDA #0
        STA FLEAD
        JSR fisgn
fi5:    LDA FCH
        STA NUMBUF,X
        INX
        INY
        JMP fi4
fi6s:   JSR fisgn
fi6:    CPY FN
        BEQ fi9
        STY FIX
        LDY #3
        LDA (IP),Y
        LDY FIX
        AND #2
        BEQ fi7
        LDA #'.'
        STA NUMBUF,X
        INX
fi7:    LDA DIGBUF,Y
        STA NUMBUF,X
        INX
        INY
        CPY FN
        BNE fi7
fi9:    STX NUMLEN
        RTS
fisgn:  LDA FSGN                ; the sign, once, before the first digit
        BEQ fsg9
        STA NUMBUF,X
        INX
        LDA #0
        STA FSGN
fsg9:   RTS
; the text SP1/SL1 as a number -> RA (with its decimals as the scale)
parsestr: JSR rzero
        LDA #0
        STA NSG
        STA PAFT
        LDY #0
pa1:    CPY SL1
        BEQ pa9
        LDA (SP1),Y
        CMP #32
        BNE pa2
        INY
        BNE pa1
pa2:    CMP #'-'
        BNE pa3
        INC NSG
        INY
        JMP pa4
pa3:    CMP #'+'
        BNE pa4
        INY
pa4:    CPY SL1
        BEQ pa9
        LDA (SP1),Y
        CMP #'.'
        BNE pa5
        LDA #1
        STA PAFT
        INY
        JMP pa4
pa5:    SEC
        SBC #48
        BCC pa9
        CMP #10
        BCS pa9
        STA FCH
        STY FIX
        JSR mul10
        CLC
        LDA RA
        ADC FCH
        STA RA
        BCC pa6
        INC RA+1
        BNE pa6
        INC RA+2
        BNE pa6
        INC RA+3
pa6:    LDY FIX
        LDA PAFT
        BEQ pa7
        INC RA+4
pa7:    INY
        JMP pa4
pa9:    LDA NSG
        BEQ pa10
        JSR nega
pa10:   RTS

; ===================================================================
; items: descriptors (16 bytes), their names, their values
; 0 kind (1 number, 2 text) 1 whole digits / length 2 decimals
; 3 flags (1 signed, 2 point shown) 4 Z digits 5 OCCURS 6-7 address
; 8-9 name 10 element size
; ===================================================================
itemptr: STA IP
        LDA #0
        STA IP+1
        ASL IP
        ROL IP+1
        ASL IP
        ROL IP+1
        ASL IP
        ROL IP+1
        ASL IP
        ROL IP+1
        CLC
        LDA IP
        ADC #<ITEMS
        STA IP
        LDA IP+1
        ADC #>ITEMS
        STA IP+1
        RTS
; does the pool name at Z0 equal NAME/NLEN?
namecmp: LDY #0
        LDA (Z0),Y
        CMP NLEN
        BNE nc9
        TAX
        BEQ nc8
nc1:    INY
        LDA (Z0),Y
        CMP NAME-1,Y
        BNE nc9
        DEX
        BNE nc1
nc8:    SEC
        RTS
nc9:    CLC
        RTS
finditem: LDA #0
        STA FIDX
fd1:    LDA FIDX
        CMP NITEMS
        BEQ fd9
        JSR itemptr
        LDY #8
        LDA (IP),Y
        STA Z0
        INY
        LDA (IP),Y
        STA Z0+1
        ORA Z0
        BEQ fd2
        JSR namecmp
        BCC fd2
        LDA FIDX
        SEC
        RTS
fd2:    INC FIDX
        JMP fd1
fd9:    CLC
        RTS
; NAME into the pool: A/X its address
pooladd: CLC
        LDA POOLP
        ADC NLEN
        LDA POOLP+1
        ADC #0
        CMP #>POOLEND
        BCC pl1
        JMP toomany
pl1:    LDY #0
        LDA NLEN
        STA (POOLP),Y
        TAX
        BEQ pl3
pl2:    LDA NAME,Y
        INY
        STA (POOLP),Y
        DEX
        BNE pl2
pl3:    LDA POOLP
        PHA
        LDA POOLP+1
        PHA
        SEC
        LDA POOLP
        ADC NLEN
        STA POOLP
        BCC pl4
        INC POOLP+1
pl4:    PLA
        TAX
        PLA
        RTS
; the item's value -> RA (a text item read as a number)
ldnum:  LDY #0
        LDA (IP),Y
        CMP #1
        BNE ldn2
        LDY #3
ldn1:   LDA (DPTR),Y
        STA RA,Y
        DEY
        BPL ldn1
        LDY #2
        LDA (IP),Y
        STA RA+4
        RTS
ldn2:   LDA DPTR
        STA SP1
        LDA DPTR+1
        STA SP1+1
        LDY #1
        LDA (IP),Y
        STA SL1
        JMP parsestr
; RA -> the item: to its scale, its digits, unsigned unless S
stnum:  LDY #0
        LDA (IP),Y
        CMP #1
        BNE stn5
        LDY #2
        LDA (IP),Y
        STA TSC
        JSR setscale
        LDY #1
        LDA (IP),Y
        CLC
        LDY #2
        ADC (IP),Y
        JSR truncd
        LDY #3
        LDA (IP),Y
        AND #1
        BNE stn2
        LDA RA+3
        BPL stn2
        JSR nega
stn2:   LDY #3
stn3:   LDA RA,Y
        STA (DPTR),Y
        DEY
        BPL stn3
        RTS
stn5:   JSR fmtlit
        JSR s1num
        JMP strmove
s1num:  LDA #<NUMBUF
        STA SP1
        LDA #>NUMBUF
        STA SP1+1
        LDA NUMLEN
        STA SL1
        LDA #32
        STA PAD1
        RTS
; SP1/SL1 (padded with PAD1) -> the text item at DPTR
strmove: LDY #1
        LDA (IP),Y
        STA SML
        LDY #0
smv1:   CPY SML
        BEQ smv9
        CPY SL1
        BCS smv2
        LDA (SP1),Y
        JMP smv3
smv2:   LDA PAD1
smv3:   STA (DPTR),Y
        INY
        BNE smv1
smv9:   RTS
; compare SP2/SL2/PAD2 with SP1/SL1/PAD1: A = 0 equal, 1 greater, $FF less
strcmp: LDA SL1
        CMP SL2
        BCS scm0
        LDA SL2
scm0:   STA SML
        LDY #0
scm1:   CPY SML
        BEQ scm8
        LDA PAD2
        CPY SL2
        BCS scm2
        LDA (SP2),Y
scm2:   STA FCH
        LDA PAD1
        CPY SL1
        BCS scm3
        LDA (SP1),Y
scm3:   CMP FCH
        BEQ scm4
        BCC scm5
        LDA #$FF
        RTS
scm5:   LDA #1
        RTS
scm4:   INY
        BNE scm1
scm8:   LDA #0
        RTS
s1tos2: LDA SP1
        STA SP2
        LDA SP1+1
        STA SP2+1
        LDA SL1
        STA SL2
        LDA PAD1
        STA PAD2
        RTS
s2tos1: LDA SP2
        STA SP1
        LDA SP2+1
        STA SP1+1
        LDA SL2
        STA SL1
        LDA PAD2
        STA PAD1
        RTS

; ===================================================================
; RUN, step 1: the DATA DIVISION
; ===================================================================
prep:   JSR lxinit
        JSR srcend
        CLC
        LDA Z2
        ADC #1
        STA CP
        LDA Z2+1
        ADC #0
        STA CP+1
        LDA #0
        STA NITEMS
        STA NPARA
        LDA #<POOL
        STA POOLP
        LDA #>POOL
        STA POOLP+1
        LDA #<DATAEND
        STA DTOP
        LDA #>DATAEND
        STA DTOP+1
qd1:    JSR next
        LDA TOK
        BNE qd2
qnoproc: JSR cerr
        .byte "NO PROCEDURE DIVISION",0
qd2:    CMP #T_ID
        BNE qd1
        JSR kwcode
        CMP #KW_WORKING_STORAGE
        BEQ qdws
        CMP #KW_PROCEDURE
        BNE qd1
        JMP procdiv
qdws:   JSR next
        JSR next
qde1:   JSR next
        LDA TOK
        BEQ qnoproc
        CMP #T_NUM
        BEQ qdent
        CMP #TK_PERIOD
        BEQ qde1
        CMP #T_ID
        BNE qdsyn
        JSR kwcode
        CMP #KW_PROCEDURE
        BNE qdsyn
        JMP procdiv
qdsyn:  JMP synerr
qdent:  JSR qentry
        JMP qde1

qentry:  JSR next
        LDA TOK
        CMP #T_ID
        BNE qdsyn
        LDX #31
en0:    LDA NAME,X
        STA ENAME,X
        DEX
        BPL en0
        LDA NLEN
        STA ENLEN
        LDA #0
        STA EPIC
        STA EOCC
        STA EVK
en1:    JSR next
        LDA TOK
        CMP #TK_PERIOD
        BEQ enend
        CMP #T_ID
        BNE qdsyn
        JSR kwcode
        CMP #KW_PIC
        BEQ enpic
        CMP #KW_PICTURE
        BEQ enpic
        CMP #KW_VALUE
        BEQ enval
        CMP #KW_VALUES
        BEQ enval
        CMP #KW_OCCURS
        BEQ enocc
        JMP synerr
enpic:  JSR lexpic
        JSR picparse
        INC EPIC
        JMP en1
enocc:  JSR next
        LDA TOK
        CMP #T_NUM
        BNE qdsyn
        LDA TOKV
        STA EOCC
        JSR next
        LDA TOK
        CMP #T_ID
        BNE eno2
        JSR kwcode
        CMP #KW_TIMES
        BEQ en1
eno2:   JSR unget
        JMP en1
enend:  LDA EPIC
        BEQ en9
        JMP mkitem
en9:    RTS
enval:  JSR next
        LDA TOK
        CMP #T_ID
        BNE env1
        JSR kwcode
        CMP #KW_IS
        BNE env0
        JSR next
        LDA TOK
        JMP env1
env0:   CMP #KW_ZERO
        BCC qdsyn2
        CMP #KW_ZEROES+1
        BCS env0a
        LDA #3
        STA EVK
        JMP en1
env0a:  CMP #KW_SPACES+1
        BCS qdsyn2
        LDA #4
        STA EVK
        JMP en1
env1:   CMP #T_ID
        BNE env1a
        JSR kwcode
        JMP env0
env1a:  LDX #0
        CMP #TK_MINUS
        BNE env2
        INX
        JSR next
        LDA TOK
env2:   STX EVNEG
        CMP #T_NUM
        BNE env3
        LDX #3
env2a:  LDA TOKV,X
        STA EVNUM,X
        DEX
        BPL env2a
        LDA TOKS
        STA EVNUM+4
        LDA #1
        STA EVK
        JMP en1
env3:   CMP #T_STR
        BNE qdsyn2
        LDX STRLEN
        STX EVLEN
env3a:  LDA STRBUF,X
        STA VBUF,X
        DEX
        BPL env3a
        LDA #2
        STA EVK
        JMP en1
qdsyn2: JMP synerr

picparse: LDA #0
        STA PINT
        STA PDEC
        STA PFLG
        STA PZC
        STA PLEN
        STA PAFT
        STA PLAST
        LDX #0
pp1:    CPX PICLEN
        BEQ pp9
        LDA PICBUF,X
        CMP #$C1
        BCC pp1a
        AND #$7F
pp1a:   CMP #'('
        BEQ pprep
        STA PLAST
        JSR psym
        INX
        JMP pp1
pprep:  INX
        LDA #0
        STA PRN
pr1:    CPX PICLEN
        BEQ ppbad
        LDA PICBUF,X
        CMP #')'
        BEQ pr2
        SEC
        SBC #48
        STA FCH
        LDA PRN
        ASL
        STA PRT
        ASL
        ASL
        CLC
        ADC PRT
        ADC FCH
        STA PRN
        INX
        JMP pr1
pr2:    INX
pr3:    LDA PRN
        CMP #2
        BCC pp1
        DEC PRN
        LDA PLAST
        JSR psym
        JMP pr3
pp9:    LDA PLEN
        BEQ pp10
        LDA PINT
        ORA PDEC
        BNE ppbad
        LDA #2
        STA PKIND
        RTS
pp10:   CLC
        LDA PINT
        ADC PDEC
        BEQ ppbad
        CMP #10
        BCS ppbad
        LDA #1
        STA PKIND
        RTS
ppbad:  JSR cerr
        .byte "PICTURE",0
psym:   CMP #'9'
        BNE qps2
        LDA PAFT
        BNE qps1
        INC PINT
        RTS
qps1:    INC PDEC
        RTS
qps2:    CMP #'Z'
        BNE qps3
        INC PINT
        INC PZC
        RTS
qps3:    CMP #'S'
        BNE ps3a
        LDA PFLG
        ORA #1
        STA PFLG
        RTS
ps3a:   CMP #'-'
        BNE ps4
        LDA PFLG
        ORA #5
        STA PFLG
        RTS
ps4:    CMP #'V'
        BNE ps5
        LDA #1
        STA PAFT
        RTS
ps5:    CMP #'.'
        BNE ps6
        LDA #1
        STA PAFT
        LDA PFLG
        ORA #2
        STA PFLG
        RTS
ps6:    CMP #'X'
        BEQ ps7
        CMP #'A'
        BNE ppbad
ps7:    INC PLEN
        RTS

mkitem: LDA NITEMS
        CMP #64
        BCC mi0
        JMP toomany
mi0:    LDX #31
mi0a:   LDA ENAME,X
        STA NAME,X
        DEX
        BPL mi0a
        LDA ENLEN
        STA NLEN
        LDA #0
        STA MIFIL
        JSR kwcode
        CMP #KW_FILLER
        BNE mi0b
        INC MIFIL
        JMP mi0c
mi0b:   JSR finditem
        BCC mi0c
        JMP rederr
mi0c:   LDA NITEMS
        JSR itemptr
        LDY #15
        LDA #0
mi1:    STA (IP),Y
        DEY
        BPL mi1
        LDY #0
        LDA PKIND
        STA (IP),Y
        LDY #1
        CMP #1
        BEQ mi2
        LDA PLEN
        STA (IP),Y
        LDY #10
        STA (IP),Y
        JMP mi3
mi2:    LDA PINT
        STA (IP),Y
        LDY #10
        LDA #4
        STA (IP),Y
mi3:    LDY #2
        LDA PDEC
        STA (IP),Y
        INY
        LDA PFLG
        STA (IP),Y
        INY
        LDA PZC
        STA (IP),Y
        INY
        LDA EOCC
        STA (IP),Y
        ; the size: element size * max(1, OCCURS)
        LDA EOCC
        BNE mi4
        LDA #1
mi4:    STA MICNT
        STA MICN2
        LDA #0
        STA MISZ
        STA MISZ+1
mi5:    CLC
        LDY #10
        LDA MISZ
        ADC (IP),Y
        STA MISZ
        BCC mi6
        INC MISZ+1
mi6:    DEC MICN2
        BNE mi5
        SEC
        LDA DTOP
        SBC MISZ
        STA DTOP
        LDA DTOP+1
        SBC MISZ+1
        STA DTOP+1
        JSR chkmem
        LDY #6
        LDA DTOP
        STA (IP),Y
        STA DPTR
        INY
        LDA DTOP+1
        STA (IP),Y
        STA DPTR+1
        LDA MIFIL
        BNE mi7
        JSR pooladd
        LDY #8
        STA (IP),Y
        INY
        TXA
        STA (IP),Y
mi7:    INC NITEMS
        ; the starting values
mi8:    LDY #0
        LDA (IP),Y
        CMP #1
        BNE mi10
        JSR rzero
        LDA EVK
        CMP #1
        BNE mi9
        LDX #4
mi8a:   LDA EVNUM,X
        STA RA,X
        DEX
        BPL mi8a
        LDA EVNEG
        BEQ mi9
        JSR nega
mi9:    JSR stnum
        JMP mi12
mi10:   LDA #0
        STA SL1
        LDA #32
        STA PAD1
        LDA EVK
        CMP #2
        BNE mi11
        LDA #<VBUF
        STA SP1
        LDA #>VBUF
        STA SP1+1
        LDA EVLEN
        STA SL1
mi11:   LDA EVK
        CMP #3
        BNE mi11a
        LDA #'0'
        STA PAD1
mi11a:  JSR strmove
mi12:   CLC
        LDY #10
        LDA DPTR
        ADC (IP),Y
        STA DPTR
        BCC mi13
        INC DPTR+1
mi13:   DEC MICNT
        BNE mi8
        RTS
; the tokens (going up) must stay below the items (going down)
chkmem: LDA CP
        CMP DTOP
        LDA CP+1
        SBC DTOP+1
        BCC ck9
        JMP oom
ck9:    RTS

; ===================================================================
; RUN, step 2: the PROCEDURE DIVISION as tokens
; ===================================================================
eb:     LDY #0
        STA (CP),Y
        INC CP
        BNE eb1
        INC CP+1
eb1:    RTS
procdiv:
pd0:    JSR next
        LDA TOK
        BNE pd1
        JMP qnoproc
pd1:    CMP #TK_PERIOD
        BNE pd0
        JSR srcend
        CLC
        LDA Z2
        ADC #1
        STA CP
        STA TSTART
        LDA Z2+1
        ADC #0
        STA CP+1
        STA TSTART+1
        LDA #$FF
        STA LASTL
        STA LASTL+1
        LDA #1
        STA SSTART
tk1:    JSR next
        LDA TOK
        BEQ tk2
        LDA TLINE
        CMP LASTL
        BNE tkl
        LDA TLINE+1
        CMP LASTL+1
        BEQ tk2
tkl:    LDA #TK_LINE
        JSR eb
        LDA TLINE
        STA LASTL
        JSR eb
        LDA TLINE+1
        STA LASTL+1
        JSR eb
tk2:    LDA TOK
        BNE tk3
        JMP tkeof
tk3:    CMP #T_ID
        BEQ tkword
        CMP #T_NUM
        BEQ tknum
        CMP #T_STR
        BEQ tkstr
        JSR eb
        LDA TOK
        CMP #TK_PERIOD
        BEQ tkper
        LDA #0
        STA SSTART
        JMP tkmem
tkper:  LDA #1
        STA SSTART
        JMP tkmem
tknum:  LDA #TK_NUM
        JSR eb
        LDX #0
tkn1:   LDA TOKV,X
        STX FIX
        JSR eb
        LDX FIX
        INX
        CPX #5
        BNE tkn1
        JMP tknot
tkstr:  LDA #TK_STR
        JSR eb
        LDA STRLEN
        JSR eb
        LDX #0
tks1:   CPX STRLEN
        BNE tks2
        JMP tknot
tks2:
        LDA STRBUF,X
        JSR eb
        INX
        JMP tks1
tkword: JSR kwcode
        BEQ tkw1
        JSR eb
        JMP tknot
tkw1:   JSR finditem
        BCC tkw2
        PHA
        LDA #TK_DATA
        JSR eb
        PLA
        JSR eb
        JMP tknot
tkw2:   LDA SSTART
        BEQ tkref
        ; a name first in a sentence: a paragraph when a period follows
        LDX #31
tkw3:   LDA NAME,X
        STA SNAME,X
        DEX
        BPL tkw3
        LDA NLEN
        STA SNLEN
        JSR next
        LDA TOK
        CMP #TK_PERIOD
        BEQ tkdef
        CMP #T_ID
        BNE tkun
        JSR kwcode
        CMP #KW_SECTION
        BNE tkun
        JSR next
        LDA TOK
        CMP #TK_PERIOD
        BEQ tkdef
        JSR unget
        JMP tkdef
tkun:   JSR unget
        JSR sn2nc
        JMP tkref
tkdef:  JSR sn2nc
        JSR findpara
        LDY #6
        LDA (Z1),Y
        BEQ tkd1
        JMP rederr
tkd1:   LDA #1
        STA (Z1),Y
        LDY #2
        LDA CP
        STA (Z1),Y
        INY
        LDA CP+1
        STA (Z1),Y
        JMP tk1
tkref:  JSR findpara
        PHA
        LDA #TK_PARA
        JSR eb
        PLA
        JSR eb
tknot:  LDA #0
        STA SSTART
tkmem:  JSR chkmem
        JMP tk1
tkeof:  LDA CP
        STA EOFPOS
        LDA CP+1
        STA EOFPOS+1
        LDA #TK_EOF
        JSR eb
        JMP paraends
sn2nc:  LDX #31
snc1:   LDA SNAME,X
        STA NAME,X
        DEX
        BPL snc1
        LDA SNLEN
        STA NLEN
        RTS

; paragraphs (8 bytes: name, start, end, defined)
paraptr: STA Z1
        LDA #0
        STA Z1+1
        ASL Z1
        ROL Z1+1
        ASL Z1
        ROL Z1+1
        ASL Z1
        ROL Z1+1
        CLC
        LDA Z1
        ADC #<PARAS
        STA Z1
        LDA Z1+1
        ADC #>PARAS
        STA Z1+1
        RTS
findpara: LDA #0
        STA FIDX
fpa1:   LDA FIDX
        CMP NPARA
        BEQ fpa5
        JSR paraptr
        LDY #0
        LDA (Z1),Y
        STA Z0
        INY
        LDA (Z1),Y
        STA Z0+1
        JSR namecmp
        BCC fpa2
        LDA FIDX
        RTS
fpa2:   INC FIDX
        JMP fpa1
fpa5:   CMP #64
        BCC fpa6
        JMP toomany
fpa6:   JSR paraptr
        LDA Z1
        PHA
        LDA Z1+1
        PHA
        JSR pooladd
        STA FTMP
        PLA
        STA Z1+1
        PLA
        STA Z1
        LDY #0
        LDA FTMP
        STA (Z1),Y
        INY
        TXA
        STA (Z1),Y
        LDA #0
        LDY #6
        STA (Z1),Y
        INC NPARA
        LDA FIDX
        RTS
; each paragraph ends where the next one starts (or at the end)
paraends: LDA #0
        STA FIDX
pe1:    LDA FIDX
        CMP NPARA
        BNE pe2
        RTS
pe2:    JSR paraptr
        LDY #6
        LDA (Z1),Y
        BNE pe3
        ; never written: ?UNDEFINED NAME
        JSR rt_prs
        .byte 13,"?UNDEFINED ",0
        LDY #0
        LDA (Z1),Y
        STA Z0
        INY
        LDA (Z1),Y
        STA Z0+1
        LDY #0
        LDA (Z0),Y
        TAX
pe2a:   INY
        STY FIX
        LDA (Z0),Y
        JSR CHROUT
        LDY FIX
        DEX
        BNE pe2a
        LDA #13
        JSR CHROUT
        LDX CSP
        TXS
        SEC
        RTS
pe3:    LDA Z1
        STA Z3
        LDA Z1+1
        STA Z3+1
        LDA EOFPOS
        STA PEND
        LDA EOFPOS+1
        STA PEND+1
        LDA #0
        STA FIDX2
pe4:    LDA FIDX2
        CMP NPARA
        BEQ pe7
        JSR paraptr
        LDY #6
        LDA (Z1),Y
        BEQ pe6
        ; start_j > start_i and start_j < end ?
        LDY #2
        LDA (Z3),Y
        CMP (Z1),Y
        INY
        LDA (Z3),Y
        SBC (Z1),Y
        BCS pe6
        LDY #2
        LDA (Z1),Y
        CMP PEND
        INY
        LDA (Z1),Y
        SBC PEND+1
        BCS pe6
        LDY #2
        LDA (Z1),Y
        STA PEND
        INY
        LDA (Z1),Y
        STA PEND+1
pe6:    INC FIDX2
        JMP pe4
pe7:    LDY #4
        LDA PEND
        STA (Z3),Y
        INY
        LDA PEND+1
        STA (Z3),Y
        INC FIDX
        JMP pe1

; ===================================================================
; RUN, step 3: the interpreter
; ===================================================================
cobrun: TSX
        STX SAVESP
        LDA TIME+2              ; RANDOM's seed from the clock
        STA SEED
        LDA TIME+1
        ORA #1
        STA SEED+1
        LDA #0
        STA VSP
        STA PFP
        JSR pf_push
        LDY #F_END
        LDA EOFPOS
        STA (PF),Y
        INY
        LDA EOFPOS+1
        STA (PF),Y
        LDA TSTART
        STA XP
        LDA TSTART+1
        STA XP+1
        JSR rt_tset             ; TIMER from here
        JSR run_range
        JMP rt_stop

; a runtime error: ?MSG ERROR IN line, the program stopped
rterr:  PLA
        STA Z0
        PLA
        STA Z0+1
        JSR CLALL
        LDA #13
        JSR CHROUT
        LDA #'?'
        JSR CHROUT
re1:    INC Z0
        BNE re2
        INC Z0+1
re2:    LDY #0
        LDA (Z0),Y
        BEQ re3
        JSR CHROUT
        JMP re1
re3:    JSR rt_prs
        .byte " ERROR IN ",0
        LDA CURLINE
        LDX CURLINE+1
        JSR rt_pru
        LDA #13
        JSR CHROUT
        JMP rt_stop
synrt:  JSR rterr
        .byte "SYNTAX",0

; tokens: xpeek = the next one (line marks passed over), xskip1 past it
xpeek:  LDY #0
        LDA (XP),Y
        CMP #TK_LINE
        BNE xpk9
        INY
        LDA (XP),Y
        STA CURLINE
        INY
        LDA (XP),Y
        STA CURLINE+1
        CLC
        LDA XP
        ADC #3
        STA XP
        BCC xpeek
        INC XP+1
        JMP xpeek
xpk9:   RTS
xskip1: LDY #0
        LDA (XP),Y
        CMP #TK_NUM
        BNE xs1
        LDA #6
        BNE xsadd
xs1:    CMP #TK_STR
        BNE xs2
        INY
        LDA (XP),Y
        CLC
        ADC #2
        JMP xsadd
xs2:    CMP #TK_DATA
        BEQ xs2a
        CMP #TK_PARA
        BNE xs3
xs2a:   LDA #2
        BNE xsadd
xs3:    CMP #TK_LINE
        BNE xs4
        LDA #3
        BNE xsadd
xs4:    CMP #TK_EOF
        BNE xs5
        RTS
xs5:    LDA #1
xsadd:  CLC
        ADC XP
        STA XP
        BCC xs9
        INC XP+1
xs9:    RTS
xpeek2: LDA XP
        PHA
        LDA XP+1
        PHA
        JSR xpeek
        JSR xskip1
        JSR xpeek
        STA XPK
        PLA
        STA XP+1
        PLA
        STA XP
        LDA XPK
        RTS
xexpect: STA XEX
        JSR xpeek
        CMP XEX
        BEQ xe1
        JMP synrt
xe1:    JMP xskip1
xopt:   STA XEX                 ; an optional word
        JSR xpeek
        CMP XEX
        BNE xo9
        JSR xskip1
xo9:    RTS
xsave:  LDA XP
        STA SAVX
        LDA XP+1
        STA SAVX+1
        RTS
xrest:  LDA SAVX
        STA XP
        LDA SAVX+1
        STA XP+1
        RTS

; PERFORM frames
pf_push: LDA PFP
        CMP #10
        BCC pfp1
        JSR rterr
        .byte "TOO DEEP",0
pfp1:   JSR pfptr
        INC PFP
        LDY #23
        LDA #0
pfp2:   STA (PF),Y
        DEY
        BPL pfp2
        RTS
pf_pop: DEC PFP
        LDA PFP
        SEC
        SBC #1
        BCC pfq9
        JMP pfptr
pfq9:   RTS
pfptr:  STA PF                  ; PF = PSTK + A*24
        LDA #0
        STA PF+1
        ASL PF
        ASL PF
        ASL PF
        LDA PF
        STA FTMP
        ASL PF
        ROL PF+1
        CLC
        LDA PF
        ADC FTMP
        STA PF
        BCC pft1
        INC PF+1
pft1:   CLC
        LDA PF
        ADC #<PSTK
        STA PF
        LDA PF+1
        ADC #>PSTK
        STA PF+1
        RTS
fget:   LDA (PF),Y              ; A/X = the frame's word at Y
        PHA
        INY
        LDA (PF),Y
        TAX
        PLA
        RTS
fsetxp: LDA XP                  ; the frame's word at Y = XP
        STA (PF),Y
        INY
        LDA XP+1
        STA (PF),Y
        RTS
fgetxp: LDA (PF),Y              ; XP = the frame's word at Y
        STA XP
        INY
        LDA (PF),Y
        STA XP+1
        RTS

; run sentences until the current frame's end
run_range:
rr1:    LDY #F_END
        LDA (PF),Y
        CMP XP
        BNE rr2
        INY
        LDA (PF),Y
        CMP XP+1
        BNE rr2
        RTS
rr2:    LDY #0
        LDA (XP),Y
        CMP #TK_LINE
        BNE rr3
        INY
        LDA (XP),Y
        STA CURLINE
        INY
        LDA (XP),Y
        STA CURLINE+1
        CLC
        LDA XP
        ADC #3
        STA XP
        BCC rr1
        INC XP+1
        JMP rr1
rr3:    CMP #TK_EOF
        BNE rr4
        JMP rt_stop
rr4:    CMP #TK_PERIOD
        BNE rr5
        JSR xskip1
        JMP rr1
rr5:    JSR exec_list
        JSR xpeek
        CMP #TK_PERIOD
        BEQ rr1
        CMP #TK_EOF
        BEQ rr1
        JMP synrt
; statements until a period, ELSE, END-IF, END-PERFORM or the end
exec_list:
xl1:    JSR xpeek
        CMP #TK_PERIOD
        BEQ xl9
        CMP #TK_EOF
        BEQ xl9
        CMP #KW_ELSE
        BEQ xl9
        CMP #KW_END_IF
        BEQ xl9
        CMP #KW_END_PERFORM
        BEQ xl9
        JSR rt_brk
        JSR exec_stmt
        JMP xl1
xl9:    RTS
exec_stmt: JSR xpeek
        SEC
        SBC #KW_DISPLAY
        BCC esbad
        CMP #18
        BCS esbad
        ASL
        TAX
        LDA stmttab,X
        STA JV
        LDA stmttab+1,X
        STA JV+1
        JMP (JV)
esbad:  JMP synrt
stmttab: .word h_display,h_accept,h_move,h_add,h_subtract,h_multiply,h_divide,h_compute
        .word h_if,synrt,synrt,h_perform,synrt,h_go,h_stop,h_exit,h_continue,h_call

; ---------------- operands ----------------
isopnd: CMP #TK_NUM
        BEQ io1
        CMP #TK_STR
        BEQ io1
        CMP #TK_DATA
        BEQ io1
        CMP #TK_MINUS
        BEQ io1
        CMP #KW_ZERO
        BCC io0
        CMP #KW_SPACES+1
        BCS io0
io1:    SEC
        RTS
io0:    CLC
        RTS
; a data name (with its subscript): IP its descriptor, DPTR its value
getref: LDY #1
        LDA (XP),Y
        JSR itemptr
        JSR xskip1
        LDY #6
        LDA (IP),Y
        STA DPTR
        INY
        LDA (IP),Y
        STA DPTR+1
        LDY #5
        LDA (IP),Y
        BEQ gr9
        LDA #TK_LP
        JSR xexpect
        LDA IP
        PHA
        LDA IP+1
        PHA
        LDA DPTR
        PHA
        LDA DPTR+1
        PHA
        JSR opnum
        JSR toint
        PLA
        STA DPTR+1
        PLA
        STA DPTR
        PLA
        STA IP+1
        PLA
        STA IP
        LDA #TK_RP
        JSR xexpect
        LDA RA+3
        ORA RA+2
        ORA RA+1
        BNE grbad
        LDA RA
        BEQ grbad
        LDY #5
        CMP (IP),Y
        BEQ gr1
        BCS grbad
gr1:    LDX RA
        DEX
gr2:    CPX #0
        BEQ gr9
        CLC
        LDA DPTR
        LDY #10
        ADC (IP),Y
        STA DPTR
        BCC gr3
        INC DPTR+1
gr3:    DEX
        JMP gr2
gr9:    RTS
grbad:  JSR rterr
        .byte "SUBSCRIPT",0
; a number: a literal, an item, ZERO, or -operand
opnum:  JSR xpeek
        CMP #TK_NUM
        BNE on2
        LDY #5
on1:    LDA (XP),Y
        STA RA-1,Y
        DEY
        BNE on1
        JMP xskip1
on2:    CMP #TK_DATA
        BNE on3
        JSR getref
        JMP ldnum
on3:    CMP #KW_ZERO
        BCC on5
        CMP #KW_ZEROES+1
        BCS on5
        JSR xskip1
        JMP rzero
on5:    CMP #TK_MINUS
        BNE on6
        JSR xskip1
        JSR opnum
        JMP nega
on6:    JMP synrt
; a text: SP1/SL1, padded with PAD1
opstr:  LDA #32
        STA PAD1
        JSR xpeek
        CMP #TK_STR
        BNE os2
        CLC
        LDA XP
        ADC #2
        STA SP1
        LDA XP+1
        ADC #0
        STA SP1+1
        LDY #1
        LDA (XP),Y
        STA SL1
        JMP xskip1
os2:    CMP #TK_DATA
        BNE os4
        JSR getref
        LDY #0
        LDA (IP),Y
        CMP #2
        BNE os3
        LDA DPTR
        STA SP1
        LDA DPTR+1
        STA SP1+1
        LDY #1
        LDA (IP),Y
        STA SL1
        RTS
os3:    JSR ldnum
        JSR fmtitem
        JMP s1num
os4:    CMP #KW_SPACE
        BCC os6
        CMP #KW_SPACES+1
        BCS os6
        JSR xskip1
        LDA #0
        STA SL1
        RTS
os6:    CMP #KW_ZERO
        BCC os7
        CMP #KW_ZEROES+1
        BCS os7
        JSR xskip1
        LDA #0
        STA SL1
        LDA #'0'
        STA PAD1
        RTS
os7:    JSR opnum
        JSR fmtlit
        JMP s1num
; is the operand at XP a number? (C set)
isnumop: JSR xpeek
        CMP #TK_NUM
        BEQ inu1
        CMP #TK_MINUS
        BEQ inu1
        CMP #KW_ZERO
        BCC inu2
        CMP #KW_ZEROES+1
        BCC inu1
inu2:   CMP #TK_DATA
        BNE inu0
        LDY #1
        LDA (XP),Y
        JSR itemptr
        LDY #0
        LDA (IP),Y
        CMP #1
        BEQ inu1
inu0:   CLC
        RTS
inu1:   SEC
        RTS

; ---------------- arithmetic expressions ----------------
expr:   JSR term
ex1:    JSR xpeek
        CMP #TK_PLUS
        BEQ ex2
        CMP #TK_MINUS
        BEQ ex2
        RTS
ex2:    PHA
        JSR xskip1
        JSR vpush
        JSR term
        JSR copyab
        JSR vpopa
        PLA
        CMP #TK_PLUS
        BNE ex3
        JSR opadd
        JMP ex1
ex3:    JSR opsub
        JMP ex1
term:   JSR factor
te1:    JSR xpeek
        CMP #TK_STAR
        BEQ te2
        CMP #TK_SLASH
        BEQ te2
        RTS
te2:    PHA
        JSR xskip1
        JSR vpush
        JSR factor
        JSR copyab
        JSR vpopa
        PLA
        CMP #TK_STAR
        BNE te3
        JSR opmul
        JMP te1
te3:    JSR opdiv
        JMP te1
factor: JSR unary
        JSR xpeek
        CMP #TK_POW
        BNE fa9
        JSR xskip1
        JSR vpush
        JSR factor
        JSR copyab
        JSR vpopa
        JMP oppow
fa9:    RTS
unary:  JSR xpeek
        CMP #TK_MINUS
        BNE un1
        JSR xskip1
        JSR unary
        JMP nega
un1:    CMP #TK_PLUS
        BNE un2
        JSR xskip1
        JMP unary
un2:    CMP #TK_LP
        BNE un3
        JSR xskip1
        JSR expr
        LDA #TK_RP
        JMP xexpect
un3:    JMP opnum

; ---------------- conditions: A = 1 true, 0 false ----------------
cond:   JSR cand
qco1:    PHA
        JSR xpeek
        CMP #KW_OR
        BNE co9
        JSR xskip1
        JSR cand
        STA CT
        PLA
        ORA CT
        JMP qco1
co9:    PLA
        RTS
cand:   JSR cnot
ca1:    PHA
        JSR xpeek
        CMP #KW_AND
        BNE ca9
        JSR xskip1
        JSR cnot
        STA CT
        PLA
        AND CT
        JMP ca1
ca9:    PLA
        RTS
cnot:   JSR xpeek
        CMP #KW_NOT
        BNE relation
        JSR xskip1
        JSR cnot
        EOR #1
        RTS
relation: JSR xpeek
        CMP #TK_STR
        BEQ rls
        CMP #KW_SPACE
        BEQ rls
        CMP #KW_SPACES
        BEQ rls
        CMP #TK_DATA
        BNE rln
        LDY #1
        LDA (XP),Y
        JSR itemptr
        LDY #0
        LDA (IP),Y
        CMP #2
        BEQ rls
rln:    JSR expr
        JSR vpush
        JSR relop
        STA RLC
        CMP #6
        BCS rlcls
        JSR expr
        JSR copyab
        JSR vpopa
        JSR align
        JSR sub32
        JSR sgnra
        JMP rlev
rlcls:  JSR vpopa
        JSR sgnra
        LDX RLC
        CPX #6
        BNE rlc2
        CMP #1
        JMP rlbool
rlc2:   CPX #7
        BNE rlc3
        CMP #$FF
        JMP rlbool
rlc3:   CMP #0
rlbool: BEQ rlt
        LDA #0
        JMP rlnot
rlt:    LDA #1
        JMP rlnot
rls:    JSR opstr
        JSR s1tos2
        JSR relop
        STA RLC
        JSR opstr
        JSR strcmp
; CR (in A): -1 0 1 against the relation RLC: 1 = 2 < 3 > 4 <= 5 >=
rlev:   STA CR
        LDX RLC
        CPX #1
        BNE rv2
        CMP #0
        JMP rlbool
rv2:    CPX #2
        BNE rv3
        CMP #$FF
        JMP rlbool
rv3:    CPX #3
        BNE rv4
        CMP #1
        JMP rlbool
rv4:    CPX #4
        BNE rv5
        CMP #1
        BEQ rlf
        JMP rlt
rv5:    CMP #$FF
        BEQ rlf
        JMP rlt
rlf:    LDA #0
rlnot:  EOR RNOT
        RTS
sgnra:  LDA RA+3
        BMI sg1
        ORA RA+2
        ORA RA+1
        ORA RA
        BEQ sg0
        LDA #1
        RTS
sg1:    LDA #$FF
        RTS
sg0:    LDA #0
        RTS
; [IS] [NOT] = / EQUAL [TO] / < LESS [THAN] [OR EQUAL [TO]] / > GREATER ... / <= / >=
; or POSITIVE NEGATIVE ZERO (6 7 8)
relop:  LDA #0
        STA RNOT
        LDA #KW_IS
        JSR xopt
        JSR xpeek
        CMP #KW_NOT
        BNE qro2
        LDA #1
        STA RNOT
        JSR xskip1
        JSR xpeek
qro2:    CMP #TK_EQ
        BEQ req
        CMP #KW_EQUAL
        BEQ reqw
        CMP #KW_EQUALS
        BEQ reqw
        CMP #TK_LT
        BEQ rlt0
        CMP #KW_LESS
        BEQ rltw
        CMP #TK_GT
        BEQ rgt0
        CMP #KW_GREATER
        BEQ rgtw
        CMP #TK_LE
        BEQ rle0
        CMP #TK_GE
        BEQ rge0
        CMP #KW_POSITIVE
        BEQ rpos
        CMP #KW_NEGATIVE
        BEQ rneg
        CMP #KW_ZERO
        BEQ rzer
        JMP synrt
req:    JSR xskip1
        LDA #1
        RTS
reqw:   JSR xskip1
        LDA #KW_TO
        JSR xopt
        LDA #1
        RTS
rlt0:   JSR xskip1
        LDA #2
        RTS
rgt0:   JSR xskip1
        LDA #3
        RTS
rle0:   JSR xskip1
        LDA #4
        RTS
rge0:   JSR xskip1
        LDA #5
        RTS
rpos:   JSR xskip1
        LDA #6
        RTS
rneg:   JSR xskip1
        LDA #7
        RTS
rzer:   JSR xskip1
        LDA #8
        RTS
rltw:   LDA #2
        BNE rorq
rgtw:   LDA #3
rorq:   STA RLC
        JSR xskip1
        LDA #KW_THAN
        JSR xopt
        JSR xpeek
        CMP #KW_OR
        BNE ror9
        JSR xpeek2
        CMP #KW_EQUAL
        BNE ror9
        JSR xskip1
        JSR xskip1
        LDA #KW_TO
        JSR xopt
        LDA RLC
        CLC
        ADC #2
        RTS
ror9:   LDA RLC
        RTS

; ===================================================================
; the statements
; ===================================================================
h_display: JSR xskip1
hdi1:   JSR xpeek
        JSR isopnd
        BCC hdi5
        JSR opstr
        JSR prs1
        JMP hdi1
hdi5:   LDA #0
        STA NOADV
        JSR xpeek
        CMP #KW_UPON
        BNE hdi6
        JSR xskip1
        JSR xskip1
hdi6:   LDA #KW_WITH
        JSR xopt
        JSR xpeek
        CMP #KW_NO
        BNE hdi8
        JSR xskip1
        LDA #KW_ADVANCING
        JSR xexpect
        INC NOADV
hdi8:   LDA NOADV
        BNE hdi9
        LDA #13
        JSR CHROUT
hdi9:   RTS
prs1:   LDA SL1
        BNE prs2
        LDA PAD1
        JMP CHROUT
prs2:   LDY #0
prs3:   LDA (SP1),Y
        STY PRY
        JSR CHROUT
        LDY PRY
        INY
        CPY SL1
        BNE prs3
        RTS

h_accept: JSR xskip1
        JSR xpeek
        CMP #TK_DATA
        BEQ hac0
        JMP synrt
hac0:   JSR getref
        LDX #0
hac1:   STX GLX
        JSR CHRIN
        LDX GLX
        CMP #13
        BEQ hac2
        CPX #80
        BCS hac1
        STA IBUF,X
        INX
        JMP hac1
hac2:
        LDA #13                 ; the KERNAL does not echo RETURN (BASIC prints it)
        JSR CHROUT
        STX SL1
        LDA #<IBUF
        STA SP1
        LDA #>IBUF
        STA SP1+1
        LDA #32
        STA PAD1
        LDY #0
        LDA (IP),Y
        CMP #2
        BEQ hac3
        JSR parsestr
        JSR stnum
        JMP hac4
hac3:   JSR strmove
hac4:   JSR xpeek
        CMP #KW_FROM
        BNE hac9
        JSR xskip1
        JSR xskip1
hac9:   RTS

h_move: JSR xskip1
        LDA #0
        STA MVK
        JSR isnumop
        BCC hmv1
        INC MVK
        JSR opnum
        JSR vpush
        JMP hmv2
hmv1:   JSR opstr
        JSR s1tos2
hmv2:   LDA #KW_TO
        JSR xexpect
hmv3:   JSR xpeek
        CMP #TK_DATA
        BNE hmv9
        JSR getref
        LDA MVK
        BEQ hmv4
        JSR vpeeka
        JSR stnum
        JMP hmv3
hmv4:   JSR s2tos1
        LDY #0
        LDA (IP),Y
        CMP #2
        BEQ hmv5
        JSR parsestr
        JSR stnum
        JMP hmv3
hmv5:   JSR strmove
        JMP hmv3
hmv9:   LDA MVK
        BEQ hmv10
        JMP vdrop
hmv10:  RTS

; the sum of the operands here -> RA
sumlist: JSR rzero
        JSR vpush
sl1:    JSR xpeek
        JSR isopnd
        BCC sl9
        JSR opnum
        JSR copyab
        JSR vpopa
        JSR opadd
        JSR vpush
        JMP sl1
sl9:    JMP vpopa
skiprnd: LDA #KW_ROUNDED
        JMP xopt
; each data name here = the value on the stack top (then dropped)
storelist:
stl1:   JSR xpeek
        CMP #TK_DATA
        BNE stl9
        JSR getref
        JSR vpeeka
        JSR stnum
        JSR skiprnd
        JMP stl1
stl9:   JMP vdrop
; each data name here = itself (op A) the value on the stack top
updlist: STA UOP
ul1:    JSR xpeek
        CMP #TK_DATA
        BNE ul9
        JSR getref
        JSR ldnum
        JSR vpeekb
        JSR doop
        JSR stnum
        JSR skiprnd
        JMP ul1
ul9:    JMP vdrop
doop:   LDA UOP
        BNE do1
        JMP opadd
do1:    CMP #1
        BNE do2
        JMP opsub
do2:    CMP #2
        BNE do3
        JMP opmul
do3:    JMP opdiv
skipops: JSR xpeek
        JSR isopnd
        BCC sko9
        JSR opnum
        JMP skipops
sko9:   RTS

h_add:  JSR xskip1
        JSR sumlist
        JSR vpush
        JSR xpeek
        CMP #KW_GIVING
        BEQ hadg
        LDA #KW_TO
        JSR xexpect
        JSR xsave
        JSR skipops
        JSR xpeek
        CMP #KW_GIVING
        BEQ hadtg
        JSR xrest
        LDA #0
        JMP updlist
hadtg:  JSR xrest
        JSR sumlist
        JSR vpopb
        JSR opadd
        JSR vpush
hadg:   LDA #KW_GIVING
        JSR xexpect
        JMP storelist

h_subtract: JSR xskip1
        JSR sumlist
        JSR vpush
        LDA #KW_FROM
        JSR xexpect
        JSR xsave
        JSR opnum
        JSR xpeek
        CMP #KW_GIVING
        BEQ hsbg
        JSR xrest
        LDA #1
        JMP updlist
hsbg:   JSR xskip1
        JSR vpopb
        JSR opsub
        JSR vpush
        JMP storelist

h_multiply: JSR xskip1
        JSR opnum
        JSR vpush
        LDA #KW_BY
        JSR xexpect
        JSR xsave
        JSR opnum
        JSR xpeek
        CMP #KW_GIVING
        BEQ hmug
        JSR xrest
        LDA #2
        JMP updlist
hmug:   JSR xskip1
        JSR vpopb
        JSR opmul
        JSR vpush
        JMP storelist

h_divide: JSR xskip1
        JSR opnum
        JSR vpush
        JSR xpeek
        CMP #KW_INTO
        BEQ hdvi
        CMP #KW_BY
        BEQ hdvb
        JMP synrt
hdvb:   JSR xskip1
        JSR opnum
        JSR copyab
        JSR vpopa
        LDA #KW_GIVING
        JSR xexpect
        JMP hdvq
hdvi:   JSR xskip1
        JSR xsave
        JSR opnum
        JSR xpeek
        CMP #KW_GIVING
        BEQ hdvig
        JSR xrest
        LDA #3
        JMP updlist
hdvig:  JSR xskip1
        JSR vpopb
; RA / RB into the GIVING names; REMAINDER
hdvq:   JSR vpush
        JSR swapab
        JSR vpush
        JSR swapab
        JSR opdiv
        JSR vpush
        JSR storelist
        JSR xpeek
        CMP #KW_REMAINDER
        BNE hdvq9
        JSR xskip1
        JSR vpopb
        JSR vpopa
        JSR align
        JSR sdiv32
        LDX #3
hdvq1:  LDA RR,X
        STA RA,X
        DEX
        BPL hdvq1
        JSR vpush
        JMP storelist
hdvq9:  JSR vdrop
        JMP vdrop

h_compute: JSR xskip1
        JSR xsave
hco1:   JSR xpeek
        CMP #TK_EQ
        BEQ hco2
        CMP #KW_EQUAL
        BEQ hco2
        CMP #KW_ROUNDED
        BEQ hco1r
        CMP #TK_DATA
        BEQ hco1d
        JMP synrt
hco1r:  JSR xskip1
        JMP hco1
hco1d:  JSR getref
        JMP hco1
hco2:   JSR xskip1
        JSR expr
        JSR vpush
        LDA XP
        STA XP2
        LDA XP+1
        STA XP2+1
        JSR xrest
hco3:   JSR xpeek
        CMP #TK_DATA
        BNE hco4
        JSR getref
        JSR vpeeka
        JSR stnum
        JSR skiprnd
        JMP hco3
hco4:   LDA XP2
        STA XP
        LDA XP2+1
        STA XP+1
        JMP vdrop

h_if:   JSR xskip1
        JSR cond
        PHA
        LDA #KW_THEN
        JSR xopt
        PLA
        BEQ hiff
        JSR exec_list
        JSR xpeek
        CMP #KW_ELSE
        BNE hie
        JSR xskip1
        LDA #0
        JSR skipbr
hie:    JSR xpeek
        CMP #KW_END_IF
        BNE hi9
        JSR xskip1
hi9:    RTS
hiff:   LDA #1
        JSR skipbr
        CMP #KW_ELSE
        BNE hie
        JSR xskip1
        JSR exec_list
        JMP hie
; skip a branch: to END-IF or a period (or ELSE when A = 1) of this IF
skipbr: STA SKE
        LDA #0
        STA SKD
        STA SKP
sk1:    JSR xpeek
        CMP #TK_EOF
        BEQ qsk9
        CMP #TK_PERIOD
        BEQ qsk9
        CMP #KW_IF
        BNE sk2
        INC SKD
        JMP sknx
sk2:    CMP #KW_END_IF
        BNE sk3
        LDA SKD
        BEQ qsk9
        DEC SKD
        JMP sknx
sk3:    CMP #KW_ELSE
        BNE sk4
        LDA SKD
        BNE sknx
        LDA SKE
        BNE qsk9
        JMP sknx
sk4:    CMP #KW_PERFORM
        BNE sk5
        JSR xpeek2
        CMP #TK_PARA
        BEQ sknx
        INC SKP
        JMP sknx
sk5:    CMP #KW_END_PERFORM
        BNE sknx
        LDA SKP
        BEQ qsk9
        DEC SKP
sknx:   JSR xskip1
        JMP sk1
qsk9:    JMP xpeek
; skip an inline PERFORM's statements, past its END-PERFORM
skipperf: LDA #0
        STA SKP
spf1:   JSR xpeek
        CMP #TK_EOF
        BEQ spfbad
        CMP #TK_PERIOD
        BEQ spfbad
        CMP #KW_PERFORM
        BNE spf2
        JSR xpeek2
        CMP #TK_PARA
        BEQ spfn
        INC SKP
        JMP spfn
spf2:   CMP #KW_END_PERFORM
        BNE spfn
        LDA SKP
        BEQ spf9
        DEC SKP
spfn:   JSR xskip1
        JMP spf1
spf9:   JMP xskip1
spfbad: JMP synrt

; PERFORM para [THRU para] [n TIMES | UNTIL c | VARYING i FROM a BY b UNTIL c]
; or the same with statements and END-PERFORM
h_perform: JSR xskip1
        JSR pf_push
        JSR xpeek
        CMP #TK_PARA
        BNE hpinl
        LDY #1
        LDA (XP),Y
        JSR paraptr
        LDY #2
        LDA (Z1),Y
        LDY #F_START
        STA (PF),Y
        LDY #3
        LDA (Z1),Y
        LDY #F_START+1
        STA (PF),Y
        JSR hpend
        JSR xskip1
        JSR xpeek
        CMP #KW_THRU
        BEQ hpthr
        CMP #KW_THROUGH
        BNE hphdr
hpthr:  JSR xskip1
        JSR xpeek
        CMP #TK_PARA
        BEQ hpth2
        JMP synrt
hpth2:  LDY #1
        LDA (XP),Y
        JSR paraptr
        JSR hpend
        JSR xskip1
        JMP hphdr
hpend:  LDY #4
        LDA (Z1),Y
        LDY #F_END
        STA (PF),Y
        LDY #5
        LDA (Z1),Y
        LDY #F_END+1
        STA (PF),Y
        RTS
hpinl:  LDY #F_INL
        LDA #1
        STA (PF),Y
hphdr:  JSR xpeek
        CMP #KW_UNTIL
        BNE hph2
        LDA #2
        JSR hpmode
        JSR xskip1
        LDY #F_COND
        JSR fsetxp
        JSR cond
        LDY #F_RES
        STA (PF),Y
        JMP hpgo
hph2:   CMP #KW_VARYING
        BNE hph3
        LDA #3
        JSR hpmode
        JSR xskip1
        LDY #F_VAR
        JSR fsetxp
        JSR getref
        LDA #KW_FROM
        JSR xexpect
        JSR opnum
        JSR hpvset
        LDA #KW_BY
        JSR xexpect
        JSR opnum
        LDY #F_BY
        LDX #0
hpv1:   LDA RA,X
        STA (PF),Y
        INY
        INX
        CPX #5
        BNE hpv1
        LDA #KW_UNTIL
        JSR xexpect
        LDY #F_COND
        JSR fsetxp
        JSR cond
        LDY #F_RES
        STA (PF),Y
        JMP hpgo
hph3:   CMP #TK_NUM
        BEQ hpt
        CMP #TK_DATA
        BNE hpgo
hpt:    LDA #1
        JSR hpmode
        JSR opnum
        JSR toint
        LDY #F_CNT
        LDA RA
        STA (PF),Y
        INY
        LDA RA+1
        STA (PF),Y
        LDA RA+3
        BPL hpt1
        LDA #0
        STA (PF),Y
        DEY
        STA (PF),Y
hpt1:   LDA #KW_TIMES
        JSR xexpect
hpgo:   LDY #F_INL
        LDA (PF),Y
        BEQ hpg1
        LDY #F_START
        JSR fsetxp
        JMP hploop
hpg1:   LDY #F_AFTER
        JSR fsetxp
hploop: LDY #F_MODE
        LDA (PF),Y
        BNE hpl1
        JSR hpbody
        JMP hpdone
hpl1:   CMP #1
        BNE hpl2
hpl1a:  LDY #F_CNT
        LDA (PF),Y
        INY
        ORA (PF),Y
        BEQ hpdone
        JSR hpbody
        LDY #F_CNT
        LDA (PF),Y
        BNE hpl1b
        INY
        LDA (PF),Y
        SEC
        SBC #1
        STA (PF),Y
        DEY
hpl1b:  LDA (PF),Y
        SEC
        SBC #1
        STA (PF),Y
        JMP hpl1a
hpl2:   LDY #F_RES
        LDA (PF),Y
        BNE hpdone
        JSR hpbody
        LDY #F_MODE
        LDA (PF),Y
        CMP #3
        BNE hpl3
        ; the VARYING name += BY
        LDY #F_VAR
        JSR fgetxp
        JSR getref
        JSR ldnum
        LDY #F_BY
        LDX #0
hpl2a:  LDA (PF),Y
        STA RB,X
        INY
        INX
        CPX #5
        BNE hpl2a
        JSR opadd
        JSR stnum
hpl3:   LDY #F_COND
        JSR fgetxp
        JSR cond
        LDY #F_RES
        STA (PF),Y
        JMP hpl2
hpdone: LDY #F_INL
        LDA (PF),Y
        BEQ hpd2
        LDY #F_AFTER
        LDA (PF),Y
        INY
        ORA (PF),Y
        BNE hpd2
        LDY #F_START
        JSR fgetxp
        JSR skipperf
        JMP pf_pop
hpd2:   LDY #F_AFTER
        JSR fgetxp
        JMP pf_pop
hpmode: LDY #F_MODE
        STA (PF),Y
        RTS
; the VARYING name = RA
hpvset: JSR vpush
        JSR xsave
        LDY #F_VAR
        JSR fgetxp
        JSR getref
        JSR vpopa
        JSR stnum
        JMP xrest
hpbody: LDY #F_INL
        LDA (PF),Y
        BEQ hpb2
        LDY #F_START
        JSR fgetxp
        JSR exec_list
        LDA #KW_END_PERFORM
        JSR xexpect
        LDY #F_AFTER
        JMP fsetxp
hpb2:   LDY #F_START
        JSR fgetxp
        JMP run_range

h_go:   JSR xskip1
        LDA #KW_TO
        JSR xopt
        JSR xpeek
        CMP #TK_PARA
        BEQ hgo1
        JMP synrt
hgo1:   LDY #1
        LDA (XP),Y
        JSR paraptr
        LDY #2
        LDA (Z1),Y
        STA XP
        INY
        LDA (Z1),Y
        STA XP+1
        RTS
h_stop: JMP rt_stop
h_exit: JSR xskip1
        JSR xpeek
        CMP #KW_PROGRAM
        BNE hex9
        JMP rt_stop
hex9:   RTS
h_continue: JMP xskip1

; CALL "NAME" [USING a b ...]: the C64's extras
h_call: JSR xskip1
        JSR xpeek
        CMP #TK_STR
        BEQ hcl0
        JMP synrt
hcl0:   LDY #1
        LDA (XP),Y
        STA NLEN
        TAX
        LDY #2
        LDX #0
hcl1:   CPX NLEN
        BEQ hcl2
        LDA (XP),Y
        STA NAME,X
        INY
        INX
        CPX #30
        BNE hcl1
hcl2:   LDA #0
        STA NAME,X
        LDA #<calltab
        STA Z0
        LDA #>calltab
        STA Z0+1
        JSR lookup
        BCS hcl3
        JSR rterr
        .byte "UNKNOWN CALL",0
hcl3:   LDY #0
        LDA (Z0),Y
        STA CFLG
        INY
        LDA (Z0),Y
        STA CADR
        INY
        LDA (Z0),Y
        STA CADR+1
        JSR xskip1
        LDA #KW_USING
        JSR xopt
        LDA #0
        STA CI
hcl4:   LDA CFLG
        AND #$0F
        CMP CI
        BEQ hcl5
        JSR opnum
        JSR toint
        LDA CI
        ASL
        TAX
        LDA RA
        STA CARG,X
        LDA RA+1
        STA CARG+1,X
        INC CI
        JMP hcl4
hcl5:   LDA CFLG
        BPL hcl6
        JSR xpeek
        CMP #TK_DATA
        BEQ hcl5a
        JMP synrt
hcl5a:  JSR getref
hcl6:   LDX #7
hcl7:   LDA CARG,X
        STA IA,X
        DEX
        BPL hcl7
        LDA IA
        LDX IA+1
        JSR hcall
        BIT CFLG
        BPL hcl9
        STA RA
        STX RA+1
        LDA #0
        BIT CFLG                ; ($40: Y the third byte, TIMER's)
        BVC hcl8
        TYA
hcl8:   STA RA+2
        LDA #0
        STA RA+3
        STA RA+4
        JMP stnum
hcl9:   RTS
hcall:  JMP (CADR)

; ===================================================================
; entries: RUN (in the editor), and a program made by MAKE (rt_main)
; ===================================================================
autorun: JSR basout             ; the tables are under BASIC's ROM
        TSX
        STX CSP
        LDA #$FF
        STA CURLINE
        STA CURLINE+1
        JSR prep
        JMP cobrun

calltab: .byte "CLS",0,0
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
        .byte "POKE",0,2
        .word rt_poke
        .byte "RANDOM",0,$81
        .word rt_rnd
        .byte "KEY",0,$80
        .word rt_key
        .byte "JOY",0,$81
        .word rt_joy
        .byte "PEEK",0,$81
        .word rt_peek
        .byte "TIMER",0,$C0
        .word rt_ti
        .byte 0
