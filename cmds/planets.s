; ===========================================================================
; planets.s - PLANETS, the planets, the moon and the earth today: a demo
;
;   PLANETS [/F]      (/F: full screen) three tabs (the tab bar, docs/GUI.md):
;     PLANETS (P)     the solar system seen from the north: the sun in the
;                     middle, the eight planets as sprites on their orbits
;                     (dotted; evenly spaced, not to scale), the vernal
;                     equinox to the right, going round anticlockwise
;     MOON (M)        the moon as a big sphere in PETSCII, lit as it is:
;                     its phase, how much of it is lit, its age
;     EARTH (E)       the earth as a big sphere in PETSCII, seen from 20
;                     degrees north: day and night on it, where the sun is
;                     overhead
;
; The date and time from the Ultimate's clock (GET_TIME; less UTC_OFFSET
; hours, a build option, for a clock on local time), else the time
; PLANETS was built. The spheres are the ROM's quarter blocks: 2 x 2
; pixels a cell, a colour a cell (the screen's black for the rest).
;
; Where things are: the planets' mean longitudes (J2000 elements: the
; longitude then and its motion), corrected for the orbit's eccentricity
; (the equation of centre, first term), within about 2 degrees; the moon's
; elongation from the sun with its four largest terms, about a degree;
; the sun's longitude, declination and the equation of time, a degree or
; so. Angles are fractions of a turn, 24 bits (the screen needs 8).
;
; F or C= + F: full screen, the picture alone, the border black (again,
; or RUN/STOP: back).
; The mouse (1351, port 1): the pointer when it moves (sprite 7: on
; PLANETS, Neptune is then a ball in the text); a click on the close box
; quits, on a tab shows it, on EARTH's globe turns it (left or right
; half); in full screen any click leaves it.
; Keys: CRSR right / left a day later / earlier, CRSR down / up 30 days,
; + / - an hour; the wheel a day (on EARTH an hour); SPACE runs (a day a frame, an hour on EARTH) or stops;
; T now again; , and . turn the earth; P M E the tabs; Q, C= + Q or
; RUN/STOP quit.
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
        .include "theme.inc"            ; light only: space is $D021's black
GLYPHS_FONT = 1
        .include "glyphs.inc"

.define PLANETS_VERSION "0.14"

.ifndef UTC_OFFSET
UTC_OFFSET = 0                  ; the Ultimate's clock less this: UT
.endif

SCREEN  = $0400
COLRAM  = $D800
SPRPTR  = SCREEN + $3F8
VIC_SP0X   = $D000
VIC_SPXMSB = $D010
VIC_SPYEXP = $D017
VIC_SPPRI  = $D01B
VIC_SPMC   = $D01C
VIC_SPXEXP = $D01D
VIC_SP0COL = $D027
VIC_MEMSETUP = $D018           ; the screen and character set's places
VIC_BORDER = $D020
VIC_BG0    = $D021
PL_SPR   = $3E00                ; the planets' shapes, 8 x 64 (planets.cfg)
SPR_DATA = $3DC0                ; the mouse pointer's (ports.inc)
CIA1_PRA = $DC00                ; (ports.inc)
CH_BALL  = $51                  ; a ball: Neptune, when sprite 7 is the pointer
CH_BLOCK = $A0                  ; a reversed space: all colour
CH_DOT   = $2E                  ; '.': an orbit's dot

KEY_STOP  = $03
KEY_DOWN  = $11
KEY_RIGHT = $1D
KEY_UP    = $91
KEY_LEFT  = $9D
KEY_CBM_Q = $AB
KEY_CBM_F = $BB

TAB_ROW = 23
STA_ROW = 24
HELP_ROW = 22
PIC_ROW = 1                     ; the spheres: 21 x 21 cells
PIC_COL = 1
NCELL = 21
TXT_COL = 24                    ; the text beside them

CX = 164                        ; the sun: the middle of cell 20, 11
CY = 92
SPR_C = 5                       ; a shape's middle in its sprite
COL_SUN = 7                     ; yellow
COL_ORBIT = 11                  ; dark grey
COL_TEXT = 15                   ; light grey: text in space
COL_HEAD = 1                    ; white
NPL = 8
EL_SUNL = 8                     ; the elements (planets_tab.inc)
EL_SUNM = 9
EL_MOOND = 10
EL_MOONM = 11
COS20 = 119                     ; the earth's view, from 20 N (x 127)
SIN20 = 43

; the build time: days since 2000-01-01, the hour, the minute (UT)
BUILD_DAYS = (.time - 946684800) / 86400
BUILD_HOUR = (.time .mod 86400) / 3600
BUILD_MIN  = (.time .mod 3600) / 60

        .segment "ZEROPAGE"
ptr:    .res 2                  ; (uci.inc)
sp:     .res 2                  ; screen and colour pointers
cp:     .res 2
mp:     .res 2                  ; a map row
gz = ptr                        ; the globe: gnz (ptr: put_txt, uci.inc)

        .segment "ZPFREE": zeropage
gp:     .res 2                  ; the globe: glat, glon
gq:     .res 2

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"
        prog_info "+PNCEIDGKH #T"

        .segment "CODE"

start:  jsr sys_init            ; what quit gives back (app.inc)
        lda VIC_MEMSETUP        ; the ROM's upper case and graphics set:
                                ;  the glyphs are drawn in it (in the
        and #$F1                ;  lower case set the close box's cross
        ora #$04                ;  is a V)
        sta VIC_MEMSETUP
        lda #COL_FRAME
        sta VIC_BORDER
        lda #COL_INK
        sta VIC_BG0
        lda #0
        sta run
        sta full
        sta tab
        sta NDX
        lda #11                 ; the earth: 15 E in the middle
        sta view
        lda #<BUILD_DAYS        ; the time: the build's, or the Ultimate's
        sta days
        lda #>BUILD_DAYS
        sta days+1
        lda #BUILD_HOUR
        sta hour
        lda #BUILD_MIN
        sta minute
        jsr ult_date
        jsr opts                ; /F: full screen
        ldx #3
:       lda days,x
        sta now,x
        dex
        bpl :-
        jsr spr_init
        lda #0                  ; the mouse: the pointer when it moves
        sta mouse_on
        sta mb_prev
        jsr mouse_init
        jsr mouse_irq_on        ; its IRQ: the pointer once a frame
redraw: jsr draw_all
new:    jsr show

loop:   lda TIME+2              ; a frame
:       cmp TIME+2
        beq :-
        lda run
        beq @key
        jsr step
        jsr show
@key:   jsr mouse               ; a click: as its key
        bcs @k
        jsr GETIN
        beq loop
@k:     ldx #NKEY-1             ; the keys' table
:       cmp key_t,x
        beq @do
        dex
        bpl :-
        bmi loop
@do:    lda key_hi,x
        pha
        lda key_lo,x
        pha
        rts

k_stop: lda full                ; RUN/STOP: out of full screen, else quit
        beq k_quit
k_full: lda full                ; full screen: the picture alone, the
        eor #1                  ;  border black
        sta full
        jmp redraw
k_quit: jmp sys_quit            ; the machine as it was (app.inc)

; ---------------------------------------------------------------------------
; Quitting: the machine as it was (common/app.inc)

APP_QUITFX = $4000              ; the TV off on quitting: 6 pages lent (past the sprites)
        .include "app.inc"
k_run:  lda run
        eor #1
        sta run
        jmp loop
k_now:  ldx #3
:       lda now,x
        sta days,x
        dex
        bpl :-
        jmp new
k_day:  jsr day_next
        jmp new
k_back: jsr day_prev
        jmp new
k_month:
        ldx #30
:       jsr day_next
        dex
        bne :-
        jmp new
k_mback:
        ldx #30
:       jsr day_prev
        dex
        bne :-
        jmp new
k_hour: jsr hour_next
        jmp new
k_hback:
        jsr hour_prev
        jmp new
k_east: lda view                ; turn: the middle further east
        clc
        adc #8
        sta view
        jmp new
k_west: lda view
        sec
        sbc #8
        sta view
        jmp new
k_tab0: lda #0
        beq k_tab
k_tab1: lda #1
        bne k_tab
k_tab2: lda #2
k_tab:  sta tab
        jmp redraw

; opts: the arguments (docs/SHELL.md, Arguments): /F full screen
opts:   lda BUF                 ; (RUN from BASIC: none)
        bmi @r
        ldx COUNT
@n:     lda BUF,x
        beq @r
        inx
        cmp #'/'
        bne @n
        lda BUF,x
        and #$7F                ; (either case)
        cmp #'F'
        bne @n
        lda #1
        sta full
@r:     rts

; step: SPACE's step: an hour on EARTH, else a day
step:   lda tab
        cmp #2
        beq hour_next
        ; (to day_next)
; day_next, day_prev: a day later or earlier (from 2000-01-01; keep X)
day_next:
        inc days
        bne :+
        inc days+1
:       rts
day_prev:
        lda days
        ora days+1
        beq :++
        lda days
        bne :+
        dec days+1
:       dec days
:       rts
hour_next:
        inc hour
        lda hour
        cmp #24
        bcc :+
        lda #0
        sta hour
        jmp day_next
:       rts
hour_prev:
        dec hour
        bpl :+
        lda #23
        sta hour
        jmp day_prev
:       rts

; show: the time, and the tab's picture of it
show:   jsr show_date
        lda tab
        beq place
        cmp #1
        bne :+
        jmp moon
:       jmp earth

; ---------------------------------------------------------------------------
; PLANETS: place the sprites

place:  ldx #NPL-1
@p:     stx pl
        jsr longitude           ; ang: where it is (0-255 a turn)
        ldx pl
        lda radius,x
        sta rad
        lda ang                 ; x: CX + r cos
        clc
        adc #64
        jsr r_sin
        clc
        adc #<(CX + 24 - SPR_C)
        sta tx
        txa
        adc #>(CX + 24 - SPR_C)
        sta tx+1
        lda ang                 ; y: CY - r sin
        jsr r_sin
        sta ty
        lda #<(CY + 50 - SPR_C)
        sec
        sbc ty
        sta ty
        ldx pl
        cpx #7                  ; Neptune, while sprite 7 is the pointer:
        bne :+                  ;  a ball on the screen
        lda mouse_on
        beq :+
        jsr nep_ball
        jmp @nx
:       txa
        asl a
        tay
        lda tx
        sta VIC_SP0X,y
        lda ty
        sta VIC_SP0X+1,y
        lda VIC_SPXMSB
        and spr_nbit,x
        ldy tx+1
        beq :+
        ora spr_bit,x
:       sta VIC_SPXMSB
@nx:    ldx pl
        dex
        bpl @p
        rts

; nep_ball: Neptune as a ball at the cell of tx, ty (its sprite's place):
; the cell there before put back first
nep_ball:
        jsr nep_off
        lda tx                  ; the cell: (x - 24 + SPR_C) / 8
        clc
        adc #<(SPR_C - 24)
        sta tmp
        lda tx+1
        adc #>(SPR_C - 24)
        lsr a
        lda tmp
        ror a
        lsr a
        lsr a
        sta nep_col
        lda ty
        clc
        adc #<(SPR_C - 50)
        lsr a
        lsr a
        lsr a
        sta nep_row
        tax
        jsr row_at
        ldy nep_col
        lda (sp),y
        sta nep_ch
        lda (cp),y
        sta nep_cl
        lda #CH_BALL
        sta (sp),y
        lda spr_col+7
        sta (cp),y
        lda #1
        sta nep_on
        rts
; nep_off: the ball's cell as it was
nep_off:
        lda nep_on
        beq @r
        ldx nep_row
        jsr row_at
        ldy nep_col
        lda nep_ch
        sta (sp),y
        lda nep_cl
        sta (cp),y
        lda #0
        sta nep_on
@r:     rts

; longitude: planet pl: its mean longitude, + the equation of centre:
; amp * sin(L - perihelion) / 128 (256 a turn) -> ang
longitude:
        ldy pl
        jsr mean
        ldx pl
        lda acc+2
        sec
        sbc peri,x              ; M, the mean anomaly
        tay
        lda amp,x
        sta rad
        tya
        jsr r_sin
        clc
        adc acc+2
        sta ang
        rts

; mean: element Y at the time: acc = l0 + rate * days + rateh * hour
; (24 bits, a turn)
mean:   tya                     ; Y = Y * 3
        sta tmp
        asl a
        adc tmp
        tay
        lda el_l0,y
        sta acc
        lda el_l0+1,y
        sta acc+1
        lda el_l0+2,y
        sta acc+2
        lda el_rate,y
        sta m
        lda el_rate+1,y
        sta m+1
        lda el_rate+2,y
        sta m+2
        lda days
        sta dd
        lda days+1
        sta dd+1
        sty tmp
        jsr mul_add
        ldy tmp
        lda el_rateh,y
        sta m
        lda el_rateh+1,y
        sta m+1
        lda el_rateh+2,y
        sta m+2
        lda hour
        sta dd
        lda #0
        sta dd+1
        ; (to mul_add)
; mul_add: acc += m * dd (24 bits; m and dd are used up)
mul_add:
        ldx #16
@b:     lsr dd+1
        ror dd
        bcc :+
        lda acc
        clc
        adc m
        sta acc
        lda acc+1
        adc m+1
        sta acc+1
        lda acc+2
        adc m+2
        sta acc+2
:       asl m
        rol m+1
        rol m+2
        dex
        bne @b
        rts

; corr: acc += rad * sin(A) / 128 in 4096ths of a turn
corr:   jsr r_sin               ; A/X
        sta tx
        stx tx+1
        ldx #4
:       asl tx
        rol tx+1
        dex
        bne :-
        lda acc+1
        clc
        adc tx
        sta acc+1
        lda acc+2
        adc tx+1
        sta acc+2
        rts

; r_sin: A, an angle (256 a turn) -> A/X = rad * sin(A) / 128, signed
; 16 bits (X the high byte); smul: the same for A, a signed value
r_sin:  tay
        lda sin_t,y
smul:   ora #0
        php                     ; (its sign)
        bpl :+
        eor #$FF
        clc
        adc #1
:       jsr umul                ; rad * |A|: A high, mul_h low
        asl mul_h               ; / 128
        rol a
        ldx #0
        plp
        bpl :+
        eor #$FF                ; negative
        clc
        adc #1
        beq :+                  ; (-0 is 0)
        ldx #$FF
:       rts

; ssmul: A * X / 128, both signed (-127..127) -> A
ssmul:  cpx #$80
        bcc :+
        pha
        txa
        eor #$FF
        clc
        adc #1
        sta rad
        pla
        jsr smul
        eor #$FF
        clc
        adc #1
        rts
:       stx rad
        jmp smul

; umul: A * rad, unsigned -> A the high byte, mul_h the low
umul:   sta mul_a
        lda #0
        sta mul_h
        ldx #8
@m:     lsr mul_a
        bcc :+
        clc
        adc rad
:       ror a
        ror mul_h
        dex
        bne @m
        rts

; ---------------------------------------------------------------------------
; MOON: the sphere, lit from the side the sun is on (from the north:
; waxing, the right side), and its numbers

moon:   ldy #EL_MOONM           ; its elongation: the mean, + 6.29 sin M'
        jsr mean                ;  + 1.27 sin (2D - M') + 0.66 sin 2D
        lda acc+2               ;  - 2.1 sin M (degrees)
        sta mm_a
        ldy #EL_SUNM
        jsr mean
        lda acc+2
        sta sm_a
        ldy #EL_MOOND
        jsr mean
        lda acc+2
        sta tmp+1               ; (D)
        lda #72
        sta rad
        lda mm_a
        jsr corr
        lda #15
        sta rad
        lda tmp+1
        asl a
        sec
        sbc mm_a
        jsr corr
        lda #8
        sta rad
        lda tmp+1
        asl a
        jsr corr
        lda #24
        sta rad
        lda sm_a
        eor #$80
        jsr corr
        lda acc+2
        sta elong
        clc                     ; the terminator: on each pixel row at
        adc #64                 ;  half-width w, x = w cos(elong)
        tay
        lda sin_t,y
        sta tmp
        ldx #2*NCELL-1
:       lda maw,x
        sta rad
        lda tmp
        stx tmp+1
        jsr smul
        ldx tmp+1
        eor #$80                ; (signed -> unsigned order)
        sta mtt,x
        dex
        bpl :-
        ldx #2*NCELL-1          ; x: lit right of it waxing, left waning
:       lda mx,x
        ldy elong
        bpl :+
        eor #$FF
        clc
        adc #1
:       eor #$80
        sta mxs,x
        dex
        bpl :--
        lda #0
        sta er
        sta mi
@row:   lda er
        clc
        adc #PIC_ROW
        tax
        jsr row_at
        lda er                  ; the pixel rows j, j + 1
        asl a
        sta pj
        lda #0
        sta ec
@cell:  lda #0
        sta bd
        sta bl
        lda ec
        asl a
        sta pi
        ldx pj                  ; four pixels: UL UR LL LR
        ldy pi
        jsr @px
        iny
        jsr @px
        inx
        dey
        jsr @px
        iny
        jsr @px
        ldx bl
        beq @dark
        lda qchar,x             ; lit: white, a sea light grey
        pha
        ldx mi
        lda #1
        ldy mmare,x
        beq @col
        lda #COL_TEXT
        bne @col
@dark:  ldx bd                  ; dark: black, its rim dark grey
        cpx #15
        bne :+
        ldx #0
:       lda qchar,x
        pha
        lda #11
@col:   pha
        lda ec
        clc
        adc #PIC_COL
        tay
        pla
        sta (cp),y
        pla
        sta (sp),y
        inc mi
        inc ec
        lda ec
        cmp #NCELL
        bcc @cell
        inc er
        lda er
        cmp #NCELL
        bcs :+
        jmp @row
:       jmp moon_txt
; @px: the pixel at row X, column Y into bd (on the moon) and bl (lit)
@px:    asl bd
        asl bl
        lda mabs,y
        cmp maw,x
        bcs :+
        inc bd
        lda mxs,y
        cmp mtt,x
        bcc :+
        beq :+
        inc bl
:       rts

; moon_txt: its phase, how much is lit, its age
moon_txt:
        jsr txt_clear
        ldx #3
        jsr row_at
        lda elong               ; the phase: eighths, from new
        clc
        adc #16
        lsr a
        lsr a
        lsr a
        lsr a
        lsr a
        tax
        lda #COL_HEAD
        sta pcol
        lda ph1_lo,x
        pha
        lda ph1_hi,x
        stx tmp
        tax
        pla
        ldy #TXT_COL
        jsr put_txt
        ldx #4
        jsr row_at
        ldx tmp
        lda ph2_lo,x
        pha
        lda ph2_hi,x
        tax
        pla
        ldy #TXT_COL
        jsr put_txt
        lda #101                ; lit: (1 - cos elong) / 2
        sta rad
        lda elong
        clc
        adc #64
        jsr r_sin
        sta tmp
        lda #COL_TEXT
        sta pcol
        ldx #7
        jsr row_at
        lda #<txt_lit
        ldx #>txt_lit
        ldy #TXT_COL
        jsr put_txt
        lda #100
        sec
        sbc tmp
        lsr a
        jsr put_dec
        lda #'%'
        jsr put_ch
        ldx #9                  ; its age: elong * 29.53 days a turn
        jsr row_at
        lda #<txt_age
        ldx #>txt_age
        ldy #TXT_COL
        jsr put_txt
        lda #236                ; (29.53 * 8)
        sta rad
        lda elong
        jsr umul
        lsr a
        lsr a
        lsr a
        jsr put_dec
        lda #<txt_days
        ldx #>txt_days
        jmp put_txt

; ---------------------------------------------------------------------------
; EARTH: the sphere, the map on it, day and night

earth:  jsr sun_pos
        lda slon                ; the sun in the view: x right, y up, z out
        sec
        sbc view
        sta tmp                 ; its longitude from the middle
        lda sdec
        clc
        adc #64
        tay
        lda sin_t,y
        sta rad                 ; cos dec
        ldy tmp
        lda sin_t,y
        jsr smul
        sta sx                  ; cos dec sin dlon
        lda tmp
        clc
        adc #64
        tay
        lda sin_t,y
        jsr smul
        sta tmp+1               ; cos dec cos dlon
        ldy sdec
        lda sin_t,y
        sta tmp                 ; sin dec
        ldx #COS20              ; y = cos 20 sin dec - sin 20 cos dec cos dlon
        jsr ssmul
        sta sy
        lda tmp+1
        ldx #SIN20
        jsr ssmul
        eor #$FF
        sec
        adc sy
        sta sy
        lda tmp                 ; z = sin 20 sin dec + cos 20 cos dec cos dlon
        ldx #SIN20
        jsr ssmul
        sta sz
        lda tmp+1
        ldx #COS20
        jsr ssmul
        clc
        adc sz
        sta sz
        ldx #NCELL-1            ; the columns' and rows' part of n . s
:       stx ec
        lda gnx,x
        tax
        lda sx
        jsr ssmul
        ldx ec
        sta enx,x
        lda gny,x
        tax
        lda sy
        jsr ssmul
        ldx ec
        sta eny,x
        dex
        bpl :-
        lda #<glat
        sta gp
        lda #>glat
        sta gp+1
        lda #<glon
        sta gq
        lda #>glon
        sta gq+1
        lda #<gnz
        sta gz
        lda #>gnz
        sta gz+1
        lda #0
        sta er
@row:   lda er
        clc
        adc #PIC_ROW
        tax
        jsr row_at
        lda #0
        sta ec
@cell:  lda #0
        sta bd
        sta bl
        sta bice
        ldy #0
@q:     asl bd                  ; each pixel: on the earth? land? ice?
        asl bl
        lda (gp),y
        cmp #$FF
        beq @nq
        inc bd
        tax
        lda mrow_lo,x
        sta mp
        lda mrow_hi,x
        sta mp+1
        lda (gq),y              ; its map column: from the longitude
        clc
        adc view
        tax
        lda ucol,x
        pha
        and #7
        tax
        pla
        lsr a
        lsr a
        lsr a
        sty qy
        tay
        lda (mp),y
        and bitm,x
        ldy qy
        cmp #0
        beq @nq
        inc bl
        lda (gp),y
        cmp #4                  ; (north of 72 N, south of 63 S: ice)
        bcc :+
        cmp #34
        bcc @nq
:       inc bice
@nq:    iny
        cpy #4
        bne @q
        lda bd
        bne :+
        lda #' '                ; space
        ldy #0
        jmp @put
:       lda #0                  ; lit: n . s > 0 (the cell's middle)
        sta tx
        sta tx+1
        ldx ec
        lda enx,x
        jsr add_s
        ldx er
        lda eny,x
        jsr add_s
        ldy #0
        lda (gz),y
        sta rad
        lda sz
        jsr smul
        jsr add_s
        lda tx+1                ; tx+1 bit 7: night
        sta lit
        ldx bl                  ; mostly land: the land, else the sea
        lda pc16,x
        asl a
        ldx bd
        cmp pc16,x
        bcc @sea
        lda bl
        beq @sea
        ldx bl
        lda qchar,x
        pha
        ldx #0
        lda bice
        beq :+
        ldx #2
:       lda lit
        bpl :+
        inx
:       lda col_land,x
        tay
        pla
        jmp @put
@sea:   lda bd
        eor bl
        tax
        lda qchar,x
        pha
        ldy #14                 ; light blue by day, blue by night
        lda lit
        bpl :+
        ldy #6
:       pla
@put:   pha                     ; A the character, Y the colour
        tya
        pha
        lda ec
        clc
        adc #PIC_COL
        tay
        pla
        sta (cp),y
        pla
        sta (sp),y
        lda gp                  ; the next cell
        clc
        adc #4
        sta gp
        bcc :+
        inc gp+1
:       lda gq
        clc
        adc #4
        sta gq
        bcc :+
        inc gq+1
:       inc gz
        bne :+
        inc gz+1
:       inc ec
        lda ec
        cmp #NCELL
        bcs :+
        jmp @cell
:       inc er
        lda er
        cmp #NCELL
        bcs earth_txt
        jmp @row

; add_s: tx (16 bits) += A, signed (tx's low byte, tx+1 the high: set
; tx+1 to 0 and tx to 0 before the first) - here only the sign matters,
; so tx is A's sum in 16 bits
add_s:  ldx #0
        cmp #$80
        bcc :+
        dex
:       clc
        adc tx
        sta tx
        txa
        adc tx+1
        sta tx+1
        rts

; earth_txt: where the sun is overhead, the view's middle
earth_txt:
        jsr txt_clear
        lda #COL_HEAD
        sta pcol
        ldx #3
        jsr row_at
        lda #<txt_sun
        ldx #>txt_sun
        ldy #TXT_COL
        jsr put_txt
        lda #COL_TEXT
        sta pcol
        ldx #4
        jsr row_at
        ldy #TXT_COL
        lda sdec
        ldx #'N'
        jsr put_deg
        iny
        lda slon
        ldx #'E'
        jsr put_deg
        ldx #7
        jsr row_at
        lda #<txt_mid
        ldx #>txt_mid
        ldy #TXT_COL
        jsr put_txt
        lda view
        ldx #'E'
        jmp put_deg

; put_deg: A, an angle (256 a turn, signed) as degrees and X (N or E),
; else S or W
put_deg:
        stx tmp
        cmp #$80
        bcc @pos
        eor #$FF                ; negative: its size, S or W
        clc
        adc #1
        pha
        lda #'S'
        cpx #'N'
        beq :+
        lda #'W'
:       sta tmp
        pla
@pos:   sty qy
        ldx #45                 ; * 360 / 256: * 45 / 32
        stx rad
        jsr umul
        sta tx+1
        lda mul_h
        ldx #5
:       lsr tx+1
        ror a
        dex
        bne :-
        ldy qy
        jsr put_dec
        lda tmp
        jmp put_ch

; sun_pos: the sun: its longitude (slam), declination (sdec, 256 a
; turn) and where it is overhead (slon, east of Greenwich)
sun_pos:
        ldy #EL_SUNM
        jsr mean
        lda acc+2
        sta sm_a
        ldy #EL_SUNL            ; the longitude: L + 1.915 sin M
        jsr mean
        lda #22
        sta rad
        lda sm_a
        jsr corr
        lda acc+2
        sta slam
        lda #17                 ; dec = 23.44 sin(longitude), about
        sta rad
        lda slam
        jsr r_sin
        sta sdec
        lda #0                  ; overhead: noon at Greenwich at 12 UT,
        sta acc                 ;  15 degrees west an hour, less the
        sta acc+1               ;  equation of time
        sta acc+2
        lda #<11651             ; (a turn / 1440: a minute)
        sta m
        lda #>11651
        sta m+1
        lda #0
        sta m+2
        lda hour                ; dd = hour * 60 + minute
        sta mul_a
        lda #60
        sta rad
        lda hour
        jsr umul
        sta dd+1
        lda mul_h
        clc
        adc minute
        sta dd
        bcc :+
        inc dd+1
:       jsr mul_add
        lda #0                  ; acc = 1/2 turn - acc
        sec
        sbc acc
        sta acc
        lda #0
        sbc acc+1
        sta acc+1
        lda #$80
        sbc acc+2
        sta acc+2
        lda #22                 ; - E: + 1.915 sin M - 2.466 sin 2L
        sta rad
        lda sm_a
        jsr corr
        lda #28
        sta rad
        lda slam
        asl a
        eor #$80
        jsr corr
        lda acc+2
        sta slon
        rts

; ---------------------------------------------------------------------------
; mouse: the pointer follows the mouse (shown once it moves); a click:
; carry set, A the key it stands for: the close box Q, a tab its letter,
; on EARTH the globe's left or right half , or . (turn it); in full
; screen any click leaves it (F)
mouse:  jsr mouse_get
        lda mdx                 ; (mouse_get: the IRQ moved the pointer)
        ora mdy
        beq @still
        lda mouse_on
        bne @move
        inc mouse_on
        jsr pointer_on
        lda tab                 ; (Neptune a ball now)
        bne @move
        jsr place
@move:
@still: jsr wheel_poll          ; the wheel: a day, on EARTH an hour: up on
        lda wheel
        beq @nw
        asl a                   ; (C: up)
        lda #0
        rol a
        ldx tab
        cpx #2
        bne :+
        ora #2
:       tax
        lda wh_key,x
        sec
        rts
@nw:    lda in_p1
        and #MB_LEFT
        tax
        eor mb_prev
        stx mb_prev
        beq @no
        txa
        beq @no                 ; (let go)
        lda mouse_on
        beq @no
        jsr mouse_cell
        lda #'F'                ; full screen: back
        ldx full
        bne @yes
        lda mc_row
        bne @tabs
        lda mc_col              ; the close box
        bne @no
        lda #'Q'
@yes:   sec
        rts
@tabs:  cmp #TAB_ROW
        bne @pic
        ldx #2
        lda mc_col
:       cmp tab_seg,x
        bcs :+
        dex
        bpl :-
        bmi @no
:       lda tab_keys,x
        sec
        rts
@pic:   lda tab                 ; EARTH: turn it
        cmp #2
        bne @no
        lda mc_row
        cmp #PIC_ROW + NCELL
        bcs @no
        lda mc_col
        cmp #PIC_COL + NCELL
        bcs @no
        cmp #PIC_COL + NCELL/2
        lda #','
        bcc @yes
        lda #'.'
        bcs @yes
@no:    clc
        rts

wh_key: .byte $9D, $1D, "-+"      ; (down: back, up: on; EARTH's)

; ---------------------------------------------------------------------------
; the screen

; row_at: X a row -> sp, cp
row_at: lda row_lo,x
        sta sp
        sta cp
        lda row_hi,x
        sta sp+1
        clc
        adc #>(COLRAM-SCREEN)
        sta cp+1
        rts

; put_txt: A/X an ASCII text (0 at its end) at column Y of the row at sp
; (rvs: reversed; colour pcol); Y after it
put_txt:
        sta ptr
        stx ptr+1
        sty tcol
        ldy #0
@n:     lda (ptr),y
        beq @r
        iny
        sty ti
        ldy tcol
        jsr put_ch
        sty tcol
        ldy ti
        bne @n
@r:     ldy tcol
        rts

; txt_bar: reversed text on white (the bars); txt_space: plain text in
; space, light grey
txt_bar:
        lda #$80
        sta rvs
        lda #COL_PAPER
        sta pcol
        rts
txt_space:
        lda #0
        sta rvs
        lda #COL_TEXT
        sta pcol
        rts

; txt_clear: the text beside the sphere, rows 2-12, empty
txt_clear:
        jsr txt_space
        ldx #12
@r:     jsr row_at
        lda #' '
        ldy #39
:       sta (sp),y
        dey
        cpy #TXT_COL-1
        bne :-
        dex
        cpx #2
        bcs @r
        rts

draw_all:
        lda #0                  ; the planets' sprites on PLANETS alone;
        sta nep_on              ;  the pointer, once the mouse has moved
        ldx mouse_on
        beq :+
        lda #PTR_BIT
:       ldx tab
        bne :+
        lda #$FF
:       sta VIC_SPREN
        ldx #0                  ; space everywhere
:       lda #' '
        sta SCREEN,x
        sta SCREEN+$100,x
        sta SCREEN+$200,x
        sta SCREEN+$2E8,x
        lda #COL_TEXT
        sta COLRAM,x
        sta COLRAM+$100,x
        sta COLRAM+$200,x
        sta COLRAM+$2E8,x
        inx
        bne :-
        lda #COL_FRAME          ; the border: black in full screen
        ldx full
        beq :+
        lda #0
:       sta VIC_BORDER
        txa
        beq :+
        jmp @pic
:       ldx #0                  ; the title bar
        jsr row_at
        ldy #39
:       lda #'='+$80
        sta (sp),y
        lda #COL_TITLE_ROM
        sta (cp),y
        dey
        bpl :-
        lda #CH_CLOSE
        ldy #0
        sta (sp),y
        lda #COL_CLOSE          ; the close box's own colour
        sta COLRAM
        ldy #0
        lda #CH_BLOCK
        iny
        sta (sp),y
        jsr txt_bar
        lda #COL_TITLE_ROM
        sta pcol
        lda #<txt_title
        ldx #>txt_title
        ldy #2
        jsr put_txt
        ldx #STA_ROW            ; the status line, the tab bar: white
        jsr row_at
        jsr bar_row
        ldx #TAB_ROW
        jsr row_at
        jsr bar_row
        jsr txt_bar
        ldx #2                  ; the tabs: the one shown cyan
@tab:   stx tmp
        lda #COL_BTN
        cpx tab
        bne :+
        lda #COL_SEL
:       sta pcol
        ldy tab_seg,x
        ldx #12
:       sta (cp),y
        iny
        dex
        bne :-
        ldx tmp
        lda tab_lo,x
        pha
        lda tab_hi,x
        tax
        pla
        pha
        txa
        ldx tmp
        ldy tab_col,x
        tax
        pla
        jsr put_txt
        ldx tmp                 ; its first letter: the key, light blue
        ldy tab_col,x
        lda #COL_KEY
        sta (cp),y
        dex
        bpl @tab
        jsr txt_space           ; the keys' help
        lda #COL_ORBIT
        sta pcol
        ldx #HELP_ROW
        jsr row_at
        ldx tab
        lda help_lo,x
        pha
        lda help_hi,x
        tax
        pla
        ldy #1
        jsr put_txt
@pic:   lda tab
        beq :+
        rts
:       jsr orbits              ; PLANETS: the orbits, the sun, the names
        ldx #11
        jsr row_at
        ldy #20
        lda #CH_BLOCK
        sta (sp),y
        lda #COL_SUN
        sta (cp),y
        ldx #NPL-1
@l:     stx pl                  ; a square of its colour, its name
        txa
        clc
        adc #2
        tax
        jsr row_at
        ldx pl
        lda spr_col,x
        ldy #1
        sta (cp),y
        lda #CH_BLOCK
        sta (sp),y
        lda #COL_TEXT
        sta pcol
        lda name_lo,x
        pha
        lda name_hi,x
        tax
        pla
        ldy #3
        jsr put_txt
        ldx pl
        dex
        bpl @l
        rts

; bar_row: the row at sp all reversed spaces, white
bar_row:
        ldy #39
:       lda #CH_BLOCK
        sta (sp),y
        lda #COL_PAPER
        sta (cp),y
        dey
        bpl :-
        rts

; orbits: each planet's circle, a dot about every 16 pixels
orbits: ldx #NPL-1
@p:     stx pl
        lda radius,x
        sta rad
        lda #0
        sta oa
@a:     lda oa                  ; column: (CX + r cos) / 8
        clc
        adc #64
        jsr r_sin
        clc
        adc #<CX
        sta tx
        txa
        adc #>CX
        lsr a
        lda tx
        ror a
        lsr a
        lsr a
        sta tcol
        lda oa                  ; row: (CY - r sin) / 8
        jsr r_sin
        sta ty
        lda #CY
        sec
        sbc ty
        lsr a
        lsr a
        lsr a
        tax
        jsr row_at
        ldy tcol
        lda #CH_DOT
        sta (sp),y
        lda #COL_ORBIT
        sta (cp),y
        ldx pl
        lda oa
        clc
        adc o_step,x
        sta oa
        bcc @a
        ldx pl
        dex
        bpl @p
        rts

; show_date: YYYY-MM-DD at the status line's start, from days
show_date:
        lda full                ; (not in full screen)
        beq :+
        rts
:
        lda days                ; the year: take away whole years
        sta dd
        lda days+1
        sta dd+1
        lda #0
        sta yy
@y:     jsr yr_len              ; A/X: the year's length
        sta tx
        stx tx+1
        lda dd
        sec
        sbc tx
        tay
        lda dd+1
        sbc tx+1
        bcc @m
        sta dd+1
        sty dd
        inc yy
        bne @y
@m:     lda #0                  ; the month
        sta mm
@mo:    ldx mm
        lda mon_len,x
        cpx #1                  ; February: 28, or 29
        bne :+
        jsr is_leap
        lda #28
        bcc :+
        lda #29
:       sta tx
        lda dd+1
        bne :+
        lda dd
        cmp tx
        bcc @d
:       lda dd
        sec
        sbc tx
        sta dd
        bcs :+
        dec dd+1
:       inc mm
        bne @mo
@d:     ldx #STA_ROW
        jsr row_at
        jsr txt_bar             ; (reversed, on the status line's white)
        ldy #1
        lda #'2'
        jsr put_ch
        lda #'0'
        jsr put_ch
        lda yy
        jsr put_2
        lda #'-'
        jsr put_ch
        lda mm
        clc
        adc #1
        jsr put_2
        lda #'-'
        jsr put_ch
        lda dd
        clc
        adc #1
        jsr put_2
        iny
        lda hour                ; the time, UT
        jsr put_2
        lda #':'
        jsr put_ch
        lda minute
        jsr put_2
        lda #<txt_ut
        ldx #>txt_ut
        jmp put_txt

; put_2: A (0-99), two digits at Y; put_ch: A an ASCII character at Y
; (rvs: reversed; colour pcol)
put_2:  ldx #0
:       cmp #10
        bcc :+
        sbc #10
        inx
        bne :-
:       pha
        txa
        ora #'0'
        jsr put_ch
        pla
        ora #'0'
put_ch: cmp #$40
        bcc :+
        and #$3F
:       ora rvs
        sta (sp),y
        lda pcol
        sta (cp),y
        iny
        rts

; put_dec: A (0-255) at Y, no leading zeros
put_dec:
        ldx #0
:       cmp #100
        bcc :+
        sbc #100
        inx
        bne :-
:       pha
        txa
        beq :+
        ora #'0'
        jsr put_ch
        pla
        jmp put_2
:       pla
        cmp #10
        bcs put_2
        ora #'0'
        jmp put_ch

; yr_len: A/X = the length of year yy (2000 + yy)
yr_len: jsr is_leap
        bcc :+
        lda #<366
        ldx #>366
        rts
:       lda #<365
        ldx #>365
        rts
is_leap:                        ; carry set when leap (keeps A)
        pha
        lda yy
        and #3                  ; (2000-2099: every fourth)
        cmp #1                  ; (0: carry clear -> set below)
        pla
        bcs :+
        sec
        rts
:       clc
        rts


; ult_date: days from the Ultimate's clock, if there is one: the first
; three groups of digits in GET_TIME's answer, the year, month, day
ult_date:
        jsr uci_detect
        lda uci_kind
        beq @x
        lda #<cmd_time
        ldx #>cmd_time
        ldy #2
        jsr uci_cmd
        bcs @x
        ldx #0
        jsr @num                ; the year
        bcs @x
        sec
        sbc #<2000
        sta yy
        lda num+1
        sbc #>2000
        bne @x                  ; (2000-2099 only)
        jsr @num
        bcs @x
        sta mm
        jsr @num
        bcs @x
        sta dd
        jsr @num                ; the time, if there is one
        bcs :++
        cmp #24
        bcs :++
        pha                     ; (the hour: @num uses tmp)
        jsr @num
        bcs :+
        cmp #60
        bcs :+
        sta minute
        pla
        pha
        sta hour
:       pla
:
        lda mm                  ; 1-12, 1-31
        beq @x
        cmp #13
        bcs @x
        lda dd
        beq @x
        cmp #32
        bcs @x
        jmp @calc
@x:     rts
@calc:
        lda #0                  ; days: the years before, the months
        sta days                ;  before, the day
        sta days+1
        lda yy
        sta tmp
        lda #0
        sta yy
@yl:    lda yy
        cmp tmp
        beq @mo
        jsr yr_len
        clc
        adc days
        sta days
        txa
        adc days+1
        sta days+1
        inc yy
        bne @yl
@mo:    ldx #1                  ; the months before mm
@ml:    cpx mm
        beq @dy
        inx
        lda mon_len-2,x         ; (the month before X)
        cpx #3
        bne :+
        jsr is_leap
        lda #28
        bcc :+
        lda #29
:       clc
        adc days
        sta days
        bcc @ml
        inc days+1
        bne @ml
@dy:    lda dd
        sec
        sbc #1
        clc
        adc days
        sta days
        bcc :+
        inc days+1
:
.if UTC_OFFSET <> 0
        lda hour                ; the Ultimate's clock: local time -> UT
        sec
        sbc #<UTC_OFFSET
        bpl :+
        clc
        adc #24
        sta hour
        jmp day_prev
:       cmp #24
        bcc :+
        sbc #24
        sta hour
        jmp day_next
:       sta hour
.endif
@r:     rts
; @num: the next group of digits from uci_buf at X -> num (16 bits), A
; its low byte; carry set when there is none
@num:   lda #0
        sta num
        sta num+1
:       cpx uci_n               ; to a digit
        bcs @no
        lda uci_buf,x
        inx
        sec
        sbc #'0'
        cmp #10
        bcs :-
@dig:   pha                     ; num = num * 10 + the digit
        lda num
        asl a
        sta tmp
        lda num+1
        rol a
        sta tmp+1
        asl num
        rol num+1
        asl num
        rol num+1
        asl num
        rol num+1
        lda num
        clc
        adc tmp
        sta num
        lda num+1
        adc tmp+1
        sta num+1
        pla
        clc
        adc num
        sta num
        bcc :+
        inc num+1
:       cpx uci_n
        bcs @end
        lda uci_buf,x
        sec
        sbc #'0'
        cmp #10
        bcs @end
        inx
        bcc @dig
@end:   lda num
        clc
        rts
@no:    sec
        rts

cmd_time: .byte $01, $26        ; DOS target 1: GET_TIME

; spr_init: the shapes, their pointers and colours
spr_init:
        ldx #0
:       lda shapes,x
        sta PL_SPR,x
        lda shapes+$100,x
        sta PL_SPR+$100,x
        inx
        bne :-
        ldx #NPL-1
:       txa
        clc
        adc #PL_SPR/64
        sta SPRPTR,x
        lda spr_col,x
        sta VIC_SP0COL,x
        dex
        bpl :-
        lda #0
        sta VIC_SPXEXP
        sta VIC_SPYEXP
        sta VIC_SPMC
        sta VIC_SPPRI
        lda #$FF
        sta VIC_SPREN
        rts


; ---------------------------------------------------------------------------
        .segment "RODATA"

key_t:  .byte 'Q', KEY_CBM_Q, KEY_STOP, 'F', KEY_CBM_F, ' ', 'T', KEY_RIGHT, KEY_LEFT
        .byte KEY_DOWN, KEY_UP, '+', '-', '.', '>', ',', '<', 'P', 'M', 'E'
NKEY = * - key_t
key_lo: .lobytes k_quit-1, k_quit-1, k_stop-1, k_full-1, k_full-1, k_run-1, k_now-1, k_day-1, k_back-1, k_month-1, k_mback-1, k_hour-1, k_hback-1, k_east-1, k_east-1, k_west-1, k_west-1, k_tab0-1, k_tab1-1, k_tab2-1
key_hi: .hibytes k_quit-1, k_quit-1, k_stop-1, k_full-1, k_full-1, k_run-1, k_now-1, k_day-1, k_back-1, k_month-1, k_mback-1, k_hour-1, k_hback-1, k_east-1, k_east-1, k_west-1, k_west-1, k_tab0-1, k_tab1-1, k_tab2-1

row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrepeat
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrepeat

mon_len: .byte 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31
spr_bit:  .byte 1, 2, 4, 8, 16, 32, 64, 128
spr_nbit: .byte $FE, $FD, $FB, $F7, $EF, $DF, $BF, $7F

; the planets: the perihelion's longitude and the equation of centre's
; size (2e; 256 a turn), the orbit's radius on the screen, its dots
peri:   .byte 55, 94, 73, 239, 10, 66, 122, 32
amp:    .byte 17, 1, 1, 8, 4, 4, 4, 1
radius: .byte 10, 19, 28, 37, 47, 57, 67, 77
o_step: .byte 64, 32, 24, 16, 16, 12, 8, 8  ; an orbit's dots: 256 / so many
spr_col: .byte 12, 7, 14, 2, 8, 9, 3, 6
name_lo: .byte <n0, <n1, <n2, <n3, <n4, <n5, <n6, <n7
name_hi: .byte >n0, >n1, >n2, >n3, >n4, >n5, >n6, >n7
n0:     .byte "MERCURY", 0
n1:     .byte "VENUS", 0
n2:     .byte "EARTH", 0
n3:     .byte "MARS", 0
n4:     .byte "JUPITER", 0
n5:     .byte "SATURN", 0
n6:     .byte "URANUS", 0
n7:     .byte "NEPTUNE", 0

; the quarter blocks: bits upper left 8, upper right 4, lower left 2,
; lower right 1 -> the ROM's character
qchar:  .byte $20, $6C, $7B, $62, $7C, $E1, $FF, $FE
        .byte $7E, $7F, $61, $FC, $E2, $FB, $EC, $A0
pc16:   .byte 0, 1, 1, 2, 1, 2, 2, 3, 1, 2, 2, 3, 2, 3, 3, 4
col_land: .byte 5, 11, 1, 12    ; land by day, by night; ice by day, night
bitm:   .byte $80, $40, $20, $10, $08, $04, $02, $01
mrow_lo: .repeat 40, i
        .byte <(wmap + i*10)
        .endrepeat
mrow_hi: .repeat 40, i
        .byte >(wmap + i*10)
        .endrepeat
ucol:   .repeat 256, i          ; a longitude (256 a turn) -> a map column
        .byte ((i + 128) & 255) * 80 / 256
        .endrepeat

tab_keys: .byte "PME"
tab_seg: .byte 1, 14, 27        ; the tab bar: three tabs 12 wide
tab_col: .byte 3, 18, 30
tab_lo: .byte <tab_t0, <tab_t1, <tab_t2
tab_hi: .byte >tab_t0, >tab_t1, >tab_t2
tab_t0: .byte "PLANETS", 0
tab_t1: .byte "MOON", 0
tab_t2: .byte "EARTH", 0
help_lo: .byte <help0, <help0, <help2
help_hi: .byte >help0, >help0, >help2
help0:  .byte "CRSR DAYS  +- HOURS  SPACE RUN  T NOW", 0
help2:  .byte "CRSR DAYS  +- HOURS  SPACE RUN ,. TURN", 0

ph1_lo: .byte <p_new, <p_wax, <p_first, <p_wax, <p_full, <p_wan, <p_last, <p_wan
ph1_hi: .byte >p_new, >p_wax, >p_first, >p_wax, >p_full, >p_wan, >p_last, >p_wan
ph2_lo: .byte <p_moon, <p_cres, <p_quart, <p_gibb, <p_moon, <p_gibb, <p_quart, <p_cres
ph2_hi: .byte >p_moon, >p_cres, >p_quart, >p_gibb, >p_moon, >p_gibb, >p_quart, >p_cres
p_new:  .byte "NEW", 0
p_wax:  .byte "WAXING", 0
p_first: .byte "FIRST", 0
p_full: .byte "FULL", 0
p_wan:  .byte "WANING", 0
p_last: .byte "LAST", 0
p_moon: .byte "MOON", 0
p_cres: .byte "CRESCENT", 0
p_quart: .byte "QUARTER", 0
p_gibb: .byte "GIBBOUS", 0
txt_lit:  .byte "LIT ", 0
txt_age:  .byte "AGE ", 0
txt_days: .byte " DAYS", 0
txt_sun:  .byte "SUN OVERHEAD", 0
txt_mid:  .byte "MIDDLE ", 0
txt_ut:   .byte " UT", 0
txt_title: .byte "PLANETS  V", PLANETS_VERSION, " ", 0

        .include "planets_tab.inc"     ; (tools/planets_tab.py)

        .include "uci.inc"

        .segment "CODE"
PORTS_IRQ = 1                   ; the pointer moved by the IRQ (mouse_frame)
PORTS_WHEEL = 1
PORTS_IRQ_OWN = 1               ;  (mouse_irq_on: its raster IRQ)
        .include "ports.inc"

        .segment "BSS"
mb_prev: .res 1                 ; the left button, as last seen
pc_t:    .res 1                 ; (ports.inc)
pc_w:    .res 1
nep_on:  .res 1                 ; Neptune a ball: where, what was there
nep_row: .res 1
nep_col: .res 1
nep_ch:  .res 1
nep_cl:  .res 1
run:     .res 1
full:    .res 1                 ; full screen
tab:     .res 1
view:    .res 1                 ; the earth's middle's longitude
days:    .res 2                 ; the time shown: days since 2000-01-01,
hour:    .res 1                 ;  the hour and minute (UT); keep together
minute:  .res 1
now:     .res 4                 ; (as at the start)
pl:      .res 1
rad:     .res 1
ang:     .res 1
acc:     .res 3
m:       .res 3
dd:      .res 2
tx:      .res 2
ty:      .res 2
mul_a:   .res 1
mul_h:   .res 1
pcol:    .res 1
rvs:     .res 1
tcol:    .res 1
ti:      .res 1
oa:      .res 1
yy:      .res 1
mm:      .res 1
num:     .res 2
tmp:     .res 2
mm_a:    .res 1                 ; the moon's mean anomaly
sm_a:    .res 1                 ; the sun's
elong:   .res 1                 ; the moon's elongation
slam:    .res 1                 ; the sun's longitude, declination, where
sdec:    .res 1                 ;  overhead
slon:    .res 1
sx:      .res 1                 ; the sun in the earth's view
sy:      .res 1
sz:      .res 1
er:      .res 1                 ; the spheres: a cell's row, column
ec:      .res 1
mi:      .res 1
pj:      .res 1
pi:      .res 1
bd:      .res 1                 ; its pixels on the sphere, lit or land
bl:      .res 1
bice:    .res 1
lit:     .res 1
qy:      .res 1
mtt:     .res 2*NCELL           ; the moon: the terminator on each row
mxs:     .res 2*NCELL
enx:     .res NCELL             ; the earth: n . s by column, row
eny:     .res NCELL
