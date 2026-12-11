; ===========================================================================
; uilab.s - UILAB, a laboratory for GUI ideas, and a demo
;
;   UILAB             four tabs of controls; Q quits
;
; The window as our programs' (docs/GUI.md): the title bar with the close
; box, a tab bar under it, the tab's content, a status line at the bottom
; that says what was done. In the ROM font, text reversed (the paper the
; colour RAM's), light or dark (theme.inc).
;
;   1 CONTROLS  check boxes, radio buttons, a slider, buttons
;   2 BARS      a progress bar, level meters, a list with a scroll bar
;   3 DIALOGS   buttons that open dialogs: an alert, a question, about
;   4 MENUS     a menu bar with pull-down menus
;
; Keys: 1-4 or F1/F3/F5/F7 the tabs; CRSR up/down the focus (on BARS:
; the list), CRSR left/right the slider (in a menu: the next menu);
; RETURN or SPACE does it; RUN/STOP or <- closes a dialog or a menu; Q,
; C= + Q or RUN/STOP quits. The mouse (1351, port 1): click anything.
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 1                 ; the ROM's upper case and graphics set
        .include "glyphs.inc"

.define UILAB_VERSION "0.04"

SCREEN  = $0400
COLRAM  = $D800
VIC_MEMSETUP = $D018           ; the screen and character set's places
VIC_BORDER = $D020
VIC_BG0    = $D021
SID_VOL    = $D418
CIA1_PRA = $DC00                ; (ports.inc)
SPR_DATA = $3000                ; the pointer's sprite (ports.inc)
CH_BLOCK = $A0                  ; a reversed space: the cell all paper
CH_INK   = $20                  ; a space: the cell all ink

KEY_STOP  = $03
KEY_RET   = $0D
KEY_DOWN  = $11
KEY_RIGHT = $1D
KEY_UP    = $91
KEY_LEFT  = $9D
KEY_F1    = $85
KEY_F3    = $86
KEY_F5    = $87
KEY_F7    = $88
KEY_BACK  = $5F                 ; the <- key
KEY_CBM_Q = $AB

ROW_TABS   = 1
ROW_STATUS = 24
ROW_TOP    = 2                  ; the content: rows 2-23
ROW_BOT    = 23

; items: 16 bytes each (Y = item * 16)
I_TAB  = 0                      ; its tab
I_ROW  = 1
I_COL  = 2
I_TYPE = 3
I_GRP  = 4                      ; radio: its group
I_VAL  = 5                      ; the value at the start
I_ACT  = 6                      ; button: what it does; menu: which
I_W    = 7                      ; its width on the screen (the mouse)
I_LBL  = 8                      ; its label (2)
T_CHECK  = 0
T_RADIO  = 1
T_BUTTON = 2
T_SLIDER = 3
T_MENU   = 4
SL_W = 16                       ; a slider's track

        .segment "ZEROPAGE"
sp:     .res 2                  ; the output's place on the screen
cp:     .res 2                  ;  and in colour RAM
sptr:   .res 2                  ; a string

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"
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
        lda #COL_INK
        sta VIC_BG0
        lda #COL_FRAME
        sta VIC_BORDER
        ldx #NITEMS-1           ; the values at the start
:       txa
        jsr item_y
        lda items+I_VAL,y
        sta val,x
        dex
        bpl :-
        lda TIME+2              ; the seed: never 0
        ora #1
        sta seed
        lda #0
        sta want_quit
        sta joy_mode
        sta mouse_on
        sta tab
        sta mb_prev
        sta prog
        sta top
        sta NDX
        ldx #3
:       lda #4
        sta level,x
        dex
        bpl :-
        jsr mouse_init
        jsr draw_all
        lda #<txt_hello
        ldx #>txt_hello
        jsr status

; the main loop: a jiffy, then the mouse, then a key
main:   lda want_quit       ; (FILE, QUIT)
        bne quit
        jsr tick
        bcc @key
        jsr click
        bcs quit
@key:   jsr GETIN
        beq main
        jsr key
        bcc main
quit:
        lda old_chars           ; the character set it was started with
        sta VIC_MEMSETUP
        lda #0
        sta NDX
        sta VIC_SPREN
        lda old_border
        sta VIC_BORDER
        lda old_bg
        sta VIC_BG0
        lda #$93
        jmp CHROUT

; ---------------------------------------------------------------------------
; tick: wait for the next jiffy; the pointer follows the mouse; the BARS
; tab moves. Carry set: a click (the left button pressed), at mc_row,
; mc_col.
tick:   lda TIME+2
:       cmp TIME+2
        beq :-
        lda tab
        cmp #1
        bne :+
        jsr bars_move
:       jsr read_ports
        lda joy_mode            ; the joystick (port 2): as keys, or as
        bne :+                  ;  the pointer (J switches)
        jsr joy_keys
        jmp @mse
:       jsr joy_pointer
@mse:   lda in_potx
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
@still: lda in_p1
        and #MB_LEFT
        tax
        eor mb_prev
        stx mb_prev
        beq @no
        txa
        beq @no                 ; (let go)
        lda mouse_on
        beq @no
        jsr mouse_cell
        sec
        rts
@no:    clc
        rts

; ---------------------------------------------------------------------------
; key: A, a key from the main loop; carry set: quit
key:    cmp #'J'                ; the joystick: keys or pointer
        bne :+
        lda joy_mode
        eor #1
        sta joy_mode
        tax
        lda joy_txt_lo,x
        pha
        lda joy_txt_hi,x
        tax
        pla
        jsr status
        clc
        rts
:       cmp #'Q'
        beq @quit
        cmp #KEY_CBM_Q
        beq @quit
        cmp #KEY_STOP
        beq @quit
        ldx #3                  ; 1-4, F1-F7: the tabs
:       cmp tab_keys,x
        beq @tab
        cmp tab_fkeys,x
        beq @tab
        dex
        bpl :-
        ldx tab
        cpx #1
        beq @bars
        cmp #KEY_DOWN
        beq @next
        cmp #KEY_UP
        beq @prev
        cmp #KEY_RIGHT
        beq @right
        cmp #KEY_LEFT
        beq @left
        cmp #KEY_RET
        beq @do
        cmp #' '
        beq @do
@none:  clc
        rts
@quit:  sec
        rts
@tab:   jsr set_tab
        clc
        rts
@bars:  cmp #KEY_DOWN           ; BARS: the list
        bne :+
        jsr list_down
        clc
        rts
:       cmp #KEY_UP
        bne @none
        jsr list_up
        clc
        rts
@next:  lda focus
        clc
        adc #1
        ldx tab
        cmp tab_end,x
        bcc @f
        lda tab_first,x
@f:     jsr set_focus
        clc
        rts
@prev:  lda focus
        ldx tab
        cmp tab_first,x
        beq :+
        sec
        sbc #1
        jmp @f
:       lda tab_end,x
        sec
        sbc #1
        jmp @f
@right: ldx focus               ; the slider; a menu: the next
        jsr type_of
        cmp #T_SLIDER
        bne @next
        lda val,x
        cmp #SL_W-1
        bcs @none
        inc val,x
        jmp @slid
@left:  ldx focus
        jsr type_of
        cmp #T_SLIDER
        bne @prev
        lda val,x
        beq @none
        dec val,x
@slid:  jsr slider_set
        clc
        rts
@do:    ldx focus
        jsr activate
        clc
        rts

tab_keys:  .byte "1234"
tab_fkeys: .byte KEY_F1, KEY_F3, KEY_F5, KEY_F7

; ---------------------------------------------------------------------------
; click: at mc_row, mc_col; carry set: quit
click:  lda mc_row
        bne @tabs
        lda mc_col              ; the close box
        bne @no
        sec
        rts
@tabs:  cmp #ROW_TABS
        bne @items
        ldx #3
        lda mc_col
:       cmp tab_col,x
        bcs :+
        dex
        bpl :-
:       jsr set_tab
@no:    clc
        rts
@items: lda tab
        cmp #1
        bne :+
        jmp bars_click
:       ldx tab                 ; an item of the tab, under the pointer
        lda tab_first,x
        sta tmp
@i:     lda tmp
        ldy tab
        cmp tab_end,y
        bcs @no
        jsr item_y
        lda items+I_ROW,y
        cmp mc_row
        bne @n
        lda mc_col
        sec
        sbc items+I_COL,y
        bcc @n
        cmp items+I_W,y
        bcs @n
        sta tmp2                ; (the column in the item)
        lda tmp
        jsr set_focus
        ldx tmp
        jsr type_of
        cmp #T_SLIDER
        bne @act
        lda items+I_W,y         ; the slider: the track's column (after
        sec                     ;  the label and a space)
        sbc #SL_W
        sta tmp3
        lda tmp2
        sec
        sbc tmp3
        bcc @no
        cmp #SL_W
        bcs @no
        ldx tmp
        sta val,x
        jsr slider_set
        clc
        rts
@act:   ldx tmp
        jsr activate
        clc
        rts
@n:     inc tmp
        jmp @i

; item_y: Y = A * 16 (keeps X)
item_y: asl a
        asl a
        asl a
        asl a
        tay
        rts

; type_of: A = item X's type (keeps X; Y = X * 16)
type_of:
        txa
        jsr item_y
        lda items+I_TYPE,y
        rts

; ---------------------------------------------------------------------------
; activate: item X: a check box flips, a radio button is chosen, a button
; does its act, a menu opens
activate:
        jsr type_of
        cmp #T_CHECK
        bne @radio
        lda val,x
        eor #1
        sta val,x
        jsr draw_item
        txa
        jsr item_y
        lda val,x
        bne :+
        lda #<txt_off
        ldx #>txt_off
        jmp status_lbl
:       lda #<txt_on
        ldx #>txt_on
        jmp status_lbl
@radio: cmp #T_RADIO
        bne @btn
        stx tmp
        lda items+I_GRP,y
        sta tmp2
        ldx #NITEMS-1           ; the group's others off
:       jsr type_of
        cmp #T_RADIO
        bne :+
        lda items+I_GRP,y
        cmp tmp2
        bne :+
        lda #0
        sta val,x
        jsr draw_item
:       dex
        bpl :--
        ldx tmp
        lda #1
        sta val,x
        jsr draw_item
        txa
        jsr item_y
        lda #<txt_chosen
        ldx #>txt_chosen
        jmp status_lbl
@btn:   cmp #T_BUTTON
        bne @menu
        lda items+I_ACT,y
        beq :+
        jmp dialog              ; 1-3: a dialog
:       lda #<txt_pressed
        ldx #>txt_pressed
        jmp status_lbl
@menu:  cmp #T_MENU
        bne :+
        jmp menu
:       rts

; slider_set: item X's value shown; the volume (SID) set from it
slider_set:
        jsr draw_item
        lda val,x
        sta SID_VOL
        rts

; set_tab: X, the tab
set_tab:
        stx tab
        jsr draw_all
        lda #<txt_hello
        ldx #>txt_hello
        jmp status

; set_focus: A, the item focused (the old and new drawn)
set_focus:
        ldx focus
        sta focus
        cpx #$FF
        beq :+
        jsr draw_item
:       ldx focus
        jmp draw_item

; ---------------------------------------------------------------------------
; drawing

; at: the output at row X, column Y (sp, cp; Y = 0)
at:     tya
        clc
        adc row_lo,x
        sta sp
        sta cp
        lda row_hi,x
        adc #0
        sta sp+1
        clc
        adc #>(COLRAM-SCREEN)
        sta cp+1
        ldy #0
        rts

; putc: A (a screen code) at sp+Y, in pcol; Y + 1
putc:   sta (sp),y
        lda pcol
        sta (cp),y
        iny
        rts

; fill: A, X times
fill:   sta tmp3
:       lda tmp3
        jsr putc
        dex
        bne :-
        rts

; puts: the string at A/X (ASCII, 0 at the end; a byte of $80 or more as
; it is: a glyph) at sp+Y
puts:   sta sptr
        stx sptr+1
@l:     sty tmpy
        ldy #0
        lda (sptr),y
        beq @r
        inc sptr
        bne :+
        inc sptr+1
:       ldy tmpy
        jsr conv
        jsr putc
        jmp @l
@r:     ldy tmpy
        rts

; conv: ASCII to a reversed screen code (a glyph as it is)
conv:   cmp #$80
        bcs @r
        cmp #$40
        bcc :+
        and #$3F
:       ora #$80
@r:     rts

; num2: A (0-99) as two digits
num2:   ldx #0
:       cmp #10
        bcc :+
        sbc #10
        inx
        bne :-
:       pha
        txa
        ora #$B0
        jsr putc
        pla
        ora #$B0
        jmp putc

; clear_rows: rows X to tmp, paper in pcol
clear_rows:
:       stx tmp4
        ldy #0
        jsr at
        ldx #40
        lda #CH_BLOCK
        jsr fill
        ldx tmp4
        inx
        cpx tmp
        bcc :-
        beq :-
        rts

; draw_all: the title bar, the tabs, the tab's content
draw_all:
        ldx #0                  ; the title bar
        ldy #0
        jsr at
        lda #COL_TITLE_ROM
        sta pcol
        ldx #40
        lda #CH_STRIPES
        jsr fill
        ldx #0
        ldy #0
        jsr at
        lda #CH_CLOSE
        jsr putc
        lda #COL_CLOSE          ; the close box's own colour
        sta COLRAM
        lda #CH_BLOCK
        jsr putc
        lda #<txt_title
        ldx #>txt_title
        jsr puts
        lda #CH_BLOCK
        jsr putc
        ldx #0                  ; the tabs
@t:     stx tmp5
        lda #COL_BTN
        cpx tab
        bne :+
        lda #COL_SEL
:       sta pcol
        ldy tab_col,x
        ldx #ROW_TABS
        jsr at
        ldx tmp5
        lda tab_lbl_lo,x
        pha
        lda tab_lbl_hi,x
        tax
        pla
        jsr puts
        ldy #1                  ; its key
        lda #COL_KEY
        sta (cp),y
        ldx tmp5
        inx
        cpx #4
        bne @t
        lda #COL_PAPER          ; the content
        sta pcol
        lda #ROW_BOT
        sta tmp
        ldx #ROW_TOP
        jsr clear_rows
        ldx tab                 ; the tab's items, the first focused
        lda tab_first,x
        sta focus
        cmp tab_end,x
        bne :+
        lda #$FF
        sta focus
:       lda tab
        cmp #1
        bne :+
        jsr bars_draw
        jmp @txt
:       cmp #3
        bne @items
        ldx #3                  ; MENUS: the bar
        ldy #0
        jsr at
        lda #COL_BTN
        sta pcol
        ldx #40
        lda #CH_BLOCK
        jsr fill
@items: ldx tab
        lda tab_first,x
        sta tmp5
:       ldx tmp5
        ldy tab
        txa
        cmp tab_end,y
        bcs :+
        jsr draw_item
        inc tmp5
        bne :-
:
@txt:   ldx tab                 ; and the tab's own text
        lda tab_text_lo,x
        sta sptr
        lda tab_text_hi,x
        sta sptr+1
        lda #COL_PAPER
        sta pcol
; texts: row, column, a string, ...; row $FF at the end
texts:  ldy #0
        lda (sptr),y
        cmp #$FF
        beq @r
        tax
        iny
        lda (sptr),y
        pha
        lda sptr
        clc
        adc #2
        sta tmp6
        lda sptr+1
        adc #0
        sta tmp7
        pla
        tay
        jsr at
        lda tmp6
        ldx tmp7
        jsr puts
        lda sptr                ; past its 0
        clc
        adc #1
        sta sptr
        bcc texts
        inc sptr+1
        bne texts
@r:     rts

; draw_item: item X (keeps X)
draw_item:
        stx tmp8
        jsr type_of
        sty tmp9
        lda items+I_ROW,y
        pha
        lda items+I_COL,y
        tay
        pla
        tax
        jsr at
        ldx tmp8
        lda #COL_PAPER          ; the colour: focused or not
        cpx focus
        bne :+
        lda #COL_SEL
:       sta pcol
        ldx tmp9
        lda items+I_TYPE,x
        cmp #T_BUTTON
        bcc @box
        bne @sl
        lda #COL_BTN            ; a button: [ LABEL ]
        ldx tmp8
        cpx focus
        bne :+
        lda #COL_SEL
:       sta pcol
        lda #CH_BLOCK
        jsr putc
        jsr @lbl
        lda #CH_BLOCK
        jsr putc
        ldx tmp8
        rts
@box:   ldx tmp8                ; a check box, a radio button: its mark
        lda val,x
        ldx tmp9
        asl a
        ora items+I_TYPE,x
        tax
        lda marks,x
        jsr putc
        lda #CH_BLOCK
        jsr putc
        jsr @lbl
        ldx tmp8
        rts
@sl:    cmp #T_MENU
        bne @slider
        lda #COL_BTN            ; a menu's title
        ldx tmp8
        cpx focus
        bne :+
        lda #COL_SEL
:       sta pcol
        lda #CH_BLOCK
        jsr putc
        jsr @lbl
        lda #CH_BLOCK
        jsr putc
        ldx tmp8
        rts
@slider:
        jsr @lbl                ; LABEL track nn
        lda #CH_BLOCK
        jsr putc
        lda #COL_BTN
        sta pcol
        ldx tmp8
        lda val,x
        sta tmp3
        ldx #0
:       lda #CH_SB_TRACK
        cpx tmp3
        bne :+
        lda #CH_INK             ; the thumb
:       stx tmp4
        jsr putc
        ldx tmp4
        inx
        cpx #SL_W
        bne :--
        lda #COL_PAPER
        sta pcol
        lda #CH_BLOCK
        jsr putc
        ldx tmp8
        lda val,x
        jsr num2
        ldx tmp8
        rts
@lbl:   ldx tmp9
        lda items+I_LBL,x
        pha
        lda items+I_LBL+1,x
        tax
        pla
        jmp puts

marks:  .byte CH_BOX, CH_RADIO, CH_BOX_ON, CH_RADIO_ON

; status: the string at A/X on the status line (the rest cleared)
status: pha
        txa
        pha
        ldx #ROW_STATUS
        ldy #0
        jsr at
        lda #COL_EDIT
        sta pcol
        ldx #40
        lda #CH_BLOCK
        jsr fill
        ldx #ROW_STATUS
        ldy #1
        jsr at
        pla
        tax
        pla
        jmp puts

; status_lbl: the label of the item at Y (items), then the string at A/X
status_lbl:
        sta tmp6
        stx tmp7
        lda items+I_LBL,y
        ldx items+I_LBL+1,y
        jsr status
        lda tmp6
        ldx tmp7
        jmp puts

; ---------------------------------------------------------------------------
; BARS: a progress bar, four level meters, a list with a scroll bar

PB_ROW = 5
PB_COL = 4
PB_W   = 32
LV_ROW = 9                      ; the meters: rows 9-20
LV_H   = 12
LST_ROW = 9                     ; the list: rows 9-20, 40 lines
LST_COL = 20
LST_H   = 12
LST_N   = 40
SB_COL  = 34                    ; its scroll bar

bars_draw:
        jsr prog_draw
        jsr levels_draw
        jmp list_draw

; bars_move: a jiffy: the progress (as fast as CONTROLS' SPEED says), the
; meters every other jiffy
bars_move:
        lda #1                  ; the speed: which radio button is on
        sta spd
        ldx #NITEMS-1
@s:     jsr type_of
        cmp #T_RADIO
        bne @n
        lda val,x
        beq @n
        lda items+I_ACT,y
        sta spd
@n:     dex
        bpl @s
        lda spd
        clc
        adc prog
        sta prog
        jsr prog_draw
        lda TIME+2
        and #1
        bne @r
        ldx #3                  ; the meters: a random walk
@m:     jsr rnd             ; -2, -1, +1, +2
        and #3
        tay
        lda level,x
        clc
        adc lv_step,y
        bpl :+
        lda #0
:       cmp #LV_H+1
        bcc :+
        lda #LV_H
:       sta level,x
        dex
        bpl @m
        jsr levels_draw
@r:     rts

prog_draw:
        ldx #PB_ROW
        ldy #PB_COL
        jsr at
        lda prog                ; cells: prog / 8
        lsr a
        lsr a
        lsr a
        sta tmp3
        ldx #0
:       lda #COL_SEL
        cpx tmp3
        bcc :+
        lda #COL_BTN
:       sta pcol
        lda #CH_BLOCK
        stx tmp4
        jsr putc
        ldx tmp4
        inx
        cpx #PB_W
        bne :--
        lda #COL_PAPER
        sta pcol
        lda #CH_BLOCK
        jsr putc
        lda prog                ; the percent: prog * 100 / 256
        sta tmp3
        lda #0
        sta tmp4
        sta tmp5
        ldx #100
:       lda tmp4
        clc
        adc tmp3
        sta tmp4
        bcc :+
        inc tmp5
:       dex
        bne :--
        lda tmp5
        jsr num2
        lda #'%'
        jsr conv
        jmp putc

levels_draw:
        ldx #3
@m:     stx tmp5
        lda #0
        sta tmp6                ; the row from the top
@r:     ldx tmp5
        lda tmp6
        clc
        adc #LV_ROW
        pha
        lda lv_col,x
        tay
        lda #LV_H
        sec
        sbc tmp6                ; the height of this row (12 at the top)
        sta tmp7
        pla
        tax
        jsr at
        ldx tmp5
        lda level,x
        cmp tmp7
        lda #COL_BTN            ; empty
        bcc :+
        lda #COL_EDIT           ; the top three: the loud
        ldx tmp6
        cpx #3
        bcc :+
        lda #COL_SEL
:       sta pcol
        lda #CH_BLOCK
        jsr putc
        lda #CH_BLOCK
        jsr putc
        inc tmp6
        lda tmp6
        cmp #LV_H
        bne @r
        ldx tmp5
        dex
        bpl @m
        rts

lv_col: .byte 4, 7, 10, 13
lv_step: .byte $FE, $FF, 1, 2

list_draw:
        lda #0
        sta tmp5
@l:     lda tmp5
        clc
        adc #LST_ROW
        tax
        ldy #LST_COL
        jsr at
        lda #COL_PAPER
        sta pcol
        lda #<txt_line
        ldx #>txt_line
        jsr puts
        lda tmp5
        clc
        adc top
        adc #1
        jsr num2
        lda #CH_BLOCK
        jsr putc
        inc tmp5
        lda tmp5
        cmp #LST_H
        bne @l
        lda #0                  ; the scroll bar: arrows, the track, the
        sta tmp5                ;  thumb
@s:     lda tmp5
        clc
        adc #LST_ROW
        tax
        ldy #SB_COL
        jsr at
        lda #COL_BTN
        sta pcol
        lda tmp5
        bne :+
        lda #CH_UP
        bne @p
:       cmp #LST_H-1
        bne :+
        lda #CH_DOWN
        bne @p
:       ldx top
        sec
        sbc #1
        cmp thumb,x
        bne @tr
        lda #CH_INK
        bne @p
@tr:    lda #CH_SB_TRACK
@p:     jsr putc
        inc tmp5
        lda tmp5
        cmp #LST_H
        bne @s
        rts

TOP_MAX = LST_N - LST_H
thumb:  .repeat TOP_MAX+1, i    ; the thumb's row in the track (0-9)
        .byte i * (LST_H-3) / TOP_MAX
        .endrepeat

list_down:
        lda top
        cmp #TOP_MAX
        bcs :+
        inc top
        jsr list_draw
:       rts

list_up:
        lda top
        beq :+
        dec top
        jsr list_draw
:       rts

; bars_click: the scroll bar's arrows a line, its track a page
bars_click:
        lda mc_col
        cmp #SB_COL
        bne @no
        lda mc_row
        sec
        sbc #LST_ROW
        bcc @no
        cmp #LST_H
        bcs @no
        tax
        bne :+
        jsr list_up
        clc
        rts
:       cpx #LST_H-1
        bne :+
        jsr list_down
        clc
        rts
:       dex                     ; above the thumb or below
        ldy top
        txa
        cmp thumb,y
        bcc @pgup
        lda top
        clc
        adc #LST_H-1
        cmp #TOP_MAX
        bcc :+
        lda #TOP_MAX
:       sta top
        jsr list_draw
@no:    clc
        rts
@pgup:  lda top
        sec
        sbc #LST_H-1
        bcs :+
        lda #0
:       sta top
        jsr list_draw
        clc
        rts

; rnd: A, a random byte (xorshift)
rnd:    lda seed
        asl a
        eor seed
        sta seed
        lsr a
        eor seed
        sta seed
        asl a
        asl a
        eor seed
        sta seed
        rts

; ---------------------------------------------------------------------------
; DIALOGS: a box in the middle, a message, buttons; RETURN the focused
; button, RUN/STOP or <- cancels, CRSR left/right the focus

DG_TOP = 7
DG_BOT = 16
DG_L   = 5
DG_W   = 30
DG_BTN = 14                     ; the buttons' row
BT_OK  = 9                      ; their columns
BT_CAN = 21

; dialog: A (1-3), which (items' I_ACT)
dialog: ldx focus
        stx dg_f
        sec
        sbc #1
        sta dg
        tax
        lda dg_nbtn,x
        sta dg_n
        lda #0
        sta dg_sel
        jsr dg_draw
@loop:  jsr tick
        bcc @key
        lda mc_row              ; a click on a button
        cmp #DG_BTN
        bne @loop
        lda mc_col
        cmp #BT_OK
        bcc @loop
        cmp #BT_OK+6
        bcc @ok
        ldx dg_n
        cpx #2
        bne @loop
        cmp #BT_CAN
        bcc @loop
        cmp #BT_CAN+10
        bcs @loop
        bcc @can
@key:   jsr GETIN
        beq @loop
        cmp #KEY_STOP
        beq @can
        cmp #KEY_BACK
        beq @can
        cmp #KEY_RET
        beq @sel
        cmp #' '
        beq @sel
        cmp #KEY_LEFT
        beq @lr
        cmp #KEY_RIGHT
        bne @loop
@lr:    lda dg_n
        cmp #2
        bne @loop
        lda dg_sel
        eor #1
        sta dg_sel
        jsr dg_btns
        jmp @loop
@sel:   lda dg_sel
        bne @can
@ok:    lda #<txt_ok
        ldx #>txt_ok
        bne @done
@can:   lda #<txt_cancel
        ldx #>txt_cancel
@done:  pha
        txa
        pha
        jsr draw_all            ; the dialog gone: the tab again
        lda dg_f
        jsr set_focus
        ldx dg
        lda dg_name_lo,x
        pha
        lda dg_name_hi,x
        tax
        pla
        jsr status
        pla
        tax
        pla
        jmp puts

dg_draw:
        lda #COL_BTN            ; the frame
        sta pcol
        ldx #DG_TOP
        ldy #DG_L
        jsr at
        lda #CH_ROUND_TL
        jsr putc
        ldx #DG_W-2
        lda #CH_EDGE_T
        jsr fill
        lda #CH_ROUND_TR
        jsr putc
        ldx #DG_TOP+1
@r:     stx tmp5
        ldy #DG_L
        jsr at
        lda #COL_BTN
        sta pcol
        lda #CH_EDGE_L
        jsr putc
        lda #COL_PAPER
        sta pcol
        ldx #DG_W-2
        lda #CH_BLOCK
        jsr fill
        lda #COL_BTN
        sta pcol
        lda #CH_EDGE_R
        jsr putc
        ldx tmp5
        inx
        cpx #DG_BOT
        bne @r
        ldy #DG_L
        jsr at
        lda #CH_ROUND_BL
        jsr putc
        ldx #DG_W-2
        lda #CH_EDGE_B
        jsr fill
        lda #CH_ROUND_BR
        jsr putc
        ldx dg                  ; its title, its lines
        lda dg_text_lo,x
        sta sptr
        lda dg_text_hi,x
        sta sptr+1
        lda #COL_PAPER
        sta pcol
        jsr texts
dg_btns:
        lda #COL_BTN
        ldx dg_sel
        bne :+
        lda #COL_SEL
:       sta pcol
        ldx #DG_BTN
        ldy #BT_OK
        jsr at
        lda #<txt_bok
        ldx #>txt_bok
        jsr puts
        lda dg_n
        cmp #2
        bne :++
        lda #COL_BTN
        ldx dg_sel
        beq :+
        lda #COL_SEL
:       sta pcol
        ldx #DG_BTN
        ldy #BT_CAN
        jsr at
        lda #<txt_bcan
        ldx #>txt_bcan
        jsr puts
:       rts

dg_nbtn:    .byte 1, 2, 1
dg_text_lo: .byte <dg_alert, <dg_ask, <dg_about
dg_text_hi: .byte >dg_alert, >dg_ask, >dg_about
dg_name_lo: .byte <txt_alert, <txt_ask, <txt_about
dg_name_hi: .byte >txt_alert, >txt_ask, >txt_about

; ---------------------------------------------------------------------------
; MENUS: a pull-down under the focused title; CRSR up/down an entry,
; left/right the next menu, RETURN chooses, RUN/STOP or <- closes

MN_ROW = 4                      ; the first entry's row
MN_N   = 4                      ; entries a menu
MN_W   = 14

menu:   lda items+I_ACT,y       ; which menu
        sta mn
        lda #0
        sta mn_sel
@open:  jsr mn_draw
@loop:  jsr tick
        bcc @key
        lda mc_row              ; a click: an entry, a title, or away
        cmp #3
        bne :+
        jmp @title
@cl:    jmp @close
@dd:    jmp @do
:       sec
        sbc #MN_ROW
        bcc @cl
        cmp #MN_N
        bcs @cl
        sta mn_sel
        ldx focus
        jsr type_of
        lda mc_col
        sec
        sbc items+I_COL,y
        bcc @cl
        cmp #MN_W
        bcs @cl
        bcc @dd
@key:   jsr GETIN
        beq @loop
        cmp #KEY_STOP
        beq @cl
        cmp #KEY_BACK
        beq @cl
        cmp #KEY_RET
        beq @dd
        cmp #' '
        beq @dd
        cmp #KEY_DOWN
        bne :+
        lda mn_sel
        cmp #MN_N-1
        bcs @loop
        inc mn_sel
        jsr mn_draw
        jmp @loop
:       cmp #KEY_UP
        bne :+
        lda mn_sel
        beq @loop
        dec mn_sel
        jsr mn_draw
        jmp @loop
:       cmp #KEY_RIGHT
        beq @next
        cmp #KEY_LEFT
        bne @loop
        ldx #3                  ; (the one before: three on)
        bne :+
@next:  ldx #1
:       stx tmp
        lda mn
        clc
        adc tmp
        and #3
@to:    sta mn                  ; another menu: the old one gone
        ldx #3
        clc
        adc tab_first,x
        sta focus
        jsr mn_close
        lda #0
        sta mn_sel
        jmp @open
@title: ldx #3                  ; a click on a title
        lda tab_first,x
        sta tmp
@t:     lda tmp
        ldy #3
        cmp tab_end,y
        bcs @close
        jsr item_y
        lda mc_col
        sec
        sbc items+I_COL,y
        bcc :+
        cmp items+I_W,y
        bcs :+
        lda items+I_ACT,y
        jmp @to
:       inc tmp
        bne @t
@close: jsr mn_close
        lda #<txt_closed
        ldx #>txt_closed
        jmp status
@do:    jsr mn_close            ; chosen: "FILE: OPEN"
        lda mn                  ; (FILE, QUIT: quits)
        bne :+
        lda mn_sel
        cmp #3
        bne :+
        sta want_quit
:
        ldx focus
        jsr type_of
        lda items+I_LBL,y
        ldx items+I_LBL+1,y
        jsr status
        lda #':'
        jsr conv
        jsr putc
        lda #CH_BLOCK
        jsr putc
        lda mn                  ; the entry: mn * 4 + mn_sel
        asl a
        asl a
        ora mn_sel
        tax
        lda mn_lo,x
        pha
        lda mn_hi,x
        tax
        pla
        jmp puts

; mn_close: the menu gone: the tab drawn again, the focus kept
mn_close:
        lda focus
        pha
        jsr draw_all
        pla
        jmp set_focus

mn_draw:
        ldx focus
        jsr draw_item
        jsr type_of
        lda items+I_COL,y
        sta tmp4
        lda #0
        sta tmp5
@e:     lda tmp5
        clc
        adc #MN_ROW
        tax
        ldy tmp4
        jsr at
        lda #COL_BTN
        ldx tmp5
        cpx mn_sel
        bne :+
        lda #COL_SEL
:       sta pcol
        lda #CH_BLOCK
        jsr putc
        lda mn
        asl a
        asl a
        ora tmp5
        tax
        lda mn_lo,x
        pha
        lda mn_hi,x
        tax
        pla
        jsr puts
:       cpy #MN_W
        bcs :+
        lda #CH_BLOCK
        jsr putc
        jmp :-
:       inc tmp5
        lda tmp5
        cmp #MN_N
        bne @e
        rts

; ---------------------------------------------------------------------------
; data

        .segment "RODATA"

row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrepeat
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrepeat

; the tabs: " 1 CONTROLS " " 2 BARS " " 3 DIALOGS " " 4 MENUS "
tab_col:    .byte 0, 12, 20, 31
tab_lbl_lo: .byte <tl0, <tl1, <tl2, <tl3
tab_lbl_hi: .byte >tl0, >tl1, >tl2, >tl3
tl0:    .byte " 1 CONTROLS ", 0
tl1:    .byte " 2 BARS ", 0
tl2:    .byte " 3 DIALOGS ", 0
tl3:    .byte " 4 MENUS ", 0
tab_first: .byte 0, 9, 9, 12    ; the tabs' items: first, and past the last
tab_end:   .byte 9, 9, 12, 16
tab_text_lo: .byte <tx0, <tx1, <tx2, <tx3
tab_text_hi: .byte >tx0, >tx1, >tx2, >tx3

.macro item tb, row, col, type, grp, v, act, label
        .local l
        .byte tb, row, col, type, grp, v, act
  .if type = T_BUTTON || type = T_MENU
        .byte .strlen(label) + 2
  .elseif type = T_SLIDER
        .byte .strlen(label) + 1 + SL_W
  .else
        .byte .strlen(label) + 2
  .endif
        .word l
        .res 6
        .pushseg
        .segment "CODE"
l:      .byte label, 0
        .popseg
.endmacro

items:
        item 0,  5, 3, T_CHECK,  0, 1, 0, "SOUND"
        item 0,  6, 3, T_CHECK,  0, 0, 0, "WRAP LONG LINES"
        item 0,  7, 3, T_CHECK,  0, 1, 0, "SHOW HIDDEN FILES"
        item 0, 11, 3, T_RADIO,  1, 0, 1, "SLOW"
        item 0, 12, 3, T_RADIO,  1, 1, 2, "NORMAL"
        item 0, 13, 3, T_RADIO,  1, 0, 4, "FAST"
        item 0, 17, 3, T_SLIDER, 0, 15, 0, "VOLUME"
        item 0, 20, 3, T_BUTTON, 0, 0, 0, "OK"
        item 0, 20, 9, T_BUTTON, 0, 0, 0, "CANCEL"
        item 2,  6, 3, T_BUTTON, 0, 0, 1, "ALERT..."
        item 2,  9, 3, T_BUTTON, 0, 0, 2, "QUESTION..."
        item 2, 12, 3, T_BUTTON, 0, 0, 3, "ABOUT UILAB..."
        item 3,  3, 1, T_MENU,   0, 0, 0, "FILE"
        item 3,  3, 8, T_MENU,   0, 0, 1, "EDIT"
        item 3,  3, 15, T_MENU,  0, 0, 2, "VIEW"
        item 3,  3, 22, T_MENU,  0, 0, 3, "HELP"
NITEMS = (* - items) / 16


; the tabs' own text: row, column, string; $FF
tx0:    .byte 3, 1, "CHECK BOXES", 0
        .byte 9, 1, "RADIO BUTTONS: THE BARS' SPEED", 0
        .byte 15, 1, "A SLIDER: THE SID'S VOLUME", 0
        .byte 22, 1, "CRSR TO MOVE, RETURN OR CLICK TO USE", 0
        .byte $FF
tx1:    .byte 3, 1, "A PROGRESS BAR", 0
        .byte 7, 1, "LEVELS", 0
        .byte 7, 20, "A LIST: CRSR UP/DOWN", 0
        .byte $FF
tx2:    .byte 3, 1, "BUTTONS THAT OPEN A DIALOG", 0
        .byte 22, 1, "RETURN: THE BUTTON, RUN/STOP: CANCEL", 0
        .byte $FF
tx3:    .byte 9, 1, "RETURN OR A CLICK OPENS A MENU,", 0
        .byte 10, 1, "CRSR TO CHOOSE, RUN/STOP CLOSES", 0
        .byte $FF

dg_alert:
        .byte DG_TOP+1, DG_L+2, "ALERT", 0
        .byte DG_TOP+3, DG_L+2, "SOMETHING HAPPENED THAT", 0
        .byte DG_TOP+4, DG_L+2, "YOU SHOULD KNOW ABOUT.", 0
        .byte $FF
dg_ask: .byte DG_TOP+1, DG_L+2, "QUESTION", 0
        .byte DG_TOP+3, DG_L+2, "THROW AWAY THE CHANGES", 0
        .byte DG_TOP+4, DG_L+2, "TO THIS EFFECT?", 0
        .byte $FF
dg_about:
        .byte DG_TOP+1, DG_L+2, "UILAB V", UILAB_VERSION, 0
        .byte DG_TOP+3, DG_L+2, "A LABORATORY FOR GUI IDEAS", 0
        .byte DG_TOP+4, DG_L+2, "OF SONIDO64 AND MINIBENCH", 0
        .byte $FF

mn_lo:  .byte <m00, <m01, <m02, <m03, <m10, <m11, <m12, <m13
        .byte <m20, <m21, <m22, <m23, <m30, <m31, <m32, <m33
mn_hi:  .byte >m00, >m01, >m02, >m03, >m10, >m11, >m12, >m13
        .byte >m20, >m21, >m22, >m23, >m30, >m31, >m32, >m33
m00:    .byte "NEW", 0
m01:    .byte "OPEN...", 0
m02:    .byte "SAVE", 0
m03:    .byte "QUIT", 0
m10:    .byte "UNDO", 0
m11:    .byte "CUT", 0
m12:    .byte "COPY", 0
m13:    .byte "PASTE", 0
m20:    .byte "BY NAME", 0
m21:    .byte "BY SIZE", 0
m22:    .byte "BY TYPE", 0
m23:    .byte "FULL SCREEN", 0
m30:    .byte "KEYS", 0
m31:    .byte "MOUSE", 0
m32:    .byte "GLOSSARY", 0
m33:    .byte "ABOUT", 0

txt_title:  .byte "UILAB  V", UILAB_VERSION, 0
txt_hello:  .byte "1-4 TABS, J JOYSTICK, Q QUITS", 0
joy_txt_lo: .byte <txt_jkeys, <txt_jptr
joy_txt_hi: .byte >txt_jkeys, >txt_jptr
txt_jkeys:  .byte "JOYSTICK: AS THE CURSOR KEYS AND RETURN", 0
txt_jptr:   .byte "JOYSTICK: AS THE MOUSE POINTER", 0
txt_on:     .byte ": ON", 0
txt_off:    .byte ": OFF", 0
txt_chosen: .byte ": CHOSEN", 0
txt_pressed: .byte ": PRESSED", 0
txt_closed: .byte "MENU CLOSED", 0
txt_ok:     .byte ": OK", 0
txt_cancel: .byte ": CANCEL", 0
txt_alert:  .byte "ALERT", 0
txt_ask:    .byte "QUESTION", 0
txt_about:  .byte "ABOUT", 0
txt_bok:    .byte " OK ", 0
txt_bcan:   .byte " CANCEL ", 0
txt_line:   .byte " LINE ", 0

        .segment "CODE"
PORTS_JOY = 1                   ; the joystick as keys, or as the pointer
        .include "ports.inc"

        .segment "BSS"
old_border: .res 1
old_chars:  .res 1
old_bg:  .res 1
tab:     .res 1
focus:   .res 1                 ; the item focused ($FF: none)
val:     .res 16                ; the items' values
pcol:    .res 1                 ; the colour putc writes
mb_prev: .res 1
prog:    .res 1                 ; the progress, 0-255
level:   .res 4                 ; the meters, 0-12
top:     .res 1                 ; the list's first line shown
seed:    .res 1
dg:      .res 1                 ; the dialog (0-2), its buttons, the focused
dg_n:    .res 1
dg_sel:  .res 1
mn:      .res 1                 ; the menu open (0-3), its entry
mn_sel:  .res 1
joy_mode: .res 1                ; the joystick: 0 as keys, 1 as the pointer
spd:     .res 1                 ; the bars' speed
want_quit: .res 1
dg_f:    .res 1                 ; the focus before the dialog
tmp:     .res 1
tmp2:    .res 1
tmp3:    .res 1
tmp4:    .res 1
tmp5:    .res 1
tmp6:    .res 1
tmp7:    .res 1
tmp8:    .res 1
tmp9:    .res 1
tmpy:    .res 1
pc_t:    .res 1                 ; (ports.inc)
pc_w:    .res 1
