; ===========================================================================
; prefs128 - PREFS for the C128's own mode (docs/PREFERENCES.md, PREFS128;
; docs/C128.md): the same tiny preferences (KEEP_MARK-KEEP_PREFS, common/
; prefs.inc) as PREFS, those that apply on a 128, text only, through the
; screen editor (CHROUT: 40 or 80 columns, whichever the 128 is on).
;
; A row a setting, the chosen one reversed. CRSR up and down choose a row;
; CRSR right, SPACE, RETURN or + step its value on, CRSR left or - back.
; U  USE: into KEEP (the key repeat and the colours at once), and back
; S  SAVE: used, and into the boot sector of PREFS128's drive (bb_write:
;    run64's colours and ours, as PREFS does); a disk it cannot write:
;    said, PREFS128 stays
; Q, RUN/STOP  back, nothing used
; The C64's own (TURBO, LOAD XDOS64 AT START) are kept as they are, not shown.
; Built for C128 mode only (c128/sys.inc, c128/prefs128.cfg: at $1C01).
; ===========================================================================

        .include "sys.inc"      ; c128/sys.inc (-I c128)
        .include "proginfo.inc"
PREFS_SECTOR = sector           ; (prefs.inc: bb_read, bb_write)
PREFS_WRITE = 1                 ; (prefs.inc: included after the code)

.define P128_VERSION "0.06"

KEY_RETURN = $0D
KEY_DOWN   = $11
KEY_UP     = $91
KEY_RIGHT  = $1D
KEY_LEFT   = $9D
KEY_STOP   = $03
RVS_ON     = $12
RVS_OFF    = $92
CLS        = $93

; a row's kind (f_kind)
FK_NAMES = 0                    ; names from f_names (a 0 after each)
FK_COL   = 1                    ; a colour (16 names)
FK_DRIVE = 2                    ; a drive: 8 + the value

        .segment "LOADADDR"
        .word $1C01             ; (BASIC 7's start)

        .include "prefs128.r64.inc"     ; its title
        .segment "EXEHDR"
        prog_info "+PNCEIDKH"

        .segment "ZEROPAGE"
zp:     .res 2                  ; a text's address

        .segment "CODE"

start:  lda FA                  ; the drive PREFS128 came from
        cmp #8
        bcs :+
        lda #8
:       sta drv
        jsr prefs_ok            ; KEEP's, else as a shell fills them
        bcs :+
        jsr defaults
:       ldx #7
:       lda KEEP_MARK,x
        sta pv,x
        dex
        bpl :-
        lda #0
        sta cur
        sta msg
@draw:  jsr draw
@key:   jsr GETIN
        beq @key
        ldx #0                  ; (the message goes at the next key)
        stx msg
        cmp #KEY_DOWN
        bne :+
        ldx cur
        inx
        cpx #NF
        bcs @key
        stx cur
        bcc @draw
:       cmp #KEY_UP
        bne :+
        ldx cur
        beq @key
        dec cur
        bpl @draw
:       ldx #1
        cmp #KEY_RIGHT
        beq @step
        cmp #' '
        beq @step
        cmp #KEY_RETURN
        beq @step
        cmp #'+'
        beq @step
        ldx #$FF
        cmp #KEY_LEFT
        beq @step
        cmp #'-'
        beq @step
        cmp #'U'
        bne :+
        jsr use
        jmp leave
:       cmp #'S'
        bne :+
        jsr save
        bcc @draw               ; (not saved: said, PREFS128 stays)
        jmp leave
:       cmp #'Q'
        beq @quit
        cmp #KEY_STOP
        bne @key
@quit:  jmp leave
@step:  jsr step
        jmp @draw

; defaults: KEEP's tiny preferences as a shell fills them (launcher.inc,
; prefs_fill): the colours as they are, the pointer red, TURBO AUTO
defaults:
        ldx #KEEP_TINY_N-4
        lda #0
:       sta KEEP_TINY,x
        dex
        bpl :-
        lda #BB_P
        sta KEEP_MARK
        lda PF_BORDER
        asl a
        asl a
        asl a
        asl a
        sta KEEP_COLS
        lda PF_BG
        and #$0F
        ora KEEP_COLS
        sta KEEP_COLS
        lda COLOR
        asl a
        asl a
        asl a
        asl a
        ora #2
        sta KEEP_COLS+1
        lda #1
        sta KEEP_PREFS
        rts

; leave: the system's colours, the screen cleared, back (to BASIC, or the
; shell that ran PREFS128)
leave:  jsr prefs_colours
        lda #CLS
        jsr CHROUT
        rts

; use: pv into KEEP, the key repeat and the colours at once
use:    ldx #7
:       lda pv,x
        sta KEEP_MARK,x
        dex
        bpl :-
        jsr prefs_repeat
        jmp prefs_colours

; save: used, and into the boot sector (as PREFS's k_save); carry set
; when saved, else msg says why
save:   jsr use
        lda drv
        jsr bb_read             ; run64's sector?
        bcc :+
        lda #1
        bne @say
:       ldx #BB_MARK-BB_NAME-1  ; its name ends before our bytes
:       lda sector+BB_NAME,x
        beq :+
        dex
        bpl :-
        lda #2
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
        sec                     ; saved
        rts
:       lda bb_st               ; "26": write protected
        cmp #'2'
        bne :+
        lda bb_st+1
        cmp #'6'
        bne :+
        lda #3
        bne @say
:       lda #4
@say:   sta msg
        clc
        rts

; step: X = +1 or -1: the chosen row's value
step:   stx sdir
        ldx cur
        jsr fget                ; A = the value, fn its number of values
        clc
        adc sdir
        bpl :+
        lda fn
        sec
        sbc #1
:       cmp fn
        bcc :+
        lda #0
:       ldx cur
        jmp fput

; fget: A = row X's value (fsh, fmask set; fn its number of values)
fget:   lda f_n,x
        sta fn
        lda f_shift,x
        sta fsh
        lda f_mask,x
        sta fmask
        ldy f_off,x
        lda pv,y
        ldy fsh
        beq :++
:       lsr a
        dey
        bne :-
:       and fmask
        cpx #F_SHELL            ; (the shell: 4, 5: KEEP_DRIVE's bit 7)
        bne :+
        bit pv+3
        bpl :+
        ora #4
:       rts

; fput: row X's value = A (fget first: fsh, fmask)
fput:   cpx #F_SHELL
        bne :++
        pha
        cmp #4
        lda pv+3
        and #$7F
        bcc :+
        ora #$80
:       sta pv+3
        pla
:       and fmask
        ldy fsh
        beq :++
:       asl a
        dey
        bne :-
:       sta fval
        lda fmask
        ldy fsh
        beq :++
:       asl a
        dey
        bne :-
:       eor #$FF
        ldy f_off,x
        and pv,y
        ora fval
        sta pv,y
        rts

; ---------------------------------------------------------------------------
; The screen

draw:   lda #CLS
        jsr CHROUT
        lda #<t_title
        ldy #>t_title
        jsr puts
        ldx #0
@row:   stx rx
        lda #' '
        cpx cur
        bne :+
        lda #RVS_ON
        jsr CHROUT
        lda #'>'
:       jsr CHROUT
        lda f_lab_lo,x
        ldy f_lab_hi,x
        jsr puts
        lda #' '
        jsr CHROUT
        ldx rx
        jsr fget
        sta fval
        ldx rx
        lda f_kind,x
        cmp #FK_COL
        bne :+
        lda fval                ; a colour: its name
        asl a
        tax
        lda col_names,x
        ldy col_names+1,x
        jsr puts
        jmp @eol
:       cmp #FK_DRIVE
        bne :+
        lda fval
        clc
        adc #8
        tax
        lda #0
        jsr LINPRT
        jmp @eol
:       lda f_val_lo,x          ; the names: the value's
        sta zp
        lda f_val_hi,x
        sta zp+1
@skip:  lda fval                ; past fval names
        beq @pr
        ldy #0
:       lda (zp),y
        iny
        tax
        bne :-
        tya
        clc
        adc zp
        sta zp
        bcc :+
        inc zp+1
:       dec fval
        jmp @skip
@pr:    lda zp
        ldy zp+1
        jsr puts
@eol:   lda #RVS_OFF
        jsr CHROUT
        lda #KEY_RETURN
        jsr CHROUT
        ldx rx
        inx
        cpx #NF
        beq :+
        jmp @row
:       lda #<t_keys
        ldy #>t_keys
        jsr puts
        ldx msg
        beq :+
        lda msgs_lo-1,x
        ldy msgs_hi-1,x
        jsr puts
:       rts

; puts: the text at A/Y, to its 0
puts:   sta zp
        sty zp+1
        ldy #0
:       lda (zp),y
        beq :+
        jsr CHROUT
        iny
        bne :-
:       rts

        .include "prefs.inc"

        .segment "RODATA"

t_title: .byte CLS, "PREFS128 V", P128_VERSION, ": RUN64'S PREFERENCES", KEY_RETURN, KEY_RETURN, 0
t_keys:  .byte KEY_RETURN, "CRSR: CHOOSE AND CHANGE", KEY_RETURN
         .byte RVS_ON, "U", RVS_OFF, "SE  ", RVS_ON, "S", RVS_OFF, "AVE  ", RVS_ON, "Q", RVS_OFF, "UIT", KEY_RETURN, 0

; the rows: label, kind, where in pv (0 the mark, 3 KEEP_DRIVE, 4
; KEEP_PREFS2, 5-6 KEEP_COLS, 7 KEEP_PREFS), shift, mask, values
NF = 16
F_SHELL = 4
f_lab_lo: .lobytes l_bor, l_bg, l_txt, l_ptr, l_shell, l_drv, l_rep, l_dark, l_80, l_busy, l_snd, l_fx, l_port, l_mspd, l_dclk, l_stay
f_lab_hi: .hibytes l_bor, l_bg, l_txt, l_ptr, l_shell, l_drv, l_rep, l_dark, l_80, l_busy, l_snd, l_fx, l_port, l_mspd, l_dclk, l_stay
f_kind:  .byte FK_COL, FK_COL, FK_COL, FK_COL, FK_NAMES, FK_DRIVE, FK_NAMES, FK_NAMES, FK_NAMES, FK_NAMES, FK_NAMES, FK_NAMES, FK_NAMES, FK_NAMES, FK_NAMES, FK_NAMES
f_off:   .byte 5, 5, 6, 6, 4, 3, 4, 7, 7, 7, 7, 3, 7, 4, 4, 3
f_shift: .byte 4, 0, 4, 0, 0, 0, 6, 5, 6, 2, 4, 4, 7, 2, 4, 5
f_mask:  .byte 15, 15, 15, 15, 3, 15, 3, 1, 1, 1, 1, 1, 1, 3, 3, 1
f_n:     .byte 16, 16, 16, 16, 6, 16, 3, 2, 2, 2, 2, 2, 2, 4, 4, 2
f_val_lo: .lobytes 0, 0, 0, 0, v_shell, 0, v_rep, v_dark, v_off, v_off, v_on, v_on, v_port, v_mspd, v_dclk, v_on
f_val_hi: .hibytes 0, 0, 0, 0, v_shell, 0, v_rep, v_dark, v_off, v_off, v_on, v_on, v_port, v_mspd, v_dclk, v_on

l_bor:   .byte "BORDER          ", 0
l_bg:    .byte "BACKGROUND      ", 0
l_txt:   .byte "TEXT            ", 0
l_ptr:   .byte "MOUSE POINTER   ", 0
l_shell: .byte "SHELL AT START  ", 0
l_drv:   .byte "DEFAULT DRIVE   ", 0
l_rep:   .byte "KEY REPEAT      ", 0
l_dark:  .byte "THEME           ", 0
l_80:    .byte "80 COLUMNS      ", 0
l_busy:  .byte "BORDER WHEN BUSY", 0
l_snd:   .byte "SYSTEM SOUNDS   ", 0
l_fx:    .byte "EFFECTS         ", 0
l_port:  .byte "MOUSE IN        ", 0
l_mspd:  .byte "MOUSE SPEED     ", 0
l_dclk:  .byte "DOUBLE-CLICK    ", 0
l_stay:  .byte "KICK64 AT RESETS", 0
v_shell: .byte "BENCH (C128: CLI128)", 0, "IMON (C128: IMON128)", 0, "CLI (C128: CLI128)", 0, "DESK (C128: CLI128)", 0, "CARDS (C128: CLI128)", 0, "DISK'S OWN (C128: CLI128)", 0
v_rep:   .byte "CURSORS", 0, "ALL", 0, "NONE", 0
v_dark:  .byte "LIGHT", 0, "DARK", 0
v_off:   .byte "OFF", 0, "ON", 0
v_on:    .byte "ON", 0, "OFF", 0
v_port:  .byte "PORT 1", 0, "PORT 2", 0
v_mspd:  .byte "NORMAL", 0, "FAST", 0, "FASTER", 0, "SLOW", 0
v_dclk:  .byte "NORMAL", 0, "LONG", 0, "LONGER", 0, "SHORT", 0

col_names: .word c0, c1, c2, c3, c4, c5, c6, c7, c8, c9, c10, c11, c12, c13, c14, c15
c0:  .byte "BLACK", 0
c1:  .byte "WHITE", 0
c2:  .byte "RED", 0
c3:  .byte "CYAN", 0
c4:  .byte "PURPLE", 0
c5:  .byte "GREEN", 0
c6:  .byte "BLUE", 0
c7:  .byte "YELLOW", 0
c8:  .byte "ORANGE", 0
c9:  .byte "BROWN", 0
c10: .byte "LT.RED", 0
c11: .byte "DK.GREY", 0
c12: .byte "GREY", 0
c13: .byte "LT.GREEN", 0
c14: .byte "LT.BLUE", 0
c15: .byte "LT.GREY", 0

m_nosec: .byte KEY_RETURN, "NOT A RUN64 DISK: USED, NOT SAVED", 0
m_long:  .byte KEY_RETURN, "THE BOOT NAME IS LONG: NOT SAVED", 0
m_wp:    .byte KEY_RETURN, "WRITE PROTECTED: USED, NOT SAVED", 0
m_err:   .byte KEY_RETURN, "A DISK ERROR: USED, NOT SAVED", 0
msgs_lo: .lobytes m_nosec, m_long, m_wp, m_err
msgs_hi: .hibytes m_nosec, m_long, m_wp, m_err

        .segment "BSS"
drv:    .res 1
cur:    .res 1                  ; the chosen row
msg:    .res 1                  ; a message (its number + 1), 0 none
pv:     .res 8                  ; KEEP_MARK-KEEP_PREFS, as being changed
rx:     .res 1
fn:     .res 1
fsh:    .res 1
fmask:  .res 1
fval:   .res 1
sdir:   .res 1
sector: .res BB_N               ; the boot sector's start (bb_read)
