; ===========================================================================
; theme.inc - the colours of Sonido64 and Minibench, in one place
;
; The font draws ink in the background colour ($D021, the same for the
; whole screen) and paper in each cell's colour (colour RAM). Change these
; to restyle both programs. C64 colours: 0 black, 1 white, 2 red, 3 cyan,
; 4 purple, 5 green, 6 blue, 7 yellow, 8 orange, 9 brown, 10 light red,
; 11 dark grey, 12 grey, 13 light green, 14 light blue, 15 light grey.
; ===========================================================================

; Two modes (docs/GUI.md, Light and dark): light, black ink on light
; papers, and dark, white ink on dark papers: each light colour has its
; dark partner in the C64's palette (yellow / brown, light blue / blue,
; light grey / dark grey, white / black). A program says which it supports
; and which it is built in, before including this file:
;
;   THEME_MODES   = THEME_LIGHT | THEME_DARK   (default: THEME_LIGHT)
;   THEME_DEFAULT = THEME_DARK                 (default: light if it can)
;
; make THEME=light or THEME=dark (THEME_WANT) builds every program that
; supports that mode in it; the others keep theirs (a warning says so).
; THEME_IS_DARK tells the program which it got. Its own colours (CLOCK's
; hands) it picks by THEME_IS_DARK too.

THEME_LIGHT = 1
THEME_DARK  = 2
.ifndef THEME_MODES
THEME_MODES = THEME_LIGHT
.endif
.ifndef THEME_DEFAULT
  .if THEME_MODES & THEME_LIGHT
THEME_DEFAULT = THEME_LIGHT
  .else
THEME_DEFAULT = THEME_DARK
  .endif
.endif
.ifdef THEME_WANT
  .if THEME_MODES & THEME_WANT
THEME_IS_DARK = (THEME_WANT = THEME_DARK)
  .else
    .warning "theme.inc: this program has not the mode asked for: its own kept"
THEME_IS_DARK = (THEME_DEFAULT = THEME_DARK)
  .endif
.else
THEME_IS_DARK = (THEME_DEFAULT = THEME_DARK)
.endif

.if !THEME_IS_DARK
COL_INK     = 0                 ; black: the ink of all text ($D021)
COL_FRAME   = 12                ; grey: the border ($D020)
COL_PAPER   = 1                 ; white: plain text
COL_SEL     = 3                 ; cyan: the chosen item (effect, field, file)
COL_BTN     = 15                ; light grey: buttons
COL_KEY     = 7                 ; yellow: a letter that is a key (light blue until 2026-12-12, the user)
COL_VOICE3  = 14                ; light blue: the third voice's colour (KLANG, MIDIPLAY; was COL_KEY)
COL_EDIT    = 7                 ; yellow: a value being typed, messages
COL_ON      = 13                ; light green: a button that is on (a toggle, armed; yellow until 2026-12-12, the user)
COL_POINTER = 2                 ; red: the mouse pointer (arrow)
COL_HAND    = 8                 ; orange: the pointer while picking a target
COL_BUSY    = 6                 ; blue: the pointer while busy (the cloud)
COL_TRACE   = 6                 ; blue: the scope's traces (Sonido64)
COL_TITLE   = 14                ; light blue: the title bar (the ROM font)
COL_CLOSE   = 7                 ; yellow: the close box (the ROM font)
.else
COL_INK     = 1                 ; white: the ink of all text ($D021)
COL_FRAME   = 11                ; dark grey: the border
COL_PAPER   = 0                 ; black: plain text
COL_SEL     = 6                 ; blue: the chosen item
COL_BTN     = 12                ; grey: buttons
COL_KEY     = 4                 ; purple: a letter that is a key
COL_VOICE3  = 4                 ; purple: the third voice's colour
COL_EDIT    = 9                 ; brown: a value being typed, messages
COL_ON      = 8                 ; orange: a button that is on (brown was
                                ;  hardly told from the grey buttons; on
                                ;  yellow the white letters are lost)
COL_POINTER = 7                 ; yellow: the mouse pointer (white was lost in
                                ;  CLOCK's white numbers)
COL_HAND    = 8                 ; orange: picking a target
COL_BUSY    = 14                ; light blue: busy (the cloud)
COL_TRACE   = 14                ; light blue: the scope's traces
COL_TITLE   = 12                ; grey: the title bar (the ROM font)
COL_CLOSE   = 8                 ; orange: the close box (the ROM font)
.endif

; The title bar in the ROM font (mb64m, CLOCK, CHOOSE, BOXES), where the
; title has no font of its own to stand out: COL_TITLE, or the
; program's own for the mode (COL_TITLE_LIGHT, COL_TITLE_DARK: CLOCK's),
; or make TITLE_COLOR=n for all (COL_TITLE_ROM given).
.ifndef COL_TITLE_ROM
  .if THEME_IS_DARK
    .ifdef COL_TITLE_DARK
COL_TITLE_ROM = COL_TITLE_DARK
    .else
COL_TITLE_ROM = COL_TITLE
    .endif
  .else
    .ifdef COL_TITLE_LIGHT
COL_TITLE_ROM = COL_TITLE_LIGHT
    .else
COL_TITLE_ROM = COL_TITLE
    .endif
  .endif
.endif
