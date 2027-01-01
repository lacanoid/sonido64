; nmtest for MASM (../editor.asm, NAMES and LIST NAME): the first word, if it
; is no instruction: a label, or NAME = VALUE
nmtest: LDY #3
        LDA (Z1),Y
        JSR nmlet
        BCC nmt9
        JSR nmskip
        CPY #6                  ; three letters: an instruction?
        BNE nmt8
        LDA #<mnames
        STA Z2
        LDA #>mnames
        STA Z2+1
nmt1:   LDY #2
nmt2:   LDA (Z2),Y
        STA NMN
        INY
        INY
        INY
        LDA (Z1),Y
        DEY
        DEY
        DEY
        AND #$7F
        CMP NMN
        BNE nmt3
        DEY
        BPL nmt2
        CLC
        RTS
nmt3:   CLC
        LDA Z2
        ADC #3
        STA Z2
        BCC nmt4
        INC Z2+1
nmt4:   LDY #0
        LDA (Z2),Y
        BNE nmt1
nmt8:   LDY #3
        JMP nmcmp
nmt9:   RTS
nminw:  .byte ".INCLUDE",0           ; what names another file
