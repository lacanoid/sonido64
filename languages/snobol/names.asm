; nmtest for SNOBOL (../editor.asm, NAMES and LIST NAME): a label, in column 1
nmtest: LDY #3
        LDA (Z1),Y
        JSR nmch
        BCC nmt9
        JMP nmcmp
nmt9:   RTS
