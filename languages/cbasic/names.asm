; nmtest for CBASIC (../editor.asm, NAMES and LIST NAME).
; BASIC has no names of places; these lines stand for them:
;   REM DRAW THE SCREEN     a remark alone in its line, found by any word of it
;   DEF FNA(X) = ...        found as FNA or A
;   DIM NAME$(20), B(5)     each array of it
; The CBASIC options, REM ** FI A, are none.
; C set: the line at Z1 has the name asked for
nmtest: LDY #0
        LDA (Z1),Y
        BEQ nmno                ; (no line at all)
        LDY #3
nmt1:   LDA (Z1),Y              ; a statement: blanks, colons first
        CMP #32
        BEQ nmt2
        CMP #':'
        BNE nmt3
nmt2:   INY
        BNE nmt1
nmt3:   STY NMY
        LDX #0
        STX NMP                 ; no bracket open
        JSR nmkey
        BEQ nmrem
        LDX #3
        JSR nmkey
        BEQ nmdim
        LDX #6
        JSR nmkey
        BEQ nmdef
        LDX #0                  ; another: over it, a colon in quotes is none
nmt4:   LDA (Z1),Y
        BEQ nmno
        CMP #34
        BNE nmt5
        TXA
        EOR #1
        TAX
nmt5:   CPX #0
        BNE nmt6
        CMP #':'
        BEQ nmt1
nmt6:   INY
        BNE nmt4
nmno:   CLC
        RTS

; is the statement at Y nmtab's at X? Z set: Y after it; else Y as it was
nmkey:  LDA #3
        STA NMN
nmk1:   LDA nmtab,X
        CMP (Z1),Y
        BNE nmk2
        INX
        INY
        DEC NMN
        BNE nmk1
        RTS
nmk2:   LDY NMY                 ; (Y is 3 or more: Z clear)
        RTS

; REM: only as the line's first; any word of it
nmrem:  LDX NMY
nmr0:   DEX                     ; (only blanks before it?)
        CPX #3
        BCC nmr1
        STY NMN
        TXA
        TAY
        LDA (Z1),Y
        LDY NMN
        CMP #32
        BEQ nmr0
        BNE nmno
nmr1:   LDA (Z1),Y              ; REM ** XX: an option of the compiler's
        CMP #32
        BNE nmr2
        INY
        BNE nmr1
nmr2:   STY NMN
        LDX #0
nmr3:   LDA (Z1),Y
        CMP nmopt,X
        BNE nmr4
        INY
        INX
        CPX #3
        BNE nmr3
        BEQ nmno
nmr4:   LDY NMN
        LDX #0
        BEQ nmw0
nmdim:  LDX #1
        BNE nmw0
nmdef:  LDX #2
nmw0:   STX NMM                 ; 0 REM, 1 DIM, 2 DEF
nmw1:   LDA (Z1),Y
        BEQ nmno
        LDX NMM
        BEQ nmw3
        CMP #':'
        BNE nmw9
        JMP nmt1                ; the next statement
nmw9:   CMP #'('
        BNE nmw2
        INC NMP
nmw2:   CMP #')'
        BNE nmw3
        DEC NMP
nmw3:   JSR nmlet
        BCC nmw6
        LDX NMP
        BNE nmw6
        JSR nmcmp
        BCS nmyes
        LDX NMM                 ; DEF FNA: A too, then no more of it
        CPX #2
        BNE nmw5
        INY
        INY
        LDA (Z1),Y              ; (DEF FN A)
        CMP #32
        BNE nmw4
        INY
nmw4:   JSR nmcmp
        BCS nmyes
        INC NMP
        BNE nmw1
nmw5:   INY                     ; over the word
        LDA (Z1),Y
        JSR nmlet
        BCS nmw5
        BCC nmw1
nmw6:   INY
        BNE nmw1
nmyes:  RTS

; C set: the text at Y begins with the name asked for (none: any); Y kept
nmcmp:  STY NMN
        LDX NMA
nmc1:   LDA IBUF,X
        BEQ nmc8
        CMP (Z1),Y
        BNE nmc7
        INX
        INY
        BNE nmc1
nmc7:   CLC
        .byte $24               ; (BIT: over the SEC)
nmc8:   SEC
        LDY NMN
        RTS

nmtab:  .byte "REMDIMDEF"
nmopt:  .byte "** "
NMN:    .byte 0
NMY:    .byte 0                 ; the statement's place
NMM:    .byte 0                 ; which of the three
NMP:    .byte 0                 ; brackets open: no names in them
