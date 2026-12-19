; ===================================================================
; RUN64 FORTH - step 1, the kernel (docs/FORTH.md): subroutine threaded,
; 16-bit cells. Written for run64 from Forth 2012's word list.
;
; X is the data stack's pointer, always: the stack in the zero page, split
; lo/hi (SLO,X and SHI,X the top, SLO+1,X the one under it), growing down
; from SP0. The 6502's stack is the return stack: a colon word is a list
; of JSRs ending in RTS (a JSR last becomes a JMP), literals and short
; primitives (flag L) are laid down inline.
;
; A header: the link (2 bytes, the header before), the length and flags
; (bit 7 IMMEDIATE, bit 6 hidden while defined, bit 5 inline; bits 0-4 the
; length), the name as typed, an inline word's code length (1 byte), then
; the code. fthbuild.py makes the kernel's headers from the ";@ NAME
; FLAGS" lines (I immediate, L inline) before each word's code.
; ===================================================================
W      = $02          ; scratch pointers
W2     = $04          ; (find: the word's code, its xt)
DP     = $06          ; HERE
LATEST = $08          ; the newest header
W3     = $0A          ; the name in TIB
BASEV  = $0C          ; BASE, a cell (its address is BASE's value)
STATEV = $0E          ; STATE, a cell: 0 interpreting, -1 compiling
TOIN   = $10          ; >IN: the next character of TIB
WST    = $11          ; the word parsed: its start in TIB, its length
WLEN   = $12
DSP    = $13          ; X while the outer interpreter runs
N0     = $14          ; arithmetic: a double N0-N3 (N0 lowest), a divisor N4/N5
N1     = $15
N2     = $16
N3     = $17
N4     = $18
N5     = $19
N6     = $1A
N7     = $1B
LASTJ  = $1C          ; where the last JSR was compiled (hi 0: none)
HFL    = $1E          ; the flags byte of the word found
INL    = $1F          ; its inline length
CNT    = $20
CBY    = $21          ; (cb: Y kept)
; ($22-$29: rt.asm's T and IA, $2A-$2F: room an overflow may write)
SLO    = $30          ; the data stack: 48 cells, $30-$5F the low bytes,
SHI    = $60          ;  $60-$8F the high ones
SP0    = 48
TIB    = BUF          ; the line typed ($0200, 88 characters)
DLIM   = SHKEEP-$F0   ; the dictionary's end, $BF00 (FORTH.md: TIB, PAD later above; SHKEEP the shell's)
SH_ID  = 'H'          ; the shell's letter (KEEP's k_id; docs/SHELL.md)

; BASIC's ROM out, the RAM under it the dictionary's (KERNAL and I/O stay
; in; nothing here calls BASIC); sys_quit puts R6510 back
basout: LDA R6510
        AND #$FE
        STA R6510
        RTS

; ---------------- the session ----------------
cold:   JSR basout
        LDA #<warm
        STA entry+1
        LDA #>warm
        STA entry+2
        LDA FA
        CMP #8
        BCS co1
        LDA #8
co1:    STA SHSELF
        JSR nmset
        JSR shstart             ; KEEP: the shell to go back to
        LDA #<kernend           ; the dictionary as built
        STA DP
        LDA #>kernend
        STA DP+1
        LDA #<zlast
        STA LATEST
        LDA #>zlast
        STA LATEST+1
        LDA #10
        STA BASEV
        LDA #0
        STA BASEV+1
        STA DEFN
        LDA #147
        JSR CHROUT
        JSR rt_prs
        .byte 13,"      **** RUN64 FORTH V0.01 ****",13,13,0
        JSR pfree
        JSR rt_prs
        .byte " A TOY FORTH FOR THE C64",13
        .byte " TYPE HELP FOR HELP",13,0
        JMP reset
; SYS again (the program still in memory): the words kept
warm:   JSR sys_init
        JSR basout
        JSR nmset
        JMP reset
nmset:  LDA #<nmrepl            ; RUN/STOP + RESTORE: a line running: OK;
        STA NMIGO               ;  at the prompt: BYE
        LDA #>nmrepl
        STA NMIGO+1
        LDA #<shquit
        STA NMIQUIT
        LDA #>shquit
        STA NMIQUIT+1
        LDA #$80
        STA NMIRUN
        RTS
; the bytes free: DLIM less HERE
pfree:  LDA #32
        JSR CHROUT
        SEC
        LDA #<DLIM
        SBC DP
        STA N0
        LDA #>DLIM
        SBC DP+1
        STA N1
        JSR pnum
        JSR rt_prs
        .byte " BYTES FREE",13,0
        RTS

nmrepl: JSR basout
; reset: both stacks empty, a word half made dropped, interpreting; OK
reset:  LDX qu_sp
        TXS
        LDA #SP0
        STA DSP
        LDA #0
        STA STATEV
        STA STATEV+1
        LDA DEFN
        BEQ rs1
        LDA OLDDP
        STA DP
        LDA OLDDP+1
        STA DP+1
        LDA OLDLAT
        STA LATEST
        LDA OLDLAT+1
        STA LATEST+1
        LDA #0
        STA DEFN
rs1:
ready:  JSR rt_prs
        .byte "OK",13,0
mloop:  JSR io_fast
        LDA #0
        STA NMIRUN
        JSR getline
        LDA #$80
        STA NMIRUN
        LDA #0
        STA TOIN
        JSR interp
        LDA STATEV
        BEQ ready
        JMP mloop

getline: JSR edwait             ; the line typed (RUN/STOP: the sounds off)
        LDX #0
gl1:    STX GLX
        JSR CHRIN
        LDX GLX
        CMP #13
        BEQ gl2
        CPX #88
        BCS gl1
        STA TIB,X
        INX
        JMP gl1
gl2:    LDA #13                 ; the KERNAL does not echo RETURN
        JSR CHROUT
        LDA #0
        STA TIB,X
        RTS
edscrl: SEC                     ; (edwait's CRSR scrolling: the editor's, step 2)
        RTS

; ---------------- the outer interpreter ----------------
interp: JSR parse
        BEQ ip9
        JSR find
        BCC ipnum
        LDA STATEV
        BEQ ipex
        BIT HFL
        BMI ipex                ; IMMEDIATE: run while compiling too
        JSR compw
        JMP interp
ipex:   LDX DSP
        JSR jw2
        STX DSP
        JSR chkst
        JMP interp
ipnum:  JSR number
        BCC ipund
        LDA STATEV
        BEQ ippush
        JSR complit
        JMP interp
ippush: LDX DSP
        DEX
        LDA N0
        STA SLO,X
        LDA N1
        STA SHI,X
        STX DSP
        JSR chkst
        JMP interp
ipund:  JMP e_undef
ip9:    RTS
jw2:    JMP (W2)
; chkst: the stack's pointer in range (?STACK after each word typed)
chkst:  LDA DSP
        CMP #SP0+1
        BCC ck9
        CMP #$A0
        BCS ck1
        JSR errbeg
        JSR rt_prs
        .byte "STACK EMPTY",0
        JMP abort
ck1:    JSR errbeg
        JSR rt_prs
        .byte "STACK FULL",0
        JMP abort
ck9:    RTS

; parse: the next word of TIB from >IN, split by spaces: WST, WLEN (A, Z
; set when the line has no more); Y only (X is the data stack's)
parse:  LDY TOIN
pa1:    LDA TIB,Y
        BEQ pa8
        JSR isspc
        BNE pa2
        INY
        BNE pa1
pa2:    STY WST
pa3:    INY
        LDA TIB,Y
        BEQ pa4
        JSR isspc
        BNE pa3
pa4:    STY TOIN
        TYA
        SEC
        SBC WST
        STA WLEN
        CLC                     ; W3: the word's first character
        LDA #<TIB
        ADC WST
        STA W3
        LDA #>TIB
        ADC #0
        STA W3+1
        LDA WLEN
        RTS
pa8:    STY TOIN
        LDA #0
        STA WLEN
        RTS
isspc:  CMP #33                 ; Z set for a space (or a control code, SHIFT+SPACE)
        BCC is1
        CMP #160
        RTS
is1:    LDA #0
        RTS

; fold: the case folded: a-z and SHIFT A-Z as A-Z (A, nothing else used)
fold:   CMP #$C1
        BCC fo1
        CMP #$DB
        BCS fo9
        AND #$7F
        RTS
fo1:    CMP #$61
        BCC fo9
        CMP #$7B
        BCS fo9
        AND #$DF
fo9:    RTS

; find: the word at W3 (WLEN) in the dictionary, from the newest: C set,
; W its header, W2 its code (xt), HFL its flags, INL its inline length
find:   LDA LATEST
        STA W
        LDA LATEST+1
        STA W+1
fd1:    LDA W+1
        BEQ fd8
        LDY #2
        LDA (W),Y
        AND #$40                ; hidden: passed over
        BNE fd7
        LDA (W),Y
        AND #$1F
        CMP WLEN
        BNE fd7
        CLC
        LDA W
        ADC #3
        STA W2
        LDA W+1
        ADC #0
        STA W2+1
        LDY #0
fd2:    CPY WLEN
        BEQ fd5
        LDA (W2),Y
        JSR fold
        STA N7
        LDA (W3),Y
        JSR fold
        CMP N7
        BNE fd7
        INY
        BNE fd2
fd5:    LDY #2
        LDA (W),Y
        STA HFL
        CLC
        LDA W2
        ADC WLEN
        STA W2
        BCC fd6
        INC W2+1
fd6:    LDA HFL
        AND #$20
        BEQ fd9
        LDY #0                  ; inline: its length, then the code
        LDA (W2),Y
        STA INL
        INC W2
        BNE fd9
        INC W2+1
fd9:    SEC
        RTS
fd7:    LDY #0
        LDA (W),Y
        PHA
        INY
        LDA (W),Y
        STA W+1
        PLA
        STA W
        JMP fd1
fd8:    CLC
        RTS

; number: the word at W3 as a number in BASE (2012's $ # % first, then
; -; 'C' a character): C set, N0/N1; Y only
number: LDA BASEV
        STA N6
        LDA #0
        STA N0
        STA N1
        STA N3
        LDY #0
        LDA WLEN
        CMP #3
        BNE nm0
        LDA (W3),Y
        CMP #39
        BNE nm0
        LDY #2
        LDA (W3),Y
        CMP #39
        BNE nm0x
        DEY
        LDA (W3),Y
        STA N0
        SEC
        RTS
nm0x:   LDY #0
nm0:    LDA (W3),Y
        LDX #16
        CMP #'$'
        BEQ nmp
        LDX #10
        CMP #'#'
        BEQ nmp
        LDX #2
        CMP #'%'
        BNE nm1
nmp:    STX N6
        INY
nm1:    CPY WLEN
        BEQ nmbad
        LDA (W3),Y
        CMP #'-'
        BNE nm2
        LDA #$80
        STA N3
        INY
        CPY WLEN
        BEQ nmbad
nm2:    LDA (W3),Y
        JSR fold
        JSR digit
        BCC nmbad
        PHA
        JSR mulb
        PLA
        CLC
        ADC N0
        STA N0
        BCC nm3
        INC N1
nm3:    INY
        CPY WLEN
        BNE nm2
        BIT N3
        BPL nm4
        JSR neg01
nm4:    SEC
        RTS
nmbad:  CLC
        RTS
; digit: A a character, C set and A its value when it is a digit below N6
digit:  SEC
        SBC #'0'
        BCC dg8
        CMP #10
        BCC dg1
        CMP #17
        BCC dg8
        SBC #7
dg1:    CMP N6
        BCS dg8
        SEC
        RTS
dg8:    CLC
        RTS
; mulb: N0/N1 times N6 (N2, N4, N5 used)
mulb:   LDA N0
        STA N4
        LDA N1
        STA N5
        LDA #0
        STA N0
        STA N1
        LDA N6
        STA N2
mb1:    LSR N2
        BCC mb2
        CLC
        LDA N0
        ADC N4
        STA N0
        LDA N1
        ADC N5
        STA N1
mb2:    ASL N4
        ROL N5
        LDA N2
        BNE mb1
        RTS

; ---------------- the compiler ----------------
; cb: the byte A at HERE (A and Y kept); ?OUT OF MEMORY at DLIM
cb:     STY CBY
        LDY #0
        STA (DP),Y
        LDY CBY
        INC DP
        BNE cb1
        INC DP+1
cb1:    PHA
        LDA DP+1
        CMP #>DLIM
        BCS cb8
        PLA
        RTS
cb8:    JSR errbeg
        JSR rt_prs
        .byte "OUT OF MEMORY",0
        JMP abort
; compw: the word found compiled: its code inline, or a JSR to it
compw:  LDA HFL
        AND #$20
        BNE cw2
        LDA DP
        STA LASTJ
        LDA DP+1
        STA LASTJ+1
        LDA #$20
        JSR cb
        LDA W2
        JSR cb
        LDA W2+1
        JMP cb
cw2:    LDY #0
cw3:    CPY INL
        BEQ cw9
        LDA (W2),Y
        JSR cb
        INY
        BNE cw3
cw9:    LDA #0
        STA LASTJ+1
        RTS
; complit: N0/N1 as a literal: DEX, LDA #lo, STA SLO,X, LDA #hi, STA SHI,X
complit: LDA #$CA
        JSR cb
        LDA #$A9
        JSR cb
        LDA N0
        JSR cb
        LDA #$95
        JSR cb
        LDA #SLO
        JSR cb
        LDA #$A9
        JSR cb
        LDA N1
        JSR cb
        LDA #$95
        JSR cb
        LDA #SHI
        JSR cb
        LDA #0
        STA LASTJ+1
        RTS
; mkhdr: a header for the next word of the line, flags A; the old HERE
; and LATEST kept (DEFN: an error takes it away again); X kept
mkhdr:  STA N7
        JSR parse
        BNE mh1
        JSR errbeg
        JSR rt_prs
        .byte "NAME MISSING",0
        JMP abort
mh1:    CMP #32
        BCC mh2
        JMP e_undef
mh2:    LDA DP
        STA OLDDP
        LDA DP+1
        STA OLDDP+1
        LDA LATEST
        STA OLDLAT
        LDA LATEST+1
        STA OLDLAT+1
        LDA #1
        STA DEFN
        LDA LATEST
        JSR cb
        LDA LATEST+1
        JSR cb
        LDA WLEN
        ORA N7
        JSR cb
        LDY #0
mh3:    LDA (W3),Y
        JSR cb
        INY
        CPY WLEN
        BNE mh3
        LDA OLDDP
        STA LATEST
        LDA OLDDP+1
        STA LATEST+1
        RTS

; ---------------- errors (BASIC's way: ?TEXT) ----------------
; errbeg: a new line when the cursor is not at its start, then "?"
errbeg: SEC
        JSR PLOT
        TYA
        BEQ eb1
        LDA #13
        JSR CHROUT
eb1:    LDA #'?'
        JMP CHROUT
e_undef: JSR errbeg
        JSR rt_prs
        .byte "UNDEFINED WORD ",0
        LDY #0
eu1:    CPY WLEN
        BEQ abort
        LDA (W3),Y
        JSR CHROUT
        INY
        BNE eu1
abort:  LDA #13
        JSR CHROUT
        JMP reset
e_conly: JSR errbeg
        JSR rt_prs
        .byte "COMPILE ONLY",0
        JMP abort
e_div:  JSR errbeg
        JSR rt_prs
        .byte "DIVISION BY ZERO",0
        JMP abort

; ---------------- numbers out ----------------
; pnum: N0/N1 unsigned in BASE (N0, N1 lost; Y used; X kept)
pnum:   LDA BASEV
        CMP #2
        BCC pn0
        CMP #37
        BCC pn00
pn0:    LDA #10
        STA BASEV
pn00:   LDA #0
        STA CNT
pn1:    LDA #0
        LDY #16
pn2:    ASL N0
        ROL N1
        ROL A
        CMP BASEV
        BCC pn3
        SBC BASEV
        INC N0
pn3:    DEY
        BNE pn2
        PHA
        INC CNT
        LDA N0
        ORA N1
        BNE pn1
pn4:    PLA
        CMP #10
        BCC pn5
        ADC #6
pn5:    ADC #'0'
        JSR CHROUT
        DEC CNT
        BNE pn4
        RTS
; sprint: N0/N1 signed, then a space
sprint: LDA N1
        BPL sp1
        LDA #'-'
        JSR CHROUT
        JSR neg01
sp1:    JSR pnum
        LDA #32
        JMP CHROUT

; ---------------- arithmetic's helpers (on N0-N5) ----------------
neg01:  SEC
        LDA #0
        SBC N0
        STA N0
        LDA #0
        SBC N1
        STA N1
        RTS
neg23:  SEC
        LDA #0
        SBC N2
        STA N2
        LDA #0
        SBC N3
        STA N3
        RTS
neg45:  SEC
        LDA #0
        SBC N4
        STA N4
        LDA #0
        SBC N5
        STA N5
        RTS
dneg:   JSR neg01               ; N0-N3 negated: the low cell, then the
        LDA N0                  ;  high one less the borrow
        ORA N1
        BEQ dn1
        LDA N2
        EOR #$FF
        STA N2
        LDA N3
        EOR #$FF
        STA N3
        RTS
dn1:    JMP neg23
; umul: N0/N1 times N4/N5, unsigned, the product in N0-N3
umul:   LDA #0
        STA N2
        STA N3
        LDY #16
um1:    LDA N0
        LSR A
        BCC um2
        CLC
        LDA N2
        ADC N4
        STA N2
        LDA N3
        ADC N5
        STA N3
um2:    ROR N3
        ROR N2
        ROR N1
        ROR N0
        DEY
        BNE um1
        RTS
; smul: the same signed
smul:   LDA N1
        EOR N5
        STA SGN
        BIT N1
        BPL sm1
        JSR neg01
sm1:    BIT N5
        BPL sm2
        JSR neg45
sm2:    JSR umul
        BIT SGN
        BPL sm3
        JSR dneg
sm3:    RTS
; udiv: N0-N3 by N4/N5, unsigned: the quotient N0/N1, the remainder N2/N3
udiv:   LDA N4
        ORA N5
        BNE ud0
        JMP e_div
ud0:    LDY #16
ud1:    ASL N0
        ROL N1
        ROL N2
        ROL N3
        BCS ud2
        LDA N2
        CMP N4
        LDA N3
        SBC N5
        BCC ud3
ud2:    LDA N2
        SBC N4
        STA N2
        LDA N3
        SBC N5
        STA N3
        INC N0
ud3:    DEY
        BNE ud1
        RTS
; smrem: N0-N3 by N4/N5, symmetric (the quotient towards 0, the
; remainder the dividend's sign): as udiv; SGN the quotient's sign,
; SGN2 the dividend's, N6/N7 the divisor as it was
smrem:  LDA N4
        STA N6
        LDA N5
        STA N7
        EOR N3
        STA SGN
        LDA N3
        STA SGN2
        BPL sr1
        JSR dneg
sr1:    BIT N5
        BPL sr2
        JSR neg45
sr2:    JSR udiv
        BIT SGN
        BPL sr3
        JSR neg01
sr3:    BIT SGN2
        BPL sr4
        JSR neg23
sr4:    RTS
; fmmod: floored (towards minus infinity): from smrem, one less and the
; divisor added when the remainder is not 0 and the signs differ
fmmod:  JSR smrem
        BIT SGN
        BPL fm9
        LDA N2
        ORA N3
        BEQ fm9
        LDA N0
        BNE fm1
        DEC N1
fm1:    DEC N0
        CLC
        LDA N2
        ADC N6
        STA N2
        LDA N3
        ADC N7
        STA N3
fm9:    RTS
; ld2: N0/N1 = the second cell (SLO+1,X), N4/N5 = the top; the double's
; high cell N2/N3 its sign
ld2:    LDA SLO,X
        STA N4
        LDA SHI,X
        STA N5
        LDA SLO+1,X
        STA N0
        LDA SHI+1,X
        STA N1
sx23:   LDA #0
        BIT N1
        BPL sx1
        LDA #$FF
sx1:    STA N2
        STA N3
        RTS
; ld3: a double (SLO+2,X low, SLO+1,X high) in N0-N3, the top in N4/N5
ld3:    LDA SLO,X
        STA N4
        LDA SHI,X
        STA N5
        LDA SLO+2,X
        STA N0
        LDA SHI+2,X
        STA N1
        LDA SLO+1,X
        STA N2
        LDA SHI+1,X
        STA N3
        RTS
; st2: the remainder N2/N3 as the second cell, the quotient N0/N1 the top
st2:    LDA N2
        STA SLO+1,X
        LDA N3
        STA SHI+1,X
st1:    LDA N0
        STA SLO,X
        LDA N1
        STA SHI,X
        RTS
; flags: true or false as the top (2: the two cells become one)
pt2:    INX
ptrue:  LDA #$FF
        STA SLO,X
        STA SHI,X
        RTS
pf2:    INX
pfalse: LDA #0
        STA SLO,X
        STA SHI,X
        RTS
; scmp: N set when the second is less than the top (signed)
scmp:   LDA SLO+1,X
        CMP SLO,X
        LDA SHI+1,X
        SBC SHI,X
        BVC sc1
        EOR #$80
sc1:    RTS
; cinl: the inline code after the JSR laid down (compile only): its length
; first; the caller's caller gets the RTS
cinl:   LDA STATEV
        BNE ci1
        JMP e_conly
ci1:    PLA
        STA W
        PLA
        STA W+1
        LDY #1                  ; (W),1 the length, the code after it
        LDA (W),Y
        CLC
        ADC #2
        STA INL
        INY
ci2:    LDA (W),Y
        JSR cb
        INY
        CPY INL
        BNE ci2
        LDA #0
        STA LASTJ+1
        RTS

; ===================================================================
; the words (the newest last: WORDS shows them from the end)
; ===================================================================
;@ DUP L
w_dup:  DEX
        LDA SLO+1,X
        STA SLO,X
        LDA SHI+1,X
        STA SHI,X
        RTS
;@ DROP L
w_drop: INX
        RTS
;@ SWAP L
w_swap: LDA SLO,X
        LDY SLO+1,X
        STA SLO+1,X
        STY SLO,X
        LDA SHI,X
        LDY SHI+1,X
        STA SHI+1,X
        STY SHI,X
        RTS
;@ OVER L
w_over: DEX
        LDA SLO+2,X
        STA SLO,X
        LDA SHI+2,X
        STA SHI,X
        RTS
;@ NIP L
w_nip:  LDA SLO,X
        STA SLO+1,X
        LDA SHI,X
        STA SHI+1,X
        INX
        RTS
;@ ROT
w_rot:  LDY SLO+2,X
        LDA SLO+1,X
        STA SLO+2,X
        LDA SLO,X
        STA SLO+1,X
        STY SLO,X
        LDY SHI+2,X
        LDA SHI+1,X
        STA SHI+2,X
        LDA SHI,X
        STA SHI+1,X
        STY SHI,X
        RTS
;@ -ROT
w_mrot: LDY SLO,X
        LDA SLO+1,X
        STA SLO,X
        LDA SLO+2,X
        STA SLO+1,X
        STY SLO+2,X
        LDY SHI,X
        LDA SHI+1,X
        STA SHI,X
        LDA SHI+2,X
        STA SHI+1,X
        STY SHI+2,X
        RTS
;@ TUCK
w_tuck: JSR w_swap
        JMP w_over
;@ ?DUP
w_qdup: LDA SLO,X
        ORA SHI,X
        BEQ qd9
        JMP w_dup
qd9:    RTS
;@ 2DUP
w_2dup: JSR w_over
        JMP w_over
;@ 2DROP L
w_2drop: INX
        INX
        RTS
;@ 2SWAP
w_2swap: LDA SLO,X
        LDY SLO+2,X
        STA SLO+2,X
        STY SLO,X
        LDA SHI,X
        LDY SHI+2,X
        STA SHI+2,X
        STY SHI,X
        LDA SLO+1,X
        LDY SLO+3,X
        STA SLO+3,X
        STY SLO+1,X
        LDA SHI+1,X
        LDY SHI+3,X
        STA SHI+3,X
        STY SHI+1,X
        RTS
;@ 2OVER
w_2over: DEX
        DEX
        LDA SLO+5,X
        STA SLO+1,X
        LDA SHI+5,X
        STA SHI+1,X
        LDA SLO+4,X
        STA SLO,X
        LDA SHI+4,X
        STA SHI,X
        RTS
;@ PICK
w_pick: TXA
        SEC
        ADC SLO,X
        TAY
        LDA SLO,Y
        STA SLO,X
        LDA SHI,Y
        STA SHI,X
        RTS
;@ DEPTH
w_depth: STX N0
        LDA #SP0
        SEC
        SBC N0
        DEX
        STA SLO,X
        LDA #0
        SBC #0
        STA SHI,X
        RTS
;@ >R I
w_tor:  JSR cinl
        .byte ztr1-ztr0
ztr0:   LDA SHI,X
        PHA
        LDA SLO,X
        PHA
        INX
ztr1:
;@ R> I
w_rfrom: JSR cinl
        .byte zrf1-zrf0
zrf0:   DEX
        PLA
        STA SLO,X
        PLA
        STA SHI,X
zrf1:
;@ R@ I
w_rfetch: JSR cinl
        .byte zrr1-zrr0
zrr0:   DEX
        PLA
        STA SLO,X
        PLA
        STA SHI,X
        PHA
        LDA SLO,X
        PHA
zrr1:
;@ + L
w_plus: CLC
        LDA SLO,X
        ADC SLO+1,X
        STA SLO+1,X
        LDA SHI,X
        ADC SHI+1,X
        STA SHI+1,X
        INX
        RTS
;@ - L
w_minus: SEC
        LDA SLO+1,X
        SBC SLO,X
        STA SLO+1,X
        LDA SHI+1,X
        SBC SHI,X
        STA SHI+1,X
        INX
        RTS
;@ 1+ L
w_1plus: INC SLO,X
        BNE i1p
        INC SHI,X
i1p:    RTS
;@ 1- L
w_1minus: LDA SLO,X
        BNE i1m
        DEC SHI,X
i1m:    DEC SLO,X
        RTS
;@ 2* L
w_2star: ASL SLO,X
        ROL SHI,X
        RTS
;@ 2/ L
w_2slash: LDA SHI,X
        CMP #$80
        ROR SHI,X
        ROR SLO,X
        RTS
;@ NEGATE L
w_negate: SEC
        LDA #0
        SBC SLO,X
        STA SLO,X
        LDA #0
        SBC SHI,X
        STA SHI,X
        RTS
;@ ABS
w_abs:  LDA SHI,X
        BPL ab9
        JMP w_negate
ab9:    RTS
;@ AND L
w_and:  LDA SLO,X
        AND SLO+1,X
        STA SLO+1,X
        LDA SHI,X
        AND SHI+1,X
        STA SHI+1,X
        INX
        RTS
;@ OR L
w_or:   LDA SLO,X
        ORA SLO+1,X
        STA SLO+1,X
        LDA SHI,X
        ORA SHI+1,X
        STA SHI+1,X
        INX
        RTS
;@ XOR L
w_xor:  LDA SLO,X
        EOR SLO+1,X
        STA SLO+1,X
        LDA SHI,X
        EOR SHI+1,X
        STA SHI+1,X
        INX
        RTS
;@ INVERT L
w_invert: LDA SLO,X
        EOR #$FF
        STA SLO,X
        LDA SHI,X
        EOR #$FF
        STA SHI,X
        RTS
;@ LSHIFT
w_lshift: LDA SHI,X
        BNE shz
        LDA SLO,X
        CMP #16
        BCS shz
        TAY
        INX
ls1:    DEY
        BMI ls9
        ASL SLO,X
        ROL SHI,X
        JMP ls1
ls9:    RTS
shz:    JMP pf2
;@ RSHIFT
w_rshift: LDA SHI,X
        BNE shz
        LDA SLO,X
        CMP #16
        BCS shz
        TAY
        INX
rs2:    DEY
        BMI ls9
        LSR SHI,X
        ROR SLO,X
        JMP rs2
;@ *
w_star: JSR ld2
        JSR umul
        INX
        JMP st1
;@ UM*
w_umstar: JSR ld2
        JSR umul
        LDA N0
        STA SLO+1,X
        LDA N1
        STA SHI+1,X
        LDA N2
        STA SLO,X
        LDA N3
        STA SHI,X
        RTS
;@ M*
w_mstar: JSR ld2
        JSR smul
        LDA N0
        STA SLO+1,X
        LDA N1
        STA SHI+1,X
        LDA N2
        STA SLO,X
        LDA N3
        STA SHI,X
        RTS
;@ UM/MOD
w_ummod: JSR ld3
        JSR udiv
        INX
        JMP st2
;@ SM/REM
w_smrem: JSR ld3
        JSR smrem
        INX
        JMP st2
;@ FM/MOD
w_fmmod: JSR ld3
        JSR fmmod
        INX
        JMP st2
;@ /MOD
w_slmod: JSR ld2
        JSR smrem
        JMP st2
;@ /
w_slash: JSR w_slmod
        JMP w_nip
;@ MOD
w_mod:  JSR w_slmod
        INX
        RTS
;@ */MOD
w_ssmod: LDA SLO+1,X            ; n1 n2 n3: n1 times n2, a double, by n3
        STA N4
        LDA SHI+1,X
        STA N5
        LDA SLO+2,X
        STA N0
        LDA SHI+2,X
        STA N1
        JSR smul
        LDA SLO,X
        STA N4
        LDA SHI,X
        STA N5
        JSR smrem
        INX
        JMP st2
;@ */
w_ssl:  JSR w_ssmod
        JMP w_nip
;@ S>D
w_stod: DEX
        LDA #0
        LDY SHI+1,X
        BPL sd1
        LDA #$FF
sd1:    STA SLO,X
        STA SHI,X
        RTS
;@ MIN
w_min:  JSR scmp
        BMI mn1
        JMP w_nip
mn1:    INX
        RTS
;@ MAX
w_max:  JSR scmp
        BPL mn1
        JMP w_nip
;@ =
w_eq:   LDA SLO,X
        CMP SLO+1,X
        BNE eq8
        LDA SHI,X
        CMP SHI+1,X
        BNE eq8
        JMP pt2
eq8:    JMP pf2
;@ <>
w_ne:   LDA SLO,X
        CMP SLO+1,X
        BNE ne8
        LDA SHI,X
        CMP SHI+1,X
        BNE ne8
        JMP pf2
ne8:    JMP pt2
;@ <
w_lt:   JSR scmp
        BPL lt8
        JMP pt2
lt8:    JMP pf2
;@ >
w_gt:   LDA SLO,X
        CMP SLO+1,X
        LDA SHI,X
        SBC SHI+1,X
        BVC gt1
        EOR #$80
gt1:    BPL lt8
        JMP pt2
;@ U<
w_ult:  LDA SLO+1,X
        CMP SLO,X
        LDA SHI+1,X
        SBC SHI,X
        BCS lt8
        JMP pt2
;@ U>
w_ugt:  LDA SLO,X
        CMP SLO+1,X
        LDA SHI,X
        SBC SHI+1,X
        BCS lt8
        JMP pt2
;@ 0=
w_0eq:  LDA SLO,X
        ORA SHI,X
        BEQ z1
        JMP pfalse
z1:     JMP ptrue
;@ 0<>
w_0ne:  LDA SLO,X
        ORA SHI,X
        BEQ z2
        JMP ptrue
z2:     JMP pfalse
;@ 0<
w_0lt:  LDA SHI,X
        BMI z1
        JMP pfalse
;@ 0>
w_0gt:  LDA SHI,X
        BMI z2
        ORA SLO,X
        BEQ z2
        JMP ptrue
;@ TRUE L
w_true: DEX
        LDA #$FF
        STA SLO,X
        STA SHI,X
        RTS
;@ FALSE L
w_false: DEX
        LDA #0
        STA SLO,X
        STA SHI,X
        RTS
;@ BL L
w_bl:   DEX
        LDA #32
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
;@ @ L
w_fetch: LDA SLO,X
        STA W
        LDA SHI,X
        STA W+1
        LDY #0
        LDA (W),Y
        STA SLO,X
        INY
        LDA (W),Y
        STA SHI,X
        RTS
;@ ! L
w_store: LDA SLO,X
        STA W
        LDA SHI,X
        STA W+1
        LDY #0
        LDA SLO+1,X
        STA (W),Y
        INY
        LDA SHI+1,X
        STA (W),Y
        INX
        INX
        RTS
;@ C@ L
w_cfetch: LDA SLO,X
        STA W
        LDA SHI,X
        STA W+1
        LDY #0
        LDA (W),Y
        STA SLO,X
        STY SHI,X
        RTS
;@ C! L
w_cstore: LDA SLO,X
        STA W
        LDA SHI,X
        STA W+1
        LDY #0
        LDA SLO+1,X
        STA (W),Y
        INX
        INX
        RTS
;@ +!
w_pstore: LDA SLO,X
        STA W
        LDA SHI,X
        STA W+1
        LDY #0
        CLC
        LDA (W),Y
        ADC SLO+1,X
        STA (W),Y
        INY
        LDA (W),Y
        ADC SHI+1,X
        STA (W),Y
        INX
        INX
        RTS
;@ CELLS L
w_cells: ASL SLO,X
        ROL SHI,X
        RTS
;@ CELL+ L
w_cellp: CLC
        LDA SLO,X
        ADC #2
        STA SLO,X
        BCC cp1
        INC SHI,X
cp1:    RTS
;@ CHARS L
w_chars: RTS
;@ CHAR+ L
w_charp: INC SLO,X
        BNE chp1
        INC SHI,X
chp1:   RTS
;@ HERE
w_here: DEX
        LDA DP
        STA SLO,X
        LDA DP+1
        STA SHI,X
        RTS
;@ ALLOT
w_allot: CLC
        LDA DP
        ADC SLO,X
        STA N0
        LDA DP+1
        ADC SHI,X
        CMP #>DLIM
        BCC al1
        JMP cb8
al1:    STA DP+1
        LDA N0
        STA DP
        INX
        RTS
;@ ,
w_comma: LDA SLO,X
        JSR cb
        LDA SHI,X
        JSR cb
        INX
        RTS
;@ C,
w_ccomma: LDA SLO,X
        JSR cb
        INX
        RTS
;@ BASE L
w_base: DEX
        LDA #BASEV
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
;@ STATE L
w_state: DEX
        LDA #STATEV
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
;@ HEX
w_hex:  LDA #16
        STA BASEV
        LDA #0
        STA BASEV+1
        RTS
;@ DECIMAL
w_decimal: LDA #10
        STA BASEV
        LDA #0
        STA BASEV+1
        RTS
;@ EMIT
w_emit: LDA SLO,X
        INX
        JMP CHROUT
;@ CR
w_cr:   LDA #13
        JMP CHROUT
;@ SPACE
w_space: LDA #32
        JMP CHROUT
;@ SPACES
w_spaces: LDA SHI,X
        BMI spc9
        LDA SLO,X
        STA N0
        LDA SHI,X
        STA N1
spc1:   LDA N0
        ORA N1
        BEQ spc9
        LDA #32
        JSR CHROUT
        LDA N0
        BNE spc2
        DEC N1
spc2:   DEC N0
        JMP spc1
spc9:   INX
        RTS
;@ TYPE
w_type: LDA SLO+1,X
        STA W
        LDA SHI+1,X
        STA W+1
        LDA SLO,X
        STA N0
        LDA SHI,X
        STA N1
        INX
        INX
        LDY #0
ty1:    LDA N0
        ORA N1
        BEQ ty9
        LDA (W),Y
        JSR CHROUT
        INC W
        BNE ty2
        INC W+1
ty2:    LDA N0
        BNE ty3
        DEC N1
ty3:    DEC N0
        JMP ty1
ty9:    RTS
;@ .
w_dot:  LDA SLO,X
        STA N0
        LDA SHI,X
        STA N1
        INX
        JMP sprint
;@ U.
w_udot: LDA SLO,X
        STA N0
        LDA SHI,X
        STA N1
        INX
        JSR pnum
        LDA #32
        JMP CHROUT
;@ .S
w_dots: STX N2                  ; <depth> then the cells, the oldest first
        LDA #'<'
        JSR CHROUT
        SEC
        LDA #SP0
        SBC N2
        STA N0
        LDA #0
        SBC #0
        STA N1
        BPL ds0
        JSR neg01
        LDA #'-'
        JSR CHROUT
ds0:    JSR pnum
        LDA #'>'
        JSR CHROUT
        LDA #32
        JSR CHROUT
        LDY #SP0
ds1:    DEY
        CPY N2
        BCC ds9
        BMI ds9
        LDA SLO,Y
        STA N0
        LDA SHI,Y
        STA N1
        TYA
        PHA
        LDA N2
        PHA
        JSR sprint
        PLA
        STA N2
        PLA
        TAY
        JMP ds1
ds9:    RTS
;@ KEY
w_key:  STX CNT
ky1:    JSR GETIN
        CMP #0
        BEQ ky1
        LDX CNT
        DEX
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
;@ EXECUTE
w_execute: LDA SLO,X
        STA W
        LDA SHI,X
        STA W+1
        INX
        JMP (W)
;@ '
w_tick: JSR parse
        BNE tk1
        JMP mh1n
tk1:    JSR find
        BCS tk2
        JMP e_undef
tk2:    DEX
        LDA W2
        STA SLO,X
        LDA W2+1
        STA SHI,X
        RTS
mh1n:   JSR errbeg
        JSR rt_prs
        .byte "NAME MISSING",0
        JMP abort
;@ :
w_colon: LDA #$40               ; hidden until ;
        JSR mkhdr
        LDA #$FF
        STA STATEV
        STA STATEV+1
        LDA #0
        STA LASTJ+1
        RTS
;@ ; I
w_semi: LDA STATEV
        BNE se1
        JMP e_conly
se1:    LDA LASTJ+1             ; a JSR last: a JMP instead (its RTS ends us)
        BEQ se3
        CLC
        LDA LASTJ
        ADC #3
        CMP DP
        BNE se3
        LDA LASTJ+1
        ADC #0
        CMP DP+1
        BNE se3
        LDY #0
        LDA #$4C
        STA (LASTJ),Y
        JMP se4
se3:    LDA #$60
        JSR cb
se4:    LDY #2
        LDA (LATEST),Y
        AND #$BF
        STA (LATEST),Y
        LDA #0
        STA STATEV
        STA STATEV+1
        STA DEFN
        STA LASTJ+1
        RTS
;@ CONSTANT
w_constant: CPX #SP0
        BCC cn1
        JMP ck0
cn1:    LDA #$20                ; inline: its literal laid down where used
        JSR mkhdr
        LDA #9
        JSR cb
        LDA SLO,X
        STA N0
        LDA SHI,X
        STA N1
        INX
        JSR complit
        LDA #$60
        JSR cb
        LDA #0
        STA DEFN
        RTS
ck0:    JSR errbeg
        JSR rt_prs
        .byte "STACK EMPTY",0
        JMP abort
;@ VARIABLE
w_variable: LDA #$20            ; inline: its address a literal, the cell after the RTS
        JSR mkhdr
        LDA #9
        JSR cb
        CLC
        LDA DP
        ADC #10
        STA N0
        LDA DP+1
        ADC #0
        STA N1
        JSR complit
        LDA #$60
        JSR cb
        LDA #0
        JSR cb
        JSR cb
        STA DEFN
        RTS
;@ IMMEDIATE
w_immediate: LDY #2
        LDA (LATEST),Y
        ORA #$80
        STA (LATEST),Y
        RTS
;@ [ I
w_lbrack: LDA #0
        STA STATEV
        STA STATEV+1
        RTS
;@ ]
w_rbrack: LDA #$FF
        STA STATEV
        STA STATEV+1
        RTS
;@ LITERAL I
w_literal: LDA STATEV
        BNE li1
        JMP e_conly
li1:    LDA SLO,X
        STA N0
        LDA SHI,X
        STA N1
        INX
        JMP complit
;@ ( I
w_paren: LDY TOIN
pr1:    LDA TIB,Y
        BEQ pr9
        INY
        CMP #')'
        BNE pr1
pr9:    STY TOIN
        RTS
;@ \ I
w_bslash: LDY TOIN
bs1:    LDA TIB,Y
        BEQ bs9
        INY
        BNE bs1
bs9:    STY TOIN
        RTS
;@ EXIT I
w_exit: LDA STATEV              ; in a definition: its end here; at the
        BEQ w_bye               ;  prompt: BYE
        LDA #$60
        JSR cb
        LDA #0
        STA LASTJ+1
        RTS
;@ QUIT I
w_quit: LDA STATEV              ; in a definition: back to OK, the data
        BEQ w_bye               ;  stack kept; at the prompt: BYE
        LDA #<quitrt
        STA W2
        LDA #>quitrt
        STA W2+1
        LDA #0
        STA HFL
        JMP compw
quitrt: STX DSP
        LDX qu_sp
        TXS
        LDA #0
        STA STATEV
        STA STATEV+1
        JMP ready
;@ BYE
w_bye:  JMP shquit
;@ WORDS
w_words: STX DSP
        LDA LATEST
        STA W
        LDA LATEST+1
        STA W+1
wd1:    LDA W+1
        BEQ wd9
        LDY #2
        LDA (W),Y
        AND #$40
        BNE wd5
        LDA (W),Y
        AND #$1F
        STA CNT
        SEC                     ; a new line when the name would not fit
        JSR PLOT
        TYA
        BEQ wd2
        SEC
        ADC CNT
        CMP #40
        BCC wd2
        LDA #13
        JSR CHROUT
        JSR more
        BEQ wd9
wd2:    LDY #3
wd3:    LDA (W),Y
        JSR CHROUT
        INY
        DEC CNT
        BNE wd3
        LDA #32
        JSR CHROUT
wd5:    LDY #0
        LDA (W),Y
        PHA
        INY
        LDA (W),Y
        STA W+1
        PLA
        STA W
        JMP wd1
wd9:    LDA #13
        JSR CHROUT
        LDX DSP
        RTS
;@ HELP
w_help: JSR rt_prs
        .byte " TYPE WORDS TO SEE THEM ALL",13
        .byte " 2 3 + .  PRINTS 5   .S SHOWS THE STACK",13
        .byte " : SQUARE DUP * ;  DEFINES A WORD",13
        .byte " 5 CONSTANT FIVE  VARIABLE V  3 V !  V @",13
        .byte " HEX DECIMAL  $FF #10 %101 ",39,"A",39," -7",13
        .byte " ( A COMMENT )  \ TO THE LINE'S END",13
        .byte " BYE: BACK TO THE SHELL",13,0
        RTS
;@END

; the F keys (fkwait): F7 HELP; the rest step 2's (RUN, DIR, LIST, LOAD, SAVE)
fkeys:  .word fk0,fk0,fk0,fk0,fk0,fk0,fk7,fk0
fk0:    .byte 0
fk7:    .byte "HELP",13,0
shname: .byte "FORTH.R64"
shname_end:
SHNLEN = shname_end-shname
proghdr:
; variables (not in the zero page)
GLX:    .res 1
DEFN:   .res 1                ; 1: a word being defined (OLDDP, OLDLAT: before it)
OLDDP:  .res 2
OLDLAT: .res 2
SGN:    .res 1
SGN2:   .res 1
kernend:
