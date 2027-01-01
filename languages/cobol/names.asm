; nmtest for COBOL (../editor.asm, NAMES and LIST NAME): an item or a record
; (05 NAME), a file (FD, SELECT), and in the first four columns a paragraph
; (NAME.) or a section
nmtest: LDY #3
        JSR nmblk
        STY NMY
        CMP #'0'
        BCC nmno
        CMP #'9'+1
        BCC nmt3                ; a level number
        JSR nmlet
        BCC nmno
        LDX #0                  ; FD, SELECT?
nmt1:   LDA nmtab,X
        BEQ nmt3
        CMP (Z1),Y
        BNE nmt2
        INX
        INY
        BNE nmt1
nmt2:   INX
        LDA nmtab-1,X
        BNE nmt2
        LDY NMY
        LDA nmtab,X
        BNE nmt1
        CPY #7
        BCS nmno
        JSR nmskip
        LDA (Z1),Y
        CMP #'.'
        BEQ nmt5
        JSR nmblk
        LDX #6                  ; "SECTION"
nmt4:   LDA (Z1),Y
        CMP nmsec,X
        BNE nmno
        INY
        DEX
        BPL nmt4
nmt5:   LDY NMY
        JMP nmcmp
nmt3:   JSR nmskip              ; (the number, or a D more)
        JSR nmblk
        JSR nmlet
        BCC nmno
        JMP nmcmp
nmno:   CLC
        RTS
nmtab:  .byte "FD ",0,"SELECT ",0,0
nmsec:  .byte "NOITCES"
nminw:  .byte "COPY ",0           ; what names another file
