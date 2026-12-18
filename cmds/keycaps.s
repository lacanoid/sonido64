; ===========================================================================
; keycaps - the keyboard on the screen, its keys lit as they are held,
; as the Mac's Key Caps (docs/SHELL.md, Commands); KEYS until 0.04
;
;   KEYCAPS         until RUN/STOP + RESTORE, the close box or QUIT
;
; The C64's keyboard is drawn, every key in its place (tools/keycaps_tab.py:
; cmds/keycaps_tab.inc). Once a frame the keyboard matrix is read (CIA 1),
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
; character set, as SHIFT + C=), SOUND (on, off), QUIT. RUN/STOP +
; RESTORE, the close box or QUIT ends it: every key is a key to look at,
; so none quits (and none turns the sound off: the button does).
;
; Sounds (SID voice 1, its own few lines: snd_play, snd_frame): each key
; pressed, or clicked, sounds. A one-character key is a note (k_snd: C
; major along its row, a row an octave above the one below; the note
; table for PAL or NTSC), so the keyboard plays music; SHIFT, C=, CTRL
; a tick; RETURN a bell, DEL and CLR/HOME their sweeps down, RESTORE one
; up, SPACE a thump, the other keys a click. Off from the start when the
; system's sounds are off (KP_QUIET in KEEP_PREFS, common/prefs.inc,
; through app.inc); quitting silences the SID (app.inc).
;
; In the ROM font, light or dark (theme.inc): the keys' caps on the
; button colour's case, lit cyan; the text reversed, the colour RAM the
; paper, as the other ROM-font commands.
;
; Key repeat, live (0.07): the line below the hints says which keys the
; system repeats (RPTFLG, as PREFS's KEY REPEAT set it: CRSR, SPACE and
; DEL, all keys or none) and the KERNAL's timing: 16 jiffies before the
; first repeat (267 ms), then one every 4 (67 ms): its jiffy is 1/60 s
; on PAL and NTSC alike (its timer is set per PALNTS), so the same on
; both. While a key is held, the status line shows its repeat: the delay
; filling a bar of 8 cells (the KERNAL's own DELAY, 2 jiffies a cell),
; a cell that flashes at the press and at each repeat, as the key's cap
; does, and the repeats counted (a code that comes with DELAY run out is
; a repeat); a key that does not repeat says NO REPEAT.
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 1                 ; the ROM's upper case and graphics set
        .include "glyphs.inc"

.define KEYCAPS_VERSION "0.07"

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
HINT_ROW = 18
REP_ROW  = 21                   ; the system's key repeat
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
FLASH_T  = 3                    ; frames a cap flashes (a press, a repeat)
KR_DELAY = 16                   ; the KERNAL's DELAY at a press (jiffies)
REP_COL  = 16                   ; the status line's repeat part
SID_FREQ = $D400                ; voice 1: the frequency,
SID_PW   = $D402                ;  the pulse width,
SID_CTRL = $D404                ;  the waveform and gate,
SID_AD   = $D405                ;  attack and decay,
SID_SR   = $D406                ;  sustain and release
SID_VOL  = $D418                ; the volume

        .segment "ZEROPAGE"
cp:     .res 2                  ; a text, a table
dp:     .res 2                  ; the screen
ep:     .res 2                  ; the colour RAM

        .segment "LOADADDR"
        .word $0801

        .include "keycaps.r64.inc"     ; (its resource lines: an app, KEYCAPS.R64)
        .segment "EXEHDR"               ; 10 SYS ..., then the letters
        prog_info "+PNCEIDGKH #T"

        .segment "CODE"

start:  jsr sys_init            ; what quit gives back (app.inc)
        lda VIC_MEMSETUP        ; the ROM's upper case and graphics set
        and #$F1
        ora #$04
        sta VIC_MEMSETUP
        lda #0                  ; SHIFT + C= switches the set, as it does
                                ;  on the C64
        sta MODE
        lda #COL_INK
        sta VIC_BG0
        lda NMINV               ; RESTORE: ours while KEYCAPS runs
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
        sta shown_r             ; (and the repeat's line)
        sta rk
        lda #$08                ; the sound: a square wave, loud
        sta SID_PW+1
        lda #$0F
        sta SID_VOL
        lda KEEP_MARK           ; on, unless the system's sounds are off
        cmp #'P'
        bne :+
        lda KEEP_PREFS
        and #KP_QUIET
        bne :++
:       inc snd_on
:       jsr mouse_init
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
        jsr snd_frame
        lda rest_new            ; RESTORE pressed: its sound
        beq :+
        lsr rest_new
        lda #SN_RESTORE
        jsr snd_play
:       jsr scan
        jsr mods
        jsr draw_labels
        jsr new_key
        jsr GETIN
        beq :+
        jsr typed
:       jsr rep_frame
        jsr draw_lit
        jsr mouse
        bcc loop
        cmp #KEY_CLOSE
        beq quit
        jsr button
        bcc loop

; quit: the NMI, the set, the colours as they were
quit:   jmp sys_quit            ; the machine as it was (app.inc)
QUIT_HOOK = 1
quit_hook:                      ; (then app.inc: the rest)
        sei
        lda old_nmi
        sta NMINV
        lda old_nmi+1
        sta NMINV+1
        rts

; ---------------------------------------------------------------------------
; Quitting: the machine as it was (common/app.inc)

APP_QUITFX = $4000              ; the TV off on quitting: 6 pages lent (past the BSS)
        .include "app.inc"

; nmi: RESTORE (the KERNAL's NMI has done SEI and nothing else): lit for
; a moment; with RUN/STOP held, the end
nmi:    pha
        lda #REST_T
        sta rest_t
        sta rest_new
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
        jsr draw_sbtn
        jsr draw_field
        jsr draw_rset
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
        beq @mod
        lda ki                  ; the key held: flashing at a press, a
        cmp rk                  ;  repeat
        bne @lit
        lda flash_t
        bne @on
        beq @lit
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
        sty rk                  ; its repeat followed
        lda #0
        sta rk_n
        sta rk_n+1
        lda #FLASH_T
        sta flash_t
        jsr rep_ok
        sta rk_rep
        ldy last_k
        lda k_snd,y
        jsr snd_play
        jmp draw_status

; rep_ok: A = 1 when key Y repeats (as SCNKEY decides: RPTFLG $80 all,
; $40 none, else what it types, the top bit off, DEL, SPACE, CRSR right
; or down: so INST, CRSR left and up too), else 0; the modifiers and
; RESTORE type nothing
rep_ok: lda k_idx,y
        ldx #3
:       cmp mod_idx,x
        beq @no
        dex
        bpl :-
        bit RPTFLG
        bmi @yes
        bvs @no
        lda eff                 ; what it types with the modifiers held
        pha
        lda hmod
        sta eff
        jsr key_char
        tax
        pla
        sta eff
        txa
        and #$7F
        cmp #$14
        beq @yes
        cmp #$20
        beq @yes
        cmp #$1D
        beq @yes
        cmp #$11
        beq @yes
@no:    lda #0
        rts
@yes:   lda #1
        rts

; rep_frame: once a frame: the repeat's line when RPTFLG changed; the
; flash; the key followed let go (the status line as before) or still
; held (its repeat drawn)
rep_frame:
        lda RPTFLG
        cmp shown_r
        beq :+
        jsr draw_rset
:       lda flash_t
        beq :+
        dec flash_t
:       ldy rk
        bmi @r
        lda k_idx,y
        jsr held
        beq :+
        jmp draw_rep
:       lda #$FF
        sta rk
        lda #0
        sta flash_t
        jmp draw_status
@r:     rts

; draw_rset: the system's key repeat, at REP_ROW
draw_rset:
        lda RPTFLG
        sta shown_r
        ldx #REP_ROW
        ldy #0
        jsr row_at
        ldy #39
        lda #CH_BLOCK
:       sta (dp),y
        dey
        bpl :-
        ldx #0                  ; RPTFLG: $80 all, $40 none, else the
        bit RPTFLG              ;  KERNAL's few
        bmi :+
        inx
        bvc :+
        inx
:       lda rs_lo,x
        sta cp
        lda rs_hi,x
        sta cp+1
        ldx #REP_ROW
        ldy #1
        jmp puts_at
rs_lo:  .byte <txt_rall, <txt_rcur, <txt_rnone
rs_hi:  .byte >txt_rall, >txt_rcur, >txt_rnone
txt_rall:  .byte "REPEAT ALL KEYS: 267MS THEN 67MS", 0
txt_rcur:  .byte "REPEAT CRSR SPACE DEL: 267MS THEN 67MS", 0
txt_rnone: .byte "REPEAT NONE (PREFS: KEY REPEAT)", 0

; draw_rep: the key held's repeat, at the status line's right: NO
; REPEAT, or the delay's bar (the KERNAL's DELAY counting down, once it
; has the key: LSTX), the flash, the repeats counted
draw_rep:
        ldx #STA_ROW
        ldy #REP_COL
        jsr row_at
        ldy #39-REP_COL
:       lda #CH_BLOCK
        sta (dp),y
        lda #COL_BTN
        sta (ep),y
        dey
        bpl :-
        lda rk_rep
        bne @bar
        ldx #<(txt_norep - txt_rep)
        ldy #1
        jmp @txt
@bar:   ldy rk
        lda k_idx,y
        ldx #0
        cmp LSTX
        bne @n
        lda #KR_DELAY
        sec
        sbc DELAY
        bcc @n
        lsr a
        tax
@n:     stx tmp                 ; the cells lit
        ldy #1
:       lda #COL_SEL
        cpy tmp
        bcc :+
        beq :+
        lda #COL_PAPER
:       sta (ep),y
        iny
        cpy #9
        bne :--
        lda #COL_PAPER          ; the flash
        ldx flash_t
        beq :+
        lda #COL_ON
:       ldy #10
        sta (ep),y
        jsr num_rep
        ldx #0
        ldy #12
@txt:   lda txt_rep,x
        beq @r
        jsr scr_rev
        sta (dp),y
        iny
        inx
        bne @txt
@r:     rts
txt_rep:   .byte "REPEATS", 0
txt_norep: .byte "NO REPEAT", 0

; num_rep: the repeats (rk_n, to 9999) at the status line's column
; REP_COL+20, no leading zeros
num_rep:
        lda rk_n
        sta nlo
        lda rk_n+1
        sta nhi
        ldy #20
        lda #0
        sta tmp                 ; a digit shown yet
        ldx #3
@dig:   lda #'0'
        sta kw
@sub:   lda nlo
        sec
        sbc p10_lo,x
        pha
        lda nhi
        sbc p10_hi,x
        bcc @put
        sta nhi
        pla
        sta nlo
        inc kw
        bne @sub
@put:   pla
        lda kw
        cmp #'0'
        bne @show               ; (a 0: the last digit, or after another)
        cpx #0
        beq @show
        lda tmp
        beq @skip
        lda kw
@show:  sta tmp
        jsr scr_rev
        sta (dp),y
        iny
@skip:  dex
        bpl @dig
        rts
p10_lo: .byte <1, <10, <100, <1000
p10_hi: .byte >1, >10, >100, >1000

; draw_status: the last key's name, the last code typed
draw_status:
        ldx #STA_ROW
        ldy #0
        jsr row_at
        ldy #39
:       lda #CH_BLOCK
        sta (dp),y
        lda #COL_BTN            ; (the repeat's bar gone)
        sta (ep),y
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
@code:  lda rk                  ; a key held: its repeat
        bmi :+
        jmp draw_rep
:       lda got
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
        ldx rk                  ; the key followed, DELAY run out: a repeat
        bmi :+
        ldx DELAY
        bne :+
        lda #FLASH_T
        sta flash_t
        lda rk_n+1              ; counted, to 9999
        cmp #>9999
        bne @inc
        lda rk_n
        cmp #<9999
        beq :+
@inc:   inc rk_n
        bne :+
        inc rk_n+1
:       lda #1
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
        lda #$FF                ; (a key clicked: no repeat followed)
        sta rk
        lda k_snd,y             ; its sound, as when it is pressed
        jsr snd_play
        ldy last_k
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

; button: A = a button's first letter: CLEAR, CASE, SOUND, QUIT (carry
; set)
button: cmp #'Q'
        beq @quit
        cmp #'S'
        bne :+
        lda snd_on              ; SOUND: on, off
        eor #1
        sta snd_on
        lda #0                  ; (off: silent now)
        sta snd_t
        sta SID_CTRL
        jmp draw_sbtn
:        cmp #'C'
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

txt_title: .byte "KEYCAPS  V", KEYCAPS_VERSION, " ", 0
txt_hint1: .byte "TYPE, OR CLICK A KEY; SHIFT, C=, CTRL:", 0
txt_hint2: .byte "CLICK TO HOLD. RUN/STOP+RESTORE: QUIT", 0
txt_btns:  .byte " CLEAR CASE SOUND QUIT", 0
case_col = 7                    ; (CASE's first column in txt_btns)
sound_col = 12                  ; (SOUND's)

; draw_sbtn: the SOUND button, on (COL_ON) or off; carry clear
draw_sbtn:
        ldx #4
        lda #COL_BTN
        ldy snd_on
        beq :+
        lda #COL_ON
:       sta COLRAM+BTN_ROW*40+sound_col,x
        dex
        bpl :-
        clc
        rts

; ---------------------------------------------------------------------------
; Sounds: voice 1, one sound at a time

; snd_play: A = a key's sound (k_snd): a note (the MIDI number), or one
; of the others (SN_..., $80 + its row of sfx), when the sound is on
snd_play:
        ldx snd_on
        beq @r
        tax
        bmi @fx
        lda PALNTS              ; a note: its frequency for the machine
        beq :+
        lda nt_pal_lo,x
        ldy nt_pal_hi,x
        jmp @nt
:       lda nt_ntsc_lo,x
        ldy nt_ntsc_hi,x
@nt:    ldx #0                  ; (sfx's first row: the notes')
        beq @set
@fx:    and #$7F                ; another: its row (1 on), 6 bytes
        asl a
        sta tmp
        asl a
        adc tmp
        tax
        lda #0
        ldy sfx+3,x
@set:   sta SID_FREQ
        sty SID_FREQ+1
        sty snd_hi
        lda #0                  ; the gate off, then on: the sound again
        sta SID_CTRL
        lda sfx+1,x
        sta SID_AD
        lda sfx+2,x
        sta SID_SR
        lda sfx+4,x
        sta snd_sw
        lda sfx+5,x
        sta snd_t
        lda sfx,x
        sta snd_wv
        ora #1
        sta SID_CTRL
@r:     rts

; snd_frame: once a frame: the sweep, the gate let go when the time is up
snd_frame:
        lda snd_t
        beq @r
        lda snd_sw
        beq :+
        clc
        adc snd_hi
        sta snd_hi
        sta SID_FREQ+1
:       dec snd_t
        bne @r
        lda snd_wv
        sta SID_CTRL
@r:     rts

; the sounds: waveform, attack/decay, sustain/release, the frequency's
; high byte, a step for it each frame, the frames the gate is held
sfx:    .byte $41, $0A, $09, 0,   0,   8   ; a note (square)
        .byte $81, $00, $00, $C0, 0,   1   ; SN_TICK: SHIFT, C=, CTRL
        .byte $81, $01, $00, $30, 0,   1   ; SN_CLICK: the other keys
        .byte $11, $0A, $0A, $40, 0,   4   ; SN_RETURN: a bell
        .byte $21, $05, $00, $20, $FE, 8   ; SN_DEL: down
        .byte $81, $08, $00, $50, $FA, 10  ; SN_CLR: a whoosh down
        .byte $11, $08, $08, $10, 6,   16  ; SN_RESTORE: up
        .byte $81, $02, $00, $08, 0,   1   ; SN_SPACE: a thump

row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrepeat
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrepeat

        .include "keycaps_tab.inc"
        .include "notes_tab.inc"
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
rest_new: .res 1                ; RESTORE pressed (the NMI), not yet heard
snd_on:  .res 1                 ; 1: the sound on
snd_t:   .res 1                 ; frames the gate is still held
rk_n:    .res 2                 ; its repeats counted
rk_rep:  .res 1                 ; 1: it repeats
flash_t: .res 1                 ; frames its cap still flashes
vars_end:
rk:      .res 1                 ; the key held whose repeat is shown ($FF none)
shown_r: .res 1                 ; the RPTFLG the repeat's line shows
nlo:     .res 1
nhi:     .res 1
snd_hi:  .res 1                 ; the frequency's high byte (the sweep)
snd_sw:  .res 1                 ; its step a frame
snd_wv:  .res 1                 ; the waveform (the gate let go)
fbuf:    .res F_LEN             ; the typed line (screen codes)
code:    .res 1                 ; the last code typed
mlit:    .res 1                 ; the key the mouse holds down ($FF none)
last_k:  .res 1                 ; the last key (its number; $FF none)
shown_m: .res 1                 ; the modifiers the labels show
jfree:   .res 1
ki:      .res 1
kw:      .res 1
tmp:     .res 1
old_nmi: .res 2
pc_t:    .res 1                 ; (ports.inc)
pc_w:    .res 1
