; ===========================================================================
; drumrnd.inc - DRUM's chance (docs/DRUM.md): new beats, a beat altered, new
; kits, LUCK. A beat is not noise: each drum plays the part of its idea (a
; kick, a snare, a hat ...), one of four ways, by how strong a step is in
; the meter; the bars after the first repeat it, with a few steps thrown
; again.
; ===========================================================================

R_HAT    = 2
RL_N     = 5                    ; the kinds of step: the bar's first, a strong
                                ;  beat, a weak one (2, 4), a half, the rest

; k_beat: B: a new beat in the pattern shown; k_beat1: SHIFT + B: the pad's
; row only
k_beat: jsr rnd_set
        lda #7
        sta g_i
:       lda g_i
        sta trk
        jsr row_new
        dec g_i
        bpl :-
        lda g_trk
        sta trk
        ldy #PT_NAME            ; it is not ROCK any more
        ldx #0
:       lda txt_rnd,x
        sta (lp),y
        iny
        inx
        cpx #12
        bne :-
        beq rnd_end
k_beat1:
        jsr rnd_set
        lda #20                 ; (not an empty one)
        sta g_i
:       jsr row_new
        jsr row_any
        bne rnd_end
        dec g_i
        bne :-
rnd_end:
        jsr touched
        jmp pat_new

; k_alter: A: a few steps changed; k_alter1: SHIFT + A: in the pad's row.
; Where a drum has nothing it stays so, and the bar's first beat stays.
k_alter:
        ldx #0
        lda #4
        bne :+
k_alter1:
        ldx #1
        lda #2
:       stx g_all
        sta g_n
        jsr rnd_set
        lda #0
        sta g_i                 ; (so many tries)
@n:     dec g_i
        beq @done
        lda g_all
        bne @one
        jsr random
        and #7
        sta trk
@one:   jsr row_any
        beq @n
        jsr random
        and #31
        cmp g_len
        bcs @n
        sta g_s
        jsr row_part
        ldx g_s
        jsr cell_get
        beq @add
        sta g_p
        ldx g_s
        lda cls,x
        beq @n
        jsr random
        cmp #140
        lda #0                  ; gone, or louder, or softer
        bcc @put
        ldx g_p
        inx
        txa
        cpx #2
        beq @put
        lda #1
        bne @put
@add:   jsr throw
        beq @n
@put:   ldx g_s
        jsr cell_put
        dec g_n
        bne @n
@done:  lda g_trk
        sta trk
        jmp rnd_end

; k_kit: SHIFT + N: eight new drums, each of its old one's kind (a kick
; stays a kick); k_kit_v: SHIFT + V: all eight a little different
k_kit:  lda #1
        .byte $2C
k_kit_v:
        lda #0
        sta g_all
        jsr keep_snd
        lda trk
        sta g_trk
        lda #7
        sta trk
@d:     lda g_all
        bne @new
        jsr vary_one
        jmp @n
@new:   jsr trk_at
        ldy kit,x
        lda role_t,y
        sta g_r
:       jsr random
        and #15
        tay
        lda role_t,y
        cmp g_r
        bne :-
        tya
        sta kit,x
        jsr new_one
@n:     dec trk
        bpl @d
        lda g_trk
        sta trk
        jmp snd_done

; k_luck: L: how much changes by itself while it plays, 0-3
k_luck: ldx luck
        inx
        txa
        and #3
        sta luck
        jsr touched
        jmp draw_modes

; rnd_set: the pattern kept for U; lp, its length and bar; cls: each step's
; kind; trk kept in g_trk
rnd_set:
        jsr keep_pat
        jsr grid_set
        lda trk
        sta g_trk
        ldx #0
        stx g_w
@s:     lda g_w
        bne :+
        sta g_b                 ; (a bar: the beats from 0)
:       lsr a
        lsr a
        lsr a
        ora g_bt
        tay
        lda mt_bt,y
        sta g_p
        lda g_w
        and #7
        tay
        lda bit_t,y
        and g_p
        beq @no
        lda #0
        sta g_d
        lda g_w
        beq @put                ; (0: the bar's first)
        inc g_b
        lda g_b
        and #1
        clc
        adc #1                  ; 1 strong, 2 weak
        bne @put
@no:    inc g_d
        lda g_d
        lsr a
        lda #3
        adc #0
@put:   sta cls,x
        inc g_w
        lda g_w
        cmp g_bar
        bcc :+
        lda #0
        sta g_w
:       inx
        cpx #32
        bne @s
        rts

; row_part: g_r the part of the pad trk's drum, g_v one way to play it (its
; place in part_t)
row_part:
        jsr trk_at
        ldy kit,x
        lda role_t,y
        sta g_r
        asl a
        asl a
        sta g_v
        jsr random
        and #3
        ora g_v                 ; x 5
        sta g_v
        asl a
        asl a
        adc g_v
        sta g_v
        rts

; row_new: the row trk anew
row_new:
        jsr row_part
        lda #0
        sta g_s
@s:     lda g_s
        cmp g_len
        lda #0
        bcs @put
        lda g_s
        cmp g_bar
        bcc @t
        jsr random              ; the bar before again, or not
        cmp #26
        bcc @t
        lda g_s
        sbc g_bar               ; (carry set)
        tax
        jsr cell_get
        jmp @put
@t:     jsr throw
@put:   ldx g_s
        jsr cell_put
        inc g_s
        lda g_s
        cmp #32
        bne @s
        rts

; throw: A (and Z): what step g_s gets, by g_r and g_v
throw:  ldx g_s
        lda cls,x
        sta g_d
        clc
        adc g_v
        tay
        lda part_t,y
        beq @r
        sta g_p
        jsr random
        cmp g_p
        beq :+
        bcs @no
:       jsr random
        ldy g_d
        cpy #3
        bcs @off
        ldy g_r
        cmp acc_t,y
        lda #1
        bcs @r
        lda #2
@r:     rts
@off:   ldy g_r                 ; off the beat: soft; a hat now and then rolls
        cpy #R_HAT
        bne @soft
        cmp #10
        bcs @soft
        lda #3
        rts
@soft:  lda #1
        rts
@no:    lda #0
        rts

; row_any: Z: nothing in the row trk
row_any:
        lda trk
        asl a
        asl a
        asl a
        tay
        ldx #8
        lda #0
:       ora (lp),y
        iny
        dex
        bne :-
        tax
        rts

; lucky: (the tick's) what LUCK makes of A, what pad X does next: a soft hit
; may be left out or roll, an empty step off the beat may get one where the
; drum plays at all; an accent stays. Y lost.
lucky:  cmp #2
        bcs @r
        sta lk_a
        lda lk_r                ; (chance of its own: random is the main loop's)
        asl a
        bcc :+
        eor #$1D
:       sta lk_r
        eor VIC_RASTER
        ldy lk_a
        beq @e
        ldy luck
        cmp lk_out-1,y
        bcc @no
        cmp #252
        lda #1
        bcc @r
        lda #3
@r:     rts
@e:     ldy luck
        cmp lk_in-1,y
        bcs @no
        lda npos
        lsr a
        bcc @no
        lda #8
        sta lk_a
        ldy x8_t,x
        lda #0
:       ora (pp),y
        iny
        dec lk_a
        bne :-
        cmp #1
        lda #0
        rol a
        rts
@no:    lda #0
        rts

        .segment "RODATA"
; the ideas' parts (tools/drum_tab.py, IDEAS): kick, snare, hat, open hat,
; percussion, bell, clap
role_t: .byte 0, 0, 0, 1, 1, 2, 3, 6, 4, 4, 4, 5, 5, 2, 4, 4
        .assert * - role_t = NIDEA, error, "role_t"
; a hit in 256, for the five kinds of step; four ways each
part_t: .byte 255, 200, 10, 60, 30,  255, 255, 255, 8, 8
        .byte 255, 60, 20, 110, 40,  255, 150, 0, 90, 60
        .byte 0, 0, 255, 0, 25,  0, 0, 255, 20, 45
        .byte 0, 20, 255, 0, 10,  0, 255, 30, 10, 30
        .byte 255, 255, 255, 255, 15,  255, 255, 255, 255, 230
        .byte 200, 200, 200, 255, 120,  255, 255, 255, 90, 10
        .byte 0, 0, 0, 235, 0,  0, 0, 0, 40, 10
        .byte 0, 0, 0, 0, 0,  0, 0, 0, 70, 0
        .byte 0, 0, 0, 0, 0,  0, 30, 20, 70, 70
        .byte 30, 60, 10, 110, 30,  10, 20, 90, 30, 80
        .byte 0, 0, 0, 0, 0,  160, 0, 0, 0, 0
        .byte 200, 150, 150, 60, 30,  0, 0, 0, 0, 0
        .byte 0, 0, 0, 0, 0,  0, 0, 230, 0, 10
        .byte 0, 0, 0, 20, 20,  0, 0, 0, 0, 0
        .assert * - part_t = 7*4*RL_N, error, "part_t"
acc_t:  .byte 200, 220, 50, 40, 90, 130, 150   ; an accent on the beat
lk_out: .byte 20, 45, 85        ; LUCK 1-3: a hit left out, one put in
lk_in:  .byte 8, 20, 42
txt_rnd: .byte "RANDOM      "

        .segment "BSS"
cls:    .res 32
g_trk:  .res 1
g_all:  .res 1
g_i:    .res 1
g_n:    .res 1
g_s:    .res 1
g_r:    .res 1
g_v:    .res 1
g_p:    .res 1
g_d:    .res 1
g_w:    .res 1
g_b:    .res 1
lk_a:   .res 1
lk_r:   .res 1
        .segment "HICODE"
