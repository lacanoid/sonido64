; ===========================================================================
; calc - CALC, an RPN calculator: a scientific one (FLOAT) and a programmer's
; one (INTEGER), keystroke programmable (docs/CALC.md)
;
;   CALC [NAME.CAL]       from a shell or BASIC; a file named: loaded
;
; The way of working is the classic RPN pocket calculators': a stack of
; four, X Y Z T, and LAST X; ENTER, the stack lift rules; FIX SCI ENG; 21
; registers; the scientific functions, statistics; in INTEGER mode word
; sizes 1-64, 1's and 2's complement and unsigned, HEX DEC OCT BIN, the
; bit operations; programs of up to 400 steps with labels, subroutines,
; tests, flags, loops; SAVE and LOAD (NAME.CAL).
; Floating point is BASIC's (its ROM stays in: FAC, ARG, FADD ...,
; common/rom.inc), 9 digits; integers up to 64 bits are CALC's own.
;
; Files: calc.s (this: start, the loop, the keys, the screen),
; calc_tab.inc (the actions and the two keypads), calc_fp.inc (numbers:
; entry, display, the float functions), calc_int.inc (INTEGER mode),
; calc_prg.inc (programs, SAVE and LOAD), calc_ed.inc (the program
; editor).
; ===========================================================================

        .include "sys.inc"
        .import __BSS_RUN__, __BSS_SIZE__
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 0                 ; chars14_mac (docs/FONT.md)
        .include "font.inc"
QUIT_HOOK = 1                   ; IERROR back
QUIT_ZP_AT = $02                ; BASIC's zero page (its floating point)
QUIT_ZP_N  = $8E

.define CALC_VERSION "0.09"
CALC_STEP = 4                   ; what is built: 1 the RPN core (0.01), 2 the
                                ; functions (0.02), 3 INTEGER mode (0.03),
                                ; 4 programs, NAME.CAL (0.05); the
                                ; program editor (0.08, calc_ed.inc)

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
SPR_DATA   = $27C0              ; the pointer's sprite (ports.inc)
CH_BLOCK   = $A0                ; a paper cell
IRQ_LINE   = 251

KEY_RETURN = $0D
KEY_STOP  = $03
KEY_DEL   = $14
KEY_UP    = $91
KEY_DOWN  = $11
KEY_F1    = $85
KEY_F3    = $86
KEY_F5    = $87
KEY_F7    = $88
KEY_BACK  = $5F                 ; the back arrow
KEY_CBM_Q = $AB                 ; C= + Q
KEY_CBM_S = $AE                 ; C= + S
KEY_CBM_O = $B9                 ; C= + O
KEY_CBM_L = $B6                 ; C= + L
KEY_CBM_N = $AA                 ; C= + N
KEY_CBM_D = $AC                 ; C= + D
KEY_CLOSE = $FF                 ; (the close box clicked)
KEY_PI    = $DE                 ; SHIFT + up arrow (the pi key)
KEY_PI2   = $FF                 ; (pi as CHR$(255) gives it)
TIP_WAIT  = 20                  ; frames the pointer rests before a tip
ERR_OVERFLOW = 15               ; BASIC's error number for OVERFLOW
FL_9      = $02                 ; flags+1: flag 9, the overflow (X blinks)
BL_FRAMES = 12                  ; frames X is shown, then hidden: about 2 Hz

; the screen
ROW_MODE = 1                    ; the header: the modes
ROW_L    = 2                    ; LAST X
ROW_T    = 3                    ; T Z Y
ROW_X    = 6                    ; X, two rows high (6, 7)
ROW_KP   = 10                   ; the keypad: 4 rows of keys, 3 rows each
ROW_HELP = 22                   ; the keys' line (22, 23)
STA_ROW  = 24                   ; the status line

NKEYS    = 40
SLOT     = 8                    ; a number: 8 bytes (a float: 5 of them)
NREGS    = 21                   ; R0-R9, R.0-R.9, I
REG_I    = 20
MAXSTEP  = 400                  ; program steps
NRET     = 4                    ; subroutine levels
LF_CMD   = 15
LF_FILE  = 2
NAME_MAX = 16

; the glyphs CALC draws into the font's spare codes, and the byte that
; stands for each in the texts (pr, putch)
G_BACK  = 1                     ; <- back arrow
G_SQRT  = 2
G_SIGMA = 3
G_PI    = 4
G_SQ    = 5                     ; superscript 2
G_SWAP  = 6                     ; the exchange arrows
G_SUPX  = 7                     ; superscript x
G_DELTA = 8
G_INV   = 9                     ; superscript -1
G_LE    = 10
G_NE    = 11
G_XBAR  = 12
G_DOWN  = 13
G_UP    = 14
G_RET   = 15                    ; RETURN
G_F1    = 16                    ; a small 1, 3 (F1, F3)
G_F3    = 17
G_ELL   = 18                    ; an ellipsis
G_TO    = 19                    ; -> (the editor: where a GTO goes)

        .segment "ZEROPAGE"     ; $FB-$FE
zp:     .res 2                  ; pointers
zq:     .res 2
        .segment "ZPX": zeropage ; $F7-$FA
dp:     .res 2                  ; the screen
ep:     .res 2                  ;  and its colour RAM

        .segment "LOADADDR"
        .word $0801

        .include "calc.r64.inc"         ; (its resource lines: CALC.R64)
        .segment "EXEHDR"
        prog_info "+PNCEIDGKA #T"

        .segment "CODE"

start:  lda #<__BSS_RUN__       ; the variables 0
        sta zp
        lda #>__BSS_RUN__
        sta zp+1
        ldx #>__BSS_SIZE__+1
        ldy #0
        tya
:       sta (zp),y
        iny
        bne :-
        inc zp+1
        dex
        bne :-
        jsr sys_init
        jsr take_args           ; (BUF, before anything else)
        lda FA
        cmp #8
        bcs :+
        lda #8
:       ldx adrive              ; (/Dn named)
        beq :+
        txa
:       sta drive
        lda R6510               ; BASIC's ROM in (its floating point)
        ora #$03
        sta R6510
        lda IERROR              ; BASIC's errors come to us
        sta old_err
        lda IERROR+1
        sta old_err+1
        lda #<err_trap
        sta IERROR
        lda #>err_trap
        sta IERROR+1
        lda #$80
        sta MODE
        lda #0
        sta NDX
        sta VIC_SPREN
        jsr make_glyphs
        lda #FONT_MEM
        sta VIC_MEMSETUP
        lda KEEP_MARK           ; light or dark: the system's (KEEP)
        cmp #'P'
        bne :+
        lda KEEP_PREFS
        and #KP_DARK
        beq :+
        lda #1
        sta dark
:       jsr thm_set
        lda #40
        sta clip
        jsr irq_on
        lda frame
:       cmp frame
        beq :-
        jsr mouse_init
        jsr calc_reset
        jsr seed_ran
        jsr draw_screen
        lda nlen                ; a file named: loaded
        beq :+
        jsr do_load
:       jsr show

; the main loop: once a frame the mouse and the keys; a program running
; runs between them
main:   tsx
        stx main_sp
loop:   lda running
        beq @idle
        jsr GETIN               ; a key stops it
        beq :+
        jsr prg_stop
        jsr show
        jmp loop
:       jsr run_steps
        lda running
        bne loop
        jsr show
        jmp loop
@idle:  jsr tick
        bcc :+
        jsr click
        jsr show
        jmp loop
:       lda wheel               ; the wheel: the editor's listing
        beq :+
        jsr ed_wheel
:       jsr hover
        jsr blink               ; flag 9: X blinks
        jsr GETIN
.ifdef FEEDBACK
        jsr fb_key
.endif
        beq loop
        jsr key_char
        jsr show
        jmp loop

; err_trap: BASIC's floating point found an error (X its number): the
; operation is not done (nothing was stored yet), ERROR 0. An overflow in
; an action (0.09, as the HP-15C) is no error: its result is the largest
; number (+ - x / with the sign it would have, else +), as a function of X or
; of Y and X (the stack drops), LAST X kept, flag 9 set (X blinks); a
; program goes on
err_trap:
        cpx #ERR_OVERFLOW       ; an overflow in STO or RCL arithmetic:
        bne @err                ;  ERROR 1 (a register)
        lda in_sto
        beq :+
        ldx #1
        bne calc_err
:       lda in_act
        bne ovf
@err:   ldx #0
; calc_err: ERROR X (0 improper math, 1 overflow of a register, 2
; statistics, 3 a register, 4 a label or step, 5 subroutines, 6 a flag),
; from any depth: back to the main loop
calc_err:
        stx errn
        lda #1
        sta err_on
        lda #0
        sta in_sto
        sta usoff
        sta running
        sta pse_t
        sta pend
        sta shift
        sta hyp
        sta ent
        ldx main_sp
        txs
        cli
        jsr show
        jmp loop

; ovf: an action's result too large
ovf:    lda #0                  ; (the sign: + by default)
        sta tt
        ldx act
        ldy #NOVF-1             ; of Y and X?
:       lda act_lo,x
        cmp ovf_lo,y
        bne @n
        lda act_hi,x
        cmp ovf_hi,y
        beq @two
@n:     dey
        bpl :-
        jsr save_lx             ; of X
        jmp @max
@two:   cpy #4                  ; + -: Y's sign (they overflow only
        bcs @d                  ;  towards it), x /: Y's and X's
        lda SY+1
        cpy #2
        bcc :+
        eor SX+1
:       sta tt
@d:     jsr save_lx
        jsr drop
@max:   ldx #SLOT-1             ; X = +-1.70141183E38
:       lda ovf_max,x
        sta SX,x
        dex
        bpl :-
        lda tt
        and #$80
        ora SX+1
        sta SX+1
        lda flags+1
        ora #FL_9
        sta flags+1
        lda #0
        sta in_act
        jsr lift_on
        ldx main_sp             ; back to the main loop (a program goes
        txs                     ;  on)
        cli
        jsr show
        jmp loop
ovf_lo:  .byte <a_add, <a_sub, <a_mul, <a_div, <a_pow, <a_pyx, <a_cyx
ovf_hi:  .byte >a_add, >a_sub, >a_mul, >a_div, >a_pow, >a_pyx, >a_cyx
NOVF = * - ovf_hi
ovf_max: .byte $FF, $7F, $FF, $FF, $FF, 0, 0, 0
        .assert SLOT = 8, error, "ovf_max: a slot of 8"

; blink: once a frame while idle: with flag 9 set X is hidden and shown
; again, BL_FRAMES each (not in PRGM mode, the editor or an ERROR)
blink:  lda flags+1
        and #FL_9
        beq @on
        lda prgm
        ora edit
        ora err_on
        bne @on
        dec bl_t
        bpl @r
        lda #BL_FRAMES-1
        sta bl_t
        lda bl_off
        eor #1
        sta bl_off
        beq @draw
        ldx #ROW_X              ; hidden: the rows blank, the X there
        jsr clear_row
        ldx #ROW_X+1
        jsr clear_row
        ldx #ROW_X
        ldy #1
        jsr at
        lda c_paper
        sta pcol
        lda #'X'
        jmp putch
@on:    lda bl_off
        beq @r
@draw:  lda #0
        sta bl_off
        jmp show
@r:     rts

; ---------------------------------------------------------------------------
; The keys

; key_char: the key A (PETSCII, as GETIN gives it, or a key clicked)
key_char:
        sta kc
        jsr tip_off             ; (a tooltip goes away)
        lda #0                  ; (the editor: pc shown again)
        sta escr
        lda err_on              ; ERROR shown: a key clears it
        beq :+
        lda #0
        sta err_on
        rts
:       lda nmode               ; a file's name being typed
        beq :+
        jmp name_key
:       lda kc                  ; the pi key: pi
        cmp #KEY_PI
        beq :+
        cmp #KEY_PI2
        bne :++
:       jmp pi_key
:       lda kc
        cmp #KEY_CBM_Q
        bne :+
        jmp quit
:       cmp #KEY_CLOSE
        bne :+
        jmp quit
:       cmp #KEY_STOP           ; RUN/STOP: everything pending let go
        bne :+
        lda #0
        sta pend
        sta shift
        sta hyp
        rts
:       ldx pend                ; an argument being typed
        beq :+
        jmp arg_key
:       jsr ed_key              ; the program editor's (calc_ed.inc)
        bcc :+
        rts
:       lda kc
        cmp #KEY_DEL            ; DEL: the back arrow
        bne :+
        lda #KEY_BACK
        sta kc
:       cmp #KEY_BACK           ; <- with flag 9 set, not typing: flag 9
        bne :+                  ;  cleared, X kept (the HP-15C's way: the
        ldx ent                 ;  blinking stops; CF 9 too)
        bne :+
        ldx prgm
        bne :+
        ldx flags+1
        txa
        and #FL_9
        beq :+
        txa
        eor #FL_9
        sta flags+1
        rts
:       lda kc
        cmp #KEY_F5
        bne :+
        lda #A_PR
        jmp act0
:       cmp #KEY_F7
        bne :+
        lda #A_MODE
        jmp act0
:       cmp #KEY_UP
        bne :+
        lda #A_BST
        jmp act0
:       cmp #KEY_CBM_S
        bne :+
        jmp k_save
:       cmp #KEY_CBM_O
        beq :+
        cmp #KEY_CBM_L
        bne :++
:       jmp k_load
:       cmp #KEY_CBM_N
        bne :+
        jmp k_new
:       cmp #KEY_CBM_D          ; C= D: light, dark (for the session)
        bne :+
        lda dark
        eor #1
        sta dark
        jsr thm_set
        jmp draw_screen
:       ldx imode               ; 0.01's keys in FLOAT: N CHS, M STO
        bne @fk
        ldx #NALIAS-1
:       cmp alias_from,x
        bne :+
        lda alias_to,x
        sta kc
:       dex
        bpl :--
@fk:    jsr find_key            ; on the keypad?
        bcc :+
        rts
:       lda kp_face,x           ; f and g themselves
        cmp #A_F
        beq @fg
        cmp #A_G
        beq @fg
        lda shift               ; the layer: the face, f or g
        beq @face
        cmp #1
        beq @f
        lda kp_g,x
        jmp @got
@f:     lda kp_f,x
        jmp @got
@face:  lda kp_face,x
@got:   ldx #0
        stx shift
        cmp #0
        beq @r
        jmp act_key
@fg:    sec
        sbc #A_F-1              ; 1 f, 2 g
        cmp shift
        bne :+
        lda #0                  ; again: off
:       sta shift
@r:     rts

; pi_key: the C64's pi key pushes pi, as the keypad's (f E); in INTEGER
; mode, or while an argument is typed, nothing
pi_key: lda pend
        ora imode
        bne :+
        sta shift
        lda #A_PI
        jmp act_key
:       rts

alias_from: .byte 'N', 'M'
alias_to:   .byte 'H', 'O'
NALIAS = alias_to - alias_from

; act0: the action A with no argument, at once
act0:   ldx #0
        stx shift
        stx arg
        jmp do_act

; act_key: the action A from a key: its argument asked for first; HYP
; and HYP-1 turn SIN COS TAN into their hyperbolic forms
act_key:
        ldy hyp
        beq @nh
        ldx #0
        stx hyp
        ldx #2
:       cmp hyp_from,x
        beq @hy
        dex
        bpl :-
        bmi @nh                 ; (not SIN COS TAN: HYP forgotten)
@hy:    cpy #2                  ; HYP-1: the inverses
        bne :+
        inx
        inx
        inx
:       lda hyp_to,x
@nh:    tax
        lda act_fl,x
        and #AF_ARG
        beq @now
        stx pend
        lda #0
        sta parg
        sta pdot
        sta paop
        sta pn
        rts
@now:   txa
        ldx #0
        stx arg
        jmp do_act
hyp_from: .byte A_SIN, A_COS, A_TAN
hyp_to:   .byte A_SINH, A_COSH, A_TANH, A_ASINH, A_ACOSH, A_ATANH

; arg_key: a key while an argument is asked for (pend the action)
arg_key:
        lda kc
        cmp #KEY_BACK
        beq @cancel
        cmp #KEY_DEL
        beq @cancel
        ldx pend
        lda act_fl,x
        and #AF_ARG
        cmp #AK_REG
        beq @reg
        cmp #AK_DIG
        beq @dig
        cmp #AK_GTO
        bne @lbl
        lda pdot                ; GTO . nnn: the step
        beq @gdot
        lda kc
        jsr dig_of
        bcs @r
        cmp #10
        bcs @r
        jsr gstep_add
        inc pdot
        lda pdot
        cmp #4
        bcc @r
        lda #0
        sta pend
        jmp prg_goto_step
@gdot:  lda kc
        cmp #'.'
        bne @lbl
        inc pdot
        lda #0
        sta gstep
        sta gstep+1
@r:     rts
@cancel:
        lda #0
        sta pend
        rts
@lbl:   lda kc                  ; 0-9, A-F; I (GTO I, GSB I: I's value)
        cmp #'I'
        bne :+
        lda pend
        cmp #A_LBL
        beq @r
        lda #16
        bne @done
:       jsr dig_of
        bcs @r
        bcc @done
@dig:   lda kc                  ; 0-9
        jsr dig_of
        bcs @r
        cmp #10
        bcs @r
        bcc @done
@reg:   lda kc
        ldx pn                  ; + - * / first (STO, RCL)
        bne @rn
        ldx #3
:       cmp ops_c,x
        beq @op
        dex
        bpl :-
@rn:    cmp #'.'
        bne :+
        lda #10
        sta pdot
        inc pn
        rts
:       cmp #'I'
        bne :+
        lda #REG_I
        jmp @rd
:       cmp #'('
        bne :+
        lda #REG_I+1            ; (i)
        jmp @rd
:       jsr dig_of
        bcs @r
        cmp #10
        bcs @r
        clc
        adc pdot
@rd:    sta parg
        lda paop
        asl a
        asl a
        asl a
        asl a
        asl a
        ora parg
@done:  sta arg
        lda pend
        ldx #0
        stx pend
        jmp do_act
@op:    inx
        stx paop
        inc pn
        rts
ops_c:  .byte '+', '-', '*', '/'

gstep_add:                      ; gstep = gstep*10 + A
        pha
        asl gstep               ; *2
        rol gstep+1
        lda gstep
        ldx gstep+1
        asl gstep               ; *8
        rol gstep+1
        asl gstep
        rol gstep+1
        clc
        adc gstep
        sta gstep
        txa
        adc gstep+1
        sta gstep+1
        pla
        clc
        adc gstep
        sta gstep
        bcc :+
        inc gstep+1
:       rts

; dig_of: the key A as a digit 0-15 (0-9, A-F), carry clear; else set
dig_of: cmp #'0'
        bcc @no
        cmp #'9'+1
        bcs :+
        sbc #'0'-1              ; (carry clear: - '0')
        clc
        rts
:       cmp #'A'
        bcc @no
        cmp #'F'+1
        bcs @no
        sbc #'A'-11
        clc
        rts
@no:    sec
        rts

; find_key: the keypad's key whose C64 key is kc: X its number, carry
; clear; else carry set
find_key:
        ldx #NKEYS-1
:       lda kc
        cmp kp_ch,x
        beq @y
        dex
        bpl :-
        sec
        rts
@y:     clc
        rts

; kp_load: the mode's keypad into kp_face, kp_f, kp_g, kp_ch (when the
; mode changes)
kp_load:
        ldx imode
        lda kp_tab_lo,x
        sta zq
        lda kp_tab_hi,x
        sta zq+1
        ldy #0
:       lda (zq),y
        sta kp_face,y
        iny
        cpy #4*NKEYS
        bne :-
        rts

; do_act: the action A (its argument in arg): recorded in PRGM mode,
; else done. Number entry ends first unless it is part of it
do_act: sta act
        tax
        lda act_fl,x
        sta afl
        lda prgm
        beq @run
        lda afl
        and #AF_NOREC
        bne @run
        jmp prg_insert
@run:   lda afl
        and #AF_ENTRY
        bne exec
        jsr end_entry
exec:   ldx act
        lda #1                  ; (an overflow from here on: ovf)
        sta in_act
        lda act_lo,x
        sta jv
        lda act_hi,x
        sta jv+1
        jmp (jv)

; ---------------------------------------------------------------------------
; The mouse: once a frame, the pointer moved; carry set when the left
; button was pressed: mc_row, mc_col (as SYSINFO)

tick:   lda frame
:       cmp frame
        beq :-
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
        jsr pointer_on
@move:  lda mdx
        ldx #0
        jsr move_axis
        lda mdy
        ldx #2
        jsr move_axis
        jsr pointer_pos
@still: jsr wheel_poll
        lda in_p1
        and #MB_LEFT
        tax
        eor mb_prev
        stx mb_prev
        and mb_prev
        beq @no
        ldx mouse_on
        beq @no
        jsr mouse_cell
        sec
        rts
@no:    clc
        rts

; click: the close box, a key of the keypad (on its f or g label: that
; layer)
click:  lda mc_row
        bne :+
        lda mc_col
        bne @r
        jmp quit
:       lda edit                ; the editor: its own
        beq :+
        jmp ed_click
:       jsr cell_key
        bcs @r
        lda kp_ch,x
        pha
        lda err_on
        bne @k
        lda pend
        bne @k
        lda tt                  ; on f: f then the key; on g: g
        bne :+
        lda #1
        sta shift
        bne @k
:       cmp #2
        bne @k
        sta shift
@k:     pla
        jmp key_char
@r:     rts

; cell_key: the key of the keypad at mc_row, mc_col: X its number, tt
; the layer (0 f, 1 face, 2 g), carry clear; carry set: none there
cell_key:
        lda mc_row
        sec
        sbc #ROW_KP
        bcc @no
        ldx #0                  ; the key's row, the layer
:       cmp #3
        bcc :+
        sbc #3
        inx
        bne :-
:       cpx #4
        bcs @no
        sta tt                  ; the layer
        txa
        asl a
        asl a
        stx tt+1                ; row * 10 + col / 4
        adc tt+1
        asl a
        sta tt+1
        lda mc_col
        lsr a
        lsr a
        clc
        adc tt+1
        tax
        clc
        rts
@no:    sec
        rts

; ---------------------------------------------------------------------------
; Tooltips: the pointer resting on a key (TIP_WAIT frames; from one key to
; the next at once) shows the key at the bottom, a row a layer as on the
; keypad: f's function (row 22), the face's with its C64 key (23), g's
; (24), each its name and its tip (calc_tab.inc). A key typed or clicked
; takes it away (not back until the pointer moves), as the pointer leaving
; the keys does: the keys' line and the status line come back.

; hover: once a frame, while idle
hover:  lda edit                ; (the editor: no keypad)
        bne @r
        lda mouse_on
        beq @r
        lda mdx                 ; moved: tips again
        ora mdy
        beq :+
        lda #0
        sta tip_blk
:       lda tip_blk
        ora nmode               ; (a name typed on the status line: none)
        bne @r
        jsr mouse_cell
        jsr cell_key
        bcs @none
        inx
        cpx tip_on
        beq @r                  ; (shown)
        lda tip_on
        bne @show               ; a tip shown: the next one at once
        cpx tip_cand
        beq :+
        stx tip_cand
        lda #TIP_WAIT
        sta tip_t
        rts
:       dec tip_t
        bne @r
@show:  stx tip_on
        jmp draw_tip
@none:  lda #0
        sta tip_cand
        lda tip_on
        beq @r
        jmp tip_clear
@r:     rts

; tip_off: a key: the tip away (the caller's show draws the status line)
tip_off:
        lda #1
        sta tip_blk
        lda #0
        sta tip_cand
        lda tip_on
        beq :+
        lda #0
        sta tip_on
        jmp draw_help
:       rts

; tip_clear: the pointer left the keys: the keys' line, the status line
tip_clear:
        lda #0
        sta tip_on
        jsr draw_help
        jmp draw_status

; draw_tip: the tip of the key tip_on - 1; with f or g pending a > marks
; the layer the next key does
draw_tip:
        ldx tip_on
        dex
        stx kk
        lda kp_ch,x
        sta kchr
        lda #0
        sta tl
@l:     ldx tl
        lda tip_row,x
        tax
        jsr clear_row
        ldx tl
        lda tip_row,x
        tax
        ldy #0
        jsr at
        ldx tl                  ; the layer's action
        lda tip_lay,x
        clc
        adc kk
        tay
        lda kp_face,y
        bne :+
        jmp @next               ; none: the row empty
:       sta tact
        lda c_paper
        sta pcol
        ldx shift               ; the marker
        beq :+
        lda sh_lay-1,x
        cmp tl
        bne :+
        lda #'>'
        jsr putch
:       lda #1                  ; f, the C64 key, g
        sta cx
        ldx tl
        ldy tip_pap,x
        lda c_ink,y
        sta pcol
        lda tip_tag,x
        beq @key
        jsr putch
        jmp @name
@key:   lda kchr
        cmp #KEY_F1
        beq :+
        cmp #KEY_F3
        bne @kg
:       lda #'F'
        jsr putch
        lda #'1'
        ldx kchr
        cpx #KEY_F1
        beq :+
        lda #'3'
:       jsr putch
        jmp @name
@kg:    jsr key_glyph
        jsr putc
@name:  lda #4                  ; the name, in the keypad's colour
        sta cx
        ldx tl
        ldy tip_npap,x
        ldx c_ink,y
        lda tact
        jsr klabel
        lda #9                  ; the tip
        sta cx
        lda c_paper
        sta pcol
        lda #<act_tip
        sta zq
        lda #>act_tip
        sta zq+1
        ldx tact
        ldy #0
@f:     dex                     ; past tact tips
        bmi @p
:       lda (zq),y
        inc zq
        bne :+
        inc zq+1
:       cmp #0                  ; (the 0 at its end)
        bne :--
        beq @f
@p:     lda (zq),y
        beq @next
        jsr putc
        iny
        bne @p
@next:  inc tl
        lda tl
        cmp #3
        beq :+
        jmp @l
:       rts
tip_row:  .byte ROW_HELP, ROW_HELP+1, STA_ROW
tip_lay:  .byte NKEYS, 0, 2*NKEYS       ; kp_f, kp_face, kp_g (from kp_face)
tip_pap:  .byte c_on-c_ink, c_key-c_ink, c_sel-c_ink
tip_npap: .byte c_on-c_ink, c_btn-c_ink, c_sel-c_ink
tip_tag:  .byte 'f', 0, 'g'
sh_lay:   .byte 0, 2                    ; f, g pending: the f row, the g row

; ---------------------------------------------------------------------------
; The IRQ: once a frame (as SYSINFO's)

irq_on: sei
        lda #$7F
        sta CIA1_ICR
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
        sta VIC_IRR
        inc frame
        jsr UDTIM
        lda #$FF                ; port 1 pressed: no keyboard scan
        sta CIA1_PRA
        lda CIA1_PRB
        cmp #$FF
        bne :+
        jsr SCNKEY
:       lda #$7F
        sta CIA1_PRA
        lda CIA1_ICR
        pla
        tay
        pla
        tax
        pla
        rti

; thm_set: the colours of the theme (dark 0 light, 1 dark) into c_ink ..
; c_sel; the border and the ink. theme.inc's two sets (docs/GUI.md),
; picked as CALC runs: the system's (KEEP_PREFS's KP_DARK), C= D swaps
thm_set:
        ldx #THM_N-1
        ldy #THM_N*2-1
        lda dark
        bne :+
        ldy #THM_N-1
:       lda thm_tab,y
        sta c_ink,x
        dey
        dex
        bpl :-
        lda c_ink
        sta VIC_BG0
        lda c_frame
        sta VIC_BORDER
        rts
                                ; ink frame paper btn key edit on sel
thm_tab:   .byte 0, 12, 1, 15, 7, 7, 13, 3       ; light (theme.inc)
           .byte 1, 11, 0, 12, 4, 9, 8, 6        ; dark (theme.inc)
THM_N = 8

; quit_hook: BASIC's error vector back (app.inc)
quit_hook:
        lda old_err
        sta IERROR
        lda old_err+1
        sta IERROR+1
        rts

quit:   jmp sys_quit

APP_QUITFX = $9A00              ; the TV off on quitting: 6 pages lent (past the BSS)
        .assert __BSS_RUN__ + __BSS_SIZE__ <= APP_QUITFX, lderror, "the BSS: below APP_QUITFX's pages"
        .include "app.inc"

; ---------------------------------------------------------------------------
; The glyphs: X's large digits (two rows high, from the font's own) into
; $40-$7F (the font's letters with a line on top, not used here), CALC's
; symbols into the spare codes

make_glyphs:
        ldx #0
@g:     stx tt
        lda big_set,x
        jsr fcode_of            ; its code: 8 bytes at font + code*8
        sta zp
        lda #0
        sta zp+1
        ldy #3
:       asl zp
        rol zp+1
        dey
        bne :-
        lda zp+1
        clc
        adc #>font
        sta zp+1
        txa                     ; the top half at $40 + x, the bottom $60 + x
        asl a
        asl a
        asl a
        sta zq
        lda #>(font + $40*8)
        sta zq+1
        ldy #0
        ldx #0
:       lda (zp),y
        sta (zq,x)
        inc zq
        sta (zq,x)
        inc zq
        iny
        cpy #4
        bne :-
        lda zq                  ; the bottom: $100 further
        sec
        sbc #8
        sta zq
        inc zq+1
:       lda (zp),y
        sta (zq,x)
        inc zq
        sta (zq,x)
        inc zq
        iny
        cpy #8
        bne :-
        ldx tt
        inx
        cpx #BIG_N
        bne @g
        ldx #0                  ; the symbols
@s:     lda sym_at,x
        asl a
        asl a
        asl a
        sta zq
        lda #>(font + $E0*8)
        sta zq+1
        txa
        asl a
        asl a
        asl a
        tay
        sty tt
        ldy #0
:       sty tt+1
        ldy tt
        lda sym_bits,y
        eor #$FF                ; (a set bit is paper)
        inc tt
        ldy tt+1
        sta (zq),y
        iny
        cpy #8
        bne :-
        inx
        cpx #NSYM
        bne @s
        rts

; fcode_of: ASCII A to its font code (A, X kept but A)
fcode_of:
        cmp #$40
        bcc :+
        and #$3F
:       ora #$80
        rts

; ---------------------------------------------------------------------------
; The screen

; draw_screen: the paper, the title bar, the keypad, the keys' line
draw_screen:
        ldx #0
:       lda #CH_BLOCK
        sta SCREEN,x
        sta SCREEN+$100,x
        sta SCREEN+$200,x
        sta SCREEN+$2E8,x
        lda c_paper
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
        lda c_paper
        sta pcol
        lda #<txt_title
        ldy #>txt_title
        jsr pr
        lda #CH_BLOCK
        jsr putc
.ifdef FEEDBACK
        jsr fb_icon
.endif
        lda #0                  ; (no tooltip)
        sta tip_on
        lda edit                ; the program editor's (calc_ed.inc)
        beq :+
        jmp ed_frame
:       jsr draw_help
        jmp draw_keypad

; draw_help: the keys' line (rows 22, 23)
draw_help:
        ldx #ROW_HELP
        jsr clear_row
        ldx #ROW_HELP+1
        jsr clear_row
        ldx #ROW_HELP
        ldy #0
        jsr at
        lda #<txt_help1
        ldy #>txt_help1
        jsr pr_keys
        ldx #ROW_HELP+1
        ldy #0
        jsr at
        lda #<txt_help2
        ldy #>txt_help2
        jmp pr_keys

; pr_keys: a help line: {K the key K in COL_KEY, the rest COL_PAPER
pr_keys:
        sta zq
        sty zq+1
        ldy #0
@n:     lda (zq),y
        beq @r
        iny
        ldx c_paper
        cmp #'{'
        bne :+
        lda (zq),y
        iny
        ldx c_key
:       stx pcol
        sty pk_y
        jsr putch
        ldy pk_y
        jmp @n
@r:     rts

; draw_keypad: the mode's 40 keys: the f label above (COL_ON), the face
; (COL_BTN, the C64 key in COL_KEY), the g label below (COL_SEL)
draw_keypad:
        lda shift
        sta kp_shift
        lda #0
        sta kk
@k:     lda kk                  ; its row and column
        ldx #0
:       cmp #10
        bcc :+
        sbc #10
        inx
        bne :-
:       asl a
        asl a
        sta kcol
        txa
        sta tt
        asl a
        adc tt
        adc #ROW_KP
        sta krow
        tax                     ; f
        ldy kcol
        jsr at
        ldy kk
        lda kp_f,y
        ldx c_on
        jsr klabel
        ldx krow                ; the face
        inx
        ldy kcol
        jsr at
        ldy kk
        lda kp_face,y
        bne @face
        ldx #4                  ; no key here
        lda c_paper
        sta pcol
        lda #' '
:       jsr putch
        dex
        bne :-
        jmp @g
@face:  ldx c_btn
        cmp #A_F                ; f, g lit when on
        bne :+
        ldy shift
        cpy #1
        bne :+
        ldx c_on
:       cmp #A_G
        bne :+
        ldy shift
        cpy #2
        bne :+
        ldx c_sel
:       stx fcol
        jsr aname_ptr
        jsr key_spot            ; where its C64 key shows (kpos)
        ldy #0                  ; the face: 3 cells, the key's lit
@c:     lda fcol
        cpy kpos
        bne :+
        lda c_key
:       sta pcol
        cpy kpos
        bne :+
        lda kins                ; (the key put in: its glyph)
        beq :+
        lda kchr
        jsr key_glyph
        jsr putc
        jmp :++
:       lda (zq),y
        jsr putch
:       iny
        cpy #3
        bne @c
        cpy kpos                ; the gap between the keys (or its key)
        bne :+
        lda c_key
        sta pcol
        lda kchr
        jsr key_glyph
        jsr putc
        jmp @g
:       lda c_paper
        sta pcol
        lda #' '
        jsr putch
@g:     ldx krow                ; g
        inx
        inx
        ldy kcol
        jsr at
        ldy kk
        lda kp_g,y
        ldx c_sel
        jsr klabel
        inc kk
        lda kk
        cmp #NKEYS
        beq :+
        jmp @k
:       rts

; key_spot: where the key kk's C64 key shows on its face (name at zq):
; kpos the cell (0-3, $FF none), kins 1 when it is put in (the face's
; third cell, empty) rather than lit in the name (a letter of it: SIN's
; S). None for the face's own character (digits, + - * / . %), f, g,
; RETURN and the back arrow
key_spot:
        ldx kk
        lda kp_ch,x
        sta kchr
        lda #$FF
        sta kpos
        lda #0
        sta kins
        lda kchr
        cmp #KEY_F1
        beq @r
        cmp #KEY_F3
        beq @r
        cmp #KEY_RETURN
        beq @r
        cmp #KEY_BACK
        beq @r
        ldy #1                  ; the name is the key itself
        lda (zq),y
        cmp #' '
        bne :+
        dey
        lda (zq),y
        cmp kchr
        beq @r
:       ldy #0                  ; a letter of the name (either case)
@m:     lda (zq),y
        cmp #$61
        bcc :+
        cmp #$7B
        bcs :+
        and #$DF
:       cmp kchr
        beq @at
        iny
        cpy #3
        bne @m
        ldy #2                  ; else in the third cell, if empty, or in
        lda (zq),y              ;  the gap after it (0.04: the bases have 2
        cmp #' '                ;  letters, DC K, so not DECK)
        beq :+
        iny
:       inc kins
@at:    sty kpos
@r:     rts

; klabel: the name of the action A (4 cells, trailing spaces as paper) in
; the paper X; none: 4 paper cells
klabel: stx pcol
        tax
        bne :+
        lda c_paper
        sta pcol
:       txa
        jsr aname_ptr
        ldy #0
:       lda (zq),y
        cmp #' '
        bne :+
        lda c_paper
        sta pcol
        lda #' '
:       jsr putch
        iny
        cpy #4
        bne :--
        rts

; aname_ptr: zq = the name of the action A (4 bytes)
aname_ptr:
        sta zq
        lda #0
        sta zq+1
        asl zq
        rol zq+1
        asl zq
        rol zq+1
        lda zq
        clc
        adc #<act_name
        sta zq
        lda zq+1
        adc #>act_name
        sta zq+1
        rts

; key_glyph: the C64 key A as the glyph shown on its key
key_glyph:
        ldx #NKG-1
:       cmp kg_key,x
        beq :+
        dex
        bpl :-
        jmp glyph_of
:       lda kg_glyph,x
glyph_of:
        cmp #$20
        bcs :+
        stx gx
        tax
        lda sym_code-1,x
        ldx gx
        rts
:       jmp scr_asc
kg_key:   .byte KEY_F1, KEY_F3, KEY_RETURN, KEY_BACK, KEY_DOWN, '/', '*'
kg_glyph: .byte G_F1, G_F3, G_RET, G_BACK, G_DOWN, '/', '*'
NKG = kg_glyph - kg_key

; show: the header, the stack (or the program), the status line
show:   lda #0                  ; (an overflow in the display: ERROR 0)
        sta in_act
        lda quick               ; a name typed: the status line only
        beq :+
        lda #0
        sta quick
        jmp draw_status
:       lda edit                ; (the editor: no keypad)
        bne :+
        lda shift               ; f and g lit
        cmp kp_shift
        beq :+
        jsr draw_keypad
:       jsr draw_mode
        lda prgm
        beq @stk
        lda edit
        beq :+
        jsr draw_edit
        jmp @st
:       jsr draw_prog
        jmp @st
@stk:   jsr draw_stack
@st:    lda tip_on              ; (a tooltip there)
        bne :+
        jmp draw_status
:       rts

; draw_mode: the header: the modes, the shift, PRGM
draw_mode:
        ldx #ROW_MODE
        jsr clear_row
        ldx #ROW_MODE
        ldy #1
        jsr at
        lda c_paper
        sta pcol
        lda imode
        bne @int
        ldx angm
        lda ang_lo,x
        ldy ang_hi,x
        jsr pr
        jsr space2
        ldx dmode
        lda dm_lo,x
        ldy dm_hi,x
        jsr pr
        lda #' '
        jsr putch
        lda ddig
        ora #'0'
        jsr putch
        jmp @rest
@int:   ldx ibase
        lda base_lo,x
        ldy base_hi,x
        jsr pr
        jsr space2
        lda wsize
        jsr pdec8
        lda #<txt_bits
        ldy #>txt_bits
        jsr pr
        jsr space2
        ldx cmode
        lda cm_lo,x
        ldy cm_hi,x
        jsr pr
        jsr space2
        lda c_on             ; C and G: carry, overflow (flags 4, 5)
        ldx #4
        jsr flag_x
        beq :+
        sta pcol
:       lda #'C'
        jsr putch
        lda c_paper
        sta pcol
        lda #' '
        jsr putch
        lda c_on
        ldx #5
        jsr flag_x
        beq :+
        sta pcol
:       lda #'G'
        jsr putch
        lda c_paper
        sta pcol
@rest:  lda #26
        sta cx
        lda shift
        beq :+
        tax
        lda sh_col-1,x
        sta pcol
        lda sh_ch-1,x
        jsr putch
        lda c_paper
        sta pcol
:       lda #28
        sta cx
        lda hyp
        beq :+
        lda #<txt_hyp
        ldy #>txt_hyp
        jsr pr
:       lda #33
        sta cx
        lda prgm
        beq :+
        lda c_on
        sta pcol
        lda #<txt_prgm
        ldy #>txt_prgm
        jsr pr
:       rts
sh_ch:  .byte 'f', 'g'

space2: lda #' '
        jsr putch
        jmp putch

; flag_x: Z clear when flag X is set (A kept)
flag_x: pha
        jsr flag_bit
        and flags,y
        tax
        pla
        cpx #0
        rts

; flag_bit: A the bit, Y the byte of flag X (0-9)
flag_bit:
        txa
        ldy #0
        cmp #8
        bcc :+
        sbc #8
        iny
:       tax
        lda bits,x
        rts
bits:   .byte 1, 2, 4, 8, 16, 32, 64, 128

; draw_stack: LAST X, T, Z, Y on a row each, X large (rows 6, 7)
draw_stack:
        ldx #ROW_L
        jsr clear_row
        lda #0                  ; T Z Y
        sta si
@r:     lda si
        clc
        adc #ROW_T
        tax
        jsr clear_row
        ldx si
        lda stk_lbl,x
        sta tt
        lda si
        clc
        adc #ROW_T
        tax
        ldy #1
        jsr at
        lda c_paper
        sta pcol
        lda tt
        jsr putch
        ldx si
        lda stk_off,x
        jsr fmt_slot            ; the number as text in obuf
        lda #38
        jsr put_right
        inc si
        lda si
        cmp #3
        bne @r
        ldx #ROW_L              ; LAST X, smaller: to the right of the row
        ldy #1
        jsr at
        lda #<txt_lastx
        ldy #>txt_lastx
        jsr pr
        lda #4*SLOT
        jsr fmt_slot
        lda #38
        jsr put_right
        ldx #ROW_X              ; X
        jsr clear_row
        ldx #ROW_X+1
        jsr clear_row
        ldx #ROW_X
        ldy #1
        jsr at
        lda #'X'
        jsr putch
        lda err_on
        beq :+
        jsr fmt_err
        jmp @big
:       lda running             ; (a PSE: X shown)
        beq :+
        lda pse_t
        bne :+
        jsr fmt_run
        jmp @big
:       lda ent
        beq :+
        jsr fmt_entry
        jmp @big
:       lda imode
        beq @fx
        lda ibase
        cmp #3                  ; BIN: in rows of 32 bits
        bne @fx
        jmp draw_bin
@fx:    lda #0
        jsr fmt_slot
@big:   jmp put_big
stk_lbl: .byte 'T', 'Z', 'Y'
stk_off: .byte 3*SLOT, 2*SLOT, SLOT

; draw_bin: X in binary in the font's own size, a space every 4 bits:
; up to 32 bits on row 7, more: the high ones on row 6
draw_bin:
        lda #0
        jsr fmt_slot            ; obuf: the bits, olen of them
        lda #0
        sta bo
        lda olen
        cmp #33
        bcc @low
        sec
        sbc #32
        ldx #ROW_X
        jsr bin_part
@low:   lda olen
        sec
        sbc bo
        ldx #ROW_X+1
; bin_part: A bits from obuf + bo on row X, ending at column 38
bin_part:
        sta bn
        ldy #0
        jsr at
        lda bn                  ; the column: 39 - n - (n-1)/4
        sec
        sbc #1
        lsr a
        lsr a
        sta tc
        lda #39
        sec
        sbc bn
        sec
        sbc tc
        sta cx
        lda c_paper
        sta pcol
        ldy bo
@b:     lda obuf,y
        jsr putch
        iny
        dec bn
        beq @e
        lda bn
        and #3
        bne @b
        lda #' '
        jsr putch
        jmp @b
@e:     sty bo
        rts

; put_right: obuf (olen characters, ASCII) ending at column A (the row
; of at); more than 34: its last 33 after an ellipsis
put_right:
        ldy #0
        ldx olen
        cpx #35
        bcc :+
        pha
        lda olen
        sec
        sbc #33
        tay
        pla
        ldx #34
:       stx tc
        sty bo
        sec
        sbc tc
        sec
        sbc acol
        sta cx
        cpy #0
        beq :+
        lda #G_ELL
        jsr putch
:       ldy bo
:       cpy olen
        beq :+
        lda obuf,y
        jsr putch
        iny
        bne :-
:       rts

; put_big: obuf (olen) two rows high, ending at column 38, rows 6 and 7
put_big:
        lda #38
        sec
        sbc olen
        sta bcol
        ldy #0
@c:     cpy olen
        beq @e
        lda obuf,y
        ldx #BIG_N-1
:       cmp big_set,x
        beq @big
        dex
        bpl :-
        cmp #' '
        beq @sp
        jsr glyph_of            ; another (. ,): its own, on the lower row
        sta tt+1
        lda #CH_BLOCK
        sta tt
        jmp @put
@sp:    lda #CH_BLOCK
        sta tt
        sta tt+1
        jmp @put
@big:   txa
        ora #$40
        sta tt
        ora #$20
        sta tt+1
@put:   sty pk_y
        ldx bcol
        lda tt
        sta SCREEN+ROW_X*40,x
        lda tt+1
        sta SCREEN+ROW_X*40+40,x
        lda c_paper
        sta COLRAM+ROW_X*40,x
        sta COLRAM+ROW_X*40+40,x
        inc bcol
        ldy pk_y
        iny
        bne @c
@e:     rts

; fmt_err: "ERROR n" in obuf; fmt_run: "RUNNING"
fmt_err:
        ldx #0
:       lda txt_error,x
        sta obuf,x
        inx
        cpx #6
        bne :-
        lda errn
        ora #'0'
        sta obuf,x
        inx
        stx olen
        rts
fmt_run:
        ldx #0
:       lda txt_running,x
        sta obuf,x
        inx
        cpx #7
        bne :-
        stx olen
        rts

; draw_status: the status line: an argument asked for, a message, or the
; registers' hint
draw_status:
        ldx #STA_ROW
        jsr clear_row
        ldx #STA_ROW
        ldy #1
        jsr at
        lda c_edit
        sta pcol
        lda nmode
        beq :+
        jmp name_status
:       lda pend
        beq @msg
        jsr aname_ptr           ; "STO+.3": the name, what is typed
        ldy #0
:       lda (zq),y
        cmp #' '
        beq :+
        jsr putch
        iny
        cpy #4
        bne :-
:       lda #' '
        jsr putch
        lda paop
        beq :+
        tax
        lda ops_c-1,x
        jsr putch
:       lda pdot
        beq :+
        lda #'.'
        jsr putch
:       lda #'_'
        jsr putch
        rts
@msg:   lda msg_p+1
        beq @none
        lda msg_p
        ldy msg_p+1
        jsr pr
        lda #0
        sta msg_p+1
        rts
@none:  lda c_paper
        sta pcol
        ldx shift               ; f or g pending: what it does
        beq :+
        lda sh_msg_lo-1,x
        ldy sh_msg_hi-1,x
        jmp pr
:       lda hyp
        beq :+
        lda #<txt_hypmsg
        ldy #>txt_hypmsg
        jmp pr
:       lda prgm
        beq :+
        jmp prg_status
:       rts

; msg: the text at A/Y on the status line (until the next key)
msg:    sta msg_p
        sty msg_p+1
        rts

; clear_row: row X paper
clear_row:
        ldy #0
        jsr at
        ldy #39
:       lda #CH_BLOCK
        sta (dp),y
        lda c_paper
        sta (ep),y
        dey
        bpl :-
        rts

; ---------------------------------------------------------------------------
; Text

; at: dp = the screen at row X, column Y; ep its colour RAM; cx 0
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

; pr: the text at A/Y (ASCII and the G_ symbols, 0 at its end)
pr:     sta zq
        sty zq+1
        ldy #0
:       lda (zq),y
        beq :+
        jsr putch
        iny
        bne :-
:       rts

; putch: the ASCII character (or G_ symbol) A
putch:  jsr glyph_of
; putc: the font code A at dp + cx, in pcol (A X Y kept)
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

; scr_asc: ASCII $20-$7F to its font code
scr_asc:
        cmp #$60
        bcc :+
        cmp #$80
        bcs :+
        adc #$60                ; $60-$7F: lower case $C0-$DF
        rts
:       cmp #$40
        bcc :+
        and #$3F
:       ora #$80
        rts

; pdec8: A (0-255) in decimal
pdec8:  ldx #0                  ; (a digit printed)
        ldy #100
        jsr @d
        ldy #10
        jsr @d
        ora #'0'
        jmp putch
@d:     sty tc
        ldy #0
:       cmp tc
        bcc :+
        sbc tc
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

PORTS_JOY = 1
PORTS_WHEEL = 1                 ; (the editor's listing)
        .include "ports.inc"
.ifdef FEEDBACK
.define FB_ID "CALC V", CALC_VERSION
        .segment "HICODE"
        .include "feedback.inc"
        .segment "CODE"
.endif

        .segment "HICODE"
        .include "calc_fp.inc"
        .include "calc_int.inc"
        .include "calc_prg.inc"
        .include "calc_ed.inc"
        .include "calc_tab.inc"

; ---------------------------------------------------------------------------
; Texts

        .segment "RODATA"
txt_title:   .byte "CALC  V", CALC_VERSION, 0
txt_help1:   .byte " {F{1 f {F{3 g {F{5 PRGM {F{7 FLT/INT C={D DARK", 0
txt_help2:   .byte " C={N NEW C={S SAVE C={L LOAD C={Q QUIT", 0
txt_lastx:   .byte "LAST X", 0
txt_bits:    .byte "-BIT", 0
txt_hyp:     .byte "HYP", 0
txt_prgm:    .byte "PRGM", 0
txt_error:   .byte "ERROR "
txt_running: .byte "RUNNING"
txt_hypmsg:  .byte "HYPERBOLIC: SIN COS TAN", 0
txt_fmsg:    .byte "f: THE NEXT KEY'S FUNCTION ABOVE IT", 0
txt_gmsg:    .byte "g: THE NEXT KEY'S FUNCTION BELOW IT", 0
sh_msg_lo:   .byte <txt_fmsg, <txt_gmsg
sh_msg_hi:   .byte >txt_fmsg, >txt_gmsg
ang_lo: .byte <txt_deg, <txt_rad, <txt_grd
ang_hi: .byte >txt_deg, >txt_rad, >txt_grd
txt_deg: .byte "DEG", 0
txt_rad: .byte "RAD", 0
txt_grd: .byte "GRAD", 0
dm_lo:  .byte <txt_fix, <txt_sci, <txt_eng
dm_hi:  .byte >txt_fix, >txt_sci, >txt_eng
txt_fix: .byte "FIX", 0
txt_sci: .byte "SCI", 0
txt_eng: .byte "ENG", 0
base_lo: .byte <txt_hex, <txt_dec, <txt_oct, <txt_bin
base_hi: .byte >txt_hex, >txt_dec, >txt_oct, >txt_bin
txt_hex: .byte "HEX", 0
txt_dec: .byte "DEC", 0
txt_oct: .byte "OCT", 0
txt_bin: .byte "BIN", 0
cm_lo:  .byte <txt_2s, <txt_1s, <txt_uns
cm_hi:  .byte >txt_2s, >txt_1s, >txt_uns
txt_2s:  .byte "2'S", 0
txt_1s:  .byte "1'S", 0
txt_uns: .byte "UNSIGNED", 0

; X's large characters: these, two rows high (put_big)
big_set: .byte "0123456789ABCDEF-ROUNIG"
BIG_N = * - big_set
; the symbols: their codes, their pictures (a set bit is ink here)
sym_at:  .byte $E0, $E1, $E2, $E3, $E4, $E5, $E6, $E7, $EC, $ED, $EE, $EF, $E8, $E9, $EA, $EB
NSYM = * - sym_at
sym_code: .byte $E0, $E1, $E2, $E3, $E4, $E5, $E6, $E7, $EC, $ED, $EE, $EF
          .byte $E9, $EA, $E8, $F1, $F3, $DE, $EB
sym_bits:
        .byte %00000000, %00110000, %01100000, %11111110, %01100000, %00110000, %00000000, %00000000 ; <-
        .byte %00000000, %00000111, %00000110, %00000110, %11001100, %01101100, %00111000, %00000000 ; sqrt
        .byte %00000000, %01111110, %00110000, %00011000, %00110000, %01111110, %00000000, %00000000 ; sigma
        .byte %00000000, %00000000, %11111110, %01101100, %01101100, %01101100, %01100110, %00000000 ; pi
        .byte %01110000, %00011000, %00110000, %01111000, %00000000, %00000000, %00000000, %00000000 ; ^2
        .byte %00000000, %00001100, %01111110, %00001100, %00110000, %01111110, %00110000, %00000000 ; swap
        .byte %11011000, %01110000, %01110000, %11011000, %00000000, %00000000, %00000000, %00000000 ; ^x
        .byte %00000000, %00011000, %00111100, %01100110, %11000011, %11111111, %00000000, %00000000 ; delta
        .byte %00000110, %11101110, %00000110, %00000110, %00000000, %00000000, %00000000, %00000000 ; ^-1
        .byte %00001100, %00110000, %11000000, %00110000, %00001100, %00000000, %11111100, %00000000 ; <=
        .byte %00000110, %01111110, %00011000, %01111110, %01100000, %00000000, %00000000, %00000000 ; !=
        .byte %01111110, %00000000, %01100110, %00111100, %00011000, %00111100, %01100110, %00000000 ; x bar
        .byte %00000000, %00000011, %00110011, %01100011, %11111111, %01100000, %00110000, %00000000 ; return
        .byte %00000000, %00011000, %00011000, %00011000, %01111110, %00111100, %00011000, %00000000 ; down
        .byte %00000000, %00011000, %00111100, %01111110, %00011000, %00011000, %00011000, %00000000 ; up
        .byte %00000000, %00011000, %00001100, %11111110, %00001100, %00011000, %00000000, %00000000 ; ->

row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrep
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrep

; ---------------------------------------------------------------------------
; The font: chars14_mac at $2000 (calc.cfg), where the VIC sees RAM
        .segment "FONT"
font:   .incbin "chars14_mac.bin", 0, $7C0
        .assert font = $2000, error, "the font must be at $2000"
FONT_MEM = <($10 | ((font >> 10) & $0E))
        .segment "CODE"

; ---------------------------------------------------------------------------
; The variables

        .segment "BSS"
; the calculator's state: what SAVE writes, LOAD reads (calc_prg.inc)
st_begin:
st_magic:  .res 4               ; "CAL1"
imode:     .res 1               ; 0 FLOAT, 1 INTEGER
angm:      .res 1               ; 0 DEG, 1 RAD, 2 GRAD
dmode:     .res 1               ; 0 FIX, 1 SCI, 2 ENG
ddig:      .res 1               ; its digits
ibase:     .res 1               ; 0 HEX, 1 DEC, 2 OCT, 3 BIN
wsize:     .res 1               ; 1-64
cmode:     .res 1               ; 0 2's, 1 1's, 2 unsigned
flags:     .res 2               ; flags 0-9 (3 leading zeros, 4 C, 5 G)
lift:      .res 1               ; the stack lift is on
stk:       .res 5*SLOT          ; X Y Z T, LAST X
regs:      .res NREGS*SLOT      ; R0-R9, R.0-R.9, I
plen:      .res 2               ; the program's steps
pc:        .res 2               ; the step shown, done next
prog:      .res MAXSTEP*2       ; the steps: action, argument
st_end:
ST_LEN = st_end - st_begin
        .assert ST_LEN >= $300 && ST_LEN <= $4FE, error, "the state: 4-5 pages (calc_reset, do_load)"
LB_LEN = ST_LEN + 2
lbuf:      .res LB_LEN          ; a .CAL file read (calc_prg.inc)

frame:     .res 1
main_sp:   .res 1
old_err:   .res 2
drive:     .res 1
err_on:    .res 1               ; ERROR shown
errn:      .res 1
msg_p:     .res 2               ; a message for the status line (0: none)
running:   .res 1               ; a program runs
prgm:      .res 1               ; PRGM mode
shift:     .res 1               ; 0, 1 f, 2 g
hyp:       .res 1               ; HYP (1) or HYP-1 (2) pressed
pend:      .res 1               ; an action waiting for its argument
parg:      .res 2
pdot:      .res 1
paop:      .res 1
pn:        .res 1
gstep:     .res 2
act:       .res 1               ; the action being done, its argument
arg:       .res 1
afl:       .res 1
jv:        .res 2
c_ink:     .res 1               ; the theme's colours (thm_set)
c_frame:   .res 1
c_paper:   .res 1
c_btn:     .res 1
c_key:     .res 1
c_edit:    .res 1
c_on:      .res 1
c_sel:     .res 1
sh_col = c_on                   ; (f, g: c_on, c_sel)
dark:      .res 1               ; 1: the dark theme
kc:        .res 1               ; the key
kk:        .res 1
kp_face:   .res NKEYS           ; the mode's keypad: the faces' actions,
kp_f:      .res NKEYS           ;  f's, g's
kp_g:      .res NKEYS
kp_ch:     .res NKEYS           ;  the C64 keys
kp_shift:  .res 1               ; the shift the keypad was drawn with
tip_on:    .res 1               ; the key whose tooltip is shown, + 1
tip_cand:  .res 1               ; the key the pointer rests on, + 1
tip_t:     .res 1               ;  its frames to go
tip_blk:   .res 1               ; 1: a key typed, no tips until it moves
tl:        .res 1               ; draw_tip: the layer
tact:      .res 1               ;  its action
krow:      .res 1
kcol:      .res 1
si:        .res 1
tt:        .res 2
tc:        .res 1
bn:        .res 1
bo:        .res 1
bcol:      .res 1
pk_y:      .res 1
gx:        .res 1
fcol:      .res 1
kpos:      .res 1
kins:      .res 1
kchr:      .res 1
in_sto:    .res 1
in_act:    .res 1               ; 1: an action being done (err_trap: ovf)
bl_t:      .res 1               ; blink: frames to the next change
bl_off:    .res 1               ;  1: X hidden
cx:        .res 1
acol:      .res 1
clip:      .res 1
pcol:      .res 1
pc_y:      .res 1
mb_prev:   .res 1
pc_t:      .res 1               ; (ports.inc)
pc_w:      .res 1
obuf:      .res 72              ; a number as text
olen:      .res 1
        .segment "CODE"
