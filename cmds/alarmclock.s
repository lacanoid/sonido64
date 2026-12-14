; ===========================================================================
; alarmclock - ALARM CLOCK, a clock with an alarm (docs/SHELL.md, Commands;
; CLOCK until 0.26: CLI's CLOCK runs it)
;
;   ALARMCLOCK        the time, large, until Q or RUN/STOP
;
; Four tabs, as an iPhone's clock app (docs/GUI.md, the tab bar): the
; CLOCK (C), the STOPWATCH (W), the TIMER (T) and the ALARM (L), in a tab
; bar at the bottom; each tab's own buttons in the header (0.29: only
; those; SET, SOUND, PLAY, ANALOG and QUIT in the pop-up menu of the
; right button or SHIFT + RETURN, their keys as before). The stopwatch:
; SPACE starts and stops it, Z zeroes it. The timer: M a minute more, S
; ten seconds, SPACE starts and stops, Z zeroes; at 0 it rings, for a
; minute or until a key. Both go on counting while another tab is shown.
; They show minutes and seconds (up to 99:59), and tenths.
;
; The alarm: H and M set its hour and minute (up), O turns it on and off,
; S the next sound, P plays it. It is checked once a second, whatever the
; tab; when the clock comes to its minute it rings: its tab comes up (out
; of full screen), the sound again and again, the border flashing, for a
; minute or until SPACE or Z (snooze: again in 5 minutes) or S, RETURN or
; RUN/STOP (stop). It rings only while ALARM CLOCK runs.
;
; The sounds: ALARMS.SN64 (data/tables/alarms.s), read from the drive
; ALARM CLOCK came from when the alarm tab is first shown: the rows no
; other row chains to are its sounds. Without it, a beep of our own. They
; play with the sound driver's small form (src/sound.s, SND_SMALL, as
; xdos64 and BALLS), stepped once a frame from the main loop; the timer
; rings with the same sound.
;
; Two faces: digital, and analog (A, ANALOG FACE in the menu): the numbers 1-12 round a
; circle in the ROM font, and three circles (sprites) sliding round: the
; hour's a ring round its number, the minute's and the second's filled
; (smaller, the second's in front) on a track a little inside,
; overlapping the hour's a little.
; C= + F: full screen, the face alone (C= + F or RUN/STOP: back).
;
; The time is the CIA's time-of-day clock (CIA 1, $DC08-$DC0B), counting
; the mains' 50 or 60 Hz (50 on a PAL machine, 60 on NTSC: the KERNAL's
; TV standard). On an Ultimate it is set at the start from the Ultimate's
; own clock (the DOS target's GET_TIME), and the date is shown too; else it
; is whatever the CIA counted since the machine was switched on, until it
; is set with the keys: H the hour, M the minute (one up), Z the seconds
; to zero.
;
; The screen as Minibench's (ROM font, docs/GUI.md): the title bar, the
; header (the tab's buttons), the hours and minutes in large digits (the
; stopwatch and timer: minutes and seconds), the seconds smaller below
; them (tenths) with a bar that fills through the minute, the tab bar, the
; status line (the date and where the time comes from; what runs).
; ===========================================================================

        .macpack longbranch
        .include "sys.inc"
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark, dark its own (as a
THEME_DEFAULT = 2               ;  phone's clock): theme.inc
COL_TITLE_LIGHT = 1             ; the title bar white in light (its own)
        .include "theme.inc"
GLYPHS_FONT = 1                 ; the ROM's upper case and graphics set
        .include "glyphs.inc"

.define CLOCK_VERSION "0.29"

SCREEN  = $0400
COLRAM  = $D800
VIC_MEMSETUP = $D018           ; the screen and character set's places
VIC_BORDER = $D020
VIC_BG0    = $D021
CIA1_TOD10 = $DC08              ; tenths (reading it lets the others go)
CIA1_TODS  = $DC09              ; seconds (BCD)
CIA1_TODM  = $DC0A              ; minutes (BCD)
CIA1_TODH  = $DC0B              ; hours (BCD 1-12, bit 7 PM; reading it
                                ; holds all four until the tenths are read)
CIA1_CRA   = $DC0E              ; bit 7: the TOD counts 50 Hz (1) or 60 (0)
CIA1_CRB   = $DC0F              ; bit 7: writes set the alarm (1) or the time

KEY_STOP = $03
KEY_SPACE = ' '
KEY_RETURN = $0D

SID     = $D400                 ; (the sound driver's names)
SIGVOL  = $D418                 ; the volume
TBL_BUF = $3200                 ; ALARMS.SN64, read here (after the
TBL_MAX = 1024                  ;  sprites; at most this much)
TBL_ROWS = 50                   ; a table of more rows is not taken
NSOUNDS = 32                    ; the sounds offered, at most
LF_TBL  = 2                     ; the file's channel
LF_CMD  = 15
R_TIMER = 1                     ; alarm: what rings
R_ALARM = 2
KEY_CBM_F = $BB                 ; C= + F, as GETIN gives it
KEY_CLOSE = $FF                 ; (the close box clicked)
KEY_RMENU = $FE                 ; (the right button pressed)
KEY_MENU  = $8D                 ; SHIFT + RETURN: the menu (docs/GUI.md)

VIC_SP0X   = $D000              ; sprite 0's X (then Y, sprite 1's ...)
VIC_SP0Y   = $D001
VIC_SPXMSB = $D010              ; bit 8 of each sprite's X
VIC_SPYEXP = $D017
VIC_SPPRI  = $D01B              ; behind the text (1) or in front
VIC_SPMC   = $D01C
VIC_SPXEXP = $D01D
VIC_SP0COL = $D027
SPRPTR     = SCREEN + $3F8      ; the sprites' pointers
FACE_SPR   = $3000              ; the three sprites (VIC bank 0, not $1000)
SPR_DATA   = FACE_SPR + 3*64    ; the mouse pointer's (ports.inc)
CIA1_PRA   = $DC00              ; (ports.inc)
SPR_SEC  = 0                    ; the sprites: the second's ring in front,
SPR_MIN  = 1                    ;  then the minute's, the hour's
SPR_HOUR = 2
.if THEME_IS_DARK
COL_HOURS = 15                  ; light grey on black, as the minute's
COL_MINS  = 15
.else
COL_HOURS = 11                  ; dark grey on white, as the minute's
COL_MINS  = 11
.endif
COL_SECS  = 10                  ; light red: bright
INNER    = 60                   ; the inner track's places (clockface.inc)
CTR_ROW  = 12                   ; the analog face: HH:MM:SS in its middle
CTR_COL  = 16

BIG_ROW = 3                     ; the large digits: rows 3-12
BIG_COL = 5                     ;  HH:MM from column 5, 30 wide
SEC_ROW = 14                    ; the seconds: rows 14-18
SEC_COL = 14                    ; two digits 6 wide, a gap of 1
BAR_ROW = 20                    ; the seconds' bar: 30 cells, 60 halves
BAR_COL = 5
HDR_ROW = 1                     ; the header: the tab's buttons
TAB_ROW = 23                    ; the tab bar
STA_ROW = 24
V_CLOCK = 0                     ; the tabs (view)
V_WATCH = 1
V_TIMER = 2
V_ALARM = 3

        .segment "ZEROPAGE"
ptr:    .res 2                  ; (uci.inc; popup.inc's 6 after it)
        .segment "ZPFREE": zeropage ; ($FB-$FE: alarmclock.cfg)
sp:     .res 2                  ; screen and colour pointers
cp:     .res 2

        .segment "LOADADDR"
        .word $0801

        .include "alarmclock.r64.inc"   ; (its resource lines: an app, ALARMCLOCK.R64)
        .segment "EXEHDR"               ; 10 SYS ..., then the letters
        prog_info "+PNCEIDGKH #T"

        .segment "CODE"

start:  jsr sys_init            ; what quit gives back (app.inc)
        lda #0
        sta setm
        lda VIC_MEMSETUP        ; the ROM's upper case and graphics set:
                                ;  the glyphs are drawn in it (in the
        and #$F1                ;  lower case set the close box's cross
        ora #$04                ;  is a V)
        sta VIC_MEMSETUP
        lda #0
        sta ptr_en
        sta mb_prev
        sta rb_prev
        sta pu_hook+1           ; (popup.inc: no hook)
        jsr mouse_init
        lda #COL_FRAME
        sta VIC_BORDER
        lda #COL_INK
        sta VIC_BG0
        lda #$80                ; no SHIFT + C= font switch
        sta MODE
        lda #1
        sta BLNSW               ; no cursor
        lda CIA1_CRA            ; the TOD's mains: 50 Hz on PAL, 60 on NTSC
        and #$7F
        ldx PALNTS
        beq :+
        ora #$80
:       sta CIA1_CRA
        lda CIA1_CRB            ; writes set the time, not the alarm
        and #$7F
        sta CIA1_CRB
        lda #0
        sta ndate
        sta analog
        sta full
        sta view
        ldx #cnt_end-cnt_start-1 ; the stopwatch and the timer: 0, stopped
:       sta cnt_start,x
        dex
        bpl :-
        lda #$FF
        sta last_s
        sta last_h
        sta last_am             ; (the alarm: a new minute at the first check)
        lda FA                  ; the drive it came from, 8 if lower
        cmp #8
        bcs :+
        lda #8
:       sta drive
        lda #7                  ; the alarm: 07:00, off, the built-in beep
        sta al_h
        lda #0
        sta al_m
        sta al_on
        sta snz
        sta tbl_tried
        jsr tbl_builtin
        jsr snd_init
        jsr ult_time            ; the Ultimate's clock, if there is one
        lda ndate
        bne :+
        jsr read_tod            ; else the TOD as it is, written back: it
        jsr write_tod           ;  does not count after a reset until set
:       jsr read_tod
        lda tenths
        sta last_t
        jsr draw_all

loop:   lda TIME+2              ; a frame
:       cmp TIME+2
        beq :-
        jsr frame
        jmp keys

; frame: a frame's work, the menu open too (pu_tick): the sounds, the
; counting, the time drawn
frame:  jsr snd_tick            ; the sounds' step
        jsr read_tod
@tk:    lda tenths              ; each tenth of a second on: the
        cmp last_t              ;  stopwatch, the timer, the alarm (one
        beq :+                  ;  missed is caught up)
        ldx last_t
        inx
        cpx #10
        bcc @t1
        ldx #0
@t1:    stx last_t
        jsr tick
        jmp @tk
:       jsr display
        lda analog
        beq :+
        jmp face_tick
:       lda #1                  ; the colon: blinking on the clock
        ldx view
        bne :+
        lda dT
        cmp #5
        lda #0
        bcs :+
        lda #1
:       cmp colon
        beq :+
        sta colon
        jsr draw_colon
:       lda dS                  ; the small digits: seconds, or tenths
        ldx view
        beq :+
        lda dT
:       cmp last_s
        beq :+
        sta last_s
        jsr draw_secs
:       lda b2
        cmp last_m
        bne @hm
        lda b1
        cmp last_h
        beq @r
@hm:    lda b2
        sta last_m
        lda b1
        sta last_h
        jmp draw_hm
@r:     rts

keys:   jsr GETIN
.ifdef FEEDBACK
        jsr fb_key              ; C= + B, a click on the @: feedback
.endif
        bne disp
        jsr mouse               ; a click: as its key
        bcs disp
        jmp loop
disp:   ldx alarm               ; ringing: the timer's, any key stops it;
        beq @nr                 ;  the alarm's, SPACE or Z snooze, S,
        cpx #R_ALARM            ;  RETURN or RUN/STOP stop, Q quits; the
        beq @ra                 ;  rest are not used
        jsr alarm_off
@l:     jmp loop
@ra:    cmp #KEY_SPACE
        beq @snz
        cmp #'Z'
        bne :+
@snz:   jsr snooze
        jmp loop
:       cmp #'S'
        beq @off
        cmp #KEY_RETURN
        beq @off
        cmp #KEY_STOP
        bne :+
@off:   jsr alarm_off
        jmp loop
:       cmp #'Q'
        beq @qt
        cmp #KEY_CLOSE
        beq @qt
        jmp loop
@qt:    jmp quit
@nr:    cmp #KEY_CLOSE          ; the close box
        beq quit
        cmp #KEY_RMENU          ; the menu: the right button, SHIFT +
        bne :+                  ;  RETURN; what is chosen as its key
        jsr menu_ptr
        jmp @mn
:       cmp #KEY_MENU
        bne :+
        jsr menu_key
@mn:    bcs @l
        jmp disp
:        cmp #'C'                ; the tabs
        bne :+
        lda #V_CLOCK
        beq @view
:       cmp #'W'
        bne :+
        lda #V_WATCH
        bne @view
:       cmp #'T'
        bne :+
        lda #V_TIMER
        bne @view
:       cmp #'L'
        bne :+
        lda #V_ALARM
@view:  cmp view
        beq @l
        jsr show_tab
        jmp loop
:       cmp #'A'                ; ANALOG: a toggle, the analog face or
        bne :+                  ;  the digital one
        lda analog
        eor #1
        sta analog
        jsr draw_all
        jmp loop
:       cmp #KEY_CBM_F          ; full screen, or back
        bne :+
@full:  lda full
        eor #1
        sta full
        jsr draw_all
        jmp loop
:       cmp #'Q'
        beq quit
        cmp #KEY_STOP
        bne :+
        lda full                ; RUN/STOP: out of full screen first
        bne @full
        beq quit
:       jsr tab_key             ; the tab's own keys
        jmp loop

quit:   jmp sys_quit            ; the machine as it was (app.inc)

; ---------------------------------------------------------------------------
; Quitting: the machine as it was (common/app.inc)

APP_QUITFX = $4000              ; the TV off on quitting: 6 pages lent (past the BSS)
        .include "app.inc"

; ---------------------------------------------------------------------------
; The time

; mouse_mv: the pointer follows the mouse (the main loop, pu_tick)
mouse_mv:
        jsr read_ports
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
        lda #PTR_BIT
        sta ptr_en
        jsr pointer_on
@move:  lda mdx
        ldx #0
        jsr move_axis
        lda mdy
        ldx #2
        jsr move_axis
        jmp pointer_pos
@still: rts

; mouse: the pointer follows the mouse (shown once it moves); a click:
; carry set, A the key it stands for: a header button's (its key letter),
; a tab's, the close box (KEY_CLOSE), the face SPACE; in full screen, any
; click leaves it
; (the right button: KEY_RMENU, the pop-up menu)
mouse:  jsr mouse_mv
        lda in_p1               ; the right button pressed: the menu
        and #MB_RIGHT
        tax
        eor rb_prev
        stx rb_prev
        beq @lb
        txa
        beq @lb
        lda mouse_on
        beq @lb
        jsr mouse_cell          ; (where: popup_ptr's mc_row, mc_col)
        lda #KEY_RMENU
        sec
        rts
@lb:    lda in_p1
        and #MB_LEFT
        tax
        eor mb_prev
        stx mb_prev
        beq @no0
        txa
        beq @no0                ; (let go)
        lda mouse_on
        bne :+
@no0:   clc
        rts
:       jsr mouse_cell
        lda full
        beq :+
        lda #KEY_CBM_F          ; full screen: back
        sec
        rts
:       lda mc_row
        bne @hdr
        lda mc_col
        bne @no1
        lda #KEY_CLOSE
        sec
        rts
@no1:   clc
        rts
@hdr:   cmp #HDR_ROW
        bne @tabs
        ldx mc_col              ; on a button (not the paper between)?
        jsr col_at
        lda (cp),y
        and #$0F
        cmp #COL_PAPER
        beq @no
        jsr hdr_of              ; the header's text: the key of the
                                ;  button at mc_col
        lda hdr_lo,x
        sta ptr
        lda hdr_hi,x
        sta ptr+1
        ldy #0
        sty bcol
        sty mk_key
@n:     lda (ptr),y
        bne :+
        clc
        rts
:
        iny
        cmp #'^'
        bne :+
        lda (ptr),y             ; ^X: X
        sta mk_key
        jmp @n
:       cmp #'*'                ; * %: a toggle's start or end
        beq @n
        cmp #'%'
        beq @n
        lda bcol
        cmp mc_col
        beq @key
        inc bcol
        bne @n
@key:   lda mk_key
        beq @no
        sec
        rts
@tabs:  cmp #TAB_ROW
        beq :+
        bcs @no                 ; (the status line)
        lda #KEY_SPACE          ; the face: SPACE (the stopwatch and the
        sec                     ;  timer go or stop; the clock: nothing)
        rts
:
        ldx #3
        lda mc_col
:       cmp tab_seg,x
        bcs :+
        dex
        bpl :-
        bmi @no
:       lda tab_keys,x
        sec
        rts
@no:    clc
        rts

; col_at: Y = X (a column), cp at row mc_row's colour RAM
col_at: txa
        pha
        ldx mc_row
        jsr row_at
        pla
        tay
        rts

tab_keys: .byte "CWTL"

; read_tod: hours (0-23), mins, secs (0-59), tenths, from the TOD
read_tod:
        lda CIA1_TODH           ; (holds the others)
        sta th
        lda CIA1_TODM
        jsr bcd2bin
        sta mins
        lda CIA1_TODS
        jsr bcd2bin
        sta secs
        lda CIA1_TOD10          ; (lets them go)
        and #$0F
        sta tenths
        lda th                  ; 12-hour BCD and PM to 0-23
        and #$1F
        jsr bcd2bin
        cmp #12
        bne :+
        lda #0
:       bit th
        bpl :+
        clc
        adc #12
:       sta hours
        rts

; write_tod: hours, mins, secs to the TOD (the tenths to 0); it stops
; when the hours are written and goes again when the tenths are
write_tod:
        lda hours               ; 0-23 to 12-hour BCD and PM
        ldx #0
        cmp #12
        bcc :+
        sbc #12
        ldx #$80
:       stx th
        cmp #0
        bne :+
        lda #12
:       cmp #12                 ; (the 6526 turns AM and PM round when
        bne :+                  ;  12 is written: turned round here first)
        pha
        lda th
        eor #$80
        sta th
        pla
:       jsr bin2bcd
        ora th
        sta CIA1_TODH
        lda mins
        jsr bin2bcd
        sta CIA1_TODM
        lda secs
        jsr bin2bcd
        sta CIA1_TODS
        lda #0
        sta CIA1_TOD10
        sta last_t              ; (its tenths 0: no tenths made up)
        lda #$FF                ; all drawn again
        sta last_h
        sta last_s
        rts

hour_up:
        jsr read_tod
        ldx hours
        inx
        cpx #24
        bcc :+
        ldx #0
:       stx hours
        jmp write_tod

min_up: jsr read_tod
        ldx mins
        inx
        cpx #60
        bcc :+
        ldx #0
:       stx mins
        jmp write_tod

; tab_key: A, a key for the tab shown
tab_key:
        ldx view
        bne @nclk
        ldx setm                ; the clock: S, set mode, where H, M, Z
        bne @set                ;  set the TOD (and S or RETURN leave it)
        cmp #'S'
        bne @r
        inc setm
        jmp draw_all
@set:   cmp #'S'
        beq :+
        cmp #KEY_RETURN
        bne :++
:       lda #0
        sta setm
        jmp draw_all
:       cmp #'H'
        bne :+
        jmp hour_up
:       cmp #'M'
        bne :+
        jmp min_up
:       cmp #'Z'
        bne @r
        lda #0
        sta secs
        jmp write_tod
@nclk:  cpx #V_WATCH
        bne @tim
        cmp #KEY_SPACE          ; the stopwatch: SPACE goes or stops
        bne :+
        lda sw_run
        eor #1
        sta sw_run
        jmp draw_status
:       cmp #'Z'                ; Z: zero, stopped
        bne @r
        ldx #sw_run-sw_m
        lda #0
:       sta sw_m,x
        dex
        bpl :-
        jmp draw_status
@r:     rts
@tim:   cpx #V_ALARM
        bne @tm2
        jmp al_key
@tm2:   cmp #'M'                ; the timer: M a minute more, S ten seconds
        bne :+
        jmp tm_min
:       cmp #'S'
        bne :+
        lda tm_s
        clc
        adc #10
        cmp #60
        bcc @s
        sbc #60
        sta tm_s
        jmp tm_min
@s:     sta tm_s
        rts
:       cmp #KEY_SPACE          ; SPACE: goes (not at 0) or stops
        bne :+
        lda tm_run
        bne @stop
        lda tm_m
        ora tm_s
        ora tm_t
        beq @r
        lda #0                  ; (stopped: 0, so it becomes 1)
@stop:  eor #1
        sta tm_run
        jmp draw_status
:       cmp #'Z'
        bne @r
        ldx #tm_run-tm_m
        lda #0
:       sta tm_m,x
        dex
        bpl :-
        jmp draw_status
tm_min: ldx tm_m                ; a minute more (99, then 0)
        inx
        cpx #100
        bcc :+
        ldx #0
:       stx tm_m
        rts

; tick: a tenth of a second on: the stopwatch up, the timer down, the
; alarm's beeps
tick:   lda sw_run
        beq @tm
        inc sw_t
        lda sw_t
        cmp #10
        bcc @tm
        lda #0
        sta sw_t
        inc sw_s
        lda sw_s
        cmp #60
        bcc @tm
        lda #0
        sta sw_s
        inc sw_m
        lda sw_m
        cmp #100                ; 100 minutes: stopped at 99:59.9
        bcc @tm
        lda #99
        sta sw_m
        lda #59
        sta sw_s
        lda #9
        sta sw_t
        lda #0
        sta sw_run
        jsr draw_status
@tm:    lda tm_run
        beq @al
        dec tm_t
        bpl @z
        lda #9
        sta tm_t
        dec tm_s
        bpl @z
        lda #59
        sta tm_s
        dec tm_m
@z:     lda tm_m                ; at 0: stopped, the alarm
        ora tm_s
        ora tm_t
        bne @al
        sta tm_run
        lda #R_TIMER
        jsr alarm_on
@al:    lda last_t              ; a new second: the alarm's time?
        bne :+
        jsr al_check
:       lda alarm
        beq @r
        ldx last_t              ; the border flashing, twice a second
        lda #COL_FRAME
        ldy flash_on,x
        beq :+
        lda #COL_POINTER
:       sta VIC_BORDER
        lda sv_dur              ; the sound ended: half a second, then
        ora sv_dur+1            ;  again
        ora sv_dur+2
        bne @sec
        dec gap
        bpl @sec
        lda #4
        sta gap
        jsr play_snd
@sec:   ldx last_t              ; a minute of it at most
        bne @r
        inc alarm_s
        lda alarm_s
        cmp #60
        jcs alarm_off
@r:     rts

; al_check: once a second: the alarm's minute (on), or the snooze's,
; come: it rings, once in that minute (fired: rung, or the alarm set,
; in this minute)
al_check:
        lda mins
        cmp last_am
        bne :+
        lda hours
        cmp last_ah
        beq :++
:       lda mins                ; a new minute
        sta last_am
        lda hours
        sta last_ah
        lda #0
        sta fired
:       lda fired
        bne @r
        lda al_on
        beq @snz
        lda hours
        cmp al_h
        bne @snz
        lda mins
        cmp al_m
        beq @ring
@snz:   lda snz
        beq @r
        lda hours
        cmp sn_h
        bne @r
        lda mins
        cmp sn_m
        bne @r
@ring:  lda #0
        sta snz
        lda #1
        sta fired
        lda #R_ALARM
        jmp alarm_on
@r:     rts

; alarm_on: A = what rings (R_TIMER, R_ALARM): the sound now, the
; border flashing; the alarm's tab shown (out of full screen)
alarm_on:
        sta alarm
        lda #0
        sta alarm_s
        sta gap
        jsr sound_init
        lda alarm
        cmp #R_ALARM
        bne :+
        lda #0
        sta full
        lda #V_ALARM
        jmp show_tab
:       jmp draw_status

; alarm_off: the ringing stopped (the alarm stays on, for tomorrow)
alarm_off:
        lda #0
        sta alarm
        jsr sound_init          ; (silent)
        lda #COL_FRAME
        sta VIC_BORDER
        lda view
        cmp #V_ALARM
        bne :+
        jmp draw_all            ; (its header back)
:       jmp draw_status

; snooze: the ringing stopped, again in 5 minutes
snooze: lda mins
        clc
        adc #5
        ldx hours
        cmp #60
        bcc :+
        sbc #60
        inx
        cpx #24
        bcc :+
        ldx #0
:       sta sn_m
        stx sn_h
        lda #1
        sta snz
        jmp alarm_off

; show_tab: A = the tab to show (set mode left); the alarm's, the first
; time: ALARMS.SN64 read
show_tab:
        sta view
        lda #0
        sta setm
        lda view
        cmp #V_ALARM
        bne :+
        lda tbl_tried
        bne :+
        inc tbl_tried
        jsr tbl_load
:       jmp draw_all

; al_key: A, a key for the alarm's tab: H, M its hour and minute up, O
; on or off, S the next sound (played), P the sound played
al_key: cmp #'H'
        bne :++
        ldx al_h
        inx
        cpx #24
        bcc :+
        ldx #0
:       stx al_h
        bpl @set
:       cmp #'M'
        bne :++
        ldx al_m
        inx
        cpx #60
        bcc :+
        ldx #0
:       stx al_m
@set:   lda #1                  ; (set: not in this minute)
        sta fired
        lda #0
        sta snz
        rts
:       cmp #'O'
        bne :+
        lda al_on
        eor #1
        sta al_on
        jsr @set
        jmp draw_all
:       cmp #'S'
        bne :++
        ldx al_snd
        inx
        cpx s_cnt
        bcc :+
        ldx #0
:       stx al_snd
        jsr play_snd
        lda #$FF                ; its name drawn again
        sta last_s
        jmp draw_status
:       cmp #'P'
        bne :+
        jmp play_snd
:       rts

; play_snd: the sound chosen, from the start (the others stopped)
play_snd:
        jsr sound_init
        ldx al_snd
        lda s_row,x
        jmp sfx_play

flash_on: .byte 1, 1, 0, 1, 1, 0, 0, 0, 0, 0

; display: dH dM dS dT, what the tab shows; b1 b2 the large pair
display:
        ldx view
        bne :+
        lda hours               ; the clock: HH:MM large
        sta dH
        sta b1
        lda mins
        sta dM
        sta b2
        lda secs
        sta dS
        lda tenths
        sta dT
        rts
:       cpx #V_ALARM            ; the alarm: its HH:MM, 0 seconds
        bne :+
        lda al_h
        sta dH
        sta b1
        lda al_m
        sta dM
        sta b2
        lda #0
        sta dS
        sta dT
        rts
:       lda #0
        sta dH
        ldy #0                  ; the stopwatch's, or the timer's
        cpx #V_WATCH
        beq :+
        ldy #tm_m-sw_m
:       lda sw_m,y              ; MM:SS large
        sta dM
        sta b1
        lda sw_s,y
        sta dS
        sta b2
        lda sw_t,y
        sta dT
        rts

; bcd2bin: A (BCD) -> A
bcd2bin:
        pha
        lsr a
        lsr a
        lsr a
        lsr a
        tax
        pla
        and #$0F
        clc
:       dex
        bmi :+
        adc #10
        bne :-
:       rts

; bin2bcd: A (0-99) -> A (BCD)
bin2bcd:
        ldx #0
:       cmp #10
        bcc :+
        sbc #10
        inx
        bne :-
:       sta tmp
        txa
        asl a
        asl a
        asl a
        asl a
        ora tmp
        rts

; ult_time: on an Ultimate, its clock into the TOD and the date kept:
; the DOS target's GET_TIME answers "YYYY/MM/DD HH:MM:SS"
ult_time:
        jsr uci_detect
        lda uci_kind
        beq @r
        lda #<cmd_time
        ldx #>cmd_time
        ldy #2
        jsr uci_cmd
        bcs @r
        ldx #0                  ; the first ':'
:       cpx uci_n
        bcs @r
        lda uci_buf,x
        cmp #':'
        beq :+
        inx
        bne :-
:       cpx #2
        bcc @r
        stx tmp
        lda uci_buf-2,x         ; HH
        ldy uci_buf-1,x
        jsr dig2
        bcs @r
        sta hours
        ldx tmp
        lda uci_buf+1,x         ; MM
        ldy uci_buf+2,x
        jsr dig2
        bcs @r
        sta mins
        ldx tmp
        lda uci_buf+4,x         ; SS
        ldy uci_buf+5,x
        jsr dig2
        bcs @r
        sta secs
        ldx #0                  ; the date: up to the space before HH
:       lda uci_buf,x           ; (before write_tod, which uses tmp)
        cmp #' '
        beq :+
        sta date,x
        inx
        cpx tmp
        bcc :-
:       stx ndate
        jmp write_tod
@r:     rts

; dig2: A, Y two ASCII digits -> A (0-99); carry set when not digits
dig2:   sec
        sbc #'0'
        cmp #10
        bcs @no
        tax
        tya
        sec
        sbc #'0'
        cmp #10
        bcs @no
        sta tmp+1
        txa
        asl a                   ; tens * 10
        sta tmp+2
        asl a
        asl a
        clc
        adc tmp+2
        adc tmp+1
        clc
        rts
@no:    sec
        rts

cmd_time: .byte $01, $26        ; DOS target 1: GET_TIME

; ---------------------------------------------------------------------------
; The screen

; draw_all: the whole screen
draw_all:
        ldx #0                  ; white paper everywhere (reversed spaces)
:       lda #$A0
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
        lda ptr_en              ; (the pointer stays)
        sta VIC_SPREN
        lda full                ; full screen: the face alone
        beq :+
        jmp @face
:       ldx #0                  ; the title bar
        jsr row_at
        lda #COL_TITLE_ROM
        jsr fill_col
        ldy #39
        lda #'='+$80
:       sta (sp),y
        dey
        bpl :-
        lda #$A0                ; a space after the close box
        ldy #1
        sta (sp),y
        lda #CH_CLOSE
        dey
        sta (sp),y
        lda #COL_CLOSE          ; the close box's own colour
        sta COLRAM
        ldy #2
        lda #<txt_title
        ldx #>txt_title
        jsr put_txt
.ifdef FEEDBACK
        jsr fb_icon             ; the @ in the title bar's corner
.endif
        lda setm                ; %...%: set mode, or the alarm on
        ldy view
        cpy #V_ALARM
        bne :+
        lda al_on
:       sta onv
        ldx #HDR_ROW            ; the header: the tab's buttons
        jsr row_at
        jsr hdr_of
        lda hdr_lo,x
        pha
        lda hdr_hi,x
        tax
        pla
        ldy #0
        sty tabm
        jsr put_bar
        ldx #TAB_ROW            ; the tab bar: the one shown in cyan
        jsr row_at
        ldx #0
@tab:   stx cnt
        lda #COL_BTN
        cpx view
        bne :+
        lda #COL_SEL
:       ldy tab_seg,x
        ldx #TAB_W
:       sta (cp),y
        iny
        dex
        bne :-
        ldx cnt
        lda tb_lo,x
        pha
        ldy tab_col,x
        lda tb_hi,x
        tax
        pla
        inc tabm
        jsr put_bar
        ldx cnt
        inx
        cpx #4
        bcc @tab
        jsr draw_status
@face:  lda #$FF                ; all drawn at the next frame
        sta last_m
        sta last_s
        sta last_h
        jsr display
        lda analog
        beq :+
        jmp draw_face
:       lda #0                  ; the colon's places, both rows drawn
        sta colon
        jmp draw_colon

; draw_status: the status line: the clock's date and where the time
; comes from; the stopwatch's and the timer's state
draw_status:
        lda full
        jne @r
        ldx #STA_ROW
        jsr row_at
        jsr blank_row
        ldy #1
        lda view
        bne @nclk
        lda setm
        beq :+
        lda #<txt_set
        ldx #>txt_set
        jmp put_txt
:       lda ndate
        beq @cia
        ldx #0                  ; the date, then where it is from
:       lda date,x
        jsr scr_code
        sta (sp),y
        iny
        inx
        cpx ndate
        bcc :-
        iny
        lda #<txt_ult
        ldx #>txt_ult
        jmp put_txt
@cia:   lda #<txt_hz50
        ldx #>txt_hz50
        ldy PALNTS
        bne :+
        lda #<txt_hz60
        ldx #>txt_hz60
:       ldy #1
        jmp put_txt
@nclk:  cmp #V_WATCH
        bne @tim
        lda #<txt_wstop
        ldx #>txt_wstop
        ldy sw_run
        beq @put
        lda #<txt_wrun
        ldx #>txt_wrun
        bne @put
@tim:   cmp #V_ALARM
        bne :+
        jmp al_status
:       lda #<txt_alarm
        ldx #>txt_alarm
        ldy alarm
        cpy #R_TIMER
        beq @put
        lda #<txt_trun
        ldx #>txt_trun
        ldy tm_run
        bne @put
        lda #<txt_tstop
        ldx #>txt_tstop
@put:   ldy #1
        jmp put_txt
@r:     rts

; put_bar: the text A/X from column Y of the row at sp: ^ makes the next
; letter a key (light blue), * ... * and % ... % a toggle; the rest in
; buttons' grey, spaces white, or (tabm set) on the colours there
put_bar:
        sta ptr
        stx ptr+1
        sty bcol
        ldy #0
        sty mark
        sty litm
        sty lits
@n:     lda (ptr),y
        bne :+
        rts
:       iny
        cmp #'^'
        bne :+
        inc mark
        bne @n
:       cmp #'*'                ; *ANALOG*: a toggle, lit when on
        bne :+
        lda litm
        eor #1
        sta litm
        jmp @n
:       cmp #'%'                ; %SET%: the same, for set mode
        bne :+
        lda lits
        eor #1
        sta lits
        jmp @n
:       sty ty
        ldy bcol
        pha
        ldx #COL_KEY
        lda mark
        bne @col
        lda tabm
        bne @ch
        pla
        pha
        ldx #COL_PAPER
        cmp #' '
        beq @col
        ldx #COL_BTN
        lda litm                ; a toggle that is on (the analog face,
        and analog              ;  set mode)
        bne :+
        lda lits
        and onv
        beq @col
:       ldx #COL_ON
@col:   txa
        sta (cp),y
@ch:    pla
        jsr scr_code
        sta (sp),y
        inc bcol
        lda #0
        sta mark
        ldy ty
        jmp @n
@r:     rts

; draw_hm: the large pair (b1:b2: hours and minutes, or minutes and
; seconds)
draw_hm:
        lda b1
        jsr bin2bcd
        pha
        lsr a
        lsr a
        lsr a
        lsr a
        ldx #BIG_COL
        jsr big_digit
        pla
        and #$0F
        ldx #BIG_COL+7
        jsr big_digit
        lda b2
        jsr bin2bcd
        pha
        lsr a
        lsr a
        lsr a
        lsr a
        ldx #BIG_COL+17
        jsr big_digit
        pla
        and #$0F
        ldx #BIG_COL+24
        jmp big_digit

; big_digit: A (0-9) at column X, rows BIG_ROW..+9: the 3 x 5 font, each
; dot 2 x 2 cells; a dot is a plain space (the black ink), the rest
; reversed (the white paper)
big_digit:
        stx dcol
        asl a                   ; * 5
        asl a
        sta tmp
        lsr a
        lsr a
        clc
        adc tmp
        sta fidx
        lda #BIG_ROW
        sta drow
        lda #5
        sta cnt
@r:     ldx fidx
        lda font,x
        sta bits
        ldx drow
        jsr row_at
        jsr dots
        inc drow
        ldx drow
        jsr row_at
        jsr dots
        inc drow
        inc fidx
        dec cnt
        bne @r
        rts
; dots: the 3 dots of bits at column dcol of the row at sp, two cells each
dots:   lda bits                ; 3 dots, from bit 2
        asl a
        asl a
        asl a
        asl a
        asl a
        sta tmp
        ldy dcol
        ldx #3
:       asl tmp
        lda #$A0
        bcc :+
        lda #$20
:       sta (sp),y
        iny
        sta (sp),y
        iny
        dex
        bne :--
        rts

; draw_colon: the colon between HH and MM (colon: 1 shown, 0 not)
draw_colon:
        lda #BIG_ROW+2
        jsr @dot
        lda #BIG_ROW+6
@dot:   sta drow
        ldx drow
        jsr row_at
        jsr @two
        ldx drow
        inx
        jsr row_at
@two:   ldy #BIG_COL+14
        lda #$A0
        ldx colon
        beq :+
        lda #$20
:       sta (sp),y
        iny
        sta (sp),y
        rts

; draw_secs: the seconds, small (one cell a dot), or a point and the
; tenths (the stopwatch, the timer); the bar
draw_secs:
        lda view
        beq @sec
        cmp #V_ALARM
        bne :+
        jmp draw_alinfo
:
        lda #10                 ; "."
        ldx #SEC_COL
        jsr small_digit
        lda dT
        ldx #SEC_COL+7
        jsr small_digit
        jmp @bar
@sec:   lda dS
        jsr bin2bcd
        pha
        lsr a
        lsr a
        lsr a
        lsr a
        ldx #SEC_COL
        jsr small_digit
        pla
        and #$0F
        ldx #SEC_COL+7
        jsr small_digit
@bar:   ldx #BAR_ROW            ; the bar: a half cell a second
        jsr row_at
        lda dS
        sta tmp
        ldy #BAR_COL
@b:     lda tmp
        cmp #2
        bcc :+
        lda #$20                ; two seconds: a whole cell
        sta (sp),y
        dec tmp
        dec tmp
        iny
        bne @b
:       beq :+
        lda #$E1                ; one: its left half (reversed: the right
        .byte $2C               ;  half paper)
:       lda #$A0
        sta (sp),y
        iny
:       cpy #BAR_COL+30         ; the rest empty
        bcs :+
        lda #$A0
        sta (sp),y
        iny
        bne :-
:       rts

; small_digit: A (0-9) at column X, rows SEC_ROW..+4, one cell a dot, two
; cells wide
small_digit:
        stx dcol
        asl a
        asl a
        sta tmp
        lsr a
        lsr a
        clc
        adc tmp
        sta fidx
        lda #SEC_ROW
        sta drow
        lda #5
        sta cnt
:       ldx fidx
        lda font,x
        sta bits
        ldx drow
        jsr row_at
        jsr dots
        inc drow
        inc fidx
        dec cnt
        bne :-
        rts

; row_at: sp and cp at row X
row_at: lda row_lo,x
        sta sp
        sta cp
        lda row_hi,x
        sta sp+1
        clc
        adc #>(COLRAM-SCREEN)
        sta cp+1
        rts

; fill_col: the row at cp in colour A
fill_col:
        ldy #39
:       sta (cp),y
        dey
        bpl :-
        rts

; put_txt: the text A/X (0 ends it) at column Y of the row at sp, reversed
put_txt:
        sta ptr
        stx ptr+1
        sty tmp
        ldy #0
:       lda (ptr),y
        beq @r
        jsr scr_code
        sty tmp+1
        ldy tmp
        sta (sp),y
        inc tmp
        ldy tmp+1
        iny
        bne :-
@r:     ldy tmp
        rts

; scr_code: ASCII A as a reversed screen code (upper case, digits, signs)
scr_code:
        cmp #$40
        bcc :+
        and #$1F                ; @, A-Z
:       ora #$80
        rts

row_lo: .repeat 25, i
        .byte <(SCREEN + i * 40)
        .endrepeat
row_hi: .repeat 25, i
        .byte >(SCREEN + i * 40)
        .endrepeat

; the digits, 3 x 5 dots: a byte a row, the dots in bits 2-0
font:   .byte 7,5,5,5,7, 2,6,2,2,7, 7,1,7,4,7, 7,1,7,1,7, 5,5,7,1,1
        .byte 7,4,7,1,7, 7,4,7,5,7, 7,1,1,1,1, 7,5,7,5,7, 7,5,7,1,7
        .byte 0,0,0,0,2             ; 10: a point

txt_title: .byte "ALARM CLOCK  V", CLOCK_VERSION, " ", 0
txt_hz50:  .byte "THE CIA'S CLOCK, 50 HZ: S TO SET IT", 0
txt_hz60:  .byte "THE CIA'S CLOCK, 60 HZ: S TO SET IT", 0
txt_set:   .byte "SET: H HOUR+, M MINUTE+, Z :00, S DONE", 0
txt_ult:   .byte "FROM THE ULTIMATE'S CLOCK", 0
txt_wstop: .byte "STOPPED", 0
txt_wrun:  .byte "RUNNING", 0
txt_tstop: .byte "STOPPED: M A MINUTE MORE, S 10 SECONDS", 0
txt_trun:  .byte "RUNNING", 0
txt_alarm: .byte "TIME IS UP: A KEY STOPS IT", 0
txt_aon:   .byte "ALARM ON ", 0
txt_aoff:  .byte "ALARM OFF", 0
txt_snd:   .byte "SOUND: ", 0
txt_only:  .byte "IT RINGS ONLY WHILE ALARM CLOCK RUNS", 0
txt_ring:  .byte "WAKE UP! SPACE: SNOOZE 5 MIN, S: STOP", 0
txt_snz:   .byte "SNOOZING: AGAIN AT ", 0
txt_snext: .byte ": S NEXT SOUND, P PLAYS IT", 0
txt_nofile: .byte ": NO ALARMS.SN64, BUILT IN", 0
txt_load:  .byte "READING ALARMS.SN64", 0

; the header: each tab's buttons, only what it is used for (0.29: SET,
; SOUND, PLAY, ANALOG and QUIT in the pop-up menu, their keys as before);
; %SET% and %ON% toggles (lit when on); the clock's in set mode and the
; ringing alarm's last (hdr_of). (*...*: a toggle lit with the analog face)
hdr_c:     .byte 0
hdr_w:     .byte " ^ZERO", 0
hdr_t:     .byte " ^MIN+  ^SEC+  ^ZERO", 0
hdr_a:     .byte " ^HOUR+  ^MIN+  %^ON%", 0
hdr_cs:    .byte " ^HOUR+  ^MINUTE+  ^ZERO  %^SET%", 0
hdr_ar:    .byte " SNOO^ZE 5 MIN  ^STOP", 0
hdr_lo:    .byte <hdr_c, <hdr_w, <hdr_t, <hdr_a, <hdr_cs, <hdr_ar
hdr_hi:    .byte >hdr_c, >hdr_w, >hdr_t, >hdr_a, >hdr_cs, >hdr_ar

; hdr_of: X = the header shown: the tab's, the clock's in set mode, the
; alarm's while it rings
hdr_of: ldx view
        bne :+
        lda setm
        beq @r
        ldx #4
@r:     rts
:       cpx #V_ALARM
        bne @r
        lda alarm
        cmp #R_ALARM
        bne @r
        ldx #5
        rts

; the tab bar: four tabs 9 wide (one white cell between), the name in
; the middle
TAB_W = 9
tab_t0:    .byte "^CLOCK", 0
tab_t1:    .byte "STOP^WATCH", 0
tab_t2:    .byte "^TIMER", 0
tab_t3:    .byte "A^LARM", 0
tb_lo:     .byte <tab_t0, <tab_t1, <tab_t2, <tab_t3
tb_hi:     .byte >tab_t0, >tab_t1, >tab_t2, >tab_t3
tab_seg:   .byte 1, 11, 21, 31
tab_col:   .byte 3, 11, 23, 33

; ---------------------------------------------------------------------------
; The alarm's screen

; draw_alinfo: the alarm's tab, digital: on or off, the sound, the rule
draw_alinfo:
        ldx #SEC_ROW+1
        jsr row_at
        lda #<txt_aoff
        ldx #>txt_aoff
        ldy al_on
        beq :+
        lda #<txt_aon
        ldx #>txt_aon
:       ldy #15
        jsr put_txt
        ldx #SEC_ROW+3
        jsr row_at
        jsr blank_row
        jsr get_name
        lda #<txt_snd
        ldx #>txt_snd
        ldy #12
        jsr put_txt
        lda #<nm_buf
        ldx #>nm_buf
        jsr put_txt
        ldx #BAR_ROW
        jsr row_at
        lda #<txt_only
        ldx #>txt_only
        ldy #2
        jmp put_txt

; al_status: the alarm's tab's status line (the row at sp, blank):
; ringing, snoozing, or the sound
al_status:
        lda alarm
        cmp #R_ALARM
        bne :+
        lda #<txt_ring
        ldx #>txt_ring
        ldy #1
        jmp put_txt
:       lda snz
        beq :+
        lda #<txt_snz
        ldx #>txt_snz
        ldy #1
        jsr put_txt
        lda sn_h
        jsr put2
        lda #':'
        jsr put1
        lda sn_m
        jmp put2
:       jsr get_name
        lda #<nm_buf
        ldx #>nm_buf
        ldy #1
        jsr put_txt
        lda tbl_ok
        bmi @sn
        lda tbl_tried           ; (not read yet: nothing said)
        beq @sn
        lda #<txt_nofile
        ldx #>txt_nofile
        jmp put_txt
@sn:    lda #<txt_snext
        ldx #>txt_snext
        jmp put_txt

; get_name: the sound chosen's name into nm_buf (its spaces at the end
; left out, a 0 after it)
get_name:
        ldx al_snd
        lda s_row,x
        sta tmp
        lda #0
        sta tmp+1
        asl tmp                 ; * 8
        rol tmp+1
        asl tmp
        rol tmp+1
        asl tmp
        rol tmp+1
        lda tmp
        clc
        adc nm_lo
        sta ptr
        lda tmp+1
        adc nm_hi
        sta ptr+1
        ldy #7
:       lda (ptr),y
        sta nm_buf,y
        dey
        bpl :-
        ldy #8
:       lda nm_buf-1,y
        cmp #' '
        bne :+
        dey
        bne :-
:       lda #0
        sta nm_buf,y
        rts

; blank_row: the row at sp blank (white paper)
blank_row:
        ldy #39
        lda #$A0
:       sta (sp),y
        dey
        bpl :-
        rts

; ---------------------------------------------------------------------------
; The sounds: ALARMS.SN64, or the built-in beep

; tbl_builtin: the built-in table: one sound, BEEP
tbl_builtin:
        lda #<beep_tab
        sta tab_lo
        lda #>beep_tab
        sta tab_hi
        lda #<beep_name
        sta nm_lo
        lda #>beep_name
        sta nm_hi
        lda #1
        sta s_cnt
        lda #0
        sta s_row
        sta al_snd
        sta tbl_ok
        rts

; tbl_load: ALARMS.SN64 read from the drive (a USR file, docs/FILES.md)
; to TBL_BUF, byte by byte, at most TBL_MAX; taken when it is a table of
; 1-TBL_ROWS rows, whole: its sounds are the rows no row chains to (at
; most NSOUNDS). Else the built-in beep stays.
tbl_load:
        ldx #STA_ROW
        jsr row_at
        jsr blank_row
        lda #<txt_load
        ldx #>txt_load
        ldy #1
        jsr put_txt
        lda #<TBL_BUF
        sta ptr
        lda #>TBL_BUF
        sta ptr+1
        lda #tbl_fname_n
        ldx #<tbl_fname
        ldy #>tbl_fname
        jsr SETNAM
        lda #LF_TBL
        ldx drive
        ldy #2
        jsr SETLFS
        jsr OPEN
        bcs @cl
        ldx #LF_TBL
        jsr CHKIN
        bcs @cl
@rd:    jsr CHRIN
        ldy #0
        sta (ptr),y
        inc ptr
        bne :+
        inc ptr+1
:       jsr READST              ; the end, or an error (not there)
        bne @cl
        lda ptr+1
        cmp #>(TBL_BUF+TBL_MAX)
        bcc @rd
@cl:    jsr CLRCHN
        lda #LF_TBL
        jsr CLOSE
        jsr drv_status          ; (the drive's light off)
        lda TBL_BUF+2           ; "SFX", format 1, 1-TBL_ROWS rows
        cmp #'S'
        jne @bad
        lda TBL_BUF+3
        cmp #'F'
        jne @bad
        lda TBL_BUF+4
        cmp #'X'
        jne @bad
        lda TBL_BUF+5
        cmp #1
        jne @bad
        ldx TBL_BUF+6
        stx tbl_n
        jeq @bad
        cpx #TBL_ROWS+1
        jcs @bad
        lda #<(TBL_BUF+7)       ; the names after the rows (nm_lo), the
        sta tmp                 ;  end after the names (tmp)
        lda #>(TBL_BUF+7)
        sta tmp+1
:       lda tmp
        clc
        adc #12
        sta tmp
        bcc :+
        inc tmp+1
:       dex
        bne :--
        lda tmp
        sta nm_lo
        lda tmp+1
        sta nm_hi
        ldx tbl_n
:       lda tmp
        clc
        adc #8
        sta tmp
        bcc :+
        inc tmp+1
:       dex
        bne :--
        lda ptr                 ; all of it read?
        cmp tmp
        lda ptr+1
        sbc tmp+1
        jcc @bad
        lda #0                  ; the sounds: the rows no row chains to
        sta s_cnt
        sta tbl_i
@si:    lda #<(TBL_BUF+7+11)
        sta ptr
        lda #>(TBL_BUF+7+11)
        sta ptr+1
        ldx tbl_n
        ldy #0
@sj:    lda (ptr),y
        cmp tbl_i
        beq @chd
        lda ptr
        clc
        adc #12
        sta ptr
        bcc :+
        inc ptr+1
:       dex
        bne @sj
        ldx s_cnt
        cpx #NSOUNDS
        bcs @chd
        lda tbl_i
        sta s_row,x
        inc s_cnt
@chd:   inc tbl_i
        lda tbl_i
        cmp tbl_n
        bcc @si
        lda s_cnt
        jeq @bad
        lda #<(TBL_BUF+7)
        sta tab_lo
        lda #>(TBL_BUF+7)
        sta tab_hi
        lda #0
        sta al_snd
        lda #$80
        sta tbl_ok
        rts
@bad:   jmp tbl_builtin

; drv_status: the drive's status read (and let go), so its light stops
drv_status:
        lda #0
        jsr SETNAM
        lda #LF_CMD
        ldx drive
        ldy #15
        jsr SETLFS
        jsr OPEN
        bcs @c
        ldx #LF_CMD
        jsr CHKIN
        bcs @c
:       jsr CHRIN
        cmp #KEY_RETURN
        beq @c
        jsr READST
        beq :-
@c:     jsr CLRCHN
        lda #LF_CMD
        jmp CLOSE

tbl_fname: .byte "ALARMS.SN64,U"
tbl_fname_n = * - tbl_fname

; the built-in sound: two beeps at 2 kHz, a triangle re-gated every 15
; frames, each dying in 0.2 s (as the timer's beep before 0.27)
beep_tab:  .byte 0, $10, $D0, $84, $00, $00, 30, $06, $00, $00, $8F, $FF
beep_name: .byte "BEEP    "

; snd_init: the driver ready, silent (NTSC: a frame in six left out)
snd_init:
        lda PALNTS
        eor #1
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

; the driver (src/sound.s, its small form) and what it needs
SND_CORE = 1
SND_SMALL = 1
SND_IN_CODE = 1
fx_tab  = beep_tab              ; (tab_lo, tab_hi: the table now)
idea_tab = beep_tab
        .include "sound.s"
        .segment "CODE"

; ---------------------------------------------------------------------------
; The analog face

; draw_face: the numbers round the circle, the sprites set up (shown by
; face_tick, at their places)
draw_face:
        ldx #0                  ; the numbers 1-12
@n:     stx cnt
        lda num_row,x
        tax
        jsr row_at
        ldx cnt
        ldy num_col,x
        inx                     ; the number
        txa
        cmp #10
        bcc :+
        pha
        lda #'1'
        jsr scr_code
        sta (sp),y
        iny
        pla
        sec
        sbc #10
:       ora #'0'
        jsr scr_code
        sta (sp),y
        ldx cnt
        inx
        cpx #12
        bcc @n
        lda view                ; the date under the middle (the clock)
        bne @spr
        lda ndate
        beq @spr
        ldx #CTR_ROW+2
        jsr row_at
        lda ndate
        lsr a
        eor #$FF
        sec
        adc #20
        tay
        ldx #0
:       lda date,x
        jsr scr_code
        sta (sp),y
        iny
        inx
        cpx ndate
        bcc :-
@spr:   ldx #3*64-1             ; the sprites' shapes
:       lda spr_hour,x
        sta FACE_SPR,x
        dex
        cpx #$FF
        bne :-
        lda #FACE_SPR/64 + 2    ; the second's ring, the smallest
        sta SPRPTR+SPR_SEC
        lda #FACE_SPR/64        ; the hour's, round its number
        sta SPRPTR+SPR_HOUR
        lda #FACE_SPR/64 + 1    ; the minute's
        sta SPRPTR+SPR_MIN
        lda #COL_SECS
        sta VIC_SP0COL+SPR_SEC
        lda #COL_HOURS
        sta VIC_SP0COL+SPR_HOUR
        lda #COL_MINS
        sta VIC_SP0COL+SPR_MIN
        lda #0
        sta VIC_SPXEXP
        sta VIC_SPYEXP
        sta VIC_SPMC
        sta VIC_SPPRI           ; in front of the text: rings, the
        rts                     ;  number shows inside

; face_tick: every frame, the sprites to where they are now, between two
; of the 60 places (the dot by tenths of a second, the rings by seconds);
; at a new second, the time in the middle
face_tick:
        lda #INNER              ; the second's and the minute's: inside
        sta trk
        ldx dT                  ; the second's
        lda f_tenth,x
        sta frac
        lda dS
        ldx #SPR_SEC
        jsr set_spr
        ldx dS                  ; the minute's
        lda f_sec,x
        sta frac
        lda dM
        cmp #60                 ; (the stopwatch's past an hour: round
        bcc :+                  ;  again)
        sbc #60
:       ldx #SPR_MIN
        jsr set_spr
        lda #(1<<SPR_SEC) | (1<<SPR_MIN)
        ldx view                ; the hour's: the clock's and the alarm's
        beq :+
        cpx #V_ALARM
        bne @on
:
        lda dH                  ; 5 places an hour, one more each 12
        cmp #12                 ;  minutes, and the way to the next by
        bcc :+                  ;  the minutes and seconds past
        sbc #12
:       sta tmp
        asl a
        asl a
        adc tmp
        sta tmp
        lda dM
        ldx #0
:       cmp #12
        bcc :+
        sbc #12
        inx
        bne :-
:       tay                     ; (the minutes past: 0-11)
        lda f_hmin,y
        ldy dS
        clc
        adc f_hsec,y
        sta frac
        lda #0                  ; on the numbers
        sta trk
        txa
        clc
        adc tmp
        ldx #SPR_HOUR
        jsr set_spr
        lda #(1<<SPR_SEC) | (1<<SPR_HOUR) | (1<<SPR_MIN)
@on:    ora ptr_en          ; (the pointer, when the mouse is used)
        sta VIC_SPREN
        ldx #CTR_ROW            ; in the middle: HH:MM:SS, or MM:SS.T
        jsr row_at
        ldy #CTR_COL
        lda view
        beq :+
        cmp #V_ALARM
        bne @mst
:
        lda dS                  ;  (at a new second)
        cmp last_s
        bne :+
        rts
:       sta last_s
        lda dH
        jsr put2
        lda #':'
        jsr put1
        lda dM
        jsr put2
        lda #':'
        jsr put1
        lda dS
        jmp put2
@mst:   lda dT                  ;  (at a new tenth)
        cmp last_s
        bne :+
        rts
:       sta last_s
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

; put2: A (0-99) as two digits at column Y of the row at sp, Y past them
put2:   jsr bin2bcd
        pha
        lsr a
        lsr a
        lsr a
        lsr a
        ora #'0'
        jsr put1
        pla
        and #$0F
        ora #'0'
put1:   jsr scr_code
        sta (sp),y
        iny
        rts

; set_spr: sprite X's centre at the place A (0-59) round the track trk
; (0 the numbers', INNER the inner one), and frac/256 of the way to the
; next (a straight line: at 6 degrees apart it is within a tenth of a
; pixel of the circle)
set_spr:
        stx sn
        tay
        iny
        cpy #60
        bcc :+
        ldy #0
:       clc
        adc trk
        sta pi
        tya
        clc
        adc trk
        tay
        sty pj
        lda pl_xlo,y            ; X: the way to the next, then the
        ldy pi                  ;  centre less half the width and the
        sec                     ;  24 pixels left of the screen
        sbc pl_xlo,y
        jsr part
        ldx #0                  ; (signed)
        ora #0
        bpl :+
        dex
:       clc
        adc pl_xlo,y
        sta tmp
        txa
        adc pl_xhi,y
        sta tmp+1
        ldx sn
        lda tmp
        clc
        adc spr_offx,x
        sta tmp
        bcc :+
        inc tmp+1
:       ldy pj                  ; Y: the same
        lda pl_y,y
        ldy pi
        sec
        sbc pl_y,y
        jsr part
        clc
        adc pl_y,y
        ldx sn
        clc
        adc spr_offy,x
        pha
        txa
        asl a
        tax
        pla
        sta VIC_SP0Y,x
        lda tmp
        sta VIC_SP0X,x
        ldx sn
        lda VIC_SPXMSB
        and spr_nbit,x
        ldy tmp+1
        beq :+
        ora spr_bit,x
:       sta VIC_SPXMSB
        rts

; part: A (a step, -128..127) times frac / 256, signed (Y kept)
part:   cmp #$80
        bcc mulf
        eor #$FF                ; negative: the same for -A, then negated
        adc #0                  ; (carry set: + 1)
        jsr mulf
        eor #$FF
        clc
        adc #1
        rts
; mulf: A (0-255) times frac, / 256
mulf:   sta ma
        lda #0
        ldx #8
@l:     lsr ma
        bcc :+
        clc
        adc frac
:       ror a
        ror plo
        dex
        bne @l
        rts

spr_offx: .byte 12, 12, 12      ; 24 - half the width
spr_offy: .byte 40, 40, 40      ; 50 - half the height
spr_bit:  .byte 1, 2, 4
spr_nbit: .byte $FE, $FD, $FB

        .include "clockface.inc"

        .include "uci.inc"

        .segment "CODE"
        .include "ports.inc"
PU_REDRAW = draw_all            ; (nothing saved: the time is drawn while
PU_MODE = PU_HYBRID             ;  it is open, the menu again over it)
        .include "popup.inc"
        .segment "CODE"

; ---------------------------------------------------------------------------
; The pop-up menu (0.29; the user: "hide top buttons which are not
; important and put them on the right mouse button menu"): the right
; button, at the pointer; SHIFT + RETURN, under the header, its first item
; lit. The tab's items: SET THE TIME (the clock), NEXT SOUND and PLAY
; SOUND (the alarm), then ANALOG FACE (DIGITAL FACE when analog), FULL
; SCREEN, QUIT; each with its key, which does the same. Carry clear: A the
; key of the item chosen; set: nothing.

menu_ptr:
        lda #MB_RIGHT
        sta pu_btn
        jsr mn_make
        ldy #$FF
        jsr popup_ptr
        jmp mn_done
menu_key:
        lda #0
        sta pu_btn
        lda #HDR_ROW+1
        sta pu_r
        lda #1
        sta pu_c
        jsr mn_make
        ldy #0
        jsr popup
mn_done:
        php                     ; (the buttons as they are now: no click
        tax                     ;  nor a menu again from the same press)
        lda in_p1
        and #MB_LEFT
        sta mb_prev
        lda in_p1
        and #MB_RIGHT
        sta rb_prev
        txa
        plp
        bcc @ch
        lda pu_why              ; the right button outside it: a new one
        cmp #PU_OUT             ;  there
        bne @no
        lda rb_prev
        bne menu_ptr
@no:    sec
        rts
@ch:    tax
        lda mn_act,x
        clc
        rts

; mn_make: the tab's menu into mn_buf (N, W, the items), their keys in
; mn_act; A/X mn_buf
mn_make:
        ldx view
        ldy mn_vofs,x
        lda #0
        sta mn_n
        lda #2
        sta mn_d
@it:    lda mn_ids,y
        bmi @end
        sty mn_y
        tay
        lda mn_keys,y
        ldx mn_n
        sta mn_act,x
        cpy #I_FACE             ; analog: DIGITAL FACE
        bne :+
        lda analog
        beq :+
        ldy #I_DIGI
:       tya                     ; its text: 16 codes
        asl a
        asl a
        asl a
        asl a
        tay
        ldx mn_d
        lda #16
        sta mn_c
:       lda mn_str,y
        sta mn_buf,x
        inx
        iny
        dec mn_c
        bne :-
        lda #0
        sta mn_buf,x
        inx
        stx mn_d
        inc mn_n
        ldy mn_y
        iny
        bne @it
@end:   lda mn_n
        sta mn_buf
        lda #17
        sta mn_buf+1
        lda #<mn_buf
        ldx #>mn_buf
        rts

; pu_tick: a frame while the menu is open: the time goes on (drawn), the
; pointer follows the mouse, the menu drawn again over what changed; the
; buttons (port 1's lines) read as keys by the KERNAL's scan: none
pu_tick:
        lda TIME+2
:       cmp TIME+2
        beq :-
        jsr frame
        jsr mouse_mv
        lda in_p1
        and #MB_LEFT|MB_RIGHT
        beq :+
        lda #0
        sta NDX
:       jmp pu_draw

I_SET   = 0                     ; the items
I_FACE  = 1
I_FULL  = 2
I_SOUND = 3
I_PLAY  = 4
I_QUIT  = 5
I_DIGI  = 6                     ; (I_FACE's text with the analog face)
mn_keys: .byte 'S', 'A', KEY_CBM_F, 'S', 'P', 'Q'
mn_ids:  .byte I_SET, I_FACE, I_FULL, I_QUIT, $FF          ; the clock
         .byte I_FACE, I_FULL, I_QUIT, $FF                 ; the stopwatch, the timer
         .byte I_SOUND, I_PLAY, I_FACE, I_FULL, I_QUIT, $FF ; the alarm
mn_vofs: .byte 0, 5, 5, 9
MN_MAX  = 5

; rtext: ASCII as reversed screen codes (scr_code's, when built)
.macro rtext s
        .assert .strlen(s) = 16, error, "rtext: 16 characters"
        .repeat .strlen(s), i
          .if .strat(s, i) >= $40
            .byte (.strat(s, i) & $1F) | $80
          .else
            .byte .strat(s, i) | $80
          .endif
        .endrep
.endmacro
mn_str:  rtext "SET THE TIME   S"
         rtext "ANALOG FACE    A"
         rtext "FULL SCREEN  C=F"
         rtext "NEXT SOUND     S"
         rtext "PLAY SOUND     P"
         rtext "QUIT           Q"
         rtext "DIGITAL FACE   A"
.ifdef FEEDBACK                 ; the feedback line (common/feedback.inc)
.define FB_ID "ALARM CLOCK V", CLOCK_VERSION
        .include "feedback.inc"
.endif

        .segment "BSS"
ptr_en:  .res 1                 ; the pointer's sprite bit, when shown
mb_prev: .res 1                 ; the left button, as last seen
rb_prev: .res 1                 ; the right one
mn_n:    .res 1                 ; mn_make: the items, where, the next id
mn_d:    .res 1
mn_y:    .res 1
mn_c:    .res 1
mn_act:  .res MN_MAX            ; each item's key
mn_buf:  .res 2 + MN_MAX*17     ; the menu (popup.inc's form)
mk_key:  .res 1                 ; (mouse: the button's key)
pc_t:    .res 1                 ; (ports.inc)
pc_w:    .res 1
hours:   .res 1
mins:    .res 1
secs:    .res 1
tenths:  .res 1
th:      .res 1
last_h:  .res 1
last_m:  .res 1
last_s:  .res 1
colon:   .res 1
tmp:     .res 3
dcol:    .res 1
drow:    .res 1
fidx:    .res 1
bits:    .res 1
cnt:     .res 1
ndate:   .res 1
litm:    .res 1                  ; put_bar: in a toggle (*...*)
lits:    .res 1                  ; put_bar: in set mode's toggle (%...%)
setm:    .res 1                  ; the clock in set mode (1)
analog:  .res 1                  ; the face: 1 analog, 0 digital
full:    .res 1                  ; 1: full screen
sn:      .res 1
pi:      .res 1                  ; set_spr: the place, the next one
pj:      .res 1
frac:    .res 1
trk:     .res 1                  ; the track: 0, or INNER
view:    .res 1                  ; the tab: V_CLOCK, V_WATCH, V_TIMER
dH:      .res 1                  ; what the tab shows (display)
dM:      .res 1
dS:      .res 1
dT:      .res 1
b1:      .res 1                  ; the large pair
b2:      .res 1
last_t:  .res 1                  ; the TOD's tenths when last seen
tabm:    .res 1                  ; put_bar: on the colours there
bcol:    .res 1
mark:    .res 1

ty:      .res 1
alarm_s: .res 1                  ; the alarm's seconds so far
cnt_start:                       ; (cleared at the start)
sw_m:    .res 1                  ; the stopwatch: minutes, seconds, tenths
sw_s:    .res 1
sw_t:    .res 1
sw_run:  .res 1                  ;  1: running
tm_m:    .res 1                  ; the timer: the same, in the same order
tm_s:    .res 1
tm_t:    .res 1
tm_run:  .res 1
alarm:   .res 1                  ; 1: the timer's alarm sounds
cnt_end:                  ; the way from one to the next, of 256
ma:      .res 1                  ; mulf
plo:     .res 1
date:    .res 16
drive:   .res 1                  ; the drive it came from
al_h:    .res 1                  ; the alarm: its hour, minute,
al_m:    .res 1
al_on:   .res 1                  ;  1 on,
al_snd:  .res 1                  ;  its sound (of s_row)
snz:     .res 1                  ; 1: snoozing, till sn_h:sn_m
sn_h:    .res 1
sn_m:    .res 1
fired:   .res 1                  ; 1: rung (or set) in this minute
last_am: .res 1                  ; the minute last checked
last_ah: .res 1
gap:     .res 1                  ; ringing: tenths till the sound again
onv:     .res 1                  ; put_bar: %...% lit
tbl_tried: .res 1                ; 1: ALARMS.SN64 read (or tried)
tbl_ok:  .res 1                  ; $80: it is the table
tbl_n:   .res 1                  ; its rows
tbl_i:   .res 1
s_cnt:   .res 1                  ; the sounds: how many, their rows
s_row:   .res NSOUNDS
nm_lo:   .res 1                  ; the names' address
nm_hi:   .res 1
nm_buf:  .res 9
six:     .res 1                  ; (snd_tick: NTSC's frames)
ntsc:    .res 1                  ; the sound driver's state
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
