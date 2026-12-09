; ===========================================================================
; font.inc - the character set chars14_mac (data/fonts, see docs/FONT.md)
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

CH_SPACE   = $A0
CH_0       = $B0                ; digits: CH_0 | 0-9
CH_A       = $81                ; letters: CH_A - 1 + 1-26
CH_STAR    = $AA
CH_PLUS    = $AB
CH_MINUS   = $AD
CH_DOT     = $AE
CH_QUEST   = $BF
CH_UNDER   = $9F                ; "_"
CH_UP      = $05                ; arrow up (scroll)
CH_DOWN    = $06                ; arrow down
CH_CLOSE   = $34                ; the close box: an empty square
CH_STRIPES_END = $33            ; stripes ending 2 pixels short (a gap)
CH_STRIPES_START = $31          ; stripes starting 2 pixels in
CH_STRIPES = $32                ; title bar
CH_HLINE   = $3A                ; a line across the middle
CH_VLINE   = $25                ; a line down the left edge
CH_BOX     = $34                ; check box, empty
CH_BOX_ON  = $35                ; check box, on
CH_RADIO   = $38                ; radio button, off
CH_RADIO_ON = $39               ; radio button, on

; colours (paper; the ink is black)
COL_PAPER  = 1                  ; white
COL_SEL    = 3                  ; cyan: the chosen effect and field
COL_BTN    = 15                 ; light grey: buttons
COL_EDIT   = 7                  ; yellow: a value being typed
COL_FRAME  = 12                 ; grey: the border
COL_KEY    = 14                 ; light blue: a letter that is a key
