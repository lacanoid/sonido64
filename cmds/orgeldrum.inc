; ===========================================================================
; orgeldrum.inc - ORGEL's drum machine (docs/ORGEL.md, The drums)
;
; Twenty rhythms of two bars, played on voices of their own: the last one (one
; SID), or the last of the last two SIDs: exact, whatever else plays. Not
; the library's sounds: each drum is shaped here, a step of 5 ms at a time.
; A rhythm has two lanes, a letter a step (DRUMS); with one voice the first
; lane goes before the second.
; ===========================================================================

NRHY     = 20
S_RHY    = 8                    ; a setup's (0 in older files): the rhythm,
S_FILL   = 9                    ;  a fill: 0 no, 1 each 4th bar, 2 each 8th,
S_SYN    = 10                   ;  START: 0 now, 1 with the first key
D_REST   = 7                    ; ticks a voice rests before its next drum
D_SND    = 200                  ; (a sound's last segment: a second)
DL_ROW   = 15                   ; the page: the lanes (the beats above them)
DL_COL   = 4
DB_ROW   = 8                    ;  the rhythms' buttons, five rows of four
DU_ROW   = 18                   ;  the drums it has

        .segment "HICODE"
; ---------------------------------------------------------------------------
; The tick's part

; drums: (the tick, after seq, before arp: tkd is still the last one's).
; d_on: 1 plays, 2 waits for a key, 3 for the sequencer's pattern to
; begin
drums:  lda d_on
        bne :+
        sta d_hn                ; (a beginning missed is no beginning)
        rts
:       lda tkn
        sec
        sbc tkd
        bne :+
        jmp @snd
:       sta d_k
@k:     lda d_on
        cmp #3
        bne :+
        lda d_hn
        bne @go
        lda q_on                ; (stopped meanwhile: now)
        bne @nk
@go:    lda #1
        sta d_on
        sta d_now
:       cmp #1
        bne @nk
        lda d_now
        beq :+
        dec d_now
        jsr d_step
        jmp @nk
:       lda q_on                ; the half note's place: the sequencer's, or
        bne :+                  ;  ours
        jsr half_go
:       clc
        lda d_acc
        adc d_inc
        sta d_acc
        lda d_acc+1
        adc d_inc+1
        sta d_acc+1
        lda d_acc
        cmp #<A_STEP
        lda d_acc+1
        sbc #>A_STEP
        bcc @mid
        sta d_acc+1
        lda d_acc
        sbc #<A_STEP            ; (carry set)
        sta d_acc
        jsr d_step
        jmp @nk
@mid:   lda d_rf                ; the voices that play next: silent now
        beq @nk
        lda d_acc
        cmp d_rst
        lda d_acc+1
        sbc d_rst+1
        bcc @nk
        dec d_rf
        ldy #1
:       lda d_nx,y
        beq :+
        jsr dv_rest
:       dey
        bpl :--
@nk:    dec d_k
        beq @snd
        jmp @k
@snd:   lda #0
        sta d_hn
        ldy #1                  ; the sounds go on
:       lda dv_t,y
        beq :+
        jsr dv_go
:       dey
        bpl :--
        rts

; half_go: q_half a tick on
half_go:
        clc
        lda q_half
        adc cur+S_ARP+SA_TEMPO
        sta q_half
        bcc :+
        inc q_half+1
:       lda q_half
        cmp #<A_STEP
        lda q_half+1
        sbc #>A_STEP
        bcc :+
        sta q_half+1
        lda q_half
        sbc #<A_STEP            ; (carry set)
        sta q_half
:       rts

; d_step: what is next sounds; then the step after it made ready
d_step: ldy #1
:       ldx d_nx,y
        beq :+
        jsr dv_hit
:       dey
        bpl :--
        lda #1
        sta d_rf
        ldx d_pos               ; (the page's: the step that sounds)
        stx d_cur
        inx
        cpx d_len
        bcc :+
        ldx #0
:       stx d_pos
        inc d_bp
        lda d_bp
        cmp d_bl
        bcc d_next
        lda #0                  ; a bar begins: a cymbal after a fill, a
        sta d_bp                ;  fill in this one?
        lda d_fl
        sta d_cr
        lda d_req
        sta d_fl
        lda #0
        sta d_req
        inc d_bar
        ldy cur+S_FILL
        beq d_next
        lda d_bar
        and d_fm-1,y
        cmp d_fm-1,y
        bne d_next
        lda #1
        sta d_fl
; d_next: d_nx: the voices' drums at step d_pos
d_next: lda d_p
        sta zt
        lda d_p+1
        sta zt+1
        ldy d_pos
        lda (zt),y
        ldx d_fl
        beq @n
        lda d_bp                ; the fill, the bar's end
        sec
        sbc d_fs
        bcs :+
        lda (zt),y
        bcc @n
:       clc
        adc d_ft
        tay
        lda d_fills,y
@n:     pha
        and #15
        sta d_nx
        pla
        lsr a
        lsr a
        lsr a
        lsr a
        ldx d_cr
        beq :+
        ldx #0
        stx d_cr
        lda #D_CRASH
:       sta d_nx+1
        ldx d_nv                ; one voice: the first lane, else the second
        bne @r
        ldx d_nx
        bne :+
        sta d_nx
:       lda #0
        sta d_nx+1
@r:     rts

; dv_hit: drum X (1-15) on our voice Y (0, 1; kept)
dv_hit: lda dr_at-1,x
        tax
        lda dr_snd,x            ; its decay, its pulse
        sta d_ad
        lda dr_snd+1,x
        sta d_pw
        inx
        inx
        txa
        sta dv_p,y
        ldx #$FF                ; its peak (orgelmix.inc): the gate off
        lda #0                  ;  early, then the decay as the release
        sta dv_g,y
        sta d_rl
        lda dv_pk,y
        beq @m                  ; (full)
        bpl :+
        dex                     ; (silent: no gate)
        bne @m
:       tax
        lda pk_n,x              ; (one more: dv_go comes in this tick too)
        clc
        adc #1
        sta dv_g,y
        lda d_ad
        and #$0F
        sta d_rl
        ora pk_a,x
        sta d_ad
        ldx #$FF
@m:     txa
        sta dv_m,y
        ldx dv_x,y
        sty d_y
        jsr vsid
        ldy #SID_CTRL
        lda #0
        sta (sidp),y
        ldy #SID_AD
        lda d_ad
        sta (sidp),y
        iny
        lda #0
        sta (sidp),y
        ldy #SID_PLO
        sta (sidp),y
        iny
        lda d_pw
        sta (sidp),y
        ldy d_y
        jsr dv_seg
        ldx dv_x,y              ; the release after the gate (instr.inc,
        jsr vsid                ;  live_gate)
        sty d_y
        ldy #SID_SR
        lda d_rl
        sta (sidp),y
        ldy d_y
        rts
; dv_seg: voice Y's next segment: ticks, waveform, pitch (high byte; 0: as
; it is), its fall (a 2^nth a tick; 0 none)
dv_seg: ldx dv_p,y
        lda dr_snd,x
        sta dv_t,y
        beq @end                ; (the end: silent)
        lda dr_snd+1,x
        sta dv_w,y
        lda dr_snd+2,x
        beq :+
        sta dv_fh,y
        lda #0
        sta dv_fl,y
:       lda dr_snd+3,x
        sta dv_k,y
        txa
        clc
        adc #4
        sta dv_p,y
        bne dv_put
@end:   rts

; dv_go: voice Y a tick on
dv_go:  sec
        sbc #1
        sta dv_t,y
        lda dv_g,y              ; the gate off now?
        beq :+
        sec
        sbc #1
        sta dv_g,y
        bne :+
        lda #$FE
        sta dv_m,y
:       lda dv_t,y
        beq dv_seg
        ldx dv_k,y
        bne :+
        lda dv_m,y
        lsr a
        bcs dv_r
        jmp dv_put
:
        lda dv_fl,y
        sta d_fq
        lda dv_fh,y
:       lsr a
        ror d_fq
        dex
        bne :-
        sta d_fq+1
        sec
        lda dv_fl,y
        sbc d_fq
        sta dv_fl,y
        lda dv_fh,y
        sbc d_fq+1
        sta dv_fh,y
dv_put: ldx dv_x,y              ; its pitch, its waveform
        sty d_y
        lda dv_fl,y
        sta d_fq
        lda dv_fh,y
        sta d_fq+1
        lda dv_w,y
        and dv_m,y
        sta d_ad
        jsr vsid
        ldy #SID_FLO
        lda d_fq
        sta (sidp),y
        iny
        lda d_fq+1
        sta (sidp),y
        ldy #SID_CTRL
        lda d_ad
        sta (sidp),y
        ldy d_y
dv_r:   rts

; dv_rest: voice Y silent, its envelope ready for the next drum
dv_rest:
        lda #0
        sta dv_t,y
        ldx dv_x,y
        sty d_y
        jsr voice_rest
        ldy d_y
        rts

; drum_key: (key_on) a key: the drums that wait for it. A, X, Y kept
drum_key:
        pha
        lda d_on
        cmp #2
        bne @r
        lda q_on                ; (the sequencer plays: on its beat)
        beq :+
        lda #3
        sta d_on
        bne @r
:       lda #1
        sta d_on
        sta d_now
@r:     pla
        rts

; ---------------------------------------------------------------------------
; The main loop's

        .segment "CODE"
; k_drum: C= + D: the drums on or off
k_drum: jsr drum_tog
        jmp loop
drum_tog:
        jsr hold
        lda d_on
        beq @on
        jsr drum_off
        jmp @u
@on:    ldx nvoices             ; their voices: no note may have them
        ldy #0
        sty d_nv
        lda nsid
        cmp #2
        bcc :+
        inc d_nv
:
@v:     dex
        txa
        sta dv_x,y
        lda #0
        sta v_cbit,x
        tya
        pha
        lda v_chip_t,x          ; (nor the filter)
        tay
        lda vmask,x
        eor #$FF
        and f_route,y
        sta f_route,y
        jsr filt_write
        pla
        tay
        jsr dv_rest
        cpy d_nv
        iny
        bcc @v
        jsr drum_top
        ldy #2
        lda cur+S_SYN
        bne @go
        iny
        lda q_on
        bne @go
        ldx #D_REST+1           ; at once: when the voices have rested
        lda #<A_STEP
        sta d_acc
        sta q_half
        lda #>A_STEP
        sta d_acc+1
        sta q_half+1
:       sec
        lda d_acc
        sbc d_inc
        sta d_acc
        lda d_acc+1
        sbc d_inc+1
        sta d_acc+1
        sec
        lda q_half
        sbc cur+S_ARP+SA_TEMPO
        sta q_half
        bcs :+
        dec q_half+1
:       dex
        bne :--
        lda #0
        sta d_rf
        ldy #1
@go:    lda tkn
        sta tkd
        sty d_on
@u:     jmp unhold

; k_fill: C= + F: a fill at this bar's end (or the next one's)
k_fill: lda d_on
        beq @r
        jsr hold
        lda d_bp
        cmp d_fs
        lda #1
        bcs :+
        sta d_fl
        .byte $2C
:       sta d_req
        jsr unhold
@r:     jmp loop

; drum_top: from the first bar; drum_run: (k_seq) with the sequencer
drum_run:
        lda d_on
        beq dt_r
        lda #1
        sta d_on
        sta d_now
drum_top:
        lda #0
        ldx #d_z_n-1
:       sta d_z,x
        dex
        bpl :-
        jmp d_next
dt_r:   rts

; drum_off: (held) silent, the voices the notes' again
drum_off:
        lda d_on
        beq dt_r
        lda #0
        sta d_on
        ldy d_nv
:       jsr dv_rest
        lda v_chip_t,x
        tax
        lda chip_bit,x
        ldx dv_x,y
        sta v_cbit,x
        dey
        bpl :-
        rts

; drum_fix: (held; seq_fix) from the setting: the rhythm, its times
drum_fix:
        ldx #2                  ; (a file's: within their bounds)
:       lda cur+S_RHY,x
        cmp d_max,x
        bcc :+
        lda #0
        sta cur+S_RHY,x
:       dex
        bpl :--
        ldx cur+S_RHY
        lda r_lo,x
        sta d_p
        lda r_hi,x
        sta d_p+1
        lda r_grid,x            ; 0 sixteenths, 1 triplets, 2 a waltz's,
                                ;  3 seven eighths
        tax
        lda g_len,x
        cmp d_len
        beq :+
        sta d_len               ; (another beat: from the first bar)
        lsr a
        sta d_bl
        txa
        pha
        jsr drum_top
        pla
        tax
:       lda g_fs,x
        sta d_fs
        lda g_ft,x
        sta d_ft
        lda g_beat,x
        sta d_be
        lda g_bn,x
        sta d_bn
        lda cur+S_ARP+SA_TEMPO
        sta m1
        lda #0
        sta m1+1
        lda g_mul,x
        jsr mul8
        lda prod
        sta d_inc
        lda prod+1
        sta d_inc+1
        lda #<A_STEP
        sta d_rst
        lda #>A_STEP
        sta d_rst+1
        ldx #D_REST
:       sec
        lda d_rst
        sbc d_inc
        sta d_rst
        lda d_rst+1
        sbc d_inc+1
        sta d_rst+1
        dex
        bne :-
        jmp d_next

        .segment "HICODE"
; ch_drum: field X (F_RHY on) up or down, round
ch_drum:
        lda cur+S_RHY-F_RHY,x
        ldy fdir
        bne @dn
        adc #0                  ; (carry set)
        cmp d_max-F_RHY,x
        bcc @put
        lda #0
        beq @put
@dn:    sec
        sbc #1
        bcs @put
        lda d_max-F_RHY,x
        sbc #0                  ; (carry clear)
@put:   sta cur+S_RHY-F_RHY,x
rhy_put:
        jsr hold
        jsr drum_fix
        jsr unhold
        jmp draw_drum

; draw_dfld: (draw_field) field X's word
draw_dfld:
        lda cur+S_RHY-F_RHY,x
        cpx #F_FILL
        bcs :+
        jmp put_rhy
:       bne :+
        adc #NRHY-1             ; (carry set)
        bne put_rhy
:       adc #NRHY+3-1
; put_rhy: name A (the rhythms, then FILL's, START's)
put_rhy:
        asl a                   ; x 10
        sta d_w
        asl a
        asl a
        adc d_w
        tax
        ldy #10
        sty d_i
:       lda r_nm,x
        stx d_w
        jsr putc
        ldx d_w
        inx
        dec d_i
        bne :-
        rts

; draw_drum: (draw_body) the DRUMS page
draw_drum:
        ldx #DW_N-1
@w:     stx d_i
        ldy dw_col,x
        lda dw_row,x
        tax
        jsr at
        ldx d_i
        lda dw_lo,x
        ldy dw_hi,x
        jsr puts
        ldx d_i
        dex
        bpl @w
        jsr draw_fields
        ldx #0                  ; the buttons (a name's end under the next)
@b:     stx d_bi
        txa
        and #3
        tay
        lda db_w,y
        sta d_bw
        lda db_col,y
        tay
        txa
        lsr a
        lsr a
        clc
        adc #DB_ROW
        tax
        jsr at
        ldx #COL_BTN
        lda d_bi
        cmp cur+S_RHY
        bne :+
        ldx #COL_SEL
:       txa
        ldy d_bw
        dey
:       sta (ep),y
        dey
        bpl :-
        lda d_bi
        jsr put_rhy
        ldx d_bi
        inx
        cpx #NRHY
        bne @b
        jsr draw_used
        ldx #31                 ; the beats, the lanes
@s:     stx d_bi
        jsr draw_dst
        ldx d_bi
        dex
        bpl @s
        rts

; draw_used: the drums the rhythm has: their letters, their names
draw_used:
        ldx #DU_ROW
        ldy #0
        jsr at
        ldx #40
:       lda #' '
        jsr putc
        dex
        bne :-
        ldx #DU_ROW
        ldy #1
        jsr at
        lda d_p
        sta cp
        lda d_p+1
        sta cp+1
        ldx #1
@d:     stx d_bi
        ldy d_len
        dey
@s:     lda (cp),y
        and #15
        cmp d_bi
        beq @yes
        lda (cp),y
        lsr a
        lsr a
        lsr a
        lsr a
        cmp d_bi
        beq @yes
        dey
        bpl @s
@n:     ldx d_bi
        inx
        cpx #16
        bne @d
        rts
@yes:   ldx d_bi
        lda d_let,x
        jsr putc
        lda #' '
        jsr putc
        ldy d_bi
        ldx dr_n-1,y
@c:     lda dr_nm,x
        beq @ce
        stx d_w
        jsr putc
        ldx d_w
        inx
        bne @c
@ce:    lda #' '
        jsr putc
        jmp @n

        .segment "CODE"
; draw_dst: step X of the rhythm: its beat, its two drums
draw_dst:
        stx d_i
        lda #COL_PAPER
        cpx d_sh
        bne :+
        lda #COL_ON
:       sta d_c
        lda #' '
        sta d_l
        sta d_l+1
        sta d_l+2
        cpx d_len
        bcs @p
        txa                     ; the beat's number, in its bar
        cmp d_bl
        bcc :+
        sbc d_bl
:       ldy #'1'
:       cmp d_be
        bcc :+
        sbc d_be
        iny
        bne :-
:       tax
        bne @dot
        cpy d_bn
        bcc :+
@dot:   ldy #'.'
:       sty d_l
        lda d_p
        sta cp
        lda d_p+1
        sta cp+1
        ldy d_i
        lda (cp),y
        pha
        and #15
        tax
        lda d_let,x
        sta d_l+1
        pla
        lsr a
        lsr a
        lsr a
        lsr a
        tax
        lda d_let,x
        sta d_l+2
@p:     lda #0
        sta d_w
@r:     lda d_w
        clc
        adc #DL_ROW-1
        tax
        lda d_i
        adc #DL_COL
        tay
        jsr at
        ldy #0
        lda d_c
        sta (ep),y
        ldx d_w
        lda d_l,x
        jsr putc
        inc d_w
        lda d_w
        cmp #3
        bne @r
        rts

        .segment "HICODE"
; drum_show: once a frame: the buttons, the step that sounds
drum_show:
        lda d_on
        asl a
        ora d_fl
        ora d_req
        cmp d_st
        beq :+
        sta d_st
        jsr draw_modes
:       lda page
        cmp #PG_DRUM
        bne @r
        ldx #$FF
        lda d_on
        cmp #1
        bne :+
        ldx d_cur
:       cpx d_sh
        beq @r
        lda d_sh
        stx d_sh
        cmp #32
        bcs :+
        tax
        jsr draw_dst
:       ldx d_sh
        bmi @r
        jmp draw_dst
@r:     rts

; drum_click: a click on the page at row A, column Y: a rhythm (carry set:
; done)
drum_click:
        sec
        sbc #DB_ROW
        bcc @no
        cmp #NRHY/4
        bcs @no
        asl a
        asl a
        sta d_w
        ldx #3
:       tya
        sec
        sbc db_col,x
        bcs :+
        dex
        bpl :-
        bmi @no
:       cmp db_w,x
        bcs @no
        txa
        ora d_w
        sta cur+S_RHY
        jsr rhy_put
        sec
        rts
@no:    clc
        rts

        .pushseg
        .segment "RODATA"
; the drums, by number (1 on): their letters, then their sounds
; (0 none), first lane: any
d_let:  .byte ".KSBRCTFOUHPYXMW"
D_CRASH = 13
.macro bothl ln1, ln2               ; a rhythm's two lanes: a letter of d_let or .
        .assert .strlen(ln1) = .strlen(ln2), error, "a rhythm's lanes: as long"
        .repeat .strlen(ln1), i
d_x1    .set 0
        .repeat 15, k
        .if .strat(ln1, i) = .strat("KSBRCTFOUHPYXMW", k)
d_x1    .set d_x1 + k + 1
        .endif
        .if .strat(ln2, i) = .strat("KSBRCTFOUHPYXMW", k)
d_x1    .set d_x1 + 16*(k + 1)
        .endif
        .endrepeat
        .byte d_x1
        .endrepeat
.endmacro
r_0:    bothl "K...S...K.K.S...K..KS...K.K.S...", "H.H.H.H.H.H.H.H.H.H.H.H.H.H.H.P."
r_1:    bothl "K...C...K...C...K...C...K...C.C.", "H.P.K.P.H.P.K.P.H.P.K.P.H.P.K.P."
r_2:    bothl "K.K.S..K.SK.S...K.K.S..S.K..S.S.", "H.H.H.H.H.H.H.H.H.H.H.H.H.P.H.H."
r_3:    bothl "K..KS.K...K.S..KK..KS.K..SK.S.SS", "HHHHHHPHHHHHHHHHHHHHHHPHHHHHHHPH"
r_4:    bothl "K..S..K.KS..K..S.KK..S..", "HHHHHHHHHHHHHHHHHHHHHHHP"
r_5:    bothl "K..B..K..B..K..B.KK..B.B", "Y..Y.YY..Y.YY..Y.YY..Y.Y"
r_6:    bothl "K...S.S.K...S.S.K...S.SSK.S.SSSS", "Y...H...Y...H...Y...H...Y...H..."
r_7:    bothl "K.....S.K...S...K.....S.K.S.S.S.", "Y...H.Y.Y...H.Y.Y...H.Y.Y...H.Y."
r_8:    bothl "K...B...B...K...B...B.B.", "Y...H...H...Y...H...H..."
r_9:    bothl "K...S...K...S...K...S...K.S.S...", "..H...H...H...H...H...H...H...H."
r_10:   bothl "K...S...K...S...K...S...K...S.SS", "R.RRR.RRR.RRR.RRR.RRR.RRR.RRR.RR"
r_11:   bothl "K..S.SK..S.SK..S.SK.SSSS", "H.MH.MH.MH.MH.MH.MH.MH.M"
r_12:   bothl "K...K...K...K.S.K...K...K.S.K.SS", "B...B...B...B...B...B...B...B..."
r_13:   bothl "K.....O.K.U.O.O.K.....O.K.U.O.O.", "R.M.M.R.M.M.R.M.M.M.R.M.R.M.M.M."
r_14:   bothl "K..KF..KK..KF..KK..KF..KK..KF.FK", "RMRMRMMRMRMRMMRMRMRMRMMRMRMRMMRM"
r_15:   bothl "R.....R.K...R.K.K...R.K.K.R...K.", "K.H.H.K.H.H.H.H.H.H.H.H.H.H.H.H."
r_16:   bothl "K...R...K...O.O.K...R...K.O.O.O.", "W.M.W.M.W.M.W.M.W.M.W.M.W.M.W.M."
r_17:   bothl "........K...............K.....S.", "H.H.H.H.R.H.H.H.H.H.H.H.R.H.H.P."
r_18:   bothl "K...S...K..SS.K.K.S...K.T.S.", "H.H.R.H.H.H.R.H.H.R.H.H.H.R."
r_19:   bothl "F.R...R.F...R...F.R..RR.F.R.R.RR", "M.MMM.M.M.MMM.MMM.MMM.M.M.MMM.MM"
        .segment "MIDCODE2"      ; (what room is left there)
r_lo:   .lobytes r_0, r_1, r_2, r_3, r_4, r_5, r_6, r_7, r_8, r_9, r_10, r_11, r_12, r_13, r_14, r_15, r_16, r_17, r_18, r_19
r_hi:   .hibytes r_0, r_1, r_2, r_3, r_4, r_5, r_6, r_7, r_8, r_9, r_10, r_11, r_12, r_13, r_14, r_15, r_16, r_17, r_18, r_19
r_grid: .byte 0, 0, 0, 0, 1, 1, 0, 0, 2, 0, 0, 1, 0, 0, 0, 0, 0, 0, 3, 0
; the grids: steps in two bars, a beat; a_mul's step; a fill: from, where
g_len:  .byte 32, 24, 24, 28
g_beat: .byte 4, 3, 4, 4
g_bn:   .byte "5544"           ; (after the last beat's number)
g_mul:  .byte 8, 6, 8, 8
g_fs:   .byte 8, 6, 4, 8
g_ft:   .byte 0, 8, 14, 8
d_fills:
        bothl "S.SSTTFF", "H......."
        bothl "SSTTFF", "H....."
        bothl "S.STT.FF", "H......."
d_fm:   .byte 3, 7              ; FILL: 4, 8 bars
d_max:  .byte NRHY, 3, 2
        .segment "RODATA"
r_nm:   .byte "ROCK      DISCO     BREAKBEAT FUNK      "
        .byte "BALLAD    SWING     MARCH     CHARLESTON"
        .byte "WALTZ     POLKA     GALLOP    GIGUE     "
        .byte "TANGO     RUMBA     SAMBA     BOSSA NOVA"
        .byte "CHA CHA   REGGAE    BALKAN    ARABIC    "
        .byte "OFF       4 BARS    8 BARS    "
        .byte "NOW       KEY       "
        .assert * - r_nm = (NRHY+5)*10, error, "r_nm: 10 a name"
; the sounds: attack and decay, the pulse's width (high), then segments:
; ticks (5 ms), waveform, pitch, fall; 0 the end
dr_snd:
dr_k:   .byte $09, $08,  1, $81, $50, 0,  3, $41, $18, 3,  20, $11, 0, 4,  D_SND, $11, $04, 0,  0
dr_s:   .byte $06, $08,  1, $81, $70, 0,  2, $41, $10, 4,  2, $41, $0C, 4,  D_SND, $81, $3C, 0,  0
dr_b:   .byte $35, $08,  D_SND, $81, $58, 0,  0
dr_r:   .byte $03, $04,  1, $81, $60, 0,  D_SND, $41, $38, 0,  0
dr_c:   .byte $06, $08,  2, $81, $30, 0,  1, $01, 0, 0,  2, $81, $34, 0,  1, $01, 0, 0,  D_SND, $81, $2C, 0,  0
dr_t:   .byte $08, $08,  1, $81, $40, 0,  2, $41, $14, 5,  26, $11, 0, 5,  D_SND, $11, 0, 0,  0
dr_f:   .byte $09, $08,  1, $81, $30, 0,  2, $41, $0D, 5,  26, $11, 0, 5,  D_SND, $11, 0, 0,  0
dr_o:   .byte $07, $08,  1, $81, $28, 0,  2, $41, $19, 6,  D_SND, $11, $16, 0,  0
dr_u:   .byte $07, $08,  1, $81, $20, 0,  2, $41, $12, 6,  D_SND, $11, $0F, 0,  0
dr_h:   .byte $02, $08,  D_SND, $81, $F0, 0,  0
dr_p:   .byte $08, $08,  D_SND, $81, $E8, 0,  0
dr_y:   .byte $08, $02,  3, $41, $C4, 0,  D_SND, $81, $FF, 0,  0
dr_x:   .byte $0A, $08,  2, $81, $60, 0,  D_SND, $81, $C8, 0,  0
dr_m:   .byte $22, $08,  D_SND, $81, $D0, 0,  0
dr_w:   .byte $06, $05,  1, $41, $38, 0,  1, $41, $25, 0,  1, $41, $38, 0,  1, $41, $25, 0,  1, $41, $38, 0,  D_SND, $41, $25, 0,  0
        .assert * - dr_snd <= 256, error, "dr_snd: a page"
        .segment "FONT2"         ; (after the font's last)
dr_at:  .byte dr_k-dr_snd, dr_s-dr_snd, dr_b-dr_snd, dr_r-dr_snd, dr_c-dr_snd, dr_t-dr_snd, dr_f-dr_snd, dr_o-dr_snd
        .byte dr_u-dr_snd, dr_h-dr_snd, dr_p-dr_snd, dr_y-dr_snd, dr_x-dr_snd, dr_m-dr_snd, dr_w-dr_snd
; the page's words
db_col: .byte 1, 10, 19, 29    ; the buttons' columns, their widths
db_w:   .byte 8, 8, 9, 10
dw_row: .byte 5, 5, 6, 6
dw_col: .byte 1, 21, 1, 21
.define DWORDS dw_1, w_tempo, dw_2, dw_3
dw_lo:  .lobytes DWORDS
dw_hi:  .hibytes DWORDS
DW_N = 4
dw_1:   .byte "RHYTHM", 0
dw_2:   .byte "FILL", 0
dw_3:   .byte "START", 0
dr_nm:
dn_0:  .byte "KICK", 0
dn_1:  .byte "SNARE", 0
dn_2:  .byte "BRUSH", 0
dn_3:  .byte "RIM", 0
dn_4:  .byte "CLAP", 0
dn_5:  .byte "TOM", 0
dn_6:  .byte "FLOOR TOM", 0
dn_7:  .byte "CONGA", 0
dn_8:  .byte "LOW", 0
dn_9:  .byte "HAT", 0
dn_10:  .byte "OPEN", 0
dn_11:  .byte "RIDE", 0
dn_12:  .byte "CRASH", 0
dn_13:  .byte "SHAKER", 0
dn_14:  .byte "COWBELL", 0
dr_n:   .byte dn_0-dr_nm, dn_1-dr_nm, dn_2-dr_nm, dn_3-dr_nm, dn_4-dr_nm, dn_5-dr_nm, dn_6-dr_nm, dn_7-dr_nm, dn_8-dr_nm, dn_9-dr_nm, dn_10-dr_nm, dn_11-dr_nm, dn_12-dr_nm, dn_13-dr_nm, dn_14-dr_nm
        .segment "BSS2"
d_on:   .res 1                  ; 0 off, 1 plays, 2 waits for a key, 3 for
                                ;  the sequencer's pattern to begin
d_nv:   .res 1                  ; 0 one voice, 1 two
d_rl:   .res 1                  ; (dv_hit: the release)
d_z:                            ; (0 at the first bar)
d_pos:  .res 1                  ; the step next, its place in its bar
d_bp:   .res 1
d_bar:  .res 1                  ; the bars
d_acc:  .res 2                  ; the place in the step
d_rf:   .res 1                  ; 1: the voices still to rest
d_fl:   .res 1                  ; 1: this bar has a fill,
d_req:  .res 1                  ;  the next one,
d_cr:   .res 1                  ;  a cymbal now
d_cur:  .res 1                  ; the step that sounds
d_z_n = * - d_z
d_now:  .res 1                  ; 1: the first step now
d_hn:   .res 1                  ; not 0: a pattern begins
d_nx:   .res 2                  ; the drums next, a voice each (0 none)
d_inc:  .res 2                  ; a tick's part of a step
d_rst:  .res 2                  ; the voices rest from there on
d_p:    .res 2                  ; the rhythm: its steps,
d_len:  .res 1                  ; the rhythm: steps, a bar's, a beat's
d_bl:   .res 1
d_be:   .res 1
d_bn:   .res 1
d_fs:   .res 1                  ; its fill: from step, where
d_ft:   .res 1
d_k:    .res 1
d_ad:   .res 1
d_pw:   .res 1
d_y:    .res 1
d_fq:    .res 2
dv_x:   .res 2                  ; our voices: the engine's number,
dv_t:   .res 2                  ;  ticks left (0: silent), the next segment,
dv_p:   .res 2                  ;  waveform, pitch, fall
dv_w:   .res 2
dv_fl:  .res 2
dv_fh:  .res 2
dv_k:   .res 2
d_bw:   .res 1
d_bi:   .res 1                  ; the page's
d_l:    .res 3
d_sh:   .res 1                  ; the step shown lit
d_st:   .res 1                  ; the buttons as shown
        .popseg
