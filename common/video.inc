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

; vid_lines: lmax = the raster lines: the last one seen of lines 256 and
; up, + 1 (A X used). By the raster, so right at any CPU speed; IRQs held
; off, two frames at most: one there would hide lines, on NTSC all six
vid_lines:
        php
        sei
:       bit VID_CTRL1           ; out of lines 256 and up ...
        bmi :-
:       bit VID_CTRL1           ; ... to line 256
        bpl :-
@l:     lda VID_RASTER
        bit VID_CTRL1           ; (still up there: a line of theirs)
        bpl @e
        tax
        jmp @l
@e:     plp
        inx                     ; lines = 256 + the last + 1
        stx lmax
        lda #1
        sta lmax+1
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
