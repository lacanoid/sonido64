; ===========================================================================
; uisplit.inc - UILAB's SPLITS (S, or FX's SPLITS button; 0.21): a
; band of the screen, rows 6-19, in another font or mode than the window
; around it, split by a display list (common/raster.inc, docs/RASTER.md) as
; PUZZLE's board is (the user: "add some examples of split screen like
; this to uilab as well"). Four examples, 1-4 or their buttons on row 3,
; what each is on the status line:
;   1 PETSCII  the ROM's upper case set: block graphics, a city at night
;   2 LOWER    the ROM's lower case set: the C64's start, mixed case
;   3 ECM      extended background colour ($D011 bit 6): a code's two high
;              bits pick its background, $D021-$D024
;   4 MULTI    multicolour text ($D016 bit 4): cells of colour RAM 8-15
;              two pixels wide, in $D021, $D022, $D023 and their own
; The list's lines are in plain rows, 5 and 20 (blank paper, $A0: the same
; in every font and mode here; in ECM $A0 is a blank on $D023, set to the
; paper; in multicolour the paper is below 8, so hires): a few lines late
; never show. No bitmap: bank 0's bitmap places ($0000, $2000) hold
; UILAB's code and font (D, the screen dragged down, shows one: uidrag.inc).
; RUN/STOP, <-, RETURN or the close box: back, the VIC-II as it was.
; Needs uilab.s (at, putc, fill, status, tick, ...) and raster.inc before it.
; ===========================================================================

SPV_CTRL1 = $D011               ; the VIC-II: mode bits 5-6
SPV_CTRL2 = $D016               ;  multicolour bit 4
SPV_MEM   = $D018
SPV_BG0   = $D021               ; the backgrounds (ECM: 4; multicolour: 3)
SPV_BG1   = $D022
SPV_BG2   = $D023
SPV_BG3   = $D024
SP_TOP    = 6                   ; the band
SP_BOT    = 19
SP_LINE1  = 51 + 8*5 + 3        ; 94: in row 5 (lines 91-98)
SP_LINE2  = 51 + 8*20 + 3       ; 214: in row 20 (211-218)
SP_BROW   = 3                   ; the examples' buttons
SP_UC     = $14                 ; $D018: the screen at $0400, the ROM's
SP_LC     = $16                 ;  upper case set, its lower case set

        .segment "HICODE"

SPB_ROW = 11                     ; SPLITS' button on FX (not an item: the
SPB_COL = 20                     ;  items are 32 at most), S its key
SPB_W   = 11

; spl_button: SPLITS' button on FX (draw_all)
spl_button:
        ldx #SPB_ROW
        ldy #SPB_COL
        jsr at
        lda #COL_BTN
        sta pcol
        lda #<spt_btn
        ldx #>spt_btn
        jsr puts
        ldy #1                  ; its key
        lda #COL_KEY
        sta (cp),y
        rts

; spl_click: a click on no item (uilab.s click): on FX's SPLITS button,
; SPLITS. Carry clear
spl_click:
        lda tab
        cmp #4
        bne @r
        lda mc_row
        cmp #SPB_ROW
        bne @r
        lda mc_col
        sec
        sbc #SPB_COL
        cmp #SPB_W
        bcs @r
        jsr spl_demo
@r:     clc
        rts

; spl_demo: SPLITS, until back
spl_demo:
        lda focus
        sta spl_f
        lda SPV_CTRL1           ; the registers as found: kept, and the
        and #$7F                ;  list's tail (the chrome's)
        sta spl_keep
        sta spl_t11
        lda SPV_CTRL2
        sta spl_keep+1
        sta spl_t16
        lda SPV_MEM
        sta spl_keep+2
        sta spl_t18
        lda SPV_BG0
        sta spl_keep+3
        sta spl_t21
        lda SPV_BG1
        sta spl_keep+4
        lda SPV_BG2
        sta spl_keep+5
        lda SPV_BG3
        sta spl_keep+6
        lda #COL_PAPER          ; the tab's rows cleared, the help
        sta pcol
        lda #ROW_BOT
        sta tmp
        ldx #ROW_TOP
        jsr clear_rows
        lda #<spt_help
        ldx #>spt_help
        jsr texts_at
        ldx #0
        jsr spl_show
        ldx #<spl_l0
        ldy #>spl_l0
        jsr rs_start
@loop:  jsr tick
        bcc @key
        lda mc_btn
        cmp #MB_LEFT
        bne @loop
        lda mc_row
        bne :+
        lda mc_col              ; the close box: back
        beq @back
        bne @loop
:       cmp #SP_BROW
        bne @loop
        ldx #3                  ; the button there
        lda mc_col
:       cmp spl_bcol,x
        bcs @pick
        dex
        bpl :-
        bmi @loop
@key:   jsr GETIN
        beq @loop
        cmp #KEY_STOP
        beq @back
        cmp #KEY_BACK
        beq @back
        cmp #KEY_RET
        beq @back
        sec
        sbc #'1'
        cmp #4
        bcs @loop
        tax
@pick:  jsr spl_pick
        jmp @loop
@back:  jsr rs_stop
        lda spl_keep+1
        sta SPV_CTRL2
        lda spl_keep+2
        sta SPV_MEM
        lda spl_keep+3
        sta SPV_BG0
        lda spl_keep+4
        sta SPV_BG1
        lda spl_keep+5
        sta SPV_BG2
        lda spl_keep+6
        sta SPV_BG3
        lda spl_keep
        sta SPV_CTRL1
        jsr draw_all
        lda spl_f
        jsr set_focus
        lda #<spt_back
        ldx #>spt_back
        jmp status

; spl_pick: X the example: its list from the next frame, then drawn
spl_pick:
        stx spl_ex
        lda spl_lo,x
        ldy spl_hi,x
        tax
        jsr rs_set
        lda rs_frame
:       cmp rs_frame
        beq :-
        ldx spl_ex
        ; (on to spl_show)

; spl_show: X the example: the buttons, the band, the status line
spl_show:
        stx spl_ex
        lda spl_b1,x            ; ECM's, multicolour's other backgrounds
        sta SPV_BG1             ;  (hires shows none of them)
        lda spl_b2,x
        sta SPV_BG2
        lda spl_b3,x
        sta SPV_BG3
        ldx #3                  ; the buttons, the example's lit
@b:     stx spl_i
        lda #COL_BTN
        cpx spl_ex
        bne :+
        lda #COL_SEL
:       sta pcol
        ldy spl_bcol,x
        ldx #SP_BROW
        jsr at
        ldx spl_i
        lda spl_blo,x
        pha
        lda spl_bhi,x
        tax
        pla
        jsr puts
        ldy #1                  ; its key
        lda #COL_KEY
        sta (cp),y
        ldx spl_i
        dex
        bpl @b
        ldx spl_ex              ; the band: blank, in the example's ink
        lda spl_fcol,x
        sta pcol
        lda #0
        sta spl_or
        lda spl_lcs,x
        sta spl_lc
        lda #SP_TOP
        sta spl_r
:       ldx spl_r
        ldy #0
        jsr at
        ldx #40
        lda #$20                ; (a space: the band's $D021)
        jsr fill
        inc spl_r
        lda spl_r
        cmp #SP_BOT+1
        bcc :-
        ldx spl_ex              ; its picture
        lda spl_dlo,x
        sta spl_vec
        lda spl_dhi,x
        sta spl_vec+1
        jsr @call
        ldx spl_ex              ; and what it is
        lda spl_slo,x
        pha
        lda spl_shi,x
        tax
        pla
        jmp status
@call:  jmp (spl_vec)

; 1 PETSCII: a city at night (buildings from spl_hgt, lit windows), the
; moon and stars, a line of text
spl_d0: ldx #39
@c:     stx spl_i
        lda spl_hgt,x
        beq @n
        sta spl_h
        lda #SP_BOT
        sta spl_r
@r:     ldx spl_r
        ldy spl_i
        jsr at
        lda #11                 ; dark grey walls
        sta pcol
        lda spl_h
        cmp #1
        bne :+
        lda #$62                ; the roof: the cell's lower half
        bne @put
:       lda spl_r               ; a window in every other cell, lit in
        eor spl_i               ;  some
        and #1
        beq @wall
        lda spl_r
        cmp #SP_BOT
        beq @wall
        asl a
        adc spl_r
        adc spl_i
        and #4
        beq @wall
        lda #7
        sta pcol
@wall:  lda #$A0
@put:   jsr putc
        dec spl_r
        dec spl_h
        bne @r
@n:     ldx spl_i
        dex
        bpl @c
        lda #<spl_sky
        ldx #>spl_sky
        jsr spl_cells
        lda #<spt_d0
        ldx #>spt_d0
        jmp spl_texts

; 2 LOWER: the C64's start screen in the lower case set
spl_d1: lda #<spl_cur
        ldx #>spl_cur
        jsr spl_cells
        lda #<spt_d1
        ldx #>spt_d1
        jmp spl_texts

; 3 ECM: each row in one of the four backgrounds, a line saying which
spl_d2: lda #SP_TOP
        sta spl_r
@r:     lda spl_r
        sec
        sbc #SP_TOP
        and #3
        sta spl_i
        tax
        lda spl_eor,x
        sta spl_or
        lda spl_ecol,x
        sta pcol
        ldx spl_r
        ldy #0
        jsr at
        lda #$20
        ora spl_or
        ldx #40
        jsr fill
        ldx spl_r
        ldy #2
        jsr at
        ldx spl_i
        lda spl_elo,x
        pha
        lda spl_ehi,x
        tax
        pla
        jsr spl_puts
        inc spl_r
        lda spl_r
        cmp #SP_BOT+1
        bcc @r
        lda #0
        sta spl_or
        rts

; 4 MULTI: a line in hires, one in multicolour, then rows of cells (a
; block, a line, a blank, a checker) in colour RAM 8-15, a stripe of each
spl_d3: lda #<spt_d3
        ldx #>spt_d3
        jsr spl_texts
        lda #11
        sta spl_r
@r:     ldx spl_r
        ldy #0
        jsr at
@c:     sty spl_i
        tya
        lsr a
        lsr a
        clc
        adc spl_r
        and #7
        ora #8
        sta pcol
        lda spl_i
        and #3
        tax
        lda spl_mpat,x
        ldy spl_i
        jsr putc
        cpy #40
        bcc @c
        inc spl_r
        lda spl_r
        cmp #SP_BOT
        bcc @r
        rts

; texts_at: A/X a table of row, column, text (ASCII, 0); $FF: in our
; font, in pcol (uilab.s's texts)
texts_at:
        sta sptr
        stx sptr+1
        jmp texts

; spl_texts: A/X a table of row, column, colour, text (ASCII, 0); $FF at
; the end: in the band's font (spl_cv)
spl_texts:
        sta sptr
        stx sptr+1
@e:     ldy #0
        lda (sptr),y
        cmp #$FF
        beq @r
        tax
        iny
        lda (sptr),y
        sta spl_c
        iny
        lda (sptr),y
        sta pcol
        ldy spl_c
        jsr at
        lda sptr
        clc
        adc #3
        pha
        lda sptr+1
        adc #0
        tax
        pla
        jsr spl_puts            ; (sptr past its 0)
        jmp @e
@r:     rts

; spl_puts: A/X a text (ASCII, 0) at sp+Y in pcol, as spl_cv makes it;
; sptr after its 0
spl_puts:
        sta sptr
        stx sptr+1
@l:     sty spl_y
        ldy #0
        lda (sptr),y
        inc sptr
        bne :+
        inc sptr+1
:       ldy spl_y
        cmp #0
        beq @r
        jsr spl_cv
        jsr putc
        jmp @l
@r:     rts

; spl_cv: ASCII to a screen code of the ROM's sets, not reversed: a-z
; $01-$1A (the lower case set), A-Z $01-$1A in the upper case set, $41-$5A
; in the lower (spl_lc bit 7); then ORA spl_or (ECM's background)
spl_cv: cmp #$60
        bcc :+
        and #$1F
        bcs @o
:       cmp #$40
        bcc @o
        bit spl_lc
        bmi @o
        and #$3F
@o:     ora spl_or
        rts

; spl_cells: A/X a table of row, column, code, colour; $FF at the end
spl_cells:
        sta sptr
        stx sptr+1
@e:     ldy #0
        lda (sptr),y
        cmp #$FF
        beq @r
        tax
        iny
        lda (sptr),y
        pha
        iny
        lda (sptr),y
        sta spl_c
        iny
        lda (sptr),y
        sta pcol
        pla
        tay
        jsr at
        lda spl_c
        jsr putc
        lda sptr
        clc
        adc #4
        sta sptr
        bcc @e
        inc sptr+1
        bne @e
@r:     rts

; the display lists: the band's registers at SP_LINE1, the window's again
; at SP_LINE2 (spl_tail: as spl_demo found them), the KERNAL's IRQ
spl_l0: RS_WAIT SP_LINE1
        RS_POKE SPV_MEM, SP_UC
        RS_POKE SPV_BG0, 0
        RS_JUMP spl_tail
spl_l1: RS_WAIT SP_LINE1
        RS_POKE SPV_MEM, SP_LC
        RS_POKE SPV_BG0, 6
        RS_JUMP spl_tail
spl_l2: RS_WAIT SP_LINE1
        RS_POKE SPV_MEM, SP_UC
        RS_POKE SPV_BG0, 6
        RS_POKE SPV_CTRL1, $5B          ; ECM, the screen on, 25 rows
        RS_JUMP spl_tail
spl_l3: RS_WAIT SP_LINE1
        RS_POKE SPV_MEM, SP_UC
        RS_POKE SPV_BG0, 0
        RS_POKE SPV_CTRL2, $D8          ; multicolour, 40 columns
        RS_JUMP spl_tail
spl_tail:
        RS_WAIT SP_LINE2
spl_t18 = * + 2
        RS_POKE SPV_MEM, 0
spl_t21 = * + 2
        RS_POKE SPV_BG0, 0
spl_t11 = * + 2
        RS_POKE SPV_CTRL1, 0
spl_t16 = * + 2
        RS_POKE SPV_CTRL2, 0
        RS_KERNAL
        RS_END

; the examples
spl_lo:   .byte <spl_l0, <spl_l1, <spl_l2, <spl_l3
spl_hi:   .byte >spl_l0, >spl_l1, >spl_l2, >spl_l3
spl_dlo:  .byte <spl_d0, <spl_d1, <spl_d2, <spl_d3
spl_dhi:  .byte >spl_d0, >spl_d1, >spl_d2, >spl_d3
spl_slo:  .byte <spt_s0, <spt_s1, <spt_s2, <spt_s3
spl_shi:  .byte >spt_s0, >spt_s1, >spt_s2, >spt_s3
spl_blo:  .byte <spt_b0, <spt_b1, <spt_b2, <spt_b3
spl_bhi:  .byte >spt_b0, >spt_b1, >spt_b2, >spt_b3
spl_bcol: .byte 1, 13, 23, 31   ; the buttons' columns
spl_fcol: .byte 1, 14, 1, 1     ; the band's ink
spl_lcs:  .byte 0, $80, 0, 0    ; the lower case set
spl_b1:   .byte 0, 0, 2, 2      ; $D022: red
spl_b2:   .byte 0, 0, COL_PAPER, 7  ; $D023: ECM's the paper (the plain rows), yellow
spl_b3:   .byte 0, 0, 5, 0      ; $D024: green
spl_eor:  .byte $00, $40, $80, $C0  ; ECM: the codes' backgrounds
spl_ecol: .byte 1, 1, COL_INK, 1
spl_elo:  .byte <spt_e0, <spt_e1, <spt_e2, <spt_e3
spl_ehi:  .byte >spt_e0, >spt_e1, >spt_e2, >spt_e3
spl_mpat: .byte $A0, $42, $20, $66  ; multicolour: 11, 01/10, 00, 11/00
spl_hgt:  .byte 3, 3, 0, 6, 6, 6, 0, 2, 4, 4, 9, 9, 9, 0, 5, 5
          .byte 5, 5, 0, 3, 7, 7, 0, 4, 4, 4, 0, 0, 8, 8, 8, 8
          .byte 0, 2, 5, 5, 6, 6, 0, 3
spl_sky:  .byte 7, 33, $51, 7           ; the moon
          .byte 8, 4, $2E, 1, 9, 9, $2A, 15, 8, 17, $2E, 1, 11, 22, $2E, 15
          .byte 7, 27, $2E, 1, 10, 30, $2A, 7, 12, 2, $2E, 15, 10, 37, $2E, 1
          .byte 12, 15, $2E, 1, 9, 26, $53, 2   ; (a heart)
          .byte $FF
spl_cur:  .byte 17, 0, $A0, 14          ; the cursor
          .byte $FF

spt_help: .byte 21, 1, "A DISPLAY LIST: LINES 94 AND 214", 0
          .byte 22, 1, "1-4, CLICK: AN EXAMPLE. RUN/STOP: BACK", 0
          .byte $FF
spt_b0:   .byte " 1 PETSCII ", 0
spt_b1:   .byte " 2 LOWER ", 0
spt_b2:   .byte " 3 ECM ", 0
spt_b3:   .byte " 4 MULTI ", 0
spt_s0:   .byte "ROWS 6-19: THE ROM FONT, PETSCII", 0
spt_s1:   .byte "ROWS 6-19: THE ROM'S LOWER CASE SET", 0
spt_s2:   .byte "ROWS 6-19: EXTENDED BG, $D011 BIT 6", 0
spt_s3:   .byte "ROWS 6-19: MULTICOLOUR, $D016 BIT 4", 0
spt_back: .byte "SPLITS: BACK", 0
spt_btn:  .byte " SPLITS... ", 0
spt_d0:   .byte 6, 1, 14, "PETSCII IN THE ROM FONT", 0
          .byte $FF
spt_d1:   .byte 7, 4, 14, "**** COMMODORE 64 BASIC V2 ****", 0
          .byte 9, 1, 14, "64K RAM SYSTEM  38911 BASIC BYTES FREE", 0
          .byte 11, 0, 14, "READY.", 0
          .byte 13, 0, 14, "The ROM's lower case set: Upper and", 0
          .byte 14, 0, 14, "lower case, as the C64 writes them.", 0
          .byte 16, 0, 14, "READY.", 0
          .byte $FF
spt_e0:   .byte "$D021: CODES $00-$3F", 0
spt_e1:   .byte "$D022: CODES $40-$7F", 0
spt_e2:   .byte "$D023: CODES $80-$BF", 0
spt_e3:   .byte "$D024: CODES $C0-$FF", 0
spt_d3:   .byte 7, 2, 1, "HIRES: COLOUR RAM 0-7", 0
          .byte 9, 2, 14, "MULTICOLOUR: COLOUR RAM 8-15", 0
          .byte $FF

        .segment "BSS"
spl_keep: .res 7                ; $D011 $D016 $D018 $D021-$D024 as found
spl_f:    .res 1                ; the focus before
spl_ex:   .res 1                ; the example shown
spl_vec:  .res 2                ; its drawing
spl_i:    .res 1
spl_r:    .res 1
spl_h:    .res 1
spl_c:    .res 1
spl_y:    .res 1
spl_or:   .res 1                ; spl_cv: ORed in (ECM)
spl_lc:   .res 1                ;  bit 7: the lower case set
        .segment "HICODE"
