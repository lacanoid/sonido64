; ===========================================================================
; sound.s - SID sound effects modelled on the arcade Joust sound board
;
; The arcade sounds come from a 6808 program (joust.snd) that drives an
; 8-bit DAC. tools/sound/ runs that program in an emulator for every sound
; command and measures each 20 ms: loudness, pitch and how noisy it is.
; The table below copies those measurements onto SID settings: waveform,
; start pitch, pitch slide per frame, length, envelope, pulse width, and a
; loop period (re-sweep, optionally re-gated) for warbling or pumping
; sounds. An effect can chain to the next one (player death, spawn hum).
; Arcade lengths are 60 Hz frames, converted here to 50 Hz.
; All noise effects are pitched one octave below the arcade match (by request).
;
;   effect      arcade   heard as
;   FLAP        cmd 33   noise swelling for 0.13 s
;   SKID        cmd 38   buzzy ~770 Hz squeal, cut when the skid ends (cmd 39)
;   BUMP        cmd 6    short low noise thump
;   KILL        cmd 22   0.7 s noise crash falling in pitch (pterodactyl;
;                        the end of DIE)
;   POP         -        0.1 s low noise thump falling (enemy unseated, v81:
;                        the crash was too long)
;   EGG         cmd 3    chirp rising 280 -> 710 Hz (egg collected)
;   DIE         cmd 22 x5  crash restarted 4 times (player unseated)
;   SPAWN       cmd 18 + 20  rising chirps 150 -> 1700 Hz every 0.14 s (the
;                            tonal part of cmd 18), then a soft low hum
;                            until moving; the arcade noise left out
;   HATCH       cmd 2    pumping noise, 1.1 s (egg cracks)
;   ESPAWN      cmd 7    low warble 130-215 Hz, 1.5 s (enemy materialises)
;   CLANG       cmd 8    1055 -> 926 Hz sweeps every 0.2 s (dead heat)
;   STEP1/2     cmd 34/35  footstep clicks, alternating
;   KNIGHT      cmd 12   short noise (hatched knight stands up)
;   TROLL       cmd 9    pulsing ~170 Hz growl, 0.37 s (the hand takes hold)
;   SCREECH     cmd 36 + 37  pterodactyl: ~360 -> 230 Hz, then 300 -> 180 Hz
;   XLIFE       cmd 11   rising sweeps 200 -> 1100 Hz, 7 a second, fading
;                        over 1.25 s (extra life)
; ===========================================================================

        .segment "CODE"

sfx_x       = $1E
sfx_y       = $1F

sound_init:
        lda #0
        ldx #$17
@l:     sta SID,x
        dex
        bpl @l
        ldx #2
@v:     sta sv_dur,x
        sta sv_start,x
        dex
        bpl @v
        lda #$0F
        sta SIGVOL
        rts

; A = effect id; keeps X and Y
sfx_play:
        stx sfx_x
        sty sfx_y
        php
        sei                         ; the IRQ chains effects with sfx_load too
        jsr sfx_load
        plp
        ldx sfx_x
        ldy sfx_y
        rts

; A = voice: let it fade out now (keeps X, Y)
sfx_stop:
        stx sfx_x
        tax
        php
        sei
        lda #1
        sta sv_dur,x
        lda #$FF
        sta sv_next,x
        plp
        ldx sfx_x
        rts

sound_update:
        jmp snd_frame

        .segment "CODE2"

; A = effect id: set up its voice (uses X, Y). The table is over 256 bytes
; (v82: 23 effects of 12), so the row is copied out through a 16-bit address
; (effect 22 was read from the wrong place in v81)
sfx_load:
        sta tmp_sid
        asl a                       ; id * 3
        adc tmp_sid
        sta fx_rd+1
        lda #0
        asl fx_rd+1                 ; * 4, 16 bits
        rol a
        asl fx_rd+1
        rol a
        sta fx_rd+2
        lda fx_rd+1
        clc
        adc #<fx_tab
        sta fx_rd+1
        lda fx_rd+2
        adc #>fx_tab
        sta fx_rd+2
        ldy #11
fx_rd:  lda fx_tab,y                ; (address set above)
        sta fx_row,y
        dey
        bpl fx_rd
        ldy #0
        ldx fx_row                  ; voice
        lda tmp_sid
        sta sv_id,x
        lda fx_row+1,y
        sta sv_wave,x
        lda fx_row+2,y
        sta sv_flo,x
        sta sv_plo,x                ; the start pitch, for the loop
        lda fx_row+3,y
        sta sv_fhi,x
        sta sv_phi,x
        lda fx_row+4,y
        sta sv_slo,x
        lda fx_row+5,y
        sta sv_shi,x
        lda fx_row+6,y
        sta sv_dur,x
        lda fx_row+7,y
        sta sv_ad,x
        lda fx_row+8,y
        sta sv_sr,x
        lda fx_row+9,y
        sta sv_pw,x
        lda fx_row+10,y
        sta sv_loop,x
        and #$7F
        sta sv_lcnt,x
        lda fx_row+11,y
        sta sv_next,x
        lda #0
        sta sv_idle,x
        lda #1
        sta sv_start,x
        rts

; once per video frame (IRQ)
snd_frame:
        ldx #2
@lp:    ldy voice_off,x
        lda sv_start,x
        beq @run
        lda #0
        sta sv_start,x
        lda sv_wave,x
        sta SID+4,y                 ; gate off first so the envelope restarts
        lda sv_ad,x
        sta SID+5,y
        lda sv_sr,x
        sta SID+6,y
        jsr sid_pitch
        lda #0
        sta SID+2,y
        lda sv_pw,x
        sta SID+3,y
        lda sv_wave,x
        ora #1
        sta SID+4,y
        jmp @nxt
@run:   lda sv_dur,x
        bne @busy
; once the release has died away, zero the voice's ADSR. The envelope's
; rate counter then runs at the fastest rate, and the next gate-on starts
; at once (otherwise the SID ADSR delay can hold it back up to 33 ms).
        lda sv_idle,x
        beq @nx1
        dec sv_idle,x
        bne @nx1
        lda #0
        sta SID+5,y
        sta SID+6,y
@nx1:   jmp @nxt
@busy:
        dec sv_dur,x
        bne @slide
        lda sv_wave,x
        sta SID+4,y                 ; gate off -> release
        lda #12
        sta sv_idle,x
        lda sv_next,x               ; chained effect
        cmp #$FF
        beq @nx1
        stx tmp_sv
        jsr sfx_load
        ldx tmp_sv
        jmp @nxt
@slide: lda sv_flo,x
        clc
        adc sv_slo,x
        sta sv_flo,x
        lda sv_fhi,x
        adc sv_shi,x
        sta sv_fhi,x
        jsr sid_pitch
        lda sv_loop,x               ; loop: back to the start pitch
        beq @nxt
        dec sv_lcnt,x
        bne @nxt
        and #$7F
        sta sv_lcnt,x
        lda sv_plo,x                ; back to the start pitch
        sta sv_flo,x
        lda sv_phi,x
        sta sv_fhi,x
        jsr sid_pitch
        lda sv_loop,x
        bpl @nxt
        lda sv_wave,x               ; re-gate: the envelope starts again
        sta SID+4,y
        ora #1
        sta SID+4,y
@nxt:   dex
        bmi @end
        jmp @lp
@end:   rts

; voice X's pitch (sv_flo/sv_fhi, PAL values) into its SID registers at
; offset Y. An NTSC SID runs 3.8 % faster (1.023 against 0.985 MHz), so
; there the value is scaled by 1 - 1/32 - 1/128 (0.961) to sound the same.
sid_pitch:
        lda ntsc
        bne @n
        lda sv_flo,x
        sta SID+0,y
        lda sv_fhi,x
        sta SID+1,y
        rts
@n:     lda sv_fhi,x                ; f/32
        sta sp_hi
        lda sv_flo,x
        lsr sp_hi
        ror a
        lsr sp_hi
        ror a
        lsr sp_hi
        ror a
        lsr sp_hi
        ror a
        lsr sp_hi
        ror a
        sta sp_lo
        lda sp_hi                   ; + f/128 = f/32 + (f/32)/4
        sta sp_h2
        lda sp_lo
        lsr sp_h2
        ror a
        lsr sp_h2
        ror a
        clc
        adc sp_lo
        sta sp_lo
        lda sp_h2
        adc sp_hi
        sta sp_hi
        lda sv_flo,x                ; f - that
        sec
        sbc sp_lo
        sta SID+0,y
        lda sv_fhi,x
        sbc sp_hi
        sta SID+1,y
        rts

        .segment "RODATA"

voice_off:
        .byte 0, 7, 14

        .segment "CODE2"
fx_row:     .res 12         ; the effect being set up
sv_plo:     .res 3          ; each voice's start pitch (the loop goes back)
sv_phi:     .res 3

        .segment "RODATA"

; voice, waveform, pitch lo/hi, slide lo/hi per frame, frames, AD, SR,
; pulse width hi, loop (frames, +$80 = re-gate), next effect ($FF none)
fx_tab:
        .byte 0, $80, $80, $08, $00, $00,   7, $70, $F0, $00, $00, $FF   ; 0 FLAP
        .byte 1, $40, $3D, $33, $80, $FF,  45, $00, $F1, $08, $03, $FF   ; 1 SKID
        .byte $01, $20, $00, $10, $00, $08,   3, $00, $F1, $00, $00, $FF   ; 2 BUMP (v85: the user's)
        .byte 2, $80, $80, $0C, $F0, $FF,  35, $00, $F4, $00, $00, $FF   ; 3 KILL
        .byte 2, $20, $A2, $12, $60, $02,  12, $00, $F2, $00, $00, $FF   ; 4 EGG
        .byte $02, $80, $DC, $40, $7D, $F8,  12, $10, $F5, $00, $00, $FF   ; 5 DIE (v84: the user's)
        .byte $01, $10, $32, $02, $9B, $0D,  27, $00, $C2, $08, $09, $FF   ; 6 SPAWN (v85: the user's)
        .byte 2, $80, $00, $18, $00, $00,  54, $07, $00, $00, $86, $FF   ; 7 HATCH
        .byte $01, $40, $40, $0E, $80, $FE,  75, $00, $84, $08, $04, $FF   ; 8 ESPAWN (v85: the user's)
        .byte 2, $80, $80, $0C, $F0, $FF,  12, $00, $F0, $00, $00, $0A   ; 9  (DIE 2)
        .byte 2, $80, $80, $0C, $F0, $FF,   6, $00, $F0, $00, $00, $0B   ; 10 (DIE 3)
        .byte 2, $80, $80, $0C, $F0, $FF,   6, $00, $F0, $00, $00, $03   ; 11 (DIE 4)
        .byte $01, $10, $50, $07, $00, $00,  80, $00, $94, $00, $D0, $FF   ; 12 HUM (v84: the user's)
        .byte 2, $40, $36, $46, $25, $FF,  25, $09, $00, $06, $0A, $FF   ; 13 CLANG
        .byte 0, $80, $80, $08, $00, $00,   1, $00, $A2, $00, $00, $FF   ; 14 STEP1
        .byte 0, $80, $80, $07, $00, $00,   1, $00, $A1, $00, $00, $FF   ; 15 STEP2
        .byte 1, $80, $80, $08, $00, $00,  12, $00, $C2, $00, $00, $FF   ; 16 KNIGHT
        .byte 1, $40, $FB, $0A, $00, $00,  18, $00, $F2, $04, $84, $FF   ; 17 TROLL
        .byte 2, $40, $F5, $17, $AD, $FF,  25, $00, $F4, $08, $00, $14   ; 18 SCREECH
        .byte 2, $40, $4F, $0D, $78, $07,  62, $0A, $00, $08, $08, $FF   ; 19 XLIFE
        .byte 2, $40, $C6, $13, $98, $FF,  20, $00, $F4, $08, $00, $FF   ; 20 SCREECH2
        .byte 0, $80, $60, $06, $00, $00,   7, $70, $F0, $00, $00, $FF   ; 21 FLAP2 (player 2: a fourth lower, x3/4)
        .byte 2, $80, $00, $18, $00, $FD,   4, $00, $F2, $00, $00, $FF   ; 22 POP (enemy unseated, v82: the user's pick)
