; ===========================================================================
; mouse.inc - inputs: control ports, 1351 mouse, pointer (part of main.s)
;
; read_ports reads everything once a frame: the SID POT registers (the
; 1351 in port 1, proportional mode) and the joystick lines of both ports.
; The mouse is noticed when it first moves; then the pointer (sprite 0)
; shows. Until then a joystick in port 1 works like one in port 2.
; Buttons: left = fire line, right = up line of port 1.
; ===========================================================================

SID_POTX = $D419
SID_POTY = $D41A
CIA1_PRB = $DC01
SPR_PTRS = SCREEN + $3F8
SPR_DATA = $0340                ; cassette buffer: block 13
VIC_SPR0X = $D000
VIC_SPR0Y = $D001
VIC_SPRXHI = $D010
VIC_SPREN = $D015
VIC_SPRCOL0 = $D027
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
        jsr draw_status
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

; pointer_on: the arrow in sprite 0, white, in front of the text
pointer_on:
        ldx #63
@c:     lda arrow,x
        sta SPR_DATA,x
        dex
        bpl @c
        lda #SPR_DATA/64
        sta SPR_PTRS
        lda #COL_BLACK
        sta VIC_SPRCOL0
        jsr pointer_pos
        lda VIC_SPREN
        ora #1
        sta VIC_SPREN
        rts

; pointer_pos: sprite 0 at px, py (the text area starts at 24, 50)
pointer_pos:
        lda px
        clc
        adc #24
        sta VIC_SPR0X
        lda px+1
        adc #0
        and #1
        sta pc_t
        lda VIC_SPRXHI
        and #$FE
        ora pc_t
        sta VIC_SPRXHI
        lda py
        clc
        adc #50
        sta VIC_SPR0Y
        rts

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
        beq :+
        jmp prompt_cancel
:       jsr joy_cancel          ; stops hex typing
        lda mc_row
        cmp #BTN_ROW
        bne :+
        jmp click_button
:       cmp #BTN_ROW2
        bne :+
        jmp click_button2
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
        adc ltop
        bcs @r
        cmp fx_count
        bcs @r
        sta sel                 ; an effect: choose it and play it
        jsr draw_effect
        ldx chain
        jmp play_sel
@right: cmp #FCOL
        bcc @r
        lda mc_row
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
        lda mc_col              ; a waveform check box or name: switch it
        sec
        sbc #VCOL
        bcc @r
        cmp #16
        bcs @r
        lsr a
        lsr a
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
:       cpx #3
        bcs @r
        jmp set_voice
@nv:    cmp #F_REGATE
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

; click_button: the button row
click_button:
        ldx #0
@f:     lda mc_col
        cmp btn_from,x
        bcc @n
        cmp btn_to,x
        bcs @n
        txa
        asl a
        tax
        lda btn_act+1,x
        pha
        lda btn_act,x
        pha
        rts
@n:     inx
        cpx #NBTN
        bne @f
        rts

; click_button2: the second row: load, save, export
click_button2:
        lda mc_col
        ldx #1
        cmp #6
        bcc @go
        cmp #7
        bcc @r
        inx
        cmp #13
        bcc @go
        cmp #14
        bcc @r
        inx
        cmp #22
        bcs @r
@go:    txa
        jmp prompt_start
@r:     rts

btn_from: .byte 0, 7, 14, 21, 30
btn_to:   .byte 6, 13, 20, 29, 37
NBTN = 5
btn_act:  .word k_play-1, stop_all-1, play_orig-1, k_revert-1, k_chain-1

; start_scroll: A = $FF up, 1 down; repeats while the button is held
start_scroll:
        sta scroll_dir
        lda #16
        sta scroll_rep
do_scroll:
        lda scroll_dir
        bmi @up
        lda ltop
        clc
        adc #LIST_ROWS
        bcs @r
        cmp fx_count
        bcs @r
        inc ltop
        jmp draw_list
@up:    lda ltop
        beq @r
        dec ltop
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

        .segment "CODE"

; set_voice: X = 0-2, the chosen effect's voice
set_voice:
        jsr sel_row
        txa
        ldy #0
        sta (ptr),y
        jmp changed
