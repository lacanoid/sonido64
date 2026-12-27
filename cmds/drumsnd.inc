; ===========================================================================
; drumsnd.inc - DRUM's synthesizer and its clock (docs/DRUM.md)
;
; 200 ticks a second. A drum is 14 numbers (P_..., tools/drum_tab.py): a
; tone that falls to its pitch, noise, or both; a snap of noise before
; them. It has voices of its own (vm_tab, by how many the SIDs give): with one,
; the tone comes first and the noise after it; with two, one each; with
; more, copies a little out of tune (FAT, DETUNE). The SID's envelope: the
; sustain is the level, the release the decay, so a hit may be any loudness;
; the first tick (attack and decay to there) makes no sound.
; ===========================================================================

MAXV     = 24                   ; voices: eight SIDs
P_IDEA   = 0
P_WAVE   = 1
P_PITCH  = 2                    ; semitones from C-0
P_BEND   = 3                    ; starts this many quarters of it higher
P_DROP   = 4                    ; how slowly it falls
P_DEC    = 5                    ; the tone's decay (0: no tone)
P_NOISE  = 6                    ; the noise's pitch, the snap's too
P_HISS   = 7                    ; its decay (0: no noise)
P_SNAP   = 8                    ; ticks of noise first
P_CLAPS  = 9                    ; the noise starts again so many times
P_HOLD   = 10                   ; before the decay, two ticks each
P_LEVEL  = 11
P_FAT    = 12
P_DET    = 13
P_N      = 14
W_BELL   = 4                    ; (its wave: two pitches in turn)
TONE_T   = 5                    ; one voice for both: the tone's ticks
A_STEP   = 12000                ; a step: tempo x steps a quarter, added up
REST_N   = 7                    ; ticks a voice rests before its next hit

NPAT     = 16
PAT_SZ   = 80                   ; a pattern: 8 x 8 bytes of steps (two bits
PT_LEN   = 64                   ;  each), then these
PT_MTR   = 65
PT_TEMPO = 66
PT_SWING = 67
PT_NAME  = 68
NSONG    = 32

        .segment "CODE"
; engine: a tick (interrupts off)
engine: lda on
        bne :+
        jmp voices
:       clc
        lda acc
        adc inc_t
        sta acc
        lda acc+1
        adc inc_t+1
        sta acc+1
        ldx rolls               ; the rolls' second hit: half way
        beq @nr
        lda acc
        cmp t_hh
        lda acc+1
        sbc t_hh+1
        bcs @roll
        lda acc
        cmp t_hr
        lda acc+1
        sbc t_hr+1
        bcc @nr
        lda rl_r
        bne @nr
        inc rl_r
        lda rolls
        jsr rest_set
        jmp @nr
@roll:  stx e_m
        lda #0
        sta rolls
        ldx #7
@rl:    asl e_m
        bcc :+
        lda #1
        jsr hit
:       dex
        bpl @rl
@nr:    lda rested              ; what plays next rests before it
        bne @st
        lda acc
        cmp t_rs
        lda acc+1
        sbc t_rs+1
        bcc voices
        inc rested
        lda nx_m
        jsr rest_set
@st:    lda acc
        cmp t_len
        lda acc+1
        sbc t_len+1
        bcc voices
        sta acc+1
        lda acc
        sbc t_len
        sta acc
        jsr step
; voices: each one a tick on
voices: ldx nv
        dex
@v:     lda v_rem,x
        beq @nx
        lda phase               ; its end, in fiftieths
        bne :+
        dec v_rem,x
        bne :+
        jsr vrest
        jmp @nx
:       lda v_st,x
        bne @nx
        jsr vtick
@nx:    dex
        bpl @v
        rts

; vtick: voice X (kept)
vtick:  inc v_t,x
        bne :+
        dec v_t,x
:       lda v_sl,x
        sta ip
        lda v_sh,x
        sta ip+1
        lda v_t,x
        cmp v_snp,x             ; the snap
        bcc @noise
        ldy v_role,x
        beq @both
        dey
        beq @tone
        cmp v_clp,x             ; noise: the claps, each third tick silent
        bcs @noise
        lda v_c3,x
        beq :+
        dec v_c3,x
        bpl @noise
:       lda #2
        sta v_c3,x
        lda v_nh,x
        sta e_f+1
        lda #0
        sta e_w
        jmp @put
@both:  cmp v_ton,x
        bcc @tone
@noise: lda v_nh,x
        sta e_f+1
        lda #$80
        sta e_f
        sta e_w
        lda v_role,x            ; (nothing changes any more?)
        cmp #1
        beq @pj                 ; (a tone's snap)
        lda v_t,x
        cmp v_clp,x
        bcc @pj
        cmp v_ton,x
        bcc @pj
        cmp v_off,x
        bcc @pj
        inc v_st,x
@pj:    jmp @put
@tone:  clc
        lda v_lo,x
        adc v_bl,x
        sta e_f
        lda v_hi,x
        adc v_bh,x
        bcc :+
        lda #$FF
:       sta e_f+1
        ldy v_wv,x
        lda wv_c,y
        sta e_w
        cpy #W_BELL
        bne @fall
        lda v_t,x               ; the bell: each other tick 5/8 of it
        lsr a
        bcc @put
        lsr e_f+1
        ror e_f
        lda e_f+1
        sta e_t
        lda e_f
        lsr e_t
        ror a
        lsr e_t
        ror a
        clc
        adc e_f
        sta e_f
        lda e_t
        adc e_f+1
        sta e_f+1
        jmp @put
@fall:  lda v_bh,x
        ora v_bl,x
        beq @flat
        ldy v_k,x               ; the bend less a 2^k-th
        lda v_bl,x
        sta e_t
        lda v_bh,x
:       lsr a
        ror e_t
        dey
        bne :-
        tay
        ora e_t
        bne :+
        sta v_bl,x              ; (too little: none)
        sta v_bh,x
        beq @put
:       lda v_bl,x
        sec
        sbc e_t
        sta v_bl,x
        sty e_t
        lda v_bh,x
        sbc e_t
        sta v_bh,x
        jmp @put
@flat:  lda v_role,x            ; (the noise to come?)
        beq @put
        lda v_t,x
        cmp v_off,x
        bcc @put
        inc v_st,x
@put:   ldy #0
        lda e_f
        sta (ip),y
        iny
        lda e_f+1
        sta (ip),y
        lda v_t,x               ; the gate, until the decay
        cmp v_off,x
        lda e_w
        bcs :+
        ora #1
:       ldy #4
        sta (ip),y
        rts

; vrest: voice X silent, its envelope ready
vrest:  lda v_sl,x
        sta ip
        lda v_sh,x
        sta ip+1
        lda #0
        sta v_rem,x
        ldy #4
        sta (ip),y
        iny
        sta (ip),y
        iny
        sta (ip),y
        rts

; rest_set: the drums in A (a bit each, 7 the first... 0): theirs
rest_set:
        sta e_m
        ldx #7
@d:     asl e_m
        bcc @n
        stx e_d
        jsr vm_of
        lda #4
        sta e_l
@l:     ldy e_y
        lda vm_tab,y
        cmp nv
        bcs @e
        tax
        jsr vrest
        inc e_y
        dec e_l
        bne @l
@e:     ldx e_d
@n:     dex
        bpl @d
        rts
; vm_of: e_y: drum X's voices in vm_tab
vm_of:  txa
        asl a
        asl a
        adc vm_o
        sta e_y
        rts

; hit: drum X (kept) sounds: A 1 a hit, 2 an accent, 3 a roll's
hit:    stx e_d
        sta e_a
        inc fl_n,x              ; (the screen: its name lit)
        txa
        asl a
        asl a
        asl a
        asl a
        adc #<kit
        sta zt
        lda #>kit
        adc #0
        sta zt+1
        ldy #P_LEVEL            ; its loudness: all of it an accent's
        lda (zt),y
        ldy e_a
        cpy #2
        beq :+
        sta e_t
        lsr a
        lsr a
        eor #$FF
        sec
        adc e_t
:       asl a
        asl a
        asl a
        asl a
        sta e_lv
        ldy #P_DEC              ; what it has: 1 a tone, 2 noise, 0 both
        lda (zt),y
        beq @nt
        ldy #P_HISS
        lda (zt),y
        beq :+
        lda #0
        .byte $2C
:       lda #1
        .byte $2C
@nt:    lda #2
        sta e_r
        ldy #P_PITCH            ; the pitch
        lda (zt),y
        ldx #6
        sec
:       sbc #12
        bcc :+
        dex
        bpl :-
        ldx #0                  ; (no higher than C-7)
        lda #<-2                ; (carry set)
:       adc #12
        tay
        lda oct_l,y
        sta e_p
        lda oct_h,y
        cpx #0
        beq @p0
:       lsr a
        ror e_p
        dex
        bne :-
@p0:    sta e_p+1
        lda #0                  ; the bend: quarters of it
        sta e_b
        sta e_b+1
        lda e_p+1
        lsr a
        sta e_f+1
        lda e_p
        ror a
        lsr e_f+1
        ror a
        sta e_f
        ldy #P_BEND
        lda (zt),y
        tax
        beq @b0
:       clc
        lda e_b
        adc e_f
        sta e_b
        lda e_b+1
        adc e_f+1
        sta e_b+1
        dex
        bne :-
@b0:    ldx e_d                 ; its voices
        jsr vm_of
        ldx #0
        tay
:       lda vm_tab,y
        cmp nv
        bcs :+
        iny
        inx
        cpx #4
        bne :-
:       stx e_n
        ldy #P_FAT
        lda (zt),y
        sta e_c
        lda #0
        sta e_l
        lda e_r
        bne @one
        ldx e_n                 ; both: on one voice, or one each
        dex
        beq @go
        inc e_r
        jsr vstart              ; (the tone; then the noise)
        inc e_r
        jsr vstart
        dec e_r
        dec e_n
        dec e_n
        jmp @more
@one:
@go:    jsr vstart
        dec e_n
@more:  lda e_c                 ; more of it, out of tune
        beq @r
        dec e_c
        lda e_n
        beq @r
        dec e_n
        inc e_l
        jsr vstart
        jmp @more
@r:     ldx e_d
        rts

; vstart: the drum's next voice: e_r what it does, e_l 0 in tune, 1 higher,
; 2 lower, 3 an octave higher
vstart: ldy e_y
        inc e_y
        ldx vm_tab,y
        ldy #P_NOISE
        lda (zt),y
        tay
        lda nf_t,y
        sta v_nh,x
        lda e_p
        sta v_lo,x
        lda e_p+1
        sta v_hi,x
        lda e_b
        sta v_bl,x
        lda e_b+1
        sta v_bh,x
        ldy e_l
        beq @tn
        cpy #3
        beq @oct
        lda e_p+1               ; DETUNE x its 256th
        sta m1
        ldy #P_DET
        lda (zt),y
        jsr mul4                ; (prod: 16 bits)
        ldy e_l
        dey
        bne @dn
        clc
        lda v_lo,x
        adc prod
        sta v_lo,x
        lda v_hi,x
        adc prod+1
        sta v_hi,x
        lda v_nh,x              ; (noise: a 16th)
        lsr a
        lsr a
        lsr a
        lsr a
        adc v_nh,x
        bcs @tn
        sta v_nh,x
        jmp @tn
@dn:    sec
        lda v_lo,x
        sbc prod
        sta v_lo,x
        lda v_hi,x
        sbc prod+1
        sta v_hi,x
        lda v_nh,x
        lsr a
        lsr a
        lsr a
        eor #$FF
        sec
        adc v_nh,x
        sta v_nh,x
        jmp @tn
@oct:   asl v_lo,x
        rol v_hi,x
        bcc @tn
        ror v_hi,x
@tn:    ldy #P_WAVE
        lda (zt),y
        sta v_wv,x
        sta e_t
        iny
        ldy #P_DROP
        lda (zt),y
        clc
        adc #1
        sta v_k,x
        ldy #P_SNAP
        lda (zt),y
        clc
        adc #1
        sta v_snp,x
        adc #TONE_T
        sta v_ton,x
        ldy #P_CLAPS            ; the claps: three ticks each
        lda (zt),y
        sta e_f
        asl a
        adc e_f
        sta e_f
        beq :+
        adc #1
:       sta v_clp,x
        lda #1
        sta v_c3,x
        ldy #P_HOLD
        lda (zt),y
        asl a
        adc #2
        adc e_f
        sta v_off,x
        lda e_r
        sta v_role,x
        bne :+
        ldy #P_HISS             ; both on one: the longer decay
        lda (zt),y
        ldy #P_DEC
        cmp (zt),y
        bcs @d
        lda (zt),y
        bcc @d
:       cmp #1
        beq :+
        lda #0                  ; (v_ton: a noise voice has no tone)
        sta v_ton,x
        ldy #P_HISS
        .byte $2C
:       ldy #P_DEC
        lda (zt),y
@d:     tay
        ora e_lv
        sta e_f
        lda v_off,x
        lsr a
        lsr a
        clc
        adc rem_t,y
        bcc :+
        lda #$FF
:       sta v_rem,x
        lda v_sl,x              ; the SID: silent, its envelope, the gate
        sta ip
        lda v_sh,x
        sta ip+1
        lda #0
        sta v_t,x
        sta v_st,x
        ldy #4
        sta (ip),y
        iny
        sta (ip),y
        iny
        lda e_f
        sta (ip),y
        ldy #2
        lda #0
        sta (ip),y
        iny
        ldx e_t
        lda pw_t,x
        sta (ip),y
        iny
        lda #1
        sta (ip),y
        rts

; mul4: prod = m1 x A (0-15); X kept
mul4:   asl a
        asl a
        asl a
        asl a
        sta e_f
        lda #0
        sta prod+1
        ldy #4
@b:     asl a
        rol prod+1
        asl e_f
        bcc :+
        clc
        adc m1
        bcc :+
        inc prod+1
:       dey
        bne @b
        sta prod
        rts

; ---------------------------------------------------------------------------
; The steps

; step: what is next sounds; then the one after it
step:   lda #0
        sta rested
        sta rl_r
        sta rolls
        lda npos
        sta cur_s
        lda npl
        sta cur_p
        lda nsi
        sta cur_si
        ldx #7                  ; (the kick last: it takes the voice)
@h:     lda nx,x
        beq @n
        cmp #3
        bne :+
        lda bit_t,x
        ora rolls
        sta rolls
        lda #3
:       jsr hit
@n:     dex
        bpl @h
        lda npos                ; the times of this step: swung
        jsr times
        inc npos
; fetch: nx: the steps at npos (past the pattern's end: the next one's
; first)
fetch:  jsr pl_ptr
        ldy #PT_LEN
        lda npos
        cmp (pp),y
        bcc :+
        lda #0
        sta npos
        inc nsi
        jsr pl_get
        jsr pl_ptr
:       lda #0
        sta nx_m
        ldx #7
@d:     lda npos
        lsr a
        lsr a
        ora x8_t,x
        tay
        lda (pp),y
        sta e_t
        lda npos
        and #3
        tay
        lda e_t
        cpy #0
        beq :++
:       lsr a
        lsr a
        dey
        bne :-
:       and #3
        ldy luck
        beq :+
        jsr lucky
:       tay
        beq @z
        sta e_t
        lda mutes
        and bit_t,x
        bne @m
        lda bit_t,x
        ora nx_m
        sta nx_m
        lda e_t
        bne @z
@m:     lda #0
@z:     sta nx,x
        dex
        bpl @d
        rts
pl_ptr: ldx npl
        lda pat_lo,x
        sta pp
        lda pat_hi,x
        sta pp+1
        rts
; pl_get: npl: the pattern that plays next: the one shown, or the song's
pl_get: lda mode
        beq @pat
        ldx nsi
        cpx #NSONG
        bcs @z
        lda song,x
        bne @got
@z:     ldx #0
        stx nsi
        lda song
        beq @pat
@got:   sec
        sbc #1
        sta npl
        rts
@pat:   lda pat
        sta npl
        rts

; times: step A's length, and the places in it, from the tempo and swing
times:  lsr a
        ldy swing
        ldx npl
        php
        lda pat_lo,x
        sta pp
        lda pat_hi,x
        sta pp+1
        tya
        pha
        ldy #PT_MTR
        lda (pp),y
        tax
        lda mt_spq,x
        sta e_q
        pla
        tay
        lda e_q
        cmp #4
        beq :+
        ldy #0                  ; (triplets swing already)
:       plp
        bcs @odd
        lda #<A_STEP
        adc sw_l,y
        sta t_len
        lda #>A_STEP
        adc sw_h,y
        jmp :+
@odd:   lda #<A_STEP
        sbc sw_l,y
        sta t_len
        lda #>A_STEP
        sbc sw_h,y
:       sta t_len+1
        ldy tempo               ; a tick's part: tempo x steps a quarter
        lda #0
        sta inc_t+1
        tya
        ldx e_q
        cpx #3
        bne :+
        asl a
        rol inc_t+1
        sty inc_t
        clc
        adc inc_t
        sta inc_t
        bcc @i
        inc inc_t+1
        bcs @i
:       asl a
        rol inc_t+1
        asl a
        rol inc_t+1
        sta inc_t
@i:     sec                     ; 7 of them before the end the rest begins
        lda inc_t               ;  (8 - 1)
        sta e_f
        lda inc_t+1
        sta e_f+1
        ldx #3
:       asl e_f
        rol e_f+1
        dex
        bne :-
        sec
        lda e_f
        sbc inc_t
        sta e_f
        lda e_f+1
        sbc inc_t+1
        sta e_f+1
        sec
        lda t_len
        sbc e_f
        sta t_rs
        lda t_len+1
        sbc e_f+1
        sta t_rs+1
        lda t_len+1             ; half of it, and that less 7 too
        lsr a
        sta t_hh+1
        lda t_len
        ror a
        sta t_hh
        sec
        sbc e_f
        sta t_hr
        lda t_hh+1
        sbc e_f+1
        bcs :+
        lda #$FF                ; (too soon: no rest)
:       sta t_hr+1
        rts

; play_on: from the first step (interrupts off: the caller's); play_off
play_on:
        lda #0
        sta npos
        sta nsi
        sta rolls
        sta cur_s
        jsr pl_get
        jsr fetch
        lda #0
        jsr times
        lda t_rs                ; the first step when its voices have rested
        sta acc
        lda t_rs+1
        sta acc+1
        lda #0
        sta rested
        lda #1
        sta on
        rts
play_off:
        lda #0
        sta on
; all_off: every voice silent
all_off:
        ldx nv
        dex
:       jsr vrest
        dex
        bpl :-
        rts

; snd_init: the voices of the SIDs found, their volume
snd_init:
        ldx #0                  ; X the voice, Y its SID
        ldy #0
@s:     lda sid_lo,y
        sta ip
        lda sid_hi,y
        sta ip+1
        tya
        pha
        ldy #$18
        lda #0
:       sta (ip),y
        dey
        bpl :-
        ldy #$18
        lda #$0F
        sta (ip),y
        ldy #3
@v:     lda ip
        sta v_sl,x
        clc
        adc #7
        sta ip
        lda ip+1
        sta v_sh,x
        lda #0
        sta v_rem,x
        inx
        dey
        bne @v
        pla
        tay
        iny
        cpy nsid
        bcc @s
        stx nv
        ldy #0                  ; which map: 3, 6, 9 and 12, more voices
        cpx #6
        bcc :+
        ldy #32
        cpx #9
        bcc :+
        ldy #64
        cpx #15
        bcc :+
        ldy #96
:       sty vm_o
        rts

        .pushseg
        .segment "RODATA"
bit_t:  .byte 1, 2, 4, 8, 16, 32, 64, 128
x8_t:   .byte 0, 8, 16, 24, 32, 40, 48, 56
wv_c:   .byte $10, $20, $40, $40, $40
pw_t:   .byte 8, 8, 8, 2, 8
nf_t:   .byte 4, 8, 12, 18, 26, 36, 48, 60, 76, 94, 114, 138, 164, 194, 224, 255
rem_t:  .byte 2, 3, 4, 5, 7, 10, 12, 14, 17, 40, 77, 122, 152   ; fiftieths
sw_l:   .lobytes 0, 960, 1920, 2880, 4000, 5040
sw_h:   .hibytes 0, 960, 1920, 2880, 4000, 5040
sw_n:   .byte 50, 54, 58, 62, 67, 71    ; %
; C-6 to B-6 (985248 Hz; NTSC: 2/3 of a semitone higher)
oct_v   = 0
.define OCT6 17820, 18880, 20003, 21192, 22452, 23787, 25202, 26700, 28288, 29970, 31752, 33640
oct_l:  .lobytes OCT6
oct_h:  .hibytes OCT6
; the drums' voices, four each at most ($FF: no more), by the voices there are
vm_tab: .byte 0, 255, 255, 255,  1, 255, 255, 255,  2, 255, 255, 255,  2, 255, 255, 255
        .byte 1, 255, 255, 255,  0, 255, 255, 255,  1, 255, 255, 255,  2, 255, 255, 255
        .byte 0, 3, 255, 255,  1, 4, 255, 255,  5, 255, 255, 255,  5, 255, 255, 255
        .byte 4, 2, 255, 255,  3, 255, 255, 255,  2, 255, 255, 255,  2, 255, 255, 255
        .byte 0, 6, 255, 255,  1, 7, 255, 255,  2, 8, 255, 255,  2, 8, 255, 255
        .byte 3, 9, 255, 255,  4, 10, 255, 255,  5, 11, 255, 255,  5, 11, 255, 255
        .byte 0, 7, 14, 21,  1, 8, 15, 22,  2, 9, 16, 23,  2, 9, 16, 23
        .byte 3, 10, 17, 255,  4, 11, 18, 255,  5, 12, 19, 255,  6, 13, 20, 255
        .segment "BSS"
on:     .res 1                  ; 1: it plays
mode:   .res 1                  ; 0 the pattern shown, 1 the song
pat:    .res 1                  ; the pattern shown
npl:    .res 1                  ; the next step: its pattern, its place, the
npos:   .res 1                  ;  song's
nsi:    .res 1
cur_p:  .res 1                  ; the step that sounds
cur_s:  .res 1
cur_si: .res 1
nx:     .res 8                  ; what each pad does next
nx_m:   .res 1
rolls:  .res 1
rl_r:   .res 1
rested: .res 1
acc:    .res 2
inc_t:  .res 2
t_len:  .res 2
t_rs:   .res 2
t_hh:   .res 2
t_hr:   .res 2
nv:     .res 1
vm_o:   .res 1
fl_n:   .res 8                  ; counts each pad's hits
e_a:    .res 1
e_b:    .res 2
e_c:    .res 1
e_d:    .res 1
e_f:    .res 2
e_l:    .res 1
e_lv:   .res 1
e_m:    .res 1
e_n:    .res 1
e_p:    .res 2
e_q:    .res 1
e_r:    .res 1
e_t:    .res 1
e_w:    .res 1
e_y:    .res 1
m1:     .res 1
prod:   .res 2
v_sl:   .res MAXV
v_sh:   .res MAXV
v_rem:  .res MAXV               ; fiftieths until it rests (0: it does)
v_st:   .res MAXV               ; 1: nothing changes any more
v_t:    .res MAXV               ; its ticks so far
v_role: .res MAXV               ; 0 a tone then noise, 1 a tone, 2 noise
v_wv:   .res MAXV
v_lo:   .res MAXV
v_hi:   .res MAXV
v_bl:   .res MAXV
v_bh:   .res MAXV
v_k:    .res MAXV
v_nh:   .res MAXV
v_snp:  .res MAXV
v_ton:  .res MAXV
v_clp:  .res MAXV
v_c3:   .res MAXV
v_off:  .res MAXV
        .popseg
