; ===========================================================================
; palette - the Ultimate 64's colour palette: the 16 colours' R G B seen,
; changed, chosen from presets, saved (docs/PALETTE.md)
;
;   PALETTE           until Q
;
; The user: "Palette preferences: new firmware supports setting color
; palette. make a nice app for that, we might integrate this into prefs
; further on."
;
; How it is set: the Ultimate Command Interface's control target ($04),
; firmware 3.15 and later (1541ultimate, software/io/command_interface/
; control_target.cc): GET_PALETTE $51 (48 bytes R G B back),
; SET_PALETTE $52 + 48 bytes, SET_PALETTE_COLOR $53 i R G B. A change
; holds until the Ultimate's own palette is chosen again or it is
; restarted: SAVE writes PALETTE.DAT (common/palboot.inc), for the boot
; to send again. Elsewhere (VICE, a C64, a 1541 Ultimate, older
; firmware, the command interface off) the numbers can still be changed,
; saved and loaded: the screen shows the machine's own colours.
;
; In a window in the mac64 skin (chars14_mac, docs/GUI.md):
;   row 0     the title bar
;   row 1     APPLY (send all 16), LIVE (a toggle, lit: each change sent
;             at once; on when the Ultimate can), SAVE, LOAD
;             (PALETTE.DAT on the drive we came from), RESET (the palette
;             as it was when PALETTE started), TEST (a toggle: the test
;             picture), QUIT
;   rows 3-18 the 16 colours as swatches with their names (the chosen
;             one's name lit), or TEST's picture: a row a background
;             colour (a raster split), "Aa" in each of the 16 colours on
;             it, and a strip of the 16 sorted by their brightness here
;   row 19    the chosen colour: number, name, #RRGGBB, its brightness
;   rows 20-22 R G B: - a bar +, the value (0-255, the Ultimate's range)
;   row 23    PRESET: the list of palettes (popup.inc's select control)
;   row 24    the status line
; Keys: , and . the colour before and after; CRSR up/down R G B; CRSR
; left/right one less or more, - and + 16; P the next preset (shifted:
; the one before); the bar's letters; SHIFT+RETURN or the right button:
; the menu; Q, C= + Q, RUN/STOP or the close box quit. Mouse: a swatch
; (or in TEST a row, a letter, the strip) chooses; the bar is dragged or
; clicked; - and + repeat while held (the right button: 16).
; ===========================================================================

        .include "sys.inc"
        .import __BSS_RUN__, __BSS_SIZE__
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 0                 ; chars14_mac (docs/FONT.md)
        .include "font.inc"     ; (fcode; glyphs.inc)

.define PAL_VERSION "0.03"

SCREEN   = $0400
COLRAM   = $D800
SPR_DATA = $27C0                ; the pointer's sprite (ports.inc)
VIC_CTRL1  = $D011
VIC_RASTER = $D012
VIC_MEMSETUP = $D018
VIC_BORDER = $D020
VIC_BG0    = $D021
CIA1_PRA   = $DC00              ; (ports.inc)
ROM_LC_MEM = $16                ; $D018: the screen at $0400, the ROM's
                                ;  lower and upper case set (TEST)
CH_BLOCK = $A0                  ; a blank cell: all paper (both fonts)
KEY_CBM_Q = $AB
KEY_CLOSE = $FF
KEY_RIGHT = $1D
KEY_LEFT  = $9D
KEY_DOWN  = $11
KEY_UP    = $91
KEY_SRET  = $8D                 ; SHIFT + RETURN
BAR_ROW = 1
SW_ROW  = 3                     ; the swatches, or TEST's rows: 3-18
COL_ROW = 19                    ; the chosen colour
CH_ROW  = 20                    ; R G B: 20-22
PR_ROW  = 23                    ; PRESET
STA_ROW = 24
TR_COL  = 5                     ; the bar: 16 cells from here
TR_X    = TR_COL*8              ;  its first pixel
MINUS_COL = 3
PLUS_COL  = 22
VAL_COL   = 24
PR_COL  = 8                     ; the preset's button
PR_W    = 12
NPRE    = 7                     ; the presets
REP_WAIT = 20                   ; - and + held: frames to the repeat
TEST_LINE = 50 + 8*SW_ROW       ; TEST's first split (the line above row 3)

; the status line says (st_lo/st_hi)
ST_LIVE   = 0
ST_NEEDS  = 1
ST_SAVED  = 2
ST_LOADED = 3
ST_APPLIED = 4
ST_RESET  = 5
ST_NOTPAL = 6
ST_DRIVE  = 7                   ; the drive's answer (stbuf)
ST_ULT    = 8                   ; the Ultimate's answer (uci_st)
ST_OFF    = 9

        .segment "ZEROPAGE"     ; $22-$29
ptr:    .res 2                  ; (uci.inc; popup.inc's 6 after it)
        .segment "ZPX": zeropage ; $57-$5C
dp:     .res 2                  ; the screen
ep:     .res 2                  ;  its colour RAM
cp:     .res 2                  ; a text
        .segment "ZPFREE": zeropage ; $FB-$FC
RS_ZP:  .res 2                  ; (raster.inc)

        .segment "LOADADDR"
        .word $0801

        .include "palette.r64.inc"      ; (its resource lines: PALETTE.R64)
        .segment "EXEHDR"
        prog_info "+PNCEIDGKH #T"

        .segment "CODE"

start:  lda #<__BSS_RUN__       ; the variables 0
        sta cp
        lda #>__BSS_RUN__
        sta cp+1
        ldx #>__BSS_SIZE__+1
        ldy #0
        tya
:       sta (cp),y
        iny
        bne :-
        inc cp+1
        dex
        bne :-
        jsr sys_init            ; (app.inc)
        lda FA                  ; the drive we came from, 8 if lower
        cmp #8
        bcs :+
        lda #8
:       sta drive
        lda #$80                ; SHIFT + C= does not switch the font
        sta MODE
        lda #0
        sta NDX
        lda #FONT_MEM
        sta VIC_MEMSETUP
        lda #COL_INK
        sta VIC_BG0
        lda #COL_FRAME
        sta VIC_BORDER
        lda #$FF
        sta drag
        ldx #0                  ; the firmware's own palette, until the
        jsr preset_get          ;  Ultimate says what it has
        lda #0
        sta preset
        jsr uci_detect
        lda uci_kind
        cmp #MK_U64
        bne @plain
        lda #<c_getpal
        ldx #>c_getpal
        ldy #2
        jsr uci_cmd
        bcs @plain
        jsr uci_ok              ; "00,OK" and 48 bytes
        bcs @plain
        lda uci_n
        cmp #48
        bne @plain
        ldx #47
:       lda uci_buf,x
        sta pal,x
        dex
        bpl :-
        lda #$FF                ; (what it has: maybe no preset)
        sta preset
        lda #1
        sta cap
        sta live
        lda #ST_LIVE
        bne @st
@plain: lda #ST_NEEDS
@st:    sta status
        ldx #47                 ; RESET's palette
:       lda pal,x
        sta pal0,x
        dex
        bpl :-
        lda preset
        sta preset0
        jsr mouse_init
        jsr draw_all
        ldx #<list_norm
        ldy #>list_norm
        jsr rs_start

; the loop, once a frame (after the list's END): the change sent, the
; mouse, the keys
loop:   lda rs_frame
:       cmp rs_frame
        beq :-
        jsr send_dirty
        lda STKEY               ; RUN/STOP: quit
        cmp #$7F
        beq quit
        jsr mouse
        bcs @key
        lda in_p1               ; a button held: its lines are no keys
        and #MB_LEFT|MB_RIGHT
        beq :+
        lda #0
        sta NDX
        beq loop
:       jsr GETIN
        beq loop
@key:   jsr do_key
        bcc loop

quit:   jmp sys_quit            ; the machine as it was (app.inc)
QUIT_HOOK = 1
quit_hook:
        jmp rs_stop             ; (sys_back: $D011 $D018 $D020 $D021)

        .include "app.inc"

; ---------------------------------------------------------------------------
; Keys

; do_key: A a key (or a button's letter, KEY_CLOSE); carry set: quit
do_key: ldx #NKEYS-1
:       cmp keys,x
        beq @go
        dex
        bpl :-
        clc
        rts
@go:    lda k_hi,x
        pha
        lda k_lo,x
        pha
        rts                     ; (to the routine; it returns to do_key's caller)

keys:   .byte 'Q', KEY_CBM_Q, KEY_CLOSE, 'A', 'I', 'S', 'L', 'R', 'T'
        .byte ',', '.', '<', '>', KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT
        .byte '-', '+', 'P', 'P'|$80, KEY_SRET
NKEYS = * - keys
k_lo:   .lobytes k_quit-1, k_quit-1, k_quit-1, k_apply-1, k_live-1, k_save-1, k_load-1, k_reset-1, k_test-1, k_prev-1, k_next-1, k_prev-1, k_next-1, k_up-1, k_down-1, k_less-1, k_more-1, k_less16-1, k_more16-1, k_pnext-1, k_pprev-1, k_menu-1
k_hi:   .hibytes k_quit-1, k_quit-1, k_quit-1, k_apply-1, k_live-1, k_save-1, k_load-1, k_reset-1, k_test-1, k_prev-1, k_next-1, k_prev-1, k_next-1, k_up-1, k_down-1, k_less-1, k_more-1, k_less16-1, k_more16-1, k_pnext-1, k_pprev-1, k_menu-1
        .assert * - k_hi = NKEYS, error, "a routine for each key"

k_quit: sec
        rts

k_prev: lda sel
        sec
        sbc #1
        jmp k_sel
k_next: lda sel
        clc
        adc #1
k_sel:  and #15
        cmp sel
        beq @r
        sta sel
        jsr draw_swatches
        jsr draw_editor
@r:     clc
        rts

k_up:   ldx chan
        dex
        bpl :+
        ldx #2
:       stx chan
        jmp k_ed
k_down: ldx chan
        inx
        cpx #3
        bcc :+
        ldx #0
:       stx chan
k_ed:   jsr draw_editor
        clc
        rts

k_less: lda #$FF
        bne k_add
k_more: lda #1
        bne k_add
k_less16:
        lda #$F0
        bne k_add
k_more16:
        lda #16
k_add:  jsr add_value
        clc
        rts

; add_value: A (signed) added to the chosen colour's channel chan, kept
; in 0-255; then set_value
add_value:
        sta tmp
        jsr chan_x
        lda pal,x
        clc
        adc tmp
        ldy tmp
        bmi @neg
        bcc set_value
        lda #255
        bne set_value
@neg:   bcs set_value
        lda #0
        ; (on)
; set_value: A the chosen colour's channel's new value: drawn, sent
set_value:
        jsr chan_x
        cmp pal,x
        beq @r
        sta pal,x
        lda dirty
        ora #1
        sta dirty
        lda #$FF                ; (no preset any more)
        sta preset
        jsr draw_editor
        jsr draw_preset
        lda test
        beq @r
        jsr draw_strip
@r:     rts

; chan_x: X = the chosen colour's channel's place in pal (A kept)
chan_x: pha
        lda sel
        asl a
        adc sel
        adc chan
        tax
        pla
        rts

k_live: lda live
        eor #1
        sta live
        beq :+
        lda #2                  ; on: everything sent again
        sta dirty
:       lda #ST_LIVE
        ldx live
        bne :+
        lda #ST_OFF
:       sta status
        jsr draw_status
        jsr draw_bar
        clc
        rts

k_apply:
        lda cap
        bne :+
        lda #ST_NEEDS
        bne k_status
:       jsr send_all
        bcs k_r
        lda #ST_APPLIED
k_status:
        sta status
        jsr draw_status
k_r:    clc
        rts

k_reset:
        ldx #47
:       lda pal0,x
        sta pal,x
        dex
        bpl :-
        lda preset0
        sta preset
        lda #ST_RESET
k_new:  sta status              ; a new palette: drawn, sent
        lda dirty
        ora #2
        sta dirty
        jsr draw_editor
        jsr draw_preset
        jsr draw_status
        lda test
        beq :+
        jsr draw_strip
:       clc
        rts

k_test: lda test
        eor #1
        sta test
        jsr draw_area
        jsr draw_bar
        ldx #<list_norm
        ldy #>list_norm
        lda test
        beq :+
        ldx #<list_test
        ldy #>list_test
:       jsr rs_set
        clc
        rts

k_pnext:
        ldx preset
        inx
        cpx #NPRE
        bcc k_pre
        ldx #0
        beq k_pre
k_pprev:
        ldx preset
        dex
        bpl k_pre
        ldx #NPRE-1
k_pre:  stx preset
        jsr preset_get
        lda #ST_NEEDS
        ldx cap
        beq :+
        lda #ST_LIVE
        ldx live
        bne :+
        lda #ST_OFF
:       jmp k_new

; preset_get: preset X's colours into pal
preset_get:
        lda pre_lo,x
        sta cp
        lda pre_hi,x
        sta cp+1
        ldy #47
:       lda (cp),y
        sta pal,y
        dey
        bpl :-
        rts

; ---------------------------------------------------------------------------
; Files: PALETTE.DAT on the drive we came from (common/palboot.inc)

k_save: ldx #3                  ; the head and the colours
:       lda pb_head,x
        sta PB_BUF,x
        dex
        bpl :-
        ldx #47
:       lda pal,x
        sta PB_BUF+4,x
        dex
        bpl :-
        lda #c_scr_n            ; scratched first ("S0:PALETTE.DAT")
        ldx #<c_scr
        ldy #>c_scr
        jsr SETNAM
        jsr cmd_open
        bcs @nodev
        jsr read_status
        jsr cmd_close
        lda #PB_LFN
        ldx drive
        ldy #1
        jsr SETLFS
        lda #pb_name_n
        ldx #<pb_name
        ldy #>pb_name
        jsr SETNAM
        lda #<PB_BUF
        sta cp
        lda #>PB_BUF
        sta cp+1
        lda #cp
        ldx #<(PB_BUF+PB_LEN)
        ldy #>(PB_BUF+PB_LEN)
        jsr SAVE
        jsr drive_answer        ; (its answer, whatever SAVE said)
        bcs @r
        lda #ST_SAVED
        jmp k_status
@nodev: jsr cmd_close
        lda #ST_DRIVE
        jmp k_status
@r:     clc
        rts

k_load: lda drive
        jsr pb_load
        php
        pha
        jsr drive_answer        ; (the drive's light)
        pla
        plp
        bcc :+
        cmp #0                  ; there, but not a palette
        bne @r
        lda #ST_NOTPAL
        jmp k_status
:       ldx #47
:       lda PB_BUF+4,x
        sta pal,x
        dex
        bpl :-
        lda #$FF
        sta preset
        lda #ST_LOADED
        jmp k_new
@r:     clc
        rts

; drive_answer: the error channel read; carry set: an error (the status
; line says it), clear: 00-19
drive_answer:
        lda #0
        jsr SETNAM
        jsr cmd_open
        bcs @no
        jsr read_status
        php
        jsr cmd_close
        plp
        bcc @r
@no:    lda #ST_DRIVE
        sta status
        jsr draw_status
        sec
@r:     rts

; cmd_open: channel 15 opened (SETNAM done); carry set: no drive (stbuf
; says so)
cmd_open:
        lda #15
        ldx drive
        ldy #15
        jsr SETLFS
        jsr OPEN
        bcs @no
        jsr READST
        bmi @no
        clc
        rts
@no:    ldx #txt_nodrv_n
:       lda txt_nodrv,x
        sta stbuf,x
        dex
        bpl :-
        sec
        rts

cmd_close:
        jsr CLRCHN
        lda #15
        jmp CLOSE

; read_status: the drive's answer into stbuf (font codes, 0 at its end);
; carry set: 20 or more, or no answer
read_status:
        ldx #15
        jsr CHKIN
        bcs @no
        ldy #0
@rd:    sty tmp
        jsr CHRIN
        ldy tmp
        cmp #$0D
        beq @end
        cpy #38
        bcs :+
        jsr scr_rev
        sta stbuf,y
        iny
:       sty tmp
        jsr READST
        ldy tmp
        and #$C0
        beq @rd
@end:   lda #0
        sta stbuf,y
        jsr CLRCHN
        lda stbuf               ; "nn,..." (font codes: $B0 | the digit)
        cmp #CH_0+2
        bcs @err
        cpy #2
        bcc @err
        clc
        rts
@no:    jsr CLRCHN
        ldx #txt_nodrv_n
:       lda txt_nodrv,x
        sta stbuf,x
        dex
        bpl :-
@err:   sec
        rts

; ---------------------------------------------------------------------------
; The Ultimate (common/uci.inc)

; send_dirty: once a frame: what changed sent, when LIVE
send_dirty:
        lda dirty
        beq @r
        ldx cap
        beq @clr
        ldx live
        beq @clr
        and #2
        bne send_all
        lda #$04                ; one colour: SET_PALETTE_COLOR i R G B
        sta cmdb
        lda #$53
        sta cmdb+1
        lda sel
        sta cmdb+2
        asl a
        adc sel
        tax
        lda pal,x
        sta cmdb+3
        lda pal+1,x
        sta cmdb+4
        lda pal+2,x
        sta cmdb+5
        ldy #6
        bne send
@clr:   lda #0
        sta dirty
@r:     clc
        rts

; send_all: SET_PALETTE and the 48 bytes; carry set: the Ultimate said
; no (the status line says it)
send_all:
        lda #$04
        sta cmdb
        lda #$52
        sta cmdb+1
        ldx #47
:       lda pal,x
        sta cmdb+2,x
        dex
        bpl :-
        ldy #50
send:   lda #0
        sta dirty
        lda #<cmdb
        ldx #>cmdb
        jsr uci_cmd
        bcs @bad
        jsr uci_ok
        bcc @r
@bad:   lda #ST_ULT             ; (live: off, until LIVE again)
        sta status
        lda #0
        sta live
        jsr draw_bar
        jsr draw_status
        sec
@r:     rts

; uci_ok: carry clear when the Ultimate's status is "00,..."
uci_ok: lda uci_sn
        cmp #2
        bcc @no
        lda uci_st
        ora uci_st+1
        cmp #'0'
        bne @no
        clc
        rts
@no:    sec
        rts

c_getpal: .byte $04, $51        ; GET_PALETTE

; ---------------------------------------------------------------------------
; The mouse

; mouse_mv: the pointer follows the mouse (the loop, pu_tick)
mouse_mv:
        jsr read_ports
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
        beq @r
        lda mouse_on
        bne :+
        inc mouse_on
        jsr pointer_on
:       lda mdx
        ldx #0
        jsr move_axis
        lda mdy
        ldx #2
        jsr move_axis
        jsr pointer_pos
@r:     rts

; mouse: once a frame: the pointer, a drag, a repeat, a click. Carry set:
; A a key (a button's letter, shifted with the right button; KEY_CLOSE)
mouse:  jsr mouse_mv
        lda in_p1
        and #MB_LEFT|MB_RIGHT
        tax
        eor mb_prev
        stx mb_prev
        and mb_prev             ; the buttons gone down now
        sta press
        lda mouse_on
        bne :+
@no:    clc
        rts
:       jsr mouse_cell
        lda drag                ; dragging the bar
        bmi @rep
        lda in_p1
        and #MB_LEFT
        bne :+
        lda #$FF
        sta drag
        bne @no
:       jsr bar_value
        jsr set_value
        clc
        rts
@rep:   lda rep                 ; - or + held
        beq @click
        lda mb_prev
        beq @norep
        dec rep_t
        bne @no
        lda #2
        sta rep_t
        lda rep
        jsr add_value
        jmp @no
@norep: lda #0
        sta rep
@click: lda press
        beq @no
        cmp #MB_RIGHT
        bne @left
        lda mc_row              ; the right button
        cmp #BAR_ROW
        beq @bar
        cmp #CH_ROW
        bcc @menu
        cmp #CH_ROW+3
        bcs @menu
        lda mc_col              ; on - or +: 16 at a time
        cmp #MINUS_COL
        beq @rep16
        cmp #PLUS_COL
        beq @rep16
@menu:  jsr menu_ptr
        bcc :+
        rts
:       clc
        rts
@rep16: jmp click_ch
@left:  lda mc_row
        bne @bar
        lda mc_col              ; the close box
        bne @no2
        lda #KEY_CLOSE
        sec
        rts
@bar:   cmp #BAR_ROW
        bne @area
        ldx mc_col
        lda bar_key,x
        beq @no2
        ldx press
        cpx #MB_RIGHT
        bne :+
        ora #$80
:       sec
        rts
@area:  cmp #SW_ROW
        bcc @no2
        cmp #SW_ROW+16
        bcs @ed
        jsr click_area
@no2:   clc
        rts
@ed:    cmp #PR_ROW
        bne :+
        lda mc_col
        cmp #PR_COL
        bcc @no2
        cmp #PR_COL+PR_W
        bcs @no2
        jsr preset_sel
        clc
        rts
:       cmp #CH_ROW
        bcc @no2
        cmp #CH_ROW+3
        bcs @no2
click_ch:
        lda mc_row              ; R G B: chosen, then what was clicked
        sec
        sbc #CH_ROW
        sta chan
        jsr draw_editor
        lda mc_col
        cmp #MINUS_COL
        beq @minus
        cmp #PLUS_COL
        beq @plus
        cmp #TR_COL
        bcc @r
        cmp #TR_COL+16
        bcs @r
        lda #0                  ; the bar: dragged from here
        sta drag
        jsr bar_value
        jsr set_value
@r:     clc
        rts
@minus: lda #$FF
        bne :+
@plus:  lda #1
:       ldx press
        cpx #MB_RIGHT
        bne :+
        asl a                   ; (16: $F0, $10)
        asl a
        asl a
        asl a
:       sta rep
        lda #REP_WAIT
        sta rep_t
        lda rep
        jsr add_value
        clc
        rts

; bar_value: A = the value under the pointer on the bar (2 a pixel)
bar_value:
        lda px
        sec
        sbc #<TR_X
        tax
        lda px+1
        sbc #>TR_X
        bcc @zero
        bne @max
        txa
        cmp #128
        bcs @max
        asl a
        rts
@zero:  lda #0
        rts
@max:   lda #255
        rts

; click_area: a click in rows 3-18 (mc_row, mc_col): the swatch, or in
; TEST the row's background, a letter's colour, the strip's
click_area:
        lda mc_row
        sec
        sbc #SW_ROW
        ldx test
        bne @test
        lsr a                   ; the swatches: 4 rows of 4, 10 columns
        lsr a                   ;  each
        asl a
        asl a
        sta tmp
        lda mc_col
        ldx #$FF
:       inx
        sec
        sbc #10
        bcs :-
        txa
        cmp #4
        bcs @r
        ora tmp
        jmp k_sel
@test:  tax                     ; X the row's colour
        lda mc_col
        cmp #1
        bcc @row
        cmp #33
        bcs :+
        sec                     ; "Aa" of colour (col - 1) / 2
        sbc #1
        lsr a
        jmp k_sel
:       cmp #34
        bcc @row
        cmp #38
        bcs @row
        lda sorted,x            ; the strip
        jmp k_sel
@row:   txa
        jmp k_sel
@r:     rts

; ---------------------------------------------------------------------------
; The menu and the presets (common/popup.inc)

; menu_ptr: the right button's menu at the pointer; menu_key: SHIFT +
; RETURN, under the bar. Carry set: A the item's key
menu_ptr:
        lda #MB_RIGHT
        sta pu_btn
        lda #<menu
        ldx #>menu
        ldy #$FF
        jsr mn_begin
        jsr popup_ptr
        jsr mn_end
        jmp mn_done
k_menu: lda #0
        sta pu_btn
        lda #BAR_ROW+1
        sta pu_r
        lda #1
        sta pu_c
        lda #<menu
        ldx #>menu
        ldy #0
        jsr mn_begin
        jsr popup
        jsr mn_end
        jsr mn_done
        bcc :+
        jmp do_key
:       rts
; mn_begin: (A X Y kept) in TEST, the swatches back while a menu is
; open (a menu is drawn in chars14_mac, not on TEST's split); mn_end
; (carry and A kept): TEST again
mn_begin:
        sta mn_a
        stx mn_x
        sty mn_y
        lda test
        sta mn_t
        beq @r
        lda #0
        sta test
        jsr draw_area
        ldx #<list_norm
        ldy #>list_norm
        jsr rs_set
        lda rs_frame            ; (shown from the next frame)
:       cmp rs_frame
        beq :-
@r:     lda mn_a
        ldx mn_x
        ldy mn_y
        rts
mn_end: php
        pha
        lda mn_t
        beq @r
        sta test
        jsr draw_area
        ldx #<list_test
        ldy #>list_test
        jsr rs_set
@r:     pla
        plp
        rts

mn_done:
        php
        tax
        lda in_p1               ; (the buttons as they are now)
        and #MB_LEFT|MB_RIGHT
        sta mb_prev
        txa
        plp
        bcs @no
        tax
        lda mn_keys,x
        sec
        rts
@no:    clc
        rts

; preset_sel: the PRESET button's list, the current one lit
preset_sel:
        lda press
        sta pu_btn
        lda #PR_ROW
        sta pu_r
        lda #PR_COL
        sta pu_c
        lda #<pr_menu
        ldx #>pr_menu
        ldy preset
        jsr mn_begin
        cpy #$FF
        beq :+
        jsr popup_select        ; (the current one over the button)
        jmp @done
:       lda #PR_ROW-NPRE        ; CUSTOM: none lit, the list above it
        sta pu_r
        lda #<pr_menu
        ldx #>pr_menu
        jsr popup
@done:  jsr mn_end
        php
        tax
        lda in_p1
        and #MB_LEFT|MB_RIGHT
        sta mb_prev
        txa
        plp
        bcs @r
        tax
        jmp k_pre
@r:     rts

; pu_tick: a frame while a menu is open (popup.inc)
pu_tick:
        lda rs_frame
:       cmp rs_frame
        beq :-
        jsr mouse_mv
        lda in_p1
        and #MB_LEFT|MB_RIGHT
        beq :+
        lda #0
        sta NDX
:       rts

; ---------------------------------------------------------------------------
; Drawing

draw_all:
        ldx #0                  ; all blank paper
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
        ldx #39                 ; the title bar
:       lda #CH_STRIPES
        sta SCREEN,x
        dex
        bpl :-
        lda #CH_CLOSE
        sta SCREEN
        lda #CH_BLOCK
        sta SCREEN+1
        ldx #0
        ldy #2
        jsr at
        lda #<txt_title
        ldy #>txt_title
        jsr puts
        jsr draw_bar
        jsr draw_area
        jsr draw_editor
        jsr draw_preset
        jmp draw_status

; at: X a row, Y a column: dp, ep there; pcol the colour (COL_PAPER)
at:     tya
        clc
        adc row_lo,x
        sta dp
        sta ep
        lda row_hi,x
        adc #0
        sta dp+1
        adc #>(COLRAM-SCREEN)
        sta ep+1
        lda #COL_PAPER
        sta pcol
        rts

; puts: the text A/Y (font codes, 0 at its end) at dp in pcol; dp, ep
; after it
puts:   sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        beq adv
        sta (dp),y
        lda pcol
        sta (ep),y
        iny
        bne :-
adv:    tya                     ; dp, ep Y cells on
        clc
        adc dp
        sta dp
        sta ep
        bcc :+
        inc dp+1
        inc ep+1
:       rts

; putc: A at dp in pcol, dp on (A, X kept)
putc:   ldy #0
        sta (dp),y
        pha
        lda pcol
        sta (ep),y
        inc dp                  ; (dp and ep: the same low byte)
        inc ep
        bne :+
        inc dp+1
        inc ep+1
:       pla
        rts

; fill: A the code, X how many, at dp in pcol
fill:   sta tmp
:       lda tmp
        jsr putc
        dex
        bne :-
        rts

; put_dec: A as 3 digits at dp
put_dec:
        ldx #CH_0-1
        sec
:       inx
        sbc #100
        bcs :-
        adc #100
        pha
        txa
        jsr putc
        pla
        ldx #CH_0-1
        sec
:       inx
        sbc #10
        bcs :-
        adc #10+CH_0
        pha
        txa
        jsr putc
        pla
        jmp putc

; put_hex: A as 2 hex digits at dp
put_hex:
        pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr @dig
        pla
        and #15
@dig:   tax
        lda hexd,x
        jmp putc

; draw_bar: the buttons, their key letters; LIVE and TEST lit when on
draw_bar:
        ldx #39
        lda #0
:       sta bar_key,x
        dex
        bpl :-
        ldx #BAR_ROW
        ldy #0
        jsr at
        lda #CH_BLOCK
        ldx #40
        jsr fill
        lda #0
        sta bi
@b:     ldx bi
        lda b_col,x
        sta sc
        lda b_txt,x
        sta by
        lda #1
        sta kf
        lda #COL_BTN
        ldy b_key,x
        cpy #'I'
        bne :+
        ldy live
        beq :+
        lda #COL_ON
:       ldy b_key,x
        cpy #'T'
        bne :+
        ldy test
        beq :+
        lda #COL_ON
:       sta bcol
@l:     ldy by
        lda bar_txt,y
        beq @next
        sta tmp2
        ldx #BAR_ROW
        ldy sc
        jsr at
        lda bcol
        sta pcol
        ldx bi
        lda tmp2                ; the key's letter (its first): COL_KEY
        cmp b_key,x
        bne :+
        lda kf
        beq :+
        lda #0
        sta kf
        lda #COL_KEY
        sta pcol
:       lda tmp2
        jsr scr_rev
        jsr putc
        ldx bi
        lda b_key,x
        ldy sc
        sta bar_key,y
        inc sc
        inc by
        bne @l
@next:  inc bi
        lda bi
        cmp #NBTN
        bcs :+
        jmp @b
:       rts

; the buttons: column, key, the word (in bar_txt from b_txt)
b_col:  .byte 1, 7, 12, 17, 22, 28, 33
b_key:  .byte 'A', 'I', 'S', 'L', 'R', 'T', 'Q'
b_txt:  .byte 0, 6, 11, 16, 21, 27, 32
NBTN = 7
bar_txt: .byte "APPLY", 0, "LIVE", 0, "SAVE", 0, "LOAD", 0, "RESET", 0
        .byte "TEST", 0, "QUIT", 0

; draw_area: rows 3-18: the swatches, or the test picture
draw_area:
        lda #0
        sta k
:       lda k                   ; blank first
        clc
        adc #SW_ROW
        tax
        ldy #0
        jsr at
        lda #CH_BLOCK
        ldx #40
        jsr fill
        inc k
        lda k
        cmp #16
        bcc :-
        lda test
        beq draw_swatches
        jmp draw_test

; draw_swatches: 4 x 4: each 9 cells wide, 3 rows of the colour (an ink
; line round it, so white on white shows), its name under it
draw_swatches:
        lda test
        beq :+
        rts
:       lda #0
        sta ci
@c:     lda ci                  ; the top left: row 3 + 4 (i / 4),
        lsr a                   ;  column 1 + 10 (i mod 4)
        lsr a
        asl a
        asl a
        adc #SW_ROW
        sta sr
        lda ci
        and #3
        tax
        lda sw_col,x
        sta sc
        lda #0
        sta k
@row:   lda sr
        clc
        adc k
        tax
        ldy sc
        jsr at
        lda ci
        sta pcol
        ldx k                   ; the row's three pieces
        lda sw_l,x
        jsr putc
        ldx k
        lda sw_m,x
        ldx #7
        jsr fill
        ldx k
        lda sw_r,x
        jsr putc
        inc k
        lda k
        cmp #3
        bcc @row
        lda sr                  ; the name: lit when chosen
        clc
        adc #3
        tax
        ldy sc
        jsr at
        lda ci
        cmp sel
        bne :+
        lda #COL_SEL
        sta pcol
:       lda ci
        asl a
        asl a
        asl a
        tax
        ldy #0
:       lda names,x
        sty tmp
        jsr putc
        inx
        ldy tmp
        iny
        cpy #8
        bcc :-
        lda #CH_BLOCK
        jsr putc
        inc ci
        lda ci
        cmp #16
        bcs :+
        jmp @c
:       rts

sw_col: .byte 1, 11, 21, 31
sw_l:   .byte CH_CORNER_TL, CH_EDGE_L, CH_CORNER_BL
sw_m:   .byte CH_EDGE_T, CH_BLOCK, CH_EDGE_B
sw_r:   .byte CH_CORNER_TR, CH_EDGE_R, CH_CORNER_BR

; draw_test: rows 3-18 in the ROM's lower case set, each on its own
; background (list_test): " AaAa...Aa" in the 16 colours, the strip, the
; row's number
draw_test:
        lda #0
        sta ci
@r:     lda ci
        clc
        adc #SW_ROW
        tax
        ldy #0
        jsr at
        lda #$20                ; (a space: the row's background)
        jsr putc
        lda #0
        sta k
:       lda k
        sta pcol
        lda #$41                ; "A"
        jsr putc
        lda #$01                ; "a"
        jsr putc
        inc k
        lda k
        cmp #16
        bcc :-
        lda #$20
        ldx #5                  ; (the strip: draw_strip)
        jsr fill
        ldx ci                  ; the number, in black or white, whichever
        jsr luma                ;  shows
        ldx #1
        cmp #128
        bcc :+
        ldx #0
:       stx pcol
        ldx ci
        lda hexr,x
        jsr putc
        lda #$20
        jsr putc
        inc ci
        lda ci
        cmp #16
        bcc @r
        ; (on)
; draw_strip: TEST's strip, columns 34-37: the colours sorted by their
; brightness (luma), darkest at the top
draw_strip:
        ldx #15                 ; the brightness of each
:       jsr luma
        sta lum,x
        txa
        sta sorted,x
        dex
        bpl :-
        ldx #0                  ; sorted by it (insertion)
@o:     inx
        cpx #16
        bcs @drawn
        stx k
        ldy sorted,x
        lda lum,y
        sta tmp
        sty ci
@i:     ldy sorted-1,x
        lda lum,y
        cmp tmp
        bcc @put
        beq @put
        tya
        sta sorted,x
        dex
        bne @i
@put:   lda ci
        sta sorted,x
        ldx k
        bne @o
@drawn: lda test
        beq @r
        ldx #0
@s:     stx k
        txa
        clc
        adc #SW_ROW
        tax
        ldy #34
        jsr at
        ldx k
        lda sorted,x
        sta pcol
        lda #$A0                ; (reversed spaces: all the colour)
        ldx #4
        jsr fill
        ldx k
        inx
        cpx #16
        bcc @s
@r:     rts

; luma: X a colour -> A its brightness, (2 R + 5 G + B) / 8 (X kept)
luma:   stx ltmp
        txa
        asl a
        adc ltmp
        tay                     ; Y its place in pal
        lda #0
        sta lh
        lda pal,y               ; 2 R
        asl a
        rol lh
        sta ll
        lda pal+1,y             ; 5 G
        sta lt
        ldx #5
:       lda ll
        clc
        adc lt
        sta ll
        bcc :+
        inc lh
:       dex
        bne :--
        lda ll                  ; B
        clc
        adc pal+2,y
        sta ll
        bcc :+
        inc lh
:       lda lh                  ; / 8
        lsr a
        ror ll
        lsr a
        ror ll
        lsr a
        ror ll
        lda ll
        ldx ltmp
        rts

; draw_editor: rows 19-22: the chosen colour, R G B
draw_editor:
        ldx #COL_ROW
        ldy #0
        jsr at
        lda #CH_BLOCK
        jsr putc
        lda #<txt_colour
        ldy #>txt_colour
        jsr puts
        lda sel                 ; its number, two digits
        ldx #CH_0
        cmp #10
        bcc :+
        sbc #10
        inx
:       pha
        txa
        jsr putc
        pla
        ora #CH_0
        jsr putc
        lda #CH_BLOCK
        jsr putc
        jsr putc
        lda sel
        asl a
        asl a
        asl a
        tax
        ldy #0
:       lda names,x
        sty tmp
        jsr putc
        inx
        ldy tmp
        iny
        cpy #8
        bcc :-
        lda #CH_BLOCK
        jsr putc
        jsr putc
        lda #$A3                ; "#"
        jsr putc
        lda sel
        asl a
        adc sel
        sta k
        tax
        lda pal,x
        jsr put_hex
        ldx k
        lda pal+1,x
        jsr put_hex
        ldx k
        lda pal+2,x
        jsr put_hex
        lda #CH_BLOCK
        jsr putc
        jsr putc
        lda #<txt_luma
        ldy #>txt_luma
        jsr puts
        ldx sel
        jsr luma
        jsr put_dec
        lda #CH_BLOCK
        jsr putc
        lda #0                  ; R G B
        sta k
@ch:    lda k
        clc
        adc #CH_ROW
        tax
        ldy #0
        jsr at
        lda #CH_BLOCK
        jsr putc
        lda k
        cmp chan
        bne :+
        lda #COL_SEL
        sta pcol
:       ldx k
        lda rgb_ch,x
        jsr putc
        lda #COL_PAPER
        sta pcol
        lda #CH_BLOCK
        jsr putc
        lda #COL_BTN
        sta pcol
        lda #CH_MINUS
        jsr putc
        lda #COL_PAPER
        sta pcol
        lda #CH_BLOCK
        jsr putc
        lda sel                 ; the value
        asl a
        adc sel
        adc k
        tax
        lda pal,x
        sta v
        lsr a                   ; the bar: v / 16 cells full, a thumb,
        lsr a                   ;  the rest a line
        lsr a
        lsr a
        sta tmp2
        ldx #0
@tr:    stx ci
        ldy #COL_BTN
        lda k
        cmp chan
        bne :+
        ldy #COL_SEL
:       sty pcol
        cpx tmp2
        bcc @full
        beq @thumb
        lda #COL_PAPER
        sta pcol
        lda #CH_HLINE
        bne @put
@thumb: lda #CH_SB_THUMB
        bne @put
@full:  lda #CH_BLOCK
@put:   jsr putc
        ldx ci
        inx
        cpx #16
        bcc @tr
        lda #COL_PAPER
        sta pcol
        lda #CH_BLOCK
        jsr putc
        lda #COL_BTN
        sta pcol
        lda #CH_PLUS
        jsr putc
        lda #COL_PAPER
        sta pcol
        lda #CH_BLOCK
        jsr putc
        lda v
        jsr put_dec
        lda #CH_BLOCK
        jsr putc
        lda #$A3                ; "#"
        jsr putc
        lda v
        jsr put_hex
        inc k
        lda k
        cmp #3
        bcs :+
        jmp @ch
:       rts

rgb_ch: fcode "RGB"

; draw_preset: row 23: PRESET and its button (the preset's name, CUSTOM
; when none)
draw_preset:
        ldx #PR_ROW
        ldy #1
        jsr at
        lda #<txt_preset
        ldy #>txt_preset
        jsr puts
        ldx #PR_ROW
        ldy #PR_COL
        jsr at
        lda #COL_BTN
        sta pcol
        lda #CH_BLOCK
        jsr putc
        ldx preset
        bpl :+
        ldx #NPRE               ; (the name after the presets': CUSTOM)
:       lda prn_lo,x
        ldy prn_hi,x
        jsr puts
        lda dp
        sec
        sbc #<(SCREEN+PR_ROW*40+PR_COL)
        sta tmp
        lda #PR_W
        sec
        sbc tmp
        beq :+
        tax
        lda #CH_BLOCK
        jsr fill
:       ldx #PR_ROW
        ldy #PR_COL+PR_W+2
        jsr at
        lda #<txt_phint
        ldy #>txt_phint
        jmp puts

; draw_status: the status line
draw_status:
        ldx #STA_ROW
        ldy #0
        jsr at
        lda #COL_BTN
        sta pcol
        lda #CH_BLOCK
        ldx #40
        jsr fill
        ldx #STA_ROW
        ldy #1
        jsr at
        lda #COL_BTN
        sta pcol
        ldx status
        cpx #ST_ULT
        bne :+
        lda #<txt_ult           ; "ULTIMATE: " and its status text
        ldy #>txt_ult
        jsr puts
        ldx #0
@u:     cpx uci_sn
        bcs @r
        cpx #28
        bcs @r
        lda uci_st,x
        jsr scr_rev
        stx ci
        jsr putc
        ldx ci
        inx
        bne @u
:       lda st_lo,x
        ldy st_hi,x
        jmp puts
@r:     rts

; scr_rev: PETSCII (ASCII) to a font code
scr_rev:
        cmp #$40
        bcc :+
        and #$1F
        ora #$80
        rts
:       ora #$80
        rts

; ---------------------------------------------------------------------------

        .segment "HICODE"
        .include "uci.inc"
PB_BUF = dat
PB_NOSEND = 1                   ; (PALETTE sends through uci.inc)
        .include "palboot.inc"
        .segment "CODE"
        .include "ports.inc"
PU_MODE = PU_HYBRID
        .segment "HICODE"
        .include "popup.inc"
        .segment "HICODE"
        .include "raster.inc"
        .segment "CODE"

; the display lists: plain (the KERNAL's IRQ below the text), and TEST's:
; rows 3-18 in the ROM's lower case set, row 3 + i on colour i (each
; set at the line above its row: row 2 is blank, so is the line after
; row 18 in chars14_mac's paper)
        .segment "RODATA"
list_norm:
        RS_WAIT 251
        RS_KERNAL
        RS_END
list_test:
        RS_WAIT TEST_LINE - 6
        RS_POKE VIC_MEMSETUP, ROM_LC_MEM
        .repeat 16, i
        RS_WAIT TEST_LINE + 8*i
        RS_POKE VIC_BG0, i
        .endrepeat
        RS_WAIT TEST_LINE + 8*16
        RS_POKE VIC_BG0, COL_INK
        RS_POKE VIC_MEMSETUP, FONT_MEM
        RS_WAIT 251
        RS_KERNAL
        RS_END

; ---------------------------------------------------------------------------
; Texts and tables

txt_title:  fcode "PALETTE  V", PAL_VERSION, " "
            .byte 0
txt_colour: fcode "COLOUR "
            .byte 0
txt_luma:   fcode "LUMA "
            .byte 0
txt_preset: fcode "PRESET"
            .byte 0
txt_phint:  fcode "P: NEXT"
            .byte 0
txt_ult:    fcode "ULTIMATE: "
            .byte 0
txt_st0:    fcode "ULTIMATE 64: CHANGES SHOW AT ONCE"
            .byte 0
txt_st1:    fcode "NEEDS ULTIMATE 64 FIRMWARE 3.15"
            .byte 0
txt_st2:    fcode "SAVED PALETTE.DAT"
            .byte 0
txt_st3:    fcode "LOADED PALETTE.DAT"
            .byte 0
txt_st4:    fcode "APPLIED"
            .byte 0
txt_st5:    fcode "AS IT WAS AT THE START"
            .byte 0
txt_st6:    fcode "PALETTE.DAT IS NOT A PALETTE"
            .byte 0
txt_st9:    fcode "LIVE OFF: APPLY SENDS IT"
            .byte 0
txt_nodrv:  fcode "NO DRIVE"
            .byte 0
txt_nodrv_n = * - txt_nodrv - 1
st_lo:  .byte <txt_st0, <txt_st1, <txt_st2, <txt_st3, <txt_st4, <txt_st5
        .byte <txt_st6, <stbuf, 0, <txt_st9
st_hi:  .byte >txt_st0, >txt_st1, >txt_st2, >txt_st3, >txt_st4, >txt_st5
        .byte >txt_st6, >stbuf, 0, >txt_st9

row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrepeat
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrepeat
hexd:   fcode "0123456789ABCDEF"
hexr:   .byte "0123456789", $41, $42, $43, $44, $45, $46 ; (the ROM's codes)

c_scr:  .byte "S0:PALETTE.DAT"
c_scr_n = * - c_scr

; the C64's names for its colours (as common/swatch.inc's)
.macro cname str
        .repeat 8, i
          .if i < .strlen(str)
        .byte (.strat(str, i) & $3F) | $80
          .else
        .byte CH_BLOCK
          .endif
        .endrepeat
.endmacro
names:  cname "BLACK"
        cname "WHITE"
        cname "RED"
        cname "CYAN"
        cname "PURPLE"
        cname "GREEN"
        cname "BLUE"
        cname "YELLOW"
        cname "ORANGE"
        cname "BROWN"
        cname "LT.RED"
        cname "DK.GREY"
        cname "GREY"
        cname "LT.GREEN"
        cname "LT.BLUE"
        cname "LT.GREY"

; the menu (popup.inc's form) and its keys
menu:   .byte 7, 11
        fcode "APPLY    A"
        .byte 0
        fcode "LIVE     I"
        .byte 0
        fcode "SAVE     S"
        .byte 0
        fcode "LOAD     L"
        .byte 0
        fcode "RESET    R"
        .byte 0
        fcode "TEST     T"
        .byte 0
        fcode "QUIT     Q"
        .byte 0
mn_keys: .byte 'A', 'I', 'S', 'L', 'R', 'T', 'Q'

; the presets: their names (the select control's list, then CUSTOM) and
; colours, R G B 0-15
pr_menu: .byte NPRE, PR_W
pn0:    fcode "U64"
        .byte 0
pn1:    fcode "PEPTO"
        .byte 0
pn2:    fcode "COLODORE"
        .byte 0
pn3:    fcode "VICE"
        .byte 0
pn4:    fcode "C64HQ"
        .byte 0
pn5:    fcode "COMMUNITY"
        .byte 0
pn6:    fcode "GREYS"
        .byte 0
pn7:    fcode "CUSTOM"
        .byte 0
prn_lo: .byte <pn0, <pn1, <pn2, <pn3, <pn4, <pn5, <pn6, <pn7
prn_hi: .byte >pn0, >pn1, >pn2, >pn3, >pn4, >pn5, >pn6, >pn7
pre_lo: .byte <p_u64, <p_pepto, <p_colodore, <p_vice, <p_c64hq, <p_comm, <p_grey
pre_hi: .byte >p_u64, >p_pepto, >p_colodore, >p_vice, >p_c64hq, >p_comm, >p_grey

.macro rgb c
        .byte ^(c), >(c), <(c)
.endmacro
; the Ultimate 64's own (1541ultimate software/u64/u64_config.cc,
; default_colors), the firmware's when no palette file is chosen
p_u64:  rgb $000000
        rgb $F7F7F7
        rgb $8D2F34
        rgb $6AD4CD
        rgb $9835A4
        rgb $4CB442
        rgb $2C29B1
        rgb $EFEF5D
        rgb $984E20
        rgb $5B3800
        rgb $D1676D
        rgb $4A4A4A
        rgb $7B7B7B
        rgb $9FEF93
        rgb $6D6AEF
        rgb $B2B2B2
; VICE's palette files (vice/data/C64/*.vpl): pepto-pal, colodore, vice,
; c64hq, community-colors
p_pepto: rgb $000000
        rgb $FFFFFF
        rgb $68372B
        rgb $70A4B2
        rgb $6F3D86
        rgb $588D43
        rgb $352879
        rgb $B8C76F
        rgb $6F4F25
        rgb $433900
        rgb $9A6759
        rgb $444444
        rgb $6C6C6C
        rgb $9AD284
        rgb $6C5EB5
        rgb $959595
p_colodore: rgb $000000
        rgb $FFFFFF
        rgb $96282E
        rgb $5BD6CE
        rgb $9F2DAD
        rgb $41B936
        rgb $2724C4
        rgb $EFF347
        rgb $9F4815
        rgb $5E3500
        rgb $DA5F66
        rgb $474747
        rgb $787878
        rgb $91FF84
        rgb $6864FF
        rgb $AEAEAE
p_vice: rgb $000000
        rgb $FDFEFC
        rgb $BE1A24
        rgb $30E6C6
        rgb $B41AE2
        rgb $1FD21E
        rgb $211BAE
        rgb $DFF60A
        rgb $B84104
        rgb $6A3304
        rgb $FE4A57
        rgb $424540
        rgb $70746F
        rgb $59FE59
        rgb $5F53FE
        rgb $A4A7A2
p_c64hq: rgb $0A0A0A
        rgb $FFF8FF
        rgb $851F02
        rgb $65CDA8
        rgb $A73B9F
        rgb $4DAB19
        rgb $1A0C92
        rgb $EBE353
        rgb $A94B02
        rgb $441E00
        rgb $D28074
        rgb $464646
        rgb $8B8B8B
        rgb $8EF68E
        rgb $4D91D1
        rgb $BABABA
p_comm: rgb $000000
        rgb $FFFFFF
        rgb $AF2A29
        rgb $62D8CC
        rgb $B03FB6
        rgb $4AC64A
        rgb $3739C4
        rgb $E4ED4E
        rgb $B6591C
        rgb $683808
        rgb $EA746C
        rgb $4D4D4D
        rgb $848484
        rgb $A6FA9E
        rgb $707CE6
        rgb $B6B6B5
; ours: each colour a grey of the U64's own colour's brightness, to judge
; what shows on a monochrome screen (and contrast without hue)
.macro grey c
        .byte (2 * ^(c) + 5 * >(c) + <(c)) / 8, (2 * ^(c) + 5 * >(c) + <(c)) / 8, (2 * ^(c) + 5 * >(c) + <(c)) / 8
.endmacro
p_grey: grey $000000
        grey $F7F7F7
        grey $8D2F34
        grey $6AD4CD
        grey $9835A4
        grey $4CB442
        grey $2C29B1
        grey $EFEF5D
        grey $984E20
        grey $5B3800
        grey $D1676D
        grey $4A4A4A
        grey $7B7B7B
        grey $9FEF93
        grey $6D6AEF
        grey $B2B2B2

; ---------------------------------------------------------------------------
; The font, where the VIC sees RAM (palette.cfg)

        .segment "FONT"
font:   .incbin "chars14_mac.bin", 0, $7C0
FONT_MEM = <($10 | ((font >> 10) & $0E))   ; $D018: the screen, the font

; ---------------------------------------------------------------------------

        .segment "BSS"
drive:   .res 1                 ; the drive we came from
cap:     .res 1                 ; 1: the Ultimate sets the palette
live:    .res 1                 ; 1: each change sent at once (LIVE)
test:    .res 1                 ; 1: the test picture (TEST)
sel:     .res 1                 ; the chosen colour
chan:    .res 1                 ;  its channel: 0 R, 1 G, 2 B
preset:  .res 1                 ; the preset shown ($FF: none, CUSTOM)
preset0: .res 1                 ;  at the start (RESET)
dirty:   .res 1                 ; to send: 1 the chosen colour, 2 all
status:  .res 1                 ; what the status line says (ST_...)
drag:    .res 1                 ; 0: the bar dragged; $FF not
rep:     .res 1                 ; - or + held: the step (0 none)
rep_t:   .res 1                 ;  frames to the next
press:   .res 1                 ; the buttons gone down this frame
mb_prev: .res 1                 ; the buttons as last seen
pcol:    .res 1                 ; the colour drawn (puts, putc)
tmp:     .res 1
tmp2:    .res 1
v:       .res 1
k:       .res 1
ci:      .res 1
sr:      .res 1
sc:      .res 1
bi:      .res 1                 ; (draw_bar)
by:      .res 1
bcol:    .res 1
kf:      .res 1
mn_a:    .res 1                 ; (mn_begin, mn_end)
mn_x:    .res 1
mn_y:    .res 1
mn_t:    .res 1
pc_t:    .res 1                 ; (ports.inc)
pc_w:    .res 1
ltmp:    .res 1                 ; (luma)
ll:      .res 1
lh:      .res 1
lt:      .res 1
bar_key: .res 40                ; the key of each cell of the bar
pal:     .res 48                ; the palette: R G B of each colour
pal0:    .res 48                ;  at the start (RESET)
lum:     .res 16                ; (draw_strip) the brightness of each
sorted:  .res 16                ;  the colours, darkest first
cmdb:    .res 50                ; a command to the Ultimate
dat:     .res PB_LEN            ; PALETTE.DAT (palboot.inc)
stbuf:   .res 40                ; the drive's answer
