; nmtest for FORTRAN (editor.asm, NAMES and LIST NAME): PROGRAM, SUBROUTINE,
; FUNCTION with its type or without, and a label, when that is asked for
nmtest: LDY #3
        JSR nmblk
        CMP #'0'
        BCC nmt1
        CMP #'9'+1
        BCS nmt1
        LDX NMA                 ; a label: only when one is asked for
        LDA IBUF,X
        BEQ nmt0
        JSR nmcmp
        BCS nmt9
nmt0:   JSR nmskip
nmt1:   JSR nmblk               ; word after word, while only blanks part them
        JSR nmlet
        BCC nmt9
        LDX #0
nmt2:   STY NMY
nmt3:   LDA nmtab,X
        BEQ nmt5                ; (one of the three?)
        CMP (Z1),Y
        BNE nmt4
        INX
        INY
        BNE nmt3
nmt4:   INX                     ; the next word
        LDA nmtab-1,X
        BNE nmt4
        LDY NMY
        LDA nmtab,X
        BNE nmt2
        JSR nmskip
        JMP nmt1
nmt5:   JSR nmblk
        JSR nmlet
        BCC nmt9
        JMP nmcmp
nmt9:   RTS
nmtab:  .byte "PROGRAM",0,"SUBROUTINE",0,"FUNCTION",0,0
nminw:  .byte "INCLUDE",0           ; what names another file
