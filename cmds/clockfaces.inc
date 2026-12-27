; ===========================================================================
; clockfaces.inc - ALARM CLOCK's other faces (0.34): WORDS, LAMPS, SKY,
; SAND. Each has a draw (what stands still; draw_all has cleared the
; screen) and a tick (every frame: only what changed, by fl_h, fl_m, fl_s,
; fl_t, all $FF after a draw). They use rows 2-21, dH dM dS dT (display).
;
;   WORDS   IT IS TWENTY FIVE PAST TEN: the words lit on a field of dots,
;           every five minutes; four blocks for the minutes between
;   LAMPS   as the Berlin clock of 1975: rows of lamps of 5 hours, 1 hour,
;           5 minutes, 1 minute; the one on top blinks the seconds
;   SKY     the sun crosses the sky from 6 to 18, the moon from 18 to 6;
;           the sky's colours by the hour, stars and a lit window at night
;   SAND    an hourglass of 60 grains: the hour's minutes; the stopwatch's
;           and the timer's seconds
; ===========================================================================

F_DIGI  = 0
F_ANALOG = 1
F_WORDS = 2
F_LAMPS = 3
F_SKY   = 4
F_SAND  = 5
F_N     = 6

; set_fc: fc = the face shown: the one chosen (face); the stopwatch and
; the timer have no WORDS, LAMPS or SKY: digital there
set_fc: lda face
        cmp #F_WORDS
        bcc @s
        cmp #F_SAND
        beq @s
        ldx view
        beq @s
        cpx #V_ALARM
        beq @s
        lda #F_DIGI
@s:     sta fc
        rts

; fc_draw, fc_tick: the face fc's (1 on)
fc_draw:
        lda #$FF
        ldx #4
:       sta fl_h,x
        dex
        bpl :-
        ldx fc
        lda fd_hi-1,x
        pha
        lda fd_lo-1,x
        pha
        rts
fc_tick:
        ldx fc
        lda ft_hi-1,x
        pha
        lda ft_lo-1,x
        pha
fc_rts: rts
fd_lo:  .byte <(draw_face-1), <(wd_draw-1), <(fc_rts-1), <(sk_draw-1), <(sa_draw-1)
fd_hi:  .byte >(draw_face-1), >(wd_draw-1), >(fc_rts-1), >(sk_draw-1), >(sa_draw-1)
ft_lo:  .byte <(face_tick-1), <(wd_tick-1), <(la_tick-1), <(sk_tick-1), <(sa_tick-1)
ft_hi:  .byte >(face_tick-1), >(wd_tick-1), >(la_tick-1), >(sk_tick-1), >(sa_tick-1)

; hms: HH:MM:SS (the stopwatch, the timer MM:SS.T) in the middle of row X
hms:    jsr row_at
        ldy #CTR_COL
        lda view
        beq @clk
        cmp #V_ALARM
        beq @clk
        lda dM
        jsr put2
        lda #':'
        jsr put1
        lda dS
        jsr put2
        lda #'.'
        jsr put1
        lda dT
        ora #'0'
        jmp put1
@clk:   lda dH
        jsr put2
        lda #':'
        jsr put1
        lda dM
        jsr put2
        lda #':'
        jsr put1
        lda dS
        jmp put2

; ---------------------------------------------------------------------------
; WORDS: a field of 12 x 10 letters, two cells apart each way

WD_ROW  = 3
WD_COL  = 8
.if THEME_IS_DARK
COL_WD1 = 6                     ; IT IS; the minutes; PAST, TO; the hour
COL_WD2 = 4
COL_WD3 = 11
COL_WD4 = 2
.else
COL_WD1 = 3
COL_WD2 = 13
COL_WD3 = 15
COL_WD4 = 7
.endif

wd_draw: rts

wd_tick:
        lda dM
        cmp fl_m
        bne @new
        lda dH
        cmp fl_h
        bne @new
        rts
@new:   lda dM
        sta fl_m
        lda dH
        sta fl_h
        ldx #WD_ROW             ; the dots
@r:     jsr row_at
        ldy #WD_COL
:       lda #'.' | $80
        sta (sp),y
        lda #COL_PAPER
        sta (cp),y
        iny
        lda #COL_PAPER
        sta (cp),y
        iny
        cpy #WD_COL+24
        bcc :-
        inx
        inx
        cpx #WD_ROW+20
        bcc @r
        ldx #W_IT
        jsr wd_word
        ldx #W_IS
        jsr wd_word
        lda dM                  ; the fives, the ones over
        ldx #0
:       cmp #5
        bcc :+
        sbc #5
        inx
        bne :-
:       sta wd_o
        stx wd_5
        lda wd_a,x              ; the minutes' words
        beq :+
        tax
        jsr wd_word
:       ldx wd_5
        lda wd_b,x
        beq :+
        tax
        jsr wd_word
:       ldx wd_5
        lda wd_c,x              ; PAST, TO, O'CLOCK
        tax
        jsr wd_word
        lda dH                  ; the hour (from 35 minutes on: the next)
        ldx wd_5
        cpx #7
        bcc :+
        adc #0                  ; (carry set)
:       cmp #12
        bcc :+
        sbc #12
        bcs :-
:       adc #W_12               ; (carry clear)
        tax
        jsr wd_word
        ldx #WD_ROW+18          ; the minutes over: 1-4 blocks
        jsr row_at
        ldx wd_o
        beq @x
        ldy #WD_COL
:       lda #$A0
        sta (sp),y
        lda #COL_WD2
        sta (cp),y
        iny
        iny
        dex
        bne :-
@x:     rts

; wd_word: word X lit
wd_word:
        lda wd_col,x
        sta tmp
        lda wd_txo,x
        sta tmp+1
        lda wd_len,x
        sta tmp+2
        lda wd_pos,x            ; row * 16 + column
        pha
        and #$0F
        asl a
        adc #WD_COL
        tay
        pla
        lsr a
        lsr a
        lsr a
        and #$1E
        clc
        adc #WD_ROW
        tax
        jsr row_at
        ldx tmp+1
@l:     lda wd_txt,x
        sta (sp),y
        lda tmp
        sta (cp),y
        dec tmp+2
        beq @r
        iny
        sta (cp),y              ; (the bar goes on between the letters)
        iny
        inx
        bne @l
@r:     rts

; the words: wd_def ID, row, column, colour, "TEXT"
.macro wd_def id, r, c, k, s
        .ident(.sprintf("W_%s", id)) = WD_I
        .ident(.sprintf("WP_%d", WD_I)) = (r) * 16 + (c)
        .ident(.sprintf("WC_%d", WD_I)) = k
        .ident(.sprintf("WL_%d", WD_I)) = .strlen(s)
        .ident(.sprintf("WT_%d", WD_I)) = * - wd_txt
        .repeat .strlen(s), i
        .byte (.strat(s, i) & $1F) | $80
        .endrepeat
WD_I    .set WD_I + 1
.endmacro
WD_I    .set 0
wd_txt:
        wd_def "IT", 0, 0, COL_WD1, "IT"
        wd_def "IS", 0, 3, COL_WD1, "IS"
        wd_def "M20", 0, 6, COL_WD2, "TWENTY"
        wd_def "M15", 1, 0, COL_WD2, "QUARTER"
        wd_def "M5", 1, 8, COL_WD2, "FIVE"
        wd_def "M10", 2, 0, COL_WD2, "TEN"
        wd_def "M30", 2, 3, COL_WD2, "HALF"
        wd_def "PAST", 2, 8, COL_WD3, "PAST"
        wd_def "TO", 3, 0, COL_WD3, "TO"
        wd_def "OCL", 9, 6, COL_WD3, "OCLOCK"
        wd_def "12", 8, 6, COL_WD4, "TWELVE"
        wd_def "1", 3, 3, COL_WD4, "ONE"
        wd_def "2", 3, 8, COL_WD4, "TWO"
        wd_def "3", 4, 0, COL_WD4, "THREE"
        wd_def "4", 4, 7, COL_WD4, "FOUR"
        wd_def "5", 5, 0, COL_WD4, "FIVE"
        wd_def "6", 5, 8, COL_WD4, "SIX"
        wd_def "7", 6, 0, COL_WD4, "SEVEN"
        wd_def "8", 6, 7, COL_WD4, "EIGHT"
        wd_def "9", 7, 0, COL_WD4, "NINE"
        wd_def "H10", 7, 8, COL_WD4, "TEN"
        wd_def "11", 8, 0, COL_WD4, "ELEVEN"
wd_pos: .repeat WD_I, i
        .byte .ident(.sprintf("WP_%d", i))
        .endrepeat
wd_col: .repeat WD_I, i
        .byte .ident(.sprintf("WC_%d", i))
        .endrepeat
wd_len: .repeat WD_I, i
        .byte .ident(.sprintf("WL_%d", i))
        .endrepeat
wd_txo: .repeat WD_I, i
        .byte .ident(.sprintf("WT_%d", i))
        .endrepeat
; by the fives: the minutes' two words (0: none), PAST, TO or O'CLOCK
wd_a:   .byte 0, W_M5, W_M10, W_M15, W_M20, W_M20, W_M30, W_M20, W_M20, W_M15, W_M10, W_M5
wd_b:   .byte 0, 0, 0, 0, 0, W_M5, 0, W_M5, 0, 0, 0, 0
wd_c:   .byte W_OCL, W_PAST, W_PAST, W_PAST, W_PAST, W_PAST, W_PAST, W_TO, W_TO, W_TO, W_TO, W_TO

; ---------------------------------------------------------------------------
; LAMPS

LA_COL  = 3                     ; the lamps: 31 cells from here (the
LA_TXT  = 36                    ;  5 minutes' 32), what a lamp is worth
COL_OFF = 11                    ; a lamp that is off
.if THEME_IS_DARK
COL_LRED = 2
COL_LYEL = 7
.else
COL_LRED = 10
COL_LYEL = 7
.endif

la_tick:
        lda dS                  ; the seconds' lamp
        cmp fl_s
        beq @r
        sta fl_s
        and #1
        tay                     ; (even: on)
        lda #COL_LYEL
        cpy #0
        beq :+
        lda #COL_OFF
:       ldx #3
        jsr @sec
        ldx #4
        jsr @sec
        lda dM
        cmp fl_m
        bne @new
        lda dH
        cmp fl_h
        bne @new
@r:     rts
@sec:   pha
        jsr row_at
        pla
        ldy #17
:       sta (cp),y
        iny
        cpy #21
        bcc :-
        rts
@new:   lda dM
        sta fl_m
        jsr @div
        stx la_n+2
        sta la_n+3
        lda dH
        sta fl_h
        jsr @div
        stx la_n
        sta la_n+1
        ldx #3
@bank:  stx cnt
        txa                     ; three rows each, one between
        asl a
        asl a
        adc #6
        sta tmp+2
        lda #3
        sta tmp+1
@row:   ldx tmp+2
        jsr row_at
        ldy #LA_COL
        lda #0
        sta tmp                 ; the lamp
@lamp:  ldx cnt
        lda tmp
        cmp la_n,x
        lda #COL_OFF
        bcs @c
        lda #COL_LRED           ; on: the hours' red, the minutes' yellow,
        cpx #2                  ;  the quarters' red
        bcc @c
        bne @y
        ldx tmp
        cpx #2
        beq @c
        cpx #5
        beq @c
        cpx #8
        beq @c
@y:     lda #COL_LYEL
@c:     ldx cnt
        pha
        lda la_w,x
        tax
        pla
:       sta (cp),y
        iny
        dex
        bne :-
        iny
        inc tmp
        ldx cnt
        lda tmp
        cmp la_c,x
        bcc @lamp
        inc tmp+2
        dec tmp+1
        bne @row
        dec tmp+2               ; what one is worth: in the middle row
        dec tmp+2
        ldx tmp+2
        jsr row_at
        ldx cnt
        ldy #LA_TXT
        lda la_v,x
        jsr put1
        lda la_u,x
        jsr put1
        dex
        jpl @bank
        rts
@div:   ldx #0                  ; A / 5: X, the rest A
:       cmp #5
        bcc :+
        sbc #5
        inx
        bne :-
:       rts
la_w:   .byte 7, 7, 2, 7        ; a lamp's cells, how many
la_c:   .byte 4, 4, 11, 4
la_v:   .byte "5151"
la_u:   .byte "HHMM"

; ---------------------------------------------------------------------------
; SKY

SK_TOP  = 2                     ; rows 2-16 the sky, to 21 the ground
SK_GND  = 17
SK_END  = 22

sk_draw:
        lda #0
        sta VIC_SPMC
        sta VIC_SPPRI
        sta VIC_SPYEXP
        sta VIC_SPXEXP
        lda #FACE_SPR/64
        sta SPRPTR
        rts

sk_tick:
        lda dS
        cmp fl_s
        beq @x
        sta fl_s
        lda dH
        cmp fl_h
        beq :+
        sta fl_h
        jsr sk_paint            ; a new hour: the sky
        lda #$FF                ;  (and the sun's place)
        sta fl_m
:       lda dM                  ; the quarter of an hour, of 12 hours
        cmp fl_m
        beq @t
        sta fl_m
        ldx #0
:       cmp #15
        bcc :+
        sbc #15
        inx
        bne :-
:       stx tmp
        lda dH                  ; (6 and 18: 0)
        sec
        sbc #6
        bcs :+
        adc #12
:       cmp #12
        bcc :+
        sbc #12
:       asl a
        asl a
        adc tmp
        tax
        lda sk_xlo,x
        sta VIC_SP0X
        lda VIC_SPXMSB
        and #$FE
        ora sk_xhi,x
        sta VIC_SPXMSB
        lda sk_y,x
        sta VIC_SP0Y
@t:     lda #1
        sta VIC_SPXEXP
        sta VIC_SPYEXP
        ora ptr_en
        sta VIC_SPREN
        ldx #20
        jmp hms
@x:     rts

; sk_paint: the sky and the ground of the hour dH
sk_paint:
        ldx dH
        lda sk_sky,x            ; its three colours
        sta tmp
        asl a
        adc tmp
        tax
        ldy #0
:       lda sk_cols,x
        sta sk_b,y
        inx
        iny
        cpy #3
        bcc :-
        lda #5                  ; the ground: green, at night grey
        ldx sk_b
        bne :+
        lda #11
:       sta sk_b+3
        ldx #SK_TOP
@row:   jsr row_at
        lda sk_band-SK_TOP,x
        tay
        lda sk_b,y
        sta tmp
        ldy #39
@c:     lda #$A0
        sta (sp),y
        txa                     ; the hills: from SK_GND less their height
        clc
        adc sk_hill,y
        cmp #SK_GND
        lda tmp
        bcc :+
        lda sk_b+3
:       sta (cp),y
        dey
        bpl @c
        inx
        cpx #SK_END
        bcc @row
        ldx #0                  ; the house and the tree
@h:     stx cnt
        lda sk_hr,x
        tax
        jsr row_at
        ldx cnt
        lda sk_hn,x
        sta tmp
        lda sk_hk,x
        cmp #7                  ; the window: lit at night
        bne :+
        ldy sk_b
        beq :+
        lda #3
:       ldy sk_hc,x
:       sta (cp),y
        iny
        dec tmp
        bne :-
        inx
        cpx #SK_HN
        bcc @h
        lda sk_b                ; black: the stars
        bne @spr
        ldx #SK_SN-1
@s:     stx cnt
        lda sk_sr,x
        tax
        jsr row_at
        ldx cnt
        ldy sk_sc,x
        lda sk_sk,x
.if !THEME_IS_DARK              ; (black ink: the star in white on it)
        and #$7F
        sta (sp),y
        lda #1
        sta (cp),y
.else
        sta (sp),y
.endif
        dex
        bpl @s
@spr:   ldx #63                 ; the sun (the filled circle), the moon
        ldy dH
        cpy #6
        bcc @moon
        cpy #18
        bcs @moon
:       lda spr_min,x
        sta FACE_SPR,x
        dex
        bpl :-
        lda #7
        bne @col
@moon:  lda spr_moon,x
        sta FACE_SPR,x
        dex
        bpl @moon
        lda #15
@col:   sta VIC_SP0COL
        rts

sk_band: .byte 0,0,0,0,0,0, 1,1,1,1,1, 2,2,2,2, 3,3,3,3,3
        .assert * - sk_band = SK_END - SK_TOP, error, "sk_band"
sk_sky: .byte 0,0,0,0,0,1,2,3,4,4,4,4,4,4,4,4,4,3,5,2,1,0,0,0
sk_cols: .byte 0,0,6,  6,6,4,  6,4,8,  14,14,10,  14,14,3,  4,10,7
; the house: its roof, walls, window; the tree (row, column, cells, colour)
sk_hr:  .byte 11, 12, 13, 14, 15, 16, 14,   12, 13, 14, 15, 16
sk_hc:  .byte 30, 29, 28, 29, 29, 29, 31,   7,  6,  6,  8,  8
sk_hn:  .byte 2,  4,  6,  4,  4,  4,  1,    4,  6,  6,  2,  2
sk_hk:  .byte 2,  2,  2,  9,  9,  9,  7,    13, 13, 13, 9,  9
SK_HN = * - sk_hk
sk_sr:  .byte 3, 4, 5, 6, 3, 7, 9, 8, 5, 10, 4, 8, 11, 6
sk_sc:  .byte 4, 11, 22, 30, 35, 6, 14, 25, 17, 37, 27, 34, 20, 1
sk_sk:  .byte $AE, $AA, $AE, $AE, $AA, $AE, $AE, $AA, $AE, $AE, $AE, $AE, $AE, $AA
SK_SN = * - sk_sk

; ---------------------------------------------------------------------------
; SAND: the upper half rows 4-9, the neck 10-11, the lower half 12-17

SA_TOP  = 4
SA_BOT  = 17
SA_NECK = 10
COL_SAND = 7
COL_GLASS = 12
COL_WOOD = 9

sa_draw:
        ldx #SA_TOP-1
        jsr @wood
        ldx #SA_BOT+1
        jsr @wood
        ldx #SA_BOT-SA_TOP      ; the glass: a cell on each side
@g:     stx cnt
        txa
        clc
        adc #SA_TOP
        tax
        jsr row_at
        ldx cnt
        lda sa_l,x
        tay
        lda #COL_GLASS
        sta (cp),y
        tya
        eor #$FF                ; 39 - Y
        clc
        adc #40
        tay
        lda #COL_GLASS
        sta (cp),y
        dex
        bpl @g
        rts
@wood:  jsr row_at
        ldy #10
        lda #COL_WOOD
:       sta (cp),y
        iny
        cpy #30
        bcc :-
        rts
sa_l:   .byte 12, 12, 13, 14, 16, 17, 18, 18, 17, 16, 14, 13, 12, 12
        .assert * - sa_l = SA_BOT - SA_TOP + 1, error, "sa_l"

sa_tick:
        lda dT
        cmp fl_t
        bne :+
        rts
:       sta fl_t
        ldx #20
        jsr hms
        lda dM                  ; the grains fallen: the minutes; the
        ldx view                ;  stopwatch's seconds, the timer's still
        beq @n                  ;  to go in the upper half
        cpx #V_ALARM
        beq @n
        lda dS
        cpx #V_WATCH
        beq @n
        lda #60
        sec
        sbc dS
        cmp #60
        bcc @n
        lda #0                  ; (a whole minute: full; the end: empty)
        ldy dM
        bne @n
        lda #60
@n:     cmp fl_m
        beq @fall
        sta fl_m
        lda #$FF                ; (the grain on its way is drawn over)
        sta fl_g
        ldx #59
@g:     stx cnt
        lda sa_row,x            ; in the upper half: gone or not yet
        clc
        adc #SA_TOP
        tax
        jsr row_at
        ldx cnt
        ldy sa_col,x
        lda #COL_SAND
        cpx fl_m
        bcs :+
        lda #COL_PAPER
:       sta (cp),y
        lda #SA_BOT             ; in the lower one: the other
        sec
        sbc sa_row,x
        tax
        jsr row_at
        ldx cnt
        ldy sa_col,x
        lda #COL_SAND
        cpx fl_m
        bcc :+
        lda #COL_PAPER
:       sta (cp),y
        dex
        bpl @g
        ldx #SA_NECK            ; the neck clear
        lda #COL_PAPER
        jsr sa_put
        ldx #SA_NECK+1
        lda #COL_PAPER
        jsr sa_put
@fall:  ldx fl_g                ; the grain that falls: a row each tenth,
        bmi :+                  ;  through the neck to the heap
        lda #COL_PAPER
        jsr sa_put
:       ldx #$FF
        stx fl_g
        lda fl_m                ; (none left)
        cmp #60
        bcs @x
        lda dT
        adc #SA_NECK            ; (carry clear)
        cmp #SA_BOT+1
        bcs @x
        tax
        jsr row_at
        ldy #19
        lda (cp),y
        and #$0F
        cmp #COL_SAND           ; (the heap)
        beq @x
        stx fl_g
        lda #COL_SAND
        jmp sa_put
@x:     rts

sa_put: pha                     ; the middle's two cells of row X: A
        jsr row_at
        pla
        ldy #19
        sta (cp),y
        iny
        sta (cp),y
        rts

        .pushseg
        .segment "BSS"
face:   .res 1                  ; the face chosen (F_)
fc:     .res 1                  ;  the one shown (set_fc)
fl_h:   .res 1                  ; as last drawn: the hour, the minute (the
fl_m:   .res 1                  ;  grains), the second, the tenth, the
fl_s:   .res 1                  ;  falling grain's row
fl_t:   .res 1
fl_g:   .res 1
wd_o:   .res 1
wd_5:   .res 1
la_n:   .res 4                  ; LAMPS: how many are on
sk_b:   .res 4                  ; SKY: the bands' colours, the ground's
        .popseg
