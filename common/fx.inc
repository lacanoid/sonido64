; ===========================================================================
; fx.inc - transitions: a short effect from one screen to the next, when
; a program opens (from Minibench) or closes (docs/GUI.md, Transitions)
;
; Each lasts fx_dur frames of 20 ms (PAL's; 0: the standard FX_N_PAL, 20
; frames, 400 ms, unless the program sets it: xdos64's part 13, 260 ms),
; on NTSC a fifth more (24; 15), timed by the raster (the bottom
; border), and leaves the screen in one state: every cell a blank
; (FX_BLANK) in the colour fx_paper. The program then draws its own screen.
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
;   FX_TV        a TV: switched on (open: a dot on the dark screen grows to
;                a line, the line opens out to the picture) or off (close:
;                the picture shut from the top and the bottom to the middle
;                row, a bright line shrinking to a dot)
;   FX_SLIDE     slides, from the right (fx_sright) or the bottom
;                (fx_sbottom): open, the new screen slides in over the old,
;                its edge lit; close, the old slides away (right, down),
;                revealing the new under it: with FX_REU and a REU free
;                (fx_ru) the old screen moves, by DMA; else it stays and
;                the new one slides over it from the other side
;   FX_WIPE      (UILAB 0.23) fx_wipe: a wipe, its edge lit (FX_EDGE): open
;                from the left, close from the right; fx_rows: five bands
;                of five rows closing, from their top (open) or bottom
;                (close); fx_curtain: two halves, from the sides to the
;                middle (open) or from the middle out (close)
;   FX_EASE      acceleration: the progress the effects get bent by fx_ease
;                (0 none, as it was; 1 in: starting slow, speeding up; 2
;                out: starting fast, slowing down; 3 and 4 the same,
;                stronger: p*p*p), fx_es its strength (1-255: the curve
;                p*p or p*p*p, blended with the line by fx_es/256)
;   FX_REU       (with FX_SLIDE) fx_reu: A = the REU's last bank; finds 16
;                pages it may use for 400 ms (docs/GUI.md, Transitions):
;                fx_ru 1, fx_rb, fx_rp (bank, page); else fx_ru 0
; Entry points: fx_zoom, fx_fade, fx_blinds, fx_dissolve, fx_tv, fx_sright,
; fx_sbottom. Before a call: fx_dir (0 open, 1 close), fx_paper (the
; colour it ends in), fx_dur (2-128; 0 the standard), fx_bord (0: the
; border left as it is; FX_BEND + a colour: the border set to it as the
; effect ends, and the growing zoom's edge in it, so that the edge spills
; onto the border: the user, 2026-12-29; FX_BORD + a colour: set before
; the first frame, the next screen's border: the user, "first set border
; to blue first and only then begin the animation"), and for the zoom
; fx_row, fx_col. They return after it; fx_n holds the frames.
;
; The skin: only names, a blank cell (FX_BLANK: CH_BLOCK if the program
; has it, else $A0, the same in every skin) and theme colours (COL_SEL
; the zoom's and the slides' edge, FX_EDGE; the TV's dark and bright, from
; COL_INK and COL_PAPER as the theme is light or dark). The fade's two
; 16-byte tables are the C64's palette in brightness order, not skin
; colours.
; Needs: SCREEN (on a page), COLRAM, app_caps (app.inc), theme.inc; zero
; page: 4 bytes (FX_ZP: the program's own, not kept across a call; else
; in the ZEROPAGE segment). FX_XP: the edge, dark and bright colours from
; memory (fxp_edge, fxp_dark, fxp_bright: xdos64's part, xdos/fxpart.s)
; instead of the theme's.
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
.macro fx_ldc col, mem         ; A = a colour: the theme's, or (FX_XP) mem
  .ifdef FX_XP
        lda mem
  .else
        lda #col
  .endif
.endmacro
.ifndef FX_N_PAL
FX_N_PAL  = 20                  ; 400 ms (NTSC: 24)
.endif
FX_BORD   = $10                 ; fx_bord: + a colour, the border first
FX_BEND   = $20                 ;  or: when it ends (the zoom's edge in it)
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
fx_w:     .res 1                ; the blinds', the TV's, the slides': done
fx_dur:   .res 1                ; the frames asked for (0: FX_N_PAL)
fx_bord:  .res 1                ; FX_BORD/FX_BEND + the border (0: none)
.ifdef FX_SLIDE
fx_ax:    .res 1                ; the slide's axis: 0 columns, 1 rows
fx_ln:    .res 2                ; a DMA's length
.endif
.ifdef FX_EASE
fx_ease:  .res 1                ; 0 none, 1 in, 2 out, 3 in and 4 out cubed
fx_es:    .res 1                ;  its strength (1-255)
fx_mt:    .res 1                ; (fx_in1, fx_mul)
fx_mq:    .res 1
fx_mb:    .res 1
fx_m3:    .res 1                ; bit 7: cubed (fx_ease 3, 4)
.endif
.ifdef FX_REU
fx_ru:    .res 1                ; 1: the REU's pages fx_rb:fx_rp used
fx_rb:    .res 1
fx_rp:    .res 1
fx_eb:    .res 16               ; a piece of the EBR
.endif
fx_bss_end:

        .segment "CODE"

; fx_run: the callback X/Y (lo/hi) once a frame with A = the progress
; (0-255), the last frame the screen cleared
fx_run: stx @cb+1
        sty @cb+2
        lda fx_bord             ; the next screen's border, first
        beq :+
        cmp #FX_BEND
        bcs :+
        sta VIC_BORDER          ; (the low nybble)
:
        lda fx_dur              ; the frames: PAL's, on NTSC a fifth more
        bne :+
        lda #FX_N_PAL
:       bit app_caps            ; (CM_PAL: bit 7)
        bmi @pal
        sta fx_m
        ldx #$FF
        sec
:       inx
        sbc #5
        bcs :-
        txa
        clc
        adc fx_m
@pal:   sta fx_n
        lda #$FF                ; the step: $FFFF / n + 1
        sta fx_stp
        sta fx_stp+1
        lda #0
        ldx #16
@d:     asl fx_stp
        rol fx_stp+1
        rol a
        cmp fx_n
        bcc :+
        sbc fx_n
        inc fx_stp
:       dex
        bne @d
        inc fx_stp
        bne :+
        inc fx_stp+1
:       lda #0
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
.ifdef FX_EASE
        jsr fx_curve            ; (bent: accelerating, decelerating)
.endif
@cb:    jsr @cb                 ; (the callback: in RAM, changed)
        jmp @f
@end:   lda fx_bord             ; the border at the end, with the first
        cmp #FX_BEND            ;  of the whole screen
        bcc :+
        sta VIC_BORDER
:       lda fx_paper            ; the whole screen
        sta fx_cc
        lda #FX_BLANK
; fx_fill: the whole screen A, in fx_cc: the colours first, then the
; cells, each a page at a time (ahead of the raster: no tearing)
fx_fill:
        sta fx_code
        lda fx_cc
        ldx #0
:       sta COLRAM,x
        sta COLRAM+$100,x
        sta COLRAM+$200,x
        sta COLRAM+$2E8,x
        inx
        bne :-
        lda fx_code
:       sta SCREEN,x
        sta SCREEN+$100,x
        sta SCREEN+$200,x
        sta SCREEN+$2E8,x
        inx
        bne :-
        rts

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

.ifdef FX_EASE
; fx_curve: A, the progress (0-255), bent as fx_ease and fx_es say;
; X kept. Out is in mirrored: 255 - in(255 - p)
fx_curve:
        ldy fx_ease
        beq @x
        cpy #3                  ; 3, 4: cubed
        ror fx_m3
        pha
        tya
        lsr a                   ; (carry: 1, 3 in)
        pla
        bcs fx_in1
        eor #$FF
        jsr fx_in1
        eor #$FF
@x:     rts
; fx_in1: A = t - (t - t*t/256) * fx_es/256, or t*t*t/65536 for t*t/256
; (Y changed)
fx_in1: sta fx_mt
        sta fx_mb
        jsr fx_mul              ; t*t/256
        bit fx_m3
        bpl :+
        ldy fx_mt
        sty fx_mb
        jsr fx_mul              ;  * t/256
:       sta fx_mq
        lda fx_mt
        sec
        sbc fx_mq               ; t - t*t/256 (0-64; cubed 0-98)
        ldy fx_es
        sty fx_mb
        jsr fx_mul              ;  * fx_es/256
        sta fx_mq
        lda fx_mt
        sec
        sbc fx_mq
        rts
; fx_mul: A = A * fx_mb / 256 (fx_mb cleared, Y 0)
fx_mul: sta fx_mq
        lda #0
        ldy #8
@b:     lsr fx_mb
        bcc :+
        clc
        adc fx_mq
:       ror a
        dey
        bne @b
        rts
.endif

; fx_wait: the next frame (the raster into the bottom border); FX_FRAME
; (the program's, xdos/fxpart.s: the sounds with the IRQ off) first
fx_wait:
.ifdef FX_FRAME
        jsr FX_FRAME
.endif
:       bit FX_CTRL1
        bmi :-
:       bit FX_CTRL1
        bpl :-
        rts

.if .defined(FX_ZOOM) .or .defined(FX_BLINDS) .or .defined(FX_TV) .or .defined(FX_SLIDE) .or .defined(FX_WIPE)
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
        lda fx_dir              ; growing, the border to come: the edge in
        bne :+                  ;  its colour
        lda fx_bord
        cmp #FX_BEND
        bcs fx_frame
:
        fx_ldc FX_EDGE, fxp_edge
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

.ifdef FX_WIPE
; ---------------------------------------------------------------------------
; fx_wipe, fx_rows, fx_curtain (UILAB 0.23; the user: "ADD A FEW MORE
; TRANSITIONS TO UILAB"): fx_w what is done; each frame only the new part.
; In HICODE with FX_WHI = 1
  .ifdef FX_WHI
        .pushseg
        .segment "HICODE"
  .endif
fx_wipe:
        ldx #<@cb
        ldy #>@cb
        jmp fx_run0
@cb:    ldy #40                 ; columns covered, 0-39
        jsr fx_scale
        sta fx_i
        jsr fx_full
        lda fx_w                ; [w, i) the paper
        sta fx_l
        lda fx_i
        sta fx_r
        jsr fx_wm
        jsr fx_rect0
        lda fx_i                ; column i the edge
        sta fx_w
        sta fx_l
        sta fx_r
        inc fx_r
        jsr fx_wm
        fx_ldc FX_EDGE, fxp_edge
        sta fx_cc
        jmp fx_rect0
; fx_wm: closing, the columns [l, r) mirrored: [40-r, 40-l)
fx_wm:  lda fx_dir
        beq @r
        lda #40
        sec
        sbc fx_l
        tax
        lda #40
        sec
        sbc fx_r
        sta fx_l
        stx fx_r
@r:     rts
; fx_full: all the rows, in the paper
fx_full:
        lda #0
        sta fx_t
        lda #25
        sta fx_b
fx_pap: lda fx_paper
        sta fx_cc
        rts
fx_run0:
        lda #0
        sta fx_w
        jmp fx_run

fx_rows:
        ldx #<@cb
        ldy #>@cb
        jmp fx_run0
@cb:    ldy #5                  ; 1-5 rows of each band of five
        jsr fx_scale
        sta fx_i
        inc fx_i
        jsr fx_full
        lda #40
        sta fx_r
        lda #0
        sta fx_l
@b:     sta fx_e
        ldx fx_dir
        bne @cl
        clc                     ; open: from the top of each
        adc fx_w
        sta fx_t
        lda fx_e
        clc
        adc fx_i
        sta fx_b
        jmp @d
@cl:    clc                     ; close: from the bottom
        adc #5
        tay
        sec
        sbc fx_i
        sta fx_t
        tya
        sec
        sbc fx_w
        sta fx_b
@d:     jsr fx_rect0
        lda fx_e
        clc
        adc #5
        cmp #25
        bcc @b
        lda fx_i
        sta fx_w
        rts

fx_curtain:
        ldx #<@cb
        ldy #>@cb
        jmp fx_run0
@cb:    ldy #20                 ; 1-20 columns of each half
        jsr fx_scale
        sta fx_i
        inc fx_i
        jsr fx_full
        lda fx_dir
        bne @cl
        lda fx_w                ; open: [w, i) and [40-i, 40-w)
        sta fx_l
        lda fx_i
        sta fx_r
        jsr fx_rect0
        lda #40
        sec
        sbc fx_i
        sta fx_l
        lda #40
        sec
        sbc fx_w
        jmp @e
@cl:    lda #20                 ; close: [20-i, 20-w) and [20+w, 20+i)
        sec
        sbc fx_i
        sta fx_l
        lda #20
        sec
        sbc fx_w
        sta fx_r
        jsr fx_rect0
        lda fx_w
        clc
        adc #20
        sta fx_l
        lda fx_i
        clc
        adc #20
@e:     sta fx_r
        jsr fx_rect0
        lda fx_i
        sta fx_w
        rts
  .ifdef FX_WHI
        .popseg
  .endif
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
@cb:    lda fx_stp              ; cells a frame: 1024 / n, and 3
        sta fx_i
        lda fx_stp+1
        asl fx_i
        rol a
        asl fx_i
        rol a
        adc #3                  ; (carry clear)
        sta fx_i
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
.ifdef FX_TV
fx_tv:  lda #0                  ; rows done: off, none shut; on, the
        ldx fx_dir              ;  middle row (12) open
        bne :+
        lda #12
:       sta fx_w
        ldx #<@cb
        ldy #>@cb
        jmp fx_run
@cb:    sta fx_p
        lda #0
        sta fx_l
        lda #40
        sta fx_r
        lda fx_dir
        beq :+
        jmp @off
:       lda fx_k                ; on: the first frame, the screen dark
        cmp #1
        bne :+
        fx_ldc FX_DARK, fxp_dark
        sta fx_cc
        lda #FX_BLANK
        jsr fx_fill
:       lda fx_p
        cmp #96
        bcs @open
        ldy #52                 ; a dot growing to a line: [20-i, 21+i)
        jsr fx_scale
        sta fx_i
        lda #20
        sec
        sbc fx_i
        sta fx_l
        lda fx_i
        clc
        adc #21
        sta fx_r
        lda #12
        sta fx_t
        lda #13
        sta fx_b
        jmp @lit
@open:  eor #$FF                ; the line opening: rows k to 24-k, the
        ldy #26                 ;  edges bright
        jsr fx_scale
        cmp #12
        bcc :+
        lda #12
:       sta fx_i
        lda fx_paper
        sta fx_cc
        ldx fx_i                ; (k, w] and [24-w, 24-k) the picture
        inx
        stx fx_t
        ldx fx_w
        inx
        stx fx_b
        jsr fx_rect0
        lda #24
        sec
        sbc fx_w
        sta fx_t
        lda #24
        sec
        sbc fx_i
        sta fx_b
        jsr fx_rect0
        fx_ldc FX_BRIGHT, fxp_bright ; rows k and 24-k bright
        sta fx_cc
        lda fx_i
        sta fx_w
        jsr @row
        lda #24
        sec
        sbc fx_i
@row:   sta fx_t
        tax
        inx
        stx fx_b
        jmp fx_rect0
@off:   fx_ldc FX_DARK, fxp_dark ; off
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
@lit:   fx_ldc FX_BRIGHT, fxp_bright
        sta fx_cc
        jmp fx_rect0
fx_tv_end:
.endif

; ---------------------------------------------------------------------------
.ifdef FX_REU
  .ifndef FX_SLIDE
    .error "fx.inc: FX_REU is for FX_SLIDE"
  .endif
FX_R_CMD  = $DF01               ; the REU: command, C64 address, REU
FX_R_C64  = $DF02               ;  address and bank, length, address
FX_R_ADDR = $DF04               ;  control
FX_R_BANK = $DF06
FX_R_LEN  = $DF07
FX_R_ACR  = $DF0A
FX_STASH  = $90                 ; (now: no $FF00 trigger)
FX_FETCH  = $91
.endif

.ifdef FX_SLIDE
fx_sright:
fx_slide:
        lda #0                  ; from the right: columns
        .byte $2C               ; (BIT: the next LDA skipped)
fx_sbottom:
        lda #1                  ; from the bottom: rows
        sta fx_ax
        lda #0
        sta fx_w
  .ifdef FX_REU
        lda fx_dir              ; close by the REU: the two screens kept
        and fx_ru               ;  there
        beq :+
        jsr fx_skeep
:
  .endif
        ldx #<@cb
        ldy #>@cb
        jmp fx_run
@cb:    ldx fx_ax               ; d = p * N / 256
        ldy @n,x
        sty fx_e
        jsr fx_scale
        cmp fx_w
        beq @r                  ; (nothing new)
        sta fx_i
  .ifdef FX_REU
        lda fx_dir
        and fx_ru
        beq :+
        jsr fx_smove
        jmp @w
:
  .endif
        lda fx_dir
        bne @cl
        lda fx_e                ; open: the new from the far end, over the
        sec                     ;  old: [N-d+1, N-w+1) paper (N at most),
        sbc fx_i                ;  N-d its edge
        sta fx_p
        tax
        inx
        lda fx_e
        ldy fx_w
        beq :+
        sec
        sbc fx_w
        adc #0                  ; (carry set: + 1)
:       jsr @paper
        ldx fx_p
        bpl @edge
@cl:    ldx fx_w                ; close: the new from the near end over
        beq :+                  ;  the old: [w-1, d-1) paper (0 at least),
        dex                     ;  d-1 its edge
:       lda fx_i
        sec
        sbc #1
        sta fx_p
        jsr @paper
        ldx fx_p
@edge:  txa
        clc
        adc #1
        ldy #FX_EDGE
        sty fx_cc
        jsr @band
@w:     lda fx_i
        sta fx_w
@r:     rts
@paper: ldy fx_paper
        sty fx_cc
; the columns (rows) [X, A) in fx_cc
@band:  ldy fx_ax
        bne :+
        stx fx_l
        sta fx_r
        lda #0
        sta fx_t
        lda #25
        sta fx_b
        jmp fx_rect0
:       stx fx_t
        sta fx_b
        lda #0
        sta fx_l
        lda #40
        sta fx_r
        jmp fx_rect0
@n:     .byte 40, 25
  .ifdef FX_REU
; In the REU, for each of the screen (fx_rp) and the colour RAM (fx_rp +
; 8): the new screen, its edge and the old one side by side, so a frame
; is a window on them. Columns: 25 rows of 80, [new 39, edge, old 40], a
; window of 40 at 40-d; rows: 50 rows of 40, [new 24, edge, old 25], a
; window of 1000 at 40 * (25-d). The units: 25 rows of 40, or one.
fx_cmd = fx_t                   ; (the rectangles' bytes: not used here)
fx_sst = fx_b
fx_un  = fx_l
fx_cnt = fx_r
fx_px  = fx_p

; fx_skeep: the REU's two planes made: new, edge, old
fx_skeep:
        ldx fx_ax
        lda fx_sun,x
        sta fx_un
        ldx #1
@pl:    lda #$80                ; the new: all one byte (the C64's address
        sta FX_R_ACR            ;  fixed)
        lda fx_sfill,x
        sta fx_s
        lda fx_sfillh,x
        sta fx_s+1
        lda #0
        sta fx_v
        sta fx_v+1
        lda #<2000
        sta fx_ln
        lda #>2000
        sta fx_ln+1
        lda #FX_STASH
        jsr fx_rx
        txa                     ; the edge: the colour RAM's only
        beq :+
        lda #<fx_sedge
        sta fx_s
        lda #>fx_sedge
        sta fx_s+1
        ldy fx_ax
        lda fx_sev,y
        sta fx_v
        lda fx_sevh,y
        sta fx_v+1
        lda fx_sel,y
        sta fx_ln
        lda #0
        sta fx_ln+1
        tay
        lda #FX_STASH
        jsr fx_units
:       dex
        bpl @pl
        lda #0                  ; the old
        sta FX_R_ACR
        jsr fx_sbase
        lda fx_sov,y
        sta fx_v
        lda fx_sovh,y
        sta fx_v+1
        lda #FX_STASH
        bne fx_sold

; fx_smove: frame d: the window on the planes, from the top (ahead of the
; raster: each row's screen and colours together)
fx_smove:
        ldy fx_ax
        bne @v
        lda #40                 ; columns: at 40-d of each row
        sec
        sbc fx_i
        sta fx_v
        lda #0
        sta fx_v+1
        beq @go
@v:     lda #25                 ; rows: at 40 * (25-d)
        sec
        sbc fx_i
        tax
        jsr fx_line
        lda fx_s+1
        sec
        sbc #>SCREEN
        sta fx_v+1
        lda fx_s
        sta fx_v
@go:    jsr fx_sbase
        lda #FX_FETCH
; fx_sold: command A on the units, a row apart (Y the axis), both planes
fx_sold:
        ldx #2
        pha
        lda fx_ssst,y
        tay
        pla
; fx_units: command A, fx_un times: the C64's fx_s (+ Y each), the REU's
; fx_v (+ 80 each) in plane X (2: both, the colour RAM's at fx_s +
; COLRAM-SCREEN)
fx_units:
        sta fx_cmd
        sty fx_sst
        stx fx_px
        lda fx_un
        sta fx_cnt
@u:     ldx fx_px
        cpx #2
        bcc @one
        ldx #0
        jsr @rx
        lda fx_s+1
        pha
        clc
        adc #>(COLRAM-SCREEN)
        sta fx_s+1
        inx
        jsr @rx
        pla
        sta fx_s+1
        bne @nx
@one:   jsr @rx
@nx:    dec fx_cnt
        beq @r
        lda fx_v
        clc
        adc #80
        sta fx_v
        bcc :+
        inc fx_v+1
:       lda fx_s
        clc
        adc fx_sst
        sta fx_s
        bcc @u
        inc fx_s+1
        bne @u
@r:     rts
@rx:    lda fx_cmd
        jmp fx_rx

; fx_sbase: fx_s the screen, fx_ln a unit's length; Y the axis
fx_sbase:
        lda #<SCREEN
        sta fx_s
        lda #>SCREEN
        sta fx_s+1
        ldy fx_ax
        lda fx_sln,y
        sta fx_ln
        lda fx_slnh,y
        sta fx_ln+1
        rts

; fx_rx: one DMA, command A: the C64's fx_s, the REU's fx_v in plane X
; (fx_rp, + 8 pages for the colour RAM), fx_ln bytes
fx_rx:  pha
        lda fx_s
        sta FX_R_C64
        lda fx_s+1
        sta FX_R_C64+1
        lda fx_v
        sta FX_R_ADDR
        txa                     ; (0 or 8 pages)
        asl a
        asl a
        asl a
        adc fx_v+1
        adc fx_rp
        sta FX_R_ADDR+1
        lda fx_rb
        sta FX_R_BANK
        lda fx_ln
        sta FX_R_LEN
        lda fx_ln+1
        sta FX_R_LEN+1
        pla
        sta FX_R_CMD
        rts
fx_sfill:  .byte <fx_sblank, <fx_paper
fx_sfillh: .byte >fx_sblank, >fx_paper
fx_sun:    .byte 25, 1          ; units
fx_sev:    .byte <39, <960      ; the edge
fx_sevh:   .byte >39, >960
fx_sel:    .byte 1, 40
fx_sov:    .byte <40, <1000     ; the old
fx_sovh:   .byte >40, >1000
fx_sln:    .byte <40, <1000     ; a unit
fx_slnh:   .byte >40, >1000
fx_ssst:   .byte 40, 0          ;  and the next's place
fx_sblank: .byte FX_BLANK
fx_sedge:  .byte FX_EDGE
  .else
fx_smove:
  .endif
fx_slide_end:

  .ifdef FX_REU
; fx_reu: A = the REU's last bank. The 16 pages the slides may use while
; they run (docs/GUI.md, Transitions): with an EBR (docs/XDOS.md), the
; pages after the next free one of XDOS's partition (nothing is kept
; there yet), in its bank and off its last page; without one (no
; partitions: the REU is no one's), its first 16. fx_ru 1 and fx_rb:fx_rp
; (bank, page); else fx_ru 0 (an EBR without an XDOS partition with room)
fx_reu: sta fx_rb
        lda #0
        sta fx_ru
        sta FX_R_ACR
        jsr @get                ; the EBR's first 16 bytes
        ldx #3
:       lda fx_eb,x
        cmp @sig,x
        bne @none
        dex
        bpl :-
        lda fx_eb+4             ; its version: 3
        cmp #3
        bne @r
        lda fx_eb+5             ; the next free page of XDOS's
        sta fx_rp
        lda fx_eb+6
        sta fx_e
        lda #16                 ; the partitions: XDOS's last page
@p:     sta fx_i
        jsr @get
        ldx #4
:       lda fx_eb,x
        cmp @xd,x
        bne @n
        dex
        bpl :-
        lda fx_rp               ; 16 pages in the bank, off its last
        cmp #$F0
        bcs @r
        lda fx_e
        cmp fx_eb+15
        bcc @ok                 ;  (a bank before the partition's last)
        bne @r
        lda fx_rp               ;  (its last bank: up to its last page)
        adc #15-1               ; (carry set)
        cmp fx_eb+14
        beq @ok
        bcs @r
@ok:    lda fx_e
        sta fx_rb
        inc fx_ru
@r:     rts
@n:     lda fx_i
        clc
        adc #16
        cmp #80
        bcc @p
        rts
@none:  lda #0                  ; no EBR: the first 16 pages
        sta fx_rp
        sta fx_rb
        inc fx_ru
        rts
; @get: 16 bytes at A in the REU's last page to fx_eb
@get:   sta FX_R_ADDR
        lda #$FF
        sta FX_R_ADDR+1
        lda fx_rb
        sta FX_R_BANK
        lda #<fx_eb
        sta FX_R_C64
        lda #>fx_eb
        sta FX_R_C64+1
        lda #16
        sta FX_R_LEN
        lda #0
        sta FX_R_LEN+1
        lda #FX_FETCH
        sta FX_R_CMD
        rts
@sig:   .byte $58, $45, $42, $52        ; "XEBR"
@xd:    .byte $58, $44, $4F, $53, 0     ; "XDOS", then 0
fx_reu_end:
  .endif
.endif
