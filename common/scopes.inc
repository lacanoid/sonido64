; ===========================================================================
; scopes.inc - small oscilloscopes in sprites, one a voice of the engine
; (common/instr.inc): KLANG's (0.20, docs/KLANG.md: The scopes), shared
; with MIDIPLAY (0.30). Sonido64's trace (common/scopedraw.inc) from the
; engine's state, as KLANG's scopes have it: the waveform (sh_ctrl, two
; periods whatever the pitch), the pulse width, noise from a shift
; register, an envelope of their own from AD/SR and the gate (the SID's
; rates). The sound is not touched: the main loop's, reading the engine.
;
; sc_tick once a frame (the main loop): the envelopes, then a voice's
; trace sampled, drawn the frame after (half the time in each). The
; includer gives sc_spr (3 sprites, 64-aligned, voices 1-3; two SIDs:
; each two half-high traces, voice n above, n + 3 below), the macro
; sc_own_tables (its tables, put before ours: at least sc_hb, each voice's
; place in sc_spr), `frame` (the IRQ's frames); and may set SC_SEGS = 1
; with .defines SC_RODATA, SC_BSS, SCOPE_RODATA (the segments of the
; tables, the variables, scopedraw's tables; else RODATA, BSS) and
; SCOPE_TIME (a test build: the time measured). Its scope_on clears
; sc_flat (and, if its variables are not cleared at the start, sc_ll,
; sc_lh, sc_st), puts sc_rnd not 0 and shows the sprites.
; ===========================================================================
.ifndef SC_SEGS                 ; (SC_SEGS = 1: the includer's .defines
.define SC_RODATA "RODATA"      ;  SC_RODATA, SC_BSS, SCOPE_RODATA)
.define SC_BSS "BSS"
.endif
SCOPE_DATA = sc_buf             ; (scopedraw.inc: the trace drawn here,
                                ;  then copied to the voice's sprite)
SC_STEP  = 512*256/23           ; the phase from sample to sample (8.8)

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
        .segment SC_RODATA
        sc_own_tables
; the rates a frame (8.8, of 255): the attack's 2 ms to 8 s; the decay
; and release from the same, slowed as the SID's below these levels
sc_atl: .lobytes 65535, 65535, 65535, 54400, 34357, 23314, 19200, 16320
        .lobytes 13056, 5222, 2611, 1632, 1305, 435, 261, 163
sc_ath: .hibytes 65535, 65535, 65535, 54400, 34357, 23314, 19200, 16320
        .hibytes 13056, 5222, 2611, 1632, 1305, 435, 261, 163
sc_exp: .byte $5D, $36, $1A, $0E, $06, 0


        .segment SC_BSS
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
