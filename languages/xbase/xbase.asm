; ===================================================================
; RUN64 XBASE: a small dBase III (docs/languages/XBASE.md; xbase/README.md). The
; prompt, the statements and the expressions are read from the text each
; time (no tokens). All text inside is ASCII, as in the .DBF: turned at the
; keyboard, the screen and a program's load (p2a, a2p).
; The open table is whole in memory from TAB up, a blank record after its
; last (EOF's, and the next APPEND's); the programs running from TOPMEM
; down. On the C128 the table is in bank 1, and the current record comes to
; TAB and goes back (rcget, rcput). xbuild.py: .err "X", .prs "X", .movw A,B, .nil A, JEQ ... far.
; ===================================================================
SH_ID  = 'X'
TP     = $02          ; the text being read
FP0    = $04          ; a field's entry (FLD)
REC    = $06          ; the current record
Z0     = $0D          ; scratch (comp.asm's too)
Z1     = $0F
Z2     = $11
Z3     = $13
PC     = $15          ; the program's next line
CURL   = $17          ;  the one running
MS     = $19
MD     = $1B
MC     = $1D
JV     = $1F          ; the scans' call
VA     = $2B          ; a value: type N C D L; N: 6 bytes signed, the scale;
VB     = $33          ;  C D: length, address; L: 0 or 1
VR     = $3B          ; (6) a product, a remainder
VT     = $41          ; (6)
SP1    = $47
SP2    = $49
SL1    = $4B
SL2    = $4C
TSP    = $4D          ; the temporary texts' end
RN     = $4F          ; the record's number
NR     = $51          ; the records
RL     = $53          ; a record's length
TEND   = $55          ; the blank record after the last
PTOP   = $57          ; the room's end (the programs')
VEND   = $59          ; the variables' end
W0     = $5B          ; scratch words
W1     = $5D
W2     = $5F
B0     = $61          ; scratch bytes
B1     = $62
B2     = $63
B3     = $64
VSP    = $65          ; the value stack
ABASE  = $66          ; a function's arguments: where,
ARGC   = $67          ;  how many
Z4     = $68

NFLD   = 32
FE_TYP = 11           ; a field's entry: the name (11), type, width,
FE_W   = 12           ;  decimals, its place in the record (2)
FE_D   = 13
FE_O   = 14
VSTKN  = 208
TBUFN  = 1024
VARSN  = 1536                   ; (TOPMEM, the end of our RAM: xbuild.py)
.ifdef C128
FTAB   = $0400                  ; bank 1: the table, from here
                                ;  up to FTOP (xbuild.py)
FSIZE  = FTOP-FTAB
FZ     = $30                    ; the copy loop, its bytes kept meanwhile: FZ+1
FZS    = $4A                    ;  the source's configuration, FZ+8 the
FZD    = $4C                    ;  destination's
FZN    = $4E
FZC    = $4F
FZEND  = $50
CR_RAM1 = $4E                   ; RAM 1 up to $BFFF, the I/O, the KERNAL's ROMs
.endif

; ---------------- start, prompt ----------------
cold:   JSR basout
        LDA #<warm
        STA entry+1
        LDA #>warm
        STA entry+2
        LDA FA
        CMP #8
        BCS co1
        LDA #8
co1:    STA DEV
        STA SHSELF
        LDA qu_zp+COUNT-QUIT_ZP_AT
        STA COUNT
        LDA #0
        STA FNLEN
        STA RUNF
        STA C15
        STA NF
        STA CHG
        STA PDEP
        STA LOCB
        STA FNDF
        STA TALKF
        STA LSP
        STA LSPB
        STA BOFF
        STA NGET
        STA GPN
        STA MSGF
.ifdef C128
        STA ZSF
        STA WINV
        LDX #40                 ; the screen's columns
        BIT qu_80
        BPL co0
        LDX #80
co0:    STX SCW
        DEX
        STX SCW1
        DEX
        STX SCW2
        DEX
        STX SCW3
.endif
        LDX #7
co2:    LDA date0,X
        STA TODAY,X
        DEX
        BPL co2
        JSR getargs
        JSR nmset
        JSR shstart
        .nil NR
        .nil RN
        .movi VARS,VEND
        .movi TOPMEM,PTOP
        LDA #14
        JSR CHROUT
        LDA #147
        JSR CHROUT
        JSR rt_prs
.ifdef C128
        .byte 13,p"     **** RUN64 XBASE128 V0.01 ****",13,13,0
.else
        .byte 13,p"       **** RUN64 XBASE V0.01 ****",13,13,0
.endif
        JSR pfree
        .prs " A TOY DBASE. TYPE HELP FOR HELP|"
        JSR keyhelp
        LDA FNLEN
        BEQ mready
        JSR isprg               ; a name given: a program run, a table used
        BCS co3
        JSR usefile
        JMP mready
co3:    JSR dofile
        JMP mready
warm:   JSR sys_init
        JSR basout
        JSR nmset
        LDA #14
        JSR CHROUT
reset:  LDX qu_sp
        TXS
.ifdef C128
        LDA ZSF                 ; (a copy cut short: its zero page back)
        BEQ rst1
        JSR zback
rst1:
.endif
        JSR rt_fclall
        JSR progoff
mready: LDX qu_sp
        TXS
        JSR io_fast
        LDA PDEP
        BNE runl
        JSR newln
        LDA #'.'
        JSR CHROUT
        LDA #32
        JSR CHROUT
        LDA #0
        STA NMIRUN
        JSR edwait
        JSR rdline
        LDA #$80
        STA NMIRUN
        LDX #0                  ; the prompt read with it
        LDA LINE
        CMP #'.'
        BNE mr2
        LDA LINE+1
        CMP #32
        BNE mr2
        LDX #2
mr2:    LDY #0
mr3:    LDA LINE,X
        STA LINE,Y
        BEQ mr4
        INX
        INY
        BNE mr3
mr4:    JSR exec
        JMP mready
; the program's lines, until it ends
runl:   JSR STOP
        BNE rul1
        .err "BREAK"
rul1:   JSR fetch
        BCC rul2
        JSR retn
        JMP rul3
rul2:   JSR exec
rul3:   LDX qu_sp
        TXS
        LDA PDEP
        BNE runl
        JMP mready
nmset:  LDA #<reset
        STA NMIGO
        LDA #>reset
        STA NMIGO+1
        LDA #<nmout             ; at the prompt: out, a changed table written
        STA NMIQUIT
        LDA #>nmout
        STA NMIQUIT+1
        LDA #$80
        STA NMIRUN
        RTS
nmout:  LDA CHG                 ; (not written: RUN/STOP + RESTORE brings the
        BNE reset               ;  prompt back, QUIT writes it)
        JMP shquit
basout: LDA R6510
        AND #$FE
        STA R6510
        RTS
cmdok:  CLC
        RTS
; newln: a new line, unless at the start of one
newln:  SEC
        JSR PLOT
        TYA
        BEQ nwl9
        LDA #13
        JMP CHROUT
nwl9:   RTS
pfree:  LDA #32
        JSR CHROUT
.ifdef C128
        JSR troom
        LDA W0
        LDX W0+1
        JSR rt_pru
        .prs " FOR THE TABLE, "
        JSR room
        LDA W0
        LDX W0+1
        JSR rt_pru
        .prs " MORE FREE|"
        RTS
; troom: W0 = the bytes for more records (bank 1)
troom:  .movi FSIZE,W0
        LDA NF
        BEQ tro9
        SEC
        LDA #<FTOP
        SBC TEND
        STA W0
        LDA #>FTOP
        SBC TEND+1
        STA W0+1
        SEC
        LDA W0
        SBC RL
        STA W0
        LDA W0+1
        SBC RL+1
        STA W0+1
tro9:   RTS
; room: W0 = the bytes from the current record's end to PTOP; W1 that end
.else
        JSR room
        LDA W0
        LDX W0+1
        JSR rt_pru
        .prs " BYTES FREE|"
        RTS
; room: W0 = the bytes from the blank record's end to PTOP; W1 that end
.endif
room:   .movi TAB,W1
        LDA NF
        BEQ roo1
        CLC
.ifdef C128
        LDA #<TAB
        ADC RL
        STA W1
        LDA #>TAB
        ADC RL+1
        STA W1+1
.else
        LDA TEND
        ADC RL
        STA W1
        LDA TEND+1
        ADC RL+1
        STA W1+1
.endif
roo1:   SEC
        LDA PTOP
        SBC W1
        STA W0
        LDA PTOP+1
        SBC W1+1
        STA W0+1
        RTS
; rdline: the line typed -> LINE, ASCII, 0 at its end; X its length
rdline: LDX #0
rdl1:   STX B0
        JSR CHRIN
        LDX B0
        CMP #13
        BEQ rdl2
        CPX #160
        BCS rdl1
        JSR p2a
        STA LINE,X
        INX
        BNE rdl1
rdl2:   LDA #0
        STA LINE,X
        TXA
        PHA
        LDA #13
        JSR CHROUT
        PLA
        TAX
        RTS
; a character PETSCII -> ASCII, ASCII -> PETSCII (the lowercase set's)
p2a:    CMP #$41
        BCC pta9
        CMP #$5B
        BCC pta1
        CMP #$61
        BCC pta9
        CMP #$7B
        BCC pta2
        CMP #$C1
        BCC pta9
        CMP #$DB
        BCS pta9
        AND #$7F
        RTS
pta1:   ORA #$20
pta9:   RTS
pta2:   AND #$DF
        RTS
putc:   JSR a2p
        JMP CHROUT
a2p:    CMP #$41
        BCC pta9
        CMP #$5B
        BCC atp1
        CMP #$61
        BCC pta9
        CMP #$7B
        BCS pta9
        AND #$DF
        RTS
atp1:   ORA #$80
        RTS
upc:    CMP #$61
        BCC pta9
        CMP #$7B
        BCS pta9
        AND #$DF
        RTS

; ---------------- errors ----------------
; .err "TEXT": ?TEXT, in a program its line; everything stopped
err:    PLA
        STA W0
        PLA
        STA W0+1
        JSR rt_fend
        JSR rt_fclall
        LDA #0
        STA RVS
        JSR newln
        LDA #'?'
        JSR CHROUT
        LDY #1
err1:   LDA (W0),Y
        BEQ err2
        STY B0
        JSR CHROUT
        LDY B0
        INY
        BNE err1
err2:   LDA PDEP
        BEQ err9
        .prs " IN LINE "
        .movi 1,W1
        LDA PBAS
        STA W0
        LDA PBAS+1
        STA W0+1
        LDY #0
err3:   LDA W0
        CMP CURL
        LDA W0+1
        SBC CURL+1
        BCS err5
        LDA (W0),Y
        CMP #13
        BNE err4
        .incw W1
err4:   .incw W0
        JMP err3
err5:   LDA W1
        LDX W1+1
        JSR rt_pru
        LDA #13
        JSR CHROUT
        LDY #0
err6:   LDA (CURL),Y
        BEQ err9
        CMP #13
        BEQ err9
        STY B0
        JSR putc
        LDY B0
        INY
        BNE err6
err9:   LDA #13
        JSR CHROUT
        JSR progoff
        JMP mready
; a file's error: the drive's words
ferr:   CMP #255
        BNE fer1
        JSR rt_fclall
        JSR newln
        .prs "?NO DRIVE"
        LDA DEV
        LDX #0
        JSR rt_pri
        JMP fer3
fer1:   JSR rt_fclall
        JSR newln
        LDA #'?'
        JSR CHROUT
        LDX #0
fer2:   LDA DOSMSG,X
        BEQ fer3
        STX B0
        JSR CHROUT
        LDX B0
        INX
        BNE fer2
fer3:   LDA #0                  ; (as err's end)
        STA W0
        JMP err2
synerr: .err "SYNTAX"
typerr: .err "WRONG TYPE"
toobig: .err "NUMBER TOO BIG"
progoff: LDA #0
        STA PDEP
        STA LSP
        STA LSPB
        .movi TOPMEM,PTOP
dropget: LDA #0                 ; the GETs waiting for READ, gone
        STA NGET
        STA GPN
        RTS

; ---------------- reading text ----------------
; skipsp: TP past spaces, A = the character there (Y = 0; Z: the end)
skips1: INC TP
        BNE skipsp
        INC TP+1
skipsp: LDY #0
        LDA (TP),Y
        CMP #32
        BEQ skips1
        CMP #0
        RTS
inctp:  INC TP
        BNE itp9
        INC TP+1
itp9:   RTS
; isal: A a letter or _ (C set); isan: or a digit
isan:   CMP #'0'
        BCC isa8
        CMP #':'
        BCC isa7
isal:   CMP #'_'
        BEQ isa7
        CMP #'A'
        BCC isa8
        CMP #'['
        BCC isa7
        CMP #'a'
        BCC isa8
        CMP #$7B
        BCS isa8
isa7:   SEC
        RTS
isa8:   CLC
        RTS
; getname: a name at TP -> NAME (capitals, 10, 0s after); C clear: none
getname: JSR skipsp
        JSR isal
        BCC gnm9
        LDX #10
        LDA #0
gnm1:   STA NAME,X
        DEX
        BPL gnm1
        INX
gnm2:   LDY #0
        LDA (TP),Y
        JSR isan
        BCC gnm8
        CPX #10
        BCS gnm3
        JSR upc
        STA NAME,X
        INX
gnm3:   JSR inctp
        JMP gnm2
gnm8:   SEC
gnm9:   RTS
; lookup: NAME in the table A/X (a word, 0, 3 bytes; 0 ends it): C set, Z0
; its 3 bytes. Four letters are enough
lookup: STA Z0
        STX Z0+1
lku1:   LDY #0
        LDA (Z0),Y
        BNE lku2
        CLC
        RTS
lku2:   LDA NAME,Y
        BEQ lku3
        CMP (Z0),Y
        BNE lku5
        INY
        BNE lku2
lku3:   CPY #4
        BCS lku4
        LDA (Z0),Y
        BNE lku5
lku4:   JSR lkend
        SEC
        RTS
lku5:   JSR lkend
        CLC
        LDA Z0
        ADC #3
        STA Z0
        BCC lku1
        INC Z0+1
        BNE lku1
lkend:  LDY #0
lke1:   LDA (Z0),Y
        INY
        CMP #0
        BNE lke1
        TYA
        CLC
        ADC Z0
        STA Z0
        BCC lke2
        INC Z0+1
lke2:   RTS
; iskw: the word A/X at TP? C set, and past it (else TP kept)
iskw:   STA Z1
        STX Z1+1
        LDA TP
        PHA
        LDA TP+1
        PHA
        JSR getname
        BCC ikw8
        LDY #0
ikw1:   LDA NAME,Y
        BEQ ikw3
        CMP (Z1),Y
        BNE ikw8
        INY
        BNE ikw1
ikw3:   CPY #4
        BCS ikw4
        LDA (Z1),Y
        BNE ikw8
ikw4:   PLA
        PLA
        SEC
        RTS
ikw8:   PLA
        STA TP+1
        PLA
        STA TP
        CLC
        RTS
; needkw: it must be there
needkw: JSR iskw
        BCS ikw9
        JMP synerr
ikw9:   RTS
; needch: the character A must be next; past it
needch: STA B0
        JSR skipsp
        CMP B0
        BEQ nch1
        JMP synerr
nch1:   JMP inctp
; comma: C set: one is next, and past it
comma:  JSR skipsp
        CMP #','
        BNE cma8
        JSR inctp
        SEC
        RTS
cma8:   CLC
        RTS
; needend: nothing more in the line
needend: JSR skipsp
        BEQ ikw9
        JMP synerr
; cutkw: the word A/X in the line from TP on, outside quotes: a 0 put
; there, W0 = after it, C set
cutkw:  STA Z1
        STX Z1+1
        .movw TP,W0
        LDA #0
        STA B1                  ; the quote we are in
        LDA #32
        STA B2                  ; the character before
cut1:   LDA W0
        CMP LEND
        LDA W0+1
        SBC LEND+1
        BCS cut8
        LDY #0
        LDA (W0),Y
        LDX B1
        BEQ cut2
        CMP B1
        BNE cut5
        LDX #0
        STX B1
        BEQ cut5
cut2:   CMP #$22
        BEQ cut3
        CMP #$27
        BNE cut4
cut3:   STA B1
        BNE cut5
cut4:   LDA B2
        CMP #'>'                ; (M->FOR)
        BEQ cut4a
        JSR isan
        BCS cut4a
        LDY #0
cut6:   LDA (Z1),Y
        BEQ cut7
        STA B3
        LDA (W0),Y
        JSR upc
        CMP B3
        BNE cut4a
        INY
        BNE cut6
cut7:   LDA (W0),Y
        JSR isan
        BCS cut4a
        TYA
        PHA
        LDY #0
        TYA
        STA (W0),Y
        PLA
        CLC
        ADC W0
        STA W0
        BCC cut7a
        INC W0+1
cut7a:  SEC
        RTS
cut4a:  LDY #0
        LDA (W0),Y
cut5:   STA B2
        .incw W0
        JMP cut1
cut8:   CLC
        RTS
kfor:   .byte "FOR",0
kwhile: .byte "WHILE",0
kto:    .byte "TO",0
kwith:  .byte "WITH",0
kall:   .byte "ALL",0
knext:  .byte "NEXT",0
krest:  .byte "REST",0
krec:   .byte "RECORD",0
kblank: .byte "BLANK",0
ktop:   .byte "TOP",0
kbot:   .byte "BOTTOM",0
kstru:  .byte "STRUCTURE",0
kmem:   .byte "MEMORY",0
koff:   .byte "OFF",0
kon:    .byte "ON",0
ksay:   .byte "SAY",0
kcase:  .byte "CASE",0
kget:   .byte "GET",0
kgets:  .byte "GETS",0
kpict:  .byte "PICTURE",0
krange: .byte "RANGE",0

; ---------------- a statement ----------------
exec:   LDA #<LINE
        STA TP
        LDA #>LINE
        STA TP+1
        LDX #0                  ; && and what follows it off; LEND
        STX B1
exe1:   LDA LINE,X
        BEQ exe5
        LDY B1
        BEQ exe2
        CMP B1
        BNE exe4
        LDY #0
        STY B1
        BEQ exe4
exe2:   CMP #$22
        BEQ exe3
        CMP #$27
        BEQ exe3
        CMP #'&'
        BNE exe4
        CMP LINE+1,X
        BNE exe4
        LDA #0
        STA LINE,X
        BEQ exe5
exe3:   STA B1
exe4:   INX
        BNE exe1
exe5:   TXA
        CLC
        ADC #<LINE
        STA LEND
        LDA #>LINE
        ADC #0
        STA LEND+1
        .movi TBUF,TSP
        LDA #0
        STA VSP
        JSR skipsp
        BNE exe6
exe9:   RTS
exe6:   CMP #'*'
        BEQ exe9
        CMP #'?'
        JEQ c_print
        CMP #'@'
        JEQ c_at
        CMP #'0'
        BCC exe7
        CMP #':'
        BCS exe7
        JMP c_go
exe7:   JSR getname
        BCC exesyn
        JSR skipsp
        CMP #'='
        BNE exe8
        JSR inctp
        JSR savenm
        JSR xprend
        JSR getnm
        JMP setvar
exe8:   LDA #<cmdtab
        LDX #>cmdtab
        JSR lookup
        BCC exesyn
        LDY #2                  ; 1: programs only
        LDA (Z0),Y
        BEQ exe10
        LDA PDEP
        BNE exe10
        .err "ONLY IN A PROGRAM"
exe10:  LDY #0
        LDA (Z0),Y
        STA JV
        INY
        LDA (Z0),Y
        STA JV+1
        JMP (JV)
exesyn: JMP synerr
savenm: LDX #10
svn1:   LDA NAME,X
        STA NAME2,X
        DEX
        BPL svn1
        RTS
getnm:  LDX #10
gtn1:   LDA NAME2,X
        STA NAME,X
        DEX
        BPL gtn1
        RTS

; ---------------- numbers: 48 bits signed, a decimal scale ----------------
; X = VA or VB
nneg:   LDY #6
        SEC
nng1:   LDA #0
        SBC 1,X
        STA 1,X
        INX
        DEY
        BNE nng1
        RTS
; mul10: * 10, the scale one more; C set: too big (as it was)
mul10:  LDA 6,X
        BPL mlt1
        EOR #$FF
mlt1:   CMP #$0C
        BCS mlt9
        LDA 1,X
        STA VT
        LDA 2,X
        STA VT+1
        LDA 3,X
        STA VT+2
        LDA 4,X
        STA VT+3
        LDA 5,X
        STA VT+4
        LDA 6,X
        STA VT+5
        JSR asl6
        JSR asl6
        CLC
        LDA 1,X
        ADC VT
        STA 1,X
        LDA 2,X
        ADC VT+1
        STA 2,X
        LDA 3,X
        ADC VT+2
        STA 3,X
        LDA 4,X
        ADC VT+3
        STA 4,X
        LDA 5,X
        ADC VT+4
        STA 5,X
        LDA 6,X
        ADC VT+5
        STA 6,X
        JSR asl6
        INC 7,X
        CLC
mlt9:   RTS
asl6:   ASL 1,X
        ROL 2,X
        ROL 3,X
        ROL 4,X
        ROL 5,X
        ROL 6,X
        RTS
; div10: / 10 (cut), the scale one less, A the digit (of the size)
div10:  LDA 6,X
        PHP
        BPL dvt1
        JSR nngx
dvt1:   LDA #0
        LDY #48
dvt2:   JSR asl6
        ROL
        CMP #10
        BCC dvt3
        SBC #10
        INC 1,X
dvt3:   DEY
        BNE dvt2
        DEC 7,X
        PLP
        BPL dvt9
        PHA
        JSR nngx
        PLA
dvt9:   RTS
nngx:   TXA
        PHA
        JSR nneg
        PLA
        TAX
        RTS
; align: VA and VB to one scale
align:  LDA VA+7
        CMP VB+7
        BEQ aln9
        LDX #VA
        BCC aln1
        LDX #VB
aln1:   JSR mul10
        BCC align
        JMP toobig
aln9:   RTS
nsub:   JSR align               ; VA - VB
        LDX #0
        LDY #6
        SEC
nsb1:   LDA VA+1,X
        SBC VB+1,X
        STA VA+1,X
        INX
        DEY
        BNE nsb1
        BVS nad9
        RTS
nadd:   JSR align               ; VA + VB
        LDX #0
        LDY #6
        CLC
nad1:   LDA VA+1,X
        ADC VB+1,X
        STA VA+1,X
        INX
        DEY
        BNE nad1
        BVS nad9
        RTS
nad9:   JMP toobig
; signs: both made positive, B0 bit 7 the product's sign, B1 VA's
signs:  LDA VA+6
        STA B1
        EOR VB+6
        STA B0
        LDA VA+6
        BPL sgs1
        LDX #VA
        JSR nneg
sgs1:   LDA VB+6
        BPL sgs2
        LDX #VB
        JSR nneg
sgs2:   LDX #5
        LDA #0
sgs3:   STA VR,X
        DEX
        BPL sgs3
        RTS
; VA * VB; too big: once more without the zeros at the end
nmul:   JSR push
        LDX #VB
        JSR pushx
        JSR mulu
        BCC nmu2
        LDX #VB
        JSR popx
        LDX #VA
        JSR popx
        LDX #VA
        JSR ntrim
        LDX #VB
        JSR ntrim
        JSR mulu
        BCC nmu3
        JMP toobig
nmu2:   LDA VSP
        SEC
        SBC #16
        STA VSP
nmu3:   CLC
        LDA VA+7
        ADC VB+7
        STA VA+7
        LDX #5
nmu4:   LDA VR,X
        STA VA+1,X
        DEX
        BPL nmu4
        LDA B0
        BPL nmu5
        LDX #VA
        JSR nneg
nmu5:   LDX #VA
        LDA VA+7
        CMP #9
        BCC nmu9
        LDA #8
        JSR nround
nmu9:   RTS
mulu:   JSR signs
mlu1:   LDA VB+1
        ORA VB+2
        ORA VB+3
        ORA VB+4
        ORA VB+5
        ORA VB+6
        BEQ mlu8
        LDA VA+6                ; (the last double went over)
        BMI mlu9
        LSR VB+6
        ROR VB+5
        ROR VB+4
        ROR VB+3
        ROR VB+2
        ROR VB+1
        BCC mlu3
        CLC
        LDX #0
        LDY #6
mlu2:   LDA VR,X
        ADC VA+1,X
        STA VR,X
        INX
        DEY
        BNE mlu2
        LDA VR+5
        BMI mlu9
mlu3:   LDX #VA
        JSR asl6
        JMP mlu1
mlu8:   CLC
        RTS
mlu9:   SEC
        RTS
; ntrim: the zeros after the point off (X)
ntrim:  LDA 7,X
        BEQ ntr9
        TXA
        PHA
        JSR pushx
        PLA
        TAX
        JSR div10
        CMP #0
        BNE ntr2
        TXA
        PHA
        JSR drop
        PLA
        TAX
        JMP ntrim
ntr2:   JMP popx
ntr9:   RTS
; udiv: VA / VB, both positive: VA the quotient, VR the rest
udiv:   LDA #48
        STA B2
udv1:   LDX #VA
        JSR asl6
        ROL VR
        ROL VR+1
        ROL VR+2
        ROL VR+3
        ROL VR+4
        ROL VR+5
        SEC
        LDX #0
        LDY #6
udv2:   LDA VR,X
        SBC VB+1,X
        STA VT,X
        INX
        DEY
        BNE udv2
        BCC udv4
        LDX #5
udv3:   LDA VT,X
        STA VR,X
        DEX
        BPL udv3
        INC VA+1
udv4:   DEC B2
        BNE udv1
        RTS
zerob:  LDA VB+1
        ORA VB+2
        ORA VB+3
        ORA VB+4
        ORA VB+5
        ORA VB+6
        BNE zrb9
        .err "DIVISION BY ZERO"
zrb9:   RTS
; VA / VB: four decimals, rounded, the zeros at the end off
ndiv:   JSR zerob
ndv1:   SEC                     ; the scale it will have: 5
        LDA VA+7
        SBC VB+7
        CMP #5
        BEQ ndv2
        BPL ndv2
        LDX #VA
        JSR mul10
        BCC ndv1
        LDX #VB                 ; (no room: VB's zeros off, then as it is)
        JSR ntrim
        SEC
        LDA VA+7
        SBC VB+7
        BPL ndv2
        JMP toobig
ndv2:   PHA
        JSR signs
        JSR udiv
        PLA
        STA VA+7
        CMP #5                  ; (fewer digits than that: rounded by the rest)
        BCS ndv2c
        ASL VR
        ROL VR+1
        ROL VR+2
        ROL VR+3
        ROL VR+4
        ROL VR+5
        LDX #0
        LDY #6
        SEC
ndv2a:  LDA VR,X
        SBC VB+1,X
        INX
        DEY
        BNE ndv2a
        BCC ndv2c
        LDX #0
ndv2b:  INC VA+1,X
        BNE ndv2c
        INX
        BNE ndv2b
ndv2c:  LDA B0
        BPL ndv3
        LDX #VA
        JSR nneg
ndv3:   LDX #VA
        LDA VA+7
        CMP #5
        BCC ndv4
        LDA #4
        JSR nround
ndv4:   LDX #VA
        JMP ntrim
; MOD: the rest of VA / VB, VB's sign (dBase's)
nmod:   JSR zerob
        JSR align
        LDA VB+6
        STA B3
        JSR signs
        JSR udiv
        LDX #5
nmo1:   LDA VR,X
        STA VA+1,X
        DEX
        BPL nmo1
        LDA B1
        BPL nmo2
        LDX #VA
        JSR nneg
nmo2:   LDA VA+1                ; not 0 and of the other sign: + VB
        ORA VA+2
        ORA VA+3
        ORA VA+4
        ORA VA+5
        ORA VA+6
        BEQ nmo9
        LDA VA+6
        EOR B3
        BPL nmo9
        LDA B3
        BPL nmo3
        LDX #VB
        JSR nneg
nmo3:   JMP nadd
nmo9:   RTS
; nround: X's scale made A, rounded (halves away from 0)
nround: STA B2
nrd1:   LDA 7,X
        CMP B2
        BEQ nrd9
        BCS nrd2
        JSR mul10
        BCC nrd1
        JMP toobig
nrd2:   CLC
        LDA B2
        ADC #1
        CMP 7,X
        BEQ nrd3
        JSR div10
        JMP nrd1
nrd3:   LDA 6,X
        BMI nrd5
        CLC
        LDA 1,X
        ADC #5
        STA 1,X
        BCC nrd6
        TXA
        TAY
nrd4:   INC 2,X
        BNE nrd4a
        INX
        JMP nrd4
nrd4a:  TYA
        TAX
        JMP nrd6
nrd5:   SEC
        LDA 1,X
        SBC #5
        STA 1,X
        BCS nrd6
        TXA
        TAY
nrd5a:  LDA 2,X
        PHA
        DEC 2,X
        PLA
        BNE nrd4a
        INX
        JMP nrd5a
nrd6:   JMP div10
nrd9:   RTS
; int16: VA cut to a whole number -> A/X; too big: the error
int16:  LDA VA
        CMP #'N'
        BEQ i16a
        JMP typerr
i16a:   LDX #VA
i16b:   LDA VA+7
        BEQ i16c
        JSR div10
        JMP i16b
i16c:   LDA VA+3
        CMP VA+4
        BNE i16e
        CMP VA+5
        BNE i16e
        CMP VA+6
        BNE i16e
        CMP #0
        BEQ i16d
        CMP #$FF
        BNE i16e
        LDX VA+2
        BPL i16e
i16d:   LDA VA+1
        LDX VA+2
        RTS
i16e:   JMP toobig
; u16: A/X -> VA, a number
u16:    STA VA+1
        STX VA+2
        LDA #0
        STA VA+3
        STA VA+4
        STA VA+5
        STA VA+6
        STA VA+7
        LDA #'N'
        STA VA
        RTS
; ntext: the text SP1/SL1 -> VA (spaces around it; C set: more than a number)
ntext:  LDA #0
        TAX
        JSR u16
        LDY #0
        STY B1                  ; a sign
        STY B2                  ; $80 after the point
ntx1:   CPY SL1
        BEQ ntx8
        LDA (SP1),Y
        CMP #32
        BNE ntx2
        INY
        BNE ntx1
ntx2:   CMP #'-'
        BNE ntx3
        INC B1
        INY
ntx3:   CPY SL1
        BEQ ntx8
        LDA (SP1),Y
        CMP #'.'
        BNE ntx4
        LDA B2
        BNE ntx9
        LDA #$80
        STA B2
        INY
        BNE ntx3
ntx4:   SEC
        SBC #'0'
        BCC ntx6
        CMP #10
        BCS ntx9
        STY B0
        PHA
        LDX #VA
        JSR mul10
        BCC ntx5
        JMP toobig
ntx5:   PLA
        CLC
        ADC VA+1
        STA VA+1
        BCC ntx5b
        LDX #0
ntx5a:  INC VA+2,X
        BNE ntx5b
        INX
        BNE ntx5a
ntx5b:  LDY B0
        INY
        BIT B2
        BMI ntx3
        LDA #0
        STA VA+7
        BEQ ntx3
ntx6:   LDA (SP1),Y             ; spaces to the end
        CMP #32
        BNE ntx9
        INY
        CPY SL1
        BNE ntx6
ntx8:   JSR ntx10
        CLC
        RTS
ntx9:   JSR ntx10
        SEC
        RTS
ntx10:  LDA B1
        BEQ ntx11
        LDX #VA
        JSR nneg
ntx11:  RTS
; fmtn: VA as text -> NBUF, NLEN (VA goes)
fmtn:   LDA VA+6
        STA B1
        BPL fmn1
        LDX #VA
        JSR nneg
fmn1:   LDA VA+7
        STA B2                  ; the decimals
        LDX #0
        STX NLEN
fmn2:   STX B0
        LDX #VA
        JSR div10
        LDX B0
        ORA #'0'
        STA DIG,X
        INX
        LDA VA+1
        ORA VA+2
        ORA VA+3
        ORA VA+4
        ORA VA+5
        ORA VA+6
        BNE fmn2
fmn3:   CPX B2                  ; at least a digit before the point
        BEQ fmn4
        BCS fmn5
fmn4:   LDA #'0'
        STA DIG,X
        INX
        BNE fmn3
fmn5:   LDY #0
        LDA B1
        BPL fmn6
        LDA #'-'
        STA NBUF
        INY
fmn6:   CPX B2
        BNE fmn7
        CPX #0
        BEQ fmn8
        LDA #'.'
        STA NBUF,Y
        INY
fmn7:   DEX
        BMI fmn8
        LDA DIG,X
        STA NBUF,Y
        INY
        BNE fmn6
fmn8:   STY NLEN
        RTS
; fmtw: VA in W columns, FD decimals -> NBUF right-aligned; C set: no room
fmtw:   LDX #VA
        LDA FD
        JSR nround
        JSR fmtn
        LDA FW
        CMP NLEN
        BCS fmw1
        SEC
        RTS
fmw1:   LDY NLEN
        LDX FW
fmw2:   DEX
        BMI fmw9
        DEY
        BMI fmw3
        LDA NBUF,Y
        STA NBUF,X
        JMP fmw2
fmw3:   LDA #32
        STA NBUF,X
        INY
        JMP fmw2
fmw9:   LDA FW
        STA NLEN
        CLC
        RTS

; ---------------- the value stack ----------------
push:   LDX #VA
pushx:  LDY VSP
        CPY #VSTKN-8
        BCC psh1
        .err "TOO COMPLEX"
psh1:   LDA #8
        STA PCNT
psh2:   LDA 0,X
        STA VSTK,Y
        INX
        INY
        DEC PCNT
        BNE psh2
        STY VSP
        RTS
popb:   LDX #VB
popx:   JSR drop
        LDA #8
        STA PCNT
pop1:   LDA VSTK,Y
        STA 0,X
        INX
        INY
        DEC PCNT
        BNE pop1
        TXA                     ; (X as it was)
        SEC
        SBC #8
        TAX
        RTS
drop:   LDA VSP
        SEC
        SBC #8
        STA VSP
        TAY
        RTS

; ---------------- expressions: the value -> VA ----------------
; xprend: one, and nothing after it
xprend: JSR expr
        JMP needend
; cond: a condition: A = 1, 0
cond:   JSR expr
needl:  LDA VA
        CMP #'L'
        BNE cnd1
        LDA VA+1
        RTS
cnd1:   JMP typerr
expr:   JSR eand
xpr1:   LDA #<dor
        LDX #>dor
        JSR dotop
        BCC xpr9
        JSR needl
        JSR push
        JSR eand
        JSR needl
        JSR popb
        LDA VA+1
        ORA VB+1
        STA VA+1
        JMP xpr1
xpr9:   RTS
eand:   JSR enot
end1:   LDA #<dand
        LDX #>dand
        JSR dotop
        BCC xpr9
        JSR needl
        JSR push
        JSR enot
        JSR needl
        JSR popb
        LDA VA+1
        AND VB+1
        STA VA+1
        JMP end1
enot:   LDA #<dnot
        LDX #>dnot
        JSR dotop
        BCS ent1
        JSR skipsp
        CMP #'!'
        BNE erel
        JSR inctp
ent1:   JSR enot
        JSR needl
        EOR #1
        STA VA+1
        RTS
; dotop: .AND. and the like at TP? C set, past it
dotop:  STA Z1
        STX Z1+1
        JSR skipsp
        CMP #'.'
        BNE dto8
        LDY #1
dto1:   LDA (TP),Y
        JSR upc
        STA B0
        DEY
        LDA (Z1),Y
        BEQ dto3
        CMP B0
        BNE dto8
        INY
        INY
        BNE dto1
dto3:   INY
        TYA
        CLC
        ADC TP
        STA TP
        BCC dto4
        INC TP+1
dto4:   SEC
        RTS
dto8:   CLC
        RTS
dor:    .byte "OR.",0
dand:   .byte "AND.",0
dnot:   .byte "NOT.",0
; comparisons: 1 less, 2 equal, 4 greater, added; $80: $
erel:   JSR eadd
        JSR skipsp
        LDX #2
        CMP #'='
        BEQ erl4
        LDX #5
        CMP #'#'
        BEQ erl4
        LDX #$80
        CMP #'$'
        BEQ erl4
        CMP #'<'
        BEQ erl1
        CMP #'>'
        BNE erl9
        LDX #4
        LDY #1
        LDA (TP),Y
        CMP #'='
        BNE erl4
        LDX #6
        BNE erl3
erl1:   LDX #1
        LDY #1
        LDA (TP),Y
        CMP #'='
        BNE erl2
        LDX #3
        BNE erl3
erl2:   CMP #'>'
        BNE erl4
        LDX #5
erl3:   JSR inctp
erl4:   JSR inctp
        TXA
        PHA
        JSR push
        JSR eadd
        JSR swapb               ; VA the left one, VB the right one
        PLA
        STA B3
        LDA VA
        CMP VB
        BEQ erl5
        JMP typerr
erl5:   CMP #'N'
        BEQ erl7
        CMP #'L'
        BEQ erl8
        JSR two
        BIT B3
        BMI erl6
        JSR ccmp
        JMP erl10
erl6:   JSR instr               ; $: the left one in the right one
        BEQ erl11
        LDA #1
        BNE erl11
erl8:   LDA VA+1
        CMP VB+1
        LDA #2
        BCS erl10               ; (conditions: = and <> only)
        LDA #1
        BNE erl10
erl7:   BIT B3
        BMI erl12
        JSR nsub
        LDA VA+6
        BPL erl7a
        LDA #1
        BNE erl10
erl7a:  ORA VA+5
        ORA VA+4
        ORA VA+3
        ORA VA+2
        ORA VA+1
        BNE erl7b
        LDA #2
        BNE erl10
erl7b:  LDA #4
erl10:  AND B3
        BEQ erl11
        LDA #1
erl11:  STA VA+1
        LDA #'L'
        STA VA
erl9:   RTS
erl12:  JMP typerr
; swapb: VB = VA, VA = the stack's top
swapb:  LDX #7
swb1:   LDA VA,X
        STA VB,X
        DEX
        BPL swb1
        LDX #VA
        JMP popx
; two: SP1/SL1 = VA's text, SP2/SL2 = VB's
two:    LDA VA+1
        STA SL1
        .movw VA+2,SP1
        LDA VB+1
        STA SL2
        .movw VB+2,SP2
        RTS
; ccmp: text 1 with text 2, as far as text 2 goes (dBase's, EXACT OFF):
; A = 1 less, 2 equal, 4 greater
ccmp:   LDY #0
ccm1:   CPY SL2
        BEQ ccm3
        CPY SL1
        BEQ ccm2
        LDA (SP1),Y
        CMP (SP2),Y
        BNE ccm4
        INY
        BNE ccm1
ccm3:   LDA #2
        RTS
ccm4:   BCS ccm5
ccm2:   LDA #1
        RTS
ccm5:   LDA #4
        RTS
; instr: where text 1 is in text 2: A = 1 ... (0: not)
instr:  LDA #0
        STA B0
ins1:   CLC
        LDA B0
        ADC SL1
        BCS ins8
        CMP SL2
        BEQ ins2
        BCS ins8
ins2:   LDY #0
ins3:   CPY SL1
        BEQ ins7
        LDA (SP1),Y
        CMP (SP2),Y
        BNE ins4
        INY
        BNE ins3
ins4:   INC B0
        .incw SP2
        JMP ins1
ins7:   LDX B0
        INX
        TXA
        RTS
ins8:   LDA #0
        RTS
eadd:   JSR emul
ead1:   JSR skipsp
        CMP #'+'
        BEQ ead2
        CMP #'-'
        BNE erl9
ead2:   PHA
        JSR inctp
        JSR push
        JSR emul
        JSR swapb
        PLA
        STA B3
        LDA VA
        CMP VB
        BNE edat
        CMP #'C'
        BEQ ead4
        CMP #'N'
        BNE edat
        LDA B3
        CMP #'+'
        BNE ead3
        JSR nadd
        JMP ead1
ead3:   JSR nsub
        JMP ead1
ead4:   JSR two                 ; texts joined; -: the first one's spaces last
        LDX #0
        LDA B3
        CMP #'+'
        BEQ ead6
        LDY SL1
ead5:   DEY
        CPY #$FF
        BEQ ead6
        LDA (SP1),Y
        CMP #32
        BNE ead6
        INX
        DEC SL1
        JMP ead5
ead6:   STX B2
        CLC
        LDA SL1
        ADC SL2
        BCS toolong
        ADC B2
        BCS toolong
        CMP #255
        BCS toolong
        JSR talloc              ; -> Z2, VA it
        JSR tput1
        .movw SP2,SP1
        LDA SL2
        STA SL1
        JSR tput1
        LDX B2
        LDA #32
        JSR tfill
        JMP ead1
toolong: .err "TEXT TOO LONG"
; dates: D + N, N + D, D - N: a date; D - D: the days between. A blank date
; stays blank, and is no days from any
edat:   LDA VA
        CMP #'D'
        BEQ edt3
        CMP #'N'
        BNE edt2
        LDA VB
        CMP #'D'
        BNE edt2
        LDA B3
        CMP #'+'
        BNE edt2
        LDX #7                  ; N + D: turned round
edt1:   LDA VA,X
        LDY VB,X
        STY VA,X
        STA VB,X
        DEX
        BPL edt1
        BMI edt4
edt2:   JMP typerr
edt3:   LDA VB
        CMP #'D'
        BEQ edt7
        CMP #'N'
        BNE edt2
edt4:   LDX #VB                 ; whole days
edt5:   LDA VB+7
        BEQ edt6
        JSR div10
        JMP edt5
edt6:   LDX #VA
        JSR d2n
        BCS edt9
        LDA B3
        CMP #'+'
        BNE edt6a
        JSR nadd
        JMP edt6b
edt6a:  JSR nsub
edt6b:  JSR n2d
edt9:   JMP ead1
edt7:   LDA B3
        CMP #'-'
        BNE edt2
        LDX #VA
        JSR d2n
        BCS edt8
        LDX #VB
        JSR d2n
        BCS edt8
        JSR nsub
        JMP ead1
edt8:   LDA #0
        TAX
        JSR u16
        JMP ead1
; d2n: X = VA or VB, a date -> its day's number, 1 March of the year 0 being
; 0 (the year begins in March: the leap day is its last). C set: blank
DDAY    = DIG+8                 ; 3 bytes
DYR     = DIG+11                ; 2
DCNT    = DIG+13
d2n:    STX B2
        LDA 2,X
        STA SP1
        LDA 3,X
        STA SP1+1
        LDY #7
dtn1:   LDA (SP1),Y
        STA DIG,Y
        DEY
        BPL dtn1
        CMP #'0'
        BCS dtn2
        SEC                     ; (blank)
        RTS
dtn2:   LDA #0
        STA DDAY+1
        STA DDAY+2
        STA DYR+1
        LDX #2                  ; the year
        JSR two10
        STA DYR
        LDX #0
        JSR two10
        TAY
        BEQ dtn4
dtn3:   CLC
        LDA DYR
        ADC #100
        STA DYR
        BCC dtn3a
        INC DYR+1
dtn3a:  DEY
        BNE dtn3
dtn4:   LDX #6
        JSR two10
        SEC
        SBC #1
        BCC dtnbad
        STA DDAY
        LDX #4
        JSR two10
        BEQ dtnbad
        CMP #13
        BCS dtnbad
        CMP #3
        BCS dtn5
        ADC #12                 ; January, February: the year before's
        TAY
        LDA DYR
        BNE dtn4a
        LDA DYR+1
        BEQ dtnbig
        DEC DYR+1
dtn4a:  DEC DYR
        TYA
dtn5:   SEC
        SBC #3
        TAX
        CLC
        LDA DDAY
        ADC mthlo,X
        STA DDAY
        LDA #0
        ADC mthhi,X
        STA DDAY+1
        LDY #0                  ; the years: 400, 100, 4, 1
dtn6:   SEC
        LDA DYR
        SBC cyc,Y
        TAX
        LDA DYR+1
        SBC cyc+1,Y
        BCC dtn7
        STA DYR+1
        STX DYR
        CLC
        LDA DDAY
        ADC cyc+2,Y
        STA DDAY
        LDA DDAY+1
        ADC cyc+3,Y
        STA DDAY+1
        LDA DDAY+2
        ADC cyc+4,Y
        STA DDAY+2
        JMP dtn6
dtn7:   TYA
        CLC
        ADC #6
        TAY
        CPY #24
        BNE dtn6
        LDX B2
        LDA #'N'
        STA 0,X
        LDA DDAY
        STA 1,X
        LDA DDAY+1
        STA 2,X
        LDA DDAY+2
        STA 3,X
        LDA #0
        STA 4,X
        STA 5,X
        STA 6,X
        STA 7,X
        CLC
        RTS
dtnbad: JMP sdt8
dtnbig: JMP toobig
; n2d: VA, a day's number -> its date
n2d:    LDA VA+4
        ORA VA+5
        ORA VA+6                ; (below 0 too)
        BNE dtnbig
        STA DYR
        STA DYR+1
        TAY
        LDX #2
ntd1:   LDA VA+1,X
        STA DDAY,X
        DEX
        BPL ntd1
ntd2:   LDA cyc+5,Y             ; (at most: 3 centuries of 4, 3 years of 4)
        STA DCNT
ntd3:   LDA DCNT
        BEQ ntd5
        DEC DCNT
        SEC
        LDA DDAY
        SBC cyc+2,Y
        PHA
        LDA DDAY+1
        SBC cyc+3,Y
        TAX
        LDA DDAY+2
        SBC cyc+4,Y
        BCC ntd4
        STA DDAY+2
        STX DDAY+1
        PLA
        STA DDAY
        CLC
        LDA DYR
        ADC cyc,Y
        STA DYR
        LDA DYR+1
        ADC cyc+1,Y
        STA DYR+1
        JMP ntd3
ntd4:   PLA
ntd5:   TYA
        CLC
        ADC #6
        TAY
        CPY #24
        BNE ntd2
        LDX #12                 ; the month, March 0
ntd6:   DEX
        LDA DDAY
        CMP mthlo,X
        LDA DDAY+1
        SBC mthhi,X
        BCC ntd6
        LDA DDAY
        SBC mthlo,X
        STA DDAY
        INC DDAY
        TXA
        CLC
        ADC #3
        CMP #13
        BCC ntd7
        SBC #12
        INC DYR
        BNE ntd7
        INC DYR+1
ntd7:   STA DDAY+1
        LDA DYR
        CMP #<10000
        LDA DYR+1
        SBC #>10000
        BCS dtnbig
        LDA #8
        JSR talloc
        LDA #'D'
        STA VA
        LDY #0                  ; the year / 100
ntd8:   SEC
        LDA DYR
        SBC #100
        TAX
        LDA DYR+1
        SBC #0
        BCC ntd9
        STA DYR+1
        STX DYR
        INY
        BNE ntd8
ntd9:   TYA
        JSR tim2
        LDA DYR
        JSR tim2
        LDA DDAY+1
        JSR tim2
        LDA DDAY
        JMP tim2                ; (two digits; Z2 on)
; years, their days, how many at most
cyc:    .byte <400,>400,$B1,$3A,$02,255
        .byte 100,0,<36524,>36524,0,3
        .byte 4,0,<1461,>1461,0,255
        .byte 1,0,<365,>365,0,3
; the days before a month, from March
mthlo:  .byte 0,31,61,92,122,153,184,214,245,<275,<306,<337
mthhi:  .byte 0,0,0,0,0,0,0,0,0,>275,>306,>337
; talloc: a text of A bytes in the temporary room: VA it, Z2 its place
talloc: STA VA+1
        LDA #'C'
        STA VA
        .movw TSP,Z2
        STA VA+3
        LDA TSP
        STA VA+2
        CLC
        ADC VA+1
        STA TSP
        BCC tal1
        INC TSP+1
tal1:   LDA TSP
        CMP #<TBUF+TBUFN
        LDA TSP+1
        SBC #>TBUF+TBUFN
        BCS tal2
        RTS
tal2:   .err "TOO MUCH TEXT"
; tput1: SP1/SL1 to Z2, Z2 after it; tfill: X times A
tput1:  LDY #0
tpt1:   CPY SL1
        BEQ tpt2
        LDA (SP1),Y
        STA (Z2),Y
        INY
        BNE tpt1
tpt2:   TYA
        CLC
        ADC Z2
        STA Z2
        BCC tpt3
        INC Z2+1
tpt3:   RTS
tfill:  LDY #0
        CPX #0
        BEQ tpt3
tfl1:   STA (Z2),Y
        INY
        DEX
        BNE tfl1
        RTS
emul:   JSR epow
eml1:   JSR skipsp
        CMP #'*'
        BEQ eml2
        CMP #'/'
        BNE tpt3
eml2:   PHA
        JSR inctp
        JSR neednum
        JSR push
        JSR epow
        JSR neednum
        JSR swapb
        PLA
        CMP #'*'
        BNE eml3
        JSR nmul
        JMP eml1
eml3:   JSR ndiv
        JMP eml1
neednum: LDA VA
        CMP #'N'
        BEQ tpt3
        JMP typerr
epow:   JSR eneg
epw0:   JSR skipsp
        CMP #'^'
        BEQ epw1
        CMP #'*'
        BNE epw9
        LDY #1
        CMP (TP),Y
        BNE epw9
        JSR inctp
epw1:   JSR inctp
        JSR neednum
        JSR push
        JSR eneg
        JSR neednum
        LDX #VA
epw1a:  LDA VA+7                ; (2.0: 2)
        BEQ epw1b
        JSR div10
        CMP #0
        BEQ epw1a
epwerr: .err "A POWER IS A WHOLE NUMBER, 0 TO 255"
epw1b:  JSR int16
        CPX #0
        BNE epwerr
epw2:   STA PWN
        LDA #1
        LDX #0
        JSR u16
epw3:   LDA PWN
        BEQ epw8
        JSR popb
        LDX #VB
        JSR pushx
        JSR nmul
        DEC PWN
        JMP epw3
epw8:   JSR drop
        JMP epw0                ; (2^3^2: from the left)
epw9:   RTS
eneg:   JSR skipsp
        CMP #'-'
        BNE eng1
        JSR inctp
        JSR eneg
        JSR neednum
        LDX #VA
        JMP nneg
eng1:   CMP #'+'
        BNE eprim
        JSR inctp
; a number, a text, (...), .T., a field, a variable, a function
eprim:  TSX
        CPX #$48
        BCS epr0
        .err "TOO COMPLEX"
epr0:   JSR skipsp
        CMP #'('
        BNE epr1
        JSR inctp
        JSR expr
        LDA #')'
        JMP needch
epr1:   CMP #$22
        BEQ etext
        CMP #$27
        BEQ etext
        CMP #'['
        BNE epr2
        LDA #']'
        BNE etext
epr2:   CMP #'.'
        BNE epr3
        INY
        LDA (TP),Y
        CMP #'0'
        BCC epr2a
        CMP #':'
        BCC enum
epr2a:  JSR upc
        LDX #1
        CMP #'T'
        BEQ epr2b
        CMP #'Y'
        BEQ epr2b
        DEX
        CMP #'F'
        BEQ epr2b
        CMP #'N'
        BNE eprsyn
epr2b:  INY
        LDA (TP),Y
        CMP #'.'
        BNE eprsyn
        STX VA+1
        LDA #'L'
        STA VA
        LDA #3
addtp:  CLC
        ADC TP
        STA TP
        BCC epr2c
        INC TP+1
epr2c:  RTS
epr3:   CMP #'0'
        BCC eprsyn
        CMP #':'
        BCC enum
        JMP ename
eprsyn: JMP synerr
etext:  STA B0
        JSR inctp
        LDY #0
etx1:   LDA (TP),Y
        BEQ eprsyn
        CMP B0
        BEQ etx2
        INY
        BNE etx1
etx2:   STY VA+1
        .movw TP,VA+2
        LDA #'C'
        STA VA
        INY
        TYA
        BNE addtp
enum:   LDY #0
        .movw TP,SP1
enm1:   LDA (TP),Y
        CMP #'.'
        BNE enm2
        INY                     ; (5.AND.: the point is not its)
        LDA (TP),Y
        DEY
        JSR isal
        BCS enm3
        BCC enm2a
enm2:   CMP #'0'
        BCC enm3
        CMP #':'
        BCS enm3
enm2a:  INY
        BNE enm1
enm3:   STY SL1
        TYA
        JSR addtp
        JSR ntext
        BCS eprsyn
        RTS
; mname: after getname, A what follows: M->NAME: C set, NAME the variable's
mname:  CMP #'-'
        BNE mnm8
        INY
        LDA (TP),Y
        CMP #'>'
        BNE mnm8
        LDA NAME+1
        BNE mnm8
        LDA NAME
        CMP #'M'
        BNE mnm8
        LDA #2
        JSR addtp
        JSR getname
        BCC mnm9
        RTS
mnm9:   JMP synerr
mnm8:   CLC
        RTS
ename:  JSR getname
        BCC eprsyn
        JSR skipsp
        CMP #'('
        JEQ efunc
        JSR mname
        BCS enx3
enx2:   JSR findfld
        BCC enx3
; the field FP0 of the record -> VA
fldval: JSR fldtxt
        CMP #'N'
        BNE fdv1
        JSR ntext
        LDA #0
        RTS
fdv1:   CMP #'L'
        BNE fdv3
        LDY #0
        LDX #1
        LDA (SP1),Y
        JSR upc
        CMP #'T'
        BEQ fdv2
        CMP #'Y'
        BEQ fdv2
        DEX
fdv2:   STX VA+1
        LDA #'L'
        STA VA
        RTS
fdv3:   CMP #'D'
        BEQ fdv4
        LDA #'C'
fdv4:   STA VA
        LDA SL1
        STA VA+1
        .movw SP1,VA+2
        RTS
enx3:   JSR findvar
        BCS varval
        .err "NO SUCH NAME"
; the variable at Z2 -> VA
varval: LDY #12
        LDA (Z2),Y
        STA VA
        CMP #'N'
        BEQ vvl2
        INY
        LDA (Z2),Y
        STA VA+1
        CLC
        LDA Z2
        ADC #14
        STA VA+2
        LDA Z2+1
        ADC #0
        STA VA+3
        RTS
vvl2:   LDX #0
vvl3:   INY
        LDA (Z2),Y
        STA VA+1,X
        INX
        CPX #7
        BNE vvl3
        RTS
; fldtxt: field FP0's text: SP1/SL1; A its type
fldtxt: LDY #FE_W
        LDA (FP0),Y
        STA SL1
        LDY #FE_O
        CLC
        LDA (FP0),Y
        ADC REC
        STA SP1
        INY
        LDA (FP0),Y
        ADC REC+1
        STA SP1+1
        LDY #FE_TYP
        LDA (FP0),Y
        RTS
; findfld: NAME a field: C set, FP0 it
findfld: LDA NF
        BEQ ffd8
        STA B0
        .movi FLD,FP0
ffd1:   LDY #0
ffd2:   LDA (FP0),Y
        CMP NAME,Y
        BNE ffd3
        INY
        CPY #10
        BNE ffd2
        SEC
        RTS
ffd3:   JSR nextfld
        DEC B0
        BNE ffd1
ffd8:   CLC
        RTS
nextfld: CLC
        LDA FP0
        ADC #16
        STA FP0
        BCC nfl9
        INC FP0+1
nfl9:   RTS

; ---------------- variables: the size (2), the name (10), the type, the value
; findvar: NAME: C set, Z2 it
findvar: .movi VARS,Z2
fva1:   LDA Z2
        CMP VEND
        LDA Z2+1
        SBC VEND+1
        BCS fva8
        LDY #2
fva2:   LDA (Z2),Y
        CMP NAME-2,Y
        BNE fva3
        INY
        CPY #12
        BNE fva2
        SEC
        RTS
fva3:   JSR nextvar
        JMP fva1
fva8:   CLC
        RTS
nextvar: LDY #0
        CLC
        LDA Z2
        ADC (Z2),Y
        TAX
        INY
        LDA Z2+1
        ADC (Z2),Y
        STA Z2+1
        STX Z2
        RTS
; setvar: NAME = VA
setvar: LDA VA                  ; (its text may be a variable's: copied)
        CMP #'N'
        BEQ stv1
        CMP #'L'
        BEQ stv1
        PHA
        LDA VA+1
        STA SL1
        .movw VA+2,SP1
        LDA SL1
        JSR talloc
        JSR tput1
        PLA
        STA VA
stv1:   JSR delvar
        LDA #0
        STA W0+1
        LDX VA
        LDA #20
        CPX #'N'
        BEQ stv2
        LDA #14
        CPX #'L'
        BEQ stv2
        CLC
        ADC VA+1
        BCC stv2
        INC W0+1
stv2:   STA W0
        CLC
        LDA VEND
        STA Z2
        ADC W0
        STA W1
        LDA VEND+1
        STA Z2+1
        ADC W0+1
        STA W1+1
        LDA W1
        CMP #<VARS+VARSN
        LDA W1+1
        SBC #>VARS+VARSN
        BCC stv3
        .err "NO ROOM FOR VARIABLES"
stv3:   LDY #0
        LDA W0
        STA (Z2),Y
        INY
        LDA W0+1
        STA (Z2),Y
        INY
stv4:   LDA NAME-2,Y
        STA (Z2),Y
        INY
        CPY #12
        BNE stv4
        LDA VA
        STA (Z2),Y
        CMP #'N'
        BEQ stv6
        INY
        LDA VA+1
        STA (Z2),Y
        LDX VA
        CPX #'L'
        BEQ stv8
        STA SL1
        .movw VA+2,SP1
        CLC
        LDA Z2
        ADC #14
        STA Z2
        BCC stv5
        INC Z2+1
stv5:   JSR tput1
        JMP stv8
stv6:   LDX #0
stv7:   INY
        LDA VA+1,X
        STA (Z2),Y
        INX
        CPX #7
        BNE stv7
stv8:   .movw W1,VEND
        RTS
; delvar: NAME's variable gone
delvar: JSR findvar
        BCC dlv9
        .movw Z2,MD
        JSR nextvar
        .movw Z2,MS
        SEC
        LDA VEND
        SBC MS
        STA MC
        LDA VEND+1
        SBC MS+1
        STA MC+1
        SEC
        LDA MS
        SBC MD
        STA W0
        LDA MS+1
        SBC MD+1
        STA W0+1
        SEC
        LDA VEND
        SBC W0
        STA VEND
        LDA VEND+1
        SBC W0+1
        STA VEND+1
        JMP movf
dlv9:   RTS

; ---------------- functions ----------------
efunc:  LDA #<fnctab
        LDX #>fnctab
        JSR lookup
        BCS efn1
        .err "NO SUCH FUNCTION"
efn1:   JSR inctp
        LDA ABASE
        PHA
        LDA ARGC
        PHA
        LDY #2
efn2:   LDA (Z0),Y
        PHA
        DEY
        BPL efn2
        LDA VSP
        STA ABASE
        LDA #0
        STA ARGC
        JSR skipsp
        CMP #')'
        BEQ efn4
efn3:   JSR tyname              ; TYPE(no such name): U
        BCS efn3a
        JSR efsub
efn3a:
        JSR comma
        BCS efn3
efn4:   LDA #')'
        JSR needch
        PLA
        STA JF
        PLA
        STA JF+1
        PLA                     ; the arguments: at least * 16 + at most
        PHA
        AND #15
        CMP ARGC
        BCC efn8
        PLA
        LSR
        LSR
        LSR
        LSR
        CMP ARGC
        BEQ efn5
        BCS efn8
efn5:   JSR efcall
        LDA ABASE
        STA VSP
        PLA
        STA ARGC
        PLA
        STA ABASE
        RTS
efn8:   .err "WRONG ARGUMENTS"
efcall: JMP (JF)
; tyname: TYPE( before a name that is no field and no variable, and a ) ?
; C set: its argument, of type U, made
tyname: TSX
        LDA $0103,X
        CMP #<f_type
        BNE tyn9
        LDA $0104,X
        CMP #>f_type
        BNE tyn9
        LDA TP
        PHA
        LDA TP+1
        PHA
        JSR getname
        BCC tyn8
        JSR skipsp
        CMP #')'
        BNE tyn8
        JSR findfld
        BCS tyn8
        JSR findvar
        BCS tyn8
        PLA
        PLA
        LDA #'U'
        STA VA
        INC ARGC
        JSR push
        SEC
        RTS
tyn8:   PLA
        STA TP+1
        PLA
        STA TP
tyn9:   CLC
        RTS
efsub:  LDA ABASE               ; (an argument: ours kept)
        PHA
        LDA ARGC
        PHA
        JSR expr
        JSR push
        PLA
        CLC
        ADC #1
        STA ARGC
        PLA
        STA ABASE
        RTS
; arg: argument A (0 ...) -> VA; argn: as a number -> A/X; argt: as a text
; -> SP1/SL1
arg:    ASL
        ASL
        ASL
        ADC ABASE
        TAY
        LDX #0
arg1:   LDA VSTK,Y
        STA VA,X
        INY
        INX
        CPX #8
        BNE arg1
        LDA VA
        RTS
argn:   JSR arg
        JMP int16
; argb: as a number 0-255 (below: 0, above: 255)
argb:   JSR argn
        CPX #0
        BEQ agb9
        BMI agb1
        LDA #255
        RTS
agb1:   LDA #0
agb9:   RTS
argt:   JSR arg
        CMP #'C'
        BEQ agt1
        JMP typerr
agt1:   LDA VA+1
        STA SL1
        .movw VA+2,SP1
        LDA SL1
        RTS
argd:   JSR arg
        CMP #'D'
        BEQ agt1
        JMP typerr
retl:   STA VA+1                ; A = 0, 1: a condition
        LDA #'L'
        STA VA
        RTS
retb:   LDX #0
        JMP u16
rett:   STX VA+1                ; SP1, X bytes: a text
        .movw SP1,VA+2
        LDA #'C'
        STA VA
        RTS
f_rtrim: LDA #0
        JSR argt
        LDX SL1
frt1:   CPX #0
        BEQ rett
        TXA
        TAY
        DEY
        LDA (SP1),Y
        CMP #32
        BNE rett
        DEX
        JMP frt1
f_ltrim: LDA #0
        JSR argt
flt1:   LDX SL1
        BEQ rett
        LDY #0
        LDA (SP1),Y
        CMP #32
        BNE rett
        .incw SP1
        DEC SL1
        JMP flt1
f_upper: LDA #0
        JSR argt
        JSR talloc
        JSR tput1
        LDY SL1
fup1:   DEY
        CPY #$FF
        BEQ fup9
        LDA (VA+2),Y
        JSR upc
        STA (VA+2),Y
        JMP fup1
fup9:   RTS
f_lower: LDA #0
        JSR argt
        JSR talloc
        JSR tput1
        LDY SL1
flw1:   DEY
        CPY #$FF
        BEQ fup9
        LDA (VA+2),Y
        CMP #'A'
        BCC flw1
        CMP #'['
        BCS flw1
        ORA #$20
        STA (VA+2),Y
        BNE flw1
f_left: LDA #1
        JSR argb
        PHA
        LDA #0
        JSR argt
        PLA
        CMP SL1
        BCC flf1
        LDA SL1
flf1:   TAX
        JMP rett
f_right: LDA #1
        JSR argb
        PHA
        LDA #0
        JSR argt
        PLA
        CMP SL1
        BCS frg1
        TAX
        SEC
        LDA SL1
        STX SL1
        SBC SL1
        JSR sp1add
frg1:   LDX SL1
        JMP rett
sp1add: CLC
        ADC SP1
        STA SP1
        BCC spa9
        INC SP1+1
spa9:   RTS
f_substr: LDA #255
        STA B3
        LDA ARGC
        CMP #3
        BNE fsu1
        LDA #2
        JSR argb
        STA B3
fsu1:   LDA #1
        JSR argb
        CMP #0
        BNE fsu2
        LDA #1
fsu2:   PHA
        LDA #0
        JSR argt
        PLA
        SEC
        SBC #1
        CMP SL1
        BCC fsu3
        LDX #0
        JMP rett
fsu3:   PHA
        JSR sp1add
        PLA
        STA B0
        SEC
        LDA SL1
        SBC B0
        CMP B3
        BCC fsu4
        LDA B3
fsu4:   TAX
        JMP rett
f_at:   LDA #1
        JSR argt
        STA SL2
        .movw SP1,SP2
        LDA #0
        JSR argt
        JSR instr
        JMP retb
f_len:  LDA #0
        JSR argt
        JMP retb
f_space: LDA #0
        JSR argb
        PHA
        JSR talloc
        PLA
        TAX
        LDA #32
        JMP tfill
f_repl: LDA #1
        JSR argb
        STA B3
        LDA #0
        JSR argt
        LDA #0                  ; the length: n * its length
        LDX B3
        BEQ frp2
frp1:   CLC
        ADC SL1
        BCS frp8
        DEX
        BNE frp1
frp2:   CMP #255
        BCS frp8
        JSR talloc
frp3:   LDA B3
        BEQ spa9
        JSR tput1
        DEC B3
        JMP frp3
frp8:   JMP toolong
f_str:  LDA #10
        STA FW
        LDA #0
        STA FD
        LDA ARGC
        CMP #2
        BCC fst2
        BEQ fst1
        LDA #2
        JSR argb
        CMP #10
        BCC fst0
        LDA #9
fst0:   STA FD
fst1:   LDA #1
        JSR argb
        CMP #31
        BCC fst1a
        LDA #30
fst1a:  STA FW
fst2:   LDA #0
        JSR arg
        JSR neednum
        JSR fmtw
        BCC fst4
        LDX FW                  ; (no room: stars)
        STX NLEN
        BEQ fst4
        LDA #'*'
fst3:   STA NBUF-1,X
        DEX
        BNE fst3
fst4:   LDA NLEN
        STA SL1
        .movi NBUF,SP1
        LDA SL1
        JSR talloc
        JMP tput1
f_val:  LDA #0
        JSR argt
        JMP ntext
f_int:  LDA #0
        JSR arg
        JSR neednum
        LDX #VA
fin1:   LDA VA+7
        BEQ fin9
        JSR div10
        JMP fin1
fin9:   RTS
f_round: LDA #1
        JSR argb
        PHA
        LDA #0
        JSR arg
        JSR neednum
        PLA
        CMP #9
        BCC fro1
        LDA #8
fro1:   LDX #VA
        JMP nround
f_abs:  LDA #0
        JSR arg
        JSR neednum
        LDA VA+6
        BPL fin9
        LDX #VA
        JMP nneg
twon:   LDA #1                  ; VA, VB the two numbers
        JSR arg
        JSR neednum
        LDX #7
twn1:   LDA VA,X
        STA VB,X
        DEX
        BPL twn1
        LDA #0
        JSR arg
        JMP neednum
f_mod:  JSR twon
        JMP nmod
f_max:  LDA #0
        .byte $2C
f_min:  LDA #$80
        STA B3
        JSR twon
        JSR nsub
        LDA VA+6
        EOR B3
        ASL
        LDA #0                  ; the first, or the second
        ROL
        JMP arg
f_chr:  LDA #0
        JSR argb
        PHA
        LDA #1
        JSR talloc
        PLA
        LDY #0
        STA (Z2),Y
        RTS
f_asc:  LDA #0
        JSR argt
        BEQ fas1
        LDY #0
        LDA (SP1),Y
fas1:   JMP retb
f_iif:  LDA #0
        JSR arg
        JSR needl
        EOR #1
        CLC
        ADC #1
        JMP arg
f_recno: LDA RN
        LDX RN+1
        JMP u16
f_recc: LDA NR
        LDX NR+1
        JMP u16
f_eof:  JSR ateof
        LDA #0
        ROL
        JMP retl
f_bof:  LDA BOFF
        JMP retl
f_found: LDA FNDF
        JMP retl
f_del:  LDA #0
        LDX NF
        BEQ fdl2
        TAY
        LDA (REC),Y
        CMP #'*'
        BNE fdl1
        LDA #1
        .byte $2C
fdl1:   LDA #0
fdl2:   JMP retl
f_date: LDA #<TODAY
        STA VA+2
        LDA #>TODAY
        STA VA+3
        LDA #8
        STA VA+1
        LDA #'D'
        STA VA
        RTS
f_dtos: LDA #0
        JSR argd
        LDX SL1
        JMP rett
f_dtoc: LDA #0
        JSR argd
        LDA #10
        JSR talloc
        LDY #0
        LDX #0
fdc1:   CPX #4
        BEQ fdc2
        CPX #6
        BNE fdc3
fdc2:   LDA #'-'
        STA (Z2),Y
        INC Z2
        BNE fdc3
        INC Z2+1
fdc3:   LDA (SP1),Y
        STA (Z2),Y
        INY
        INX
        CPX #8
        BNE fdc1
        RTS
f_ctod: LDA #0
        JSR argt
; ctod: SP1/SL1's digits, YYYYMMDD with anything between -> VA, a date
; (C set: not one, blank)
ctod:   LDA #8
        JSR talloc
        LDA #'D'
        STA VA
        LDY #0
        STY B0
ctd1:   CPY SL1
        BEQ ctd3
        LDA (SP1),Y
        INY
        CMP #'0'
        BCC ctd1
        CMP #':'
        BCS ctd1
        LDX B0
        CPX #8
        BCS ctd8
        STA DIG,X
        INC B0
        BNE ctd1
ctd3:   LDA B0
        CMP #8
        BNE ctd8
        LDX #4                  ; the month 1-12, the day 1-31
        JSR two10
        BEQ ctd8
        CMP #13
        BCS ctd8
        STA B0
        LDX #6
        JSR two10
        BEQ ctd8
        CMP #32
        BCS ctd8
        CMP #29                 ; 29, 30, 31: does the month have it?
        BCC ctd6
        TAY
        LDA B0
        CMP #2
        BEQ ctd5
        CPY #31
        BCC ctd6
        CMP #8                  ; (31 days: 1 3 5 7, 8 10 12)
        ADC #0
        LSR
        BCC ctd8
        BCS ctd6
ctd5:   CPY #30
        BCS ctd8
        LDX #2                  ; 29 February: every 4th year, of the
        JSR two10               ;  hundreds every 4th
        BNE ctd5a
        LDX #0
        JSR two10
ctd5a:  AND #3
        BNE ctd8
ctd6:   LDY #7
ctd4:   LDA DIG,Y
        STA (Z2),Y
        DEY
        BPL ctd4
        CLC
        RTS
ctd8:   LDX #8
        LDA #32
        JSR tfill
        SEC
        RTS
two10:  LDA DIG,X
        AND #15
        STA B1
        ASL
        ASL
        ADC B1
        ASL
        STA B1
        LDA DIG+1,X
        AND #15
        CLC
        ADC B1
        RTS
f_year: LDA #0
        LDX #4
        BNE dpart
f_month: LDA #4
        LDX #2
        BNE dpart
f_day:  LDA #6
        LDX #2
dpart:  PHA
        TXA
        PHA
        LDA #0
        JSR argd
        PLA
        STA SL1
        PLA
        JSR sp1add
        JMP ntext
f_time: JSR rt_clk
        LDA #8
        JSR talloc
        LDA CLKH
        JSR tim2
        LDA CLKM
        JSR tim1
        LDA CLKS
tim1:   PHA
        LDY #0
        LDA #':'
        STA (Z2),Y
        .incw Z2
        PLA
tim2:   LDX #'0'
tim3:   CMP #10
        BCC tim4
        SBC #10
        INX
        BNE tim3
tim4:   ORA #'0'
        LDY #1
        STA (Z2),Y
        DEY
        TXA
        STA (Z2),Y
        LDA #2
        CLC
        ADC Z2
        STA Z2
        BCC tim9
        INC Z2+1
tim9:   RTS
f_inkey: JSR GETIN
        JSR p2a
        JMP retb
f_type: LDA #0
        JSR arg
        PHA
        LDA #1
        JSR talloc
        PLA
        LDY #0
        STA (Z2),Y
        RTS
fnctab: .byte "TRIM",0
        .word f_rtrim
        .byte $11
        .byte "RTRIM",0
        .word f_rtrim
        .byte $11
        .byte "LTRIM",0
        .word f_ltrim
        .byte $11
        .byte "UPPER",0
        .word f_upper
        .byte $11
        .byte "LOWER",0
        .word f_lower
        .byte $11
        .byte "SUBSTR",0
        .word f_substr
        .byte $23
        .byte "LEFT",0
        .word f_left
        .byte $22
        .byte "RIGHT",0
        .word f_right
        .byte $22
        .byte "AT",0
        .word f_at
        .byte $22
        .byte "LEN",0
        .word f_len
        .byte $11
        .byte "SPACE",0
        .word f_space
        .byte $11
        .byte "REPLICATE",0
        .word f_repl
        .byte $22
        .byte "STR",0
        .word f_str
        .byte $13
        .byte "VAL",0
        .word f_val
        .byte $11
        .byte "INT",0
        .word f_int
        .byte $11
        .byte "ROUND",0
        .word f_round
        .byte $22
        .byte "ABS",0
        .word f_abs
        .byte $11
        .byte "MOD",0
        .word f_mod
        .byte $22
        .byte "MAX",0
        .word f_max
        .byte $22
        .byte "MIN",0
        .word f_min
        .byte $22
        .byte "CHR",0
        .word f_chr
        .byte $11
        .byte "ASC",0
        .word f_asc
        .byte $11
        .byte "IIF",0
        .word f_iif
        .byte $33
        .byte "RECNO",0
        .word f_recno
        .byte $00
        .byte "RECCOUNT",0
        .word f_recc
        .byte $00
        .byte "EOF",0
        .word f_eof
        .byte $00
        .byte "BOF",0
        .word f_bof
        .byte $00
        .byte "FOUND",0
        .word f_found
        .byte $00
        .byte "DELETED",0
        .word f_del
        .byte $00
        .byte "DATE",0
        .word f_date
        .byte $00
        .byte "DTOC",0
        .word f_dtoc
        .byte $11
        .byte "DTOS",0
        .word f_dtos
        .byte $11
        .byte "CTOD",0
        .word f_ctod
        .byte $11
        .byte "YEAR",0
        .word f_year
        .byte $11
        .byte "MONTH",0
        .word f_month
        .byte $11
        .byte "DAY",0
        .word f_day
        .byte $11
        .byte "TIME",0
        .word f_time
        .byte $00
        .byte "INKEY",0
        .word f_inkey
        .byte $00
        .byte "TYPE",0
        .word f_type
        .byte $11
        .byte 0

; ---------------- printing values ----------------
; outval: VA as ? shows it
outval: LDA VA
        CMP #'N'
        BNE otv1
        JSR fmtn
outnb:  LDX #0
otn1:   CPX NLEN
        BEQ otn9
        STX B0
        LDA NBUF,X
        JSR putc
        LDX B0
        INX
        BNE otn1
otn9:   RTS
otv1:   CMP #'L'
        BNE otv3
        LDA #'.'
        JSR CHROUT
        LDX #'F'
        LDA VA+1
        BEQ otv2
        LDX #'T'
otv2:   TXA
        JSR putc
        LDA #'.'
        JMP CHROUT
otv3:   LDX VA+1
        STX SL1
        PHA
        .movw VA+2,SP1
        PLA
        CMP #'D'
        BEQ outdat
outtxt: LDY #0
ott1:   CPY SL1
        BEQ otn9
        LDA (SP1),Y
        STY B0
        JSR putc
        LDY B0
        INY
        BNE ott1
outdat: LDY #0                  ; SP1's 8 characters with - between
otd1:   CPY #4
        BEQ otd2
        CPY #6
        BNE otd4
otd2:   STY B0
        LDA #'-'
        TAX
        LDY #0
        LDA (SP1),Y             ; (a blank date: spaces)
        CMP #32
        BNE otd3
        LDX #32
otd3:   TXA
        JSR CHROUT
        LDY B0
otd4:   LDA (SP1),Y
        STY B0
        JSR putc
        LDY B0
        INY
        CPY #8
        BNE otd1
        RTS
outspc: LDA #32
        JMP CHROUT
; outrn: the record's number in 5 columns
outrn:  LDA RN
        LDX RN+1
        JSR u16
        LDA #5
outnw:  STA FW
        LDA #0
        STA FD
        JSR fmtw
        JMP outnb
; ?, ??: values, a space between
c_print: JSR inctp
        LDY #0
        LDA (TP),Y
        CMP #'?'
        BNE cpr1
        JSR inctp
        LDA #$80
        BNE cpr2
cpr1:   LDA #0
cpr2:   PHA
        JSR newlnp              ; (? begins a line)
        JSR skipsp
        BEQ cpr8
cpr3:   JSR expr
        JSR outval
        JSR comma
        BCC cpr7
        JSR outspc
        JMP cpr3
cpr7:   JSR needend
cpr8:   PLA
        BMI cpr9
        LDA #13
        JMP CHROUT
cpr9:   RTS
newlnp: TSX
        LDA STACK+3,X
        BMI cpr9
        JMP newln
STACK  = $0100

; ---------------- the table: moving ----------------
needtab: LDA NF
        BNE ntb9
        .err "NO TABLE IN USE"
ntb9:   RTS
; ateof: C set: past the last record
ateof:  LDA NR
        CMP RN
        LDA NR+1
        SBC RN+1
        LDA #0
        ROL
        EOR #1
        LSR
        RTS
; mul16: W0 * W1 -> W0 (low), W2 (high)
mul16:  .nil W2
        LDY #16
        LSR W0+1
        ROR W0
mls1:   BCC mls2
        CLC
        LDA W2
        ADC W1
        STA W2
        LDA W2+1
        ADC W1+1
        STA W2+1
mls2:   ROR W2+1
        ROR W2
        ROR W0+1
        ROR W0
        DEY
        BNE mls1
        RTS
; setrec: REC = record RN's place (RN 0: 1)
setrec: LDA #0
        STA BOFF
        LDA RN
        ORA RN+1
        BNE str1
        INC RN
str1:
.ifdef C128
        JSR rcput
.endif
        SEC
        LDA RN
        SBC #1
        STA W0
        LDA RN+1
        SBC #0
        STA W0+1
        .movw RL,W1
        JSR mul16
        CLC
.ifdef C128
        LDA W0
        ADC #<FTAB
        STA RECF
        LDA W0+1
        ADC #>FTAB
        STA RECF+1
        JMP rcget
nextrec: .incw RN
        JSR rcput
        CLC
        LDA RECF
        ADC RL
        STA RECF
        LDA RECF+1
        ADC RL+1
        STA RECF+1
        BCC rcget
        LDA #$FF                ; (past everything)
        STA RECF+1
; rcget: the record at RECF in bank 1 -> TAB, where REC points; rcput: back
; there, when the table was changed. Past the blank record at the end
; (BROWSE goes there): neither. WINV 0: nothing of bank 1's at TAB
rcget:  .movi TAB,REC
        LDA #0
        STA WINV
        LDA TEND
        CMP RECF
        LDA TEND+1
        SBC RECF+1
        BCC rcg9
        INC WINV
        .movw RECF,XS
        .movi TAB,XD
        .movw RL,XN
        LDA #1
        JMP bcopy
rcput:  LDA CHG
        BEQ rcg9
        LDA WINV
        BEQ rcg9
        .movw RECF,XD
rcto:   .movi TAB,XS            ; (rcto: to XD)
        .movw RL,XN
        LDA #0
        JMP bcopy
rcg9:   RTS
; bcopy: XN bytes from XS to XD. A 0: into bank 1, else out of it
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
bcopy:  PHA
        LDX #FZEND-FZ
bcp1:   LDA FZ,X
        STA ZSV,X
        DEX
        BPL bcp1
        LDA #1
        STA ZSF
        LDX #fzend-fzcode-1
bcp2:   LDA fzcode,X
        STA FZ,X
        DEX
        BPL bcp2
        LDX #0
        PLA
        BNE bcp3
        LDX #7
bcp3:   LDA #CR_RAM1
        STA FZ+1,X
        .movw XS,FZS
        .movw XD,FZD
        .movw XN,FZC
        LDY #0
        LDA FZC+1
        BEQ bcp5
        STY FZN
bcp4:   JSR FZ
        INC FZS+1
        INC FZD+1
        DEC FZC+1
        BNE bcp4
bcp5:   LDA FZC
        BEQ zback
        STA FZN
        JSR FZ
zback:  LDX #FZEND-FZ
zbk1:   LDA ZSV,X
        STA FZ,X
        DEX
        BPL zbk1
        LDA #0
        STA ZSF
        RTS
; the whole table: rdfar W2 bytes of the file to FTAB (C clear: short),
; wrfar RBN bytes of it into the file; a KB at a time, through TBUF
farbeg: .movi FTAB,XF
        RTS
rdfar:  .movw W2,XL
        JSR farbeg
rdf1:   JSR farn
        BEQ rdf8
        .movw XN,W2
        .movi TBUF,W1
        JSR rdall
        BCC rdf9
        .movi TBUF,XS
        .movw XF,XD
        LDA #0
        JSR bcopy
        JSR farnxt
        JMP rdf1
rdf8:   SEC
rdf9:   RTS
wrfar:  .movw RBN,XL
        JSR farbeg
wrf1:   JSR farn
        BEQ rdf8
        .movw XF,XS
        .movi TBUF,XD
        LDA #1
        JSR bcopy
        .movw XN,RBN
        LDA #<TBUF
        LDX #>TBUF
        JSR wrbuf
        JSR farnxt
        JMP wrf1
; farn: XN = the next piece's length, XL less it (Z set: none)
farn:   .movi TBUFN,XN
        LDA XL
        CMP #<TBUFN
        LDA XL+1
        SBC #>TBUFN
        BCS frn1
        .movw XL,XN
frn1:   SEC
        LDA XL
        SBC XN
        STA XL
        LDA XL+1
        SBC XN+1
        STA XL+1
        LDA XN
        ORA XN+1
        RTS
farnxt: CLC
        LDA XF
        ADC XN
        STA XF
        LDA XF+1
        ADC XN+1
        STA XF+1
        RTS
.else
        LDA W0
        ADC #<TAB
        STA REC
        LDA W0+1
        ADC #>TAB
        STA REC+1
        RTS
nextrec: .incw RN
        CLC
        LDA REC
        ADC RL
        STA REC
        LDA REC+1
        ADC RL+1
        STA REC+1
        RTS
.endif
c_go:   JSR needtab
        LDA #<kto               ; (GO TO n, GOTO n)
        LDX #>kto
        JSR iskw
        LDA #<ktop
        LDX #>ktop
        JSR iskw
        BCS gotop
        LDA #<kbot
        LDX #>kbot
        JSR iskw
        BCS cgo2
        JSR xprend
        JSR int16
        STA W0
        STX W0+1
        ORA W0+1
        BEQ cgo8
        LDA NR
        CMP W0
        LDA NR+1
        SBC W0+1
        BCC cgo8
        .movw W0,RN
        JMP cgo3
cgo8:   .err "NO SUCH RECORD"
cgo2:   .movw NR,RN
cgo3:   JSR setrec
shorec: JSR talk
        BCC shr9
        JSR ateof
        BCC shr1
        .prs "END OF FILE|"
        RTS
shr1:   .prs "RECORD "
        LDA RN
        LDX RN+1
        JSR rt_pru
        LDA #13
        JMP CHROUT
gotop:  JSR totop
        JMP shorec
totop:  .movi 1,RN
        JMP setrec
; talk: C set at the prompt (a program runs silently, unless SET TALK ON)
talk:   LDA PDEP
        BEQ tlk1
        LDA TALKF
        BNE tlk1
        CLC
shr9:   RTS
tlk1:   SEC
        RTS
c_skip: JSR needtab
        LDA #1
        LDX #0
        STA W0
        STX W0+1
        JSR skipsp
        BEQ csk1
        JSR xprend
        JSR int16
        STA W0
        STX W0+1
csk1:   LDX #0
        STX B1
        LDA W0+1
        BPL csk3
        CLC                     ; back
        LDA RN
        ADC W0
        STA W1
        LDA RN+1
        ADC W0+1
        STA W1+1
        BMI csk2
        ORA W1
        BNE csk5
csk2:   INC B1
        .movi 1,W1
        JMP csk5
csk3:   CLC
        LDA RN
        ADC W0
        STA W1
        LDA RN+1
        ADC W0+1
        STA W1+1
        BCS csk4
        LDA NR
        CMP W1
        LDA NR+1
        SBC W1+1
        BCS csk5
csk4:   CLC
        LDA NR
        ADC #1
        STA W1
        LDA NR+1
        ADC #0
        STA W1+1
csk5:   .movw W1,RN
        JSR setrec
        LDA B1
        STA BOFF
        JMP shorec

; ---------------- scans ----------------
; scope: A = 0: the current record, 1: all, unless the statement says ALL,
; NEXT n, RECORD n, FOR, WHILE; the words cut off the line; each: JV called
; for each record chosen (CNT them)
scope:  STA SCM
        JSR needtab
        LDA #0
        STA FORP+1
        STA WHIP+1
        STA SCN
        STA SCN+1
        LDA #<kfor
        LDX #>kfor
        JSR cutkw
        BCC scp1
        LDA W0
        STA FORP
        LDA W0+1
        STA FORP+1
        LDA #1
        STA SCM
scp1:   LDA #<kwhile
        LDX #>kwhile
        JSR cutkw
        BCC scp2
        LDA W0
        STA WHIP
        LDA W0+1
        STA WHIP+1
        LDA #2
        STA SCM
scp2:   LDA #<kall
        LDX #>kall
        JSR iskw
        BCC scp3
        LDA #1
        STA SCM
        RTS
scp3:   LDA #<krest
        LDX #>krest
        JSR iskw
        BCC scp4
        LDA #2
        STA SCM
        RTS
scp4:   LDA #<knext
        LDX #>knext
        JSR iskw
        BCC scp5
        JSR expr
        JSR int16
        STA SCN
        STX SCN+1
        LDA #3
        STA SCM
        RTS
scp5:   LDA #<krec
        LDX #>krec
        JSR iskw
        BCC scp9
        JSR expr
        JSR int16
        STA RN
        STX RN+1
        LDA RN
        ORA RN+1
        BEQ scp8
        JSR ateof
        BCS scp8
        JSR setrec
        LDA #0
        STA SCM
scp9:   RTS
scp8:   JMP cgo8
; each: A/X the call
each:   STA EJV
        STX EJV+1
        .movw TSP,ETSP
        LDA #0
        STA CNT
        STA CNT+1
        LDA SCM
        CMP #1
        BNE eac1
        JSR totop
eac1:   JSR ateof
        BCS eac9
        JSR STOP
        BEQ eac9
        LDA SCM
        CMP #3
        BNE eac2
        LDA SCN
        ORA SCN+1
        BEQ eac9
        LDA SCN
        BNE eac1a
        DEC SCN+1
eac1a:  DEC SCN
eac2:   .movw ETSP,TSP
        LDA WHIP+1
        BEQ eac3
        STA TP+1
        LDA WHIP
        STA TP
        JSR cond
        BEQ eac9
        JSR needend
eac3:   LDA FORP+1
        BEQ eac4
        STA TP+1
        LDA FORP
        STA TP
        JSR cond
        PHA
        JSR needend
        PLA
        BEQ eac5
eac4:   INC CNT
        BNE eac4a
        INC CNT+1
eac4a:  JSR eaccal
        BCS eac9
eac5:   LDA SCM
        BEQ eac9
        JSR nextrec
        JMP eac1
eac9:   RTS
eaccal: JMP (EJV)

; ---------------- LIST, DISPLAY ----------------
c_disp: LDA #<kstru
        LDX #>kstru
        JSR iskw
        JCS strucy
        LDA #<kmem
        LDX #>kmem
        JSR iskw
        JCS memry
        LDA #0
        BEQ cls1
c_list: LDA #<kstru
        LDX #>kstru
        JSR iskw
        JCS strucy
        LDA #<kmem
        LDX #>kmem
        JSR iskw
        JCS memry
        LDA #1
cls1:   JSR scope
        LDA #0
        STA LOFF
        LDA #<koff
        LDX #>koff
        JSR iskw
        BCC cls2
        INC LOFF
cls2:   LDA TP
        STA LSTP
        LDA TP+1
        STA LSTP+1
        JSR skipsp
        BNE cls5
        JSR lstbeg              ; the fields' names above
        JSR fields
cls4:   JSR colw
        JSR lstgap
        LDA #18
        JSR CHROUT
        LDY #0
cls4a:  CPY B3
        BEQ cls4d
        CPY #10
        BCS cls4b
        LDA (FP0),Y
        BNE cls4c
cls4b:  LDA #32
cls4c:  STY B0
        JSR putc
        LDY B0
        INY
        BNE cls4a
cls4d:  LDA #$92
        JSR CHROUT
        JSR nextfld
        DEC FCNT
        BNE cls4
        LDA #13
        JSR CHROUT
cls5:   LDA #<listrec
        LDX #>listrec
        JMP each
; a list's row: 7 columns before the first field (none: OFF); lstgap: before
; a field of B3 columns: a space, or a new row when it would not fit in 39
lstbeg: LDX #0
        STX LCOL
        LDA LOFF
        BNE lsb9
        LDX #7
        STX LCOL
        JMP spaces
lsb9:   RTS
lstgap: LDA LFST
        BEQ lsg1
        LDA #0                  ; (the first: no space)
        STA LFST
        BEQ lsg3
lsg1:   SEC
        LDA LCOL
        ADC B3
        BCS lsg2
        CMP #WID
        BCS lsg2
        JSR outspc
        INC LCOL
        BNE lsg3
lsg2:   LDA #13
        JSR CHROUT
        LDX #7
        STX LCOL
        JSR spaces
lsg3:   CLC
        LDA LCOL
        ADC B3
        STA LCOL
        RTS
spaces: STX B0
        JSR outspc
        LDX B0
        DEX
        BNE spaces
        RTS
fields: LDA #1
        STA LFST
        .movi FLD,FP0
        LDA NF
        STA FCNT
        RTS
; colw: B3 the columns field FP0 takes
colw:   LDY #FE_W
        LDA (FP0),Y
        STA B3
        LDY #FE_TYP
        LDA (FP0),Y
        CMP #'D'
        BNE clw9
        LDA #10
        STA B3
clw9:   RTS
outfld: JSR fldtxt              ; field FP0 as it is in the record
        CMP #'D'
        BEQ otf1
        JMP outtxt
otf1:   JMP outdat
listrec: LDX #0
        STX LCOL
        INX
        STX LFST
        LDA LOFF
        BNE lsr2
        LDA #7
        STA LCOL
        JSR outrn
        LDY #0                  ; * : deleted
        LDA (REC),Y
        JSR CHROUT
        JSR outspc
lsr2:   LDA LSTP
        STA TP
        LDA LSTP+1
        STA TP+1
        JSR skipsp
        BNE lsr4
        JSR fields
lsr3:   JSR colw
        JSR lstgap
        JSR outfld
        JSR nextfld
        DEC FCNT
        BNE lsr3
        BEQ lsr9
lsr4:   .movw TP,W0             ; a field alone: in its columns
        LDA W0
        PHA
        LDA W0+1
        PHA
        JSR getname
        BCC lsr6
        JSR skipsp
        BEQ lsr5
        CMP #','
        BNE lsr6
lsr5:   JSR findfld
        BCC lsr6
        PLA
        PLA
        JSR colw
        JSR lstgap
        JSR outfld
        JMP lsr7
lsr6:   PLA
        STA TP+1
        PLA
        STA TP
        JSR expr
        LDA VA
        CMP #'N'
        BEQ lsr6b
        LDX #3
        CMP #'L'
        BEQ lsr6a
        LDX #10
        CMP #'D'
        BEQ lsr6a
        LDX VA+1
lsr6a:  STX B3
        JSR lstgap
        JSR outval
        JMP lsr7
lsr6b:  JSR fmtn
        LDA NLEN
        STA B3
        JSR lstgap
        JSR outnb
lsr7:   JSR comma
        BCS lsr4
        JSR needend
lsr9:   LDA #13
        JSR CHROUT
        JSR more
        BEQ lsr10
        CLC
        RTS
lsr10:  SEC
        RTS
; the fields: name, type, width, decimals
strucy: JSR needtab
        JSR tname
        .prs ": "
        JSR outnr
        .prs " OF "
        LDA RL
        LDX RL+1
        JSR rt_pru
        .prs " BYTES|"
        JSR fields
stc1:   JSR outspc
        LDY #0
stc2:   LDA (FP0),Y
        BNE stc3
        LDA #32
stc3:   STY B0
        JSR putc
        LDY B0
        INY
        CPY #11
        BNE stc2
        LDY #FE_TYP
        LDA (FP0),Y
        JSR putc
        LDY #FE_W
        LDA (FP0),Y
        LDX #0
        JSR u16
        LDA #5
        JSR outnw
        LDY #FE_D
        LDA (FP0),Y
        BEQ stc4
        LDX #0
        JSR u16
        LDA #3
        JSR outnw
stc4:   LDA #13
        JSR CHROUT
        JSR more
        BEQ stc9
        JSR nextfld
        DEC FCNT
        BNE stc1
stc9:   RTS
tname:  LDX #0                  ; the table's name (PETSCII as it is)
tnm1:   CPX TNLEN
        BEQ stc9
        STX B0
        LDA TNAME,X
        JSR CHROUT
        LDX B0
        INX
        BNE tnm1
; the variables
memry:  .movi VARS,Z4
mmy1:   LDA Z4
        CMP VEND
        LDA Z4+1
        SBC VEND+1
        BCS mmy9
        JSR outspc
        LDY #2
mmy2:   LDA (Z4),Y
        BNE mmy3
        LDA #32
mmy3:   STY B0
        JSR putc
        LDY B0
        INY
        CPY #12
        BNE mmy2
        JSR outspc
        LDY #12
        LDA (Z4),Y
        JSR putc
        JSR outspc
        .movw Z4,Z2
        JSR varval
        JSR outval
        LDA #13
        JSR CHROUT
        .movw Z4,Z2
        JSR nextvar
        .movw Z2,Z4
        JSR more
        BNE mmy1
mmy9:   JMP pfree

; ---------------- COUNT, SUM, AVERAGE ----------------
cutto:  LDA #0                  ; TO names: TOP1 where they are
        STA TOP1+1
        LDA #<kto
        LDX #>kto
        JSR cutkw
        BCC ctt9
        LDA W0
        STA TOP1
        LDA W0+1
        STA TOP1+1
ctt9:   RTS
; tovar: VA into the next name of TO (none left: nothing)
tovar:  LDA TOP1+1
        BEQ ctt9
        STA TP+1
        LDA TOP1
        STA TP
        JSR getname
        BCS tov1
        JMP synerr
tov1:   JSR setvar
        JSR comma
        BCC tov2
        LDA TP
        STA TOP1
        LDA TP+1
        STA TOP1+1
        RTS
tov2:   JSR needend
        LDA #0
        STA TOP1+1
        RTS
c_count: JSR cutto
        LDA #1
        JSR scope
        JSR needend
        LDA #<eacnop
        LDX #>eacnop
        JSR each
        JSR talk
        BCC cct1
        JSR outcnt
        LDA #13
        JSR CHROUT
cct1:   LDA CNT
        LDX CNT+1
        JSR u16
        JMP tovar
eacnop: CLC
        RTS
outnr:  LDA NR                  ; the table's records: "1 RECORD", "12 RECORDS"
        LDX NR+1
        JMP outrec
outcnt: LDA CNT
        LDX CNT+1
outrec: PHA                     ; (not 1: an S)
        TXA
        PHA
        TSX
        LDA $0102,X
        PHA
        LDA $0101,X
        TAX
        PLA
        JSR rt_pru
        .prs " RECORD"
        PLA
        TAX
        PLA
        CPX #0
        BNE otc1
        CMP #1
        BEQ otc9
otc1:   .prs "S"
otc9:   RTS
c_avg:  LDA #$80
        BNE csm0
c_sum:  LDA #0
csm0:   STA AVGF
        JSR cutto
        LDA #1
        JSR scope
        JSR skipsp
        BNE csm1
        JMP synerr
csm1:   LDA TP
        STA LSTP
        LDA TP+1
        STA LSTP+1
        LDX #0                  ; eight sums, 0
        STX NSUM
csm2:   LDA #0
        STA SUMS,X
        INX
        CPX #64
        BNE csm2
        LDA #<sumrec
        LDX #>sumrec
        JSR each
        LDA NSUM                ; no record: as many 0s as there are sums
        BNE csm3a
        JSR sumrec
        LDX #63
        LDA #0
csm2a:  STA SUMS,X
        DEX
        BPL csm2a
csm3a:  LDX #0
        STX B3
csm3:   LDA B3
        CMP NSUM
        BEQ otc9
        PHA
        JSR getsum
        BIT AVGF
        BPL csm4
        LDA CNT
        LDX CNT+1
        BNE csm3b
        CMP #0
        BEQ csm4                ; (none: 0)
csm3b:  JSR vbu16
        JSR ndiv
csm4:   JSR push
        JSR talk
        BCC csm5
        JSR outval
        LDA #13
        JSR CHROUT
csm5:   LDX #VA
        JSR popx
        JSR tovar
        PLA
        TAX
        INX
        STX B3
        JMP csm3
; vbu16: A/X -> VB, a number
vbu16:  STA VB+1
        STX VB+2
        LDA #0
        STA VB+3
        STA VB+4
        STA VB+5
        STA VB+6
        STA VB+7
        LDA #'N'
        STA VB
        RTS
getsum: JSR sumx                ; sum A -> VA
        LDY #0
gsm1:   LDA SUMS,X
        STA VA,Y
        INX
        INY
        CPY #8
        BNE gsm1
        LDA #'N'
        STA VA
        RTS
sumx:   ASL
        ASL
        ASL
        TAX
        RTS
sumrec: LDA LSTP
        STA TP
        LDA LSTP+1
        STA TP+1
        LDA #0
        STA SUMI
smr1:   JSR expr
        JSR neednum
        LDX #7
smr2:   LDA VA,X
        STA VB,X
        DEX
        BPL smr2
        LDA SUMI
        JSR getsum
        JSR nadd
        LDA SUMI
        JSR sumx
        LDY #0
smr3:   LDA VA,Y
        STA SUMS,X
        INX
        INY
        CPY #8
        BNE smr3
        INC SUMI
        LDA SUMI
        STA NSUM
        JSR comma
        BCC smr4
        LDA SUMI
        CMP #8
        BCC smr1
        .err "EIGHT AT MOST"
smr4:   JSR needend
        CLC
        RTS

; ---------------- LOCATE, CONTINUE ----------------
c_loc:  JSR needtab
        LDA #<kfor
        LDX #>kfor
        JSR needkw
        LDY #0
clc1:   LDA (TP),Y
        STA LOCB,Y
        INY
        CMP #0
        BNE clc1
        JSR totop
        JMP cnt1
c_cont: JSR needtab
        LDA LOCB
        BNE cnt0
        .err "NO LOCATE YET"
cnt0:   JSR ateof
        BCS cnt8
        JSR nextrec
cnt1:   JSR ateof
        BCS cnt8
        .movi LOCB,TP
        .movi TBUF,TSP
        JSR cond
        PHA
        JSR needend
        PLA
        BNE cnt7
        JSR STOP
        BNE cnt0
        .err "BREAK"
cnt7:   LDA #1
cnt8a:  STA FNDF
        JMP shorec
cnt8:   LDA #0
        BEQ cnt8a

; ---------------- changes ----------------
c_repl: LDA #0
        JSR scope
        LDA TP
        STA LSTP
        LDA TP+1
        STA LSTP+1
        LDA #<replrec
        LDX #>replrec
chgcnt: JSR each
        JSR talk
        BCC chc9
        JSR outcnt
        .prs " CHANGED|"
chc9:   RTS
replrec: LDA LSTP
        STA TP
        LDA LSTP+1
        STA TP+1
rpr1:   JSR getname
        BCC rpr8
        JSR findfld
        BCS rpr2
        .err "NO SUCH FIELD"
rpr2:   LDA FP0
        PHA
        LDA FP0+1
        PHA
        LDA #<kwith
        LDX #>kwith
        JSR needkw
        JSR expr
        PLA
        STA FP0+1
        PLA
        STA FP0
        JSR setfld
        BCC rpr3
        .err "DOES NOT FIT THE FIELD"
rpr3:   JSR comma
        BCS rpr1
        JSR needend
        CLC
        RTS
rpr8:   JMP synerr
; setfld: VA into field FP0 (C set: a number too wide for it, no date)
setfld: LDY #FE_TYP
        LDA (FP0),Y
        CMP #'M'
        BEQ stf8
        CMP #'D'
        BNE stf1
        LDX VA
        CPX #'C'
        BNE stf1
        LDA VA+1
        STA SL1
        .movw VA+2,SP1
        JSR ctod
        BCC stf0
        LDY SL1                 ; (only a blank text is no date)
stf0a:  DEY
        CPY #$FF
        BEQ stf0
        LDA (SP1),Y
        CMP #32
        BEQ stf0a
        RTS
stf0:   LDA #'D'
stf1:   CMP VA
        BEQ stf2
stf8:   JMP typerr
stf2:   LDA #1
        STA CHG
        LDA VA
        CMP #'N'
        BNE stf4
        LDY #FE_W
        LDA (FP0),Y
        STA FW
        INY
        LDA (FP0),Y
        STA FD
        JSR fmtw
        BCC stf3
        RTS
stf3:   JSR fldtxt
        LDY #0
stf3a:  CPY SL1
        BEQ stf9
        LDA NBUF,Y
        STA (SP1),Y
        INY
        BNE stf3a
stf4:   CMP #'L'
        BNE stf5
        JSR fldtxt
        LDX #'T'
        LDA VA+1
        BNE stf4a
        LDX #'F'
stf4a:  TXA
        LDY #0
        STA (SP1),Y
stf9:   CLC
        RTS
stf5:   JSR fldtxt
        .movw VA+2,SP2
        LDY #0
stf6:   CPY SL1
        BEQ stf9
        CPY VA+1
        BCC stf7
        LDA #32
        BNE stf7a
stf7:   LDA (SP2),Y
stf7a:  STA (SP1),Y
        INY
        BNE stf6
c_del:  LDA #'*'
        .byte $2C
c_recal: LDA #32
        STA DELC
        LDA #0
        JSR scope
        JSR needend
        LDA #<delrec
        LDX #>delrec
        JMP chgcnt
delrec: LDA DELC
        LDY #0
        STA (REC),Y
        INY
        STY CHG
        CLC
        RTS
; PACK: the records marked * out
c_pack: JSR needtab
        JSR needend
        JSR totop
.ifdef C128
        .movi FTAB,W0
.else
        .movi TAB,W0            ; where the next one kept goes
.endif
        .nil W1                 ; how many
pak1:   JSR ateof
        BCS pak5
        LDY #0
        LDA (REC),Y
        CMP #'*'
        BEQ pak4
        .incw W1
        LDA W0
.ifdef C128
        CMP RECF
        BNE pak2
        LDA W0+1
        CMP RECF+1
        BEQ pak3
pak2:   .movw W0,XD
        JSR rcto
.else
        CMP REC
        BNE pak2
        LDA W0+1
        CMP REC+1
        BEQ pak3
pak2:   .movw REC,MS
        .movw W0,MD
        .movw RL,MC
        JSR movf
.endif
pak3:   CLC
        LDA W0
        ADC RL
        STA W0
        LDA W0+1
        ADC RL+1
        STA W0+1
pak4:   JSR nextrec
        JMP pak1
pak5:   .movw W1,NR
        .movw W0,TEND
.ifdef C128
        LDA #0
        STA WINV
.endif
        LDA #1
        STA CHG
        JSR mkblank
        JSR totop
        JSR talk
        BCC pak9
        JSR outnr
        .prs " LEFT|"
pak9:   RTS
mkblank:
.ifdef C128
        JSR rcput               ; made at TAB, the current record there again
        .movi TAB,REC
        JSR mkblnk
        .movw TEND,XD
        JSR rcto
        LDA WINV
        BEQ mkb9
        JMP rcget
mkblnk: .movw REC,Z2
.else
        .movw TEND,Z2
.endif
        .movw RL,W0
mkb1:   LDY #0
        LDA #32
        STA (Z2),Y
        .incw Z2
        LDA W0
        BNE mkb2
        DEC W0+1
mkb2:   DEC W0
        LDA W0
        ORA W0+1
        BNE mkb1
mkb9:   RTS
c_zap:  JSR needtab
        JSR needend
        .prs "ALL THE RECORDS GONE? Y/N "
zap1:   JSR GETIN
        CMP #0
        BEQ zap1
        CMP #'Y'
        BNE zap9
        .nil NR
.ifdef C128
        .movi FTAB,TEND
        LDA #0
        STA WINV
.else
        .movi TAB,TEND
.endif
        LDA #1
        STA CHG
        JSR mkblank
        JSR totop
zap9:   LDA #13
        JMP CHROUT
; addrec: one more record, blank, the current one
addrec:
.ifdef C128
        JSR troom
.else
        JSR room
.endif
        LDA W0
        CMP RL
        LDA W0+1
        SBC RL+1
        BCS adr1
        .err "NO ROOM FOR A RECORD"
adr1:   .incw NR
        .movw NR,RN
.ifdef C128
        JSR rcput
        .movw TEND,RECF
        LDA #0
        STA WINV
.else
        .movw TEND,REC
.endif
        CLC
        LDA TEND
        ADC RL
        STA TEND
        LDA TEND+1
        ADC RL+1
        STA TEND+1
        LDA #1
        STA CHG
        LDA #0
        STA BOFF
.ifdef C128
        JSR mkblank
        JMP rcget
.else
        JMP mkblank
.endif
c_app:  JSR needtab
        LDA #<kblank
        LDX #>kblank
        JSR iskw
        BCC cap1
        JSR needend
        JMP addrec
cap1:   JSR needend
cap2:   JSR addrec
        LDA #$80
        STA APPF
        JSR form
        BCC cap2                ; the next one
        LDA #147
        JSR CHROUT
        JMP shorec
c_edit: JSR needtab
        JSR skipsp
        BEQ ced1
        JSR xprend
        JSR int16
        STA RN
        STX RN+1
        ORA RN+1
        BEQ ced8
ced1:   JSR ateof
        BCS ced8
        JSR setrec
        LDA #0
        STA APPF
ced2:   JSR form
        BCS ced9
        BEQ ced3                ; the next record, or the one before
        LDA RN
        SEC
        SBC #1
        TAX
        LDA RN+1
        SBC #0
        STA W0
        TXA
        ORA W0
        BEQ ced2
        STX RN
        LDA W0
        STA RN+1
        JSR setrec
        JMP ced2
ced3:   LDA RN
        CMP NR
        BNE ced4
        LDA RN+1
        CMP NR+1
        BEQ ced2
ced4:   JSR nextrec
        JMP ced2
ced8:   JMP cgo8
ced9:   LDA #147
        JMP CHROUT

; ---------------- the form: a record's fields on the screen ----------------
; form: the current record. C clear: go on, Z set to the next one, else the
; one before; C set: leave (APPEND: an empty first field, RUN/STOP; the
; record then dropped when nothing is in it)
FROWS  = 20
FCOL   = 11
FWID   = 28
form:   LDA #0
        STA FI
frm0:   JSR fdraw
frm1:   JSR fielded             ; -> A the key that ended it
        CMP #3
        BEQ frmq
        CMP #$86                ; F3, F5: a page up, down
        BEQ frmup
        CMP #$87
        BEQ frmdn
        CMP #$91
        BEQ frm4
        LDA FI                  ; RETURN, CRSR down
        BNE frm2
        LDA APPF
        BPL frm2
        JSR recempty            ; APPEND's end
        BCS frmq
frm2:   INC FI
        LDA FI
        CMP NF
        BCC frm5
        LDA #0
        STA FI
frmdn:  LDA #0
        CLC
        RTS
frmup:  LDA APPF
        BMI frm1
        LDA #1
        CLC
        RTS
frm4:   LDA FI
        BEQ frm1
        DEC FI
        LDA FI                  ; (the page of 20 before)
        CMP #FROWS-1
        BEQ frm0
        BNE frm1
frm5:   CMP #FROWS
        BEQ frm0
        BNE frm1
frmq:   JSR stopup
        LDA APPF
        BPL frmq9
        JSR recempty
        BCC frmq9
.ifdef C128
        .movw RECF,TEND
.else
        .movw REC,TEND          ; the blank one off again
.endif
        LDA NR
        BNE frmq1
        DEC NR+1
frmq1:  DEC NR
        .movw NR,RN
        JSR setrec
frmq9:  SEC
        RTS
; recempty: C set: only spaces in the record
recempty: .movw REC,Z2
        .movw RL,W0
rce1:   LDY #0
        LDA (Z2),Y
        CMP #32
        BNE rce8
        .incw Z2
        LDA W0
        BNE rce2
        DEC W0+1
rce2:   DEC W0
        LDA W0
        ORA W0+1
        BNE rce1
        SEC
        RTS
rce8:   CLC
        RTS
; at: the cursor to row A, column Y
at:     TAX
        CLC
        JMP PLOT
; the page of fields FI is on
fdraw:  LDA #147
        JSR CHROUT
        LDA #18
        JSR CHROUT
        JSR outspc
        JSR tname
        .prs "  RECORD "
        LDA RN
        LDX RN+1
        JSR rt_pru
        .prs " OF "
        LDA NR
        LDX NR+1
        JSR rt_pru
        LDY #0
        LDA (REC),Y
        CMP #'*'
        BNE fdw1
        .prs "  DELETED"
fdw1:   JSR outspc
        LDA #$92
        JSR CHROUT
        LDA #24
        LDY #0
        JSR at
        LDA APPF
        BMI fdw2
        .prs " RETURN NEXT  F3 F5 RECORD  STOP ENDS"
        JMP fdw3
fdw2:   .prs " RETURN NEXT  F5 RECORD  STOP ENDS"
fdw3:   LDA #0
        STA FJ
        LDA FI
        CMP #FROWS
        BCC fdw4
        LDA #FROWS
        STA FJ
fdw4:   LDA FJ
        CMP NF
        BEQ fdw9
        JSR setfj
        JSR frmpl
        LDA EROW
        LDY #0
        JSR at
        LDY #0
fdw5:   LDA (FP0),Y
        BEQ fdw6
        STY B0
        JSR putc
        LDY B0
        INY
        CPY #10
        BNE fdw5
fdw6:   JSR ebload
        LDA #0
        STA EREV
        STA EOFS
        LDA #255
        STA EPOS
        JSR ebdraw
        INC FJ
        LDA FJ
        CMP #FROWS
        BNE fdw4
fdw9:   RTS
setfj:  LDA FJ                  ; FP0 = field FJ
        LDX #0
        STX FP0+1
        LDX #4
sfj1:   ASL
        ROL FP0+1
        DEX
        BNE sfj1
        CLC
        ADC #<FLD
        STA FP0
        LDA FP0+1
        ADC #>FLD
        STA FP0+1
        RTS
frmpl:  LDA FJ                  ; its place in the form
        CMP #FROWS
        BCC frw1
        SBC #FROWS
frw1:   CLC
        ADC #2
        STA EROW
        LDA #FCOL
        STA ECOL
.ifdef C128
        LDA SCW                 ; (80 columns: longer)
        SBC #40-FWID
.else
        LDA #FWID
.endif
        STA EWID
        RTS
; ebload: field FP0's text -> EB, EW its width (a date's 10, with -)
ebload: JSR colw
        STA B3
        JSR colw
        LDA B3
        STA EW
        LDA #0
        STA EPL
        JSR fldtxt
        STA ETYP
        CMP #'D'
        BEQ ebl3
        LDY #0
ebl1:   CPY EW
        BEQ ebl9
        LDA (SP1),Y
        STA EB,Y
        INY
        BNE ebl1
ebl3:   LDY #0
        LDX #0
ebl4:   CPY #4
        BEQ ebl5
        CPY #6
        BNE ebl6
ebl5:   LDA #'-'
        STA EB,X
        INX
ebl6:   LDA (SP1),Y
        STA EB,X
        INX
        INY
        CPY #8
        BNE ebl4
ebl9:   RTS
; ebdraw: EB from EOFS on at EROW, ECOL: EWID columns at most, EREV $80
; reversed, the cursor at EPOS the other way
ebdraw: LDA EROW
        LDY ECOL
        JSR rt_scrad
        LDY #0
        LDX EOFS
ebd1:   CPX EW
        BEQ ebd9
        LDA EB,X
        JSR a2p
        JSR p2scr
        EOR EREV
        CPX EPOS
        BNE ebd2
        EOR #$80
ebd2:   .stp
        INX
        INY
        CPY EWID
        BNE ebd1
ebd9:   RTS
p2scr:  CMP #$40                ; PETSCII -> a screen code
        BCC p2s9
        CMP #$60
        BCS p2s1
        AND #$3F
        RTS
p2s1:   AND #$7F
p2s9:   RTS
; fielded: field FI typed over in place; kept when a key leaves it (A)
fielded: LDA FI
        STA FJ
        JSR setfj
        JSR frmpl
        JSR ebload
        LDA #0
        STA EMODE
        STA EPRE
; edcore: the field in EB (EW, ETYP, EPO/EPL, its place), EMODE whose
edcore: LDA #0
        STA EPOS
        STA EOFS
        STA ECHG
        LDX #$80
        STX EREV
        LDX EPRE                ; (a key typed on it empties it)
        BEQ edc1
        LDA #1
edc1:   STA EFR
        LDX #$FF
        JSR nextpl              ; the first place to type in
        LDA EMODE
        BEQ fde1b
        LDA ETYP
        CMP #'N'
        BNE fde1b
        JSR ejust               ; a number: from the left
        LDA EMODE
        CMP #2
        BNE fde1b
        STA EFR
        BEQ fde1b
fde1:   LDA #0
        STA EFR
fde1b:  LDA EPOS                ; the cursor in the window
        CMP EOFS
        BCS fde2
        STA EOFS
fde2:   SEC
        LDA EPOS
        SBC EOFS
        CMP EWID
        BCC fde3
        INC EOFS
        BNE fde2
fde3:   JSR ebdraw
fde4:   JSR ekey
        CMP #13
        BEQ fdlvj
        CMP #3
        BEQ fdlvj
        CMP #17
        BEQ fdlvj
        CMP #$91
        BEQ fdlvj
        CMP #$86
        BEQ fdlvj
        CMP #$87
        BEQ fdlvj
        CMP #$1D
        BEQ fdrgt
        CMP #$9D
        BEQ fdlft
        CMP #$13
        BNE fde5
        LDA #0
        STA EPOS
        LDX #$FF
        JSR nextpl
        JMP fde1
fdlvj:  JMP fdleav
fde5:   CMP #$14
        BEQ fddel
        CMP #$94
        BEQ fdins
        CMP #$93
        BEQ fdclr
        JSR isprt
        BCC fde4
        LDX EPOS
        JSR picok
        BCC fde4
        LDX EFR
        BEQ fde6
        PHA
        JSR eclr
        PLA
fde6:   LDX EPOS
        STA EB,X
        INC ECHG
        BNE fdrgt
        INC ECHG
fdrgt:  LDX EPOS
        JSR nextpl
        JMP fde1
fdlft:  JSR prevpl
        JMP fde1
fddel:  JSR prevpl              ; the one before the cursor out
        BCC fde1a
        JSR picmix
        BCC fdd0
        LDA #32                 ; (between a PICTURE's signs: a space there)
        STA EB,X
        BNE fdd3
fdd0:   INX
fdd1:   CPX EW
        BEQ fdd2
        LDA EB,X
        STA EB-1,X
        INX
        BNE fdd1
fdd2:   LDA #32
        STA EB-1,X
fdd3:   LDA #1
        STA ECHG
fde1a:  JMP fde1
fdins:  JSR picmix
        BCS fde1a
        LDX EW                  ; a space in at the cursor
fdi1:   DEX
        CPX EPOS
        BEQ fdi2
        LDA EB-1,X
        STA EB,X
        JMP fdi1
fdi2:   LDA #32
        STA EB,X
        BNE fdd3
fdclr:  JSR eclr
        JMP fdd3
; eclr: EB emptied but for a PICTURE's signs, the cursor first
eclr:   LDX EW
ecl1:   DEX
        JSR picpl
        BCC ecl2
        LDA #32
        STA EB,X
        STX EPOS
ecl2:   CPX #0
        BNE ecl1
        RTS
; nextpl: EPOS the next place to type in after X (none: as it is); prevpl:
; the one before EPOS, X it (C clear: none)
nextpl: INX
        CPX EW
        BCS npl9
        JSR picpl
        BCC nextpl
        STX EPOS
npl9:   RTS
prevpl: LDX EPOS
ppl1:   CPX #0
        CLC
        BEQ npl9
        DEX
        JSR picpl
        BCC ppl1
        STX EPOS
        RTS
; pich: the PICTURE's sign for column X (X: anything; @!: all of them)
pich:   LDA ETYP
        CMP #'D'
        BEQ pchd
        CMP #'C'
        BNE pch8
        LDA EPL
        BEQ pch8
        LDY EPO
        LDA GPIC,Y
        CMP #'@'
        BEQ pch1
        TXA
        CLC
        ADC EPO
        TAY
        LDA GPIC,Y
        JMP upc
pch1:   LDA GPIC+1,Y
        JMP upc
pch8:   LDA #'X'
        RTS
pchd:   LDA #'-'                ; a date: YYYY-MM-DD
        CPX #4
        BEQ pch9
        CPX #7
        BEQ pch9
        LDA #'9'
pch9:   RTS
; picpl: C set: column X is typed in, not a sign of the PICTURE's own (A)
picpl:  JSR pich
        LDY #PCHN-1
ppc1:   CMP pchars,Y
        BEQ ppc9                ; (C set)
        DEY
        BPL ppc1
        CLC
ppc9:   RTS
pchars: .byte "X9#AN!"
PCHN   = 6
; picmix: C set: the PICTURE is not the same sign all along (X kept)
picmix: TXA
        PHA
        LDX #0
        JSR pich
        STA B0
pmx1:   INX
        CPX EW
        CLC
        BEQ pmx9
        JSR pich
        CMP B0
        BEQ pmx1
        SEC
pmx9:   PLA
        TAX
        RTS
; isprt: C set: the key A is a character: A in ASCII
isprt:  CMP #32
        BCC ipt8
        CMP #$80
        BCC ipt7
        CMP #$A0
        BCC ipt8
        BNE ipt7
        LDA #32                 ; (SHIFT + SPACE)
ipt7:   JSR p2a
        SEC
        RTS
ipt8:   CLC
        RTS
; picok: C set: the character A may stand in column X (A: as it goes in)
picok:  STA B1
        LDA ETYP
        LDY #'9'                ; (a date's -s: passed over)
        CMP #'D'
        BEQ pok1
        LDX EMODE               ; (the form: anything, tried when it is left)
        BEQ pok9
        LDX EPOS
        LDY #'#'
        CMP #'N'
        BEQ pok1
        CMP #'L'
        BEQ pokl
        JSR pich
        TAY
pok1:   LDA B1
        CMP #32
        BEQ pok9
        CPY #'X'
        BEQ pok9
        CPY #'!'
        BEQ pok7
        CPY #'A'
        BEQ poka
        CPY #'N'
        BEQ pokn
        CMP #'0'                ; 9 #: digits
        BCC pok2
        CMP #':'
        BCC pok9
pok2:   CPY #'9'
        BEQ pok8
        CMP #'-'
        BEQ pok9
        CMP #'.'
        BEQ pok9
pok8:   CLC
        RTS
pokl:   LDA B1                  ; T F Y N
        JSR upc
        LDY #3
pokl1:  CMP plets,Y
        BEQ pok10
        DEY
        BPL pokl1
        BMI pok8
pok7:   JSR upc
        STA B1
pok9:   LDA B1
pok10:  SEC
        RTS
pokn:   CMP #':'                ; a letter or a digit
        BCS poka
        CMP #'0'
        BCS pok9
        BCC pok8
poka:   CMP #'_'
        BEQ pok8
        JSR isal
        BCS pok9
        BCC pok8
plets:  .byte "TFYN"
; ejust: EB's spaces at its start to its end
ejust:  LDA #0
        STA B1
ejs1:   LDA EB
        CMP #32
        BNE npl9b
        LDX #0
ejs2:   INX
        CPX EW
        BEQ ejs3
        LDA EB,X
        STA EB-1,X
        BCC ejs2
ejs3:   LDA #32
        STA EB-1,X
        INC B1
        LDA B1
        CMP EW
        BNE ejs1
npl9b:  RTS
; ekey: a key (EPRE first); a message on row 24 goes with it
ekey:   LDA EPRE
        BNE eky3
eky1:   JSR GETIN
        CMP #0
        BEQ eky1
        LDX MSGF
        BEQ eky4
        PHA
.ifdef C128
        LDA #24
        LDY #0
        JSR rt_scrad
.endif
        LDY #WID1
eky2:   LDA MSAV,Y
        .stl
        DEY
        BPL eky2
        PLA
eky3:   LDX #0
        STX EPRE
        STX MSGF
eky4:   RTS
; stopup: until RUN/STOP is up again (a program would end by it)
stopup: JSR STOP
        BEQ stopup
        RTS
; a key that leaves the field: the text into it; one that does not go in
; (a number, a date): the field stays, a message says why. RUN/STOP in
; BROWSE and READ: as it was
fdleav: STA EKEY
        LDX EMODE
        BEQ fdl1b
        CMP #3
        BEQ fdl8
fdl1b:   LDA ECHG
        BEQ fdl8
        .movi TBUF,TSP
        LDA #<EB
        STA SP1
        LDA #>EB
        STA SP1+1
        LDA EW
        STA SL1
        LDA ETYP
        CMP #'N'
        BNE fdl3
        JSR ntext
        BCS fdlbad
        JSR inrange
        BCS fdlbad
        JSR isvar
        BCS fdl2b
        JSR blankeb             ; (an empty number stays empty)
        BCS fdlemp
        BCC fdl6
fdl2b:   LDA EPL                 ; a variable: as the PICTURE has room
        BEQ fdl6
        JSR push
        JSR picnum
        JSR fmtw
        ROR EFIT
        LDX #VA
        JSR popx
        BIT EFIT
        BMI fdlbad
        LDX #VA
        LDA FD
        JSR nround
        JMP fdl6
fdl3:   CMP #'L'
        BNE fdl4
        JSR blankeb
        BCC fdl3b
        JSR isvar
        BCC fdlemp
fdl3b:  LDA EB
        JSR upc
        LDX #1
        CMP #'T'
        BEQ fdl3a
        CMP #'Y'
        BEQ fdl3a
        DEX
        CMP #'F'
        BEQ fdl3a
        CMP #'N'
        BEQ fdl3a
        CMP #32
        BNE fdlbad
fdl3a:  STX VA+1
        LDA #'L'
        STA VA
        BNE fdl6
fdl4:   CMP #'D'
        BNE fdl5
        JSR ctod                ; (-> VA: a date, or a blank one)
        BCC fdl6
        JSR blankeb
        BCC fdlbad
        BCS fdl6
fdl5:   JSR isvar
        BCS fdl5v
        JSR ebstor
        JMP fdl8
fdlemp: JSR fldtxt              ; the field all spaces
        LDX SL1
        LDA #1
        STA CHG
        .movw SP1,Z2
        LDA #32
        JSR tfill
        JMP fdl8
fdl5v:  JSR setevar
        JMP fdl8
fdl6:   JSR isvar
        BCS fdl7
        JSR setfld
        BCS fdlbad
        BCC fdl8
fdl7:   JSR gename
        JSR setvar
fdl8:   LDA EMODE               ; as it is now; READ's: still to be seen as
        CMP #2                  ;  a field
        LDA #0
        STA EOFS
        ROR
        STA EREV
        LDA #255
        STA EPOS
        LDA EMODE
        CMP #2
        BEQ fdl9
        JSR ebload
        JMP fdl10
fdl9:   JSR gload
fdl10:  JSR ebdraw
        LDA EKEY
        RTS
fdlbad: JSR badmsg
        LDA #0
        STA EPOS
        STA EOFS
        LDA EMODE               ; (a number: typing starts it again)
        BEQ fdlb1
        LDA ETYP
        CMP #'N'
        BNE fdlb1
        STA EFR
        JMP fde1b
fdlb1:  JMP fde1
; badmsg: why, on row 24, until the next key
badmsg:
.ifdef C128
        LDA #24
        LDY #0
        JSR rt_scrad
.endif
        LDY #WID1
bdm1:   .ldl
        STA MSAV,Y
        DEY
        BPL bdm1
        STY MSGF
        LDA #24
        LDX #$80
        JSR mbeg
        LDA #<m_num
        LDX #>m_num
        LDY ETYP
        CPY #'D'
        BNE bdm2
        LDA #<m_date
        LDX #>m_date
bdm2:   CPY #'L'
        BNE bdm3
        LDA #<m_yes
        LDX #>m_yes
bdm3:   JSR mputs
        LDA ETYP
        CMP #'N'
        BNE bdm9
        LDA EMODE
        CMP #2
        BNE bdm9
        BIT GE+G_K
        BPL bdm9
        LDA #<m_from
        LDX #>m_from
        JSR mputs
        LDX GE+G_O
        JSR rgget
        JSR mnumv
        LDA #<m_to
        LDX #>m_to
        JSR mputs
        CLC
        LDA GE+G_O
        ADC #7
        TAX
        JSR rgget
        JSR mnumv
bdm9:   LDA #WID
; a row written straight into the screen: mbeg row A, X $80 reversed, and a
; space; mput a character (ASCII); mputs the text A/X (0 ends it); mnum
; A/X as a number, mnumv VA; mfill spaces up to column A
mfill:  STA B3
mfl1:   LDA MX
        CMP B3
        BCS mpt9
        JSR mspc
        JMP mfl1
mbeg:   STX MRV
        LDY #0
        STY MX
        JSR rt_scrad
mspc:   LDA #32
mput:   LDY MX
        CPY #WID
        BCS mpt9
        JSR a2p
        JSR p2scr
        ORA MRV
        .stp
        INC MX
mpt9:   RTS
mnum:   JSR u16
mnumv:  JSR fmtn
        LDX NLEN
        LDA #0
        STA NBUF,X
        LDA #<NBUF
        LDX #>NBUF
mputs:  STA W0
        STX W0+1
mpt1:   LDY #0
        LDA (W0),Y
        BEQ mpt9
        JSR mput
        .incw W0
        JMP mpt1
m_num:  .byte "A number that fits here",0
m_date: .byte "A date is YYYY-MM-DD",0
m_yes:  .byte "T or F",0
m_from: .byte ": ",0
m_to:   .byte " to ",0
; rgget: the 7 bytes at GPIC,X -> VA, a number
rgget:  LDY #0
rgg1:   LDA GPIC,X
        STA VA+1,Y
        INX
        INY
        CPY #7
        BNE rgg1
        LDA #'N'
        STA VA
        RTS
; inrange: VA in the GET's RANGE? C set: not (VA kept)
inrange: LDA EMODE
        CMP #2
        BNE inr8
        BIT GE+G_K
        BPL inr8
        LDX GE+G_O
        JSR inr1                ; below the first?
        BMI inr9
        CLC
        LDA GE+G_O
        ADC #7
        TAX
        JSR inr1                ; above the second?
        BMI inr8
        BEQ inr8
inr9:   SEC
        RTS
inr8:   CLC
        RTS
; inr1: VA - the number at GPIC,X: N, Z as a comparison's; VA kept
inr1:   TXA
        PHA
        JSR push
        LDX #7
inr2:   LDA VA,X
        STA VB,X
        DEX
        BPL inr2
        PLA
        TAX
        JSR rgget               ; (it - VA: the other way round)
        JSR nsub
        LDA VA+1
        ORA VA+2
        ORA VA+3
        ORA VA+4
        ORA VA+5
        ORA VA+6
        BEQ inr4
        LDA VA+6
        EOR #$80
        ORA #1
inr4:   PHA
        LDX #VA
        JSR popx
        PLA
        RTS
; isvar: C set: a GET of a variable is typed, not a field
isvar:  LDA EMODE
        CMP #2
        BNE inr8
        LDA GE+G_K
        LSR
        BCC inr9
        CLC
        RTS
; gename: NAME = its name; setevar: EB into the variable's text (longer
; than EB: its rest stays)
gename: LDX #9
gen1:   LDA GE+G_N,X
        STA NAME,X
        DEX
        BPL gen1
        LDA #0
        STA NAME+10
        RTS
setevar: JSR gename
        JSR findvar
        BCC sev3
        LDY #13
        LDA (Z2),Y
        CMP EW
        BCC sev3
        LDX #0
        INY
sev1:   LDA EB,X
        STA (Z2),Y
        INY
        BNE sev2
        INC Z2+1
sev2:   INX
        CPX EW
        BNE sev1
        RTS
sev3:   LDA #'C'
        STA VA
        LDA EW
        STA VA+1
        .movi EB,W0
        .movw W0,VA+2
        JMP setvar
; ebstor: EB as it is into the field (what does not fit cut, C: what EB
; has not is kept)
ebstor: JSR fldtxt
        LDY #0
ebs1:   CPY SL1
        BEQ ebs9
        CPY EW
        BEQ ebs9
        LDA EB,Y
        STA (SP1),Y
        INY
        BNE ebs1
ebs9:   LDA #1
        STA CHG
        RTS
; blankeb: C set: only spaces (and -) in EB
blankeb: LDX EW
bke1:   LDA EB-1,X
        CMP #32
        BEQ bke2
        CMP #'-'
        BNE bke8
bke2:   DEX
        BNE bke1
        SEC
        RTS
bke8:   CLC
        RTS

; ---------------- BROWSE: the table on the screen ----------------
; row 0 the table and the field, 2 the names, 3-22 the records from BTOP
; on (read from the table as they are drawn), 24 the record and the keys.
; Drawn straight into the screen; the cell RN, BF reversed
BROWS  = 20
BROW0  = 3
BWID   = 37                     ; a column's most
c_brow: JSR needtab
        JSR needend
        LDA NR
        ORA NR+1
        BNE cbr1
        .err "NO RECORDS YET: APPEND"
cbr1:   JSR ateof
        BCC cbr2
        JSR totop
cbr2:   .movw RN,BTOP
        JSR brclamp
        LDA #0
        STA BF
        STA BFF
        LDA #147
        JSR CHROUT
        JSR brvis
        JSR brpage
brloop: JSR brhead
        JSR brstat
brlp1:  LDA #$80
        JSR brcell
        LDA #0
        STA EPRE
        JSR ekey
brkey:  STA BKEY
        LDA #0                  ; (the cell as the others)
        JSR brcell
        LDA BKEY
        LDX #BKN-1
brk1:   CMP brkeys,X
        BEQ brk2
        DEX
        BPL brk1
        JSR isprt               ; a character: typed into the cell
        BCC brlp1
        LDX ETYP
        CPX #'M'
        BEQ brlp1
        LDX #1
        STX EMODE
        LDX #0
        STX EPOS
        JSR picok
        BCC brlp1
        LDA BKEY
        JMP bredit
brk2:   LDA brjl,X
        STA JV
        LDA brjh,X
        STA JV+1
        JMP (JV)
brkeys: .byte 17,$91,$1D,$9D,13,$14,3,$5F,$13,$86,$87,$89,$8A,$8B,$8C
BKN    = 15
brjl:   .byte <brdn,<brup,<brrt,<brlt,<brret,<brdel,<brquit,<brquit,<brtop
        .byte <brpgup,<brpgdn,<brtop,<brpgup,<brpgdn,<brbot
brjh:   .byte >brdn,>brup,>brrt,>brlt,>brret,>brdel,>brquit,>brquit,>brtop
        .byte >brpgup,>brpgdn,>brtop,>brpgup,>brpgdn,>brbot
brquit: LDA #147
        JSR CHROUT
        JSR stopup
        JMP shorec
brdn:   LDA RN
        CMP NR
        BNE brd1
        LDA RN+1
        CMP NR+1
        BEQ brlpj
brd1:   JSR nextrec
        JSR brrow
        CMP #BROWS
        BCC brlpj
        .incw BTOP
        LDA #BROW0              ; the rows one up, the new one last
        STA B2
brd2:   LDX B2
        TXA
        CLC
        ADC #1
        JSR brcopy
        INC B2
        LDA B2
        CMP #BROW0+BROWS-1
        BNE brd2
        LDA #BROWS-1
        BNE brnew
brup:   LDA RN
        CMP #1
        BNE bru1
        LDA RN+1
        BEQ brlpj
bru1:   LDA RN
        BNE bru2
        DEC RN+1
bru2:   DEC RN
        JSR setrec
        LDA RN
        CMP BTOP
        LDA RN+1
        SBC BTOP+1
        BCS brlpj
        .movw RN,BTOP
        LDA #BROW0+BROWS-1      ; the rows one down
        STA B2
bru3:   LDX B2
        DEC B2
        LDA B2
        JSR brcopy
        LDA B2
        CMP #BROW0
        BNE bru3
        LDA #0
brnew:  STA BROWI
        JSR brline
brlpj:  JMP brloop
brrt:   LDX BF
        INX
        CPX NF
        BCS brlpj
        BCC brsid
brlt:   LDX BF
        BEQ brlpj
        DEX
brsid:  STX BF
        LDA BFF
        PHA
        JSR brvis
        PLA
        CMP BFF
        BEQ brlpj
        BNE brdraw
brtop:  .movi 1,BTOP
        JSR totop
brdraw: JSR brpage
        JMP brloop
brbot:  .movw NR,RN
        .movw NR,BTOP
        JMP brmov
brpgdn: CLC                     ; RN and BTOP on by a page
        LDA BTOP
        ADC #BROWS
        STA BTOP
        BCC brg0
        INC BTOP+1
        CLC
brg0:   LDA RN
        ADC #BROWS
        STA RN
        BCC brg1
        INC RN+1
brg1:   JSR ateof
        BCC brmov
        .movw NR,RN
brmov:  JSR brclamp
        JSR setrec
        JMP brdraw
brs9:   RTS
brpgup: SEC
        LDA BTOP
        SBC #BROWS
        TAX
        LDA BTOP+1
        SBC #0
        JSR br1st
        STX BTOP
        STA BTOP+1
        SEC
        LDA RN
        SBC #BROWS
        TAX
        LDA RN+1
        SBC #0
        JSR br1st
        STX RN
        STA RN+1
        JMP brmov
; br1st: X/A below 1 (C clear, or 0): 1
br1st:  BCC brf1
        BNE brs9
        CPX #0
        BNE brs9
brf1:   LDX #1
        LDA #0
        RTS
; the mark * on, off
brdel:  LDY #0
        LDA (REC),Y
        CMP #'*'
        BNE brl1
        LDA #32
        .byte $2C
brl1:   LDA #'*'
        STA (REC),Y
        LDA #1
        STA CHG
        JSR brrow
        STA BROWI
        JSR brline
        JMP brloop
brret:  LDA ETYP
        CMP #'M'
        BEQ brlpj
        LDA #0
; bredit: the cell typed in place, EPRE = A its first key; a key that also
; moves then does so
bredit: STA EPRE
        LDA #1
        STA EMODE
        LDA #<m_type
        LDX #>m_type
        JSR brsta1
        JSR brplac
        JSR ebload
        JSR edcore
        CMP #13
        BEQ brlpj
        CMP #3
        BNE bre1
        JSR stopup
        JMP brloop
bre1:   JMP brkey
; brcell: the cell, reversed for A = $80
brcell: PHA
        JSR brplac
        JSR ebload
        PLA
        STA EREV
brshow: LDA #255
        STA EPOS
        LDA #0
        STA EOFS
        JMP ebdraw
brplac: JSR brrow
        STA BROWI
        LDX BF
; brcol: the editor's place: row BROWI, field X (FP0 it)
brcol:  STX FJ
        LDA BCX,X
        STA ECOL
        LDA BCT,X
        STA EWID
        LDA BROWI
        CLC
        ADC #BROW0
        STA EROW
        JMP setfj
brrow:  SEC                     ; the record's row
        LDA RN
        SBC BTOP
        RTS
; brclamp: BTOP so that the last row is not past the last record
brclamp: SEC
        LDA NR
        SBC #BROWS-1
        TAX
        LDA NR+1
        SBC #0
        JSR br1st
        CMP BTOP+1
        BCC brm1
        BNE brm9
        CPX BTOP
        BCS brm9
brm1:   STX BTOP
        STA BTOP+1
brm9:   RTS
; brvis: BFF so that field BF is on the screen; the columns set
brvis:  LDA BF
        CMP BFF
        BCS brv1
        STA BFF
brv1:   JSR brcols
        LDA BF
        CMP BFL
        BCC brm9
        INC BFF
        BNE brv1
; brcols: the fields from BFF on that fit in columns 2-38: BCX, BCT, BFL
brcols: LDX BFF
        STX FJ
        LDA #2
        STA LCOL
brc1:   JSR setfj
        JSR colw                ; B3: its width, or its name's
        LDY #0
brc2:   LDA (FP0),Y
        BEQ brc3
        INY
        CPY #10
        BNE brc2
brc3:   CPY B3
        BCC brc4
        STY B3
brc4:   LDA B3
        CMP #WID2+1
        BCC brc5
        LDA #WID2
brc5:   LDX FJ
        STA BCT,X
        CLC
        ADC LCOL
        CMP #WID
        BCS brc6
        TAY
        LDA LCOL
        STA BCX,X
        INY
        STY LCOL
        INX
        STX FJ
        CPX NF
        BCC brc1
brc6:   LDX FJ
        STX BFL
        RTS
; brpage: the names and all the rows
brpage: LDA #BROW0-1
        JSR brblnk
        LDA BFF                 ; < and >: more fields that way
        BEQ brp1
        LDA #'<'
        .stp
brp1:   LDA BFL
        CMP NF
        BCS brp2
        LDY #WID1
        LDA #'>'
        .stp
brp2:   LDX BFF
brp3:   STX FJ
        JSR setfj
        LDA #0
        STA B3
        LDX FJ
        CLC
        LDA BCX,X
        ADC PTR
        STA W0
        LDA PTR+1
        ADC #0
        STA W0+1
        LDY #0
brp4:   LDA B3
        BNE brp5
        LDA (FP0),Y
        STA B3
        CPY #10
        BCC brp4a
        LDA #0
        STA B3
brp4a:  LDA B3
        BNE brp6
        INC B3
brp5:   LDA #32
        BNE brp7
brp6:   LDX #0
        STX B3
        JSR a2p
        JSR p2scr
brp7:   ORA #$80
        STA (W0),Y
        INY
        TYA
        LDX FJ
        CMP BCT,X
        BNE brp4
        INX
        CPX BFL
        BNE brp3
        LDA RN
        PHA
        LDA RN+1
        PHA
        .movw BTOP,RN
        JSR setrec
        LDA #0
        STA BROWI
brp8:   JSR brline
        JSR nextrec
        INC BROWI
        LDA BROWI
        CMP #BROWS
        BNE brp8
        PLA
        STA RN+1
        PLA
        STA RN
        JMP setrec
; brline: record RN (REC) on row BROWI: the mark, the fields; past the last
; one an empty row
brline: LDA BROWI
        CLC
        ADC #BROW0
        JSR brblnk
        JSR ateof
        BCS brn9
        LDY #0
        LDA (REC),Y
        .stp
        LDX BFF
brn1:   JSR brcol
        JSR ebload
        LDA #0
        STA EREV
        JSR brshow
        LDX FJ
        INX
        CPX BFL
        BNE brn1
brn9:   RTS
; brblnk: row A emptied, PTR it, Y = 0
brblnk: LDY #0
        JSR rt_scrad
        LDY #WID1
        LDA #32
brb1:   .stp
        DEY
        BPL brb1
        INY
        RTS
; brcopy: row A over row X
brcopy: STX B3
        LDY #0
        JSR rt_scrad
        .movw PTR,W0
        LDA B3
        JSR rt_scrad
        LDY #WID1
.ifdef C128
        BIT qu_80
        BMI bry8
.endif
bry1:   LDA (W0),Y
        STA (PTR),Y
        DEY
        BPL bry1
        RTS
.ifdef C128
bry8:   LDA PTR                 ; (80 columns: a byte at a time)
        PHA
        LDA PTR+1
        PHA
        .movw W0,PTR
        JSR xld
        STA B3
        PLA
        STA PTR+1
        PLA
        STA PTR
        LDA B3
        JSR xst
        DEY
        BPL bry8
        RTS
; xst: A at PTR,Y on the screen, 40 columns or 80; xld: A from there. X, Y
; and xst's A kept
xst:    BIT qu_80
        BMI xst8
        STA (PTR),Y
        RTS
xst8:   STX XSX
        PHA
        JSR xat
        PLA
        PHA
        LDX #31
        JSR vdc_set
        PLA
        LDX XSX
        RTS
xld:    BIT qu_80
        BMI xld8
        LDA (PTR),Y
        RTS
xld8:   STX XSX
        JSR xat
        LDX #31
        JSR vdc_get
        LDX XSX
        RTS
xat:    TYA
        CLC
        ADC PTR
        PHA
        LDA PTR+1
        ADC #0
        LDX #18
        JSR vdc_set
        PLA
        INX
        JMP vdc_set
.endif
; brhead: the title: the table, the field, its type and width
brhead: LDA #0
        LDX #$80
        JSR mbeg
        LDX #0
brh0:   STX B0                  ; (its name is in PETSCII)
        LDA TNAME,X
        JSR p2a
        JSR mput
        LDX B0
        INX
        CPX TNLEN
        BNE brh0
        JSR mspc
        JSR mspc
        LDX BF
        STX FJ
        JSR setfj
        LDA FP0                 ; (10 letters and a 0 at most)
        LDX FP0+1
        JSR mputs
        JSR mspc
        LDY #FE_TYP
        LDA (FP0),Y
        JSR mput
        LDY #FE_W
        JSR brnum
        LDY #FE_D
        LDA (FP0),Y
        BEQ brh3
        JSR brnum
brh3:   LDA #WID
        JMP mfill
brnum:  LDA (FP0),Y
        PHA
        JSR mspc
        PLA
        LDX #0
        JMP mnum
; brstat: the status line: the record, the keys; brsta1: the text A/X there
brstat: LDA #<m_keys
        LDX #>m_keys
brsta1: PHA
        TXA
        PHA
        LDA #24                 ; " n OF m", up to column 15
        LDX #0
        JSR mbeg
        LDA RN
        LDX RN+1
        JSR mnum
        LDA #<m_of
        LDX #>m_of
        JSR mputs
        LDA NR
        LDX NR+1
        JSR mnum
        LDA #15
        JSR mfill
        PLA
        TAX
        PLA
        JSR mputs
        LDA #WID
        JMP mfill
m_of:   .byte " OF ",0
m_keys: .byte "RETURN EDIT  DEL *  STOP",0
m_type: .byte "RETURN KEEPS  STOP UNDOES",0

; ---------------- variables' statements ----------------
c_store: JSR cutto
        LDA TOP1+1
        BNE csr1
        JMP synerr
csr1:   JSR xprend
        JSR setmany
        RTS
setmany: JSR push               ; VA into each name of TO
stm1:   LDX #VA
        JSR popx
        JSR push
        JSR tovar
        LDA TOP1+1
        BNE stm1
        JMP drop
c_rel:  LDA #<kall
        LDX #>kall
        JSR iskw
        BCC crl1
        .movi VARS,VEND
        RTS
crl1:   JSR getname
        BCC crl8
        JSR delvar
        JSR comma
        BCS crl1
        JMP needend
crl8:   JMP synerr
; ask: the prompt before TO, printed
ask:    JSR cutto
        JSR skipsp
        BEQ ask9
        JSR xprend
        JSR outval
ask9:   RTS
; ACCEPT "text" TO name: a text; INPUT: an expression
c_acc:  JSR ask
        JSR rdask
        LDA SL1
        JSR talloc
        JSR tput1
        JSR getto
        JMP setmany
c_input: JSR ask
cip1:   JSR rdask
        LDA SL1
        BEQ cip1
        LDA #0
        STA TBUF,X
        .movi TBUF,TP
        JSR xprend
        JSR getto
        JMP setmany
; rdask: a line typed at the prompt -> TBUF, SP1/SL1; X its length (LINE,
; where TO's names are, stays)
rdask:  LDA TOP1+1
        BEQ crl8
        LDA #0
        STA NMIRUN
        LDX #0
rda1:   STX B0
        JSR CHRIN
        LDX B0
        CMP #13
        BEQ rda2
        CPX #160
        BCS rda1
        JSR p2a
        STA TBUF,X
        INX
        BNE rda1
rda2:   STX SL1
        LDA #$80
        STA NMIRUN
        LDA #13
        JSR CHROUT
        .movi TBUF,SP1
        LDX SL1
        CLC                     ; (the temporary room after it)
        TXA
        ADC #<TBUF+1
        STA TSP
        LDA #>TBUF+1
        ADC #0
        STA TSP+1
getto:  RTS
c_wait: JSR cutto
        JSR skipsp
        BNE cwt0
        .prs "PRESS ANY KEY"
        JMP cwt1
cwt0:   JSR xprend
        JSR outval
cwt1:   JSR GETIN
        CMP #0
        BEQ cwt1
        CMP #3
        BNE cwt2
        .err "BREAK"
cwt2:   PHA
        LDA #13
        JSR CHROUT
        PLA
        LDX TOP1+1
        BEQ getto
        CMP #13
        BNE cwt3
        LDA #0
        JSR talloc
        JMP setmany
cwt3:   JSR p2a
        PHA
        LDA #1
        JSR talloc
        PLA
        LDY #0
        STA (Z2),Y
        JMP setmany
; ---------------- @ SAY GET, READ ----------------
; a GET waiting for READ (GETS, 16 bytes; the one at hand in GE)
G_R    = 0                      ; the row, the column
G_C    = 1
G_K    = 2                      ; bit 0: a field; bit 7: a RANGE
G_P    = 3                      ; the PICTURE in GPIC, its length
G_L    = 4
G_O    = 5                      ; the RANGE there: two numbers of 7 bytes
G_N    = 6                      ; the variable's name (10), or the field (2)
GMAX   = 24
GPICN  = 192
; @ row,column [SAY value [PICTURE p]] [GET name [PICTURE p] [RANGE a,b]]
c_at:   JSR inctp
        JSR expr
        JSR int16
        CPX #0
        BNE cat8
        CMP #25
        BCS cat8
        STA ATR
        LDA #','
        JSR needch
        JSR expr
        JSR int16
        CPX #0
        BNE cat8
        CMP #WID
        BCS cat8
        STA ATC
        LDA #<ksay
        LDX #>ksay
        JSR iskw
        BCS cat2
        JSR atrc
        JMP cat4
cat8:   .err "OFF THE SCREEN"
atrc:   LDA ATR
        LDY ATC
        JMP at
cat2:   JSR expr
        JSR push
        JSR getpic
        LDX #VA
        JSR popx
        JSR atrc
        LDA EPL
        BNE cat2a
        JSR outval
        JMP cat3
cat2a:  JSR va2eb
        LDX #0
cat2b:  CPX EW
        BEQ cat3
        STX B0
        LDA EB,X
        JSR putc
        LDX B0
        INX
        BNE cat2b
cat3:   SEC                     ; a GET: a space after it
        JSR PLOT
        STX ATR
        TYA
        CMP #WID
        BCC cat3a
        SBC #WID
cat3a:  CLC
        ADC #1
        STA ATC
cat4:   LDA #<kget
        LDX #>kget
        JSR iskw
        BCS cat5
        JMP needend
cat5:   LDA ATC
        CMP #WID
        BCS cat8
        STA GE+G_C
        LDA ATR
        STA GE+G_R
        LDA NGET
        CMP #GMAX
        BCS gtmany
        JSR getname
        BCS cat6
        JMP synerr
gtmany: .err "TOO MANY GETS"
cat6:   JSR skipsp
        JSR mname
        BCS cat7
        JSR findfld
        BCC cat7
        LDA FP0
        STA GE+G_N
        LDA FP0+1
        STA GE+G_N+1
        LDA #1
        BNE cat7b
cat7:   LDX #9
cat7a:  LDA NAME,X
        STA GE+G_N,X
        DEX
        BPL cat7a
        LDA #0
cat7b:  STA GE+G_K
        JSR getpic
        LDA EPO
        STA GE+G_P
        LDA EPL
        STA GE+G_L
        CLC
        ADC GPN
        STA GPN
        LDA #<krange
        LDX #>krange
        JSR iskw
        BCC cat9
        LDA GE+G_K
        ORA #$80
        STA GE+G_K
        LDA GPN
        STA GE+G_O
        JSR rgput
        LDA #','
        JSR needch
        JSR rgput
cat9:   JSR needend
        JSR gload               ; shown at once
        LDA #255
        STA EPOS
        LDA #0
        STA EOFS
        LDA #$80
        STA EREV
        JSR ebdraw
        LDA NGET                ; and kept
        JSR gtat
        LDY #0
cat9a:  LDA GE,Y
        STA (W0),Y
        INY
        CPY #16
        BNE cat9a
        INC NGET
        RTS
; rgput: a number of the RANGE at TP, kept
rgput:  JSR expr
        JSR neednum
        LDA #7
        JSR gproom
        LDX #0
rgp1:   LDA VA+1,X
        STA GPIC,Y
        INY
        INX
        CPX #7
        BNE rgp1
        STY GPN
        RTS
; gproom: room for A more bytes in GPIC? Y = GPN
gproom: LDY GPN
        CLC
        ADC GPN
        BCS gtmany
        CMP #GPICN+1
        BCS gtmany
        RTS
; gtat: W0 = GET A's place
gtat:   LDY #0
        STY W0+1
        ASL
        ASL
        ASL
        ASL                     ; (24 at most: one bit over)
        ROL W0+1
        CLC
        ADC #<GETS
        STA W0
        LDA W0+1
        ADC #>GETS
        STA W0+1
        RTS
; getpic: PICTURE text at TP -> GPIC from GPN on: EPO, EPL (0: none)
getpic: LDA #0
        STA EPL
        LDA GPN
        STA EPO
        LDA #<kpict
        LDX #>kpict
        JSR iskw
        BCC gtp9
        JSR expr
        LDA VA
        CMP #'C'
        BEQ gtp1
        JMP typerr
gtp1:   JSR agt1                ; SP1, SL1
        JSR gproom
        STA B0
        LDX SL1
        STX EPL
        STY B0
        LDY #0
gtp2:   CPY SL1
        BEQ gtp9
        LDA (SP1),Y
        LDX B0
        STA GPIC,X
        INC B0
        INY
        BNE gtp2
gtp9:   RTS
; picnum: a number's PICTURE: FW its width, FD the 9s after its point
picnum: LDA EPL
        STA FW
        LDA #0
        STA FD
        LDX EPO
        LDY EPL
pnm1:   DEY
        BMI gtp9
        LDA GPIC,X
        INX
        CMP #'.'
        BNE pnm1
        STY FD
        RTS
; va2eb: VA as text -> EB, EW, ETYP, by the PICTURE EPO/EPL
va2eb:  LDA VA
        STA ETYP
        CMP #'N'
        BEQ v2n
        CMP #'L'
        BEQ v2l
        JSR agt1
        LDA ETYP
        CMP #'D'
        BNE v2c
        LDA #10
        STA EW
        JMP ebl3
v2l:    LDX #'T'
        LDA VA+1
        BNE v2l1
        LDX #'F'
v2l1:   STX EB
        LDA #1
        STA EW
        RTS
v2n:    LDA EPL
        BEQ v2n5
        JSR picnum
v2n1:   LDA FW                  ; in FW columns, FD decimals
        STA EW
        JSR fmtw
        LDX EW
        BCC v2n3
v2n2:   LDA #'*'                ; (no room: stars)
        STA EB-1,X
        DEX
        BNE v2n2
        RTS
v2n3:   LDA NBUF-1,X
        STA EB-1,X
        DEX
        BNE v2n3
        RTS
v2n5:   JSR fmtn                ; no PICTURE: as ? shows it, 10 columns or
        LDX #10                 ;  more to type in
        CPX NLEN
        BCS v2n6
        LDX NLEN
v2n6:   STX EW
        LDY #0
v2n7:   LDA #32
        CPY NLEN
        BCS v2n8
        LDA NBUF,Y
v2n8:   STA EB,Y
        INY
        CPY EW
        BNE v2n7
        RTS
v2c:    LDA SL1                 ; a text: as wide as the PICTURE, or itself
        LDX EPL
        BEQ v2c1
        LDX EPO
        LDY GPIC,X
        CPY #'@'
        BEQ v2c1
        LDA EPL
v2c1:   STA EW
        CMP #0
        BNE v2c2
        .err "EMPTY: USE SPACE(20)"
v2c2:   LDX #0
v2c3:   JSR picpl
        BCS v2c4
        BCC v2c6                ; (the PICTURE's own sign)
v2c4:   STA B0
        TXA
        TAY
        LDA #32
        CPY SL1
        BCS v2c6
        LDA (SP1),Y
        LDY B0
        CPY #'!'
        BNE v2c6
        JSR upc
v2c6:   STA EB,X
        INX
        CPX EW
        BNE v2c3
        RTS
; gload: the GET in GE -> EB and the editor's place
gload:  LDA GE+G_R
        STA EROW
        LDA GE+G_C
        STA ECOL
        SEC
        LDA #WID
        SBC ECOL
        STA EWID
        LDA GE+G_P
        STA EPO
        LDA GE+G_L
        STA EPL
        LDA GE+G_K
        LSR
        BCS gld2
        JSR gename
        JSR findvar
        BCS gld1
        JMP enx3
gld1:   JSR varval
        JMP va2eb
gld2:   LDA GE+G_N
        STA FP0
        LDA GE+G_N+1
        STA FP0+1
        JSR ateof
        BCC gld2a
        JMP cgo8
gld2a:  LDY #FE_TYP
        LDA (FP0),Y
        CMP #'N'
        BNE gld5
        LDY #FE_W               ; a number: the PICTURE's columns, or its own
        LDA (FP0),Y
        STA FW
        INY
        LDA (FP0),Y
        STA FD
        LDA EPL
        BEQ gld3
        JSR picnum
gld3:   JSR fldtxt
        LDY SL1
gld3a:  DEY
        BMI gld4                ; (nothing in it: nothing shown)
        LDA (SP1),Y
        CMP #32
        BEQ gld3a
        JSR fldval
        LDA #'N'
        STA ETYP
        JMP v2n1
gld4:   LDA #'N'
        STA ETYP
        LDX FW
        STX EW
        LDA #32
gld4a:  STA EB-1,X
        DEX
        BNE gld4a
        RTS
gld5:   JSR fldval
        JSR va2eb
        LDA ETYP
        CMP #'C'
        BNE gld9
        LDY #FE_W               ; (no more than the field has)
        LDA (FP0),Y
        CMP EW
        BCS gld9
        STA EW
gld9:   RTS
; READ: the GETs filled in. RETURN, CRSR down: the next one (RETURN on the
; last: done), CRSR up the one before, F3 the first, F5 done; RUN/STOP:
; done, the one being typed as it was
c_read: JSR needend
        LDA NGET
        BEQ gld9
        LDA #0
        STA GI
crd1:   LDA GI
        JSR gget
        LDA #2
        STA EMODE
        LDA #0
        STA EPRE
        JSR gload
        JSR edcore
        CMP #3
        BEQ crdq
        CMP #$87
        BEQ crdq
        CMP #$86
        BEQ crd3
        CMP #$91
        BEQ crd4
        LDX GI
        INX
        CPX NGET
        BNE crd2
        CMP #13
        BEQ crdq
        BNE crd1
crd2:   STX GI
        BNE crd1
crd3:   LDA #0
        STA GI
        BEQ crd1
crd4:   LDA GI
        BEQ crd1
        DEC GI
        JMP crd1
crdq:   LDA #0                  ; all as plain text; the cursor below them
        STA GI
        STA ATR
crd5:   LDA GI
        JSR gget
        JSR gload
        LDA #0
        STA EREV
        STA EOFS
        LDA #255
        STA EPOS
        JSR ebdraw
        LDA EROW
        CMP ATR
        BCC crd6
        STA ATR
crd6:   INC GI
        LDA GI
        CMP NGET
        BNE crd5
        LDA ATR
        CMP #24
        BCS crd7
        ADC #1
crd7:   LDY #0
        JSR at
        JSR stopup
        JMP dropget
gget:   JSR gtat                ; GET A -> GE
        LDY #15
ggt1:   LDA (W0),Y
        STA GE,Y
        DEY
        BPL ggt1
        RTS
c_clear: LDA #<kgets            ; CLEAR GETS: only those
        LDX #>kgets
        JSR iskw
        PHP
        JSR needend
        JSR dropget
        PLP
        BCS ccl9
        LDA #147
        JMP CHROUT
ccl9:   RTS
; SET DATE TO, TALK ON/OFF, COLOR TO ink,paper, DEFAULT TO drive
c_set:  JSR getname
        BCC cst8
        LDA #<settab
        LDX #>settab
        JSR lookup
        BCC cst7
        LDY #0
        LDA (Z0),Y
        STA JV
        INY
        LDA (Z0),Y
        STA JV+1
        JMP (JV)
cst7:   JMP c_nyi
cst8:   JMP synerr
settab: .byte "DATE",0
        .word sdate
        .byte 0
        .byte "TALK",0
        .word stalk
        .byte 0
        .byte "COLOR",0
        .word scolr
        .byte 0
        .byte "DEFAULT",0
        .word sdflt
        .byte 0
        .byte 0
isto:   LDA #<kto
        LDX #>kto
        JMP needkw
sdate:  JSR isto
        JSR xprend
        LDA VA
        CMP #'D'
        BEQ sdt2
        CMP #'C'
        BNE sdt8
        LDA VA+1
        STA SL1
        .movw VA+2,SP1
        JSR ctod
        BCS sdt8
sdt2:   LDY #7
sdt3:   LDA (VA+2),Y
        STA TODAY,Y
        DEY
        BPL sdt3
        RTS
sdt8:   .err "A DATE IS YYYY-MM-DD"
stalk:  LDA #<kon
        LDX #>kon
        JSR iskw
        LDA #0
        ROL
        STA TALKF
        BNE stk9
        LDA #<koff
        LDX #>koff
        JMP needkw
stk9:   RTS
scolr:  JSR isto
        JSR expr
        JSR int16
        AND #15
.ifdef C128
        JSR ink_set
.else
        STA COLOR
.endif
        JSR comma
        BCC stk9
        JSR xprend
        JSR int16
        STA PF_BG
        STA PF_BORDER
.ifdef C128
        BIT qu_80               ; the VDC's paper
        BPL scl9
        AND #15
        TAX
        LDA vdctab,X
        LDX #26
        JMP vdc_set
scl9:
.endif
        RTS
sdflt:  JSR isto
c_drive: JSR xprend
        JSR int16
        CPX #0
        BNE cdr8
        CMP #8
        BCC cdr8
        CMP #31
        BCS cdr8
        STA DEV
        RTS
cdr8:   .err "DRIVES ARE 8 TO 30"

; ---------------- programs ----------------
; fetch: the next line -> LINE (a ; at its end: the next one joined);
; C set: the program's end
fetch:  .movw PC,CURL
        LDX #0
        LDY #0
        LDA (PC),Y
        BNE fet1
        SEC
        RTS
fet1:   LDY #0
        LDA (PC),Y
        BEQ fet3
        .incw PC
        CMP #13
        BEQ fet3
        CPX #240
        BCS fetlng
        STA LINE,X
        INX
        BNE fet1
fet3:   STX B0
fet4:   CPX #0
        BEQ fet9
        LDA LINE-1,X
        CMP #32
        BNE fet5
        DEX
        JMP fet4
fet5:   CMP #$3B
        BNE fet9
        LDA (PC),Y
        BEQ fet9
        DEX
        JMP fet1
fet9:   LDA #0
        STA LINE,X
        CLC
        RTS
fetlng: .err "LINE TOO LONG"
; DO name, DO WHILE, DO CASE
c_do:   LDA #<kwhile
        LDX #>kwhile
        JSR iskw
        JCS dowhile
        LDA #<kcase
        LDX #>kcase
        JSR iskw
        JCS docase
        LDA PDEP
        BEQ cdo3
        LDA TP                  ; a PROCEDURE of this program?
        PHA
        LDA TP+1
        PHA
        JSR getname
        BCC cdo2
        JSR skipsp
        BNE cdo2
        JSR findproc
        BCC cdo2
        PLA
        PLA
        JSR pframe
        .movw W0,PC
        RTS
cdo2:   PLA
        STA TP+1
        PLA
        STA TP
cdo3:   JSR fname
        JSR needend
dofile: LDA #<xprg
        LDX #>xprg
        JSR addx
        JSR rdopen
        JSR room                ; read at W1, then up under PTOP
        LDA W0
        STA RBN
        LDA W0+1
        STA RBN+1
        JSR rdw1
        STX W2
        STY W2+1
        LDA W2
        CMP W0
        LDA W2+1
        SBC W0+1
        BCC dof2
        .err "NO ROOM FOR THE PROGRAM"
dof2:   JSR rdclose
        JSR pframe
        CLC                     ; the end's 0
        LDA W1
        ADC W2
        STA MS
        LDA W1+1
        ADC W2+1
        STA MS+1
        .movw PTOP,MD
        LDA #0
        BEQ dof4
dof3:   LDA W2
        ORA W2+1
        BEQ dof5
        LDA W2
        BNE dof3a
        DEC W2+1
dof3a:  DEC W2
        LDA MS
        BNE dof3b
        DEC MS+1
dof3b:  DEC MS
        LDY #0
        LDA (MS),Y
        CMP #10                 ; (a PC's line ends)
        BEQ dof3
        JSR p2a
dof4:   PHA
        LDA MD
        BNE dof4a
        DEC MD+1
dof4a:  DEC MD
        LDY #0
        PLA
        STA (MD),Y
        JMP dof3
dof5:   .movw MD,PTOP
        STA PBAS+1
        LDA MD
        STA PBAS
        .movw MD,PC
        RTS
; pframe: where the program goes on, kept
pframe: LDX PDEP
        CPX #8
        BCC pfr1
        .err "TOO MANY DOS"
pfr1:   LDA PC
        STA FPCL,X
        LDA PC+1
        STA FPCH,X
        LDA PBAS
        STA FPBL,X
        LDA PBAS+1
        STA FPBH,X
        LDA PTOP
        STA FPTL,X
        LDA PTOP+1
        STA FPTH,X
        LDA LSPB
        STA FLSB,X
        LDA LSP
        STA LSPB
        INC PDEP
        RTS
; RETURN, the end
retn:   DEC PDEP
        LDX PDEP
        LDA FPCL,X
        STA PC
        LDA FPCH,X
        STA PC+1
        LDA FPBL,X
        STA PBAS
        LDA FPBH,X
        STA PBAS+1
        LDA FPTL,X
        STA PTOP
        LDA FPTH,X
        STA PTOP+1
        LDA LSPB
        STA LSP
        LDA FLSB,X
        STA LSPB
        RTS
c_ret:  JMP retn
c_cancel: JMP progoff
; lword: the first word of the line at W0 -> NAME, W0 the next line; the
; second in NAME2 for DO. C set: the text's end
lword:  LDY #0
        LDA (W0),Y
        BNE lwd1
        SEC
        RTS
lwd1:   .movw W0,TP
        STY NAME
        JSR getname
        BCC lwd4
        LDA NAME
        CMP #'D'
        BNE lwd4
        LDA NAME+1
        CMP #'O'
        BNE lwd4
        LDA NAME+2
        BNE lwd4
        JSR getname             ; DO WHILE, DO CASE: their second word
        BCC lwd4
        LDA NAME
        CMP #'W'
        BEQ lwd3
        LDA NAME+2              ; (DO CASE: CAS -> DCA; a program's name: DO)
        CMP #'S'
        BNE lwd3
        LDX #'!'
        STX NAME
lwd3:   LDA NAME
lwd4:   LDY #0                  ; to the next line
        LDA (TP),Y
        BEQ lwd6
        PHA
        JSR inctp
        PLA
        CMP #13
        BNE lwd4
lwd6:   .movw TP,W0
        CLC
        RTS
; skipto: from PC on past the lines, IF ... ENDIF and the like inside whole;
; the next ELSE, CASE, OTHERWISE or END... of this level: A = its kind (its
; line at W1, PC after it)
skipto: .movw PC,W0
        LDA #0
        STA B3
skt1:   .movw W0,W1
        JSR lword
        BCC skt2
        .err "NO END OF IT"
skt2:   LDA NAME
        BEQ skt1
        LDA #<blktab
        LDX #>blktab
        JSR lookup
        BCC skt1
        LDY #0
        LDA (Z0),Y
        CMP #K_IF+1
        BCS skt3
        INC B3
        BNE skt1
skt3:   LDX B3
        CMP #K_ELSE
        BCS skt5
        CPX #0                  ; an END...
        BEQ skt6
        DEC B3
        JMP skt1
skt5:   CPX #0
        BNE skt1
skt6:   PHA
        .movw W0,PC
        PLA
        RTS
K_IF   = 1
K_ENDIF = 2
K_ENDDO = 3
K_ENDC = 4
K_ELSE = 5
K_CASE = 6
K_OTHER = 7
blktab: .byte "IF",0,K_IF,0,0
        .byte "WHILE",0,K_IF,0,0
        .byte "!ASE",0,K_IF,0,0
        .byte "ENDIF",0,K_ENDIF,0,0
        .byte "ENDDO",0,K_ENDDO,0,0
        .byte "ENDCASE",0,K_ENDC,0,0
        .byte "ELSE",0,K_ELSE,0,0
        .byte "CASE",0,K_CASE,0,0
        .byte "OTHERWISE",0,K_OTHER,0,0
        .byte 0
badend: .err "ENDS DO NOT MATCH"
c_if:   JSR cond
        PHA
        JSR needend
        PLA
        BNE cif9
        JSR skipto
        CMP #K_ELSE
        BEQ cif9
        CMP #K_ENDIF
        BNE badend
cif9:   RTS
c_else: JSR skipto              ; (the true part ends here)
        CMP #K_ENDIF
        BNE badend
c_nop:  RTS
; DO WHILE: its line on the loop stack
dowhile: JSR cond
        PHA
        JSR needend
        LDX LSP                 ; on it already (from ENDDO)?
        CPX LSPB
        BEQ x_dow1
        LDA LSTK-2,X
        CMP CURL
        BNE x_dow1
        LDA LSTK-1,X
        CMP CURL+1
        BEQ x_dow2
x_dow1:   CPX #32
        BCC dow1a
        .err "TOO MANY LOOPS"
dow1a:  LDA CURL
        STA LSTK,X
        LDA CURL+1
        STA LSTK+1,X
        INC LSP
        INC LSP
x_dow2:   PLA
        BNE cif9
dowout: DEC LSP                 ; out of it: after its ENDDO
        DEC LSP
        JSR skipto
        CMP #K_ENDDO
        BNE badend
        RTS
c_enddo: LDX LSP
        CPX LSPB
        BEQ badend
        LDA LSTK-2,X
        STA PC
        LDA LSTK-1,X
        STA PC+1
        RTS
c_exit: LDA PDEP                ; at the prompt: as QUIT
        BEQ c_quit
        LDX LSP
        CPX LSPB
        JEQ badend
        LDA LSTK-2,X            ; from the loop's first line, past it
        STA PC
        LDA LSTK-1,X
        STA PC+1
        JSR fetch
        JMP dowout
docase: JSR needend
dca1:   JSR skipto
        CMP #K_CASE
        BNE dca3
        .movw W1,PC             ; CASE: its condition
        JSR fetch
        .movi LINE,TP
        JSR getname
        JSR cond
        PHA
        JSR needend
        PLA
        BEQ dca1
        RTS
dca3:   CMP #K_OTHER
        BEQ dca9
        CMP #K_ENDC
        JNE badend
dca9:   RTS
c_case: JSR skipto              ; (the case done ends here)
        CMP #K_ENDC
        BNE c_case1
        RTS
c_case1: CMP #K_CASE
        BCS c_case
        JMP badend
; findproc: PROCEDURE NAME in the program: C set, W0 the line after it
findproc: JSR savenm
        LDA PBAS
        STA W0
        LDA PBAS+1
        STA W0+1
fpr1:   .movw W0,W1
        JSR lword
        BCS fpr8
        LDX #3
fpr2:   LDA NAME,X
        CMP kproc,X
        BNE fpr1
        DEX
        BPL fpr2
        .movw W1,TP
        JSR getname
        JSR getname
        BCC fpr1
        LDX #9
fpr3:   LDA NAME,X
        CMP NAME2,X
        BNE fpr1
        DEX
        BPL fpr3
        SEC
        RTS
fpr8:   CLC
        RTS
kproc:  .byte "PROC"
c_quit: JSR progoff
        JSR tclose
        JMP shquit

; ---------------- files ----------------
; fname: a file's name at TP (quotes or none) -> FNAME, FNLEN
fname:  JSR skipsp
        LDX #0
        CMP #$22
        BNE fnm1
        JSR inctp
        LDA #$22
        .byte $2C
fnm1:   LDA #32
        STA B0
fnm2:   LDY #0
        LDA (TP),Y
        BEQ fnm5
        CMP B0
        BEQ fnm4
        CPX #16
        BCS fnm3
        JSR upc
        STA FNAME,X
        INX
fnm3:   JSR inctp
        JMP fnm2
fnm4:   JSR inctp
fnm5:   STX FNLEN
        CPX #0
        BNE fnm9
        .err "WHICH FILE"
fnm9:   RTS
xdbf:   .byte ".DBF",0
xprg:   .byte ".XB64",0
; addx: the ending A/X when the name has none
addx:   STA Z1
        STX Z1+1
        LDX FNLEN
adx1:   LDA FNAME-1,X
        CMP #'.'
        BEQ fnm9
        DEX
        BNE adx1
        LDY #$FF
adx3:   INY
        LDA (Z1),Y
        BNE adx3
        TYA                     ; (16 letters in all)
        CLC
        ADC FNLEN
        CMP #17
        BCS fnm9
        LDX FNLEN
        LDY #0
adx2:   LDA (Z1),Y
        BEQ adx4
        STA FNAME,X
        INX
        INY
        BNE adx2
adx4:   STX FNLEN
        RTS
; isprg: C set: FNAME ends .XB64
isprg:  LDX FNLEN
        CPX #6
        BCC ipg8
        LDY #4
ipg1:   LDA FNAME-1,X
        CMP xprg,Y
        BNE ipg8
        DEX
        DEY
        BPL ipg1
        SEC
        RTS
ipg8:   CLC
        RTS
; opname: FNAME, then A/X's text -> OPNBUF, PTR it, FA the drive
opname: STA Z1
        STX Z1+1
        LDX #0
opn1:   CPX FNLEN
        BEQ opn2
        LDA FNAME,X
        STA OPNBUF,X
        INX
        BNE opn1
opn2:   LDY #0
opn3:   LDA (Z1),Y
        STA OPNBUF,X
        BEQ opn4
        INX
        INY
        BNE opn3
opn4:   LDA #<OPNBUF
        STA PTR
        LDA #>OPNBUF
        STA PTR+1
        LDA DEV
        STA FA
        RTS
sf_u:   .byte ",U,R"
sf_0:   .byte 0
sf_w:   .byte ",S,W",0
; tryopen: FNAME for reading, SEQ or USR: A the drive's error (Z: open)
tryopen: LDA #<sf_0
        LDX #>sf_0
        JSR opname
        LDA #2
        JSR rt_fopen
        CMP #64
        BNE tro1
        LDA #<sf_u
        LDX #>sf_u
        JSR opname
        LDA #2
        JSR rt_fopen
tro1:   CMP #0
        RTS
rdopen: JSR tryopen
        BEQ rdo1
        JMP ferr
rdo1:   RTS
; rdw1: RBN bytes to W1 -> X/Y how many came
rdw1:   LDA W1
        STA RBP
        LDA W1+1
        STA RBP+1
        LDA #0
        STA RSTOP
        LDA #2
        JSR rt_fcb
        LDY #FN_READ
        JMP rt_fdo
rdclose: LDA #2
        JSR rt_fclose
        JMP rt_fclall
; rdall: W2 bytes to W1, all of them (C clear: short)
rdall:  LDA W2
        STA RBN
        LDA W2+1
        STA RBN+1
        JSR rdw1
        CPX W2
        BNE rda8
        CPY W2+1
        BNE rda8
        SEC
        RTS
rda8:   CLC
        RTS
c_use:  JSR skipsp
        BNE cus1
c_close: JMP tclose
cus1:   JSR fname
        JSR needend
usefile: LDA #<xdbf
        LDX #>xdbf
        JSR addx
        LDX FNLEN               ; (tclose uses FNAME)
usf1:   LDA FNAME-1,X
        STA NEWNM-1,X
        DEX
        BNE usf1
        LDA FNLEN
        PHA
        JSR tclose
        PLA
        STA FNLEN
        TAX
usf2:   LDA NEWNM-1,X
        STA FNAME-1,X
        DEX
        BNE usf2
        JSR rdopen
        .movi HBUF,W1
        .movi 32,W2
        JSR rdall
        BCC notdbf
        LDA HBUF
        AND #7
        CMP #3
        BNE notdbf
        LDA HBUF+4
        STA NR
        LDA HBUF+5
        STA NR+1
        LDA HBUF+6
        ORA HBUF+7
        BNE ustoo
        LDA HBUF+10
        STA RL
        LDA HBUF+11
        STA RL+1
        SEC                     ; the fields, read where the records go
        LDA HBUF+8
        SBC #32
        STA W2
        LDA HBUF+9
        SBC #0
        STA W2+1
        BCC notdbf
        .movi TAB,W1
        JSR room
        LDA W0
        CMP W2
        LDA W0+1
        SBC W2+1
        BCC notdbf
        JSR rdall
        BCC notdbf
        .movi TAB,Z2
        JSR fldbeg
usf4:   LDY #0
        LDA (Z2),Y
        CMP #13
        BEQ usf7
        JSR fldroom
usf5:   LDA (Z2),Y
        JSR upc
        STA (FP0),Y
        INY
        CPY #11
        BNE usf5
        LDA (Z2),Y              ; the type, the width, the decimals
        STA (FP0),Y
        LDY #16
        LDA (Z2),Y
        LDY #FE_W
        STA (FP0),Y
        LDY #17
        LDA (Z2),Y
        LDY #FE_D
        STA (FP0),Y
        JSR fldend
        CLC
        LDA Z2
        ADC #32
        STA Z2
        BCC usf4
        INC Z2+1
        BNE usf4
notdbf: LDA #0
        STA NF
        .err "NOT A .DBF FILE"
ustoo:  LDA #0
        STA NF
        .err "TABLE TOO BIG"
usf7:   LDA NFN                 ; the widths make a record?
        BEQ notdbf
        LDA FOFF
        CMP RL
        BNE notdbf
        LDA FOFF+1
        CMP RL+1
        BNE notdbf
        .movw NR,W0             ; does it fit, with a blank one?
        .movw RL,W1
        JSR mul16
        LDA W2
        ORA W2+1
        BNE ustoo
        .movw W0,W2
        LDA #0
        STA NF
.ifdef C128
        JSR recroom             ; (a record at TAB)
        BCC ustoo
        JSR troom
.else
        .movi TAB,W1
        JSR room
.endif
        SEC
        LDA W0
        SBC RL
        TAX
        LDA W0+1
        SBC RL+1
        BCC ustoo
        STA W0+1
        CPX W2
        LDA W0+1
        SBC W2+1
        BCC ustoo
        LDA W2
        ORA W2+1
        BEQ usf8
.ifdef C128
        JSR rdfar
.else
        JSR rdall
.endif
        BCC notdbf
usf8:   JSR rdclose
        LDA NFN
        STA NF
        LDA #0
        STA CHG
        STA LOCB
        STA FNDF
        JSR settnm
.ifdef C128
        JMP tabend
; recroom: C set: a record fits at TAB, under the programs
recroom: LDA NF
        PHA
        LDA #0
        STA NF
        JSR room
        PLA
        STA NF
        LDA W0
        CMP RL
        LDA W0+1
        SBC RL+1
        RTS
.endif
; tabend: TEND from NR, the blank record, the first one current
tabend: .movw NR,W0
        .movw RL,W1
        JSR mul16
        CLC
        LDA W0
.ifdef C128
        ADC #<FTAB
        STA TEND
        LDA W0+1
        ADC #>FTAB
        STA TEND+1
        LDA #0
        STA WINV
.else
        ADC #<TAB
        STA TEND
        LDA W0+1
        ADC #>TAB
        STA TEND+1
.endif
        JSR mkblank
        JSR totop
        JSR talk
        BCC tbe9
        JSR tname
        .prs ": "
        JSR outnr
        LDA #13
        JSR CHROUT
tbe9:   RTS
settnm: LDX FNLEN
        STX TNLEN
stt1:   LDA FNAME-1,X
        STA TNAME-1,X
        DEX
        BNE stt1
        LDA DEV
        STA TDEV
        RTS
; the field table filled: fldbeg, then fldroom (the next entry FP0),
; fldend (its place, FOFF after it)
fldbeg: .movi FLD,FP0
        LDA #0
        STA NFN
        STA NF
        STA FOFF+1
        LDA #1
        STA FOFF
        RTS
fldroom: LDA NFN
        CMP #NFLD
        BCC flr9
        .err "32 FIELDS AT MOST"
flr9:   LDY #0
        RTS
fldend: LDY #FE_O
        LDA FOFF
        STA (FP0),Y
        INY
        LDA FOFF+1
        STA (FP0),Y
        LDY #FE_W
        CLC
        LDA FOFF
        ADC (FP0),Y
        STA FOFF
        BCC fle1
        INC FOFF+1
fle1:   INC NFN
        JMP nextfld
; tclose: the table written when changed, then none
tclose: JSR dropget
        LDA NF
        BEQ tcl9
        LDA CHG
        BEQ tcl1
        JSR twrite
tcl1:   LDA #0
        STA NF
        STA CHG
        STA LOCB
        .nil NR
        .nil RN
tcl9:   RTS
; twrite: the table into DBFTMP, then the old file scratched, DBFTMP named
; as it was (a disk full, an error: the old file is there)
twrite:
.ifdef C128
        JSR rcput
.endif
        LDA DEV
        PHA
        LDA TDEV
        STA DEV
        LDX #5
twr1:   LDA tmpnam,X
        STA FNAME,X
        DEX
        BPL twr1
        LDA #6
        STA FNLEN
        LDA #<cmdst             ; S0:DBFTMP
        LDX #>cmdst
        JSR doscmd
        LDA #<sf_w
        LDX #>sf_w
        JSR opname
        LDA #2
        JSR rt_fopen
        CMP #0
        BEQ twr2
        JMP twrerr
twr2:   LDX #31
        LDA #0
twr3:   STA HBUF,X
        DEX
        BPL twr3
        LDA #3
        STA HBUF
        JSR today3
        LDA NR
        STA HBUF+4
        LDA NR+1
        STA HBUF+5
        LDA NF                  ; the header's length: 32 a field + 33
        LDX #0
        STX HBUF+9
        LDX #5
twr4:   ASL
        ROL HBUF+9
        DEX
        BNE twr4
        CLC
        ADC #33
        STA HBUF+8
        BCC twr5
        INC HBUF+9
twr5:   LDA RL
        STA HBUF+10
        LDA RL+1
        STA HBUF+11
        JSR wrhbuf
        JSR fields
twr6:   LDX #31
        LDA #0
twr7:   STA HBUF,X
        DEX
        BPL twr7
        LDY #11
twr8:   LDA (FP0),Y
        STA HBUF,Y
        DEY
        BPL twr8
        LDY #FE_W
        LDA (FP0),Y
        STA HBUF+16
        INY
        LDA (FP0),Y
        STA HBUF+17
        JSR wrhbuf
        JSR nextfld
        DEC FCNT
        BNE twr6
        LDA #13
        JSR wrbyte
        SEC
        LDA TEND
.ifdef C128
        SBC #<FTAB
        STA RBN
        LDA TEND+1
        SBC #>FTAB
        STA RBN+1
        JSR wrfar
.else
        SBC #<TAB
        STA RBN
        LDA TEND+1
        SBC #>TAB
        STA RBN+1
        ORA RBN
        BEQ twr9
        LDA #<TAB
        LDX #>TAB
        JSR wrbuf
.endif
twr9:   LDA #$1A
        JSR wrbyte
        LDA #2
        JSR rt_fclose
        JSR rt_dst
        CMP #20
        BCS twrerr
        LDX TNLEN               ; the old one off, DBFTMP renamed
twr10:  LDA TNAME-1,X
        STA FNAME-1,X
        DEX
        BNE twr10
        LDA TNLEN
        STA FNLEN
        LDA #<cmdst
        LDX #>cmdst
        JSR doscmd
        CMP #20
        BCS twrerr
        LDA #<cmdrn
        LDX #>cmdrn
        JSR doscmd
        CMP #20
        BCS twrerr
        JSR rt_fclall
        LDA #0
        STA CHG
        PLA
        STA DEV
        RTS
twrerr: TSX
        LDA STACK+1,X           ; (the drive as it was)
        STA DEV
        LDA DOSMSG
        BNE twe1
        LDA #255
        .byte $2C
twe1:   LDA #0
        JMP ferr
tmpnam: .byte "DBFTMP"
cmdst:  .byte "S0:",0
cmdrn:  .byte "R0:",0
; doscmd: the command A/X, then FNAME (R0: and "=DBFTMP") -> A the answer
doscmd: STA Z1
        STX Z1+1
        LDY #0
dsm1:   LDA (Z1),Y
        BEQ dsm2
        STA OPNBUF,Y
        INY
        BNE dsm1
dsm2:   LDX #0
dsm3:   LDA FNAME,X
        STA OPNBUF,Y
        INY
        INX
        CPX FNLEN
        BNE dsm3
        LDA OPNBUF
        CMP #'R'
        BNE dsm5
        LDA #'='
        STA OPNBUF,Y
        INY
        LDX #0
dsm4:   LDA tmpnam,X
        STA OPNBUF,Y
        INY
        INX
        CPX #6
        BNE dsm4
dsm5:   LDA #0
        STA OPNBUF,Y
        JSR opn4
        JMP rt_dos
wrbyte: STA HBUF
        .movi 1,RBN
        JMP wrh1
wrhbuf: LDA #32
        STA RBN
        LDA #0
        STA RBN+1
wrh1:   LDA #<HBUF
        LDX #>HBUF
wrbuf:  STA RBP
        STX RBP+1
        LDA #2
        JSR rt_fcb
        LDY #FN_WRITE
        JMP rt_fdo
; today3: TODAY as the header's bytes
today3: LDX #0
tdy0:   LDA TODAY,X
        STA DIG,X
        INX
        CPX #8
        BNE tdy0
        LDX #0
        JSR two10
        SEC
        SBC #19
        TAY
        LDX #2
        JSR two10
tdy1:   DEY
        BMI tdy2
        CLC
        ADC #100
        BNE tdy1
tdy2:   STA HBUF+1
        LDX #4
        JSR two10
        STA HBUF+2
        LDX #6
        JSR two10
        STA HBUF+3
        RTS
; CREATE name [(field, field ...)]: each NAME TYPE [WIDTH [DECIMALS]]
c_creat: JSR fname
        LDA #<xdbf
        LDX #>xdbf
        JSR addx
        LDX FNLEN
ccr1:   LDA FNAME-1,X
        STA NEWNM-1,X
        DEX
        BNE ccr1
        LDA FNLEN
        PHA
        LDA TP
        PHA
        LDA TP+1
        PHA
        JSR tclose
        PLA
        STA TP+1
        PLA
        STA TP
        PLA
        STA FNLEN
        TAX
ccr2:   LDA NEWNM-1,X
        STA FNAME-1,X
        DEX
        BNE ccr2
        JSR tryopen
        CMP #62
        BEQ ccr3
        CMP #0
        BEQ ccr2a
        JMP ferr
ccr2a:  .err "FILE EXISTS"
ccr3:   JSR rdclose
        JSR fldbeg
        JSR skipsp
        BEQ ccr6
        LDA #'('
        JSR needch
ccr4:   JSR onefld
        JSR comma
        BCS ccr4
        LDA #')'
        JSR needch
        JSR needend
        JMP ccr8
ccr6:   .prs " NAME TYPE WIDTH DECIMALS, AS|"
        .prs " CITY C 12   PRICE N 8 2   BORN D|"
        .prs " (C TEXT, N NUMBER, D DATE, L YES/NO)|"
ccr7:   .prs "FIELD "
        LDA NFN
        CLC
        ADC #1
        LDX #0
        JSR rt_pru
        .prs ": "
        JSR rdline
        .movi LINE,TP
        JSR skipsp
        BEQ ccr8
        JSR onefld
        JSR needend
        LDA NFN
        CMP #NFLD
        BNE ccr7
ccr8:   LDA NFN
        BEQ ccr9
        STA NF
        LDA FOFF
        STA RL
        LDA FOFF+1
        STA RL+1
.ifdef C128
        LDA #0
        STA NF
        JSR recroom
        BCS ccr8a
        JMP ustoo
ccr8a:  LDA NFN
        STA NF
.endif
        .nil NR
        LDA #1
        STA CHG
        LDA #0
        STA LOCB
        STA FNDF
        JSR settnm
        JMP tabend
ccr9:   RTS
onefld: JSR fldroom
        JSR getname
        BCS onf1
        JMP synerr
onf1:   LDY #10
onf2:   LDA NAME,Y
        STA (FP0),Y
        DEY
        BPL onf2
        JSR savenm              ; twice the same name?
        LDA FP0
        PHA
        LDA FP0+1
        PHA
        LDA NFN
        STA NF
        JSR findfld
        PLA
        STA FP0+1
        PLA
        STA FP0
        LDA #0
        STA NF
        BCC onf2a
        .err "THE NAME IS THERE ALREADY"
onf2a:  JSR comma
        JSR getname
        BCC onf8
        LDA NAME
        LDY #FE_TYP
        STA (FP0),Y
        LDY #FE_D
        LDX #0
        PHA
        TXA
        STA (FP0),Y
        PLA
        DEY
        CMP #'D'
        BEQ onf3
        CMP #'L'
        BEQ onf4
        CMP #'C'
        BEQ onf5
        CMP #'N'
        BEQ onf5
onf8:   .err "TYPES ARE C N D L"
onf3:   LDA #8
        .byte $2C
onf4:   LDA #1
        STA (FP0),Y
        JMP fldend
onf5:   JSR comma
        JSR optnum
        BCC onf9
        CMP #0
        BEQ onf9
        LDY #FE_W
        STA (FP0),Y
        CMP #255
        BEQ onf9
        LDY #FE_TYP
        LDA (FP0),Y
        CMP #'C'
        BEQ onf7
        LDY #FE_W
        LDA (FP0),Y
        CMP #15
        BCS onf9
        JSR peekdig             ; its decimals
        BCC onf7
        JSR comma
        JSR optnum
        LDY #FE_D
        STA (FP0),Y
        CMP #0
        BEQ onf7
        CLC
        ADC #1
        LDY #FE_W
        CMP (FP0),Y
        BCS onf9
onf7:   JMP fldend
onf9:   .err "WIDTH: C 1-254, N 1-14"
; peekdig: C set: a digit is next (a comma before it or not)
peekdig: JSR skipsp
        CMP #','
        BNE pkd1
pkd0:   INY
        LDA (TP),Y
        CMP #32
        BEQ pkd0
pkd1:   CMP #'0'
        BCC pkd8
        CMP #':'
        BCS pkd8
        SEC
        RTS
pkd8:   CLC
        RTS
; optnum: a whole number at TP -> A (C clear: none)
optnum: JSR skipsp
        CMP #'0'
        BCC pkd8
        CMP #':'
        BCS pkd8
        JSR enum
        LDA VA+2
        BNE onf9
        LDA VA+7
        BNE onf9
        LDA VA+1
        SEC
        RTS
; DIR: the tables and the programs; DIR *: every file
c_dir:  JSR rt_fclall
        LDX #3
cdi1:   LDA xdbf,X
        STA s_ext,X
        DEX
        BPL cdi1
        JSR skipsp
        SEC
        SBC #'*'
        STA EXTF
        JSR dircal
        LDA #0
        STA C15
        RTS
dircal: TSX
        STX CSP
        JMP c_dir1

c_nyi:  .err "NOT IN THIS VERSION"
c_help: JSR rt_prs
        .byte 13,p"TABLES: USE CREATE CLOSE DIR DRIVE N",13
        .byte p" LIST DISPLAY [WHAT] [FOR ...]",13
        .byte p" LIST STRUCTURE    LIST MEMORY",13
        .byte p" GO N TOP BOTTOM   SKIP N",13
        .byte p" LOCATE FOR ...    CONTINUE",13
        .byte p" APPEND [BLANK]    EDIT [N]    BROWSE",13
        .byte p" REPLACE FIELD WITH VALUE [FOR ...]",13
        .byte p" DELETE RECALL [FOR ...]  PACK  ZAP",13
        .byte p" COUNT SUM AVERAGE [WHAT] [FOR] [TO X]",13
        .byte p"VALUES: ? X   X = 5   STORE 5 TO X, Y",13
        .byte p" + - * / ^ $ = <> < > .AND. .OR. .NOT.",13
        .byte p" TRIM UPPER SUBSTR LEFT RIGHT AT LEN",13
        .byte p" STR VAL INT ROUND ABS MOD MAX MIN IIF",13
        .byte p" CHR ASC DATE YEAR MONTH DAY CTOD DTOC",13
        .byte p" RECNO RECCOUNT EOF BOF DELETED FOUND",13
        .byte p"PROGRAMS: DO NAME (NAME.XB64, A TEXT)",13
        .byte p" IF ELSE ENDIF DO WHILE LOOP EXIT ENDDO",13
        .byte p" DO CASE PROCEDURE RETURN  ACCEPT INPUT",13
        .byte p" WAIT CLEAR SET @ R,C SAY X GET Y READ",13,0
        JMP keyhelp
keyhelp: .prs " F1 DO F2 DIR F3 LIST F5 USE F7 HELP|"
        RTS
fkeys:  .word fk1,fk2,fk3,fk4,fk5,fk6,fk7,fk8
fk1:    .byte p"DO ",0
fk2:    .byte p"DIR",13,0
fk3:    .byte p"LIST",13,0
fk4:    .byte p"DIR *",13,0
fk5:    .byte p"USE ",0
fk6:    .byte p"EDIT",13,0
fk7:    .byte p"HELP",13,0
fk8:    .byte p"CLOSE",13,0
s_ext:  .byte ".DBF"
edscrl: SEC
        RTS
date0:  .byte "20261226"

cmdtab: .byte "USE",0
        .word c_use
        .byte 0
        .byte "CLOSE",0
        .word c_close
        .byte 0
        .byte "CREATE",0
        .word c_creat
        .byte 0
        .byte "LIST",0
        .word c_list
        .byte 0
        .byte "DISPLAY",0
        .word c_disp
        .byte 0
        .byte "GO",0
        .word c_go
        .byte 0
        .byte "GOTO",0
        .word c_go
        .byte 0
        .byte "SKIP",0
        .word c_skip
        .byte 0
        .byte "LOCATE",0
        .word c_loc
        .byte 0
        .byte "CONTINUE",0
        .word c_cont
        .byte 0
        .byte "APPEND",0
        .word c_app
        .byte 0
        .byte "EDIT",0
        .word c_edit
        .byte 0
        .byte "REPLACE",0
        .word c_repl
        .byte 0
        .byte "DELETE",0
        .word c_del
        .byte 0
        .byte "RECALL",0
        .word c_recal
        .byte 0
        .byte "PACK",0
        .word c_pack
        .byte 0
        .byte "ZAP",0
        .word c_zap
        .byte 0
        .byte "COUNT",0
        .word c_count
        .byte 0
        .byte "SUM",0
        .word c_sum
        .byte 0
        .byte "AVERAGE",0
        .word c_avg
        .byte 0
        .byte "STORE",0
        .word c_store
        .byte 0
        .byte "RELEASE",0
        .word c_rel
        .byte 0
        .byte "ACCEPT",0
        .word c_acc
        .byte 0
        .byte "INPUT",0
        .word c_input
        .byte 0
        .byte "WAIT",0
        .word c_wait
        .byte 0
        .byte "CLEAR",0
        .word c_clear
        .byte 0
        .byte "SET",0
        .word c_set
        .byte 0
        .byte "DO",0
        .word c_do
        .byte 0
        .byte "IF",0
        .word c_if
        .byte 1
        .byte "ELSE",0
        .word c_else
        .byte 1
        .byte "ENDIF",0
        .word c_nop
        .byte 1
        .byte "ENDDO",0
        .word c_enddo
        .byte 1
        .byte "LOOP",0
        .word c_enddo
        .byte 1
        .byte "EXIT",0
        .word c_exit
        .byte 0
        .byte "CASE",0
        .word c_case
        .byte 1
        .byte "OTHERWISE",0
        .word c_case
        .byte 1
        .byte "ENDCASE",0
        .word c_nop
        .byte 1
        .byte "PROCEDURE",0
        .word c_ret
        .byte 1
        .byte "RETURN",0
        .word c_ret
        .byte 1
        .byte "CANCEL",0
        .word c_cancel
        .byte 1
        .byte "NOTE",0
        .word c_nop
        .byte 0
        .byte "DIR",0
        .word c_dir
        .byte 0
        .byte "DRIVE",0
        .word c_drive
        .byte 0
        .byte "HELP",0
        .word c_help
        .byte 0
        .byte "QUIT",0
        .word c_quit
        .byte 0
        .byte "BYE",0
        .word c_quit
        .byte 0
        .byte "INDEX",0
        .word c_nyi
        .byte 0
        .byte "SEEK",0
        .word c_nyi
        .byte 0
        .byte "FIND",0
        .word c_nyi
        .byte 0
        .byte "SORT",0
        .word c_nyi
        .byte 0
        .byte "BROWSE",0
        .word c_brow
        .byte 0
        .byte "SELECT",0
        .word c_nyi
        .byte 0
        .byte "COPY",0
        .word c_nyi
        .byte 0
        .byte "MODIFY",0
        .word c_nyi
        .byte 0
        .byte "READ",0
        .word c_read
        .byte 0
        .byte "PARAMETERS",0
        .word c_nyi
        .byte 0
        .byte 0
;@BSS
        .bss
NAME:   .res 11
NAME2:  .res 11
LEND:   .res 2
NF:     .res 1                  ; the table's fields (0: none in use)
NFN:    .res 1
FOFF:   .res 2
CHG:    .res 1                  ; changed since it was written
TNAME:  .res 17                 ; its name, drive
TNLEN:  .res 1
TDEV:   .res 1
NEWNM:  .res 17
BOFF:   .res 1
FNDF:   .res 1
TALKF:  .res 1
TODAY:  .res 8
FW:     .res 1
FD:     .res 1
NLEN:   .res 1
NBUF:   .res 40
DIG:    .res 24
PCNT:   .res 1
PWN:    .res 1
JF:     .res 2
FORP:   .res 2
WHIP:   .res 2
SCM:    .res 1
SCN:    .res 2
        .res 1                  ; (EJV not at a page's end)
EJV:    .res 2
ETSP:   .res 2
CNT:    .res 2
LOFF:   .res 1
LCOL:   .res 1                  ; a list's column, its first field to come
LFST:   .res 1
LSTP:   .res 2
FCNT:   .res 1
TOP1:   .res 2
AVGF:   .res 1
NSUM:   .res 1
SUMI:   .res 1
SUMS:   .res 64
DELC:   .res 1
APPF:   .res 1                  ; the form: $80 APPEND's
FI:     .res 1                  ;  the field
FJ:     .res 1
EW:     .res 1                  ;  its width, the text typed, the cursor,
EPOS:   .res 1                  ;  the window's start, reversed, changed
EOFS:   .res 1
EREV:   .res 1
ECHG:   .res 1
EKEY:   .res 1
EMODE:  .res 1                  ;  whose: 0 the form's, 1 BROWSE's, 2 READ's
EROW:   .res 1                  ;  its place, its columns there
ECOL:   .res 1
EWID:   .res 1
ETYP:   .res 1                  ;  its type; a PICTURE (in GPIC): where, its
EPO:    .res 1                  ;  length (0: none)
EPL:    .res 1
EPRE:   .res 1                  ;  a key already typed (0: none)
EFR:    .res 1                  ;  1: the first character empties it
EFIT:   .res 1
MSGF:   .res 1                  ;  a message on row 24, what it covers (OPNBUF)
MX:     .res 1
MRV:    .res 1
ATR:    .res 1                  ; @: the row, the column
ATC:    .res 1
NGET:   .res 1                  ; the GETs waiting: how many,
GPN:    .res 1                  ;  their PICTUREs' and RANGEs' bytes,
GI:     .res 1                  ;  the one typed
GE:     .res 16                 ;  it: G_R ...
BF:     .res 1                  ; BROWSE: the field, the first one shown, the
BFF:    .res 1                  ;  one after the last shown,
BFL:    .res 1
BTOP:   .res 2                  ;  the record on the first row,
BROWI:  .res 1                  ;  a row (0-19)
BKEY:   .res 1
PDEP:   .res 1                  ; programs running, one in another
PBAS:   .res 2
FPCL:   .res 8
FPCH:   .res 8
FPBL:   .res 8
FPBH:   .res 8
FPTL:   .res 8
FPTH:   .res 8
FLSB:   .res 8
LSP:    .res 1                  ; the loops
LSPB:   .res 1
LSTK:   .res 32
CSP:    .res 1                  ; comp.asm's
RUNF:   .res 1
GAD:    .res 1
GAT:    .res 1
DEV:    .res 1
EXTF:   .res 1
MKL:    .res 1
MKX:    .res 1
UTRY:   .res 1
DSC:    .res 1
C15:    .res 1
DSY:    .res 1
DSCH:   .res 1
DSST:   .res 1
FNLEN:  .res 1
FNAME:  .res 20
OPNBUF: .res 40
STBUF:  .res 42
LNUM:   .res 2
HBUF:   .res 32
LINE:   .res 258
LOCB:   .res 256
EB:     .res 256
VSTK:   .res VSTKN
FLD:    .res 512
GETS:   .res 384
GPIC:   .res GPICN
.ifdef C128
RECF:   .res 2                  ; the current record's place in bank 1
WINV:   .res 1
XS:     .res 2                  ; bcopy's: from, to, how many
XD:     .res 2
XN:     .res 2
XF:     .res 2                  ; the whole table's: the place, what is left
XL:     .res 2
ZSF:    .res 1                  ; 1: ZSV has the zero page's bytes
ZSV:    .res FZEND-FZ+1
XSX:    .res 1
SCW:    .res 1                  ; the screen's columns, one less
SCW1:   .res 1
SCW2:   .res 1                  ; (a column's most in BROWSE, one more)
SCW3:   .res 1
MSAV:   .res 80
.endif
TBUF:   .res TBUFN
VARS:   .res VARSN
TAB:
BCX    = SUMS                   ; BROWSE's columns: where, how wide (SUM does
BCT    = SUMS+32                ;  not run with it)
.ifndef C128
MSAV   = OPNBUF
.endif
