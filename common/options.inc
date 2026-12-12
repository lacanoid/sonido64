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
op_n:   .res 1                  ; its options, the controls' column
op_vc:  .res 1
op_f:   .res 1                  ; the focus: an option, OP_n (OK), n + 1
op_v:   .res OP_MAX             ; the values while it is open
op_e:   .res 8                  ; an option's 8 bytes (op_get)
op_x:   .res 1
op_y:   .res 1
op_y0:  .res 1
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
        adc #5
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
        lda #$FF
        sta op_mc

@draw:  jsr op_rows
@loop:  jsr OP_TICK
        bcs @click
        jsr GETIN
        beq @loop
        ldx op_f
        cmp #$03                ; RUN/STOP, <-: cancel
        beq @can
        cmp #$5F
        beq @can
        cmp #$11                ; CRSR down
        bne :+
        inx
        cpx op_n
        inx
        dex                     ; (n + 2: round to the first)
        bcc @fx
        cpx op_n
        beq @fx
        dex
        cpx op_n
        beq @f1
        ldx #0
        beq @fx
@f1:    inx
        inx
        cpx op_n                ; (n + 1 < n + 2: kept)
@fx:    stx op_f
        jmp @draw
:       cmp #$91                ; CRSR up
        bne :+
        dex
        bpl @fx
        ldx op_n
        inx
        bne @fx
:       cmp #$1D                ; CRSR right
        bne :+
        cpx op_n
        bcc @next
        ldx op_n
        inx
        bne @fx
:       cmp #$9D                ; CRSR left
        bne :+
        cpx op_n
        bcc @prev
        ldx op_n
        bcs @fx
:       cmp #$0D                ; RETURN, SPACE: the next; a button: it
        beq @do
        cmp #' '
        beq @do
        ldx op_n                ; a letter: its option's next value
@key:   dex
        bmi @loop
        pha
        jsr op_get
        pla
        cmp op_e+1
        bne @key
        stx op_f
        bcs @next               ; (equal: carry set)
@do:    cpx op_n
        bcc @next
        beq @ok
@can:   sec
        rts

@next:  jsr op_get              ; option X: the next value, round
        lda op_v,x
        cmp op_e+3
        bcc :+
        lda op_e+2
        sbc #1                  ; (carry set)
:       adc #1                  ; (carry clear)
@set:   sta op_v,x
        jmp @draw
@prev:  jsr op_get              ; the value before, round
        lda op_v,x
        cmp op_e+2
        beq :+
        bcc :+
        sbc #1
        bcs @set
:       lda op_e+3
        bcs @set
        bcc @set

@click: lda mc_col
        sta op_mc
        lda mc_row
        sec
        sbc fr_r
        sbc #2
        bcc @none
        tax
        cpx op_n
        bcc @opt
        dex                     ; the buttons' row: n + 1
        cpx op_n
        bne @none
        jsr op_btns
        ldx #$FF
        stx op_mc
        lda op_hs
        beq @ok
        cmp #1
        beq @can
        bne @loop
@opt:   stx op_f
        jsr op_row              ; (op_hs: the segment clicked)
        ldx op_f
        lda #$FF
        sta op_mc
        lda op_e
        beq @next               ; a check box: turned
        cmp #OP_NUM
        beq :+
        lda op_hs               ; one of several: the one clicked
        bpl @set
        bmi @draw
:       lda op_hs               ; a number: - or +
        beq @prev
        cmp #2
        beq @next
        bne @draw
@none:  lda #$FF
        sta op_mc
        jmp @loop

@ok:    ldy #0                  ; OK: the values back; A the changes
        sty op_k
        ldx op_n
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

; op_var: op_p at option X's variable (X kept, Y = 0)
op_var: jsr op_get
        lda op_e+4
        sta op_p
        lda op_e+5
        sta op_p+1
        ldy #0
        rts

; op_get: option X's 8 bytes in op_e (X kept)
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
        inx
        cpx op_n
        bcc :-
; op_btns: OK and CANCEL at the right of row n + 3 (op_hs: 0 OK, 1
; CANCEL under op_mc)
op_btns:
        lda #0
        sta op_k
        lda #$FF
        sta op_hs
        lda fr_c
        clc
        adc fr_w
        sbc #15-1               ; (carry clear: - 15)
        tax
        lda fr_r
        clc
        adc op_n
        adc #3
        jsr fr_at
        lda #<op_tok
        ldx #>op_tok
        ldy op_n
        jsr @b
        lda #FR_BLANK
        jsr fr_put
        lda #<op_tcan
        ldx #>op_tcan
        ldy op_n
        iny
@b:     sta op_p
        stx op_p+1
        lda #COL_BTN
        cpy op_f
        bne op_seg_y
        lda #COL_SEL
        bne op_seg_y

; op_row: option X (X kept); with op_mc a column, op_hs the segment there
op_row: jsr op_get
        lda #$FF
        sta op_hs
        lda op_e+1              ; its letter, as put on the screen
        beq :+
        ora #$80
:       sta op_kc
        lda #COL_PAPER
        cpx op_f
        bne :+
        lda #COL_SEL
:       sta fr_col
        txa
        clc
        adc fr_r
        adc #2
        pha
        ldx fr_c
        inx
        inx
        pla
        jsr fr_at
        lda op_e
        bne :++
        ldx op_x                ; a check box
        OP_LDA_BOX
        ldy op_v,x
        beq :+
        OP_LDA_BOXON
:       ldy #0
        jsr fr_put
        lda #FR_BLANK
        jsr fr_put
:       lda op_e+6              ; the label
        sta op_p
        lda op_e+7
        sta op_p+1
        jsr op_str
        ldx op_x
        lda op_e
        beq @r
        lda #COL_PAPER          ; blanks to the controls
        sta fr_col
:       lda #FR_BLANK
        jsr fr_put
        iny
        cpy op_vc
        dey
        dey                     ; (V counts from the frame: we are 2 in)
        bcc :-
        iny
        lda #0
        sta op_k
        sta op_kc
        lda op_e
        cmp #OP_NUM
        beq @num
:       ldx op_x                ; one of several: hi + 1 segments
        lda #COL_BTN
        ldy op_k
        cpy op_v,x
        bne :+
        lda #COL_SEL
:       ldy op_y
        jsr op_seg
        lda op_k
        cmp op_e+3
        bcc :--
        beq :--
@r:     rts
@num:   lda #<op_tmin           ; a number: - nnn +
        ldx #>op_tmin
        jsr @b
        ldx op_x
        lda op_v,x
        ldx #$A0                ; three digits, the first zeros blank
        stx op_num
        stx op_num+1
        ldx #2
:       ldy #$B0-1
        sec
:       iny
        sbc #10
        bcs :-
        adc #10
        pha
        tya                     ; (the tens: carried on)
        sec
        sbc #$B0
        ldy op_num+3            ; (the digit is A + $B0)
        sta op_num+3
        pla
        ora #$B0
        sta op_num,x
        lda op_num+3
        dex
        bmi :+
        beq :++
        cmp #0
        bne :--
        beq :+
:       ora #$B0                ; (the hundreds, if any)
        sta op_num
:       lda #0
        sta op_num+3
        lda #<op_num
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
; counted; op_hs = op_k if op_mc was in it
op_seg: sta fr_col
op_seg_y:
        sty op_y0
        lda #FR_BLANK
        jsr fr_put
        jsr op_str
        lda #FR_BLANK
        jsr fr_put
        sty op_y
        lda op_mc
        sec
        sbc fr_s                ; (the column: fr_s's low byte past the
        sec                     ;  row's start; see op_col)
        sbc op_col
        cmp op_y0
        bcc :+
        cmp op_y
        bcs :+
        lda op_k
        sta op_hs
:       inc op_k
        rts

; op_str: the string at op_p, at Y (op_p past its 0); the key letter
; (op_kc) in COL_KEY, once
op_str: sty op_y
        ldy #0
        lda (op_p),y
        inc op_p
        bne :+
        inc op_p+1
:       ldy op_y
        cmp #0
        beq :+
        jsr fr_put
        cmp op_kc               ; (A: the colour: never a letter's code)
        jmp op_str
:       rts

op_tok:  .byte $8F, $8B, 0      ; OK (reversed screen codes: the same in
op_tcan: .byte $83, $81, $8E, $83, $85, $8C, 0 ; every font) CANCEL
op_tmin: .byte $AD, 0           ; -
op_tpls: .byte $AB, 0           ; +
op_end:                         ; (make sizes)
