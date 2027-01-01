; ===================================================================
; RUN64 SNOBOL: a SNOBOL4 subset (docs/languages/SNOBOL.md; snobol/README.md), behind
; the languages' editor (../editor.asm, by sbuild.py; its short forms there).
; RUN compiles the source into a postfix code behind it, then runs the
; code. A value is a descriptor, 4 bytes: a type (T_*), then a number (24
; bits) or an address. Behind the code the heap grows up; the variables
; (their addresses never change: the code has them) grow down from TOPMEM.
; ===================================================================
; the types
T_TEXT = 0              ; the address of its bytes, the length (2) before them
T_INT_ = 1
T_PAT  = 2              ; a node (below)
T_NAME = 3              ; a variable's entry: .X
T_KEY  = 4              ; a keyword (its place in KV)
T_ELEM = 5              ; a place in an array or a table
T_ARR  = 6
T_TAB  = 7
T_NOD  = 8              ; a table's entry (in tables only)
T_CODE = 9              ; what CODE made: the address of its code
T_DAT  = 10             ; a record: its type (a DF_*), then its fields' values
; ($80 up: a pattern node's first descriptor: what it does, a number)
; a variable's entry
VE_V   = 2              ; (0: the next one of its chain) its value,
VE_L   = 6              ; the label's code (0: none),
VE_F   = 8              ; $80 read, $40 written; the file's unit (0: the screen),
VE_D   = 9              ; its function (0: none): DF_* below
VE_N   = 11             ; the name's length, the name
VE_NM  = 12
; a function: what DEFINE makes of 'F(A,B)C', in an entry without a name
DF_L   = 0              ; its label's entry (0: what DATA made; 1: a field)
DF_NP  = 2              ; the arguments
DF_N   = 3              ; all the names: itself, the arguments, the locals
DF_E   = 4              ; their entries
NMAX   = 24
SMAX   = 96             ; the evaluation stack
AMAX   = 48             ; . assignments in one match
NUNIT  = 4              ; files open
UBUFN  = 254            ; a file's buffer: a block's bytes
LINMAX = 1000           ; a line read from a file at most
FREETOP = TOPMEM
MEM_UNDERBASIC = $A000         ; (the RAM under BASIC's ROM)
.ifdef C128
SRCTOP = TOPMEM
LDBUF  = LOW1                   ; (over the matcher's stacks)
LDBUFN = LOW1N
EDPAT  = LOW1                   ; the editor's parts run here (../parts.py)
.else
SRCTOP = MEM_UNDERBASIC+$1000          ; the source at most to here
LDBUF  = MEM_UNDERBASIC+$1000          ; LOAD's buffer (the variables go: STALE)
LDBUFN = TOPMEM-LDBUF
EDPAT  = LDBUF                  ; the editor's parts run here (../parts.py)
.endif
; keywords: their places in KV
K_ANCH = 0
K_TRIM = 3
K_STL  = 6
K_STC  = 9
K_MAXL = 12
K_MATL = 15
K_UC   = 18
K_LC   = 21
; the zero page (sys_quit gives it back)
; the state that a call (its first BLKC * 3 bytes) and an expression in a
; match (all) keep in a frame
; (the first two threes start with a place in the code: the collector looks)
BLK    = $21
IP     = $21            ; the code's next byte
CDEFL  = $23            ; the function that runs (0: none)
FAILA  = $24            ; where a failure goes on
CDEFH  = $26
CURLINE = $27
MTY    = $29            ; the match: 1 for X P = V
CUR    = $2A            ;  the cursor
MST    = $2C            ;  the start tried
SBX    = $2E            ;  the subject's place on the evaluation stack
MSP    = $2F            ;  the matcher's stack: its top,
CHP    = $30            ;  the last choice on it (0: none),
KK     = $31            ;  what comes after (0: nothing: a match),
ASGN   = $32            ;  the . assignments so far,
MBAS   = $33            ;  where this match's part of the stack starts,
ABAS   = $34            ;  and of the assignments
STEP   = $36            ;  (3) the steps
BLKC   = 3              ; (in threes)
BLKM   = 8
SPX    = $6D            ; the evaluation stack's top (0: empty)
HTOP   = $5F            ; the heap's end
VBOT   = $63            ; the variables' start
NEW    = $65            ; alloc: the new object
CNT    = $89
DFP    = $8B            ; a function
PIX    = $8D            ; DEFINE: the place in its text
EVH    = $8E            ; EVAL, CODE: the new code's object
FR     = $67            ; cpy
TO     = $6B
P      = $3A            ; a text, its length
L      = $3C
Q      = $3E
E      = $40            ; a variable's entry
N      = $42            ; (3) a number, the right one, the product's top
V      = $45
R      = $48
D      = $4B            ; a descriptor in memory
W      = $4D            ; the collector: an object's header,
WL     = $4F            ;  the ones still to look into,
DST    = $51            ;  where the next one goes
GCV    = $53            ;  what is done with each descriptor
SCP    = $55
SCE    = $57
G      = $59            ; the matcher: the node or text tried,
SUBP   = $5B            ;  the subject, its length,
SUBL   = $5D
NCUR   = $61            ;  a new cursor
SETP   = $69            ;  a set's bits
SB     = $6E            ; subs: the start, the length
SN     = $70
SX     = $72            ; stack places kept
SY     = $73
T0     = $74
T1     = $75
T2     = $76
LNP    = $77            ; compiling: the line,
LVA    = $79            ;  the last load's code (LVK: it can be a name),
LVK    = $7B
BL     = $7C            ;  blanks were skipped
PTP    = $7D            ;  peekop: TP, LNP kept
PLN    = $7F
FPAT   = $81            ;  where the failure's goto goes
A1     = $83            ; tables: the container
OV     = $85
SGN    = $86
SLVA   = $87            ; the subject's load
; ../../common/regex.inc works on P; its own single bytes lie over N ... SCE and
; SB ... SLVA (sbuild.py, RX_OVER): nothing of theirs is alive while it runs
RX_ZP  = P
;@CODE
snstart:
; ---------------- small things ----------------
inctp:  INC TP
        BNE @1
        INC TP+1
@1:     RTS
isletter: CMP #$41              ; C set: a letter, A it as a capital ($41-$5A)
        BCC @9
        CMP #$5B
        BCC @8
        CMP #$61                ; ($61-$7A: ASCII's small ones, a PC's text)
        BCC @9
        CMP #$7B
        BCC @7
        CMP #$C1
        BCC @9
        CMP #$DB
        BCS @9
@7:     AND #$5F
@8:     SEC
        RTS
@9:     CLC
        RTS
isdig:  CMP #'0'                ; C set: a digit
        BCC @9
        CMP #$3A
        BCS @8
        SEC
        RTS
@8:     CLC
@9:     RTS
isname: JSR isletter            ; C set: a name's character, A it folded
        BCS @9
        CMP #'.'
        BEQ @9
        CMP #$5F
        BEQ @9
        CMP #$A4
        BNE @1
        LDA #$5F
@8:     SEC
@9:     RTS
@1:     JMP isdig
; gname: NAME, NLEN (and a 0) the name at TP
gname:  LDX #0
@1:     LDY #0
        LDA (TP),Y
        JSR isname
        BCC gnend
        JSR gnput
        JMP @1
gnput:  CPX #NMAX
        BCS @2
        STA NAME,X
        INX
        JMP inctp
@2:     .err "NAME TOO LONG"
gnend:  LDA #0
        STA NAME,X
        STX NLEN
        RTS
crlf:   SEC                     ; a new line, unless the cursor is on column 0
        JSR PLOT
        TYA
        BEQ @9
        LDA #13
        JMP CHROUT
@9:     RTS
synerr: .err "SYNTAX"
oom:    LDA EVF                 ; compiling for EVAL, CODE: once more after a
        BEQ @0                  ;  collection
        JSR evoff
        DEC EVG
        BMI @0
        LDX XSP
        DEX
        DEX
        TXS
        JSR gc
        JMP evtry
@0:     LDA FLEV+1
        BNE @1
        LDA FLEV
        CMP #60
        BCS @1
        .err "OUT OF MEMORY"
@1:     .err "CALLS TOO DEEP"
; norun: nothing runs: no stacks, no frames
norun:  LDA #0
        STA SPX
        STA MSP
        STA ASGN
        STA MBAS
        STA ABAS
        STA FRM
        STA FRM+1
        STA CDEFL
        STA CDEFH
        STA FLEV
        STA FLEV+1
        RTS

; rerr: the run (or the line) ends with ?TEXT IN 40: the text after the
; JSR, a : at its end: NAME after it. The variables stay
rerr:   LDA EVF                 ; (a text for EVAL, CODE that is wrong: it fails)
        BEQ @0
        JSR evoff
        JMP fail
@0:     PLA
        STA Z0
        PLA
        STA Z0+1
        JSR rt_fend
        LDA #0
        STA QTSW
        JSR crlf
        LDA #'?'
        JSR CHROUT
        LDX #0
@1:     INC Z0
        BNE @2
        INC Z0+1
@2:     LDY #0
        LDA (Z0),Y
        BEQ @3
        TAX
        JSR CHROUT
        JMP @1
@3:     CPX #':'
        BNE @4
        LDA #32
        JSR CHROUT
        JSR prname
@4:     LDA CURLINE
        AND CURLINE+1
        CMP #$FF
        BEQ @5
        .prs " IN "
        LDA CURLINE
        LDX CURLINE+1
        JSR rt_pru
@5:     LDA #13
        JSR CHROUT
        LDA COMPF               ; (compiling: the code is not whole)
        BEQ @6
        STA STALE
        LDA #0
        STA COMPF
@6:     JSR dropf
        LDX CSP
        TXS
        SEC
        RTS
prname: LDX #0
@1:     LDA NAME,X
        BEQ @2
        JSR CHROUT              ; (X kept by CHROUT)
        INX
        BNE @1
@2:     RTS
; enname: NAME the entry E's name
enname: LDY #VE_N
        LDA (E),Y
        STA NLEN
        TAX
        LDA #0
        STA NAME,X
        CLC
        TXA
        ADC #VE_NM
        TAY
@1:     DEX
        BMI @2
        DEY
        LDA (E),Y
        STA NAME,X
        JMP @1
@2:     RTS

; ---------------- the prompt's line ----------------
; sninit: first at every start; nmfix: after RUN/STOP + RESTORE (the files
; are closed; a collection or a compilation cut short: no variables)
sninit: LDA #1
        STA STALE
        LDA #0
.ifdef C128
        STA SWP
        STA ZSF
.endif
        STA RXC
        STA RXC+1
        STA RXID
        STA RXID+1
        STA ARGLEN
        STA GCF
        STA COMPF
        STA GCN
        STA GCN+1
        LDX #NUNIT-1
@1:     STA CHD,X
        STA UF+1,X
        DEX
        BPL @1
nmfix:
.ifdef C128
        LDA ZSF                 ; (a copy cut short: its zero page back)
        BEQ @0
        JSR zback
@0:
.endif
        LDA GCF
        ORA COMPF
        ORA EVF
        BEQ @1
        STA STALE
@1:     LDX #NUNIT
        LDA #0
        STA GCF
        STA COMPF
        STA EVF
@2:     STA UF,X
        DEX
        BPL @2
        JSR norun
.ifdef C128
        JSR srcin
.endif
        JMP chclose
; repl: a line that is a command alone, else a statement run at once
repl:   LDA TP
        STA ATP
        LDA TP+1
        STA ATP+1
        LDY #0
        LDA (TP),Y
        JSR isletter
        BCC @st
        JSR gname
        LDA #<cmdtab
        STA Z0
        LDA #>cmdtab
        STA Z0+1
        JSR lookup
        BCC @st
        LDY #0
        LDA (Z0),Y
        STA KWH
        INY
        LDA (Z0),Y
        STA KWH+1
        INY
        LDA (Z0),Y
        STA T0
        LDY #$FF                ; a = in it: a statement
@1:     INY
        LDA (TP),Y
        BEQ @2
        CMP #'='
        BNE @1
@st:    JMP stat
@2:     LDY #$FF
@3:     INY
        LDA (TP),Y
        BEQ @ok
        CMP #32
        BEQ @3
        LDX #1
        CMP #34
        BEQ @5
        LDX #4
        CMP #'*'
        BEQ @5
        LDX #2
        CMP #'-'
        BEQ @5
        JSR isdig
        BCS @5
        LDX #8                  ; (a word: LIST NAME)
        CMP #'A'
        BCC @st
@5:     TXA
        AND T0
        BEQ @st
@ok:    JSR dropf
.ifdef C128
        JSR srcin
.endif
        JSR next
        .movw KWH,Z0            ; (in the zero page: no page's end between)
        JMP (Z0)
; next: the commands' tokens: TOK 0 the end, T_NUM (TOKV), T_STR (STRBUF,
; STRLEN), else the character
next:   LDY #0
@1:     LDA (TP),Y
        BEQ @t
        CMP #32
        BNE @2
        JSR inctp
        JMP @1
@t:     STA TOK
        RTS
@2:     JSR isdig
        BCC @3
        JSR number
        LDA N+2
        BNE @se
        .movw N,TOKV
        LDA #T_NUM
        STA TOK
        RTS
@se:    JMP synerr
@3:     CMP #34
        BEQ @4
        STA TOK
        JMP inctp
@4:     LDX #0
@5:     JSR inctp
        LDY #0
        LDA (TP),Y
        BEQ @6
        CMP #34
        BEQ @7
        CPX #80
        BCS @5
        STA STRBUF,X
        INX
        BNE @5
@7:     JSR inctp
@6:     STX STRLEN
        LDA #T_STR
        STA TOK
        RTS
; svbuf: SAVE's buffer (LOAD's is over the variables)
.ifdef C128
svbuf:  .movi LDBUF,RBP         ; (IMMBUF is under the KERNAL's ROM, and that is
        .movi LDBUFN,RBN        ;  in when CHROUT's vector is taken)
.else
svbuf:  .movi IMMBUF,RBP
        .movi 254,RBN
.endif
        LDA #0
        STA RSTOP
        RTS

; stat: the line's statements compiled into IMMBUF and run
stat:
.ifdef C128
        JSR progin
.endif
        LDA STALE
        BEQ @1
        JSR dropf
        JSR vclr
@1:     LDA #1
        STA IMMF
        .movw ATP,TP
        .movi IMMBUF,CP
        JSR cline
        LDA #O_END
        JSR eb
        .movi IMMBUF,IP
        JSR go
        JSR crlfs
        CLC
        LDA #0
        RTS
crlfs:  LDA #0
        STA QTSW
        RTS

; ---------------- RUN ----------------
; garest: what follows the program's name is its own (&ARG), and it is run
garest: LDX #0
@1:     LDA BUF,Y
        BEQ @2
        STA ARGBUF,X
        INX
        INY
        BNE @1
@2:     STX ARGLEN
        LDA #1
        STA RUNF
        RTS
; sharg: the rest of RUN "NAME" behind the name in BUF (X)
sharg:  LDY ATP
@1:     LDA BUF,Y
        STA BUF,X
        BEQ @9
        INX
        INY
        BNE @1
@9:     RTS
c_run:  LDA TOK
        CMP #T_STR
        BNE c_run0
        LDA TP                  ; (in BUF's page)
        STA ATP
        JSR takename
        LDA #1
        STA STALE
        JMP shrun
c_run0: JSR dropf
.ifdef C128
        JSR srcgo
.endif
        JSR vclr
        LDA #0
        STA IMMF
        LDA #1
        STA COMPF
        .movw HBASE,CP
.ifdef C128
        JSR wfirst
@ln:    JSR wslide
        LDY #0
.else
        .movi SRC,LNP
@ln:    LDY #0
.endif
        LDA (LNP),Y
        BEQ @done
        INY
        LDA (LNP),Y
        STA CURLINE
        INY
        LDA (LNP),Y
        STA CURLINE+1
        CLC
        LDA LNP
        ADC #3
        STA TP
        LDA LNP+1
        ADC #0
        STA TP+1
        INY
        LDA (LNP),Y
        CMP #'*'                ; a comment
        BEQ @nx
        CMP #'+'                ; (nothing to go on from)
        BNE @2
        JMP synerr
@2:     JSR cline
        BCS @done               ; (END)
@nx:    JSR nextln
        JMP @ln
@done:  LDA #O_END
        JSR eb
        LDA CP
        STA HTOP
        STA HBASE
        LDA CP+1
        STA HTOP+1
        STA HBASE+1
        LDA #0
        STA COMPF
.ifdef C128
        .movi SRC,IP
.else
        JSR srcend
        CLC
        LDA Z2
        ADC #1
        STA IP
        LDA Z2+1
        ADC #0
        STA IP+1
.endif
        JSR go
        JSR dropf
        LDA DEV
        STA FA
        JSR crlf
        JMP cmdok
nextln: LDY #0
        CLC
        LDA LNP
        ADC (LNP),Y
        STA LNP
        BCC @1
        INC LNP+1
@1:     RTS

; vclr: no variables, no code: the heap from the source's end, INPUT,
; OUTPUT, REM, END and the keywords as at the start
vclr:
.ifdef C128
        LDA #<SRC               ; (the source is in bank 1)
        STA HTOP
        STA HBASE
        LDA #>SRC
.else
        JSR srcend
        CLC
        LDA Z2
        ADC #1
        STA HTOP
        STA HBASE
        LDA Z2+1
        ADC #0
.endif
        STA HTOP+1
        STA HBASE+1
        LDA #<TOPMEM
        STA VBOT
        LDA #>TOPMEM
        STA VBOT+1
        JSR norun
        STA STALE
        STA TSTART              ; TIME() from now on
        STA TSTART+1
        STA TSTART+2
        JSR setclk
        LDX #2
@0:     LDA N,X
        STA TSTART,X
        DEX
        BPL @0
        LDA #0                  ; (A was the clock)
        LDX #127
@1:     STA HEADS,X
        DEX
        BPL @1
        LDX #17
@2:     LDA kvinit,X
        STA KV,X
        DEX
        BPL @2
        LDA #<pre_in
        LDX #>pre_in
        JSR @pre
        LDA #$80
        STA (E),Y
        LDA #<pre_out
        LDX #>pre_out
        JSR @pre
        LDA #$40
        STA (E),Y
        LDA #<pre_end
        LDX #>pre_end
        JSR @pre
        LDY #VE_L
        LDA #<endcode
        STA (E),Y
        INY
        LDA #>endcode
        STA (E),Y
        LDA #<pre_ret
        LDX #>pre_ret
        JSR @pre
        LDY #VE_L
        LDA #<retcode
        STA (E),Y
        INY
        LDA #>retcode
        STA (E),Y
        LDA #<pre_fret
        LDX #>pre_fret
        JSR @pre
        LDY #VE_L
        LDA #<fretcode
        STA (E),Y
        INY
        LDA #>fretcode
        STA (E),Y
        LDX #0                  ; REM, ARB ...: the patterns without a number
@3:     TXA
        PHA
        LDY pnl,X
        LDA pnh,X
        TAX
        TYA
        JSR @pre
        PLA
        TAX
        LDY #VE_V
        LDA #T_PAT
        STA (E),Y
        INY
        LDA pol,X
        STA (E),Y
        INY
        LDA poh,X
        STA (E),Y
        INX
        CPX #7
        BNE @3
        RTS
@pre:   STA P
        STX P+1
        LDY #$FF
@p1:    INY
        LDA (P),Y
        STA NAME,Y
        BNE @p1
        STY NLEN
        JSR findvar
        LDY #VE_F
        RTS
pre_in: .byte "INPUT",0
pre_out: .byte "OUTPUT",0
pre_end: .byte "END",0
pre_ret: .byte "RETURN",0
pre_fret: .byte "FRETURN",0
pre_rem: .byte "REM",0
pre_arb: .byte "ARB",0
pre_bal: .byte "BAL",0
pre_fail: .byte "FAIL",0
pre_ab: .byte "ABORT",0
pre_fen: .byte "FENCE",0
pre_suc: .byte "SUCCEED",0
pnl:    .byte <pre_rem,<pre_arb,<pre_bal,<pre_fail,<pre_ab,<pre_fen,<pre_suc
pnh:    .byte >pre_rem,>pre_arb,>pre_bal,>pre_fail,>pre_ab,>pre_fen,>pre_suc
pol:    .byte <remnode,<arbnode,<balnode,<failnode,<abnode,<fennode,<sucnode
poh:    .byte >remnode,>arbnode,>balnode,>failnode,>abnode,>fennode,>sucnode
kvinit: .byte 0,0,0, 0,0,0, $FF,$FF,$FF, 0,0,0, $00,$20,0, $20,$4E,0
endcode: .byte O_END
retcode: .byte O_RET
fretcode: .byte O_FRET
evfcode: .byte O_EVF
        .word $8004             ; (a node's length: descriptors, 4 bytes)
remnode: .byte NP_REM,0,0,0
        .word $8004
arbnode: .byte NP_ARB,0,0,0
        .word $8004
failnode: .byte NP_FAIL,0,0,0
        .word $8004
abnode: .byte NP_ABORT,0,0,0
        .word $8004
fennode: .byte NP_FENCE,0,0,0
        .word $8004
sucnode: .byte NP_SUCCEED,0,0,0
        .word $8004
balnode: .byte NP_BAL,0,0,0
        .byte 0                 ; (inset: a set, any)
        .word s_uc
        .word 0
NULLS:  .word 26                ; (no text; the capitals' length)
s_uc:   .byte "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
        .word 26
s_lc:   .byte $C1,$C2,$C3,$C4,$C5,$C6,$C7,$C8,$C9,$CA,$CB,$CC,$CD
        .byte $CE,$CF,$D0,$D1,$D2,$D3,$D4,$D5,$D6,$D7,$D8,$D9,$DA

; findvar: E the entry of NAME, a new one (no text) when there is none
findvar: LDA #0
        LDX NLEN
        BEQ @nn
@h:     ASL
        ADC NAME-1,X
        DEX
        BNE @h
        AND #63
        ASL
        STA HX
        TAX
        LDA HEADS,X
        STA E
        LDA HEADS+1,X
        STA E+1
@1:     LDA E+1
        BEQ @new
        LDY #VE_N
        LDA (E),Y
        CMP NLEN
        BNE @3
        TAX
        CLC
        ADC #VE_NM
        TAY
@2:     DEY
        DEX
        BMI @r
        LDA (E),Y
        CMP NAME,X
        BEQ @2
@3:     LDY #0
        LDA (E),Y
        TAX
        INY
        LDA (E),Y
        STA E+1
        STX E
        JMP @1
@nn:    .err "A NAME IS MISSING"
@new:   LDA NLEN
        JSR newent
        LDX HX                  ; first in its chain
        LDY #0
        LDA HEADS,X
        STA (E),Y
        INY
        LDA HEADS+1,X
        STA (E),Y
        LDA E
        STA HEADS,X
        LDA E+1
        STA HEADS+1,X
        LDY #VE_N
        LDX #0
@n4:    INY
        LDA NAME,X
        STA (E),Y
        INX
        CPX NLEN
        BNE @n4
@r:     RTS
; newent: E a new entry, A bytes long, in no chain, its value no text
newent: STA VLN
        LDA #0
        STA GCDONE
@n0:    SEC
        LDA VBOT
        SBC #VE_NM
        TAX
        LDA VBOT+1
        SBC #0
        STA E+1
        SEC
        TXA
        SBC VLN
        STA E
        BCS @n1
        DEC E+1
@n1:    LDX HTOP+1              ; a page left at least
        INX
        CPX E+1
        BCC @n2
        JSR gconce
        JMP @n0
@n2:    LDA E
        STA VBOT
        LDA E+1
        STA VBOT+1
        LDY #0
        TYA
@n3:    STA (E),Y
        INY
        CPY #VE_NM
        BNE @n3
        LDY #VE_V+1
        LDA #<NULLS
        STA (E),Y
        INY
        LDA #>NULLS
        STA (E),Y
        LDY #VE_N
        LDA VLN
        STA (E),Y
        RTS

; ---------------- compiling ----------------
; eb: the byte A into the code
eb:     LDY #0
        STA (CP),Y
        .incw CP
        LDA IMMF
        BNE @i
        LDA CP
        STA HTOP
        LDA CP+1
        STA HTOP+1
        CMP VBOT+1
        BCS @oom
        RTS
@oom:   JMP oom
@i:     LDA CP
        CMP #<IMMEND
        LDA CP+1
        SBC #>IMMEND
        BCS @long
        RTS
@long:  .err "LINE TOO LONG"
eaddr:  LDA E                   ; the address E
        JSR eb
        LDA E+1
        JMP eb
; skipc: A the next character that is no blank (BL counted), the line that
; goes on with + in column 1 taken in; Y 0
skipc:  LDY #0
@1:     LDA (TP),Y
        BEQ @2
        CMP #32
        BNE @9
        INC BL
        JSR inctp
        JMP @1
@2:     LDA IMMF
        ORA EVF
        BNE @0
.ifdef C128
        JSR wslide
.endif
        LDY #0
        CLC                     ; the next line
        LDA LNP
        ADC (LNP),Y
        STA Z1
        LDA LNP+1
        ADC #0
        STA Z1+1
        LDA (Z1),Y
        BEQ @0
        LDY #3
        LDA (Z1),Y
        LDY #0
        CMP #'+'
        BNE @0
        INC BL
        LDA Z1
        STA LNP
        CLC
        ADC #4
        STA TP
        LDA Z1+1
        STA LNP+1
        ADC #0
        STA TP+1
        JMP @1
@0:     LDY #0
        LDA #0
@9:     RTS

; cline: the statements at TP to the line's end. C set: END was there
cline:  JSR cstmt
        BCS @9
        JSR skipc
        CMP #$3B
        BNE @1
        JSR inctp
        JMP cline
@1:     CMP #0
        BNE @2
        CLC
@9:     RTS
@2:     JMP synerr
; cstmt: one statement: its label, O_ST, the subject and what is done with
; it, the gotos
cstmt:  LDA IMMF
        BNE @nl
        LDY #0
        LDA (TP),Y
        BEQ @r0
        CMP #32
        BEQ @nl
        CMP #$3B
        BEQ @r0
        LDX #0                  ; a label: all up to a blank
@l1:    LDY #0
        LDA (TP),Y
        BEQ @l2
        CMP #32
        BEQ @l2
        CMP #$3B
        BEQ @l2
        JSR isname              ; (folded, if it is a letter)
        JSR gnput
        JMP @l1
@l2:    JSR gnend
        CPX #3
        BNE @l3
        LDA NAME
        CMP #'E'
        BNE @l3
        LDA NAME+1
        CMP #'N'
        BNE @l3
        LDA NAME+2
        CMP #'D'
        BNE @l3
        SEC
        RTS
@l3:    JSR findvar
        LDX EVF                 ; (CODE: the second time; it may be there)
        BNE @l5
        LDY #VE_L+1
        LDA (E),Y
        BEQ @l4
        .err "LABEL TWICE:"
@l5:    DEX
        BEQ @nl
@l4:    LDY #VE_L+1
        LDA CP+1
        STA (E),Y
        DEY
        LDA CP
        STA (E),Y
@nl:    JSR skipc
        CMP #0
        BEQ @r0
        CMP #$3B
        BNE @st
@r0:    CLC
        RTS
@st:    PHA
        LDA #O_ST
        JSR eb
        LDA CURLINE
        JSR eb
        LDA CURLINE+1
        JSR eb
        .movw CP,FPAT
        JSR eb
        JSR eb
        PLA
        CMP #':'
        BEQ @go1
        CMP #'='                ; 10 X = 1: X is the label
        BNE @s1
        .err "TWO BLANKS BEFORE A STATEMENT"
@s1:    JSR elem                ; the subject
        LDA LVK
        STA SLVK
        .movw LVA,SLVA
        LDA #0
        STA BL
        JSR skipc
        CMP #0
        BEQ @drop
        CMP #$3B
        BEQ @drop
        CMP #':'
        BEQ @drop
        CMP #'='
        BEQ @asg
        LDX BL
        BEQ blmiss
        LDA SLVK                ; a pattern
        BEQ @p1
        JSR @name
@p1:    LDA #0
        JSR expr
        JSR skipc
        CMP #'='
        BEQ @p2
        LDA #O_MAT
        BNE @eop
@go1:   JMP @goto
@p2:    LDA SLVK
        BEQ @nov
        LDA #O_MATR
        JSR eb
        JSR @obj
        LDA #O_REPL
        BNE @eop
@asg:   LDA SLVK
        BEQ @nov
        JSR @name
        JSR @obj
        LDA #O_ASG
        BNE @eop
@drop:  LDA #O_DROP
@eop:   JSR eb
        JMP @goto
@nov:   JMP notvar
@name:  LDY #0                  ; the subject's load: its name instead
        LDA (SLVA),Y
        CLC
        ADC #1
        STA (SLVA),Y
        RTS
@obj:   JSR inctp               ; the = and what comes after (nothing: no text)
objx::  JSR skipc
        CMP #0
        BEQ @null
        CMP #$3B
        BEQ @null
        CMP #':'
        BEQ @null
        LDA #0
        JMP expr
@null:  LDA #O_NULL
        JMP eb
; the gotos: (A), S(A), F(B), S(A)F(B), F(B)S(A)
@goto:  LDA #0
        STA GOS
        STA GOF
        JSR skipc
        CMP #':'
        BEQ @g1
        LDA IMMF                ; at the prompt a failure is told
        BEQ failto
        JSR @jmp
        JSR failto
        LDA #O_NOTE
        JSR eb
        JMP @here
@g1:    JSR inctp
        JSR skipc
        CMP #'<'
        BEQ @g0
        CMP #'('
        BNE @g2
@g0:    JSR failto
        JSR gtarget
        CLC
        RTS
@g2:    JSR isletter
        CMP #'S'
        BEQ @gs
        CMP #'F'
        BEQ @gf
        LDA GOS
        ORA GOF
        BNE @ge
        JMP synerr
@ge:    CLC
        RTS
@gs:    LDA GOS
        BNE @tw
        INC GOS
        JSR inctp
        JSR gtarget
        LDA GOF
        BNE @gn
        JSR failto
        JMP @gn
@gf:    LDA GOF
        BNE @tw
        INC GOF
        JSR inctp
        LDA GOS
        BNE @gf1
        JSR @jmp                ; (success goes past it)
        JSR failto
        JSR gtarget
        JSR @here
        JMP @gn
@gf1:   JSR gtarget
@gn:    JSR skipc
        JMP @g2
@tw:    JMP synerr
@jmp:   LDA #O_JMP
        JSR eb
        .movw CP,JPAT
        JSR eb
        JMP eb
@here:  .movw JPAT,Z1
        JMP patch
blmiss: .err "A BLANK IS MISSING"
notvar: .err "NOT A VARIABLE"
; failto: a failure goes on here (C clear)
failto: .movw FPAT,Z1
patch:  LDY #0                  ; (from its own place on: code can move)
        SEC
        LDA CP
        SBC Z1
        STA (Z1),Y
        INY
        LDA CP+1
        SBC Z1+1
        STA (Z1),Y
        CLC
        RTS
; gtarget: (LABEL), ($X) or <C>
gtarget: JSR skipc
        CMP #'<'
        BEQ @c
        CMP #'('
        BNE @se
        JSR inctp
        JSR skipc
        CMP #'$'
        BEQ @i
        LDX #0
@1:     LDY #0
        LDA (TP),Y
        BEQ @2
        CMP #32
        BEQ @2
        CMP #')'
        BEQ @2
        JSR isname
        JSR gnput
        JMP @1
@2:     JSR gnend
        JSR findvar
        LDA #O_GOTO
        JSR eb
        JSR eaddr
        JMP @3
@i:     JSR inctp
        JSR elem
        LDA #O_GOI
        JSR eb
@3:     JSR skipc
        CMP #')'
        BNE @se
        JMP inctp
@c:     JSR inctp
        JSR elem
        LDA #O_GOC
        JSR eb
        JSR skipc
        CMP #'>'
        BNE @se
        JMP inctp
@se:    JMP synerr

; ---------------- an expression ----------------
; expr: the operators from precedence A up. From the loosest: | 2, a blank
; 3, + - 5, / 6, * 7, ** 8 (from the right), . 10
expr:   PHA
        JSR elem
@1:     JSR peekop              ; X the operator, C clear: none
        BCC @back
        PLA
        PHA
        CMP opprec,X
        BEQ @2
        BCS @back
@2:     TXA
        PHA
        LDA opprec,X
        CPX #6
        BEQ @3
        CLC
        ADC #1
@3:     JSR expr
        PLA
        TAX
        CPX #7
        BCC @4
        JSR toname              ; (X kept)
@4:     LDA opcode,X
        JSR eb
        LDA #0
        STA LVK
        JMP @1
@back:  .movw PTP,TP
        .movw PLN,LNP
        PLA
        RTS
opprec: .byte 3,2,5,5,6,7,8,10,10
opcode: .byte O_CAT,O_ALT,O_ADD,O_SUB,O_DIV,O_MUL,O_POW,O_CASG,O_IASG
opchar: .byte "+-/*",$5E,".$@"  ; (2 on)
; toname: the element just compiled as a name
toname: LDA LVK
        BNE @1
        JMP notvar
@1:     LDY #0
        STY LVK
        LDA (LVA),Y
        CLC
        ADC #1
        STA (LVA),Y
        RTS
; peekop: the operator at TP (TP past it): a sign with a blank after it, or
; none before it, stands between two values; else it belongs to the next
; value, and a blank joins the two
peekop: .movw TP,PTP
        .movw LNP,PLN
        LDA #0
        STA BL
        JSR skipc
        LDX #1
        CMP #$7C                ; | (the C64's keyboard: SHIFT and -)
        BEQ @take
        CMP #$DD
        BEQ @take
        CMP #$DC
        BEQ @take
        CMP #$7D
        BEQ @take
        LDX #8
@1:     DEX
        BMI @other
        CMP opchar,X
        BNE @1
        INX
        INX
        STX T0
        INY
        CPX #5
        BNE @2
        CMP (TP),Y              ; **
        BNE @2
        INC T0
        INY
@2:     LDA (TP),Y
        BEQ @bin
        CMP #32
        BEQ @bin
        LDA BL
        BNE @cat
@bin:   LDX T0
        CPX #6
        BNE @3
        DEY                     ; (** two characters, the arrow one)
        BEQ @3
        JSR inctp
@3:     CPX #9
        BNE @take
        JMP synerr              ; (@ goes with one value)
@take:  JSR inctp
        SEC
        RTS
@other: LDX #7
@o1:    CMP opend,X
        BEQ @none
        DEX
        BPL @o1
        LDA BL
        BEQ @bm
@cat:   LDX #0
        SEC
        RTS
@none:  CLC
        RTS
@bm:    JMP blmiss
opend:  .byte 0,"),=:;>]"

; elem: one value: its code; LVK 1: a variable (LVA its load, whose next
; code gives the name)
elem:   TSX
        CPX #$60
        BCS @0
        .err "TOO COMPLEX"
@0:     LDA #0
        STA LVK
        JSR skipc
        CMP #39
        BEQ @lit
        CMP #34
        BEQ @lit
        JSR isletter
        BCS @nam
        JSR isdig
        BCS @num
        CMP #'('
        BEQ @br
        CMP #'&'
        BEQ @kw
        CMP #'-'
        BEQ @neg
        CMP #'+'
        BEQ @plus
        CMP #'.'
        BEQ @dot
        CMP #'$'
        BEQ @ind
        CMP #'*'
        BEQ @unev
        CMP #'@'
        BNE @se
        JSR @un1                ; @X: the cursor into X
        JSR toname
        LDA #O_ATX
        JMP eb
@se:    JMP synerr
@unev:  JSR @blk                ; *X, *F(N): later, when the match is there
        JSR exopen
        JSR elem
        JMP exclose
@lit:   JMP clit
@nam:   JMP cname
@num:   JSR number
        LDA #O_INT
        JSR eb
        LDA N
        JSR eb
        LDA N+1
        JSR eb
        LDA N+2
        JMP eb
@br:    JSR inctp
        LDA #0
        JSR expr
        JSR skipc
        CMP #')'
        BNE nobr
        LDA #0
        STA LVK
        JMP inctp
@kw:    JSR inctp
        JSR gname
        LDA #<kwtab
        STA Z0
        LDA #>kwtab
        STA Z0+1
        JSR lookup
        BCC @nokw
        LDY #0
        LDA (Z0),Y
        PHA
        CMP #K_UC
        BCS @k1
        INC LVK
        .movw CP,LVA
@k1:    LDA #O_KW
        JSR eb
        PLA
        JMP eb
@nokw:  .err "NO SUCH KEYWORD:"
@neg:   JSR @un
        LDA #O_NEG
        JMP eb
@plus:  JSR @un
        LDA #O_PLUS
        JMP eb
@dot:   JSR @un1
        JMP toname
@ind:   JSR @un
        .movw CP,LVA
        INC LVK
        LDA #O_IND
        JMP eb
@un:    JSR @un1
        LDA #0
        STA LVK
        RTS
@un1:   JSR @blk
        JMP elem
@blk:   JSR inctp               ; (the sign, no blank after it)
        LDY #0
        LDA (TP),Y
        BEQ @se
        CMP #32
        BEQ @se
        RTS
; exopen: O_EXPR, its length (its place onto the stack); exclose (by JMP):
; the length, the end. A variable alone: its name and O_DEFV
exopen: PLA
        STA T0
        PLA
        STA T1
        LDA #O_EXPR
        JSR eb
        LDA CP+1
        PHA
        LDA CP
        PHA
        LDA T1
        PHA
        LDA T0
        PHA
        JMP eb
exclose: PLA
        STA Z1
        PLA
        STA Z1+1
        LDA #0
        STA LVK
        SEC
        LDA CP
        SBC Z1
        TAX
        LDA CP+1
        SBC Z1+1
        BNE @cx
        TXA
        LDY #0
        STA (Z1),Y
        CMP #4
        BNE @1
        INY
        LDA (Z1),Y
        CMP #O_VAR
        BNE @1
        INY                     ; the address one byte down
        LDA (Z1),Y
        LDY #0
        STA (Z1),Y
        LDY #3
        LDA (Z1),Y
        LDY #1
        STA (Z1),Y
        LDA Z1
        BNE @0
        DEC Z1+1
@0:     DEC Z1
        LDY #0
        LDA #O_NAM
        STA (Z1),Y
        LDA CP
        BNE @00
        DEC CP+1
@00:    DEC CP
        LDA CP
        BNE @01
        DEC CP+1
@01:    DEC CP
        LDA #O_DEFV
        JMP eb
@1:     LDA #O_EVX
        JMP eb
@cx:    .err "TOO COMPLEX"
nobr:   .err ") IS MISSING"

; a text in quotes
clit:   PHA
        JSR inctp
        PLA
        STA T0
        LDY #0
@1:     LDA (TP),Y
        BEQ @no
        CMP T0
        BEQ @2
        INY
        BNE @1
@no:    .err "A QUOTE IS MISSING"
@2:     TYA
        BNE @3
        LDA #O_NULL
        JSR eb
        JMP inctp
@3:     STA T1
        LDA #O_LIT
        JSR eb
        LDA T1
        JSR eb
        LDA #0
        JSR eb
@4:     LDY #0
        LDA (TP),Y
        JSR eb
        JSR inctp
        DEC T1
        BNE @4
        JMP inctp

; a name: a variable, a function NAME(, an element NAME<
cname:  JSR gname
        LDY #0
        LDA (TP),Y
        CMP #'('
        BEQ cfunc
        PHA
        JSR findvar
        .movw CP,LVA
        LDA #1
        STA LVK
        LDA #O_VAR
        JSR eb
        JSR eaddr
        PLA
@1:     CMP #'<'
        BEQ @2
        CMP #'['
        BEQ @2
        RTS
@2:     JSR inctp               ; <I> or <I,J>
        LDX #0
@3:     TXA
        PHA
        LDA #0
        JSR expr
        PLA
        TAX
        INX
        JSR skipc
        CMP #','
        BNE @4
        JSR inctp
        JMP @3
@4:     CMP #'>'
        BEQ @5
        CMP #']'
        BNE @se
@5:     TXA
        PHA
        JSR inctp
        .movw CP,LVA
        LDA #1
        STA LVK
        LDA #O_IDX
        JSR eb
        PLA
        CMP #3
        BCS @se
        JSR eb
        LDY #0
        LDA (TP),Y
        JMP @1
@se:    JMP synerr
; a function: as many arguments as it takes (no text for the ones left out)
cfunc:  LDA #<fntab
        STA Z0
        LDA #>fntab
        STA Z0+1
        JSR lookup
        BCS @1
        JSR findvar             ; one of the program's own
        LDA E
        PHA
        LDA E+1
        PHA
        LDA #O_CALL
        PHA
        LDA #255
        BNE @1a
@1:     LDY #0
        LDA (Z0),Y
        PHA
        INY
        LDA (Z0),Y
@1a:    PHA
        JSR inctp
        JSR skipc
        CMP #')'
        BEQ @end
        CMP #'*'                ; LEN(*N) and its like: *LEN(N)
        BNE @2
        PLA
        TAX
        PLA
        PHA
        CMP #O_LEN
        BCC @1b
        CMP #O_REGEX+1
        BCS @1b
        JSR inctp
        PLA
        STA T2
        STX SX
        JSR exopen
        JSR @sub
        JMP exclose
@sub:   LDA T2
        PHA
        LDX SX
@1b:    TXA
        PHA
@2:     JSR skipc
        CMP #','
        BEQ @nul
        CMP #')'
        BEQ @nul
        LDA #0
        JSR expr
        JMP @3
@nul:   LDA #O_NULL
        JSR eb
@3:     PLA                     ; one more than it takes: dropped
        BEQ @3a
        SEC
        SBC #1
        JMP @4
@3a:    LDA #O_DROP
        JSR eb
        LDA #0
@4:     PHA
        JSR skipc
        CMP #')'
        BEQ @end
        CMP #','
        BNE @nb
        JSR inctp
        JMP @2
@nb:    JMP nobr
@end:   JSR inctp
        LDA #0
        STA LVK
        PLA
        TAX
        PLA
        CMP #O_CALL
        BNE @e1
        TAY
        .movw CP,LVA            ; (it may be a field: a name)
        INC LVK
        TYA
        JSR eb
        PLA
        STA E+1
        PLA
        STA E
        JSR eaddr
        TXA                     ; (how many are there)
        EOR #255
        JMP eb
@e1:    PHA
        TXA
        PHA
@5:     PLA
        BEQ @6
        SEC
        SBC #1
        PHA
        LDA #O_NULL
        JSR eb
        JMP @5
@6:     PLA
        JMP eb

; number: N the digits at TP
number: LDA #0
        STA N
        STA N+1
        STA N+2
@1:     LDY #0
        LDA (TP),Y
        JSR isdig
        BCC @9
        JSR n10
        BNE @big
        JSR inctp
        JMP @1
@9:     RTS
@big:   .err "NUMBER TOO BIG"
; n10: N = N * 10 + the digit A; Z clear: too big
n10:    AND #15
        STA T2
        LDX #2
@1:     LDA N,X
        STA V,X
        DEX
        BPL @1
        LDA #0
        STA OV
        JSR @dbl
        JSR @dbl
        JSR addnv
        ROR OV
        JSR @dbl
        LDA T2
        STA V
        LDA #0
        STA V+1
        STA V+2
        JSR addnv
        ROR OV
        LDA N+2
        ASL
        ROR OV
        LDA OV
        RTS
@dbl:   ASL N
        ROL N+1
        ROL N+2
        ROR OV
        RTS
addnv:  CLC
        LDA N
        ADC V
        STA N
        LDA N+1
        ADC V+1
        STA N+1
        LDA N+2
        ADC V+2
        STA N+2
        RTS

; ---------------- running ----------------
; go: the code at IP until O_END. A statement that fails: its stack gone,
; on at FAILA
go:     JSR norun
        TSX
        STX XSP
goloop: JSR step
        JMP goloop
step:   LDY #0
        LDA (IP),Y
        INC IP
        BNE @1
        INC IP+1
@1:     ASL
        TAX
        LDA optab+1,X
        PHA
        LDA optab,X
        PHA
        RTS
fetch:  LDY #0
        LDA (IP),Y
        INC IP
        BNE @1
        INC IP+1
@1:     RTS
fail:   LDX XSP
        TXS
        LDA #0
        STA SPX
        LDA MBAS                ; (a match given up: its part of the stack)
        STA MSP
        LDA ABAS
        STA ASGN
        .movw FAILA,IP
        JMP goloop
op_end: LDX XSP
        TXS
        RTS
brk:    LDA #0
        STA NDX
        .err "BREAK"
op_st:  LDY #0
        LDA (IP),Y
        STA CURLINE
        INY
        LDA (IP),Y
        STA CURLINE+1
        LDA #2
        JSR ipadd
        LDY #0
        CLC
        LDA (IP),Y
        ADC IP
        STA FAILA
        INY
        LDA (IP),Y
        ADC IP+1
        STA FAILA+1
        LDA #2
        JSR ipadd
        LDA #0
        STA SPX
        INC KV+K_STC
        BNE @1
        INC KV+K_STC+1
        BNE @1
        INC KV+K_STC+2
@1:     LDA KV+K_STL+2          ; (&STLIMIT below 0: none)
        BMI @2
        LDA KV+K_STL
        CMP KV+K_STC
        LDA KV+K_STL+1
        SBC KV+K_STC+1
        LDA KV+K_STL+2
        SBC KV+K_STC+2
        BCS @2
        .err "STATEMENT LIMIT"
@2:     JSR STOP
        BEQ brk
        RTS
ipadd:  CLC
        ADC IP
        STA IP
        BCC @1
        INC IP+1
@1:     RTS
; push: X a new top
push:   LDX SPX
        INX
        CPX #SMAX
        BCS @1
        STX SPX
        RTS
@1:     .err "TOO DEEP"
op_drop: DEC SPX
        RTS
op_jmp: LDY #0
        CLC
        LDA (IP),Y
        ADC IP
        TAX
        INY
        LDA (IP),Y
        ADC IP+1
        STA IP+1
        STX IP
        RTS
op_note: JSR crlf
        .prs "FAILED",13
        RTS
geta:   LDY #0                  ; E the code's address
        LDA (IP),Y
        STA E
        INY
        LDA (IP),Y
        STA E+1
        LDA #2
        JMP ipadd
op_goto: JSR geta
jlabel: LDY #VE_L+1
        LDA (E),Y
        BEQ @no
        STA IP+1
        DEY
        LDA (E),Y
        STA IP
        RTS
@no:    JSR enname
        .err "UNDEFINED LABEL:"
op_goi: JSR strname
        DEC SPX
        JMP jlabel
op_goc: LDX SPX                 ; :<C>
        LDA S0,X
        CMP #T_CODE
        BEQ @1
        JMP illtype
@1:     LDA S1,X
        STA IP
        LDA S2,X
        STA IP+1
        DEC SPX
        RTS
; strname: E the variable the text on top names
strname: LDX SPX
        LDA S0,X
        CMP #T_NAME
        BNE @1
        LDA S1,X
        STA E
        LDA S2,X
        STA E+1
        RTS
@1:     JSR tostr
        JSR lds
        LDA L+1
        BNE @long
        LDX #0
        LDY #0
@2:     CPY L
        BEQ @3
        LDA (P),Y
        JSR isname              ; (folded)
        CPX #NMAX
        BCS @long
        STA NAME,X
        INX
        INY
        BNE @2
@3:     JSR gnend
        JMP findvar
@long:  .err "NAME TOO LONG"
op_nam: JSR geta
pushe:  JSR push                ; the name E
sete:   LDA #T_NAME
        STA S0,X
        LDA E
        STA S1,X
        LDA E+1
        STA S2,X
        RTS
op_var: JSR geta
; valof: the variable E's value pushed (INPUT and its like: a line read)
valof:  LDY #VE_F
        LDA (E),Y
        BPL @1
        JMP rdline
@1:
; pushv: its value as it is
pushv:: CLC
        LDA E
        ADC #VE_V
        STA D
        LDA E+1
        ADC #0
        STA D+1
        JMP pushd
op_ind: LDX SPX
        LDA S0,X
        CMP #T_ELEM             ; (.A<1>)
        BNE @1
        LDA S1,X
        STA D
        LDA S2,X
        STA D+1
        DEC SPX
        JMP pushd
@1:     JSR strname
        DEC SPX
        JMP valof
op_nind: LDX SPX
        LDA S0,X
        CMP #T_ELEM
        BEQ @9
        JSR strname
        LDX SPX
        JMP sete
@9:     RTS
op_int: JSR push
        LDA #T_INT_
        STA S0,X
        LDY #0
        LDA (IP),Y
        STA S1,X
        INY
        LDA (IP),Y
        STA S2,X
        INY
        LDA (IP),Y
        STA S3,X
        LDA #3
        JMP ipadd
op_null: JSR push
setnull: LDA #T_TEXT
        STA S0,X
        LDA #<NULLS
        STA S1,X
        LDA #>NULLS
        STA S2,X
        RTS
op_lit: JSR fetch               ; (a literal: 255 at most)
        INC IP
        BNE littxt
        INC IP+1
; littxt: the A bytes of code at IP pushed as a text, IP after them. From
; the prompt's line or a code in the heap: copied (it goes, or moves)
littxt: STA SN
        JSR push
        LDA #T_TEXT
        STA S0,X
        LDA IP
        STA S1,X
        CMP HBASE
        LDA IP+1
        STA S2,X
        SBC HBASE+1
        BCS @1
        LDA IP+1
        CMP #>SRC
        BCS @2
@1:     LDA #T_ELEM             ; (a place in an object)
        STA S0,X
        LDA #0
        STA SB
        STA SB+1
        STA SN+1
        LDA SN
        PHA
        JSR subs1
        PLA
        JMP ipadd
@2:     LDA SN
        JMP ipadd
; op_kw: a keyword
op_kw:  JSR fetch
        CMP #K_UC
        BCS @1
        TAY
        JSR push
kwval:: LDA #T_INT_
        STA S0,X
        LDA KV,Y
        STA S1,X
        LDA KV+1,Y
        STA S2,X
        LDA KV+2,Y
        STA S3,X
        RTS
@1:     PHA
        JSR push
        PLA
        SEC
        SBC #K_UC
        BNE @2
        LDA #<s_uc
        STA S1,X
        LDA #>s_uc
        BNE @3
@2:     CMP #3
        BNE @al
        LDA #<s_lc
        STA S1,X
        LDA #>s_lc
@3:     STA S2,X
        LDA #T_TEXT
        STA S0,X
        RTS
@al:    CMP #6
        BEQ @a0
        JSR setnull             ; &ARG
        LDA ARGLEN
        BEQ @a9
        LDX #0
        LDY #0
        JSR alloc
        LDY ARGLEN
@a1:    DEY
        LDA ARGBUF,Y
        STA (NEW),Y
        TYA
        BNE @a1
        LDX SPX
        JMP setnew
@a9:    RTS
@a0:    JSR setnull             ; &ALPHABET: made
        LDA #0
        TAY
        LDX #1
        JSR alloc
        LDY #0
@4:     TYA
        STA (NEW),Y
        INY
        BNE @4
        LDX SPX
        JMP setnew
op_kwn: JSR fetch
        PHA
        JSR push
        PLA
        STA S1,X
        LDA #T_KEY
        STA S0,X
        RTS

; ---------------- texts and numbers ----------------
; lds: P the text at the stack's place X, L its length (X kept)
lds:    LDA S1,X
        STA P
        SEC
        SBC #2
        STA Q
        LDA S2,X
        STA P+1
        SBC #0
        STA Q+1
        LDY #0
        LDA (Q),Y
        STA L
        INY
        LDA (Q),Y
        STA L+1
        RTS
; isnull: Z set: no text (X kept)
isnull: LDA S0,X
        BNE @9
        JSR lds
        LDA L
        ORA L+1
@9:     RTS
; setnew: the new object as the text at X
setnew: LDA #T_TEXT
setobj: STA S0,X
        LDA NEW
        STA S1,X
        LDA NEW+1
        STA S2,X
        LDA #0
        STA S3,X
        RTS
; tostr: the value at X as a text (X kept; all addresses are to be read
; again after it)
tostr:  LDA S0,X
        BEQ @9
        CMP #T_INT_
        BNE illtype
        STX SY
        JSR ldn
        JSR itoa
        LDA DLEN
        LDX #0
        LDY #0
        JSR alloc
        LDY DLEN
@1:     DEY
        BMI @2
        LDA DBUF,Y
        STA (NEW),Y
        JMP @1
@2:     LDX SY
        JMP setnew
@9:     RTS
illtype: .err "ILLEGAL TYPE"
; ldn: N the number at X
ldn:    LDA S1,X
        STA N
        LDA S2,X
        STA N+1
        LDA S3,X
        STA N+2
        RTS
; stn: N as the value at X
stn:    LDA #T_INT_
        STA S0,X
        LDA N
        STA S1,X
        LDA N+1
        STA S2,X
        LDA N+2
        STA S3,X
        RTS
; tonum: N the value at X as a number (X kept)
tonum:  LDA S0,X
        CMP #T_INT_
        BEQ ldn
        CMP #T_TEXT
        BNE illtype
        STX SY
        JSR lds
        JSR atoi
        LDX SY
        BCC @1
        RTS
@1:     .err "NOT A NUMBER"
; atoi: N the number in the text P, L (none: 0); C clear: it is not one
atoi:   LDA #0
        STA N
        STA N+1
        STA N+2
        STA SGN
        LDA L+1
        BNE @no
        LDY #0
        JSR @bl
        BEQ @ok                 ; (nothing: 0)
        CMP #'-'
        BNE @1
        INC SGN
        BNE @2
@1:     CMP #'+'
        BNE @3
@2:     INY
        CPY L
        BEQ @no
@3:     LDA (P),Y
        JSR isdig
        BCC @no
@4:     STY T1
        JSR n10
        BNE @no
        LDY T1
        INY
        CPY L
        BEQ @5
        LDA (P),Y
        JSR isdig
        BCS @4
        JSR @bl
        BNE @no
@5:     LDA SGN
        BEQ @ok
        JSR negn
@ok:    SEC
        RTS
@no:    CLC
        RTS
@bl:    CPY L                   ; blanks passed over; Z set: the end
        BEQ @b9
        LDA (P),Y
        CMP #32
        BNE @b9
        INY
        BNE @bl
@b9:    RTS
negn:   SEC
        LDA #0
        SBC N
        STA N
        LDA #0
        SBC N+1
        STA N+1
        LDA #0
        SBC N+2
        STA N+2
        RTS
; itoa: DBUF, DLEN the number N
itoa:   LDY #0
        LDA N+2
        BPL @0
        JSR negn
        LDA #'-'
        STA DBUF
        INY
@0:     STY DLEN
        LDX #0
        STX T0                  ; (a digit was there)
@1:     LDA #'0'
        STA T1
@2:     SEC
        LDA N
        SBC p24lo,X
        TAY
        LDA N+1
        SBC p24mi,X
        STA T2
        LDA N+2
        SBC p24hi,X
        BCC @3
        STA N+2
        LDA T2
        STA N+1
        STY N
        INC T1
        BNE @2
@3:     LDA T1
        CMP #'0'
        BNE @4
        LDY T0
        BNE @4
        CPX #6
        BNE @5
@4:     LDY DLEN
        STA DBUF,Y
        INC DLEN
        INC T0
@5:     INX
        CPX #7
        BNE @1
        RTS
p24lo:  .byte $40,$A0,$10,$E8,$64,$0A,$01
p24mi:  .byte $42,$86,$27,$03,$00,$00,$00
p24hi:  .byte $0F,$01,$00,$00,$00,$00,$00

; bin2: N, V the two numbers on top; the result's place is the new top
bin2:   LDX SPX
        JSR tonum
        LDX #2
@1:     LDA N,X
        PHA
        DEX
        BPL @1
        DEC SPX
        LDX SPX
        JSR tonum
        PLA
        STA V
        PLA
        STA V+1
        PLA
        STA V+2
        RTS
toobig: .err "NUMBER TOO BIG"
op_add: JSR bin2
        JSR addnv
putv:   BVS toobig
putn:   LDX SPX
        JMP stn
op_sub: JSR bin2
        SEC
        LDA N
        SBC V
        STA N
        LDA N+1
        SBC V+1
        STA N+1
        LDA N+2
        SBC V+2
        STA N+2
        JMP putv
op_plus: LDX SPX
        JSR tonum
        JMP putn
op_neg: LDX SPX
        JSR tonum
        LDA N+2
        PHA
        JSR negn
        PLA
        AND N+2                 ; (-8388608)
        BMI toobig
        BPL putn
; signs: N and V without theirs, SGN bit 7 the product's
signs:  LDA N+2
        EOR V+2
        STA SGN
        BIT N+2
        BPL @1
        JSR negn
@1:     LDA V+2
        BPL @2
        SEC
        LDA #0
        SBC V
        STA V
        LDA #0
        SBC V+1
        STA V+1
        LDA #0
        SBC V+2
        STA V+2
@2:     RTS
; signed: N with the sign SGN again; too big: an error
signed: BIT SGN
        BPL @1
        JSR negn
        LDA N+2                 ; (0 stays 0)
        BMI @9
        ORA N+1
        ORA N
        BEQ @9
        BNE toobig
@1:     LDA N+2
        BMI toobig
@9:     RTS
op_mul: JSR bin2
        JSR mulnv
        JMP putn
mulnv:  JSR signs
        LDA #0
        STA R
        STA R+1
        STA R+2
        LDX #24
@1:     LSR N+2
        ROR N+1
        ROR N
        BCC @2
        CLC
        LDA R
        ADC V
        STA R
        LDA R+1
        ADC V+1
        STA R+1
        LDA R+2
        ADC V+2
        STA R+2
@2:     ROR R+2                 ; (the carry in)
        ROR R+1
        ROR R
        BCC @3
        LDA N+2
        ORA #$80
        STA N+2
@3:     DEX
        BNE @1
        LDA R
        ORA R+1
        ORA R+2
        BNE @big
        JMP signed
@big:   JMP toobig
op_div: JSR bin2
        LDA V
        ORA V+1
        ORA V+2
        BNE @0
        .err "DIVISION BY ZERO"
@0:     JSR signs
        LDA #0
        STA R
        STA R+1
        STA R+2
        LDX #24
@1:     ASL N
        ROL N+1
        ROL N+2
        ROL R
        ROL R+1
        ROL R+2
        SEC
        LDA R
        SBC V
        TAY
        LDA R+1
        SBC V+1
        STA T0
        LDA R+2
        SBC V+2
        BCC @2
        STA R+2
        LDA T0
        STA R+1
        STY R
        INC N
@2:     DEX
        BNE @1
        JSR signed
        JMP putn
op_pow: JSR bin2
        LDA V+2
        BMI illarg
        LDX #2                  ; the base kept, the count
@1:     LDA N,X
        STA PB,X
        DEX
        BPL @1
        LDA V
        STA PC
        LDA V+1
        ORA V+2
        BEQ @2
        LDA V                   ; (over 255: only 0, 1 and -1 go, the
        AND #1                  ;  count as good as 254 or 255)
        ORA #$FE
        STA PC
@2:     LDA #1
        STA N
        LDA #0
        STA N+1
        STA N+2
@3:     LDA PC
        BEQ @5
        LDX #2
@4:     LDA PB,X
        STA V,X
        DEX
        BPL @4
        JSR mulnv
        DEC PC
        JMP @3
@5:     JMP putn
illarg: .err "ILLEGAL ARGUMENT"

; ---------------- joining ----------------
; plain: C clear: both on top are texts or numbers
plain:  LDX SPX
        LDA S0,X
        ORA S0-1,X
        CMP #2
        RTS
; swap1: the top over the one below it, dropped
swap1:  LDX SPX
        DEX
downv:  JSR getv                ; the top to X
        DEC SPX
        RTS
; getv: the value on top to the place X
getv:   LDY SPX
cpv:    LDA S0,Y                ; cpv: the one at Y
        STA S0,X
        LDA S1,Y
        STA S1,X
        LDA S2,Y
        STA S2,X
        LDA S3,Y
        STA S3,X
        RTS
op_cat: LDX SPX                 ; (no text: the other as it is)
        JSR isnull
        BEQ @drop
        LDX SPX
        DEX
        JSR isnull
        BEQ swap1
        JSR plain
        BCC @txt
        LDA #NP_CAT
        JMP node2
@drop:  DEC SPX
        RTS
@txt:   JSR tostr
        DEX
        JSR tostr
        JSR lds
        .movw L,CNT
        INX
        JSR lds
        CLC
        LDA L
        ADC CNT
        STA L
        LDA L+1
        ADC CNT+1
        STA L+1
        JSR chkmax
        JSR allocl
        LDX SPX
        DEX
        .movw NEW,TO
        JSR cpys
        LDX SPX
        JSR cpys
        DEC SPX
        LDX SPX
        JMP setnew
; cpys: the text at X to TO, TO after it
cpys:   JSR lds
        .movw L,CNT
        .movw P,FR
; cpy: CNT bytes from FR to TO (up; TO after them)
cpy:    LDY #0
        LDX CNT+1
        BEQ @t
@p:     LDA (FR),Y
        STA (TO),Y
        INY
        BNE @p
        INC FR+1
        INC TO+1
        DEX
        BNE @p
@t:     LDX CNT
        BEQ @r
@b:     LDA (FR),Y
        STA (TO),Y
        INY
        DEX
        BNE @b
        TYA
        CLC
        ADC TO
        STA TO
        BCC @r
        INC TO+1
@r:     RTS
; chkmax: L more than &MAXLNGTH (or 32767)?
chkmax: LDA L+1
        BMI @long
        LDA KV+K_MAXL
        CMP L
        LDA KV+K_MAXL+1
        SBC L+1
        LDA KV+K_MAXL+2
        SBC #0
        BCC @long
        RTS
@long:  .err "TEXT TOO LONG"
allocl: LDA L                   ; alloc L bytes, a text
        LDX L+1
        LDY #0
; alloc: an object of A/X bytes; Y $80: descriptors. NEW its address; a
; collection when there is no room (then every other address has changed)
alloc:  STA ASZ
        STX ASZ+1
        STY AFL
        LDA #0
        STA GCDONE
@1:     CLC
        LDA HTOP
        ADC ASZ
        TAX
        LDA HTOP+1
        ADC ASZ+1
        BCS @gc
        TAY
        TXA
        ADC #8
        BCC @2
        INY
@2:     CPY VBOT+1
        BCC @ok
        BNE @gc
        CMP VBOT
        BCC @ok
@gc:    JSR gconce
        JMP @1
@ok:    LDY #0
        TYA
        STA (HTOP),Y
        INY
        STA (HTOP),Y
        INY
        LDA ASZ
        STA (HTOP),Y
        INY
        LDA ASZ+1
        ORA AFL
        STA (HTOP),Y
        CLC
        LDA HTOP
        ADC #4
        STA NEW
        LDA HTOP+1
        ADC #0
        STA NEW+1
        CLC
        LDA NEW
        ADC ASZ
        STA HTOP
        LDA NEW+1
        ADC ASZ+1
        STA HTOP+1
        RTS
; gconce: a collection, the second time an error
gconce: LDA GCDONE
        ORA COMPF
        ORA EVF
        BNE @no
        INC GCDONE
        JMP gc
@no:    JMP oom
; subs: the text at X becomes its part from SB, SN characters
subs:   STX SX
        LDA SN
        ORA SN+1
        BNE subs1a
        JMP setnull
subs1:  STX SX
subs1a: LDA SN
        LDX SN+1
        LDY #0
        JSR alloc
        LDX SX
        JSR lds
        CLC
        LDA P
        ADC SB
        STA FR
        LDA P+1
        ADC SB+1
        STA FR+1
        .movw NEW,TO
        .movw SN,CNT
        JSR cpy
        LDX SX
        JMP setnew

; ---------------- the collector ----------------
; An object: a word for the collector (0 between collections), its length
; (bit 15: descriptors, to be looked into), then its bytes. The living
; ones are marked, their new places written into them, the addresses in all
; descriptors changed, then they slide down.
gc:     INC GCF
        .incw GCN
        LDA #1
        STA WL
        LDA #0
        STA WL+1
        .movi mark1,GCV
        JSR roots
@m1:    LDA WL+1                ; the marked ones with descriptors
        BEQ @m2
        STA SCP+1
        LDA WL
        STA SCP
        SEC
        SBC #4
        STA W
        LDA SCP+1
        SBC #0
        STA W+1
        LDY #0
        LDA (W),Y
        STA WL
        INY
        LDA (W),Y
        STA WL+1
        JSR scan
        JMP @m1
@m2:    LDA HBASE               ; the new places
        STA DST
        LDA HBASE+1
        STA DST+1
        JSR first
@p1:    BCS @p9
        LDY #1
        LDA (W),Y
        DEY
        ORA (W),Y
        BEQ @p2
        CLC
        LDA DST
        ADC #4
        STA (W),Y
        TAX
        INY
        LDA DST+1
        ADC #0
        STA (W),Y
        TAY
        CLC
        TXA
        ADC OSZ
        STA DST
        TYA
        ADC OSZ+1
        STA DST+1
@p2:    JSR nextob
        JMP @p1
@p9:    .movi fix1,GCV          ; the addresses
        JSR roots
        JSR first
@f1:    BCS @f9
        LDY #1
        LDA (W),Y
        DEY
        ORA (W),Y
        BEQ @f2
        LDY #3
        LDA (W),Y
        BPL @f2
        CLC
        LDA W
        ADC #4
        STA SCP
        LDA W+1
        ADC #0
        STA SCP+1
        JSR scan
@f2:    JSR nextob
        JMP @f1
@f9:    JSR first               ; the move
@v1:    BCS @v9
        LDY #0
        LDA (W),Y
        SEC
        SBC #4
        STA TO
        INY
        LDA (W),Y
        BEQ @v3
        SBC #0
        STA TO+1
        .movw W,FR
        CLC
        LDA OSZ
        ADC #4
        STA CNT
        LDA OSZ+1
        ADC #0
        STA CNT+1
        LDY #0
        TYA
        STA (W),Y
        INY
        STA (W),Y
        LDA TO                  ; (in its place already?)
        CMP FR
        BNE @v2
        LDA TO+1
        CMP FR+1
        BEQ @v3
@v2:    JSR cpy
@v3:    JSR nextob
        JMP @v1
@v9:    .movw DST,HTOP
        LDA #0
        STA GCF
        RTS
; first: W the first object, OSZ its length; nextob: the next. C set: none
first:  .movw HBASE,W
        JMP obend
nextob: SEC                     ; (4 more)
        LDA W
        ADC #3
        STA W
        BCC @1
        INC W+1
        CLC
@1:     LDA W
        ADC OSZ
        STA W
        LDA W+1
        ADC OSZ+1
        STA W+1
obend:  LDA W
        CMP HTOP
        LDA W+1
        SBC HTOP+1
        BCS @9
objlen:: LDY #2
        LDA (W),Y
        STA OSZ
        INY
        LDA (W),Y
        AND #$7F
        STA OSZ+1
        CLC
@9:     RTS
; scan: GCV done with each descriptor of the object SCP (W its header)
scan:   JSR objlen
        LDA SCP
        ADC OSZ
        STA SCE
        LDA SCP+1
        ADC OSZ+1
        STA SCE+1
@1:     LDA SCP
        STA D
        CMP SCE
        LDA SCP+1
        STA D+1
        SBC SCE+1
        BCS @9
        JSR visit
        CLC
        LDA SCP
        ADC #4
        STA SCP
        BCC @1
        INC SCP+1
        BNE @1
@9:     RTS
visit:  LDY #0                  ; (numbers, nodes' first ones: nothing)
        LDA (D),Y
        BMI @9
        CMP #T_INT_
        BEQ @9
        JMP (GCV)
@9:     RTS
; roots: the variables, the evaluation stack, the files' buffers
roots:  .movw VBOT,SCP
@1:     LDA SCP
        CMP #<TOPMEM
        LDA SCP+1
        SBC #>TOPMEM
        BCS @2
        LDA SCP
        ADC #VE_V
        STA D
        LDA SCP+1
        ADC #0
        STA D+1
        JSR visit
        LDY #VE_L+1             ; its label, in a code in the heap
        LDA (SCP),Y
        CMP HBASE+1
        BCC @1a
        STA DT+2
        DEY
        LDA (SCP),Y
        STA DT+1
        JSR @de
        LDY #VE_L+1
        STA (SCP),Y
        DEY
        LDA DT+1
        STA (SCP),Y
@1a:    LDY #VE_N
        LDA (SCP),Y
        CLC
        ADC #VE_NM
        ADC SCP
        STA SCP
        BCC @1
        INC SCP+1
        BNE @1
@2:     LDX SPX
@3:     BEQ @4
        LDA S0,X
        STA DT
        LDA S1,X
        STA DT+1
        LDA S2,X
        STA DT+2
        JSR @dt
        STA S2,X
        LDA DT+1
        STA S1,X
        DEX
        JMP @3
@4:     LDA #T_TEXT
        STA DT
        LDX #NUNIT
@5:     LDA UF,X
        BEQ @6
        LDA UB1,X
        STA DT+1
        LDA UB2,X
        STA DT+2
        JSR @dt
        STA UB2,X
        LDA DT+1
        STA UB1,X
@6:     DEX
        BNE @5
        LDA #T_PAT              ; the last frame
        STA DT
        LDA FRM
        STA DT+1
        LDA FRM+1
        STA DT+2
        JSR @dt
        STA FRM+1
        LDA DT+1
        STA FRM
        LDX MSP                 ; the matcher's stack
        BEQ @8
@7:     LDA MNL,X
        STA DT+1
        LDA MNH,X
        STA DT+2
        JSR @dt
        STA MNH,X
        LDA DT+1
        STA MNL,X
        DEX
        BNE @7
@8:     LDX ASGN                ; its . assignments
        BEQ @r
@9:     LDA ANL-1,X
        STA DT+1
        LDA ANH-1,X
        STA DT+2
        JSR @dt
        STA ANH-1,X
        LDA DT+1
        STA ANL-1,X
        DEX
        BNE @9
@r:     LDX #FAILA-IP           ; the code's places
        JSR @ip
        LDX #0
@ip:    LDA IP,X
        STA DT+1
        LDA IP+1,X
        STA DT+2
        JSR @de
        STA IP+1,X
        LDA DT+1
        STA IP,X
        RTS
@de:    LDA #T_ELEM
        STA DT
@dt:    .movi DT,D
        TXA
        PHA
        JSR visit
        PLA
        TAX
        LDA DT+2
        RTS
; dobj: P the object the descriptor D has, Q its header, OFS how far into
; it (an element's place). C clear: not in the heap
dobj:   LDY #1
        LDA (D),Y
        STA P
        INY
        LDA (D),Y
        STA P+1
        LDA #0
        STA OFS
        STA OFS+1
        LDA P
        CMP HBASE
        LDA P+1
        SBC HBASE+1
        BCC @9
        LDA P
        CMP HTOP
        LDA P+1
        SBC HTOP+1
        BCS @no
        LDY #0
        LDA (D),Y
        CMP #T_ELEM
        BEQ @el
@1:     SEC
        LDA P
        SBC #4
        STA Q
        LDA P+1
        SBC #0
        STA Q+1
        SEC
        RTS
@no:    CLC
@9:     RTS
@el:    LDA W                   ; an element: the object around it
        PHA
        LDA W+1
        PHA
        LDA OSZ
        PHA
        LDA OSZ+1
        PHA
        JSR first
@e1:    .movw W,Q
        JSR nextob
        LDA P
        CMP W
        LDA P+1
        SBC W+1
        BCS @e1
        LDA P                   ; (C clear: 3 off: the header's 4)
        SBC #3
        STA OFS
        LDA P+1
        SBC #0
        STA OFS+1
        SEC
        LDA OFS
        SBC Q
        STA OFS
        LDA OFS+1
        SBC Q+1
        STA OFS+1
        CLC
        LDA Q
        ADC #4
        STA P
        LDA Q+1
        ADC #0
        STA P+1
        PLA
        STA OSZ+1
        PLA
        STA OSZ
        PLA
        STA W+1
        PLA
        STA W
        SEC
        RTS
mark1:  JSR dobj
        BCC @9
        LDY #1
        LDA (Q),Y
        DEY
        ORA (Q),Y
        BNE @9
        LDY #3
        LDA (Q),Y
        BMI @1
        LDY #0
        LDA #1
        STA (Q),Y
@9:     RTS
@1:     LDY #0
        LDA WL
        STA (Q),Y
        INY
        LDA WL+1
        STA (Q),Y
        .movw P,WL
        RTS
fix1:   JSR dobj
        BCC @9
        LDY #0
        CLC
        LDA (Q),Y
        ADC OFS
        TAX
        INY
        LDA (Q),Y
        ADC OFS+1
        INY
        STA (D),Y
        DEY
        TXA
        STA (D),Y
@9:     RTS

; ---------------- giving values ----------------
; op_asg: the top given to the name below it; both dropped
op_asg:
asgv:   LDX SPX
        LDA S1-1,X
        STA E
        LDA S2-1,X
        STA E+1
        LDA S0-1,X
        CMP #T_NAME
        BEQ @v
        CMP #T_ELEM
        BEQ @e
        CMP #T_KEY
        BNE @ill
        LDA E                   ; a keyword
        PHA
        JSR tonum
        PLA
        TAX
        LDA N
        STA KV,X
        LDA N+1
        STA KV+1,X
        LDA N+2
        STA KV+2,X
        JMP @2
@ill:   JMP notvar
@v:     JSR stval
        LDY #VE_F
        LDA (E),Y
        AND #$40
        BEQ @2
        JSR wrline
@2:     DEC SPX
        DEC SPX
        RTS
@e:     JSR stelem
        JMP @2
stelem:: LDA E                  ; (E is 2 before the value, as an entry's)
        SEC
        SBC #VE_V
        STA E
        BCS @e1
        DEC E+1
@e1:
; stval: the entry E gets the value at X
stval:: LDY #VE_V               ; (the type last: RUN/STOP + RESTORE may
        LDA #T_INT_             ;  come between)
        STA (E),Y
        INY
        LDA S1,X
        STA (E),Y
        INY
        LDA S2,X
        STA (E),Y
        INY
        LDA S3,X
        STA (E),Y
        LDY #VE_V
        LDA S0,X
        STA (E),Y
        RTS

; ---------------- patterns ----------------
; A node: descriptors: what it does (NP_*) and its number, then what it is
; made of (nodes, texts). A text is a pattern too: bit 15 of the length
; before it is clear.
; topat: the value at X as a pattern (X kept)
topat:  LDA S0,X
        CMP #T_PAT
        BEQ @9
        JMP tostr
@9:     RTS
op_alt: LDA #NP_ALT
; node2: a node A of the two on top
node2:  STA NOP
        LDX SPX
        JSR topat
        DEX
        JSR topat
node2a: LDA #12
        JSR nodeal
        LDX SPX
        DEX
        JSR nodeput
        LDX SPX
        JSR nodeput
        DEC SPX
setpat: LDX SPX
        LDA #T_PAT
        JMP setobj
; nodeal: a node of A bytes, NOP and the number N in it; Y after them
nodeal: LDX #0
        LDY #$80
        JSR alloc
        LDY #0
        LDA NOP
        STA (NEW),Y
        INY
        LDA N
        STA (NEW),Y
        INY
        LDA N+1
        STA (NEW),Y
        INY
        LDA N+2
        STA (NEW),Y
        INY
        RTS
nodeput: LDA S0,X
        STA (NEW),Y
        INY
        LDA S1,X
        STA (NEW),Y
        INY
        LDA S2,X
        STA (NEW),Y
        INY
        LDA #0
        STA (NEW),Y
        INY
        RTS
op_casg: LDA #NP_ASG
        .byte $2C
op_iasg: LDA #NP_IASG
        STA NOP
        LDX SPX
        DEX
        JSR topat
        JMP node2a
; node1: a node A with the value on top in it
op_atx: LDA #NP_AT
        .byte $2C
op_defv: LDA #NP_DEFV
node1:  STA NOP
        LDA #8
        JSR nodeal
        LDX SPX
        JSR nodeput
        JMP setpat
; op_expr: a node with the code here
op_expr: JSR fetch
        JSR littxt
        LDA #NP_EXPR
        JMP node1
; ARBNO(P): no text, or MORE: P, then all this again
f_arbno: LDX SPX
        JSR topat
        JSR op_null
        JSR op_null
        LDA #NP_ALT
        STA NOP
        JSR node2a
        LDA #NP_MORE
        STA NOP
        LDA #12
        JSR nodeal
        LDX SPX
        DEX
        JSR nodeput
        INX
        JSR nodeput
        LDA S1,X
        STA Q
        LDA S2,X
        STA Q+1
        LDY #8                  ; (round: the collector does not mind)
        LDA #T_PAT
        STA (Q),Y
        INY
        LDA NEW
        STA (Q),Y
        INY
        LDA NEW+1
        STA (Q),Y
        JMP swap1
; LEN(N) and the like: a node with a number
f_len:  LDA #NP_LEN
        .byte $2C
f_pos:  LDA #NP_POS
        .byte $2C
f_rpos: LDA #NP_RPOS
        .byte $2C
f_tab:  LDA #NP_TAB
        .byte $2C
f_rtab: LDA #NP_RTAB
        STA NOP
        LDX SPX
        JSR tonum
        LDA N+2
        BMI @ill
        BNE @big
        LDA N+1
        BPL @1
@big:   LDA #$FF                ; (longer than any text)
        STA N
        LDA #$7F
        STA N+1
@1:     LDA #4
        JSR nodeal
        JMP setpat
@ill:   JMP illarg
; ANY(S) and the like: a node with S's 256 bits
f_any:  LDA #NP_ANY
        .byte $2C
f_notany: LDA #NP_NOTANY
        .byte $2C
f_span: LDA #NP_SPAN
        .byte $2C
f_break: LDA #NP_BREAK
        STA NOP
        LDX SPX
        JSR tostr
        JSR isnull
        BNE @1
        JMP illarg
@1:     LDA #32
        LDX #0
        LDY #0
        JSR alloc
        LDY #31
        LDA #0
@2:     STA (NEW),Y
        DEY
        BPL @2
        LDX SPX
        JSR lds
@3:     LDA L
        ORA L+1
        BEQ @5
        LDY #0
        LDA (P),Y
        TAX
        LSR
        LSR
        LSR
        TAY
        TXA
        AND #7
        TAX
        LDA bits,X
        ORA (NEW),Y
        STA (NEW),Y
        .incw P
        .decw L
        JMP @3
@5:     LDX SPX
        JSR setnew
        LDA #8
        JSR nodeal
        LDX SPX
        JSR nodeput
        JMP setpat
bits:   .byte 1,2,4,8,16,32,64,128

; ---------------- the match ----------------
; One stack of 256 for the choices still open and for what comes after a
; node (MN the node or text, MK the one after it, MC the cursor, MA the
; . assignments then; a choice's MP: the choice before it; an after's MA:
; 1 the end of a P . X, 3 of a P $ X, 2 of ARBNO's P, MC its start). After a
; failure the last choice is taken and all above it is gone.
; An expression in a pattern runs with the match's state in a frame; a match
; in it has its part of the stack from MBAS on.
op_mat: LDA #0
        STA MTY
        JMP match
; op_matr: X P = : name, text, start, end are left for op_repl
op_matr: JSR push
        LDY SPX                 ; the name twice below the pattern
        DEY
        JSR cpv
        DEX
        DEY
        JSR cpv
        LDA #1
        STA MTY
        JMP match
; mend: the match has been made
mend:   LDA MBAS
        STA MSP
        LDA ABAS
        STA ASGN
        LDA MTY
        BNE @2
        DEC SPX
        DEC SPX
        RTS
@2:     LDX SPX
        LDA MST
        STA S1,X
        LDA MST+1
        STA S2,X
        JSR @int
        JSR push
        LDA CUR
        STA S1,X
        LDA CUR+1
        STA S2,X
@int:   LDA #T_INT_
        STA S0,X
        LDA #0
        STA S3,X
        RTS
; op_repl: the text's part from start to end replaced by the top
op_repl: LDX SPX
        JSR tostr
        JSR lds                 ; the length: the start + the new part
        CLC                     ;  + the text's - the end
        LDA L
        ADC S1-2,X
        STA T0
        LDA L+1
        ADC S2-2,X
        STA T1
        DEX
        DEX
        DEX
        JSR lds
        SEC
        LDA L
        SBC S1+2,X
        STA CNT
        LDA L+1
        SBC S2+2,X
        STA CNT+1
        CLC
        LDA CNT
        ADC T0
        STA L
        LDA CNT+1
        ADC T1
        STA L+1
        JSR chkmax
        JSR allocl
        .movw NEW,TO
        LDX SPX                 ; the text up to the start
        DEX
        DEX
        DEX
        JSR lds
        LDA S1+1,X
        STA CNT
        LDA S2+1,X
        STA CNT+1
        .movw P,FR
        JSR cpy
        LDX SPX                 ; the new part
        JSR cpys
        LDX SPX                 ; the text from the end
        DEX
        DEX
        DEX
        JSR lds
        CLC
        LDA P
        ADC S1+2,X
        STA FR
        LDA P+1
        ADC S2+2,X
        STA FR+1
        SEC
        LDA L
        SBC S1+2,X
        STA CNT
        LDA L+1
        SBC S2+2,X
        STA CNT+1
        JSR cpy
        DEC SPX
        DEC SPX
        DEC SPX
        LDX SPX
        JSR setnew
        JSR isnull              ; (nothing left)
        BNE @1
        JSR setnull
@1:     JMP asgv
; match: the subject (or its name) below the pattern on top. The two stay;
; MST, CUR: where the match is; no match: the statement fails
match:  LDX SPX
        DEX
        LDA S0,X
        CMP #T_NAME
        BNE @k
        LDA S1,X
        STA E
        LDA S2,X
        STA E+1
        JSR valof
@v:     LDX SPX                 ; (its value in its place)
        DEX
        DEX
        JSR downv
        JMP @s
@k:     CMP #T_ELEM
        BNE @k1
        LDA S1,X
        STA D
        LDA S2,X
        STA D+1
        JSR pushd
        JMP @v
@k1:    CMP #T_KEY
        BNE @s
        LDY S1,X
        JSR push
        JSR kwval
        JMP @v
@s:     LDX SPX
        JSR topat
        DEX
        STX SBX
        JSR tostr
        JSR subj
        LDA #0
        STA STEP
        STA STEP+1
        STA STEP+2
        STA MST
        STA MST+1
@start: LDA #0
        STA CHP
        STA KK
        LDA MBAS
        STA MSP
        LDA ABAS
        STA ASGN
        .movw MST,CUR
        LDX SPX
        LDA S1,X
        STA G
        LDA S2,X
        STA G+1
; mgoal: the node or text G tried at the cursor
mgoal:  INC STEP
        BNE @1
        JSR mslow
@1:     SEC
        LDA G
        SBC #2
        STA Q
        LDA G+1
        SBC #0
        STA Q+1
        LDY #1
        LDA (Q),Y
        BMI @node
        STA L+1                 ; a text
        DEY
        LDA (Q),Y
        STA L
        CLC
        ADC CUR
        STA NCUR
        LDA L+1
        ADC CUR+1
        STA NCUR+1
        LDA SUBL
        CMP NCUR
        LDA SUBL+1
        SBC NCUR+1
        BCC mfail
        JSR atcur
        JSR cmpeq
        BNE mfail
mnext:: .movw NCUR,CUR
        JMP msucc
@node:  LDY #0
        LDA (G),Y
        ASL
        TAX
        LDA nptab+1,X
        PHA
        LDA nptab,X
        PHA
        INY
        RTS
; mfail: the last choice; none: the next start
mfail:  LDX CHP
        BEQ @1
        LDA MP,X
        STA CHP
        LDA MNL,X
        STA G
        LDA MNH,X
        STA G+1
        LDA MCL,X
        STA CUR
        LDA MCH,X
        STA CUR+1
        LDA MK,X
        STA KK
        LDA MA,X
        STA ASGN
        DEX
        STX MSP
        JMP mgoal
@1:     LDA KV+K_ANCH
        ORA KV+K_ANCH+1
        ORA KV+K_ANCH+2
        BNE @no
        LDA MST
        CMP SUBL
        LDA MST+1
        SBC SUBL+1
        BCS @no
        .incw MST
        JMP match_start
@no:    JMP fail
; msucc: G matched up to the cursor: what comes after it
msucc:  LDX KK
        BEQ mdone
        LDA MK,X
        STA KK
        LDA MNL,X
        STA G
        LDA MNH,X
        STA G+1
        LDA MA,X
        BNE @sp
@0:     CPX MSP                 ; (on top, no choice above it: its place free)
        BNE @1
        DEC MSP
@1:     JMP mgoal
@sp:    CMP #2
        BCC @asg
        BNE @now
        LDA CUR                 ; ARBNO: one that took nothing: no
        CMP MCL,X
        BNE @0
        LDA CUR+1
        CMP MCH,X
        BNE @0
        JMP mfail
@now:   LDA MCL,X               ; P $ X
        STA SB
        LDA MCH,X
        STA SB+1
        CPX MSP
        BNE @n1
        DEC MSP
@n1:    SEC
        LDA CUR
        SBC SB
        STA SN
        LDA CUR+1
        SBC SB+1
        STA SN+1
        LDA #8
        JSR asgpart
        JSR subj
        JMP msucc
@asg:   LDY ASGN                ; the end of P . X: a line in the list
        CPY #AMAX
        BCS @many
        LDA MCL,X
        STA ASL_,Y
        LDA MCH,X
        STA ASH,Y
        LDA CUR
        STA AEL,Y
        LDA CUR+1
        STA AEH,Y
        CPX MSP
        BNE @2
        DEC MSP
@2:     LDA G
        STA ANL,Y
        LDA G+1
        STA ANH,Y
        INC ASGN
        JMP msucc
@many:  .err "TOO MANY . IN A MATCH"
; mdone: a match: now the . assignments
mdone:  LDA ABAS
        STA AI
@1:     LDX AI
        CPX ASGN
        BNE @2
        JMP mend
@2:     LDA ANL,X
        STA G
        LDA ANH,X
        STA G+1
        LDA ASL_,X
        STA SB
        LDA ASH,X
        STA SB+1
        SEC
        LDA AEL,X
        SBC SB
        STA SN
        LDA AEH,X
        SBC SB+1
        STA SN+1
        LDA #8
        JSR asgpart
        INC AI
        BNE @1
; asgpart: the name in the node G (A bytes on) gets the subject's part SB, SN
asgpart: JSR gname_
        JSR subjp
        JMP asgv
subjp:  JSR push                ; that part pushed
        LDY SBX
        LDA #T_TEXT
        STA S0,X
        LDA S1,Y
        STA S1,X
        LDA S2,Y
        STA S2,X
        JMP subs
gname_: CLC                     ; the descriptor A bytes into G pushed
        ADC G
        STA D
        LDA G+1
        ADC #0
        STA D+1
        JMP pushd
; subj: SUBP, SUBL the subject (it may have moved)
subj:   LDX SBX
        JSR lds
        .movw P,SUBP
        .movw L,SUBL
        RTS
; atcur: P the subject at the cursor
atcur:  CLC
        LDA SUBP
        ADC CUR
        STA P
        LDA SUBP+1
        ADC CUR+1
        STA P+1
        RTS
; cmpeq: Z set: the L bytes at P and G are the same
cmpeq:  LDY #0
        LDX L+1
        BEQ @2
@1:     LDA (P),Y
        CMP (G),Y
        BNE @9
        INY
        BNE @1
        INC P+1
        INC G+1
        DEX
        BNE @1
@2:     CPY L
        BEQ @9
        LDA (P),Y
        CMP (G),Y
        BNE @9
        INY
        BNE @2
@9:     RTS
; mslow: each 256 steps: RUN/STOP, &MATCHLIMIT
mslow:  INC STEP+1
        BNE mchk
        INC STEP+2
mchk::  JSR STOP
        BNE @2
        JMP brk
@2:     LDA KV+K_MATL+1
        CMP STEP+1
        LDA KV+K_MATL+2
        SBC STEP+2
        BCC mlong
        RTS
mlong:: .err "MATCH TOO LONG"
; mpush: X a new place on the matcher's stack, for the node the
; descriptor at G + Y has; KK with it
mpush:  LDX MSP
        INX
        BEQ mdeep
        STX MSP
        LDA (G),Y
        STA MNL,X
        INY
        LDA (G),Y
        STA MNH,X
        LDA KK
        STA MK,X
        RTS
mdeep:: .err "MATCH TOO DEEP"
mleft:  LDY #5                  ; the left one of two, now
        LDA (G),Y
        TAX
        INY
        LDA (G),Y
        STA G+1
        STX G
        JMP mgoal
m_cat:  LDY #9
        JSR mpush
        LDA #0
        STA MA,X
        STX KK
        JMP mleft
m_alt:  LDY #9
        JSR mpush
        JSR mchoice
mcur:   JSR mcurs
        JMP mleft
; mself: the node G itself a new place, as a choice; mchoice: X a choice
mself:  JSR mpushg
mchoice: LDA ASGN
        STA MA,X
        LDA CHP
        STA MP,X
        STX CHP
        RTS
mpushg: LDY #0
        JSR mpush
        LDA G
        STA MNL,X
        LDA G+1
        STA MNH,X
        RTS
mcurs:  LDA CUR
        STA MCL,X
        LDA CUR+1
        STA MCH,X
        RTS
m_asg:  LDA #1
        .byte $2C
m_iasg: LDA #3
        PHA
        JSR mpushg
        PLA
mafter: STA MA,X
        STX KK
        JMP mcur
m_more: LDY #9                  ; ARBNO: P, then this again
        JSR mpush
        LDA #2
        BNE mafter
m_at:   LDA #4                  ; @X
        JSR gname_
        JSR push
        LDA #T_INT_
        STA S0,X
        LDA CUR
        STA S1,X
        LDA CUR+1
        STA S2,X
        LDA #0
        STA S3,X
        JSR asgv
        JSR subj
        JMP msucc
m_arb:  LDA CUR                 ; ARB: nothing; then one more each time
        CMP SUBL
        LDA CUR+1
        SBC SUBL+1
        BCS @9
        JSR mself
        JSR mcurs
        INC MCL,X
        BNE @9
        INC MCH,X
@9:     JMP msucc
m_fence: .movi abnode,G         ; FENCE: going back past it: no match
m_succeed: JSR mself            ; SUCCEED: here again and again
        JSR mcurs
        JMP msucc
m_abort: JMP fail
m_fail: JMP mfail
; BAL: a character, or from a ( to its ); then one more each time
m_bal:  JSR inset
        BCS @no
        LDA #0
        STA T0
@1:     LDY #0
        LDA (P),Y
        CMP #'('
        BNE @2
        INC T0
@2:     CMP #')'
        BNE @3
        DEC T0
        BMI @no
@3:     JSR inmore
        LDA T0
        BEQ @4
        BCC @1
@no:    JMP mfail
@4:     PHP
        JSR psub
        PLP
        BCS @5                  ; (the end: no more)
        JSR mself
        JSR mcurs
@5:     JMP msucc
; *X: its value now; other expressions: their code, the match in a frame
m_defv: LDY #5
        LDA (G),Y
        STA E
        INY
        LDA (G),Y
        STA E+1
        JSR valof
mval:   LDX SPX                 ; the value on top is the pattern
        JSR topat
        LDA S1,X
        STA G
        LDA S2,X
        STA G+1
        DEC SPX
        JSR subj
        JMP mgoal
m_expr: LDA SPX
        STA FXN
        LDA #4                  ; (its code on top: it may move)
        JSR gname_
        LDA #0                  ; (nothing more in the frame)
        LDX #BLKM
        JSR frame
        LDX SPX
        LDA S1,X
        STA IP
        LDA S2,X
        STA IP+1
        .movi evfcode,FAILA
        LDA MSP
        STA MBAS
        LDA ASGN
        STA ABAS
        LDA #0
        STA SPX
        RTS
op_evx: LDX SPX
        JSR hold
        LDX #BLKM
        JSR unframe
        JSR unhold
        JMP mval
op_evf: LDX #BLKM
        JSR unframe
        JSR subj
        JMP mfail

; ---------------- REGEX ----------------
; A node: its number, its program (made once, by rx_compile). RXID: the one
; whose program is in rx_prog now
f_regex: LDX SPX
        JSR isnull              ; .G: the groups into an array
        BEQ @00
        JSR op_nind
@00:    LDX SPX
        DEX
        JSR tostr
        JSR lds
        LDA L+1
        BEQ @0
        JMP illarg
@0:     JSR allocl              ; the keys' signs as the engine's: | { }
        LDX SPX
        DEX
        JSR lds
        LDY #0
@1:     CPY L
        BEQ @4
        LDA (P),Y
        LDX #2
@2:     CMP rxkey,X
        BNE @3
        LDA rxsign,X
        BNE @3a
@3:     DEX
        BPL @2
@3a:    STA (NEW),Y
        INY
        BNE @1
@4:     .movw NEW,P
        LDA L
        JSR rx_compile
        BCS @bad
        LDA rx_ngrp
        PHA
        LDA rx_n
        STA PIX
        .incw RXC
        LDA RXC
        ORA RXC+1
        BNE @5
        INC RXC
@5:     .movw RXC,RXID
        LDA PIX
        LDX #0
        LDY #0
        JSR alloc
        LDY PIX
@6:     DEY
        LDA rx_prog,Y
        STA (NEW),Y
        TYA
        BNE @6
        LDX SPX
        DEX
        JSR setnew
        .movw RXC,N
        PLA
        STA N+2
        LDA #NP_REGEX
        STA NOP
        JMP node2a
@bad:   TAX                     ; ?REGEX: ) MISSING AT 3
        LDA rx_epos
        STA N
        LDA #0
        STA N+1
        STA N+2
        .incw N
        LDY #0
@7:     DEX
        BEQ @9
@8:     LDA rxmsg,Y
        INY
        CMP #0
        BNE @8
        BEQ @7
@9:     LDA rxmsg,Y
        STA NAME,X
        INY
        INX
        CMP #0
        BNE @9
        DEX
        LDY #0
@10:    LDA rxat,Y
        STA NAME,X
        INX
        INY
        CPY #4
        BNE @10
        STX PIX
        JSR itoa
        LDX PIX
        LDY #0
@11:    LDA DBUF,Y
        STA NAME,X
        INX
        INY
        CPY DLEN
        BNE @11
        LDA #0
        STA NAME,X
        .err "REGEX:"
rxkey:  .byte $DD,$BA,$C0       ; (SHIFT and -, @, *)
rxsign: .byte $7C,$7B,$7D
rxat:   .byte " AT "
rxmsg:  .byte ") MISSING",0,"NO ( FOR )",0,"NOTHING TO REPEAT",0,"REPEATED TWICE",0
        .byte "] MISSING",0,"RANGE BACKWARDS",0,"UNKNOWN ",$5C,0,"MORE THAN 9 ( )",0
        .byte "TOO LONG",0,"( ) TOO DEEP",0,"MOST BELOW LEAST",0,"NO SUCH GROUP",0
; m_regex: the engine at the cursor. It sees the whole subject, or when that
; is longer than 254 the 254 from the character before the cursor on
m_regex: LDA (G),Y
        INY
        CMP RXID
        BNE @load
        LDA (G),Y
        CMP RXID+1
        BEQ @1
@load:  LDY #1
        LDA (G),Y
        STA RXID
        INY
        LDA (G),Y
        STA RXID+1
        LDY #5
        LDA (G),Y
        STA P
        SEC
        SBC #2
        STA Q
        INY
        LDA (G),Y
        STA P+1
        SBC #0
        STA Q+1
        LDY #0
        LDA (Q),Y
        TAY
@l1:    DEY
        LDA (P),Y
        STA rx_prog,Y
        TYA
        BNE @l1
@1:     LDA #0                  ; NCUR where its text starts, X the cursor in
        STA NCUR                ;  it, PIX its length, FXN 1: not to the end
        STA NCUR+1
        STA FXN
        LDX CUR
        LDA SUBL+1
        BNE @2
        LDA SUBL
        CMP #255
        BCC @4
@2:     LDX #0
        LDA CUR
        ORA CUR+1
        BEQ @3
        .movw CUR,NCUR
        .decw NCUR
        INX
@3:     SEC
        LDA SUBL
        SBC NCUR
        TAY
        LDA SUBL+1
        SBC NCUR+1
        BNE @3a
        TYA
        CMP #255
        BCC @4
@3a:    INC FXN
        LDA #254
@4:     STA PIX
        STX rx_start
        CLC
        LDA SUBP
        ADC NCUR
        STA P
        LDA SUBP+1
        ADC NCUR+1
        STA P+1
        SEC                     ; the steps left
        LDA KV+K_MATL
        SBC STEP
        STA rx_limit
        LDA KV+K_MATL+1
        SBC STEP+1
        STA rx_limit+1
        LDA KV+K_MATL+2
        SBC STEP+2
        BMI @long
        BNE @5
        LDA rx_limit
        ORA rx_limit+1
        BNE @6
@long:  JMP mlong
@5:     LDA #$FF
        STA rx_limit
        STA rx_limit+1
@6:     LDA PIX
        JSR rx_exec
        BCS @err
        PHA
        CLC
        LDA STEP
        ADC rx_steps
        STA STEP
        LDA STEP+1
        ADC rx_steps+1
        STA STEP+1
        BCC @7
        INC STEP+2
@7:     JSR mchk
        PLA
        BEQ @no
        LDA rx_slot+1
        LDX FXN
        BEQ @8
        CMP #254                ; (to the end of what it sees: more there)
        BNE @8
        JMP chkmax_long
@8:     CLC
        ADC NCUR
        STA CUR
        LDA NCUR+1
        ADC #0
        STA CUR+1
        LDY #8
        LDA (G),Y
        BNE @g
        JMP msucc
@g:     LDY #3                  ; the groups: an array, its name below it
        LDA (G),Y
        STA T0
        LDA #0
        STA T1
        STA T2
        STA AI
        LDA #8
        JSR gname_
        JSR op_null
        JSR newarr
        LDX SPX
        LDA #T_ARR
        JSR setobj
@g1:    LDX SPX
        LDA S1,X
        STA D
        LDA S2,X
        STA D+1
        LDY #1
        LDA AI
        CMP (D),Y
        BEQ @g2
        INC AI
        LDA AI
        ASL
        TAX
        LDA rx_slot,X
        CMP #$FF                ; (not taken: no text)
        BEQ @g1
        CLC
        ADC NCUR
        STA SB
        LDA NCUR+1
        ADC #0
        STA SB+1
        SEC
        LDA rx_slot+1,X
        SBC rx_slot,X
        STA SN
        LDA #0
        STA SN+1
        JSR subjp
        LDX SPX
        LDA AI
        ASL
        ASL
        ADC S1-1,X
        STA E
        LDA S2-1,X
        ADC #0
        STA E+1
        JSR stelem
        DEC SPX
        JMP @g1
@g2:    JSR asgv
        JSR subj
        JMP msucc
@no:    JMP mfail
@err:   CMP #RXE_STEPS
        BEQ @long
        JMP mdeep

; ---------------- frames, functions ----------------
; A frame: a value list in the heap: the frame before it (its 4th byte: how
; much of the evaluation stack is in it), the state BLK in threes, the
; evaluation stack, then a call's old values.
; frame: X threes, FXN of the stack, room for A values more; TO after them
frame:  STX FBK
        SEC                     ; (the link)
        ADC FBK
        ADC FXN                 ; (255 at most: 24 + 9 + 96)
        LDX #0
        STX T0
        ASL
        ROL T0
        ASL
        ROL T0
        LDX T0
        LDY #$80
        JSR alloc
        .movw NEW,TO
        LDY #0
        LDA #T_PAT
        STA (TO),Y
        INY
        LDA FRM
        STA (TO),Y
        INY
        LDA FRM+1
        STA (TO),Y
        INY
        LDA FXN
        STA (TO),Y
        JSR to4
        LDX #0
@1:     LDY #0
        LDA #T_INT_
        CPX #6
        BCS @1a
        LDA #T_ELEM             ; (IP, FAILA)
@1a:    STA (TO),Y
@2:     LDA BLK,X
        INX
        INY
        STA (TO),Y
        CPY #3
        BNE @2
        JSR to4
        DEC FBK
        BNE @1
        LDX #0
@4:     CPX FXN
        BEQ @5
        INX
        JSR putd
        JMP @4
@5:     .movw NEW,FRM
        RTS
to4:    CLC
        LDA TO
        ADC #4
        STA TO
        BCC @1
        INC TO+1
@1:     RTS
; putd: the value at X to TO; getd: the one at FR to X
putd:   LDY #0
        LDA S0,X
        STA (TO),Y
        INY
        LDA S1,X
        STA (TO),Y
        INY
        LDA S2,X
        STA (TO),Y
        INY
        LDA S3,X
        STA (TO),Y
        JMP to4
getd:   LDY #0
        LDA (FR),Y
        STA S0,X
        INY
        LDA (FR),Y
        STA S1,X
        INY
        LDA (FR),Y
        STA S2,X
        INY
        LDA (FR),Y
        STA S3,X
fr4:    CLC
        LDA FR
        ADC #4
        STA FR
        BCC @1
        INC FR+1
@1:     RTS
; unframe: X threes and the stack back from the last frame, the frame left;
; FR after them (it is still there until the next alloc)
unframe: STX FBK
        LDA FRM
        STA FR
        LDA FRM+1
        STA FR+1
        LDY #1
        LDA (FR),Y
        STA FRM
        INY
        LDA (FR),Y
        STA FRM+1
        INY
        LDA (FR),Y
        STA FXN
        JSR fr4
        LDX #0
@1:     LDY #0
@2:     INY
        LDA (FR),Y
        STA BLK,X
        INX
        CPY #3
        BNE @2
        JSR fr4
        DEC FBK
        BNE @1
        LDX #0
@3:     STX SPX
        CPX FXN
        BEQ @4
        INX
        JSR getd
        JMP @3
@4:     RTS
hold:   LDA S0,X
        STA HOLD
        LDA S1,X
        STA HOLD+1
        LDA S2,X
        STA HOLD+2
        LDA S3,X
        STA HOLD+3
        RTS
unhold: JSR push
        LDA HOLD
        STA S0,X
        LDA HOLD+1
        STA S1,X
        LDA HOLD+2
        STA S2,X
        LDA HOLD+3
        STA S3,X
        RTS
; dfent: E the function DFP's name A (0: itself)
dfent:  ASL
        ADC #DF_E
        TAY
        LDA (DFP),Y
        STA E
        INY
        LDA (DFP),Y
        STA E+1
        RTS
; op_call: the function E with the values on top: its names' values into a
; frame, the arguments into the names, on at its label
; (op_ncal: the same where a name is asked: a field's place)
op_ncal: LDA #1
        .byte $2C
op_call: LDA #0
        STA NCF
        JSR geta
        JSR fetch
        STA NIX
        LDY #VE_D
        LDA (E),Y
        STA DFP
        INY
        LDA (E),Y
        STA DFP+1
        BNE @1
        JSR enname
        .err "NO SUCH FUNCTION:"
@1:     LDY #DF_NP              ; as many as it takes
        LDA NIX
        CMP (DFP),Y
        BEQ @3
        BCC @2
        DEC SPX
        DEC NIX
        JMP @1
@2:     JSR op_null
        INC NIX
        JMP @1
@3:     LDY #DF_L+1
        LDA (DFP),Y
        BNE @3b
        DEY
        LDA (DFP),Y
        BEQ dmake
        JMP dfield
@3b:    SEC
        LDA SPX
        SBC NIX
        STA FXN
        LDY #DF_N
        LDA (DFP),Y
        LDX #BLKC
        JSR frame
        LDA #0                  ; the old values
@4:     STA AI
        JSR dfent
        JSR pushv
        JSR putd
        DEC SPX
        INC AI
        LDA AI
        LDY #DF_N
        CMP (DFP),Y
        BNE @4
        JSR op_null             ; the new ones
        LDA #0
@5:     STA AI
        JSR dfent
        LDX SPX
        LDA AI
        BEQ @6
        CMP NIX
        BEQ @7
        BCS @6
@7:     CLC
        ADC FXN
        TAX
@6:     JSR stval
        INC AI
        LDA AI
        LDY #DF_N
        CMP (DFP),Y
        BNE @5
        LDA #0
        STA SPX
        LDA DFP
        STA CDEFL
        LDA DFP+1
        STA CDEFH
        .incw FLEV
        LDY #DF_L
        LDA (DFP),Y
        STA E
        INY
        LDA (DFP),Y
        STA E+1
        JMP jlabel
; dmake: a record of the type DFP, the NIX values on top in it
dmake:  LDA NIX
        ASL
        ASL
        ADC #4
        LDX #0
        LDY #$80
        JSR alloc
        .movw NEW,TO
        LDY #0
        LDA #T_INT_
        STA (TO),Y
        INY
        LDA DFP
        STA (TO),Y
        INY
        LDA DFP+1
        STA (TO),Y
        JSR to4
        SEC
        LDA SPX
        SBC NIX
        STA SPX
        TAX
@1:     DEC NIX
        BMI @2
        INX
        JSR putd
        JMP @1
@2:     JSR push
        LDA #T_DAT
        JMP setobj
; dfield: the field E of the record on top: its value, or its name (NCF)
dfield: LDX SPX
        LDA S0,X
        CMP #T_DAT
        BNE @ill
        JSR dtyp
        LDY #DF_N
        LDA (DFP),Y
        STA T0
        LDY #DF_E
@1:     DEC T0
        BEQ @ill
        LDA #4
        JSR dadd
        INY
        INY
        LDA (DFP),Y
        CMP E
        BNE @1
        INY
        LDA (DFP),Y
        DEY
        CMP E+1
        BNE @1
        DEC SPX
        LDA NCF
        BNE @2
        JMP pushd
@2:     JMP pushel
@ill:   JMP illtype
; dtyp: D the record at X, DFP its type
dtyp:   LDA S1,X
        STA D
        LDA S2,X
        STA D+1
        LDY #1
        LDA (D),Y
        STA DFP
        INY
        LDA (D),Y
        STA DFP+1
        RTS
dfld:   .byte 1,0,1,1           ; (a field's DF_*)
; RETURN, FRETURN: the value of the function's name is the call's; the call
; fails
op_ret: LDA #0
        .byte $2C
op_fret: LDA #1
        STA LMK
        LDA CDEFL
        STA DFP
        LDA CDEFH
        STA DFP+1
        BNE @1
        .err "RETURN WITHOUT A CALL"
@1:     LDA #0
        JSR dfent
        JSR pushv
        JSR hold
        LDX #BLKC
        JSR unframe
        LDA #0
@2:     STA AI
        JSR dfent
        JSR push
        JSR getd
        JSR stval
        DEC SPX
        INC AI
        LDA AI
        LDY #DF_N
        CMP (DFP),Y
        BNE @2
        .decw FLEV
        LDA LMK
        BNE @3
        JMP unhold
@3:     JMP fail
; DATA('NODE(VALUE,NEXT)'): as DEFINE, the fields' names get functions too
f_data: JSR op_null
        LDA #1
        .byte $2C
; DEFINE('F(A,B)C', 'LABEL')
f_define: LDA #0
        STA DTF
        LDX SPX
        LDA S0,X
        CMP #T_NAME             ; (.L)
        BEQ @0
        JSR tostr
@0:
        LDA #DF_E
        STA FXN
        LDA #0
        STA PIX
        JSR @name
        CMP #'('
        BNE @ill
        JSR @use
        JSR @add
        BEQ @ill
@2:     JSR @name               ; the arguments
        PHA
        LDA DTF
        BEQ @2a
        JSR @use
@2a:    JSR @add
        PLA
        CMP #','
        BEQ @2
        CMP #')'
        BNE @ill
        LDA FXN
        SEC
        SBC #DF_E+2
        LSR
        STA FNB+DF_NP
        LDX DTF
        BEQ @3
        ADC #1                  ; (C clear)
        STA FNB+DF_N
        LDA #0
        STA FNB+DF_L
        STA FNB+DF_L+1
        BEQ @d
@3:     JSR @name               ; the locals
        PHA
        JSR @add
        PLA
        CMP #','
        BEQ @3
        CMP #0
        BNE @ill
        LDA FXN
        SEC
        SBC #DF_E
        LSR
        STA FNB+DF_N
        LDX SPX                 ; its label: its name when none is given
        JSR isnull
        BEQ @4
        JSR strname
        JMP @5
@4:     LDA FNB+DF_E
        STA E
        LDA FNB+DF_E+1
        STA E+1
@5:     LDA E
        STA FNB+DF_L
        LDA E+1
        STA FNB+DF_L+1
@d:     LDA FXN
        JSR newent
        CLC
        LDA E
        ADC #VE_NM
        STA E
        BCC @6
        INC E+1
@6:     LDY FXN
@7:     DEY
        LDA FNB,Y
        STA (E),Y
        CPY #0
        BNE @7
        LDX #DF_E
@8:     LDA FNB,X
        STA P
        LDA FNB+1,X
        STA P+1
        LDY #VE_D+1             ; (the high byte first: it is what is asked)
        LDA E+1
        STA (P),Y
        DEY
        LDA E
        STA (P),Y
        .movi dfld,E
        INX
        INX
        LDA DTF
        BEQ @9
        CPX FXN
        BNE @8
@9:     JMP yes1
@use:   LDA #<fntab
        STA Z0
        LDA #>fntab
        STA Z0+1
        JSR lookup
        BCC @u9
        .err "IN USE:"
@u9:    RTS
@ill:   JMP illarg
@add:   LDA NLEN                ; Z set: no name
        BEQ @a9
        JSR findvar
        LDX FXN
        CPX #DF_E+44
        BCS @many
        LDA E
        STA FNB,X
        LDA E+1
        STA FNB+1,X
        INX
        INX
        STX FXN
@a9:    RTS
@many:  .err "TOO MANY NAMES"
; NAME, NLEN the next name in the text below the top; A what ends it (0:
; the text's end)
@name:  LDX SPX
        DEX
        JSR tostr
        JSR lds
        LDA L+1
        BNE @ill
        LDX #0
@n1:    LDY PIX
        CPY L
        BEQ @n3
        INC PIX
        LDA (P),Y
        CMP #32
        BEQ @n1
        JSR isname
        BCC @n4
        CPX #NMAX
        BCS @ill
        STA NAME,X
        INX
        BNE @n1
@n3:    LDA #0
@n4:    PHA
        JSR gnend
        PLA
        RTS
; the ones with a number: (G),Y its low byte
m_len:  CLC
        LDA (G),Y
        ADC CUR
        STA NCUR
        INY
        LDA (G),Y
        ADC CUR+1
        STA NCUR+1
        BMI mno                 ; (past 32767)
mto:    LDA SUBL                ; to NCUR, if that is in the text
        CMP NCUR
        LDA SUBL+1
        SBC NCUR+1
        BCC mno
        JMP mnext
mno:    JMP mfail
m_pos:  JSR mnum
mat:    LDA NCUR                ; the cursor at NCUR?
        CMP CUR
        BNE mno
        LDA NCUR+1
        CMP CUR+1
        BNE mno
        JMP msucc
m_rpos: JSR mrnum
        BCC mno
        BCS mat
m_tab:  JSR mnum
mfwd:   LDA NCUR                ; on to NCUR, not back
        CMP CUR
        LDA NCUR+1
        SBC CUR+1
        BCC mno
        BCS mto
m_rtab: JSR mrnum
        BCC mno
        BCS mfwd
m_rem:  .movw SUBL,CUR
        JMP msucc
mnum:   LDA (G),Y
        STA NCUR
        INY
        LDA (G),Y
        STA NCUR+1
        RTS
mrnum:  SEC                     ; the number from the text's end
        LDA SUBL
        SBC (G),Y
        STA NCUR
        INY
        LDA SUBL+1
        SBC (G),Y
        STA NCUR+1
        RTS
; the ones with a set
m_any:  JSR inset
        BCS mno
        BEQ mno
one:    .incw CUR
        JMP msucc
m_notany: JSR inset
        BCS mno
        BNE mno
        BEQ one
m_span: JSR inset
        BCS mno
        BEQ mno
@1:     JSR inmore
        BCS @2
        BNE @1
@2:     JMP mhere
m_break: JSR inset
        BCS mno
        BNE @2
@1:     JSR inmore
        BCS mno
        BEQ @1
@2:     JMP mhere
mhere:  JSR psub
        JMP msucc
psub:   SEC                     ; the cursor where P is
        LDA P
        SBC SUBP
        STA CUR
        LDA P+1
        SBC SUBP+1
        STA CUR+1
        RTS
; inset: SETP the node's set, P at the cursor: C set: at the end; else Z
; clear: the character is in it. inmore: the next character
inset:  LDY #5
        LDA (G),Y
        STA SETP
        INY
        LDA (G),Y
        STA SETP+1
        CLC
        LDA SUBP
        ADC SUBL
        STA SCE
        LDA SUBP+1
        ADC SUBL+1
        STA SCE+1
        JSR atcur
        JMP intest
inmore: .incw P
intest: LDA P
        CMP SCE
        BNE @1
        LDA P+1
        CMP SCE+1
        BEQ @9                  ; (C set)
@1:     LDY #0
        LDA (P),Y
        TAX
        LSR
        LSR
        LSR
        TAY
        TXA
        AND #7
        TAX
        LDA (SETP),Y
        AND bits,X
        CLC
@9:     RTS

; ---------------- arrays and tables ----------------
; An array: a number (the rows; the high byte: the columns, 0: one index
; only), then its values, a row after the other. A table: its count, the
; first and the last entry, 32 chains; an entry: key, value, the next in
; the chain, the next in the order they came.
TB_N   = 0
TB_FST = 4
TB_LST = 8
TB_CH  = 12
TBSIZE = 140
pushd:  JSR push                ; the descriptor D pushed
        LDY #0
        LDA (D),Y
        STA S0,X
        INY
        LDA (D),Y
        STA S1,X
        INY
        LDA (D),Y
        STA S2,X
        INY
        LDA (D),Y
        STA S3,X
        RTS
op_idx: LDA #0
        JSR locate
        BCC @1
        JSR @pop
        JSR pushd
        RTS
@1:     JSR @pop                ; no such key: no text
        JMP op_null
@pop:   SEC
        LDA SPX
        SBC NIX
        STA SPX
        DEC SPX
        RTS
op_nidx: LDA #1
        JSR locate
        JSR op_idx_pop
pushel: JSR push
        LDA #T_ELEM
        STA S0,X
        LDA D
        STA S1,X
        LDA D+1
        STA S2,X
        RTS
; locate: D the place of the element: the container, 1 or 2 indexes on top
; (NIX). A 1: a new entry when the table has none; 0: C clear then
locate: STA LMK
        JSR fetch
        STA NIX
        SEC
        LDA SPX
        SBC NIX
        TAX
        LDA S1,X
        STA A1
        LDA S2,X
        STA A1+1
        LDA S0,X
        CMP #T_TAB
        BEQ ltab
        CMP #T_ARR
        BEQ @a
        .err "NOT AN ARRAY OR A TABLE"
@a:     LDX SPX
        JSR tonum               ; (a number's text makes no new object)
        LDY #3
        LDA (A1),Y              ; two indexes for two dimensions
        BEQ @a1
        LDX NIX
        DEX
        BEQ @ix
        JSR @chk                ; the column
        LDX N
        DEX
        STX T0
        LDX SPX
        DEX
        JSR tonum               ; (T1 is atoi's)
        LDY #3
        LDA (A1),Y
        STA T1
        JSR @rows
        LDA #0                  ; (row - 1) * the columns + the column - 1
        STA P
        STA P+1
        LDX T1
@m:     CLC
        LDA P
        ADC N
        STA P
        LDA P+1
        ADC N+1
        STA P+1
        DEX
        BNE @m
        CLC
        LDA P
        ADC T0
        STA P
        BCC @a2
        INC P+1
        BNE @a2
@a1:    LDX NIX
        DEX
        BNE @ix
        JSR @rows
        .movw N,P
@a2:    LDX #2                  ; * 4 + 4
@a3:    ASL P
        ROL P+1
        DEX
        BNE @a3
        CLC
        LDA P
        ADC #4
        STA P
        BCC @a4
        INC P+1
        CLC
@a4:    LDA A1
        ADC P
        STA D
        LDA A1+1
        ADC P+1
        STA D+1
        SEC
        RTS
@ix:    .err "WRONG NUMBER OF INDEXES"
@chk:   LDY #3                  ; 1 to the byte there: else it fails
        LDA N+2
        ORA N+1
        BNE @out
        LDA N
        BEQ @out
        LDA (A1),Y
        CMP N
        BCC @out
        RTS
@out:   JMP fail
@rows:  LDA N+2                 ; N 1 to the rows; then less 1
        BNE @out
        LDA N
        ORA N+1
        BEQ @out
        LDY #1
        LDA (A1),Y
        CMP N
        INY
        LDA (A1),Y
        SBC N+1
        BCC @out
        .decw N
        RTS
ltab:   LDX NIX
        DEX
        BNE locate_ix
        LDX SPX                 ; the key's chain
        LDA S0,X
        CMP #T_INT_
        BEQ @i
        CMP #T_TEXT
        BEQ @t
        JMP illtype
@i:     LDA S1,X
        JMP @h
@t:     JSR lds
        LDA #0
        LDY L
@t1:    DEY
        CPY #$FF
        BEQ @h
        ASL
        ADC (P),Y
        JMP @t1
@h:     AND #31
        ASL
        ASL
        ADC #TB_CH
        STA HY
        TAY
        LDA (A1),Y
@l:     CMP #T_NOD              ; along it (D an entry)
        BNE ltab_no
        INY
        LDA (A1),Y
        STA D
        INY
        LDA (A1),Y
        STA D+1
        JSR pushd
        JSR same
        PHP
        DEC SPX
        PLP
        BEQ @yes
        LDY #8
        .movw D,A1
        LDA (A1),Y
        JMP @l
@yes:   LDA #4
dadd:   CLC
        ADC D
        STA D
        BCC @1
        INC D+1
@1:     SEC
        RTS
ltab_no: LDA LMK
        BNE @1
        CLC
        RTS
@1:     LDA #16                 ; a new entry
        LDX #0
        LDY #$80
        JSR alloc
        LDX SPX
        LDY #0
        JSR nodeput             ; its key (Y 4 after it)
        LDA S3,X
        DEY
        STA (NEW),Y
        INY
        LDA #T_TEXT
        STA (NEW),Y
        INY
        LDA #<NULLS
        STA (NEW),Y
        INY
        LDA #>NULLS
        STA (NEW),Y
        INY
        LDA #0
        STA (NEW),Y
        LDA S1-1,X              ; (the table may have moved)
        STA A1
        LDA S2-1,X
        STA A1+1
        LDY HY                  ; first in its chain
        LDX #0
@2:     LDA (A1),Y
        STA DT,X
        INY
        INX
        CPX #4
        BNE @2
        LDY #8
        LDX #0
@3:     LDA DT,X
        STA (NEW),Y
        INY
        INX
        CPX #4
        BNE @3
        LDA #T_INT_             ; (12: the last one)
        STA (NEW),Y
        LDY HY
        JSR @ptr
        LDY #TB_N+1
        LDA (A1),Y
        INY
        ORA (A1),Y
        BNE @4
        LDY #TB_FST
        JSR @ptr
        JMP @5
@4:     LDY #TB_LST+1           ; after the last one
        LDA (A1),Y
        STA D
        INY
        LDA (A1),Y
        STA D+1
        LDY #12
        LDA #T_NOD
        STA (D),Y
        INY
        LDA NEW
        STA (D),Y
        INY
        LDA NEW+1
        STA (D),Y
@5:     LDY #TB_LST
        JSR @ptr
        LDY #TB_N+1
        CLC
        LDA (A1),Y
        ADC #1
        STA (A1),Y
        INY
        LDA (A1),Y
        ADC #0
        STA (A1),Y
        .movw NEW,D
        LDA #4
        JMP dadd
@ptr:   LDA #T_NOD
        STA (A1),Y
        INY
        LDA NEW
        STA (A1),Y
        INY
        LDA NEW+1
        STA (A1),Y
        RTS
; f_table: TABLE()
f_table: LDA #TBSIZE
        LDX #0
        LDY #$80
        JSR alloc
        LDY #TBSIZE-1
@1:     LDA #0
        STA (NEW),Y
        TYA
        AND #3
        BNE @2
        LDA #T_INT_
        STA (NEW),Y
@2:     DEY
        CPY #$FF
        BNE @1
        LDX SPX
        LDA #T_TAB
        JMP setobj
; newarr: an array of T0/T1 (the rows) and T2 (the columns, 0: one index),
; all values the top's
newarr: LDA T0
        STA P
        LDA T1
        STA P+1
        LDX T2
        BEQ @1
@0:     DEX
        BEQ @1
        CLC
        LDA P
        ADC T0
        STA P
        LDA P+1
        ADC T1
        STA P+1
        BCC @0
@big:   JMP oom
@1:     LDA P+1
        CMP #$1F                ; (its bytes: 32767 at most)
        BCS @big
        ASL P
        ROL P+1
        ASL P
        ROL P+1
        CLC
        LDA P
        ADC #4
        LDX P+1
        BCC @2
        INX
@2:     LDY #$80
        JSR alloc
        LDX SPX
        LDY #0
        LDA #T_INT_
        STA (NEW),Y
        INY
        LDA T0
        STA (NEW),Y
        INY
        LDA T1
        STA (NEW),Y
        INY
        LDA T2
        STA (NEW),Y
        CLC
        LDA NEW
        ADC #4
        STA D
        LDA NEW+1
        ADC #0
        STA D+1
@3:     LDA D
        CMP HTOP
        LDA D+1
        SBC HTOP+1
        BCS @9
        LDY #0
        LDA S0,X
        STA (D),Y
        INY
        LDA S1,X
        STA (D),Y
        INY
        LDA S2,X
        STA (D),Y
        INY
        LDA S3,X
        STA (D),Y
        LDA #4
        JSR dadd
        BCS @3
@9:     RTS
; f_array: ARRAY('10'), ARRAY('3,4'), ARRAY(10,'the values')
f_array: LDX SPX
        DEX
        JSR tostr
        JSR lds
        LDA L+1
        BNE @ill
        TAY
        STA N
        STA N+1
        STA N+2
        STA T2
        JSR @num
        LDA N
        STA T0
        LDA N+1
        STA T1
        CPY L
        BEQ @1
        LDA (P),Y
        CMP #','
        BNE @ill
        INY
        LDA #0
        STA N
        STA N+1
        JSR @num
        CPY L
        BNE @ill
        LDA N+1
        BNE @ill
        LDA N
        STA T2
@1:     JSR newarr
        DEC SPX
        LDX SPX
        LDA #T_ARR
        JMP setobj
@ill:   JMP illarg
@num:   LDA T2                  ; digits: N (not 0)
        PHA
@n1:    CPY L
        BEQ @n2
        LDA (P),Y
        JSR isdig
        BCC @n2
        STY SY
        JSR n10
        BNE @ill
        LDY SY
        INY
        BNE @n1
@n2:    PLA
        STA T2
        LDA N+2
        BNE @ill
        LDA N
        ORA N+1
        BEQ @ill
        RTS
; f_convert: CONVERT(T, 'ARRAY'): keys and values; 'STRING', 'INTEGER'
f_convert: LDX SPX
        JSR tostr
        JSR lds
        LDY #0
        LDA (P),Y
        DEC SPX
        LDX SPX
        CMP #'S'
        BNE @1
        JMP tostr
@1:     CMP #'I'
        BNE @2
        LDA S0,X
        CMP #T_INT_
        BEQ @r
        CMP #T_TEXT
        BNE @f
        JSR isnull
        BEQ @f
        JSR atoi
        BCC @f
        JMP putn
@2:     CMP #'A'
        BNE @f
        LDA S0,X
        CMP #T_ARR
        BEQ @r
        CMP #T_TAB
        BNE @f
        LDA S1,X
        STA A1
        LDA S2,X
        STA A1+1
        LDY #TB_N+1
        LDA (A1),Y
        STA T0
        INY
        LDA (A1),Y
        STA T1
        ORA T0
        BEQ @f                  ; (an empty table has none)
        LDA #2
        STA T2
        JSR op_null
        JSR newarr
        DEC SPX
        LDX SPX
        LDA S1,X
        STA A1
        LDA S2,X
        STA A1+1
        CLC
        LDA NEW
        ADC #4
        STA TO
        LDA NEW+1
        ADC #0
        STA TO+1
        LDY #TB_FST
@3:     LDA (A1),Y              ; the entries in their order
        CMP #T_NOD
        BNE @4
        INY
        LDA (A1),Y
        TAX
        INY
        LDA (A1),Y
        STA A1+1
        STA FR+1
        STX A1
        STX FR
        LDA #8
        STA CNT
        LDA #0
        STA CNT+1
        JSR cpy
        LDY #12
        BNE @3
@4:     LDX SPX
        LDA #T_ARR
        JMP setobj
@f:     JMP fail
@r:     RTS

; ---------------- functions ----------------
; Each finds its arguments on the stack and leaves its value in the first
; one's place. A test that holds gives no text, else the statement fails.
yes1:   DEC SPX                 ; (of two)
yes:    LDX SPX
        JMP setnull
no:     JMP fail
f_size: LDX SPX
        JSR tostr
        JSR lds
        .movw L,N
        LDA #0
        STA N+2
        JMP putn
f_integer: LDX SPX
        LDA S0,X
        CMP #T_INT_
        BEQ yes
        CMP #T_TEXT
        BNE no
        JSR lds
        LDA L
        ORA L+1
        BEQ no
        JSR atoi
        BCC no
        BCS yes
ncmp:   JSR bin2                ; the two numbers: Z set the same, N set less
        SEC
        LDA N
        SBC V
        STA N
        LDA N+1
        SBC V+1
        STA N+1
        LDA N+2
        SBC V+2
        BVC @1
        EOR #$80
        ORA #1
        RTS
@1:     BMI @9
        ORA N
        ORA N+1
        BEQ @9
        LDA #1
@9:     RTS
f_eq:   JSR ncmp
        BEQ yes
        BNE no
f_ne:   JSR ncmp
        BNE yes
        BEQ no
f_lt:   JSR ncmp
        BMI yes
        BPL no
f_ge:   JSR ncmp
        BPL yes
        BMI no
f_le:   JSR ncmp
        BMI yes
        BEQ yes
        BNE no
f_gt:   JSR ncmp
        BMI no
        BEQ no
        BNE yes
f_ident: JSR same
        BEQ yes1
        BNE no
f_differ: JSR same
        BNE yes1
        JMP no
; same: Z set: the two on top are the same: type and value
same:   LDX SPX
        LDA S0,X
        CMP S0-1,X
        BNE @9
        CMP #T_TEXT
        BEQ @t
        LDA S1,X
        CMP S1-1,X
        BNE @9
        LDA S2,X
        CMP S2-1,X
        BNE @9
        LDA S0,X
        CMP #T_INT_
        BNE @8
        LDA S3,X
        CMP S3-1,X
@9:     RTS
@8:     LDA #0
        RTS
@t:     JSR lds
        .movw P,G
        .movw L,CNT
        DEX
        JSR lds
        LDA L
        CMP CNT
        BNE @9
        LDA L+1
        CMP CNT+1
        BNE @9
        JMP cmpeq
; LGT(A,B): A after B in the alphabet
f_lgt:  LDX SPX
        JSR tostr
        DEX
        JSR tostr
        JSR lds
        .movw P,G
        .movw L,CNT
        INX
        JSR lds                 ; G, CNT the first; P, L the second
@1:     LDA CNT
        ORA CNT+1
        BEQ no                  ; (its end: not after)
        LDA L
        ORA L+1
        BEQ @yes
        LDY #0
        LDA (G),Y
        CMP (P),Y
        BCC @no
        BNE @yes
        .incw G
        .incw P
        .decw CNT
        .decw L
        JMP @1
@yes:   JMP yes1
@no:    JMP fail
f_dupl: LDX SPX
        DEX
        JSR tostr               ; (first: a number's digits take T0)
        INX
        JSR tonum
        LDA N+2
        BMI @no
        BNE @long
        DEX
        STX SX
        LDA N
        STA T0
        LDA N+1
        STA T1
        JSR lds
        LDA #0
        STA P
        STA P+1
        LDA L                   ; (no text: none however often)
        ORA L+1
        BEQ @0
        LDA T0
        ORA T1
        BEQ @0
@m:     CLC                     ; L * the count
        LDA P
        ADC L
        STA P
        LDA P+1
        ADC L+1
        STA P+1
        BMI @long
        SEC
        LDA T0
        SBC #1
        STA T0
        BCS @m1
        DEC T1
@m1:    ORA T1
        BNE @m
        .movw P,L
        JSR chkmax
        JSR allocl
        .movw NEW,TO
@c:     LDX SX
        JSR cpys
        LDA TO
        CMP HTOP
        BNE @c
        LDA TO+1
        CMP HTOP+1
        BNE @c
        DEC SPX
        LDX SPX
        JMP setnew
@0:     JMP yes1
@no:    JMP fail
@long:  JMP chkmax_long
f_reverse: LDX SPX
        JSR tostr
        JSR isnull
        BEQ @9
        JSR allocl
        LDX SPX
        JSR lds
        .movw HTOP,TO
@1:     .decw TO
        LDY #0
        LDA (P),Y
        STA (TO),Y
        .incw P
        .decw L
        LDA L
        ORA L+1
        BNE @1
        LDX SPX
        JMP setnew
@9:     RTS
; TRIM: the blanks at the end off
f_trim: LDX SPX
        JSR tostr
trimx:  JSR lds                 ; (the text at X)
        CLC
        LDA P
        ADC L
        STA P
        LDA P+1
        ADC L+1
        STA P+1
        .movw L,SN
        LDA #0
        STA SB
        STA SB+1
        TAY
@1:     LDA L
        ORA L+1
        BEQ @2
        .decw P
        LDA (P),Y
        CMP #32
        BNE @2
        .decw L
        JMP @1
@2:     LDA L                   ; (none: as it is)
        CMP SN
        BNE @3
        LDA L+1
        CMP SN+1
        BEQ @9
@3:     .movw L,SN
        JMP subs
@9:     RTS
; SUBSTR(S, FROM, N): no N: to the end
f_substr: LDX SPX
        JSR isnull
        BNE @1
        LDA #$FF                ; (all there is)
        STA SGN
        BNE @2
@1:     JSR tonum
        LDA #0
        STA SGN
        LDA N+2
        BNE @no
        .movw N,SN
@2:     LDA SGN
        PHA
        DEX
        JSR tonum
        PLA
        STA SGN
        LDA N+2
        BNE @no
        LDA N
        ORA N+1
        BEQ @no
        .decw N
        .movw N,SB
        DEX
        JSR tostr
        JSR lds
        SEC                     ; what is left from there
        LDA L
        SBC SB
        STA L
        LDA L+1
        SBC SB+1
        STA L+1
        BCC @no
        BIT SGN
        BPL @3
        .movw L,SN
@3:     LDA L
        CMP SN
        LDA L+1
        SBC SN+1
        BCC @no
        DEC SPX
        DEC SPX
        JMP subs
@no:    JMP fail
; LPAD, RPAD(S, N, C): S made N long with C (a blank) before, after it
f_lpad: LDA #1
        .byte $2C
f_rpad: LDA #0
        STA PADL
        LDX SPX
        JSR tostr
        JSR lds
        LDA #32
        LDY L+1
        BNE @1
        LDY L
        BEQ @2
@1:     LDY #0
        LDA (P),Y
@2:     STA PADC
        DEX
        JSR tonum
        LDA N+2
        BMI @as
        BNE @long
        .movw N,SN
        DEX
        JSR tostr
        JSR lds
        SEC                     ; the padding: SB
        LDA SN
        SBC L
        STA SB
        LDA SN+1
        SBC L+1
        STA SB+1
        BCC @as
        ORA SB
        BEQ @as
        .movw SN,L
        JSR chkmax
        JSR allocl
        .movw NEW,TO
        LDA PADL
        BEQ @r
        JSR @pad
@r:     LDX SPX
        DEX
        DEX
        JSR cpys
        LDA PADL
        BNE @e
        JSR @pad
@e:     DEC SPX
        DEC SPX
        LDX SPX
        JMP setnew
@as:    DEC SPX
        DEC SPX
        LDX SPX
        JMP tostr
@long:  JMP chkmax_long
@pad:   LDY #0
@p1:    LDA SB
        ORA SB+1
        BEQ @p9
        LDA PADC
        STA (TO),Y
        .incw TO
        .decw SB
        JMP @p1
@p9:    RTS
; REPLACE(S, A, B): each character of S that is in A: B's in that place
f_replace: LDX SPX
        JSR tostr
        DEX
        JSR tostr
        DEX
        JSR tostr
        JSR isnull
        BEQ @r
        INX
        JSR lds
        .movw L,CNT
        INX
        JSR lds
        LDA L
        ORA L+1
        BEQ @no
        LDA L
        CMP CNT
        BNE @no
        LDA L+1
        CMP CNT+1
        BNE @no
        LDX SPX
        DEX
        DEX
        JSR lds
        JSR allocl
        LDX SPX
        JSR lds                 ; G the new ones, FR the old ones
        .movw P,G
        DEX
        JSR lds
        .movw P,FR
        LDA L
        STA T0
        DEX
        JSR lds
        .movw NEW,TO
@1:     LDY #0
        LDA (P),Y
        LDY T0                  ; (from the last on; 256: 0)
@2:     DEY
        CMP (FR),Y
        BEQ @3
        CPY #0
        BNE @2
        BEQ @4
@3:     LDA (G),Y
@4:     LDY #0
        STA (TO),Y
        .incw P
        .incw TO
        .decw L
        LDA L
        ORA L+1
        BNE @1
        LDX SPX
        DEX
        DEX
        JSR setnew
@r:     DEC SPX
        DEC SPX
        RTS
@no:    JMP fail
; TIME(): jiffies since RUN (or the variables were cleared). A day's end
; between: a day (5184000) more
f_time: LDX SPX
        JSR setclk
        LDA N+2
        BPL @1
        .movi $1A00,V
        LDA #$4F
        STA V+2
        JSR addnv
@1:     JMP putn
setclk: PHP                     ; N the clock - its start (TSTART)
        SEI
        SEC
        LDA TIME+2
        SBC TSTART
        STA N
        LDA TIME+1
        SBC TSTART+1
        STA N+1
        LDA TIME
        SBC TSTART+2
        STA N+2
        PLP
        RTS
f_char: LDX SPX
        JSR tonum
        LDA N+1
        ORA N+2
        BNE @ill
        LDA #1
        LDX #0
        LDY #0
        JSR alloc
        LDY #0
        LDA N
        STA (NEW),Y
        LDX SPX
        JMP setnew
@ill:   JMP illarg
f_ord:  LDX SPX
        JSR tostr
        JSR isnull
        BNE @1
        JMP fail
@1:     LDY #0
        LDA (P),Y
        STA N
        STY N+1
        STY N+2
        JMP putn
f_datatype: LDX SPX             ; the top: its type's name (E kept)
        LDY S0,X
        CPY #T_DAT
        BEQ @d
        LDA dtlo,Y
        STA S1,X
        LDA dthi,Y
        STA S2,X
        LDA #T_TEXT
        STA S0,X
        RTS
@d:     LDA E
        PHA
        LDA E+1
        PHA
        JSR dtyp                ; a record: its type's name
        LDA #0
        JSR dfent
        JSR enname
        LDA NLEN
        LDX #0
        LDY #0
        JSR alloc
        LDY NLEN
@d1:    DEY
        LDA NAME,Y
        STA (NEW),Y
        TYA
        BNE @d1
        PLA
        STA E+1
        PLA
        STA E
        LDX SPX
        JMP setnew
dtlo:   .byte <dt_s,<dt_i,<dt_p,<dt_n,<dt_n,<dt_n,<dt_a,<dt_t,0,<dt_c
dthi:   .byte >dt_s,>dt_i,>dt_p,>dt_n,>dt_n,>dt_n,>dt_a,>dt_t,0,>dt_c
        .word 6
dt_s:   .byte "STRING"
        .word 7
dt_i:   .byte "INTEGER"
        .word 7
dt_p:   .byte "PATTERN"
        .word 4
dt_n:   .byte "NAME"
        .word 5
dt_a:   .byte "ARRAY"
        .word 5
dt_t:   .byte "TABLE"
        .word 4
dt_c:   .byte "CODE"

; ---------------- EVAL, CODE ----------------
; The text is compiled into an object at the heap's end, which goes when
; nothing has it. No collection meanwhile: no room: once more after one
; (oom). EVF: 1 CODE's first time (no labels: it may still be wrong), 2
f_eval: LDA #0
        .byte $2C
f_code: LDA #1
        STA EVK
        LDA #1
        STA EVG
evtry:  LDX SPX                 ; the text with a 0 after it
        JSR tostr
        JSR lds
        .incw L
        JSR allocl
        .movw NEW,TO
        LDX SPX
        JSR cpys
        LDY #0
        TYA
        STA (TO),Y
        STA IMMF
        .movw HTOP,EVH
        LDA #2
        SEC
        SBC EVK
        STA EVF
@pass:  .movw NEW,TP
        CLC
        LDA EVH
        ADC #4
        STA CP
        LDA EVH+1
        ADC #0
        STA CP+1
        LDA EVK
        BNE @c
        JSR objx
        JSR skipc
        CMP #0
        BEQ @r
        JMP synerr
@r:     LDA #O_EVR
        BNE @e
@c:     JSR cline
        LDA #O_END
@e:     JSR eb                  ; (HTOP goes with it)
        INC EVF
        LDA EVF
        CMP #3
        BNE @pass
        LDY #0                  ; its header
        TYA
        STA EVF
        STA (EVH),Y
        INY
        STA (EVH),Y
        CLC
        LDA EVH
        ADC #4
        STA NEW
        LDA EVH+1
        ADC #0
        STA NEW+1
        INY
        SEC
        LDA HTOP
        SBC NEW
        STA (EVH),Y
        INY
        LDA HTOP+1
        SBC NEW+1
        STA (EVH),Y
        LDX SPX
        LDA EVK
        BEQ @v
        LDA #T_CODE
        JMP setobj
@v:     LDA #T_ELEM             ; EVAL: run now; where to go on in its place
        STA S0,X
        LDA IP
        STA S1,X
        LDA IP+1
        STA S2,X
        .movw NEW,IP
        RTS
op_evr: LDX SPX                 ; its end: back, the value there
        LDA S1-1,X
        STA IP
        LDA S2-1,X
        STA IP+1
        JMP swap1
evoff:  .movw EVH,HTOP
        LDA #0
        STA EVF
        RTS

; ---------------- lines in and out ----------------
; rdline: the next line of the variable E's file (or typed) pushed; the
; file's end: the statement fails
rdline: AND #7
        BEQ @key
        TAX
        JSR mine
        BEQ rdfile
        JMP fail                ; (its file is closed)
@key:   LDX #0
@1:     STX T0
        JSR CHRIN
        LDX T0
        CMP #13
        BEQ @2
        CPX #88
        BCS @1
        STA IBUF,X
        INX
        BNE @1
@2:     LDA #13
        JSR CHROUT
        LDA T0                  ; a . alone: the end
        CMP #1
        BNE @3
        LDA IBUF
        CMP #'.'
        BNE @3
        JMP fail
@3:     LDX #0
        STX SN+1
        LDA T0
        STA SN
        JSR op_null
        LDA SN
        BEQ @9
        LDX #0
        LDY #0
        JSR alloc
        LDY SN
@4:     DEY
        LDA IBUF,Y
        STA (NEW),Y
        CPY #0
        BNE @4
        LDX SPX
        JSR setnew
trimin:: LDA KV+K_TRIM           ; &TRIM: the blanks at its end off
        ORA KV+K_TRIM+1
        BEQ @9
        LDX SPX
        JMP trimx
@9:     RTS
; mine: Z set: unit X is open and the variable E's
mine:   LDA UF,X
        BEQ @no
        LDA UE1,X
        CMP E
        BNE @9
        LDA UE2,X
        CMP E+1
@9:     RTS
@no:    LDA #1
        RTS
; rdfile: a line of unit X, put together at the heap's end
rdfile: STX UNIT
        LDA #<LINMAX            ; (room for the longest)
        LDX #>LINMAX
        LDY #0
        JSR alloc
        .movw NEW,TO
        LDA #0
        STA CNT
        STA CNT+1
        LDX UNIT
        LDA UDIR,X
        BEQ @1
        JSR dirline
        JMP @end
@1:     JSR ugetc
        BCS @end
        CMP #13
        BEQ @cr
        CMP #10
        BEQ @lf
        LDY #0
        STA (TO),Y
        TYA
        STA ULCR,X
        .incw TO
        .incw CNT
        LDA CNT
        CMP #<LINMAX
        BNE @1
        LDA CNT+1
        CMP #>LINMAX
        BNE @1
        BEQ @ok                 ; (longer: the rest is the next line)
@lf:    LDA ULCR,X              ; LF after a CR: nothing; alone: a line's end
        BEQ @ok
        LDA #0
        STA ULCR,X
        BEQ @1
@cr:    LDA #1
        STA ULCR,X
        BNE @ok
@end:   LDA CNT
        ORA CNT+1
        BNE @ok
        JSR @cut                ; nothing more
        JMP fail
@ok:    JSR @cut
        JSR op_null
        LDA CNT
        ORA CNT+1
        BEQ @9
        JSR setnew
        JMP trimin
@9:     RTS
@cut:   LDY #2                  ; the object as long as the line
        SEC
        LDA NEW
        SBC #4
        STA Q
        LDA NEW+1
        SBC #0
        STA Q+1
        LDA CNT
        STA (Q),Y
        INY
        LDA CNT+1
        STA (Q),Y
        .movw TO,HTOP
        RTS
; dirline: the next file of a directory, NAME,TYPE,BLOCKS at TO (CNT: 0 at
; its end): a line is 2 bytes link, 2 blocks, the text, 0
dirline: CMP #2
        BNE @2
        DEC UDIR,X              ; first: the load address, the disk's name
        JSR @w
        JSR @w
        JSR @w
@1:     JSR ugetc
        BCS @9
        BNE @1
@2:     JSR @w
        BCS @9
        ORA N
        BEQ @9
        JSR @w
        LDA #0
        STA N+2
@3:     JSR ugetc
        BCS @9
        BEQ @9                  ; (no name: BLOCKS FREE)
        CMP #34
        BNE @3
@4:     JSR ugetc
        BCS @9
        BEQ @9
        CMP #34
        BEQ @5
        JSR @put
        JMP @4
@5:     LDA #','
        JSR @put
@6:     JSR ugetc               ; the type: the letters, without * and <
        BCS @7
        BEQ @7
        JSR isletter
        BCC @6
        JSR @put
        JMP @6
@7:     LDA #','
        JSR @put
        JSR itoa
        LDX #0
@8:     STX SX
        LDA DBUF,X
        JSR @put
        LDX SX
        INX
        CPX DLEN
        BNE @8
@9:     RTS
@w:     JSR ugetc
        STA N
        JSR ugetc
        STA N+1
        RTS
@put:   LDY #0
        STA (TO),Y
        .incw TO
        .incw CNT
        RTS
; ugetc: the next byte of UNIT's file (X the unit); C set: the end
ugetc:  LDX UNIT
        LDA UPOS,X
        CMP UCNT,X
        BNE @1
        LDA UEOF,X
        BEQ @more
        SEC
        RTS
@1:     TAY
        INC UPOS,X
        LDA UB1,X
        STA P
        LDA UB2,X
        STA P+1
        LDA (P),Y
        CLC
        RTS
@more:  JSR ufcb
        LDA #<UBUFN
        STA RBN
        LDY #FN_READ
        JSR rt_fdo
        PHP
        PHA
        TXA
        LDX UNIT
        STA UCNT,X
        LDA #0
        STA UPOS,X
        PLA
        PLP
        BCC ugetc
        INC UEOF,X
        CMP #FE_EOF
        BEQ ugetc
        CMP #FE_STOP
        BNE @bad
        JMP brk
@bad:   .err "READ ERROR"
; ufcb: the FCB for unit UNIT: its file, its buffer
ufcb:   LDX UNIT
        LDA UDEV,X
        STA FA
        LDA UB1,X
        STA RBP
        LDA UB2,X
        STA RBP+1
        LDA #0
        STA RBN+1
        STA RSTOP
        TXA
        CLC
        ADC #2                  ; (files 3 to 6)
        JMP rt_fcb
; wrline: the value on top to the variable E's file, or the screen
wrline: LDX SPX
        LDA S0,X
        CMP #2
        BCC @1
        JSR f_datatype          ; (a pattern: PATTERN)
@1:     LDY #VE_F
        LDA (E),Y
        AND #7
        BEQ @s
        TAX
        JSR mine
        BNE @9
        STX UNIT
        LDX SPX
        JSR tostr
        JSR lds
@2:     LDA L
        ORA L+1
        BEQ @3
        LDY #0
        LDA (P),Y
        JSR uputc
        .incw P
        .decw L
        JMP @2
@3:     LDA #13
        JMP uputc
@9:     RTS
@s:     LDX SPX
        LDA S0,X
        BNE @num
        JSR lds
@4:     LDA L
        ORA L+1
        BEQ @5
        LDY #0
        LDA (P),Y
        JSR CHROUT
        LDA #0
        STA QTSW
        .incw P
        .decw L
        JMP @4
@num:   JSR ldn
        JSR itoa
        LDX #0
@6:     LDA DBUF,X
        JSR CHROUT
        INX
        CPX DLEN
        BNE @6
@5:     LDA #13
        JMP CHROUT
; uputc: A into UNIT's buffer, written when it is full
uputc:  LDX UNIT
        PHA
        LDA UB1,X
        STA Q
        LDA UB2,X
        STA Q+1
        LDY UPOS,X
        PLA
        STA (Q),Y
        INY
        TYA
        STA UPOS,X
        CMP #UBUFN
        BNE uflush_9
uflush: LDX UNIT                ; UNIT's buffer written; C set: an error
        LDA UPOS,X
        BEQ uflush_9
        JSR ufcb
        LDX UNIT
        LDA UPOS,X
        STA RBN
        LDA #0
        STA UPOS,X
        LDY #FN_WRITE
        JSR rt_fdo
        BCC uflush_9
        LDA DRQ                 ; (told at the close when all are closed)
        BNE uflush_9
        JSR chstat
        JMP diskerr
uflush_9: RTS

; ---------------- files ----------------
; uclose: unit X written out and closed, the drive's answer looked at
uclose: STX UNIT
        LDA UF,X
        BEQ @9
        ASL
        BPL @1
        JSR uflush
@1:     LDX UNIT
        JSR ufcb
        LDY #FN_CLOSE
        JSR rt_fdo
        LDX UNIT
        LDA UF,X
        PHA
        LDA #0
        STA UF,X
        PLA
        ASL
        BPL @9
        JSR chstat
        CMP #20
        BCC @9
        LDA DRQ
        BNE @2
        JMP diskerr
@2:     JSR crlf
        LDA #'?'
        JSR CHROUT
        JSR prdos
        LDA #13
        JSR CHROUT
@9:     RTS
; dropf: every file and command channel closed; errors told, no more
dropf:
.ifdef C128
        LDX #NUNIT              ; (an open file's buffer is the program's)
        LDA #0
@0:     ORA UF,X
        DEX
        BNE @0
        TAX
        BEQ @0a
        JSR progin
@0a:
.endif
        LDA #1
        STA DRQ
        LDX #NUNIT
@1:     TXA
        PHA
        JSR uclose
        PLA
        TAX
        DEX
        BNE @1
        STX DRQ
chclose: LDX #NUNIT-1
@1:     LDA CHD,X
        BEQ @2
        LDA #0
        STA CHD,X
        TXA
        PHA
        CLC
        ADC #16
        JSR io_slow_
        JSR CLOSE
        JSR io_fast
        PLA
        TAX
@2:     DEX
        BPL @1
        RTS
io_slow_: PHA
        JSR io_slow
        PLA
        RTS
; the drives' command channels, files 16 to 19, open until all is closed
; (a drive closes its files with its channel)
; chopen: X the file number of drive FA's
chopen: LDX #NUNIT-1
@1:     LDA CHD,X
        CMP FA
        BEQ @3
        DEX
        BPL @1
@2:     INX
        CPX #NUNIT
        BNE @2a
        .err "TOO MANY DRIVES"
@2a:    LDA CHD,X
        BNE @2
        LDA FA
        STA CHD,X
        TXA
        PHA
        LDA #0
        JSR SETNAM
        PLA
        PHA
        CLC
        ADC #16
        LDX FA
        LDY #15
        JSR SETLFS
        JSR OPEN
        PLA
        TAX
@3:     TXA
        CLC
        ADC #16
        TAX
        RTS
; chstat: A the drive FA's answer, DOSMSG its text; 255: no drive
chstat: JSR io_slow
        JSR chopen
        JSR CHKIN
        BCS @nd
        LDY #0
@1:     JSR CHRIN
        CMP #13
        BEQ @2
        CPY #39
        BCS @1a
        STA DOSMSG,Y
        INY
@1a:    LDA STATUS
        BEQ @1
@2:     LDA #0
        STA DOSMSG,Y
        JSR CLRCHN
        JSR io_fast
        CPY #2
        BCC @nd
        LDA DOSMSG
        AND #15
        STA T0
        ASL
        ASL
        ADC T0
        ASL
        STA T0
        LDA DOSMSG+1
        AND #15
        ADC T0
        RTS
@nd:    JSR CLRCHN
        JSR io_fast
        LDA #0
        STA DOSMSG
        LDA #255
        RTS
diskerr: LDA DOSMSG             ; the drive's own words as the error
        BNE @1
        .err "NO DRIVE"
@1:     LDX #$FF
@2:     INX
        LDA DOSMSG,X
        STA NAME,X
        BEQ @3
        CPX #30
        BCC @2
        LDA #0
        STA NAME,X
@3:     .err "DISK:"
prdos:  LDX #0
@1:     LDA DOSMSG,X
        BEQ @2
        JSR CHROUT
        INX
        BNE @1
@2:     RTS
; INPUT(.X, 'NAME'), OUTPUT(.X, 'NAME', 'A'): the variable is the file's
; from now on; no name: the keyboard's, the screen's
f_input: LDA #$80
        .byte $2C
f_output: LDA #$40
        STA FMODE
        LDX SPX                 ; an A (append)
        JSR tostr
        JSR lds
        LDA #0
        STA FAPP
        LDA L
        BEQ @1
        LDY #0
        LDA (P),Y
        CMP #'A'
        BNE @1
        INC FAPP
@1:     LDX SPX
        DEX
        JSR tostr
        JSR isnull
        PHP
        BEQ @2
        JSR fname
@2:     DEC SPX
        DEC SPX
        JSR detach
        LDA FMODE
        PLP
        BEQ @flag
        LDX #NUNIT              ; a unit
@3:     LDA UF,X
        BEQ @4
        DEX
        BNE @3
        .err "TOO MANY FILES"
@4:     STX UNIT
        LDA #UBUFN
        LDX #0
        LDY #0
        JSR alloc
        LDX UNIT
        LDA NEW
        STA UB1,X
        LDA NEW+1
        STA UB2,X
        LDA #0
        STA UPOS,X
        STA UCNT,X
        STA UEOF,X
        STA ULCR,X
        STA UDIR,X
        LDA FNB+2               ; the directory
        CMP #'$'
        BNE @5
        LDA #2
        STA UDIR,X
        LDA FMODE
        BMI @5
        JMP illarg
@5:     JSR fopen
        LDX SPX
        LDA S1,X
        STA E
        LDA S2,X
        STA E+1
        LDX UNIT
        LDA E
        STA UE1,X
        LDA E+1
        STA UE2,X
        LDA FA
        STA UDEV,X
        LDA FMODE
        STA UF,X
        ORA UNIT
@flag:  LDY #VE_F
        STA (E),Y
        JMP yes
; detach: E the variable on top names, its file (if it has one) closed
detach: JSR strname
        LDX SPX
        JSR sete
        LDY #VE_F
        LDA (E),Y
        AND #7
        BEQ @1
        TAX
        JSR mine
        BNE @1
        JSR uclose
@1:     LDY #VE_F
        LDA #0
        STA (E),Y
        RTS
f_endfile:
f_detach: JSR detach
        JMP yes
; fname: FNB, FNL the file's name from the text at X, FA its drive (9:NAME)
fname:  LDA DEV
        STA FDRV
        LDY #0                  ; digits and a :
        STY T0
@1:     LDA (P),Y
        CMP #':'
        BEQ @2
        JSR isdig
        BCC @n
        AND #15
        STA T1
        LDA T0
        ASL
        ASL
        ADC T0
        ASL
        ADC T1
        STA T0
        INY
        CPY L
        BNE @1
@n:     LDY #0
        BEQ @3
@2:     LDA T0
        CMP #8
        BCC @n                  ; (0: is the drive's own)
        CMP #31
        BCS @n
        STA FDRV
        INY
@3:     LDX #0
        STX FCOM
@4:     CPY L
        BEQ @5
        LDA (P),Y
        CMP #','
        BNE @4a
        STA FCOM
@4a:    STA FNB+2,X
        INX
        INY
        CPX #40
        BCC @4
@5:     STX FNL
        TXA
        BNE @6
        JMP illarg
@6:     RTS
; fopen: the file opened; not there (to be read): the statement fails
fopen:  LDA FMODE
        BPL @w
        LDX #0                  ; as it is, then as a USR file
        JSR ftry
        CMP #64
        BNE @r1
        LDX #sf_u-sfx
        JSR ftry
@r1:    CMP #20
        BCC @ok
        CMP #62
        BNE @err
        JMP fail
@ok:    RTS
@err:   JMP diskerr
@w:     LDA FAPP
        BEQ @w1
        LDX #sf_sa-sfx          ; at its end (not there yet: a new one)
        LDA FCOM
        BEQ @w0
        LDX #sf_a-sfx
@w0:    JSR ftry
        CMP #20
        BCC @ok
        CMP #64
        BNE @w00
        LDX #sf_ua-sfx
        JSR ftry
        CMP #20
        BCC @ok
@w00:   CMP #62
        BNE @err
@w1:    JSR @new
        CMP #20
        BCC @ok
        CMP #63
        BNE @err
        LDA #'S'                ; there already: scratched
        STA FNB
        LDA #':'
        STA FNB+1
        JSR fscr
        JSR @new
        CMP #20
        BCC @ok
        BCS @err
@new:   LDX #sf_sw-sfx
        LDA FCOM
        BEQ ftry
        LDX #sf_w-sfx
; ftry: UNIT's file opened with the ending X; A the drive's answer (20 up:
; closed again)
ftry:   LDA FDRV
        STA FA
        LDY FNL
@1:     LDA sfx,X
        STA FNB+2,Y
        BEQ @2
        INX
        INY
        BNE @1
@2:     STY RTFCB+FC_NLEN
        .movi FNB+2,RTFCB+FC_NAME
        LDA UNIT
        CLC
        ADC #2
        JSR rt_fcb
        LDX UNIT
        LDA UDIR,X
        BEQ @2a
        LDA #0                  ; (secondary address 0: as LOAD"$")
        STA RTFCB+FC_SA
@2a:    LDY #FN_OPEN
        JSR rt_fdo
        BCC @3
        CMP #FE_AS
        BNE @nd
        .err "NO SUCH DISK NAME"
@nd:    JSR @close
        .err "NO DRIVE"
@3:     JSR chstat
        CMP #20
        BCC @9
        PHA
        JSR @close
        PLA
@9:     RTS
@close: LDA UNIT
        CLC
        ADC #2
        JMP rt_fclose
sfx:    .byte 0
sf_u:   .byte ",U",0
sf_sw:  .byte ",S"
sf_w:   .byte ",W",0
sf_sa:  .byte ",S"
sf_a:   .byte ",A",0
sf_ua:  .byte ",U,A",0
; fscr: the command S:NAME (to its comma)
fscr:   JSR io_slow
        JSR chopen
        JSR CHKOUT
        BCS @3
        LDY #0
@1:     CPY #2
        BCC @2
        TYA
        SBC #2                  ; (C set)
        CMP FNL
        BCS @e
        LDA FNB,Y
        CMP #','
        BEQ @e
@2:     LDA FNB,Y
        JSR CHROUT
        INY
        BNE @1
@e:     LDA #13
        JSR CHROUT
@3:     JSR CLRCHN
        JSR io_fast
        JMP chstat
.ifdef C128
; ---------------- (C128) the source in bank 1 ----------------
; SRC to TOPMEM is the source's while it is worked on, else the program's:
; its code, its texts, its variables. SWP 0: the source is there; 1: the
; program. The source's copy in bank 1 is good while STALE is 0, or SWP is 1.
; The source brought back (srcin) covers a part of the program: that part
; goes to bank 1 too, so the variables are still there for the next line
; (progin). 2: that part is safe, what is at SRC is half of one or the other
FZ   = $30              ; the copy loop, its bytes kept meanwhile: FZ+1 the
FZS  = $4A              ;  source's configuration, FZ+8 the destination's
FZD  = $4C
FZN  = $4E
FZC  = $4F
FZEND = $50
SRC1H = $4000           ; bank 1 (as FORTRAN128's): the length, the file's name,
SRC1 = SRC1H+2+CUREND-CURLEN    ; the source,
SAV1 = $8000            ;  the program's part
CR_RAM1 = $4E           ; RAM 1 up to $BFFF, the I/O, the KERNAL's ROMs
WIN  = LOW1             ; the part of the source being compiled
WINN = $0800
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
; bcopy: XN bytes from XS to XD. A 0: into bank 1, else out of it
bcopy:  PHA
        LDX #FZEND-FZ
@1:     LDA FZ,X
        STA ZSV,X
        DEX
        BPL @1
        LDA #1
        STA ZSF
        LDX #fzend-fzcode-1
@2:     LDA fzcode,X
        STA FZ,X
        DEX
        BPL @2
        LDX #0
        PLA
        BNE @3
        LDX #7
@3:     LDA #CR_RAM1
        STA FZ+1,X
        .movw XS,FZS
        .movw XD,FZD
        .movw XN,FZC
        LDY #0
        LDA FZC+1
        BEQ @5
        STY FZN
@4:     JSR FZ
        INC FZS+1
        INC FZD+1
        DEC FZC+1
        BNE @4
@5:     LDA FZC
        BEQ zback
        STA FZN
        JSR FZ
zback:  LDX #FZEND-FZ
@1:     LDA ZSV,X
        STA FZ,X
        DEX
        BPL @1
        LDA #0
        STA ZSF
        RTS
; s1out: the source into bank 1
s1out:  JSR srcend
        SEC
        LDA Z2
        SBC #<SRC
        STA SRCN
        LDA Z2+1
        SBC #>SRC
        STA SRCN+1
        .incw SRCN
        .movi SRC,XS
        .movi SRC1,XD
        .movw SRCN,XN
        LDA #0
        JMP bcopy
; s1hdr: the length and the file's name, A 0 there, 1 back
s1hdr:  STA XDIR
        .movi SRCN,XS
        .movi SRC1H,XD
        LDA #2
        JSR @1
        .movi CURLEN,XS
        .movi SRC1H+2,XD
        LDA #CUREND-CURLEN
@1:     STA XN
        LDA #0
        STA XN+1
        LDA XDIR
        BEQ bcopy1
        .movw XS,XH             ; (the other way)
        .movw XD,XS
        .movw XH,XD
        LDA #1
bcopy1: JMP bcopy
; s1keep: RUN "NAME": the source left in bank 1; s1in: back from it
s1keep: JSR s1out
        LDA #0
        BEQ s1hdr
s1in:   LDA #1
        JSR s1hdr
        LDA SRCN
        CMP #<TOPMEM-SRC
        LDA SRCN+1
        SBC #>TOPMEM-SRC
        BCC scopy
        LDA #1                  ; (no source: shback says so)
        STA SRC
        RTS
scopy:  .movi SRC1,XS
s1c:    .movi SRC,XD
        .movw SRCN,XN
        LDA #1
        JMP bcopy
; srcin: the source at SRC. A, X, Y kept
srcin:  PHA
        LDA SWP
        BEQ @9
        TXA
        PHA
        TYA
        PHA
        LDA SWP
        AND #2
        ORA STALE
        BNE @2
        .movi SRC,XS
        .movi SAV1,XD
        .movw SRCN,XN
        LDA #0
        JSR bcopy
        LDA #2
        STA SWP
@2:     JSR scopy
        LDA #0
        STA SWP
        PLA
        TAY
        PLA
        TAX
@9:     PLA
        RTS
; srcgo: RUN: the room for a new program; progin: the program at SRC (none
; yet: STALE; the source in bank 1)
srcgo:  LDA SWP
        ORA STALE
        BEQ pin8
progin: LDA SWP
        LSR
        BCS pin9
        BEQ @1
        JSR srcin
@1:     LDA STALE
        BEQ @2
        JSR s1out
        JMP pin8
@2:     LDA #2
        STA SWP
        .movi SAV1,XS
        JSR s1c
pin8:   LDA #1
        STA SWP
pin9:   RTS
; wfirst: LNP the source's first line, in the part at WIN; wslide: a part
; further on when LNP is near its end (what points into it moved). X kept
wfirst: .movi SRC1,WINP
        .movi WIN,LNP
        BNE wload
wslide: LDA LNP+1
        CMP #>WIN+$600
        BCC pin9
        SBC #4
        STA LNP+1
        LDY #4
@1:     DEC TP+1
        DEC PTP+1
        DEC PLN+1
        INC WINP+1
        DEY
        BNE @1
wload:  TXA
        PHA
        .movw WINP,XS
        .movi WIN,XD
        .movi WINN,XN
        LDA #1
        JSR bcopy
        PLA
        TAX
        RTS
.endif
;@BSS
        .bss
; not in the file: the variables, then the source
IMMBUF: .res 300                ; the prompt's line, compiled; SAVE's buffer
IMMEND = IMMBUF+290
KWH:    .res 2
NAME:   .res 40
NLEN:   .res 1
STRBUF: .res 81
STRLEN: .res 1
ATP:    .res 2                  ; the line typed
CSP:    .res 1
XSP:    .res 1                  ; go's stack
HBASE:  .res 2                  ; the heap's start: the code's end
STALE:  .res 1                  ; 1: no variables, no code (the source changed)
IMMF:   .res 1                  ; 1: the prompt's line
COMPF:  .res 1                  ; 1: compiling the program
GCF:    .res 1                  ; 1: collecting
GCN:    .res 2                  ; collections so far (the tests)
GCDONE: .res 1
NCF:    .res 1                  ; op_ncal
DTF:    .res 1                  ; DATA
ARGLEN: .res 1                  ; &ARG
ARGBUF: .res 81
EVF:    .res 1                  ; compiling for EVAL, CODE
EVK:    .res 1                  ; 1: CODE
EVG:    .res 1                  ; a collection is left
ASZ:    .res 2                  ; alloc's size
OSZ:    .res 2                  ; the collector's: an object's length
AFL:    .res 1
OFS:    .res 2
DT:     .res 4
HX:     .res 1
HY:     .res 1
SLVK:   .res 1
GOS:    .res 1
GOF:    .res 1
JPAT:   .res 2
PB:     .res 3
PC:     .res 1
DLEN:   .res 1
DBUF:   .res 9
NOP:    .res 1
TSTART: .res 3                  ; TIME() counts from here (low first)
FRM:    .res 2                  ; the last frame (0: none)
RXC:    .res 2                  ; REGEX: the last number given
RXID:   .res 2                  ;  whose program is in rx_prog (0: none)
FLEV:   .res 2                  ; calls under way
FBK:    .res 1
FXN:    .res 1
HOLD:   .res 4
VLN:    .res 1
AI:     .res 1
NIX:    .res 1
LMK:    .res 1
PADL:   .res 1
PADC:   .res 1
UNIT:   .res 1
DRQ:    .res 1
FMODE:  .res 1
FAPP:   .res 1
FCOM:   .res 1
FDRV:   .res 1
FNL:    .res 1
FNB:    .res 50
CHD:    .res NUNIT              ; the command channels' drives
UF:     .res NUNIT+1            ; a unit: $80 read, $40 written, 0 free
UE1:    .res NUNIT+1            ;  its variable
UE2:    .res NUNIT+1
UDEV:   .res NUNIT+1
UB1:    .res NUNIT+1            ;  its buffer (in the heap)
UB2:    .res NUNIT+1
UPOS:   .res NUNIT+1
UCNT:   .res NUNIT+1
UEOF:   .res NUNIT+1
ULCR:   .res NUNIT+1
UDIR:   .res NUNIT+1            ;  2, 1: a directory (2: its head to come)
KV:     .res 18
HEADS:  .res 128                ; the variables' 64 chains
S0:     .res SMAX               ; the evaluation stack
S1:     .res SMAX
S2:     .res SMAX
S3:     .res SMAX
ANL:    .res AMAX               ; the . assignments: name, start, end
ANH:    .res AMAX
ASL_:   .res AMAX
ASH:    .res AMAX
AEL:    .res AMAX
AEH:    .res AMAX
MNL:    .res 256                ; the matcher's stack
MNH:    .res 256
MK:     .res 256
MCL:    .res 256
MCH:    .res 256
MA:     .res 256
MP:     .res 256
; the editor's
LNUM:   .res 2
TLEN:   .res 1
MVN:    .res 1
LISTLO: .res 2
LISTHI: .res 2
LLY:    .res 1
GLX:    .res 1
FNLEN:  .res 1
FNAME:  .res 20
CURLEN: .res 1
CURDEV: .res 1
CURNM:  .res 16
CHGD:   .res 1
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
PGN:    .res 2
PGX:    .res 1
PGY:    .res 1
CUTF:   .res 1
ZERN:   .res 1
OPNBUF: .res 24
STBUF:  .res 42
.ifdef C128
SWP:    .res 1                  ; where the source is (srcin)
SRCN:   .res 2                  ; its length, the last 0 too
WINP:   .res 2
XS:     .res 2                  ; bcopy
XD:     .res 2
XN:     .res 2
XH:     .res 2
XDIR:   .res 1
ZSF:    .res 1                  ; 1: ZSV has the zero page's bytes
ZSV:    .res 33
.endif
SRC:
