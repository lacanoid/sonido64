; ===========================================================================
; theme.inc - the colours of Sonido64 and Minibench, in one place
;
; The font draws ink in the background colour ($D021, the same for the
; whole screen) and paper in each cell's colour (colour RAM). Change these
; to restyle both programs. C64 colours: 0 black, 1 white, 2 red, 3 cyan,
; 4 purple, 5 green, 6 blue, 7 yellow, 8 orange, 9 brown, 10 light red,
; 11 dark grey, 12 grey, 13 light green, 14 light blue, 15 light grey.
; ===========================================================================

COL_INK     = 0                 ; black: the ink of all text ($D021)
COL_FRAME   = 12                ; grey: the border ($D020)
COL_PAPER   = 1                 ; white: plain text
COL_SEL     = 3                 ; cyan: the chosen item (effect, field, file)
COL_BTN     = 15                ; light grey: buttons
COL_KEY     = 14                ; light blue: a letter that is a key
COL_EDIT    = 7                 ; yellow: a value being typed, messages
COL_POINTER = 2                 ; red: the mouse pointer (arrow)
COL_HAND    = 8                 ; orange: the pointer while picking a target
COL_TRACE   = 6                 ; blue: the scope's traces (Sonido64)
