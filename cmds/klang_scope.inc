; ===========================================================================
; klang_scope.inc - KLANG's scopes (0.20, part of klang.s; docs/KLANG.md)
;
; The user: "add oscilloscopes from sonido to klang". One scope a voice,
; below the list (rows 15-17), each Sonido64's trace (24 samples, about
; two periods, scaled by the envelope; common/scopedraw.inc draws it) in
; a sprite (4-6), the voice's number left of it in its colour. Two SIDs:
; each sprite two traces, half high: voice n above, voice n + 3 below.
;
; The SID lets only voice 3 be read (OSC3, ENV3), so the traces are
; worked out from the engine's state: the waveform (sh_ctrl, combined ones
; ANDed; two periods shown, whatever the pitch), the pulse width (v_pwh,
; v_pwl), noise from a shift register; and an envelope of their own, from the voice's AD/SR
; (v_ad, v_sr) and its gate, a frame at a time (sc_lh: 0-255; the SID's
; rates, its decay and release exponential by the same steps). The sound is not touched: all of it in the main loop,
; reading the engine's variables.
;
; Once a frame (sc_tick): every voice's envelope; then a trace sampled,
; the next voice that sounds (or has yet to be drawn flat), and drawn the
; frame after: a note alone at 25 a second, three voices at about 8 each.
; ===========================================================================

SC_SPR   = 4                    ; sprites 4-6 (the pointer: 7)
SC_BITS  = 7 << SC_SPR
SC_ROW   = 15                   ; rows 15-17, below the list
SC_Y     = 50 + SC_ROW*8 + 2          ; (in the middle of the three rows)
SC_STEP  = 512*256/23            ; the phase from sample to sample (8.8)
VIC_SPR0 = $D000                ; sprite 0's x, y (then 1's ...)
VIC_SPREXY = $D017              ; sprites stretched up, in front or behind
VIC_SPRPRI = $D01B              ;  the text, in multicolour, stretched
VIC_SPRMC  = $D01C              ;  across
VIC_SPREXX = $D01D
VIC_SPRC0  = $D027              ; sprite 0's colour
SCOPE_DATA = sc_buf             ; (scopedraw.inc: the trace drawn here,
                                ;  then copied to the voice's sprite)

; scope_on: the sprites placed, coloured and on, the voices' numbers; all
; drawn again (draw_screen)
scope_on:
        ldx #2
@s:     txa
        clc
        adc #<(sc_spr/64)
        sta SPR_PTRS+SC_SPR,x
        lda #COL_TRACE
        sta VIC_SPRC0+SC_SPR,x
        txa
        asl a
        tay
        lda sc_x,x
        sta VIC_SPR0+SC_SPR*2,y
        lda #SC_Y
        sta VIC_SPR0+SC_SPR*2+1,y
        lda #0
        sta sc_flat,x
        sta sc_flat+3,x
        dex
        bpl @s
        lda #<~SC_BITS
        and VIC_SPRXHI
        sta VIC_SPRXHI
        lda #<~SC_BITS
        and VIC_SPREXY
        sta VIC_SPREXY
        lda #<~SC_BITS
        and VIC_SPRPRI
        sta VIC_SPRPRI
        lda #<~SC_BITS
        and VIC_SPRMC
        sta VIC_SPRMC
        lda #<~SC_BITS
        and VIC_SPREXX
        sta VIC_SPREXX
        lda #SC_BITS
        ora VIC_SPREN
        sta VIC_SPREN
        lda #$5A                    ; (the noise's shift register: not 0)
        sta sc_rnd
        lda #0                      ; the numbers: row 16; two SIDs: 15
        sta sc_i                    ;  (voices 1-3) and 17 (4-6)
@n:     ldx #SC_ROW+1
        lda nchips
        cmp #2
        bcc :+
        ldx #SC_ROW
        lda sc_i
        cmp #3
        bcc :+
        ldx #SC_ROW+2
:       ldy sc_i
        lda sc_lc,y
        tay
        jsr at
        lda sc_i
        clc
        adc #'1'
        jsr scr_rev
        ldy #0
        sta (dp),y
        ldx sc_i
        lda v_lit_col,x
        sta (ep),y
        inc sc_i
        lda sc_i
        cmp nvoices
        bcc @n
        rts

; scope_off: the sprites off (the file chooser's screen)
scope_off:
        lda #<~SC_BITS
        and VIC_SPREN
        sta VIC_SPREN
        rts

; sc_tick: once a frame (the main loop): the envelopes, a frame each
; since the last; one trace drawn
sc_tick:
.ifdef SCOPE_TIME
        lda VIC_RASTER              ; (the test build: the raster line here;
        sta st_env                  ;  ENV3 and voice 3's model logged a
        lda SID_ENV3
        ldx st_i                    ;  frame each, ST_LOG)
        inx
        beq :+
        stx st_i
        sta ST_LOG,x
        lda sc_lh+2
        sta ST_LOG+$100,x
:
.endif
        lda frame
        sec
        sbc sc_fr
        beq @pick
.ifdef SCOPE_TIME
        cmp #2                      ; (the test build: frames the main loop
        bcc :+                      ;  missed)
        inc st_miss
:
.endif
        cmp #9
        bcc :+
        lda #8                      ; (after a load: no more than 8)
:       sta sc_n
        lda frame
        sta sc_fr
@f:     ldx vlast
:       jsr sc_env
        dex
        bpl :-
        dec sc_n
        bne @f
@pick:  lda sc_half                  ; sampled the frame before: drawn now
        beq :+
        lda #0
        sta sc_half
        jmp sc_show
:       ldy nvoices                 ; the next voice that sounds, or is
@nx:    ldx sc_v                    ;  not yet drawn flat
        inx
        cpx nvoices
        bcc :+
        ldx #0
:       stx sc_v
        lda sc_lh,x
        cmp #$10
        bcs sc_draw
        lda sc_flat,x
        beq sc_draw
        dey
        bne @nx
        rts

; sc_draw: voice X's trace
sc_draw:
.ifdef SCOPE_TIME
        jsr st_start
.endif
        lda sc_lh,x                 ; the envelope: one of 16 levels, as
        lsr a                       ;  Sonido64's (ENV3 / 16)
        lsr a
        lsr a
        lsr a
        ldy #0
        sta sc_e
        lda sh_ctrl,x               ; no waveform, or the test bit: flat
        and #$F8
        sta sc_w
        cmp #$10
        bcc @flat
        and #$08
        beq :+
@flat:  sty sc_e
:       lda sc_e
        bne :+
        iny
:       tya
        sta sc_flat,x
        lda v_pwh,x                 ; the pulse width's top 8 bits
        asl a
        asl a
        asl a
        asl a
        sta sc_pw
        lda v_pwl,x
        lsr a
        lsr a
        lsr a
        lsr a
        ora sc_pw
        sta sc_pw
        lda sc_e                    ; sample/8 -> line 0-20 for this level:
        asl a                       ;  10 - (j - 15.5) x S/256, S = 10e + 5
        sta sc_t                    ;  (scope_y's row, by steps of S)
        asl a
        asl a
        adc sc_t
        adc #5
        sta sc_s
        ldy #0
        sty sc_yh
        asl a                       ; 16 S - S/2 + 10.5 x 256
        rol sc_yh
        asl a
        rol sc_yh
        asl a
        rol sc_yh
        asl a
        rol sc_yh
        sta sc_yl
        lda sc_s
        lsr a
        sta sc_t
        lda sc_yl
        sec
        sbc sc_t
        sta sc_yl
        lda sc_yh
        sbc #0
        sta sc_yh
        lda sc_yl
        clc
        adc #$80
        sta sc_yl
        lda sc_yh
        adc #$0A
        sta sc_yh
:       lda sc_yh
        sta sc_ytab,y
        lda sc_yl
        sec
        sbc sc_s
        sta sc_yl
        bcs :+
        dec sc_yh
:       iny
        cpy #32
        bne :--
        lda sc_rnd                  ; the first sample's phase: anywhere,
        sta sc_ph+1                 ;  as the real scope catches it
        lda #0
        sta sc_ph
        stx sc_vx
        ldx #0
@s:     lda sc_rnd                  ; the noise: a new value each sample
        asl a
        bcc :+
        eor #$1D
:       sta sc_rnd
        ldy sc_ph+1                 ; Y: the phase (0-255); the waveforms
        lda #$FF                    ;  chosen ANDed
        bit sc_w
        bpl :+
        and sc_rnd                  ; noise
:       bvc :+
        cpy sc_pw                   ; pulse: high from the width on
        bcs :+
        lda #0
:       sta sc_a
        lda sc_w
        and #$20
        beq :+
        tya                         ; sawtooth
        and sc_a
        sta sc_a
:       lda sc_w
        and #$10
        beq :++
        tya                         ; triangle
        bpl :+
        eor #$FF
:       asl a
        and sc_a
        sta sc_a
:       lda sc_a
        lsr a
        lsr a
        lsr a
        tay
        lda sc_ytab,y
        sta sbuf,x
        lda sc_ph                   ; the next: two periods over the 23
        clc                         ;  steps, whatever the pitch (Sonido64
        adc #<SC_STEP               ;  shows less of a low note, as its
        sta sc_ph                   ;  samples can be at most 164 cycles
        lda sc_ph+1                 ;  apart)
        adc #>SC_STEP
        sta sc_ph+1
        inx
        cpx #24
        bne @s
        inc sc_half                 ; (drawn the next frame: half the time
.ifdef SCOPE_TIME                   ;  in each, for NTSC's shorter frames)
        jmp st_stop
.else
        rts
.endif

; sc_show: the trace of sc_vx sampled (sbuf) drawn, into its sprite
sc_show:
.ifdef SCOPE_TIME
        jsr st_start
.endif
        jsr scope_trace             ; (common/scopedraw.inc, into sc_buf)
        ldx sc_vx                   ; to the voice's sprite: whole, or (two
        lda sc_hb,x                 ;  SIDs) every other line, half high
        tax
        lda nchips
        cmp #2
        bcs @half
        txa
        adc #62                     ; (carry clear)
        tax
        ldy #62
:       lda sc_buf,y
        sta sc_spr,x
        dex
        dey
        bpl :-
        bmi @done
@half:  ldy #0                      ; lines 0, 2 ... 18 (10: the middle)
:       lda sc_buf,y
        sta sc_spr,x
        lda sc_buf+1,y
        sta sc_spr+1,x
        lda sc_buf+2,y
        sta sc_spr+2,x
        inx
        inx
        inx
        tya
        clc
        adc #6
        tay
        cpy #60
        bne :-
@done:
.ifdef SCOPE_TIME
        jmp st_stop
.else
        rts
.endif

; sc_env: voice X's envelope, a frame on: the attack to 255, the decay to
; the sustain level, held, the release to 0 (the hard restart: 0 at once)
sc_env: lda v_pend,x
        beq :+
        lda #0
        sta sc_ll,x
        sta sc_lh,x
        sta sc_st,x
        rts
:       lda sh_ctrl,x
        lsr a
        bcs @gate
        lda #0                      ; the gate off: the release
        sta sc_st,x
        lda v_sr,x
        and #$0F
        tay
        bpl sc_down
@gate:  lda sc_st,x
        bne :+
        inc sc_st,x                 ; the gate on: the attack
        lda #1
:       cmp #1
        bne @dec
        lda v_ad,x
        lsr a
        lsr a
        lsr a
        lsr a
        tay
        lda sc_ll,x
        clc
        adc sc_atl,y
        sta sc_ll,x
        lda sc_lh,x
        adc sc_ath,y
        sta sc_lh,x
        bcc @r
        lda #$FF                    ; the top: the decay
        sta sc_ll,x
        sta sc_lh,x
        inc sc_st,x
@r:     rts
@dec:   lda v_sr,x                  ; the sustain level (x 17)
        and #$F0
        sta sc_t
        lsr a
        lsr a
        lsr a
        lsr a
        ora sc_t
        sta sc_t
        cmp sc_lh,x
        bcs @r                      ; (there, or below it: held)
        lda v_ad,x
        and #$0F
        tay
        jsr sc_down
        lda sc_lh,x
        cmp sc_t
        bcs @r
        lda sc_t
        sta sc_lh,x
        lda #0
        sta sc_ll,x
        rts
sc_down:                            ; down by the rate Y, slower as the
        lda sc_atl,y                ;  level falls (the SID's: the period
        sta sc_dl                   ;  doubled below $5D, $36, $1A, $0E
        lda sc_ath,y                ;  and $06; 30 times there, here 32)
        sta sc_dh
        ldy #0
        lda sc_lh,x
:       cmp sc_exp,y
        bcs :+
        lsr sc_dh
        ror sc_dl
        iny
        bne :-
:       lda sc_ll,x
        sec
        sbc sc_dl
        sta sc_ll,x
        lda sc_lh,x
        sbc sc_dh
        sta sc_lh,x
        bcs :+
        lda #0
        sta sc_ll,x
        sta sc_lh,x
:       rts

.ifdef SCOPE_TIME                   ; (a test build: CIA 2's timer A counts
SID_ENV3  = $D41C
ST_LOG    = $9E00                   ; (the library's last two pages)
CIA2_TALO = $DD04                   ;  sc_draw's cycles; st_max the most,
CIA2_TAHI = $DD05                   ;  st_last the last)
CIA2_CRA  = $DD0E
st_start:
        lda #0
        sta CIA2_CRA
        lda #$FF
        sta CIA2_TALO
        sta CIA2_TAHI
        lda #$11                    ; loaded, started (one each cycle)
        sta CIA2_CRA
        rts
st_stop:
        lda #0
        sta CIA2_CRA
        lda #$FF
        sec
        sbc CIA2_TALO
        sta st_last
        lda #$FF
        sbc CIA2_TAHI
        sta st_last+1
        cmp st_max+1
        bcc @r
        bne :+
        lda st_last
        cmp st_max
        bcc @r
:       lda st_last
        sta st_max
        lda st_last+1
        sta st_max+1
@r:     rts
.endif

        .include "scopedraw.inc"    ; scope_trace (Sonido64's)

        .pushseg
        .segment "RODATA"
sc_x:   .byte 24 + 3*8, 24 + 8*8, 24 + 13*8     ; the sprites' x: columns
sc_lc:  .byte 2, 7, 12, 2, 7, 12                ;  3, 8, 13; the numbers'
sc_hb:  .byte 0, 64, 128, 33, 97, 161           ; each voice's place in sc_spr
; the rates a frame (8.8, of 255): the attack's 2 ms to 8 s; the decay
; and release from the same, slowed as the SID's below these levels
sc_atl: .lobytes 65535, 65535, 65535, 54400, 34357, 23314, 19200, 16320
        .lobytes 13056, 5222, 2611, 1632, 1305, 435, 261, 163
sc_ath: .hibytes 65535, 65535, 65535, 54400, 34357, 23314, 19200, 16320
        .hibytes 13056, 5222, 2611, 1632, 1305, 435, 261, 163
sc_exp: .byte $5D, $36, $1A, $0E, $06, 0

        .segment "SCOPES"           ; (klang.cfg: $3740-$37FF, the VIC's
sc_spr: .res 192                    ;  first 16 KB) the three sprites
        .assert (sc_spr & 63) = 0, error, "the scopes' sprites: 64-aligned"

        .segment "BSS"
sc_ll:   .res INSTR_NV              ; each voice's envelope (8.8)
sc_lh:   .res INSTR_NV
sc_st:   .res INSTR_NV              ;  0 released, 1 the attack, 2 decay
sc_flat: .res INSTR_NV              ; 1: drawn flat
sc_fr:   .res 1
sc_n:    .res 1
sc_v:    .res 1                     ; the voice drawn last
sc_vx:   .res 1
sc_half: .res 1                     ; 1: sampled, to be drawn
sc_i:    .res 1
sc_e:    .res 1
sc_w:    .res 1
sc_pw:   .res 1
sc_t:    .res 1
sc_s:    .res 1
sc_a:    .res 1
sc_yl:   .res 1
sc_yh:   .res 1
sc_dl:   .res 1
sc_dh:   .res 1
sc_rnd:  .res 1
sc_ph:   .res 2
sc_ytab: .res 32
sbuf:    .res 24                    ; (scopedraw.inc's)
sc_prev: .res 1
sc_to:   .res 1
sc_y:    .res 1
sc_buf:  .res 63
.ifdef SCOPE_TIME
st_max:  .res 2
st_last: .res 2
st_env:  .res 1
st_miss: .res 1
st_i:    .res 1
.endif
        .popseg
