; ===========================================================================
; options.inc - an options dialog (docs/GUI.md, Dialogs): a list of
; options in a frame (frame.inc), OK and CANCEL; modal
;
;   options     A/X the table (below). Returns carry clear: OK, the
;               values written back, A = how many changed (Z: none);
;               carry set: cancelled, nothing written. The screen is
;               left as it is: the program draws again.
;
; The table:
;       .byte N, W, V           ; N options (1-OP_MAX), the dialog W cells
;                               ;  wide, the controls' column V (from
;                               ;  its left edge)
;       .addr title             ; the title (codes, 0 at the end)
;   then N options, 8 bytes each:
;       .byte type, key, lo, hi ; type; key: a letter (as GETIN gives
;                               ;  it, 'A'-'Z') or 0; the range lo-hi
;       .addr var               ; a byte, the value
;       .addr label             ; codes, 0 at the end
;   OP_ON   a check box before the label; lo 0, hi 1
;   OP_ONE  one of several: the label, then hi + 1 strings after it (lo
;           0), shown side by side as one control, the chosen one lit
;   OP_NUM  a number lo-hi (0-255): - and + buttons, the value between
; The strings are in the codes put on the screen (fcode in chars14_mac,
; $80 + the screen code in the ROM fonts): the same codes for text.
;
; The dialog: in the middle of the screen, N + 5 rows high: the title
; strip, a blank row, the options, a blank row, OK and CANCEL at the
; right, the frame's bottom. Keys: CRSR up/down the focus (the options,
; then OK, CANCEL), CRSR left/right the value down, up (on the buttons:
; OK, CANCEL), SPACE or RETURN the next value (on a button: it), a
; letter the next value of its option (its letter shown in COL_KEY),
; RUN/STOP or <- CANCEL. The values go round (the last, then the
; first). Mouse: a click on a check box's row turns it, on one of
; several chooses it, on - or + steps the number, on OK or CANCEL.
;
; Needs: frame.inc (included here unless the program has: FR_INCLUDED),
; and from the program: GETIN; OP_TICK, a routine that waits a frame
; (the pointer moving) and returns carry set for a click of the left
; button at mc_row, mc_col (ports.inc's names); COL_PAPER, COL_SEL,
; COL_BTN, COL_KEY (theme.inc); CH_BOX, CH_BOX_ON (glyphs.inc), or at run
; time OP_BOX, OP_BOX_ON: the addresses of the two glyphs; 2 bytes of
; zero page (op_p) in the ZEROPAGE segment or OP_ZP.
; ===========================================================================

.ifndef FR_INCLUDED
FR_INCLUDED = 1
        .include "frame.inc"
.endif
.ifndef OP_MAX
OP_MAX = 8
.endif
OP_ON  = 0
OP_ONE = 1
OP_NUM = 2

.ifdef OP_BOX
.define OP_LDA_BOX   lda OP_BOX
.define OP_LDA_BOXON lda OP_BOX_ON
.else
.define OP_LDA_BOX   lda #CH_BOX
.define OP_LDA_BOXON lda #CH_BOX_ON
.endif

.ifdef OP_ZP
op_p = OP_ZP
.else
        .segment "ZEROPAGE"
op_p:   .res 2
.endif

        .segment "BSS"
op_tab: .res 2                  ; the table
op_n:   .res 1                  ; its options
op_n2:  .res 1                  ;  + 2: the focus stops (OK, CANCEL)
op_vc:  .res 1                  ; the controls' column
op_f:   .res 1                  ; the focus: an option, n (OK), n + 1
op_v:   .res OP_MAX             ; the values while it is open
op_e:   .res 8                  ; an option's 8 bytes (op_get)
op_x:   .res 1
op_y:   .res 1
op_y0:  .res 1
op_org: .res 1                  ; the column Y counts from
op_k:   .res 1                  ; the segment being drawn
op_kc:  .res 1                  ; the label's key letter (its code)
op_mc:  .res 1                  ; a click's column ($FF: none)
op_hs:  .res 1                  ;  the segment it was on ($FF: none)
op_num: .res 4                  ; a number as text

        .segment "CODE"

options:
        sta op_tab
        stx op_tab+1
        sta op_p
        stx op_p+1
        ldy #0
        lda (op_p),y            ; N, W, V, the title
        sta op_n
        clc
        adc #2
        sta op_n2
        adc #3
        sta fr_h
        eor #$FF
        sec
        adc #25
        lsr a
        sta fr_r
        iny
        lda (op_p),y
        sta fr_w
        eor #$FF
        sec
        adc #40
        lsr a
        sta fr_c
        iny
        lda (op_p),y
        sta op_vc
        iny
        lda (op_p),y
        pha
        iny
        lda (op_p),y
        tax
        pla
        jsr frame
        ldx op_n                ; the values
@get:   dex
        bmi :+
        jsr op_var
        lda (op_p),y
        sta op_v,x
        jmp @get
:       lda #0
        sta op_f
@none:  lda #$FF
        sta op_mc
@draw:  jsr op_rows
@loop:  jsr OP_TICK
        bcs :+
        jmp @keys
:
        lda mc_col              ; a click: inside the frame?
        sta op_mc
        sec
        sbc fr_c
        cmp fr_w
        bcs @none
        lda mc_row
        sec
        sbc fr_r
        bcc @none
        sbc #2
        bcc @none
        tax
        cpx op_n
        bcc @opt
        dex                     ; the buttons' row: n + 1
        cpx op_n
        bne @none
        jsr op_btns
        lda op_hs
        beq @ok
        cmp #1
        beq @can
        bne @none
@opt:   stx op_f
        jsr op_row              ; (op_hs: the segment clicked)
        ldx op_f
        lda #$FF
        sta op_mc
        lda op_e
        beq @next               ; a check box: turned
        lda op_hs
        cmp #$FF
        beq @draw
        ldy op_e
        cpy #OP_NUM
        bne @set                ; one of several: the one clicked
        cmp #1                  ; a number: - or +
        bcc @prev
        beq @draw

@next:  jsr op_get              ; option X: the next value; the last: the
        lda op_v,x              ;  first
        cmp op_e+3
        bcs :+
        adc #1                  ; (carry clear)
        bcc @set
:       lda op_e+2
        bcs @set
@prev:  jsr op_get              ; the value before; the first: the last
        lda op_v,x
        cmp op_e+2
        beq :+
        bcc :+
        sbc #1                  ; (carry set)
        bcs @set
:       lda op_e+3
@set:   sta op_v,x
        jmp @draw

@ok:    ldx op_n                ; OK: the values back; A the changes
        lda #0
        sta op_k
:       dex
        bmi :+
        jsr op_var
        lda op_v,x
        cmp (op_p),y
        beq :-
        sta (op_p),y
        inc op_k
        bne :-
:       lda op_k
        clc
        rts
@can:   sec
        rts

@keys:  jsr GETIN
        beq @loop2
        ldx op_f
        cmp #$03                ; RUN/STOP, <-: cancel
        beq @can
        cmp #$5F
        beq @can
        cmp #$11                ; CRSR down: the next, round
        bne :+
        inx
        cpx op_n2
        bcc @fx
        ldx #0
        beq @fx
:       cmp #$91                ; CRSR up
        bne :+
        dex
        bpl @fx
        ldx op_n2
@last:  dex
@fx:    stx op_f
        jmp @draw
:       cmp #$1D                ; CRSR right: up; on the buttons CANCEL
        bne :+
        cpx op_n
        bcc @next2
        ldx op_n2
        bcs @last
:       cmp #$9D                ; CRSR left: down; on the buttons OK
        bne :+
        cpx op_n
        bcc @prev2
        ldx op_n
        bcs @fx
:       cmp #$0D                ; RETURN, SPACE: the next; a button: it
        beq @do
        cmp #' '
        beq @do
        ldx op_n                ; a letter: its option's next value
@key:   dex
        bmi @loop2
        pha
        jsr op_get
        pla
        cmp op_e+1
        bne @key
        stx op_f
        beq @next2
@do:    cpx op_n
        bcc @next2
        beq @ok2
        bne @can
@ok2:   jmp @ok
@prev2: jmp @prev
@next2: jmp @next
@loop2: jmp @loop

; op_var: op_p at option X's variable (X kept, Y = 0)
op_var: jsr op_get
        lda op_e+4
        sta op_p
        lda op_e+5
        sta op_p+1
        ldy #0
        rts

; op_get: option X's 8 bytes in op_e (X kept, op_x = X)
op_get: stx op_x
        lda op_tab
        sta op_p
        lda op_tab+1
        sta op_p+1
        txa
        asl a
        asl a
        asl a
        adc #5+7                ; (its last byte; carry clear)
        tay
        ldx #7
:       lda (op_p),y
        sta op_e,x
        dey
        dex
        bpl :-
        ldx op_x
        rts

; op_rows: every option, then the buttons
op_rows:
        ldx #0
:       jsr op_row
        ldx op_x
        inx
        cpx op_n
        bcc :-
; op_btns: OK and CANCEL at the right of row n + 3; op_hs 0 (OK) or 1
; (CANCEL) if op_mc is on one
op_btns:
        lda #0
        sta op_k
        sta op_kc
        sta op_y
        lda #$FF
        sta op_hs
        lda fr_c
        clc
        adc fr_w
        sbc #15-1               ; (carry clear: - 15)
        tax
        stx op_org
        lda fr_r
        clc
        adc op_n
        adc #3
        jsr fr_at
        lda #<op_tok
        ldx #>op_tok
        ldy op_n
        jsr @b
        lda #COL_PAPER
        sta fr_col
        lda #FR_BLANK
        jsr fr_put
        sty op_y
        lda #<op_tcan
        ldx #>op_tcan
        ldy op_n2
        dey
@b:     sta op_p
        stx op_p+1
        lda #COL_BTN
        cpy op_f
        bne :+
        lda #COL_SEL
:       ldy op_y
        jmp op_seg

; op_row: option X (op_x = X); with op_mc a column, op_hs the segment
; there ($FF: none)
op_row: jsr op_get
        lda #$FF
        sta op_hs
        lda op_e+1              ; its letter, as put on the screen
        beq :+
        clc
        adc #$40
:       sta op_kc
        lda #COL_PAPER          ; focused: lit
        cpx op_f
        bne :+
        lda #COL_SEL
:       sta fr_col
        txa
        clc
        adc fr_r
        adc #2
        ldx fr_c
        inx
        inx
        stx op_org
        jsr fr_at
        lda op_e
        bne @lbl
        ldx op_x                ; a check box, then its label
        OP_LDA_BOX
        ldy op_v,x
        beq :+
        OP_LDA_BOXON
:       ldy #0
        jsr fr_put
        lda #FR_BLANK
        jsr fr_put
@lbl:   lda op_e+6              ; the label
        sta op_p
        lda op_e+7
        sta op_p+1
        jsr op_str
        lda op_e
        beq @r
        lda #COL_PAPER          ; blanks to the controls (V counts from
        sta fr_col              ;  the frame's edge, Y from 2 in)
:       tya
        clc
        adc #2
        cmp op_vc
        bcs :+
        lda #FR_BLANK
        jsr fr_put
        jmp :-
:       sty op_y
        lda #0
        sta op_k
        sta op_kc
        lda op_e
        cmp #OP_NUM
        beq @num
@seg:   ldx op_x                ; one of several: hi + 1 segments, the
        ldy #COL_BTN            ;  chosen one lit
        lda op_v,x
        cmp op_k
        bne :+
        ldy #COL_SEL
:       tya
        ldy op_y
        jsr op_seg
        lda op_e+3
        cmp op_k
        bcs @seg
@r:     rts

@num:   lda #<op_tmin           ; a number: - nnn +
        ldx #>op_tmin
        jsr @b
        ldx op_x
        lda op_v,x
        ldx #$B0-1              ; the hundreds
        sec
:       inx
        sbc #100
        bcs :-
        adc #100                ; (carry clear)
        stx op_num
        ldx #$B0-1              ; the tens, the ones
        sec
:       inx
        sbc #10
        bcs :-
        adc #10+$B0             ; (carry clear)
        stx op_num+1
        ldx #0
        stx op_num+3
        sta op_num+2
        lda #$B0                ; leading zeros blank
        cmp op_num
        bne :+
        ldx #FR_BLANK
        stx op_num
        cmp op_num+1
        bne :+
        stx op_num+1
:       lda #<op_num
        ldx #>op_num
        sta op_p
        stx op_p+1
        lda #COL_PAPER
        ldy op_y
        jsr op_seg
        lda #<op_tpls
        ldx #>op_tpls
@b:     sta op_p
        stx op_p+1
        lda #COL_BTN
        ldy op_y
; op_seg: a blank, the string at op_p, a blank, in colour A, at Y; op_k
; + 1; op_hs = op_k if op_mc was on it; op_y = Y after it
op_seg: sta fr_col
        sty op_y0
        lda #FR_BLANK
        jsr fr_put
        jsr op_str
        lda #FR_BLANK
        jsr fr_put
        sty op_y
        lda op_mc
        sec
        sbc op_org
        cmp op_y0
        bcc :+
        cmp op_y
        bcs :+
        lda op_k
        sta op_hs
:       inc op_k
        rts

; op_str: the string at op_p, at Y (op_p past its 0); the key letter
; (op_kc) in COL_KEY, the first time
op_str: sty op_y
        ldy #0
        lda (op_p),y
        inc op_p
        bne :+
        inc op_p+1
:       ldy op_y
        cmp #0
        beq @r
        cmp op_kc
        php
        jsr fr_put
        plp
        bne op_str
        dey
        lda #COL_KEY
        sta (fr_cl),y
        iny
        lda #0
        sta op_kc
        beq op_str
@r:     rts

op_tok:  .byte $8F, $8B, 0      ; OK, CANCEL (reversed screen codes: the
op_tcan: .byte $83, $81, $8E, $83, $85, $8C, 0 ; same in every font)
op_tmin: .byte $AD, 0           ; -
op_tpls: .byte $AB, 0           ; +
op_end:                         ; (make sizes)
