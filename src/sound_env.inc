; What the JOUST64 driver (sound.s) needs from the program around it
; (docs/SPEC.md, section 2). The storage is in sound_env.s.

SID     = $D400
SIGVOL  = $D418

        .import ntsc
        .import sv_start, sv_id, sv_wave, sv_flo, sv_fhi, sv_slo, sv_shi
        .import sv_dur, sv_ad, sv_sr, sv_pw, sv_loop, sv_lcnt, sv_next, sv_idle
        .import tmp_sid, tmp_sv, sp_lo, sp_hi, sp_h2, sl_left, sl_x
        .import sl_tab, sv_tab
        .import fx_tab, idea_tab

        .export sound_init, sfx_play, sfx_idea, sfx_stop, sound_update, snd_frame
