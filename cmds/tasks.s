; ===========================================================================
; tasks - the programs suspended by CTRL + RESTORE (docs/SUSPEND.md): the
; list, RESUME and DROP
;
;   TASKS           the list until Q
;
; One row a frame: its name, the time at the key (CIA 1's clock), where it
; stopped. CRSR up and down (or a click) choose; RETURN or R resumes the
; chosen one (no return: the program goes on as it was), DEL or D drops it
; (asked first), I shows its registers; the right button or SHIFT +
; RETURN the pop-up menu (RESUME, DROP, INFO, QUIT; docs/GUI.md). Q,
; C= + Q, RUN/STOP or the close box quits. Through
; xdos64's su_ask (API 14, the code in SULIB); needs an REU and xdos64.
; Kept in the REU's program cache the first time it runs ("^" and its
; name, as CHOOSE is), so Bench opens it at once after the key.
;
; In a window as our programs' (docs/GUI.md): the ROM's font, the title
; bar, the button bar, the list, the status line; the mouse (1351, port 1).
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 1                 ; the ROM's upper case and graphics set
        .include "glyphs.inc"
ULT_XDOS = 1                    ; (xcall: su_ask, rx_put)
        .include "ultapi.inc"

.define TASKS_VERSION "0.01"

FILE_END = __RODATA_RUN__ + __RODATA_SIZE__     ; (the file's end: pin)
        .import __RODATA_RUN__, __RODATA_SIZE__

SCREEN  = $0400
COLRAM  = $D800
VIC_SP0X   = $D000              ; (ports.inc)
VIC_SP0Y   = $D001
VIC_SPXMSB = $D010
VIC_RASTER = $D012
VIC_SPYEXP = $D017
VIC_MEMSETUP = $D018
VIC_SPPRI  = $D01B
VIC_SPMC   = $D01C
VIC_SPXEXP = $D01D
VIC_BORDER = $D020
VIC_BG0    = $D021
VIC_SP0COL = $D027
CH_BLOCK = $A0                  ; a reversed space: the cell all colour
CIA1_PRA = $DC00                ; (ports.inc)
SPR_DATA = $3000                ; the pointer's sprite (ports.inc)
KEY_CBM_Q = $AB                 ; C= + Q, as GETIN gives it
KEY_CLOSE = $FF                 ; (the close box clicked)
KEY_RETURN = $0D
KEY_MENU = $8D                  ; SHIFT + RETURN: the pop-up menu
KEY_RMENU = $FE                 ; (the right button pressed: the menu there)
KEY_DEL  = $14
KEY_DOWN = $11
KEY_UP   = $91
BAR_ROW  = 1
LIST_ROW = 3                    ; the list's first row
STA_ROW  = 24
XU_LIB   = ULT_LIB              ; "XU", the API (under the KERNAL)

        .segment "ZEROPAGE"
cp:     .res 2                  ; (puts)
dp:     .res 2                  ; (puts: where on the screen)
det_p:  .res 2                  ; (app.inc: detect.inc, !R)
        .segment "ZPX": zeropage ; $57-$5C, BASIC's FP scratch (tasks.cfg)
pz:     .res 6                  ; (popup.inc's PU_ZP)
PU_ZP = pz

        .segment "LOADADDR"
        .word $0801

        .include "tasks.r64.inc"       ; (its resource lines: an app, TASKS.R64)
        .segment "EXEHDR"               ; 10 SYS ..., then the letters
        prog_info "+PNCEIDGKH !R #T"

        .segment "CODE"

start:  jsr pin                 ; (first: the file as it was loaded)
        jsr sys_init            ; what quit gives back (app.inc)
        lda VIC_MEMSETUP        ; the ROM's upper case and graphics set
        and #$F1
        ora #$04
        sta VIC_MEMSETUP
        lda #COL_INK            ; (the glyphs in reversed cells)
        sta VIC_BG0
        lda #0
        sta mb_prev
        sta NDX
        sta sel
        sta pu_hook+1           ; (popup.inc: no hook)
        jsr mouse_init
        jsr mouse_irq_on        ; its IRQ: the pointer once a frame
        jsr draw_screen
        jsr list
        ldx #t_help-t_msg
        jsr status

loop:   jsr poll
        bcc loop
quit:   jmp sys_quit            ; the machine as it was (app.inc)

APP_QUITFX = $4000              ; the TV off on quitting: 6 pages lent
        .include "app.inc"

; ok: carry clear when xdos64 with API 14 and its REU code are there
ok:     lda XSIG
        cmp #'X'
        bne @no
        lda XSIG+1
        cmp #'U'
        bne @no
        lda rxc_ok
        beq @no
        php
        sei
        lda R6510
        pha
        lda #$35
        sta R6510
        ldx XU_LIB+2
        pla
        sta R6510
        plp
        cpx #14
        bcc @no
        clc
        rts
@no:    sec
        rts

; list: the frames from su_ask (SUA_LIST) into buf, the kept ones' slots
; into idx (n of them), then drawn; carry set: none (A the message)
list:   lda #0
        sta n
        jsr ok
        bcc :+
        ldx #t_need-t_msg
        bne @say
:       lda #SUA_LIST
        ldx #<buf
        ldy #>buf
        sei
        xcall "su_ask"
        cli
        bcc :+
        ldx #t_part-t_msg
        bne @say
:       sta slots
        lda #<buf
        sta cp
        lda #>buf
        sta cp+1
        ldx #0
@l:     ldy #SUH_STATE
        lda (cp),y
        cmp #SUS_KEPT
        bne :+
        txa
        ldy n
        sta idx,y
        inc n
:       lda cp
        clc
        adc #SUH_N
        sta cp
        bcc :+
        inc cp+1
:       inx
        cpx slots
        bne @l
        lda sel                 ; the chosen one still in the list
        cmp n
        bcc :+
        lda n
        beq :+
        sbc #1                  ; (C set)
:       sta sel
        ldx #t_none-t_msg
        lda n
        beq @say
        jmp draw_list
@say:   stx msg_x
        jsr clear_list
        ldx msg_x
        lda #<(SCREEN+LIST_ROW*40+1)
        sta dp
        lda #>(SCREEN+LIST_ROW*40+1)
        sta dp+1
        jsr putm
        sec
        rts

; poll: a key, the mouse; carry set: quit
poll:   lda STKEY               ; RUN/STOP: quit
        cmp #$7F
        bne :+
        sec
        rts
:       jsr GETIN
        bne :+
        jsr mouse               ; a click: as its key
        bcs :+
        clc
        rts
:
poll_key:
        cmp #'Q'
        beq @quit
        cmp #KEY_CBM_Q
        beq @quit
        cmp #KEY_CLOSE
        beq @quit
        cmp #KEY_DOWN
        bne :+
        ldx sel
        inx
        cpx n
        bcs @r
        stx sel
        bcc @draw
:       cmp #KEY_UP
        bne :+
        ldx sel
        beq @r
        dex
        stx sel
        bpl @draw
:       cmp #KEY_RETURN
        beq resume
        cmp #'R'
        beq resume
        cmp #KEY_DEL
        beq drop
        cmp #'D'
        beq drop
        cmp #'I'
        bne :+
        jmp info
:       cmp #KEY_MENU
        bne :+
        jmp menu_key
:       cmp #KEY_RMENU
        bne @r
        jmp menu_ptr
@r:     clc
        rts
@draw:  jsr draw_list
        clc
        rts
@quit:  sec
        rts

; resume: the chosen frame back (su_ask SUA_RESUME: no return when it is);
; refused: why, on the status line
resume: lda n
        beq @r
        ldx sel
        lda idx,x
        tax
        lda #SUA_RESUME
        sei
        xcall "su_ask"
        cli
        ldx #t_stack-t_msg      ; (back: refused)
        cmp #SUE_STACK
        beq :+
        ldx #t_bad-t_msg
:       jsr status
@r:     clc
        rts

; drop: asked first, on the status line (Y drops)
drop:   lda n
        beq @r
        ldx #t_drop-t_msg       ; DROP KLING? IT CANNOT BE BROUGHT BACK (Y/N)
        jsr status
        ldx sel                 ; the name after DROP
        jsr entry
        ldy #SUH_NLEN
        lda (cp),y
        cmp #17
        bcc :+
        lda #16
:       sta tmp
        lda #<(SCREEN+STA_ROW*40+6)
        sta dp
        lda #>(SCREEN+STA_ROW*40+6)
        sta dp+1
        ldx #0
@nm:    cpx tmp
        beq @q
        txa
        clc
        adc #SUH_NAME
        tay
        lda (cp),y
        jsr scr_rev
        stx tmp+1
        ldy tmp+1
        sta (dp),y
        inx
        bne @nm
@q:     lda #'?'+$80
        ldy tmp
        sta (dp),y
:       jsr GETIN
        beq :-
        cmp #'Y'
        bne @no
        ldx sel
        lda idx,x
        tax
        lda #SUA_DROP
        sei
        xcall "su_ask"
        cli
        jsr list
@no:    ldx #t_help-t_msg
        jsr status
@r:     clc
        rts

; entry: cp at the list's entry X (idx's slot in buf)
entry:  lda idx,x
        ldx #0
        stx cp+1
        ldx #5                  ; x SUH_N (32)
:       asl a
        rol cp+1
        dex
        bne :-
        clc
        adc #<buf
        sta cp
        lda cp+1
        adc #>buf
        sta cp+1
        rts

; info: the chosen frame's registers on the status line (the header's
; PC, A, X, Y, S, P and the CPU port, at the key)
info:   lda n
        beq @r
        ldx #t_info-t_msg       ; PC .... A .. X .. Y .. S .. P .. 01 ..
        jsr status
        ldx sel
        jsr entry
        ldx #0
@f:     ldy i_ofs,x
        lda (cp),y
        cpx #5                  ; (S: the header's is after the handler's
        bne @s                  ;  10 bytes, the NMI's and its pushes)
        clc
        adc #10
@s:     stx tmp
        ldy i_col,x
        ldx #0                  ; (hex: to lbuf, Y kept)
        jsr hex
        lda lbuf
        jsr scr_rev
        sta SCREEN+STA_ROW*40,y
        lda lbuf+1
        jsr scr_rev
        sta SCREEN+STA_ROW*40+1,y
        ldx tmp
        inx
        cpx #8
        bne @f
@r:     clc
        rts

; The pop-up menu (popup.inc): the right button at the pointer, SHIFT +
; RETURN under the chosen row; RESUME, DROP, INFO, QUIT (as their keys)
menu_ptr:
        lda #MB_RIGHT
        sta pu_btn
        lda #<mn_menu
        ldx #>mn_menu
        ldy #$FF
        jsr popup_ptr
        jmp mn_done
menu_key:
        lda #0
        sta pu_btn
        lda sel
        clc
        adc #LIST_ROW+1
        sta pu_r
        lda #3
        sta pu_c
        lda #<mn_menu
        ldx #>mn_menu
        ldy #0
        jsr popup
mn_done:
        php
        tax
        lda in_p1               ; (the buttons as they are now)
        and #MB_LEFT|MB_RIGHT
        sta mb_prev
        txa
        plp
        bcs @r
        tax
        lda mn_key,x
        jmp poll_key
@r:     clc
        rts

; pu_tick: a frame while the menu is open (popup.inc): the IRQ moves the
; pointer; the buttons read
pu_tick:
:       lda VIC_RASTER
        cmp #250
        bne :-
:       lda VIC_RASTER
        cmp #250
        beq :-
        jsr mouse_get
        lda in_p1
        and #MB_LEFT|MB_RIGHT
        beq :+
        lda #0
        sta NDX
:       rts

; mouse: the pointer follows the mouse; a click on a row chooses it, on a
; button: carry set, A its key; on the close box KEY_CLOSE
mouse:  jsr mouse_get
        lda mdx                 ; (mouse_get: the IRQ moved the pointer)
        ora mdy
        beq @still
        lda mouse_on
        bne @still
        inc mouse_on
        jsr pointer_on
@still: lda in_p1               ; the buttons pressed now (not before)
        and #MB_LEFT|MB_RIGHT
        tax
        eor mb_prev
        stx mb_prev
        sta tmp
        txa
        and tmp
        beq @no
        lda mouse_on
        beq @no
        txa
        and tmp
        and #MB_LEFT
        sta tmp+1               ; (0: the right button alone)
        jsr mouse_cell
        lda tmp+1
        bne @left
        lda mc_row              ; the right button: on a row, it chosen;
        sec                     ;  the menu at the pointer
        sbc #LIST_ROW
        bcc :+
        cmp n
        bcs :+
        sta sel
        jsr draw_list
:       lda #KEY_RMENU
        sec
        rts
@left:  lda mc_row
        bne :+
        lda mc_col              ; the close box
        bne @no
        lda #KEY_CLOSE
        sec
        rts
:       cmp #BAR_ROW
        bne @row
        ldx mc_col
        lda bar_key,x           ; the button there (0: none)
        beq @no
        sec
        rts
@row:   sec                     ; a row of the list: chosen
        sbc #LIST_ROW
        bcc @no
        cmp n
        bcs @no
        sta sel
        jsr draw_list
@no:    clc
        rts

; draw_screen: paper; the title bar (the close box, the title, stripes),
; the button bar and the status line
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
        lda #COL_FRAME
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
        ldx #t_title-t_msg
        jsr putm
        ldx #39
        lda #COL_BTN
:       sta COLRAM+STA_ROW*40,x
        dex
        bpl :-
        ; (on to draw_bar)

; draw_bar: the button bar: ^ the next letter a key's, a space the paper
draw_bar:
        ldx #0                  ; X: the text, Y: the column
        ldy #0
        stx key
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
        lda #CH_BLOCK           ; between buttons: the paper, no key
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
@rest:  lda #CH_BLOCK           ; the rest of the row: paper
        sta SCREEN+BAR_ROW*40,y
        lda #COL_PAPER
        sta COLRAM+BAR_ROW*40,y
        lda #0
        sta bar_key,y
        iny
        cpy #40
        bcc @rest
        rts

; clear_list: rows LIST_ROW to 23 paper
clear_list:
        lda #<(SCREEN+LIST_ROW*40)
        sta dp
        lda #>(SCREEN+LIST_ROW*40)
        sta dp+1
        ldx #STA_ROW-LIST_ROW
@r:     ldy #39
:       lda #CH_BLOCK
        sta (dp),y
        dey
        bpl :-
        lda dp+1                ; (the colour: the same place in $D800)
        pha
        clc
        adc #>(COLRAM-SCREEN)
        sta dp+1
        ldy #39
        lda #COL_PAPER
:       sta (dp),y
        dey
        bpl :-
        pla
        sta dp+1
        lda dp
        clc
        adc #40
        sta dp
        bcc :+
        inc dp+1
:       dex
        bne @r
        rts

; draw_list: one row a frame: NAME (16)  HH:MM:SS  $PC, the chosen one in
; COL_SEL
draw_list:
        jsr clear_list
        lda #<(SCREEN+LIST_ROW*40)
        sta dp
        lda #>(SCREEN+LIST_ROW*40)
        sta dp+1
        lda #0
        sta row
@row:   ldx row
        cpx n
        bne :+
        rts
:       jsr entry
        ldx #37                 ; the row's text: spaces, then filled in
        lda #' '
:       sta lbuf,x
        dex
        bpl :-
        ldy #SUH_NLEN
        lda (cp),y
        cmp #17
        bcc :+
        lda #16
:       tax
        beq @tod
:       txa
        clc
        adc #SUH_NAME-1
        tay
        lda (cp),y
        sta lbuf,x              ; (lbuf+1 on: the name)
        dex
        bne :-
@tod:   ldy #SUH_TOD            ; the time: hours (bit 7 PM), minutes,
        lda (cp),y              ;  seconds, BCD
        and #$1F
        ldx #19
        jsr bcd
        lda #':'
        sta lbuf+21
        iny
        lda (cp),y
        ldx #22
        jsr bcd
        lda #':'
        sta lbuf+24
        iny
        lda (cp),y
        ldx #25
        jsr bcd
        ldy #SUH_TOD
        lda (cp),y
        bpl :+
        lda #'P'
        sta lbuf+27
:       lda #'$'                ; where it stopped
        sta lbuf+30
        ldy #SUH_PC+1
        lda (cp),y
        ldx #31
        jsr hex
        dey
        lda (cp),y
        ldx #33
        jsr hex
        ldy #37                 ; to the screen, reversed, in its colour
:       lda lbuf,y
        jsr scr_rev
        sta (dp),y
        dey
        bpl :-
        lda dp+1
        pha
        clc
        adc #>(COLRAM-SCREEN)
        sta dp+1
        ldx #COL_PAPER
        lda row
        cmp sel
        bne :+
        ldx #COL_SEL
:       txa
        ldy #39
:       sta (dp),y
        dey
        bpl :-
        pla
        sta dp+1
        lda dp
        clc
        adc #40
        sta dp
        bcc :+
        inc dp+1
:       inc row
        jmp @row

; bcd, hex: A's two digits to lbuf+X (Y kept)
bcd:
hex:    pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr @d
        pla
        and #$0F
@d:     cmp #10
        bcc :+
        adc #'A'-10-'0'-1
:       adc #'0'
        sta lbuf,x
        inx
        rts

; status: the text at t_msg + X on the status line
status: ldy #39
        lda #CH_BLOCK
:       sta SCREEN+STA_ROW*40,y
        dey
        bpl :-
        lda #<(SCREEN+STA_ROW*40+1)
        sta dp
        lda #>(SCREEN+STA_ROW*40+1)
        sta dp+1
        ; (on to putm)

; putm: the text at t_msg + X ($00 at its end) on the screen at dp,
; reversed (the cell the colour RAM's)
putm:   ldy #0
:       lda t_msg,x
        beq :+
        jsr scr_rev
        sta (dp),y
        inx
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

; pin: TASKS kept in the REU, as it was loaded ($0801 to its end), as the
; block "^" + its name (BUF up to COUNT), as CHOOSE is: xdos64's xc_get
; finds it there (no xdos64, no REU, no room: not kept, no harm)
pin:    lda BUF                 ; (a token: run from BASIC)
        bmi @r
        lda XSIG
        cmp #'X'
        bne @r
        lda XSIG+1
        cmp #'U'
        bne @r
        lda rxc_ok
        beq @r
        ldx COUNT
        beq @r
        cpx #16
        bcs @r
        lda #'^'
        sta rx_name
:       lda BUF-1,x
        sta rx_name,x
        dex
        bne :-
        ldx COUNT
        inx
        stx rx_nlen
        lda #<MEM_TPA
        sta rx_start
        lda #>MEM_TPA
        sta rx_start+1
        lda #<FILE_END
        sta rx_end
        lda #>FILE_END
        sta rx_end+1
        xcall "rx_put"
@r:     rts

PORTS_IRQ = 1                   ; the pointer moved by the IRQ (mouse_frame)
PORTS_IRQ_OWN = 1               ;  (mouse_irq_on: its raster IRQ)
        .include "ports.inc"

        .segment "RODATA"
bar:    .byte " ^RESUME ^DROP ^QUIT", 0
t_msg:
t_title: .byte "TASKS  V", TASKS_VERSION, " ", 0
t_help:  .byte "CTRL+RESTORE IN A PROGRAM SUSPENDS IT", 0
t_none:  .byte "NO PROGRAM SUSPENDED", 0
t_need:  .byte "NEEDS XDOS64 0.28 AND AN REU", 0
t_part:  .byte "NO SUSPEND PARTITION IN THE REU", 0
t_stack: .byte "NO STACK ROOM: DROP ONLY", 0
t_bad:   .byte "NOT KEPT: DROP ONLY", 0
t_drop:  .byte "DROP                   (Y/N)", 0
t_info:  .byte "PC      A    X    Y    S    P    01", 0
        .assert * - t_msg <= 256, error, "putm: the texts in 256 bytes"

; info's fields: the entry's bytes, their columns on the status line
i_ofs:   .byte SUH_PC+1, SUH_PC, SUH_S+1, SUH_S+2, SUH_S+3, SUH_S, SUH_S+4, SUH_01
i_col:   .byte 4, 6, 11, 16, 21, 26, 31, 37

; the menu (popup.inc's form: N, W, the items in the ROM font's codes)
.macro rtext t
  .repeat .strlen(t), i
    .byte (.strat(t, i) & $3F) | $80
  .endrepeat
        .byte 0
.endmacro
mn_menu: .byte 4, 8
        rtext "RESUME"
        rtext "DROP"
        rtext "INFO"
        rtext "QUIT"
mn_key:  .byte KEY_RETURN, KEY_DEL, 'I', 'Q'

PU_MODE = PU_HYBRID
        .segment "CODE"
        .include "popup.inc"

        .segment "BSS"
buf:     .res SU_MAX * SUH_N    ; SUA_LIST's answer
idx:     .res SU_MAX            ; the kept frames' slots
lbuf:    .res 38                ; a row's text
n:       .res 1                 ; frames listed
slots:   .res 1
sel:     .res 1                 ; the chosen one (0 to n-1)
row:     .res 1
msg_x:   .res 1
tmp:     .res 2
key:     .res 1
kcol:    .res 1
mb_prev: .res 1                 ; the buttons, as last seen
bar_key: .res 40                ; the key of the button in each column
pc_t:    .res 1                 ; (ports.inc)
pc_w:    .res 1
