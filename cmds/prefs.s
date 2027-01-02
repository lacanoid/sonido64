; ===========================================================================
; prefs - PREFERENCES: the system's tiny preferences, set, used, saved
; (docs/PREFERENCES.md)
;
;   PREFS           until USE, SAVE, QUIT, REBOOT, the close box, Q or
;                   RUN/STOP
;   PREFS /APPS     on the APPS page
;   PREFS /SCAN     on the APPS page, its SCAN started at once (Bench's F7)
;   PREFS /TYPES    on the TYPES page
;   PREFS /G        on the ASSIGNS page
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
; "PERHAPS A REBOOT BUTTON, RIGHT SIDE") uses them and starts RUN64 again
; from PREFS's drive, as after a reset: READY unhooked, the launcher in
; the tape buffer (KEEP stays, as through a reset), RUN64 then the shell
; (and the core) as KEEP says.
;
; Four pages, a tab each on the tab bar (P, A, T, G): PREFS, the settings
; above; APPS: the apps table, -APPS on PREFS's drive, a line an app (its
; name, its letters, the documents it opens), scrolled with the cursor
; keys; SCAN (S) makes it again from every NAME.R64 there as UPDATEDB does
; (cmds/appscan.inc, shared), each app shown as it is read, RUN/STOP
; stopping it before -APPS is written; TYPES (the user: "file types page
; in prefs."): a row a document kind of -APPS (extensions, then CBM
; types), the app that opens it, then "/" and the others that claim it;
; RETURN (SPACE, +, a click) makes the next one the default, - the one
; before; SAVE (S) writes -APPS with an override line a kind whose default
; is not its first claimer (=.MID *://:KLANG.R64, before the apps' lines),
; which Minibench goes by (mb/apps.inc, ap_ovr) and SCAN keeps.
;
; ASSIGNS (G; the user, 2026-12-30: "it should be possible to set them in
; prefs"): the assigns but PROG: and SYS:, a row a place; RETURN (a click)
; changes the row's, N a new one, - or DEL takes it out, all at once in
; xdos64's table (common/asgedit.inc, ASSIGN's own); SAVE (S) keeps them in
; the file ASSIGNS, read at each start. Needs xdos64 and an REU.
;
; In the ROM font, light or dark (theme.inc), as KEYS and CLOCK.
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 1                 ; the ROM's upper case and graphics set
        .include "glyphs.inc"
ULT_XDOS = 0                    ; (ultapi.inc: the core's names, cr_ask)
        .include "ultapi.inc"

.define PREFS_VERSION "0.17"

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
HINT_ROW = 21
BTN_ROW  = 22
TAB_ROW  = 23                   ; the tab bar: PREFS, APPS, TYPES
STA_ROW  = 24
LIST_TOP = 2                    ; the APPS page's list: rows 2-20,
LIST_H   = 19                   ;  the text from column 1, the scroll
LIST_COL = 1                    ;  bar in column 39
SB_COL   = 39
COL_WORDS = 11                  ; a line: the name, then from here the
COL_MAX  = 38                   ;  words, to here (cmds/appscan.inc)
ASG_TAB  = $4B00                ; ASSIGNS: xdos64's table (asgedit.inc)
LINES    = $4D00                ; the list's lines, 40 bytes each
MAX_LINES = 120
IMG      = $6000                ; -APPS, read or made here
NEW      = $8000                ;  the apps' lines, read or kept
NEW_PAGES = $17
OVB      = $9700                ;  the override lines ($900 bytes)
NT       = 32                   ; TYPES: the document kinds, at most
NCL      = 8                    ;  the apps that claim one, at most
NAP      = 64                   ;  the apps
TY_APP   = 8                    ;  a row: the app's column, the others'
TY_ALSO  = 21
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
wp:     .res 2                  ; -APPS: where the next byte goes
op = ep                         ; a line of -APPS (cmds/appscan.inc; ep
                                ;  only drawing)
        .segment "ZP2": zeropage
lp:     .res 2                  ; a line of -APPS
ptr:    .res 2                  ; a file's name; a word

        .segment "LOADADDR"
        .word $0801

        .include "prefs.r64.inc"        ; (its resource lines: an app, PREFS.R64)
        .segment "EXEHDR"
        prog_info "+PNCEIDGKH #TEI"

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
@found: ldx #7                  ; pv: 0 but these
        lda #0
:       sta pv,x
        dex
        bpl :-
        lda #BB_P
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
@go:    lda KEEP_TINY           ; (FAST DISK: not in the 8, until power-off)
        sta pv+8
        ldx #7                  ; (as at the start: unchanged, for REBOOT)
:       lda pv,x
        sta pv_sv,x
        dex
        bpl :-
        jsr mouse_init
        jsr mouse_irq_on        ; its IRQ: the pointer once a frame
        lda #0                  ; (no LOADING on the screen)
        jsr SETMSG
        lda BUF                 ; /APPS, /SCAN (docs/SHELL.md, Arguments;
        bmi @draw               ;  a token: run from BASIC, none)
        ldy COUNT
:       lda BUF,y
        beq @draw
        iny
        cmp #'/'
        bne :-
        lda BUF,y
        cmp #'A'
        beq @apps
        cmp #'T'
        beq @types
        cmp #'G'
        beq @asg
        cmp #'S'
        bne @draw
        jsr k_pg1               ; /SCAN
        jsr k_scan
        jmp loop
@types: jsr k_pg2
        jmp loop
@asg:   jsr k_pg3
        jmp loop
@apps:  jsr k_pg1
        jmp loop
@draw:  jsr draw_screen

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
key:    ldy page                ; (the page's keys and the common ones)
        ldx k_lo,y
        stx tx
        ldx k_hi,y
:       cmp keys,x
        beq @f
        dex
        bmi @no
        cpx tx
        bcs :-
@no:    clc
        rts
@f:     txa
        asl a
        tax
        lda acts+1,x
        pha
        lda acts,x
        pha
        rts                     ; (the action; clc, or sec to quit)

keys:   .byte $11, $91, $1D, ' ', $0D, '+', $9D, '-', 'U', 'S', 'R'
K_COMMON = * - keys             ; (every page)
        .byte 'Q', $03, 'P', 'A', 'T', 'G'
K_LIST = * - keys               ; (the APPS and TYPES pages: the list)
        .byte $11, $91, $1D, $87, $9D, $86, $13
        .byte 'S'               ; (APPS: SCAN)
K_TYPES = * - keys              ; (TYPES; its S found first)
        .byte 'S', $0D, ' ', '+', '-'
K_ASG = * - keys                ; (ASSIGNS, all of TYPES's again)
        .byte 'S', $0D, ' ', '+', '-', $14, 'N'
nkeys = * - keys
acts:   .word k_down-1, k_up-1, k_on-1, k_ret-1, k_ret-1, k_on-1, k_back-1, k_back-1
        .word k_use-1, k_save-1, k_reboot-1
        .word k_quit-1, k_quit-1, k_pg0-1, k_pg1-1, k_pg2-1, k_pg3-1
        .word k_ldn-1, k_lup-1, k_pdn-1, k_pdn-1, k_pup-1, k_pup-1, k_home-1
        .word k_scan-1
        .word k_tsave-1, k_tnx-1, k_tnx-1, k_tnx-1, k_tpv-1
        .word k_gsave-1, k_gch-1, k_gch-1, k_gch-1, k_gdel-1, k_gdel-1, k_gnew-1
        .assert (* - acts) = 2 * nkeys, error, "keys, acts"
k_lo:   .byte 0, K_COMMON, K_COMMON, K_COMMON
k_hi:   .byte K_LIST-1, K_TYPES-1, K_ASG-1, nkeys-1

k_quit: sec
        rts

; k_reboot: R, REBOOT: used, then RUN64 from PREFS's drive, as after a
; reset: the machine as it was (sys_back), READY BASIC's own again (no
; shell's hook), the launcher to the tape buffer; it loads RUN64 to the
; start of BASIC and RUNs it, and RUN64 starts the shell (and the core)
; as KEEP says. KEEP stays, as through a reset
k_reboot:
        ldx #7                  ; changed since the last SAVE (or the
:       lda pv,x                ;  start)? SAVE CHANGES? first (the user:
        cmp pv_sv,x             ;  "reboot in prefs probably needs to ask
        bne @ask                ;  to save changes if needed")
        dex
        bpl :-
        bmi reboot
@ask:   lda #msg_ask-msgs2
        jsr status2
@w:     jsr GETIN               ; Y saves first, N not, CANCEL (RUN/STOP,
        cmp #'Y'                ;  <-) stays
        beq @yes
        cmp #'N'
        beq reboot
        cmp #$03
        beq :+
        cmp #$5F
        bne @w
:       lda #0
        jsr status
        clc
        rts
@yes:   jsr k_save              ; (not saved: said, PREFS stays)
        bcs reboot
        rts
reboot: jsr use
        jsr sys_back
        lda XSIG                ; xdos64's crash record (API 10): PREFS
        cmp #'X'                ;  left on purpose, no crash (RUN64 next
        bne :+                  ;  would log it: docs/XDOS.md, The crash
        lda XSIG+1              ;  record)
        cmp #'U'
        bne :+
        lda #uf_cr_ask
        sta XFN
        lda #CRA_DONE
        jsr XSTUB
:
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
        ldy #t_boot_n-1         ; the program: RUN64, no arguments
:       lda t_boot,y
        sta BUF,y
        dey
        bpl :-
        ldy #t_boot_n
        sty k_len
        sty COUNT
        lda #0
        sta BUF,y
        sta k_shlen             ; (no shell to go back to: RUN64 sets it)
        lda drv
        sta k_dev
        sta k_shdev
        ldx #$FA                ; a fresh stack for BASIC
        txs
        jmp l_run
t_boot: .byte "RUN64"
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

; k_ret: SPACE, RETURN, a click: a colour's chooser (common/swatch.inc),
; any other setting one on
k_ret:  ldx sel
        lda it_txt,x
        cmp #T_COL
        bne k_on
        lda VIC_SPRCOL          ; (the preview's colours: back after)
        pha
        jsr get_val
        pha
        lda sel
        clc
        adc #IT_ROW
        tax
        ldy #SW_COL
        pla
        jsr sw_choose
        tax
        pla
        sta VIC_SPRCOL
        lda #COL_FRAME
        sta VIC_BORDER
        txa
        bcs @c
        pha                     ; chosen: the value (tmask from get_val)
        jsr get_val
        pla
        jmp set_val
@c:     clc                     ; cancelled: as it was (drawn by sw_choose)
        rts

; sw_hook: the colour lit in the chooser shown where it goes, while it is
; open: the border, the pointer (the others would hide PREFS itself)
sw_hook:
        ldx sel
        bne :+
        sta VIC_BORDER
:       cpx #3
        bne :+
        sta VIC_SPRCOL
:       rts

; sw_tick: once a frame in the chooser: the pointer moved
sw_tick:
:       lda VIC_RASTER
        cmp #FRAME_LINE
        bne :-
:       cmp VIC_RASTER
        beq :-
        jmp mouse_move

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
        ldy it_txt,x            ; the shell: 4 (CARDS), 5 (the disk's own) are a bit elsewhere
        cpy #T_SHELL
        bne @sh
        pha
        cmp #4
        lda pv+3
        and #<~KD_SHELL4
        bcc :+
        ora #KD_SHELL4
:       sta pv+3
        pla
        and #K2_SHELL
@sh:    ldy it_sh,x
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
        ldy it_txt,x            ; (the shell: 4, 5)
        cpy #T_SHELL
        bne :+
        bit pv+3
        bpl :+
        ora #4
:       rts

; k_use: U, USE: into KEEP (every program has them till the power goes
; off); the key repeat at once; then PREFS closes
k_use:  jsr use
        sec
        rts
use:    lda pv+8
        sta KEEP_TINY
        ldx #7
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
        ldx #7                  ; (saved: REBOOT asks no more)
@sv:    lda pv,x
        sta pv_sv,x
        dex
        bpl @sv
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
        lda #0                  ; the tab bar: the page shown lit
        sta tcol
        ldx #TAB_ROW
        lda #<txt_tabs
        ldy #>txt_tabs
        jsr puts
        ldx #3
@tb:    lda tab_e,x
        sta tmp_n
        lda #COL_BTN
        cpx page
        bne :+
        lda #COL_SEL
:       ldy tab_l,x
:       sta COLRAM+TAB_ROW*40,y
        iny
        cpy tmp_n
        bne :-
        dex
        bpl @tb
        lda page
        beq :+
        jsr draw_apps           ; the APPS page
        jmp @btns
:       ldx #NIT-1              ; the settings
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
@btns:  lda #0
        sta tcol
        ldx #BTN_ROW            ; the buttons
        ldy page
        lda btns_lo,y
        pha
        lda btns_hi,y
        tay
        pla
        jsr puts
        ldx page
        ldy nb_hi,x             ; each button's cells, its padding too
@bt:    lda btn_r,y
        sta tmp_n
        ldx btn_l,y
        lda #COL_BTN
:       sta COLRAM+BTN_ROW*40,x
        cpx tmp_n               ; (the last: carry set)
        inx
        bcc :-
        tya
        ldx page
        dey
        cmp nb_lo,x
        bne @bt
        lda #0
        ; (falls into status)

; status: the message at msgs+A on the status line (0: none); "#" in it
; the drive's number, "%" the drive's answer's two digits, "$" the
; drive's answer (d_buf), "&" the apps (napps)
status: ldy #<msgs
        ldx #>msgs
        bne st_from
; status2: the same, msgs2+A (the APPS page's)
status2:
        ldy #<msgs2
        ldx #>msgs2
st_from:
        sty st_src+1
        stx st_src+2
        pha
        ldx #STA_ROW
        ldy #0
        lda #COL_BTN
        jsr fill_row
        pla
        tax
        ldy #1
st_src: lda msgs,x
        beq @r
        stx tx
        cmp #'#'
        bne :+
        lda drv
        bne @num
:       cmp #'&'
        bne :+
        lda napps
@num:   jsr num
        jmp @nx
:       cmp #'$'
        bne @pc
        ldx #0
:       cpx d_n
        bcs @nx
        cpy #39
        bcs @nx
        lda d_buf,x
        jsr scr_rev
        sta (dp),y
        iny
        inx
        bne :-
@nx:    ldx tx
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
        bne st_src
@r:     rts

; num: A (0-99) in as many digits as it needs at (dp),Y (Y on)
num:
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
; colour's swatch, its value as a button (an ON lit, COL_ON: a toggle)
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
        cmp #T_COL              ; a colour: its field (|##| NAME,
        bne :+                  ;  common/swatch.inc), lit when chosen
        ldx trow
        ldy #SW_COL
        lda ti
        cmp sel                 ; (carry set: equal; but not lit when
        beq @lit                ;  another is chosen)
        clc
@lit:   lda tval
        jmp sw_draw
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
        ldx ti                  ; an ON of OFF ON (ON OFF) lit: a toggle
        lda it_txt,x
        ldx #COL_BTN
        cmp #T_ONOFF
        beq @on0
        cmp #T_OFFON
        bne @bc
        lda tval                ; (OFF ON: 1 is ON)
        bne @onl
        beq @bc
@on0:   lda tval                ; (ON OFF: 0 is ON)
        bne @bc
@onl:   ldx #COL_ON
@bc:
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

mouse:  jsr mouse_move
        jmp m_btn

; mouse_move: the pointer moved (shown at the first move)
mouse_move:
        jsr mouse_get
        lda mdx                 ; (mouse_get: the IRQ moved the pointer)
        ora mdy
        beq @still
        lda mouse_on
        bne @move
        inc mouse_on
        jsr pointer_on
@move:  rts
@still: rts

m_btn:  lda in_p1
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
:       cmp #TAB_ROW
        bne :+++
        ldx #3                  ; a tab: its key
:       lda mc_col
        cmp tab_l,x
        bcc :+
        cmp tab_e,x
        bcs :+
        lda tab_k,x
        sec
        rts
:       dex
        bpl :--
        bmi @no
:       cmp #BTN_ROW
        bne @item
        ldy page
        ldx nb_hi,y             ; a button (its padding too): its key
:       lda mc_col
        cmp btn_l,x
        bcc :+
        lda btn_r,x
        cmp mc_col
        bcc :+
        lda btn_k,x
        sec
        rts
:       txa
        dex
        cmp nb_lo,y
        bne :--
        beq @no
@item:  ldx page
        beq @set
        jmp sb_click            ; (the list: its scroll bar, a row)
@set:   sec
        sbc #IT_ROW
        cmp #NIT
        bcs @no
        tax
        jsr choose
        jsr k_ret
@no:    clc
        rts

; ---------------------------------------------------------------------------
; The settings: where each is in pv (KEEP_MARK's 8 bytes: 0 the mark, 3
; KEEP_DRIVE, 4 KEEP_PREFS2, 5-6 KEEP_COLS, 7 KEEP_PREFS), its bits, its
; values' texts (vtxt, from it_txt)

T_COL   = $FF                   ; a colour: swatch.inc's field and names
T_TURBO = 0                     ; vtxt's entries
T_OFFON = 3
T_ONOFF = 5
T_THEME = 7
T_PORT  = 9
T_SHELL = 11
T_SPEED = 17
T_DCLK  = 21
T_REP   = 25
T_DRV   = 28

; the settings, in the order shown: pv's byte, the field's shift, its
; values, their first text, its mask (not shifted), its label
it_byte: .byte 5, 5, 6, 6, 7, 7, 7, 7, 3, 7, 7, 7, 4, 4, 4, 4, 3, 3, 8
NIT = * - it_byte
it_sh:   .byte 4, 0, 4, 0, 0, 2, 3, 4, 4, 5, 6, 7, 0, 2, 4, 6, 0, 5, 1
it_n:    .byte 16, 16, 16, 16, 3, 2, 2, 2, 2, 2, 2, 2, 6, 4, 4, 3, 16, 2, 2
it_txt:  .byte T_COL, T_COL, T_COL, T_COL, T_TURBO, T_OFFON, T_ONOFF
         .byte T_ONOFF, T_ONOFF, T_THEME, T_OFFON, T_PORT, T_SHELL
         .byte T_SPEED, T_DCLK, T_REP, T_DRV, T_ONOFF, T_ONOFF
it_mask: .byte 15, 15, 15, 15, 3, 1, 1, 1, 1, 1, 1, 1, 3, 3, 3, 3, 15, 1, 1
it_lbl_lo:
        .byte <l_border, <l_bg, <l_text, <l_ptr, <l_turbo, <l_act, <l_core
        .byte <l_snd, <l_fx, <l_theme, <l_80, <l_port, <l_shell, <l_speed
        .byte <l_dclk, <l_rep, <l_drive, <l_stay, <l_fast
it_lbl_hi:
        .byte >l_border, >l_bg, >l_text, >l_ptr, >l_turbo, >l_act, >l_core
        .byte >l_snd, >l_fx, >l_theme, >l_80, >l_port, >l_shell, >l_speed
        .byte >l_dclk, >l_rep, >l_drive, >l_stay, >l_fast
        .assert it_sh - it_byte = NIT .and it_n - it_sh = NIT .and it_lbl_hi - it_lbl_lo = NIT, error, "the settings' tables"

l_border: .byte "BORDER", 0
l_bg:     .byte "BACKGROUND", 0
l_text:   .byte "TEXT", 0
l_ptr:    .byte "MOUSE POINTER", 0
l_turbo:  .byte "TURBO (ULTIMATE 64)", 0
l_act:    .byte "BORDER WHEN BUSY", 0
l_core:   .byte "LOAD XDOS64 AT START", 0   ; (KP_NOCORE)
l_snd:    .byte "SYSTEM SOUNDS", 0
l_fx:     .byte "EFFECTS", 0           ; (KD_NOFX: Bench's grow and TV)
l_theme:  .byte "THEME", 0
l_80:     .byte "80 COLUMNS (C128)", 0
l_port:   .byte "MOUSE IN", 0
l_shell:  .byte "SHELL AT START", 0
l_speed:  .byte "MOUSE SPEED", 0
l_dclk:   .byte "DOUBLE-CLICK", 0
l_rep:    .byte "KEY REPEAT", 0
l_drive:  .byte "DEFAULT DRIVE", 0
l_stay:   .byte "KICK64 AT RESETS", 0   ; (KD_NOSTAY: its STAY)
l_fast:   .byte "FAST DISK (ULTIMATE)", 0  ; (KT_BUS: the core's LOAD; not saved)

vtxt:   .byte "OFF    ", 0, "AUTO   ", 0, "ON     ", 0     ; T_TURBO
        .byte "OFF    ", 0, "ON     ", 0                   ; T_OFFON
        .byte "ON     ", 0, "OFF    ", 0                   ; T_ONOFF
        .byte "LIGHT  ", 0, "DARK   ", 0                   ; T_THEME
        .byte "PORT 1 ", 0, "PORT 2 ", 0                   ; T_PORT
        .byte "BENCH  ", 0, "IMON   ", 0, "CLI    ", 0, "DESK   ", 0, "CARDS  ", 0, "DISK'S ", 0
        .byte "NORMAL ", 0, "FAST   ", 0, "FASTER ", 0, "SLOW   ", 0
        .byte "NORMAL ", 0, "LONG   ", 0, "LONGER ", 0, "SHORT  ", 0
        .byte "CURSORS", 0, "ALL    ", 0, "NONE   ", 0     ; T_REP
        .repeat 16, i                                       ; T_DRV
        .byte .sprintf("%d", 8 + i)
        .res 7 - .strlen(.sprintf("%d", 8 + i)), ' '
        .byte 0
        .endrepeat

txt_title: .byte "PREFERENCES  V", PREFS_VERSION, " ", 0
txt_hint1: .byte "CRSR: SET  USE: NOW  SAVE: ON THE DISK", 0
txt_btns:  .byte " USE   SAVE   QUIT               REBOOT ", 0
txt_abtn:  .byte " SCAN         QUIT ", 0
txt_tbtn:  .byte " SAVE         QUIT ", 0  ; (the same cells as APPS's)
txt_gbtn:  .byte " SAVE   NEW   QUIT ", 0
btns_lo:   .byte <txt_btns, <txt_abtn, <txt_tbtn, <txt_gbtn
btns_hi:   .byte >txt_btns, >txt_abtn, >txt_tbtn, >txt_gbtn
txt_tabs:  .byte "    PREFS    APPS     TYPES    ASSIGNS", 0
tab_l:  .byte 2, 11, 20, 29         ; the tabs' cells: the first, after the last
tab_e:  .byte 10, 19, 28, 38
tab_k:  .byte 'P', 'A', 'T', 'G'
txt_ahead: .byte "APP        LETTERS AND DOCUMENTS", 0
txt_thead: .byte "TYPE    OPENS IN     / ALSO", 0
txt_ghead: .byte "NAME  WHERE", 0
hd_lo:  .byte <txt_ahead, <txt_thead, <txt_ghead
hd_hi:  .byte >txt_ahead, >txt_thead, >txt_ghead
; the buttons' cells (a space of the button's colour each side; paper
; between): the first, the last, the key (the user: "CAN HAVE MORE PADDING
; INSIDE BUTTONS": 0.01 had none)
btn_l:  .byte 0, 6, 13, 32, 0, 13, 0, 7, 13 ; (the APPS page's: 4 on; ASSIGNS': 6)
btn_r:  .byte 4, 11, 18, 39, 5, 18, 5, 11, 18
btn_k:  .byte 'U', 'S', 'Q', 'R', 'S', 'Q', 'S', 'N', 'Q'
nb_lo:  .byte 0, 4, 4, 6
nb_hi:  .byte 3, 5, 5, 8

msgs:     .byte 0
msg_saving: .byte "SAVING ON DRIVE #...", 0
msg_saved: .byte "SAVED: THE BOOT SECTOR OF DRIVE #", 0
msg_nosec: .byte "NO RUN64 BOOT SECTOR ON #: USED ONLY", 0
msg_long: .byte "BOOT NAME TOO LONG: USED ONLY", 0
msg_wp:   .byte "WRITE PROTECTED: USED ONLY", 0
msg_err:  .byte "DISK ERROR %: USED ONLY", 0
        .assert * - msgs < 256, error, "msgs: one page"
msgs2:                          ; (status2)
msg_scan: .byte "SCANNING DRIVE #...", 0
msg_scnd: .byte "& APPS, -APPS SAVED", 0
msg_stop: .byte "STOPPED, -APPS KEPT", 0
msg_nosv: .byte "NOT SAVED: "
msg_dres: .byte "$", 0          ; (the drive's answer alone)
msg_apps: .byte "& APPS, DRIVE #", 0
msg_noap: .byte "NO -APPS ON DRIVE #", 0
msg_ask:  .byte "SAVE CHANGES?  YES  NO  CANCEL", 0
msg_thnt: .byte "RETURN: ANOTHER APP  SAVE: IN -APPS", 0
msg_ghnt: .byte "RETURN: CHANGE  -: OUT  SAVE: KEPT", 0
msg_gsav: .byte "SAVED", 0
msg_glng: .byte "TOO LONG HERE: USE ASSIGN", 0
        .assert * - msgs2 < 256, error, "msgs2: one page"

row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrepeat
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrepeat

; ---------------------------------------------------------------------------
; The APPS page: the apps table (-APPS on PREFS's drive), a line an app,
; and SCAN (cmds/appscan.inc, as UPDATEDB); the TYPES page: a row a
; document kind, its default app chosen (the same list)

        .segment "CODE"

; k_pg0, k_pg1, k_pg2: P, A, T (a click on a tab): the page shown; APPS,
; TYPES: -APPS read
k_pg0:  lda #0
        beq :+
k_pg1:  lda #1
        bne :+
k_pg2:  lda #2
        bne :+
k_pg3:  lda #3
:       sta page
        ldx #$FF                ; (no row chosen)
        stx lsel
        jsr draw_screen
        lda page
        beq :+
        jsr apps_load
:       clc
        rts

; draw_apps: the APPS or TYPES page's work area: the header, the list
draw_apps:
        ldx page
        lda hd_lo-1,x
        sta cp
        lda hd_hi-1,x
        sta cp+1
        ldx #1
        ldy #LIST_COL
        jsr puts_at
        ; (falls into draw_list)

; draw_list: the lines from top (the chosen one, lsel, lit), the scroll
; bar when there are more than fit; carry clear
draw_list:
        ldx #LIST_H-1
@row:   stx ti
        txa
        clc
        adc #LIST_TOP
        sta trow
        tax
        ldy #0
        lda ti
        clc
        adc top
        eor lsel
        beq :+
        lda #COL_PAPER
        .byte $2C               ; (BIT: the next two bytes passed over)
:       lda #COL_SEL
        jsr fill_row
        lda ti
        clc
        adc top
        cmp nlines
        bcs @nx
        jsr line_addr
        ldx trow
        ldy #LIST_COL
        jsr row_at
        ldy #COL_MAX-1
:       lda (cp),y
        jsr scr_rev
        sta (dp),y
        dey
        bpl :-
@nx:    ldx ti
        dex
        bpl @row
        lda nlines              ; the scroll bar: its thumb from top, as
        cmp #LIST_H+1           ;  long as the share shown
        bcc @r
        lda top
        jsr muldiv
        sta sb_t
        lda #LIST_H
        jsr muldiv
        bne :+
        lda #1
:       clc
        adc sb_t
        sta sb_e
        ldx #LIST_H-1
@sb:    stx ti
        txa
        clc
        adc #LIST_TOP
        tax
        ldy #SB_COL
        jsr row_at
        lda #COL_BTN
        ldx ti
        cpx sb_t
        bcc :+
        cpx sb_e
        bcs :+
        lda #COL_SEL
:       ldy #0
        sta (ep),y
        dex
        bpl @sb
@r:     clc
        rts

; muldiv: A = A x LIST_H / nlines (the scroll bar's)
muldiv: sta tval
        lda #0
        sta acc
        sta acc+1
        ldx #LIST_H
:       lda acc
        clc
        adc tval
        sta acc
        bcc :+
        inc acc+1
:       dex
        bne :--
:       lda acc                 ; (X: the quotient)
        sec
        sbc nlines
        tay
        lda acc+1
        sbc #0
        bcc :+
        sta acc+1
        sty acc
        inx
        bne :-
:       txa
        rts

; sb_click: A = the row clicked on the list: on the scroll bar, above
; its thumb a page up, below it a page down (as the keys); on a row of
; the TYPES page, it chosen and RETURN
sb_click:
        sec
        sbc #LIST_TOP
        cmp #LIST_H
        bcs @no
        ldx mc_col
        cpx #SB_COL
        beq @sb
        ldx page
        cpx #2
        bcc @no
        clc
        adc top
        cmp nlines
        bcs @no
        jsr sel_to
        lda #$0D
        sec
        rts
@sb:    ldx nlines
        cpx #LIST_H+1
        bcc @no
        cmp sb_t
        bcs :+
        lda #$9D                ; (CRSR left: a page up)
        sec
        rts
:       cmp sb_e
        bcc @no
        lda #$1D
        sec
        rts
@no:    clc
        rts

; line_addr: A = a line -> cp = it (LINES + A x 40)
line_addr:
        ldy #0
        sty cp+1
        sta cp
        asl a                   ; x 5
        rol cp+1
        asl a
        rol cp+1
        adc cp
        sta cp
        bcc :+
        inc cp+1
:       ldy #3                  ; x 8
:       asl cp
        rol cp+1
        dey
        bne :-
        lda cp+1
        adc #>LINES             ; (carry clear)
        sta cp+1
        rts
        .assert <LINES = 0, error, "line_addr: LINES on a page"

; the scrolling keys: CRSR down, up a line; right (F5), left (F3) a page;
; HOME the top. On the TYPES page they move the chosen row (lsel), the
; list scrolled to show it
k_ldn:  lda #1
        bne scr_dn
k_pdn:  lda #LIST_H-1
scr_dn: ldx page
        cpx #2                  ; (TYPES, ASSIGNS)
        bcs sel_dn
        clc
        adc top
        bcc scr_to
k_home: lda #0
        ldx page
        cpx #2
        bcs sel_to
        bcc scr_to
k_lup:  lda #1
        bne scr_up
k_pup:  lda #LIST_H-1
scr_up: sta tval
        ldx page
        cpx #2
        bcs sel_up
        lda top
        sec
        sbc tval
        bcs scr_to
        lda #0
        beq scr_to
sel_dn: clc
        adc lsel
        bcs :+
        cmp nlines
        bcc sel_to
:       lda nlines              ; (carry set) the last
        beq sel_r
        sbc #1
        bcs sel_to
sel_up: lda lsel
        sec
        sbc tval
        bcs sel_to
        lda #0
        beq sel_to
sel_r:  clc
        rts
; sel_to: A = the row chosen, the list scrolled to show it, drawn
sel_to: sta lsel
        cmp top
        bcc scr_to              ; above the top: on top
        sbc #LIST_H-1           ; (carry set)
        bcc :+
        cmp top
        bcs scr_to              ; below the last row: on it
:       lda top
; scr_to: A = the line on top (at most so the last line is on the last
; row), drawn; carry clear
scr_to: sta top
        lda nlines
        sec
        sbc #LIST_H
        bcs :+
        lda #0
:       cmp top
        bcs :+
        sta top
:       jmp draw_list

; out: A into the line being made (col on; Y kept); crlf: the line kept
; (MAX_LINES at most), the next one begun: cmds/appscan.inc's telling
out:    ldx col
        cpx #COL_MAX
        bcs :+
        sta cur,x
        inc col
:       rts
crlf:   sty d_y
        lda nlines
        cmp #MAX_LINES
        bcs cur_new
        jsr line_addr
        ldy #COL_MAX-1
:       lda cur,y
        sta (cp),y
        dey
        bpl :-
        inc nlines
; cur_new: the line being made empty
cur_new:
        ldy #COL_MAX-1
        lda #' '
:       sta cur,y
        dey
        bpl :-
        lda #0
        sta col
        ldy d_y
        rts

; list_clear: no lines, no apps yet
list_clear:
        lda #0
        sta nlines
        sta top
        sta napps
        beq cur_new

; tell_end: a file read (cmds/appscan.inc): not read, the drive's answer
; on a line; not an app, said so; the line kept, the list drawn, its
; last line shown
tell_end:
        bne @app
        jsr crlf                ; not read: the drive's answer
        ldx #0
:       cpx d_n
        bcs @end
        lda d_buf,x
        stx tx
        jsr out
        ldx tx
        inx
        bne :-
@app:   lda is_app
        bne @end
        ldx #0
:       lda txt_notapp,x
        beq @end
        stx tx
        jsr out
        ldx tx
        inx
        bne :-
@end:   jsr crlf
        lda #$FF
        jmp scr_to

; stop_chk: RUN/STOP held during SCAN (cmds/appscan.inc): the file
; closed, -APPS as it was (read again), STOPPED; back to where the scan
; was started from
stop_chk:
        jsr STOP
        bne @r
        jsr close2
        ldx scan_sp
        txs
        lda #0                  ; (the key not taken as QUIT)
        sta NDX
        jsr apps_load
        lda #msg_stop-msgs2
        jsr status2
        clc
@r:     rts

; k_scan: S, SCAN: -APPS made again from every NAME.R64 on PREFS's drive
; (its current directory), each shown as it is read, written, then the
; new table shown; the drive's answer when it went wrong
k_scan: tsx
        stx scan_sp
        jsr list_clear
        jsr draw_list
        lda #msg_scan-msgs2
        jsr status2
        jsr img_load            ; the override lines kept (TYPES)
        jsr ov_get
        jsr dir_read            ; the .R64 files
        jsr read_status
        beq @err
        jsr as_build            ; read, each told (tell_end)
        jsr ov_merge
        jsr save
        bne @nosv
        jsr apps_show           ; the new table
        lda #msg_scnd-msgs2
        bne @say
@nosv:  lda #msg_nosv-msgs2
        bne @say
@err:   lda #msg_dres-msgs2
@say:   jsr status2
        clc
        rts

; apps_load: -APPS read from PREFS's drive (//:-APPS) to IMG, shown (as
; the page shown wants); not there: said so (S scans)
apps_load:
        lda page
        cmp #3
        bne :+
        jmp ga_load
:       jsr list_clear
        jsr img_load            ; (cmds/appscan.inc)
        bcs @no
        lda page
        cmp #2
        beq @ty
        jsr apps_show
        lda #msg_apps-msgs2
        bne @say
@ty:    jsr types_load
        jsr types_show
        lda #0                  ; the first row chosen (none: no rows)
        ldx nlines
        bne :+
        lda #$FF
:       jsr sel_to
        lda #msg_thnt-msgs2
        bne @say
@no:    jsr draw_list
        lda #msg_noap-msgs2
@say:   jmp status2

; ---------------------------------------------------------------------------
; the ASSIGNS page

; ga_load: xdos64's table as rows; the chosen row kept, or the first
ga_load:
        jsr list_clear
        jsr asg_get
        bcs ga_err
        jsr asg_list
        lda #msg_ghnt-msgs2
ga_say: pha
        lda lsel
        cmp nlines
        bcc :+
        lda #0
        cmp nlines
        bcc :+
        lda #$FF                ; (none)
:       jsr sel_to
        pla
        jsr status2
        clc
        rts
; ga_err: X asgedit's text, or $FF the drive's answer, told
ga_err: txa
        pha
        jsr draw_list
        pla
        ldy #<asg_t
        ldx #>asg_t
        cmp #$FF
        bne :+
        lda #0
        ldy #<asg_ans
        ldx #>asg_ans
:       jsr st_from
        clc
        rts

; ga_out: asg_list's characters into the line being made; X, Y kept
ga_out: stx ga_x
        cmp #$0D
        bne :+
        jsr crlf
        jmp :++
:       jsr out
:       ldx ga_x
        rts

; k_gsave: S, SAVE
k_gsave:
        lda #'/'
        sta BUF
        lda #'S'
        sta BUF+1
        lda #0
        sta BUF+2
        tay
        lda drv                 ; (home's drive while it is written)
        pha
        jsr asg_line
        pla
        sta drv
        bcs ga_err
        lda #msg_gsav-msgs2
        bne ga_say              ; (always)

; k_gnew: N: NAME: TARGET typed, as ASSIGN's
k_gnew: lda #0
        sta en
        ldx #ga_new-ga_pr
        jsr ga_in
        bcs ga_back
        ldy #$FF
:       iny
        lda ed,y
        sta BUF,y
        bne :-
        tay
        lda en
        beq ga_back
        jsr asg_line
        bcs ga_err
        jmp ga_load
ga_back: jmp ga_load            ; (as it was)

ga_no:  clc
        rts
ga_long:
        lda #msg_glng-msgs2
        jmp say2

; k_gdel: - or DEL: the chosen place out; k_gch: RETURN: its target typed
; anew. A name's places are set again one by one, this one changed
k_gdel: lda #0
        sta en
        beq ga_do
k_gch:  lda #$FF
        sta en
ga_do:  lda lsel
        cmp nlines
        bcs ga_no
        sta ga_i
@up:    lda ga_i                ; the name's row: up from a "+"
        jsr line_addr
        ldy #COL_MAX-1          ; (a row cut off here cannot be set again)
        lda (cp),y
        cmp #' '
        bne ga_long
        ldy #0
        lda (cp),y
        cmp #'+'
        bne :+
        dec ga_i
        bpl @up
:       lda ga_i
        sta ga_0
:       lda (cp),y              ; its name, ":" too
        sta ga_nm,y
        iny
        cmp #':'
        bne :-
        sty ga_n
        lda #0
        sta ga_nm,y
        lda en
        beq @set                ; (out)
        lda lsel                ; the target there now, to change
        jsr ga_tgt
        ldx #0
:       lda (cp),y
        sta ed,x
        cmp #' '
        beq :+                  ; (in a target no space but one after the
        stx en                  ;  drive: the last letter's place)
:       inx
        iny
        cpy #COL_MAX
        bcc :--
        inc en
        ldx #ga_nm-ga_pr
        jsr ga_in
        bcs ga_back
@set:   lda #0
        sta ga_c
        lda ga_0
        sta ga_i
@l:     ldx #0                  ; BUF: the name, a space
:       lda ga_nm,x
        sta BUF,x
        inx
        cpx ga_n
        bne :-
        lda #' '
        sta BUF,x
        inx
        lda ga_i
        cmp lsel
        beq @its
        jsr ga_tgt
:       lda (cp),y
        sta BUF,x
        inx
        iny
        cpy #COL_MAX
        bcc :-
        bcs @add
@its:   lda en
        beq @nx
        ldy #0
:       lda ed,y
        beq @add
        sta BUF,x
        inx
        iny
        bne :-
@add:   lda ga_c                ; after the first place: /A
        beq :+
        lda #' '
        sta BUF,x
        lda #'/'
        sta BUF+1,x
        lda #'A'
        sta BUF+2,x
        inx
        inx
        inx
:       jsr ga_set
        bcs @err
        inc ga_c
@nx:    inc ga_i                ; its next place
        lda ga_i
        cmp nlines
        bcs @end
        jsr line_addr
        ldy #0
        lda (cp),y
        cmp #'+'
        beq @l
@end:   lda ga_c
        bne :+
        ldx ga_n                ; none left: cleared
        jsr ga_set
        bcs @err
:       jmp ga_load
@err:   jmp ga_err
; ga_set: BUF to X, as ASSIGN's line
ga_set: lda #0
        sta BUF,x
        tay
        jmp asg_line

; ga_tgt: cp + Y: row A's target, from its first letter; X kept
ga_tgt: stx ga_x
        jsr line_addr
        ldx ga_x
        ldy #5
:       iny
        lda (cp),y
        cmp #' '
        beq :-
        rts

; ga_in: the text at ga_pr + X on the status line, then ed (en long)
; changed: letters, DEL; RETURN: carry clear, ed with a 0 after it;
; RUN/STOP, <-: carry set
ED_MAX  = 32
ga_in:  stx ga_p
@draw:  ldx #STA_ROW
        ldy #0
        lda #COL_SEL
        jsr fill_row
        ldx ga_p
        ldy #1
:       lda ga_pr,x
        jsr scr_rev
        sta (dp),y
        inx
        iny
        lda ga_pr,x
        bne :-
        iny
        ldx #0
:       cpx en
        beq :+
        lda ed,x
        jsr scr_rev
        sta (dp),y
        iny
        inx
        bne :-
:       lda #' '                ; the cursor: a cell not reversed
        sta (dp),y
@k:     jsr GETIN
        beq @k
        ldx en
        cmp #$0D
        beq @ok
        cmp #$03
        beq @no
        cmp #$5F
        beq @no
        cmp #$14
        bne :+
        txa
        beq @k
        dec en
        jmp @draw
:       cmp #' '
        bcc @k
        cmp #$5F
        bcs @k
        cpx #ED_MAX
        bcs @k
        sta ed,x
        inc en
        jmp @draw
@ok:    lda #0
        sta ed,x
        clc
        rts
@no:    lda #0                  ; (not taken as QUIT)
        sta NDX
        sec
        rts
ga_pr:                          ; (its texts: ga_new; ga_nm, the name)
ga_new: .byte "NEW", 0
ga_nm:  .res 6, 0

ASG_OUT = ga_out
ASG_OWN = 1
ASG_DEV = drv
        .include "asgedit.inc"

; apps_show: the table at IMG as lines: each ^ line an app's name (after
; its last ":", to a "."), then the words of its other REMX lines (its
; letters, the documents it opens), napps counted; drawn from the top
apps_show:
        jsr list_clear
        lda #<IMG
        sta lp
        lda #>IMG
        sta lp+1
@line:  ldy #1                  ; a 0 link: the end
        lda (lp),y
        beq @end
        ldy #4                  ; REMX and a space
        lda (lp),y
        cmp #TOK_REM
        bne @next
        lda lp                  ; ptr: its text, after them
        clc
        adc #7
        sta ptr
        lda lp+1
        adc #0
        sta ptr+1
        ldy #0
        lda (ptr),y
        cmp #'='                ; (an override line: TYPES's)
        beq @next
        cmp #'^'
        bne @words
        lda col                 ; an app: a line of its own
        beq :+
        jsr crlf
:       inc napps
        jsr name_out
        jmp @next
@words: jsr pr_words
@next:  ldy #4                  ; the next line: past this one's 0
:       lda (lp),y
        beq :+
        iny
        bne :-
:       iny
        tya
        clc
        adc lp
        sta lp
        bcc @line
        inc lp+1
        bne @line
@end:   lda col
        beq :+
        jsr crlf
:       lda #0
        jmp scr_to

txt_notapp: .byte " NOT AN APP", 0

; app_out: app A (types_load's) told: its name; name_out: the name of
; the ^ line at ptr (after its last ":", to a ".")
app_out:
        tax
        lda aps_lo,x
        sta ptr
        lda aps_hi,x
        sta ptr+1
name_out:
        ldy #0
        ldx #0
:       lda (ptr),y             ; (its last ":")
        beq :+
        iny
        cmp #':'
        bne :-
        tya
        tax
        bne :-
:       txa
        tay
:       lda (ptr),y             ; the name, to a "."
        beq :+
        cmp #'.'
        beq :+
        jsr out
        iny
        bne :-
:       rts

; ---------------------------------------------------------------------------
; The TYPES page: each document kind of -APPS (an extension, a CBM type),
; sorted (ty_ord), the apps that claim it (ty_cl, in -APPS's order) and
; the default among them (ty_def; 0 the first, as Minibench goes by it
; without an override line)

; types_load: the kinds and apps of the -APPS at IMG, its override lines
; taken (the first one for a kind)
types_load:
        lda #0
        sta nty
        sta napps
        sta nov
        lda #<IMG
        ldx #>IMG
        jsr op_set
@l:     jsr op_line
        bcs @ov
        beq @n
        tax                     ; ptr: the text
        tya
        clc
        adc op
        sta ptr
        lda op+1
        adc #0
        sta ptr+1
        txa
        cmp #'^'
        bne :+
        ldx napps               ; an app
        cpx #NAP
        bcs @n
        lda ptr
        sta aps_lo,x
        lda ptr+1
        sta aps_hi,x
        inc napps
        bne @n
:       cmp #'='
        bne :+
        ldx nov                 ; an override line
        cpx #NT
        bcs @n
        lda ptr
        sta ov_lo,x
        lda ptr+1
        sta ov_hi,x
        inc nov
        bne @n
:       cmp #'.'
        beq :+
        cmp #','
        bne @n
:       ldx napps               ; a kind, the last app's
        beq @n
        dex
        stx ty_a
        jsr ty_add
@n:     jsr op_next
        jmp @l
@ov:    ldx nov                 ; the override lines, the last first (so
@o:     dex                     ;  the first for a kind counts)
        bmi @r
        stx ov_i
        lda ov_lo,x             ; ptr: the kind, after the =
        clc
        adc #1
        sta ptr
        lda ov_hi,x
        adc #0
        sta ptr+1
        jsr ty_find
        bcc @onx
        stx ty_i
        ldy #0                  ; dp: the app's ^ line's text, after ^
:       iny
        lda (ptr),y
        beq @onx
        cmp #' '
        bne :-
        tya
        sec
        adc ptr
        sta dp
        lda ptr+1
        adc #0
        sta dp+1
        ldx #0
@a:     cpx napps
        bcs @onx
        stx ty_j
        lda aps_lo,x
        clc
        adc #1
        sta cp
        lda aps_hi,x
        adc #0
        sta cp+1
        ldy #0
:       lda (dp),y
        cmp (cp),y
        bne @an
        cmp #0
        beq @hit
        iny
        bne :-
@an:    ldx ty_j
        inx
        bne @a
@hit:   ldx ty_i                ; the app's place among the kind's
        lda ty_j
        jsr cl_find
        bcc @onx
        tya
        ldx ty_i
        sta ty_def,x
@onx:   ldx ov_i
        jmp @o
@r:     rts

; ty_add: the kind at ptr (to a 0 or a space) claimed by app ty_a: the
; kind added (sorted) when it is new, the app to its claimers when it is
; not there
ty_add: jsr ty_find
        bcs @have
        ldx nty
        cpx #NT
        bcs @r
        stx ty_i
        jsr ty_addr
        sta dp
        sty dp+1
        ldy #0
:       lda (ptr),y
        beq :+
        cmp #' '
        beq :+
        sta (dp),y
        iny
        cpy #7
        bcc :-
:       lda #0
        sta (dp),y
        ldx ty_i
        sta ty_n,x
        sta ty_def,x
        inc nty
        jsr ord_ins
        ldx ty_i
@have:  stx ty_i
        lda ty_a
        jsr cl_find
        bcs @r
        cpy #NCL
        bcs @r
        lda ty_a
        sta ty_cl,x
        ldx ty_i
        inc ty_n,x
@r:     rts

; ty_find: the kind at ptr (to a 0 or a space): carry set when there, X
; = it
ty_find:
        ldx #0
@t:     cpx nty
        bcs @no
        stx ty_j
        jsr ty_addr
        sta dp
        sty dp+1
        ldy #0
:       lda (ptr),y
        cmp #' '
        bne :+
        lda #0
:       cmp (dp),y
        bne @nx
        cmp #0
        beq @yes
        iny
        bne :--
@nx:    ldx ty_j
        inx
        bne @t
@yes:   ldx ty_j
        sec
        rts
@no:    clc
        rts

; ty_addr: X = a kind -> A/Y = its text (ty_txt + X x 8)
ty_addr:
        txa
        asl a
        asl a
        asl a
        clc
        adc #<ty_txt
        pha
        lda #>ty_txt
        adc #0
        tay
        pla
        rts
        .assert NT * 8 <= 256 && NT * NCL <= 256, error, "ty_addr, cl_find: x 8"

; cl_find: kind X, app A: carry set when the app claims it, Y its place
; among the claimers; else Y = how many, X where the next goes (in ty_cl)
cl_find:
        sta ty_b
        lda ty_n,x
        sta ty_c
        txa
        asl a
        asl a
        asl a
        tax
        ldy #0
:       cpy ty_c
        bcs @no
        lda ty_cl,x
        cmp ty_b
        beq @yes
        inx
        iny
        bne :-
@no:    clc
        rts
@yes:   sec
        rts
        .assert NCL = 8, error, "cl_find: x 8"

; cl_app: A = a place among kind ty_i's claimers -> A = that app
cl_app: sta tval
        lda ty_i
        asl a
        asl a
        asl a
        adc tval                ; (carry clear: NT x 8 <= 256)
        tax
        lda ty_cl,x
        rts

; ord_ins: kind ty_i (the last) into ty_ord, in order: the extensions
; (.) before the CBM types (,), each in the order of their letters
ord_ins:
        ldx ty_i
        jsr ty_addr
        sta dp
        sty dp+1
        ldx #0
@f:     stx ty_j
        cpx ty_i
        bcs @put
        lda ty_ord,x
        tax
        jsr ty_addr
        sta cp
        sty cp+1
        ldy #0                  ; dp < cp? (. and , swapped: . first)
        lda (cp),y
        eor #2
        sta tval
        lda (dp),y
        eor #2
        cmp tval
        bne :++
:       iny
        lda (dp),y
        cmp (cp),y
        bne :+
        cmp #0
        bne :-
:       bcc @sh
        ldx ty_j
        inx
        bne @f
@sh:    ldx ty_i                ; the rest moved on
:       cpx ty_j
        beq @put
        lda ty_ord-1,x
        sta ty_ord,x
        dex
        bcs :-
@put:   ldx ty_j
        lda ty_i
        sta ty_ord,x
        rts

; types_show: a line a kind, in order: the kind, its default app, then
; "/" and the others that claim it
types_show:
        lda #0
        sta nlines
        sta d_y
        jsr cur_new
        ldx #0
@t:     cpx nty
        bcs @r
        stx ty_k
        lda ty_ord,x
        sta ty_i
        tax
        jsr ty_addr
        sta ptr
        sty ptr+1
        ldy #0
:       lda (ptr),y
        beq :+
        jsr out
        iny
        bne :-
:       lda #TY_APP
        jsr tab_to
        ldx ty_i
        lda ty_def,x
        jsr cl_app
        jsr app_out
        ldx ty_i
        lda ty_n,x
        cmp #2
        bcc @nl
        lda #TY_ALSO
        jsr tab_to
        lda #'/'
        jsr out
        lda #0
@o:     sta ty_j
        ldx ty_i
        cmp ty_n,x
        bcs @nl
        cmp ty_def,x
        beq :+
        lda #' '
        jsr out
        lda ty_j
        jsr cl_app
        jsr app_out
:       lda ty_j
        clc
        adc #1
        bne @o
@nl:    jsr crlf
        ldx ty_k
        inx
        bne @t
@r:     rts

; tab_to: spaces to column A
tab_to: sta tval
:       lda col
        cmp tval
        bcs :+
        lda #' '
        jsr out
        jmp :-
:       rts

; k_tnx, k_tpv: RETURN, SPACE, +, a click; -: the chosen kind's next
; claimer the default (after the last, the first), or the one before
k_tnx:  lda #1
        bne :+
k_tpv:  lda #$FF
:       sta tval
        lda lsel
        cmp nlines
        bcs @r
        tax
        lda ty_ord,x
        tax
        lda ty_n,x
        cmp #2
        bcc @r
        sta ty_c
        lda ty_def,x
        clc
        adc tval
        bpl :+
        lda ty_c                ; (before the first: the last)
        sbc #0                  ; (carry clear: - 1)
:       cmp ty_c
        bcc :+
        lda #0
:       sta ty_def,x
        jsr types_show
        lda top
        jmp scr_to
@r:     clc
        rts

; k_tsave: S, SAVE on the TYPES page: -APPS written again, with an
; override line before the apps' lines for each kind whose default is
; not its first claimer (=.MID *://:KLANG.R64; ov_merge, as SCAN keeps
; them); the drive's answer when it went wrong
k_tsave:
        lda napps               ; (no -APPS read: nothing to write)
        bne :+
        lda #msg_noap-msgs2
        jmp say2
:       lda #>IMG               ; NEW: the -APPS read
        sta cp+1
        lda #>NEW
        sta dp+1
        ldy #0
        sty cp
        sty dp
        ldx #NEW_PAGES
:       lda (cp),y
        sta (dp),y
        iny
        bne :-
        inc cp+1
        inc dp+1
        dex
        bne :-
        lda #<OVB               ; OVB: the override lines
        sta wp
        lda #>OVB
        sta wp+1
        ldx #0
@t:     cpx nty
        bcs @e
        stx ty_k
        lda ty_ord,x
        sta ty_i
        tax
        lda ty_def,x
        beq @n
        jsr cl_app
        pha
        lda #'='
        jsr put
        ldx ty_i
        jsr ty_addr
        sta ptr
        sty ptr+1
        ldy #0
:       lda (ptr),y
        beq :+
        jsr put
        iny
        bne :-
:       lda #' '
        jsr put
        pla
        tax
        lda aps_lo,x
        sta ptr
        lda aps_hi,x
        sta ptr+1
        ldy #1                  ; its ^ line's text, after the ^, its 0
:       lda (ptr),y
        jsr put
        iny
        tax
        bne :-
@n:     ldx ty_k
        inx
        bne @t
@e:     lda #0
        jsr put
        jsr ov_merge
        jsr types_load          ; (its lines moved)
        jsr save
        bne :+
        lda #msg_scnd-msgs2
        bne say2
:       lda #msg_nosv-msgs2
say2:   jsr status2
        clc
        rts

drive = drv                     ; (cmds/appscan.inc's)
        .include "appscan.inc"
        .segment "CODE"

PORTS_IRQ = 1                   ; the pointer moved by the IRQ (mouse_frame)
PORTS_IRQ_OWN = 1               ;  (mouse_irq_on: its raster IRQ)
        .include "ports.inc"
SW_ZP   = cp                    ; (cp, dp: not kept across the chooser)
SW_TICK = sw_tick
SW_HOOK = sw_hook
        .include "swatch.inc"   ; the colours' fields and chooser
APP_QUITFX = $5000              ; the TV off on quitting: 6 pages lent (LINES, dead by then)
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
page:    .res 1                 ; the page shown: 0 PREFS, 1 APPS
nlines:  .res 1                 ; the APPS page's lines
top:     .res 1                 ;  the one on top
nty:     .res 1                 ; TYPES: the kinds
vars_end:
lsel:    .res 1                 ; the list's chosen line ($FF none)
ty_txt:  .res NT*8              ; each kind's text (".MID", 0)
ty_n:    .res NT                ;  how many apps claim it
ty_def:  .res NT                ;  the default among them
ty_cl:   .res NT*NCL            ;  the apps (types_load's), in order
ty_ord:  .res NT                ; the kinds, sorted
aps_lo:  .res NAP               ; each app's ^ line's text, in IMG
aps_hi:  .res NAP
nov:     .res 1                 ; the override lines
ov_lo:   .res NT                ;  each one's text, in IMG
ov_hi:   .res NT
ov_i:    .res 1
ty_i:    .res 1
ty_j:    .res 1
ty_k:    .res 1
ty_a:    .res 1
ty_b:    .res 1
ty_c:    .res 1
sb_t:    .res 1                 ; the scroll bar's thumb: its first row,
sb_e:    .res 1                 ;  after its last
acc:     .res 2                 ; (muldiv)
cur:     .res 40                ; the line being made (out)
tp:      .res 2                 ; (cmds/appscan.inc)
ed:      .res ED_MAX+1           ; ASSIGNS: the text typed,
en:      .res 1                 ;  its length
ga_p:    .res 1                 ;  what is before it
ga_x:    .res 1
ga_i:    .res 1                 ;  a row; the name's first
ga_0:    .res 1
ga_c:    .res 1                 ;  the places set
ga_n:    .res 1                 ;  the name's length
scan_sp: .res 1                 ; the stack at SCAN (RUN/STOP: back there)
pv:      .res 9                 ; the working copy (KEEP_MARK ...; 8 KEEP_TINY)
pv_sv:   .res 8                 ;  as last saved (or at the start)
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
