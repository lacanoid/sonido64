; ===========================================================================
; video.inc - the video chips: the VIC-II's raster lines counted (PAL 312,
; NTSC 263 or 262), a C128's VDC found (there in C64 mode too). Taken out
; of INFO; used by INFO and SYSINFO.
;
; The program gives: lmax (2 bytes: the lines), sm_v (a byte).
; ===========================================================================

VID_CTRL1  = $D011              ; bit 7: the raster line's bit 8
VID_RASTER = $D012
VDC_ADR    = $D600              ; the VDC: its address register, status
VDC_DATA   = $D601              ;  and its data register

; vid_lines: lmax = the raster lines: the highest line seen over a few
; frames, + 1 (A X Y used). Each read with the IRQ held off: an IRQ
; between the two reads (bit 8 set at the last line, the low byte read
; after the IRQ, lines later) would count line 256 + 10 on NTSC
vid_lines:
        lda #0
        sta lmax
        ldx #0
        ldy #48                 ; (48 * 256 reads: about 6 frames)
@l:     sei
        bit VID_CTRL1
        bpl @n                  ; line 256 and up only
        lda VID_RASTER
        cmp lmax
        bcc @n
        sta lmax
@n:     cli
        dex
        bne @l
        dey
        bne @l
        lda lmax                ; lines = 256 + the highest + 1
        clc
        adc #1
        tax
        lda #1
        adc #0
        sta lmax+1
        stx lmax
        rts

; vdc_find: carry clear and A = its version (the status's bits 0-2) when
; a VDC is there: its register 18 (the update address, high) keeps $55
; and $AA written to it through $D600/$D601; carry set: none
vdc_find:
        lda #$55
        jsr vdc_try
        bne @none
        lda #$AA
        jsr vdc_try
        bne @none
        lda VDC_ADR
        and #$07
        clc
        rts
@none:  sec
        rts

; vdc_try: Z set when register 18 gives back A
vdc_try:
        sta sm_v
        ldx #18
        jsr vdc_reg
        bcs @no
        lda sm_v
        sta VDC_DATA
        ldx #18
        jsr vdc_reg
        bcs @no
        lda VDC_DATA
        cmp sm_v
        rts
@no:    lda #1                  ; (Z clear)
        rts

; vdc_reg: select register X, then wait for ready (bit 7); carry set if
; it never comes (no VDC)
vdc_reg:
        stx VDC_ADR
        ldy #0
:       bit VDC_ADR
        bmi :+
        dey
        bne :-
        sec
        rts
:       clc
        rts
