; ===================================================================
; RUN64 ALJABR64 - the worksheet (docs/languages/ALJABR64.md, The worksheet), the
; start screen: the history as a list of numbered expressions, one
; highlighted, the commands (each makes a line for evbuf, the prompt's
; own), F3 to the > prompt and back. aljabr.asm's ;@SHEET is where this
; goes, its variables (after ;@SHEETBSS) at the end of aljabr.asm's.
;
; The screen is in the lowercase set, reversed (docs/GUI.md, Fonts): the
; ink is the background's colour, a cell's colour its paper. Everything is
; drawn through outch: OUTV wch (a cell), txo (the text at TXT, registers
; 4-7's pages, not used while something is printed) or CHROUT (the prompt, a file).
; Nothing here holds a value across an allocation but in the history.
; ===================================================================
C_INK  = 0            ; common/theme.inc's light colours
C_FRAME = 12
C_PAPER = 1
C_SEL  = 3
C_BTN  = 15
C_KEY  = 7
C_EDIT = 7
C_PTR  = 2
C_TITLE = 14
C_CLOSE = 7
LROW   = 3            ; the list's first row and the one after its last
LEND   = 20
LROWS  = LEND-LROW
XCOL   = 6            ; an expression's first column, the one after its last
XEND   = 38
XW     = XEND-XCOL
WHOLE  = 545          ; the highlighted one's cells at most (17 rows), one more
TXT    = DPG+$400
P2SPR  = $02C0        ; page 2's free bytes: the pointer's picture (docs/MEMORY.md)
SPRPTR = SCREEN+$3FF  ; sprite 7's
SCP    = SQ1          ; a row of the screen
CLP    = SQ2          ;  and its colours
TXP    = SQ3          ; where in TXT
K_EDIT1 = 1           ; keys made by a click: edit it, the line clicked
K_PICK = 2
LINEMAX = 88          ; a line's characters (BUF)

; ---------------- the texts ----------------
; txset: TXT empty, A/X the most it takes, cut there; txall: 1023, the rest
; dropped
txall:  LDA #0
        STA TXCUT
        LDA #$FF
        LDX #3
        BNE txs1
txset:  LDY #1
        STY TXCUT
txs1:   STA TXLIM
        TXA
        CLC
        ADC #>TXT
        STA TXLIM+1
txclr:  LDA #<TXT
        STA ARG
        LDA #>TXT
        STA ARG+1
        RTS
; outto: OUTV = A/X
totxt:  LDA #<txo
        LDX #>txo
        BNE outto
toscr:  LDA #<wch
        LDX #>wch
outto:  STA OUTV
        STX OUTV+1
        RTS
; txo: outch into TXT (RETURN a space); full: dropped, or (TXCUT) txval's
; printing ended there
txo:    STY WY
        CMP #13
        BNE to1
        LDA #32
to1:    LDY ARG
        CPY TXLIM
        BNE to2
        LDY ARG+1
        CPY TXLIM+1
        BEQ to9
to2:    LDY #0
        STA (ARG),Y
        INC ARG
        BNE to3
        INC ARG+1
to3:    LDY WY
        RTS
to9:    LDY TXCUT
        BEQ to3
        LDX ERRSP
        TXS
        LDA ERRESP
        STA ESP
        LDA ERRESP+1
        STA ESP+1
        RTS
; txval: the value Q0 as text at TXT, A/X its cells at most (an error, too
; deep, comes back here too: its message)
txval:  JSR txset
        LDX #PX
        JSR putq
        JSR totxt
        LDA #0
        STA PL
        LDA ESP
        STA ERRESP
        LDA ESP+1
        STA ERRESP+1
        LDA BSP
        STA BFL
        LDA NACT
        STA NACT0
        TSX
        STX ERRSP
        JMP pv
; wat: row A, column X
wat:    STX WX
        ASL
        ASL
        ASL
        STA SCP
        LDX #0
        STX SCP+1
        ASL
        ROL SCP+1
        ASL
        ROL SCP+1
        CLC
        ADC SCP
        STA SCP
        STA CLP
        LDA SCP+1
        ADC #>SCREEN
        STA SCP+1
        ADC #>COLOFF
        STA CLP+1
        RTS
; wch: outch into the next cell of the row (none past WLIM), paper WCOL
wch:    STY WY
        CMP #$40                ; PETSCII to the screen's code, reversed
        BCC wc2
        CMP #$60
        BCS wc1
        AND #$1F
        BCC wc2
wc1:    AND #$7F
wc2:    ORA #$80
        LDY WX
        CPY WLIM
        BCS wc3
        STA (SCP),Y
        LDA WCOL
        STA (CLP),Y
        INC WX
wc3:    LDY WY
        RTS
; wfill: spaces up to column A
wfill:  STA WTO
wf1:    LDA WX
        CMP WTO
        BCS wf9
        LDA #32
        JSR wch
        JMP wf1
wf9:    RTS
; wline: row A empty, paper X, from column 0 on again
wline:  STX WCOL
        LDX #0
        JSR wat
        JSR toscr
        LDA #40
        STA WLIM
        JSR wfill
        LDA #0
        STA WX
        RTS

; ---------------- the history's entries (HISTV: aljabr.asm, histadd) ----
; kind: entry X: A 0 a removed one, 1 a result, 2 a statement (Z as A),
; Q0 its pair (value . text); X kept
kind:   TXA
        ASL
        TAY
        LDA HISTV,Y
        STA Q0
        LDA HISTV+1,Y
        STA Q0+1
        BEQ kd9
        LDY #1
        DEY
        LDA (Q0),Y
        INY
        ORA (Q0),Y
        BNE kd1
        LDA #2
        RTS
kd1:    LDA #1
kd9:    RTS
; findnum: result number A -> X its entry, C set (Z clear when removed);
; C clear: none
findnum: STA T0
        LDX #0
        STX T1
fn1:    CPX HCNT
        BCS fn8
        JSR kind
        CMP #2
        BEQ fn2
        TAY
        INC T1
        LDA T1
        CMP T0
        BEQ fn9
fn2:    INX
        BNE fn1
fn8:    CLC
        RTS
fn9:    TYA
        SEC
        RTS
; pnum: entry X's number through outch
pnum:   STX T2
        LDX #0
        STX T1
        STX T0
nu1:    JSR kind
        CMP #2
        BEQ nu2
        INC T0
nu2:    CPX T2
        BEQ nu3
        INX
        BNE nu1
nu3:    JMP pdec16
; lastn: the last result there: A its entry's number, X the entry, C set
lastn:  LDX HCNT
ln1:    DEX
        CPX #$FF
        CLC
        BEQ ln9
        JSR kind
        CMP #1
        BNE ln1
        SEC
ln9:    RTS
; ldmade: entry X's text at TXT, MLEN its length
ldmade: JSR kind
        JSR cdr0
        LDA #4
        JSR rload
        LDY RL+4
lm1:    LDA TXT-1,Y             ; (mktext's spaces at its end)
        CMP #32
        BNE lm2
        DEY
        BNE lm1
lm2:    STY MLEN
        RTS
; outtxt: it through outch
outtxt: LDY #0
ox1:    CPY MLEN
        BCS ox9
        LDA TXT,Y
        JSR outch
        INY
        BNE ox1
ox9:    RTS
; wlist: the entries as an .ALJ's lines through outch: #2 := expand(#1)
wlist:  LDX #0
wl1:    STX WLS
        CPX HCNT
        BCS ox9
        JSR kind
        BEQ wl4
        CMP #2
        BEQ wl3
        LDA #'#'
        JSR outch
        LDX WLS
        JSR pnum
        LDA #<t_asn
        LDX #>t_asn
        JSR outstr
wl3:    LDA OUTV                ; its text, or its value (lost)
        PHA
        LDA OUTV+1
        PHA
        LDX WLS
        JSR lost
        PLA
        TAX
        PLA
        JSR outto
        JSR outtxt
        LDA #13
        JSR outch
wl4:    LDX WLS
        INX
        BNE wl1
; lost: entry X's text at TXT, MLEN: when an entry it was made from is no
; more, or comes after it, its value instead (so that the file can be read
; again); C set: that is too long for a line, or X is a statement
lost:   STX LOS
        JSR ldmade
        LDY #0
lo1:    CPY MLEN
        BCS lo8
        LDA TXT,Y
        INY
        CMP #'#'
        BNE lo1
        LDA #0                  ; its number
lo2:    STA LON
        LDA TXT,Y
        SEC
        SBC #'0'
        CMP #10
        BCS lo3
        STA T0
        LDA LON
        ASL
        ASL
        ADC LON
        ASL
        ADC T0
        INY
        BNE lo2
lo3:    STY LOY
        LDA LON
        JSR findnum
        BEQ lo5
        BCC lo5
        LDY LOY
        CPX LOS
        BCC lo1
lo5:    LDX LOS
        JSR kind
        CMP #2
        BEQ lo9
        JSR car0
        LDA #LINEMAX+1
        LDX #0
        JSR txval
        LDY ARG
        STY MLEN
        CPY #LINEMAX+1
        RTS
lo8:    CLC
lo9:    RTS
; clrall: a new worksheet: the list empty, the user's names, functions,
; rules and sets gone (the library's cells lie below LIBEND)
clrall: LDA #0
        STA HCNT
        STA RNUM
        STA SEL
        STA TOP
        STA DIRTY
        STA NACT
        STA NACT0
        STA WNL
        LDA SYMHEAD
        LDX SYMHEAD+1
ca1:    STA Q1
        STX Q1+1
        LDY #SY_VAL
        JSR caz
        LDY #SY_FN
        JSR calib
        BCC ca3
        LDY #SY_FN
        JSR caz
ca3:    LDY #SY_RUL             ; its rules, the newest first
        JSR calib
        BCC ca4
        LDY #2
        LDA (Q0),Y
        PHA
        INY
        LDA (Q0),Y
        LDY #SY_RUL+1
        STA (Q1),Y
        DEY
        PLA
        STA (Q1),Y
        JMP ca3
ca4:    LDY #SY_NEXT+1
        LDA (Q1),Y
        TAX
        DEY
        LDA (Q1),Y
        CPX #0
        BNE ca1
        RTS
caz:    LDA #0
        STA (Q1),Y
        INY
        STA (Q1),Y
        RTS
calib:  LDA (Q1),Y              ; the word Y of Q1 in Q0: C set: the user's
        STA Q0
        INY
        LDA (Q1),Y
        STA Q0+1
        LDA Q0
        CMP LIBEND
        LDA Q0+1
        SBC LIBEND+1
        RTS

; ---------------- the list on the screen ----------------
; etext: entry X as text at TXT up to ARG, DKIND its kind; Y 0: the cells
; of one row (and one more), 1: all that the screen holds
etext:  STY DTMP
        JSR kind
        STA DKIND
        CMP #2
        BNE et1
        JSR ldmade              ; a statement: its text
        STY ARG
        LDA #>TXT
        STA ARG+1
        RTS
et1:    JSR car0
        LDA #<XW+1
        LDX #0
        LDY DTMP
        BEQ et2
        LDA #<WHOLE
        LDX #>WHOLE
et2:    JMP txval
; dent: entry DSLOT from row DROW on: DROW the row after it
dent:   LDY #0
        LDX #C_PAPER
        LDA DSLOT
        CMP SEL
        BNE de1
        INY
        LDX #C_SEL
de1:    STX DCOL
        TAX
        JSR etext
de3:    LDA #<TXT
        STA TXP
        LDA #>TXT
        STA TXP+1
        LDA #1
        STA DFST
de4:    LDA DROW                ; a row: a space, the number, the cells
        LDX #C_PAPER
        JSR wline
        INC WX
        LDA DCOL
        STA WCOL
        LDA DFST
        BEQ de5
        LDA DKIND
        CMP #1
        BNE de5
        LDA #'#'
        JSR outch
        LDX DSLOT
        JSR pnum
de5:    LDA #XCOL
        JSR wfill
de6:    LDA TXP
        CMP ARG
        BNE de7
        LDA TXP+1
        CMP ARG+1
        BEQ de8
de7:    LDA WX
        CMP #XEND
        BCS de8
        LDY #0
        LDA (TXP),Y
        JSR outch
        INC TXP
        BNE de6
        INC TXP+1
        BNE de6
de8:    LDA WX
        SEC
        SBC #XCOL
        STA DLEN1
        LDA #XEND
        JSR wfill
        LDX DROW
        LDA DSLOT
        STA ROWE-LROW,X
        INC DROW
        LDA TXP                 ; all of it?
        CMP ARG
        BNE de9
        LDA TXP+1
        CMP ARG+1
        BEQ demade
de9:    LDA #0
        STA DFST
        LDA DCOL                ; more: the next row, or cut here
        CMP #C_SEL
        BNE decut
        LDA DROW
        CMP #LEND
        BCS by2
        JMP de4
by2:
decut:  LDA #XEND-2
        STA WX
        LDA #'.'
        JSR outch
        LDA #'.'
        JMP outch
; how it was made, at the right of a result's one row when it fits (and is
; not just what is shown)
demade: LDA DFST
        BEQ dm9
        LDX DKIND
        DEX
        BNE dm9
        LDX DSLOT
        JSR ldmade
        CPY DLEN1               ; (as long: the same, or near enough)
        BEQ dm9
dm3:    LDA MLEN
        CLC
        ADC DLEN1
        CMP #XW-2
        BCS dm9
        LDA #XEND
        SBC MLEN                ; (C clear: one less, a cell inside)
        STA WX
        JMP outtxt
dm9:    RTS
; fixtop: TOP so that the highlighted entry is whole on the screen, SELH
; the rows it takes
fixtop: LDX SEL
        LDA #1
        STA SELH
        CPX HCNT
        BCS dm9
        LDY #1
        JSR etext
        LDA ARG
        SEC
        SBC #<TXT+1
        STA T0
        LDA ARG+1
        SBC #>TXT+1
        LDX #5                  ; (its cells less 1) / 32 + 1
fx1:    LSR
        ROR T0
        DEX
        BNE fx1
        LDX T0
        INX
        CPX #LROWS+1
        BCC fx2
        LDX #LROWS
fx2:    STX SELH
        LDA TOP                 ; it fits from TOP on: stay
        LDX SEL
        CPX TOP
        BCC fx3
        STA T2
        LDA #LROWS
        SBC SELH
        JSR fx5
        BCS fx9
fx3:    LDA #0                  ; else half a screen above it
        STA T2
        LDA #LROWS
        SEC
        SBC SELH
        LSR
        JSR fx5
        LDX T1
        STX TOP
fx9:    RTS
fx5:    STA T0                  ; T1 the entry A rows above SEL, C set: that is
        LDX SEL                 ;  T2 (or it is nearer)
        STX T1
fx6:    CPX T2
        BEQ fx9
        DEX
        JSR kind
        BEQ fx6
        CLC
        DEC T0
        BMI fx9
        STX T1
        BPL fx6
; dlist: the whole list
dlist:  JSR fixtop
dlis1:  LDX #LROWS-1
        LDA #$FF
dl0:    STA ROWE,X
        DEX
        BPL dl0
        LDA #LROW
        STA DROW
        LDX TOP
wdl1:    STX DSLOT
        CPX HCNT
        BCS dl5
        JSR kind
        BEQ wdl2
        LDA DROW
        CMP #LEND
        BCS dl6
        JSR dent
wdl2:    LDX DSLOT
        INX
        BNE wdl1
dl4:    LDX #C_PAPER            ; the rows left: empty
        JSR wline
        INC DROW
dl5:    LDA DROW
        CMP #LEND
        BCC dl4
dl6:    LDA #C_BTN              ; more above, below: an arrow
        STA WCOL
        JSR toscr
        LDA TOP
        BEQ dl7
        LDA #LROW
        LDX #39
        JSR wat
        LDA #'^'
        JSR outch
dl7:    LDA DSLOT
        CMP HCNT
        BCS dl8
        LDA #LEND-1
        LDX #39
        JSR wat
        LDA #$D6                ; (V)
        JSR outch
dl8:    LDA HCNT
        BNE wdl9
        LDA #LROW+2
        LDX #C_PAPER
        JSR wline
        LDA #<t_hint
        LDX #>t_hint
        JMP outind
wdl9:    RTS
; outind: a space, then the text at A/X
outind: INC WX
        JMP outstr
; movesel: entry X highlighted
movesel: LDA SEL
        STA OLDSEL
        STX SEL
        LDA SELH
        PHA
        LDA TOP
        PHA
        JSR fixtop
        PLA
        TAY
        PLA
        CMP #1
        BEQ by8
by8a:   JMP dlis1
by8:
        CMP SELH
        BNE by8a
        CPY TOP
        BNE by8a
ms0:    LDX #LROW               ; both one row: the colours alone
wms1:    STX DROW
        LDA ROWE-LROW,X
        LDY #C_SEL
        CMP SEL
        BEQ ms2
        LDY #C_PAPER
        CMP OLDSEL
        BNE wms4
ms2:    STY DCOL
        TXA
        JSR wat
        LDA DCOL
        LDY #XEND-1
wms3:    STA (CLP),Y
        DEY
        BNE wms3
wms4:    LDX DROW
        INX
        CPX #LEND
        BNE wms1
        RTS

; ---------------- the bars ----------------
; dall: the title, the list, the status
dall:   JSR gc                  ; (so that the cells shown are right)
        JSR dtitle
        JMP dlist
dtitle: LDA #0
        LDX #C_CLOSE
        JSR wline
        LDA #'*'
        JSR outch
        LDA #C_TITLE
        STA WCOL
        LDA #<t_title
        LDX #>t_title
        JSR outstr
        LDA WNL
        BEQ dt2
        LDA #32
        JSR outch
        LDA #32
        JSR outch
        LDX #0
dt1:    CPX WNL
        BCS dt2
        LDA WNAME,X
        JSR outch
        INX
        BNE dt1
dt2:    LDA DIRTY
        BEQ dt3
        LDA #32
        JSR outch
        LDA #'*'
        JSR outch
dt3:    LDA #32
        JSR outch
dt4:    LDA #'='
        JSR outch
        LDA WX
        CMP #40
        BNE dt4
        RTS
; dbtns: the buttons of btab from offset A up to its $FF; the one with the
; focus (BTF) lit
dbtns:  PHA
        JSR toscr
        LDA #40
        STA WLIM
        LDY #0
        PLA
        TAX
db1:    STX BTX
        STY BTN
        LDA btab,X
        BMI db9
        PHA
        LDA btab+1,X
        TAX
        PLA
        JSR wat
        LDX BTX
        LDA #0
        SEC
        SBC btab+3,X            ; (-n: the key's first cell from here)
        STA BTK
        LDA btab+4,X
        STA BTL
        TXA
        CLC
        ADC #5
        STA BTX
db2:    LDX BTX
        LDA btab,X
        BEQ db5
        LDY #C_KEY
        LDX BTK
        CPX BTL
        BCC db4
        LDY #C_BTN
        LDX BTN
        CPX BTF
        BNE db4
        LDY #C_SEL
db4:    STY WCOL
        JSR outch
        INC BTK
        INC BTX
        BNE db2
db5:    LDX BTX
        INX
        LDY BTN
        INY
        BNE db1
db9:    RTS
; a button: its row and column, its key, where the key is in the text and
; how long, the text
btab:   .byte 21,1,$41,1,1,p" AUTHOR ",0
        .byte 21,10,$53,1,1,p" SIMPLIFY ",0
        .byte 21,21,$45,1,1,p" EXPAND ",0
        .byte 21,30,$46,1,1,p" FACTOR ",0
        .byte 23,1,$56,4,1,p" SOLVE ",0
        .byte 23,9,$44,1,1,p" DIFF ",0
        .byte 23,16,$49,1,1,p" INTEG ",0
        .byte 23,24,$42,3,1,p" SUBST ",0
        .byte 23,32,$86,1,2,p" F3 > ",0
        .byte 1,1,$AA,1,3,p" C=N NEW ",0
        .byte 1,11,$B9,1,3,p" C=O OPEN ",0
        .byte 1,22,$AE,1,3,p" C=S SAVE ",0
        .byte 1,33,$14,1,3,p" DEL ",0
NBTN   = 13
        .byte $FF
bquest: .byte 24,15,$59,1,1,p" YES ",0
        .byte 24,21,$4E,1,1,p" NO ",0
        .byte 24,26,$03,0,0,p" CANCEL ",0
bnone:  .byte $FF
; wmsg: the message A/X on the status line until a key; wmsgt: TXT's
wmsg:   PHA
        TXA
        PHA
        JSR wmrow
        PLA
        TAX
        PLA
        JMP outind
wmsgt:  LDA ARG
        STA MLEN
        JSR wmrow
        INC WX
        JMP outtxt
wmrow:  LDA #1
        STA MSGF
        LDA #24
        LDX #C_EDIT
        JMP wline
; wstat: the status: how the highlighted one was made, the cells free
wstat:  LDA #24
        LDX #C_PAPER
        JSR wline
        INC WX
        LDX SEL
        CPX HCNT
        BCS st5
        JSR kind
        BEQ st5
        CMP #2
        BEQ st3
        LDA #'#'
        JSR outch
        LDX SEL
        JSR pnum
        LDA #':'
        JSR outch
        LDA #32
        JSR outch
st3:    LDX SEL
        JSR ldmade
        LDA #28
        STA WLIM
        JSR outtxt
        LDA #40
        STA WLIM
st5:    LDA #29
        JSR wfill
ocells: LDA NFREE
        STA T0
        LDA NFREE+1
        STA T1
        JSR pdec16
        LDA #<t_cells
        LDX #>t_cells
        JMP outstr

; ---------------- the session ----------------
; wopen: the screen the worksheet's: its colours, the mouse, the bars
wopen:  LDA #$80
        STA WSM
        LDA #1                  ; (no cursor)
        STA BLNSW
        LDA #14
        JSR CHROUT
        LDA #C_INK
        STA PF_BG
        LDA #C_FRAME
        STA PF_BORDER
        LDA #11
        STA SPRPTR
        LDA #C_PTR
        STA VIC+$2E
        LDX #3
wo3:    LDY sprregs,X           ; its size, its place before the text
        LDA VIC,Y
        AND #$7F
        STA VIC,Y
        DEX
        BPL wo3
        JSR ms_on
        LDA #1
wo4:    PHA
        LDX #C_PAPER
        JSR wline
        PLA
        CLC
        ADC #1
        CMP #25
        BNE wo4
        LDA #0
        JSR dbtns
        JMP dall
sprregs: .byte $17,$1B,$1C,$1D
; wclose: the screen as it was found, the mouse off
wclose: LDA #0
        STA WSM
        JSR ptroff
        JSR ms_off
        LDX #5
wcl1:   LDY qu_regs,X
        LDA qu_vic,X
        STA VIC,Y
        DEX
        BPL wcl1
        LDA #147
        JSR CHROUT
        LDA #14
        JMP CHROUT
; wsgo: the worksheet (the start; F3, RUN/STOP, SHEET or RUN/STOP + RESTORE
; at the prompt)
wsgo:   LDX qu_sp
        TXS
        JSR wsin
wsl:    LDA #0                  ; the keys: every button of the main screen
        STA BTS
        LDA MSGF
        BNE ws1
        JSR wstat
ws1:    JSR getk
        LDX #0
        STX MSGF
        JSR dokey
        JMP wsl
; wsarg: the start with a file's name (Bench: NAME /R): opened
wsarg:  LDX qu_sp
        TXS
        JSR wsin
        JSR opnbuf
        JMP wsl
wsin:   JSR clroot
        LDA #0
        STA NMIRUN
        STA MSGF
        JMP wopen
; dokey: the key A's command
dokey:  LDX #0
        STX ATPR                ; (nmquit: on the worksheet now)
dk1:    LDY ktab,X
        BEQ dk9
        CMP ktab,X
        BEQ dk2
        INX
        INX
        INX
        BNE dk1
dk2:    LDA ktab+1,X
        STA Q0
        LDA ktab+2,X
        STA Q0+1
        JMP (Q0)
dk9:    RTS
ktab:   .byte $41
        .word k_auth
        .byte $53
        .word k_simp
        .byte $45
        .word k_exp
        .byte $46
        .word k_fac
        .byte $56
        .word k_solve
        .byte $44
        .word k_diff
        .byte $49
        .word k_int
        .byte $42
        .word k_subst
        .byte $86
        .word toprompt
        .byte $88
        .word k_help
        .byte $AA
        .word k_new
        .byte $B9
        .word k_open
        .byte $AE
        .word k_save
        .byte $14
        .word k_del
        .byte $94
        .word k_del
        .byte $AB
        .word k_quit
        .byte $03
        .word k_quit
        .byte $0D
        .word k_ret
        .byte K_EDIT1
        .word k_dbl
        .byte K_PICK
        .word k_pick
        .byte $11
        .word k_down
        .byte $91
        .word k_up
        .byte $1D
        .word k_right
        .byte $9D
        .word k_left
        .byte $13
        .word k_home
        .byte $89
        .word k_home
        .byte $93
        .word k_end
        .byte $8C
        .word k_end
        .byte $8A
        .word k_pgup
        .byte $8B
        .word k_pgdn
        .byte 0
; getk: the next key, or a click's -> A
getk:   JSR mspoll
        BCS gk9
        JSR GETIN
        CMP #0
        BEQ getk
gk9:    RTS

; ---------------- moving in the list ----------------
k_down: LDA #1
        BNE kdn0
k_pgdn: LDA #LROWS-1
        BNE kdn0
k_end:  LDA #0
kdn0:   LDY #1
        BNE kmv
k_up:   LDA #1
        BNE kup0
k_pgup: LDA #LROWS-1
        BNE kup0
k_home: LDA #0
kup0:   LDY #$FF
kmv:    LDX SEL
        STX MVX
        JSR kmv1
mvdone: LDX MVX
        CPX SEL
        BEQ kmv9
        JMP movesel
; kmv1: MVX the Ath entry there is from X on (0, or fewer: the last one),
; Y 1 down, $FF up
kmv1:   STA MVN
        STY MVD
kmv2:   TXA
        CLC
        ADC MVD
        TAX
        CPX HCNT                ; (above the first: $FF)
        BCS kmv9
        JSR kind
        BEQ kmv2
        STX MVX
        DEC MVN
        BNE kmv2
kmv9:   RTS
k_pick: LDA CSL
        STA MVX
        JMP mvdone
; the buttons' focus: CRSR right and left (the joystick too)
k_right: LDX BTF
        INX
        CPX #NBTN
        BCC kr1
        LDX #0
kr1:    STX BTF
        LDA #0
        JMP dbtns
k_left: LDX BTF
        DEX
        BPL kr1
        LDX #NBTN-1
        BNE kr1
; RETURN: the lit button; on AUTHOR the highlighted one to edit
k_ret:  LDY BTF
        BEQ k_edit
        LDX #0
krt1:   LDA btab+5,X            ; the Yth button's key
        INX
        CMP #0
        BNE krt1
        TXA                     ; (X + 5: the next one)
        CLC
        ADC #5
        TAX
        DEY
        BNE krt1
        LDA btab+2,X
        JMP dokey

; ---------------- the commands ----------------
k_dbl:  JSR k_pick
k_edit: LDX SEL
        CPX HCNT
        BCS k_auth
        JSR kind
        BEQ k_auth
        CMP #2
        BNE ked1
        JSR ldmade
        LDX #>TXT
        BNE ked2
ked1:   JSR car0
        LDA #<LINEMAX+1
        LDX #0
        JSR txval
        LDY ARG
        CPY #LINEMAX+1
        BCC ked2
        LDA #<t_long
        LDX #>t_long
        JMP wmsg
ked2:   JSR txbuf
        JMP kau1
k_auth: LDA #0
        STA ASKL
kau1:   LDA #LINEMAX
        STA ASKM
        LDA #<t_auth
        LDX #>t_auth
        JSR ask
        BCS kau9
        LDA ASKL
        BEQ kau9
        JSR doline
        BCC kau9
        JSR getk                ; an error: read, then the line again
        JMP kau1
kau9:   LDA #0
        STA MSGF
        RTS
; txbuf: TXT's Y characters in BUF, ASKL
txbuf:  STY ASKL
        LDA #0
        STA BUF,Y
tb1:    DEY
        BMI tb9
        LDA TXT,Y
        STA BUF,Y
        JMP tb1
tb9:    RTS
; doline: BUF evaluated: C clear; C set: its error on the status line
doline: JSR busy
        JSR totxt
        JSR txall
        LDA #<BUF
        STA RDP
        LDA #>BUF
        STA RDP+1
        LDA #$80
        STA NMIRUN
        JSR evbuf
        LDA #0
        STA NMIRUN
        PHP
        LDA CINV+1              ; RUN/STOP + RESTORE: the screen again
        CMP #>ms_irq
        BNE dn1
        LDA CINV
        CMP #<ms_irq
        BEQ dn2
dn1:    JSR wopen
        LDA #<m_brk
        LDX #>m_brk
        JSR wmsg
        PLP
        RTS
dn2:    PLP
        PHP
        BCC dn3
        JSR wmsgt
dn3:    JSR dall
        PLP
        RTS
; busy: WORKING on the status line, the pointer away (the drive's bus)
busy:   JSR ptroff
        LDA #<t_work
        LDX #>t_work
        JSR wmsg
        LDA #0
        STA MSGF
        RTS
; the commands on the highlighted one: a text made of A's: # its number, ?
; the variable, ! the value (BUF)
k_simp: LDA #<t_simp-tmpl
        BNE docmd
k_exp:  LDA #<t_exp-tmpl
        BNE docmd
k_fac:  LDA #<t_fac-tmpl
docmd:  JSR isres
        BCC by12
        JMP ksu9
by12:
docm1:  JSR totxt
        JSR txall
        LDX TMX
dc1:    LDA tmpl,X
        BEQ dcm9
        INX
        STX TMX
        CMP #'?'
        BNE dc2
        LDA #<WVAR
        LDX #>WVAR
        JSR outstr
        JMP dc4
dc2:    CMP #'!'
        BNE dc3
        LDA #<BUF
        LDX #>BUF
        JSR outstr
        JMP dc4
dc3:    PHA
        JSR outch
        PLA
        CMP #'#'
        BNE dc4
        LDX SEL
        JSR pnum
dc4:    LDX TMX
        BNE dc1
dcm9:   LDY ARG
        CPY #LINEMAX+1
        BCC dcm8
        LDA #<t_long
        LDX #>t_long
        JMP wmsg
dcm8:   JSR txbuf
        JMP doline
; isres: TMX = A; the highlighted one a result: Q0 its value; else said so,
; C set
isres:  STA TMX
        LDX SEL
        CPX HCNT
        BCS ir8
        JSR kind
        CMP #1
        BNE ir8
        JSR car0
        CLC
        RTS
ir8:    LDA #<t_none
        LDX #>t_none
        JSR wmsg
        SEC
        RTS
k_solve: LDA #<t_solve-tmpl
        BNE kvar
k_int:  LDA #<t_int-tmpl
        BNE kvar
k_diff: LDA #<t_diff-tmpl
kvar:   JSR isres
        BCS ksu9
        JSR askvar
        BCS by14
        JMP docm1
by14:
        RTS
k_subst: LDA #<t_subst-tmpl
        JSR isres
        BCS ksu9
        JSR askvar
        BCS ksu9
        LDA #0
        STA ASKL
        LDA #<t_value
        LDX #>t_value
        JSR ask
        BCS ksu9
        LDA ASKL
        BEQ by16
        JMP docm1
by16:
ksu9:   RTS
; askvar: the variable of the expression Q0 in WVAR: the only one, or asked
; for (x, or the first, offered); C set: none, or cancelled
askvar: LDA #0
        STA NVAR
        JSR wvar
        LDA NVAR
        BNE av1
        LDA #<t_novar
        LDX #>t_novar
        JSR wmsg
        SEC
        RTS
av1:    LDA VBEST
        STA Q0
        LDA VBEST+1
        STA Q0+1
        JSR totxt
        JSR txall
        JSR pname
        LDY ARG
        JSR txbuf
        LDA NVAR
        CMP #2
        BCC av2
        LDA #30
        STA ASKM
        LDA #<t_var
        LDX #>t_var
        JSR ask
        BCS av9
        LDA ASKL
        BEQ av8
av2:    LDY ASKL
av3:    LDA BUF,Y
        STA WVAR,Y
        DEY
        BPL av3
        LDA #LINEMAX
        STA ASKM
        CLC
        RTS
av8:    SEC
av9:    RTS
; wvar: the names in Q0 but the functions': NVAR 0, 1, 2 more than one,
; VBEST the one to offer
wvar:   TSX
        CPX #STKMIN
        BCC wv9
        JSR nkind
        BCS wv9
        JSR issym
        BCS wv3
        LDA Q0+1
        BEQ wv9
wv1:    JSR cdr0
        LDA Q0+1
        BEQ wv9
        PHA
        LDA Q0
        PHA
        JSR car0
        JSR wvar
        PLA
        STA Q0
        PLA
        STA Q0+1
        JMP wv1
wv3:    LDA NVAR
        BEQ wv5
        LDA Q0                  ; another one?
        CMP VFST
        BNE wv4
        LDA Q0+1
        CMP VFST+1
        BEQ wv9
wv4:    LDA #2
        STA NVAR
        LDY #SY_LEN             ; x before the others
        LDA (Q0),Y
        AND #$3F
        CMP #1
        BNE wv9
        LDY #SY_NAME
        LDA (Q0),Y
        CMP #$58
        BEQ wv6
wv9:    RTS
wv5:    INC NVAR
        LDA Q0
        STA VFST
        LDA Q0+1
        STA VFST+1
wv6:    LDA Q0
        STA VBEST
        LDA Q0+1
        STA VBEST+1
        RTS
; k_del: the highlighted one away: a result's number stays taken (not while
; what was made from it could not be saved: lost), a statement's place
; closes (its definition stays)
k_del:  LDX SEL
        CPX HCNT
        BCC by3
        JMP kd_9
by3:
        JSR kind
        BEQ kd_9
        CMP #2
        BEQ kd_3
        TXA
        ASL
        TAY
        LDA HISTV+1,Y
        PHA
        LDA #0
        STA HISTV+1,Y
        TAX
kd_1:   STX WLS
        CPX HCNT
        BCS kd_2
        JSR kind
        BEQ kd_1a
        JSR lost
        BCS kd_8
kd_1a:  LDX WLS
        INX
        BNE kd_1
kd_2:   PLA
        JSR wmrow
        INC WX
        LDA #'#'
        JSR outch
        LDX SEL
        JSR pnum
        LDA #<t_gone
        LDX #>t_gone
        JSR outstr
        JMP kd_5
kd_8:   LDA SEL
        ASL
        TAY
        PLA
        STA HISTV+1,Y
        LDA #<t_used
        LDX #>t_used
        JMP wmsg
kd_3:   TXA
        ASL
        TAY
kd_4:   LDA HISTV+2,Y           ; (over the end: a page, the last's next)
        STA HISTV,Y
        INY
        BNE kd_4
        DEC HCNT
        DEC SEL
        LDA #<t_gone
        LDX #>t_gone
        JSR wmsg
kd_5:   LDA #$81
        STA DIRTY
        JSR nearsel
        JMP dall
kd_9:   RTS
; nearsel: SEL an entry there is: the next one, else the one before
nearsel: LDX SEL
        STX MVX
        LDA #1
        TAY
        JSR kmv1
        LDX MVX
        CPX SEL
        BNE ns8
        LDA #1
        LDY #$FF
        JSR kmv1
        LDX MVX
ns8:    STX SEL
ns9:    RTS

; ---------------- the files, new, quit, the prompt ----------------
k_new:  JSR asksave
        BCS ns9
        JSR clrall
        JMP dall
k_quit: JSR asksave
        BCS ns9
        JMP shquit
; asksave: unsaved changes: save them? C set: cancelled
asksave: LDA DIRTY
        BEQ as8
        JSR wmrow
        LDA #0
        STA MSGF
        LDA #<t_unsav
        LDX #>t_unsav
        JSR outind
        LDA BTF                 ; (no focus among these)
        PHA
        LDA #$80
        STA BTF
        LDA #<bquest-btab
        STA BTS
        JSR dbtns
        PLA
        STA BTF
as1:    JSR getk
        CMP #$59
        BEQ k_save
        CMP #$4E
        BEQ as8
        CMP #$03
        BEQ as9
        CMP #$5F
        BNE as1
as9:    SEC
        RTS
as8:    CLC
        RTS
; k_save: SAVE AS a name: C set: not saved
k_save: LDY #$FF                ; (the name it has)
sv1:    INY
        LDA WNAME,Y
        STA BUF,Y
        CPY WNL
        BNE sv1
        STY ASKL
        LDA #<t_save
        LDX #>t_save
        JSR askname
        BCS as9
        LDY ASKL
sv2:    DEY
        BMI sv4
        LDA BUF,Y
        LDX #NBAD-1
sv3:    CMP badchr,X
        BEQ sv3a
        DEX
        BPL sv3
        BMI sv2
sv3a:   LDA #<t_bad
        LDX #>t_bad
        JSR wmsg
        JMP as9
sv4:    JSR busy
        LDA #<BUF
        STA Q1
        LDA #>BUF
        STA Q1+1
        LDA ASKL
        STA T4
        JSR uname
        LDA WDEV
        STA FA
        JSR totxt               ; the old one scratched: S:NAME
        JSR txall
        LDA #<t_scr
        LDX #>t_scr
        JSR outstr
        JSR ounam
        LDA #0
        JSR txo
        LDA #<TXT
        STA PTR
        LDA #>TXT
        STA PTR+1
        JSR rt_dos
        CMP #20
        BCS sverr
        JSR txclr               ; then a new USR file: NAME,U,W
        JSR ounam
        LDA #<t_usrw
        LDX #>t_usrw
        JSR outstr
        LDY ARG
        TYA
        PHA
sv6:    LDA TXT-1,Y
        STA UNAME-1,Y
        DEY
        BNE sv6
        PLA
        JSR ufset
        JSR uopen
        CMP #0
        BNE svcls
        JSR io_slow             ; (a byte at a time: 1 MHz)
        LDX #2                  ; (ufset's file for level 0)
        JSR CHKOUT
        JSR toptr
        JSR wlist
        JSR CLRCHN
        JSR io_fast
        LDA #0
        JSR uclose
        LDA WDEV
        STA FA
        JSR rt_dst
        CMP #0
        BNE sverr
        JSR setname
        LDA #0
        STA DIRTY
        JSR dtitle
        LDA #<t_saved
        LDX #>t_saved
        JSR wmsg
        CLC
        RTS
svcls:  PHA
        LDA #0
        JSR uclose
        PLA
sverr:  JSR dosm
        JSR wmsg
        SEC
        RTS
ounam:  LDA #<UNAME
        LDX #>UNAME
        JMP outstr
badchr: .byte $22,"*?:,=@$/"
NBAD   = 9
; setname: the title's name = UNAME's up to a comma or its end
setname: LDY #0
sn1:    LDA UNAME,Y
        BEQ sn2
        CMP #','
        BEQ sn2
        STA WNAME,Y
        INY
        CPY #20
        BNE sn1
sn2:    STY WNL
        RTS
; k_open: a file in place of the list: use "NAME" with OPNF set (h_usef
; clears the list once the file is open, so one not found leaves it)
k_open: JSR asksave
        BCS kh9
        LDA #0
        STA ASKL
        LDA #<t_open
        LDX #>t_open
        JSR askname
        BCS kh9
opnbuf: JSR totxt               ; (the start: a name given to ALJABR64)
        JSR txall
        LDA #<t_use
        LDX #>t_use
        JSR outstr
        LDA #<BUF
        LDX #>BUF
        JSR outstr
        LDA #$22
        JSR outch
        LDY ARG
        JSR txbuf
        LDA #1
        STA OPNF
        JSR doline
        LDA #0
        STA OPNF
        BCC by18
        JMP ns9
by18:
        STA DIRTY
        STA TOP
        LDX #$FF                ; (its first entry highlighted)
        STX SEL
        JSR nearsel
        JMP dall
; askname: as ask, for a file's name (C set too when it is empty)
askname: LDY #20
        STY ASKM
        JSR ask
        BCS kh9
        LDA ASKL
        CMP #1
        BCC an8
        CLC
        RTS
an8:    SEC
kh9:    RTS
; toprompt: F3: the > prompt on the same history
toprompt: JSR topr
        JMP ready
k_help: JSR topr
        JMP c_help
topr:   JSR wclose
        JSR rt_prs
        .byte 13,p" RUN64 ALJABR64 V0.01",13
        .byte p" help  F3 or STOP: the worksheet",13,32,0
        JSR toptr
        JSR ocells
        LDA #13
        JMP outch
toptr:  LDA #<CHROUT
        LDX #>CHROUT
        JMP outto
; the prompt's LIST; its BYE: straight out, unless the worksheet was worked
; on and is not saved
c_list: JSR wlist
        JMP ready
c_bye:  BIT DIRTY
        BMI cb1
        JMP shquit
cb1:    LDX qu_sp
        TXS
        JSR wsin
        JSR k_quit
        JMP wsl

; ---------------- a line typed on the status line ----------------
; ask: the prompt A/X, BUF changed (ASKL its length, ASKM the most), 0 at
; its end: C clear: RETURN; C set: RUN/STOP or <-. CRSR left and right, HOME,
; DEL, typing inserts; longer than the row: it scrolls
ask:    STA ASKP
        STX ASKP+1
        LDA #<bnone-btab        ; (a click: nothing)
        STA BTS
        LDX ASKL
        STX ASKC
        LDA #0
        STA ASKO
ak1:    LDX ASKL
        LDA #0
        STA BUF,X
        JSR adraw
        JSR getk
        LDX ASKC
        CMP #13
        BEQ ak8
        CMP #3
        BEQ ak9
        CMP #$5F
        BEQ ak9
        CMP #$14
        BEQ akdel
        CMP #$1D
        BNE ak2
        CPX ASKL
        BCS ak1
        INC ASKC
        BNE ak1
ak2:    CMP #$9D
        BNE ak3
        TXA
        BEQ ak1
        DEC ASKC
        JMP ak1
ak3:    CMP #$13
        BNE ak4
        LDA #0
        STA ASKC
        BEQ ak1
ak4:    CMP #32
        BCC ak1
        CMP #$5F
        BCC ak5
        CMP #$C1
        BCC ak1
        CMP #$DB
        BCS ak1
ak5:    LDX ASKL                ; put in at the cursor
        CPX ASKM
        BCS ak1
        PHA
ak6:    CPX ASKC
        BEQ ak7
        LDA BUF-1,X
        STA BUF,X
        DEX
        BPL ak6
ak7:    PLA
        STA BUF,X
        INC ASKC
        INC ASKL
        BNE ak1
akdel:  TXA                     ; the one before it out
        BEQ ak1
akd1:   LDA BUF,X
        STA BUF-1,X
        INX
        CPX ASKL
        BCC akd1
        BEQ akd1
        DEC ASKC
        DEC ASKL
        JMP ak1
ak8:    CLC
        RTS
ak9:    LDA #0
        STA MSGF
        SEC
        RTS
adraw:  LDA #24
        LDX #C_EDIT
        JSR wline
        LDA ASKP
        LDX ASKP+1
        JSR outind
        LDA ASKC                ; the part shown: the cursor in it
        CMP ASKO
        BCS ad1
        STA ASKO
ad1:    SEC
        SBC ASKO
        CLC
        ADC WX
        SEC
        SBC #38
        BCC ad2
        CLC
        ADC ASKO
        STA ASKO
ad2:    LDX ASKO
ad3:    LDA #C_EDIT
        CPX ASKC
        BNE ad4
        LDA #C_SEL
ad4:    STA WCOL
        LDA #32
        CPX ASKL
        BCS ad5
        LDA BUF,X
        JSR outch
        INX
        BNE ad3
ad5:    JMP outch               ; (the cell after the end)

; ---------------- the mouse, the joystick ----------------
; mspoll: the pointer moved; C set: a click, A its key
mspoll: LDA MS_SEEN
        BNE by20
        JMP mp9
by20:
        SEI
        LDX MS_AX
        LDY MS_AY
        LDA #0
        STA MS_AX
        STA MS_AY
        LDA MS_HELD
        ORA MS_LAT
        STA MBTN
        LDA MS_HELD
        STA MS_LAT
        CLI
        STY T1
        TXA
        ORA T1
        BEQ mp5
        TXA
        LDX #0
        JSR axis
        LDA T1
        LDX #2
        JSR axis
        JSR ptron
mp5:    LDX MOLD
        LDA MBTN
        AND #$10
        STA MOLD
        BEQ mp9
        TXA
        BEQ click
mp9:    CLC
        RTS
; axis: X 0 across, 2 down: A more, kept on the screen
axis:   LDY #0
        ORA #0
        BPL ax1
        DEY
ax1:    CLC
        ADC PXL,X
        STA PXL,X
        TYA
        ADC PXH,X
        STA PXH,X
        BMI ax3
        LDA PXL,X
        CMP axl,X
        LDA PXH,X
        SBC axl+1,X
        BCC ax4
        LDA axl,X
        SBC #1
        STA PXL,X
        LDA axl+1,X
        BCS ax5
ax3:    LDA #0
        STA PXL,X
ax5:    STA PXH,X
ax4:    RTS
axl:    .word 256+63,200
ptron:  LDA PXL
        CLC
        ADC #24
        STA VIC+14
        LDA PXH
        ADC #0
        LSR
        LDA VIC+$10
        AND #$7F
        BCC wpt1
        ORA #$80
wpt1:    STA VIC+$10
        LDA PY
        CLC
        ADC #50
        STA VIC+15
        LDA VIC+$15
        ORA #$80
        STA VIC+$15
        RTS
ptroff: LDA VIC+$15
        AND #$7F
        STA VIC+$15
        RTS
; click: what is under the pointer (the buttons from BTS on; on the main
; screen the close box, the list, its arrows too)
click:  LDA PXH
        LSR
        LDA PXL
        ROR
        LSR
        LSR
        STA CX
        LDA PY
        LSR
        LSR
        LSR
        STA CY
        LDX BTS
        BNE ck3
        TAY
        BNE ck1
        LDA CX
        CMP #2
        BCS ck8
        LDA #$AB
        BNE ck7
ck1:    CPY #LROW
        BCC ck3
        CPY #LEND
        BCS ck3
        LDA CX
        CMP #39
        BNE ck2
        LDA #$8A                ; an arrow: a page
        CPY #LROW
        BEQ ck7
        LDA #$8B
        CPY #LEND-1
        BEQ ck7
        BNE ck8
ck2:    LDA ROWE-LROW,Y
        CMP #$FF
        BEQ ck8
        TAX
        LDA TIME+2
        TAY
        SEC
        SBC CLT
        STY CLT
        CPX CSL
        STX CSL
        BNE ck2a
        CMP #30                 ; twice on one: edit it
        LDA #K_EDIT1
        BCC ck7
ck2a:   LDA #K_PICK
ck7:    SEC
        RTS
ck8:    CLC
        RTS
ck3:    LDA btab,X              ; the buttons
        BMI ck8
        CMP CY
        PHP
        LDA btab+2,X
        STA CKEY
        LDA CX
        SEC
        SBC btab+1,X
        STA T0                  ; (how far into it)
        LDY #$FF
ck4:    INY
        LDA btab+5,X
        BEQ ck5
        INX
        BNE ck4
ck5:    TXA
        CLC
        ADC #6
        TAX
        PLP
        BNE ck3
        CPY T0
        BCC ck3
        BEQ ck3
        LDA CKEY
        BNE ck7
; joy: in ms_irq (the keyboard's lines high): the joystick in port 2, or
; port 1 until a mouse has moved, as the CRSR keys and RETURN
joy:    LDA CIA1_PRA
        LDX MS_SEEN
        BNE jy1
        AND CIA1_PRB
jy1:    EOR #$FF
        AND #$1F
        CMP JOYO
        STA JOYO
        BEQ jy2
        LDY #20
        BNE jy3
jy2:    AND #$0F                ; held: again (not fire)
        BEQ jy9
        DEC JOYD
        BNE jy9
        LDY #5
jy3:    STY JOYD
        LDX #0
        LDA JOYO
        BEQ jy9
jy4:    LSR
        BCS jy5
        INX
        BNE jy4
jy5:    LDA joyk,X
        LDX NDX
        CPX #4
        BCS jy9
        STA KEYD,X
        INC NDX
jy9:    RTS
joyk:   .byte $91,$11,$9D,$1D,13

; ---------------- the words ----------------
tmpl:   .byte 0
t_simp: .byte p"simplify(#)",0
t_exp:  .byte p"expand(#)",0
t_fac:  .byte p"factor(#)",0
t_solve: .byte p"solve(#,?)",0
t_diff: .byte p"diff(#,?)",0
t_int:  .byte p"integrate(#,?)",0
t_subst: .byte p"subst(#,?,!)",0
t_use:  .byte p"use ",$22,0
t_asn:  .byte p" := ",0
t_usrw: .byte ",U,W",0
t_scr:  .byte "S:",0
t_title: .byte p" ALJABR64 VV0.01",0
t_hint: .byte p"A TYPES ONE: x^2-5*x+6=0",0
t_cells: .byte p" CELLS",0
t_auth: .byte p"AUTHOR: ",0
t_var:  .byte p"VARIABLE: ",0
t_value: .byte p"VALUE: ",0
t_save: .byte p"SAVE AS: ",0
t_open: .byte p"OPEN: ",0
t_work: .byte p"WORKING...",0
        .byte "?"
t_long: .byte p"TOO LONG FOR A LINE",0
t_none: .byte p"NONE HIGHLIGHTED",0
t_novar: .byte p"NO VARIABLE IN IT",0
t_gone: .byte p" REMOVED",0
t_used: .byte p"A LONG ONE USES IT",0
t_unsav: .byte p"SAVE CHANGES?",0
t_saved: .byte p"SAVED",0
t_bad:  .byte p"NOT A FILE'S NAME",0
;@SHEETBSS
TXCUT:  .res 1                ; the worksheet (sheet.asm): TXT cut when full
TXLIM:  .res 2                ;  its end
WX:     .res 1                ; wch: the column,
WY:     .res 1                ;  Y kept,
WCOL:   .res 1                ;  the paper,
WLIM:   .res 1                ;  the last column's next
WTO:    .res 1
WSM:    .res 1                ; $80: the worksheet is on the screen
MSGF:   .res 1                ; 1: a message on the status line
SEL:    .res 1                ; the entry highlighted
OLDSEL: .res 1
SELH:   .res 1                ;  its rows
TOP:    .res 1                ; the first one shown
ROWE:   .res LROWS            ; each row's entry ($FF none)
DSLOT:  .res 1                ; the drawing's
DROW:   .res 1
DCOL:   .res 1
DKIND:  .res 1
DFST:   .res 1
DLEN1:  .res 1
DTMP:   .res 1
MLEN:   .res 1
WLS:    .res 1
MVN:    .res 1
MVX:    .res 1
LOS:    .res 1
LON:    .res 1
LOY:    .res 1
MVD:    .res 1
BTX:    .res 1                ; the buttons
BTN:    .res 1
BTK:    .res 1
BTL:    .res 1
BTF:    .res 1                ;  the one with the focus
BTS:    .res 1                ;  the first one a click finds
ATPR:   .res 1                ; 1: at the prompt, or just come from it (nmquit)
DIRTY:  .res 1                ; not saved: 1 by the prompt, $80 too here
WNAME:  .res 21               ; the file's name
WNL:    .res 1
WDEV:   .res 1                ;  its drive
OPNF:   .res 1                ; 1: USE is the worksheet's OPEN
LIBEND: .res 2                ; the library's cells' end
TMX:    .res 1
NVAR:   .res 1
VBEST:  .res 2
VFST:   .res 2
WVAR   = UMSG
ASKP:   .res 2                ; ask's
ASKL:   .res 1
ASKM:   .res 1
ASKC:   .res 1
ASKO:   .res 1
PXL:    .res 1                ; the pointer
PXH:    .res 1
PY:     .res 2
MBTN:   .res 1
MOLD:   .res 1
CX:     .res 1
CY:     .res 1
CKEY:   .res 1
CLT:    .res 1                ; the last click on the list
CSL:    .res 1
JOYO:   .res 1
JOYD:   .res 1
MS_OLD: .res 2                ; rt.asm's ms_irq's
MK_OLD: .res 2
MS_AX:  .res 1
MS_AY:  .res 1
MS_X:   .res 1
MS_Y:   .res 1
MS_PX:  .res 1
MS_PY:  .res 1
MS_T1:  .res 1
MS_T2:  .res 1
MS_SKIP: .res 1
MS_SEEN: .res 1
MS_HELD: .res 1
MS_LAT: .res 1
FNAME  = HISTV                 ; getargs' (the start's, over there)
FNLEN  = HISTV+$12
DEV    = HISTV+$13
RUNF   = HISTV+$14
GAD    = HISTV+$15
GAT    = HISTV+$16
