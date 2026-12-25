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
; last key, the line under the typed one its code (below, 0.11).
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
;
; The last code, closer (0.11; the user: "keycaps: yes, show petscii"): a
; line under the typed one shows the last code typed (pressed or
; clicked): hex and decimal, the character as each set prints it (both
; at once: sprite 0, the two glyphs copied from the character ROM) and
; its screen code, or a control code's name (RETURN, CLR, the colours,
; F1-F8 ...); a key that types nothing (SHIFT, C=, CTRL, RESTORE) its
; name and NO CODE; and the key's place in the matrix (as SFDX counts it,
; PEEK(203): column x 8 + row; C the CIA's port A line, R port B's).
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 1                 ; the ROM's upper case and graphics set
        .include "glyphs.inc"

.define KEYCAPS_VERSION "0.12"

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
K_RESTORE = 31                  ; its key (keycaps_tab.inc)
REST_T   = 12                   ; frames RESTORE stays lit
FLASH_T  = 3                    ; frames a cap flashes (a press, a repeat)
KR_DELAY = 16                   ; the KERNAL's DELAY at a press (jiffies)
REP_COL  = 16                   ; the status line's repeat part
PET_ROW  = 5                    ; the last code, closer
PET_GCOL = 10                   ; its glyphs (sprite 0) at columns 10, 12
GLYPH    = $3EC0                ; sprite 0's 64 bytes (the glyphs)
CHARGEN  = $D000                ; the character ROM (the I/O switched out):
CHARGEN_LO = $D800              ;  the upper case set, the lower case set
VIC_SP0X = $D000                ; sprite 0's x, y
VIC_SPRXP = $D017               ; (y expanded)
VIC_SPRPRI = $D01B
VIC_SPRMC = $D01C
VIC_SPRXX = $D01D               ; (x expanded)
VIC_SP0COL = $D027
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
:       lda #0                  ; sprite 0: the glyphs, in front, plain
        ldx #63
:       sta GLYPH,x
        dex
        bpl :-
        sta VIC_SPRXP
        sta VIC_SPRPRI
        sta VIC_SPRMC
        sta VIC_SPRXX
        lda #24 + PET_GCOL*8
        sta VIC_SP0X
        lda #50 + PET_ROW*8
        sta VIC_SP0X+1
        lda #COL_INK
        sta VIC_SP0COL
        lda #GLYPH/64
        sta SPR_PTRS
        sei                     ; (the IRQ's pointer: $D010 too)
        lda VIC_SPRXHI
        and #$FE
        sta VIC_SPRXHI
        lda VIC_SPREN
        ora #1
        sta VIC_SPREN
        cli
        jsr mouse_init
        jsr mouse_irq_on        ; its IRQ: the pointer once a frame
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
        lda #K_RESTORE
        sta last_k
        jsr draw_status
        jsr pet_none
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
:       lda CIA1_PRB            ; (settled: two alike, as SCNKEY does; the turbo)
        cmp CIA1_PRB
        bne :-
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
        ldy #NKEYS-1            ; (from the end: SHIFT LOCK's place is the
:       cmp k_idx,y             ;  left SHIFT's, named so)
        beq :+
        dey
        bpl :-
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
        jsr draw_status
        ldy last_k              ; a modifier, or nothing in the table
        lda k_idx,y             ;  for the modifiers held: no code
        ldx #3
:       cmp mod_idx,x
        beq pet_none
        dex
        bpl :-
        lda eff
        pha
        lda hmod
        sta eff
        jsr key_char
        tax
        pla
        sta eff
        inx
        beq pet_none
        rts

; pet_none: the key last_k typed nothing: the line says so
pet_none:
        lda #1
        .byte $2C
; pet_code: the code typed: the line shows it
pet_code:
        lda #0
        sta pnc
        jmp draw_pet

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

; draw_status: the last key's name; while it is held, its repeat
draw_status:
        ldx #STA_ROW
        jsr row_clr
        lda #COL_BTN            ; (the repeat's bar gone)
:       sta (ep),y
        dey
        bpl :-
        jsr put_name
        lda rk                  ; a key held: its repeat
        bmi :+
        jmp draw_rep
:       rts

; row_clr: row X blank (dp, ep its start); Y = 39
row_clr:
        ldy #0
        jsr row_at
        ldy #39
        lda #CH_BLOCK
:       sta (dp),y
        dey
        bpl :-
        ldy #39
        rts

; put_name: the name of key last_k ($FF: none) at (dp),1: its own, or
; "KEY" and its cap; Y after it
put_name:
        ldy #1
        ldx last_k
        bmi @r
        lda k_nm,x
        cmp #$FF
        beq @one
        tax
:       lda nm_pool,x           ; a name
        beq @r
        sta (dp),y
        inx
        iny
        bne :-
@one:   ldx #0                  ; a character: "KEY" and its cap
:       lda txt_key,x
        jsr put_ch
        inx
        cpx #4
        bne :-
        sty tmp
        ldy last_k
        ldx k_y,y
        lda k_x,y
        tay
        lda row_lo,x
        sta cp
        lda row_hi,x
        sta cp+1
        lda (cp),y
        ldy tmp
        sta (dp),y
        iny
@r:     rts
txt_key: .byte "KEY "

; put_ch: ASCII A, reversed, at (dp),Y; Y on
put_ch: jsr scr_rev
        sta (dp),y
        iny
        rts

; draw_pet: the last code, closer, at PET_ROW: "$41 065", the character
; in both sets (sprite 0) and "SCR $01", or a control code's name; a key
; that typed nothing (pnc) named, NO CODE; then the key's matrix place
draw_pet:
        ldx #PET_ROW
        jsr row_clr
        ldx #23                 ; the glyphs gone
        lda #0
:       sta GLYPH,x
        dex
        bpl :-
        lda pnc
        beq @code
        lda hmod                ; SHIFT and C= held: the set switched
        and #M_SHIFT|M_CBM
        cmp #M_SHIFT|M_CBM
        bne :+
        ldy #1
        ldx #<(ctl_cs - ctl_pool)
        jsr put_ctl
        jmp :++
:       jsr put_name
:       ldy #15
        ldx #<(ctl_none - ctl_pool)
        jsr put_ctl
        jmp @mx
@code:  ldy #1                  ; "$41 065"
        lda #'$'
        jsr put_ch
        lda code
        jsr hexb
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
        jsr put_ch
        pla
        jsr dec2
        lda code
        jsr petscr
        bcc @chr
        ldx #NCTL               ; a control code: its name
:       dex
        bmi :+
        lda ctl_code,x
        cmp code
        bne :-
:       lda ctl_off+1,x         ; (none: the last, CONTROL)
        tax
        ldy #PET_GCOL
        jsr put_ctl
        jmp @mx
@chr:   pha                     ; a character: "SCR $01"
        ldy #15
        ldx #0
:       lda txt_scr,x
        jsr put_ch
        inx
        cpx #5
        bne :-
        pla
        pha
        jsr hexb
        pla                     ; its glyphs from the character ROM: the
        ldx #0                  ;  upper case set's, the lower case set's
        stx cp+1
        asl a
        rol cp+1
        asl a
        rol cp+1
        asl a
        rol cp+1
        sta cp
        sta ep
        lda cp+1
        tay
        ora #>CHARGEN_LO
        sta ep+1
        tya
        ora #>CHARGEN
        sta cp+1
        php
        sei
        lda R6510
        pha
        and #$FB                ; (CHAREN off: the character ROM)
        sta R6510
        ldy #0
:       lda (cp),y
        sta GLYPH,x
        lda (ep),y
        sta GLYPH+2,x
        inx
        inx
        inx
        iny
        cpy #8
        bne :-
        pla
        sta R6510
        plp
@mx:    ldx last_k              ; the key's place: "MATRIX 10 C1 R2"
        bmi @r
        lda k_idx,x
        cmp #KM_RESTORE
        beq @r
        sta kw
        ldy #24
        ldx #<(ctl_mx - ctl_pool)
        jsr put_ctl
        lda kw
        jsr dec2
        ldx #<(ctl_c - ctl_pool)
        jsr put_ctl
        lda kw
        lsr a
        lsr a
        lsr a
        jsr hexd
        ldx #<(ctl_r - ctl_pool)
        jsr put_ctl
        lda kw
        and #7
        jmp hexd
@r:     rts
txt_scr: .byte "SCR $"

; the control codes' names (the last character's top bit set: its end),
; ctl_off the first's, CONTROL (none of these), then each code's
NCTL = 42
ctl_code: .byte $03, $05, $08, $09, $0D, $0E, $11, $12, $13, $14, $1C, $1D, $1E, $1F, $81, $83, $85, $86, $87, $88, $89, $8A, $8B, $8C, $8D, $8E, $90, $91, $92, $93, $94, $95, $96, $97, $98, $99, $9A, $9B, $9C, $9D, $9E, $9F
ctl_off:  .byte <(cn_x - ctl_pool)
          .byte <(cn_03 - ctl_pool)
          .byte <(cn_05 - ctl_pool)
          .byte <(cn_08 - ctl_pool)
          .byte <(cn_09 - ctl_pool)
          .byte <(cn_0d - ctl_pool)
          .byte <(cn_0e - ctl_pool)
          .byte <(cn_11 - ctl_pool)
          .byte <(cn_12 - ctl_pool)
          .byte <(cn_13 - ctl_pool)
          .byte <(cn_14 - ctl_pool)
          .byte <(cn_1c - ctl_pool)
          .byte <(cn_1d - ctl_pool)
          .byte <(cn_1e - ctl_pool)
          .byte <(cn_1f - ctl_pool)
          .byte <(cn_81 - ctl_pool)
          .byte <(cn_83 - ctl_pool)
          .byte <(cn_85 - ctl_pool)
          .byte <(cn_86 - ctl_pool)
          .byte <(cn_87 - ctl_pool)
          .byte <(cn_88 - ctl_pool)
          .byte <(cn_89 - ctl_pool)
          .byte <(cn_8a - ctl_pool)
          .byte <(cn_8b - ctl_pool)
          .byte <(cn_8c - ctl_pool)
          .byte <(cn_8d - ctl_pool)
          .byte <(cn_8e - ctl_pool)
          .byte <(cn_90 - ctl_pool)
          .byte <(cn_91 - ctl_pool)
          .byte <(cn_92 - ctl_pool)
          .byte <(cn_93 - ctl_pool)
          .byte <(cn_94 - ctl_pool)
          .byte <(cn_95 - ctl_pool)
          .byte <(cn_96 - ctl_pool)
          .byte <(cn_97 - ctl_pool)
          .byte <(cn_98 - ctl_pool)
          .byte <(cn_99 - ctl_pool)
          .byte <(cn_9a - ctl_pool)
          .byte <(cn_9b - ctl_pool)
          .byte <(cn_9c - ctl_pool)
          .byte <(cn_9d - ctl_pool)
          .byte <(cn_9e - ctl_pool)
          .byte <(cn_9f - ctl_pool)
ctl_pool:
cn_x:     .byte "CONTRO", 'L'|$80
cn_03:    .byte "STO", 'P'|$80
cn_05:    .byte "WH", 'T'|$80
cn_08:    .byte "CASE LOC", 'K'|$80
cn_09:    .byte "CASE FRE", 'E'|$80
cn_0d:    .byte "RETUR", 'N'|$80
cn_0e:    .byte "LOWER CAS", 'E'|$80
cn_11:    .byte "CRSR DOW", 'N'|$80
cn_12:    .byte "RVS O", 'N'|$80
cn_13:    .byte "HOM", 'E'|$80
cn_14:    .byte "DE", 'L'|$80
cn_1c:    .byte "RE", 'D'|$80
cn_1d:    .byte "CRSR RIGH", 'T'|$80
cn_1e:    .byte "GR", 'N'|$80
cn_1f:    .byte "BL", 'U'|$80
cn_81:    .byte "OR", 'N'|$80
cn_83:    .byte "RU", 'N'|$80
cn_85:    .byte "F", '1'|$80
cn_86:    .byte "F", '3'|$80
cn_87:    .byte "F", '5'|$80
cn_88:    .byte "F", '7'|$80
cn_89:    .byte "F", '2'|$80
cn_8a:    .byte "F", '4'|$80
cn_8b:    .byte "F", '6'|$80
cn_8c:    .byte "F", '8'|$80
cn_8d:    .byte "SHIFT+RETUR", 'N'|$80
cn_8e:    .byte "UPPER CAS", 'E'|$80
cn_90:    .byte "BL", 'K'|$80
cn_91:    .byte "CRSR U", 'P'|$80
cn_92:    .byte "RVS OF", 'F'|$80
cn_93:    .byte "CL", 'R'|$80
cn_94:    .byte "INS", 'T'|$80
cn_95:    .byte "BR", 'N'|$80
cn_96:    .byte "LRE", 'D'|$80
cn_97:    .byte "GRY", '1'|$80
cn_98:    .byte "GRY", '2'|$80
cn_99:    .byte "LGR", 'N'|$80
cn_9a:    .byte "LBL", 'U'|$80
cn_9b:    .byte "GRY", '3'|$80
cn_9c:    .byte "PU", 'R'|$80
cn_9d:    .byte "CRSR LEF", 'T'|$80
cn_9e:    .byte "YE", 'L'|$80
cn_9f:    .byte "CY", 'N'|$80
ctl_none: .byte "NO COD", 'E'|$80
ctl_cs:   .byte "C= SHIFT: SE", 'T'|$80
ctl_mx:   .byte "MATRIX", ' '|$80
ctl_c:    .byte " ", 'C'|$80
ctl_r:    .byte " ", 'R'|$80
.assert * - ctl_pool <= 256, error, "ctl_pool: more than 256 bytes"


; put_ctl: the text at ctl_pool+X (its last character's top bit set) at
; (dp),Y; Y on
put_ctl:
:       lda ctl_pool,x
        pha
        and #$7F
        jsr put_ch
        inx
        pla
        bpl :-
        rts

; dec2: A (0-99) as 2 digits at (dp),Y; Y on
dec2:   ldx #'0'-1
        sec
:       inx
        sbc #10
        bcs :-
        adc #'0'+10
        pha
        txa
        jsr put_ch
        pla
        jmp put_ch

; hexb: A as 2 hex digits at (dp),Y; Y on
hexb:   pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr hexd
        pla
        and #$0F
; hexd: the hex digit A at (dp),Y; Y on
hexd:   cmp #10
        bcc :+
        adc #6                  ; (carry set: 7)
:       adc #'0'
        jmp put_ch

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
:       jsr pet_code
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
mouse:  jsr mouse_get
        lda mdx                 ; (mouse_get: the IRQ moved the pointer)
        ora mdy
        beq @still
        lda mouse_on
        bne @move
        inc mouse_on
        jsr pointer_on
@move:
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
        jsr pet_none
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
        jsr pet_none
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
PORTS_IRQ = 1                   ; the pointer moved by the IRQ (mouse_frame)
PORTS_IRQ_OWN = 1               ;  (mouse_irq_on: its raster IRQ)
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
pnc:     .res 1                 ; 1: the last key typed nothing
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
