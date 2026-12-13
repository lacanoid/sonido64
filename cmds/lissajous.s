; ===========================================================================
; lissajous - seven balls along a Lissajous curve: a demo (docs/SHELL.md,
; Commands)
;
;   LISSAJOUS         the curve until Q
;
; The curve: x = sin(A t + PHASE), y = sin(B t). Seven balls (sprites 0-6)
; follow it, GAP steps of t apart, t going on by SPEED steps a frame (256
; steps the whole way round). In the button bar, each with its value:
;   A, B    the frequencies across and down, 1-9 (A = B: a line, a circle
;           or an ellipse, by the phase; A:B = 1:2 a figure eight ...)
;   PHASE   A's start against B's, 0-337 degrees in 16 steps of 22.5
;   GAP     0-31: the balls' distance along the curve (0: one on another)
;   SPEED   0-9: steps of t a frame (0 stands still)
; The letter raises a value (round to the lowest after the highest), the
; letter shifted lowers it; a click on the button raises it, the right
; button lowers it. R the values at the start again, SPACE stops and goes
; on, F or C= + F full screen (again, or RUN/STOP: back), Q, C= + Q or the
; close box quits.
;
; In a window as our programs' (docs/GUI.md): the title bar, the button
; bar, the curve between them and the status line. The mouse (1351, port
; 1): the pointer (sprite 7) shows when it moves. Once a frame, below the
; screen (the raster at FRAME_LINE): the balls moved, the keys and the
; mouse looked at. The positions are tables (lissajous_tab.inc, made by
; tools/lissajous_tab.py): A t + PHASE and B t, taken modulo 256, index
; them; A t is t added A times.
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 1                 ; the ROM's upper case and graphics set
        .include "glyphs.inc"

.define LISSAJOUS_VERSION "0.06"

SCREEN  = $0400
COLRAM  = $D800
VIC_SP0X   = $D000              ; sprite 0's x (then y, sprite 1's ...)
VIC_SP0Y   = $D001
VIC_SPXMSB = $D010              ; bit 8 of each sprite's x
VIC_RASTER = $D012
                                ; (VIC_SPREN, $D015: ports.inc's)
VIC_SPYEXP = $D017
VIC_MEMSETUP = $D018            ; the screen and character set's places
VIC_SPPRI  = $D01B              ; behind the text (1) or in front
VIC_SPMC   = $D01C
VIC_SPXEXP = $D01D
VIC_BORDER = $D020
VIC_BG0    = $D021
VIC_SP0COL = $D027
FRAME_LINE = 251                ; below the screen (once a frame: PAL, NTSC)
CH_BLOCK = $A0                  ; a reversed space: the cell all colour
CIA1_PRA = $DC00                ; (ports.inc)
SPR_DATA = $3000                ; the pointer's sprite (ports.inc)
BALL     = $3040                ; the balls' sprite
BALLS    = 7                    ; sprites 0-6
KEY_CBM_Q = $AB                 ; C= + Q, as GETIN gives it
KEY_CBM_F = $BB                 ; C= + F
KEY_CLOSE = $FF                 ; (the close box clicked)
BAR_ROW  = 1
STA_ROW  = 24

; the values at the start (R)
DEF_A = 3
DEF_B = 2
DEF_P = 4                       ; 90 degrees
DEF_G = 6
DEF_S = 1

        .segment "ZEROPAGE"
cp:     .res 2                  ; (puts, value_key)
dp:     .res 2                  ; (puts: where on the screen)

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"               ; 10 SYS 2061
        prog_info "+PNCEIDGKH #T"

        .segment "CODE"

start:  jsr sys_init            ; what quit gives back (app.inc)
        lda VIC_MEMSETUP        ; the ROM's upper case and graphics set
                                ;  (the glyphs are drawn in it)
        and #$F1
        ora #$04
        sta VIC_MEMSETUP
        lda #COL_INK            ; (black or white: the glyphs in reversed
        sta VIC_BG0             ;  cells)
        lda #0
        sta full
        sta t
        sta mb_prev
        sta NDX
        jsr defaults
        jsr mouse_init
        ldx #63                 ; the ball
:       lda ball,x
        sta BALL,x
        dex
        bpl :-
        ldx #BALLS-1            ; the balls: the shape, the colours, in
:       lda #BALL/64            ;  front, single colour, not expanded
        sta SPR_PTRS,x
        lda ball_col,x
        sta VIC_SP0COL,x
        dex
        bpl :-
        lda #0
        sta VIC_SPPRI
        sta VIC_SPMC
        sta VIC_SPXEXP
        sta VIC_SPYEXP
        sta VIC_SPXMSB
        lda #(1 << BALLS) - 1
        sta VIC_SPREN
        jsr draw_screen

; the loop: a frame, the balls moved, then the keys and the mouse
loop:   lda VIC_RASTER          ; below the screen
        cmp #FRAME_LINE
        bne loop
:       cmp VIC_RASTER          ; (that line left: once a frame)
        beq :-
        lda t
        clc
        adc speed
        sta t
        jsr move_balls
        jsr poll
        bcc loop

; quit: the sprites off, the screen and its colours as they were
quit:   jmp sys_quit            ; the machine as it was (app.inc)
QUIT_HOOK = 1
quit_hook:
        lda #0
        sta VIC_SPXMSB
        rts

; ---------------------------------------------------------------------------
; Quitting: the machine as it was (common/app.inc)

APP_QUITFX = $4000              ; the TV off on quitting: 6 pages lent (past the BSS)
        .include "app.inc"

; move_balls: ball i at ti = t - i GAP: x from A ti + PHASE, y from B ti
move_balls:
        lda t
        sta ti
        lda #0
        sta msb
        ldy #0                  ; Y: the ball's registers (2 per ball)
@ball:  lda phase               ; A ti + PHASE
        ldx fa
:       clc
        adc ti
        dex
        bne :-
        tax
        lda lj_xlo,x
        sta VIC_SP0X,y
        lda lj_xhi,x
        lsr a                   ; bit 8: into msb, from the right (ball 0
        ror msb                 ;  ends up in bit 0 after BALLS rotations)
        lda #0                  ; B ti
        ldx fb
:       clc
        adc ti
        dex
        bne :-
        tax
        lda lj_y,x
        sta VIC_SP0Y,y
        lda ti                  ; the next ball, GAP behind
        sec
        sbc gap
        sta ti
        iny
        iny
        cpy #BALLS*2
        bne @ball
        lda msb                 ; bits 7-1: balls 6-0 (one rotation short)
        lsr a
        sta msb
        lda VIC_SPXMSB          ; the pointer's bit kept
        and #PTR_BIT
        ora msb
        sta VIC_SPXMSB
        rts

; poll: RUN/STOP, a key, the mouse; carry set: quit
poll:   lda STKEY               ; RUN/STOP: out of full screen, else quit
        cmp #$7F
        bne @key
:       lda STKEY               ; (let go first)
        cmp #$7F
        beq :-
        lda full
        bne @full
        sec
        rts
@key:   jsr GETIN
        bne :+
        jsr mouse               ; a click: as its key
        bcs :+
        clc
        rts
:       cmp #'Q'
        beq @quit
        cmp #KEY_CBM_Q
        beq @quit
        cmp #KEY_CLOSE
        beq @quit
        cmp #'F'
        beq @full
        cmp #KEY_CBM_F
        beq @full
        cmp #' '
        bne @r
        lda speed               ; stop, or on at the speed it had
        beq @go
        sta speed_go
        lda #0
        sta speed
        beq @show
@go:    lda speed_go
        bne :+
        lda #1                  ; (stopped by S to 0: on at 1)
:       sta speed
        jmp @show
@r:     cmp #'R'
        bne :+
        jsr defaults
        jmp @show
:       jsr value_key           ; A B P G S, shifted or not
@show:  jsr draw_bar
        clc
        rts
@quit:  sec
        rts
@full:  lda full                ; full screen, or back
        eor #1
        sta full
        jsr draw_screen
        clc
        rts

; value_key: A = a key: the letter of a value raises it, shifted lowers it
; (each round at its ends)
value_key:
        ldx #$FF                ; X: 1 up, $FF down
        cmp #$C1                ; shifted letters ($C1-$DA)
        bcc :+
        and #$7F
        bne :++
:       ldx #1
:       stx dir
        ldy #NVAL-1
:       cmp val_key,y
        beq @val
        dey
        bpl :-
        rts
@val:   lda val_lo,y            ; the value
        sta cp
        lda #>fa                ; (all in one page: val_lo)
        sta cp+1
        tya
        tax
        ldy #0
        lda (cp),y
        clc
        adc dir
        cmp val_min,x
        bmi @top
        cmp val_max,x
        beq @put
        bcc @put
        lda val_min,x           ; past the top: the lowest
        bpl @put
@top:   lda val_max,x           ; past the bottom: the highest
@put:   sta (cp),y
        cpx #4                  ; SPEED: kept for SPACE too
        bne :+
        sta speed_go
:       cpx #2                  ; PHASE: steps of 22.5 degrees
        bne :+
        asl a
        asl a
        asl a
        asl a
        sta phase
:       rts

; defaults: the values at the start
defaults:
        lda #DEF_A
        sta fa
        lda #DEF_B
        sta fb
        lda #DEF_P
        sta pstep
        asl a
        asl a
        asl a
        asl a
        sta phase
        lda #DEF_G
        sta gap
        lda #DEF_S
        sta speed
        sta speed_go
        rts

; mouse: the pointer follows the mouse; a click on a button: carry set, A
; its key (shifted: the right button), a click on the close box KEY_CLOSE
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
        bne @no
        ldx mc_col
        lda bar_key,x           ; the button there (0: none)
        beq @no
        ldx tmp
        cpx #MB_RIGHT
        bne :+
        ora #$80                ; the right button: as shifted
:       sec
        rts
@no:    clc
        rts

; draw_screen: solid cells in the paper's colour; unless full, the title
; bar (the close box, the title, stripes), the button bar and the status
; line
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
        lda full
        beq :+
        lda #COL_PAPER          ; full screen: the curve alone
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
        lda #CH_BLOCK
        sta SCREEN+1
        lda #<(SCREEN+2)
        sta dp
        lda #>(SCREEN+2)
        sta dp+1
        lda #<txt_title
        ldy #>txt_title
        jsr puts
        lda #<(SCREEN+STA_ROW*40+1) ; the status line
        sta dp
        lda #>(SCREEN+STA_ROW*40+1)
        sta dp+1
        lda #<txt_help
        ldy #>txt_help
        jsr puts
        ldx #39
        lda #COL_BTN
:       sta COLRAM+STA_ROW*40,x
        dex
        bpl :-
        ; (on to draw_bar)

; draw_bar: the button bar, each button with its value (the values
; written into bar first): ^ the next letter a key's, a space the paper
draw_bar:
        lda full
        beq :+
        rts
:       lda fa
        ora #'0'
        sta v_a
        lda fb
        ora #'0'
        sta v_b
        lda pstep               ; the phase in degrees, 3 digits
        asl a
        adc pstep
        tax
        lda deg,x
        sta v_p
        lda deg+1,x
        sta v_p+1
        lda deg+2,x
        sta v_p+2
        lda gap                 ; the gap, 2 digits
        ldx #'0'-1
        sec
:       inx
        sbc #10
        bcs :-
        adc #'0'+10
        sta v_g+1
        stx v_g
        lda speed
        ora #'0'
        sta v_s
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

; puts: the text at A/Y ($00 at its end) on the screen at dp, reversed
; (the cell the colour RAM's)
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

txt_title: .byte "LISSAJOUS  V", LISSAJOUS_VERSION, " ", 0
txt_help:  .byte "LETTER: MORE, SHIFTED: LESS; R AS FIRST", 0

; the button bar: the values written in (draw_bar)
bar:    .byte " ^A:"
v_a:    .byte "3 ^B:"
v_b:    .byte "2 ^PHASE:"
v_p:    .byte "090 ^GAP:"
v_g:    .byte "06 ^SPEED:"
v_s:    .byte "1 ^QUIT", 0
        .assert * - bar - 7 <= 40, error, "the button bar: more than 40"

; the phase's 16 steps in degrees
deg:    .byte "000023045068090113135158180203225248270293315338"

; the values the keys change: A B PHASE GAP SPEED
NVAL = 5
val_key: .byte 'A', 'B', 'P', 'G', 'S'
val_lo:  .byte <fa, <fb, <pstep, <gap, <speed
val_min: .byte 1, 1, 0, 0, 0
val_max: .byte 9, 9, 15, 31, 9

; the balls' colours: a rainbow
ball_col: .byte 2, 8, 7, 5, 3, 14, 4

; a ball, 12 x 12 pixels at the sprite's top left
ball:   .byte $0F,$00,0, $3F,$C0,0, $7F,$E0,0, $7F,$E0,0, $FF,$F0,0, $FF,$F0,0
        .byte $FF,$F0,0, $FF,$F0,0, $7F,$E0,0, $7F,$E0,0, $3F,$C0,0, $0F,$00,0
        .res 64 - 36, 0

        .include "lissajous_tab.inc"
        .include "ports.inc"

        .segment "BSS"
; the values (in one page: value_key reaches them through val_lo)
fa:      .res 1                 ; A, 1-9
fb:      .res 1                 ; B, 1-9
pstep:   .res 1                 ; PHASE, 0-15 (phase = 16 x it)
gap:     .res 1                 ; GAP, 0-31
speed:   .res 1                 ; SPEED, 0-9
        .assert >fa = >speed, error, "the values: not in one page"
phase:   .res 1
speed_go: .res 1                ; the speed SPACE goes on at
t:       .res 1
ti:      .res 1
msb:     .res 1
dir:     .res 1
tmp:     .res 1
key:     .res 1
kcol:    .res 1
full:    .res 1                 ; 1: full screen, the curve alone
mb_prev: .res 1                 ; the buttons, as last seen
bar_key: .res 40                ; the key of the button in each column
pc_t:    .res 1                 ; (ports.inc)
pc_w:    .res 1
