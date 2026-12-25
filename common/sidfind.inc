; ===========================================================================
; sidfind.inc - finding the SIDs: one search for every program (the user,
; 2026-12-25: "consider common SID detection routines; now each program
; ... seems to detect a different number"; DEEPNOTE's, before only its own).
; Used by DEEPNOTE, MIDIPLAY, KLANG, INFO, SYSINFO, KICK64.
;
; sid_find (A not 0: on a C128, its VDC at $D600 not touched): nsid, the
; SIDs found (at least 1, at most SID_MAX, 8), and for each sid_lo, sid_hi
; its address, sid_os what it answered ($0B a 6581, $0A an 8580): $D400,
; then each $20 from $D420 to $D7E0 and from $DE00 to $DEE0 that is no
; mirror of one found (a stock C64 has the SID at every $20 up to $D7FF)
; and answers as a SID. A, X, Y changed; interrupts off while a place is
; tried.
;
; The program gives: sid_at_z and sid_of_z (2 bytes of zero page each,
; that no interrupt changes), nsid (a byte), sf_v (SF_VARS bytes: the lists and the work; may be lent
; again once they are read); with SID_NOCART defined, $DE00 is left alone
; (KICK64: its own cartridge is there).
; ===========================================================================

SID_MAX = 8
sid_at  = sid_at_z              ; the place tried
sm_v    = sf_v
sf_spd  = sf_v + 1              ; the turbo as found
sf_128  = sf_v + 2
sf_x    = sf_v + 3
sid_lo  = sf_v + 4
sid_hi  = sid_lo + SID_MAX
sid_os  = sid_hi + SID_MAX
SF_VARS = 4 + 3 * SID_MAX

; A test at $DE00 writes the I/O 1 area, where a bank-switching cartridge
; has its register: KICK64 (cart/kick64.s, a Magic Desk / Domark .crt)
; switched itself off there with bit 7, and any other write switches its
; ROM on again over $8000-$9FFF (with "CBM80": RESTORE and a reset would
; go into it). So after a test there, $80 goes to $DE00: off again (to a
; SID there, voice 1's frequency, harmless). The testing code must not be
; at $8000-$9FFF.
SF_CART = $DE00                 ; (the cartridge's register: bit 7 off)
SF_OFF  = $80
SF_CTRL1  = $D011
SF_RASTER = $D012
SF_TURBO  = $D031               ; the U64's speed (common/turbo.inc's TB_REG)

; All at 1 MHz: a U64's turbo ($D031) off for the search, two raster lines
; for the new speed to take, then back as it was (no U64, or its turbo
; registers off: $D031 reads $FF, the writes do nothing)
sid_find:
        sta sf_128
        lda SF_TURBO
        sta sf_spd
        lda #0
        sta SF_TURBO
        jsr sf_line
        jsr sf_line
        lda #<$D400
        sta sid_at
        lda #>$D400
        sta sid_at+1
        lda #0
        sta nsid
        php
        sei
        jsr sid_model           ; ($D400: there, whatever it answers)
        jsr @add
        plp
@next:  lda sid_at              ; the next place
        clc
        adc #$20
        sta sid_at
        bcc :+
        inc sid_at+1
:       lda sid_at+1
.ifdef SID_NOCART
        cmp #$D8
        beq @done
.else
        cmp #$D8
        bne :+
        lda #>SF_CART
        sta sid_at+1
:       cmp #>SF_CART+1
        beq @done
.endif
        cmp #$D6
        bne :+
        ldx sf_128
        bne @next
:       php
        sei
        jsr sf_mirror
        bcs @no
        jsr sid_model
        cmp #$0B                ; a 6581
        beq @yes
        cmp #$0A                ;  an 8580
        bne @no
@yes:   jsr @add
@no:    plp
        lda nsid
        cmp #SID_MAX
        bne @next
@done:  lda sf_spd
        sta SF_TURBO
        rts

@add:   ldx nsid                ; one more: A its answer
        sta sid_os,x
        lda sid_at
        sta sid_lo,x
        lda sid_at+1
        sta sid_hi,x
        inc nsid
        rts

; sf_line: to the next raster line (A changed)
sf_line:
        lda SF_RASTER
:       cmp SF_RASTER
        beq :-
        rts

; sid_model: A = voice 3's output 12 cycles after it is let go at
; frequency $FFFF with the sawtooth: $0B a 6581, $0A an 8580 (as KLING's
; detect_sid). The addresses are patched in, so the timing is the same;
; where the VIC takes no bad lines (lines 251 to 39), which would delay
; the read
sid_model:
        lda sid_at
        ora #$12                ; (a place is a multiple of $20)
        sta sm_c1+1
        sta sm_c2+1
        sta sm_c3+1
        lda sid_at
        ora #$0E
        sta sm_f1+1
        ora #$0F
        sta sm_f2+1
        lda sid_at
        ora #$1B
        sta sm_o+1
        lda sid_at+1
        sta sm_c1+2
        sta sm_c2+2
        sta sm_c3+2
        sta sm_f1+2
        sta sm_f2+2
        sta sm_o+2
:       bit SF_CTRL1            ; (line 256 on)
        bmi :+
        lda SF_RASTER
        cmp #40
        bcc :+
        cmp #251
        bcc :-
:       lda #$FF
sm_c1:  sta $FFFF               ; test bit (and the rest) on
sm_f1:  sta $FFFF
sm_f2:  sta $FFFF
        lda #$20                ; sawtooth, test off
sm_c2:  sta $FFFF
        nop
        nop
        nop
        nop
sm_o:   lda $FFFF
        tax
        lda #0
sm_c3:  sta $FFFF
        jsr sf_off
        txa
        rts

; sf_off: after a test at $DE00, a cartridge there off again (above);
; A used, the flags kept
sf_off:
.ifndef SID_NOCART
        php
        lda sid_at+1
        cmp #>SF_CART
        bne :+
        lda #SF_OFF
        sta SF_CART
:       plp
.endif
        rts

; sf_mirror: carry set when sid_at is a SID found again: a found one's
; voice 3 runs with noise, the test bit is set at sid_at; if its OSC3 then
; stays still (8 times a raster line apart), the test bit stopped it itself
sf_mirror:
        ldx nsid
@f:     dex
        bmi @new
        stx sf_x
        lda sid_lo,x
        sta sid_of_z
        lda sid_hi,x
        sta sid_of_z+1
        lda #$FF
        ldy #$0E
        sta (sid_of_z),y
        iny
        sta (sid_of_z),y
        ldy #$12
        lda #$80                ; noise, running
        sta (sid_of_z),y
        lda #$08                ; the test bit there
        sta (sid_at_z),y
        ldx #8
        ldy #$1B
@l:     lda (sid_of_z),y
        sta sm_v
        jsr sf_line             ; a line later: still?
        lda (sid_of_z),y
        cmp sm_v
        clc
        bne @r                  ; (runs)
        dex
        bne @l
        sec                     ; still: a mirror
@r:     lda #0
        ldy #$12
        sta (sid_at_z),y
        sta (sid_of_z),y
        jsr sf_off
        ldx sf_x
        bcc @f
        rts
@new:   clc
        rts
