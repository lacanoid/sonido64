; ===========================================================================
; FLY: DESK with a level of groups above the icons, and panning at the
; screen's edge (docs/DESK.md, FLY). A trial beside DESK (cmds/desk.s), from
; which it was made: what is liked goes into DESK, and this file goes. Its
; desk is -FLY, so yours in DESK stays as it is.
;
; desk - a desktop of icons that start programs (docs/DESK.md): a shell
; beside Bench, after the Amiga's Workbench (the user, 2026-12-26: "a shell
; with "icons" to run programs, like amiga workbench, ... lighter and more
; to the point of launching programs")
;
;   DESK              the desk in //:-DESK of the drive it came from
;
; The desk is a resource file (docs/RESOURCES.md), its lines kept in memory
; as in the file: for each page its name (:), then for each icon on it
; what it starts (^), its place and name (@) and its pictures (%: as it is,
; chosen; docs/DESK.md, Pictures). A place is written into its line; adding,
; removing and another page move the lines. -ICONS, the
; pictures of the programs on the disk (UPDATEDB), is read only to add one.
;
; Mouse: a click chooses, a second starts, dragging moves (onto a page's
; tab: to that page). Keys: the cursor keys go to the nearest icon that
; way, past the last one to the next page, a letter to the next name, F3
; and F5 or a number to a page, RETURN starts; C= + A adds, DEL removes (an
; empty page too), C= + M moves with the cursor keys, C= + N a new page,
; C= + R its name, C= + S saves (also done before a program starts), C= + Q
; quits.
;
; The desk (rows 1-22) is drawn at BSCR/BCOL and copied, so nothing
; flickers; an icon being dragged is drawn on the screen itself, over what
; is there without it.
; ===========================================================================

        .macpack longbranch
        .include "sys.inc"
        .include "proginfo.inc"
THEME_MODES = 1                 ; light (its own colours: blue)
        .include "theme.inc"
GLYPHS_FONT = 1                 ; the ROM's upper case and graphics set
        .include "glyphs.inc"
ULT_XDOS = 0                    ; xdos64's stub only (rx_keep, progfind.inc)
        .include "ultapi.inc"

.define DESK_VERSION "0.01"

SHELL_ID = 'F'                  ; the launcher (docs/SHELL.md)
.define SHELL_FILE "FLY.R*"

SCREEN  = $0400
COLRAM  = $D800
BSCR    = $3C00                 ; the desk drawn, then copied to SCREEN
BCOL    = $4000
SPR_DATA = $3800                ; the pointer (ports.inc)
TXT     = $4800                 ; -DESK's lines
TXT_TOP = $6E                   ;  (the page they must end before)
ICN     = $7000                 ; -ICONS's, to $97FF
TMPB    = $9800                 ; lines on their way in
RES_AT  = $A000                 ; a resource file's address

VIC_RASTER = $D012
VIC_MEMSETUP = $D018
VIC_BORDER = $D020
VIC_BG0    = $D021
CIA1_PRA = $DC00
FRAME_LINE = 251

OSCR    = $9800                 ; TMPB's room: what was on the screen, while
OCOL    = $9C00                 ;  one page slides or flies over the other
BW      = 12                    ; a group's box
BH      = 6
STEPS   = 9                     ; a flight's steps
MAXI    = 64                    ; icons
MAXP    = 9                     ; pages
MAXA    = 100                   ; programs in -ICONS
LAB_MAX = 16                    ; a name's characters
PG_MAX  = 8                     ;  a page's
NONE    = $FF                   ; sel: no icon (an empty page)
TAB_ROW = 23
DESK_N  = 22*40                 ; the desk's cells, from row 1

C_DESK  = 6                     ; the desk, the ink of the bars: blue
C_BAR   = 1                     ; the title bar
C_STAT  = 15                    ; the status line
C_MSG   = 7                     ;  a message there
C_LABEL = 1
C_ROW   = 1                     ; the list of programs
C_SELR  = 3

KEY_RET = $0D
KEY_DEL = $14
KEY_STOP = $03
KEY_ARROW = $5F
KEY_CBM_A = $B0
KEY_CBM_M = $A7
KEY_CBM_N = $AA
KEY_CBM_Q = $AB
KEY_CBM_R = $B2
KEY_F3  = $86
KEY_F5  = $87
KEY_CBM_S = $AE

TOK_REM = $8F
T_AT    = 8                     ; a line's text after its kind (link,
                                ;  number, REM X space, kind)

WX = 11                         ; the list of programs
WW = 18
WY = 2
WN = 20                         ;  its rows

        .segment "ZEROPAGE"
sp1:    .res 2                  ; a row on the screen (or BSCR)
kp:     .res 2                  ;  its colours
pp:     .res 2                  ; a picture, read
lp:     .res 2                  ; a line
        .segment "ZPX": zeropage
q:      .res 2
r:      .res 2
u:      .res 2

        .segment "LOADADDR"
        .word $0801

        .include "fly.r64.inc"
        .segment "EXEHDR"       ; 10 SYS ..., then the letters
        prog_info "+PNCEIDGKJH #TEI"

        .segment "CODE"

start:  jsr sys_init            ; what sys_back gives back (app.inc)
        lda #0
        ldx #vars_n-1
:       sta vars,x
        dex
        bpl :-
        lda FA                  ; the drive DESK came from (8 if lower)
        cmp #8
        bcs :+
        lda #8
:       sta drive
        jsr rx_keep             ; a copy in the REU, as loaded (xdos64)
        jsr sh_start            ; the launcher; back from a program?
        ldx #0
        stx back
        cmp #1
        bne :+
        sta back
        lda k_shdev
        sta drive
        lda k_state
        sta sel
        lda k_state+1
        sta page
        lda k_err
        sta err
        lda #$FF
        sta k_err
:       lda #$80                ; SHIFT + C= does not switch the letters
        sta MODE
        lda #0
        sta VIC_SPREN
        sta NDX
        lda VIC_MEMSETUP        ; the ROM's upper case and graphics
        and #$F1
        ora #$04
        sta VIC_MEMSETUP
        lda #C_DESK
        sta VIC_BG0
        sta VIC_BORDER
        lda #NONE
        sta shown
        sta e_on
        lda #0
        sta ptr_hoty
        lda #1
        sta lv
        sta shown_lv
        lda back                ; back from a program: the desk read
        bne :+                  ;  first, then the TV switched on
        jsr draw_frame
:       jsr desk_load
        jsr parse
        jsr page_fit
        lda back
        beq :+
        jsr fx_back
        jsr draw_frame
:       jsr sel_page
        lda err                 ; the program did not load: said
        cmp #$F0
        bcc :+
        cmp #$FF
        beq :+
        lda #<t_notst
        ldy #>t_notst
        jsr msg
        jmp @in
:       lda n_i
        bne @in
        lda #<t_empty
        ldy #>t_empty
        jsr msg
@in:    lda #0
        sta dirty
        jsr mouse_init
        jsr mouse_irq_on

; the loop: once a frame, the mouse, the joystick, the keys
loop:   lda VIC_RASTER
        cmp #FRAME_LINE
        bne loop
:       cmp VIC_RASTER
        beq :-
        inc frame
        jsr mouse
        jsr edge
        jsr joy_keys
        jsr GETIN
.ifdef FEEDBACK
        jsr fb_key              ; C= + B, a click on the @: feedback
.endif
        beq loop
        jsr key
        jmp loop

; ---------------------------------------------------------------------------
; Keys

key:    ldx mode
        beq :+
        dex
        jeq key_list
        jmp key_name
:       pha
        lda msg_on              ; a message: gone with the next key
        beq :+
        jsr draw_help
:       pla
        cmp #KEY_DEL
        beq :+
        ldx #0
        stx del_on
:       ldx #N_KEYS-1
@l:     cmp keys,x
        beq @do
        dex
        bpl @l
        cmp #'1'                ; a number: that group
        bcc @r
        cmp #'9'+1
        bcs :+
        sbc #'1'-1              ; (carry clear)
        jmp go_in
:       cmp #'A'                ; a letter: the next name
        bcc @r
        cmp #'Z'+1
        bcs @r
        jmp k_letter
@do:    txa
        cpx #N_BOTH             ; (an icon's: not among the groups)
        bcc :+
        ldy lv
        beq @r
:       asl a
        tax
        lda acts+1,x
        pha
        lda acts,x
        pha
@r:     rts

keys:   .byte $91, $11, $9D, $1D, KEY_RET, KEY_CBM_S, KEY_CBM_Q
        .byte KEY_CBM_N, KEY_CBM_R, KEY_F3, KEY_F5, 'C'
N_BOTH = * - keys
        .byte KEY_DEL, KEY_CBM_A, KEY_CBM_M, $13, KEY_ARROW, KEY_STOP
N_KEYS = * - keys
acts:   .word k_dir-1, k_dir-1, k_dir-1, k_dir-1, k_return-1
        .word k_save-1, quit-1
        .word k_new-1, k_rename-1, k_prev-1, k_next-1, k_cli-1
        .word k_del-1, k_add-1, k_move-1, sel_page-1, go_up-1, go_up-1

; go_up: from a group to the groups (the left arrow, STOP, the right
; button): it flies down into its box; go_in: into the group A
go_up:  lda #0
        sta moving
        sta lv
        jsr draw_help
        jmp show
go_in:  cmp n_pg
        bcs :+
        sta page
        lda #1
        sta lv
        jsr draw_help
        jmp sel_page
:       rts

; k_prev, k_next: the page before, after (round)
k_prev: ldx page
        bne :+
        ldx n_pg
:       dex
        txa
        jmp page_go
k_next: ldx page
        inx
        txa
        cmp n_pg
        bcc page_go
        lda #0
; page_go: the page A (none: nothing), its first icon chosen
page_go:
        cmp n_pg
        bcs pg_r
        cmp page
        beq pg_r
        sta page
; sel_page: the page's first icon chosen (the one before, if it is there)
sel_page:
        lda #0
        sta moving
        ldx sel
        cpx n_i
        bcs @f
        lda i_pg,x
        cmp page
        beq @go
@f:     ldx #0
:       cpx n_i
        bcs @no
        lda i_pg,x
        cmp page
        beq @go
        inx
        bne :-
@no:    ldx #NONE
@go:    stx sel
        jmp show
pg_r:   rts
page_fit:
        lda page
        cmp n_pg
        bcc :+
        ldx n_pg
        dex
        stx page
:       rts

; k_letter: the next icon whose name starts with A, on any page
k_letter:
        sta tmp
        ldy n_i
        beq @r
        ldx sel                 ; (none: from 0)
@l:     inx
        cpx n_i
        bcc :+
        ldx #0
:       sty cnt
        jsr label_of            ; q: its @ line (carry set: none)
        bcs :+
        ldy #T_AT+6
        lda (q),y
        cmp tmp
        beq @yes
:       ldy cnt
        dey
        bne @l
@r:     rts
@yes:   txa
        ldy lv
        bne :+                  ; (from the groups: into its)
        inc lv
        ldy #NONE
        sty sel
        pha
        jsr draw_help
        pla
:       jmp select

; k_dir: a cursor key: the nearest icon that way, none left or right the
; page there (or, moving, the chosen one a cell that way). X = the key's number x 2 (0 up, 2 down, 4 left,
; 6 right)
k_dir:  txa
        lsr a
        sta dir
        lda lv
        jeq @turn               ; (among the groups: the box there)
        lda moving
        jne @mv
        ldx sel
        inx
        jeq @turn               ; (an empty page)
        dex
        jsr centre
        lda cx
        sta cx0
        lda cy
        sta cy0
        lda #$FF
        sta best
        ldx #0
@l:     cpx sel
        beq @n
        lda i_pg,x
        cmp page
        bne @n
        jsr centre
        lda cx
        sec
        sbc cx0
        sta cx                  ; dx, dy (signed)
        lda cy
        sec
        sbc cy0
        sta cy
        lda dir
        cmp #2
        bcs :+
        lda cy                  ; up, down: dy first
        ldy cx
        jmp :++
:       lda cx
        ldy cy
:       sty tmp                 ; A along, tmp across
        pha
        lda dir
        lsr a
        pla
        bcs :+
        eor #$FF                ; (up, left: the other way)
        adc #1
:       cmp #0
        beq @n
        bmi @n
        sta cost
        lda tmp
        bpl :+
        eor #$FF
        clc
        adc #1
:       asl a
        clc
        adc cost
        cmp best
        bcs @n
        sta best
        stx tmp2
@n:     inx
        cpx n_i
        bcc @l
        ldx best
        inx
        beq @turn
        lda tmp2
        jmp select
@turn:  ldx dir                 ; no icon that way: the group there
        jsr nb_of
        bcs @r
        jmp page_go
@r:     rts
@mv:    ldx sel
        lda dir
        lsr a
        bne @lr
        bcs @dn
        dec i_y,x
        bne @set
        inc i_y,x
        rts
@dn:    inc i_y,x
        bne @set
@lr:    bcs @rt
        lda i_x,x
        bne :++
        ldy page                ; (over the edge: to the page there)
        bne :+
        ldy n_pg
:       dey
        jmp @to
:       dec i_x,x
        jmp @set
@to:    tya
        cmp page
        beq @r2
        jmp to_page
@rt:    lda i_x,x
        clc
        adc i_bw,x
        cmp #40
        bcc :+
        ldy page
        iny
        cpy n_pg
        bcc @to
        ldy #0
        beq @to
@r2:    rts
:       inc i_x,x
@set:   jsr clamp
        jsr put_place
        jmp show

; centre: cx, cy = icon X's middle, in half cells
centre: lda i_x,x
        asl a
        adc i_bw,x
        sta cx
        lda i_y,x
        asl a
        adc i_bh,x
        sta cy
        rts

; select: A = an icon: chosen
select: cmp sel
        beq :+
        sta sel
        tax
        lda i_pg,x              ; (its page)
        sta page
        lda #0
        sta moving
        jmp show
:       rts

; k_return: the chosen icon started (moving: put down)
k_return:
        lda lv
        bne :+
        lda page
        jmp go_in
:       lda moving
        beq :+
; k_move: C= + M: the cursor keys move the icon, until RETURN
k_move: ldx sel
        inx
        beq @r
        lda moving
        eor #1
        sta moving
        beq @r
        lda #<t_moving
        ldy #>t_moving
        jmp msg
@r:     jmp draw_help
:       jmp run

; k_del: DEL: the chosen icon taken off the desk, or an empty page (asked
; first)
k_del:  ldx sel
        inx
        bne :+
        lda n_pg                ; (not the only page)
        cmp #2
        bcc @r
:       lda del_on
        bne :+
        inc del_on
        lda #<t_del
        ldy #>t_del
        jmp msg
:       lda #0
        sta del_on
        ldx sel
        inx
        beq @pg
        dex
        jsr icon_lines
        jmp :+
@pg:    ldx page
        jsr page_line
:       jsr cut
        jsr parse
        jsr page_fit
        lda #1
        sta dirty
        jsr sel_page
        jmp draw_help
@r:     rts

; k_new, k_rename: a page's name typed
k_new:  lda n_pg
        cmp #MAXP
        bcs kn_full
        lda #3
        bne :+
k_rename:
        lda #4
:       sta mode
        lda #0
        sta nb_n
        jmp draw_name
kn_full:  lda #<t_full
        ldy #>t_full
        jmp msg

k_save: jsr save
        bne @no
        lda #<t_saved
        ldy #>t_saved
        jmp msg
@no:    jmp msg_drive

; quit: the desk saved if it changed; back to the shell that started DESK,
; or BASIC
quit:   jsr keep
        jsr sh_leave
        jmp sys_quit

; keep: saved if it changed; carry set: it could not be (said; asked
; again, it goes on without)
keep:   lda dirty
        beq @ok
        lda #0
        sta dirty
        lda #<t_saving
        ldy #>t_saving
        jsr msg
        jsr save
        beq @ok
        jsr msg_drive
        sec
        rts
@ok:    clc
        rts

; ---------------------------------------------------------------------------
; The mouse

COL_POINT = 10                  ; (bright red: seen on the blue)
mouse:  lda #COL_POINT
        sta VIC_SPRCOL
        jsr mouse_get
        beq :+                  ; (moved: the pointer shown)
        lda mouse_on
        bne :+
        inc mouse_on
        jsr pointer_on
:       lda in_p1               ; the right button: up to the groups
        and #MB_RIGHT
        cmp mb_r
        sta mb_r
        beq :+
        tax
        beq :+
        lda mouse_on
        beq :+
        lda lv
        beq :+
        lda mode
        ora drag
        bne :+
        jmp go_up
:       lda in_p1
        and #MB_LEFT
        tax
        eor mb_prev
        stx mb_prev
        beq @same
        txa
        bne @press
        lda drag                ; let go: put down
        cmp #2
        bne :+
        lda #0
        sta drag
        jsr mouse_cell
        lda mc_row              ; on a tab: to that page
        cmp #TAB_ROW
        bne @here
        jsr tab_at
        bcc @here
        cmp page
        beq @here
        jmp to_page
@here:  ldx sel
        jsr put_place
        jmp show
:       lda #0
        sta drag
@r:     rts
@same:  txa
        beq @r
        lda drag
        beq @r
        jmp dragged
@press: lda mouse_on
        beq @r
        jsr mouse_cell
        lda mode
        jne click_list
        lda msg_on
        beq :+
        jsr draw_help
:       lda #0
        sta moving
        sta del_on
        jsr edge_dir            ; an edge with an arrow: the group there
        bcs :+
        jmp page_go
:       lda mc_row
        bne :+
        lda mc_col              ; the close box
        bne @r1
        jmp quit
:       ldx lv
        bne @in
        ldx n_pg                ; the groups: the box there
@b:     dex
        bmi @r1
        lda mc_col
        sec
        sbc b_col,x
        cmp #BW
        bcs @b
        lda mc_row
        sec
        sbc b_row,x
        cmp #BH
        bcs @b
        txa
        jmp go_in
@in:    cmp #TAB_ROW
        bne :+
        jsr tab_at
        bcc @r1
        jmp page_go
@r1:    rts
:       jsr hit
        bcs :+
        rts
:       stx tmp
        lda frame               ; the second soon after the first: start
        sec
        sbc c_frame
        cmp #PORTS_DCLICK
        bcs :+
        cpx sel
        bne :+
        lda c_any
        beq :+
        lda #0
        sta c_any
        jmp run
:       lda frame
        sta c_frame
        lda #1
        sta c_any
        sta drag
        lda mc_col              ; where it is held
        sta pr_c
        sec
        sbc i_x,x
        sta dr_c
        lda mc_row
        sta pr_r
        sec
        sbc i_y,x
        sta dr_r
        txa
        jmp select

; edge_dir: X = the side of the screen the pointer is at (a character from
; it), A = the group there; carry set: neither
edge_dir:
        lda mouse_on
        beq @no
        lda mode
        ora drag
        bne @no
        lda lv
        beq @no
        jsr mouse_cell
        ldx #2
        lda mc_row
        beq @top                ; (the title bar: up, but for its corners)
        lda mc_col
        beq @is
        inx
        cmp #39
        beq @is
        ldx #1
        lda mc_row
        cmp #24
        beq @is
@no:    sec
        rts
@top:   ldx #0
        lda mc_col
        beq @no
        cmp #39
        beq @no
@is:    jmp nb_of

; edge: the pointer an arrow towards the side it is at, if a group is there
; (the user, 2026-12-31: "at the edge of the screen (1 char or so) a mouse
; turns into an arrow towards border")
edge:   lda mouse_on
        beq @r
        jsr edge_dir
        bcc :+
        ldx #NONE
:       cpx e_on
        beq @r
        stx e_on
        inx
        beq @off
        dex
        php                     ; (the pointer moves by the IRQ)
        sei
        lda e_hx,x
        sta ptr_hot
        lda e_hy,x
        sta ptr_hoty
        lda #$FE                ; (no shape of ports.inc's)
        sta ptr_shape
        lda e_end,x
        tay
        ldx #62
        lda #0
:       sta SPR_DATA,x
        dex
        bpl :-
        ldx #14*3
@c:     lda e_pic,y
        sta SPR_DATA+1,x
        dey
        lda e_pic,y
        sta SPR_DATA,x
        dey
        dex
        dex
        dex
        bpl @c
        jsr pointer_pos
        plp
@r:     rts
@off:   lda #0
        sta ptr_hoty
        jmp pointer_shape

; nb_of: A = the group beside this one, X = 0 above, 1 below, 2 left, 3
; right; carry set: none there; X kept
nb_of:  ldy page
        lda side,y
        and dbit,x
        bne @no
        tya
        clc
        adc d_add,x
        cmp n_pg                ; (carry set: there is none)
        rts
@no:    sec
        rts
side:   .byte 4+1, 1, 8+1, 4, 0, 8, 4+2, 2, 8+2
dbit:   .byte 1, 2, 4, 8
d_add:  .byte $FD, 3, $FF, 1

; dragged: the button held on the chosen icon: it follows the pointer
; (from two cells on: a click that slips moves nothing)
dragged:
        jsr mouse_cell
        ldx sel
        lda drag
        cmp #2
        beq @on
        lda mc_col
        sec
        sbc pr_c
        jsr abs
        sta tmp
        lda mc_row
        sec
        sbc pr_r
        jsr abs
        clc
        adc tmp
        cmp #2
        bcc @r
        inc drag
        lda sel                 ; the desk without it, behind
        sta skip
        jsr compose
        lda #$FF
        sta skip
@on:    ldx sel
        lda i_x,x
        sta ox
        lda i_y,x
        sta oy
        lda mc_col
        sec
        sbc dr_c
        bcs :+
        lda #0
:       sta i_x,x
        lda mc_row
        sec
        sbc dr_r
        beq :+
        bcs :++
:       lda #1
:       sta i_y,x
        jsr clamp
        lda i_x,x
        cmp ox
        bne :+
        lda i_y,x
        cmp oy
        beq @r
:       jsr restore             ; what was under it
        jsr to_screen
        ldx sel
        jmp draw_icon
@r:     rts

abs:    bpl :+
        eor #$FF
        clc
        adc #1
:       rts

; restore: the chosen icon's box at ox, oy from the desk behind
restore:
        ldx sel
        lda i_bh,x
        sta cnt
        lda oy
        sta tmp
@row:   ldy tmp
        lda row_lo,y
        clc
        adc ox
        sta sp1
        sta kp
        sta q
        sta r
        lda row_hi,y
        adc #0
        pha
        adc #>SCREEN
        sta sp1+1
        pla
        pha
        adc #>COLRAM
        sta kp+1
        pla
        pha
        adc #>BSCR
        sta q+1
        pla
        adc #>BCOL
        sta r+1
        ldy i_bw,x
        dey
:       lda (q),y
        sta (sp1),y
        lda (r),y
        sta (kp),y
        dey
        bpl :-
        inc tmp
        dec cnt
        bne @row
        rts

; hit: X = the icon at mc_col, mc_row (the one in front), carry set
hit:    ldx sel                 ; the chosen one is in front
        cpx n_i
        bcs @all
        jsr @in
        bcs @r
@all:   ldx n_i
@l:     dex
        bmi @no
        jsr @in
        bcc @l
@r:     rts
@no:    clc
        rts
@in:    lda mc_col              ; carry set: icon X is there
        sec
        sbc i_x,x
        bcc @no
        cmp i_bw,x
        bcs @no
        lda i_pg,x
        cmp page
        bne @no
        lda mc_row
        sec
        sbc i_y,x
        bcc @no
        cmp i_bh,x
        bcs @no
        sec
        rts

; ---------------------------------------------------------------------------
; Drawing

to_screen:
        lda #>SCREEN
        ldy #>COLRAM
        bne :+
to_desk:
        lda #>BSCR
        ldy #>BCOL
:       sta v_scr
        sty t_col
        rts

; show: the desk drawn, then on the screen: another page than before
; slides in from the side it lies on (the pages as the groups' boxes, three
; to a row); into a group, up from its box; to the groups, down into it
show:   jsr compose
        ldy shown_lv
        lda lv
        sta shown_lv
        ldx shown
        lda page
        sta shown
        cpx #NONE
        beq blit
        cpy lv
        bne @fly
        cpx page
        beq blit
        tya
        beq blit                ; (another box chosen)
        stx sl
        ldy #1                  ; the way: 0 up, 1 down, 2 left, 3 right
        lda third,x
        ldx page
        cmp third,x
        bne :+
        ldy #3
:       cpx sl
        bcs :+
        dey
:       sty sl_way
        jsr fx_on
        bcs blit
        jsr draw_tabs
        jsr behind
        jsr pan
        jmp blit
@fly:   jsr fx_on
        bcs blit
        jsr behind
        jsr fly
blit:   ldx #0
:       .repeat 4, i
        lda BSCR+40+i*(DESK_N/4),x
        sta SCREEN+40+i*(DESK_N/4),x
        lda BCOL+40+i*(DESK_N/4),x
        sta COLRAM+40+i*(DESK_N/4),x
        .endrepeat
        inx
        cpx #DESK_N/4
        bne :-
        ; (on: the tabs)

; draw_tabs: the pages' names on row 23, the one shown lit; tab_e: each
; one's end (the column after it)
draw_tabs:
        ldx #39
:       lda #' '
        sta SCREEN+TAB_ROW*40,x
        dex
        bpl :-
        lda lv                  ; (among the groups: none)
        beq @tr
        lda #0
        sta ii
        ldy #1                  ; Y: the column
@pg:    ldx ii
        lda #C_STAT
        cpx page
        bne :+
        lda #C_SELR
:       sta pcol
        lda pg_lo,x
        sta q
        lda pg_hi,x
        sta q+1
        beq @end                ; (no line: one page without a name)
        lda #T_AT
        sta tmp
        lda #' '
        jsr @put
@c:     sty cc
        ldy tmp
        lda (q),y
        ldy cc
        cmp #0
        beq :+
        jsr @put
        inc tmp
        lda tmp
        cmp #T_AT+PG_MAX
        bcc @c
:       lda #' '
        jsr @put
@end:   ldx ii
        tya
        sta tab_e,x
        iny
        inx
        stx ii
        cpx n_pg
        bcc @pg
@tr:    rts
@put:   cpy #40
        bcs :+
        jsr scr_rev
        sta SCREEN+TAB_ROW*40,y
        lda pcol
        sta COLRAM+TAB_ROW*40,y
        iny
:       rts

; behind: what is on the screen, kept at OSCR/OCOL
behind: ldx #0
:       .repeat 4, i
        lda SCREEN+40+i*(DESK_N/4),x
        sta OSCR+40+i*(DESK_N/4),x
        lda COLRAM+40+i*(DESK_N/4),x
        sta OCOL+40+i*(DESK_N/4),x
        .endrepeat
        inx
        cpx #DESK_N/4
        bne :-
        rts

frame_wait:
        lda VIC_RASTER
        cmp #FRAME_LINE
        bne frame_wait
:       cmp VIC_RASTER
        beq :-
        rts

; pan: the screen moves over to the page at BSCR/BCOL, sl_way's way, in 8
; steps
pan:    lda #0
        sta f_k
@s:     ldx f_k                 ; how far: columns, or rows
        lda sl_way
        cmp #2
        bcs :+
        lda sl_r,x
        ldy #TAB_ROW-1
        bne :++
:       lda sl_c,x
        ldy #40
:       sta f_e
        lda sl_way
        lsr a
        bcc :+                  ; right, down: the old page's rest first
        lda #>OSCR
        sta f_src
        lda #>BSCR
        sta f_bak
        bne :++
:       tya                     ; left, up: the new one's end first
        sec
        sbc f_e
        sta f_e
        lda #>BSCR
        sta f_src
        lda #>OSCR
        sta f_bak
:       jsr frame_wait
        jsr slide2
        inc f_k
        lda f_k
        cmp #8
        bcc @s
        rts
sl_c:   .byte 3, 8, 14, 20, 26, 32, 37, 40
sl_r:   .byte 2, 5, 8, 12, 15, 18, 20, 22
third:  .byte 0, 0, 0, 1, 1, 1, 2, 2, 2

; slide2:the page f_src from its column (row) f_e on, then the page f_bak
; from its first
slide2: lda #1
        sta crow
@row:   ldx crow
        lda row_lo,x
        sta @d1+1
        sta @d2+1
        sta @d3+1
        sta @d4+1
        lda row_hi,x
        ora #>SCREEN
        sta @d1+2
        sta @d3+2
        eor #>SCREEN ^ >COLRAM
        sta @d2+2
        sta @d4+2
        lda sl_way
        cmp #2
        bcc @v
        lda #40                 ; across: the row from both pages
        sec
        sbc f_e
        sta f_to
        lda row_lo,x
        clc
        adc f_e
        sta @s1+1
        sta @s2+1
        lda row_hi,x
        adc f_src
        sta @s1+2
        adc #4
        sta @s2+2
        lda row_lo,x
        sec
        sbc f_to
        sta @b1+1
        sta @b2+1
        lda row_hi,x
        sbc #0
        clc
        adc f_bak
        sta @b1+2
        clc
        adc #4
        sta @b2+2
        bne @go
@v:     lda #40                 ; down, up: the row from one of them
        sta f_to
        txa
        clc
        adc f_e
        ldy f_src
        cmp #TAB_ROW
        bcc :+
        sbc #TAB_ROW-1
        ldy f_bak
:       tax
        lda row_lo,x
        sta @s1+1
        sta @s2+1
        tya
        clc
        adc row_hi,x
        sta @s1+2
        adc #4
        sta @s2+2
@go:    ldy #0
        lda f_to
        beq @b1
@s1:    lda OSCR,y
@d1:    sta SCREEN,y
@s2:    lda OCOL,y
@d2:    sta COLRAM,y
        iny
        cpy f_to
        bne @s1
        cpy #40
        bcs @n
@b1:    lda BSCR,y
@d3:    sta SCREEN,y
@b2:    lda BCOL,y
@d4:    sta COLRAM,y
        iny
        cpy #40
        bne @b1
@n:     inc crow
        lda crow
        cmp #TAB_ROW
        jcc @row
        rts

; fly: into a group (lv 1) its page grows out of its box to the whole
; screen, up to the groups the page shrinks into it; a step a frame or two.
; The page is made smaller cell by cell (fly_step)
fly:    lda page
        sta f_t
        lda #>BSCR
        ldy #>OSCR
        ldx lv
        dex
        beq :+
        lda #>OSCR
        ldy #>BSCR
        ldx #1
:       sta f_src
        sty f_bak
        stx f_dir
        ldx f_t                 ; from: the button; before: the same, or
        lda f_dir               ;  the whole
        bne :+
        lda b_col,x
        sta f_pl
        clc
        adc #BW
        sta f_pr
        lda b_row,x
        sta f_pt
        clc
        adc #BH
        sta f_pb
        bne @go
:       lda #0
        sta f_pl
        lda #40
        sta f_pr
        lda #1
        sta f_pt
        lda #TAB_ROW
        sta f_pb
@go:    lda #0
        sta f_k
@step:  ldx f_k
        lda f_dir
        beq :+
        lda #STEPS-1            ; (down: the steps from the end)
        sec
        sbc f_k
        tax
:       lda ease,x
        sta f_e
        jsr fly_box
        jsr frame_wait
        jsr fly_step
        lda f_l                 ; this box is the one before
        sta f_pl
        lda f_r
        sta f_pr
        lda f_tp
        sta f_pt
        lda f_b
        sta f_pb
        inc f_k
        lda f_k
        cmp #STEPS
        bcc @step
        rts
ease:   .byte 1, 2, 4, 6, 8, 10, 13, 15, 16

; fly_box: f_l f_r f_tp f_b: the box f_e sixteenths from the button to the
; whole
fly_box:
        ldx f_t
        lda b_col,x
        ldy #0
        jsr lerp
        sta f_l
        ldx f_t
        lda b_col,x
        clc
        adc #BW
        ldy #40
        jsr lerp
        sta f_r
        ldx f_t
        lda b_row,x
        ldy #1
        jsr lerp
        sta f_tp
        ldx f_t
        lda b_row,x
        clc
        adc #BH
        ldy #TAB_ROW
        jsr lerp
        sta f_b
        rts

; lerp: A = (A * (16 - f_e) + Y * f_e) / 16
lerp:   sta tmp
        sty tmp2
        lda #8                  ; (rounded)
        sta num
        lda #0
        sta num+1
        ldx #16
@l:     cpx f_e
        beq :+
        bcc :+
        lda tmp
        bcs @a
:       lda tmp2
@a:     clc
        adc num
        sta num
        bcc :+
        inc num+1
:       dex
        bne @l
        lda num+1
        asl a
        asl a
        asl a
        asl a
        sta num+1
        lda num
        lsr a
        lsr a
        lsr a
        lsr a
        ora num+1
        rts

; fly_step: the page f_src in the box, the page f_bak where the box before
; was and this one is not
fly_step:
        lda #0                  ; mp: for each column of the box the page's
        sta tmp
        sta tmp2                ;  (tmp2: the column, tmp: the rest)
        lda f_r
        sec
        sbc f_l
        sta f_w
        ldy f_l
@m:     lda tmp2
        sta mp,y
        lda tmp
        clc
        adc #40
:       cmp f_w
        bcc :+
        sbc f_w
        inc tmp2
        bne :-
:       sta tmp
        iny
        cpy f_r
        bcc @m
        lda f_b
        sec
        sbc f_tp
        sta f_h
        lda #1
        sta f_sr                ; the page's row
        lda #0
        sta tmp
        ldx f_pt                ; the rows: of both boxes
        cpx f_tp
        bcc :+
        ldx f_tp
:       stx crow
@row:   ldx crow
        lda row_lo,x
        sta @d1+1
        sta @d2+1
        sta @d3+1
        sta @d4+1
        sta @b1+1
        sta @b2+1
        lda row_hi,x
        ora #>SCREEN
        sta @d1+2
        sta @d3+2
        eor #>SCREEN ^ >COLRAM
        sta @d2+2
        sta @d4+2
        lda row_hi,x
        ora f_bak
        sta @b1+2
        clc
        adc #4
        sta @b2+2
        cpx f_tp
        bcc @all
        cpx f_b
        bcs @all
        ldx f_sr
        lda row_lo,x
        sta @s1+1
        sta @s2+1
        lda row_hi,x
        ora f_src
        sta @s1+2
        clc
        adc #4
        sta @s2+2
        ldy f_l
@in:    ldx mp,y
@s1:    lda BSCR,x
@d1:    sta SCREEN,y
@s2:    lda BCOL,x
@d2:    sta COLRAM,y
        iny
        cpy f_r
        bcc @in
        lda tmp                 ; the page's next row
        clc
        adc #TAB_ROW-1
:       cmp f_h
        bcc :+
        sbc f_h
        inc f_sr
        bne :-
:       sta tmp
        ldy f_pl                ; beside it: the page behind
        lda f_l
        jsr @bak
        ldy f_r
        lda f_pr
        jsr @bak
        jmp @next
@all:   ldy f_pl
        lda f_pr
        jsr @bak
@next:  inc crow
        lda crow
        cmp f_pb
        jcc @row
        cmp f_b
        jcc @row
        rts
@bak:   sta f_to
:       cpy f_to
        bcs :+
@b1:    lda OSCR,y
@d3:    sta SCREEN,y
@b2:    lda OCOL,y
@d4:    sta COLRAM,y
        iny
        bne :-
:       rts
        .assert (>SCREEN & 3) = 0 && (>COLRAM & 3) = 0 && (>BSCR & 3) = 0 && (>OSCR & 3) = 0 && BCOL = BSCR+$400 && OCOL = OSCR+$400, error, "fly_step: row_hi or-ed in"

; fx_on: carry clear: the effects are on (PREFS's EFFECTS)
fx_on:  jsr prefs_ok
        bcc @r                  ; (not known: on)
        lda KEEP_DRIVE
        and #KD_NOFX
        cmp #1
@r:     rts

; The effects xdos64 keeps in the REU (docs/XDOS.md, Effects), in ICN's
; room: fx_back the TV switched on, fx_open the chosen icon grown to the
; whole screen, in BASIC's colours. Without them nothing
FX_BUF = ICN
fx_back:
        ldx #FXE_TV
        lda #0
        sta fx_bd
        lda #C_DESK
        jmp fx_go
fx_open:
        ldx sel                 ; from its middle (none: the first's)
        cpx #NONE
        bne :+
        ldx #0
:       lda i_bh,x
        lsr a
        clc
        adc i_y,x
        sta fxp_row
        lda i_bw,x
        lsr a
        clc
        adc i_x,x
        sta fxp_col
        lda #0
        sta VIC_SPREN
        lda qu_vic+4            ; the border and the background sys_back
        jsr prefs_ok            ;  gives, as Bench's
        bcc :+
        lda KEEP_COLS
        lsr a
        lsr a
        lsr a
        lsr a
:       and #$0F
        ora #FXP_BEND
        sta fx_bd
        lda qu_vic+5
        jsr prefs_ok
        bcc :+
        lda KEEP_COLS
:       and #$0F
        ldx #FXE_ZOOM
fx_go:  sta fx_pp
        stx sl
        jsr fx_on
        bcs @r
        lda app_xd
        beq @r
        lda fx_pp
        sta fxp_paper
        lda sl
        sta fxp_eff
        lda #0
        sta fxp_dir
        sta fxp_dur
        lda fx_bd
        sta fxp_bord
        lda #COL_SEL
        sta fxp_edge
        lda #COL_INK
        sta fxp_dark
        lda #COL_PAPER
        sta fxp_bright
        xfx FX_BUF
@r:     rts

; tab_at: A = the page whose tab is at mc_col, carry set
tab_at: ldx #0
        ldy #1                  ; (its start)
@l:     cpy mc_col
        beq :+
        bcs @no
:       lda mc_col
        cmp tab_e,x
        bcc @yes
        ldy tab_e,x
        iny
        inx
        cpx n_pg
        bcc @l
@no:    clc
        rts
@yes:   txa
        sec
        rts

; compose: the page's icons at BSCR/BCOL, the chosen one last (skip: not it)
compose:
        ldx #DESK_N/4
        lda #' '
:       .repeat 4, i
        sta BSCR+39+i*(DESK_N/4),x
        .endrepeat
        dex
        bne :-
        jsr to_desk
        lda lv
        jeq boxes
        lda #0
        sta ii
@l:     ldx ii
        cpx n_i
        bcs @sel
        cpx sel
        beq :+
        lda i_pg,x
        cmp page
        bne :+
        jsr draw_icon
:       inc ii
        bne @l
@sel:   ldx sel                 ; the chosen one in front
        cpx skip
        beq @r
        cpx n_i
        bcs @r
        jmp draw_icon
@r:     rts

; boxes: the groups: a plain box each, its name in it (the user,
; 2026-12-31: "keep groups graphics simple, just boxes")
boxes:  ldx #0
@l:     lda b_row,x
        sta crow
        lda b_col,x
        sta cl0
        lda #BH
        sta cnt
@row:   lda crow
        jsr row_at
        lda b_ink,x
        cpx page
        bne :+
        lda #C_LABEL
:       ldy #BW-1
:       sta (kp),y
        pha
        lda #$A0
        sta (sp1),y
        pla
        dey
        bpl :-
        inc crow
        dec cnt
        bne @row
        lda pg_lo,x             ; the name, in the middle
        sta q
        lda pg_hi,x
        sta q+1
        beq @n
        ldy #T_AT
:       lda (q),y
        beq :+
        iny
        cpy #T_AT+PG_MAX
        bcc :-
:       tya
        sec
        sbc #T_AT
        sta cc
        lda #BW
        sbc cc                  ; (carry set)
        lsr a
        clc
        adc b_col,x
        sta cl0
        lda b_row,x
        clc
        adc #BH/2
        jsr row_at
        lda q
        clc
        adc #T_AT
        sta q
        bcc :+
        inc q+1
:       ldy #0
:       cpy cc
        bcs @n
        lda (q),y
        jsr scr_rev
        sta (sp1),y
        iny
        bne :-
@n:     inx
        cpx n_pg
        jcc @l
        rts

; row_at: sp1, kp = the row A, column cl0, where v_scr, t_col say
row_at: tay
        lda row_lo,y
        clc
        adc cl0
        sta sp1
        sta kp
        lda row_hi,y
        adc #0
        pha
        adc v_scr
        sta sp1+1
        pla
        adc t_col
        sta kp+1
        rts

; draw_icon: icon X: its picture, its name under it
draw_icon:
        stx di
        lda #0
        sta rv                  ; (its colour: chosen, with no picture of
        sta prev                ;  its own for that)
        lda p0_lo,x
        ldy p0_hi,x
        cpx sel
        bne @p
        lda #C_SELR
        sta rv
        lda p1_hi,x
        beq :+
        tay
        lda #0
        sta rv
        lda p1_lo,x
        jmp @p
:       lda p0_lo,x
@p:     jsr pic_at
        lda i_bw,x              ; in the middle of its box
        sec
        sbc i_pw,x
        lsr a
        clc
        adc i_x,x
        sta cl0
        lda i_y,x
        sta crow
        lda #1
        sta pcol
@row:   lda crow
        jsr row_at
        lda #0
        sta cc
@c:     jsr getp
        beq @name
        cmp #'/'
        bne :+
        inc crow
        bne @row
:       cmp #'.'
        bne :+
        inc cc
        bne @c
:       cmp #'['
        bne :+
        lda #$80
        sta prev
        bne @c
:       cmp #']'
        bne :+
        lda #0
        sta prev
        beq @c
:       cmp #'#'
        bne :+
        jsr getp
        sec
        sbc #'0'
        cmp #10
        bcc *+4
        sbc #7
        sta pcol
        jmp @c
:       jsr cell                ; A: its screen code
        eor prev
        ldy cc
        sta (sp1),y
        lda rv
        bne :+
        lda pcol
:       sta (kp),y
        inc cc
        bne @c
@name:  ldx di
        lda i_ll,x
        beq @r
        sta cnt
        lda i_bw,x
        sec
        sbc cnt
        lsr a
        clc
        adc i_x,x
        sta cl0
        lda i_y,x
        clc
        adc i_bh,x
        sec
        sbc #1
        jsr row_at
        jsr label_of
        lda #0
        cpx sel
        bne :+
        lda #$80
:       sta rv
        lda q                   ; q: the name itself
        clc
        adc #T_AT+6
        sta q
        bcc :+
        inc q+1
:       ldy #0
@nm:    lda (q),y
        and #$3F
        ora rv
        sta (sp1),y
        lda rv                  ; (chosen: reversed, cyan)
        beq :+
        lda #C_SELR ^ C_LABEL
:       eor #C_LABEL
        sta (kp),y
        iny
        cpy cnt
        bne @nm
@r:     rts

; cell: A = a character of a picture (^ or _: the next one's graphic, ':
; the next one itself): its screen code
cell:   cmp #'^'
        beq @sh
        cmp #'_'
        beq @cb
        cmp #$27
        bne :+
        jsr getp
:       cmp #$40
        bcc @r
        and #$1F
@r:     rts
@sh:    jsr getp                ; SHIFT + the key
        cmp #'A'
        bcc :+
        cmp #'Z'+1
        bcs :+
        ora #$40
        and #$5F
        rts
:       ldy #N_SYM-1
:       cmp sym,y
        beq :+
        dey
        bne :-
:       lda sym_sh,y
        rts
@cb:    jsr getp                ; C= + the key
        cmp #'A'
        bcc :+
        cmp #'Z'+1
        bcs :+
        tay
        lda cb_let-'A',y
        rts
:       ldy #N_SYM-1
:       cmp sym,y
        beq :+
        dey
        bne :-
:       lda sym_cb,y
        rts
sym:    .byte "*+-@", $5C, "^"
N_SYM = * - sym
sym_sh: .byte $40, $5B, $5D, $7A, $69, $5E
sym_cb: .byte $5F, $66, $5C, $64, $68, $5E
        ;      A    B    C    D    E    F    G    H    I    J    K    L    M
cb_let: .byte $70, $7F, $7C, $6C, $71, $7B, $65, $74, $62, $75, $61, $76, $67
        .byte $6A, $79, $6F, $6B, $72, $6E, $63, $78, $7E, $73, $7D, $77, $6D

; pic_at: pp = the picture of the line at A/Y (its first cell); X kept
pic_at: clc
        adc #T_AT
        sta pp
        tya
        adc #0
        sta pp+1
        rts
; getp: A = its next character (Z set: the end)
getp:   ldy #0
        lda (pp),y
        beq :+
        inc pp
        bne :+
        inc pp+1
        cmp #0
:       rts

; ---------------------------------------------------------------------------
; The lines (docs/DESK.md, The file)

; line_set: lp = TXT; line_k: the line at lp: carry set at the end, else
; A = its kind (0: not a resource line); line_next: lp to the next
line_set:
        lda #<TXT
        sta lp
        lda #>TXT
        sta lp+1
        rts
line_k: ldy #1
        lda (lp),y
        sec
        beq @r
        ldy #4
        lda (lp),y
        cmp #TOK_REM
        bne @no
        iny
        lda (lp),y
        cmp #'X'
        bne @no
        ldy #7
        lda (lp),y
        clc
        rts
@no:    lda #0
        clc
@r:     rts
line_next:
        ldy #4
:       lda (lp),y
        beq :+
        iny
        bne :-
:       tya
        sec
        adc lp
        sta lp
        bcc :+
        inc lp+1
:       rts

; parse: the icons of the lines at TXT
parse:  lda #0
        sta n_i
        sta n_pg
        sta pg_hi
        lda #NONE
        sta skip
        jsr line_set
@l:     jsr line_k
        jcs @end
        cmp #':'                ; a page (more than MAXP: on the last)
        bne :+
        ldx n_pg
        cpx #MAXP
        jcs @n
        lda lp
        sta pg_lo,x
        lda lp+1
        sta pg_hi,x
        inc n_pg
        bne @n
:       ldx n_i
        cmp #'^'
        bne :++
        ldy n_pg                ; (an icon before any: a page with no name)
        bne :+
        iny
        sty n_pg
:       cpx #MAXI
        bcs @more
        dey
        tya
        sta i_pg,x
        lda lp                  ; what it starts: a new icon
        sta t_lo,x
        lda lp+1
        sta t_hi,x
        lda #0
        sta l_hi,x
        sta p0_hi,x
        sta p1_hi,x
        sta i_x,x
        lda #1
        sta i_y,x
        inc n_i
        bne @n
:       dex
        bmi @n
        cmp #'@'
        bne :+
        lda lp                  ; its place and its name
        sta l_lo,x
        lda lp+1
        sta l_hi,x
        ldy #T_AT
        jsr two
        sta i_x,x
        ldy #T_AT+3
        jsr two
        sta i_y,x
        jmp @n
:       cmp #'%'
        bne @n
        lda p0_hi,x             ; its pictures
        bne :+
        lda lp
        sta p0_lo,x
        lda lp+1
        sta p0_hi,x
        bne @n
:       lda lp
        sta p1_lo,x
        lda lp+1
        sta p1_hi,x
@n:     jsr line_next
        jmp @l
@more:  jsr line_next           ; (more than MAXI: kept in the file)
        jsr line_k
        bcc @more
@end:   lda lp                  ; (where the next line would go)
        sta txt_e
        lda lp+1
        sta txt_e+1
        lda n_pg
        bne :+
        inc n_pg
:       ldx #0
:       cpx n_i
        beq :+
        jsr measure
        jsr clamp
        inx
        bne :-
:       rts

; two: A = the number of two digits at lp + Y
two:    lda (lp),y
        and #$0F
        sta tmp
        asl a
        asl a
        adc tmp
        asl a
        sta tmp
        iny
        lda (lp),y
        and #$0F
        clc
        adc tmp
        rts

; label_of: q = icon X's @ line; carry set: none
label_of:
        lda l_lo,x
        sta q
        lda l_hi,x
        sta q+1
        beq :+                  ; (none: carry set)
        clc
        rts
:       sec
        rts

; measure: icon X's sizes: its picture (the larger of the two), its name,
; its box
measure:
        lda #0
        sta i_pw,x
        sta i_bh,x
        sta i_ll,x
        lda p0_hi,x             ; no picture: the general one
        bne :+
        lda #<gen_prog
        sta p0_lo,x
        lda #>gen_prog
        sta p0_hi,x
:       tay                     ; (Y: the page)
        lda p0_lo,x
        jsr mpic
        ldy p1_hi,x
        beq :+
        lda p1_lo,x
        jsr mpic
:       jsr label_of
        bcs @w
        ldy #T_AT+6
:       lda (q),y
        beq :+
        iny
        cpy #T_AT+6+LAB_MAX
        bcc :-
:       tya
        sec
        sbc #T_AT+6
        sta i_ll,x
@w:     lda i_pw,x
        cmp i_ll,x
        bcs :+
        lda i_ll,x
:       sta i_bw,x
        inc i_bh,x              ; (the name's row)
        rts
; mpic: the picture of the line A/Y: i_pw, i_bh its columns and rows if
; more
mpic:   jsr pic_at
        lda #1
        sta crow
@row:   lda #0
        sta cc
@c:     jsr getp
        beq @end
        cmp #'/'
        beq @nr
        cmp #'['
        beq @c
        cmp #']'
        beq @c
        cmp #'#'
        bne :+
        jsr getp
        jmp @c
:       cmp #'^'
        beq :+
        cmp #'_'
        beq :+
        cmp #$27
        bne :++
:       jsr getp
:       inc cc
        bne @c
@nr:    jsr @w
        inc crow
        bne @row
@end:   lda crow
        cmp i_bh,x
        bcc @w
        sta i_bh,x
@w:     lda cc
        cmp i_pw,x
        bcc :+
        sta i_pw,x
:       rts

; clamp: icon X's place so that all of it is on the desk; X kept
clamp:  lda #40
        sec
        sbc i_bw,x
        cmp i_x,x
        bcs :+
        sta i_x,x
:       lda #TAB_ROW
        sec
        sbc i_bh,x
        cmp i_y,x
        bcs :+
        sta i_y,x
:       lda i_y,x
        bne :+
        inc i_y,x
:       rts

; put_place: icon X's place into its line
put_place:
        lda #1
        sta dirty
        jsr label_of
        bcs @r
        ldy #T_AT
        lda i_x,x
        jsr @two
        ldy #T_AT+3
        lda i_y,x
@two:   stx tmp
        ldx #'0'-1
        sec
:       inx
        sbc #10
        bcs :-
        adc #'0'+10
        pha
        txa
        sta (q),y
        iny
        pla
        sta (q),y
        ldx tmp
@r:     rts

; icon_lines: q = icon X's first line, r = the line after its last
icon_lines:
        lda t_lo,x
        sta lp
        lda t_hi,x
        sta lp+1
        jmp lines_to
; page_line: the same, page X's line alone
page_line:
        lda pg_lo,x
        sta q
        sta lp
        lda pg_hi,x
        sta q+1
        sta lp+1
        beq lt_r                ; (none: the empty page has no line)
        jsr line_next
        jmp lt_end
lines_to:
        lda lp
        sta q
        lda lp+1
        sta q+1
:       jsr line_next           ; to the next icon, page or the end
        jsr line_k
        bcs lt_end
        cmp #'^'
        beq lt_end
        cmp #':'
        bne :-
lt_end: lda lp
        sta r
        lda lp+1
        sta r+1
lt_r:   rts

; cut: the lines from q to r taken out
cut:    ldy #0
@c:     lda r                   ; to the end's 0 link
        cmp txt_e
        lda r+1
        sbc txt_e+1
        bcs @end
        lda (r),y
        sta (q),y
        inc q
        bne :+
        inc q+1
:       inc r
        bne @c
        inc r+1
        bne @c
@end:   tya
        sta (q),y
        iny
        sta (q),y
        rts

; put_in: the lines at TMPB (to u) put in at the end of the page X (for
; NONE: at the end of all), then parsed
put_in: inx
        beq @last
        cpx n_pg
        bcs @last
        lda pg_lo,x
        ldy pg_hi,x
        jmp put_at
@last:  lda txt_e
        ldy txt_e+1
; put_at: the same, before the line at A/Y
put_at: sta q
        sty q+1
        lda u                   ; how long
        sec
        sbc #<TMPB
        sta num
        lda u+1
        sbc #>TMPB
        sta num+1
        lda txt_e               ; from past the end's 0 link down: r, to lp
        clc
        adc #2
        sta r
        lda txt_e+1
        adc #0
        sta r+1
        lda r
        clc
        adc num
        sta lp
        lda r+1
        adc num+1
        sta lp+1
        ldy #0
@d:     lda r
        cmp q
        bne :+
        lda r+1
        cmp q+1
        beq @in
:       lda r
        bne :+
        dec r+1
:       dec r
        lda lp
        bne :+
        dec lp+1
:       dec lp
        lda (r),y
        sta (lp),y
        jmp @d
@in:    lda #<TMPB
        sta r
        lda #>TMPB
        sta r+1
@c:     lda num
        ora num+1
        beq @done
        lda (r),y
        sta (q),y
        inc r
        bne :+
        inc r+1
:       inc q
        bne :+
        inc q+1
:       lda num
        bne :+
        dec num+1
:       dec num
        jmp @c
@done:  lda #1
        sta dirty
        jmp parse

; to_page: the chosen icon to the page A: its lines moved there, the page
; shown
to_page:
        sta dir
        ldx sel
        jsr icon_lines
        lda q
        pha
        lda q+1
        pha
        lda #<TMPB
        sta u
        lda #>TMPB
        sta u+1
        ldy #0
@c:     lda (q),y
        sta (u),y
        inc u
        bne :+
        inc u+1
:       inc q
        bne :+
        inc q+1
:       lda q
        cmp r
        bne @c
        lda q+1
        cmp r+1
        bne @c
        pla
        sta q+1
        pla
        sta q
        jsr cut
        jsr parse
        ldx dir
; in_page: the lines at TMPB, an icon's, to the page X, where nothing is
in_page:
        stx page
        jsr put_in
        ldx n_i                 ; it is the page's last
:       dex
        lda i_pg,x
        cmp page
        bne :-
        stx sel
        jsr place
        ldx sel
        jsr put_place
        jmp show

; ---------------------------------------------------------------------------
; Starting

; run: what the chosen icon starts, through the launcher; DESK is loaded
; again after it
; k_cli: C: CLI, from DESK's own drive, back here after it (as in Bench)
k_cli:  jsr keep
        bcs :+
        ldx sel
        stx k_state
        lda page
        sta k_state+1
        lda #<(t_cli-T_AT)
        ldy #>(t_cli-T_AT)
        ldx #1
        jmp run_q
:       rts
t_cli:  .byte "*://:CLI", 0

run:    ldx sel
        inx
        beq run_r
        jsr keep                ; (not saved: said; again: started)
        bcc :+
run_r:  rts
:       ldx sel
        stx k_state
        lda page
        sta k_state+1
        lda t_lo,x
        ldy t_hi,x
        ldx #0
run_q:  stx as_cli              ; (1: CLI, not the icon chosen)
        sta q
        sty q+1
        lda drive
        jsr sh_self
        ldy #T_AT
        lda drive               ; *: DESK's drive, or a number:
        sta dev
        lda (q),y
        cmp #'*'
        bne :+
        iny
        bne @col
:       lda #0
        sta tmp
@dig:   lda (q),y
        cmp #'0'
        bcc @num
        cmp #'9'+1
        bcs @num
        and #$0F
        pha
        lda tmp                 ; x 10
        asl a
        asl a
        adc tmp
        asl a
        sta tmp
        pla
        adc tmp
        sta tmp
        iny
        bne @dig
@num:   lda tmp
        beq @col
        sta dev
@col:   lda (q),y
        cmp #':'
        bne :+
        iny
:       ldx #0
@cp:    lda (q),y
        sta BUF,x
        beq :+
        iny
        inx
        cpx #87
        bcc @cp
        lda #0
        sta BUF,x
:       ldx #0                  ; the name: to a space
:       lda BUF,x
        beq :+
        cmp #' '
        beq :+
        inx
        bne :-
:       stx k_len
        stx COUNT
        txa
        jeq run_r
        lda dev
        sta k_dev
        lda BUF
        cmp #'/'
        bne :+
        cmp BUF+1
        bne :+
        lda dev                 ; //:NAME: in C:, ACC: ... or home
        jsr hm_line
:       jsr fx_open
        jsr sys_back
        ldx #0
:       lda t_load,x
        beq :+
        jsr CHROUT
        inx
        bne :-
:       lda #<(t_cli-T_AT-1)    ; "LOADING", then its name on the desk
        sta q
        lda #>(t_cli-T_AT-1)
        sta q+1
        ldx as_cli
        bne @cn
        ldx sel
        jsr label_of
        bcs :++
@cn:    ldy #T_AT+6
:       lda (q),y
        beq :+
        jsr CHROUT
        iny
        bne :-
:       lda #KEY_RET
        jsr CHROUT
        ldx #$FA                ; a fresh stack for BASIC
        txs
        jmp sh_run

; ---------------------------------------------------------------------------
; Adding: the programs of -ICONS in a list, OTHER first (a name typed)

k_add:  lda n_i
        cmp #MAXI
        bcs @full
        lda txt_e+1
        cmp #TXT_TOP
        bcc :+
@full:  lda #<t_full
        ldy #>t_full
        jmp msg
:       lda #0
        sta moving
        lda a_in                ; -ICONS read once
        bne :+
        lda #<t_read
        ldy #>t_read
        jsr msg
        jsr icons_load
:       lda #0
        sta a_sel
        sta a_top
        lda #1
        sta mode
        lda #<t_addh
        ldy #>t_addh
        jsr msg
        jmp draw_list

; icons_load: -ICONS at ICN, its programs' lines found
icons_load:
        lda #0
        sta a_n
        sta ICN+1
        lda #<ICN
        sta q
        lda #>ICN
        sta q+1
        lda #t_icons_n
        ldx #<t_icons
        ldy #>t_icons
        jsr hm_name
        jsr load
        bcs @r
        inc a_in
        lda #<ICN
        sta lp
        lda #>ICN
        sta lp+1
@l:     jsr line_k
        bcs @r
        cmp #'^'
        bne :+
        ldx a_n
        cpx #MAXA
        bcs @r
        lda lp
        sta a_lo,x
        lda lp+1
        sta a_hi,x
        inc a_n
:       jsr line_next
        jmp @l
@r:     rts

; key_list: a key in the list
key_list:
        cmp #$11
        bne :+
        lda a_sel
        cmp a_n                 ; (0 OTHER, 1.. the programs)
        bcs @r
        inc a_sel
        jmp @fit
:       cmp #$91
        bne :+
        lda a_sel
        beq @r
        dec a_sel
@fit:   jsr list_fit
        jmp draw_list
:       cmp #KEY_RET
        beq list_do
        cmp #KEY_STOP
        beq list_end
        cmp #KEY_ARROW
        beq list_end
        cmp #KEY_CBM_A
        beq list_end
        cmp #'A'                ; a letter: the next program with it
        bcc @r
        cmp #'Z'+1
        bcs @r
        sta tmp2
        lda a_n
        beq @r
        sta cnt
        ldx a_sel
@f:     cpx a_n
        bcc :+
        ldx #0
:       inx
        stx tmp
        jsr a_name
        ldy #0
        lda (q),y
        ldx tmp
        cmp tmp2
        beq @is
        dec cnt
        bpl @f
@r:     rts
@is:    stx a_sel
        jmp @fit

list_end:
        lda #0
        sta mode
        jsr blit
        jmp draw_help

list_do:
        lda a_sel
        beq @type
        ldx a_sel               ; its lines: from -ICONS
        dex
        lda a_lo,x
        sta lp
        lda a_hi,x
        sta lp+1
        lda #0
        sta mode
        jsr add_icon
        jmp draw_help
@type:  lda #2                  ; OTHER: its name typed
        sta mode
        lda #0
        sta nb_n
        jsr blit
        jmp draw_name

list_fit:
        lda a_sel
        cmp a_top
        bcs :+
        sta a_top
:       sec
        sbc a_top
        cmp #WN
        bcc :+
        lda a_sel
        sbc #WN-1
        sta a_top
:       rts

; click_list: a click with the list (or the typing) open: on a row, that
; one; on the arrows of its head, up and down a page; elsewhere, closed
click_list:
        lda mode
        cmp #2
        bcs list_end
        lda mc_col
        sec
        sbc #WX
        bcc list_end
        cmp #WW
        bcs list_end
        sta tmp
        lda mc_row
        sec
        sbc #WY
        bcc list_end
        bne @row
        lda tmp                 ; the head: its arrows
        cmp #WW-3
        beq @up
        cmp #WW-2
        bne @r
        lda a_top
        clc
        adc #WN
        cmp a_n
        beq :+
        bcs @r
:       sta a_top
        sta a_sel
        jmp draw_list
@up:    lda a_top
        sec
        sbc #WN
        bcs :+
        lda #0
:       sta a_top
        sta a_sel
        jmp draw_list
@row:   cmp #WN+1
        jcs list_end
        adc a_top
        sbc #0                  ; (carry clear: - 1)
        cmp a_n
        beq :+
        bcs @r
:       sta a_sel
        jmp list_do
@r:     rts

; a_name: the name of the program X (1..) of -ICONS: q its first
; character, A its length (after the last : or /, to a . or a space)
a_name: dex
        lda a_lo,x
        clc
        adc #T_AT
        sta q
        lda a_hi,x
        adc #0
        sta q+1
; name_in: q = a line's text: the same
name_in:
        ldy #0
@s:     lda (q),y
        beq @e
        cmp #' '
        beq @e
        iny
        cmp #':'
        beq @cut
        cmp #'/'
        bne @s
@cut:   tya
        clc
        adc q
        sta q
        bcc name_in
        inc q+1
        bne name_in
@e:     ldy #0
:       lda (q),y
        beq :+
        cmp #' '
        beq :+
        cmp #'.'
        beq :+
        iny
        cpy #LAB_MAX
        bcc :-
:       tya
        rts

; draw_list: the list on the screen
draw_list:
        jsr to_screen
        lda #WX
        sta cl0
        lda #WY
        jsr row_at
        ldy #WW-1
:       lda t_lhead,y
        jsr scr_rev
        sta (sp1),y
        lda #C_STAT
        sta (kp),y
        dey
        bpl :-
        lda a_top
        sta ii
        lda #WY+1
        sta crow
@row:   lda crow
        jsr row_at
        lda #C_ROW
        ldx ii
        cpx a_sel
        bne :+
        lda #C_SELR
:       sta pcol
        ldy #WW-1
:       lda #$A0
        sta (sp1),y
        lda pcol
        sta (kp),y
        dey
        bpl :-
        ldx ii
        beq @other
        dex
        cpx a_n
        bcs @n
        inx
        jsr a_name
        jmp @put
@other: lda #<t_other
        sta q
        lda #>t_other
        sta q+1
        lda #t_other_n
@put:   sta cnt
        inc sp1                 ; (a column in; not over a page: WX)
        ldy #0
:       cpy cnt
        bcs @n
        lda (q),y
        jsr scr_rev
        sta (sp1),y
        iny
        bne :-
@n:     inc ii
        inc crow
        lda crow
        cmp #WY+1+WN
        bcc @row
        rts

; key_name: a key while a name is typed, on the status line
key_name:
        cmp #KEY_RET
        beq @ok
        cmp #KEY_STOP
        beq @end
        cmp #KEY_ARROW
        beq @end
        cmp #KEY_DEL
        bne :+
        ldx nb_n
        jeq @r
        dec nb_n
        jmp draw_name
:       cmp #' '
        jcc @r
        cmp #$5F
        jcs @r
        ldx nb_n
        cpx #NB_MAX
        jcs @r
        sta nb,x
        inc nb_n
        jmp draw_name
@end:   jmp list_end
@ok:    ldx nb_n
        beq @end
        lda #0
        sta nb,x
        lda mode
        cmp #3
        jcs @page
        ldy #0                  ; a line as -ICONS's: ^*:NAME, or as typed
        lda #':'                ;  with its drive (9:NAME)
:       cmp nb,y
        beq :+
        iny
        cpy nb_n
        bcc :-
:       ldx #0
        cpy nb_n
        bcc :+
        lda #'*'
        sta typed+T_AT
        lda #':'
        sta typed+T_AT+1
        ldx #2
:       ldy #0
:       lda nb,y
        sta typed+T_AT,x
        inx
        iny
        cmp #0
        bne :-
        lda #1                  ; (a link, the end's 0 after it)
        sta typed+1
        lda #0
        sta typed+T_AT,x
        sta typed+T_AT+1,x
        ldx #3
:       lda t_line,x
        sta typed+4,x
        dex
        bpl :-
        lda #'^'
        sta typed+7
        lda #<typed
        sta lp
        lda #>typed
        sta lp+1
        lda #0
        sta mode
        jsr add_icon
        jmp draw_help
@r:     rts
@page:  ldx #3                  ; a page's line, at TMPB
:       lda t_line,x
        sta TMPB+4,x
        sta TMPB,x              ; (a link that is not 0)
        dex
        bpl :-
        lda #':'
        sta TMPB+7
        ldx #0
:       lda nb,x
        sta TMPB+T_AT,x
        inx
        cmp #0
        beq :+
        cpx #PG_MAX
        bcc :-
        lda #0
        sta TMPB+T_AT,x
        inx
:       txa
        clc
        adc #<(TMPB+T_AT)
        sta u
        lda #>(TMPB+T_AT)
        sta u+1
        lda mode
        ldx #0
        stx mode
        cmp #3
        bne :+
        ldx #NONE               ; new: the last page
        jsr put_in
        ldx n_pg
        dex
        txa
        jsr page_go
        jmp draw_help
:       ldx page                ; its name: the line in place of the old
        lda pg_hi,x             ;  one (none: before the first)
        beq :+
        jsr page_line
        lda q
        pha
        lda q+1
        pha
        jsr cut
        jsr parse
        pla
        tay
        pla
        jmp :++
:       lda #<TXT
        sta lp
        lda #>TXT
        sta lp+1
        jsr line_next           ; (after the stub)
        lda lp
        ldy lp+1
:       jsr put_at
        jsr show
        jmp draw_help

draw_name:
        lda #<t_name
        ldy #>t_name
        ldx mode
        cpx #3
        bcc :+
        lda #<t_pgname
        ldy #>t_pgname
:       jsr msg
        ldy #0
:       cpy nb_n
        beq :+
        lda nb,y
        jsr scr_rev
        sta SCREEN+24*40+t_name_n,y
        iny
        bne :-
:       lda #$20                ; the cursor
        sta SCREEN+24*40+t_name_n,y
        rts

; add_icon: the lines at lp (a ^ line and those after it to the next) to
; the desk, with a place and the program's name
add_icon:
        lda #<TMPB
        sta u
        lda #>TMPB
        sta u+1
        lda lp                  ; (its name)
        clc
        adc #T_AT
        sta q
        lda lp+1
        adc #0
        sta q+1
        jsr name_in
        sta cnt
        jsr @copy               ; ^
        ldy #0                  ; @00,01 NAME
:       lda t_at,y
        sta (u),y
        iny
        cpy #t_at_n
        bne :-
        jsr @fwd
        ldy #0
:       cpy cnt
        beq :+
        lda (q),y
        sta (u),y
        iny
        bne :-
:       lda #0
        sta (u),y
        iny
        jsr @fwd
@more:  jsr line_next           ; its pictures
        jsr line_k
        bcs @end
        cmp #'^'
        beq @end
        jsr @copy
        jmp @more
@end:   ldx page
        jmp in_page
@copy:  ldy #0                  ; the line at lp, its link not 0
:       lda (lp),y
        sta (u),y
        iny
        cpy #4
        bne :-
:       lda (lp),y
        sta (u),y
        iny
        cmp #0
        bne :-
@fwd:   tya                     ; u on by Y
        clc
        adc u
        sta u
        bcc :+
        inc u+1
:       rts

; place: the chosen icon to the first place where it covers none: three
; columns and a row apart, if there is none a column, if none the corner
place:  lda #3
        sta gap
@again: lda #2
        sta oy
@y:     lda #2
        sta ox
@x:     ldx sel
        lda ox
        clc
        adc i_bw,x
        cmp #40
        bcs @ny
        lda oy
        clc
        adc i_bh,x
        cmp #TAB_ROW+1
        bcs @none
        ldy n_i
@l:     dey
        bmi @yes
        cpy sel
        beq @l
        lda i_pg,y
        cmp page
        bne @l
        lda i_x,y               ; apart
        clc
        adc i_bw,y
        clc
        adc gap
        sbc #0                  ; (carry clear: - 1)
        cmp ox
        bcc @l
        lda ox
        clc
        adc i_bw,x
        clc
        adc gap
        sbc #0
        cmp i_x,y
        bcc @l
        lda i_y,y
        clc
        adc i_bh,y
        cmp oy
        bcc @l
        beq @l
        lda oy
        clc
        adc i_bh,x
        cmp i_y,y
        bcc @l
        beq @l
        lda i_x,y               ; past that one
        clc
        adc i_bw,y
        adc gap
        sta ox
        jmp @x
@ny:    inc oy
        jmp @y
@none:  lda gap
        lsr a
        sta gap                 ; (3, 1, 0)
        jne @again
        lda #1
        sta oy
        sta ox
@yes:   ldx sel
        lda ox
        sta i_x,x
        lda oy
        sta i_y,x
        rts

; ---------------------------------------------------------------------------
; The disk

; load: the file named (A, X/Y) from the drive to q, a 0 link after it;
; carry set when it is not there (the error channel read)
load:   jsr SETNAM
        lda #1
        ldx drive
        ldy #0
        jsr SETLFS
        lda #0
        ldx q
        ldy q+1
        jsr LOAD
        bcs @no
        stx lp
        sty lp+1
        lda #0
        tay
        sta (lp),y
        iny
        sta (lp),y
        clc
        rts
@no:    ldy #1
        lda #0
        sta (q),y
        jsr status
        sec
        rts

; desk_load: -DESK at TXT; not there: an empty one (its stub line)
desk_load:
        lda #<TXT
        sta q
        lda #>TXT
        sta q+1
        lda #t_desk_n
        ldx #<t_desk
        ldy #>t_desk
        jsr hm_name
        jsr load
        bcc @r
        ldx #stub_n-1
:       lda stub,x
        sta TXT,x
        dex
        bpl :-
@r:     rts

; save: the lines' links and numbers made again, then //:-DESK scratched
; and written; Z set when the drive took it, else its answer in st_buf
save:   lda #0
        sta num                 ; (an icon's lines from 100 x its number)
        sta num+1
        sta base
        sta base+1
        jsr line_set
@l:     jsr line_k
        bcs @w
        cmp #'^'
        bne :+
        lda base
        clc
        adc #100
        sta base
        sta num
        lda base+1
        adc #0
        sta base+1
        sta num+1
:       ldy #2
        lda num
        sta (lp),y
        iny
        lda num+1
        sta (lp),y
        inc num
        bne :+
        inc num+1
:       lda lp
        sta q
        lda lp+1
        sta q+1
        jsr line_next
        ldy #0
        lda lp
        sta (q),y
        iny
        lda lp+1
        clc
        adc #>(RES_AT-TXT)
        sta (q),y
        bne @l
@w:     lda #t_scr_n
        ldx #<t_scr
        ldy #>t_scr
        jsr hm_name
        jsr command
        lda #t_out_n
        ldx #<t_desk
        ldy #>t_desk
        jsr hm_name
        jsr SETNAM
        lda #2
        ldx drive
        tay
        jsr SETLFS
        jsr OPEN
        bcs @cl
        ldx #2
        jsr CHKOUT
        bcs @cl
        lda #<RES_AT
        jsr CHROUT
        lda #>RES_AT
        jsr CHROUT
        jsr line_set            ; to the end's 0 link, with it
        lda txt_e
        clc
        adc #2
        sta u
        lda txt_e+1
        adc #0
        sta u+1
@b:     ldy #0
        lda (lp),y
        jsr CHROUT
        inc lp
        bne :+
        inc lp+1
:       lda lp
        cmp u
        bne @b
        lda lp+1
        cmp u+1
        bne @b
        lda #0
        sta dirty
@cl:    jsr CLRCHN
        lda #2
        jsr CLOSE
; status: the drive's answer in st_buf; Z set when it is 00
status: lda #0
command:                        ; (A, X/Y: a command first)
        jsr SETNAM
        lda #0
        sta st_n
        sta STATUS
        lda #15
        tay
        ldx drive
        jsr SETLFS
        jsr OPEN
        bcs @cl
        ldx #15
        jsr CHKIN
        bcs @cl
        ldx #0
:       jsr CHRIN
        cmp #KEY_RET
        beq :+
        sta st_buf,x
        inx
        lda STATUS
        bne :+
        cpx #30
        bcc :-
:       stx st_n
@cl:    jsr CLRCHN
        lda #15
        jsr CLOSE
        ldx st_n
        lda #0
        sta st_buf,x
        cpx #2
        bcc @bad
        lda st_buf
        eor #'0'
        bne @r
        lda st_buf+1
        eor #'0'
@r:     rts
@bad:   lda #1
        rts

; msg_drive: NOT SAVED: and the drive's answer
msg_drive:
        lda #<t_nosave
        ldy #>t_nosave
        jsr msg
        ldy #0
:       lda st_buf,y
        beq :+
        jsr scr_rev
        sta SCREEN+24*40+t_nosave_n,y
        iny
        cpy #40-t_nosave_n
        bcc :-
:       rts

; rx_keep: DESK, as loaded, kept in the REU (docs/XDOS.md, The REU): the
; launcher brings it back from there
rx_keep:
        jsr fd_xd
        bne @r
        ldx #.strlen(SHELL_FILE)
        stx rx_nlen
        dex
:       lda sh_file,x
        sta rx_name,x
        dex
        bpl :-
        ldx #1
:       lda TXTTAB,x
        sta rx_start,x
        lda VARTAB,x
        sta rx_end,x
        dex
        bpl :-
        xcall "rx_put"
@r:     rts

; ---------------------------------------------------------------------------
; The bars

draw_frame:
        ldx #39
:       lda #CH_STRIPES
        sta SCREEN,x
        lda #C_BAR
        sta COLRAM,x
        lda #' '
        sta SCREEN+24*40,x
        dex
        bpl :-
        ldx #0
:       lda t_title,x
        beq :+
        jsr scr_rev
        sta SCREEN,x
        inx
        bne :-
:       lda #CH_CLOSE
        sta SCREEN
        lda #COL_CLOSE
        sta COLRAM
.ifdef FEEDBACK
        jsr fb_icon             ; the @ in the title bar's corner
.endif
        ; (on: the help)
draw_help:
        lda #<t_help
        ldy #>t_help
        ldx lv
        bne :+
        lda #<t_grp
        ldy #>t_grp
:
        jsr msg
        lda #0
        sta msg_on
        lda #C_STAT
        bne st_col
; msg: the text at A/Y on the status line
msg:    sta u
        sty u+1
        ldy #0
:       lda (u),y
        beq :+
        jsr scr_rev
        sta SCREEN+24*40,y
        iny
        bne :-
:       lda #$A0
:       cpy #40
        bcs :+
        sta SCREEN+24*40,y
        iny
        bne :-
:       lda #1
        sta msg_on
        lda #C_MSG
st_col: ldy #39
:       sta COLRAM+24*40,y
        dey
        bpl :-
        rts

; scr_rev: A, ASCII, to a reversed screen code
scr_rev:
        cmp #$40
        bcc :+
        and #$3F
:       ora #$80
        rts

APP_QUITFX = $7000              ; the TV off on quitting: 6 pages lent
        .include "app.inc"
        .include "launcher.inc"

HM_LINE  = 1
HM_STRIP = 1                    ; (GAMES/BALLS on a disk: BALLS)
HM_FIND  = 1                    ; programs in C:, ACC:, APP: too
HM_NAMES = 1
HM_DEV   = drive
FD_LDEV  = fd_dev
FD_XDHERE = 1
        .include "home.inc"

PORTS_IRQ = 1                   ; the pointer moved by the IRQ
PORTS_IRQ_OWN = 1
PORTS_JOY = 1
PORTS_HOTY = 1                  ; (the edge arrows: a hot spot lower down)
        .include "ports.inc"
.ifdef FEEDBACK                 ; the feedback line (docs/FEEDBACK.md)
.define FB_ID "FLY V", DESK_VERSION
        .include "feedback.inc"
.endif

        .segment "RODATA"
row_lo: .repeat 25, i
        .byte <(i*40)
        .endrepeat
row_hi: .repeat 25, i
        .byte >(i*40)
        .endrepeat

; the arrows at the edges: up, down, left, right; their hot spots
e_pic:
        ; up
        srow ".......#........"
        srow "......###......."
        srow ".....#####......"
        srow "....#######....."
        srow "....#######....."
        srow "...#########...."
        srow "..###########..."
        srow ".#############.."
        srow "###############."
        srow "....#######....."
        srow "....#######....."
        srow "....#######....."
        srow "....#######....."
        srow "....#######....."
        srow "....#######....."
        ; down
        srow "....#######....."
        srow "....#######....."
        srow "....#######....."
        srow "....#######....."
        srow "....#######....."
        srow "....#######....."
        srow "###############."
        srow ".#############.."
        srow "..###########..."
        srow "...#########...."
        srow "....#######....."
        srow "....#######....."
        srow ".....#####......"
        srow "......###......."
        srow ".......#........"
        ; left
        srow "........#......."
        srow ".......##......."
        srow "......###......."
        srow ".....####......."
        srow "...############."
        srow "..#############."
        srow ".##############."
        srow "###############."
        srow ".##############."
        srow "..#############."
        srow "...############."
        srow ".....####......."
        srow "......###......."
        srow ".......##......."
        srow "........#......."
        ; right
        srow "......#........."
        srow "......##........"
        srow "......###......."
        srow "......####......"
        srow "############...."
        srow "#############..."
        srow "##############.."
        srow "###############."
        srow "##############.."
        srow "#############..."
        srow "############...."
        srow "......####......"
        srow "......###......."
        srow "......##........"
        srow "......#........."
e_end:  .byte 29, 59, 89, 119
e_hx:   .byte 7, 7, 0, 14
e_hy:   .byte 0, 14, 7, 7
; the groups' boxes
b_col:  .byte 1, 14, 27, 1, 14, 27, 1, 14, 27
b_row:  .byte 2, 2, 2, 9, 9, 9, 16, 16, 16
b_ink:  .byte 10, 13, 7, 15, 3, 14, 5, 8, 12
t_title: .byte "* FLY  V", DESK_VERSION, " ", 0
t_help:  .byte " RETURN STARTS  ", $5F, " GROUPS  C=+ ADD MOVE", 0
        .assert * - t_help - 1 <= 40, error, "t_help"
t_grp:   .byte " RETURN, CLICK: INTO A GROUP", 0
t_empty: .byte " AN EMPTY DESK: C= + A ADDS AN ICON", 0
t_moving: .byte " THE CURSOR KEYS MOVE IT, RETURN ENDS", 0
t_del:   .byte " DEL AGAIN TAKES IT AWAY", 0
t_saved: .byte " SAVED", 0
t_saving: .byte " SAVING THE DESK", 0
t_nosave: .byte " NOT SAVED: "
t_nosave_n = * - t_nosave
         .byte 0
t_notst: .byte " NOT STARTED: THE PROGRAM IS NOT THERE", 0
t_full:  .byte " THE DESK IS FULL", 0
t_read:  .byte " READING THE ICONS", 0
t_addh:  .byte " RETURN ADDS IT, STOP CLOSES THE LIST", 0
t_name:  .byte " PROGRAM: "
t_name_n = * - t_name
         .byte 0
t_pgname: .byte " PAGE:    ", 0
t_lhead: .byte " ADD AN ICON   ", $5E, "V "
        .assert * - t_lhead = WW, error, "t_lhead"
t_other: .byte "OTHER ..."
t_other_n = * - t_other
t_load:  .byte "LOADING ", 0
t_icons: .byte "//:-ICONS"
t_icons_n = * - t_icons
t_scr:   .byte "S"
t_desk:  .byte "//:-FLY"
t_desk_n = * - t_desk
t_scr_n = * - t_scr
         .byte ",P,W"
t_out_n = * - t_desk
t_at:    .byte 1, 1, 0, 0
t_line:  .byte TOK_REM, "X @00,01 "
t_at_n = * - t_at
stub:    .word RES_AT+stub_1-stub, 0
         .byte $99, $22, "RUN64 RESOURCE", $22, ":", $80, 0
stub_1:  .word RES_AT+stub_2-stub, 1
         .byte TOK_REM, "X :DESK", 0
stub_2:  .word 0
stub_n = * - stub
        .include "desk_gen.inc"  ; gen_prog: data/icons/program.r64.txt

        .segment "BSS2"
fd_buf: .res 89                 ; (progfind.inc)
fd_exp: .res 40
st_buf: .res 32                 ; the drive's answer
NB_MAX = 24
nb:     .res NB_MAX+1           ; a name typed
typed:  .res T_AT+NB_MAX+8      ;  its line
a_lo:   .res MAXA               ; -ICONS's programs: their ^ lines
a_hi:   .res MAXA
t_lo:   .res MAXI               ; each icon's lines: ^ (0: none),
t_hi:   .res MAXI
pg_lo:  .res MAXP               ; (each page's :)
pg_hi:  .res MAXP
l_lo:   .res MAXI               ;  @,
l_hi:   .res MAXI
p0_lo:  .res MAXI               ;  % and the second %
p0_hi:  .res MAXI
p1_lo:  .res MAXI
p1_hi:  .res MAXI

        .segment "BSS"
i_x:    .res MAXI               ; its box: where, how large (the picture
i_y:    .res MAXI               ;  and the name under it)
i_bw:   .res MAXI
i_bh:   .res MAXI
i_pw:   .res MAXI               ; the picture's columns
i_ll:   .res MAXI               ; the name's length
i_pg:   .res MAXI               ; its page
mp:     .res 40                 ; fly_step's columns
tab_e:  .res MAXP               ; the pages' tabs: the column after each
vars:                           ; (0 at the start)
n_i:    .res 1                  ; the icons
sel:    .res 1                  ;  the chosen one (NONE: no icon there)
shown:  .res 1                  ; the page on the screen (NONE: none yet)
sl:     .res 1                  ; slide's
sl_way: .res 1                  ;  the way: 0 up, 1 down, 2 left, 3 right
lv:     .res 1                  ; 0 the groups, 1 in one (page)
shown_lv: .res 1                ;  the one on the screen
mb_r:   .res 1
fx_bd:  .res 1
fx_pp:  .res 1
back:   .res 1                  ; 1: back from a program
n_pg:   .res 1                  ; the pages
page:   .res 1                  ;  the one shown
mode:   .res 1                  ; 0 the desk, 1 the list, 2 a program's
                                ;  name typed, 3 a new page's, 4 the page's
moving: .res 1                  ; 1: the cursor keys move it
dirty:  .res 1                  ; 1: changed since it was saved
del_on: .res 1                  ; 1: DEL asked
msg_on: .res 1
drag:   .res 1                  ; 1 held, 2 dragged
mb_prev: .res 1
as_cli: .res 1
c_any:  .res 1                  ; 1: c_frame is a click's
err:    .res 1                  ; how the program ended (k_err)
a_in:   .res 1                  ; 1: -ICONS is in memory
vars_n = * - vars
e_on:   .res 1                  ; the edge arrow shown, NONE
f_t:    .res 1                  ; the flight: its button,
f_dir:  .res 1                  ;  0 up, 1 down
f_src:  .res 1                  ;  the page that flies, the one behind
f_bak:  .res 1
f_k:    .res 1                  ;  the step, how far (0-16)
f_e:    .res 1
f_l:    .res 1                  ;  the box: columns [l, r), rows [tp, b)
f_r:    .res 1
f_tp:   .res 1
f_b:    .res 1
f_pl:   .res 1                  ;  the one before
f_pr:   .res 1
f_pt:   .res 1
f_pb:   .res 1
f_w:    .res 1
f_h:    .res 1
f_sr:   .res 1
f_to:   .res 1
drive:  .res 1
dev:    .res 1
frame:  .res 1
c_frame: .res 1
txt_e:  .res 2                  ; the end of the lines (its 0 link)
num:    .res 2
base:   .res 2
skip:   .res 1                  ; compose: not this one
ii:     .res 1
di:     .res 1
rv:     .res 1
prev:   .res 1
pcol:   .res 1
crow:   .res 1
cc:     .res 1
cl0:    .res 1
v_scr:  .res 1
t_col:  .res 1
cx:     .res 1
cy:     .res 1
cx0:    .res 1
cy0:    .res 1
dir:    .res 1
best:   .res 1
cost:   .res 1
cnt:    .res 1
tmp:    .res 1
tmp2:   .res 1
pr_c:   .res 1
pr_r:   .res 1
dr_c:   .res 1
dr_r:   .res 1
ox:     .res 1
oy:     .res 1
gap:    .res 1
a_n:    .res 1                  ; -ICONS's programs
a_sel:  .res 1
a_top:  .res 1
nb_n:   .res 1
st_n:   .res 1
fd_len: .res 1                  ; (progfind.inc)
fd_nm:  .res 1
fd_i:   .res 1
fd_dev: .res 1
