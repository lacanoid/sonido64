; ===========================================================================
; prefs - PREFERENCES: the system's tiny preferences, set, used, saved
; (docs/PREFERENCES.md)
;
;   PREFS           until USE, SAVE, QUIT, REBOOT, the close box, Q or
;                   RUN/STOP
;
; The 8 bytes of KEEP_TINY that hold them (common/prefs.inc: KEEP_MARK to
; KEEP_PREFS) are read into a working copy, shown a setting a row, and
; changed there: the cursor keys choose a row (up, down) and step its value
; (right, SPACE, RETURN, +: on; left, -: back), a click on a row steps it.
; USE (U) puts them in KEEP and closes PREFS: every program takes them from
; there until the power goes off (the colours on the way back to BASIC,
; the pointer's colour, the key repeat at once, TURBO in Minibench); the
; user (0.01): "SAVE AND USE SHOULD CLOSE PREFS". SAVE (S) uses them
; and writes them into the boot sector of the drive PREFS came from (run64's,
; track 1 sector 0: the colours at bytes 18-20, ours at $1A-$21 after the
; mark; common/prefs.inc, bb_write), so the shell takes them at the next
; start after a power-off. A disk without run64's sector, a boot name too
; long for our bytes, a write-protected disk: said so, used only, and
; PREFS stays; saved: SAVED for a second, then closed. QUIT (Q) leaves
; without using what was not used. REBOOT (R, at the right; the user:
; "PERHAPS A REBOOT BUTTON, RIGHT SIDE") uses them and starts BOOT64 again
; from PREFS's drive, as after a reset: READY unhooked, the launcher in
; the tape buffer (KEEP stays, as through a reset), BOOT64 then the shell
; (and the core) as KEEP says.
;
; In the ROM font, light or dark (theme.inc), as KEYS and CLOCK.
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 1                 ; the ROM's upper case and graphics set
        .include "glyphs.inc"

.define PREFS_VERSION "0.02"

SCREEN  = $0400
COLRAM  = $D800
VIC_RASTER = $D012
VIC_MEMSETUP = $D018
VIC_BORDER = $D020
VIC_BG0    = $D021
FRAME_LINE = 251
CH_BLOCK = $A0                  ; a reversed space: the cell all colour
CIA1_PRA = $DC00                ; (ports.inc)
SPR_DATA = $3F00                ; the pointer's sprite (ports.inc)
KEY_CLOSE = $FF
IT_ROW   = 2                    ; the first setting's row
LBL_COL  = 2
SW_COL   = 22                   ; a colour's swatch (2 cells)
VAL_COL  = 25                   ; the value (a button, VAL_W)
VAL_W    = 9
HINT_ROW = 19
BTN_ROW  = 22
STA_ROW  = 24
PREFS_SECTOR = sector           ; (common/prefs.inc: the boot sector's start)
PREFS_WRITE = 1
        .pushseg                ; (bb_read, bb_write, prefs_ok, prefs_repeat:
        .segment "RODATA"       ;  its names first, its code after CODE)
        .include "prefs.inc"
        .popseg

        .segment "ZEROPAGE"
cp:     .res 2                  ; a text
dp:     .res 2                  ; the screen
ep:     .res 2                  ; the colour RAM

        .segment "LOADADDR"
        .word $0801

        .include "prefs.r64.inc"        ; (its resource lines: an app, PREFS.R64)
        .segment "EXEHDR"
        prog_info "+PNCEIDGKH #T"

        .segment "CODE"

start:  jsr sys_init            ; what quit gives back (app.inc)
        lda VIC_MEMSETUP        ; the ROM's upper case and graphics set
        and #$F1
        ora #$04
        sta VIC_MEMSETUP
        lda #$80                ; (no SHIFT + C= switch)
        sta MODE
        lda #COL_INK
        sta VIC_BG0
        ldx #(vars_end - vars) - 1
        lda #0
:       sta vars,x
        dex
        bpl :-
        sta NDX
        lda FA                  ; the drive PREFS came from (8 if lower)
        cmp #8
        bcs :+
        lda #8
:       sta drv
        jsr prefs_ok            ; KEEP's, or (no shell set them) as found
        bcc @found
        ldx #7
:       lda KEEP_MARK,x
        sta pv,x
        dex
        bpl :-
        bmi @go
@found: lda #BB_P               ; (pv: 0 but these)
        sta pv
        lda qu_vic+5            ; the background as sys_init found it,
        and #$0F                ;  the border
        sta pv+5
        lda qu_vic+4
        asl a
        asl a
        asl a
        asl a
        ora pv+5
        sta pv+5
        lda qu_color            ; the text colour, the theme's pointer
        asl a
        asl a
        asl a
        asl a
        ora #COL_POINTER
        sta pv+6
        lda #1 | (THEME_IS_DARK * KP_DARK) ; TURBO AUTO
        sta pv+7
@go:    jsr mouse_init
        jsr draw_screen

loop:   lda VIC_RASTER          ; once a frame, below the screen
        cmp #FRAME_LINE
        bne loop
:       cmp VIC_RASTER
        beq :-
        jsr GETIN
.ifdef FEEDBACK
        jsr fb_key              ; C= + B, a click on the @: feedback
.endif
        beq :+
        jsr key
        bcs quit
        bcc loop
:       jsr mouse
        bcc loop
        cmp #KEY_CLOSE
        beq quit
        jsr key
        bcc loop
quit:   jmp sys_quit            ; the machine as it was (app.inc)

; key: A = a key (or a button's first letter): carry set to quit
key:    ldx #nkeys-1
:       cmp keys,x
        beq @f
        dex
        bpl :-
        clc
        rts
@f:     txa
        asl a
        tax
        lda acts+1,x
        pha
        lda acts,x
        pha
        rts                     ; (the action; clc, or sec to quit)

keys:   .byte $11, $91, $1D, ' ', $0D, '+', $9D, '-', 'U', 'S', 'Q', $03, 'R'
nkeys = * - keys
acts:   .word k_down-1, k_up-1, k_on-1, k_on-1, k_on-1, k_on-1, k_back-1, k_back-1
        .word k_use-1, k_save-1, k_quit-1, k_quit-1, k_reboot-1

k_quit: sec
        rts

; k_reboot: R, REBOOT: used, then BOOT64 from PREFS's drive, as after a
; reset: the machine as it was (sys_back), READY BASIC's own again (no
; shell's hook), the launcher to the tape buffer; it loads BOOT64 to the
; start of BASIC and RUNs it, and BOOT64 starts the shell (and the core)
; as KEEP says. KEEP stays, as through a reset
k_reboot:
        jsr use
        jsr sys_back
        lda #<NERROR
        sta IERROR
        sta k_old
        lda #>NERROR
        sta IERROR+1
        sta k_old+1
        ldx #0                  ; the launcher to the tape buffer
:       lda __LAUNCH_LOAD__,x
        sta __LAUNCH_RUN__,x
        inx
        cpx #<__LAUNCH_SIZE__
        bne :-
        ldy #t_boot_n-1         ; the program: BOOT64, no arguments
:       lda t_boot,y
        sta BUF,y
        dey
        bpl :-
        ldy #t_boot_n
        sty k_len
        sty COUNT
        lda #0
        sta BUF,y
        sta k_shlen             ; (no shell to go back to: BOOT64 sets it)
        lda drv
        sta k_dev
        sta k_shdev
        ldx #$FA                ; a fresh stack for BASIC
        txs
        jmp l_run
t_boot: .byte "BOOT64"
t_boot_n = * - t_boot

k_down: ldx sel
        inx
        cpx #NIT
        bcc :+
        ldx #0
:       jmp choose
k_up:   ldx sel
        dex
        bpl :+
        ldx #NIT-1
:       jmp choose

; choose: row X chosen (the old one drawn plain)
choose: lda sel
        stx sel
        tax
        jsr draw_item
        ldx sel
        jsr draw_item
        clc
        rts

; k_on, k_back: the chosen setting's value on one, back one (round)
k_on:   jsr get_val
        clc
        adc #1
        cmp it_n,x
        bcc set_val
        lda #0
        beq set_val
k_back: jsr get_val
        sec
        sbc #1
        bcs set_val
        lda it_n,x
        sbc #0                  ; (carry clear: n - 1)
; set_val: A = the chosen setting's new value, into pv; drawn
set_val:
        ldx sel
        ldy it_sh,x
:       dey                     ; A << shift, the mask too
        bmi :+
        asl a
        asl tmask
        bpl :-
        bmi :-
:       sta tval
        ldy it_byte,x
        lda tmask
        eor #$FF
        and pv,y
        ora tval
        sta pv,y
        jsr draw_item
        lda #0                  ; (the status line: what was said is old)
        jsr status
        clc
        rts

; get_val: X = sel: A = its value (tmask: its mask, not shifted)
get_val:
        ldx sel
        lda it_mask,x
        sta tmask
        ldy it_byte,x
        lda pv,y
        ldy it_sh,x
:       dey
        bmi :+
        lsr a
        bpl :-
:       and tmask
        rts

; k_use: U, USE: into KEEP (every program has them till the power goes
; off); the key repeat at once; then PREFS closes
k_use:  jsr use
        sec
        rts
use:    ldx #7
:       lda pv,x
        sta KEEP_MARK,x
        dex
        bpl :-
        jmp prefs_repeat

; k_save: S, SAVE: used, and into the boot sector of PREFS's drive
k_save: jsr use
        lda #msg_saving-msgs
        jsr status
        lda drv
        jsr bb_read             ; run64's sector?
        bcc :+
        lda #msg_nosec-msgs
        bne @say
:       ldx #BB_MARK-BB_NAME-1  ; its name ends before our bytes
:       lda sector+BB_NAME,x
        beq :+
        dex
        bpl :-
        lda #msg_long-msgs
        bne @say
:       lda pv+5                ; run64's colours: background, text,
        and #$0F                ;  border
        sta sector+BB_BG
        lda pv+6
        lsr a
        lsr a
        lsr a
        lsr a
        sta sector+BB_FG
        lda pv+5
        lsr a
        lsr a
        lsr a
        lsr a
        sta sector+BB_EXC
        ldx #BB_OURS_N-1        ; ours, the mark first
:       lda pv,x
        sta sector+BB_MARK,x
        dex
        bpl :-
        jsr bb_write
        bcs :+
        lda #msg_saved-msgs     ; saved: said for a second, then closed
        jsr status
        lda #50
        sta tmp_n
@w:     lda VIC_RASTER
        cmp #FRAME_LINE
        bne @w
@w2:    cmp VIC_RASTER
        beq @w2
        dec tmp_n
        bne @w
        sec
        rts
:
        lda bb_st               ; "26": write protected
        cmp #'2'
        bne :+
        lda bb_st+1
        cmp #'6'
        bne :+
        lda #msg_wp-msgs
        bne @say
:       lda #msg_err-msgs
@say:   jsr status
        clc
        rts

; ---------------------------------------------------------------------------
; Drawing

; row_at: dp, ep = row X, column Y of the screen and the colour RAM
row_at: lda row_lo,x
        sta dp
        sta ep
        lda row_hi,x
        sta dp+1
        clc
        adc #>(COLRAM - SCREEN)
        sta ep+1
        tya
        clc
        adc dp
        sta dp
        sta ep
        bcc :+
        inc dp+1
        inc ep+1
:       rts

; puts_at: the text at cp ($00 at its end, ASCII) at row X, column Y
puts_at:
        jsr row_at
        ldy #0
:       lda (cp),y
        beq :+
        jsr scr_rev
        sta (dp),y
        iny
        bne :-
:       rts

; puts: A/Y the text, at row X column 0 ... (Y after it in tcol)
puts:   sta cp
        sty cp+1
        ldy tcol
        jmp puts_at

; scr_rev: ASCII to a reversed screen code
scr_rev:
        cmp #$40
        bcc :+
        and #$3F
:       ora #$80
        rts

; fill_row: row X, columns Y to 39: colour A (the screen's cells CH_BLOCK)
fill_row:
        pha
        jsr row_at
        pla
:       sta (ep),y
        pha
        lda #CH_BLOCK
        sta (dp),y
        pla
        iny
        cpy #40
        bcc :-
        rts

draw_screen:
        ldx #24
:       ldy #0
        lda #COL_PAPER
        jsr fill_row
        dex
        bpl :-
        lda #COL_FRAME
        sta VIC_BORDER
        ldx #39                 ; the title bar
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
        ldx #0
        ldy #2
        lda #<txt_title
        sta cp
        lda #>txt_title
        sta cp+1
        jsr puts_at
.ifdef FEEDBACK
        jsr fb_icon             ; the @ in the title bar's corner
.endif
        ldx #NIT-1              ; the settings
:       txa
        pha
        jsr draw_item
        pla
        tax
        dex
        bpl :-
        ldy #1
        sty tcol
        ldx #HINT_ROW
        lda #<txt_hint1
        ldy #>txt_hint1
        jsr puts
        ldx #HINT_ROW+1
        lda #<txt_hint2
        ldy #>txt_hint2
        jsr puts
        lda #0
        sta tcol
        ldx #BTN_ROW            ; the buttons
        lda #<txt_btns
        ldy #>txt_btns
        jsr puts
        ldy #NBTN-1             ; each button's cells, its padding too
@bt:    lda btn_r,y
        sta tmp_n
        ldx btn_l,y
        lda #COL_BTN
:       sta COLRAM+BTN_ROW*40,x
        cpx tmp_n               ; (the last: carry set)
        inx
        bcc :-
        dey
        bpl @bt
        lda #0
        ; (falls into status)

; status: the message at msgs+A on the status line (0: none); "#" in it
; the drive's number, "%" the drive's answer's two digits
status: pha
        ldx #STA_ROW
        ldy #0
        lda #COL_BTN
        jsr fill_row
        pla
        tax
        ldy #1
@c:     lda msgs,x
        beq @r
        cmp #'#'
        bne @pc
        stx tx
        jsr drv_num
        ldx tx
        jmp @n
@pc:    cmp #'%'
        bne @ch
        lda bb_st
        jsr scr_rev
        sta (dp),y
        iny
        lda bb_st+1
@ch:    jsr scr_rev
        sta (dp),y
        iny
@n:     inx
        bne @c
@r:     rts

; drv_num: the drive's number at (dp),Y (Y on)
drv_num:
        lda drv
        ldx #'0'-1
        sec
:       inx
        sbc #10
        bcs :-
        adc #'0'+10
        pha
        txa
        cmp #'0'
        beq :+
        jsr scr_rev
        sta (dp),y
        iny
:       pla
        jsr scr_rev
        sta (dp),y
        iny
        rts

; draw_item: setting X's row: its label (on COL_SEL when chosen), a
; colour's swatch, its value as a button
draw_item:
        stx ti
        txa
        clc
        adc #IT_ROW
        sta trow
        lda #COL_PAPER
        ldx ti
        cpx sel
        bne :+
        lda #COL_SEL            ; (the chosen one)
:       ldx trow
        ldy #0
        jsr fill_row
        ldx ti
        lda it_lbl_lo,x
        sta cp
        lda it_lbl_hi,x
        sta cp+1
        ldx trow
        ldy #LBL_COL
        jsr puts_at
        lda sel                 ; its value
        pha
        lda ti
        sta sel
        jsr get_val
        sta tval
        pla
        sta sel
        ldx ti
        lda it_txt,x
        cmp #T_COL              ; a colour: the swatch
        bne :+
        ldx trow
        ldy #SW_COL
        jsr row_at
        lda tval
        ldy #0
        sta (ep),y
        iny
        sta (ep),y
        ldx ti
:       lda it_txt,x            ; the value's text (vtxt, 8 bytes each)
        clc
        adc tval
        ldy #0
        sty cp+1
        asl a
        rol cp+1
        asl a
        rol cp+1
        asl a
        rol cp+1
        adc #<vtxt              ; (carry clear)
        sta cp
        lda cp+1
        adc #>vtxt
        sta cp+1
        ldx trow                ; a button: a space, the text, a space
        ldy #VAL_COL
        jsr row_at
        ldy #0
        lda #CH_BLOCK
        sta (dp),y
        ldx #COL_BTN
:       txa
        sta (ep),y
        lda (cp),y
        jsr scr_rev
        iny
        sta (dp),y
        cpy #VAL_W-2
        bcc :-
        txa
        sta (ep),y
        iny
        sta (ep),y
        lda #CH_BLOCK
        sta (dp),y
        rts

; ---------------------------------------------------------------------------
; The mouse (as KEYS): a click on a row chooses it and steps it on; on a
; button or the close box: carry set, A its key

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
@still: lda in_p1
        and #MB_LEFT
        tax
        eor mb_prev
        stx mb_prev
        beq @no                 ; no change
        txa
        beq @no                 ; (let go)
        lda mouse_on
        beq @no
        jsr mouse_cell
        lda mc_row
        bne :+
        lda mc_col              ; the close box
        bne @no
        lda #KEY_CLOSE
        sec
        rts
:       cmp #BTN_ROW
        bne @item
        ldx #NBTN-1             ; a button (its padding too): its key
:       lda mc_col
        cmp btn_l,x
        bcc :+
        lda btn_r,x
        cmp mc_col
        bcc :+
        lda btn_k,x
        sec
        rts
:       dex
        bpl :--
        bmi @no
@item:  sec
        sbc #IT_ROW
        cmp #NIT
        bcs @no
        tax
        jsr choose
        jsr k_on
@no:    clc
        rts

; ---------------------------------------------------------------------------
; The settings: where each is in pv (KEEP_MARK's 8 bytes: 0 the mark, 3
; KEEP_DRIVE, 4 KEEP_PREFS2, 5-6 KEEP_COLS, 7 KEEP_PREFS), its bits, its
; values' texts (vtxt, from it_txt)

T_COL   = 0                     ; vtxt's entries
T_TURBO = 16
T_OFFON = 19
T_ONOFF = 21
T_THEME = 23
T_PORT  = 25
T_SHELL = 27
T_SPEED = 31
T_DCLK  = 35
T_REP   = 39
T_DRV   = 42

; the settings, in the order shown: pv's byte, the field's shift, its
; values, their first text, its mask (not shifted), its label
it_byte: .byte 5, 5, 6, 6, 7, 7, 7, 7, 7, 7, 7, 4, 4, 4, 4, 3
NIT = * - it_byte
it_sh:   .byte 4, 0, 4, 0, 0, 2, 3, 4, 5, 6, 7, 0, 2, 4, 6, 0
it_n:    .byte 16, 16, 16, 16, 3, 2, 2, 2, 2, 2, 2, 4, 4, 4, 3, 16
it_txt:  .byte T_COL, T_COL, T_COL, T_COL, T_TURBO, T_OFFON, T_OFFON
         .byte T_ONOFF, T_THEME, T_OFFON, T_PORT, T_SHELL, T_SPEED
         .byte T_DCLK, T_REP, T_DRV
it_mask: .byte 15, 15, 15, 15, 3, 1, 1, 1, 1, 1, 1, 3, 3, 3, 3, 15
it_lbl_lo:
        .byte <l_border, <l_bg, <l_text, <l_ptr, <l_turbo, <l_act, <l_core
        .byte <l_snd, <l_theme, <l_80, <l_port, <l_shell, <l_speed, <l_dclk
        .byte <l_rep, <l_drive
it_lbl_hi:
        .byte >l_border, >l_bg, >l_text, >l_ptr, >l_turbo, >l_act, >l_core
        .byte >l_snd, >l_theme, >l_80, >l_port, >l_shell, >l_speed, >l_dclk
        .byte >l_rep, >l_drive
        .assert it_sh - it_byte = NIT .and it_n - it_sh = NIT .and it_lbl_hi - it_lbl_lo = NIT, error, "the settings' tables"

l_border: .byte "BORDER", 0
l_bg:     .byte "BACKGROUND", 0
l_text:   .byte "TEXT", 0
l_ptr:    .byte "MOUSE POINTER", 0
l_turbo:  .byte "TURBO (ULTIMATE 64)", 0
l_act:    .byte "BORDER WHEN BUSY", 0
l_core:   .byte "LOAD THE CORE", 0
l_snd:    .byte "SYSTEM SOUNDS", 0
l_theme:  .byte "THEME", 0
l_80:     .byte "80 COLUMNS (C128)", 0
l_port:   .byte "MOUSE IN", 0
l_shell:  .byte "SHELL AT START", 0
l_speed:  .byte "MOUSE SPEED", 0
l_dclk:   .byte "DOUBLE-CLICK", 0
l_rep:    .byte "KEY REPEAT", 0
l_drive:  .byte "DEFAULT DRIVE", 0

vtxt:   .byte "BLACK  ", 0, "WHITE  ", 0, "RED    ", 0, "CYAN   ", 0
        .byte "PURPLE ", 0, "GREEN  ", 0, "BLUE   ", 0, "YELLOW ", 0
        .byte "ORANGE ", 0, "BROWN  ", 0, "PINK   ", 0, "D.GREY ", 0
        .byte "GREY   ", 0, "L.GREEN", 0, "L.BLUE ", 0, "L.GREY ", 0
        .byte "OFF    ", 0, "AUTO   ", 0, "ON     ", 0     ; T_TURBO
        .byte "OFF    ", 0, "ON     ", 0                   ; T_OFFON
        .byte "ON     ", 0, "OFF    ", 0                   ; T_ONOFF
        .byte "LIGHT  ", 0, "DARK   ", 0                   ; T_THEME
        .byte "PORT 1 ", 0, "PORT 2 ", 0                   ; T_PORT
        .byte "BENCH  ", 0, "IMON   ", 0, "AMON   ", 0, "OTHER  ", 0
        .byte "NORMAL ", 0, "FAST   ", 0, "FASTER ", 0, "SLOW   ", 0
        .byte "NORMAL ", 0, "LONG   ", 0, "LONGER ", 0, "SHORT  ", 0
        .byte "CURSORS", 0, "ALL    ", 0, "NONE   ", 0     ; T_REP
        .repeat 16, i                                       ; T_DRV
        .byte .sprintf("%d", 8 + i)
        .res 7 - .strlen(.sprintf("%d", 8 + i)), ' '
        .byte 0
        .endrepeat

txt_title: .byte "PREFERENCES  V", PREFS_VERSION, " ", 0
txt_hint1: .byte "CRSR UP, DOWN: CHOOSE  LEFT, RIGHT: SET", 0
txt_hint2: .byte "USE: UNTIL POWER-OFF  SAVE: ON THE DISK", 0
txt_btns:  .byte " USE   SAVE   QUIT               REBOOT ", 0
; the buttons' cells (a space of the button's colour each side; paper
; between): the first, the last, the key (the user: "CAN HAVE MORE PADDING
; INSIDE BUTTONS": 0.01 had none)
btn_l:  .byte 0, 6, 13, 32
btn_r:  .byte 4, 11, 18, 39
btn_k:  .byte 'U', 'S', 'Q', 'R'
NBTN = 4

msgs:     .byte 0
msg_saving: .byte "SAVING ON DRIVE #...", 0
msg_saved: .byte "SAVED: THE BOOT SECTOR OF DRIVE #", 0
msg_nosec: .byte "NO RUN64 BOOT SECTOR ON #: USED ONLY", 0
msg_long: .byte "BOOT NAME TOO LONG: USED ONLY", 0
msg_wp:   .byte "WRITE PROTECTED: USED ONLY", 0
msg_err:  .byte "DISK ERROR %: USED ONLY", 0
        .assert * - msgs < 256, error, "msgs: one page"

row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrepeat
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrepeat

        .include "ports.inc"
        .include "app.inc"
LAUNCH_ONLY = 1                 ; (the launcher's resident part only, REBOOT)
        .include "launcher.inc"
        .import __LAUNCH_LOAD__, __LAUNCH_RUN__, __LAUNCH_SIZE__
        .segment "CODE"
.ifdef FEEDBACK                 ; the feedback line (common/feedback.inc)
.define FB_ID "PREFS V", PREFS_VERSION
        .include "feedback.inc"
.endif

        .segment "BSS"
vars:
sel:     .res 1                 ; the chosen setting
mb_prev: .res 1                 ; the left button, as last seen
vars_end:
pv:      .res 8                 ; the working copy (KEEP_MARK ...)
drv:     .res 1                 ; PREFS's drive
sector:  .res BB_N              ; the boot sector's start (bb_read)
tmask:   .res 1
tval:    .res 1
ti:      .res 1
tmp_n:   .res 1                 ; frames to wait (SAVED)
trow:    .res 1
tcol:    .res 1
tx:      .res 1
pc_t:    .res 1                 ; (ports.inc)
pc_w:    .res 1
