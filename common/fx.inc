; ===========================================================================
; fx.inc - transitions: a short effect from one screen to the next, when
; a program opens (from Minibench) or closes (docs/GUI.md, Transitions)
;
; Every one lasts the standard 400 ms: 20 frames on PAL, 24 on NTSC
; (app_caps, common/app.inc), timed by the raster (the bottom border),
; and leaves the screen in one state: every cell a blank (FX_BLANK) in
; the colour fx_paper. The program then draws its own screen.
;
; Which are built: the program defines the ones it uses before including
; (it pays only for those):
;   FX_ZOOM      a box growing from a cell to the whole screen (open), or
;                the screen shrinking into it (close), its edge lit: the
;                Mac's zoom (fx_row, fx_col: the cell, a file's row)
;   FX_FADE      the colours through the C64's brightness order to white
;                (open) or black (close), half the screen a frame
;   FX_BLINDS    vertical blinds: four bands of ten columns closing
;   FX_DISSOLVE  the cells in a random order (a 10-bit LFSR), ~50 a frame
;   FX_TVOFF     a TV switched off: the picture shut from the top and the
;                bottom to the middle row, a bright line shrinking to a dot
; Entry points: fx_zoom, fx_fade, fx_blinds, fx_dissolve, fx_tvoff. Before
; a call: fx_dir (0 open, 1 close), fx_paper (the colour it ends in), and
; for the zoom fx_row, fx_col. They return after the 400 ms; fx_n holds
; the frames.
;
; The skin: only names, a blank cell (FX_BLANK: CH_BLOCK if the program
; has it, else $A0, the same in every skin) and theme colours (COL_SEL
; the zoom's edge, FX_EDGE; the TV's dark and bright, from COL_INK and
; COL_PAPER as the theme is light or dark). The fade's two 16-byte tables
; are the C64's palette in brightness order, not skin colours.
; Needs: SCREEN (on a page), COLRAM, app_caps (app.inc), theme.inc; zero
; page: 4 bytes (FX_ZP: the program's own, not kept across a call; else
; in the ZEROPAGE segment).
; ===========================================================================

.ifndef FX_BLANK
  .ifdef CH_BLOCK
FX_BLANK = CH_BLOCK
  .else
FX_BLANK = $A0
  .endif
.endif
.ifndef FX_EDGE
FX_EDGE = COL_SEL
.endif
.if THEME_IS_DARK
FX_BRIGHT = COL_INK
FX_DARK   = COL_PAPER
.else
FX_BRIGHT = COL_PAPER
FX_DARK   = COL_INK
.endif
FX_N_PAL  = 20                  ; 400 ms
FX_N_NTSC = 24
FX_CTRL1  = $D011               ; the VIC-II: bit 7, raster line bit 8
FX_LFSR   = $0240               ; x^10 + x^7 + 1: all of 1-1023

.assert <SCREEN = 0, error, "fx.inc: SCREEN must start a page"

.ifdef FX_ZP
fx_s  = FX_ZP                   ; a row on the screen
fx_cp = FX_ZP + 2               ;  and in colour RAM
.else
        .segment "ZEROPAGE"
fx_s:   .res 2
fx_cp:  .res 2
.endif

        .segment "BSS"
fx_dir:   .res 1                ; 0 open, 1 close
fx_paper: .res 1                ; the colour it ends in
fx_row:   .res 1                ; the zoom's cell
fx_col:   .res 1
fx_n:     .res 1                ; frames (20 PAL, 24 NTSC)
fx_k:     .res 1                ; this frame
fx_acc:   .res 2                ; the progress (its high byte: 0-255)
fx_stp:   .res 2
fx_t:     .res 1                ; fx_rect's rows [t, b), columns [l, r)
fx_b:     .res 1
fx_l:     .res 1
fx_r:     .res 1
fx_ot:    .res 4                ; fx_frame's outer box (t b l r)
fx_it:    .res 4                ;  and inner
fx_cc:    .res 1                ; the colour fx_rect fills with
fx_code:  .res 1
fx_m:     .res 1
fx_q:     .res 1
fx_i:     .res 1
fx_e:     .res 1
fx_p:     .res 1
fx_v:     .res 2                ; the dissolve's LFSR
fx_bx:    .res 4                ; the zoom's box (t b l r)
fx_pb:    .res 4                ;  what was cleared
fx_w:     .res 1                ; the blinds', the TV's: what was cleared

        .segment "CODE"

; fx_run: the callback X/Y (lo/hi) once a frame with A = the progress
; (0-255), the last frame the screen cleared
fx_run: stx @cb+1
        sty @cb+2
        ldx #1
        bit app_caps            ; (CM_PAL: bit 7)
        bmi :+
        dex
:       lda fx_nt,x
        sta fx_n
        lda fx_sl,x
        sta fx_stp
        lda fx_sh,x
        sta fx_stp+1
        lda #0
        sta fx_k
        sta fx_acc
        sta fx_acc+1
@f:     jsr fx_wait
        inc fx_k
        lda fx_k
        cmp fx_n
        bcs @end
        lda fx_acc
        clc
        adc fx_stp
        sta fx_acc
        lda fx_acc+1
        adc fx_stp+1
        sta fx_acc+1
@cb:    jsr @cb                 ; (the callback: in RAM, changed)
        jmp @f
@end:   lda fx_paper            ; the whole screen
        sta fx_cc
        lda #0
        sta fx_t
        sta fx_l
        lda #25
        sta fx_b
        lda #40
        sta fx_r
fx_rect0:
        lda #FX_BLANK
; fx_rect: rows [fx_t, fx_b), columns [fx_l, fx_r) all A, in fx_cc
fx_rect:
        sta fx_code
        lda fx_l
        cmp fx_r
        bcs @x
        ldx fx_t
        cpx fx_b
        bcs @x
        jsr fx_line
@r:     ldy fx_l
@c:     lda fx_code
        sta (fx_s),y
        lda fx_cc
        sta (fx_cp),y
        iny
        cpy fx_r
        bcc @c
        lda fx_s                ; the next row
        adc #40-1               ; (carry set)
        sta fx_s
        sta fx_cp
        bcc :+
        inc fx_s+1
        inc fx_cp+1
:       inx
        cpx fx_b
        bcc @r
@x:     rts

; fx_line: fx_s, fx_cp at row X (keeps X)
fx_line:
        stx fx_m
        txa
        asl a
        asl a
        adc fx_m                ; * 5 (carry clear)
        sta fx_s
        lda #0
        asl fx_s                ; * 8
        rol a
        asl fx_s
        rol a
        asl fx_s
        rol a
        adc #>SCREEN            ; (carry clear)
        sta fx_s+1
        adc #>(COLRAM-SCREEN)
        sta fx_cp+1
        lda fx_s
        sta fx_cp
        rts

; fx_wait: the next frame (the raster into the bottom border)
fx_wait:
:       bit FX_CTRL1
        bmi :-
:       bit FX_CTRL1
        bpl :-
        rts

fx_nt:  .byte FX_N_NTSC, FX_N_PAL
fx_sl:  .byte <((65536 + FX_N_NTSC - 1) / FX_N_NTSC), <((65536 + FX_N_PAL - 1) / FX_N_PAL)
fx_sh:  .byte >((65536 + FX_N_NTSC - 1) / FX_N_NTSC), >((65536 + FX_N_PAL - 1) / FX_N_PAL)

.if .defined(FX_ZOOM) .or .defined(FX_BLINDS) .or .defined(FX_TVOFF)
; fx_scale: A = A * Y / 256
fx_scale:
        sty fx_m
        sta fx_q
        lda #0
        ldx #8
        lsr fx_q
@l:     bcc :+
        clc
        adc fx_m
:       ror a
        ror fx_q
        dex
        bne @l
        rts
.endif
fx_core_end:

; ---------------------------------------------------------------------------
.ifdef FX_ZOOM
fx_zoom:
        lda fx_row              ; what is done: open, nothing (the cell);
        sta fx_pb               ;  close, nothing (the screen)
        sta fx_pb+1
        lda fx_col
        sta fx_pb+2
        sta fx_pb+3
        ldx #3
@i:     lda fx_dir
        beq @go
        lda fx_zscr,x
        sta fx_pb,x
        dex
        bpl @i
@go:    ldx #<@cb
        ldy #>@cb
        jmp fx_run
@cb:    ldx fx_dir              ; close: the box shrinks
        beq :+
        eor #$FF
:       sta fx_p
        lda fx_row              ; the box at fx_p: rows, columns
        ldy #24
        jsr fx_span
        stx fx_bx
        sta fx_bx+1
        lda fx_col
        ldy #39
        jsr fx_span
        stx fx_bx+2
        sta fx_bx+3
        ldx #3                  ; cleared: open, the box less what was;
@c:     ldy fx_dir              ;  close, what was less the box (only the
        bne @cl                 ;  new cells: fast)
        lda fx_bx,x
        sta fx_ot,x
        lda fx_pb,x
        sta fx_it,x
        jmp @n
@cl:    lda fx_pb,x
        sta fx_ot,x
        lda fx_bx,x
        sta fx_it,x
@n:     dex
        bpl @c
        lda fx_paper
        jsr fx_frame
        ldx #3                  ; its edge; what is done now
@e:     lda fx_bx,x
        sta fx_ot,x
        sta fx_pb,x
        clc
        adc fx_zin,x
        sta fx_it,x
        ldy fx_dir
        bne :+
        sta fx_pb,x             ; (open: inside the edge)
:       dex
        bpl @e
        lda #FX_EDGE
; fx_frame: fx_ot's box less fx_it's, in colour A
fx_frame:
        sta fx_cc
        lda fx_ot               ; the top
        sta fx_t
        lda fx_it
        sta fx_b
        lda fx_ot+2
        sta fx_l
        lda fx_ot+3
        sta fx_r
        jsr fx_rect0
        lda fx_it+1             ; the bottom
        sta fx_t
        lda fx_ot+1
        sta fx_b
        jsr fx_rect0
        lda fx_it               ; the left
        sta fx_t
        lda fx_it+1
        sta fx_b
        lda fx_it+2
        sta fx_r
        jsr fx_rect0
        lda fx_it+3             ; the right
        sta fx_l
        lda fx_ot+3
        sta fx_r
        jmp fx_rect0
; the span of the box at fx_p from the cell A to the last cell Y: X its
; first, A past its last
fx_span:
        sta fx_e
        sty fx_i
        tay
        lda fx_p
        jsr fx_scale
        eor #$FF
        sec
        adc fx_e
        pha
        lda fx_i
        sec
        sbc fx_e
        tay
        lda fx_p
        jsr fx_scale
        sec
        adc fx_e
        tay
        pla
        tax
        tya
        rts
fx_zscr: .byte 0, 25, 0, 40
fx_zin:  .byte 1, $FF, 1, $FF
fx_zoom_end:
.endif

; ---------------------------------------------------------------------------
.ifdef FX_FADE
fx_fade:
        ldx #<@cb
        ldy #>@cb
        jmp fx_run
@cb:    lda fx_dir              ; open: lighter, close: darker
        asl a
        asl a
        asl a
        asl a
        sta fx_i
        lda #0
        sta fx_cp
        lda fx_k                ; half the colour RAM a frame
        and #1
        asl a
        adc #>COLRAM
        sta fx_cp+1
        lda #2
        sta fx_e
@p:     ldy #0
@l:     lda (fx_cp),y
        and #$0F
        ora fx_i
        tax
        lda @luma,x
        sta (fx_cp),y
        iny
        bne @l
        inc fx_cp+1
        dec fx_e
        bne @p
        rts
; two steps brighter, two darker, in the order 0 6 9 11 2 4 8 12 14 10 5
; 15 3 7 13 1
@luma:  .byte 9, 1, 8, 13, 12, 3, 11, 1, 14, 2, 15, 4, 10, 1, 5, 7
        .byte 0, 7, 9, 5, 11, 14, 0, 15, 2, 0, 12, 6, 4, 3, 8, 10
fx_fade_end:
.endif

; ---------------------------------------------------------------------------
.ifdef FX_BLINDS
fx_blinds:
        lda #0
        sta fx_w
        ldx #<@cb
        ldy #>@cb
        jmp fx_run
@cb:    ldy #10                 ; 1-10 columns of each band of ten
        jsr fx_scale
        sta fx_i
        inc fx_i
        lda #0
        sta fx_t
        lda #25
        sta fx_b
        lda fx_paper
        sta fx_cc
        lda #0
@b:     sta fx_e                ; (only the new columns)
        ldx fx_dir
        bne @cl
        clc                     ; open: from the left of each
        adc fx_w
        sta fx_l
        lda fx_e
        clc
        adc fx_i
        sta fx_r
        jmp @d
@cl:    clc                     ; close: from the right
        adc #10
        tay
        sec
        sbc fx_i
        sta fx_l
        tya
        sec
        sbc fx_w
        sta fx_r
@d:     jsr fx_rect0
        lda fx_e
        clc
        adc #10
        cmp #40
        bcc @b
        lda fx_i
        sta fx_w
        rts
fx_blinds_end:
.endif

; ---------------------------------------------------------------------------
.ifdef FX_DISSOLVE
fx_dissolve:
        lda #1
        sta fx_v
        lda #0
        sta fx_v+1
        ldx #<@cb
        ldy #>@cb
        jmp fx_run
@cb:    ldx #(1023 + FX_N_PAL - 2) / (FX_N_PAL - 1) ; cells a frame
        lda fx_n
        cmp #FX_N_PAL
        beq :+
        ldx #(1023 + FX_N_NTSC - 2) / (FX_N_NTSC - 1)
:       stx fx_i
@c:     lsr fx_v+1              ; the next number, 1-1023
        ror fx_v
        bcc :+
        lda fx_v+1
        eor #>FX_LFSR
        sta fx_v+1
        lda fx_v
        eor #<FX_LFSR
        sta fx_v
:       lda fx_v+1              ; a cell (below 1000)
        cmp #>1000
        bcc :+
        lda fx_v
        cmp #<1000
        bcs @c
:       lda fx_v
        sta fx_s
        sta fx_cp
        lda fx_v+1
        clc
        adc #>SCREEN
        sta fx_s+1
        adc #>(COLRAM-SCREEN)
        sta fx_cp+1
        ldy #0
        lda #FX_BLANK
        sta (fx_s),y
        lda fx_paper
        sta (fx_cp),y
        dec fx_i
        bne @c
        rts
fx_dissolve_end:
.endif

; ---------------------------------------------------------------------------
.ifdef FX_TVOFF
fx_tvoff:
        lda #0
        sta fx_w
        ldx #<@cb
        ldy #>@cb
        jmp fx_run
@cb:    sta fx_p
        lda #0
        sta fx_l
        lda #40
        sta fx_r
        lda #FX_DARK
        sta fx_cc
        lda fx_p
        cmp #160
        bcs @line
        ldy #26                 ; shut from the top and the bottom
        jsr fx_scale
        cmp #12
        bcc :+
        lda #12
:       sta fx_b                ; rows [w, k)
        sta fx_i
        lda fx_w
        sta fx_t
        jsr fx_rect0
        lda #25                 ;  and [25 - k, 25 - w)
        sec
        sbc fx_w
        sta fx_b
        lda #25
        sec
        sbc fx_i
        sta fx_t
        jsr fx_rect0
        lda fx_i
        sta fx_w
        rts
@line:  lda #12                 ; the middle row: a bright line shrinking
        sta fx_t
        lda #13
        sta fx_b
        jsr fx_rect0
        lda fx_p
        eor #$FF
        ldy #54
        jsr fx_scale
        cmp #20
        bcc :+
        lda #20
:       sta fx_i
        lda #20
        sec
        sbc fx_i
        sta fx_l
        lda #20
        clc
        adc fx_i
        sta fx_r
        lda #FX_BRIGHT
        sta fx_cc
        jmp fx_rect0
fx_tvoff_end:
.endif
