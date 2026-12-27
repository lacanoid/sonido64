; ===========================================================================
; orgelseq.inc - ORGEL's sequencer (docs/ORGEL.md, Step 3 as built)
;
; Eight patterns of 1 to 64 steps, a byte each: 0 a rest, 1 a tie, else the
; note (12 and up); a song: up to 64 patterns (1-8; 0 its end). They are the
; file's, the same for the eight setups; how they are played (S_SEQ) is the
; setup's. The tick plays (seq), the main loop records and shows (seq_show).
; ===========================================================================

ST_REST  = 0
ST_TIE   = 1

        .segment "HICODE"
; ---------------------------------------------------------------------------
; The tick's part

; seq: (the tick, after the keys, before arp: tkd is still the last one's)
; the clock, as the arpeggiator's: tempo x a_mul each 1/200 s, a step at
; q_len: A_STEP, with SWING the first of two longer, the second shorter
seq:    lda q_on
        bne :+
        rts
:       lda tkn
        sec
        sbc tkd
        bne :+
        rts
:       sta q_k
@k:     lda q_now               ; the first step: at once
        beq :+
        dec q_now
        jsr q_step
        jmp @n
:       jsr half_go             ; where in the half note it is (arp_sync)
        clc
        lda q_acc
        adc q_inc
        sta q_acc
        lda q_acc+1
        adc q_inc+1
        sta q_acc+1
        lda q_acc
        cmp q_len
        lda q_acc+1
        sbc q_len+1
        bcc @mid
        lda q_acc
        sec
        sbc q_len
        sta q_acc
        lda q_acc+1
        sbc q_len+1
        sta q_acc+1
        jsr q_step
        jmp @n
@mid:   lda q_gf                ; the gate's end
        beq @rd
        lda q_acc
        cmp q_gthr
        lda q_acc+1
        sbc q_gthr+1
        bcc @n
        lda #0
        sta q_gf
        jsr q_off
@rd:    lda q_rf                ; before the next step: a voice for it
        beq @n
        lda q_inc+1             ; (steps under 52 ms: shorter than its rest,
        cmp #9                  ;  tails cut only make it worse)
        bcs @n
        ldx q_need              ; (steps so short: from the gate's end on)
        dex
        bne :+
        lda q_len
        sec
        sbc q_acc
        tax
        lda q_len+1
        sbc q_acc+1
        cpx q_rdy
        sbc q_rdy+1
        bcs @n
:       lda #0
        sta q_rf
        ldx q_man
        lda m_set,x
        sta vsetm
        lda q_need
        jsr rdy_go
@n:     dec q_k
        beq @r
        jmp @k
@r:     rts

; q_step: the next step
q_step: lda #1
        sta q_rf
        inc q_pos
        ldx q_pl
        lda q_pos
        cmp q_lens,x
        bcc :+
        lda #0                  ; the pattern's end: again, or the song's next
        sta q_pos
        inc q_si
        jsr q_get
:       lda q_pos               ; this step's length (SWING)
        lsr a
        lda #0
        rol a
        asl a
        tax
        lda q_l,x
        sta q_len
        lda q_l+1,x
        sta q_len+1
        lda q_pos
        bne :+
        inc d_hn                ; (the pattern begins: drums that wait)
:       jsr q_at
        ldy q_pos
        lda (zt),y
        sta q_v
        iny                     ; the gate ends in this step, but for TIED
        tya                     ;  and before a tie
        ldx q_pl
        cmp q_lens,x
        bcs :+
        lda (zt),y
        cmp #ST_TIE
        beq @long
:       lda cur+S_SEQ+SQ_GATE
        cmp #10
        lda #1
        bcc :+
@long:  lda #0
:       sta q_gf
        lda q_v
        cmp #ST_TIE             ; (a tie: what sounds goes on)
        beq @r
        jsr q_off
        lda q_v
        beq @r
        ldx q_skip              ; (recorded just now, early: heard already)
        beq :+
        dec q_skip
        rts
:       clc                     ; the note, moved; kept in the keys' range
        adc q_tr
        ldy q_tr
        bmi @neg
@hi:    cmp #120
        bcc @ok
        sbc #12
        bcs @hi
@neg:   bcs @lo
:       clc
        adc #12
        bcc :-
@lo:    cmp #12
        bcs @ok
        adc #12
@ok:    pha
        lda q_man
        ora #CH_SEQ
        tay
        pla
        jmp man_on
@r:     rts

; q_off: its note let go
q_off:  lda q_man
        ora #CH_SEQ
        jmp chn_off

; q_at: zt = the pattern playing
q_at:   ldx q_pl
        lda pat_lo,x
        sta zt
        lda pat_hi,x
        sta zt+1
        rts

; q_get: q_pl: the pattern to play: the song's at q_si (from its start past
; its end), or the one shown
q_get:  lda cur+S_SEQ+SQ_LOOP
        beq @pat
        ldx q_si
        cpx #NSONG
        bcs @z
        lda q_song,x
        and #$0F                ; (bits 4-6: pattern x's meter)
        bne @got
@z:     ldx #0
        stx q_si
        lda q_song
        and #$0F
        beq @pat
@got:   sec
        sbc #1
        sta q_pl
        rts
@pat:   lda q_pat
        sta q_pl
        rts

; q_key: (key_on) a key's note A for channel Y (A, Y kept), not a coupled
; one: carry set when it is not to sound: it moves the pattern, whose first
; note is then this one
q_key:  cpy #2
        bcs @no
        ldx q_rec
        beq :+
        sta q_in                ; (recorded: seq_in)
@no:    clc
        rts
:       ldx q_on
        beq @no
        ldx cur+S_SEQ+SQ_KEYS
        beq @no
        cpy q_man
        bne @no
        pha
        jsr q_at
        ldy #0
:       lda (zt),y
        cmp #ST_TIE+1
        bcs :+
        iny
        cpy #NSTEP
        bne :-
        pla
        rts                     ; (no note in it; carry set)
:       sta q_v2
        pla
        sec
        sbc q_v2
        sta q_tr
        sec
        rts

; arp_sync: the arpeggiator's first note while the sequencer plays: on its
; beat: a_acc from the half note's place, x the steps in one. Carry set:
; now (a step has just begun)
arp_sync:
        ldx cur+S_ARP+SA_RATE
        ldy a_mul,x
@l:     lda a_acc
        clc
        adc q_half
        sta a_acc
        lda a_acc+1
        adc q_half+1
        sta a_acc+1
        lda a_acc
        cmp #<A_STEP
        lda a_acc+1
        sbc #>A_STEP
        bcc :+
        tax
        lda a_acc
        sbc #<A_STEP
        sta a_acc
        stx a_acc+1
:       dey
        bne @l
        lda #1                  ; (voices got ready for it)
        sta a_rf
        lda a_acc
        cmp a_inc
        lda a_acc+1
        sbc a_inc+1
        lda #0
        rol a
        eor #1
        lsr a                   ; (carry: a_acc < a_inc)
        rts

; ---------------------------------------------------------------------------
; The main loop's

; seq_fix: (held) from the setting: its times, its manual
seq_fix:
        jsr drum_fix
        ldx #SQ_N-1             ; (a file's: each within its bounds)
@b:     lda cur+S_SEQ+SQ_GATE   ; (0: none of them, a_def)
        beq @d
        lda cur+S_SEQ,x
        cmp a_min+SA_N,x
        bcc @d1
        cmp a_max+SA_N,x
        bcc @ok
@d1:    lda a_def+SA_N,x
        sta cur+S_SEQ,x
@ok:    dex
        bpl @b
        bmi @g
@d:     ldx #SQ_N-1
:       lda a_def+SA_N,x
        sta cur+S_SEQ,x
        dex
        bpl :-
        lda two                 ; two manuals: the lower's keys move it
        sta cur+S_SEQ+SQ_KEYS
@g:     lda cur+S_ARP+SA_TEMPO
        sta m1
        lda #0
        sta m1+1
        ldx cur+S_SEQ+SQ_RATE
        lda a_mul,x
        jsr mul8
        lda prod
        sta q_inc
        lda prod+1
        sta q_inc+1
        ldx #1                  ; a voice ready 13 ticks before
        stx q_need
        dex
        stx q_rdy
        stx q_rdy+1
        ldx #13
@rl:    lda q_rdy
        clc
        adc q_inc
        sta q_rdy
        lda q_rdy+1
        adc q_inc+1
        sta q_rdy+1
        cmp #>A_STEP
        bcc :+
        sbc #>A_STEP            ; (more than a step)
        sta q_rdy+1
        inc q_need
:       dex
        bne @rl
        lda cur+S_SEQ+SQ_GATE   ; the gate: tenths
        jsr @tenth
        sta q_gthr
        stx q_gthr+1
        lda cur+S_SEQ+SQ_SWING  ; SWING: tenths of a step more, then less
        jsr @tenth
        clc
        adc #<A_STEP
        sta q_l
        lda prod+1
        adc #>A_STEP
        sta q_l+1
        lda #<A_STEP
        sec
        sbc prod
        sta q_l+2
        lda #>A_STEP
        sbc prod+1
        sta q_l+3
        ldx #1                  ; its manual: 0 (UPPER) is 1
        lda two
        beq :+
        lda cur+S_SEQ+SQ_MAN
        eor #1
        tax
:       cpx q_man
        beq :+
        txa
        pha
        jsr q_off
        pla
        sta q_man
:       rts
@tenth: sta q_i                 ; A x A_STEP / 10
        asl a
        asl a
        adc q_i
        asl a
        ldx #A_STEP/100
        stx m1
        jsr mul8
        lda prod
        ldx prod+1
        rts

; k_seq: C= + P: played from the start, or stopped
k_seq:  jsr seq_tog
        jmp loop
; k_both: C= + SPACE: the drums and the sequencer: both on, or what plays off
k_both: lda q_on
        ora d_on
        beq @on
        lda q_on
        beq :+
        jsr seq_tog
:       lda d_on
        beq @r
        jsr drum_tog
        jmp @r
@on:    jsr drum_tog            ; (they start with it, seq_tog's drum_run)
        jsr seq_tog
@r:     jmp loop
seq_tog:
        jsr hold
        lda q_on
        beq @on
        lda #0
        sta q_on
        jsr q_off
        jmp @u
@on:    ldx #q_z_n-1            ; (from nothing: the clock, the move)
:       sta q_z,x
        dex
        bpl :-
        dec q_pos               ; ($FF)
        inc q_now
        lda a_n                 ; an arpeggio that plays: with it
        ora a_n+1
        beq :+
        sta a_now
:       jsr q_get
        jsr drum_run            ; (the drums with it)
        lda tkn
        sta tkd
        inc q_on
@u:     jmp unhold

; k_rec: C= + R: the keys recorded: stopped, a step a key; playing, at the
; step that sounds
k_rec:  ldx #0
        stx q_in
        lda q_rec
        eor #1
        sta q_rec
        beq @r
        ldx #F_STEP
        stx fsel
        ldx #PG_SEQ
        lda page
        cmp #PG_SEQ
        beq :+
        jmp page_go
:       jsr draw_body
@r:     jmp loop

; k_sil: SPACE: a rest while recording, else the sequencer on or off
k_sil:  ldx q_rec
        beq :+
        lda #ST_REST
        beq k_put

:       jmp k_seq
; k_tie, k_del: = a tie, DEL a rest at the step (recording: the one before,
; and back to it); k_clr: the pattern empty
k_tie:  jsr seq_ed
        bcc seq_r
        lda #ST_TIE
k_put:  jsr put_step
        lda q_on
        bne seq_r
        lda q_rec               ; (on to the next: recording, stopped)
        beq seq_r
        lda #1
        jsr cur_step
seq_r:  jmp loop
k_del:  jsr seq_ed
        bcc seq_r
        lda q_rec
        beq :+
        lda #$FF
        jsr cur_step
:       lda #ST_REST
        jsr put_step
        jmp loop
k_clr:  lda page
        cmp #PG_SEQ
        bne seq_r
        ldx q_pat
        jsr pat_ip
        ldy #NSTEP-1
        lda #ST_REST
:       sta (ip),y
        dey
        bpl :-
        lda #1
        sta dirty
        lda #0
        sta q_cur
        jsr draw_grid
        jmp loop
; seq_ed: carry set when the steps are edited: their page, or recording
seq_ed: lda page
        eor #PG_SEQ
        beq :+
        lda q_rec
        cmp #1
        rts
:       sec
        rts

; pat_ip: ip = pattern X; put_step: A at the step chosen
pat_ip: lda pat_lo,x
        sta ip
        lda pat_hi,x
        sta ip+1
        rts
put_step:
        pha
        ldx q_pat
        jsr pat_ip
        pla
        ldy q_cur
        sta (ip),y
        lda #1
        sta dirty
        tya
        jmp draw_step

; cur_step: the step chosen A on (signed), round the pattern's ends;
; cur_to: step A
cur_step:
        ldx q_pat
        clc
        adc q_cur
        bpl :+
        clc
        adc q_lens,x
        bpl cur_to
        lda #0
:       cmp q_lens,x
        bcc cur_to
        sbc q_lens,x
        cmp q_lens,x
        bcc cur_to
        lda #0
cur_to: ldx q_cur
        sta q_cur
        txa
        jsr draw_step
        lda q_cur
        jmp draw_step

; seq_vert: (CRSR up, down on the steps) a row of eight: A (8, -8 signed)
; on; carry clear: past them, another field
seq_vert:
        ldx page
        cpx #PG_SEQ
        bne @no
        ldx fsel
        cpx #F_STEP
        bne @no
        clc
        adc q_cur
        bmi @no
        ldx q_pat
        cmp q_lens,x
        bcs @no
        jsr cur_to
        sec
        rts
@no:    clc
        rts

; seq_snd: (+ and -; with SHIFT) on the steps: the note A on (1, 12), on
; the song: its pattern; carry clear: neither
seq_snd:
        ldx page
        cpx #PG_SEQ
        bne @no
        ldx fsel
        cpx #F_SONG
        beq @song
        cpx #F_STEP
        bne @no
        tay                     ; (a bank, L_ROWS: an octave)
        cpy #L_ROWS
        bne :+
        lda #12
:       cpy #<-L_ROWS
        bne :+
        lda #<-12
:       sta fstep
        ldx q_pat
        jsr pat_ip
        ldy q_cur
        lda (ip),y
        cmp #ST_TIE+1           ; no note there: the last one
        bcs :+
        lda q_last
        bcc @put
:       clc
        adc fstep
        cmp #12
        bcc @r
        cmp #120
        bcs @r
@put:   sta q_last
        jsr put_step
@r:     sec
        rts
@no:    clc
        rts
@song:  ldx q_sc
        cmp #0
        bmi @dn
        lda q_song,x
        and #$0F
        cmp #NPAT
        bcs @r
        inc q_song,x
        bne @s
@dn:    lda q_song,x
        and #$0F
        beq @r
        dec q_song,x
@s:     lda #1
        sta dirty
        jsr draw_song
        sec
        rts

; ch_seq: the fields PATTERN, LENGTH, the steps, SONG up or down
ch_seq: lda #1
        ldy fbig
        beq :+
        lda #8
:       ldy fdir
        beq :+
        eor #$FF
        clc
        adc #1
:       cpx #F_STEP
        bne :+
        jmp cur_step
:       cpx #F_LEN
        beq @len
        cpx #F_MTR
        beq @met
        bcs @song
        ldy fdir                ; PATTERN: round
        beq :+
        lda #<-1
        .byte $2C
:       lda #1
        clc
        adc q_pat
        and #NPAT-1
        .assert NPAT = 8, error, "ch_seq: NPAT a power of 2"
        sta q_pat
        lda #0
        sta q_cur
        jmp draw_body
@met:   ldy q_pat               ; METER: round
        ldx fdir
        lda mt_d,x
        clc
        adc q_song,y
        and #$7F
        sta q_song,y
        ldx #F_MTR
        bne @chg
@len:   ldy fbig                ; (C=: a bar)
        beq :+
        jsr mt_bar
        ldy fdir
        beq :+
        eor #$FF
        adc #1                  ; (carry clear)
:       ldy q_pat
        clc
        adc q_lens,y
        beq :+
        bpl :++
:       lda #1
:       cmp #NSTEP+1
        bcc :+
        lda #NSTEP
:       sta q_lens,y
        cmp q_cur
        beq :+
        bcs :++
:       ldx #0
        stx q_cur
:       ldx #F_LEN
@chg:   lda #1
        sta dirty
        jmp draw_field          ; (seq_show: the grid)
@song:  adc q_sc                ; (carry set: X past F_LEN; C=: 8 places)
        sec
        sbc #1
        and #NSONG-1
        .assert NSONG = 64, error, "ch_seq: NSONG a power of 2"
        sta q_sc
        jmp draw_song

; seq_show: once a frame: a key recorded; the buttons, the step and the
; song's pattern that sound as they are now
seq_show:
        lda q_in
        beq @st
        ldx #0
        stx q_in
        sta q_last
        ldx q_on
        bne @live
        jsr put_step            ; a step a key
        lda #1
        jsr cur_step
        jmp @st
@live:  pha                     ; playing: at the step nearest
        php
        sei
        ldx q_pl
        lda q_pos
        bpl :+
        lda #0
:       tay
        lda q_acc+1
        asl a
        bcs @nx
        cmp q_len+1
        bcc @here
@nx:    iny
        inc q_skip              ; (heard now, not again)
        tya
        cmp q_lens,x
        bcc @here
        ldy #0
@here:  jsr pat_ip
        plp
        pla
        sta (ip),y
        lda #1
        sta dirty
        cpx q_pat
        bne @st
        tya
        jsr draw_step
@st:    lda q_on                ; the buttons
        asl a
        ora q_rec
        cmp q_st
        beq :+
        sta q_st
        jsr draw_modes
:       lda page
        cmp #PG_SEQ
        bne @r
        jsr mt_x                ; the grid's bars: another rate, meter, length
        ldy q_pat
        eor cur+S_SEQ+SQ_RATE
        cmp q_mk
        bne :+
        lda q_lens,y
        cmp q_mk+1
        beq :++
        lda q_mk
:       sta q_mk
        lda q_lens,y
        sta q_mk+1
        jsr draw_grid
:       ldy #$FF                ; the step, if its pattern is shown
        lda q_on
        beq :+
        lda q_pl
        cmp q_pat
        bne :+
        ldy q_pos
:       cpy q_sh
        beq :+
        lda q_sh
        sty q_sh
        jsr draw_step
        lda q_sh
        jsr draw_step
:       ldy #$FF                ; the song's
        lda q_on
        beq :+
        lda cur+S_SEQ+SQ_LOOP
        beq :+
        ldy q_si
:       cpy q_ss
        beq @r
        sty q_ss
        jmp draw_song
@r:     rts

; draw_seq: (draw_body) the SEQ page
draw_seq:
        ldx #SQW_N-1
@w:     stx d_i
        ldy sqw_col,x
        lda sqw_row,x
        pha
        lda sqw_t,x
        sta d_w
        pla
        tax
        jsr at
        ldx d_w
        jsr put_w
        ldx d_i
        dex
        bpl @w
        jsr draw_fields

; draw_grid: the 64 steps, eight a row
draw_grid:
        ldx #7
@n:     stx d_i                 ; each row's first step's number
        txa
        clc
        adc #Q_ROW
        tax
        ldy #1
        jsr at
        lda d_i
        asl a
        asl a
        asl a
        adc #1
        jsr put2
        ldx d_i
        dex
        bpl @n
        lda #NSTEP-1
@s:     pha
        jsr draw_step
        pla
        sec
        sbc #1
        bpl @s
        rts

; draw_step: step A: its note, --- a rest, === a tie; the one chosen and
; the one that sounds lit; none past the pattern's length
draw_step:
        ldx page
        cpx #PG_SEQ
        bne @r
        cmp #NSTEP
        bcs @r
        sta q_i
        lsr a
        lsr a
        lsr a
        clc
        adc #Q_ROW
        tax
        lda q_i
        and #7
        tay
        lda q_colt,y
        tay
        dey
        jsr at
        jsr mt_mark             ; a bar's first step: a line before it
        bcc :+
        lda #CH_EDGE_R
        .byte $2C
:       lda #CH_BLOCK
        ldy #0
        sta (dp),y
        inc dp
        inc ep
        lda #COL_BTN            ; a beat's: grey
        ldy mt_p
        beq :+
        lda #COL_PAPER
:       ldy q_i
        cpy q_cur
        bne :+
        lda #COL_SEL
:       cpy q_sh
        bne :+
        lda #COL_ON
:       ldy #2
:       sta (ep),y
        dey
        bpl :-
        ldx q_pat
        lda q_i
        cmp q_lens,x
        lda #<txt_none3
        ldy #>txt_none3
        bcs @t
        jsr pat_ip
        ldy q_i
        lda (ip),y
        cmp #ST_TIE+1
        bcc :+
        jmp put_n3
:       lsr a
        lda #<txt_tie
        ldy #>txt_tie
        bcs @t
        lda #<txt_rest
        ldy #>txt_rest
@t:     jmp puts
@r:     rts

; draw_song: 16 of the song's places, and the number of the one chosen or,
; while it plays and another field is chosen, of the one that sounds
draw_song:
        lda page
        cmp #PG_SEQ
        bne @r
        ldx q_sc
        lda fsel
        cmp #F_SONG
        beq :+
        lda q_ss
        bmi :+
        tax
:       txa
        pha
        and #<-16
        sta q_sw
        tax
@l:     stx d_i
        txa
        and #15
        asl a
        adc #SONG_COL
        tay
        ldx #SONG_ROW
        jsr at
        ldx d_i
        lda #COL_PAPER
        cpx q_sc
        bne :+
        ldy fsel
        cpy #F_SONG
        bne :+
        lda #COL_SEL
:       cpx q_ss
        bne :+
        lda #COL_ON
:       ldy #0
        sta (ep),y
        lda q_song,x
        and #$0F
        ora #'0'
        cmp #'0'
        bne :+
        lda #'.'
:       jsr putc
        ldx d_i
        inx
        txa
        and #15
        bne @l
        ldx #SONG_ROW
        ldy #SONG_COL+32
        jsr at
        pla
        clc
        adc #1
        jmp put2
@r:     rts

; seq_click: a click on the SEQ page at row A, column Y: a step, the song
; (carry set: done)
seq_click:
        cmp #SONG_ROW
        beq @song
        sec
        sbc #Q_ROW
        bcc @no
        cmp #8
        bcs @no
        asl a
        asl a
        asl a
        sta fset
        ldx #7
:       tya
        cmp q_colt,x
        bcs :+
        dex
        bpl :-
@no:    clc
        rts
:       txa
        ora fset
        ldx q_pat
        cmp q_lens,x
        bcs @no
        pha
        ldx #F_STEP
        jsr fld_sel
        pla
        jsr cur_to
        sec
        rts
@song:  tya
        sec
        sbc #SONG_COL
        bcc @no
        lsr a
        cmp #16
        bcs @no
        ora q_sw
        sta q_sc
        ldx #F_SONG
        jsr fld_sel
        jsr draw_song
        sec
        rts

; seq_clear: the patterns empty, 16 steps each, no song
seq_clear:
        ldx #0
        txa
:       sta q_data,x
        sta q_data+$100,x
        sta q_data+Q_DATA-$100,x
        inx
        bne :-
        ldx #NPAT-1
        lda #16
:       sta q_lens,x
        dex
        bpl :-
        rts

; The meter (docs/ORGEL.md, The meter): pattern p's is in the song's byte p,
; bits 4-6 (files from before: 0, 4/4). In 24ths of a quarter: a step is
; mt_u[RATE] long, a bar mt_b, a beat mt_t
; mt_x: X, Y = the shown pattern's meter; A = it x 16
mt_x:   ldx q_pat
        lda q_song,x
        and #$70
        pha
        lsr a
        lsr a
        lsr a
        lsr a
        tax
        tay
        pla
        rts
; mt_draw: the field: 3/4
mt_draw:
        jsr mt_x                ; 3/4: how many, of what
        lda mt_n,x
        cmp #10                 ; (12, else a digit)
        bcs :+
        ora #'0'
        jsr putc
        bne @q                  ; (A: its code)
:       jsr put2
@q:     lda #'/'
        jsr putc
        lda #'4'
        cpy #MT_8
        bcc @p
        lda #'8'
@p:    jmp putc
; mt_bar: A = a bar's steps (carry clear)
mt_bar: jsr mt_x
        lda mt_b,x
        ldy cur+S_SEQ+SQ_RATE
        ldx #0
:       inx
        sec
        sbc mt_u,y
        beq :+
        bcs :-
:       txa
        clc
        rts
; mt_mark: step q_i: carry set: a bar's first (not past the pattern); mt_p 0:
; a beat's first
mt_mark:
        jsr mt_x
        sty mt_v
        ldx q_pat
        lda q_lens,x
        ldx q_i
        stx mt_p                ; (past the end: no beat)
        cmp mt_p
        beq @no
        bcc @no
        lda #0
        dex
        bmi @b
@l:     ldy cur+S_SEQ+SQ_RATE
        clc
        adc mt_u,y
        ldy mt_v
        cmp mt_b,y
        bcc :+
        sbc mt_b,y
:       dex
        bpl @l
@b:     ldy mt_v
        sta mt_p
        cmp #1                  ; (0: a bar's first)
        php
        cmp #72                 ; (7/8: 2+2+3)
        bne :+
        cpy #MT_78
        beq @x
:       sec
:       sbc mt_t,y
        bcs :-
        adc mt_t,y
        sta mt_p
@x:     plp
        rol a                   ; carry set: 0
        eor #1
        ror a
        rts
@no:    clc
        rts

        .pushseg
        .segment "RODATA"
mt_n:   .byte 4, 3, 2, 5, 6, 7, 9, 12   ; 4/4 3/4 2/4 5/4 6/8 7/8 9/8 12/8
MT_8    = 4
MT_78   = 5
mt_b:   .byte 96, 72, 48, 120, 72, 84, 108, 144
mt_t:   .byte 24, 24, 24, 24, 36, 24, 36, 36
mt_u:   .byte 24, 16, 12, 8, 6, 4, 3, 2 ; (a_mul)
mt_d:   .byte $10, $F0
pat_lo: .repeat NPAT, i
        .byte <(q_pats+i*NSTEP)
        .endrep
pat_hi: .repeat NPAT, i
        .byte >(q_pats+i*NSTEP)
        .endrep
Q_ROW    = 10                   ; the steps
SONG_ROW = 8
SONG_COL = 6
q_colt: .byte 4, 8, 12, 16, 21, 25, 29, 33
txt_rest:  .byte "---", 0
txt_tie:   .byte "===", 0
txt_none3: .byte $A0, $A0, $A0, 0
sqw_row: .byte 5, 5, 5, 6, 6, 6, 7, 7, 7, 8, 18, 9
sqw_col: .byte 1, 14, 27, 1, 14, 27, 1, 14, 27, 1, 1, 27
sqw_t:   .byte W_SEQ, W_ARP, W_ARP+5, W_SEQ+1, W_ARP+3, W_SEQ+2, W_SEQ+3, W_ARP+4, W_SEQ+4, W_SEQ+5, W_SEQ+6, W_MTR
SQW_N = * - sqw_t
        .popseg
