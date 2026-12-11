; ===========================================================================
; boxes - filled boxes in random colours, as fast as possible: a demo, as
; the Amiga's "Boxes" (docs/SHELL.md, Commands)
;
;   BOXES             boxes until Q, then how many a second
;
; SPACE: one box a frame, or as many as it can (again); it starts fast.
;
; In a window as our programs' (docs/GUI.md): the title bar with the
; close box (a click quits), the boxes below it. Q or C= + Q quits (and
; RUN/STOP); F or C= + F full screen, the boxes alone (again, or
; RUN/STOP: back). The mouse (1351, port 1): the pointer shows when it
; moves (common/ports.inc), looked at once a jiffy, between boxes.
;
; Text mode, the fastest the VIC has for this: the screen is filled once
; with reversed spaces (the ROM font's solid cell, its colour the colour
; RAM's), so a box is only its cells' colour, written into the colour RAM:
; no bitmap, no characters. Its corners, its colour: a 16-bit xorshift
; (7, 9, 8), scaled to 40 columns and 25 rows by tables. The KERNAL's
; interrupt stays on, for the keys and the jiffy clock that times it.
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 1                 ; the ROM's upper case and graphics set
        .include "glyphs.inc"

.define BOXES_VERSION "0.08"

SCREEN  = $0400
COLRAM  = $D800
VIC_MEMSETUP = $D018           ; the screen and character set's places
VIC_BORDER = $D020
VIC_BG0    = $D021
VIC_RASTER = $D012
FRAME_LINE = 251                ; below the screen (once a frame: PAL, NTSC)
CH_BLOCK = $A0                  ; a reversed space: the cell all colour
CIA1_PRA = $DC00                ; (ports.inc)
SPR_DATA = $3000                ; the pointer's sprite (ports.inc)
KEY_CBM_Q = $AB                 ; C= + Q, as GETIN gives it
KEY_CBM_F = $BB                 ; C= + F

        .segment "ZEROPAGE"
cp:     .res 2                  ; (puts)
pp:     .res 2                  ; the RTS's place in fill_col

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"               ; 10 SYS 2061
        prog_info "+PNCEIDGK #T"

        .segment "CODE"

start:  lda VIC_BORDER
        sta old_border
        lda VIC_MEMSETUP        ; the ROM's upper case and graphics set:
        sta old_chars           ;  the glyphs are drawn in it (in the
        and #$F1                ;  lower case set the close box's cross
        ora #$04                ;  is a V)
        sta VIC_MEMSETUP
        lda VIC_BG0
        sta old_bg
        lda #COL_INK            ; (black: the glyphs in reversed cells)
        sta VIC_BG0
        lda #0
        sta full
        sta slow
        sta mouse_on
        sta mb_prev
        jsr mouse_init
        jsr draw_screen
        lda VIC_RASTER          ; the seed: never 0
        ora #1
        sta seed
        lda TIME+2
        sta seed+1
        lda #0
        sta cnt
        sta cnt+1
        sta cnt+2
        sta NDX
        sei                     ; the start's time
        lda TIME+2
        sta t0
        lda TIME+1
        sta t0+1
        lda TIME
        sta t0+2
        cli

; one box: two columns, two rows (in order), a colour; its rows filled
box:    jsr rnd
        tax
        lda tab40,x
        sta x1
        jsr rnd
        tax
        lda tab40,x
        cmp x1                  ; x1 the left, w the width less one
        bcs :+
        ldy x1
        sta x1
        tya
:       sec
        sbc x1
        sta w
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
        jsr rnd
        and #$0F
        sta col
        lda y1                  ; the column's stores from the top row:
        asl a                   ;  fill_col + y1 * 3
        adc y1
        adc #<fill_col
        sta @j+1
        lda #>fill_col
        adc #0
        sta @j+2
        ldx y2                  ; an RTS after the bottom row's
        lda patch_lo+1,x
        sta pp
        lda patch_hi+1,x
        sta pp+1
        ldy #0
        lda (pp),y
        sta pk
        lda #$60                ; (RTS)
        sta (pp),y
        lda x1                  ; the columns' end
        sec
        adc w
        sta xe
        lda col
        ldx x1
@j:     jsr $FFFF               ; a column, top to bottom
        inx
        cpx xe
        bne @j
        lda pk                  ; the store there again
        ldy #0
        sta (pp),y
        inc cnt                 ; counted
        bne :+
        inc cnt+1
        bne :+
        inc cnt+2
:       lda slow                ; one a frame: to the frame's end (a
        beq @fast               ;  line below the screen, once a frame)
:       lda VIC_RASTER
        cmp #FRAME_LINE
        beq :-
:       lda VIC_RASTER
        cmp #FRAME_LINE
        bne :-
@fast:  lda TIME+2              ; once a jiffy: the keys and the mouse
        cmp last_j
        beq :+
        sta last_j
        jsr poll
        bcc :+
        jmp done
:       jmp box

; row_of: A (random) -> a row: 0-24 full screen, else 1-24 (below the
; title bar)
row_of: tax
        lda full
        beq :+
        lda tab25,x
        rts
:       lda tab24,x
        clc
        adc #1
        rts

; poll: the keys and the mouse; carry set: quit
poll:   lda STKEY               ; RUN/STOP: out of full screen, else quit
        cmp #$7F
        bne @key
:       lda STKEY               ; (let go first)
        cmp #$7F
        beq :-
        lda full
        beq @quit
        bne @full
@key:   lda NDX
        beq @mouse
        jsr GETIN
        cmp #'Q'
        beq @quit
        cmp #KEY_CBM_Q
        beq @quit
        cmp #' '
        bne :+
        lda slow                ; a box a frame, or fast
        eor #1
        sta slow
        clc
        rts
:       cmp #'F'
        beq @full
        cmp #KEY_CBM_F
        bne @mouse
@full:  lda full                ; full screen, or back
        eor #1
        sta full
        jsr draw_screen
        clc
        rts
@quit:  sec
        rts
@mouse: jsr read_ports          ; the pointer follows the mouse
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
@still: lda in_p1               ; a click on the close box: quit
        and #MB_LEFT
        tax
        eor mb_prev
        stx mb_prev
        beq @no
        txa
        beq @no                 ; (let go)
        lda mouse_on
        beq @no
        lda full
        bne @no
        jsr mouse_cell
        lda mc_row
        ora mc_col
        beq @quit
@no:    clc
        rts

; draw_screen: solid cells, black; then, unless full, the title bar: the
; close box, the title, stripes (COL_TITLE_ROM: make TITLE_COLOR)
draw_screen:
        ldx #0
:       lda #CH_BLOCK
        sta SCREEN,x
        sta SCREEN+$100,x
        sta SCREEN+$200,x
        sta SCREEN+$2E8,x
        lda #COL_PAPER          ; (the theme's paper: white, or black)
        sta COLRAM,x
        sta COLRAM+$100,x
        sta COLRAM+$200,x
        sta COLRAM+$2E8,x
        inx
        bne :-
        lda full
        beq :+
        lda #COL_PAPER          ; full screen: the paper round the boxes
        sta VIC_BORDER
        rts
:       lda #COL_FRAME
        sta VIC_BORDER
        ldx #39
:       lda #CH_STRIPES
        sta SCREEN,x
        lda #COL_TITLE_ROM
        sta COLRAM,x
        dex
        bpl :-
        lda #CH_CLOSE
        sta SCREEN
        lda #COL_CLOSE          ; the close box's own colour
        sta COLRAM
        lda #CH_BLOCK           ; (a space)
        sta SCREEN+1
        ldx #0
@t:     lda txt_title,x
        beq @r
        cmp #$40                ; ASCII to a reversed screen code
        bcc :+
        and #$3F
:       ora #$80
        sta SCREEN+2,x
        inx
        bne @t
@r:     rts

; done: the time it took, the screen back, how many a second
done:
        lda old_chars           ; the character set it was started with
        sta VIC_MEMSETUP
        sei
        lda TIME+2              ; the jiffies since the start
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
        lda #0
        sta NDX                 ; (the key not typed into the shell)
        sta VIC_SPREN           ; (the pointer off)
        lda old_border
        sta VIC_BORDER
        lda old_bg
        sta VIC_BG0
        lda #$93                ; the screen cleared
        jsr CHROUT
        lda #0                  ; boxes x 60 (jiffies a second) / jiffies
        sta num
        sta num+1
        sta num+2
        sta num+3
        ldy #60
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
        jsr puts
        ldx num                 ; how many a second
        lda num+1
        jsr LINPRT
        lda #<txt_rate
        ldy #>txt_rate
        jsr puts
        lda den                 ; the seconds: jiffies / 60
        sta num
        lda den+1
        sta num+1
        lda den+2
        sta num+2
        lda #0
        sta num+3
        sta den+1
        sta den+2
        lda #60
        sta den
        jsr div
        ldx num
        lda num+1
        jsr LINPRT
        lda #<txt_secs
        ldy #>txt_secs
        jmp puts                ; (then READY: the shell comes back)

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

; puts: the text at A/Y ($00 at the end)
puts:   sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        beq :+
        jsr CHROUT
        iny
        bne :-
:       rts

txt_title: .byte "BOXES  V", BOXES_VERSION, " ", 0
txt_boxes: .byte "BOXES V", BOXES_VERSION, ": ", 0
txt_rate:  .byte " A SECOND FOR ", 0
txt_secs:  .byte " SECONDS", $0D, 0

; fill_col: A into column X of rows 0-24, unrolled (5 cycles a cell);
; entered at a box's top row, left at its bottom by an RTS put after it.
; In RAM (it is changed): the code, after the program's start
fill_col:
        .repeat 25, i
        sta COLRAM + i*40,x
        .endrepeat
        rts
; each row's store in fill_col, and the RTS after the last (row 25)
patch_lo: .repeat 26, i
        .byte <(fill_col + i*3)
        .endrepeat
patch_hi: .repeat 26, i
        .byte >(fill_col + i*3)
        .endrepeat
; a random byte scaled: to a column (0-39), to a row (0-24)
tab40:  .repeat 256, i
        .byte i*40/256
        .endrepeat
tab25:  .repeat 256, i
        .byte i*25/256
        .endrepeat
tab24:  .repeat 256, i
        .byte i*24/256
        .endrepeat

        .include "ports.inc"

        .segment "BSS"
slow:    .res 1                 ; a box a frame
old_border: .res 1
old_chars:  .res 1
old_bg:  .res 1
seed:    .res 2
x1:      .res 1
w:       .res 1
y1:      .res 1
y2:      .res 1
col:     .res 1
xe:      .res 1                 ; the column after the box
pk:      .res 1                 ; the store the RTS replaced
cnt:     .res 3                 ; boxes so far
t0:      .res 3                 ; the jiffy clock at the start (low first)
num:     .res 4
den:     .res 3
rem:     .res 3
tmp:     .res 1
full:    .res 1                 ; 1: full screen, the boxes alone
last_j:  .res 1                 ; the jiffy clock when last polled
mb_prev: .res 1                 ; the left button, as last seen
pc_t:    .res 1                 ; (ports.inc)
pc_w:    .res 1
