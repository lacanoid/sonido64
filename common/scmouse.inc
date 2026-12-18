; ===========================================================================
; scmouse.inc - SCREEN's mouse, shared by the whole driver (DRIVER0-2) and
; SCREEN MOUSE, the mouse alone (under the KERNAL): cmds/screen.s,
; docs/CONSOLE.md. Two macros, expanded where the variables are (the
; includer's: sc_x ... sc_drag in common/screen.inc's order, in_potx,
; in_poty, in_p1, m_old, md_old, md_new, ma_d, kb_hold, wh_prev, dc_t,
; dc_max, exp_mem, exp_bank) and the names of the VIC, SID and CIA below.
;
;   sc_mouse_subs  read_ports, mdelta, move_axis, ptr_upd
;   sc_mouse_irq   an IRQ's steps: the 1351 read, the pointer moved, the
;                  buttons, the clicks, the wheel, the cell under it
; ===========================================================================

VIC_SPR7X   = $D00E
VIC_SPR7Y   = $D00F
VIC_SPRXHI  = $D010
VIC_SPREN   = $D015
VIC_MEM     = $D018
VIC_SPR7COL = $D02E
SID_POTX    = $D419
SID_POTY    = $D41A
CIA1_PRA    = $DC00
CIA1_PRB    = $DC01
CIA2_PRA    = $DD00
TEXT        = $0400             ; the KERNAL's screen
SPR_PTR7    = TEXT + $3FF       ; sprite 7's pointer (text mode)
SPR_DATA    = P2_SPRITE         ; its picture: block 11 (MEM_P2FREE)
PTR_BIT     = $80
MB_LEFT     = $10
MB_RIGHT    = $01

.macro sc_mouse_subs
; read_ports: the POT lines and port 1's (at least 25 bytes: vicetest's
; fake_ports copies its bytes over it)
read_ports:
        lda SID_POTX
        sta in_potx
        lda SID_POTY
        sta in_poty
        lda #$FF                ; no keyboard column driven
        sta CIA1_PRA
        lda CIA1_PRB
        eor #$FF
        and #$1F
        sta in_p1
        lda #$7F                ; (port 1's POT lines, as the KERNAL leaves it)
        sta CIA1_PRA
        rts

; mdelta: A = POT value, Y = the last -> A = movement (signed), Y = the
; value to keep (ports.inc's); a movement: the mouse is seen
mdelta: sty md_old
        sta md_new
        sec
        sbc md_old
        and #$7F
        cmp #$40
        bcs @neg
        lsr a
        beq @zero
@mv:    ldy #1
        sty sc_seen
        ldy md_new
        rts
@neg:   ora #$C0
        cmp #$FF
        beq @zero
        sec
        ror a
        bne @mv
@zero:  lda #0
        rts

; move_axis: A = movement (signed), X = 0 x, 2 y: kept on the screen
move_axis:
        ldy #0
        ora #0
        bpl :+
        dey
:       clc
        adc sc_x,x
        sta sc_x,x
        tya
        adc sc_x+1,x
        sta sc_x+1,x
        bmi @zero
        lda pos_maxl,x          ; past the edge: there
        cmp sc_x,x
        lda pos_maxh,x
        sbc sc_x+1,x
        bcs @ok
        lda pos_maxl,x
        sta sc_x,x
        lda pos_maxh,x
        bcc @hi
@zero:  lda #0
        sta sc_x,x
@hi:    sta sc_x+1,x
@ok:    rts
pos_maxl: .byte <319, 0, 199
pos_maxh: .byte >319, 0, 0

; ptr_upd: the pointer, when the screen is the one SCREEN draws on: taken
; (sprite 7 off), moved or hidden (its pointer SCREEN's); a program's own
; pointer is left alone
ptr_upd:
        lda VIC_MEM
        and #$F8
        cmp exp_mem
        bne @r
        lda CIA2_PRA
        and #3
        cmp exp_bank
        bne @r
        lda VIC_SPREN
        and #PTR_BIT
        beq @off
        lda sc_mode             ; on: SCREEN's? (the bitmap's always)
        bne :+
        lda SPR_PTR7
        cmp #SPR_DATA/64
        bne @r
:       lda sc_seen
        and sc_show
        bne @pos
        lda VIC_SPREN           ; hidden
        and #<~PTR_BIT
        sta VIC_SPREN
@r:     rts
@off:   lda sc_seen
        and sc_show
        beq @r
        lda sc_mode
        bne :+
        lda #SPR_DATA/64
        sta SPR_PTR7
:       lda VIC_SPREN
        ora #PTR_BIT
        sta VIC_SPREN
@pos:   lda SPR_DATA+63         ; its colour
        sta VIC_SPR7COL
        lda #24                 ; x + 24 - the hot spot
        sec
        sbc sc_hot
        clc
        adc sc_x
        sta VIC_SPR7X
        lda sc_x+1
        adc #0
        lsr a                   ; (bit 8: carry)
        lda VIC_SPRXHI
        and #<~PTR_BIT
        bcc :+
        ora #PTR_BIT
:       sta VIC_SPRXHI
        lda sc_y
        clc
        adc #50
        sta VIC_SPR7Y
        rts
.endmacro

; sc_mouse_irq upd: kb_hold the mouse's lines held after it (KEYLOG's);
; upd moves the pointer (ptr_upd, or a routine around it)
.macro sc_mouse_irq upd
        inc sc_tick
        jsr read_ports
        ldx #1                  ; the mouse's movement: y, then x
@ax:    lda in_potx,x
        ldy m_old,x
        jsr mdelta
        pha
        tya
        sta m_old,x
        pla
        dex
        bne :+
        eor #$FF                ; (y: up is +)
        clc
        adc #1
:       inx
        pha
        txa
        asl a
        tax
        pla
        jsr move_axis
        txa
        lsr a
        tax
        dex
        bpl @ax
        lda #0                  ; the lines: only once a mouse is seen
        ldx sc_seen
        beq :+
        lda in_p1
        and #$1D
:       sta kb_hold
        and #MB_LEFT | MB_RIGHT
        tax                     ; the buttons just pressed
        lda sc_btn
        eor #$FF
        stx sc_btn
        and sc_btn
        tay
        and #MB_LEFT
        beq @right
        lda #1                  ; a click; a double one if soon after
        ldx dc_t
        cpx dc_max
        bcs :+
        ora #2
:       ora sc_click
        sta sc_click
        lda #0
        sta dc_t
@right: tya
        and #MB_RIGHT
        beq :+
        lda #4
        ora sc_click
        sta sc_click
:       inc dc_t
        bne :+
        dec dc_t
:       lda kb_hold             ; the wheel: $04 a notch up, $08 down
        and #$0C
        tax
        eor wh_prev
        stx wh_prev
        and wh_prev
        lsr a
        lsr a
        lsr a
        bcc :+
        dec sc_wheel
:       lsr a
        bcc :+
        inc sc_wheel
:       lda sc_x+1              ; the cell under it
        lsr a
        lda sc_x
        ror a
        lsr a
        lsr a
        sta sc_col
        lda sc_y
        lsr a
        lsr a
        lsr a
        sta sc_row
        jsr upd
.endmacro
