; ===========================================================================
; scopes.inc - small oscilloscopes in sprites, one a voice of the engine
; (common/instr.inc): KLANG's (0.20, docs/KLANG.md: The scopes), shared
; with MIDIPLAY (0.30). KLING's trace (common/scopedraw.inc) from the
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
;
; SC_FAST = 1 (MIDIPLAY 0.31; the user: "oscilloscopes in midiplay are
; slow", "if you can't draw oscilloscopes them exactly perhaps you can
; fake them a bit"): a trace only when it changed, sampled and drawn in
; one call (two with two SIDs). Each voice's shape (waveform, the
; width's top 4 bits) made at the top level when it changes and kept
; (sc_img); a new level only scales it: its lines ORed into fewer
; (sc_scale, about 2500 cycles). Two SIDs: shapes made half high, not
; every other line. Fixed phases (it holds still, as a triggered scope),
; a new one when a shape is made again: now and then while nothing
; changes (its life); noise with its bytes turned by chance, made again
; one time in four; flat a line, the shape kept. Its scope_on also puts
; $FF in sc_ke (nothing drawn yet).
; ===========================================================================
.ifndef SC_NV                   ; the voices traced: all; or (MIDIPLAY) the
SC_NV    = INSTR_NV             ;  first SC_NV, the program giving sc_vlast,
sc_vlast = vlast                ;  sc_nvo, sc_nch (their last, number, SIDs)
sc_nvo   = nvoices
sc_nch   = nchips
.endif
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
        inc st_calls                ; (the test build: sc_tick's calls;
        bne :+
        inc st_calls+1
:
.ifndef ST_NOLOG                    ; (ST_NOLOG: none of this)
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
.ifdef SCOPE_TIME
        pha                         ; (the frames counted, st_fr)
        clc
        adc st_fr
        sta st_fr
        bcc :+
        inc st_fr+1
:       pla
.endif
        cmp #9
        bcc :+
        lda #8                      ; (after a load: no more than 8)
:       sta sc_n
        lda frame
        sta sc_fr
@f:     ldx sc_vlast
:       jsr sc_env
        dex
        bpl :-
        dec sc_n
        bne @f
@pick:
.ifdef ST_NODRAW
        rts                         ; (the test build: no traces drawn)
.endif
.ifdef SC_FAST
        lda sc_nch                  ; the next voice whose trace changed
        sta sc_dn                   ;  (two SIDs, half high: the next two)
@pass:  lda sc_nvo
        sta sc_i
@nx:    ldx sc_v
        inx
        cpx sc_nvo
        bcc :+
        ldx #0
:       stx sc_v
        jsr sc_key
        bcs @d
        dec sc_i
        bne @nx
        lda sc_dn                   ; none (and none drawn yet): now and
        cmp sc_nch                  ;  then one that sounds taken again
        bne :+                      ;  at another phase (its life, as the
        lda frame                   ;  old scopes' random phase had it)
        and #7
        bne :+
        lda sc_ke,x
        beq :+
        inc sc_gen
@d:     jsr sc_draw
        dec sc_dn
        bne @pass
:       rts

; sc_key: voice X's trace as it would be drawn (sc_e, sc_w, sc_pw); carry
; set if not as drawn last (noise: always), then kept as drawn; sc_gen
; 1: its shape too (the waveform, the width: made again)
sc_key: lda sc_lh,x                 ; the envelope: one of 16 levels
        lsr a
        lsr a
        lsr a
        lsr a
        sta sc_e
        lda sh_ctrl,x               ; no waveform, the test bit or the level
        and #$F8                    ;  0: flat
        sta sc_w
        cmp #$10
        bcc @fl
        and #$08
        bne @fl
        lda sc_e
        bne @wv
@fl:    lda #0                      ; flat: a line (the shape kept)
        sta sc_e
        sta sc_gen
        cmp sc_ke,x
        beq @no
        sta sc_ke,x
        sec
        rts
@wv:    ldy #0                      ; pulse: the width's top 4 bits
        sty sc_gen
        bit sc_w
        bvc :+
        lda v_pwh,x
        asl a
        asl a
        asl a
        asl a
        tay
:       tya
        sta sc_pw
        cmp sc_kp,x
        bne @g
        lda sc_w
        ora #1                      ; (sc_flat 0: never drawn)
        cmp sc_flat,x
        bne @g
        bit sc_w                    ; noise: always, made again 1 in 4
        bpl :+
        lda sc_rnd
        and #3
        beq @g
        bne @ch
:       lda sc_e
        cmp sc_ke,x
        bne @ch
@no:    clc
        rts
@g:     inc sc_gen
@ch:    lda sc_pw
        sta sc_kp,x
        lda sc_w
        ora #1
        sta sc_flat,x
        lda sc_e
        sta sc_ke,x
        sec
        rts

; sc_draw: voice X's trace into its sprite: its shape (made at the top
; level when it changed, kept in sc_img) scaled to the level, its lines
; ORed together (two SIDs: 10 lines, else 21)
sc_draw:
.ifdef SCOPE_TIME
        jsr st_start
.endif
        stx sc_vx
        lda #63                     ; sc_n: the lines' bytes; sc_t: 0, or 3
        ldy #0                      ;  (two SIDs)
        ldx sc_nch
        cpx #2
        bcc :+
        lda #30
        ldy #3
:       sta sc_n
        sty sc_t
        tya
        clc
        adc sc_vx
        tax
        lda sc_io,x                 ; the shape's place
        clc
        adc #<sc_img
        sta sc_ia
        lda #>sc_img
        adc #0
        sta sc_ia+1
        lda sc_e                    ; (flat: no shape)
        beq :+
        lda sc_gen
        bne :++
:       jmp sc_scale
:
.ifdef ST_GENS
        ldx sc_vx                   ; (test: the shapes made, at st_cnt+3)
        inc st_cnt+3,x
.endif
; the shape: the samples (two periods, from the phase sc_ph0) at the top
; level, drawn (common/scopedraw.inc), kept
        lda #<sc_yt                 ; sample/8 -> line (sc_yt; two SIDs:
        ldx #>sc_yt                 ;  its second half)
        ldy sc_t
        beq :+
        lda #<(sc_yt+32)
        ldx #>(sc_yt+32)
:       sta @yt+1
        stx @yt+2
        lda sc_w                    ; the waveforms ANDed: each an AND, or
        and #$BF                    ;  a BIT (none; pulse: by its width)
        sta sc_a
        ldx #0
:       lda #$2C
        asl sc_a
        bcc :+
        lda #$2D
:       sta @op0,x
        inx
        inx
        inx
        cpx #12
        bne :--
        lda sc_pw
        sta @pw+1
        ldx #23
@s:     lda sc_rnd                  ; the noise
        asl a
        bcc :+
        eor #$1D
:       sta sc_rnd
        lda sc_ph8,x                ; the phase: the sawtooth
        clc
        adc sc_ph0
        sta sc_a
        asl a                       ; the triangle
        bcc :+
        eor #$FF
:       sta sc_y
        lda #$FF
        ldy sc_a
@pw:    cpy #0                      ; pulse: high from the width on
        bcs :+
        lda #0
:
@op0:   and sc_rnd
@op1:   and sc_rnd
@op2:   and sc_a
@op3:   and sc_y
        lsr a
        lsr a
        lsr a
        tay
@yt:    lda sc_yt,y
        sta sbuf,x
        dex
        bpl @s
        lda sc_ph0                  ; (the next shape at another phase)
        clc
        adc #37
        sta sc_ph0
        jsr scope_trace             ; (into sc_buf)
        lda sc_ia
        sta @k+1
        lda sc_ia+1
        sta @k+2
        ldy sc_n
        dey
:       lda sc_buf,y
@k:     sta $FFFF,y
        dey
        bpl :-
        .assert @op1 = @op0 + 3 .and @op3 = @op0 + 9, error, "the ANDs: 3 bytes apart"

; sc_scale: the shape at sc_ia scaled to the level sc_e: its line s to
; line C + (s - C) x F/256, F = 16 e + 15 (C: 10, or 4.5); noise: its
; bytes turned round a row, by chance
sc_scale:
        lda #0                      ; sc_buf cleared
        ldx #20
:       sta sc_buf,x
        sta sc_buf+21,x
        sta sc_buf+42,x
        dex
        bpl :-
        lda sc_e                    ; flat: line 10 (two SIDs: 5)
        bne @lv
        ldx #30
        lda sc_t
        beq :+
        ldx #15
:       lda #$FF
        sta sc_buf,x
        sta sc_buf+1,x
        sta sc_buf+2,x
        jmp @cp
@lv:    ldy #0                      ; the bytes' order
        bit sc_w
        bpl :+
        lda sc_rnd
        and #3
        tay
        cpy #3
        bcc :+
        ldy #0
:       ldx #0
@ad:    tya
        clc
        adc sc_ia
        sta @a0+1,x
        lda sc_ia+1
        adc #0
        sta @a0+2,x
        iny
        cpy #3
        bcc :+
        ldy #0
:       txa
        clc
        adc #9                      ; (the next LDA's)
        tax
        cpx #27
        bcc @ad
        lda sc_n                    ; the end
        sta @e+1
        lda sc_e                    ; F
        asl a
        asl a
        asl a
        asl a
        ora #$0F
        sta sc_s
        ldy #10                     ; line 0's: C + 0.5 - C x F (4.5: 9
        ldx #$0A                    ;  times F/2)
        lda sc_t
        beq :+
        lsr sc_s
        ldy #9
        ldx #$05
        lda #0
        .byte $2C
:       lda #$80
        sta sc_yl
        stx sc_yh
:       lda sc_yl
        sec
        sbc sc_s
        sta sc_yl
        bcs :+
        dec sc_yh
:       dey
        bne :--
        lda sc_t                    ; (F again: two SIDs halved it)
        beq :+
        asl sc_s
        inc sc_s
:       ldx #0
@r:     ldy sc_yh
        lda scope_row3,y
        tay
@a0:    lda $FFFF,x
        ora sc_buf,y
        sta sc_buf,y
@a1:    lda $FFFF,x
        ora sc_buf+1,y
        sta sc_buf+1,y
@a2:    lda $FFFF,x
        ora sc_buf+2,y
        sta sc_buf+2,y
        lda sc_yl
        clc
        adc sc_s
        sta sc_yl
        bcc :+
        inc sc_yh
:       inx
        inx
        inx
@e:     cpx #63
        bne @r
        .assert @a1 = @a0 + 9 .and @a2 = @a0 + 18, error, "the LDAs: 9 bytes apart"
@cp:    ldx sc_vx                   ; to the voice's sprite
        lda sc_hb,x
        tax
        ldy #0
:       lda sc_buf,y
        sta sc_spr,x
        inx
        iny
        cpy sc_n
        bne :-
.ifdef SCOPE_TIME
        ldx sc_vx                   ; (the traces drawn, each voice's)
        inc st_cnt,x
        jmp st_stop
.else
        rts
.endif
.else
        lda sc_half                  ; sampled the frame before: drawn now
        beq :+
        lda #0
        sta sc_half
        jmp sc_show
:       ldy sc_nvo                 ; the next voice that sounds, or is
@nx:    ldx sc_v                    ;  not yet drawn flat
        inx
        cpx sc_nvo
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
        lsr a                       ;  KLING's (ENV3 / 16)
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
        clc                         ;  steps, whatever the pitch (KLING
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
        ldx sc_vx                   ; (the traces drawn, each voice's)
        inc st_cnt,x
        jsr st_start
.endif
        jsr scope_trace             ; (common/scopedraw.inc, into sc_buf)
        ldx sc_vx                   ; to the voice's sprite: whole, or (two
        lda sc_hb,x                 ;  SIDs) every other line, half high
        tax
        lda sc_nch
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
st_max   = $9DE0                    ; (its variables: below ST_LOG, in
st_last  = $9DE2                    ;  the library's or the events' room)
st_env   = $9DE4
st_miss  = $9DE5
st_i     = $9DE6
st_fr    = $9DE7
st_cnt   = $9DE9
st_calls = $9DEF
.ifndef ST_LOG
ST_LOG    = $9E00                   ; (the library's last two pages)
.endif
CIA2_TALO = $DD04                   ;  sc_draw's cycles; st_max the most,
CIA2_TAHI = $DD05                   ;  st_last the last)
CIA2_CRA  = $DD0E
.ifdef SC_TSEG                      ; (SC_TSEG = 1: in the includer's .define SC_TCODE)
        .pushseg
        .segment SC_TCODE
.endif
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
.ifdef SC_TSEG
        .popseg
.endif
.endif

        .include "scopedraw.inc"    ; scope_trace (KLING's)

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
.ifdef SC_FAST
sc_ph8:                             ; (the phases sampled, from 0)
        .repeat 24, j
        .byte ((j * SC_STEP) >> 8) & $FF
        .endrepeat
sc_yt:                              ; sample/8 -> line, at the top level:
        .repeat 32, j               ;  10 - (j - 15.5) x 155/256, rounded
        .byte (2 * $0A80 + (31 - 2 * j) * 155) / 512
        .endrepeat
        .repeat 32, j               ; (two SIDs: 4.5 - (j - 15.5) x 77/256)
        .byte (2 * $0500 + (31 - 2 * j) * 77) / 512
        .endrepeat
sc_io:  .byte 0, 63, 126            ; each voice's shape in sc_img (one
        .byte 0, 30, 60, 90, 120, 150   ;  SID, two)
.endif


        .segment SC_BSS
sc_ll:   .res SC_NV              ; each voice's envelope (8.8)
sc_lh:   .res SC_NV
sc_st:   .res SC_NV              ;  0 released, 1 the attack, 2 decay
sc_flat: .res SC_NV              ; 1: drawn flat
sc_fr:   .res 1
sc_n:    .res 1
sc_v:    .res 1                     ; the voice drawn last
sc_vx:   .res 1
.ifndef SC_FAST
sc_half: .res 1                     ; 1: sampled, to be drawn
.endif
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
.ifndef SC_FAST
sc_ph:   .res 2
sc_ytab: .res 32
.endif
sbuf:    .res 24                    ; (scopedraw.inc's)
sc_prev: .res 1
sc_to:   .res 1
sc_y:    .res 1
sc_buf:  .res 63
.ifdef SC_FAST
sc_ke:   .res SC_NV              ; each voice's trace as drawn: level,
sc_kp:   .res SC_NV              ;  pulse width (sc_flat: the waveform)
sc_gen:  .res 1                     ; 1: the shape made again
sc_dn:   .res 1                     ; traces left this call
sc_ph0:  .res 1                     ; the next shape's phase
sc_ia:   .res 2                     ; the shape's address
sc_img:  .res 189                   ; the shapes: 3 x 63 bytes, or 6 x 30
.endif

        .popseg
