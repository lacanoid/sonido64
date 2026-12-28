; LOGO's machine code, at $3200: the split screen, a line. Its bytes are the
; X lines in logo-turtle.fth (assembled with languages/asm6502.py)
CINV  = $0314
NMINV = $0318
STKEY = $91
SFDX  = $CB
QTSW  = $D4
IRQEX = $EA81         ; the KERNAL's: Y X A pulled, RTI
VICR  = $D012
        JMP split      ; +0
        JMP nmi        ; +3
mode:   .byte 0        ; +6 1 the drawing above, 0 all text
spr:    .byte 0        ; +7 the turtle: 1 shown
stop:   .byte 0        ; +8 RUN/STOP was pressed
held:   .byte 0        ; +9 STKEY as the KERNAL left it
old:    .word 0        ; +10 the IRQ before
oldn:   .word 0        ; +12 the NMI before
        JMP line       ; +14 ( dx dy px py -- )
hue:    .byte 1        ; +17 ink x 16 + paper
        JMP on         ; +18
        JMP off        ; +21
on:     SEI            ; the split screen on; the turtle's sprite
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
        LDA #200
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
        LDX #8         ; (the turtle there takes cycles)
        LDA $D001
        CMP #182
        BCC w1
        DEX
w1:     LDA VICR
        CMP #202
        BCC w1
w2:     DEX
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
        JMP IRQEX
low:    LDA #200
        STA VICR
        LDA SFDX
        CMP #4         ; F1: all text
        BNE k1
        LDA #0
        STA mode
k1:     CMP #5         ; F3: the drawing
        BNE k2
        LDA #1
        STA mode
k2:     LDA mode
        BEQ k3
        LDA $DD00
        AND #$FC
        ORA #2
        STA $DD00
        LDA #$60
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

; line: from the dot px py (0-320, 0-152: the last ones come in again
; opposite), dx to the right and dy down; over an edge likewise. Bresenham.
SLO   = $30           ; FORTH's data stack
SHI   = $60
ADR   = $FB           ; the dot's byte
CELL  = $FD           ; its cell's colours
line:   LDA SLO,X
        CMP #152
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
        LDA #0
        SEC
l3:     ROR
        DEY
        BPL l3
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
        LDA (ADR),Y
        ORA mask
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
        CMP #19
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
        LDA #18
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
        ORA #$58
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
        LDY #0
        LDA hue
        STA (CELL),Y
        RTS
PB      = $3FCA
in      = $3FC0       ; variables, not in the bytes to load
mask    = $3FC1
row     = $3FC2
col     = $3FC3
long    = $3FC4
left    = $3FC6
debt    = $3FC8
