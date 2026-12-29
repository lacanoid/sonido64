; ===========================================================================
; uilab.s - UILAB, a laboratory for GUI ideas, and a demo
;
;   UILAB             four tabs of controls; Q quits
;
; The window as our programs' (docs/GUI.md): the title bar with the close
; box, a tab bar under it, the tab's content, a status line at the bottom
; that says what was done. In the ROM font (or chars14_mac: SKIN), text
; reversed (the paper the colour RAM's), light or dark (theme.inc).
;
;   1 CONTROLS  check boxes, radio buttons, a slider, buttons, select
;               controls, colour fields (common/swatch.inc: BORDER,
;               POINTER, STATUS, UILAB's own, changed live)
;   2 BARS      a progress bar, level meters, a list with a scroll bar;
;               toggle buttons (uilab_x.inc: TURBO, MOVE, WRAP, GRID)
;   3 DIALOGS   buttons that open dialogs: an alert, a question, about,
;               options (common/options.inc); three frames (frame.inc)
;   4 MENUS     a menu bar with pull-down menus
;   5 FX        transitions (common/fx.inc): an effect, its duration,
;               ACCEL (7 none; more: speeding up, less: slowing down),
;               OPEN, CLOSE; BITMAP: what shows above the screen when it
;               is dragged down (the title bar, or D: cmds/uidrag.inc);
;               SPLITS (S, from any tab): a band in another font or
;               mode (cmds/uisplit.inc; its button drawn there: the items
;               are 32 at most)
;
; Keys: 1-5 or F1/F3/F5/F7 the tabs; CRSR up/down the focus (on BARS:
; the list; CRSR left/right there the toggles' focus ring, RETURN flips,
; T M W G theirs), CRSR left/right the slider (in a menu: the next menu);
; RETURN or SPACE does it; SHIFT+RETURN the focused item's pop-up menu;
; RUN/STOP or <- closes a dialog or a menu; Q, C= + Q or RUN/STOP quits.
; The mouse (1351, port 1): click anything; press on a menu's title and
; drag; the right button pops up a menu (common/popup.inc). SKIN (a
; select control) switches the skin while it runs: the ROM font's or
; chars14_mac's (the table below, docs/GUI.md Skins).
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
        .scope k14              ; chars14_mac's glyphs (the second skin)
GLYPHS_FONT = 0
        .include "glyphs.inc"
        .endscope
        .delmacro glyph
GLYPHS_FONT = 1                 ; the ROM's upper case and graphics set
        .include "glyphs.inc"

.define UILAB_VERSION "0.30"

SCREEN  = $0400
COLRAM  = $D800
VIC_MEMSETUP = $D018           ; the screen and character set's places
VIC_BORDER = $D020
VIC_BG0    = $D021
SID_VOL    = $D418
CIA1_PRA = $DC00                ; (ports.inc)
SPR_DATA = $3780                ; the pointer's sprite (ports.inc), below
                                ;  FONT_RAM
CH_BLOCK = $A0                  ; a reversed space: the cell all paper
FONT_RAM = $3800                ; chars14_mac copied here (the second skin)

KEY_STOP  = $03
KEY_RET   = $0D
KEY_SRET  = $8D                 ; SHIFT+RETURN: the pop-up menu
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

; The skin (docs/GUI.md, Skins): what UILAB draws with, chosen at run
; time (SKIN, a select control): a table copied to skin from skin_rom or
; skin_c14; the drawing reads its glyphs and colours there (lda skin+N for
; lda #CONST). Text needs nothing: chars14_mac's text codes are the ROM
; font's reversed ones. The first three bytes are popup.inc's (PU_SKIN).
SK_BLANK     = 0                ; a blank paper cell      } popup.inc
SK_COL_BTN   = 1                ; a menu's items           }
SK_COL_SEL   = 2                ;  the one lit             }
SK_VIC       = 3                ; $D018's character set bits (1-3)
SK_COL_TITLE = 4                ; the title bar's colour
SK_COL_CLOSE = 5                ;  the close box's
SK_STRIPES   = 6                ; glyphs: the title bar, the close box
SK_CLOSE     = 7
SK_MARKS     = 8                ; check box, radio button; on: the same
SK_TRACK     = 12               ; a scroll bar's or slider's track, thumb
SK_THUMB     = 13
SK_UP        = 14               ; the scroll bar's arrows
SK_DOWN      = 15
SK_FB        = 16               ; the feedback corner's @ (feedback.inc)
SK_HEART     = 17               ; the like buttons' first two (lab.inc)
SK_NOPE      = 18
SK_GREY      = 19               ; the colour chooser's ground, a swatch's
SK_EDGE_L    = 20               ;  lines (swatch.inc's SW_SKIN)
SK_EDGE_R    = 21
SK_N         = 22               ; (a dialog's frame: frst, frame.inc)
PU_SKIN = skin                  ; (popup.inc reads its three)
PU_MODE_VAR = pu_mode           ; the click rule, chosen by MENUS

TG_N    = 4                     ; BARS' toggle buttons (uilab_x.inc)
TG_ROW  = 22
TG_MOVE = 1                     ;  tg_val's (0: TURBO, tb_on)
TG_WRAP = 2
TG_GRID = 3

ROW_TABS   = 1
ROW_STATUS = 24
ROW_TOP    = 2                  ; the content: rows 2-23
ROW_BOT    = 23

; items: 8 bytes each (Y = item * 8; up to 32 items); a tab's are
; tab_first-tab_end
I_ROW  = 0
I_COL  = 1
I_TYPE = 2                      ; its type; a radio's group in the high nybble
I_VAL  = 3                      ; the value at the start
I_ACT  = 4                      ; button: what it does; menu: which
I_W    = 5                      ; its width on the screen (the mouse)
I_LBL  = 6                      ; its label (2)
T_CHECK  = 0
T_RADIO  = 1
T_BUTTON = 2
T_SLIDER = 3
T_MENU   = 4
T_SELECT = 5                    ; I_ACT: which (sel_lo); its value: the choice
T_COLOUR = 6                    ; I_ACT: which (col_apply); its value: the colour
SL_W = 16                       ; a slider's track
SEL_W = 9                       ; a select control's button (its menu's W)

APP_DETECT = 1                  ; a REU without xdos64 too (app.inc)

        .segment "ZEROPAGE"
det_p:  .res 2                  ; (detect.inc)
sp:     .res 2                  ; the output's place on the screen
cp:     .res 2                  ;  and in colour RAM
sptr:   .res 2                  ; a string
        .segment "ZPFREE": zeropage ; ($FB: uilab.cfg)
RS_ZP:  .res 2                  ; (raster.inc: D, SPLITS)

        .segment "LOADADDR"
        .word $0801

        .include "uilab.r64.inc"      ; (its resource lines: an app, UILAB.R64)
        .segment "EXEHDR"
        prog_info "+PNCEIDGK #TEI"

        .segment "CODE"

start:  jsr sys_init            ; what quit gives back (app.inc)
        lda #<(font_c14 + $700) ; chars14_mac: 8 pages to FONT_RAM, from
        sta sptr                ;  the last down (it is loaded up to
        lda #>(font_c14 + $700) ;  there, under the pointer's sprite,
        sta sptr+1              ;  uilab.cfg), once
        lda #<(FONT_RAM + $700)
        sta sp
        lda #>(FONT_RAM + $700)
        sta sp+1
        ldx #8
        ldy #0
:       dey
        lda (sptr),y
        sta (sp),y
        tya
        bne :-
        dec sptr+1
        dec sp+1
        dex
        bne :-
        ldx #0                  ; the gui64 skin (chars14_mac)
        jsr skin_set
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
        sta still
        sta act_btn
        sta p1_last
        sta pu_hook+1           ; (popup.inc: no hook)
        sta pu_mode             ; HYBRID (popup.inc)
        ldx #3
:       lda #4
        sta level,x
        dex
        bpl :-
        jsr mouse_init
        lda #0                  ; a REU: the slides' pages in it (fx.inc)
        sta fx_ru
        lda app_caps
        and #CM_REU
        beq @nreu
        ldx det_rlast           ; its last bank: xdos64's when it tested
        lda app_xd              ;  (app.inc), else our own test's
        beq :+
        lda CAP_KNOWN
        and #CK_MACH
        beq :+
        ldx CAP_REU
:       txa
        jsr fx_reu
@nreu:  jsr lab_init            ; TURBO, REU (cmds/uilab_x.inc)
        jsr draw_all
        lda #<txt_hello
        ldx #>txt_hello
        jsr status

; the main loop: a jiffy, then the mouse, then a key
main:   lda want_quit       ; (FILE, QUIT)
        bne quit
        jsr tick
.ifdef FEEDBACK
        php
        jsr lab_hover           ; the like buttons' tooltips
        plp
.endif
        bcc @key
        jsr click
        bcs quit
@key:   jsr GETIN
.ifdef FEEDBACK
        jsr fb_key              ; C= + B, a click on the @: feedback
.endif
        beq main
        jsr key
        bcc main
quit:   jsr tb_quit             ; the speed as it was found
        jmp sys_quit            ; the machine as it was (app.inc)

; ---------------------------------------------------------------------------
; Quitting: the machine as it was (common/app.inc)

        .pushseg                ; the tiny preferences (sys_back's colours,
        .segment "HICODE"       ;  the pointer's: common/prefs.inc), past
        .include "prefs.inc"    ;  the font
        .popseg
APP_QUITFX = $7000              ; the TV off on quitting: 6 pages lent (past HICODE)
        .include "app.inc"

; ---------------------------------------------------------------------------
; tick: wait for the next jiffy; the pointer follows the mouse; the BARS
; tab moves. Carry set: a click (a button pressed: mc_btn, MB_LEFT or
; MB_RIGHT), at mc_row, mc_col. Keys typed while port 1 is pressed are
; thrown away (they are the mouse's buttons, read as keys).
tick:   lda TIME+2
:       cmp TIME+2
        beq :-
        lda tab
        cmp #1
        bne :+
        lda still               ; (not under a menu)
        bne :+
        lda tg_val+TG_MOVE      ; (MOVE off: still; uilab_x.inc)
        beq :+
        jsr bars_move
:       jsr read_ports
        lda in_p1               ; port 1 pressed, now or last frame? The
        tax                     ;  KERNAL's key scan reads its lines as
        ora p1_last             ;  keys (a 1351's buttons: F1, SPACE, 1
        stx p1_last             ;  ...): none of them kept
        beq :+
        lda #0
        sta NDX
:       lda joy_mode            ; the joystick (port 2): as keys, or as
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
        jsr decel               ; DECEL: small moves finer
        jsr move_axis
        lda mdy
        ldx #2
        jsr decel
        jsr move_axis
        jsr pointer_pos
@still: lda in_p1
        and #MB_LEFT|MB_RIGHT
        tax
        eor mb_prev
        stx mb_prev
        and mb_prev             ; pressed now, not before
        beq @no
        ldx mouse_on
        beq @no
        and #MB_LEFT            ; (both: the left)
        bne :+
        lda #MB_RIGHT
:       sta mc_btn
        jsr mouse_cell
        sec
        rts
@no:    clc
        rts

; pu_tick: a frame while a menu is open (popup.inc): the bars still
pu_tick:
        lda #1
        sta still
        jsr tick
        lda #0
        sta still
        rts

; ---------------------------------------------------------------------------
; key: A, a key from the main loop; carry set: quit
key:    jsr lab_key             ; T, R, C= + 1-4 (uilab_x.inc)
        bcc :+
        clc
        rts
:       cmp #'J'                ; the joystick: keys or pointer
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
        cmp #'D'                ; the screen dragged down (uidrag.inc)
        bne :+
        jmp drag_key
:       cmp #'W'                ; WIDGETS (uiwidg.inc)
        bne :+
        jmp wg_go
:       cmp #'S'                ; SPLITS (uisplit.inc)
        bne :+
        jsr spl_demo
        clc
        rts
:       ldx #NTABS-1            ; 1-5, F1-F7: the tabs
:       cmp tab_keys,x
        beq @tab
        cmp tab_fkeys,x
        beq @tab
        dex
        bpl :-
        cmp #KEY_SRET
        bne :+
        jmp ctx_key
:       ldx tab
        cpx #1
        beq @bars
        cmp #KEY_DOWN
        bne :+
        ldx focus               ; on a menu's title: opens it (as on a
        jsr type_of             ;  menu bar; the user, 0.17)
        cmp #T_MENU
        bne @next
        jmp @do
:       cmp #KEY_UP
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
@bars:  jsr bars_key            ; BARS: the toggles, the list (uilab_x.inc)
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

tab_keys:  .byte "12345"
tab_fkeys: .byte KEY_F1, KEY_F3, KEY_F5, KEY_F7, '5'

; ---------------------------------------------------------------------------
; click: at mc_row, mc_col; carry set: quit. The left button acts (a
; menu's title or a select control: held, to drag), the right one pops
; up a menu
click:  lda mc_btn
        cmp #MB_RIGHT
        bne :+
        lda #MB_RIGHT
        sta act_btn
        jsr ctx
        lda #0
        sta act_btn
        clc
        rts
:       lda mc_row
        bne @tabs
        lda mc_col              ; the close box
        beq :+
        jsr lab_click           ; TURBO, REU, the like buttons
        bcs @no
        jmp drag                ; the title bar: dragged down (uidrag.inc)
:       sec
        rts
@tabs:  cmp #ROW_TABS
        bne @items
        ldx #NTABS-1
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
:       jsr item_at             ; an item of the tab, under the pointer
        bcc :+
        jmp wg_click            ; (none: WIDGETS', SPLITS' button?)
:       lda tmp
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
@act:   lda #MB_LEFT            ; (held: a menu can be dragged)
        sta act_btn
        ldx tmp
        jsr activate
        lda #0
        sta act_btn
        clc
        rts

; item_at: the tab's item under the pointer (mc_row, mc_col): carry
; clear, tmp = the item, tmp2 = the column in it; carry set: none
item_at:
        ldx tab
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
        sta tmp2
        clc
        rts
@n:     inc tmp
        bne @i
@no:    sec
        rts

; item_y: Y = A * 8 (keeps X)
item_y: asl a
        asl a
        asl a
        tay
        rts

; type_of: A = item X's type (keeps X; Y = X * 8)
type_of:
        txa
        jsr item_y
        lda items+I_TYPE,y
        and #$0F                ; (a radio's group above)
        rts

; ---------------------------------------------------------------------------
; activate: item X: a check box flips, a radio button is chosen, a button
; does its act, a menu or a select control opens (act_btn: the mouse
; button held, 0 for a key)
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
        lda items+I_TYPE,y      ; (its group too)
        sta tmp2
        ldx #NITEMS-1           ; the group's others off
:       jsr type_of
        cmp #T_RADIO
        bne :+
        lda items+I_TYPE,y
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
        cmp #4
        bcc @dg
        cmp #6
        bcs @op
        jmp fx_play             ; 4, 5: a transition, open or close
@op:    jmp opt_demo            ; 6: the options dialog
@dg:    jmp dialog              ; 1-3: a dialog
:       lda #<txt_pressed
        ldx #>txt_pressed
        jmp status_lbl
@menu:  cmp #T_MENU
        bne @sel
        jmp menu
@sel:   cmp #T_COLOUR
        bne :+
        jmp col_act             ; a colour field: its chooser (uilab_x.inc)
:       cmp #T_SELECT
        bne @r
        stx sl_i                ; a select control: its choices popped up
        lda items+I_ROW,y       ;  over its button, the current one lit
        sta pu_r
        lda items+I_COL,y
        clc
        adc items+I_W,y
        sec
        sbc #SEL_W
        sta pu_c
        lda act_btn
        sta pu_btn
        lda items+I_ACT,y
        tax
        lda sel_lo,x
        sta tmp6
        lda sel_hi,x
        sta tmp7
        ldx sl_i
        ldy val,x
        lda tmp6
        ldx tmp7
        jsr popup_select
        bcs @r
        ldx sl_i                ; chosen: "WAVE: SAW"
        sta val,x
        pha
        cpx #MODE_ITEM          ; MENUS: the click rule
        bne :+
        sta pu_mode
:       cpx #FRAME_ITEM         ; FRAME: the dialogs' frame
        beq @fr
        cpx #SKIN_ITEM          ; SKIN: UILAB drawn again in it
        bne :+
        tax
        jsr skin_set
@fr:    jsr draw_all
        lda sl_i
        jsr set_focus
        ldx sl_i
:       jsr draw_item
        txa
        jsr item_y
        lda items+I_LBL,y
        ldx items+I_LBL+1,y
        jsr status
        pla
        jmp colon_item
@r:     rts

; fx_play: A = 4 OPEN, 5 CLOSE (item Y): the transition chosen by EFFECT,
; from the button (a key) or the cell clicked; the screen cleared held a
; moment ("loading"), then the tab again; frames and jiffies counted
fx_play:
        sec
        sbc #4
        sta fx_dir
        lda val+DUR_ITEM        ; the frames: 10 + 2 * v (PAL's)
        asl a
        adc #10
        sta fx_dur
        lda val+ACC_ITEM        ; ACCEL: 7 none; 8-15 in, 6-0 out, the
        ldx #0                  ;  strength 32 * n - 1
        sec
        sbc #7
        beq @e
        ldx #1
        bcs :+
        eor #$FF
        adc #1
        inx
:       asl a
        asl a
        asl a
        asl a
        asl a
        sec
        sbc #1
        sta fx_es
@e:     stx fx_ease
        ldx fx_dir
        lda fx_end,x            ; open: to paper; close: to black
        sta fx_paper
        ora #FX_BORD            ; the border first, in the next screen's
        sta fx_bord             ;  colour (0.18)
        txa                     ; ZOOM opening, as Bench's grow: to BASIC's
        ora val+FX_ITEM         ;  colours, its edge the border's to be
        bne :+                  ;  (0.29)
        lda qu_vic+5
        sta fx_paper
        lda qu_vic+4
        and #$0F
        ora #FX_BEND
        sta fx_bord
:       lda mc_row              ; the cell clicked
        sta fx_row
        lda mc_col
        sta fx_col
        lda act_btn
        bne :+
        lda items+I_ROW,y       ; by a key: the button
        sta fx_row
        lda items+I_COL,y
        clc
        adc #2
        sta fx_col
:       lda focus
        pha
        ldx val+FX_ITEM
        lda fx_lo,x
        sta fx_jmp+1
        lda fx_hi,x
        sta fx_jmp+2
        lda TIME+2
        sta fx_t0
fx_jmp: jsr fx_zoom             ; (the effect chosen)
        lda TIME+2
        sec
        sbc fx_t0
        sta fx_t0               ; (the jiffies)
        ldx #25                 ; half a second "loading"
:       jsr fx_wait
        dex
        bne :-
        lda #COL_FRAME          ; UILAB's own border again (fx_bord set
        sta VIC_BORDER          ;  the next screen's)
        jsr draw_all
        pla
        jsr set_focus
        ldx val+FX_ITEM         ; "ZOOM: OPEN 20 FRAMES 24 JIFFIES"
        lda sl_lo_fx
        sta pu_m
        lda sl_hi_fx
        sta pu_m+1
        txa
        jsr pu_item
        jsr status
        ldx fx_dir
        lda #<txt_fxs
        cpx #0
        beq :+
        lda #<(txt_fxs + 8)
:       ldx #>txt_fxs
        jsr puts
        lda fx_n
        jsr num2
        lda #<txt_frm
        ldx #>txt_frm
        jsr puts
        lda fx_t0
        jsr num2
        lda #<txt_jif
        ldx #>txt_jif
        jmp puts

fx_end: .byte COL_PAPER, FX_DARK

; fx_info: FX's line: the slides by the REU (where) or by the CPU
fx_info:
        ldx #21                 ; (row 21: 18 is the drag's text)
        ldy #1
        jsr at
        lda #COL_PAPER
        sta pcol
        lda fx_ru
        beq @cpu
        lda #<txt_rdma
        ldx #>txt_rdma
        jsr puts
        lda fx_rb               ; BBPP00, as Supermon
        jsr hex2
        lda fx_rp
        jsr hex2
        lda #0
        jmp hex2
@cpu:   lda reu_have            ; switched off (REU)
        beq :+
        lda #<txt_roff
        ldx #>txt_roff
        jmp puts
:       lda app_caps
        and #CM_REU
        beq :+
        lda #<txt_rful
        ldx #>txt_rful
        jmp puts
:       lda #<txt_rcpu
        ldx #>txt_rcpu
        jmp puts

; hex2: A as two hex digits
hex2:   pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr @d
        pla
        and #$0F
@d:     cmp #10
        bcc :+
        adc #6                  ; (carry set: + 7)
:       adc #'0'
        jsr conv
        jmp putc
sl_lo_fx = sel_lo + 4
sl_hi_fx = sel_hi + 4

; colon_item: ": " and item A of the last pop-up menu, at sp+Y
colon_item:
        pha
        lda #':'
        jsr conv
        jsr putc
        lda #CH_BLOCK
        jsr putc
        pla
        sty tmp5
        jsr pu_item
        ldy tmp5
        jmp puts

; slider_set: item X's value shown; VOLUME's sets the SID's
slider_set:
        jsr draw_item
        cpx #VOL_ITEM
        bne :+
        lda val,x
        sta SID_VOL
:       rts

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
        cpx #$FF
        beq :+
        jmp draw_item
:       rts

; skin_set: X = the skin (0 gui64: chars14_mac's, 1 the ROM's): its table, its
; font (chars14_mac copied to FONT_RAM). The program then draws again.
skin_set:
        lda skin_lo,x
        sta sptr
        lda skin_hi,x
        sta sptr+1
        ldy #SK_N-1
:       lda (sptr),y
        sta skin,y
        dey
        bpl :-
        lda VIC_MEMSETUP
        and #$F1
        ora skin+SK_VIC
        sta VIC_MEMSETUP
        rts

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
        jsr frame_set           ; (the dialogs' frame, in the skin)
        ldx #0                  ; the title bar
        ldy #0
        jsr at
        lda skin+SK_COL_TITLE
        sta pcol
        ldx #40
        lda skin+SK_STRIPES
        jsr fill
        ldx #0
        ldy #0
        jsr at
        lda skin+SK_CLOSE
        jsr putc
        lda skin+SK_COL_CLOSE   ; the close box's own colour
        sta COLRAM
        lda #CH_BLOCK
        jsr putc
        lda #<txt_title
        ldx #>txt_title
        jsr puts
        lda #CH_BLOCK
        jsr putc
.ifdef FEEDBACK
        jsr fb_icon             ; the @ in the title bar's corner
.endif
        jsr lab_bar             ; TURBO, REU, the like buttons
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
        cpx #NTABS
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
:       lda tab
        cmp #4
        bne @txt
        jsr fx_info
        jsr spl_button          ; (uisplit.inc)
@txt:   jsr wg_button           ; (CONTROLS: WIDGETS...)
        jsr dg_samples          ; (DIALOGS: the frames side by side)
        ldx tab                 ; and the tab's own text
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
        and #$0F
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
        sta tmp3
        lda items+I_TYPE,x
        and #$0F
        ora tmp3
        tax
        lda skin+SK_MARKS,x
        jsr putc
        lda #CH_BLOCK
        jsr putc
        jsr @lbl
        ldx tmp8
        rts
@sl:    cmp #T_SELECT
        bne :+
        jmp @select
:       cmp #T_COLOUR           ; LABEL |##| NAME (swatch.inc)
        bne :+
        jsr @lbl
        lda #CH_BLOCK
        jsr putc
        ldx tmp8
        jmp col_draw            ; (uilab_x.inc)
:       cmp #T_MENU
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
:       lda skin+SK_TRACK
        cpx tmp3
        bne :+
        lda skin+SK_THUMB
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
        cpx #DUR_ITEM
        beq @ms
        cpx #ACC_ITEM
        beq @acc
        jsr num2
        ldx tmp8
        rts
@ms:    asl a                   ; DURATION: 200 + 40 * v ms
        asl a
        adc #20
        jsr num2
        lda #<txt_ms
        ldx #>txt_ms
        jsr puts
        ldx tmp8
        rts
@acc:   sec                     ; ACCEL: "IN  n", "OUT n", "NONE "
        sbc #7
        beq @none
        ldx #>txt_in
        pha
        lda #<txt_in
        bcs :+
        pla
        eor #$FF
        adc #1
        pha
        lda #<txt_out
:       jsr puts
        pla
        ora #$B0
        jsr putc
        ldx tmp8
        rts
@none:  lda #<txt_none
        ldx #>txt_none
        jsr puts
        ldx tmp8
        rts
@lbl:   ldx tmp9
        lda items+I_LBL,x
        pha
        lda items+I_LBL+1,x
        tax
        pla
        jmp puts

@select:                        ; LABEL [ VALUE  ]
        jsr @lbl
        lda #CH_BLOCK
        jsr putc
        lda #COL_BTN
        ldx tmp8
        cpx focus
        bne :+
        lda #COL_SEL
:       sta pcol
        lda #CH_BLOCK
        jsr putc
        ldx tmp9                ; the choice's string (popup.inc)
        lda items+I_ACT,x
        tax
        lda sel_lo,x
        sta pu_m
        lda sel_hi,x
        sta pu_m+1
        ldx tmp8
        lda val,x
        sty tmp3
        jsr pu_item
        ldy tmp3
        jsr puts
:       tya                     ; blanks to the end
        ldx tmp9
        cmp items+I_W,x
        bcs :+
        lda #CH_BLOCK
        jsr putc
        jmp :-
:       ldx tmp8
        rts


; status: the string at A/X on the status line (the rest cleared)
status: pha
        txa
        pha
        ldx #ROW_STATUS
        ldy #0
        jsr at
        lda st_col              ; (STATUS: COL_EDIT at the start)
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
LN_W    = 9                     ; a line's width (" LINE 12 ")

bars_draw:
        jsr prog_draw
        jsr levels_draw
        jsr tg_draw             ; the toggle buttons (uilab_x.inc)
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
        bcs :+
        jsr tg_grid             ; empty (GRID: every other row darker)
        jmp :++
:       lda #COL_EDIT           ; the top three: the loud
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
        lda skin+SK_UP
        bne @p
:       cmp #LST_H-1
        bne :+
        lda skin+SK_DOWN
        bne @p
:       ldx top
        sec
        sbc #1
        cmp thumb,x
        bne @tr
        lda skin+SK_THUMB
        jmp @p
@tr:    lda skin+SK_TRACK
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
        bcc :+
        jmp tg_wdn              ; (WRAP: round; uilab_x.inc)
:       inc top
        jmp list_draw

list_up:
        lda top
        bne :+
        jmp tg_wup
:       dec top
        jmp list_draw

; bars_click: a toggle button; the scroll bar's arrows a line, its track
; a page
bars_click:
        jsr tg_at               ; (uilab_x.inc)
        bcs :+
        jmp tg_flip
:       lda mc_col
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
        lda mc_btn              ; (the right button: nothing)
        cmp #MB_LEFT
        bne @loop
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
        lda #DG_TOP             ; the frame, its title (frame.inc)
        sta fr_r
        lda #DG_L
        sta fr_c
        lda #DG_W
        sta fr_w
        lda #DG_BOT-DG_TOP+1
        sta fr_h
        ldx dg
        lda dg_name_lo,x
        pha
        lda dg_name_hi,x
        tax
        pla
        jsr frame
        ldx dg                  ; its lines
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

; dg_samples: on DIALOGS, the three frames side by side (FRAME chooses
; the dialogs')
dg_samples:
        lda tab
        cmp #2
        bne @r
        ldx #2
@s:     stx tmp5
        txa
        jsr frame_x
        ldx tmp5
        lda smp_col,x
        sta fr_c
        lda #SMP_ROW
        sta fr_r
        lda #SMP_W
        sta fr_w
        lda #SMP_H
        sta fr_h
        lda smp_lo,x
        pha
        lda smp_hi,x
        tax
        pla
        jsr frame
        ldx tmp5
        dex
        bpl @s
@r:     ; (frame_set: the one chosen again)

; frame_set: the dialogs' frame style (frst, FR_STYLE): FRAME's in the
; skin's; frame_x: A's (0-2) in the skin's
frame_set:
        lda val+FRAME_ITEM
frame_x:
        sta tmp
        lda val+SKIN_ITEM       ; (skin * 3 + frame) * 11
        asl a
        adc val+SKIN_ITEM
        adc tmp
        tax
        ldy frst_at,x
        ldx #0
:       lda frst_tab,y
        sta frst,x
        iny
        inx
        cpx #11
        bcc :-
        rts

SMP_ROW = 15                    ; the samples: rows 15-19 (the shadow 20)
SMP_W   = 12
SMP_H   = 5
smp_col: .byte 1, 14, 27
smp_lo:  .byte <(sl_frame+2), <(sl_frame+9), <(sl_frame+16)
smp_hi:  .byte >(sl_frame+2), >(sl_frame+9), >(sl_frame+16)
frst_at: .repeat 6, i
        .byte i * 11
        .endrepeat
; the frames (frame.inc's FR_STYLE): TL T TR, L R, BL B BR, the title's
; colour, what is added to its codes, the shadow. gui64: SQUARE, SHADOW,
; ROUND; then the ROM's
frst_tab:
        .byte k14::CH_DLG_TL, k14::CH_DLG_T, k14::CH_DLG_TR
        .byte k14::CH_DLG_L, k14::CH_DLG_R
        .byte k14::CH_DLG_BL, k14::CH_DLG_B, k14::CH_DLG_BR, COL_PAPER, $C0, 0
        .byte k14::CH_DLG_TL, k14::CH_DLG_T, k14::CH_DLG_TR
        .byte k14::CH_DLG_L, k14::CH_DLG_R
        .byte k14::CH_DLG_BL, k14::CH_DLG_B, k14::CH_DLG_BR, COL_PAPER, $C0, 1
        .byte k14::CH_ROUND_TL, k14::CH_DLG_T, k14::CH_ROUND_TR
        .byte k14::CH_DLG_L, k14::CH_DLG_R
        .byte k14::CH_ROUND_BL, k14::CH_DLG_B, k14::CH_ROUND_BR, COL_PAPER, $C0, 0
        .byte CH_DLG_TL, CH_DLG_T, CH_DLG_TR, CH_DLG_L, CH_DLG_R
        .byte CH_DLG_BL, CH_DLG_B, CH_DLG_BR, COL_TITLE_ROM, 0, 0
        .byte CH_DLG_TL, CH_DLG_T, CH_DLG_TR, CH_DLG_L, CH_DLG_R
        .byte CH_DLG_BL, CH_DLG_B, CH_DLG_BR, COL_TITLE_ROM, 0, 1
        .byte CH_ROUND_TL, CH_HLINE, CH_ROUND_TR, CH_VLINE, CH_VLINE
        .byte CH_ROUND_BL, CH_HLINE, CH_ROUND_BR, COL_PAPER, 0, 0

; opt_demo: OPTIONS..., the options dialog (common/options.inc)
opt_demo:
        lda focus
        sta dg_f
        lda #<op_demo
        ldx #>op_demo
        jsr options
        php
        pha
        jsr draw_all            ; the dialog gone: the tab again
        lda dg_f
        jsr set_focus
        pla
        sta dg_n                ; (how many changed)
        plp
        bcs @can
        lda #<txt_opok          ; "OPTIONS: OK, 2 CHANGED"
        ldx #>txt_opok
        jsr status
        lda dg_n
        jsr num2
        lda #<txt_chg
        ldx #>txt_chg
        jmp puts
@can:   lda #<txt_opcan
        ldx #>txt_opcan
        jmp status

; op_tick: a frame for options.inc: carry set, a click of the left button
op_tick:
        jsr tick
        bcc :+
        lda mc_btn
        cmp #MB_LEFT
        beq :+
        clc
:       rts

; ---------------------------------------------------------------------------
; MENUS: a pull-down under the focused title (common/popup.inc); CRSR
; up/down an entry, left/right the next menu, RETURN chooses, RUN/STOP or
; <- closes. The mouse: press on a title, drag down the entries, let go
; on one (elsewhere: nothing); along the bar while held, the other menus;
; a click opens it to click in.

MN_ROW = 4                      ; the first entry's row
MN_W   = 14

menu:   lda items+I_ACT,y       ; which menu
        sta mn
        lda act_btn
        sta pu_btn
@open:  lda mn                  ; its title lit
        clc
        adc tab_first+3
        jsr set_focus
        ldx focus
        jsr type_of
        lda items+I_COL,y
        sta pu_c
        lda #MN_ROW
        sta pu_r
        lda #<mn_hook
        sta pu_hook
        lda #>mn_hook
        sta pu_hook+1
        ldx mn
        lda mn_lo,x
        pha
        lda mn_hi,x
        tax
        pla
        ldy pu_btn              ; by a key: the first entry lit
        beq :+
        ldy #$FF
:       jsr popup
        bcc @do
        ldx pu_why
        cpx #PU_KEY
        bne @nk
        ldx #1                  ; CRSR right, left: the next menu
        cmp #KEY_RIGHT
        beq @sw
        ldx #3                  ; (the one before: three on)
        cmp #KEY_LEFT
        bne @close
@sw:    txa
        clc
        adc mn
        and #3
        sta mn
        lda #0
        sta pu_btn
        beq @open
@nk:    cpx #PU_CANCEL
        beq @close
        jsr mn_title            ; dragged onto another title, or a click
        bcs @close              ;  on one
        cmp mn
        beq @close              ; (a click on its own title closes it)
        sta mn
        lda in_p1               ; (the button still held: dragging)
        and #MB_LEFT|MB_RIGHT
        sta pu_btn
        jmp @open
@close: lda #<txt_closed
        ldx #>txt_closed
        jmp status
@do:    sta mn_sel              ; chosen: "FILE: OPEN..."
        lda mn                  ; (FILE, QUIT: quits)
        bne :+
        lda mn_sel
        cmp #3
        bne :+
        sta want_quit
:       ldx focus
        jsr type_of
        lda items+I_LBL,y
        ldx items+I_LBL+1,y
        jsr status
        lda mn_sel
        jmp colon_item

; mn_title: carry clear, A = the menu whose title is under the pointer
mn_title:
        lda mc_row
        cmp #3
        bne @no
        lda tab_first+3
        sta tmp
@t:     lda tmp
        cmp tab_end+3
        bcs @no
        jsr item_y
        lda mc_col
        sec
        sbc items+I_COL,y
        bcc :+
        cmp items+I_W,y
        bcs :+
        lda items+I_ACT,y
        clc
        rts
:       inc tmp
        bne @t
@no:    sec
        rts

; mn_hook: while dragging (pu_hook): onto another title, that menu
mn_hook:
        jsr mn_title
        bcs :+
        cmp mn
        beq :+
        sec
        rts
:       clc
        rts

; ---------------------------------------------------------------------------
; Pop-up menus (the right button, SHIFT+RETURN): an item's (USE, DEFAULT,
; INFO), a list line's on BARS (OPEN, DELETE, INFO), elsewhere the
; window's (ABOUT, HELP, QUIT)

; ctx_key: SHIFT+RETURN: the focused item's, beside it
ctx_key:
        ldx focus
        bmi @list
        jsr type_of
        lda items+I_ROW,y
        sta mc_row
        lda items+I_COL,y
        clc
        adc items+I_W,y
        sbc #0                  ; (its last cell: carry clear, - 1)
        sta mc_col
        jsr ctx
        clc
        rts
@list:  lda #LST_ROW            ; BARS: the first line shown
        sta mc_row
        lda #LST_COL+LN_W-1
        sta mc_col
        jsr ctx
        clc
        rts

; ctx: at mc_row, mc_col (act_btn: the right button held, or 0)
        .pushseg                ; (HICODE: MAIN is full)
        .segment "HICODE"
ctx:    lda tab
        cmp #1
        bne @it
        lda mc_col              ; BARS: a line of the list
        sec
        sbc #LST_COL
        bcc @bgj
        cmp #LN_W
        bcs @bgj
        lda mc_row
        sec
        sbc #LST_ROW
        bcc @bgj
        cmp #LST_H
        bcs @bgj
        adc top                 ; (carry clear)
        sta ctx_ln
        lda #<cm_line
        ldx #>cm_line
        jsr ctx_pop
        bcs @rr
        pha                     ; "LINE 12: OPEN"
        lda #<txt_ln
        ldx #>txt_ln
        jsr status
        lda ctx_ln
        clc
        adc #1
        jsr num2
        pla
        jmp colon_item
@bgj:   jmp @bg
@it:    jsr item_at
        bcs @bgj
        lda tmp
        sta ctx_i
        jsr set_focus
        lda #<cm_item
        ldx #>cm_item
        jsr ctx_pop
        bcc :+
@rr:    rts
:
        tax
        beq @use
        dex
        beq @def
        ldx ctx_i               ; INFO: what it is
        jsr type_of
        tax
        lda tn_lo,x
        pha
        lda tn_hi,x
        tax
        pla
        jmp status_lbl
@use:   lda #0                  ; (as by a key)
        sta act_btn
        ldx ctx_i
        jmp activate
@def:   ldx ctx_i               ; DEFAULT: its value at the start
        jsr type_of
        cmp #T_BUTTON
        beq @none
        cmp #T_MENU
        beq @none
        cmp #T_RADIO
        bne @one
        lda items+I_TYPE,y      ; a radio button: its group's
        sta tmp2
        ldx #NITEMS-1
:       jsr type_of
        cmp #T_RADIO
        bne :+
        lda items+I_TYPE,y
        cmp tmp2
        bne :+
        lda items+I_VAL,y
        sta val,x
        jsr draw_item
:       dex
        bpl :--
        ldx ctx_i
        bpl @dmsg
@one:   pha
        lda items+I_VAL,y
        sta val,x
        pla
        cmp #T_SLIDER
        bne :+
        jsr slider_set          ; (the volume too)
        jmp @dmsg
:       cmp #T_COLOUR
        bne :+
        jsr col_set             ; (the colour used too)
:       jsr draw_item
@dmsg:  txa
        jsr item_y
        lda #<txt_dflt
        ldx #>txt_dflt
        jmp status_lbl
@none:  lda #<txt_noval
        ldx #>txt_noval
        jmp status_lbl
@bg:    lda #<cm_win
        ldx #>cm_win
        jsr ctx_pop
        bcs @r
        tax
        bne :+
        lda #3                  ; ABOUT: its dialog
        jmp dialog
:       dex
        bne :+
        lda #<txt_help
        ldx #>txt_help
        jmp status
:       inc want_quit           ; QUIT
@r:     rts

; ctx_pop: the pop-up menu A/X at the pointer; carry clear: A, chosen.
; A click away with the right button: a menu there instead
ctx_pop:
        ldy act_btn
        sty pu_btn
        beq :+                  ; (by a key: the first lit)
        ldy #$FF
:       jsr popup_ptr
        bcc @r
        ldx pu_why
        cpx #PU_OUT
        bne @no
        lda in_p1
        and #MB_RIGHT
        beq @no
        sta act_btn
        pla                     ; (ctx again, there)
        pla
        jmp ctx
@no:    sec
@r:     rts
        .popseg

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
NTABS = 5
tab_col:    .byte 0, 11, 18, 27, 35
tab_lbl_lo: .byte <tl0, <tl1, <tl2, <tl3, <tl4
tab_lbl_hi: .byte >tl0, >tl1, >tl2, >tl3, >tl4
tl0:    .byte " 1 CONTROLS", 0
tl1:    .byte " 2 BARS", 0
tl2:    .byte " 3 DIALOG", 0
tl3:    .byte " 4 MENUS", 0
tl4:    .byte " 5 FX", 0
tab_first: .byte 0, 16, 16, 21, 25 ; the tabs' items: first, and past the last
tab_end:   .byte 16, 16, 21, 25, 32
tab_text_lo: .byte <tx0, <tx1, <tx2, <tx3, <tx4
tab_text_hi: .byte >tx0, >tx1, >tx2, >tx3, >tx4

.macro item tb, row, col, type, grp, v, act, label
        .local l
        .byte row, col, type | (grp << 4), v, act ; (tb: the tab, by tab_first)
  .if type = T_BUTTON || type = T_MENU
        .byte .strlen(label) + 2
  .elseif type = T_SLIDER
        .byte .strlen(label) + 1 + SL_W
  .elseif type = T_SELECT
        .byte .strlen(label) + 1 + SEL_W
  .elseif type = T_COLOUR
        .byte .strlen(label) + 1 + SW_FW
  .else
        .byte .strlen(label) + 2
  .endif
        .word l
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
VOL_ITEM = (* - items) / 8
        item 0, 17, 3, T_SLIDER, 0, 15, 0, "VOLUME"
        item 0, 20, 3, T_BUTTON, 0, 0, 0, "OK"
        item 0, 20, 9, T_BUTTON, 0, 0, 0, "CANCEL"
        item 0,  5, 25, T_SELECT, 0, 0, 0, "WAVE"
        item 0,  7, 24, T_SELECT, 0, 0, 1, "DRIVE"
SKIN_ITEM = (* - items) / 8
        item 0,  9, 25, T_SELECT, 0, 0, 2, "SKIN"
MODE_ITEM = (* - items) / 8
        item 0, 11, 24, T_SELECT, 0, 0, 3, "MENUS"
        item 0, 19, 21, T_COLOUR, 0, COL_FRAME, 0, "BORDER"
PTR_ITEM = (* - items) / 8
        item 0, 20, 20, T_COLOUR, 0, COL_POINTER, 1, "POINTER"
        item 0, 21, 21, T_COLOUR, 0, COL_EDIT, 2, "STATUS"
        item 2,  5, 3, T_BUTTON, 0, 0, 1, "ALERT..."
        item 2,  7, 3, T_BUTTON, 0, 0, 2, "QUESTION..."
        item 2,  9, 3, T_BUTTON, 0, 0, 3, "ABOUT UILAB..."
        item 2, 11, 3, T_BUTTON, 0, 0, 6, "OPTIONS..."
FRAME_ITEM = (* - items) / 8
        item 2,  5, 24, T_SELECT, 0, 0, 5, "FRAME"
        item 3,  3, 1, T_MENU,   0, 0, 0, "FILE"
        item 3,  3, 8, T_MENU,   0, 0, 1, "EDIT"
        item 3,  3, 15, T_MENU,  0, 0, 2, "VIEW"
        item 3,  3, 22, T_MENU,  0, 0, 3, "HELP"
FX_ITEM = (* - items) / 8
        item 4,  6, 3, T_SELECT, 0, 0, 4, "EFFECT"
DUR_ITEM = (* - items) / 8
        item 4,  8, 3, T_SLIDER, 0, 5, 0, "DURATION"
ACC_ITEM = (* - items) / 8      ; 7 none, less: out (slowing), more: in
        item 4,  9, 3, T_SLIDER, 0, 7, 0, "ACCEL   " ; (fx.inc's FX_EASE)
DEC_ITEM = (* - items) / 8      ; the pointer: 0 off, 1-15 small moves finer
        item 4, 10, 3, T_SLIDER, 0, 0, 0, "DECEL   " ; (uilab_x.inc)
        item 4, 11, 3, T_BUTTON, 0, 0, 4, "OPEN"
        item 4, 11, 11, T_BUTTON, 0, 0, 5, "CLOSE"
BMP_ITEM = (* - items) / 8
        item 4, 19, 3, T_SELECT, 0, 0, 6, "BITMAP" ; (uidrag.inc)
NITEMS = (* - items) / 8


; the tabs' own text: row, column, string; $FF
tx0:    .byte 3, 1, "CHECK BOXES", 0
        .byte 10, 1, "RADIO BUTTONS: THE BARS' SPEED", 0
        .byte 15, 1, "A SLIDER: THE SID'S VOLUME", 0
        .byte 3, 24, "SELECT CONTROLS", 0
        .byte 18, 24, "COLOURS", 0
        .byte 22, 1, "CRSR TO MOVE, RETURN OR CLICK TO USE", 0
        .byte 23, 1, "RIGHT BUTTON OR SHIFT+RETURN: A MENU", 0
        .byte $FF
tx2:    .byte 3, 1, "BUTTONS THAT OPEN A DIALOG", 0
        .byte 13, 1, "THE FRAMES: FRAME CHOOSES THE DIALOGS'", 0
        .byte 22, 1, "RETURN: THE BUTTON, RUN/STOP: CANCEL", 0
        .byte $FF
tx3:    .byte 9, 1, "RETURN OR A CLICK OPENS A MENU,", 0
        .byte 10, 1, "CRSR TO CHOOSE, RUN/STOP CLOSES.", 0
        .byte 12, 1, "OR PRESS ON A TITLE, DRAG TO AN ENTRY", 0
        .byte 13, 1, "AND LET GO; ALONG THE BAR: THE OTHERS", 0
        .byte $FF
        .pushseg
        .segment "HICODE"       ; (past the font: room)
tx1:    .byte 3, 1, "A PROGRESS BAR", 0
        .byte 7, 1, "LEVELS", 0
        .byte 7, 20, "A LIST: CRSR UP/DOWN", 0
        .byte 21, 1, "TOGGLES (LIT: ON): CRSR L/R AND RETURN", 0
        .byte 23, 1, "RIGHT BUTTON ON A LINE: ITS MENU", 0
        .byte $FF
tx4:    .byte 3, 1, "TRANSITIONS: AN APP OPENED, CLOSED", 0
        .byte 4, 1, "200-800 MS, 400 THE STANDARD", 0
        .byte 13, 1, "OPEN: FROM THE BUTTON (RETURN) OR", 0
        .byte 14, 1, "WHERE IT IS CLICKED: LIKE MINIBENCH", 0
        .byte 15, 1, "RUNNING THE FILE UNDER THE POINTER.", 0
        .byte 16, 1, "CLOSE: BACK INTO IT, TO BLACK.", 0
        .byte 10, 32, "(MOUSE)", 0
        .byte 18, 1, "DRAG THE TITLE BAR DOWN (OR D):", 0
        .byte 19, 19, "CLICK ON IT: FRONT", 0
        .byte 20, 1, "IN TURBO ITS SPLIT JUMPS: CYCLE-TIMED", 0
        .byte 22, 1, "THE STATUS LINE: FRAMES, JIFFIES", 0
        .byte $FF
        .popseg

dg_alert:
        .byte DG_TOP+2, DG_L+2, "SOMETHING HAPPENED THAT", 0
        .byte DG_TOP+3, DG_L+2, "YOU SHOULD KNOW ABOUT.", 0
        .byte $FF
dg_ask: .byte DG_TOP+2, DG_L+2, "THROW AWAY THE CHANGES", 0
        .byte DG_TOP+3, DG_L+2, "TO THIS EFFECT?", 0
        .byte $FF
dg_about:
        .byte DG_TOP+2, DG_L+2, "UILAB V", UILAB_VERSION, 0
        .byte DG_TOP+3, DG_L+2, "A LABORATORY FOR GUI IDEAS", 0
        .byte DG_TOP+4, DG_L+2, "OF KLING AND MINIBENCH", 0
        .byte $FF

; menus (common/popup.inc): N, W, then N strings in screen codes
.macro scr str                  ; ASCII as conv makes it, at assembly
        .repeat .strlen(str), i
        .byte (.strat(str, i) & $3F) | $80
        .endrepeat
        .byte 0
.endmacro

mn_lo:  .byte <mn_file, <mn_edit, <mn_view, <mn_help
mn_hi:  .byte >mn_file, >mn_edit, >mn_view, >mn_help
mn_file: .byte 4, MN_W
        scr "NEW"
        scr "OPEN..."
        scr "SAVE"
        scr "QUIT"
mn_edit: .byte 4, MN_W
        scr "UNDO"
        scr "CUT"
        scr "COPY"
        scr "PASTE"
mn_view: .byte 4, MN_W
        scr "BY NAME"
        scr "BY SIZE"
        scr "BY TYPE"
        scr "FULL SCREEN"
mn_help: .byte 4, MN_W
        scr "KEYS"
        scr "MOUSE"
        scr "GLOSSARY"
        scr "ABOUT"
sel_lo: .byte <sl_wave, <sl_drive, <sl_skin, <sl_mode, <sl_fx, <sl_frame, <sl_bmp ; the
sel_hi: .byte >sl_wave, >sl_drive, >sl_skin, >sl_mode, >sl_fx, >sl_frame, >sl_bmp ;  select
                                                                ;  controls' choices
sl_frame: .byte 3, SEL_W        ; the dialogs' frames (frst_tab)
        scr "SQUARE"
        scr "SHADOW"
        scr "ROUND"
; the options dialog (OPTIONS...; common/options.inc): N, W, V, the title;
; type, key, lo, hi, the variable, the label (and one of several's choices)
op_demo: .byte 5, 32, 10
        .addr txt_opts
        .byte OP_ON, 'S', 0, 1
        .addr od_snd, ol_snd
        .byte OP_ON, 'W', 0, 1
        .addr od_wrap, ol_wrap
        .byte OP_ONE, 'M', 0, 2
        .addr od_mode, ol_mode
        .byte OP_ONE, 'D', 0, 3
        .addr od_drv, ol_drv
        .byte OP_NUM, 'V', 0, 15
        .addr od_vol, ol_vol
ol_snd:  scr "SOUND"
ol_wrap: scr "WRAP LONG LINES"
ol_mode: scr "MODE"
        scr "TEXT"
        scr "LINES"
        scr "BASIC"
ol_drv:  scr "DRIVE"
        scr "8"
        scr "9"
        scr "10"
        scr "11"
ol_vol:  scr "VOLUME"
txt_opts: scr "OPTIONS"
od_snd:  .byte 1                ; the values (written by OK)
od_wrap: .byte 0
od_mode: .byte 0
od_drv:  .byte 0
od_vol:  .byte 15
sl_fx:  .byte 10, SEL_W         ; the transitions (fx.inc), as fx_lo
        scr "ZOOM"
        scr "FADE"
        scr "BLINDS"
        scr "DISSOLVE"
        scr "TV"
        scr "SLIDE RT"
        scr "SLIDE UP"
        scr "WIPE"
        scr "ROWS"
        scr "CURTAIN"
fx_lo:  .byte <fx_zoom, <fx_fade, <fx_blinds, <fx_dissolve, <fx_tv, <fx_sright, <fx_sbottom
        .byte <fx_wipe, <fx_rows, <fx_curtain
fx_hi:  .byte >fx_zoom, >fx_fade, >fx_blinds, >fx_dissolve, >fx_tv, >fx_sright, >fx_sbottom
        .byte >fx_wipe, >fx_rows, >fx_curtain
txt_fxs: .byte ": OPEN ", 0, ": CLOSE ", 0
txt_frm: .byte " FRAMES ", 0
txt_jif: .byte " JIFFIES", 0
txt_ms:  .byte "0 MS", 0
txt_in:  .byte "IN  ", 0        ; (ACCEL: the same page)
txt_out: .byte "OUT ", 0
txt_none: .byte "NONE ", 0
        .assert >txt_in = >txt_out, error, "uilab: txt_in, txt_out not on one page"
txt_rdma: .byte "SLIDES: REU DMA, AT ", 0
txt_rcpu: .byte "SLIDES: CPU (NO REU)", 0
txt_rful: .byte "SLIDES: CPU (NO REU PAGES FREE)", 0
sl_skin: .byte 2, SEL_W
        scr "GUI64"
        scr "ROM"
sl_mode: .byte 3, SEL_W         ; popup.inc's click rules (PU_HYBRID ...)
        scr "HYBRID"
        scr "HOLD"
        scr "CLICK"
skin_lo: .byte <skin_c14, <skin_rom
skin_hi: .byte >skin_c14, >skin_rom
skin_rom:                       ; the ROM's upper case and graphics set
        .byte CH_BLOCK, COL_BTN, COL_SEL, $04, COL_TITLE_ROM, COL_CLOSE
        .byte CH_STRIPES, CH_CLOSE, CH_BOX, CH_RADIO, CH_BOX_ON, CH_RADIO_ON
        .byte CH_SB_TRACK, CH_SB_THUMB, CH_UP, CH_DOWN, CH_FEEDBACK
        .byte $D3, $D6          ; a heart, a cross (the graphics set's)
        .byte CH_GREY, CH_EDGE_L, CH_EDGE_R
skin_c14:                       ; chars14_mac, at FONT_RAM
        .byte CH_BLOCK, COL_BTN, COL_SEL, (FONT_RAM / $0800) << 1
        .byte COL_PAPER, COL_PAPER
        .byte k14::CH_STRIPES, k14::CH_CLOSE, k14::CH_BOX, k14::CH_RADIO
        .byte k14::CH_BOX_ON, k14::CH_RADIO_ON
        .byte k14::CH_SB_TRACK, k14::CH_SB_THUMB, k14::CH_UP, k14::CH_DOWN
        .byte k14::CH_FEEDBACK
        .byte LK_HEART, LK_NOPE ; (drawn into chars14_mac's spare codes)
        .byte k14::CH_GREY, k14::CH_EDGE_L, k14::CH_EDGE_R
        .assert * - skin_c14 = SK_N, error, "the skin table"

sl_wave: .byte 4, SEL_W
        scr "TRI"
        scr "SAW"
        scr "PULSE"
        scr "NOISE"
sl_drive: .byte 4, SEL_W         ; right-aligned, one under another (the
        scr " 8"                ;  user, 2026-12-20: "align device
        scr " 9"                ;  numbers 8,9,10,11 on the right side")
        scr "10"
        scr "11"
cm_item: .byte 3, 9             ; the pop-up menus
        scr "USE"
        scr "DEFAULT"
        scr "INFO"
cm_line: .byte 3, 8
        scr "OPEN"
        scr "DELETE"
        scr "INFO"
cm_win: .byte 3, 15
        scr "ABOUT UILAB..."
        scr "HELP"
        scr "QUIT"
tn_lo:  .byte <tn0, <tn1, <tn2, <tn3, <tn4, <tn5, <tn6 ; the types (INFO)
tn_hi:  .byte >tn0, >tn1, >tn2, >tn3, >tn4, >tn5, >tn6
tn0:    .byte ": A CHECK BOX", 0
tn1:    .byte ": A RADIO BUTTON", 0
tn2:    .byte ": A BUTTON", 0
tn3:    .byte ": A SLIDER", 0
tn4:    .byte ": A MENU", 0
tn5:    .byte ": A SELECT CONTROL", 0
tn6:    .byte ": A COLOUR FIELD", 0
txt_dflt:  .byte ": DEFAULT", 0
txt_noval: .byte ": NO VALUE", 0
txt_help:  .byte "RIGHT BUTTON OR SHIFT+RETURN: A MENU", 0
txt_ln:    .byte "LINE ", 0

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
txt_alert:  scr "ALERT"         ; (screen codes: the frame's titles)
txt_ask:    scr "QUESTION"
txt_about:  scr "ABOUT"
txt_opok:   .byte "OPTIONS: OK, ", 0
txt_chg:    .byte " CHANGED", 0
txt_opcan:  .byte "OPTIONS: CANCEL", 0
txt_bok:    .byte " OK ", 0
txt_bcan:   .byte " CANCEL ", 0
txt_line:   .byte " LINE ", 0

        .segment "CODE"
PORTS_JOY = 1                   ; the joystick as keys, or as the pointer
PORTS_PAN = 1                   ; the pan hands (uidrag.inc)
        .include "ports.inc"
PU_ZP = sp                      ; (sp, cp, sptr: not kept across a menu)
        .include "popup.inc"
FR_ZP = sp                      ; (sp, cp, sptr: not kept across a dialog)
FR_STYLE = frst                 ; the frame chosen (FRAME, the skin)
OP_ZP = sptr
OP_TICK = op_tick
OP_BOX = skin+SK_MARKS          ; the check boxes, in the skin
OP_BOX_ON = skin+SK_MARKS+2
        .include "options.inc"
FX_ZP = sp                      ; (sp, cp: not kept across a transition)
FX_ZOOM = 1                     ; all of them, to try them
FX_FADE = 1
FX_BLINDS = 1
FX_DISSOLVE = 1
FX_TV = 1
FX_SLIDE = 1
FX_WIPE = 1                     ; WIPE, ROWS, CURTAIN (0.23)
FX_WHI = 1                      ;  in HICODE (CODE is full)
FX_REU = 1                      ; (the slides by DMA)
FX_EASE = 1                     ; ACCEL
        .include "fx.inc"
.ifdef FEEDBACK                 ; the feedback line (common/feedback.inc), past
.define FB_ID "UILAB V", UILAB_VERSION
FB_AT_VAR = skin+SK_FB          ; the @ in the skin's font (ROM $80, chars14 $C0)
FB_TEXT = 1                     ; fb_text: the like buttons' records
        .segment "HICODE"       ;  the font (uilab.cfg)
        .include "feedback.inc"
.endif
        .pushseg
        .segment "HICODE"
RS_TWO = 1                      ; (two lists: the screen dragged down)
        .include "raster.inc"   ; the display lists (HICODE): D, SPLITS
        .popseg
        .include "uidrag.inc"   ; the screen dragged down (HICODE)
        .pushseg
        .segment "HICODE"
SW_ZP = sp                      ; (sp, cp: not kept across the chooser)
SW_SKIN = skin+SK_GREY          ; (its 3 glyphs, in the skin)
SW_TICK = pu_tick
SW_HOOK = col_apply             ; the colour shown as it is lit
        .include "swatch.inc"   ; the colour fields (HICODE)
        .popseg
        .include "uilab_x.inc"  ; TURBO, REU, DECEL, the like buttons (HICODE)
        .pushseg
        .segment "HICODE"
        .include "uisplit.inc"  ; SPLITS... (HICODE)
        .include "uiwidg.inc"   ; WIDGETS... (HICODE)
        .popseg

        .segment "BSS"
tab:     .res 1
focus:   .res 1                 ; the item focused ($FF: none)
val:     .res NITEMS            ; the items' values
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
mc_btn:  .res 1                 ; the button of a click (tick)
act_btn: .res 1                 ; the button held while activating (0: a key)
still:   .res 1                 ; a menu is open: the bars still
p1_last: .res 1                 ; port 1's lines last frame
sl_i:    .res 1                 ; the select control open
ctx_i:   .res 1                 ; the item of a pop-up menu
ctx_ln:  .res 1                 ;  the list's line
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
skin:    .res SK_N              ; the skin drawn with (skin_set)
frst:    .res 11                ; the dialogs' frame (frame.inc's FR_STYLE)
pu_mode: .res 1                 ; the menus' click rule (PU_MODE_VAR)
st_col:  .res 1                 ; the status line's colour (STATUS)
col_w:   .res 1                 ; the colour field open (its I_ACT)
fx_t0:   .res 1                 ; the jiffy clock when a transition began
pc_t:    .res 1                 ; (ports.inc)
pc_w:    .res 1

; the font last, copied to FONT_RAM at the start: what is loaded from
; SPR_DATA on is only the font (uilab.cfg)
        .segment "FONT"
font_c14:
        .incbin "chars14_mac.bin"
        .assert font_c14 <= SPR_DATA, lderror, "uilab: more than the font loaded over the sprite"
