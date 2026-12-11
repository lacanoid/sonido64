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
; PI_START is where the code starts (what SYS names). PI_NEED_MACH: the
; `!` letters that are bits of CAP_MACH (R S V F C U, common/caps.inc's
; layout), PI_NEED_CORE: 1 with `!X`; read from the same text when it is
; assembled, for sys_init (common/app.inc) to check.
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
PI_NEED_MACH .set 0
PI_NEED_CORE .set 0
pi_k    .set 0                  ; in the `!` word
.repeat .strlen(letters), pi_i
pi_c    .set .strat(letters, pi_i)
  .if pi_c = '!'
pi_k    .set 1
  .elseif pi_c = ' ' || pi_c = '+' || pi_c = '#'
pi_k    .set 0
  .elseif pi_k
    .if pi_c = 'R'
PI_NEED_MACH .set PI_NEED_MACH | $10    ; CM_REU
    .elseif pi_c = 'S'
PI_NEED_MACH .set PI_NEED_MACH | $08    ; CM_SID2
    .elseif pi_c = 'V'
PI_NEED_MACH .set PI_NEED_MACH | $04    ; CM_VDC
    .elseif pi_c = 'F'
PI_NEED_MACH .set PI_NEED_MACH | $02    ; CM_JIFFY
    .elseif pi_c = 'C'
PI_NEED_MACH .set PI_NEED_MACH | $20    ; CM_C128
    .elseif pi_c = 'U'
PI_NEED_MACH .set PI_NEED_MACH | $01    ; CM_ULT
    .elseif pi_c = 'X'
PI_NEED_CORE .set 1
    .endif                      ; (M J P N: not tested yet)
  .endif
.endrepeat
.endmacro
