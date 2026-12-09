; ===========================================================================
; mouse.inc - inputs: control ports, 1351 mouse, pointer (part of main.s)
;
; read_ports reads everything once a frame: the SID POT registers (the
; 1351 in port 1, proportional mode) and the joystick lines of both ports.
; The mouse is noticed when it first moves; then the pointer (sprite 7)
; shows. Until then a joystick in port 1 works like one in port 2.
; Buttons: left = fire line, right = up line of port 1.
; ===========================================================================

SID_POTX = $D419
SID_POTY = $D41A
CIA1_PRB = $DC01
SPR_PTRS = SCREEN + $3F8
SPR_DATA = $0340                ; cassette buffer: block 13
PTR_SPR = 7                     ; the pointer's sprite
PTR_BIT = 1 << PTR_SPR
VIC_SPRX = $D000 + PTR_SPR*2
VIC_SPRY = $D001 + PTR_SPR*2
VIC_SPRXHI = $D010
VIC_SPREN = $D015
VIC_SPRCOL = $D027 + PTR_SPR
COL_RED = 2
COL_ORANGE = 8
MB_LEFT = $10
MB_RIGHT = $01
DRAG_PX = 4                     ; pixels of mouse movement per step
DRAG_BIG = 48                   ; past this far from the click: big steps
BTN_ROW = 22                    ; buttons: play ...
BTN_ROW2 = 23                   ; ... and files

; read_ports: in_potx/in_poty, and in_p2/in_p1 (a bit set for each line
; pressed). The POT registers follow port 1 while $DC00 = $7F (as the IRQ
; leaves it, long enough before). For the joystick lines all keyboard
; columns are driven high, so held keys cannot pull a line low.
; (Tests replace this routine with one that copies $02A7-$02AA.)
read_ports:
        lda SID_POTX
        sta in_potx
        lda SID_POTY
        sta in_poty
        php
        sei
        lda #$FF
        sta CIA1_PRA
        lda CIA1_PRA
        eor #$FF
        and #$1F
        sta in_p2
        lda CIA1_PRB
        eor #$FF
        and #$1F
        sta in_p1
        lda #$7F
        sta CIA1_PRA
        plp
        rts

; mouse_init: start from where the mouse is now
mouse_init:
        jsr read_ports
        lda in_potx
        sta mx_old
        lda in_poty
        sta my_old
        lda #160
        sta px
        lda #100
        sta py
        rts

; mdelta: A = POT value, Y = the last one -> A = movement (signed),
; Y = the value to keep (unchanged when there was no movement).
; As in the 1351 manual: bits 1-6 count, bit 0 is noise.
mdelta:
        sty md_old
        sta md_new
        sec
        sbc md_old
        and #$7F
        cmp #$40
        bcs @neg
        lsr a
        beq @zero
        ldy md_new
        rts
@neg:   ora #$C0
        cmp #$FF
        beq @zero
        sec
        ror a
        ldy md_new
        rts
@zero:  lda #0
        rts

; mouse_poll: once a frame, after read_ports and joy_poll
mouse_poll:
        lda in_potx
        ldy mx_old
        jsr mdelta
        sty mx_old
        sta mdx
        lda in_poty
        ldy my_old
        jsr mdelta
        sty my_old
        eor #$FF                ; the POT counts up when the mouse goes up
        clc
        adc #1
        sta mdy
        ora mdx
        beq @still
        lda mouse_on
        bne @move
        inc mouse_on            ; a mouse: show the pointer
        jsr pointer_on
@move:  lda mdx
        ldx #0
        jsr move_axis
        lda mdy
        ldx #2
        jsr move_axis
        jsr pointer_pos
@still: lda mouse_on
        bne :+
        rts
:       lda in_p1
        and #MB_LEFT|MB_RIGHT
        sta mb_now
        lda mb_prev
        eor #$FF
        and mb_now
        sta mb_edge
        and #MB_RIGHT           ; right button: stop all voices
        beq :+
        jsr stop_all
:       lda mb_edge
        and #MB_LEFT
        beq @held
        jsr mouse_cell
        jsr mouse_click
        jmp @end
@held:  lda mb_now
        and #MB_LEFT
        beq @rel
        lda drag_on
        beq :+
        jsr drag
        jmp @end
:       lda scroll_dir
        beq @end
        dec scroll_rep
        bne @end
        lda #4
        sta scroll_rep
        jsr do_scroll
        jmp @end
@rel:   lda #0
        sta drag_on
        sta scroll_dir
@end:   lda mb_now
        sta mb_prev
        rts

; move_axis: A = movement (signed), X = 0 for x, 2 for y. Keeps the
; position (pos, 16 bits each) inside the screen.
move_axis:
        sta ma_d
        ldy #0
        ora #0
        bpl :+
        dey
:       lda pos,x
        clc
        adc ma_d
        sta pos,x
        tya
        adc pos+1,x
        sta pos+1,x
        bmi @zero
        lda pos_maxh,x          ; above the top?
        cmp pos+1,x
        bcc @max
        bne @ok
        lda pos_maxl,x
        cmp pos,x
        bcs @ok
@max:   lda pos_maxl,x
        sta pos,x
        lda pos_maxh,x
        sta pos+1,x
        rts
@zero:  lda #0
        sta pos,x
        sta pos+1,x
@ok:    rts

pos_maxl: .byte <319, 0, 199
pos_maxh: .byte >319, 0, 0

; pointer_on: the arrow in sprite 7, red, in front of the text
pointer_on:
        lda #$FF                ; the shape: drawn by pointer_shape
        sta ptr_shape
        jsr pointer_shape
        lda #SPR_DATA/64
        sta SPR_PTRS+PTR_SPR
        jsr pointer_pos
        lda VIC_SPREN
        ora #PTR_BIT
        sta VIC_SPREN
        rts

; pointer_pos: the pointer at px, py (the text area starts at 24, 50)
pointer_pos:
        lda px                  ; (x + 24 - the hand's 5 to its fingertip)
        clc
        adc #24
        sta pc_t
        lda px+1
        adc #0
        sta pc_w
        lda pc_t
        sec
        sbc ptr_hot
        sta VIC_SPRX
        lda pc_w
        sbc #0
        lsr a                   ; bit 8 of x -> the sprite's bit in $D010
        lda #0
        bcc :+
        lda #PTR_BIT
:       sta pc_t
        lda VIC_SPRXHI
        and #<~PTR_BIT
        ora pc_t
        sta VIC_SPRXHI
        lda py
        clc
        adc #50
        sta VIC_SPRY
        rts

; pointer_shape: the hand while picking a target (arm set), else the arrow
pointer_shape:
        lda arm
        beq :+
        lda #1
:       cmp ptr_shape
        beq @r
        sta ptr_shape
        tax
        lda hot_x,x
        sta ptr_hot
        ldy #62
        cpx #0
        bne @h
@a:     lda arrow,y
        sta SPR_DATA,y
        dey
        bpl @a
        bmi @p
@h:     lda hand,y
        sta SPR_DATA,y
        dey
        bpl @h
@p:     lda ptr_col,x       ; arrow red, hand orange
        sta VIC_SPRCOL
        jmp pointer_pos
@r:     rts

; mouse_cell: mc_col, mc_row = the text cell under the pointer
mouse_cell:
        lda px+1
        lsr a
        lda px
        ror a
        lsr a
        lsr a
        sta mc_col
        lda py
        lsr a
        lsr a
        lsr a
        sta mc_row
        rts

; mouse_click: the left button went down on mc_row, mc_col
mouse_click:
        lda pmode               ; typing a file name: a click cancels it
        beq @np
        cmp #P_QUIT             ; "save changes?": its buttons
        bne :+
        lda mc_row
        cmp #24
        bne :+
        lda #<btn_quit
        ldy #>btn_quit
        jmp click_tab
:       jmp prompt_cancel
@np:    lda arm                 ; picking the next in a chain
        cmp #ARM_NEXT
        bne :+
        jmp pick_click
:       lda mc_row              ; the close box: quit
        bne :+
        lda mc_col
        bne :+
        jmp k_quit
:       jsr joy_cancel          ; stops hex typing
        lda mc_col              ; the scope: play the effect on voice 3
        sec
        sbc #SCOPE_COL
        cmp #6                  ; (and the envelope beside it)
        bcs :+
        lda mc_row
        sec
        sbc #SCOPE_ROW
        cmp #3
        bcs :+
        jmp scope_play
:       lda mc_row              ; PLAY, below the scope
        cmp #PLAY_ROW
        bne :+
        lda mc_col
        cmp #PLAY_COL
        bcc :+
        lda #<btn_play
        ldy #>btn_play
        jmp click_tab
:       lda mc_row
        cmp #SLOT_ROW
        bne :+
        lda #<btn_slots
        ldy #>btn_slots
        jmp click_tab
:       cmp #BTN_ROW
        bne :+
        jsr row22
        jmp click_tab
:       cmp #BTN_ROW2
        bne :+
        lda #<btn_files
        ldy #>btn_files
        jmp click_tab
:       lda mc_col
        cmp #LIST_W
        bcs @right
        lda mc_row              ; the effect list
        cmp #1
        bne :+
        lda #$FF                ; the top line: scroll up
        jmp start_scroll
:       cmp #LIST_TOP+LIST_ROWS
        bne :+
        lda #1                  ; the bottom line: scroll down
        jmp start_scroll
:       cmp #LIST_TOP
        bcs :+
        rts
:       sec
        sbc #LIST_TOP
        clc
        ldx lmode
        adc ltop,x
        bcs @out
        cmp fx_count,x
        bcc :+
@out:   rts
:       cpx #0
        beq :+
        sta isel                ; an idea: choose it and play it
        jsr draw_effect
        jmp idea_play
:       sta sel                 ; an effect: choose it and play it
        jsr draw_effect
        ldx chain
        jmp play_sel
@right: cmp #FCOL
        bcs @rok
        rts
@rok:   lda mc_row
        cmp #FIELD_TOP
        bcc @r
        cmp #FIELD_TOP+NFIELDS
        bcs @r
        sec
        sbc #FIELD_TOP
        sta field               ; a field: choose it
        jsr draw_fields
        lda field
        cmp #F_WAVE
        bne @nw
        lda mc_col              ; a waveform check box or symbol (3
        sec                     ; columns each): switch it
        sbc #VCOL
        bcc @r
        ldx #0
:       cmp #3
        bcc :+
        sbc #3
        inx
        bne :-
:       cpx #4
        bcs @r
        txa
        jmp wave_toggle
@nw:    cmp #F_VOICE
        bne @nv
        lda mc_col              ; a voice radio button (3 columns each)
        sec
        sbc #VCOL
        bcc @r
        ldx #0
:       cmp #3
        bcc :+
        sbc #3
        inx
        bne :-
:       cpx #4                  ; (the fourth: ANY)
        bcs @r
        jmp set_voice
@nv:    cmp #F_NEXT
        bne @nn
        lda #ARM_NEXT           ; next: pick it in the list
        sta arm
        jsr draw_slots
        lda #<txt_pick
        ldx #>txt_pick
        jmp msg
@nn:    cmp #F_REGATE
        bne @drag
        lda #0                  ; re-gate: a click switches it
        jmp adjust
@drag:  lda #1                  ; others: drag left/right
        sta drag_on
        lda #0
        sta drag_acc
        sta drag_dist
        sta drag_dist+1
@r:     rts

; pick_click: picking the next in the chain: a click on the list chooses
; it, on the NEXT field again none; elsewhere it stops picking
pick_click:
        lda #0
        sta arm
        jsr msg_clear
        lda mc_col
        cmp #LIST_W
        bcs @f
        lda mc_row
        sec
        sbc #LIST_TOP
        bcc @r
        cmp #LIST_ROWS
        bcs @r
        clc
        ldx lmode
        adc ltop,x
        bcs @r
        cmp fx_count,x          ; (or idea_n)
        bcs @r
@set:   sta pc_t
        jsr sel_row
        ldy #11
        lda pc_t
        sta (ptr),y
        jmp changed
@f:     cmp #FCOL
        bcc @r
        lda mc_row
        cmp #FIELD_TOP+F_NEXT
        bne @r
        lda #$FF                ; none
        bne @set
@r:     rts

; click_tab: A/Y -> a button table (below); the button under the pointer
click_tab:
        sta ptr3
        sty ptr3+1
@e:     ldy #0
        lda (ptr3),y
        cmp #$FF
        beq @r
        lda mc_col
        cmp (ptr3),y
        bcc @n
        sbc (ptr3),y            ; carry set: the column within the button
        iny
        cmp (ptr3),y
        bcs @n
        ldy #3
        lda (ptr3),y
        pha
        dey
        lda (ptr3),y
        pha
@r:     rts
@n:     ldy #1                  ; the next: 6 + the text's length
        lda (ptr3),y
        clc
        adc #6
        adc ptr3
        sta ptr3
        bcc @e
        inc ptr3+1
        bne @e

; draw_brow: X = row, A/Y -> a button table: the row's buttons, grey;
; draw_bnc: the same without clearing the row first
draw_brow:
        sta ptr3
        sty ptr3+1
        stx br_row
        lda #0
        jsr set_pos
        lda #40
        jsr put_spaces
        jmp draw_b1
draw_bnc:
        sta ptr3
        sty ptr3+1
        stx br_row
draw_b1:
@e:     ldy #0
        lda (ptr3),y
        cmp #$FF
        beq @d
        ldx br_row
        jsr set_pos
        ldy #1
        lda (ptr3),y
        sta br_len
        ldy #4                  ; the letters that are a key: bt_k0 .. bt_k1-1
        lda (ptr3),y
        sta bt_k0
        iny
        clc
        adc (ptr3),y
        sta bt_k1
        lda ptr3
        clc
        adc #6
        sta ptr3
        bcc :+
        inc ptr3+1
:       lda #0
        sta bt_i
@ch:    ldx #COL_BTN
        lda bt_i
        cmp bt_k0
        bcc :+
        cmp bt_k1
        bcs :+
        ldx #COL_KEY
:       stx pcolor
        ldy #0
        lda (ptr3),y
        jsr put_char
        inc bt_i
        inc ptr3
        bne :+
        inc ptr3+1
:       dec br_len
        bne @ch
        beq @e
@d:     lda #COL_PAPER
        sta pcolor
        rts

IDEAS_COL = 23
PLAY_ROW = 19
PLAY_COL = 34

; play_any: the PLAY button: the effect (chain as set), or the idea
play_any:
        lda lmode
        beq :+
        jmp idea_play
:       jmp k_play

; draw_buttons: rows 21-23; on the ideas page, the idea buttons and
; IDEAS in cyan
draw_buttons:
        ldx #SLOT_ROW
        lda #<btn_slots
        ldy #>btn_slots
        jsr draw_brow
        ldx #BTN_ROW
        jsr row22
        jsr draw_brow
        ldx #BTN_ROW2
        lda #<btn_files
        ldy #>btn_files
        jsr draw_brow
        ldx #PLAY_ROW
        lda #<btn_play
        ldy #>btn_play
        jsr draw_bnc
        lda lmode
        beq :+
        ldx #6
        lda #COL_SEL
@c:     sta COLRAM+BTN_ROW2*40+IDEAS_COL,x
        dex
        bpl @c
:       jmp draw_slots

; row22: A/Y -> the table of row 22 (effects or ideas)
row22:  lda lmode
        bne :+
        lda #<btn_fx
        ldy #>btn_fx
        rts
:       lda #<btn_ideas
        ldy #>btn_ideas
        rts

.macro button col, str, act, kpos, klen
        .byte col, .strlen(str)
        .word act-1
        .ifblank kpos
        .byte 0, 0              ; no letter is a key
        .else
        .byte kpos
        .ifblank klen
        .byte 1
        .else
        .byte klen
        .endif
        .endif
        fcode str
.endmacro

        .segment "RODATA"
btn_slots:
        button  0, " VARY ", k_vary, 1
        button SLOT_STORE_COL, " STORE ", arm_store
        button SLOT_RECALL_COL, " RECALL ", arm_recall
        button SLOT_A_COL, " A ", slot_a
        button SLOT_A_COL+4, " B ", slot_b
        button SLOT_A_COL+8, " C ", slot_c
        button SLOT_A_COL+12, " D ", slot_d
        .byte $FF
btn_fx: button  0, " STOP ", stop_all, 1, 4
        button  7, " ORIG ", play_orig, 1
        button 14, " REVERT ", k_revert, 1
        button 23, " CHAIN ", k_chain, 5
        button 31, " COPY ", k_copy, 3
        .byte $FF
btn_ideas:
        button  0, " USE ", idea_use, 1
        button  6, " ADD ", idea_add, 1
        button 12, " DEL ", idea_del, 1, 3
        button 18, " MORE ", idea_more, 1
        button 25, " KIND ", idea_kind, 1
        button 31, " CLEAR ", idea_clear
        .byte $FF
btn_quit:                       ; "save changes?" (row 24)
        button 14, " YES ", quit_save, 1
        button 20, " NO ", quit, 1
        button 25, " CANCEL ", prompt_cancel
        .byte $FF
btn_play:                       ; below the scope (row 19, beside voice 3)
        button PLAY_COL, " PLAY ", play_any
        .byte $FF
btn_files:
        button  0, " LOAD ", k_load, 1
        button  7, " SAVE ", k_save, 1
        button 14, " EXPORT ", k_export, 2
        button IDEAS_COL, " IDEAS ", k_ideas, 1
        button 31, " RENAME ", k_rename, 5
        .byte $FF
        .segment "CODE"

; start_scroll: A = $FF up, 1 down; repeats while the button is held
start_scroll:
        sta scroll_dir
        lda #16
        sta scroll_rep
do_scroll:
        ldx lmode
        lda scroll_dir
        bmi @up
        lda ltop,x
        clc
        adc #LIST_ROWS
        bcs @r
        cmp fx_count,x
        bcs @r
        inc ltop,x
        jmp draw_list
@up:    lda ltop,x
        beq @r
        dec ltop,x
        jmp draw_list
@r:     rts

; drag: the left button is held on a field; every DRAG_PX pixels left or
; right is a step, a big one once the pointer is DRAG_BIG pixels away
; from where it was pressed. At most one step a frame.
drag:
        lda mdx
        beq @step
        ldx #0
        lda mdx
        bpl :+
        dex
:       clc
        adc drag_dist
        sta drag_dist
        txa
        adc drag_dist+1
        sta drag_dist+1
        lda drag_acc
        clc
        adc mdx
        bvs @r                  ; far too fast: ignore
        cmp #$80
        bcs @neg
        cmp #DRAG_PX*3          ; no more than 3 steps waiting
        bcc :+
        lda #DRAG_PX*3-1
:       sta drag_acc
        jmp @step
@neg:   cmp #256-DRAG_PX*3
        bcs :+
        lda #256-DRAG_PX*3+1
:       sta drag_acc
@step:  lda drag_acc
        bmi @dn
        cmp #DRAG_PX
        bcc @r
        sec
        sbc #DRAG_PX
        sta drag_acc
        lda #0
        beq drag_step
@dn:    cmp #256-DRAG_PX+1      ; <= -DRAG_PX
        bcs @r
        clc
        adc #DRAG_PX
        sta drag_acc
        lda #1
        bne drag_step
@r:     rts

; drag_step: A = 0 up, 1 down; big when far from the click
drag_step:
        sta ds_dir
        lda drag_dist+1
        bmi @neg
        bne @big
        lda drag_dist
        cmp #DRAG_BIG
        bcs @big
        bcc @small
@neg:   cmp #$FF
        bne @big
        lda drag_dist
        cmp #256-DRAG_BIG+1
        bcc @big
@small: lda ds_dir
        jmp adjust
@big:   lda ds_dir
        ora #2
        jmp adjust

        .segment "RODATA"

arrow:  .byte $80,0,0, $C0,0,0, $E0,0,0, $F0,0,0, $F8,0,0, $FC,0,0
        .byte $FE,0,0, $FF,0,0, $F8,0,0, $D8,0,0, $8C,0,0, $0C,0,0
        .byte $06,0,0, $06,0,0
        .res 64 - 42, 0
; the pointing hand: while picking a target (a slot to store into or
; recall from, the next effect of a chain); the fingertip points
hand:   .byte $06,$00,0, $0F,$00,0, $0F,$00,0, $0F,$00,0, $0F,$F0,0, $0F,$7C,0
        .byte $0F,$6E,0, $6F,$6F,0, $FF,$FF,0, $FF,$FF,0, $7F,$FF,0, $3F,$FF,0
        .byte $3F,$FE,0, $1F,$FE,0, $1F,$FC,0, $0F,$FC,0, $0F,$F8,0
        .res 64 - 51, 0

hot_x:  .byte 0, 5                ; arrow, hand: x of the hot spot
ptr_col: .byte COL_RED, COL_ORANGE
txt_pick: stext "PICK THE NEXT IN THE LIST (NEXT: NONE)"

        .segment "CODE"

; set_voice: X = 0-2, the chosen effect's voice; 3: any voice
set_voice:
        jsr sel_row
        txa
        cmp #3
        bne :+
        lda #$FF                ; any voice
:
        ldy #0
        sta (ptr),y
        jmp changed
