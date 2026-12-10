; ===========================================================================
; proginfo.inc - a program's letters in its file (docs/SYS.md, The
; letters): the BASIC line 10 SYS, then, after the program's end ($00 $00),
; "PI" and the letters as text, as a program file's (.APP) lines write
; them ("+PNCE... !R #TB"), and a 0; the code starts after them. A shell
; reads them in the file's first block, with the parser it has for .APP
; files. Use in the EXEHDR segment, which starts at $0801:
;
;       .segment "EXEHDR"
;       prog_info "+PNCEIDGK #T"
;
; PI_START is where the code starts (what SYS names).
; ===========================================================================

.macro prog_info letters
        .local next
.ifdef C128
PI_START = $1C01 + 15 + .strlen(letters) ; (the 128's BASIC starts there)
.else
PI_START = $0801 + 15 + .strlen(letters)
.endif
        .word next
        .word 10
        .byte $9E
        .byte .sprintf("%d", PI_START)
        .byte 0
next:   .word 0                 ; (BASIC's program ends here)
        .byte "PI", letters, 0
.endmacro
