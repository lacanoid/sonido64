; ===========================================================================
; keys - the keyboard on the screen, its keys lit as they are held, as
; the Mac's Key Caps (docs/SHELL.md, Commands)
;
;   KEYS            until RUN/STOP + RESTORE, the close box or QUIT
;
; The C64's keyboard is drawn, every key in its place (tools/keys_tab.py:
; cmds/keys_tab.inc). Once a frame the keyboard matrix is read (CIA 1),
; and every key held is lit, as many at once as the matrix tells apart;
; RESTORE, which is not in the matrix, lights for a moment through the
; NMI. The keys show what they type with the modifiers held: SHIFT, C=
; or CTRL changes every one-character key to its character from the
; KERNAL's own tables (KBD_NORM ...), so the PETSCII graphics are there to
; be found. What is typed (GETIN) goes into the line at the top; DEL takes
; the last character back, CLR empties it; the status line names the
; last key and the code it gave.
;
; The mouse (1351, port 1): a click on a key types it; a click on SHIFT,
; C= or CTRL holds it for the next key (lit yellow), SHIFT LOCK until
; clicked again. The buttons: CLEAR (the line), CASE (the other
; character set, as SHIFT + C=), QUIT. RUN/STOP + RESTORE, the close box
; or QUIT ends it: every key is a key to look at, so none quits.
;
; In the ROM font, light or dark (theme.inc): the keys' caps on the
; button colour's case, lit cyan; the text reversed, the colour RAM the
; paper, as the other ROM-font commands.
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 1                 ; the ROM's upper case and graphics set
        .include "glyphs.inc"

.define KEYS_VERSION "0.01"

SCREEN  = $0400
COLRAM  = $D800
VIC_RASTER = $D012
VIC_MEMSETUP = $D018            ; the screen and character set's places
VIC_BORDER = $D020
VIC_BG0    = $D021
FRAME_LINE = 251                ; below the screen (once a frame)
CH_BLOCK = $A0                  ; a reversed space: the cell all colour
CH_CURSOR = $20                 ; a space: an ink square, the cursor
CIA1_PRA = $DC00                ; (ports.inc)
SPR_DATA = $3F00                ; the pointer's sprite (ports.inc)
KEY_CLOSE = $FF
F_ROW    = 3                    ; the typed line
F_COL    = 1
F_LEN    = 38
CASE_TOP = KB_TOP - 1           ; the keyboard's case: rows 6-16
CASE_BOT = KB_TOP + (KB_ROWS-1)*KB_PITCH + 1
HINT_ROW = 19
BTN_ROW  = 23
STA_ROW  = 24
M_SHIFT  = 1                    ; the modifiers, as SHFLAG's bits
M_CBM    = 2
M_CTRL   = 4
KM_LSHIFT = 15                  ; their places in the matrix
KM_RSHIFT = 52
KM_CBM   = 61
KM_CTRL  = 58
KM_RESTORE = $FF                ; (not in the matrix: the NMI)
REST_T   = 12                   ; frames RESTORE stays lit

        .segment "ZEROPAGE"
cp:     .res 2                  ; a text, a table
dp:     .res 2                  ; the screen
ep:     .res 2                  ; the colour RAM

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"               ; 10 SYS 2061
        prog_info "+PNCEIDGK #T"

        .segment "CODE"

start:  lda VIC_BORDER
        sta old_border
        lda VIC_BG0
        sta old_bg
        lda VIC_MEMSETUP        ; the ROM's upper case and graphics set
        sta old_chars
        and #$F1
        ora #$04
        sta VIC_MEMSETUP
        lda MODE                ; SHIFT + C= switches the set, as it does
        sta old_mode            ;  on the C64
        lda #0
        sta MODE
        lda #COL_INK
        sta VIC_BG0
        lda NMINV               ; RESTORE: ours while KEYS runs
        sta old_nmi
        lda NMINV+1
        sta old_nmi+1
        sei
        lda #<nmi
        sta NMINV
        lda #>nmi
        sta NMINV+1
        cli
        ldx #(vars_end - vars) - 1
        lda #0
:       sta vars,x
        dex
        bpl :-
        sta NDX
        lda #$FF
        sta mlit
        sta last_k
        sta shown_m             ; (the labels drawn at the first frame)
        jsr mouse_init
        jsr draw_screen

; the loop: a frame: the matrix, the keys lit, the labels when the
; modifiers change; then the keys typed and the mouse
loop:   lda VIC_RASTER          ; below the screen
        cmp #FRAME_LINE
        bne loop
:       cmp VIC_RASTER
        beq :-
        lda quitf               ; RUN/STOP + RESTORE
        bne quit
        jsr scan
        jsr mods
        jsr draw_labels
        jsr draw_lit
        jsr new_key
        jsr GETIN
        beq :+
        jsr typed
:       jsr mouse
        bcc loop
        cmp #KEY_CLOSE
        beq quit
        jsr button
        bcc loop

; quit: the NMI, the set, the colours as they were
quit:   sei
        lda old_nmi
        sta NMINV
        lda old_nmi+1
        sta NMINV+1
        cli
        lda #0
        sta VIC_SPREN
        sta NDX
        lda old_mode
        sta MODE
        lda old_chars
        sta VIC_MEMSETUP
        lda old_border
        sta VIC_BORDER
        lda old_bg
        sta VIC_BG0
        lda #$93                ; a clear screen
        jmp CHROUT

; nmi: RESTORE (the KERNAL's NMI has done SEI and nothing else): lit for
; a moment; with RUN/STOP held, the end
nmi:    pha
        lda #REST_T
        sta rest_t
        lda STKEY
        cmp #$7F
        bne :+
        sta quitf
:       pla
        rti

; ---------------------------------------------------------------------------
; The matrix

; scan: mat, a bit set for each key held (mat+column, bit row); the lines
; a joystick or the mouse in port 1 holds low with no column chosen are
; not keys
scan:   ldx #7
:       lda mat,x
        sta old_mat,x
        dex
        bpl :-
        php
        sei
        lda CIA1_PRA
        pha
        lda #$FF
        sta CIA1_PRA
        lda CIA1_PRB            ; port 1's lines: 1 where free
        sta jfree
        ldx #0
        lda #$FE
@col:   sta CIA1_PRA
        pha
        lda CIA1_PRB
        eor #$FF
        and jfree
        sta mat,x
        pla
        sec
        rol a
        inx
        cpx #8
        bne @col
        pla
        sta CIA1_PRA
        plp
        rts

; held: Z clear when the key at matrix place A is held
held:   pha
        lsr a
        lsr a
        lsr a
        tax
        pla
        and #7
        tay
        lda mat,x
        and bits,y
        rts
bits:   .byte 1, 2, 4, 8, 16, 32, 64, 128

; mods: hmod (held), eff (held, clicked, locked); the table the labels
; come from (tab), the character set (cset)
mods:   lda #0
        sta hmod
        lda #KM_LSHIFT
        jsr held
        bne @sh
        lda #KM_RSHIFT
        jsr held
        beq :+
@sh:    lda #M_SHIFT
        sta hmod
:       lda #KM_CBM
        jsr held
        beq :+
        lda hmod
        ora #M_CBM
        sta hmod
:       lda #KM_CTRL
        jsr held
        beq :+
        lda hmod
        ora #M_CTRL
        sta hmod
:       lda hmod
        ora latch
        ora slock
        sta eff
        rts

; tab_for: cp = the KERNAL's table for the modifiers eff (as SCNKEY
; chooses: CTRL, else C= alone, else SHIFT)
tab_for:
        lda eff
        ldx #3
        and #M_CTRL
        bne :+
        ldx #2
        lda eff
        cmp #M_CBM
        beq :+
        ldx #1
        and #M_SHIFT
        bne :+
        ldx #0
:       lda tabs_lo,x
        sta cp
        lda tabs_hi,x
        sta cp+1
        rts
tabs_lo: .byte <KBD_NORM, <KBD_SHIFT, <KBD_CBM, <KBD_CTRL
tabs_hi: .byte >KBD_NORM, >KBD_SHIFT, >KBD_CBM, >KBD_CTRL

; petscr: A = a PETSCII code -> a screen code (carry clear), or carry set
; when it is not a character (a control code)
petscr: cmp #$20
        bcc @no
        cmp #$40
        bcc @ok
        cmp #$60
        bcc @m40
        cmp #$80
        bcc @m20
        cmp #$A0
        bcc @no
        cmp #$C0
        bcc @m40
        cmp #$FF
        beq @pi
        sec
        sbc #$80
        clc
        rts
@m20:   sbc #$1F                ; (carry clear: $20)
        clc
        rts
@m40:   sec
        sbc #$40
        clc
        rts
@pi:    lda #$5E                ; pi
@ok:    clc
        rts
@no:    sec
        rts

; key_char: A = the code key Y types with the modifiers eff (KBD_...)
key_char:
        jsr tab_for
        lda k_idx,y
        tay
        lda (cp),y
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

; draw_screen: the paper, the title bar, the typed line, the keyboard's
; case, the hints, the buttons, the status line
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
        ldx #CASE_TOP           ; the keyboard's case
@case:  ldy #0
        jsr row_at
        ldy #39
        lda #COL_BTN
:       sta (ep),y
        dey
        bpl :-
        inx
        cpx #CASE_BOT+1
        bne @case
        ldx #HINT_ROW
        ldy #1
        lda #<txt_hint1
        sta cp
        lda #>txt_hint1
        sta cp+1
        jsr puts_at
        ldx #HINT_ROW+1
        ldy #1
        lda #<txt_hint2
        sta cp
        lda #>txt_hint2
        sta cp+1
        jsr puts_at
        ldx #BTN_ROW            ; the buttons
        ldy #0
        lda #<txt_btns
        sta cp
        lda #>txt_btns
        sta cp+1
        jsr puts_at
        ldx #39
:       lda SCREEN+BTN_ROW*40,x
        cmp #CH_BLOCK
        beq :+
        lda #COL_BTN
        sta COLRAM+BTN_ROW*40,x
:       dex
        bpl :--
        ldx #39                 ; the status line
        lda #COL_BTN
:       sta COLRAM+STA_ROW*40,x
        dex
        bpl :-
        jsr draw_field
        jmp draw_status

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

; scr_rev: ASCII to a reversed screen code
scr_rev:
        cmp #$40
        bcc :+
        and #$3F
:       ora #$80
        rts

; draw_labels: every key's cap, for the modifiers and the set, when they
; have changed: a one-character key its character from the table (or,
; for a control code, the plain one's), the others their label
draw_labels:
        lda eff
        cmp shown_m
        bne :+
        rts
:       sta shown_m
        lda #0
        sta ki
@key:   ldy ki
        ldx k_y,y
        lda k_x,y
        tay
        jsr row_at
        ldy ki
        lda k_lab,y
        cmp #$FF
        beq @char
        tax                     ; a label: the plain one, or SHIFT's
        lda eff
        and #M_SHIFT
        beq :+
        ldx k_slab,y
:       lda k_w,y
        sta kw
        ldy #0
@lab:   lda lab_pool,x
        beq @pad
        inx
        sta (dp),y
        iny
        cpy kw
        bne @lab
        beq @next
@pad:   lda #CH_BLOCK
        sta (dp),y
        iny
        cpy kw
        bne @pad
        beq @next
@char:  jsr key_char            ; one character: what it types
        jsr petscr
        bcc :+
        ldy ki                  ; (a control code: the plain key's)
        lda k_idx,y
        tay
        lda KBD_NORM,y
        jsr petscr
        bcc :+
        lda #$20
:       ora #$80
        ldy #0
        sta (dp),y
@next:  inc ki
        lda ki
        cmp #NKEYS
        bne @key
        rts

; draw_lit: every key's colour: held (or clicked, RESTORE's moment)
; cyan; SHIFT, C=, CTRL clicked to hold, or SHIFT LOCK, yellow; else
; the paper
draw_lit:
        lda rest_t
        beq :+
        dec rest_t
:       lda #0
        sta ki
@key:   ldy ki
        ldx k_y,y
        lda k_x,y
        tay
        jsr row_at
        ldy ki
        lda k_w,y
        sta kw
        cpy mlit                ; the mouse on it
        beq @lit
        lda k_idx,y
        cmp #KM_RESTORE
        bne :+
        lda rest_t
        bne @lit
        beq @mod
:       jsr held
        bne @lit
@mod:   ldy ki                  ; a modifier held for the next key
        lda k_idx,y
        ldx #3
:       cmp mod_idx,x
        beq :+
        dex
        bpl :-
        bmi @plain
:       lda mod_bit,x
        and latch
        bne @on
        cpx #0                  ; (SHIFT LOCK: the left SHIFT's place)
        bne @plain
        lda slock
        bne @on
@plain: lda #COL_PAPER
        .byte $2C
@lit:   lda #COL_SEL
        .byte $2C
@on:    lda #COL_ON
        ldy kw
:       dey
        bmi :+
        sta (ep),y
        bpl :-
:       inc ki
        lda ki
        cmp #NKEYS
        bne @key
        rts
mod_idx: .byte KM_LSHIFT, KM_RSHIFT, KM_CBM, KM_CTRL
mod_bit: .byte M_SHIFT, M_SHIFT, M_CBM, M_CTRL

; new_key: a key held now and not a frame ago: its name on the status line
new_key:
        ldx #7
@c:     lda old_mat,x
        eor #$FF
        and mat,x
        bne @found
        dex
        bpl @c
        rts
@found: ldy #$FF                ; its row: the lowest bit
:       iny
        lsr a
        bcc :-
        txa
        asl a
        asl a
        asl a
        sta tmp
        tya
        ora tmp                 ; the matrix place
        ldy #0
:       cmp k_idx,y
        beq :+
        iny
        cpy #NKEYS
        bne :-
        rts
:       sty last_k
        jmp draw_status

; draw_status: the last key's name, the last code typed
draw_status:
        ldx #STA_ROW
        ldy #0
        jsr row_at
        ldy #39
        lda #CH_BLOCK
:       sta (dp),y
        dey
        bpl :-
        ldy #1
        ldx last_k
        bmi @code
        lda k_nm,x
        cmp #$FF
        beq @one
        tax
:       lda nm_pool,x           ; a name
        beq @code
        sta (dp),y
        inx
        iny
        bne :-
@one:   ldx #0                  ; a character: "KEY" and its cap
:       lda txt_code+6,x
        jsr scr_rev
        sta (dp),y
        iny
        inx
        cpx #3
        bne :-
        ldy last_k
        ldx k_y,y
        lda k_x,y
        tay
        lda row_lo,x
        sta cp
        lda row_hi,x
        sta cp+1
        lda (cp),y
        ldy #5
        sta (dp),y
@code:  lda got
        beq @r
        ldy #26                 ; the code: "CODE $41 65"
        ldx #0
:       lda txt_code,x
        jsr scr_rev
        sta (dp),y
        iny
        inx
        cpx #6
        bne :-
        lda code
        lsr a
        lsr a
        lsr a
        lsr a
        jsr hexd
        lda code
        and #$0F
        jsr hexd
        iny
        lda code                ; decimal, 3 digits
        ldx #'0'-1
        sec
:       inx
        sbc #100
        bcs :-
        adc #100
        pha
        txa
        jsr scr_rev
        sta (dp),y
        iny
        pla
        ldx #'0'-1
        sec
:       inx
        sbc #10
        bcs :-
        adc #'0'+10
        pha
        txa
        jsr scr_rev
        sta (dp),y
        iny
        pla
        jsr scr_rev
        sta (dp),y
@r:     rts
txt_code: .byte "CODE $KEY"

; hexd: the hex digit A at (dp),Y; Y on
hexd:   cmp #10
        bcc :+
        adc #6                  ; (carry set: 7)
:       adc #'0'
        jsr scr_rev
        sta (dp),y
        iny
        rts

; draw_field: the typed line, the cursor after it, the field's colour
draw_field:
        ldx #F_ROW
        ldy #F_COL
        jsr row_at
        ldy #0
:       cpy flen
        bcs :+
        lda fbuf,y
        ora #$80
        sta (dp),y
        lda #COL_EDIT
        sta (ep),y
        iny
        bne :-
:       cpy #F_LEN
        bcs @r
        lda #CH_CURSOR          ; the cursor, then the empty field
        sta (dp),y
        lda #COL_EDIT
        sta (ep),y
        iny
:       cpy #F_LEN
        bcs @r
        lda #CH_BLOCK
        sta (dp),y
        lda #COL_EDIT
        sta (ep),y
        iny
        bne :-
@r:     rts

; ---------------------------------------------------------------------------
; Typing

; typed: A = a code from GETIN: into the line (a character), or DEL, CLR,
; the two sets; the status line shows it
typed:  sta code
        lda #1
        sta got
        lda code
        cmp #$14                ; DEL: the last one back
        bne :+
        lda flen
        beq @st
        dec flen
        jmp @f
:       cmp #$93                ; CLR: empty
        bne :+
        lda #0
        sta flen
        beq @f
:       cmp #$0E                ; the lower and upper case set
        bne :+
        lda VIC_MEMSETUP
        ora #$02
        sta VIC_MEMSETUP
        bne @st
:       cmp #$8E                ; upper case and graphics
        bne :+
        lda VIC_MEMSETUP
        and #$FD
        sta VIC_MEMSETUP
        bne @st
:       jsr petscr
        bcs @st
        ldx flen                ; the line full: on to the left
        cpx #F_LEN-1
        bcc :++
        pha
        ldx #0
:       lda fbuf+1,x
        sta fbuf,x
        inx
        cpx #F_LEN-2
        bne :-
        dec flen
        pla
:       ldx flen
        sta fbuf,x
        inc flen
@f:     jsr draw_field
@st:    jmp draw_status

; ---------------------------------------------------------------------------
; The mouse

; mouse: the pointer follows the mouse; the left button down on a key
; types it (or holds a modifier), on a button or the close box: carry
; set, A its code; let go: the key unlit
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
        bne @down
        lda #$FF                ; let go: the key unlit
        sta mlit
@no:    clc
        rts
@down:  lda mouse_on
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
        bne @key
        ldx mc_col
        lda SCREEN+BTN_ROW*40,x ; a button: its first letter
        cmp #CH_BLOCK
        beq @no
:       dex                     ; (back to the button's start)
        bmi :+
        lda SCREEN+BTN_ROW*40,x
        cmp #CH_BLOCK
        bne :-
:       lda SCREEN+BTN_ROW*40+1,x
        and #$7F
        ora #$40
        sec
        rts
@key:   ldy #0                  ; a key: which
:       lda k_y,y
        cmp mc_row
        bne @nx
        lda mc_col
        sec
        sbc k_x,y
        bcc @nx
        cmp k_w,y
        bcc @hit
@nx:    iny
        cpy #NKEYS
        bne :-
        clc
        rts
@hit:   sty last_k
        lda k_idx,y             ; a modifier: held for the next key
        ldx #3
:       cmp mod_idx,x
        beq @mod
        dex
        bpl :-
        cmp #KM_RESTORE
        bne :+
        lda #REST_T
        sta rest_t
        jsr draw_status
        clc
        rts
:       sty mlit                ; a key: lit while the button is held,
        jsr key_char            ; typed (into the keyboard buffer, as the
        ldx NDX                 ; KERNAL would)
        cpx #10
        bcs :+
        sta KEYD,x
        inc NDX
:       lda #0                  ; the modifiers clicked: used
        sta latch
        jsr draw_status
        clc
        rts
@mod:   lda mc_row              ; SHIFT LOCK: on, off
        cmp #KB_TOP+2*KB_PITCH
        bne :+
        lda slock
        eor #M_SHIFT
        sta slock
        jmp @md
:       lda mod_bit,x           ; SHIFT, C=, CTRL: for the next key
        eor latch
        sta latch
@md:    jsr draw_status
        clc
        rts

; button: A = a button's first letter: CLEAR, CASE, QUIT (carry set)
button: cmp #'Q'
        beq @quit
        cmp #'C'
        bne @r
        lda mc_col
        cmp #case_col
        bcs @case
        lda #0                  ; CLEAR
        sta flen
        jsr draw_field
        clc
        rts
@case:  lda VIC_MEMSETUP        ; CASE: the other set
        eor #$02
        sta VIC_MEMSETUP
@r:     clc
        rts
@quit:  sec
        rts

txt_title: .byte "KEYS  V", KEYS_VERSION, " ", 0
txt_hint1: .byte "TYPE, OR CLICK A KEY; SHIFT, C=, CTRL:", 0
txt_hint2: .byte "CLICK TO HOLD. RUN/STOP+RESTORE: QUIT", 0
txt_btns:  .byte " CLEAR CASE QUIT", 0
case_col = 7                    ; (CASE's first column in txt_btns)

row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrepeat
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrepeat

        .include "keys_tab.inc"
        .include "ports.inc"

        .segment "BSS"
vars:
mat:     .res 8                 ; the keys held (a bit each)
old_mat: .res 8                 ;  a frame ago
hmod:    .res 1                 ; the modifiers held
latch:   .res 1                 ; clicked: for the next key
slock:   .res 1                 ; SHIFT LOCK clicked on
eff:     .res 1                 ; all of them
rest_t:  .res 1                 ; frames RESTORE stays lit
quitf:   .res 1                 ; RUN/STOP + RESTORE
flen:    .res 1                 ; the typed line's length
got:     .res 1                 ; 1 once a code was typed
mb_prev: .res 1                 ; the left button, as last seen
vars_end:
fbuf:    .res F_LEN             ; the typed line (screen codes)
code:    .res 1                 ; the last code typed
mlit:    .res 1                 ; the key the mouse holds down ($FF none)
last_k:  .res 1                 ; the last key (its number; $FF none)
shown_m: .res 1                 ; the modifiers the labels show
jfree:   .res 1
ki:      .res 1
kw:      .res 1
tmp:     .res 1
old_border: .res 1
old_bg:  .res 1
old_chars: .res 1
old_mode: .res 1
old_nmi: .res 2
pc_t:    .res 1                 ; (ports.inc)
pc_w:    .res 1
