; ===========================================================================
; balls - coloured balls bouncing in gravity and off each other: a demo
; (docs/SHELL.md, Commands)
;
;   BALLS             the balls until Q
;
; Up to seven balls (sprites 0-6, multicolour: a highlight, a shadow). A
; click in the window adds one where the pointer is (the eighth replaces
; the oldest). In the button bar, each with its value:
;   GRAV    gravity, 0-9 (0: none, the balls float)
;   BOUNCE  0-8: how much of its speed a ball keeps in a bounce (8 all of
;           it, 0 none), off the walls and off each other
;   BIG     the balls twice the size (a toggle, lit when on)
;   NEW     a ball at a random place;  KICK  every ball thrown up, and
;           the screen shaken a little (the VIC's smooth scroll)
;   CLEAR   no balls;  QUIT
; The letter raises a value (round to the lowest after the highest), the
; letter shifted lowers it; a click raises it, the right button lowers it.
; SPACE stops and goes on, F or C= + F full screen (again, or RUN/STOP:
; back), Q, C= + Q or the close box quits.
;
; The physics, once a frame: positions and speeds in 1/16 pixel (16 bits,
; signed), gravity added to each speed down, the speeds to the positions.
; Two balls closer than a ball's size (dx and dy in pixels, d = dx^2 + dy^2
; from a table of squares) and coming closer get the impulse of a
; collision of equal masses: along the line between their middles, the
; part of their speed against each other along it, times (1 + BOUNCE/8)/2,
; taken from one and given to the other (so momentum stays); and they are
; pushed apart by as much as they overlap, so they do not stick. A wall
; turns the speed towards it round, times BOUNCE/8; the floor slows a ball
; rolling on it. Speeds are kept below 10 pixels a frame.
;
; Sounds: the sound driver in its small form (src/sound.s, SND_SMALL, as
; in xdos64) built in, with BALLS' own table (sfx_tab): a hard bounce off a
; wall or another ball, a kick, a new ball, a click for the other buttons.
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 1                 ; the ROM's upper case and graphics set
        .include "glyphs.inc"

.define BALLS_VERSION "0.09"


SCREEN  = $0400
COLRAM  = $D800
VIC_SP0X   = $D000              ; sprite 0's x (then y, sprite 1's ...)
VIC_SP0Y   = $D001
VIC_SPXMSB = $D010              ; bit 8 of each sprite's x
VIC_CTRL1  = $D011              ; the vertical smooth scroll (bits 0-2)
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
VIC_SP0COL = $D027
FRAME_LINE = 251                ; below the screen (once a frame: PAL, NTSC)
CH_BLOCK = $A0                  ; a reversed space: the cell all colour
CIA1_PRA = $DC00                ; (ports.inc)
SPR_DATA = $3000                ; the pointer's sprite (ports.inc)
BALL_SPR = $3040                ; the balls' sprite
NB       = 7                    ; balls: sprites 0-6
KEY_CBM_Q = $AB                 ; C= + Q, as GETIN gives it
KEY_CBM_F = $BB                 ; C= + F
KEY_CLOSE = $FF                 ; (the close box clicked)
KEY_ADD   = $FE                 ; (a click in the window: a ball there)
BAR_ROW  = 1
STA_ROW  = 24
VMAX     = 160                  ; the highest speed: 10 pixels a frame
COL_HI   = 1                    ; the highlight: white
COL_SH   = 11                   ; the shadow: dark grey

; the values at the start
DEF_G = 3
DEF_E = 6

; BALLS' sounds (sfx_tab's rows)
S_KICK  = 0                     ; (and S_KICK+1 with it, on another voice)
S_WALL  = 2
S_HIT   = 3
S_POP   = 4
S_CLICK = 5
HARD_W  = 40                    ; a bounce heard: 2.5 pixels a frame
HARD_H  = 3                     ; (off a ball: s from $300)
SHAKE   = 14                    ; the shake's frames

        .segment "ZEROPAGE"
cp:     .res 2                  ; (puts)
dp:     .res 2                  ; (puts: where on the screen)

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
        sta big
        sta paused
        sta mb_prev
        sta NDX
        ldx #NB-1
:       sta on,x
        dex
        bpl :-
        lda #NB-1
        sta oldest
        lda #DEF_G
        sta grav
        lda #DEF_E
        sta elast
        lda #0
        sta shk
        jsr shake               ; (the scroll as it should be)
        jsr snd_init
        jsr mouse_init
        ldx #63                 ; the ball
:       lda ball,x
        sta BALL_SPR,x
        dex
        bpl :-
        ldx #NB-1               ; the balls: the shape, the colours
:       lda #BALL_SPR/64
        sta SPR_PTRS,x
        lda ball_col,x
        sta VIC_SP0COL,x
        dex
        bpl :-
        lda #COL_HI
        sta VIC_SPMC0
        lda #COL_SH
        sta VIC_SPMC1
        lda #0                  ; in front of the text, multicolour (not
        sta VIC_SPPRI           ;  the pointer)
        sta VIC_SPXMSB
        sta VIC_SPREN
        lda #(1 << NB) - 1
        sta VIC_SPMC
        lda VIC_RASTER          ; the seed: never 0
        ora #1
        sta seed
        lda TIME+2
        sta seed+1
        jsr limits
        jsr draw_screen
        jsr new_ball            ; three to start with
        jsr new_ball
        jsr new_ball

; the loop: a frame, the balls moved, then the keys and the mouse
loop:   lda VIC_RASTER          ; below the screen
        cmp #FRAME_LINE
        bne loop
:       cmp VIC_RASTER          ; (that line left: once a frame)
        beq :-
        lda paused
        bne :+
        jsr step
        jsr collide
        jsr walls
:       jsr shake
        jsr show
        jsr snd_tick
        jsr poll
        bcc loop

; quit: the sprites off, the screen and its colours as they were
quit:   jmp sys_quit            ; the machine as it was (app.inc)
QUIT_HOOK = 1
quit_hook:                      ; (then app.inc: silent, sprites off, ...)
        lda #0                  ; not shaken
        sta shk
        jsr shake
        sta VIC_SPXMSB
        sta VIC_SPMC
        sta VIC_SPXEXP
        sta VIC_SPYEXP
        rts

; ---------------------------------------------------------------------------
; Quitting: the machine as it was (common/app.inc)

APP_QUITFX = $4000              ; the TV off on quitting: 6 pages lent (past the BSS)
        .include "app.inc"

; ---------------------------------------------------------------------------
; The physics

; step: gravity into the speeds down, the speeds into the positions
step:   ldx #NB-1
@b:     lda on,x
        beq @n
        lda vyl,x
        clc
        adc grav
        sta vyl,x
        bcc :+
        inc vyh,x
:       lda xl,x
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
        bpl @b
        rts

; collide: every two balls
collide:
        ldx #0
@i:     stx bi
        lda on,x
        beq @ni
        txa
        tay
@j:     iny
        cpy #NB
        bcs @ni
        lda on,y
        beq @j
        sty bj
        jsr pair
        ldy bj
        jmp @j
@ni:    ldx bi
        inx
        cpx #NB-1
        bcc @i
        rts

; pair: balls bi and bj: apart, or pushed apart and bounced off each other
pair:   ldx bi
        ldy bj
        lda xl,y                ; dx = (xj - xi) / 16: pixels
        sec
        sbc xl,x
        sta t0
        lda xh,y
        sbc xh,x
        sta t1
        jsr asr4
        jsr near
        bcs @r
        sta dx
        ldx bi
        ldy bj
        lda yl,y                ; dy
        sec
        sbc yl,x
        sta t0
        lda yh,y
        sbc yh,x
        sta t1
        jsr asr4
        jsr near
        bcs @r
        sta dy
        lda dx                  ; dd = dx^2 + dy^2
        jsr absa
        tax
        lda sq_lo,x
        sta dd
        lda sq_hi,x
        sta dd+1
        lda dy
        jsr absa
        tax
        lda sq_lo,x
        clc
        adc dd
        sta dd
        lda sq_hi,x
        adc dd+1
        sta dd+1
        lda dd                  ; not touching: dd >= D^2
        cmp d2
        lda dd+1
        sbc d2+1
        bcs @r
        lda dd                  ; one on the other: as if side by side
        ora dd+1
        bne :+
        lda #1
        sta dx
        sta dd
:       jsr push
        jmp impulse
@r:     rts

; push: apart along (dx, dy), each by about half the overlap:
; f = (D^2 - dd) R / 256 (R = 16384 / D^2), then d f / 16 (1/16 pixels)
push:   lda d2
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
        lda dx
        jsr dmul_f
        ldx bi
        ldy bj
        lda xl,x                ; xi - , xj +
        sec
        sbc t0
        sta xl,x
        lda xh,x
        sbc t1
        sta xh,x
        lda xl,y
        clc
        adc t0
        sta xl,y
        lda xh,y
        adc t1
        sta xh,y
        lda dy
        jsr dmul_f
        ldx bi
        ldy bj
        lda yl,x
        sec
        sbc t0
        sta yl,x
        lda yh,x
        sbc t1
        sta yh,x
        lda yl,y
        clc
        adc t0
        sta yl,y
        lda yh,y
        adc t1
        sta yh,y
        rts

; dmul_f: t = A (signed) * f / 16
dmul_f: sta sgn
        jsr absa
        sta m0
        lda #0
        sta m1
        lda fpush
        sta m2
        jsr umul
        lda p0
        sta t0
        lda p1
        sta t1
        jsr neg_sgn
        jmp asr4

; impulse: s = (vi - vj) . d; coming closer (s > 0): q = s (8 + BOUNCE)
; 16 / dd, and q d / 256 from vi to vj
impulse:
        ldx bi
        ldy bj
        lda vxl,x
        sec
        sbc vxl,y
        sta m0
        lda vxh,x
        sbc vxh,y
        sta m1
        lda dx
        sta m2
        jsr smul
        lda p0
        sta s0
        lda p1
        sta s1
        lda p2
        sta s2
        ldx bi
        ldy bj
        lda vyl,x
        sec
        sbc vyl,y
        sta m0
        lda vyh,x
        sbc vyh,y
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
        lda m0
        ora m1
        bne :+
@apart: rts                     ; (0: side by side)
@big:   lda #$FF                ; (more than 16 bits: the most)
        sta m0
        sta m1
:       lda m1                  ; hard enough: heard
        cmp #HARD_H
        bcc :+
        lda #S_HIT
        jsr snd_play
:       lda elast
        clc
        adc #8
        sta m2
        jsr umul                ; s (8 + BOUNCE)
        lda p2
        cmp #$10
        bcc :+
        lda #$0F                ; (kept within 24 bits after the shift)
        sta p2
        lda #$FF
        sta p1
        sta p0
:       ldy #4                  ; x 16
:       asl p0
        rol p1
        rol p2
        dey
        bne :-
        lda p0
        sta n0
        lda p1
        sta n1
        lda p2
        sta n2
        lda dd
        sta d0
        lda dd+1
        sta d1
        jsr udiv                ; q = that / dd
        lda n2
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

; walls: each ball kept in the window, bounced off its sides
walls:  ldx #NB-1
@b:     lda on,x
        bne :+
        jmp @n
:       lda xh,x                ; the left side: x < 0
        bpl @rt
        lda #0
        sta xl,x
        sta xh,x
        lda vxh,x
        bpl @rt
        jsr bvx
@rt:    lda xl,x                ; the right: x >= xmax
        cmp xmax
        lda xh,x
        sbc xmax+1
        bvc :+
        eor #$80
:       bmi @tp
        lda xmax
        sta xl,x
        lda xmax+1
        sta xh,x
        lda vxh,x
        bmi @tp
        jsr bvx
@tp:    lda yl,x                ; the top: y < ytop
        cmp ytop
        lda yh,x
        sbc ytop+1
        bvc :+
        eor #$80
:       bpl @bt
        lda ytop
        sta yl,x
        lda ytop+1
        sta yh,x
        lda vyh,x
        bpl @bt
        jsr bvy
@bt:    lda yl,x                ; the floor: y >= ybot
        cmp ybot
        lda yh,x
        sbc ybot+1
        bvc :+
        eor #$80
:       bmi @cap
        lda ybot
        sta yl,x
        lda ybot+1
        sta yh,x
        jsr fric                ; rolling on it: slower
        lda vyh,x
        bmi @cap
        jsr bvy
@cap:   jsr cap
@n:     dex
        bmi :+
        jmp @b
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
@s:     lda #S_WALL
        jmp snd_play

; bounce: t = -t * BOUNCE / 8
bounce: lda t1
        eor #$80                ; (the sign it gets: the other)
        sta sgn
        lda t1
        bpl :+
        jsr neg_t
:       lda t0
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
fric:   lda vxl,x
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

; show: the sprites where the balls are; those not there off
show:   lda #0
        sta msb
        sta en
        ldx #NB-1
@b:     txa
        asl a
        tay
        lda on,x
        beq @off
        lda xh,x                ; x / 16 + 24
        sta t1
        lda xl,x
        lsr t1
        ror a
        lsr t1
        ror a
        lsr t1
        ror a
        lsr t1
        ror a
        clc
        adc ox                  ; (24, shaken)
        sta VIC_SP0X,y
        lda t1
        adc #0
        lsr a                   ; bit 8 into msb
        rol msb
        lda yh,x                ; y / 16 + 50
        sta t1
        lda yl,x
        lsr t1
        ror a
        lsr t1
        ror a
        lsr t1
        ror a
        lsr t1
        ror a
        clc
        adc oy                  ; (50, shaken)
        sta VIC_SP0Y,y
        sec
        rol en
        jmp @n
@off:   asl msb
        asl en
@n:     dex
        bpl @b
        lda VIC_SPXMSB          ; the pointer's bits kept
        and #PTR_BIT
        ora msb
        sta VIC_SPXMSB
        lda VIC_SPREN
        and #PTR_BIT
        ora en
        sta VIC_SPREN
        rts

; limits: the ball's size and the window's sides, from big and full
limits: ldx big
        lda sizes,x
        sta dsz
        lda d2s_lo,x
        sta d2
        lda d2s_hi,x
        sta d2+1
        lda rrs,x
        sta rr
        lda exps,x              ; the sprites expanded (not the pointer)
        sta VIC_SPXEXP
        sta VIC_SPYEXP
        lda #<320               ; xmax = (320 - D) 16
        sec
        sbc dsz
        sta t0
        lda #>320
        sbc #0
        sta t1
        jsr shl4
        lda t0
        sta xmax
        lda t1
        sta xmax+1
        ldx full                ; ytop: 0 or row 2's (16 16)
        lda ytops,x
        sta ytop+1
        lda #0
        sta ytop
        lda bottoms,x           ; ybot = (bottom - D) 16
        sec
        sbc dsz
        sta t0
        lda #0
        sta t1
        jsr shl4
        lda t0
        sta ybot
        lda t1
        sta ybot+1
        rts

; ---------------------------------------------------------------------------
; New balls

; slot: X a ball to use: a free one, or the oldest
slot:   ldx #0
:       lda on,x
        beq @f
        inx
        cpx #NB
        bne :-
        ldx oldest
        inx
        cpx #NB
        bcc :+
        ldx #0
:       stx oldest
@f:     lda #1
        sta on,x
        rts

; new_ball: at a random place across, at the top, going sideways
new_ball:
        jsr rnd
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
        jmp set_v

; add_ball: one where the pointer is (its middle there), a little up
add_ball:
        lda dsz                 ; x: px - D/2 (0 at least)
        lsr a
        sta tmp
        lda px
        sec
        sbc tmp
        sta t0
        lda px+1
        sbc #0
        sta t1
        bcs :+
        lda #0
        sta t0
        sta t1
:       jsr shl4
        jsr slot
        lda t0
        sta xl,x
        lda t1
        sta xh,x
        lda py                  ; y: py - D/2 (the walls keep it in)
        sec
        sbc tmp
        sta t0
        lda #0
        sbc #0
        sta t1
        jsr shl4
        lda t0
        sta yl,x
        lda t1
        sta yh,x
        jsr rnd
        and #$1F
        sec
        sbc #$10
        jsr set_v
        jsr rnd                 ; up: -16 to -47
        and #$1F
        clc
        adc #$10
        eor #$FF
        clc
        adc #1
        sta vyl,x
        lda #$FF
        sta vyh,x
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

; kick: every ball up (64-127) and sideways (-64 to 63); the screen shaken,
; a thump
kick:   lda #SHAKE
        sta shk
        lda #S_KICK
        jsr snd_play
        lda #S_KICK+1
        jsr snd_play
        ldx #NB-1
@b:     lda on,x
        beq @n
        jsr rnd
        and #$3F
        clc
        adc #$40
        sta tmp
        lda vyl,x
        sec
        sbc tmp
        sta vyl,x
        bcs :+
        dec vyh,x
:       jsr rnd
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
@n:     dex
        bpl @b
        rts

; shake: the screen (the VIC's smooth scroll) and the balls (ox, oy) a
; few pixels off while shk counts down; below the screen, once a frame
shake:  ldx shk
        beq :+
        dec shk
:       lda VIC_CTRL1           ; (bit 7, the raster's: 0)
        and #$78
        ora shk_y,x
        sta VIC_CTRL1
        lda VIC_CTRL2
        and #$F8
        ora shk_x,x
        sta VIC_CTRL2
        lda shk_x,x
        clc
        adc #24
        sta ox
        lda shk_y,x
        clc
        adc #50-3
        sta oy
        lda #0
        rts

; ---------------------------------------------------------------------------
; Sounds: xdos64's driver, with sfx_tab (snd = 1 when it is there)

snd_init:
        lda PALNTS              ; NTSC: the pitch scaled, a frame in six
        eor #1                  ; left out (as xdos64 does)
        and #1
        sta ntsc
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

; snd_play: A = the sound; keeps X, Y
snd_play = sfx_play

; snd_tick: once a video frame; on NTSC every sixth left out, so the
; sounds keep their 50 Hz length
snd_tick:
        lda ntsc
        beq :+
        dec six
        bne :+
        lda #6
        sta six
        rts
:       jmp snd_frame


; the driver (src/sound.s) and what it needs: the SID, the table, its state
SND_CORE = 1
SND_SMALL = 1
SND_IN_CODE = 1
SID     = $D400
SIGVOL  = $D418
fx_tab  = sfx_tab
idea_tab = sfx_tab
        .include "sound.s"
        .segment "CODE"

; key_snd: A = a key (kept): its sound (KICK's own, in kick; Q none)
key_snd:
        pha
        ldx #S_POP
        cmp #KEY_ADD
        beq @p
        ldx #S_CLICK
        cmp #'K'
        bne @p
        pla
        rts
@p:     txa
        jsr snd_play
        pla
        rts

; ---------------------------------------------------------------------------
; Arithmetic

; umul: p (24 bits) = m0 m1 (16) * m2 (8), unsigned (Y used)
umul:   lda #0
        sta p0
        sta p1
        sta p2
        ldy #8
@l:     asl p0
        rol p1
        rol p2
        asl m2
        bcc @n
        lda p0
        clc
        adc m0
        sta p0
        lda p1
        adc m1
        sta p1
        bcc @n
        inc p2
@n:     dey
        bne @l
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

; near: t (signed pixels) closer than a ball's size: carry clear, A = t0;
; carry set: not
near:   lda t1
        bne @m
        lda t0
        cmp dsz
        rts
@m:     cmp #$FF
        bne @far
        lda t0
        bpl @far
        eor #$FF
        clc
        adc #1
        cmp dsz
        bcs @far
        lda t0
        rts
@far:   sec
        rts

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

; poll: RUN/STOP, a key, the mouse; carry set: quit
poll:   lda STKEY               ; RUN/STOP: out of full screen, else quit
        cmp #$7F
        bne @key
:       lda STKEY               ; (let go first)
        cmp #$7F
        beq :-
        lda full
        bne @full
        sec
        rts
@key:   jsr GETIN
        bne :+
        jsr mouse               ; a click: as its key
        bcs :+
        clc
        rts
:       cmp #'Q'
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
        bne :+
        jsr new_ball
        clc
        rts
:       cmp #'K'
        bne :+
        jsr kick
        clc
        rts
:       cmp #'C'
        bne :+
        lda #0
        ldx #NB-1
@c:     sta on,x
        dex
        bpl @c
        clc
        rts
:       cmp #'B'
        bne :+
        lda big
        eor #1
        sta big
        jsr limits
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
@val:   lda grav,y              ; (grav, elast: in that order)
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

; mouse: the pointer follows the mouse; a click on a button: carry set, A
; its key (shifted: the right button), on the close box KEY_CLOSE, in the
; window (or anywhere in full screen) KEY_ADD
mouse:  jsr read_ports
        lda in_potx
        ldy mx_old
        jsr mdelta
        sty mx_old
        sta mdx
        lda in_poty
        ldy my_old
        jsr mdelta
        sty my_old
        eor #$FF
        clc
        adc #1
        sta mdy
        ora mdx
        beq @still
        lda mouse_on
        bne @move
        inc mouse_on
        jsr pointer_on
@move:  lda mdx
        ldx #0
        jsr move_axis
        lda mdy
        ldx #2
        jsr move_axis
        jsr pointer_pos
@still: lda in_p1               ; the buttons pressed now (not before)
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

; draw_screen: solid cells in the paper's colour; unless full, the title
; bar, the button bar and the status line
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
        lda #COL_PAPER          ; full screen: the balls alone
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
        ldx #39
        lda #COL_BTN
:       sta COLRAM+STA_ROW*40,x
        dex
        bpl :-
        ; (on to draw_bar)

; draw_bar: the button bar, the values written into it first: ^ the next
; letter a key's (the whole button its), * ... * a toggle (lit: big), a
; space the paper between buttons
draw_bar:
        lda full
        beq :+
        rts
:       lda grav
        ora #'0'
        sta v_g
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

; puts: the text at A/Y ($00 at its end) on the screen at dp, reversed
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

txt_title: .byte "BALLS  V", BALLS_VERSION, " ", 0
txt_help:  .byte "CLICK: A BALL; LETTER MORE, SHIFT LESS", 0

; the button bar: the values written in (draw_bar)
bar:    .byte " ^GRAV:"
v_g:    .byte "3 BOUNC^E:"
v_e:    .byte "6 *^BIG* ^NEW ^KICK ^CLEAR ^QUIT", 0

; the values the keys change: GRAV, BOUNCE (grav, elast)
NVAL = 2
val_key: .byte 'G', 'E'
val_max: .byte 9, 8

; the two sizes: small, big
sizes:   .byte 21, 42
d2s_lo:  .byte <441, <1764
d2s_hi:  .byte >441, >1764
rrs:     .byte 37, 9            ; 16384 / D^2
exps:    .byte 0, (1 << NB) - 1
ytops:   .byte >(16*16), 0      ; window, full screen
bottoms: .byte 192, 200

; the shake, from its end (rest: x 0, y 3) to its start
shk_x:   .byte 0,0,1,0,1,0,2,1,2,0,2,1,3,0,2
shk_y:   .byte 3,3,4,3,2,4,2,4,2,5,1,5,1,5,2

; the sounds (docs/SPEC.md: 12 bytes a row; voice $FF any)
sfx_tab:
.byte $00, $80, $00, $28, $00, $FE, $0C, $09, $00, $00, $00, $FF   ; 0 KICK: noise falling
.byte $01, $10, $00, $0C, $C0, $FF, $0A, $09, $00, $00, $00, $FF   ; 1 (KICK: a low thud)
.byte $FF, $10, $00, $14, $00, $FF, $02, $05, $00, $00, $00, $FF   ; 2 WALL: a soft tock
.byte $FF, $40, $00, $30, $00, $00, $02, $04, $00, $08, $00, $FF   ; 3 HIT: a click
.byte $FF, $10, $00, $18, $00, $03, $05, $06, $00, $00, $00, $FF   ; 4 POP: a rising bloop
.byte $FF, $80, $00, $80, $00, $00, $01, $00, $A0, $00, $00, $FF   ; 5 CLICK (as the UI's)

; the balls' colours
ball_col: .byte 2, 7, 5, 14, 4, 8, 3

        .include "balls_tab.inc"
        .include "ports.inc"

        .segment "BSS"
grav:    .res 1                 ; GRAV, 0-9 (1/16 pixel a frame, a frame)
elast:   .res 1                 ; BOUNCE, 0-8 (eighths)
big:     .res 1
full:    .res 1                 ; 1: full screen, the balls alone
paused:  .res 1
oldest:  .res 1                 ; the ball replaced next
on:      .res NB                ; each ball: 1 there
xl:      .res NB                ; positions, 1/16 pixel (the sprite's
xh:      .res NB                ;  top left: x 0-319, y 0-199)
yl:      .res NB
yh:      .res NB
vxl:     .res NB                ; speeds, 1/16 pixel a frame
vxh:     .res NB
vyl:     .res NB
vyh:     .res NB
dsz:     .res 1                 ; the ball's size (pixels)
d2:      .res 2                 ; its square
rr:      .res 1                 ; 16384 / its square
xmax:    .res 2                 ; the window's sides, 1/16 pixel
ytop:    .res 2
ybot:    .res 2
bi:      .res 1                 ; the two balls (pair)
bj:      .res 1
dx:      .res 1                 ; between them, pixels
dy:      .res 1
dd:      .res 2                 ; dx^2 + dy^2
fpush:   .res 1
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
sgn:     .res 1
msg:     .res 1
msb:     .res 1
en:      .res 1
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
