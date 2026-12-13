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
;
; An app (NAME.R64, docs/RESOURCES.md, Apps as NAME.R64) includes its
; resource lines first, made by the build (tools/lines.py --rem from
; data/apps/NAME.r64.txt): R64_LEN and the macro r64_lines. prog_info then
; puts, after the SYS line, the letters as line 20 (REMX +... #...) and
; those lines (REMX ?TITLE, REMX .EXT ...), all before BASIC's end, so the
; SYS address moves past them; LIST shows them, RUN goes to the SYS. Each
; is a resource line (docs/RESOURCES.md): the REM token, X and a space,
; then the text:
;
;       .include "midiplay.r64.inc"
;       .segment "EXEHDR"
;       prog_info "+PNCEIDGK #T"
;
; A program that takes typed arguments (common/args.inc) gives its
; template second: line 11, REMX ??TEMPLATE (docs/RESOURCES.md), pi_tmpl
; its text, which CLI's NAME ? and HELP print:
;
;       prog_info "+PNCEIOAXTK #T", "IMAGE,/F,/D"
;
; PI_START is where the code starts (what SYS names). PI_NEED_MACH: the
; `!` letters that are bits of CAP_MACH (R S V F C U, common/caps.inc's
; layout), PI_NEED_CORE: 1 with `!X`; read from the same text when it is
; assembled, for sys_init (common/app.inc) to check.
; ===========================================================================

.macro prog_info letters, template
        .local next, l11, l20, l20e
.ifdef R64_LEN
PI_R64 = 8 + .strlen(letters) + R64_LEN ; (line 20 and the app's lines)
.else
PI_R64 = 0
.endif
.ifblank template
PI_T = 0
.else
PI_T = 10 + .strlen(template)   ; (line 11, the template)
.endif
.ifdef C128
PI_START = $1C01 + 15 + .strlen(letters) + PI_R64 + PI_T ; (the 128's BASIC starts there)
.else
PI_START = $0801 + 15 + .strlen(letters) + PI_R64 + PI_T
.endif
.ifnblank template
        .word l11
.elseif .defined(R64_LEN)
        .word l20
.else
        .word next
.endif
        .word 10
        .byte $9E
        .byte .sprintf("%d", PI_START)
        .byte 0
.ifnblank template
l11:
  .ifdef R64_LEN
        .word l20, 11           ; 11 REMX ??TEMPLATE: the typed arguments
  .else
        .word next, 11
  .endif
        .byte $8F, "X ??"
pi_tmpl: .byte template, 0      ; (args.inc: ARGS_TMPL = pi_tmpl)
.endif
.ifdef R64_LEN
l20:    .word l20e, 20          ; 20 REMX +... #...: the letters
        .byte $8F, "X ", letters, 0
l20e:   r64_lines               ; then the app's lines
.endif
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
