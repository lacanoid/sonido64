; ===================================================================
; RUN64 MASM64: an assembler and a small monitor (docs/languages/ASSEMBLER.md, step
; 1; masm/README.md). Behind the languages' editor (../editor.asm, by
; mbuild.py). RUN reads the source twice: the first pass finds the names,
; the second writes the bytes where they go and tells all the errors. One
; table of instructions (mbuild.py: mnames, mfirst, mops, mmodes) serves
; the assembler, D, A and Z.
; mbuild.py's short forms: @NAME a label local to the last full one,
; .soft "X" an error told (the statement goes on), .err "X" the statement
; given up (a : at the end: NAME follows), .prs "X" printed.
; ===================================================================

; ---------------- the lexer of the commands ----------------
; next: TOK the next token at TP: 0 the end, T_NUM (TOKV), T_ID (NAME),
; T_STR (STRBUF, STRLEN), else the character
inctp:  INC TP
        BNE @1
        INC TP+1
@1:     RTS
skip:   LDY #0                  ; A the next character that is no space; Y 0
@1:     LDA (TP),Y
        CMP #32
        BNE @2
        JSR inctp
        BNE @1
        BEQ @1
@2:     CMP #0
        RTS
isletter: CMP #$41              ; C set: a letter, A it unshifted
        BCC @9
        CMP #$5B
        BCC @8
        CMP #$61                ; ($61-$7A: ASCII's small ones, a text from
        BCC @9                  ;  a PC)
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
next:   JSR skip
        BNE @1
        STA TOK
        RTS
@1:     JSR isdig
        BCC @2
        LDA #T_NUM
        STA TOK
        LDX #10
        JSR number
        LDA VAL
        STA TOKV
        LDA VAL+1
        STA TOKV+1
        RTS
@2:     JSR isletter
        BCC @3
        JSR name
        LDX NLEN
        LDA #0
        STA NAME,X
        LDA #T_ID
        STA TOK
        RTS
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
synerr: JSR cerr
        .byte "SYNTAX",0
oom:    JSR cerr
        .byte "OUT OF MEMORY",0

; name: NAME, NLEN the name at TP (letters, digits, _), unshifted; longer
; than NMAX: NLEN past it
isname: JSR isletter            ; C set: a letter, a digit, _
        BCS @9
        CMP #$5F
        BEQ @9                  ; (C set by the CMP)
        JMP isdig
@9:     RTS
name:   LDX #0
@1:     LDY #0
        LDA (TP),Y
        JSR isname
        BCC @9
        CPX #NMAX
        BCS @2
        STA NAME,X
@2:     INX
        JSR inctp
        JMP @1
@9:     STX NLEN
        CPX #NMAX+1
        BCC @8
        LDX #NMAX
        STX NLEN
        SEC
@8:     RTS
; number: VAL the digits at TP, base X (2, 10, 16; 3 bytes). C clear: none.
; A number over $FFFF: V2 not 0
number: STX NBASE
        LDA #0
        STA VAL
        STA VAL+1
        STA VAL+2
        STA V2
        STA NDIG
@1:     LDY #0
        LDA (TP),Y
        JSR hexdig
        BCC @9
        CMP NBASE
        BCS @9
        PHA
        LDA VAL                 ; VAL * the base, by adding it up
        STA MD
        LDA VAL+1
        STA MD+1
        LDX NBASE
        DEX
@2:     CLC
        LDA VAL
        ADC MD
        STA VAL
        LDA VAL+1
        ADC MD+1
        STA VAL+1
        BCC @3
        STX V2
@3:     DEX
        BNE @2
        PLA
        CLC
        ADC VAL
        STA VAL
        BCC @4
        INC VAL+1
        BNE @4
        INC V2
@4:     INC NDIG
        JSR inctp
        JMP @1
@9:     LDA NDIG
        CMP #1
        RTS
hexdig: JSR isdig               ; C set: A the hex digit's value
        BCC @1
        SBC #'0'                ; (C set)
        SEC
        RTS
@1:     JSR isletter
        BCC @9
        CMP #'G'
        BCS @8
        SBC #$36                ; (C clear: A is 10)
        SEC
        RTS
@8:     CLC
@9:     RTS

; ---------------- errors ----------------
; serr: the text after the JSR told, ?TEXT IN 40 (at the prompt no line);
; only in the second pass, one a line, ten in all. A : last: NAME
serr:   PLA
        STA Z0
        PLA
        STA Z0+1
        LDA PASS
        CMP #2
        BNE @quiet
        LDA FINDF
        ORA LERR
        BNE @quiet
        INC LERR
        INC NERR
        LDA #0
        STA QTSW
        JSR crlf
        LDA #'?'
        JSR CHROUT
@1:     JSR @chr
        BEQ @3
        PHA
        JSR CHROUT
        PLA
        TAX
        BNE @1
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
        LDX INCF
        JSR prinf
@5:     LDA #13
        JSR CHROUT
        JMP @out
@quiet: JSR @chr
        BNE @quiet
@out:   LDA Z0+1
        PHA
        LDA Z0
        PHA
        RTS
@chr:   INC Z0
        BNE @c1
        INC Z0+1
@c1:    LDY #0
        LDA (Z0),Y
        RTS
prname: LDX #0
@1:     CPX NLEN
        BEQ @2
        LDA NAME,X
        JSR CHROUT              ; (X kept by CHROUT)
        INX
        CMP #'@'                ; (then its scope)
        BNE @1
        INX
        INX
        BNE @1
@2:     RTS
; crlf: a new line, unless the cursor is on column 0
crlf:   SEC
        JSR PLOT
        TYA
        BEQ @9
        LDA #13
        JMP CHROUT
@9:     RTS
; giveup: out of the statement (stmt's caller next)
giveup: LDX ASP
        TXS
        SEC
        RTS

; ---------------- names ----------------
; an entry, 7 bytes and the name: the next one of its chain (0: none), the
; flags (bit 7: its size was not known when it was given, bit 6: nor its
; value, bit 5: used, not given; bit 4: the table's; bits 0-1: the last pass
; that came to it), the length, the value
; (3 bytes). Down from SYMTOP; 32 chains by the letters' sum
symclr: LDA #0
        LDX #63
@1:     STA HEADS,X
        DEX
        BPL @1
        LDA #<SYMTOP
        STA SYMLO
        LDA #>SYMTOP
        STA SYMLO+1
        LDA #0
        STA RUNOK
        RTS
; symf: NAME looked for: C set, SP0 its entry; X its chain
symf:   LDA #0
        TAX
        CLC
@1:     ADC NAME,X
        INX
        CPX NLEN
        BCC @1                  ; (C set at the end only)
        AND #31
        ASL
        TAX
        LDA HEADS,X
        STA SP0
        LDA HEADS+1,X
        STA SP0+1
@2:     LDA SP0+1
        BEQ @no
.ifdef C128
        LDA NLEN                ; the chain in bank 1: on to one of this length
        STA FZLEN               ;  and first letter (fzch, in the zero page)
        LDA NAME
        STA FZLET
        STX CHX
        JSR FZCH
        LDX CHX
        LDA SP0+1
        BEQ @no
.endif
        LDY #3
        LDA (SP0),Y
        CMP NLEN
        BNE @4
        CLC
        ADC #7
        TAY
@3:     DEY
        CPY #7
        BCC @yes
        LDA (SP0),Y
        CMP NAME-7,Y
        BEQ @3
@4:     LDY #0
        LDA (SP0),Y
        PHA
        INY
        LDA (SP0),Y
        STA SP0+1
        PLA
        STA SP0
        JMP @2
@no:    CLC
        RTS
@yes:   SEC
        RTS
; symdef: NAME (kept in LNAME) is VAL; EFWD its flags. ISLAB $80: a label
symdef: JSR symf
        BCS symdef_old
        LDA EFWD
        AND #$C0
        ORA PASS
; symnew: NAME (its chain X: symf) with VAL and the flags A
symnew: STA SFL
@0:     LDA SYMLO               ; a new one: SYMLO down
        SEC
        SBC NLEN
        TAY
        LDA SYMLO+1
        SBC #0
        STA SP0+1
        TYA
        SEC
        SBC #7
        STA SP0
        BCS @1
        DEC SP0+1
@1:     LDA SP0+1
        CMP SYMLIM
        BCS @ok
        LDA TABIN               ; (the table's room, if it is there)
        BEQ symfull
        JSR tabdrop
        JMP @0
@ok:    STA SYMLO+1
        LDA SP0
        STA SYMLO
        LDY #0                  ; first in its chain
        LDA HEADS,X
        STA (SP0),Y
        INY
        LDA HEADS+1,X
        STA (SP0),Y
        LDA SP0
        STA HEADS,X
        LDA SP0+1
        STA HEADS+1,X
        LDY #3
        LDA NLEN
        STA (SP0),Y
        CLC
        ADC #7
        TAY
@2:     DEY
        CPY #7
        BCC @3
        LDA NAME-7,Y
        STA (SP0),Y
        BCS @2
@3:     LDA SFL
        LDY #2
        STA (SP0),Y
symset: LDY #4
        LDA VAL
        STA (SP0),Y
        INY
        LDA VAL+1
        STA (SP0),Y
        INY
        LDA VAL+2
        STA (SP0),Y
symrts: RTS
symfull: JSR cerr
        .byte "TOO MANY NAMES",0
symdef_old: LDY #2
        LDA (SP0),Y
        AND #3
        CMP PASS
        BNE @1
        .soft "NAME TWICE:"
        RTS
@1:     LDX PASS
        LDA (SP0),Y
        CPX #1
        BNE @0
        LDA EFWD
@0:     AND #$C0
        ORA PASS
        STA (SP0),Y
        BIT ISLAB               ; a label where the first pass had it?
        BPL symset
        LDY #4
        LDA (SP0),Y
        CMP VAL
        BNE @2
        INY
        LDA (SP0),Y
        CMP VAL+1
        BEQ symrts
@2:     LDA NERR                ; (after an error the lines may have moved)
        BNE symset
        .soft "NAMES GIVEN TOO LATE FOR:"
        JMP symset
; symunp: all entries as the first pass left them (the find pass)
symunp: LDA #1
; symstp: all entries as pass A left them (0: not come to)
symstp: STA SFL
        JSR ent0
@1:     JSR entend
        BCS symrts
        LDY #2
        LDA (SP0),Y
        AND #$F0
        ORA SFL
        STA (SP0),Y
        JSR entnxt
        JMP @1

; ---------------- sums ----------------
; expr: VAL (3 bytes, signed) from the text at TP. As in ca65: < > - first,
; then * / & ^ << >>, then + - |; brackets. EFWD bit 7: a name in it had
; not been given yet, so its size is not known (an address then takes two
; bytes), bit 6: nor its value
expr:   LDA #0
        STA EFWD
        STA NEST
expr1:  JSR term
@1:     JSR skip
        LDX #OP_ADD
        CMP #'+'
        BEQ @2
        LDX #OP_SUB
        CMP #'-'
        BEQ @2
        LDX #OP_OR
        CMP #'|'
        BEQ @2
        CMP #$DD                ; (| on the C64's keyboard: SHIFT and -)
        BNE @9
@2:     JSR pushop
        JSR term
        JSR pullop
        JMP @1
@9:     RTS
term:   JSR fact
@1:     JSR skip
        LDX #OP_MUL
        CMP #'*'
        BEQ @2
        LDX #OP_DIV
        CMP #'/'
        BEQ @2
        LDX #OP_AND
        CMP #'&'
        BEQ @2
        LDX #OP_XOR
        CMP #$5E
        BEQ @2
        LDX #OP_SHL
        CMP #'<'
        BEQ @3
        LDX #OP_SHR
        CMP #'>'
        BNE @9
@3:     INY
        CMP (TP),Y
        BNE @9
        JSR inctp
@2:     JSR pushop
        JSR fact
        JSR pullop
        JMP @1
@9:     RTS
; pushop: TP past the operator; X and VAL on the stack, below our return
pushop: PLA
        STA Z1
        PLA
        STA Z1+1
        LDA VAL
        PHA
        LDA VAL+1
        PHA
        LDA VAL+2
        PHA
        TXA
        PHA
        LDA Z1+1
        PHA
        LDA Z1
        PHA
        JMP inctp
; pullop: VAL = the left side (from the stack) op VAL
pullop: PLA
        STA Z1
        PLA
        STA Z1+1
        PLA
        TAX
        LDY #2
@1:     LDA VAL,Y               ; V2 the right side, VAL the left
        STA V2,Y
        PLA
        STA VAL,Y
        DEY
        BPL @1
        LDA Z1+1
        PHA
        LDA Z1
        PHA
        LDA optab+1,X
        PHA
        LDA optab,X
        PHA
        RTS
OP_ADD = 0
OP_SUB = 2
OP_OR  = 4
OP_MUL = 6
OP_DIV = 8
OP_AND = 10
OP_XOR = 12
OP_SHL = 14
OP_SHR = 16
optab:  .word o_add-1,o_sub-1,o_or-1,o_mul-1,o_div-1,o_and-1,o_xor-1,o_shl-1,o_shr-1
o_add:  CLC
        LDX #0
        LDY #3
@1:     LDA VAL,X
        ADC V2,X
        STA VAL,X
        INX
        DEY
        BNE @1
        RTS
o_sub:  SEC
        LDX #0
        LDY #3
@1:     LDA VAL,X
        SBC V2,X
        STA VAL,X
        INX
        DEY
        BNE @1
        RTS
o_or:   LDX #2
@1:     LDA VAL,X
        ORA V2,X
        STA VAL,X
        DEX
        BPL @1
        RTS
o_and:  LDX #2
@1:     LDA VAL,X
        AND V2,X
        STA VAL,X
        DEX
        BPL @1
        RTS
o_xor:  LDX #2
@1:     LDA VAL,X
        EOR V2,X
        STA VAL,X
        DEX
        BPL @1
        RTS
; the product's low 3 bytes (right for signed numbers too)
o_mul:  LDX #2
        LDA #0
@1:     LDY VAL,X
        STY MD,X                ; (MD, MD+1, MC)
        STA VAL,X
        DEX
        BPL @1
        LDX #24
@2:     ASL VAL
        ROL VAL+1
        ROL VAL+2
        ASL MD
        ROL MD+1
        ROL MC
        BCC @3
        TXA
        PHA
        JSR o_add
        PLA
        TAX
@3:     DEX
        BNE @2
        RTS
negval: SEC
        LDX #0
        LDY #3
@1:     LDA #0
        SBC VAL,X
        STA VAL,X
        INX
        DEY
        BNE @1
        RTS
negv2:  SEC
        LDX #0
        LDY #3
@1:     LDA #0
        SBC V2,X
        STA V2,X
        INX
        DEY
        BNE @1
        RTS
o_div:  LDA V2
        ORA V2+1
        ORA V2+2
        BNE @1
        BIT EFWD                ; (a name still to come: 0 for now)
        BVS @8
        .soft "DIVISION BY ZERO"
@8:     RTS
@1:     LDA VAL+2
        EOR V2+2
        PHA
        BIT VAL+2
        BPL @2
        JSR negval
@2:     BIT V2+2
        BPL @3
        JSR negv2
@3:     LDA #0
        STA MD
        STA MD+1
        STA MC
        LDX #24
@4:     ASL VAL
        ROL VAL+1
        ROL VAL+2
        ROL MD
        ROL MD+1
        ROL MC
        SEC
        LDA MD
        SBC V2
        TAY
        LDA MD+1
        SBC V2+1
        PHA
        LDA MC
        SBC V2+2
        BCC @5
        STA MC
        PLA
        STA MD+1
        STY MD
        INC VAL
        BCS @6
@5:     PLA
@6:     DEX
        BNE @4
        PLA
        BPL @9
        JSR negval
@9:     RTS
o_shl:  LDX V2
        BEQ @9
@1:     ASL VAL
        ROL VAL+1
        ROL VAL+2
        DEX
        BNE @1
@9:     RTS
o_shr:  LDX V2
        BEQ @9
@1:     LSR VAL+2
        ROR VAL+1
        ROR VAL
        DEX
        BNE @1
@9:     RTS

; fact: a number, a name, a character, *, or < > - and one, or (a sum)
fact:   JSR skip
        LDX #16
        CMP #'$'
        BEQ @num
        LDX #2
        CMP #'%'
        BEQ @num
        CMP #'*'
        BEQ @here
        CMP #'('
        BEQ @br
        CMP #'<'
        BEQ @un
        CMP #'>'
        BEQ @un
        CMP #'-'
        BEQ @un
        CMP #39
        BEQ @chr
        CMP #34
        BEQ @chr
        CMP #'@'
        BEQ @loc
        JSR isdig
        BCS @dec
        JSR isname
        BCC @none
        JMP symval
@none:  .err "A NUMBER OR A NAME IS MISSING"
@loc:   JSR locname
        JMP symv1
@here:  JSR inctp
        LDA PC
        STA VAL
        LDA PC+1
        STA VAL+1
        LDA #0
        STA VAL+2
        RTS
@dec:   LDX #10
        BNE @n1
@num:   JSR inctp               ; (X kept)
@n1:    JSR number
        BCC @none
        LDA V2
        BNE @big
        LDY #0                  ; (12AB: not a number)
        LDA (TP),Y
        JSR isname
        BCS @bad
        RTS
@big:   .err "NUMBER TOO BIG"
@bad:   .err "NOT A NUMBER"
@chr:   STA LXQ
        INY
        LDA (TP),Y
        BEQ @none
        STA VAL
        LDA #0
        STA VAL+1
        STA VAL+2
        JSR inctp
        JSR inctp
        LDY #0
        LDA (TP),Y              ; the quote after it may be left out
        CMP LXQ
        BNE @r
        JMP inctp
@r:     RTS
@br:    JSR deeper
        JSR expr1
        JSR skip
        CMP #')'
        BNE @nobr
        DEC NEST
        JMP inctp
@nobr:  .err ") IS MISSING"
@un:    PHA
        JSR deeper
        LDA EFWD
        PHA
        JSR fact
        DEC NEST
        PLA
        TAY
        PLA
        CMP #'-'
        BNE @u1
        JMP negval
@u1:    CMP #'>'
        BNE @u2
        LDX VAL+1
        STX VAL
@u2:    LDA #0
        STA VAL+1
        STA VAL+2
        TYA                     ; one byte, whatever is in it: its size known
        AND #$80
        STA V2
        LDA EFWD
        AND #$40
        ORA V2
        STA EFWD
        TYA
        AND #$40
        ORA EFWD
        STA EFWD
        RTS
deeper: INC NEST                ; (each level is some of the stack)
        LDA NEST
        CMP #7
        BCS @1
        JMP inctp
@1:     .err "TOO MANY BRACKETS"
; symval: VAL the name at TP
symval: JSR name
        BCC @1
        .err "NAME TOO LONG:"
symval_1:
symv1:  JSR symf
        BCC symval_no
        LDY #2
        LDA (SP0),Y
        TAX
        AND #$10
        BNE symval_3
        TXA
        AND #3
        CMP PASS
        BEQ symval_2
        LDA #$C0                ; given further on: in its own line's sum a
        STA EFWD                ;  name still further on? Then it has none yet
        TXA
        AND #$20
        BNE symval_un
        TXA
        AND #$40
        BEQ symval_3
        .soft "NOT KNOWN YET:"
        JMP symval_zero
symval_2: TXA
        AND #$C0
        ORA EFWD
        STA EFWD
symval_3: LDY #4
        LDA (SP0),Y
        STA VAL
        INY
        LDA (SP0),Y
        STA VAL+1
        INY
        LDA (SP0),Y
        STA VAL+2
        RTS
symval_no: LDA PASS             ; pass 1: wanted (symwant)
        CMP #1
        BNE symval_un
        LDA #0
        STA VAL
        STA VAL+1
        STA VAL+2
        LDA #$E0
        JSR symnew
        JMP symval_zero
symval_un: LDA MONF             ; the monitor: the table's?
        BEQ @1
        JSR tabfind
        BCS symval_r
@1:     .soft "NO SUCH NAME:"
symval_zero: LDA #$C0
        STA EFWD
        LDA #0
        STA VAL
        STA VAL+1
        STA VAL+2
symval_r: RTS

; ---------------- the bytes ----------------
; emb: the byte A at PC, PC on. The second pass writes it, where the
; program may be: from the source's end to the names, $C000-$CBFF,
; MEM_P2FREE. The monitor (MONF) writes anywhere but over MASM64. The find
; pass looks for FADR's line only
emb:    LDX PASS
        CPX #2
        BNE @p1
        LDX FINDF
        BNE @find
        LDX MONF
        BNE @mon
        LDX MAKEF
        BNE @make
        PHA
        JSR isfree
        PLA
        BCS @bad
        LDX ANY                 ; the first one: the start
        BNE @1
        INC ANY
        LDX PC
        STX RUNA
        STX PLO
        LDX PC+1
        STX RUNA+1
        STX PLO+1
@1:     LDY #0
        STA (PC),Y
        JSR @far
@next:  INC PC
        BNE @r
        INC PC+1
@r:     RTS
@p1:    LDX MAKEF               ; MAKE's first pass: how far it goes
        BEQ @next
        INC CNTB
        BNE @p2
        INC CNTB+1
@p2:    LDX ANY
        BNE @p4
        INC ANY
        LDX PC
        LDA PC+1
        LDY ORGF                ; no *= yet: the SYS line first
        BNE @p3
        INC HEADF
        LDX #<PRGSTART
        LDA #>PRGSTART
@p3:    STX PLO
        STA PLO+1
@p4:    JSR @far
        JMP @next
@make:  PHA                     ; its second: the window's bytes
        SEC
        LDA PC
        SBC WIN
        STA SP0
        LDA PC+1
        SBC WIN+1
        BCC @m1
        CMP #>WINN
        BCS @m1
        ADC #>WINAT
        STA SP0+1
        PLA
        LDY #0
        STA (SP0),Y
        BEQ @next
        BNE @next
@m1:    PLA
        JMP @next
@far:   LDX PC                  ; the lowest and the highest
        CPX PLO
        LDA PC+1
        SBC PLO+1
        BCS @2
        STX PLO
        LDA PC+1
        STA PLO+1
@2:     CPX PHI
        LDA PC+1
        SBC PHI+1
        BCC @r
        STX PHI
        LDA PC+1
        STA PHI+1
        RTS
@mon:   JSR mput
        JMP @next
@find:  LDX PC
        CPX FADR
        BNE @next
        LDX PC+1
        CPX FADR+1
        BNE @next
        LDX CURLINE
        STX FLINE
        LDX CURLINE+1
        STX FLINE+1
        LDX INCF
        STX FINC
        JMP @next
@bad:   LDA NOTF                ; (told once)
        BNE @next
        INC NOTF
        LDA PC+1
        JSR nhex0
        LDA PC
        JSR nhex1
        .soft "MEMORY IN USE:"
        JMP @next
; the address as NAME, for the message
nhex0:  LDX #'$'
        STX NAME
        LDX #1
        BNE nhex
nhex1:  LDX #3
nhex:   PHA
        LSR
        LSR
        LSR
        LSR
        JSR hexch
        STA NAME,X
        PLA
        AND #15
        JSR hexch
        STA NAME+1,X
        LDA #5
        STA NLEN
        RTS
hexch:  CMP #10
        BCC @1
        ADC #6
@1:     ADC #'0'
        RTS
; isfree: C clear: PC is where a program may be
isfree: LDX PC
        LDA PC+1
.ifdef C128
        CMP #$0C                ; $0C00-$0FFF, $1300-$1BFF
        BCC @no
        CMP #$10
        BCC @r
        CMP #$13
        BCC @no
        CMP #>PRGSTART
        BCC @r
        CPX FREELO
        SBC FREELO+1
        BCC @no
        LDA PC+1
        CMP #>PRGTOP
@r:     RTS
@no:    SEC
        RTS
.else
        CMP #>MEM_P2FREE
        BNE @1
        CPX #<MEM_P2FREE
        BCS @yes
        BCC @no
@1:     CMP #$C0
        BCC @2
        CMP #$CC
        RTS                     ; (C set: not)
@2:     CPX FREELO
        SBC FREELO+1
        BCC @no
        CPX SYMLO
        LDA PC+1
        SBC SYMLO+1
        BCS @r
        LDA PC+1                ; (the table's room: it goes)
        CMP SYMLIM
        BCS @yes
        CMP #>SRCTOP
        BCC @r
        JMP tabdrop
@r:     RTS
@no:    SEC
        RTS
@yes:   CLC
        RTS
.endif
emword: LDA VAL+1
        PHA
        LDA VAL
        JSR emb
        PLA
        JMP emb

; ---------------- a statement ----------------
; stmt: the text at TP. C set: given up (after an error)
stmt:   TSX
        STX ASP
        LDA #0
        STA LERR
        JSR skip
        BEQ @r
        CMP #$3B                ; ;
        BEQ @r
        CMP #'@'
        BEQ @local
        JSR isname
        BCS @name
@rest:  JSR stmt1               ; no name first
        JMP endst
@r:     CLC
        RTS
@local: JSR locname
        JMP @nm1
@name:  JSR isdig
        BCS @bad
        JSR name
        BCS @long
@nm1:   LDY #0
        LDA (TP),Y
        CMP #':'
        BEQ @colon
        JSR skip
        CMP #'='
        BEQ @equ
        JSR isop
        BCS @op
        JSR skip                ; a label alone: three letters want a : (a slip
        BEQ @one                ;  in an instruction: RTX)
        CMP #$3B
        BEQ @one
@two:   JSR @label
        JSR skip
        BEQ @r
        CMP #$3B
        BEQ @r
        CMP #'*'
        BEQ @rest
        CMP #'.'
        BEQ @rest
        JSR isletter
        BCC @what
        JSR keepnm
        JSR name
        JSR isop
        BCS @op
@what:  JSR backnm
        .err "NOT AN INSTRUCTION:"
@one:   LDA NLEN
        CMP #3
        BNE @two
        .err "NO INSTRUCTION; A LABEL NEEDS A : AFTER"
@op:    JSR instr
        JMP endst
@long:  .err "NAME TOO LONG:"
@bad:   .err "A NAME STARTS WITH A LETTER"
@colon: JSR inctp
        JSR skip
        CMP #'='                ; (NAME:=1)
        BEQ @equ
        JSR @label
        JSR skip
        BEQ @r
        CMP #$3B
        BEQ @r
        JSR isletter
        BCC @rest
        JSR name
        JSR isop
        BCS @op
        .err "NOT AN INSTRUCTION:"
@label: JSR noreg
        LDA PC
        STA VAL
        LDA PC+1
        STA VAL+1
        LDA #0
        STA VAL+2
        STA EFWD
        LDA #$80
        STA ISLAB
        JSR symdef
        JSR scopeup
        JMP keepnm
@equ:   JSR noreg
        JSR isop
        BCC @e1
        .err "AN INSTRUCTION'S NAME:"
@e1:    JSR keepnm
        JSR inctp
        JSR expr
        JSR backnm
        LDA #0
        STA ISLAB
        JSR symdef
        JSR scopeup
endst:  JSR skip
        BEQ @r
        CMP #$3B
        BEQ @r
        .err "TOO MUCH ON THE LINE"
@r:     CLC
        RTS
noreg:  LDA NLEN                ; A is the register
        CMP #1
        BNE @r
        LDA NAME
        CMP #'A'
        BNE @r
        .err "A IS THE REGISTER"
@r:     RTS
keepnm: LDX #NMAX
@1:     LDA NAME,X              ; (NLEN after it)
        STA LNAME,X
        DEX
        BPL @1
        RTS
backnm: LDX #NMAX
@1:     LDA LNAME,X
        STA NAME,X
        DEX
        BPL @1
        RTS
; stmt1: *= or a directive or an instruction at TP (A its first character)
stmt1:  CMP #'*'
        BEQ @org
        CMP #'.'
        BEQ @dir
        JSR isletter
        BCC @what
        JSR name
        JSR isop
        BCC @wh2
        JMP instr
@what:  .err "WHAT IS THIS?"
@wh2:   .err "NOT AN INSTRUCTION:"
@org:   JSR inctp
        JSR skip
        CMP #'='
        BNE @what
        JSR inctp
d_org:  JSR expr
        JSR known
        JSR ckword
        LDA VAL
        STA PC
        LDA VAL+1
        STA PC+1
        LDA #1
        STA ORGF
        RTS
stmt1_dir: JSR inctp
        JSR name
        LDX NLEN
        LDA #0
        STA NAME,X
        LDA #<dirtab
        STA Z0
        LDA #>dirtab
        STA Z0+1
        JSR lookup
        BCS @1
        .err "NO SUCH WORD:"
@1:     LDY #0
        LDA (Z0),Y
        STA KWH
        INY
        LDA (Z0),Y
        STA KWH+1
        INY
        LDA (Z0),Y              ; ($80: .SCREEN)
        STA SCRF
        JMP (KWH)
dirtab: .byte "BYTE",0
        .word d_byte
        .byte 0
        .byte "BYT",0
        .word d_byte
        .byte 0
        .byte "TEXT",0
        .word d_byte
        .byte 0
        .byte "SCREEN",0
        .word d_byte
        .byte $80
        .byte "WORD",0
        .word d_word
        .byte 0
        .byte "ORG",0
        .word d_org
        .byte 0
        .byte "RES",0
        .word d_res
        .byte 0
        .byte "INCLUDE",0
        .word d_incl
        .byte 0
        .byte 0
; known: the sum has its value in the first pass too
known:  BIT EFWD
        BVC @r
        .err "NAMES HERE MUST COME EARLIER"
@r:     RTS
; ckword, ckbyte: VAL -32768 to 65535, -128 to 255
ckword: LDA VAL+2
        BEQ @r
        CMP #$FF
        BNE @bad
        BIT VAL+1
        BMI @r
@bad:   .soft "MORE THAN 65535"
@r:     RTS
ckbyte: LDA VAL+2
        ORA VAL+1
        BEQ @r
        LDA VAL+2
        AND VAL+1
        CMP #$FF
        BNE @bad
        BIT VAL
        BMI @r
@bad:   .soft "MORE THAN A BYTE: USE < OR >"
@r:     RTS
d_byte: JSR skip
        CMP #34
        BEQ @str
@ex:    JSR expr
        JSR ckbyte
        LDA VAL
        JSR emb
@next:  JSR skip
        CMP #','
        BNE @r
        JSR inctp
        JMP d_byte
@r:     RTS
@str:   BIT SCRF                ; "A"+1: one character, and more of a sum
        BMI @s0
        LDY #1
        LDA (TP),Y
        BEQ @s0
        INY
        LDA (TP),Y
        CMP #34
        BNE @s0
@s1:    INY
        LDA (TP),Y
        BEQ @s0
        CMP #32
        BEQ @s1
        CMP #','
        BEQ @s0
        CMP #$3B
        BNE @ex
@s0:    JSR inctp
@1:     LDY #0
        LDA (TP),Y
        BEQ @open
        PHA
        JSR inctp
        PLA
        CMP #34
        BEQ @next
        BIT SCRF
        BPL @2
        JSR toscr
@2:     JSR emb
        JMP @1
@open:  .err "A QUOTE IS MISSING"
; toscr: PETSCII -> the screen's code
toscr:  CMP #$FF
        BEQ @pi
        PHA
        LSR
        LSR
        LSR
        LSR
        LSR
        TAX
        PLA
        CLC
        ADC scrad,X
        RTS
@pi:    LDA #$5E
        RTS
scrad:  .byte $80,$00,$C0,$E0,$40,$C0,$80,$80
d_word: JSR expr
        JSR ckword
        JSR emword
        JSR skip
        CMP #','
        BNE @r
        JSR inctp
        JMP d_word
@r:     RTS
d_res:  JSR expr
        JSR known
        JSR ckword
        LDA VAL
        STA CNT
        LDA VAL+1
        STA CNT+1
        LDA #0
        STA FILL
        JSR skip
        CMP #','
        BNE @1
        JSR inctp
        JSR expr
        JSR ckbyte
        LDA VAL
        STA FILL
@1:     LDA CNT
        ORA CNT+1
        BEQ @r
        LDA FILL
        JSR emb
        LDA CNT
        BNE @2
        DEC CNT+1
@2:     DEC CNT
        JMP @1
@r:     RTS

; ---------------- instructions ----------------
; isop: C set: NAME is an instruction, MN its number
isop:   LDA NLEN
        CMP #3
        BNE @no
        LDX #0
        LDY #0
@1:     LDA mnames,X
        BEQ @no
        CMP NAME
        BNE @2
        LDA mnames+1,X
        CMP NAME+1
        BNE @2
        LDA mnames+2,X
        CMP NAME+2
        BNE @2
        STY MN
        SEC
        RTS
@2:     INX
        INX
        INX
        INY
        BNE @1
@no:    CLC
        RTS
; getop: C set: MN has the mode A, X its place in mops
getop:  STA MODEW
        LDY MN
        LDX mfirst,Y
@1:     TXA
        CMP mfirst+1,Y
        BCS @no
        LDA mmodes,X
        CMP MODEW
        BEQ @yes
        INX
        BNE @1
@no:    CLC
@yes:   RTS                     ; (C set by the CMP)
; emop: the instruction in the mode A; the mode is not there: an error
emop:   JSR getop
        BCS @1
        .err "NOT WITH THIS INSTRUCTION"
@1:     LDA mops,X
        JMP emb
instr:  JSR skip
        BEQ @imp
        CMP #$3B
        BEQ @imp
        CMP #'#'
        BNE @i0
        JMP @imm
@i0:    CMP #'('
        BNE @i1
        JMP @ind
@i1:    JSR isletter            ; ASL A
        BCC @adr
        CMP #'A'
        BNE @adr
        INY
        LDA (TP),Y
        JSR isname
        BCS @adr
        JSR inctp
        LDA #M_ACC
        JMP emop
@imp:   LDA #M_IMP
        JSR getop
        BCS @i2
        LDA #M_ACC              ; ASL alone: ASL A
        JSR getop
        BCS @i2
        .err "AN ADDRESS IS MISSING"
@i2:    LDA mops,X
        JMP emb
@adr:   JSR expr                ; an address, ,X ,Y after it perhaps
        LDA #M_REL
        JSR getop
        BCS @rel
        JSR index
        STX IDX
        LDX #0                  ; one byte: known, 0 to 255
        BIT EFWD
        BMI @a1
        LDA VAL+1
        ORA VAL+2
        BNE @a1
        LDX #3
@a1:    STX WID
        TXA
        EOR #3                  ; (M_ZP: 3, M_ABS: 6)
        CLC
        ADC #3
        ADC IDX
        JSR getop
        BCS @a2
        LDA WID                 ; not in that size: the other one
        CLC
        ADC #3
        ADC IDX
        JSR getop
        BCS @a2
        .err "NOT WITH THIS INSTRUCTION"
@a2:    LDA mmodes,X
        PHA
        LDA mops,X
        JSR emb
        PLA
        CMP #M_ABS
        BCS @abs
        JSR ckzp
        LDA VAL
        JMP emb
@abs:   JSR ckword
        JMP emword
@rel:   LDA mops,X              ; a branch: from the next instruction on
        JSR emb
        CLC
        LDA PC
        ADC #1
        STA V2
        LDA PC+1
        ADC #0
        STA V2+1
        SEC
        LDA VAL
        SBC V2
        TAX
        LDA VAL+1
        SBC V2+1
        TAY
        TXA                     ; $FF80 to $007F
        PHA
        ASL
        TYA
        ADC #0
        BNE @far
        PLA
        JMP emb
@far:   PLA
        PHA
        .soft "TOO FAR FOR A BRANCH (127)"
        PLA
        JMP emb
@imm:   JSR inctp
        JSR expr
        LDA #M_IMM
        JSR emop
        JSR ckbyte
        LDA VAL
        JMP emb
@ind:   JSR inctp               ; (ZP),Y (ZP,X) (ADDRESS)
        JSR expr
        JSR index
        CPX #1
        BEQ @inx
        BCS @ibad
        JSR close
        JSR index
        CPX #2
        BEQ @iny
        TXA
        BNE @ibad
        LDA #M_IND
        JSR emop
        JSR ckword
        JMP emword
@inx:   JSR close
        LDA #M_INX
        BNE @iz
@iny:   LDA #M_INY
@iz:    JSR emop
        JSR ckzp
        LDA VAL
        JMP emb
@ibad:  .err "(ADDRESS,X) OR (ADDRESS),Y ONLY"
close:  JSR skip
        CMP #')'
        BNE @1
        JMP inctp
@1:     .err ") IS MISSING"
ckzp:   LDA VAL+1
        ORA VAL+2
        BEQ @r
        .soft "MUST BE 0 TO 255 (ZERO PAGE)"
@r:     RTS
; index: X 1 when ,X comes next, 2 ,Y, else 0
index:  LDX #0
        JSR skip
        CMP #','
        BNE @r
        JSR inctp
        JSR skip
        JSR isletter
        LDX #1
        CMP #'X'
        BEQ @1
        INX
        CMP #'Y'
        BEQ @1
        .err "X OR Y IS MISSING"
@1:     JMP inctp
@r:     RTS

; ---------------- the assembler ----------------
; assem: the source assembled. C set: errors, told
assem:  TSX
        STX CSP
        .prs "ASSEMBLING..."
        JSR pginit
        JSR symclr
        STA NERR                ; (A 0)
        STA FINDF
        STA MONF
        STA ANY
        STA NOTF
        STA PHI
        STA PHI+1
        STA CNTB
        STA CNTB+1
        STA HEADF
        STA REDO
        STA TABNO
        STA INCK
        JSR setfree
        LDA #1
        JSR apass
        JSR symwant             ; the C64's names, if some are wanted
        LDA ANYT
        BEQ @p2
        INC REDO                ; then all of it again, with them
        LDA #0
        JSR symstp
        LDA #0
        STA ANY
        STA HEADF
        STA CNTB
        STA CNTB+1
        STA PHI
        STA PHI+1
        LDA #1
        JSR apass
@p2:    JSR pglines
        LDA MAKEF
        BEQ @p3
        JSR winfst
        BCC @p3
        JSR crlf
        .prs "?ITS PARTS ARE TOO FAR APART: "
        LDX PLO
        LDA PLO+1
        JSR pradr
        LDA #'-'
        JSR CHROUT
        LDX PHI
        LDA PHI+1
        JSR pradr
        LDA #13
        JSR CHROUT
        SEC
        RTS
@p3:    LDA #2
        JSR apass
        LDA NERR
        BEQ @ok
        JSR crlf
        LDX #0
        LDA NERR
        JSR rt_pru
        .prs " ERROR"
        LDA NERR
        CMP #1
        BEQ @1
        LDA #'S'
        JSR CHROUT
@1:     LDA #13
        JSR CHROUT
        LDA NOTF                ; where a program can be
        BEQ @3
        .prs "FREE: "
        LDX FREELO
        LDA FREELO+1
        JSR pradr
        LDA #'-'
        JSR CHROUT
        LDX #$FF
.ifdef C128
        LDA #>PRGTOP-$100
        JSR pradr
        .prs ", $1300-$1BFF|MAKE WRITES IT TO THE DISK|"
.else
        LDA SYMLO+1
        SEC
        SBC #1
        JSR pradr
        .prs ", $C000-$CBFF|MAKE WRITES IT TO THE DISK|"
.endif
@3:     JSR tabmsg
        SEC
        RTS
@ok:    LDA ANY
        BNE @2
        .prs ": NO BYTES|"
        SEC
        RTS
@2:     .prs ", "               ; 12 LINES, $C000-$C021
        LDX PLO
        LDA PLO+1
        JSR pradr
        LDA #'-'
        JSR CHROUT
        LDX PHI
        LDA PHI+1
        JSR pradr
        LDA #13
        JSR CHROUT
        INC RUNOK
        CLC
        RTS
setfree: JSR srcend             ; FREELO: after the source's last 0, and
        CLC                     ;  the .INCLUDEs, if the source is as it was
        LDA Z2
        ADC #1
        TAX
        LDA Z2+1
        ADC #0
        LDY INCK
        BEQ @2
        CPX INCA
        BNE @1
        CMP INCAH
        BNE @1
        LDX INCA,Y
        LDA INCAH,Y
        JMP @2
@1:     LDY #0
        STY INCK
@2:     STX FREELO
        STA FREELO+1
        RTS
; apass: pass A over the source
apass:  STA PASS
        LDA #<ORG0
        STA PC
        LDA #>ORG0
        STA PC+1
        LDA MAKEF
        BEQ @0
        LDA #<PRGSTART+12
        STA PC
        LDA #>PRGSTART
        STA PC+1
@0:     LDA #0
        STA ORGF
        STA INCN
        STA INCD
        STA SCOPE
        STA SCOPE+1
        LDA #$FF
        STA INCF
        LDA #<SRC
        STA LP
        LDA #>SRC
        STA LP+1
@1:     LDY #0
        LDA (LP),Y
        BEQ @9
        INY
        LDA (LP),Y
        STA CURLINE
        INY
        LDA (LP),Y
        STA CURLINE+1
        CLC
        LDA LP
        ADC #3
        STA TP
        LDA LP+1
        ADC #0
        STA TP+1
        JSR stmt
        LDA NERR
        CMP #10
        BCS @9
        JSR linecnt
@2:     LDY #0
        CLC
        LDA LP
        ADC (LP),Y
        STA LP
        BCC @1
        INC LP+1
        BNE @1
@9:     LDA #$FF
        STA CURLINE
        STA CURLINE+1
        RTS
; findln: FLINE the line that made the byte at FADR ($FFFF: none)
findln: LDA #$FF
        STA FLINE
        STA FLINE+1
        LDA RUNOK
        BEQ @r
        JSR symunp
        LDA #0
        STA MONF
        STA NERR
        LDA #1
        STA FINDF
        LDA #2
        JSR apass
        LDA #0
        STA FINDF
@r:     RTS

; ---------------- RUN ----------------
; RUN, RUN START2 (from a label or an address), RUN "NAME" (a program)
c_run:  LDA TOK
        CMP #T_STR
        BNE @1
        JSR takename
        JMP shrun
@1:     JSR tomain              ; (a part is in the editor: the main file)
        LDA ATP
        STA RTP
        LDA ATP+1
        STA RTP+1
        JMP crun1
c_run0: LDA #<s_nul             ; NAME /R
        STA RTP
        LDA #>s_nul
        STA RTP+1
crun1:  LDX qu_sp
        TXS
        JSR unstop              ; (one stopped: its interrupt)
        LDA #0
        STA MAKEF
        JSR assem
        BCS @no
        LDA RTP
        STA TP
        LDA RTP+1
        STA TP+1
        JSR haddr
        BCS @no
        BEQ @2                  ; (none given)
        LDA W
        STA RUNA
        LDA W+1
        STA RUNA+1
@2:     LDA DEV
        STA FA
        JSR pgrun
@no:    LDA #0                  ; (after G)
        STA PACT
        LDX qu_sp
        TXS
        JMP mready
s_nul:  .byte 0
; pgrun: the program at RUNA until its RTS
pgrun:  JSR pghook
        JSR @go
        JMP pgback
@go:    TSX                     ; at its RTS the stack is here again
        STX RUNSP
        LDA #0
        TAX
        TAY
        PHA
        PLP
        JMP (RUNA)
; pghook: RUN/STOP looked for in the interrupt while it runs (a program
; with an interrupt of its own: RUN/STOP + RESTORE)
pghook: LDA CINV
        STA OLDIRQ
        LDA CINV+1
        STA OLDIRQ+1
        SEI
        LDA #<pgirq
        STA CINV
        LDA #>pgirq
        STA CINV+1
        CLI
        RTS
.ifdef C128
; pgirq, pgbrk (mbuild.py: below $4000, the 128's KERNAL has BASIC's ROM in
; when it comes to them): the configuration off the stack, ours in, here
.else
pgirq:  LDA STKEY
        CMP #$7F
        BEQ @1
        JMP (OLDIRQ)
@1:     LDX #0
        BEQ pgstop
; pgbrk: BRK (CBINV; the KERNAL pushed A X Y as for an interrupt)
pgbrk:  LDX #2
.endif
; pgstop: the program stopped where it is: registers kept, its zero page
; and stack too; X the bytes from its address to the one pushed
pgstop: CLD
        PLA
        STA RY
        PLA
        STA RX
        PLA
        STA RA
        PLA
        STA RP
        PLA
        STX STPX
        SEC
        SBC STPX
        STA RPC
        PLA
        SBC #0
        STA RPC+1
        TSX
        STX RS
        JSR zpkeep
        JSR pgback
        LDA #1
        STA PACT
        JSR crlf
        LDA STPX
        BNE @brk
@key:   LDA STKEY               ; RUN/STOP let go of first (RESTORE with it:
        CMP #$7F                ;  the prompt, not out)
        BEQ @key
        LDA #0
        STA NDX
        JSR rt_hush
        .prs "BREAK AT "
        JMP @2
@brk:   .prs "BRK AT "
@2:     LDX RPC
        STX FADR
        LDA RPC+1
        STA FADR+1
        JSR pradr
        JSR findln
        LDA FLINE
        AND FLINE+1
        CMP #$FF
        BEQ @3
        .prs " IN "
        LDA FLINE
        LDX FLINE+1
        JSR rt_pru
        LDX FINC
        JSR prinf
@3:     LDA #13
        JSR CHROUT
        JSR prregs
; mstopd: the prompt, the stopped program's stack kept
mstopd: LDX RS
        TXS
        JMP mready
; pgback: the machine as the prompt needs it after a program: the
; interrupt, the ROMs, the screen's place and mode, files closed. Sprites,
; colours and sound stay as the program left them
pgback: SEI
        CLD
.ifdef C128
        LDA #CR_RAM0
        STA MMU_CR
        JSR farset
        LDA #1                  ; (the 128's interrupt: the raster's)
.else
        LDA R6510
        ORA #6
        AND #$FE
        STA R6510
        LDA #0
.endif
        STA VIC_IMR
        LDA #$FF
        STA VIC_IRR
        LDA #$7F
        STA CIA1_ICR
        LDA CIA1_ICR
        LDA OLDIRQ
        STA CINV
        LDA OLDIRQ+1
        STA CINV+1
        LDA #$7F                ; no NMI but RESTORE, ours
        STA CIA2_ICR
        LDA CIA2_ICR
        JSR brkset
        LDA #<rt_nmi
        STA NMINV
        LDA #>rt_nmi
        STA NMINV+1
.ifdef C128
        LDA qu_vm1
        STA VM1
        LDA #0
        STA GRAPHM
.else
        LDA #$81
        STA CIA1_ICR
        LDA #$11                ; timer A: the KERNAL's interrupt
        STA CIA1_CRA
.endif
        LDA qu_vic              ; ($D011, $D018: qu_regs)
        STA VIC+$11
        LDA qu_vic+2
        STA VIC+$18
        LDA #8
        STA VIC+$16
        LDA CIA2_PRA
        ORA #3
        STA CIA2_PRA
        LDA #0
        STA RVS
        STA QTSW
        STA INSRT
        CLI
        JMP rt_fclall
; brkon: BRK comes to us; brkoff: as it was (sys_back)
brkon:
.ifdef C128
        JSR farset
.endif
        LDA CINV
        STA OLDIRQ
        LDA CINV+1
        STA OLDIRQ+1
        LDA CBINV+1
        CMP #>pgbrk
        BEQ @1
        STA OLDBRK+1
        LDA CBINV
        STA OLDBRK
@1:     LDA #0
        STA PACT
brkset: LDA #<pgbrk
        STA CBINV
        LDA #>pgbrk
        STA CBINV+1
        RTS
brkoff: LDA OLDBRK
        STA CBINV
        LDA OLDBRK+1
        STA CBINV+1
        RTS
; zpkeep, zpgive: the program's zero page where we use ours (ZP0 up,
; ARG, PTR), kept while it is stopped and given back for each step
zpkeep:
.ifdef C128
        LDX #ZPN                ; (more than 128 of them)
@1:     LDA ZP0-1,X
        STA ZPSAV-1,X
        DEX
        BNE @1
.else
        LDX #ZPN-1
@1:     LDA ZP0,X
        STA ZPSAV,X
        DEX
        BPL @1
.endif
        LDX #3
@2:     LDA ARG,X
        STA ZPSAV+ZPN,X
        DEX
        BPL @2
        RTS
zpgive:
.ifdef C128
        LDX #ZPN
@1:     LDA ZPSAV-1,X
        STA ZP0-1,X
        DEX
        BNE @1
.else
        LDX #ZPN-1
@1:     LDA ZPSAV,X
        STA ZP0,X
        DEX
        BPL @1
.endif
        LDX #3
@2:     LDA ZPSAV+ZPN,X
        STA ARG,X
        DEX
        BPL @2
        RTS
; zpat: C set: W+Y is such a byte of a stopped program, X its place
zpat:   LDA PACT
        BEQ @no
        TYA
        CLC
        ADC W
        TAX
        LDA W+1
        ADC #0
        BNE @no
        TXA
        SEC
        SBC #ZP0
        CMP #ZPN
        BCC @yes
        SBC #ARG-ZP0
        BCC @no
        CMP #4
        BCS @no
        ADC #ZPN
@yes:   TAX
        SEC
        RTS
@no:    CLC
        RTS
; mget: A the byte at W+Y (Y kept)
mget:   JSR zpat
        BCC @1
        LDA ZPSAV,X
        RTS
@1:     LDA (W),Y
        RTS
; mput: the byte A at PC, the monitor's: not over MASM64, its source, names
mput:   PHA
        LDA PC
        STA W
        LDA PC+1
        STA W+1
        LDY #0
        JSR zpat
        BCC @1
        PLA
        STA ZPSAV,X
        RTS
@1:     LDX PC
        LDA PC+1
        CMP #>PRGSTART
        BCC @ok
        CPX FREELO
        SBC FREELO+1
        BCC @no
.ifdef C128
        LDA PC+1
        CMP #>PRGTOP
        BCC @ok
.else
        CPX SYMLO
        LDA PC+1
        SBC SYMLO+1
        BCC @ok
.endif
        LDA PC+1
        CMP #>SHKEEP+$100
        BCS @ok
@no:    PLA
        .err "MASM64 IS THERE"
@ok:    PLA
        LDY #0
        STA (PC),Y
        RTS

; ---------------- the monitor ----------------
prhex:  PHA
        LSR
        LSR
        LSR
        LSR
        JSR hexch
        JSR CHROUT
        PLA
        AND #15
        JSR hexch
        JMP CHROUT
; pradr: $ and the address A (high), X
pradr:  PHA
        LDA #'$'
        JSR CHROUT
        PLA
        JSR prhex
        TXA
        JMP prhex
prw:    LDA W+1
        JSR prhex
        LDA W
        JMP prhex
; haddr: W the address at TP: hex digits, $ or not, else a sum of names.
; Z set: none there. C set: an error, told
haddr:  LDA #2
        STA PASS
        STA MONF
        LDA #0
        STA FINDF
        STA NERR
        STA LERR
        TSX
        STX ASP
        JSR skip
        BEQ @none
        LDY #$FF                ; one to four hex digits, no more?
@1:     INY
        LDA (TP),Y
        JSR hexdig
        BCS @1
        LDA (TP),Y
        JSR isname
        BCS @sum
        CPY #1
        BCC @sum
        CPY #5
        BCS @sum
        LDX #16
        JSR number
        JMP @2
@sum:   JSR expr
        LDA LERR
        BNE @err
@2:     LDA VAL
        STA W
        LDA VAL+1
        STA W+1
        LDA #1                  ; (Z clear)
        CLC
        RTS
@none:  CLC
        LDA #0
        RTS
@err:   JSR tabmsg
        SEC
        RTS
; (the monitor's commands: the stack at docmd's level, so an error in
; them, giveup, comes back to the prompt)
mstart: LDA #0
        STA TABNO
        LDA ATP
        STA TP
        LDA ATP+1
        STA TP+1
        JSR setfree
        JMP haddr
; mrange: W the first address, WE the last one (C set: only one given)
; from "A B"; none given: W from MLAST
mrange: JSR mstart
        BCS @bad
        BNE @1
        LDA MLAST
        STA W
        LDA MLAST+1
        STA W+1
        SEC
        RTS
@1:     LDA W
        PHA
        LDA W+1
        PHA
        JSR skip
        CMP #'-'                ; A-B or A B
        BNE @2
        JSR inctp
@2:     JSR haddr
        BCS @b2
        BEQ @3
        LDA W
        STA WE
        LDA W+1
        STA WE+1
        PLA
        STA W+1
        PLA
        STA W
        CLC
        RTS
@3:     PLA
        STA W+1
        PLA
        STA W
        SEC
        RTS
@b2:    PLA
        PLA
@bad:   PLA
        PLA
        JMP cmdok
; more rows? C set: no. After row's end: RUN/STOP, the last address, or the
; rows counted (ROWS)
mmore:  LDA W
        STA MLAST
        LDA W+1
        STA MLAST+1
        JSR more
        BEQ @no
        LDA ROWS
        BEQ @to
        DEC ROWS
        BEQ @no
        CLC
        RTS
@to:    LDA MWRAP               ; past $FFFF
        BNE @no
        LDA WE
        CMP W
        LDA WE+1
        SBC W+1
        BCC @no
        CLC
        RTS
@no:    SEC
        RTS
setrows: LDA #0                 ; ROWS X when no end was given (C set)
        STA MWRAP
        BCC @1
        TXA
@1:     STA ROWS
        RTS
; M A B: memory, 8 bytes a row, changed by RETURN on a row (c_colon)
c_m:    JSR mrange
        LDX #16
        JSR setrows
@1:     LDA #':'
        JSR CHROUT
        JSR prw
        LDY #0
@2:     LDA #32
        JSR CHROUT
        JSR mget
        JSR prhex
        INY
        CPY #8
        BNE @2
        LDA #32
        JSR CHROUT
        LDY #0
@3:     JSR mget
        PHA
        AND #$7F
        CMP #$20
        PLA
        BCS @4
        LDA #'.'
@4:     JSR CHROUT
        LDA #0
        STA QTSW
        INY
        CPY #8
        BNE @3
        LDA #13
        JSR CHROUT
        CLC
        LDA W
        ADC #8
        STA W
        BCC @5
        INC W+1
        BNE @5
        INC MWRAP
@5:     JSR mmore
        BCC @1
        JMP cmdok
; :C000 A9 00 ...: up to 8 bytes put there
c_colon: JSR mstart
        BCS @r
        BEQ @r
        LDA W
        STA PC
        LDA W+1
        STA PC+1
        LDA #8
        STA CNT
        TSX
        STX ASP
@1:     JSR skip
        LDX #16
        JSR number
        BCC @r
        LDA NDIG
        CMP #3
        BCS @r
        LDA VAL
        JSR emb
        DEC CNT
        BNE @1
@r:     CLC
        LDA #0
        RTS
; D A B: disassembled
c_d:    JSR mrange
        PHP
        JSR tabuse
        PLP
        LDX #20
        JSR setrows
@1:     JSR dline
        JSR mmore
        BCC @1
        JMP cmdok
tabuse: JSR tabok               ; D's and Z's names: a table that is there
        LDA #0
        ROL
        STA TABU
        RTS
; dline: the instruction at W as a row, W on
dline:  LDA #'.'
        JSR CHROUT
        JSR prw
        LDA #32
        JSR CHROUT
        LDY #0
        JSR mget
        JSR fndop               ; X its place in mops (C clear: none)
        LDA #0
        STX MX
        LDY #1
        BCC @1
        LDA mmodes,X
        TAX
        LDY mlens,X
        LDA mflags,X
@1:     STA MFL
        STY MLEN
        LDY #0
@2:     LDA #32
        JSR CHROUT
        CPY MLEN
        BCS @3
        JSR mget
        JSR prhex
        JMP @4
@3:     LDA #32
        JSR CHROUT
        JSR CHROUT
@4:     INY
        CPY #3
        BNE @2
        LDA #32
        JSR CHROUT
        JSR CHROUT
        JSR prinst
        LDA #13
        JSR CHROUT
        CLC
        LDA W
        ADC MLEN
        STA W
        BCC @r
        INC W+1
        BNE @r
        INC MWRAP
@r:     RTS
; prinst: the instruction as the assembler takes it (MX, MFL)
prinst: LDX MX
        BPL @1
        CPX #$FF
        BNE @1
        .prs "???"
        RTS
@1:     LDY #$FF                ; its name: the last mfirst not past X
@2:     INY
        TXA
        CMP mfirst+1,Y
        BCS @2
        STY MN
        TYA
        ASL
        ADC MN
        TAX
        LDY #3
@3:     LDA mnames,X
        JSR CHROUT
        INX
        DEY
        BNE @3
        LDA MFL
        BEQ @r
        LDA #32
        JSR CHROUT
        BIT MFL
        BPL @4
        LDA #'#'
        JSR CHROUT
@4:     BIT MFL
        BVC @5
        LDA #'('
        JSR CHROUT
@5:     LDA MFL
        LSR
        BCC @6
        LDA #'A'
        JMP CHROUT
@6:     LDA #'$'
        JSR CHROUT
        LDA MFL
        AND #F_REL
        BNE @rel
        LDA #0
        STA NM_ADR+1
        LDY #1
        LDA MFL
        AND #F_WORD
        BEQ @7
        INY
        JSR mget
        STA NM_ADR+1
        JSR prhex
        DEY
@7:     JSR mget
        STA NM_ADR
        JSR prhex
@8:     LDA MFL
        AND #F_X
        BEQ @9
        .prs ",X"
@9:     BIT MFL
        BVC @10
        LDA #')'
        JSR CHROUT
@10:    LDA MFL
        AND #F_Y
        BEQ @11
        .prs ",Y"
@11:    LDA MFL
        BMI @r                  ; (a number: no name)
        JMP prnam
@r:     RTS
@rel:   JSR relto
        LDA VAL+1
        STA NM_ADR+1
        JSR prhex
        LDA VAL
        STA NM_ADR
        JSR prhex
        JMP prnam
; relto: VAL where the branch at W goes
relto:  LDX #0
        LDY #1
        JSR mget
        LDX #0                  ; (mget's)
        CMP #$80
        BCC @1
        DEX
@1:     SEC                     ; + 2, the carry one of them
        ADC W
        STA VAL
        TXA
        ADC W+1
        STA VAL+1
        INC VAL
        BNE @r
        INC VAL+1
@r:     RTS
; fndop: C set: the opcode A is at X in mops, else X $FF
fndop:  LDX #MOPN-1
@1:     CMP mops,X
        BEQ @r                  ; (C set)
        DEX
        CPX #$FF
        BNE @1
        CLC
@r:     RTS
; A ADDRESS INSTRUCTION: assembled there; then the next address ready
c_a:    JSR mstart
        BCS @r
        BEQ @bad
        LDA W
        STA PC
        LDA W+1
        STA PC+1
        JSR skip
        BEQ @r                  ; nothing more: the end
        JSR @one
        BCS @r
        LDA #'A'
        JSR CHROUT
        LDA #32
        JSR CHROUT
        LDA PC+1
        JSR prhex
        LDA PC
        JSR prhex
        LDA #32
        JSR CHROUT
        CLC
        LDA #0
        RTS
@r:     JSR tabmsg
        JMP cmdok
@bad:   JMP synerr
@one:   TSX                     ; (giveup: C set)
        STX ASP
        LDA #0
        STA LERR
        JSR skip
        JSR stmt1
        JSR endst
        LDA LERR
        CMP #1
        RTS
; .C000  A9 00     LDA #$00: a row of D's typed over
c_dot:  LDA ATP                 ; the instruction: from column 17
        CLC
        ADC #16
        STA RTP
        LDA ATP+1
        ADC #0
        STA RTP+1
        JSR mstart
        BCS @r
        BEQ @r
        LDA W
        STA PC
        LDA W+1
        STA PC+1
        LDY #0
@1:     LDA (TP),Y              ; (a short line: nothing)
        BEQ @r
        INY
        CPY #12
        BNE @1
        LDA RTP
        STA TP
        LDA RTP+1
        STA TP+1
        JSR c_a_one
@r:     CLC
        LDA #0
        RTS
; R: the stopped program's registers
c_r:    LDA PACT
        BNE @1
        .prs "NO PROGRAM STOPPED|"
        JMP cmdok
@1:     JSR prregs
        JMP cmdok
prregs: LDY #0                  ; PC=C002 A=05 X=00 Y=00 S=F3 N.-....C
@1:     LDA s_regs,Y
        BEQ @3
        CMP #7
        BCS @c
        TAX
        LDA RPC-1,X
        JSR prhex
        JMP @2
@c:     JSR CHROUT
@2:     INY
        BNE @1
@3:     LDA RP
        AND #$EF                ; (B is no flag of the CPU's)
        STA V2
        LDX #0
@4:     ASL V2
        LDA s_flags,X
        BCS @5
        LDA #'.'
@5:     JSR CHROUT
        INX
        CPX #8
        BNE @4
        LDA #13
        JMP CHROUT
s_regs: .byte "PC=",2,1," A=",3," X=",4," Y=",5," S=",6,32,0   ; (RPC on)
s_flags: .byte "NV-BDIZC"
; Z, Z ADDRESS: one instruction of the stopped program (or of one started
; there; none stopped: the program RUN assembled last, from its start)
c_z:    LDA #0
        STA GOF
c_zg::  JSR tabuse
        JSR mstart
        BCS @r
        BNE @at
        LDA PACT
        BNE @step
        LDA RUNOK
        BNE @new
        .prs "NOTHING TO STEP: RUN FIRST|"
@r:     JMP cmdok
@new:   LDA RUNA
        STA W
        LDA RUNA+1
        STA W+1
@at:    LDA W
        STA RPC
        LDA W+1
        STA RPC+1
        LDA PACT
        BNE @step
        LDA #0
        STA RA
        STA RX
        STA RY
        LDA #$20
        STA RP
        LDX qu_sp
        DEX
        DEX
        STX RS
        STX RUNSP
        LDA #<gend-1            ; (its last RTS: G's end)
        STA $0101,X
        LDA #>gend-1
        STA $0102,X
        JSR zpkeep
        LDA #1
        STA PACT
@step:  LDX RS                  ; (all below is the program's now)
        TXS
        LDA RPC
        STA W
        LDA RPC+1
        STA W+1
        BIT GOF
        BPL @s0
        JMP gostep
@s0:    JSR dline               ; what is done; W, NXT the next one
        LDX MX
        CPX #$FF
        BNE @s1
        .prs "NOT AN INSTRUCTION|"
        JMP mstopd
@s1:    LDA W
        STA NXT
        LDA W+1
        STA NXT+1
        LDA RPC
        STA W
        LDA RPC+1
        STA W+1
        LDA #0
        STA TAKEN
        STA TAILF
        LDX #2                  ; its bytes
@s2:    TXA
        TAY
        PHA
        JSR mget
        TAY
        PLA
        TAX
        TYA
        STA STEPB,X
        LDA jmpstp,X            ; then JMP stepnt
        STA STEPB+3,X
        DEX
        BPL @s2
        LDX MLEN
        LDA #$EA
@s3:    CPX #3
        BCS @s4
        STA STEPB,X
        INX
        BNE @s3
@s4:    LDA STEPB
        BEQ @brk                ; BRK: passed over (one byte)
        CMP #$20
        BEQ @jsr
        CMP #$60
        BEQ @rts
        CMP #$40
        BEQ @rti
        CMP #$4C
        BEQ @jmp
        CMP #$6C
        BEQ @jmpi
        LDA MFL
        AND #F_REL
        BEQ @do
        JSR relto               ; a branch: taken, to stepbr
        LDA #4                  ; (over the NOP and the JMP)
        STA STEPB+1
        LDX #2
@s5:    LDA jmpbr,X
        STA STEPB+6,X
        DEX
        BPL @s5
        LDA VAL
        STA BRTO
        LDA VAL+1
        STA BRTO+1
@do:    JMP stepdo
@brk:   JMP @nx
@jsr:   LDA STEPB+2             ; the KERNAL's: done in one step
        CMP #ROMAT
        BCS @do
        SEC                     ; the address of its last byte pushed
        LDA NXT
        SBC #1
        TAY
        LDA NXT+1
        SBC #0
        LDX RS
        STA $0100,X
        DEX
        TYA
        STA $0100,X
        DEX
        STX RS
        BNE @j1
        BEQ @j1
@jmp:   LDA STEPB+2             ; to the KERNAL: there and back, then RTS
        CMP #ROMAT
        BCC @j1
        LDA RPC+1
        CMP #ROMAT
        BCS @j1
        LDA #$20
        STA STEPB
        INC TAILF
        JMP stepdo
@j1:    LDA STEPB+1
        LDX STEPB+2
@to:    STA RPC
        STX RPC+1
        JMP stepped
@jmpi:  LDA STEPB+1
        STA W
        LDA STEPB+2
        STA W+1
        LDY #0
        JSR mget
        PHA
        INC W                   ; (the 6502's way: the same page)
        JSR mget
        TAX
        PLA
        JMP @to
@rti:   INC RS
        LDX RS
        LDA $0100,X
        ORA #$20
        STA RP
        JSR @pull
        JMP @to
@rts:   LDX RS
        CPX RUNSP
        BEQ @end
        JSR @pull
        CLC
        ADC #1
        BCC @to
        INX
        BCS @to
@pull:  LDX RS                  ; A, X the address pulled
        INX
        INX
        STX RS
        LDA $0100,X
        PHA
        DEX
        LDA $0100,X
        TAY
        PLA
        TAX
        TYA
        RTS
@end:   JSR crlf
        .prs "THE PROGRAM'S END|"
        JSR pgback
        LDA #0
        STA PACT
        LDX qu_sp
        TXS
        JMP mready
@nx:    LDA NXT
        LDX NXT+1
        JMP @to
; stepdo: STEPB with the program's registers and zero page
stepdo: JSR zpgive
        LDX RS
        TXS
        LDA RP
        PHA
        LDX RX
        LDY RY
        LDA RA
        PLP
        JMP STEPB
jmpstp: JMP stepnt
jmpbr:  JMP stepbr
stepbr: PHP
        INC TAKEN
        JMP stepr
stepnt: PHP
stepr:  STA RA
        STX RX
        STY RY
        PLA
        STA RP
        TSX
        STX RS
        CLD
        JSR zpkeep
.ifdef C128
        JSR farset
.endif
        CLI
        LDA NXT
        LDX NXT+1
        LDY TAKEN
        BEQ @2
        LDA BRTO
        LDX BRTO+1
@2:     STA RPC
        STX RPC+1
        LDA TAILF
        BEQ stepped
        JMP c_z_rts
stepped: LDX RS
        TXS
        JSR crlf
        JSR prregs
        LDA #'Z'                ; RETURN: the next one
        JSR CHROUT
        SEC
        JSR PLOT
        LDY #0
        CLC
        JSR PLOT
        JMP mloop
