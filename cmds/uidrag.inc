; ===========================================================================
; uidrag.inc - UILAB's experiment: the screen dragged down, as on the
; Amiga (docs/GUI.md, Experiments). Only in UILAB for now.
;
; Press on the title bar and drag down (or D: a row down); let go and it
; stays; back up to row 0 and it is UILAB again. While it is down, UILAB
; is suspended (its screen moved: no screen input or output) and the keys
; are the drag's: CRSR down/up a row, 0-7 the bitmap, + and - the next,
; HOME, CANCEL (RUN/STOP, <-) or D back up. Below its title bar the
; pointer is a hand (open; closed while held): a press there drags it as
; the title bar does. A click above it, on the screen behind, brings that
; one to the front (the bitmap whole, 25 rows, the border black); a click
; or a key (but 0-7, + and -: the bitmap) brings UILAB back to the front,
; where it was.
;
; Above the screen: a hires bitmap, one of the 8 places the VIC-II can
; show one ($0000, $2000 ... $E000: 4 banks x 2 halves; BITMAP, a select
; control on FX, or 0-7), set bits white on dark grey ($1B in its video
; matrix), the border black. The VIC-II always reads RAM, but for the
; character ROM at $1000-$1FFF and $9000-$9FFF of banks 0 and 2: $0000
; shows the zero page, the stack, the screen ($0400, the matrix fill of
; the rows above), UILAB's code from $0800, then the ROM font from $1000;
; $2000 the code, the data, the pointer ($3780) and chars14_mac ($3800);
; $8000 free RAM, then the ROM font again; $A000 and $E000 the RAM under
; BASIC and the KERNAL (xdos64's library at $E000), $C000 the EDITOR's
; area, the core ($CC00) and the RAM under the I/O.
;
; The frame: two display lists on RASTER (common/raster.inc, RS_TWO;
; 0.22, was its own chain of IRQs): A the screen behind, B UILAB's from
; S = 48 + 8d (rs_split). A: at 14 (vertical blank on PAL and NTSC) 25
; rows and black, dg_top (S, this frame's lists), then with interrupts on
; the REU's step (LATE) and the KERNAL's IRQ (the keys, the clock: a
; jiffy a frame); at 46 the bitmap's registers ($D011 $3B, $D018, $DD00's
; bank). B, its lines from S: the text's ink, then (dg_spl) the text's
; $D011, $DD00, $D018 and border timed to the end of the last bitmap
; line; at 249 (AT) 24 rows, the borders open, at 251 the band below's
; paper; at 203 (251 + 8d) the dragged screen's bottom edge, its border
; colour, if seen (PAL d 1-6, NTSC 1; NTSC 2-3: after its last line, at 4
; or 12); on PAL at 300 (AT: the end of the visible bottom border) black,
; so the next frame's first lines are black on a monitor that shows more
; than a CRT (the U64's HDMI). In front, the screen behind: no B.
;
; The front screen, moved straight to the pointer's row (0.22: was a
; row a step, about 2 frames each): its 1000 characters and colours are
; kept (lg_scr, lg_col, and with a REU also in the slides' pages, fx.inc)
; and rows d-24 of the screen are rows 0-(24-d) of it, copied there; the
; rows above d hold $1B in the screen (bank 0's bitmap takes its colours
; from $0400, so they cannot keep the rows that went off at the bottom;
; colour RAM is not shown above). With a REU: two DMA fetches a row in
; the top IRQ's LATE, ahead of the raster (tear-free, PAL and NTSC; the
; rows hidden going down, 6 lines a row, first); else the CPU
; copies from the top down, behind the raster, from just below the old
; and new split, so the frame shows the old screen whole and the next the
; new one whole (two frames; up 10 rows at most a step, so a copy of 25
; rows, about 15 lines each, ends before the next frame shows them).
; Back at row 0 all 25 rows are copied back: the screen as it was.
; Each bank's bitmap needs a video matrix and the pointer's sprite in that
; bank: $0400 and $3780 in bank 0; $7800/$7C00 (bank 1), $8800/$8C00
; (bank 2), $D800/$DC00 under the I/O (bank 3), filled when chosen.
; ===========================================================================

DG_CTRL1  = $D011               ; the VIC-II: control 1, raster
DG_RASTER = $D012
DG_BANK   = $DD00               ; CIA 2's port A: the VIC's bank (bits 0-1)
DG_LBOT   = 251                 ; the bottom border
DG_LTOP   = 14                  ; vertical blank: PAL 300-15, NTSC 13-40
DG_LLOW   = 300                 ; PAL: the border above, from here (bit 8)
DG_PAD    = 47                  ; the split's timing: cycles (odd)
DG_LPRE   = 46                  ; the bitmap's registers, in the open border
DG_IDLE   = $3FFF               ; bank 0's last byte: the open border's
                                ;  graphics (chars14_mac's last byte)
DG_COLS   = $1B                 ; the bitmap: white on dark grey
DG_BORD   = 0                   ; the border above: black
DG_BMM    = $3B                 ; $D011: bitmap, the screen on, 25 rows
KEY_HOME  = $13
DG_PAN    = 2                   ; ptr_shape: our hands (0, 1: ports.inc's)
DG_GRAB   = 3
DG_HOTX   = 8                   ; their hot spot: the palm
DG_HOTY   = 10

        .segment "BSS"
dg_d:    .res 1                 ; rows down now (0: not dragged)
dg_t:    .res 1                 ;  wanted
dg_hold: .res 1                 ; the screen held by the mouse
dg_gr:   .res 1                 ;  by its row: 0 the title bar, n below
dg_fr:   .res 1                 ; 1: the screen behind in front
dg_q:    .res 1                 ; 1: the top IRQ moves to dg_nx (REU)
dg_nx:    .res 1
dg_lsp:  .res 1                 ; the split: the last bitmap line
dg_fo:   .res 1                 ; the rows down before the REU's step
dg_ra:   .res 2                 ; the REU's offset (dg_reu)
dg_tx:   .res 5                 ; the text's $D011 $D018 $DD00 $D020 $D021
dg_idl:  .res 1                 ; what was at DG_IDLE
dg_i:    .res 1
lg_scr:  .res 1000              ; the front screen, as it was
lg_col:  .res 1000

        .segment "HICODE"

; drag: the title bar pressed (from click); drag_key: D, a row down
drag_key:
        lda #1
        sta dg_t
        lda #0
        beq dg_go
drag:
.ifdef FEEDBACK
        lda mc_col              ; (the @ in the corner: feedback.inc's)
        cmp #FB_COL
        bne :+
        clc
        rts
:
.endif
        lda #0
        sta dg_t
        lda #1
dg_go:  sta dg_hold
        lda #0
        sta dg_gr
        sta dg_fr
        jsr dg_on
@loop:  lda #1                  ; a frame (the bars still)
        sta still
        jsr tick
        lda #0                  ; (carry kept: a click)
        sta still
        php
        jsr mouse_cell          ; the pointer's shape for where it is
        jsr dg_ptr
        plp
        lda dg_fr
        bne @front
        lda dg_hold
        beq @press
        lda in_p1               ; held: the row held where the pointer is
        and #MB_LEFT
        bne @held
        sta dg_hold             ; let go: it stays
        beq @keys
@held:  lda mc_row
        sec
        sbc dg_gr
        bcs :+
        lda #0
:       sta dg_t
        jmp @keys
@press: bcc @keys               ; pressed on the title bar or below: held
        lda mc_btn
        cmp #MB_LEFT
        bne @keys
        lda mc_row
        sec
        sbc dg_d
        bcc @behind
        sta dg_gr
        lda #1
        sta dg_hold
        bne @keys
@behind: jsr dg_front           ; above: the screen behind to the front
        jmp @loop
@front: bcs @rear               ; in front: a click, or a key but the
        jsr GETIN               ;  bitmap's, brings UILAB back
        beq @loop
        jsr dg_bmkey
        bcc @loop
@rear:  jsr dg_rear
        jmp @loop
@keys:  jsr GETIN
        beq @step
        jsr dg_key
@step:  lda dg_d                ; to dg_t in one step (0.22; was a row a
        cmp dg_t                ;  step): the REU's fetch is ahead of the
        beq @at                 ;  raster for any; the CPU's copy, behind
        lda dg_t                ;  it, ends before the next frame shows
        ldx fx_ru               ;  the rows if up 10 rows at most (a
                                ;  row's copy about 15 lines)
        bne @mv
        cmp dg_d
        bcs @mv
        lda dg_d
        sbc #10                 ; (carry clear: d - 11 ... +1 below)
        bcc @t
        adc #0                  ; (d - 10)
        cmp dg_t
        bcs @mv
@t:     lda dg_t
@mv:    jsr dg_move
        jmp @loop
@at:    ora dg_hold             ; at the top and let go: the end
        beq :+
        jmp @loop
:       jmp dg_off

; dg_front: the screen behind (the bitmap) in front, whole: rows d-24 of
; bank 0's matrix hidden too ($1B); the IRQ shows the bitmap from the top
dg_front:
        lda #1
        sta dg_fr
        lda #25
        sta dg_nx
        jmp dg_fill

; dg_rear: UILAB back in front, where it was: rows d-24 again (dg_move to
; where it is: from the REU in the top IRQ, or by the CPU)
dg_rear:
        lda #0
        sta dg_fr
        lda dg_d
        jmp dg_move

; dg_ptr: (each frame) the arrow, but below the title bar: the open hand,
; the closed one while held there; its hot spot the palm
dg_ptr: lda #0
        ldx dg_fr
        bne @set
        ldx dg_hold
        beq @free
        ldx dg_gr
        beq @set                ; (held by the title bar)
        lda #DG_GRAB
        bne @set
@free:  ldx dg_d
        cpx mc_row
        bcs @set                ; above, the title bar
        lda #DG_PAN
@set:   jsr dg_shp
        lda ptr_shape
        cmp #DG_PAN
        bcc @r
        lda py                  ; (pointer_pos has the arrow's: y + 50)
        clc
        adc #50-DG_HOTY
        sta VIC_SPRY
@r:     rts

; dg_shp: the pointer's shape A: 0 the arrow (ports.inc), DG_PAN or
; DG_GRAB, in the arrow's colour (the theme's, or KEEP's); then into the
; bitmap's bank too
dg_shp: cmp ptr_shape
        beq @r
        cmp #DG_PAN
        bcs :+
        jsr pointer_shape
        jmp dg_spr
:       sta ptr_shape
        ldy #62
        cmp #DG_GRAB
        bne :+
        ldy #62+64
:       ldx #62
:       lda dg_pan,y
        sta SPR_DATA,x
        dey
        dex
        bpl :-
        ldx #0
        lda #COL_POINTER
        jsr prefs_ptr
        sta VIC_SPRCOL
        lda #DG_HOTX
        sta ptr_hot
        jsr pointer_pos
        jmp dg_spr
@r:     rts

; the pan hands (MacPaint's grabber): open over the screen below its
; title bar, closed while dragging it. 63 bytes each, 64 apart
dg_pan: srow "......##................"   ;  0
        srow "...##.##.##............."
        srow "...##.##.##............."
        srow "...##.##.##.##.........."
        srow "...##.##.##.##.........."
        srow "...##.##.##.##.........."   ;  5
        srow "...##.##.##.##.........."
        srow "##.##.##.##.##.........."
        srow "##.###########.........."
        srow "##.###########.........."
        srow ".#.###########.........."   ; 10  (the hot spot: 8, 10)
        srow ".#############.........."
        srow "..############.........."
        srow "..###########..........."
        srow "...##########..........."
        srow "....########............"   ; 15
        srow "....########............"
        srow "........................"
        srow "........................"
        srow "........................"
        srow "........................"   ; 20
        .byte 0
dg_grab: srow "........................"  ;  0
        srow "........................"
        srow "........................"
        srow "........................"
        srow "........................"
        srow "...##.##.##.##.........."   ;  5
        srow "...##.##.##.##.........."
        srow "...###########.........."
        srow "..############.........."
        srow ".#############.........."
        srow ".#############.........."   ; 10
        srow "..############.........."
        srow "..############.........."
        srow "..###########..........."
        srow "...##########..........."
        srow "....########............"   ; 15
        srow "....########............"
        srow "........................"
        srow "........................"
        srow "........................"
        srow "........................"   ; 20
        .byte 0
        .assert dg_grab = dg_pan + 64, error, "dg_shp: the hands 64 bytes apart"

; dg_key: a key while dragged
dg_key: cmp #KEY_DOWN
        bne :+
        lda dg_t
        cmp #24
        bcs @r
        inc dg_t
@r:     rts
:       cmp #KEY_UP
        bne :+
        lda dg_t
        beq @r
        dec dg_t
        rts
:       jsr dg_bmkey
        bcc @r
        ldx #3                  ; back up
:       cmp dg_back,x
        beq @top
        dex
        bpl :-
        rts
@top:   lda #0
        sta dg_t
        rts
dg_back: .byte KEY_HOME, KEY_STOP, KEY_BACK, 'D' ; (CANCEL: RUN/STOP, <-)

; dg_bmkey: A a key: 0-7 the bitmap, + and - the next (carry clear), else
; carry set, A kept
dg_bmkey:
        cmp #'0'
        bcc @pm
        cmp #'8'
        bcs @pm
        sbc #'0'-1              ; (carry clear: - '0')
        bcs @set
@pm:    ldx val+BMP_ITEM
        cmp #'+'
        bne :+
        inx
        txa
        bcs @set                ; (carry set by cmp)
:       cmp #'-'
        bne @no
        dex
        txa
@set:   and #7
        jsr dg_bank_set
        clc
        rts
@no:    sec
        rts

; dg_move: A = the rows down next (a row from dg_d)
dg_move:
        sta dg_nx
        lda fx_ru
        beq @cpu
        lda #1                  ; the REU: in the top IRQ
        sta dg_q
:       lda dg_q
        bne :-
        rts
@cpu:   lda dg_nx                ; the CPU: from just below the split, old
        cmp dg_d                ;  or new (row M: line 59 + 8M), behind
        bcs :+                  ;  the raster
        lda dg_d
:       asl a
        asl a
        asl a
        adc #59
        sta dg_i
:       bit DG_CTRL1            ; above it (not 256-311)
        bmi :-
        lda DG_RASTER
        cmp dg_i
        bcs :-
:       bit DG_CTRL1            ; and there or past (251 for row 24: the
        bmi :+                  ;  IRQ may hold the CPU to 253)
        lda DG_RASTER
        cmp dg_i
        bcc :-
:
        jsr dg_fill
        lda dg_nx                ; the next frame's split
        sta dg_d
        tax                     ; rows d-24 = the kept rows 0-(24-d)
        lda #<lg_scr
        sta @s+1
        lda #>lg_scr
        sta @s+2
        lda #<lg_col
        sta @c+1
        lda #>lg_col
        sta @c+2
@row:   lda row_lo,x
        sta @sd+1
        sta @cd+1
        lda row_hi,x
        sta @sd+2
        clc
        adc #>(COLRAM-SCREEN)
        sta @cd+2
        ldy #39
@s:     lda lg_scr,y
@sd:    sta SCREEN,y
@c:     lda lg_col,y
@cd:    sta COLRAM,y
        dey
        bpl @s
        lda @s+1
        clc
        adc #40
        sta @s+1
        bcc :+
        inc @s+2
:       lda @c+1
        clc
        adc #40
        sta @c+1
        bcc :+
        inc @c+2
:       inx
        cpx #25
        bcc @row
        rts

; dg_fill: the rows [dg_d, dg_nx) (going down) hidden: $1B in the screen,
; bank 0's bitmap colours
dg_fill:
        ldx dg_d
dg_fx:                          ; (X the first)
@r:     cpx dg_nx
        bcs @x
        lda row_lo,x
        sta @f+1
        lda row_hi,x
        sta @f+2
        ldy #39
        lda #DG_COLS
@f:     sta SCREEN,y
        dey
        bpl @f
        inx
        bne @r
@x:     rts

; dg_reu: (list A's LATE, after line 14's IRQ: dg_d already the new rows
; down, if dg_q) rows
; [d, 25) fetched from the REU: rows 0-(24-d), from the top down, about
; 270 cycles a row: ahead of the raster (row d is shown from 51 + 8d)
; (interrupts on: a DMA a row and plane, 40 cycles, so the IRQs that
; come meanwhile are late by a line at most: they wait for their line)
dg_reu: lda dg_q                ; (A's LATE: each frame)
        beq @x
        ldx dg_fo               ; going down: rows [old d, d) hidden
        jsr dg_fx               ;  ($1B), 6 lines a row: ahead too
        ldx dg_d
        lda #0
        sta dg_ra
        sta dg_ra+1
@r:     ldy #0
        jsr @one
        ldy #8
        jsr @one
        lda dg_ra
        clc
        adc #40
        sta dg_ra
        bcc :+
        inc dg_ra+1
:       inx
        cpx #25
        bcc @r
        lda #0
        sta dg_q
@x:     rts
@one:   lda row_lo,x
        sta FX_R_C64
        lda row_hi,x
        cpy #0
        beq :+
        clc
        adc #>(COLRAM-SCREEN)
:       sta FX_R_C64+1
        lda dg_ra
        sta FX_R_ADDR
        tya
        clc
        adc dg_ra+1
        adc fx_rp
        sta FX_R_ADDR+1
        lda fx_rb
        sta FX_R_BANK
        lda #40
        sta FX_R_LEN
        lda #0
        sta FX_R_LEN+1
        sta FX_R_ACR
        lda #FX_FETCH
        sta FX_R_CMD
        rts

; dg_dma: command A on row X of the screen (Y 0) or the colour RAM (Y 8),
; to its end; the REU's page fx_rp + Y
dg_dma: pha
        lda row_lo,x
        sta FX_R_C64
        lda #<(SCREEN+1000)     ; the length: to the end
        sec
        sbc row_lo,x
        sta FX_R_LEN
        lda #>(SCREEN+1000)
        sbc row_hi,x
        sta FX_R_LEN+1
        lda row_hi,x
        cpy #0
        beq :+
        clc
        adc #>(COLRAM-SCREEN)
:       sta FX_R_C64+1
        lda #0
        sta FX_R_ADDR
        sta FX_R_ACR
        tya
        clc
        adc fx_rp
        sta FX_R_ADDR+1
        lda fx_rb
        sta FX_R_BANK
        pla
        sta FX_R_CMD
        rts

; dg_on: the screen kept, the IRQ ours
dg_on:  lda DG_CTRL1
        and #$7F
        sta dg_tx
        lda VIC_MEMSETUP
        sta dg_tx+1
        lda DG_BANK
        sta dg_tx+2
        lda VIC_BORDER
        sta dg_tx+3
        sta dg_t20              ; (the split's, immediate; the lists')
        sta dg_e2
        lda VIC_BG0
        sta dg_tx+4
        sta dg_ink
        lda dg_tx
        sta dg_t11
        sta dg_a11
        lda DG_IDLE             ; the open border's graphics: none
        sta dg_idl
        lda #0
        sta DG_IDLE
        ldx #0
:       lda SCREEN,x
        sta lg_scr,x
        lda SCREEN+250,x
        sta lg_scr+250,x
        lda SCREEN+500,x
        sta lg_scr+500,x
        lda SCREEN+750,x
        sta lg_scr+750,x
        lda COLRAM,x
        sta lg_col,x
        lda COLRAM+250,x
        sta lg_col+250,x
        lda COLRAM+500,x
        sta lg_col+500,x
        lda COLRAM+750,x
        sta lg_col+750,x
        inx
        cpx #250
        bne :-
        lda fx_ru               ; and in the REU
        beq :+
        ldx #0
        lda #FX_STASH
        ldy #0
        jsr dg_dma
        lda #FX_STASH
        ldy #8
        jsr dg_dma
:       lda #0
        sta dg_d
        sta dg_q
        lda val+BMP_ITEM
        jsr dg_bank_set
        lda #<dg_lb             ; the lists: A, and B from S
        sta rs_b
        lda #>dg_lb
        sta rs_b+1
        ldx #<dg_la
        ldy #>dg_la
        jmp rs_start

; dg_off: the IRQ, the registers back; BITMAP drawn again (0-7 may have
; changed it)
dg_off: jsr rs_stop
        sei
        lda dg_tx
        sta DG_CTRL1
        lda dg_tx+1
        sta VIC_MEMSETUP
        lda dg_tx+2
        sta DG_BANK
        lda dg_tx+3
        sta VIC_BORDER
        lda dg_tx+4
        sta VIC_BG0
        lda dg_idl
        sta DG_IDLE
        cli
        lda #0                  ; the arrow again
        jsr pointer_shape
        lda tab
        cmp #4
        bne :+
        ldx #BMP_ITEM
        jsr draw_item
:       clc
        rts

; dg_bank_set: A = the bitmap (0-7: $0000 ... $E000): its registers, and
; in banks 1-3 its video matrix and the pointer's sprite
dg_bank_set:
        sta val+BMP_ITEM
        lsr a
        tay                     ; the bank
        lda #0
        bcc :+
        lda #8                  ; the upper half
:       ora dg_mx,y
        sta dg_i
        lda dg_tx+2
        and #$FC
        ora dg_bk,y
        tax
        sei                     ; (both at once for the IRQ)
        lda dg_i
        sta dg_b18
        stx dg_bdd
        cli
        lda dg_mp,y
        beq @r                  ; bank 0: the screen's rows above
        sta sp+1
        lda #0
        sta sp
        lda R6510               ; (UILAB's, put back)
        sta dg_i
        cpy #3
        bne :+
        sei                     ; bank 3: under the I/O
        lda #$34
        sta R6510
:       ldx #4                  ; the matrix: 4 pages of $1B
        ldy #0
        lda #DG_COLS
:       sta (sp),y
        iny
        bne :-
        inc sp+1
        dex
        bne :-
        lda sp+1                ; the sprite after it: its block,
        and #$3F                ;  (page & $3F) * 4
        asl a
        asl a
        dec sp+1                ; the pointers: the matrix + $3F8
        ldy #$FF
:       sta (sp),y
        dey
        cpy #$F7
        bne :-
        lda dg_i
        sta R6510
        cli
        jmp dg_spr
@r:     rts

; dg_spr: the pointer's sprite (SPR_DATA) copied into the bitmap's bank
; (1-3: after its matrix; bank 0's is SPR_DATA itself)
dg_spr: lda val+BMP_ITEM
        lsr a
        tay
        lda dg_mp,y
        beq @r
        clc
        adc #4
        sta sp+1
        lda #0
        sta sp
        lda R6510
        sta dg_i
        sei
        cpy #3
        bne :+
        lda #$34                ; bank 3: under the I/O
        sta R6510
:       ldy #63
:       lda SPR_DATA,y
        sta (sp),y
        dey
        bpl :-
        lda dg_i
        sta R6510
        cli
@r:     rts
dg_mx:  .byte $10, $E0, $20, $60        ; $D018: the matrix $0400 $7800 $8800 $D800
dg_bk:  .byte 3, 2, 1, 0                ; $DD00: banks 0-3
dg_mp:  .byte 0, $78, $88, $D8          ; the matrix's page (0: the screen)

;; The frame as two display lists (raster.inc, docs/RASTER.md): A the
; screen behind, B UILAB's, from S = 48 + 8d (rs_split: 3 lines above
; row d) on; B's WAITs are its own lines, from S (its row 0 at 3, its
; bottom edge at 203); RS_AT for the frame's own lines (the borders).
; dg_top (a CALL at line 14) sets S and the lists' JUMPs for the frame.

; list A: the screen behind
dg_la:  RS_WAIT DG_LTOP         ; vertical blank: 25 rows, black
dg_a11 = * + 2
        RS_POKE DG_CTRL1, $1B   ; (the text's)
        RS_POKE VIC_BORDER, DG_BORD
        RS_POKE VIC_BG0, DG_BORD
        RS_CALL dg_top          ; S, this frame's lists; the REU's step
        RS_LATE dg_reu          ;  (with interrupts on, then the KERNAL's)
        RS_KERNAL
dg_aj = * + 2
        RS_JUMP dg_abm          ; (not dragged: dg_aend)
dg_abm: RS_WAIT DG_LPRE         ; the bitmap's registers, in the border
        RS_POKE DG_CTRL1, DG_BMM
dg_b18 = * + 2
        RS_POKE VIC_MEMSETUP, 0 ; (dg_bank_set)
dg_bdd = * + 2
        RS_POKE DG_BANK, 0
dg_aend: RS_END                 ; (then B from S)

; list B: UILAB's screen, its lines from S
dg_lb:                          ; (its line 0: S)
dg_ink = * + 2
        RS_POKE VIC_BG0, 0      ; the text's ink (the bitmap has none)
        RS_CALL dg_spl          ; the text's registers, timed
        RS_AT DG_LBOT - 2       ; 24 rows: the bottom border, due at 251
        RS_POKE DG_CTRL1, $13   ;  for 25, not started: open to the top
        RS_CALL dg_bot          ; at 251 the band below: the paper
dg_bj = * + 2
        RS_JUMP dg_bed          ; (its edge not seen: dg_blo)
dg_bed: RS_WAIT 203             ; the dragged screen's bottom edge, 251 + 8d
dg_e2 = * + 2
        RS_POKE VIC_BG0, 0      ;  (the text's border)
dg_blo: RS_AT DG_LLOW           ; PAL: black below (NTSC: past its last
        RS_POKE VIC_BORDER, DG_BORD ; line, the frame's end)
        RS_POKE VIC_BG0, DG_BORD
        RS_END
dg_bnt: RS_AT 261               ; NTSC, d 2-3: the edge after its last
        RS_CALL dg_ned          ;  line, at 4 or 12
        RS_END

; dg_top: (A's CALL at 14) a step by the REU: this frame's d; then S and
; the JUMPs: A with the bitmap or not, B's edge seen or not, A's edge at
; the next frame's start (NTSC)
dg_top: lda dg_q
        beq :+
        lda dg_d                ; (the rows hidden by dg_reu)
        sta dg_fo
        lda dg_nx
        sta dg_d
:       ldy #$FF                ; (no B)
        lda dg_fr
        bne @bm                 ; the screen behind in front: whole
        lda dg_d
        bne @down
        lda dg_tx+3             ; not dragged: the text's colours, no
        sta VIC_BORDER          ;  bitmap
        lda dg_tx+4
        sta VIC_BG0
        lda #<dg_aend
        sta dg_aj
        lda #>dg_aend
        bne @aj
@down:  pha
        asl a                   ; S: 48 + 8d
        asl a
        asl a
        adc #48
        sta rs_split
        adc #2
        sta dg_lsp              ; the last bitmap line
        pla
        ldy #0                  ; B's edge: d 1-6 PAL, 1 NTSC; NTSC 2-3:
        bit app_caps            ;  after the last line
        bpl :+
        cmp #7
        bcs @no
        bcc @ed
:       cmp #2
        bcc @ed
        cmp #4
        bcs @no
        asl a                   ; (its line: 8d - 12)
        asl a
        asl a
        sbc #11                 ; (carry clear)
        sta dg_ned+1
        ldy #2
        bne @ed
@no:    ldy #1
@ed:    lda dg_tl,y
        sta dg_bj
        lda dg_th,y
        sta dg_bj+1
        ldy #0                  ; (S's bit 8)
@bm:    lda #<dg_abm
        sta dg_aj
        lda #>dg_abm
@aj:    sta dg_aj+1
        sty rs_split+1
        rts
dg_tl:  .byte <dg_bed, <dg_blo, <dg_bnt
dg_th:  .byte >dg_bed, >dg_blo, >dg_bnt

; dg_ned: (B's CALL at 261, NTSC, d 2-3) the edge, 251 + 8d after the
; last line: 4 or 12
dg_ned: lda #4
:       cmp DG_RASTER
        bne :-
        lda dg_tx+3
        sta VIC_BG0
        rts

; dg_spl: (B's CALL at S) at the end of the last bitmap line, in the
; border: the text's $D011, bank, matrix and font, border
dg_spl: ldx dg_tx+1
        ldy dg_tx+2
        lda dg_lsp
:       cmp DG_RASTER           ; (read at cycle r, 0-6, of that line)
        bne :-
dg_t11 = * + 1
        lda #$1B                ; (dg_tx)
        .repeat DG_PAD / 2 - 1  ; the stores at r + 8 + DG_PAD and 4, 8
        nop                     ;  cycles on: after the last bitmap
        .endrepeat              ;  fetch (54), before the badline's (15
        bit sp
        sta DG_CTRL1            ;  of the next line; a sprite there may
        sty DG_BANK             ;  hold the CPU at 6-10): the text mode,
        stx VIC_MEMSETUP        ;  the bank, the matrix and font; then
dg_t20 = * + 1
        lda #0
        sta VIC_BORDER
        rts

; dg_bot: (B's CALL at 249) at 251, the band below: the front screen's
; paper (the idle graphics: $3FFF, 0)
dg_bot: lda #DG_LBOT
:       cmp DG_RASTER
        bne :-
        lda #COL_PAPER
        sta VIC_BG0
        rts

; BITMAP's choices (a select control on FX)
sl_bmp: .byte 8, SEL_W
        scr "$0000"
        scr "$2000"
        scr "$4000"
        scr "$6000"
        scr "$8000"
        scr "$A000"
        scr "$C000"
        scr "$E000"
