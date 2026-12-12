; ===========================================================================
; uidrag.inc - UILAB's experiment: the screen dragged down, as on the
; Amiga (docs/GUI.md, Experiments). Only in UILAB for now.
;
; Press on the title bar and drag down (or D: a row down); let go and it
; stays; back up to row 0 and it is UILAB again. While it is down, UILAB
; is frozen and the keys are the drag's: CRSR down/up a row, 0-7 the
; bitmap, + and - the next, HOME, RUN/STOP, <- or D back up.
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
; Three raster IRQs a frame (CINV, the CIA's timer IRQ off meanwhile): at
; the bottom (251) the bitmap's registers ($D011 $3B, $D018, $DD00's bank)
; and the KERNAL's IRQ after it (the keys, the clock: a jiffy a frame); at
; line 14 (vertical blank on PAL and NTSC) the border above; 3 lines
; above the row the screen starts on, the text's $D011, $D018, $DD00 and
; border, timed to the border at the end of the last bitmap line.
;
; The front screen, a row a step: its 1000 characters and colours are
; kept (lg_scr, lg_col, and with a REU also in the slides' pages, fx.inc)
; and rows d-24 of the screen are rows 0-(24-d) of it, copied there; the
; rows above d hold $1B in the screen (bank 0's bitmap takes its colours
; from $0400, so they cannot keep the rows that went off at the bottom;
; colour RAM is not shown above). With a REU: two DMA fetches in the
; bottom IRQ, done before the top (tear-free, PAL and NTSC); else the CPU
; copies from the top down, behind the raster, from just below the old
; and new split, so the frame shows the old screen whole and the next the
; new one whole (two frames a row). Back at row 0 all 25 rows are copied
; back: the screen as it was, to the byte.
; Each bank's bitmap needs a video matrix and the pointer's sprite in that
; bank: $0400 and $3780 in bank 0; $7800/$7C00 (bank 1), $8800/$8C00
; (bank 2), $D800/$DC00 under the I/O (bank 3), filled when chosen.
; ===========================================================================

DG_CTRL1  = $D011               ; the VIC-II: control 1, raster, IRQs
DG_RASTER = $D012
DG_IRR    = $D019
DG_IMR    = $D01A
DG_ICR1   = $DC0D               ; CIA 1's interrupt control
DG_BANK   = $DD00               ; CIA 2's port A: the VIC's bank (bits 0-1)
DG_LBOT   = 251                 ; the bottom border
DG_LTOP   = 14                  ; vertical blank: PAL 300-15, NTSC 13-40
DG_PAD    = 47                  ; the split's timing: cycles (odd)
DG_LPRE   = 46                  ; the bitmap's registers, in the open border
DG_IDLE   = $3FFF               ; bank 0's last byte: the open border's
                                ;  graphics (chars14_mac's last byte)
DG_COLS   = $1B                 ; the bitmap: white on dark grey
DG_BORD   = 0                   ; the border above: black
DG_BMM    = $3B                 ; $D011: bitmap, the screen on, 25 rows
KEY_HOME  = $13

        .segment "BSS"
dg_d:    .res 1                 ; rows down now (0: not dragged)
dg_t:    .res 1                 ;  wanted
dg_hold: .res 1                 ; the title bar held by the mouse
dg_q:    .res 1                 ; 1: the bottom IRQ moves to dg_nx (REU)
dg_nx:    .res 1
dg_ph:   .res 1                 ; the next IRQ: 0 bottom, 1 top, 2 split
dg_lsp:  .res 1
dg_el:   .res 1                 ; the band below's end: its line (low)
dg_ra:   .res 2                 ; the REU's offset (dg_reu)                 ; the split: the last bitmap line
dg_tx:   .res 5                 ; the text's $D011 $D018 $DD00 $D020 $D021
dg_idl:  .res 1                 ; what was at DG_IDLE
dg_bm:   .res 2                 ; the bitmap's $D018 $DD00
dg_cinv: .res 2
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
        jsr dg_on
@loop:  lda #1                  ; a frame (the bars still)
        sta still
        jsr tick
        lda #0                  ; (carry kept: a click)
        sta still
        lda dg_hold
        beq @press
        lda in_p1               ; held: the title bar where the pointer is
        and #MB_LEFT
        bne @held
        sta dg_hold             ; let go: it stays
        beq @keys
@held:  jsr mouse_cell
        lda mc_row
        sta dg_t
        jmp @keys
@press: bcc @keys               ; pressed on the title bar: held
        lda mc_btn
        cmp #MB_LEFT
        bne @keys
        lda mc_row
        cmp dg_d
        bne @keys
        lda #1
        sta dg_hold
@keys:  jsr GETIN
        beq @step
        jsr dg_key
@step:  lda dg_d                ; a row towards dg_t
        cmp dg_t
        beq @at
        bcc @down
        sbc #1
        bcs @mv
@down:  adc #1
@mv:    jsr dg_move
        jmp @loop
@at:    ora dg_hold             ; at the top and let go: the end
        bne @loop
        jmp dg_off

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
:       cmp #'0'                ; 0-7: the bitmap
        bcc @pm
        cmp #'8'
        bcs @pm
        sbc #'0'-1              ; (carry clear: - '0')
        jmp dg_bank_set
@pm:    ldx val+BMP_ITEM
        cmp #'+'
        bne :+
        inx
        txa
        and #7
        jmp dg_bank_set
:       cmp #'-'
        bne :+
        dex
        txa
        and #7
        jmp dg_bank_set
:       ldx #3                  ; back up
:       cmp dg_back,x
        beq @top
        dex
        bpl :-
        rts
@top:   lda #0
        sta dg_t
        rts
dg_back: .byte KEY_HOME, KEY_STOP, KEY_BACK, 'D'

; dg_move: A = the rows down next (a row from dg_d)
dg_move:
        sta dg_nx
        lda fx_ru
        beq @cpu
        lda #1                  ; the REU: in the bottom IRQ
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
:       lda DG_RASTER           ; above it (lines 256-311 read as 0-55)
        cmp dg_i
        bcs :-
:       lda DG_RASTER           ; and there
        cmp dg_i
        bcc :-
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

; dg_reu: (the bottom IRQ) rows [n, 25) fetched from the REU: rows 0-(24-n)
; (interrupts on: a DMA a row and plane, 40 cycles, so the IRQs that
; come meanwhile are late by a line at most: they wait for their line)
dg_reu: jsr dg_fill
        ldx dg_nx
        stx dg_d
        lda #0
        sta dg_ra
        sta dg_ra+1
        cli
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
        sei
        lda #0
        sta dg_q
        rts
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
        sta dg_t20              ; (the split's, immediate)
        lda VIC_BG0
        sta dg_tx+4
        lda dg_tx
        sta dg_t11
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
        sta dg_ph
        lda val+BMP_ITEM
        jsr dg_bank_set
        sei
        lda CINV
        sta dg_cinv
        lda CINV+1
        sta dg_cinv+1
        lda #$7F                ; the CIA's timer IRQ off: the raster's
        sta DG_ICR1
        lda DG_ICR1
        lda #<dg_irq
        sta CINV
        lda #>dg_irq
        sta CINV+1
        lda #DG_LBOT-2
        sta DG_RASTER
        lda dg_tx
        sta DG_CTRL1
        lda #1
        sta DG_IMR
        sta DG_IRR
        cli
        rts

; dg_off: the IRQ, the registers back; BITMAP drawn again (0-7 may have
; changed it)
dg_off: sei
        lda #0
        sta DG_IMR
        lda #$0F
        sta DG_IRR
        lda dg_cinv
        sta CINV
        lda dg_cinv+1
        sta CINV+1
        lda #$81
        sta DG_ICR1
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
        sta dg_bm
        stx dg_bm+1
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
        ldy #63                 ; the sprite, after it
:       lda SPR_DATA,y
        sta (sp),y
        dey
        bpl :-
        lda sp+1                ; its block: (page & $3F) * 4
        and #$3F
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
@r:     rts
dg_mx:  .byte $10, $E0, $20, $60        ; $D018: the matrix $0400 $7800 $8800 $D800
dg_bk:  .byte 3, 2, 1, 0                ; $DD00: banks 0-3
dg_mp:  .byte 0, $78, $88, $D8          ; the matrix's page (0: the screen)

; dg_irq: four raster IRQs a frame (CINV: A, X, Y on the stack)
dg_irq: lda DG_IRR
        sta DG_IRR
        ldx dg_ph
        cpx #3
        beq :+
        jmp dgi_oth
:       lda dg_tx+4             ; the split: the text's ink first (not
        sta VIC_BG0             ;  used by the bitmap), then at the end of
        ldx dg_tx+1             ;  the last bitmap line, in the border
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
        lda #0
        jmp dgi_next
dgi_oth:
        txa
        beq dgi_bot
        dex
        bne :+
        jmp dgi_top
:       dex
        bne dgi_end
dgi_pre:   lda #DG_BMM             ; above the screen, in the open border
        sta DG_CTRL1            ;  (black in either mode): the bitmap
        lda dg_bm
        sta VIC_MEMSETUP
        lda dg_bm+1
        sta DG_BANK
        lda dg_d                ; the split: 3 lines above row d (51 + 8d)
        asl a
        asl a
        asl a
        adc #48
        sta DG_RASTER
        adc #2
        sta dg_lsp
        lda #3
        sta dg_ph
        jmp dgi_rti
dgi_bot:
        lda #DG_LTOP            ; next: the top (bit 8 clear)
        ldy #1
        ldx dg_d
        beq dgi_b1
        dex                     ; the band below ends 8d lines below 251
        bit app_caps            ;  (the dragged screen's bottom edge) if
        bpl :+                  ;  that is seen: PAL to 299 (d 1-6), NTSC
        cpx #6                  ;  to 12, after 262 (d 1-3)
        bcs dgi_b0
        bcc :++
:       cpx #3
        bcs dgi_b0
        txa
        adc #6
        tax
:
        lda dg_eel,x
        sta dg_el
        lda dg_ebh,x            ; its line - 2, bit 8 in $D011's bit 7
        ldy #4
        ora #$13                ; (24 rows)
        .byte $2C               ; (BIT: the next LDA skipped)
dgi_b0: lda #$13                ; 24 rows: the bottom border, due at 251
        sta DG_CTRL1            ;  for 25, not started: it stays open
        lda #DG_LBOT            ;  to the top of the screen
:       cmp DG_RASTER
        bne :-
        lda #COL_PAPER          ; the band below: the front screen's paper
        sta VIC_BG0             ;  (the idle graphics: $3FFF, 0)
        lda #DG_LTOP
        cpy #4
        bne dgi_b1
        lda dg_ebl,x
dgi_b1: sta DG_RASTER
        sty dg_ph
        lda dg_q                ; a step by the REU
        beq :+
        jsr dg_reu
:       jmp (dg_cinv)           ; the KERNAL's: the keys, the clock
dgi_end:                        ; the band below ends: the border's colour
        lda dg_el
:       cmp DG_RASTER
        bne :-
        lda dg_tx+3
        sta VIC_BG0
        lda #$13                ; (bit 8 clear)
        sta DG_CTRL1
        lda #DG_LTOP
        sta DG_RASTER
        lda #1
        sta dg_ph
        bne dgi_rti
dgi_top:   lda dg_tx               ; 25 rows again (the border stays open
        sta DG_CTRL1            ;  until 251)
        lda dg_d
        beq dgi_t0
        lda #DG_BORD            ; the band above: the background's border
        sta VIC_BORDER
        sta VIC_BG0
        lda #DG_LPRE
        sta DG_RASTER
        lda #2
        sta dg_ph
        bne dgi_rti
dgi_t0:    lda dg_tx+3             ; not dragged (now): the text's colours
        sta VIC_BORDER
        lda dg_tx+4
        sta VIC_BG0
        lda #0
dgi_next:  sta dg_ph
        lda #DG_LBOT-2
        sta DG_RASTER
dgi_rti:   pla
        tay
        pla
        tax
        pla
        rti

; the band below's end (d 1-6 PAL, 1-3 NTSC): the IRQ's line - 2 (low
; byte, bit 8 as $D011's bit 7), the line's low byte: 251 + 8d (NTSC:
; after 262 from 0)
dg_ebl: .byte <257, <265, <273, <281, <289, <297,  <257, 2, 10
dg_ebh: .byte $80, $80, $80, $80, $80, $80,  $80, 0, 0
dg_eel: .byte <259, <267, <275, <283, <291, <299,  <259, 4, 12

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
