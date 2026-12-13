; ===========================================================================
; swatch.inc - a colour field and its chooser of 16 swatches (docs/GUI.md,
; Controls: Colour fields; UILAB 0.20)
;
; A swatch is cells whose paper is the colour (the blank cell, black ink
; on the colour's paper: the same in chars14_mac and the ROM fonts).
;
; The field, SW_FW (12) cells: the swatch (2 cells, an ink line down each
; side, so white on white or grey on grey still shows), then the colour's
; name as a button:   |##| LT.BLUE
; The chooser, popped up under the field (over it when there is no room):
; 2 rows of 8 swatches, 2 cells each, side by side, on a grey (dithered)
; ground, so every colour shows against it; the lit swatch grows a cell
; into the ground: up in the top row, down in the bottom one. It opens
; with the field's colour lit.
;
;   ::::::::::##::::::      (the lit one: GREEN, 5)
;   :################:
;   :################:
;   ::::::::::::::::::
;
; Keys: CRSR left/right the next colour (round), up/down the other row;
; RETURN or SPACE chooses, RUN/STOP or <- cancels. Mouse: the swatch under
; the pointer is lit as it moves; letting go of the button on a swatch
; chooses it (a click, or a drag from the field); a press outside the
; chooser cancels. While it is open the field shows the lit colour, and
; SW_HOOK (if defined) is called with it in A each time it changes (a live
; preview: the border as it would be), and with the colour as it was on
; CANCEL.
;
; Entry points:
;   sw_draw     A the colour, X the row, Y the column: the field; carry
;               set: lit (COL_SEL), clear: COL_BTN
;   sw_choose   A the colour, X, Y the field's row and column: modal, the
;               chooser until chosen or cancelled; carry clear: A the
;               colour chosen; carry set: cancelled, A the colour as it
;               was. The field is drawn (lit) with it, the cells under the
;               chooser put back.
;   sw_names    16 names, 8 cells each (screen codes, blank-padded)
;
; Needs: SCREEN, COLRAM, row_lo, row_hi (each row's screen address);
; theme.inc (COL_BTN, COL_SEL); GETIN; ports.inc (in_p1, mouse_on,
; mouse_cell, mc_row, mc_col, MB_LEFT); SW_TICK, the program's
; once-a-frame routine (wait a frame, read the ports, move the pointer).
; Options: SW_ZP, 4 zero-page bytes not kept across a call (else its own);
; SW_SKIN, the address of 3 bytes read at run time (the ground's glyph,
; the swatch's left and right lines), else CH_GREY, CH_EDGE_L, CH_EDGE_R
; (glyphs.inc); SW_BLANK (CH_BLOCK or $A0); SW_LAST, the last row the
; chooser may use (default 23: not the status line); SW_HOOK.
; The code goes into the segment current where it is included.
; ===========================================================================

SW_FW = 12                      ; the field's cells
SW_PW = 18                      ; the chooser's
SW_PH = 4                       ; the ground, 2 rows of swatches, the ground
SW_PN = SW_PW * SW_PH

.ifndef SW_BLANK
  .ifdef CH_BLOCK
SW_BLANK = CH_BLOCK
  .else
SW_BLANK = $A0
  .endif
.endif
.ifndef SW_LAST
SW_LAST = 23
.endif
.ifdef SW_SKIN
.define SW_LDA_GREY  lda SW_SKIN
.define SW_LDA_EDGEL lda SW_SKIN+1
.define SW_LDA_EDGER lda SW_SKIN+2
.else
.define SW_LDA_GREY  lda #CH_GREY
.define SW_LDA_EDGEL lda #CH_EDGE_L
.define SW_LDA_EDGER lda #CH_EDGE_R
.endif

.ifdef SW_ZP
sw_s = SW_ZP                    ; a row on the screen
sw_c = SW_ZP + 2                ;  and in colour RAM
.else
        .pushseg
        .segment "ZEROPAGE"
sw_s:   .res 2
sw_c:   .res 2
        .popseg
.endif

        .pushseg
        .segment "BSS"
sw_v:    .res 1                 ; the colour (sw_draw)
sw_pc:   .res 1                 ;  the name's paper
sw_v0:   .res 1                 ; the colour as it was
sw_f:    .res 1                 ; the lit one
sw_fr:   .res 1                 ; the field's row, column
sw_fc:   .res 1
sw_r:    .res 1                 ; the chooser's top left
sw_col:  .res 1
sw_i:    .res 1
sw_x:    .res 1
sw_h:    .res 1                 ; the swatch under the pointer ($FF none)
sw_in:   .res 1                 ;  inside the chooser (1)
sw_lr:   .res 1                 ; the pointer's cell last frame
sw_lc:   .res 1
sw_prev: .res 1                 ; the left button last frame
sw_buf:  .res SW_PN * 2         ; the cells under the chooser, their colours
        .popseg

; sw_at: sw_s, sw_c at row X, column Y; Y = 0
sw_at:  tya
        clc
        adc row_lo,x
        sta sw_s
        sta sw_c
        lda row_hi,x
        adc #0
        sta sw_s+1
        clc
        adc #>(COLRAM-SCREEN)
        sta sw_c+1
        ldy #0
        rts

sw_draw:
        sta sw_v
        lda #COL_BTN
        bcc :+
        lda #COL_SEL
:       sta sw_pc
        jsr sw_at
        lda sw_v                ; the swatch
        sta (sw_c),y
        iny
        sta (sw_c),y
        SW_LDA_EDGER
        sta (sw_s),y
        dey
        SW_LDA_EDGEL
        sta (sw_s),y
        lda sw_v                ; the name: a blank, 8 cells, a blank
        asl a
        asl a
        asl a
        tax
        ldy #2
        lda #SW_BLANK
@n:     sta (sw_s),y
        lda sw_pc
        sta (sw_c),y
        iny
        cpy #SW_FW-1
        beq @b
        lda sw_names,x
        inx
        bne @n                  ; (always)
@b:     lda #SW_BLANK
        sta (sw_s),y
        lda sw_pc
        sta (sw_c),y
        rts

sw_choose:
        sta sw_v0
        sta sw_f
        stx sw_fr
        sty sw_fc
        tya                     ; the chooser: at the field's column, inside
        cmp #40-SW_PW+1         ;  the screen
        bcc :+
        lda #40-SW_PW
:       sta sw_col
        txa                     ; under it, or over it
        clc
        adc #1
        cmp #SW_LAST-SW_PH+2
        bcc :+
        txa
        sec
        sbc #SW_PH
:       sta sw_r
        lda #0
        jsr sw_copy             ; (saved)
        jsr sw_show
        jsr mouse_cell          ; (the pointer where it is: a swatch is lit
        lda mc_row              ;  only when it moves onto one)
        sta sw_lr
        lda mc_col
        sta sw_lc
        lda in_p1
        and #MB_LEFT
        sta sw_prev
@loop:  jsr SW_TICK
        jsr GETIN
        beq @mouse
        ldx sw_f
        cmp #$1D                ; CRSR right
        bne :+
        inx
        jmp @key
:       cmp #$9D                ; CRSR left
        bne :+
        dex
        jmp @key                ; (round: the mask below)
:       cmp #$11                ; CRSR down, up: the other row
        beq @row
        cmp #$91
        bne :+
@row:   txa
        eor #8
        tax
        bpl @key
:       cmp #$0D                ; RETURN, SPACE
        beq @ok
        cmp #' '
        beq @ok
        cmp #$03                ; RUN/STOP, <-
        beq @cancel
        cmp #$5F
        beq @cancel
        bne @mouse
@key:   txa
        and #15
        jsr sw_lit
@mouse: lda mouse_on
        beq @loop
        jsr mouse_cell
        jsr sw_hit
        sta sw_h
        lda #0
        rol a
        sta sw_in
        lda mc_row              ; moved to another cell: the swatch under it
        cmp sw_lr               ;  lit
        bne :+
        lda mc_col
        cmp sw_lc
        beq @btn
:       lda mc_row
        sta sw_lr
        lda mc_col
        sta sw_lc
        lda sw_h
        bmi @btn
        jsr sw_lit
@btn:   lda in_p1
        and #MB_LEFT
        tax
        eor sw_prev
        stx sw_prev
        beq @lp                 ; no change
        txa
        beq @up
        lda sw_in               ; pressed: inside, nothing yet; outside:
        bne @lp                 ;  cancelled
        beq @cancel
@up:    lda sw_h                ; let go on a swatch: chosen
        bmi @lp
        jsr sw_lit
@ok:    jsr sw_end
        clc
        lda sw_f
        rts
@lp:    jmp @loop
@cancel:
        lda sw_v0
        jsr sw_lit
        jsr sw_end
        sec
        lda sw_v0
        rts

; sw_end: the cells put back, the field drawn lit
sw_end: lda #1
        jsr sw_copy
        lda sw_f
        ldx sw_fr
        ldy sw_fc
        sec
        jmp sw_draw

; sw_lit: A lit (when it was not): the chooser, the field, SW_HOOK
sw_lit: cmp sw_f
        beq @r
        sta sw_f
        jsr sw_show
.ifdef SW_HOOK
        lda sw_f
        jmp SW_HOOK
.endif
@r:     rts

; sw_hit: the swatch under the pointer (mc_row, mc_col) in A, $FF none;
; carry set: inside the chooser
sw_hit: lda mc_row
        sec
        sbc sw_r
        cmp #SW_PH
        bcs @out
        tax                     ; rows 0-1 the first 8, 2-3 the last
        lda mc_col
        sec
        sbc sw_col
        cmp #SW_PW
        bcs @out
        sbc #0                  ; (carry clear: - 1) columns 1-16
        cmp #16
        bcs @none
        lsr a
        cpx #2
        bcc :+
        ora #8
:       sec
        rts
@none:  lda #$FF
        sec
        rts
@out:   lda #$FF
        clc
        rts

; sw_show: the chooser with sw_f lit, the field with its colour
sw_show:
        ldx #0
@r:     stx sw_i
        txa
        clc
        adc sw_r
        tax
        ldy sw_col
        jsr sw_at
@c:     SW_LDA_GREY             ; the ground
        sta (sw_s),y
        lda #COL_BTN
        sta (sw_c),y
        tya                     ; columns 1-16: the swatches, 2 cells each
        sec
        sbc #1
        cmp #16
        bcs @n
        lsr a
        sta sw_x
        lda sw_f                ; the lit one's row (1, 2), column
        and #8
        lsr a
        lsr a
        lsr a
        adc #1                  ; (carry clear)
        ldx sw_i
        cpx #1                  ; a row of swatches
        beq @sw
        cpx #2
        beq @sw8
        sec                     ; the ground above or below the lit one?
        sbc sw_i
        cmp #1
        beq :+
        cmp #$FF
        bne @n
:       lda sw_f
        and #7
        cmp sw_x
        bne @n
        lda sw_f
        bpl @put                ; (always)
@sw8:   lda sw_x
        ora #8
        bne @put
@sw:    lda sw_x
@put:   sta (sw_c),y
        lda #SW_BLANK
        sta (sw_s),y
@n:     iny
        cpy #SW_PW
        bne @c
        ldx sw_i
        inx
        cpx #SW_PH
        bne @r
        lda sw_f
        ldx sw_fr
        ldy sw_fc
        sec
        jmp sw_draw

; sw_copy: A = 0 the cells under the chooser saved, else put back
sw_copy:
        sta sw_h                ; (not needed meanwhile)
        lda #0
        sta sw_x
        tax
@r:     stx sw_i
        txa
        clc
        adc sw_r
        tax
        ldy sw_col
        jsr sw_at
@c:     ldx sw_x
        lda sw_h
        bne @put
        lda (sw_s),y
        sta sw_buf,x
        lda (sw_c),y
        sta sw_buf+SW_PN,x
        jmp @n
@put:   lda sw_buf,x
        sta (sw_s),y
        lda sw_buf+SW_PN,x
        sta (sw_c),y
@n:     inc sw_x
        iny
        cpy #SW_PW
        bne @c
        ldx sw_i
        inx
        cpx #SW_PH
        bne @r
        rts

; the C64's names for its colours (the user's, 2026-12-13)
.macro sw_name str
        .repeat 8, i
          .if i < .strlen(str)
        .byte (.strat(str, i) & $3F) | $80
          .else
        .byte SW_BLANK
          .endif
        .endrepeat
.endmacro
sw_names:
        sw_name "BLACK"
        sw_name "WHITE"
        sw_name "RED"
        sw_name "CYAN"
        sw_name "PURPLE"
        sw_name "GREEN"
        sw_name "BLUE"
        sw_name "YELLOW"
        sw_name "ORANGE"
        sw_name "BROWN"
        sw_name "LT.RED"
        sw_name "DK.GREY"
        sw_name "GREY"
        sw_name "LT.GREEN"
        sw_name "LT.BLUE"
        sw_name "LT.GREY"
        .assert * - sw_names = 128, error, "swatch.inc: 16 names of 8"
