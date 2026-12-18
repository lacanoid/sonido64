; ===========================================================================
; sidfind.inc - finding SIDs: where a second SID may be ($D420, $D500,
; $DE00: the usual places on an Ultimate 64 and on cartridges), whether a
; place is only a mirror of $D400 (a stock C64 has the SID at every $20 up
; to $D7FF), and which model answers there. Taken out of INFO; used by
; INFO (its list), MIDIPLAY and KLANG (sid_second).
;
; The program gives: sid_at (2 bytes: the place tested), sm_v (a byte),
; sid_at_z (2 bytes of zero page, for (zp),y); with SID_SECOND defined,
; also si_n (a byte) for sid_second; with SID_ANY (DEEPNOTE), sid_of_z
; (2 bytes of zero page) for sid_mirror_of, a mirror of any SID found.
; ===========================================================================

; A test at $DE00 writes the I/O 1 area, where a bank-switching cartridge
; has its register: KICK64 (cart/kick64.s, a Magic Desk / Domark .crt)
; switched itself off there with bit 7, and any other write switches its
; ROM on again over $8000-$9FFF (with "CBM80": RESTORE and a reset would
; go into it). So after a test there, $80 goes to $DE00: off again (to a
; SID there, voice 1's frequency, harmless). The testing code must not be
; at $8000-$9FFF.
SF_CART = $DE00                 ; (the cartridge's register: bit 7 off)
SF_OFF  = $80
SF_RASTER = $D012               ; (sid_mirror: a raster line apart)
SF_TURBO  = $D031               ; the U64's speed (common/turbo.inc's TB_REG)

; At any CPU speed (a U64's turbo, 2026-12-18): sid_mirror reads OSC3 a
; raster line apart (the SID's clock counts on at 1 MHz); sid_model's
; read is 12 cycles after the write, so it runs at 1 MHz: $D031 read,
; 0 written, then put back (with the turbo registers off in the U64's
; menu, or no U64, $D031 reads $FF and writes do nothing; firmware whose
; $D031 does not read back gets 15, full speed, back)

sid_lo: .byte <$D400, <$D420, <$D500, <$DE00
sid_hi: .byte >$D400, >$D420, >$D500, >$DE00

; sid_model: A = voice 3's output 12 cycles after it is let go at
; frequency $FFFF with the sawtooth: $0B a 6581, $0A an 8580 (as Sonido64's
; detect_sid). The addresses are patched in, so the timing is the same.
sid_model:
        lda sid_at
        clc
        adc #$12
        sta sm_c1+1
        sta sm_c2+1
        sta sm_c3+1
        lda sid_at
        clc
        adc #$0E
        sta sm_f1+1
        adc #1
        sta sm_f2+1
        lda sid_at
        clc
        adc #$1B
        sta sm_o+1
        lda sid_at+1
        sta sm_c1+2
        sta sm_c2+2
        sta sm_c3+2
        sta sm_f1+2
        sta sm_f2+2
        sta sm_o+2
        php
        sei
        lda SF_TURBO            ; (1 MHz for the test: above)
        sta sm_v
        lda #0
        sta SF_TURBO
        lda #$FF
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
        lda sm_v                ; the speed as it was
        sta SF_TURBO
        jsr sf_off
        plp
        txa
        rts

; sf_off: after a test at $DE00, a cartridge there off again (above);
; A used, the flags kept
sf_off: php
        lda sid_at+1
        cmp #>SF_CART
        bne :+
        lda #SF_OFF
        sta SF_CART
:       plp
        rts

; sid_mirror: carry set when sid_at is $D400 again (a mirror): $D400's
; voice 3 runs with noise; the test bit is set at sid_at; if $D41B then
; stays still (8 times a raster line apart), the test bit stopped $D400
; itself
sid_mirror:
        lda sid_at
        sta sid_at_z
        lda sid_at+1
        sta sid_at_z+1
        lda #$FF
        sta $D40E
        sta $D40F
        lda #$80                ; noise, running
        sta $D412
        ldy #$12
        lda #$08                ; the test bit there
        sta (sid_at_z),y
        ldx #8
:       lda $D41B
        sta sm_v
        lda SF_RASTER           ; a line later: still?
:       cmp SF_RASTER
        beq :-
        lda $D41B
        cmp sm_v
        bne @runs
        dex
        bne :--
        sec                     ; still: a mirror
        bcs @r
@runs:  clc
@r:     lda #0
        sta $D412
        ldy #$12
        sta (sid_at_z),y
        jmp sf_off

.ifdef SID_ANY
; sid_mirror_of (with SID_ANY; DEEPNOTE's up to 8): as sid_mirror, but a
; mirror of the SID at sid_of_z (2 bytes of zero page, its base) instead
; of $D400's; X, Y used
sid_mirror_of:
        lda sid_at
        sta sid_at_z
        lda sid_at+1
        sta sid_at_z+1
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
        lda SF_RASTER           ; a line later: still?
:       cmp SF_RASTER
        beq :-
        lda (sid_of_z),y
        cmp sm_v
        bne @runs
        dex
        bne @l
        sec                     ; still: a mirror
        bcs @r
@runs:  clc
@r:     lda #0
        ldy #$12
        sta (sid_at_z),y
        sta (sid_of_z),y
        jmp sf_off
.endif

.ifdef SID_SECOND
; sid_second: the second SID: A (low) Y (high) its address, Y = 0: none.
; The first of $D420, $D500, $DE00 that is not a mirror of $D400 and
; answers as a 6581 or an 8580 (sid_model)
sid_second:
        ldx #1
@t:     stx si_n
        lda sid_hi,x
        sta sid_at+1
        lda sid_lo,x
        sta sid_at
        jsr sid_mirror
        bcs @n
        jsr sid_model
        cmp #$0B
        beq @y
        cmp #$0A
        beq @y
@n:     ldx si_n
        inx
        cpx #4
        bne @t
        lda #0
        tay
        rts
@y:     lda sid_at
        ldy sid_at+1
        rts
.endif
