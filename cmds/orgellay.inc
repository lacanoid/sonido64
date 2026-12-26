; ===========================================================================
; orgellay.inc - ORGEL's layouts on the C64's own four rows of keys
; (docs/ORGEL.md, Step 4 as built): BASSES, JANKO, HARMONY
;
; The keys (gk_): 43, the number row first; each its place in the matrix,
; its row and column. lay_grid gives them their notes (pl_note, pl_man,
; pl_cpl) and what they play (pl_typ: 0 the note, 1-4 a chord on it, 5 a
; bass); cho_dn plays a chord's other two notes. The picture: a cap a key
; with its note, the key's letter under it. tools/layouts.py: the same
; tables, and the phantom keys of their chords.
; ===========================================================================

TY_MAJ   = 1
TY_MIN   = 2
TY_7     = 3
TY_DIM   = 4                    ; (7TH with the right SHIFT)
TY_BASS  = 5                    ; (with it: the third above)
G_TOP    = KB_TOP               ; the picture's first row of the screen
G_LAB    = 36                   ; BASSES: the rows' names

        .segment "HICODE"
; lay_grid: (changed) the keys' notes
lay_grid:
        ldx #NGK-1
@k:     lda gk_col,x
        sta c_s
        ldy gk_row,x
        lda cur+S_LAY
        cmp #LAY_BAS
        beq @bas
        cmp #LAY_JAN
        bne :+
        lda m_z+1               ; JANKO: whole tones, a row a semitone down
        clc                     ;  from the one below it at its left
        adc g_jst,y
        ldy #2
        bne @step
:       lda m_z+1               ; HARMONY: fifths, a third down
        clc
        adc g_hst,y
        ldy #7
@step:  sty c_m
        ldy c_s
        beq :++
:       clc
        adc c_m
        dey
        bne :-
:       jsr g_rng
        bcs @n
        ldy gk_place,x
        sta pl_note,y
        sta c_t
        lda #1
        sta pl_man,y
        jsr g_cpl               ; COUPLE: the second sound too
        bcc @n
        lda c_t
        sec
        sbc m_z+1
        clc
        adc m_z
        jsr g_rng
        bcs @n
        sta pl_cpl,y
@n:     dex
        bpl @k
        rts
@bas:   lda c_s                 ; BASSES: ten columns in fifths
        cmp #10
        bcs @n
        adc cur+S_SPLIT
        stx c_t
        tax
        lda g_fif,x
        sta c_s
        ldx c_t
        lda g_typ,y
        ldy gk_place,x
        sta pl_typ,y
        cmp #TY_BASS
        beq @bn
        jsr g_win               ; a chord's root, in the octave from G
        sta pl_note,y
        lda #1
        sta pl_man,y
        bne @n
@bn:    lda c_s
        clc
        adc m_z
        sta pl_note,y
        lda #0
        sta pl_man,y
        jsr g_cpl
        bcc @n
        jsr g_win
        sta pl_cpl,y
        jmp @n

; g_cpl: carry set: COUPLE is on; g_rng: carry set: note A out of range
g_cpl:  lda cur+S_FLAGS
        and #FL_COUPLE
        cmp #1
        rts
g_rng:  cmp #12
        bcc :+
        cmp #120
        rts
:       sec
        rts
; g_win: c_s (0-11) as a note of the chords' octave, G to F#
g_win:  lda c_s
        clc
        adc m_z+1
; g_wrap: note A above it: an octave down
g_wrap: sta g_tmp
        lda m_z+1
        clc
        adc #6
        cmp g_tmp
        lda g_tmp
        bcs :+
        sbc #11                 ; (carry clear: 12)
:       cmp #12
        bcs :+
        adc #12
:       rts

; g_shift: (key_dn, the tick) key X's note, A: a bass with the right SHIFT:
; its counter-bass; X kept
g_shift:
        lda pl_typ,x
        cmp #TY_BASS
        bne @p
        lda mat+KM_RSHIFT/8
        and #$10
        beq @p
        lda pl_note,x
        clc
        adc #4
        sta g_tmp
        sec
        sbc m_z
        cmp #12
        lda g_tmp
        bcc :+
        sbc #12
:       rts
@p:     lda pl_note,x
        rts

; cho_dn: (key_dn, its root sounding) the other two notes of key p_k's
; chord; cho_up: (key_up) let go
cho_dn:  ldx p_k
        lda #$FF
        sta pl_s3,x
        ldy pl_typ,x
        beq @r
        cpy #TY_BASS
        bcs @r
        bit q_tk                ; (the sequencer took the key)
        bmi @r
        cpy #TY_7
        bne :+
        lda mat+KM_RSHIFT/8
        and #$10
        beq :+
        iny
:       lda g_iv1-1,y
        pha
        lda g_iv2-1,y
        clc
        adc pl_note,x
        jsr g_wrap
        sta pl_s3,x
        pla
        clc
        adc pl_note,x
        jsr g_wrap
        sta pl_s2,x
        lda pl_sm,x
        ora #$20
        sta pl_sm,x
        and #1
        tay
        lda pl_s2,x
        jsr key_on2
        ldx p_k
        lda pl_sm,x
        and #1
        tay
        lda pl_s3,x
        jmp key_on2
@r:     rts
cho_up:  lda pl_s2,x
        jsr @off
        ldx p_k
        lda pl_s3,x
@off:   pha
        lda #$FF
        sta pl_s2,x
        lda pl_sm,x
        and #1
        tay
        lda pl_sm,x
        asl a                   ; (bit 7: the arpeggiator's)
        pla
        jmp key_off

; nc_ix: the keys on note A of channel Y: X its place in nc_a (carry set:
; coupled, in nc_b); A, Y kept. Two keys may play one note: it ends with
; the last
nc_ix:  sta nc_t
        tya
        lsr a
        lda nc_t
        bcc :+
        ora #$80
:       tax
        lda nc_t
        cpy #2
        rts
; nc_clr: none
nc_clr: ldx #0
        txa
:       sta nc_a,x
        sta nc_b,x
        inx
        bne :-
        rts

; ---------------------------------------------------------------------------
; The picture

; is_grid: carry set: a layout of these
is_grid:
        lda cur+S_LAY
        cmp #LAY_BAS
        rts

; g_last: the picture's last row, below the pianos', blank; the staff off
; where it is not
g_last: jsr st_off
        ldx #G_TOP+7
        ldy #0
        jsr at
        ldy #39
:       lda #CH_BLOCK
        sta (dp),y
        lda #COL_PAPER
        sta (ep),y
        dey
        bpl :-
        rts

; pic_draw: the keys' picture: the pianos, or the C64's keys
pic_draw:
        jsr is_grid
        bcs :+
        jmp kb_draw
:       jsr kb_hide             ; (its rows blank)
        jsr g_last

; grid_draw: drawn whole
grid_draw:
        ldx #NGK-1
@k:     stx g_x
        lda #$FF                ; (drawn by grid_held)
        sta g_st,x
        jsr g_at                ; the key's letter under its cap
        bcs @n
        ldx d_row
        inx
        jsr at
        ldx g_x
        lda gk_let,x
        jsr putc
@n:     ldx g_x
        dex
        bpl @k
        lda #$FF
        sta g_sh

; grid_held: (once a frame) the caps whose state changed: 1 held, 2 their
; note sounds (the pedal, the arpeggiator, the sequencer, a key beside)
grid_held:
        ldx #127
        lda #0
:       sta g_nst,x
        dex
        bpl :-
        ldx vlast
@v:     lda v_state,x
        cmp #1
        bne @vn
        lda v_lay,x
        bne @vn
        lda cur+S_LAY           ; (BASSES: the basses', else the upper's)
        cmp #LAY_BAS
        beq :+
        lda #1
        .byte $2C
:       lda #0
        eor v_ch,x
        lsr a
        bcs @vn
        ldy v_key,x
        lda #2
        sta g_nst,y
@vn:    dex
        bpl @v
        ldx #NGK-1
@k:     stx g_x
        ldy gk_place,x
        lda pl_sn,y
        cmp #$FF
        beq :+
        lda #1
        bne @st
:       lda pl_typ,y            ; (a chord: held only)
        beq :+
        cmp #TY_BASS
        lda #0
        bcc @st
:       lda pl_note,y
        cmp #$FF
        beq @n
        tay
        lda g_nst,y
@st:    cmp g_st,x
        beq @n
        sta g_st,x
        jsr g_cap
@n:     ldx g_x
        dex
        bpl @k
        lda cur+S_LAY           ; BASSES: the rows' names, as the right
        cmp #LAY_BAS            ;  SHIFT has them
        bne @r
        lda mat+KM_RSHIFT/8
        and #$10
        cmp g_sh
        beq @r
        sta g_sh
        ldy #3
@l:     sty g_x
        tya
        ldx g_sh
        beq :+
        ora #4
:       sta d_i
        tya
        asl a
        adc #G_TOP
        tax
        ldy #G_LAB
        jsr at
        ldy d_i
        ldx g_lab,y
        ldy #3
:       lda g_labt,x
        jsr putc
        inx
        dey
        bne :-
        ldy g_x
        dey
        bpl @l
@r:     rts

; g_at: the cap of key X: d_row its row, Y its column; carry set: no key
; of this layout
g_at:   ldy gk_place,x
        lda pl_note,y
        cmp #$FF
        beq @r                  ; (carry set)
        lda gk_col,x
        sta g_tm2
        asl a
        adc g_tm2
        ldy gk_row,x
        adc g_x0,y
        pha
        tya
        asl a
        adc #G_TOP
        sta d_row
        pla
        tay
        clc
@r:     rts

; g_cap: key g_x's cap: its note, coloured by its state g_st
g_cap:  jsr g_at
        bcs @r
        ldx d_row
        jsr at
        ldx g_x
        ldy gk_place,x
        lda pl_note,y
        ldy #$FF                ; (0-11)
        sec
:       sbc #12
        bcs :-
        adc #12
        tay
        lda g_st,x
        tax
        lda g_col,x
        cpx #0
        bne @c
        cpy #0                  ; BASSES: C marked, as an accordion's is;
        beq @cc                 ;  else the black keys
        ldx cur+S_LAY
        cpx #LAY_BAS
        beq @c
        ldx g_blk,y
        beq @c
        bne @dk
@cc:    ldx cur+S_LAY
        cpx #LAY_BAS
        bne @c
@dk:    lda #COL_FRAME
@c:     sty g_tm2
        ldy #0
        sta (ep),y
        iny
        sta (ep),y
        lda g_tm2
        asl a
        tay
        lda g_nam,y
        jsr putc
        iny
        lda g_nam,y
        jmp putc
@r:     rts

; g_hit: the key the pointer is on: A its place in the matrix; carry set:
; none
g_hit:  ldx #NGK-1
@k:     stx g_x
        jsr g_at
        bcs @n
        sty g_tm2
        lda mc_row              ; (the cap, the letter under it)
        sec
        sbc d_row
        cmp #2
        bcs @n
        lda mc_col
        sec
        sbc g_tm2
        cmp #2
        bcs @n
        ldx g_x
        lda gk_place,x
        clc
        rts
@n:     ldx g_x
        dex
        bpl @k
        sec
        rts

        .pushseg
        .segment "RODATA"
gk_place:
        .byte 56, 59, 8, 11, 16, 19, 24, 27, 32, 35             ; 1-0
        .byte 62, 9, 14, 17, 22, 25, 30, 33, 38, 41, 46, 49     ; Q-*
        .byte 10, 13, 18, 21, 26, 29, 34, 37, 42, 45, 50        ; A-;
        .byte 12, 23, 20, 31, 28, 39, 36, 47, 44, 55            ; Z-/
NGK = * - gk_place
gk_let: .byte "1234567890QWERTYUIOP", $C0, "*ASDFGHJKL:;ZXCVBNM,./"
        .assert * - gk_let = NGK, error, "gk_let: a letter a key"
gk_row: .res 10, 0
        .res 12, 1
        .res 11, 2
        .res 10, 3
gk_col: .byte 0, 1, 2, 3, 4, 5, 6, 7, 8, 9
        .byte 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11
        .byte 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10
        .byte 0, 1, 2, 3, 4, 5, 6, 7, 8, 9
g_x0:   .byte 1, 3, 4, 6                ; each row's first column
g_jst:  .byte <-3, <-2, <-1, 0          ; each row's first note: JANKO,
g_hst:  .byte <-9, <-6, <-3, 0          ;  HARMONY
g_typ:  .byte TY_7, TY_MIN, TY_MAJ, TY_BASS
g_fif:  .repeat 21, i                   ; the fifths from Ab
        .byte (8+7*i) .mod 12
        .endrep
g_iv1:  .byte 4, 3, 4, 3                ; the chords' other notes: major,
g_iv2:  .byte 7, 7, 10, 6               ;  minor, seventh, diminished
g_nam:  .byte "C C#D D#E F F#G G#A A#B "
g_blk:  .byte 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 1, 0
g_col:  .byte COL_BTN, COL_SEL, COL_ON
g_lab:  .byte 0, 3, 6, 9, 12, 3, 6, 15  ; the rows; with the right SHIFT
g_labt: .byte "7THMINMAJBASDIM3RD"
        .popseg
        .pushseg
        .segment "BSS"
        .pushseg
        .segment "BSS2"
pl_typ: .res 64                 ; what each key plays (TY_)
pl_s3:  .res 64                 ; a chord's third note sounding
        .popseg
.ifdef HARMONIC
        .pushseg
        .segment "BSS3"
.endif
nc_a:   .res 256                ; the keys on each note
.ifdef HARMONIC
        .popseg
.endif
.ifdef HARMONIC
        .pushseg
        .segment "BSS3"
.endif
nc_b:   .res 256
.ifdef HARMONIC
        .popseg
.endif
nc_t:   .res 1
q_tk:   .res 1                  ; bit 7: the sequencer took the key
ms_key: .res 1                  ; the key the mouse is on, sounding
mkey:   .res 1
g_st:   .res NGK                ; the caps' states
.ifdef HARMONIC
        .pushseg
        .segment "BSS3"
.endif
g_nst:  .res 128                ; the notes'
.ifdef HARMONIC
        .popseg
.endif
g_x:    .res 1
g_sh:   .res 1
g_tmp:  .res 1                  ; (the interrupt's, or held)
g_tm2:  .res 1                  ; (the main loop's)
d_row:  .res 1
        .popseg
