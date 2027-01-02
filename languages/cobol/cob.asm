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
DBP  = $7D          ; (0.20, .DBF) .DBF: the file's block, the record buffer (dbf.inc)
DBR  = $7F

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
TK_BNUM = 7         ; (0.26) a number of more than 9 digits: its length, its text
TK_FILE = 8         ; a file (SELECT): its number 0-3
TK_SNUM = 9         ; (0.16) a whole number 0-255: one byte, not five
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
TK_COLON = $1C       ; (0.16) reference modification, X(3:2)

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
.ifdef C128
lxinit: JSR cpinit
        JSR srcout              ; (0.22) the source read from bank 1
lxstart:
        LDA #<SRC1
        STA LP
        LDA #>SRC1
        STA LP+1
.else
lxinit: JSR cpinit
        JSR srcout              ; (0.22) the source to the REU, if it can
lxstart:
        LDA #<SRC
        STA LP
        LDA #>SRC
        STA LP+1
.endif
        LDA #1
        STA LXMODE
        LDA #0
        STA PUSHED
        STA LXEOF
.ifdef C128
lxline: BIT INPART              ; (COPY: cpy.inc)
        BPL lxl5
        JMP cpline
lxl5:   JSR farline             ; (0.22) the line at LP, in bank 1, to LBUF
        LDA LBUF
        BNE lxl1
        LDA INPART
        BEQ lxl6
        JMP cppop
lxl6:
        LDA #1
        STA LXEOF
        RTS
lxl1:   LDA LBUF+1
        STA SRCLN
        LDA LBUF+2
        STA SRCLN+1
        LDA #<LBUF+3
        STA TP
        LDA #>LBUF+3
        STA TP+1
.else
lxline: BIT INPART              ; (COPY: cpy.inc)
        BPL lxl5
        JMP cpline
lxl5:   LDA LP                  ; (0.22) the line where it is, or from
        LDX LP+1                ;  the REU to LBUF (farline)
        LDY SRCOUT
        BEQ rulx
        JSR farline
        LDA #<SRC               ; (LBUF: SRC)
        LDX #>SRC
rulx:   STA TP
        STX TP+1
        LDY #0
        LDA (TP),Y
        BNE lxl1
        LDA INPART
        BEQ lxl6
        JMP cppop
lxl6:   LDA #1
        STA LXEOF
        RTS
lxl1:   STA LXLEN
        INY
        LDA (TP),Y
        STA SRCLN
        INY
        LDA (TP),Y
        STA SRCLN+1
        CLC
        LDA TP
        ADC #3
        STA TP
        BCC lxl0
        INC TP+1
.endif
lxl0:   LDY #0
lxl2:   LDA (TP),Y
        CMP #32
        BNE lxl3
        INY
        BNE lxl2
lxl3:   CMP #'*'
        BEQ lxnl
        RTS
lxnl:   BIT INPART
        BMI lxline
        LDY #0
        CLC
        LDA LP
.ifdef C128
        ADC LBUF
.else
        ADC LXLEN
.endif
        STA LP
        BCC lxline
        INC LP+1
        JMP lxline
.ifdef C128
; ---------------- (0.22) the source in bank 1 while RUN reads it ----------------
; The user: "see, if you can make cobol128 use extra c128 ram." RUN copies
; the source to bank 1 at $0400 (srcout; docs/C128.md's split: blocks
; through the common RAM), the lexer takes it a line at a time from there
; into LBUF (farline), so its room in bank 0 takes the tokens and the
; items. The prompt (mready) and MAKE copy it back (srcback): after an
; error, RUN/STOP + RESTORE and a warm start too, while SRCOUT says so.
FZ   = $30              ; the copy loop, in the zero page (both banks see
FZS  = $4A              ;  it; $02-$8F are given back at the end): FZ+1
FZD  = $4C              ;  the source's configuration, FZ+8 the
FZN  = $4E              ;  destination's; FZN Y's end, FZC the count
FZC  = $4F
SRC1 = $0400            ; the source's copy in bank 1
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
b1copy:  STA FZ+1
        STX FZ+8
        LDY #0
        LDA FZC+1
        BEQ b1c2
        STY FZN
b1c1:    JSR FZ
        INC FZS+1
        INC FZD+1
        DEC FZC+1
        BNE b1c1
b1c2:    LDA FZC
        BEQ b1c9
        STA FZN
        JMP FZ
b1c9:    RTS
fzsrc:  STA FZS                 ; FZS = A/X, FZD = SRC1 or SRC
        STX FZS+1
        LDA SRCN
        STA FZC
        LDA SRCN+1
        STA FZC+1
        RTS
srcout: JSR fzinit
        LDA SRCOUT
        BNE so9                 ; (out already: bank 0 has tokens)
        JSR srctail             ; its length, the last 0 too
        SEC
        LDA Z2
        SBC #<SRC-1
        STA SRCN
        LDA Z2+1
        SBC #>SRC-1
        STA SRCN+1
        LDA #<SRC
        LDX #>SRC
        JSR fzsrc
        LDA #<SRC1
        STA FZD
        LDA #>SRC1
        STA FZD+1
        LDA #CR_RAM0
        LDX #CR_RAM1
        JSR b1copy
        INC SRCOUT
so9:    RTS
srcback: LDA #0                 ; (COPY: no parts behind it, in none; no pieces)
        STA PARTN
        STA CPMODE
        STA INPART
        STA PCTOT
        STA PCTOT+1
        JSR pcreset
        LDA SRCOUT
        BEQ sb9
        JSR fzinit
        LDA #<SRC1
        LDX #>SRC1
        JSR fzsrc
        LDA #<SRC
        STA FZD
        LDA #>SRC
        STA FZD+1
        LDA #CR_RAM1
        LDX #CR_RAM0
        JSR b1copy
        LDA #0
        STA SRCOUT
sb9:    RTS
; the line at LP in bank 1 -> LBUF: its length byte, then the line
farline: LDA LP
        STA FZS
        LDA LP+1
        STA FZS+1
        LDA #<LBUF
        STA FZD
        LDA #>LBUF
        STA FZD+1
        LDA #0
        STA FZC+1
        LDA #1
        STA FZC
        LDA #CR_RAM1
        LDX #CR_RAM0
        JSR b1copy
        LDA LBUF
        CMP #LBUFN+1
        BCC xfl1
        LDA #LBUFN              ; (none is: 92 at most)
xfl1:   STA FZC
        LDA #CR_RAM1
        LDX #CR_RAM0
        JMP b1copy
SRCOUT: .byte 0                 ; 1: the source is in bank 1 (in the file:
SRCN:   .word 0                 ;  0 at every start), its length
.else
; ---------------- (0.22) the source in the REU while RUN reads it ----------------
; The user: "could we use REU (c64 version, too) to enable running bigger
; stuff?" As COBOL128 with bank 1: RUN keeps $SRC-SRCTOP as xdos64's block
; COBOL.SRC (rx_put; docs/XDOS.md, The REU: always the whole room, so it
; goes in its old pages again and never leaks), finds its pages in the
; EBR, and the lexer fetches a line at a time from there into LBUF
; (farline, one DMA); the tokens and the items get the whole room. The
; prompt (mready) and MAKE bring it back (srcback, rx_get). No xdos64, no
; REU, or no room there: as before, the source read where it is.
UF_RXPUT = 16                   ; uf_rx_put, uf_rx_get (common/ultapi.inc;
                                ;  XSIG, XSTUB, XFN: rt.asm's)
UF_RXGET = 17
rx_name = $CDC1                 ; a block's name (16), its length, where
rx_nlen = $CDD1                 ;  it starts in the C64's memory, its end
rx_start = $CDD2
rx_end  = $CDD4
rxc_ok  = $CDD8                 ; 1: the REU's code is there
CAP_REU = $CFDF                 ; the REU's last bank (common/caps.inc)
REU_CMD = $DF01                 ; the REU's registers (common/detect.inc)
REU_C64 = $DF02
REU_ADDR = $DF04
REU_BANK = $DF06
REU_LEN = $DF07
REU_ACR = $DF0A
LBUFN   = 248                   ; LBUF, the line from the REU, at SRC (the
                                ;  tokens after it): a line is 92 at most,
                                ;  the EBR's blocks end at 248
; rxok: Z set when xdos64 and its REU code are there
rxok:   LDA XSIG
        CMP #'X'
        BNE rxk9
        LDA XSIG+1
        CMP #'U'
        BNE rxk9
        LDA rxc_ok
        CMP #1
rxk9:   RTS
; rxname: rx_name COBOL.SRC, rx_start-rx_end the source's room
rxname: LDX #RXNLEN
        STX rx_nlen
rxn1:   LDA rxnm-1,X
        STA rx_name-1,X
        DEX
        BNE rxn1
        LDA #<SRC
        STA rx_start
        LDA #>SRC
        STA rx_start+1
        LDA #<SRCTOP
        STA rx_end
        LDA #>SRCTOP
        STA rx_end+1
        RTS
rxnm:   .byte "COBOL.SRC"
RXNLEN = 9
srcout: LDA SRCOUT
        BNE so9                 ; (out already: the room has tokens)
        STA PCIN
        JSR rxok
        BNE so9
        JSR rxname
        LDA #UF_RXPUT
        STA XFN
        JSR XSTUB
        BCS so9                 ; (no room there: read where it is)
        INC SRCOUT              ; (from here on srcback brings it back)
        LDA #<SRC
        LDX #>SRC
        JSR rxfind
        SEC                     ; its first page, less the source's
        SBC #>SRC
        STA REUDP
        STY REUBK
        LDA #0
        STA PCIN
        JMP pcfind              ; (the pieces' library: there too?)
so9:    RTS
; the block of 9 letters that began at A/X: C clear, its first page A, its bank Y
rxfind: STA rxf1+1
        STX rxf2+1
        LDA #0                  ; the EBR, the REU's last page, to SRC
        LDY #$FF
        LDX CAP_REU
        JSR rfar
        LDX #80                 ; its 7 blocks of 24 bytes
ruo1:   LDA SRC+16,X            ; (its name's length, its start)
        CMP #RXNLEN
        BNE ruo3
        LDA SRC+17,X
rxf1:   CMP #0
        BNE ruo3
        LDA SRC+18,X
rxf2:   CMP #0
        BNE ruo3
        LDY SRC+22,X
        LDA SRC+21,X
        CLC
        RTS
ruo3:   TXA
        CLC
        ADC #24
        TAX
        CPX #248                ; (80 + 7 * 24)
        BCC ruo1
        RTS
; srcback: the source back from the REU (rx_get); not there (the EBR
; spoilt meanwhile): no source, rather than a broken one
srcback: LDA #0                 ; (COPY: no parts behind it, in none; no pieces)
        STA PARTN
        STA CPMODE
        STA INPART
        STA PCTOT
        STA PCTOT+1
        JSR pcreset
        LDA SRCOUT
        BEQ sb9
        JSR rxname
        LDA #UF_RXGET
        STA XFN
        JSR XSTUB
        BCC rub1
        LDA #0
        STA SRC
rub1:   LDA #0
        STA SRCOUT
sb9:    RTS
; farline: the line at LP from the REU to LBUF; rfar: LBUFN bytes from
; the REU's A (low), Y (page), X (bank) to LBUF
farline: LDA LP+1
        CLC
        ADC REUDP
        TAY
        LDA LP
        LDX REUBK
rfar:   STA REU_ADDR
        STY REU_ADDR+1
        STX REU_BANK
        LDX #<SRC
        STX REU_C64
        LDX #>SRC
        STX REU_C64+1
        LDX #LBUFN
        STX REU_LEN
        LDX #0
        STX REU_LEN+1
        STX REU_ACR
        LDX #$91                ; REU -> C64, now
        STX REU_CMD
        RTS
; rxroom: ", N TO RUN" after BYTES FREE, with the REU: the room for the
; tokens and the items
rxroom: JSR rxok
        BNE rxr9
        JSR rt_prs
        .byte ", ",0
        LDA #<DATAEND-SRC-LBUFN
        LDX #>DATAEND-SRC-LBUFN
        JSR rt_pru
        JSR rt_prs
        .byte " TO RUN",0
rxr9:   RTS
SRCOUT: .byte 0                 ; 1: the source is in the REU (in the file:
REUDP:  .byte 0                 ;  0 at every start); its pages less the
REUBK:  .byte 0                 ;  source's, its bank
LXLEN:  .byte 0                 ; the line's length (lxnl)
.endif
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
opcd:   .byte TK_LP,TK_RP,TK_PLUS,TK_MINUS,TK_SLASH,TK_EQ,TK_COLON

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
        CPX #4                  ; COPY in a program: cpy.inc
        BNE lwx
        LDY LXMODE
        BEQ lwx
        DEX
lwc:    LDA NAME,X
        CMP s_copy,X
        BNE lwx
        DEX
        BPL lwc
        JMP copy
lwx:    LDA #T_ID
        RTS

lexnum: LDA #0
        STA TOKV
        STA TOKV+1
        STA TOKV+2
        STA TOKV+3
        STA TOKS
        STA LXD
        STA STRLEN
        STA BLD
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
        LDA #'.'
        JSR lnput
        JSR inctp
        JMP ln1
ln2:    SEC
        SBC #48
        BCC ln9
        CMP #10
        BCS ln9
        PHA
        INC BLD
        ORA #48
        JSR lnput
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
lnput:  LDX STRLEN              ; (0.26) the number as it is written, in STRBUF
        CPX #60
        BCS lnp9
        STA STRBUF,X
        INC STRLEN
lnp9:   RTS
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
        LDA RA+0
        ADC RB+0
        STA RA+0
        LDA RA+1
        ADC RB+1
        STA RA+1
        LDA RA+2
        ADC RB+2
        STA RA+2
        LDA RA+3
        ADC RB+3
        STA RA+3
        RTS
sub32:  SEC
        LDA RA+0
        SBC RB+0
        STA RA+0
        LDA RA+1
        SBC RB+1
        STA RA+1
        LDA RA+2
        SBC RB+2
        STA RA+2
        LDA RA+3
        SBC RB+3
        STA RA+3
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
copyab: LDA RA
        STA RB
        LDA RA+1
        STA RB+1
        LDA RA+2
        STA RB+2
        LDA RA+3
        STA RB+3
        LDA RA+4
        STA RB+4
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
        STA RA+0
        STA RA+1
        STA RA+2
        STA RA+3
        STA RA+4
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
.ifdef BIGNUM
        STA MOVR
.endif
        STA RR
        STA RR+1
        STA RR+2
        STA RR+3
        LDA #32
        STA MCNT
m3:     LDA RB                  ; (0.26: nothing left to add)
        ORA RB+1
        ORA RB+2
        ORA RB+3
        BEQ m4e
        LSR RB+3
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
.ifdef BIGNUM
        BCS mov1                ; (0.26: past 31 bits)
        BMI mov1
        BIT MOVR
        BPL m4
mov1:   LDA #$80
        STA MOVF
.endif
m4:     ASL RA
        ROL RA+1
        ROL RA+2
        ROL RA+3
.ifdef BIGNUM
        BCC m4c
        LDA #$80
        STA MOVR
m4c:
.endif
        DEC MCNT
        BNE m3
m4e:    LDX #3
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
ud0:    LDA RA+3                ; (0.26) empty bytes on the left passed over
        BNE ud1
        LDA MCNT
        CMP #9
        BCC ud1
        SBC #8
        STA MCNT
        LDA RA+2
        STA RA+3
        LDA RA+1
        STA RA+2
        LDA RA
        STA RA+1
        LDA #0
        STA RA
        BEQ ud0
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
d09:    LDA RA+3                ; (0.26: as udiv32)
        BNE d10
        CPX #9
        BCC d10
        TXA
        SBC #8
        TAX
        LDA RA+2
        STA RA+3
        LDA RA+1
        STA RA+2
        LDA RA
        STA RA+1
        LDA #0
        STA RA
        BEQ d09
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
.ifdef BIGNUM
        BMI ssbg
.endif
        CMP TSC
        BEQ ss9
        BCS ss3
.ifdef BIGNUM
        LDA RA+3                ; (0.26: * 10 while it fits, else a big one)
        BPL ss2
        EOR #$FF
ss2:    CMP #$0C
        BCC ss2a
ssbg:   JMP bgsc
ss2a:
.endif
        JSR mul10
        INC RA+4
        JMP ss1
ss3:    JSR sdiv10
        DEC RA+4
        JMP ss1
ss9:    RTS
toint:  LDA #0
        STA TSC
.ifdef BIGNUM
        JSR setscale
        LDA RA+4
        BPL ss9
        JMP bgtoo
.endif
.ifndef BIGNUM
        JMP setscale
.endif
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
.ifdef BIGNUM
anybig: LDA RA+4                ; (0.26) RA or RB a big one: N set
        ORA RB+4
        RTS
opadd:  JSR anybig
        BMI opabg
        JSR align
        JSR anybig
        BMI opabg
        JSR add32
        BVC opa9
        JSR sub32               ; (past 32 bits: again, as big ones)
opabg:  JMP bgadd
opa9:   RTS
opsub:  JSR anybig
        BMI opsbg
        JSR align
        JSR anybig
        BMI opsbg
        JSR sub32
        BVC opa9
        JSR add32
opsbg:  JMP bgsub
oprem:  JSR anybig              ; RA = the remainder of RA / RB
        BMI oprbg
        JSR align
        JSR anybig
        BMI oprbg
        JSR sdiv32
        LDX #3
opr1:   LDA RR,X
        STA RA,X
        DEX
        BPL opr1
        RTS
oprbg:  JMP bgrem
opmbg:  JMP bgmul
opmul:  JSR anybig
        BMI opmbg
        LDA RA+2                ; both below 32768: it fits
        ORA RA+3
        ORA RB+2
        ORA RB+3
        BNE opm1
        LDA RA+1
        ORA RB+1
        BPL opm3
opm1:   LDX #9                  ; else kept, for when it does not
opm2:   LDA RA,X
        STA RSV,X
        DEX
        BPL opm2
        LDA #0
        STA MOVF
        JSR opm3a
        BIT MOVF
        BPL opa9
        LDX #9
opm2a:  LDA RSV,X
        STA RA,X
        DEX
        BPL opm2a
        BMI opmbg
opm3:
opm3a:
.endif
.ifndef BIGNUM
opadd:  JSR align
        JMP add32
opsub:  JSR align
        JMP sub32
opmul:
.endif
        CLC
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
opdiv:
.ifdef BIGNUM
        JSR anybig
        BMI opdbg
        JSR align
        JSR anybig
        BPL opd1
opdbg:  LDA #6                  ; (6 decimals, with room for them)
        STA BDG
        JMP bgdiv
opd1:
.endif
.ifndef BIGNUM
        JSR align
.endif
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
.ifdef BIGNUM
        BEQ od3a
od3:    LDA #0                  ; (0.26) no room for 4 decimals: in packed decimal
        STA RB+4
        LDA #4
        STA BDG
        JMP bgdiv
od3a:
.endif
.ifndef BIGNUM
od3:
.endif
        LDA RA+4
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
        LDA RA                  ; (0.25) compared where it is
        CMP p10t,X
        LDA RA+1
        SBC p10t+1,X
        LDA RA+2
        SBC p10t+2,X
        LDA RA+3
        SBC p10t+3,X
        BCC tr3
        LDY #0
tr2:    LDA p10t,X
        STA RB,Y
        INX
        INY
        CPY #4
        BNE tr2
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
vp1:    LDA RA
        STA VSTK,X
        LDA RA+1
        STA VSTK+1,X
        LDA RA+2
        STA VSTK+2,X
        LDA RA+3
        STA VSTK+3,X
        LDA RA+4
        STA VSTK+4,X
        TXA
        CLC
        ADC #5
        STA VSP
        RTS
vpopa:  JSR vtop
        STX VSP
vpa1:   LDA VSTK,X
        STA RA
        LDA VSTK+1,X
        STA RA+1
        LDA VSTK+2,X
        STA RA+2
        LDA VSTK+3,X
        STA RA+3
        LDA VSTK+4,X
        STA RA+4
        RTS
vpopb:  JSR vtop
        STX VSP
vpb1:   LDA VSTK,X
        STA RB
        LDA VSTK+1,X
        STA RB+1
        LDA VSTK+2,X
        STA RB+2
        LDA VSTK+3,X
        STA RB+3
        LDA VSTK+4,X
        STA RB+4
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

; (0.26) a value's sign turned
negv:   BIT RA+4
        BMI negv1
        JMP nega
negv1:  JMP bgneg
        .include "bcd.asm"

; ===================================================================
; numbers as text, text as numbers
; ===================================================================
; RA (any scale) as text, without leading zeros -> NUMBUF/NUMLEN
fmtlit: LDX #10
        STX FLD
        LDA RA+3
.ifdef BIGNUM
        LDX RA+4                ; (0.26) a big one, or many decimals
        CPX #10
        BCC flsm
        CPX #$80
        BCC flb1
        JSR bgsgn
flb1:   STA NSG
        LDA RA+4
        AND #$7F
        CMP #36
        BCC flb2
        LDA #35
flb2:   STA FSC
        LDX #36
        STX FLD
        JSR bgdig
        JMP fl4
flsm:   LDA RA+3
.endif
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
fl4:    CLC
        LDA FLD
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
        CPY FLD
        BEQ fl10
        LDA DIGBUF,Y
        STA NUMBUF,X
        INX
        JMP fl9
fl10:   STX NUMLEN
        RTS
; an item's value RA (at its scale) as its PICTURE shows it
fmtitem:
.ifdef BIGNUM
        LDA RA+4
        BPL fia
        JSR bgsgn
        STA NSG
        JMP fi0
fia:
.endif
        LDA RA+3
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
.ifdef BIGNUM
        LDA RA+4
        BPL fi1
        JSR bgdig
        JMP fi2
.endif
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
.ifdef BIGNUM
        STA PBG
.endif
        LDY #0
pa1:    CPY SL1
        BNE zbpa91593
        JMP pa9
zbpa91593:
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
.ifdef BIGNUM
        LDA PBG
        BNE pab1
        LDA RA+3
        CMP #$0C
        BCC pab3
        JSR bgla                ; (0.26) more than fits: on in packed decimal
        INC PBG
pab1:   LDY FIX
        LDA BA+BN
        BNE pa7                 ; (over 36 digits: the rest passed over)
        LDX #0
        JSR bgshl
        LDA BA
        ORA FCH
        STA BA
        LDY FIX
        LDA PAFT
        BEQ pa7
        INC BAS
        JMP pa7
pab3:
.endif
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
pa9:
.ifdef BIGNUM
        LDA PBG
        BEQ pab8
        JSR bgpack
pab7:   LDA NSG
        BEQ pa10
        JMP negv
pab8:   LDA RA+4
        CMP #10
        BCC pab9
        JSR bgla
        JSR bgpack
        JMP pab7
pab9:
.endif
        LDA NSG
        BEQ pa10
        JSR nega
pa10:   RTS

; ===================================================================
; items: descriptors (16 bytes), their names, their values
; 0 kind (1 number, 2 text) 1 whole digits / length 2 decimals
; 3 flags (1 signed, 2 point shown) 4 Z digits 5 OCCURS 6-7 address
; 8-9 name 10 element size
; ===================================================================
itemptr: PHA                    ; 16 bytes each (X, Y kept)
        LSR
        LSR
        LSR
        LSR
        STA IP+1
        PLA
        ASL
        ASL
        ASL
        ASL
        CLC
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
        TAX
        LDA POOLP+1
        ADC #0
        CPX #<POOLEND           ; (0.20, .DBF: to the byte, not the page)
        SBC #>POOLEND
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
        LDY #3                  ; (0.26: a big one, one kept as text)
        LDA (IP),Y
        CMP #$40
        BCC ldn1
        CMP #$80
        BCS ldn0
        JMP bgldi
ldn0:   JMP ldnt
ldn1:   LDY #0
        LDA (DPTR),Y
        STA RA
        INY
        LDA (DPTR),Y
        STA RA+1
        INY
        LDA (IP),Y              ; (its decimals)
        STA RA+4
        LDA (DPTR),Y
        STA RA+2
        INY
        LDA (DPTR),Y
        STA RA+3
        RTS
ldn2:   JSR osref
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
        LDY #3
        LDA (IP),Y
        CMP #$40
        BCC stn1
        CMP #$80
        BCS stn0
        JMP bgsti
stn0:   JMP stnt
stn1:   LDA RA+4
        BPL stn1a
        JSR bgla                ; (a big value for a small item: its last 9)
        LDA #9
        JSR bgcut
        JSR bgpack
stn1a:  LDY #1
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
stn2:   LDY #0
        LDA RA
        STA (DPTR),Y
        INY
        LDA RA+1
        STA (DPTR),Y
        INY
        LDA RA+2
        STA (DPTR),Y
        INY
        LDA RA+3
        STA (DPTR),Y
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
strmove: LDY #0
        LDA (IP),Y
        CMP #4
        BNE smv0
        JMP grscat
smv0:   LDY #1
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
prep:   TSX
        STX PCSP
prep1:  JSR pcinit              ; (again from here when the pieces' library was read)
        JSR lxinit
        LDA #<rlcol             ; (rel.inc)
        STA RLHV
        LDA #>rlcol
        STA RLHV+1
.ifdef C128
        LDA #<SRC               ; (0.22) the tokens where the source was
        STA CP
        LDA #>SRC
        STA CP+1
.else
        LDA SRCOUT              ; (0.22) in the REU: the tokens after LBUF
        BEQ rup1
        LDA #<SRC+LBUFN
        STA CP
        LDA #>SRC+LBUFN
        STA CP+1
        BNE rup2
rup1:   JSR srctail
        CLC
        LDA Z2
        ADC #1
        STA CP
        LDA Z2+1
        ADC #0
        STA CP+1
rup2:
.endif
        LDA #0
        STA NITEMS
        STA NPARA
        STA NFILE
        STA SCRM
        STA LVN
        LDA #$FF
        STA RDX
        STA CURF
        STA LASTL
        STA LASTL+1
        LDA #<POOL
        STA POOLP
        LDA #>POOL
        STA POOLP+1
qd1:    JSR next
        LDA TOK
        BNE qd2
qnoproc: JSR cerr
        .byte "NO PROCEDURE DIVISION",0
qd2:    CMP #T_ID
        BNE qd1
        JSR kwcode
        CMP #KW_SELECT
        BEQ qdsel
        CMP #KW_FD
        BEQ qfdd
        CMP #KW_WORKING_STORAGE
        BEQ qdws
        CMP #KW_PROCEDURE
        BNE qd1
        JMP procdiv
qdsel:  JSR fsel
        JMP qd1
qdws:   JSR grclall
        LDA #$FF                ; (the FILE SECTION's records end)
        STA CURF
        JSR next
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
        CMP #KW_FD
        BEQ qfdd
        CMP #KW_WORKING_STORAGE
        BEQ qdws
        CMP #KW_SCREEN
        BEQ qdscr
        CMP #KW_PROCEDURE
        BNE qdsyn
        JMP procdiv
; (0.20) SCREEN SECTION: its entries as tokens (tk1, SCRM), a screen's
; up to the next 01 or PROCEDURE, then TK_EOF
qdscr:  JSR grclall
        JSR next
        JSR next
        LDA #$FF
        STA CURF
        LDA #1
        STA SCRM
        STA SSTART
        JMP tk1
; FD name ... . : the entries up to the next FD or section are its record
qfdd:   JSR grclall
        JSR next
        JSR findfile
        BCC qdsyn
        STA CURF
        TAX
        LDA NITEMS
        STA FIT1,X
        STA FIT2,X
qfdp:   JSR next
        LDA TOK
        BEQ qfdq
        CMP #TK_PERIOD
        BNE qfdp
        JMP qde1
qfdq:   JMP qnoproc
qdsyn:  JMP synerr
qdent:  JSR qentry
        JMP qde1

qentry: LDA TOKV
        CMP #77
        BNE qen1
        LDA #1
qen1:   STA ELVL
        JSR grclose
        JSR next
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
        STA ERD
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
        BNE zbenva2116
        JMP enval
zbenva2116:
        CMP #KW_VALUES
        BNE zbenva2120
        JMP enval
zbenva2120:
        CMP #KW_OCCURS
        BEQ enocc
        CMP #KW_REDEFINES
        BEQ enred
        JMP synerr
enred:  JSR rdprep
        JMP en1
enpic:  JSR lexpic
        JSR picparse
        INC EPIC
        JMP en1
enocc:  JSR next
        LDA TOK
        CMP #T_NUM
        BEQ zbqdsy2133
        JMP qdsyn
zbqdsy2133:
        LDA TOKV+1              ; (255 at most: one byte)
        BNE enoc2
        LDA TOKV
        BNE enoc3
enoc2:  JSR cerr
        .byte "OCCURS SIZE",0
enoc3:  STA EOCC
        JSR next
        LDA TOK
        CMP #T_ID
        BNE eno2
        JSR kwcode
        CMP #KW_TIMES
        BEQ en1
eno2:   JSR unget
        JMP en1
enend:  JSR grocc               ; (0.26) a group's OCCURS is each of its items'
        BEQ en8
        LDX EOCC
        STA EOCC
        BEQ en8
        JSR cerr
        .byte "2 DIMENSIONS",0
en8:    LDA EPIC
        BNE en9
        LDA EVK                 ; (a group's own VALUE: no)
        BNE qdsyn2j
        LDA #4
        STA PKIND
en9:    JMP mkitem
qdsyn2j: JMP synerr
en2n:   LDX #31
en2n1:  LDA ENAME,X
        STA NAME,X
        DEX
        BPL en2n1
        LDA ENLEN
        STA NLEN
        RTS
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
        LDA BLD
        CMP #10
        BCC env2b
        LDA #5
        BNE env3b
env2b:  LDX #3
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
        LDA #2
env3b:  STA EVK
        LDX STRLEN
        STX EVLEN
env3a:  LDA STRBUF,X
        STA VBUF,X
        DEX
        BPL env3a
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
        CMP #26                 ; (255 at most)
        BCS ppbad
        ASL
        STA PRT
        ASL
        ASL
        CLC
        ADC PRT
        ADC FCH
        BCS ppbad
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
        CMP #37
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
        LDA PAFT                ; (after the point: a 9)
        BNE qps1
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
        BEQ ppbad
        RTS

mkitem: LDA NITEMS
        CMP #80                 ; (0.20, .DBF: 80 items, 64 before)
        BCC mi0
        JMP toomany
mi0:    JSR en2n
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
        CMP #4
        BNE mi1a
        JMP mkgrp
mi1a:   LDA PLEN
        STA (IP),Y
        LDY #10
        STA (IP),Y
        JMP mi3
mi2:    LDA PINT
        STA (IP),Y
        CLC
        ADC PDEC
        LDY #10
        CMP #10
        BCS mi2a
        LDA #4
        BNE mi2b
mi2a:   ADC #0                  ; (C set) more than 9 digits: two a byte, a sign
        LSR
        ADC #1
mi2b:   STA (IP),Y
mi3:    LDY #2
        LDA PDEC
        STA (IP),Y
        LDA PKIND               ; (0.26) flags: $40 a number of more than 9 digits
        CMP #1
        BNE mi3a
        LDY #10
        LDA (IP),Y
        CMP #5
        BCC mi3a
        LDA PFLG
        ORA #$40
        STA PFLG
mi3a:   LDY #3
        LDA PFLG
        STA (IP),Y
        INY
        LDA PZC
        STA (IP),Y
        INY
        LDA EOCC
        STA (IP),Y
        LDA RDX                 ; (0.26) redefining: no storage, no VALUE
        CMP #$FF
        BNE mi3c
        LDA ERD
        BEQ mi3b
mi3c:   JMP mkred
mi3b:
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
        JSR minam
        ; the starting values
mi8:    LDY #0
        LDA (IP),Y
        CMP #1
        BNE mi10
        JSR rzero
        LDA EVK
        CMP #5
        BEQ mi8b
        CMP #1
        BNE mi9
        LDX #4
mi8a:   LDA EVNUM,X
        STA RA,X
        DEX
        BPL mi8a
mi8c:   LDA EVNEG
        BEQ mi9
        JSR negv
        JMP mi9
mi8b:   LDA #<VBUF              ; (0.26) more than 9 digits: its text
        STA SP1
        LDA #>VBUF
        STA SP1+1
        LDA EVLEN
        STA SL1
        JSR parsestr
        JMP mi8c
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
        BEQ zbmi82471
        JMP mi8
zbmi82471:
        RTS
; the new item's name, one item more
minam: LDA MIFIL
        BNE mi7
        JSR pooladd
        LDY #8
        STA (IP),Y
        INY
        TXA
        STA (IP),Y
mi7:    INC NITEMS
        LDX CURF                ; in an FD: its record so far
        BMI mi7a
        LDA NITEMS
        STA FIT2,X
mi7a:   RTS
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
procdiv: JSR grclall
pd0:    JSR next
        LDA TOK
        BNE pd1
        JMP qnoproc
pd1:    CMP #TK_PERIOD
        BNE pd0
        JSR rlres
        LDA CP                  ; (0.20: after the screens' tokens)
        STA TSTART
        LDA CP+1
        STA TSTART+1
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
        LDA SCRM                ; (the source's end in a SCREEN SECTION)
        BEQ tk2e
        JMP qnoproc
tk2e:   JMP tkeof
tk3:    LDX SCRM
        BEQ tk3n
        JSR scrtok
        BCC tk3n
        JMP tknot
tk3n:   LDA TOK
        CMP #T_ID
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
tknum:  LDA BLD
        CMP #10
        BCC tkn00
        LDA #TK_BNUM
        BNE tks0
tkn00:  LDA TOKV+1               ; (0.16) 0-255, no decimals: TK_SNUM and a byte
        ORA TOKV+2
        ORA TOKV+3
        ORA TOKS
        BNE tkn0
        LDA #TK_SNUM
        JSR eb
        LDA TOKV
        JSR eb
        JMP tknot
tkn0:   LDA #TK_NUM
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
tks0:   JSR eb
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
        CMP #KW_AT              ; AT (but AT END), LINE, REVERSE-VIDEO ...: the forms'
        BEQ tkat                ;  piece, now, not when it runs
        CMP #KW_SCREEN
        BCC tkwn
        CMP #KW_FOREGROUND_COLOR+1
        BCS tkwn
        LDX #PC_FORMS
        JSR pcneed
tkwn:   JMP tknot
tkat:   JSR next
        LDA TOK
        CMP #T_ID
        BNE tkat1
        JSR kwcode
        CMP #KW_END
        BEQ tkat2
tkat1:  LDX #PC_FORMS
        JSR pcneed
tkat2:  JSR unget
        JMP tknot
tkw1:   JSR finditem
        BCC tkw1f
        PHA
        LDA #TK_DATA
tkw1e:  JSR eb
        PLA
        JSR eb
        JMP tknot
tkw1f:  JSR findfile
        BCC tkw2
        PHA
        LDA #TK_FILE
        BNE tkw1e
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
;@PIECE FORMS
; (0.20) the SCREEN SECTION's own words (tk3), C set when taken here: a
; level number (01 starts a screen: an item of kind 3 whose address is
; its tokens; another level's name is passed over), PIC (read, left out:
; a field is as wide as its item), PROCEDURE (the screens end)
sct0:   CLC
        RTS
scrtok: CMP #T_NUM
        BNE sct5
        LDA SSTART
        BEQ sct0
        LDA TOKV
        CMP #1
        BNE sct2
        JSR scend               ; the screen before ends
        LDA #2
        STA SCRM
        JSR next
        LDA TOK
        CMP #T_ID
        BNE sctbad
        LDX #31
sct1:   LDA NAME,X
        STA ENAME,X
        DEX
        BPL sct1
        LDA NLEN
        STA ENLEN
        LDA #3
        STA PKIND
        LDA #0
        STA PLEN
        STA EOCC
        STA EVK
        JSR mkitem
        LDY #6
        LDA CP
        STA (IP),Y
        INY
        LDA CP+1
        STA (IP),Y
        SEC
        RTS
sct2:   JSR next
        LDA TOK
        CMP #T_ID
        BNE sct9
        JSR kwcode
        BEQ sct7
        CMP #KW_FILLER
        BEQ sct7
        CLC
        RTS
sct5:   CMP #T_ID
        BNE sct9
        JSR kwcode
        CMP #KW_PIC
        BEQ sct6
        CMP #KW_PICTURE
        BEQ sct6
        CMP #KW_PROCEDURE
        BNE sct9
        JSR scend
        LDA #0
        STA SCRM
        PLA
        PLA
        JMP procdiv
sct6:   JSR lexpic
sct7:   SEC
        RTS
sct9:   CLC
        RTS
sctbad: JMP synerr
scend:  LDA SCRM
        CMP #2
        BCC sct9
        LDA #TK_EOF
        JMP eb

;@ENDPIECE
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
        INC PCRT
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
        JSR rt_fclall           ; (the drive told: no half-written files)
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
        JSR cpwho0              ; (COPY: OF NAME)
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
        CMP #TK_SNUM+1          ; (0.26: words, signs and names first)
        BCS xs5
        CMP #TK_DATA
        BEQ xs2a
        CMP #TK_NUM
        BNE xs1
        LDA #6
        BNE xsadd
xs1:    CMP #TK_BNUM
        BEQ xs1a
        CMP #TK_STR
        BNE xs2
xs1a:
        INY
        LDA (XP),Y
        CLC
        ADC #2
        JMP xsadd
xs2:    CMP #TK_SNUM
        BEQ xs2a
        CMP #TK_FILE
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
xs5:    INC XP
        BNE xs9
        INC XP+1
        RTS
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
        SEC
        SBC #KW_DISPLAY
        CMP #KW_START+1-KW_DISPLAY
        BCS xl2
        CMP #KW_ELSE-KW_DISPLAY ; (ELSE, END-IF, END-PERFORM: among the verbs)
        BCC xl3
        CMP #KW_END_IF+1-KW_DISPLAY
        BCC xl9
        CMP #KW_END_PERFORM-KW_DISPLAY
        BEQ xl9
xl3:    PHA
        JSR rt_brk
        PLA
        JSR esgo
        JMP xl1
xl2:    ADC #KW_DISPLAY-1       ; (C set)
        CMP #TK_PERIOD
        BEQ xl9
        CMP #TK_EOF
        BEQ xl9
        CMP #KW_NOT             ; (NOT AT END)
        BEQ xl9
        CMP #KW_END_READ        ; (END-READ, END-WRITE, ... END-START)
        BCC xl4
        CMP #KW_END_START+1
        BCC xl9
xl4:    JSR rt_brk
        JSR exec_stmt
        JMP xl1
xl9:    RTS
exec_stmt: JSR xpeek
        SEC
        SBC #KW_DISPLAY
        BCC esbad
        CMP #KW_START+1-KW_DISPLAY
        BCS esbad
esgo:   ASL
        TAX
        LDA stmttab,X
        STA JV
        LDA stmttab+1,X
        STA JV+1
        JMP (JV)
esbad:  JMP synrt
stmttab: .word h_display,h_accept,h_move,h_add,h_subtract,h_multiply,h_divide,h_compute
        .word h_if,synrt,synrt,h_perform,synrt,h_go,h_stop,h_exit,h_continue,h_call
        .word h_open,h_close,h_read,h_write,h_rewrite,h_delete,h_start

; ---------------- operands ----------------
isopnd: CMP #TK_NUM
        BEQ io1
        CMP #TK_BNUM
        BEQ io1
        CMP #TK_SNUM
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
        JSR expr                ; (0.16) an expression: X(I + 1)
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
gr1:    LDX RA                  ; (0.26) (the subscript - 1) * the size
        DEX
        STX RA
        LDY #10
        LDA (IP),Y
        STA RB
        LDA #0
        LDX #8
gr2:    LSR RA
        BCC gr3
        CLC
        ADC RB
gr3:    ROR
        ROR RR
        DEX
        BNE gr2
        TAX
        CLC
        LDA DPTR
        ADC RR
        STA DPTR
        TXA
        ADC DPTR+1
        STA DPTR+1
gr9:    JMP refmod
grbad:  JSR rterr
        .byte "SUBSCRIPT",0
refmod: JSR xpeek               ; (0.16) a text item (or element) then
        CMP #TK_LP              ; (START:LENGTH) or (START:): reference
        BEQ rf0                 ; modification, its own descriptor RMD
rf9:    RTS
rf0:    LDY #0
        LDA (IP),Y
        CMP #2
        BNE rf9
        JSR xskip1
        LDA IP
        PHA
        LDA IP+1
        PHA
        LDA DPTR
        PHA
        LDA DPTR+1
        PHA
        JSR rmexp               ; the start
        PHA
        LDA #TK_COLON
        JSR xexpect
        LDA #0                  ; no length: the rest
        PHA
        JSR xpeek
        CMP #TK_RP
        BEQ rf1
        PLA
        JSR rmexp
        PHA
rf1:    PLA
        STA RML
        PLA
        STA RMS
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
        LDY #15
rf2:    LDA (IP),Y
        STA RMD,Y
        DEY
        BPL rf2
        LDA RMD+1               ; START up to the length; LENGTH what is left
        CMP RMS
        BCC rmbad
        SBC RMS
        TAX
        INX
        LDA RML
        BNE rf3
        STX RML
rf3:    CPX RML
        BCC rmbad
        LDA RML
        STA RMD+1
        STA RMD+10
        LDA #0
        STA RMD+5
        LDX RMS
        DEX
        TXA
        CLC
        ADC DPTR
        STA DPTR
        STA RMD+6
        LDA DPTR+1
        ADC #0
        STA DPTR+1
        STA RMD+7
        LDA #<RMD
        STA IP
        LDA #>RMD
        STA IP+1
        RTS
rmexp:  JSR expr                ; a whole number 1-255 -> A
        JSR toint
        LDA RA+3
        ORA RA+2
        ORA RA+1
        BNE rmbad
        LDA RA
        BEQ rmbad
        RTS
rmbad:  JMP grbad
; a number: a literal, an item, ZERO, or -operand
opnum:  JSR xpeek
        CMP #TK_DATA
        BNE onn
        JSR getref
        JMP ldnum
onn:    CMP #TK_SNUM
        BNE on0
        JSR rzero
        LDY #1
        LDA (XP),Y
        STA RA
        JMP xskip1
on0:    CMP #TK_NUM
        BNE on2
        LDY #5
on1:    LDA (XP),Y
        STA RA-1,Y
        DEY
        BNE on1
        JMP xskip1
on2:    CMP #KW_ZERO
        BCC on5
        CMP #KW_ZEROES+1
        BCS on5
        JSR xskip1
        JMP rzero
on5:    CMP #TK_MINUS
        BNE on6
        JSR xskip1
        JSR opnum
        JMP negv
on6:    CMP #TK_BNUM
        BNE on7
        JSR txtlit
        JSR parsestr
        JMP xskip1
on7:    JMP synrt
; the text of the token at XP: SP1/SL1
txtlit: CLC
        LDA XP
        ADC #2
        STA SP1
        LDA XP+1
        ADC #0
        STA SP1+1
        LDY #1
        LDA (XP),Y
        STA SL1
        RTS
; a text: SP1/SL1, padded with PAD1
opstr:  LDA #32
        STA PAD1
        JSR xpeek
        CMP #TK_STR
        BNE os2
        JSR txtlit
        JMP xskip1
os2:    CMP #TK_DATA
        BNE os4
        JSR getref
osref:  LDY #0
        LDA (IP),Y
        CMP #2
        BEQ osr2
        CMP #4
        BNE os3
        JMP grgath
osr2:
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
        CMP #TK_BNUM
        BEQ inu1
        CMP #TK_SNUM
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
expr:   JSR xpeek               ; (0.25) an operand alone, the usual: at once
        CMP #TK_DATA
        BEQ exq
        CMP #TK_SNUM
        BEQ exq
        CMP #TK_NUM
        BNE ex0
exq:    JSR opnum
        JSR xpeek
        CMP #TK_PLUS
        BCC exq9
        CMP #TK_POW+1
        BCC exq1
exq9:   RTS
exq1:   JSR fa1                 ; (more: on from there)
        JSR te1
        JMP ex1
ex0:    JSR term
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
fa1:    JSR xpeek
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
        JMP negv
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
        CMP #1
        BNE rls
rln:    JSR expr
        JSR vpush
        JSR relop
        STA RLC
        CMP #6
        BCS rlcls
        JSR expr
        JSR copyab
        JSR vpopa
        JSR opsub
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
sgnra:
.ifdef BIGNUM
        LDA RA+4
        BPL sg1b
        JMP bgsgn
sg1b:
.endif
        LDA RA+3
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
        JSR xpeek               ; (a sign: no words to look for)
        CMP #TK_EQ
        BCC relw
        CMP #TK_GE+1
        BCC qro2
relw:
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
        JSR isscr
        BCC hdi0
        JMP dscr
hdi0:   LDA XP                  ; (0.20) the operands passed over first,
        STA DSX                 ;  for the clauses after them (AT ...)
        LDA XP+1
        STA DSX+1
hdi1:   JSR xpeek
        JSR isopnd
        BCC hdi5
        JSR opstr
        JMP hdi1
hdi5:   JSR wclr
        JSR wcl
        LDA XP
        STA DXE
        LDA XP+1
        STA DXE+1
        LDA SAT                 ; (a plain DISPLAY: no forms, no piece for them)
        ORA SATTR
        BEQ hdi5a
        JSR atgo
hdi5a:
        LDA DSX
        STA XP
        LDA DSX+1
        STA XP+1
hdi6:   JSR xpeek
        JSR isopnd
        BCC hdi8
        JSR opstr
        JSR prs1
        JMP hdi6
hdi8:   LDA #0
        STA RVS
        STA QTSW
        STA INSRT
        LDA SAT
        ORA SATTR
        BEQ hdi8a
        JSR atend
hdi8a:
        LDA DXE
        STA XP
        LDA DXE+1
        STA XP+1
        LDA NOADV
        ORA SAT
        BNE hdi9
        LDA #13
        JSR CHROUT
hdi9:   RTS
; the clauses after it: WITH NO ADVANCING, UPON CONSOLE; the others are the
; forms' (atcl)
wclr:   LDA #0
        STA SAT
        STA SATTR
        STA NOADV
        RTS
wcl:    JSR xpeek
        CMP #KW_WITH
        BEQ wcl1
        CMP #KW_UPON
        BEQ wcl1
        CMP #KW_CONSOLE
        BEQ wcl1
        CMP #KW_NO
        BNE wcl2
        JSR xskip1
        LDA #KW_ADVANCING
        JSR xexpect
        INC NOADV
        JMP wcl
wcl1:   JSR xskip1
        JMP wcl
wcl2:   CMP #KW_AT
        BEQ wcl3
        CMP #KW_SCREEN
        BCC wcl4
        CMP #KW_FOREGROUND_COLOR+1
        BCS wcl4
wcl3:   JSR atclr
        JMP atcl
wcl4:   RTS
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
hac0:   JSR isscr
        BCC hac00
        JMP ascr
hac00:  LDA XP
        STA DSX
        LDA XP+1
        STA DSX+1
        JSR getref
        JSR xpeek
        CMP #KW_FROM
        BNE hac1
        JSR xskip1
        JSR xpeek
        CMP #KW_TIME
        BEQ hactm
        JSR xskip1              ; FROM CONSOLE
        JMP hac2
hac1:   JSR wclr                ; (0.20) AT, WITH ...: typed in place
        JSR wcl
        LDA SAT
        ORA SATTR
        BEQ hac2
        LDA XP
        PHA
        LDA XP+1
        PHA
        LDA DSX
        STA XP
        LDA DSX+1
        STA XP+1
        JSR facc
        PLA
        STA XP+1
        PLA
        STA XP
        RTS
hac2:   JSR rdline
        STX SL1
        LDA #<IBUF
        STA SP1
        LDA #>IBUF
        STA SP1+1
setitem: LDA #32                ; SP1/SL1 -> the item (IP, DPTR)
        STA PAD1
        LDY #0
        LDA (IP),Y
        CMP #1
        BNE hac3
        JSR parsestr
        JMP stnum
hac3:   JMP strmove
; ACCEPT T FROM TIME: HHMMSS00
hactm:  JSR xskip1
        JSR rt_clk
        JSR rzero
        LDA CLKH
        STA RA
        LDA CLKM
        JSR ra100
        LDA CLKS
        JSR ra100
        LDA #0
        JSR ra100
        JMP stnum
ra100:  PHA                     ; RA = RA * 100 + A
        LDX #3
        LDA #0
r1001:  STA RB,X
        DEX
        BPL r1001
        LDA #100
        STA RB
        JSR mul32
        PLA
        STA RB
        LDA #0
        STA RB+1
        JMP add32
; a line from the keyboard (or from a file, rt_fin: then no echo, and up
; to its end) -> IBUF, X its length
rdline: LDX #0
rdl1:   STX GLX
        LDA RDF
        BEQ rdl2
        LDA RST
        BNE rdl9
rdl2:   JSR rt_getc
        LDX GLX
        CMP #13
        BEQ rdl8
        CPX #80
        BCS rdl1
        STA IBUF,X
        INX
        JMP rdl1
rdl8:   LDA RDF
        BNE rdl9
        LDA #13                 ; the KERNAL does not echo RETURN (BASIC prints it)
        JSR CHROUT
rdl9:   LDX GLX
        RTS

; ===================================================================
; (0.20) forms: DISPLAY and ACCEPT ... AT LINE n COL m (or AT nnmm),
; WITH REVERSE-VIDEO, HIGHLIGHT (reverse too), BLANK SCREEN, BELL, AUTO,
; SECURE, FOREGROUND-COLOR n; a SCREEN SECTION's screens (their entries
; as tokens: the same clauses and VALUE, FROM, TO, USING), DISPLAY'd and
; ACCEPT'ed. LINE and COL count from 1.
; ===================================================================
; is the operand at XP a screen? C set: past it, DPTR its tokens
isscr:  JSR xpeek
        CMP #TK_DATA
        BNE m_iss9
        LDY #1
        LDA (XP),Y
        JSR itemptr
        LDY #0
        LDA (IP),Y
        CMP #3
        BNE m_iss9
        JSR getref
        SEC
        RTS
m_iss9:   CLC
        RTS
;@PIECE FORMS
; the clauses' state: the cursor's place
atclr:  SEC
        JSR PLOT
        STX SLINE
        STY SCOL
        LDA #0
        BEQ atcl1
; and nothing asked for
atcl0:  LDA #0
        STA SAT
        STA SATTR
        STA NOADV
atcl1:  STA SFROM+1
        STA STO+1
        RTS
; the clauses at XP, up to the first that is not one
atcl:   JSR xpeek
        CMP #KW_AT
        BNE m_atc2
        JSR xskip1
        JSR xpeek
        CMP #KW_LINE
        BEQ atcl
        CMP #KW_COL
        BEQ atcl
        CMP #KW_COLUMN
        BEQ atcl
        JSR opnum               ; AT nnmm: line nn, column mm
        JSR toint
        LDX #0
m_atc1:   SEC
        LDA RA
        SBC #100
        TAY
        LDA RA+1
        SBC #0
        BCC m_atc1a
        STA RA+1
        STY RA
        INX
        BNE m_atc1
m_atc1a:  DEX
        STX SLINE
        LDX RA
        DEX
        STX SCOL
        JMP atset
m_atc2:   CMP #KW_LINE
        BNE m_atc3
        JSR atnum
        STA SLINE
        JMP atset
m_atc3:   CMP #KW_COL
        BEQ m_atc3a
        CMP #KW_COLUMN
        BNE m_atc4
m_atc3a:  JSR atnum
        STA SCOL
atset:  LDA #1
        STA SAT
        BNE atcl
m_atc4:   CMP #KW_FOREGROUND_COLOR
        BNE m_atc5
        JSR atnum
        LDA RA                  ; (the colour itself, 0-15)
        STA SCOLR
        LDA #$20
        ORA SATTR
        STA SATTR
        JMP atcl
m_atc5:   LDX #ATN-1              ; a word of a flag (or none: WITH ...)
m_atc5a:  CMP attab,X
        BEQ m_atc5b
        DEX
        BPL m_atc5a
        CMP #KW_NO
        BNE m_atc7
        JSR xskip1
        LDA #KW_ADVANCING
        JSR xexpect
        INC NOADV
        JMP atcl
m_atc5b:  LDA atflg,X
        ORA SATTR
        STA SATTR
        JSR xskip1
        JMP atcl
m_atc7:   CMP #KW_VALUE           ; VALUE, FROM: what is shown
        BEQ m_atc7a
        CMP #KW_FROM
        BNE m_atc8
m_atc7a:  JSR xskip1
        LDA #KW_IS
        JSR xopt
        LDA XP
        STA SFROM
        LDA XP+1
        STA SFROM+1
        JSR opstr
        JMP atcl
m_atc8:   LDX #0                  ; TO: where it goes; USING: both
        CMP #KW_TO
        BEQ m_atc8a
        INX
        CMP #KW_USING
        BNE m_atc9
m_atc8a:  JSR xskip1
        LDA XP
        STA STO
        LDA XP+1
        STA STO+1
        DEX
        BNE m_atc8b
        LDA XP
        STA SFROM
        LDA XP+1
        STA SFROM+1
m_atc8b:  JSR xpeek
        CMP #TK_DATA
        BNE atbad
        JSR getref
        JMP atcl
m_atc9:   RTS
atbad:  JMP synrt
attab:  .byte KW_REVERSE_VIDEO,KW_HIGHLIGHT,KW_BLANK,KW_BELL,KW_AUTO,KW_SECURE
        .byte KW_WITH,KW_UPON,KW_CONSOLE,KW_SCREEN,KW_IS
atflg:  .byte 1,1,2,4,8,$10,0,0,0,0,0
ATN = 11
; LINE n, COL n, FOREGROUND-COLOR n: A = n - 1
atnum:  JSR xskip1
        LDA #KW_IS
        JSR xopt
        JSR opnum
        JSR toint
        LDX RA
        DEX
        TXA
        RTS
; what the clauses ask for, before the text: the screen cleared, the
; bell, the colour, the place, reverse
atgo:   LDA SAT                 ; (a plain DISPLAY leaves the screen as text)
        ORA SATTR
        BEQ m_atg0
        JSR took
m_atg0: LDA SATTR
        AND #2
        BEQ m_atg1
        LDA #147
        JSR CHROUT
m_atg1:   LDA SATTR
        AND #4
        BEQ m_atg2
        LDA #<1760              ; (SOUND's: 1760 Hz, a tenth of a second)
        STA IA
        LDA #>1760
        STA IA+1
        LDA #6
        STA IA+2
        LDA #0
        STA IA+3
        JSR rt_sound
m_atg2:
.ifdef C128
        JSR ink_get
.else
        LDA COLOR
.endif
        STA FINK
        LDA SATTR
        AND #$20
        BEQ m_atg3
        LDA SCOLR
.ifdef C128
        JSR ink_set
.else
        STA COLOR
.endif
m_atg3:   LDA SAT
        BEQ m_atg4
        LDX SLINE
        LDY SCOL
        CLC
        JSR PLOT
m_atg4:   LDA SATTR
        AND #1
        STA RVS
        RTS
; after it: reverse off, the colour back
atend:  LDA #0
        STA RVS
        STA QTSW
        STA INSRT
        LDA FINK
.ifdef C128
        JMP ink_set
.else
        STA COLOR
        RTS
.endif
; ---------------- a field typed in place ----------------
; XP at the item: its text in IBUF (FW wide, up to 80), typed over at
; SLINE/SCOL, stored, shown again. A = the key that ended it: RETURN,
; CRSR down ($11) or up ($91)
facc:   JSR getref
        LDA IP
        PHA
        LDA IP+1
        PHA
        LDA DPTR
        PHA
        LDA DPTR+1
        PHA
        JSR osref
        JSR fcopy
        LDY #0
        LDA (IP),Y
        STA FNUM
        JSR atgo
        JSR fedit
        STA FKEY
        PLA
        STA DPTR+1
        PLA
        STA DPTR
        PLA
        STA IP+1
        PLA
        STA IP
        LDA #<IBUF
        STA SP1
        LDA #>IBUF
        STA SP1+1
        LDA FW
        STA SL1
        JSR setitem
        JSR osref               ; as it is now (a number as DISPLAY shows it)
        JSR fcopy
        LDA SATTR
        AND #1
        STA FRV
        LDA #$FF
        STA FCUR
        JSR fdraw
        JSR atend
        LDA FKEY
        RTS
fcopy:  LDY #0
m_fc1:    CPY SL1
        BEQ m_fc2
        LDA (SP1),Y
        STA IBUF,Y
        INY
        CPY #80
        BNE m_fc1
m_fc2:    STY FW
        RTS
; the field, reverse (FRV) but the cursor's cell (FCUR)
fdraw:  LDX SLINE
        LDY SCOL
        CLC
        JSR PLOT
        LDX #0
m_fd1:    CPX FW
        BEQ m_fd9
        LDA FRV
        CPX FCUR
        BNE m_fd2
        EOR #1
m_fd2:    STA RVS
        LDA SATTR               ; SECURE: a * for each character typed
        AND #$10
        BEQ m_fd3
        LDA IBUF,X
        CMP #32
        BEQ m_fd4
        LDA #'*'
        BNE m_fd4
m_fd3:    LDA IBUF,X
m_fd4:    STX FDY
        JSR CHROUT
        LDA #0
        STA QTSW
        STA INSRT
        LDX FDY
        INX
        BNE m_fd1
m_fd9:    LDA #0
        STA RVS
        RTS
; the keys: the first character typed clears the field; CRSR left and
; right, HOME, CLR, DEL, INST; a number's field takes digits, + - . and
; space; AUTO: a full field is done
m_fer:  RTS
fedit:  LDX #0
        STX FTCH
        INX
        STX FRV
        DEX
m_fe8:  STX FCUR
m_fe0:  JSR fdraw
m_fe1:    JSR rt_brk
        JSR GETIN
        BEQ m_fe1
        LDX FTCH
        STX FTO
        LDX #1
        STX FTCH
        LDX FCUR
        CMP #13
        BEQ m_fer
        CMP #$11
        BEQ m_fer
        CMP #$91
        BEQ m_fer
        CMP #$9D
        BNE m_fe2
        TXA
        BEQ m_fe1
        DEX
        BPL m_fe8
m_fe2:    CMP #$1D
        BNE m_fe3
        INX
        CPX FW
        BCC m_fe8
        BCS m_fe1
m_fe3:    CMP #$13
        BEQ m_fe3a
        CMP #$93
        BNE m_fe4
        JSR fclr
m_fe3a:   LDX #0
        BEQ m_fe8
m_fe4:    CMP #$14                ; DEL: the one before goes
        BNE m_fe5
        TXA
        BEQ m_fe1
        DEX
        STX FCUR
m_fe4a:   INX
        CPX FW
        BCS m_fe4b
        LDA IBUF,X
        STA IBUF-1,X
        BCC m_fe4a
m_fe4b:   LDA #32
        STA IBUF-1,X
        BNE m_fe0
m_fe5:    CMP #$94                ; INST: a space here
        BNE m_fe6
        LDX FW
m_fe5a:   DEX
        CPX FCUR
        BEQ m_fe5b
        LDA IBUF-1,X
        STA IBUF,X
        JMP m_fe5a
m_fe5b:   LDA #32
        STA IBUF,X
        JMP m_fe0
m_fex:  JMP m_fe1
m_fe6:    CMP #$20
        BCC m_fex
        CMP #$80
        BCC m_fe6a
        CMP #$A0
        BCC m_fex
m_fe6a:   LDY FNUM
        DEY
        BNE m_fe6b
        CMP #32
        BEQ m_fe6b
        CMP #'+'
        BCC m_fex
        CMP #'9'+1
        BCS m_fex
m_fe6b:   LDY FTO
        BNE m_fe6c
        PHA
        JSR fclr
        PLA
m_fe6c:   STA IBUF,X
        INX
        CPX FW
        BCC m_fey
        DEX
        LDA SATTR
        AND #8
        BEQ m_fey
        LDA #13
m_fe9:    RTS
m_fey:  JMP m_fe8
fclr:   LDA #32
        LDY FW
m_fcl1:   DEY
        BMI m_fcl9
        STA IBUF,Y
        BPL m_fcl1
m_fcl9:   RTS
; ---------------- screens ----------------
; one entry at XP: its clauses and period; SLINE/SCOL carried over
sent:   JSR atcl0
        JSR atcl
        LDA #1
        STA SAT
        LDA #TK_PERIOD
        JMP xexpect
; past its field: SCOL + its width (FROM's text, else TO's)
swid:   LDX SFROM
        LDA SFROM+1
        BNE m_sw1
        LDX STO
        LDA STO+1
        BEQ m_sw9
m_sw1:    TAY
        LDA XP
        PHA
        LDA XP+1
        PHA
        STX XP
        STY XP+1
        JSR opstr
        PLA
        STA XP+1
        PLA
        STA XP
        CLC
        LDA SCOL
        ADC SL1
        STA SCOL
m_sw9:    RTS
scrbeg: LDA DPTR
        STA XP
        LDA DPTR+1
        STA XP+1
        LDA #0
        STA SLINE
        STA SCOL
        STA SN
        RTS
; DISPLAY screen: each entry's FROM (or VALUE) at its place
dscr:   LDA XP
        PHA
        LDA XP+1
        PHA
        JSR scrbeg
m_ds1:    JSR xpeek
        CMP #TK_EOF
        BEQ m_ds9
        JSR sent
        JSR atgo
        LDA SFROM+1
        BEQ m_ds2
        LDA XP
        PHA
        LDA XP+1
        PHA
        LDA SFROM
        STA XP
        LDA SFROM+1
        STA XP+1
        JSR opstr
        JSR prs1
        PLA
        STA XP+1
        PLA
        STA XP
m_ds2:    JSR atend
        JSR swid
        JMP m_ds1
m_ds9:    PLA
        STA XP+1
        PLA
        STA XP
        RTS
; ACCEPT screen: its TO (and USING) fields in turn, field SK; RETURN or
; CRSR down the next, CRSR up the one before; past the last: done
ascr:   LDA XP
        PHA
        LDA XP+1
        PHA
        LDA DPTR
        STA SCRP
        LDA DPTR+1
        STA SCRP+1
        LDA #0
        STA SK
m_as1:    LDA SCRP
        STA DPTR
        LDA SCRP+1
        STA DPTR+1
        JSR scrbeg
m_as2:    JSR xpeek
        CMP #TK_EOF
        BEQ m_ds9
        JSR sent
        LDA STO+1
        BEQ m_as4
        LDA SN
        CMP SK
        BNE m_as3
        LDA XP
        PHA
        LDA XP+1
        PHA
        LDA STO
        STA XP
        LDA STO+1
        STA XP+1
        JSR facc
        TAX
        PLA
        STA XP+1
        PLA
        STA XP
        CPX #$91
        BNE m_as2a
        LDA SK
        BEQ m_as1
        DEC SK
        JMP m_as1
m_as2a:   INC SK
        JMP m_as1
m_as3:    INC SN
m_as4:    JSR swid
        JMP m_as2

;@ENDPIECE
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
        CMP #1
        BNE hmv5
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

; (0.25) upd1: RA to be added to / taken from one name alone, the usual: at
; once, C set; else (GIVING, more names, ROUNDED) C clear, XP and RA as they were
upd1:   STA UOP
        JSR vpush
        JSR xpeek
        CMP #TK_DATA
        BNE up8
        LDA XP
        PHA
        LDA XP+1
        PHA
        JSR getref
        JSR xpeek
        CMP #KW_GIVING
        BEQ up7
        CMP #KW_ROUNDED
        BEQ up7
        JSR isopnd
        BCS up7
        PLA
        PLA
        JSR ldnum
        JSR vpopb
        JSR doop
        JSR stnum
        SEC
        RTS
up7:    PLA
        STA XP+1
        PLA
        STA XP
up8:    JSR vpopa
        CLC
        RTS
h_add:  JSR xskip1
        JSR xpeek
        JSR isopnd
        BCC had2
        JSR opnum
        JSR xpeek
        CMP #KW_TO
        BNE had1
        JSR xskip1
        LDA #0
        JSR upd1
        BCC had4
        RTS
had1:   JSR vpush               ; (more to add up)
        JSR sl1
        JMP had3
had2:   JSR rzero
had3:   JSR vpush
        JMP had5
had4:   JSR vpush
        JMP had6
had5:
        JSR xpeek
        CMP #KW_GIVING
        BEQ hadg
        LDA #KW_TO
        JSR xexpect
had6:   JSR xsave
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
        JSR vpopa
        LDA #1
        JSR upd1
        BCC hsb1
        RTS
hsb1:   JSR vpush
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
hdvq:   JSR xpeek               ; (0.26) one item without decimals, the usual:
        CMP #TK_DATA            ;  no decimals to work out, and one division
        BNE hdvs                ;  gives the REMAINDER too
        LDY #1
        LDA (XP),Y
        JSR itemptr
        LDY #0
        LDA (IP),Y
        CMP #1
        BNE hdvs
        LDY #2
        LDA (IP),Y
        LDY #5
        ORA (IP),Y
        BNE hdvs
        JSR xsave
        JSR xskip1
        JSR xpeek
        PHA
        JSR xrest
        PLA
        CMP #TK_DATA
        BEQ hdvs
        CMP #KW_ROUNDED
        BEQ hdvs
        JSR anybig
        BMI hdvs
        JSR align
        JSR anybig
        BMI hdvs
        JSR sdiv32
        LDA RA+4
        PHA
        LDA #0
        STA RA+4
        JSR copyab              ; the quotient in RB
        LDX #3
hdvf:   LDA RR,X
        STA RA,X
        DEX
        BPL hdvf
        PLA
        STA RA+4
        JSR vpush
        JSR swapab
        JSR getref
        JSR stnum
        JSR xpeek
        CMP #KW_REMAINDER
        BNE hdvf9
        JSR xskip1
        JMP storelist
hdvf9:  JMP vdrop
hdvs:   JSR vpush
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
        JSR oprem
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
        LDX SKE                 ; (2: READ's AT END: to NOT AT END, END-READ)
        CPX #2
        BNE sk1b
        LDX SKD
        BNE sk1b
        CMP #KW_END_READ
        BCC sk1a
        CMP #KW_END_START+1
        BCC qsk9
sk1a:   CMP #KW_NOT
        BNE sk1b
        JSR xpeek2
        CMP #KW_AT
        BEQ qsk9
        CMP #KW_END
        BEQ qsk9
        CMP #KW_INVALID
        BEQ qsk9
        BNE sknx
sk1b:   CMP #KW_IF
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
        LDA RA+4
        BPL hpv0
        JMP bgtoo
hpv0:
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
        CMP #TK_SNUM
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
        LDA (PF),Y
        STA RB+0
        INY
        LDA (PF),Y
        STA RB+1
        INY
        LDA (PF),Y
        STA RB+2
        INY
        LDA (PF),Y
        STA RB+3
        INY
        LDA (PF),Y
        STA RB+4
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
        BEQ hgo0
hgosyn: JMP synrt
hgo0:   LDY #2                  ; (a period after it, the usual: at once)
        LDA (XP),Y
        CMP #TK_PERIOD
        BEQ hgo1
        JSR xpeek2
        CMP #TK_PARA
        BEQ hgol
        CMP #KW_DEPENDING
        BEQ hgol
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
; GO TO a b c DEPENDING ON n (0.26): the n-th of them; no such one: on
hgol:   LDA XP
        PHA
        LDA XP+1
        PHA
hgl1:   JSR xskip1
        JSR xpeek
        CMP #TK_PARA
        BEQ hgl1
        LDA #KW_DEPENDING
        JSR xexpect
        LDA #KW_ON
        JSR xopt
        JSR expr
        JSR toint
        PLA
        STA CADR+1
        PLA
        STA CADR
        LDA RA+1
        ORA RA+2
        ORA RA+3
        BNE hgl9                ; (negative too)
        LDA RA
        BEQ hgl9
        LDA XP
        PHA
        LDA XP+1
        PHA
        LDA CADR
        STA XP
        LDA CADR+1
        STA XP+1
hgl2:   JSR xpeek
        CMP #TK_PARA
        BNE hgl8
        DEC RA
        BEQ hgl3
        JSR xskip1
        JMP hgl2
hgl3:   PLA
        PLA
        JMP hgo1
hgl8:   PLA
        STA XP+1
        PLA
        STA XP
hgl9:   RTS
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
        LDA CFLG                ; ($20: it reads its USING itself)
        AND #$20
        BEQ hcl3a
        JMP (CADR)
hcl3a:  LDA #0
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
        LDA IA+2                ; (the second: SCREEN's and SCOLOR's row)
        STA ARG
        LDA IA+3
        STA ARG+1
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
; files (0.15): SELECT f ASSIGN TO "NAME", FD f and its record, OPEN,
; READ, WRITE, CLOSE. A file is a SEQ file of lines: a record's items
; side by side, each as wide as its PICTURE (a number as DISPLAY shows
; it, right-aligned). File f is the KERNAL's file f+2.
; ===================================================================
FX   = MIFIL            ; (the DATA DIVISION's scratch, free while running)
RI   = MICNT
RCNT = MICN2
RW   = PRN
RWM  = PRT              ; 0 write, 1 read
RLEN = PLEN
RP   = PZC
OMODE = PKIND           ; 1 INPUT, 2 OUTPUT, 3 EXTEND
RINTO = PLAST
FOM  = PINT             ; the mode of the file being opened
; SELECT name ... "NAME" ... . (the name on the disk: the first text,
; else the file's own name)
fsel:   JSR next
        LDX NFILE
        CPX #5                  ; (0.20, .DBF: 5 files, 4 before)
        BCC fs1
        JMP toomany
fs1:    JSR pooladd
        LDY NFILE
        STA FNAMLO,Y
        STA FCBLO,Y
        TXA
        STA FNAMHI,Y
        STA FCBHI,Y
        LDA #0
        STA FIT1,Y
        STA FIT2,Y
        STA FMODE,Y
        STA FDBF,Y
        STA FREL,Y
        STA FACC,Y
        STA FRKH,Y
        STA FRSH,Y
fs2:    JSR next
        LDA TOK
        BEQ fs9
        CMP #TK_PERIOD
        BEQ fs9
        CMP #T_STR
        BEQ fs2b
        CMP #T_ID
        BNE fs2
        JSR kwcode              ; (0.26) RELATIVE, KEY, STATUS ...
        JSR rlsel
        JMP fs2
fs2b:   LDX STRLEN
        CPX #17
        BCC fs3
        LDX #16
fs3:    STX NLEN
fs3a:   DEX
        BMI fs4
        LDA STRBUF,X
        STA NAME,X
        JMP fs3a
fs4:    JSR pooladd
        LDY NFILE
        STA FCBLO,Y
        TXA
        STA FCBHI,Y
        SEC                     ; (0.20, .DBF) a name ending .DBF: a dBase file
        LDA NLEN
        SBC #4
        BCC fs6
        TAX
        LDY #0
fs5:    LDA NAME,X
        CMP dbext,Y
        BNE fs6
        INX
        INY
        CPY #4
        BNE fs5
        LDY NFILE
        STA FDBF,Y
        LDX #PC_DBF
        JSR pcneed
fs6:    JMP fs2
fs9:    INC NFILE
        RTS
; NAME a file's or its record's? C set, A its number
findfile: LDX NFILE
fnd1:   DEX
        BMI fnd9
        STX FIDX
        LDA FNAMLO,X
        STA Z0
        LDA FNAMHI,X
        STA Z0+1
        JSR namecmp
        BCS fnd8
        LDX FIDX
        JMP fnd1
fnd8:   LDA FIDX
        RTS
fnd9:   CLC
        RTS

; the file named here (or the file of a record's item) -> FX
fileref: JSR xpeek
        LDY #1
        CMP #TK_FILE
        BNE fr1
        LDA (XP),Y
        STA FX
        JMP xskip1
fr1:    CMP #TK_DATA
        BNE frbad
        LDA (XP),Y
        LDX NFILE
fr2:    DEX
        BMI frbad
        CMP FIT1,X
        BCC fr2
        CMP FIT2,X
        BCS fr2
        STX FX
        JMP xskip1
frbad:  JMP synrt
fnop:   JSR rterr
        .byte "FILE NOT OPEN",0
fchan:  LDA FX                  ; A = the KERNAL's file
        CLC
        ADC #2
        RTS

; OPEN INPUT f ... OUTPUT f ... EXTEND f ...
h_open: JSR xskip1
hop1:   JSR xpeek
        SEC
        SBC #KW_INPUT
        CMP #4
        BCS hop9
        STA OMODE
        INC OMODE
        JSR xskip1
hop2:   JSR xpeek
        CMP #TK_FILE
        BNE hop1
        LDY #1
        LDA (XP),Y
        STA FX
        LDA OMODE
        STA FOM
        JSR xskip1
        JSR fopen1
        JMP hop2
hop9:   RTS
; "@0:NAME,S,W" (OUTPUT), "NAME,S,R", "NAME,S,A": on the drive
fopen1: LDX FX
        LDA FOM
        STA FMODE,X
        LDA #0
        STA FEOF,X
        LDA FREL,X
        BEQ fo0b
        JMP rlopen
fo0b:   LDA FOM                 ; (I-O: a relative file only)
        CMP #4
        BNE fo0a
        JMP synrt
fo0a:   LDA FDBF,X
        BEQ fo0c
        JSR dbopen
        LDA FERR                ; (FILE STATUS)
        JMP stdos
fo0c:   JSR fonm
        JSR fchan
        JSR rt_fopen
        STA FERR
        TAY
        BNE fo7
        JMP stok
fo7:    LDA FOM               ; EXTEND, and no such file: OUTPUT
        CMP #3
        BNE fo8
        LDA #2
        STA FOM
        BNE fopen1
fo8:    LDX FX                  ; not opened: READ is at its end at once
        STA FEOF,X
        LDA FERR
        JMP stdos
; the file FX's name for the drive -> OPNBUF, PTR (fonmz: the name at Z0)
fonm:   LDX FX
        LDA FCBLO,X
        STA Z0
        LDA FCBHI,X
        STA Z0+1
fonmz:  LDX #0
        LDA FOM
        CMP #2
        BNE fo1
        LDX #2
fo0:    LDA forep,X
        STA OPNBUF,X
        DEX
        BPL fo0
        LDX #3
fo1:    LDY #0
        LDA (Z0),Y
        STA FTMP
fo2:    CPY FTMP
        BEQ fo3
        INY
        LDA (Z0),Y
        STA OPNBUF,X
        INX
        BNE fo2
fo3:    LDY FOM
        DEY
        BNE fo3a
        LDY FX                  ; (0.20, .DBF) a .DBF read: no type (a PC's copy
        LDA FDBF,Y              ;  may be PRG or USR)
        BEQ fo3a
        LDA #0
        STA OPNBUF,X
        BEQ fo5
fo3a:   LDY FOM
        LDA fomc-1,Y
        STA OPNBUF+3,X
        LDY #2
fo4:    LDA fosq,Y
        STA OPNBUF,X
        INX
        DEY
        BPL fo4
        LDA #0
        STA OPNBUF+1,X
fo5:    LDA #<OPNBUF
        STA PTR
        LDA #>OPNBUF
        STA PTR+1
        RTS
forep:  .byte "@0:"
fosq:   .byte ",S,"
fomc:   .byte "RWA"

; CLOSE f ...
h_close: JSR xskip1
hcs1:   JSR xpeek
        CMP #TK_FILE
        BNE hcs9
        LDY #1
        LDA (XP),Y
        STA FX
        TAX
        LDA FDBF,X              ; (0.20, .DBF) a .DBF written: made at CLOSE
        BEQ hcs1a
        LDA FMODE,X
        CMP #2
        BCC hcs1a
        JSR dbclose
        LDX FX
hcs1a:  LDA #0
        STA FMODE,X
        JSR fchan
        JSR rt_fclose           ; (0.17: at 1 MHz)
        JSR rt_dst              ; (an error then; else OPEN's stays)
        TAY
        BEQ hcs2
        STA FERR
hcs2:   JSR stok
        JSR xskip1
        JMP hcs1
hcs9:   RTS

; WRITE rec [FROM x]: a line
h_write: JSR xskip1
        JSR fileref
        LDX FX
        LDA FMODE,X
        CMP #2
        BCS hwr0
        JMP fnop
hwr0:   LDA FREL,X
        BEQ hwr0b
        JMP rlwr
hwr0b:  LDA FDBF,X
        BEQ hwr0a
        JMP dbwrite
hwr0a:  JSR xpeek
        CMP #KW_FROM
        BNE hwr1
        JSR xskip1
        JSR opstr
        JSR fchan
        JSR rt_fout
        JSR prsl
        JMP hwr2
hwr1:   JSR fchan
        JSR rt_fout
        LDA #0
        STA RWM
        JSR recio
hwr2:   LDA #13
        JSR CHROUT
        JSR rt_fend
        JMP stok
prsl:   LDA SL1                 ; SP1/SL1, nothing when empty
        BEQ prl9
        JMP prs2
prl9:   RTS

; READ f [INTO x] [AT END ...] [NOT AT END ...] [END-READ]
h_read: JSR xskip1
        JSR fileref
        LDA #<IBUF
        STA RBL
        LDA #>IBUF
        STA RBH
        LDA #32
        STA RPAD
        LDA #0
        STA RINTO
        STA RNX
        JSR xpeek
        CMP #KW_NEXT            ; (0.26) READ f NEXT RECORD
        BNE hrd00
        INC RNX
        JSR xskip1
hrd00:  LDA #KW_RECORD
        JSR xopt
        JSR xpeek
        CMP #KW_INTO
        BNE hrd0
        JSR xskip1
        JSR xsave
        INC RINTO
        JSR getref              ; (passed over; done again below)
hrd0:   LDX FX
        LDA FMODE,X
        CMP #1
        BEQ hrd0a
        CMP #4
        BEQ hrd0a
        JMP fnop
hrd0a:  LDA FEOF,X
        BEQ zbhrde5788
        JMP hrde
zbhrde5788:
        LDA FREL,X
        BEQ hrd0c
        LDA #<RELBUF
        STA RBL
        LDA #>RELBUF
        STA RBH
        JSR rlread
        TAY
        BEQ hrd1
        JMP hrc0
hrd0c:
        LDA FDBF,X
        BEQ hrd0b
        JSR dbread              ; (0.20, .DBF) a .DBF's record
        BCS hrde
        LDA RINTO
        BEQ hrd2
        JSR dbline              ; INTO: the record as a line
        JMP hrd1b
hrd0b:  JSR fchan
        JSR rt_fin
        LDA #<RELBUF            ; (the file's bytes not in BUF: the line is made
        STA RBP                 ;  there, and one over 88 is read in two)
        LDA #>RELBUF
        STA RBP+1
        JSR rt_frst
        JSR rdline
        STX RLEN
        LDA RST
        PHA
        JSR rt_fend
        PLA
        BEQ hrd1
        LDX FX
        STA FEOF,X              ; the file's end (or an error): no more after
        LDA RLEN
        BEQ hrde
hrd1:   LDA #1
        STA RWM
        LDA #0
        STA RP
        JSR recio
hrd1b:  JSR hrok
        LDA RINTO
        BEQ hrd2
        LDA XP+1
        PHA
        LDA XP
        PHA
        JSR xrest
        JSR getref
        LDA RBL
        STA SP1
        LDA RBH
        STA SP1+1
        LDA RLEN
        STA SL1
        JSR setitem
        PLA
        STA XP
        PLA
        STA XP+1
hrd2:   LDA #0
        BEQ hrc0
hrde:   LDA #'1'
        LDX #'0'
        JSR rlst
        LDA #1
rlclau:
hrc0:   PHA                     ; 1: at the end (or INVALID KEY)
        JSR xpeek
        CMP #KW_AT
        BNE hrc1
        JSR xskip1
        JSR xpeek
hrc1:   CMP #KW_END
        BEQ hrc2
        CMP #KW_INVALID
        BNE hrc3
        JSR xskip1
        LDA #KW_KEY
        JSR xopt
        JMP hrc2a
hrc2:   JSR xskip1
hrc2a:  PLA
        PHA
        JSR hrbr
hrc3:   JSR xpeek
        CMP #KW_NOT
        BNE hrc5
        JSR xskip1
        LDA #KW_INVALID
        JSR xopt
        LDA #KW_KEY
        JSR xopt
        LDA #KW_AT
        JSR xopt
        LDA #KW_END
        JSR xopt
        PLA
        PHA
        EOR #1
        JSR hrbr
hrc5:   PLA
        JSR xpeek
        CMP #KW_END_READ
        BCC hrc6
        CMP #KW_END_START+1
        BCS hrc6
        JMP xskip1
hrc6:   RTS
hrok:   LDX FX                  ; (rlread sets its own)
        LDA FREL,X
        BNE hrc6
        LDA RLEN
        PHA
        JSR stok
        PLA
        STA RLEN
        RTS
hrbr:   TAX                     ; A = 1: run these statements, 0: pass them
        BEQ hrb1
        JMP exec_list
hrb1:   LDA #2
        JMP skipbr

; each item (and element) of file FX's record: written (RWM 0) or read
; from IBUF/RLEN (1); 2-5 a .DBF's (dbslot)
recio:  LDX FX
        LDA FIT1,X
        STA RI
        LDA FIT2,X
        STA RIE
rcrun0: LDA #0
rcrun:  STA GX                  ; (0.26) RI to RIE-1; GX: the element of a group
        LDA #0                  ;  with OCCURS (from 1), else 0
        STA GE
rio1:   LDA GE                  ; such a group's end: again, its next element
        BEQ rio1c
        CMP RI
        BNE rio1c
        INC GX
        LDA GN
        CMP GX
        BCC rio1b
        LDA GS
        STA RI
        BCS rio1c
rio1b:  LDA #0
        STA GE
        STA GX
rio1c:  LDA RI
        CMP RIE
        BCC rio1a
        RTS
rio1a:  JSR ritem
        BCS rio1
        LDY #5
        LDA (IP),Y
        TAX
        LDY #0
        LDA (IP),Y
        CMP #4
        BNE rio1f
        INC RI
        TXA
        BEQ rio1
        LDY GX
        BNE rio1
        STA GN
        INC GX
        LDA RI
        STA GS
        LDY #2
        LDA (IP),Y
        STA GE
        JMP rio1
rio1f:  LDY #6
        LDA (IP),Y
        STA DPTR
        INY
        LDA (IP),Y
        STA DPTR+1
        LDY GX
        BEQ rio1h
        LDX GX
rio1g:  DEX
        BEQ rio1i
        LDY #10
        CLC
        LDA (IP),Y
        ADC DPTR
        STA DPTR
        BCC rio1g
        INC DPTR+1
        BNE rio1g
rio1h:  TXA
        BNE rio2
rio1i:  LDA #1
rio2:   STA RCNT
rio3:   JSR fldw
        STA RW
        LDA RWM
        CMP #2
        BCC rio3a
        JSR dbslot              ; (0.20, .DBF) 2-5: a .DBF's field (dbf.inc)
        JMP rio8
rio3a:  LDY #0
        LDA (IP),Y
        LDX RWM
        BNE rio5
        CMP #2                  ; write: a text as it is
        BNE rio4
        LDA DPTR
        STA SP1
        LDA DPTR+1
        STA SP1+1
        LDA RW
        STA SL1
        JSR prsl
        JMP rio8
rio4:   JSR ldnum               ; a number as DISPLAY shows it, right-aligned
        JSR fmtitem
rio4a:  LDA NUMLEN
        CMP RW
        BCS rio4b
        LDA #32
        JSR CHROUT
        DEC RW
        JMP rio4a
rio4b:  JSR s1num
        JSR prsl
        JMP rio8
rio5:   PHA                     ; read: its columns of the line
        CLC
        LDA RP
        ADC RBL
        STA SP1
        LDA RBH
        ADC #0
        STA SP1+1
        SEC
        LDA RLEN
        SBC RP
        BCS rio5a
        LDA #0
rio5a:  CMP RW
        BCC rio5b
        LDA RW
rio5b:  STA SL1
        CLC
        ADC RP
        STA RP
        PLA
        CMP #2
        BNE rio6
        LDA RPAD
        STA PAD1
        JSR strmove
        JMP rio8
rio6:   JSR parsest
        JSR stnum
rio8:   CLC
        LDY #10
        LDA DPTR
        ADC (IP),Y
        STA DPTR
        BCC rio8a
        INC DPTR+1
rio8a:  DEC RCNT
        BEQ rio8b
        JMP rio3
rio8b:  INC RI
        JMP rio1
; an item's width in a record: a text's length; a number's digits, with
; its sign and point when its PICTURE shows them
fldw:   LDY #0
        LDA (IP),Y
        CMP #2
        LDY #1
        LDA (IP),Y
        BCS fw9
        LDY #2
        ADC (IP),Y
        STA FTMP
        LDY #3
        LDA (IP),Y
        AND #1
        ADC FTMP
        STA FTMP
        LDA (IP),Y
        LSR
        LSR
        LDA FTMP
        ADC #0
fw9:    RTS

        .include "dbf.inc"
        .include "rel.inc"
        .include "grp.inc"
        .include "cpy.inc"
        .include "pcs.inc"
;@PIECETABLE

; ---------------- the 0.15 CALLs that read their own USING ----------------
; CALL "DOS" USING "S0:OLD"
cb_dos: JSR opstr
        JSR cpname
        JSR rt_dos
        STA FERR
        RTS
; SP1/SL1 without its trailing spaces -> OPNBUF (0 at its end), PTR
cpname: LDY SL1
cpn1:   CPY #0
        BEQ cpn2
        DEY
        LDA (SP1),Y
        CMP #32
        BEQ cpn1
        INY
cpn2:   CPY #23
        BCC cpn3
        LDY #23
cpn3:   LDA #0
        STA OPNBUF,Y
cpn4:   DEY
        BMI cpn5
        LDA (SP1),Y
        STA OPNBUF,Y
        JMP cpn4
cpn5:   LDA #<OPNBUF
        STA PTR
        LDA #>OPNBUF
        STA PTR+1
        RTS
; CALL "DOSERR" USING E: the drive's last message: a number item its
; number (255: no drive), a text item the whole line
cb_doserr: JSR xpeek
        CMP #TK_DATA
        BNE cbbad
        JSR getref
        LDY #0
        LDA (IP),Y
        CMP #2
        BEQ cbde1
        JSR rzero
        LDA FERR
        STA RA
        JMP stnum
cbde1:  LDA #<DOSMSG
        STA SP1
        LDA #>DOSMSG
        STA SP1+1
        LDY #$FF
cbde2:  INY
        LDA DOSMSG,Y
        BNE cbde2
        STY SL1
        LDA #32
        STA PAD1
        JMP strmove
cbbad:  JMP synrt
; CALL "SYS" USING ADDR [A [X [Y]]]: the items get A, X, Y back
cb_sys: JSR opnum
        JSR toint
        LDA RA
        STA SYSAD
        LDA RA+1
        STA SYSAD+1
        LDA #0
        STA SYSR
        STA SYSR+1
        STA SYSR+2
        JSR xsave
        LDA #0
cbs1:   STA CI
        CMP #3
        BCS cbs2
        JSR xpeek
        JSR isopnd
        BCC cbs2
        JSR opnum
        JSR toint
        LDX CI
        LDA RA
        STA SYSR,X
        INX
        TXA
        BNE cbs1
cbs2:   JSR took
        JSR rt_sys
        JSR xrest
        LDA #0
cbs3:   STA CI
        CMP #3
        BCS cbs9
        JSR xpeek
        CMP #TK_DATA
        BNE cbs4
        JSR getref
        JSR rzero
        LDX CI
        LDA SYSR,X
        STA RA
        JSR stnum
        JMP cbs5
cbs4:   JSR isopnd
        BCC cbs9
        JSR opnum
cbs5:   LDA CI
        CLC
        ADC #1
        BNE cbs3
cbs9:   RTS
; CALL "TEXT" USING X Y T C: a text item or literal straight into the
; screen at column X, row Y, colour C, as DISPLAY would show it (rt_txs)
cb_text: JSR cbtn
        STA CARG
        STX CARG+1
        JSR cbtn
        STA CARG+2
        STX CARG+3
        JSR opstr
        LDA SP1
        STA CARG+4
        LDA SP1+1
        STA CARG+5
        LDA SL1
        STA CARG+6
        JSR cbtn
        STA IA+6
        LDX #3
cbt1:   LDA CARG,X
        STA IA,X
        DEX
        BPL cbt1
        LDA CARG+4
        STA ARG
        LDA CARG+5
        STA ARG+1
        LDA CARG+6
        STA IA+4
        LDA #0
        STA IA+5
        JMP rt_txs
cbtn:   JSR opnum
        JSR toint
        LDA RA
        LDX RA+1
        RTS
; CALL "FRE" USING F: the bytes between the program's words and its items
cb_fre: SEC
        LDA DTOP
        SBC EOFPOS
        TAY
        LDA DTOP+1
        SBC EOFPOS+1
        TAX
        TYA
        RTS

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
        .byte "TEXT",0,$20
        .word cb_text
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
        .byte "FRE",0,$80       ; (0.15)
        .word cb_fre
        .byte "STATUS",0,$80
        .word ff_st
        .byte "DOSERR",0,$20
        .word cb_doserr
        .byte "DOS",0,$20
        .word cb_dos
        .byte "SYS",0,$20
        .word cb_sys
        .byte "CLOCK",0,3
        .word ff_setclk
        .byte "SCREEN",0,$82
        .word ff_scr
        .byte "SCOLOR",0,$82
        .word ff_scol
        .byte "POS",0,$80
        .word ff_pos
        .byte "ROW",0,$80
        .word ff_row
        .byte "GETKEY",0,$80
        .word ff_getk
        .byte "BORDER",0,$80
        .word ff_bord
        .byte "PAPER",0,$80
        .word ff_pap
        .byte "VOLUME",0,1
        .word ff_vol
        .byte "WAVE",0,1
        .word ff_wave
        .byte "VOICE",0,1
        .word ff_voice
        .byte "REVERS",0,1
        .word ff_rvs
        .byte 0
