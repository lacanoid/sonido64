; ===========================================================================
; network - a network utility, as the old Mac's Network Utility (and
; GNOME's), through the Ultimate's command interface (docs/NETWORK.md)
;
;   NETWORK               from a shell or BASIC; no arguments
;
; Six tabs (the tab bar, docs/GUI.md): INFO (the Ultimate's interfaces:
; MAC, IP, netmask, gateway), LOOKUP (a name to its addresses, an
; address to its name: our own DNS question over UDP to a server the
; user names), PING (TCP connect times to a port: the Ultimate has no
; ICMP), SCAN (TCP connects to a range of ports of one host, only when
; started, with STOP), FINGER (port 79) and WHOIS (port 43). The results
; are lines in a list with a scroll bar. Traceroute and netstat are not
; possible through the command interface (no raw sockets, no TTL, no
; socket list): INFO says so.
;
; Keys: C= + I L P S F W the tabs; CRSR up/down the field; typing, CRSR
; left/right, HOME, DEL edit it; RETURN runs the tab; RUN/STOP stops a
; run, else quits; CLR clears the results; F5/F7 scroll a page; SHIFT +
; RETURN or the right button the menu; C= + Q or the close box quit.
;
; Built with NET_FAKE (build/networkfake.prg, not on the disk): a fake
; Ultimate in the program (cmds/network_fake.inc) answers its commands
; with made-up replies, so each tab's code runs in VICE.
; ===========================================================================

        .include "sys.inc"
        .import __BSS_RUN__, __BSS_SIZE__
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 0                 ; chars14_mac (docs/FONT.md), the mac64 look
        .include "font.inc"     ; (fcode; glyphs.inc)
UCI_BUF = 255                   ; (uci.inc: a socket's read, 250 bytes)

.define NET_VERSION "0.02"

SCREEN  = $0400
COLRAM  = $D800
VIC_CTRL1  = $D011
VIC_RASTER = $D012
VIC_MEMSETUP = $D018
VIC_IRR    = $D019
VIC_IMR    = $D01A
VIC_BORDER = $D020
VIC_BG0    = $D021
CIA1_PRA   = $DC00              ; (ports.inc: CIA1_PRB)
CIA1_ICR   = $DC0D
CIA2_TALO  = $DD04              ; CIA 2's timers: a millisecond clock
CIA2_TAHI  = $DD05              ;  (timer A counts the cycles of a
CIA2_TBLO  = $DD06              ;  millisecond, timer B its underflows)
CIA2_TBHI  = $DD07
CIA2_CRA   = $DD0E
CIA2_CRB   = $DD0F
SPR_DATA   = $27C0              ; the pointer's sprite (ports.inc)
CH_BLOCK   = $A0                ; a paper cell
IRQ_LINE   = 251                ; below the text (PAL and NTSC)

KEY_RETURN = $0D
KEY_MENU   = $8D                ; SHIFT + RETURN: the menu
KEY_STOP   = $03
KEY_LEFT   = $9D
KEY_RIGHT  = $1D
KEY_UP     = $91
KEY_DOWN   = $11
KEY_CLR    = $93
KEY_F5     = $87
KEY_F7     = $88
KEY_CBM_Q  = $AB                ; C= + Q, as GETIN gives it
KEY_CLOSE  = $FF                ; (the close box, the menu's QUIT)
KEY_RMENU  = $FE                ; (the right button: the menu at the pointer)

BAR_ROW  = 1                    ; the header: the tab's buttons
FLD_ROW  = 2                    ; the fields, rows 2 and 3
NOTE_ROW = 4                    ; what the tab does, in a line
LOG_ROW  = 5                    ; the results, rows 5-22
LOG_ROWS = 18
SB_COL   = 39                   ; their scroll bar
TAB_ROW  = 23                   ; the tab bar
STA_ROW  = 24                   ; the status line
NTABS    = 6
T_INFO   = 0
T_LOOKUP = 1
T_PING   = 2
T_SCAN   = 3
T_FINGER = 4
T_WHOIS  = 5

; the results: lines of a colour and 38 codes, a ring of LOG_MAX
LOG_BASE = $6000
LOG_W    = 39
LOG_MAX  = 400                  ; to $9CF0
LOG_TXT  = 38

; the fields
F_HOST   = 0
F_DNS    = 1
F_PORT   = 2
F_TRIES  = 3
F_FROM   = 4
F_TO     = 5
F_USER   = 6
F_QUERY  = 7
F_SERVER = 8
NFIELDS  = 9
FLD_LEN  = 32                   ; a field's buffer

        .segment "ZEROPAGE"     ; $22-$29
cp:     .res 2                  ; a text
dp:     .res 2                  ; the screen
ep:     .res 2                  ;  and its colour RAM
lp:     .res 2                  ; a result's line

        .segment "ZPX": zeropage ; $57-$66
ptr:    .res 2                  ; (uci.inc)
pu_zp:  .res 6                  ; (popup.inc)
PU_ZP = pu_zp
sp:     .res 2                  ; a second pointer
xp:     .res 2
.ifdef NET_FAKE
fk_p:   .res 2                  ; (network_fake.inc)
.endif

        .segment "LOADADDR"
        .word $0801

        .include "network.r64.inc"      ; (its resource lines: an app, NETWORK.R64)
        .segment "EXEHDR"               ; 10 SYS ..., then the letters
        prog_info "+PNCEIDGKJ #TE"

        .segment "CODE"

start:  lda #<__BSS_RUN__       ; the variables 0
        sta cp
        lda #>__BSS_RUN__
        sta cp+1
        ldx #>__BSS_SIZE__+1
        ldy #0
        tya
:       sta (cp),y
        iny
        bne :-
        inc cp+1
        dex
        bne :-
        jsr sys_init            ; (app.inc: the machine kept)
        lda #$80                ; SHIFT + C= does not switch the font
        sta MODE
        lda #0
        sta NDX
        sta VIC_SPREN
        sta pu_hook+1           ; (popup.inc: no hook)
        lda #FONT_MEM
        sta VIC_MEMSETUP
        lda #COL_INK
        sta VIC_BG0
        lda #COL_FRAME
        sta VIC_BORDER
        lda #40
        sta clip
        lda #50                 ; frames a second
        ldx PALNTS
        bne :+
        lda #60
:       sta fps
        jsr irq_on
        lda frame
:       cmp frame
        beq :-
        jsr mouse_init
        jsr fields_init
        jsr draw_screen
        lda #<txt_asking
        ldy #>txt_asking
        jsr msg
        jsr net_detect          ; the Ultimate and its network target
        jsr do_info             ; (asks the Ultimate only: no traffic)

; the main loop, once a frame: the mouse, the keys
loop:   jsr wait_frame
        jsr ui_frame
        bcc :+
        jsr do_key
        jmp loop
:       jsr GETIN
.ifdef FEEDBACK
        jsr fb_key              ; C= + B, a click on the @: feedback
.endif
        beq loop
        jsr do_key
        jmp loop

; do_key: the key A
do_key: ldx #NKEYS-1
:       cmp keys,x
        beq @do
        dex
        bpl :-
        jmp fld_key             ; else the field's
@do:    txa
        asl a
        tax
        lda key_acts+1,x
        pha
        lda key_acts,x
        pha
        rts

keys:   .byte $A2, $B6, $AF, $AE, $BB, $B3   ; C= + I L P S F W
        .byte KEY_RETURN, KEY_STOP, KEY_CLR, KEY_UP, KEY_DOWN
        .byte KEY_F5, KEY_F7, KEY_MENU, KEY_RMENU, KEY_CBM_Q, KEY_CLOSE
NKEYS = * - keys
key_acts:
        .word k_tab0-1, k_tab1-1, k_tab2-1, k_tab3-1, k_tab4-1, k_tab5-1
        .word k_run-1, quit-1, k_clear-1, fld_prev-1, fld_next-1
        .word k_pgup-1, k_pgdn-1, menu_key-1, menu_ptr-1, quit-1, quit-1

k_tab0: ldx #0
        .byte $2C
k_tab1: ldx #1
        .byte $2C
k_tab2: ldx #2
        .byte $2C
k_tab3: ldx #3
        .byte $2C
k_tab4: ldx #4
        .byte $2C
k_tab5: ldx #5
go_tab: cpx tab
        beq @r
        txa
        pha
        jsr fld_save
        pla
        sta tab
        jsr fld_focus           ; the tab's field, as it was left
        jsr draw_tabs
        jsr draw_head
        jsr status_back
@r:     rts

k_clear:
        jsr log_clear
        jmp draw_log
k_pgup: lda #<(-(LOG_ROWS-1))
        ldx #>(-(LOG_ROWS-1))
        jmp log_scroll
k_pgdn: lda #LOG_ROWS-1
        ldx #0
        jmp log_scroll

; k_run: RETURN: the tab's work
k_run:  jsr fld_save
        lda tab
        beq @go                 ; (INFO says why itself)
        lda net_ok
        bne @go
        lda #<txt_needs
        ldy #>txt_needs
        jsr msg
        lda #<txt_needs
        ldy #>txt_needs
        jsr out_line
        jmp draw_log
@go:    lda #0
        sta stop_req
        lda #1
        sta running
        jsr draw_head           ; (STOP lit)
        jsr busy_on
        lda tab
        asl a
        tax
        lda run_acts+1,x
        pha
        lda run_acts,x
        pha
        rts                     ; (each returns to run_end)
run_acts:
        .word run_info-1, do_lookup-1, do_ping-1, do_scan-1, do_finger-1, do_whois-1
run_info:
        jsr do_info
run_end:
        jsr out_flush
        jsr status_back
        lda #0
        sta running
        jsr busy_off
        jsr draw_head
        jmp draw_log

quit:   lda running                ; (a run: RUN/STOP stops it first)
        beq :+
        lda #1
        sta stop_req
        rts
:       jmp sys_quit

; ---------------------------------------------------------------------------
; Frames: the IRQ counts them (as SYSINFO's)

wait_frame:
        lda frame
:       cmp frame
        beq :-
        sta seen
        rts

irq_on: sei
        lda #$7F                ; CIA 1's timer IRQ off: the raster drives
        sta CIA1_ICR            ;  the keyboard scan and the clock
        lda CIA1_ICR
        lda #<irq
        sta CINV
        lda #>irq
        sta CINV+1
        lda #IRQ_LINE
        sta VIC_RASTER
        lda VIC_CTRL1
        and #$7F
        sta VIC_CTRL1
        lda #1
        sta VIC_IMR
        sta VIC_IRR
        cli
        rts

irq:    lda #1
        sta VIC_IRR             ; acknowledged
        inc frame
        jsr UDTIM               ; the clock (and the STOP flag)
        lda #$FF                ; anything pressed in port 1 (the mouse's
        sta CIA1_PRA            ;  buttons, a joystick)? It would read as
        lda CIA1_PRB            ;  keys: no keyboard scan this frame
        cmp #$FF
        bne :+
        jsr SCNKEY
:       lda #$7F                ; port 1 for the POT registers
        sta CIA1_PRA
        lda CIA1_ICR
        pla                     ; as the KERNAL's IRQ ends
        tay
        pla
        tax
        pla
        rti

; ---------------------------------------------------------------------------
; The mouse, once a frame: the pointer moved; carry set and A a key when
; something was clicked (a button's key, a tab's, KEY_CLOSE, KEY_RMENU);
; the scroll bar and the fields are done here

mouse_mv:
        jsr read_ports
        jsr joy_keys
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
@still: rts

ui_frame:
        jsr mouse_mv
        lda running                ; (running: the pointer's cloud turns)
        beq :+
        jsr busy_tick
:       jsr wheel_poll          ; the wheel: lines
        lda wheel
        beq @btn
        ldx #0
        cmp #$80
        bcc :+
        dex
:       jsr log_scroll
@btn:   lda mouse_on
        bne :+
        clc
        rts
:       lda in_p1               ; the right button pressed: the menu
        and #MB_RIGHT
        tax
        eor rb_prev
        stx rb_prev
        beq @lb
        txa
        beq @lb
        lda running
        bne @lb
        jsr mouse_cell
        lda #KEY_RMENU
        sec
        rts
@lb:    lda in_p1               ; the left button
        and #MB_LEFT
        tax
        eor mb_prev
        stx mb_prev
        beq @held
        txa
        beq @up
        jsr mouse_cell
        jmp click
@up:    lda #0
        sta rep_what
        clc
        rts
@held:  txa                     ; held: a scroll arrow repeats
        beq @no
        lda rep_what
        beq @no
        dec rep_cnt
        bne @no
        lda #3
        sta rep_cnt
        jsr sb_do
@no:    clc
        rts

; click: the left button at mc_row, mc_col
click:  lda mc_row
        bne @rows
        lda mc_col              ; the close box
        bne @no
        lda #KEY_CLOSE
        sec
        rts
@rows:  cmp #BAR_ROW
        bne @f
        ldx mc_col
        lda bar_key,x           ; a button (0: none)
        beq @no
        sec
        rts
@f:     cmp #NOTE_ROW
        bcs @log
        lda running
        bne @no
        jsr fld_click
@no:    clc
        rts
@log:   cmp #TAB_ROW
        bcs @tabs
        cmp #LOG_ROW
        bcc @no
        lda mc_col
        cmp #SB_COL
        bne @no
        lda mc_row              ; the scroll bar: an arrow repeats
        ldx #1
        cmp #LOG_ROW
        beq @arr
        ldx #2
        cmp #LOG_ROW+LOG_ROWS-1
        beq @arr
        ldx #3                  ; the track: a page up or down of the thumb
        cmp thumb_row
        bcc @arr
        beq @no
        ldx #4
@arr:   stx rep_what
        lda #15
        sta rep_cnt
        jsr sb_do
        clc
        rts
@tabs:  bne @no
        lda running
        bne @no
        ldx #NTABS-1
        lda mc_col
:       cmp tab_col,x
        bcs :+
        dex
        bpl :-
        bmi @no
:       lda tab_keys,x
        sec
        rts

; sb_do: the scroll bar's action rep_what: 1 a line up, 2 down, 3 a page
; up, 4 down
sb_do:  ldx rep_what
        lda sb_lo-1,x
        pha
        lda sb_hi-1,x
        tax
        pla
        jmp log_scroll
sb_lo:  .byte <-1, 1, <(-(LOG_ROWS-1)), LOG_ROWS-1
sb_hi:  .byte >-1, 0, >(-(LOG_ROWS-1)), 0

; poll: during a run, a frame's work when a frame has passed: the
; pointer, the scroll bar, the keys; RUN/STOP, the STOP button, the close
; box or C= + Q ask the run to stop (stop_req). Carry set: stop.
poll:   lda frame
        cmp seen
        beq @r
        sta seen
        jsr ui_frame
        bcs @k
        jsr GETIN
        beq @r
@k:     cmp #KEY_STOP
        beq @stop
        cmp #KEY_CLOSE
        beq @stop
        cmp #KEY_CBM_Q
        beq @stop
        cmp #KEY_F5
        bne :+
        jsr k_pgup
        jmp @r
:       cmp #KEY_F7
        bne @r
        jsr k_pgdn
@r:     lda stop_req
        cmp #1                  ; (carry: stop_req)
        rts
@stop:  lda #1
        sta stop_req
        sec
        rts

; wait_secs: A seconds, polling; carry set when stopped
wait_secs:
        jsr secs
@w:     jsr poll
        bcs @r
        lda frame
        cmp seen2
        beq @w
        sta seen2
        lda tmo
        bne :+
        dec tmo+1
:       dec tmo
        lda tmo
        ora tmo+1
        bne @w
        clc
@r:     rts

; secs: tmo = A seconds in frames; seen2 the frame now
secs:   sta num
        lda #0
        sta num+1
        sta tmo
        sta tmo+1
        ldx fps
:       clc
        lda tmo
        adc num
        sta tmo
        bcc :+
        inc tmo+1
:       dex
        bne :--
        lda frame
        sta seen2
        rts

; ---------------------------------------------------------------------------
; The menu (popup.inc): the right button at the pointer, SHIFT + RETURN
; under the header: the tab's work, CLEAR RESULTS, QUIT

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
        lda #BAR_ROW+1
        sta pu_r
        lda #1
        sta pu_c
        jsr mn_make
        ldy #0
        jsr popup
mn_done:
        php
        tax
        lda in_p1               ; (the buttons as they are now)
        and #MB_LEFT
        sta mb_prev
        lda in_p1
        and #MB_RIGHT
        sta rb_prev
        txa
        plp
        bcs @r
        tax
        lda mn_act,x
        jmp do_key
@r:     rts

; mn_make: the menu into mn_buf: N, W, the items (the first the tab's
; work, its name from the tab bar)
MN_W = 14
mn_make:
        lda #3
        sta mn_buf
        lda #MN_W
        sta mn_buf+1
        ldx #2
        ldy tab
        lda tab_nlo,y
        sta cp
        lda tab_nhi,y
        sta cp+1
        ldy #0
:       lda (cp),y
        beq :+
        jsr scr_rev
        sta mn_buf,x
        inx
        iny
        bne :-
:       lda #0
        sta mn_buf,x
        inx
        ldy #0
:       lda mn_rest,y
        sta mn_buf,x
        inx
        iny
        cpy #mn_rest_n
        bne :-
        lda #<mn_buf
        ldx #>mn_buf
        rts

pu_tick:
        jsr wait_frame
        jsr mouse_mv
        lda in_p1
        and #MB_LEFT|MB_RIGHT
        beq :+
        lda #0
        sta NDX
:       rts

; ---------------------------------------------------------------------------
; The fields: per tab a list (tf_ofs, tf_ids); the one with the focus is
; edited by lineed.inc in its buffer

fields_init:
        ldx #NFIELDS-1
:       lda fd_lo,x             ; the defaults
        sta cp
        lda fd_hi,x
        sta cp+1
        jsr fbuf_x
        ldy #0
:       lda (cp),y
        beq :+
        sta (sp),y
        iny
        bne :-
:       tya
        sta f_len,x
        dex
        bpl :---
        lda #0
        sta tab
        ldx #NTABS-1
:       sta tab_foc,x
        dex
        bpl :-
        jmp fld_focus

; fbuf_x: sp = field X's buffer (X kept)
fbuf_x: txa
        asl a
        asl a
        asl a
        asl a
        asl a                   ; (32 x)
        clc
        adc #<f_buf
        sta sp
        lda #>f_buf
        adc #0
        sta sp+1
        cpx #8
        bcc :+
        inc sp+1
:       rts

; fld_focus: the field with the focus in this tab, to lineed.inc (fid;
; $FF: none)
fld_focus:
        ldx tab
        lda tf_ofs,x
        clc
        adc tab_foc,x
        tay
        lda tf_ids,y
        sta fid
        bmi @r
        tax
        lda f_len,x
        sta le_len
        lda f_max,x
        sta le_max
        jsr fbuf_x
        lda sp
        ldy sp+1
        jsr le_init
@r:     rts

; fld_save: lineed's length back into the field's
fld_save:
        ldx fid
        bmi :+
        lda le_len
        sta f_len,x
:       rts

fld_next:
        jsr fld_save
        ldx tab
        inc tab_foc,x
        jsr fld_count
        cmp tab_foc,x
        bne fld_new
        lda #0
        sta tab_foc,x
fld_new:
        jsr fld_focus
        jmp draw_fields
fld_prev:
        jsr fld_save
        ldx tab
        dec tab_foc,x
        bpl fld_new
        jsr fld_count
        sec
        sbc #1
        bcs :+
        lda #0
:       sta tab_foc,x
        jmp fld_new

; fld_count: A = the fields of tab X (X kept)
fld_count:
        lda tf_ofs,x
        tay
        lda #0
:       pha
        lda tf_ids,y
        bmi :+
        pla
        clc
        adc #1
        iny
        bne :-
:       pla
        rts

; fld_click: a click on row 2 or 3: the field there gets the focus, the
; cursor where it was clicked (or at its end)
fld_click:
        jsr fld_save
        ldx tab
        lda tf_ofs,x
        sta fc_y
        lda #0
        sta fc_i
@f:     ldy fc_y
        lda tf_ids,y
        bmi @r
        tax
        lda f_row,x
        cmp mc_row
        bne @n
        lda mc_col
        sec
        sbc f_col,x
        bcc @n
        cmp f_max,x
        bcc :+
        beq :+
        bcs @n
:       sta fc_c
        ldx tab
        lda fc_i
        sta tab_foc,x
        jsr fld_focus
        lda fc_c
        cmp le_len
        bcc :+
        lda le_len
:       sta le_pos
        jmp draw_fields
@n:     inc fc_y
        inc fc_i
        bne @f
@r:     rts

; fld_key: a key for the field with the focus: lineed's, or a character
; it may hold (fields of digits: digits only)
fld_key:
        sta kk
        ldx fid
        bmi @r
        lda running
        bne @r
        lda kk
        jsr le_key
        bcc @drw
        jsr pet2asc             ; PETSCII to ASCII (0: not one we take)
        beq @r
        ldx fid
        ldy f_dig,x
        beq :+
        cmp #'0'
        bcc @r
        cmp #'9'+1
        bcs @r
:       jsr le_type
@drw:   jmp draw_fields
@r:     rts

; pet2asc: the key A as ASCII: letters lower case (SHIFT: capitals), the
; digits and signs as they are, the left arrow "_"; 0 for others
pet2asc:
        cmp #$20
        bcc @no
        cmp #$40
        bcc @ok
        cmp #$5B
        bcs :+
        cmp #$41
        bcc @ok                 ; (@)
        ora #$20                ; a-z
        rts
:       cmp #$5F
        bne :+
        lda #'_'
        rts
:       cmp #$5E
        bcc @ok                 ; [ \ ] (the pound: \)
        cmp #$C1
        bcc @no
        cmp #$DB
        bcs @no
        and #$7F                ; A-Z
@ok:    rts
@no:    lda #0
        rts

; f_str: field X's text into fs_buf, a 0 at its end; Y its length
f_str:  jsr fbuf_x
        ldy #0
:       tya
        cmp f_len,x
        beq :+
        lda (sp),y
        sta fs_buf,y
        iny
        bne :-
:       lda #0
        sta fs_buf,y
        rts

; f_num: field X as a number in num (0-65535): carry set when empty or
; too big
f_num:  stx fn_x
        jsr f_num1
        ldx fn_x
        rts
f_num1: jsr f_str
        cpy #0
        beq @bad
        lda #0
        sta num
        sta num+1
        ldy #0
@d:     lda fs_buf,y
        beq @ok
        sec
        sbc #'0'
        sta tt
        lda num                 ; num * 10 + the digit
        ldx num+1
        asl num
        rol num+1
        bcs @bad
        asl num
        rol num+1
        bcs @bad
        clc
        adc num
        sta num
        txa
        adc num+1
        sta num+1
        bcs @bad
        asl num
        rol num+1
        bcs @bad
        lda num
        clc
        adc tt
        sta num
        bcc :+
        inc num+1
        beq @bad
:       iny
        bne @d
@ok:    clc
        rts
@bad:   sec
        rts

; ---------------------------------------------------------------------------
; The screen

; draw_screen: everything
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
        ldx #39
:       lda #CH_STRIPES
        sta SCREEN,x
        dex
        bpl :-
        lda #CH_CLOSE
        sta SCREEN
        lda #CH_BLOCK
        sta SCREEN+1
        ldx #0
        ldy #2
        jsr at
        jsr paper
        lda #<txt_title
        ldy #>txt_title
        jsr puts
.ifdef FEEDBACK
        jsr fb_icon             ; the @ in the title bar's corner
.endif
        jsr draw_tabs
        jsr draw_head
        jsr draw_log
        jmp status_back

; draw_head: the tab's buttons, fields and note
draw_head:
        ldy tab
        lda bar_lo,y
        ldx bar_hi,y
        jsr draw_bar
        jmp draw_fields

; draw_bar: the text at A/X (ASCII) as buttons on row 1: ^K the key K of
; the button that follows; {...} in the key's colour; _ a space of the
; button; a space the paper, no key. A running STOP button is lit.
draw_bar:
        sta cp
        stx cp+1
        ldx #BAR_ROW
        ldy #0
        jsr at
        ldx #39
        lda #0
:       sta bar_key,x
        dex
        bpl :-
        lda #0
        sta bi
        sta key
        sta kcol
        lda #1
        sta bcol
@n:     ldy bi
        lda (cp),y
        beq @rest
        inc bi
        cmp #'^'
        bne :+
        iny
        lda (cp),y
        sta key
        inc bi
        jmp @n
:       cmp #'{'
        bne :+
        lda #1
        sta kcol
        jmp @n
:       cmp #'}'
        bne :+
        lda #0
        sta kcol
        jmp @n
:       cmp #' '
        bne :+
        ldy bcol
        lda #CH_BLOCK
        sta (dp),y
        lda #COL_PAPER
        sta (ep),y
        lda #0
        sta key
        inc bcol
        jmp @n
:       cmp #'_'
        bne :+
        lda #' '
:       jsr scr_rev
        ldy bcol
        sta (dp),y
        lda #COL_BTN
        ldx kcol
        beq :+
        lda #COL_KEY
:       ldx key
        cpx #KEY_STOP
        bne :+
        ldx running
        beq :+
        lda #COL_ON
:       sta (ep),y
        lda key
        sta bar_key,y
        inc bcol
        jmp @n
@rest:  ldy bcol                ; the rest of the row paper
:       cpy #40
        bcs :+
        lda #CH_BLOCK
        sta (dp),y
        lda #COL_PAPER
        sta (ep),y
        iny
        bne :-
:       rts

; draw_tabs: the tab bar (row 23), the one shown lit (COL_SEL), each
; one's key letter (C= + it, the name's first) in COL_KEY
draw_tabs:
        ldx #TAB_ROW
        ldy #0
        jsr at
        jsr paper
        lda #' '
        jsr putch
        ldx #0
@t:     stx ti
        lda #COL_BTN
        cpx tab
        bne :+
        lda #COL_SEL
:       sta tc
        sta pcol
        lda #' '
        jsr putch
        ldx ti
        lda tab_nlo,x
        sta xp
        lda tab_nhi,x
        sta xp+1
        ldy #0
        lda #COL_KEY
        sta pcol
:       lda (xp),y
        beq :+
        jsr putch
        lda tc
        sta pcol
        iny
        bne :-
:       ldx ti                  ; LOOKUP, FINGER, WHOIS: no space after
        lda tab_w,x             ;  (but WHOIS, the last)
        cmp #7
        bne :+
        cpx #NTABS-1
        bne :++
:       lda #' '
        jsr putch
:       ldx ti
        inx
        cpx #NTABS
        bne @t
        jsr paper
:       lda cx
        cmp #40
        bcs :+
        lda #' '
        jsr putch
        jmp :-
:       rts

; draw_fields: rows 2-4: the tab's fields (their labels, the text, the
; one with the focus yellow and its cursor cyan) and its note
draw_fields:
        ldx #FLD_ROW
        jsr clear_row
        ldx #FLD_ROW+1
        jsr clear_row
        ldx #NOTE_ROW
        jsr clear_row
        ldx tab
        lda tf_ofs,x
        sta fc_y
@f:     ldy fc_y
        lda tf_ids,y
        bpl :+
        jmp @note
:
        sta fc_i
        tax
        ldy f_row,x
        sty fc_r
        lda f_lcol,x
        tay
        ldx fc_r
        jsr at
        jsr paper
        ldx fc_i
        lda fl_lo,x
        ldy fl_hi,x
        jsr pr
        ldx fc_r                ; the field: its cells
        ldy fc_i
        lda f_col,y
        tay
        jsr at
        ldx fc_i
        jsr fbuf_x
        lda f_len,x             ; its length (the focused one: lineed's)
        cpx fid
        bne :+
        lda le_len
:       sta fc_n
        lda #0
        sta fc_c
@c:     ldx fc_i
        lda #COL_BTN
        cpx fid
        bne :+
        lda #COL_EDIT
        ldy fc_c
        cpy le_pos
        bne :+
        lda #COL_SEL
:       sta pcol
        lda #' '
        ldy fc_c
        cpy fc_n
        bcs :+
        lda (sp),y
:       jsr putch
        inc fc_c
        lda fc_c
        ldx fc_i
        cmp f_max,x
        bcc @c
        beq @c                  ; (a cell more: the cursor at the end)
        inc fc_y
        beq :+
        jmp @f
:
@note:  ldx #NOTE_ROW
        ldy #1
        jsr at
        jsr paper
        ldx tab
        lda note_lo,x
        ldy note_hi,x
        jmp pr

; clear_row: row X paper
clear_row:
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

; ---------------------------------------------------------------------------
; The status line

; status_back: what the tab shown is about: the Ultimate's address, or
; that it is needed
status_back:
        jsr clear_status
        ldx #STA_ROW
        ldy #1
        jsr at
        lda net_ok
        bne :+
        lda #COL_EDIT
        sta pcol
        lda #<txt_needs
        ldy #>txt_needs
        jmp pr
:       lda #<txt_st_ip
        ldy #>txt_st_ip
        jsr pr
        ldx #0
        jsr out_ip_scr
.ifdef NET_FAKE
        lda #<txt_fake
        ldy #>txt_fake
        jsr pr
.endif
        rts

; msg: the text at A/Y (ASCII) on the status line, in COL_EDIT
msg:    pha
        tya
        pha
        jsr clear_status
        ldx #STA_ROW
        ldy #1
        jsr at
        lda #COL_EDIT
        sta pcol
        pla
        tay
        pla
        jmp pr

clear_status:
        ldx #39
:       lda #CH_BLOCK
        sta SCREEN+STA_ROW*40,x
        lda #COL_PAPER
        sta COLRAM+STA_ROW*40,x
        dex
        bpl :-
        jmp paper

; out_ip_scr: the 4 bytes at ip_addr+X as an address on the screen
out_ip_scr:
        stx ix
        ldy #0
:       sty iy
        ldx ix
        lda ip_addr,x
        jsr pdec8
        inc ix
        ldy iy
        cpy #3
        beq :+
        lda #'.'
        jsr putch
        ldy iy
        iny
        bne :-
:       rts

; ---------------------------------------------------------------------------
; The results: a ring of LOG_MAX lines (lg_first, lg_n), shown from
; lg_top; a line is made in lb_buf (lb_n codes) in lb_col

log_clear:
        lda #0
        sta lg_first
        sta lg_first+1
        sta lg_n
        sta lg_n+1
        sta lg_top
        sta lg_top+1
        sta lb_n
        rts

; log_at: lp = the line i (A/X, 0 = the oldest kept)
log_at: clc
        adc lg_first
        sta num
        txa
        adc lg_first+1
        sta num+1
        lda num                 ; past the ring's end: from its start
        sec
        sbc #<LOG_MAX
        tay
        lda num+1
        sbc #>LOG_MAX
        bcc :+
        sta num+1
        sty num
:       lda num                 ; num * 39 = num * 32 + num * 8 - num
        sta lp
        lda num+1
        sta lp+1
        ldx #3
:       asl lp
        rol lp+1
        dex
        bne :-
        lda lp                  ; (8 n) in num2
        sta num2
        lda lp+1
        sta num2+1
        ldx #2
:       asl lp
        rol lp+1
        dex
        bne :-
        clc                     ; 32 n + 8 n
        lda lp
        adc num2
        sta lp
        lda lp+1
        adc num2+1
        sta lp+1
        sec                     ; - n
        lda lp
        sbc num
        sta lp
        lda lp+1
        sbc num+1
        sta lp+1
        clc
        lda lp
        adc #<LOG_BASE
        sta lp
        lda lp+1
        adc #>LOG_BASE
        sta lp+1
        rts

; out_ch: the ASCII character A to the line being made: LF ends it, CR
; is left out, TAB to the next column of 8, a long line wraps
out_ch: cmp #$0A
        beq out_nl
        cmp #$0D
        beq @r
        cmp #$09
        bne :+
@tab:   lda #' '
        jsr out_ch
        lda lb_n
        and #7
        bne @tab
@r:     rts
:       pha
        lda lb_n
        cmp #LOG_TXT
        bcc :+
        jsr out_nl
:       pla
        jsr asc2f
        ldx lb_n
        sta lb_buf,x
        inc lb_n
        rts

; out_nl: the line made into the results (the oldest out when full), the
; view to the end
out_nl: lda lg_n                ; full: the oldest out
        cmp #<LOG_MAX
        bne @room
        lda lg_n+1
        cmp #>LOG_MAX
        bne @room
        inc lg_first
        bne :+
        inc lg_first+1
:       lda lg_first
        cmp #<LOG_MAX
        bne :+
        lda lg_first+1
        cmp #>LOG_MAX
        bne :+
        lda #0
        sta lg_first
        sta lg_first+1
:       lda #<(LOG_MAX-1)
        ldx #>(LOG_MAX-1)
        jmp @put
@room:  lda lg_n
        ldx lg_n+1
        inc lg_n
        bne @put
        inc lg_n+1
@put:   jsr log_at
        ldy #0
        lda lb_col
        sta (lp),y
        ldx #0
:       lda #CH_BLOCK
        cpx lb_n
        bcs :+
        lda lb_buf,x
:       iny
        sta (lp),y
        inx
        cpx #LOG_TXT
        bne :--
        lda #0
        sta lb_n
        lda #COL_PAPER
        sta lb_col
        lda lg_n                ; the view: the last LOG_ROWS lines
        sec
        sbc #LOG_ROWS
        sta lg_top
        lda lg_n+1
        sbc #0
        sta lg_top+1
        bcs :+
        lda #0
        sta lg_top
        sta lg_top+1
:       jmp draw_log

; out_flush: a line begun, ended
out_flush:
        lda lb_n
        beq :+
        jmp out_nl
:       rts

; out_str: the text at A/Y (ASCII, 0 at its end) to the line
out_str:
        sta xp
        sty xp+1
        ldy #0
:       lda (xp),y
        beq :+
        sty oy
        jsr out_ch
        ldy oy
        iny
        bne :-
:       rts

; out_line: out_str, then the line ended
out_line:
        jsr out_str
        jmp out_nl

; out_head: a heading: out_str in the buttons' colour (the line ends
; with out_nl)
out_head:
        pha
        tya
        pha
        jsr out_flush
        lda #COL_BTN
        sta lb_col
        pla
        tay
        pla
        jmp out_str

; out_buf: Y characters at fs_buf
out_fs: ldy #0
:       lda fs_buf,y
        beq :+
        sty oy
        jsr out_ch
        ldy oy
        iny
        bne :-
:       rts

; out_dec: num as a decimal number; out_dec8: A
out_dec8:
        sta num
        lda #0
        sta num+1
out_dec:
        lda #0
        sta dz
        ldx #3
@p:     ldy #0
@s:     lda num
        sec
        sbc p10_lo,x
        sta tt
        lda num+1
        sbc p10_hi,x
        bcc @d
        sta num+1
        lda tt
        sta num
        iny
        bne @s
@d:     tya
        bne :+
        lda dz
        beq @z
:       tya
        ora #'0'
        stx ox
        jsr out_ch
        ldx ox
        inc dz
@z:     dex
        bpl @p
        lda num
        ora #'0'
        jmp out_ch

; out_ip: the 4 bytes at (sp),y as an address (Y moves on 4)
out_ip: ldx #4
@b:     stx ox2
        lda (sp),y
        sty oy2
        jsr out_dec8
        ldy oy2
        iny
        ldx ox2
        dex
        beq :+
        stx ox2
        lda #'.'
        sty oy2
        jsr out_ch
        ldy oy2
        ldx ox2
        bne @b
:       rts

; out_hex: A as two hex digits
out_hex:
        pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr :+
        pla
        and #$0F
:       cmp #10
        bcc :+
        adc #6
:       adc #'0'
        jmp out_ch

; out_spc: spaces to column A
out_spc:
        sta tt
:       lda lb_n
        cmp tt
        bcs :+
        lda #' '
        jsr out_ch
        jmp :-
:       rts

; out_status: the Ultimate's status text ("02,NO DATA")
out_status:
        ldy #0
:       cpy uci_sn
        beq :+
        lda uci_st,y
        sty oy
        jsr out_ch
        ldy oy
        iny
        bne :-
:       rts

; asc2f: ASCII A to its code in chars14_mac (others as "?")
asc2f:  cmp #$20
        bcc @bad
        cmp #$40
        bcc @lo
        bne :+
        lda #$C0                ; @
        rts
:       cmp #$60
        bcc @up
        beq @bad
        cmp #$7B
        bcs @bad
        clc
        adc #$60                ; a-z
        rts
@up:    clc
        adc #$40
        rts
@lo:    ora #$80
        rts
@bad:   lda #CH_QUEST
        rts

; draw_log: the results' rows from lg_top, the scroll bar
draw_log:
        lda #0
        sta dr
@r:     lda dr
        clc
        adc #LOG_ROW
        tax
        ldy #0
        jsr at
        lda #CH_BLOCK           ; the margin
        ldy #0
        sta (dp),y
        lda #COL_PAPER
        sta (ep),y
        lda lg_top              ; the line: lg_top + dr
        clc
        adc dr
        sta tt
        lda lg_top+1
        adc #0
        tax
        cmp lg_n+1              ; past the end: blank
        bcc @line
        bne @blank
        lda tt
        cmp lg_n
        bcs @blank
@line:  lda tt
        jsr log_at
        ldy #0
        lda (lp),y
        sta tc
:       iny
        lda (lp),y
        sta (dp),y
        lda tc
        sta (ep),y
        cpy #LOG_TXT
        bne :-
        jmp @next
@blank: ldy #LOG_TXT
:       lda #CH_BLOCK
        sta (dp),y
        lda #COL_PAPER
        sta (ep),y
        dey
        bne :-
@next:  inc dr
        lda dr
        cmp #LOG_ROWS
        bne @r
; the scroll bar: arrows at the ends, the track, the thumb where lg_top
; is in what can be scrolled
draw_sb:
        lda #0                  ; the thumb: 0-15 of the track's 16
        sta thumb
        lda lg_n
        sec
        sbc #LOG_ROWS
        sta num2
        lda lg_n+1
        sbc #0
        sta num2+1
        bcc @drw
        ora num2
        beq @drw
        lda lg_top              ; lg_top * 15 / (lg_n - LOG_ROWS)
        sta num
        lda lg_top+1
        sta num+1
        ldx #4                  ; (16 x - x)
:       asl num
        rol num+1
        dex
        bne :-
        lda num
        sec
        sbc lg_top
        sta num
        lda num+1
        sbc lg_top+1
        sta num+1
        jsr div16
        lda num
        sta thumb
@drw:   lda thumb
        clc
        adc #LOG_ROW+1
        sta thumb_row
        ldx #LOG_ROW
@s:     txa
        pha
        ldy #SB_COL
        jsr at
        pla
        tax
        lda #CH_SB_TRACK
        cpx #LOG_ROW
        bne :+
        lda #CH_UP
:       cpx #LOG_ROW+LOG_ROWS-1
        bne :+
        lda #CH_DOWN
:       cpx thumb_row
        bne :+
        lda #CH_SB_THUMB
:       ldy #0
        sta (dp),y
        lda #COL_BTN
        sta (ep),y
        inx
        cpx #LOG_ROW+LOG_ROWS
        bne @s
        rts

; div16: num / num2 -> num (num2 not 0), the remainder in rem
div16:  lda #0
        sta rem
        sta rem+1
        ldx #16
:       asl num
        rol num+1
        rol rem
        rol rem+1
        lda rem
        sec
        sbc num2
        tay
        lda rem+1
        sbc num2+1
        bcc :+
        sta rem+1
        sty rem
        inc num
:       dex
        bne :--
        rts

; log_scroll: the view by A/X lines (signed), within the results
log_scroll:
        clc
        adc lg_top
        sta lg_top
        txa
        adc lg_top+1
        sta lg_top+1
        bmi @top
        lda lg_n                ; at most lg_n - LOG_ROWS
        sec
        sbc #LOG_ROWS
        sta num
        lda lg_n+1
        sbc #0
        sta num+1
        bcc @top
        lda lg_top+1
        cmp num+1
        bcc @ok
        bne @end
        lda lg_top
        cmp num
        bcc @ok
@end:   lda num
        sta lg_top
        lda num+1
        sta lg_top+1
        jmp @ok
@top:   lda #0
        sta lg_top
        sta lg_top+1
@ok:    jmp draw_log

; ---------------------------------------------------------------------------
; Text on the screen

; at: dp = the screen at row X, column Y; ep its colour RAM; cx 0, acol Y
at:     sty acol
        tya
        clc
        adc row_lo,x
        sta dp
        sta ep
        lda row_hi,x
        adc #0
        sta dp+1
        clc
        adc #>(COLRAM-SCREEN)
        sta ep+1
        lda #0
        sta cx
        rts

; puts: the text at A/Y (font codes, $00 at its end) at dp + cx, in pcol
puts:   sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        beq :+
        jsr putc
        iny
        bne :-
:       rts

; pr: the text at A/Y (ASCII, $00 at its end): putch each
pr:     sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        beq :+
        jsr putch
        iny
        bne :-
:       rts

; putch: the ASCII character A
putch:  jsr asc2f
; putc: the font code A at dp + cx, in pcol; cx moves on; nothing past
; the column clip (A, X, Y kept)
putc:   sty pc_y
        pha
        lda cx
        clc
        adc acol
        cmp clip
        bcs :+
        ldy cx
        pla
        pha
        sta (dp),y
        lda pcol
        sta (ep),y
:       pla
        inc cx
        ldy pc_y
        rts

paper:  lda #COL_PAPER
        sta pcol
        rts

; scr_rev: ASCII to its code in the font (menus)
scr_rev = asc2f

; pdec8: A in decimal on the screen
pdec8:  ldx #0
        ldy #100
        jsr @d
        ldy #10
        jsr @d
        ora #'0'
        jmp putch
@d:     sty tt
        ldy #0
:       cmp tt
        bcc :+
        sbc tt
        iny
        bne :-
:       pha
        tya
        bne :+
        cpx #0
        beq @z
:       ora #'0'
        jsr putch
        ldx #1
@z:     pla
        rts

p10_lo: .byte <10, <100, <1000, <10000
p10_hi: .byte >10, >100, >1000, >10000

; ---------------------------------------------------------------------------
; The tabs' work: the network, through the Ultimate (network_net.inc)

        .segment "HICODE"
        .include "network_net.inc"
.ifdef NET_FAKE
        .include "network_fake.inc"
.endif
        .include "uci.inc"
        .segment "CODE"

        .include "app.inc"      ; (no APP_QUITFX: its ultapi.inc would put
                                ;  uci.inc's buffer, 255 bytes here, in
                                ;  xdos64's exchange area)
PORTS_JOY = 1                   ; joy_keys: fire is RETURN
PORTS_BUSY = 1                  ; the busy cloud while a run goes on
PORTS_WHEEL = 1                 ; a Micromys wheel scrolls the results
        .include "ports.inc"
        .segment "CODE"
PU_MODE = PU_HYBRID
        .include "popup.inc"
        .segment "CODE"
        .include "lineed.inc"
.ifdef FEEDBACK                 ; the feedback line (common/feedback.inc)
.define FB_ID "NETWORK V", NET_VERSION
        .segment "HICODE"
        .include "feedback.inc"
        .segment "CODE"
.endif

; ---------------------------------------------------------------------------
; Texts

        .segment "RODATA"

.ifdef NET_FAKE
txt_title:   fcode "NETWORK  V", NET_VERSION, " FAKE "
.else
txt_title:   fcode "NETWORK  V", NET_VERSION, " "
.endif
             .byte 0
txt_asking:  .byte "ASKING THE ULTIMATE", 0
txt_needs:   .byte "NEEDS AN ULTIMATE WITH NETWORK", 0
txt_st_ip:   .byte "THE ULTIMATE: ", 0
.ifdef NET_FAKE
txt_fake:    .byte " (FAKE)", 0
.endif

; the header's buttons, a tab each
bar_lo: .byte <bar_info, <bar_lookup, <bar_ping, <bar_scan, <bar_finger, <bar_whois
bar_hi: .byte >bar_info, >bar_lookup, >bar_ping, >bar_scan, >bar_finger, >bar_whois
bar_info:   .byte "^", KEY_RETURN, "_{RETURN}_REFRESH_ ^", KEY_CLR, "_{CLR}_CLEAR_", 0
bar_lookup: .byte "^", KEY_RETURN, "_{RETURN}_LOOKUP_ ^", KEY_STOP, "_{STOP}_ ^", KEY_CLR, "_{CLR}_CLEAR_", 0
bar_ping:   .byte "^", KEY_RETURN, "_{RETURN}_PING_ ^", KEY_STOP, "_{STOP}_ ^", KEY_CLR, "_{CLR}_CLEAR_", 0
bar_scan:   .byte "^", KEY_RETURN, "_{RETURN}_SCAN_ ^", KEY_STOP, "_{STOP}_ ^", KEY_CLR, "_{CLR}_CLEAR_", 0
bar_finger: .byte "^", KEY_RETURN, "_{RETURN}_FINGER_ ^", KEY_STOP, "_{STOP}_ ^", KEY_CLR, "_{CLR}_CLEAR_", 0
bar_whois:  .byte "^", KEY_RETURN, "_{RETURN}_WHOIS_ ^", KEY_STOP, "_{STOP}_ ^", KEY_CLR, "_{CLR}_CLEAR_", 0

; the tab bar: names, columns, keys
tab_nlo: .byte <tn0, <tn1, <tn2, <tn3, <tn4, <tn5
tab_nhi: .byte >tn0, >tn1, >tn2, >tn3, >tn4, >tn5
tn0:    .byte "INFO", 0
tn1:    .byte "LOOKUP", 0
tn2:    .byte "PING", 0
tn3:    .byte "SCAN", 0
tn4:    .byte "FINGER", 0
tn5:    .byte "WHOIS", 0
tab_w:   .byte 6, 7, 6, 6, 7, 7     ; " INFO " " LOOKUP" ...
tab_col: .byte 1, 7, 14, 20, 26, 33
tab_keys: .byte $A2, $B6, $AF, $AE, $BB, $B3

; each tab's note (row 4)
note_lo: .byte <nt0, <nt1, <nt2, <nt3, <nt4, <nt5
note_hi: .byte >nt0, >nt1, >nt2, >nt3, >nt4, >nt5
nt0:    .byte "THE ULTIMATE'S OWN ADDRESSES", 0
nt1:    .byte "A NAME OR AN ADDRESS, ASKED OF THE DNS", 0
nt2:    .byte "TCP CONNECT TIMES, NOT ICMP ECHO", 0
nt3:    .byte "TCP CONNECTS TO EACH PORT, ONE HOST", 0
nt4:    .byte "ASKS THE HOST'S FINGER SERVER, PORT 79", 0
nt5:    .byte "ASKS A WHOIS SERVER, PORT 43", 0

; the fields: per tab a list of ids, $FF at its end
tf_ofs: .byte tf0-tf_ids, tf1-tf_ids, tf2-tf_ids, tf3-tf_ids, tf4-tf_ids, tf5-tf_ids
tf_ids:
tf0:    .byte $FF
tf1:    .byte F_HOST, F_DNS, $FF
tf2:    .byte F_HOST, F_PORT, F_TRIES, $FF
tf3:    .byte F_HOST, F_FROM, F_TO, $FF
tf4:    .byte F_HOST, F_USER, $FF
tf5:    .byte F_QUERY, F_SERVER, $FF
;               HOST DNS PORT TRIES FROM TO  USER QUERY SERVER
f_row:  .byte    2,   3,   3,   3,   3,   3,   3,   2,   3
f_lcol: .byte    1,   1,   1,  15,   1,  15,   1,   1,   1
f_col:  .byte    8,   8,   8,  21,   8,  21,   8,   8,   8
f_max:  .byte   30,  15,   5,   2,   5,   5,  20,  30,  30
f_dig:  .byte    0,   0,   1,   1,   1,   1,   0,   0,   0
fl_lo:  .byte <fl0, <fl1, <fl2, <fl3, <fl4, <fl5, <fl6, <fl7, <fl8
fl_hi:  .byte >fl0, >fl1, >fl2, >fl3, >fl4, >fl5, >fl6, >fl7, >fl8
fl0:    .byte "HOST", 0
fl1:    .byte "DNS", 0
fl2:    .byte "PORT", 0
fl3:    .byte "TRIES", 0
fl4:    .byte "FROM", 0
fl5:    .byte "TO", 0
fl6:    .byte "USER", 0
fl7:    .byte "QUERY", 0
fl8:    .byte "SERVER", 0
fd_lo:  .byte <fd_e, <fd_e, <fd2, <fd3, <fd4, <fd5, <fd_e, <fd_e, <fd8
fd_hi:  .byte >fd_e, >fd_e, >fd2, >fd3, >fd4, >fd5, >fd_e, >fd_e, >fd8
fd_e:   .byte 0
fd2:    .byte "80", 0
fd3:    .byte "4", 0
fd4:    .byte "1", 0
fd5:    .byte "100", 0
fd8:    .byte "whois.iana.org", 0

; the menu's other items (popup.inc's form: codes, a 0 each)
mn_rest: fcode "CLEAR RESULTS"
        .byte 0
        fcode "QUIT"
        .byte 0
mn_rest_n = * - mn_rest
mn_act: .byte KEY_RETURN, KEY_CLR, KEY_CLOSE

row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrep
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrep

; ---------------------------------------------------------------------------
; The font: chars14_mac at $2000 (network.cfg), where the VIC sees RAM
        .segment "FONT"
font:   .incbin "chars14_mac.bin", 0, $7C0
        .assert font = $2000, error, "the font must be at $2000"
FONT_MEM = <($10 | ((font >> 10) & $0E))   ; $D018: the screen, the font
        .segment "CODE"

        .segment "BSS"
frame:     .res 1               ; frames (the IRQ counts)
seen:      .res 1               ; the frame last worked on
seen2:     .res 1               ; (wait_secs)
fps:       .res 1               ; frames a second: 50 or 60
tab:       .res 1               ; the tab shown
running:      .res 1               ; a run goes on
stop_req:  .res 1               ; it is asked to stop
tmo:       .res 2               ; frames left
; the fields
fid:       .res 1               ; the field with the focus ($FF: none)
tab_foc:   .res NTABS           ; each tab's, by its place in the list
f_len:     .res NFIELDS
f_buf:     .res NFIELDS*FLD_LEN
fs_buf:    .res FLD_LEN+2       ; a field's text, a 0 at its end
fc_y:      .res 1
fc_i:      .res 1
fc_c:      .res 1
fc_r:      .res 1
fc_n:      .res 1
kk:        .res 1
fn_x:      .res 1
; the results
lg_first:  .res 2
lg_n:      .res 2
lg_top:    .res 2
lb_n:      .res 1
lb_col:    .res 1
lb_buf:    .res LOG_TXT
thumb:     .res 1
thumb_row: .res 1
rep_what:  .res 1               ; a scroll arrow held: what it does
rep_cnt:   .res 1               ;  frames to its next step
rb_prev:   .res 1
mb_prev:   .res 1
dr:        .res 1
; numbers
num:       .res 2
num2:      .res 2
rem:       .res 2
dz:        .res 1
tt:        .res 1
ox:        .res 1
ox2:       .res 1
oy:        .res 1
oy2:       .res 1
ix:        .res 1
iy:        .res 1
; the screen
cx:        .res 1
acol:      .res 1
clip:      .res 1
pcol:      .res 1
pc_y:      .res 1
ti:        .res 1
ty:        .res 1
tc:        .res 1
bi:        .res 1
bcol:      .res 1
key:       .res 1
kcol:      .res 1
bar_key:   .res 40
pc_t:      .res 1               ; (ports.inc)
pc_w:      .res 1
mn_buf:    .res 2 + 3*(MN_W+1)  ; the menu
        .segment "CODE"
