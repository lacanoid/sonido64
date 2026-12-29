; ===========================================================================
; uiwidg.inc - UILAB's WIDGETS...: the controls the sound programs use, on
; one page, with a sound to hear them by (docs/GUI.md, The sound programs'
; controls; 0.30, the user: "make demos of other common widgets we use for
; audio apps (slider) in uilab", "picking mode from kling was kind of
; nice", "with the hand and all that"). W, or its button on CONTROLS.
;
;   VOLUME   a slider with a knob on a groove (ORGEL's and HARMONIX's mixer)
;   WAVES    a check box and a picture each, any mix (KLING); under them the
;            same value as one row of pictures (DEEPNOTE, as the drive
;            selector): a click, only that one
;   PITCH    a number between - and + (MIDIPLAY's VOL)
;   NEXT     picking with the hand: a click, then one of the list (KLING)
;   BARS     drawbars (HARMONIX): three harmonics, a voice each
;   VOICES   a cell a voice, all of them red when the SID is full
;   PLAY     a toggle with the play triangle, lit when it plays
;
; The page is drawn again whole after each change (about a frame and a
; half); its glyphs are drawn into chars14_mac's spare codes at its start,
; the skin GUI64 while it is open. The state: wg_v, a byte a field.
; ===========================================================================

WGC_WAVE  = $E2                 ; four waves
WGC_KNOB  = $E6                 ; the slider's groove and knob
WGC_GROOV = $E7
WGC_PLAY  = $EC                 ; a play triangle
WGC_BARL  = $ED                 ; a drawbar's knob
WGC_DOT   = $EE                 ; a voice
COL_FULL  = 2                   ; red: every voice sounds (ORGEL's)
WG_SID    = $D400

WGF_VOL   = 0                   ; the fields, in the order of CRSR down
WGF_WAVE  = 1
WGF_PITCH = 2
WGF_NEXT  = 3
WGF_BAR   = 4                   ; and 5, 6
WG_N      = 7

WGB_ROW = 13                    ; WIDGETS...'s button on CONTROLS
WGB_COL = 24
WGB_W   = 12

WGR_VOL  = 4                    ; the page's rows
WGR_MIX  = 7
WGR_ONE  = 9
WGR_PIT  = 12
WGR_NEXT = 15
WGR_VOI  = 18
WGR_PLAY = 20
WGC_VAL  = 9                    ; the values' column
WGR_BAR  = 5                    ; the drawbars: rows 5-12
WGC_BAR  = 28                   ;  4 columns each
WGR_LIST = 16                   ; the list to pick from, its rows
WGC_LIST = 28
WG_LN    = 4

; wg_button: the button on CONTROLS (draw_all)
wg_button:
        lda tab
        bne @r
        ldx #WGB_ROW
        ldy #WGB_COL
        jsr at
        lda #COL_BTN
        sta pcol
        lda #<wt_btn
        ldx #>wt_btn
        jsr puts
        ldy #1
        lda #COL_KEY
        sta (cp),y
@r:     rts

; wg_click: a click on no item: the button here, or SPLITS'
wg_click:
        lda tab
        bne @spl
        lda mc_row
        cmp #WGB_ROW
        bne @spl
        lda mc_col
        sec
        sbc #WGB_COL
        cmp #WGB_W
        bcs @spl
        jsr wg_demo
        clc
        rts
@spl:   jmp spl_click

; wg_go: the page by its key: carry clear
wg_go:  jsr wg_demo
        clc
        rts

; wg_demo: the page, until back
wg_demo:
        lda focus
        sta wg_f0
        lda val+SKIN_ITEM       ; GUI64's font meanwhile
        sta wg_skin
        ldx #0
        jsr skin_set
        ldx #WG_GLN-1           ; the glyphs
:       lda wg_g1,x
        sta FONT_RAM+WGC_WAVE*8,x
        dex
        bpl :-
        ldx #WG_G2N-1
:       lda wg_g2,x
        sta FONT_RAM+WGC_PLAY*8,x
        dex
        bpl :-
        ldx #WG_N               ; the values at the start (and play)
:       lda wg_v0,x
        sta wg_v,x
        dex
        bpl :-
        lda #$FF
        sta wg_nx
        lda #0
        sta wg_arm
        sta wg_fl
        lda #<wt_hello
        ldx #>wt_hello
        jsr wg_all
@loop:  jsr tick
        bcc @key
        lda mc_btn
        cmp #MB_LEFT
        bne @loop
        jsr wg_mouse
        bcc @loop
        bcs @back
@key:   jsr GETIN
        beq @loop
        jsr wg_key
        bcc @loop
@back:  lda #0                  ; silent, the arrow, the skin as it was
        jsr wg_shape
        lda #0
        sta wg_play
        jsr wg_sound
        ldx wg_skin
        jsr skin_set
        jsr draw_all
        lda wg_f0
        jsr set_focus
        lda #<wt_back
        ldx #>wt_back
        jmp status

; wg_shape: A the pointer's shape (0 the arrow, 1 the hand)
wg_shape:
        sta wg_arm
        ldx mouse_on
        beq :+
        jsr pointer_shape
        jsr pointer_pos
:       rts

; ---------------------------------------------------------------------------
; Keys and clicks: carry set: back

wg_key: ldx wg_arm              ; picking: 1-4 choose, another key stops
        beq @norm
        sec
        sbc #'1'
        cmp #WG_LN
        bcc @pick
        lda #0
        jsr wg_shape
        lda #<wt_off
        ldx #>wt_off
        jsr wg_all
        clc
        rts
@pick:  jmp wg_pick
@norm:  cmp #KEY_STOP
        beq @back
        cmp #KEY_BACK
        beq @back
        cmp #'Q'
        bne :+
@back:  sec
        rts
:       ldx wg_fl
        cmp #KEY_DOWN
        bne :+
        inx
        cpx #WG_N
        bcc @foc
        ldx #0
        beq @foc
:       cmp #KEY_UP
        bne :+
        dex
        bpl @foc
        ldx #WG_N-1
@foc:   stx wg_fl
        jmp wg_say
:       cmp #KEY_RIGHT
        beq @up
        cmp #'+'
        beq @up
        cmp #KEY_LEFT
        beq @dn
        cmp #'-'
        beq @dn
        cmp #' '
        beq wg_toggle
        cmp #KEY_RET
        bne :+
        cpx #WGF_NEXT
        beq wg_arm1
        bne wg_toggle
:       sec                     ; 1-4: a wave in the mix, or not
        sbc #'1'
        cmp #4
        bcs @no
        tax
        jmp wg_mix
@no:    clc
        rts
@up:    lda #1
        jmp wg_step
@dn:    lda #$FF
        jmp wg_step

wg_toggle:
        lda wg_play
        eor #1
        sta wg_play
        jmp wg_chg

; wg_arm1: the hand: the next click picks
wg_arm1:
        lda #1
        jsr wg_shape
        lda #<wt_pick
        ldx #>wt_pick
        jsr wg_all
        clc
        rts

; wg_pick: A picked from the list ($FF: none)
wg_pick:
        sta wg_nx
        lda #0
        jsr wg_shape
        lda #WGF_NEXT
        sta wg_fl
        jmp wg_say

; wg_mix: wave X in the mix, or out
wg_mix: lda wg_v+WGF_WAVE
        eor wave_b,x
        sta wg_v+WGF_WAVE
        lda #WGF_WAVE
        sta wg_fl
        ; (on to wg_chg)

; wg_chg: a value changed: heard, drawn, said
wg_chg: jsr wg_sound
wg_say: ldx wg_fl
        lda wt_lo,x
        pha
        lda wt_hi,x
        tax
        pla
        jsr wg_all
        clc
        rts

; wg_step: the focused field a step, A 1 or $FF
wg_step:
        ldx wg_fl
        cpx #WGF_NEXT
        beq @nx
        cpx #WGF_WAVE
        beq @wv
        clc
        adc wg_v,x
        bmi @r
        cmp wg_max,x
        beq :+
        bcs @r
:       sta wg_v,x
        jmp wg_chg
@nx:    clc                     ; NEXT: none, or one of the list
        adc wg_nx
        cmp #$FE
        bne :+
        lda #WG_LN-1
:       cmp #WG_LN
        bne :+
        lda #$FF
:       sta wg_nx
        jmp wg_say
@wv:    tay                     ; one wave: the next, the one before
        lda wg_v+WGF_WAVE
        ldx #0
:       cmp wave_b,x
        beq :+
        inx
        cpx #4
        bcc :-
        ldx #0                  ; (a mix: the first)
        beq @w
:       tya
        bmi :+
        inx
        bne @w
:       dex
@w:     txa
        and #3
        tax
        jmp wg_one
@r:     clc
        rts
wg_one: lda wave_b,x            ; only wave X
        sta wg_v+WGF_WAVE
        lda #WGF_WAVE
        sta wg_fl
        jmp wg_chg

; wg_mouse: a click at mc_row, mc_col
wg_mouse:
        lda mc_row
        bne :+
        lda mc_col              ; the close box
        beq @back
        clc
        rts
@back:  sec
        rts
:       lda mc_col              ; the list: picks, when the hand is there
        cmp #WGC_LIST
        bcc @left
        lda mc_row
        sec
        sbc #WGR_LIST
        cmp #WG_LN
        bcs @bars
        ldx wg_arm
        beq @no
        jmp wg_pick
@bars:  lda wg_arm
        bne @stop
        lda mc_row              ; a drawbar: pulled to the pointer
        sec
        sbc #WGR_BAR-1
        bcc @no
        cmp #9
        bcs @no
        sta wg_t
        lda mc_col
        sec
        sbc #WGC_BAR
        lsr a
        lsr a
        cmp #3
        bcs @no
        adc #WGF_BAR            ; (carry clear)
        tax
        stx wg_fl
        lda wg_t
        sta wg_v,x
        jmp wg_chg
@left:  lda wg_arm              ; (elsewhere: the hand put away)
        beq @field
        lda mc_row
        cmp #WGR_NEXT           ;  on NEXT again: none
        bne @stop
        lda #$FF
        jmp wg_pick
@stop:  lda #0
        jsr wg_shape
        lda #<wt_off
        ldx #>wt_off
        jsr wg_all
@no:    clc
        rts
@field: lda mc_row
        cmp #WGR_PLAY
        bne :+
        lda mc_col
        cmp #8
        bcs @no
        jmp wg_toggle
:       cmp #WGR_NEXT
        bne :+
        jmp wg_arm1
:       ldx mc_col
        cpx #WGC_VAL
        bcc @no
        cmp #WGR_VOL
        bne :+
        txa
        sbc #WGC_VAL
        cmp #16
        bcs @no
        sta wg_v+WGF_VOL
        lda #WGF_VOL
        beq @set
:       cmp #WGR_PIT
        bne :+
        lda #WGF_PITCH
        sta wg_fl
        cpx #WGC_VAL+3          ; - , or + after the number
        lda #$FF
        bcc @st
        cpx #WGC_VAL+6
        bcc @no
        cpx #WGC_VAL+9
        bcs @no
        lda #1
@st:    jmp wg_step
@set:   sta wg_fl
        jmp wg_chg
:       cmp #WGR_MIX            ; three columns a wave
        bne :+
        txa
        sec
        sbc #WGC_VAL
        ldx #$FF
@d:     inx
        sbc #3
        bcs @d
        cpx #4
        bcs @no2
        jmp wg_mix
:       cmp #WGR_ONE            ; two
        bne @no2
        txa
        sec
        sbc #WGC_VAL
        lsr a
        tax
        cpx #4
        bcs @no2
        jmp wg_one
@no2:   clc
        rts

; ---------------------------------------------------------------------------
; The sound: a voice each drawbar, 8', 4', 2'; its level the sustain

wg_sound:
        lda wg_v+WGF_VOL
        sta WG_SID+24
        lda #0
        sta WG_SID+23
        sta wg_on
        ldx #2
@v:     stx wg_t
        ldy wg_reg,x
        lda #0                  ; gate off, so a higher sustain is reached
        sta WG_SID+4,y
        lda wg_play
        beq @nx
        lda wg_v+WGF_BAR,x
        beq @nx
        lda wg_v+WGF_WAVE
        beq @nx
        inc wg_on
        ldx wg_v+WGF_PITCH
        lda wg_lo,x
        sta wg_h
        lda wg_hi,x
        ldx wg_t                ; twice as high a drawbar
        beq :++
:       asl wg_h
        rol a
        dex
        bne :-
:       sta WG_SID+1,y
        lda wg_h
        sta WG_SID,y
        lda #8
        sta WG_SID+3,y
        lda #0
        sta WG_SID+5,y
        ldx wg_t
        lda wg_v+WGF_BAR,x
        asl a
        cmp #16
        bcc :+
        lda #15
:       asl a
        asl a
        asl a
        asl a
        sta WG_SID+6,y
        lda wg_v+WGF_WAVE
        ora #1
        sta WG_SID+4,y
@nx:    ldx wg_t
        dex
        bpl @v
        rts

; ---------------------------------------------------------------------------
; Drawing

; wg_all: the page, and A/X on the status line
wg_all: pha
        txa
        pha
        lda #COL_PAPER
        sta pcol
        lda #ROW_BOT
        sta tmp
        ldx #ROW_TABS
        jsr clear_rows
        lda #<wt_page
        ldx #>wt_page
        jsr texts_at

        ldx #WGF_VOL            ; the slider: grey, the part on lit, the
        jsr wg_lbl              ;  knob on the paper
        ldx #0
@s:     stx wg_t
        lda #COL_ON
        ldy #WGC_GROOV
        cpx wg_v+WGF_VOL
        bcc :+
        lda #COL_BTN
        cpx wg_v+WGF_VOL
        bne :+
        lda #COL_PAPER
        ldy #WGC_KNOB
:       sta pcol
        tya
        ldy wg_t
        jsr putc
        ldx wg_t
        inx
        cpx #16
        bne @s

@mix:   ldx #WGF_WAVE           ; the waves, a check box each
        jsr wg_lbl
        ldx #0
@m:     stx wg_t
        ldy wg_mc,x
        lda #COL_PAPER
        sta pcol
        lda wg_v+WGF_WAVE
        and wave_b,x
        beq :+
        lda skin+SK_MARKS+2
        bne :++
:       lda skin+SK_MARKS
:       jsr putc
        lda wg_t
        clc
        adc #WGC_WAVE
        jsr putc
        ldx wg_t
        inx
        cpx #4
        bne @m
        ldx #WGR_ONE            ; the same, as the drive selector
        ldy #WGC_VAL
        jsr at
        ldx #0
@o:     stx wg_t
        lda wg_v+WGF_WAVE
        and wave_b,x
        beq :+
        lda #COL_ON
        bne :++
:       lda #COL_BTN
:       sta pcol
        lda #CH_BLOCK
        jsr putc
        lda wg_t
        clc
        adc #WGC_WAVE
        jsr putc
        ldx wg_t
        inx
        cpx #4
        bne @o

        ldx #WGF_PITCH          ; - nn +
        jsr wg_lbl
        lda #COL_BTN
        sta pcol
        lda #<wt_minus
        ldx #>wt_minus
        jsr puts
        lda #COL_PAPER
        sta pcol
        lda wg_v+WGF_PITCH
        asl a
        tax
        lda wg_nm,x
        jsr putc_a
        lda wg_v+WGF_PITCH
        asl a
        tax
        lda wg_nm+1,x
        jsr putc_a
        lda #CH_BLOCK
        jsr putc
        lda #COL_BTN
        sta pcol
        lda #<wt_plus
        ldx #>wt_plus
        jsr puts

        ldx #WGF_NEXT           ; NEXT and the list
        jsr wg_lbl
        lda #COL_BTN
        ldx wg_arm
        beq :+
        lda #COL_ON
:       sta pcol
        ldx wg_nx
        inx
        jsr wg_name
        ldx #0
@l:     stx wg_t
        txa
        clc
        adc #WGR_LIST
        tax
        ldy #WGC_LIST
        jsr at
        lda #COL_PAPER
        ldx wg_arm              ; (while picking: buttons)
        beq :+
        lda #COL_BTN
:       ldx wg_t
        cpx wg_nx
        bne :+
        lda #COL_SEL
:       sta pcol
        inx
        jsr wg_name
        ldx wg_t
        inx
        cpx #WG_LN
        bne @l

        ldx #0                  ; the drawbars: out to their level
@b:     stx wg_b
        txa
        asl a
        asl a
        adc #WGC_BAR
        sta wg_c
        lda #0
        sta wg_t
@br:    clc
        adc #WGR_BAR
        tax
        ldy wg_c
        jsr at
        ldx wg_b
        lda wg_t
        cmp wg_v+WGF_BAR,x
        lda #COL_BTN
        bcs :+
        lda #COL_ON
:       sta pcol
        ldx wg_b                ; (its last cell the knob)
        lda wg_v+WGF_BAR,x
        sec
        sbc #1
        cmp wg_t
        beq :+
        lda #CH_BLOCK
        bne :++
:       lda #WGC_BARL
:       pha
        jsr putc
        pla
        jsr putc
        inc wg_t
        lda wg_t
        cmp #8
        bcc @br
        ldx #WGR_BAR+8          ; its name, lit when focused
        ldy wg_c
        jsr at
        lda #COL_PAPER
        ldx wg_b
        inx
        inx
        inx
        inx
        cpx wg_fl
        bne :+
        lda #COL_SEL
:       sta pcol
        ldx wg_b
        lda wg_ft,x
        jsr putc_a
        lda #$27
        jsr putc_a
        ldx wg_b
        inx
        cpx #3
        beq :+
        jmp @b
:
        ldx #WGR_VOI            ; a cell a voice
        ldy #WGC_VAL
        jsr at
        ldx #0
@vc:    stx wg_t
        lda #COL_BTN
        cpx wg_on
        bcs :+
        lda #COL_ON
        ldx wg_on
        cpx #3
        bcc :+
        lda #COL_FULL
:       sta pcol
        lda #WGC_DOT
        jsr putc
        ldx wg_t
        inx
        cpx #3
        bne @vc

        ldx #WGR_PLAY           ; PLAY
        ldy #1
        jsr at
        lda #COL_BTN
        ldx wg_play
        beq :+
        lda #COL_ON
:       sta pcol
        lda #<wt_play
        ldx #>wt_play
        jsr puts
        pla
        tax
        pla
        jmp status

; wg_lbl: field X's label (lit when it has the focus), then sp, cp at its
; row and Y at its value
wg_lbl: stx wg_t
        lda wg_row,x
        tax
        ldy #1
        jsr at
        lda #COL_PAPER
        ldx wg_t
        cpx wg_fl
        bne :+
        lda #COL_SEL
:       sta pcol
        lda wl_lo,x
        pha
        lda wl_hi,x
        tax
        pla
        jsr puts
        ldx wg_t
        lda wg_row,x
        tax
        ldy #WGC_VAL
        jmp at                  ; (Y 0: from there)

; wg_name: name X of the list (0: none)
wg_name:
        lda wn_lo,x
        pha
        lda wn_hi,x
        tax
        pla
        jmp puts

; putc_a: A in ASCII
putc_a: jsr conv
        jmp putc

; ---------------------------------------------------------------------------
wave_b:  .byte $10, $20, $40, $80
wg_reg:  .byte 0, 7, 14
wg_row:  .byte WGR_VOL, WGR_MIX, WGR_PIT, WGR_NEXT
wg_mc:   .byte 0, 3, 6, 9       ; the mix's boxes, from the values' column
wg_max:  .byte 15, 0, 12, 0, 8, 8, 8
wg_v0:   .byte 10, $20, 0, 0, 8, 4, 2, 0
wg_ft:   .byte "842"
wg_nm:   .byte "C C#D D#E F F#G G#A A#B C "
; C-4 to C-5 on PAL: Hz * 2^24 / 985248
wg_lo:   .lobytes 4455, 4720, 5001, 5298, 5613, 5947, 6300, 6675, 7072, 7492, 7938, 8410, 8910
wg_hi:   .hibytes 4455, 4720, 5001, 5298, 5613, 5947, 6300, 6675, 7072, 7492, 7938, 8410, 8910

wg_g1:   .byte $FF, $E7, $DB, $DB, $BD, $BD, $7E, $FF   ; the waves (KLING's)
         .byte $FF, $FD, $F9, $F5, $ED, $DD, $BC, $FF
         .byte $FF, $87, $B7, $B7, $B7, $B7, $30, $FF
         .byte $FF, $BD, $AD, $29, $45, $6C, $EE, $FF
         .byte $81, $BD, $A5, $24, $24, $A5, $BD, $81   ; the knob, the groove
         .byte $FF, $FF, $FF, $00, $00, $FF, $FF, $FF   ;  (ORGEL's)
WG_GLN = * - wg_g1
wg_g2:   .byte $FF, $9F, $87, $81, $81, $87, $9F, $FF   ; the play triangle
         .byte $FF, $FF, $00, $FF, $00, $FF, $00, $FF   ; a drawbar's knob
         .byte $FF, $C3, $81, $81, $81, $81, $C3, $FF   ; a voice
WG_G2N = * - wg_g2

wl_lo:   .lobytes wt_l0, wt_l1, wt_l2, wt_l3
wl_hi:   .hibytes wt_l0, wt_l1, wt_l2, wt_l3
wt_l0:   .byte "VOLUME", 0
wt_l1:   .byte "WAVES", 0
wt_l2:   .byte "PITCH", 0
wt_l3:   .byte "NEXT", 0
wn_lo:   .lobytes wt_n0, wt_n1, wt_n2, wt_n3, wt_n4
wn_hi:   .hibytes wt_n0, wt_n1, wt_n2, wt_n3, wt_n4
wt_n0:   .byte " NONE    ", 0
wt_n1:   .byte " 1 BELL  ", 0
wt_n2:   .byte " 2 LASER ", 0
wt_n3:   .byte " 3 JUMP  ", 0
wt_n4:   .byte " 4 COIN  ", 0
wt_lo:   .lobytes ws_0, ws_1, ws_2, ws_3, ws_4, ws_4, ws_4
wt_hi:   .hibytes ws_0, ws_1, ws_2, ws_3, ws_4, ws_4, ws_4
ws_0:    .byte "A SLIDER WITH A KNOB: ORGEL, HARMONIX", 0
ws_1:    .byte "1-4 OR A BOX: A MIX. THE ROW: ONE", 0
ws_2:    .byte "A NUMBER BETWEEN - AND +: MIDIPLAY", 0
ws_3:    .byte "RETURN OR A CLICK: PICK WITH THE HAND", 0
ws_4:    .byte "A DRAWBAR: A HARMONIC'S LEVEL", 0
wt_pick: .byte "PICK THE NEXT IN THE LIST (NEXT: NONE)", 0
wt_off:  .byte "NOTHING PICKED", 0
wt_hello: .byte "SPACE PLAYS, CRSR CHANGES", 0
wt_back: .byte "WIDGETS: BACK", 0
wt_btn:  .byte " WIDGETS... ", 0
wt_minus: .byte " - ", 0
wt_plus: .byte " + ", 0
wt_play: .byte " ", WGC_PLAY, " PLAY ", 0
wt_page: .byte 2, 1, "THE SOUND PROGRAMS' CONTROLS", 0
         .byte 4, WGC_BAR, "DRAWBARS", 0
         .byte WGR_LIST-1, WGC_LIST, "SOUNDS", 0
         .byte WGR_VOI, 1, "VOICES", 0
         .byte 22, 1, "CRSR UP/DOWN: ANOTHER, L/R: CHANGE IT", 0
         .byte 23, 1, "SPACE: PLAY. RUN/STOP: BACK", 0
         .byte $FF

        .pushseg
        .segment "BSS"
wg_v:    .res WG_N              ; the fields' values
wg_play: .res 1                 ;  and PLAY (after them: wg_v0)
wg_fl:   .res 1                 ; the field focused
wg_nx:   .res 1                 ; NEXT: the one picked ($FF: none)
wg_arm:  .res 1                 ; 1: picking, the hand
wg_on:   .res 1                 ; the voices that sound
wg_skin: .res 1
wg_f0:   .res 1
wg_t:    .res 1
wg_h:    .res 1
wg_b:    .res 1
wg_c:    .res 1
        .popseg
