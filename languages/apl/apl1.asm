; ===================================================================
; RUN64 APL, part 1: memory, arrays, names, the tokenizer, printing
; An array: +0 type (0 numbers, 1 characters, 2 a function's text)
;           +1 rank (0 1 2)  +2 d0  +4 d1  +6 count  +8 the data
; A number is 5 bytes: 32-bit signed and a decimal scale (as COBOL's).
; ===================================================================
TP   = $02
AV   = $04          ; the result array
AL   = $06          ; the left argument
AR   = $08          ; the right argument
Z0   = $0D
Z1   = $0F
Z2   = $11
Z3   = $13
IP   = $15
TB   = $17          ; the tokens of the expression being evaluated
MS   = $19
MD   = $1B
MC   = $1D
EP   = $1F          ; element pointers: result, left, right
E1   = $22
E2   = $24
AP   = $26          ; a new block
SYMP = $28          ; a name's entry
RA   = $57
RB   = $5C
RR   = $61
RT   = $66
SP1  = $6B
SL1  = $6D
FP   = $71          ; a function's description
XT   = $73          ; text being read
NP   = $75          ; a name
Z4   = $77
Z5   = $79
VTOP = $7B          ; the workspace's top
FSUB = $7D          ; the function of reduce, scan, inner product
PV   = $7F          ; printing
PE   = $81
WA   = $83          ; )SAVE
WE   = $85

TT_END  = 0         ; token types
TT_NUM  = 1
TT_STR  = 2
TT_NAME = 3
TT_PRIM = 4
TT_ASSIGN = 5
TT_LP   = 6
TT_RP   = 7
TT_LB   = 8
TT_RB   = 9
TT_SEMI = 10
TT_COLON = 11
TT_DIAM = 12
TT_DFN  = 13
TT_ALPHA = 14
TT_OMEGA = 15
TT_DEL  = 16
TT_QUAD = 17
TT_QQUAD = 18
TT_ZILDE = 19
TT_SYS  = 20
TT_DOT  = 21
TT_JOT  = 22
TT_SLASH = 23
TT_BSLASH = 24

P_PLUS  = 0         ; primitives: 0-19 scalar
P_MINUS = 1
P_TIMES = 2
P_DIV   = 3
P_CEIL  = 4
P_FLOOR = 5
P_STILE = 6
P_STAR  = 7
P_BANG  = 8
P_QUERY = 9
P_TILDE = 10
P_CIRC  = 11
P_EQ    = 12
P_NE    = 13
P_LT    = 14
P_LE    = 15
P_GT    = 16
P_GE    = 17
P_AND   = 18
P_OR    = 19
P_IOTA  = 20
P_RHO   = 21
P_COMMA = 22
P_ROT   = 23
P_TRANS = 24
P_TAKE  = 25
P_DROP  = 26
P_EPS   = 27
P_GUP   = 28
P_GDN   = 29
P_FMT   = 30
P_EXEC  = 31

K_PRIM  = 0         ; kinds of function
K_REDUCE = 1
K_SCAN  = 2
K_OUTER = 3
K_INNER = 4
K_DFN   = 5
K_COMP  = 6
K_SYS   = 7

C_ALPHA = $C1       ; the characters of a few symbols
C_OMEGA = $D7
C_HIMIN = $CE
C_QUAD  = $CC
C_LBRACE = $BF
C_RBRACE = $AA
C_LAMP  = $C3

; ---------------- errors: the message, back to the statement's start ----------------
aerr:   PLA
        STA Z0
        PLA
        STA Z0+1
        JSR errchn
        LDA #13
        JSR CHROUT
ae1:    INC Z0
        BNE ae2
        INC Z0+1
ae2:    LDY #0
        LDA (Z0),Y
        BEQ ae3
        JSR CHROUT
        JMP ae1
ae3:    LDA #13
        JSR CHROUT
        LDA #0
        STA FRM
        STA SPP
        STA SPP+1
        STA DEPTH
        STA LOCBASE
        JSR droplocals
        LDX ESP0
        STX ESP
        LDX ASP
        TXS
        SEC
        RTS
synerr: JSR aerr
        .byte "SYNTAX ERROR",0
domerr: JSR aerr
        .byte "DOMAIN ERROR",0
lenerr: JSR aerr
        .byte "LENGTH ERROR",0
rnkerr: JSR aerr
        .byte "RANK ERROR",0
idxerr: JSR aerr
        .byte "INDEX ERROR",0
valerr: JSR aerr
        .byte "VALUE ERROR",0
wsfull: JSR aerr
        .byte "WS FULL",0
intr:   JSR aerr
        .byte "INTERRUPT",0
rterr:  JMP domerr              ; (the decimal arithmetic's own errors)
; the stack: is there room for one more level? (KEEP below $0140 stays safe)
chkstk: TSX
        CPX #$48
        BCC cs9
        RTS
cs9:    JSR aerr
        .byte "DEPTH ERROR",0

; ---------------- the temporary arena ----------------
talloc: STA TSZ
        STX TSZ+1
        LDA TTOP
        STA AP
        LDA TTOP+1
        STA AP+1
        CLC
        LDA TTOP
        ADC TSZ
        STA TTOP
        LDA TTOP+1
        ADC TSZ+1
        STA TTOP+1
        BCS wsfull
        CMP #>ARENAEND
        BCS wsfull
        RTS
; a new array: NT type, NR rank, ND0 ND1 -> AV, its count in NCNT
newarr: LDA NR
        BNE nwa1
        LDA #1
        STA NCNT
        LDA #0
        STA NCNT+1
        JMP nwa3
nwa1:   CMP #1
        BNE nwa2
        LDA #0                  ; (a vector's second: 0, asdy compares it)
        STA ND1
        STA ND1+1
        LDA ND0
        STA NCNT
        LDA ND0+1
        STA NCNT+1
        JMP nwa3
nwa2:   JSR mul16
nwa3:   LDA NCNT
        LDX NCNT+1
        LDY NT
        JSR datasize
        CLC
        ADC #8
        BCC nwa4
        INX
nwa4:   JSR talloc
        LDA AP
        STA AV
        LDA AP+1
        STA AV+1
        LDY #0
        LDA NT
        STA (AV),Y
        INY
        LDA NR
        STA (AV),Y
        INY
        LDA ND0
        STA (AV),Y
        INY
        LDA ND0+1
        STA (AV),Y
        INY
        LDA ND1
        STA (AV),Y
        INY
        LDA ND1+1
        STA (AV),Y
        INY
        LDA NCNT
        STA (AV),Y
        INY
        LDA NCNT+1
        STA (AV),Y
        RTS
; A/X elements of type Y: their bytes -> A/X
datasize: CPY #0
        BNE ds9
        STA TSZ2
        STX TSZ2+1
        CPX #0                  ; (up to 50, the usual)
        BNE ds1
        CMP #51
        BCS ds1
        ASL
        ASL
        ADC TSZ2
        RTS
ds1:    ASL
        STA TSZ3
        TXA
        ROL
        STA TSZ3+1
        ASL TSZ3
        ROL TSZ3+1
        CLC
        LDA TSZ3
        ADC TSZ2
        PHA
        LDA TSZ3+1
        ADC TSZ2+1
        TAX
        PLA
ds9:    RTS
; NCNT = ND0 * ND1
mul16:  LDA #0
        STA NCNT
        STA NCNT+1
        LDA ND1
        STA TSZ2
        LDA ND1+1
        STA TSZ2+1
mu1:    LDA TSZ2
        ORA TSZ2+1
        BEQ mu9
        CLC
        LDA NCNT
        ADC ND0
        STA NCNT
        LDA NCNT+1
        ADC ND0+1
        STA NCNT+1
        BCS mu8
        LDA TSZ2
        BNE mu2
        DEC TSZ2+1
mu2:    DEC TSZ2
        JMP mu1
mu8:    JMP wsfull
mu9:    RTS
; header helpers: A/X = the array at Z0's count, its type in Y
cntof:  LDY #7
        LDA (Z0),Y
        TAX
        DEY
        LDA (Z0),Y
        RTS
; E1 = AL's data, E2 = AR's data, EP = AV's data
datal:  CLC
        LDA AL
        ADC #8
        STA E1
        LDA AL+1
        ADC #0
        STA E1+1
        RTS
datar:  CLC
        LDA AR
        ADC #8
        STA E2
        LDA AR+1
        ADC #0
        STA E2+1
        RTS
datav:  CLC
        LDA AV
        ADC #8
        STA EP
        LDA AV+1
        ADC #0
        STA EP+1
        RTS
; element loads and stores (numbers; a character is its code, scale 0)
lde1:   LDY #0
        LDA (AL),Y
        BNE le1c
        LDY #4
le1a:   LDA (E1),Y
        STA RA,Y
        DEY
        BPL le1a
        RTS
le1c:   LDY #0
        LDA (E1),Y
        JMP chra
lde2:   LDY #0
        LDA (AR),Y
        BNE le2c
        LDY #4
le2a:   LDA (E2),Y
        STA RB,Y
        DEY
        BPL le2a
        RTS
le2c:   LDY #0
        LDA (E2),Y
        STA RB
        LDA #0
        STA RB+1
        STA RB+2
        STA RB+3
        STA RB+4
        RTS
chra:   STA RA
        LDA #0
        STA RA+1
        STA RA+2
        STA RA+3
        STA RA+4
        RTS
stev:   LDY #4
sev1:   LDA RA,Y
        STA (EP),Y
        DEY
        BPL sev1
        RTS
; advance E1 / E2 / EP past one element (of AL / AR / AV)
nexte1: LDY #0
        LDA (AL),Y
        JSR esz
        CLC
        ADC E1
        STA E1
        BCC nx9
        INC E1+1
nx9:    RTS
nexte2: LDY #0
        LDA (AR),Y
        JSR esz
        CLC
        ADC E2
        STA E2
        BCC nx9
        INC E2+1
        RTS
nextep: LDY #0
        LDA (AV),Y
        JSR esz
        CLC
        ADC EP
        STA EP
        BCC nx9
        INC EP+1
        RTS
esz:    CMP #0
        BNE es1
        LDA #5
        RTS
es1:    LDA #1
        RTS
; RA = the whole number A/X (16 bits, signed)
ldint:  STA RA
        STX RA+1
        LDA #0
        STA RA+4
        TXA
        BPL li1
        LDA #$FF
        STA RA+2
        STA RA+3
        RTS
li1:    LDA #0
        STA RA+2
        STA RA+3
        RTS
; RA as a whole number 0..32767 (or -32768..) -> A/X; C set when it has a
; fraction (RNI 1) or is too big; RA kept, RR its whole part
rint:   LDA #0
        STA RNI
        LDX #4
ari1:   LDA RA,X
        STA RT,X
        DEX
        BPL ari1
ari2:   LDA RA+4                ; its decimals away: each a 0?
        BEQ ari3
        JSR sdiv10
        DEC RA+4
        LDA DREM
        BEQ ari2
        INC RNI
ari3:   LDX #4
ari3a:  LDA RA,X
        STA RR,X
        LDA RT,X
        STA RA,X
        DEX
        BPL ari3a
        LDA RNI
        BNE ari8b
        LDA RR+3
        CMP #$FF
        BEQ ari4
        CMP #0
        BNE ari8b
        LDA RR+2
        BNE ari8b
        LDA RR+1
        BMI ari8b
        JMP ari5
ari4:    LDA RR+2
        CMP #$FF
        BNE ari8b
        LDA RR+1
        BPL ari8b
ari5:    LDA RR
        LDX RR+1
        CLC
        RTS
ari8b:   SEC
        RTS
; a whole number 0-65535 (an address) -> A/X, else DOMAIN ERROR
needw:  JSR rint
        BCC nw9
        LDA RNI
        BNE nw8
        LDA RR+3
        ORA RR+2
        BNE nw8
        LDA RR
        LDX RR+1
nw9:    RTS
nw8:    JMP domerr
; a whole number from RA, else DOMAIN ERROR
needint: JSR rint
        BCC ni9
        JMP domerr
ni9:    RTS
; the first element of AR as a whole number -> A/X
argint: JSR datar
        LDY #0
        LDA (AR),Y
        BEQ ag1
        JMP domerr
ag1:    LDY #7
        LDA (AR),Y
        DEY
        ORA (AR),Y
        BNE ag2
        JMP lenerr
ag2:    LDY #4
ag3:    LDA (E2),Y
        STA RA,Y
        DEY
        BPL ag3
        JMP needint

; ---------------- names: 20-byte entries: length, 15 characters, value, flags ----------------
symptr: ASL                     ; SYMP = SYMS + A*20 (A < 64)
        ASL
        STA TSZ2
        ASL
        STA SYMP
        LDA #0
        ROL
        ASL SYMP
        ROL
        STA SYMP+1
        LDA SYMP
        ADC TSZ2                ; (C clear)
        BCC sya1
        INC SYMP+1
        CLC
sya1:   ADC #<SYMS
        STA SYMP
        LDA SYMP+1
        ADC #>SYMS
        STA SYMP+1
        RTS
; find the name NP/NL (the newest first): C set, SYMI its number
findsym: LDA SYMN
        STA SYMI
        BEQ fs9
        SEC
        SBC #1
        JSR symptr              ; (0.24: from there an entry back each time)
        JMP fs1b
fs1:    LDA SYMI
        BEQ fs9
        SEC
        LDA SYMP
        SBC #20
        STA SYMP
        BCS fs1a
        DEC SYMP+1
fs1a:
fs1b:   DEC SYMI
        LDY #0
        LDA (SYMP),Y
        CMP NL
        BNE fs1
        TAX
        BEQ fs8
fs2:    LDA (NP),Y
        INY
        CMP (SYMP),Y
        BNE fs1
        DEX
        BNE fs2
fs8:    SEC
        RTS
fs9:    CLC
        RTS
; the value of the name NP/NL -> AV (VALUE ERROR when it has none)
getvar: JSR findsym
        BCS gv1
        JMP valerr
gv1:    LDY #16
        LDA (SYMP),Y
        STA AV
        INY
        LDA (SYMP),Y
        STA AV+1
.ifdef C128
        INY                     ; in bank 1: a copy in the arena
        LDA (SYMP),Y
        CMP #2
        BCC gv9
        JMP farget
gv9:
.endif
        RTS
; a new entry for NP/NL, value AV, flags A
newsym: STA TFLG
        LDA SYMN
        CMP #MAXSYM
        BCC ns1
        JMP wsfull
ns1:    JSR symptr
        INC SYMN
        LDA NL
        CMP #16
        BCC ns2
        LDA #15
ns2:    STA NL
        LDY #0
        STA (SYMP),Y
        TAX
        BEQ ns4
ns3:    LDA (NP),Y
        INY
        STA (SYMP),Y
        DEX
        BNE ns3
ns4:    LDY #16
        LDA AV
        STA (SYMP),Y
        INY
        LDA AV+1
        STA (SYMP),Y
        INY
        LDA TFLG
        STA (SYMP),Y
        RTS
; a local (in a function): the name NP/NL = AV, a new local unless one is there
setlocal: LDA TTOP               ; what is below here is kept: a local's value
        STA LOCTOP
        LDA TTOP+1
        STA LOCTOP+1
        JSR findsym
        BCC sl2
        LDA SYMI
        CMP LOCBASE
        BCC sl2
        LDY #16
        LDA AV
        STA (SYMP),Y
        INY
        LDA AV+1
        STA (SYMP),Y
        RTS
sl2:    LDA #1
        JMP newsym
; forget the locals (back to the globals only)
droplocals: LDA SYMN
        BEQ dl9
        SEC
        SBC #1
        JSR symptr
        LDY #18
        LDA (SYMP),Y
        CMP #1
        BNE dl9
        DEC SYMN
        JMP droplocals
dl9:    RTS
; a global: the value copied into the workspace's own memory
setglobal: JSR findsym
        BCC sg2
        LDY #16                 ; the old value's block is free now
        LDA (SYMP),Y
        STA Z0
        INY
        LDA (SYMP),Y
        STA Z0+1
        JSR blkof
.ifdef C128
        JSR blkfree
.else
        LDY #0
        LDA #$FF
        STA (Z0),Y
.endif
        LDA SYMI
        JMP sg3
sg2:    LDA SYMN
        PHA
        LDA #0
        JSR newsym
        PLA
sg3:    STA SYMI
.ifdef C128
        JMP farset              ; (0.24: functions' texts too)
sg8:    JSR erasesym            ; (0.20) the name gone, not left on a block
        JMP wsfull              ;  freed or in the arena (later: garbage)
.else
        ; a block: owner, -, size (2), the array
        LDA AV
        STA Z0
        LDA AV+1
        STA Z0+1
        JSR arrsize
        CLC
        ADC #4
        STA TSZ
        TXA
        ADC #0
        STA TSZ+1
        CLC
        LDA VTOP
        ADC TSZ
        STA Z1
        LDA VTOP+1
        ADC TSZ+1
        STA Z1+1
        BCS sg8
        CMP #>VEND
        BCC sg4
sg8:    JSR erasesym            ; (0.20) the name gone, not left on a block
        JMP wsfull              ;  freed or in the arena (later: garbage)
sg4:    LDY #0
        LDA SYMI
        STA (VTOP),Y
        INY
        LDA #0
        STA (VTOP),Y
        INY
        LDA TSZ
        STA (VTOP),Y
        INY
        LDA TSZ+1
        STA (VTOP),Y
        ; copy the array
        LDA AV
        STA MS
        LDA AV+1
        STA MS+1
        CLC
        LDA VTOP
        ADC #4
        STA MD
        STA SGP
        LDA VTOP+1
        ADC #0
        STA MD+1
        STA SGP+1
        SEC
        LDA TSZ
        SBC #4
        STA MC
        LDA TSZ+1
        SBC #0
        STA MC+1
        JSR bmove
        LDA SYMI
        JSR symptr
        LDY #16
        LDA SGP
        STA (SYMP),Y
        INY
        LDA SGP+1
        STA (SYMP),Y
        LDA Z1
        STA VTOP
        LDA Z1+1
        STA VTOP+1
        RTS
.endif
blkof:  SEC                     ; Z0: an array in the workspace -> its block
        LDA Z0
        SBC #4
        STA Z0
        BCS bo1
        DEC Z0+1
bo1:    RTS
; the bytes of the array at Z0 -> A/X
arrsize: JSR cntof
        PHA
        LDY #0
        LDA (Z0),Y
        TAY
        PLA
        JSR datasize
        CLC
        ADC #8
        BCC as1
        INX
as1:    RTS
.ifndef C128
; the workspace's memory gathered (only between statements)
compact: LDA #<VBASE
        STA MS
        STA MD
        LDA #>VBASE
        STA MS+1
        STA MD+1
cp1:    LDA MS
        CMP VTOP
        BNE cp2
        LDA MS+1
        CMP VTOP+1
        BEQ cp9
cp2:    LDY #2
        LDA (MS),Y
        STA CPSZ
        INY
        LDA (MS),Y
        STA CPSZ+1
        LDY #0
        LDA (MS),Y
        CMP #$FF
        BEQ cp5
        ; live: point its name at the new place, then move it down
        JSR symptr
        CLC
        LDA MD
        ADC #4
        LDY #16
        STA (SYMP),Y
        LDA MD+1
        ADC #0
        INY
        STA (SYMP),Y
        LDA MS
        PHA
        LDA MS+1
        PHA
        LDA CPSZ
        STA MC
        LDA CPSZ+1
        STA MC+1
        LDA MD
        PHA
        LDA MD+1
        PHA
        JSR bmove
        PLA
        STA MD+1
        PLA
        STA MD
        PLA
        STA MS+1
        PLA
        STA MS
        CLC
        LDA MD
        ADC CPSZ
        STA MD
        LDA MD+1
        ADC CPSZ+1
        STA MD+1
cp5:    CLC
        LDA MS
        ADC CPSZ
        STA MS
        LDA MS+1
        ADC CPSZ+1
        STA MS+1
        JMP cp1
cp9:    LDA MD
        STA VTOP
        LDA MD+1
        STA VTOP+1
        RTS
.endif
.ifdef C128
; ---------------- the workspace's data in bank 1 (C128; docs/C128.md) ----------------
; A global's array lives in bank 1, $0400-$BFFF, in blocks as the C64's
; workspace has (owner, -, size, the array), its name's flag 2, or 3 (0.24)
; for a function's text. It is copied into the arena when it is used (a
; text: at a call, CURFN its name + 1), so nothing points
; into bank 1 but the names: it can be gathered at any time (fcompact).
; The copying is a loop in the zero page (the common RAM both banks see).
FZ   = $31              ; the copy loop's place (FZ+1 the source's
FZN  = $4A              ;  configuration, FZ+8 the destination's); Y's end
FBASE = $0400
FEND  = $C000
CR_RAM1 = $4E           ; RAM 1 up to $BFFF, the I/O, the KERNAL's ROMs
fzcode: LDX #CR_RAM0
        STX MMU_CR
        LDA (MS),Y
        LDX #CR_RAM0
        STX MMU_CR
        STA (MD),Y
        INY
        CPY FZN
        BNE fzcode
        LDX #CR_RAM0
        STX MMU_CR
        RTS
fzend:
farinit: LDX #fzend-fzcode-1    ; (basout: at every start)
fzi1:   LDA fzcode,X
        STA FZ,X
        DEX
        BPL fzi1
        RTS
; MC bytes from MS (configuration A) to MD (configuration X), forward
; (so a block may move down over itself); MS and MD move on by pages
fcopy:  STA FZ+1
        STX FZ+8
        LDY #0
        LDA MC+1
        BEQ zfcp2
        STY FZN
zfcp1:   JSR FZ
        INC MS+1
        INC MD+1
        DEC MC+1
        BNE zfcp1
zfcp2:   LDA MC
        BEQ zfcp9
        STA FZN
        JSR FZ
zfcp9:   RTS
; the block at Z0 in bank 1: its 4 bytes' head -> FHDR
fgethdr: LDA Z0
        STA MS
        LDA Z0+1
        STA MS+1
        LDA #<FHDR
        STA MD
        LDA #>FHDR
        STA MD+1
        LDA #4
        STA MC
        LDA #0
        STA MC+1
        LDA #CR_RAM1
        LDX #CR_RAM0
        JMP fcopy
; the block at Z0 freed (blkfree) or given the owner A (blkown), in the
; bank SYMP's flag says
blkfree: LDA #$FF
blkown: PHA
        LDY #18
        LDA (SYMP),Y
        CMP #2
        BCS bkf1
        PLA
        LDY #0
        STA (Z0),Y
        RTS
bkf1:   PLA
        STA FHDR
        LDA Z0
        STA MD
        LDA Z0+1
        STA MD+1
        LDA #<FHDR
        STA MS
        LDA #>FHDR
        STA MS+1
        LDA #1
        STA MC
        LDA #0
        STA MC+1
        LDA #CR_RAM0
        LDX #CR_RAM1
        JMP fcopy
; AV, an array in bank 1 -> AV, its copy in the arena
farget: SEC
        LDA AV
        SBC #4
        STA Z0
        LDA AV+1
        SBC #0
        STA Z0+1
        JSR fgethdr
        SEC
        LDA FHDR+2
        SBC #4
        STA FSZ
        LDA FHDR+3
        SBC #0
        STA FSZ+1
        TAX
        LDA FSZ
        JSR talloc
        LDA AV
        STA MS
        LDA AV+1
        STA MS+1
        LDA AP
        STA MD
        STA AV
        LDA AP+1
        STA MD+1
        STA AV+1
        LDA FSZ
        STA MC
        LDA FSZ+1
        STA MC+1
        LDA #CR_RAM1
        LDX #CR_RAM0
        JMP fcopy
; setglobal's end for data: AV copied to bank 1 as SYMI's value
farset: LDA AV
        STA Z0
        LDA AV+1
        STA Z0+1
        JSR arrsize
        CLC
        ADC #4
        STA FSZ
        TXA
        ADC #0
        STA FSZ+1
        JSR froom
        BCC fs_1
        JSR fcompact
        JSR froom
        BCC fs_1
        JMP sg8
fs_1:   LDA SYMI
        STA FHDR
        LDA #0
        STA FHDR+1
        LDA FSZ
        STA FHDR+2
        LDA FSZ+1
        STA FHDR+3
        LDA #<FHDR
        STA MS
        LDA #>FHDR
        STA MS+1
        LDA FVTOP
        STA MD
        LDA FVTOP+1
        STA MD+1
        LDA #4
        STA MC
        LDA #0
        STA MC+1
        LDA #CR_RAM0
        LDX #CR_RAM1
        JSR fcopy
        LDA AV
        STA MS
        LDA AV+1
        STA MS+1
        CLC
        LDA FVTOP
        ADC #4
        STA MD
        STA FTMP
        LDA FVTOP+1
        ADC #0
        STA MD+1
        STA FTMP+1
        SEC
        LDA FSZ
        SBC #4
        STA MC
        LDA FSZ+1
        SBC #0
        STA MC+1
        LDA #CR_RAM0
        LDX #CR_RAM1
        JSR fcopy
        LDA SYMI
        JSR symptr
        LDY #16
        LDA FTMP
        STA (SYMP),Y
        INY
        LDA FTMP+1
        STA (SYMP),Y
        LDX #2                  ; the flag: data, or a function's text
        LDY #0
        LDA (AV),Y
        CMP #2
        BNE fs_2
        INX
fs_2:   LDY #18
        TXA
        STA (SYMP),Y
        CLC
        LDA FVTOP
        ADC FSZ
        STA FVTOP
        LDA FVTOP+1
        ADC FSZ+1
        STA FVTOP+1
        RTS
; room for FSZ more bytes in bank 1? (C clear)
froom:  CLC
        LDA FVTOP
        ADC FSZ
        LDA FVTOP+1
        ADC FSZ+1
        BCS fr9
        CMP #>FEND
fr9:    RTS
; bank 1's blocks gathered (at any time: nothing points there but the names)
fcompact: LDA #<FBASE
        STA FCS
        STA FCD
        LDA #>FBASE
        STA FCS+1
        STA FCD+1
zfk1:    LDA FCS
        CMP FVTOP
        BNE zfk2
        LDA FCS+1
        CMP FVTOP+1
        BNE zfk2
        JMP zfk9
zfk2:    LDA FCS
        STA Z0
        LDA FCS+1
        STA Z0+1
        JSR fgethdr
        LDA FHDR
        CMP #$FF
        BEQ zfk5
        JSR symptr
        CLC
        LDA FCD
        ADC #4
        LDY #16
        STA (SYMP),Y
        LDA FCD+1
        ADC #0
        INY
        STA (SYMP),Y
        LDA FCS
        CMP FCD
        BNE zfk3
        LDA FCS+1
        CMP FCD+1
        BEQ zfk4
zfk3:    LDA FCS
        STA MS
        LDA FCS+1
        STA MS+1
        LDA FCD
        STA MD
        LDA FCD+1
        STA MD+1
        LDA FHDR+2
        STA MC
        LDA FHDR+3
        STA MC+1
        LDA #CR_RAM1
        TAX
        JSR fcopy
zfk4:    CLC
        LDA FCD
        ADC FHDR+2
        STA FCD
        LDA FCD+1
        ADC FHDR+3
        STA FCD+1
zfk5:    CLC
        LDA FCS
        ADC FHDR+2
        STA FCS
        LDA FCS+1
        ADC FHDR+3
        STA FCS+1
        JMP zfk1
zfk9:    LDA FCD
        STA FVTOP
        LDA FCD+1
        STA FVTOP+1
        RTS
.endif
; a global's name removed (and its block freed): SYMI
erasesym: LDA SYMI
        JSR symptr
        LDY #16
        LDA (SYMP),Y
        STA Z0
        INY
        LDA (SYMP),Y
        STA Z0+1
        JSR blkof
.ifdef C128
        JSR blkfree
.else
        LDY #0
        LDA #$FF
        STA (Z0),Y
.endif
        ; the entries above it move down one; their blocks' owners too
        LDA SYMI
        STA SYMJ
er1:    LDA SYMJ
        CLC
        ADC #1
        CMP SYMN
        BCS er9
        JSR symptr
        LDA SYMP
        STA Z1
        LDA SYMP+1
        STA Z1+1
        LDA SYMJ
        JSR symptr
        LDY #19
er2:    LDA (Z1),Y
        STA (SYMP),Y
        DEY
        BPL er2
        LDY #16
        LDA (SYMP),Y
        STA Z0
        INY
        LDA (SYMP),Y
        STA Z0+1
        JSR blkof
.ifdef C128
        LDA SYMJ
        JSR blkown
.else
        LDY #0
        LDA SYMJ
        STA (Z0),Y
.endif
        INC SYMJ
        JMP er1
er9:    DEC SYMN
        RTS

; ---------------- the tokenizer: XT/XL -> tokens (4 bytes: type, a, pointer) at TB ----------------
tokenize: LDA TTOP
        STA TB
        LDA TTOP+1
        STA TB+1
        LDA #0
        STA TN
        STA XI
tk1:    LDY XI
        CPY XL
        BCC tk2
        JMP tkdone
tk2:    LDA (XT),Y
        CMP #33                 ; a blank (RETURN too: a file's lines)
        BCS tk3
        INC XI
        JMP tk1
tk3:    CMP #C_LAMP
        BNE tk4
        JMP tkdone
tk4:    STA TCH
        JSR isdig
        BCS tknum
        CMP #C_HIMIN
        BEQ tknum
        CMP #'.'
        BNE tk5
        INY
        LDA (XT),Y
        DEY
        JSR isdig
        BCS tknum
        LDA TCH
tk5:    JSR isalpha
        BCC tk6
        JMP tkname
tk6:    CMP #C_QUAD
        BNE tk7
        JMP tkquad
tk7:    CMP #39
        BNE tk8
        JMP tkstr
tk8:    CMP #C_LBRACE
        BNE tk9
        JMP tkdfn
tk9:    LDX TCH                 ; a one-character symbol (SYMIX: its place + 1)
        LDA SYMIX,X
        BEQ tkbad
        TAX
        DEX
tk11:   LDA symtab+1,X
        STA TKT
        LDA symtab+2,X
        STA TKA
        LDA #1
        STA TKL
        JSR tkemit
        INC XI
        JMP tk1
tkbad:  JMP synerr
tknum:  LDY XI
        STY TKS
        LDA (XT),Y
        CMP #C_HIMIN
        BNE tkn1
        INY
tkn1:   CPY XL
        BCS tkn2
        LDA (XT),Y
        JSR isdig
        BCS tkn1a
        CMP #'.'
        BNE tkn2
tkn1a:  INY
        JMP tkn1
tkn2:   STY XI
        LDA #TT_NUM
tkrun:  STA TKT                 ; a token for the text from TKS to XI
        SEC
        LDA XI
        SBC TKS
        STA TKA
        LDA TKS
        STA TKO
        JSR tkemit2
        JMP tk1
tkname: LDY XI
        STY TKS
tkm1:   INY
        CPY XL
        BCS tkm2
        LDA (XT),Y
        JSR isalpha
        BCS tkm1
        JSR isdig
        BCS tkm1
tkm2:   STY XI
        TYA                     ; (15 characters at most)
        CLC
        SBC TKS
        CMP #15
        BCS tkbad
        LDA #TT_NAME
        JMP tkrun
tkquad: LDY XI                  ; QUAD, or a system name
        STY TKS
        INY
        CPY XL
        BCS tkq1
        LDA (XT),Y
        JSR isalpha
        BCS tkq2
tkq1:   STY XI
        LDA #TT_QUAD
        STA TKT
        LDA #1
        STA TKA
        LDA TKS
        STA TKO
        JSR tkemit2
        JMP tk1
tkq2:   INY
        CPY XL
        BCS tkq3
        LDA (XT),Y
        JSR isalpha
        BCS tkq2
tkq3:   STY XI
        JSR syslook
        BCC tkq4
        STA TKSY
        LDA #TT_SYS
        STA TKT
        SEC
        LDA XI
        SBC TKS
        STA TKA
        LDA TKS
        STA TKO
        JSR tkemit2
        LDA TKSY                ; (the id in the pointer's high byte's place)
        LDY #3
        STA (Z4),Y
        JMP tk1
tkq4:   LDA #TT_NAME            ; another name with QUAD: a variable (QUAD-LX)
        JMP tkrun
tkstr:  LDY XI
        INY
        STY TKS
tks1:   CPY XL
        BCS tksbad
        LDA (XT),Y
        CMP #39
        BEQ tks2
        INY
        JMP tks1
tks2:   INY
        CPY XL
        BCS tks3
        LDA (XT),Y
        CMP #39
        BNE tks3
        INY
        JMP tks1
tks3:   DEY
        STY XI
        LDA #TT_STR
        STA TKT
        SEC
        LDA XI
        SBC TKS
        STA TKA
        LDA TKS
        STA TKO
        JSR tkemit2
        INC XI
        JMP tk1
tksbad: JMP synerr
tkdfn:  LDY XI                  ; { ... } with the braces nested, quotes passed over
        INY
        STY TKS
        LDA #1
        STA TKD
tkd1:   CPY XL
        BCS tksbad
        LDA (XT),Y
        CMP #C_LBRACE
        BNE tkd2
        INC TKD
tkd2:   CMP #C_RBRACE
        BNE tkd3
        DEC TKD
        BEQ tkd5
tkd3:   CMP #39
        BNE tkd4
tkd3a:  INY
        CPY XL
        BCS tksbad
        LDA (XT),Y
        CMP #39
        BNE tkd3a
tkd4:   INY
        JMP tkd1
tkd5:   STY XI
        LDA #TT_DFN
        STA TKT
        SEC
        LDA XI
        SBC TKS
        STA TKA
        LDA TKS
        STA TKO
        JSR tkemit2
        INC XI
        JMP tk1
tkdone: LDA #TT_END
        STA TKT
        LDA #0
        STA TKA
        STA TKL
        JSR tkemit
        DEC TN
        CLC                     ; the tokens stay in the arena
        LDA TN
        ASL
        ASL
        ADC #4
        STA TSZ
        LDA #0
        ADC #0
        TAX
        LDA TSZ
        LDY TN
        CPY #64
        BCC tkd9
        LDX #1
tkd9:   JMP talloc_tokens
; a token at TB + 4*TN: the text pointer XT+TKO
tkemit2: CLC
        LDA XT
        ADC TKO
        STA TKP
        LDA XT+1
        ADC #0
        STA TKP+1
        JMP tke1
tkemit: CLC
        LDA XT
        ADC XI
        STA TKP
        LDA XT+1
        ADC #0
        STA TKP+1
tke1:   LDA TN
        CMP #120
        BCC tke2
        JMP wsfull
tke2:   ASL                     ; (0-119)
        ASL
        TAY
        LDA #0
        ADC TB+1
        STA Z4+1
        TYA
        CLC
        ADC TB
        STA Z4
        BCC tke4
        INC Z4+1
tke4:
        CLC                     ; room in the arena?
        LDA Z4
        ADC #8
        LDA Z4+1
        ADC #0
        CMP #>ARENAEND
        BCC tke3
        JMP wsfull
tke3:   LDY #0
        LDA TKT
        STA (Z4),Y
        INY
        LDA TKA
        STA (Z4),Y
        INY
        LDA TKP
        STA (Z4),Y
        INY
        LDA TKP+1
        STA (Z4),Y
        INC TN
        RTS
; the arena past the tokens: TN+1 tokens of 4 bytes
talloc_tokens: LDA TN
        CLC
        ADC #1
        STA TSZ
        LDA #0
        STA TSZ+1
        ASL TSZ
        ROL TSZ+1
        ASL TSZ
        ROL TSZ+1
        LDA TSZ
        LDX TSZ+1
        JSR talloc
        LDA TN
        STA TEND
        LDA #0
        STA TI
        RTS
isdig:  CMP #48
        BCC id0
        CMP #58
        BCS id0
        SEC
        RTS
id0:    CLC
        RTS
isalpha: CMP #65
        BCC ia0
        CMP #91
        BCS ia0
        SEC
        RTS
ia0:    CLC
        RTS
; a system name (QUAD and letters, TKS..XI in XT): C set, A its id
syslook: LDY TKS
        INY
        LDX #0
sy0:    LDA (XT),Y
        STA NAME,X
        INY
        INX
        CPY XI
        BNE sy0
        LDA #0
        STA NAME,X
        TAX                     ; (A = 0) the names in order: the id their number
        STX SLID
sy1:    LDY #0
sy2:    LDA systab,X
        CMP NAME,Y
        BNE sy3
        INX
        INY
        CMP #0
        BNE sy2
        LDA SLID
        SEC
        RTS
sy3:    LDA systab,X            ; past its 0
        INX
        CMP #0
        BNE sy3
        INC SLID
        LDA systab,X
        BNE sy1
        CLC
        RTS
; the one-character symbols: character, token type, primitive
symtab: .byte '+',TT_PRIM,P_PLUS, '-',TT_PRIM,P_MINUS, $D8,TT_PRIM,P_TIMES, $D6,TT_PRIM,P_DIV
        .byte $D3,TT_PRIM,P_CEIL, $C4,TT_PRIM,P_FLOOR, $CD,TT_PRIM,P_STILE, '*',TT_PRIM,P_STAR
        .byte '!',TT_PRIM,P_BANG, '?',TT_PRIM,P_QUERY, $D4,TT_PRIM,P_TILDE, $CF,TT_PRIM,P_CIRC
        .byte '=',TT_PRIM,P_EQ, $D1,TT_PRIM,P_NE, '<',TT_PRIM,P_LT, $B6,TT_PRIM,P_LE
        .byte '>',TT_PRIM,P_GT, $A5,TT_PRIM,P_GE, $B0,TT_PRIM,P_AND, $B2,TT_PRIM,P_OR
        .byte $C9,TT_PRIM,P_IOTA, $D2,TT_PRIM,P_RHO, 44,TT_PRIM,P_COMMA, $D0,TT_PRIM,P_ROT
        .byte $C8,TT_PRIM,P_TRANS, $D9,TT_PRIM,P_TAKE, $5E,TT_PRIM,P_TAKE, $D5,TT_PRIM,P_DROP
        .byte $C5,TT_PRIM,P_EPS, $B8,TT_PRIM,P_GUP, $AC,TT_PRIM,P_GDN, $C6,TT_PRIM,P_FMT
        .byte $B1,TT_PRIM,P_EXEC
        .byte $5F,TT_ASSIGN,0, '(',TT_LP,0, ')',TT_RP,0, '[',TT_LB,0, ']',TT_RB,0
        .byte 59,TT_SEMI,0, ':',TT_COLON,0, $C2,TT_DIAM,0, $C1,TT_ALPHA,0, $D7,TT_OMEGA,0
        .byte $C7,TT_DEL,0, $CB,TT_QQUAD,0, $DA,TT_ZILDE,0, '.',TT_DOT,0, $CA,TT_JOT,0
        .byte '/',TT_SLASH,0, $5C,TT_BSLASH,0
        .byte 0
; SYMIX made from symtab
mksymix: LDX #0
        TXA
msx1:   STA SYMIX,X
        INX
        BNE msx1
msx2:   LDA symtab,X
        BEQ msx9
        TAY
        INX
        TXA
        STA SYMIX,Y
        INX
        INX
        JMP msx2
msx9:   RTS
; system functions: their names, the ids 0, 1, 2 ... (0-10 take no argument)
systab: .byte "CLS",0,"KEY",0,"TI",0,"ST",0,"DS",0,"DM",0,"TS",0,"WA",0,"POS",0,"GETKEY",0
        .byte "COLORS",0,"SOUND",0,"COLOR",0,"INK",0,"LOCATE",0,"PLOT",0,"WAIT",0,"POKE",0,"CLOCK",0,"VOLUME",0
        .byte "WAVE",0,"VOICE",0,"RVS",0,"PEEK",0,"JOY",0,"SYS",0,"SCREEN",0,"FREAD",0,"DOS",0,"FWRITE",0
        .byte 0

; the token TI: A its type (TT_END past the end; Z as it is 0), Y 0
tkat:   LDA TI
        CMP TEND
        BCS ta9
        ASL                     ; (0-119: C clear)
        ASL
        BCS ta2
        TAY
        LDA (TB),Y
        LDY #0
        CMP #0
        RTS
ta9:    LDA #TT_END
        RTS
ta2:    JSR tkz                 ; (from the 65th on)
        LDY #0
        LDA (Z3),Y
        RTS
; Z3 = the token TI
tkz:    LDA TI
        ASL
        ASL
        TAY
        LDA #0
        ADC TB+1                ; (C: the next page)
        STA Z3+1
        TYA
        CLC
        ADC TB
        STA Z3
        BCC tkz9
        INC Z3+1
tkz9:   RTS
; the token's a (length or primitive), its text -> XT
tkinfo: JSR tkz
        LDY #1
        LDA (Z3),Y
        STA TKA
        INY
        LDA (Z3),Y
        STA XT
        INY
        LDA (Z3),Y
        STA XT+1
        RTS
; a system name's number
tkid:   JSR tkz
        LDY #3
        LDA (Z3),Y
        RTS
; the token after TI: its type
tknext: INC TI
        JSR tkat
        DEC TI
        RTS
; does A end an expression?
isend:  CMP #TT_END
        BEQ ie1
        CMP #TT_RP
        BEQ ie1
        CMP #TT_RB
        BEQ ie1
        CMP #TT_SEMI
        BEQ ie1
        CMP #TT_COLON
        BEQ ie1
        CMP #TT_DIAM
        BEQ ie1
        CLC
        RTS
ie1:    SEC
        RTS

; ---------------- numbers ----------------
; the number text XT, TKA characters (with the high minus) -> RA
parsenum: LDY #0
        LDX TKA                 ; (a digit alone: at once)
        DEX
        BNE pn0
        LDA (XT),Y
        SEC
        SBC #48
        CMP #10
        BCS pn0
        STA RA
        STY RA+1
        STY RA+2
        STY RA+3
        STY RA+4
        RTS
pn0:    LDX #0
pn1:    CPY TKA
        BEQ pn3
        LDA (XT),Y
        CMP #C_HIMIN
        BNE pn2
        LDA #'-'
pn2:    STA NUMBUF,X
        INX
        INY
        JMP pn1
pn3:    STX SL1
        LDA #<NUMBUF
        STA SP1
        LDA #>NUMBUF
        STA SP1+1
        JMP parsestr
; RA as APL shows it -> NUMBUF/NUMLEN: no trailing zeros, the high minus
fmtnum: JSR fmtlit
        LDX #0
fm1:    CPX NUMLEN
        BEQ fm2
        LDA NUMBUF,X
        CMP #'.'
        BEQ fm3
        INX
        JMP fm1
fm3:    LDX NUMLEN              ; trailing zeros, then the point
fm4:    DEX
        LDA NUMBUF,X
        CMP #'0'
        BEQ fm4
        CMP #'.'
        BEQ fm5
        INX
fm5:    STX NUMLEN
fm2:    LDA NUMBUF
        CMP #'-'
        BNE fm9
        LDA #C_HIMIN
        STA NUMBUF
fm9:    RTS

; ---------------- printing a value AV ----------------
pvalue: JSR widenav             ; (small numbers shown as numbers)
        LDA AV
        STA PV
        LDA AV+1
        STA PV+1
        LDY #0
        LDA (PV),Y
        CMP #2
        BNE pv1
        LDA #C_LBRACE           ; a function: its text in braces
        JSR CHROUT
        JSR pvchars
        LDA #C_RBRACE
        JSR CHROUT
        LDA #13
        JMP CHROUT
pv1:    LDY #1
        LDA (PV),Y
        CMP #2
        BNE lb_1
        JMP pvmat
lb_1:
        LDY #0
        LDA (PV),Y
        BEQ pv2
        JSR pvchars
        LDA #13
        JMP CHROUT
pv2:    JSR pvdata              ; numbers in a row, a space between
        LDA PV
        STA Z0
        LDA PV+1
        STA Z0+1
        JSR cntof
        STA PCNT
        STX PCNT+1
pv3:    LDA PCNT
        ORA PCNT+1
        BEQ pv6
        JSR pvnum
        JSR prnum
        LDA PCNT
        BNE pv4
        DEC PCNT+1
pv4:    DEC PCNT
        LDA PCNT
        ORA PCNT+1
        BEQ pv6
        LDA #32
        JSR CHROUT
        JMP pv3
pv6:    LDA #13
        JMP CHROUT
pvdata: CLC
        LDA PV
        ADC #8
        STA PE
        LDA PV+1
        ADC #0
        STA PE+1
        RTS
pvnum:  LDY #4                  ; the number at PE -> RA, PE on
pvn1:   LDA (PE),Y
        STA RA,Y
        DEY
        BPL pvn1
        CLC
        LDA PE
        ADC #5
        STA PE
        BCC pvn2
        INC PE+1
pvn2:   RTS
prnum:  JSR fmtnum
prbuf:  LDX #0
prn1:   CPX NUMLEN
        BEQ prn2
        LDA NUMBUF,X
        JSR CHROUT
        INX
        JMP prn1
prn2:   RTS
pvchars: JSR pvdata             ; all the characters
        LDY #6
        LDA (PV),Y
        STA PCNT
        INY
        LDA (PV),Y
        STA PCNT+1
pvc1:   LDA PCNT
        ORA PCNT+1
        BEQ pvc9
        LDY #0
        LDA (PE),Y
        JSR CHROUT
        INC PE
        BNE pvc2
        INC PE+1
pvc2:   LDA PCNT
        BNE pvc3
        DEC PCNT+1
pvc3:   DEC PCNT
        JMP pvc1
pvc9:   RTS
; a matrix: rows; numbers in columns as wide as their widest
PWIDN = 81
pvmat:  LDY #2
        LDA (PV),Y
        STA PROWS
        INY
        LDA (PV),Y
        STA PROWS+1
        LDY #4
        LDA (PV),Y
        STA PCOLS
        LDY #0
        LDA (PV),Y
        BEQ pvm1
        ; characters: a row a line
        JSR pvdata
        JSR pvrow0
pvmc1:  LDA PRI
        ORA PRI+1
        BEQ pvm9
        LDX PCOLS
pvmc2:  CPX #0
        BEQ pvmc3
        LDY #0
        LDA (PE),Y
        JSR CHROUT
        INC PE
        BNE pvmc2a
        INC PE+1
pvmc2a: DEX
        JMP pvmc2
pvmc3:  LDA #13
        JSR CHROUT
        JSR pvrowd
        JMP pvmc1
pvm9:   RTS
pvm1:   LDX #PWIDN              ; the widths (the columns from there on: one for all)
        LDA #0
pvm1a:  STA PWID,X
        DEX
        BPL pvm1a
        JSR pvdata
        JSR pvrow0
pvm2:   LDA PRI
        ORA PRI+1
        BEQ pvm4
        LDA #0
        STA PCI
pvm3:   LDA PCI
        CMP PCOLS
        BEQ pvm3b
        JSR pvnum
        JSR fmtnum
        JSR pvcol
        LDA NUMLEN
        CMP PWID,X
        BCC pvm3a
        STA PWID,X
pvm3a:  INC PCI
        JMP pvm3
pvm3b:  JSR pvrowd
        JMP pvm2
pvm4:   JSR pvdata
        JSR pvrow0
pvm5:   LDA PRI
        ORA PRI+1
        BEQ pvm9
        LDA #0
        STA PCI
pvm6:   LDA PCI
        CMP PCOLS
        BEQ pvm8
        JSR pvnum
        JSR fmtnum
        JSR pvcol
        SEC
        LDA PWID,X
        SBC NUMLEN
        TAX
        CPX #0
        BEQ pvm6b
pvm6a:  LDA #32
        JSR CHROUT
        DEX
        BNE pvm6a
pvm6b:  JSR prbuf
        INC PCI
        LDA PCI
        CMP PCOLS
        BEQ pvm8
        LDA #32
        JSR CHROUT
        JMP pvm6
pvm8:   LDA #13
        JSR CHROUT
        JSR pvrowd
        JMP pvm5
pvrow0: LDA PROWS               ; PRI: all the rows
        STA PRI
        LDA PROWS+1
        STA PRI+1
        RTS
pvrowd: LDA PRI                 ; one less
        BNE pvrd1
        DEC PRI+1
pvrd1:  DEC PRI
        RTS
pvcol:  LDX PCI                 ; X: the column's width in PWID
        CPX #PWIDN
        BCC pvco9
        LDX #PWIDN
pvco9:  RTS
