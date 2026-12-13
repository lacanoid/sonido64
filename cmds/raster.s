; ===========================================================================
; raster - display lists: a demo of common/raster.inc (docs/RASTER.md)
;
;   RASTER        four lists, 1-4 to choose, Q or RUN/STOP to quit
;
; One raster IRQ runs a list down the frame; each key gives the driver
; another list (rs_set), shown from the next frame:
;   1 BARS    a WAIT and two POKEs a text row: the border and the
;             background in 22 colours
;   2 SPLIT   $D018 and $D011 poked: the ROM's upper case, its lower case
;             and a hires bitmap on one screen
;   3 BORDER  24 rows at line 249: the top and bottom borders opened,
;             colour bars in them
;   4 MOVE    a bar that bounces: a CALL sets the colour every line; the
;             main loop writes the bar's line into the list not shown and
;             swaps them (double-buffered: no tearing)
; The status line says which. In the ROM font, as our demos: the title bar,
; the button bar, the status line in the theme's colours; the rows between
; are the lists' (reversed text on black paper: its ink is the background,
; so the letters take the bars' colours).
;
; Memory: the code from $0801, the variables from $2801; the bitmap at
; $2000 (its rows 16-23 shown, $3400-$3E3F; $2000-$27FF and its row 15
; cleared: the lines where the mode changes show them), $3FFF 0 (what the
; opened border shows).
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 1                 ; the ROM's upper case and graphics set
        .include "glyphs.inc"

.define RASTER_VERSION "0.02"

SCREEN  = $0400
COLRAM  = $D800
VIC_CTRL1  = $D011              ; (the driver's RS_CTRL1)
VIC_RASTER = $D012
VIC_MEMSETUP = $D018
VIC_BORDER = $D020
VIC_BG0    = $D021
CH_BLOCK = $A0                  ; a reversed space: the cell all colour
CH_SPACE = $20                  ; a space: the background
KEY_CBM_Q = $AB                 ; C= + Q, as GETIN gives it
KEY_STOP  = $03
BAR_ROW  = 1
STA_ROW  = 24
BITMAP   = $2000                ; (bank 0's upper half)
BM_ROWS  = BITMAP + 16*320      ; its rows shown (16-23)
IDLE     = $3FFF                ; what the VIC shows in an opened border

; what the lists poke
CTRL_TEXT = $1B                 ; $D011: text, 25 rows, YSCROLL 3
CTRL_24   = $13                 ;  24 rows (the border opened)
CTRL_BMP  = $3B                 ;  a bitmap
MEM_UPPER = $15                 ; $D018: the screen at $0400, the ROM's
MEM_LOWER = $17                 ;  upper case, its lower case, the bitmap
MEM_BMP   = $18                 ;  at $2000
SPLIT_BG  = 14                  ; the demo's own colours: light blue
BORDER_BG = 15                  ;  light grey
MOVE_BG   = 14                  ;  light blue
TEXT_BG   = 0                   ; the text's paper: black

        .segment "ZEROPAGE"
RS_ZP:  .res 2                  ; (raster.inc)
cp:     .res 2                  ; (puts)
dp:     .res 2                  ; (puts: where on the screen)
bp:     .res 2                  ; (plot)

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"               ; 10 SYS ...
        prog_info "+PNCEIDGKH #T"

        .segment "CODE"

start:  jsr sys_init            ; what quit gives back (app.inc)
        lda #MEM_UPPER          ; the ROM's upper case and graphics set
        sta VIC_MEMSETUP
        lda #COL_INK
        sta VIC_BG0
        lda #COL_FRAME
        sta VIC_BORDER
        lda #0
        sta NDX
        sta cur
        sta pend
        sta t
        sta IDLE
        jsr bitmap
        ldx #L4_LEN-1           ; list 4: two copies
:       lda l_move,x
        sta mv_a,x
        sta mv_b,x
        dex
        bpl :-
        jsr draw_screen
        ldx #<l_bars
        ldy #>l_bars
        jsr rs_start

; the loop: once a frame (at the list's END), the keys; list 4 moved
loop:   lda rs_frame
:       cmp rs_frame
        beq :-
        lda pend                ; a list chosen: shown from now on
        beq :+
        lda #0
        sta pend
        jsr draw_rows
        jsr draw_bar
:       lda cur
        cmp #3
        bne :+
        jsr move
:       lda STKEY               ; RUN/STOP
        cmp #$7F
        beq quit
        jsr GETIN
        beq loop
        cmp #'Q'
        beq quit
        cmp #KEY_CBM_Q
        beq quit
        cmp #KEY_STOP           ; (RUN/STOP typed: a test's)
        beq quit
        sec
        sbc #'1'
        cmp #4
        bcs loop
        cmp cur
        beq loop
        sta cur
        cmp #3                  ; list 4: the copy not shown, written
        beq @m
        asl a
        tax
        lda lists+1,x
        tay
        lda lists,x
        tax
        jsr rs_set
        jmp @p
@m:     jsr move
@p:     lda #1
        sta pend
        jmp loop

quit:   jmp sys_quit            ; the machine as it was (app.inc)
QUIT_HOOK = 1
quit_hook:
        jmp rs_stop             ; the IRQ (sys_back the VIC's registers)

        .include "app.inc"
        .include "raster.inc"

; move: the bar's next line into the list not shown, then that one shown
; from the next frame
move:   inc t
        inc t
        ldx t
        lda sin_t,x             ; 70 + 2 sin: 72-196 (rows 2-23 for 16)
        asl a
        adc #70-1               ; (its WAIT: the line before)
        ldx mv_n
        bne @b
        sta mv_a+MV_LINE
        ldx #<mv_a
        ldy #>mv_a
        bne @s
@b:     sta mv_b+MV_LINE
        ldx #<mv_b
        ldy #>mv_b
@s:     lda mv_n
        eor #1
        sta mv_n
        jmp rs_set

; bar: (list 4's CALL, on the line before the bar) BAR_H lines each in its
; colour, set as each line starts: the border (about cycle 6-12: its left
; edge clean), then the background (10-16, before the text's first pixel;
; on a bad line the CPU stops at 12, so there it changes a line late)
bar:    ldx VIC_RASTER
        inx
        ldy #0
@l:     lda bar_cols,y
:       cpx VIC_RASTER
        bne :-
        sta VIC_BORDER
        sta VIC_BG0
        inx
        iny
        cpy #BAR_H
        bne @l
:       cpx VIC_RASTER
        bne :-
        lda #MOVE_BG
        sta VIC_BG0
        lda #COL_FRAME
        sta VIC_BORDER
        rts

; ---------------------------------------------------------------------------
; The screen

; draw_screen: the title bar, the button bar, the rows, the status line
draw_screen:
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
        lda #CH_BLOCK
        sta SCREEN+1
        lda #<(SCREEN+2)
        sta dp
        lda #>(SCREEN+2)
        sta dp+1
        lda #<txt_title
        ldy #>txt_title
        jsr puts
        jsr draw_bar
        ldx #0                  ; rows 2-23: the background, black paper
:       lda #CH_SPACE
        sta SCREEN+80,x
        sta SCREEN+80+220,x
        sta SCREEN+80+440,x
        sta SCREEN+80+660,x
        lda #TEXT_BG
        sta COLRAM+80,x
        sta COLRAM+80+220,x
        sta COLRAM+80+440,x
        sta COLRAM+80+660,x
        inx
        cpx #220
        bne :-
        ldx #0                  ; the text: row, column, the string
@t:     lda txt_rows,x
        beq @st
        tay
        lda row_lo,y
        clc
        adc txt_rows+1,x
        sta dp
        lda row_hi,y
        adc #0
        sta dp+1
        txa
        pha
        lda txt_rows+3,x
        tay
        lda txt_rows+2,x
        jsr puts
        pla
        clc
        adc #4
        tax
        bne @t
@st:    ldx #39                 ; the status line
        lda #COL_BTN
:       sta COLRAM+STA_ROW*40,x
        dex
        bpl :-
        ; (on to draw_rows)

; draw_rows: what changes with the list: rows 15-23 (list 2: the bitmap's
; colours), the status line
draw_rows:
        lda #<(SCREEN+15*40)
        sta dp
        lda #>(SCREEN+15*40)
        sta dp+1
        ldx #0                  ; rows 15-23
@r:     lda #CH_SPACE           ; the background, or list 2's: row 15
        ldy cur                 ;  solid black, 16-23 the bitmap's
        cpy #1                  ;  colours (the paper black)
        bne :+
        lda bm_col,x
:       ldy #39
:       sta (dp),y
        dey
        bpl :-
        lda dp
        clc
        adc #40
        sta dp
        bcc :+
        inc dp+1
:       inx
        cpx #9
        bne @r
@status:
        ldx #39
        lda #CH_BLOCK
:       sta SCREEN+STA_ROW*40,x
        dex
        bpl :-
        lda #<(SCREEN+STA_ROW*40+1)
        sta dp
        lda #>(SCREEN+STA_ROW*40+1)
        sta dp+1
        lda cur
        asl a
        tax
        lda txt_st+1,x
        tay
        lda txt_st,x
        ; (on to puts)

; puts: the text at A/Y ($00 at its end) on the screen at dp, reversed
puts:   sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        beq :+
        jsr scr_rev
        sta (dp),y
        iny
        bne :-
:       rts

; scr_rev: ASCII to a reversed screen code
scr_rev:
        cmp #$40
        bcc :+
        and #$3F
:       ora #$80
        rts

; draw_bar: the buttons; ^ the next letter a key's, a space the paper; the
; chosen list's button in COL_SEL
draw_bar:
        ldx #0                  ; X: the text
        stx col
        stx bn
        stx kcol
@n:     lda bar_txt,x
        beq @rest
        inx
        cmp #'^'
        bne :+
        inc bn                  ; a button: its key next
        lda #COL_KEY
        sta kcol
        bne @n
:       ldy col
        cmp #' '
        bne :+
        lda #CH_BLOCK           ; between buttons: the paper
        sta SCREEN+BAR_ROW*40,y
        lda #COL_PAPER
        bne @put
:       jsr scr_rev
        sta SCREEN+BAR_ROW*40,y
        lda kcol
        bne @put
        ldy bn                  ; the chosen list's (bn = cur + 1)
        dey
        cpy cur
        ldy col
        bne @btn
        lda #COL_SEL
        bne @put
@btn:   lda #COL_BTN
@put:   sta COLRAM+BAR_ROW*40,y
        lda #0
        sta kcol
        inc col
        bne @n
@rest:  ldy col
:       lda #CH_BLOCK           ; the rest of the row: paper
        sta SCREEN+BAR_ROW*40,y
        lda #COL_PAPER
        sta COLRAM+BAR_ROW*40,y
        iny
        cpy #40
        bcc :-
        rts

; ---------------------------------------------------------------------------
; The bitmap: two sine curves and a dotted axis in rows 16-23

bitmap: ldx #0                  ; the sine: 1-63 round 32, 256 steps
@s:     txa
        and #$7F
        cmp #65
        bcc :+
        eor #$7F                ; 128 - k: (k xor 127) + 1
        adc #0                  ;  (C set)
:       tay
        lda quarter,y
        cpx #$80
        bcs :+
        adc #32                 ; (C clear)
        bne @w
:       eor #$FF                ; 32 - q
        sec
        adc #32
@w:     sta sin_t,x
        inx
        bne @s
        lda #>BITMAP            ; $2000-$27FF: 0
        ldx #8
        jsr clear
        lda #<(BITMAP+15*320)   ; rows 15-23: 0
        sta bp
        lda #>(BITMAP+15*320)
        sta bp+1
        ldx #12                 ; (12 pages: to $3EBF)
        jsr clear_bp
        lda #0
        sta px
        sta px+1
        sta ia
        lda #64
        sta ib
@x:     ldx ia                  ; y = sin(2x)
        lda sin_t,x
        jsr plot
        ldx ib                  ; y = sin(3x + 90 degrees)
        lda sin_t,x
        jsr plot
        lda px                  ; the axis: a dot every 4
        and #3
        bne :+
        lda #32
        jsr plot
:       lda ia
        clc
        adc #2
        sta ia
        lda ib
        clc
        adc #3
        sta ib
        inc px
        bne :+
        inc px+1
:       lda px+1
        beq @x
        lda px
        cmp #<320
        bne @x
        rts

; clear: X pages from A*256 to 0; clear_bp: from bp
clear:  sta bp+1
        lda #0
        sta bp
clear_bp:
        lda #0
        tay
:       sta (bp),y
        iny
        bne :-
        inc bp+1
        dex
        bne :-
        rts

; plot: the pixel at px (0-319), A (0-63, up) in rows 16-23 (63 - A down:
; the lowest, 1, on row 23's line 6, hidden; 0 not used)
plot:   eor #63
        tay
        and #7
        sta pl
        tya
        lsr a
        lsr a
        lsr a
        tay
        lda px
        and #$F8
        clc
        adc bm_lo,y
        sta bp
        lda px+1
        adc bm_hi,y
        sta bp+1
        lda px
        and #7
        tax
        ldy pl
        lda (bp),y
        ora bits,x
        sta (bp),y
        rts

        .segment "RODATA"

bm_lo:  .repeat 8, i
        .byte <(BM_ROWS + i*320)
        .endrepeat
bm_hi:  .repeat 8, i
        .byte >(BM_ROWS + i*320)
        .endrepeat
bits:   .byte $80, $40, $20, $10, $08, $04, $02, $01
; a quarter of a sine, 31 high: 31 sin(90 k / 64 degrees), k 0-64
quarter: .byte 0,1,2,2,3,4,5,5,6,7,8,8,9,10,10,11,12,13,13,14,15,15,16
        .byte 17,17,18,18,19,20,20,21,21,22,22,23,23,24,24,25,25,26,26
        .byte 27,27,27,28,28,28,29,29,29,29,30,30,30,30,30,31,31,31,31
        .byte 31,31,31,31
; the bitmap's rows' colours ($D800 is not read: ink and paper in the
; screen's byte): row 15 solid black (the mode changes on its last line),
; 23's paper black (text again on its last two lines: solid black cells,
; their colour RAM's)
bm_col: .byte CH_BLOCK, $E0, $30, $D0, $10, $10, $D0, $30, $E0
BAR_H = 16
bar_cols: .byte 9, 2, 8, 10, 15, 7, 1, 1, 1, 1, 7, 15, 10, 8, 2, 9

row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrepeat
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrepeat

txt_title: .byte "RASTER  V", RASTER_VERSION, " ", 0
bar_txt:   .byte " ^1:BARS ^2:SPLIT ^3:BORDER ^4:MOVE ^QUIT", 0
; the text on all lists: row, column, the string (row 0: the end)
txt_rows:  .byte 3, 2
           .word t_r3
           .byte 4, 2
           .word t_r4
           .byte 6, 4
           .word t_r6
           .byte 7, 4
           .word t_r7
           .byte 11, 2
           .word t_r11
           .byte 12, 2
           .word t_r12
           .byte 13, 2
           .word t_r13
           .byte 0
t_r3:   .byte "A DISPLAY LIST: ONE RASTER IRQ", 0
t_r4:   .byte "RUNS ITS ENTRIES DOWN THE FRAME", 0
t_r6:   .byte "WAIT LINE  POKE ADDR,VALUE", 0
t_r7:   .byte "POKES  CALL  JUMP  KERNAL  END", 0
t_r11:  .byte "COMMON/RASTER.INC, DOCS/RASTER.MD", 0
t_r12:  .byte "FROM THE FIRST RUN64'S RASTER DEMO", 0
t_r13:  .byte "1-4: THE NEXT LIST AT THE FRAME'S END", 0
txt_st: .word t_s1, t_s2, t_s3, t_s4
t_s1:   .byte "1: A WAIT AND 2 POKES A ROW: 22 COLOURS", 0
t_s2:   .byte "2: $D018, $D011: TWO FONTS AND A BITMAP", 0
t_s3:   .byte "3: 24 ROWS AT LINE 249: BORDER OPENED", 0
t_s4:   .byte "4: A CALL; THE NEXT LIST BUILT, SWAPPED", 0
lists:  .word l_bars, l_split, l_border

; ---------------------------------------------------------------------------
; The lists

; the top: the title rows in the theme's colours, text, 25 rows, the ROM's
; upper case (whatever the list before left); the bottom: the same
; colours for the status line, the KERNAL's IRQ (keys, clock), the end:
; a tail the lists JUMP to
.macro TOP
        RS_WAIT 16
        RS_POKE VIC_BORDER, COL_FRAME
        RS_POKE VIC_BG0, COL_INK
        RS_POKE VIC_CTRL1, CTRL_TEXT
        RS_POKE VIC_MEMSETUP, MEM_UPPER
.endmacro
l_tail: RS_WAIT 242
        RS_POKE VIC_BORDER, COL_FRAME
        RS_POKE VIC_BG0, COL_INK
        RS_WAIT 252
        RS_KERNAL
        RS_END

; 1: a bar a text row (rows 2-23), on the line above it (50 + 8r: no bad
; line near): the border first, then the background
.define BARS "GODBDOGJCIKHBHKICJLMPB" ; the colours, as 'A' + c
l_bars: TOP
        .repeat 22, i
        RS_WAIT 66 + 8*i
rs_c    .set .strat(BARS, i) - 'A'
        RS_POKE VIC_BORDER, rs_c
        RS_POKE VIC_BG0, rs_c
        .endrepeat
        RS_JUMP l_tail

; 2: rows 0-9 the ROM's upper case, 10-14 its lower case, 16-23 a bitmap
; (each switch on a row's last line, no bad line near; a WAIT just after
; the one at 241 would come late, the bad line at 243 in its way)
l_split:
        TOP
        RS_WAIT 66
        RS_POKE VIC_BG0, SPLIT_BG
        RS_WAIT 130
        RS_POKE VIC_MEMSETUP, MEM_LOWER
        RS_WAIT 178
        RS_POKE VIC_CTRL1, CTRL_BMP
        RS_POKE VIC_MEMSETUP, MEM_BMP
        RS_POKE VIC_BG0, TEXT_BG
        RS_WAIT 241             ; (the bitmap's last 2 lines: row 23's
        RS_POKE VIC_CTRL1, CTRL_TEXT    ;  solid black cells; the third
        RS_POKE VIC_MEMSETUP, MEM_UPPER ;  POKE's colour comes mid-line,
        RS_POKE VIC_BG0, COL_INK        ;  unseen there)
        RS_WAIT 252
        RS_KERNAL
        RS_END

; 3: 24 rows between lines 247 and 251, 25 again before 51: the VIC never
; starts the top and bottom border; bars in them, 4 lines each (PAL:
; 22-49, 253-300; NTSC sees 41-50 and 253-261)
.define TOPB "GODBDOG"
.define BOTB "JCIKHBBHKICJ"
l_border:
        TOP
        .repeat 7, i
        RS_WAIT 22 + 4*i
rs_c    .set .strat(TOPB, i) - 'A'
        RS_POKE VIC_BORDER, rs_c
        RS_POKE VIC_BG0, rs_c
        .endrepeat
        RS_WAIT 50
        RS_POKE VIC_BORDER, COL_FRAME
        RS_POKE VIC_BG0, COL_INK
        RS_WAIT 66
        RS_POKE VIC_BG0, BORDER_BG
        RS_WAIT 242
        RS_POKE VIC_BG0, COL_INK
        RS_WAIT 249
        RS_POKE VIC_CTRL1, CTRL_24
        RS_KERNAL                       ; (before the lines NTSC has not)
        .repeat 12, i
        RS_WAIT 253 + 4*i
rs_c    .set .strat(BOTB, i) - 'A'
        RS_POKE VIC_BORDER, rs_c
        RS_POKE VIC_BG0, rs_c
        .endrepeat
        RS_WAIT 301                     ; (NTSC: the end at 265)
        RS_POKES VIC_BORDER, COL_FRAME, COL_INK ; ($D020 and $D021)
        RS_END

; 4: the bar: its WAIT's line written by move (in two copies, mv_a, mv_b)
l_move: TOP
        RS_WAIT 66
        RS_POKE VIC_BG0, MOVE_BG
MV_LINE = * - l_move            ; (its low byte)
        RS_WAIT 100
        RS_CALL bar
        RS_JUMP l_tail
L4_LEN = * - l_move

        .segment "BSS"
cur:    .res 1                  ; the list shown: 0-3
pend:   .res 1                  ; 1: a list chosen, the rows to draw
t:      .res 1                  ; list 4: the bar's step
mv_n:   .res 1                  ;  the copy written next (0: mv_a)
mv_a:   .res L4_LEN
mv_b:   .res L4_LEN
kcol:   .res 1                  ; (draw_bar)
bn:     .res 1
col:    .res 1
px:     .res 2                  ; (bitmap, plot)
ia:     .res 1
ib:     .res 1
pl:     .res 1
sin_t:  .res 256
