; ===========================================================================
; loadaddr.inc - a program's load address, as the machine it was saved on
; (the start of BASIC there): GETINFO, pip later
;
;   la_name   A/X a load address (low, high) -> A/X a short text (ASCII,
;             0 at its end): "C64", "C128", "VIC/264" ... or "ML"
;             (machine code: any other address)
;
; No zero page: its tables read by index. Keeps nothing (A, X, Y used).
; ===========================================================================

        .segment "CODE"

la_name:
        ldy #LA_N-1
:       cmp la_lo,y
        bne @nx
        pha
        txa
        cmp la_hi,y
        beq @f
        pla
@nx:    dey
        bpl :-
        ldy #LA_N               ; (none: ML)
        bne @t
@f:     pla
@t:     lda la_tlo,y
        ldx la_thi,y
        rts

        .segment "RODATA"
la_lo:   .byte <$0801, <$1C01, <$1001, <$0401, <$1201, <$4001
la_hi:   .byte >$0801, >$1C01, >$1001, >$0401, >$1201, >$4001
LA_N = * - la_hi
la_tlo:  .byte <la_c64, <la_c128, <la_vic, <la_pet, <la_vic8, <la_c128g, <la_ml
la_thi:  .byte >la_c64, >la_c128, >la_vic, >la_pet, >la_vic8, >la_c128g, >la_ml
la_c64:  .byte "C64", 0
la_c128: .byte "C128", 0
la_vic:  .byte "VIC/264", 0          ; a VIC-20, C16, +4
la_pet:  .byte "PET/VIC+3K", 0
la_vic8: .byte "VIC+8K", 0
la_c128g: .byte "C128 GRAPHIC", 0    ; (BASIC moved by GRAPHIC)
la_ml:   .byte "ML", 0               ; machine code, at its own address
