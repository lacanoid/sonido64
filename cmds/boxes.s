; ===========================================================================
; boxes - filled boxes in random colours, as fast as possible: a demo, as
; the Amiga's "Boxes" (docs/SHELL.md, Commands)
;
;   BOXES             boxes until Q, then how many a second
;
; In a window in the mac64 skin (0.14; the user: "boxes: add mac64 GUI and
; raster. turbo button. bitmap mode"): the title bar with the close box,
; the button bar, the status line in chars14_mac (font.inc, copied to
; FONT), the boxes between them. The button bar:
;   BITMAP  the playfield in a hires bitmap or in text (B; lit: bitmap);
;           the boxes on it redrawn in the other mode
;   TURBO   a toggle (T or a click; lit while on): the CPU faster, the
;           U64's turbo (common/turbo.inc), or a C128's 2 MHz in the
;           borders (its VIC shows rubbish at 2 MHz, so only below and
;           above the picture); on a plain C64 (and x64sc) none: greyed,
;           and the status line says NO TURBO (on a U64 whose turbo
;           registers are off in its menu, T says so: 0.15)
;   SLOW    one box a frame (S or SPACE; lit: on)
;   CLEAR   the playfield back to the checkered ground (C)
;   PAPER   INK  the ground's two colours, a step on (P, I; SHIFT or the
;           right button: back; the wheel: both); they may be the same
;   FULL    full screen, the boxes alone (F or C= + F; again, or
;           RUN/STOP, back)
; Q, C= + Q, RUN/STOP or the close box quits. The status line: the two
; colours (a swatch and a name; a click steps them), the turbo, the boxes
; a second (once a second). The mouse (1351, port 1): the pointer
; (sprite 7) shows when it moves.
;
; The ground: a fine checker (alternate pixels, the Mac desktop's dither)
; of INK on PAPER. Both modes look alike, cell for cell:
;   BITMAP  hires, in VIC bank 1: a cell's 8 bytes at BITMAP, its
;           colours in its byte at BM_SCR (ink * 16 + paper). The ground:
;           $AA and $55 lines, INK * 16 + PAPER (CLEAR draws both). A box
;           its own two colours (0.17, the user: "differents colors for
;           tile backgrounds and foregrounds should give illusion of more
;           colors": pair) and a halftone (0.18, the user: "for more
;           colors in bitmap mode, try using some halftoning pattens
;           (like 5 for 2x2 pixel blocks)"): of each 2 x 2 pixels 0-4
;           ink (pat_e, pat_o: two bytes, the even lines' and the odd,
;           so the patterns tile), a level from lv_tab: 1-3 three in
;           four, 0 and 4 (solid paper, solid ink) one in four; those
;           two the colour byte alone (paper * $11, ink * $11: one store
;           a cell, 5 cycles), the others 8 bytes and the colours (45)
;   TEXT    in bank 0: a box's cells a glyph CH_LV + (level - 1) * 16 +
;           colour, levels 1-4 (0: 4), the same byte in the screen and
;           the colour RAM (two stores a cell): its set bits the box's
;           colour, the clear ones $D021, the ground's INK; the ground's
;           CH_DITHER, the checker as a glyph: its set bits PAPER (the
;           colour RAM), its clear ones INK ($D021, set for the
;           playfield by the list). B redraws the boxes in the other
;           mode, their levels kept: in text a box's paper is INK
; A box: its corners, its colours from a 16-bit xorshift (7, 9, 8),
; scaled to 40 columns and 20 rows (25 full screen) by tables; its
; columns filled one by one through 25 unrolled stores entered at its top
; row, an RTS put after its bottom row (the bitmap's halftone: fill_lo,
; fill_hi, 4 stores a row, twice).
;
; The split (common/raster.inc, bx_list): rows 0-1 and 24 the GUI (text,
; bank 0, COL_INK), rows 3-22 the playfield; rows 2 and 23 plain (all
; paper in both modes: CH_PLAIN, a solid glyph whose code is also the
; colour byte $F0 + COL_PAPER over an empty bitmap row), so the stores at
; PF_LINE and GUI_LINE (inside them) never show. Each WAIT stores $D011
; (bitmap or text), $DD00 (the bank) and $D021 (the ink); its values are
; list bytes, set by set_list for the mode (full screen: the playfield's
; at all three). At LOW_LINE the KERNAL's IRQ (keys, clock) and on a
; C128 its 2 MHz on; at TOP_LINE 1 MHz again.
;
; Memory: the program $0801-$37FF, the font $3800-$3F97, the pointer
; $3FC0; bank 1: the colours BM_SCR $4400-$47E7 (the pointer's sprite
; pointer at $47FF), the quit's TV $4800-$4DFF (lent), the bitmap
; $6000-$7F3F, the pointer's copy $7FC0.
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 0                 ; chars14_mac (docs/FONT.md): the chrome
        .include "font.inc"     ;  (and glyphs.inc)

.define BOXES_VERSION "0.19"

SCREEN  = $0400                 ; the text screen (bank 0)
COLRAM  = $D800
BM_SCR  = $4400                 ; the bitmap's colours (bank 1: as SCREEN)
BITMAP  = $6000                 ;  the bitmap ($D018's bit 3: +$2000)
FONT    = $3800                 ; chars14_mac, copied here (bank 0)
SPR_DATA = $3FC0                ; the pointer's sprite (ports.inc)
SPR_DATA1 = SPR_DATA + $4000    ;  its copy in bank 1
SPR_PTRS1 = BM_SCR + $3F8       ;  bank 1's sprite pointers
VIC_CTRL1  = $D011              ; bit 5: bitmap
VIC_RASTER = $D012
VIC_MEMSETUP = $D018            ; the screen, font and bitmap's places
VIC_BORDER = $D020
VIC_BG0    = $D021
VIC_CLKC128 = $D030             ; a C128's VIC-IIe: bit 0 2 MHz
VIC_NONE   = $D03F              ; (unused: the list's 2 MHz store, not a C128)
CIA1_PRA = $DC00                ; (ports.inc)
CIA2_PRA = $DD00                ; bits 0-1: the VIC's bank (3 - bank)
FONT_MEM = <(((SCREEN >> 6) & $F0) | ((FONT >> 10) & $0E)) ; $D018
        .assert (FONT_MEM & $08) <> 0 && ((BITMAP & $3FFF) = $2000), error, "the bitmap at $2000 of its bank"
        .assert (BM_SCR & $3FFF) = (SCREEN & $3FFF), error, "BM_SCR: SCREEN's place in bank 1"
CTRL_TXT = $1B                  ; $D011: text, 25 rows
CTRL_BM  = $3B                  ;  hires bitmap
CH_BLOCK = $A0                  ; a blank cell (all paper)
CH_LV   = $40                  ; $40-$7F: a box's glyphs, our own (the
                                ;  font's lined letters, not used here):
                                ;  levels 1-4, a colour each (its low nybble)
CH_PLAIN = $F0 | COL_PAPER      ; solid too: the plain rows
CH_DITHER = $F2                  ; the checker (set bits PAPER)
        .assert COL_PAPER < 2, error, "CH_PLAIN: $F0-$F1"
KEY_CBM_Q = $AB                 ; C= + Q, as GETIN gives it
KEY_CBM_F = $BB                 ; C= + F
KEY_CLOSE = $FF                 ; (the close box clicked)
BAR_ROW  = 1
STA_ROW  = 24
PF_TOP   = 3                    ; the playfield's rows in the window
PF_ROWS  = 20
TOP_LINE = 40                   ; above the picture: 1 MHz, the top's values
PF_LINE  = 70                   ; in row 2 (67-74): the playfield's
GUI_LINE = 238                  ; in row 23 (235-242): the GUI's again
LOW_LINE = 251                  ; below the picture: the KERNAL, 2 MHz

        .segment "ZEROPAGE"
cp:     .res 2                  ; (puts: the text)
pp:     .res 2                  ; the RTS's place in a fill
sp:     .res 2                  ; (pf_walk: the text screen; puts: where)
dp:     .res 2                  ; (pf_walk: the bitmap's colours)
        .segment "ZPFREE": zeropage ; ($FB: boxes.cfg)
RS_ZP:  .res 2                  ; (raster.inc)
ep:     .res 2                  ; (pf_walk: the colour RAM)

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"               ; 10 SYS 2061
        prog_info "+PNCEIDGKH #T"

        .segment "CODE"

start:  jsr sys_init            ; what quit gives back (app.inc)
        lda #<font_src          ; the font to FONT, 7 pages
        sta cp
        lda #>font_src
        sta cp+1
        lda #<FONT
        sta sp
        lda #>FONT
        sta sp+1
        ldx #7
        ldy #0
:       lda (cp),y
        sta (sp),y
        iny
        bne :-
        inc cp+1
        inc sp+1
        dex
        bne :-
        lda #<(FONT+CH_LV*8)    ; the boxes' glyphs: levels 1-4, 16 each
        sta sp
        lda #>(FONT+CH_LV*8)
        sta sp+1
        ldx #1
@lv:    ldy #0
:       lda pat_e,x
        sta (sp),y
        iny
        lda pat_o,x
        sta (sp),y
        iny
        bpl :-
        tya                     ; (128: the next level's)
        clc
        adc sp
        sta sp
        bcc :+
        inc sp+1
:       inx
        cpx #5
        bne @lv
        ldx #7                  ; our own: CH_PLAIN solid, the checker
:       lda #$FF
        sta FONT+CH_PLAIN*8,x
        lda #$AA                ; (the bitmap's lines inverted: set = paper)
        sta FONT+CH_DITHER*8,x
        lda #$55
        sta FONT+CH_DITHER*8-1,x
        lda #$FF
        sta FONT+CH_PLAIN*8-1,x
        dex
        dex
        bpl :-
        lda #$80                ; SHIFT + C= does not switch the font
        sta MODE                ;  (sys_quit gives it back)
        lda #FONT_MEM
        sta VIC_MEMSETUP
        lda #COL_INK
        sta VIC_BG0
        lda CIA2_PRA            ; the banks' values for $DD00
        and #$FC
        ora #3
        sta bank0
        and #$FC
        ora #2
        sta bank1
        lda #0
        sta full
        sta slow
        sta mode
        sta mb_prev
        sta NDX
        sta rate
        sta rate+1
        sta cnt
        sta cnt+1
        sta cnt+2
        sta cnt_l
        sta cnt_l+1
        sta cnt_l+2
        lda #COL_PAPER          ; the ground: the theme's ink on its paper
        sta paper
        lda #COL_INK
        sta ink
        jsr set_bg
        ldx #50                 ; frames a second
        lda app_caps
        and #CM_PAL
        bne :+
        ldx #60
:       stx fps
        stx sec_t
        jsr bm_init
        jsr tb_init
        jsr mouse_init
        jsr draw_screen
        jsr set_list
        lda VIC_RASTER          ; the seed: never 0
        ora #1
        sta seed
        lda TIME+2
        sta seed+1
        ldx #<bx_list
        ldy #>bx_list
        jsr rs_start
        sei                     ; the start's time
        lda TIME+2
        sta t0
        sta last_j
        lda TIME+1
        sta t0+1
        lda TIME
        sta t0+2
        cli

; one box: two columns, two rows (in order), a colour; its columns filled
box:    jsr rnd
        tax
        lda tab40,x
        sta x1
        jsr rnd
        tax
        lda tab40,x
        cmp x1                  ; x1 the left, xe the column after it
        bcs :+
        ldy x1
        sta x1
        tya
:       sta xe
        inc xe
        jsr rnd
        jsr row_of
        sta y1
        jsr rnd
        jsr row_of
        cmp y1                  ; y1 the top, y2 the bottom
        bcs :+
        ldy y1
        sta y1
        tya
:       sta y2
        jsr rnd                 ; the colours: the ink its low nybble
        tax
        and #$0F
        sta bink
        lda mode
        beq :+
        jsr pair                ; bitmap: and a paper
        sta bpair
:       lda seed                ; the halftone level (lv_tab): the
                                ;  generator's other byte
        and #7
        tax
        lda lv_tab,x
        sta blv
        ldy y1
        lda mode
        beq :+
        jmp box_bm
:       lda mul6,y              ; text: fill_tx + y1 * 6, two stores a row
        clc
        adc #<fill_tx
        sta @j+1
        lda #>fill_tx
        adc #0
        sta @j+2
        ldy y2
        lda mul6+1,y
        clc
        adc #<fill_tx
        sta pp
        lda #>fill_tx
        adc #0
        sta pp+1
        ldx blv                 ; the glyph (its level), and the colour
        lda tx_lv,x             ;  RAM's colour: its low nybble
        ora bink
        sta fv
        ldy #0                  ; an RTS after the bottom row's
        lda (pp),y
        sta pk
        lda #$60                ; (RTS)
        sta (pp),y
        lda fv
        ldx x1
@j:     jsr $FFFF               ; a column, top to bottom
        inx
        cpx xe
        bne @j
        lda pk                  ; the store there again
        ldy #0
        sta (pp),y
box_n:  inc cnt                 ; counted
        bne :+
        inc cnt+1
        bne :+
        inc cnt+2
:       lda slow                ; one a frame: to the list's next END
        beq @fast
        lda rs_frame
:       cmp rs_frame
        beq :-
@fast:  lda TIME+2              ; once a frame: the keys and the mouse
        cmp last_j
        beq :+
        sta last_j
        jsr poll
        bcc :+
        jmp done
:       jmp box

; box_bm: a box in the bitmap, Y = y1: a column at a time, its colours
; (fill_bm, X the column) and its 2x2 halftone (fill_lo, or fill_hi from
; column 32: Y the column * 8, then + 1, the even lines' byte, then the
; odd ones'); an RTS after the bottom row in all three. Levels 0 and 4
; (solid paper, solid ink) are colours alone: the byte paper * $11 or
; ink * $11 over any pattern, one store a cell (box_sol)
box_bm: lda blv
        beq @s0
        cmp #4
        bne @ht
        lda bpair               ; solid ink
        and #$F0
        sta tmp
        lsr a
        lsr a
        lsr a
        lsr a
        bpl @s                  ; (always)
@s0:    lda bpair               ; solid paper
        and #$0F
        sta tmp
        asl a
        asl a
        asl a
        asl a
@s:     ora tmp
        sta bpair
        jmp box_sol
@ht:    lda mul3,y              ; fill_bm + y1 * 3
        clc
        adc #<fill_bm
        sta @jc+1
        lda #>fill_bm
        adc #0
        sta @jc+2
        lda m12l,y              ; fill_lo + y1 * 12
        clc
        adc #<fill_lo
        sta el
        lda m12h,y
        adc #>fill_lo
        sta el+1
        ldy y2                  ; the RTS's places: pp, sp (lo), dp (hi)
        lda mul3+1,y
        clc
        adc #<fill_bm
        sta pp
        lda #>fill_bm
        adc #0
        sta pp+1
        lda m12l+1,y
        clc
        adc #<fill_lo
        sta sp
        lda m12h+1,y
        adc #>fill_lo
        sta sp+1
        lda sp
        clc
        adc #<FL_N
        sta dp
        lda sp+1
        adc #>FL_N
        sta dp+1
        ldy #0
        lda (pp),y
        sta pk
        lda (sp),y
        sta pkl
        lda (dp),y
        sta pkh
        lda #$60                ; (RTS)
        sta (pp),y
        sta (sp),y
        sta (dp),y
        ldx blv                 ; the values: the lines' bytes, the colours
        lda pat_e,x
        sta @pe+1
        lda pat_o,x
        sta @po+1
        lda bpair
        sta @pc+1
        lda x1
        cmp #32                 ; (from column 32: fill_hi)
        jsr @half
        ldx x1
@c:
@pc:    lda #0
@jc:    jsr $FFFF
        txa                     ; (columns 32-39: 0-56 in fill_hi)
        asl a
        asl a
        asl a
        tay
@pe:    lda #0
@j1:    jsr $FFFF
        iny
@po:    lda #0
@j2:    jsr $FFFF
        inx
        cpx xe
        beq @end
        cpx #32
        bne @c
        jsr @half               ; (carry set: fill_hi)
        jmp @c
@end:   ldy #0                  ; the stores there again
        lda pk
        sta (pp),y
        lda pkl
        sta (sp),y
        lda pkh
        sta (dp),y
        jmp box_n
@half:  lda el                  ; carry clear: fill_lo's entry, set: fill_hi's
        ldy el+1
        bcc :+
        adc #<(FL_N-1)          ; (carry set: + FL_N)
        pha
        tya
        adc #>FL_N
        tay
        pla
:       sta @j1+1
        sta @j2+1
        sty @j1+2
        sty @j2+2
        rts

; box_sol: a box of one colour in the bitmap (bpair), Y = y1: as 0.17's
; boxes, the cells' colours alone
box_sol:
        lda mul3,y
        clc
        adc #<fill_bm
        sta @j+1
        lda #>fill_bm
        adc #0
        sta @j+2
        ldy y2
        lda mul3+1,y
        clc
        adc #<fill_bm
        sta pp
        lda #>fill_bm
        adc #0
        sta pp+1
        ldy #0
        lda (pp),y
        sta pk
        lda #$60                ; (RTS)
        sta (pp),y
        lda bpair
        ldx x1
@j:     jsr $FFFF
        inx
        cpx xe
        bne @j
        lda pk
        ldy #0
        sta (pp),y
        jmp box_n

; pair: X a random byte, bink (its low nybble) the ink: A = ink * 16 +
; paper, the paper 3 times in 4 (X's top bits not 00) near the ink in
; brightness, 1 or 2 steps either side in by_luma (X's bits 4-5), so
; the checker is seen as a new colour; else any other colour
pair:   txa
        cmp #$40
        bcc @any
        lsr a
        lsr a
        lsr a
        lsr a
        and #3
        tay
        ldx bink
        lda luma_pos,x
        clc
        adc l_off,y
        cmp #16
        bcc :+
        lda luma_pos,x          ; (past an end: the other side)
        sec
        sbc l_off,y
:       tax
        lda by_luma,x
        bpl @p                  ; (always)
@any:   jsr rnd
        and #$0F
        cmp bink
        bne @p
        eor #1                  ; (never the ink itself)
@p:     sta bpap
        lda bink
        asl a
        asl a
        asl a
        asl a
        ora bpap
        rts
; the 16 colours by brightness (the VIC-II's luma levels, darkest
; first; pairs of a level side by side), and each colour's place there
by_luma:  .byte 0, 6, 9, 2, 11, 4, 8, 12, 14, 5, 10, 3, 15, 7, 13, 1
luma_pos: .byte 0, 15, 3, 11, 5, 9, 1, 13, 6, 2, 10, 4, 7, 14, 8, 12
l_off:    .byte <-2, <-1, 1, 2

; row_of: A (random) -> a row: 0-24 full screen, else PF_TOP and the 19
; below it
row_of: tax
        lda full
        beq :+
        lda tab25,x
        rts
:       lda tab20,x
        clc
        adc #PF_TOP
        rts

; ---------------------------------------------------------------------------
; Keys and the mouse

; poll: once a frame: the boxes a second, RUN/STOP, a click, a key;
; carry set: quit
poll:   dec sec_t               ; a second: the boxes in it
        bne @stop
        lda fps
        sta sec_t
        lda cnt
        sec
        sbc cnt_l
        sta rate
        lda cnt+1
        sbc cnt_l+1
        sta rate+1
        lda cnt+2
        sbc cnt_l+2
        beq :+
        lda #$FF                ; (more than 65535)
        sta rate
        sta rate+1
:       ldx #2
:       lda cnt,x
        sta cnt_l,x
        dex
        bpl :-
        jsr draw_rate
@stop:  lda STKEY               ; RUN/STOP: out of full screen, else quit
        cmp #$7F
        bne @in
:       lda STKEY               ; (let go first)
        cmp #$7F
        beq :-
        lda full
        beq @quit
        jsr do_full
        clc
        rts
@in:    jsr mouse
        bcs @key
        jsr GETIN
        bne @key
@none:  clc
        rts
@quit:  sec
        rts
@key:   cmp #'Q'
        beq @quit
        cmp #KEY_CBM_Q
        beq @quit
        cmp #KEY_CLOSE
        beq @quit
        ldx #KEYS_N-1
:       cmp key_tab,x
        beq @do
        dex
        bpl :-
        clc
        rts
@do:    jsr @call               ; the key's routine; then carry clear
        clc
        rts
@call:  lda key_hi,x            ; (RTS: there)
        pha
        lda key_lo,x
        pha
        rts

; the keys and their routines
key_tab: .byte ' ', 'S', 'F', KEY_CBM_F, 'B', 'T', 'C'
        .byte 'P', 'P'|$80, 'I', 'I'|$80
KEYS_N = * - key_tab
key_lo: .lobytes do_slow-1, do_slow-1, do_full-1, do_full-1, do_mode-1
        .lobytes do_turbo-1, do_clear-1, do_paper-1, do_paperb-1
        .lobytes do_ink-1, do_inkb-1
key_hi: .hibytes do_slow-1, do_slow-1, do_full-1, do_full-1, do_mode-1
        .hibytes do_turbo-1, do_clear-1, do_paper-1, do_paperb-1
        .hibytes do_ink-1, do_inkb-1

; do_slow: SPACE, S: a box a frame, or fast
do_slow:
        lda slow
        eor #1
        sta slow
        jmp redraw_bar

; do_full: F: full screen, or back
do_full:
        lda full
        eor #1
        sta full
        beq @back
        jsr bm_plain            ; (full: rows 2 and 23 checkered too)
        jsr clear_pf            ; the whole screen the ground
        jsr set_list
        clc
        rts
@back:  jsr bm_plain
        jsr draw_screen
        jsr set_list
        clc
        rts

; do_mode: B: the playfield in the other mode, its boxes redrawn there
; (into the memory not shown, then the list switched)
do_mode:
        lda mode
        bne :+
        lda #<op_tobm
        ldx #>op_tobm
        jsr pf_walk
        lda #1
        bne @set
:       lda #<op_totx
        ldx #>op_totx
        jsr pf_walk
        lda #0
@set:   sta mode
        jsr set_list
        jmp redraw_bar

; do_turbo: T: the turbo on or off (none: nothing)
do_turbo:
        lda tb_kind
        beq @menu
        lda tb_on
        eor #1
        sta tb_on
        jsr tb_apply
        jsr redraw_bar
        jmp draw_status
@r:     clc
        rts
@menu:  lda tb_menu             ; a U64, its turbo registers off in its
        beq @r                  ;  menu (0.15): the status line says so
        lda full                ;  (till it is drawn again)
        bne @r
        ldx #TB_ML-1
:       lda tb_msg,x
        sta SCREEN+STA_ROW*40+1,x
        lda #COL_BTN            ; (the swatches' cells too)
        sta COLRAM+STA_ROW*40+1,x
        dex
        bpl :-
        clc
        rts

; do_clear: C: the playfield the ground again
do_clear:
        jsr clear_pf
        clc
        rts

; do_paper, do_ink (and back): a colour a step on; the ground's cells
; recoloured, the boxes kept
do_paperb:
        lda #$FF
        .byte $2C               ; (BIT abs: skip the next)
do_paper:
        lda #1
        clc
        adc paper
        and #$0F
        sta paper
        jmp recolour
do_inkb:
        lda #$FF
        .byte $2C
do_ink: lda #1
        clc
        adc ink
        and #$0F
        sta ink
recolour:
        lda bg
        sta bg_old
        jsr set_bg
        lda #<op_recol
        ldx #>op_recol
        jsr pf_walk
        jsr set_list
        jmp draw_status

redraw_bar:
        lda full
        bne :+
        jsr draw_bar
:       clc
        rts

; mouse: the pointer follows the mouse; a click: carry set, A its key
; (shifted: the right button): a button's, the close box KEY_CLOSE, the
; status line's colours P and I, its turbo T
mouse:  jsr mouse_get
        lda mdx                 ; (mouse_get: the IRQ moved the pointer)
        ora mdy
        beq @still
        lda mouse_on
        bne @move
        inc mouse_on
        jsr pointer_on
        ldx #63                 ; the same in bank 1 (the bitmap's)
:       lda SPR_DATA,x
        sta SPR_DATA1,x
        dex
        bpl :-
        lda #SPR_DATA/64 & $FF
        sta SPR_PTRS1+PTR_SPR
@move:
@still: jsr wheel_key           ; the wheel: the value under the pointer
        bcs @wk
        lda in_p1               ; the buttons pressed now (not before)
        and #MB_LEFT|MB_RIGHT
        tax
        eor mb_prev
        stx mb_prev
        sta tmp
        txa
        and tmp
        beq @no
        sta tmp                 ; (the button)
        lda mouse_on
        beq @no
        lda full
        bne @no
        jsr mouse_cell
        lda mc_row
        bne :+
        lda mc_col              ; the close box
        bne @no
        lda #KEY_CLOSE
        sec
        rts
:       cmp #BAR_ROW
        bne :+
        ldx mc_col
        lda bar_key,x           ; the button there (0: none)
        bne @shift
@no:    clc
        rts
:       cmp #STA_ROW
        bne @no
        lda mc_col              ; the status line: 1-9 PAPER, 11-19 INK,
        ldx #2                  ;  21-29 TURBO
@sl:    cmp sta_col,x
        bcc @sn
        cmp sta_end,x
        bcc @sta
@sn:    dex
        bpl @sl
        bmi @no
@sta:   lda sta_key,x
@shift: ldx tmp
        cpx #MB_RIGHT
        bne :+
        ora #$80                ; the right button: as shifted
:       sec
@wk:    rts
wk_keys: .byte 'P', 'I'
WK_N = 2

sta_col: .byte 1, 11, 21
sta_end: .byte 10, 20, 30
sta_key: .byte 'P', 'I', 'T'

; ---------------------------------------------------------------------------
; The turbo (docs/SYS.md, Turbo)

; tb_init: which: the U64's (turbo.inc: its speed found, put back on
; quitting), else a C128's 2 MHz ($D030 there: not $FF; on at the start
; when the system's TURBO is AUTO or ON), else none
tb_init:
        lda #0
        sta tb_on
        sta tb_kind
        jsr tb_find
        sta tb_orig
        stx tb_menu             ; (1: a U64, off in its menu)
        bcc @c128
        lda #1
        sta tb_kind
        lda tb_orig
        beq :+
        lda #1
        sta tb_on
:       rts
@c128:  lda VIC_CLKC128
        cmp #$FF
        beq @r
        lda #2
        sta tb_kind
        lda #<VIC_CLKC128       ; the list's store: $D030
        sta l_clk1
        sta l_clk2
        lda KEEP_MARK           ; AUTO (BOXES is H) or ON
        cmp #'P'
        bne @r
        lda KEEP_PREFS
        and #KP_TURBO
        beq @r
        lda #1
        sta tb_on
@r:     rts

; tb_apply: the U64's register (the C128's: set_list, the list's byte)
tb_apply:
        lda tb_kind
        cmp #1
        bne set_list
        lda #0
        ldx tb_on
        beq :+
        lda #15
:       sta TB_REG
        rts

; set_list: the list's bytes for the mode: the playfield's at PF_LINE,
; the GUI's at TOP_LINE and GUI_LINE (full screen: the playfield's at all
; three); the C128's 2 MHz below the picture
set_list:
        ldx mode
        lda m_ctrl,x
        sta l_pfc
        lda bank0,x
        sta l_pfb
        lda ink
        sta l_pfi
        ldy full
        bne :+
        lda #CTRL_TXT           ; the GUI's
        ldx #0
        ldy #COL_INK
        jmp @set
:       lda l_pfc
        ldy ink
@set:   sta l_topc
        sta l_guic
        lda bank0,x
        sta l_topb
        sta l_guib
        sty l_topi
        sty l_guii
        lda #0
        ldx tb_kind
        cpx #2
        bne :+
        lda tb_on
:       sta l_clkv
        clc
        rts
m_ctrl: .byte CTRL_TXT, CTRL_BM

; ---------------------------------------------------------------------------
; The playfield

; set_bg: bg, the ground's byte in the bitmap: INK * 16 + PAPER
set_bg: lda ink
        asl a
        asl a
        asl a
        asl a
        ora paper
        sta bg
        rts

; clear_pf: the playfield the ground, in the mode shown
clear_pf:
        lda #<op_clear
        ldx #>op_clear
        ; (on to pf_walk)

; pf_walk: A/X a routine called for each cell of the playfield (rows
; PF_TOP.. or the whole screen), Y = 0, (sp) its text cell, (ep) its
; colour RAM, (dp) its bitmap colours
pf_walk:
        sta @op+1
        stx @op+2
        ldx full
        lda pf_off,x
        sta sp
        sta ep
        sta dp
        lda #>SCREEN
        clc
        adc pf_offh,x
        sta sp+1
        adc #>(COLRAM-SCREEN)
        sta ep+1
        lda sp+1
        adc #>(BM_SCR-SCREEN)
        sta dp+1
        lda pf_bl,x             ; (cp: the cell's 8 bytes in the bitmap)
        sta cp
        lda pf_bh,x
        sta cp+1
        lda pf_n,x
        sta wn
        lda pf_nh,x
        sta wn+1
        ldy #0
@op:    jsr $FFFF
        lda cp
        clc
        adc #8
        sta cp
        bcc :+
        inc cp+1
:       inc sp
        inc ep
        inc dp
        bne :+
        inc sp+1
        inc ep+1
        inc dp+1
:       lda wn
        bne :+
        dec wn+1
:       dec wn
        lda wn
        ora wn+1
        bne @op
        rts
pf_off:  .byte <(PF_TOP*40), 0
pf_offh: .byte >(PF_TOP*40), 0
pf_bl:   .byte <(BITMAP+PF_TOP*320), <BITMAP
pf_bh:   .byte >(BITMAP+PF_TOP*320), >BITMAP
pf_n:    .byte <(PF_ROWS*40), <1000
pf_nh:   .byte >(PF_ROWS*40), >1000

; the cells' routines (pf_walk)
op_clear:
        lda mode
        beq op_gtx
op_gbm: lda bg                  ; bitmap: the ground, level 2
        sta (dp),y
        lda #2
        jmp cell_lv
op_gtx: lda #CH_DITHER           ; text: the checker, paper
        sta (sp),y
        lda paper
        sta (ep),y
        rts
op_tobm:                        ; text to bitmap: a box's ink its colour,
        lda (sp),y              ;  its paper the ground's ink ($D021)
        cmp #CH_LV
        bcc op_gbm
        cmp #CH_LV+$40
        bcs op_gbm
        asl a
        asl a
        asl a
        asl a
        ora ink
        sta (dp),y
        lda (sp),y              ; the level: the code's high nybble - 3
        lsr a
        lsr a
        lsr a
        lsr a
        sec
        sbc #(CH_LV >> 4) - 1
        jmp cell_lv
op_totx:                        ; bitmap to text: the level and the ink
        lda (dp),y              ;  kept (level 0: the paper, solid)
        cmp bg
        bne @box
        lda (cp),y
        cmp #$AA
        bne @box
        iny
        lda (cp),y
        dey
        cmp #$55
        beq op_gtx
@box:   lda (dp),y              ; one colour (ink = paper): solid, level 4
        lsr a
        lsr a
        lsr a
        lsr a
        sta tmp
        lda (dp),y
        and #$0F
        cmp tmp
        beq @sol
        lda (cp),y              ; the even lines: $00 level 0, $AA 1-2,
        beq @l0                 ;  $FF 3-4; the odd: the higher if $55
        ldx #CH_LV              ;  ($AA) or $FF ($FF)
        cmp #$AA
        beq :+
        ldx #CH_LV+$20
        lda #$FF
        .byte $2C
:       lda #$55
        sta tmp
        iny
        lda (cp),y
        dey
        cmp tmp
        bne :+
        txa
        ora #$10
        tax
:       stx tmp
        lda (dp),y
        lsr a
        lsr a
        lsr a
        lsr a
        ora tmp
        bne @st                 ; (always)
@l0:    lda (dp),y
        and #$0F
@sol:   ora #CH_LV+$30
@st:    sta (sp),y
        sta (ep),y
        rts
op_recol:                       ; the ground's colours changed
        lda mode
        bne :+
        lda (sp),y
        cmp #CH_DITHER
        bne @r
        lda paper
        sta (ep),y
@r:     rts
:       lda (dp),y
        cmp bg_old
        bne @r
        lda bg
        sta (dp),y
        rts

; cell_lv: A = a level (0-4): the cell's 8 bytes at (cp) its pattern;
; Y = 0 after
cell_lv:
        tax
        ldy #6
:       lda pat_e,x
        sta (cp),y
        iny
        lda pat_o,x
        sta (cp),y
        dey
        dey
        dey
        bpl :-
        ldy #0
        rts

; bm_init: the bitmap: the checker ($AA on even lines, $55 on odd), all
; of it; rows 2 and 23 empty (bm_plain)
bm_init:
        lda #<BITMAP
        sta dp
        lda #>BITMAP
        sta dp+1
        ldx #32
        ldy #0
:       lda #$AA
        sta (dp),y
        iny
        lda #$55
        sta (dp),y
        iny
        bne :-
        inc dp+1
        dex
        bne :-
        ldx #7                  ; CH_PLAIN in bank 1's font place: solid
        lda #$FF                ;  (the split's first columns, PF_LINE and
:       sta BITMAP+$1800+CH_PLAIN*8,x ;  GUI_LINE, before both stores)
        dex
        bpl :-
        ; (on to bm_plain)

; bm_plain: the bitmap's rows 2 and 23: empty in the window (the plain
; rows: the cells' low nybble, paper), checkered full screen
bm_plain:
        ldx #0
:       lda #0
        ldy full
        beq :+
        txa
        and #1
        tay
        lda checker,y
:       sta BITMAP+2*320,x
        sta BITMAP+2*320+160,x
        sta BITMAP+23*320,x
        sta BITMAP+23*320+160,x
        inx
        cpx #160
        bne :--
        rts
checker: .byte $AA, $55

; ---------------------------------------------------------------------------
; Drawing

; draw_screen: the window: the title bar, the button bar, the plain rows,
; the playfield cleared, the status line
draw_screen:
        ldx #0
:       lda #CH_BLOCK
        sta SCREEN,x
        sta SCREEN+$100,x
        sta SCREEN+$200,x
        sta SCREEN+$2E8,x
        lda #COL_PAPER
        sta COLRAM,x
        sta COLRAM+$100,x
        sta COLRAM+$200,x
        sta COLRAM+$2E8,x
        inx
        bne :-
        lda #COL_FRAME
        sta VIC_BORDER
        ldx #39
:       lda #CH_STRIPES
        sta SCREEN,x
        lda #CH_PLAIN           ; the plain rows, in both banks
        sta SCREEN+2*40,x
        sta SCREEN+23*40,x
        sta BM_SCR+2*40,x
        sta BM_SCR+23*40,x
        dex
        bpl :-
        lda #CH_CLOSE
        sta SCREEN
        lda #CH_BLOCK
        sta SCREEN+1
        lda #<(SCREEN+2)
        sta sp
        lda #>(SCREEN+2)
        sta sp+1
        lda #<txt_title
        ldy #>txt_title
        jsr puts
        jsr clear_pf
        jsr draw_bar
        ; (on to draw_status)

; draw_status: the status line: PAPER and INK (a swatch, the name), the
; turbo, the boxes a second
draw_status:
        lda full
        bne @r
        ldx #39
:       lda #CH_BLOCK
        sta SCREEN+STA_ROW*40,x
        lda #COL_BTN
        sta COLRAM+STA_ROW*40,x
        dex
        bpl :-
        lda paper
        sta COLRAM+STA_ROW*40+1
        ldx #2
        jsr @name
        lda ink
        sta COLRAM+STA_ROW*40+11
        ldx #12
        jsr @name
        ldy tb_kind             ; NO TURBO, TURBO OFF, TURBO ON
        beq :+
        ldy #1
        lda tb_on
        beq :+
        iny
:       lda tb_lo,y
        sta cp
        lda tb_hi,y
        sta cp+1
        ldx #21
        ldy #0
:       lda (cp),y
        beq :+
        sta SCREEN+STA_ROW*40,x
        inx
        iny
        bne :-
:       lda #fbyte '/'          ; "/S" after the number
        sta SCREEN+STA_ROW*40+37
        lda #fbyte 'S'
        sta SCREEN+STA_ROW*40+38
        jmp draw_rate
@name:  asl a                   ; A = a colour, X = the column: its name
        asl a
        asl a
        tay
        lda #8
        sta tmp
:       lda col_names,y
        sta SCREEN+STA_ROW*40,x
        inx
        iny
        dec tmp
        bne :-
@r:     rts

; draw_rate: the boxes a second, 5 columns ending at 36
draw_rate:
        lda full
        bne @r
        ldx rate
        lda rate+1
        jsr dec16               ; (ASCII digits at d16_out, Y of them)
        ldx #4
:       dey
        bmi :+
        lda d16_out,y
        ora #$80                ; (ASCII digit to the font's)
        sta SCREEN+STA_ROW*40+32,x
        dex
        bpl :-
        bmi @r
:       lda #CH_BLOCK
:       sta SCREEN+STA_ROW*40+32,x
        dex
        bpl :-
@r:     rts

; draw_bar: the button bar: ^ the next letter a key's (lit when on), a
; space the paper
draw_bar:
        ldx #0                  ; X: the text, Y: the column
        ldy #0
        stx key
@n:     lda bar,x
        beq @rest
        inx
        cmp #'^'
        bne :+
        lda bar,x               ; ^X: the button's key is X
        sta key
        jsr is_lit
        sta bcol
        lda #COL_KEY
        sta kcol
        bne @n
:       cmp #' '
        bne :+
        lda #CH_BLOCK           ; between buttons: the paper, no key
        sta SCREEN+BAR_ROW*40,y
        lda #COL_PAPER
        sta COLRAM+BAR_ROW*40,y
        lda #0
        sta key
        sta bar_key,y
        iny
        bne @n
:       jsr scr_rev
        sta SCREEN+BAR_ROW*40,y
        lda bcol                ; lit or greyed: all of it; else the
        cmp #COL_BTN            ;  key's letter
        bne :+
        lda kcol
        bne :+
        lda bcol
:       sta COLRAM+BAR_ROW*40,y
        lda #0
        sta kcol
        lda key
        sta bar_key,y
        iny
        bne @n
@rest:  lda #CH_BLOCK           ; the rest of the row: paper
        sta SCREEN+BAR_ROW*40,y
        lda #COL_PAPER
        sta COLRAM+BAR_ROW*40,y
        lda #0
        sta bar_key,y
        iny
        cpy #40
        bcc @rest
        rts

; is_lit: A = a button's key: COL_ON when it is on, else COL_BTN; TURBO
; on a machine without one COL_PAPER, greyed (X, Y kept)
is_lit: cmp #'B'
        bne :+
        lda mode
        jmp @c
:       cmp #'T'
        bne :+
        lda tb_kind
        beq @none
        lda tb_on
        jmp @c
:       cmp #'S'
        bne @off
        lda slow
@c:     beq @off
        lda #COL_ON
        rts
@off:   lda #COL_BTN
        rts
@none:  lda #COL_PAPER
        rts

; puts: the text at A/Y (font codes, fcode; $00 at its end) at sp
puts:   sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        beq :+
        sta (sp),y
        iny
        bne :-
:       rts

; scr_rev: ASCII to a font code (the button bar's text)
scr_rev:
        cmp #$40
        bcc :+
        and #$3F
:       ora #$80
        rts

txt_title: fcode "BOXES  V", BOXES_VERSION, " "
        .byte 0
bar:    .byte " ^BITMAP ^TURBO ^SLOW ^CLEAR ^PAPER ^INK ^FULL", 0
tb_off: fcode "TURBO OFF"
        .byte 0
tb_onx: fcode "TURBO ON"
        .byte 0
tb_none: fcode "NO TURBO"
        .byte 0                 ; (0.15-0.16 ran on into tb_msg)
tb_msg:  fcode "ENABLE TURBO REGS IN U64 MENU  "  ; (to column 31: the rate after)
TB_ML = * - tb_msg
        .byte 0
tb_lo:  .byte <tb_none, <tb_off, <tb_onx
tb_hi:  .byte >tb_none, >tb_off, >tb_onx
col_names:
        fcode "BLACK   WHITE   RED     CYAN    PURPLE  GREEN   BLUE    YELLOW  "
        fcode "ORANGE  BROWN   LT.RED  DK.GREY GREY    LT.GREENLT.BLUE LT.GREY "

; ---------------------------------------------------------------------------
; done: the time it took, the TV off, the screen back, how many a second

done:   lda mode                ; the playfield in text (the TV's), at 1 MHz
        beq :+
        lda #<op_totx
        ldx #>op_totx
        jsr pf_walk
        lda #0
        sta mode
:       lda #0
        sta tb_on               ; (the C128's: its byte in the list)
        jsr set_list
        lda rs_frame            ; (a frame of it seen)
:       cmp rs_frame
        beq :-
        sei                     ; the frames since the start
        lda TIME+2
        sec
        sbc t0
        sta den
        lda TIME+1
        sbc t0+1
        sta den+1
        lda TIME
        sbc t0+2
        sta den+2
        cli
        jsr sys_tvoff           ; the TV off (xdos64, app.inc)
        jsr sys_back            ; the machine as it was (app.inc), the
                                ;  screen cleared
        lda #0                  ; boxes x frames a second / frames
        sta num
        sta num+1
        sta num+2
        sta num+3
        ldy fps
:       lda num
        clc
        adc cnt
        sta num
        lda num+1
        adc cnt+1
        sta num+1
        lda num+2
        adc cnt+2
        sta num+2
        bcc :+
        inc num+3
:       dey
        bne :--
        lda den                 ; (no time at all: none to divide by)
        ora den+1
        ora den+2
        bne :+
        inc den
:       jsr div
        lda #<txt_boxes
        ldy #>txt_boxes
        jsr cputs
        ldx num                 ; how many a second
        lda num+1
        jsr prt16
        lda #<txt_rate
        ldy #>txt_rate
        jsr cputs
        lda den                 ; the seconds: frames / frames a second
        sta num
        lda den+1
        sta num+1
        lda den+2
        sta num+2
        lda #0
        sta num+3
        sta den+1
        sta den+2
        lda fps
        sta den
        jsr div
        ldx num
        lda num+1
        jsr prt16
        lda #<txt_secs
        ldy #>txt_secs
        jmp cputs               ; (then READY: the shell comes back)

; ---------------------------------------------------------------------------
; Quitting: the machine as it was (common/app.inc)

APP_QUITFX = $4800              ; the TV off on quitting: 6 pages lent (bank 1)
APP_TVOFF = 1
QUIT_HOOK = 1
quit_hook:
        jsr rs_stop             ; the IRQ (sys_back the VIC's registers)
        lda bank0               ; bank 0 (the list may have left bank 1)
        sta CIA2_PRA
        lda #0
        sta VIC_SPRXHI
        lda tb_kind
        cmp #2
        bne :+
        lda #0                  ; the C128 at 1 MHz
        sta VIC_CLKC128
        rts
:       cmp #1
        bne :+
        lda tb_orig             ; the U64's speed as found
        sta TB_REG
:       rts
        .include "app.inc"

; rnd: A = the next of a 16-bit xorshift (7, 9, 8)
rnd:    lda seed+1
        lsr a
        lda seed
        ror a
        eor seed+1
        sta seed+1
        ror a
        eor seed
        sta seed
        eor seed+1
        sta seed+1
        rts

; div: num (4 bytes) / den (3 bytes): num the quotient, rem the rest
div:    lda #0
        sta rem
        sta rem+1
        sta rem+2
        ldx #32
@l:     asl num
        rol num+1
        rol num+2
        rol num+3
        rol rem
        rol rem+1
        rol rem+2
        lda rem
        sec
        sbc den
        tay
        lda rem+1
        sbc den+1
        sta tmp
        lda rem+2
        sbc den+2
        bcc @n
        sta rem+2
        lda tmp
        sta rem+1
        sty rem
        inc num
@n:     dex
        bne @l
        rts

; cputs: the text at A/Y ($00 at the end) through CHROUT
cputs:  sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        beq :+
        jsr CHROUT
        iny
        bne :-
:       rts

txt_boxes: .byte "BOXES V", BOXES_VERSION, ": ", 0
txt_rate:  .byte " A SECOND FOR ", 0
txt_secs:  .byte " SECONDS", $0D, 0

; the fills: A into column X of rows 0-24, unrolled; entered at a box's
; top row, left at its bottom by an RTS put after it. In RAM (changed).
; Text: the glyph and its colour, the same byte (10 cycles a cell)
fill_tx:
        .repeat 25, i
        sta SCREEN + i*40,x
        sta COLRAM + i*40,x
        .endrepeat
        rts
; bitmap: the cell's colours (5 cycles a cell)
fill_bm:
        .repeat 25, i
        sta BM_SCR + i*40,x
        .endrepeat
        rts
        .assert >fill_bm <> 0, error, "fill_bm"
; bitmap: the halftone, the even lines (X the column * 8) or the odd
; (+ 1) of rows 0-24, Y the column * 8 (20 cycles a row, 40 a cell);
; fill_hi columns 32-39
fill_lo:
        .repeat 25, i
        sta BITMAP + i*320 + 0,y
        sta BITMAP + i*320 + 2,y
        sta BITMAP + i*320 + 4,y
        sta BITMAP + i*320 + 6,y
        .endrepeat
        rts
FL_N = * - fill_lo
fill_hi:
        .repeat 25, i
        sta BITMAP + i*320 + 256,y
        sta BITMAP + i*320 + 258,y
        sta BITMAP + i*320 + 260,y
        sta BITMAP + i*320 + 262,y
        .endrepeat
        rts
mul3:   .repeat 26, i
        .byte i*3
        .endrepeat
; the 2x2 halftones: level 0-4 the pixels of a 2 x 2 block set (ink),
; the even lines' byte and the odd lines'
pat_e:  .byte $00, $AA, $AA, $FF, $FF
pat_o:  .byte $00, $00, $55, $55, $FF
lv_tab: .byte 0, 1, 1, 2, 2, 3, 3, 4 ; a box's level, from 3 random bits
tx_lv:  .byte CH_LV+$30, CH_LV, CH_LV+$10, CH_LV+$20, CH_LV+$30 ; (text:
                                ;  level 0 solid: 4)
m12l:   .repeat 26, i
        .byte <(i*12)
        .endrepeat
m12h:   .repeat 26, i
        .byte >(i*12)
        .endrepeat
mul6:   .repeat 26, i
        .byte i*6
        .endrepeat
; a random byte scaled: to a column (0-39), to a row (0-24, 0-19)
tab40:  .repeat 256, i
        .byte i*40/256
        .endrepeat
tab25:  .repeat 256, i
        .byte i*25/256
        .endrepeat
tab20:  .repeat 256, i
        .byte i*20/256
        .endrepeat

PORTS_IRQ = 1                   ; the pointer moved by the IRQ (bx_list)
PORTS_WHEEL = 1
        .include "ports.inc"
        .include "wheelkey.inc"
        .include "turbo.inc"
        .include "decimal.inc"   ; dec16, prt16: our own LINPRT
        .include "raster.inc"    ; the split (docs/RASTER.md)

; bx_list: the frame: at TOP_LINE 1 MHz and the top's values (the GUI's;
; full screen the playfield's), at PF_LINE the playfield's, at GUI_LINE
; the GUI's again; at LOW_LINE the C128's 2 MHz (if on) and the KERNAL.
; The bytes set by set_list
bx_list:
        RS_WAIT TOP_LINE
l_clk1 = *                      ; (the address: $D030 on a C128)
        RS_POKE VIC_NONE, 0
l_topc = * + 2
        RS_POKE VIC_CTRL1, CTRL_TXT
l_topb = * + 2
        RS_POKE CIA2_PRA, 0
l_topi = * + 2
        RS_POKE VIC_BG0, COL_INK
        RS_WAIT PF_LINE         ; (the bank first: CH_PLAIN in bank 1 too)
l_pfb = * + 2
        RS_POKE CIA2_PRA, 0
l_pfc = * + 2
        RS_POKE VIC_CTRL1, CTRL_TXT
l_pfi = * + 2
        RS_POKE VIC_BG0, COL_INK
        RS_WAIT GUI_LINE        ; (text first, bank 1's CH_PLAIN; then bank 0)
l_guic = * + 2
        RS_POKE VIC_CTRL1, CTRL_TXT
l_guib = * + 2
        RS_POKE CIA2_PRA, 0
l_guii = * + 2
        RS_POKE VIC_BG0, COL_INK
        RS_WAIT LOW_LINE
l_clk2 = *
l_clkv = * + 2
        RS_POKE VIC_NONE, 0
        RS_CALL mouse_frame     ; the mouse, the pointer (ports.inc)
        RS_KERNAL
        RS_END

; the font (chars14_mac's codes $00-$DF), copied to FONT at the start
        .segment "FONT"
font_src: .incbin "chars14_mac.bin", 0, $E0*8

        .segment "BSS"
mode:    .res 1                 ; 0 text, 1 bitmap
full:    .res 1                 ; 1: full screen, the boxes alone
slow:    .res 1                 ; a box a frame
paper:   .res 1                 ; the ground's colours
ink:     .res 1
bg:      .res 1                 ;  as a bitmap cell's byte
bg_old:  .res 1
bank0:   .res 1                 ; $DD00: bank 0
bank1:   .res 1                 ;  bank 1 (after bank0: set_list)
tb_menu: .res 1                 ; 1: a U64, its turbo registers off (tb_find)
tb_kind: .res 1                 ; the turbo: 0 none, 1 the U64's, 2 a C128's
tb_on:   .res 1
tb_orig: .res 1                 ; the U64's speed as found
fps:     .res 1                 ; frames a second
sec_t:   .res 1                 ;  frames to the next second
rate:    .res 2                 ; boxes in the last second
cnt_l:   .res 3                 ;  the count then
seed:    .res 2
x1:      .res 1
xe:      .res 1                 ; the column after the box
y1:      .res 1
y2:      .res 1
bink:    .res 1                 ; a box's ink, its paper (pair)
bpap:    .res 1
bpair:   .res 1                 ;  as a bitmap cell's byte
blv:     .res 1                 ;  its halftone level, 0-4
el:      .res 2                 ;  fill_lo's entry
pkl:     .res 1                 ;  the stores the RTSs replaced
pkh:     .res 1
fv:      .res 1                 ; the fill's byte
pk:      .res 1                 ; the store the RTS replaced
cnt:     .res 3                 ; boxes so far
t0:      .res 3                 ; the jiffy clock at the start (low first)
num:     .res 4
den:     .res 3
rem:     .res 3
tmp:     .res 1
wn:      .res 2                 ; (pf_walk: cells left)
key:     .res 1                 ; (draw_bar)
kcol:    .res 1
bcol:    .res 1
last_j:  .res 1                 ; the jiffy clock when last polled
mb_prev: .res 1                 ; the buttons, as last seen
pc_t:    .res 1                 ; (ports.inc)
pc_w:    .res 1
bar_key: .res 40                ; the key of the button in each column
