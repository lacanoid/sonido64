; ===========================================================================
; frame.inc - a dialog's frame (docs/GUI.md, Dialogs): a box with a title
; strip along its top, as the window's title bar, thin lines down its
; sides and along its bottom, its inside cleared; a shadow if wanted
;
;   fr_r, fr_c  its top left (the frame's own cells)
;   fr_w, fr_h  its size, the frame included (at least 3 x 3)
;   frame       A/X the title: codes as put on the screen, 0 at the end
;               (A/X = 0: none); drawn in the middle of the top row with
;               a blank on each side
;   fr_at       A a row, X a column: fr_s, fr_cl there; Y = 0
;   fr_put      A at (fr_s),Y in the colour fr_col; Y + 1
;
; The skin: the pieces are names from glyphs.inc for the program's font
; (GLYPHS_FONT), fixed when it is built:
;   CH_DLG_TL, CH_DLG_T, CH_DLG_TR   the top row: its ends, its run (the
;                                    title bar's stripes)
;   CH_DLG_L, CH_DLG_R               the sides
;   CH_DLG_BL, CH_DLG_B, CH_DLG_BR   the bottom row
; the title strip's colour COL_DLG_TITLE (chars14_mac: the paper, the
; font draws it; the ROM's graphics set: the title bar's colour), what is
; added to the title's codes (FR_TITLE_ADD: chars14_mac $C0, its text with
; a line along the top, $40-$7F; the ROM fonts 0), and FR_SHADOW = 1 for
; a shadow: the colour RAM of the cells one to the right and one below
; set to COL_SHADOW (the border's grey: what is under it still shows, in
; shade). Or at run time (a program that switches skins: UILAB): FR_STYLE,
; the address of 11 bytes: the eight pieces in the order above (TL T TR,
; L R, BL B BR), the title's colour, FR_TITLE_ADD, the shadow (0 or 1).
;
; Needs: SCREEN (on a page boundary), COLRAM, theme.inc's COL_PAPER and
; COL_FRAME (or COL_SHADOW); 4 bytes of zero page (fr_s, fr_cl), in the
; ZEROPAGE segment or FR_ZP: the program's own, not kept across a call.
; It draws over the screen; the program draws again what was under it
; when the dialog is done (a dialog is not saved under, to stay small).
; ===========================================================================

.ifndef COL_SHADOW
COL_SHADOW = COL_FRAME
.endif
.ifndef FR_BLANK
  .ifdef CH_BLOCK
FR_BLANK = CH_BLOCK
  .else
FR_BLANK = $A0                  ; a blank paper cell in every font
  .endif
.endif

.assert <SCREEN = 0, error, "frame.inc: SCREEN must start a page"

.ifdef FR_ZP
fr_s  = FR_ZP
fr_cl = FR_ZP + 2
.else
        .segment "ZEROPAGE"
fr_s:   .res 2
fr_cl:  .res 2
.endif

        .segment "BSS"
fr_r:   .res 1
fr_c:   .res 1
fr_w:   .res 1
fr_h:   .res 1
fr_col: .res 1                  ; the colour fr_put writes
fr_y:   .res 1                  ; the row being drawn
fr_lb:  .res 1                  ;  the last
fr_g:   .res 3                  ; its first piece, its run, its last
fr_t:   .res 1                  ; (fr_at: the row * 8, high byte)
fr_n:   .res 1

        .segment "CODE"

.ifndef FR_STYLE                ; the style from the names, when built
  .ifndef COL_DLG_TITLE
    .if GLYPHS_FONT = 1
COL_DLG_TITLE = COL_TITLE_ROM
    .else
COL_DLG_TITLE = COL_PAPER
    .endif
  .endif
  .ifndef FR_TITLE_ADD
    .if GLYPHS_FONT = 0
FR_TITLE_ADD = $C0              ; (- $40: the text with a line on top)
    .else
FR_TITLE_ADD = 0
    .endif
  .endif
  .ifndef FR_SHADOW
FR_SHADOW = 0
  .endif
FR_STYLE = fr_style
fr_style:
        .byte CH_DLG_TL, CH_DLG_T, CH_DLG_TR, CH_DLG_L, CH_DLG_R
        .byte CH_DLG_BL, CH_DLG_B, CH_DLG_BR
        .byte COL_DLG_TITLE, FR_TITLE_ADD, FR_SHADOW
.endif

frame:  sta @tp+1               ; (the title read by lda abs,x)
        stx @tp+2
        lda fr_r
        sta fr_y
        clc
        adc fr_h
        sbc #0                  ; (carry clear: - 1)
        sta fr_lb
        ldx #0                  ; the top row: TL T TR in the title's colour
        lda FR_STYLE+8
        jsr @line
@mid:   inc fr_y                ; the sides: L, blanks, R
        lda fr_y
        cmp fr_lb
        beq @bot
        lda FR_STYLE+3
        sta fr_g
        lda #FR_BLANK
        sta fr_g+1
        lda FR_STYLE+4
        sta fr_g+2
        lda #COL_PAPER
        jsr @row
        jmp @mid
@bot:   ldx #5                  ; the bottom row: BL B BR
        lda #COL_PAPER
        jsr @line

        lda @tp+2               ; the title, in the middle of the top row
        beq @shadow
        ldx #$FF
:       inx
        jsr @tp
        bne :-
        stx fr_n                ; its length
        inx
        inx
        txa
        eor #$FF
        sec
        adc fr_w                ; (fr_w - (n + 2)) / 2
        lsr a
        clc
        adc fr_c
        tax
        lda FR_STYLE+8
        sta fr_col
        lda fr_r
        jsr fr_at
        ldx #0
        lda #FR_BLANK
:       clc
        adc FR_STYLE+9
        jsr fr_put
        jsr @tp
        inx
        cmp #0
        bne :-
        lda #FR_BLANK
        clc
        adc FR_STYLE+9
        jsr fr_put

@shadow:
        lda FR_STYLE+10
        beq @r
        lda fr_c                ; the column on the right, from the second
        clc                     ;  row to the one below the box
        adc fr_w
        tax
        lda fr_r
        sta fr_y
:       inc fr_y
        lda fr_y
        jsr fr_at
        lda #COL_SHADOW
        sta (fr_cl),y
        lda fr_y
        cmp fr_lb
        bcc :-
        beq :-
        ldx fr_c                ; the row below, from the second column
        inx
        jsr fr_at
        lda #COL_SHADOW
        ldy fr_w
        dey
:       sta (fr_cl),y
        dey
        bpl :-
@r:     rts

@tp:    lda $FFFF,x             ; (the title's address, set above)
        rts

@line:  sta fr_n                ; pieces X, X+1, X+2 of the style
        lda FR_STYLE,x
        sta fr_g
        lda FR_STYLE+1,x
        sta fr_g+1
        lda FR_STYLE+2,x
        sta fr_g+2
        lda fr_n
@row:   sta fr_col              ; fr_g's three, in colour A, on row fr_y
        ldx fr_c
        lda fr_y
        jsr fr_at
        lda fr_g
        jsr fr_put
:       lda fr_g+1
        jsr fr_put
        iny
        cpy fr_w
        dey
        bcc :-
        lda fr_g+2
        jmp fr_put

; fr_at: fr_s, fr_cl at row A, column X (SCREEN + A * 40 + X); Y = 0
fr_at:  ldy #0
        sty fr_t
        asl a                   ; * 8 (A < 32)
        asl a
        asl a
        sta fr_s
        asl a                   ; * 32
        rol fr_t
        asl a
        rol fr_t
        adc fr_s                ; * 40 (carry clear)
        bcc :+
        inc fr_t
        clc
:       sta fr_s
        txa
        adc fr_s
        sta fr_s
        sta fr_cl
        lda fr_t
        adc #>SCREEN
        sta fr_s+1
        adc #>(COLRAM-SCREEN)
        sta fr_cl+1
        rts

; fr_put: A at (fr_s),Y, fr_col at (fr_cl),Y; Y + 1
fr_put: sta (fr_s),y
        lda fr_col
        sta (fr_cl),y
        iny
        rts
fr_end:                         ; (make sizes)
