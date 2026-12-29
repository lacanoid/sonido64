; ===================================================================
; RUN64 ALJABR64 - steps 1 to 3, the core (docs/ALJABR64.md): 16-bit values,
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
FP     = $8D          ; (step 2) a frame on the eval stack (2)
CMA    = PLST         ; gcmp, equal: the two values (the printer's, not
CMB    = PCO          ;  used while they run)
V4     = TOKV         ; (a root: one more for the built-ins)
DVS    = LA           ; divs: the divisor (2: LA, LB)
DVR    = T1           ;  the rest (2)
FLA    = GCC          ; filt's (2 each; the GC's: nothing is allocated then)
FLW    = GCP
MMA    = GCX
MMB    = BPT
MMC    = GT
FLP    = GN
FLQ    = GS
STACK  = $0100        ; the 6502's stack

K_SYM  = 1
K_BIG  = 2
K_BIGN = 3
K_FRAC = 4
SY_VAL = 0            ; a symbol's fields at its value
SY_FN  = 2
SY_NEXT = 4
SY_HND = 6
SY_RUL = 8            ;  (step 2) its rules, newest first (a set's too)
SY_LEN = 10           ;  the length, bit 7: a special form (arguments not
SY_NAME = 11          ;  evaluated), bit 6: canonical (run in patterns too)
T_END  = 0
T_NUM  = 1
T_NAME = 2
T_ASN  = 3
T_HIST = 4
T_ARROW = 5           ; ->
T_COLON = 6           ; : (rule trig: ...)
FIX0   = 1            ; the small integers 0, 1, -1
FIX1   = 3
FIXM1  = FIX1-4
STKMIN = $5C          ; the 6502's stack: deeper than this, ?OUT OF MEMORY
                      ;  (KEEP is at $0110-$013E: room above it for what
                      ;  runs before the next look and the KERNAL's IRQ)
ESTKEND = ESTK+$200
SQLO   = SQT            ; (page-aligned)
SQHI   = SQT+$300
DIGB   = DPG+$200       ; pmag0's digits: registers 2 and 3 (nothing in them then)
SH_ID  = 'J'          ; the shell's letter (KEEP's k_id; docs/SHELL.md)

; BASIC's ROM out (the RAM under it ours; nothing here calls BASIC)
basout: LDA R6510
        AND #$FE
        STA R6510
        RTS

; ---------------- the session ----------------
; SYS again (still in memory): the definitions kept
warm:   JSR sys_init
        JSR basout
        JSR nmset
        JMP wsgo
nmset:  LDA #<nmbrk             ; RUN/STOP + RESTORE: a line running: back
        STA NMIGO               ;  to > at the next safe place; at the
        LDA #>nmbrk             ;  prompt the worksheet; on it, Bench
        STA NMIGO+1
        LDA #<nmquit
        STA NMIQUIT
        LDA #>nmquit
        STA NMIQUIT+1
        LDA #0
        STA ATPR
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
; at the prompt (or STOP there just took us to the worksheet, no key since:
; ATPR), the worksheet; on the worksheet, the end, as in every program
nmquit: LDA ATPR
        BNE nmq1
        LDX qu_sp
        TXS
        LDA DIRTY               ; (0.05) not saved: asked first, as Q does
        BEQ nmq0
        JMP cb1
nmq0:   JMP shquit
nmq1:   JMP wsgo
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
        LDA #1
        STA ATPR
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
        .word c_bye
        .byte p"exit",0
        .word c_bye
        .byte p"quit",0
        .word c_bye
        .byte p"help",0
        .word c_help
        .byte p"sheet",0        ; (F3) the worksheet
        .word wsgo
        .byte p"list",0         ; its lines, as SAVE writes them
        .word c_list
        .byte 0
c_help: JSR rt_prs
        .byte p" 1/3+1/6  x := 5  f(x) := x^2  %  #2",13
        .byte p" expand factor simplify(e) diff(e,x)",13
        .byte p" subst(e,x,v) solve(e,x)",13
        .byte p" integrate(e,x) or (e,x,a,b)",13
        .byte p" taylor(e,x,a,n): degree n at a",13
        .byte p" quo(a,b) rem(a,b) gcd(a,b) cancel(e)",13
        .byte p" rule f(?a) -> ?a^2 if integer(?a)",13
        .byte p" rule s: ...  use s  use ",$22,p"file",$22,13
        .byte p" trace on  steps(n)  gc()  time(e)",13
        .byte p" list  bye  F3 or STOP: the worksheet",13,0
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
; edscrl: a key at the prompt (edwait's hook: C set, to be typed): F3 (fk3)
; and RUN/STOP, whatever is on the line: the worksheet
edscrl: CMP #4
        BEQ edsh
        SEC
        RTS
edsh:   LDA #0
        STA NDX
        JMP wsgo

; ---------------- evbuf: a line evaluated (the prompt's, a worksheet's) ----
; the text at RDP (0 at its end) read, evaluated, kept in the history and
; printed through outch (OUTV): C clear, RV the value (A 0; A 1: an
; assignment, a definition or a statement (rule, use, trace), nothing
; printed or kept); C set: an error, its message printed. Either way back
; to the caller, the definitions and the history kept. (Step 2: it may
; nest, a USE's lines inside a line: the outer one's error state kept;
; each line its own steps and done marks.)
evbuf:  LDA ERRSP
        PHA
        LDA ERRESP
        PHA
        LDA ERRESP+1
        PHA
        LDA BFL
        PHA
        LDA NACT0
        PHA
        JSR evb2
        TAX
        PLA
        STA NACT0
        PLA
        STA BFL
        PLA
        STA ERRESP+1
        PLA
        STA ERRESP
        PLA
        STA ERRSP
        TXA
        RTS
evb2:   LDA NACT
        STA NACT0
        LDA #0
        STA STEPS
        STA STEPS+1
        JSR dclear
        TSX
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
        LDA RV
        STA EV
        LDA RV+1
        STA EV+1
        LDA RDK                 ; (0 an expression, 1 a statement, 2 USE)
        PHA
        JSR eval
        PLA
        CMP #2
        BEQ eb8
        PHA
        JSR histadd
        PLA
        BNE eb8
        JSR prres
        LDA #0
        CLC
        RTS
eb8:    LDA #1
eb9:    CLC
        RTS
; prres: RV printed through outch, then RETURN
prres:  BIT WSM                 ; (on the worksheet: it draws it)
        BMI eb9
        LDX #PX
        JSR putrv
        LDA #0
        STA PL
        JSR pv
        LDA #13
        JMP outch
; histadd: RV and the line that made it kept in the history (HISTV: HCNT
; entries, 128 at most: then an error, at the prompt just not kept; RNUM results numbered): RDK 0 a result: the next
; number, or HASG's (#n := ...: in place of it, or the numbers up to it
; skipped: removed ones, 0); 1 a statement (no number). An entry: the pair
; (value . text), a statement's value 0, the text's bytes a K_BIG's
; digits. RV kept
histadd: LDA WSM
        BMI hd0
        LDA HCNT                ; (full, WSM clear: not kept)
        BPL hd0
        RTS
hd0:    LDX #RV
        JSR pushz
        JSR mktext
        JSR rvcd
        LDX #CA
        JSR popz
        LDX #V0
        JSR putca
        LDA RDK
        BEQ hd1
        LDA #0
        STA CA
        STA CA+1
hd1:    JSR cons
        LDA RDK
        BNE hd6
        LDA HASG
        BEQ hd5
        CMP RNUM
        BEQ hd2
        BCS hd3
hd2:    JSR findnum             ; in place of the one there
        JMP hd7
hd3:    LDX RNUM                ; the numbers before it: none
        INX
        CPX HASG
        BEQ hd5
        JSR hslot
        INC RNUM
        ASL
        TAY
        LDA #0
        STA HISTV+1,Y
        BEQ hd3
hd5:    JSR hslot
        INC RNUM
        BNE hd7
hd6:    JSR hslot
hd7:    STX SEL                 ; (the worksheet's: highlighted)
        TXA
        ASL
        TAY
        LDA RV
        STA HISTV,Y
        LDA RV+1
        STA HISTV+1,Y
        LDA WSM
        ORA DIRTY
        ORA #1
        STA DIRTY
        LDA V0
        STA RV
        LDA V0+1
        STA RV+1
hd9:    RTS
putca:  LDA CA
        STA 0,X
        LDA CA+1
        STA 1,X
        RTS
; hslot: one more entry: X and A it
hslot:  LDX HCNT
        CPX #128
        BEQ e_full
        INC HCNT
        TXA
        RTS
e_full: LDA #<m_full
        LDX #>m_full
        JMP error
; mktext: the line at RDP from MLP on, up to its end or a ;, as text (an
; atom) -> RV; % and #n (a USE's: from its first one) as #n, the number
; in the list; at most 88 characters, at least 3 (spaces: rbox)
mktext: LDA OUTV
        PHA
        LDA OUTV+1
        PHA
        JSR totxt
        JSR txall
        LDY MLP
mt1:    LDA (RDP),Y
        BEQ mt8
        CMP #$3B
        BEQ mt8
        CMP #'%'
        BEQ mt2
        CMP #'#'
        BEQ mt2
        JSR outch
        INY
        BNE mt1
mt2:    STY LP
        JSR gettok
        LDA TOKV+1
        LSR
        LDA TOKV
        ROR
        STA T0
        BNE mt4
        JSR lastn               ; (%: the last one's)
        JSR pnumh
        JMP mt5
mt4:    LDA #0
        STA T1
        JSR pdec16h
mt5:    LDY LP
        JMP mt1
mt8:    PLA
        TAX
        PLA
        JSR outto
        LDY ARG
        LDA ARG+1
        CMP #>TXT
        BNE mtlong
        CPY #89
        BCS mtlong
        CPY #0
        BEQ mt9a
mt9:    LDA TXT-1,Y
        CMP #32
        BNE mt9a
        DEY
        BNE mt9
mt9a:   LDA #32
mt9b:   CPY #3
        BCS mt9c
        STA TXT,Y
        INY
        BNE mt9b
mt9c:   STY RL+4
        LDA #0
        STA RS+4
        LDA #4
        JMP rbox
mtlong: LDA #<t_long-1
        LDX #>t_long-1
        JMP error
pnumh:  LDA #'#'
        JSR outch
        JMP pnum
pdec16h: LDA #'#'
        JSR outch
        JMP pdec16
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
e_set:  LDA #<m_set
        LDX #>m_set
        BNE error
e_quiet: LDA #0
        STA ECOL
        TAX
        BEQ error
e_brk:  LDA #<m_brk
        LDX #>m_brk
error:  STA ERRM
        STX ERRM+1
        LDX ERRSP
        TXS
        LDA #0
        STA PCF
        STA TRP
        LDA NACT0               ; (rewrite's sets off)
        STA NACT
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
er3:    LDA ERRM+1
        BEQ er9                 ; (quiet: a USE's line said it)
        JSR txclr               ; (the worksheet: the message alone)
        LDA ERRM
        LDX ERRM+1
        JSR outstr
        LDA ERRN+1              ; IN NAME
        BEQ er3a
        LDA #<m_in
        LDX #>m_in
        JSR outstr
        LDA ERRN
        STA Q0
        LDA ERRN+1
        STA Q0+1
        LDA #0
        STA ERRN+1
        JSR pnameu
er3a:   LDA ECOL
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
er9:    SEC
        RTS
; poll: RUN/STOP + RESTORE seen: BREAK
poll:   LDA BRKP
        BEQ bx21
        JMP e_brk
bx21:
        RTS
m_syn:  .byte p"?SYNTAX ERROR",0
m_oom:  .byte p"?OUT OF MEMORY",0
m_div:  .byte p"?DIVISION BY ZERO",0
m_big:  .byte p"?NUMBER TOO BIG",0
m_nores: .byte p"?NO SUCH RESULT",0
m_bltin: .byte p"?BUILT-IN FUNCTION",0
m_brk:  .byte p"BREAK",0
m_in:   .byte p" IN ",0
m_steps: .byte p"?TOO MANY STEPS",0
m_set:  .byte p"?RULE NEEDS A SET",0
m_nosol: .byte p"?NO REAL SOLUTION",0
m_full: .byte p"?LIST FULL",0
m_line: .byte p"IN LINE ",0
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

;@HOT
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
;@COLD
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
        LDX #RV
        JSR getcd
        DEC HCX
        BNE ml1
ml9:    LDA CD
        STA RV
        LDA CD+1
        STA RV+1
        RTS
;@HOT
; mk2: (Q2 V0 V1) -> RV; mk1: (Q2 V0)
mk1:    LDA #0
        STA CD
        STA CD+1
        BEQ mk2b
mk2:    LDX #V1
        JSR getca
        LDA #0
        STA CD
        STA CD+1
        JSR cons
        JSR rvcd
mk2b:   LDX #V0
        JSR getca
        JSR cons
        JSR rvcd
        LDX #Q2
        JSR getca
        JMP cons
rvcd:   LDX #RV
        JSR getcd
        RTS
; car0, cdr0: Q0 its car, its cdr (nil's: nil)
; word moves through zero page X (X used; A and the flags as the moves
; leave them): getq Q0 = X, putq X = Q0, getca, getcd, putrv X = RV;
; carx, cdrx: Q0 = car, cdr of X
carx:   JSR getq
        JMP car0
cdrx:   JSR getq
        JMP cdr0
getq:   LDA 0,X
        STA Q0
        LDA 1,X
        STA Q0+1
        RTS
getca:  LDA 0,X
        STA CA
        LDA 1,X
        STA CA+1
        RTS
getcd:  LDA 0,X
        STA CD
        LDA 1,X
        STA CD+1
        RTS
putq:   LDA Q0
        STA 0,X
        LDA Q0+1
        STA 1,X
        RTS
putrv:  LDA RV
        STA 0,X
        LDA RV+1
        STA 1,X
        RTS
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

;@COLD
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
        JSR gn2
        JSR gn2
        JSR gn2
        JSR markgn              ; (SY_RUL)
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
;@HOT
; inheap: A an address's high byte: C set in the cells
inheap: CMP #>CELL0
        BCC ih9
        CMP #>CELLEND
        BCS ih8
        SEC
        RTS
ih8:    CLC
ih9:    RTS
; bitpos: the cell at GT: BPT its mark byte, BMK the bit (each cell page's
; first mark byte in BPLO, BPHI: gcgen)
bitpos: LDA GT
        LSR
        LSR
        TAY                     ; (the cell in its page)
        AND #7
        TAX
        LDA bits,X
        STA BMK
        TYA
        LSR
        LSR
        LSR
        LDX GT+1
        ORA BPLO-CELLPG,X
        STA BPT
        LDA BPHI-CELLPG,X
        STA BPT+1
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
;@COLD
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
; gcdone: the done bits of the cells not marked cleared (a new cell's are
; clear then), the allocator from the first cell; NFREE the cells not marked
gcdone: LDA #<MARKB
        STA GCX
        LDA #>MARKB
        STA GCX+1
        LDA #<DONEB
        STA GCC
        LDA #>DONEB
        STA GCC+1
        LDY #0
        LDX #>NB8
gd0:    CPX #0
        BNE gd1
        CPY #<NB8
        BEQ gd9
gd1:    LDA (GCC),Y
        AND (GCX),Y
        STA (GCC),Y
        INY
        BNE gd0
        INC GCC+1
        INC GCX+1
        DEX
        BPL gd0
gd9:    LDA #<MARKB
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
in5:    LDX #TOKV
        JSR putq
        RTS
innew:  LDA T4                  ; 13 bytes and the name, in fours
        CLC
        ADC #16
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
        LDY #11
in6:    STA (Q2),Y              ; value, function, handler, rules: none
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
;@HOT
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

;@COLD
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
;@HOT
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
;@COLD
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
; sqset: SQ1-SQ4 for the factor A (a*b = sq[a+b+255] - sq[255-a+b]: gensq)
sqset:  STA T0
        CLC
        ADC #255
        STA SQ1
        STA SQ3
        LDA #0
        ROL
        TAX
        ADC #>SQLO              ; (C clear)
        STA SQ1+1
        TXA
        ADC #>SQHI
        STA SQ3+1
        LDA #255
        SEC
        SBC T0
        STA SQ2
        STA SQ4
        LDA #>SQLO
        STA SQ2+1
        LDA #>SQHI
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
;@HOT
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
;@COLD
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
ld2:    LDX #NA
        JSR getq
        LDA #0
        LDX #1
        JSR ldrat
        LDX #NB
        JSR getq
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
ninv:   LDX #NA
        JSR getq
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
ne1:    LDX #NA
        JSR getq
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
        LDX #NA
        JSR putrv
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
        LDX #V3
        JSR putrv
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
        LDX #V2
        JSR putrv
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

; ---------------- the reader: a line of infix to an expression ----------------
; rdline: the line at RDP -> RV (nil: nothing on it)
rdline: LDA #0
        STA LP
        STA ECOL
        STA RDK
        STA HASG
rl1a:   JSR gettok
        LDA TOKC                ; (its text from here: mktext)
        STA MLP
        LDA TOKT
        BNE rlh
        STA RV
        STA RV+1
        RTS
rlh:    CMP #T_HIST             ; #n := ...: result n
        BNE rl6
        LDA HASG
        BNE rl6
        LDY TOKC
        LDA (RDP),Y
        CMP #'#'
        BNE rl6
        LDA TOKV+1
        LSR
        LDA TOKV
        ROR
        PHA
        JSR gettok
        PLA
        LDX TOKT
        CPX #T_ASN
        BNE rlh2
        STA HASG
        JMP rl1a
rlh2:   LDA MLP
        STA LP
        JSR gettok
rl6:    LDA #<s_rule
        LDY #>s_rule
        JSR tokis
        BNE rl6a
        JMP rdrule
rl6a:   LDA #<s_use
        LDY #>s_use
        JSR tokis
        BNE rl6b
        JMP rduse
rl6b:   LDA #<s_trace
        LDY #>s_trace
        JSR tokis
        BNE rl6c
        JMP rdtrace
rl6c:   JSR pexpr
        LDA TOKT
        CMP #T_ASN
        BNE rl7
        INC RDK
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
; tokis: the token the name A/Y? Z set
tokis:  LDX TOKT
        CPX #T_NAME
        BNE tki9
        CMP TOKV
        BNE tki9
        CPY TOKV+1
tki9:   RTS
; rule [SET:] L -> R [if C]: (rule SET L R C)
rdrule: INC RDK
        LDA #<s_rule
        STA Q0
        LDA #>s_rule
        STA Q0+1
        LDX #Q0
        JSR pushz
        JSR gettok
        LDA TOKT
        CMP #T_NAME
        BNE rr2
        LDA TOKC
        PHA
        LDX #TOKV
        JSR pushz
        JSR gettok
        LDA TOKT
        CMP #T_COLON
        BNE rr1
        PLA
        JSR gettok
        JMP rr3
rr1:    LDX #Q0
        JSR popz
        PLA
        STA LP
        JSR gettok
rr2:    LDA #0
        STA Q0
        STA Q0+1
        LDX #Q0
        JSR pushz
rr3:    JSR pexpr
        LDX #RV
        JSR pushz
        LDA TOKT
        CMP #T_ARROW
        BNE rrbad
        JSR gettok
        JSR pexpr
        LDX #RV
        JSR pushz
        LDA #<s_if
        LDY #>s_if
        JSR tokis
        BNE rr4
        JSR gettok
        JSR pexpr
        JMP rr5
rr4:    LDA #0
        STA RV
        STA RV+1
rr5:    LDX #RV
        JSR pushz
        LDA #5
        JSR mklist
        JMP rl7
rrbad:  JMP e_syn
; use NAME, use none, use "FILE": (use NAME), (usef NAME)
rduse:  INC RDK
        LDY LP
ru0:    LDA (RDP),Y
        CMP #32
        BNE ru1
        INY
        BNE ru0
ru1:    CMP #$22
        BNE ru5
        INY
        STY T5
ru2:    LDA (RDP),Y
        BEQ rrbad
        CMP #$22
        BEQ ru3
        INY
        BNE ru2
ru3:    INY
        STY LP
        DEY
        TYA
        SEC
        SBC T5
        BEQ rrbad
        STA T4
        LDA RDP
        CLC
        ADC T5
        STA Q1
        LDA RDP+1
        ADC #0
        STA Q1+1
        JSR intern
        INC RDK
        LDA #<s_usef
        LDX #>s_usef
        BNE ru6
ru5:    JSR gettok
        LDA TOKT
        CMP #T_NAME
        BNE rrbad
        LDA #<s_use
        LDX #>s_use
ru6:    PHA
        LDA TOKV
        STA V0
        LDA TOKV+1
        STA V0+1
        PLA
        JSR mk1a
        JSR gettok
        JMP rl7
; trace on, trace off: (trace 1), (trace 0)
rdtrace: INC RDK
        JSR gettok
        LDA #<s_on
        LDY #>s_on
        JSR tokis
        BNE rt1
        LDA #FIX1
        BNE rt2
rt1:    LDA #<s_off
        LDY #>s_off
        JSR tokis
        BEQ by1
        JMP rrbad
by1:
        LDA #FIX0
rt2:    STA V0
        LDA #0
        STA V0+1
        LDA #<s_trace
        LDX #>s_trace
        JSR mk1a
        JSR gettok
        JMP rl7
rvv1:   LDX #V1
        JSR putrv
        RTS
rvv0:   LDX #V0
        JSR putrv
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
        CMP #$3B                 ; (';': a comment: the line's end)
        BNE gt1a
        LDA #0
gt1a:   CMP #0
        BNE gt2
        STA TOKT
        STY LP
        RTS
gt2:    JSR isdig
        BCC gt3
        JMP gtnum
gt3:    JSR isalpha
        BCS gt3a
        CMP #'?'
        BNE gt4
gt3a:   JMP gtname
gt4:    CMP #':'
        BNE gt5
        INY
        LDA (RDP),Y
        CMP #'='
        BNE gtcol
        INY
        STY LP
        LDA #T_ASN
        STA TOKT
        RTS
gtcol:  STY LP
        LDA #T_COLON
        STA TOKT
        RTS
gt5:    LDX #0                  ; #n (T2 0), % and %n
        CMP #'#'
        BEQ gt5a
        CMP #'%'
        BNE gt5b
        DEX
gt5a:   STX T2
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
        LDA T2
        BNE gt6b
        LDA T0
        BEQ gtbad
        LDX ULEV                ; (a USE's: from its first one on)
        CLC
        ADC UBAS,X
        BCS gtbad
        STA T0
gt6b:   LDA T0
        ASL
        ORA #1
        STA TOKV
        LDA #0
        ROL
        STA TOKV+1
        LDA #T_HIST
        STA TOKT
        RTS
gt5b:   CMP #'-'
        BNE gt7
        INY
        LDA (RDP),Y
        CMP #'>'
        BEQ gtarr
        DEY
        LDA #'-'
        BNE gt7
gtarr:  INY
        STY LP
        LDA #T_ARROW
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
optab:  .byte "+-*/^!(),[]=<>"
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
        LDX #TOKV
        JSR putrv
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
        BEQ peq1
        CMP #'<'
        BEQ peq1
        CMP #'>'
        BNE peq9
peq1:   PHA
        LDX #RV
        JSR pushz
        JSR gettok
        JSR pexpr
        JSR rvv1
        LDX #V0
        JSR popz
        PLA
        CMP #'<'
        BEQ peq2
        CMP #'>'
        BEQ peq3
        LDA #<s_eq
        LDX #>s_eq
        JMP mk2a
peq2:   LDA #<s_lt
        LDX #>s_lt
        JMP mk2a
peq3:   LDA #<s_gt
        LDX #>s_gt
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
        JSR lastn               ; %: the last
        BCC pr7
        BCS pr6a
pr6:    JSR findnum
        BCC pr7
        BEQ pr7                 ; (removed)
pr6a:   JSR car0                ; (Q0 its pair: kind)
        LDX #RV
        JSR putq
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
; evaluated (AL), then f's rules (newest first), f's handler, f's
; definition, or (f args) as it is; the result then tried with the sets
; in use (use, rewrite) and marked done (not evaluated again this line).
; A rule's right side that is a call is evaluated in this frame (a
; loop, not a recursion: the step limit ends a rule that loops): its
; arguments with the pattern variables bound, then they are undone
; (the byte on the 6502 stack: the binding stack's level, $FF none).
; PCF set: a pattern (rule's left side): symbols themselves, only the
; canonical handlers (+ * ^ sqrt) run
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
evatom: LDA PCF
        BNE evself
        LDX #EV
        JSR getq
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
evpair: LDA PCF
        BNE ep1
        LDA EV
        STA GT
        LDA EV+1
        STA GT+1
        JSR isdone
        BNE evself
ep1:    LDX #EV                 ; the frame: the expression
        JSR pushz
        LDA #$FF
        PHA
evloop: JSR evhd
        JSR issym
        BCC ev1
        LDY #SY_LEN
        LDA (Q0),Y
        BPL ev1
        LDA PCF
        BNE ev1
        JSR callh               ; a special form
        JMP evfin
ev1:    LDX #Q0                 ; the arguments, one by one, into a
        JSR peekz               ;  list (newest first: CW) kept on the
        JSR cdr0                ;  eval stack across each eval
        LDA #0
        STA CW
        STA CW+1
ev2:    LDA Q0+1
        BEQ ev4
        LDX #Q1
        JSR putq
        JSR car0
        LDX #EV
        JSR putq
        LDX #Q1
        JSR cdrx
        LDX #Q0
        JSR pushz
        LDX #CW
        JSR pushz
        JSR eval
        LDX #CD
        JSR popz
        LDX #RV
        JSR getca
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
        JSR evhd                ; (the head while they are bound)
        PLA                     ; a rule's bindings undone
        CMP #$FF
        BEQ ev4a
        TAX
        LDA Q0
        PHA
        LDA Q0+1
        PHA
        TXA
        JSR unbto
        PLA
        STA Q0+1
        PLA
        STA Q0
        LDA #$FF
ev4a:   PHA
        JSR issym
        BCC evdef
        LDA PCF
        BEQ ev4b
        LDY #SY_LEN             ; (a pattern: + * ^ sqrt only)
        LDA (Q0),Y
        AND #$40
        BEQ evdef
        JSR callh
        JMP evfin
ev4b:   LDY #SY_RUL+1
        LDA (Q0),Y
        BEQ ev5
        STA V0+1                ; its rules
        DEY
        LDA (Q0),Y
        STA V0
        LDA Q0
        STA TRN
        LDA Q0+1
        STA TRN+1
        LDA Q0
        LDX Q0+1
        JSR unev
        JSR tryrules
        BCS evfire
        LDA TRN
        STA Q0
        LDA TRN+1
        STA Q0+1
ev5:    LDY #SY_HND+1
        LDA (Q0),Y
        BEQ ev6
        JSR callh
        JMP evpost
ev6:    LDY #SY_FN+1
        LDA (Q0),Y
        BEQ evdef
        JSR apply
        JMP evpost
evdef:  LDA Q0                  ; (f args) as it is
        LDX Q0+1
        JSR unev
evpost: LDA PCF
        BNE evfin
        LDA NACT
        BEQ evp2
        LDA RV
        STA GT
        LDA RV+1
        STA GT+1
        JSR isdone
        BNE evfin
        JSR trysets
        BCS evfire
evp2:   JSR setdone
evfin:  PLA
        CMP #$FF
        BEQ evf2
        JSR unbto
evf2:   LDX #CW
        JMP popz
; a rule fitted: RV its right side, A the bindings' level
evfire: TAX
        PLA
        TXA
        PHA
        LDA RV
        AND #3
        BNE evf3
        LDA RV+1
        BEQ evf3
        LDX #CW                 ; a call: the frame's expression now
        JSR popz
        LDX #RV
        JSR pushz
        JMP evloop
evf3:   LDA RV
        STA EV
        LDA RV+1
        STA EV+1
        JSR eval
        JMP evfin
; evhd: Q0 the head of the frame's expression; a pattern variable's
; value instead when it is a symbol (?f(?a) on the right side)
evhd:   LDX #Q0
        JSR peekz
        JSR car0
        LDA PCF
        BNE eh9
        JSR ispv
        BCC eh9
        LDA Q0
        PHA
        LDA Q0+1
        PHA
        LDY #SY_VAL
        LDA (Q0),Y
        TAX
        INY
        LDA (Q0),Y
        STA Q0+1
        STX Q0
        JSR issym
        BCC eh8
        PLA
        PLA
        RTS
eh8:    PLA
        STA Q0+1
        PLA
        STA Q0
eh9:    RTS
; unev: RV = (A/X . AL)
unev:   STA CA
        STX CA+1
        LDX #AL
        JSR getcd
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
        LDX #Q1
        JSR putrv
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
        LDX #RV
        JSR putq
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
        LDX #CD
        JSR putq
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
        LDX #EV
        JSR putq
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
carrv:  LDY #0                  ; RV = car RV
        LDA (RV),Y
        TAX
        INY
        LDA (RV),Y
        STA RV+1
        STX RV
        RTS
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
fold1:  LDX #V2
        JSR getq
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
fd2:    LDX #V0
        JSR putrv
        RTS
fd3:    LDX #V2
        JSR getca
fd4:    LDX #V3
        JSR getcd
        JSR cons
        LDX #V3
        JSR putrv
        INC HC
        BEQ fd9
        RTS
fd9:    JMP e_oom               ; (more than 255 terms)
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

; ---------------- step 2: frames, done marks ----------------
; frame: FP = ESP - A (a routine's words on the eval stack, roots for the
; GC); fget: the word at FP+Y -> Q0; fput: Q0 -> FP+Y; fdrop: A bytes off
; the eval stack (X kept)
frame:  STA T0
        LDA ESP
        SEC
        SBC T0
        STA FP
        LDA ESP+1
        SBC #0
        STA FP+1
        RTS
fget:   LDA (FP),Y
        STA Q0
        INY
        LDA (FP),Y
        STA Q0+1
        RTS
fput:   LDA Q0
        STA (FP),Y
        INY
        LDA Q0+1
        STA (FP),Y
        RTS
fdrop:  STA T0
        LDA ESP
        SEC
        SBC T0
        STA ESP
        BCS fdr9
        DEC ESP+1
fdr9:   RTS
; isdone: the pair GT marked done? Z clear; setdone: RV marked (a pair in
; the cells); dclear: no marks (each line, and rewrite). The done bits:
; DONEB, a bit a cell as the mark bits (alcell clears a new cell's)
isdone: LDA GT
        AND #3
        BNE dn0
        LDA GT+1
        JSR inheap
        BCC dn0
        JSR dbit
        AND BMK
        RTS
dn0:    LDA #0
        RTS
setdone: LDA RV
        AND #3
        BNE dn9
        LDA RV+1
        JSR inheap
        BCC dn9
        LDA RV
        STA GT
        LDA RV+1
        STA GT+1
        JSR dbit
        ORA BMK
        STA (BPT),Y
dn9:    RTS
dbit:   JSR bitpos
        LDA BPT
        CLC
        ADC #<NB8
        STA BPT
        LDA BPT+1
        ADC #>NB8
        STA BPT+1
        LDY #0
        LDA (BPT),Y
        RTS
dclear: LDA #<DONEB
        STA BPT
        LDA #>DONEB
        STA BPT+1
        JMP gzero

; ---------------- step 2: the one order ----------------
;@HOT
; vclass: Q0's class -> A: 0 a number, 1 a symbol, 2 a pair, 3 nil
vclass: JSR nkind
        BCC vc1
        LDA #0
        RTS
vc1:    JSR issym
        BCC vc2
        LDA #1
        RTS
vc2:    LDA Q0+1
        BEQ vc3
        LDA #2
        RTS
vc3:    LDA #3
        RTS
; gcmp: CMA against CMB in the one order (numbers by value, then names
; alphabetically, then calls: their heads, then their arguments) -> A:
; $FF before, 0 the same, 1 after (nothing allocated; test with CMP #0)
gcmp:   LDA CMA
        CMP CMB
        BNE gq1
        LDA CMA+1
        CMP CMB+1
        BNE gq1
gq0:    LDA #0
        RTS
gq1:    TSX
        CPX #STKMIN
        BCS gq2
        JMP e_oom
gq2:    LDA CMB
        STA Q0
        LDA CMB+1
        STA Q0+1
        JSR vclass
        STA T1
        LDA CMA
        STA Q0
        LDA CMA+1
        STA Q0+1
        JSR vclass
        CMP T1
        BEQ gq3
        BCC gqbef
gqaft:  LDA #1
        RTS
gqbef:  LDA #$FF
        RTS
gq3:    CMP #1
        BEQ gqsym
        BCS gqpair
        LDA CMA                 ; numbers
        STA NA
        LDA CMA+1
        STA NA+1
        LDA CMB
        STA NB
        LDA CMB+1
        STA NB+1
        JMP ncmp
gqsym:  LDA CMA
        STA Q2
        LDA CMA+1
        STA Q2+1
        LDA CMB
        STA Q3
        LDA CMB+1
        STA Q3+1
        LDY #SY_LEN
        LDA (Q2),Y
        AND #$3F
        STA LA
        LDA (Q3),Y
        AND #$3F
        STA LB
        LDA Q2
        CLC
        ADC #SY_NAME
        STA Q2
        BCC gy1
        INC Q2+1
gy1:    LDA Q3
        CLC
        ADC #SY_NAME
        STA Q3
        BCC gy2
        INC Q3+1
gy2:    LDY #0
gy3:    CPY LA
        BEQ gy5
        CPY LB
        BEQ gqaft
        LDA (Q2),Y
        CMP (Q3),Y
        BNE gy4
        INY
        BNE gy3
gy4:    BCC gqbef
        BCS gqaft
gy5:    CPY LB
        BNE bx20
        JMP gq0
bx20:
        BNE gqbef
gqpair: LDA CMA                 ; pairs: the cars, then the rest
        PHA
        LDA CMA+1
        PHA
        LDA CMB
        PHA
        LDA CMB+1
        PHA
        JSR cmcar
        JSR gcmp
        TAX
        PLA
        STA CMB+1
        PLA
        STA CMB
        PLA
        STA CMA+1
        PLA
        STA CMA
        TXA
        BNE gq9
        JSR cmcdr
        JMP gcmp
gq9:    RTS
cmcar:  LDY #0
        .byte $2C
cmcdr:  LDY #2
        LDA (CMA),Y
        TAX
        INY
        LDA (CMA),Y
        STA CMA+1
        STX CMA
        DEY
        LDA (CMB),Y
        TAX
        INY
        LDA (CMB),Y
        STA CMB+1
        STX CMB
        RTS
;@COLD
; ncmp: the number NA against NB -> A as gcmp's
ncmp:   LDA NA
        AND NB
        LSR
        BCC nc2
        LDA NA                  ; small: as they are
        CMP NB
        LDA NA+1
        SBC NB+1
        BVC nc1
        EOR #$80
nc1:    BPL bx22
        JMP gqbef
bx22:
        LDA NA
        CMP NB
        BEQ bx18
        JMP gqaft
bx18:
        LDA NA+1
        CMP NB+1
        BEQ bx19
        JMP gqaft
bx19:
        LDA #0
        RTS
nc2:    JSR ld2                 ; a/b against c/d: a*d against c*b
        LDA #0
        LDX #3
        LDY #4
        JSR mul3
        LDA #2
        LDX #1
        LDY #5
        JSR mul3
        LDA RS+4
        CMP RS+5
        BEQ nc3
        LDA RS+4
        BPL bx17
        JMP gqbef
bx17:
        BMI bx16
        JMP gqaft
bx16:
nc3:    LDA #4
        STA RA
        LDA #5
        STA RB
        JSR ucmp
        LDX RS+4
        BPL nc9
        EOR #$FF
        CLC
        ADC #1
nc9:    CMP #0
        RTS
; equal: CMA and CMB the same expression? C set
equal:  LDA CMA
        CMP CMB
        BNE eq1
        LDA CMA+1
        CMP CMB+1
        BNE eq1
eqy:    SEC
        RTS
eq1:    LDA CMA
        ORA CMB
        LSR
        BCS eqno                ; (a small integer: only itself)
        LDA CMA+1
        BEQ eqno
        LDA CMB+1
        BEQ eqno
        LDA CMA
        EOR CMB
        AND #3
        BNE eqno
        LDA CMA
        AND #2
        BNE eqat
        TSX
        CPX #STKMIN
        BCS eq2
        JMP e_oom
eq2:    LDA CMA
        PHA
        LDA CMA+1
        PHA
        LDA CMB
        PHA
        LDA CMB+1
        PHA
        JSR cmcar
        JSR equal
        PLA
        STA CMB+1
        PLA
        STA CMB
        PLA
        STA CMA+1
        PLA
        STA CMA
        BCC eqno
        JSR cmcdr
        JMP equal
eqat:   LDX #CMA
        JSR getq
        JSR issym
        BCS eqno
        LDX #CMB
        JSR getq
        JSR issym
        BCS eqno
        JSR gcmp
        CMP #0
        BEQ eqy
eqno:   CLC
        RTS
;@HOT
; ishd: Q0 a pair headed by the symbol A/Y? C set (Q0 and X kept)
ishd:   STA T2
        STY T3
        LDA Q0
        AND #3
        BNE ihd8
        LDA Q0+1
        BEQ ihd8
        LDY #0
        LDA (Q0),Y
        CMP T2
        BNE ihd8
        INY
        LDA (Q0),Y
        CMP T3
        BNE ihd8
        SEC
        RTS
ihd8:   CLC
        RTS
;@COLD
isprod: LDA #<s_times
        LDY #>s_times
        JMP ishd
issum:  LDA #<s_plus
        LDY #>s_plus
        JMP ishd
ispow:  LDA #<s_pow
        LDY #>s_pow
        JMP ishd
; q0is: Q0 the symbol A/Y? Z set
q0is:   CMP Q0
        BNE qi9
        CPY Q0+1
qi9:    RTS
; the factors of a term one by one: itset X (0 or 2): the term Q0 (its
; number first left out); itnext X: its next factor's base FB,X and
; exponent FE,X, C set past the last; fsplit: the factor Q0 so (ITX X)
itset:  STX ITX
        JSR isprod
        BCC its1
        JSR cdr0
        JSR qnum1
        LDX ITX
        LDA Q0
        STA ITP,X
        LDA Q0+1
        STA ITP+1,X
        LDA #0
        STA ITS,X
        STA ITS+1,X
        RTS
its1:   LDX ITX
        LDA Q0
        STA ITS,X
        LDA Q0+1
        STA ITS+1,X
        LDA #0
        STA ITP,X
        STA ITP+1,X
        RTS
; qnum1: the list Q0 past its first when that is a number
qnum1:  LDX #Q2
        JSR putq
        JSR car0
        JSR nkind
        LDX #Q2
        JSR getq
        BCC qn9
        JMP cdr0
qn9:    RTS
itnext: STX ITX
        LDA ITS+1,X
        BEQ itn1
        STA Q0+1
        LDA ITS,X
        STA Q0
        LDA #0
        STA ITS+1,X
        JMP fsplit
itn1:   LDA ITP+1,X
        BNE itn2
        SEC
        RTS
itn2:   STA Q0+1
        STA Q2+1
        LDA ITP,X
        STA Q0
        STA Q2
        JSR cdr0
        LDX ITX
        LDA Q0
        STA ITP,X
        LDA Q0+1
        STA ITP+1,X
        LDX #Q2
        JSR carx
fsplit: JSR ispow
        BCC fsp1
        JSR cdr0
        LDX #Q2
        JSR putq
        JSR car0
        LDX ITX
        LDA Q0
        STA FB,X
        LDA Q0+1
        STA FB+1,X
        LDX #Q2
        JSR cdrx
        JSR car0
        LDX ITX
        LDA Q0
        STA FE,X
        LDA Q0+1
        STA FE+1,X
        CLC
        RTS
fsp1:   LDX ITX
        LDA Q0
        STA FB,X
        LDA Q0+1
        STA FB+1,X
        LDA #FIX1
        STA FE,X
        LDA #0
        STA FE+1,X
        CLC
        RTS
; mcmp: the terms MTA and MTB in a sum's order: by their factors in turn
; (the base, then the higher power first), the one that ends first after
; (a constant last) -> A as gcmp's; 0: like terms
mcmp:   LDA MTA
        STA Q0
        LDA MTA+1
        STA Q0+1
        LDX #0
        JSR itset
        LDA MTB
        STA Q0
        LDA MTB+1
        STA Q0+1
        LDX #2
        JSR itset
mc1:    LDX #0
        JSR itnext
        LDA #0
        ROL
        STA MCE
        LDX #2
        JSR itnext
        BCC mc2
        LDA MCE
        BNE mc0
        LDA #$FF
        RTS
mc0:    LDA #0
        RTS
mc2:    LDA MCE
        BEQ mc3
        LDA #1
        RTS
mc3:    LDA FB
        STA CMA
        LDA FB+1
        STA CMA+1
        LDA FB+2
        STA CMB
        LDA FB+3
        STA CMB+1
        JSR gcmp
        CMP #0
        BNE mc9
        LDA FE
        STA CMA
        LDA FE+1
        STA CMA+1
        LDA FE+2
        STA CMB
        LDA FE+3
        STA CMB+1
        JSR gcmp
        CMP #0
        BEQ mc1
        EOR #$FF
        CLC
        ADC #1
mc9:    RTS
; fcmp: the factors MTA and MTB by their bases (0: the same base)
fcmp:   LDA MTA
        STA Q0
        LDA MTA+1
        STA Q0+1
        LDX #0
        STX ITX
        JSR fsplit
        LDA MTB
        STA Q0
        LDA MTB+1
        STA Q0+1
        LDX #2
        STX ITX
        JSR fsplit
        LDA FB
        STA CMA
        LDA FB+1
        STA CMA+1
        LDA FB+2
        STA CMB
        LDA FB+3
        STA CMB+1
        JMP gcmp
cmpv:   LDA SORTM
        BNE cmpf
        JMP mcmp
cmpf:   JSR fcmp                ; a product's: the base, then the exponent
        CMP #0
        BNE cmf9
        LDA FE
        STA CMA
        LDA FE+1
        STA CMA+1
        LDA FE+2
        STA CMB
        LDA FE+3
        STA CMB+1
        JMP gcmp
cmf9:   RTS
; sortn: the first A (1-255) cells of the list GS sorted (SORTM 0: a sum's
; terms, 1: a product's factors) -> GN, GS past them: a merge sort, the
; cells relinked, nothing allocated (the GC's zero page)
sortn:  CMP #2
        BCS so2
        LDA GS
        STA GN
        LDA GS+1
        STA GN+1
        LDY #2
        LDA (GS),Y
        TAX
        INY
        LDA (GS),Y
        STA GS+1
        STX GS
        LDA #0
        LDY #2
        STA (GN),Y
        INY
        STA (GN),Y
        RTS
so2:    PHA
        LSR
        PHA
        JSR sortn
        PLA
        STA T5
        PLA
        SEC
        SBC T5
        TAX
        LDA GN
        PHA
        LDA GN+1
        PHA
        TXA
        JSR sortn
        PLA
        STA GCC+1
        PLA
        STA GCC
        LDA GN
        STA GCP
        LDA GN+1
        STA GCP+1
; merge: the sorted lists GCC and GCP -> GN (GCX its last cell)
merge:  LDA #0
        STA GN+1
mg_1:   LDA GCC+1
        BNE mg_2
        LDA GCP
        LDX GCP+1
        JMP mgapp
mg_2:   LDA GCP+1
        BNE mg_3
        LDA GCC
        LDX GCC+1
        JMP mgapp
mg_3:   LDY #0
        LDA (GCC),Y
        STA MTA
        LDA (GCP),Y
        STA MTB
        INY
        LDA (GCC),Y
        STA MTA+1
        LDA (GCP),Y
        STA MTB+1
        JSR cmpv
        CMP #1
        BEQ mg_b
        LDA GCC
        LDX GCC+1
        JSR mgapp
        LDY #2
        LDA (GCC),Y
        TAX
        INY
        LDA (GCC),Y
        STA GCC+1
        STX GCC
        JMP mg_1
mg_b:   LDA GCP
        LDX GCP+1
        JSR mgapp
        LDY #2
        LDA (GCP),Y
        TAX
        INY
        LDA (GCP),Y
        STA GCP+1
        STX GCP
        JMP mg_1
mgapp:  STA GT
        STX GT+1
        LDA GN+1
        BNE ma1
        LDA GT
        STA GN
        LDA GT+1
        STA GN+1
        JMP ma2
ma1:    LDY #2
        LDA GT
        STA (GCX),Y
        INY
        LDA GT+1
        STA (GCX),Y
ma2:    LDA GT
        STA GCX
        LDA GT+1
        STA GCX+1
        RTS
v3sort: STX SORTM
        LDA V3
        STA GS
        LDA V3+1
        STA GS+1
        LDA HC
        JSR sortn
        LDA GN
        STA V3
        LDA GN+1
        STA V3+1
        RTS
; v3pair: MTA, MTB the first two of V3; v3skip: the second taken out
v3pair: LDX #V3
        JSR carx
        LDA Q0
        STA MTA
        LDA Q0+1
        STA MTA+1
        LDX #V3
        JSR cdrx
        JSR car0
        LDA Q0
        STA MTB
        LDA Q0+1
        STA MTB+1
        RTS
v3skip: LDX #V3
        JSR cdrx
        JSR cdr0
        LDY #2
        LDA Q0
        STA (V3),Y
        INY
        LDA Q0+1
        STA (V3),Y
        RTS
v3car:  LDX #V3
        JSR getq
        JMP car0
v3next: LDX #V3
        JSR cdrx
        LDX #V3
        JSR putq
        RTS
; subh: the handler A/X on AL, this one's V0-V3, HC and HFL kept (the
; canonical form's handlers call each other)
subh:   STA JMPV
        STX JMPV+1
subhv:
        LDX #V0
        JSR pushz
        LDX #V1
        JSR pushz
        LDX #V2
        JSR pushz
        LDX #V3
        JSR pushz
        LDA HC
        JSR pushc
        LDA HFL
        JSR pushc
        JSR sbj
        JSR popc
        STA HFL
        JSR popc
        STA HC
        LDX #V3
        JSR popz
        LDX #V2
        JSR popz
        LDX #V1
        JSR popz
        LDX #V0
        JMP popz
sbj:    JMP (JMPV)
; cons2: RV = (CA CD) (CD the second's value)
cons2:  LDX #CA
        JSR pushz
        LDX #CD
        JSR getca
        LDA #0
        STA CD
        STA CD+1
        JSR cons
        JSR rvcd
        LDX #CA
        JSR popz
        JMP cons

; ---------------- step 2: the canonical form ----------------
; + : the numbers added (last), the sums in it spliced, the terms sorted
; (mcmp), like terms collected (x+x: 2*x), 0 left out
h_plus: LDA #FIX0
        LDX #<s_plus
        LDY #>s_plus
        JSR fold
        LDA #0
        STA V1
        STA V1+1
        STA HPN
        LDA HC
        BEQ hpfin
        LDX #0
        JSR v3sort
        JSR hpco0
hp3:    LDA V3
        STA Q0
        LDA V3+1
        STA Q0+1
        JSR cdr0
        LDA Q0+1
        BEQ hp5
        JSR v3pair
        JSR mcmp
        CMP #0
        BNE hp4
        LDA MTB                 ; like terms: the numbers added
        STA Q0
        LDA MTB+1
        STA Q0+1
        JSR tcoef
        LDA Q0
        STA NB
        LDA Q0+1
        STA NB+1
        LDA V2
        STA NA
        LDA V2+1
        STA NA+1
        JSR nadd
        LDA RV
        STA V2
        LDA RV+1
        STA V2+1
        LDA #1
        STA HM
        JSR v3skip
        JMP hp3
hp4:    JSR hpemit
        JSR v3next
        JSR hpco0
        JMP hp3
hp5:    JSR hpemit
hpfin:  LDA V0+1                ; the number last
        BNE hp1
        LDA V0
        CMP #FIX0
        BEQ hp2
hp1:    LDX #V0
        JSR getca
        JSR hpout
hp2:    LDA V1
        STA RV
        LDA V1+1
        STA RV+1
        JSR nrev
        LDA HPN
        BNE hp6
        LDA #FIX0
        STA RV
        LDA #0
        STA RV+1
        RTS
hp6:    CMP #1
        BNE hp7
        JMP carrv
hp7:    LDA #<s_plus
        LDX #>s_plus
        JMP headrv
hpco0:  JSR v3car
        JSR tcoef
        LDX #V2
        JSR putq
        LDA #0
        STA HM
        RTS
; tcoef: the term Q0's number (a product's first) -> Q0, else 1
tcoef:  JSR isprod
        BCC tc1
        JSR cdr0
        JSR car0
        JSR nkind
        BCS tc9
tc1:    LDA #FIX1
        STA Q0
        LDA #0
        STA Q0+1
tc9:    RTS
; hpemit: the term at V3 out, with the number V2 when collected (HM)
hpemit: JSR v3car
        LDA HM
        BNE he1
        LDX #CA
        JSR putq
        JMP hpout
he1:    LDA V2+1
        BNE he2
        LDA V2
        CMP #FIX0
        BNE he2
        RTS                     ; (0: none)
he2:    LDA #0
        STA HSG
        JSR isprod
        BCC he3
        JSR cdr0
        JSR qnum1
        JMP he4
he3:    INC HSG
he4:    LDA V2+1
        BNE he6
        LDA V2
        CMP #FIX1
        BNE he6
        LDA HSG                 ; 1: the factors alone
        BNE he5
        LDX #Q2
        JSR putq
        JSR cdr0
        LDA Q0+1
        BNE he4a
        LDX #Q2
        JSR carx
        JMP he5
he4a:   LDA #<s_times
        STA CA
        LDA #>s_times
        STA CA+1
        LDX #Q2
        JSR getcd
        JSR cons
        LDX #RV
        JSR getq
he5:    LDX #CA
        JSR putq
        JMP hpout
he6:    LDA HSG
        BEQ he7
        LDX #CD
        JSR putq
        LDX #V2
        JSR getca
        JSR cons2
        JMP he8
he7:    LDX #V2
        JSR getca
        LDX #CD
        JSR putq
        JSR cons
he8:    LDA #<s_times
        LDX #>s_times
        JSR headrv
        LDX #RV
        JSR getca
; hpout: CA onto the list V1, HPN counted
hpout:  LDX #V1
        JSR getcd
        JSR cons
        LDX #V1
        JSR putrv
        INC HPN
        BEQ hpo8
        RTS
hpo8:   JMP e_oom
; * : the numbers multiplied (first), the products in it spliced, the
; factors sorted by their bases (fcmp), the powers of one base collected
; (x*x^2: x^3, when the exponents are numbers), 1 left out, 0 the whole;
; a factor that became a number or a product: once more (HFL bit 1)
h_times: LDA #FIX1
        LDX #<s_times
        LDY #>s_times
        JSR fold
        LDA V0+1
        BNE ht1
        LDA V0
        CMP #FIX0
        BNE ht1
        STA RV
        LDA #0
        STA RV+1
        RTS
ht1:    LDA HC
        BNE ht2
        LDA V0
        STA RV
        LDA V0+1
        STA RV+1
        RTS
ht2:    LDX #1
        JSR v3sort
        LDA #0
        STA V1
        STA V1+1
        STA HC
        STA HFL
        JSR htex0
ht3:    LDA V3
        STA Q0
        LDA V3+1
        STA Q0+1
        JSR cdr0
        LDA Q0+1
        BEQ ht5
        JSR v3pair
        JSR fcmp
        CMP #0
        BNE ht4
        LDA V2                  ; one base: the exponents added (numbers)
        STA Q0
        LDA V2+1
        STA Q0+1
        JSR nkind
        BCC ht4
        LDA MTB
        STA Q0
        LDA MTB+1
        STA Q0+1
        LDX #0
        STX ITX
        JSR fsplit
        LDA FE
        STA Q0
        STA NB
        LDA FE+1
        STA Q0+1
        STA NB+1
        JSR nkind
        BCC ht4
        LDA V2
        STA NA
        LDA V2+1
        STA NA+1
        JSR nadd
        LDA RV
        STA V2
        LDA RV+1
        STA V2+1
        LDA HFL
        ORA #1
        STA HFL
        JSR v3skip
        JMP ht3
ht4:    JSR htemit
        JSR v3next
        JSR htex0
        JMP ht3
ht5:    JSR htemit
        LDA V1
        STA RV
        LDA V1+1
        STA RV+1
        JSR nrev
        LDA HFL
        AND #2
        BEQ ht6
        JSR rvcd                ; once more: (number . factors)
        LDX #V0
        JSR getca
        JSR cons
        LDX #AL
        JSR putrv
        JMP h_times
ht6:    LDA V0+1
        BNE ht8
        LDA V0
        CMP #FIX1
        BNE ht8
        LDA HC
        BNE ht7
        LDA #FIX1
        STA RV
        LDA #0
        STA RV+1
        RTS
ht7:    CMP #1
        BNE ht7a
        JMP carrv
ht7a:   LDA #<s_times
        LDX #>s_times
        JMP headrv
ht8:    LDA HC
        BNE ht9
        LDA V0
        STA RV
        LDA V0+1
        STA RV+1
        RTS
ht9:    LDA V0
        LDX V0+1
        JSR headrv
        JMP ht7a
htex0:  JSR v3car
        LDX #0
        STX ITX
        JSR fsplit
        LDA FE
        STA V2
        LDA FE+1
        STA V2+1
        LDA HFL
        AND #$FE
        STA HFL
        RTS
; htemit: the factor at V3 out, as base^V2 when collected (HFL bit 0)
htemit: JSR v3car
        LDA HFL
        LSR
        BCS hte1
        JMP htout
hte1:   LDA V2+1
        BNE hte3
        LDA V2
        CMP #FIX0
        BNE hte2
        RTS                     ; (^0: none)
hte2:   CMP #FIX1
        BNE hte3
        LDX #0
        STX ITX
        JSR fsplit
        LDA FB
        STA Q0
        LDA FB+1
        STA Q0+1
        JMP hte4
hte3:   LDX #0
        STX ITX
        JSR fsplit
        LDA FB
        STA CA
        LDA FB+1
        STA CA+1
        LDX #V2
        JSR getcd
        JSR cons2
        LDX #AL
        JSR putrv
        LDA #<h_pow
        LDX #>h_pow
        JSR subh
        LDX #RV
        JSR getq
hte4:   JSR nkind               ; a number or a product: once more
        BCS hte5
        JSR isprod
        BCC htout
hte5:   LDA HFL
        ORA #2
        STA HFL
; htout: Q0 onto V1, HC counted
htout:  LDX #CA
        JSR putq
        LDX #V1
        JSR getcd
        JSR cons
        LDX #V1
        JSR putrv
        INC HC
        BNE bx15
        JMP hpo8
bx15:
        RTS
; ^ : b^0 = 1, b^1 = b, 1^e = 1, a number to a small integer power,
; n^(p/2) with the squares taken out (sqrt(12): 2*sqrt(3)), and for a
; small integer e: (c^f)^e = c^(f*e), (a*b)^e = a^e*b^e; else as it is
h_pow:  LDX #AL
        JSR carx
        LDX #V0
        JSR putq
        LDX #AL
        JSR cdrx
        JSR car0
        LDX #V1
        JSR putq
        BNE hw1
        LDA V1
        CMP #FIX0
        BNE hw0
        LDA #FIX1
        STA RV
        LDA #0
        STA RV+1
        RTS
hw0:    CMP #FIX1
        BNE hw1
        LDA V0
        STA RV
        LDA V0+1
        STA RV+1
        RTS
hw1:    LDX #V0
        JSR getq
        JSR nkind
        BCC hwsym
        LDA V0+1
        BNE hw2
        LDA V0
        CMP #FIX1
        BNE hw2
        STA RV
        LDA #0
        STA RV+1
        RTS
hw2:    LDA V1
        LSR
        BCC hw3
        LDA V0
        STA NA
        LDA V0+1
        STA NA+1
        LDA V1
        STA NB
        LDA V1+1
        STA NB+1
        JMP npow
hw3:    JMP hsqrt
hwsym:  LDA V1
        LSR
        BCS hwint
        LDX #V1                 ; a fraction: a number > 0 in front out of
        JSR getq                ;  the product: sqrt(4*a) = 2*sqrt(a)
        JSR nkind
        BCC hwev
        LDX #V0
        JSR getq
        JSR isprod
        BCC hwev
        JSR cdr0
        LDX #V3
        JSR putq
        JSR car0
        JSR nkind
        BCC hwev
        JSR sgnq
        BCS hwev
        LDX #V3
        JSR cdrx
        LDX #RV
        JSR putq
        JSR cdr0
        LDA Q0+1
        BNE hwfr1
        JSR carrv
        JMP hwfr2
hwfr1:  LDA #<s_times
        LDX #>s_times
        JSR headrv
hwfr2:  JSR rvcd
        JSR v3car
        LDX #CA
        JSR putq
        JSR cons2
        LDA #0
        STA V2
        STA V2+1
        LDX #RV
        JSR getq
        JMP hw5a
hwev:   LDA #<s_pow
        LDX #>s_pow
        JMP unev
hwint:
        LDX #V0
        JSR getq
        JSR ispow
        BCS bx13
        JMP hw5
bx13:
        JSR cdr0                ; (c^f)^e
        LDX #Q2
        JSR putq
        JSR car0
        LDX #V2
        JSR putq
        LDX #Q2
        JSR cdrx
        JSR car0
        LDA Q0
        STA V3
        STA NA
        LDA Q0+1
        STA V3+1
        STA NA+1
        JSR nkind
        BCC hw4
        LDA V1
        STA NB
        LDA V1+1
        STA NB+1
        JSR nmul
        JMP hw4b
hw4:    LDX #V3
        JSR getca
        LDX #V1
        JSR getcd
        JSR cons2
        LDX #AL
        JSR putrv
        LDA #<h_times
        LDX #>h_times
        JSR subh
hw4b:   LDX #V2
        JSR getca
        LDX #RV
        JSR getcd
        JSR cons2
        LDX #AL
        JSR putrv
        JMP h_pow
hw5:    JSR isprod
        BCC hwev
        LDA #0                  ; (a*b)^e: each to the e
        STA V2
        STA V2+1
        JSR cdr0
hw5a:   LDX #V3
        JSR putq
hw6:    LDA V3+1
        BEQ hw7
        JSR v3car
        LDX #CA
        JSR putq
        LDX #V1
        JSR getcd
        JSR cons2
        LDX #AL
        JSR putrv
        JSR v3next
        LDA #<h_pow
        LDX #>h_pow
        JSR subh
        LDX #RV
        JSR getca
        LDX #V2
        JSR getcd
        JSR cons
        LDX #V2
        JSR putrv
        JMP hw6
hw7:    LDA V2
        STA AL
        LDA V2+1
        STA AL+1
        JMP h_times
; ---------------- step 3: primes, square roots ----------------
; primes: the whole number NA (not 0): its prime factors -> RV and V3, the
; largest first, each as often as it divides; divisors tried up to
; A*256+255 (A below 255) or the root of what is left; what is left past them: its root
; twice when it is a square, else as it is (it may be no prime)
primes: STA FLM
        .nil V3
        LDX #NA
        JSR getq
        LDA #0
        JSR rload
        LDX #0
        STX RS+0
        STX FSI
        STX DVS+1
        LDA #2
        STA DVS
prm1:   JSR poll
        LDA #0
        JSR isone
        BEQ prm9
        JSR divs                ; register 1 the quotient, DVR the rest
        LDA DVR
        ORA DVR+1
        BNE prm4
        LDA DVS                 ; it divides: kept, once more
        STA DPG+$200
        LDA DVS+1
        STA DPG+$201
        LDA #2
        STA RL+2
        JSR prpush
        LDA #1
        STA RA
        LDA #0
        STA RD
        JSR rcopy
        JMP prm1
prm4:   LDA RL+1                ; the quotient below it: a prime left
        CMP #3
        BCS prm5
        LDA DPG+$100
        CMP DVS
        LDA DPG+$101
        SBC DVS+1
        BCC prm8
prm5:   LDX FSI                 ; the next: 3 5 7, then +4 +2 ...
        LDA fstep,X
        CLC
        ADC DVS
        STA DVS
        BCC prm6
        INC DVS+1
prm6:   INX
        CPX #4
        BNE prm7
        LDX #2
prm7:   STX FSI
        LDA FLM
        CMP DVS+1
        BCS prm1
        JSR rroot               ; too far: a square?
        BNE prm8
        LDA #2
        JSR prpush
        LDA #2
        .byte $2C
prm8:   LDA #0
        JSR prpush
prm9:   .movw V3,RV
        RTS
fstep:  .byte 1,2,2,4
; prpush: register A onto the list V3
prpush: JSR rbox
        JMP v3add
; divs: register 1 = register 0 / DVS (16 bits), DVR the rest
divs:   LDA #0
        STA DVR
        STA DVR+1
        STA RS+1
        STA DPG+$101
        LDY RL+0
        STY RL+1
;@HOT
dvs1:   DEY
        CPY #$FF
        BEQ dvs9
        LDA DPG,Y
        STA T0
        LDX #8
dvs2:   ASL T0
        ROL DVR
        ROL DVR+1
        BCS dvs3
        LDA DVR
        CMP DVS
        LDA DVR+1
        SBC DVS+1
        BCC dvs4
dvs3:   LDA DVR
        SBC DVS
        STA DVR
        LDA DVR+1
        SBC DVS+1
        STA DVR+1
        INC T0
dvs4:   DEX
        BNE dvs2
        LDA T0
        STA DPG+$100,Y
        JMP dvs1
;@COLD
dvs9:   LDA #1
        STA RD
        JSR setpd
        LDY RL+1
        JMP trimd
; rroot: register 2 = the whole part of register 0's square root (Newton's
; way down from a power of 256): Z set when it is exact
rroot:  LDA RL+0
        CLC
        ADC #1
        LSR
        TAY
        LDA #1
        STA DPG+$200,Y
        INY
        STY RL+2
        DEY
        LDA #0
        STA RS+2
rrt1:   DEY
        STA DPG+$200,Y
        CPY #0
        BNE rrt1
rrt2:   LDX #0                  ; q = n/x: not below x: done
        STX RA
        LDX #2
        STX RB
        INX
        STX RD
        INX
        STX DR
        JSR udivmod
        LDA #3
        STA RA
        LDA #2
        STA RB
        JSR ucmp
        BPL rrt9
        LDA #2                  ; else x = (x+q)/2
        STA RD
        JSR uadd
        JSR shr1
        JSR poll
        JMP rrt2
rrt9:   ORA RL+4
        RTS
; hsqrt: V0 a number, V1 not a small integer: for V0 more than 0 and V1
; p/2: (a/b)^(p/2) = (a/b)^((p-1)/2) * sqrt(a*b) / b, and sqrt(s^2*m) =
; s*m^(1/2) (primes; a big n may keep a square of big primes)
hsqrt:  LDX #V1
        JSR getq
        JSR nkind
        BCC hsqno
        CMP #K_FRAC
        BNE hsqno
        JSR fpair
        LDX #Q2
        JSR putq
        JSR cdr0
        LDA Q0
        CMP #5                  ; (the small integer 2)
        BNE hsqno
        LDA Q0+1
        BNE hsqno
        LDX #Q2
        JSR carx
        LDA Q0
        LSR
        BCC hsqno
        LDA Q0+1                ; k = (p-1)/2: p's value word halved
        CMP #$80
        ROR
        STA NB+1
        LDA Q0
        ROR
        STA NB
        LDA V0+1
        BNE hsq1
        LDA V0
        CMP #FIX0
        BEQ hsqno
hsq1:   LDX #V0
        JSR getq
        JSR nkind
        JSR sgnq
        BCC hsq2
hsqno:  JMP hwev
hsq2:   .movw V0,NA
        JSR npow
        LDX #V2
        JSR putrv
        LDX #V0
        JSR getq
        LDA #0
        LDX #1
        JSR ldrat
        LDA #0
        LDX #1
        LDY #2
        JSR mul3
        LDA #2
        JSR rbox
        JSR rvv0                ; V0 = n = a*b
        LDA #1
        JSR rbox
        LDX #NA
        JSR putrv
        JSR ninv
        LDX #NA
        JSR putrv
        LDX #V2
        JSR hmulv               ; V2 = the number in front
        .movw V0,NA
        LDA #1
        JSR primes
        LDA #FIX1               ; V1 = m
        STA V1
        LDA #0
        STA V1+1
hsq3:   LDA V3+1
        BEQ hsq5
        JSR v3car
        LDX #NA
        JSR putq
        LDX #CMA
        JSR putq
        JSR v3next
        LDX #V1
        LDA V3+1
        BEQ hsq4
        JSR v3car
        LDX #CMB
        JSR putq
        JSR equal
        LDX #V1
        BCC hsq4
        JSR v3next              ; (two of it: out)
        LDX #V2
hsq4:   JSR hmulv
        JMP hsq3
hsq5:   LDA V1                  ; m = 1: no root left
        CMP #FIX1
        BNE hsq6
        LDA V1+1
        BNE hsq6
        .movw V2,RV
        RTS
hsq6:   JSR half
        JSR rvcd
        LDX #V1
        JSR getca
        JSR cons2
        LDA #<s_pow
        LDX #>s_pow
        JSR headrv
        LDA V2+1
        BNE hsq7
        LDA V2
        CMP #FIX1
        BEQ hsq9
hsq7:   LDX #V2
        JSR getca
        JSR rvcd
        JSR cons2
        LDA #<s_times
        LDX #>s_times
        JMP headrv
hsq9:   RTS
; hmulv: the word at X = NA times it
hmulv:  TXA
        PHA
        LDA 0,X
        STA NB
        LDA 1,X
        STA NB+1
        JSR nmul
        PLA
        TAX
        JMP putrv
half:   LDA #5                  ; RV = 1/2
        STA NA
        LDA #0
        STA NA+1
        JMP ninv
; fpair: Q0 = the pair (num . den) of the fraction whose cell is Q1
fpair:  LDY #2
        LDA (Q1),Y
        STA Q0
        INY
        LDA (Q1),Y
        STA Q0+1
        RTS
; sqrt(x): x^(1/2)
h_sqrt: LDX #AL
        JSR carx
        LDX #V0
        JSR putq
        JSR half
        LDX #RV
        JSR getcd
        LDX #V0
        JSR getca
        JSR cons2
        LDX #AL
        JSR putrv
        JMP h_pow

; ---------------- step 2: the rule engine ----------------
; A rule (L R C) is kept on the symbol at L's head (SY_RUL, newest first),
; or a set's (rule trig: ...). Matching: a list of goals (pattern .
; expression) taken in turn; a pattern variable (?a) binds on the binding
; stack (from MBASE), the same one twice must match equal expressions;
; sums and products in any order: a term of the pattern tried on each term
; (mgun), the last unbound variable among them the rest (0 or 1 when
; none is left). Backtracking: what a goal bound is undone when the goals
; after it fail.
; ispv: Q0 a pattern variable (a symbol named ?...)? C set
ispv:   JSR issym
        BCC ipv9
        LDY #SY_NAME
        LDA (Q0),Y
        CMP #'?'
        BEQ ipv8
        CLC
        RTS
ipv8:   SEC
ipv9:   RTS
; pvbound: the variable Q0 bound in this match? C set
pvbound: LDX MBASE
pb1:    CPX BSP
        BEQ pb8
        LDA BSTK,X
        CMP Q0
        BNE pb2
        LDA BSTK+1,X
        CMP Q0+1
        BEQ pb9
pb2:    INX
        INX
        INX
        INX
        BNE pb1
pb8:    CLC
        RTS
pb9:    SEC
        RTS
; bindv: the symbol Q0 bound to Q1 (the old value on the binding stack)
bindv:  LDX BSP
        CPX #252
        BCC bv1
        JMP e_oom
bv1:    LDA Q0
        STA BSTK,X
        LDA Q0+1
        STA BSTK+1,X
        LDY #SY_VAL
        LDA (Q0),Y
        STA BSTK+2,X
        INY
        LDA (Q0),Y
        STA BSTK+3,X
        TXA
        CLC
        ADC #4
        STA BSP
        LDY #SY_VAL
        LDA Q1
        STA (Q0),Y
        INY
        LDA Q1+1
        STA (Q0),Y
        RTS
; unbto: the bindings undone down to the level A (RV kept)
unbto:  STA UBT
ub1:    LDA BSP
        CMP UBT
        BEQ ub9
        JSR unbind1
        JMP ub1
ub9:    RTS
; mgoals: the goals V0 matched: C set, the variables bound; C clear: no
; (the bindings as they were)
mgoals: TSX
        CPX #STKMIN
        BCS mg0
        JMP e_oom
mg0:    LDA V0+1
        BNE mg1
        SEC
        RTS
mg1:    LDA V0
        STA Q0
        LDA V0+1
        STA Q0+1
        JSR car0                ; the goal (P . E)
        LDA Q0
        STA Q2
        LDA Q0+1
        STA Q2+1
        JSR car0
        LDA Q0
        STA V1
        LDA Q0+1
        STA V1+1
        LDA Q2
        STA Q0
        LDA Q2+1
        STA Q0+1
        JSR cdr0
        LDA Q0
        STA V2
        LDA Q0+1
        STA V2+1
        LDA V0
        STA Q0
        LDA V0+1
        STA Q0+1
        JSR cdr0
        LDA Q0
        STA V0
        LDA Q0+1
        STA V0+1
        LDA V1
        STA Q0
        LDA V1+1
        STA Q0+1
        JSR ispv
        BCC mg4
        JSR pvbound
        BCC mg3
        LDY #SY_VAL             ; bound: the same?
        LDA (Q0),Y
        STA CMA
        INY
        LDA (Q0),Y
        STA CMA+1
        LDA V2
        STA CMB
        LDA V2+1
        STA CMB+1
        JSR equal
        BCC mgno
        JMP mgoals
mg3:    LDA V2                  ; bound now, the rest tried
        STA Q1
        LDA V2+1
        STA Q1+1
        LDA BSP
        PHA
        JSR bindv
        JSR mgoals
        PLA
        BCS mg9
        JSR unbto
mgno:   CLC
mg9:    RTS
mg4:    LDA V1
        AND #3
        BNE mgeq
        LDA V1+1
        BEQ mgeq
        LDA V2
        AND #3
        BNE mgno
        LDA V2+1
        BEQ mgno
        JSR issum
        BCS mg5
        JSR isprod
        BCC mgord
mg5:    JMP mgun
mgeq:   LDA V1
        STA CMA
        LDA V1+1
        STA CMA+1
        LDA V2
        STA CMB
        LDA V2+1
        STA CMB+1
        JSR equal
        BCC mgno
        JMP mgoals
; mgord: P and E, lists of the same length, element by element (the head
; first) as goals in front of the rest
mgord:  LDA #0
        STA V3
        STA V3+1
        LDA V1
        STA MWP
        LDA V1+1
        STA MWP+1
        LDA V2
        STA MWE
        LDA V2+1
        STA MWE+1
mgo1:    LDA MWP+1
        BNE mgo2
        LDA MWE+1
        BNE mgno
        BEQ mgo4
mgo2:    LDA MWE+1
        BEQ mgno
        LDA MWP
        STA Q0
        LDA MWP+1
        STA Q0+1
        JSR car0
        LDX #CA
        JSR putq
        LDA MWE
        STA Q0
        LDA MWE+1
        STA Q0+1
        JSR car0
        LDX #CD
        JSR putq
        JSR cons
        LDX #RV
        JSR getca
        LDX #V3
        JSR getcd
        JSR cons
        LDX #V3
        JSR putrv
        LDA MWP
        STA Q0
        LDA MWP+1
        STA Q0+1
        JSR cdr0
        LDA Q0
        STA MWP
        LDA Q0+1
        STA MWP+1
        LDA MWE
        STA Q0
        LDA MWE+1
        STA Q0+1
        JSR cdr0
        LDA Q0
        STA MWE
        LDA Q0+1
        STA MWE+1
        JMP mgo1
mgo4:    LDA V3+1
        BNE mgo5
        JMP mgoals
mgo5:    JSR v3car
        LDX #CA
        JSR putq
        LDX #V0
        JSR getcd
        JSR cons
        LDX #V0
        JSR putrv
        JSR v3next
        JMP mgo4
; mgun: P (V1) a sum or a product, E (V2) one too: the terms in any order.
; The frame: 0 the rest, 2 P, 4 E, 6 the term tried, 8 the pattern's
; other terms, 10 E's terms still to try it on, 12 the head
mgun:   LDX #V1
        JSR carx
        LDA Q0
        STA MHD
        LDA Q0+1
        STA MHD+1
        LDX #V2
        JSR carx
        LDA Q0
        CMP MHD
        BNE mn0
        LDA Q0+1
        CMP MHD+1
        BEQ mn0a
mn0:    CLC
        RTS
mn0a:   LDX #V0
        JSR pushz
        LDX #V1
        JSR pushz
        LDX #V2
        JSR pushz
        LDA V1
        STA Q0
        LDA V1+1
        STA Q0+1
        JSR cdr0
        LDA Q0+1
        BNE mn1
        LDA V2                  ; the pattern's terms done: E's too?
        STA Q0
        LDA V2+1
        STA Q0+1
        JSR cdr0
        LDA #6
        JSR fdrop
        LDA Q0+1
        BNE mn0
        JMP mgoals
mn1:    LDA Q0                  ; the term to try: the first not an
        STA MWP                 ;  unbound variable
        LDA Q0+1
        STA MWP+1
        LDA #0
        STA MCNT
        STA MPK
        STA MPK+1
mn2:    LDA MWP+1
        BEQ mn3
        INC MCNT
        LDA MPK+1
        BNE mn2n
        LDA MWP
        STA Q0
        LDA MWP+1
        STA Q0+1
        JSR car0
        JSR ispv
        BCC mn2p
        JSR pvbound
        BCC mn2n
mn2p:   LDA MWP
        STA MPK
        LDA MWP+1
        STA MPK+1
mn2n:   LDA MWP
        STA Q0
        LDA MWP+1
        STA Q0+1
        JSR cdr0
        LDA Q0
        STA MWP
        LDA Q0+1
        STA MWP+1
        JMP mn2
mn3:    LDA MPK+1
        BNE mn4
        LDA MCNT                ; all unbound variables: one is the rest
        CMP #1
        BNE mn3a
        JMP murest
mn3a:   LDX #V1
        JSR cdrx
        LDA Q0
        STA MPK
        LDA Q0+1
        STA MPK+1
mn4:    LDA #0                  ; the pattern's other terms, in order
        STA V3
        STA V3+1
        LDX #V1
        JSR cdrx
        JSR lbut
        LDX #V3
        JSR putrv
        LDA MPK
        STA Q0
        LDA MPK+1
        STA Q0+1
        JSR car0
        LDX #Q0
        JSR pushz               ; (6)
        LDX #V3
        JSR pushz               ; (8)
        LDX #V2
        JSR cdrx
        LDX #Q0
        JSR pushz               ; (10)
        LDA MHD
        STA Q0
        LDA MHD+1
        STA Q0+1
        LDX #Q0
        JSR pushz               ; (12)
mn7:    LDA #14
        JSR frame
        LDY #10
        JSR fget
        LDA Q0+1
        BNE mn8
        LDA #14
        JSR fdrop
        CLC
        RTS
mn8:    LDA Q0
        STA MPK                 ; (the cell tried now)
        LDA Q0+1
        STA MPK+1
        JSR cdr0
        LDY #10
        JSR fput
        LDA MPK
        STA Q0
        LDA MPK+1
        STA Q0+1
        JSR car0
        LDA Q0
        STA MEJ
        LDA Q0+1
        STA MEJ+1
        LDY #6
        JSR fget
        JSR mquick
        BCC mn7
        LDA #14
        JSR frame
        LDY #4                  ; E's other terms
        JSR fget
        JSR cdr0
        JSR lbut
        LDA #14
        JSR frame
        JSR rvcd
        LDX #CA
        LDY #12
        JSR fgetz
        JSR cons                ; (head . E's others)
        LDA RV
        STA V3
        LDA RV+1
        STA V3+1
        LDX #CD
        LDY #8
        JSR fgetz
        LDX #CA
        LDY #12
        JSR fgetz
        JSR cons                ; (head . the pattern's others)
        JSR rvca
        LDA V3
        STA CD
        LDA V3+1
        STA CD+1
        JSR cons
        JSR rvca
        LDX #CD
        LDY #0
        JSR fgetz
        JSR cons                ; (that goal . the rest)
        LDA RV
        STA V3
        LDA RV+1
        STA V3+1
        LDX #CA
        LDY #6
        JSR fgetz
        LDA MEJ
        STA CD
        LDA MEJ+1
        STA CD+1
        JSR cons                ; (the term . E's term)
        JSR rvca
        LDA V3
        STA CD
        LDA V3+1
        STA CD+1
        JSR cons
        LDA RV
        STA V0
        LDA RV+1
        STA V0+1
        LDA BSP
        PHA
        JSR mgoals
        PLA
        BCS mn9
        JSR unbto
        JMP mn7
mn9:    LDA #14
        JSR fdrop
        SEC
        RTS
rvca:   LDX #RV
        JSR getca
        RTS
; murest: the pattern's one term left, an unbound variable: all of E's
; (none: 0 or 1; one: itself; more: E)
murest: LDA V2
        STA Q0
        LDA V2+1
        STA Q0+1
        JSR cdr0
        LDA Q0+1
        BNE mrs1
        LDA MHD
        CMP #<s_plus
        BNE mrs0
        LDA MHD+1
        CMP #>s_plus
        BNE mrs0
        LDA #FIX0
        .byte $2C
mrs0:    LDA #FIX1
        STA Q1
        LDA #0
        STA Q1+1
        BEQ mrs3
mrs1:    LDA Q0
        STA Q2
        LDA Q0+1
        STA Q2+1
        JSR cdr0
        LDA Q0+1
        BNE mrs2
        LDA Q2
        STA Q0
        LDA Q2+1
        STA Q0+1
        JSR car0
        LDA Q0
        STA Q1
        LDA Q0+1
        STA Q1+1
        JMP mrs3
mrs2:    LDA V2
        STA Q1
        LDA V2+1
        STA Q1+1
mrs3:    LDA V1
        STA Q0
        LDA V1+1
        STA Q0+1
        JSR cdr0
        JSR car0
        LDA #6
        JSR fdrop
        LDA BSP
        PHA
        JSR bindv
        JSR mgoals
        PLA
        BCS mrs9
        JSR unbto
        CLC
mrs9:    RTS
; lbut: the list Q0 without its cell MPK -> RV (new cells, in order)
lbut:   LDA Q0
        STA MWP
        LDA Q0+1
        STA MWP+1
        LDA #0
        STA CW
        STA CW+1
        LDX #CW
        JSR pushz
lb1:    LDA MWP+1
        BEQ lb3
        LDA MWP
        CMP MPK
        BNE lb2
        LDA MWP+1
        CMP MPK+1
        BEQ lb2a
lb2:    LDA MWP
        STA Q0
        LDA MWP+1
        STA Q0+1
        JSR car0
        LDX #CA
        JSR putq
        LDX #CD
        JSR popz
        JSR cons
        LDX #RV
        JSR pushz
lb2a:   LDA MWP
        STA Q0
        LDA MWP+1
        STA Q0+1
        JSR cdr0
        LDA Q0
        STA MWP
        LDA Q0+1
        STA MWP+1
        JMP lb1
lb3:    LDX #RV
        JSR popz
        JMP nrev
; mquick: could the pattern Q0 match MEJ? C clear: surely not (a call
; with another head, an atom not equal)
mquick: JSR ispv
        BCS mqy
        LDA Q0
        AND #3
        BNE mqat
        LDA Q0+1
        BEQ mqat
        LDA MEJ
        AND #3
        BNE mqn
        LDA MEJ+1
        BEQ mqn
        JSR car0
        JSR ispv
        BCS mqy
        LDA MEJ
        STA Q1
        LDA MEJ+1
        STA Q1+1
        LDY #0
        LDA (Q1),Y
        CMP Q0
        BNE mqn
        INY
        LDA (Q1),Y
        CMP Q0+1
        BNE mqn
mqy:    SEC
        RTS
mqat:   LDX #CMA
        JSR putq
        LDA MEJ
        STA CMB
        LDA MEJ+1
        STA CMB+1
        JMP equal
mqn:    CLC
        RTS
; tryrules: the rules V0 on the expression RV (TRN their owner): C set
; when one fits and its condition is true: RV its right side (not yet
; evaluated), A the binding stack's level before it (its variables bound,
; for the caller to undo); a step counted (?TOO MANY STEPS IN NAME), the
; rule shown (trace on). C clear: none (AL kept). The frame: 0 the owner,
; 2 the expression, 4 the rules left, 6 AL
tryrules: LDA TRN
        STA Q0
        LDA TRN+1
        STA Q0+1
        LDX #Q0
        JSR pushz
        LDX #RV
        JSR pushz
        LDX #V0
        JSR pushz
        LDX #AL
        JSR pushz
tr1:    LDA #8
        JSR frame
        LDY #4
        JSR fget
        LDA Q0+1
        BNE tr2
        LDY #0                  ; (TRN again: the owner)
        JSR fget
        LDA Q0
        STA TRN
        LDA Q0+1
        STA TRN+1
        LDX #AL                 ; (AL again: a condition's eval)
        JSR popz
        LDA #6
        JSR fdrop
        CLC
        RTS
tr2:    JSR car0
        JSR car0
        LDA Q0
        STA V1
        LDA Q0+1
        STA V1+1
        LDY #2
        JSR fget
        LDA Q0
        STA MEJ
        LDA Q0+1
        STA MEJ+1
        LDA V1
        STA Q0
        LDA V1+1
        STA Q0+1
        JSR mquick
        BCS bx12
        JMP trnext
bx12:
        LDA BSP
        STA MBASE
        PHA
        LDA V1
        STA CA
        LDA V1+1
        STA CA+1
        LDA MEJ
        STA CD
        LDA MEJ+1
        STA CD+1
        JSR cons
        JSR rvca
        LDA #0
        STA CD
        STA CD+1
        JSR cons
        LDA RV
        STA V0
        LDA RV+1
        STA V0+1
        JSR mgoals
        BCC trno
        JSR trrule              ; the condition
        JSR cdr0
        JSR cdr0
        JSR car0
        LDA Q0+1
        BEQ tryes
        LDA Q0
        STA EV
        LDA Q0+1
        STA EV+1
        JSR eval
        LDA RV
        CMP #<s_true
        BNE trno
        LDA RV+1
        CMP #>s_true
        BNE trno
tryes:  INC STEPS
        BNE ty1
        INC STEPS+1
ty1:    LDA STEPLIM
        CMP STEPS
        LDA STEPLIM+1
        SBC STEPS+1
        BCS ty2
        LDA #8
        JSR frame
        LDY #0
        JSR fget
        LDA Q0
        STA ERRN
        LDA Q0+1
        STA ERRN+1
        LDA #<m_steps
        LDX #>m_steps
        JMP error
ty2:    JSR trrule              ; the right side
        JSR cdr0
        JSR car0
        LDA Q0
        STA RV
        LDA Q0+1
        STA RV+1
        LDA TRACE
        BEQ ty3
        JSR trprint
ty3:    PLA
        TAX
        LDA #8
        JSR fdrop
        TXA
        SEC
        RTS
trno:   PLA
        JSR unbto
trnext: LDA #8
        JSR frame
        LDY #4
        JSR fget
        JSR cdr0
        LDY #4
        JSR fput
        JMP tr1
trrule: LDA #8                  ; Q0 the rule tried (FP its frame)
        JSR frame
        LDY #4
        JSR fget
        JMP car0
; trprint: "  E -> R", the right side with its variables' values in it
trprint: LDX #RV
        JSR pushz
        LDA OUTN
        BEQ tp1
        LDA #13
        JSR outch
tp1:    LDA #32
        JSR outch
        LDA #32
        JSR outch
        LDA #10
        JSR frame
        LDY #2
        JSR fget
        LDX #PX
        JSR putq
        LDA #0
        STA PL
        JSR pv
        LDA #<m_arrow
        LDX #>m_arrow
        JSR outstr
        LDX #RV
        JSR peekz
        LDX #PX
        JSR putrv
        LDA #0
        STA PL
        LDA #1
        STA TRP
        JSR pv
        LDA #0
        STA TRP
        LDA #13
        JSR outch
        LDX #RV
        JMP popz
m_arrow: .byte " -> ",0
; trysets: the sets in use (the newest first) on RV, as tryrules
trysets: LDA RV
        AND #3
        BNE tsn0
        LDA RV+1
        BEQ tsn0
        LDX #RV
        JSR pushz
        LDA NACT
ts1:    TAX
        DEX
        BMI tsno
        TXA
        PHA
        ASL
        TAY
        LDA ACTS,Y
        STA TRN
        STA Q0
        LDA ACTS+1,Y
        STA TRN+1
        STA Q0+1
        LDY #SY_RUL
        LDA (Q0),Y
        STA V0
        INY
        LDA (Q0),Y
        STA V0+1
        LDX #RV
        JSR peekz
        JSR tryrules
        BCS tsy
        PLA
        JMP ts1
tsy:    TAX
        PLA
        LDA #2
        JSR fdrop
        TXA
        SEC
        RTS
tsno:   LDX #RV                 ; (RV as it was)
        JSR popz
tsn0:   CLC
        RTS

; ---------------- step 2: the built-ins ----------------
; nthfr: the frame's expression's element A (0 its head) -> Q0
nthfr:  PHA
        LDX #Q0
        JSR peekz
        PLA
        TAX
nf_1:   DEX
        BMI nf_2
        TXA
        PHA
        JSR cdr0
        PLA
        TAX
        JMP nf_1
nf_2:   JMP car0
; (rule SET L R C) special, as the reader makes "rule [SET:] L -> R [if
; C]": L made canonical as a pattern (PCF), the rule onto the symbol at
; its head, or SET's; + * ^ only in a set; in a set, a sum or product
; without a variable term gets ?_, the rest (L+?_ -> R+?_)
h_rule: LDA #2
        JSR nthfr
        LDX #EV
        JSR putq
        LDA #1
        STA PCF
        JSR eval
        LDA #0
        STA PCF
        LDX #V1
        JSR putrv
        AND #0
        LDA V1
        AND #3
        BNE hrbad
        LDA V1+1
        BEQ hrbad
        LDX #V1
        JSR carx
        JSR issym
        BCC hrbad
        JSR ispv
        BCS hrbad
        LDX #V2
        JSR putq
        LDA #3
        JSR nthfr
        LDX #V0
        JSR putq
        LDA #1
        JSR nthfr
        LDX #V3
        JSR putq
        LDX #V2
        JSR getq
        LDA V3+1
        BNE hr2
        JSR isar                ; no set: not + * ^
        BCC hr1
        JMP e_set
hrbad:  JMP e_syn0
hr1:    LDA V2
        STA V3
        LDA V2+1
        STA V3+1
        JMP hr5
hr2:    JSR isar
        BCS bx11
        JMP hr5
bx11:
        LDA #<s_pow
        LDY #>s_pow
        JSR q0is
        BNE bx10
        JMP hr5
bx10:
        LDX #V1
        JSR cdrx
        LDA Q0
        STA MWP
        LDA Q0+1
        STA MWP+1
hr3:    LDA MWP+1
        BEQ hr4
        LDA MWP
        STA Q0
        LDA MWP+1
        STA Q0+1
        JSR car0
        JSR ispv
        BCC bx9
        JMP hr5
bx9:
        LDA MWP
        STA Q0
        LDA MWP+1
        STA Q0+1
        JSR cdr0
        LDA Q0
        STA MWP
        LDA Q0+1
        STA MWP+1
        JMP hr3
hr4:    LDA #0                  ; no: (head terms... ?_), (head R ?_)
        STA MCNT
        LDX #V1
        JSR cdrx
        LDA Q0
        STA MWP
        LDA Q0+1
        STA MWP+1
hr4a:   LDA MWP+1
        BEQ hr4b
        LDA MWP
        STA Q0
        LDA MWP+1
        STA Q0+1
        JSR car0
        LDX #Q0
        JSR pushz
        INC MCNT
        LDA MWP
        STA Q0
        LDA MWP+1
        STA Q0+1
        JSR cdr0
        LDA Q0
        STA MWP
        LDA Q0+1
        STA MWP+1
        JMP hr4a
hr4b:   LDA #<s_rest
        STA Q0
        LDA #>s_rest
        STA Q0+1
        LDX #Q0
        JSR pushz
        INC MCNT
        LDA MCNT
        JSR mklist
        LDA V2
        LDX V2+1
        JSR headrv
        LDX #V1
        JSR putrv
        LDX #V0
        JSR getca
        LDA #<s_rest
        STA CD
        LDA #>s_rest
        STA CD+1
        JSR cons2
        LDA V2
        LDX V2+1
        JSR headrv
        LDX #V0
        JSR putrv
hr5:    LDA #4                  ; the rule (L R C) onto the owner's
        JSR nthfr
        LDX #V0
        JSR getca
        LDX #CD
        JSR putq
        JSR cons2
        LDA V1
        LDX V1+1
        JSR headrv
        JSR rvca
        LDX #V3
        JSR getq
        LDY #SY_RUL
        LDA (Q0),Y
        STA CD
        INY
        LDA (Q0),Y
        STA CD+1
        JSR cons
        LDY #SY_RUL
        LDA RV
        STA (V3),Y
        INY
        LDA RV+1
        STA (V3),Y
        LDA V3
        STA RV
        LDA V3+1
        STA RV+1
        RTS
; isar: Q0 the symbol + * or ^? C set
isar:   LDA #<s_plus
        LDY #>s_plus
        JSR q0is
        BEQ isa8
        LDA #<s_times
        LDY #>s_times
        JSR q0is
        BEQ isa8
        LDA #<s_pow
        LDY #>s_pow
        JSR q0is
        BEQ isa8
        CLC
        RTS
isa8:   SEC
        RTS
; (use SET) special: the set on, at every result (use none: all off)
h_use:  LDA #1
        JSR nthfr
        LDA #<s_none
        LDY #>s_none
        JSR q0is
        BNE hu1
        LDA #0
        STA NACT
        BEQ hu9
hu1:    LDX NACT
hu2:    DEX
        BMI hu3
        TXA
        ASL
        TAY
        LDA ACTS,Y
        CMP Q0
        BNE hu2
        LDA ACTS+1,Y
        CMP Q0+1
        BNE hu2
        BEQ hu9
hu3:    JSR actpush
hu9:    LDX #RV
        JSR putq
        RTS
actpush: LDA NACT
        CMP #8
        BCC acp1
        JMP e_oom
acp1:   ASL
        TAY
        LDA Q0
        STA ACTS,Y
        LDA Q0+1
        STA ACTS+1,Y
        INC NACT
        RTS
; (trace N) special: each rule shown as it fires (N 1) or not (0)
h_trace: LDA #1
        JSR nthfr
        LDX #RV
        JSR putq
        LDA Q0
        EOR #FIX0
        ORA Q0+1
        STA TRACE
        RTS
; steps(n): the steps (rules fired) a line may take, 1000 at the start
h_steps:LDX #AL
        JSR carx
        LDA Q0
        LSR
        BCC hs8
        LDA Q0+1
        BMI hs8
        LSR
        STA STEPLIM+1
        LDA Q0
        ROR
        STA STEPLIM
        LDX #RV
        JSR putq
        RTS
hs8:    LDA #<s_steps
        LDX #>s_steps
        JMP unev
rvtrue: LDA #<s_true
        STA RV
        LDA #>s_true
        STA RV+1
        RTS
rvfals: LDA #<s_false
        STA RV
        LDA #>s_false
        STA RV+1
        RTS
; al1, al2: the first, the second argument -> Q0
al1:    LDX #AL
        JSR getq
        JMP car0
al2:    LDX #AL
        JSR cdrx
        JMP car0
; free(e, x): no x in e (true, false)
h_free: JSR al2
        LDA Q0
        STA V1
        LDA Q0+1
        STA V1+1
        JSR al1
        JSR occurs
        BCS rvfals
        BCC rvtrue
occurs: TSX                     ; V1 in Q0? C set
        CPX #STKMIN
        BCS ocr0
        JMP e_oom
ocr0:    LDA Q0
        STA CMA
        PHA
        LDA Q0+1
        STA CMA+1
        PHA
        LDA V1
        STA CMB
        LDA V1+1
        STA CMB+1
        JSR equal
        PLA
        STA Q0+1
        PLA
        STA Q0
        BCS ocr9
        LDA Q0
        AND #3
        BNE ocn
ocr1:    LDA Q0+1
        BEQ ocn
        LDA Q0
        PHA
        LDA Q0+1
        PHA
        JSR car0
        JSR occurs
        PLA
        STA Q0+1
        PLA
        STA Q0
        BCS ocr9
        JSR cdr0
        JMP ocr1
ocn:    CLC
ocr9:    RTS
; integer(n), number(n): true, false
h_int:  JSR al1
        JSR nkind
        BCS bx8
        JMP rvfals
bx8:
        CMP #K_FRAC
        BNE bx7
        JMP rvfals
bx7:
        BEQ bx6
        JMP rvtrue
bx6:
h_num:  JSR al1
        JSR nkind
        BCS bx5
        JMP rvfals
bx5:
        BCC bx4
        JMP rvtrue
bx4:
; a < b, a > b: numbers compared (true, false), else as they are
h_lt:   LDA #$FF
        .byte $2C
h_gt:   LDA #1
        STA HREL
        JSR al1
        LDA Q0
        STA NA
        LDA Q0+1
        STA NA+1
        JSR nkind
        BCC hrl8
        JSR al2
        LDA Q0
        STA NB
        LDA Q0+1
        STA NB+1
        JSR nkind
        BCC hrl8
        JSR ncmp
        CMP HREL
        BNE bx3
        JMP rvtrue
bx3:
        BEQ bx2
        JMP rvfals
bx2:
hrl8:   LDA HREL
        BMI hrl9
        LDA #<s_gt
        LDX #>s_gt
        JMP unev
hrl9:   LDA #<s_lt
        LDX #>s_lt
        JMP unev
; rewrite(e, set): e evaluated again with the set on (simplify's)
h_rewr: JSR al2
        JSR issym
        BCS hrw1
        LDA #<s_rewr
        LDX #>s_rewr
        JMP unev
hrw1:   JSR actpush
        JSR dclear
        JSR al1
        LDX #EV
        JSR putq
        JSR eval
        DEC NACT
        RTS
; distrib(a, b): each term of a times each of b, added (expand's)
h_dist: JSR al1
        JSR terms
        LDX #Q0
        JSR pushz               ; 0 a's terms
        JSR al2
        JSR terms
        LDX #Q0
        JSR pushz               ; 2 b's
        LDA #0
        STA Q0
        STA Q0+1
        LDX #Q0
        JSR pushz               ; 4 the products
        LDA #6
        JSR frame
        LDY #0
        JSR fget
        LDX #Q0
        JSR pushz               ; 6 a's left
        LDX #Q0
        JSR pushz               ; 8 b's left
dl1:    LDA #10
        JSR frame
        LDY #6
        JSR fget
        LDA Q0+1
        BNE bx1
        JMP dl9
bx1:
        LDY #2
        JSR fget
        LDY #8
        JSR fput
dl2:    LDA #10
        JSR frame
        LDY #8
        JSR fget
        LDA Q0+1
        BNE dl3
        LDY #6
        JSR fget
        JSR cdr0
        LDY #6
        JSR fput
        JMP dl1
dl3:    LDA Q0
        STA Q2
        LDA Q0+1
        STA Q2+1
        JSR cdr0
        LDY #8
        JSR fput
        LDA Q2
        STA Q0
        LDA Q2+1
        STA Q0+1
        JSR car0
        LDA Q0
        STA CD
        LDA Q0+1
        STA CD+1
        LDY #6
        JSR fget
        JSR car0
        LDA Q0
        STA CA
        LDA Q0+1
        STA CA+1
        JSR cons2
        LDA RV
        STA AL
        LDA RV+1
        STA AL+1
        JSR h_times
        JSR rvca
        LDA #10
        JSR frame
        LDX #CD
        LDY #4
        JSR fgetz
        JSR cons
        LDA RV
        STA Q0
        LDA RV+1
        STA Q0+1
        LDA #10
        JSR frame
        LDY #4
        JSR fput
        JMP dl2
dl9:    LDY #4
        JSR fget
        LDA Q0
        STA AL
        LDA Q0+1
        STA AL+1
        LDA #10
        JSR fdrop
        JMP h_plus
; terms: Q0's terms (a sum's), else a list of it; facts: a product's
; factors
facts:  JSR isprod
        JMP tm0
terms:  JSR issum
tm0:    BCC tmr1
        JMP cdr0
tmr1:   LDX #CA
        JSR putq
        LDA #0
        STA CD
        STA CD+1
        JSR cons
        LDX #RV
        JSR getq
        RTS

; ---------------- step 3: polynomials ----------------
; fgetz, fputz: the frame's word Y to, from the zero page word X
fgetz:    LDA (FP),Y
        STA 0,X
        INY
        LDA (FP),Y
        STA 1,X
        RTS
fputz:    LDA 0,X
        STA (FP),Y
        INY
        LDA 1,X
        STA (FP),Y
        RTS
; hcal2: RV = the handler A/X on (CA CD), V0-V3 kept
hcal2:  STA JMPV
        STX JMPV+1
        JSR cons2
        LDX #AL
        JSR putrv
        JMP subhv
; lst0: RV = (0)
lst0:   LDA #FIX0
        STA CA
        LDA #0
        STA CA+1
        STA CD
        STA CD+1
        JMP cons
; hold(f, a, ...): f(a, ...) as it is, not evaluated again
h_hold: .movw AL,RV
        RTS
; coeffs(e, x): [c0, c1, ...]: e expanded, its coefficients as a polynomial
; in x, the constant first; no polynomial (or past x^127): as it is
h_coef: JSR polal
        BNE hco1
        LDA #<s_coef
        LDX #>s_coef
        JMP unev
hco1:   LDA #<s_list
        LDX #>s_list
        JMP headrv
; polal: coeffs' list for AL -> RV (new cells); Z set: none. AL kept
polal:  LDX #AL
        JSR pushz
        JSR polyc
        BCS pla1
        LDA #0
        STA RV+1
pla1:   LDX #AL
        JSR popz
        LDA RV+1
        RTS
plcno:  CLC
        RTS
polyc:  JSR al2
        LDA Q0+1
        BEQ plcno
        LDX #V1
        JSR putq
        LDX #V1
        JSR pushz
        JSR al1
        LDX #CD
        JSR putq
        LDA #<s_expd
        STA CA
        LDA #>s_expd
        STA CA+1
        JSR cons2
        .movw RV,EV
        JSR eval
        LDX #RV
        JSR getq
        JSR terms
        LDX #V2                 ; V2 the terms left, V1 x, V3 the list
        JSR putq
        LDX #V1
        JSR popz
        JSR lst0
        LDX #V3
        JSR putrv
plc2:   LDA V2+1
        BNE plc2a
        .movw V3,RV
        SEC
        RTS
plc2a:  LDX #V2                 ; V4 its factors left, PCD x's power, V0
        JSR carx                ;  the factors without x
        JSR facts
        LDX #V4
        JSR putq
        LDA #0
        STA PCD
        STA V0
        STA V0+1
plc3:   LDA V4+1
        BEQ plc6
        LDX #V4
        JSR carx
        LDX #0
        STX ITX
        JSR fsplit
        LDA FB
        CMP V1
        BNE plc4
        LDA FB+1
        CMP V1+1
        BNE plc4
        LDA FE+1
        BNE plcn2
        LDA FE
        LSR
        BCC plcn2
        CLC
        ADC PCD
        BMI plcn2
        STA PCD
        JMP plc5
plc4:   LDX #V4
        JSR carx
        JSR occurs
        BCS plcn2
        LDX #V4
        JSR carx
        LDX #CA
        JSR putq
        LDX #V0
        JSR getcd
        JSR cons
        JSR rvv0
plc5:   LDX #V4
        JSR cdrx
        LDX #V4
        JSR putq
        JMP plc3
plcn2:  CLC
        RTS
plc6:   .movw V0,RV             ; the coefficient
        JSR nrev
        LDA RV+1
        BNE plc6a
        LDA #FIX1
        STA RV
        BNE plc7
plc6a:  LDY #3
        LDA (RV),Y
        BNE plc6b
        JSR carrv
        JMP plc7
plc6b:  LDA #<s_times
        LDX #>s_times
        JSR headrv
plc7:   JSR rvv0
        .movw V3,V4             ; its place in the list (zeros up to it)
plc8:   DEC PCD
        BMI plc8c
        LDX #V4
        JSR cdrx
        LDA Q0+1
        BNE plc8a
        JSR lst0
        LDY #2
        LDA RV
        STA (V4),Y
        INY
        LDA RV+1
        STA (V4),Y
        LDX #RV
        JSR getq
plc8a:  LDX #V4
        JSR putq
        JMP plc8
plc8c:  LDX #V4
        JSR carx
        LDA Q0+1
        BNE plc8d
        LDA Q0
        CMP #FIX0
        BEQ plc8e
plc8d:  LDX #CD                 ; more of the same power: added
        JSR putq
        LDX #V0
        JSR getca
        LDA #<h_plus
        LDX #>h_plus
        JSR hcal2
        JSR rvv0
plc8e:  LDY #0
        LDA V0
        STA (V4),Y
        INY
        LDA V0+1
        STA (V4),Y
        LDX #V2
        JSR cdrx
        LDX #V2
        JSR putq
        JMP plc2
; polyx: the coefficients V2 (the constant first), the frame's first word
; x: the polynomial -> RV
polyx:  .nil V1
        LDA #FIX0
        STA PCD
pyx1:   LDA V2+1
        BNE pyx2
        .movw V1,AL
        JMP h_plus
pyx2:   LDX #CA
        LDY #0
        JSR fgetz
        LDA PCD
        STA CD
        LDA #0
        STA CD+1
        LDA #<h_pow
        LDX #>h_pow
        JSR hcal2
        JSR rvcd
        LDX #V2
        JSR carx
        LDX #CA
        JSR putq
        LDA #<h_times
        LDX #>h_times
        JSR hcal2
        JSR rvca
        LDX #V1
        JSR getcd
        JSR cons
        JSR rvv1
        LDX #V2
        JSR cdrx
        LDX #V2
        JSR putq
        INC PCD
        INC PCD
        JMP pyx1
; nrgcd: the greatest common divisor of the numbers NA and NB (fractions:
; the largest number both are whole multiples of) -> RV
nrgcd:  JSR ld2
        LDA #0
        LDX #3
        LDY #4
        JSR mul3
        LDA #2
        LDX #1
        LDY #7
        JSR mul3
        LDA #4
        STA RA
        LDA #7
        STA RB
        JSR gcd
        STA RA
        LDA #4
        STA RD
        JSR rcopy
        LDA #1
        LDX #3
        LDY #5
        JSR mul3
        JMP normal
; divis: the divisors of the whole number NA (not 0) -> RV, a list: from
; [1], for each prime those of the last step for the same prime (all for a
; new one) times it
divis:  LDA #254
        JSR primes
        JSR rvv0
        JSR lst0
        LDY #0
        LDA #FIX1
        STA (RV),Y
        JSR rvv1
        .nil V3                 ; V3: where they end
dvl1:   LDA V0+1
        BNE dvl2
dvl0:   .movw V1,RV
        RTS
dvl2:   .movw V1,V2
        LDX #V1
        JSR pushz
dvl3:   LDA V2
        CMP V3
        BNE dvl4
        LDA V2+1
        CMP V3+1
        BEQ dvl5
dvl4:   LDX #V2
        JSR carx
        LDX #NA
        JSR putq
        LDX #V0
        JSR carx
        LDX #NB
        JSR putq
        JSR nmul
        JSR rvca
        LDX #V1
        JSR getcd
        JSR cons
        JSR rvv1
        LDX #V2
        JSR cdrx
        LDX #V2
        JSR putq
        JMP dvl3
dvl5:   LDX #V3
        JSR popz
        LDX #V0
        JSR carx
        LDX #CMA
        JSR putq
        LDX #V0
        JSR cdrx
        LDX #V0
        JSR putq
        JSR car0
        LDX #CMB
        JSR putq
        JSR equal
        BCS dvl1
        .nil V3
        JMP dvl1
; quo(a, b), rem(a, b), gcd(a, b), ratio(a, b); a third argument the
; variable (else the first name in a, then b): polynomials divided by their
; coefficients (coeffs' lists, the highest first here). quo, rem: also with
; letters in them; whole numbers: the whole quotient and the rest. gcd:
; numbers only in them, else only when one divides the other; whole
; coefficients, the first positive, times what the numbers share. ratio
; (cancel's): a/b with the gcd out, as it is when that is 1. No
; polynomials: as it was. The frame: 0 x, 2 a (what is left of it), 4 b,
; 6 and 8 a and b as they were, 10 1/b's first, 12 which, 14 the quotient
; (the constant first), 16 the arguments, 18 the numbers' gcd
h_quo:  LDA #1
        BNE pdv
h_rem:  LDA #3
        BNE pdv
h_gcd:  LDA #5
        BNE pdv
h_rat:  LDA #7
pdv:    STA V3
        LDA #0
        STA V3+1
        LDX #AL
        JSR cdrx
        JSR cdr0
        JSR car0
        LDA Q0+1
        BNE pdv2
        JSR al1
        JSR fvar
        BCS pdv2
        JSR al2
        JSR fvar
        BCS pdv2
        LDA V3
        CMP #5
        BCS pdv1
        JMP pdint
pdv1:   LDA #<s_true            ; (numbers: any name)
        STA Q0
        LDA #>s_true
        STA Q0+1
pdv2:   LDX #Q0
        JSR pushz               ; 0
        LDA #5
        STA PCD
pdv3:   LDX #AL                 ; 2-10
        JSR pushz
        DEC PCD
        BNE pdv3
        LDX #V3                 ; 12
        JSR pushz
        LDX #AL                 ; 14-18
        JSR pushz
        LDX #AL
        JSR pushz
        LDX #AL
        JSR pushz
        JSR pdfr
        JSR al1
        LDA #2
        JSR pdl
        LDX #AL
        LDY #16
        JSR fgetz
        JSR al2
        LDA #4
        JSR pdl
        LDY #12
        LDA (FP),Y
        CMP #5
        BCS pdgcd
        JSR pdiv
        LDY #12
        LDA (FP),Y
        CMP #3
        BEQ pdrem
        LDY #14
        LDX #V2
        JSR fgetz
        JMP pdpol
pdrem:  LDY #2
pdrm1:  LDX #RV
        JSR fgetz
        JSR nrev
        LDX #V2
        JSR putrv
pdpol:  JSR polyx
pdend:  LDA #20
        JMP fdrop
; as it was
pdun:   JSR pdfr
        LDX #AL
        LDY #16
        JSR fgetz
        LDY #12
        LDA (FP),Y
        TAY
        LDA pdsym-1,Y
        LDX pdsym,Y
        JSR unev
        JMP pdend
pdsym:  .word s_quo,s_rem,s_gcd,s_rat
; the greatest common divisor -> the frame's 4
pdgcd:  LDY #2
        JSR fgv0
        JSR pnums
        BCC pdlet
        LDY #4
        JSR fgv0
        JSR pnums
        BCC pdlet
        LDA #FIX0               ; what all the numbers share (V1)
        STA V1
        LDA #0
        STA V1+1
        LDY #2
        JSR fgv0
        JSR pcont
        LDY #4
        JSR fgv0
        JSR pcont
        LDX #V1
        LDY #18
        JSR fputz
pdg1:   LDY #4                  ; Euclid's: each rest made whole numbers
        JSR pdprm
        LDY #5
        LDA (FP),Y
        BEQ pdg2
        JSR pdiv
        LDX #V0                 ; a the divisor, b the rest
        LDY #2
        JSR fgetz
        LDX #V1
        LDY #4
        JSR fgetz
        LDX #V0
        LDY #4
        JSR fputz
        LDX #V1
        LDY #2
        JSR fputz
        JMP pdg1
pdg2:   LDY #2
        JSR pdprm
        LDY #2
        JSR fgv0
        LDX #V1
        LDY #18
        JSR fgetz
        JSR pscal
        JMP pdgot
; letters: b divides a, or a b?
pdlet:  JSR pdtry
        BCS pdlt2
        LDY #8
        JSR fgv0
        LDX #V0
        LDY #2
        JSR fputz
        LDY #6
        JSR fgv0
        LDX #V0
        LDY #4
        JSR fputz
        JSR pdtry
        BCS pdlt2
        JMP pdun
pdlt2:  LDX #RV
        LDY #4
        JSR fgetz
        LDY #3
        LDA (RV),Y
        BNE pdgot
        JSR lst0                ; (no x in it: 1)
        LDY #0
        LDA #FIX1
        STA (RV),Y
pdgot:  LDX #RV                 ; RV the divisor
        LDY #4
        JSR fputz
        LDY #12
        LDA (FP),Y
        CMP #7
        BEQ pdrat
        LDY #4
        JMP pdrm1
; ratio: a and b over it; a number: as it was
pdrat:  LDA RV+1                ; (0/0)
        BEQ pdr1
        LDY #3
        LDA (RV),Y
        BNE pdr1
        JSR carrv
        LDA RV+1
        BNE pdr1
        LDA RV
        CMP #FIX1
        BNE pdr1
        JMP pdun
pdr1:   LDY #6
        JSR fgv0
        JSR pdover
        LDY #18
        JSR fprv
        LDY #8
        JSR fgv0
        JSR pdover
        JSR rvca
        LDA #<FIXM1
        STA CD
        LDA #>FIXM1
        STA CD+1
        LDA #<h_pow
        LDX #>h_pow
        JSR hcal2
        JSR rvca
        LDX #CD
        LDY #18
        JSR fgetz
        LDX #CA
        JSR getq
        JSR nkind
        LDA #<h_times
        LDX #>h_times
        BCC pdr2
        JSR pcop                ; (over a number: into the sum)
        JMP pdend
pdr2:   JSR hcal2
        JMP pdend
; pdover: V0 over the divisor -> RV
pdover: LDX #V0
        LDY #2
        JSR fputz
        JSR pdiv
        LDX #V2
        LDY #14
        JSR fgetz
        JMP polyx
; pdtry: does b divide a? C set (only when b's first is a number)
pdtry:  LDY #4
        JSR fgv0
        LDX #V0
        JSR carx
        JSR nkind
        BCC pdt8
        JSR pdiv
        LDY #3
        LDA (FP),Y
        BNE pdt8
        SEC
        RTS
pdt8:   CLC
        RTS
; pdint: whole numbers: (V3: 1 the quotient, 3 the rest)
pdint:  JSR al1
        JSR pdi0
        LDX #NA
        JSR putq
        JSR al2
        JSR pdi0
        LDX #NB
        JSR putq
        JSR ld2
        LDA RL+2
        BNE pdi1
        JMP e_div
pdi1:   LDA #0
        STA RA
        LDA #2
        STA RB
        LDA #4
        STA RD
        LDA #6
        STA DR
        LDA RS                  ; the rest a's sign, the quotient both
        PHA
        EOR RS+2
        PHA
        JSR udivmod
        PLA
        STA RS+4
        PLA
        STA RS+6
        LDX #4
        LDA V3
        CMP #1
        BEQ pdi2
        LDX #6
pdi2:   LDA RL,X                ; (no -0)
        BNE pdi3
        STA RS,X
pdi3:   TXA
        JMP rbox
pdi0:   JSR nkind               ; Q0 a whole number, else the caller's end
        BCC pdi8
        CMP #K_FRAC
        BEQ pdi8
        RTS
pdi8:   PLA
        PLA
        JMP pdv1
; fgv0, fprv: the frame's word Y into V0, from RV; v0ca: CA = V0's car
fgv0:   LDX #V0
        JMP fgetz
fprv:   LDX #RV
        JMP fputz
v0ca:   LDX #V0
        JSR carx
        LDX #CA
        JMP putq
; pdfr: the frame again (eval has its own)
pdfr:   LDA #20
        JMP frame
; pdl: Q0's coefficients in x, the highest first, into the frame's A and
; A + 4; none: as it was (from the handler)
pdl:    PHA
        LDX #CA
        JSR putq
        LDX #CD
        LDY #0
        JSR fgetz
        JSR cons2
        LDX #AL
        JSR putrv
        JSR polal
        BNE pdl1
        PLA
        PLA
        PLA
        JMP pdun
pdl1:   JSR pdfr
        JSR nrev
        JSR pstrip
        PLA
        TAY
        LDX #RV
        JSR fputz
        INY
        INY
        INY
        LDX #RV
        JMP fputz
; pstrip: RV without the zeros in front
pstrip: LDA RV+1
        BEQ pst9
        LDX #RV
        JSR carx
        LDA Q0+1
        BNE pst9
        LDA Q0
        CMP #FIX0
        BNE pst9
        LDX #RV
        JSR cdrx
        LDX #RV
        JSR putq
        JMP pstrip
pst9:   RTS
; pcop: RV = the handler A/X on (CA CD), expanded when it is no number;
; V0-V3 kept
pcop:   JSR hcal2
        LDX #RV
        JSR getq
        JSR nkind
        BCS pcp9
        JSR rvca
        LDA #<h_xpd
        LDX #>h_xpd
        JSR hcal2
        JSR pdfr
pcp9:   RTS
h_xpd:  JSR al1
        LDX #CD
        JSR putq
        LDA #<s_expd
        STA CA
        LDA #>s_expd
        STA CA+1
        JSR cons2
        .movw RV,EV
        JMP eval
; pdiv: the frame's a over b: 14 the quotient, 2 the rest
pdiv:   .nil Q0
        LDX #Q0
        LDY #14
        JSR fputz
        LDY #4
        JSR fgv0
        LDA V0+1
        BNE pdv5
        JMP e_div
pdv5:   JSR v0ca
        LDA #<FIXM1
        STA CD
        LDA #>FIXM1
        STA CD+1
        LDA #<h_pow
        LDX #>h_pow
        JSR pcop
        LDY #10
        JSR fprv
pdw1:   LDY #2
        JSR fgv0
        LDX #V1
        LDY #4
        JSR fgetz
pdw2:   LDA V1+1                ; a as long as b?
        BEQ pdw3
        LDA V0+1
        BEQ pdw9
        JSR padv0
        JSR padv1
        JMP pdw2
pdw9:   LDX #RV
        LDY #2
        JSR fgetz
        JSR pstrip
        LDY #2
        JMP fprv
pdw3:   LDX #V0                 ; the next of the quotient
        LDY #2
        JSR fgetz
        JSR v0ca
        LDX #CD
        LDY #10
        JSR fgetz
        LDA #<h_times
        LDX #>h_times
        JSR pcop
        JSR rvca
        LDX #CD
        LDY #14
        JSR fgetz
        JSR cons
        LDY #14
        JSR fprv
        LDA #<FIXM1             ; V2 it negative
        STA CD
        LDA #>FIXM1
        STA CD+1
        LDA #<h_times
        LDX #>h_times
        JSR pcop
        LDX #V2
        JSR putrv
        .nil V3
        JSR padv0
        LDX #V1
        LDY #4
        JSR fgetz
        JSR padv1
pdw4:   LDA V0+1                ; a less b times that, without the first
        BEQ pdw7
        LDA V1+1
        BEQ pdw5
        LDX #V1
        JSR carx
        LDX #CA
        JSR putq
        LDX #V2
        JSR getcd
        LDA #<h_times
        LDX #>h_times
        JSR pcop
        JSR rvca
        LDX #V0
        JSR carx
        LDX #CD
        JSR putq
        LDA #<h_plus
        LDX #>h_plus
        JSR pcop
        JSR padv1
        JMP pdw6
pdw5:   LDX #V0
        JSR carx
        LDX #RV
        JSR putq
pdw6:   JSR v3add
        JSR padv0
        JMP pdw4
pdw7:   .movw V3,RV
        JSR nrev
        LDY #2
        JSR fprv
        JMP pdw1
padv0:  LDX #V0
        JSR cdrx
        LDX #V0
        JMP putq
padv1:  LDX #V1
        JSR cdrx
        LDX #V1
        JMP putq
; pnums: only numbers in the list V0? C set
pnums:  LDA V0+1
        BEQ pnm8
        LDX #V0
        JSR carx
        JSR nkind
        BCC pnm9
        JSR padv0
        JMP pnums
pnm8:   SEC
pnm9:   RTS
; pcont: V1 = what V1 and the list V0's numbers share
pcont:  LDA V0+1
        BEQ pnm9
        LDX #V0
        JSR carx
        LDX #NB
        JSR putq
        .movw V1,NA
        JSR nrgcd
        JSR rvv1
        JSR padv0
        JMP pcont
; pdprm: the frame's list Y over what its numbers share, the first positive
pdprm:  STY PCD
        LDX #V0
        JSR fgetz
        LDA V0+1
        BEQ pnm9
        LDA #FIX0
        STA V1
        LDA #0
        STA V1+1
        JSR pcont
        .movw V1,NA
        LDX #V0
        LDY PCD
        JSR fgetz
        LDX #V0
        JSR carx
        JSR nkind
        JSR sgnq
        BCC ppr1
        JSR nneg
        LDX #NA
        JSR putrv
ppr1:   JSR ninv
        JSR rvv1
        JSR pscal
        LDX #RV
        LDY PCD
        JMP fputz
; pscal: the numbers V0 times V1 -> RV
pscal:  .nil V3
psc1:   LDA V0+1
        BEQ psc9
        LDX #V0
        JSR carx
        LDX #NA
        JSR putq
        .movw V1,NB
        JSR nmul
        JSR v3add
        JSR padv0
        JMP psc1
psc9:   .movw V3,RV
        JMP nrev
; factor(e): a whole number: its primes, 2^2*3 (kept as it is on this
; line); a polynomial in x (factor(e, x), or the first name in e): the
; number in front, the powers of x, a factor for each rational root (p/q:
; p divides the constant, q the first coefficient; tried modulo 65536
; first, then divided out), the rest. factor([c0, c1, ...], x): from its
; coefficients. No polynomial: e. The frame: 0 x, 2 the coefficients, 4 the
; factors found, 6 the p, 8 the q left, 10 the p left, 12 p, 14 1/q
h_fac:  JSR al1
        JSR nkind
        BCS fctnum
        JMP fct1
fctself: JSR al1
        LDX #RV
        JSR putq
        RTS
fctnum:  CMP #K_FRAC
        BEQ fctself
        LDX #V2
        JSR putq
        LDX #NA
        JSR putq
        JSR nkind
        JSR sgnq
        LDA #0
        ROL
        STA HSG
        LDA V2+1
        BNE fctn0
        LDA V2
        CMP #FIX0
        BEQ fctself
fctn0:   LDA #254
        JSR primes
        LDA V3+1
        BEQ fctself              ; (1, -1)
        .nil V1
fctn1:   JSR v3car               ; a prime, how often
        LDX #V0
        JSR putq
        LDA #FIX0
        STA PCD
fctn2:   LDX #CMA
        JSR putq
        INC PCD
        INC PCD
        JSR v3next
        JSR car0
        LDX #CMB
        JSR putq
        JSR equal
        LDX #V0
        JSR getq
        BCS fctn2
        LDX #V0
        JSR getca
        LDA PCD
        CMP #FIX1
        BEQ fctn3
        STA CD
        LDA #0
        STA CD+1
        JSR cons2
        LDA #<s_pow
        LDX #>s_pow
        JSR headrv
        JSR rvca
fctn3:   LDX #V1
        JSR getcd
        JSR cons
        JSR rvv1
        LDA V3+1
        BNE fctn1
        LDA HSG
        BEQ fctn4
        LDA #<FIXM1
        LDX #>FIXM1
        JSR headrv
fctn4:   LDY #3
        LDA (RV),Y
        BNE fctn5
        JMP carrv
fctn5:   LDA #<s_times
        LDX #>s_times
        JMP headrv
fctsf:  JMP fctself
fct1:    LDX #V2
        JSR putq
        JSR al2
        LDA Q0+1
        BNE fct2
        LDX #V2                 ; no x given: the first name
        JSR getq
        JSR fvar
        BCC fctsf
        LDX #CD
        JSR putq
        LDX #V2
        JSR getca
        JSR cons2
        LDX #AL
        JSR putrv
fct2:    JSR al1
        LDA #<s_list
        LDY #>s_list
        JSR ishd
        BCC fct3
        JSR cdr0                ; a list: copied
        .nil MPK
        JSR lbut
        LDA RV+1
        BNE fct4
fct3:    JSR polal
        BEQ fctsf
fct4:    LDX #V2
        JSR putrv
        JSR al2
        LDX #Q0
        JSR pushz               ; 0
        LDX #V2
        JSR pushz               ; 2
        .nil Q0
        LDA #6                  ; 4-14
        STA PCD
fct5:    LDX #Q0
        JSR pushz
        DEC PCD
        BNE fct5
        LDA #16
        JSR frame
        LDA #FIX0
        STA PCD
fct6:    LDX #V2                 ; the powers of x
        JSR carx
        LDA Q0
        CMP #FIX0
        BNE fct7
        LDA Q0+1
        BNE fct7
        LDX #V2
        JSR cdrx
        LDA Q0+1
        BNE fct6a
        .movw V2,RV             ; (0)
        JSR carrv
        JMP fctout
fct6a:   LDX #V2
        JSR putq
        INC PCD
        INC PCD
        BNE fct6
fct7:    LDX #V2
        LDY #2
        JSR fputz
        LDA PCD
        CMP #FIX0
        BEQ fct8
        STA CD
        LDA #0
        STA CD+1
        LDX #CA
        TAY
        JSR fgetz
        LDA #<h_pow
        LDX #>h_pow
        JSR hcal2
        JSR fctadd
fct8:    LDA #$FF                ; the number in front (V0)
        STA NDG
        LDA #FIX0
        STA V0
        LDA #0
        STA V0+1
fct9:    LDA V2+1
        BEQ fct10
        INC NDG
        LDX #V2
        JSR carx
        JSR nkind
        BCS fct9a
        JMP fctrest              ; names in them: no more
fct9a:   LDX #V3
        JSR putq
        LDX #NB
        JSR putq
        .movw V0,NA
        JSR nrgcd
        JSR rvv0
        LDX #V2
        JSR cdrx
        LDX #V2
        JSR putq
        JMP fct9
fct10:   .movw V0,NA
        LDX #V3                 ; (the first coefficient's sign)
        JSR getq
        JSR nkind
        JSR sgnq
        BCC fct11
        JSR nneg
        LDX #NA
        JSR putrv
fct11:   .movw NA,RV
        JSR fctadd
        JSR ninv
        JSR rvv0
        .nil V3                 ; the others over it: whole numbers, the
        LDX #V2                 ;  first (highest) in front now
        LDY #2
        JSR fgetz
fct12:   LDA V2+1
        BEQ fct13
        LDX #V2
        JSR carx
        LDX #NA
        JSR putq
        .movw V0,NB
        JSR nmul
        JSR v3add
        LDX #V2
        JSR cdrx
        LDX #V2
        JSR putq
        JMP fct12
fct13:   LDX #V3
        LDY #2
        JSR fputz
        LDA NDG
        CMP #2
        BCS fct14
        JMP fctrev
fct14:   LDX #V3                 ; the first and the last coefficient's
        JSR carx                ;  divisors
        LDX #NA
        JSR putq
        JSR divis
        JSR nrev                ; (1 first: p/q in lowest terms before 2p/2q)
        LDX #RV
        LDY #8
        JSR fputz
        LDX #Q0
        LDY #2
        JSR fgetz
fct15:   LDX #V3
        JSR putq
        JSR cdr0
        LDA Q0+1
        BNE fct15
        JSR v3car
        LDX #NA
        JSR putq
        JSR divis
        LDX #RV
        LDY #6
        JSR fputz
        JSR lowc
fctq1:   LDX #V0                 ; each q
        LDY #8
        JSR fgetz
        LDA V0+1
        BNE fctq2
        JMP fctrev
fctq2:   LDX #V1
        LDY #6
        JSR fgetz
        LDX #V1
        LDY #10
        JSR fputz
fctp1:   LDX #V1                 ; each p
        LDY #10
        JSR fgetz
        LDA V1+1
        BNE fctp2
        LDX #V0
        JSR cdrx
        LDX #Q0
        LDY #8
        JSR fputz
        JMP fctq1
fctp2:   JSR lowpq
        LDA #0
        STA HSG
fcts1:   JSR filt                ; p/q, then -p/q
        BNE fcts2
        JSR fctdiv
        BCS fctfnd
        JSR lowc                ; (it was not: the registers again)
        LDX #V0
        LDY #8
        JSR fgetz
        LDX #V1
        LDY #10
        JSR fgetz
        JSR lowpq
fcts2:   LDA HSG
        EOR #$80
        STA HSG
        BMI fcts1
        LDX #V1
        JSR cdrx
        LDX #Q0
        LDY #10
        JSR fputz
        JMP fctp1
fctfnd:  .movw V3,RV             ; a root: the coefficients left, q*x-p
        JSR nrev
        LDX #RV
        LDY #2
        JSR fputz
        LDX #NA
        LDY #12
        JSR fgetz
        JSR nneg
        LDX #RV
        JSR pushz
        LDX #NA
        LDY #14
        JSR fgetz
        JSR ninv
        JSR rvcd
        LDX #CA
        JSR popz
        JSR cons2
        LDX #V2
        JSR putrv
        JSR polyx
        JSR fctadd
        DEC NDG
        LDA NDG
        CMP #2
        BCC fctrev
        JSR lowc
        LDX #V0
        LDY #8
        JSR fgetz
        JMP fctp1                ; (the same once more)
fctrev:  LDX #RV                 ; what is left
        LDY #2
        JSR fgetz
        JSR nrev
        LDX #V2
        JSR putrv
        JMP fctre1
fctrest: LDX #V2
        LDY #2
        JSR fgetz
fctre1:  JSR polyx
        JSR fctadd
        LDX #AL
        LDY #4
        JSR fgetz
        JSR h_times
fctout:  LDA #16
        JMP fdrop
; fctadd: RV one more factor
fctadd:  JSR rvca
        LDX #CD
        LDY #4
        JSR fgetz
        JSR cons
        LDX #RV
        LDY #4
        JMP fputz
v3add:  JSR rvca                ; RV onto the list V3
        LDX #V3
        JSR getcd
        JSR cons
        LDX #V3
        JMP putrv
; fctdiv: the polynomial over (x - p/q), p and q the cars of V1 and V0, p
; negative with HSG: C set: it goes, V3 the coefficients (the constant
; first), over q
fctdiv:  LDX #V1
        JSR carx
        LDX #NA
        JSR putq
        LDA HSG
        BPL fctd1
        JSR nneg
        LDX #NA
        JSR putrv
fctd1:   LDX #NA
        LDY #12
        JSR fputz
        LDX #V0
        JSR carx
        LDX #NA
        JSR putq
        JSR ninv
        LDX #RV
        LDY #14
        JSR fputz
        LDX #V2
        LDY #2
        JSR fgetz
        .nil V3
        LDA #FIX0
        STA NB
        LDA #0
        STA NB+1
fctd2:   LDX #NA                 ; the next: c + p*(the last)
        LDY #12
        JSR fgetz
        JSR nmul
        LDX #NA
        JSR putrv
        LDX #V2
        JSR carx
        LDX #NB
        JSR putq
        JSR nadd
        LDX #NA
        JSR putrv
        LDX #V2
        JSR cdrx
        LDX #V2
        JSR putq
        LDA V2+1
        BEQ fctd3
        LDX #NB
        LDY #14
        JSR fgetz
        JSR nmul
        LDX #NB
        JSR putrv
        JSR v3add
        JMP fctd2
fctd3:   LDA RV+1                ; the remainder 0?
        BNE fctd4
        LDA RV
        CMP #FIX0
        BNE fctd4
        SEC
        RTS
fctd4:   CLC
        RTS
; lowc: the coefficients (the frame's 2) modulo 65536 into register 3's
; page (low $300 on, high $380 on)
lowc:   LDX #V2
        LDY #2
        JSR fgetz
        LDA #0
        STA PCD
lwc1:   LDA V2+1
        BEQ lwc9
        LDX #V2
        JSR carx
        JSR low16
        LDX PCD
        LDA T0
        STA DPG+$300,X
        LDA T1
        STA DPG+$380,X
        INC PCD
        LDX #V2
        JSR cdrx
        LDX #V2
        JSR putq
        JMP lwc1
lwc9:   RTS
; lowpq: FLP, FLQ = the cars of V1, V0 modulo 65536
lowpq:  LDX #V1
        JSR carx
        JSR low16
        LDA T0
        STA FLP
        LDA T1
        STA FLP+1
        LDX #V0
        JSR carx
        JSR low16
        LDA T0
        STA FLQ
        LDA T1
        STA FLQ+1
        RTS
; low16: the whole number Q0 modulo 65536 -> T0, T1
low16:  LDA #0
        JSR rload
        LDA DPG
        STA T0
        LDA DPG+1
        STA T1
        LDA RS+0
        BPL lwc9
        SEC
        LDA #0
        SBC T0
        STA T0
        LDA #0
        SBC T1
        STA T1
        RTS
;@HOT
; filt: q^n times the polynomial at p/q (-p/q with HSG), modulo 65536: 0?
; Z set
filt:   LDA DPG+$300
        STA FLA
        LDA DPG+$380
        STA FLA+1
        LDA #1
        STA FLW
        LDA #0
        STA FLW+1
        TAX
flt1:   INX
        LDA FLW                 ; w = w*q
        STA MMA
        LDA FLW+1
        STA MMA+1
        LDA FLQ
        STA MMB
        LDA FLQ+1
        STA MMB+1
        JSR m16
        LDA MMC
        STA FLW
        LDA MMC+1
        STA FLW+1
        LDA FLA                 ; a*p
        STA MMA
        LDA FLA+1
        STA MMA+1
        LDA FLP
        STA MMB
        LDA FLP+1
        STA MMB+1
        JSR m16
        LDA MMC
        STA FLA
        LDA MMC+1
        STA FLA+1
        LDA DPG+$300,X          ; c*w
        STA MMA
        LDA DPG+$380,X
        STA MMA+1
        LDA FLW
        STA MMB
        LDA FLW+1
        STA MMB+1
        JSR m16
        BIT HSG
        BMI flt2
        CLC
        LDA MMC
        ADC FLA
        STA FLA
        LDA MMC+1
        ADC FLA+1
        STA FLA+1
        JMP flt3
flt2:   SEC
        LDA MMC
        SBC FLA
        STA FLA
        LDA MMC+1
        SBC FLA+1
        STA FLA+1
flt3:   CPX NDG
        BNE flt1
        LDA FLA
        ORA FLA+1
        RTS
; m16: MMC = MMA * MMB modulo 65536 (X kept)
m16:    LDA #0
        STA MMC
        STA MMC+1
m161:   LSR MMB+1
        ROR MMB
        BCC m162
        CLC
        LDA MMC
        ADC MMA
        STA MMC
        LDA MMC+1
        ADC MMA+1
        STA MMC+1
m162:   ASL MMA
        ROL MMA+1
        LDA MMB
        ORA MMB+1
        BNE m161
        RTS
;@COLD
; fvar: the first name in the expression Q0 (not a call's) -> Q0: C set
fvar:   JSR issym
        BCS fv9
        LDA Q0
        AND #3
        BNE fv8
fv1:    JSR cdr0
        LDA Q0+1
        BEQ fv8
        PHA
        LDA Q0
        PHA
        JSR car0
        JSR fvar
        PLA
        TAX
        PLA
        BCS fv9
        STX Q0
        STA Q0+1
        JMP fv1
fv8:    CLC
fv9:    RTS
; join(a, b, ...): one list of them, the lists among them opened
h_join: .movw AL,V0
        .nil V1
hjn1:   LDA V0+1
        BEQ hjn9
        LDX #V0
        JSR carx
        LDA #<s_list
        LDY #>s_list
        JSR ishd
        JSR tm0
        LDX #V2
        JSR putq
hjn2:   LDA V2+1
        BEQ hjn3
        LDX #V2
        JSR carx
        LDX #CA
        JSR putq
        LDX #V1
        JSR getcd
        JSR cons
        JSR rvv1
        LDX #V2
        JSR cdrx
        LDX #V2
        JSR putq
        JMP hjn2
hjn3:   LDX #V0
        JSR cdrx
        LDX #V0
        JSR putq
        JMP hjn1
hjn9:   .movw V1,RV
        JSR nrev
        LDA #<s_list
        LDX #>s_list
        JMP headrv
; sols(l): solve's answer: a list of one is it, of none ?NO REAL SOLUTION
h_sols: JSR h_join
        LDX #RV
        JSR cdrx
        LDA Q0+1
        BNE hsl1
        LDA #<m_nosol
        LDX #>m_nosol
        JMP error
hsl1:   LDX #Q2
        JSR putq
        JSR cdr0
        LDA Q0+1
        BNE hsl9
        LDX #Q2
        JSR carx
        LDX #RV
        JSR putq
hsl9:   RTS

; ---------------- step 2: USE "NAME" ----------------
; (usef NAME) special: the file NAME (.ALJ added when it has no dot) on
; the drive ALJABR64 came from, through the file API (f_call: xdos64's
; library or the stub), a line at a time (f_read up to RETURN), each as
; typed at the prompt (evbuf: results printed); the drive's error, or a
; line's (then IN LINE n), ends it and the USEs it is in. 3 deep: an FCB
; and a line buffer each
h_usef: LDA ULEV
        BNE huf0
        STA UQ                  ; (the outermost: IN LINE not said yet)
huf0:   CMP #3
        BCC huf1
        JMP e_oom
huf1:   LDA #1
        JSR nthfr
        LDY #SY_LEN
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
        JSR uname
        TYA
        JSR ufset
        STA URT
hufo:   JSR uopen
        CMP #0
        BEQ huf6
        PHA
        LDA ULEV
        JSR uclose
        PLA
        CMP #64                 ; (a USR file, as the disk's: ",U" too)
        BNE huf4b
        LDX URT
        BNE huf4b
        INC URT
        LDA ULEV
        JSR ufcb
        LDY #FC_NLEN
        LDA (Q2),Y
        TAX
        LDA #','
        STA UNAME,X
        LDA #'U'
        STA UNAME+1,X
        INX
        INX
        TXA
        STA (Q2),Y
        JMP hufo
huf4b:  JSR dosm
        JMP error
huf6:    LDA OPNF                ; the worksheet's OPEN: in place of the list
        BEQ huf6a
        LDA #0
        STA OPNF
        JSR clrall
        JSR setname
huf6a:  LDX ULEV
        LDA #0
        STA UEOF,X
        STA ULNL,X
        STA ULNH,X
        INC ULEV
        LDA RNUM
        STA UBAS+1,X
huf7:    JSR uline
        BCS huf9
        LDX ULEV
        INC ULNL-1,X
        BNE huf7a
        INC ULNH-1,X
huf7a:   LDA Q3
        STA RDP
        LDA Q3+1
        STA RDP+1
        JSR evbuf
        BCC huf7
        LDA UQ                  ; an error: IN LINE n (once)
        BNE huf8
        INC UQ
        LDA #<m_line
        LDX #>m_line
        JSR outstr
        LDX ULEV
        LDA ULNL-1,X
        STA T0
        LDA ULNH-1,X
        STA T1
        JSR pdec16
        LDA #13
        JSR outch
huf8:    DEC ULEV
        LDA ULEV
        JSR uclose
        JMP e_quiet
huf9:    DEC ULEV
        LDA ULEV
        JSR uclose
        LDA ULEV
        BNE huf9a
        STA UQ
huf9a:   LDA #0
        STA RV
        STA RV+1
        RTS
; uname: the name at Q1 (T4 characters) in UNAME, 0 at its end, Y its
; length: .ALJ added when it has no dot
uname:  LDY #0
        STY T5
huf2:    CPY T4
        BEQ huf3
        LDA (Q1),Y
        CMP #$C1                ; (A-Z typed shifted: the drive's)
        BCC huf2a
        AND #$7F
huf2a:   CMP #'.'
        BNE huf2b
        INC T5
huf2b:   STA UNAME,Y
        INY
        BNE huf2
huf3:    LDA T5
        BNE huf4
        LDX #0
huf3a:   LDA s_dalj,X
        STA UNAME,Y
        INY
        INX
        CPX #4
        BNE huf3a
huf4:   LDA #0
        STA UNAME,Y
        RTS
; ufset: the FCB of level ULEV for the name UNAME (A its length); A 0
ufset:  PHA
        LDA ULEV
        JSR ufcb
        PLA
        LDY #FC_NLEN
        STA (Q2),Y
        LDA ULEV
        CLC
        ADC #2
        LDY #FC_LFN
        STA (Q2),Y
        INY
        STA (Q2),Y              ; (FC_SA)
        INY
        LDA WDEV
        STA (Q2),Y              ; (FC_DEV)
        INY
        LDA #<UNAME
        STA (Q2),Y              ; (FC_NAME)
        INY
        LDA #>UNAME
        STA (Q2),Y
        LDY #FC_SRC
        LDA #0
        STA (Q2),Y
        RTS
; uopen: it opened: A the drive's answer (0 well)
uopen:  LDA ULEV
        JSR ufcb
        LDA Q2
        LDX Q2+1
        LDY #FN_OPEN
        JSR f_call
        LDA WDEV
        STA FA
        JMP rt_dst
; dosm: the drive's answer A as a message: A/X
dosm:   CMP #255
        BNE huf5
        LDA #<m_dev
        LDX #>m_dev
        RTS
huf5:    LDA #'?'                ; ?THE DRIVE'S MESSAGE
        STA UMSG
        LDX #3
        LDY #1
huf5a:   LDA DOSMSG,X
        BEQ huf5b
        CMP #','
        BEQ huf5b
        CMP #$41                ; (the drive's capitals)
        BCC huf5c
        ORA #$80
huf5c:  STA UMSG,Y
        INX
        INY
        CPY #30
        BNE huf5a
huf5b:   LDA #0
        STA UMSG,Y
        LDA #<UMSG
        LDX #>UMSG
        RTS
; ufcb: Q2 the FCB of level A, Q3 the line buffer (one: a line is done with
; when a USE in it runs, and FN_READ stops at its RETURN)
ufcb:   TAX
        LDA ufl,X
        STA Q2
        LDA ufh,X
        STA Q2+1
ulq3:   LDA #<ULB
        STA Q3
        LDA #>ULB
        STA Q3+1
        RTS
ufl:    .byte <FCBS,<FCBS+16,<FCBS+32
ufh:    .byte >FCBS,>FCBS+16,>FCBS+32
uclose: JSR ufcb
        LDA Q2
        LDX Q2+1
        LDY #FN_CLOSE
        JMP f_call
; uline: the innermost USE's next line in its buffer (Q3), 0 at its end:
; C clear; its end: C set
uline:  LDX ULEV
        DEX
        LDA UEOF,X
        BNE ul9
        TXA
        JSR ufcb
        LDY #FC_BUF
        LDA Q3
        STA (Q2),Y
        INY
        LDA Q3+1
        STA (Q2),Y
        LDY #FC_LEN
        LDA #98
        STA (Q2),Y
        INY
        LDA #0
        STA (Q2),Y
        INY
        LDA #13
        STA (Q2),Y              ; (FC_STOP)
        LDA Q2
        LDX Q2+1
        LDY #FN_READ
        JSR f_call
        BCC ul2
        LDY ULEV
        PHA
        LDA #1
        STA UEOF-1,Y
        PLA
        CMP #FE_EOF
        BNE ul9
        TXA
        BEQ ul9
ul2:    TXA                     ; (Q3 again: f_call may not keep it)
        TAY
        JSR ulq3
        TYA
        BEQ ul3
        DEY
        LDA (Q3),Y
        CMP #13
        BEQ ul3
        INY
ul3:    LDA #0
        STA (Q3),Y
        CLC
        RTS
ul9:    SEC
        RTS
s_dalj: .byte ".",$41,$4C,$4A
m_dev:  .byte p"?DEVICE NOT PRESENT",0

; ---------------- the printer (1D: as it would be typed) ----------------
; pv: PX through outch, in parentheses when its level is below PL.
; Levels: = 0, sums 1, products, negative numbers, fractions 2, powers 7,
; n! 8, the rest 9. Nothing allocated (numbers through the registers).
pv:     TSX
        CPX #STKMIN
        BCS pv0
        JMP e_oom
pv0:    JSR poll
        LDA TRP                 ; (trace: a pattern variable's value)
        BEQ pv0b
        LDA PX
        STA Q0
        LDA PX+1
        STA Q0+1
        JSR ispv
        BCC pv0b
        LDY #SY_VAL
        LDA (Q0),Y
        TAX
        INY
        LDA (Q0),Y
        BNE pv0a
        CPX #0
        BEQ pv0b
pv0a:   STA PX+1
        STX PX
pv0b:   JSR level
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
pv7:    JSR isrel
        BCC pv8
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
pv10:   LDX #PX
        JSR putq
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
level:  LDX #PX
        JSR getq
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
        LDX #PX
        JSR getq
        JSR isden
        BCS lv2a
        JSR ishalf
        BCS lv9a
        LDA #7
        RTS
lv9a:   LDA #9
        RTS
lv5:    CPX #>s_fact
        BNE lv6
        CMP #<s_fact
        BNE lv6
        LDA #8
        RTS
lv6:    JSR isrel
        BCC lv9
        LDA #0
        RTS
; isrel: A/X = s_eq, s_lt or s_gt? C set, PRC its character
isrel:  LDY #2
ir1:    CMP relsl,Y
        BNE ir2
        PHA
        TXA
        CMP relsh,Y
        BEQ ir3
        PLA
ir2:    DEY
        BPL ir1
        CLC
        RTS
ir3:    PLA
        LDA relch,Y
        STA PRC
        SEC
        RTS
relsl:  .byte <s_eq,<s_lt,<s_gt
relsh:  .byte >s_eq,>s_lt,>s_gt
relch:  .byte "=<>"

; isden: Q0 a power with a negative number for its exponent? C set (Q0
; kept)
isden:  JSR ispow
        BCC idn9
        LDA Q0
        PHA
        LDA Q0+1
        PHA
        JSR cdr0
        JSR cdr0
        JSR car0
        JSR nkind
        BCC idn7
        JSR sgnq
idn7:   PLA
        STA Q0+1
        PLA
        STA Q0
idn9:   RTS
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
; pnameu: as pname, the letters in capitals (an error's IN NAME)
pnameu: LDY #SY_LEN
        LDA (Q0),Y
        AND #$3F
        STA T4
        LDY #SY_NAME
pnu1:   DEC T4
        BMI pn9
        LDA (Q0),Y
        CMP #$41
        BCC pnu2
        CMP #$5B
        BCS pnu2
        ORA #$80
pnu2:   STY T5
        JSR outch
        LDY T5
        INY
        BNE pnu1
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
isneg:  LDX #PX
        JSR getq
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
pprodn: LDX #PX
        JSR cdrx
        LDX #PLST
        JSR putq
        JSR car0
        LDA #FIX1               ; the coefficient: the number first, or 1
        STA PCO
        LDA #0
        STA PCO+1
        JSR nkind
        BCC pr10
        LDX #PCO
        JSR putq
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
pr18:   LDX #PLST               ; the denominator: how many in it
        JSR popz
        LDX #PCO
        JSR popz
        LDX #PLST
        JSR pushz
        LDA #0
        STA T5
        JSR pcofr
        BNE prc2
        INC T5
prc2:   LDA PLST+1
        BEQ prc3
        JSR plnext
        JSR pxden
        BCC prc2
        INC T5
        BCS prc2
prc3:   LDA T5
        BNE prc4
        LDX #PLST
        JMP popz
prc4:   PHA                     ; / d, or /(d*...) for more than one
        LDA #'/'
        JSR outch
        PLA
        PHA
        CMP #2
        BCC prc5
        LDA #'('
        JSR outch
prc5:   LDA #1
        PHA
        JSR pcofr               ; the coefficient's denominator
        BNE pr19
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
        PLA
        LDA #0
        PHA
pr19:   LDX #PLST               ; the denominator's factors
        JSR popz
pr20:   LDA PLST+1
        BEQ pr29
        JSR plnext
        JSR pxden
        BCC pr20
        PLA
        BNE prs1
        LDA #'*'
        JSR outch
prs1:   LDA #0
        PHA
        LDX #PLST
        JSR pushz
        JSR pdenb
        LDX #PLST
        JSR popz
        JMP pr20
pr29:   PLA
        PLA
        CMP #2
        BCC prs9
        LDA #')'
        JMP outch
prs9:   RTS
; pcofr: the coefficient PCO a fraction? Z set (Q1 its cell)
pcofr:  LDX #PCO
        JSR getq
        JSR nkind
        CMP #K_FRAC
        RTS
; pxden: PX a power with a negative exponent? C set (isden's)
pxden:  LDX #PX
        JSR getq
        JMP isden
; pdenf: the power PX (a negative exponent -k) as / base[^k]
pdenf:  LDA #'/'
        JSR outch
pdenb:  LDX #PX
        JSR getq
        JSR ishalf
        BCS psqrt
        JSR pxargs1
        LDX #PLST
        JSR carx
        LDA #3                  ; -1: the base alone
        LDX Q0+1
        INX
        BNE pdn1
        LDX Q0
        INX
        BEQ pdn2
pdn1:   LDA #8
pdn2:   STA PL
        PHA
        JSR pvsave
        PLA
        CMP #3
        BEQ pdn9
        LDA #'^'
        JSR outch
        JSR plnext
        LDX #PX
        JSR getq
        JSR nkind
        CMP #K_FRAC
        PHP
        BNE pdn3
        LDA #'('
        JSR outch
pdn3:   LDA #1
        STA NEGF
        JSR pnumv
        PLP
        BNE pdn9
        LDA #')'
        JMP outch
pdn9:   RTS
; psqrt: the power PX as sqrt(base)
psqrt:  LDA #<m_sqrt
        LDX #>m_sqrt
        JSR outstr
        JSR pxargs1
        LDA #0
        STA PL
        JSR pv
        LDA #')'
        JMP outch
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
pw1:    JSR ishalf              ; b^(1/2): sqrt(b)
        BCS psqrt
pw2:    LDA PX
        STA Q0
        LDA PX+1
        STA Q0+1
        JSR cdr0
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
m_sqrt: .byte p"sqrt(",0
; ishalf: Q0 (a power) to the 1/2 or -1/2? C set (Q0 kept)
ishalf: LDA Q0
        PHA
        LDA Q0+1
        PHA
        JSR cdr0
        JSR cdr0
        JSR car0
        JSR nkind
        BCC ihf8
        CMP #K_FRAC
        BNE ihf8
        LDY #2
        LDA (Q1),Y
        STA Q0
        INY
        LDA (Q1),Y
        STA Q0+1
        LDY #1
        LDA (Q0),Y              ; (1: $0003, -1: $FFFF)
        BEQ ihf1
        DEY
        AND (Q0),Y
        CMP #$FF
        BNE ihf8
        BEQ ihf2
ihf1:   DEY
        LDA (Q0),Y
        CMP #FIX1
        BNE ihf8
ihf2:   LDY #2
        LDA (Q0),Y
        CMP #5
        BNE ihf8
        INY
        LDA (Q0),Y
        BNE ihf8
        PLA
        STA Q0+1
        PLA
        STA Q0
        SEC
        RTS
ihf8:   PLA
        STA Q0+1
        PLA
        STA Q0
        CLC
        RTS
; pfactv: n!
pfactv: JSR pxargs1
        LDA #8
        STA PL
        JSR pv
        LDA #'!'
        JMP outch
pxargs1:LDX #PX
        JSR cdrx
        LDX #PLST
        JSR putq
        JMP plnext
; peqv: a = b
peqv:   JSR pxargs1
        LDA #1
        STA PL
        JSR pvsave
        LDA PRC
        JSR outch
        JSR plnext
        LDA #1
        STA PL
        JMP pv

;@SHEET
; ---------------- the built-in symbols, the F keys, the variables ----------------
;@SYM s_plus + h_plus P
;@SYM s_times * h_times P
;@SYM s_pow ^ h_pow P
;@SYM s_sqrt sqrt h_sqrt P
;@SYM s_fact ! h_fact
;@SYM s_eq = 0
;@SYM s_lt < h_lt
;@SYM s_gt > h_gt
;@SYM s_asn := h_asn S
;@SYM s_rule rule h_rule S
;@SYM s_use use h_use S
;@SYM s_usef usefile h_usef S
;@SYM s_trace trace h_trace S
;@SYM s_list list 0
;@SYM s_gc gc h_gc
;@SYM s_time time h_time S
;@SYM s_if if 0
;@SYM s_true true 0
;@SYM s_false false 0
;@SYM s_none none 0
;@SYM s_on on 0
;@SYM s_off off 0
;@SYM s_rest ?_ 0
;@SYM s_free free h_free
;@SYM s_int integer h_int
;@SYM s_num number h_num
;@SYM s_steps steps h_steps
;@SYM s_rewr rewrite h_rewr
;@SYM s_dist distrib h_dist
;@SYM s_expd expand 0
;@SYM s_coef coeffs h_coef
;@SYM s_fac factor h_fac
;@SYM s_quo quo h_quo
;@SYM s_rem rem h_rem
;@SYM s_gcd gcd h_gcd
;@SYM s_rat ratio h_rat
;@SYM s_hold hold h_hold
;@SYM s_join join h_join
;@SYM s_sols sols h_sols
;@SYMEND

fkeys:  .word fk0,fk0,fk3,fk0,fk0,fk0,fk7,fk0
fk0:    .byte 0
fk3:    .byte 4,0              ; (edscrl)
fk7:    .byte p"help",13,0
shname: .byte "ALJABR.R64"
shname_end:
SHNLEN = shname_end-shname
;@TABLES

; variables (not in the file)
        .bss
BPLO   = MAPEND               ; a cell page's first mark byte (bitpos)
BPHI   = MAPEND+CELLPGS
RL:     .res 8                ; the registers' lengths
RS:     .res 8                ;  and signs ($80 negative)
GLIVE:  .res 2                ; the GC: the cells marked
NFREE:  .res 2                ;  how many
HP:     .res 2                ; the byte heap's top (HEAP0 up)
SYMB:   .res 2                ; the symbols' bottom (HEAPTOP down)
SYMHEAD: .res 2               ; the newest symbol
HCNT:   .res 1                ; the entries kept (HISTV)
RNUM:   .res 1                ;  the results numbered
RDK:    .res 1                ; the line read: its kind,
HASG:   .res 1                ;  the number it gives (#n :=, 0 none),
MLP:    .res 1                ;  where its text starts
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
; step 2
ITX:    .res 1                ; the factor iterators (itset, itnext)
ITP:    .res 4                ;  the list left, A's and B's
ITS:    .res 4                ;  a single factor still to give
FB:     .res 4                ;  the factor's base
FE:     .res 4                ;  and exponent
MCE:    .res 1                ; mcmp's
MTA:    .res 2                ; the two terms compared
MTB:    .res 2
SORTM:  .res 1                ; sortn: 0 a sum's order, 1 a product's
HPN:    .res 1                ; h_plus: the terms out
HM:     .res 1                ;  like terms collected
HSG:    .res 1                ;  a term without a number
HFL:    .res 1                ; h_times: bit 0 collected, bit 1 once more
HREL:   .res 1                ; h_lt, h_gt
FLM:    .res 1                ; primes: how far
FSI:    .res 1                ;  the step to the next divisor
PCD:    .res 1                ; polynomials: a power, a count
NDG:    .res 1                ;  the degree
MBASE:  .res 1                ; the match's first binding
UBT:    .res 1
MWP:    .res 2                ; the matcher's walks
MWE:    .res 2
MHD:    .res 2                ;  a sum's or product's head
MCNT:   .res 1
MPK:    .res 2                ;  the term picked
MEJ:    .res 2                ;  the expression's term tried
TRN:    .res 2                ; the rules' owner
NACT:   .res 1                ; the sets in use
NACT0:  .res 1                ;  at the line's start
ACTS:   .res 16               ;  (8, the newest last)
STEPS:  .res 2                ; the rules fired this line
STEPLIM: .res 2               ;  at most (steps(n))
PCF:    .res 1                ; 1: evaluating a pattern
TRP:    .res 1                ; 1: printing a right side (trace)
TRACE:  .res 1                ; trace on
ERRN:   .res 2                ; the error's IN NAME (0: none)
PRC:    .res 1                ; the printer's relation
ULEV:   .res 1                ; USE: how deep
UQ:     .res 1                ;  IN LINE said
UEOF:   .res 3                ;  the file ended
ULNL:   .res 3                ;  its line number
ULNH:   .res 3
FCBS:   .res 48               ;  the FCBs
ULB:    .res 100              ;  the line
UBAS:   .res 4                ;  how many results before each
URT:    .res 1                ;  ",U" tried
UNAME  = ULB                  ;  the name and .ALJ (the line that said USE is done with)
UMSG   = ULB+40               ;  ?THE DRIVE'S MESSAGE

;@SHEETBSS
;@INIT
; ===================================================================
; The start, run once: assembled apart by abuild.py to DPG, after the core
; in the file, the library's image behind it; overwritten when the first
; numbers are worked on.
; ===================================================================
cold:   JSR basout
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
        JSR imgload             ; the library (LIB.ALJ) first: it lies in the file
                                ;  where the start's variables (DEV, FNLEN) go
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
        LDA qu_zp+COUNT-QUIT_ZP_AT
        STA COUNT               ; (a name given, on /Dn's drive: BUF)
        LDA #0
        STA FNLEN
        JSR getargs
        LDA DEV
        STA WDEV
        JSR nmset
        JSR shstart             ; KEEP: the shell to go back to
        JSR gensq
        JSR gcgen
        LDA #0
        LDX #NVZ-1
co2:    LDY vzero,X             ; (the variables that start at 0)
        STY Q0
        LDY vzeroh,X
        STY Q0+1
        LDY #0
        STA (Q0),Y
        DEX
        BPL co2
        LDX #62                 ; the pointer: sprite 7, block 11
        LDA #0
wo1:    STA P2SPR,X
        DEX
        BPL wo1
        LDX #13
        LDY #39
wo2:    LDA arrow,X
        STA P2SPR,Y
        DEY
        DEY
        DEY
        DEX
        BPL wo2
        LDA #160                ; the pointer in the middle
        STA PXL
        LDA #100
        STA PY
        LDA #<1000
        STA STEPLIM
        LDA #>1000
        STA STEPLIM+1
        JSR clroot
        JSR gc                  ; no roots: every cell free
        CLC                     ; the library's cells: the first ones
        LDA GLIVE
        STA LIBEND
        LDA GLIVE+1
        ASL LIBEND
        ROL
        ASL LIBEND
        ROL
        ADC #>CELL0
        STA LIBEND+1
        LDY FNLEN
        BEQ co9
        LDA #0
wa1:    STA BUF,Y               ; its name for the worksheet's OPEN
        LDA FNAME-1,Y
        DEY
        BPL wa1
        JMP wsarg
co9:    JMP wsgo
arrow:  .byte $80,$C0,$E0,$F0,$F8,$FC,$FE,$FF,$F8,$D8,$8C,$0C,$06,$06
vzero:  .byte <HCNT,<RNUM,<NACT,<TRACE,<PCF,<TRP,<ERRN+1,<ULEV,<UBAS,<UQ,<WNL,<SEL,<TOP,<DIRTY,<BTF,<OPNF,<PXH,<PY+1,<MOLD,<JOYO,<CSL,<MS_SEEN,<WSM
vzeroh: .byte >HCNT,>RNUM,>NACT,>TRACE,>PCF,>TRP,>ERRN+1,>ULEV,>UBAS,>UQ,>WNL,>SEL,>TOP,>DIRTY,>BTF,>OPNF,>PXH,>PY+1,>MOLD,>JOYO,>CSL,>MS_SEEN,>WSM
NVZ    = 23
; ---------------- step 2: the library's heap image ----------------
; IMAGE (DPG's first pages, after the code in the file: overwritten once
; it is copied; abuild.py makes it: LIB.ALJ run in the simulator,
; the heap saved): the count of pieces (0: none), HP, SYMB, SYMHEAD (as
; they lie in the variables), then each piece: where it is, where it goes, its length; the
; pieces copied from the last to the first, each from its end down (every
; one goes higher than it lies). C set: loaded
imgload: LDA IMAGE
        BNE im1
        CLC
        RTS
im1:    STA T5
        LDA #<IMAGE+7           ; Q3: the last piece's entry
        STA Q3
        LDA #>IMAGE+7
        STA Q3+1
        LDX T5
im2:    DEX
        BEQ im3
        LDA Q3
        CLC
        ADC #6
        STA Q3
        BCC im2
        INC Q3+1
        BNE im2
im3:    LDY #0
        LDA (Q3),Y
        STA Q0
        INY
        LDA (Q3),Y
        STA Q0+1
        INY
        LDA (Q3),Y
        STA Q1
        INY
        LDA (Q3),Y
        STA Q1+1
        INY
        LDA (Q3),Y
        STA Q2
        INY
        LDA (Q3),Y
        STA Q2+1
        LDA Q0                  ; the ends
        CLC
        ADC Q2
        STA Q0
        LDA Q0+1
        ADC Q2+1
        STA Q0+1
        LDA Q1
        CLC
        ADC Q2
        STA Q1
        LDA Q1+1
        ADC Q2+1
        STA Q1+1
        LDY #0
im4:    LDA Q2
        ORA Q2+1
        BEQ im6
        LDA Q0
        BNE im4a
        DEC Q0+1
im4a:   DEC Q0
        LDA Q1
        BNE im4b
        DEC Q1+1
im4b:   DEC Q1
        LDA (Q0),Y
        STA (Q1),Y
        LDA Q2
        BNE im5
        DEC Q2+1
im5:    DEC Q2
        JMP im4
im6:    LDA Q3
        SEC
        SBC #6
        STA Q3
        BCS im7
        DEC Q3+1
im7:    DEC T5
        BNE im3
        LDX #5                  ; HP, SYMB, SYMHEAD
im8:    LDA IMAGE+1,X
        STA HP,X
        DEX
        BPL im8
        SEC
        RTS

; gensq: the squares' table: SQLO, SQHI (k) = (k-255)^2/4, k 0-765: a*b is
; the entry at a+b+255 less the one at 255-a+b
gensq:  LDA #0
        STA T0                  ; f
        STA T1
        STA T2                  ; k
        STA T3
        LDA #<SQLO+255          ; Q0, Q1 up from the middle
        STA Q0
        STA Q1
        LDA #>SQLO+255
        STA Q0+1
        LDA #>SQHI+255
        STA Q1+1
        LDY #0
gs1:    LDA T3                  ; below 255: at 255-k too
        BNE gs2
        LDA T2
        EOR #$FF
        TAX
        LDA T0
        STA SQLO,X
        LDA T1
        STA SQHI,X
gs2:    LDA T0
        STA (Q0),Y
        LDA T1
        STA (Q1),Y
        INC T2                  ; f += (k+1)/2
        BNE gs3
        INC T3
gs3:    LDA T3
        LSR
        LDA T2
        ROR
        CLC
        ADC T0
        STA T0
        BCC gs4
        INC T1
gs4:    INY
        BNE gs1
        INC Q0+1
        INC Q1+1
        LDA T3
        CMP #2
        BNE gs1
        RTS

; gcgen: bitpos's tables: the mark bytes of each cell page
gcgen:  LDA #<MARKB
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
