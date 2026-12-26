; ===========================================================================
; harmonic.inc - HARMONIC's drawbars (docs/HARMONIC.md; included by orgel.s)
;
; An instrument: 16 levels, 0-8, two a byte, and its SHAPE's 16. A note takes a voice for each
; bar that is out, the loudest first (hl_b), while there are voices: the
; first is the note's own (instr.inc), the others its layers (note_more).
; Out of voices: a new note's bar takes the voice of a held note's bar that
; matters less to its note (v_rank), so chords share them evenly.
; ===========================================================================
HB_N   = 16                     ; the bars,
HB_FL  = 9                      ;  the flutes first,
HB_DEC = 14                     ;  from this one they die away
        .pushseg
; the instruments, packed (tools/harmonic_regs.py): HR_N; their bars and SHAPEs,
; kept under BASIC's ROM; their names, unpacked at the start
        .include "harmonic_regs.inc"
        .popseg
H_TOP  = 8                      ; the bars' first row, their first column,
H_COL  = 2                      ;  the voices'
H_COL2 = 22

        .segment "BSS3"
hl_l:   .res 2*HB_N             ; each manual's levels by bar,
hl_b:   .res 2*HB_N             ;  its bars out, the loudest first,
hl_n:   .res 2                  ;  how many
v_rank: .res INSTR_NV           ; a voice's place in its note's
h_i:    .res 1
h_c:    .res 1
h_m:    .res 1
h_v:    .res 1
h_bs:   .res 1
h_old:  .res 1
h_u2:   .res 1
h_u3:   .res 1
h_u:    .res 1                  ; (the main loop's own: the rest the tick's too)
h_w:    .res 1
h_sel:  .res 1                  ; the bar chosen
h_pg:   .res 1                  ; 0: BARS, 1: SHAPE, 2: the list
h_half: .res 1                  ; (h_nib)
h_cnt:  .res 1
h_c2:   .res 1
h_tmp:  .res HB_N               ; an instrument unpacked
h_sh:   .res 2*HB_N             ; each manual's SHAPE,
h_ram:  .res 2*HB_N*16          ;  the bars' sounds made with it (instr.inc's)
h_a:    .res 1
h_t:    .res 1
h_env:  .res INSTR_CHIPS        ; a SID's filter: how far above CUTOFF still,
h_fm:   .res INSTR_CHIPS        ;  its manual x 16
h_lfo:  .res 2                  ; WOBBLE's place, each manual's,
h_wb:   .res 2                  ;  what it adds
h_bar:  .res 1                  ; the bar worked on
h_drag: .res 1                  ; 1: a bar follows the mouse

        .segment "BSS4"
h_names: .res H_NAMES_N
nm_ix:  .res 32                 ; (libnames.inc: not cleared at the start)
        .segment "REGS"
h_regs: .res HR_N*HB_N          ; the instruments: 8 bytes their bars, 8 their
        .assert <h_regs = 0, lderror, "h_regs: a page boundary" ; SHAPEs

        .segment "HICODE"
; h_get: A the level of bar Y in instrument X (h_pg: 1 its SHAPE's)
h_get:  jsr h_at
h_gr:   lda h_regs,x            ; (h_at: its page)
        bcs :+
        lsr a
        lsr a
        lsr a
        lsr a
:       and #15
        rts
h_at:   txa                     ; X its byte in the page put in h_gr, carry
        lsr a                   ;  its half (1: the low); Y kept
        lsr a
        lsr a
        lsr a
        ora #>h_regs
        sta h_gr+2
        txa
        asl a
        asl a
        asl a
        asl a
        sta h_u
        lda h_pg
        asl a
        asl a
        asl a
        ora h_u
        sta h_u
        tya
        lsr a
        ora h_u
        tax
        rts

; h_fix: both manuals' bars from their instruments (the tick held)
h_fix:  lda h_pg
        pha
        lda #1
        sta h_pg
        jsr @lists              ; (SHAPE's; its lists are not used)
        dec h_pg
        jsr @lists
        pla
        sta h_pg
        jmp h_make
@lists: lda #1
        sta h_m
@m:     ldy #HB_N-1
@g:     sty h_i
        ldx h_m
        lda m_snd,x
        tax
        jsr h_get
        cmp #9
        bcc :+
        lda #8
:       pha
        lda h_m
        beq :+
        lda #HB_N
:       ora h_i
        tax
        pla
        ldy h_pg
        bne :+
        sta hl_l,x
        beq :++
:       sta h_sh,x
:       ldy h_i
        dey
        bpl @g
        lda h_m                 ; sorted: level 8 to 1, each in h_ord's order
        beq :+
        lda #HB_N
:       sta h_bs
        ldx #0                  ; (X so many)
        lda #8
        sta h_old
@l:     ldy #0
@b:     sty h_i
        lda h_ord,y
        sta h_v
        ora h_bs
        tay
        lda hl_l,y
        cmp h_old
        bne :+
        txa
        inx
        ora h_bs
        tay
        lda h_v
        sta hl_b,y
:       ldy h_i
        iny
        cpy #HB_N
        bne @b
        dec h_old
        bne @l
        txa
        ldx h_m
        sta hl_n,x
        dec h_m
        bmi :+
        jmp @m
:       rts

; h_make: the bars' sounds for both manuals: h_ins with the levels and SHAPE
h_make: lda #<h_ram
        sta wp
        lda #>h_ram
        sta wp+1
        lda #0
        sta h_bs                ; (the manual x 16)
@m:
        ldx #0
@b:     stx h_i
        ldy #14                 ; what its bar has, the rest 0; the last $81
        lda #0
:       sta (wp),y
        dey
        bpl :-
        ldy #15
        lda #$81
        sta (wp),y
        lda h_i
        asl a
        asl a
        asl a
        tax
@ix:    txa
        and #7
        tay
        lda h_ix,y
        tay
        lda h_ins,x
        sta (wp),y
        inx
        txa
        and #7
        bne @ix
        ldy h_bs
        ldx h_sh+SH_ATT,y       ; the attack: the slower of the two, and
        lda h_att,x             ;  BLOOM: later the higher
        sta h_a
        ldy #I_AD
        lda (wp),y
        lsr a
        lsr a
        lsr a
        lsr a
        cmp h_a
        bcs :+
        lda h_a
:       sta h_a
        lda #SH_BLO
        jsr @mul
        lsr a
        lsr a
        lsr a
        clc
        adc h_a
        cmp #14
        bcc :+
        lda #13
:       sta h_a
        lda h_bs                ; the sustain: the level's,
        ora h_i
        tay
        lda hl_l,y
        sta h_v
        tax
        lda h_sus,x
        lsr a
        lsr a
        lsr a
        lsr a
        sta h_c
        ldy h_bs                ;  less with PERCUSS (8: none),
        lda h_sh+SH_PER,y
        ldx h_i
        cpx #HB_DEC
        bcc :+
        lda #8
:       sta h_old
        eor #$FF
        sec
        adc #8                  ; (8 - it) x the level / 8
        tax
        lda #0
        beq :++
:       clc
        adc h_c
:       dex
        bpl :--
        lsr a
        lsr a
        lsr a
        sta h_c
        lda #SH_FAD             ;  and with FADE, the higher the less
        jsr @mul
        sta h_t
        lsr a
        lsr a
        eor #$FF
        sec
        adc h_c
        bcs :+
        lda #0
:       sta h_c
        ldy h_bs                ; the decay: DECAY's; none and it is needed:
        ldx h_sh+SH_DEC,y       ;  8
        lda h_dcy,x
        bne :+
        lda h_old
        ora h_t
        beq @d
        lda #8
:       sta h_u2
        lda h_old               ; PERCUSS: a soft bar is over sooner
        cmp #5
        bcc :+
        lda #9
        sbc h_v
        lsr a
        eor #$FF
        sec
        adc h_u2
        sta h_u2
:       lda h_t                 ; FADE: a high one too
        lsr a
        lsr a
        lsr a
        lsr a
        eor #$FF
        sec
        adc h_u2
        beq :+
        bpl @d
:       lda #1
@d:     sta h_u2
        lda h_a
        asl a
        asl a
        asl a
        asl a
        ora h_u2
        ldy #I_AD
        sta (wp),y
        ldy h_bs                ; the release: the slower of the two
        ldx h_sh+SH_REL,y
        lda h_rel,x
        sta h_a
        ldy #I_SR
        lda (wp),y
        and #15
        cmp h_a
        bcs :+
        lda h_a
:       sta h_a
        lda h_c
        asl a
        asl a
        asl a
        asl a
        ora h_a
        sta (wp),y
        ldy #I_VIB              ; the vibrato: VIBRATO's, the bar's own (a
        lda (wp),y              ;  flue's: with ROTOR)
        sta h_a
        lda h_i
        cmp #HB_FL
        bcs :+
        lda cur+S_FLAGS
        and #FL_UNISON
        bne :+
        sta h_a
:       ldx h_bs
        lda h_sh+SH_VIB,x
        beq :+
        asl a
        asl a
        asl a
        asl a
        ora #$0D
        cmp h_a
        bcc :+
        sta h_a
:       lda h_a
        sta (wp),y
        lda h_sh+SH_DET,x       ; DETUNE: bar by bar up and down
        asl a
        sta h_a
        lda h_i
        and #3
        tay
        lda #0
        sec
:       adc h_a
        clc
        dey
        bpl :-
        sbc #0                  ; (h_a x 1 to 4)
        tax
        lda h_i
        lsr a
        txa
        bcc :+
        eor #$FF
        adc #0                  ; (carry set)
:       ldy #I_DETUNE
        clc
        adc (wp),y
        sta (wp),y
        ldx h_bs                ; the filter
        ldy h_sh+SH_FLT,x
        beq :+
        lda h_sh+SH_RES,x
        asl a
        cmp #16
        bcc @q
        lda #15
@q:     ora h_mode,y
        ldy #I_FILT
        sta (wp),y
        jsr h_cutof
        ldy #I_CUT
        sta (wp),y
:       lda wp
        clc
        adc #16
        sta wp
        bcc :+
        inc wp+1
:       ldx h_i
        inx
        cpx #HB_N
        beq :+
        jmp @b
:       lda h_bs
        bne :+
        lda #HB_N
        sta h_bs
        jmp @m
:       rts
@mul:   ora h_bs                ; A the slider: its level x bar h_i's harmonic
        tay
        ldx h_i
        lda h_har,x
        tax
        lda #0
        beq :++
:       clc
        adc h_sh,y
:       dex
        bpl :--
        rts
; h_cutof: A CUTOFF of the manual X (x 16)
h_cutof:
        ldy h_sh+SH_CUT,x
        lda h_cut,y
        rts

; h_strike: a note begun on the SIDs vsetm by manual h_bs (x 16): their
; filters at CONTOUR's top
h_strike:
        ldx nchips
        dex
@c:     txa
        tay
        lda chip_bit,y
        and vsetm
        beq @n
        lda h_bs
        sta h_fm,x
        tay
        lda h_sh+SH_CON,y
        tay
        lda h_cut,y
        cpy #0
        bne :+
        tya
:       sta h_env,x
@n:     dex
        bpl @c
; h_filt: (50 a second) each SID's cutoff: CUTOFF, what is left of CONTOUR,
; WOBBLE
h_filt: ldx #1                  ; WOBBLE: a triangle, each manual's
@w:     txa
        beq :+
        lda #HB_N
:       tay
        lda #0
        sta h_wb,x
        lda h_sh+SH_WOB,y
        beq @wn
        pha
        lda h_sh+SH_SPD,y
        tay
        lda h_spd,y
        clc
        adc h_lfo,x
        sta h_lfo,x
        bpl :+
        eor #$FF
:       sta h_a                 ; (0-127) x its depth / 4
        pla
        tay
        lda #0
        sta h_t
:       clc
        adc h_a
        bcc :+
        inc h_t
:       dey
        bne :--
        lsr h_t
        ror a
        lsr h_t
        ror a
        sta h_wb,x
@wn:    dex
        bpl @w
        ldx nchips
        dex
@c:     lda f_route,x
        beq @n
        lda h_env,x             ; what is left: less each time
        beq :++
        sta h_a
        ldy h_fm,x
        lda h_sh+SH_FAL,y
        tay
        lda h_fal,y
        tay
        lda h_a
:       lsr a
        dey
        bne :-
        eor #$FF
        clc
        adc h_a                 ; (one more: to 0)
        sta h_env,x
:       stx h_t
        lda h_fm,x
        tax
        jsr h_cutof
        ldx h_t
        clc
        adc h_env,x
        bcc :+
        lda #$FF
:       sta h_a
        ldy h_fm,x              ; WOBBLE round it
        lda h_sh+SH_WOB,y
        beq @set
        asl a
        asl a
        asl a
        asl a
        sta h_u3
        lda h_a
        sec
        sbc h_u3
        bcs :+
        lda #0
:       pha
        tya
        lsr a
        lsr a
        lsr a
        lsr a
        tay
        pla
        clc
        adc h_wb,y
        bcc :+
        lda #$FF
:       sta h_a
@set:   lda h_a
        sta f_cut,x
        jsr csid
        ldy #F_CHI
        sta (sidp),y
@n:     dex
        bpl @c
        rts

; h_note: (man_on) note vnote on manual X: its first bar's sound, a voice
; for it; none out: no note
h_note: lda hl_n,x
        bne :+
        rts
:       stx h_m
        lda #0                  ; no voice free, let go or held by the
        jsr oldest              ;  pedal: the least of the held notes' bars
        bpl @ok
        lda #3
        jsr oldest
        bpl @ok
        lda #0
        jsr h_steal
        bcs @ok                 ; (each note has one: the oldest is cut)
        jsr voice_off
@ok:    lda h_m
        beq :+
        lda #HB_N
:       tax
        stx h_bs
        lda hl_b,x
        ora h_bs
        sta vins
        lda sl_src              ; BEND: from below (SLIDE goes before it)
        cmp #$FF
        bne :+
        ldy h_sh+SH_BND,x
        beq :+
        lda vnote
        sec
        sbc h_bnd,y
        sta sl_src
:       jmp note_play

; note_more: (instr.inc) the note's other bars
note_more:
        ldx vmain
        lda #0
        sta v_rank,x
        lda chan
        and #1
        tax
        lda hl_n,x
        sta h_c
        txa
        beq :+
        lda #HB_N
:       sta h_bs
        lda #1
@l:     sta h_i
        cmp h_c
        bcs @r
        jsr h_add
        lda h_i
        adc #1                  ; (carry clear)
        bne @l
@r:     jmp h_strike

; h_add: bar number h_i of the list at h_bs for the note of voice vmain
; (vnote0, d1, chan, vsetm); carry clear
h_add:  lda #0
        jsr oldest
        bpl @take
        lda h_i
        jsr h_steal
        bcc @take
        clc
        rts
@take:  stx h_v
        lda h_i
        ora h_bs
        tay
        lda hl_b,y
        ora h_bs
        sta vins
        jsr ins_zt
        ldy #I_RS
        lda (zt),y
        sta vrs
        lda #0
        sta vdet
        sta vltr
        sta vdly
        sta vgl
        sta vleg
        lda vnote0
        sta vnote
        ldx vmain
        inx
        stx vlay
        ldx h_v
        jsr voice_take
        ldx h_v
        lda h_i
        sta v_rank,x
        clc
        rts

; h_steal: X the voice of the held bar that is least to its note, after
; place A, on the note's SIDs; carry set: none
h_steal:
        sta h_old
        ldy #$FF
        ldx vlast
@v:     lda v_state,x
        cmp #1
        bne @n
        lda v_lay,x
        beq @n
        lda v_ch,x
        bmi @n
        lda v_cbit,x
        and vsetm
        beq @n
        lda v_rank,x
        cmp h_old
        bcc @n
        beq @n
        sta h_old
        txa
        tay
@n:     dex
        bpl @v
        tya
        tax
        cpx #$FF
        rts

; h_set: bar h_bar of the chosen manual's instrument at level A, heard
; at once in the notes held
h_set:  sta h_w
        jsr h_cur
        ldy h_bar
        jsr h_get
        cmp h_w
        bne :+
        rts
:       pha
        lda h_w
        pha
        jsr hold
        jsr h_cur
        ldy h_bar
        jsr h_at
        lda #0
        sta zt
        lda h_gr+2
        sta zt+1
        txa
        tay
        pla
        bcs @lo
        asl a
        asl a
        asl a
        asl a
        eor (zt),y
        and #$F0
        jmp :+
@lo:    eor (zt),y
        and #$0F
:       eor (zt),y
        sta (zt),y
        lda #1
        sta dirty
        jsr h_fix
        pla
        ldx h_pg
        bne :+
        jsr h_live
        jmp :++
:       jsr h_shlive
:
        jsr unhold
        jmp h_col
h_cur:  jsr cur_man             ; X the chosen manual's instrument
        tax
        lda m_snd,x
        tax
        rts

; h_shlive: SHAPE's filter and vibrato in the held notes
h_shlive:
        jsr h_cur
        stx li
        ldx vlast
@v:     lda v_state,x
        cmp #1
        bne @n
        lda v_ch,x
        bmi @n
        and #1
        tay
        lda m_snd,y
        cmp li
        bne @n
        lda v_ipl,x
        sta zt
        lda v_iph,x
        sta zt+1
        jsr filt_note
        jsr vib_init
@n:     dex
        bpl @v
        rts

; h_rotor: ROTOR on or off in the flues that sound, those let go too
h_rotor:
        jsr hold
        ldx vlast
@v:     lda v_state,x
        beq @n
        lda v_ch,x
        bmi @n                  ; (a drum)
        lda v_ins,x
        and #HB_N-1
        cmp #HB_FL
        bcs @n
        lda v_ipl,x
        sta zt
        lda v_iph,x
        sta zt+1
        jsr vib_init
@n:     dex
        bpl @v
        jmp unhold

; h_live: the held notes with that bar, which had level A
h_live: sta h_old
        jsr h_cur
        stx li
        lda #$FF
        sta sl_src
        ldx vlast
@v:     stx fi
        lda v_state,x
        cmp #1
        beq :+
@nj:    jmp @n
:       lda v_ch,x
        bmi @nj
        and #1
        sta h_m
        tay
        lda m_snd,y
        cmp li
        bne @nj
        lda h_old
        beq @new
        lda v_ins,x
        and #HB_N-1
        cmp h_bar
        bne @nj
        jsr @lev
        bne :+
        jsr voice_off           ; pushed in
        jmp @n
:       lda v_ipl,x             ; its envelope again
        sta zt
        lda v_iph,x
        sta zt+1
        lda v_sr,x
        sta h_c
        ldy #I_SR
        lda (zt),y
        sta v_sr,x
        jsr snd_vol
        lda v_pend,x            ; (not begun: it will be)
        bne @n
        jsr vsid
        lda v_sr,x
        cmp h_c
        bcc @w                  ; softer: it falls to it by itself
        ldy #SID_CTRL           ; louder: struck again, from where it is
        lda sh_ctrl,x
        and #$FE
        sta (sidp),y
@w:     ldy #SID_AD
        lda v_ad,x
        sta (sidp),y
        iny
        lda v_sr,x
        sta (sidp),y
        ldy #SID_CTRL
        lda sh_ctrl,x
        sta (sidp),y
        jmp @n
@new:   lda v_lay,x             ; pulled out: a voice more for each note
        bne @n
        stx vmain
        lda v_bn,x
        sta vnote0
        lda v_key,x
        sta d1
        lda v_ch,x
        sta chan
        ldy h_m
        lda m_set,y
        sta vsetm
        tya
        beq :+
        lda #HB_N
:       sta h_bs
        ldy #0                  ; its place in the list
:       sty h_i
        tya
        ora h_bs
        tax
        lda hl_b,x
        cmp h_bar
        beq :+
        iny
        cpy #HB_N
        bne :-
        beq @n
:       lda h_old
        pha
        jsr h_add
        pla
        sta h_old
@n:     ldx fi
        dex
        bmi :+
        jmp @v
:       rts
@lev:   lda h_m                 ; its level now
        beq :+
        lda #HB_N
:       ora h_bar
        tay
        lda hl_l,y
        rts

; ---------------------------------------------------------------------------
; The page BARS

; h_draw: the manuals' instruments, the bars
h_draw: ldx #F_ROW-1
@r:     ldy #0
        jsr at
        ldy #39
:       lda #CH_BLOCK
        sta (dp),y
        lda #COL_PAPER
        sta (ep),y
        dey
        bpl :-
        inx
        cpx #BAR2_ROW+1
        bne @r
        ldx #F_ROW-1            ; UPPER, LOWER
        ldy #1
        jsr at
        lda #0
        jsr man_word
        tax
        jsr put_w
        lda two
        beq :+
        ldx #F_ROW
        ldy #1
        jsr at
        lda #1
        jsr man_word
        tax
        jsr put_w
:       jsr h_btn
        jmp h_dr2
h_btn:  ldx h_pg                ; RETURN, what it shows
        lda h_rt_lo,x
        ldy h_rt_hi,x
        sta cp
        sty cp+1
        ldx #F_ROW
        ldy #33
        jsr at
        lda cp
        ldy cp+1
        jsr puts
        ldx #F_ROW-1
        ldy #33
        jsr at
        ldy #5
        lda #COL_BTN
:       sta (ep),y
        dey
        bpl :-
        lda #<h_t_ret
        ldy #>h_t_ret
        jmp puts
h_dr2:  ldx h_pg
        beq :+
        ldx #H_TOP-1
        ldy #H_COL
        jsr at
        lda #<h_ts0
        ldy #>h_ts0
        jsr puts
        ldx #H_TOP-1
        ldy #H_COL2
        jsr at
        lda #<h_ts1
        ldy #>h_ts1
        jsr puts
        jmp @td
:       ldx #0                  ; the bars' footages
@t:     stx d_i
        lda h_t_row,x
        ldy h_t_col,x
        tax
        jsr at
        ldx d_i
        lda h_t_lo,x
        ldy h_t_hi,x
        jsr puts
        ldx d_i
        inx
        cpx #H_NT
        bne @t
@td:    jsr draw_fields
; h_list: (another instrument) the bars
h_list: lda page
        cmp #PG_SOUND
        bne @r
        lda h_bar
        pha
        lda #HB_N-1
:       sta h_bar
        jsr h_col
        dec h_bar
        lda h_bar
        bpl :-
        pla
        sta h_bar
        jmp h_col
@r:     rts

; h_col: the bar h_bar drawn, its stop's name down its length: so much of
; it out, its end lit; the chosen one's footage, name and level below
h_col:  jsr h_cur
        ldy h_bar
        jsr h_get
        sta d_m
        jsr h_nx                ; its name
        lda h_n_lo,x
        sta cp
        lda h_n_hi,x
        sta cp+1
        lda #0
        sta d_i                 ; (the letters so far)
        sta li
@c:     clc
        adc #H_TOP
        tax
        ldy h_bar
        lda h_cx,y
        tay
        jsr at
        ldx #COL_PAPER          ; past its end
        lda li
        cmp d_m
        beq @end
        bcs @p
        ldy h_bar               ; out
        ldx h_kind,y
        lda h_pg
        beq :+
        ldx #1                  ; (SHAPE: the envelope, the filter)
        cpy #HB_FL
        bcc :+
        ldx #3
:       lda h_cols,x
        tax
        bne @p
@end:   ldx #COL_BTN            ; its end
        ldy h_bar
        cpy h_sel
        bne @p
        ldx #COL_SEL
@p:     txa
        ldy #0
        sta (ep),y
        ldy d_i                 ; the letter, or none
        lda (cp),y
        beq :+
        inc d_i
        jsr scr_rev
        jmp :++
:       lda #CH_BLOCK
:       ldy #0
        sta (dp),y
        inc li
        lda li
        cmp #9
        beq :+
        jmp @c
:       lda h_pg                ; (SHAPE: its level below)
        beq :+
        ldx #H_TOP+9
        ldy h_bar
        lda h_cx,y
        tay
        jsr at
        lda d_m
        ora #'0'
        jsr putc
:       lda h_bar
        cmp h_sel
        bne @r
        ldx #BAR2_ROW           ; 2 2/3' NAZARD 6
        ldy #1
        jsr at
        ldy #36
:       lda #CH_BLOCK
        sta (dp),y
        lda #COL_PAPER
        sta (ep),y
        dey
        bpl :-
        lda h_pg
        bne :+
        ldx h_bar
        lda h_f_lo,x
        ldy h_f_hi,x
        jsr puts
        lda #' '
        jsr putc
:       jsr h_nx
        lda h_n_lo,x
        ldy h_n_hi,x
        jsr puts
        lda #' '
        jsr putc
        lda d_m
        ora #'0'
        jsr putc
        lda h_pg                ; FILTER: which
        beq :+
        lda h_bar
        cmp #SH_FLT
        bne :+
        lda #' '
        jsr putc
        ldx d_m
        lda h_m_lo,x
        ldy h_m_hi,x
        jsr puts
:       lda two
        beq @r
        ldx #BAR2_ROW
        ldy #22
        jsr at
        lda #<h_t_man
        ldy #>h_t_man
        jsr puts
@r:     rts

h_nx:   lda h_pg                ; X the bar's name's number
        beq :+
        lda #HB_N
:       ora h_bar
        tax
        rts
; h_ret: RETURN: the list, BARS, SHAPE
h_ret:  ldx h_pg
        lda h_next,x
        sta h_pg
        lda fsel                ; (BARS: its field the manual's sound)
        cmp #F_SPLIT
        bcc :+
        lda #0
:       and #4
        sta fsel
        jmp draw_screen
h_next: .byte 1, 2, 0
; on_bars: carry clear: the page shows BARS or SHAPE (X, Y kept)
on_bars:   lda page
        cmp #PG_SOUND
        beq :+
        sec
        rts
:       lda h_pg
        cmp #2
        rts
; h_bank: the bank's name by the list
h_bank: ldx #F_ROW-1
        ldy #20
        jsr at
        jsr h_cur
        lsr a
        lsr a
        lsr a
        lsr a
        tax
        lda h_bk_lo,x
        ldy h_bk_hi,x
        ldx #12
        stx d_i
        sta cp
        sty cp+1
        ldy #0
@l:     lda (cp),y
        beq :+
        iny
        .byte $2C
:       lda #' '
        jsr putc
        dec d_i
        bne @l
        rts

; h_key: a CRSR key (KEY_) on BARS: another bar, its level; HOME the other
; manual. Carry set: not on BARS
h_key:  pha
        jsr on_bars
        pla
        bcc :+
        rts
:       cmp #KEY_HOME
        beq @man
        cmp #KEY_RIGHT
        beq @rt
        cmp #KEY_LEFT
        beq @lt
        ldx #1                  ; down: out, up: in
        cmp #KEY_DOWN
        beq :+
        ldx #<-1
:       txa
        jsr h_step
        clc
        rts
@rt:    ldx h_sel
        inx
        cpx #HB_N
        bcc @go
        ldx #0
        beq @go
@lt:    ldx h_sel
        dex
        bpl @go
        ldx #HB_N-1
@go:    jsr h_pick
        clc
        rts
@man:   lda two
        beq :+
        lda fsel
        and #4
        eor #4
        tax
        jsr fld_sel
:       clc
        rts

; h_step: the chosen bar A (signed) further out; h_pick: bar X chosen
h_step: pha
        lda h_sel
        sta h_bar
        jsr h_cur
        ldy h_bar
        jsr h_get
        sta h_w
        pla
        clc
        adc h_w
        cmp #9
        bcs :+
        jmp h_set
:       rts
h_pick: cpx h_sel
        beq @r
        lda h_sel
        sta h_bar
        stx h_sel
        jsr h_col
        lda h_sel
        sta h_bar
        jmp h_col
@r:     rts

; h_hit: the bar under the pointer: carry clear, X; carry set: none
h_hit:  lda mc_row
        cmp #H_TOP
        bcc @no
        cmp #BAR2_ROW
        bcs @no
        ldx #HB_N-1
:       lda h_cx,x
        cmp mc_col
        beq @yes
        dex
        bpl :-
@no:    sec
        rts
@yes:   clc
        rts

; h_click: the button pressed on BARS: a bar taken to the pointer; carry
; set: not on one. h_pull: it follows
h_click:
        lda mc_row              ; RETURN, SHAPE
        cmp #F_ROW+1
        bcs :+
        cmp #F_ROW-1
        bcc :+
        lda mc_col
        cmp #33
        bcc :+
        jsr h_ret
        clc
        rts
:       jsr on_bars
        bcs h_pr
        jsr h_hit
        bcs h_pr
        jsr h_pick
        lda #1
        sta h_drag
h_pull: lda h_sel
        sta h_bar
        lda mc_row
        sec
        sbc #H_TOP
        bcs :+
        lda #0
:       cmp #9
        bcc :+
        lda #8
:       jsr h_set
        clc
h_pr:   rts

; h_wheel: a notch (its sign in N): the bar under the pointer; carry set: none
h_wheel:
        php
        jsr mouse_cell
        jsr h_hit
        bcs @no
        jsr h_pick
        plp
        bmi :+                  ; (up: louder)
        lda #1
        .byte $2C
:       lda #<-1
        jsr h_step
        clc
        rts
@no:    plp
        sec
        rts

        .segment "RODATA"
; a level: the sustain (3 dB a step, as a drawbar's); or how long it rings
h_sus:  .byte $00, $10, $20, $30, $40, $60, $80, $B0, $F0
        .segment "CODE"                 ; (as there)
h_spd:  .byte 1, 2, 3, 5, 8, 13, 20, 30, 44     ; SPEED: 256 a cycle, 50 a second
h_mode: .byte 0, $90, $A0, $C0, $D0, $B0, $E0, $F0, $90 ; FILTER
        .pushseg
        .segment "MIDCODE"
h_har:  .byte 0, 1, 0, 1, 2, 3, 4, 5, 7, 0, 1, 1, 2, 1, 1, 0 ; how high a bar is
        .popseg
        .segment "RODATA"
; SHAPE's sliders
SH_ATT = 0
SH_DEC = 1
SH_PER = 2
SH_REL = 3
SH_BLO = 4
SH_FAD = 5
SH_VIB = 6
SH_BND = 7
SH_DET = 8
SH_FLT = 9
SH_CUT = 10
SH_RES = 11
SH_CON = 12
SH_FAL = 13
SH_WOB = 14
SH_SPD = 15
; which bars first, of the same level
h_ord:  .byte 2, 3, 0, 11, 13, 10, 15, 4, 9, 14, 5, 1, 12, 8, 7, 6
; the bars' sounds (an instrument's 16 bytes, docs/SOUND.md)
h_ins:                          ; (h_ix: which of an instrument's bytes)
        .byte  $00,  $F3,  $10,  $08,  $2D,    0, <-12,    0     ; 16'
        .byte  $00,  $F3,  $10,  $08,  $2D,    0,    7,    0     ; 5 1/3'
        .byte  $00,  $F3,  $10,  $08,  $2D,    0,    0,    0     ; 8'
        .byte  $00,  $F3,  $10,  $08,  $2D,    0,   12,    0     ; 4'
        .byte  $00,  $F3,  $10,  $08,  $2D,    0,   19,    0     ; 2 2/3'
        .byte  $00,  $F3,  $10,  $08,  $2D,    0,   24,    0     ; 2'
        .byte  $00,  $F3,  $10,  $08,  $2D,    0,   28,    0     ; 1 3/5'
        .byte  $00,  $F3,  $10,  $08,  $2D,    0,   31,    0     ; 1 1/3'
        .byte  $00,  $F3,  $10,  $08,  $2D,    0,   36,    0     ; 1'
        .byte  $04,  $F4,  $40,  $08,    0,    0, <-12,    0     ; BASS
        .byte  $23,  $F4,  $40,  $02,  $2D,   12,    0,    0     ; REED
        .byte  $74,  $F9,  $20,  $08,  $2D,   12,    0,    4     ; STRINGS
        .byte  $84,  $F9,  $20,  $08,  $2D,   12,   12,  <-5     ; STRINGS 4'
        .byte  $44,  $F6,  $20,  $08,    0,    0,    0,  <-6     ; BRASS
        .byte  $08,  $08,  $10,  $08,    0,    0,   12,    0     ; PERCUSSION
        .byte  $09,  $09,  $40,  $04,    0,    0,    0,    0     ; PIANO
        .assert * - h_ins = HB_N*8, error, "h_ins: 16 bars"
h_ix:   .byte 0, 1, 2, 5, 7, 8, 10, 11
        .segment "MIDCODE2"             ; (as h_nam0)
h_cx:    .repeat HB_FL, i
        .byte H_COL+2*i
        .endrep
        .repeat HB_N-HB_FL, i
        .byte H_COL2+2*i
        .endrep
h_att:  .byte 0, 2, 4, 5, 7, 8, 9, 10, 11       ; ATTACK, DECAY, RELEASE: the SID's
h_dcy:  .byte 0, 4, 6, 7, 8, 9, 10, 11, 12
h_rel:  .byte 0, 4, 6, 7, 8, 9, 10, 11, 12
h_bnd:  .byte 0, 1, 2, 3, 5, 7, 12, 19, 24      ; BEND: semitones
h_cut:  .byte 4, 12, 22, 36, 54, 80, 116, 164, 240 ; CUTOFF; CONTOUR above it
h_fal:  .byte 1, 2, 2, 3, 3, 4, 5, 6, 7         ; FALL: so slowly
h_kind: .byte 0, 0, 1, 1, 2, 1, 2, 2, 1, 3, 3, 3, 3, 3, 3, 3
        .segment "RODATA"
h_cols: .byte COL_HAND, COL_TITLE, COL_FRAME, COL_ON    ; sub, octaves, fifths and the third, voices
; the words round the bars: row, column, text
.define H_TXT h_t0,h_t1,h_t2,h_t3,h_t4,h_tg,h_t5,h_t5,h_th,h_th,h_th,h_t6,h_t7,h_t8,h_t6,h_t2,h_t4,h_t4,h_tg,h_t4,h_tg,h_t4
h_t_lo: .lobytes H_TXT
h_t_hi: .hibytes H_TXT
H_NT = h_t_hi - h_t_lo
h_t_row: .byte 7, 7, 17,17,17,17,17,17,17,17,17,  18,18,18,19,  17,17,17,17,17,17,17
h_t_col: .byte 2, 22, 1, 4, 6, 8, 10,12,14,16,18,  3, 9, 13,15,  21,24,26,28,30,32,34
        .assert h_t_col - h_t_row = H_NT, error, "H_TXT: rows"
h_t0:   .byte "FLUES", 0
h_t1:   .byte "SOLO STOPS", 0
h_t2:   .byte "16", 0
h_t3:   .byte "5", 0
h_t4:   .byte "8", 0
h_t5:   .byte "2", 0
h_tg:   .byte "4", 0
h_th:   .byte "1", 0
h_t6:   .byte "1/3", 0
h_t7:   .byte "2/3", 0
h_t8:   .byte "3/5", 0
h_t_man: .byte "HOME OTHER MANUAL", 0
; the stops: names of 9 letters at most (h_col), footages
.define H_NAM h_n0,h_n1,h_n2,h_n3,h_n4,h_n5,h_n6,h_n7,h_n8,h_n9,h_na,h_nb,h_nc,h_nd,h_ne,h_nf,h_s0,h_s1,h_s2,h_s3,h_s4,h_s5,h_s6,h_s7,h_s8,h_s9,h_sa,h_sb,h_sc,h_sd,h_se,h_sf
h_n_lo: .lobytes H_NAM
h_n_hi: .hibytes H_NAM
h_n0:   .byte "BOURDON", 0
h_n1:   .byte "QUINT", 0
h_n2:   .byte "PRINCIPAL", 0
h_n3:   .byte "OCTAVE", 0
h_n4:   .byte "NAZARD", 0
h_n5:   .byte "DOUBLETTE", 0
h_n6:   .byte "TIERCE", 0
h_n7:   .byte "LARIGOT", 0
h_n8:   .byte "SIFFLET", 0
h_n9:   .byte "BOMBARDE", 0
h_na:   .byte "OBOE", 0
h_nb:   .byte "VIOLA", 0
h_nc:   .byte "VIOLINA", 0
h_nd:   .byte "TRUMPET", 0
h_ne:   .byte "CHIMES", 0
h_nf:   .byte "PIANO", 0
h_s0:   .byte "ATTACK", 0
h_s1:   .byte "DECAY", 0
h_s2:   .byte "PERCUSS", 0
h_s3:   .byte "RELEASE", 0
h_s4:   .byte "BLOOM", 0
h_s5:   .byte "FADE", 0
h_s6:   .byte "VIBRATO", 0
h_s7:   .byte "BEND", 0
h_s8:   .byte "DETUNE", 0
h_s9:   .byte "FILTER", 0
h_sa:   .byte "CUTOFF", 0
h_sb:   .byte "RESONANCE", 0
h_sc:   .byte "CONTOUR", 0
h_sd:   .byte "FALL", 0
h_se:   .byte "WOBBLE", 0
h_sf:   .byte "SPEED", 0
.define H_MD h_m0,h_m1,h_m2,h_m3,h_m4,h_m5,h_m6,h_m7,h_m1
h_m_lo: .lobytes H_MD
h_m_hi: .hibytes H_MD
h_m0:   .byte "OFF", 0
h_m1:   .byte "LOW", 0
h_m2:   .byte "BAND", 0
h_m3:   .byte "HIGH", 0
h_m4:   .byte "NOTCH", 0
h_m5:   .byte "LOW+BAND", 0
h_m6:   .byte "BAND+HIGH", 0
h_m7:   .byte "ALL", 0
h_rt_lo: .byte <h_rt1, <h_rt2, <h_rt0
h_rt_hi: .byte >h_rt1, >h_rt2, >h_rt0
h_t_ret: .byte "RETURN", 0
h_rt0:  .byte "BARS", 0
h_rt1:  .byte "SHAPE", 0
h_rt2:  .byte "LIST", 0
txt_hmany: .byte "NOT SAVED: MORE THAN 32 CHANGED", 0
h_ts0:  .byte "ENVELOPE, PITCH", 0
h_ts1:  .byte "FILTER", 0
.define H_FT h_f0,h_f1,h_f2,h_f3,h_f4,h_f5,h_f6,h_f7,h_f8,h_f0,h_f2,h_f2,h_f3,h_f2,h_f3,h_f2
h_f_lo: .lobytes H_FT
h_f_hi: .hibytes H_FT
h_f0:   .byte "16'", 0
h_f1:   .byte "5 1/3'", 0
h_f2:   .byte "8'", 0
h_f3:   .byte "4'", 0
h_f4:   .byte "2 2/3'", 0
h_f5:   .byte "2'", 0
h_f6:   .byte "1 3/5'", 0
h_f7:   .byte "1 1/3'", 0
h_f8:   .byte "1'", 0
        .assert HR_N*HB_N = $800, error, "h_regs"

        .segment "MIDCODE2"
; h_unp: (the very start) both to where they stay, out of the way of ONCE (no
; variables but in zero page: theirs hold the start's code still)
h_unp:  lda #<__HREGS_LOAD__
        sta ip
        lda #>__HREGS_LOAD__
        sta ip+1
        lda #<__HREGS_RUN__
        sta cp
        lda #>__HREGS_RUN__
        sta cp+1
        ldx #>(__HREGS_SIZE__+255)
        ldy #0
:       lda (ip),y
        sta (cp),y
        iny
        bne :-
        inc ip+1
        inc cp+1
        dex
        bne :-
        lda #<h_p_names         ; the names: five bits a letter
        sta ip
        lda #>h_p_names
        sta ip+1
        lda #<h_names
        sta cp
        lda #>h_names
        sta cp+1
        lda #HR_N
        sta dp
        lda #$80                ; (dp+1: a byte's bits, then a 1)
        sta dp+1
@n:     lda #HR_N               ; (where each 16th begins)
        sec
        sbc dp
        tax
        and #15
        bne :+
        jsr nm_ixy
        lda cp
        sta nm_ix,y
        lda cp+1
        sta nm_ix+16,y
:       jsr @five
@c:     sta ep                  ; (a letter; the next one 0: its end)
        jsr @five
        beq @e
        pha
        lda ep
        jsr @put
        pla
        jmp @c
@e:     lda ep
        ora #$80
        jsr @put
        dec dp
        bne @n
        rts
@put:   ldy #0
        sta (cp),y
        inc cp
        bne :+
        inc cp+1
:       rts
@five:  ldx #5
        lda #0
        sta ep+1
@b:     asl dp+1
        bne :+
        ldy #0
        lda (ip),y
        sec
        rol a
        sta dp+1
        inc ip
        bne :+
        inc ip+1
:       rol ep+1
        dex
        bne @b
        lda ep+1
        beq @r
        cmp #27
        bcs :+
        adc #'A'-1
        rts
:       tax
        lda h_5b-27,x
@r:     rts
h_5b:   .byte " 123-"
        .import __HREGS_LOAD__, __HREGS_RUN__, __HREGS_SIZE__

; h_first: to the first packed instrument; h_nxt: the next one into h_tmp
h_first:
        lda #<h_p_regs
        sta ip
        lda #>h_p_regs
        sta ip+1
        lda #0
        sta h_half
        rts
h_nxt:  ldx #0
@l:     jsr h_nib
        cmp #9
        bcc @lit
        sbc #7                  ; (so many 0s)
        sta h_cnt
:       lda #0
        jsr @put
        dec h_cnt
        bne :-
        beq @c
@lit:   jsr @put
@c:     cpx #2*HB_N
        bne @l
        rts
@put:   pha
        txa
        lsr a
        tay
        pla
        bcs :+
        asl a
        asl a
        asl a
        asl a
        sta h_tmp,y
        inx
        rts
:       ora h_tmp,y
        sta h_tmp,y
        inx
        rts
h_nib:  ldy #0
        lda h_half
        eor #1
        sta h_half
        beq :+
        lda (ip),y
        lsr a
        lsr a
        lsr a
        lsr a
        rts
:       lda (ip),y
        inc ip
        bne :+
        inc ip+1
:       and #15
        rts

        .segment "HICODE"
; h_reg: cp = instrument A's place in h_regs
h_reg:  pha
        lsr a
        lsr a
        lsr a
        lsr a
        ora #>h_regs
        sta cp+1
        pla
        asl a
        asl a
        asl a
        asl a
        sta cp
        rts
; h_reset: every instrument as built in
h_reset:
        jsr h_first
        lda #0
        sta li
@n:     jsr h_nxt
        lda li
        jsr h_reg
        ldy #HB_N-1
:       lda h_tmp,y
        sta (cp),y
        dey
        bpl :-
        inc li
        lda li
        cmp #HR_N
        bne @n
        rts
; h_take: the file in rbuf (its end lp): its instruments, the others as
; built in. HAR2 (eight setups): the first 32, the bars, then the SHAPEs;
; HAR3: the changed ones, a number and 16 bytes each. Carry set: neither
h_take: lda rbuf+3
        cmp #'3'
        beq @h3
        cmp #'2'
        bne @bad
        lda lp
        cmp #<(rbuf+ORG_NQ+512)
        bne @bad
        lda lp+1
        cmp #>(rbuf+ORG_NQ+512)
        bne @bad
        lda rbuf+4
        cmp #NSET1
        bne @bad
        jsr h_reset
        ldx #0
        stx cp
@o:     txa
        asl a
        and #$F0
        sta h_u
        txa
        and #7
        ora h_u
        tay
        txa
        asl a
        lda #>h_regs
        adc #0
        sta cp+1
        lda rbuf+ORG_NQ,x
        sta (cp),y
        tya
        ora #8
        tay
        lda rbuf+ORG_NQ+$100,x
        sta (cp),y
        inx
        bne @o
        clc
        rts
@bad:   sec
        rts
@h3:    lda rbuf+4
        cmp #NSET
        bne @bad
        lda lp
        cmp #<(rbuf+ORG_N)
        lda lp+1
        sbc #>(rbuf+ORG_N)
        bcc @bad
        jsr h_reset
        lda #<(rbuf+ORG_N)
        sta ip
        lda #>(rbuf+ORG_N)
        sta ip+1
@r:     lda ip
        cmp lp
        lda ip+1
        sbc lp+1
        bcs @ok
        ldy #0
        lda (ip),y
        and #HR_N-1
        jsr h_reg
        inc ip
        bne :+
        inc ip+1
:       ldy #HB_N-1
:       lda (ip),y
        sta (cp),y
        dey
        bpl :-
        lda ip
        clc
        adc #HB_N
        sta ip
        bcc @r
        inc ip+1
        bne @r
@ok:    clc
        rts
; h_pack: the file to write in rbuf, its end lim: orgf's part, the changed
; instruments. Carry set: more than H_OWN
h_pack: ldx #0
:       lda orgf,x
        sta rbuf,x
        lda orgf+$100,x
        sta rbuf+$100,x
        lda orgf+$200,x
        sta rbuf+$200,x
        lda orgf+$300,x
        sta rbuf+$300,x
        inx
        bne :-
        lda #<(rbuf+ORG_N)
        sta lim
        lda #>(rbuf+ORG_N)
        sta lim+1
        lda #H_OWN
        sta h_c2
        jsr h_first
        lda #0
        sta li
@n:     jsr h_nxt
        lda li
        jsr h_reg
        ldy #HB_N-1
:       lda h_tmp,y
        cmp (cp),y
        bne @own
        dey
        bpl :-
@c:     inc li
        lda li
        cmp #HR_N
        bne @n
        clc
        rts
@own:   dec h_c2
        bmi @many
        lda lim
        sta lp
        lda lim+1
        sta lp+1
        lda li
        ldy #0
        sta (lp),y
        inc lp
        bne :+
        inc lp+1
:       ldy #HB_N-1
:       lda (cp),y
        sta (lp),y
        dey
        bpl :-
        lda lp
        clc
        adc #HB_N
        sta lim
        lda lp+1
        adc #0
        sta lim+1
        bne @c
@many:  sec
        rts
        .segment "ONCE"
; h_clr: the variables under BASIC's ROM 0
        .pushseg
        .segment "INIT"         ; (run before the piano's characters come)
h_clr:  lda #<__BSS3_RUN__
        sta cp
        lda #>__BSS3_RUN__
        sta cp+1
        ldx #>__BSS3_SIZE__     ; (no further: h_unp's after it)
        ldy #0
        tya
:       sta (cp),y
        iny
        bne :-
        inc cp+1
        dex
        bne :-
:       sta (cp),y
        iny
        cpy #<__BSS3_SIZE__
        bne :-
        rts
        .assert <__BSS3_SIZE__ <> 0, lderror, "h_clr"
        .popseg
        .import __BSS3_RUN__, __BSS3_SIZE__
; h_init: the instruments, their names
h_init: jsr h_reset
        lda #HR_N
        sta lib_n
        lda #<h_ram
        sta p_ins
        lda #>h_ram
        sta p_ins+1
        lda #$40
        sta lib_ok
        lda #2
        sta h_sel
        sta h_pg
        rts
