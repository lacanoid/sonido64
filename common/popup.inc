; ===========================================================================
; popup.inc - pop-up menus, pull-down menus and select controls (one piece
; of code for all three; docs/GUI.md, Controls)
;
; A menu is a box of items, one a row, no bar, no title: the item lit in
; COL_SEL, the others COL_BTN. What was on the screen under it (the cells
; and their colour RAM) is saved when it opens and put back when it
; closes, so the program draws nothing again.
;
; The menu's data:
;       .byte N, W              ; N items (1-25), W cells wide (1-40)
;       .byte "...", 0          ; N strings, each ended by a 0, in the
;       ...                     ;  codes put on the screen (fcode in
;                               ;  chars14_mac; $80 + the screen code in
;                               ;  the ROM fonts)
; An item is drawn as a blank cell, its string, blanks to W (a longer
; string is cut at W). N * W must not be more than PU_MAX.
;
; Entry points (all modal: they return when the menu has closed):
;   popup         A/X the menu, Y the item lit ($FF none); at row pu_r,
;                 column pu_c (its top left), moved up and left to fit
;                 the screen. (A pull-down: under its title.)
;   popup_ptr     A/X, Y as popup; at the pointer's cell (mc_row, mc_col):
;                 beside it on the right, on its left near the right edge,
;                 moved up near the bottom. (A pop-up menu.)
;   popup_select  A/X the choices, Y the current one (lit); pu_r, pu_c the
;                 select control's button: the current choice over it.
;   pu_item       A an item -> A/X its string (of the last menu opened)
; Before each call: pu_btn = the mouse button held that opened it
; (MB_LEFT, MB_RIGHT; 0 when opened by a key or after a finished click),
; and if wanted pu_hook (below). They return:
;   carry clear   A = the item chosen (0 to N-1)
;   carry set     nothing chosen; pu_why says why:
;     PU_CANCEL   RUN/STOP, or let go away from it
;     PU_OUT      a click outside it: the button is still held, mc_row and
;                 mc_col where (the program may act on it: another title)
;     PU_KEY      a key it does not use, in A (CRSR left/right: the next
;                 pull-down; <-)
;     PU_HOOK     pu_hook said so
;
; Mouse (dragging): opened with a button held, the item under the pointer
; is lit; let go on one: chosen; let go elsewhere: nothing. Let go where
; it was pressed (a click), or quickly (PU_QUICK frames) without having
; been over an item: it stays open, to click in (a press on an item, let
; go on it: chosen; a press outside: PU_OUT). While it is open the item
; under the pointer is lit when the pointer moves.
; That is the HYBRID click rule, the default (PU_MODE). The others:
;   PU_HOLD   (the classic Mac's) it is open while the button is held:
;             let go on an item: chosen, anywhere else: closed (a quick
;             click opens and closes it)
;   PU_CLICK  (Windows') the press opens it and it stays open, letting go
;             does nothing; the next click on an item chooses, outside
;             closes
; PU_MODE = one of them fixes the rule when built (only its code is
; assembled); PU_MODE_VAR = the address of a byte holding it chooses at
; run time (UILAB's MENUS select control). A menu opened by a key is
; open to click in, whatever the rule.
; Keys: CRSR up/down the item lit, RETURN or SPACE chooses it, RUN/STOP
; closes.
; pu_hook: while dragging with the pointer outside the menu it is called
; each frame (mc_row, mc_col the cell); carry set closes the menu with
; PU_HOOK (a menu bar: the pointer slid onto another title). Its high
; byte 0: none; cleared when the menu closes.
;
; Needs from the program: SCREEN (on a page boundary), COLRAM; ports.inc
; (in_p1, mouse_on, mouse_cell, mc_row, mc_col, MB_LEFT, MB_RIGHT);
; theme.inc (COL_BTN, COL_SEL); GETIN (sys.inc); and pu_tick: wait for
; the next frame, read the ports, move the pointer (the program's own
; once-a-frame routine). Options: PU_MAX, the cells saved (default 128:
; 256 bytes of BSS; every menu's N * W must fit, PU_MAX at most 255: a
; bigger menu wrote its cells over its colours and past the buffer, the
; colours left wrong when it closed, CHECKLIST's 12 x 21, 2026-12-12);
; PU_REDRAW, the program's routine that draws its whole screen again:
; then nothing is saved (no buffer, no limit) and it is called when the
; menu closes; PU_BLANK, the code of a blank paper cell (default
; CH_BLOCK if the program has it, else $A0: the space in chars14_mac, a
; reversed space in the ROM fonts: the same in every skin).
;
; The skin (docs/GUI.md, Skins): it draws only with names, a blank cell
; (PU_BLANK) and two colours (COL_BTN, COL_SEL), fixed when it is built,
; in the program's skin. Or at run time (a program that switches skins,
; a menu kept in the core for every program): PU_SKIN, the address of
; three bytes it reads instead: the blank cell's code, the items'
; colour, the lit one's (the first three of a skin table: UILAB's).
; Zero page: 6 bytes (pu_s, pu_cl, pu_p) in the ZEROPAGE segment, or
; PU_ZP: the program's own 6 bytes, which it does not need kept across
; a call (pu_item uses the last two).
; BSS is not cleared at the start: set pu_hook+1 to 0 once.
; PU_HISEG: in the segments HICODE and HIBSS instead of CODE and BSS;
; PU_BUF the address of the saved cells (PU_MAX * 2 bytes of the
; program's free RAM) instead of a buffer in BSS (Minibench's file menu).
; ===========================================================================

.ifndef PU_BLANK
  .ifdef CH_BLOCK
PU_BLANK = CH_BLOCK
  .else
PU_BLANK = $A0
  .endif
.endif
.ifdef PU_SKIN                  ; the skin at run time: three bytes
.define PU_LDA_BLANK lda PU_SKIN
.define PU_LDA_BTN   lda PU_SKIN+1
.define PU_LDA_SEL   lda PU_SKIN+2
.else                           ;  or fixed when built
.define PU_LDA_BLANK lda #PU_BLANK
.define PU_LDA_BTN   lda #COL_BTN
.define PU_LDA_SEL   lda #COL_SEL
.endif
.ifndef PU_MAX
PU_MAX = 128
.endif
PU_QUICK = 20                   ; frames: a release sooner is a click

PU_HYBRID = 0                   ; the click rule (PU_MODE, PU_MODE_VAR)
PU_HOLD   = 1
PU_CLICK  = 2
.ifndef PU_MODE
PU_MODE = PU_HYBRID
.endif

PU_CANCEL = 0                   ; pu_why
PU_OUT    = 1
PU_KEY    = 2
PU_HOOK   = 3

PU_K_STOP = $03
PU_K_RET  = $0D
PU_K_DOWN = $11
PU_K_UP   = $91

.assert <SCREEN = 0, error, "popup.inc: SCREEN must start a page"

.ifdef PU_ZP
pu_s  = PU_ZP                   ; a row of the menu on the screen
pu_cl = PU_ZP + 2               ;  and in colour RAM
pu_p  = PU_ZP + 4               ; a string
.else
        .segment "ZEROPAGE"
pu_s:   .res 2
pu_cl:  .res 2
pu_p:   .res 2
.endif

.ifdef PU_HISEG                 ; (the segments: HICODE and HIBSS, if
        .segment "HIBSS"        ;  the program says)
.else
        .segment "BSS"
.endif
pu_m:     .res 2                ; the menu
pu_n:     .res 1                ; its items, width
pu_w:     .res 1
pu_r:     .res 1                ; its top left
pu_c:     .res 1
pu_sel:   .res 1                ; the item lit ($FF none)
pu_btn:   .res 1                ; the button being held (0: open to click in)
pu_why:   .res 1
pu_hook:  .res 2
pu_sr:    .res 1                ; the cell where the button was pressed
pu_sc:    .res 1
pu_lr:    .res 1                ; the pointer's cell last frame
pu_lc:    .res 1
pu_moved: .res 1                ; the pointer has left pu_sr, pu_sc
pu_in:    .res 1                ;  has been over an item
pu_frm:   .res 1                ; frames since the press
pu_2nd:   .res 1                ; CLICK: a press after the one that opened it
pu_prev:  .res 1                ; the buttons last frame
pu_hit_i: .res 1                ; the item under the pointer ($FF none)
pu_i:     .res 1
pu_k:     .res 1
pu_y:     .res 1
pu_col:   .res 1
pu_t:     .res 2
.ifndef PU_REDRAW
.assert PU_MAX <= 255, error, "popup.inc: PU_MAX is at most 255"
.ifdef PU_BUF
pu_buf = PU_BUF                 ; (the program's free RAM, PU_MAX * 2 bytes)
.else
pu_buf:   .res PU_MAX * 2       ; the cells under it, then their colours
.endif
.endif

.ifdef PU_HISEG
        .segment "HICODE"
.else
        .segment "CODE"
.endif

; popup_ptr: at the pointer
popup_ptr:
        jsr pu_set
        lda mc_col              ; on its right
        clc
        adc #1
        sta pu_c
        adc pu_w
        cmp #41
        bcc :+
        lda mc_col              ; no room: on its left
        sec
        sbc pu_w
        bcs @c
        lda #0
@c:     sta pu_c
:       lda mc_row
        sta pu_r
        jmp pu_fit

; popup_select: the current choice over the button
popup_select:
        jsr pu_set
        lda pu_r
        sec
        sbc pu_sel
        bcs :+
        lda #0
:       sta pu_r
        jmp pu_fit

; popup: at pu_r, pu_c
popup:  jsr pu_set
pu_fit: lda pu_c                ; inside the screen
        clc
        adc pu_w
        cmp #41
        bcc :+
        lda #40
        sbc pu_w                ; (carry set)
        sta pu_c
:       lda pu_r
        clc
        adc pu_n
        cmp #26
        bcc :+
        lda #25
        sbc pu_n
        sta pu_r
:
.ifndef PU_REDRAW
        jsr pu_save
.endif
        jsr pu_draw
        lda mouse_on            ; where the pointer is now
        beq :+
        jsr mouse_cell
:       jsr pu_start
.if .defined(PU_MODE_VAR) .or PU_MODE = PU_CLICK
        sta pu_2nd              ; (pu_start leaves A = 0)
.endif
        jsr pu_buttons
        sta pu_prev

@loop:  jsr pu_tick
        inc pu_frm
        bne :+
        dec pu_frm
:       jsr GETIN               ; keys
        beq @mouse
        cmp #PU_K_DOWN
        bne :+
        ldx pu_sel
        inx
        cpx pu_n
        bcs @mouse
        bcc @setx
:       cmp #PU_K_UP
        bne :+
        ldx pu_sel
        beq @mouse
        dex
        bpl @setx
        ldx pu_n                ; (none lit: the last)
        dex
@setx:  stx pu_sel
        jsr pu_draw
        jmp @mouse
:       cmp #PU_K_RET
        beq @ret
        cmp #' '
        beq @ret
        ldx #PU_CANCEL
        cmp #PU_K_STOP
        beq :+
        ldx #PU_KEY
:       jmp @close
@ret:   lda pu_sel
        bmi @mouse
        jmp @choose

@mouse: lda mouse_on
        beq @loop
        jsr mouse_cell
        jsr pu_hit
        sta pu_hit_i
        lda mc_row              ; left the cell where it was pressed?
        cmp pu_sr
        bne :+
        lda mc_col
        cmp pu_sc
        beq @same
:       lda #1
        sta pu_moved
@same:  ldx #0                  ; X: the pointer moved to another cell
        lda mc_row
        cmp pu_lr
        bne :+
        lda mc_col
        cmp pu_lc
        beq :++
:       inx
        lda mc_row
        sta pu_lr
        lda mc_col
        sta pu_lc
:       lda pu_btn
        beq @click

        lda pu_moved            ; dragging: the item under it lit
        beq @held
        lda pu_hit_i
        bmi :+
        ldy #1
        sty pu_in
:       jsr pu_light
@held:  lda pu_hit_i
        bpl :+
        jsr pu_callhook
        bcc :+
        ldx #PU_HOOK
        jmp @close
:       jsr pu_buttons
        and pu_btn
        beq :+
        jmp @loop               ; (still held)
:
        jsr pu_buttons          ; let go: as the click rule says
        sta pu_prev
.ifdef PU_MODE_VAR
        lda PU_MODE_VAR
        beq @hy
        cmp #PU_HOLD
        beq @hold
.endif
.if .defined(PU_MODE_VAR) .or PU_MODE = PU_CLICK
        lda pu_2nd              ; CLICK: the press that opened it: open;
        beq @open               ;  a later one let go on an item: chosen
        lda pu_hit_i
        bmi @open
        jmp @choose
.endif
.if .defined(PU_MODE_VAR) .or PU_MODE = PU_HOLD
@hold:  lda pu_hit_i            ; HOLD: on an item chosen, else closed
        bmi @cancel
        jmp @choose
.endif
.if .defined(PU_MODE_VAR) .or PU_MODE = PU_HYBRID
@hy:    lda pu_moved            ; HYBRID
        beq @open               ; where it was pressed: a click
        lda pu_hit_i
        bpl @choose
        lda pu_in
        bne @cancel
        lda pu_frm
        cmp #PU_QUICK
        bcs @cancel
.endif
@open:  lda #0                  ; open, to click in
        sta pu_btn
        jmp @loop

@click: txa                     ; open: the pointer moved onto an item:
        beq :+                  ;  lit
        lda pu_hit_i
        bmi :+
        jsr pu_light
:       jsr pu_buttons          ; a press
        tax
        eor pu_prev
        stx pu_prev
        and pu_prev
        beq @l2
        sta pu_btn              ; on an item: lit, chosen when let go on it
        lda pu_hit_i
        bmi @out
        jsr pu_light
        jsr pu_start
        inc pu_moved
.if .defined(PU_MODE_VAR) .or PU_MODE = PU_CLICK
        inc pu_2nd
.endif
@l2:    jmp @loop
@out:   ldx #PU_OUT
        bne @close

@choose:
        clc
        bcc @end
@cancel:
        ldx #PU_CANCEL
@close: stx pu_why
        sec
@end:   pha                     ; the screen as it was
        php
.ifdef PU_REDRAW
        jsr PU_REDRAW
.else
        jsr pu_restore
.endif
        lda #0
        sta pu_hook+1
        plp
        pla
        rts

; pu_set: A/X the menu, Y the item lit: its size
pu_set: sta pu_m
        stx pu_m+1
        sta pu_p
        stx pu_p+1
        sty pu_sel
        ldy #0
        lda (pu_p),y
        sta pu_n
        iny
        lda (pu_p),y
        sta pu_w
        rts

; pu_start: the press here (mc_row, mc_col): nothing moved yet
pu_start:
        lda mc_row
        sta pu_sr
        sta pu_lr
        lda mc_col
        sta pu_sc
        sta pu_lc
        lda #0
        sta pu_moved
        sta pu_in
        sta pu_frm
        rts

pu_buttons:
        lda in_p1
        and #MB_LEFT|MB_RIGHT
        rts

pu_callhook:
        lda pu_hook+1
        beq :+
        jmp (pu_hook)
:       clc
        rts

; pu_light: A the item lit ($FF none), drawn if changed
pu_light:
        cmp pu_sel
        beq :+
        sta pu_sel
        jmp pu_draw
:       rts

; pu_hit: A = the item under the pointer (mc_row, mc_col), $FF none
pu_hit: lda mc_row
        sec
        sbc pu_r
        bcc @no
        cmp pu_n
        bcs @no
        tax
        lda mc_col
        sec
        sbc pu_c
        bcc @no
        cmp pu_w
        bcs @no
        txa
        rts
@no:    lda #$FF
        rts

; pu_item: A an item -> A/X its string
pu_item:
        tax
        lda pu_m
        clc
        adc #2
        sta pu_p
        lda pu_m+1
        adc #0
        sta pu_p+1
        ldy #0
@l:     txa
        beq @r
:       lda (pu_p),y
        inc pu_p
        bne :+
        inc pu_p+1
:       cmp #0
        bne :--
        dex
        bne @l
@r:     lda pu_p
        ldx pu_p+1
        rts

; pu_home: pu_s, pu_cl at the menu's top left (SCREEN + pu_r * 40 + pu_c)
pu_home:
        lda #0
        sta pu_t+1
        lda pu_r
        asl a                   ; * 8 (pu_r < 32)
        asl a
        asl a
        sta pu_t
        asl a                   ; * 32
        rol pu_t+1
        asl a
        rol pu_t+1
        adc pu_t                ; * 40 (carry clear)
        bcc :+
        inc pu_t+1
        clc
:       adc pu_c
        sta pu_s
        sta pu_cl
        lda pu_t+1
        adc #>SCREEN
        sta pu_s+1
        adc #>(COLRAM-SCREEN)
        sta pu_cl+1
        lda pu_n
        sta pu_i
        ldx #0
        stx pu_k
        rts

; pu_next: the next row
pu_next:
        lda pu_s
        clc
        adc #40
        sta pu_s
        sta pu_cl
        bcc :+
        inc pu_s+1
        inc pu_cl+1
:       rts

; pu_save, pu_restore: the cells under the menu
.ifndef PU_REDRAW
pu_save:
        jsr pu_home
@r:     ldy #0
:       ldx pu_k
        lda (pu_s),y
        sta pu_buf,x
        lda (pu_cl),y
        sta pu_buf+PU_MAX,x
        inc pu_k
        iny
        cpy pu_w
        bne :-
        jsr pu_next
        dec pu_i
        bne @r
        rts

pu_restore:
        jsr pu_home
@r:     ldy #0
:       ldx pu_k
        lda pu_buf,x
        sta (pu_s),y
        lda pu_buf+PU_MAX,x
        sta (pu_cl),y
        inc pu_k
        iny
        cpy pu_w
        bne :-
        jsr pu_next
        dec pu_i
        bne @r
        rts
.endif

; pu_draw: the menu, pu_sel lit
pu_draw:
        jsr pu_home
        lda pu_m
        clc
        adc #2
        sta pu_p
        lda pu_m+1
        adc #0
        sta pu_p+1
@row:   PU_LDA_BTN
        ldx pu_k                ; (the item)
        cpx pu_sel
        bne :+
        PU_LDA_SEL
:       sta pu_col
        ldy #0
        PU_LDA_BLANK
        jsr @put
@s:     sty pu_y
        ldy #0
        lda (pu_p),y
        inc pu_p
        bne :+
        inc pu_p+1
:       ldy pu_y
        cmp #0
        beq @pad
        cpy pu_w
        bcs @s                  ; (too long: cut)
        jsr @put
        jmp @s
@pad:   cpy pu_w
        bcs :+
        PU_LDA_BLANK
        jsr @put
        jmp @pad
:       jsr pu_next
        inc pu_k
        dec pu_i
        bne @row
        rts
@put:   sta (pu_s),y
        lda pu_col
        sta (pu_cl),y
        iny
        rts
pu_end:                         ; (make sizes)
