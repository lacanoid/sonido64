; ===========================================================================
; puzzle - the 15 puzzle, as the classic Mac OS desk accessory "Puzzle": a
; game (docs/SHELL.md, Commands)
;
;   PUZZLE            the puzzle until Q
;
; A picture cut into 4 x 4 tiles, one of them taken out: the hole. A tile
; next to the hole slides into it; put the picture together again. In the
; button bar:
;   NEW      shuffle: random moves from the picture put together (so it
;            can always be solved), shown as they are made
;   PICTURE  the next picture (shifted, or the right button: the one
;            before): a sunset, a cat, a house, the C64's own screen and
;            the numbers 1-15, as on the Mac
;   SOLVE    the tiles back in their places
;   QUIT
; The cursor keys move the tile beside the hole that way (CRSR right: the
; one on its left); a click on a tile in the hole's row or column slides
; it and those between it and the hole, as the Mac did. A joystick in port
; 2 is the cursor keys, fire NEW (as RETURN). C= + N is NEW too; Q, C= + Q,
; RUN/STOP or the close box quits. The status line counts the moves; when
; the picture is whole again the hole is filled, the status line says in
; how many moves, and a fanfare plays.
;
; In a window in the mac64 skin (docs/GUI.md; 0.06, the user: "convert
; puzzle to use mac64 skin"): the title bar, the button bar, the status
; line in chars14_mac (font.inc, copied to FONT at the start), the board
; in a grey tray. The mouse (1351, port 1): the pointer (sprite 7) shows
; when it moves. Once a frame, below the board (at the display list's
; END): the tiles moved, the sound driver, the keys and the mouse. A tile
; slides in steps of a frame (2 columns or a row).
;
; The pictures (puzzle_tab.inc, made by tools/puzzle_tab.py) are block
; graphics in the ROM's upper case set: each cell its own colour on the
; picture's background colour. So the screen is split by a display list
; (common/raster.inc, pz_list): at PIC_LINE (row 2, the tray's top edge)
; $D018 the ROM's set and $D021 the picture's colour, at INK_LINE (row
; 23, its bottom edge) our font and COL_INK again. Both rows are plain
; cells ($A0: all paper in either font, whatever $D021), so the split
; never shows. A picture is unpacked (its runs) into pic_chr and pic_col,
; 32 x 20 cells, from which the tiles are drawn.
;
; Sounds: the sound driver in its small form (src/sound.s, SND_SMALL, as
; in xdos64) built in, with PUZZLE's own table (sfx_tab): a slide, a move
; refused, the shuffle, a picture changed, SOLVE, and the fanfare (two
; voices, each a chain of notes).
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 0                 ; chars14_mac (docs/FONT.md): the chrome
        .include "font.inc"     ;  (and glyphs.inc)

.define PUZZLE_VERSION "0.06"

SCREEN  = $0400
COLRAM  = $D800
VIC_CTRL1  = $D011              ; bit 7: the raster's bit 8
VIC_RASTER = $D012
                                ; (VIC_SPREN, $D015: ports.inc's)
VIC_MEMSETUP = $D018            ; the screen and character set's places
VIC_BORDER = $D020
VIC_BG0    = $D021
CH_BLOCK = $A0                  ; a reversed space: the cell all colour
CIA1_PRA = $DC00                ; (ports.inc)
FONT     = $3800                ; chars14_mac, copied here (VIC bank 0)
SPR_DATA = $3FC0                ; the pointer's sprite (ports.inc)
FONT_MEM = <(((SCREEN >> 6) & $F0) | ((FONT >> 10) & $0E)) ; $D018: ours
ROM_MEM  = <(((SCREEN >> 6) & $F0) | $04)  ;  the ROM's upper case set
KEY_CBM_Q = $AB                 ; C= + Q, as GETIN gives it
KEY_CBM_N = $AA                 ; C= + N
KEY_CLOSE = $FF                 ; (the close box clicked)
KEY_TILE  = $FE                 ; (a tile clicked: click_pos)
KEY_RIGHT = $1D                 ; the cursor keys
KEY_LEFT  = $9D
KEY_DOWN  = $11
KEY_UP    = $91
BAR_ROW  = 1
STA_ROW  = 24

; the board: 4 x 4 tiles of TW x TH cells, in a tray one cell wide
TW = 8
TH = 5
BX = 4                          ; the board's top left cell
BY = 3
HOLE = 15                       ; the piece taken out (bottom right)
HOLE_COL = COL_FRAME             ; the hole: the tray seen through it
PIC_LINE = 70                   ; the ROM's set: in row 2 (lines 67-74)
INK_LINE = 238                  ;  ours again: in row 23 (235-242)
SHUF_N = 120                    ; NEW's random moves, 2 a frame

; PUZZLE's sounds (sfx_tab's rows)
S_SLIDE   = 0
S_DENIED  = 1
S_SHUFFLE = 2
S_PICTURE = 3
S_SOLVE   = 4                   ; (and 5 after it)
S_FANFARE = 6                   ; (6-10 a chain on voice 1)
S_BASS    = 11                  ; (11-13 a chain on voice 2)

; the status line says
ST_HINT  = 0                    ; how to start
ST_MOVES = 1                    ; the moves so far
ST_SOLVED = 2                   ; solved, in so many moves
ST_SHUF  = 3                    ; shuffling

        .segment "ZEROPAGE"
cp:     .res 2                  ; (puts; draw_piece: the colours)
dp:     .res 2                  ; (puts: where on the screen)
sp:     .res 2                  ; (draw_piece, unpack: the source)
ep:     .res 2                  ; (the colour RAM, as dp the screen)
        .segment "ZPFREE": zeropage ; ($FB: puzzle.cfg)
RS_ZP:  .res 2                  ; (raster.inc)

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"               ; 10 SYS 2061
        prog_info "+PNCEIDJGKH #T"

        .segment "CODE"

start:  jsr sys_init            ; what quit gives back (app.inc)
        lda #<font_src          ; the font to FONT, 7 pages
        sta sp
        lda #>font_src
        sta sp+1
        lda #<FONT
        sta dp
        lda #>FONT
        sta dp+1
        ldx #7
        ldy #0
:       lda (sp),y
        sta (dp),y
        iny
        bne :-
        inc sp+1
        inc dp+1
        dex
        bne :-
        lda #$80                ; SHIFT + C= does not switch the font
        sta MODE                ;  (sys_quit gives it back)
        lda #FONT_MEM           ; the screen at $0400, our font above the
        sta VIC_MEMSETUP        ;  board (the display list: the ROM's on it)
        lda #COL_INK            ; (black or white: the ink)
        sta VIC_BG0
        lda #0
        sta mb_prev
        sta NDX
        sta pic
        sta shuf
        sta a_on
        sta s_cnt
        sta jk_dir
        sta jk_fire
        lda TIME+2              ; the random numbers' start
        ora #1
        sta seed
        lda VIC_RASTER
        sta seed+1
        jsr snd_init
        jsr mouse_init
        jsr solved              ; the picture whole
        lda #ST_HINT
        sta status
        jsr unpack
        jsr draw_screen
        ldx #<pz_list           ; the split: the display list
        ldy #>pz_list
        jsr rs_start

; the loop, once a frame (the list's END, below the board): the work
loop:   lda rs_frame
:       cmp rs_frame
        beq :-
        jsr snd_tick
        jsr step
        jsr poll
        bcs quit
        jmp loop

; quit: quiet, the pointer off, the screen and its colours as they were
quit:   jmp sys_quit            ; the machine as it was (app.inc)
QUIT_HOOK = 1
quit_hook:
        jsr rs_stop             ; the IRQ (sys_back the VIC's registers)
        lda #0
        sta VIC_SPRXHI
        rts

; ---------------------------------------------------------------------------
; Quitting: the machine as it was (common/app.inc)

        .include "app.inc"

; ---------------------------------------------------------------------------
; The game

; step: once a frame: the shuffle (2 moves), or the tile sliding, or the
; next tile of a slide
step:   lda shuf
        beq @anim
        jsr shuffle_move
        jsr shuffle_move
        dec shuf
        bne @r
        jsr is_solved           ; (by chance whole again: on a little)
        bne :+
        lda #10
        sta shuf
        rts
:       lda #ST_MOVES
        sta status
        jmp draw_status
@anim:  lda a_on
        beq @next
        jmp slide_frame
@next:  lda s_cnt               ; a slide: its next tile
        beq @r
        dec s_cnt
        lda s_dir
        jsr can_move
        bcs @stop
        jmp slide_start
@stop:  lda #0
        sta s_cnt
@r:     rts

; can_move: A = a direction: 0 the tile left of the hole moves right, 1
; the one right of it left, 2 the one above down, 3 the one below up.
; Carry clear: there is one, X its place; set: the hole is at the edge
can_move:
        tay
        lda hole
        and d_mask,y
        cmp d_edge,y
        beq @no
        lda hole
        clc
        adc d_step,y
        tax
        clc
        rts
@no:    sec
        rts

; move: X = a tile's place next to the hole: the tile into the hole, the
; hole where it was (the board only)
move:   lda board,x
        ldy hole
        sta board,y
        lda #HOLE
        sta board,x
        stx hole
        rts

; shuffle_move: a random move, not back the way the last one came
shuffle_move:
@again: jsr random
        and #3
        tay
        eor #1
        cmp s_last
        beq @again
        tya
        jsr can_move
        bcs @again
        sty s_last
        lda hole
        pha
        jsr move
        pla                     ; the tile where the hole was, the hole
        tax
        jsr draw_pos
        ldx hole
        jmp draw_pos

; random: A = a random byte (a 16-bit Galois LFSR; X used)
random: ldx #8                  ; (8 steps: a new byte)
@bit:   lsr seed+1
        ror seed
        bcc :+
        lda seed+1
        eor #$B4
        sta seed+1
:       dex
        bne @bit
        lda seed
        rts

; try_slide: A = a direction, Y = how many tiles: slide them (one after
; the other), or the refused sound
try_slide:
        sta s_dir
        sty s_cnt
        jsr can_move
        bcc :+
        lda #0
        sta s_cnt
denied: lda #S_DENIED
        jmp snd_play
:       rts

; slide_start: X = the place of the tile next to the hole: a move begins.
; From a whole picture: the hole opened, the count from 0
slide_start:
        stx a_from
        lda complete
        beq :+
        lda #0
        sta complete
        sta moves
        sta moves+1
        lda #ST_MOVES
        sta status
        txa
        pha
        ldx hole
        jsr draw_pos            ; (the hole now shown)
        pla
        tax
:       lda board,x
        sta a_piece
        lda hole                ; the direction it slides
        sec
        sbc a_from
        ldy #0
        cmp #1
        beq @d
        iny
        cmp #$FF
        beq @d
        iny
        cmp #4
        beq @d
        iny
@d:     lda sl_step_lo,y
        sta a_step
        lda sl_step_hi,y
        sta a_step+1
        lda sl_frames,y
        sta a_on
        ldx a_from
        lda pos_lo,x
        sta a_at
        lda pos_hi,x
        sta a_at+1
        jsr move                ; (the board: the tile in the hole now)
        lda #S_SLIDE
        jsr snd_play
        ; (on to slide_frame: its first step now)

; slide_frame: the sliding tile a step on: where it was the hole, then
; the tile at its new place; at the last step the move is done
slide_frame:
        ldx a_from
        jsr pos_dp
        jsr draw_hole
        lda a_at
        clc
        adc a_step
        sta a_at
        sta dp
        lda a_at+1
        adc a_step+1
        sta a_at+1
        sta dp+1
        lda a_piece
        jsr draw_piece
        dec a_on
        bne @r
        sed                     ; a move more (BCD)
        lda moves
        clc
        adc #1
        sta moves
        lda moves+1
        adc #0
        sta moves+1
        cld
        bcc :+
        lda #$99                ; (9999 at most)
        sta moves
        sta moves+1
:       jsr is_solved
        bne @show
        lda #0                  ; whole again: the hole filled, a fanfare
        sta s_cnt
        lda #1
        sta complete
        ldx hole
        jsr draw_pos
        lda #ST_SOLVED
        sta status
        lda #S_FANFARE
        jsr snd_play
        lda #S_BASS
        jsr snd_play
@show:  jmp draw_status
@r:     rts

; click_tile: A = a tile's place clicked: if in the hole's row or column,
; it and those between it and the hole slide
click_tile:
        sta tmp
        eor hole
        beq @no                 ; (the hole itself)
        and #$0C
        bne @col
        lda tmp                 ; the same row: left or right of the hole
        sec
        sbc hole
        bcs :+
        eor #$FF                ; (left of it: hole - place tiles, right)
        adc #1
        tay
        lda #0
        jmp try_slide
:       tay
        lda #1
        jmp try_slide
@col:   lda tmp
        eor hole
        and #$03
        bne @no
        lda tmp                 ; the same column: above or below
        sec
        sbc hole
        bcs :+
        eor #$FF
        adc #1
        lsr a
        lsr a
        tay
        lda #2
        jmp try_slide
:       lsr a
        lsr a
        tay
        lda #3
        jmp try_slide
@no:    jmp denied

; is_solved: Z set when every tile is in its place
is_solved:
        ldx #15
:       txa
        cmp board,x
        bne @r
        dex
        bpl :-
        lda #0
@r:     rts

; solved: the tiles in their places, the picture whole
solved: ldx #15
:       txa
        sta board,x
        dex
        bpl :-
        lda #HOLE
        sta hole
        lda #1
        sta complete
        lda #0
        sta s_cnt
        sta a_on
        sta moves
        sta moves+1
        rts

; new_game: from the picture whole (the hole open), SHUF_N random moves
new_game:
        jsr solved
        lda #0
        sta complete
        lda #$FF
        sta s_last
        lda TIME+2              ; (mixed with the time)
        eor seed
        ora #1
        sta seed
        lda #SHUF_N/2
        sta shuf
        lda #ST_SHUF
        sta status
        jsr draw_board
        jsr draw_status
        lda #S_SHUFFLE
        jmp snd_play

; new_pic: A = +1 or -1: the next picture or the one before
new_pic:
        clc
        adc pic
        bpl :+
        lda #NPIC-1
:       cmp #NPIC
        bcc :+
        lda #0
:       sta pic
        jsr unpack
        jsr draw_board
        jsr draw_status
        lda #S_PICTURE
        jmp snd_play

; ---------------------------------------------------------------------------
; Keys and the mouse

; poll: RUN/STOP, a key, the mouse; carry set: quit. While the tiles move
; the keys wait in their buffer, and a click counts for nothing
poll:   lda STKEY               ; RUN/STOP: quit
        cmp #$7F
        bne @in
:       lda STKEY               ; (let go first)
        cmp #$7F
        beq :-
        sec
        rts
@in:    jsr mouse               ; (it reads the ports)
        php
        pha
        jsr joy_keys            ; the joystick in port 2: keys
        pla
        plp
        bcs @click
        lda shuf                ; busy: the keys wait
        ora a_on
        ora s_cnt
        bne @none
        jsr GETIN
.ifdef FEEDBACK
        jsr fb_key              ; C= + B, C= + @, a click on the @: feedback
.endif
        bne @key
@none:  clc
        rts
@click: tax
        lda shuf
        ora a_on
        ora s_cnt
        bne @none
        txa
@key:   cmp #'Q'
        beq @quit
        cmp #KEY_CBM_Q
        beq @quit
        cmp #KEY_CLOSE
        beq @quit
        cmp #'N'
        beq @new
        cmp #KEY_CBM_N
        beq @new
        cmp #$0D                ; (RETURN: the joystick's fire)
        beq @new
        cmp #'P'
        bne :+
        lda #1
        jmp @pic
:       cmp #'P'|$80            ; shifted, the right button
        bne :+
        lda #$FF
@pic:   jsr new_pic
        clc
        rts
:       cmp #'S'
        bne :+
        jsr solved
        jsr draw_board
        lda #ST_HINT
        sta status
        jsr draw_status
        lda #S_SOLVE
        jsr snd_play
        clc
        rts
:       cmp #KEY_TILE
        bne :+
        lda click_pos
        jsr click_tile
        clc
        rts
:       ldx #3                  ; the cursor keys
:       cmp crsr_key,x
        beq @crsr
        dex
        bpl :-
        clc
        rts
@crsr:  txa
        ldy #1
        jsr try_slide
        clc
        rts
@new:   jsr new_game
        clc
        rts
@quit:  sec
        rts

; mouse: the pointer follows the mouse; a click on a button: carry set, A
; its key (shifted: the right button), on the close box KEY_CLOSE, on the
; board KEY_TILE (click_pos the tile's place)
mouse:  jsr read_ports
        lda in_potx
        ldy mx_old
        jsr mdelta
        sty mx_old
        sta mdx
        lda in_poty
        ldy my_old
        jsr mdelta
        sty my_old
        eor #$FF
        clc
        adc #1
        sta mdy
        ora mdx
        beq @still
        lda mouse_on
        bne @move
        inc mouse_on
        jsr pointer_on
@move:  lda mdx
        ldx #0
        jsr move_axis
        lda mdy
        ldx #2
        jsr move_axis
        jsr pointer_pos
@still: lda in_p1               ; the buttons pressed now (not before)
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
        jsr mouse_cell
        lda mc_row
        bne :+
        lda mc_col              ; the close box
        bne @no
        lda #KEY_CLOSE
        sec
        rts
:       cmp #BAR_ROW
        bne @board
        ldx mc_col
        lda bar_key,x           ; the button there (0: none)
        beq @no
        ldx tmp
        cpx #MB_RIGHT
        bne :+
        ora #$80                ; the right button: as shifted
:       sec
        rts
@board: sec                     ; the board: row (0-19) / TH, column / TW
        sbc #BY
        cmp #TH*4
        bcs @no
        ldx #$FF
        sec
:       inx
        sbc #TH
        bcs :-
        txa
        asl a
        asl a
        sta click_pos
        lda mc_col
        sec
        sbc #BX
        cmp #TW*4
        bcs @no
        lsr a
        lsr a
        lsr a
        ora click_pos
        sta click_pos
        lda #KEY_TILE
        sec
        rts
@no:    clc
        rts

; ---------------------------------------------------------------------------
; Drawing

; unpack: the picture pic into pic_chr and pic_col (its runs: (length - 1)
; * 16 + colour, the screen code); bg its background colour
unpack: ldx pic
        lda pic_bg,x
        sta bg
        lda pic_lo,x
        sta sp
        lda pic_hi,x
        sta sp+1
        lda #<pic_chr
        sta dp
        lda #>pic_chr
        sta dp+1
        lda #<pic_col
        sta ep
        lda #>pic_col
        sta ep+1
@run:   ldy #0
        lda (sp),y
        and #$0F
        sta u_col
        lda (sp),y
        lsr a
        lsr a
        lsr a
        lsr a
        tax                     ; X: the length - 1
        iny
        lda (sp),y
        sta u_chr
        lda sp
        clc
        adc #2
        sta sp
        bcc :+
        inc sp+1
:       ldy #0
:       lda u_chr
        sta (dp),y
        lda u_col
        sta (ep),y
        iny
        dex
        bpl :-
        tya
        clc
        adc dp
        sta dp
        bcc :+
        inc dp+1
:       tya
        clc
        adc ep
        sta ep
        bcc :+
        inc ep+1
:       lda dp                  ; (until the 640 cells)
        cmp #<(pic_chr+W_PIC*H_PIC)
        lda dp+1
        sbc #>(pic_chr+W_PIC*H_PIC)
        bcc @run
        rts

W_PIC = TW*4                    ; the picture: 32 x 20 cells
H_PIC = TH*4

; draw_board: the 16 places
draw_board:
        ldx #15
:       txa
        pha
        jsr draw_pos
        pla
        tax
        dex
        bpl :-
        rts

; draw_pos: X = a place: its tile, or the hole (the piece HOLE, unless
; the picture is whole)
draw_pos:
        jsr pos_dp
        lda board,x
        cmp #HOLE
        bne draw_piece
        ldy complete
        bne draw_piece
        ; (on to draw_hole)

; draw_hole: the hole at dp (TW x TH cells)
draw_hole:
        jsr dp_ep
        ldx #TH
@row:   ldy #TW-1
:       lda #CH_BLOCK
        sta (dp),y
        lda #HOLE_COL
        sta (ep),y
        dey
        bpl :-
        jsr next_row
        dex
        bne @row
        rts

; pos_dp: dp = the screen address of place X (X kept)
pos_dp: lda pos_lo,x
        sta dp
        lda pos_hi,x
        sta dp+1
        rts

; draw_piece: A = a piece: its TW x TH cells of the picture at dp
draw_piece:
        tax
        lda pc_lo,x
        clc
        adc #<pic_chr
        sta sp
        lda pc_hi,x
        adc #>pic_chr
        sta sp+1
        lda pc_lo,x
        clc
        adc #<pic_col
        sta cp
        lda pc_hi,x
        adc #>pic_col
        sta cp+1
        jsr dp_ep
        ldx #TH
@row:   ldy #TW-1
:       lda (sp),y
        sta (dp),y
        lda (cp),y
        sta (ep),y
        dey
        bpl :-
        lda sp                  ; the picture's next row
        clc
        adc #W_PIC
        sta sp
        bcc :+
        inc sp+1
:       lda cp
        clc
        adc #W_PIC
        sta cp
        bcc :+
        inc cp+1
:       jsr next_row
        dex
        bne @row
        rts

; dp_ep: ep = the colour RAM's address of dp
dp_ep:  lda dp
        sta ep
        lda dp+1
        clc
        adc #>(COLRAM-SCREEN)
        sta ep+1
        rts

; next_row: dp and ep a screen row on
next_row:
        lda dp
        clc
        adc #40
        sta dp
        sta ep
        bcc :+
        inc dp+1
        inc ep+1
:       rts

; draw_screen: solid cells in the paper's colour; the title bar (the close
; box, the title, stripes), the button bar, the tray, the board and the
; status line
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
        dex                     ; (on the paper: the font's own title bar)
        bpl :-
        lda #CH_CLOSE
        sta SCREEN
        lda #CH_BLOCK
        sta SCREEN+1
        lda #<(SCREEN+2)
        sta dp
        lda #>(SCREEN+2)
        sta dp+1
        lda #<txt_title
        ldy #>txt_title
        jsr puts
.ifdef FEEDBACK
        jsr fb_icon             ; the @ in the title bar's corner
.endif
        ldx #W_PIC+1            ; the tray: its top and bottom edges
        lda #COL_FRAME
:       sta COLRAM+(BY-1)*40+BX-1,x
        sta COLRAM+(BY+H_PIC)*40+BX-1,x
        dex
        bpl :-
        lda #<(COLRAM+BY*40+BX-1) ; its sides
        sta ep
        lda #>(COLRAM+BY*40+BX-1)
        sta ep+1
        ldx #H_PIC
:       lda #COL_FRAME
        ldy #0
        sta (ep),y
        ldy #W_PIC+1
        sta (ep),y
        lda ep
        clc
        adc #40
        sta ep
        bcc :+
        inc ep+1
:       dex
        bne :--
        jsr draw_board
        jsr draw_status
        ; (on to draw_bar)

; draw_bar: the button bar: ^ the next letter a key's, a space the paper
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
        lda kcol                ; a key's letter, or the button
        bne :+
        lda #COL_BTN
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

; draw_status: the status line: what status says on the left (solved: in
; the message colour), the picture's name on the right
draw_status:
        ldx #39
        ldy #COL_BTN
        lda status
        cmp #ST_SOLVED
        bne :+
        ldy #COL_EDIT
:       tya
:       sta COLRAM+STA_ROW*40,x
        pha
        lda #CH_BLOCK
        sta SCREEN+STA_ROW*40,x
        pla
        dex
        bpl :-
        lda #<(SCREEN+STA_ROW*40+1)
        sta dp
        lda #>(SCREEN+STA_ROW*40+1)
        sta dp+1
        ldx status
        lda st_lo,x
        ldy st_hi,x
        jsr puts
        lda status              ; the moves: after MOVES, and in SOLVED IN
        cmp #ST_MOVES
        beq :+
        cmp #ST_SOLVED
        bne @name
:       jsr put_moves
        lda status
        cmp #ST_SOLVED
        bne @name
        lda #<txt_moves2
        ldy #>txt_moves2
        jsr puts
@name:  ldx pic                 ; the name, ending in column 38
        lda name_lo,x
        sta cp
        lda name_hi,x
        sta cp+1
        ldy #0
:       lda (cp),y
        beq :+
        iny
        bne :-
:       sty tmp
        lda #<(SCREEN+STA_ROW*40+39)
        sec
        sbc tmp
        sta dp
        lda #>(SCREEN+STA_ROW*40+39)
        sbc #0
        sta dp+1
        lda cp
        ldy cp+1
        ; (on to puts)

; puts: the text at A/Y (font codes, fcode; $00 at its end) on the
; screen at dp; dp after it
puts:   sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        beq :+
        sta (dp),y
        iny
        bne :-
:       tya
        clc
        adc dp
        sta dp
        bcc :+
        inc dp+1
:       rts

; put_moves: the moves (BCD, 4 digits) at dp, without leading zeros; dp
; after them
put_moves:
        lda moves+1             ; the 4 digits, high first
        ldx #0
        jsr @two
        lda moves
        jsr @two
        ldx #0                  ; X: the first digit shown (the last
:       lda digits,x            ;  always)
        bne :+
        inx
        cpx #3
        bcc :-
:       ldy #0
:       lda digits,x
        ora #CH_0
        sta (dp),y
        iny
        inx
        cpx #4
        bcc :-
        tya
        clc
        adc dp
        sta dp
        bcc :+
        inc dp+1
:       rts
@two:   pha
        lsr a
        lsr a
        lsr a
        lsr a
        sta digits,x
        inx
        pla
        and #$0F
        sta digits,x
        inx
        rts

; scr_rev: ASCII to a font code (the button bar's text)
scr_rev:
        cmp #$40
        bcc :+
        and #$3F
:       ora #$80
        rts

txt_title:  fcode "PUZZLE  V", PUZZLE_VERSION, " "
            .byte 0
txt_hint:   fcode "N: SHUFFLE, THEN CRSR OR CLICK"
            .byte 0
txt_moves:  fcode "MOVES: "
            .byte 0
txt_solved: fcode "SOLVED IN "
            .byte 0
txt_moves2: fcode " MOVES!"
            .byte 0
txt_shuf:   fcode "SHUFFLING ..."
            .byte 0
st_lo:  .byte <txt_hint, <txt_moves, <txt_solved, <txt_shuf
st_hi:  .byte >txt_hint, >txt_moves, >txt_solved, >txt_shuf

; the button bar
bar:    .byte " ^NEW ^PICTURE ^SOLVE ^QUIT", 0

; the cursor keys, by direction (can_move)
crsr_key: .byte KEY_RIGHT, KEY_LEFT, KEY_DOWN, KEY_UP

; the directions: the hole's edge (its place AND d_mask = d_edge: none
; there), the tile's place from the hole's
d_mask: .byte 3, 3, 12, 12
d_edge: .byte 0, 3, 0, 12
d_step: .byte $FF, 1, $FC, 4

; a sliding tile: its step a frame on the screen (2 columns or a row),
; and the frames, by direction
sl_step_lo: .byte <2, <-2, <40, <-40
sl_step_hi: .byte >2, >-2, >40, >-40
sl_frames:  .byte TW/2, TW/2, TH, TH

; the places on the screen, and the pieces in the picture (pic_chr)
pos_lo:
        .repeat 16, I
        .byte <(SCREEN + (BY + (I / 4) * TH) * 40 + BX + (I .mod 4) * TW)
        .endrep
pos_hi:
        .repeat 16, I
        .byte >(SCREEN + (BY + (I / 4) * TH) * 40 + BX + (I .mod 4) * TW)
        .endrep
pc_lo:
        .repeat 16, I
        .byte <((I / 4) * TH * W_PIC + (I .mod 4) * TW)
        .endrep
pc_hi:
        .repeat 16, I
        .byte >((I / 4) * TH * W_PIC + (I .mod 4) * TW)
        .endrep

; ---------------------------------------------------------------------------
; Sounds: xdos64's driver, with sfx_tab

snd_init:
        lda PALNTS              ; NTSC: a frame in six left out (as
        eor #1                  ;  xdos64 does)
        and #1
        sta ntsc
        lda #6
        sta six
        ldx #2
:       lda #$FF                ; no chains waiting
        sta sv_next,x
        lda #0
        sta sv_idle,x
        dex
        bpl :-
        jmp sound_init

; snd_play: A = the sound; keeps X, Y
snd_play = sfx_play

; snd_tick: once a video frame; on NTSC every sixth left out, so the
; sounds keep their 50 Hz length
snd_tick:
        lda ntsc
        beq :+
        dec six
        bne :+
        lda #6
        sta six
        rts
:       jmp snd_frame


; the driver (src/sound.s) and what it needs: the SID, the table, its state
SND_CORE = 1
SND_SMALL = 1
SND_IN_CODE = 1
SID     = $D400
SIGVOL  = $D418
fx_tab  = sfx_tab
idea_tab = sfx_tab
        .include "sound.s"
        .segment "CODE"

; the sounds (docs/SPEC.md: 12 bytes a row; voice $FF any). The fanfare:
; G4 C5 E5 G5 C6 on voice 1, C3 G3 C4 under it on voice 2
sfx_tab:
.byte $FF, $80, $00, $50, $00, $FC, $03, $00, $72, $00, $00, $FF   ; 0 SLIDE: a short swish
.byte $FF, $40, $00, $06, $00, $00, $05, $00, $A0, $08, $00, $FF   ; 1 DENIED: a low blip
.byte $FF, $80, $00, $30, $00, $00, $3A, $00, $82, $00, $83, $FF   ; 2 SHUFFLE: a rattle
.byte $FF, $10, $00, $38, $00, $00, $03, $00, $C4, $00, $00, $FF   ; 3 PICTURE (as SELECT)
.byte $FF, $40, $00, $30, $00, $00, $03, $00, $C5, $08, $00, $05   ; 4 SOLVE (as OK)
.byte $FF, $40, $00, $48, $00, $00, $06, $00, $C5, $08, $00, $FF   ; 5 (SOLVE 2)
.byte $00, $40, $13, $1A, $00, $00, $05, $00, $A9, $06, $00, $07   ; 6 FANFARE: G4
.byte $00, $40, $CE, $22, $00, $00, $05, $00, $A9, $06, $00, $08   ; 7 C5
.byte $00, $40, $DA, $2B, $00, $00, $05, $00, $A9, $06, $00, $09   ; 8 E5
.byte $00, $40, $26, $34, $00, $00, $05, $00, $A9, $06, $00, $0A   ; 9 G5
.byte $00, $40, $9C, $45, $00, $00, $1E, $00, $AA, $06, $00, $FF   ; 10 C6, held
.byte $01, $10, $B3, $08, $00, $00, $0A, $00, $C8, $00, $00, $0C   ; 11 BASS: C3
.byte $01, $10, $0A, $0D, $00, $00, $0A, $00, $C8, $00, $00, $0D   ; 12 G3
.byte $01, $10, $67, $11, $00, $00, $1E, $00, $CA, $00, $00, $FF   ; 13 C4, held

        .include "puzzle_tab.inc"
PORTS_JOY = 1                   ; (joy_keys)
        .include "ports.inc"
.ifdef FEEDBACK                 ; the feedback line (common/feedback.inc)
.define FB_ID "PUZZLE V", PUZZLE_VERSION
        .include "feedback.inc"
.endif
        .include "raster.inc"    ; the split (docs/RASTER.md)

; pz_list: the board's rows in the ROM's set on the picture's colour (bg,
; set by unpack), the rest in our font on COL_INK; the KERNAL's IRQ (the
; keys, the clock) once a frame, below the board
pz_list:
        RS_WAIT PIC_LINE
        RS_POKE VIC_MEMSETUP, ROM_MEM
bg = * + 2                      ; (the picture's background colour)
        RS_POKE VIC_BG0, 0
        RS_WAIT INK_LINE
        RS_POKE VIC_MEMSETUP, FONT_MEM
        RS_POKE VIC_BG0, COL_INK
        RS_KERNAL
        RS_END

; the font (chars14_mac's codes $00-$DF), copied to FONT at the start
        .segment "FONT"
font_src: .incbin "chars14_mac.bin", 0, $E0*8

        .segment "BSS"
board:   .res 16                ; the piece at each place (HOLE: the hole)
hole:    .res 1                 ; the hole's place
complete: .res 1                ; 1: the picture whole (the hole filled)
moves:   .res 2                 ; the moves, BCD
status:  .res 1                 ; what the status line says (ST_...)
pic:     .res 1                 ; the picture
shuf:    .res 1                 ; NEW: frames of shuffling left
s_last:  .res 1                 ;  the last random move's direction
s_dir:   .res 1                 ; a slide: its direction
s_cnt:   .res 1                 ;  tiles still to move
a_on:    .res 1                 ; a tile sliding: frames left
a_from:  .res 1                 ;  its place before
a_piece: .res 1                 ;  its piece
a_at:    .res 2                 ;  where on the screen now
a_step:  .res 2                 ;  the step a frame
click_pos: .res 1               ; the tile clicked
seed:    .res 2
u_chr:   .res 1
u_col:   .res 1
digits:  .res 4
tmp:     .res 1
key:     .res 1
kcol:    .res 1
mb_prev: .res 1                 ; the buttons, as last seen
six:     .res 1                 ; (snd_tick: NTSC's frames)
ntsc:    .res 1                 ; the sound driver's state
sv_start: .res 3
sv_wave: .res 3
sv_flo:  .res 3
sv_fhi:  .res 3
sv_slo:  .res 3
sv_shi:  .res 3
sv_dur:  .res 3
sv_ad:   .res 3
sv_sr:   .res 3
sv_pw:   .res 3
sv_loop: .res 3
sv_lcnt: .res 3
sv_next: .res 3
sv_idle: .res 3
tmp_sid: .res 1
tmp_sv:  .res 1
bar_key: .res 40                ; the key of the button in each column
pc_t:    .res 1                 ; (ports.inc)
pc_w:    .res 1
pic_chr: .res W_PIC*H_PIC       ; the picture: its screen codes
pic_col: .res W_PIC*H_PIC       ;  and colours
