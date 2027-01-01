; ===================================================================
; RUN64 PROLOG (docs/languages/PROLOG.md): what stands between the languages' editor
; (../editor.asm) and Prolog itself, which is written in CLAY64 (*.clay;
; pbuild.py joins them). Short forms: ../snobol/sbuild.py's.
; ===================================================================
CURLINE = $21           ; the line an error names ($FFFF: none)
FREETOP = TOPMEM
MEM_UNDERBASIC = $A000  ; (the RAM under BASIC's ROM)
SRCTOP = MEM_UNDERBASIC+$1000   ; the source at most to here
LDBUF  = MEM_UNDERBASIC+$1000   ; LOAD's buffer (the stacks' place)
LDBUFN = TOPMEM-LDBUF
EDPAT  = LDBUF                  ; the editor's parts run here (../parts.py)
; the zero page from $23 is CLAY64's (prolog.clay)
;@CODE
plstart:
inctp:  INC TP
        BNE @1
        INC TP+1
@1:     RTS
; plinit: at every start; nmfix: after RUN/STOP + RESTORE
plinit:
nmfix:  LDA #14                 ; the small and capital letters
        JSR CHROUT
        LDA #1
        STA STALE
        LDA #0
        STA v_RUNS
        STA v_QBASE
        STA v_QBASE+1
        STA v_GCS
        STA v_GCS+1
        RTS
newline: SEC                    ; a new line, unless the cursor is on column 0
        JSR PLOT
        TYA
        BEQ @9
        LDA #13
        JMP CHROUT
@9:     RTS
synerr: .err "SYNTAX"
oom:    .err "OUT OF MEMORY"
; rerr: the editor's errors: the text after the JSR
rerr:   PLA
        TAY
        PLA
        TAX
        TYA
        CLC
        ADC #1
        BCC clay_fail
        INX
; clay_fail: ?TEXT (at A, X) IN 40; the stack back to the line typed
clay_fail:
        PHA
        TXA
        PHA
        LDA #0
        STA QTSW
        JSR newline
        LDA #'?'
        JSR CHROUT
        PLA
        TAX
        PLA
        JSR clay_msg
        JSR p_failed
        LDX CSP
        TXS
        SEC
        RTS
clay_msg:                       ; the text at A, X, to its 0; LASTC its last character
        STA Z0
        STX Z0+1
        LDY #0
@1:     LDA (Z0),Y
        BEQ @2
        STA LASTC
        JSR CHROUT
        INY
        BNE @1
@2:     RTS

; ---------------- the prompt's line ----------------
; repl: a line that is a command alone, else a question
repl:   LDY #0
        STY NLEN
@1:     LDA (TP),Y              ; the word, in capitals or small letters
        AND #$7F
        CMP #'A'
        BCC @2
        CMP #$5B
        BCS @2
        STA NAME,Y
        INY
        CPY #12
        BNE @1
@st:    JMP stat
@2:     LDA #0
        STA NAME,Y
        TYA
        BEQ @st
        STA NLEN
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
        STA KWF
        LDY NLEN
        DEY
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
        CMP #'0'
        BCC @st
        CMP #$3A
        BCC @5
        LDX #8                  ; (a word: LIST NAME)
        CMP #'A'
        BCC @st
@5:     TXA
        AND KWF
        BEQ @st
@ok:    CLC
        LDA TP
        ADC NLEN
        STA TP
        BCC @6
        INC TP+1
@6:     JSR next
        .movw KWH,Z0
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
@2:     CMP #'0'
        BCC @3
        CMP #$3A
        BCS @3
        STY TOKV
        STY TOKV+1
@n:     LDA (TP),Y
        SEC
        SBC #'0'
        BCC @e
        CMP #10
        BCS @e
        PHA
        LDX #3                  ; TOKV * 10: 2 times 5
        LDA TOKV
        STA Z1
        LDA TOKV+1
        STA Z1+1
        ASL TOKV
        ROL TOKV+1
        BCS @se
        ASL TOKV
        ROL TOKV+1
        BCS @se
        LDA TOKV
        ADC Z1
        STA TOKV
        LDA TOKV+1
        ADC Z1+1
        STA TOKV+1
        BCS @se
        ASL TOKV
        ROL TOKV+1
        BCS @se
        PLA
        ADC TOKV
        STA TOKV
        BCC @n1
        INC TOKV+1
@n1:    JSR inctp
        JMP @n
@e:     LDA #T_NUM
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
; svbuf: SAVE's buffer (LOAD's is the stacks' place)
svbuf:  .movi WRBUF,RBP
        .movi 254,RBN
        LDA #0
        STA RSTOP
        RTS
; stat: the line is a question
stat:   JSR p_question
        LDA #0
        STA QTSW
        CLC
        RTS
c_run:  LDA TOK
        CMP #T_STR
        BNE c_run0
        JSR takename
        LDA #1
        STA STALE
        JMP shrun
c_run0: JSR p_run
        LDA DEV
        STA FA
        JSR newline
        JMP cmdok
;@BSS
        .bss
; not in the file: the variables, then the source
WRBUF:  .res 254
KWH:    .res 2
KWF:    .res 1
NAME:   .res 16
NLEN:   .res 1
STRBUF: .res 81
STRLEN: .res 1
CSP:    .res 1
STALE:  .res 1                  ; 1: the program is to be read (it was changed)
LASTC:  .res 1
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
