; ===================================================================
; RUN64 ALJABR64 - step 1, the core (docs/ALJABR64.md): 16-bit values,
; cells and a mark-sweep GC, exact numbers (bignums, fractions), symbols,
; the infix reader, eval with :=, the 1D printer, the > prompt.
;
; A value is 16 bits. Bit 0 set: a small integer n as n*2+1 (-16384..
; 16383). Else a pointer: 0 is nil; bit 1 clear a pair (car, cdr: 4 bytes
; at the address); bit 1 set an atom, its 4-byte cell at the value AND
; $FFFC: a kind byte (K_BIG, K_BIGN negative, K_FRAC), a bignum's length,
; then the address of its digits (base 256, the lowest first, in the byte
; heap) or a fraction's pair (num . den). Symbols are atoms outside the
; cells (never collected): their value, function, link, handler, length
; and name at the value's own address (SY_ offsets below).
;
; The GC: mark (Deutsch-Schorr-Waite pointer reversal, the mark bits and
; the reversal's flags in two bitmaps, no stack), the byte heap slid
; together (each block's header names its owner cell); no sweep: the
; mark bits are the cells in use, the allocator takes the next clear bit
; and sets it (a lazy sweep). Every value held across an allocation is in a root: the
; zero page's $02-$19, the eval stack, the binding stack, the history,
; the symbols. The 6502's stack holds only return addresses and counts.
;
; Numbers are worked on in 8 registers (a page of digits each, RL the
; length, RS the sign), then boxed: a small integer when it fits.
; ===================================================================
; ---- roots (the GC marks these words): $02-$19
V0     = $02
V1     = $04
V2     = $06
V3     = $08
CA     = $0A          ; cons's car and cdr
CD     = $0C
RV     = $0E          ; a routine's result
AL     = $10          ; a built-in's arguments, evaluated
NA     = $12          ; the number routines' operands
NB     = $14
TOKV   = $16          ; the token's value
EV     = $18          ; eval's argument
NROOT  = 12
; ---- not roots
ESP    = $1A          ; the eval stack's top (ESTK up)
HC     = $1C          ; a built-in's count
HCX    = $1D
PE     = $1E          ; npow's exponent
; ($20-$21 free; $22-$2A rt.asm's T and IA)
P1     = $2B          ; register digit pointers (lo 0)
P2     = $2D
PD     = $2F
Q0     = $31          ; scratch pointers
Q1     = $33
Q2     = $35
Q3     = $37          ; (cons, alcell: the new cell)
SQ1    = $39          ; the squares' tables for one factor
SQ2    = $3B
SQ3    = $3D
SQ4    = $3F
BSP    = $41          ; the binding stack's top (bytes)
GCC    = $42          ; the GC's own
GCP    = $44
GCX    = $46
BPT    = $48
GT     = $4C
GN     = $4E
GS     = $50
BMK    = $52
T0     = $53          ; scratch bytes
T1     = $54
T2     = $55
T3     = $56
T4     = $57
T5     = $58
RA     = $59          ; the register numbers an operation takes
RB     = $5A
RR     = $5B          ; (udivmod: the remainder's)
RD     = $5C
LA     = $5D
LB     = $5E
CY     = $5F
LP     = $60          ; the reader: where in the line
TOKT   = $61          ;  the token's type
TOKC   = $62          ;  its column
RDP    = $63          ;  the line (2)
ERRSP  = $65          ; evbuf's stack pointer (an error goes back there)
ERRESP = $66          ;  and its eval stack (2)
BRKP   = $68          ; 1: RUN/STOP + RESTORE seen
OUTN   = $69          ; characters out since the last RETURN
ECOL   = $6A          ; a syntax error's column (0: none)
PX     = $6B          ; the printer's value (2)
PL     = $6D          ;  the level it needs
NEGF   = $6E          ;  its sign flipped
GU     = $6F          ; gcd's registers
GV     = $70
GK     = $71          ;  its shift (2)
MK     = $73          ; mulsmall's factor
DGP    = $74          ; the digits' pointer (2)
BFL    = $76          ; the binding stack at evbuf (bytes)
FNS    = $77          ; apply: the symbol (2)
ERRM   = $79          ; the error's message (2)
GFR    = $7B          ; (the GC: a fraction's pair)
GCT    = $7D
HN     = $7E          ; hneed's count (2)
CW     = $20          ; pushc's word (2)
HR     = $80          ; hroom's (2)
DAP    = $82          ; udivmod: the dividend's page (2)
PLST   = $84          ; the printer's list (2)
PCO    = $86          ;  a product's coefficient (2)
ABP    = $89          ; the allocator: the mark byte looked at (2)
ACB    = $8B          ;  its first cell (2)
STACK  = $0100        ; the 6502's stack

K_SYM  = 1
K_BIG  = 2
K_BIGN = 3
K_FRAC = 4
SY_VAL = 0            ; a symbol's fields at its value
SY_FN  = 2
SY_NEXT = 4
SY_HND = 6
SY_LEN = 8            ;  the length, bit 7: a special form (arguments not evaluated)
SY_NAME = 9
T_END  = 0
T_NUM  = 1
T_NAME = 2
T_ASN  = 3
T_HIST = 4
FIX0   = 1            ; the small integers 0, 1, -1
FIX1   = 3
FIXM1  = FIX1-4
STKMIN = $30          ; the 6502's stack: deeper than this, ?OUT OF MEMORY
ESTKEND = ESTK+$200
SQ1LO  = SQT
SQ1HI  = SQT+$200
SQ2LO  = SQT+$400
SQ2HI  = SQT+$600
BPLO   = GCTAB+$100     ; a cell page's mark bytes: low, high (CELL0 on)
BPHI   = BPLO+$80
SH_ID  = 'A'          ; the shell's letter (KEEP's k_id; docs/SHELL.md)

; BASIC's ROM out (the RAM under it ours; nothing here calls BASIC)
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
        JSR gensq
        JSR gcgen
        LDA #<HEAP0
        STA HP
        LDA #>HEAP0
        STA HP+1
        LDA #<HEAPTOP
        STA SYMB
        LDA #>HEAPTOP
        STA SYMB+1
        LDA #<SYMLAST
        STA SYMHEAD
        LDA #>SYMLAST
        STA SYMHEAD+1
        LDA #0
        STA HCNT
        JSR clroot
        JSR gc                  ; no roots: every cell free
        LDA #147
        JSR CHROUT
        LDA #14                 ; the lowercase set
        JSR CHROUT
        JSR rt_prs
        .byte 13,p"   **** RUN64 ALJABR64 V0.01 ****",13,13,32,0
        LDA NFREE
        STA T0
        LDA NFREE+1
        STA T1
        JSR pdec16
        JSR rt_prs
        .byte p" cells free, exact numbers",13
        .byte p" type help for help",13,13,0
        JMP ready
; SYS again (still in memory): the definitions kept
warm:   JSR sys_init
        JSR basout
        JSR nmset
        JMP ready
nmset:  LDA #<nmbrk             ; RUN/STOP + RESTORE: a line running: back
        STA NMIGO               ;  to > at the next safe place; at the
        LDA #>nmbrk             ;  prompt: BYE
        STA NMIGO+1
        LDA #<shquit
        STA NMIQUIT
        LDA #>shquit
        STA NMIQUIT+1
        LDA #<CHROUT            ; the output: the screen
        STA OUTV
        LDA #>CHROUT
        STA OUTV+1
        RTS
; the NMI while a line runs: noted, then back to what ran (rt_nmi left
; A, X, Y on the stack); poll ends the line
nmbrk:  LDA #1
        STA BRKP
        LDA #$80
        STA NMIRUN
        PLA
        TAY
        PLA
        TAX
        PLA
        RTI
clroot: LDX #NROOT+NROOT-1
        LDA #0
cr1:    STA V0,X
        DEX
        BPL cr1
        LDA #<ESTK
        STA ESP
        LDA #>ESTK
        STA ESP+1
        LDA #0
        STA BSP
        STA BRKP
        RTS

; ---------------- the > prompt ----------------
ready:  LDX qu_sp
        TXS
        JSR clroot
        LDA #14                 ; (RUN/STOP + RESTORE put the upper case back)
        JSR CHROUT
        JSR rt_prs
        .byte "> ",0
        LDA #0
        STA NMIRUN
        JSR getline
        LDA #$80
        STA NMIRUN
        LDY #0
        JSR skipsp
        CMP #'>'                ; the prompt, when RETURN was on its line
        BNE rd1
        INY
        JSR skipsp
rd1:    CMP #0
        BEQ ready
        STY T5
        JSR command
        LDA T5
        CLC
        ADC #<BUF
        STA RDP
        LDA #>BUF
        ADC #0
        STA RDP+1
        JSR evbuf
        JMP ready
skipsp: LDA BUF,Y
        CMP #32
        BNE ss9
        INY
        BNE skipsp
ss9:    RTS

; command: BYE EXIT QUIT HELP as the line's only word (either case)
command: LDX #0
cm0:    LDY T5
cm1:    LDA cmdtab,X
        BEQ cmhit
        STA T0
        LDA BUF,Y
        AND #$7F
        CMP T0
        BNE cmnext
        INX
        INY
        BNE cm1
cmhit:  LDA BUF,Y
        CMP #32
        BEQ cm2
        CMP #0
        BNE cmnext
cm2:    LDA cmdtab+1,X
        STA Q0
        LDA cmdtab+2,X
        STA Q0+1
        JMP (Q0)
cmnext: LDA cmdtab,X
        BEQ cm3
        INX
        BNE cmnext
cm3:    INX
        INX
        INX
        LDA cmdtab,X
        BNE cm0
        RTS
cmdtab: .byte p"bye",0
        .word shquit
        .byte p"exit",0
        .word shquit
        .byte p"quit",0
        .word shquit
        .byte p"help",0
        .word c_help
        .byte 0
c_help: JSR rt_prs
        .byte p" 1/3+1/6  30!  2^100  (x+1)*x",13
        .byte p" x := 5   f(x) := x^2-1   f(7)",13
        .byte p" % the last result, %2 the second",13
        .byte p" gc() cells free  time(e) jiffies",13
        .byte p" bye: back to the shell",13,0
        JMP ready

getline: JSR edwait             ; the line typed (RUN/STOP: the sounds off)
        LDX #0
gl1:    STX GLX
        JSR CHRIN
        LDX GLX
        CMP #13
        BEQ gl2
        CPX #88
        BCS gl1
        STA BUF,X
        INX
        JMP gl1
gl2:    LDA #13                 ; the KERNAL does not echo RETURN
        JSR CHROUT
        LDA #0
        STA BUF,X
        RTS
edscrl: SEC                     ; (edwait's CRSR scrolling: the editor's)
        RTS

; ---------------- evbuf: a line evaluated (the prompt's, a worksheet's) ----
; the text at RDP (0 at its end) read, evaluated, kept in the history and
; printed through outch (OUTV): C clear, RV the value (A 0; A 1: an
; assignment or a definition, nothing printed or kept); C set: an error,
; its message printed. Either way back to the caller, the definitions and
; the history kept.
evbuf:  TSX
        STX ERRSP
        LDA ESP
        STA ERRESP
        LDA ESP+1
        STA ERRESP+1
        LDA BSP
        STA BFL
        LDA #0
        STA BRKP
        STA OUTN
        JSR rdline
        LDA RV
        ORA RV+1
        BEQ eb9
        LDA RV                  ; an assignment or a definition?
        STA EV
        STA Q0
        LDA RV+1
        STA EV+1
        STA Q0+1
        LDA #0
        STA T5
        LDA Q0
        AND #3
        BNE eb1
        LDY #0
        LDA (Q0),Y
        CMP #<s_asn
        BNE eb1
        INY
        LDA (Q0),Y
        CMP #>s_asn
        BNE eb1
        INC T5
eb1:    LDA T5
        PHA
        JSR eval
        PLA
        BNE eb8
        JSR histadd
        JSR prres
        LDA #0
        CLC
        RTS
eb8:    LDA #1
eb9:    CLC
        RTS
; prres: RV printed through outch, then RETURN
prres:  LDA RV
        STA PX
        LDA RV+1
        STA PX+1
        LDA #0
        STA PL
        JSR pv
        LDA #13
        JMP outch
; histadd: RV the newest result (%n: the nth; 255 kept)
histadd: LDA HCNT
        CMP #255
        BCS ha9
        ASL
        TAY
        BCS ha1
        LDA RV
        STA HISTV,Y
        LDA RV+1
        STA HISTV+1,Y
        INC HCNT
        RTS
ha1:    LDA RV
        STA HISTV+256,Y
        LDA RV+1
        STA HISTV+257,Y
        INC HCNT
ha9:    RTS
; outch: A out through OUTV (the screen), counting the line's characters
outch:  STA OCH
        CMP #13
        BNE oc1
        LDA #0
        STA OUTN
        BEQ oc2
oc1:    INC OUTN
oc2:    LDA OCH
        JMP (OUTV)
outstr: STA Q0                  ; outstr: the text at A/X (0 at its end)
        STX Q0+1
        LDY #0
os1:    LDA (Q0),Y
        BEQ os9
        STY T1
        JSR outch
        LDY T1
        INY
        BNE os1
os9:    RTS

; ---------------- errors (BASIC's way) ----------------
; error: the message at A/X: the stack and the bindings as evbuf found
; them, ?MESSAGE (IN COLUMN n for the reader's), C set, back to evbuf's
; caller
e_syn:  LDA TOKC
        STA ECOL
        INC ECOL
        LDA #<m_syn
        LDX #>m_syn
        BNE error
e_syn0: LDA #<m_syn
        LDX #>m_syn
        BNE error
e_oom:  LDA #<m_oom
        LDX #>m_oom
        BNE error
e_div:  LDA #<m_div
        LDX #>m_div
        BNE error
e_big:  LDA #<m_big
        LDX #>m_big
        BNE error
e_nores: LDA #<m_nores
        LDX #>m_nores
        BNE error
e_bltin: LDA #<m_bltin
        LDX #>m_bltin
        BNE error
e_brk:  LDA #<m_brk
        LDX #>m_brk
error:  STA ERRM
        STX ERRM+1
        LDX ERRSP
        TXS
er1:    LDA BSP                 ; the bindings undone
        CMP BFL
        BEQ er2
        JSR unbind1
        JMP er1
er2:    LDA ERRESP
        STA ESP
        LDA ERRESP+1
        STA ESP+1
        LDA #0
        STA BRKP
        LDA OUTN
        BEQ er3
        LDA #13
        JSR outch
er3:    LDA ERRM
        LDX ERRM+1
        JSR outstr
        LDA ECOL
        BEQ er4
        LDA #<m_col
        LDX #>m_col
        JSR outstr
        LDA ECOL
        STA T0
        LDA #0
        STA T1
        STA ECOL
        JSR pdec16
er4:    LDA #13
        JSR outch
        SEC
        RTS
; poll: RUN/STOP + RESTORE seen: BREAK
poll:   LDA BRKP
        BNE e_brk
        RTS
m_syn:  .byte p"?SYNTAX ERROR",0
m_oom:  .byte p"?OUT OF MEMORY",0
m_div:  .byte p"?DIVISION BY ZERO",0
m_big:  .byte p"?NUMBER TOO BIG",0
m_nores: .byte p"?NO SUCH RESULT",0
m_bltin: .byte p"?BUILT-IN FUNCTION",0
m_brk:  .byte p"BREAK",0
m_col:  .byte p" IN COLUMN ",0
; pdec16: T0/T1 unsigned in decimal through outch (rt.asm's tables)
pdec16: LDA #0
        STA T2
        LDY #0
pd1:    LDX #48
pd2:    SEC
        LDA T0
        SBC p10lo,Y
        STA T3
        LDA T1
        SBC p10hi,Y
        BCC pd3
        STA T1
        LDA T3
        STA T0
        INX
        BNE pd2
pd3:    CPX #48
        BNE pd4
        LDA T2
        BNE pd4
        CPY #4
        BNE pd5
pd4:    TXA
        STY T4
        JSR outch
        LDY T4
        LDA #1
        STA T2
pd5:    INY
        CPY #5
        BNE pd1
        RTS

; ---------------- the eval stack (values; a count as n*256+1) ----------------
; pushz: the word at zero page X pushed; popz: popped into it (Y used)
pushz:  LDY #0
        LDA 0,X
        STA (ESP),Y
        INY
        LDA 1,X
        STA (ESP),Y
        LDA ESP
        CLC
        ADC #2
        STA ESP
        BCC pz1
        INC ESP+1
pz1:    LDA ESP+1
        CMP #>ESTKEND
        BCS pz8
        RTS
pz8:    JMP e_oom
popz:   LDA ESP
        SEC
        SBC #2
        STA ESP
        BCS po1
        DEC ESP+1
po1:    LDY #0
        LDA (ESP),Y
        STA 0,X
        INY
        LDA (ESP),Y
        STA 1,X
        RTS
; peekz: the top into zero page X, not popped
peekz:  JSR popz
        LDA ESP
        CLC
        ADC #2
        STA ESP
        BCC pk1
        INC ESP+1
pk1:    RTS
; pushc: the count A pushed (A*256+1); popc: back in A
pushc:  STA CW+1
        LDA #1
        STA CW
        LDX #CW
        JMP pushz
popc:   LDX #CW
        JSR popz
        LDA CW+1
        RTS

; ---------------- cells ----------------
; cons: (CA . CD) -> RV
cons:   JSR alcell
        LDY #0
        LDA CA
        STA (Q3),Y
        INY
        LDA CA+1
        STA (Q3),Y
        INY
        LDA CD
        STA (Q3),Y
        INY
        LDA CD+1
        STA (Q3),Y
        LDA Q3
        STA RV
        LDA Q3+1
        STA RV+1
        RTS
; alcell: a cell -> Q3 (its fields the caller's; RV kept), after a
; collection if need be. The cells in use are those marked: the mark bits
; of the last collection, and a bit set for each cell taken since (no
; the allocator looks for the next clear bit, from ABP on)
alcell: JSR getcell
        BCS ac1
        JSR gc
        JSR getcell
        BCC hn8
ac1:    LDA NFREE
        BNE ac2
        DEC NFREE+1
ac2:    DEC NFREE
        RTS
getcell: LDY #0
gx0:    LDA (ABP),Y
        CMP #$FF
        BNE gx2
        LDA ACB                 ; the next 8 cells
        CLC
        ADC #32
        STA ACB
        BCC gx1
        INC ACB+1
gx1:    INC ABP
        BNE gx0a
        INC ABP+1
gx0a:   LDA ABP
        CMP #<MARKB+NB8
        BNE gx0
        LDA ABP+1
        CMP #>MARKB+NB8
        BNE gx0
        CLC                     ; none
        RTS
gx2:    LDX #0                  ; its first clear bit
gx3:    LSR
        BCC gx4
        INX
        BNE gx3
gx4:    LDA (ABP),Y
        ORA bits,X
        STA (ABP),Y
        TXA
        ASL
        ASL
        ORA ACB
        STA Q3
        LDA ACB+1
        STA Q3+1
        SEC
        RTS
; hneed: HN bytes in the byte heap (the symbols' bottom less its top),
; after a collection if need be
hneed:  JSR hroom
        BCS hn9
        JSR gc
        JSR hroom
        BCS hn9
hn8:    JMP e_oom
hn9:    RTS
hroom:  SEC
        LDA SYMB
        SBC HP
        STA HR
        LDA SYMB+1
        SBC HP+1
        STA HR+1
        LDA HR
        CMP HN
        LDA HR+1
        SBC HN+1
        RTS
; mklist: the A values on top of the eval stack, the first pushed first,
; as a list -> RV (popped)
mklist: STA HCX
        LDA #0
        STA CD
        STA CD+1
        LDA HCX
        BEQ ml9
ml1:    LDX #CA
        JSR popz
        JSR cons
        LDA RV
        STA CD
        LDA RV+1
        STA CD+1
        DEC HCX
        BNE ml1
ml9:    LDA CD
        STA RV
        LDA CD+1
        STA RV+1
        RTS
; mk2: (Q2 V0 V1) -> RV; mk1: (Q2 V0)
mk1:    LDA #0
        STA CD
        STA CD+1
        BEQ mk2b
mk2:    LDA V1
        STA CA
        LDA V1+1
        STA CA+1
        LDA #0
        STA CD
        STA CD+1
        JSR cons
        JSR rvcd
mk2b:   LDA V0
        STA CA
        LDA V0+1
        STA CA+1
        JSR cons
        JSR rvcd
        LDA Q2
        STA CA
        LDA Q2+1
        STA CA+1
        JMP cons
rvcd:   LDA RV
        STA CD
        LDA RV+1
        STA CD+1
        RTS
; car0, cdr0: Q0 its car, its cdr (nil's: nil)
car0:   LDY #0
        BEQ cd0
cdr0:   LDY #2
cd0:    LDA Q0+1
        BEQ cd9
        LDA (Q0),Y
        TAX
        INY
        LDA (Q0),Y
        STA Q0+1
        STX Q0
cd9:    RTS

; ---------------- the GC ----------------
; gc: mark from the roots, slide the byte heap together: NFREE the cells
; not marked, the allocator from the first. Uses only its own zero page (GCC ... BMK).
gc:     LDA #<MARKB             ; the mark bits cleared
        STA BPT
        LDA #>MARKB
        STA BPT+1
        JSR gzero
        LDA #0
        STA GLIVE
        STA GLIVE+1
        JMP gz3
gzero:  LDX #>NB8
        LDY #0
        TYA
gz1:    CPX #0
        BEQ gz2
gz0:    STA (BPT),Y
        INY
        BNE gz0
        INC BPT+1
        DEX
        BNE gz0
gz2:    CPY #<NB8
        BEQ gz9
        STA (BPT),Y
        INY
        BNE gz2
gz9:    RTS
gz3:    LDX #0                  ; the zero page's roots
gr1:    LDA V0,X
        STA GCX
        LDA V0+1,X
        STA GCX+1
        TXA
        PHA
        JSR markv
        PLA
        TAX
        INX
        INX
        CPX #NROOT+NROOT
        BNE gr1
        LDA #<ESTK              ; the eval stack
        STA GN
        LDA #>ESTK
        STA GN+1
gr2:    LDA GN
        CMP ESP
        LDA GN+1
        SBC ESP+1
        BCS gr3
        JSR markgn
        JSR gn2
        JMP gr2
gr3:    LDA #<BSTK+2            ; the bindings' old values
        STA GN
        LDA #>BSTK
        STA GN+1
gr4:    LDA GN
        SEC
        SBC #<BSTK
        CMP BSP
        BCS gr5
        JSR markgn
        JSR gn2
        JSR gn2
        JMP gr4
gr5:    LDA #<HISTV             ; the history
        STA GN
        LDA #>HISTV
        STA GN+1
        LDA HCNT
        STA GS
gr6:    LDA GS
        BEQ gr7
        JSR markgn
        JSR gn2
        DEC GS
        JMP gr6
gr7:    LDA SYMHEAD             ; the symbols' values and functions
        STA GS
        LDA SYMHEAD+1
        STA GS+1
gr8:    LDA GS+1
        BEQ gr9
        LDA GS
        STA GN
        LDA GS+1
        STA GN+1
        JSR markgn              ; (SY_VAL)
        JSR gn2
        JSR markgn              ; (SY_FN)
        LDY #SY_NEXT
        LDA (GS),Y
        TAX
        INY
        LDA (GS),Y
        STA GS+1
        STX GS
        JMP gr8
gr9:    JSR compact
        JMP gcdone
gn2:    LDA GN
        CLC
        ADC #2
        STA GN
        BCC gn9
        INC GN+1
gn9:    RTS
markgn: LDY #0                  ; the word at GN marked
        LDA (GN),Y
        STA GCX
        INY
        LDA (GN),Y
        STA GCX+1
; markv: GCX and all it reaches marked
markv:  LDA GCX
        LSR
        BCS mv9                 ; a small integer
        LSR
        BCS matom
        LDA GCX
        ORA GCX+1
        BEQ mv9
        LDA GCX+1
        JSR inheap
        BCC mv9
        JMP dsw
mv9:    RTS
; matom: the atom GCX marked: a fraction's pair and its two numbers too
matom:  LDA GCX
        AND #$FC
        STA GT
        LDA GCX+1
        STA GT+1
        JSR inheap
        BCC mv9
        JSR setmk
        BCC mv9                 ; (marked before)
        LDY #0
        LDA (GT),Y
        CMP #K_FRAC
        BNE mv9
        LDY #2
        LDA (GT),Y
        TAX
        INY
        LDA (GT),Y
        STA GT+1
        STX GT
        STA GFR+1               ; (GFR: the pair)
        STX GFR
        JSR bitpos
        JSR setm2
        LDY #0
        JSR mfnum
        LDY #2
mfnum:  LDA (GT),Y              ; a number in the pair at GT: its cell marked
        AND #3
        CMP #2
        BNE mv9
        LDA (GT),Y
        AND #$FC
        PHA
        INY
        LDA (GT),Y
        STA GT+1
        PLA
        STA GT
        JSR setmk
        LDA GFR                 ; (GT back: the pair)
        STA GT
        LDA GFR+1
        STA GT+1
        RTS
; inheap: A an address's high byte: C set in the cells
inheap: CMP #>CELL0
        BCC ih9
        CMP #>CELLEND
        BCS ih8
        SEC
        RTS
ih8:    CLC
ih9:    RTS
; bitpos: the cell at GT: BPT its mark byte, BMK the bit (tables: gcgen)
bitpos: LDX GT+1
        LDY GT
        LDA BPLO-CELLPG,X
        ORA GCTAB,Y
        STA BPT
        LDA BPHI-CELLPG,X
        STA BPT+1
        TYA
        LSR
        LSR
        AND #7
        TAY
        LDA bits,Y
        STA BMK
        RTS
; gcgen: bitpos's tables: a low byte's byte (lo/32), each page's start
gcgen:  LDX #0
gg1:    TXA
        LSR
        LSR
        LSR
        LSR
        LSR
        STA GCTAB,X
        INX
        BNE gg1
        LDA #<MARKB
        STA T0
        LDA #>MARKB
        STA T1
        LDX #0
gg2:    LDA T0
        STA BPLO,X
        LDA T1
        STA BPHI,X
        LDA T0
        CLC
        ADC #8
        STA T0
        BCC gg3
        INC T1
gg3:    INX
        CPX #>CELLEND-CELL0
        BNE gg2
        RTS
bits:   .byte 1,2,4,8,16,32,64,128
; setmk: the cell GT marked: C set when it was not before
setmk:  JSR bitpos
        LDY #0
        LDA (BPT),Y
        AND BMK
        CLC
        BNE sk9
setm2:  LDY #0                  ; (a cell not marked) marked, counted
        LDA (BPT),Y
        ORA BMK
        STA (BPT),Y
        INC GLIVE
        BNE sk8
        INC GLIVE+1
sk8:    SEC
sk9:    RTS
; ismk: Z clear when marked (after bitpos)
ismk:   LDY #0
        LDA (BPT),Y
        AND BMK
        RTS
; dsw: the pair GCX and all it reaches marked by pointer reversal: GCC
; the cell worked on, GCP the way back (through the reversed fields; its
; bit 0 set when the field reversed is the cdr: pairs' addresses end in
; 00, so the tag needs no bitmap)
dsw:    LDA GCX
        STA GCC
        STA GT
        LDA GCX+1
        STA GCC+1
        STA GT+1
        LDA #0
        STA GCP
        STA GCP+1
        JSR bitpos
        JSR ismk
        BNE ds9
        JSR setm2
dsloop: LDY #0                  ; the car
        JSR dchild
        BCC dscdr
        LDY #0
        JSR dsdown
        JMP dsloop
dscdr:  LDY #2                  ; the cdr
        JSR dchild
        BCC dsback
        LDY #2
        JSR dsdown
        JMP dsloop
dsback: LDA GCP+1
        BEQ ds9
        LDA GCP
        LSR
        BCS dsb2
        LDY #0                  ; back from its car: then its cdr
        JSR dsup
        JMP dscdr
dsb2:   LDA GCP                 ; back from its cdr: further back
        AND #$FC
        STA GCP
        LDY #2
        JSR dsup
        JMP dsback
ds9:    RTS
; dsdown: into the field Y (0 car, 2 cdr) of GCC (GCX): the field the way
; back, GCP GCC tagged
dsdown: LDA GCP
        STA (GCC),Y
        INY
        LDA GCP+1
        STA (GCC),Y
        DEY
        TYA
        LSR
        ORA GCC
        STA GCP
        LDA GCC+1
        STA GCP+1
        LDA GCX
        STA GCC
        LDA GCX+1
        STA GCC+1
        JMP setm2               ; (its bits found by dchild)
; dsup: back up into GCP, its field Y given back (GCC), GCC the parent
dsup:   LDA (GCP),Y
        STA GCX
        LDA GCC
        STA (GCP),Y
        INY
        LDA (GCP),Y
        STA GCX+1
        LDA GCC+1
        STA (GCP),Y
        LDA GCP
        STA GCC
        LDA GCP+1
        STA GCC+1
        LDA GCX
        STA GCP
        LDA GCX+1
        STA GCP+1
        RTS
; dchild: GCC's field Y in GCX: C set when it is a pair not yet marked,
; its bits found (an atom: marked here)
dchild: LDA (GCC),Y
        STA GCX
        INY
        LDA (GCC),Y
        STA GCX+1
        LDA GCX
        LSR
        BCS dc8
        LSR
        BCS dcat
        LDA GCX
        ORA GCX+1
        BEQ dc8
        LDA GCX+1
        CMP #>CELL0
        BCC dc8
        CMP #>CELLEND
        BCS dc8
        STA GT+1
        LDA GCX
        STA GT
        JSR bitpos
        LDY #0
        LDA (BPT),Y
        AND BMK
        BNE dc8
        SEC
        RTS
dcat:   JSR matom
dc8:    CLC
        RTS
; compact: the byte heap's blocks of marked owners slid down
compact: LDA #<HEAP0
        STA GS
        STA GN
        LDA #>HEAP0
        STA GS+1
        STA GN+1
cp1:    LDA GS
        CMP HP
        LDA GS+1
        SBC HP+1
        BCC cp1a
        JMP cp9
cp1a:   LDY #0
        LDA (GS),Y
        STA GT
        INY
        LDA (GS),Y
        STA GT+1
        INY
        LDA (GS),Y
        STA GCX                 ; (the length)
        JSR bitpos
        JSR ismk
        BEQ cp5
        LDA GS                  ; live: moved down (when not in place)
        CMP GN
        BNE cp2
        LDA GS+1
        CMP GN+1
        BEQ cp4
cp2:    LDY #0
cp3:    LDA (GS),Y
        STA (GN),Y
        INY
        CPY #3
        BNE cp3
        LDA GS
        CLC
        ADC #3
        STA GCC
        LDA GS+1
        ADC #0
        STA GCC+1
        LDA GN
        CLC
        ADC #3
        STA GCP
        LDA GN+1
        ADC #0
        STA GCP+1
        LDY #0
        LDX GCX
        BEQ cp4
cp3b:   LDA (GCC),Y
        STA (GCP),Y
        INY
        DEX
        BNE cp3b
cp4:    LDY #2                  ; its owner told
        LDA GN
        CLC
        ADC #3
        STA (GT),Y
        INY
        LDA GN+1
        ADC #0
        STA (GT),Y
        LDA GN
        CLC
        ADC GCX
        STA GN
        BCC cp4a
        INC GN+1
cp4a:   LDA GN
        CLC
        ADC #3
        STA GN
        BCC cp5
        INC GN+1
cp5:    LDA GS
        CLC
        ADC GCX
        STA GS
        BCC cp5a
        INC GS+1
cp5a:   LDA GS
        CLC
        ADC #3
        STA GS
        BCC cp5b
        INC GS+1
cp5b:   JMP cp1
cp9:    LDA GN
        STA HP
        LDA GN+1
        STA HP+1
        RTS
; gcdone: the allocator from the first cell; NFREE the cells not marked
gcdone: LDA #<MARKB
        STA ABP
        LDA #>MARKB
        STA ABP+1
        LDA #<CELL0
        STA ACB
        LDA #>CELL0
        STA ACB+1
        SEC
        LDA #<NCELLS
        SBC GLIVE
        STA NFREE
        LDA #>NCELLS
        SBC GLIVE+1
        STA NFREE+1
        RTS

; ---------------- symbols ----------------
; intern: the name at Q1 (T4 characters) -> TOKV, its symbol (made when new)
intern: LDA T4
        CMP #32
        BCC in0
        JMP e_syn
in0:    LDA SYMHEAD
        STA Q0
        LDA SYMHEAD+1
        STA Q0+1
in1:    LDA Q0+1
        BEQ innew
        LDY #SY_LEN
        LDA (Q0),Y
        AND #$3F
        CMP T4
        BNE in4
        LDA Q0
        CLC
        ADC #SY_NAME
        STA Q2
        LDA Q0+1
        ADC #0
        STA Q2+1
        LDY #0
in2:    CPY T4
        BEQ in5
        LDA (Q1),Y
        CMP (Q2),Y
        BNE in4
        INY
        BNE in2
in4:    LDY #SY_NEXT
        LDA (Q0),Y
        TAX
        INY
        LDA (Q0),Y
        STA Q0+1
        STX Q0
        JMP in1
in5:    LDA Q0
        STA TOKV
        LDA Q0+1
        STA TOKV+1
        RTS
innew:  LDA T4                  ; 11 bytes and the name, in fours
        CLC
        ADC #14
        AND #$FC
        STA HN
        LDA #0
        STA HN+1
        JSR hneed
        LDA SYMB
        SEC
        SBC HN
        STA SYMB
        STA Q2
        LDA SYMB+1
        SBC #0
        STA SYMB+1
        STA Q2+1
        LDY #0
        LDA #K_SYM
        STA (Q2),Y
        LDA #0
        LDY #9
in6:    STA (Q2),Y              ; value, function, handler: none
        DEY
        BNE in6
        LDA Q2
        CLC
        ADC #2
        STA TOKV
        STA Q0
        LDA Q2+1
        ADC #0
        STA TOKV+1
        STA Q0+1
        LDY #SY_NEXT
        LDA SYMHEAD
        STA (Q0),Y
        INY
        LDA SYMHEAD+1
        STA (Q0),Y
        LDY #SY_LEN
        LDA T4
        STA (Q0),Y
        LDA Q0
        STA SYMHEAD
        CLC
        ADC #SY_NAME
        STA Q2
        LDA Q0+1
        STA SYMHEAD+1
        ADC #0
        STA Q2+1
        LDY #0
in7:    CPY T4
        BEQ in9
        LDA (Q1),Y
        STA (Q2),Y
        INY
        BNE in7
in9:    RTS
; issym: Q0 a symbol? C set (A: its kind otherwise)
issym:  LDA Q0
        AND #3
        CMP #2
        BNE is8
        LDA Q0
        AND #$FC
        STA Q1
        LDA Q0+1
        STA Q1+1
        LDY #0
        LDA (Q1),Y
        CMP #K_SYM
        BNE is8
        SEC
        RTS
is8:    CLC
        RTS
; nkind: Q0 a number? C set, A 0 small, K_BIG, K_BIGN, K_FRAC (Q1 used)
nkind:  LDA Q0
        LSR
        BCC nk1
        LDA #0
        SEC
        RTS
nk1:    LSR
        BCC nk8
        LDA Q0
        AND #$FC
        STA Q1
        LDA Q0+1
        STA Q1+1
        LDY #0
        LDA (Q1),Y
        CMP #K_BIG
        BCC nk8
        CMP #K_FRAC+1
        BCS nk8
        SEC
        RTS
nk8:    CLC
        RTS

; ---------------- registers: 8 numbers, a page of digits each ----------------
setp1:  CLC
        ADC #>DPG
        STA P1+1
        LDA #0
        STA P1
        RTS
setp2:  CLC
        ADC #>DPG
        STA P2+1
        LDA #0
        STA P2
        RTS
setpd:  CLC
        ADC #>DPG
        STA PD+1
        LDA #0
        STA PD
        RTS
; rload: register A = the number Q0 (Q1, Q2 used)
rload:  STA RD
        JSR setpd
        LDX RD
        LDA #0
        STA RS,X
        LDA Q0
        LSR
        BCC rlb
        LDA Q0+1                ; small: n = Q0 / 2, its sign and size
        CMP #$80
        ROR
        STA T1
        LDA Q0
        ROR
        STA T0
        LDA T1
        BPL rl2
        LDA #$80
        STA RS,X
        SEC
        LDA #0
        SBC T0
        STA T0
        LDA #0
        SBC T1
        STA T1
rl2:    LDY #0
        LDA T0
        STA (PD),Y
        INY
        LDA T1
        STA (PD),Y
        LDA #2
        LDY T1
        BNE rl3
        LDA #1
        LDY T0
        BNE rl3
        LDA #0
rl3:    STA RL,X
        RTS
rlb:    LDA Q0                  ; a bignum: its digits copied
        AND #$FC
        STA Q1
        LDA Q0+1
        STA Q1+1
        LDY #0
        LDA (Q1),Y
        CMP #K_BIGN
        BNE rl4
        LDA #$80
        STA RS,X
rl4:    INY
        LDA (Q1),Y
        STA RL,X
        TAX
        INY
        LDA (Q1),Y
        STA Q2
        INY
        LDA (Q1),Y
        STA Q2+1
        LDY #0
rl5:    LDA (Q2),Y
        STA (PD),Y
        INY
        DEX
        BNE rl5
        RTS
; rbox: register A as a value -> RV (a small integer when it fits)
rbox:   STA RD
        JSR setpd
        LDX RD
        LDA RL,X
        BNE rb1
        LDA #FIX0
        STA RV
        LDA #0
        STA RV+1
        RTS
rb1:    CMP #3
        BCS rbig
        LDY #0
        LDA (PD),Y
        STA T0
        LDA #0
        STA T1
        LDA RL,X
        CMP #2
        BNE rb2
        INY
        LDA (PD),Y
        STA T1
rb2:    LDA RS,X
        BMI rb3
        LDA T1
        CMP #$40
        BCS rbig
        BCC rb4
rb3:    LDA T1                  ; up to 16384
        CMP #$40
        BCC rb3a
        BNE rbig
        LDA T0
        BNE rbig
rb3a:   SEC
        LDA #0
        SBC T0
        STA T0
        LDA #0
        SBC T1
        STA T1
rb4:    LDA T0
        SEC
        ROL
        STA RV
        LDA T1
        ROL
        STA RV+1
        RTS
rbig:   LDA RL,X
        CLC
        ADC #3
        STA HN
        LDA #0
        ADC #0
        STA HN+1
        JSR hneed
        JSR alcell
        LDA HP
        STA Q2
        CLC
        ADC #3
        STA Q1
        LDA HP+1
        STA Q2+1
        ADC #0
        STA Q1+1
        LDY #0                  ; the block's head: its owner, its length
        LDA Q3
        STA (Q2),Y
        INY
        LDA Q3+1
        STA (Q2),Y
        INY
        LDX RD
        LDA RL,X
        STA (Q2),Y
        LDY #1                  ; the cell: kind, length, the digits
        STA (Q3),Y
        DEY
        LDA RS,X
        BPL rbg0
        LDA #K_BIGN
        BNE rbg1
rbg0:   LDA #K_BIG
rbg1:   STA (Q3),Y
        LDY #2
        LDA Q1
        STA (Q3),Y
        INY
        LDA Q1+1
        STA (Q3),Y
        LDA RL,X
        TAX
        LDY #0
rbg2:   LDA (PD),Y
        STA (Q1),Y
        INY
        DEX
        BNE rbg2
        LDA HP
        CLC
        ADC HN
        STA HP
        LDA HP+1
        ADC HN+1
        STA HP+1
        LDA Q3
        ORA #2
        STA RV
        LDA Q3+1
        STA RV+1
        RTS
; trimd: register RD's length from Y down past its top zeros
trimd:  CPY #0
        BEQ td2
        DEY
        LDA (PD),Y
        BEQ trimd
        INY
td2:    LDX RD
        TYA
        STA RL,X
        BNE td9
        STA RS,X
td9:    RTS
; setone: register A = 1
setone: STA RD
        JSR setpd
        LDX RD
        LDA #1
        STA RL,X
        LDY #0
        STA (PD),Y
        LDA #0
        STA RS,X
        RTS
; isone: register A is 1 or -1? Z set
isone:  TAX
        LDA RL,X
        CMP #1
        BNE io9
        TXA
        JSR setp1
        LDY #0
        LDA (P1),Y
        CMP #1
io9:    RTS
; rcopy: register RD = register RA
rcopy:  LDA RA
        JSR setp1
        LDA RD
        JSR setpd
        LDX RA
        LDA RS,X
        PHA
        LDA RL,X
        LDX RD
        STA RL,X
        PLA
        STA RS,X
        LDA RL,X
        TAX
        BEQ rc9
        LDY #0
rc1:    LDA (P1),Y
        STA (PD),Y
        INY
        DEX
        BNE rc1
rc9:    RTS
; lens: LA, LB the lengths of RA, RB; P1, P2, PD their pages
lens:   LDX RA
        LDA RL,X
        STA LA
        LDX RB
        LDA RL,X
        STA LB
        LDA RA
        JSR setp1
        LDA RB
        JSR setp2
        LDA RD
        JMP setpd
; ucmp: |RA| against |RB|: A 1 more, 0 the same, $FF less
ucmp:   JSR lens
        LDA LA
        CMP LB
        BNE uc5
        TAY
uc1:    DEY
        CPY #$FF
        BEQ uc0
        LDA (P1),Y
        CMP (P2),Y
        BEQ uc1
uc5:    BCC uc6
        LDA #1
        RTS
uc6:    LDA #$FF
        RTS
uc0:    LDA #0
        RTS
; uadd: RD = |RA| + |RB| (RD may be either)
uadd:   JSR lens
        LDA LA
        CMP LB
        BCS ua0
        LDX P1+1                ; the longer one first
        LDA P2+1
        STA P1+1
        STX P2+1
        LDX LA
        LDA LB
        STA LA
        STX LB
ua0:    LDY #0
        CLC
        LDX LB
        BEQ ua2
ua1:    LDA (P1),Y
        ADC (P2),Y
        STA (PD),Y
        INY
        DEX
        BNE ua1
ua2:    PHP
        LDA LA
        SEC
        SBC LB
        TAX
        PLP
        INX
        DEX
        BEQ ua4
ua3:    LDA (P1),Y
        ADC #0
        STA (PD),Y
        INY
        DEX
        BNE ua3
ua4:    BCC ua5
        CPY #255
        BCC ua4a
        JMP e_big
ua4a:   LDA #1
        STA (PD),Y
        INY
ua5:    LDX RD
        TYA
        STA RL,X
        RTS
; usub: RD = |RA| - |RB|, |RA| not less (RD may be either)
usub:   JSR lens
        LDY #0
        SEC
        LDX LB
        BEQ us2
us1:    LDA (P1),Y
        SBC (P2),Y
        STA (PD),Y
        INY
        DEX
        BNE us1
us2:    PHP
        LDA LA
        SEC
        SBC LB
        TAX
        PLP
        INX
        DEX
        BEQ us4
us3:    LDA (P1),Y
        SBC #0
        STA (PD),Y
        INY
        DEX
        BNE us3
us4:    LDY LA
        JMP trimd
; rsadd: RD = RA + RB, signed
rsadd:  LDX RA
        LDA RS,X
        STA T2
        LDX RB
        LDA RS,X
        STA T3
        CMP T2
        BNE sa2
        JSR uadd
        LDA T2
sa1:    LDX RD
        STA RS,X
        LDA RL,X
        BNE sa9
        STA RS,X
sa9:    RTS
sa2:    JSR ucmp
        BEQ sa4
        BMI sa3
        JSR usub
        LDA T2
        JMP sa1
sa3:    LDX RA
        LDA RB
        STA RA
        STX RB
        JSR usub
        LDA T3
        JMP sa1
sa4:    LDX RD
        LDA #0
        STA RL,X
        STA RS,X
        RTS
; sqset: SQ1-SQ4 for the factor A (a*b = sgq1[a+b] - sq2[255-a+b])
sqset:  STA T0
        CLC
        ADC #<SQ1LO
        STA SQ1
        LDA #>SQ1LO
        ADC #0
        STA SQ1+1
        LDA T0
        CLC
        ADC #<SQ1HI
        STA SQ3
        LDA #>SQ1HI
        ADC #0
        STA SQ3+1
        LDA #255
        SEC
        SBC T0
        STA T0
        CLC
        ADC #<SQ2LO
        STA SQ2
        LDA #>SQ2LO
        ADC #0
        STA SQ2+1
        LDA T0
        CLC
        ADC #<SQ2HI
        STA SQ4
        LDA #>SQ2HI
        ADC #0
        STA SQ4+1
        RTS
; umul: RD = RA * RB (RD neither of them), the sign theirs
umul:   JSR lens
        LDX RA
        LDA RS,X
        LDX RB
        EOR RS,X
        LDX RD
        STA RS,X
        LDA #0
        STA RL,X
        LDA LA
        BEQ mu0
        LDA LB
        BNE mu1
mu0:    STA RS,X
        RTS
mu1:    LDA LA
        CLC
        ADC LB
        STA T4                  ; (0: 256)
        BCC mu2
        BEQ mu2
        JMP e_big
mu2:    LDA #0
        LDY T4
mu3:    DEY
        STA (PD),Y
        CPY #0
        BNE mu3
        LDA P2+1
        STA mlb+2
        LDA PD+1
        STA mld1+2
        STA mld2+2
        LDA #0
        STA T3                  ; i
mu4:    LDY T3
        LDA (P1),Y
        BEQ mu8
        JSR sqset
        LDA T3
        STA mld1+1
        STA mld2+1
        LDA #0
        STA CY
        TAX
mlb:    LDY $FF00,X
        SEC
        LDA (SQ1),Y
        SBC (SQ2),Y
        STA T0
        LDA (SQ3),Y
        SBC (SQ4),Y
        TAY
        LDA T0
        CLC
        ADC CY
        BCC ml2
        INY
ml2:    CLC
mld1:   ADC $FF00,X
        BCC ml3
        INY
mld2:
ml3:    STA $FF00,X
        STY CY
        INX
        CPX LB
        BNE mlb
        LDA T3
        CLC
        ADC LB
        TAY
        LDA CY
        STA (PD),Y
        JSR poll
mu8:    INC T3
        LDA T3
        CMP LA
        BNE mu4
        LDY T4
        BNE mu9
        LDY #255                ; 256 bytes: the top one must be 0
        LDA (PD),Y
        BEQ mu9a
        JMP e_big
mu9a:   LDY #255
mu9:    JMP trimd
; mulsmall: register RD = RD * MK + CY (MK, CY bytes)
mulsmall: LDA RD
        JSR setpd
        LDA PD+1
        STA msl+2
        STA mss+2
        LDA MK
        JSR sqset
        LDX RD
        LDA RL,X
        STA LA
        LDX #0
ms1:    CPX LA
        BEQ ms3
msl:    LDY $FF00,X
        SEC
        LDA (SQ1),Y
        SBC (SQ2),Y
        STA T0
        LDA (SQ3),Y
        SBC (SQ4),Y
        TAY
        LDA T0
        CLC
        ADC CY
        BCC mss
        INY
mss:    STA $FF00,X
        STY CY
        INX
        JMP ms1
ms3:    LDA CY
        BEQ ms4
        CPX #255
        BCC ms3a
        JMP e_big
ms3a:   TXA
        TAY
        LDA CY
        STA (PD),Y
        INX
ms4:    TXA
        LDX RD
        STA RL,X
        RTS
; div100: register RD = RD / 100 -> A the remainder
div100: LDA RD
        JSR setpd
        LDX RD
        LDA RL,X
        STA T4
        TAY
        LDA #0
        STA T2
dv1:    DEY
        CPY #$FF
        BEQ dv9
        LDX T2
        LDA (PD),Y
        CLC
        ADC d100r,X
        STA T0
        LDA #0
        ROL
        STA T3
        LDA d100q,X
        STA T1
dv2:    LDA T3
        BNE dv3
        LDA T0
        CMP #100
        BCC dv4
dv3:    LDA T0
        SEC
        SBC #100
        STA T0
        LDA T3
        SBC #0
        STA T3
        INC T1
        JMP dv2
dv4:    LDA T1
        STA (PD),Y
        LDA T0
        STA T2
        JMP dv1
dv9:    LDY T4
        JSR trimd
        LDA T2
        RTS
; shl1: register RD = RD*2 + C
shl1:   PHP
        LDA RD
        JSR setpd
        LDX RD
        LDA RL,X
        TAX
        LDY #0
        PLP
        INX
        DEX
        BEQ sh2
sh1:    LDA (PD),Y
        ROL
        STA (PD),Y
        INY
        DEX
        BNE sh1
sh2:    BCC sh3
        CPY #255
        BCC sh2a
        JMP e_big
sh2a:   LDA #1
        STA (PD),Y
        INY
sh3:    TYA
        LDX RD
        STA RL,X
        RTS
; shr1: register RD = RD/2
shr1:   LDA RD
        JSR setpd
        LDX RD
        LDA RL,X
        TAY
        TAX
        BEQ sr9
        CLC
sr1:    DEY
        LDA (PD),Y
        ROR
        STA (PD),Y
        DEX
        BNE sr1
        LDX RD
        LDY RL,X
        JMP trimd
sr9:    RTS
; shr8: register RD = RD/256 (its lowest digit gone)
shr8:   LDA RD
        JSR setpd
        LDX RD
        LDA RL,X
        BEQ sr9
        TAX
        DEX
        STX T4
        LDY #0
s81:    CPY T4
        BEQ s82
        INY
        LDA (PD),Y
        DEY
        STA (PD),Y
        INY
        BNE s81
s82:    LDX RD
        LDA T4
        STA RL,X
        RTS
; shl8: register RD = RD*256
shl8:   LDA RD
        JSR setpd
        LDX RD
        LDA RL,X
        BEQ sr9
        CMP #255
        BCC s83
        JMP e_big
s83:    TAY
s84:    DEY
        LDA (PD),Y
        INY
        STA (PD),Y
        DEY
        BNE s84
        LDA #0
        STA (PD),Y
        INC RL,X
        RTS
; udivmod: register DQ = |RA| / |RB|, DR the remainder (RB not 0; all
; four apart): bit by bit, the remainder shifted in
udivmod: LDA RA
        STA DA
        LDA RB
        STA DB
        LDA RD
        STA DQ
        JSR ucmp
        BPL ud1
        LDA DA                  ; less: 0, the remainder all of it
        STA RA
        LDA DR
        STA RD
        JSR rcopy
        LDX DQ
        LDA #0
        STA RL,X
        STA RS,X
        LDX DR
        STA RS,X
        RTS
ud1:    LDX DR
        LDA #0
        STA RL,X
        STA RS,X
        LDX DA
        LDA RL,X
        STA DLEN
        STA T5                  ; (the byte)
        LDA DQ
        JSR setpd
        LDA #0
        LDY DLEN
ud2:    DEY
        STA (PD),Y
        CPY #0
        BNE ud2
        LDA DA
        CLC
        ADC #>DPG
        STA DAP+1
        LDA #0
        STA DAP
ud3:    DEC T5
        LDA #$80
        STA DMSK
ud4:    LDY T5
        LDA (DAP),Y
        AND DMSK
        CMP #1                  ; C: the bit
        LDA DR
        STA RD
        JSR shl1
        LDA DR
        STA RA
        LDA DB
        STA RB
        JSR ucmp
        BMI ud5
        LDA DR
        STA RD
        JSR usub
        LDA DQ
        JSR setpd
        LDY T5
        LDA (PD),Y
        ORA DMSK
        STA (PD),Y
ud5:    LSR DMSK
        BCC ud4
        JSR poll
        LDA T5
        BNE ud3
        LDA DQ
        STA RD
        JSR setpd
        LDY DLEN
        JSR trimd
        LDX DQ
        LDA #0
        STA RS,X
        RTS
; gcd: of |RA| and |RB| in registers 6 and 7 -> A the one holding it
gcd:    LDA #6
        STA RD
        JSR rcopy
        LDA RB
        STA RA
        LDA #7
        STA RD
        JSR rcopy
        LDA #6
        STA GU
        LDA #7
        STA GV
        LDA #0
        STA RS+6
        STA RS+7
        STA GK
        STA GK+1
        LDA RL+6
        BNE gc1
        LDA GV
        RTS
gc1:    LDA RL+7
        BNE gc2
        LDA GU
        RTS
gc2:    LDA DPG+$600            ; the twos they share
        ORA DPG+$700
        BNE gc3
        LDA #6
        STA RD
        JSR shr8
        LDA #7
        STA RD
        JSR shr8
        LDA GK
        CLC
        ADC #8
        STA GK
        BCC gc2
        INC GK+1
        BNE gc2
gc3:    LSR
        BCS gc4
        LDA #6
        STA RD
        JSR shr1
        LDA #7
        STA RD
        JSR shr1
        INC GK
        BNE gc2
        INC GK+1
        BNE gc2
gc4:    LDA GU                  ; U odd
        JSR odd
gcl:    LDA GV
        JSR odd
        LDA GU
        STA RA
        LDA GV
        STA RB
        JSR ucmp
        BMI gc5
        LDX GU
        LDA GV
        STA GU
        STX GV
gc5:    LDA GV                  ; V = V - U
        STA RA
        STA RD
        LDA GU
        STA RB
        JSR usub
        JSR poll
        LDX GV
        LDA RL,X
        BNE gcl
        LDA GU                  ; U times 2^GK
        STA RD
gc6:    LDA GK
        CMP #8
        LDA GK+1
        SBC #0
        BCC gc7
        JSR shl8
        LDA GK
        SEC
        SBC #8
        STA GK
        BCS gc6
        DEC GK+1
        JMP gc6
gc7:    LDA GK
        BEQ gc8
        CLC
        JSR shl1
        DEC GK
        JMP gc7
gc8:    LDA GU
        RTS
; odd: register A's twos taken out
odd:    STA RD
        TAX
        JSR setpd
od1:    LDY #0
        LDA (PD),Y
        BNE od2
        JSR shr8
        JMP od1
od2:    LSR
        BCS od9
        JSR shr1
        JMP od1
od9:    RTS

; ---------------- numbers as values: integers and fractions ----------------
; ldrat: Q0 in registers A (numerator) and X (denominator)
ldrat:  STA LRN
        STX LRD
        JSR nkind
        CMP #K_FRAC
        BNE lr1
        LDY #2
        LDA (Q1),Y
        STA LRP
        INY
        LDA (Q1),Y
        STA LRP+1
        LDA LRP
        STA Q0
        LDA LRP+1
        STA Q0+1
        JSR car0
        LDA LRN
        JSR rload
        LDA LRP
        STA Q0
        LDA LRP+1
        STA Q0+1
        JSR cdr0
        LDA LRD
        JMP rload
lr1:    LDA LRN
        JSR rload
        LDA LRD
        JMP setone
; mkrat: registers MRN/MRD (lowest terms, the denominator positive) -> RV
mkrat:  LDA MRD
        JSR isone
        BNE mr1
        LDA MRN
        JMP rbox
mr1:    LDA MRN
        JSR rbox
        LDX #RV
        JSR pushz
        LDA MRD
        JSR rbox
        JSR rvcd
        LDX #CA
        JSR popz
        JSR cons
        JSR alcell              ; (RV, the pair, a root)
        LDY #0
        LDA #K_FRAC
        STA (Q3),Y
        INY
        LDA #0
        STA (Q3),Y
        INY
        LDA RV
        STA (Q3),Y
        INY
        LDA RV+1
        STA (Q3),Y
        LDA Q3
        ORA #2
        STA RV
        LDA Q3+1
        STA RV+1
        RTS
; normal: registers 4/5 (the denominator positive) in lowest terms -> RV
normal: LDA RL+4
        BNE no1
        LDA #FIX0
        STA RV
        LDA #0
        STA RV+1
        RTS
no1:    LDA #4
        STA RA
        LDA #5
        STA RB
        JSR gcd
        STA NG
        JSR isone
        BNE no2
        LDA #4
        STA MRN
        LDA #5
        STA MRD
        JMP mkrat
no2:    LDA RS+4
        PHA
        LDA #4
        STA RA
        LDA NG
        STA RB
        LDA #0
        STA RD
        LDA #1
        STA DR
        JSR udivmod
        LDA #5
        STA RA
        LDA NG
        STA RB
        LDA #2
        STA RD
        LDA #3
        STA DR
        JSR udivmod
        PLA
        STA RS+0
        LDA #0
        STA MRN
        LDA #2
        STA MRD
        JMP mkrat
; nadd: NA + NB -> RV
nadd:   LDA NA
        AND NB
        LSR
        BCC na1
        LDA NB                  ; both small: NA + NB - 1 when it fits
        AND #$FE
        CLC
        ADC NA
        STA RV
        LDA NB+1
        ADC NA+1
        STA RV+1
        BVS na1
        RTS
na1:    JSR ld2
        LDA #1
        JSR isone
        BNE na2
        LDA #3
        JSR isone
        BNE na2
        LDA RS+1
        ORA RS+3
        BNE na2
        LDA #0                  ; integers
        STA RA
        LDA #2
        STA RB
        LDA #4
        STA RD
        JSR rsadd
        LDA #4
        JMP rbox
na2:    LDA #0                  ; a/b + c/d = (ad + cb) / bd
        LDX #3
        LDY #6
        JSR mul3
        LDA #2
        LDX #1
        LDY #7
        JSR mul3
        LDA #6
        STA RA
        LDA #7
        STA RB
        LDA #4
        STA RD
        JSR rsadd
        LDA #1
        LDX #3
        LDY #5
        JSR mul3
        JMP normal
; mul3: register Y = register A * register X
mul3:   STA RA
        STX RB
        STY RD
        JMP umul
; ld2: NA in registers 0/1, NB in 2/3
ld2:    LDA NA
        STA Q0
        LDA NA+1
        STA Q0+1
        LDA #0
        LDX #1
        JSR ldrat
        LDA NB
        STA Q0
        LDA NB+1
        STA Q0+1
        LDA #2
        LDX #3
        JMP ldrat
; nmul: NA * NB -> RV
nmul:   JSR ld2
        LDA #0
        LDX #2
        LDY #4
        JSR mul3
        LDA #1
        JSR isone
        BNE nm1
        LDA #3
        JSR isone
        BNE nm1
        LDA #4
        JMP rbox
nm1:    LDA #1
        LDX #3
        LDY #5
        JSR mul3
        JMP normal
; ninv: 1/NA -> RV (?DIVISION BY ZERO)
ninv:   LDA NA
        STA Q0
        LDA NA+1
        STA Q0+1
        LDA #5
        LDX #4
        JSR ldrat
        LDA RL+5
        BNE ni1
        JMP e_div
ni1:    LDA RS+5
        STA RS+4
        LDA #0
        STA RS+5
        LDA #4
        STA MRN
        LDA #5
        STA MRD
        JMP mkrat
; nneg: -NA -> RV
nneg:   LDA NA
        LSR
        BCC ne1
        LDA NA+1
        CMP #$80
        BNE ne0
        LDA NA
        CMP #1
        BEQ ne1
ne0:    SEC
        LDA #2
        SBC NA
        STA RV
        LDA #0
        SBC NA+1
        STA RV+1
        RTS
ne1:    LDA NA
        STA Q0
        LDA NA+1
        STA Q0+1
        LDA #4
        LDX #5
        JSR ldrat
        LDA RL+4
        BEQ ne2
        LDA RS+4
        EOR #$80
        STA RS+4
ne2:    LDA #4
        STA MRN
        LDA #5
        STA MRD
        JMP mkrat
; npow: NA ^ NB, NB a small integer -> RV (V2, V3 used)
npow:   LDA NB
        LSR
        BCS np0
        JMP e_big
np0:    LDA NB+1
        CMP #$80
        ROR
        STA PE+1
        LDA NB
        ROR
        STA PE
        LDA PE+1
        BPL np1
        JSR ninv
        LDA RV
        STA NA
        LDA RV+1
        STA NA+1
        SEC
        LDA #0
        SBC PE
        STA PE
        LDA #0
        SBC PE+1
        STA PE+1
np1:    LDA NA
        STA V2
        LDA NA+1
        STA V2+1
        LDA #FIX1
        STA V3
        LDA #0
        STA V3+1
np2:    LDA PE
        ORA PE+1
        BEQ np9
        LDA PE
        LSR
        BCC np3
        LDA V3
        STA NA
        LDA V3+1
        STA NA+1
        LDA V2
        STA NB
        LDA V2+1
        STA NB+1
        JSR nmul
        LDA RV
        STA V3
        LDA RV+1
        STA V3+1
np3:    LSR PE+1
        ROR PE
        LDA PE
        ORA PE+1
        BEQ np9
        LDA V2
        STA NA
        STA NB
        LDA V2+1
        STA NA+1
        STA NB+1
        JSR nmul
        LDA RV
        STA V2
        LDA RV+1
        STA V2+1
        JSR poll
        JMP np2
np9:    LDA V3
        STA RV
        LDA V3+1
        STA RV+1
        RTS
; nfact: NA! (NA a small integer, not negative) -> RV
nfact:  LDA NA+1
        CMP #$80
        ROR
        STA FN+1
        LDA NA
        ROR
        STA FN
        LDA #0
        JSR setone
        LDA #2
        STA FI
        LDA #0
        STA FI+1
nf1:    LDA FN
        CMP FI
        LDA FN+1
        SBC FI+1
        BCC nf9
        LDA #0
        STA RD
        LDA FI+1
        BNE nf2
        LDA FI
        STA MK
        LDA #0
        STA CY
        JSR mulsmall
        JMP nf3
nf2:    LDA FI                  ; a factor past 255: register 1
        STA DPG+$100
        LDA FI+1
        STA DPG+$101
        LDA #2
        STA RL+1
        LDA #0
        STA RS+1
        LDA #0
        LDX #1
        LDY #2
        JSR mul3
        LDA #2
        STA RA
        LDA #0
        STA RD
        JSR rcopy
nf3:    JSR poll
        INC FI
        BNE nf1
        INC FI+1
        BNE nf1
nf9:    LDA #0
        JMP rbox

; gensq: the squares' tables (sgq1[k] = k*k/4, sq2[k] = sgq1[|k-255|])
gensq:  LDA #<SQ1LO
        STA Q0
        LDA #>SQ1LO
        STA Q0+1
        LDA #<SQ1HI
        STA Q1
        LDA #>SQ1HI
        STA Q1+1
        LDA #0
        STA T0                  ; f
        STA T1
        STA T2                  ; k
        STA T3
        LDY #0
gs1:    LDA T0
        STA (Q0),Y
        LDA T1
        STA (Q1),Y
        INC T2                  ; f += (k+1)/2
        BNE gs2
        INC T3
gs2:    LDA T3
        LSR
        LDA T2
        ROR
        CLC
        ADC T0
        STA T0
        LDA T1                  ; ((k+1)/2 < 256 here)
        ADC #0
        STA T1
        INY
        BNE gs1
        INC Q0+1
        INC Q1+1
        LDA T3
        CMP #2
        BNE gs1
        LDX #0                  ; sq2[k] = sgq1[255-k], k < 256
gs3:    TXA
        EOR #$FF
        TAY
        LDA SQ1LO,Y
        STA SQ2LO,X
        LDA SQ1HI,Y
        STA SQ2HI,X
        LDA SQ1LO,X             ; sq2[255+k] = sgq1[k]
        STA SQ2LO+255,X
        LDA SQ1HI,X
        STA SQ2HI+255,X
        INX
        BNE gs3
        RTS

; ---------------- the reader: a line of infix to an expression ----------------
; rdline: the line at RDP -> RV (nil: nothing on it)
rdline: LDA #0
        STA LP
        STA ECOL
        JSR gettok
        LDA TOKT
        BNE rl6
        STA RV
        STA RV+1
        RTS
rl6:    JSR pexpr
        LDA TOKT
        CMP #T_ASN
        BNE rl7
        LDX #RV
        JSR pushz
        JSR gettok
        JSR pexpr
        JSR rvv1
        LDX #V0
        JSR popz
        LDA #<s_asn
        LDX #>s_asn
        JSR mk2a
rl7:    LDA TOKT
        BEQ rl9
        JMP e_syn
rl9:    RTS
rvv1:   LDA RV
        STA V1
        LDA RV+1
        STA V1+1
        RTS
rvv0:   LDA RV
        STA V0
        LDA RV+1
        STA V0+1
        RTS
mk2a:   STA Q2                  ; (Q2 V0 V1), Q2 = A/X
        STX Q2+1
        JMP mk2
mk1a:   STA Q2
        STX Q2+1
        JMP mk1
; gettok: the next token: TOKT, TOKV (numbers, names, %n), TOKC its column
; (RV kept)
gettok: LDY LP
gt0:    LDA (RDP),Y
        CMP #32
        BNE gt1
        INY
        BNE gt0
gt1:    STY TOKC
        CMP #0
        BNE gt2
        STA TOKT
        STY LP
        RTS
gt2:    JSR isdig
        BCC gt3
        JMP gtnum
gt3:    JSR isalpha
        BCC gt4
        JMP gtname
gt4:    CMP #':'
        BNE gt5
        INY
        LDA (RDP),Y
        CMP #'='
        BNE gtbad
        INY
        STY LP
        LDA #T_ASN
        STA TOKT
        RTS
gt5:    CMP #'%'
        BNE gt7
        LDA #0
        STA T0
gt6:    INY
        LDA (RDP),Y
        JSR isdig
        BCC gt6a
        SBC #'0'                ; (C set)
        STA T1
        LDA T0
        CMP #26
        BCS gtbad
        ASL
        ASL
        ADC T0
        ASL
        ADC T1
        STA T0
        BCS gtbad
        BCC gt6
gt6a:   STY LP
        LDA T0
        ASL
        ORA #1
        STA TOKV
        LDA #0
        ROL
        STA TOKV+1
        LDA #T_HIST
        STA TOKT
        RTS
gt7:    LDX #optab9-optab-1
gt8:    CMP optab,X
        BEQ gt9
        DEX
        BPL gt8
gtbad:  JMP e_syn
gt9:    STA TOKT
        INY
        STY LP
        RTS
optab:  .byte "+-*/^!(),[]="
optab9:
isdig:  CMP #'0'
        BCC id8
        CMP #'9'+1
        BCS id8
        SEC
        RTS
id8:    CLC
        RTS
isalpha: CMP #$41               ; a-z, A-Z in the lowercase set
        BCC ia8
        CMP #$5B
        BCC ia9
        CMP #$C1
        BCC ia8
        CMP #$DB
        BCS ia8
ia9:    SEC
        RTS
ia8:    CLC
        RTS
gtnum:  STY T5                  ; digits: register 0 times 10 plus each
        LDX #RV
        JSR pushz
        LDA #0
        STA RL+0
        STA RS+0
        LDY T5
gn1:    LDA (RDP),Y
        JSR isdig
        BCC gn3
        SBC #'0'
        STA CY
        LDA #10
        STA MK
        LDA #0
        STA RD
        STY T5
        JSR mulsmall
        LDY T5
        INY
        BNE gn1
gn3:    STY LP
        LDA #0
        JSR rbox
        LDA RV
        STA TOKV
        LDA RV+1
        STA TOKV+1
        LDX #RV
        JSR popz
        LDA #T_NUM
        STA TOKT
        RTS
gtname: STY T5
gm1:    INY
        LDA (RDP),Y
        JSR isalpha
        BCS gm1
        JSR isdig
        BCS gm1
        STY LP
        TYA
        SEC
        SBC T5
        STA T4
        LDA RDP
        CLC
        ADC T5
        STA Q1
        LDA RDP+1
        ADC #0
        STA Q1+1
        JSR intern
        LDA #T_NAME
        STA TOKT
        RTS
; pexpr: sum [= expr]; a sum: term {+ term | - term}, as (+ ...), a - b
; as a + (* -1 b). (The levels joined, and ppost in ppower, for the
; 6502's stack: 8 bytes a parenthesis.)
pexpr:  JSR pterm
        LDX #RV
        JSR pushz
        LDA #1
        PHA
psm1:    LDA TOKT
        CMP #'+'
        BEQ psm2
        CMP #'-'
        BNE psm8
psm2:    PHA
        JSR gettok
        JSR pterm
        PLA
        CMP #'-'
        BNE psm3
        JSR negv
psm3:    LDX #RV
        JSR pushz
        PLA
        CLC
        ADC #1
        PHA
        JMP psm1
psm8:   PLA
        CMP #1
        BNE psm9
        LDX #RV
        JSR popz
        JMP peq
psm9:   JSR mklist
        LDA #<s_plus
        LDX #>s_plus
        JSR headrv
peq:    LDA TOKT
        CMP #'='
        BNE peq9
        LDX #RV
        JSR pushz
        JSR gettok
        JSR pexpr
        JSR rvv1
        LDX #V0
        JSR popz
        LDA #<s_eq
        LDX #>s_eq
        JMP mk2a
peq9:   RTS
headrv: STA CA                  ; RV = (A/X . RV)
        STX CA+1
        JSR rvcd
        JMP cons
; pterm: unary {* unary | / unary}, a / b as a * b^-1
pterm:  JSR punary
        LDX #RV
        JSR pushz
        LDA #1
        PHA
pt1:    LDA TOKT
        CMP #'*'
        BEQ pt2
        CMP #'/'
        BNE pt8
pt2:    PHA
        JSR gettok
        JSR punary
        PLA
        CMP #'/'
        BNE pt3
        JSR rvv0
        LDA #<FIXM1
        STA V1
        STA V1+1
        LDA #<s_pow
        LDX #>s_pow
        JSR mk2a
pt3:    LDX #RV
        JSR pushz
        PLA
        CLC
        ADC #1
        PHA
        JMP pt1
pt8:    PLA
        CMP #1
        BNE pt9
        LDX #RV
        JMP popz
pt9:    JSR mklist
        LDA #<s_times
        LDX #>s_times
        JMP headrv
; punary: -unary | +unary | power
punary: LDA TOKT
        CMP #'-'
        BNE pun1
        JSR gettok
        JSR punary
        JMP negv
pun1:    CMP #'+'
        BNE ppower
        JSR gettok
        JMP punary
; ppower: primary {!} [^ unary] (to the right)
ppower: JSR pprim
pq1:    LDA TOKT
        CMP #'!'
        BNE pq2
        JSR rvv0
        LDA #<s_fact
        LDX #>s_fact
        JSR mk1a
        JSR gettok
        JMP pq1
pq2:    CMP #'^'
        BNE pp9
        LDX #RV
        JSR pushz
        JSR gettok
        JSR punary
        JSR rvv1
        LDX #V0
        JSR popz
        LDA #<s_pow
        LDX #>s_pow
        JMP mk2a
pp9:    RTS
; negv: RV negated: a number's sign, else (* -1 RV)
negv:   LDA RV
        STA Q0
        STA NA
        LDA RV+1
        STA Q0+1
        STA NA+1
        JSR nkind
        BCC nv1
        JMP nneg
nv1:    JSR rvv1
        LDA #<FIXM1
        STA V0
        STA V0+1
        LDA #<s_times
        LDX #>s_times
        JMP mk2a
; pprim: number, name, name(args), (expr), [args], %, %n
pprim:  TSX
        CPX #STKMIN
        BCS pr0
        JMP e_oom
pr0:    LDA TOKT
        CMP #T_NUM
        BNE pr1
        LDA TOKV
        STA RV
        LDA TOKV+1
        STA RV+1
        JMP gettok
pr1:    CMP #T_NAME
        BNE pr3
        LDX #TOKV
        JSR pushz
        JSR gettok
        LDA TOKT
        CMP #'('
        BEQ pr2
        LDX #RV
        JMP popz
pr2:    JSR gettok
        LDA #')'
        JSR pargs
        JSR rvcd
        LDX #CA
        JSR popz
        JSR cons
        JMP gettok
pr3:    CMP #'('
        BNE pr4
        JSR gettok
        JSR pexpr
        LDA TOKT
        CMP #')'
        BNE prbad
        JMP gettok
pr4:    CMP #'['
        BNE pr5
        JSR gettok
        LDA #']'
        JSR pargs
        LDA #<s_list
        LDX #>s_list
        JSR headrv
        JMP gettok
pr5:    CMP #T_HIST
        BNE prbad
        LDA TOKV+1
        LSR
        LDA TOKV
        ROR
        BNE pr6
        LDA HCNT                ; %: the last
pr6:    CMP #0
        BEQ pr7
        CMP HCNT
        BEQ pr6a
        BCS pr7
pr6a:   SEC
        SBC #1
        ASL
        TAY
        BCS pr6b
        LDA HISTV,Y
        STA RV
        LDA HISTV+1,Y
        STA RV+1
        JMP gettok
pr6b:   LDA HISTV+256,Y
        STA RV
        LDA HISTV+257,Y
        STA RV+1
        JMP gettok
pr7:    JMP e_nores
prbad:  JMP e_syn
; pargs: expressions split by commas up to the closer A -> RV a list
pargs:  PHA
        LDA #0
        PHA
        TSX
        LDA STACK+2,X
        CMP TOKT
        BEQ pa8
pa1:    JSR pexpr
        LDX #RV
        JSR pushz
        PLA
        CLC
        ADC #1
        PHA
        LDA TOKT
        CMP #','
        BNE pa2
        JSR gettok
        JMP pa1
pa2:    TSX
        LDA STACK+2,X
        CMP TOKT
        BNE prbad
pa8:    PLA
        TAX
        PLA
        TXA
        JMP mklist

; ---------------- eval ----------------
; eval: EV -> RV. Numbers are themselves, a symbol its value (or itself),
; (f a ...): a special form's handler gets it whole; else the arguments
; evaluated (AL), then f's handler, f's definition, or (f args) as it is
eval:   JSR poll
        TSX
        CPX #STKMIN
        BCS ev0
        JMP e_oom
ev0:    LDA EV
        LSR
        BCS evself
        LSR
        BCS evatom
        LDA EV
        ORA EV+1
        BNE evpair
evself: LDA EV
        STA RV
        LDA EV+1
        STA RV+1
        RTS
evatom: LDA EV
        STA Q0
        LDA EV+1
        STA Q0+1
        JSR issym
        BCC evself
        LDY #SY_VAL
        LDA (EV),Y
        STA RV
        INY
        LDA (EV),Y
        STA RV+1
        ORA RV
        BEQ evself
        RTS
evpair: LDX #EV                 ; the frame: the expression
        JSR pushz
        LDA EV
        STA Q0
        LDA EV+1
        STA Q0+1
        JSR car0
        JSR issym
        BCC ev1
        LDY #SY_LEN
        LDA (Q0),Y
        BPL ev1
        JSR callh               ; a special form
        JMP evret
ev1:    LDX #Q0                 ; the arguments, one by one, into a
        JSR peekz               ;  list (newest first: CW) kept on the
        JSR cdr0                ;  eval stack across each eval
        LDA #0
        STA CW
        STA CW+1
ev2:    LDA Q0+1
        BEQ ev4
        LDA Q0
        STA Q1
        LDA Q0+1
        STA Q1+1
        JSR car0
        LDA Q0
        STA EV
        LDA Q0+1
        STA EV+1
        LDA Q1
        STA Q0
        LDA Q1+1
        STA Q0+1
        JSR cdr0
        LDX #Q0
        JSR pushz
        LDX #CW
        JSR pushz
        JSR eval
        LDX #CD
        JSR popz
        LDA RV
        STA CA
        LDA RV+1
        STA CA+1
        JSR cons
        LDX #Q0
        JSR popz
        LDA RV
        STA CW
        LDA RV+1
        STA CW+1
        JMP ev2
ev4:    LDA CW
        STA RV
        LDA CW+1
        STA RV+1
        JSR nrev
        LDA RV
        STA AL
        LDA RV+1
        STA AL+1
        LDX #EV
        JSR peekz
        LDA EV
        STA Q0
        LDA EV+1
        STA Q0+1
        JSR car0
        JSR issym
        BCC evdef
        LDY #SY_HND+1
        LDA (Q0),Y
        BEQ ev5
        JSR callh
        JMP evret
ev5:    LDY #SY_FN+1
        LDA (Q0),Y
        BEQ evdef
        JSR apply
        JMP evret
evdef:  LDA Q0                  ; (f args) as it is
        LDX Q0+1
        JSR unev
evret:  LDX #CW
        JMP popz
; unev: RV = (A/X . AL)
unev:   STA CA
        STX CA+1
        LDA AL
        STA CD
        LDA AL+1
        STA CD+1
        JMP cons
; nrev: the list RV (its own cells) reversed in place
nrev:   LDA #0
        STA Q1
        STA Q1+1
nr1:    LDA RV+1
        BEQ nr9
        LDY #2
        LDA (RV),Y
        STA Q2
        LDA Q1
        STA (RV),Y
        INY
        LDA (RV),Y
        STA Q2+1
        LDA Q1+1
        STA (RV),Y
        LDA RV
        STA Q1
        LDA RV+1
        STA Q1+1
        LDA Q2
        STA RV
        LDA Q2+1
        STA RV+1
        JMP nr1
nr9:    LDA Q1
        STA RV
        LDA Q1+1
        STA RV+1
        RTS
; callh: the handler of the symbol Q0
callh:  LDY #SY_HND
        LDA (Q0),Y
        STA JMPV
        INY
        LDA (Q0),Y
        STA JMPV+1
        JMP (JMPV)
; apply: the symbol Q0's definition on AL: its parameters bound (the old
; values on the binding stack), its body evaluated, the old values back;
; a count that does not match: (f args) as it is
apply:  LDA Q0
        STA FNS
        LDA Q0+1
        STA FNS+1
        LDY #SY_FN
        LDA (Q0),Y
        STA Q2
        INY
        LDA (Q0),Y
        STA Q2+1
        LDA Q2                  ; Q2 the parameters, Q3 the arguments
        STA Q0
        LDA Q2+1
        STA Q0+1
        JSR car0
        LDA Q0
        STA Q2
        LDA Q0+1
        STA Q2+1
        LDA AL
        STA Q3
        LDA AL+1
        STA Q3+1
ap1:    LDA Q2+1
        BEQ ap2
        LDA Q3+1
        BEQ ap8
        LDY #2
        LDA (Q2),Y
        TAX
        INY
        LDA (Q2),Y
        STA Q2+1
        STX Q2
        LDY #2
        LDA (Q3),Y
        TAX
        INY
        LDA (Q3),Y
        STA Q3+1
        STX Q3
        JMP ap1
ap2:    LDA Q3+1
        BEQ ap3
ap8:    LDA FNS
        LDX FNS+1
        JMP unev
ap3:    LDA BSP
        PHA
        LDY #SY_FN              ; bind
        LDA (FNS),Y
        STA Q0
        INY
        LDA (FNS),Y
        STA Q0+1
        JSR car0
        LDA Q0
        STA Q2
        LDA Q0+1
        STA Q2+1
        LDA AL
        STA Q3
        LDA AL+1
        STA Q3+1
ap4:    LDA Q2+1
        BEQ ap6
        LDX BSP
        CPX #252
        BCC ap5
        JMP e_oom
ap5:    LDY #0                  ; the parameter
        LDA (Q2),Y
        STA Q0
        STA BSTK,X
        INY
        LDA (Q2),Y
        STA Q0+1
        STA BSTK+1,X
        LDY #SY_VAL             ; its old value kept
        LDA (Q0),Y
        STA BSTK+2,X
        INY
        LDA (Q0),Y
        STA BSTK+3,X
        TXA
        CLC
        ADC #4
        STA BSP
        LDY #0                  ; the argument its value
        LDA (Q3),Y
        LDY #SY_VAL
        STA (Q0),Y
        LDY #1
        LDA (Q3),Y
        LDY #SY_VAL+1
        STA (Q0),Y
        LDY #2
        LDA (Q2),Y
        TAX
        INY
        LDA (Q2),Y
        STA Q2+1
        STX Q2
        LDY #2
        LDA (Q3),Y
        TAX
        INY
        LDA (Q3),Y
        STA Q3+1
        STX Q3
        JMP ap4
ap6:    LDY #SY_FN              ; the body
        LDA (FNS),Y
        STA Q0
        INY
        LDA (FNS),Y
        STA Q0+1
        JSR cdr0
        LDA Q0
        STA EV
        LDA Q0+1
        STA EV+1
        JSR eval
        PLA
        STA T5
ap7:    LDA BSP
        CMP T5
        BEQ ap9
        JSR unbind1
        JMP ap7
ap9:    RTS
; unbind1: the newest binding undone
unbind1: LDA BSP
        SEC
        SBC #4
        STA BSP
        TAX
        LDA BSTK,X
        STA CW
        LDA BSTK+1,X
        STA CW+1
        LDY #SY_VAL
        LDA BSTK+2,X
        STA (CW),Y
        INY
        LDA BSTK+3,X
        STA (CW),Y
        RTS

; ---------------- the built-ins ----------------
; := (special): x := e sets x (x := x: unbound again), f(x, y) := e
; defines f -> RV the symbol
h_asn:  JSR cadr                ; the left side
        LDA Q0
        STA Q2
        LDA Q0+1
        STA Q2+1
        JSR issym
        BCC ha3
        JSR caddr               ; x := e
        LDA Q0
        CMP Q2
        BNE hz1
        LDA Q0+1
        CMP Q2+1
        BNE hz1
        LDA #0                  ; x := x: unbound
        STA RV
        STA RV+1
        BEQ hz2
hz1:    LDA Q0
        STA EV
        LDA Q0+1
        STA EV+1
        JSR eval
hz2:    JSR cadr
ha2:    LDY #SY_VAL
        LDA RV
        STA (Q0),Y
        INY
        LDA RV+1
        STA (Q0),Y
        LDA Q0
        STA RV
        LDA Q0+1
        STA RV+1
        RTS
ha3:    LDA Q2                  ; f(x, ...) := e
        AND #3
        BNE ha8
        LDA Q2+1
        BEQ ha8
        LDA Q2
        STA Q0
        LDA Q2+1
        STA Q0+1
        JSR car0
        JSR issym
        BCC ha8
        LDY #SY_HND+1
        LDA (Q0),Y
        BEQ ha4
        JMP e_bltin
ha4:    LDA Q0
        STA FNS
        LDA Q0+1
        STA FNS+1
        LDA Q2                  ; the parameters: symbols
        STA Q3
        LDA Q2+1
        STA Q3+1
ha5:    LDA Q3
        STA Q0
        LDA Q3+1
        STA Q0+1
        JSR cdr0
        LDA Q0
        STA Q3
        LDA Q0+1
        STA Q3+1
        BEQ ha6
        JSR car0
        JSR issym
        BCS ha5
ha8:    JMP e_syn0
ha6:    LDA Q2                  ; (params . body)
        STA Q0
        LDA Q2+1
        STA Q0+1
        JSR cdr0
        LDA Q0
        STA CA
        LDA Q0+1
        STA CA+1
        JSR caddr
        LDA Q0
        STA CD
        LDA Q0+1
        STA CD+1
        JSR cons
        LDY #SY_FN
        LDA RV
        STA (FNS),Y
        INY
        LDA RV+1
        STA (FNS),Y
        LDA FNS
        STA RV
        LDA FNS+1
        STA RV+1
        RTS
; cadr, caddr: of the frame's expression (the eval stack's top) -> Q0
cadr:   LDX #Q0
        JSR peekz
        JSR cdr0
        JMP car0
caddr:  LDX #Q0
        JSR peekz
        JSR cdr0
        JSR cdr0
        JMP car0
; time(e) (special): e evaluated -> the jiffies it took
h_time: LDA TIME+2
        STA TT0
        LDA TIME+1
        STA TT0+1
        JSR cadr
        LDA Q0
        STA EV
        LDA Q0+1
        STA EV+1
        JSR eval
        SEC
        LDA TIME+2
        SBC TT0
        STA T0
        LDA TIME+1
        SBC TT0+1
        STA T1
        CMP #$40
        BCC tm1
        LDA #$FF
        STA T0
        LDA #$3F
        STA T1
tm1:    LDA T0
fixrv:  SEC                     ; RV = T0/T1 * 2 + 1
        ROL
        STA RV
        LDA T1
        ROL
        STA RV+1
        RTS
; gc(): a collection -> the cells free
h_gc:   JSR gc
        LDA NFREE
        STA T0
        LDA NFREE+1
        STA T1
        LDA T0
        JMP fixrv
; + : the numbers added (last), the sums in it spliced, 0 left out
h_plus: LDA #FIX0
        LDX #<s_plus
        LDY #>s_plus
        JSR fold
        LDA V0                  ; the number last, when not 0
        CMP #FIX0
        BNE hp1
        LDA V0+1
        BEQ hp2
hp1:    JSR v0on3
hp2:    JSR v3rev
        LDA HC
        BNE hp3
        LDA #FIX0
        STA RV
        LDA #0
        STA RV+1
        RTS
hp3:    CMP #1
        BEQ carrv
        LDA #<s_plus
        LDX #>s_plus
        JMP headrv
carrv:  LDY #0                  ; RV = car RV
        LDA (RV),Y
        TAX
        INY
        LDA (RV),Y
        STA RV+1
        STX RV
        RTS
; v0on3: V0 onto the list V3 (HC counted); v3rev: RV = V3 reversed
v0on3:  LDA V0
        STA CA
        LDA V0+1
        STA CA+1
        JMP fd4
v3rev:  LDA V3
        STA RV
        LDA V3+1
        STA RV+1
        JMP nrev
; * : the numbers multiplied (first), the products in it spliced, 1 left
; out, 0 the whole
h_times: LDA #FIX1
        LDX #<s_times
        LDY #>s_times
        JSR fold
        JSR v3rev
        LDA V0+1
        BNE ht2
        LDA V0
        CMP #FIX0
        BNE ht1
        STA RV                  ; 0: the others dropped
        LDA #0
        STA RV+1
        RTS
ht1:    CMP #FIX1
        BNE ht2
        LDA HC                  ; 1
        BNE ht3
        LDA #FIX1
        STA RV
        LDA #0
        STA RV+1
        RTS
ht3:    CMP #1
        BEQ carrv
        BNE ht5
ht2:    LDA HC                  ; a number other than 1: first
        BNE ht2a
        LDA V0
        STA RV
        LDA V0+1
        STA RV+1
        RTS
ht2a:   LDA V0
        LDX V0+1
        JSR headrv
ht5:    LDA #<s_times
        LDX #>s_times
        JMP headrv
; fold: AL's terms: numbers into V0 (from A: FIX0 adds, FIX1 multiplies),
; the others on the list V3, newest first (HC of them, 255 at most
; counted); a term with the head X/Y spliced in
fold:   STA V0
        STA FOP
        LDA #0
        STA V0+1
        STA HC
        STA V3
        STA V3+1
        STX FHD
        STY FHD+1
        LDA AL
        STA V1
        LDA AL+1
        STA V1+1
fo1:    LDA V1+1
        BEQ fo9
        JSR nextv1              ; V2 the term
        LDA V2                  ; a sum in a sum, a product in a product
        AND #3
        BNE fo3
        LDA V2+1
        BEQ fo3
        LDY #0
        LDA (V2),Y
        CMP FHD
        BNE fo3
        INY
        LDA (V2),Y
        CMP FHD+1
        BNE fo3
        LDA V1                  ; its terms instead
        PHA
        LDA V1+1
        PHA
        LDY #2
        LDA (V2),Y
        STA V1
        INY
        LDA (V2),Y
        STA V1+1
fo2:    LDA V1+1
        BEQ fo2b
        JSR nextv1
        JSR fold1
        JMP fo2
fo2b:   PLA
        STA V1+1
        PLA
        STA V1
        JMP fo1
fo3:    JSR fold1
        JMP fo1
fo9:    RTS
nextv1: LDY #0
        LDA (V1),Y
        STA V2
        INY
        LDA (V1),Y
        STA V2+1
        INY
        LDA (V1),Y
        TAX
        INY
        LDA (V1),Y
        STA V1+1
        STX V1
        RTS
fold1:  LDA V2
        STA Q0
        LDA V2+1
        STA Q0+1
        JSR nkind
        BCC fd3
        LDA V0
        STA NA
        LDA V0+1
        STA NA+1
        LDA V2
        STA NB
        LDA V2+1
        STA NB+1
        LDA FOP
        CMP #FIX0
        BNE fd1
        JSR nadd
        JMP fd2
fd1:    JSR nmul
fd2:    LDA RV
        STA V0
        LDA RV+1
        STA V0+1
        RTS
fd3:    LDA V2
        STA CA
        LDA V2+1
        STA CA+1
fd4:    LDA V3
        STA CD
        LDA V3+1
        STA CD+1
        JSR cons
        LDA RV
        STA V3
        LDA RV+1
        STA V3+1
        LDA HC
        CMP #255
        BCS fd9
        INC HC
fd9:    RTS
; ^ : a number to a small integer power; else as it is
h_pow:  LDA AL
        STA Q0
        LDA AL+1
        STA Q0+1
        JSR car0
        LDA Q0
        STA NA
        LDA Q0+1
        STA NA+1
        JSR nkind
        BCC hw8
        LDA AL
        STA Q0
        LDA AL+1
        STA Q0+1
        JSR cdr0
        LDY #2
        LDA (Q0),Y
        INY
        ORA (Q0),Y
        BNE hw8
        JSR car0
        LDA Q0
        LSR
        BCC hw8
        LDA Q0
        STA NB
        LDA Q0+1
        STA NB+1
        JMP npow
hw8:    LDA #<s_pow
        LDX #>s_pow
        JMP unev
; ! : n! of a small integer not negative; else as it is
h_fact: LDA AL
        STA Q0
        LDA AL+1
        STA Q0+1
        LDY #2
        LDA (Q0),Y
        INY
        ORA (Q0),Y
        BNE hf8
        JSR car0
        LDA Q0
        LSR
        BCC hf8
        LDA Q0+1
        BMI hf8
        LDA Q0
        STA NA
        LDA Q0+1
        STA NA+1
        JMP nfact
hf8:    LDA #<s_fact
        LDX #>s_fact
        JMP unev

; ---------------- the printer (1D: as it would be typed) ----------------
; pv: PX through outch, in parentheses when its level is below PL.
; Levels: = 0, sums 1, products, negative numbers, fractions 2, powers 7,
; n! 8, the rest 9. Nothing allocated (numbers through the registers).
pv:     TSX
        CPX #STKMIN
        BCS pv0
        JMP e_oom
pv0:    JSR poll
        JSR level
        CMP PL
        BCS pvn
        LDA #'('
        JSR outch
        JSR pvn
        LDA #')'
        JMP outch
pvn:    LDA #0
        STA NEGF
        LDA PX
        STA Q0
        LDA PX+1
        STA Q0+1
        JSR nkind
        BCC pv1
        JMP pnumv
pv1:    JSR issym
        BCC pv2
        JMP pname
pv2:    LDA Q0+1
        BNE pv3
        LDA #'['                ; nil
        JSR outch
        LDA #']'
        JMP outch
pv3:    JSR car0
        LDA Q0
        LDX Q0+1
        CPX #>s_plus
        BNE pv4
        CMP #<s_plus
        BNE pv4
        JMP psumv
pv4:    CPX #>s_times
        BNE pv5
        CMP #<s_times
        BNE pv5
        JMP pprod
pv5:    CPX #>s_pow
        BNE pv6
        CMP #<s_pow
        BNE pv6
        JMP ppow
pv6:    CPX #>s_fact
        BNE pv7
        CMP #<s_fact
        BNE pv7
        JMP pfactv
pv7:    CPX #>s_eq
        BNE pv8
        CMP #<s_eq
        BNE pv8
        JMP peqv
pv8:    CPX #>s_list
        BNE pv9
        CMP #<s_list
        BNE pv9
        LDA #'['
        JSR outch
        JSR pxargs
        LDA #']'
        JMP outch
pv9:    JSR issym               ; f(args)
        BCC pv10
        JSR pname
        JMP pv11
pv10:   LDA Q0                  ; (a head not a name)
        STA PX
        LDA Q0+1
        STA PX+1
        LDX #PX
        JSR pushz
        LDA #9
        STA PL
        JSR pv
        LDX #PX
        JSR popz
pv11:   LDA #'('
        JSR outch
        JSR pxargs
        LDA #')'
        JMP outch
; pxargs: PX's arguments, split by commas; plargs: those of the list PLST
pxargs: LDA PX
        STA Q0
        LDA PX+1
        STA Q0+1
        JSR cdr0
        LDA Q0
        STA PLST
        LDA Q0+1
        STA PLST+1
plargs: LDA #1
        PHA
pg1:    LDA PLST+1
        BEQ pg9
        PLA
        BNE pg2
        LDA #','
        JSR outch
pg2:    LDA #0
        PHA
        JSR plnext
        LDA #0
        STA PL
        JSR pvsave
        JMP pg1
pg9:    PLA
        RTS
; plnext: PX the next of PLST
plnext: LDY #0
        LDA (PLST),Y
        STA PX
        INY
        LDA (PLST),Y
        STA PX+1
        INY
        LDA (PLST),Y
        TAX
        INY
        LDA (PLST),Y
        STA PLST+1
        STX PLST
        RTS
; pvsave: pv with PLST kept
pvsave: LDX #PLST
        JSR pushz
        JSR pv
        LDX #PLST
        JMP popz
; level: PX's -> A
level:  LDA PX
        STA Q0
        LDA PX+1
        STA Q0+1
        JSR nkind
        BCC lv2
        TAX
        BEQ lv1
        CMP #K_BIG
        BEQ lv9
lv2a:   LDA #2
        RTS
lv1:    LDA PX+1
        BMI lv2a
lv9:    LDA #9
        RTS
lv2:    LDA Q0+1
        BEQ lv9
        LDA Q0
        AND #3
        BNE lv9
        JSR car0
        LDA Q0
        LDX Q0+1
        CPX #>s_plus
        BNE lv3
        CMP #<s_plus
        BNE lv3
        LDA #1
        RTS
lv3:    CPX #>s_times
        BNE lv4
        CMP #<s_times
        BEQ lv2a
lv4:    CPX #>s_pow
        BNE lv5
        CMP #<s_pow
        BNE lv5
        LDA PX
        STA Q0
        LDA PX+1
        STA Q0+1
        JSR isden
        BCS lv2a
        LDA #7
        RTS
lv5:    CPX #>s_fact
        BNE lv6
        CMP #<s_fact
        BNE lv6
        LDA #8
        RTS
lv6:    CPX #>s_eq
        BNE lv9
        CMP #<s_eq
        BNE lv9
        LDA #0
        RTS
; isden: Q0 a power with a negative small integer exponent? C set, the
; exponent's size in T0/T1 (Q0 kept)
isden:  LDA Q0
        AND #3
        BNE idn8
        LDA Q0+1
        BEQ idn8
        LDY #0
        LDA (Q0),Y
        CMP #<s_pow
        BNE idn8
        INY
        LDA (Q0),Y
        CMP #>s_pow
        BNE idn8
        LDA Q0
        PHA
        LDA Q0+1
        PHA
        JSR cdr0
        JSR cdr0
        JSR car0
        LDA Q0
        LSR
        BCC idn7
        LDA Q0+1
        BPL idn7
        CMP #$80                ; -k: (2 - Q0) / 2
        ROR
        STA T1
        LDA Q0
        ROR
        STA T0
        SEC
        LDA #0
        SBC T0
        STA T0
        LDA #0
        SBC T1
        STA T1
        PLA
        STA Q0+1
        PLA
        STA Q0
        SEC
        RTS
idn7:   PLA
        STA Q0+1
        PLA
        STA Q0
idn8:   CLC
        RTS
; pname: the symbol Q0's name
pname:  LDY #SY_LEN
        LDA (Q0),Y
        AND #$3F
        STA T4
        LDA Q0
        CLC
        ADC #SY_NAME
        STA Q1
        LDA Q0+1
        ADC #0
        STA Q1+1
        LDY #0
pn1:    CPY T4
        BEQ pn9
        LDA (Q1),Y
        STY T5
        JSR outch
        LDY T5
        INY
        BNE pn1
pn9:    RTS
; pnumv: the number PX (NEGF: negated): an integer, or num/den
pnumv:  LDA PX
        STA Q0
        LDA PX+1
        STA Q0+1
        JSR nkind
        CMP #K_FRAC
        BEQ pnf
        LDA #0
        JSR rload
        JMP pint0
pnf:    LDY #2
        LDA (Q1),Y
        STA LRP
        INY
        LDA (Q1),Y
        STA LRP+1
        LDA LRP
        STA Q0
        LDA LRP+1
        STA Q0+1
        JSR car0
        LDA #0
        JSR rload
        JSR pint0
        LDA #'/'
        JSR outch
        LDA LRP
        STA Q0
        LDA LRP+1
        STA Q0+1
        JSR cdr0
        LDA #0
        STA NEGF
        JSR rload
; pint0: register 0, its sign flipped by NEGF
pint0:  LDA NEGF
        BEQ pi1
        LDA RS+0
        EOR #$80
        STA RS+0
pi1:    LDA RL+0
        BEQ pmag0
        LDA RS+0
        BPL pmag0
        LDA #'-'
        JSR outch
; pmag0: register 0's size in decimal (register 1 used)
pmag0:  LDA #0
        STA RA
        LDA #1
        STA RD
        JSR rcopy
        LDA #<DIGB
        STA DGP
        LDA #>DIGB
        STA DGP+1
        LDA RL+1
        BNE pm1
        LDA #'0'
        JMP outch
pm1:    LDA #1                  ; two digits at a time, the lowest first
        STA RD
        JSR div100
        LDY #0
        STA (DGP),Y
        INC DGP
        BNE pm2
        INC DGP+1
pm2:    JSR poll
        LDA RL+1
        BNE pm1
        JSR dgdec
        LDY #0
        LDA (DGP),Y
        CMP #10
        BCS pm3
        ORA #'0'
        JSR outch
        JMP pm4
pm3:    JSR p2dig
pm4:    LDA DGP
        CMP #<DIGB
        BNE pm5
        LDA DGP+1
        CMP #>DIGB
        BEQ pm9
pm5:    JSR dgdec
        LDY #0
        LDA (DGP),Y
        JSR p2dig
        JMP pm4
pm9:    RTS
dgdec:  LDA DGP
        BNE dd1
        DEC DGP+1
dd1:    DEC DGP
        RTS
p2dig:  LDX #'0'
p2a:    CMP #10
        BCC p2b
        SBC #10
        INX
        BNE p2a
p2b:    PHA
        TXA
        JSR outch
        PLA
        ORA #'0'
        JMP outch
; isneg: PX printed with a minus first? (a negative number, a product with
; a negative number first) C set
isneg:  LDA PX
        STA Q0
        LDA PX+1
        STA Q0+1
        JSR nkind
        BCS sgnq
        LDA Q0+1                ; a product?
        BEQ ng8
        LDA Q0
        AND #3
        BNE ng8
        LDY #0
        LDA (Q0),Y
        CMP #<s_times
        BNE ng8
        INY
        LDA (Q0),Y
        CMP #>s_times
        BNE ng8
        JSR cdr0
        JSR car0
        JSR nkind
        BCS sgnq
ng8:    CLC
        RTS
; sgnq: the number Q0 (its kind A, Q1 its cell) negative? C set
sgnq:   TAX
        BNE sgq1
        LDA Q0+1
        ASL
        RTS
sgq1:    CMP #K_BIGN
        BEQ sgq8
        CMP #K_FRAC
        BNE ng8
        LDY #2                  ; a fraction: its numerator's
        LDA (Q1),Y
        STA Q0
        INY
        LDA (Q1),Y
        STA Q0+1
        JSR car0
        JSR nkind
        JMP sgnq
sgq8:    SEC
        RTS
; psumv: a + b - c ...
psumv:  LDA PX
        STA Q0
        LDA PX+1
        STA Q0+1
        JSR cdr0
        LDA Q0
        STA PLST
        LDA Q0+1
        STA PLST+1
        LDA #1
        PHA
su2:    LDA PLST+1
        BNE su2a
        PLA
        RTS
su2a:
        JSR plnext
        JSR isneg
        BCC su4
        LDA #'-'
        JSR outch
        LDA #1
        STA NEGF
        LDX #PLST
        JSR pushz
        JSR pabs
        LDX #PLST
        JSR popz
        JMP su5
su4:    PLA
        PHA
        BNE su3
        LDA #'+'
        JSR outch
su3:    LDA #2
        STA PL
        JSR pvsave
su5:    PLA
        LDA #0
        PHA
        JMP su2
; pabs: PX without its minus (NEGF 1): a number or a product
pabs:   LDA PX
        STA Q0
        LDA PX+1
        STA Q0+1
        JSR nkind
        BCC pprodn
        JMP pnumv
; pprod: a product: [-] the numerator's factors * ... [/ den ...]
pprod:  LDA #0
        STA NEGF
pprodn: LDA PX
        STA Q0
        LDA PX+1
        STA Q0+1
        JSR cdr0
        LDA Q0
        STA PLST
        LDA Q0+1
        STA PLST+1
        JSR car0
        LDA #FIX1               ; the coefficient: the number first, or 1
        STA PCO
        LDA #0
        STA PCO+1
        JSR nkind
        BCC pr10
        LDA Q0
        STA PCO
        LDA Q0+1
        STA PCO+1
        LDY #2
        LDA (PLST),Y
        TAX
        INY
        LDA (PLST),Y
        STA PLST+1
        STX PLST
pr10:   LDX #PCO
        JSR pushz
        LDX #PLST
        JSR pushz
        LDA PCO                 ; the sign
        STA Q0
        LDA PCO+1
        STA Q0+1
        JSR nkind
        JSR sgnq
        LDA #0
        ROL
        EOR NEGF
        BEQ pr11
        LDA #'-'
        JSR outch
pr11:   LDA PCO                 ; the coefficient's numerator, unless 1
        STA Q0
        LDA PCO+1
        STA Q0+1
        JSR nkind
        CMP #K_FRAC
        BNE pr12
        LDY #2
        LDA (Q1),Y
        STA Q2
        INY
        LDA (Q1),Y
        STA Q0+1
        LDA Q2
        STA Q0
        JSR car0
pr12:   LDA #0
        JSR rload
        LDA #0
        STA RS+0
        PHA                     ; (the factors printed)
        LDA #0
        JSR isone
        BEQ pr13
        JSR pmag0
        PLA
        LDA #1
        PHA
pr13:   LDX #PLST               ; the numerator's factors
        JSR peekz
pr14:   LDA PLST+1
        BEQ pr17
        JSR plnext
        LDA PX
        STA Q0
        LDA PX+1
        STA Q0+1
        JSR isden
        BCS pr14
        PLA
        BEQ pr15
        PHA
        LDA #'*'
        JSR outch
        PLA
pr15:   LDA #1
        PHA
        LDA #3
        STA PL
        JSR pvsave
        JMP pr14
pr17:   PLA
        BNE pr18
        LDA #'1'
        JSR outch
pr18:   LDX #PLST               ; the coefficient's denominator
        JSR popz
        LDX #PCO
        JSR popz
        LDX #PLST
        JSR pushz
        LDA PCO
        STA Q0
        LDA PCO+1
        STA Q0+1
        JSR nkind
        CMP #K_FRAC
        BNE pr19
        LDA #'/'
        JSR outch
        LDY #2
        LDA (Q1),Y
        STA Q2
        INY
        LDA (Q1),Y
        STA Q0+1
        LDA Q2
        STA Q0
        JSR cdr0
        LDA #0
        JSR rload
        JSR pmag0
pr19:   LDX #PLST               ; the denominator's factors
        JSR popz
pr20:   LDA PLST+1
        BEQ pr29
        JSR plnext
        LDA PX
        STA Q0
        LDA PX+1
        STA Q0+1
        JSR isden
        BCC pr20
        LDX #PLST
        JSR pushz
        JSR pdenf
        LDX #PLST
        JSR popz
        JMP pr20
pr29:   RTS
; pdenf: the power PX (a negative exponent -k: T0/T1 k) as / base[^k]
pdenf:  LDA #'/'
        JSR outch
pdenb:  LDA T1
        PHA
        LDA T0
        PHA
        LDA PX
        STA Q0
        LDA PX+1
        STA Q0+1
        JSR cdr0
        JSR car0
        LDA Q0
        STA PX
        LDA Q0+1
        STA PX+1
        LDA #3
        STA T2
        PLA
        STA T0
        PLA
        STA T1
        CMP #0
        BNE pdf1
        LDA T0
        CMP #1
        BEQ pdf2
pdf1:   LDA #8
        STA T2
pdf2:   LDA T1
        PHA
        LDA T0
        PHA
        LDA T2
        STA PL
        JSR pv
        PLA
        STA T0
        PLA
        STA T1
        BNE pdf3
        LDA T0
        CMP #1
        BEQ pdf9
pdf3:   LDA #'^'
        JSR outch
        JMP pdec16
pdf9:   RTS
; ppow: b^e (a negative small integer e: 1/b^k)
ppow:   LDA PX
        STA Q0
        LDA PX+1
        STA Q0+1
        JSR isden
        BCC pw1
        LDA #'1'
        JSR outch
        JMP pdenf
pw1:    JSR cdr0
        LDA Q0
        STA PLST
        LDA Q0+1
        STA PLST+1
        JSR plnext
        LDA #8
        STA PL
        JSR pvsave
        LDA #'^'
        JSR outch
        JSR plnext
        LDA #7
        STA PL
        JMP pv
; pfactv: n!
pfactv: JSR pxargs1
        LDA #8
        STA PL
        JSR pv
        LDA #'!'
        JMP outch
pxargs1: LDA PX
        STA Q0
        LDA PX+1
        STA Q0+1
        JSR cdr0
        LDA Q0
        STA PLST
        LDA Q0+1
        STA PLST+1
        JMP plnext
; peqv: a = b
peqv:   JSR pxargs1
        LDA #1
        STA PL
        JSR pvsave
        LDA #'='
        JSR outch
        JSR plnext
        LDA #1
        STA PL
        JMP pv

; ---------------- the built-in symbols, the F keys, the variables ----------------
;@SYM s_plus + h_plus
;@SYM s_times * h_times
;@SYM s_pow ^ h_pow
;@SYM s_fact ! h_fact
;@SYM s_eq = 0
;@SYM s_asn := h_asn S
;@SYM s_list list 0
;@SYM s_gc gc h_gc
;@SYM s_time time h_time S
;@SYMEND

fkeys:  .word fk0,fk0,fk0,fk0,fk0,fk0,fk7,fk0
fk0:    .byte 0
fk7:    .byte p"help",13,0
shname: .byte "ALJABR.R64"
shname_end:
SHNLEN = shname_end-shname
;@TABLES

; variables (not in the file)
        .bss
RL:     .res 8                ; the registers' lengths
RS:     .res 8                ;  and signs ($80 negative)
GLIVE:  .res 2                ; the GC: the cells marked
NFREE:  .res 2                ;  how many
HP:     .res 2                ; the byte heap's top (HEAP0 up)
SYMB:   .res 2                ; the symbols' bottom (HEAPTOP down)
SYMHEAD: .res 2               ; the newest symbol
HCNT:   .res 1                ; the results kept (HISTV)
OUTV:   .res 2                ; outch's routine
OCH:    .res 1
GLX:    .res 1
JMPV:   .res 2
TT0:    .res 2                ; time()'s start
FOP:    .res 1                ; fold's
FHD:    .res 2
DA:     .res 1                ; udivmod's registers
DB:     .res 1
DQ:     .res 1
DR:     .res 1
DLEN:   .res 1
DMSK:   .res 1
LRN:    .res 1                ; ldrat's
LRD:    .res 1
LRP:    .res 2
MRN:    .res 1                ; mkrat's
MRD:    .res 1
NG:     .res 1                ; normal's gcd
FN:     .res 2                ; nfact's n and i
FI:     .res 2
