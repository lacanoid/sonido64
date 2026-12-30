; ===========================================================================
; balls - coloured balls bouncing in gravity and off each other: a demo
; (docs/SHELL.md, Commands; docs/SPRITES.md, the multiplexer)
;
;   BALLS             the balls until Q
;
; Up to 8 balls (MAXB: as many as take a step every frame, PAL and
; NTSC), on 7 hardware sprites (1-7, multicolour: a highlight, a
; shadow) by the sprite multiplexer (common/spritemux.inc); the
; pointer on sprite 0, in front of them, not multiplexed. + (or N)
; adds a ball at a random place, - takes the last one away; a click in
; the window adds one where the pointer is (when full: the oldest moved
; there): held, it is a balloon being inflated (0.12, the user), from 8
; pixels across, hissing, its size as the cube root of its volume; let go,
; it flies on as the pointer moved it, light (an eighth of the gravity, the
; air slows it) and wandering a little until it lands, and gives points,
; the more the bigger (its volume); too big (39 to 42 pixels, by chance), it pops and the
; score is 0 again: GAME OVER in the window, in turn with CLICK TO BLOW,
; until the next balloon (note). A click on a ball pops it (the score stays).
; In the button bar, each with its value:
;   GRAV    gravity, +36 to -36, 64ths of a pixel a frame each frame (0:
;           none, the balls float; below 0 they fall up, to the ceiling;
;           a balloon let go has an eighth of it); stops at its ends
;   BOUNCE  0-8: how much of its speed a ball keeps in a bounce (8 all of
;           it, 0 none), off the walls and off each other
;   BIG     every ball as big as they get (a toggle, lit when on; off:
;           sizes by chance)
;   + -     a ball more, one less;  KICK  every ball thrown up, the window
;           shaken a little (the VIC's smooth scroll, in the split)
;   CLEAR   no balls;  QUIT
; The letter raises a value (BOUNCE: round to the lowest after the highest), the
; letter shifted lowers it; a click raises it, the right button lowers it,
; the wheel over it does both (in the window: a ball more, one less).
; SPACE stops and goes on, F or C= + F full screen (again, or RUN/STOP:
; back), Q, C= + Q or the close box quits. The status line: the score and
; the best, the balls, the time a step takes (ms, the mean over a second).
;
; In the GUI64 skin (0.10, the user: "put RASTER and gui64 skin into
; balls"): chars14_mac (font.inc, copied to FONT), the title bar with the
; close box, the button bar, the status line, as PUZZLE. RASTER (common/
; raster.inc) runs the frame: the window's list (tpl_win) has the split
; at line 67 (row 2, the playfield's top: its smooth scroll, the shake,
; and $D021 the frame's grey, seen in the shake's gap) and 242 (row 23's
; last line: back for the status line), and at 251 the pointer and the
; sounds (fr_irq), the KERNAL's IRQ, END. mux_build merges the
; multiplexer's IRQ points into it each frame, a new list in the other
; buffer given to rs_set. The main loop waits for the frame after it (so
; a step that takes longer than a frame makes the balls slower, never a
; frame shown half old: the display is the multiplexer's every frame).
;
; The physics, each step: positions and speeds in 1/16 pixel (16 bits,
; signed), gravity added to each speed down, the speeds to the positions.
; A ball's x and y are its middle's, its size its own (dias, 8 to 42 pixels
; across; over 21 the sprite expanded). Two balls closer than half their
; sizes together (dx and dy in pixels, d = dx^2 + dy^2
; from a table of squares) and coming closer get the impulse of a
; collision of equal masses: along the line between their middles, the
; part of their speed against each other along it, times (1 + BOUNCE/8)/2,
; taken from one and given to the other (so momentum stays); and they are
; pushed apart by as much as they overlap, so they do not stick. A wall
; turns the speed towards it round, times BOUNCE/8; the floor slows a ball
; rolling on it. Speeds are kept below 10 pixels a frame. The pairs: the
; balls sorted by x (insertion sort on the last step's order), each tried
; only with those after it less than a ball's size further right.
;
; Sounds: the sound driver in its small form (apps/kling/sound.s, SND_SMALL, as
; in xdos64) built in, with BALLS' own table (sfx_tab): a hard bounce off a
; wall or another ball, a kick, a new ball, a click for the other buttons;
; stepped in the frame's IRQ (fr_irq), so at their speed however long a
; step takes.
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 0                 ; chars14_mac (docs/FONT.md): the GUI64 skin
        .include "font.inc"     ;  (and glyphs.inc)

.define BALLS_VERSION "0.12"

SCREEN  = $0400
COLRAM  = $D800
VIC_SP0X   = $D000              ; sprite 0's x (then y, sprite 1's ...)
VIC_CTRL1  = $D011              ; bit 7: the raster's bit 8
VIC_RASTER = $D012
VIC_CTRL2  = $D016              ; the horizontal smooth scroll (bits 0-2)
                                ; (VIC_SPREN, $D015: ports.inc's)
VIC_SPYEXP = $D017
VIC_MEMSETUP = $D018            ; the screen and character set's places
VIC_SPPRI  = $D01B              ; behind the text (1) or in front
VIC_SPMC   = $D01C              ; multicolour sprites
VIC_SPXEXP = $D01D
VIC_BORDER = $D020
VIC_BG0    = $D021
VIC_SPMC0  = $D025              ; the multicolour sprites' shared colours
VIC_SPMC1  = $D026
CH_BLOCK = $A0                  ; a reversed space: the cell all colour
CIA1_PRA = $DC00                ; (ports.inc)
FONT     = $3800                ; chars14_mac, copied here (VIC bank 0)
NSIZE    = 25                   ; the balls' sizes: 8-21 pixels, and 22-42 by
SZ_EXP   = 14                   ;  twos, from here: sizes 11-21 expanded
NIMG     = SZ_EXP + 3           ; the sprites: 8-21, the pop's three
NOHELD   = $FF
BSTATE   = 15                   ; a ball's bytes from xl on (pops)
POP_T    = 12                   ; a pop's frames
SPRS     = (font_src + 63) / 64 ; their pointers: where the font was loaded
MAXD     = 42
SPR_DATA = $3FC0                ; the pointer's sprite (ports.inc)
FONT_MEM = <(((SCREEN >> 6) & $F0) | ((FONT >> 10) & $0E)) ; $D018: ours
PTR_SPR  = 0                    ; the pointer: sprite 0, in front (ports.inc)
BALL_HW  = $FE                  ; the balls: sprites 1-7
.ifndef MAXB
MAXB     = 8                    ; balls at most (MUX_N): those that take a
.endif                          ;  step every frame, PAL and NTSC (a test
.ifndef MAXB_BIG                ;  build: -D MAXB=64, the multiplexer's
MAXB_BIG = MAXB                 ;  most; slower then, never torn)
.endif
.ifndef START_N
START_N  = 8                    ; at the start
.endif
KEY_CBM_Q = $AB                 ; C= + Q, as GETIN gives it
KEY_CBM_F = $BB                 ; C= + F
KEY_CLOSE = $FF                 ; (the close box clicked)
KEY_ADD   = $FE                 ; (a click in the window: a ball there)
BAR_ROW  = 1
STA_ROW  = 24
VMAX     = 160                  ; the highest speed: 10 pixels a frame
COL_HI   = 1                    ; the highlight: white
COL_SH   = 11                   ; the shadow: dark grey
SPLIT_TOP = 67                  ; the playfield: row 2's first line
SPLIT_BOT = 242                 ;  to row 23's last (the status line below)
FRAME_LINE = 251                ; below the screen: the pointer, the KERNAL

; the values at the start
DEF_G = 12                      ; (64ths of a pixel a frame, a frame)
MAX_G = 36                      ; GRAV: -MAX_G to MAX_G
LOW_G = 10                      ; less than this: asleep only at rest (doze)
DEF_E = 6

; BALLS' sounds (sfx_tab's rows)
S_KICK  = 0                     ; (and S_KICK+1 with it, on another voice)
S_WALL  = 2
S_HIT   = 3
S_POP   = 4
S_CLICK = 5
S_HISS  = 6                     ; (voice 3: V_HISS)
S_BANG  = 7                     ; (chained: a wail, sinking)
S_FREE  = 10                    ; let go (three, rising)
V_HISS  = 2
.ifndef RTH
RTH     = 12                    ; slower towards each other than this (1/16
.endif                          ;  pixels a frame): resting, the push alone
LEVEL   = 3                     ; (collide: dy of two balls level)
SLP_X   = 8                     ; doze: slower than these (1/16 pixels a
SLP_Y   = 16                    ;  frame) for SLEEP steps: asleep
SLEEP   = 25
WAKE_H  = 2                     ; (impulse: s from $200 wakes one asleep)
REST_V  = 16                    ; slower onto the floor: at rest (a pixel a frame)
HARD_W  = 40                    ; a bounce heard: 2.5 pixels a frame
HARD_H  = 3                     ; (off a ball: s from $300)
SHAKE   = 14                    ; the shake's frames

        .segment "ZEROPAGE"
cp:     .res 2                  ; (puts)
dp:     .res 2                  ; (puts: where on the screen)
MUX_ZP: .res 2                  ; (spritemux.inc)
        .segment "ZPFREE": zeropage ; ($FB: balls.cfg)
RS_ZP:  .res 2                  ; (raster.inc)

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"               ; 10 SYS 2061
        prog_info "+PNCEIDGKH #T"

        .segment "CODE"

.ifdef BALLS_PROF
; PROF routine, n: the routine's time (interrupts on: its own and the
; IRQs meanwhile; PROF_SEI: its own), in 16 cycles, this step's, in
; prof+2n (PROFA: added); CIA 2's timer A free-running, B counting its
; underflows (a test build)
.macro PROF r, n
  .ifdef PROF_SEI
        sei
  .endif
        jsr pr_go
        jsr r
  .ifdef PROF_SEI
        cli
  .endif
        stx pr_x
        sty pr_y
        jsr pr_end
        lda pr_l
        sta prof+2*n
        lda pr_h
        sta prof+2*n+1
        ldx pr_x
        ldy pr_y
.endmacro
.macro PROFA r, n
  .ifdef PROF_SEI
        sei
  .endif
        jsr pr_go
        jsr r
  .ifdef PROF_SEI
        cli
  .endif
        stx pr_x
        sty pr_y
        jsr pr_end
        lda pr_l
        clc
        adc prof+2*n
        sta prof+2*n
        lda pr_h
        adc prof+2*n+1
        sta prof+2*n+1
        ldx pr_x
        ldy pr_y
.endmacro
.endif

start:  jsr sys_init            ; what quit gives back (app.inc)
        ldx #0                  ; the sprites' rows out of the font's way
:       .repeat 4, i            ;  (into mul8's tables, not made yet)
        lda spr_rows+256*i,x
        sta sql+256*i,x
        .endrepeat
        inx
        bne :-
        lda #<font_src          ; the font to FONT, 7 pages (the last first:
        sta cp                  ;  its end may lie past FONT)
        lda #>(font_src+$600)
        sta cp+1
        lda #<FONT
        sta dp
        lda #>(FONT+$600)
        sta dp+1
        ldx #7
        ldy #0
:       lda (cp),y
        sta (dp),y
        iny
        bne :-
        dec cp+1
        dec dp+1
        dex
        bne :-
        lda #$80                ; SHIFT + C= does not switch the font
        sta MODE                ;  (sys_quit gives it back)
        lda #FONT_MEM
        sta VIC_MEMSETUP
        lda #COL_INK            ; (black or white: the ink)
        sta VIC_BG0
        ldx #0                  ; the tables: x / 16 and x * 16 (pixels
:       txa                     ;  from 1/16 pixels: px)
        lsr a
        lsr a
        lsr a
        lsr a
        sta hi4,x
        txa
        asl a
        asl a
        asl a
        asl a
        sta lo4,x
        inx
        bne :-
        jsr spr_make
        jsr sq_make
.ifdef BALLS_PROF
        ldx #19
        lda #0
:       sta prof,x
        dex
        bpl :-
.endif
        lda #0
        sta full
        sta big
        sta paused
        sta mb_prev
        sta note
        sta NDX
        sta nb
        sta xs_on
        sta oldest
        sta score
        sta score+1
        sta best
        sta best+1
        sta cidx
        sta st_n
        sta st_f
        sta st_sum
        sta st_sum+1
        sta st_sum+2
        lda #DEF_G
        sta grav
        lda #DEF_E
        sta elast
        lda #0
        sta shk
        jsr snd_init
        jsr mouse_init
        jsr mux_init
        jsr wake
        lda #NOHELD
        sta held
        lda #COL_HI
        sta VIC_SPMC0
        lda #COL_SH
        sta VIC_SPMC1
        lda #0                  ; in front of the text, the balls
        sta VIC_SPPRI           ;  multicolour (not the pointer)
        sta VIC_SPRXHI
        sta VIC_SPREN
        lda #BALL_HW
        sta VIC_SPMC
        lda VIC_RASTER          ; the seed: never 0
        ora #1
        sta seed
        lda TIME+2
        sta seed+1
        jsr limits
        jsr draw_screen
        ldx #START_N            ; eight to start with
:       txa
        pha
        jsr new_ball
        pla
        tax
        dex
        bne :-
        jsr shake
        jsr show
        jsr template
        jsr mux_build           ; the first list
        jsr rs_start
        lda rs_max              ; the frame's lines: 257 + the last's low
        clc                     ;  byte (312 PAL, 263 or 262 NTSC)
        adc #<257
        sta lpf
        lda #>257
        adc #0
        sta lpf+1
        lda rs_frame
        sta lf
        jsr t_mark

; the loop: a step for each frame shown (or fewer, when a step takes
; longer): the balls moved, the multiplexer's list for the next frame,
; then the keys and the mouse's clicks
loop:   lda rs_frame            ; the frame after the last list given
        cmp lf
        beq loop
        jsr t_mark              ; (the step's time from here)
.ifdef BALLS_PROF
        lda #0
        sta pc_pair
        sta pc_go
        sta prof+18
        sta prof+19
        PROF collide, 1
        PROF step, 0
        PROF walls, 2
        PROF show, 3
        jsr shake
        jsr template
        stx mx_tp+1             ; (mux_build, its parts timed)
        sty mx_tp+2
        stx mx_tq+1
        sty mx_tq+2
        lda mux_bk
        eor #1
        sta mux_bk
        jsr mx_count
        PROF mx_sort, 4
        PROF mx_assign, 5
        PROF mx_emit, 6
        PROF mx_turns, 7
        lda mux_bk
        asl a
        tax
        ldy mx_lh,x
        lda mx_ll,x
        tax
.else
        jsr let_go
        lda paused
        bne :+
        jsr collide             ; (the balls as shown)
        jsr step
        jsr hold
        jsr walls
        jsr pops
:       jsr shake
        jsr show
        jsr template
        jsr mux_build
.endif
        sei                     ; shown from the next frame
        jsr rs_set
        lda rs_frame
        sta lf
        cli
        jsr t_count             ; the time, the status line once a second
        jsr msg_tick
@key:   jsr poll                ; (every key typed meanwhile: a long
        bcs quit                ;  step may have let several in)
        lda NDX
        bne @key
        jmp loop

; quit: the split and the balls off first (the TV's transition then shows
; the window as it is), then the machine as it was
quit:   jsr rs_stop             ; the IRQ as found (the KERNAL's)
        lda VIC_SPREN           ; the balls off (the pointer: sys_back)
        and #PTR_BIT
        sta VIC_SPREN
        lda #$C8                ; not shaken, the ink
        sta VIC_CTRL2
        lda #COL_INK
        sta VIC_BG0
        jmp sys_quit            ; the machine as it was (app.inc)
QUIT_HOOK = 1
quit_hook:                      ; (then app.inc: silent, sprites off, ...)
        jsr let_off
        lda #$C8
        sta VIC_CTRL2
        lda #0
        sta VIC_SPRXHI
        sta VIC_SPMC
        sta VIC_SPXEXP
        sta VIC_SPYEXP
        rts

; ---------------------------------------------------------------------------
; Quitting: the machine as it was (common/app.inc)

APP_QUITFX = $4000              ; the TV off on quitting: 6 pages lent
        .include "app.inc"      ;  ($4000-$45FF; the BSS from $4600)

.ifdef BALLS_PROF
pr_go:  lda #$FF                 ; timers from $FFFF FFFF
        sta $DD04
        sta $DD05
        sta $DD06
        sta $DD07
        lda #%01011001          ; B: A's underflows, one shot, load, start
        sta $DD0F
        lda #%00010001          ; A: continuous, load, start
        sta $DD0E
        rts
pr_end: lda #0                  ; stop A; elapsed = $FFFFFFFF - B:A
        sta $DD0E
        lda $DD04
        eor #$FF
        sta pr_l
        lda $DD05
        eor #$FF
        sta pr_h
        lda $DD06
        eor #$FF
        tax
        ldy #4                  ; / 16: B's low byte into the top
:       txa
        lsr a
        tax
        ror pr_h
        ror pr_l
        dey
        bne :-
        lda pr_l
        ldx pr_h
        rts
.endif

; ---------------------------------------------------------------------------
; The frame: the IRQ's part (a CALL of the list at FRAME_LINE)

; fr_irq: the mouse read and the pointer moved (ports.inc's mouse_frame,
; PORTS_IRQ: every frame, and never while the multiplexer writes $D010
; and $D015), the sounds' step
fr_irq: jsr mouse_frame
        jmp snd_tick

; template: the list mux_build merges its IRQ points into (X/Y): the
; window's or full screen's, the shake's scroll written in
template:
        lda shk_v
        sta tw_x
        sta tf_x
        ldx #COL_FRAME          ; the letters' colour: a message in ink; not
        ldy #COL_PAPER          ;  while shaken (it is seen in the gap)
        lda note
        beq :+
        lda shk
        bne :+
        ldx #COL_INK
        ldy #COL_INK
:       stx tw_b
        sty tf_b
        ldx #<tpl_win
        ldy #>tpl_win
        lda full
        beq :+
        ldx #<tpl_full
        ldy #>tpl_full
:       rts

; sq_make: sql/sqh, n^2/4 for n 0-511 (mul8's): each the one before +
; n/2 rounded up
sq_make:
        lda #0
        sta ml
        sta mh
        tax
@l1:    lda ml
        sta sql,x
        lda mh
        sta sqh,x
        txa
        lsr a
        adc #0
        jsr @add
        inx
        bne @l1
@l2:    lda ml                  ; (n 256-511: + 128)
        sta sql+256,x
        lda mh
        sta sqh+256,x
        txa
        lsr a
        adc #$80
        jsr @add
        inx
        bne @l2
        rts
@add:   clc
        adc ml
        sta ml
        bcc :+
        inc mh
:       rts

; t_mark: the time now (frames, line): a step's start
t_mark: jsr t_now
        stx t_l0
        sta t_l0+1
        sty t_f0
        rts

; t_now: X/A the line in rs_frame's frame (from its END, FRAME_LINE: low,
; high), Y rs_frame (together)
t_now:  php
        sei
:       ldx VIC_RASTER
        lda VIC_CTRL1
        cpx VIC_RASTER
        bne :-
        rol a
        lda #0
        rol a
        tay                     ; line - FRAME_LINE, + lpf if < 0
        txa
        sec
        sbc #<FRAME_LINE
        tax
        tya
        sbc #>FRAME_LINE
        bcs :+
        tay
        txa
        adc lpf                 ; (C clear)
        tax
        tya
        adc lpf+1
:       ldy rs_frame
        plp
        rts

; t_count: the step's lines added up; a second's frames gone (50 or 60):
; the status line (the mean time, the steps), counted again
t_count:
        jsr t_now
        stx t0                  ; lines = (frames) lpf + line - line0
        sta t1
        tya
        sec
        sbc t_f0
        tay
        lda t0
        sec
        sbc t_l0
        sta t0
        lda t1
        sbc t_l0+1
        sta t1
        cpy #0
        beq @add
@f:     lda t0
        clc
        adc lpf
        sta t0
        lda t1
        adc lpf+1
        sta t1
        dey
        bne @f
@add:   lda t1                  ; < 0: rs_frame counted before FRAME_LINE
        bpl :+                  ;  (its IRQ a line early): a frame more
        ldy #1
        bne @f
:       lda st_sum
        clc
        adc t0
        sta st_sum
        lda st_sum+1
        adc t1
        sta st_sum+1
        bcc :+
        inc st_sum+2
:       inc st_n
        lda rs_frame            ; a second: 50 frames (PAL), 60 (NTSC)
        sec
        sbc st_f
        cmp sec_fr
        bcc @r
        lda rs_frame
        sta st_f
        lda st_sum              ; the mean, ms x 10 = lines x 0.64
        sta n0
        lda st_sum+1
        sta n1
        lda st_sum+2
        sta n2
        lda st_n
        sta d0
        lda #0
        sta d1
        jsr udiv
        lda n0
        sta m0
        lda n1
        sta m1
        lda #164                ; (x 164 / 256)
        sta m2
        jsr umul
        lda p1
        sta st_ms
        lda p2
        sta st_ms+1
        lda #0
        sta st_n
        sta st_sum
        sta st_sum+1
        sta st_sum+2
        jsr draw_status
@r:     rts

; ---------------------------------------------------------------------------
; The physics

; step: gravity into the speeds down, the speeds into the positions
step:   inc ticks
        ldy #0                  ; this step's gravity (g_step)
        jsr g_step
        iny                     ; a balloon's: every eighth step
        lda #0
        sta g_lo+1
        sta g_hi+1
        lda ticks
        and #7
        bne :+
        jsr g_step
:
        ldx nb
        dex
        bmi @r
@b:     lda slp,x               ; (asleep: still)
        bmi @n
        lda pop,x
        bne @n
        lda lite,x
        beq @g
        jsr wander
@g:     ldy lite,x              ; (a balloon: an eighth of the gravity)
        lda vyl,x
        clc
        adc g_lo,y
        sta vyl,x
        lda vyh,x
        adc g_hi,y
        sta vyh,x
        lda xl,x
        clc
        adc vxl,x
        sta xl,x
        lda xh,x
        adc vxh,x
        sta xh,x
        lda yl,x
        clc
        adc vyl,x
        sta yl,x
        lda yh,x
        adc vyh,x
        sta yh,x
@n:     dex
        bmi @r
        jmp @b
@r:     rts

; g_step: g_lo, g_hi,y = GRAV / 4 (1/16 pixels, signed), what is left over
; kept for the next time (g_fr,y): so the finest steps count too
g_step: lda g_fr,y
        clc
        adc grav
        pha
        and #3
        sta g_fr,y
        pla
        cmp #$80
        ror a
        cmp #$80
        ror a
        sta g_lo,y
        and #$80
        beq :+
        lda #$FF
:       sta g_hi,y
        rts

; wander: ball X, let go: a push by chance every fourth step (-7 to 7 each
; way), and every eighth the air: a sixteenth of its speed less
wander: txa                     ; (not all in the same step)
        clc
        adc ticks
        and #3
        beq :+
        rts
:       jsr rnd
        and #15
        sbc #7                  ; (C set or not: a little either way)
        jsr sx_t
        clc
        lda vxl,x
        adc t0
        sta vxl,x
        lda vxh,x
        adc t1
        sta vxh,x
        jsr rnd
        and #15
        sbc #7
        jsr sx_t
        clc
        lda vyl,x
        adc t0
        sta vyl,x
        lda vyh,x
        adc t1
        sta vyh,x
        txa
        clc
        adc ticks
        and #4
        bne @r
        lda vxl,x
        sta t0
        lda vxh,x
        sta t1
        jsr asr4
        sec
        lda vxl,x
        sbc t0
        sta vxl,x
        lda vxh,x
        sbc t1
        sta vxh,x
        lda vyl,x
        sta t0
        lda vyh,x
        sta t1
        jsr asr4
        sec
        lda vyl,x
        sbc t0
        sta vyl,x
        lda vyh,x
        sbc t1
        sta vyh,x
@r:     rts
; sx_t: t = A, signed
sx_t:   sta t0
        and #$80
        beq :+
        lda #$FF
:       sta t1
        rts

; collide: the pairs closer than a ball's size across and down: the
; balls' pixels as last shown (cmx, cmy: no ball has moved since show),
; sorted by x, each
; with those after it while they are less than a ball's size further right.
; Before step: the balls shown at the start, cn of them
collide:
        lda nb                  ; cn: those shown, still there
        cmp mux_n
        bcc :+
        lda mux_n
:       sta cn
        jsr xs_count
.ifdef BALLS_PROF
        jsr pr_sort
.else
        jsr xs_sort
.endif
        lda #0
        sta sw_a
@a:     ldx sw_a
        inx
        cpx cn
        bcc :+
        rts
:       stx sw_b
@b:     ldx sw_a
        lda xs_ord,x
        tax
        ldy sw_b
        lda xs_ord,y
        tay
        lda kx,y                ; x / 2 apart: half the largest ball's
        sec                     ;  size or more: none further right touches
        sbc kx,x
        cmp kbr
        bcs @na
        lda slp,x               ; both asleep: nothing to do
        and slp,y
        bmi @nbj
        lda pop,x
        ora pop,y
        bne @nbj
        lda dia,x               ; touching: half their sizes together
        clc
        adc dia,y
        lsr a
        sta dsz
        lda cmx,y               ; x apart (-1 at the least: the left one
        sec                     ;  the other, then)
        sbc cmx,x
        bpl :+
        eor #$FF
        adc #1
        sty tmp
        stx tx
        ldx tmp
        ldy tx
:       cmp dsz
        bcc :+
@nbj:   jmp @nb
:       sta dx
        lda cmy,y               ; |y apart| less than the size: the pair
        sec
        sbc cmy,x
        bne :+                  ; level: as if one were a little lower (by
        txa                     ;  turns, which: so they climb onto each
        eor sw_b                ;  other rather than squeeze in a row)
        lsr a
        lda #LEVEL
        bcc :+
        lda #<-LEVEL
:       sta dy
        bpl :+
        eor #$FF
        clc
        adc #1
:       cmp dsz
        bcs @nb
        sta ady
        stx bi
        sty bj
.ifdef BALLS_PROF
        inc pc_pair
.endif
.ifdef BALLS_PROF
        jsr pr_pair
.else
        jsr pair
.endif
@nb:    inc sw_b
        ldx sw_b
        cpx cn
        bcs @na
        jmp @b
@na:    inc sw_a
        jmp @a

.ifdef BALLS_PROF
pr_sort: PROF xs_sort, 8
        rts
pr_pair: PROFA pair, 9
        rts
.endif

; xs_count: nb changed: the new balls at the order's end, those gone
; taken out (as spritemux.inc's mx_count)
xs_count:
        lda cn
        cmp xs_on
        beq @r
        bcc @less
        ldx xs_on
:       txa
        sta xs_ord,x
        inx
        cpx cn
        bcc :-
        bcs @r
@less:  ldx #0
        ldy #0
:       lda xs_ord,x
        cmp cn
        bcs :+
        sta xs_ord,y
        iny
:       inx
        cpx xs_on
        bcc :--
@r:     lda cn
        sta xs_on
        rts

; xs_sort: insertion sort by x / 2 (kx), on the last step's order
xs_sort:
        ldx #1
        cpx cn
        bcs @r
@i:     ldy xs_ord,x
        sty tx
        lda kx,y
        sta ty
        stx sw_a
@j:     ldy xs_ord-1,x          ; on while the one before is further right
        lda ty
        cmp kx,y
        bcs @put
        tya
        sta xs_ord,x
        dex
        bne @j
@put:   lda tx
        sta xs_ord,x
        ldx sw_a
        inx
        cpx cn
        bcc @i
@r:     rts


; walls: each ball kept in the window, bounced off its sides
walls:  ldx nb
        dex
        bpl @b
        rts
@b:     lda slp,x               ; (asleep: where it was)
        bmi @as
        lda pop,x
        beq :+
@nj:    jmp @nx
@as:    lda grav                ; now and then: asleep, but not on the floor:
        beq @nj
        txa
        clc                     ;  awake, as what it lay on may have gone
        adc ticks
        and #31
        bne @nj
        jsr low
        bcs @nj
        lda #0
        sta slp,x
        beq @nj
:       lda xh,x                ; well inside, whatever its size (by the
        cmp #>(MAXD*8)+1        ;  high bytes): only the speeds capped
        bcc @sl
        cmp #>(320*16-MAXD*8)
        bcs @sl
        lda yh,x
        cmp #>(16*16+MAXD*8)+1
        bcc @tp
        cmp #>(192*16-MAXD*8)
        bcs @btj
        jmp @cap
@btj:   jmp @bt
@sl:    lda xl,x                ; the left side: x < half its size (r)
        cmp rl,x
        lda xh,x
        sbc rh,x
        bvc :+
        eor #$80
:       bpl @rt
        lda rl,x
        sta xl,x
        lda rh,x
        sta xh,x
        lda vxh,x
        bpl @rt
        jsr bvx
@rt:    sec                     ; the right: x >= 320 - r
        lda #<(320*16)
        sbc rl,x
        sta w0
        lda #>(320*16)
        sbc rh,x
        sta w1
        lda xl,x
        cmp w0
        lda xh,x
        sbc w1
        bvc :+
        eor #$80
:       bmi @tp
        lda w0
        sta xl,x
        lda w1
        sta xh,x
        lda vxh,x
        bmi @tp
        jsr bvx
@tp:    clc                     ; the top: y < ytop + r
        lda ytop
        adc rl,x
        sta w0
        lda ytop+1
        adc rh,x
        sta w1
        lda yl,x
        cmp w0
        lda yh,x
        sbc w1
        bvc :+
        eor #$80
:       bpl @bt
        lda w0
        sta yl,x
        lda w1
        sta yh,x
        lda grav                ; gravity upwards: the ceiling as the floor
        bpl @tb
        lda #0
        sta lite,x
        jsr fric
        lda vyh,x
        cmp #$FF
        bne @tb
        lda vyl,x
        cmp #<-REST_V+1
        bcc @tb
        lda #0
        sta vyl,x
        sta vyh,x
        beq @bt
@tb:    lda vyh,x
        bpl @bt
        jsr bvy
@bt:    sec                     ; the floor: y >= ybot - r
        lda ybot
        sbc rl,x
        sta w0
        lda ybot+1
        sbc rh,x
        sta w1
        lda yl,x
        cmp w0
        lda yh,x
        sbc w1
        bvc :+
        eor #$80
:       bmi @cap
        lda w0
        sta yl,x
        lda w1
        sta yh,x
        lda grav                ; (a balloon landed: a ball again)
        beq :+
        bmi :+
        lda #0
        sta lite,x
:       jsr fric                ; rolling on it: slower
        lda vyh,x
        bmi @cap
        bne @bv
        lda vyl,x               ; slower than REST_V: at rest on it (no
        cmp #REST_V             ;  bounce of less than a pixel a frame)
        bcs @bv
        lda #0
        sta vyl,x
        beq @cap
@bv:    jsr bvy
@cap:   jsr cap
        jsr doze
@nx:    dex
        bmi :+
        jmp @b
:       rts

; low: carry set: ball X on the floor (y >= ybot - r), or gravity upwards
; and on the ceiling (y <= ytop + r)
low:    lda grav
        bpl :+
        clc
        lda ytop
        adc rl,x
        sta w0
        lda ytop+1
        adc rh,x
        sta w1
        lda w0
        cmp yl,x
        lda w1
        sbc yh,x
        rts
:       sec
        lda ybot
        sbc rl,x
        sta w0
        lda ybot+1
        sbc rh,x
        sta w1
        lda yl,x
        cmp w0
        lda yh,x
        sbc w1
        rts

; show: the virtual sprites where the balls are: a ball's middle (cmx, cmy:
; x / 16, y / 16) and ox, oy, less its sprite's middle
show:   ldy #1                  ; from a middle to its sprite's corner
        sty maxd
:       sec
        lda ox                  ; (24, shaken)
        sbc mid_x,y
        sta of_x,y
        sec
        lda oy                  ; (50, shaken)
        sbc mid_y,y
        sta of_y,y
        dey
        bpl :-
        ldx nb
        stx mux_n
        dex
        bmi @r
@b:     lda dia,x               ; (the largest: collide's kbr)
        cmp maxd
        bcc :+
        sta maxd
:
        ldy xh,x
        lda hi4,y
        lsr a                   ; kx: x / 2, a byte (collide's sort)
        lda lo4,y
        ldy xl,x
        ora hi4,y
        sta cmx,x
        php
        ror a
        sta kx,x
        plp
        lda #0
        rol a
        sta w2                  ; (bit 8)
        ldy mux_ex,x
        lda cmx,x
        clc
        adc of_x,y
        sta mux_xl,x
        lda w2
        adc #0
        sta mux_xh,x
        ldy yh,x
        lda lo4,y
        ldy yl,x
        ora hi4,y
        sta cmy,x
        ldy mux_ex,x
        clc
        adc of_y,y
        sta mux_y,x
        dex
        bpl @b
        lda maxd
        clc
        adc #2
        lsr a
        sta kbr
@r:     rts
mid_x:  .byte 12, 24
mid_y:  .byte 10, 21

; limits: the window's top and floor, from full
limits: lda #MAXB
        ldx big
        beq :+
        lda #MAXB_BIG
:       sta maxb
        ldx full                ; ytop: 0 or row 2's (16 16)
        lda ytops,x
        sta ytop+1
        lda #0
        sta ytop
        lda bottoms,x           ; ybot = bottom 16
        sta t0
        lda #0
        sta t1
        jsr shl4
        lda t0
        sta ybot
        lda t1
        sta ybot+1
        lda nb                  ; more than fit: the last ones taken out
        cmp maxb
        bcc :+
        lda maxb
        sta nb
        lda #0
        sta oldest
:       rts

; ---------------------------------------------------------------------------
; Sizes, and the balloon being inflated

; set_size: ball X the size A (0 - NSIZE-1); keeps X
set_size:
        sta sz,x
        cmp #SZ_EXP
        tay
        lda #0
        rol a                   ; (22 and more: expanded)
        sta mux_ex,x
        lda dias,y
        sta dia,x
        asl a                   ; r: half of it, in 1/16 pixels
        asl a
        sta rl,x
        lda #0
        rol a
        asl rl,x
        rol a
        sta rh,x
        lda img_t,y
        clc
        adc #<SPRS
        sta mux_ptr,x
        rts

; any_size: A a size by chance, or BIG's
any_size:
        lda big
        beq :+
        lda #NSIZE-1
        rts
:       jsr rnd
        and #15
        clc
        adc #5                  ; (13-34 pixels)
        rts

; resize: BIG: every ball's (not the one held, nor one popping)
resize: ldx nb
        dex
        bmi @r
@b:     cpx held
        beq @n
        lda pop,x
        bne @n
        jsr any_size
        jsr set_size
@n:     dex
        bpl @b
@r:     rts

; let_go: the button no longer down: the balloon free: its sound (in the
; hiss's voice), its points; or the ball gone (-, CLEAR): the hiss off
let_go: ldx held
        bmi lg_r
        cpx nb
        bcs @gone
        lda in_p1
        and #MB_LEFT
        bne lg_r
        lda #1
        sta lite,x
        lda #S_FREE
        jsr snd_play
        lda hv+1                ; the points: its volume / 256, from 16
        cmp #8                  ;  pixels across on (8 to 146)
        bcc let_off
        clc
        adc score
        sta score
        bcc :+
        inc score+1
:       lda best
        cmp score
        lda best+1
        sbc score+1
        bcs @st
        lda score
        sta best
        lda score+1
        sta best+1
@st:    jsr draw_status
        jmp let_off
@gone:  lda #V_HISS
        jsr sfx_stop
let_off:
        lda #NOHELD
        sta held
        lda #0                  ; the filter off again
        sta SID+$17
        lda #$0F
        sta SIGVOL
lg_r:   rts

; hold: the balloon held: at the pointer, its speed the pointer's (half of
; it and half of what it had), its volume (hv, d^3 / 2) a little more, its
; size the largest that holds; past pop_at it pops
hold:   ldx held
        bpl :+
        rts
:       lda #0                  ; (awake)
        sta slp,x
        php                     ; (the IRQ moves the pointer)
        sei
        lda px
        sta t0
        lda px+1
        sta t1
        lda py
        plp
        sta tmp
        jsr shl4
        sec                     ; across: the speed, the place
        lda t0
        sbc xl,x
        tay
        lda t1
        sbc xh,x
        jsr @half
        clc
        tya
        adc vxl,x
        sta vxl,x
        lda w0
        adc vxh,x
        jsr @hv
        sta vxh,x
        ror vxl,x
        lda t0
        sta xl,x
        lda t1
        sta xh,x
        lda tmp                 ; down
        sta t0
        lda #0
        sta t1
        jsr shl4
        sec
        lda t0
        sbc yl,x
        tay
        lda t1
        sbc yh,x
        jsr @half
        clc
        tya
        adc vyl,x
        sta vyl,x
        lda w0
        adc vyh,x
        jsr @hv
        sta vyh,x
        ror vyl,x
        lda t0
        sta yl,x
        lda t1
        sta yh,x
        ldy ntsc                ; more air
        lda hv
        clc
        adc air_t,y
        sta hv
        bcc :+
        inc hv+1
:       lda hv+1                ; the hiss through the filter, opening
        lsr a
        clc
        adc #$18
        sta SID+$16
        lda #$C4                ; (resonance, voice 3)
        sta SID+$17
        lda #$3F                ; (low and band pass)
        sta SIGVOL
        lda hv+1
        cmp pop_at
        bcs @pop
@s:     ldy sz,x                ; the next size's volume reached?
        cpy #NSIZE-1
        bcs @r
        lda hv
        cmp vol_lo+1,y
        lda hv+1
        sbc vol_hi+1,y
        bcc @r
        tya
        adc #0                  ; (C set: + 1)
        jsr set_size
        jmp @s
@r:     rts
@half:  sta w0                  ; (the difference, as it is)
        rts
@hv:    cmp #$80                ; A and the byte under it / 2, signed: C into
        ror a                   ;  that
        rts
@pop:   stx tx
        jsr let_off
        lda #0                  ; the score lost
        sta score
        sta score+1
        jsr draw_status
        lda #1                  ; GAME OVER
        jsr msg_set
        ldx tx
        jmp pop_x
air_t:  .byte 150, 125          ; a frame's: PAL, NTSC (4 to 5 seconds)

; pops: those popping: their picture, then gone (the last one in their
; place)
pops:   ldx nb
        dex
        bmi @r
@b:     lda pop,x
        beq @n
        dec pop,x
        beq @gone
        lda #POP_T-1
        sec
        sbc pop,x
        lsr a
        lsr a
        clc
        adc #<(SPRS+SZ_EXP)
        sta mux_ptr,x
        lda #1
        sta mux_ex,x
@n:     dex
        bpl @b
@r:     rts
@gone:  dec nb
        lda #0
        sta oldest
        ldy nb                  ; ball Y to X
        cpy held
        bne :+
        stx held
:       .repeat BSTATE, i
        lda xl+i*MAXB,y
        sta xl+i*MAXB,x
        .endrepeat
        lda mux_col,y
        sta mux_col,x
        lda mux_ptr,y
        sta mux_ptr,x
        lda mux_ex,y
        sta mux_ex,x
        jmp @n

; spr_make: the sprites, from their rows (sql: spr_rows): sizes 8-21, each
; in the middle of its 21 rows, and the pop's
spr_make:
        lda #<(SPRS*64)
        sta dp
        lda #>(SPRS*64)
        sta dp+1
        lda #<sql
        sta cp
        lda #>sql
        sta cp+1
        lda #0
        sta tmp
@s:     ldy #63                 ; empty
        lda #0
:       sta (dp),y
        dey
        bpl :-
        ldx tmp                 ; its bytes, from which
        lda im_at,x
        sta tx
        lda im_n,x
        tax
        ldy #0
@c:     lda (cp),y
        sty ty
        ldy tx
        sta (dp),y
        inc tx
        ldy ty
        iny
        dex
        bne @c
        tya
        clc
        adc cp
        sta cp
        bcc :+
        inc cp+1
:       lda dp
        clc
        adc #64
        sta dp
        bcc :+
        inc dp+1
:       inc tmp
        lda tmp
        cmp #NIMG
        bne @s
        rts

; ---------------------------------------------------------------------------
; New balls

; slot: X a ball to use: a new one, or the oldest when full; its colour
; (the next of ball_col), its size by chance
slot:   ldx nb
        cpx maxb
        bcs @full
        inc nb
        bne @c
@full:  ldx oldest
        inx
        cpx maxb
        bcc :+
        ldx #0
:       stx oldest
@c:     lda #0                  ; (awake)
        sta slp,x
        sta pop,x
        sta lite,x
        ldy cidx
        lda ball_col,y
        sta mux_col,x
        iny
        cpy #NCOL
        bcc :+
        ldy #0
:       sty cidx
        jsr any_size
        jmp set_size

; new_ball: at a random place across, at the top, going sideways (none
; when full: carry set)
new_ball:
        lda nb
        cmp maxb
        bcc :+
        rts
:       jsr rnd
        sta t0                  ; 20-275 pixels
        lda #0
        sta t1
        lda t0
        clc
        adc #20
        sta t0
        bcc :+
        inc t1
:       jsr shl4
        jsr slot
        lda t0
        sta xl,x
        lda t1
        sta xh,x
        lda ytop
        sta yl,x
        lda ytop+1
        sta yh,x
        jsr rnd                 ; -32 to 31 across, nothing down
        and #$3F
        sec
        sbc #$20
        jsr set_v
        clc
        rts

; pop_x: ball X pops: the picture (pops), the bang; carry clear
pop_x:  lda #POP_T
        sta pop,x
        lda #S_BANG
        jsr snd_play
        lda #S_KICK+1
        jsr snd_play
        clc
        rts

; ball_at: carry set: X the ball the pointer is on (a pixel or two beside
; it too), as shown; not one popping
ball_at:
        lda px+1                ; the pointer's x / 2
        lsr a
        lda px
        ror a
        sta w0
        ldx nb
        dex
        bmi @no
@b:     lda pop,x
        bne @n
        lda kx,x                ; near enough for the low byte
        sec
        sbc w0
        jsr absa
        cmp #MAXD/2+3
        bcs @n
        lda cmx,x
        sec
        sbc px
        jsr absa
        cmp #MAXD
        bcs @n
        sta tx
        lda cmy,x
        sec
        sbc py
        bcs :+
        eor #$FF
        adc #1
:       cmp #MAXD
        bcs @n
        tay                     ; dx^2 + dy^2 within (half its size + 2)^2
        stx ty
        ldx tx
        lda sq_lo,x
        clc
        adc sq_lo,y
        sta t0
        lda sq_hi,x
        adc sq_hi,y
        sta t1
        ldx ty
        lda dia,x
        lsr a
        clc
        adc #2
        tay
        lda t0
        cmp sq_lo,y
        lda t1
        sbc sq_hi,y
        bcs @n
        sec
        rts
@n:     dex
        bpl @b
@no:    clc
        rts

; add_ball: one where the pointer is, a small one, held (hold inflates it);
; on a ball, that one pops
add_ball:
        jsr ball_at             ; on a ball: it pops (the score stays)
        bcc :+
        jmp pop_x
:       lda #0                  ; (no message while it is inflated)
        jsr msg_set
        jsr slot
        lda #0
        jsr set_size
        stx held
        php
        sei
        lda px
        sta t0
        lda px+1
        sta t1
        lda py
        plp
        sta tmp
        jsr shl4
        lda t0
        sta xl,x
        lda t1
        sta xh,x
        lda tmp
        sta t0
        lda #0
        sta t1
        jsr shl4
        lda t0
        sta yl,x
        lda t1
        sta yh,x
        lda #0
        jsr set_v
        sta hv                  ; (A 0)
        lda #1
        sta hv+1
        jsr rnd                 ; it pops from 39 pixels across to 42
        and #31
        clc
        adc #115
        sta pop_at
        lda #S_HISS
        jsr snd_play
        clc                     ; (poll: not quit)
        rts

; set_v: ball X's speed across A (signed), down 0
set_v:  sta vxl,x
        and #$80
        beq :+
        lda #$FF
:       sta vxh,x
        lda #0
        sta vyl,x
        sta vyh,x
        rts

; kick: every ball up (64-127) and sideways (-64 to 63); the window
; shaken, a thump
kick:   lda #SHAKE
        sta shk
        lda #S_KICK
        jsr snd_play
        lda #S_KICK+1
        jsr snd_play
        ldx nb
        dex
        bmi @r
@b:     jsr rnd
        and #$3F
        clc
        adc #$40
        sta tmp
        bit grav                ; (against the gravity)
        bmi @dn
        lda vyl,x
        sec
        sbc tmp
        sta vyl,x
        bcs @s
        dec vyh,x
        jmp @s
@dn:    lda vyl,x
        clc
        adc tmp
        sta vyl,x
        bcc @s
        inc vyh,x
@s:     jsr rnd
        and #$7F
        sec
        sbc #$40
        sta tmp
        clc
        adc vxl,x
        sta vxl,x
        lda tmp
        and #$80
        beq :+
        lda #$FF
:       adc vxh,x
        sta vxh,x
        dex
        bpl @b
@r:     rts

; shake: the playfield's smooth scroll (shk_v, into the list: the bars
; stay) and the balls (ox, oy) a few pixels off while shk counts down
shake:  ldx shk
        beq :+
        dec shk
:       lda shk_x,x
        ora #$C8
        sta shk_v
        lda shk_x,x
        clc
        adc #24
        sta ox
        lda shk_y,x
        clc
        adc #50-3
        sta oy
        rts

; ---------------------------------------------------------------------------
; Sounds: the small driver, built in, with sfx_tab

snd_init:
        lda PALNTS              ; NTSC: the pitch scaled, a frame in six
        eor #1                  ; left out (as xdos64 does)
        and #1
        sta ntsc
        tax
        lda sec_frs,x
        sta sec_fr
        lda #6
        sta six
        ldx #2
:       lda #$FF                ; no chains waiting
        sta sv_next,x
        lda #0
        sta sv_idle,x
        dex
        bpl :-
        jmp sound_init

; snd_play: A = the sound; keeps X, Y (the driver steps in the IRQ)
snd_play:
        php
        sei
        jsr sfx_play
        plp
        rts

; snd_tick: once a video frame (fr_irq); on NTSC every sixth left out, so
; the sounds keep their 50 Hz length
snd_tick:
        lda ntsc
        beq :+
        dec six
        bne :+
        lda #6
        sta six
        rts
:       jmp snd_frame


; the driver (apps/kling/sound.s) and what it needs: the SID, the table, its state
SND_CORE = 1
SND_SMALL = 1
SND_IN_CODE = 1
SID     = $D400
SIGVOL  = $D418
fx_tab  = sfx_tab
idea_tab = sfx_tab
        .include "sound.s"
        .segment "CODE"

; ---------------------------------------------------------------------------
; Collisions

; pair: balls bi and bj, dx and dy apart (pixels, collide): apart, or
; pushed apart and bounced off each other
pair:
        ldx dx                  ; dd = dx^2 + dy^2 (dx >= 0, ady |dy|)
        ldy ady
        lda sq_lo,x
        clc
        adc sq_lo,y
        sta dd
        lda sq_hi,x
        adc sq_hi,y
        sta dd+1
        ldy dsz                 ; not touching: dd >= D^2
        lda sq_lo,y
        sta d2
        lda sq_hi,y
        sta d2+1
        lda dd
        cmp d2
        lda dd+1
        sbc d2+1
        bcs @r
        ldx bi                  ; the one held wakes what it pushes
        cpx held
        bne :+
        ldx bj
        jmp @wk
:       ldx bj
        cpx held
        bne :+
        ldx bi
@wk:    lda #0
        sta slp,x
:       lda rrs,y               ; R, and smin: D RTH (an impulse from RTH/16
        sta rr                  ;  pixels a frame towards each other)
        lda #0
        sta smin+1
        tya
        asl a
        asl a                   ; (4 D: within a byte)
        sta smin
        asl a
        rol smin+1
        adc smin
        sta smin
        bcc :+
        inc smin+1
:
        lda dd                  ; one on the other: as if side by side
        ora dd+1
        bne :+
        lda #1
        sta dx
        sta dd
:       jsr push_f
        jmp impulse
@r:     rts

; push_f: apart along (dx, dy), each by about half the overlap:
; f = (D^2 - dd) R / 256 (R = 16384 / D^2), then d f / 16 (1/16 pixels)
push_f: jsr pf_calc
        lda dx
        jsr dmul_f
        jsr push_x
        lda dy
        jsr dmul_f
        jmp push_y

; pf_calc: fpush = f, from dd
pf_calc:
        lda d2
        sec
        sbc dd
        sta m0
        lda d2+1
        sbc dd+1
        sta m1
        lda rr
        sta m2
        jsr umul
        lda p1
        sta fpush
        rts

; push_x, push_y: balls bi and bj t apart across, down
.macro pushax lo, hi
        .local i2, j2, i, j
        ldx bi
        ldy bj
        lda slp,y               ; one asleep: it stays (as a wall), the
        bmi i2                  ;  other is moved the whole way
        lda slp,x
        bmi j2
        jsr i
        jmp j
i2:     asl t0
        rol t1
i:      lda lo,x                ; i -
        sec
        sbc t0
        sta lo,x
        lda hi,x
        sbc t1
        sta hi,x
        rts
j2:     asl t0
        rol t1
j:      lda lo,y                ; j +
        clc
        adc t0
        sta lo,y
        lda hi,y
        adc t1
        sta hi,y
        rts
.endmacro
push_x: pushax xl, xh
push_y: pushax yl, yh

; dmul_f: t = A (signed) * f / 16
dmul_f: sta sgn
        jsr absa
        ldy fpush
        jsr mul8
        sta t0
        stx t1
        jsr neg_sgn
        jmp asr4

; impulse: s = (vi - vj) . d; coming closer (s > 0): q = s (8 + BOUNCE)
; 16 / dd, and q d / 256 from vi to vj
impulse:
        ldx bi                  ; vi - vj, across and down: both less
        ldy bj                  ;  than 4 (a quarter pixel a frame): s
        lda vyl,x               ;  less than smin, no impulse
        sec
        sbc vyl,y
        sta wy0
        lda vyh,x
        sbc vyh,y
        sta wy1
        lda vxl,x
        sec
        sbc vxl,y
        sta m0
        lda vxh,x
        sbc vxh,y
        sta m1
        lda m0
        clc
        adc #RTH
        tax
        lda m1
        adc #0
        bne @go
        cpx #2*RTH
        bcs @go
        lda wy0
        clc
        adc #RTH
        tax
        lda wy1
        adc #0
        bne @go
        cpx #2*RTH
        bcs @go
        rts
@go:
.ifdef BALLS_PROF
        inc pc_go
.endif
        lda dx
        sta m2
        jsr smul
        lda p0
        sta s0
        lda p1
        sta s1
        lda p2
        sta s2
        lda wy0
        sta m0
        lda wy1
        sta m1
        lda dy
        sta m2
        jsr smul
        lda p0
        clc
        adc s0
        sta m0
        lda p1
        adc s1
        sta m1
        lda p2
        adc s2
        bmi @apart              ; going apart
        bne @big
        lda m0                  ; slower than smin (resting on each
        cmp smin                ;  other): no impulse, the push alone
        lda m1
        sbc smin+1
        bcs :+
@apart: rts
@big:   lda #$FF                ; (more than 16 bits: the most)
        sta m0
        sta m1
:       ldx bi                  ; one asleep: woken by a hit of WAKE_H
        ldy bj                  ;  256 or more, else the other stops
        lda slp,x               ;  against it (and dozes)
        ora slp,y
        bpl @wk
        lda m1
        cmp #WAKE_H
        bcs @wk
        lda slp,x
        bpl :+
        tya
        tax
:       lda #0
        sta vxl,x
        sta vxh,x
        sta vyl,x
        sta vyh,x
        rts
@wk:    lda #0
        sta slp,x
        sta slp,y
        lda m1                  ; hard enough: heard
        cmp #HARD_H
        bcc :+
        ldy sz,x
        lda note_t,y
        sta sfx_tab+12*S_HIT+3
        lda #S_HIT
        jsr snd_play
:       lda elast
        clc
        adc #8
        sta m2
        jsr umul                ; s (8 + BOUNCE), up to 20 bits
        lda dd+1                ; R = rc (dd / 4): 2^20 / dd
        lsr a
        sta tmp
        lda dd
        ror a
        and #$FE
        clc
        adc #<rc
        sta cp
        lda tmp
        adc #>rc
        sta cp+1
        ldy #0
        lda (cp),y
        sta r0
        iny
        lda (cp),y
        sta r1
        ; q = p R / 65536 (= s (8 + BOUNCE) 16 / dd): the sums from bit 8
        ; up in a0-a3, p0 r0 left out
        lda p0
        ldy r1
        jsr mul8                ; p0 r1
        sta a0
        stx a1
        lda #0
        sta a2
        sta a3
        lda p1
        ldy r0
        jsr mul8                ; p1 r0
        clc
        adc a0
        txa
        adc a1
        sta a1
        bcc :+
        inc a2
:       lda p1
        ldy r1
        jsr mul8                ; p1 r1, at bit 16
        clc
        adc a1
        sta a1
        txa
        adc a2
        sta a2
        bcc :+
        inc a3
:       lda p2
        beq @q
        ldy r0
        jsr mul8                ; p2 r0, at bit 16
        clc
        adc a1
        sta a1
        txa
        adc a2
        sta a2
        bcc :+
        inc a3
:       lda p2
        ldy r1
        jsr mul8                ; p2 r1, at bit 24
        clc
        adc a2
        sta a2
        txa
        adc a3
        sta a3
@q:     lda a1
        sta n0
        lda a2
        sta n1
        lda a3                  ; (more than 16 bits: the most)
        beq :+
        lda #$FF
        sta n0
        sta n1
:       lda dx                  ; the change across
        jsr qmul
        ldx bi
        ldy bj
        lda vxl,x
        sec
        sbc t0
        sta vxl,x
        lda vxh,x
        sbc t1
        sta vxh,x
        lda vxl,y
        clc
        adc t0
        sta vxl,y
        lda vxh,y
        adc t1
        sta vxh,y
        lda dy                  ; and down
        jsr qmul
        ldx bi
        ldy bj
        lda vyl,x
        sec
        sbc t0
        sta vyl,x
        lda vyh,x
        sbc t1
        sta vyh,x
        lda vyl,y
        clc
        adc t0
        sta vyl,y
        lda vyh,y
        adc t1
        sta vyh,y
@r:     rts

; qmul: t = q (n0, n1) * A (signed) / 256
qmul:   sta sgn
        jsr absa
        sta m2
        lda n0
        sta m0
        lda n1
        sta m1
        jsr umul
        lda p1
        sta t0
        lda p2
        sta t1
        ; (on to neg_sgn)

; neg_sgn: t negated when sgn is negative
neg_sgn:
        lda sgn
        bpl :+
neg_t:  lda #0
        sec
        sbc t0
        sta t0
        lda #0
        sbc t1
        sta t1
:       rts

; bvx, bvy: ball X's speed across, down: bounced
bvx:    lda vxl,x
        sta t0
        lda vxh,x
        sta t1
        jsr hard
        jsr bounce
        lda t0
        sta vxl,x
        lda t1
        sta vxh,x
        rts
bvy:    lda vyl,x
        sta t0
        lda vyh,x
        sta t1
        jsr hard
        jsr bounce
        lda t0
        sta vyl,x
        lda t1
        sta vyh,x
        rts

; hard: a bounce off a wall heard when t (the speed) is HARD_W or more
hard:   lda t1
        bpl :+
        lda t0                  ; (< 0: t0 at most -HARD_W, t1 $FF)
        cmp #<-HARD_W+1
        lda t1
        sbc #$FF
        bcc @s
        rts
:       bne @s
        lda t0
        cmp #HARD_W
        bcs @s
        rts
@s:     ldy sz,x                ; its note: the bigger the lower
        lda note_t,y
        sta sfx_tab+12*S_WALL+3
        lda #S_WALL
        jmp snd_play

; bounce: t = -t * BOUNCE / 8
bounce: lda t1
        eor #$80                ; (the sign it gets: the other)
        sta sgn
        lda t1
        bpl :+
        jsr neg_t
:       lda t1
        bne @w
        stx bn_x                ; (within a byte, as nearly always: one
        lda t0                  ;  8 x 8)
        ldy elast
        jsr mul8
        stx t1
        ldx bn_x
        ldy #3
:       lsr t1
        ror a
        dey
        bne :-
        sta t0
        jmp neg_sgn
@w:     lda t0
        sta m0
        lda t1
        sta m1
        lda elast
        sta m2
        jsr umul
        ldy #3
:       lsr p2
        ror p1
        ror p0
        dey
        bne :-
        lda p0
        sta t0
        lda p1
        sta t1
        jmp neg_sgn

; fric: ball X on the floor: its speed across less a sixteenth, and one
fric:   lda vxh,x               ; (within a byte, as nearly always: by
        beq @pos                ;  bytes, |v| - |v| / 16 - 1)
        cmp #$FF
        bne @w
        lda vxl,x
        beq @w
        eor #$FF
        clc
        adc #1
        jsr @dec
        beq @z
        eor #$FF
        clc
        adc #1
        sta vxl,x
        rts
@z:     sta vxl,x
        sta vxh,x
        rts
@pos:   lda vxl,x
        beq @r
        jsr @dec
        sta vxl,x
        rts
@dec:   sta tmp                 ; A - A / 16 - 1
        lsr a
        lsr a
        lsr a
        lsr a
        eor #$FF
        clc
        adc tmp
        rts
@w:     lda vxl,x
        sta t0
        lda vxh,x
        sta t1
        jsr asr4
        lda vxl,x
        sec
        sbc t0
        sta vxl,x
        lda vxh,x
        sbc t1
        sta vxh,x
        bmi @neg
        ora vxl,x
        beq @r
        lda vxl,x               ; > 0: one less
        bne :+
        dec vxh,x
:       dec vxl,x
@r:     rts
@neg:   inc vxl,x               ; < 0: one more
        bne :+
        inc vxh,x
:       rts

; doze: ball X slower than SLP_X across and SLP_Y down for SLEEP steps
; falls asleep (slp $80): no gravity, no step, no walls; pairs of two
; asleep not looked at; pushed against, it stays. Woken by an impulse
; (a ball hitting it) and by any key or click (wake)
doze:   lda vxl,x
        clc
        adc #SLP_X
        tay
        lda vxh,x
        adc #0
        bne @aw
        cpy #2*SLP_X
        bcs @aw
        lda vyl,x
        clc
        adc #SLP_Y
        tay
        lda vyh,x
        adc #0
        bne @aw
        cpy #2*SLP_Y
        bcs @aw
        lda grav                ; little gravity, or a balloon: slow in the
        beq @sl                 ;  air is not at rest
        bpl :+
        eor #$FF
        adc #1                  ; (C clear)
:       cmp #LOW_G
        bcc @lo
        lda lite,x
        beq @sl
@lo:    jsr low
        bcc @aw
@sl:    inc slp,x
        lda slp,x
        cmp #SLEEP
        bcc @r
        lda #0
        sta vxl,x
        sta vxh,x
        sta vyl,x
        sta vyh,x
        lda #$80
        sta slp,x
@r:     rts
@aw:    lda #0
        sta slp,x
        rts

; wake: every ball awake
wake:   ldx #MAXB-1
        lda #0
:       sta slp,x
        dex
        bpl :-
        rts

; cap: ball X's speeds within -VMAX to VMAX
.macro capv lo, hi
        .local neg, ok
        lda hi,x
        bmi neg
        lda lo,x
        cmp #<VMAX
        lda hi,x
        sbc #>VMAX
        bcc ok
        lda #<VMAX
        sta lo,x
        lda #>VMAX
        sta hi,x
        jmp ok
neg:    lda lo,x
        cmp #<(-VMAX)
        lda hi,x
        sbc #>(-VMAX)
        bcs ok
        lda #<(-VMAX)
        sta lo,x
        lda #>(-VMAX)
        sta hi,x
ok:
.endmacro
cap:    capv vxl, vxh
        capv vyl, vyh
        rts


; ---------------------------------------------------------------------------
; Arithmetic

; umul: p (24 bits) = m0 m1 (16) * m2 (8), unsigned: two 8 x 8 by the
; quarter squares (X Y used)
umul:   stx um_x
        lda m0
        ldy m2
        jsr mul8
        sta p0
        stx p1
        lda m1
        ldy m2
        jsr mul8
        clc
        adc p1
        sta p1
        txa
        adc #0
        sta p2
        ldx um_x
        rts

; mul8: A x Y -> A (low), X (high), unsigned: (a+b)^2/4 - (a-b)^2/4,
; from sql/sqh (n^2/4, n 0-511; made at the start)
mul8:   sta ma
        sty mb
        clc
        adc mb
        tax
        bcs @h
        lda sql,x
        sta ml
        lda sqh,x
        bcc @d
@h:     lda sql+256,x
        sta ml
        lda sqh+256,x
@d:     sta mh
        lda ma
        sec
        sbc mb
        bcs :+
        eor #$FF
        adc #1
:       tay
        lda ml
        sec
        sbc sql,y
        pha
        lda mh
        sbc sqh,y
        tax
        pla
        rts

; smul: p = m0 m1 (signed) * m2 (signed), 24 bits
smul:   lda m1
        eor m2
        sta msg
        lda m1
        bpl :+
        lda #0
        sec
        sbc m0
        sta m0
        lda #0
        sbc m1
        sta m1
:       lda m2
        jsr absa
        sta m2
        jsr umul
        lda msg
        bpl :+
        lda #0
        sec
        sbc p0
        sta p0
        lda #0
        sbc p1
        sta p1
        lda #0
        sbc p2
        sta p2
:       rts

; udiv: n (24 bits) / d0 d1: n the quotient (X, Y used)
udiv:   lda #0
        sta r0
        sta r1
        ldy #24
@l:     asl n0
        rol n1
        rol n2
        rol r0
        rol r1
        lda r0
        sec
        sbc d0
        tax
        lda r1
        sbc d1
        bcc @n
        sta r1
        stx r0
        inc n0
@n:     dey
        bne @l
        rts

; asr4: t (signed) / 16
asr4:   ldy #4
:       lda t1
        cmp #$80
        ror t1
        ror t0
        dey
        bne :-
        rts

; shl4: t * 16
shl4:   ldy #4
:       asl t0
        rol t1
        dey
        bne :-
        rts

; absa: A (signed) without its sign
absa:   cmp #$80
        bcc :+
        eor #$FF
        adc #0                  ; (carry set: + 1)
:       rts

rnd:    lda seed+1
        lsr a
        lda seed
        ror a
        eor seed+1
        sta seed+1
        ror a
        eor seed
        sta seed
        eor seed+1
        sta seed+1
        rts

; ---------------------------------------------------------------------------
; Keys, mouse, screen

; poll: RUN/STOP, a key, a click; carry set: quit
poll:   lda STKEY               ; RUN/STOP: out of full screen, else quit
        cmp #$7F
        bne @key
:       lda STKEY               ; (let go first)
        cmp #$7F
        beq :-
        lda full
        beq :+
        jmp @full
:       sec
        rts
@key:   jsr GETIN
        bne :+
        jsr mouse               ; a click: as its key
        bcs :+
        clc
        rts
:       pha                     ; (any key: every ball awake)
        jsr wake
        pla
        cmp #'Q'
        beq @quit
        cmp #KEY_CBM_Q
        beq @quit
        cmp #KEY_CLOSE
        beq @quit
        cmp #'F'
        beq @full
        cmp #KEY_CBM_F
        beq @full
        jsr key_snd
        cmp #KEY_ADD
        bne :+
        jmp add_ball
:       cmp #' '
        bne :+
        lda paused
        eor #1
        sta paused
        clc
        rts
:       cmp #'N'
        beq @new
        cmp #'+'
        bne :+
@new:   jsr new_ball
        clc
        rts
:       cmp #'-'
        bne :+
        lda nb                  ; the last one taken away
        beq @n
        dec nb
        lda #0
        sta oldest
@n:     clc
        rts
:       cmp #'K'
        bne :+
        jsr kick
        clc
        rts
:       cmp #'C'
        bne :+
        lda #0
        sta nb
        sta oldest
        clc
        rts
:       cmp #'B'
        bne :+
        lda big
        eor #1
        sta big
        jsr limits
        jsr resize
        jmp @show
:       jsr value_key           ; G E, shifted or not
@show:  jsr draw_bar
        clc
        rts
@quit:  sec
        rts
@full:  lda full                ; full screen, or back
        eor #1
        sta full
        jsr limits
        jsr draw_screen
        clc
        rts

; value_key: A = a key: the letter of a value raises it, shifted lowers it
; (each round at its ends)
value_key:
        ldx #$FF                ; 1 up, $FF down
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
@val:   tya
        bne @e
        lda grav                ; GRAV: stops at its ends
        clc
        adc dir
        cmp #MAX_G+1
        beq @r
        cmp #<-MAX_G-1
        beq @r
        sta grav
@r:     rts
@e:     lda grav,y              ; (grav, elast: in that order)
        clc
        adc dir
        bmi @top
        cmp val_max,y
        beq @put
        bcc @put
        lda #0                  ; past the top: 0
        beq @put
@top:   lda val_max,y           ; past the bottom: the highest
@put:   sta grav,y
        rts

; mouse: a click (the pointer moves in fr_irq): on a button carry set, A
; its key (a letter's shifted with the right button), on the close box
; KEY_CLOSE, in the window (or anywhere in full screen) KEY_ADD
mouse:  jsr mouse_get             ; (the IRQ moved the pointer: on once
        lda mdx                 ;  the mouse moves, from here)
        ora mdy
        beq :+
        lda mouse_on
        bne :+
        inc mouse_on
        jsr pointer_on
:       jsr wheel_key           ; the wheel: a value, or in the window the
        bcs @wk                 ;  balls
        lda wheel
        beq @nw
        ldx #'+'
        ora #0
        bmi :+
        ldx #'-'
:       txa
        sec
@wk:    rts
@nw:    lda in_p1               ; the buttons pressed now (not before)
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
        bne @add
        jsr mouse_cell
        lda mc_row
        bne :+
        lda mc_col              ; the close box
        bne @no
        lda #KEY_CLOSE
        sec
        rts
:       cmp #BAR_ROW
        bne @win
        ldx mc_col
        lda bar_key,x           ; the button there (0: none)
        beq @no
        cmp #'A'                ; (+ and - as they are)
        bcc :+
        ldx tmp
        cpx #MB_RIGHT
        bne :+
        ora #$80                ; the right button: as shifted
:       sec
        rts
@win:   cmp #STA_ROW
        bcs @no
@add:   lda tmp
        cmp #MB_LEFT
        bne @no
        lda #KEY_ADD
        sec
        rts
@no:    clc
        rts

; key_snd: A = a key (kept): its sound (KICK's own, in kick)
key_snd:
        pha
        cmp #KEY_ADD            ; (its hiss)
        beq @r
        ldx #S_POP
        cmp #'+'
        beq @p
        cmp #'N'
        beq @p
        ldx #S_CLICK
        cmp #'K'
        bne @p
@r:     pla
        rts
@p:     txa
        jsr snd_play
        pla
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
        jsr msg_draw
        lda full
        beq :+
        lda #COL_PAPER          ; full screen: the balls alone
        sta VIC_BORDER
        rts
:       lda #COL_FRAME
        sta VIC_BORDER
        ldx #39
:       lda #CH_STRIPES
        sta SCREEN,x
        dex                     ; (on the paper: the font's own title bar)
        bpl :-
        lda #CH_CLOSE
        sta SCREEN
        lda #CH_BLOCK
        sta SCREEN+1
        lda #<(SCREEN+2)
        sta dp
        lda #>(SCREEN+2)
        sta dp+1
        lda #<txt_title
        ldy #>txt_title
        jsr puts
        jsr draw_status
        ; (on to draw_bar)

; draw_bar: the button bar, the values written into it first: ^ the next
; character a key's (the whole button its), * ... * a toggle (lit: big), a
; space the paper between buttons
draw_bar:
        lda full
        beq :+
        rts
:       ldx #':'                ; GRAV:00, GRAV+12, GRAV-12
        lda grav
        beq @gs
        ldx #'+'
        ora #0
        bpl @gs
        ldx #'-'
        eor #$FF
        clc
        adc #1
@gs:    stx v_g
        ldx #'0'-1
        sec
:       inx
        sbc #10
        bcs :-
        adc #'0'+10
        stx v_g+1
        sta v_g+2
        lda elast
        ora #'0'
        sta v_e
        ldx #0                  ; X: the text, Y: the column
        ldy #0
        stx key
        stx kcol
        stx lit
        stx bstart
@n:     lda bar,x
        bne :+
        jmp @rest
:       inx
        cmp #'^'
        bne :+
        lda bar,x               ; ^X: the button's key is X
        sta key
        sty ty                  ; (its letters before it too)
        stx tx
        ldx bstart
@bf:    cpx ty
        bcs @bd
        sta bar_key,x
        inx
        bne @bf
@bd:    ldx tx
        lda #COL_KEY
        sta kcol
        jmp @n
:       cmp #'*'
        bne :+
        lda lit
        eor #1
        sta lit
        jmp @n
:       cmp #' '
        bne @ch
        lda #CH_BLOCK           ; between buttons: the paper, no key
        sta SCREEN+BAR_ROW*40,y
        lda #COL_PAPER
        sta COLRAM+BAR_ROW*40,y
        lda #0
        sta key
        sta bar_key,y
        iny
        sty bstart
        jmp @n
@ch:    jsr scr_rev
        sta SCREEN+BAR_ROW*40,y
        lda kcol                ; a key's letter, a lit toggle, a button
        bne @c
        lda lit
        and big
        beq :+
        lda #COL_ON
        bne @c
:       lda #COL_BTN
@c:     sta COLRAM+BAR_ROW*40,y
        lda #0
        sta kcol
        lda key
        sta bar_key,y
        iny
        jmp @n
@rest:  cpy #40                 ; the rest of the row: paper
        bcs @r
        lda #CH_BLOCK
        sta SCREEN+BAR_ROW*40,y
        lda #COL_PAPER
        sta COLRAM+BAR_ROW*40,y
        lda #0
        sta bar_key,y
        iny
        bne @rest
@r:     rts

; The messages after a balloon popped (the user): note 0 none, 1 GAME OVER,
; 2 CLICK TO BLOW, each MSG_T frames in turn; in the window's middle,
; behind the balls, full screen too.
MSG_ROW = 11
MSG_W   = 13                    ; (both as wide: the one covers the other)
MSG_T   = 150                   ; 3 seconds, 2.5 on NTSC
MSG_AT  = SCREEN + MSG_ROW*40 + (40-MSG_W)/2

; msg_tick: once a step: the other message when this one's time is over
msg_tick:
        lda note
        beq msg_r
        dec note_tm
        bne msg_r
        eor #3                  ; (1, 2)
; msg_set: A = the message, from now on; X and Y lost
msg_set:
        sta note
        lda #MSG_T
        sta note_tm
; msg_draw: the message, or the paper there
msg_draw:
        ldx note
        ldy msg_end,x           ; its last character in msg_txt
        ldx #MSG_W-1
:       lda msg_txt,y
        sta MSG_AT,x
        dey
        dex
        bpl :-
msg_r:  rts
msg_end: .byte MSG_W-1, 2*MSG_W-1, 3*MSG_W-1
msg_txt: fcode "             "
        fcode "  GAME OVER  "
        fcode "CLICK TO BLOW"
        .assert * - msg_txt = 3*MSG_W, error, "the messages' width"

; draw_status: the status line: the score, the best, the balls and the
; step's mean time (ms), or "STOPPED"
draw_status:
        lda full
        beq :+
        rts
:       ldx #39
:       lda #COL_BTN
        sta COLRAM+STA_ROW*40,x
        lda #CH_BLOCK
        sta SCREEN+STA_ROW*40,x
        dex
        bpl :-
        lda #<(SCREEN+STA_ROW*40+1)
        sta dp
        lda #>(SCREEN+STA_ROW*40+1)
        sta dp+1
        lda #0
        sta dig_dot
        lda #<txt_score
        ldy #>txt_score
        jsr puts
        lda score
        sta t0
        lda score+1
        sta t1
        jsr put_num
        lda #<txt_best
        ldy #>txt_best
        jsr puts
        lda best
        sta t0
        lda best+1
        sta t1
        jsr put_num
        inc dp
        inc dp
        lda paused
        beq :+
        lda #<txt_stopped
        ldy #>txt_stopped
        jmp puts
:       lda nb
        sta t0
        lda #0
        sta t1
        jsr put_num
        lda #<txt_balls
        ldy #>txt_balls
        jsr puts
        lda st_ms               ; ms, a tenth
        sta t0
        lda st_ms+1
        sta t1
        inc dig_dot
        jsr put_num
        lda #<txt_ms
        ldy #>txt_ms
        ; (on to puts)

; puts: the text at A/Y (font codes, fcode; $00 at its end) on the
; screen at dp; dp after it
puts:   sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        beq :+
        sta (dp),y
        iny
        bne :-
:       tya
        clc
        adc dp
        sta dp
        bcc :+
        inc dp+1
:       rts

; put_num: t (0-65535) at dp in digits, no leading zeros (with dig_dot:
; the last after a point, "0.5"); dp after them
put_num:
        ldx #4                  ; the digits, highest first
@d:     ldy #0
@s:     lda t0
        sec
        sbc p10_lo,x
        sta tmp
        lda t1
        sbc p10_hi,x
        bcc :+
        sta t1
        lda tmp
        sta t0
        iny
        bne @s
:       tya
        sta digits,x
        dex
        bpl @d
        ldx #4                  ; the first shown: not 0, or the last (the
:       lda digits,x            ;  one before the point with dig_dot)
        bne :+
        dex
        cpx dig_dot
        bne :-
:       ldy #0
@p:     cpx #0
        bne :+
        lda dig_dot
        beq :+
        lda #CH_DOT
        sta (dp),y
        iny
:       lda digits,x
        ora #CH_0
        sta (dp),y
        iny
        dex
        bpl @p
        tya
        clc
        adc dp
        sta dp
        bcc :+
        inc dp+1
:       rts
p10_lo: .byte <1, <10, <100, <1000, <10000
p10_hi: .byte >1, >10, >100, >1000, >10000

; scr_rev: ASCII to a font code (the button bar's text)
scr_rev:
        cmp #$40
        bcc :+
        and #$3F
:       ora #$80
        rts

txt_title:  fcode "BALLS  V", BALLS_VERSION, " "
            .byte 0
txt_score:  fcode "SCORE "
            .byte 0
txt_best:   fcode "  BEST "
            .byte 0
txt_balls:  fcode " BALLS "
            .byte 0
txt_ms:     fcode " MS"
            .byte 0
txt_stopped: fcode "STOPPED"
            .byte 0

; the button bar: the values written in (draw_bar)
bar:    .byte "^GRAV"
v_g:    .byte "+12 BOUNC^E:"
v_e:    .byte "6 *^BIG* ^+ ^- ^KICK ^CLEAR ^QUIT", 0

; the values the keys change: GRAV, BOUNCE (grav, elast)
NVAL = 2
val_key: .byte 'G', 'E'
val_max: .byte 9, 8

ytops:   .byte >(16*16), 0      ; window, full screen
bottoms: .byte 192, 200
sec_frs: .byte 50, 60           ; a second's frames: PAL, NTSC

; the shake, from its end (rest: x 0, y 3) to its start
shk_x:   .byte 0,0,1,0,1,0,2,1,2,0,2,1,3,0,2
shk_y:   .byte 3,3,4,3,2,4,2,4,2,5,1,5,1,5,2

; the sounds (docs/SPEC.md: 12 bytes a row; voice $FF any)
sfx_tab:
.byte $00, $80, $00, $28, $00, $FE, $0C, $09, $00, $00, $00, $FF   ; 0 KICK: noise falling
.byte $01, $10, $00, $0C, $C0, $FF, $0A, $09, $00, $00, $00, $FF   ; 1 (KICK: a low thud)
.byte $FF, $10, $00, $14, $00, $FE, $0A, $08, $00, $00, $03, $FF   ; 2 WALL: a rubber boing (its pitch the
                                                                   ;  ball's: hard)
.byte $FF, $14, $00, $30, $C0, $00, $08, $07, $00, $00, $02, $FF   ; 3 HIT: a glassy blip (ringing with the
                                                                   ;  voice before it; the pitch the ball's)
.byte $FF, $10, $00, $18, $00, $03, $05, $06, $00, $00, $00, $FF   ; 4 POP: a rising bloop
.byte $FF, $80, $00, $80, $00, $00, $01, $00, $A0, $00, $00, $FF   ; 5 CLICK (as the UI's)
.byte V_HISS, $80, $00, $30, $38, $00, $FF, $60, $C4, $00, $00, $FF ; 6 HISS: air, rising
.byte V_HISS, $80, $00, $90, $00, $F4, $09, $07, $00, $00, $00, $08 ; 7 BANG, then
.byte V_HISS, $10, $00, $38, $00, $FF, $18, $09, $00, $00, $06, $09 ; 8  it wails,
.byte V_HISS, $10, $00, $1C, $C0, $FF, $26, $0B, $00, $00, $05, $FF ; 9  sinking away
.byte V_HISS, $10, $00, $10, $00, $03, $08, $07, $00, $00, $04, $0B ; 10 FREE: a rubber chirp, up,
.byte V_HISS, $10, $00, $1C, $00, $05, $08, $07, $00, $00, $04, $0C ; 11  up,
.byte V_HISS, $10, $00, $30, $80, $01, $18, $0A, $00, $00, $03, $FF ; 12  and shimmering off
note_t: .byte 48, 42, 38, 34, 31, 29, 27, 25, 23, 22, 20, 19, 18, 17, 17, 15, 14, 13, 12, 11, 11, 10, 9, 9, 8  ; by size
        .assert RTH = 12, error, "pair: smin = 12 D"

; the balls' colours, in turn (not the paper's, the highlight's, the
; shadow's)
ball_col: .byte 2, 7, 5, 14, 4, 8, 3, 10, 13, 6, 9, 15
.if THEME_IS_DARK
        .byte 12
.else
        .byte 0
.endif
NCOL = * - ball_col

        .include "balls_tab.inc"
PORTS_IRQ = 1                   ; the pointer moved by the IRQ (fr_irq)
PORTS_WHEEL = 1
        .include "ports.inc"
        .include "wheelkey.inc"
wk_keys = val_key
WK_N = NVAL

; the lists (raster.inc, docs/RASTER.md): what mux_build merges the
; multiplexer's IRQ points into. The window: at 67 (row 2, the playfield's
; top) its scroll (the shake) and $D021 the frame's grey (the shake's
; gap); at 242 (row 23's last line) back for the status line; at 251 the
; pointer and the sounds, the KERNAL's IRQ. Full screen: the scroll and
; the paper from the top
RS_SOON = 1
        .include "raster.inc"
tpl_win:
        RS_WAIT SPLIT_TOP
tw_x = * + 2
        RS_POKE VIC_CTRL2, $C8
tw_b = * + 2
        RS_POKE VIC_BG0, COL_FRAME
        RS_WAIT SPLIT_BOT
        RS_POKE VIC_CTRL2, $C8
        RS_POKE VIC_BG0, COL_INK
        RS_WAIT FRAME_LINE
        RS_CALL fr_irq
        RS_KERNAL
        RS_END
tpl_full:
tf_x = * + 2
        RS_POKE VIC_CTRL2, $C8
tf_b = * + 2
        RS_POKE VIC_BG0, COL_PAPER
        RS_WAIT FRAME_LINE
        RS_CALL fr_irq
        RS_KERNAL
        RS_END

MUX_EX  = 1                     ; (each ball's sprite expanded or not)
MUX_N   = MAXB                  ; the multiplexer (docs/SPRITES.md)
MUX_HW0 = 1                     ;  on sprites 1-7
MUX_HWN = 7
MUX_SPTR = SPR_PTRS
        .include "spritemux.inc"

; the font (chars14_mac's codes $00-$DF), copied to FONT at the start
        .segment "FONT"
font_src: .incbin "chars14_mac.bin", 0, $E0*8
        .include "balls_spr.inc" ; spr_rows: past $3800, moved first (start)

        .segment "BSS"
grav:    .res 1                 ; GRAV, signed (1/64 pixel a frame, a frame)
elast:   .res 1                 ; BOUNCE, 0-8 (eighths)
big:     .res 1
full:    .res 1                 ; 1: full screen, the balls alone
paused:  .res 1
nb:      .res 1                 ; the balls: 0 - nb-1
maxb:    .res 1                 ;  at most (MAXB, MAXB_BIG)
oldest:  .res 1                 ; the ball moved next when full
cidx:    .res 1                 ; the next ball's colour
xl:      .res MAXB              ; positions, 1/16 pixel (the middle's:
xh:      .res MAXB              ;  x 0-319, y 0-199)
yl:      .res MAXB
yh:      .res MAXB
vxl:     .res MAXB              ; speeds, 1/16 pixel a frame
vxh:     .res MAXB
vyl:     .res MAXB
vyh:     .res MAXB
slp:     .res MAXB              ; (doze: the steps still; $80 asleep)
dia:     .res MAXB              ; their sizes: pixels across
sz:      .res MAXB              ;  its number (dias)
rl:      .res MAXB              ;  half of it, 1/16 pixels
rh:      .res MAXB
pop:     .res MAXB              ; popping: the frames left
lite:    .res MAXB              ; 1: a balloon let go (floats, wanders)
         .assert lite - xl = (BSTATE-1)*MAXB, error, "a ball's state"
cmx:     .res MAXB              ; its middle as shown, pixels (low byte)
cmy:     .res MAXB
held:    .res 1                 ; the ball being inflated, or NOHELD
note:    .res 1                 ; the message shown (msg_tick)
note_tm: .res 1                 ; its frames left
hv:      .res 2                 ;  its volume, d^3 / 2
g_lo:    .res 2                 ; this step's gravity: a ball's, a balloon's
g_hi:    .res 2
g_fr:    .res 2                 ;  what is left over, quarters
ticks:   .res 1                 ; the steps
score:   .res 2
best:    .res 2                 ; (since the start)
pop_at:  .res 1                 ;  it pops at this (high byte)
w0:      .res 1
w1:      .res 1
w2:      .res 1
of_x:    .res 2
of_y:    .res 2
maxd:    .res 1                 ; the largest ball's size
kbr:     .res 1                 ;  (it + 2) / 2
cn:      .res 1                 ; (collide: the balls it sees)
ady:     .res 1                 ;  |dy|
kx:      .res MAXB              ;  x / 2
xs_ord:  .res MAXB              ;  the balls by x
xs_on:   .res 1                 ;  nb as last sorted
sw_a:    .res 1
sw_b:    .res 1
hi4:     .res 256               ; i / 16
lo4:     .res 256               ; i * 16 (low byte)
bn_x:    .res 1
prof:    .res 20                ; (BALLS_PROF)
pc_pair: .res 1
pc_go:   .res 1
pr_l:    .res 1
pr_h:    .res 1
pr_x:    .res 1
pr_y:    .res 1
lf:      .res 1                 ; rs_frame after the last rs_set
lpf:     .res 2                 ; a frame's lines
sec_fr:  .res 1                 ;  a second's frames
t_l0:    .res 2                 ; the step's start: line, frame
t_f0:    .res 1
st_f:    .res 1                 ; the second's start (rs_frame)
st_n:    .res 1                 ; the steps in it so far
st_sum:  .res 3                 ;  their lines
st_ms:   .res 2                 ; the last second's: ms x 10
dig_dot: .res 1
digits:  .res 5
shk_v:   .res 1                 ; $D016 in the playfield (the shake)
dsz:     .res 1                 ; two balls' (half their sizes together)
d2:      .res 2                 ; its square
rr:      .res 1                 ; 16384 / its square
ytop:    .res 2                 ; the window's top and floor, 1/16 pixel
ybot:    .res 2
bi:      .res 1                 ; the two balls (pair)
bj:      .res 1
dx:      .res 1                 ; between them, pixels
dy:      .res 1
dd:      .res 2                 ; dx^2 + dy^2
fpush:   .res 1
wy0:     .res 1                 ; (impulse: vi - vj down)
wy1:     .res 1
smin:    .res 2                 ; an impulse from this speed (s) on
ma:      .res 1                 ; (mul8)
mb:      .res 1
ml:      .res 1
mh:      .res 1
um_x:    .res 1
sql:     .res 512               ; n^2/4, n 0-511 (mul8)
sqh:     .res 512
s0:      .res 1
s1:      .res 1
s2:      .res 1
t0:      .res 1
t1:      .res 1
m0:      .res 1
m1:      .res 1
m2:      .res 1
p0:      .res 1
p1:      .res 1
p2:      .res 1
n0:      .res 1
n1:      .res 1
n2:      .res 1
d0:      .res 1
d1:      .res 1
r0:      .res 1
r1:      .res 1
a0:      .res 1                 ; (impulse: q's sums)
a1:      .res 1
a2:      .res 1
a3:      .res 1
sgn:     .res 1
msg:     .res 1
tmp:     .res 1
dir:     .res 1
key:     .res 1
kcol:    .res 1
lit:     .res 1
bstart:  .res 1
tx:      .res 1
ty:      .res 1
seed:    .res 2
mb_prev: .res 1
shk:     .res 1                 ; the shake: frames left
ox:      .res 1                 ; the sprites' x, y at 0, 0 (shaken)
oy:      .res 1
six:     .res 1                 ; (snd_tick: NTSC's frames)
ntsc:    .res 1                 ; the sound driver's state
sv_start: .res 3
sv_wave: .res 3
sv_flo:  .res 3
sv_fhi:  .res 3
sv_slo:  .res 3
sv_shi:  .res 3
sv_dur:  .res 3
sv_ad:   .res 3
sv_sr:   .res 3
sv_pw:   .res 3
sv_loop: .res 3
sv_lcnt: .res 3
sv_next: .res 3
sv_idle: .res 3
tmp_sid: .res 1
tmp_sv:  .res 1
bar_key: .res 40
pc_t:    .res 1                 ; (ports.inc)
pc_w:    .res 1
