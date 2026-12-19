; ===================================================================
; RUN64 FORTH - steps 1 and 2 (docs/FORTH.md): subroutine threaded,
; 16-bit cells. Written for run64 from Forth 2012's word list. Step 2: the
; control words, CREATE DOES>, strings, SEE FORGET, the editor (comp.asm's
; numbered lines: EDIT LIST RUN), LOAD SAVE INCLUDE through the file API.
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
; ($22-$29: rt.asm's T and IA)
XS     = $2A          ; the runtime's: X kept (I, J, LOOP), a pointer, scratch
R0     = $2B
R2     = $2D
; comp.asm's names for its editor's routines, on FORTH's scratch bytes
; (they run between lines, never inside a word)
TP     = $14          ; (N0/N1) the line typed, after its number
Z1     = $16          ; (N2/N3) a line of the source
Z2     = $18          ; (N4/N5)
Z3     = $1A          ; (N6/N7)
MS     = $02          ; (W, W2, W3) deline's and insgap's copy
MD     = $04
MC     = $0A
STKEY  = $91          ; $7F while RUN/STOP is held (the IRQ's keyboard scan)
SLO    = $30          ; the data stack: 48 cells, $30-$5F the low bytes,
SHI    = $60          ;  $60-$8F the high ones
SP0    = 48
TIB    = BUF          ; the line typed ($0200, 88 characters)
SRC    = $9800        ; the source (comp.asm's lines: length, number, text, 0)
SRCTOP = SHKEEP-$F0   ;  up to $BF00 (SHKEEP the shell's)
FREETOP = SRCTOP
DLIM   = SRC          ; the dictionary's end
INCBUF = SRCTOP       ; INCLUDE's buffer, $BF00-$BFEF
INCBN  = $F0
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
        STA DEV
        JSR nmset
        LDA #0
        STA RUNF                ; (getargs': /R)
        STA FNLEN
        STA CURLEN              ; no file yet
        STA SRC                 ; no source
        STA C15
        STA RMKF                ; no program's mark
        STA EDM                 ; the OK prompt
        STA DEFN
        STA STATEV
        STA STATEV+1
        STA SRUN
        STA INCF
        STA BASEV+1
        JSR shstart             ; KEEP: the shell to go back to
        JSR getargs             ; BUF and COUNT, before anything uses them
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
        LDA #147
        JSR CHROUT
        JSR rt_prs
        .byte 13,"      **** RUN64 FORTH V0.01 ****",13,13,0
        JSR pfree
        JSR rt_prs
        .byte " A TOY FORTH FOR THE C64",13
        .byte " TYPE HELP FOR HELP",13,0
        JSR keyhelp
        LDA FNLEN               ; FORTH NAME /R: loaded, and run with /R
        BEQ co9
        JSR fk4set
        LDA #<lnamed
        LDX #>lnamed
        JSR edcall
        BCS co9
        LDA RUNF
        BEQ co9
        LDA #SP0
        STA DSP
        TAX
        JSR w_run
co9:    JMP reset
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
; the bytes free: the dictionary's (DLIM less HERE), the source's
pfree:  LDA #32
        JSR CHROUT
        SEC
        LDA #<DLIM
        SBC DP
        PHA
        LDA #>DLIM
        SBC DP+1
        TAX
        PLA
        JSR rt_pru
        JSR rt_prs
        .byte " BYTES FREE, ",0
        JSR srcend
        CLC                     ; (the borrow takes the source's last 0 off)
        LDA #<FREETOP
        SBC Z2
        PHA
        LDA #>FREETOP
        SBC Z2+1
        TAX
        PLA
        JSR rt_pru
        JSR rt_prs
        .byte " FOR SOURCE",13,0
        RTS
; the function keys (fkwait): F1 RUN, F2 DIR, F3 LIST, F4 EDIT (in the
; editor: OK), F5 LOAD ", F7 HELP, F8 SAVE (F6: MAKE, step 4)
keyhelp: JSR rt_prs
        .byte " F1 RUN F3 LIST F4 EDIT F5 LOAD F8 SAVE",13,0
        RTS
fk4set: LDA #<fk4               ; F4 as the prompt is: EDIT at OK, OK in the editor
        LDY #>fk4
        BIT EDM
        BPL fs1
        LDA #<fk4o
        LDY #>fk4o
fs1:    STA fkeys+6
        STY fkeys+7
        RTS

nmrepl: JSR basout
; reset: both stacks empty, a word half made dropped, interpreting, the
; files closed; the prompt
reset:  LDX qu_sp
        TXS
        LDA #SP0
        STA DSP
        LDA #0
        STA STATEV
        STA STATEV+1
        STA SRUN
        STA LDEP
        LDA DEFN
        BEQ rrs1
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
rrs1:    LDA INCF                ; INCLUDE's file closed
        BEQ rrs2
        JSR incend
rrs2:    JSR rt_fend             ; LOAD's or SAVE's (an error in them)
        LDA C15
        BEQ rrs3
        JSR CLALL
        LDA #0
        STA C15
rrs3:    JSR fk4set
ready:  BIT EDM
        BMI rd1
        JSR rt_prs
        .byte "OK",13,0
        JMP mloop
rd1:    JSR rt_prs
        .byte "EDIT",13,0
mloop:  JSR io_fast
        LDA #0
        STA NMIRUN
        JSR getline
        LDA #$80
        STA NMIRUN
        LDA #0
        STA TOIN
        BIT EDM                 ; the editor: a numbered line stored
        BPL ml1
        JSR edtry
        BCS mloop
ml1:    JSR interp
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
; edscrl (edwait's): the listing scrolled with CRSR on the top or bottom
; row, in the editor only (comp.asm's, edscr2)
edscrl: BIT EDM
        BPL esc1
        JMP edscr2
esc1:   SEC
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
fmb1:    LSR N2
        BCC fmb2
        CLC
        LDA N0
        ADC N4
        STA N0
        LDA N1
        ADC N5
        STA N1
fmb2:    ASL N4
        ROL N5
        LDA N2
        BNE fmb1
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
abort:  BIT SRUN                ; RUN: the source's line
        BPL ab1
        JSR rt_prs
        .byte " IN ",0
        LDA RUNL
        LDX RUNL+1
        JSR rt_pru
ab1:    LDA INCF                ; INCLUDE: the file's name and line
        BEQ ab3
        JSR rt_prs
        .byte " IN ",0
        LDY #0
ab2:    LDA FNAME,Y
        JSR CHROUT
        INY
        CPY FNLEN
        BNE ab2
        LDA #32
        JSR CHROUT
        LDA INCL
        LDX INCL+1
        JSR rt_pru
ab3:    LDA #13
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
; pnum: N0/N1 unsigned in BASE (N0, N1 lost; Y used; X kept); pconv: its
; digits in NBUF, the lowest first (CNT of them), pdig prints them
pnum:   JSR pconv
pdig:   LDY CNT
pdg1:   LDA NBUF-1,Y
        JSR CHROUT
        DEY
        BNE pdg1
        RTS
pconv:  LDA BASEV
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
        CMP #10
        BCC pn5
        ADC #6
pn5:    ADC #'0'
        LDY CNT
        STA NBUF,Y
        INC CNT
        LDA N0
        ORA N1
        BNE pn1
        RTS
; sprint: N0/N1 signed, then a space; snum: without it
sprint: JSR snum
        LDA #32
        JMP CHROUT
snum:   LDA N1
        BPL sn1
        LDA #'-'
        JSR CHROUT
        JSR neg01
sn1:    JMP pnum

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

; ---------------- step 2: the runtime of the control words ----------------
; DO ... LOOP: the limit and the index on the return stack (TSX: the index
; at $101,X, the limit at $103,X inside the loop's word; in ploop and
; pploop, called, 2 more). LOOP: JSR ploop, BCS +3, JMP start, then 4 PLAs
; (LEAVE's place: JMPs to them); ?DO: JSR pqdo, BCC +3, JMP there
pdo:    PLA                     ; ( limit index -- )
        STA R0
        PLA
        STA R0+1
        LDA SHI+1,X
        PHA
        LDA SLO+1,X
        PHA
        LDA SHI,X
        PHA
        LDA SLO,X
        PHA
        INX
        INX
        LDA R0+1
        PHA
        LDA R0
        PHA
        RTS
pqdo:   LDA SLO,X               ; C set: the index is the limit (none run)
        CMP SLO+1,X
        BNE pqd1
        LDA SHI,X
        CMP SHI+1,X
        BEQ pdo
pqd1:   CLC
        BCC pdo
; ploop: the index one more; C set when it is the limit (the loop ends)
ploop:  STX XS
        TSX
        INC $0103,X
        BNE plp1
        INC $0104,X
plp1:   LDA $0103,X
        CMP $0105,X
        BNE plp2
        LDA $0104,X
        CMP $0106,X
        BNE plp2
        LDX XS
        SEC
        RTS
plp2:   LDX XS
        BIT STKEY               ; RUN/STOP: ?BREAK
        BPL ubrk
        CLC
        RTS
; pploop: ( n -- ) the index n more; C set when it passed from the limit
; less one to the limit, either way (the index less the limit, its top bit
; flipped, plus n: an overflow)
pploop: LDA SLO,X
        STA R2
        LDA SHI,X
        STA R2+1
        INX
        STX XS
        TSX
        SEC
        LDA $0103,X
        SBC $0105,X
        STA R0
        LDA $0104,X
        SBC $0106,X
        EOR #$80
        STA R0+1
        CLC
        LDA R0
        ADC R2
        LDA R0+1
        ADC R2+1
        PHP
        CLC
        LDA $0103,X
        ADC R2
        STA $0103,X
        LDA $0104,X
        ADC R2+1
        STA $0104,X
        PLP
        LDX XS
        BVS ppl9
        BIT STKEY
        BPL ubrk
        CLC
        RTS
ppl9:   SEC
        RTS
; ubrk: RUN/STOP in a loop (the backward branches test STKEY: BIT, BMI +3,
; JSR ubrk)
ubrk:   JSR errbeg
        JSR rt_prs
        .byte "BREAK",0
        JMP abort
; the strings after a JSR: their length, the text; R0 the JSR's last byte
; (its return address); sret goes on after the text
pdotq:  PLA                     ; ." TEXT"
        STA R0
        PLA
        STA R0+1
        JSR r0type
        JMP sret
psq:    PLA                     ; S" TEXT" ( -- addr len )
        STA R0
        PLA
        STA R0+1
        DEX
        CLC
        LDA R0
        ADC #2
        STA SLO,X
        LDA R0+1
        ADC #0
        STA SHI,X
        DEX
        LDY #1
        LDA (R0),Y
        STA SLO,X
        LDA #0
        STA SHI,X
        JMP sret
pabq:   PLA                     ; ABORT" TEXT" ( f -- )
        STA R0
        PLA
        STA R0+1
        INX
        LDA SLO-1,X
        ORA SHI-1,X
        BNE pab1
sret:   LDY #1
        LDA (R0),Y
        SEC
        ADC R0
        TAY
        LDA R0+1
        ADC #0
        PHA
        TYA
        PHA
        RTS
pab1:   JSR errbeg
        JSR r0type
        JMP abort
r0type: LDY #1
        LDA (R0),Y
        STA R2
        INC R2                  ; (the text's last byte: 1 + its length)
r0t1:   CPY R2
        BEQ r0t9
        INY
        LDA (R0),Y
        JSR CHROUT
        JMP r0t1
r0t9:   RTS
; pdoes: DOES> in the word being run: the word CREATE made last goes on
; at the code after the JSR (its RTS at 9 a JMP there); the word running
; ends here
pdoes:  PLA
        CLC
        ADC #1
        STA R0
        PLA
        ADC #0
        STA R0+1
        JSR lxt
        LDY #2
        LDA (W),Y
        AND #$20
        BNE pdbad
        LDY #9
        LDA (W2),Y
        CMP #$60
        BEQ pd1
        CMP #$4C
        BNE pdbad
pd1:    LDA #$4C
        STA (W2),Y
        INY
        LDA R0
        STA (W2),Y
        INY
        LDA R0+1
        STA (W2),Y
        RTS
pdbad:  JSR errbeg
        JSR rt_prs
        .byte "NOT CREATED",0
        JMP abort
; lxt: W the newest header, W2 its code (xt); hxt: W2 the code of header W
lxt:    LDA LATEST
        STA W
        LDA LATEST+1
        STA W+1
hxt:    LDY #2
        LDA (W),Y
        AND #$20
        CMP #$20                ; inline: its length byte too
        LDA (W),Y
        AND #$1F
        ADC #3
        ADC W
        STA W2
        LDA W+1
        ADC #0
        STA W2+1
        RTS

; ---------------- step 2: compiling the control words ----------------
; the control stack is the data stack: an address and a tag (1 IF's JMP
; to fill in, 2 BEGIN's place, 3 DO's start, 4 the LEAVEs before it)
conly:  LDA STATEV
        BNE cpu9
        JMP e_conly
cpush:  INC CDEP                ; N0/N1 and the tag A
        PHA
        DEX
        LDA N0
        STA SLO,X
        LDA N1
        STA SHI,X
        DEX
        PLA
        STA SLO,X
        LDA #0
        STA SHI,X
cpu9:   RTS
cpop:   CPX #SP0-1              ; the tag A on top: N0/N1 the address
        BCS cpbad
        CMP SLO,X
        BNE cpbad
        LDA SLO+1,X
        STA N0
        LDA SHI+1,X
        STA N1
        INX
        INX
        DEC CDEP
        RTS
cpbad:  JSR errbeg
        JSR rt_prs
        .byte "UNBALANCED",0
        JMP abort
; c0br: the flag dropped and tested, a JMP to N0/N1 taken when it is 0
c0br:   LDY #0
cz1:    LDA t0br,Y
        JSR cb
        INY
        CPY #8
        BNE cz1
cbn01:  LDA N0
        JSR cb
        LDA N1
        JMP cb
t0br:   .byte $E8,$B5,SLO-1,$15,SHI-1,$D0,$03,$4C
; cbrk: RUN/STOP looked at (before a backward branch)
cbrk:   LDY #0
cbk1:   LDA tbrk,Y
        JSR cb
        INY
        CPY #7
        BNE cbk1
        RTS
tbrk:   .byte $24,STKEY,$30,$03,$20,<ubrk,>ubrk
; cjsr: JSR A/Y laid down (a helper's: no tail JMP)
cjsr:   PHA
        LDA #$20
        JSR cb
        PLA
        JSR cb
        TYA
        JMP cb
; origp: N0/N1 the JMP's address just laid down (HERE less 2), tag 1
origp:  SEC
        LDA DP
        SBC #2
        STA N0
        LDA DP+1
        SBC #0
        STA N1
        LDA #1
        JMP cpush
; resolve: the JMP's address at N0/N1 is HERE; no tail JMP from here
resolve: LDY #0
        LDA DP
        STA (N0),Y
        INY
        LDA DP+1
        STA (N0),Y
        LDA #0
        STA LASTJ+1
        RTS
; dobeg: the JSR A/Y, then the LEAVEs before kept (tag 4), none now
dobeg:  JSR cjsr
        LDA LVCH
        STA N0
        LDA LVCH+1
        STA N1
        LDA #4
        JSR cpush
        LDA #0
        STA LVCH
        STA LVCH+1
        INC LDEP
        RTS
dostart: LDA DP
        STA N0
        LDA DP+1
        STA N1
        LDA #3
        JMP cpush
; cleave: a JMP to the loop's end, chained (LVCH: the last one's address)
cleave: LDA #$4C
        JSR cb
        LDA DP+1
        PHA
        LDA DP
        PHA
        LDA LVCH
        JSR cb
        LDA LVCH+1
        JSR cb
        PLA
        STA LVCH
        PLA
        STA LVCH+1
        RTS
; lpend: LOOP's and +LOOP's end: JSR A/Y, BCS +3, JMP start; the LEAVEs to
; here; the index and limit dropped (4 PLAs)
lpend:  PHA
        JSR conly
        PLA
        JSR cjsr
        LDA #3
        JSR cpop
        LDA #$B0
        JSR cb
        LDA #3
        JSR cb
        LDA #$4C
        JSR cb
        JSR cbn01
lp1:    LDA LVCH+1
        BEQ lp2
        STA N1
        LDA LVCH
        STA N0
        LDY #0
        LDA (N0),Y
        STA LVCH
        INY
        LDA (N0),Y
        STA LVCH+1
        LDA DP+1
        STA (N0),Y
        DEY
        LDA DP
        STA (N0),Y
        JMP lp1
lp2:    LDA #$68
        JSR cb
        JSR cb
        JSR cb
        JSR cb
        LDA #0
        STA LASTJ+1
        LDA #4
        JSR cpop
        LDA N0
        STA LVCH
        LDA N1
        STA LVCH+1
        DEC LDEP
        RTS

; ---------------- step 2: strings ----------------
; parsec: TIB from >IN up to the character A (the space after the word
; skipped first): W3 and WLEN; >IN after the character
parsec: STA R2
        LDY TOIN
        LDA TIB,Y
        BEQ pc1
        INY
pc1:    STY WST
pc2:    LDA TIB,Y
        BEQ pc3
        CMP R2
        BEQ pc3
        INY
        BNE pc2
pc3:    PHA
        TYA
        SEC
        SBC WST
        STA WLEN
        PLA
        BEQ pc4
        INY
pc4:    STY TOIN
        CLC
        LDA #<TIB
        ADC WST
        STA W3
        LDA #>TIB
        ADC #0
        STA W3+1
        RTS
; ptyw: the text at W3 (WLEN) printed
ptyw:   LDY #0
pw1:    CPY WLEN
        BEQ pw9
        LDA (W3),Y
        JSR CHROUT
        INY
        BNE pw1
pw9:    RTS
; cstr: JSR A/Y, the length and the text at W3
cstr:   JSR cjsr
        LDA WLEN
        JSR cb
        LDY #0
cs1:    CPY WLEN
        BEQ pw9
        LDA (W3),Y
        JSR cb
        INY
        BNE cs1

; ---------------- step 2: the editor and the files ----------------
; edcall: comp.asm's command at A/X, run as its docmd runs one: CSP the
; stack here, so an error (derr) comes back from here with C set
edcall: STA R0
        STX R0+1
        TSX
        STX CSP
        JMP (R0)
cmdok:  CLC
        LDA #1
        RTS
oom     = cb8                   ; (comp.asm's ?OUT OF MEMORY: the line or LOAD)
; rdnum: decimal digits at TIB,Y: R2, C set when there was one; Y after
rdnum:  LDA #0
        STA R2
        STA R2+1
        STA R0
rdn1:   LDA TIB,Y
        SEC
        SBC #'0'
        CMP #10
        BCS rdn9
        PHA
        LDA R2                  ; R2 * 10 + the digit
        ASL
        STA R0+1
        LDA R2+1
        ROL
        PHA
        ASL R2
        ROL R2+1
        ASL R2
        ROL R2+1
        ASL R2
        ROL R2+1
        CLC
        LDA R2
        ADC R0+1
        STA R2
        PLA
        ADC R2+1
        STA R2+1
        PLA
        CLC
        ADC R2
        STA R2
        BCC rdn2
        INC R2+1
rdn2:   INC R0
        INY
        BNE rdn1
rdn9:   LDA R0
        CMP #1
        RTS
; edtry: a line typed in the editor beginning with a number: stored
; (comp.asm's el1: the number alone deletes it), C set; else C clear
edtry:  LDY #0
et1:    LDA TIB,Y
        CMP #32
        BNE et2
        INY
        BNE et1
et2:    JSR rdnum
        BCC et9
        LDA R2
        STA LNUM
        LDA R2+1
        STA LNUM+1
        LDA TIB,Y
        CMP #32
        BNE et3
        INY
et3:    CLC
        TYA
        ADC #<TIB
        STA TP
        LDA #>TIB
        ADC #0
        STA TP+1
        JSR el1
        SEC
et9:    RTS
; getname: NAME or "NAME" from >IN: FNAME, FNLEN (Z set: none); X used
getname: LDY TOIN
gn1:    LDA TIB,Y
        CMP #32
        BNE gn2
        INY
        BNE gn1
gn2:    LDX #0
        CMP #34
        BNE gn4
        INY
gn3:    LDA TIB,Y
        BEQ gn8
        INY
        CMP #34
        BEQ gn8
        CPX #16
        BCS gn3
        STA FNAME,X
        INX
        BNE gn3
gn4:    LDA TIB,Y
        BEQ gn8
        CMP #32
        BEQ gn8
        INY
        CPX #16
        BCS gn4
        STA FNAME,X
        INX
        BNE gn4
gn8:    STY TOIN
        STX FNLEN
        TXA
        RTS
; svnamed: SAVE "NAME": asked first when it is there and is not the file
; worked on (comp.asm's csv2 then writes it)
svnamed: JSR addext
        LDA DEV
        CMP CURDEV
        BNE vsn1
        LDX FNLEN
        CPX CURLEN
        BNE vsn1
vsn0:    LDA FNAME-1,X
        CMP CURNM-1,X
        BNE vsn1
        DEX
        BNE vsn0
        JMP csv2
vsn1:    JSR ropen               ; there?
        PHP
        BCS vsn2
        LDA #2
        JSR rt_fclose
vsn2:    JSR close15
        PLP
        BCS vsn4
        JSR rt_prs
        .byte "REPLACE ",34,0
        LDY #0
vsn3:    LDA FNAME,Y
        JSR CHROUT
        INY
        CPY FNLEN
        BNE vsn3
        JSR rt_prs
        .byte 34,"? Y/N ",0
vsnk:    JSR GETIN
        CMP #0
        BEQ vsnk
        PHA
        JSR CHROUT
        LDA #13
        JSR CHROUT
        PLA
        CMP #'Y'
        BEQ vsn4
        JSR rt_prs
        .byte "NOT SAVED",13,0
        JMP cmdok
vsn4:    JMP csv2
svcur:  LDX CURLEN              ; SAVE alone: the file worked on
        BEQ svc1
        JMP csv3
svc1:   JSR errbeg
        JSR rt_prs
        .byte "NO NAME",0
        JMP abort
; incopen: INCLUDE's file (FNAME, .FTH added) open as file 2, read through
; INCBUF; incline: its next line in TIB, C set at its end; incend: closed
incopen: JSR addext
        JSR ropen
        BCC io1
        LDA EXTF
        BEQ io9
        LDA DSC
        CMP #62
        BNE io9
        JSR dropext
        JSR ropen
        BCC io1
io9:    JMP derr
io1:    LDA #2
        JSR rt_fin
        LDA #<INCBUF
        STA RBP
        LDA #>INCBUF
        STA RBP+1
        LDA #INCBN
        STA RBN
        LDA #0
        STA RBN+1
        STA RSTOP
        STA LST
        STA INCL
        STA INCL+1
        JSR rt_frst
        JSR io_fast
        LDA #1
        STA INCF
incrun: JSR incline
        BCS incdone
        INC INCL
        BNE ir1
        INC INCL+1
ir1:    LDA #0
        STA TOIN
        JSR interp
        JMP incrun
incdone: JSR incend
        JMP cmdok
incline: LDA #0
        STA INCX
il1:    LDA LST
        AND #$40
        BEQ il2
        LDA INCX                ; the end: the last line, then no more
        BNE il4
        SEC
        RTS
il2:    JSR rt_getc
        STA LCH
        LDA RST
        STA LST
        AND #$BF
        BNE il5
        LDA LCH
        BEQ il1
        CMP #13
        BEQ il4
        LDX INCX
        CPX #88
        BCS il1
        STA TIB,X
        INC INCX
        JMP il1
il4:    LDX INCX
        LDA #0
        STA TIB,X
        CLC
        RTS
il5:    JSR incend              ; (the drive's error)
        JSR dstat0
        JMP derr
incend: LDA #0
        STA INCF
        JSR rt_fend
        LDA #2
        JSR rt_fclose
        JMP close15
; edfind: the source's line where ": NAME" is (W3, WLEN): C set, Z1 it
edfind: LDY #0
ef0:    LDA (W3),Y
        JSR fold
        STA NAMEB,Y
        INY
        CPY WLEN
        BNE ef0
        LDA #<SRC
        STA Z1
        LDA #>SRC
        STA Z1+1
ef1:    LDY #0
        LDA (Z1),Y
        BEQ ef9
        LDY #3
ef2:    LDA (Z1),Y
        BEQ ef8
        INY
        CMP #':'
        BNE ef2
        LDA (Z1),Y
        CMP #32
        BNE ef2
ef3:    INY
        LDA (Z1),Y
        CMP #32
        BEQ ef3
        STY R2
        LDX #0
ef4:    LDA (Z1),Y
        JSR fold
        CMP NAMEB,X
        BNE ef5
        INY
        INX
        CPX WLEN
        BNE ef4
        LDA (Z1),Y
        BEQ ef6
        CMP #32
        BEQ ef6
ef5:    LDY R2
        JMP ef2
ef6:    SEC
        RTS
ef8:    LDY #0
        CLC
        LDA Z1
        ADC (Z1),Y
        STA Z1
        BCC ef1
        INC Z1+1
        BNE ef1
ef9:    CLC
        RTS

; ---------------- step 2: SEE, the code read back ----------------
; A colon word: the JSRs' names, literals, the inline words matched (the
; longest), the control words from their branches (a forward one: IF and
; THEN at its target; a JMP forward: ELSE, or LEAVE to the 4 PLAs; a
; backward one: UNTIL or AGAIN, BEGIN at its target, found in a first
; pass), the helpers' JSRs (DO LOOP ." ...). WHILE ... REPEAT reads back
; as IF ... AGAIN THEN, the same code. CONSTANT, VARIABLE, CREATE and the
; kernel's own words (CODE) are named for what they are.
see:    STX DSP
        JSR parse
        BNE see1
        JMP mh1n
see1:   JSR find
        BCS see2
        JMP e_undef
see2:   LDA W
        STA SEEH
        LDA W+1
        STA SEEH+1
        LDA W2
        STA SEEX
        STA R0
        LDA W2+1
        STA SEEX+1
        STA R0+1
        LDA HFL
        STA SEEF
        LDA DP                  ; its end: the header after it, else HERE
        STA SEEE
        LDA DP+1
        STA SEEE+1
        LDA LATEST
        STA W
        LDA LATEST+1
        STA W+1
sea1:   LDA W
        CMP SEEH
        BNE sea2
        LDA W+1
        CMP SEEH+1
        BEQ sea3
sea2:   LDA W
        STA SEEE
        LDA W+1
        STA SEEE+1
        JSR wlink
        BNE sea1
sea3:   LDA SEEX
        CMP #<kernend
        LDA SEEX+1
        SBC #>kernend
        BCS sea4
        JSR rt_prs
        .byte "CODE",0
        JMP seenm
sea4:   JSR islit
        BCS sea4a
        JMP sea6
sea4a:
        LDA SEEF
        AND #$20
        BEQ sea5
        CLC                     ; inline: a VARIABLE's value is its body
        LDA SEEX
        ADC #10
        TAY
        LDA SEEX+1
        ADC #0
        CPY N0
        BNE sea4c
        CMP N1
        BNE sea4c
        JSR rt_prs
        .byte "VARIABLE",0
        JMP seenm
sea4c:  JSR snum
        JSR rt_prs
        .byte " CONSTANT",0
        JMP seenm
sea5:   CLC                     ; CREATE's: the literal, RTS 0 or JMP,
        LDA SEEX                ;  then its body (a colon word's: 10 bytes)
        ADC #10
        TAY
        LDA SEEX+1
        ADC #0
        CPY SEEE
        BNE sea5a
        CMP SEEE+1
        BEQ sea6
sea5a:  LDY #9
        LDA (R0),Y
        CMP #$4C
        BNE sea5b
        LDY #10                 ; a JMP to a word: a colon word's last
        LDA (R0),Y
        STA Z2
        INY
        LDA (R0),Y
        STA Z2+1
        JSR xtfind
        BCC sea5d
        JMP sea6
sea5b:
        CMP #$60
        BNE sea6
        INY
        LDA (R0),Y
        BNE sea6
        JSR rt_prs
        .byte "CREATE",0
        JMP seenm
sea5d:  JSR rt_prs
        .byte "CREATE",0
        JSR seenm0
        JSR rt_prs
        .byte " ( DOES> OF ",0
        JSR xtin
        JSR wname
        JSR rt_prs
        .byte " )",0
        JMP seecr
sea6:   LDA #0                  ; a colon word: the BEGINs, then shown
        STA SEEPR
        STA NBT
        JSR seepass
        JSR rt_prs
        .byte ":",0
        JSR seenm0
        LDA #$80
        STA SEEPR
        JSR seepass
        BIT SEEF
        BPL seecr
        JSR rt_prs
        .byte " IMMEDIATE",0
        JMP seecr
seenm:  JSR seenm0
seecr:  LDA #13
        JSR CHROUT
        LDX DSP
        RTS
seenm0: LDA SEEH                ; " NAME"
        STA W
        LDA SEEH+1
        STA W+1
        LDA #32
        JSR CHROUT
wname:  LDY #2                  ; header W's name
        LDA (W),Y
        AND #$1F
        STA CNT
        LDY #3
wn1:    LDA (W),Y
        JSR CHROUT
        INY
        DEC CNT
        BNE wn1
        RTS
wlink:  LDY #0                  ; W the header before (Z clear: one)
        LDA (W),Y
        PHA
        INY
        LDA (W),Y
        STA W+1
        PLA
        STA W
        LDA W+1
        RTS
; xtin: W the header the address Z2 is in (the newest below it)
xtin:   LDA LATEST
        STA W
        LDA LATEST+1
        STA W+1
xi1:    LDA W
        CMP Z2
        LDA W+1
        SBC Z2+1
        BCC xi9
        JSR wlink
        BNE xi1
xi9:    RTS
; xtfind: C set when Z2 is a word's code: W its header
xtfind: LDA LATEST
        STA W
        LDA LATEST+1
        STA W+1
xf1:    LDA W+1
        BEQ xf9
        JSR hxt
        LDA W2
        CMP Z2
        BNE xf2
        LDA W2+1
        CMP Z2+1
        BNE xf2
        SEC
        RTS
xf2:    JSR wlink
        JMP xf1
xf9:    CLC
        RTS
; islit: C set when a literal is at R0: N0/N1 its value
islit:  LDY #8
isl1:   CPY #2
        BEQ isl2
        CPY #6
        BEQ isl2
        LDA (R0),Y
        CMP tlit,Y
        BNE isl9
isl2:   DEY
        BPL isl1
        LDY #2
        LDA (R0),Y
        STA N0
        LDY #6
        LDA (R0),Y
        STA N1
        SEC
        RTS
isl9:   CLC
        RTS
tlit:   .byte $CA,$A9,0,$95,SLO,$A9,0,$95,SHI
; seepass: the items from SEEX to SEEE (shown when SEEPR is $80)
seepass: LDA SEEX
        STA R0
        LDA SEEX+1
        STA R0+1
        LDA #0
        STA NFT
sp1:    LDA R0
        CMP SEEE
        LDA R0+1
        SBC SEEE+1
        BCC sp2
        RTS
sp2:    BIT SEEPR
        BPL sp3
        JSR seetb
sp3:    JSR seeitem
        CLC
        ADC R0
        STA R0
        BCC sp1
        INC R0+1
        JMP sp1
; seesp: (shown) a space, or a new line past column 30
seesp:  BIT SEEPR
        BPL ss9
        SEC
        JSR PLOT
        CPY #30
        BCC ss1
        LDA #13
        JSR CHROUT
        LDA #32
        JSR CHROUT
ss1:    LDA #32
        JMP CHROUT
ss9:    RTS
; sprs: a space, then the text after the JSR (shown when SEEPR is $80)
sprs:   PLA
        STA Z3
        PLA
        STA Z3+1
        STX SEEXS
        JSR seesp
spr1:   INC Z3
        BNE spr2
        INC Z3+1
spr2:   LDY #0
        LDA (Z3),Y
        BEQ spr3
        BIT SEEPR
        BPL spr1
        JSR CHROUT
        JMP spr1
spr3:   LDX SEEXS
        LDA Z3+1
        PHA
        LDA Z3
        PHA
        RTS
; seetb: THEN for the forward branches to here, BEGIN for a backward one
seetb:  LDA NFT
        ASL
        STA SEEN
        LDX #0
bst1:    CPX SEEN
        BCS bst3
        LDA FT,X
        CMP R0
        BNE bst2
        LDA FT+1,X
        CMP R0+1
        BNE bst2
        LDA #0
        STA FT+1,X
        JSR sprs
        .byte "THEN",0
bst2:    INX
        INX
        JMP bst1
bst3:    LDA NBT
        ASL
        STA SEEN
        LDX #0
bst4:    CPX SEEN
        BCS bst6
        LDA BT,X
        CMP R0
        BNE bst5
        LDA BT+1,X
        CMP R0+1
        BNE bst5
        JSR sprs
        .byte "BEGIN",0
        RTS
bst5:    INX
        INX
        JMP bst4
bst6:    RTS
addft:  LDA NFT                 ; Z2 a forward target
        CMP #8
        BCS af9
        ASL
        TAX
        LDA Z2
        STA FT,X
        LDA Z2+1
        STA FT+1,X
        INC NFT
af9:    RTS
addbt:  BIT SEEPR               ; (the first pass) Z2 a backward target
        BMI af9
        LDA NBT
        CMP #8
        BCS af9
        ASL
        TAX
        LDA Z2
        STA BT,X
        LDA Z2+1
        STA BT+1,X
        INC NBT
        RTS
; elseft: ELSE's JMP (to Z2) takes the place of the IF's target after it
elseft: CLC
        LDA R0
        ADC #3
        STA Z3
        LDA R0+1
        ADC #0
        STA Z3+1
        LDA NFT
        ASL
        STA SEEN
        LDX #0
ee1:    CPX SEEN
        BCS addft
        LDA FT,X
        CMP Z3
        BNE ee2
        LDA FT+1,X
        CMP Z3+1
        BNE ee2
        LDA Z2
        STA FT,X
        LDA Z2+1
        STA FT+1,X
        RTS
ee2:    INX
        INX
        JMP ee1
tgt:    LDY #1                  ; Z2 the JMP's or JSR's address
        LDA (R0),Y
        STA Z2
        INY
        LDA (R0),Y
        STA Z2+1
        RTS
; atend3: " ;" when the JMP at R0 is the word's last
atend3: CLC
        LDA R0
        ADC #3
        TAY
        LDA R0+1
        ADC #0
        CPY SEEE
        BNE ae9
        CMP SEEE+1
        BNE ae9
        JSR sprs
        .byte ";",0
ae9:    LDA #3
        RTS
; callnm: the name of the word at Z2 (else $ and the address)
callnm: STX SEEXS
        JSR seesp
        JSR xtfind
        BCC cn8
        BIT SEEPR
        BPL cn9
        JMP wname
cn8:    LDA Z2
        STA N0
        LDA Z2+1
        STA N1
phex:   BIT SEEPR               ; $ and N0/N1 in hex
        BPL cn9
        LDA #'$'
        JSR CHROUT
        LDA BASEV
        PHA
        LDA #16
        STA BASEV
        JSR pnum
        PLA
        STA BASEV
cn9:    RTS
; seeitem: the item at R0 (shown when SEEPR is $80): A its length
seeitem: LDA BRKF               ; (the item before: the RUN/STOP test)
        STA PBRK
        LDA #0
        STA BRKF
        JSR islit
        BCC fsi1
        BIT SEEPR
        BPL si0
        JSR seesp
        JSR snum
si0:    LDA #9
        RTS
fsi1:    LDY #0
        LDA (R0),Y
        CMP #$E8
        BNE si3
        LDY #7                  ; IF (UNTIL): the flag, BNE +3, JMP
fsi2:    LDA (R0),Y
        CMP t0br,Y
        BNE si8j
        DEY
        BPL fsi2
        LDY #8
        LDA (R0),Y
        STA Z2
        INY
        LDA (R0),Y
        STA Z2+1
        LDA R0
        CMP Z2
        LDA R0+1
        SBC Z2+1
        BCS si2b
        JSR addft
        JSR sprs
        .byte "IF",0
        LDA #10
        RTS
si2b:   JSR addbt
        JSR sprs
        .byte "UNTIL",0
        LDA #10
        RTS
si3:    CMP #$24
        BNE si4
        LDY #6                  ; the RUN/STOP test: not shown
si3a:   LDA (R0),Y
        CMP tbrk,Y
        BNE si8j
        DEY
        BPL si3a
        INC BRKF
        LDA #7
        RTS
si8j:   JMP si8
si4:    CMP #$4C
        BNE si5
        JSR tgt
        LDA PBRK                ; (a loop to the word's start: not RECURSE)
        BNE si4a
        LDA Z2
        CMP SEEX
        BNE si4a
        LDA Z2+1
        CMP SEEX+1
        BNE si4a
        JSR sprs
        .byte "RECURSE",0
        JMP atend3
si4a:   LDA Z2                  ; out of the word: a word called last
        CMP SEEX
        LDA Z2+1
        SBC SEEX+1
        BCC si4b
        LDA Z2
        CMP SEEE
        LDA Z2+1
        SBC SEEE+1
        BCC si4c
si4b:   JSR callnm
        JMP atend3
si4c:   LDA R0
        CMP Z2
        LDA R0+1
        SBC Z2+1
        BCC si4d
        JSR addbt
        JSR sprs
        .byte "AGAIN",0
        LDA #3
        RTS
si4d:   LDY #0                  ; forward: LEAVE (to the PLAs) or ELSE
        LDA (Z2),Y
        CMP #$68
        BNE si4e
        JSR sprs
        .byte "LEAVE",0
        LDA #3
        RTS
si4e:   JSR elseft
        JSR sprs
        .byte "ELSE",0
        LDA #3
        RTS
si5:    CMP #$20
        BEQ si5a
        JMP si6
si5a:
        JSR tgt
        LDX #0
sh1:    LDA thelp+1,X           ; the helpers: DO LOOP ." ...
        BEQ sh8
        CMP Z2+1
        BNE sh5
        LDA thelp,X
        CMP Z2
        BNE sh5
        LDA thelp+2,X
        STA BESTL
        STX SEEXS
        JSR seesp
        LDX SEEXS
sh2:    LDA thelp+3,X
        BEQ sh3
        BIT SEEPR
        BPL sh2a
        JSR CHROUT
sh2a:   INX
        BNE sh2
sh3:    LDA BESTL
        BNE sh4
        LDY #3                  ; a string: its text, then "
        LDA (R0),Y
        CLC
        ADC #3
        STA CNT
        BIT SEEPR
        BPL sh3c
        LDA #32
        JSR CHROUT
sh3a:   CPY CNT
        BEQ sh3b
        INY
        LDA (R0),Y
        JSR CHROUT
        JMP sh3a
sh3b:   LDA #34
        JSR CHROUT
sh3c:   LDA CNT
        CLC
        ADC #1
sh4:    RTS
sh5:    INX                     ; the next entry
        INX
        INX
sh6:    INX
        LDA thelp-1,X
        BNE sh6
        BEQ sh1
sh8:    LDA Z2
        CMP SEEX
        BNE sh9
        LDA Z2+1
        CMP SEEX+1
        BNE sh9
        JSR sprs
        .byte "RECURSE",0
        LDA #3
        RTS
sh9:    JSR callnm
        LDA #3
        RTS
si6:    CMP #$60
        BNE si8
        CLC                     ; RTS: ; last, else EXIT
        LDA R0
        ADC #1
        TAY
        LDA R0+1
        ADC #0
        CPY SEEE
        BNE si6a
        CMP SEEE+1
        BNE si6a
        JSR sprs
        .byte ";",0
        LDA #1
        RTS
si6a:   JSR sprs
        .byte "EXIT",0
        LDA #1
        RTS
si8:    LDA #0                  ; the longest inline word that matches
        STA BESTL
        LDA LATEST
        STA W
        LDA LATEST+1
        STA W+1
im1:    LDA W+1
        BEQ im8
        JSR hxt
        LDY #2
        LDA (W),Y
        AND #$20
        BEQ im2
        LDA (W),Y               ; inline: its length before the code
        AND #$1F
        CLC
        ADC #3
        TAY
        LDA (W),Y
        JMP im3
im2:    LDY #0                  ; >R R> R@: JSR cinl, the length, the code
        LDA (W2),Y
        CMP #$20
        BNE im5
        INY
        LDA (W2),Y
        CMP #<cinl
        BNE im5
        INY
        LDA (W2),Y
        CMP #>cinl
        BNE im5
        INY
        LDA (W2),Y
        PHA
        CLC
        LDA W2
        ADC #4
        STA W2
        BCC im2a
        INC W2+1
im2a:   PLA
im3:    STA INL
        BEQ im5
        CMP BESTL
        BCC im5
        BEQ im5
        LDY #0
im4:    LDA (R0),Y
        CMP (W2),Y
        BNE im5
        INY
        CPY INL
        BNE im4
        LDA INL
        STA BESTL
        LDA W
        STA BESTH
        LDA W+1
        STA BESTH+1
im5:    JSR wlink
        JMP im1
im8:    LDA BESTL
        BEQ raw
        BIT SEEPR
        BPL im9
        JSR seesp
        LDA BESTH
        STA W
        LDA BESTH+1
        STA W+1
        JSR wname
im9:    LDA BESTL
        RTS
raw:    JSR seesp               ; a byte no word explains: $ and its value
        LDY #0
        LDA (R0),Y
        STA N0
        STY N1
        JSR phex
        LDA #1
        RTS
thelp:  .word pdo
        .byte 3,"DO",0
        .word pqdo
        .byte 8,"?DO",0
        .word ploop
        .byte 12,"LOOP",0
        .word pploop
        .byte 12,"+LOOP",0
        .word pdoes
        .byte 3,"DOES>",0
        .word pdotq
        .byte 0,".",34,0
        .word psq
        .byte 0,"S",34,0
        .word pabq
        .byte 0,"ABORT",34,0
        .byte 0,0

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
        BPL fds0
        JSR neg01
        LDA #'-'
        JSR CHROUT
fds0:    JSR pnum
        LDA #'>'
        JSR CHROUT
        LDA #32
        JSR CHROUT
        LDY #SP0
fds1:    DEY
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
        JMP fds1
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
        LDA DP                  ; (RECURSE's)
        STA CURXT
        LDA DP+1
        STA CURXT+1
        LDA #0                  ; (; checks the control words are closed)
        STA CDEP
        STA LDEP
        LDA #$FF
        STA STATEV
        STA STATEV+1
        LDA #0
        STA LASTJ+1
        RTS
;@ ; I
w_semi: LDA STATEV
        BNE wsm0
        JMP e_conly
wsm0:   LDA CDEP                ; an IF without THEN, a DO without LOOP ...
        BEQ wsm1
        JMP cpbad
wsm1:    LDA LASTJ+1             ; a JSR last: a JMP instead (its RTS ends us)
        BEQ wsm3
        CLC
        LDA LASTJ
        ADC #3
        TAY
        LDA LASTJ+1
        ADC #0
        CPY DP
        BNE wsm3
        CMP DP+1
        BNE wsm3
        LDY #0
        LDA #$4C
        STA (LASTJ),Y
        JMP wsm4
wsm3:    LDA #$60
        JSR cb
wsm4:    LDY #2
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
;@ IF I
w_if:   JSR conly
        JSR c0br
        JMP origp
;@ THEN I
w_then: JSR conly
        LDA #1
        JSR cpop
        JMP resolve
;@ ELSE I
w_else: JSR conly
        LDA #1
        JSR cpop
        LDA N0
        PHA
        LDA N1
        PHA
        LDA #$4C
        JSR cb
        JSR cb
        JSR cb
        JSR origp
        PLA
        STA N1
        PLA
        STA N0
        JMP resolve
;@ BEGIN I
w_begin: JSR conly
        LDA #0
        STA LASTJ+1
        LDA DP
        STA N0
        LDA DP+1
        STA N1
        LDA #2
        JMP cpush
;@ UNTIL I
w_until: JSR conly
        LDA #2
        JSR cpop
        JSR cbrk
        JMP c0br
;@ AGAIN I
w_again: JSR conly
        LDA #2
        JSR cpop
        JSR cbrk
        LDA #$4C
        JSR cb
        JMP cbn01
;@ WHILE I
w_while: JSR conly
        LDA #2
        JSR cpop
        LDA N0
        PHA
        LDA N1
        PHA
        JSR c0br
        JSR origp
        PLA
        STA N1
        PLA
        STA N0
        LDA #2
        JMP cpush
;@ REPEAT I
w_repeat: JSR w_again
        LDA #1
        JSR cpop
        JMP resolve
;@ DO I
w_do:   JSR conly
        LDA #<pdo
        LDY #>pdo
        JSR dobeg
        JMP dostart
;@ ?DO I
w_qdo:  JSR conly
        LDA #<pqdo
        LDY #>pqdo
        JSR dobeg
        LDA #$90                ; BCC +3
        JSR cb
        LDA #3
        JSR cb
        JSR cleave
        JMP dostart
;@ LOOP I
w_loop: LDA #<ploop
        LDY #>ploop
        JMP lpend
;@ +LOOP I
w_plloop: LDA #<pploop
        LDY #>pploop
        JMP lpend
;@ LEAVE I
w_leave: JSR conly
        LDA LDEP
        BNE lv1
        JMP cpbad
lv1:    JMP cleave
;@ UNLOOP L
w_unloop: PLA
        PLA
        PLA
        PLA
        RTS
;@ I L
w_i:    STX XS
        TSX
        LDA $0101,X
        LDY $0102,X
        LDX XS
        DEX
        STA SLO,X
        STY SHI,X
        RTS
;@ J L
w_j:    STX XS
        TSX
        LDA $0105,X
        LDY $0106,X
        LDX XS
        DEX
        STA SLO,X
        STY SHI,X
        RTS
;@ RECURSE I
w_recurse: JSR conly
        LDA CURXT
        STA W2
        LDA CURXT+1
        STA W2+1
        LDA #0
        STA HFL
        JMP compw
;@ CREATE
w_create: LDA #0                ; a literal, its body's address (code + 12),
        JSR mkhdr               ;  RTS and 2 bytes: DOES> puts a JMP at 9
        CLC
        LDA DP
        ADC #12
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
;@ DOES> I
w_does: JSR conly
        LDA #<pdoes
        LDY #>pdoes
        JMP cjsr
;@ >BODY
w_tobody: CLC
        LDA SLO,X
        ADC #12
        STA SLO,X
        BCC tb1
        INC SHI,X
tb1:    RTS
;@ ." I
w_dotq: LDA #34
        JSR parsec
        LDA STATEV
        BNE dq1
        JMP ptyw
dq1:    LDA #<pdotq
        LDY #>pdotq
        JMP cstr
;@ S" I
w_sq:   LDA #34
        JSR parsec
        LDA STATEV
        BNE fsq2
        LDY #0                  ; at the prompt: in PAD
fsq1:    LDA (W3),Y
        STA PAD,Y
        INY
        CPY WLEN
        BCC fsq1
        DEX
        LDA #<PAD
        STA SLO,X
        LDA #>PAD
        STA SHI,X
        DEX
        LDA WLEN
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
fsq2:    LDA #<psq
        LDY #>psq
        JMP cstr
;@ ABORT" I
w_abq:  LDA #34
        JSR parsec
        LDA STATEV
        BNE aq2
        INX
        LDA SLO-1,X
        ORA SHI-1,X
        BNE aq1
        RTS
aq1:    JSR errbeg
        JSR ptyw
        JMP abort
aq2:    LDA #<pabq
        LDY #>pabq
        JMP cstr
;@ ABORT
w_abort: JMP reset
;@ .( I
w_dotp: LDA #')'
        JSR parsec
        JMP ptyw
;@ COUNT
w_count: LDA SLO,X
        STA W
        LDA SHI,X
        STA W+1
        INC SLO,X
        BNE ct1
        INC SHI,X
ct1:    DEX
        LDY #0
        LDA (W),Y
        STA SLO,X
        STY SHI,X
        RTS
;@ WORD
w_word: LDA SLO,X               ; ( c -- addr ) a counted string in PAD
        STA R2
        STX XS
        LDY TOIN
wo1:    LDA TIB,Y
        BEQ wo2
        CMP R2
        BNE wo2
        INY
        BNE wo1
wo2:    LDX #0
wo3:    LDA TIB,Y
        BEQ wo5
        CMP R2
        BEQ wo4
        INX
        STA PAD,X
        INY
        BNE wo3
wo4:    INY
wo5:    STY TOIN
        STX PAD
        LDX XS
        LDA #<PAD
        STA SLO,X
        LDA #>PAD
        STA SHI,X
        RTS
;@ CHAR
w_char: JSR parse
        BNE chr1
        JMP mh1n
chr1:   LDY #0
        LDA (W3),Y
        DEX
        STA SLO,X
        STY SHI,X
        RTS
;@ [CHAR] I
w_bchar: JSR conly
        JSR w_char
        JMP w_literal
;@ ['] I
w_btick: JSR conly
        JSR w_tick
        JMP w_literal
;@ .R
w_dotr: LDA SLO,X               ; ( n width -- )
        STA R2
        LDA SLO+1,X
        STA N0
        LDA SHI+1,X
        STA N1
        INX
        INX
        LDA #0
        STA R2+1
        BIT N1
        BPL fdr1
        INC R2+1
        JSR neg01
fdr1:    JSR pconv
        SEC
        LDA R2
        SBC CNT
        BCC fdr3
        SBC R2+1
        BCC fdr3
        BEQ fdr3
        STA R0
fdr2:    LDA #32
        JSR CHROUT
        DEC R0
        BNE fdr2
fdr3:    LDA R2+1
        BEQ dr4
        LDA #'-'
        JSR CHROUT
dr4:    JMP pdig
;@ FILL
w_fill: LDA SLO+2,X             ; ( addr n c -- )
        STA R0
        LDA SHI+2,X
        STA R0+1
        LDA SLO+1,X
        STA N0
        LDA SHI+1,X
        STA N1
        LDA SLO,X
        STA R2
        INX
        INX
        INX
        LDY #0
fl1:    LDA N0
        ORA N1
        BEQ fl9
        LDA R2
        STA (R0),Y
        INC R0
        BNE fl2
        INC R0+1
fl2:    LDA N0
        BNE fl3
        DEC N1
fl3:    DEC N0
        JMP fl1
fl9:    RTS
;@ TICKS
w_ticks: DEX                    ; ( -- n ) the jiffy clock's low 16 bits
        PHP
        SEI
        LDA TIME+2
        STA SLO,X
        LDA TIME+1
        STA SHI,X
        PLP
        RTS
;@ FORGET
w_forget: JSR parse
        BNE fg1
        JMP mh1n
fg1:    JSR find
        BCS fg2
        JMP e_undef
fg2:    LDA W                   ; the kernel's words stay
        CMP #<kernend
        LDA W+1
        SBC #>kernend
        BCS fg3
        JSR errbeg
        JSR rt_prs
        .byte "PROTECTED",0
        JMP abort
fg3:    LDA W
        STA DP
        LDA W+1
        STA DP+1
        LDY #0
        LDA (W),Y
        STA LATEST
        INY
        LDA (W),Y
        STA LATEST+1
        LDA DP                  ; RUN's mark above HERE now: gone
        CMP RMDP
        LDA DP+1
        SBC RMDP+1
        BCS fg9
        LDA #0
        STA RMKF
fg9:    RTS
;@ SEE
w_see:  JMP see
;@ EDIT
w_edit: STX DSP                 ; EDIT NAME: from the line with : NAME on
        JSR parse
        BEQ ed2
        JSR edfind
        BCS ed1
        JSR errbeg
        JSR rt_prs
        .byte "NOT IN THE SOURCE",0
        JMP abort
ed1:    LDY #1
        LDA (Z1),Y
        STA LISTLO
        INY
        LDA (Z1),Y
        STA LISTLO+1
        LDA #$FF
        STA LISTHI
        STA LISTHI+1
        LDX #22                 ; a screenful
ed3:    LDY #0
        LDA (Z1),Y
        BEQ ed4
        INY
        LDA (Z1),Y
        STA LISTHI
        INY
        LDA (Z1),Y
        STA LISTHI+1
        LDY #0
        CLC
        LDA Z1
        ADC (Z1),Y
        STA Z1
        BCC ed5
        INC Z1+1
ed5:    DEX
        BNE ed3
ed4:    LDA #147
        JSR CHROUT
        JSR ll3                 ; (comp.asm's LIST)
ed2:    LDA #$80
        STA EDM
        JSR fk4set
        LDX DSP
        RTS
;@ OK
w_ok:   LDA #0                  ; the editor left: the OK prompt
        STA EDM
        JMP fk4set
;@ LIST
w_list: STX DSP                 ; LIST, LIST 10, LIST 10-50, LIST -50
        LDA #0
        STA LISTLO
        STA LISTLO+1
        LDA #$FF
        STA LISTHI
        STA LISTHI+1
        LDY TOIN
li2:    LDA TIB,Y
        CMP #32
        BNE li3
        INY
        BNE li2
li3:    JSR rdnum
        BCC li4
        LDA R2
        STA LISTLO
        STA LISTHI
        LDA R2+1
        STA LISTLO+1
        STA LISTHI+1
li4:    LDA TIB,Y
        CMP #'-'
        BNE li5
        INY
        LDA #$FF
        STA LISTHI
        STA LISTHI+1
        JSR rdnum
        BCC li5
        LDA R2
        STA LISTHI
        LDA R2+1
        STA LISTHI+1
li5:    STY TOIN
        JSR ll3
        JMP ed2
;@ RUN
w_run:  STX DSP                 ; the source interpreted, from RUN's mark
        LDA RMKF
        BEQ rn1
        LDA RMDP
        STA DP
        LDA RMDP+1
        STA DP+1
        LDA RMLAT
        STA LATEST
        LDA RMLAT+1
        STA LATEST+1
        JMP rn2
rn1:    LDA DP
        STA RMDP
        LDA DP+1
        STA RMDP+1
        LDA LATEST
        STA RMLAT
        LDA LATEST+1
        STA RMLAT+1
        LDA #1
        STA RMKF
rn2:    LDA #0                  ; (an error: to OK)
        STA EDM
        JSR fk4set
        LDA #<SRC
        STA RUNP
        LDA #>SRC
        STA RUNP+1
rn3:    LDA RUNP
        STA Z1
        LDA RUNP+1
        STA Z1+1
        LDY #0
        LDA (Z1),Y
        BEQ rn9
        CLC
        ADC RUNP
        STA RUNP
        BCC rn4
        INC RUNP+1
rn4:    INY
        LDA (Z1),Y
        STA RUNL
        INY
        LDA (Z1),Y
        STA RUNL+1
        LDA #$80
        STA SRUN
        LDX #0
        LDY #3
rn5:    LDA (Z1),Y
        STA TIB,X
        BEQ rn6
        INY
        INX
        CPX #88
        BCC rn5
        LDA #0
        STA TIB,X
rn6:    LDA #0
        STA TOIN
        JSR interp
        JMP rn3
rn9:    LDA STATEV              ; a definition not ended
        BEQ rn10
        JSR errbeg
        JSR rt_prs
        .byte "MISSING ;",0
        JMP abort
rn10:   STA SRUN
        STA TIB                 ; (the line typed: done)
        STA TOIN
        LDX DSP
        RTS
;@ LOAD
w_load: STX DSP                 ; LOAD NAME, LOAD "NAME": the source
        JSR getname
        BNE flo1
        JMP mh1n
flo1:    LDA #<lnamed
        LDX #>lnamed
fcall:  JSR edcall
        LDX DSP
        LDA #0                  ; (TIB was the file's buffer: the line ends)
        STA TIB
        STA TOIN
        BCC fc9
        JMP reset
fc9:    RTS
;@ SAVE
w_save: STX DSP                 ; SAVE NAME (asks before writing over
        LDA DEV                 ;  another file), SAVE: the file worked on
        STA SVDEV
        JSR getname
        BEQ sa1
        LDA #<svnamed
        LDX #>svnamed
        JMP fcall
sa1:    LDA #<svcur
        LDX #>svcur
        JMP fcall
;@ INCLUDE
w_include: STX DSP              ; INCLUDE NAME: its lines interpreted
        LDA INCF
        BEQ inc1
        JSR errbeg
        JSR rt_prs
        .byte "NESTED INCLUDE",0
        JMP abort
inc1:   JSR getname
        BNE inc2
        JMP mh1n
inc2:   LDA #<incopen
        LDX #>incopen
        JMP fcall
;@ DIR
w_dir:  STX DSP
        LDA #<c_dir
        LDX #>c_dir
        JMP fcall
;@ DRIVE
w_drive: STX DSP                ; DRIVE 9
        JSR parse
        BNE dv1
        JMP mh1n
dv1:    JSR number
        BCC dv8
        LDA N1
        BNE dv8
        LDA N0
        CMP #8
        BCC dv8
        CMP #31
        BCS dv8
        STA DEV
        LDX DSP
        RTS
dv8:    JMP e_undef
;@ NEW
w_new:  LDA #0                  ; the source gone, and the file's name
        STA SRC
        STA CURLEN
        STX DSP
        JSR pfree
        LDX DSP
        RTS
;@ RENUM
w_renum: STX DSP
        JSR c_renum
        LDX DSP
        RTS
;@ HELP
w_help: JSR rt_prs
        .byte " 2 3 + .  PRINTS 5   .S SHOWS THE STACK",13
        .byte " : SQ DUP * ;  SEE SQ  FORGET SQ  WORDS",13
        .byte " IF ELSE THEN  BEGIN UNTIL WHILE REPEAT",13
        .byte " 9 0 DO I . LOOP  ",46,34," HI",34,"  CREATE DOES>",13
        .byte " 5 CONSTANT FIVE  VARIABLE V  3 V ! V @",13
        .byte " HEX DECIMAL $FF %101  ( NOTE ) \ NOTE",13
        .byte " EDIT: 10 : SQ DUP * ;  (10: LINE NO.)",13
        .byte "  10 ALONE DELETES IT  LIST [A-B] RENUM",13
        .byte "  NEW  OK: BACK TO THE OK PROMPT",13
        .byte " RUN: THE SOURCE  DIR  DRIVE 9",13
        .byte " LOAD ",34,"F",34,"  SAVE [",34,"F",34,"]  INCLUDE F (.FTH)",13
        .byte " BYE: BACK TO THE SHELL",13,0
        JMP keyhelp
;@END

; the F keys (fkwait; fk4set: F4 EDIT, in the editor OK; F6 MAKE: step 4)
fkeys:  .word fk1,fk2,fk3,fk4,fk5,fk0,fk7,fk8
fk0:    .byte 0
fk1:    .byte "RUN",13,0
fk2:    .byte "DIR",13,0
fk3:    .byte "LIST",13,0
fk4:    .byte "EDIT",13,0
fk4o:   .byte "OK",13,0
fk5:    .byte "LOAD ",34,0
fk7:    .byte "HELP",13,0
fk8:    .byte "SAVE",13,0
shname: .byte "FORTH.R64"
shname_end:
SHNLEN = shname_end-shname
proghdr:
; variables (not in the zero page; not in the file)
        .bss
GLX:    .res 1
DEFN:   .res 1                ; 1: a word being defined (OLDDP, OLDLAT: before it)
OLDDP:  .res 2
OLDLAT: .res 2
SGN:    .res 1
SGN2:   .res 1
CURXT:  .res 2                ; (step 2) the word being defined: its code (RECURSE)
CDEP:   .res 1                ;  the control words open in it
LDEP:   .res 1                ;  DOs open in it
LVCH:   .res 2                ;  the innermost loop's LEAVEs (their JMPs chained)
EDM:    .res 1                ; $80: the editor's prompt (EDIT), 0: OK
SRUN:   .res 1                ; $80: RUN interprets the source (RUNL its line)
RUNL:   .res 2
RUNP:   .res 2                ;  the next line
RMKF:   .res 1                ; 1: RUN's mark: the dictionary before the source
RMDP:   .res 2
RMLAT:  .res 2
INCF:   .res 1                ; 1: INCLUDE reads FNAME (INCL its line)
INCL:   .res 2
INCX:   .res 1
NBUF:   .res 17               ; a number's digits (pconv)
NAMEB:  .res 32               ; EDIT NAME's name
PAD:    .res 90               ; S" and WORD's
SEEH:   .res 2                ; SEE: the header, the code, its end, flags
SEEX:   .res 2
SEEE:   .res 2
SEEF:   .res 1
SEEPR:  .res 1                ;  $80: shown (the second pass)
SEEN:   .res 1
SEEXS:  .res 1
NFT:    .res 1                ;  forward targets (THEN), backward (BEGIN)
NBT:    .res 1
FT:     .res 16
BT:     .res 16
BESTL:  .res 1
BRKF:   .res 1
PBRK:   .res 1
BESTH:  .res 2
; comp.asm's (its editor's routines)
CSP:    .res 1
LNUM:   .res 2
TLEN:   .res 1
MVN:    .res 1
LISTLO: .res 2
LISTHI: .res 2
LLY:    .res 1
FNLEN:  .res 1
FNAME:  .res 20
CURLEN: .res 1                ; the file worked on (setcur)
CURDEV: .res 1
CURNM:  .res 16
CUREND:
SVDEV:  .res 1
DEV:    .res 1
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
CUTF:   .res 1
ZERN:   .res 1
OPNBUF: .res 24
STBUF:  .res 42
kernend:
