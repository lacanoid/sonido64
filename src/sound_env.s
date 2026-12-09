; Storage the JOUST64 driver uses (see sound_env.inc). Cleared at start-up.

        .export ntsc
        .export sv_start, sv_id, sv_wave, sv_flo, sv_fhi, sv_slo, sv_shi
        .export sv_dur, sv_ad, sv_sr, sv_pw, sv_loop, sv_lcnt, sv_next, sv_idle
        .export tmp_sid, tmp_sv, sp_lo, sp_hi, sp_h2, sl_left, sl_x
        .export sl_tab, sv_tab

        .segment "BSS"

ntsc:     .res 1        ; 1 on an NTSC (60 Hz) machine

sv_start: .res 3        ; per voice
sv_id:    .res 3
sv_wave:  .res 3
sv_flo:   .res 3
sv_fhi:   .res 3
sv_slo:   .res 3
sv_shi:   .res 3
sv_dur:   .res 3
sv_ad:    .res 3
sv_sr:    .res 3
sv_pw:    .res 3
sv_loop:  .res 3
sv_lcnt:  .res 3
sv_next:  .res 3
sv_idle:  .res 3

tmp_sid:  .res 1        ; scratch
tmp_sv:   .res 1
sp_lo:    .res 1
sp_hi:    .res 1
sp_h2:    .res 1
sl_left:  .res 1        ; Sonido64: effects still to start together
sl_x:     .res 1        ; the voice that chains
sl_tab:   .res 1        ; Sonido64: the table: 0 effects, 1 ideas
sv_tab:   .res 3        ; the table each voice's effect came from
