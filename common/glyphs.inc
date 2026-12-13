; ===========================================================================
; glyphs.inc - the interface's symbols by function, for each font
; (docs/GLYPHS.md: the tables these come from)
;
; GLYPHS_FONT picks the font (set it before including; default 0):
;   0  chars14_mac, our font (docs/FONT.md)
;   1  the ROM's upper case and graphics set
;   2  the ROM's lower and upper case set (screen codes $41-$5A are the
;      upper-case letters there: no ball, circle, diamond, rounded corners)
;
; Every name is defined in every font: where a font has no such symbol,
; the value is a stand-in (marked "(for ...)"), so a program builds with
; any font. A program can define a name itself before including this
; file to use its own (Minibench draws a document and a disk into
; chars14_mac's spare codes).
;
; The values are what goes into screen memory. For the ROM fonts they are
; reversed ($80 + the screen code): our programs show text reversed in
; the ROM fonts, with the colour RAM as the paper, as chars14_mac does
; (docs/GUI.md, Fonts). For normal video, AND #$7F.
; ===========================================================================

.ifndef GLYPHS_FONT
GLYPHS_FONT = 0
.endif

; glyph NAME, chars14_mac, ROM graphics, ROM text
.macro glyph name, v0, v1, v2
        .ifndef name
        .if GLYPHS_FONT = 0
name = v0
        .elseif GLYPHS_FONT = 1
name = v1
        .else
name = v2
        .endif
        .endif
.endmacro

; --- Arrows and keys ------------------------------------------- 0, gfx, text
glyph CH_UP,        $05, $9E, $9E   ; arrow up, scrolling up
glyph CH_DOWN,      $06, $96, $96   ; arrow down (ROM: for it, "V")
glyph CH_LEFT,      $BC, $9F, $9F   ; arrow left, back (chars14: for it, "<")
glyph CH_RIGHT,     $BE, $BE, $BE   ; arrow right, into (for it, ">")
glyph CH_UPDOWN,    $0F, $9E, $9E   ; up/down arrow (ROM: for it, up)
glyph CH_RETURN,    $BC, $9F, $9F   ; the RETURN key (for it, the left arrow)
glyph CH_CMD,       $14, $AA, $AA   ; the command key (ROM: for it, "*")

; --- Controls ---------------------------------------------------
glyph CH_BOX,       $34, $20, $20   ; check box, off (ROM: an ink square)
glyph CH_BOX_ON,    $35, $D6, $FA   ; check box, on (gfx: a cross; text: a check mark)
glyph CH_CHECK,     $37, $D6, $FA   ; check mark (gfx: for it, a cross)
glyph CH_RADIO,     $38, $D7, $20   ; radio button, off (gfx: a circle; text: an ink square)
glyph CH_RADIO_ON,  $39, $D1, $AA   ; radio button, on (gfx: a ball; text: "*")
glyph CH_CLOSE,     $34, $AA, $AA   ; close box (ROM: "*", the same in both sets)
glyph CH_ZOOM,      $0E, $D7, $8F   ; zoom box (gfx: a circle; text: "O")
glyph CH_GROW,      $2B, $EC, $EC   ; grow box (ROM: a lower right quarter block)
glyph CH_MOVE,      $AB, $DB, $DB   ; move (chars14: for it, "+"; ROM: a cross line)
glyph CH_DISCLOSE,  $BE, $AB, $AB   ; a disclosure triangle, closed (a folder's items hidden;
                                    ;  chars14: for it, ">"; ROM: "+"; Minibench draws its own)
glyph CH_DISCLOSE_ON, $06, $AD, $AD ; open (the items shown below; chars14: for it, the
                                    ;  arrow down; ROM: "-", the tree views' + and -)

; --- Scroll bars -------------------------------------------------
glyph CH_SB_TRACK,  $1B, $E6, $E6   ; the track: paper, a line on its right edge as the thumb and arrows have (ROM: grey, a checker)
glyph CH_SB_THUMB,  $1C, $20, $20   ; the thumb (ROM: an ink square)

; --- Lines, frames, windows ------------------------------------------
glyph CH_HLINE,     $3A, $C0, $C0   ; a line across the middle
glyph CH_VLINE,     $25, $DD, $DD   ; chars14: a line down the left edge; ROM: the middle
glyph CH_EDGE_T,    $60, $E3, $E3   ; a line along the top (chars14: a blank with its rule)
glyph CH_EDGE_B,    $27, $E4, $E4   ; along the bottom
glyph CH_EDGE_L,    $25, $E5, $E5   ; along the left edge
glyph CH_EDGE_R,    $29, $E7, $E7   ; along the right edge
glyph CH_CORNER_TL, $23, $F0, $F0   ; square corners (chars14: along the cell's
glyph CH_CORNER_TR, $28, $EE, $EE   ;  edges, as CH_EDGE_*; ROM: lines through
glyph CH_CORNER_BL, $26, $ED, $ED   ;  the middle)
glyph CH_CORNER_BR, $2A, $FD, $FD
glyph CH_ROUND_TL,  $E8, $D5, $F0   ; rounded corners (chars14: thin, along the
glyph CH_ROUND_TR,  $E9, $C9, $EE   ;  edges, drawn into its spare $E8-$EB;
glyph CH_ROUND_BL,  $EA, $CA, $ED   ;  ROM: through the middle; text: for them,
glyph CH_ROUND_BR,  $EB, $CB, $FD   ;  square)
; a dialog's frame (frame.inc; docs/GUI.md, Dialogs): the title strip's
; ends and run, the sides, the bottom. chars14: thin lines along the cells'
; outer edges, the title bar's stripes; ROM graphics: the 2-pixel edge
; lines (the title strip: blanks and "=" in the title bar's colour); ROM
; text (no 2-pixel corners there): lines through the middle
glyph CH_DLG_TL,    $23, $A0, $F0
glyph CH_DLG_T,     $32, $BD, $C0
glyph CH_DLG_TR,    $28, $A0, $EE
glyph CH_DLG_L,     $25, $F4, $DD
glyph CH_DLG_R,     $29, $EA, $DD
glyph CH_DLG_BL,    $26, $CC, $ED
glyph CH_DLG_B,     $27, $EF, $C0
glyph CH_DLG_BR,    $2A, $FA, $FD
glyph CH_TEE_L,     $AB, $EB, $EB   ; tees: from the left edge ├, right ┤,
glyph CH_TEE_R,     $AB, $F3, $F3   ;  top ┬, bottom ┴ (chars14: for them, "+")
glyph CH_TEE_T,     $AB, $F2, $F2
glyph CH_TEE_B,     $AB, $F1, $F1
glyph CH_CROSS,     $AB, $DB, $DB   ; ┼ (chars14: for it, "+")
glyph CH_STRIPES,   $32, $BD, $BD   ; the title bar's stripes (ROM: for them, "=")
glyph CH_WINDOWS,   $36, $D7, $8F   ; windows, overlapping (ROM: for them, a circle, "O")

; --- Fills ------------------------------------------------------------
glyph CH_SOLID,     $00, $20, $20   ; solid ink
glyph CH_GREY,      $02, $E6, $E6   ; grey, 50% (chars14: $01-$04 four patterns)
glyph CH_DIAG,      $02, $E9, $DF   ; diagonal (chars14: for it, grey)
glyph CH_HALF_INK_R, $00, $61, $61  ; the right half ink, the left the paper (ROM: ▌ not
                                    ;  reversed; chars14: for it, solid ink)
glyph CH_HALF_INK_L, $00, $E1, $E1  ; the left half ink, the right the paper (ROM: ▌
                                    ;  reversed). MIDIPLAY's black keys

; --- Objects and text ---------------------------------------------------
glyph CH_FOLDER,    $0D, $DA, $AF   ; a folder (gfx: a diamond; text: "/")
glyph CH_PROG,      $0E, $D1, $AA   ; a program (chars14: a window; gfx: a ball; text: "*")
glyph CH_DOC,       $0E, $D7, $8F   ; a document (chars14: for it, a window - programs draw
                                    ;  their own; gfx: a circle; text: "O")
glyph CH_DISK,      $34, $E6, $E6   ; a disk, a disk image (chars14: for it, a box -
                                    ;  programs draw their own; ROM: grey)
glyph CH_LAYERS,    $36, $BD, $BD   ; a sound with layers, a stack (chars14: for it,
                                    ;  windows - KLANG draws its own; ROM: "=")
glyph CH_CHAIN,     $BE, $BE, $BE   ; a sound with a chain, an arrow on (for it, ">";
                                    ;  KLANG draws its own)
glyph CH_DIAMOND,   $AA, $DA, $AA   ; a diamond (for it, "*")
glyph CH_BULLET,    $AA, $D1, $AA   ; a bullet (for it, "*")
glyph CH_ELLIPSIS,  $3B, $AE, $AE   ; an ellipsis (ROM: for it, ".")
glyph CH_POUND,     $A3, $9C, $9C   ; the pound sign (chars14: for it, "#")
glyph CH_PI,        $A3, $DE, $A3   ; pi (for it, "#")
glyph CH_FEEDBACK,  $C0, $80, $80   ; the feedback corner, an @ (common/feedback.inc; chars14: its
                                    ;  @ with the paper, $C0, not $80, the one with a line along the top)
