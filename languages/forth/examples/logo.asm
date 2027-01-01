; LOGO's machine code: the split screen, a line, the turtle's picture, the
; editor. mkdemo.py assembles it for THE-CODE (logo-turtle.fth) and puts it
; into the made program there. Variables: at VARS, not in the bytes
CINV  = $0314
NMINV = $0318
STKEY = $91
SFDX  = $CB
QTSW  = $D4
IRQEX = $EA81         ; the KERNAL's: Y X A pulled, RTI
VICR  = $D012
SHFLAG = $028D
VARS  = $6F40
SLO   = $30           ; FORTH's data stack
SHI   = $60
PB      = VARS        ; the line's
in      = VARS+1
mask    = VARS+2
row     = VARS+3
col     = VARS+4
long    = VARS+5
left    = VARS+7
debt    = VARS+9
        JMP split      ; +0
        JMP nmi        ; +3
mode:   .byte 0        ; +6 1 the drawing above, 0 all text, 2 all drawing
spr:    .byte 0        ; +7 the turtle: 1 shown
stop:   .byte 0        ; +8 RUN/STOP was pressed
held:   .byte 0        ; +9 STKEY as the KERNAL left it
old:    .word 0        ; +10 the IRQ before
oldn:   .word 0        ; +12 the NMI before
        JMP line       ; +14 ( dx dy px py -- )
hue:    .byte 1        ; +17 ink x 16 + paper
        JMP on         ; +18
        JMP off        ; +21
drawn:  .byte 0        ; +24 there is a drawing (F1 F3 F5 work)
wipes:  .byte 0        ; +25 $80 the pen rubs out
        .byte 0,0,0    ; +26
        JMP edit       ; +29 ( -- key ) the editor, below
        JMP turtle     ; +32 ( u v s c -- )
        JMP same       ; +35 ( addr len counted -- f )
        JMP letter     ; +38 ( c -- f ) not a space or a sign
        JMP paper      ; +41 ( colour -- )
on:     STX xs         ; the split screen on; the turtle's sprite, empty,
        LDX #63        ;  and one that stays so for below the split
        LDA #0
on1:    STA $5F40,X
        STA $2DC0,X
        DEX
        BPL on1
        LDA #$7D
        STA $63F8
        LDA #$B7
        STA $07F8
        LDX xs
        SEI
        LDA #$7F
        STA $DC0D
        LDA CINV
        STA old
        LDA CINV+1
        STA old+1
        LDA NMINV
        STA oldn
        LDA NMINV+1
        STA oldn+1
        LDA #<split
        STA CINV
        LDA #>split
        STA CINV+1
        LDA #<nmi
        STA NMINV
        LDA #>nmi
        STA NMINV+1
        LDA #$1B
        STA $D011
        LDA #208       ; (the text begins at row 20, line 211)
        STA VICR
        LDA #5
        STA $D027
        LDA #0
        STA $D017
        STA $D01C
        STA $D01D
        LDA #$FF
        STA $D019
        LDA #1
        STA $D01A
        CLI
        RTS
off:    SEI            ; all as it was
        LDA #0
        STA $D01A
        STA $D015
        LDA old
        STA CINV
        LDA old+1
        STA CINV+1
        LDA oldn
        STA NMINV
        LDA oldn+1
        STA NMINV+1
        LDA #$1B
        STA $D011
        LDA #$15
        STA $D018
        LDA $DD00
        ORA #3
        STA $DD00
        LDA #$81
        STA $DC0D
        CLI
        RTS
split:  LDA #$FF
        STA $D019
        LDA VICR
        CMP #230
        BCS low
        LDA #251
        STA VICR
        LDA mode
        CMP #2         ; (all drawing)
        BEQ w3
        LDY #8         ; the three stores: after line 210's dots, before
        LDA $D001      ;  211's characters (the turtle there takes cycles)
        CMP #190
        BCC w0
        DEY
w0:     LDX #209
w1:     CPX VICR
        BCS w1
w2:     DEY
        BNE w2
        LDA $DD00
        ORA #3
        LDX #$15
        LDY #$1B
        STY $D011
        STX $D018
        STA $DD00
        LDA #0
        STA $D015
w3:     JMP IRQEX
low:    LDA #208       ; (the text begins at row 20, line 211)
        STA VICR
        LDA drawn
        BEQ k2
        LDA SFDX       ; F1 all text, F3 both, F5 all drawing
        SEC
        SBC #4
        CMP #3
        BCS k2
        STA mode
k2:     LDA mode
        BEQ k3
        LDA $DD00
        AND #$FC
        ORA #2
        STA $DD00
        LDA #$80
        STA $D018
        LDA #$3B
        STA $D011
        LDA spr
        STA $D015
k3:     LDA #>back     ; the IRQ before as a subroutine
        PHA
        LDA #<back
        PHA
        PHP
        PHA
        PHA
        PHA
        JMP (old)
back:   LDA STKEY
        STA held
        CMP #$7F
        BNE b1
        STA stop
        LDA #$FF       ; (FORTH's loops do not see it)
        STA STKEY
b1:     LDA #0
        STA QTSW
        JMP IRQEX
nmi:    PHA
        LDA held
        CMP #$7F
        BNE n1
        STA STKEY
        LDA $DD00
        ORA #3
        STA $DD00
n1:     PLA
        JMP (oldn)

; turtle: the sprite's 16 x 16 dots, each looked up in the portrait turned:
; u v the place in it of the first (8.8 bits), s c the sine and cosine:
; a column on is u + c, v - s; a row down u + s, v + c
SHAPE  = $5F40
CU     = $FB
CV     = $FD
portrait = $7136       ; (behind the sines)
tbits  = VARS+48
tcol   = VARS+50
trow   = VARS+51
turtle: LDA #0
        STA trow
tu1:    LDA SLO+3,X
        STA CU
        LDA SHI+3,X
        STA CU+1
        LDA SLO+2,X
        STA CV
        LDA SHI+2,X
        STA CV+1
        LDA #16
        STA tcol
tu2:    LDA CU+1
        ORA CV+1
        AND #$F0
        BNE tu4        ; (outside; carry: below)
        LDA CU+1       ; (its right half is the left one's mirror)
        CMP #8
        BCC tu3
        EOR #15
tu3:    TAY
        LDA tdot,Y
        LDY CV+1
        AND portrait,Y
        BEQ tu4
        SEC
        BCS tu5
tu4:    CLC
tu5:    ROL tbits+1
        ROL tbits
        CLC
        LDA CU
        ADC SLO,X
        STA CU
        LDA CU+1
        ADC SHI,X
        STA CU+1
        SEC
        LDA CV
        SBC SLO+1,X
        STA CV
        LDA CV+1
        SBC SHI+1,X
        STA CV+1
        DEC tcol
        BNE tu2
        LDY trow
        LDA tbits
        STA SHAPE,Y
        LDA tbits+1
        STA SHAPE+1,Y
        INY
        INY
        INY
        STY trow
        CLC
        LDA SLO+3,X
        ADC SLO+1,X
        STA SLO+3,X
        LDA SHI+3,X
        ADC SHI+1,X
        STA SHI+3,X
        CLC
        LDA SLO+2,X
        ADC SLO,X
        STA SLO+2,X
        LDA SHI+2,X
        ADC SHI,X
        STA SHI+2,X
        CPY #48
        BEQ tu6
        JMP tu1
tu6:
        INX
        INX
        INX
        INX
        RTS
tdot:   .byte $80,$40,$20,$10,8,4,2,1
; same: is the text the counted one?
same:   LDA SLO,X
        STA CU
        LDA SHI,X
        STA CU+1
        LDA SLO+2,X
        STA CV
        LDA SHI+2,X
        STA CV+1
        LDY #0
        LDA (CU),Y
        EOR SLO+1,X
        INX
        INX
        TAY
        BNE no
        LDA (CU),Y
        TAY
        BEQ yes
sa1:    LDA (CU),Y
        DEY
        CMP (CV),Y
        BNE no
        TYA
        BNE sa1
yes:    LDA #$FF
        BNE flag
no:     LDA #0
flag:   STA SLO,X
        STA SHI,X
        RTS
letter: LDA SLO,X
        CMP #33
        BCC no
        LDY #10
le1:    CMP signs,Y
        BEQ no
        DEY
        BPL le1
        BMI yes
signs:  .byte "()*+-/<=>[]"
; paper: every cell keeps its ink
paper:  LDA SLO,X
        INX
        AND #15
        STA tcol
        LDA hue
        AND #$F0
        ORA tcol
        STA hue
        LDA #0
        STA CU
        LDA #$60       ; TINTS
        STA CU+1
        LDY #0
pp1:    LDA (CU),Y
        AND #$F0
        ORA tcol
        STA (CU),Y
        INY
        BNE pp2
        INC CU+1
pp2:    CPY #232       ; (behind the last the sprite's pointer)
        BNE pp1
        LDA CU+1
        CMP #$63       ; TINTS + 3 pages
        BNE pp1
        RTS
; line: from the dot px py (0-320, 0-200: the last ones come in again
; opposite), dx to the right and dy down; over an edge likewise. Bresenham.
ADR   = $FB           ; the dot's byte
CELL  = $FD           ; its cell's colours
line:   LDA SLO,X
        CMP #200
        BNE l1
        LDA #0
l1:     PHA
        LSR
        LSR
        LSR
        STA row
        PLA
        AND #7
        STA in
        LDA SLO+1,X
        PHA
        AND #7
        TAY
        LDA tdot,Y
        STA mask
        LDA SHI+1,X
        LSR
        PLA
        ROR
        LSR
        LSR
        CMP #40        ; (px 320)
        BNE l2
        LDA #0
l2:     STA col
l4:     LDY #1         ; down or up, its length
        LDA SHI+2,X
        BPL l5
        LDY #0
        JSR neg2
l5:     LDA dirl,Y
        STA side+1
        LDA dirh,Y
        STA side+2
        INX
        LDY #3
        LDA SHI+2,X
        BPL l6
        LDY #2
        JSR neg2
l6:     LDA dirl,Y
        STA fore+1
        LDA dirh,Y
        STA fore+2
        LDA SLO+2,X    ; the longer one leads
        CMP SLO+1,X
        LDA SHI+2,X
        SBC SHI+1,X
        BCS l7
        LDA SLO+2,X
        LDY SLO+1,X
        STY SLO+2,X
        STA SLO+1,X
        LDA SHI+2,X
        LDY SHI+1,X
        STY SHI+2,X
        STA SHI+1,X
        LDA fore+1
        LDY side+1
        STY fore+1
        STA side+1
        LDA fore+2
        LDY side+2
        STY fore+2
        STA side+2
l7:     LDA SLO+2,X
        STA long
        STA left
        LDA SHI+2,X
        STA long+1
        STA left+1
        LSR
        STA debt+1
        LDA long
        ROR
        STA debt
        JSR place
        JSR dot
l8:     LDA left
        BNE l9
        LDA left+1
        BEQ la
        DEC left+1
l9:     DEC left
fore:   JSR right
        SEC
        LDA debt
        SBC SLO+1,X
        STA debt
        LDA debt+1
        SBC SHI+1,X
        STA debt+1
        BPL lb
        CLC
        LDA debt
        ADC long
        STA debt
        LDA debt+1
        ADC long+1
        STA debt+1
side:   JSR down
lb:     JSR dot
        JMP l8
la:     INX
        INX
        INX
        RTS
neg2:   SEC
        LDA #0
        SBC SLO+2,X
        STA SLO+2,X
        LDA #0
        SBC SHI+2,X
        STA SHI+2,X
        RTS
dirl:   .byte <up,<down,<gleft,<right
dirh:   .byte >up,>down,>gleft,>right
dot:    LDY #0
        LDA mask
        BIT wipes
        BMI do1
        ORA (ADR),Y
        STA (ADR),Y
        RTS
do1:    EOR #$FF
        AND (ADR),Y
        STA (ADR),Y
        RTS
right:  LSR mask
        BNE r9
        ROR mask
        INC col
        LDA col
        CMP #40
        BNE place
        LDA #0
        BEQ setcol
gleft:  ASL mask
        BNE r9
        ROL mask
        DEC col
        BPL place
        LDA #39
setcol: STA col
        BPL place
down:   LDA ADR
        AND #7
        CMP #7
        BEQ d1
        INC ADR
r9:     RTS
d1:     LDA #0
        STA in
        INC row
        LDA row
        CMP #25
        BNE place
        LDA #0
        BEQ setrow
up:     LDA ADR
        AND #7
        BEQ u1
        DEC ADR
        RTS
u1:     LDA #7
        STA in
        DEC row
        BPL place
        LDA #24
setrow: STA row
place:  LDA ADR        ; ADR and CELL from row, col, in; the cell's colours
        AND #7         ; (to a side the line in the cell stays)
        LDY in
        BPL p1
        TAY
p1:     STY PB
        LDY #255
        STY in
        LDA row        ; row * 40 + col
        ASL
        ASL
        ADC row
        ASL
        ASL
        STA CELL
        LDA #0
        ROL
        ASL CELL
        ROL
        TAY
        LDA CELL
        CLC
        ADC col
        STA CELL
        BCC p2
        INY
p2:     STY ADR+1
        STA ADR
        TYA
        ORA #$60
        STA CELL+1
        ASL ADR        ; * 8: the picture's bytes
        ROL ADR+1
        ASL ADR
        ROL ADR+1
        ASL ADR
        ROL ADR+1
        LDA ADR
        ORA PB
        STA ADR
        LDA ADR+1
        ORA #$40
        STA ADR+1
        BIT wipes
        BMI p3
        LDY #0
        LDA hue
        STA (CELL),Y
p3:     RTS

; edit: a text changed on the screen until a key that ends it: 3 (RUN/STOP,
; CTRL + C), 7 (CTRL + G), in a line 13 too. The text lies from tbeg to tend
; (RETURNs between its lines), at most to tlim; cur is the cursor, top the
; screen's first character. row0 is the first row, rown the one after the
; last; wide 39 and "!" where a line goes on (the editor), or 40 (a line,
; which begins in column 1, behind its prompt). lastn, last: the line before.
CHROUT = $FFD2
GETIN = $FFE4
PLOT  = $FFF0
LDTB2 = $ECF0
NDX   = $C6
TIME  = $A0
TBLX  = $D6
INK   = $0286
P     = $14           ; FORTH's N0-N7
Q     = $16
SCR   = $18
TNT   = $1A
tbeg  = VARS+16
tend  = VARS+18
tlim  = VARS+20
cur   = VARS+22
top   = VARS+24
row0  = VARS+26
rown  = VARS+27
wide  = VARS+28
lastn = VARS+29
last  = $6E00
crow  = VARS+30
ccol  = VARS+31
erow  = VARS+32
xs    = VARS+33
n     = VARS+34
wcol  = VARS+35
r     = VARS+36
under = VARS+37
rs    = VARS+38

edit:   STX xs
        JSR paint
        JMP ed2
ed0:    NOP            ; (ed1 - 1)
ed1:    LDA NDX        ; (keys wait: the screen later)
        BNE ed2
        JSR paint
ed2:    JSR getk
        LDX #NKEYS-1
ed3:    CMP keys,X
        BEQ ed4
        DEX
        BPL ed3
        TAY            ; no command: a character?
        AND #$7F
        CMP #32
        BCC ed1
        TYA
        JSR insert
        JMP ed1
ed4:    CPX #3
        BCC ed5        ; 3, 7: the end
        LDA #>ed0      ; (its RTS: to ed1)
        PHA
        LDA #<ed0
        PHA
        LDA kh,X
        PHA
        LDA kl,X
        PHA
        LDA wide       ; Z: 40, a line
        CMP #40
        RTS
ed5:    CMP #13
        BNE ed6
        LDY wide
        CPY #40
        BEQ ed6
        JSR insert
        JMP ed1
ed6:    PHA
        JSR paint
        PLA
        LDX xs
        DEX
        STA $30,X
        LDA #0
        STA $60,X
        RTS
keys:   .byte 3,7,13,145,94,16,17,14,157,95,29,1,12,6,2,15,20,4,11,19,147
NKEYS = 21
kl:     .byte 0,0,0,<xup-1,<xup-1,<xup-1,<xdown-1,<xdown-1,<xleft-1,<xleft-1,<xright-1
        .byte <xhead-1,<xtail-1,<xpage-1,<xback-1,<xopen-1,<xdel-1,<xrub-1,<xkill-1,<xmid-1,<xclr-1
kh:     .byte 0,0,0,>xup-1,>xup-1,>xup-1,>xdown-1,>xdown-1,>xleft-1,>xleft-1,>xright-1
        .byte >xhead-1,>xtail-1,>xpage-1,>xback-1,>xopen-1,>xdel-1,>xrub-1,>xkill-1,>xmid-1,>xclr-1

getk:   JSR swap       ; a key; the cursor blinks
gk1:    JSR GETIN
        CMP #0
        BNE gk2
        LDA TIME+2
        EOR under
        AND #$10
        BEQ gk1
        JSR swap
        JMP gk1
gk2:    PHA
        LDA under
        AND #$20
        BEQ gk3
        JSR swap
gk3:    PLA
        RTS
swap:   LDX crow
        JSR rowad
        LDY ccol
        LDA (SCR),Y
        EOR #$80
        STA (SCR),Y
        LDA under      ; $20: reversed now; $10: the clock's bit then
        AND #$20
        EOR #$20
        STA under
        LDA TIME+2
        AND #$10
        ORA under
        STA under
        RTS

rowad:  LDA LDTB2,X    ; row X: SCR, TNT
        STA SCR
        STA TNT
        LDA #$04
        CPX #7
        BCC ra1
        LDA #$05
        CPX #13
        BCC ra1
        LDA #$06
        CPX #20
        BCC ra1
        LDA #$07
ra1:    STA SCR+1
        CLC
        ADC #$D4
        STA TNT+1
        RTS

paint:  LDA top
        STA P
        LDA top+1
        STA P+1
        LDA #$FF
        STA crow
        STA erow
        LDX row0
        LDY #1         ; (a line: behind the prompt)
        LDA wide
        CMP #40
        BEQ pa1
        DEY
pa1:    STX r
        JSR rowad
pa2:    LDA P          ; the cursor here?
        CMP cur
        BNE pa3
        LDA P+1
        CMP cur+1
        BNE pa3
        CPY #40
        BEQ pa3        ; (on the next row)
        LDA r
        STA crow
        STY ccol
pa3:    JSR atend
        BCC pa4
        CPY #40
        BEQ pa9        ; (on the next row)
        LDA erow       ; the text's end
        BPL pa5
        LDA r
        STA erow
        BPL pa5
pa4:    STY wcol
        LDY #0
        LDA (P),Y
        LDY wcol
        CMP #13
        BEQ pa6
        CPY wide
        BEQ pa7
        JSR scode
        STA (SCR),Y
        LDA INK
        STA (TNT),Y
        INY
        JSR pnext
        JMP pa2
pa6:    JSR pnext      ; a RETURN: spaces to the edge
pa5:    LDA #32
pa8:    CPY #40
        BCS pa9
        STA (SCR),Y
        INY
        BNE pa8
pa7:    CPY #40        ; the line goes on
        BEQ pa9
        LDA #33
        STA (SCR),Y
        LDA INK
        STA (TNT),Y
pa9:    LDY #0
        LDX r
        INX
        LDA wide       ; (a line: only its own rows)
        CMP #40
        BNE pb1
        JSR atend
        BCC pb1
        LDA erow
        BPL pb2        ; (else its end is column 0 of the next row)
pb1:    CPX rown
        BCS pb2
        JMP pa1
pb2:    LDA crow
        BMI pb4
        RTS
pb4:    LDA wide       ; the cursor is not on the screen
        CMP #40
        BEQ pb5
        JSR centre
        JMP paint
pb5:    LDX #24        ; a line: the screen up a row, or two
        LDY #0
        CLC
        JSR PLOT
        LDA #13
        JSR CHROUT
        LDA row0
        CLC
        ADC TBLX
        SEC
        SBC #25
        STA row0
        JMP paint

atend:  LDA P          ; C: P is the text's end
        CMP tend
        LDA P+1
        SBC tend+1
        RTS
pnext:  INC P
        BNE pn1
        INC P+1
pn1:    RTS
scode:  CMP #255       ; PETSCII to a screen code
        BNE sc1
        LDA #126
sc1:    CMP #64
        BCC sc3
        CMP #96
        BCC sc4
        CMP #128
        BCC sc5
        CMP #192
        BCC sc4
        SBC #64
sc4:    SEC
        SBC #64
        RTS
sc5:    SEC
        SBC #32
sc3:    RTS

curp:   LDA cur        ; P = cur
        STA P
        LDA cur+1
        STA P+1
        RTS
pcur:   LDA P          ; cur = P
        STA cur
        LDA P+1
        STA cur+1
        RTS
bk1:   LDA P          ; P one back; C clear: it was the beginning
        CMP tbeg
        BNE ba1
        LDA P+1
        CMP tbeg+1
        BNE ba1
        CLC
        RTS
ba1:    LDA P
        BNE ba2
        DEC P+1
ba2:    DEC P
        SEC
        RTS
stopq:  JSR atend      ; Z: P is at a RETURN or the end
        BCS sq1
        LDY #0
        LDA (P),Y
        CMP #13
        RTS
sq1:    LDA #0
        RTS
lhead:  JSR bk1       ; P to its line's beginning
        BCC lh1
        LDY #0
        LDA (P),Y
        CMP #13
        BNE lhead
        JMP pnext
lh1:    RTS
; rowof: P to the beginning of its row on the screen, n how far it was in
rowof:  LDA P
        STA Q
        LDA P+1
        STA Q+1
        JSR lhead
ro1:    SEC
        LDA Q
        SBC P
        STA n
        LDA Q+1
        SBC P+1
        BNE ro2
        LDA n
        CMP #39
        BCC ro3
        BNE ro2
        LDY #0         ; 39 in: the row's last place, if nothing follows
        LDA Q
        CMP tend
        LDA Q+1
        SBC tend+1
        BCS ro3
        LDA (Q),Y
        CMP #13
        BEQ ro3
ro2:    CLC
        LDA P
        ADC #39
        STA P
        BCC ro1
        INC P+1
        BNE ro1
ro3:    RTS
goto:   LDX n          ; cur: n in from P, a row's beginning, or its end
        BEQ go3
go1:    JSR stopq
        BEQ go3
        JSR pnext
        DEX
        BNE go1
        LDA n
        CMP #39
        BNE go3
        JSR stopq
        BEQ go3
        JSR bk1
go3:    JMP pcur
rup:    JSR curp       ; a row up; C clear: there is none
        JSR rowof
        LDA n
        PHA
        JSR bk1
        BCC ru1
        JSR rowof
        PLA
        STA n
        JSR goto
        SEC
        RTS
ru1:    PLA
        RTS
rdown:  JSR curp
        JSR rowof
        LDX #39
rd1:    JSR stopq
        BEQ rd2
        JSR pnext
        DEX
        BNE rd1
        JSR stopq
        BNE goto
rd2:    JSR atend
        BCS rd3
        JSR pnext
        JMP goto
rd3:    RTS
centre: LDA cur        ; the cursor's row in the middle
        PHA
        LDA cur+1
        PHA
        LDA #11
        STA r
ce1:    JSR rup
        BCC ce2
        DEC r
        BNE ce1
ce2:    JSR curp
        JSR rowof
        LDA P
        STA top
        LDA P+1
        STA top+1
        PLA
        STA cur+1
        PLA
        STA cur
        RTS

xup:    BEQ xlast
        JMP rup
xdown:  BEQ xx
        JMP rdown
xlast:  LDX #0         ; the line before, once more
xl1:    CPX lastn
        BEQ xx
        LDA last,X
        STX wcol
        JSR insert
        LDX wcol
        INX
        BNE xl1
xx:     RTS
xleft:  JSR curp
        JSR bk1
        JMP pcur
xright: JSR curp
        JSR atend
        BCS xx
        JSR pnext
        JMP pcur
xhead:  JSR curp
        JSR lhead
        JMP pcur
xtail:  JSR curp
xt1:    JSR stopq
        BEQ xt2
        JSR pnext
        JMP xt1
xt2:    JMP pcur
xpage:  LDA #22
        STA rs
xp1:    JSR rdown
        DEC rs
        BNE xp1
        RTS
xback:  LDA #22
        STA rs
xb1:    JSR rup
        DEC rs
        BNE xb1
        RTS
xmid:   BEQ xx
        JMP centre
xopen:  BEQ xx
        LDA #13
        JSR insert
        JMP xleft
xclr:   BNE xx         ; CLR: a line gone, the text screen too
        LDA tbeg
        STA cur
        STA tend
        LDA tbeg+1
        STA cur+1
        STA tend+1
        LDA #147
        JSR CHROUT
        LDX #0
        LDA mode
        BEQ xc1
        LDX #20
xc1:    STX row0
        LDY #0
        CLC
        JSR PLOT
        LDA #63
        JMP CHROUT
xdel:   JSR curp       ; the character before
        JSR bk1
        BCC cu9
        JSR pcur
xrub:   JSR curp       ; the one here
        JSR atend
        BCS cu9
        JSR pnext
        JMP cutout
xkill:  JSR curp       ; to the line's end, or the RETURN there
        JSR stopq
        BEQ xrub
xk1:    JSR pnext
        JSR stopq
        BNE xk1
cutout: LDA cur        ; from cur to P: away
        STA Q
        LDA cur+1
        STA Q+1
        LDY #0
cu1:    JSR atend
        BCS cu2
        LDA (P),Y
        STA (Q),Y
        JSR pnext
        INC Q
        BNE cu1
        INC Q+1
        BNE cu1
cu2:    LDA Q
        STA tend
        LDA Q+1
        STA tend+1
cu9:    RTS
insert: STA n          ; A before the cursor
        LDA tend
        CMP tlim
        LDA tend+1
        SBC tlim+1
        BCS in9
        LDA tend
        STA P
        LDA tend+1
        STA P+1
in1:    LDA P
        CMP cur
        BNE in2
        LDA P+1
        CMP cur+1
        BEQ in3
in2:    LDY #0
        JSR ba1
        LDA (P),Y
        INY
        STA (P),Y
        JMP in1
in3:    LDY #0
        LDA n
        STA (P),Y
        INC tend
        BNE in4
        INC tend+1
in4:    INC cur
        BNE in9
        INC cur+1
in9:    RTS
;@DATA the second piece, at SINES: behind the drawing, in LOGO's room
SLO    = $30
SHI    = $60
sines:; 0 to 90 degrees, x 16384
        .word 0,286,572,857,1143,1428,1713,1997,2280
        .word 2563,2845,3126,3406,3686,3964,4240,4516,4790
        .word 5063,5334,5604,5872,6138,6402,6664,6924,7182
        .word 7438,7692,7943,8192,8438,8682,8923,9162,9397
        .word 9630,9860,10087,10311,10531,10749,10963,11174,11381
        .word 11585,11786,11982,12176,12365,12551,12733,12911,13085
        .word 13255,13421,13583,13741,13894,14044,14189,14330,14466
        .word 14598,14726,14849,14968,15082,15191,15296,15396,15491
        .word 15582,15668,15749,15826,15897,15964,16026,16083,16135
        .word 16182,16225,16262,16294,16322,16344,16362,16374,16382
        .word 16384
portrait:
        .byte $00   ; ................
        .byte $01   ; .......##.......
        .byte $03   ; ......####......
        .byte $03   ; ......####......
        .byte $31   ; ..##...##...##..
        .byte $3B   ; ..###.####.###..
        .byte $1F   ; ...##########...
        .byte $0F   ; ....########....
        .byte $1F   ; ...##########...
        .byte $1F   ; ...##########...
        .byte $1F   ; ...##########...
        .byte $1F   ; ...##########...
        .byte $0F   ; ....########....
        .byte $3F   ; ..############..
        .byte $3B   ; ..###.####.###..
        .byte $01   ; .......##.......
sin:    SEC            ; ( degrees, 0-359 -- its sine )
        LDA SLO,X
        SBC #180
        TAY
        LDA SHI,X
        SBC #0
        PHP
        BCS sn1
        LDY SLO,X
sn1:    TYA
        CMP #91
        BCC sn2
        EOR #$FF
        ADC #180
sn2:    ASL
        TAY
        LDA sines,Y
        STA SLO,X
        LDA sines+1,Y
        STA SHI,X
        PLP
        BCC sn3
        LDA #0
        SBC SLO,X
        STA SLO,X
        LDA #0
        SBC SHI,X
        STA SHI,X
sn3:    RTS
