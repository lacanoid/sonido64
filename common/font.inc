; ===========================================================================
; font.inc - the character set chars14_mac (data/fonts, see docs/FONT.md);
; shared by Sonido64 and Minibench (the colours: theme.inc)
;
; A set bit is paper: the cell's colour (colour RAM). A clear bit is ink:
; the background colour ($D021), black, the same for the whole screen.
; Text is ASCII in this source; fbyte/fcode turn it into character codes:
;   ASCII $20-$3F -> $A0-$BF, $40-$5F -> $80-$9F, $60-$7F -> $C0-$DF
; ===========================================================================

.define fbyte(c) <((c) + $80 - ((c) >= $40) * $40 + ((c) >= $60) * $20)

; fcode "TEXT", ...: like scrcode, for this font
.macro _fcode char
        .byte fbyte {char}
.endmacro

.macro  fcode arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9
        .if     .blank ({arg1})
                .exitmacro
        .endif
        .if     .match ({arg1}, "")
                .repeat .strlen (arg1), i
                        _fcode {.strat (arg1, i)}
                .endrepeat
        .else
                _fcode arg1
        .endif
        fcode arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9
.endmacro

; stext "TEXT": fcode, then $FF (the end)
.macro stext str
        fcode str
        .byte $FF
.endmacro

CH_SPACE   = $A0
CH_0       = $B0                ; digits: CH_0 | 0-9
CH_A       = $81                ; letters: CH_A - 1 + 1-26
CH_STAR    = $AA
CH_PLUS    = $AB
CH_MINUS   = $AD
CH_DOT     = $AE
CH_QUEST   = $BF
CH_UNDER   = $9F                ; "_"
CH_WAVES   = $E0                ; triangle, sawtooth, pulse, noise ($E0-$E3),
                                ; drawn by Sonido64

; the interface's symbols (CH_UP, CH_BOX, CH_FOLDER ...): by function,
; for the font GLYPHS_FONT (0: this one)
        .include "glyphs.inc"
