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
;
; PORTS_KEYS = 1 (with PORTS_IRQ; docs/CONSOLE.md, Mouse events through the
; keyboard): while mk_start has turned them on, the IRQ puts the mouse's
; events into the keyboard buffer (KEYD), one byte each, in the order they
; came with the keys: MK_LDOWN, MK_LUP, MK_RDOWN, MK_RUP, MK_WUP, MK_WDOWN
; (a wheel notch), MK_DOUBLE (the left button pressed again soon, on the
; same cell: in place of MK_LDOWN). Each event's cell goes into a queue of
; 4 (an event dropped when the queue or KEYD is full); after GETIN gave
; one, mk_pos puts its cell in mc_col, mc_row. While a mouse line is held
; KEYLOG gives no key (the 1351's left button reads as SHIFT + SPACE, the
; wheel's lines as keys too). mk_stop: off, KEYLOG as found (before the
; program ends). The wheel's notches are events then, not wheel_poll's.
; ===========================================================================

        .include "lines.inc"    ; (RS_TOP: MOUSE_LINE)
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
MK_LDOWN  = $E0                 ; the mouse's events (PORTS_KEYS): codes
MK_LUP    = $E1                 ;  the keyboard never gives ($E0-$FE are
MK_RDOWN  = $E2                 ;  not in the KERNAL's tables) and no
MK_RUP    = $E3                 ;  program's key table uses ($FE, $FF are
MK_WUP    = $E4                 ;  the programs' own: a close box, a
MK_WDOWN  = $E5                 ;  right click)
MK_DOUBLE = $E6
MK_LAST   = MK_DOUBLE
.ifndef PORTS_DCLICK
PORTS_DCLICK = 25               ; a double click: frames
.endif
.ifdef PORTS_IRQ_OWN
PORTS_CTRL1 = $D011             ; (mouse_irq_on: the raster IRQ)
PORTS_IRR = $D019
PORTS_IMR = $D01A
PORTS_ICR1 = $DC0D
MOUSE_LINE = RS_TOP             ; the top border (PAL, NTSC): from 251 the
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
busy_f:   .res 1                ; busy_tick: the z's drawn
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
.ifdef PORTS_KEYS
mk_on:    .res 1                ; 1: events into KEYD (mk_start)
mk_btn:   .res 1                ; the buttons, as the IRQ saw them
mk_hold:  .res 1                ; the mouse's lines held (KEYLOG's mk_key)
mk_dt:    .res 1                ; frames since the last left press
mk_col:   .res 1                ; the cell this frame, the last press's
mk_row:   .res 1
mk_lc:    .res 1
mk_lr:    .res 1
mq_col:   .res 4                ; the queue: each event's cell
mq_row:   .res 4
mq_w:     .res 1                ;  the next written, the next read, the
mq_r:     .res 1                ;  events in it
mq_n:     .res 1
mk_kold:  .res 2                ; KEYLOG as mk_start found it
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

; srow: a pointer's row of 16 pixels drawn in the source, '#' a pixel set.
; Every shape is 16 x 16, two bytes a row (32 bytes; pointer_shape puts
; them in the sprite's 24 x 21): the user, 0.79, "if we limit pointer
; sprites ... can we save some space?", then "16x16, keep the hand"
.macro srow s
        .assert .strlen(s) = 16, error, "srow: 16 pixels"
        .local v
        v .set 0
        .repeat 16, i
          .if .strat(s, i) = $23          ; '#'
            v .set v | (1 << (15 - i))
          .endif
        .endrep
        .byte >v, <v
.endmacro

        .segment "RODATA"
arrow:  srow "#..............."   ;  0  (the hot spot: 0, 0)
        srow "##.............."
        srow "###............."
        srow "####............"
        srow "#####..........."
        srow "######.........."   ;  5
        srow "#######........."
        srow "########........"
        srow "#####..........."
        srow "##.##..........."
        srow "#...##.........."   ; 10
        srow "....##.........."
        srow ".....##........."
        srow ".....##........."
        srow "................"
        srow "................"   ; 15
; the pointing hand: while picking a target (a slot to store into or
; recall from, the next effect of a chain); the fingertip points (5, 0).
; 17 rows before 0.79: one of the two widest ones gone
hand:   srow ".....##........."   ;  0
        srow "....####........"
        srow "....####........"
        srow "....####........"
        srow "....########...."
        srow "....####.#####.."   ;  5
        srow "....####.##.###."
        srow ".##.####.##.####"
        srow "################"
        srow ".###############"
        srow "..##############"   ; 10
        srow "..#############."
        srow "...############."
        srow "...###########.."
        srow "....##########.."
        srow "....#########..."   ; 15
.ifdef PORTS_BUSY
; the busy pointer (busy_on): a sleeping cloud, "z Z" rising from it.
; Rows 0-7 are only the z's, the small one in the left byte, the big one
; in the right (busy_tick draws them one by one)
busy:   srow "..........######"   ;  0  the big Z
        srow "..............#."
        srow ".............#.."
        srow "....####....#..."   ;     the small z
        srow "......#....#...."
        srow ".....#....######"   ;  5
        srow "....####........"
        srow "................"
        srow "..####.........."   ;  8  the cloud
        srow ".######.###....."
        srow "########.####..."   ; 10
        srow "###############."
        srow "##.##.###.##.##."   ;     its eyes, closed
        srow "###..#####..###."
        srow "###############."
        srow ".#############.."   ; 15
.endif
.ifdef PORTS_PAN
        .assert .not .defined(PORTS_BUSY), error, "PORTS_PAN: shapes 2, 3"
; UILAB's pan hands (cmds/uidrag.inc; MacPaint's grabber): open over the
; screen below its title bar, closed while dragging it; the hot spot the
; palm (8, 10: DG_HOTY moves the sprite up). 17 rows before 0.79: the
; last, the wrist's second, gone
pan:    srow "......##........"   ;  0
        srow "...##.##.##....."
        srow "...##.##.##....."
        srow "...##.##.##.##.."
        srow "...##.##.##.##.."
        srow "...##.##.##.##.."   ;  5
        srow "...##.##.##.##.."
        srow "##.##.##.##.##.."
        srow "##.###########.."
        srow "##.###########.."
        srow ".#.###########.."   ; 10  (the hot spot)
        srow ".#############.."
        srow "..############.."
        srow "..###########..."
        srow "...##########..."
        srow "....########...."   ; 15
grab:   srow "................"   ;  0
        srow "................"
        srow "................"
        srow "................"
        srow "................"
        srow "...##.##.##.##.."   ;  5
        srow "...##.##.##.##.."
        srow "...###########.."
        srow "..############.."
        srow ".#############.."
        srow ".#############.."   ; 10
        srow "..############.."
        srow "..############.."
        srow "..###########..."
        srow "...##########..."
        srow "....########...."   ; 15
.endif

hot_x:  .byte 0, 5                ; arrow, hand (, busy; pan, grab): x of
.ifdef PORTS_BUSY                 ;  the hot spot
        .byte 0
.endif
.ifdef PORTS_PAN
        .byte 8, 8
.endif
ptr_col: .byte COL_POINTER, COL_HAND
.ifdef PORTS_BUSY
        .byte COL_BUSY
.endif
.ifdef PORTS_PAN
        .byte COL_POINTER, COL_POINTER  ; (uidrag.inc: then KEEP's, as the
.endif                                  ;  arrow's)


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
.ifdef PORTS_KEYS
        jsr mk_frame
.endif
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

.ifdef PORTS_KEYS
; mk_frame: (mouse_frame's) the buttons' and the wheel's events into KEYD,
; while asked for (mk_on) and the mouse seen (mouse_on). After
; PORTS_IRQ_HI's HICODE closes (Bench: HICODE is full; it is in CODE)
mk_frame:
        inc mk_dt               ; (at most 255)
        bne :+
        dec mk_dt
:       lda px+1                ; the cell under the pointer
        lsr a
        lda px
        ror a
        lsr a
        lsr a
        sta mk_col
        lda py
        lsr a
        lsr a
        lsr a
        sta mk_row
        lda mouse_on
        beq :+
        lda ir_p1
        and #$1D                ; (the buttons, the wheel's lines)
:       sta mk_hold
        and #MB_LEFT | MB_RIGHT
        tay                     ; held now
        eor mk_btn              ; changed
        sty mk_btn
        ldx mk_on
        beq @r
        ldx mouse_on
        beq @r
        tax
        lsr a                   ; (MB_RIGHT, bit 0)
        bcc @l
        tya
        lsr a
        lda #MK_RUP
        bcc :+
        lda #MK_RDOWN
:       jsr mk_put
@l:     txa
        and #MB_LEFT
        beq @w
        tya
        and #MB_LEFT
        bne @ld
        lda #MK_LUP
        bne @put                ; (always)
@ld:    lda mk_dt               ; pressed: soon after the last, on its
        cmp #PORTS_DCLICK       ;  cell: a double click
        bcs @one
        lda mk_col
        cmp mk_lc
        bne @one
        lda mk_row
        cmp mk_lr
        bne @one
        lda #$FF                ; (a third press: a first again)
        sta mk_dt
        lda #MK_DOUBLE
        bne @put
@one:   lda #0
        sta mk_dt
        lda mk_col
        sta mk_lc
        lda mk_row
        sta mk_lr
        lda #MK_LDOWN
@put:   jsr mk_put
@w:
.ifdef PORTS_WHEEL
        lda m_wh                ; a notch a frame (mf_wheel counts them)
        beq @r
        bmi :+
        dec m_wh
        lda #MK_WDOWN
        bne mk_put
:       inc m_wh
        lda #MK_WUP
        bne mk_put
.endif
@r:     rts
; mk_put: A = an event: into KEYD, its cell into the queue (none when
; either is full; KEYD empty: no event waits, the queue too)
mk_put: ldx NDX
        bne :+
        stx mq_n
        ldy mq_w
        sty mq_r
:       cpx XMAX
        bcs @r
        ldy mq_n
        cpy #4
        bcs @r
        sta KEYD,x
        inc NDX
        inc mq_n
        ldx mq_w
        lda mk_col
        sta mq_col,x
        lda mk_row
        sta mq_row,x
        inx
        txa
        and #3
        sta mq_w
@r:     rts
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
.ifdef PORTS_KEYS
        sta mk_on               ; (no events until mk_start)
.endif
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
; while picking a target), 2 the busy cloud (PORTS_BUSY) or UILAB's open
; hand, 3 its closed one (PORTS_PAN). The sprite cleared, then the
; shape's 16 rows of 2 bytes into its first 16 rows (0.79; 64 bytes each
; before). PORTS_SHAPE_HI = 1: its code in HICODE (CODE is full)
.ifdef PORTS_SHAPE_HI
        .pushseg
        .segment "HICODE"
.endif
pointer_shape:
        cmp ptr_shape
        beq @r
        sta ptr_shape
        tax
        lda hot_x,x
        sta ptr_hot
        txa                     ; the shapes 32 bytes apart: its last byte
        asl a
        asl a
        asl a
        asl a
        asl a
        ora #31
        tay
        ldx #62
        lda #0
:       sta SPR_DATA,x
        dex
        bpl :-
        ldx #15*3               ; row 15's first byte
@c:     lda arrow,y
        sta SPR_DATA+1,x
        dey
        lda arrow,y
        sta SPR_DATA,x
        dey
        dex
        dex
        dex
        bpl @c
        ldx ptr_shape
        lda ptr_col,x           ; (theme.inc)
        jsr prefs_ptr           ; (the arrow: the system's colour, if set)
        sta VIC_SPRCOL
        jmp pointer_pos
@r:     rts
.ifdef PORTS_SHAPE_HI
        .popseg
.endif
        .assert hand = arrow + 32, error, "pointer_shape: shapes 32 bytes apart"
        .include "prefs.inc"    ; (prefs_ptr; once)

.ifdef PORTS_BUSY
        .assert busy = arrow + 64, error, "pointer_shape: shapes 32 bytes apart"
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
; rise: none, z, z Z, z Z (16 frames each). It draws rows 0-7 only: their
; left bytes from z on, their right ones from z Z on.
busy_tick:
        lda ptr_shape
        cmp #2
        bne @r
        inc busy_t
        lda busy_t
        and #$0F
        bne @r
        lda busy_t              ; its bits 5-4 (0 none, 1 z, 2-3 z Z)
        asl a                   ;  to 7-6: N z Z, V z (or z Z)
        asl a
        sta busy_f
        ldx #7*3                ; row 7's first byte
        ldy #7*2
@l:     lda #0
        sta SPR_DATA,x
        sta SPR_DATA+1,x
        bit busy_f
        bmi @b                  ; z Z
        bvc @n                  ; none
        bvs @z                  ; z
@b:     lda busy+1,y
        sta SPR_DATA+1,x
@z:     lda busy,y
        sta SPR_DATA,x
@n:     dey
        dey
        dex
        dex
        dex
        bpl @l
@r:     rts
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

.ifdef PORTS_KEYS
; mk_start: the mouse's events into KEYD from now on (twice is once): the
; queue empty, a button held now not seen as pressed, KEYLOG mk_key's
mk_start:
        php
        sei
        lda KEYLOG+1            ; (KEYLOG ours already: kept as it is)
        cmp #>mk_key
        bne :+
        lda KEYLOG
        cmp #<mk_key
        beq :++
:       lda KEYLOG
        sta mk_kold
        lda KEYLOG+1
        sta mk_kold+1
        lda #<mk_key
        sta KEYLOG
        lda #>mk_key
        sta KEYLOG+1
:       lda ir_p1
        and #MB_LEFT | MB_RIGHT
        sta mk_btn
        lda #0
        sta mq_n
        sta mq_w
        sta mq_r
.ifdef PORTS_WHEEL
        sta m_wh
.endif
        lda #$FF
        sta mk_dt
        lda #1
        sta mk_on
        plp
        rts

; mk_stop: no more events, those still in KEYD taken out (not typed into
; the program run next: a double click's let-go while it loads); KEYLOG
; as mk_start found it (before the program ends: KEYLOG is not sys_back's)
mk_stop:
        php
        sei
        lda #0
        sta mk_on
        tax                     ; the keys kept, in order
        tay
@k:     cpy NDX
        bcs @kd
        lda KEYD,y
        iny
        cmp #MK_LDOWN
        bcc :+
        cmp #MK_LAST+1
        bcc @k
:       sta KEYD,x
        inx
        bne @k
@kd:    stx NDX
        lda KEYLOG+1
        cmp #>mk_key
        bne :+
        lda KEYLOG
        cmp #<mk_key
        bne :+
        lda mk_kold
        sta KEYLOG
        lda mk_kold+1
        sta KEYLOG+1
:       plp
        rts

; mk_pos: after GETIN gave an event (MK_LDOWN ... MK_DOUBLE): the cell it
; happened on in mc_col, mc_row (none queued: the pointer's now)
mk_pos: php
        sei
        lda mq_n
        beq @now
        dec mq_n
        ldx mq_r
        lda mq_col,x
        sta mc_col
        lda mq_row,x
        sta mc_row
        inx
        txa
        and #3
        sta mq_r
        plp
        rts
@now:   plp
        jmp mouse_cell

; mk_key: KEYLOG's, while a mouse line is held: no key (SFDX $40), no SHIFT
mk_key: lda mk_hold
        beq :+
        lda #$40
        sta SFDX
        lda #0
        sta SHFLAG
:       jmp (mk_kold)
.endif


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
