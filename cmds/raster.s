; ===========================================================================
; raster - display lists: a demo of common/raster.inc (docs/RASTER.md)
;
;   RASTER        five lists to step through, the meter, the screen dragged
;
; In a window in the GUI64 skin (0.03; the user: "raster demo in GUI mode
; with gui64 font and screen dragging and mouse"), as PUZZLE: the title
; bar with its close box, the button bar (NEXT, METER, QUIT; PAL or NTSC
; at its right), the status line (the list shown, what it does), in
; chars14_mac (font.inc, copied to FONT); the mouse (1351, port 1: the
; pointer, sprite 7, once it moves). Keys: N or SPACE the next list
; (SHIFT + N the one before; the wheel both), 1-5
; one of them, M the meter, D the screen a row down, HOME back up, Q,
; C= + Q, RUN/STOP or the close box quits (the TV off: APP_QUITFX).
;
; Two lists run all the time (raster.inc's RS_TWO): A, the screen behind
; (l_a: at 14 dg_top, the split S = 48 + 8d and this frame's B, the
; KERNAL's IRQ; at 46 fld), and B, the example, from S. The window is
; dragged down d rows by its title bar (the pointer's row while held, or
; D): fld holds the VIC's rows back for 8d lines (FLD: YSCROLL never the
; line's, so no row starts; the VIC shows $D021 there, coloured bands:
; the screen behind), so the window moves with nothing copied, and B's
; WAITs, written from the window's top (line 48 when d = 0), move with
; it. Its bottom rows go into the border.
;   1 BARS    a WAIT and two POKEs a text row: the background in 22
;             colours (the letters and the blank cells: its ink)
;   2 SPLIT   $D018 poked: chars14_mac, the ROM's upper case, its lower
;             case on one screen
;   3 BORDER  24 rows at line 249 (AT: the frame's line): the bottom
;             border opened, colour bars in it
;   4 MOVE    a bar that bounces: a CALL sets the colour every line; the
;             main loop writes the bar's line into the list not shown and
;             swaps them (double-buffered: no tearing)
;   5 TWO     BARS, the window going down and up by itself: the two lists
; The meter (M): the border in COL_METER while the IRQ works (meter_irq,
; on CINV in front of raster.inc's: a frame for its RTI back to m_end),
; so each list's cost shows down the border.
;
; Memory: the code from $0801, the font copied to $3800 (VIC bank 0), the
; pointer at $3FC0, $3FFF 0 (what the VIC shows where no row is).
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 0                 ; chars14_mac (docs/FONT.md): the chrome
        .include "font.inc"     ;  (and glyphs.inc)
        .include "caps.inc"

.define RASTER_VERSION "0.07"

SCREEN  = $0400
COLRAM  = $D800
VIC_CTRL1  = $D011              ; (the driver's RS_CTRL1)
VIC_RASTER = $D012
VIC_MEMSETUP = $D018
VIC_BORDER = $D020
VIC_BG0    = $D021
CIA1_PRA = $DC00                ; (ports.inc)
FONT     = $3800                ; chars14_mac, copied here (VIC bank 0)
SPR_DATA = $3FC0                ; the pointer's sprite (ports.inc)
IDLE     = $3FFF                ; what the VIC shows where no row is
FONT_MEM = <(((SCREEN >> 6) & $F0) | ((FONT >> 10) & $0E)) ; $D018: ours
MEM_UPPER = $15                 ;  the ROM's upper case, its lower case
MEM_LOWER = $17
CH_BLOCK = $A0                  ; a reversed space: all paper (both sets)
CH_INK   = $00                  ; chars14_mac's all ink ($D021)
CH_ROMSP = $20                  ; the ROM's space: all $D021 too
KEY_CBM_Q = $AB                 ; C= + Q, as GETIN gives it
KEY_STOP  = $03
KEY_HOME  = $13
KEY_CLOSE = $FF                 ; (the close box clicked)
BAR_ROW  = 1
STA_ROW  = 24
NLISTS   = 5
D_MAX    = 24                   ; the window dragged down at most (its
                                ;  title bar on row 24)
APP_QUITFX = $4000              ; the TV off on quitting: 6 pages lent

; what the lists poke
CTRL_TEXT = $1B                 ; $D011: text, 25 rows, YSCROLL 3
CTRL_24   = $13                 ;  24 rows (the border opened)
SPLIT_BG  = 14                  ; the demo's own colours: light blue
BORDER_BG = 15                  ;  light grey
MOVE_BG   = 14                  ;  light blue
TEXT_BG   = 0                   ; the example rows' paper: black
COL_METER = 5                   ; the meter: green (no list's colour)
B_TOP     = 48                  ; B's line 0 (d = 0): 3 above text row 0

        .segment "ZEROPAGE"
cp:     .res 2                  ; (puts)
dp:     .res 2                  ; (puts: where on the screen)
sp:     .res 2                  ; (the font's copy)
        .segment "ZPFREE": zeropage ; ($FB: raster.cfg)
RS_ZP:  .res 2                  ; (raster.inc)

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"               ; 10 SYS ...
        prog_info "+PNCEIDGKH #T"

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
        lda #FONT_MEM
        sta VIC_MEMSETUP
        lda #COL_INK
        sta VIC_BG0
        lda #COL_FRAME
        sta VIC_BORDER
        lda #0
        sta NDX
        sta cur
        sta t
        sta t2
        sta m_on
        sta dg_d
        sta dg_n
        sta dg_hold
        sta mb_prev
        sta IDLE
        jsr sine
        ldx #0                  ; the screen behind: bands of 8 lines
:       txa
        lsr a
        lsr a
        lsr a
        and #7
        tay
        lda behind,y
        sta fl_cols,x
        inx
        cpx #8*D_MAX
        bne :-
        ldx #L4_LEN-1           ; list 4: two copies
:       lda l_move,x
        sta mv_a,x
        sta mv_b,x
        dex
        bpl :-
        lda #<l_bars            ; B: the first list
        sta cur_b
        lda #>l_bars
        sta cur_b+1
        jsr mouse_init
        jsr draw_screen
        ldx #<l_a               ; A: the screen behind; B from S
        ldy #>l_a
        jsr rs_start
        sei                     ; the meter in front of raster.inc's IRQ
        lda #<meter_irq
        sta CINV
        lda #>meter_irq
        sta CINV+1
        cli

; the loop: once a frame (at B's END), the keys and the mouse; list 4
; moved, list 5's window moved
loop:   lda rs_frame
:       cmp rs_frame
        beq :-
        lda cur
        cmp #3
        bne :+
        jsr move
:       lda cur
        cmp #4
        bne :+
        lda dg_hold             ; (held: the mouse's)
        bne :+
        jsr two
:       jsr poll
        bcc loop
quit:   jmp sys_quit            ; the machine as it was (app.inc)
QUIT_HOOK = 1
quit_hook:
        jsr rs_stop             ; the IRQ (sys_back the VIC's registers)
        lda #0
        sta VIC_SPRXHI
        rts

        .include "app.inc"
RS_TWO = 1                      ; (A and B)
RS_LASTS = 1                    ; (RS_LAST(n): BORDER's end)
        .include "raster.inc"

; ---------------------------------------------------------------------------
; The screen behind (list A) and the drag

; dg_top: (A's CALL at 14) S = B_TOP + 8d, B this frame's list, the
; border above: the frame's (d = 0) or the screen behind's (black); the
; background the frame's too (BORDER's opened top border shows it)
dg_top: lda dg_d
        asl a
        asl a
        asl a
        sta dg_n                ; (fld's lines)
        clc
        adc #B_TOP
        sta rs_split
        lda #0
        adc #0
        sta rs_split+1
        lda cur_b
        sta rs_b
        lda cur_b+1
        sta rs_b+1
        lda #COL_FRAME
        ldx dg_d
        beq :+
        lda #0
:       sta VIC_BORDER
        lda #COL_FRAME
        sta VIC_BG0
        rts

; fld: (A's CALL at 46) 8d lines with no row started: each line YSCROLL
; set to the line after next (never the line's own: no bad line), the
; background at the line's start a band of the screen behind (fl_cols);
; then YSCROLL 3 again, so the window's row 0 starts at 51 + 8d. About 40
; cycles a line (it must not miss one)
fld:    ldy #0
        cpy dg_n
        beq @r
@l:     ldx fl_cols,y           ; this line's colour
        lda VIC_RASTER
:       cmp VIC_RASTER
        beq :-
        stx VIC_BG0             ; (at the line's start: no step in it)
        adc #3                  ; (A: the line before; C clear: A less)
        and #7
        ora #CTRL_TEXT & $F8
        sta VIC_CTRL1
        iny
        cpy dg_n
        bne @l
        lda #CTRL_TEXT
        sta VIC_CTRL1
@r:     rts

; meter_irq: (CINV, A X Y on the stack) with the meter on, the border in
; COL_METER, and a frame pushed for raster.inc's RTI (its own end, or the
; KERNAL's) to come back to m_end; then raster.inc's IRQ
meter_irq:
        lda m_on
        beq @go
        lda #>m_end
        pha
        lda #<m_end
        pha
        php                     ; (I set: m_end with interrupts off)
        pha                     ; A X Y: raster.inc's end takes them
        pha
        pha
        lda VIC_BORDER          ; (a nested one: the border already ours)
        and #$0F
        cmp #COL_METER
        beq :+
        sta m_bord
        lda #COL_METER
        sta VIC_BORDER
:
@go:    jmp rs_irq
; m_end: the border as before, unless the list poked its own meanwhile
m_end:  lda VIC_BORDER
        and #$0F
        cmp #COL_METER
        bne :+
        lda m_bord
        sta VIC_BORDER
:       pla
        tay
        pla
        tax
        pla
        rti

; ---------------------------------------------------------------------------
; The lists' work in the main loop

; move: list 4's bar: its next line into the copy not shown, which is B
; from the next frame
move:   inc t
        inc t
        ldx t
        lda sin_t,x             ; 22 + 2 sin: rows 2-23 for its 16 lines
        asl a
        adc #22-1               ; (its WAIT: the line before)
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
        ; (on to set_b)

; set_b: X/Y the list B from the next frame (dg_top takes it)
set_b:  sei
        stx cur_b
        sty cur_b+1
        cli
        rts

; two: list 5: the window down and up, 0-12 rows, a row every 4 frames
two:    inc t2
        lda t2
        lsr a
        lsr a
        cmp #24
        bcc :+
        lda #0
        sta t2
:       cmp #13
        bcc :+
        eor #$FF                ; 24 - n
        sec
        adc #24
:       sta dg_d
        rts

; bar: (list 4's CALL, on the line before the bar) BAR_H lines each in its
; colour, set as each line starts: the border, then the background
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

; sine: sin_t, 1-63 round 32, 256 steps (from a quarter)
sine:   ldx #0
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
        rts

; ---------------------------------------------------------------------------
; Keys and the mouse

; poll: RUN/STOP, a key, the mouse; carry set: quit
poll:   lda STKEY               ; RUN/STOP: quit
        cmp #$7F
        bne @in
:       lda STKEY               ; (let go first)
        cmp #$7F
        beq :-
        sec
        rts
@in:    jsr mouse
        bcs @key
        jsr GETIN
        bne @key
        clc
        rts
@key:   cmp #'Q'
        beq @quit
        cmp #KEY_CBM_Q
        beq @quit
        cmp #KEY_CLOSE
        beq @quit
        cmp #KEY_STOP
        beq @quit
        cmp #'M'
        bne :+
        lda m_on
        eor #1
        sta m_on
        jsr draw_bar
        clc
        rts
:       cmp #'D'                ; a row down
        bne :+
        lda dg_d
        cmp #D_MAX
        bcs @no
        inc dg_d
        clc
        rts
:       cmp #KEY_HOME           ; back up
        bne :+
        lda #0
        sta dg_d
        clc
        rts
:       cmp #'N'+$80            ; the one before
        bne :+
        ldx cur
        bne @pr
        ldx #NLISTS
@pr:    dex
        txa
        jmp choose
:       cmp #'N'                ; the next list
        beq @next
        cmp #' '
        beq @next
        sec                     ; 1-5
        sbc #'1'
        cmp #NLISTS
        bcs @no
        jmp choose
@next:  ldx cur
        inx
        txa
        cmp #NLISTS
        bcc :+
        lda #0
:       jmp choose
@quit:  sec
        rts
@no:    clc
        rts

; choose: A = the list (0-4): B from the next frame, its rows and the
; status line drawn; carry clear
choose: cmp cur
        beq @r
        ldx cur
        sta cur
        cpx #4                  ; from TWO: the window back up
        bne :+
        lda #0
        sta dg_d
:       lda cur
        cmp #3                  ; list 4: the copy not shown, written
        bne :+
        jsr move
        jmp @d
:       asl a
        tax
        lda lists+1,x
        tay
        lda lists,x
        tax
        jsr set_b
@d:     jsr draw_rows
@r:     clc
        rts

; mouse: the pointer follows the mouse; held on the title bar, the window
; follows it (dg_d its row); a click on a button: carry set, A its key,
; on the close box KEY_CLOSE. Its rows are the window's: the pointer's
; row - dg_d (above it: the screen behind, nothing)
mouse:  jsr mouse_get
        lda mdx                 ; (mouse_get: the IRQ moved the pointer)
        ora mdy
        beq @still
        lda mouse_on
        bne @move
        inc mouse_on
        jsr pointer_on
@move:
@still: jsr wheel_poll          ; the wheel: the next list, the one before
        lda wheel
        beq @nw
        asl a
        lda #'N'
        bcc :+
        lda #'N'+$80
:       sec
        rts
@nw:    jsr mouse_cell
        lda in_p1               ; the left button
        and #MB_LEFT
        tax
        eor mb_prev
        stx mb_prev
        sta tmp
        lda dg_hold             ; held: the window at the pointer's row
        beq @press
        txa
        beq @let
        lda mc_row
        cmp #D_MAX+1
        bcc :+
        lda #D_MAX
:       sta dg_d
        clc
        rts
@let:   sta dg_hold             ; let go: it stays
        clc
        rts
@press: txa                     ; pressed now (not before)?
        and tmp
        beq @no
        lda mouse_on
        beq @no
        lda mc_row              ; the window's row
        sec
        sbc dg_d
        bcc @no                 ; (the screen behind)
        bne @bar
        lda mc_col              ; the title bar: the close box, or held
        bne :+
        lda #KEY_CLOSE
        sec
        rts
:       lda #1
        sta dg_hold
@no:    clc
        rts
@bar:   cmp #BAR_ROW
        bne @no
        ldx mc_col
        lda bar_key,x           ; the button there (0: none)
        beq @no
        sec
        rts

; ---------------------------------------------------------------------------
; The screen

; draw_screen: the title bar, the button bar, the example rows (2-23), the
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
        jsr draw_bar
        ldx #0                  ; rows 2-23: black paper
        lda #TEXT_BG
:       sta COLRAM+80,x
        sta COLRAM+80+220,x
        sta COLRAM+80+440,x
        sta COLRAM+80+660,x
        inx
        cpx #220
        bne :-
        ldx #39                 ; the status line
        lda #COL_BTN
:       sta COLRAM+STA_ROW*40,x
        dex
        bpl :-
        ; (on to draw_rows)

; draw_rows: rows 2-23, blank (in the font each row is in for the list:
; CH_INK in ours, CH_ROMSP in the ROM's), their text; the status line
draw_rows:
        lda #<(SCREEN+80)
        sta dp
        lda #>(SCREEN+80)
        sta dp+1
        ldx #2
@r:     lda #CH_INK
        ldy cur                 ; SPLIT: rows 10-22 in the ROM's sets
        cpy #1
        bne :+
        cpx #10
        bcc :+
        cpx #23
        bcs :+
        lda #CH_ROMSP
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
        cpx #24
        bne @r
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

; puts: the text at A/Y (ASCII, $00 at its end) on the screen at dp, as
; reversed screen codes (the text of chars14_mac and the ROM's sets alike)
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

; draw_bar: the button bar: ^ the next letter a key's, a space the paper;
; METER lit (COL_ON) while it is on; PAL or NTSC at its right
draw_bar:
        ldx #0                  ; X: the text, Y: the column
        ldy #0
        stx key
@n:     lda bar_txt,x
        beq @rest
        inx
        cmp #'^'
        bne :+
        lda bar_txt,x               ; ^X: the button's key is X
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
        bne @c
        lda key
        cmp #'M'
        bne @btn
        lda m_on
        beq @btn
        lda #COL_ON
        bne @c
@btn:   lda #COL_BTN
@c:     sta COLRAM+BAR_ROW*40,y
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
        lda #<(SCREEN+BAR_ROW*40+35)
        sta dp
        lda #>(SCREEN+BAR_ROW*40+35)
        sta dp+1
        lda #<txt_ntsc          ; PAL or NTSC, as the machine is
        ldy #>txt_ntsc
        ldx app_caps
        bpl :+                  ; (CM_PAL: bit 7)
        lda #<txt_pal
        ldy #>txt_pal
:       jmp puts
        .assert CM_PAL = $80, error, "draw_bar: CM_PAL in bit 7"

PORTS_IRQ = 1                   ; the pointer moved by the IRQ (mouse_frame)
PORTS_WHEEL = 1
        .include "ports.inc"

        .segment "RODATA"

; a quarter of a sine, 31 high: 31 sin(90 k / 64 degrees), k 0-64
quarter: .byte 0,1,2,2,3,4,5,5,6,7,8,8,9,10,10,11,12,13,13,14,15,15,16
        .byte 17,17,18,18,19,20,20,21,21,22,22,23,23,24,24,25,25,26,26
        .byte 27,27,27,28,28,28,29,29,29,29,30,30,30,30,30,31,31,31,31
        .byte 31,31,31,31
BAR_H = 16
bar_cols: .byte 9, 2, 8, 10, 15, 7, 1, 1, 1, 1, 7, 15, 10, 8, 2, 9
behind:   .byte 6, 14, 3, 13, 7, 10, 8, 2 ; the screen behind's bands

row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrepeat
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrepeat

txt_title: .byte "RASTER  V", RASTER_VERSION, " ", 0
bar_txt:   .byte " ^NEXT ^METER ^QUIT", 0
txt_pal:   .byte "  PAL", 0
txt_ntsc:  .byte " NTSC", 0
; the text on all lists: row, column, the string (row 0: the end)
txt_rows:  .byte 3, 2
           .word t_r3
           .byte 4, 2
           .word t_r4
           .byte 6, 2
           .word t_r6
           .byte 7, 2
           .word t_r7
           .byte 11, 2
           .word t_r11
           .byte 12, 2
           .word t_r12
           .byte 13, 2
           .word t_r13
           .byte 17, 2
           .word t_r17
           .byte 18, 2
           .word t_r18
           .byte 19, 2
           .word t_r19
           .byte 0
t_r3:   .byte "A DISPLAY LIST: ONE RASTER IRQ", 0
t_r4:   .byte "RUNS ITS ENTRIES DOWN THE FRAME", 0
t_r6:   .byte "WAIT POKE POKES CALL JUMP KERNAL END", 0
t_r7:   .byte "TWO LISTS: A, THEN B FROM LINE S", 0
t_r11:  .byte "COMMON/RASTER.INC, DOCS/RASTER.MD", 0
t_r12:  .byte "N: THE NEXT LIST, 1-5 ONE OF THEM", 0
t_r13:  .byte "M: THE METER, THE IRQ'S WORK", 0
t_r17:  .byte "DRAG THE TITLE BAR DOWN (D, HOME):", 0
t_r18:  .byte "LIST A IS THE SCREEN BEHIND, B THIS", 0
t_r19:  .byte "FROM THE FIRST RUN64'S RASTER DEMO", 0
txt_st: .word t_s1, t_s2, t_s3, t_s4, t_s5
t_s1:   .byte "1 BARS: A WAIT AND 2 POKES A ROW", 0
t_s2:   .byte "2 SPLIT: $D018: THREE CHARACTER SETS", 0
t_s3:   .byte "3 BORDER: 24 ROWS AT 249, IT OPENS", 0
t_s4:   .byte "4 MOVE: A CALL, TWO COPIES SWAPPED", 0
t_s5:   .byte "5 TWO: A BEHIND, B FROM THE SPLIT", 0
lists:  .word l_bars, l_split, l_border, 0, l_bars

; ---------------------------------------------------------------------------
; The lists

; A, the screen behind: at 14 (vertical blank, PAL and NTSC) S and this
; frame's B (dg_top), the KERNAL's IRQ (the keys, the clock); at 46 the
; window held back 8d lines (fld); its END: B from S
l_a:    RS_WAIT 14
        RS_CALL dg_top
        RS_CALL mouse_frame     ; the mouse, the pointer (ports.inc)
        RS_KERNAL
        RS_WAIT 46
        RS_CALL fld
        RS_END

; B, the examples, from the window's top (line 48 when d = 0, 3 above its
; row 0): its colours, text, 25 rows, our font (whatever the list before
; left); the tail: the same colours for the status line
.macro TOP
        RS_POKE VIC_BORDER, COL_FRAME
        RS_POKE VIC_BG0, COL_INK
        RS_POKE VIC_CTRL1, CTRL_TEXT
        RS_POKE VIC_MEMSETUP, FONT_MEM
.endmacro
l_tail: RS_WAIT 242-B_TOP
        RS_POKE VIC_BORDER, COL_FRAME
        RS_POKE VIC_BG0, COL_INK
        RS_END

; 1: a bar a text row (rows 2-23), on the line above it (50 + 8r: no bad
; line near): the border first, then the background
.define BARS "GODBDOGJCIKHBHKICJLMPB" ; the colours, as 'A' + c
l_bars: TOP
        .repeat 22, i
        RS_WAIT 66 - B_TOP + 8*i
rs_c    .set .strat(BARS, i) - 'A'
        RS_POKE VIC_BORDER, rs_c
        RS_POKE VIC_BG0, rs_c
        .endrepeat
        RS_JUMP l_tail

; 2: rows 0-9 our font, 10-15 the ROM's upper case, 16-22 its lower case,
; ours again for the status line (each switch on a row's last line)
l_split:
        TOP
        RS_WAIT 66 - B_TOP
        RS_POKE VIC_BG0, SPLIT_BG
        RS_WAIT 130 - B_TOP
        RS_POKE VIC_MEMSETUP, MEM_UPPER
        RS_WAIT 178 - B_TOP
        RS_POKE VIC_MEMSETUP, MEM_LOWER
        RS_WAIT 234 - B_TOP
        RS_POKE VIC_MEMSETUP, FONT_MEM
        RS_JUMP l_tail

; 3: 24 rows between lines 247 and 251 (AT 249: the frame's line), 25
; again at the top (A's 14 and B's TOP): the VIC does not start the
; bottom border; bars in it, 4 lines each (PAL: 253-300; NTSC 253-261),
; then the colours again 11 lines before the frame's end (RS_LAST)
.define BOTB "JCIKHBBHKICJ"
l_border:
        TOP
        RS_WAIT 66 - B_TOP
        RS_POKE VIC_BG0, BORDER_BG
        RS_WAIT 242 - B_TOP
        RS_POKE VIC_BG0, COL_INK
        RS_AT 249
        RS_POKE VIC_CTRL1, CTRL_24
        .repeat 12, i
        RS_AT 253 + 4*i
rs_c    .set .strat(BOTB, i) - 'A'
        RS_POKE VIC_BORDER, rs_c
        RS_POKE VIC_BG0, rs_c
        .endrepeat
        RS_AT RS_LAST(11)               ; PAL 301 (NTSC 252: the frame ends
                                        ;  in the bars, at 263 or 262)
        RS_POKES VIC_BORDER, COL_FRAME, COL_INK ; ($D020 and $D021)
        RS_END

; 4: the bar: its WAIT's line written by move (in two copies, mv_a, mv_b)
l_move: TOP
        RS_WAIT 66 - B_TOP
        RS_POKE VIC_BG0, MOVE_BG
MV_LINE = * - l_move            ; (its low byte)
        RS_WAIT 100 - B_TOP
        RS_CALL bar
        RS_JUMP l_tail
L4_LEN = * - l_move

; the font (chars14_mac's codes $00-$DF), copied to FONT at the start
        .segment "FONT"
font_src: .incbin "chars14_mac.bin", 0, $E0*8

        .segment "BSS"
cur:    .res 1                  ; the list shown: 0-4
cur_b:  .res 2                  ; B, this frame's (dg_top)
t:      .res 1                  ; list 4: the bar's step
t2:     .res 1                  ; list 5: the window's
mv_n:   .res 1                  ;  the copy written next (0: mv_a)
mv_a:   .res L4_LEN
mv_b:   .res L4_LEN
m_on:   .res 1                  ; the meter on
m_bord: .res 1                  ;  the border under it
dg_d:   .res 1                  ; the window: rows down
dg_n:   .res 1                  ;  lines held back (8d, fld's)
dg_hold: .res 1                 ;  held by its title bar
fl_cols: .res 8*D_MAX           ; (fld) a colour a line: 8-line bands
key:    .res 1                  ; (draw_bar)
kcol:   .res 1
tmp:    .res 1
mb_prev: .res 1                 ; the left button, as last seen
bar_key: .res 40                ; the key of the button in each column
pc_t:   .res 1                  ; (ports.inc)
pc_w:   .res 1
sin_t:  .res 256
