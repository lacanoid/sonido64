; ===========================================================================
; scrtest - SCREEN's test (docs/CONSOLE.md): what the driver reads
;
;   SCRTEST         the mouse as SCREEN has it, on the top line, until a
;                   key: X, Y, the buttons (B), the clicks (L left, D
;                   double, R right), the wheel (W), the cell (C: column,
;                   row), in hex
;   SCRTEST C       first the bitmap's colours (SCREEN BITMAP loaded): all
;                   16 inks on 3 papers, reversed too, scrolled up from the
;                   screen's bottom
;   SCRTEST S       (SCREEN FULL) a raster list of its own (SF_LIST): the
;                   screen in two colours, the lower half from row 12; it
;                   moves with the screen when it is dragged down
;
; Without SCREEN it says so and ends: a program uses its own mouse code
; then (ports.inc). Text only (CHROUT, PLOT, GETIN): the same in text mode
; and on the bitmap.
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
        .include "driver.inc"
        .include "screen.inc"

.define SCRTEST_VERSION "0.02"
VIC_BG0  = $D021

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"
        prog_info "+PNCEIODAK #T"

        .segment "CODE"

start:  jsr sc_find
        bcc :+
        ldx #t_none-t
        jmp msg
:       lda BUF                 ; SCRTEST C?
        bmi @loop0
        ldx COUNT
:       lda BUF,x
        inx
        cmp #' '
        beq :-
        cmp #'S'
        bne :+
        jsr split
        bcc @clr
        rts
:       cmp #'C'
        bne @clr
        jsr colours
        jmp @loop0
@clr:   lda #$93
        jsr CHROUT
@loop0: lda #0
        sta n_left
        sta n_dbl
        sta n_right
        sta SC_CLICK
        sta SC_WHEEL
        ldx #t_title-t
        jsr msg
@loop:  lda SC_TICK             ; once an IRQ
:       cmp SC_TICK
        beq :-
        lda SC_CLICK            ; the clicks, counted
        ldx #0
        stx SC_CLICK
        lsr a
        bcc :+
        inc n_left
:       lsr a
        bcc :+
        inc n_dbl
:       lsr a
        bcc :+
        inc n_right
:       ldx #0                  ; the top line
        ldy #0
        clc
        jsr PLOT
        lda #'X'
        ldx SC_X+1
        ldy SC_X
        jsr show
        lda #'Y'
        ldx SC_Y+1
        ldy SC_Y
        jsr show
        lda #'B'
        ldy SC_BTN
        jsr show1
        lda #'L'
        ldy n_left
        jsr show1
        lda #'D'
        ldy n_dbl
        jsr show1
        lda #'R'
        ldy n_right
        jsr show1
        lda #'W'
        ldy SC_WHEEL
        jsr show1
        lda #'C'
        ldx SC_COL
        ldy SC_ROW
        jsr show
        jsr GETIN
        beq @loop
        lda l_bg                ; the split off (if on): no list, one colour
        bmi :+
        sta VIC_BG0
        lda #0
        tay
        ldx #SF_LIST
        jsr sc_call
:       lda #13
        jmp CHROUT

; split: list B, the screen's background at its top, another from row 12
; (at 98, the line above it: no bad line); carry set: no FULL
split:  lda #$FF
        sta l_bg
        lda SC_PART
        cmp #2
        beq :+
        ldx #t_nofull-t
        jsr msg
        sec
        rts
:       lda VIC_BG0
        and #$0F
        sta l_bg
        lda #<l_split
        ldy #>l_split
        ldx #SF_LIST
        jsr sc_call
        clc
        rts
l_split: .word VIC_BG0          ; at the screen's top: its colour
l_bg:   .byte $FF               ;  ($FF: no split)
        .word 98                ; WAIT: 12 rows down, the line above
        .word VIC_BG0
        .byte 11                ;  dark grey
        .byte 0, 2              ; END

; show: A = a letter, X/Y = two bytes: "AXXYY " in hex; show1: Y alone
show:   jsr CHROUT
        txa
        jsr hex
        jmp :+
show1:  jsr CHROUT
:       tya
        jsr hex
        lda #' '
        jmp CHROUT
hex:    pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr :+
        pla
        and #$0F
:       ora #'0'
        cmp #'9'+1
        bcc :+
        adc #6
:       jmp CHROUT

; colours: the bitmap on, the screen filled from the bottom, then each
; paper's line with the 16 inks, and reversed
colours:
        lda SC_OUT+1
        bne :+
        ldx #t_nobmp-t
        jmp msg
:       lda #SC_BMP_ON
        jsr CHROUT
        lda #$93
        jsr CHROUT
        ldx #0
:       lda #13
        jsr CHROUT
        inx
        cpx #24
        bcc :-
        ldx #0                  ; the papers: black, white, blue, light grey
@pap:   stx pap
        lda #SC_PAPER_C
        jsr CHROUT
        lda papers,x
        jsr CHROUT
        lda #13                 ; (the new line: the paper, all of it)
        jsr CHROUT
        jsr inks
        ldx pap
        inx
        cpx #4
        bcc @pap
        lda #SC_PAPER_C         ; reversed, on blue
        jsr CHROUT
        lda #$1F
        jsr CHROUT
        lda #13
        jsr CHROUT
        lda #$12
        jsr CHROUT
        jsr inks
        lda #$92
        jsr CHROUT
        lda #$9A                ; the usual: light blue on blue
        jsr CHROUT
        lda #13
        jmp CHROUT

; inks: the 16 inks, 2 characters each
inks:   ldx #0
:       lda ink_codes,x
        jsr CHROUT
        lda #'A'
        jsr CHROUT
        txa
        and #$0F
        ora #'0'
        cmp #'9'+1
        bcc :+
        adc #6
:       jsr CHROUT
        inx
        cpx #16
        bcc :--
        rts

papers: .byte $90, $05, $1F, $9B
ink_codes: .byte $90, $05, $1C, $9F, $9C, $1E, $1F, $9E
        .byte $81, $95, $96, $97, $98, $99, $9A, $9B

; msg: the text at t+X (0 ends it), then RETURN
msg:    lda t,x
        beq :+
        jsr CHROUT
        inx
        bne msg
:       lda #13
        jmp CHROUT

        sc_code

t:
t_title:  .byte $0D, "SCRTEST ", SCRTEST_VERSION, ": SCREEN'S MOUSE, A KEY ENDS", 0
t_none:   .byte "?NO SCREEN (TYPE SCREEN FIRST)", 0
t_nobmp:  .byte "?NO BITMAP (SCREEN BITMAP)", 0
t_nofull: .byte "?NO FULL (SCREEN FULL)", 0

        .segment "BSS"
n_left:   .res 1
n_dbl:    .res 1
n_right:  .res 1
pap:      .res 1
sc_vec:   .res 2
