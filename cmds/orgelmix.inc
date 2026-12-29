; ===========================================================================
; orgelmix.inc - ORGEL's and HARMONIX's mixer (docs/ORGEL.md, The mixer)
;
; Row MIX_ROW of every page but SOUND: SYNTH (the keys), ARP (the arpeggiator,
; the sequencer), DRUMS, seven levels each, about 3 dB apart. The SID has a
; volume a chip, none a voice: a chip's follows the loudest that plays on it.
; What is softer: its sustain less; a sound that dies away, a drum: its
; attack ended early (the gate off after 1 or 2 ticks: a lower peak, then
; the release, at the decay's speed).
; ===========================================================================

S_MIX    = 16                   ; a setup's (0 in older files): SYNTH, ARP,
                                ;  DRUMS: 0 full ... 6 silent; + 8 muted
MIX_ROW  = TAB_ROW-1
MIX_N    = 7                    ; a slider's cells, its levels
CH_GROOVE = $01                 ; (the font, orgel.s)
CH_KNOB  = $03
MX_ARP   = 1                    ; mx_act: ARP's part plays,
MX_DR    = 2                    ;  the drums do

        .segment "HICODE"
; mix_lv: A = X's (0 SYNTH, 1 ARP, 2 DRUMS) level, 0-16 (X kept)
mix_lv: ldy cur+S_MIX,x
        lda #0
        cpy #8
        bcs :+
        lda mix_f,y
:       rts
mix_f:  .byte 16, 11, 7, 5, 3, 2, 0, 0

; mix_mul: A = Y (0-15) times sv_c
mix_mul:
        lda #0
        cpy #0
        beq @r
        clc
:       adc sv_c
        dey
        bne :-
@r:     rts

; vols: the loudness (0-240) of each manual's keys and of its arpeggio
; (c_vol), of the drums (d_vol); the SIDs' volumes: each the loudest of
; what plays on it (snd_vol: the softer ones); the drums' peaks
vols:   ldx #3
@l:     stx sv_i
        txa
        lsr a
        tax
        jsr mix_lv
        sta sv_c
        lda sv_i
        and #1
        tax
        ldy m_vol,x
        jsr mix_mul
        ldx sv_i
        sta c_vol,x
        dex
        bpl @l
        ldx #2
        jsr mix_lv
        sta sv_c
        ldy #15
        jsr mix_mul
        sta d_vol
        ldx nsid
        dex
@c:     lda #0
        sta sv_v
        ldy #1
@m:     lda chip_bit,x
        and m_set,y
        beq @n
        tya                     ; (the lower: only when it is there)
        ora two
        beq @n
        lda c_vol,y
        jsr @max
        lda mx_act
        lsr a                   ; (MX_ARP)
        bcc @n
        lda c_vol+2,y
        jsr @max
@n:     dey
        bpl @m
        lda mx_act
        and #MX_DR
        beq @nd
        stx sv_i
        ldy d_nv
@d:     ldx dv_x,y
        lda v_chip_t,x
        ldx sv_i
        cmp sv_i
        bne :+
        lda d_vol
        jsr @max
:       dey
        bpl @d
@nd:    lda sv_v
        clc
        adc #15
        lsr a
        lsr a
        lsr a
        lsr a
        sta f_vol,x
        txa
        tay
        jsr filt_write
        dex
        bpl @c
        lda mx_act
        and #MX_DR
        beq @r
        ldy d_nv
@p:     sty sv_i
        ldx dv_x,y
        lda d_vol
        sta sv_v
        jsr chip_v
        jsr peak_q
        tya
        ldy sv_i
        sta dv_pk,y
        dey
        bpl @p
@r:     rts
@max:   cmp sv_v
        bcc :+
        sta sv_v
:       rts

; chip_v: sv_c = the volume of voice X's SID, x 16 (Z set: 0)
chip_v: ldy v_chip_t,x
        lda f_vol,y
        asl a
        asl a
        asl a
        asl a
        sta sv_c
        rts

; peak_q: the peak for sv_v / sv_c: Y = 0 full, 1-7 the entry of pk_a, pk_n;
; $FF silent (X kept)
peak_q: ldy #$FF
        lda sv_v
        beq @r
        iny
        cmp sv_c
        bcs @r
        ldy #8                  ; sv_h = sv_v x 256 / sv_c
@b:     asl a
        bcs @s
        cmp sv_c
        bcc @z
@s:     sbc sv_c
        sec
@z:     rol sv_h
        dey
        bne @b
        lda sv_h
@t:     cmp pk_th,y
        bcs @r
        iny
        cpy #7
        bne @t
@r:     rts
; what a tick of attack reaches: 60%, 41, 31, 20, 13, 9 and 6
pk_th:  .byte 197, 127, 91, 64, 41, 27, 18
pk_a:   .byte $00, $10, $30, $20, $30, $40, $50, $70
pk_n:   .byte 0, 1, 2, 1, 1, 1, 1, 1

; snd_vol: (instr.inc, a voice's sound set) voice X's sustain, or its peak,
; less when it is softer than its SID
snd_vol:
        lda #0
        sta v_pkn,x
        lda v_ch,x
        and #CH_ARP|CH_SEQ
        beq :+
        lda #2
:       sta sv_i
        lda v_ch,x
        and #1
        ora sv_i
        tay
        lda c_vol,y
        sta sv_v
        jsr chip_v
        beq @r                  ; (its SID is silent)
        lda sv_v
        bne :+
        lda #$FF
        sta v_pkn,x
@r:     rts
:       cmp sv_c
        bcs @r
        lda v_sr,x
        lsr a
        lsr a
        lsr a
        lsr a
        beq @peak
        tay                     ; sustain x sv_v / sv_c, rounded, 1 or more
        lda #0
        sta sv_h
        sta sv_i
        lda sv_c
        lsr a
@m:     clc
        adc sv_v
        bcc :+
        inc sv_h
:       dey
        bne @m
        sta sv_v
@d:     lda sv_v
        sec
        sbc sv_c
        tay
        lda sv_h
        sbc #0
        bcc @q
        sta sv_h
        sty sv_v
        inc sv_i
        bne @d
@q:     lda sv_i
        bne :+
        lda #1
:       asl a
        asl a
        asl a
        asl a
        sta sv_i
        lda v_sr,x
        and #$0F
        ora sv_i
        sta v_sr,x
        rts
@peak:  jsr peak_q
        tya
        beq @r
        lda v_ad,x              ; (a slow attack: as it is)
        cmp #$30
        bcs @r
        lda pk_n,y
        sta v_pkn,x
        lda v_ad,x
        and #$0F
        sta v_sr,x
        ora pk_a,y
        sta v_ad,x
        rts

; peak_tick: (the tick) the gates to go off early
peak_tick:
        lda #0
        sta pk_add
        lda pk_any
        beq @r
        lda #0
        sta pk_any
        ldx vlast
@v:     lda v_pk,x
        beq @n
        dec v_pk,x
        beq @off
        inc pk_any
        bne @n
@off:   lda #1
        sta v_cut,x
        lda sh_ctrl,x
        and #$FE
        sta sh_ctrl,x
        jsr vsid
        ldy #SID_CTRL
        sta (sidp),y
@n:     dex
        bpl @v
@r:     rts

; mix_poll: (once a frame) the arpeggiator, the sequencer or the drums begin
; or end: the SIDs' volumes
mix_poll:
        lda cur+S_FLAGS
        and #FL_ARP
        ora q_on
        beq :+
        lda #MX_ARP
:       ldy d_on
        beq :+
        ora #MX_DR
:       cmp mx_act
        bne :+
        rts
:       sta mx_act
        lda #0
; mix_set: the levels as they are now, in the notes held too; A not 0: those
; that get louder struck again (from where they are)
mix_set:
        sta mx_up
        jsr hold
        jsr vols
        ldx vlast
@v:     lda v_state,x
        cmp #1
        bne @nj
        lda v_pend,x            ; (not begun: at its gate)
        ora v_dly,x
        beq :+
@nj:    jmp @n
:
        lda v_ipl,x
        sta zt
        lda v_iph,x
        sta zt+1
        ldy #I_SR
        lda (zt),y
        cmp #$10                ; (one that dies away: its next note)
        bcc @n
        tay
        lda v_sr,x
        sta sv_o
        tya
        sta v_sr,x
        jsr snd_vol
        lda v_pkn,x
        beq :+
        lda v_sr,x              ; (silent)
        and #$0F
        sta v_sr,x
:       lda v_sr,x
        cmp sv_o
        beq @n
        jsr vsid
        lda v_sr,x
        cmp sv_o
        bcc @w                  ; softer: it falls to it by itself
        lda mx_up
        bne :+
        lda sv_o                ; (as it was: a level can not rise)
        sta v_sr,x
        jmp @n
:       ldy #SID_CTRL
        lda sh_ctrl,x
        and #$FE
        sta (sidp),y
@w:     ldy #SID_SR
        lda v_sr,x
        sta (sidp),y
        lsr a
        lsr a
        lsr a
        lsr a
        beq @n                  ; (silent: nothing to strike)
        lda #0
        sta v_cut,x
        lda sh_ctrl,x
        ora #1
        sta sh_ctrl,x
        ldy #SID_CTRL
        sta (sidp),y
@n:     dex
        bmi :+
        jmp @v
:       jmp unhold

; ---------------------------------------------------------------------------
; The sliders: fields F_MIX on

.ifdef HARMONIX
        .segment "HREGS"        ; (copied under BASIC's ROM, h_unp)
.endif

; ch_mix: (change) field X a step up (fdir 0) or down
ch_mix: lda cur+S_MIX-F_MIX,x
        and #7
        ldy fdir
        bne @dn
        tay
        beq mix_put
        dey
        tya
        bpl mix_put
@dn:    cmp #MIX_N-1
        bcs mix_put
        adc #1
; mix_put: field X's level A
mix_put:
        cmp cur+S_MIX-F_MIX,x
        beq mc_r
        sta cur+S_MIX-F_MIX,x
        stx sv_f
        lda #1
        sta dirty
        jsr mix_set
        ldx sv_f
        jmp draw_field
mc_r:   rts

; mix_click: field X clicked, fset the place in it: its name: muted, or as
; before; the slider: the level there, and it follows the mouse
mix_click:
        lda fset
        cmp mx_w-F_MIX,x
        bcs @sl
        adc #1                  ; (the space: nothing)
        cmp mx_w-F_MIX,x
        bcs mc_r
        lda cur+S_MIX-F_MIX,x
        eor #8
        jmp mix_put
@sl:    stx mx_drag
; mix_pull: the slider mx_drag to the pointer's column (mc_col)
mix_pull:
        ldx mx_drag
        lda mc_col
        sec
        sbc f_col,x
        bcc @lo
        sbc mx_w-F_MIX,x
        bcc @lo
        cmp #MIX_N
        bcc :+
        lda #MIX_N-1
:       eor #$FF                ; 6 - the cell
        clc
        adc #MIX_N
        jmp mix_put
@lo:    lda #MIX_N-1
        jmp mix_put

; draw_mix: (draw_field) field X: its name in d_c, its level
draw_mix:
        jsr fld_at
        tax
        jsr at
        ldx d_f
        lda mx_lo-F_MIX,x
        ldy mx_hi-F_MIX,x
        jsr puts
        ldx d_f
        ldy mx_w-F_MIX,x
        dey
        dey
        lda d_c
:       sta (ep),y
        dey
        bpl :-
        lda cur+S_MIX-F_MIX,x
        sta sv_o
        and #7
        eor #7                  ; the knob's cell, + 1
        bne :+
        lda #1
:       sta sv_i
        ldy mx_w-F_MIX,x
        lda ep                  ; (dp moved on)
        sta dp
        lda ep+1
        sec
        sbc #>(COLRAM-SCREEN)
        sta dp+1
        ldx #1
@c:     lda #CH_KNOB
        cpx sv_i
        beq :+
        lda #CH_GROOVE
:       sta (dp),y
        lda #COL_PAPER          ; (the knob)
        cpx sv_i
        beq :+
        lda #COL_BTN
        bcs :+                  ; (right of it, or muted: grey)
        lda sv_o
        cmp #8
        lda #COL_BTN
        bcs :+
        lda #COL_ON
:       sta (ep),y
        iny
        inx
        cpx #MIX_N+1
        bne @c
        rts

mx_w:   .byte 6, 4, 6           ; a name and its space
mx_lo:  .byte <mx_t1, <mx_t2, <mx_t3
mx_hi:  .byte >mx_t1, >mx_t2, >mx_t3
mx_t1:  .byte "SYNTH", 0
mx_t2:  .byte "ARP", 0
mx_t3:  .byte "DRUMS", 0

        .pushseg
        PEAK_BSS
c_vol:  .res 4                  ; loudness: the lower's keys, the upper's,
d_vol:  .res 1                  ;  their arpeggios; the drums
dv_pk:  .res 2                  ; our drums' peak (peak_q),
dv_g:   .res 2                  ;  ticks to the gate off, $FE: it is off
dv_m:   .res 2
mx_act: .res 1                  ; what plays beside the keys (MX_)
mx_up:  .res 1
mx_drag: .res 1                 ; the slider that follows the mouse (0: none)
sv_i:   .res 1
sv_h:   .res 1
sv_o:   .res 1
sv_f:   .res 1
mx_end:
        .popseg
