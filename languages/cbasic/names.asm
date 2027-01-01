; NAMES and LIST NAME for CBASIC: a part (../parts.py). It lies under the I/O
; and runs in LOAD's buffer, LDBUF, so nothing of it stays in the programs' room.
; BASIC has no names of places; these lines stand for them:
;   REM DRAW THE SCREEN     a remark alone in its line, found by any word of it
;   DEF FNA(X) = ...        found as FNA or A
;   DIM NAME$(20), B(5)     each array of it
; The CBASIC options, REM ** FI A, are none.
        JMP nmall               ; NAMES [X]
; LIST NAME (at LDBUF+3): LISTLO = the first line with that name
nmlst:  JSR nmset
nmf1:   JSR nmtest
        BCS nmf2
        JSR nmnext
        BNE nmf1
        JSR cerr
        .byte "NO SUCH NAME",0
nmf2:   LDY #1
        LDA (Z1),Y
        STA LISTLO
        INY
        LDA (Z1),Y
        STA LISTLO+1
        RTS

nmall:  JSR nmset
nma1:   JSR nmtest
        BCC nma2
        JSR prline
        LDA #13
        JSR CHROUT
        JSR more                ; RUN/STOP, SPC
        BEQ nma9
nma2:   JSR nmnext
        BNE nma1
nma9:   JMP cmdok

; Z1 = the source; NMA = where in IBUF the name asked for begins (at the 0: any)
nmset:  LDA #<SRC
        STA Z1
        LDA #>SRC
        STA Z1+1
        LDY #$FF
nms1:   INY                     ; blanks,
        LDA IBUF,Y
        CMP #32
        BEQ nms1
nms2:   LDA IBUF,Y              ; the command,
        JSR nmlet
        BCC nms3
        INY
        BNE nms2
nms3:   LDA IBUF,Y              ; blanks
        CMP #32
        BNE nms4
        INY
        BNE nms3
nms4:   STY NMA
        RTS

; the next line; Z set: the end
nmnext: LDY #0
        CLC
        LDA Z1
        ADC (Z1),Y
        STA Z1
        BCC nmn1
        INC Z1+1
nmn1:   LDA (Z1),Y
        RTS

; C set: A is a letter
nmlet:  CMP #'A'
        BCC nml9
        CMP #91
        BCC nml8
        CLC
        RTS
nml8:   SEC
nml9:   RTS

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
NMA:    .byte 0                 ; the name in IBUF
NMN:    .byte 0
NMY:    .byte 0                 ; the statement's place
NMM:    .byte 0                 ; which of the three
NMP:    .byte 0                 ; brackets open: no names in them
