; ===========================================================================
; lissajous - up to 32 balls along a Lissajous curve: a demo (docs/SHELL.md,
; Commands)
;
;   LISSAJOUS         the curve until Q
;
; The curve: x = sin(A t + PHASE), y = sin(B t). 24 balls (+ and -: 1 to
; 32; below, The sprites) follow it, GAP apart in t, t going on by SPEED a frame (256 is the whole
; way round). In the button bar, each with its value:
;   A, B    the frequencies across and down, 0.1-9.9 (A = B: a line, a
;           circle or an ellipse, by the phase; A:B = 1:2 a figure eight;
;           between whole numbers the figure turns). 1-9: A whole, shifted B
;   PH      A's start against B's, in 256ths of a turn, shown in degrees
;   GAP     0-99, in quarters of a 256th: the balls' distance (0: one on
;           another)
;   SPEED   0-9.9 a frame (0 stands still)
; and the sound's in the row under it (below, The sound): MUTE, KEY, TONE,
; DEC, CHORD, HUM. The letter raises a value (round to the lowest after the
; highest; held, it goes on), the letter shifted lowers it; a click on the
; button raises it, the right button lowers it, the wheel over it does both.
; N another figure, by chance; R the values at the start again, SPACE stops
; and goes on, F or C= + F full screen (again, or RUN/STOP: back), Q, C= + Q
; or the close box quits.
;
; In a window as our programs' (docs/GUI.md): the title bar, the button
; bar, the curve between them and the status line. The mouse (1351, port
; 1): the pointer (sprite 7) shows when it moves. Once a frame, below the
; screen (the raster at FRAME_LINE): the balls just worked out shown, the
; next ones worked out, the keys and the mouse looked at. The positions are tables (lissajous_tab.inc, made by
; tools/lissajous_tab.bty), indexed by A t + PHASE and B t, kept as two sums
; (atx, bty: 256ths and their fractions), so A and B need not be whole.
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 1                 ; the ROM's upper case and graphics set
        .include "glyphs.inc"

.define LISSAJOUS_VERSION "0.10"

SCREEN  = $0400
COLRAM  = $D800
VIC_SP0X   = $D000              ; sprite 0's x (then y, sprite 1's ...)
VIC_SP0Y   = $D001
VIC_SPXMSB = $D010              ; bit 8 of each sprite's x
VIC_RASTER = $D012
                                ; (VIC_SPREN, $D015: ports.inc's)
VIC_SPYEXP = $D017
VIC_MEMSETUP = $D018            ; the screen and character set's places
VIC_SPPRI  = $D01B              ; behind the text (1) or in front
VIC_SPMC   = $D01C
VIC_SPXEXP = $D01D
VIC_BORDER = $D020
VIC_BG0    = $D021
VIC_SP0COL = $D027
FRAME_LINE = 251                ; below the screen (once a frame: PAL, NTSC)
CH_BLOCK = $A0                  ; a reversed space: the cell all colour
CIA1_PRA = $DC00                ; (ports.inc)
CIA1_ICR = $DC0D
VIC_CTRL1 = $D011
VIC_IRR   = $D019               ; (the raster IRQ)
VIC_IMR   = $D01A
SPR_DATA = $3000                ; the pointer's sprite (ports.inc)
BALL     = $3040                ; the balls' sprite
MAXB     = 32                   ; the balls, at most (a power of 2: sm_base)
DEF_N    = 24                   ;  at the start
HWN      = 7                    ; on sprites 0-6 (the pointer on 7)
SPR_H    = 22                   ; a sprite's lines and one: used again below
BALL_H   = 14                   ; the ball's own and two: written again from
MAXR     = 14                   ; the balls that ring, at most
KEY_CBM_Q = $AB                 ; C= + Q, as GETIN gives it
KEY_CBM_F = $BB                 ; C= + F
KEY_CLOSE = $FF                 ; (the close box clicked)
BAR_ROW  = 1
BAR_ROW2 = 2                    ; the sound's
STA_ROW  = 24

; the values at the start (R)
DEF_A = 30                      ; (tenths)
DEF_B = 20
DEF_P = 64                      ; 90 degrees
DEF_G = 24
DEF_S = 10
DEF_TONE = 5
DEF_DEC = 6
DEF_CHORD = 1                   ; MA

        .segment "ZEROPAGE"
cp:     .res 2                  ; (puts, value_key)
dp:     .res 2                  ; (puts: where on the screen)
sp:     .res 2                  ; a voice's registers, a SID's
sid_at_z = cp                   ; (sidfind.inc, at the start)
sid_of_z = dp
det_p    = dp                   ; (detect.inc, in sys_init)

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"               ; 10 SYS 2061
        prog_info "+PNCEIDGKH #T"

        .segment "CODE"

start:  jsr sys_init            ; what quit gives back (app.inc)
        lda VIC_MEMSETUP        ; the ROM's upper case and graphics set
                                ;  (the glyphs are drawn in it)
        and #$F1
        ora #$04
        sta VIC_MEMSETUP
        lda #COL_INK            ; (black or white: the glyphs in reversed
        sta VIC_BG0             ;  cells)
        lda #0
        sta full
        sta t
        sta mb_prev
        sta NDX
        sta quiet
        sta nballs
        lda app_caps
        and #CM_C128
        jsr sid_find
        jsr snd_init
        jsr defaults
        jsr mouse_init
        ldx #63                 ; the ball
:       lda ball,x
        sta BALL,x
        dex
        bpl :-
        ldx #HWN-1              ; the balls: the shape, in front, single
        lda #BALL/64            ;  colour, not expanded
:       sta SPR_PTRS,x
        dex
        bpl :-
        lda #0
        sta VIC_SPPRI
        sta VIC_SPMC
        sta VIC_SPXEXP
        sta VIC_SPYEXP
        sta VIC_SPXMSB
        sta VIC_SPREN
        jsr draw_screen
        jsr sm_start

; the loop: a frame, the balls moved, then the keys and the mouse
loop:   lda sm_new              ; the last ones shown?
        bne loop
        ldx #0                  ; t, atx, bty on
        ldy #0
:       clc
        lda t,x
        adc dt,x
        sta t,x
        lda t+1,x
        adc dt+1,x
        sta t+1,x
        inx
        inx
        cpx #6
        bne :-
        jsr move_balls
        jsr sm_build
        jsr sound
        jsr poll
        bcc loop

; quit: the sprites off, the screen and its colours as they were
quit:   jmp sys_quit            ; the machine as it was (app.inc)
QUIT_HOOK = 1
quit_hook:
        jsr snd_off
        lda #0
        sta sm_new              ; (the IRQ shows no balls any more)
        sta sm_n
        sta sm_en
        sta RPTFLG
        sta VIC_SPXMSB
        rts

; ---------------------------------------------------------------------------
; The sprites (0.10, the user: "more sprites for longer curves"): 32 balls on
; sprites 0-6, each used again further down. Not spritemux.inc: at 24 its
; list takes most of a frame; here all are alike (one shape, 12 lines high
; of a sprite's 21), so the sprites just take turns, a ball's written as
; soon as the one before it on that sprite is past its own lines.
;
; sm_build (each frame): the balls sorted by y (bky: insertion sort on the
; last order), given sprites 0-6 in turn (t_h), into the tables not being shown
; (sm_base 0 or MAXB): t_x, t_m (bit 8, as the sprite's bit), t_y, t_c,
; t_l the line to write it at. A ball whose sprite is not free by its top is
; left out and comes first among its neighbours in the next frame (dropped:
; they take turns). sm_irq: at FRAME_LINE the tables just made taken, the
; first seven written, the pointer, the KERNAL's IRQ; then each ball at its
; line.

sm_start:
        lda #0
        sta sm_n
        sta sm_new
        sta sm_base
        sta sm_end
        sta sm_i
        sta sm_en
        sei
        lda #<sm_irq
        sta CINV
        lda #>sm_irq
        sta CINV+1
        lda #$7F                ; CIA 1's timer IRQ off: the raster drives
        sta CIA1_ICR            ;  the KERNAL's (sys_back puts it back)
        lda CIA1_ICR
        lda #FRAME_LINE
        sta VIC_RASTER
        lda VIC_CTRL1
        and #$7F
        sta VIC_CTRL1
        lda #1
        sta VIC_IMR
        sta VIC_IRR
        cli
        rts

.macro sm_put                   ; ball X (its place in the tables) written
        ldy t_h2,x
        lda t_x,x
        sta VIC_SP0X,y
        lda t_y,x
        sta VIC_SP0Y,y
        ldy t_h,x
        lda t_c,x
        sta VIC_SP0COL,y
        lda VIC_SPXMSB
        and t_not,x
        ora t_m,x
        sta VIC_SPXMSB
        inx
.endmacro

sm_irq: lda #1
        sta VIC_IRR
        ldx sm_i
        cpx sm_end
        beq @frame
@w:     sm_put
        cpx sm_end
        beq @last
        lda t_l,x               ; the next: now, or an IRQ at its line
        sec
        sbc VIC_RASTER
        bcc @w
        cmp #3
        bcc @w
        lda t_l,x
@set:   sta VIC_RASTER
        stx sm_i
        jmp IRQ_END
@last:  lda #FRAME_LINE
        bne @set

@frame: lda sm_new              ; the tables just made
        beq :+
        lda sm_base
        eor #MAXB
        sta sm_base
        lda sm_nn
        sta sm_n
        lda sm_nen
        sta sm_en
        lda #0
        sta sm_new
:       lda VIC_SPREN
        and #PTR_BIT
        ora sm_en
        sta VIC_SPREN
        lda sm_base
        tax
        clc
        adc sm_n
        sta sm_end
        lda sm_n
        cmp #HWN
        bcc :+
        lda #HWN
:       sta sm_c
@f:     lda sm_c
        beq :+
        dec sm_c
        sm_put
        jmp @f
:       stx sm_i
        lda #FRAME_LINE
        cpx sm_end
        beq :+
        lda t_l,x
:       sta VIC_RASTER
        jsr mouse_frame
        jmp KEY

sm_build:
        ldx #1                  ; the sort
        cpx nballs
        bcs @sd
@i:     ldy sm_ord,x
        sty sm_b
        lda bky,y
        sta sm_k
        stx sm_x
@j:     ldy sm_ord-1,x
        lda sm_k
        cmp bky,y
        bcs @put
        tya
        sta sm_ord,x
        dex
        bne @j
@put:   lda sm_b
        sta sm_ord,x
        ldx sm_x
        inx
        cpx nballs
        bcc @i
@sd:    lda nballs              ; the first seven: as they are
        sta sm_left
        lda #0
        sta sm_x
        lda sm_base
        eor #MAXB
        tax                     ; X: the place in the tables
        clc
        adc #HWN
        sta sm_k
@n:     ldy sm_x
        lda sm_ord,y
        tay                     ; Y: the ball
        cpx sm_k
        bcc @ok
        lda by,y                ; the one seven before it on its sprite:
        sec                     ;  past by its top?
        sbc t_y-HWN,x
        bcc @drop
        cmp #SPR_H
        bcc @drop
        lda t_y-HWN,x
        adc #BALL_H-1           ; (C set)
        sta t_l,x
@ok:    lda by,y
        sta t_y,x
        lda bx,y
        sta t_x,x
        lda bcol,y
        sta t_c,x
        lda bxh,y
        beq :+
        lda t_bit,x
:       sta t_m,x
        lda #0
        sta dropped,y
        inx
@m:     inc sm_x
        dec sm_left
        bne @n
        txa                     ; how many, and the sprites on
        and #MAXB-1
        bne :+
        lda #MAXB               ; (all 32; never none)
:       sta sm_nn
        cmp #HWN
        bcc :+
        lda #HWN
:       tax
        lda en_t,x
        sta sm_nen
        inc sm_new
        rts
@drop:  lda #DROP_Y
        sta dropped,y
        jmp @m

DROP_Y  = 6                     ; a ball left out: as so many lines higher
; by the place: its sprite, x 2, its bit, the others'
t_h:    .repeat 2*MAXB, i
        .byte (i .mod MAXB) .mod HWN
        .endrepeat
t_h2:   .repeat 2*MAXB, i
        .byte 2 * ((i .mod MAXB) .mod HWN)
        .endrepeat
t_bit:  .repeat 2*MAXB, i
        .byte 1 << ((i .mod MAXB) .mod HWN)
        .endrepeat
t_not:  .repeat 2*MAXB, i
        .byte <~(1 << ((i .mod MAXB) .mod HWN))
        .endrepeat
en_t:   .byte 0, 1, 3, 7, 15, 31, 63, 127

; set_n: A balls: their order, their colours (the rainbow along all of them),
; which of them ring and hum (spread along the curve)
set_n:  sta nballs
        ldx #MAXB-1
        lda #0
:       sta dropped,x
        dex
        bpl :-
        ldx #0
        ldy #0
        lda #0
@o:     sta sm_k                ; i x NCOL / nballs
        txa
        sta sm_ord,x
        lda ball_col,y
        sta bcol,x
        lda sm_k
        clc
        adc #NCOL
:       cmp nballs
        bcc :+
        sbc nballs
        iny
        bne :-
:       inx
        cpx nballs
        bcc @o
        ldx nsid                ; the balls that ring: at most all
        lda nrng_t-1,x
        cmp nballs
        bcc :+
        lda nballs
:       sta nrng
        sta tmp
        ldx #0
        jsr spread
        lda nhum
        sta tmp
        ldx #MAXR
        jsr spread
        lda #1                  ; (no sound from the change itself)
        sta fresh
        rts
; spread: ring_b+X ...: tmp of them, i x nballs / tmp
spread: ldy tmp
        sty mt
        ldy #0
        lda #0
@l:     pha
        tya
        sta ring_b,x
        pla
        clc
        adc nballs
:       cmp tmp
        bcc :+
        sbc tmp
        iny
        bne :-
:       inx
        dec mt
        bne @l
        rts
hum_b   = ring_b + MAXR

; ---------------------------------------------------------------------------
; Quitting: the machine as it was (common/app.inc)

APP_DETECT = 1                  ; the C128 too, without xdos64 (sid_find)
APP_QUITFX = $4000              ; the TV off on quitting: 6 pages lent (past the BSS)
        .include "app.inc"

; move_balls: ball i i GAPs behind: x from atx + PHASE, y from bty; ix, iy: each
; ball's places in the tables (the sound's)
move_balls:
        clc
        lda atx+1
        adc phase
        sta cx
        ldx nballs
        dex
@ball:  lda bty+1
        sec
        sbc oy,x
        sta iy,x
        tay
        lda lj_y,y
        sta by,x
        sec                     ; (the sort's: one left out goes first)
        sbc dropped,x
        sta bky,x
        lda cx
        sec
        sbc ox,x
        sta ix,x
        tay
        lda lj_xlo,y
        sta bx,x
        lda lj_xhi,y
        sta bxh,x
        dex
        bpl @ball
        rts

; gaps: ox, oy: how far each ball is behind the first, across and down
gaps:   lda #0
        sta cx
        sta cx+1
        sta cy
        sta cy+1
        tax
@g:     lda cx+1
        sta ox,x
        lda cy+1
        sta oy,x
        clc
        lda cx
        adc gx
        sta cx
        lda cx+1
        adc gx+1
        sta cx+1
        clc
        lda cy
        adc gy
        sta cy
        lda cy+1
        adc gy+1
        sta cy+1
        inx
        cpx #MAXB
        bne @g
        rts

; recalc: what follows from the values: dt the steps of t, atx, bty a frame,
; gx, gy a gap's; then the sound's (snd_set). A whole A (B): atx (bty) is A t
; again, so the figure is the one PHASE says
recalc: lda #0                  ; t's step: SPEED/10 x 256
        ldy #1
        ldx speed
        jsr mul10
        sta dt
        sty dt+1
        ldx fa
        jsr mul10
        sta dpx
        sty dpx+1
        lda dt
        ldy dt+1
        ldx fb
        jsr mul10
        sta dpy
        sty dpy+1
        lda gap                 ; GAP x 64
        lsr a
        ror tmp
        lsr a
        ror tmp
        tay
        lda tmp
        and #$C0
        sta gt
        sty gt+1
        ldx fa
        jsr mul10
        sta gx
        sty gx+1
        lda gt
        ldy gt+1
        ldx fb
        jsr mul10
        sta gy
        sty gy+1
        jsr gaps
        ldx fa
        jsr whole
        bne :+
        lda t
        ldy t+1
        jsr mul10
        sta atx
        sty atx+1
:       ldx fb
        jsr whole
        bne :+
        lda t
        ldy t+1
        jsr mul10
        sta bty
        sty bty+1
:       jmp snd_set
; whole: Z set: X is so many tens (X kept)
whole:  txa
        sec
:       sbc #10
        beq :+
        bcs :-
:       rts

; mul10: A/Y (low, high) = A/Y x X / 10 (rounded down; its low 16 bits)
mul10:  jsr mul
        ldx #24                 ; prod / 10
        lda #0
@d:     asl prod
        rol prod+1
        rol prod+2
        rol a
        cmp #10
        bcc :+
        sbc #10
        inc prod
:       dex
        bne @d
        lda prod
        ldy prod+1
        rts
; mul: prod (24 bits) = A/Y x X
mul:    sta mt
        sty mt+1
        stx mx
        lda #0
        sta mt+2
        sta prod
        sta prod+1
        sta prod+2
@m:     lsr mx
        bcc :+
        clc
        lda prod
        adc mt
        sta prod
        lda prod+1
        adc mt+1
        sta prod+1
        lda prod+2
        adc mt+2
        sta prod+2
:       asl mt
        rol mt+1
        rol mt+2
        lda mx
        bne @m
        rts

; ---------------------------------------------------------------------------
; The sound (0.10, the user: "add some sounds corresponding to the motion";
; then "sound for each ball", "up to 24 voices"), on all the SIDs there are:
; the curve is two frequencies, so they are heard, by balls spread along it:
;   the hums: A times the KEY's note (every other one) or B times it: 3:2 a
;     fifth, 2:1 an octave; the later ones an octave and more up; the pulse
;     as wide as its ball is across, or down; the filter of its SID opens
;     as the ball goes up. HUM: how loud, 0 none
;   the plucks, where a ball turns: at the left and right A's note, at the
;     top and bottom B's, two octaves up, each its own note of CHORD.
;     DEC: how long it rings
; By the SIDs, 1 to 8 (nhum_t, nplk_t, nrng_t): 2 hums and a pluck that 7
; balls share, 2 and 4, 2 and 7, 5 and 7, 7 and 8, 8 and 10, 9 and 12, 10 and
; 14 (24 voices, 14 balls ringing). The voices go round the SIDs, so with
; two they are left and right.
; Standing still it is silent; MUTE: off.

VOICES  = 3*SID_MAX
snd_init:
        ldx nsid
        lda nhum_t-1,x
        sta nhum
        lda nplk_t-1,x
        sta nplk
        clc
        adc nhum
        sta nvoice
        ldx #0                  ; voice X: SID X mod nsid, its voice X / nsid
        stx tmp
@s:     ldy #0
@v:     lda sid_lo,y
        clc
        adc tmp
        sta v_lo,x
        lda sid_hi,y
        sta v_hi,x
        inx
        cpx nvoice
        beq @f
        iny
        cpy nsid
        bcc @v
        lda tmp
        adc #7-1                ; (C set)
        sta tmp
        bcc @s
@f:     ldy #SID_MAX-1          ; the voices of each that are hums: filtered
        lda #0
:       sta fmask,y
        dey
        bpl :-
        ldx #0
        lda #1
        sta tmp
@m:     ldy #0
@n:     lda fmask,y
        ora tmp
        sta fmask,y
        inx
        cpx nhum
        beq @q
        iny
        cpy nsid
        bcc @n
        asl tmp
        bne @m
@q:     jsr snd_off
        ldx nsid                ; the volume, the filter
@c:     jsr sid_ptr
        lda fmask,x
        ora #$20
        ldy #$17
        sta (sp),y
        lda #$1F
        iny
        sta (sp),y
        txa
        bne @c
        rts
nhum_t: .byte 2, 2, 2, 5, 7, 8, 9, 10
nplk_t: .byte 1, 4, 7, 7, 8, 10, 12, 14
nrng_t: .byte 7, 7, 7, 7, 8, 10, 12, 14
        .assert MAXR = 14, error, "nrng_t"

; sid_ptr: X one less, sp SID X
sid_ptr:
        dex
        lda sid_lo,x
        sta sp
        lda sid_hi,x
        sta sp+1
        rts
snd_off:
        ldx nsid                ; every register of every SID 0
@c:     jsr sid_ptr
        ldy #$18
        lda #0
:       sta (sp),y
        dey
        bpl :-
        txa
        bne @c
        rts

; v_ptr: sp voice X
v_ptr:  lda v_lo,x
        sta sp
        lda v_hi,x
        sta sp+1
        rts

; snd_set: the notes and the envelopes, from the values
snd_set:
        ldx key_n               ; A's note and B's
        lda key_lo,x
        ldy key_hi,x
        ldx fa
        jsr mul10
        sta na
        sty na+1
        ldx key_n
        lda key_lo,x
        ldy key_hi,x
        ldx fb
        jsr mul10
        sta nb
        sty nb+1
        lda chord               ; the balls' plucks: X from here in chords
        asl a
        asl a
        asl a
        sta ch_at
        ldy #0
        sty ball_n
@p:     ldx ch_at
        lda chords,x
        tax
        lda na
        ldy na+1
        jsr mul16
        ldx ball_n
        sta pa_lo,x
        tya
        sta pa_hi,x
        ldx ch_at
        lda chords,x
        tax
        lda nb
        ldy nb+1
        jsr mul16
        ldx ball_n
        sta pb_lo,x
        tya
        sta pb_hi,x
        inc ch_at
        inc ball_n
        lda ball_n              ; (the chord again from the 8th)
        cmp #7
        bne :+
        lda ch_at
        sbc #7
        sta ch_at
:       ldx ball_n
        cpx #MAXR
        bne @p
        ldx #0                  ; the hums
@h:     stx ball_n
        lda hum_x,x
        pha
        txa
        lsr a
        pla
        tax
        lda na
        ldy na+1
        bcc :+
        lda nb
        ldy nb+1
:       jsr mul16
        sta mt
        sty mt+1
        ldx ball_n
        jsr v_ptr
        ldy #0
        lda mt
        sta (sp),y
        iny
        lda mt+1
        sta (sp),y
        ldy #5                  ; slow to come, slow to go
        lda #$88
        sta (sp),y
        iny
        lda hum
        asl a
        asl a
        asl a
        asl a
        ora #8
        sta (sp),y
        inx
        cpx nhum
        bne @h
@k:     jsr v_ptr               ; the plucks
        ldy #5
        lda dec_n
        clc
        adc #3
        sta (sp),y
        iny
        lda #0
        sta (sp),y
        inx
        cpx nvoice
        bne @k
        lda hum                 ; louder: the hums come again (an envelope
        cmp hum_was             ;  does not go up by itself)
        beq :+
        sta hum_was
        inc regate
:       rts
; mul16: A/Y = A/Y x X / 16, an octave down until it fits
mul16:  jsr mul
        ldx #4
@s:     lsr prod+2
        ror prod+1
        ror prod
        dex
        bne @s
@o:     lda prod+2
        beq :+
        lsr prod+2
        ror prod+1
        ror prod
        jmp @o
:       lda prod
        ldy prod+1
        rts

; sound: once a frame
sound:  ldx #$40                ; the hums' gates: it moves, and is wanted
        lda quiet
        bne :+
        lda speed
        beq :+
        lda hum
        beq :+
        lda regate
        bne :+
        inx
:       stx gate
        lda #0
        sta regate
        inc half                ; (the pulses and the filters: every other
        ldx #0                  ;  one, turn about)
@h:     jsr v_ptr
        ldy #4
        lda gate
        sta (sp),y
        txa                     ; (pairs: A's and B's)
        lsr a
        eor half
        lsr a
        bcs @hn
        txa                     ; the pulse: $200 + 8 x the height at its
        lsr a                   ;  place across (A's), down (B's)
        ldy hum_b,x
        lda ix,y
        bcc :+
        lda iy,y
:       tay
        lda #0
        sta mt+1
        lda lj_y,y
        asl a
        rol mt+1
        asl a
        rol mt+1
        asl a
        rol mt+1
        ldy #2
        sta (sp),y
        lda mt+1
        clc
        adc #2
        iny
        sta (sp),y
@hn:    inx
        cpx nhum
        bne @h
        ldx nsid                ; the filters: SID X's by hum X's ball
@f:     jsr sid_ptr             ; (SID X's: hum X's ball)
        cpx nhum
        bcs @fn
        txa
        eor half
        lsr a
        bcs @fn
        ldy hum_b,x
        lda iy,y
        tay                     ; the higher the brighter
        lda lj_y,y
        eor #$FF
        lsr a
        ldy tone
        clc
        adc tone_t,y
        ldy #$16
        sta (sp),y
@fn:    txa
        bne @f
        ldx #0                  ; the ends: at 64 and 192, where bit 7 of
@e:     ldy ring_b,x            ;  the place + 64 changes
        lda ix,y
        clc
        adc #64
        asl a
        lda #0
        rol a
        sta sn_e
        lda iy,y
        clc
        adc #64
        asl a
        rol sn_e
        lda edges,x
        eor sn_e
        beq @en
        tay
        lda sn_e
        sta edges,x
        lda speed               ; (PHASE turned by hand: no)
        beq @en
        lda quiet
        ora fresh
        bne @en
        cpy #2                  ; across (at a corner too), or down
        lda pb_lo,x
        ldy pb_hi,x
        bcc :+
        lda pa_lo,x
        ldy pa_hi,x
:       sta mt
        sty mt+1
        stx ball_n
        txa                     ; the ball's voice, or its share of one
:       cmp nplk
        bcc :+
        sbc nplk
        bcs :-
:       adc nhum                ; (C clear)
        tax
        jsr v_ptr
        ldy #0
        lda mt
        sta (sp),y
        iny
        lda mt+1
        sta (sp),y
        ldy #4
        lda #$10
        sta (sp),y
        lda #$11
        sta (sp),y
        ldx ball_n
@en:    inx
        cpx nrng
        beq @nx9
        jmp @e
@nx9:
        lda #0
        sta fresh
        rts

; the KEY's notes: C-2 (65 Hz) to B-2 on PAL
key_lo: .lobytes 1114, 1180, 1250, 1325, 1404, 1487, 1576, 1669, 1769, 1874, 1985, 2103
key_hi: .hibytes 1114, 1180, 1250, 1325, 1404, 1487, 1576, 1669, 1769, 1874, 1985, 2103
; the balls' plucks, x 16 (64: two octaves up; a chord up and down again)
NCHORD = 5
chords: .byte 64, 64, 64, 64, 64, 64, 64, 0             ; 1
        .byte 64, 80, 96, 128, 96, 80, 64, 0            ; MA
        .byte 64, 77, 96, 128, 96, 77, 64, 0            ; MI
        .byte 64, 96, 128, 192, 128, 96, 64, 0          ; 5
        .byte 32, 64, 128, 64, 32, 64, 128, 0           ; 8
hum_x:  .byte 16, 16, 32, 32, 48, 48, 64, 64, 96, 96
tone_t: .byte 0, 4, 8, 12, 16, 20, 40, 64, 96, 128

; poll: RUN/STOP, a key, the mouse; carry set: quit
poll:   lda STKEY               ; RUN/STOP: out of full screen, else quit
        cmp #$7F
        bne @key
:       lda STKEY               ; (let go first)
        cmp #$7F
        beq :-
        lda full
        beq @quit
@fs:    jmp @full
@quit:  sec
        rts
@key:   jsr GETIN
        bne @k1
        jsr mouse               ; a click: as its key
        bcs @k2
        clc
        rts
@k1:    ldx #0                  ; (only a value's letter repeats: value_key)
        stx RPTFLG
@k2:    cmp #'Q'
        beq @quit
        cmp #KEY_CBM_Q
        beq @quit
        cmp #KEY_CLOSE
        beq @quit
        cmp #'F'
        beq @fs
        cmp #KEY_CBM_F
        beq @fs
        cmp #' '
        bne @r
        lda speed               ; stop, or on at the speed it had
        beq @go
        sta speed_go
        lda #0
        sta speed
        jsr recalc
        jmp @show
@go:    lda speed_go
        bne :+
        lda #DEF_S              ; (stopped by S to 0)
:       sta speed
        jsr recalc
        jmp @show
@r:     cmp #'M'
        bne :+
        lda quiet
        eor #1
        sta quiet
        jmp @show
:       cmp #'1'                ; 1-9: A, whole; shifted (! ... )): B
        bcc @sh
        cmp #'9'+1
        bcs :++
        and #$0F
        jsr tens
        sta fa
:       jsr recalc
        jmp @show
@sh:    cmp #'!'
        bcc :+
        cmp #')'+1
        bcs :+
        and #$0F
        jsr tens
        sta fb
        bne :-
:       cmp #'N'
        bne :+
        jsr random
        jmp @show
:       cmp #'R'
        bne :+
        jsr defaults
        jmp @show
:       cmp #'+'                ; a ball more, one less
        beq @more
        cmp #'-'
        bne @vk
        ldx nballs
        dex
        bne @bn
@same:  clc
        rts
@more:  ldx nballs
        inx
        cpx #MAXB+1
        bcs @same
@bn:    lda #$80                ; (held: it goes on)
        sta RPTFLG
        txa
        jsr set_n
        jmp @show
@vk:    jsr value_key           ; a value's letter, shifted or not
@show:  jsr draw_bar
        clc
        rts
@full:  lda full                ; full screen, or back
        eor #1
        sta full
        jsr draw_screen
        clc
        rts

; value_key: A = a key: the letter of a value raises it, shifted lowers it
; (each round at its ends)
value_key:
        ldx #$FF                ; X: 1 up, $FF down
        cmp #$C1                ; shifted letters ($C1-$DA)
        bcc :+
        and #$7F
        bne :++
:       ldx #1
:       stx dir
        ldy #NVAL-1
:       cmp val_key,y
        beq @val
        dey
        bpl :-
        rts
@val:   lda #$80                ; (held: it goes on)
        sta RPTFLG
        lda val_lo,y            ; the value
        sta cp
        lda #>fa                ; (all in one page: val_lo)
        sta cp+1
        tya
        tax
        ldy #0
        lda (cp),y
        clc
        adc dir
        cpx #2                  ; PHASE: all 256
        beq @put
        cmp val_min,x
        bmi @top
        cmp val_max,x
        beq @put
        bcc @put
        lda val_min,x           ; past the top: the lowest
        bpl @put
@top:   lda val_max,x           ; past the bottom: the highest
@put:   sta (cp),y
        cpx #4                  ; SPEED: kept for SPACE too
        bne :+
        sta speed_go
:       jmp recalc
; tens: A x 10
tens:   asl a
        sta tmp
        asl a
        asl a
        adc tmp                 ; (C clear)
        rts

; random: N: another figure: A and B whole, 1-9 (not both the same), PHASE,
; GAP; the speed and the sound stay
random: jsr rnd
        and #15
        cmp #9
        bcs random
        adc #1
        jsr tens
        sta fa
:       jsr rnd
        and #15
        cmp #9
        bcs :-
        adc #1
        jsr tens
        cmp fa
        beq :-
        sta fb
        jsr rnd
        and #$F0
        sta phase
        jsr rnd
        and #63
        clc
        adc #4
        sta gap
        jmp recalc
rnd:    lda seed                ; (a byte's shift register, the raster in it)
        asl a
        bcc :+
        eor #$1D
:       eor VIC_RASTER
        bne :+
        lda #$A5
:       sta seed
        rts

; defaults: the values at the start
defaults:
        lda #DEF_N
        jsr set_n
        lda #DEF_A
        sta fa
        lda #DEF_B
        sta fb
        lda #DEF_P
        sta phase
        lda #DEF_G
        sta gap
        lda #DEF_S
        sta speed
        sta speed_go
        lda #0
        sta key_n
        lda #DEF_TONE
        sta tone
        lda #DEF_DEC
        sta dec_n
        lda #DEF_CHORD
        sta chord
        lda #7                  ; (softer when there are many)
        ldx nhum
        cpx #3
        bcc :+
        lda #5
        cpx #7
        bcc :+
        lda #4
:       sta hum
        ldx #7                  ; from the start of the curve
        lda #0
:       sta t,x
        dex
        bpl :-
        jmp recalc

; mouse: the pointer follows the mouse; a click on a button: carry set, A
; its key (shifted: the right button), a click on the close box KEY_CLOSE
mouse:  jsr mouse_get
        lda mdx                 ; (mouse_get: the IRQ moved the pointer)
        ora mdy
        beq @still
        lda mouse_on
        bne @move
        inc mouse_on
        jsr pointer_on
@move:
@still: jsr wheel_key           ; the wheel: the value under the pointer,
        bcs @wk                 ;  in the window a ball more, one less
        lda wheel
        beq :++
        ldx #'+'
        ora #0
        bmi :+
        ldx #'-'
:       txa
        sec
        rts
:
        lda in_p1               ; the buttons pressed now (not before)
        and #MB_LEFT|MB_RIGHT
        tax
        eor mb_prev
        stx mb_prev
        sta tmp
        txa
        and tmp
        beq @no
        sta tmp                 ; (the button)
        lda mouse_on
        beq @no
        lda full
        bne @no
        jsr mouse_cell
        lda mc_row
        bne :+
        lda mc_col              ; the close box
        bne @no
        lda #KEY_CLOSE
        sec
        rts
:       ldx mc_col
        cmp #BAR_ROW2
        bne :+
        lda bar_key2,x
        jmp @bk
:       cmp #STA_ROW            ; + and - in the status line
        bne :+
        lda #'+'
        cpx #1
        beq @wk1
        lda #'-'
        cpx #3
        bne @no
@wk1:   sec
        rts
:       cmp #BAR_ROW
        bne @no
        ldx mc_col
        lda bar_key,x           ; the button there (0: none)
@bk:    beq @no
        ldx tmp
        cpx #MB_RIGHT
        bne :+
        ora #$80                ; the right button: as shifted
:       sec
@wk:    rts
@no:    clc
        rts

; draw_screen: solid cells in the paper's colour; unless full, the title
; bar (the close box, the title, stripes), the button bar and the status
; line
draw_screen:
        ldx #0
:       lda #CH_BLOCK
        sta SCREEN,x
        sta SCREEN+$100,x
        sta SCREEN+$200,x
        sta SCREEN+$2E8,x
        lda #COL_PAPER
        sta COLRAM,x
        sta COLRAM+$100,x
        sta COLRAM+$200,x
        sta COLRAM+$2E8,x
        inx
        bne :-
        lda full
        beq :+
        lda #COL_PAPER          ; full screen: the curve alone
        sta VIC_BORDER
        rts
:       lda #COL_FRAME
        sta VIC_BORDER
        ldx #39
:       lda #CH_STRIPES
        sta SCREEN,x
        lda #COL_TITLE_ROM
        sta COLRAM,x
        dex
        bpl :-
        lda #CH_CLOSE
        sta SCREEN
        lda #COL_CLOSE          ; the close box's own colour
        sta COLRAM
        lda #CH_BLOCK
        sta SCREEN+1
        lda #<(SCREEN+2)
        sta dp
        lda #>(SCREEN+2)
        sta dp+1
        lda #<txt_title
        ldy #>txt_title
        jsr puts
        lda #<(SCREEN+STA_ROW*40+1) ; the status line
        sta dp
        lda #>(SCREEN+STA_ROW*40+1)
        sta dp+1
        lda #<txt_help
        ldy #>txt_help
        jsr puts
        lda nvoice              ; "14 VOICES"
        jsr two
        sta SCREEN+STA_ROW*40+32
        txa
        ora #$80
        cmp #'0'+$80
        beq :+
        sta SCREEN+STA_ROW*40+31
:       lda SCREEN+STA_ROW*40+32
        ora #$80
        sta SCREEN+STA_ROW*40+32
        ldx #39
        lda #COL_BTN
:       sta COLRAM+STA_ROW*40,x
        dex
        bpl :-
        ; (on to draw_bar)

; draw_bar: the button bar, each button with its value (the values
; written into bar first): ^ the next letter a key's, a space the paper
draw_bar:
        lda full
        beq :+
        rts
:       lda nballs              ; the status line's
        jsr two
        ora #$80
        sta SCREEN+STA_ROW*40+12
        txa
        ora #$80
        cmp #'0'+$80
        bne :+
        lda #CH_BLOCK
:       sta SCREEN+STA_ROW*40+11
        lda fa
        jsr two
        stx v_a
        sta v_a+2
        lda fb
        jsr two
        stx v_b
        sta v_b+2
        lda speed
        jsr two
        stx v_s
        sta v_s+2
        lda gap
        jsr two
        stx v_g
        sta v_g+1
        lda #<1800              ; the phase in degrees: x 180 / 128
        ldy #>1800
        ldx phase
        jsr mul10
        asl a
        tya
        rol a
        ldy #0
        bcc :+
        iny
:       ldx #'0'-1              ; (Y A: 0-358)
@h:     inx
        sec
        sbc #100
        bcs @h
        dey
        bpl @h
        adc #100
        stx v_p
        jsr two
        stx v_p+1
        sta v_p+2
        lda key_n
        asl a
        tax
        lda key_t,x
        sta v_k
        lda key_t+1,x
        sta v_k+1
        lda chord
        asl a
        tax
        lda chord_t,x
        sta v_c
        lda chord_t+1,x
        sta v_c+1
        lda tone
        ora #'0'
        sta v_t
        lda dec_n
        ora #'0'
        sta v_d
        lda hum
        ora #'0'
        sta v_h
        ldx #0                  ; X: the text, Y: the column, or 40 more
        ldy #0
        jsr bar_line
        ldx #bar2-bar
        ldy #40
        jsr bar_line
        lda quiet               ; MUTE lit when it is on
        beq :+
        lda #COL_ON
        ldx #3
@lit:   sta COLRAM+BAR_ROW2*40,x
        dex
        bpl @lit
:       rts

bar_line:
        lda #0
        sta key
        sta kcol
@n:     lda bar,x
        beq @rest
        inx
        cmp #'^'
        bne :+
        lda bar,x               ; ^X: the button's key is X
        sta key
        lda #COL_KEY
        sta kcol
        bne @n
:       cmp #' '
        bne :+
        lda key                 ; (KEY:C and a space: the button's)
        beq @sp
        lda bar,x
        beq @sp
        cmp #'^'
        beq @sp
        lda #' '
        bne :+
@sp:    lda #CH_BLOCK           ; between buttons: the paper, no key
        sta SCREEN+BAR_ROW*40,y
        lda #COL_PAPER
        sta COLRAM+BAR_ROW*40,y
        lda #0
        sta key
        sta bar_key,y
        iny
        bne @n
:       jsr scr_rev
        sta SCREEN+BAR_ROW*40,y
        lda kcol                ; a key's letter, or the button
        bne :+
        lda #COL_BTN
:       sta COLRAM+BAR_ROW*40,y
        lda #0
        sta kcol
        lda key
        sta bar_key,y
        iny
        bne @n
@rest:  cpy #40                 ; the rest of the row: paper
        beq @r
        cpy #80
        beq @r
        lda #CH_BLOCK
        sta SCREEN+BAR_ROW*40,y
        lda #COL_PAPER
        sta COLRAM+BAR_ROW*40,y
        lda #0
        sta bar_key,y
        iny
        bne @rest
@r:     rts

; two: A (0-99): X its tens, A its ones, as digits
two:    ldx #'0'-1
        sec
:       inx
        sbc #10
        bcs :-
        adc #'0'+10
        rts

; puts: the text at A/Y ($00 at its end) on the screen at dp, reversed
; (the cell the colour RAM's)
puts:   sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        beq :+
        jsr scr_rev
        sta (dp),y
        iny
        bne :-
:       rts

; scr_rev: ASCII to a reversed screen code
scr_rev:
        cmp #$40
        bcc :+
        and #$3F
:       ora #$80
        rts

txt_title: .byte "LISSAJOUS  V", LISSAJOUS_VERSION, " ", 0
txt_help:  .byte "+ - BALLS:    N NEW  R FIRST     VOICES", 0

; the button bar: the values written in (draw_bar)
bar:    .byte "^A:"
v_a:    .byte "3.0 ^B:"
v_b:    .byte "2.0 ^PH:"
v_p:    .byte "090 ^GAP:"
v_g:    .byte "24 ^SPEED:"
v_s:    .byte "1.0 ^QUIT", 0
        .assert * - bar - 7 <= 40, error, "the button bar: more than 40"
bar2:   .byte "^MUTE ^KEY:"     ; (the sound's)
v_k:    .byte "C  ^TONE:"
v_t:    .byte "5 ^DEC:"
v_d:    .byte "6 ^CHORD:"
v_c:    .byte "MA ^HUM:"
v_h:    .byte "7", 0
        .assert * - bar2 - 7 <= 40, error, "the second bar: more than 40"
key_t:   .byte "C C#D D#E F F#G G#A A#B "
chord_t: .byte "1 MAMI5 8 "

; the values the keys change: A B PHASE GAP SPEED
NVAL = 10
val_key: .byte 'A', 'B', 'P', 'G', 'S', 'K', 'T', 'D', 'C', 'H'
val_lo:  .byte <fa, <fb, <phase, <gap, <speed, <key_n, <tone, <dec_n, <chord, <hum
val_min: .byte 1, 1, 0, 0, 0, 0, 0, 0, 0, 0
val_max: .byte 99, 99, 0, 99, 99, 11, 9, 9, NCHORD-1, 9

; the balls' colours: a rainbow, along all of them (set_n)
NCOL     = 10
ball_col: .byte 2, 10, 8, 7, 13, 5, 3, 14, 6, 4

; a ball, 12 x 12 pixels at the sprite's top left
ball:   .byte $0F,$00,0, $3F,$C0,0, $7F,$E0,0, $7F,$E0,0, $FF,$F0,0, $FF,$F0,0
        .byte $FF,$F0,0, $FF,$F0,0, $7F,$E0,0, $7F,$E0,0, $3F,$C0,0, $0F,$00,0
        .res 64 - 36, 0

        .include "lissajous_tab.inc"
PORTS_IRQ = 1                   ; the pointer moved by the IRQ (sm_irq)
PORTS_WHEEL = 1
        .include "ports.inc"
        .include "wheelkey.inc"
        .include "sidfind.inc"
wk_keys = val_key
WK_N = NVAL

        .segment "BSS"
; the values (in one page: value_key reaches them through val_lo)
fa:      .res 1                 ; A, 1-99 tenths
fb:      .res 1                 ; B
phase:   .res 1                 ; PH, 0-255
gap:     .res 1                 ; GAP, 0-99
speed:   .res 1                 ; SPEED, 0-99 tenths
key_n:   .res 1                 ; KEY, 0-11
tone:    .res 1                 ; TONE, 0-9
dec_n:   .res 1                 ; DEC, 0-9
chord:   .res 1                 ; CHORD, 0-NCHORD-1
hum:     .res 1                 ; HUM, 0-9
        .assert >fa = >hum, error, "the values: not in one page"
speed_go: .res 1                ; the speed SPACE goes on at
t:       .res 2                 ; (these three in order, as dt's)
atx:      .res 2                 ; A t, B t: 256ths, the fraction first
bty:      .res 2
         .res 2                 ; (defaults clears 8)
dt:      .res 2                 ; their steps a frame
dpx:     .res 2
dpy:     .res 2
gt:      .res 2                 ; a gap in t, across, down
gx:      .res 2
gy:      .res 2
ox:      .res MAXB              ; each ball behind the first by (gaps)
oy:      .res MAXB
cx:      .res 2                 ; (move_balls, gaps)
cy:      .res 2
ix:      .res MAXB              ; the balls' places in the tables
iy:      .res MAXB
ball_n:  .res 1
prod:    .res 3                 ; (mul)
mt:      .res 3
mx:      .res 1
dir:     .res 1
tmp:     .res 1
key:     .res 1
kcol:    .res 1
full:    .res 1                 ; 1: full screen, the curve alone
mb_prev: .res 1                 ; the buttons, as last seen
seed:   .res 1
quiet:  .res 1                  ; 1: no sound
edges:  .res MAXR               ; each ringing ball's halves (sound)
sn_e:   .res 1
nsid:   .res 1
nhum:   .res 1                  ; the voices that hum, that pluck, all
nplk:   .res 1
nvoice: .res 1
v_lo:   .res VOICES             ; each voice's registers
v_hi:   .res VOICES
fmask:  .res SID_MAX
na:     .res 2                  ; A's note, B's
nb:     .res 2
ch_at:  .res 1
pa_lo:  .res MAXR              ; each ringing ball's plucks
pa_hi:  .res MAXR
pb_lo:  .res MAXR
pb_hi:  .res MAXR
gate:   .res 1
half:   .res 1
hum_was: .res 1
regate: .res 1
sf_v:   .res SF_VARS            ; (sidfind.inc)
nballs: .res 1                  ; the balls, 1-MAXB
nrng:   .res 1                  ; those that ring
fresh:  .res 1                  ; 1: set_n: the ends found again, silently
ring_b: .res MAXR+10            ; which ball: each that rings, each hum's
bx:     .res MAXB               ; each ball: the sprite's x, bit 8, y; the
bxh:    .res MAXB               ;  y it is sorted by; its colour; left out
by:     .res MAXB
bky:    .res MAXB
bcol:   .res MAXB
dropped: .res MAXB
sm_ord: .res MAXB               ; the balls by y
sm_left:  .res 1
sm_x:   .res 1
sm_b:   .res 1
sm_k:   .res 1
sm_nn:  .res 1                  ; the tables just made: how many, sprites on
sm_nen: .res 1
sm_new: .res 1                  ; 1: made, not shown yet
sm_base: .res 1                 ; the IRQ's: the tables shown, from there
sm_n:   .res 1
sm_en:  .res 1
sm_i:   .res 1                  ;  the next ball, the end
sm_end: .res 1
sm_c:   .res 1
t_x:    .res 2*MAXB             ; the tables: x, bit 8, y, colour, the line
t_m:    .res 2*MAXB
t_y:    .res 2*MAXB
t_c:    .res 2*MAXB
t_l:    .res 2*MAXB             ;  to write it at
bar_key: .res 40                ; the key of the button in each column
bar_key2: .res 40               ;  (the second row's right after)
pc_t:    .res 1                 ; (ports.inc)
pc_w:    .res 1
