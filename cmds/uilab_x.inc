; ===========================================================================
; uilab_x.inc - UILAB's switches for comparing its experiments, and the
; like buttons (docs/GUI.md, Experiments; UILAB 0.17). In the title bar,
; after the title, small buttons (GUI.md: no padding, a blank between):
;
;   X UILAB  V0.17 = TURBO REU ===  H X ? !  @
;
;   TURBO (T)  the U64's turbo off and on (common/turbo.inc): dimmed
;              where it cannot be switched (none, 0.27: it was hidden; on
;              a U64 whose turbo registers are off in its menu, 0.24): T
;              or a click says why;
;              the speed found is put back on
;              quitting. Switching it sets REU's default: in turbo the
;              CPU's paths (the REU moves a byte a 1 MHz cycle whatever the
;              CPU's speed, so a 48 MHz CPU copies a screen faster), at
;              1 MHz the REU's
;   REU (R)    the transitions' slides and the drag's rows by the REU's DMA
;              (fx.inc's fx_ru) or by the CPU: only shown with a REU whose
;              pages fx.inc found
;   the like buttons (C= + 1-4; with FEEDBACK): a heart (like), a cross
;              (don't), ? (unclear), ! (more of this): each sends a
;              feedback record at once, no typing (feedback.inc's
;              fb_text: FBLINE, as the @ corner's): "LIKE: FX ZOOM 400
;              MS, ACCEL 7, SKIN GUI64, MENUS HYBRID, TURBO OFF, REU ON,
;              DECEL 0"; the status line then says SENT: or NOT SENT:
;              Their tooltips (0.24; the user: "ADD SOME HELP/TOOLTIPS TO
;              LIKE/DISLIKE BUTTONS YOU PUT IN THE HEADER"): the pointer
;              resting on one (and on the @) says on the status line what
;              it does (lab_hover)
;
;
; Toggle buttons (BARS, row 22; docs/GUI.md, Toggle buttons; UILAB 0.27,
; the user: "do the UILAB suggestion"): TURBO MOVE WRAP GRID, each one
; button lit (COL_ON) when on, its key letter yellow when off; a click or
; its key (T, M, W, G) flips it and the status line says "MOVE: OFF".
; TURBO is the title bar's, greyed (the word on the paper) where there
; is none (a plain C64, VICE) or it is off in the U64's menu: then the
; status line says why. MOVE the bars moving or still, WRAP the list
; round at its ends, GRID the meters' empty rows striped. The focus ring
; (CRSR left/right, RETURN or SPACE flips): the focused button's padding
; cyan with a line down each side, |TURBO|. Tooltips on them (lab_hover).
;
; DECEL (a slider on FX): the pointer's small moves scaled down, (16 - n)
; / 16 of the first DC_T counts of a frame's move, the rest as it is (so
; a fast move is as before); the fractions kept (dc_acc), so slow moves
; are finer than a pixel a count but none is lost.
; ===========================================================================

DC_T     = 4                    ; the counts a frame that DECEL slows
LK_HEART = $E0                  ; chars14_mac's spare codes (docs/FONT.md)
LK_NOPE  = $E1
TB_COL   = 16                   ; TURBO's blank before it (17-21)
RU_COL   = 22                   ; REU's (23-25)
LK_COL   = 30                   ; the like buttons: 31, 33, 35, 37

        .segment "HICODE"
        .include "turbo.inc"

; lab_init: at the start: the heart and the cross into chars14_mac (at
; FONT_RAM), the speed found, the REU's default
lab_init:
        lda #COL_EDIT           ; the colour fields' (col_apply)
        sta st_col
        lda #COL_POINTER        ;  the pointer's: the system's, if set
        jsr prefs_ptr
        sta val+PTR_ITEM
        ldx #15
:       lda lk_glyphs,x
        sta FONT_RAM + LK_HEART*8,x
        dex
        bpl :-
        lda fx_ru               ; (fx_reu: 1 when its pages were found)
        sta reu_have
        jsr tb_find
        sta tb_orig
        lda #0
        rol a
        bne :+
        txa                     ; (X 1: a U64, its turbo registers off in
        asl a                   ;  its menu: 2, the button dimmed; 0.24)
:       sta tb_have
        lda tb_orig             ; on when it was found fast
        beq :+
        lda #1
:       sta tb_on
        lda #1                  ; the toggles: MOVE on, the others off
        sta tg_val+TG_MOVE
        lsr a
        sta tg_val+TG_WRAP
        sta tg_val+TG_GRID
        sta tg_f
; reu_dflt: REU on at 1 MHz (where there is one), off in turbo
reu_dflt:
        lda tb_on
        eor #1
        and reu_have
        sta fx_ru
        rts

; ---------------------------------------------------------------------------
; The colour fields (CONTROLS: BORDER, POINTER, STATUS; common/swatch.inc):
; UILAB's own colours, shown live while the chooser is open

; col_xy: item X's field: X its row, Y its column (Y = item * 8 in tmp9)
col_xy: txa
        jsr item_y
        sty tmp9
        lda items+I_COL,y
        clc
        adc items+I_W,y
        sec
        sbc #SW_FW
        pha
        lda items+I_ROW,y
        tax
        pla
        tay
        rts

; col_draw: item X's field (from draw_item: lit when focused; keeps X)
col_draw:
        stx tmp8
        jsr col_xy
        lda tmp8
        cmp focus               ; (carry set: lit)
        beq :+
        clc
:       php
        stx tmp4
        ldx tmp8
        lda val,x
        ldx tmp4
        plp
        jsr sw_draw
        ldx tmp8
        rts

; col_act: item X's chooser; chosen: "BORDER: LT.BLUE", used
col_act:
        stx sl_i
        jsr col_xy
        sty tmp3
        ldy tmp9
        lda items+I_ACT,y
        sta col_w
        txa
        ldx sl_i
        pha
        lda val,x
        sta tmp4
        pla
        tax
        lda tmp4
        ldy tmp3
        jsr sw_choose
        ldx sl_i
        bcs @can
        sta val,x
        pha
        jsr draw_item
        lda #<txt_colon
        ldx #>txt_colon
        ldy tmp9
        jsr status_lbl
        pla
        asl a                   ; its name
        asl a
        asl a
        tax
:       lda sw_names,x
        jsr putc
        inx
        txa
        and #7
        bne :-
        rts
@can:   jsr draw_item           ; (col_apply has put it back)
        lda #<txt_cancel
        ldx #>txt_cancel
        ldy tmp9
        jmp status_lbl

; col_set: item X's value used (DEFAULT; keeps X)
col_set:
        txa
        pha
        jsr item_y
        lda items+I_ACT,y
        sta col_w
        lda val,x
        jsr col_apply
        pla
        tax
        rts

; col_apply: colour A to col_w's: 0 the border, 1 the pointer, 2 the
; status line (SW_HOOK)
col_apply:
        ldx col_w
        bne :+
        sta VIC_BORDER
        rts
:       dex
        bne :+
        sta VIC_SPRCOL
        rts
:       sta st_col
        ldy #39
:       sta COLRAM + ROW_STATUS*40,y
        dey
        bpl :-
        rts

txt_colon: .byte ": ", 0

; tb_quit: the speed as UILAB found it
tb_quit:
        lda tb_have
        lsr a                   ; (1 only)
        bcc :+
        lda tb_orig
        sta TB_REG
:       rts

; lab_key: A a key: T TURBO, R REU, C= + 1-4 the like buttons; carry set
; when taken (else A kept)
lab_key:
        cmp #'T'
        beq tb_toggle
        cmp #'R'
        bne :+
        jmp reu_toggle
:
.ifdef FEEDBACK
        ldx #3
:       cmp lk_keys,x
        beq lk_go
        dex
        bpl :-
.endif
        clc
        rts

; lab_click: A the column clicked in the title bar; carry set when taken
lab_click:
        cmp #TB_COL+1
        bcc lc_no
        cmp #RU_COL+1
        bcs :+
        jmp tb_toggle           ; (dimmed: says why)
:       cmp #RU_COL+5
        bcs :+
        ldx reu_have
        bne reu_toggle
        beq lc_no
:
.ifdef FEEDBACK
        sbc #LK_COL+1           ; (carry set) the like buttons: 31-38
        bcc lc_no
        lsr a
        tax
        cpx #4
        bcs lc_no
lk_go:  jmp lk_send
.endif
lc_no:    clc
        rts

tb_toggle:
        lda tb_have
        cmp #1
        beq :++
        lda #<lk_t_tbmenu       ; off in the U64's menu: said so
        ldx #>lk_t_tbmenu
        bcs :+                  ; (2)
        lda #<lk_t_tbnone       ; none (0.27)
        ldx #>lk_t_tbnone
:       jsr status
        sec
        rts
:
        lda tb_on
        eor #1
        sta tb_on
        beq :+
        lda #15
:       sta TB_REG
        jsr reu_dflt            ; the effects' default for that speed
        ldx tb_on
        lda tb_txt,x
        jsr lab_sw
        lda reu_have            ; ", REU OFF"
        beq lab_r
        lda #(lk_t_creu-lk_t)
        jsr lk_ax
        jsr puts
        ldx fx_ru
        lda lk_onoff,x
        jsr lk_ax
        jsr puts
lab_r:  sec
        rts
reu_toggle:
        lda reu_have
        beq lab_r
        lda fx_ru
        eor #1
        sta fx_ru
        tax
        lda ru_txt,x
; lab_sw: switched: drawn again, the status line lk_t + A; carry set
lab_sw: pha
        lda focus
        pha
        jsr draw_all
        pla
        jsr set_focus
        pla
        jsr lk_ax
        jsr status
        sec
        rts

; lk_ax: A/X = lk_t + A (A: a text's offset, o_...)
lk_ax:  ldx #>lk_t
        clc
        adc #<lk_t
        bcc :+
        inx
:       rts

.ifdef FEEDBACK
; ---------------------------------------------------------------------------
; Tooltips (docs/GUI.md, Tooltips): the pointer resting LT_WAIT frames on
; a like button or the @ (from one to the next at once) shows what it
; does on the status line, the line as it was kept (lt_save) and put back
; when the pointer leaves; a button pressed or a key waiting puts it back
; first (so what they do writes over the line as before), and no tip
; then until the pointer moves. lab_hover: once a frame, after tick.
LT_WAIT = 25                    ; half a second
        .assert FB_COL = LK_COL+1+8, error, "lab_hover: the @ not after the like buttons"
lab_hover:
        lda in_p1               ; a button, a key: the line back
        and #MB_LEFT|MB_RIGHT
        ora NDX
        beq :+
        sta lt_blk
        bne lt_clear
:       lda mouse_on
        beq lt_r
        lda mdx                 ; moved: tips again
        ora mdy
        beq :+
        lda #0
        sta lt_blk
:       lda lt_blk
        bne lt_r
        jsr mouse_cell
        ldx #0                  ; X: the tip, 1-9 (0: none)
        lda mc_row
        bne @tg
        lda mc_col
        sec
        sbc #LK_COL+1           ; 31, 33, 35, 37, 39: 0, 2, 4, 6, 8
        bcc @at
        lsr a
        bcs @at                 ; (a blank between)
        cmp #5
        bcs @at
        tax
        inx
        bne @at
@tg:    jsr tg_at               ; BARS' toggles: 6-9
        ldx #0
        bcs @at
        adc #6
        tax
@at:    cpx lt_on
        beq lt_r                ; (shown)
        txa
        beq @none
        lda lt_on
        bne lt_show             ; a tip shown: the next at once
        cpx lt_cand
        beq :+
        stx lt_cand
        lda #LT_WAIT
        sta lt_t
        rts
:       dec lt_t
        bne lt_r
        beq lt_show
@none:  stx lt_cand
; lt_clear: the status line back as it was before the tip
lt_clear:
        lda lt_on
        beq lt_r
        ldx #39
:       lda lt_save,x
        sta SCREEN+ROW_STATUS*40,x
        lda lt_save+40,x
        sta COLRAM+ROW_STATUS*40,x
        dex
        bpl :-
        lda #0
        sta lt_on
lt_r:   rts
; lt_show: tip X (1-9) on the status line (the line kept first)
lt_show:
        lda lt_on
        bne :++
        ldy #39
:       lda SCREEN+ROW_STATUS*40,y
        sta lt_save,y
        lda COLRAM+ROW_STATUS*40,y
        sta lt_save+40,y
        dey
        bpl :-
:       stx lt_on
        lda lt_lo-1,x
        pha
        lda lt_hi-1,x
        tax
        pla
        jmp status

lt_lo:  .byte <lt_t1, <lt_t2, <lt_t3, <lt_t4, <lt_t5, <lt_t6, <lt_t7, <lt_t8, <lt_t9
lt_hi:  .byte >lt_t1, >lt_t2, >lt_t3, >lt_t4, >lt_t5, >lt_t6, >lt_t7, >lt_t8, >lt_t9
lt_t1:  .byte "LIKE: SENDS A THUMBS UP (C= + 1)", 0
lt_t2:  .byte "DISLIKE: SENDS A THUMBS DOWN (C= + 2)", 0
lt_t3:  .byte "UNCLEAR: SENDS I DON'T GET IT (C= + 3)", 0
lt_t4:  .byte "MORE OF THIS: SENDS A WISH (C= + 4)", 0
lt_t5:  .byte "FEEDBACK: TYPE A NOTE, A BUG (C= + B)", 0
lt_t6:  .byte "TURBO: THE U64'S FAST CPU (T)", 0
lt_t7:  .byte "MOVE: THE BARS MOVE OR STAND STILL (M)", 0
lt_t8:  .byte "WRAP: THE LIST GOES ROUND (W)", 0
lt_t9:  .byte "GRID: STRIPES ON THE LEVELS (G)", 0
.endif

; lab_bar: the title bar's buttons (draw_all, after the title)
lab_bar:
        ldy #TB_COL
        ldx tb_on
        lda tb_have
        cmp #1
        beq :+
        ldx #2                  ; dimmed: none (0.27: drawn so, it was
:       lda #(lk_t_turbo-lk_t)  ;  hidden), or off in the U64's menu
        jsr lb_btn
        lda reu_have
        beq :+
        ldy #RU_COL
        ldx fx_ru
        lda #(lk_t_reu-lk_t)
        jsr lb_btn
:
.ifdef FEEDBACK
        ldx #0
        ldy #LK_COL
        jsr at
        ldx #0
:       lda skin+SK_COL_TITLE   ; a blank, the icon
        sta pcol
        lda #CH_BLOCK
        jsr putc
        lda #COL_BTN
        sta pcol
        lda lk_icon,x
        cpx #2
        bcs @c
        txa                     ; (the first two: the skin's)
        adc #SK_HEART
        stx tmp
        tax
        lda skin,x
        ldx tmp
@c:     jsr putc
        inx
        cpx #4
        bne :-
        lda skin+SK_COL_TITLE
        sta pcol
        lda #CH_BLOCK
        jmp putc
.else
        rts
.endif

; lb_btn: a small button in the title bar: a blank at column Y, the word
; at lk_t + A (ASCII), a blank; X 1: lit (COL_ON), 2: dimmed (COL_FRAME),
; else its first letter in the key colour
lb_btn: stx tmp5
        pha
        ldx #0
        jsr at
        lda skin+SK_COL_TITLE
        sta pcol
        lda #CH_BLOCK
        jsr putc
        lda #COL_BTN
        ldx tmp5
        beq :+
        lda #COL_ON
        dex
        beq :+
        lda #COL_FRAME          ; (X 2: dimmed)
:       sta pcol
        pla
        jsr lk_ax
        jsr puts
        lda skin+SK_COL_TITLE
        sta pcol
        lda #CH_BLOCK
        jsr putc
        lda tmp5
        bne :+
        lda #COL_KEY
        ldy #1
        sta (cp),y
:       rts

;---------------------------------------------------------------------------
; Toggle buttons (BARS; above)

; bars_key: BARS' keys: the toggles, CRSR up/down the list
bars_key:
        jsr tg_key
        bcs @r
        cmp #KEY_DOWN
        bne :+
        jmp list_down
:       cmp #KEY_UP
        bne @r
        jmp list_up
@r:     rts

; tg_draw: the row; each lit (COL_ON), off (COL_BTN, its key yellow) or
; greyed (COL_PAPER: the word alone); the focused one's padding cyan with its lines
tg_draw:
        ldx #TG_N-1
@b:     stx tmp5
        ldy tg_col,x
        ldx #TG_ROW
        jsr at
        ldx tmp5
        jsr tg_colr
        sta tmp6
        ldx #SK_EDGE_L
        jsr @pad
        ldx tmp5
        lda tg_lbl_lo,x
        pha
        lda tg_lbl_hi,x
        tax
        pla
        jsr puts
        ldx #SK_EDGE_R
        jsr @pad
        lda tmp6                ; off: the key's letter
        cmp #COL_BTN
        bne :+
        lda #COL_KEY
        ldy #1
        sta (cp),y
:       ldx tmp5
        dex
        bpl @b
        rts
; @pad: a padding cell: blank, or (focused) skin+X in COL_SEL; pcol: the
; button's colour after it
@pad:   lda tmp5
        cmp tg_f
        bne :+
        lda #COL_SEL
        sta pcol
        lda skin,x              ; (never 0)
        bne :++
:       lda tmp6
        sta pcol
        lda #CH_BLOCK
:       jsr putc
        lda tmp6
        sta pcol
        rts

; tg_colr: A = toggle X's colour (keeps X)
tg_colr:
        txa
        bne @v
        lda tb_have
        cmp #1
        beq :+
        lda #COL_PAPER          ; (greyed: no button, as BOXES')
        rts
:       lda tb_on
        .byte $2C               ; (skips the next)
@v:     lda tg_val,x
        beq :+
        lda #COL_ON
        rts
:       lda #COL_BTN
        rts

; tg_at: the toggle under the pointer (BARS, mc_row, mc_col): carry
; clear, A it; carry set: none
tg_at:  lda tab
        cmp #1
        bne @no
        lda mc_row
        cmp #TG_ROW
        bne @no
        ldx #TG_N-1
:       lda mc_col
        sec
        sbc tg_col,x
        bcc @n
        cmp tg_w,x
        bcc @y
@n:     dex
        bpl :-
@no:    sec
        rts
@y:     txa
        clc
        rts

; tg_key: BARS' keys: CRSR left/right the ring, RETURN or SPACE flips the
; one in it, M W G theirs (T: lab_key's); carry set when taken (else A
; kept)
tg_key: ldx tg_f
        cmp #KEY_RIGHT
        beq @r
        cmp #KEY_LEFT
        beq @l
        cmp #KEY_RET
        beq @do
        cmp #' '
        beq @do
        ldx #TG_N-1
:       cmp tg_keys,x
        beq @do
        dex
        bne :-                  ; (0, TURBO: T, taken before)
        clc
        rts
@r:     inx
        cpx #TG_N
        bcc @f
        ldx #0
        beq @f
@l:     dex
        bpl @f
        ldx #TG_N-1
@f:     stx tg_f
        jsr tg_draw
        sec
        rts
@do:    txa
        jsr tg_flip
        sec
        rts

; tg_flip: toggle A flipped (it takes the ring): drawn, "MOVE: ON" on the
; status line; TURBO by tb_toggle. Carry clear (a click's: no quit)
tg_flip:
        sta tg_f
        tax
        bne :+
        jsr tb_toggle           ; (draws all when switched)
        jsr tg_draw
        clc
        rts
:       lda tg_val,x
        eor #1
        sta tg_val,x
        pha
        jsr tg_draw
        jsr levels_draw         ; (GRID)
        ldx tg_f
        lda tg_lbl_lo,x
        pha
        lda tg_lbl_hi,x
        tax
        pla
        jsr status
        pla
        beq :+
        lda #<txt_on
        ldx #>txt_on
        bne :++
:       lda #<txt_off
        ldx #>txt_off
:       jsr puts
        clc
        rts

; tg_grid: A = an empty meter cell's colour at row tmp6: COL_BTN; GRID:
; every other row COL_FRAME
tg_grid:
        lda tg_val+TG_GRID
        beq :+
        lda tmp6
        lsr a
        bcc :+
        lda #COL_FRAME
        rts
:       lda #COL_BTN
        rts

; tg_wdn, tg_wup: the list at its end, CRSR down or up: WRAP: round
tg_wdn: ldx #0
        .byte $2C
tg_wup: ldx #TOP_MAX
        lda tg_val+TG_WRAP
        beq :+
        stx top
        jmp list_draw
:       rts

tg_col:    .byte 1, 9, 16, 23   ; " TURBO " " MOVE " " WRAP " " GRID ",
tg_w:      .byte 7, 6, 6, 6     ;  a paper cell between
tg_keys:   .byte 'T', 'M', 'W', 'G'
tg_lbl_lo: .byte <tg_l0, <tg_l1, <tg_l2, <tg_l3
tg_lbl_hi: .byte >tg_l0, >tg_l1, >tg_l2, >tg_l3
tg_l0:     .byte "TURBO", 0
tg_l1:     .byte "MOVE", 0
tg_l2:     .byte "WRAP", 0
tg_l3:     .byte "GRID", 0

; decel: A a frame's move (signed), X the axis (0, 2; kept): DECEL's
; (val+DEC_ITEM, n) scaling: (16 - n) / 16 of the first DC_T counts, in
; sixteenths, the rest as it is; the sixteenths left over kept in dc_acc
decel:  ldy val+DEC_ITEM
        bne :+
        rts
:       sty dc_k
        sta dc_d
        cmp #$80                ; |A|
        bcc :+
        eor #$FF
        adc #0                  ; (carry set: + 1)
:       ldy #0
        cmp #DC_T
        bcc :+
        sbc #DC_T               ; past DC_T: as it is
        tay
        lda #DC_T
:       sty dc_big
        tay                     ; Y = the counts slowed: * (16 - n)
        lda #16
        sec
        sbc dc_k
        sta dc_f
        lda #0
        cpy #0
        beq @p
:       clc
        adc dc_f
        dey
        bne :-
@p:     bit dc_d                ; the sign back
        bpl :+
        eor #$FF
        clc
        adc #1
        pha
        lda #0
        sec
        sbc dc_big
        sta dc_big
        pla
:       clc                     ; + the sixteenths kept: whole ones out
        adc dc_acc,x
        pha
        and #$0F
        sta dc_acc,x
        pla
        cmp #$80
        ror a
        cmp #$80
        ror a
        cmp #$80
        ror a
        cmp #$80
        ror a
        clc
        adc dc_big
        rts

.ifdef FEEDBACK
; lk_send: X the like button (0-3): the record's text made (the kind, the
; tab and its settings, the switches) and sent at once (fb_text, FBLINE);
; the status line: SENT: or NOT SENT: and the kind and the tab
lk_send:
        stx lk_k
        lda #0
        sta lk_n
        jsr lk_kind             ; "LIKE: "
        lda #(lk_t_colon-lk_t)
        jsr lk_lt
        jsr lk_tab              ; "FX"
        lda tab
        cmp #2                  ; DIALOG: its frame
        bne :+
        lda #(lk_t_frame-lk_t)
        jsr lk_lt
        ldy #FRAME_ITEM
        jsr lk_sel
:       lda tab
        cmp #4                  ; FX: the effect, its time, ACCEL
        bne @all
        lda #' '
        jsr lk_c
        ldy #FX_ITEM
        jsr lk_sel
        lda #' '
        jsr lk_c
        lda val+DUR_ITEM        ; (20 + 4 v) tens of ms
        asl a
        asl a
        adc #20
        jsr lk_num
        lda #(lk_t_ms-lk_t)
        jsr lk_lt
        lda val+ACC_ITEM
        jsr lk_num
@all:   lda #(lk_t_skin-lk_t)         ; ", SKIN GUI64, MENUS HYBRID"
        jsr lk_lt
        ldy #SKIN_ITEM
        jsr lk_sel
        lda #(lk_t_menus-lk_t)
        jsr lk_lt
        ldy #MODE_ITEM
        jsr lk_sel
        lda #(lk_t_cturbo-lk_t)       ; ", TURBO ON" (none: not there)
        jsr lk_lt
        lda tb_have
        beq :+
        ldx tb_on
        lda lk_onoff,x
        bne :++
:       lda #(lk_t_none-lk_t)
:       jsr lk_lt
        lda #(lk_t_creu-lk_t)         ; ", REU OFF"
        jsr lk_lt
        lda reu_have
        beq :+
        ldx fx_ru
        lda lk_onoff,x
        bne :++
:       lda #(lk_t_none-lk_t)
:       jsr lk_lt
        lda #(lk_t_decel-lk_t)        ; ", DECEL 0"
        jsr lk_lt
        lda val+DEC_ITEM
        jsr lk_num
        lda #0
        jsr lk_c
        lda #<lk_buf
        ldx #>lk_buf
        jsr fb_text             ; (carry set: sent or saved)
        lda #(lk_t_sent-lk_t)
        bcs :+
        lda #(lk_t_not-lk_t)
:       jsr lk_ax
        jsr status
        sty tmp5                ; "SENT: LIKE FX" (lk_buf again)
        lda #0
        sta lk_n
        jsr lk_kind
        lda #' '
        jsr lk_c
        jsr lk_tab
        lda #0
        jsr lk_c
        ldy tmp5
        lda #<lk_buf
        ldx #>lk_buf
        jsr puts
        sec
        rts

; lk_kind: "LIKE" ... at the end of lk_buf; lk_tab: the tab's name
lk_kind:
        ldx lk_k
        lda lk_kinds,x
        jmp lk_lt
lk_tab: ldx tab
        lda tab_lbl_hi,x
        tay
        lda tab_lbl_lo,x
        clc
        adc #3                  ; (past " 1 ")
        bcc lk_s
        iny
        bcs lk_s
lk_lt:  clc                     ; the text at lk_t + A
        adc #<lk_t
        ldy #>lk_t
        bcc lk_s
        iny
; lk_s: the ASCII text at A/Y (0 at the end) at the end of lk_buf
lk_s:   sta @r+1
        sty @r+2
        ldy #0
@r:     lda $FFFF,y
        beq :+
        jsr lk_c
        iny
        bne @r
:       rts
; lk_c: A at the end of lk_buf
lk_c:   ldx lk_n
        sta lk_buf,x
        cpx #LK_MAX
        bcs :+
        inc lk_n
:       rts

; lk_sel: item Y's choice (a select control), its name in PETSCII
lk_sel: tya
        tax
        jsr type_of             ; (Y = X * 8)
        lda items+I_ACT,y
        tay
        lda sel_lo,y
        sta pu_m
        lda sel_hi,y
        sta pu_m+1
        lda val,x
        jsr pu_item             ; A/X its name: screen codes, $80 +
        sta @r+1
        stx @r+2
        ldy #0
@r:     lda $FFFF,y
        beq :++
        and #$3F                ; -> PETSCII
        cmp #$20
        bcs :+
        ora #$40
:       jsr lk_c
        iny
        bne @r
:       rts

; lk_num: A (0-99) in digits
lk_num: ldx #0
:       cmp #10
        bcc :+
        sbc #10
        inx
        bne :-
:       pha
        txa
        beq :+
        ora #'0'
        jsr lk_c
:       pla
        ora #'0'
        jmp lk_c

lk_keys:  .byte $81, $95, $96, $97      ; C= + 1, 2, 3, 4 (GETIN)
lk_icon:  .byte 0, 0, '?' | $80, '!' | $80 ; (the first two: the skin's)
lk_kinds: .byte (lk_t_like-lk_t), (lk_t_nope-lk_t), (lk_t_what-lk_t), (lk_t_more-lk_t)
.endif

tb_txt:   .byte (lk_t_tboff-lk_t), (lk_t_tbon-lk_t)
ru_txt:   .byte (lk_t_ruoff-lk_t), (lk_t_ruon-lk_t)
lk_onoff: .byte (lk_t_off-lk_t), (lk_t_on-lk_t)

; the heart and the cross, in chars14_mac's way: set bits the paper, the
; ink where clear
lk_glyphs:
        .byte $FF, $93, $01, $01, $83, $C7, $EF, $FF   ; a heart
        .byte $FF, $99, $C3, $E7, $C3, $99, $FF, $FF   ; a cross

                                ; (o_...: offsets from lk_t)
lk_t:
lk_t_turbo: .byte "TURBO", 0
lk_t_reu:   .byte "REU", 0
lk_t_tbon:  .byte "TURBO: ON", 0
lk_t_tboff: .byte "TURBO: OFF, 1 MHZ", 0
lk_t_ruon:  .byte "REU: ON, THE EFFECTS BY DMA", 0
lk_t_ruoff: .byte "REU: OFF, THE EFFECTS BY THE CPU", 0
lk_t_creu:  .byte ", REU ", 0
lk_t_cturbo: .byte ", TURBO ", 0
lk_t_on:    .byte "ON", 0
lk_t_off:   .byte "OFF", 0
lk_t_none:  .byte "NONE", 0
.ifdef FEEDBACK
lk_t_like:  .byte "LIKE", 0
lk_t_nope:  .byte "DISLIKE", 0
lk_t_what:  .byte "UNCLEAR", 0
lk_t_more:  .byte "MORE OF THIS", 0
lk_t_colon: .byte ": ", 0
lk_t_frame: .byte " FRAME ", 0
lk_t_ms:    .byte "0 MS, ACCEL ", 0
lk_t_skin:  .byte ", SKIN ", 0
lk_t_menus: .byte ", MENUS ", 0
lk_t_decel: .byte ", DECEL ", 0
lk_t_sent:  .byte "SENT: ", 0
lk_t_not:   .byte "NOT SENT: ", 0
.endif
        .assert * - lk_t < 256, error, "uilab_x.inc: lk_t past a page"
txt_roff:   .byte "SLIDES: CPU (REU OFF)", 0
lk_t_tbmenu: .byte TB_MSG, 0
lk_t_tbnone: .byte "NO TURBO HERE: A U64'S", 0

        .segment "BSS"
LK_MAX = 159                    ; the record's text, at most
tb_have:  .res 1                ; 1: the U64's turbo can be switched
tb_on:    .res 1                ; 1: on
tb_orig:  .res 1                ; the speed found (0, 15)
tg_val:   .res TG_N             ; the toggles: 1 on (TURBO's: tb_on)
tg_f:     .res 1                ;  the one in the focus ring
reu_have: .res 1                ; 1: a REU, its pages found (fx_reu)
dc_acc:   .res 3                ; DECEL's sixteenths left (x, -, y)
dc_d:     .res 1
dc_k:     .res 1
dc_f:     .res 1
dc_big:   .res 1
lk_k:     .res 1                ; the like button
lk_n:     .res 1
lk_buf:   .res LK_MAX+1
.ifdef FEEDBACK
lt_on:    .res 1                ; the tip shown (1-9; 0 none)
lt_cand:  .res 1                ;  the one the pointer rests on
lt_t:     .res 1                ;  its frames to wait
lt_blk:   .res 1                ;  none until the pointer moves
lt_save:  .res 80               ;  the status line under it
.endif
        .segment "HICODE"
