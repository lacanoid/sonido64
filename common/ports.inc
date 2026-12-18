; ===========================================================================
; ports.inc - control ports, 1351 mouse, pointer (shared by Sonido64 and
; Minibench)
;
; read_ports reads everything once a frame: the SID POT registers (the
; 1351 in port 1, proportional mode) and the joystick lines of both ports.
; The program notices the mouse when it first moves (mdx/mdy) and then
; calls pointer_on; the pointer is sprite 7. Until then a joystick in
; port 1 can work like one in port 2. Buttons: left = fire line, right =
; up line of port 1. The wheel (PORTS_WHEEL): wheel_poll, wheel_top.
; Needs from the program: SCREEN, SPR_DATA (64 bytes the VIC-II sees),
; CIA1_PRA.
;
; PORTS_IRQ = 1 (docs/GUI.md, The pointer in the IRQ): the mouse is read and
; the pointer moved by the frame IRQ, once a frame whatever the main loop
; does. The program's IRQ calls mouse_frame first thing (a frame after the
; last keyboard scan), or mouse_irq_on gives it one (PORTS_IRQ_OWN); the
; main loop calls mouse_get instead of read_ports and the movement: in_p1,
; in_p2 (the lines held, and those pressed since, so a quick click is seen),
; mdx, mdy (the movement since, the pointer already moved). It still shows
; the pointer itself (pointer_on) when the mouse first moves.
; ===========================================================================

PORTS_RASTER = $D012            ; the raster line (mouse_init's wait)
SID_POTX = $D419
SID_POTY = $D41A
CIA1_PRB = $DC01
SPR_PTRS = SCREEN + $3F8
.ifndef PTR_SPR
PTR_SPR = 7                     ; the pointer's sprite (a program may give
.endif                          ;  another: BALLS 0, in front of the balls)
PTR_BIT = 1 << PTR_SPR
VIC_SPRX = $D000 + PTR_SPR*2
VIC_SPRY = $D001 + PTR_SPR*2
VIC_SPRXHI = $D010
VIC_SPREN = $D015
VIC_SPRCOL = $D027 + PTR_SPR
MB_LEFT = $10
MB_RIGHT = $01
.ifdef PORTS_IRQ_OWN
PORTS_CTRL1 = $D011             ; (mouse_irq_on: the raster IRQ)
PORTS_IRR = $D019
PORTS_IMR = $D01A
PORTS_ICR1 = $DC0D
MOUSE_LINE = 0                  ; the top border (PAL, NTSC): from 251 the
                                ;  IRQ with the KERNAL's ran on past NTSC's
                                ;  last line, and waits on lines 256 and up
                                ;  (uci.inc's timeouts) never saw them
.endif

        .segment "BSS"
in_p1:    .res 1                ; port 1 lines pressed (read_ports)
in_p2:    .res 1                ; port 2 lines pressed
in_potx:  .res 1                ; SID POT X, Y
in_poty:  .res 1
mouse_on: .res 1                ; 1 once the mouse has moved
mx_old:   .res 1
my_old:   .res 1
md_old:   .res 1
md_new:   .res 1
mdx:      .res 1                ; movement this frame
mdy:      .res 1
pos:      .res 4                ; pointer x (0-319), y (0-199), 16 bits each
px = pos
py = pos + 2
ma_d:     .res 1
mc_col:   .res 1                ; the cell under the pointer
mc_row:   .res 1
ptr_shape: .res 1               ; the pointer drawn: 0 arrow, 1 hand, 2 busy
.ifdef PORTS_BUSY
busy_prev: .res 1               ; the shape before busy_on
busy_t:   .res 1                ; busy_tick's frames
busy_f:   .res 1                ; busy_tick: the first byte drawn
.endif
ptr_hot:  .res 1                ; its hot spot's x
.ifdef PORTS_IRQ
ir_p1:    .res 1                ; read_ports, in the IRQ: port 1, port 2
ir_p2:    .res 1                ;  (the POT lines: in_potx, in_poty)
m_lat1:   .res 1                ; the lines held since mouse_get
m_lat2:   .res 1
m_ax:     .res 2                ; the movement since mouse_get (x, y)
.ifdef PORTS_IRQ_OWN
mi_cinv:  .res 2                ; the IRQ mouse_irq_on found
.endif
pp_t = md_old                   ; (pointer_pos: interrupts off, as mdelta)
pp_w = md_new
.endif
.ifdef PORTS_WHEEL
m_seen:   .res 1                ; the 1351 seen: its POT values have moved
wheel:    .res 1                ; wheel_poll: lines to scroll (signed)
wh_prev:  .res 1                ;  port 1's wheel lines, as last seen
.ifdef PORTS_IRQ
m_wh:     .res 1                ; the IRQ's: notches since wheel_poll (signed)
wt_top:   .res 1                ; wheel_top's (mdelta's are the IRQ's)
wt_max:   .res 1
.else
wt_top = md_old                 ; wheel_top's (mdelta's, free then)
wt_max = md_new
.endif
.endif

; srow: a sprite's row of 24 pixels drawn in the source, '#' a pixel set
; (the busy cloud below; UILAB's pan hands, cmds/uidrag.inc)
.macro srow s
        .assert .strlen(s) = 24, error, "srow: 24 pixels"
        .local v
        v .set 0
        .repeat 24, i
          .if .strat(s, i) = $23          ; '#'
            v .set v | (1 << (23 - i))
          .endif
        .endrep
        .byte ^v, >v, <v
.endmacro

        .segment "RODATA"
arrow:  .byte $80,0,0, $C0,0,0, $E0,0,0, $F0,0,0, $F8,0,0, $FC,0,0
        .byte $FE,0,0, $FF,0,0, $F8,0,0, $D8,0,0, $8C,0,0, $0C,0,0
        .byte $06,0,0, $06,0,0
        .res 64 - 42, 0
; the pointing hand: while picking a target (a slot to store into or
; recall from, the next effect of a chain); the fingertip points
hand:   .byte $06,$00,0, $0F,$00,0, $0F,$00,0, $0F,$00,0, $0F,$F0,0, $0F,$7C,0
        .byte $0F,$6E,0, $6F,$6F,0, $FF,$FF,0, $FF,$FF,0, $7F,$FF,0, $3F,$FF,0
        .byte $3F,$FE,0, $1F,$FE,0, $1F,$FC,0, $0F,$FC,0, $0F,$F8,0
        .res 64 - 51, 0
.ifdef PORTS_BUSY
; the busy pointer (busy_on): a sleeping cloud, "z Z" rising from it. One
; row a line, '#' a pixel set: edit the picture, srow makes the bytes.
; Rows 0-9 are only the z's (busy_tick draws them one by one).
busy:   srow "..................######"   ;  0  the big Z
        srow "......................#."
        srow ".....................#.."
        srow "....................#..."
        srow "...................#...."
        srow "..................######"   ;  5
        srow ".............####......."   ;  6  the small z
        srow "...............#........"
        srow "..............#........."
        srow ".............####......."   ;  9
        srow ".......####............."   ; 10  the cloud
        srow ".....########..........."
        srow "....##########..###....."
        srow "...###########.#####...."
        srow ".###################...."
        srow "#####################..."   ; 15
        srow "#####################..."
        srow "####.##.#####.##.####..."   ;     its eyes, closed
        srow "#####..#######..#####..."
        srow "#####################..."
        srow ".###################...."   ; 20
        .byte 0
.endif

hot_x:  .byte 0, 5                ; arrow, hand (, busy): x of the hot spot
.ifdef PORTS_BUSY
        .byte 0
.endif
ptr_col: .byte COL_POINTER, COL_HAND
.ifdef PORTS_BUSY
        .byte COL_BUSY
.endif


        .segment "CODE"

; read_ports: in_potx/in_poty, and in_p2/in_p1 (a bit set for each line
; pressed). The POT registers follow port 1 while $DC00 = $7F (as the IRQ
; leaves it, long enough before). For the joystick lines all keyboard
; columns are driven high, so held keys cannot pull a line low.
; (Tests replace this routine with one that copies $02A7-$02AA.)
.ifdef PORTS_IRQ
.ifdef PORTS_IRQ_HI             ; HICODE: 1 the IRQ's code, 2 all of it
        .pushseg
        .segment "HICODE"
.endif
; With PORTS_IRQ it is mouse_frame's, from the IRQ, into ir_p1 ...
read_ports:
        lda SID_POTX
        sta in_potx
        lda SID_POTY
        sta in_poty
        lda #$FF
        sta CIA1_PRA
        lda CIA1_PRA
        eor #$FF
        and #$1F
        sta ir_p2
        lda CIA1_PRB
        eor #$FF
        and #$1F
        sta ir_p1
        lda #$7F
        sta CIA1_PRA
        rts

; mouse_frame: once a frame, from the IRQ, first thing (the POT lines a
; frame after the last keyboard scan): the lines, the movement, the pointer
; moved and (once it is on) put where it is (its bit in $D010 too, which
; the main loop may change with its own sprites). About 250 cycles.
mouse_frame:
        jsr read_ports
        lda ir_p1               ; the lines held, kept for mouse_get
        ora m_lat1
        sta m_lat1
        lda ir_p2
        ora m_lat2
        sta m_lat2
.ifdef PORTS_WHEEL
        jsr mf_wheel            ; the wheel's pulses counted
.endif
        lda in_potx
        ldy mx_old
        jsr mdelta
        sty mx_old
        pha                     ; (x)
        ldx #0
        jsr mf_add
        lda in_poty
        ldy my_old
        jsr mdelta
        sty my_old
        eor #$FF                ; (y: up is +)
        clc
        adc #1
        ldx #1
        jsr mf_add
        ldx #2                  ; (moved while hidden too: shown where
        jsr move_axis           ;  the mouse has got to)
        pla
        ldx #0
        jsr move_axis
        lda mouse_on
        beq :+
        jmp pp_set
:       rts

; mf_add: A = the frame's movement on axis X (0 x, 1 y) added to m_ax
; (none when it would overflow: a main loop seconds late); A kept
mf_add: tay
        clc
        adc m_ax,x
        bvs :+
        sta m_ax,x
:       tya
        rts

.ifdef PORTS_IRQ_HI
.if PORTS_IRQ_HI < 2
        .popseg
.endif
.endif

.ifdef PORTS_WHEEL
; mf_wheel: the IRQ's (mouse_frame): m_wh counts the notches, a pulse
; counted when its line goes low, every frame (a busy main loop merged
; pulses: the user, 2026-12-18, "wheel in bench was broken")
.ifdef PORTS_WHEEL_HI2
        .pushseg
        .segment "HICODE2"      ; (Bench: HICODE is full)
.endif
mf_wheel:
        lda ir_p1
        and #$0C
        tay
        eor wh_prev
        sty wh_prev
        and wh_prev
        lsr a
        lsr a
        lsr a                   ; C: up
        bcc :+
        dec m_wh
:       lsr a                   ; C: down
        bcc :+
        inc m_wh
:       rts
.ifdef PORTS_WHEEL_HI2
        .popseg
.endif
.endif

; mouse_get: from the main loop, for read_ports and the movement: in_p1,
; in_p2 the lines held now and those pressed since the last call; mdx,
; mdy the movement since (the pointer moved already). Z set: no movement.
mouse_get:
        php
        sei
        lda m_lat1
        sta in_p1
        lda ir_p1
        sta m_lat1
        lda m_lat2
        sta in_p2
        lda ir_p2
        sta m_lat2
        lda m_ax
        sta mdx
        lda m_ax+1
        sta mdy
        lda #0
        sta m_ax
        sta m_ax+1
        plp
        lda mdx
        ora mdy
        rts

.ifdef PORTS_IRQ_OWN
; mouse_irq_on: for a program with no IRQ of its own: a raster IRQ once a
; frame (MOUSE_LINE), mouse_frame, then the IRQ there was (the KERNAL's:
; CIA 1's timer IRQ off, as the file chooser and raster.inc do). Again
; (after the file chooser, which puts back the CIA's): nothing kept twice.
; sys_back (app.inc) puts all of it back.
mouse_irq_on:
        sei
        lda CINV
        cmp #<mi_irq
        bne :+
        lda CINV+1
        cmp #>mi_irq
        beq :++
:       lda CINV
        sta mi_cinv
        lda CINV+1
        sta mi_cinv+1
        lda #<mi_irq
        sta CINV
        lda #>mi_irq
        sta CINV+1
:       lda #$7F                ; CIA 1's timer IRQ off: the raster drives
        sta PORTS_ICR1          ;  the KERNAL's
        lda PORTS_ICR1
        lda #MOUSE_LINE
        sta PORTS_RASTER
        lda PORTS_CTRL1
        and #$7F
        sta PORTS_CTRL1
        lda #1
        sta PORTS_IMR
        sta PORTS_IRR
        cli
        rts

mi_irq: lda #1
        sta PORTS_IRR
        jsr mouse_frame
        jmp (mi_cinv)
.endif
.ifdef PORTS_IRQ_HI
.if PORTS_IRQ_HI >= 2
        .popseg
.endif
.endif
.else
read_ports:
        lda SID_POTX
        sta in_potx
        lda SID_POTY
        sta in_poty
        php
        sei
        lda #$FF
        sta CIA1_PRA
        lda CIA1_PRA
        eor #$FF
        and #$1F
        sta in_p2
        lda CIA1_PRB
        eor #$FF
        and #$1F
        sta in_p1
        lda #$7F
        sta CIA1_PRA
        plp
        rts
.endif

; mouse_init: start from where the mouse is now; the pointer stays hidden
; until the mouse moves (mouse_poll, from the main loop: never from an
; interrupt, so it does not come on during disk I/O). The SID measures the
; POT lines every 512 cycles: port 1 is chosen and a whole measure waited
; for, so the first value is the mouse's and not a stale one (which would
; count as a movement and show the pointer at the start)
; The wait is 10 raster lines (630 cycles), not a counted loop, so it is
; as long in a U64's turbo mode. mouse_on is cleared here: a program's
; BSS holds what the last program left (stale, it kept the pointer off).
mouse_init:
        lda #0
        sta mouse_on
.ifdef PORTS_WHEEL
        sta m_seen
.endif
        lda #$7F                ; port 1
        sta CIA1_PRA
        ldx #10
:       lda PORTS_RASTER
:       cmp PORTS_RASTER
        beq :-
        dex
        bne :--
.ifdef PORTS_IRQ
        php
        sei
        jsr read_ports
        lda in_potx
        sta mx_old
        lda in_poty
        sta my_old
        lda #0
        sta m_ax
        sta m_ax+1
        sta m_lat1
        sta m_lat2
.else
        jsr read_ports
        lda in_potx
        sta mx_old
        lda in_poty
        sta my_old
.endif
        lda #160
        sta px
        lda #100
        sta py
        lda #0
        sta px+1
        sta py+1
.ifdef PORTS_IRQ
        plp
.endif
        rts

; mdelta: A = POT value, Y = the last one -> A = movement (signed),
; Y = the value to keep (unchanged when there was no movement).
; As in the 1351 manual: bits 1-6 count, bit 0 is noise.
mdelta:
        sty md_old
        sta md_new
        sec
        sbc md_old
        and #$7F
        cmp #$40
        bcs @neg
        lsr a
        beq @zero
.ifdef PORTS_WHEEL
@mv:    ldy #1                  ; a movement: a mouse is there
        sty m_seen
.endif
        ldy md_new
        rts
@neg:   ora #$C0
        cmp #$FF
        beq @zero
        sec
        ror a
.ifdef PORTS_WHEEL
        bne @mv                 ; (always: negative)
.else
        ldy md_new
        rts
.endif
@zero:  lda #0
        rts

.ifdef PORTS_WHEEL
; ---------------------------------------------------------------------------
; The wheel (docs/GUI.md, Mouse: the wheel): a Micromys-style wheel mouse
; (a Micromys adapter, VICE's "1351 with wheel", an Ultimate 64 from
; firmware 3.15 in Mouse+Wheel mode) pulses port 1's left line ($04) once
; a notch up, its right line ($08) once a notch down, about 50 ms low and
; 50 ms high: each pulse is seen in 2 or 3 frames, so it is counted when
; the line goes low. Only once the 1351 has moved (m_seen, by mdelta): a
; joystick in port 1 is never a wheel.

WHEEL_LINES = 3                 ; lines a notch
.ifdef PORTS_WHEEL_HI             ; (its code in HICODE: READ, MIDIPLAY)
        .pushseg
        .segment "HICODE"
.endif

; wheel_poll: once a frame, after read_ports (and mdelta): wheel = the
; lines to scroll this frame, +WHEEL_LINES down (towards the end),
; -WHEEL_LINES up, 0. While a wheel line is low the keyboard buffer is
; emptied: the KERNAL's key scan reads port 1's lines as keys.
wheel_poll:
.ifdef PORTS_IRQ
        php                     ; the notches the IRQ counted (wh_prev is
        sei                     ;  its)
        lda m_wh
        ldx #0
        stx m_wh
        plp
        ldy m_seen
        beq @r
        sta wheel
        asl a                   ; x WHEEL_LINES (3)
        clc
        adc wheel
        tax
        lda in_p1
        and #$0C
        beq @r
        lda #0
        sta NDX
@r:     stx wheel
        rts
        .assert WHEEL_LINES = 3, error, "wheel_poll: x 3"
.else
        ldx #0
        lda in_p1
        and #$0C
        tay
        eor wh_prev
        sty wh_prev
        and wh_prev             ; the lines just pressed
        ldy m_seen
        beq @r
        lsr a
        lsr a
        lsr a                   ; C: up
        bcc :+
        ldx #<-WHEEL_LINES
:       lsr a                   ; C: down
        bcc :+
        ldx #WHEEL_LINES
:       lda wh_prev
        beq @r
        lda #0
        sta NDX
@r:     stx wheel
        rts
.endif

; wheel_top: A = a list's top (its first row shown), X = its highest top
; -> A = the top moved by wheel, kept in 0..X; Z clear when it moved
wheel_top:
        sta wt_top
        stx wt_max
        ldx wheel
        beq @ok
        bmi @up
        clc
        adc wheel
        bcs @max
        cmp wt_max
        bcc @ok
@max:   lda wt_max
        bcs @ok                 ; (always: both ways here with carry set)
@up:    clc
        adc wheel
        bcs @ok
        lda #0
@ok:    cmp wt_top
        rts
.ifdef PORTS_WHEEL_HI
        .popseg
.endif
.endif

; move_axis: A = movement (signed), X = 0 for x, 2 for y. Keeps the
; position (pos, 16 bits each) inside the screen.
move_axis:
        sta ma_d
        ldy #0
        ora #0
        bpl :+
        dey
:       lda pos,x
        clc
        adc ma_d
        sta pos,x
        tya
        adc pos+1,x
        sta pos+1,x
        bmi @zero
        lda pos_maxh,x          ; above the top?
        cmp pos+1,x
        bcc @max
        bne @ok
        lda pos_maxl,x
        cmp pos,x
        bcs @ok
@max:   lda pos_maxl,x
        sta pos,x
        lda pos_maxh,x
        sta pos+1,x
        rts
@zero:  lda #0
        sta pos,x
        sta pos+1,x
@ok:    rts

pos_maxl: .byte <319, 0, 199
pos_maxh: .byte >319, 0, 0

; pointer_on: the arrow in sprite 7, in front of the text
pointer_on:
        lda #$FF                ; the shape: drawn by pointer_shape
        sta ptr_shape
        lda #0                  ; (the arrow)
        jsr pointer_shape
        lda #SPR_DATA/64
        sta SPR_PTRS+PTR_SPR
        jsr pointer_pos
        lda VIC_SPREN
        ora #PTR_BIT
        sta VIC_SPREN
        rts

; pointer_pos: the pointer at px, py (the text area starts at 24, 50)
.ifdef PORTS_IRQ
        .define PP_T pp_t       ; (its own: called from the IRQ too)
        .define PP_W pp_w
pointer_pos:                    ; (with the IRQ's: interrupts off)
        php
        sei
        jsr pp_set
        plp
        rts
pp_set:
.else
        .define PP_T pc_t       ; (the program's)
        .define PP_W pc_w
pointer_pos:
.endif
        lda px                  ; (x + 24 - the hand's 5 to its fingertip)
        clc
        adc #24
        sta PP_T
        lda px+1
        adc #0
        sta PP_W
        lda PP_T
        sec
        sbc ptr_hot
        sta VIC_SPRX
        lda PP_W
        sbc #0
        lsr a                   ; bit 8 of x -> the sprite's bit in $D010
        lda #0
        bcc :+
        lda #PTR_BIT
:       sta PP_T
        lda VIC_SPRXHI
        and #<~PTR_BIT
        ora PP_T
        sta VIC_SPRXHI
        lda py
        clc
        adc #50
        sta VIC_SPRY
        rts

; pointer_shape: A = the shape: 0 the arrow (red), 1 the hand (orange,
; while picking a target)
pointer_shape:
        cmp ptr_shape
        beq @r
        sta ptr_shape
        tax
        lda hot_x,x
        sta ptr_hot
        txa                     ; the shapes 64 bytes apart: its last byte
        asl a
        asl a
        asl a
        asl a
        asl a
        asl a
        ora #62
        tay
        ldx #62
@c:     lda arrow,y
        sta SPR_DATA,x
        dey
        dex
        bpl @c
        ldx ptr_shape
        lda ptr_col,x           ; (theme.inc)
        jsr prefs_ptr           ; (the arrow: the system's colour, if set)
        sta VIC_SPRCOL
        jmp pointer_pos
@r:     rts
        .assert hand = arrow + 64, error, "pointer_shape: shapes 64 bytes apart"
        .include "prefs.inc"    ; (prefs_ptr; once)

.ifdef PORTS_BUSY
        .assert busy = arrow + 128, error, "pointer_shape: shapes 64 bytes apart"
.ifdef PORTS_BUSY_HI            ; its code in 1 HICODE (Sonido64),
        .pushseg                ;  2 CHCODE (txed64: only the chooser's)
.if PORTS_BUSY_HI = 2
        .segment "CHCODE"
.else
        .segment "HICODE"
.endif
.endif
; busy_on: the busy pointer (the cloud) in place of the arrow or the hand,
; around something slow (reading a directory, a disk command, loading).
; Only the sprite's picture changes: with the pointer off nothing shows,
; with it on the cloud shows where the arrow was. Twice is once.
busy_on:
        lda ptr_shape
        cmp #2
        beq @r
        sta busy_prev
        lda #0
        sta busy_t
        lda #2
        jmp pointer_shape
@r:     rts

; busy_off: the shape there was before busy_on (the arrow if none yet)
busy_off:
        lda ptr_shape
        cmp #2
        bne @r
        lda busy_prev
        cmp #2
        bcc :+
        lda #0
:       jmp pointer_shape
@r:     rts

.ifndef PORTS_BUSY_NOTICK       ; (without: the z's always there)
; busy_tick: from the program's frame IRQ (optional): while busy, the z's
; rise: none, z, z Z, z Z (16 frames each). It draws rows 0-9 only.
busy_tick:
        lda ptr_shape
        cmp #2
        bne @r
        inc busy_t
        lda busy_t
        and #$0F
        bne @r
        lda busy_t
        lsr a
        lsr a
        lsr a
        lsr a
        and #3
        tax
        lda bt_first,x          ; the first byte drawn, those before it
        sta busy_f              ;  cleared
        ldy #29                 ; rows 0-9: 30 bytes
@l:     lda #0
        cpy busy_f
        bcc :+
        lda busy,y
:       sta SPR_DATA,y
        dey
        bpl @l
@r:     rts
bt_first: .byte 30, 18, 0, 0    ; none, the small z (rows 6-9), both
.endif
.ifdef PORTS_BUSY_HI
        .popseg
.endif
.endif

; mouse_cell: mc_col, mc_row = the text cell under the pointer
mouse_cell:
.ifdef PORTS_IRQ
        php                     ; (px, py: the IRQ's too)
        sei
.endif
        lda px+1
        lsr a
        lda px
        ror a
        lsr a
        lsr a
        sta mc_col
        lda py
        lsr a
        lsr a
        lsr a
        sta mc_row
.ifdef PORTS_IRQ
        plp
.endif
        rts


.ifdef PORTS_JOY                 ; (a program that uses them sets it)
; ---------------------------------------------------------------------------
; The joystick in port 2, two ways (docs/GUI.md, The joystick). Which is
; better depends on the program: it calls one of them once a frame, after
; read_ports (and may let the user switch).

JOY_DELAY = 16                  ; frames before a held direction repeats
JOY_RATE  = 4                   ;  and then every so many

        .segment "BSS"
jk_dir:   .res 1                ; joy_keys: the direction held
jk_cnt:   .res 1                ;  frames to its next repeat
jk_fire:  .res 1                ;  fire, as last seen
jp_dir:   .res 1                ; joy_pointer: the direction held
jp_held:  .res 1                ;  for how many frames (up to 48)
jp_spd:   .res 1                ;  pixels a frame

        .segment "CODE"

; joy_keys: as keys: the directions as the cursor keys, repeated while
; held; fire as RETURN, once a press. They go into the keyboard buffer, as
; if typed: a program that works with the keys works with the joystick
; with nothing more. (A diagonal gives one of its keys: up or down first.)
joy_keys:
        lda in_p2               ; fire: RETURN when pressed
        and #$10
        tax
        eor jk_fire
        stx jk_fire
        beq @dir
        txa
        beq @dir
        lda #$0D
        jsr joy_put
@dir:   lda in_p2
        and #$0F
        bne :+
        sta jk_dir              ; let go
        rts
:       cmp jk_dir
        beq @held
        sta jk_dir              ; a new direction: its key now
        lda #JOY_DELAY
        sta jk_cnt
        bne @key
@held:  dec jk_cnt
        bne @r
        lda #JOY_RATE
        sta jk_cnt
@key:   lda jk_dir              ; its lowest bit: up, down, left, right
        ldx #0
:       lsr a
        bcs :+
        inx
        bne :-
:       lda joy_ktab,x
        jmp joy_put
@r:     rts

joy_ktab: .byte $91, $11, $9D, $1D ; CRSR up, down, left, right

; joy_put: the key A into the keyboard buffer, if there is room
joy_put:
        php
        sei
        ldx NDX
        cpx XMAX
        bcs :+
        sta KEYD,x
        inc NDX
:       plp
        rts

; joy_pointer: as the mouse: the directions move the pointer, faster the
; longer they are held (1 to 4 pixels a frame), fire is the left button
; (put into in_p1 as the mouse's: call it before looking at the buttons).
; The pointer shows when the joystick first moves it.
joy_pointer:
        lda in_p2               ; fire: the left button (MB_LEFT, the same
        and #MB_LEFT            ;  line)
        ora in_p1
        sta in_p1
        lda in_p2
        and #$0F
        bne :+
        sta jp_held             ; let go: slow again
        rts
:       sta jp_dir
        lda jp_held
        cmp #48
        bcs :+
        inc jp_held
:       lsr a
        lsr a
        lsr a
        lsr a
        clc
        adc #1
        sta jp_spd
        lda mouse_on
        bne :+
        inc mouse_on
        jsr pointer_on
:
.ifdef PORTS_IRQ
        php                     ; (move_axis: the IRQ's too)
        sei
.endif
        lda jp_dir              ; x: left -, right +
        and #$0C
        beq @y
        and #$04
        beq :+
        lda #0
        sec
        sbc jp_spd
        jmp @x
:       lda jp_spd
@x:     ldx #0
        jsr move_axis
@y:     lda jp_dir              ; y: up -, down +
        and #$03
        beq @p
        and #$01
        beq :+
        lda #0
        sec
        sbc jp_spd
        jmp @yy
:       lda jp_spd
@yy:    ldx #2
        jsr move_axis
@p:
.ifdef PORTS_IRQ
        plp
.endif
        jmp pointer_pos
.endif
